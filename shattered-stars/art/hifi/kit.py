"""Modelling helpers shared by build_rooms.py and build_characters.py. Runs inside Blender.
Blender axes: X right, Y away from the camera, Z up, in metres."""
import json, math, os, random
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "textures")
MODELS = os.path.join(HERE, "models")
os.makedirs(MODELS, exist_ok=True)
# metres covered by one copy of each texture
METRES = dict(stone=2, flagstone=4, ashlar=3, carved=1, bronze=1.5, glass=1, deck=4, panel=3, iron=2, slag=4, hazard=1, grate=1,
              flesh=.6, plate_pale=.8, plate_blue=.8, plate_foe=.8, cloth=.3, bone=.4)
GLOWS = {}  # plain glowing materials: name -> (colour, strength)


def glow(name, colour, strength):
    GLOWS[name] = (colour, strength)


def material(name, for_light=1.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = .8
    if name in GLOWS:
        c, s = GLOWS[name]
        b.inputs["Base Color"].default_value = (0, 0, 0, 1)
        b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = s
        return m
    uv = nt.nodes.new("ShaderNodeUVMap"); uv.uv_map = "UVMap"
    def image(suffix):
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(TEX, name + suffix + ".png"), check_existing=True)
        nt.links.new(uv.outputs[0], t.inputs[0]); return t.outputs[0]
    nt.links.new(image("_a"), b.inputs["Base Color"])
    if os.path.exists(os.path.join(TEX, name + "_e.png")):
        nt.links.new(image("_e"), b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = for_light
    return m


def polygon_area(p):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(p, p[1:] + p[:1])) / 2


class Kit:
    def __init__(self):
        self.parts = {}

    def add(self, bm, mat, bevel=0., segments=2, at=None, smooth=35):
        """Takes a finished piece, rounds its sharp edges and files it under a material."""
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bevel:
            sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(28)]
            bmesh.ops.bevel(bm, geom=sharp, offset=bevel, segments=segments, profile=.6, affect="EDGES", clamp_overlap=True)
        if at is not None:
            bm.transform(at)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(3.2) < math.radians(smooth)
        me = bpy.data.meshes.new("piece"); bm.to_mesh(me); bm.free()
        self.parts.setdefault(mat, bmesh.new()).from_mesh(me); bpy.data.meshes.remove(me)

    def box(self, c, s, mat, bevel=.02, turn=0., tilt=None, top=(1, 1), segments=2):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            k = top if v.co.z > 0 else (1, 1); v.co = Vector((v.co.x * s[0] * k[0], v.co.y * s[1] * k[1], v.co.z * s[2]))
        R = Matrix.Rotation(turn, 4, "Z")
        if tilt:
            R = R @ Matrix.Rotation(tilt[1], 4, tilt[0])
        self.add(bm, mat, min(bevel, min(s) * .4), segments, Matrix.Translation(c) @ R)

    def prism(self, pts, z0, z1, mat, bevel=.02, segments=2):
        bm = bmesh.new(); pts = [Vector((*p[:2], 0)) for p in pts]
        low = [bm.verts.new(p + Vector((0, 0, z0))) for p in pts]; high = [bm.verts.new(p + Vector((0, 0, z1))) for p in pts]
        bm.faces.new(low[::-1]); bm.faces.new(high)
        for i in range(len(pts)):
            j = (i + 1) % len(pts); bm.faces.new((low[i], low[j], high[j], high[i]))
        self.add(bm, mat, bevel, segments)

    def flat(self, pts, z, mat, cut=1.0):
        """A floor polygon, cut into pieces so the baked light has something to hold on to."""
        bm = bmesh.new(); f = bm.faces.new([bm.verts.new((*p[:2], z)) for p in pts])
        if polygon_area(list(pts)) < 0:
            f.normal_flip()
        bmesh.ops.triangulate(bm, faces=bm.faces)
        self.add_flat(bm, mat)

    def add_flat(self, bm, mat):
        me = bpy.data.meshes.new("piece"); bm.to_mesh(me); bm.free()
        self.parts.setdefault(mat, bmesh.new()).from_mesh(me); bpy.data.meshes.remove(me)

    def lathe(self, c, profile, mat, n=16, twist=0., squash=1., smooth=40):
        """profile: (radius, height) pairs from the bottom up."""
        bm = bmesh.new(); rings = []
        for r, z in profile:
            rings.append([bm.verts.new((max(r, .001) * math.cos(twist + math.tau * i / n), max(r, .001) * squash * math.sin(twist + math.tau * i / n), z)) for i in range(n)])
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                j = (i + 1) % n; bm.faces.new((a[i], a[j], b[j], b[i]))
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
        self.add(bm, mat, 0, at=Matrix.Translation(c), smooth=smooth)

    def tube(self, path, r, mat, n=10, closed=False, box=None):
        """A pipe, or with box=(wide, deep) a square moulding, along a path."""
        path = [Vector(p) for p in path]; bm = bmesh.new(); rings = []; count = len(path)
        for i, p in enumerate(path):
            a = path[i - 1] if i or closed else p; b = path[(i + 1) % count] if i < count - 1 or closed else p
            d1, d2 = (p - a), (b - p)
            d = ((d1.normalized() if d1.length else Vector()) + (d2.normalized() if d2.length else Vector())).normalized()
            stretch = 1 / max(.4, d.dot(d2.normalized() if d2.length else d1.normalized()))
            ref = Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((0, 1, 0)); u = d.cross(ref).normalized(); w = u.cross(d)
            if box:
                rings.append([bm.verts.new(p + u * x * box[0] / 2 * stretch + w * y * box[1] / 2 * stretch) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            else:
                rings.append([bm.verts.new(p + u * r * math.cos(math.tau * k / n) + w * r * math.sin(math.tau * k / n)) for k in range(n)])
        m = len(rings[0])
        for i in range(count if closed else count - 1):
            a, b = rings[i], rings[(i + 1) % count]
            for k in range(m):
                j = (k + 1) % m; bm.faces.new((a[k], a[j], b[j], b[k]))
        if not closed:
            bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
        self.add(bm, mat, .008 if box else 0)

    def limb(self, p0, p1, prof, mat, n=16, sq=1., bevel=0):
        """A rounded shape along a line. prof: (position 0-1, radius across, radius deep). sq below 1 squares it off."""
        p0, p1 = Vector(p0), Vector(p1); d = (p1 - p0).normalized()
        ref = Vector((0, 1, 0)) if abs(d.y) < .8 else Vector((0, 0, 1)); u = d.cross(ref).normalized(); w = u.cross(d)
        t = np.array([q[0] for q in prof]); fine = np.unique(np.concatenate([np.linspace(a, b, 4) for a, b in zip(t, t[1:])]))
        def curve(vals):  # smooth between the given radii
            m = np.gradient(vals, t); out = []
            for x in fine:
                i = min(max(np.searchsorted(t, x, "right") - 1, 0), len(t) - 2); h = t[i + 1] - t[i]; s = (x - t[i]) / h
                out.append((2*s**3 - 3*s*s + 1) * vals[i] + (s**3 - 2*s*s + s) * h * m[i] + (3*s*s - 2*s**3) * vals[i + 1] + (s**3 - s*s) * h * m[i + 1])
            return np.maximum(out, .003)
        ru, rw = curve(np.array([q[1] for q in prof], float)), curve(np.array([q[2] for q in prof], float))
        pw = lambda q: math.copysign(abs(q) ** sq, q); bm = bmesh.new()
        rings = [[bm.verts.new(p0.lerp(p1, float(x)) + u * float(a) * pw(math.cos(math.tau * i / n)) + w * float(b) * pw(math.sin(math.tau * i / n))) for i in range(n)] for x, a, b in zip(fine, ru, rw)]
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                j = (i + 1) % n; bm.faces.new((a[i], a[j], b[j], b[i]))
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); self.add(bm, mat, bevel, 1, smooth=50)

    def ball(self, c, r, mat, tilt=None, detail=2, cut=None):
        """An egg; cut=(direction, offset) keeps only the part beyond a plane, for shell-like armour."""
        r = r if hasattr(r, "__len__") else (r, r, r); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=detail + 1, radius=1)
        bm.transform(Matrix.Diagonal((*r, 1)))
        if cut:
            g = bm.verts[:] + bm.edges[:] + bm.faces[:]; res = bmesh.ops.bisect_plane(bm, geom=g, plane_co=Vector(cut[0]) * cut[1], plane_no=Vector(cut[0]), clear_inner=True)
            e = [x for x in res["geom_cut"] if isinstance(x, bmesh.types.BMEdge)]; bmesh.ops.holes_fill(bm, edges=e)
        R = Matrix.Rotation(tilt[1], 4, tilt[0]) if tilt else Matrix.Identity(4)
        self.add(bm, mat, .012 if cut else 0, 2, Matrix.Translation(c) @ R, smooth=50)

    def melt(self, mat, voxel=.012, faces=2500, rough=.012, seed=0):
        """Fuses every piece of one material into a single lumpy skin, the way muscle runs together."""
        from mathutils import noise
        if mat not in self.parts:
            return
        me = bpy.data.meshes.new("skin"); self.parts[mat].to_mesh(me); ob = bpy.data.objects.new("skin", me); bpy.context.scene.collection.objects.link(ob)
        m = ob.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = voxel
        m = ob.modifiers.new("s", "SMOOTH"); m.factor = .6; m.iterations = 5
        out = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bm = bmesh.new(); bm.from_mesh(out); bm.normal_update(); o = Vector((seed * 3.1, 0, 0))
        for v in bm.verts:
            p = v.co; a = 1 - abs(noise.noise(Vector((p.x * 13, p.y * 13, p.z * 5)) + o)) * 2.2; b = 1 - abs(noise.noise(p * 34 + o)) * 2
            v.co += v.normal * (a * rough + b * rough * .3)
        bm.to_mesh(out); bm.free(); ob.modifiers.clear(); ob.data = out
        m = ob.modifiers.new("d", "DECIMATE"); m.ratio = min(1, faces / max(1, len(out.polygons) * 2))
        done = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bm = bmesh.new(); bm.from_mesh(done)
        for f in bm.faces:
            f.smooth = True
        self.parts[mat].free(); self.parts[mat] = bm; bpy.data.objects.remove(ob)

    def rock(self, c, size, mat, seed):
        r = random.Random(seed); bm = bmesh.new()
        pts = [bm.verts.new(Vector((r.uniform(-1, 1) * size, r.uniform(-1, 1) * size * .8, r.uniform(-.6, .6) * size))) for _ in range(14)]
        res = bmesh.ops.convex_hull(bm, input=pts)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        self.add(bm, mat, size * .06, 1, Matrix.Translation(c) @ Matrix.Rotation(r.random() * 6, 4, "Z"))

    def sweep(self, outline, profile, mat, smooth=30):
        """Runs a wall profile round a closed outline (counter-clockwise, the inside is the room).
        profile: (distance into the wall, height) pairs."""
        n = len(outline); P = [Vector(p) for p in outline]; bm = bmesh.new(); out = []
        for i in range(n):
            a = (P[i] - P[i - 1]).normalized(); b = (P[(i + 1) % n] - P[i]).normalized()
            na, nb = Vector((a.y, -a.x)), Vector((b.y, -b.x)); m = (na + nb); out.append(m / max(.35, 1 + na.dot(nb)))
        rings = [[bm.verts.new((*(P[i] + out[i] * d), z)) for i in range(n)] for d, z in profile]
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                j = (i + 1) % n; bm.faces.new((b[i], b[j], a[j], a[i]))
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(3.2) < math.radians(smooth)
        self.add_flat(bm, mat)

    def object(self, name, parent=None, loc=(0, 0, 0)):
        """Joins everything, one material slot per material, with texture coordinates in metres."""
        me = bpy.data.meshes.new(name); whole = bmesh.new(); uv = whole.loops.layers.uv.new("UVMap")
        for i, (mat, bm) in enumerate(self.parts.items()):
            first = len(whole.faces); tmp = bpy.data.meshes.new("t"); bm.to_mesh(tmp); bm.free(); whole.from_mesh(tmp); bpy.data.meshes.remove(tmp)
            whole.faces.ensure_lookup_table(); k = 1 / METRES.get(mat, 1)
            for f in whole.faces[first:]:
                f.material_index = i; f.normal_update(); n = f.normal
                if f.calc_area() < .12:  # curved surfaces are many small faces: project along one axis so the texture stays joined up
                    ax = max(range(3), key=lambda i: abs(n[i])); u = Vector((0, 1, 0)) if ax == 0 else Vector((1, 0, 0)); v = Vector((0, 1, 0)) if ax == 2 else Vector((0, 0, 1))
                elif abs(n.z) > .75:
                    u, v = Vector((1, 0, 0)), Vector((0, 1, 0))
                else:
                    u = Vector((-n.y, n.x, 0)).normalized(); v = Vector((0, 0, 1))
                for l in f.loops:
                    l[uv].uv = (l.vert.co.dot(u) * k, l.vert.co.dot(v) * k)
        whole.to_mesh(me); whole.free()
        for mat in self.parts:
            me.materials.append(material(mat))
        self.parts = {}
        ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
        ob.parent, ob.location = parent, loc
        return ob


def export(objects, name):
    for o in bpy.context.scene.objects:
        o.select_set(o in objects)
    bpy.ops.export_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"), export_format="GLB", use_selection=True, export_animations=False,
                              export_yup=True, export_tangents=True, export_image_format="NONE", export_apply=True)
    print("EXPORTED", name, sum(len(o.data.loop_triangles) or (o.data.calc_loop_triangles() or len(o.data.loop_triangles)) for o in objects if o.type == "MESH"), "triangles")
