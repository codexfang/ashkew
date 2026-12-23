"""Renders every prop on one sheet: python tools/blender/contact_sheet.py out.png [Name ...]"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import scenekit as sk
from mathutils import Matrix
names = sys.argv[2:] or [m["name"] for m in json.load(open(os.path.join(sk.ROOT, "build", "meshes.json")))]
cols = math.ceil(math.sqrt(len(names) * 1.6)); rows = math.ceil(len(names) / cols)
sk.setup(cols * 200, rows * 200, 24, 0.2, (.16, .17, .2), 1.0)
for i, n in enumerate(names):
    _, d = sk.mesh_data(n)
    k = 0.72 / max(d["size"]) * 1.1
    x, y = (i % cols) - (cols - 1) / 2, (rows - 1) / 2 - (i // cols)
    sk.add_mesh(n, Matrix.Translation((x, y, 0)) @ Matrix.Rotation(.32, 4, "X") @ Matrix.Rotation(-.55 if n[:2] != "HK" else -.25, 4, "Y") @ Matrix.Scale(k, 4))
sk.light("SUN", (-3, 6, -8), 3.2, (1, .93, .82), look=(0, 0, 0))
sk.light("SUN", (6, 2, -4), .8, (.6, .75, 1), look=(0, 0, 0))
# -Z is the front, so the camera sits at -Z looking toward +Z (this mirrors the grid's x)
sk.camera((0, 0, -20), (0, 0, 0), ortho=rows)
sk.render(os.path.abspath(sys.argv[1]))
