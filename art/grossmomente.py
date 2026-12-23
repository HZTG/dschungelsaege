# Update 165 "Große Momente" -> models/grossmomente.glb (grossmomente.gd, grossmoment_wald.gd, grossmoment_zauber.gd, grossmoment_himmel.gd)
# Netz-Baukasten wie art/ecken.py (gleicher Shader): Farbe je Dreieck, Alpha 0 = leuchtet. Blender: vorne +Y (Godot -Z).
# Aufruf: python art/grossmomente.py [Ordner für Vorschau-Bilder]
import os, sys, math, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Momente")
M.use_nodes = True
farbe = M.node_tree.nodes.new("ShaderNodeVertexColor"); farbe.layer_name = "Col"
M.node_tree.links.new(farbe.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
out = {}


class Rund(Netz):
    def rohr(self, pfad, radien, n, col, deckel=True):
        """wie Netz.rohr, aber der Querschnitt dreht sich nicht, wenn der Pfad durch die Senkrechte geht"""
        pfad = [Vector(p) for p in pfad]
        alt = None; q = None; ringe = []
        for i, p in enumerate(pfad):
            d = (pfad[min(i + 1, len(pfad) - 1)] - pfad[max(i - 1, 0)]).normalized()
            q = d.to_track_quat('Z', 'Y') if alt is None else alt.rotation_difference(d) @ q
            alt = d
            ringe.append([p + q @ Vector((math.cos(k / n * TAU) * radien[i], math.sin(k / n * TAU) * radien[i], 0)) for k in range(n)])
        self.loft(ringe, col, deckel)


def neu(seed):
    random.seed(seed)
    return Rund()


def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def glut(c): return (*c[:3], 0.0)
def fertig(n, name): out[name] = n.obj(name, M)
def bunt(c, a=.9, b=1.1): return lambda *_: hell(c, random.uniform(a, b))
def P(w, r, h=0.0): return Vector((math.sin(math.radians(w)) * r, math.cos(math.radians(w)) * r, h))
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)
X, Y, HOCH = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def brett(n, m, x, y, z, g, col, verj=1.0):
    m = Vector(m); x = Vector(x).normalized() * g[0] / 2; y = Vector(y).normalized() * g[1] / 2; z = Vector(z).normalized() * g[2] / 2
    u = [m - z + a * x + b * y for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    o = [m + z + a * x * verj + b * y * verj for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        j = (i + 1) % 4
        n.viereck(u[i], u[j], o[j], o[i], hell(col, .84 + .07 * i))
    n.viereck(o[0], o[1], o[2], o[3], hell(col, 1.12)); n.viereck(u[3], u[2], u[1], u[0], hell(col, .7))


def kiste(n, m, g, col, verj=1.0): brett(n, m, X, Y, HOCH, g, col, verj)


def blume(n, m, r, col, achse=HOCH, mitte=lin('ffd34a'), k=5):
    m = Vector(m); q = Vector(achse).to_track_quat('Z', 'Y')
    for i in range(k):
        a = i / k * TAU
        n.blatt(m, q @ Vector((math.cos(a), math.sin(a), .35)), r, r * .75, col, .15, .2, 2, .2)
    n.klump(m + q @ Vector((0, 0, r * .16)), r * .26, bunt(mitte), .7)


def auge(n, m, r, zu):
    """Auge mit Glanzpunkt, zu = Blickrichtung"""
    m = Vector(m); zu = Vector(zu).normalized()
    n.klump(m, r, lambda *_: lin('1c1512'), 1.0, .02)
    n.klump(m + zu * r * .72 + HOCH * r * .42, r * .34, lambda *_: lin('ffffff'), 1.0, .02)


def krone(n, m, r, menge, c1, c2, platt=.75):
    m = Vector(m)
    for i in range(menge):
        a = i * 2.4; f = (i / menge) ** .5
        q = m + Vector((math.cos(a) * r * f * .78, math.sin(a) * r * f * .78, r * .45 * (1 - f * f) + random.uniform(-.1, .1) * r))
        n.klump(q, r * random.uniform(.38, .5), lambda nn, p, k=random.uniform(.92, 1.1): hell(c1 if nn.z > .1 else c2, k), platt)


RINDE = lin('7b5136'); RINDE2 = lin('56362a'); HOLZ = lin('b07b43'); HOLZ2 = lin('7d4f2c'); HELLH = lin('e6bd80')
LAUB = lin('63b046'); LAUB2 = lin('3a7f3d'); MOOS = lin('86b340'); MOOS2 = lin('55893a'); STEIN = lin('a09d92'); STEIN2 = lin('77756d')
SEIL = lin('d9bd80'); GOLD = lin('f4bd3c'); ROT = lin('d9443a'); ROT2 = lin('a92f33'); ROSA = lin('ef77b4'); LILA = lin('9064d2'); BLAU = lin('4a92dd'); TUERK = lin('3fc7b8')
CREME = lin('f6e8c8'); DUNKEL = lin('2b1c16'); WARM = glut(lin('ffcb62')); ERDE = lin('6e4a30'); ERDE2 = lin('8f6644'); GELB = lin('ffd93d')
GRAU = lin('8fa3b5'); GRAU2 = lin('6d8093'); GRAU3 = lin('a9bccb')

# ================================================================ Umzug: Elefant (Mutter groß, Kind = verkleinert)
n = neu(1)
prof = [(-1.32, 1.52, .25), (-1.22, 1.55, .62), (-.8, 1.62, .92), (-.1, 1.62, 1.0), (.6, 1.66, .92), (1.05, 1.74, .68), (1.2, 1.78, .35)]
ringe = []
for y, z, r in prof:
    ringe.append([Vector((math.cos(a) * r * .92, y, z + math.sin(a) * r)) for a in [i / 12 * TAU for i in range(12)]])
n.loft(ringe[::-1], lambda p: hell(GRAU3 if p.z > 2.2 else (GRAU if p.z > 1.1 else GRAU2), random.uniform(.96, 1.04)), True, True)
n.rohr([(0, -1.28, 1.75), (0, -1.55, 1.5), (0, -1.6, 1.05)], [.07, .05, .04], 5, GRAU2); n.klump((0, -1.6, .98), .1, bunt(DUNKEL))
# Festdecke mit Goldrand, Troddeln und Blumenkranz
def decke(r_plus, y0, y1, w, col, st=9):
    for i in range(st):
        a0 = math.pi / 2 - w + 2 * w * i / st; a1 = math.pi / 2 - w + 2 * w * (i + 1) / st
        p = []
        for yy in (y0, y1):
            zz = 1.62; r = 1.0 + r_plus
            for a in (a0, a1): p.append(Vector((math.cos(a) * r * .94, yy, zz + math.sin(a) * r)))
        n.viereck(p[0], p[1], p[3], p[2], col(i) if callable(col) else col)
decke(.05, -.72, .5, 1.42, GOLD); decke(.075, -.6, .38, 1.32, lambda i: ROT if i % 2 else ROT2)
for sx in (-1, 1):
    for yy in (-.62, -.3, .02, .38): n.klump((sx * .99, yy, 1.62), .085, bunt(GOLD)); stange(n, (sx * .99, yy, 1.58), (sx * .99, yy, 1.36), .05, bunt(ROSA), 5, .07)
    blume(n, (sx * .82, -.1, 2.28), .3, [TUERK, GELB][sx > 0], (sx, 0, .75))
fertig(n, "Elefant")
n = neu(2)                               # Kopf, Ursprung am Hals
n.kugel((0, .42, .12), .66, 11, 7, lambda p: hell(GRAU3 if p.z > .35 else GRAU, random.uniform(.96, 1.04)), 0, 1, 1.0)
r = [(0, .92, -.02), (0, 1.18, -.35), (0, 1.26, -.75), (0, 1.3, -1.05), (0, 1.5, -1.25), (0, 1.74, -1.12)]
n.rohr(r, [.32, .25, .2, .17, .15, .13], 8, lambda p: hell(GRAU if int(p.z * 9) % 2 else GRAU3, random.uniform(.97, 1.03)))
for sx in (-1, 1):
    oh = [Vector((sx * .5, .3, .55)), Vector((sx * .98, .12, .86)), Vector((sx * 1.42, -.04, .62)), Vector((sx * 1.48, -.08, .05)), Vector((sx * 1.2, 0, -.48)), Vector((sx * .82, .14, -.62)), Vector((sx * .5, .32, -.3))]
    m = Vector((sx * .95, .16, .1))
    for i in range(7):
        a, b = oh[i], oh[(i + 1) % 7]
        for off, c in ((0.05, lin('e9a3ab') if i not in (0, 6) else GRAU3), (-.05, GRAU2)):
            v = Vector((0, off, 0))
            t = (m + v * .4, a + v, b + v); f = (sx > 0) == (off > 0)
            n.tri(t[0], t[1] if not f else t[2], t[2] if not f else t[1], hell(c, random.uniform(.95, 1.05)))
        n.viereck(a + Y * .05, b + Y * .05, b - Y * .05, a - Y * .05, GRAU)
    auge(n, (sx * .44, .88, .28), .115, (sx * .4, 1, .2))
    stange(n, (sx * .42, .86, .46), (sx * .52, .8, .5), .035, GRAU2, 5)
    n.rohr([(sx * .3, .92, -.22), (sx * .36, 1.2, -.42), (sx * .34, 1.42, -.34)], [.085, .07, .02], 6, CREME)
    n.klump((sx * .52, .82, .04), .1, lambda *_: lin('f0a0a8'), .5)
for i, c in enumerate((ROSA, GELB, TUERK, ROT, GELB)):
    a = math.radians(-62 + 31 * i); blume(n, (math.sin(a) * .6, .55, .12 + math.cos(a) * .66), .24, c, (math.sin(a), .35, math.cos(a)))
fertig(n, "ElefantKopf")
n = neu(3)
n.rohr([(0, 0, .15), (0, 0, -.5), (0, .03, -1.02), (0, .05, -1.18)], [.33, .27, .27, .31], 9, bunt(GRAU, .95, 1.05), True)
for i in (-1, 0, 1): n.klump((i * .15, .3, -1.12), .085, bunt(CREME), .8)
fertig(n, "ElefantBein")

# Blättertor: hier kommen die Tiere aus dem Wald und gehen wieder hinein
n = neu(5)
for i in range(15):
    a = math.pi * i / 14; m = Vector((-math.cos(a) * 2.15, 0, math.sin(a) ** .75 * 3.15))
    for k in range(2): n.klump(m + Vector((random.uniform(-.15, .15), (k - .5) * .9, .1)), random.uniform(.62, .8), lambda nn, p, f=random.uniform(.9, 1.12): hell(LAUB if nn.z > 0 else LAUB2, f), .9)
for i in range(13):
    a = math.pi * (i + .5) / 13; m = Vector((-math.cos(a) * 2.2, 1.02 if i % 2 else .98, .1 + math.sin(a) ** .75 * 3.2)); blume(n, m, .32, (ROSA, GELB, CREME, ROT, TUERK)[i % 5], (0, 1, .2))
for sx in (-1, 1):
    for i in range(4): n.blatt((sx * 2.6, .1 + .3 * i, 0), (sx * .8, .3 - .2 * i, 1), 1.3, .42, bunt(LAUB)(), .2, 1.2, 3)
fertig(n, "BlaetterTor")

# ================================================================ Regen: Floß, Kisten, Fässer
n = neu(10)                              # Deck oben bei 0.3, vorne +Y
for i in range(8):
    x = -1.58 + i * .452; l = 2.35 + random.uniform(-.12, .12)
    n.loft([n.ring((x, -l, .06), .235, 8, 0, Y), n.ring((x, 0, .06), .245, 8, 0, Y), n.ring((x, l, .06), .235, 8, 0, Y)], bunt(HOLZ if i % 2 else hell(HOLZ, .86), .93, 1.07))
    for s in (-1, 1):
        q = n.ring((x, s * (l + .004), .06), .19, 8, 0, Y * s); c = Vector((x, s * (l + .006), .06))
        for j in range(8): n.tri(c, q[j], q[(j + 1) % 8], HELLH)
for y in (-1.75, 0, 1.75): kiste(n, (0, y, .3), (3.7, .3, .08), HOLZ2)
for y in (-1.75, 1.75):
    for x in (-1.35, -.45, .45, 1.35): kiste(n, (x, y, .32), (.13, .38, .09), SEIL)
for sx in (-1, 1):
    for y in (-2.0, 0, 2.0): stange(n, (sx * 1.7, y, .1), (sx * 1.7, y, 1.12), .07, HOLZ2); n.klump((sx * 1.7, y, 1.14), .1, bunt(HELLH), .8)
    for y in (-2.0, 0): n.rohr([(sx * 1.7, y, 1.0), (sx * 1.7, y + 1, .82), (sx * 1.7, y + 2, 1.0)], [.035] * 3, 5, SEIL)
stange(n, (0, 1.3, .2), (0, 1.3, 3.5), .09, HOLZ2, 7, .06)
for i in range(4):                       # Fahne aus einem Riesenblatt
    n.viereck((.02, 1.3, 3.4 - i * .28), (1.35 - abs(1.5 - i) * .25, 1.3, 3.36 - i * .28), (1.35 - abs(.5 - i) * .25 - .1 * (i == 3), 1.3, 3.08 - i * .28), (.02, 1.3, 3.12 - i * .28), LAUB if i % 2 else MOOS)
stange(n, (0, 1.3, 2.35), (0, 1.85, 2.35), .035, HOLZ2); kiste(n, (0, 1.85, 2.06), (.24, .24, .32), WARM); kiste(n, (0, 1.85, 2.26), (.34, .34, .08), HOLZ2); kiste(n, (0, 1.85, 1.87), (.32, .32, .06), HOLZ2)
fertig(n, "Floss")
n = neu(11)
kiste(n, (0, 0, .36), (.74, .74, .7), HOLZ)
for z in (.06, .66): kiste(n, (0, 0, z), (.82, .82, .12), HOLZ2)
for x in (-1, 1):
    for y in (-1, 1): kiste(n, (x * .36, y * .36, .36), (.12, .12, .7), HOLZ2)
kiste(n, (0, 0, .73), (.16, .84, .04), ROT); kiste(n, (0, 0, .73), (.84, .16, .045), ROT)
for s in (-1, 1): n.klump((s * .14, 0, .83), .14, bunt(ROT), .7)
fertig(n, "FKiste")
n = neu(12)
prof = [(0, .3), (.12, .36), (.42, .41), (.72, .36), (.84, .3)]
n.loft([n.ring((0, 0, z), r, 10) for z, r in prof], bunt(HOLZ), True, True)
for z, r in ((.14, .375), (.7, .375), (.42, .42)): n.loft([n.ring((0, 0, z - .045), r, 10), n.ring((0, 0, z), r + .015, 10), n.ring((0, 0, z + .045), r, 10)], TUERK, False)
kiste(n, (0, 0, .86), (.2, .2, .06), HOLZ2)
fertig(n, "FFass")

# ================================================================ Affe: Altar, Zauberbanane, Bananenbund
n = neu(20)
hs = [(0, 1.5), (.18, 1.25), (.5, 1.12), (.78, 1.1), (.8, 1.0)]
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .05 * math.sin(i * 1.9)), 14) for z, r in hs], lambda p: hell(RINDE if int(p.x * 6 + p.y * 5) % 2 else RINDE2, random.uniform(.95, 1.1)))
for r, c in ((1.0, HELLH), (.68, hell(HELLH, .86)), (.36, HELLH)): n.loft([n.ring((0, 0, .8 + .006 * (1.1 - r)), r, 14)], c)
# geschnitztes Affengesicht vorne
n.klump((0, 1.08, .52), .34, bunt(HELLH), 1.0, .04); n.klump((0, 1.32, .4), .2, bunt(CREME), .8, .04)
for sx in (-1, 1): n.klump((sx * .38, 1.05, .56), .15, bunt(HOLZ), 1.0, .04); auge(n, (sx * .13, 1.36, .62), .06, (0, 1, .1))
kiste(n, (0, 1.5, .36), (.2, .03, .035), DUNKEL)
for i in range(16): w = i * 22.5; n.blatt(P(w, 1.1, .05), P(w, 1, .75), .95, .34, hell(LAUB if i % 2 else MOOS, random.uniform(.9, 1.1)), .2, 1.5, 3)
for w in (50, 130, 230, 310):
    stange(n, P(w, 1.75), P(w, 1.75, 1.5), .06, lin('c9b04e')); n.loft([n.ring(P(w, 1.75, 1.45), .1, 7), n.ring(P(w, 1.75, 1.68), .17, 7)], HOLZ2); n.klump(P(w, 1.75, 1.78), .14, lambda *_: WARM, 1.5)
fertig(n, "AffenAltar")
n = neu(21)
def banane(m, l, r, dreh=0.0, k=7, leucht=False, biss=False):
    pf = []
    for i in range(8):
        a = -1.05 + 2.1 * i / 7; pf.append(Vector(m) + Vector((math.cos(dreh) * (math.cos(a) - .6) * l * .62, math.sin(dreh) * (math.cos(a) - .6) * l * .62, math.sin(a) * l * .62)))
    c = glut(GELB) if leucht else GELB
    n.rohr(pf, [r * f for f in (.32, .72, .95, 1, 1, .9, .62, .3)], k, lambda p: c if random.random() > .18 else (glut(lin('ffc21f')) if leucht else lin('f0b323')), True)
    n.klump(pf[0], r * .36, bunt(HOLZ2)); stange(n, pf[-1], pf[-1] + (pf[-1] - pf[-2]) * .5, r * .26, lin('9aa33a'), 5)
banane((0, 0, 0), .95, .24, 0, 8, True)
fertig(n, "ZauberBanane")
n = neu(22)
for i in range(6): w = i * 60; q = P(w, .16); banane(q + Vector((0, 0, -.32)), .42, .085, math.radians(90 - w), 6)
stange(n, (0, 0, -.1), (0, 0, .35), .06, lin('9aa33a')); n.klump((0, 0, 0), .16, bunt(lin('9aa33a')), .7)
for w in (20, 140, 260): n.blatt((0, 0, .1), P(w, 1, .35), .8, .26, bunt(LAUB)(), .2, 1.4, 3)
fertig(n, "BananenBund")

# ================================================================ Winzig: Wunderpilz und das Land der Ameisen
n = neu(30)
n.rohr([(0, 0, 0), (.04, 0, .5), (0, .05, 1.25)], [.36, .26, .24], 9, bunt(CREME))
n.loft([n.ring((0, .05, 1.0), .26, 9), n.ring((0, .05, .9), .44, 9)], hell(CREME, .85), False)
n.kugel((0, .05, 1.02), 1.02, 14, 5, lambda p: hell(LILA if p.z < 1.55 else lin('b27cf0'), random.uniform(.95, 1.07)), .55, 1.0, .95)
n.loft([n.ring((0, .05, 1.17), 1.0, 14), n.ring((0, .05, 1.12), .25, 14)], glut(lin('d9b6ff')), False)
for w, r, z, s in ((20, .62, 1.78, .19), (95, .7, 1.7, .15), (165, .5, 1.86, .2), (235, .72, 1.68, .16), (300, .55, 1.82, .14), (60, .95, 1.42, .13), (205, .95, 1.42, .14), (275, .95, 1.45, .12), (130, .93, 1.44, .11), (0, 0, 2.0, .2)): n.klump(P(w, r, z) + Y * .05, s, lambda *_: glut(lin('fff2b8')), .55, .04)
for i in range(4): n.klump(P(-22 + i * 13, 1.0, 1.3 + .1 * (i % 2)) + Y * .02, .16, lambda *_: CREME, .9)   # angebissen
for w in range(0, 360, 40): n.blatt(P(w, .3), P(w, 1, .8), .55, .2, bunt(MOOS)(), .2, 1.4, 2)
fertig(n, "WunderPilz")
n = neu(31)                              # hohler Ast, liegt entlang Y, innen begehbar für Winzlinge
k = 12
for y0, y1, a_, b_ in ((-1.35, -.4, .36, .34), (-.4, .5, .34, .37), (.5, 1.35, .37, .35)):
    for i in range(k):
        w0, w1 = i / k * TAU, (i + 1) / k * TAU
        for r0, r1, um, c in ((a_, b_, False, RINDE), (.26, .26, True, HOLZ2)):
            p = [Vector((math.sin(w) * r, y, .27 + math.cos(w) * r)) for y, r in ((y0, r0), (y1, r1)) for w in (w0, w1)]
            f = hell(c, random.uniform(.88, 1.1)) if not (not um and math.cos((w0 + w1) / 2) > .55) else hell(MOOS, random.uniform(.9, 1.1))
            n.viereck(*((p[1], p[0], p[2], p[3]) if um else (p[0], p[1], p[3], p[2])), f)
for y, r in ((-1.35, .36), (1.35, .35)):
    for i in range(k):
        w0, w1 = i / k * TAU, (i + 1) / k * TAU; p = [Vector((math.sin(w) * q, y, .27 + math.cos(w) * q)) for q in (.26, r) for w in (w0, w1)]
        n.viereck(p[0], p[1], p[3], p[2], HELLH)
for y in (-.8, .1, .9): fc = [ROT, GELB, ROSA][int(y + 1)]; stange(n, (.1, y, .6), (.12, y, .78), .025, CREME, 5); n.kugel((.12, y, .76), .11, 8, 3, fc, .5, 1, .8)
fertig(n, "HohlAst")
n = neu(32)                              # Eichelhaus
n.kugel((0, 0, .22), .21, 10, 6, bunt(lin('c98d4b')), 0, 1, 1.05); n.kugel((0, 0, .29), .245, 10, 4, lambda p: hell(HOLZ2 if int(p.z * 40) % 2 else RINDE, random.uniform(.9, 1.1)), .5, 1, .8)
stange(n, (0, 0, .47), (.03, 0, .58), .025, RINDE2, 5); brett(n, (0, .195, .14), X, HOCH, Y, (.12, .2, .03), ROT); n.klump((.035, .215, .14), .012, lambda *_: GOLD)
for sx in (-1, 1): brett(n, (sx * .155, .125, .2), Vector((.6, -sx, 0)), HOCH, Vector((sx, .6, 0)), (.08, .08, .02), WARM)
kiste(n, (0, .28, .015), (.16, .12, .03), STEIN)
fertig(n, "EichelHaus")
n = neu(33)                              # Pilztreppe: Stufen je 0,12 hoch, oben ein flacher großer
for i, (x, y, z, r) in enumerate(((0, 0, .12, .2), (.3, .16, .24, .2), (.55, .42, .36, .21), (.55, .86, .48, .36))):
    stange(n, (x, y, -.02), (x, y, z - .02), .05 + .02 * (i == 3), CREME, 6); c = (ROT, lin('f0913a'), ROSA, ROT)[i]
    n.loft([n.ring((x, y, z - .07), r * .3, 9), n.ring((x, y, z - .06), r, 9), n.ring((x, y, z - .015), r * .97, 9), n.ring((x, y, z), r * .8, 9)], lambda p, c=c: hell(c if p.z > z - .05 else CREME, random.uniform(.95, 1.06)))
fertig(n, "PilzTreppe")
n = neu(34)                              # Keks, angebissen, lehnt schräg
for i in range(14):
    if i in (2, 3): continue
    w0, w1 = i / 14 * TAU, (i + 1) / 14 * TAU
    for z, um in ((.09, False), (0, True)):
        p = [Vector((0, 0, z)), Vector((math.cos(w0) * .42, math.sin(w0) * .42, z)), Vector((math.cos(w1) * .42, math.sin(w1) * .42, z))]
        n.tri(p[0], p[1 if not um else 2], p[2 if not um else 1], hell(lin('d79a4e'), random.uniform(.93, 1.07)))
    a, b = Vector((math.cos(w0) * .42, math.sin(w0) * .42, 0)), Vector((math.cos(w1) * .42, math.sin(w1) * .42, 0)); n.viereck(a, b, b + HOCH * .09, a + HOCH * .09, lin('b87936'))
for w in (2, 4):
    a = Vector((math.cos(w / 14 * TAU) * .42, math.sin(w / 14 * TAU) * .42, 0)); q = (Vector((0, 0, 0)), a, a + HOCH * .09, HOCH * .09); n.viereck(*q, lin('e8b56c'))
for w, r in ((100, .25), (160, .3), (220, .2), (290, .28), (330, .15), (0, .05), (250, .34)): n.klump((math.cos(math.radians(w)) * r, math.sin(math.radians(w)) * r, .095), .05, bunt(lin('4a2a1c')), .6)
fertig(n, "Keks")
n = neu(35); n.klump((0, 0, .05), .075, bunt(lin('e3a95c')), .9, .25); n.klump((.05, .02, .09), .03, bunt(lin('4a2a1c'))); fertig(n, "Kruemel")
n = neu(36)                              # Kieselbett und Moos rundherum, Bächlein aus Tau
for i in range(26): w = i * 360 / 26; n.klump(P(w, 4.1 + random.uniform(-.2, .2), .05), random.uniform(.14, .24), bunt(STEIN if i % 3 else STEIN2), .7)
for i in range(40): w = random.uniform(0, 360); r = random.uniform(3.3, 4.0); n.klump(P(w, r, .01), random.uniform(.1, .2), bunt(MOOS if i % 2 else MOOS2), .5)
for i in range(9): w = 25 + i * 40; blume(n, P(w, 3.6, .24), .13, (ROSA, CREME, BLAU)[i % 3]); stange(n, P(w, 3.6), P(w, 3.6, .24), .012, LAUB2, 4)
fertig(n, "MiniRand")

# ================================================================ Alles aus Holz: die bunten Blumen
n = neu(40)
n.rohr([(0, 0, 0), (.08, 0, .5), (0, .05, 1.15)], [.06, .05, .045], 6, LAUB)
for w in (60, 200, 310): n.blatt((.05, 0, .25), P(w, 1, .7), .6, .2, bunt(LAUB)(), .2, 1.3, 3)
for i, c in enumerate((ROT, lin('ff8b2b'), GELB, LAUB, TUERK, BLAU, LILA, ROSA)):
    a = i / 8 * TAU; n.blatt((0, .05, 1.2), (math.cos(a), .45 + .25, math.sin(a)), .52, .34, glut(c), .12, .1, 3, .1)
n.klump((0, .16, 1.2), .17, lambda *_: glut(lin('fff0b0')), 1.0, .05)
fertig(n, "FarbBlume")

# ================================================================ Riesen-Axt: Krater mit Rissen, Seil mit Griff
n = neu(50)
for i in range(20):
    w = i * 18 + random.uniform(-5, 5); r = random.uniform(1.5, 2.3); n.klump(P(w, r, .1), random.uniform(.3, .6), lambda nn, p, f=random.uniform(.88, 1.1): hell(MOOS if nn.z > .8 and w % 3 < 1 else (ERDE2 if nn.z > 0 else ERDE), f), .8, .25)
for i in range(9):
    w = i * 40 + 12; a, b, c = P(w, 1.6, .03), P(w + 6, 2.8, .035), P(w - 2, 4.0 + (i % 3) * .5, .03); q = P(w + 90, .16)
    n.viereck(a - q, a + q, b + q * .7, b - q * .7, DUNKEL); n.tri(b - q * .7, b + q * .7, c, DUNKEL)
fertig(n, "Krater")
n = neu(51); n.rohr([(0, 0, 0), (.03, 0, -.33), (-.03, 0, -.66), (0, 0, -1)], [.045] * 4, 6, bunt(SEIL)); fertig(n, "Seil")
n = neu(52); n.rohr([(-.28, 0, 0), (.28, 0, 0)], [.06, .06], 7, ROT, True); n.klump((0, 0, .05), .1, bunt(SEIL)); n.klump((-.3, 0, 0), .07, bunt(GOLD)); n.klump((.3, 0, 0), .07, bunt(GOLD)); fertig(n, "SeilGriff")

# ================================================================ Baum, der weggeht
n = neu(60)                              # Körper, Ursprung an der Hüfte, Gesicht vorne
hs = [(0, .62), (.35, .66), (.9, .55), (1.6, .47), (2.3, .42), (2.9, .5)]
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .07 * math.sin(i * 2.6)), 12, .13 * j) for j, (z, r) in enumerate(hs)], lambda p: hell(RINDE if random.random() > .35 else hell(RINDE, 1.16), random.uniform(.93, 1.06)), False, True)
n.rohr([(0, .5, 1.28), (0, .78, 1.2), (0, .92, 1.12)], [.17, .15, .13], 7, bunt(hell(RINDE, 1.3)))                 # Nase
for sx in (-1, 1): n.rohr([(sx * .06, .62, .98), (sx * .34, .62, .9), (sx * .52, .5, .98)], [.1, .12, .03], 6, bunt(MOOS))   # Moos-Schnurrbart
n.rohr([(-.16, .6, .76), (0, .64, .7), (.16, .6, .76)], [.035, .045, .035], 5, DUNKEL)
for w, z in ((100, 2.5), (250, 2.35), (180, 2.6)): n.rohr([P(w, .35, z), P(w, .85, z + .5), P(w + 12, 1.1, z + 1.0)], [.15, .11, .07], 6, bunt(RINDE))
for i in range(6): w = 140 + i * 40; n.klump(P(w, .56, .2 + .1 * (i % 3)), .2, bunt(MOOS2), .6)
fertig(n, "WbKoerper")
n = neu(61)
for sx in (-1, 1):
    n.kugel((sx * .22, .47, 1.55), .17, 9, 6, lambda *_: lin('fffaf0')); n.klump((sx * .2, .62, 1.55), .08, lambda *_: lin('20140f'), 1, .02); n.klump((sx * .2 + .03, .69, 1.59), .025, lambda *_: lin('ffffff'))
    n.rohr([(sx * .06, .6, 1.76), (sx * .25, .6, 1.84), (sx * .42, .48, 1.78)], [.03, .06, .03], 5, MOOS2)
fertig(n, "WbAugen")
n = neu(62)
for sx in (-1, 1):
    n.kugel((sx * .22, .47, 1.55), .17, 9, 6, bunt(hell(RINDE, 1.25))); n.rohr([(sx * .1, .62, 1.52), (sx * .22, .65, 1.48), (sx * .34, .58, 1.52)], [.02, .025, .02], 5, DUNKEL)
fertig(n, "WbAugenZu")
n = neu(63); krone(n, (0, 0, 3.75), 1.75, 17, LAUB, LAUB2, .8); fertig(n, "WbKrone")
n = neu(64)
for i in range(26): a = i * 2.4; f = ((i + .5) / 26) ** .5; m = Vector((math.cos(a) * 1.75 * f * .95, math.sin(a) * 1.75 * f * .95, 3.75 + 1.75 * .82 * math.sqrt(max(0, 1 - f * f * .8)))); blume(n, m, .34, (ROSA, CREME, lin('ffa7cf'))[i % 3], m - Vector((0, 0, 3.6)))
fertig(n, "WbBlueten")
n = neu(65); n.rohr([(0, 0, .12), (0, .03, -.32), (0, .02, -.62)], [.25, .19, .22], 8, bunt(RINDE)); [n.rohr([(x, .05, -.62), (x * 1.5, .32, -.7), (x * 1.8, .52, -.74)], [.13, .1, .03], 6, bunt(RINDE2)) for x in (-.13, 0, .13)]; n.rohr([(0, 0, -.62), (0, -.25, -.72)], [.13, .04], 6, bunt(RINDE2)); fertig(n, "WbBein")
n = neu(66)                              # Arm hängt nach unten, Ursprung an der Schulter
n.rohr([(0, 0, .05), (.03, .06, -.5), (0, .2, -1.0)], [.13, .1, .08], 6, bunt(RINDE)); [n.rohr([(0, .2, -.98), (x, .28, -1.18), (x * 1.5, .3, -1.32)], [.05, .04, .015], 5, bunt(RINDE)) for x in (-.12, 0, .12)]; n.blatt((.03, .1, -.55), (.6, .4, .3), .4, .2, LAUB); fertig(n, "WbArm")
n = neu(67)                              # was er verliert: Hut, Nest, Koffer (Ursprung unten Mitte)
n.loft([n.ring((0, 0, .02), .62, 12), n.ring((0, 0, .09), .6, 12), n.ring((0, 0, .1), .36, 12)], bunt(lin('4f7f45'))); n.loft([n.ring((0, 0, .08), .37, 12), n.ring((0, 0, .24), .35, 12)], ROT, False); n.loft([n.ring((0, 0, .22), .36, 12), n.ring((.02, 0, .5), .28, 12), n.ring((.05, 0, .62), .16, 12)], bunt(lin('5b9150'))); n.blatt((.34, 0, .2), (.35, -.4, 1), .75, .16, GELB, .2, .3, 3)
n.loft([n.ring((0, 0, .0), .3, 12), n.ring((0, 0, .03), .62, 12)][::1], hell(lin('4f7f45'), .7), False)
fertig(n, "WbHut")
n = neu(68)
for i in range(16): w = i * 22.5; n.rohr([P(w - 20, .4, .1 + .05 * (i % 3)), P(w, .46, .16 + .04 * (i % 2)), P(w + 22, .4, .12 + .06 * (i % 3))], [.05] * 3, 5, bunt((HOLZ, HOLZ2, SEIL)[i % 3]))
n.loft([n.ring((0, 0, .02), .25, 10), n.ring((0, 0, .14), .4, 10)], HOLZ2, False, True); n.loft([n.ring((0, 0, .08), .36, 10)], SEIL)
for w, c in ((0, BLAU), (130, GELB)): m = P(w, .16, .24); n.klump(m, .15, bunt(c), .95, .05); n.klump(m + Vector((0, .05, .15)), .1, bunt(c), 1, .05); auge(n, m + Vector((-.05, .13, .18)), .025, (0, 1, 0)); auge(n, m + Vector((.05, .13, .18)), .025, (0, 1, 0)); n.blatt(m + Vector((0, .13, .13)), (0, 1, -.1), .1, .07, lin('ff9430'))
n.kugel(P(245, .17, .2), .11, 8, 6, bunt(CREME), 0, 1, 1.25)
fertig(n, "WbNest")
n = neu(69)
kiste(n, (0, 0, .3), (.86, .3, .56), lin('b5653a')); [kiste(n, (x, 0, .3), (.09, .33, .6), HOLZ2) for x in (-.24, .24)]; [kiste(n, (x * .4, y * .13, z), (.1, .08, .1), GOLD) for x in (-1, 1) for y in (-1, 1) for z in (.05, .55)]
n.rohr([(-.14, 0, .57), (-.1, 0, .72), (.1, 0, .72), (.14, 0, .57)], [.035] * 4, 5, HOLZ2); brett(n, (0, .16, .32), (1, 0, .15), (-.15, 0, 1), Y, (.24, .18, .02), GELB); n.blatt((.35, .05, .5), (.8, .1, .5), .3, .14, LAUB)
fertig(n, "WbKoffer")

# ================================================================ Stille Nacht: Stern
n = neu(80)
for s in (-1, 1):
    for i in range(10):
        r0, r1 = (.34 if i % 2 == 0 else .155), (.34 if i % 2 else .155); a0, a1 = i / 10 * TAU + TAU / 4, (i + 1) / 10 * TAU + TAU / 4
        t = [Vector((0, s * .12, 0)), Vector((math.cos(a0) * r0, 0, math.sin(a0) * r0)), Vector((math.cos(a1) * r1, 0, math.sin(a1) * r1))]
        n.tri(t[0], t[1 if s < 0 else 2], t[2 if s < 0 else 1], glut(lin('ffe58a') if i % 2 else lin('ffd24d')))
fertig(n, "Stern")

raus(os.path.join(D, "..", "models", "grossmomente.glb"), list(out.values()))
if len(sys.argv) > 1:
    for name, o in out.items(): render_icon(os.path.join(sys.argv[1], name + ".png"), [o], 300, cam_dir=(.7, 1.6, .7))
