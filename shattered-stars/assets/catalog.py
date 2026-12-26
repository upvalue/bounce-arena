#!/usr/bin/env python3
"""Checks every asset under assets/factions/ and assets/ui/ and lists them in assets/CATALOG.md.

    python3 assets/catalog.py           # check and rewrite the list
    python3 assets/catalog.py --check   # only check

Each asset is a folder: <faction>/<asset>/ holding <asset>.tscn, <asset>.glb and asset.json.
Pictures for menus are in ui/<asset>/, holding <asset>.png and asset.json.
The layout and fields are described in art/PROMPT.md, "Filing an asset".
Triangles, size in metres and file size are read from the model, never typed by hand.
"""
import json, struct, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE / "factions"
PICTURES = HERE / "ui"
FIELDS = ["name", "faction", "type", "source", "made_by", "licence", "status", "notes"]
TYPES = ["enemy", "prop", "structure", "growth", "hazard", "pickup", "effect", "picture"]
STATUSES = ["draft", "ready", "in_game", "retired"]
NOT_ASSETS = {"materials", "source", "arena", "icons"} # arena/arena.tscn is the look of the whole arena, built from assets


def matrix(node):
    """A node's placement as three rows of four numbers."""
    if "matrix" in node:
        m = node["matrix"]
        return [[m[r + 4 * c] for c in range(4)] for r in range(3)]
    x, y, z, w = node.get("rotation", (0, 0, 0, 1)); s = node.get("scale", (1, 1, 1)); t = node.get("translation", (0, 0, 0))
    r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    return [[r[i][j] * s[j] for j in range(3)] + [t[i]] for i in range(3)]


def combine(a, b):
    b = b + [[0, 0, 0, 1]]
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(3)]


def measure(path):
    """Triangles and (width, height, depth) in metres. Godot axes: Y is up."""
    data = path.read_bytes()
    if data[:4] != b"glTF":
        raise ValueError("not a .glb file")
    doc = json.loads(data[20:20 + struct.unpack_from("<I", data, 12)[0]])
    low, high, triangles = [1e9] * 3, [-1e9] * 3, 0

    def visit(index, above):
        nonlocal triangles
        node = doc["nodes"][index]; here = combine(above, matrix(node))
        if "mesh" in node:
            for part in doc["meshes"][node["mesh"]]["primitives"]:
                spot = doc["accessors"][part["attributes"]["POSITION"]]
                triangles += doc["accessors"][part["indices"]]["count"] // 3 if "indices" in part else spot["count"] // 3
                for corner in range(8):
                    p = [(spot["max"] if corner >> i & 1 else spot["min"])[i] for i in range(3)] + [1]
                    for i in range(3):
                        v = sum(here[i][k] * p[k] for k in range(4)); low[i] = min(low[i], v); high[i] = max(high[i], v)
        for child in node.get("children", []):
            visit(child, here)

    for root in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        visit(root, [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0]])
    return triangles, [h - l for l, h in zip(low, high)]


def main():
    problems, listing = [], []
    groups = sorted(p for p in ROOT.iterdir() if p.is_dir()) if ROOT.exists() else []
    for faction in groups + [PICTURES]:
        rows = []
        for folder in sorted(p for p in faction.iterdir() if p.is_dir() and p.name not in NOT_ASSETS):
            where = f"{faction.name}/{folder.name}"
            bad = lambda text: problems.append(f"{where}: {text}")
            try:
                info = json.loads((folder / "asset.json").read_text())
            except (OSError, ValueError) as error:
                bad(f"asset.json missing or broken ({error})"); continue
            for field in FIELDS:
                if field not in info or (field != "notes" and not info[field]):
                    bad(f"asset.json needs '{field}'")
            for field in info.keys() - set(FIELDS):
                bad(f"asset.json has an unknown field '{field}'")
            if info.get("faction") != faction.name:
                bad(f"faction should be '{faction.name}'")
            if info.get("type") not in TYPES:
                bad(f"type should be one of {', '.join(TYPES)}")
            if info.get("status") not in STATUSES:
                bad(f"status should be one of {', '.join(STATUSES)}")
            if info.get("source") and not (faction / info["source"]).exists():
                bad(f"source file {info['source']} does not exist")
            scene, model = folder / f"{folder.name}.tscn", folder / f"{folder.name}.glb"
            picture = folder / f"{folder.name}.png"
            if info.get("type") == "picture":
                if not picture.exists():
                    bad(f"{picture.name} is missing")
            elif not scene.exists():
                bad(f"{scene.name} is missing")
            tris, size = "", ""
            if model.exists():
                try:
                    count, box = measure(model); tris = f"{count:,}"; size = " x ".join(f"{v:.1f}" for v in box)
                except (ValueError, KeyError, struct.error) as error:
                    bad(f"can't read {model.name} ({error})")
            elif info.get("type") not in ("effect", "picture"):
                bad(f"{model.name} is missing")
            kb = sum(f.stat().st_size for f in folder.rglob("*") if f.is_file()) / 1024
            rows.append(f"| [{info.get('name')}]({folder.relative_to(HERE)}/) | {info.get('type')} | {info.get('status')} | {tris} | {size} | {kb:,.0f} KB "
                        f"| {info.get('made_by')} | {info.get('licence')} |")
        if rows:
            shared = sum(f.stat().st_size for f in (faction / "materials").rglob("*") if f.is_file() and f.suffix != ".import") / 1048576
            listing += [f"## {faction.name}", "", *([f"Shared materials: {shared:.1f} MB as PNG.", ""] if shared else []),
                        "| Asset | Type | Status | Triangles | Width x height x depth (m) | Files | Made by | Licence |", "|---|---|---|---|---|---|---|---|", *rows, ""]
    if "--check" not in sys.argv:
        (HERE / "CATALOG.md").write_text("\n".join(["# Asset catalogue", "", "Written by `python3 assets/catalog.py`. Edit each asset's `asset.json`, not this file.", "", *listing]).rstrip() + "\n")
    print("\n".join(problems) or "All assets are in order.")
    return bool(problems)


if __name__ == "__main__":
    sys.exit(main())
