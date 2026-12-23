"""Every Ashkew mesh, modelled from scratch in code. Units are studs; Y is up; -Z faces the player."""
import math, random
import bpy  # noqa: F401  (must load before bmesh and mathutils)
from mathutils import Matrix, Vector, noise
from meshkit import Prop, V, rgb, TAU

WOOD = rgb(168, 128, 92); DARK = rgb(96, 68, 48); BRASS = rgb(214, 178, 96); STEEL = rgb(190, 195, 198)
CREAM = rgb(226, 214, 188); BLACK = rgb(26, 25, 27); RUST = rgb(130, 74, 44)
PROPS = []


def prop(fn):
    PROPS.append(fn)
    return fn


def panel(p, c, w, h, d=0.08, color=None, z=1):
    """Raised cabinet panel with a moulded edge, facing -Z (z=1) or +Z (z=-1)."""
    x, y, zz = c
    p.box((x, y, zz), (w, h, d), 0.05, 2, color)
    p.box((x, y, zz - z * d * 0.6), (w * 0.8, h * 0.74, d), 0.06, 2, color)


# ---- Bedroom ---------------------------------------------------------------------------
@prop
def BedFrame():
    p = Prop("BedFrame", "Wood"); p.color = WOOD
    p.box((0, 2.0, 3.55), (5.6, 3.4, 0.28), 0.08, 3, DARK)
    p.box((0, 3.8, 3.52), (5.9, 0.3, 0.46), 0.12, 3, DARK)
    for x in (-1.75, 0, 1.75):
        panel(p, (x, 2.55, 3.38), 1.5, 1.7, 0.1)
    for x in (-2.75, 2.75):
        p.box((x, 0.95, 0), (0.22, 0.75, 7.0), 0.05)
        p.lathe((x, 0, -3.5), [(0.12, 0), (0.17, 0.2), (0.1, 0.35), (0.2, 0.6), (0.2, 1.7), (0.12, 1.8), (0.22, 2.0), (0.1, 2.2), (0.01, 2.25)], 14, DARK)
        p.lathe((x, 0, 3.5), [(0.12, 0), (0.2, 0.3), (0.2, 3.9), (0.24, 4.1), (0.08, 4.3), (0.01, 4.35)], 14, DARK)
    p.box((0, 1.05, -3.5), (5.4, 0.9, 0.2), 0.06, 2, DARK)
    return p


@prop
def BedMattress():
    p = Prop("BedMattress", "Plaster", 60)
    def warp(v):
        s = lambda x: math.copysign(abs(x) ** 0.28, x)
        return V(s(v.x), s(v.y), s(v.z))
    p.ball((0, 1.55, 0), (2.6, 0.5, 3.4), 4, CREAM, warp)
    # Blanket: slept in, dragged to one side, folded back at the pillow end.
    def f(u, v):
        x = (u - 0.5) * 6.7
        z = -3.62 + v * 4.9
        over = max(0, abs(x) - 2.66)
        y = 2.1 - min(over, 0.05) * 2 - over * 1.6 + 0.1
        x = math.copysign(min(abs(x), 2.66 + over * 0.16), x)
        w = noise.noise(V(u * 5, v * 6, 1)) * 0.17 + abs(noise.noise(V(u * 9 + v * 6, v * 4, 4))) * 0.16
        fold = math.exp(-((v - 0.95) / 0.05) ** 2) * 0.2
        if z < -3.4:
            y -= (-3.4 - z) * 3.4
            z = -3.52
        return V(x + w * 0.2, y + w * (0.4 if over else 1) + fold, z + 0.25 * math.sin(u * 5))
    p.sheet(40, 34, f, colorfn=lambda c: rgb(150, 78, 62) if int((c.x + 9) * 1.4) % 3 else rgb(178, 140, 96), thick=0.07)
    return p


@prop
def Pillow():
    p = Prop("Pillow", "Plaster", 70); p.color = rgb(232, 226, 208)
    def w(v):
        pinch = 1 - 0.28 * (abs(v.x) * abs(v.z)) ** 0.8
        s = lambda x, k: math.copysign(abs(x) ** k, x)
        d = noise.noise(v * 2.2) * 0.12
        return V(s(v.x, 0.45) * (0.92 + 0.08 * abs(v.z)), v.y * pinch + d - 0.35 * math.exp(-6 * (v.x ** 2 + v.z ** 2)) * (v.y > 0), s(v.z, 0.5))
    p.ball((0, 0, 0), (1.15, 0.34, 0.72), 4, None, w)
    return p


@prop
def Nightstand():
    p = Prop("Nightstand", "Wood"); p.color = WOOD
    p.box((0, 1.2, 0), (1.9, 1.7, 1.5), 0.05)
    p.box((0, 2.12, 0), (2.15, 0.16, 1.75), 0.06, 3, DARK)
    for y in (0.8, 1.55):
        panel(p, (0, y, -0.77), 1.65, 0.62, 0.07)
        p.ball((0, y, -0.93), (0.09, 0.09, 0.09), 2, BRASS)
    for x in (-0.8, 0.8):
        for z in (-0.6, 0.6):
            p.lathe((x, 0, z), [(0.06, 0), (0.12, 0.2), (0.1, 0.4)], 8, DARK)
    return p


@prop
def LampBase():
    p = Prop("LampBase", "SmoothPlastic", 50); p.color = rgb(108, 132, 120)
    p.lathe((0, 0, 0), [(0.5, 0), (0.52, 0.08), (0.3, 0.16), (0.2, 0.26), (0.42, 0.55), (0.5, 0.85), (0.4, 1.15), (0.16, 1.4), (0.12, 1.5)], 24)
    p.cyl((0, 1.75, 0), 0.05, 0.6, 8, BRASS)
    return p


@prop
def LampShade():
    p = Prop("LampShade", "Plaster", 60, ao=0.3); p.color = rgb(238, 214, 164)
    pleat = lambda a, i: 1 + 0.018 * math.cos(a * 30)
    p.lathe((0, 0, 0), [(0.92, -0.6), (0.56, 0.6), (0.53, 0.6), (0.89, -0.6), (0.92, -0.6)], 60, ripple=pleat, cap=False)
    p.lathe((0, 0, 0), [(0.94, -0.62), (0.955, -0.58), (0.94, -0.54)], 40, DARK, cap=False)
    return p


@prop
def Chair():
    p = Prop("Chair", "Wood"); p.color = WOOD
    p.box((0, 1.5, 0), (1.55, 0.16, 1.5), 0.07, 3)
    for x in (-0.62, 0.62):
        p.tube([(x, 1.5, -0.6), (x * 1.08, 0.7, -0.66), (x * 1.12, 0, -0.72)], [0.1, 0.085, 0.06], 8, DARK)
        p.tube([(x * 1.1, 0, 0.8), (x, 1.4, 0.64), (x, 2.6, 0.72), (x, 3.5, 0.95)], [0.06, 0.1, 0.09, 0.07], 8, DARK)
        p.tube([(x, 0.55, -0.66), (x, 0.55, 0.74)], 0.045, 6, DARK)
    p.tube([(-0.62, 0.8, 0), (0.62, 0.8, 0)], 0.045, 6, DARK)
    for y, z in ((3.35, 0.92), (2.75, 0.76)):
        p.box((0, y, z), (1.35, 0.3, 0.09), 0.04, 2, None, (0.22, 0, 0))
    for x in (-0.4, -0.13, 0.13, 0.4):
        p.tube([(x, 1.55, 0.66), (x, 2.6, 0.74)], 0.04, 6)
    return p


@prop
def Armchair():
    p = Prop("Armchair", "Plaster", 60); p.color = rgb(112, 92, 62)
    s = lambda x, k: math.copysign(abs(x) ** k, x)
    def cushion(c, sz, k=0.3, a=0.05):
        p.ball(c, sz, 3, None, lambda v: V(s(v.x, k), s(v.y, k), s(v.z, k)) + Vector(noise.noise_vector(v * 2 + Vector(c))) * a)
    cushion((0, 0.95, 0.1), (1.35, 0.55, 1.2)); cushion((0, 1.62, -0.1), (1.0, 0.28, 1.05), 0.4)
    cushion((0, 2.35, 1.0), (1.25, 1.35, 0.36), 0.35)
    for x in (-1.32, 1.32):
        cushion((x, 1.35, 0.05), (0.3, 0.85, 1.22), 0.35)
        for z in (-0.9, 0.95):
            p.cyl((x * 0.9, 0.2, z), 0.1, 0.4, 8, DARK)
    return p


@prop
def Television():
    p = Prop("Television", "SmoothPlastic"); p.color = rgb(104, 76, 54)
    p.box((0, 1.0, 0.25), (2.7, 2.0, 1.4), 0.1, 3)
    p.box((0, 1.0, 1.1), (1.8, 1.4, 0.7), 0.2, 3, BLACK)
    p.box((-0.32, 1.02, -0.48), (1.96, 1.74, 0.16), 0.08, 3, rgb(40, 38, 36))
    p.box((1.0, 1.0, -0.47), (0.56, 1.74, 0.1), 0.04, 2, rgb(58, 54, 48))
    for y in (1.5, 1.05):
        p.cyl((1.0, y, -0.58), 0.17, 0.14, 16, STEEL, "Z")
        p.box((1.0, y, -0.67), (0.05, 0.28, 0.06), 0.01, 1, BLACK)
    for i in range(6):
        p.box((1.0, 0.65 - i * 0.075, -0.53), (0.42, 0.028, 0.04), 0.005, 1, BLACK)
    for x in (-0.85, 0.85):
        p.tube([(x * 0.05, 2.0, 0.3), (x, 3.5, 0.42)], 0.022, 5, STEEL)
    p.ball((0, 2.03, 0.3), (0.3, 0.14, 0.3), 2, BLACK)
    for x in (-1.1, 1.1):
        p.cyl((x, -0.04, 0), 0.08, 0.12, 8, BLACK)
    return p


@prop
def Telephone():
    p = Prop("Telephone", "SmoothPlastic", 45); p.color = rgb(150, 28, 24)
    p.box((0, 0.24, 0), (0.95, 0.42, 0.95), 0.12, 3, None, (0.0, 0, 0), (0.72, 0.62))
    p.cyl((0, 0.42, -0.2), 0.27, 0.08, 24, CREAM)
    for k in range(10):
        a = 0.5 + k * 0.5
        p.cyl((0.18 * math.cos(a), 0.47, -0.2 + 0.18 * math.sin(a)), 0.038, 0.03, 8, BLACK)
    for x in (-0.24, 0.24):
        p.box((x, 0.52, 0.22), (0.1, 0.22, 0.26), 0.03)
    p.tube([(-0.55, 0.62, 0.22), (-0.35, 0.72, 0.22), (0.35, 0.72, 0.22), (0.55, 0.62, 0.22)], [0.09, 0.075, 0.075, 0.09], 10)
    for x in (-0.55, 0.55):
        p.cyl((x, 0.58, 0.22), 0.15, 0.16, 14)
    p.tube([(-0.5 - 0.1 * math.sin(i * 0.9), 0.5 - i * 0.012, 0.3 + i * 0.012 + 0.05 * math.cos(i * 1.9)) for i in range(36)], 0.018, 5, BLACK)
    return p


@prop
def Dresser():
    p = Prop("Dresser", "Wood"); p.color = WOOD
    p.box((0, 1.6, 0), (4.6, 2.6, 1.6), 0.05)
    p.box((0, 2.98, 0), (4.9, 0.18, 1.85), 0.07, 3, DARK)
    for y in (0.75, 1.6, 2.45):
        for x in (-1.12, 1.12):
            panel(p, (x, y, -0.82), 2.1, 0.74, 0.07)
            for dx in (-0.5, 0.5):
                p.tube([(x + dx - 0.14, y, -0.92), (x + dx, y - 0.07, -0.99), (x + dx + 0.14, y, -0.92)], 0.025, 5, BRASS)
    for x in (-2.1, 2.1):
        for z in (-0.6, 0.6):
            p.box((x, 0.16, z), (0.26, 0.34, 0.26), 0.05, 2, DARK)
    return p


@prop
def Wardrobe():
    """Louvred closet. Doubles as the hiding spot, so its slats are real gaps."""
    p = Prop("Wardrobe", "Wood"); p.color = rgb(120, 88, 62)
    p.box((0, 3.7, 0.95), (3.4, 7.4, 0.12), 0.03, 1, DARK)
    for x in (-1.66, 1.66):
        p.box((x, 3.7, 0), (0.14, 7.4, 2.0), 0.04, 2)
    p.box((0, 7.45, -0.02), (3.7, 0.24, 2.2), 0.09, 3, DARK)
    p.box((0, 0.12, 0), (3.5, 0.24, 2.05), 0.05, 2, DARK)
    for x in (-0.8, 0.8):
        for dx in (-0.68, 0.68):
            p.box((x + dx, 3.75, -0.98), (0.2, 6.9, 0.12), 0.03)
        for y in (0.42, 2.9, 7.05):
            p.box((x, y, -0.98), (1.2, 0.3 if y != 2.9 else 0.22, 0.12), 0.03)
        panel(p, (x, 1.65, -0.97), 1.15, 2.2, 0.08)
        for i in range(15):
            p.box((x, 3.2 + i * 0.255, -0.97), (1.2, 0.2, 0.035), 0.01, 1, None, (0.65, 0, 0))
        p.ball((x * 0.16, 3.1, -1.12), (0.08, 0.08, 0.08), 2, BRASS)
    return p


@prop
def DoorPanel():
    p = Prop("DoorPanel", "Wood", collision="Box"); p.color = rgb(140, 98, 66)
    p.box((0, 0, 0), (3.8, 7.8, 0.22), 0.03, 2)
    for x in (-0.86, 0.86):
        for y, h in ((2.75, 1.5), (0.75, 1.9), (-2.05, 2.7)):
            for z in (1, -1):
                panel(p, (x, y, -z * 0.12), 1.4, h, 0.07, None, z)
    return p


@prop
def DoorKnob():
    p = Prop("DoorKnob", "Metal", 50); p.color = BRASS
    p.lathe((0, 0, 0), [(0.2, 0), (0.2, 0.04), (0.08, 0.07), (0.07, 0.2), (0.18, 0.26), (0.2, 0.34), (0.14, 0.43), (0.01, 0.45)], 18, None, "Z")
    return p


@prop
def Sconce():
    p = Prop("Sconce", "Metal", 50); p.color = rgb(170, 134, 72)
    p.lathe((0, 0, 0.02), [(0.01, -0.1), (0.24, -0.08), (0.28, 0), (0.28, 0.04)], 18, None, "Z")
    p.tube([(0, 0, -0.05), (0, -0.2, -0.3), (0, -0.12, -0.55), (0, 0.1, -0.6)], 0.045, 8)
    p.lathe((0, 0.08, -0.6), [(0.05, 0), (0.18, 0.05), (0.2, 0.12), (0.09, 0.14)], 16)
    return p


@prop
def SconceGlass():
    p = Prop("SconceGlass", "SmoothPlastic", 60, ao=0.2); p.color = rgb(255, 232, 190)
    p.lathe((0, 0, 0), [(0.14, 0), (0.3, 0.16), (0.33, 0.36), (0.24, 0.58), (0.3, 0.7), (0.27, 0.7), (0.2, 0.56)], 22, ripple=lambda a, i: 1 + 0.05 * math.cos(a * 11) * (i > 3), cap=False)
    return p


@prop
def Suitcase():
    p = Prop("Suitcase", "Leather"); p.color = rgb(118, 72, 42)
    p.box((0, 0.95, 0), (2.5, 1.75, 0.72), 0.13, 3)
    p.box((0, 0.95, 0), (2.54, 1.79, 0.05), 0.02, 1, DARK)
    for x in (-0.75, 0.75):
        p.box((x, 0.95, 0), (0.17, 1.82, 0.77), 0.02, 1, DARK)
        p.box((x, 1.62, -0.4), (0.22, 0.2, 0.05), 0.02, 1, BRASS)
    p.tube([(-0.34, 1.82, 0), (-0.28, 2.05, 0), (0.28, 2.05, 0), (0.34, 1.82, 0)], 0.055, 7, DARK)
    for x in (-1.16, 1.16):
        for y in (0.16, 1.74):
            p.ball((x, y, 0), (0.14, 0.14, 0.38), 2, BRASS)
    return p


@prop
def ClockBody():
    p = Prop("ClockBody", "Wood", 50); p.color = DARK
    p.lathe((0, 0, 0), [(0.01, 0.12), (1.0, 0.12), (1.12, 0.06), (1.16, -0.06), (1.08, -0.16), (0.96, -0.12), (0.94, 0.0)], 36, None, "Z", cap=False)
    return p


@prop
def PictureFrame():
    p = Prop("PictureFrame", "Wood"); p.color = rgb(172, 134, 66)
    w, h = 4.2, 3.0
    for y in (-h / 2, h / 2):
        p.box((0, y, 0), (w + 0.5, 0.32, 0.22), 0.09, 3); p.box((0, y, -0.08), (w + 0.3, 0.12, 0.2), 0.05, 2)
    for x in (-w / 2, w / 2):
        p.box((x, 0, 0), (0.32, h + 0.5, 0.22), 0.09, 3); p.box((x, 0, -0.08), (0.12, h + 0.3, 0.2), 0.05, 2)
        for y in (-h / 2, h / 2):
            p.ball((x, y, -0.1), (0.26, 0.26, 0.14), 2)
    return p


@prop
def Radiator():
    p = Prop("Radiator", "Metal"); p.color = rgb(186, 180, 164)
    for i in range(11):
        x = (i - 5) * 0.31
        p.tube([(x, 0.35, 0.16), (x, 0.3, -0.16), (x, 1.9, -0.16), (x, 2.0, 0), (x, 1.9, 0.16), (x, 0.4, 0.16)], 0.115, 8)
    for y in (0.42, 1.8):
        p.tube([(-1.8, y, 0), (1.8, y, 0)], 0.07, 8)
    p.tube([(1.75, 0.42, 0), (2.05, 0.42, 0), (2.05, 0, 0)], 0.075, 8, RUST)
    p.cyl((2.05, 0.62, 0), 0.13, 0.2, 10, BLACK)
    return p


@prop
def CeilingFan():
    p = Prop("CeilingFan", "Wood"); p.color = DARK
    p.cyl((0, 0.9, 0), 0.05, 1.2, 8, BRASS)
    p.lathe((0, 0, 0), [(0.01, -0.25), (0.3, -0.18), (0.42, 0), (0.4, 0.2), (0.15, 0.36)], 20, BRASS)
    for k in range(5):
        a = TAU * k / 5
        p.xf = Matrix.Rotation(a, 4, "Y")
        p.box((0.75, 0.02, 0), (0.7, 0.05, 0.12), 0.02, 1, BRASS)
        p.box((2.0, 0.03, 0), (2.1, 0.06, 0.62), 0.03, 2, None, (0.18, 0, 0))
    return p


# ---- Lobby -----------------------------------------------------------------------------
@prop
def FrontDesk():
    p = Prop("FrontDesk", "Wood", collision="Box"); p.color = rgb(126, 84, 54)
    p.box((0, 1.65, 0.1), (11, 3.3, 1.9), 0.05)
    p.box((0, 3.42, -0.1), (11.5, 0.22, 2.7), 0.09, 3, DARK)
    p.box((0, 0.22, -0.92), (11.1, 0.44, 0.2), 0.05, 2, DARK)
    for i in range(5):
        panel(p, ((i - 2) * 2.15, 1.85, -0.9), 1.9, 2.3, 0.1)
    for i in range(6):
        p.lathe(((i - 2.5) * 2.15, 0.44, -0.98), [(0.12, 0), (0.09, 0.3), (0.12, 1.4), (0.09, 2.6), (0.14, 2.85)], 10, DARK)
    return p


@prop
def DeskBell():
    p = Prop("DeskBell", "Metal", 50); p.color = BRASS
    p.lathe((0, 0, 0), [(0.36, 0), (0.38, 0.05), (0.3, 0.09)], 24, DARK)
    p.lathe((0, 0.1, 0), [(0.33, 0), (0.31, 0.1), (0.22, 0.21), (0.06, 0.27), (0.045, 0.29), (0.045, 0.37), (0.07, 0.39), (0.01, 0.42)], 24)
    return p


@prop
def KeyRack():
    p = Prop("KeyRack", "Wood"); p.color = rgb(112, 74, 48)
    p.box((0, 0, 0.1), (6.4, 3.9, 0.1), 0.02, 1, DARK)
    for i in range(7):
        p.box(((i - 3) * 1.05, 0, -0.1), (0.08, 3.9, 0.42), 0.02, 1)
    for j in range(5):
        p.box((0, (j - 2) * 0.95, -0.1), (6.4, 0.08, 0.42), 0.02, 1)
    for i in range(6):
        for j in range(4):
            if (i, j) == (2, 1):
                continue  # one key is always missing
            x, y = (i - 2.5) * 1.05, (j - 1.5) * 0.95
            p.tube([(x, y + 0.22, 0.05), (x, y + 0.2, -0.1)], 0.025, 5, BRASS)
            p.box((x, y - 0.12, -0.08), (0.24, 0.42, 0.05), 0.04, 2, rgb(150, 40, 32), (0, 0, 0.08 * ((i * 7 + j * 3) % 5 - 2)))
    return p


@prop
def DeadPlant():
    p = Prop("DeadPlant", "Plaster", 60); p.color = rgb(112, 92, 52)
    p.lathe((0, 0, 0), [(0.5, 0), (0.62, 0.1), (0.74, 1.0), (0.84, 1.1), (0.84, 1.25), (0.7, 1.25), (0.66, 1.05)], 20, rgb(120, 62, 42))
    p.cyl((0, 1.03, 0), 0.68, 0.08, 18, rgb(44, 32, 24))
    r = random.Random(4)
    for k in range(17):
        a = r.uniform(0, TAU); h = r.uniform(1.6, 3.4); o = r.uniform(0.7, 1.7)
        pts = [(math.cos(a) * o * t ** 1.6, 1.0 + h * math.sin(min(t * 2.05, 2.75)) , math.sin(a) * o * t ** 1.6) for t in [i / 7 for i in range(8)]]
        p.tube(pts, [0.045, 0.045, 0.04, 0.07, 0.11, 0.1, 0.06, 0.01], 4, r.choice([rgb(112, 92, 52), rgb(84, 74, 42), rgb(74, 58, 36)]))
    return p


# ---- Laundry ---------------------------------------------------------------------------
@prop
def Washer():
    p = Prop("Washer", "Metal", collision="Box"); p.color = rgb(214, 212, 202)
    p.box((0, 1.7, 0), (2.7, 3.4, 2.5), 0.08, 3)
    p.box((0, 3.08, -1.2), (2.6, 0.55, 0.16), 0.04, 2, rgb(150, 156, 158))
    p.lathe((0, 1.55, -1.25), [(0.74, 0.05), (0.8, -0.16), (0.94, -0.2), (1.06, -0.1), (1.04, 0.02)], 32, STEEL, "Z", cap=False)
    p.xf = Matrix.Identity(4)
    p.box((1.05, 1.55, -1.42), (0.14, 0.5, 0.14), 0.04, 2, BLACK)
    for x in (-0.95, -0.55, 0.95):
        p.cyl((x, 3.1, -1.32), 0.13, 0.12, 14, BLACK, "Z")
    p.box((0.2, 3.1, -1.3), (0.7, 0.2, 0.04), 0.01, 1, BLACK)
    p.box((0, 0.2, -1.25), (2.5, 0.3, 0.06), 0.02, 1, BLACK)
    return p


@prop
def LaundryCart():
    p = Prop("LaundryCart", "Plaster", 55); p.color = rgb(206, 200, 184)
    def f(u, v):
        a = u * TAU
        k = 1 / max(abs(math.cos(a)) ** 6 + abs(math.sin(a)) ** 6, 1e-6) ** (1 / 6)
        s = 0.86 + 0.14 * v
        return V(math.cos(a) * k * 1.6 * s, 0.7 + v * 2.2, math.sin(a) * k * 1.05 * s) + V(1, 0, 1) * noise.noise(V(u * 9, v * 3, 2)) * 0.08
    p.sheet(36, 8, f, thick=0.05)
    p.box((0, 0.72, 0), (2.7, 0.08, 1.7), 0.02, 1, DARK)
    p.tube([(-1.6, 2.92, -1.05), (1.6, 2.92, -1.05), (1.6, 2.92, 1.05), (-1.6, 2.92, 1.05), (-1.6, 2.92, -1.04)], 0.06, 8, STEEL)
    p.ball((0.1, 2.75, 0), (1.35, 0.62, 0.85), 4, rgb(222, 218, 206), lambda v: v * (1 + 0.28 * noise.noise(v * 2.4) + 0.16 * abs(noise.noise(v * 6))))
    for x in (-1.25, 1.25):
        for z in (-0.75, 0.75):
            p.tube([(x, 0.7, z), (x, 0.36, z)], 0.05, 6, STEEL)
            p.cyl((x, 0.2, z), 0.2, 0.12, 12, BLACK, "X")
    return p


@prop
def HangingSheet():
    p = Prop("HangingSheet", "Plaster", 70); p.color = rgb(224, 220, 206)
    def f(u, v):
        x = (u - 0.5) * 5.4
        fold = math.sin(u * 21) * 0.13 + math.sin(u * 47 + 1) * 0.05 + noise.noise(V(u * 4, v * 3, 0)) * 0.25
        return V(x, -v * (5.6 + 0.35 * noise.noise(V(u * 6, 3, 0))), fold * (0.25 + 0.9 * v))
    p.sheet(48, 22, f, thick=0.03, colorfn=lambda c: rgb(150, 128, 92) if c.y < -4.7 + 0.6 * noise.noise(c * 0.8) else rgb(224, 220, 206))
    return p


@prop
def SheetFigure():
    """The same sheet, but something is standing under it."""
    p = Prop("SheetFigure", "Plaster", 70); p.color = rgb(224, 220, 206)
    prof = [(0.02, 6.0), (0.34, 5.92), (0.52, 5.6), (0.55, 5.2), (0.46, 4.85), (0.6, 4.6), (1.0, 4.35), (1.12, 4.0), (1.0, 3.2), (1.05, 2.4), (1.2, 1.4), (1.38, 0.5), (1.5, 0.02)]
    fold = lambda a, i: 1 + (max(0, i - 5) / 8) * (0.16 * math.sin(a * 9) + 0.08 * math.sin(a * 17 + 1)) - (0.35 * abs(math.sin(a)) if 5 <= i <= 9 else 0.1 * abs(math.sin(a)))
    p.lathe((0, 0, 0), prof, 56, ripple=fold, cap=False)
    for x in (-0.19, 0.19):  # the cloth sinks in where the eyes should be
        for v in p.bm.verts:
            d = (v.co - Vector((x, 5.5, -0.5))).length
            if d < 0.3:
                v.co.z += 0.24 * (1 - d / 0.3)
    p.displace(0.05, 2.2)
    return p


# ---- Diner -----------------------------------------------------------------------------
@prop
def DinerStool():
    p = Prop("DinerStool", "Metal", 45); p.color = STEEL
    p.lathe((0, 0, 0), [(0.62, 0), (0.62, 0.05), (0.2, 0.18), (0.11, 0.4), (0.11, 2.2), (0.3, 2.35), (0.72, 2.4), (0.76, 2.5), (0.72, 2.6)], 26)
    p.lathe((0, 2.55, 0), [(0.72, 0), (0.78, 0.12), (0.7, 0.28), (0.4, 0.36), (0.01, 0.36)], 26, rgb(150, 26, 26))
    p.lathe((0, 0.85, 0), [(0.46, 0), (0.5, 0.04), (0.46, 0.08), (0.42, 0.04), (0.46, 0)], 22, None, cap=False)
    return p


@prop
def DinerBooth():
    p = Prop("DinerBooth", "Leather", 50, collision="Box"); p.color = rgb(150, 30, 28)
    p.box((0, 0.6, 0), (5.2, 1.2, 1.8), 0.05, 2, DARK)
    p.box((0, 1.45, -0.2), (5.2, 0.5, 2.0), 0.18, 4)
    p.box((0, 2.9, 0.8), (5.2, 2.6, 0.45), 0.18, 4, None, (0.08, 0, 0))
    for i in range(9):
        p.box(((i - 4) * 0.57, 2.95, 0.58), (0.5, 2.3, 0.22), 0.1, 3, None, (0.08, 0, 0))
    p.box((0, 4.22, 0.92), (5.3, 0.14, 0.55), 0.05, 2, STEEL)
    return p


@prop
def DinerTable():
    p = Prop("DinerTable", "SmoothPlastic", 45); p.color = rgb(222, 216, 200)
    p.box((0, 2.9, 0), (4.6, 0.16, 2.6), 0.05, 2)
    p.box((0, 2.9, 0), (4.7, 0.1, 2.7), 0.04, 2, STEEL)
    p.lathe((0, 0, 0), [(0.95, 0), (0.95, 0.06), (0.25, 0.22), (0.15, 0.45), (0.15, 2.6), (0.5, 2.82)], 20, STEEL)
    return p


@prop
def Jukebox():
    p = Prop("Jukebox", "SmoothPlastic", 45, collision="Box"); p.color = rgb(92, 40, 30)
    n = 18
    for r, d, zc, c in ((1.75, 1.9, 0.1, rgb(92, 40, 30)), (1.45, 0.3, -0.95, rgb(56, 26, 22))):
        import bmesh
        t = bmesh.new()
        pts = [(-r, 0)] + [(-r * math.cos(math.pi * i / n), 3.6 + r * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(r, 0)]
        a = [t.verts.new((x, y, zc - d / 2)) for x, y in pts]; b = [t.verts.new((x, y, zc + d / 2)) for x, y in pts]
        t.faces.new(list(reversed(a))); t.faces.new(b)
        for i in range(len(pts)):
            j = (i + 1) % len(pts); t.faces.new((a[i], a[j], b[j], b[i]))
        p._merge(t, c)
    for r in (1.62, 1.32):
        p.tube([(-r, 0.4, -0.98)] + [(-r * math.cos(math.pi * i / 16), 3.6 + r * math.sin(math.pi * i / 16), -0.98) for i in range(17)] + [(r, 0.4, -0.98)], 0.055, 7, STEEL)
    p.box((0, 2.75, -1.12), (2.3, 0.7, 0.24), 0.05, 2, STEEL, (-0.4, 0, 0))
    for i in range(12):
        p.box(((i - 5.5) * 0.18, 2.78, -1.24), (0.11, 0.16, 0.08), 0.02, 1, CREAM, (-0.4, 0, 0))
    for i in range(7):
        p.box(((i - 3) * 0.32, 1.3, -1.12), (0.1, 1.7, 0.1), 0.03, 2, BRASS)
    return p


@prop
def CoffeeMachine():
    p = Prop("CoffeeMachine", "Metal"); p.color = STEEL
    p.box((0, 0.12, 0), (1.9, 0.24, 1.4), 0.06); p.box((0, 1.0, 0.45), (1.8, 1.8, 0.5), 0.07); p.box((0, 1.75, 0), (1.9, 0.5, 1.4), 0.08)
    for x in (-0.45, 0.45):
        p.lathe((x, 0.25, -0.15), [(0.3, 0), (0.36, 0.1), (0.36, 0.45), (0.2, 0.68), (0.22, 0.78)], 18, rgb(48, 30, 20))
        p.tube([(x, 0.85, -0.42), (x, 0.8, -0.68), (x, 0.4, -0.66), (x, 0.36, -0.46)], 0.04, 6, BLACK)
    p.box((0, 1.75, -0.72), (0.5, 0.14, 0.05), 0.02, 1, rgb(180, 30, 20))
    return p


# ---- Pool ------------------------------------------------------------------------------
@prop
def PoolLadder():
    p = Prop("PoolLadder", "Metal", 50); p.color = STEEL
    for x in (-0.85, 0.85):
        p.tube([(x, 0, 1.3), (x, 2.1, 1.25), (x, 2.75, 0.75), (x, 2.75, 0.2), (x, 2.0, -0.2), (x, -4.0, -0.25)], 0.085, 9)
    for y in (-0.7, -1.7, -2.7, -3.6):
        p.box((0, y, -0.25), (1.7, 0.09, 0.4), 0.03)
    return p


@prop
def Lounger():
    p = Prop("Lounger", "SmoothPlastic", 45); p.color = rgb(206, 204, 190)
    for x in (-0.95, 0.95):
        p.tube([(x, 1.05, -3), (x, 1.05, 1.1), (x, 2.6, 3.0)], 0.075, 8)
        for z in (-2.5, 0.9):
            p.tube([(x, 1.05, z), (x, 0, z + 0.12)], 0.065, 7)
    for i in range(14):
        p.box((0, 1.08, -2.8 + i * 0.28), (1.85, 0.05, 0.2), 0.015, 1, rgb(96, 140, 146) if i % 2 else None)
    for i in range(8):
        t = (i + 0.5) / 8
        p.box((0, 1.08 + 1.5 * t, 1.12 + 1.85 * t), (1.85, 0.05, 0.22), 0.015, 1, rgb(96, 140, 146) if i % 2 else None, (-0.69, 0, 0))
    return p


@prop
def LifeRing():
    p = Prop("LifeRing", "SmoothPlastic", 60); p.color = rgb(226, 222, 210)
    n = 40
    for k in range(4):
        for a0, a1, c in ((k * 90, k * 90 + 62, None), (k * 90 + 62, k * 90 + 90, rgb(176, 34, 26))):
            pts = [(1.0 * math.cos(math.radians(a0 + (a1 - a0) * i / 7)), 1.0 * math.sin(math.radians(a0 + (a1 - a0) * i / 7)), 0) for i in range(8)]
            p.tube(pts, 0.25, 12, c)
    p.tube([(1.32 * math.cos(TAU * i / 40), 1.32 * math.sin(TAU * i / 40) + 0.07 * math.sin(i * 1.57), 0) for i in range(41)], 0.03, 5, DARK)
    return p


# ---- Boiler room -----------------------------------------------------------------------
@prop
def Boiler():
    p = Prop("Boiler", "CorrodedMetal", 45); p.color = rgb(124, 92, 74)
    p.lathe((0, 0.4, 0), [(1.6, 0), (2.3, 0.35), (2.4, 0.7), (2.4, 5.9), (2.2, 6.5), (1.3, 7.0), (0.5, 7.15)], 32)
    for y in (1.2, 3.4, 5.9):
        p.lathe((0, y, 0), [(2.4, -0.16), (2.52, -0.13), (2.52, 0.13), (2.4, 0.16)], 32, RUST, cap=False)
        for k in range(24):
            a = TAU * k / 24
            p.ball((2.54 * math.cos(a), y, 2.54 * math.sin(a)), (0.075, 0.075, 0.075), 1, DARK)
    p.lathe((0, 2.2, -2.35), [(0.01, -0.3), (0.8, -0.3), (0.98, -0.22), (1.0, 0.1)], 26, BLACK, "Z")
    p.box((0, 2.2, -2.74), (1.3, 0.16, 0.12), 0.04, 2, STEEL)
    p.tube([(0, 7.4, 0), (0, 9.6, 0), (0.6, 10.2, 0), (3, 10.2, 0)], 0.42, 14, RUST)
    for k in range(4):
        a = TAU * k / 4 + 0.78
        p.box((1.6 * math.cos(a), 0.3, 1.6 * math.sin(a)), (0.4, 0.6, 0.4), 0.05, 2, BLACK)
    return p


@prop
def ValveWheel():
    p = Prop("ValveWheel", "Metal", 50); p.color = rgb(172, 34, 26)
    p.tube([(0.8 * math.cos(TAU * i / 28), 0.8 * math.sin(TAU * i / 28), 0) for i in range(29)], 0.085, 9)
    for k in range(5):
        a = TAU * k / 5 + 0.3
        p.tube([(0, 0, 0.05), (0.8 * math.cos(a), 0.8 * math.sin(a), 0)], 0.055, 7)
    p.cyl((0, 0, 0.08), 0.17, 0.3, 12, DARK, "Z")
    return p


@prop
def PipeRun():
    p = Prop("PipeRun", "CorrodedMetal", 50); p.color = rgb(120, 98, 82)
    for j, (r, c) in enumerate(((0.3, None), (0.2, RUST), (0.14, rgb(92, 104, 98)))):
        y = 0.75 - j * 0.68
        p.tube([(-6, y, 0), (6, y, 0)], r, 12, c)
        for x in (-5.6, -1.9, 1.9, 5.6):
            p.cyl((x, y, 0), r * 1.35, 0.26, 12, DARK, "X")
    for x in (-3.8, 3.8):
        p.box((x, 0.1, 0.35), (0.14, 2.2, 0.1), 0.03, 1, BLACK)
    return p


@prop
def GaugeBody():
    p = Prop("GaugeBody", "Metal", 50); p.color = BRASS
    p.lathe((0, 0, 0), [(0.01, 0.2), (0.7, 0.2), (0.8, 0.12), (0.82, -0.08), (0.74, -0.16), (0.68, -0.08), (0.68, 0.02), (0.01, 0.02)], 30, None, "Z")
    p.tube([(0, -0.75, 0.1), (0, -1.4, 0.1)], 0.1, 8)
    return p


# ---- Hospital --------------------------------------------------------------------------
@prop
def HospitalBed():
    p = Prop("HospitalBed", "Metal", 50); p.color = rgb(200, 206, 208)
    for z, h in ((-3.5, 2.7), (3.5, 3.6)):
        p.tube([(-1.65, 0.3, z), (-1.65, h - 0.3, z), (-1.35, h, z), (1.35, h, z), (1.65, h - 0.3, z), (1.65, 0.3, z)], 0.085, 8)
        for x in (-0.9, -0.3, 0.3, 0.9):
            p.tube([(x, 1.4, z), (x, h, z)], 0.045, 6)
        p.tube([(-1.65, 1.4, z), (1.65, 1.4, z)], 0.06, 7)
        for x in (-1.65, 1.65):
            p.cyl((x, 0.2, z), 0.2, 0.12, 12, BLACK, "X")
    p.box((0, 1.4, 0), (3.2, 0.14, 7), 0.04)
    for z in (-1.6, 1.6):
        p.tube([(-1.3, 1.35, z), (1.3, 0.55, z)], 0.05, 6); p.tube([(1.3, 1.35, z), (-1.3, 0.55, z)], 0.05, 6)
    return p


@prop
def HospitalMattress():
    p = Prop("HospitalMattress", "Plaster", 60); p.color = rgb(204, 214, 214)
    s = lambda x: math.copysign(abs(x) ** 0.25, x)
    p.ball((0, 0, 0), (1.6, 0.34, 3.4), 4, None, lambda v: V(s(v.x), s(v.y) + 0.1 * noise.noise(v * 3), s(v.z)))
    def f(u, v):
        x = (u - 0.5) * 4.0
        o = max(0, abs(x) - 1.64)
        return V(math.copysign(min(abs(x), 1.68 + 0.1 * o), x), 0.38 - o * 1.9 + 0.09 * noise.noise(V(u * 6, v * 7, 0)) + 0.05, -3.4 + v * 4.6)
    p.sheet(24, 28, f, rgb(158, 182, 184), thick=0.05)
    return p


@prop
def BodyUnderSheet():
    p = Prop("BodyUnderSheet", "Plaster", 70); p.color = rgb(196, 206, 204)
    def f(u, v):
        x, z = (u - 0.5) * 3.1, (v - 0.5) * 6.4
        g = lambda cx, cz, sx, sz, h: h * math.exp(-((x - cx) / sx) ** 2 - ((z - cz) / sz) ** 2)
        y = max(g(0, 2.5, 0.42, 0.5, 0.95), g(0, 1.1, 0.8, 1.0, 0.85), g(0, -0.4, 0.6, 1.2, 0.62), g(-0.32, -1.7, 0.25, 1.3, 0.55), g(0.32, -1.7, 0.25, 1.3, 0.55), g(-0.36, -2.7, 0.24, 0.42, 0.78), g(0.36, -2.7, 0.24, 0.42, 0.78))
        return V(x, y + 0.05 * noise.noise(V(u * 8, v * 14, 3)), z)
    p.sheet(34, 60, f)
    return p


@prop
def Wheelchair():
    p = Prop("Wheelchair", "Metal", 50); p.color = rgb(168, 172, 176)
    vinyl = rgb(44, 46, 52)
    p.box((0, 1.65, 0), (1.7, 0.12, 1.6), 0.05, 2, vinyl); p.box((0, 2.7, 0.86), (1.7, 1.7, 0.1), 0.05, 2, vinyl, (0.1, 0, 0))
    for x in (-0.95, 0.95):
        p.tube([(x, 0.5, -0.9), (x, 2.35, -0.75), (x, 2.4, 0.7), (x, 1.6, 0.78)], 0.06, 7)
        p.tube([(x, 0.7, 0.75), (x, 3.7, 1.02), (x, 3.75, 1.45)], 0.06, 7)
        w = x * 1.18
        p.tube([(w, 1.25 + 1.2 * math.cos(TAU * i / 30), 0.55 + 1.2 * math.sin(TAU * i / 30)) for i in range(31)], 0.07, 7, BLACK)
        p.tube([(w * 1.1, 1.25 + 1.02 * math.cos(TAU * i / 26), 0.55 + 1.02 * math.sin(TAU * i / 26)) for i in range(27)], 0.03, 5)
        for k in range(10):
            a = TAU * k / 10
            p.tube([(w, 1.25, 0.55), (w, 1.25 + 1.16 * math.cos(a), 0.55 + 1.16 * math.sin(a))], 0.016, 4)
        p.cyl((x, 0.32, -0.95), 0.32, 0.12, 14, BLACK, "X")
        p.box((x * 0.55, 0.35, -1.55), (0.62, 0.05, 0.6), 0.02, 1, None, (0.25, 0, 0))
        p.tube([(x * 0.75, 1.5, -0.8), (x * 0.6, 0.4, -1.4)], 0.05, 6)
    return p


@prop
def IVStand():
    p = Prop("IVStand", "Metal", 50); p.color = STEEL
    for k in range(5):
        a = TAU * k / 5
        p.tube([(0, 0.45, 0), (0.95 * math.cos(a), 0.22, 0.95 * math.sin(a))], 0.05, 6)
        p.ball((0.95 * math.cos(a), 0.12, 0.95 * math.sin(a)), (0.12, 0.12, 0.12), 2, BLACK)
    p.cyl((0, 3.6, 0), 0.055, 6.4, 8)
    p.tube([(-0.6, 6.95, 0), (-0.55, 6.75, 0), (0, 6.8, 0), (0.55, 6.75, 0), (0.6, 6.95, 0)], 0.035, 6)
    p.box((0, 3.9, -0.16), (0.55, 0.8, 0.3), 0.06, 2, rgb(214, 214, 206))
    return p


# ---- Outside ---------------------------------------------------------------------------
@prop
def DeadTree():
    p = Prop("DeadTree", "Wood", 60); p.color = rgb(66, 56, 48)
    r = random.Random(11)
    def grow(a, d, L, rad, depth):
        pts, rs, q, dd = [a], [rad], a, d
        for i in range(4):
            dd = (dd + Vector((r.uniform(-.28, .28), r.uniform(-.08, .16), r.uniform(-.28, .28)))).normalized()
            q = q + dd * L / 4
            pts.append(q); rs.append(rad * (1 - 0.16 * (i + 1)))
        p.tube(pts, rs, 7 if depth < 2 else 4)
        if depth < 4:
            for k in range(3 if depth else 4):
                o = Vector((r.uniform(-1, 1), r.uniform(0.0, 0.8), r.uniform(-1, 1))).normalized()
                grow(pts[r.choice([2, 3, 4])], (dd * 0.7 + o * 0.75).normalized(), L * r.uniform(0.5, 0.72), rs[-1] * 0.72, depth + 1)
    grow(Vector((0, 0, 0)), Vector((0.05, 1, 0)), 9, 0.75, 0)
    return p


@prop
def SedanBody():
    p = Prop("SedanBody", "SmoothPlastic", 42, collision="Hull"); p.color = rgb(92, 110, 104)
    prof = [(-8.0, 1.35, 2.35), (-7.7, 1.1, 2.75), (-3.0, 1.0, 3.05), (2.6, 1.0, 3.1), (4.9, 1.05, 3.0), (7.9, 1.25, 2.8), (8.1, 1.5, 2.5)]
    def lerp(z):
        for a, b in zip(prof, prof[1:]):
            if a[0] <= z <= b[0]:
                t = (z - a[0]) / (b[0] - a[0]); return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
        return prof[-1][1:]
    n, m = 54, 26
    def f(u, v):
        z = -8.0 + 16.0 * u; lo, hi = lerp(z)
        a = v * TAU; k = 0.24
        x = math.copysign(abs(math.cos(a)) ** k, math.cos(a)) * (3.05 - 0.25 * (abs(z) / 8) ** 4)
        y = (lo + hi) / 2 + math.copysign(abs(math.sin(a)) ** 0.3, math.sin(a)) * (hi - lo) / 2
        for wz in (-4.9, 4.8):
            d = math.hypot(z - wz, y - 1.1)
            if d < 1.55 and abs(x) > 2.2:
                x *= 0.86
        return V(x * (1.02 if 2.0 < y < 2.35 else 1), y, z)
    p.sheet(n, m, f)
    p.box((0, 2.0, -8.0), (5.4, 1.2, 0.3), 0.1, 2); p.box((0, 2.05, 8.05), (5.4, 1.1, 0.3), 0.1, 2)
    p.box((0, 4.62, 1.1), (4.5, 0.2, 4.6), 0.1, 3)
    for x in (-1, 1):
        p.tube([(x * 2.65, 3.0, -2.6), (x * 2.2, 4.6, -1.0)], 0.1, 6); p.tube([(x * 2.65, 3.0, 5.2), (x * 2.2, 4.6, 3.3)], 0.16, 6)
        p.tube([(x * 2.7, 3.0, 1.2), (x * 2.25, 4.6, 1.2)], 0.09, 6)
    for z, s in ((-8.25, 1), (8.3, 1)):
        p.box((0, 1.35, z), (6.0, 0.42, 0.34), 0.12, 3, STEEL)
    p.box((0, 2.15, -8.18), (3.4, 0.62, 0.12), 0.03, 1, BLACK)
    for i in range(9):
        p.box(((i - 4) * 0.38, 2.15, -8.26), (0.07, 0.6, 0.06), 0.02, 1, STEEL)
    for x in (-1, 1):
        p.lathe((x * 2.28, 2.15, -8.16), [(0.42, 0), (0.46, -0.08), (0.36, -0.14)], 18, STEEL, "Z", cap=False)
        p.box((x * 3.06, 2.1, 0.6), (0.06, 0.12, 13), 0.02, 1, STEEL)
    return p


@prop
def CarWheel():
    p = Prop("CarWheel", "Rubber", 45); p.color = BLACK
    p.lathe((0, 0, 0), [(0.65, -0.36), (1.08, -0.36), (1.18, -0.24), (1.18, 0.24), (1.08, 0.36), (0.65, 0.36)], 28, None, "X", cap=False)
    p.lathe((0, 0, 0), [(0.01, 0.38), (0.3, 0.4), (0.4, 0.3), (0.66, 0.34), (0.68, 0.1), (0.68, -0.34), (0.4, -0.3), (0.01, -0.36)], 24, STEEL, "X")
    return p


# ---- The Housekeeper -------------------------------------------------------------------
SKIN = Vector(rgb(196, 186, 172))


@prop
def HK_Head():
    """Long skull, two sockets that don't match, and a grin that reaches too far round."""
    p = Prop("HK_Head", "SmoothPlastic", 80, ao=0.9)
    g = lambda v, c, r: math.exp(-((v - Vector(c)).length / r) ** 2)
    EYES = ((0.36, 0.13, -0.92, 0.2), (-0.33, 0.2, -0.93, 0.155))
    def grin(n):
        """0..1 mask of the mouth: a curved slit, gaping in the middle and torn at the ends."""
        if n.z > 0.15:
            return 0
        a = math.atan2(n.x, -n.z)
        centre = -0.56 + 0.30 * abs(a) ** 1.7
        half = 0.17 * max(0, 1 - (abs(a) / 1.12) ** 2.4) + 0.012
        return math.exp(-((n.y - centre) / half) ** 4) * (abs(a) < 1.12)
    def warp(n):
        q = V(n.x * 0.64, n.y * (1.16 if n.y > 0 else 1.28), n.z * 0.78)
        if n.y < 0:
            q.x *= 1 + 0.26 * n.y; q.z = q.z * (1 + 0.18 * n.y) + 0.08 * n.y
        f = 0.0
        for x, y, z, r in EYES:
            f -= 0.36 * g(n, (x, y, z), r)
            f += 0.075 * g(n, (x * 1.1, y + 0.26, z + 0.08), 0.2)
            f -= 0.03 * abs(math.sin(9 * (n - Vector((x, y, z))).length)) * g(n, (x, y, z), 0.42)
        for s in (-1, 1):
            f += 0.10 * g(n, (0.62 * s, -0.08, -0.72), 0.2)
            q.x -= s * 0.13 * g(n, (0.78 * s, -0.36, -0.42), 0.3)
        f += 0.13 * g(n, (0, -0.02, -1), 0.12) + 0.07 * g(n, (0, 0.16, -1), 0.1)
        f -= 0.24 * grin(n)
        for k in range(3):  # forehead creases
            f -= 0.018 * math.exp(-((n.y - 0.5 - k * 0.11 - 0.05 * math.sin(n.x * 5 + k)) / 0.022) ** 2) * (n.z < -0.3)
        return q + n * f + Vector(noise.noise_vector(n * 6)) * 0.02
    vs, fs = p.ball((0, 0, 0), (0.95, 0.95, 0.95), 5, tuple(SKIN), None)
    for f in fs:
        c = f.calc_center_median() / 0.95
        dark = max(g(c, (x, y, z), r * 1.2) for x, y, z, r in EYES)
        rim = max(g(c, (x, y, z), r * 2.3) for x, y, z, r in EYES)
        veins = max(0, 0.5 - abs(noise.noise(c * 4.2)) * 5) * 0.45
        col = SKIN * (1 - veins) + Vector(rgb(96, 78, 98)) * veins
        col = col.lerp(Vector(rgb(112, 70, 72)), min(1, rim * 0.75))
        f[p.col] = col.lerp(Vector(rgb(14, 7, 8)), min(1, dark * 1.3 + grin(c) * 1.5))
    for v in vs:
        v.co = warp(v.co / 0.95) * 0.95
    p.tube([(0, -0.7, 0.12), (0, -1.5, 0.16), (0, -2.4, 0.3)], [0.27, 0.2, 0.27], 14, tuple(SKIN * 0.85))
    for s in (-1, 1):  # tendons
        p.tube([(0.2 * s, -0.85, 0.05), (0.16 * s, -1.6, 0.02), (0.1 * s, -2.4, 0.1)], [0.05, 0.06, 0.04], 6, tuple(SKIN * 0.8))
    r = random.Random(3)
    for i in range(23):
        a = (i / 22 - 0.5) * 1.9
        n0 = V(math.sin(a), 0, -math.cos(a))
        centre = -0.56 + 0.30 * abs(a) ** 1.7
        half = 0.17 * max(0, 1 - (abs(a) / 1.12) ** 2.4)
        for s in (1, -1):
            n = (n0 + V(0, centre + s * half * 1.05, 0)).normalized()
            base = warp(n) * 0.93
            L = half * r.uniform(0.5, 1.05) + 0.02
            p.tube([base, base + V(0, -s * L, 0.02)], [0.028, 0.008], 5, rgb(150, 132, 98))
    return p


@prop
def HK_Hair():
    p = Prop("HK_Hair", "SmoothPlastic", 70, ao=0.6); p.color = rgb(24, 20, 20)
    p.ball((0, 0.36, 0.3), (0.67, 0.83, 0.6), 3)
    r = random.Random(9)
    for i in range(74):
        a = r.uniform(-0.62, math.pi + 0.62)
        x, z = 0.64 * math.cos(a), 0.12 + 0.68 * math.sin(a)
        L = r.uniform(1.6, 3.3); j = r.uniform(0.8, 1.15)
        pts = [(x * 0.35, 1.12, z * 0.35), (x * 0.9 * j, 0.82, z * 0.9 * j)]
        for k in range(1, 7):
            t = k / 6
            pts.append((x * j * (1.06 - 0.12 * t) + 0.09 * math.sin(k * 1.7 + i), 0.75 - L * t, z * j * (1.05 - 0.1 * t) + 0.07 * math.cos(k * 1.3 + i * 2)))
        p.tube(pts, [0.05, 0.07, 0.065, 0.06, 0.05, 0.04, 0.03, 0.006], 4, rgb(*[r.randint(16, 40)] * 3))
    return p


@prop
def HK_Torso():
    p = Prop("HK_Torso", "Plaster", 60); p.color = rgb(44, 46, 52)
    wr = lambda a, i: (1 - 0.34 * abs(math.sin(a))) * (1 + 0.02 * math.sin(a * 13 + i))
    p.lathe((0, 0, 0), [(0.01, -1.5), (0.64, -1.45), (0.62, -1.1), (0.72, -0.4), (0.92, 0.4), (1.05, 0.95), (0.9, 1.3), (0.45, 1.5), (0.26, 1.62), (0.01, 1.6)], 40, ripple=wr)
    ap = rgb(196, 188, 168)
    def f(u, v):  # apron bib, stained
        x = (u - 0.5) * (1.0 + 0.5 * (1 - v)); y = 0.9 - v * 2.4
        return V(x, y, -0.72 - 0.05 * math.cos(x * 3) + 0.14 * (v - 0.4) ** 2 - 0.03 + 0.02 * math.sin(u * 14))
    p.sheet(16, 20, f, thick=0.03, colorfn=lambda c: Vector(ap) if noise.noise(c * 2.1) < 0.12 else Vector(rgb(88, 48, 34)))
    for x in (-1, 1):
        p.tube([(x * 0.45, 0.9, -0.74), (x * 0.52, 1.36, -0.42), (x * 0.45, 1.42, 0.2), (x * 0.3, 0.6, 0.72)], 0.07, 6, ap)
        p.ball((x * 0.98, 1.02, 0), (0.36, 0.36, 0.34), 3)
    p.lathe((0, 1.5, 0), [(0.3, 0), (0.42, -0.02), (0.44, 0.08), (0.3, 0.14)], 20, ap, cap=False)
    for y in (0.4, 0, -0.4, -0.8):
        p.ball((0, y, -0.78), (0.05, 0.05, 0.03), 1, BRASS)
    return p


@prop
def HK_Skirt():
    p = Prop("HK_Skirt", "Plaster", 65); p.color = rgb(38, 40, 46)
    n = 60
    fold = lambda a, i: (1 - 0.2 * abs(math.sin(a)) * (1 - i / 9)) * (1 + (i / 9) * (0.1 * math.sin(a * 11) + 0.05 * math.sin(a * 23 + 2)))
    prof = [(0.66, 0), (0.8, -0.4), (0.95, -0.9), (1.08, -1.5), (1.18, -2.1), (1.28, -2.8), (1.36, -3.4), (1.42, -3.9), (1.48, -4.3), (1.5, -4.6)]
    vs, _ = p.lathe((0, 0, 0), prof, n, ripple=fold, cap=False)
    for v in vs:  # torn hem
        if v.co.y < -4.2:
            v.co.y += 0.55 * abs(noise.noise(Vector((v.co.x * 2.2, 0, v.co.z * 2.2))))
    ap = Vector(rgb(190, 182, 162))
    def f(u, v):
        a = (u - 0.5) * 1.5; r = 0.72 + 0.72 * v
        rr = r * (1 + v * 0.07 * math.sin((a - math.pi / 2) * 11))
        return V(math.sin(a) * rr, -v * 3.4 - 0.2 * noise.noise(V(u * 7, 0, 0)) * v, -math.cos(a) * rr * (0.84 + 0.18 * v) - 0.05)
    p.sheet(24, 24, f, thick=0.03, colorfn=lambda c: ap if noise.noise(c * 1.5 + Vector((3, 0, 0))) + (-c.y - 1.6) * 0.16 < 0.2 else Vector(rgb(74, 40, 30)))
    return p


def limb(name, L, r0, r1, sleeve):
    p = Prop(name, "Plaster" if sleeve else "SmoothPlastic", 70); s = tuple(SKIN * 0.9)
    pts = [(0.03 * math.sin(i * 0.9), -L * i / 8, 0) for i in range(9)]
    rs = [r0 + (r1 - r0) * i / 8 + 0.03 * math.sin(i * math.pi / 8) for i in range(9)]
    p.tube(pts, rs, 12, s)
    p.ball((0, -L, 0), (r1 * 1.25,) * 3, 2, s)
    if sleeve:
        p.lathe((0, 0, 0), [(0.05, 0.2), (0.34, 0.12), (0.36, -0.4), (0.27, -L * 0.8), (0.33, -L * 0.92)], 18, rgb(44, 46, 52), ripple=lambda a, i: 1 + 0.05 * math.sin(a * 7 + i * 2), cap=False)
    return p


@prop
def HK_UpperArm():
    return limb("HK_UpperArm", 2.3, 0.2, 0.15, True)


@prop
def HK_Forearm():
    return limb("HK_Forearm", 2.4, 0.16, 0.1, False)


@prop
def HK_Hand():
    p = Prop("HK_Hand", "SmoothPlastic", 70); s = tuple(SKIN * 0.86); tip = rgb(52, 36, 34)
    p.ball((0, -0.32, 0), (0.24, 0.4, 0.1), 3, s)
    for i, (x, L, a) in enumerate(((-0.2, 1.05, -0.12), (-0.07, 1.25, -0.03), (0.07, 1.2, 0.05), (0.19, 0.95, 0.14))):
        pts = [(x, -0.6, 0), (x + a * 0.5, -0.6 - L * 0.4, -0.06), (x + a, -0.6 - L * 0.75, 0.0), (x + a * 1.1, -0.6 - L, 0.14)]
        p.tube(pts, [0.07, 0.055, 0.05, 0.03], 7, s)
        for q in pts[1:3]:
            p.ball(q, (0.068,) * 3, 1, s)
        p.tube([pts[3], (pts[3][0], pts[3][1] - 0.2, 0.24)], [0.034, 0.004], 5, tip)
    p.tube([(-0.2, -0.2, 0), (-0.42, -0.5, -0.1), (-0.46, -0.85, -0.05)], [0.075, 0.06, 0.03], 7, s)
    return p


@prop
def PorcelainDoll():
    p = Prop("PorcelainDoll", "SmoothPlastic", 60)
    p.ball((0, 1.75, 0), (0.34, 0.4, 0.34), 3, rgb(230, 218, 204))
    p.ball((0, 1.86, 0.06), (0.39, 0.4, 0.38), 3, rgb(72, 44, 28), lambda v: v if v.z > -0.35 or v.y > 0.45 else V(v.x, v.y, -0.3))
    for x in (-0.12, 0.12):
        p.ball((x, 1.76, -0.31), (0.07, 0.08, 0.05), 2, BLACK)
        p.tube([(x * 1.6, 1.3, 0), (x * 3.6, 0.85, -0.1), (x * 3.8, 0.55, -0.32)], [0.09, 0.07, 0.05], 7, rgb(230, 218, 204))
        p.tube([(x, 0.45, -0.1), (x * 1.3, 0.2, -0.7), (x * 1.3, 0.12, -1.0)], [0.1, 0.09, 0.08], 7, rgb(230, 218, 204))
    p.ball((0, 1.62, -0.335), (0.045, 0.028, 0.02), 1, rgb(150, 20, 26))
    p.lathe((0, 0, 0), [(0.75, 0.08), (0.62, 0.35), (0.3, 0.9), (0.26, 1.2), (0.12, 1.42)], 30, rgb(132, 60, 66), ripple=lambda a, i: 1 + 0.07 * math.sin(a * 11) * (i < 2))
    return p


@prop
def IceMachine():
    p = Prop("IceMachine", "Metal", collision="Box"); p.color = rgb(166, 176, 178)
    p.box((0, 3.0, 0), (3.2, 6.0, 2.4), 0.08, 3)
    p.box((0, 2.3, -1.22), (2.7, 1.8, 0.1), 0.05, 2, BLACK); p.box((0, 3.4, -1.3), (2.8, 0.3, 0.3), 0.06, 2, STEEL)
    for i in range(7):
        p.box((0, 0.35 + i * 0.13, -1.22), (2.6, 0.05, 0.06), 0.01, 1, BLACK)
    p.box((0, 5.75, -1.2), (3.0, 0.2, 0.1), 0.03, 1, STEEL)
    return p
