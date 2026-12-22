# Baukasten für die Häuser im Camp (Bereich D): Dächer mit Schindelreihen, Giebel, Fachwerk, Fenster, Schornstein.
# Alles baut mit Blick nach +Y; stell() dreht und schiebt eine Gruppe an ihren Platz.
import math, random
from math import pi, sin, cos, atan2, hypot
from mathutils import Matrix, Vector
from lib import *


def stell(objs, loc=(0, 0, 0), rz=0.0):
    m = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(rz, 4, "Z")
    for o in objs:
        o.matrix_world = m @ o.matrix_basis
    return objs


def _seite(l, profil, m, m2, dick, reihe, s, rnd):
    o = []
    for (a, b) in zip(profil, profil[1:]):
        lang = hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, round(lang / reihe))
        w = atan2(b[1] - a[1], b[0] - a[0])
        for i in range(n):
            t = (i + 0.5) / n
            y, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            ll = l - rnd.choice((0.0, 0.05, 0.1))
            w2 = w - (-0.1 if a[0] < b[0] else 0.1)  # jede Reihe steht unten etwas ab
            o.append(box((ll, lang / n * 1.22, dick), (0, s * y, z), m, 0.03, rot=(s * w2, 0, 0)))
            for k in range(max(1, int(l / 3.2))):  # einzelne dunklere, dickere Schindeln
                x = rnd.uniform(-0.45, 0.45) * l
                o.append(box((rnd.uniform(0.45, 0.8), lang / n * 1.24, dick * 1.35), (x, s * y, z), m2, 0.02, rot=(s * w2, 0, 0)))
    return o


def dach(l, profil, m, m2, rand, dick=0.16, reihe=0.62, seed=1, first=True):
    """Satteldach, First entlang X. profil: Punkte (y > 0, z) von der Traufe zum First (y = 0)."""
    rnd = random.Random(seed)
    o = _seite(l, profil, m, m2, dick, reihe, 1, rnd) + _seite(l, profil, m, m2, dick, reihe, -1, rnd)
    for x in (-l / 2, l / 2):  # Windbretter
        for s in (-1, 1):
            for (a, b) in zip(profil, profil[1:]):
                lang = hypot(b[0] - a[0], b[1] - a[1])
                o.append(box((0.16, lang + 0.2, 0.3), (x, s * (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 0.05), rand, 0.03,
                             rot=(s * atan2(b[1] - a[1], b[0] - a[0]), 0, 0)))
    if first:
        z = profil[-1][1]
        n = max(3, int(l / 0.9))
        for i in range(n):  # Firstkappen
            o.append(box((l / n * 1.04, 0.42, 0.2), (-l / 2 + l / n * (i + 0.5), 0, z + 0.1 + (i % 2) * 0.03), m2, 0.05))
    return o


def giebel(profil, x, m, dick=0.16, unten=None, rein=0.0):
    """Giebelwand unter dem Dachprofil, unten = Höhe der Unterkante."""
    p = [(max(0.0, y - rein), z - 0.12) for y, z in profil]
    z0 = unten if unten is not None else p[0][1]
    pts = [(-y, z) for y, z in p] + [(y, z) for y, z in reversed(p[:-1])]
    if z0 < p[0][1] - 0.01:
        pts = [(-p[0][0], z0)] + pts + [(p[0][0], z0)]
    return prism(pts, dick, (x, 0, 0), m)


def fenster(b, h, holz, glas, laden=None, kasten=None, bluete=None):
    """Fenster mit Rahmen, Kreuz, Läden und Blumenkasten, Mitte im Ursprung, Blick +Y."""
    o = [box((b, 0.08, h), (0, 0, 0), glas),
         box((b + 0.26, 0.2, 0.14), (0, 0.04, h / 2 + 0.05), holz, 0.02), box((b + 0.34, 0.26, 0.14), (0, 0.06, -h / 2 - 0.05), holz, 0.02),
         box((0.08, 0.12, h), (0, 0.03, 0), holz), box((b, 0.12, 0.08), (0, 0.03, h * 0.12), holz)]
    for s in (-1, 1):
        o.append(box((0.13, 0.18, h + 0.1), (s * (b / 2 + 0.05), 0.04, 0), holz, 0.02))
        if laden:
            o.append(box((b * 0.46, 0.08, h + 0.05), (s * (b / 2 + 0.13 + b * 0.23), 0.05, 0), laden, 0.02))
            for k in (-0.3, 0.3):
                o.append(box((b * 0.46, 0.05, 0.08), (s * (b / 2 + 0.13 + b * 0.23), 0.1, h * k), holz))
    if kasten:
        o.append(box((b + 0.3, 0.32, 0.26), (0, 0.24, -h / 2 - 0.2), holz, 0.02))
        for k in range(5):
            x = (k - 2) * b * 0.23
            o.append(ico(0.17, (x, 0.26, -h / 2 + 0.0), kasten, 1))
            if bluete and k % 2 == 0:
                o.append(ico(0.09, (x, 0.36, -h / 2 + 0.12), bluete, 1))
    return o


def schornstein(x, y, z0, z1, b, stein, dunkel):
    o = [box((b * 1.25, b * 1.25, (z1 - z0) * 0.45), (x, y, z0 + (z1 - z0) * 0.225), stein, 0.05),
         box((b, b, z1 - z0), (x, y, (z0 + z1) / 2), stein, 0.05),
         box((b * 1.3, b * 1.3, 0.22), (x, y, z1 - 0.1), dunkel, 0.04)]
    rnd = random.Random(int(x * 10 + z1))
    for i in range(7):  # einzelne Steine stehen vor
        s = rnd.choice((-1, 1))
        q = (x + s * b * 0.5, y + rnd.uniform(-0.3, 0.3) * b) if i % 2 else (x + rnd.uniform(-0.3, 0.3) * b, y + s * b * 0.5)
        o.append(box((b * 0.34, b * 0.34, 0.24), (*q, rnd.uniform(z0 + (z1 - z0) * 0.5, z1 - 0.4)), dunkel, 0.04))
    for s in (-1, 1):
        o.append(cyl(b * 0.2, 0.42, (x + s * b * 0.27, y, z1 + 0.2), dunkel, 8, r2=b * 0.16))
    return o


def laterne(x, y, z, eisen, glut, arm=0.5):
    """Wandlaterne am Arm, Wand hinten (Blick +Y)."""
    return [box((0.08, arm, 0.08), (x, y + arm / 2, z + 0.42), eisen), box((0.12, 0.08, 0.4), (x, y + 0.03, z + 0.32), eisen),
            cyl(0.02, 0.2, (x, y + arm, z + 0.32), eisen, 4), cyl(0.2, 0.14, (x, y + arm, z + 0.2), eisen, 6, r2=0.05),
            cyl(0.13, 0.26, (x, y + arm, z), glut, 6, r2=0.15), cyl(0.16, 0.05, (x, y + arm, z - 0.15), eisen, 6)]


def bogen(r_innen, r_aussen, dick, loc, m, n=9, von=0.0, bis=pi):
    """Halbrunder Bogen in der XZ-Ebene."""
    a = [von + (bis - von) * i / n for i in range(n + 1)]
    pts = [(cos(w) * r_aussen, sin(w) * r_aussen) for w in a] + [(cos(w) * r_innen, sin(w) * r_innen) for w in reversed(a)]
    return prism(pts, dick, loc, m, plane="XZ")
