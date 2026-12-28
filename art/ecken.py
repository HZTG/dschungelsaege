# Update 160 "Entdecken": geheime Orte in allen 25 Zonen -> models/ecken.glb, icons/eck_<art>.png
# Netz-Baukasten wie art/spaetzonen.py (gleicher Shader): Farbe je Dreieck, Alpha 0 = leuchtet. Blender: vorne +Y (Godot -Z).
# Winkel wie in den ecken_*.gd: 0 = vorne, dann nach +X. Aufruf: python art/ecken.py [Ordner für Vorschau-Bilder]
import os, sys, math, random, subprocess
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector, Matrix
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Ecken")
M.use_nodes = True
farbe = M.node_tree.nodes.new("ShaderNodeVertexColor"); farbe.layer_name = "Col"
M.node_tree.links.new(farbe.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
out = {}


def neu(seed):
    random.seed(seed)
    return Netz()


def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def glut(c): return (*c[:3], 0.0)
def fertig(n, name): out[name] = n.obj(name, M)
def bunt(c, a=0.86, b=1.12): return lambda *_: hell(c, random.uniform(a, b))
def P(w, r, h=0.0): return Vector((math.sin(math.radians(w)) * r, math.cos(math.radians(w)) * r, h))
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)


def brett(n, m, x, y, z, g, col, verj=1.0):
    m = Vector(m); x = Vector(x).normalized() * g[0] / 2; y = Vector(y).normalized() * g[1] / 2; z = Vector(z).normalized() * g[2] / 2
    u = [m - z + a * x + b * y for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    o = [m + z + a * x * verj + b * y * verj for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        j = (i + 1) % 4
        n.viereck(u[i], u[j], o[j], o[i], hell(col, 0.84 + 0.07 * i))
    n.viereck(o[0], o[1], o[2], o[3], hell(col, 1.12)); n.viereck(u[3], u[2], u[1], u[0], hell(col, 0.7))


X, Y, HOCH = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
RINDE = lin('7b5136'); RINDE2 = lin('56362a'); HOLZ = lin('a8743f'); HOLZ2 = lin('77492a'); HELLH = lin('e0b272'); RING = lin('c08a4e')
MOOS = lin('7fa83c'); MOOS2 = lin('4f8336'); LAUB = lin('5aa644'); LAUB2 = lin('3b7f3c'); STEIN = lin('9a978c'); STEIN2 = lin('74726c')
SEIL = lin('d3b577'); EISEN = lin('5d636e'); GOLD = lin('f0b93a'); ROSA = lin('e65fa6'); CREME = lin('f4e3c0'); ROT = lin('d9483b')
DUNKEL = lin('2b1c16'); WARM = glut(lin('ffc861')); ERDE = lin('6e4a30'); ERDE2 = lin('8c6242'); TUERK = lin('4fd0c0'); BLAU = lin('4d8fd8'); LILA = lin('8a63c9')
SCHLAMM = lin('4b5a3a')


def kiste(n, m, g, col): brett(n, m, X, Y, HOCH, g, col)


def krone(n, m, r, menge, c1=LAUB, c2=LAUB2, platt=.72):
    """dichte Krone aus Büscheln, oben hell, unten dunkel"""
    m = Vector(m)
    for i in range(menge):
        a = i * 2.4; f = (i / menge) ** .5
        q = m + Vector((math.cos(a) * r * f * .78, math.sin(a) * r * f * .78, r * .42 * (1 - f * f) + random.uniform(-.15, .15) * r * .3))
        n.klump(q, r * random.uniform(.36, .5), lambda nn, p, k=random.uniform(.9, 1.12): hell(c1 if nn.z > .15 else c2, k), platt)


def stamm(n, r, h, seed, c1=RINDE, c2=RINDE2, wurzeln=7, seiten=14, luecke=None, oben=.72):
    """dicker Stamm mit Wurzelfuß. luecke(i, Höhe) = hier ist ein Loch"""
    ph = [random.Random(seed + i).random() * TAU for i in range(3)]
    hs = [0, .5, 1.1, 1.9, 2.9, h * .55, h * .8, h]
    hs = sorted(set(x for x in hs if x <= h))
    def rr(i, z):
        a = i / seiten * TAU
        return r * (1 - (1 - oben) * z / h) * (1 + .07 * math.sin(a * 3 + ph[0]) + .05 * math.sin(a * 5 + ph[1])) + max(0, 1 - z / 1.3) ** 2 * r * .35
    ringe = [[Vector((math.sin(i / seiten * TAU) * rr(i, z), math.cos(i / seiten * TAU) * rr(i, z), z)) for i in range(seiten)] for z in hs]
    for k in range(len(hs) - 1):
        for i in range(seiten):
            if luecke and luecke(i, (hs[k] + hs[k + 1]) / 2): continue
            j = (i + 1) % seiten
            n.viereck(ringe[k][j], ringe[k][i], ringe[k + 1][i], ringe[k + 1][j], hell((c1, c2, hell(c1, 1.12))[(i * 2 + k // 2) % 3], random.uniform(.94, 1.06)))
    m = HOCH * h
    for i in range(seiten): n.tri(m, ringe[-1][(i + 1) % seiten], ringe[-1][i], hell(HELLH, .95))
    for i in range(wurzeln):
        w = i * 360 / wurzeln + 360 / wurzeln / 2 + random.uniform(-8, 8); l = r * random.uniform(.7, 1.1)
        n.rohr([P(w, r * .95, .75), P(w + 5, r * 1.25, .38), P(w + 9, r * 1.2 + l, -.05)], [r * .24, r * .19, r * .06], 6, bunt(c2))
    return rr


def fels(n, m, r, c=STEIN, c2=STEIN2, platt=.8, moos=True):
    n.klump(m, r, lambda nn, p, k=random.uniform(.92, 1.08): hell(MOOS if moos and nn.z > .72 else (c if nn.z > -.1 else c2), k), platt, .12)


def farn(n, m, g=.6, c=LAUB):
    for i in range(6): a = i / 6 * TAU + random.random(); n.blatt(m, (math.cos(a), math.sin(a), 1.1), g, g * .3, hell(c, random.uniform(.8, 1.15)), .2, 1.4, 2)


def pilz(n, m, h, r, kappe, stiel=CREME):
    m = Vector(m); stange(n, m, m + HOCH * h, r * 0.26, stiel, 6, r * 0.2)
    n.kugel(m + HOCH * (h - r * 0.12), r, 9, 3, kappe, 0.5, 1.0, 0.72)
    n.loft([n.ring(m + HOCH * (h - r * 0.12), r * 0.2, 9), n.ring(m + HOCH * (h - r * 0.1), r, 9)], hell(stiel, 0.8), False)


# ================================================================ 1 Schatz
n = neu(1)                               # Platz: alte Steine im Kreis, einer mit Pfeil, Knochenfisch als Spaß
for w in (40, 95, 150, 210, 262, 318): fels(n, P(w, 3.6, .2), random.uniform(.5, .85), platt=1.1)
for w in range(0, 360, 24): farn(n, P(w + 9, 4.6 + (w % 5) * .3), .7)
stange(n, P(150, 2.4), P(150, 2.4, 1.7), .09, HOLZ2); brett(n, P(150, 2.4, 1.55), X, Y, HOCH, (1.1, .1, .42), HELLH)
for a, b_ in ((-.3, -.1), (.3, .1)): brett(n, P(150, 2.4, 1.55) + Vector((0, .07, 0)), (1, 0, a * 3), Y, HOCH, (.36, .04, .08), ROT)
fertig(n, "SchatzPlatz")
n = neu(2)                               # Erdhaufen mit rotem Kreuz aus Stöcken
n.loft([n.ring((0, 0, -.1), lambda i: 1.7 + .15 * math.sin(i * 2), 12), n.ring((0, 0, .28), lambda i: 1.25 + .12 * math.sin(i * 1.7), 12), n.ring((0, 0, .5), .6, 12)], bunt(ERDE2))
for i in range(9): n.klump(P(i * 40, 1.35, .15), .2, bunt(ERDE), .7)
for sg in (-1, 1): stange(n, (-.62, sg * .62, .52), (.62, -sg * .62, .56), .12, bunt(ROT), 6)
fertig(n, "SchatzHaufen")
n = neu(3)                               # Truhe ohne Deckel, vorne +Y
for z in (.12, .34, .56): kiste(n, (0, 0, z), (1.3, .8, .2), hell(HOLZ, 1 + .1 * (z - .3)))
kiste(n, (0, 0, .64), (1.1, .6, .06), DUNKEL)
for sg in (-.5, .5): kiste(n, (sg, 0, .35), (.12, .86, .72), GOLD)
for i in range(13): n.klump((random.uniform(-.42, .42), random.uniform(-.22, .22), .7), .13, lambda *_: hell(GOLD, random.uniform(.9, 1.3)), .6)
kiste(n, (0, .42, .52), (.2, .06, .24), GOLD)
fertig(n, "Truhe")
n = neu(4)                               # Deckel, dreht sich hinten (Ursprung an der Angel)
for i in range(6):
    a, b_ = math.pi * i / 6, math.pi * (i + 1) / 6
    p = [Vector((sx, .4 - math.cos(t) * .42, math.sin(t) * .34)) for t in (a, b_) for sx in (-.67, .67)]
    n.viereck(p[0], p[1], p[3], p[2], hell(HOLZ, .9 + .08 * i))
    for sx in (-.67, .67): n.tri((sx, .4, 0), (sx, p[0].y, p[0].z), (sx, p[2].y, p[2].z), HOLZ2)
for sg in (-.5, .5): n.rohr([(sg, .4 - math.cos(math.pi * i / 6) * .45, math.sin(math.pi * i / 6) * .37) for i in range(7)], [.07] * 7, 4, GOLD)
fertig(n, "TruheDeckel")
n = neu(5)                               # Schaufel, Griff oben
stange(n, (0, 0, .45), (0, 0, 1.5), .04, HOLZ); stange(n, (-.16, 0, 1.5), (.16, 0, 1.5), .04, HOLZ2)
n.loft([[(-.17, 0, .5), (.17, 0, .5), (.17, .05, .5), (-.17, .05, .5)], [(-.17, .02, .15), (.17, .02, .15), (.17, .06, .15), (-.17, .06, .15)], [(-.02, 0, 0), (.02, 0, 0), (.02, .02, 0), (-.02, .02, 0)]], EISEN)
fertig(n, "Schaufel")

# ================================================================ 2 Wasserfall mit Badezimmer
n = neu(10)
# Felswand als Hufeisen: vorne in der Mitte (4 m breit) fällt Wasser, dahinter ein Raum
def wand(w, r0, r1, h, seed):
    random.seed(seed)
    for k in range(4):
        z = h * k / 4 + .5
        for r in (r0, r1): n.klump(P(w, r, z) + Vector((0, 0, random.uniform(-.2, .3))), 1.25, lambda nn, p, f=random.uniform(.88, 1.1): hell(MOOS if nn.z > .75 and k == 3 else (STEIN if nn.z > -.2 else STEIN2), f), .95, .1)
for i, w in enumerate(range(45, 316, 18)): wand(w, 4.9, 5.7, 4.6, 20 + i)
for sx in (-1, 1):
    for z in (.5, 1.8, 3.1, 4.3): fels(n, (sx * 2.9, 3.4, z), 1.15, platt=1.0, moos=z > 4)
for x in (-2.4, -.8, .8, 2.4): fels(n, (x, 3.2, 4.9), 1.15, platt=.8)
for w in range(0, 360, 40): fels(n, P(w, 2.6, 5.3), 2.0, platt=.5)       # Dach
for x in (-1.6, 0, 1.6): fels(n, (x, 4.2, 5.25), .55, moos=False)
for w in (70, 100, 130, 160, 200, 230, 260, 290): farn(n, P(w, 5.9, 4.9), 1.2)
fertig(n, "FallFels")
n = neu(11)                              # Becken vorne
for i in range(15):
    w = -100 + i * 200 / 14; fels(n, Vector((0, 4.4, .08)) + P(w, 2.55), .42, platt=.8)
for sg in (-1, 1): farn(n, (sg * 3.4, 5.4, 0), .9); n.blatt((sg * 2.9, 6.2, 0), (0, .2, 1), 1.0, .14, MOOS2, .2, .3, 2)
fertig(n, "FallBecken")
n = neu(12)                              # Wasser-Vorhang: Rohlinge für water_mat (nur Form)
for i in range(6):
    x0, x1 = -1.9 + i * .633, -1.9 + (i + 1) * .633
    pr = [(0, 4.05, 5.3), (0, 4.55, 5.0), (0, 4.75, 3.2), (0, 4.9, 1.4), (0, 5.1, .1)]
    for a, b_ in zip(pr, pr[1:]):
        wl = .1 * math.sin(i * 2.1)
        n.viereck((x0, a[1] + wl, a[2]), (x1, a[1] + .1 * math.sin((i + 1) * 2.1), a[2]), (x1, b_[1] + .1 * math.sin((i + 1) * 2.1), b_[2]), (x0, b_[1] + wl, b_[2]), lin('7cc4ea'))
fertig(n, "FallWasser")
n = neu(13)                              # Badewanne aus einem Fass, Schaum, Seife, Laterne, Handtuch
n.loft([n.ring((0, 0, .05), .85, 12), n.ring((0, 0, .4), 1.0, 12), n.ring((0, 0, .85), 1.02, 12)], lambda p: hell(HOLZ if int((math.atan2(p.y, p.x) + 9) * 6) % 2 else HELLH, 1), False)
for z in (.25, .68): n.rohr([P(i * 30, 1.03, z) for i in range(13)], [.05] * 13, 4, EISEN, False)
for i in range(22): n.klump(P(i * 137.5, .85 * (i / 22) ** .5, .84), random.uniform(.16, .3), lambda *_: hell(lin('e9f7fb'), random.uniform(.95, 1.1)), .8, .06)
stange(n, (1.5, .1, 0), (1.5, .1, 1.5), .06, HOLZ2); stange(n, (1.5, .1, 1.45), (1.5, .7, 1.45), .05, HOLZ2)
brett(n, (1.5, .45, 1.05), Y, X, HOCH, (.45, .05, .8), lin('e6845a')); brett(n, (1.5, .45, .8), Y, X, HOCH, (.46, .06, .12), CREME)
kiste(n, (-1.35, .5, .2), (.5, .5, .4), HOLZ2); kiste(n, (-1.35, .5, .46), (.24, .16, .1), ROSA)
fertig(n, "Wanne")
n = neu(14)                              # Leuchtkristalle an der Wand
for w, h, g in ((120, 1.0, .5), (150, 2.2, .35), (205, .7, .6), (235, 1.9, .4), (180, 3.0, .3)):
    for j in range(4):
        d = (Vector((0, 0, 0)) - P(w, 1)).normalized() + Vector((random.uniform(-.6, .6), random.uniform(-.6, .6), random.uniform(.1, .9)))
        a = P(w, 3.95, h); d.normalize(); s_ = g * random.uniform(.6, 1.2); stange(n, a, a + d * s_, .11, glut(TUERK if j % 2 else lin('7fb8ff')), 5, .015)
fertig(n, "FallLicht")

# ================================================================ 3 Hohler Riese (liegt quer zum Weg-Blick: man läuft von vorne nach hinten durch)
n = neu(20)
def hr(i, S, r, y): a = i / S * TAU; return r * (1 + .05 * math.sin(a * 3 + 1) + .04 * math.sin(a * 5 + y * .4))
S = 16; ys = [6.4, 5.0, 3.0, 1.0, -1.0, -3.0, -5.0, -6.4]
aus = [[Vector((math.cos(i / S * TAU) * hr(i, S, 2.75, y), y + (.35 * math.sin(i * 2.3) if abs(y) > 6 else 0), 1.75 + math.sin(i / S * TAU) * hr(i, S, 2.75, y))) for i in range(S)] for y in ys]
inn = [[Vector((math.cos(i / S * TAU) * hr(i, S, 2.2, y), y + (.35 * math.sin(i * 2.3) if abs(y) > 6 else 0), max(.03, 1.75 + math.sin(i / S * TAU) * hr(i, S, 2.2, y)))) for i in range(S)] for y in ys]
for k in range(len(ys) - 1):
    for i in range(S):
        j = (i + 1) % S
        o = (i, k) in ((3, 3), (4, 3), (5, 1), (3, 5))   # Astlöcher oben: hier fällt Licht herein
        if o:
            for e, f, g, h_ in ((aus[k][i], aus[k][j], inn[k][j], inn[k][i]), (aus[k + 1][i], aus[k + 1][j], inn[k + 1][j], inn[k + 1][i]), (aus[k][i], aus[k + 1][i], inn[k + 1][i], inn[k][i]), (aus[k][j], aus[k + 1][j], inn[k + 1][j], inn[k][j])): n.viereck(e, f, g, h_, HELLH)
            continue
        n.viereck(aus[k][i], aus[k][j], aus[k + 1][j], aus[k + 1][i], hell(MOOS if 3 <= i <= 5 and (i + k) % 3 else (RINDE, RINDE2, hell(RINDE, 1.15))[(i + k // 2) % 3], random.uniform(.93, 1.07)))
        n.viereck(inn[k][j], inn[k][i], inn[k + 1][i], inn[k + 1][j], hell(HOLZ if i % 2 else HOLZ2, random.uniform(.9, 1.1)))
for r_, k in ((0, 0), (1, -1)):
    for i in range(S):
        j = (i + 1) % S; n.viereck(aus[k][i], aus[k][j], inn[k][j], inn[k][i], hell(HELLH if i % 2 else RING, 1))
for i, (y, x, s_) in enumerate(((4.4, 2.6, 1), (-2.2, -2.6, -1), (-4.6, 2.4, 1))):    # abgebrochene Äste
    n.rohr([(x, y, 2.6), (x + s_ * .9, y + .3, 3.4), (x + s_ * 1.5, y + .2, 4.3)], [.55, .4, .3], 7, bunt(RINDE2))
for y in (4.8, 1.6, -3.6): krone(n, (random.uniform(-.8, .8), y, 4.5), .8, 6, MOOS, MOOS2, .5)
for sg in (-1, 1):
    for y in (5.8, 2.2, -1.5, -5.4): fels(n, (sg * 2.9, y, .1), .55); farn(n, (sg * 3.4, y + .8, 0), .8)
fertig(n, "Hohl")
n = neu(21); pilz(n, (0, 0, 0), .5, .34, lin('8a7466')); pilz(n, (.32, .1, 0), .3, .2, lin('7b665a')); pilz(n, (-.24, .2, 0), .24, .16, lin('8a7466')); fertig(n, "PilzAus")
n = neu(22); pilz(n, (0, 0, 0), .5, .36, glut(TUERK)); pilz(n, (.32, .1, 0), .3, .22, glut(lin('9ff06a'))); pilz(n, (-.24, .2, 0), .24, .18, glut(TUERK)); fertig(n, "PilzAn")

# ================================================================ 4 Baum mit Tür
n = neu(30)
S = 18
def tr(i, z, r): a = i / S * TAU; return r * (1 - .05 * z / 4) * (1 + .05 * math.sin(a * 3 + .6) + .03 * math.sin(a * 7)) + max(0, 1 - z / 1.2) ** 2 * .5 * (r > 2.6)
hs = [0, .5, 1.2, 2.3, 3.1, 4.4, 6.0, 7.6]
aus = [[Vector((math.sin((i - .5) / S * TAU) * tr(i, z, 3.0), math.cos((i - .5) / S * TAU) * tr(i, z, 3.0), z)) for i in range(S)] for z in hs]
inn = [[Vector((math.sin((i - .5) / S * TAU) * 2.45, math.cos((i - .5) / S * TAU) * 2.45, z)) for i in range(S)] for z in hs[:5]]
def auf4(i, k): return (i == 0 and k < 3) or (i in (4, 14) and k == 2)          # Tür (20 Grad, 1.05 m) und zwei Fenster
for k in range(len(hs) - 1):
    for i in range(S):
        j = (i + 1) % S
        if auf4(i, k):
            if not (i == 0 and k > 0): n.viereck(aus[k][i], aus[k][j], inn[k][j], inn[k][i], HELLH)
            if not auf4(i, k + 1): n.viereck(aus[k + 1][j], aus[k + 1][i], inn[k + 1][i], inn[k + 1][j], HELLH)
            for e in (i, j): n.viereck(aus[k][e], inn[k][e], inn[k + 1][e], aus[k + 1][e], HELLH)
            continue
        n.viereck(aus[k][j], aus[k][i], aus[k + 1][i], aus[k + 1][j], hell((RINDE, RINDE2, hell(RINDE, 1.14))[(i * 2 + k // 2) % 3], random.uniform(.94, 1.06)))
        if k < 4: n.viereck(inn[k][i], inn[k][j], inn[k + 1][j], inn[k + 1][i], hell(HELLH if i % 2 else hell(HOLZ, 1.15), random.uniform(.94, 1.04)))
for i in range(S): n.tri((0, 0, 3.1), inn[4][i], inn[4][(i + 1) % S], hell(HOLZ, 1.1)); n.tri((0, 0, .04), inn[0][(i + 1) % S] + HOCH * .04, inn[0][i] + HOCH * .04, hell(HELLH if i % 2 else RING, .95))
for i in range(9): w = 25 + i * 39; n.rohr([P(w, 2.9, .8), P(w + 5, 3.8, .35), P(w + 9, 4.7 + (i % 3) * .4, -.05)], [.6, .42, .12], 6, bunt(RINDE2)) if 24 < (w % 360) < 336 else None
for w, h, l in ((60, 6.4, 3.2), (170, 6.8, 3.0), (285, 6.2, 3.4)): n.rohr([P(w, 2.2, h), P(w, 3.4, h + .6), P(w, 2.4 + l, h + 1.7)], [.6, .42, .2], 7, bunt(RINDE2))
krone(n, (0, 0, 8.6), 4.9, 26); [krone(n, P(w, 5.0, 8.0), 2.0, 7) for w in (60, 170, 285)]
stange(n, P(205, 2.5, 6.8), P(205, 3.1, 9.0), .28, STEIN2, 7); kiste(n, P(205, 3.12, 9.05), (.8, .8, .16), STEIN)                                    # Ofenrohr
for sg in (-1, 1): n.rohr([P(sg * 11, 3.12, 0), P(sg * 11, 3.12, 1.9), P(sg * 6, 3.2, 2.36), P(0, 3.22, 2.45)], [.12] * 4, 6, HELLH)   # Türrahmen
for w in (80, 280): n.rohr([P(w + 15 * math.cos(t), 3.0, 1.75 + .62 * math.sin(t)) for t in [i / 10 * TAU for i in range(11)]], [.09] * 11, 5, HELLH, False)
for i in range(5): n.klump(P(4 * math.sin(i * 2), 3.9 + i * .62, .02), .38, bunt(STEIN), .25)       # Trittsteine
for sg in (-1, 1): pilz(n, P(sg * 22, 4.1), .5, .34, ROT); farn(n, P(sg * 34, 4.4), .8)
brett(n, P(-19, 3.35, 1.35), P(71, 1), P(-19, 1), HOCH, (.5, .06, .34), HELLH)                                  # Briefkasten-Brett
# drinnen: Tisch, Sessel, Bett, Bild, Teppich
n.loft([n.ring((0, -.2, .06), 1.25, 12), n.ring((0, -.2, .08), 1.2, 12)], lambda p: ROT if int((math.atan2(p.y + .2, p.x) + 9) * 4) % 2 else CREME)
stange(n, (1.1, -.9, 0), (1.1, -.9, .7), .14, HOLZ2, 7); n.loft([n.ring((1.1, -.9, .7), .55, 10), n.ring((1.1, -.9, .8), .55, 10)], HELLH)
stange(n, (.95, -.8, .8), (.95, -.8, .98), .09, BLAU, 7); n.klump((1.3, -1.0, .9), .13, lin('c98a4b'), .8)
kiste(n, (-1.35, -.9, .28), (.85, 1.5, .3), HOLZ); kiste(n, (-1.35, -.75, .5), (.8, 1.2, .2), LILA); kiste(n, (-1.35, -1.5, .55), (.7, .3, .22), CREME)
brett(n, P(180, 2.38, 1.9), X, Y, HOCH, (.8, .06, .6), HOLZ2); brett(n, P(180, 2.33, 1.9), X, Y, HOCH, (.64, .06, .44), lin('9fd2e8')); n.tri((-.22, -2.28, 1.72), (.22, -2.28, 1.72), (0, -2.28, 2.08), MOOS2)
fertig(n, "TuerBaum")
n = neu(31)                              # Tür: Ursprung an der Angel (links), Breite 1.05 nach +X
for i in range(5): kiste(n, (.105 + i * .21, 0, 1.12 + .06 * math.sin(i / 4 * math.pi)), (.2, .1, 2.15 + .12 * math.sin(i / 4 * math.pi)), hell(lin('3f8f7a'), .9 + .08 * (i % 2)))
for z in (.55, 1.75): kiste(n, (.5, .07, z), (.95, .04, .12), EISEN)
n.klump((.9, .1, 1.1), .08, GOLD); n.rohr([P(i * 45, .14, 0) + Vector((.52, 0, 1.6)) - Vector((0, P(i * 45, .14).y, 0)) + Vector((0, .1, P(i * 45, .14).y)) for i in range(9)], [.03] * 9, 4, GOLD, False)
fertig(n, "TuerBlatt")
n = neu(32)                              # Igel mit Schlafmütze, Füße bei 0
n.kugel((0, 0, .42), .4, 10, 5, lin('c79a6a'), 0, 1, 1.0)
for i in range(46):
    a = i * 2.4; f = i / 46; d = Vector((math.cos(a) * math.sin(f * 2.2), -abs(math.sin(a)) * math.sin(f * 2.2) * .9 - .35, math.cos(f * 2.2) * .9 + .15)).normalized()
    q = Vector((0, -.04, .46)) + d * .34; stange(n, q, q + d * .24, .075, hell(lin('5a4336'), random.uniform(.85, 1.3)), 4, .01)
n.kugel((0, .3, .5), .24, 9, 5, CREME); n.kugel((0, .52, .47), .07, 7, 3, DUNKEL)
for sg in (-1, 1): n.kugel((sg * .1, .48, .6), .045, 6, 3, DUNKEL); n.klump((sg * .2, .16, .06), .13, lin('8a6548'), .6); n.kugel((sg * .24, .14, .72), .1, 7, 3, lin('8a6548')); stange(n, (sg * .34, .16, .42), (sg * .42, .36, .3), .07, lin('c79a6a'))
n.rohr([(0, .08, .78), (0, .02, .98), (.14, -.06, 1.14), (.34, -.08, 1.08)], [.25, .2, .12, .05], 8, lambda p: BLAU if int(p.z * 9) % 2 else CREME); n.kugel((.38, -.08, 1.05), .07, 7, 3, CREME)
fertig(n, "Igel")

# ================================================================ 5 Baum mit Gesicht
n = neu(40)
stamm(n, 1.7, 7.4, 40)
for w, h, l, hh in ((75, 4.6, 3.4, 1.2), (285, 4.9, 3.3, 1.4), (180, 5.6, 2.6, 1.6)):
    n.rohr([P(w, 1.1, h), P(w, 2.2, h + hh * .3), P(w + 4, l, h + hh)], [.5, .34, .16], 7, bunt(RINDE2))
    if w != 180:
        for k in range(4): n.rohr([P(w + 4, l, h + hh), P(w - 8 + k * 9, l + .55, h + hh + .25), P(w - 10 + k * 11, l + .8, h + hh + .65)], [.13, .08, .03], 5, RINDE2)
krone(n, (0, 0, 7.9), 3.7, 22)
q0 = 1.52
n.rohr([(0, q0, 3.2), (0, q0 + .34, 2.95), (.04, q0 + .62, 2.62), (0, q0 + .3, 2.42)], [.16, .26, .34, .16], 8, bunt(hell(RINDE, 1.2)))    # Nase
for sg in (-1, 1): n.kugel((sg * .62, q0 - .2, 3.2), .42, 10, 5, hell(RINDE2, .8), 0, 1, 1.0); n.kugel((sg * 1.0, q0 - .25, 2.5), .3, 8, 4, hell(RINDE, 1.25))
fertig(n, "GesichtBaum")
n = neu(41); n.kugel((0, 0, 0), .33, 10, 6, CREME); n.kugel((0, .22, 0), .17, 9, 4, lin('4a8f3a')); n.kugel((0, .32, 0), .09, 8, 3, DUNKEL); fertig(n, "GAuge")
n = neu(42); n.rohr([(-.5, -.06, -.04), (-.2, .1, .08), (.2, .1, .08), (.5, -.06, 0)], [.08, .17, .17, .07], 6, bunt(MOOS2)); [n.klump((-.36 + i * .18, .08, .1), .14, bunt(MOOS), .8) for i in range(5)]; fertig(n, "GBraue")
n = neu(43); n.kugel((0, 0, 0), .355, 10, 5, bunt(RINDE), .48, 1); fertig(n, "GLid")
def mund(name, pts, dicke, auf):
    global n
    n = neu(44); k = len(pts)
    if auf: n.loft([n.ring((0, -.06, 0), .01, 10, 0, Y), n.ring((0, .05, 0), lambda i: .42, 10, 0, Y)], DUNKEL, False); n.klump((0, .06, -.2), .2, ROT, .6)
    n.rohr(pts, [dicke] * k, 6, bunt(hell(RINDE2, .9)), True); fertig(n, name)
mund("GMundZu", [(-.62, 0, .12), (-.3, .1, -.03), (0, .14, -.06), (.3, .1, -.03), (.62, 0, .12)], .09, False)
mund("GMundBoese", [(-.62, 0, -.18), (-.35, .1, 0), (-.12, .13, -.08), (.12, .13, .02), (.35, .1, -.06), (.62, 0, -.2)], .1, False)
mund("GMundAuf", [(.44 * math.cos(i / 10 * TAU), .1, .44 * math.sin(i / 10 * TAU)) for i in range(11)], .1, True)

# ================================================================ 6 Schlafender Hügel
n = neu(50)
n.loft([n.ring((0, 0, -.2), lambda i: 4.7 + .25 * math.sin(i * 1.9), 20), n.ring((0, 0, .8), lambda i: 4.35 + .2 * math.sin(i * 1.7), 20), n.ring((0, 0, 1.8), lambda i: 3.4 + .2 * math.sin(i * 2.1), 20), n.ring((0, 0, 2.6), 2.1, 20), n.ring((0, 0, 2.95), .8, 20)], lambda p: hell(MOOS if (int(p.x * 2) + int(p.y * 2)) % 3 else MOOS2, random.uniform(.9, 1.12)))
for i in range(34):
    w = i * 137.5; f = (i / 34) ** .5; r = 4.3 * f; h = 2.95 * (1 - (r / 4.75) ** 2.3) - .02
    if abs(((w + 180) % 360) - 180) < 38 and r > 2.4: continue
    c = (ROSA, CREME, GOLD, LILA)[i % 4]; q = P(w, r, h); stange(n, q, q + HOCH * .3, .025, LAUB2, 4)
    for j in range(5): a = j / 5 * TAU; n.klump(q + Vector((math.cos(a) * .1, math.sin(a) * .1, .33)), .075, c, .6, .05)
    n.klump(q + HOCH * .36, .06, GOLD)
for sg in (-1, 1):
    for y in (4.75,): n.klump((sg * 2.0, y, .1), .75, bunt(MOOS), .7); [n.klump((sg * 2.0 + (i - 1) * .4, y + .6, .1), .2, bunt(MOOS2), .8) for i in range(3)]   # Pfoten
n.kugel((0, 4.05, 1.35), .5, 10, 5, bunt(lin('9cbf58')), 0, 1, .8)                               # Nase
for sg in (-1, 1): n.kugel((sg * .18, 4.5, 1.3), .1, 7, 3, DUNKEL); n.rohr([(sg * 2.3, 1.4, 2.0), (sg * 2.7, 1.5, 3.0), (sg * 2.9, 1.3, 3.5)], [.55, .5, .1], 7, bunt(MOOS2))   # Ohren
fertig(n, "Huegel")
n = neu(51); n.rohr([(-.4, 0, .06), (-.2, .07, -.07), (0, .09, -.11), (.2, .07, -.07), (.4, 0, .06)], [.07] * 5, 5, DUNKEL); fertig(n, "HuegelZu")
n = neu(52); n.kugel((0, 0, 0), .42, 10, 5, CREME); n.kugel((0, .28, 0), .21, 9, 4, GOLD); n.kugel((0, .4, 0), .11, 7, 3, DUNKEL); fertig(n, "HuegelAuf")

# ================================================================ 7 Altes Holzfäller-Lager
n = neu(60)
Z = lin('c9a877'); Z2 = lin('a98a5e')
a, b_ = Vector((-3.6, -1.2, 2.3)), Vector((-1.2, -3.6, 1.7)); q = (b_ - a).cross(HOCH).normalized()          # Zelt, eine Seite hängt durch
for sg in (-1, 1):
    f0, f1 = a + q * sg * 1.5 - HOCH * 2.3, b_ + q * sg * 1.5 - HOCH * 1.7; m1, m2 = (a + f0) / 2 - HOCH * .12, (b_ + f1) / 2 - HOCH * (.5 if sg > 0 else .15)
    for x, y in ((a, m1), (m1, f0)):
        x2, y2 = (b_, m2) if x is a else (m2, f1); n.viereck(x, y, y2, x2, hell(Z if x is a else Z2, 1.05 if sg > 0 else .9))
n.tri(b_, b_ + q * 1.5 - HOCH * 1.7, b_ - q * 1.5 - HOCH * 1.7, Z2)
for p in (a, b_): stange(n, (p.x, p.y, 0), p + HOCH * .3, .06, HOLZ2)
brett(n, (-2.0, -1.9, 1.35), (1, -1, 0), (1, 1, .9), (0, -.6, 1), (.6, .5, .04), lin('b0563f'))          # Flicken
for i in range(9): fels(n, P(i * 40, .75, .08) + Vector((.3, .6, 0)), .22, platt=.8, moos=False)
for i in range(4): a_ = i * 1.6; stange(n, Vector((.3, .6, .08)) + P(i * 90, .55), Vector((.3, .6, .32)) + P(i * 90 + 180, .12), .09, DUNKEL if i % 2 else RINDE2)
stange(n, (-.75, .6, 0), (-.75, .6, 1.5), .05, HOLZ2); stange(n, (1.35, .6, 0), (1.35, .6, 1.5), .05, HOLZ2); stange(n, (-.85, .6, 1.42), (1.45, .6, 1.42), .045, HOLZ)
n.loft([n.ring((.3, .6, .75), .22, 9), n.ring((.3, .6, .85), .32, 9), n.ring((.3, .6, 1.15), .3, 9)], EISEN, False); stange(n, (.3, .6, 1.15), (.3, .6, 1.42), .02, EISEN, 4)
n.rohr([(-.2, 2.0, .25), (1.5, 1.9, .25)], [.27, .25], 8, bunt(RINDE)); n.rohr([(2.1, .1, .23), (2.3, 1.4, .23)], [.25, .25], 8, bunt(RINDE2))        # Sitz-Stämme
stange(n, (-2.4, 2.6, 0), (-2.4, 2.6, .6), .46, bunt(RINDE), 10); n.loft([n.ring((-2.4, 2.6, .6), .46, 10), n.ring((-2.4, 2.6, .61), .42, 10)], HELLH)       # Hackklotz
stange(n, (-2.35, 2.6, .55), (-1.95, 2.4, 1.35), .035, HOLZ); brett(n, (-2.36, 2.62, .66), (1, -.5, 0), Y, (.45, -.2, .8), (.1, .06, .3), EISEN)
for i, (x, z) in enumerate(((0, .2), (.42, .2), (.84, .2), (.2, .56), (.62, .56), (.42, .92))): n.rohr([(1.6 + x * .9, -4.6, z), (1.6 + x * .9, -3.0, z)], [.2, .2], 7, lambda p, c=(RINDE, RINDE2)[i % 2]: c)
for w in (130, 175, 250, 300): farn(n, P(w, 5.6), .9)
kiste(n, (.3, 1.95, .53), (.4, .28, .03), HELLH); fertig(n, "Lager")
n = neu(61); kiste(n, (0, 0, .02), (.5, .36, .02), CREME); [kiste(n, (0, .1 - i * .07, .035), (.36 - .05 * (i % 2), .02, .01), HOLZ2) for i in range(4)]; n.klump((.17, -.12, .04), .05, ROT, .5); fertig(n, "Brief")
n = neu(62)                              # Schäl-Bock mit Stamm (Stamm liegt auf 0.95)
for x in (-1.3, 1.3):
    for sg in (-1, 1): stange(n, (x, sg * .5, 0), (x, -sg * .3, 1.25), .08, HOLZ2)
n.rohr([(-2.1, 0, .95), (2.1, 0, .95)], [.36, .36], 12, bunt(HELLH, .95, 1.1)); fertig(n, "SchaelBock")
n = neu(63)                              # Rindenstreifen 1/6 des Umfangs, Achse X, um 0
for i in range(8):
    x0, x1 = -2.0 + i * .5, -1.5 + i * .5
    for j in range(2):
        a0, a1 = (j / 2 - .5) * TAU / 6 * .97, ((j + 1) / 2 - .5) * TAU / 6 * .97
        c = hell(RINDE if (i + j) % 2 else RINDE2, random.uniform(.92, 1.1))
        p = [Vector((x, math.sin(a) * r, math.cos(a) * r)) for r in (.42, .355) for x, a in ((x0, a0), (x1, a0), (x1, a1), (x0, a1))]
        n.viereck(p[3], p[2], p[1], p[0], c); n.viereck(p[4], p[5], p[6], p[7], HELLH)
fertig(n, "Rinde")
n = neu(64)                              # Schäleisen steckt daneben
stange(n, (0, 0, .5), (0, 0, 1.1), .04, HOLZ); brett(n, (0, 0, .3), X, Y, HOCH, (.14, .04, .42), EISEN); fertig(n, "Eisen")
n = neu(65)                              # gerollte Rinde (Locke)
pts = [(0, math.cos(i * .8) * (.3 - i * .025), .3 + math.sin(i * .8) * (.3 - i * .025)) for i in range(10)]
for a, b_ in zip(pts, pts[1:]): n.viereck((-.35, a[1], a[2]), (.35, a[1], a[2]), (.35, b_[1], b_[2]), (-.35, b_[1], b_[2]), RINDE); n.viereck((-.35, b_[1] * .95, b_[2]), (.35, b_[1] * .95, b_[2]), (.35, a[1] * .95, a[2]), (-.35, a[1] * .95, a[2]), HELLH)
fertig(n, "Locke")

# ================================================================ 8 Echo-Schlucht: zwei Felsen mit Mund
def echofels(name, seed, sg):
    global n
    n = neu(seed)
    for k in range(5):
        z = .7 + k * 1.15
        for w in range(5):
            y = -4.0 + w * 2.0; tief = 1.0 - .35 * math.cos(y * .8)
            if k == 1 and w == 2: continue
            fels(n, (sg * (4.4 + tief * .5 + .12 * k), y, z), 1.42, platt=.9, moos=k == 4)
            if k < 4: fels(n, (sg * (5.9 + .1 * k), y + .8, z), 1.3, platt=.95, moos=False)
    for y in (-4.6, 4.6): fels(n, (sg * 4.6, y, .4), 1.1); farn(n, (sg * 3.6, y * 1.05, 0), .9)
    n.kugel((sg * 4.0, 0, 2.0), .75, 10, 4, DUNKEL, 0, 1, .7)                                  # Mundhöhle
    n.rohr([(sg * 3.3, -.95, 2.25), (sg * 3.1, -.45, 2.55), (sg * 3.05, 0, 2.62), (sg * 3.1, .45, 2.55), (sg * 3.3, .95, 2.25)], [.22, .3, .32, .3, .22], 7, bunt(STEIN))
    n.rohr([(sg * 3.3, -.3, 3.3), (sg * 2.85, 0, 3.1), (sg * 3.2, .3, 3.0)], [.2, .38, .2], 6, bunt(STEIN2))
    for y in (-.75, .75): n.kugel((sg * 3.3, y, 3.7), .3, 8, 4, hell(STEIN2, .55), 0, 1, 1.0); n.rohr([(sg * 3.2, y - .4, 4.0), (sg * 3.05, y, 4.12), (sg * 3.2, y + .4, 4.0)], [.14, .2, .14], 6, MOOS2)
    fertig(n, name)
echofels("EchoL", 70, -1); echofels("EchoR", 71, 1)
n = neu(72); n.rohr([(0, -.95, .1), (-.15, -.45, -.12), (-.2, 0, -.18), (-.15, .45, -.12), (0, .95, .1)], [.2, .32, .36, .32, .2], 7, bunt(STEIN)); fertig(n, "EchoKiefer")   # Unterlippe, zeigt nach -X
n = neu(73)                              # Rufstein mit Trichter aus Rinde
fels(n, (0, 0, .15), .8, platt=.45); stange(n, (0, 0, .3), (0, 0, 1.25), .08, HOLZ2)
n.rohr([(0, -.35, 1.3), (0, .1, 1.36), (0, .55, 1.45)], [.08, .16, .34], 9, bunt(RINDE), False); n.rohr([P(i * 40, .34) .x * X + Vector((0, .55, 1.45 + P(i * 40, .34).y)) for i in range(10)], [.03] * 10, 4, GOLD, False)
fertig(n, "Rufstein")

# ================================================================ 9 Goldener Baum
n = neu(80)
G2 = lin('b5791f'); stamm(n, .95, 6.2, 80, lin('d89b32'), G2, 6)
for w, h, l, hh in ((40, 3.8, 2.6, 1.5), (160, 4.3, 2.4, 1.4), (270, 3.5, 2.7, 1.6)): n.rohr([P(w, .6, h), P(w, 1.6, h + .5), P(w, l, h + hh)], [.34, .24, .1], 7, bunt(G2))
krone(n, (0, 0, 6.8), 3.0, 18, lin('ffd34d'), lin('d99a22'))
for w, h in ((40, 5.4), (160, 5.8), (270, 5.2)): krone(n, P(w, 2.7, h), 1.25, 6, lin('ffd34d'), lin('d99a22'))
for i in range(26): n.klump(P(i * 137.5, 2.9 * ((i % 13) / 13) ** .5 + .3, 6.9 + 1.1 * math.cos(i)), .1, glut(lin('fff0a8')), 1)
for i in range(30): n.klump(P(i * 137.5, 1.6 + 3.2 * (i / 30), .03), .13, lambda *_: hell(GOLD, random.uniform(.8, 1.25)), .3)
fertig(n, "GoldBaum")
n = neu(81); stange(n, (0, 0, 0), (0, 0, -.5), .015, SEIL, 4); n.loft([n.ring((0, 0, -.5), .06, 8), n.ring((0, 0, -.62), .14, 8), n.ring((0, 0, -.8), .17, 8), n.ring((0, 0, -.88), .25, 8)], bunt(lin('ffcf4a')), False); n.kugel((0, 0, -.9), .07, 6, 3, G2); fertig(n, "Glocke")

# ================================================================ 10 Regenbogen
n = neu(90)
RB = [lin(c) for c in ('e8483f', 'f08a34', 'f5d140', '58b84a', '4a8fe0', '7d57c8')]
R = 26.0
for b_ in range(6):
    r0, r1 = R - b_ * .42, R - (b_ + 1) * .42
    for i in range(36):
        a0, a1 = math.pi * i / 36, math.pi * (i + 1) / 36
        f = lambda a, r, y: Vector((R - .0 - math.cos(a) * r - R + R - 1.26, y, math.sin(a) * r))
        for y in (-.35, .35): n.viereck(f(a0, r0, y), f(a1, r0, y), f(a1, r1, y), f(a0, r1, y), RB[b_])
fertig(n, "Regenbogen")
n = neu(91)                              # Topf voll Farbe
n.loft([n.ring((0, 0, .02), .4, 12), n.ring((0, 0, .25), .66, 12), n.ring((0, 0, .6), .7, 12), n.ring((0, 0, .82), .52, 12), n.ring((0, 0, .95), .62, 12)], bunt(lin('4a4f5a')), False)
for i in range(12): w0, w1 = i * 30, i * 30 + 30; n.tri((0, 0, .9), P(w1, .56, .88), P(w0, .56, .88), glut(RB[i // 2]))
for sg in (-1, 1): n.rohr([(sg * .62, 0, .7), (sg * .9, 0, .6), (sg * .7, 0, .42)], [.05] * 3, 5, EISEN)
for i in range(6): n.rohr([P(i * 60, .58, .93), P(i * 60, .72, .7), P(i * 60, .74, .45 - .06 * (i % 3))], [.07, .07, .09], 5, RB[i])
fertig(n, "FarbTopf")

# ================================================================ 11 Seerosen
n = neu(100)
for i in range(30): fels(n, P(i * 12, 6.55 + .25 * math.sin(i * 2), .06), random.uniform(.38, .62), platt=.7)
for i in range(16): w = i * 22.5 + 11; [n.blatt(P(w + j * 2, 6.2 + .2 * j, 0), (random.uniform(-.2, .2), random.uniform(-.2, .2), 1), random.uniform(1.0, 1.7), .13, bunt(MOOS2)(), .2, .3, 2) for j in range(4)] if 25 < w < 335 else None
fertig(n, "TeichRand")
n = neu(101); [n.tri((0, 0, 0), P(i * 15 + 15, 6.5), P(i * 15, 6.5), lin('4aa6b8')) for i in range(24)]; fertig(n, "TeichWasser")
n = neu(102)                             # Riesen-Blatt r 1.15 mit Kerbe und Rand, Oberseite 0
K = 18
for i in range(K):
    if i == 0: continue
    a, b_ = i * 360 / K, (i + 1) * 360 / K
    n.tri((0, 0, 0), P(b_, .8, .02), P(a, .8, .02), hell(LAUB, 1.05 + .12 * (i % 2))); n.viereck(P(a, .8, .02), P(b_, .8, .02), P(b_, 1.12, 0), P(a, 1.12, 0), hell(LAUB, .92 + .12 * (i % 2)))
    n.viereck(P(a, 1.12, 0), P(b_, 1.12, 0), P(b_, 1.22, .14), P(a, 1.22, .14), hell(lin('b4567a'), 1.05)); n.viereck(P(b_, 1.22, .14), P(b_, 1.05, -.14), P(a, 1.05, -.14), P(a, 1.22, .14), hell(LAUB2, .9))
fertig(n, "Seerose")
n = neu(103)                             # Blütenblatt der großen Blüte, Angel bei 0, liegt nach +Y
n.loft([[(-.12, 0, 0), (.12, 0, 0), (.12, 0, .05), (-.12, 0, .05)], [(-.42, .55, .1), (.42, .55, .1), (.38, .55, .16), (-.38, .55, .16)], [(-.3, 1.0, .06), (.3, 1.0, .06), (.27, 1.0, .11), (-.27, 1.0, .11)], [(-.02, 1.35, .16), (.02, 1.35, .16), (.02, 1.35, .18), (-.02, 1.35, .18)]], lambda p: hell(lin('f59ac4'), 1.15 - .25 * p.y)); fertig(n, "Bluete")
n = neu(104); n.kugel((0, 0, .1), .42, 10, 4, glut(lin('ffe27a')), .4, 1, .8); [stange(n, P(i * 40, .3, .3), P(i * 40, .42, .62), .03, GOLD, 4, .06) for i in range(9)]; fertig(n, "BlueteHerz")

# ================================================================ 12 Ameisen
n = neu(110)
n.loft([n.ring((0, 0, -.1), lambda i: 2.2 + .2 * math.sin(i * 2), 14), n.ring((0, 0, .6), lambda i: 1.7 + .15 * math.sin(i * 1.6), 14), n.ring((0, 0, 1.4), 1.05, 14), n.ring((0, 0, 2.0), .5, 14), n.ring((0, 0, 2.15), .34, 14)], bunt(ERDE2), False)
n.loft([n.ring((0, 0, 2.15), .34, 14), n.ring((0, 0, 1.9), .2, 14)], DUNKEL)
for i in range(60): w = i * 137.5; h = (i / 60) * 1.8; r = 2.1 - h * .82; q = P(w, r, h); stange(n, q, q + Vector((random.uniform(-.3, .3), random.uniform(-.3, .3), random.uniform(0, .25))), .02, HOLZ2 if i % 3 else LAUB2, 4)
n.kugel(P(0, 1.78, .3), .3, 9, 4, DUNKEL, 0, 1, 1.0); n.rohr([P(-10, 1.98, 0), P(-9, 1.92, .4), P(0, 1.9, .66), P(9, 1.92, .4), P(10, 1.98, 0)], [.06] * 5, 5, HELLH)
for w, h, r, c in ((60, 1.0, 1.35, ROT), (200, 1.4, 1.05, BLAU), (310, .8, 1.55, GOLD)): q = P(w, r, h); stange(n, q, q + HOCH * .7, .02, HOLZ, 4); n.tri(q + HOCH * .7, q + HOCH * .45, q + HOCH * .58 + X * .35, c)
brett(n, P(24, 2.6, .55), X, Y, HOCH, (.7, .06, .32), HELLH); stange(n, P(24, 2.65), P(24, 2.65, .5), .04, HOLZ2)
fertig(n, "AmeisenBau")
def ameise(name, last, sc=1.0, krone_=False):
    global n
    n = neu(111); C = lin('7a2f20')
    for y, r in ((.17, .075), (.04, .06), (-.13, .105)): n.kugel((0, y * sc, .1 * sc), r * sc, 7, 3, hell(C, 1 + y))
    for sg in (-1, 1):
        for y in (.09, .03, -.04): n.rohr([(0, y * sc, .1 * sc), (sg * .11 * sc, y * sc * 1.4, .13 * sc), (sg * .17 * sc, y * sc * 1.9, 0)], [.012 * sc] * 3, 3, DUNKEL, False)
        n.rohr([(sg * .03 * sc, .22 * sc, .14 * sc), (sg * .07 * sc, .33 * sc, .2 * sc)], [.01 * sc] * 2, 3, DUNKEL, False)
    if last: n.blatt((0, -.1, .2), (0, .5, .9), .34, .2, LAUB, .1, 0, 1); n.blatt((0, -.1, .2), (0, -.4, .9), .24, .16, MOOS, .1, 0, 1)
    if krone_: [stange(n, Vector((0, .17 * sc, .17 * sc)) + P(i * 72, .05 * sc), Vector((0, .17 * sc, .26 * sc)) + P(i * 72, .07 * sc), .02 * sc, GOLD, 4, .003) for i in range(5)]
    fertig(n, name)
ameise("AmeiseBlatt", True); ameise("AmeisenKoenigin", False, 2.6, True)

# ================================================================ 14 Wanderer (Figur vorne +Y, Beine und Arme extra)
HAUT = lin('e8b48a'); JACKE = lin('d9653b'); HOSE = lin('4a5a78')
n = neu(120)
n.loft([n.ring((0, 0, .62), lambda i: .24 + .05 * abs(math.cos(i / 10 * TAU)), 10), n.ring((0, 0, .95), .3, 10), n.ring((0, 0, 1.25), .27, 10), n.ring((0, 0, 1.33), .15, 10)], bunt(JACKE, .94, 1.06))
n.kugel((0, .02, 1.58), .27, 12, 6, HAUT); n.kugel((0, .28, 1.55), .06, 7, 3, hell(HAUT, .85))
for sg in (-1, 1): n.kugel((sg * .1, .25, 1.63), .035, 6, 3, DUNKEL)
for i in range(9): a = -100 + i * 25; n.klump(Vector((0, .1, 1.44)) + P(a * .8, .2, -.04), .1, lin('9a5a34'), .9)
n.loft([n.ring((0, 0, 1.72), .42, 12), n.ring((0, 0, 1.76), .4, 12), n.ring((0, 0, 1.78), .25, 12), n.ring((0, 0, 2.0), .2, 12)], bunt(lin('c9a45c'), .94, 1.06)); n.rohr([P(i * 30, .245, 1.81) for i in range(13)], [.03] * 13, 4, ROT, False)
kiste(n, (0, -.38, 1.05), (.5, .3, .62), lin('5b8a4a')); n.rohr([(-.36, -.38, 1.46), (.36, -.38, 1.46)], [.13, .13], 8, lin('c98a4b')); kiste(n, (0, -.55, .95), (.34, .1, .28), lin('6fa35a'))
stange(n, (.2, -.5, 1.1), (.32, -.55, 1.6), .03, EISEN, 5); fertig(n, "Wanderer")
n = neu(121); stange(n, (0, 0, 0), (0, 0, -.42), .11, HOSE, 7, .09); brett(n, (0, .05, -.56), X, Y, HOCH, (.17, .32, .16), HOLZ2); stange(n, (0, 0, -.42), (0, 0, -.5), .1, CREME, 7); fertig(n, "WandererBein")
n = neu(122); stange(n, (0, 0, 0), (0, .03, -.42), .085, JACKE, 7, .07); n.kugel((0, .04, -.5), .085, 7, 4, HAUT); fertig(n, "WandererArm")
n = neu(123)                             # Platz: Baumstamm, verdrehte Karte, Wegweiser, der in alle Richtungen zeigt
n.rohr([(-1.5, -.1, .27), (1.5, .1, .27)], [.32, .3], 10, bunt(RINDE)); 
for sg in (-1, 1): n.loft([n.ring((sg * 1.5, sg * .1, .27), .3, 10, 0, X), n.ring((sg * 1.52, sg * .1, .27), .2, 10, 0, X)], HELLH)
stange(n, (2.6, -.6, 0), (2.65, -.6, 2.9), .11, HOLZ2)
for z, d, c in ((2.6, (1, .3, .05), HELLH), (2.2, (-1, .5, -.1), HOLZ), (1.8, (.4, 1, .15), HELLH), (1.4, (-.5, -1, -.05), HOLZ)): brett(n, Vector((2.63, -.6, z)) + Vector(d) * .45, d, Vector(d).cross(HOCH), HOCH, (1.1, .07, .28), c)
brett(n, (-1.3, 1.1, .03), (1, .3, 0), (-.3, 1, 0), HOCH, (.8, .6, .02), CREME); brett(n, (-1.3, 1.1, .045), (1, .5, 0), (-.5, 1, 0), HOCH, (.6, .04, .01), ROT); brett(n, (-1.25, 1.15, .05), (.2, 1, 0), (1, -.2, 0), HOCH, (.4, .04, .01), BLAU)
for w in (60, 130, 200, 250, 300): farn(n, P(w, 3.6), .8); fels(n, P(w + 20, 4.2, .1), .45)
fertig(n, "WandererPlatz")

# ================================================================ 15 Stamm als Brücke
n = neu(130)
def plateau(x0, x1, seed):
    random.seed(seed)
    xs = x0 + 1.0
    while xs < x1 - .4:
        for y in (-3.3, -1.7, 0, 1.7, 3.3):
            for z in (.6, 1.8): fels(n, (xs, y + random.uniform(-.15, .15), z), 1.32, platt=.9, moos=False)
        xs += 1.35
    m = (x0 + x1) / 2
    n.loft([[Vector((x, y, z)) for x, y in ((x0, -3.9), (x1, -3.9), (x1 + .1, 0), (x1, 3.9), (x0, 3.9), (x0 - .1, 0))] for z in (2.4, 3.0)], lambda p: hell(MOOS if p.z > 2.9 else ERDE, random.uniform(.9, 1.1)))
plateau(-6.6, -2.3, 1); plateau(2.3, 6.6, 2)
for i in range(10): brett(n, (-4.4, 6.9 - i * .33, .15 + i * .3), X, Y, HOCH, (1.7, .42, .3), hell(HOLZ, random.uniform(.85, 1.12)))            # Treppe vorne links
for sg in (-1, 1): stange(n, (-4.4 + sg * .92, 7.0, .1), (-4.4 + sg * .92, 3.8, 3.0), .1, HOLZ2)
for i in range(14): fels(n, (random.uniform(-1.6, 1.6), -5 + i * .75, .05), random.uniform(.2, .4), platt=.6)
for q in ((-5.9, -3, 3), (-3, -3.2, 3), (5.8, -3, 3), (3.1, 3.2, 3), (6, 2.9, 3)): farn(n, q, .8)
kiste(n, (5.2, 0, 3.3), (1.5, .5, .12), HELLH); [stange(n, (5.2 + sg * .6, 0, 3), (5.2 + sg * .6, 0, 3.28), .09, HOLZ2) for sg in (-1, 1)]     # Bank
stange(n, (3.2, -2.4, 3), (3.2, -2.4, 5.4), .07, HOLZ2); n.tri((3.2, -2.4, 5.35), (3.2, -2.4, 4.6), (4.3, -2.4, 5.0), ROT)
fertig(n, "Schlucht")
n = neu(131); [n.viereck((-1.9, -5.5 + i, .1), (1.9, -5.5 + i, .1), (1.9, -4.5 + i, .1), (-1.9, -4.5 + i, .1), lin('4aa6b8')) for i in range(11)]; fertig(n, "SchluchtBach")
n = neu(132)                             # trockener Stamm, steht (Fuß bei 0), 7.4 hoch
n.rohr([(0, 0, -.1), (.05, 0, .5), (-.05, .05, 3.5), (0, 0, 7.2)], [.72, .56, .5, .42], 12, bunt(lin('8d7a66'))); n.loft([n.ring((0, 0, 7.2), .42, 12), n.ring((0, 0, 7.5), .1, 12)], HELLH)
for h, w, l in ((3.0, 60, .9), (4.6, 200, 1.1), (5.8, 320, .8), (6.3, 120, .7)): stange(n, P(w, .4, h), P(w, .4 + l, h + .6), .13, lin('7a6856'), 6, .05)
for i in range(6): n.klump(P(i * 60, .6, .1), .24, bunt(ERDE), .7)
fertig(n, "Kippstamm")

# ================================================================ 17 Papagei: krummer Baum mit Nest und Schild
n = neu(140)
n.rohr([(0, 0, -.1), (.1, 0, 1.0), (-.25, 0, 2.2), (.15, 0, 3.4), (.1, 0, 4.4)], [.62, .42, .36, .3, .22], 9, bunt(RINDE))
n.rohr([(-.15, 0, 2.4), (-1.1, .1, 2.75), (-2.3, .1, 2.7)], [.22, .16, .1], 7, bunt(RINDE2)); n.rohr([(.1, 0, 3.4), (1.2, .1, 3.8), (2.2, 0, 3.7)], [.2, .14, .08], 7, bunt(RINDE2))
for i in range(26): w = i * 137.5; q = Vector((.1, 0, 4.4)) + P(w, .5, .05 * (i % 4)); q2 = Vector((.1, 0, 4.45)) + P(w + 50, .62, .08 * (i % 4)); stange(n, q, q2, .04, HOLZ2 if i % 2 else HOLZ, 4)
for i in range(5): n.rohr([(.0, .1 * i, 4.3), (1.2 * math.cos(i * 1.3), 1.2 * math.sin(i * 1.3), 5.4)], [.1, .04], 5, RINDE2)
krone(n, (.1, 0, 5.9), 1.9, 13)
for x in (-1.9, 1.9): stange(n, (x, .1, 2.7 if x < 0 else 3.75), (x, .1, 1.95 if x < 0 else 2.8), .02, SEIL, 4); brett(n, (-1.9, .1, 1.72), X, Y, HOCH, (1.15, .07, .46), HELLH)
for i in range(6): w = i * 137.5; q = P(w, 1.4 + .3 * (i % 3), .02); n.blatt(q, (math.cos(i), math.sin(i), .15), .5, .12, (ROT, BLAU, GOLD)[i % 3], .15)
for w in range(20, 360, 45): farn(n, P(w, 3.0 + (w % 3) * .4), .8)
fertig(n, "PapageiBaum")

# ================================================================ 18 Unbekannter: riesiges Lager, Stiefel, Hut, Augen im Gebüsch
n = neu(150)
def stiefel(m, dr):
    q = lambda p: Vector(m) + Matrix.Rotation(dr, 3, 'Z') @ Vector(p)
    n.rohr([q((0, -.35, .35)), q((0, -.35, 1.2)), q((0, -.4, 2.3))], [.62, .55, .68], 10, bunt(lin('8a4f30')), False); n.loft([n.ring(q((0, -.4, 2.3)), .68, 10), n.ring(q((0, -.4, 2.1)), .5, 10)], DUNKEL)
    n.rohr([q((0, -.9, .42)), q((0, .2, .5)), q((0, 1.0, .42)), q((0, 1.45, .36))], [.5, .6, .56, .3], 10, bunt(lin('9c5c38'))); brett(n, q((0, .2, .08)), q((1, 0, 0)) - Vector(m), q((0, 1, 0)) - Vector(m), HOCH, (1.2, 2.7, .2), DUNKEL)
    for i in range(4): brett(n, q((0, .1 + i * .0 + .0, .95 + i * .32)), q((1, 0, 0)) - Vector(m), Y, HOCH, (.6, .12, .06), CREME) if i else None
stiefel((-2.6, .8, 0), .35); stiefel((-.7, 1.6, 0), -.25)
n.loft([n.ring((2.9, .6, .05), 1.9, 16), n.ring((2.9, .6, .2), 1.8, 16), n.ring((2.9, .6, .22), 1.05, 16), n.ring((2.8, .6, 1.3), .85, 16), n.ring((2.8, .6, 1.5), .4, 16)], bunt(lin('6b7f4a'), .94, 1.06)); n.rohr([Vector((2.88, .6, .34)) + P(i * 24, 1.02) for i in range(16)], [.09] * 16, 5, ROT, False)      # Hut
n.blatt((3.7, .4, .4), (.5, -.2, 1), 1.6, .45, lin('5fb4d8'), .2, .6, 2)
for i in range(30): w = i * 137.5; q = Vector((0, -2.6, .05)) + Vector((math.cos(i * 2.4) * 2.8 * ((i / 30) ** .5), math.sin(i * 2.4) * 1.5 * ((i / 30) ** .5), 0)); n.klump(q, .55, bunt((LAUB, LAUB2, MOOS)[i % 3]), .35)   # Blätterbett
for x in (-4, -2.6, -1.2, 1.2, 2.6, 4): 
    n.klump((x, -5.0, .7), 1.05, lambda nn, p: hell(LAUB if nn.z > .1 else LAUB2, random.uniform(.9, 1.1)), .9)
    n.klump((x + .6, -5.5, 1.5), .9, lambda nn, p: hell(LAUB if nn.z > .1 else LAUB2, random.uniform(.9, 1.1)), .85)
fertig(n, "RiesenLager")
n = neu(151); [n.klump((x, y, z), r, lambda nn, p: hell(LAUB if nn.z > .1 else LAUB2, random.uniform(.88, 1.12)), .85) for x, y, z, r in ((0, -.55, -.1, 1.05), (.5, -.6, -1.0, 1.0), (-.55, -.6, -1.1, 1.0), (0, -.6, -2.1, 1.15), (.1, -.6, .7, .7), (-1.1, -.5, -.9, .45), (1.15, -.5, -.8, .45))]; n.blatt((0, -.5, 1.1), (.3, 0, 1), .8, .3, MOOS); n.blatt((0, -.5, 1.1), (-.5, 0, 1), .7, .26, LAUB)  # er ist selbst ein Busch
[ (n.kugel((sg * .42, 0, 0), .36, 11, 6, CREME), n.kugel((sg * .42, .24, 0), .2, 9, 4, lin('d89b32')), n.kugel((sg * .42, .36, 0), .1, 8, 3, DUNKEL)) for sg in (-1, 1)]; fertig(n, "RiesenAugen")
n = neu(152)                             # Fußabdruck 1.1 m: Ballen, Ferse, vier Zehen (flach, vorne +Y)
D_ = lin('3a2a1e')
def platt_(m, rx, ry, k=9):
    for i in range(k):
        p, q = [(m[0] + math.cos(j / k * TAU) * rx, m[1] + math.sin(j / k * TAU) * ry, .012) for j in (i, i + 1)]
        n.tri((m[0], m[1], .02), p, q, D_)
platt_((0, .1), .29, .3); platt_((0, -.35), .2, .24)
for i in range(4): platt_((-.27 + i * .18, .5 + .05 * math.sin(i)), .085, .11, 7)
fertig(n, "Abdruck")

# ================================================================ 19 Tierlichtung: kleines Tapir-Kitz (gestreift), Büsche
KFELL = lin('7a4f3a'); KBAUCH = lin('b98a62'); KSTREIF = lin('f6e4bd'); KNASE = lin('e08d7f')
def kitz(name, liegt):  # Runde 210: Streifen liegen im Fell, großer Kopf, Rüssel, runde Ohren, Kulleraugen. Beine einzeln, sie laufen mit
    global n
    n = neu(160); z = .22 if liegt else .42
    pf = [(-.47, .05, .04), (-.44, .05, .13), (-.36, .05, .21), (-.25, .06, .26), (-.13, .07, .285), (0, .07, .285), (.12, .07, .275), (.23, .07, .245), (.33, .09, .19)]
    def fell(p):
        w = math.degrees(math.atan2(p.z - z - .06, abs(p.x))); r = round(p.y / .12)
        if (0 < w < 22 and r % 4 != 0) or (45 < w < 67 and r % 4 != 2): return KSTREIF
        return KBAUCH if w < -25 else hell(KFELL, random.uniform(.94, 1.06))
    n.loft([n.ring((0, y, z + h), r, 16, 0, Y) for y, h, r in pf], fell)
    kz = z + (.16 if liegt else .27)
    n.kugel((0, .47, kz), .25, 12, 6, lambda p: KBAUCH if p.z < kz - .09 else hell(KFELL, random.uniform(1.0, 1.1)), platt=.94)
    n.rohr([(0, .62, kz - .03), (0, .75, kz - .07), (0, .84, kz - .15)], [.15, .115, .085], 9, lambda p: hell(KFELL, 1.22) if p.z > kz - .1 else KBAUCH); n.klump((0, .855, kz - .16), .075, KNASE, .8, .03)
    n.klump((0, -.48, z + .1), .06, KSTREIF)
    for sg in (-1, 1):
        n.rohr([(sg * .12, .41, kz + .17), (sg * .165, .4, kz + .24), (sg * .185, .39, kz + .3)], [.075, .095, .055], 8, lambda p: KSTREIF if p.z > kz + .28 else KFELL); n.klump((sg * .17, .465, kz + .235), .05, KNASE, 1.1, .05)
        if liegt: n.rohr([(sg * .11, .675, kz + .05), (sg * .15, .66, kz + .02), (sg * .19, .615, kz + .05)], [.016] * 3, 4, DUNKEL)   # schläft
        else: n.kugel((sg * .135, .625, kz + .05), .06, 8, 5, DUNKEL); n.klump((sg * .15, .675, kz + .08), .019, glut((1, 1, 1)), 1, .02)
        if liegt:
            for y in (-.24, .24): n.rohr([(sg * .17, y, .09), (sg * .19, y + .17, .07)], [.085, .07], 7, hell(KFELL, .8)); n.klump((sg * .19, y + .2, .07), .06, DUNKEL, .9, .04)
    fertig(n, name)
kitz("Kitz", False); kitz("KitzLiegt", True)
n = neu(161); n.rohr([(0, 0, .04), (0, 0, -.2), (0, .01, -.31)], [.095, .075, .08], 7, hell(KFELL, .82)); n.rohr([(0, .015, -.31), (0, .02, -.385)], [.083, .09], 7, DUNKEL, True, True); fertig(n, "KitzBein")
n = neu(162)
for w in range(35, 330, 22):
    r = 5.7 + .4 * math.sin(w)
    for q, rr, h in ((0, .78, .5), (-7, .52, .36), (7, .5, .34)): n.klump(P(w + q, r + (.2 if q else 0), h), rr, lambda nn, p: hell(LAUB if nn.z > .1 else LAUB2, random.uniform(.86, 1.14)), .85, .2)
    for j in range(5): a = j * 72 + w; n.blatt(P(w, r, .95), (math.cos(math.radians(a)), math.sin(math.radians(a)), .9), random.uniform(.5, .75), .2, hell(LAUB, random.uniform(.95, 1.25)), .25, 1.0, 1)
    for j in range(3): n.klump(P(w + 4 * j - 4, r - .62, .6 + .2 * j), .09, (ROSA, CREME, GOLD)[j], 1)
n.rohr([(-1.6, 1.2, .2), (.4, 1.6, .22)], [.24, .22], 9, bunt(RINDE)); fels(n, (2.0, -1.0, .15), .7); 
for i in range(20): n.klump(P(i * 137.5, 4.3 * (i / 20) ** .5, .02), .1, bunt((GOLD, CREME, ROSA)[i % 3]), .6)
fertig(n, "TierPlatz")

# ================================================================ 20 Stamm-Kegelbahn am Hang
n = neu(170)
# Rampe: hinten 3.0 hoch (y -6.5 bis -3.6 eben), fällt bis y 1.0 auf 0; Breite 5
prof = [(-6.9, 0), (-6.7, 3.0), (-3.8, 3.0), (-2.6, 2.3), (-1.2, 1.35), (.4, .4), (1.6, .02)]
for a, b_ in zip(prof, prof[1:]):
    for i in range(6):
        x0, x1 = -2.6 + i * .867, -2.6 + (i + 1) * .867
        n.viereck((x0, a[0], a[1]), (x1, a[0], a[1]), (x1, b_[0], b_[1]), (x0, b_[0], b_[1]), hell((MOOS, MOOS2, ERDE2)[(i + int(a[0])) % 3] if 0 < i < 5 else MOOS2, random.uniform(.92, 1.08)))
for sg in (-1, 1):
    for a, b_ in zip(prof[1:], prof[2:]): n.viereck((sg * 2.6, a[0], a[1]), (sg * 2.6, b_[0], b_[1]), (sg * 3.1, b_[0], 0), (sg * 3.1, a[0], 0), hell(ERDE, 1 + .1 * sg))
    for y, z in ((-6.2, 1.0), (-4.8, 1.2), (-3.4, .8), (-1.8, .4), (-.2, .1)): fels(n, (sg * 3.2, y, z), .75)
    for y, z in ((-6.4, 3), (-3.9, 3)): stange(n, (sg * 1.9, y, z), (sg * 1.9, y, z + 1.7), .12, HOLZ2)
    stange(n, (sg * 2.5, 1.6, .25), (sg * 2.7, 6.4, .25), .22, bunt(RINDE), 8)
for i in range(9): brett(n, (4.05, .4 - i * .5, .16 + i * .33), X, Y, HOCH, (1.3, .55, .3), hell(HOLZ, random.uniform(.85, 1.1)))                 # Treppe rechts
brett(n, (3.4, -4.6, 3.02), X, Y, HOCH, (2.0, 1.4, .12), HOLZ); stange(n, (4.2, -4.6, 0), (4.2, -4.6, 3.0), .12, HOLZ2)
fertig(n, "Hang")
n = neu(171); n.rohr([(-1.7, 0, 0), (1.7, 0, 0)], [.42, .42], 11, bunt(RINDE)); 
for sg in (-1, 1): n.loft([n.ring((sg * 1.7, 0, 0), .42, 11, 0, X * sg), n.ring((sg * 1.72, 0, 0), .2, 11, 0, X * sg)], lambda p: HELLH)
n.klump((.8, .4, 0), .12, RINDE2); fertig(n, "RollStamm")
n = neu(172); n.loft([n.ring((0, 0, 0), .2, 9), n.ring((0, 0, .35), .27, 9), n.ring((0, 0, .75), .12, 9), n.ring((0, 0, .9), .17, 9), n.ring((0, 0, 1.08), .1, 9)], lambda p: ROT if .6 < p.z < .8 else CREME); fertig(n, "Kegel")
n = neu(173); n.loft([[(-1.5, -.2, 0), (1.5, -.2, 0), (1.5, .25, 0), (-1.5, .25, 0)], [(-1.5, -.2, .4), (1.5, -.2, .4), (1.5, -.12, .4), (-1.5, -.12, .4)]], hell(HELLH, 1)); n.rohr([(1.3, 0, .3), (1.9, 0, .8)], [.05, .05], 5, ROT); fertig(n, "Keil")

# ================================================================ Harz am Stumpf
n = neu(180); AMB = glut(lin('ff9d2e')); n.kugel((0, 0, .0), .2, 9, 4, AMB, .35, 1, .8); n.rohr([(.12, .1, .06), (.3, .16, -.02), (.34, .18, -.3)], [.08, .07, .09], 6, AMB); n.rohr([(-.1, .12, .06), (-.2, .3, -.02), (-.22, .33, -.18)], [.07, .06, .08], 6, AMB); fertig(n, "Harz")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "ecken.glb"), list(out.values()))
if "--nurmodell" in sys.argv: sys.exit()


# ---------------------------------------------------------------- Kleine Zeichnungen für die Entdecker-Karte
def lage(name, *orte):
    a = []
    for o in orte:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.location = o[:3]; k.rotation_euler = (math.radians(o[4]) if len(o) > 4 else 0, math.radians(o[3]) if len(o) > 3 else 0, 0); a.append(k)
    return a


gesicht = lage("GesichtBaum", (0, 0, 0)) + lage("GAuge", (-.62, 1.75, 3.2), (.62, 1.75, 3.2)) + lage("GBraue", (-.62, 1.85, 3.62), (.62, 1.85, 3.62)) + lage("GMundZu", (0, 1.62, 1.8))
GRUPPE = {
    "schatz": lage("Truhe", (0, 0, 0)) + lage("TruheDeckel", (0, -.4, .7, 0, 70)) + lage("Schaufel", (1.0, .2, 0, 12)),
    "wasserfall": lage("FallFels", (0, 0, 0)) + lage("FallWasser", (0, 0, 0)) + lage("FallBecken", (0, 0, 0)),
    "hohl": lage("Hohl", (0, 0, 0)), "tuer": lage("TuerBaum", (0, 0, 0)) + lage("TuerBlatt", (-.52, 2.95, 0)),
    "gesicht": gesicht, "huegel": lage("Huegel", (0, 0, 0)) + lage("HuegelZu", (-1.2, 3.75, 1.75), (1.2, 3.75, 1.75)),
    "lager": lage("Lager", (0, 0, 0)), "echo": lage("EchoL", (0, 0, 0)) + lage("EchoR", (0, 0, 0)) + lage("Rufstein", (0, 0, 0)),
    "gold": lage("GoldBaum", (0, 0, 0)), "regenbogen": lage("Regenbogen", (0, 0, 0)) + lage("FarbTopf", (0, 0, 0)),
    "seerosen": lage("TeichRand", (0, 0, 0)) + lage("TeichWasser", (0, 0, .05)) + lage("Seerose", (0, 4, .4), (2, 2, .4), (-2, 1, .4), (0, -1, .4)) + lage("BlueteHerz", (0, -1, .5)),
    "ameisen": lage("AmeisenBau", (0, 0, 0)) + lage("AmeisenKoenigin", (0, 2.6, 0)), "wanderer": lage("Wanderer", (0, 0, 0)) + lage("WandererBein", (-.13, 0, .64), (.13, 0, .64)) + lage("WandererArm", (-.33, 0, 1.24, 14), (.33, 0, 1.24, -14)),
    "bruecke": lage("Schlucht", (0, 0, 0)) + lage("Kippstamm", (-3.4, 0, 3.3, 90)), "papagei": lage("PapageiBaum", (0, 0, 0)),
    "unbekannt": lage("RiesenLager", (0, 0, 0)) + lage("RiesenAugen", (0, -4.4, 2.0)), "tiere": lage("Kitz", (0, 0, 0)) + lage("KitzBein", *[(x, y, .42) for x in (-.14, .14) for y in (-.25, .22)]), "kegel": lage("Hang", (0, 0, 0)) + lage("RollStamm", (0, -4.6, 3.45), (0, -5.5, 3.45)) + lage("Kegel", (0, 5, 0), (.7, 5.6, 0), (-.7, 5.6, 0)),
}
BLICKE = {"hohl": (.7, 1.5, .5), "echo": (.1, 1.6, .5), "seerosen": (.3, 1.4, 1.2), "bruecke": (-.3, 1.6, .6), "kegel": (.7, 1.5, .7)}
for z, objs in GRUPPE.items():
    ziel = os.path.join(D, "..", "icons", "eck_%s.png" % z)
    render_icon(ziel, objs, 420, cam_dir=BLICKE.get(z, (.55, 1.6, .45)))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1]); len(sys.argv) > 2 and c.save(sys.argv[2])", ziel] + ([os.path.join(sys.argv[1], "eck_%s.png" % z)] if len(sys.argv) > 1 else []), check=True)
