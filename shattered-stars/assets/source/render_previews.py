"""Re-imports the exported glTF files and renders them at the Steam Deck's 1280x800."""
import math, os, random
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(os.path.dirname(HERE), "models")
SHOTS = os.path.join(HERE, "previews")


def load(name, loc=(0, 0, 0), turn=0.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, name + ".gltf"))
    new = set(bpy.data.objects) - before
    for ob in new:
        if ob.parent is None:
            ob.location = loc
            ob.rotation_mode = "XYZ"
            ob.rotation_euler.z = math.radians(turn)


def camera(target, pitch, dist, fov):
    p = math.radians(pitch)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(fov)
    cam.location = Vector(target) + dist * Vector((0, -math.cos(p), math.sin(p)))
    cam.rotation_euler = (math.radians(90 - pitch), 0, 0)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x, s.render.resolution_y = 1280, 800
    s.view_settings.view_transform = "Standard"
    s.world = bpy.data.worlds.new("W")
    s.world.use_nodes = True
    bg = next(n for n in s.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (.75, .85, 1, 1)
    bg.inputs[1].default_value = .55
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy, sun.data.angle = 2.4, .05
    sun.rotation_euler = (math.radians(35), math.radians(-25), 0)
    s.collection.objects.link(sun)


def render(name):
    bpy.context.scene.render.filepath = os.path.join(SHOTS, name + ".png")
    bpy.ops.render.render(write_still=True)


def arena():
    rng = random.Random(4)
    for x in range(-8, 9):
        for y in range(-5, 8):
            load(rng.choices(["floor_plain", "floor_panels", "floor_vent"], [7, 3, 1])[0],
                 (x * 2, y * 2, 0), rng.choice([0, 90, 180, 270]))
    load("player", (0, 0, 0), -40)
    d = Vector((math.sin(math.radians(40)), math.cos(math.radians(40))))
    for k in (2, 3.6, 5.2):
        load("projectile", (d.x * k, d.y * k, .48), -40)
    for x, y in ((4.6, 5), (-5, 3.5), (6.5, -1), (-3.5, -3.6), (-7.5, -1), (1, 4.8), (5.2, 3.6)):
        load("enemy", (x, y, 0), math.degrees(math.atan2(x, -y)))


reset(); arena(); camera((0, .5, 0), 60, 18, 40); render("deck_view")
camera((0, 0, 0), 90, 18, 40); render("straight_down")
reset()
for i, n in enumerate(("floor_plain", "floor_panels", "floor_vent")):
    load(n, (i * 2 - 2, 0, 0))
load("player", (-1.7, 0, 0), -25); load("enemy", (.2, 0, 0), -25); load("projectile", (1.8, 0, .4), -25)
camera((0, 0, .2), 50, 6, 40); render("closeup")
