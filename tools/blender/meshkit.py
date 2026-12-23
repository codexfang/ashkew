"""Small procedural modelling kit for Ashkew props, on top of Blender's bmesh.

Everything is authored directly in Roblox space: studs, Y up, -Z is "front".
A Prop collects geometry with per-face colours; finish() bakes ambient occlusion into
vertex colours so the props keep contact shadows without needing any textures.
"""
import math, random
import bpy  # noqa: F401  (must load before bmesh and mathutils)
import bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

TAU = math.tau


def V(*a):
    return Vector(a)


def rgb(r, g, b):
    return (r / 255, g / 255, b / 255)


class Prop:
    def __init__(self, name, material, smooth=38, ao=1.0, collision="Hull"):
        self.name, self.material, self.smooth, self.ao = name, material, smooth, ao
        self.collision = collision
        self.bm = bmesh.new()
        self.col = self.bm.faces.layers.float_vector.new("col")
        self.color = (1, 1, 1)
        self.xf = Matrix.Identity(4)
        self.prims = []  # simplified stand-ins, used by the game if meshes are unavailable

    def _prim(self, kind, m, size, color):
        m = self.xf @ m
        q = m.to_quaternion()
        t = m.to_translation()
        self.prims.append((kind, [*t, q.x, q.y, q.z, q.w], [max(0.05, float(s)) for s in size], [float(c) for c in (color or self.color)]))

    # -- plumbing ---------------------------------------------------------------------
    def _paint(self, faces, color):
        c = Vector(color or self.color)
        for f in faces:
            f[self.col] = c

    def _merge(self, tmp, color):
        """Copies a temporary bmesh into this prop, applying the current transform."""
        vm = {v: self.bm.verts.new(self.xf @ v.co) for v in tmp.verts}
        faces = []
        for f in tmp.faces:
            try:
                faces.append(self.bm.faces.new([vm[v] for v in f.verts]))
            except ValueError:
                pass
        self._paint(faces, color)
        tmp.free()
        return list(vm.values()), faces

    # -- primitives -------------------------------------------------------------------
    def box(self, c, s, bevel=0.04, seg=2, color=None, rot=None, taper=None):
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1)
        for v in t.verts:
            v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
            if taper and v.co.y > 0:
                v.co.x *= taper[0]
                v.co.z *= taper[1]
        b = min(bevel, min(s) * 0.45)
        if b > 0:
            bmesh.ops.bevel(t, geom=list(t.edges), offset=b, segments=seg, profile=0.5, affect="EDGES")
        m = Matrix.Translation(Vector(c))
        if rot:
            m = m @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Rotation(rot[2], 4, "Z")
        t.transform(m)
        self._prim("Block", m, s, color)
        return self._merge(t, color)

    def lathe(self, c, prof, n=20, color=None, axis="Y", ripple=None, arc=TAU, cap=True):
        """Revolves (radius, height) pairs. ripple(angle, i) returns a radius multiplier."""
        t = bmesh.new()
        full = abs(arc - TAU) < 1e-6
        cols = n if full else n + 1
        rings = []
        for i, (r, h) in enumerate(prof):
            ring = []
            for k in range(cols):
                a = arc * k / n
                rr = max(r, 1e-4) * (ripple(a, i) if ripple else 1)
                ring.append(t.verts.new((rr * math.cos(a), h, rr * math.sin(a))))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for k in range(n):
                j = (k + 1) % cols
                t.faces.new((a[k], b[k], b[j], a[j]))
        if cap and full:
            if prof[0][0] > 1e-3:
                t.faces.new(rings[0])
            if prof[-1][0] > 1e-3:
                t.faces.new(list(reversed(rings[-1])))
        bmesh.ops.remove_doubles(t, verts=list(t.verts), dist=1e-3)
        m = Matrix.Translation(Vector(c))
        if axis == "X":
            m = m @ Matrix.Rotation(-math.pi / 2, 4, "Z")
        elif axis == "Z":
            m = m @ Matrix.Rotation(math.pi / 2, 4, "X")
        t.transform(m)
        # Split tall profiles into a few bands so the stand-in keeps its silhouette.
        lo, hi = min(h for _, h in prof), max(h for _, h in prof)
        bands = 1 if hi - lo < 0.5 else 3
        for i in range(bands):
            a, b = lo + (hi - lo) * i / bands, lo + (hi - lo) * (i + 1) / bands
            rs = [r for r, h in prof if a - 1e-3 <= h <= b + 1e-3] or [max(r for r, _ in prof) * 0.6]
            r = sum(rs) / len(rs) if bands > 1 else max(rs)
            self._prim("Cylinder", m @ Matrix.Translation((0, (a + b) / 2, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z"), (max(b - a, 0.05), r * 2, r * 2), color)
        return self._merge(t, color)

    def cyl(self, c, r, h, n=16, color=None, axis="Y", bevel=0.03):
        b = min(bevel, r * 0.4, h * 0.4)
        return self.lathe(c, [(r - b, -h / 2), (r, -h / 2 + b), (r, h / 2 - b), (r - b, h / 2)], n, color, axis)

    def tube(self, pts, r, n=8, color=None, taper=None):
        """Sweeps a circle along points. r may be a number or a list of radii."""
        pts = [Vector(p) for p in pts]
        t = bmesh.new()
        rings, s = [], None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if s is None:
                s = d.orthogonal()
            s = (s - d * s.dot(d)).normalized()  # carry the frame along so the tube never twists
            u = s.cross(d)
            rr = r[i] if isinstance(r, (list, tuple)) else r
            rings.append([t.verts.new(p + (s * math.cos(TAU * k / n) + u * math.sin(TAU * k / n)) * rr) for k in range(n)])
        for a, b in zip(rings, rings[1:]):
            for k in range(n):
                t.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
        t.faces.new(list(reversed(rings[0])))
        t.faces.new(rings[-1])
        step = max(1, (len(pts) - 1) // 6)
        idx = list(range(0, len(pts) - 1, step)) + [len(pts) - 1]
        for i, j in zip(idx, idx[1:]):
            d = pts[j] - pts[i]
            if d.length > 1e-3:
                rr = (r[i] + r[j]) / 2 if isinstance(r, (list, tuple)) else r
                m = Matrix.Translation((pts[i] + pts[j]) / 2) @ Vector((1, 0, 0)).rotation_difference(d).to_matrix().to_4x4()
                self._prim("Cylinder", m, (d.length, rr * 2, rr * 2), color)
        return self._merge(t, color)

    def ball(self, c, s, sub=3, color=None, warp=None):
        t = bmesh.new()
        bmesh.ops.create_icosphere(t, subdivisions=sub, radius=1)
        for v in t.verts:
            if warp:
                v.co = warp(v.co.copy())
            v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
        t.transform(Matrix.Translation(Vector(c)))
        even = max(s) / min(s) < 1.35
        self._prim("Ball" if even else "Block", Matrix.Translation(Vector(c)), [x * (2 if even else 1.75) for x in s], color)
        return self._merge(t, color)

    def sheet(self, nx, nz, fn, color=None, colorfn=None, thick=0.0):
        """A grid surface: fn(u, v) -> position, u and v in 0..1."""
        t = bmesh.new()
        g = [[t.verts.new(fn(i / nx, j / nz)) for i in range(nx + 1)] for j in range(nz + 1)]
        for j in range(nz):
            for i in range(nx):
                t.faces.new((g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1]))
        if thick:  # a second layer behind the first, stitched around the border
            t.normal_update()
            b = [[t.verts.new(v.co - v.normal * thick) for v in row] for row in g]
            for j in range(nz):
                for i in range(nx):
                    t.faces.new((b[j][i], b[j][i + 1], b[j + 1][i + 1], b[j + 1][i]))
            rim = [(0, i) for i in range(nx)] + [(j, nx) for j in range(nz)] + [(nz, i) for i in range(nx, 0, -1)] + [(j, 0) for j in range(nz, 0, -1)]
            for (j, i), (l, k) in zip(rim, rim[1:] + rim[:1]):
                t.faces.new((g[j][i], g[l][k], b[l][k], b[j][i]))
        lo = Vector([min(v.co[i] for v in t.verts) for i in range(3)]); hi = Vector([max(v.co[i] for v in t.verts) for i in range(3)])
        self._prim("Block", Matrix.Translation((lo + hi) / 2), hi - lo, colorfn((lo + hi) / 2) if colorfn else color)
        vs, fs = self._merge(t, color)
        if colorfn:
            inv = self.xf.inverted()
            for f in fs:
                f[self.col] = Vector(colorfn(inv @ f.calc_center_median()))
        return vs, fs

    # -- finishing --------------------------------------------------------------------
    def displace(self, amount, scale, verts=None, seed=0):
        for v in verts or self.bm.verts:
            v.co += Vector(noise.noise_vector(v.co * scale + Vector((seed, seed * 2, 0)))) * amount

    def finish(self):
        bm = self.bm
        bmesh.ops.triangulate(bm, faces=list(bm.faces), quad_method="BEAUTY")
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces)) if self.smooth > 0 else None
        bm.verts.index_update()
        bm.faces.index_update()
        bm.verts.ensure_lookup_table()
        co = np.array([v.co[:] for v in bm.verts])
        lo, hi = co.min(0), co.max(0)
        centre = (lo + hi) / 2

        # Corner normals: average of neighbouring faces within the smoothing angle, area weighted.
        cosa = math.cos(math.radians(self.smooth))
        nmap, normals, tris, cols = {}, [], [], {}
        for f in bm.faces:
            f.normal_update()
        fn = [f.normal.copy() for f in bm.faces]
        fa = [max(f.calc_area(), 1e-9) for f in bm.faces]
        for f in bm.faces:
            ids = []
            for v in f.verts:
                n = Vector((0, 0, 0))
                for g in v.link_faces:
                    if fn[g.index].dot(fn[f.index]) >= cosa:
                        n += fn[g.index] * fa[g.index]
                n = n.normalized() if n.length > 1e-9 else fn[f.index]
                key = tuple(int(round(max(-1, min(1, x)) * 127)) for x in n)
                if key not in nmap:
                    nmap[key] = len(normals)
                    normals.append(key)
                ids.append(nmap[key])
            tris.append(([v.index for v in f.verts], ids))

        # Ambient occlusion per vertex, by casting rays against the prop itself.
        tree = BVHTree.FromBMesh(bm)
        rnd = random.Random(7)
        dirs = []
        for _ in range(48):
            z, a = rnd.uniform(-1, 1), rnd.uniform(0, TAU)
            q = math.sqrt(1 - z * z)
            dirs.append(Vector((q * math.cos(a), q * math.sin(a), z)))
        reach = max(0.5, min(3.0, float((hi - lo).max()) * 0.5))
        out = []
        for v in bm.verts:
            n = sum((fn[g.index] * fa[g.index] for g in v.link_faces), Vector((0, 0, 0)))
            n = n.normalized() if n.length > 1e-9 else Vector((0, 1, 0))
            o = v.co + n * 0.03
            occ = tot = inside = 0.0
            for d in dirs:
                w = d.dot(n)
                if w <= 0.05:
                    continue
                tot += w
                hit = tree.ray_cast(o, d, reach)
                if hit[0] is not None:
                    occ += w * (1 - hit[3] / reach) ** 0.6
                    if hit[1].dot(d) > 0:
                        inside += w
            ao = 1 - self.ao * 0.85 * (occ / tot if tot else 0)
            if tot and inside / tot > 0.55:  # buried in another part: its darkness would smear along the edge
                ao = 0.8
            c = sum((g[self.col] * fa[g.index] for g in v.link_faces), Vector((0, 0, 0)))
            c /= max(1e-9, sum(fa[g.index] for g in v.link_faces))
            grime = 0.93 + 0.09 * noise.noise(v.co * 1.7)
            out.append([max(0, min(255, int(round(255 * x * ao * grime)))) for x in c])
        r = dict(name=self.name, material=self.material, collision=self.collision, size=(hi - lo).tolist(),
                 offset=centre.tolist(), verts=(co - centre).tolist(), normals=normals, tris=tris, colors=out,
                 prims=sorted(self.prims, key=lambda q: -q[2][0] * q[2][1] * q[2][2])[:26])
        bm.free()
        return r
