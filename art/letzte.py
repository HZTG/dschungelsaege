# Update 165 "Die letzten Zonen": vier große Ereignisse (21 bis 24), der Mega-Baum mit Wurzeln, Plattform, Baumhaus und Opas Spuren
# -> models/letzte.glb, icons/sz_21, sz_22, sz_123, sz_24, sz_25.png. Netz-Baukasten wie art/spaetzonen.py (Alpha 0 = leuchtet).
# Teile mit "MM" sind graue Rinde: sie bekommen im Spiel das Material vom Mega-Baum. Blender: vorne +Y (Godot -Z).
# Aufruf: python art/letzte.py [Ordner für Vorschau-Bilder]
import os, sys, math, random, subprocess
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector, Matrix
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Spaet")
M.use_nodes = True
farbe = M.node_tree.nodes.new("ShaderNodeVertexColor"); farbe.layer_name = "Col"
M.node_tree.links.new(farbe.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
out = {}


def neu(seed): random.seed(seed); return Netz()
def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def glut(c): return (*c[:3], 0.0)
def fertig(n, name): out[name] = n.obj(name, M)
def bunt(c, a=0.86, b=1.12): return lambda *_: hell(c, random.uniform(a, b))
def P(w, r, h=0.0): return Vector((math.sin(math.radians(w)) * r, math.cos(math.radians(w)) * r, h))
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)
HOCH = Vector((0, 0, 1))


def brett(n, m, x, y, z, g, col, verj=1.0):
    m = Vector(m); x = Vector(x).normalized() * g[0] / 2; y = Vector(y).normalized() * g[1] / 2; z = Vector(z).normalized() * g[2] / 2
    u = [m - z + a * x + b * y for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    o = [m + z + a * x * verj + b * y * verj for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        j = (i + 1) % 4
        n.viereck(u[i], u[j], o[j], o[i], hell(col, 0.84 + 0.07 * i))
    n.viereck(o[0], o[1], o[2], o[3], hell(col, 1.12)); n.viereck(u[3], u[2], u[1], u[0], hell(col, 0.7))


def kiste(n, m, g, col, dreh=0.0, verj=1.0):
    c, s = math.cos(dreh), math.sin(dreh)
    brett(n, m, (c, s, 0), (-s, c, 0), HOCH, g, col, verj)


def stamm(n, a, b, r, rinde, k=8):
    """liegender oder stehender Stamm mit hellen Schnittflächen"""
    a = Vector(a); b = Vector(b); d = b - a
    n.loft([n.ring(a, r, k, 0, d), n.ring(b, r * 0.93, k, 0, d)], bunt(rinde), False)
    for p, sg in ((a, -1), (b, 1)):
        ri = n.ring(p, r * 0.95, k, 0, d); ii = n.ring(p + d.normalized() * 0.01 * sg, r * 0.45, k, 0, d); mi = p + d.normalized() * 0.02 * sg
        for i in range(k):
            j = (i + 1) % k
            q = (ri[i], ri[j], ii[j], ii[i]) if sg > 0 else (ri[j], ri[i], ii[i], ii[j])
            n.viereck(*q, HELLH if i % 2 else hell(HELLH, .92)); n.tri(*((ii[i], ii[j], mi) if sg > 0 else (ii[j], ii[i], mi)), RING)


def klumpen(n, m, r, c, platt=.85, zack=.14): n.klump(m, r, lambda nn, p: hell(c, random.uniform(.92, 1.12) * (1.12 if nn.z > .4 else .82 if nn.z < -.2 else 1)), platt, zack)


RINDE = lin('7b5136'); RINDE2 = lin('56362a'); HOLZ = lin('a8743f'); HOLZ2 = lin('77492a'); HELLH = lin('e0b272'); RING = lin('c08a4e')
MOOS = lin('7fa83c'); MOOS2 = lin('4f8336'); LAUB = lin('5aa644'); LAUB2 = lin('3b7f3c'); STEIN = lin('9a978c'); STEIN2 = lin('74726c')
SEIL = lin('d3b577'); EISEN = lin('5d636e'); GOLD = lin('f0b429'); GOLD2 = lin('c07d18'); ROSA = lin('f48cb8'); ROSA2 = lin('d6558f'); CREME = lin('fbeed0')
DUNKEL = lin('2b1c16'); WARM = glut(lin('ffc861')); BLAU = lin('5b74e0'); NACHT = lin('3a4270'); NACHT2 = lin('566099'); STERN = glut(lin('ffe58a')); STERNB = glut(lin('9fc4ff'))
KRI = lin('a9dcf2'); KRI2 = lin('c7b4f5'); KRIG = glut(lin('b9f3ff')); LILA = glut(lin('c07bff')); ROT = lin('d8433a'); TUCH = lin('e0a03c')

# ================================================================ 21 Die große Knospe
n = neu(501)
klumpen(n, (0, 0, -.5), 4.6, MOOS2, .32, .1)
for i in range(11):
    w = i * 32.7 + random.uniform(-6, 6); a = P(w, 2.2, .5); n.blatt(a, P(w, 1, .55), random.uniform(5.0, 6.6), 2.1, hell(LAUB if i % 2 else LAUB2, random.uniform(.9, 1.1)), .3, 1.1, 4)
for i in range(9): w = i * 40 + 15; klumpen(n, P(w, random.uniform(4.4, 6.0), .1), random.uniform(.35, .7), STEIN if i % 3 else MOOS, .7)
n.rohr([(0, 0, .2), (0, 0, 1.3), (0, 0, 1.9)], [1.7, 1.15, 1.5], 10, bunt(LAUB2))
fertig(n, "BlumeBeet")


def bluetenblatt(name, lang, breit, c1, c2, seed):
    """Ursprung am Ansatz, wächst nach oben (+z), Bauch nach außen (+Y)"""
    n = neu(seed); T = 7; K = 4; g = []
    for i in range(T + 1):
        t = i / T; b = breit * math.sin(math.pi * (0.12 + 0.80 * t)) ** .8 * (1 if t < 1 else .3); bauch = lang * .28 * math.sin(math.pi * min(1, t * .92))
        g.append([Vector((b * (j / K - .5), bauch - abs(j / K - .5) ** 2 * breit * .9 * math.sin(math.pi * min(t + .15, 1)), lang * t)) for j in range(K + 1)])
    for i in range(T):
        for j in range(K):
            f = i / T; c = tuple(a * (1 - f) + b * f for a, b in zip(c2, c1)); c = hell(c, 1.05 if (i + j) % 2 else .95)
            n.viereck(g[i][j + 1], g[i][j], g[i + 1][j], g[i + 1][j + 1], c)
            v = Vector((0, -.05, 0)); n.viereck(g[i][j] + v, g[i][j + 1] + v, g[i + 1][j + 1] + v, g[i + 1][j] + v, hell(c, .8))
    fertig(n, name)


bluetenblatt("BlumeBlatt", 6.6, 4.4, ROSA, lin('fbd3e2'), 502)
bluetenblatt("BlumeBlatt2", 5.2, 3.2, lin('fbc4da'), CREME, 503)
n = neu(504)
n.kugel((0, 0, .5), 1.25, 10, 5, lambda p: hell(GOLD, random.uniform(.9, 1.15)), .15, 1.0, .8)
for i in range(16):
    w = i * 22.5; h = 1.7 + .8 * (i % 3) / 2; p = P(w, .7 + .5 * (i % 2), h + .6); n.rohr([P(w, .6, .9), P(w, .6 + .25 * (i % 2), h), p], [.06, .05, .04], 4, CREME); n.klump(p, .2, WARM, 1, .05)
fertig(n, "BlumeHerz")
n = neu(505)
pf = []; ra = []
for i in range(27): t = i / 26; w = 400 * t; r = 2.6 + .55 * math.sin(math.pi * t); pf.append(P(w, r, 1.6 + 3.0 * t)); ra.append(.22 * (1 - .55 * t))
n.rohr(pf, ra, 6, bunt(MOOS2))
for i in range(2, 26, 3): p = pf[i]; n.blatt(p, Vector((p.x, p.y, 1.0)), .95, .6, hell(LAUB, random.uniform(.85, 1.15)), .3, .6, 1); n.blatt(p, Vector((p.y, -p.x, 1.4)), .3, .1, RINDE, .1, 0)
fertig(n, "BlumeRanke")
for k, (c, c2) in enumerate(((lin('e23d33'), lin('2f3550')), (lin('38a35a'), lin('e8c33c')), (lin('3b8de0'), lin('f2f2ea')))):   # Spechte
    n = neu(510 + k)
    n.kugel((0, 0, 0), .26, 8, 5, lambda p: hell(CREME if p.y > .1 and p.z < .05 else c2, random.uniform(.93, 1.08)), 0, 1, 1.25)
    n.kugel((0, .12, .42), .2, 8, 4, lambda p: hell(c, random.uniform(.95, 1.1)))
    n.rohr([(0, .28, .42), (0, .68, .37)], [.07, .012], 5, lin('f0a83a')); n.rohr([(0, 0, .55), (0, -.14, .72), (0, -.34, .78)], [.13, .1, .02], 5, c)
    for sg in (-1, 1): n.klump((sg * .17, .2, .47), .065, CREME, 1, .03); n.klump((sg * .2, .23, .47), .035, DUNKEL, 1, .03); n.rohr([(sg * .09, .12, -.24), (sg * .09, .3, -.3)], [.03, .02], 4, lin('f0a83a'))
    n.blatt((0, -.15, -.2), (0, -.5, -.6), .55, .26, c2, .2, 0)
    fertig(n, "Specht%d" % k)
    n = neu(515 + k)
    n.blatt((0, 0, 0), (1, 0, .1), .75, .42, c2, .25, .2, 2); n.blatt((0, .03, .03), (1, 0, .12), .5, .28, c, .25, .2, 1)
    fertig(n, "SpechtFluegel%d" % k)

# ================================================================ 22 Der Goldkäfer (vorne +Y, 6 m lang)
n = neu(520)


def schale(y, z):  # Panzer-Umriss
    return 0
ri = []
for i in range(9):
    t = i / 8; y = -3.0 + 4.6 * t; r = 1.95 * math.sin(math.pi * (.13 + .72 * t)) ** .7
    ri.append([Vector((math.cos(a) * r * 1.02, y, 1.45 + (math.sin(a) * r * (.95 if math.sin(a) > 0 else .42)))) for a in [j / 12 * TAU for j in range(12)]])
n.loft(ri, lambda p: hell(GOLD if p.z > 1.5 else GOLD2, random.uniform(.9, 1.14)) if p.z > 1.05 else hell(lin('5a3a1c'), random.uniform(.9, 1.1)), True, True)
n.rohr([(0, -2.95, 2.1), (0, -1.6, 3.12), (0, 0, 3.42), (0, 1.35, 3.0)], [.05] * 4, 4, hell(GOLD2, .6), False)
for sg in (-1, 1):
    for i, (y, z, r) in enumerate(((-1.8, 2.72, .3), (-.4, 3.05, .38), (.75, 2.9, .28))): n.klump((sg * 1.02, y, z - .18), r, hell(lin('ffe08a'), 1.0), .5, .05)
ri = []
for i in range(5):
    t = i / 4; y = 1.4 + 1.1 * t; r = 1.55 - .42 * t; ri.append([Vector((math.cos(a) * r, y, 1.4 + math.sin(a) * r * (.95 if math.sin(a) > 0 else .5))) for a in [j / 12 * TAU for j in range(12)]])
n.loft(ri, lambda p: hell(lin('d8901c') if p.z > 1.2 else lin('5a3a1c'), random.uniform(.92, 1.1)), True)
fertig(n, "Kaefer")
n = neu(521)                             # Kopf mit Geweih, Ursprung am Hals
n.kugel((0, .45, 0), .85, 9, 5, lambda p: hell(lin('a9620f'), random.uniform(.9, 1.15)), 0, 1, .8)
for sg in (-1, 1):
    n.rohr([(sg * .4, 1.0, -.05), (sg * 1.05, 1.7, .1), (sg * 1.15, 2.6, .35), (sg * .55, 3.35, .6)], [.27, .25, .2, .05], 7, bunt(lin('8a4a10')))
    n.rohr([(sg * 1.12, 2.1, .2), (sg * .5, 2.35, .3)], [.15, .03], 5, bunt(lin('8a4a10'))); n.rohr([(sg * 1.05, 2.75, .4), (sg * 1.5, 3.2, .75)], [.13, .03], 5, bunt(lin('8a4a10')))
    n.kugel((sg * .62, .75, .38), .25, 8, 4, CREME); n.klump((sg * .69, .93, .42), .13, DUNKEL, 1, .03)
    n.rohr([(sg * .3, 1.05, .3), (sg * .55, 1.5, .85), (sg * .85, 1.7, 1.0)], [.05, .04, .04], 4, DUNKEL); n.klump((sg * .88, 1.72, 1.02), .12, GOLD, 1, .05)
fertig(n, "KaeferKopf")
n = neu(522)                             # Bein: Ursprung an der Hüfte, nach +X
n.rohr([(0, 0, 0), (1.0, 0, .55), (1.75, 0, -.35), (2.1, 0, -1.15)], [.2, .17, .13, .07], 6, bunt(lin('6b3f14'))); n.rohr([(2.1, 0, -1.12), (2.45, 0, -1.2)], [.07, .03], 4, DUNKEL)
fertig(n, "KaeferBein")
n = neu(523)                             # Lider
for sg in (-1, 1): n.kugel((sg * .62, .75, .38), .275, 8, 4, lin('a9620f'))
fertig(n, "KaeferLider")
for k, l in enumerate((((-3.6, -2.4, .55, 3.4, 1.8, .55, .5), (-3.2, -.8, .5, 3.6, -3.0, .5, .46), (-1.8, 2.6, .5, 3.4, 2.9, .5, .5), (-3.5, 1.3, .55, -1.2, 3.9, .55, .44)),
                       ((-3.0, -1.7, 1.4, 3.2, .4, 1.6, .5), (-2.8, 1.0, 1.35, 2.8, 2.0, 1.4, .46), (-2.0, -3.0, 1.2, 2.0, -2.2, 1.7, .42)),
                       ((-2.6, -.6, 2.6, 2.7, .9, 2.8, .5), (-2.3, 1.6, 2.4, 2.5, -1.5, 2.9, .44), (-1.2, -2.4, 2.2, 1.6, 2.1, 3.6, .4)))):
    n = neu(525 + k)
    for a in l: stamm(n, a[:3], a[3:6], a[6], [RINDE, lin('a87b2e'), RINDE2][random.randrange(3)])
    for i in range(6): a = l[i % len(l)]; t = random.uniform(.2, .8); p = Vector(a[:3]).lerp(Vector(a[3:6]), t); klumpen(n, p + HOCH * a[6] * .9, random.uniform(.25, .45), MOOS, .5)
    fertig(n, "KaeferHolz%d" % k)
n = neu(529)                             # Platz: aufgewühlte Erde, goldene Blätter
klumpen(n, (0, 0, -1.0), 5.2, lin('7a5a30'), .24, .08)
for i in range(26): w = random.uniform(0, 360); p = P(w, random.uniform(3.5, 8.6), .06); n.blatt(p, (random.uniform(-1, 1), random.uniform(-1, 1), .12), .7, .4, hell(GOLD, random.uniform(.7, 1.15)), .2, .1)
for i in range(7): klumpen(n, P(i * 51 + 20, random.uniform(5.6, 7.6), .15), random.uniform(.3, .6), STEIN, .75)
fertig(n, "KaeferPlatz")

# ================================================================ 123 Die Sternen-Schmiede
n = neu(530)
for i in range(16): w = i * 22.5; klumpen(n, P(w, 5.6, 0), random.uniform(.4, .75), NACHT2 if i % 2 else NACHT, .55) if not -30 < ((w + 180) % 360 - 180) < 30 else None
for i in range(26): w = random.uniform(0, 360); r = random.uniform(0, 4.8); kiste(n, P(w, r, .02) , (random.uniform(.9, 1.5), random.uniform(.8, 1.3), .12), hell(NACHT2, random.uniform(.8, 1.15)), random.random() * 3)
fertig(n, "SchmiedePlatz")
n = neu(531)                             # Esse: Fels-Kamin, Feuerloch vorne, Dach aus Sternenholz
for lage_, (r, h) in enumerate(((2.0, .9), (1.9, 1.7), (1.75, 2.5), (1.35, 3.3), (1.0, 4.2), (.85, 5.2), (.8, 6.1))):
    k = 9 if r > 1.2 else 7
    for i in range(k):
        w = i * 360 / k + lage_ * 20; ww = (w + 180) % 360 - 180
        if lage_ in (0, 1) and abs(ww) < 34: continue
        klumpen(n, P(w, r, h - .45), .62 if r > 1.2 else .46, NACHT2 if (i + lage_) % 3 else NACHT, .85, .1)
n.kugel((0, 0, .6), 1.6, 9, 4, glut(lin('4a6bff')), 0, 1, .7)
for i in range(9): w = random.uniform(-40, 40); n.blatt(P(w, random.uniform(.9, 1.5), .5), (random.uniform(-.2, .2), .15, 1), random.uniform(.7, 1.3), .5, glut(lin('8fb4ff') if i % 2 else lin('e6f0ff')), .2, 0)
kiste(n, P(0, 1.9, .25), (2.2, .7, .5), NACHT)
fertig(n, "Esse")
n = neu(532)                             # Amboss aus einem Sternbrocken auf einem Stumpf
stamm(n, (0, 0, 0), (0, 0, .75), .8, RINDE, 10)
kiste(n, (0, 0, .95), (.95, .6, .42), EISEN, 0, .7); kiste(n, (0, 0, 1.32), (1.9, .75, .36), hell(EISEN, 1.3)); n.rohr([(.9, 0, 1.34), (1.7, 0, 1.42)], [.3, .04], 6, bunt(hell(EISEN, 1.2)))
for i in range(5): n.klump((random.uniform(-.8, .8), .39, 1.32 + random.uniform(-.1, .1)), .06, STERN, 1, .05)
fertig(n, "SternAmboss")
n = neu(533)                             # Blasebalg (Ursprung am Drehpunkt hinten)
brett(n, (0, .8, .1), (1, 0, 0), (0, 1, 0), HOCH, (1.3, 1.9, .12), HOLZ, 1.0); n.rohr([(0, 1.7, .1), (0, 2.5, .05)], [.18, .08], 6, EISEN)
fertig(n, "BalgUnten")
n = neu(534)
brett(n, (0, .8, .06), (1, 0, 0), (0, 1, 0), HOCH, (1.3, 1.9, .12), hell(HOLZ, 1.15)); n.rohr([(0, .2, .1), (0, -.75, .35)], [.09, .07], 5, HOLZ2)
for x in (-.55, .55): brett(n, (x, .8, -.14), (1, 0, 0), (0, 1, 0), HOCH, (.08, 1.7, .34), lin('a8483a'))
brett(n, (0, -.05, -.14), (1, 0, 0), (0, 1, 0), HOCH, (1.1, .08, .34), lin('a8483a'))
fertig(n, "BalgOben")
n = neu(535)                             # Sternbrocken
klumpen(n, (0, 0, 0), .62, NACHT2, .9, .22)
for i in range(9): v = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-.4, 1))).normalized(); n.rohr([v * .35, v * random.uniform(.8, 1.1)], [.16, .01], 4, STERN if i % 2 else STERNB)
fertig(n, "SternBrocken")
n = neu(536)                             # Stiefel
for x in (-.24, .24):
    kiste(n, (x, .1, .07), (.3, .62, .14), EISEN); kiste(n, (x, .12, .24), (.27, .55, .24), RINDE, 0, .85); kiste(n, (x, -.06, .55), (.27, .3, .5), RINDE, 0, 1.05); kiste(n, (x, -.06, .82), (.34, .37, .12), CREME)
    for i in range(3): n.klump((x, .1 + i * .05, .4 + i * .11), .045, STERN, 1, .05)
    for sg in (-1, 1): n.blatt((x + sg * .13, -.15, .5), (sg * .5, -.7, .6), .5, .22, STERNB, .2, 0)
fertig(n, "SternStiefel")
n = neu(537); stange(n, (0, 0, -.9), (0, 0, .5), .06, HOLZ); kiste(n, (0, 0, .62), (.8, .36, .4), hell(EISEN, 1.2)); fertig(n, "SternHammer")

# ================================================================ 24 Die Kristall-Orgel
n = neu(540)
for i, r in enumerate((6.4, 5.2, 4.0)):
    z = .0 + .22 * i; k = 14
    n.loft([n.ring((0, 0, z - .2), lambda j: r + .15 * math.sin(j * 2.3), k), n.ring((0, 0, z + .22), lambda j: r - .12 + .15 * math.sin(j * 2.3), k)], bunt(hell(lin('b8b4d6'), 1 - .08 * i)))
for sg in (-1, 1): brett(n, (sg * 3.4, -1.2, 1.3), (1, 0, 0), (0, 1, 0), HOCH, (.7, 1.3, 1.8), lin('8d86b8'), .85); klumpen(n, (sg * 3.4, -1.2, 2.4), .6, KRI2, 1.2)
brett(n, (0, -1.6, 1.1), (1, 0, 0), (0, 1, 0), HOCH, (6.4, 1.2, 1.1), lin('8d86b8'))
fertig(n, "OrgelFuss")


def kristall(n, m, r, h, c, g, k=6):
    m = Vector(m); a = n.ring(m, r * .8, k); b = n.ring(m + HOCH * h * .78, r, k); s = m + HOCH * h
    for i in range(k):
        j = (i + 1) % k; f = [1.1, .85, 1.0, .75, 1.15, .92][i % 6]
        n.viereck(a[i], a[j], b[j], b[i], hell(c, f)); n.tri(b[i], b[j], s, glut(g) if i % 3 == 0 else hell(c, f * 1.15))


n = neu(541); kristall(n, (0, 0, 0), .42, 1.0, KRI, lin('dffbff')); fertig(n, "OrgelRohr")       # Höhe 1, im Spiel gestreckt
n = neu(542)
for i in range(9): w = i * 40; kristall(n, P(w, .6 + .5 * (i % 2)), .3, random.uniform(1.4, 3.2), KRI2 if i % 2 else KRI, lin('f0e6ff'))
fertig(n, "KristallBusch")
n = neu(543); stange(n, (0, 0, -.75), (0, 0, .5), .045, KRIG)
bl = [(0.02, .55), (.42, .72), (.52, .4), (.42, .08), (.02, .25)]
for i in range(5):
    a, b = bl[i], bl[(i + 1) % 5]; mi = (.24, 0, .4)
    n.tri((a[0], .02, a[1]), (b[0], .02, b[1]), (mi[0], .06, mi[2]), KRIG); n.tri((b[0], -.02, b[1]), (a[0], -.02, a[1]), (mi[0], -.06, mi[2]), KRIG)
fertig(n, "EchoAxt")

# ================================================================ 25 Der Mega-Baum
def grau(v): return (v, v, v)
def r_mega(z): return 5.0 * (1 - .45 * z / 55.0) * (1 + .05 * math.sin(z / 55.0 * math.pi * 1.5))


n = neu(550)                             # Stamm ohne Wurzeln: Rippen statt Kasten, gleiche Dicke wie bisher
ringe = []
for i in range(15):
    z = 55.0 * i / 14; ringe.append(n.ring((0, 0, z), lambda j, z=z: r_mega(z) * (1.0 + (.07 if j % 2 else -.05) + random.uniform(-.03, .03)) + (1.6 * max(0, 1 - z / 5) ** 2 if j % 2 else 0), 20, .9 * i / 14))
ringe = [[Vector((p[0], min(p[1], 5.15), p[2])) if p[2] < 5 and abs(p[0]) < 2.6 else p for p in r] for r in ringe]   # vorne glatt: hier sitzt die Tür
n.loft(ringe, lambda p: grau((.55 + .38 * min(p.z / 55, 1) + random.uniform(-.06, .06)) * (.86 if p.z < 3 else 1)))
for k in range(8):                       # dicke Äste
    a = k * TAU / 8 + random.uniform(-.3, .3); z = random.uniform(28.5, 48); L = 16 * random.uniform(.8, 1.1); d = Vector((math.cos(a), math.sin(a), 0))
    n.rohr([d * 2.5 + HOCH * z, d * L * .5 + HOCH * (z + 1.8), d * L + HOCH * (z + L * .42)], [1.35, .95, .35], 7, lambda p: grau(random.uniform(.68, .86)))
fertig(n, "MMStamm")
WR = [(4.0, 5.6, 1.75), (5.6, 4.6, 1.55), (7.0, 2.9, 1.3), (8.3, 1.25, 1.05), (9.6, .35, .8), (11.2, -.3, .5)]       # [Abstand, Höhe, Dicke] einer Brettwurzel nach +Y


def wurzel(name, teil_, seed):
    n = neu(seed); pf = [Vector((.35 * math.sin(r), r, h)) for r, h, d in teil_]; ra = [d for r, h, d in teil_]
    n.loft([[p + Vector((math.cos(a) * r * .8, 0, math.sin(a) * r * 1.15)) for a in [j / 9 * TAU for j in range(9)]] for p, r in zip(pf, ra)], lambda p: grau(random.uniform(.5, .66) + .03 * p.z), True, True)
    fertig(n, name)


wurzel("MMWurzel", WR, 551)
wurzel("MMWurzelInnen", WR[:3], 551)      # bleibt am Stamm stehen
wurzel("MMWurzelAussen", WR[3:], 551)     # rollt sich weg
n = neu(552)                             # Kerbe: helle Schnittfläche über der Wurzel, wächst mit jedem Hieb (Ursprung Kerbenmitte)
for sg in (-1, 1): n.tri((-1.25, 0, 0), (1.25, 0, 0), (0, sg * 1.05, 1.1), HELLH if sg > 0 else hell(HELLH, .85))
n.tri((-1.25, 0, 0), (0, 1.05, 1.1), (0, -1.05, 1.1), RING); n.tri((1.25, 0, 0), (0, -1.05, 1.1), (0, 1.05, 1.1), RING)
fertig(n, "MKerbe")
n = neu(553)                             # leuchtende Schnitt-Fläche am Stumpf der Wurzel
ri = [Vector((math.cos(j / 9 * TAU) * 1.02, 0, math.sin(j / 9 * TAU) * 1.45)) for j in range(9)]
for i in range(9): n.tri(ri[(i + 1) % 9], ri[i], (0, .05, 0), HELLH if i % 2 else RING); n.tri(ri[(i + 1) % 9] * .45 + Vector((0, .06, 0)), ri[i] * .45 + Vector((0, .06, 0)), (0, .1, 0), hell(RING, .8))
fertig(n, "MSchnitt")
n = neu(554)                             # Harz-Spalt im Stamm (Ursprung unten, Stamm hinten)
pf = [(0, .05, .2), (.22, .1, 1.1), (-.18, .1, 2.0), (.15, .06, 3.0), (-.05, 0, 4.0)]
for a, b, w1, w2 in zip(pf, pf[1:], (.12, .34, .4, .25), (.34, .4, .25, .03)):
    n.viereck((a[0] - w1, a[1], a[2]), (b[0] - w2, b[1], b[2]), (b[0] + w2, b[1], b[2]), (a[0] + w1, a[1], a[2]), LILA)
    for sg in (-1, 1): stange(n, (a[0] + sg * (w1 + .1), a[1] - .05, a[2]), (b[0] + sg * (w2 + .1), b[1] - .05, b[2]), .16, RINDE2, 5)
fertig(n, "MSpalt")
n = neu(555)                             # großer Keil: Spitze nach -Y (in den Stamm), Kopf vorne
n.loft([[Vector((x * .06, -1.0, z * .34)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [Vector((x * .34, .55, z * .4)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]], bunt(HOLZ))
n.loft([[Vector((x * .4, .5, z * .46)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [Vector((x * .4, .72, z * .46)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]], EISEN)
fertig(n, "MKeil")
n = neu(556)                             # Keil-Kiste am Lager
for sg in (-1, 1): kiste(n, (sg * .85, 0, .4), (.12, 1.2, .8), HOLZ); kiste(n, (0, sg * .55, .4), (1.7, .12, .8), hell(HOLZ, 1.08))
kiste(n, (0, 0, .1), (1.6, 1.0, .12), HOLZ2)
for i in range(4): brett(n, (-.55 + i * .37, .05 * (i % 2), .75), (1, 0, 0), (0, 1, .2 * (i % 2)), (0, -.2, 1), (.28, .42, .9), hell(HOLZ, .9 + .1 * i), .3); kiste(n, (-.55 + i * .37, .05, 1.2), (.36, .5, .12), EISEN)
fertig(n, "KeilKiste")
PH, PR0, PR1 = 21.0, 4.25, 8.0             # Plattform-Ring um den Stamm
n = neu(557)
for i in range(30):
    w = i * 12; m = P(w, (PR0 + PR1) / 2, 0); d = P(w, 1); q = Vector((d.y, -d.x, 0)); brett(n, m, q, d, HOCH, (1.18, PR1 - PR0, .16), hell(HOLZ, random.uniform(.85, 1.15)))
for i in range(10):
    w = i * 36 + 6; stange(n, P(w, 4.0, -2.6), P(w, 7.4, -.1), .2, HOLZ2)
    stange(n, P(w, 7.75, 0), P(w, 7.75, 1.25), .11, RINDE); klumpen(n, P(w, 7.75, 1.3), .15, HOLZ)
for h in (.62, 1.12): n.rohr([P(i * 12, 7.75, h + .05 * math.cos(i * TAU / 3)) for i in range(31)], [.045] * 31, 4, SEIL, False)
fertig(n, "MPlattform")
n = neu(558)                             # Sturm-Ast: Ursprung an der Schnittstelle (r 4), ragt nach +Y hinaus
n.rohr([(0, 0, 0), (.2, 3.4, 1.0), (-.3, 7.0, 1.9), (.4, 11.0, 4.2)], [.85, .72, .55, .18], 8, lambda p: hell(lin('6b4668'), random.uniform(.85, 1.15)))
for i, (m, r) in enumerate((((.5, 10.6, 4.8), 2.6), ((-1.7, 8.8, 3.9), 1.9), ((2.1, 8.6, 3.6), 1.8), ((0, 7.2, 3.4), 1.5))): n.klump(m, r, lambda nn, p: hell(lin('7c3fb8') if nn.z < .2 else lin('a463e0'), random.uniform(.88, 1.12)), .75, .16)
fertig(n, "MAst")
n = neu(559)                             # Stumpf vom Ast
stamm(n, (0, -.6, 0), (0, .35, .05), .85, lin('6b4668')); fertig(n, "MAstStumpf")
n = neu(560)                             # Tür im Stamm: Rindenlippen, dahinter Opas Kinder-Höhle (vorne +Y, Stamm bei y = 0)
for sg in (-1, 1): n.rohr([(sg * 1.75, .1, -.2), (sg * 1.6, .5, 1.6), (sg * 1.1, .5, 3.1), (0, .35, 3.85)], [.55, .42, .4, .42], 7, lambda p: hell(lin('5d3f5c'), random.uniform(.85, 1.2)))
g = [Vector((x, .12, z)) for x, z in ((-1.5, 0), (-1.45, 1.6), (-1.0, 2.9), (0, 3.55), (1.0, 2.9), (1.45, 1.6), (1.5, 0))]
for a, b in zip(g, g[1:]): n.tri(b, a, (0, .05, 1.3), hell(lin('6a4326'), random.uniform(.8, 1.1)))
kiste(n, (0, .55, .05), (3.0, 1.0, .12), HOLZ2)
kiste(n, (-.75, .45, .38), (.9, .45, .1), HOLZ); [kiste(n, (-.75 + s * .35, .45, .18), (.1, .4, .35), HOLZ2) for s in (-1, 1)]                      # Kinderbank
stamm(n, (.75, .5, .1), (.75, .5, .5), .26, RINDE); n.rohr([(.75, .5, .5), (.75, .5, .78)], [.06, .06], 6, CREME); n.klump((.75, .5, .9), .1, WARM, 1.5, .05)   # Kerze
for sg in (-1, 1): n.rohr([(0, .2, 1.65), (sg * .42, .2, 2.05), (sg * .34, .2, 2.4), (0, .2, 2.2)], [.05] * 4, 4, HELLH)                                         # Herz
for x, h, c in ((-.62, .34, ROT), (.62, .4, BLAU)): kiste(n, (x, .2, 1.95), (.2, .05, h * .8), c); n.klump((x, .2, 1.95 + h * .62), .12, CREME, 1, .03)             # zwei gemalte Kinder
n.rohr([(0, .2, 1.0), (0, .2, 1.45)], [.04, .03], 4, MOOS2); n.blatt((0, .22, 1.4), (.6, 0, .6), .35, .2, LAUB, .2, 0); n.blatt((0, .22, 1.4), (-.6, 0, .6), .35, .2, LAUB, .2, 0)
fertig(n, "MHoehle")
n = neu(561)                             # davor: geschlossene Borke, bricht auf
pf = [(-1.55, 0), (-1.5, 1.7), (-1.05, 3.0), (0, 3.65), (1.05, 3.0), (1.5, 1.7), (1.55, 0)]
for a, b in zip(pf, pf[1:]): n.tri((b[0], .95, b[1]), (a[0], .95, a[1]), (0, 1.35, 1.4), hell(lin('6b4668'), random.uniform(.8, 1.15)))
fertig(n, "MBorke")
# Lager vor dem Baum: drei Stufen
n = neu(565)
for sg in (-1, 1): stange(n, (sg * 1.9, 1.5, 0), (0, 1.5, 2.9), .1, HOLZ); stange(n, (sg * 1.9, -1.7, 0), (0, -1.7, 2.9), .1, HOLZ); n.viereck(*[Vector(p) for p in (((sg * 2.0, 1.75, .05), (sg * 2.0, -1.9, .05), (0, -1.9, 2.95), (0, 1.75, 2.95)) if sg < 0 else ((sg * 2.0, -1.9, .05), (sg * 2.0, 1.75, .05), (0, 1.75, 2.95), (0, -1.9, 2.95)))], hell(TUCH, 1.0 if sg > 0 else .86)); n.viereck(*[Vector(p) for p in (((sg * 1.97, -1.9, .05), (sg * 1.97, 1.75, .05), (0, 1.75, 2.9), (0, -1.9, 2.9)) if sg < 0 else ((sg * 1.97, 1.75, .05), (sg * 1.97, -1.9, .05), (0, -1.9, 2.9), (0, 1.75, 2.9)))], hell(TUCH, .6))
stange(n, (0, 2.0, 2.92), (0, -2.1, 2.92), .09, HOLZ2); n.tri((-1.95, -1.88, .05), (0, -1.88, 2.9), (1.95, -1.88, .05), hell(TUCH, .8)); n.tri((1.95, -1.86, .05), (0, -1.86, 2.9), (-1.95, -1.86, .05), hell(TUCH, .5))
kiste(n, (0, -.2, .15), (1.4, 2.4, .25), ROT); kiste(n, (0, -1.2, .33), (1.0, .5, .18), CREME)
fertig(n, "MZelt")
n = neu(566)
for i in range(9): klumpen(n, P(i * 40, .95, .08), .28, STEIN, .8)
for i in range(4): stamm(n, P(i * 45, .75, .15), P(i * 45 + 180, .3, .5), .13, RINDE2, 6)
for i in range(9): n.blatt(P(i * 40, .22, .25), (random.uniform(-.25, .25), random.uniform(-.25, .25), 1), random.uniform(.7, 1.25), .4, glut(lin('ff9a2e') if i % 2 else lin('ffd35a')), .2, 0)
fertig(n, "MFeuer")
n = neu(567)                             # Werkbank mit Steigeisen
kiste(n, (0, 0, .95), (2.4, 1.0, .16), HOLZ); [kiste(n, (x, y, .45), (.16, .16, .9), HOLZ2) for x in (-1, 1) for y in (-.35, .35)]
kiste(n, (.75, 0, 1.12), (.5, .3, .2), EISEN); fertig(n, "MWerkbank")
n = neu(568)                             # Steigeisen (Paar)
for x in (-.28, .28):
    n.rohr([(x - .13, 0, .5), (x - .13, 0, 0), (x + .13, 0, 0), (x + .13, 0, .5)], [.04] * 4, 5, hell(EISEN, 1.4)); kiste(n, (x, 0, .02), (.3, .34, .06), hell(EISEN, 1.2)); n.rohr([(x + .14, 0, .1), (x + .26, .05, -.16)], [.05, .008], 4, STERN); kiste(n, (x, 0, .42), (.34, .16, .09), RINDE)
fertig(n, "Steigeisen")
n = neu(569)                             # Sturmhorn auf dem Gestell (Ursprung Boden)
for sg in (-1, 1): stange(n, (sg * .8, 0, 0), (sg * .25, 0, 1.7), .1, HOLZ2)
n.rohr([(0, -1.3, 1.5), (0, -.5, 1.62), (0, .4, 1.85), (0, 1.3, 2.5)], [.08, .17, .33, .62], 9, lambda p: hell(CREME if p.y > .9 else lin('d9b98a'), random.uniform(.9, 1.1)), False)
for y, z, r in ((-.5, 1.62, .2), (.4, 1.85, .37)): n.rohr([(0, y - .08, z - .02), (0, y + .08, z + .02)], [r, r + .02], 9, GOLD)
fertig(n, "MHorn")
n = neu(570)                             # Tier-Nest: Korb mit Stroh und Decke
n.loft([n.ring((0, 0, 0), .75, 10), n.ring((0, 0, .5), .98, 10)], bunt(HOLZ), False); n.kugel((0, 0, .3), .85, 9, 3, bunt(lin('ecc968')), .3, 1, .3)
n.rohr([P(i * 36, .98, .5) for i in range(11)], [.09] * 11, 5, SEIL, False); fertig(n, "MNest")
# Entscheidung: zwei Steinkreise
n = neu(571)
for i in range(18): klumpen(n, P(i * 20, 3.1, .02), random.uniform(.2, .3), STEIN, .7)
fertig(n, "WahlKreis")
n = neu(572); stamm(n, (0, 0, 0), (0, 0, .85), .75, RINDE, 11); fertig(n, "WahlBlock")
n = neu(573)                             # Vogelhaus-Pfosten mit Laterne
stange(n, (0, 0, 0), (0, 0, 2.0), .13, RINDE); kiste(n, (0, 0, 2.4), (.95, .8, .8), HOLZ)
for sg in (-1, 1): brett(n, (sg * .33, 0, 2.98), (1, 0, -sg * .8), (0, 1, 0), (sg * .8, 0, 1), (.95, 1.05, .1), ROT)
n.kugel((0, .41, 2.42), .2, 9, 3, DUNKEL, 0, 1, 1); stange(n, (0, .4, 2.12), (0, .7, 2.12), .04, HELLH); stange(n, (0, 0, 1.6), (.65, 0, 1.75), .06, HOLZ2); kiste(n, (.62, 0, 1.42), (.24, .24, .34), WARM); kiste(n, (.62, 0, 1.63), (.32, .32, .08), EISEN)
fertig(n, "WahlHaus")
# Ende eins: Stumpf mit neuem Trieb und Opas Kiste
n = neu(575)
kk = 20; a_ = n.ring((0, 0, -.2), lambda i: 6.4 if i % 2 else 5.5, kk); b_ = n.ring((0, 0, 1.0), lambda i: 5.3 if i % 2 else 5.0, kk); c_ = n.ring((0, 0, 2.3), lambda i: 5.0 + .12 * math.sin(i * 2), kk)
n.loft([a_, b_, c_], lambda p: hell(lin('6b4668'), random.uniform(.8, 1.15)), False)
for q, (r0, r1) in enumerate(((5.0, 4.1), (4.1, 3.0), (3.0, 1.8), (1.8, .7))):
    A = n.ring((0, 0, 2.3 + .02 * q), r0, kk); B = n.ring((0, 0, 2.32 + .02 * q), r1, kk)
    for i in range(kk): j = (i + 1) % kk; n.viereck(A[i], A[j], B[j], B[i], hell([HELLH, RING][q % 2], random.uniform(.94, 1.06)))
n.loft([n.ring((0, 0, 2.38), .7, 10), n.ring((0, 0, 2.4), .02, 10)], RING)
fertig(n, "MStumpf")
n = neu(576)                             # Opas Kiste
kiste(n, (0, 0, .35), (1.3, .8, .7), HOLZ); [kiste(n, (x, 0, .36), (.12, .86, .76), EISEN) for x in (-.45, .45)]; fertig(n, "OpaKiste")
n = neu(577); kiste(n, (0, .4, .12), (1.36, .86, .24), hell(HOLZ, 1.12)); kiste(n, (0, .86, .06), (.2, .06, .22), GOLD); fertig(n, "OpaKisteDeckel")
# Ende zwei: Baumhaus in vier Schritten, Ursprung Stammmitte am Boden. Balkon 9 m hoch, rundherum
BH = 9.0
n = neu(580)
for i in range(28):
    w = i * 360 / 28; d = P(w, 1); q = Vector((d.y, -d.x, 0)); brett(n, P(w, 6.5, BH), q, d, HOCH, (1.42, 3.4, .18), hell(HOLZ, random.uniform(.84, 1.15)))
for w in range(38, 338, 30): stange(n, P(w, 4.6, BH - 3.0), P(w, 7.7, BH - .1), .22, HOLZ2)   # vorne frei: da sind die Augen
for i in range(14): w = i * 360 / 14; stange(n, P(w, 7.95, BH), P(w, 7.95, BH + 1.15), .1, RINDE)
for h in (.55, 1.08): n.rohr([P(i * 12, 7.95, BH + h) for i in range(31)], [.05] * 31, 4, SEIL, False)
fertig(n, "BHaus0")


def huette(n, w, r, b, t, h, dach, wand):
    d = P(w, 1); q = Vector((d.y, -d.x, 0)); m = P(w, r, BH + .1)
    brett(n, m + HOCH * h / 2, q, d, HOCH, (b, t, h), wand)
    for i in range(int(b / .5)): brett(n, m + q * (-b / 2 + .25 + i * .5) + d * (t / 2 + .03) + HOCH * h / 2, q, d, HOCH, (.44, .06, h * .98), hell(wand, random.uniform(.85, 1.2)))
    for sg in (-1, 1): brett(n, m + q * sg * b * .28 + HOCH * (h + b * .2), q * 1.0 - HOCH * sg * .75, d, HOCH + q * sg * .75, (b * .78, t + .9, .16), hell(dach, 1 if sg > 0 else .85))
    for s in (1, -1):
        p = m + d * s * t / 2 + HOCH * h; e = [p - q * b / 2, p + q * b / 2, p + HOCH * b * .4]; n.tri(*(e if s > 0 else e[::-1]), hell(wand, .95))
    brett(n, m + q * b * .24 + d * (t / 2 + .07) + HOCH * h * .6, q, d, HOCH, (b * .24, .06, h * .3), WARM); brett(n, m - q * b * .2 + d * (t / 2 + .07) + HOCH * h * .4, q, d, HOCH, (b * .26, .08, h * .78), HOLZ2)


n = neu(581); huette(n, -38, 6.2, 3.6, 2.4, 2.3, ROT, lin('d79a55')); huette(n, 42, 6.2, 3.2, 2.4, 2.1, lin('3f8f8a'), lin('e2b06a')); fertig(n, "BHaus1")
n = neu(582); huette(n, 180, 6.2, 4.2, 2.6, 2.5, TUCH, lin('c98c4c'))
for w in (100, -100): n.kugel(P(w, 6.3, BH + 1.6), 1.5, 10, 6, bunt(lin('e2a860')), .05, 1, 1.05); n.kugel(P(w, 7.6, BH + 1.6), .5, 9, 3, DUNKEL, 0, 1, 1); stange(n, P(w, 7.6, BH + .85), P(w, 8.3, BH + .85), .06, HELLH)   # runde Nisthöhlen für die Tiere
fertig(n, "BHaus2")
n = neu(583)                             # Laternen, Wimpel, Schaukel, Rutsche
for i in range(20):
    w = i * 18; p = P(w, 7.95, BH - .35 + .2 * (i % 2)); kiste(n, p, (.26, .26, .34), WARM if i % 2 else glut(lin('ff8ab0'))); stange(n, p, p + HOCH * .5, .02, SEIL, 4)
for i in range(24): w = i * 15 + 7; p = P(w, 8.0, BH + 1.05); d = P(w, 1); q = Vector((d.y, -d.x, 0)); n.tri(p - q * .24, p + q * .24, p - HOCH * .5 + d * .05, [ROT, GOLD, BLAU, LAUB][i % 4]); n.tri(p + q * .24, p - q * .24, p - HOCH * .5 + d * .05, hell([ROT, GOLD, BLAU, LAUB][i % 4], .8))
for x in (-.5, .5): stange(n, P(70, 8.0, BH) + Vector((0, x, 0)), P(70, 8.0, .8) + Vector((0, x, 0)), .035, SEIL, 4)
kiste(n, P(70, 8.0, .8), (.45, 1.3, .1), HOLZ)
fertig(n, "BHaus3")
# Wendeltreppe zum Balkon: gleiche Zahlen wie in spaet_mega.gd (Treppe um den Stamm, r 5.6 bis 7.4)
TW0, TD, TS = 200.0, -250.0, 46
n = neu(584)
for i in range(TS):
    w = TW0 + TD * (i + .5) / TS; z = BH * (i + 1) / TS; d = P(w, 1); q = Vector((d.y, -d.x, 0)); brett(n, P(w, 7.0, z - .08), q, d, HOCH, (.95, 2.3, .16), hell(HOLZ, random.uniform(.85, 1.15)))
fertig(n, "BTreppe")
n = neu(585)                             # Blitz (Ursprung oben am Einschlag der Krone, 40 m hoch)
p = Vector((0, 0, 0)); a = 1.3
for i in range(8):
    q_ = p + Vector((random.uniform(-3.2, 3.2), random.uniform(-1, 1), 5)); n.viereck(p - Vector((a, 0, 0)) * .35, p + Vector((a, 0, 0)) * .35, q_ + Vector((a, 0, 0)) * .45, q_ - Vector((a, 0, 0)) * .45, glut(lin('f3ecff')))
    if i % 3 == 1: s = q_ + Vector((random.choice((-1, 1)) * 5, 0, -3.5)); n.tri(q_ - HOCH * .4, s, q_ + HOCH * .4, glut(lin('cdb4ff')))
    p = q_
fertig(n, "MBlitz")
n = neu(586)                             # Holzkranz aus Tropfen über der Kerbe: zeigt, wo es weitergeht (Pfeil aus Holz nach unten)
brett(n, (0, 0, 1.1), (1, 0, 0), (0, 1, 0), HOCH, (.5, .22, 1.2), GOLD); n.loft([[Vector((x, y, .55)) for x, y in ((-.75, -.12), (.75, -.12), (.75, .12), (-.75, .12))], [Vector((x * .02, y, -.35)) for x, y in ((-.75, -.12), (.75, -.12), (.75, .12), (-.75, .12))]][::-1], bunt(GOLD), True, True)
fertig(n, "MPfeil")

# ================================================================ Opas Spuren: bemooster Pfosten mit Brettchen und je ein altes Ding
n = neu(590)
n.rohr([(0, 0, -.2), (.04, 0, .8), (-.03, 0, 1.6)], [.17, .14, .12], 7, bunt(RINDE)); klumpen(n, (0, 0, .02), .42, MOOS, .45); klumpen(n, (.02, 0, 1.62), .2, MOOS, .5)
brett(n, (0, .16, 1.22), (1, 0, .06), (0, 1, 0), HOCH, (1.0, .08, .62), HELLH)
fertig(n, "OSpur")


def bild(name, seed, f):
    n = neu(seed); f(n); fertig(n, name)


Z = .22
def kind(n, x, z, c, h=.2): kiste(n, (x, Z, z), (.09, .03, h), c); n.klump((x, Z, z + h * .5 + .07), .06, DUNKEL, 1, .03)
def b0(n): kind(n, -.25, 1.15, ROT); kind(n, .25, 1.17, BLAU); n.rohr([(0, Z, 1.02), (0, Z, 1.2)], [.02, .015], 4, LAUB2); n.blatt((0, Z, 1.18), (.5, 0, .5), .16, .1, LAUB, .1, 0); n.blatt((0, Z, 1.18), (-.5, 0, .5), .16, .1, LAUB, .1, 0)
def b1(n): n.loft([n.ring((.75, .1, 0), .2, 9), n.ring((.75, .1, .38), .17, 9)], bunt(lin('4f8fb0'))); n.rohr([(.93, .1, .12), (1.18, .1, .42)], [.05, .035], 5, lin('4f8fb0')); n.rohr([(.6, .1, .3), (.42, .1, .28), (.45, .1, .1), (.58, .1, .08)], [.03] * 4, 4, lin('4f8fb0')); kiste(n, (0, Z, 1.2), (.24, .03, .22), BLAU); [n.klump((.2 + i * .07, Z, 1.22 - i * .05), .03, BLAU, 1.4, .05) for i in range(3)]
def b2(n):
    stange(n, (.7, 0, 0), (.7, 0, 2.6), .07, HOLZ)
    for i in range(11): kiste(n, (.78, .05, .3 + i * .21), (.2 if i % 5 else .36, .05, .035), ROT if i % 5 == 0 else DUNKEL)
    kind(n, -.2, 1.12, ROT, .16); n.rohr([(.15, Z, 1.0), (.15, Z, 1.42)], [.03, .02], 4, LAUB2); n.klump((.15, Z, 1.42), .1, LAUB, 1, .1)
def b3(n):
    for sg in (-1, 1): n.rohr([(0, Z, 1.03), (sg * .24, Z, 1.25), (sg * .18, Z, 1.42), (0, Z, 1.32)], [.025] * 4, 4, ROT)
    n.rohr([(-.75, 0, .0), (-.68, 0, .62)], [.05, .04], 5, HOLZ); brett(n, (-.64, 0, .66), (1, 0, .1), (0, 1, 0), HOCH, (.42, .1, .22), EISEN)
def b4(n):
    for sg in (-1, 1): n.rohr([(.6 + sg * .18, -.45, .06), (.6 + sg * .18, .35, .06), (.6 + sg * .18, .55, .3)], [.035] * 3, 5, ROT)
    for i in range(4): kiste(n, (.6, -.3 + i * .2, .22), (.5, .15, .05), HOLZ)
    for i in range(6): a = i * math.pi / 3; n.rohr([(-.1, Z, 1.22), (-.1 + math.cos(a) * .17, Z, 1.22 + math.sin(a) * .17)], [.02, .015], 4, glut(lin('dff4ff')))
    kind(n, .28, 1.15, BLAU)
for i, f in enumerate((b0, b1, b2, b3, b4)): bild("OSpur%d" % i, 591 + i, f)

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "letzte.glb"), list(out.values()))


def lage(name, *orte):
    a = []
    for o in orte:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.location = o[:3]
        k.rotation_mode = 'ZYX'; k.rotation_euler = tuple(math.radians(x) for x in o[3]) if len(o) > 3 else (0, 0, 0)
        if len(o) > 4: k.scale = o[4]
        a.append(k)
    return a


HOEHEN = [3.2, 4.4, 5.6, 6.8, 5.9, 4.7, 3.5]
GRUPPE = {
    "21": lage("BlumeBeet", (0, 0, 0)) + lage("BlumeBlatt", *[(*P(i * 45, 1.2, 1.7), (-62, 0, -i * 45)) for i in range(8)]) + lage("BlumeBlatt2", *[(*P(i * 60 + 20, .8, 1.8), (-32, 0, -i * 60 - 20)) for i in range(6)]) + lage("BlumeHerz", (0, 0, 1.7)),
    "22": lage("Kaefer", (0, 0, 0)) + lage("KaeferKopf", (0, 2.3, 1.45)) + lage("KaeferBein", *[(1.3, y, 1.25, (0, 0, w)) for y, w in ((1.3, 25), (0, 0), (-1.4, -28))], *[(-1.3, y, 1.25, (0, 0, 180 - w)) for y, w in ((1.3, 25), (0, 0), (-1.4, -28))]),
    "123": lage("SchmiedePlatz", (0, 0, 0)) + lage("Esse", (0, -1.8, 0)) + lage("SternAmboss", (0, 2.2, 0)) + lage("SternBrocken", (0, 2.2, 2.0)),
    "24": lage("OrgelFuss", (0, 0, 0)) + lage("OrgelRohr", *[(-2.7 + i * .9, -1.6, 1.5, (0, 0, 0), (1, 1, h)) for i, h in enumerate(HOEHEN)]),
    "25": lage("MMStamm", (0, 0, 0)) + lage("MMWurzel", *[(0, 0, 0, (0, 0, -36 - 72 * i)) for i in range(5)]) + lage("BHaus0", (0, 0, 0)) + lage("BHaus1", (0, 0, 0)) + lage("BHaus3", (0, 0, 0)),
}
BLICKE = {"21": (.4, 1.4, 1.0), "22": (1.2, 1.4, .7), "123": (.5, 1.6, .5), "24": (.4, 1.6, .5), "25": (.4, 1.6, .25)}
if "--ohne" not in sys.argv:
    for z, objs in GRUPPE.items():
        ziel = os.path.join(D, "..", "icons", "sz_%s.png" % z)
        render_icon(ziel, objs, 512, cam_dir=BLICKE[z])
        subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((256, 256), Image.LANCZOS).save(sys.argv[1])", ziel])
if len(sys.argv) > 1 and not sys.argv[1].startswith("--"):
    for nm in sys.argv[2:]: render_icon(os.path.join(sys.argv[1], nm + ".png"), [out[nm]], 380, cam_dir=(.6, 1.6, .55))
