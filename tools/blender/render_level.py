"""Renders a dumped level: python render_level.py level.json out.png VIEW [width height samples]
VIEW is lot, sign, hall<N>, finale, or a room id such as Pool."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import scenekit as sk
from mathutils import Matrix, Vector

NORMAL = {"Front": (0, 0, -1), "Back": (0, 0, 1), "Top": (0, 1, 0), "Bottom": (0, -1, 0), "Left": (-1, 0, 0), "Right": (1, 0, 0)}
_prim = {}


def mat4(c):
    return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))


def primitive(shape):
    if shape not in _prim:
        import bmesh
        bm = bmesh.new()
        if shape == "Ball":
            bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=.5)
        elif shape == "Cylinder":
            bmesh.ops.create_cone(bm, cap_ends=True, segments=36, radius1=.5, radius2=.5, depth=1)
            bm.transform(Matrix.Rotation(math.pi / 2, 4, "Y"))
        else:
            bmesh.ops.create_cube(bm, size=1)
        me = bpy.data.meshes.new(shape); bm.to_mesh(me); bm.free()
        if shape != "Block":
            me.shade_auto_smooth() if hasattr(me, "shade_auto_smooth") else me.shade_smooth()
        _prim[shape] = me
    return _prim[shape]


def uv_box(me, size):
    """Planar UVs in studs, for tiles and bricks."""
    uv = me.uv_layers.new(name="UVMap")
    for f in me.polygons:
        a = max(range(3), key=lambda i: abs(f.normal[i]))
        for li in f.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            p = [co[i] * size[i] for i in range(3)]
            uv.data[li].uv = ((p[2], p[1]), (p[0], p[2]), (p[0], p[1]))[a]


def face_frame(cf, size, face, lift=.012):
    n = Vector(NORMAL[face]); up = Vector((0, 0, 1)) if face in ("Top",) else Vector((0, 1, 0))
    right = up.cross(n)
    w = abs(right.dot(Vector(size))); h = abs(up.dot(Vector(size)))
    if face == "Top":
        up = Vector((0, 0, -1)); right = up.cross(n); w, h = size[0], size[2]
    p = Vector([n[i] * (size[i] / 2 + lift) for i in range(3)])
    m = Matrix((right, up, n)).transposed().to_4x4(); m.translation = p
    return cf @ m, w, h


def text(item, cf):
    body, face, r, g, b, influence, rot = item["text"]
    frame, w, h = face_frame(cf, item["s"], face, .03)
    cu = bpy.data.curves.new("t", "FONT"); cu.body = body
    cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.size = 1
    cu.materials.append(sk.material("Neon" if influence < .5 else "SmoothPlastic", (r, g, b), strength=5))
    o = bpy.data.objects.new("t", cu); bpy.context.collection.objects.link(o)
    bpy.context.view_layer.update()
    k = min(w * .9 / max(o.dimensions.x, .01), h * .86 / max(o.dimensions.y, .01))
    o.matrix_world = sk.R2B @ frame @ Matrix.Rotation(-math.radians(rot), 4, "Z") @ Matrix.Scale(k, 4)


def smoke_material():
    m = bpy.data.materials.get("Smoke")
    if not m:
        m = bpy.data.materials.new("Smoke"); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
        co = nt.nodes.new("ShaderNodeTexCoord"); gr = nt.nodes.new("ShaderNodeTexGradient"); gr.gradient_type = "SPHERICAL"
        mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (2.1, 2.1, 2.1)
        nt.links.new(co.outputs["Object"], mp.inputs[0]); nt.links.new(mp.outputs[0], gr.inputs[0])
        nz = nt.nodes.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 4
        mu = nt.nodes.new("ShaderNodeMath"); mu.operation = "MULTIPLY"; mu.use_clamp = True
        nt.links.new(gr.outputs[1], mu.inputs[0]); nt.links.new(nz.outputs[0], mu.inputs[1]); nt.links.new(mu.outputs[0], b.inputs["Alpha"])
        b.inputs["Base Color"].default_value = (.045, .025, .01, 1); b.inputs["Roughness"].default_value = 1
    return m


def add(item, lights=1.0, near=None, reach=95):
    cf = mat4(item["c"]); size = item["s"]
    if near and (cf.translation - Vector(near)).length > reach + max(size) / 2:
        return
    if item.get("stain"):
        frame, w, h = face_frame(cf, size, item["stain"][4])
        me = primitive("Block").copy(); me.materials.append(smoke_material())
        o = bpy.data.objects.new("s", me); o.matrix_world = sk.R2B @ frame @ Matrix.Diagonal((w, h, .001, 1)); bpy.context.collection.objects.link(o)
    if item["t"] < .98:
        if item.get("mesh"):
            _, d = sk.mesh_data(item["mesh"])
            scale = [size[i] / d["size"][i] for i in range(3)]
            sk.add_mesh(item["mesh"], cf, item["col"], item["m"], scale, item["t"])
        else:
            me = primitive(item["shape"] if item["shape"] in ("Ball", "Cylinder") else "Block").copy()
            if item["m"] in ("CeramicTiles", "Brick"):
                uv_box(me, size)
            me.materials.append(sk.material(item["m"], item["col"], item["t"], strength=3.5))
            if item.get("r", 0) > .05:
                m = me.materials[0]; m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .03
            o = bpy.data.objects.new(item["n"], me)
            o.matrix_world = sk.R2B @ cf @ Matrix.Diagonal((*size, 1)); bpy.context.collection.objects.link(o)
            if item["m"] == "Neon":
                o.visible_shadow = False
    if item.get("text"):
        text(item, cf)
    l = item.get("light")
    if l and lights:
        power = l["b"] * l["r"] ** 2 * 1.5 * lights
        p = cf.translation
        if l["k"] == "PointLight":
            sk.light("POINT", p, power, l["col"], .25)
        else:
            n = cf.to_3x3() @ Vector(NORMAL[l["f"] or "Bottom"])
            sk.light("SPOT", p + n * .35, power * 3, l["col"], .3, look=p + n * 5, angle=math.radians(min(170, l["a"])), blend=.7)


def fog(density, color):
    v = sk.bpy.context.scene.world.node_tree
    return


def main():
    level = json.load(open(sys.argv[1])); view = sys.argv[3]
    w, h, spp = [int(x) for x in (sys.argv[4:7] or (960, 540, 48))]
    if view in ("lot", "sign"):
        sk.setup(w, h, spp, 0.6, (.010, .014, .026), 1)
        for it in level[0]["parts"]:
            if it["n"] != "Boundary":
                add(it, 1.0)
        if view == "lot":
            sk.camera((22, 4.6, 88), (-9, 11.5, 14), 52)
        else:
            sk.camera((-20, 3, 72), (-36, 22, 40), 60)
        sk.render(os.path.abspath(sys.argv[2])); return
    sk.setup(w, h, spp, 0.7, (.012, .011, .012), 1)
    if view.startswith("hall"):
        halls = [g for g in level if g["name"] == "Hall"]; g = halls[int(view[4:]) - 1]
        xs = [i for i in g["parts"] if i["n"] == "Floor"]
        z = max(i["c"][2] + i["s"][2] / 2 for i in xs); x = max(xs, key=lambda i: i["c"][2])["c"][0]
        eye = (x + 1.5, 5.4, z - 2); look = (x - .6, 4.6, z - 40)
    elif view == "finale":
        g = level[-1]; f = [i for i in g["parts"] if i["n"] == "Floor"]; z = max(i["c"][2] for i in f); x = f[0]["c"][0]
        eye = (x + 1, 5.2, z - 40); look = (x, 5, z - 140)
    else:
        g = next(g for g in level if g.get("room") == view)
        fl = next(i for i in g["parts"] if i["n"] == "Floor")
        cx, cz, sx, sz = fl["c"][0], fl["c"][2], fl["s"][0] - 2, fl["s"][2] - 2
        gates = [i for i in g["parts"] if i["n"] == "Blocker"]
        ex = max(gates, key=lambda i: i["c"][2])["c"][0]
        eye = (ex * .55 + cx * .45, 5.6, cz + sz / 2 - 1.2); look = (cx - (ex - cx) * .15, 4.2, cz - sz / 2)
    for it in g["parts"]:
        add(it, 1.0, eye, 170)
    # the player's torch
    d = (Vector(look) - Vector(eye)).normalized()
    sk.light("SPOT", Vector(eye) + Vector((.7, -.6, 0)), 5200, (1, .9, .76), .12, look=look, angle=.75, blend=.8)
    sk.camera(eye, look, 72)
    sk.render(os.path.abspath(sys.argv[2]))


if __name__ == "__main__":
    main()
