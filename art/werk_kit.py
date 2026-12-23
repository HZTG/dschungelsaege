# Update 149: Formen für die Häuser in Handwerk und Helfer-Hof (werkviertel.py, helferhof.py, saegewerk.py): gebogene Dächer
# aus Bahnen oder Schindeln, runde Giebel, große Wahrzeichen (Sägeblatt, Axt, Schraubenschlüssel ...). Vorderseite = Blender +Y.
import math, random
from math import pi, sin, cos, tau, atan2, hypot
from lib import *


def koerper(vs, fs, m):
    """fertiges Netz aus Punkten und Flächen, Seiten zeigen nach außen"""
    me = bpy.data.meshes.new("k"); o = bpy.data.objects.new("k", me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new()
    q = [bm.verts.new(v) for v in vs]
    for f in fs:
        bm.faces.new([q[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    me.materials.append(m)
    return o


def rundbogen(halb, z0, hoch, n=8, spitz=1.0):
    """Dachlinie von links nach rechts; spitz < 1 = bauchig, > 1 = Zipfel"""
    return [(-halb * cos(pi * i / n), z0 + hoch * sin(pi * i / n) ** spitz) for i in range(n + 1)]


def _p(q, a, z, achse):
    return (a, q, z) if achse == "x" else (q, a, z)


def haut(profil, a, b, m, dick=0.12, achse="x", ab=0.0):
    """gebogene Platte unter der Linie profil [(quer, z)], entlang achse von a nach b; ab hebt sie an"""
    n = len(profil); vs = []
    for i, (q, z) in enumerate(profil):
        p0, p1 = profil[max(0, i - 1)], profil[min(n - 1, i + 1)]
        l = hypot(p1[0] - p0[0], p1[1] - p0[1])
        nx, nz = -(p1[1] - p0[1]) / l, (p1[0] - p0[0]) / l
        if nz < 0:
            nx, nz = -nx, -nz
        for w in (a, b):
            vs += [_p(q + nx * ab, w, z + nz * ab, achse), _p(q + nx * (ab + dick), w, z + nz * (ab + dick), achse)]
    fs = [(0, 1, 3, 2), tuple(4 * (n - 1) + k for k in (0, 2, 3, 1))]
    for i in range(n - 1):
        k = 4 * i
        fs += [(k + 1, k + 5, k + 7, k + 3), (k, k + 2, k + 6, k + 4), (k, k + 4, k + 5, k + 1), (k + 2, k + 3, k + 7, k + 6)]
    return koerper(vs, fs, m)


def bahnen(profil, a, b, ms, n, dick=0.12, achse="x", hub=0.05):
    """Dach aus n Bahnen quer zum First, jede zweite steht etwas höher (Blech, Stoff, Bretter)"""
    w = (b - a) / n
    return [haut(profil, a + w * i, a + w * (i + 1), ms[i % len(ms)], dick + hub * (i % 2), achse) for i in range(n)]


def schindeln(profil, a, b, ms, reihe=0.6, dick=0.12, achse="x", seed=1, stueck=1.6):
    """Schindelreihen: jede Reihe steht an ihrer Unterkante ab. ms = Farben, die erste ist die häufigste"""
    rnd = random.Random(seed); o = []
    for (p, q) in zip(profil, profil[1:]):
        if p[1] > q[1]:
            p, q = q, p  # p = unten
        l = hypot(q[0] - p[0], q[1] - p[1])
        n = max(1, round(l / reihe))
        dx, dz = (q[0] - p[0]) / l, (q[1] - p[1]) / l
        nx, nz = (-dz, dx) if dx > 0 else (dz, -dx)
        for i in range(n):
            u, v = l * i / n - 0.05, l * (i + 1) / n
            k = max(1, round((b - a) / stueck)); s = [a + (b - a) * (j + (rnd.uniform(-0.25, 0.25) if 0 < j < k else 0)) / k for j in range(k + 1)]
            for j in range(k):
                h = dick + rnd.choice((0.0, 0.03, 0.06))
                e = []
                for w in (s[j], s[j + 1] - 0.015):
                    for (t, hh) in ((u, 0.0), (u, h + 0.05), (v, h * 0.45), (v, 0.0)):
                        e.append(_p(p[0] + dx * t + nx * hh, w, p[1] + dz * t + nz * hh, achse))
                o.append(koerper(e, [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], ms[0] if rnd.random() < 0.72 else rnd.choice(ms[1:] or ms)))
    return o


def giebelwand(profil, bei, ms, unten, achse="x", dick=0.14, n=8, rein=0.12):
    """Wand unter der Dachlinie aus n stehenden Brettern; unten = Höhe oder fn(quer), z. B. für ein Tor"""
    a, b = profil[0][0], profil[-1][0]
    def hoehe(q):
        for (p, r) in zip(profil, profil[1:]):
            if p[0] <= q <= r[0]:
                return p[1] + (r[1] - p[1]) * (q - p[0]) / max(1e-6, r[0] - p[0])
        return profil[0][1]
    o = []
    for i in range(n):
        q0, q1 = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
        z0 = unten((q0 + q1) / 2) if callable(unten) else unten
        mi = [q for q, z in profil if q0 + 0.02 < q < q1 - 0.02]
        pts = [(q0, z0), (q1, z0)] + [(q, hoehe(q) - rein) for q in [q1] + mi[::-1] + [q0]]
        pts = [p for i2, p in enumerate(pts) if p[1] > z0 + 0.005 or i2 < 2]
        if len(pts) >= 3:
            o.append(prism(pts, dick - 0.03 * (i % 2), (bei, 0, 0) if achse == "x" else (0, bei, 0), ms[i % len(ms)], plane="YZ" if achse == "x" else "XZ"))
    return o


def bretter(x0, x1, y, z0, z1, ms, breit=0.6, quer=False, dick=0.14, zack=0.0, seed=1):
    """Bretterwand, entlang x (oder quer = entlang y, dann ist y der feste x-Wert)"""
    rnd = random.Random(seed); n = max(1, round((x1 - x0) / breit)); w = (x1 - x0) / n; o = []
    for i in range(n):
        h = z1 - z0 + rnd.uniform(-zack, zack)
        q = x0 + w * (i + 0.5)
        d = dick - 0.04 * (i % 2)
        o.append(box((d, w, h) if quer else (w, d, h), (y, q, z0 + h / 2) if quer else (q, y, z0 + h / 2), ms[i % len(ms)] if zack == 0 else rnd.choice(ms)))
    return o


def blockwand(x0, x1, y, z0, z1, ms, r=0.2, quer=False, stirn=None):
    """Wand aus liegenden Rundstämmen, stirn = helle Enden"""
    n = max(1, round((z1 - z0) / (r * 1.8))); h = (z1 - z0) / n; o = []
    for i in range(n):
        z = z0 + h * (i + 0.5); rot = (pi / 2, 0, 0) if quer else (0, pi / 2, 0)
        loc = (y, (x0 + x1) / 2, z) if quer else ((x0 + x1) / 2, y, z)
        o.append(cyl(r, x1 - x0, loc, ms[i % len(ms)], 8, rot))
        if stirn:
            o.append(cyl(r * 0.8, x1 - x0 + 0.05, loc, stirn, 8, rot))
    return o


def stamm(l, r, loc, rinde, stirn, rot=(0, pi / 2, 0), n=9, ringe=None):
    o = [cyl(r, l, loc, rinde, n, rot), cyl(r * 0.84, l + 0.05, loc, stirn, n, rot)]
    if ringe:
        o += [cyl(r * 0.52, l + 0.08, loc, ringe, n, rot), cyl(r * 0.36, l + 0.11, loc, stirn, n, rot)]
    return o


def saegeblatt(r, loc, stahl, nabe, eisen, zaehne=16, dick=0.12):
    """Kreissägeblatt in der XZ-Ebene (Achse y) mit schrägen Zähnen"""
    pts = []
    for i in range(zaehne):
        w = i * tau / zaehne
        pts += [(cos(w) * r, sin(w) * r), (cos(w + tau / zaehne * 0.62) * r * 0.86, sin(w + tau / zaehne * 0.62) * r * 0.86)]
    o = [prism(pts, dick, loc, stahl, plane="XZ")]
    x, y, z = loc
    o += [cyl(r * 0.62, dick + 0.04, loc, eisen, 18, (pi / 2, 0, 0)), cyl(r * 0.52, dick + 0.07, loc, stahl, 18, (pi / 2, 0, 0)),
          cyl(r * 0.27, dick + 0.2, loc, nabe, 10, (pi / 2, 0, 0)), cyl(r * 0.1, dick + 0.32, loc, eisen, 6, (pi / 2, 0, 0))]
    return o


def dreh(objs, w, um, achse="Y"):
    """fertige Teile um einen Punkt drehen"""
    m = Matrix.Translation(Vector(um)) @ Matrix.Rotation(w, 4, achse) @ Matrix.Translation(-Vector(um))
    for o in objs:
        o.matrix_world = m @ o.matrix_basis
    return objs


def axt(l, loc, stiel, stahl, schneide, band, w=0.0):
    """große Axt in der XZ-Ebene, Stiel nach unten, Kopf oben; loc = Mitte vom Stiel"""
    x, y, z = loc; k = l / 4.0; t = z + l * 0.36
    o = [box((0.24 * k, 0.22 * k, l), (x, y, z), stiel, 0.04 * k), box((0.32 * k, 0.28 * k, 0.5 * k), (x, y, z - l * 0.44), band, 0.04 * k),
         prism([(-0.45 * k, -0.4 * k), (0.1 * k, -0.42 * k), (1.1 * k, -0.95 * k), (1.28 * k, 0.0), (1.1 * k, 0.85 * k), (0.1 * k, 0.4 * k), (-0.45 * k, 0.36 * k)], 0.34 * k, (x, y, t), stahl, plane="XZ"),
         prism([(1.1 * k, -0.95 * k), (1.42 * k, -1.05 * k), (1.62 * k, 0.0), (1.42 * k, 0.95 * k), (1.1 * k, 0.85 * k), (1.28 * k, 0.0)], 0.2 * k, (x, y, t), schneide, plane="XZ"),
         box((0.36 * k, 0.4 * k, 0.9 * k), (x - 0.02 * k, y, t), band, 0.04 * k)]
    return dreh(o, w, loc)


def hammer(l, loc, stiel, kopf, band, w=0.0):
    x, y, z = loc; k = l / 4.0; t = z + l * 0.4
    o = [box((0.26 * k, 0.24 * k, l), (x, y, z), stiel, 0.04 * k), box((1.7 * k, 0.72 * k, 0.72 * k), (x, y, t), kopf, 0.12 * k),
         box((0.2 * k, 0.8 * k, 0.8 * k), (x - 0.62 * k, y, t), band, 0.08 * k), box((0.2 * k, 0.8 * k, 0.8 * k), (x + 0.62 * k, y, t), band, 0.08 * k)]
    return dreh(o, w, loc)


def rad(r, breit, loc, gummi, felge, nabe, achse="y", n=16, speichen=5):
    """dickes Rad (Reifen, Felge, Speichen)"""
    rot = (pi / 2, 0, 0) if achse == "y" else (0, pi / 2, 0)
    o = [cyl(r, breit, loc, gummi, n, rot, bevel=breit * 0.2), cyl(r * 0.66, breit + 0.04, loc, felge, n, rot), cyl(r * 0.2, breit + 0.16, loc, nabe, 8, rot)]
    for i in range(speichen):
        w = i * tau / speichen
        q = (cos(w) * r * 0.42, sin(w) * r * 0.42)
        if achse == "y":
            o.append(box((r * 0.44, breit + 0.1, r * 0.13), (loc[0] + q[0], loc[1], loc[2] + q[1]), nabe, rot=(0, -w, 0)))
        else:
            o.append(box((breit + 0.1, r * 0.44, r * 0.13), (loc[0], loc[1] + q[0], loc[2] + q[1]), nabe, rot=(w, 0, 0)))
    return o


def rund(r, z, n=12, sy=1.0, eck=0.0, x=0.0, y=0.0, w0=0.0):
    """Ring aus n Punkten; sy staucht in y, eck > 0 macht den Kreis kastiger"""
    p = []
    for i in range(n):
        w = w0 + i * tau / n; e = 2 + eck
        k = (abs(cos(w)) ** e + abs(sin(w)) ** e) ** (-1 / e)
        p.append((x + cos(w) * r * k, y + sin(w) * r * k * sy, z))
    return p


def schale(ringe, m):
    """geschlossener Körper aus übereinanderliegenden Ringen (Kuppel, Mütze, Flaschenofen)"""
    n = len(ringe[0]); vs = [p for r in ringe for p in r]
    fs = [tuple(range(n)), tuple(n * (len(ringe) - 1) + i for i in range(n))]
    for k in range(len(ringe) - 1):
        fs += [(n * k + i, n * k + (i + 1) % n, n * k + n + (i + 1) % n, n * k + n + i) for i in range(n)]
    return koerper(vs, fs, m)


def schraubenschluessel(l, loc, griff, stahl, w=0.0):
    """stehender Maulschlüssel in der XZ-Ebene; loc = Mitte"""
    x, y, z = loc; k = l / 4.6
    maul = [(cos(a) * 0.72 * k, sin(a) * 0.72 * k) for a in [pi / 2 + 0.55 + i * (tau - 1.1) / 11 for i in range(12)]]
    maul += [(0.3 * k, 0.1 * k), (0.0, -0.12 * k), (-0.3 * k, 0.1 * k)]
    o = [box((0.44 * k, 0.24 * k, l * 0.72), (x, y, z), stahl, 0.05 * k), box((0.54 * k, 0.34 * k, l * 0.34), (x, y, z - l * 0.1), griff, 0.08 * k),
         prism(maul, 0.34 * k, (x, y, z + l * 0.38), stahl, plane="XZ")]
    ring = [(cos(a) * 0.56 * k, sin(a) * 0.56 * k) for a in [i * tau / 12 for i in range(12)]]
    o += [prism([ring[i], ring[(i + 1) % 12], (ring[(i + 1) % 12][0] * 0.5, ring[(i + 1) % 12][1] * 0.5), (ring[i][0] * 0.5, ring[i][1] * 0.5)], 0.32 * k, (x, y, z - l * 0.39), stahl, plane="XZ") for i in range(12)]
    return dreh(o, w, loc)


def bueschel(x, y, z, ms, r=0.3, seed=0, n=3):
    """Gras- oder Blätterpolster"""
    rnd = random.Random(seed * 7 + 1)
    return [ico(r * rnd.uniform(0.7, 1.1), (x + rnd.uniform(-r, r), y + rnd.uniform(-r, r) * 0.7, z + rnd.uniform(0, r * 0.3)), ms[i % len(ms)], 1, (1.2, 1.1, 0.75)) for i in range(n)]


def blume(x, y, z, stiel, bluete, mitte, h=0.35, r=0.12):
    o = [cyl(0.025, h, (x, y, z + h / 2), stiel, 4)]
    o += [ico(r * 0.62, (x + cos(k * tau / 5) * r, y + sin(k * tau / 5) * r, z + h), bluete, 0, (1, 1, 0.55)) for k in range(5)]
    return o + [ico(r * 0.55, (x, y, z + h + 0.03), mitte, 0)]


def fass(x, y, z, r, h, holz, eisen, n=10):
    """bauchiges Fass"""
    return [cyl(r * 0.84, h / 2, (x, y, z + h * 0.25), holz, n, r2=r), cyl(r, h / 2, (x, y, z + h * 0.75), holz, n, r2=r * 0.84),
            cyl(r * 0.96, h * 0.09, (x, y, z + h * 0.22), eisen, n), cyl(r * 0.96, h * 0.09, (x, y, z + h * 0.78), eisen, n)]


def dreiecke(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)
