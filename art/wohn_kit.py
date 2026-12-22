# Baukasten fürs Wohn-Viertel (art/wohnen.py, art/wohnhaus.py): runde, krumme Formen statt Kisten.
# Blender: z oben, +Y = vorne (im Spiel -Z). Alles gibt Blender-Objekte zurück, join() macht daraus ein Modell.
import math, random
import bpy, bmesh
from mathutils import Vector
from lib import *
from lib import _finish

UP = Vector((0, 0, 1))


def flaeche(verts, faces, m, glatt=False):
    me = bpy.data.meshes.new("f")
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if not glatt:
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("f", me)
    bpy.context.scene.collection.objects.link(o)
    return _finish(o, m)


def loft(ringe, m, deckel=True, boden=True):
    """Ringe gleich langer Punktlisten zu einer geschlossenen Haut"""
    n = len(ringe[0]); v = [p for r in ringe for p in r]; f = []
    for i in range(len(ringe) - 1):
        for k in range(n):
            f.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    if boden: f.append(tuple(range(n))[::-1])
    if deckel: f.append(tuple((len(ringe) - 1) * n + k for k in range(n)))
    return flaeche(v, f, m)


def rohr(pts, radien, m, n=6, jit=0.0, rnd=random):
    """krummes Rohr (Ast, Pfosten, Wurzel); radien = Zahl oder Liste"""
    pts = [Vector(p) for p in pts]
    if not isinstance(radien, (list, tuple)): radien = [radien] * len(pts)
    ringe = []; px = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        x = t.cross(UP if abs(t.z) < 0.9 else Vector((1, 0, 0))).normalized() if px is None else (px - t * px.dot(t)).normalized()
        px = x; y = t.cross(x)
        ringe.append([p + (x * math.cos(k / n * math.tau) + y * math.sin(k / n * math.tau)) * radien[i] * (1 + rnd.uniform(-jit, jit)) for k in range(n)])
    return loft(ringe, m)


def bez(p0, p1, p2, p3, n=8):
    p0, p1, p2, p3 = map(Vector, (p0, p1, p2, p3))
    return [p0 * (1 - t) ** 3 + p1 * 3 * (1 - t) ** 2 * t + p2 * 3 * (1 - t) * t * t + p3 * t ** 3 for t in (i / (n - 1) for i in range(n))]


def seil(a, b, haengt, m, r=0.03, n=7):
    a, b = Vector(a), Vector(b)
    return rohr([a.lerp(b, i / (n - 1)) - UP * haengt * math.sin(math.pi * i / (n - 1)) for i in range(n)], r, m, 4)


def dreh(profil, n, m, loc=(0, 0, 0), sx=1.0, sy=1.0, phase=0.0, versatz=None, deckel=True):
    """Drehkörper aus (Radius, Höhe); versatz(z) schiebt die Mitte (krumme Spitzen)"""
    ringe = []
    for r, z in profil:
        dx, dy = versatz(z) if versatz else (0, 0)
        ringe.append([(loc[0] + dx + math.cos(k / n * math.tau + phase) * r * sx, loc[1] + dy + math.sin(k / n * math.tau + phase) * r * sy, loc[2] + z) for k in range(n)])
    return loft(ringe, m, deckel)


def runddach(profil, mats, loc=(0, 0, 0), sx=1.0, sy=1.0, versatz=None, breit=0.55, dick=0.09, rnd=random, von=0.0, bis=math.tau):
    """Rundes, geschwungenes Schindeldach: profil (Radius, Höhe) von der Traufe zur Spitze, jede Reihe steht unten ab"""
    o = [dreh([(r * 0.97, z - 0.07) for r, z in profil], 14, mats[-1], loc, sx, sy, 0.1, versatz)]
    for i, ((r0, z0), (r1, z1)) in enumerate(zip(profil, profil[1:])):
        n = max(6, round(r0 * (bis - von) / breit))
        for k in range(n):
            a = von + (k + 0.5 * (i % 2)) / n * (bis - von)
            w = (bis - von) / n * 0.53
            d0 = versatz(z0) if versatz else (0, 0); d1 = versatz(z1) if versatz else (0, 0)
            zz = z0 - 0.09 - rnd.uniform(0, 0.05)
            def p(r, z, aa, d, h):
                return (loc[0] + d[0] + math.cos(aa) * (r + h) * sx, loc[1] + d[1] + math.sin(aa) * (r + h) * sy, loc[2] + z + h * 0.7)
            r0a = r0 + 0.05; r1a = r1 + 0.02
            v = [p(r0a, zz, a - w, d0, 0), p(r0a, zz, a + w, d0, 0), p(r0a, zz, a + w * 0.92, d0, dick), p(r0a, zz, a - w * 0.92, d0, dick),
                 p(r1a, z1, a - w, d1, 0), p(r1a, z1, a + w, d1, 0), p(r1a, z1, a + w, d1, dick * 0.5), p(r1a, z1, a - w, d1, dick * 0.5)]
            o.append(flaeche(v, [(0, 1, 2, 3), (7, 6, 5, 4), (3, 2, 6, 7), (0, 3, 7, 4), (1, 5, 6, 2)], rnd.choice(mats)))
    return o


def busch(loc, r, m, scale=(1, 1, 0.8), sub=2, jit=0.09, rnd=random):
    """verbeulter Laubballen, m = Material oder (unten, mitte, oben): Farbe nach Höhe der Fläche"""
    o = ico(r, (0, 0, 0), None, sub, scale)
    for v in o.data.vertices:
        v.co *= rnd.uniform(1 - jit, 1 + jit * 1.6)
    o.location = loc
    ms = m if isinstance(m, (list, tuple)) else (m,)
    for x in ms: o.data.materials.append(x)
    if len(ms) > 1:
        o.data.update()
        for p in o.data.polygons:
            h = p.normal.z + rnd.uniform(-0.25, 0.25)
            p.material_index = len(ms) - 1 if h > 0.45 else (0 if h < -0.25 else min(1, len(ms) - 1))
    return o


def laubblaetter(loc, r, m, zahl, gr=0.45, scale=(1, 1, 0.8), rnd=random, unten=-0.3):
    """geknickte Blätter, die aus dem Ballen ragen (ein Objekt)"""
    v, f = [], []
    for _ in range(zahl):
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.uniform(unten, 1.0))).normalized()
        p = Vector(loc) + Vector((d.x * scale[0], d.y * scale[1], d.z * scale[2])) * r * 0.93
        q = d.cross(UP); q = q.normalized() if q.length > 0.05 else Vector((1, 0, 0))
        ri = (d + UP * rnd.uniform(-0.7, 0.3)).normalized()
        L = gr * rnd.uniform(0.7, 1.25); b = len(v)
        v += [p - ri * 0.08, p + ri * L * 0.5 + q * L * 0.32, p + ri * L * 0.95 - UP * L * 0.18, p + ri * L * 0.5 - q * L * 0.32, p + ri * L * 0.5 - UP * L * 0.1]
        f += [(b, b + 1, b + 4), (b + 1, b + 2, b + 4), (b + 2, b + 3, b + 4), (b + 3, b, b + 4)]
    return flaeche(v, f, m, True)


def latte(x, y, h, m, rz=0.0, b=0.2, d=0.06, z0=0.0, kipp=0.0, spitz=True):
    """Zaunlatte mit runder Kuppe"""
    pts = [(-b / 2, 0), (b / 2, 0), (b / 2, h - b * 0.55), (b * 0.28, h - b * 0.12), (0, h), (-b * 0.28, h - b * 0.12), (-b / 2, h - b * 0.55)] if spitz else [(-b / 2, 0), (b / 2, 0), (b / 2, h), (-b / 2, h)]
    o = prism(pts, d, (0, 0, 0), m, plane="XZ")
    o.rotation_euler = (0, kipp, rz); o.location = (x, y, z0)
    return o


def bluete(loc, r, blatt, mitte, n=6, richt=(0, 1, 0)):
    """Blüte aus Blütenblättern, schaut nach richt"""
    d = Vector(richt).normalized(); x = d.cross(UP) if abs(d.z) < 0.9 else Vector((1, 0, 0)); x = x.normalized(); y = x.cross(d)
    c = Vector(loc); v, f = [], []
    for k in range(n):
        a = k / n * math.tau; w = math.pi / n * 0.92; b = len(v)
        e = lambda aa, rr, h: c + (x * math.cos(aa) + y * math.sin(aa)) * rr + d * h
        v += [e(a, r * 0.15, 0.0), e(a - w, r * 0.72, r * 0.1), e(a, r, r * 0.02), e(a + w, r * 0.72, r * 0.1)]
        f += [(b, b + 1, b + 2, b + 3)]
    k = ico(r * 0.32, c + d * r * 0.06, mitte, 1)
    return [flaeche(v, f, blatt, True), k]


def stein(loc, r, m, rnd=random, platt=0.7):
    return busch(loc, r, m, (1, 1, platt), 1, 0.12, rnd)


def pfote(x, y, z, r, m, dick=0.05):
    """Pfoten-Zeichen, schaut nach +Y"""
    o = [cyl(r * 0.52, dick, (x, y, z - r * 0.2), m, 9, rot=(math.pi / 2, 0, 0))]
    for a, rr in ((-0.95, 0.72), (-0.32, 0.92), (0.32, 0.92), (0.95, 0.72)):
        o.append(cyl(r * 0.22, dick, (x + math.sin(a) * r * rr, y, z - r * 0.15 + math.cos(a) * r * rr), m, 7, rot=(math.pi / 2, 0, 0)))
    return o


def oval(rx, rz, dick, loc, m, n=14, expo=2.0):
    """ovale Scheibe in der XZ-Ebene (expo größer = eckiger)"""
    f = lambda c: math.copysign(abs(c) ** (2 / expo), c)
    return prism([(f(math.cos(k / n * math.tau)) * rx, f(math.sin(k / n * math.tau)) * rz) for k in range(n)], dick, loc, m, plane="XZ")


def rahmen(rx, rz, r, loc, m, n=14, eben="XZ"):
    """ovaler Ring aus einem Rohr"""
    p = [(math.cos(k / n * math.tau) * rx, math.sin(k / n * math.tau) * rz) for k in range(n)]
    ringe = []
    for (a, b) in p:
        l = math.hypot(a / rx, b / rz); ux, uz = a / rx / l, b / rz / l
        ringe.append([(loc[0] + a + ux * r * math.cos(t), loc[1] + r * math.sin(t), loc[2] + b + uz * r * math.cos(t)) for t in (j / 5 * math.tau for j in range(5))])
    v = [q for g in ringe for q in g]; f = []
    for i in range(n):
        for j in range(5):
            f.append((i * 5 + j, i * 5 + (j + 1) % 5, ((i + 1) % n) * 5 + (j + 1) % 5, ((i + 1) % n) * 5 + j))
    return flaeche(v, f, m)


def tri(objs):
    return sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons)
