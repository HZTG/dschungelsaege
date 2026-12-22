# Baukasten für das Spaß-Viertel (Update 149): runde, geschwungene Formen mit wenigen Dreiecken.
# Alles baut mit Blick nach +Y (Godot -Z), z oben. Jede Funktion gibt ein Objekt oder eine Liste zurück.
import bpy, bmesh, math
from math import pi, sin, cos, tau, atan2, hypot
from mathutils import Matrix, Vector
from lib import *


def netz(punkte, flaechen, mats, wahl=None):
    """Netz aus Punkten und Flächen, wahl[i] = Nummer des Materials der Fläche i. Außenseiten werden selbst gefunden."""
    me = bpy.data.meshes.new("n")
    me.from_pydata([tuple(p) for p in punkte], [], flaechen)
    for m in mats:
        me.materials.append(m)
    if wahl:
        for p, w in zip(me.polygons, wahl):
            p.material_index = w
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("n", me)
    bpy.context.scene.collection.objects.link(o)
    return o


def loft(ringe, m, deckel=True, boden=True):
    """Haut über gleich lange Punkt-Ringe. m = Material, Liste (reihum je Bahn) oder fn(ring, bahn) -> Material"""
    n = len(ringe[0]); mats = []; wahl = []; fl = []
    def nr(r, b):
        k = m(r, b) if callable(m) else m[b % len(m)] if isinstance(m, (list, tuple)) else m
        if k not in mats: mats.append(k)
        return mats.index(k)
    pts = [p for r in ringe for p in r]
    for r in range(len(ringe) - 1):
        for i in range(n):
            j = (i + 1) % n
            fl.append((r * n + i, r * n + j, (r + 1) * n + j, (r + 1) * n + i)); wahl.append(nr(r, i))
    for an, r in ((boden, 0), (deckel, len(ringe) - 1)):
        if an:
            pts.append(sum((Vector(p) for p in ringe[r]), Vector()) / n)
            for i in range(n):
                fl.append((r * n + i, r * n + (i + 1) % n, len(pts) - 1)); wahl.append(nr(min(r, len(ringe) - 2), i))
    return netz(pts, fl, mats, wahl)


def dreh(profil, m, n=12, loc=(0, 0, 0), sx=1.0, sy=1.0, eck=2.0, phase=0.0, deckel=True, boden=True):
    """Drehkörper aus (Radius, Höhe). sx/sy dehnen, eck > 2 macht den Grundriss eckiger mit runden Ecken."""
    ringe = []
    for r, z in profil:
        ring = []
        for i in range(n):
            a = i * tau / n + phase
            c, s = cos(a), sin(a)
            f = 1.0 if eck == 2.0 else (abs(c) ** eck + abs(s) ** eck) ** (-1.0 / eck)
            ring.append(Vector((loc[0] + c * f * r * sx, loc[1] + s * f * r * sy, loc[2] + z)))
        ringe.append(ring)
    return loft(ringe, m, deckel, boden)


def lang_ring(pfad, i):
    d = pfad[min(i + 1, len(pfad) - 1)] - pfad[max(i - 1, 0)]
    return d.normalized()


def rohr(pfad, r, m, n=6, deckel=True):
    """Rohr entlang eines Pfads, r = Zahl oder Liste"""
    pfad = [Vector(p) for p in pfad]
    ringe = []; alt = lang_ring(pfad, 0); q = alt.to_track_quat('Z', 'Y')
    for i, p in enumerate(pfad):
        d = lang_ring(pfad, i); q = alt.rotation_difference(d) @ q; alt = d  # Drehung mitnehmen, sonst verdrillt sich das Rohr
        rr = r[i] if isinstance(r, (list, tuple)) else r
        ringe.append([p + q @ Vector((cos(k * tau / n) * rr, sin(k * tau / n) * rr, 0)) for k in range(n)])
    return loft(ringe, m, deckel, deckel)


def form(pts, dick, loc, m, plane='XZ', rand=None, mitte=None):
    """Flache Form (von ihrer Mitte aus überall sichtbar: Stern, Herz, Wappen) mit Dicke. rand = Material der Kante"""
    n = len(pts); mx = sum(p[0] for p in pts) / n; my = sum(p[1] for p in pts) / n
    if mitte: mx, my = mitte
    def pkt(a, b, t):
        return Vector(loc) + Vector((a, t, b) if plane == 'XZ' else (t, a, b) if plane == 'YZ' else (a, b, t))
    v = [pkt(a, b, -dick / 2) for a, b in pts] + [pkt(a, b, dick / 2) for a, b in pts] + [pkt(mx, my, -dick / 2), pkt(mx, my, dick / 2)]
    f = []; w = []
    for i in range(n):
        j = (i + 1) % n
        f += [(i, j, 2 * n), (n + i, n + j, 2 * n + 1), (i, j, n + j, n + i)]; w += [0, 0, 1 if rand else 0]
    return netz(v, f, [m, rand] if rand else [m], w)


def stern(r, z=5, innen=0.45, dreh0=pi / 2):
    return [(cos(dreh0 + k * pi / z) * (r if k % 2 == 0 else r * innen), sin(dreh0 + k * pi / z) * (r if k % 2 == 0 else r * innen)) for k in range(z * 2)]


def kreis(rx, ry=None, n=12, eck=2.0, von=0.0):
    ry = ry or rx; out = []
    for i in range(n):
        c, s = cos(von + i * tau / n), sin(von + i * tau / n)
        f = 1.0 if eck == 2.0 else (abs(c) ** eck + abs(s) ** eck) ** (-1.0 / eck)
        out.append((c * f * rx, s * f * ry))
    return out


def herz(r, n=10):
    return [(r * 1.0 * sin(t) ** 3, r * (0.8125 * cos(t) - 0.3125 * cos(2 * t) - 0.125 * cos(3 * t) - 0.0625 * cos(4 * t))) for t in (k * tau / n for k in range(n))]


def schildform(b, h, n=5, spitz=0.0):
    """Brett mit runden Enden links und rechts: gerade Mitte b x h"""
    r = h / 2
    p = [(b / 2 + sin(pi * k / n) * r * 0.6, -cos(pi * k / n) * r) for k in range(n + 1)]
    return p + [(-x, -z) for x, z in p]


def schieb(objs, loc=(0, 0, 0), rot=(0, 0, 0), sk=1.0):
    """Gruppe drehen (Euler), vergrößern und verschieben, fest eingebacken"""
    from mathutils import Euler
    m = Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((sk, sk, sk, 1.0))
    bpy.context.view_layer.update()
    for o in objs:
        o.data.transform(m @ o.matrix_world); o.matrix_world = Matrix.Identity(4)
    return objs


def verbiege(objs, fn):
    """Alle Punkte durch fn(Vector) -> Vector schicken: krumme Häuser, schiefe Dächer"""
    bpy.context.view_layer.update()
    for o in objs:
        o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
        for v in o.data.vertices:
            v.co = fn(v.co.copy())
    return objs


def blatt(p, richtung, lang, breit, m, haengt=0.7, teile=3):
    """Geknicktes Blatt aus wenigen Flächen, biegt sich nach unten (beide Seiten sichtbar durch Dicke)"""
    p = Vector(p); d = Vector(richtung).normalized(); quer = d.cross(Vector((0, 0, 1))).normalized()
    ob = []; un = []
    for i in range(teile + 1):
        t = i / teile
        b = breit * (0.35 + 1.3 * t if t < 0.5 else 2.0 * (1 - t)) * 0.5
        q = p.copy()
        ob.append((q - quer * b, q + Vector((0, 0, b * 0.35)), q + quer * b)); un.append(q)
        p = p + (d + Vector((0, 0, -haengt * t))).normalized() * lang / teile
    ringe = [[a, mi, c, mi - Vector((0, 0, 0.04))] for a, mi, c in ob]
    return loft(ringe, m)


def wimpel(a, b, farben, n=8, durch=0.4, gr=0.34, seil=None):
    """Wimpelkette von a nach b"""
    a, b = Vector(a), Vector(b); o = []
    pf = [a.lerp(b, i / n) - Vector((0, 0, 4 * durch * (i / n) * (1 - i / n))) for i in range(n + 1)]
    if seil: o.append(rohr(pf, 0.018, seil, 3))
    for i in range(n):
        p, q = pf[i], pf[i + 1]; m = (p + q) / 2; r = (q - p) * 0.4; t = r.cross(Vector((0, 0, 1))).normalized() * 0.018
        s = m - Vector((0, 0, gr))
        o.append(netz([m - r + t, m + r + t, s + t, m - r - t, m + r - t, s - t], [(0, 1, 2), (3, 5, 4), (0, 2, 5, 3), (1, 4, 5, 2), (0, 3, 4, 1)], [farben[i % len(farben)]]))
    return o


def birnen(punkte, m, r=0.1):
    """Kleine Lampen: je 8 Dreiecke"""
    return [netz([(x + r, y, z), (x - r, y, z), (x, y + r, z), (x, y - r, z), (x, y, z + r), (x, y, z - r)],
                 [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)], [m]) for x, y, z in punkte]


def fleck(r, loc, richtung, m, n=6):
    """Flacher Punkt (Würfelauge, Nagelkopf): nur eine Fläche"""
    q = Vector(richtung).to_track_quat('Z', 'Y')
    o = netz([Vector(loc) + q @ Vector((cos(k * tau / n) * r, sin(k * tau / n) * r, 0)) for k in range(n)], [tuple(range(n))], [m])
    if o.data.polygons[0].normal.dot(Vector(richtung)) < 0: o.data.flip_normals()
    return o


def dreiecke(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def vorschau(name, objs, dirs=((0.8, 1.7, 0.6), (-1.2, -1.5, 0.8)), size=420):
    """Nur mit VORSCHAU=Ordner: Probebilder rendern"""
    import os
    ziel = os.environ.get("VORSCHAU")
    nur = os.environ.get("NUR")
    if ziel and (not nur or name in nur.split(",")):
        for i, d in enumerate(dirs):
            render_icon("%s/%s_%d.png" % (ziel, name, i), objs, size, cam_dir=d)


def kasten(profil, b, t, m, loc=(0, 0, 0), n=16, eck=8.0):
    """Möbel-Körper mit runden Ecken: profil = [(Einzug vom Rand, Höhe)], Grundfläche b x t"""
    ringe = [[Vector((loc[0] + x, loc[1] + y, loc[2] + z)) for x, y in kreis(b / 2 - e, t / 2 - e, n, eck, pi / n)] for e, z in profil]
    return loft(ringe, m)


def kurvdach(profil, stationen, m, m2, rand, reihen=2, dick=0.14, saat=3, seiten=(1, -1)):
    """Geschwungenes Schindeldach, First entlang X. profil: (y, z) von der Traufe zum First.
    stationen: (x, Breiten-Faktor, Höhen-Versatz) - damit hängt der First durch und die Enden schwingen hoch."""
    import random
    rnd = random.Random(saat); o = []
    linie = []
    for (a, b) in zip(profil, profil[1:]):
        for i in range(reihen): linie.append((a[0] + (b[0] - a[0]) * i / reihen, a[1] + (b[1] - a[1]) * i / reihen))
    linie.append(profil[-1])
    def p(x, f, d, y, z, s): return Vector((x, s * y * f, z + d))
    for s in seiten:
        for r, (u, v) in enumerate(zip(linie, linie[1:])):
            dy, dz = u[0] - v[0], v[1] - u[1]; l = hypot(dy, dz); ny, nz = dz / l, dy / l  # nach außen
            ringe = []
            for x, f, d in stationen:
                if r % 2: x *= 0.985
                ringe.append([p(x, f, d, v[0], v[1] , s), p(x, f, d, v[0] + ny * dick * 0.35, v[1] + nz * dick * 0.35, s),
                              p(x, f, d, u[0] + ny * dick * 1.25, u[1] + nz * dick * 1.25 - 0.04, s), p(x, f, d, u[0], u[1], s)])
            o.append(loft(ringe, lambda q, b: m2 if rnd.random() < 0.22 else m))
        for x, f, d in (stationen[0], stationen[-1]):  # Windbretter
            o.append(rohr([p(x, f, d, y, z + 0.04, s) for y, z in profil], 0.13, rand, 4))
    o.append(rohr([p(x * 1.02, f, d + 0.1, 0, profil[-1][1], 1) for x, f, d in stationen], 0.17, rand, 6))
    return o


def bogenfenster(b, h, holz, glas, loc=(0, 0, 0), rz=0.0):
    """Rundbogen-Fenster mit Kreuz, Mitte im Ursprung, Blick +Y"""
    def u(e): return [(-b / 2 - e, -h / 2 - e), (b / 2 + e, -h / 2 - e), (b / 2 + e, h / 2 - b / 2)] + [(cos(pi * k / 6) * (b / 2 + e), h / 2 - b / 2 + sin(pi * k / 6) * (b / 2 + e)) for k in range(1, 6)] + [(-b / 2 - e, h / 2 - b / 2)]
    o = [form(u(0.13), 0.14, (0, 0, 0), holz), form(u(0), 0.06, (0, 0.06, 0), glas), box((0.07, 0.05, h), (0, 0.1, 0), holz), box((b, 0.05, 0.07), (0, 0.1, -h * 0.08), holz),
         box((b + 0.42, 0.24, 0.1), (0, 0.06, -h / 2 - 0.12), holz)]
    return schieb(o, loc, (0, 0, rz))
