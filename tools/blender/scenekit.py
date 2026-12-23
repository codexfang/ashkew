"""Turns Ashkew meshes and Roblox-style parts into Blender objects, with materials that
approximate Roblox's built-in ones. Used for previews and for the store artwork."""
import json, math, os
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
R2B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Y-up to Z-up
_meshes, _mats, _data = {}, {}, None

# material -> (roughness, metallic, noise scale, colour variation, bump, stretch)
LOOK = {
    "Wood": (.55, 0, 2.2, .35, .25, (1, 9, 1)), "WoodPlanks": (.5, 0, 1.2, .45, .35, (7, 1, 1)),
    "Metal": (.32, .85, 3, .12, .05, (1, 1, 1)), "CorrodedMetal": (.75, .5, 2.2, .55, .5, (1, 1, 1)),
    "DiamondPlate": (.4, .8, 5, .15, .4, (1, 1, 1)), "Fabric": (.95, 0, 16, .14, .25, (1, 1, 1)),
    "Carpet": (1, 0, 22, .3, .6, (1, 1, 1)), "Leather": (.42, 0, 9, .2, .25, (1, 1, 1)),
    "Plaster": (.9, 0, 1.6, .16, .2, (1, 1, 1)), "Concrete": (.9, 0, 1.1, .28, .35, (1, 1, 1)),
    "Asphalt": (.35, 0, 14, .4, .4, (1, 1, 1)), "CeramicTiles": (.18, 0, 1, .1, 0, (1, 1, 1)),
    "Marble": (.15, 0, .8, .2, 0, (1, 1, 1)), "Brick": (.9, 0, 1, .3, .3, (1, 1, 1)),
    "Ground": (1, 0, 1.5, .5, .8, (1, 1, 1)), "LeafyGrass": (1, 0, 4, .6, .9, (1, 1, 1)),
    "Rubber": (.6, 0, 6, .1, .05, (1, 1, 1)), "RoofShingles": (.9, 0, 1.6, .4, .5, (1, 5, 1)),
}


def material(name, color, transparency=0.0, vcol=False, strength=6.0):
    key = (name, tuple(round(c, 3) for c in color), round(transparency, 2), vcol, strength)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in color]
    rough, metal, scale, var, bump, stretch = LOOK.get(name, (.45, 0, 3, .05, 0, (1, 1, 1)))
    if name == "Neon":
        b.inputs["Base Color"].default_value = (*lin, 1)
        b.inputs["Emission Color"].default_value = (*lin, 1)
        b.inputs["Emission Strength"].default_value = strength
    else:
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        if name == "Glass":
            b.inputs["Roughness"].default_value = .05
            transparency = max(transparency, .55)
        co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = [scale * s * .35 for s in stretch]
        nz = nt.nodes.new("ShaderNodeTexNoise"); nz.inputs["Detail"].default_value = 6
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        nt.links.new(geo.outputs["Position"], mp.inputs["Vector"])
        nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
        ramp = nt.nodes.new("ShaderNodeMapRange")
        ramp.inputs["From Min"].default_value, ramp.inputs["From Max"].default_value = .3, .7
        ramp.inputs["To Min"].default_value, ramp.inputs["To Max"].default_value = 1 - var, 1 + var * .4
        nt.links.new(nz.outputs[0], ramp.inputs["Value"])
        val = ramp.outputs["Result"]
        if name in ("CeramicTiles", "Brick"):
            br = nt.nodes.new("ShaderNodeTexBrick")
            br.inputs["Scale"].default_value = 1
            br.inputs["Mortar Size"].default_value = .035
            br.offset = 0 if name == "CeramicTiles" else .5
            br.inputs["Brick Width"].default_value = 1 if name == "CeramicTiles" else 1.6
            br.inputs["Row Height"].default_value = 1 if name == "CeramicTiles" else .6
            br.inputs["Color1"].default_value = br.inputs["Color2"].default_value = (1, 1, 1, 1)
            br.inputs["Mortar"].default_value = (.28, .27, .25, 1)
            uv = nt.nodes.new("ShaderNodeUVMap")
            nt.links.new(uv.outputs[0], br.inputs["Vector"])
            mx = nt.nodes.new("ShaderNodeVectorMath"); mx.operation = "SCALE"
            nt.links.new(br.outputs["Color"], mx.inputs[0]); nt.links.new(val, mx.inputs["Scale"])
            val = mx.outputs[0]
        mul = nt.nodes.new("ShaderNodeVectorMath"); mul.operation = "MULTIPLY"
        mul.inputs[1].default_value = lin
        nt.links.new(val, mul.inputs[0])
        out = mul.outputs[0]
        if vcol:
            at = nt.nodes.new("ShaderNodeVertexColor"); at.layer_name = "Col"
            m2 = nt.nodes.new("ShaderNodeVectorMath"); m2.operation = "MULTIPLY"
            nt.links.new(out, m2.inputs[0]); nt.links.new(at.outputs[0], m2.inputs[1])
            out = m2.outputs[0]
        nt.links.new(out, b.inputs["Base Color"])
        if bump:
            bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump
            bp.inputs["Distance"].default_value = .1
            nt.links.new(nz.outputs[0], bp.inputs["Height"]); nt.links.new(bp.outputs[0], b.inputs["Normal"])
        b.inputs["Alpha"].default_value = 1 - transparency
    _mats[key] = m
    return m


def mesh_data(name):
    global _data
    if _data is None:
        _data = {m["name"]: m for m in json.load(open(os.path.join(ROOT, "build", "meshes.json")))}
    if name not in _meshes:
        d = _data[name]
        me = bpy.data.meshes.new(name)
        me.from_pydata(d["verts"], [], [t[0] for t in d["tris"]])
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(d["colors"]):
            ca.data[i].color = (*[(x / 255) ** 2.2 for x in c], 1)
        me.shade_smooth()
        me.normals_split_custom_set([[x / 127 for x in d["normals"][n]] for t in d["tris"] for n in t[1]])
        _meshes[name] = me
    return _meshes[name], _data[name]


def add_mesh(name, xf, color=(1, 1, 1), mat=None, scale=(1, 1, 1), transparency=0):
    me, d = mesh_data(name)
    o = bpy.data.objects.new(name, me.copy())
    o.data.materials.append(material(mat or d["material"], color, transparency, True))
    o.matrix_world = R2B @ xf @ Matrix.Diagonal((*scale, 1))
    bpy.context.collection.objects.link(o)
    return o


def setup(w, h, samples, exposure=0.0, world=(0, 0, 0), strength=1.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear(); _meshes.clear()
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = samples
    s.cycles.use_denoising = True; s.cycles.max_bounces = 5; s.cycles.use_adaptive_sampling = True
    s.render.resolution_x, s.render.resolution_y = w, h
    s.view_settings.view_transform = "AgX"; s.view_settings.exposure = exposure
    wd = bpy.data.worlds.new("w"); s.world = wd; wd.use_nodes = True
    wd.node_tree.nodes["Background"].inputs[0].default_value = (*world, 1)
    wd.node_tree.nodes["Background"].inputs[1].default_value = strength
    return s


def camera(pos, look, fov=70, ortho=None):
    c = bpy.data.cameras.new("cam"); o = bpy.data.objects.new("cam", c)
    p, l = (R2B @ Vector((*pos, 1))).to_3d(), (R2B @ Vector((*look, 1))).to_3d()
    o.matrix_world = Matrix.Translation(p) @ (l - p).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    c.sensor_fit = "VERTICAL"; c.angle = math.radians(fov); c.clip_end = 3000; c.clip_start = .05
    if ortho:
        c.type = "ORTHO"; c.ortho_scale = ortho
    bpy.context.collection.objects.link(o); bpy.context.scene.camera = o
    return o


def light(kind, pos, power, color=(1, 1, 1), size=.4, look=None, angle=1.0, blend=.5):
    l = bpy.data.lights.new("l", kind); l.energy = power; l.color = color
    if kind == "AREA": l.size = size
    elif kind in ("POINT", "SPOT"): l.shadow_soft_size = size
    if kind == "SPOT": l.spot_size = angle; l.spot_blend = blend
    o = bpy.data.objects.new("l", l); p = (R2B @ Vector((*pos, 1))).to_3d(); o.location = p
    if look:
        o.rotation_euler = ((R2B @ Vector((*look, 1))).to_3d() - p).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(o)
    return o


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
