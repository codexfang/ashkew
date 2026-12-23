"""Store artwork, rendered from the game's own level and monster data.

    lune run tools/sim/dump build/level.json 3
    lune run tools/sim/dump build/wrong.json 3 RedLamp=1 ChairFloating=0.9 CrookedPainting=0.7 BedOccupied=1 PaintingFigure=1
    lune run tools/sim/dump_her build/her.json
    python tools/blender/store_art.py icon|hall|lot|rooms [samples] [scale]
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import scenekit as sk
import render_level as rl
from mathutils import Matrix, Vector

B = os.path.join(sk.ROOT, "build")
ART = os.path.join(sk.ROOT, "art")
load = lambda n: json.load(open(os.path.join(B, n)))


def her(pose, root):
    data = load("her.json")[pose]
    for p in data["parts"]:
        cf = root @ rl.mat4(p["c"])
        if p.get("mesh"):
            _, d = sk.mesh_data(p["mesh"])
            sk.add_mesh(p["mesh"], cf, p["col"], None, [p["s"][i] / d["size"][i] for i in range(3)])
        else:
            me = rl.primitive("Ball").copy(); me.materials.append(sk.material("Neon", p["col"], strength=14))
            o = bpy.data.objects.new("eye", me); o.matrix_world = sk.R2B @ cf @ Matrix.Diagonal((*p["s"], 1)); bpy.context.collection.objects.link(o)
    return root @ rl.mat4(data["head"])


def title(cam, body, at, size, color=(.93, .89, .8), tilts=None, strength=1.6):
    """Letters fixed in front of the camera; at = (x, y) in -1..1 across the frame."""
    s = bpy.context.scene; aspect = s.render.resolution_x / s.render.resolution_y
    d = 2.0; hh = math.tan(cam.data.angle / 2) * d if cam.data.sensor_fit == "VERTICAL" else 1
    x = at[0] * hh * aspect
    for i, ch in enumerate(body):
        cu = bpy.data.curves.new("title", "FONT"); cu.body = ch; cu.size = size * hh; cu.align_x = "CENTER"; cu.align_y = "CENTER"
        cu.materials.append(sk.material("Neon", color, strength=strength))
        o = bpy.data.objects.new("title", cu); bpy.context.collection.objects.link(o); bpy.context.view_layer.update()
        w = max(o.dimensions.x, size * hh * .3)
        x += w / 2
        o.matrix_world = cam.matrix_world @ Matrix.Translation((x, at[1] * hh, -d)) @ Matrix.Rotation(math.radians((tilts or [0] * 99)[i]), 4, "Z")
        o.visible_diffuse = o.visible_glossy = False
        x += w / 2 + size * hh * .07


def build(parts, eye, reach=200):
    for it in parts:
        if it["n"] != "Boundary":
            rl.add(it, 1.0, eye, reach)


def main():
    what = sys.argv[1]; spp = int(sys.argv[2]) if len(sys.argv) > 2 else 96; k = float(sys.argv[3]) if len(sys.argv) > 3 else 1
    os.makedirs(ART, exist_ok=True)
    T = lambda x, y, z: Matrix.Translation((x, y, z)); RY = lambda a: Matrix.Rotation(a, 4, "Y")
    TILT = [2, -1, -3, 9, -4, -13]
    if what == "icon":
        sk.setup(int(1024 * k), int(1024 * k), spp, .55, (.022, .002, .002), 1)
        head = her("scare", RY(math.pi))
        p = head.translation
        cam = sk.camera((p.x + .55, p.y - .1, p.z + 3.5), (p.x - .04, p.y - .06, p.z), 33)
        sk.light("SPOT", (p.x + 1.6, p.y - 1.8, p.z + 4.5), 640, (1, .86, .66), .12, look=(p.x, p.y, p.z), angle=.8)
        sk.light("POINT", (p.x - 2.4, p.y + 1.2, p.z + .6), 120, (1, .1, .07), .3)
        sk.light("POINT", (p.x + 2.6, p.y + 1.5, p.z - 1.2), 150, (.25, .5, 1), .3)
    elif what == "hall":
        sk.setup(int(1920 * k), int(1080 * k), spp, .75, (.006, .005, .006), 1)
        g = [x for x in load("level.json") if x["name"] == "Hall"][2]
        fl = [i for i in g["parts"] if i["n"] == "Floor"]; first = max(fl, key=lambda i: i["c"][2])
        z = first["c"][2] + first["s"][2] / 2; x = first["c"][0]
        eye = (x + 1.2, 4.4, z - 3); build(g["parts"], eye)
        her("hunt", T(x - .7, 0, z - 17) @ RY(math.pi))
        cam = sk.camera(eye, (x - .9, 5.1, z - 20), 58)
        sk.light("SPOT", (eye[0] + .6, eye[1] - .7, eye[2]), 5200, (1, .9, .74), .1, look=(x - .8, 6, z - 17), angle=.62, blend=.7)
        sk.light("POINT", (x, 7, z - 25), 700, (1, .12, .06), .4)
        title(cam, "ASHKEW", (-.93, .62), .36, tilts=TILT)
    elif what == "lot":
        sk.setup(int(1920 * k), int(1080 * k), spp, .95, (.012, .017, .034), 1)
        build(load("level.json")[0]["parts"], (0, 5, 80), 400)
        her("held", T(-2.8, .2, 30) @ RY(math.pi - .2))
        cam = sk.camera((13, 2.6, 80), (-10.5, 14, 24), 50)
        sk.light("SPOT", (14, 4, 58), 9000, (1, .92, .76), .3, look=(-3, 5, 30), angle=.5)
        sk.light("SPOT", (4, 9, 44), 2600, (.75, .85, 1), .3, look=(-2.8, 7.5, 30), angle=.45)
        title(cam, "ASHKEW", (.14, .66), .34, tilts=TILT)
    else:
        for i, f in enumerate(("level.json", "wrong.json")):
            sk.setup(int(960 * k), int(1080 * k), spp, .8, (.012, .011, .012), 1); rl._prim.clear()
            g = next(x for x in load(f) if x.get("room") == "Motel")
            fl = next(p for p in g["parts"] if p["n"] == "Floor"); cx, cz = fl["c"][0], fl["c"][2]
            eye = (cx + 1.5, 5.4, cz + 9.5); build(g["parts"], eye)
            sk.light("SPOT", (eye[0] + .6, 4.8, eye[2]), 3600, (1, .9, .76), .1, look=(cx - 1.5, 4, cz - 12), angle=.8, blend=.8)
            sk.camera(eye, (cx - 1.2, 4.6, cz - 12), 60)
            sk.render(os.path.join(B, f"half{i}.png"))
        return
    sk.render(os.path.join(ART, f"{what}.png" if what == "icon" else f"thumbnail_{what}.png"))


main()
