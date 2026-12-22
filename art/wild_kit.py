# Baukasten Abenteuer-Viertel (Update 149): runde Formen statt Kisten. Drehkörper, Röhren, Ringstücke, Sterne, Blätter.
# Ergänzt lib.py; jedes Teil ist ein eigenes Objekt mit einem Material, join() macht daraus ein Modell.
import math, random
import bpy, bmesh
from math import pi, sin, cos, tau
from mathutils import Vector, Matrix
from lib import *
from lib import _finish


def aus(bm, m, loc=(0, 0, 0), rot=(0, 0, 0)):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("w"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("w", me); bpy.context.scene.collection.objects.link(o)
    o.location = loc; o.rotation_euler = rot
    bpy.context.view_layer.update()
    return _finish(o, m)


def pol(r, a, z=0.0):
    return Vector((cos(a) * r, sin(a) * r, z))


def dreh(prof, m, n=16, loc=(0, 0, 0), luecke=None, wob=None, start=0.0, rot=(0, 0, 0)):
    """Drehkörper: prof = [(r, z), ...] von unten nach oben. luecke = fn(winkel, z) -> True: Fläche fehlt. wob = fn(winkel, z) -> Faktor"""
    bm = bmesh.new(); ringe = []
    for r, z in prof:
        ringe.append([bm.verts.new(pol(r * (wob(i / n * tau + start, z) if wob else 1.0), i / n * tau + start, z)) for i in range(n)])
    for k in range(len(prof) - 1):
        for i in range(n):
            j = (i + 1) % n
            if luecke and luecke(((i + 0.5) / n * tau + start) % tau, (prof[k][1] + prof[k + 1][1]) / 2):
                continue
            bm.faces.new((ringe[k][i], ringe[k][j], ringe[k + 1][j], ringe[k + 1][i]))
    if not luecke:
        for k in (0, -1):
            if prof[k][0] > 0.002:
                bm.faces.new(ringe[k])
    return aus(bm, m, loc, rot)


def rohr(pfad, radien, m, n=7, platt=1.0):
    """Röhre entlang eines Pfads (Wurzel, Ranke, Rundholz); radien = Zahl oder Liste"""
    p = [Vector(q) for q in pfad]
    if not isinstance(radien, (list, tuple)):
        radien = [radien] * len(p)
    bm = bmesh.new(); ringe = []; x = None
    for i, q in enumerate(p):
        d = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
        if x is None:
            x = d.orthogonal().normalized()
        x = (x - d * x.dot(d)).normalized(); y = d.cross(x)
        ringe.append([bm.verts.new(q + (x * cos(a) + y * sin(a) * platt) * max(radien[i], 0.004)) for a in (k / n * tau for k in range(n))])
    for r0, r1 in zip(ringe, ringe[1:]):
        for i in range(n):
            bm.faces.new((r0[i], r0[(i + 1) % n], r1[(i + 1) % n], r1[i]))
    bm.faces.new(ringe[0]); bm.faces.new(ringe[-1])
    return aus(bm, m)


def ringstueck(r0, r1, a0, a1, z0, z1, m, seg=3):
    """Stück eines flachen Rings (Stufe, Balkon)"""
    bm = bmesh.new(); s = []
    for i in range(seg + 1):
        a = a0 + (a1 - a0) * i / seg
        s.append([bm.verts.new(pol(r, a, z)) for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1))])
    for p, q in zip(s, s[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(s[0]); bm.faces.new(s[-1])
    return aus(bm, m)


def kreis(r, dick, loc, m, n=24, rad=6, von=0.0, bis=tau, rot=(0, 0, 0)):
    """Runder Reif in der XZ-Ebene (Achse Y)"""
    k = max(3, int(n * (bis - von) / tau))
    e = Matrix.Translation(Vector(loc)) @ __import__("mathutils").Euler(rot).to_matrix().to_4x4()
    pts = [e @ Vector((cos(von + (bis - von) * i / k) * r, 0, sin(von + (bis - von) * i / k) * r)) for i in range(k + 1)]
    return rohr(pts, dick, m, rad)


def stern(r, dick, loc, m, rot=(0, 0, 0), zacken=5, innen=0.45):
    """Stern in der XZ-Ebene, Blick +Y, mit erhabener Mitte"""
    bm = bmesh.new(); ring = []
    for i in range(zacken * 2):
        a = pi / 2 + i * pi / zacken; q = r if i % 2 == 0 else r * innen
        ring.append(bm.verts.new((cos(a) * q, 0, sin(a) * q)))
    v = bm.verts.new((0, dick, 0)); h = bm.verts.new((0, -dick, 0))
    for i in range(len(ring)):
        j = (i + 1) % len(ring)
        bm.faces.new((ring[i], ring[j], v)); bm.faces.new((ring[j], ring[i], h))
    return aus(bm, m, loc, rot)


def blatt(p, d, lang, breit, m, haengt=0.3, teile=4, knick=0.2, quer=None):
    """Großes gefaltetes Blatt ab p in Richtung d, biegt sich nach unten"""
    bm = bmesh.new(); p = Vector(p); d = Vector(d).normalized()
    q = Vector(quer).normalized() if quer else d.cross(Vector((0, 0, 1)))
    q = q.normalized() if q.length > 0.01 else Vector((1, 0, 0))
    alt = None
    for i in range(teile + 1):
        t = i / teile; b = breit * sin(pi * (0.12 + 0.88 * t)) * 0.5
        hoch = q.cross(d).normalized()
        if t < 1:
            neu = [bm.verts.new(p + q * b + hoch * b * knick), bm.verts.new(p), bm.verts.new(p - q * b + hoch * b * knick)]
        else:
            neu = [bm.verts.new(p)] * 3
        if alt:
            for k in (0, 1):
                f = [alt[k], alt[k + 1], neu[k + 1], neu[k]]
                bm.faces.new(f if t < 1 else f[:3])
        alt = neu
        p = p + d * lang / teile
        d = (d + Vector((0, 0, -haengt / teile))).normalized()
    return aus(bm, m)


def kristall(p, d, lang, r, m, n=5):
    d = Vector(d).normalized(); p = Vector(p)
    return rohr([p, p + d * lang * 0.72, p + d * lang], [r * 0.75, r, 0.004], m, n)


def tueren_bogen(b, h, m, loc, dick=0.08, n=7, rot=(0, 0, 0)):
    """Fläche mit Rundbogen oben (Tür, Fenster, Tafel), Unterkante Mitte = loc, Blick +Y"""
    r = b / 2
    pts = [(-r, 0), (r, 0)] + [(cos(pi * i / n) * r, h - r + sin(pi * i / n) * r) for i in range(n + 1)]
    bm = bmesh.new(); vs = [[bm.verts.new((x, y, z)) for x, z in pts] for y in (-dick / 2, dick / 2)]
    for v in vs:
        bm.faces.new(v)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((vs[0][i], vs[0][j], vs[1][j], vs[1][i]))
    return aus(bm, m, loc, rot)


def bogenrahmen(b, h, dick, m, loc, n=8, rad=6):
    """runder Wulst um eine Bogentür"""
    r = b / 2; x, y, z = loc
    pts = [(x + r, y, z)] + [(x + cos(pi * i / n) * r, y, z + h - r + sin(pi * i / n) * r) for i in range(n + 1)] + [(x - r, y, z)]
    return rohr(pts, dick, m, rad)


def setze(objs, loc=(0, 0, 0), rot=(0, 0, 0)):
    from mathutils import Euler
    m = Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4()
    bpy.context.view_layer.update()
    for o in objs:
        o.matrix_world = m @ o.matrix_world
    return objs


def dreiecke(o):
    o.data.calc_loop_triangles()
    print("%-16s %5d Dreiecke, %d Materialien, %s" % (o.name, len(o.data.loop_triangles), len(o.data.materials), [round(x, 2) for x in o.dimensions]))
    return o
