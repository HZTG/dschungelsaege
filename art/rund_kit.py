# Baukasten für runde Camp-Bauten (Update 149, Viertel "handel" und Lagerfeuer-Platz): Schalen aus Ringen, Zeltkuppeln, Rohre, Bögen.
# Je Fläche ein eigenes Material möglich (Streifen). Vorderseite = Blender +Y, z oben.
import math, random
from math import pi, sin, cos, tau
from lib import *


def netz(v, f, fm):
    """v = Punkte, f = Flächen (von außen gegen den Uhrzeiger), fm = Material je Fläche"""
    me = bpy.data.meshes.new("n"); me.from_pydata([tuple(p) for p in v], [], f)
    slots = []
    for m in fm:
        if m not in slots: slots.append(m)
    for m in slots: me.materials.append(m)
    for p, m in zip(me.polygons, fm): p.material_index = slots.index(m)
    o = bpy.data.objects.new("n", me); bpy.context.scene.collection.objects.link(o)
    return o


def kreis(x, y, z, a, b=None, n=12, eck=2.0, dreh=0.0):
    """Ring gegen den Uhrzeiger; eck 2 = Ellipse, 8 = Rechteck mit runden Ecken"""
    b = a if b is None else b
    out = []
    for i in range(n):
        w = i / n * tau + dreh
        r = ((abs(cos(w)) / max(a, 1e-4)) ** eck + (abs(sin(w)) / max(b, 1e-4)) ** eck) ** (-1 / eck)
        out.append((x + cos(w) * r, y + sin(w) * r, z))
    return out


def schale(ringe, m, unten=None, oben=None):
    """Haut über Ringe von unten nach oben. m = Material oder fn(ring, segment) (None = Loch)"""
    v, f, fm = [], [], []
    n = len(ringe[0])
    for r in ringe: v += list(r)
    for k in range(len(ringe) - 1):
        for i in range(n):
            j = (i + 1) % n
            mm = m(k, i) if callable(m) else m
            if mm:
                f.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i)); fm.append(mm)
    if unten: f.append(tuple(reversed(range(n)))); fm.append(unten)
    if oben: f.append(tuple(range((len(ringe) - 1) * n, len(ringe) * n))); fm.append(oben)
    return netz(v, f, fm)


def drehkoerper(x, y, profil, m, n=12, unten=None, oben=None, eck=2.0, tief=1.0, dreh=0.0):
    """profil = [(Radius, z), ...] von unten nach oben; tief = Verhältnis Tiefe zu Breite"""
    return schale([kreis(x, y, z, r, r * tief, n, eck, dreh) for r, z in profil], m, unten, oben)


ZWIEBEL = [(1.0, 0.0), (0.97, 0.12), (0.88, 0.28), (0.72, 0.44), (0.5, 0.59), (0.28, 0.72), (0.13, 0.85), (0.03, 1.0)]
SPITZ = [(1.0, 0.0), (0.74, 0.17), (0.5, 0.36), (0.3, 0.58), (0.14, 0.8), (0.03, 1.0)]


def zelt(x, y, z, a, b, h, farben, n=24, breit=2, form=ZWIEBEL, eck=7.0, volant=0.32):
    """gestreiftes Zeltdach über a x b (halbe Maße), unten fast eckig, oben rund, mit Zackenrand"""
    ringe = [kreis(x, y, z + t * h, a * s, b * s, n, 2 + (eck - 2) * max(0, s - 0.4) / 0.6, pi / n) for s, t in form]
    fb = lambda k, i: farben[(i // breit) % len(farben)]
    o = [schale(ringe, fb)]
    if volant:
        v, f, fm = [], [], []
        r0 = kreis(x, y, z + 0.02, a * 1.012, b * 1.012, n, eck, pi / n); r1 = kreis(x, y, z - volant * 0.45, a * 1.02, b * 1.02, n, eck, pi / n)
        for i in range(n):
            j = (i + 1) % n; q = len(v)
            mi = ((r1[i][0] + r1[j][0]) / 2, (r1[i][1] + r1[j][1]) / 2, z - volant)
            v += [r1[i], mi, r1[j], r0[j], r0[i]]; f.append((q, q + 1, q + 2, q + 3, q + 4)); fm.append(farben[(i // breit + 1) % len(farben)])
        o.append(netz(v, f, fm))
    return o


def rohr(pfad, r, m, n=8, zu=True):
    """Rohr entlang eines Pfads; r = Zahl oder Liste; m = Material oder fn(k, i)"""
    pf = [Vector(p) for p in pfad]
    ringe = []
    q = None
    for i, p in enumerate(pf):
        d = (pf[min(i + 1, len(pf) - 1)] - pf[max(i - 1, 0)]).normalized()
        q = d.to_track_quat('Z', 'Y') if q is None else (q @ Vector((0, 0, 1))).rotation_difference(d) @ q
        rr = r[i] if isinstance(r, (list, tuple)) else r
        ringe.append([p + q @ Vector((cos(w / n * tau) * rr, sin(w / n * tau) * rr, 0)) for w in range(n)])
    e = (m(0, 0) if callable(m) else m) if zu else None
    e2 = (m(len(pf) - 2, 0) if callable(m) else m) if zu else None
    return schale(ringe, m, e, e2)


def bogenpfad(x, y, z, r, von=0.0, bis=pi, n=10, hoch=1.0):
    """Halbkreis-Pfad in der XZ-Ebene"""
    return [(x + cos(von + (bis - von) * i / n) * r, y, z + sin(von + (bis - von) * i / n) * r * hoch) for i in range(n + 1)]


def torwand(bx, z0, z1, r, tz, y, dick, m, n=10):
    """Wand in der XZ-Ebene mit rundem Tor: halbe Breite bx, Tor-Halbmesser r, Bogen beginnt auf Höhe tz"""
    o = [prism([(s * r, z0), (s * bx, z0), (s * bx, tz), (s * r, tz)][::s], dick, (0, y, 0), m, plane='XZ') for s in (-1, 1)]
    for s in (-1, 1): o.append(prism([(s * r, tz), (s * bx, tz), (s * bx, z1), (s * r, z1)][::s], dick, (0, y, 0), m, plane='XZ'))
    a = [pi * i / n for i in range(n + 1)]
    for p, q in zip(a, a[1:]):
        o.append(prism([(cos(p) * r, tz + sin(p) * r), (cos(p) * r, z1), (cos(q) * r, z1), (cos(q) * r, tz + sin(q) * r)], dick, (0, y, 0), m, plane='XZ'))
    return o


def kugel(x, y, z, r, m, n=10, k=6, platt=1.0, eck=2.0, tief=1.0):
    return drehkoerper(x, y, [(max(0.01, cos(-pi / 2 + pi * i / k)) * r, z + sin(-pi / 2 + pi * i / k) * r * platt) for i in range(k + 1)], m, n, tief=tief, eck=eck)


def wimpelkette(a, b, durchhang, farben, n=8, gr=0.24, schnur=None):
    """bunte Wimpel an einer durchhängenden Schnur von a nach b"""
    a, b = Vector(a), Vector(b)
    p = [a.lerp(b, i / n) - Vector((0, 0, durchhang * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]
    v, f, fm = [], [], []
    for i in range(n):
        q = len(v); m = (p[i] + p[i + 1]) / 2 - Vector((0, 0, gr * 1.5))
        v += [p[i].lerp(p[i + 1], 0.12), m, p[i].lerp(p[i + 1], 0.88)]; f.append((q, q + 1, q + 2)); fm.append(farben[i % len(farben)])
    return [netz(v, f, fm)] + ([rohr(p, 0.02, schnur, 4)] if schnur else [])


def fahne(x, y, z, h, m, stange, kopf, lang=0.9):
    """Stange mit Wimpel nach links im Bild"""
    return [cyl(0.05, h, (x, y, z + h / 2), stange, 6), ico(0.1, (x, y, z + h + 0.05), kopf, 1),
            netz([(x, y, z + h - 0.05), (x, y, z + h - 0.6), (x + lang * 0.55, y + 0.08, z + h - 0.42), (x + lang, y - 0.04, z + h - 0.3), (x + lang * 0.55, y + 0.08, z + h - 0.16)], [(0, 1, 2, 3, 4)], [m])]


def blatt(p, richtung, lang, breit, m, haengt=0.5, n=4):
    """gebogenes Palmblatt mit Knick in der Mitte"""
    p = Vector(p); d = Vector(richtung).normalized(); q = d.cross(Vector((0, 0, 1))).normalized()
    v, f = [], []
    for i in range(n + 1):
        t = i / n; c = p + d * lang * t - Vector((0, 0, haengt * t * t * lang)); b = breit * math.sin(pi * min(1, 0.12 + t * 0.88)) * 0.5 + 0.01
        v += [c - q * b - Vector((0, 0, b * 0.4)), c, c + q * b - Vector((0, 0, b * 0.4))]
    for i in range(n):
        a = i * 3; f += [(a, a + 3, a + 4, a + 1), (a + 1, a + 4, a + 5, a + 2)]
    return netz(v, [tuple(reversed(x)) for x in f], [m] * len(f))


# Alle Farben einer Sorte (gleiches Pixel-Muster im Spiel, main.DETAIL_TEX) werden EIN Stoff, die Farbe steckt in den Ecken: wenige Zeichen-Aufrufe
SORTEN = [("Bark", "Bark"), ("Stirnholz", "Stirnholz"), ("Bambus", "Bambus"), ("Wood", "Wood"), ("Stone", "Stone"), ("Leaf", "Leaf"), ("Roof", "Roof"), ("Korb", "Korb"), ("Lehm", "Lehm"),
          ("Papier", "Papier"), ("Leder", "Leder"), ("Iron", "Iron"), ("Gold", "Iron"), ("Kupfer", "Iron"), ("Stoff", "Stoff"), ("Strick", "Stoff"), ("Water", None)]


def _sorte(m):
    b = m.node_tree.nodes["Principled BSDF"]
    if b.inputs["Emission Strength"].default_value > 1.5:
        return None
    for k, s in SORTEN:
        if m.name.startswith(k): return s
    return "Glatt"


HELL = 0.78  # im Spiel wirkt alles dunkler als in der Vorschau (Pixel-Muster, Schattenseite): Farben etwas anheben


def farben_in_ecken(o):
    me = o.data; alt = list(me.materials); neu = []; idx = {}
    ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
    for i, m in enumerate(alt):
        s = _sorte(m)
        nm = m.name if s is None else s
        if nm not in idx:
            idx[nm] = len(neu)
            if s is None: neu.append(m)
            else:
                z = mat("Bunt" + s if s == "Glatt" else s + "Bunt", (1, 1, 1), 0.35 if s == "Iron" else 0.0, 0.5 if s == "Iron" else 0.85)
                if not any(n.type == 'VERTEX_COLOR' for n in z.node_tree.nodes):
                    n = z.node_tree.nodes.new("ShaderNodeVertexColor"); n.layer_name = "Col"
                    z.node_tree.links.new(n.outputs[0], z.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
                neu.append(z)
    zu = [(idx[m.name if _sorte(m) is None else _sorte(m)], (1, 1, 1, 1) if _sorte(m) is None else tuple(m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value)) for m in alt]
    hell = lambda c: (*[v ** HELL for v in c[:3]], 1)
    ziel = []
    for p in me.polygons:
        k, c = zu[p.material_index]
        for li in p.loop_indices: ca.data[li].color = hell(c)
        ziel.append(k)
    me.materials.clear()
    for m in neu: me.materials.append(m)
    for p, k in zip(me.polygons, ziel): p.material_index = k
    me.color_attributes.active_color = ca
    return o
