# megawelt186: die fünf Wurzeln vom Mega-Baum in den Zonen 2, 7, 12, 17, 22, dazu Herzsplitter, Riesenblätter und die Blatt-Laube im Camp
# -> models/megawurzel.glb, icons/sz_202, sz_207, sz_212, sz_217, sz_222, mw_herz.png. Vorne = Blender +Y (Godot -Z).
# Winkel P(w, r): 0 = vorne, dann nach +X. Alpha 0 = leuchtet. Gleiche Zahlen stehen in herz_*.gd.
# Aufruf: python art/megawurzel.py [Ordner für Vorschau-Bilder]
import os, sys, math, random, subprocess
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector, Matrix
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Megawurzel"); M.use_nodes = True
fa = M.node_tree.nodes.new("ShaderNodeVertexColor"); fa.layer_name = "Col"
M.node_tree.links.new(fa.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
out = {}
HOCH = Vector((0, 0, 1))


def neu(seed): random.seed(seed); return Netz()
def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def glut(c, f=1.0): return (*hell(c, f), 0.0)
def fertig(n, name): out[name] = n.obj(name, M)
def bunt(*cs, a=.88, b=1.12): return lambda *_: hell(random.choice(cs), random.uniform(a, b))
def P(w, r, h=0.0): return Vector((math.sin(math.radians(w)) * r, math.cos(math.radians(w)) * r, h))
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)
def klumpen(n, m, r, c, platt=.85, zack=.14): n.klump(m, r, lambda nn, p: hell(c, random.uniform(.92, 1.12) * (1.12 if nn.z > .4 else .82 if nn.z < -.2 else 1)), platt, zack)


RINDE = lin('6b4668'); RINDE_H = lin('8f6485'); RINDE_D = lin('3b2540'); HARZ = lin('ffb53c'); HARZ_H = lin('ffe08a')
MOOS = lin('7fa83c'); MOOS2 = lin('4f8336'); LILA = lin('7c3fb8'); LILA_H = lin('a463e0'); GRUEN = lin('4fa03c'); GRUEN2 = lin('2f7434'); ROSA = lin('f48cb8'); ROSA2 = lin('d6558f')
HOLZ = lin('a8743f'); HOLZ2 = lin('77492a'); BORKE = lin('7b5136'); HELLH = lin('e0b272'); RING = lin('c08a4e'); STEIN = lin('9a978c'); STEIN2 = lin('74726c'); CREME = lin('fbeed0')
DUNKEL = lin('1d1220'); WASSER = lin('4db8e8'); WASSER_H = lin('b9ecff'); SEIL = lin('d3b577'); EISEN = lin('5d636e'); ROT = lin('d8433a'); GOLD = lin('f0b429')


def bahn(pkt, je=5):
    """weiche Kurve durch die Punkte"""
    q = [Vector(p) for p in pkt]; q = [q[0] * 2 - q[1]] + q + [q[-1] * 2 - q[-2]]; r = []
    for i in range(1, len(q) - 2):
        for s in range(je):
            t = s / je; a, b, c, d = q[i - 1:i + 3]
            r.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return r + [q[-2]]


def zahlen(w, m):
    """Dicke an m Stellen"""
    return [w[min(int(i / (m - 1) * (len(w) - 1)), len(w) - 2)] * (1 - (i / (m - 1) * (len(w) - 1) - min(int(i / (m - 1) * (len(w) - 1)), len(w) - 2))) + w[min(int(i / (m - 1) * (len(w) - 1)), len(w) - 2) + 1] * (i / (m - 1) * (len(w) - 1) - min(int(i / (m - 1) * (len(w) - 1)), len(w) - 2)) for i in range(m)]


def wurzel(n, pkt, dicke, je=5, rippen=5, dreh=1.5, adern=.7, moos=.55, deckel=True, spalt=.8):
    """verdrehte Wurzel mit Rippen: in den Furchen leuchtet Harz, oben wächst Moos"""
    pf = bahn(pkt, je); m = len(pf); ra = zahlen(dicke, m); k = rippen * 4; FORM = (1.14, 1.06, spalt, .92)
    x = (pf[1] - pf[0]).orthogonal().normalized(); ringe = []
    an = [random.random() < adern for _ in range(rippen)]
    for i, p in enumerate(pf):
        d = (pf[min(i + 1, m - 1)] - pf[max(i - 1, 0)]).normalized(); x = (x - d * x.dot(d)).normalized(); y = d.cross(x); r = []
        for j in range(k):
            a = j / k * TAU + dreh * i / (m - 1) * TAU / 4; rr = ra[i] * FORM[j % 4] * random.uniform(.95, 1.05); r.append(p + (x * math.cos(a) + y * math.sin(a)) * rr)
        ringe.append(r)
    for i in range(m - 1):
        c = (pf[i] + pf[i + 1]) / 2
        for j in range(k):
            a, b, e, f = ringe[i][j], ringe[i][(j + 1) % k], ringe[i + 1][(j + 1) % k], ringe[i + 1][j]; mi = (a + b + e + f) / 4; nn = (mi - c).normalized(); t = j % 4
            if t == 2 and an[j // 4] and random.random() < .86 and mi.z > .15: col = glut(HARZ, random.uniform(.8, 1.15))
            elif nn.z > .5 and random.random() < moos and t != 2: col = hell(random.choice((MOOS, MOOS, MOOS2)), random.uniform(.9, 1.15))
            else: col = hell((RINDE_H, RINDE, RINDE_D, RINDE)[t], random.uniform(.86, 1.14) * (1.12 if nn.z > .3 else .85 if nn.z < -.4 else 1))
            n.viereck(a, b, e, f, col)
    if deckel:
        for r, um in ((ringe[-1], 0), (ringe[0], 1)):
            mi = sum(r, Vector()) / k
            for j in range(k):
                a, b = r[j], r[(j + 1) % k]; n.tri(mi, b if um else a, a if um else b, hell(RINDE_D, random.uniform(.9, 1.1)))
    return pf


def fuss(n, m, r, zahl=5, lang=2.6, ab=0.0):
    """kleine Wurzeln, die vom Fuß in den Boden laufen"""
    for i in range(zahl):
        w = ab + i * 360 / zahl + random.uniform(-14, 14); l = lang * random.uniform(.75, 1.2); m = Vector(m)
        wurzel(n, [m + P(w, r * .5, r * .75), m + P(w, r * 1.15, r * .42), m + P(w + 8, r + l * .6, .14), m + P(w + 14, r + l, -.25)], [r * .34, r * .27, r * .16, .05], 3, 3, 1, .35, .4, False)


def spross(n, p, h=1.6, seed_f=1.0):
    """junger Trieb mit lila Blättern"""
    p = Vector(p); q = p + Vector((random.uniform(-.25, .25), random.uniform(-.25, .25), h)); n.rohr([p, (p + q) / 2 + Vector((.08, 0, 0)), q], [.09, .07, .04], 5, bunt(RINDE_H))
    for i in range(6): w = random.uniform(0, 360); n.blatt(p.lerp(q, .45 + .1 * i), P(w, 1, .5), .75 * h / 1.6 * random.uniform(.8, 1.2), .4, hell(LILA if i % 2 else LILA_H, random.uniform(.9, 1.15)), .3, .5, 1)


def pilze(n, m, zahl=3, r=.4):
    for i in range(zahl):
        p = Vector(m) + P(random.uniform(0, 360), r * i * .9); h = random.uniform(.25, .6); n.rohr([p, p + HOCH * h], [.07, .06], 6, CREME); n.kugel(p + HOCH * (h - .02), random.uniform(.18, .3), 8, 3, lambda q: glut(HARZ_H, .8) if random.random() < .25 else hell(ROSA2, random.uniform(.9, 1.15)), .45, 1, .8)


def boden(n, r, seed):
    """Moos-Flecken, Steine und Harz-Pfützen am Rand"""
    for i in range(10):
        w = i * 36 + random.uniform(-10, 10)
        if abs((w + 180) % 360 - 180) < 28: continue                  # vorne frei
        klumpen(n, P(w, r * random.uniform(.82, .95), -.02), random.uniform(.3, .75), random.choice((MOOS2, STEIN, MOOS, STEIN2)), .6)
    for i in range(3):
        w = 60 + i * 110; m = P(w, r * .72, .03); ri = n.ring(m, lambda q: .55 + .16 * math.sin(q * 2.1 + i), 9)
        for j in range(9): n.tri(m, ri[j], ri[(j + 1) % 9], glut(HARZ, random.uniform(.75, 1)))


def ranke(n, pkt, dicke, stachel=True):
    pf = bahn(pkt, 6); m = len(pf); n.rohr(pf, zahlen(dicke, m), 7, bunt(GRUEN, GRUEN2, a=.85, b=1.15))
    for i in range(2, m - 2, 2):
        p = pf[i]; d = (pf[i + 1] - pf[i - 1]).normalized(); q = d.orthogonal().normalized(); q.rotate(Matrix.Rotation(random.random() * TAU, 3, d)); r = zahlen(dicke, m)[i]
        if stachel and i % 4 == 0: n.rohr([p + q * r * .7, p + q * (r + .32) + d * .08], [.09, .01], 4, CREME)
        else: n.blatt(p + q * r * .8, q + d * .5, .85, .5, hell(GRUEN, random.uniform(.9, 1.3)), .3, .5, 1)
    return pf


def bluete(n, m, d, r=.55):
    m = Vector(m); d = Vector(d).normalized(); q = d.orthogonal().normalized()
    for i in range(6): a = q.copy(); a.rotate(Matrix.Rotation(i * TAU / 6, 3, d)); n.blatt(m, a + d * .7, r, r * .55, hell(ROSA if i % 2 else ROSA2, 1.05), .3, .3, 1)
    n.klump(m + d * .12, r * .24, glut(HARZ_H), 1, .05)


# ================================================================ Herzkammer: geht am Ende jeder Aufgabe auf
n = neu(700)                             # Knolle, vorne hohl (Öffnung nach +Y, Mitte 1.35 hoch)
ri = []
for i, (z, r) in enumerate(((-.2, 1.5), (.35, 1.25), (.9, 1.2), (1.5, 1.22), (2.1, 1.0), (2.6, .6), (2.95, .15))):
    ri.append([Vector((math.cos(a) * r * (1.08 if j % 4 == 0 else .95 if j % 4 == 2 else 1), (math.sin(a) * r * (1.05 if j % 4 == 0 else .95)) if not (math.sin(a) > .55 and .3 < z < 2.3) else .12, z)) for j, a in enumerate([j / 16 * TAU + i * .05 for j in range(16)])])
n.loft(ri, lambda p: glut(HARZ, random.uniform(.6, .95)) if p.y > -.2 and abs(p.x) < .62 and .5 < p.z < 2.2 and p.y < .5 else hell(random.choice((RINDE, RINDE_H, RINDE)), random.uniform(.85, 1.15)))
for sg in (-1, 1): wurzel(n, [(sg * .75, .95, -.2), (sg * .98, 1.0, .9), (sg * .8, .85, 1.9), (0, .55, 2.75)], [.34, .3, .26, .2], 4, 3, 1, 1.0, .1)
fuss(n, (0, -.2, 0), 1.25, 6, 1.7, 30); spross(n, (.3, -.2, 2.6), 1.1); spross(n, (-.6, -.3, 2.2), .8)
fertig(n, "Kammer")
for k in range(3):                       # drei Borken-Klappen, Ursprung am Rand der Öffnung, geschlossen zeigen sie zur Mitte (+Z)
    n = neu(703 + k); T = 4; g = []
    for i in range(T + 1): t = i / T; b = 1.15 * (1 - t) ** .7 + .06; g.append([Vector((x * b * .62, .1 + .22 * math.sin(t * math.pi * .8) - abs(x) * .12, t * 1.12)) for x in (-1, -.35, .35, 1)])
    for i in range(T):
        for j in range(3): c = glut(HARZ) if j == 1 and i in (1, 2) else hell(RINDE_H if (i + j) % 2 else RINDE, random.uniform(.9, 1.15)); n.viereck(g[i][j + 1], g[i][j], g[i + 1][j], g[i + 1][j + 1], c); v = Vector((0, -.09, 0)); n.viereck(g[i][j] + v, g[i][j + 1] + v, g[i + 1][j + 1] + v, g[i + 1][j] + v, hell(RINDE_D, 1.2))
    fertig(n, "Klappe%d" % k)
for k, (h, r, z) in enumerate(((.46, .2, 5), (.5, .17, 6), (.42, .23, 5), (.52, .19, 7), (.5, .24, 6))):   # Herzsplitter: jeder anders geschliffen
    n = neu(710 + k); dr = random.random(); q = [n.ring((0, 0, -h), .02, z, dr), n.ring((0, 0, -h * .35), r, z, dr), n.ring((.05, 0, h * .3), r * .92, z, dr + .2), n.ring((.02 * k, .03, h), .02, z, dr)]
    for a, b, f in zip(q, q[1:], (.8, 1.0, 1.25)):
        for i in range(z): j = (i + 1) % z; n.viereck(a[i], a[j], b[j], b[i], glut(HARZ if (i + k) % 3 else HARZ_H, f * random.uniform(.85, 1.1)))
    stange(n, (r * .8, 0, -h * .5), (r * 1.5, .05, h * .1), r * .3, glut(HARZ), 5, .01); fertig(n, "Splitter%d" % k)

# ================================================================ Zone 2: der gefesselte Bogen. Spannweite 13 m, 7.4 m hoch, Drehpunkt am Boden (wird gedrückt)
def bogen_h(x): return 6.3 * math.sqrt(max(0, 1 - (x / 6.4) ** 2))
n = neu(720)
wurzel(n, [(-6.6, .3, -.8), (-6.0, .3, 2.6), (-3.8, .25, 5.4), (0, 0, 6.5), (3.8, -.25, 5.2), (6.0, -.3, 2.5), (6.7, -.3, -.8)], [1.55, 1.2, 1.05, .95, 1.0, 1.15, 1.5], 5, 5, 3)
wurzel(n, [(-7.2, -.6, -.6), (-6.6, -.9, 2.2), (-4.4, .9, 5.0), (-.6, 1.0, 7.0), (3.0, -.9, 6.6), (5.6, .9, 3.8), (7.3, .7, -.6)], [.7, .6, .55, .5, .52, .6, .75], 5, 4, 2, 1)
fuss(n, (-6.6, .1, 0), 1.35, 5, 1.5, 200); fuss(n, (6.7, -.1, 0), 1.35, 5, 1.5, 20)
for x in (-3.5, -.4, 2.6): spross(n, (x, .1, bogen_h(x) + .75), 1.9)
for x, z in ((-1.8, 5.2), (1.4, 5.3), (3.2, 4.3)): n.rohr([(x, 0, z), (x + .1, .05, z - 1.0), (x, 0, z - 1.6)], [.12, .08, .02], 5, bunt(RINDE)); n.klump((x, 0, z - 1.7), .14, glut(HARZ_H), 1.4, .05)   # Harztropfen
fertig(n, "W0Bogen")
n = neu(721); boden(n, 8.6, 0); pilze(n, (-5.0, 3.6, 0)); pilze(n, (5.4, -3.8, 0)); wurzel(n, [(0, -4.6, .2), (1.5, -5.6, 1.2), (4.2, -4.4, .7), (6.6, -1.2, .4)], [.7, .6, .5, .4], 5, 4, 1); fertig(n, "W0Boden")
RANKEN = [(-4.3, 3.0), (4.3, 3.0), (-2.0, 3.8), (2.0, 3.8), (-3.4, -3.0), (3.4, -3.0)]   # Fußpunkte, gleiche Zahlen in herz_ranken.gd
for i, (x, y) in enumerate(RANKEN):
    n = neu(722 + i); h = bogen_h(x * .8); s = 1 if y > 0 else -1
    pf = ranke(n, [(x, y, -.4), (x * 1.02, y * 1.02, 1.6), (x * .92, y * .78, h * .7), (x * .82, s * .95, h + .9), (x * .78, -s * 1.0, h + .6), (x * .74, -s * 1.25, h - 1.2), (x * .7, -s * .9, h - 2.2)], [.44, .36, .33, .3, .28, .22, .08])
    bluete(n, pf[9] + Vector((0, s * .3, 0)), (0, s, .4)); bluete(n, pf[17] + Vector((0, s * .2, .2)), (0, s * .5, 1), .45); klumpen(n, (x, y, 0), .7, MOOS2, .5); fertig(n, "W0Ranke%d" % i)

# ================================================================ Zone 7: die durstige Wurzel. Quelle rechts hinten, fünf drehbare Rinnen im Bogen, links trinkt das Maul
n = neu(730)
wurzel(n, [(-9.6, 1.0, -.6), (-9.2, -.6, 1.8), (-8.6, -3.0, 4.6), (-5.2, -7.0, 7.4), (0, -8.8, 8.2), (5.2, -7.6, 6.4), (8.4, -4.4, 3.4), (9.6, -1.6, -.6)], [1.7, 1.5, 1.35, 1.2, 1.1, 1.0, .9, 1.0], 5, 5, 3, .35)
wurzel(n, [(-10.0, -1.4, -.4), (-9.6, -3.4, 2.4), (-6.8, -5.6, 6.8), (-1.5, -9.4, 7.2), (3.4, -7.6, 7.9), (7.4, -6.6, 3.8), (9.0, -5.2, -.4)], [.8, .65, .6, .5, .5, .55, .7], 5, 4, 2, .3)
fuss(n, (-9.4, .4, 0), 1.3, 4, 1.2, 230); fuss(n, (9.4, -2.0, 0), .9, 5, 1.1, 40)
for x, y, z in ((-3.4, -8.0, 8.6), (2.0, -8.6, 8.8)): spross(n, (x, y, z), 1.7)
fertig(n, "W1Bogen")
n = neu(731)                             # das Maul: durstige Lippen, Ursprung Boden, offen nach +X
wurzel(n, [(-1.6, 0, .1), (-1.1, 0, 1.0), (-.3, 0, 1.3), (.35, 0, 1.15)], [1.2, 1.05, .85, .62], 4, 5, 1, .5, .3, False)
ri = n.ring((.42, 0, 1.12), .66, 12, 0, (1, 0, -.15)); r2 = n.ring((.62, 0, 1.08), .5, 12, 0, (1, 0, -.15)); r3 = n.ring((.1, 0, 1.12), .34, 12, 0, (1, 0, -.15)); n.loft([ri, r2], bunt(ROSA2), False); n.loft([r2, r3], bunt(ROSA2, a=.6, b=.75), False); n.loft([r3, n.ring((-.2, 0, 1.1), .02, 12, 0, (1, 0, 0))], DUNKEL, False)
for sg in (-1, 1): n.klump((-.05, sg * .42, 1.95), .24, CREME, 1, .04); n.klump((.13, sg * .44, 1.98), .12, DUNKEL, 1, .04); n.blatt((-.25, sg * .42, 2.12), (.7, sg * .1, .4), .5, .3, RINDE_H, .2, .5, 1)
fertig(n, "W1Maul")
n = neu(732)                             # Quell-Stein: Becken oben, Ursprung Boden
klumpen(n, (0, 0, .5), 1.5, STEIN, .9); klumpen(n, (.8, -.6, .4), 1.0, STEIN2, .9); klumpen(n, (-.7, -.7, .8), 1.0, STEIN, 1); klumpen(n, (.2, -.9, 1.7), .85, STEIN2, .9)
n.loft([n.ring((0, 0, 1.7), .95, 10), n.ring((0, 0, 2.15), 1.05, 10), n.ring((0, 0, 2.12), .8, 10), n.ring((0, 0, 1.95), .7, 10)], bunt(STEIN), False); m = Vector((0, 0, 2.05)); ri = n.ring(m, .82, 10)
for i in range(10): n.tri(m, ri[i], ri[(i + 1) % 10], glut(WASSER_H if i % 2 else WASSER, .8))
for p in ((-.9, .3, 1.5), (.9, .2, 1.3)): klumpen(n, p, .4, MOOS, .6)
fertig(n, "W1Quelle")
n = neu(733)                             # Rinne: halber hohler Stamm auf dem Zapfen, Länge 3.1 entlang X, Ursprung Drehpunkt (Boden der Rinne)
L = 1.52; k = 7; A = [math.pi + i / (k - 1) * math.pi for i in range(k)]
for f, r in ((0, .42), (1, .3)):
    g = [[Vector((x, math.cos(a) * r, math.sin(a) * r + .32)) for a in A] for x in (-L, -L * .33, L * .33, L)]
    for a, b in zip(g, g[1:]):
        for i in range(k - 1): q = (a[i], a[i + 1], b[i + 1], b[i]); n.viereck(*(q if f == 0 else q[::-1]), hell(BORKE if f == 0 else HELLH, random.uniform(.88, 1.12)))
for x, s in ((-L, -1), (L, 1)):
    for i in range(k - 1): a, b = A[i], A[i + 1]; q = [Vector((x, math.cos(w) * r, math.sin(w) * r + .32)) for w, r in ((a, .42), (b, .42), (b, .3), (a, .3))]; n.viereck(*(q if s > 0 else q[::-1]), RING)
for s in (-1, 1): n.viereck(*[Vector(p) for p in (((-L, s * .42, .32), (L, s * .42, .32), (L, s * .3, .32), (-L, s * .3, .32)) if s < 0 else ((-L, s * .3, .32), (L, s * .3, .32), (L, s * .42, .32), (-L, s * .42, .32)))], HELLH)
for x in (-.9, .9): n.rohr([(x, math.cos(a) * .45, math.sin(a) * .45 + .32) for a in A], [.05] * k, 5, SEIL)
n.rohr([(0, 0, -.1), (0, 0, -.32)], [.3, .34], 9, EISEN); n.rohr([(.0, -.42, .1), (0, -.95, .05), (0, -1.0, .3)], [.06, .06, .07], 6, ROT); fertig(n, "W1Rinne")
n = neu(734)                             # Wasser in der Rinne, Ursprung wie Rinne
for i in range(6): x = -L + i * L / 3; n.viereck((x, -.27, .2), (x + L / 3, -.27, .2), (x + L / 3, .27, .2), (x, .27, .2), glut(WASSER if i % 2 else WASSER_H, .85))
fertig(n, "W1Wasser")
n = neu(735); stange(n, (0, 0, -.3), (0, 0, 1.0), .16, HOLZ2, 7); n.rohr([(0, 0, .82), (0, 0, 1.0)], [.26, .26], 9, bunt(HOLZ)); fertig(n, "W1Pfosten")   # Höhe wird gestreckt
n = neu(736); boden(n, 9.8, 1); pilze(n, (6.4, 3.4, 0)); klumpen(n, (-6.8, 5.2, 0), .8, STEIN, .8); fertig(n, "W1Boden")

# ================================================================ Zone 12: der Knoten mit dem Herzklopfen. Acht Astlöcher rundherum bei 22.5 + 45 * i
n = neu(740); K = 32; ri = []
for i, (z, r) in enumerate(((-.3, 4.0), (.5, 3.45), (1.4, 3.2), (2.4, 3.15), (3.4, 2.8), (4.3, 2.1), (4.9, 1.1), (5.1, .2))):
    ri.append([P(j * 360 / K + 5.6 * math.sin(i * .9), r * (1.05 if j % 4 in (0, 3) else .97) * random.uniform(.97, 1.03), z) for j in range(K)][::-1])
n.loft(ri, lambda p: hell(random.choice((MOOS, MOOS2)), random.uniform(.9, 1.1)) if p.z > 3.6 and random.random() < .5 else hell(random.choice((RINDE, RINDE_H, RINDE, RINDE_D)), random.uniform(.85, 1.15)))
for w, w2, h in ((45, 60, 7.0), (135, 118, 6.2), (225, 240, 7.6), (315, 300, 6.4)):   # vier Beine wie Bögen: man läuft darunter durch
    wurzel(n, [P(w, 1.2, 4.2), P(w, 3.0, h - .6), P((w + w2) / 2, 5.6, h), P(w2, 8.0, h * .55), P(w2, 9.0, -.6)], [1.05, .95, .8, .75, .95], 5, 5, 2, .8); fuss(n, P(w2, 9.0), .8, 4, .8, w2 + 100)
spross(n, (0, 0, 5.0), 2.4); spross(n, (.9, .5, 4.7), 1.6); spross(n, (-.8, -.6, 4.7), 1.8); boden(n, 9.4, 2); pilze(n, P(200, 5.4), 4); fertig(n, "W2Knoten")
n = neu(741)                             # Astloch: Wulst, dunkles Inneres. Ursprung Mitte, zeigt nach +Y
ri = [n.ring((0, y, 0), r, 12, 0, (0, 1, 0)) for y, r in ((-.25, .92), (.18, .86), (.26, .7), (.0, .58))]; n.loft(ri, lambda p: hell(RINDE_H if p.y > .1 else RINDE, random.uniform(.88, 1.16)), False); n.loft([ri[-1], n.ring((0, -.3, 0), .02, 12, 0, (0, 1, 0))], DUNKEL, False); fertig(n, "W2Loch")
n = neu(742); n.kugel((0, 0, 0), .5, 10, 5, lambda p: glut(HARZ if p.z < .1 else HARZ_H, random.uniform(.85, 1.1)), 0, 1, 1); fertig(n, "W2Glut")

# ================================================================ Zone 17: die müde Wurzel. Sie liegt auf der Seite, Drehpunkt links bei x = -8, hebt sich um 4 x 6 Grad
n = neu(750)                             # Ursprung = Drehpunkt, reicht nach +X
wurzel(n, [(-.8, 0, -.6), (.6, .1, .6), (3.6, .3, 1.5), (7.4, 0, 1.75), (11.2, -.3, 1.6), (14.4, 0, 1.0), (16.6, .3, .35)], [1.9, 1.7, 1.45, 1.35, 1.2, .95, .45], 5, 5, 3)
wurzel(n, [(-.6, 1.4, -.4), (1.6, 1.7, 1.4), (5.0, -.9, 3.0), (8.6, 1.1, 2.7), (12.2, .8, .8), (15.4, -1.1, .9)], [.8, .7, .62, .55, .5, .2], 5, 4, 2, 1)
wurzel(n, [(-.4, -1.2, -.4), (2.2, -1.9, 1.0), (5.6, .8, 3.1), (9.2, -1.0, 3.2), (12.8, .5, 2.3), (15.2, 1.4, 2.2)], [.7, .6, .55, .5, .4, .12], 5, 4, 2, 1)
for x in (3.0, 6.4, 9.6, 12.4): spross(n, (x, 0, 2.7), 1.7)
fertig(n, "W3Wurzel")
n = neu(751); fuss(n, (-8, 0, 0), 1.8, 6, 1.4, 130); boden(n, 9.8, 3); pilze(n, (-5.0, -4.2, 0), 4); klumpen(n, (-8.6, .2, .1), 1.5, MOOS2, .6); fertig(n, "W3Boden")
n = neu(752)                             # Stütze: Stamm mit Gabel, 1 m hoch (wird gestreckt), Ursprung unten
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((-.02, .36), (.5, .3), (.92, .3))], bunt(BORKE)); n.loft([n.ring((0, 0, .9), .42, 9), n.ring((0, 0, 1.0), .5, 9)], bunt(HOLZ), True, True); fertig(n, "W3Stuetze")
n = neu(753)                             # Stamm zum Tragen, liegt entlang Z (Blender Y)
n.rohr([(0, -1.1, 0), (0, 1.1, 0)], [.26, .24], 9, bunt(BORKE), False)
for y, s in ((-1.1, -1), (1.1, 1)):
    r = n.ring((0, y, 0), .25, 9, 0, (0, 1, 0))
    for i in range(9): a, b = r[i], r[(i + 1) % 9]; m = Vector((0, y + .01 * s, 0)); n.tri(m, *((a, b) if s > 0 else (b, a)), HELLH if i % 2 else RING)
fertig(n, "W3Stamm")
n = neu(754)                             # Bock, auf dem die vier Stämme liegen
for y in (-.7, .7): stange(n, (-1.1, y, 0), (-1.1, y, 1.0), .1, HOLZ2); stange(n, (1.1, y, 0), (1.1, y, 1.0), .1, HOLZ2); stange(n, (-1.2, y, .12), (1.2, y, .12), .1, HOLZ)
fertig(n, "W3Bock")
n = neu(755); [klumpen(n, P(i * 45, .75, 0), .2, STEIN, .7) for i in range(8)]; m = Vector((0, 0, .05)); ri = n.ring(m, .55, 10); [n.tri(m, ri[i], ri[(i + 1) % 10], glut(HARZ, .8 + .1 * (i % 2))) for i in range(10)]; fertig(n, "W3Platz")

# ================================================================ Zone 22: der Wurzelturm. 17 Baumpilze als Stufen, je 34 Grad und 0.78 m
STUFEN = 17; HS = .78; WS = 34.0; RS = 3.55
n = neu(760)
wurzel(n, [(0, 0, -.8), (.3, .1, 3), (-.2, -.2, 7), (.1, .2, 11), (0, 0, 13.3)], [2.5, 2.05, 1.8, 1.7, 1.9], 6, 6, 5, .35, .1)
for k in range(2): wurzel(n, [P(k * 180 + 200 - 34 * i, 2.35 - .035 * i, -1.0 + 1.5 * i) for i in range(10)], [.7, .6, .55, .52, .5, .5, .48, .45, .4, .3], 4, 4, 2, 0, .5)
fuss(n, (0, 0, 0), 2.4, 8, 3.8, 10); boden(n, 9.0, 4); pilze(n, P(150, 6.5), 4)
for w in (70, 200, 310): spross(n, P(w, 5.6, 0), 2.2)
fertig(n, "W4Turm")
for k in range(3):                       # Leucht-Furchen in drei Höhen: gehen mit jeder Schale an
    n = neu(761 + k)
    for a in range(5):
        w = a * 72 + 20 * k; r = [2.35, 2.12, 2.08][k]; pf = bahn([P(w + 14 * i, r + .12, .6 + 4.3 * k + 1.0 * i) for i in range(5)], 3); n.rohr(pf, zahlen([.03, .13, .15, .12, .03], len(pf)), 5, lambda p: glut(HARZ if random.random() < .7 else HARZ_H, random.uniform(.85, 1.1)))
    fertig(n, "W4Adern%d" % k)
n = neu(765)                             # Pilz-Stufe: Ursprung Oberkante Mitte, Stiel zum Stamm nach -Y
ri = [[Vector((math.cos(a) * r * 1.12, math.sin(a) * r, z)) for a in [j / 12 * TAU for j in range(12)]] for z, r in ((-.42, .3), (-.24, 1.02), (-.1, 1.12), (0, 1.0))]
n.loft(ri, lambda p: hell(CREME, random.uniform(.8, .95)) if p.z < -.22 else hell(ROSA2, random.uniform(.92, 1.12)), False, True); m = Vector((0, 0, 0))
for i in range(12): n.tri(ri[-1][i], ri[-1][(i + 1) % 12], m, hell(ROSA if i % 3 else CREME, random.uniform(.92, 1.08)))
n.rohr([(0, -.3, -.3), (0, -1.5, -.5)], [.42, .55], 7, bunt(CREME, a=.75, b=.95)); fertig(n, "W4Stufe")
n = neu(766)                             # obere Plattform, Ursprung Boden der Plattform
ri = [n.ring((0, 0, z), lambda i, r=r: r * (1.06 if i % 2 else .96), 18) for z, r in ((-1.6, 1.7), (-.6, 3.0), (-.15, 3.4), (0, 3.25))]
n.loft(ri, lambda p: hell(random.choice((RINDE, RINDE_H)), random.uniform(.85, 1.15)), False)
for i in range(18): n.tri(ri[-1][i], ri[-1][(i + 1) % 18], (0, 0, .04), hell(random.choice((MOOS, MOOS, MOOS2)), random.uniform(.92, 1.12)))
for w in (100, 140, 180, 220, 260): wurzel(n, [P(w, 2.9, -.2), P(w, 3.25, 1.0), P(w + 12, 3.0, 2.2), P(w + 20, 2.2, 3.4 + .3 * math.sin(w))], [.3, .26, .2, .06], 4, 3, 1, 1, .2)
fertig(n, "W4Oben")
n = neu(767)                             # Schale für das Licht: Ursprung Boden
n.rohr([(0, 0, 0), (0, 0, .7)], [.16, .12], 7, bunt(RINDE_H)); n.loft([n.ring((0, 0, .65), .2, 10), n.ring((0, 0, .95), .5, 10), n.ring((0, 0, .92), .4, 10), n.ring((0, 0, .8), .1, 10)], bunt(HOLZ), True); fertig(n, "W4Schale")
n = neu(768); klumpen(n, (0, 0, .1), 1.0, RINDE, .6); n.loft([n.ring((0, 0, .4), .8, 12), n.ring((0, 0, .7), .9, 12), n.ring((0, 0, .66), .7, 12), n.ring((0, 0, .5), .5, 12)], bunt(RINDE_H), False); m = Vector((0, 0, .58)); ri = n.ring(m, .72, 12); [n.tri(m, ri[i], ri[(i + 1) % 12], glut(HARZ if i % 2 else HARZ_H, .95)) for i in range(12)]; fertig(n, "W4Brunnen")

# ================================================================ Camp: Riesenblätter und die Laube, die aus ihnen wächst
def riesenblatt(name, c1, c2, seed, lang=5.2, breit=2.9):
    """Ursprung Mitte, liegt flach, Stiel nach -Y, die Ränder biegen sich hoch"""
    n = neu(seed); T = 10; q = 6; g = []; f = lambda t: math.sin(math.pi * min(1, t * .98 + .02)) ** .75 * (1.12 - .5 * t)
    for i in range(T + 1): t = i / T; b = breit * f(t) * .5; g.append([Vector((x * b, -lang / 2 + t * lang, .06 + .3 * abs(x) ** 1.6 * (b / breit * 2) + .16 * math.sin(t * 5.2) * abs(x))) for x in (-1, -.62, -.2, .2, .62, 1)])
    for i in range(T):
        for j in range(5):
            c = hell(c2 if j == 2 or (i + (j if j < 2 else 4 - j)) % 3 == 0 else c1, random.uniform(.93, 1.1)); n.viereck(g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j], c); v = Vector((0, 0, -.05)); n.viereck(g[i][j + 1] + v, g[i][j] + v, g[i + 1][j] + v, g[i + 1][j + 1] + v, hell(c, .75))
    n.rohr([(0, -lang / 2 - .75, .22), (.04, -lang / 2 - .2, .12), (0, -lang / 2 + .6, .09), (0, lang * .3, .1), (0, lang * .46, .09)], [.09, .1, .09, .05, .02], 6, bunt(c2, a=.8, b=.95)); fertig(n, name)


for k, (a, b) in enumerate((('58ab42', 'a6d84f'), ('e0842c', 'f7c24a'), ('c93f3a', 'f28a4a'), ('7c3fb8', 'c08bf0'), ('f0b429', 'ffe89a'))): riesenblatt("Riesenblatt%d" % k, lin(a), lin(b), 770 + k)
n = neu(776)                             # Laube: vier krumme Pfosten, Balken, zwei Bänke. 4 x 4 m, 2.7 m hoch
for x in (-1.75, 1.75):
    for y in (-1.6, 1.6): n.rohr(bahn([(x * 1.03, y * 1.03, -.1), (x * .97, y, 1.2), (x, y * .97, 2.6)], 3), [.17, .15, .14, .13, .13, .14, .15], 7, bunt(BORKE)); klumpen(n, (x, y, 0), .3, STEIN, .6)
    stange(n, (x, -1.95, 2.62), (x, 1.95, 2.62), .12, HOLZ, 7)
    kiste = [Vector(p) for p in ((x * .82 - .24, -1.2, .46), (x * .82 + .24, -1.2, .46), (x * .82 + .24, 1.2, .46), (x * .82 - .24, 1.2, .46))]; u = [p - HOCH * .1 for p in kiste]
    n.viereck(*kiste, hell(HELLH, 1.0)); [n.viereck(u[i], u[(i + 1) % 4], kiste[(i + 1) % 4], kiste[i], HOLZ) for i in range(4)]; n.viereck(*u[::-1], HOLZ2); [stange(n, (x * .82, y, 0), (x * .82, y, .4), .13, HOLZ2) for y in (-.85, .85)]
for y in (-1.6, 0, 1.6): stange(n, (-2.05, y, 2.78), (2.05, y, 2.78), .1, HOLZ, 7)
n.rohr([(0, 1.7, 2.72), (0, 1.75, 2.3)], [.02, .02], 4, SEIL); n.klump((0, 1.75, 2.15), .17, glut(HARZ), 1.2, .05); fertig(n, "Laube")
n = neu(777); [n.klump(P(a, .16), .13, STEIN, .8, .15) for a in range(0, 360, 60)]; n.kugel((0, 0, .02), .16, 8, 3, DUNKEL, .5, 1, .4); fertig(n, "HerzMulde")   # am Ableger: hier steckt ein Splitter

T = Matrix.Translation; R = Matrix.Rotation; E = Matrix.Identity(4)
if __name__ == "__main__":
    print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
    raus(os.path.join(D, "..", "models", "megawurzel.glb"), list(out.values()))
    def kammer(x, y, z=0, w=0): return [(nm, T((x, y, z)) @ R(math.radians(-w), 4, 'Z') @ m) for nm, m in (("Kammer", E), ("Splitter0", T((0, .5, 1.4)) @ Matrix.Scale(1.3, 4)))]
    rin = [P(w, 7.0) for w in (105, 131, 157, 183, 209, 235, 261)]
    BILD = {
        202: [("W0Bogen", E), ("W0Boden", E)] + [("W0Ranke%d" % i, E) for i in range(6)] + kammer(0, -4.6),
        207: [("W1Bogen", E), ("W1Boden", E), ("W1Quelle", T(P(105, 7.9)))] + [("W1Rinne", T((a + b) / 2 + HOCH * 1.4) @ R(math.atan2((b - a).y, (b - a).x), 4, 'Z')) for a, b in zip(rin, rin[1:6])] + [("W1Maul", T(P(245, 8.0)) @ R(math.radians(60), 4, 'Z'))] + kammer(-4.5, 1.5, 0, 30),
        212: [("W2Knoten", E)] + [("W2Loch", T(P(22.5 + 45 * i, 3.25, 1.7)) @ R(math.radians(-22.5 - 45 * i), 4, 'Z')) for i in range(8)] + [("W2Glut", T(P(22.5, 3.25, 1.7)))] + kammer(0, 3.4),
        217: [("W3Wurzel", T((-8, 0, 0)) @ R(math.radians(-24), 4, 'Y')), ("W3Boden", E), ("W3Bock", T(P(-50, 8)))] + [("W3Platz", T((x, 0, 0))) for x in (-4, -.8, 2.4, 5.6)] + kammer(4, -3.4),
        222: [("W4Turm", E), ("W4Oben", T((0, 0, 13.3)))] + [("W4Adern%d" % i, E) for i in range(3)] + [("W4Stufe", T(P(i * WS, RS, (i + 1) * HS)) @ R(math.radians(-i * WS), 4, 'Z')) for i in range(STUFEN - 1)] + kammer(0, -1.2, 13.3),
        "mw_herz": [("Splitter0", E)], "laube": [("Laube", E), ("Riesenblatt0", E)] + [("Riesenblatt%d" % k, T((0, 0, 2.95)) @ R(math.radians(90 * k), 4, 'Z') @ T((0, 1.4, 0)) @ R(-.3, 4, 'X')) for k in range(1, 5)]}
    vor = sys.argv[1] if len(sys.argv) > 1 else None
    def zuschnitt(p, g=128): subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); z = int(sys.argv[2]); c.resize((z, z), Image.LANCZOS).save(sys.argv[1])", p, str(g)])
    for z, liste in BILD.items():
        if vor and len(sys.argv) > 2 and str(z) not in sys.argv[2:]: continue
        objs = []
        for nm, xf in liste: k = out[nm].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
        bpy.context.view_layer.update()
        if vor: render_icon(os.path.join(vor, "mw_%s.png" % z), objs, 640, cam_dir=(.7, 1.5, .45))
        elif z != "laube":
            p = os.path.join(D, "..", "icons", ("sz_%s.png" if isinstance(z, int) else "%s.png") % z); render_icon(p, objs, 480, cam_dir=(.6, 1.6, .4))
            zuschnitt(p)
        for o in objs: bpy.data.objects.remove(o)
    if not vor:  # derselbe Baum wie am Horizont für Karte und Notizbuch
        bpy.ops.import_scene.gltf(filepath=os.path.join(D, "..", "models", "mega_fern.glb"))
        p = os.path.join(D, "..", "icons", "mw_baum.png"); render_icon(p, [o for o in bpy.context.selected_objects if o.type == 'MESH'], 640, cam_dir=(.3, 1.6, .1)); zuschnitt(p, 256)
