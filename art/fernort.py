# Runde 210: fünf Entdeckungen für die langen Strecken im Wald (fernort.gd und fern_*.gd) -> models/fernort.glb, icons/sz_fern<Zone>.png
# 12 Momo im Eis, 16 Popcorn-Vulkan, 19 Niesepilz Hatschi, 20 Wolkenschafe, 21 Falt-Kranich
# Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/fernort.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0))
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('e0473c'); GOLD = lin('ffc93c')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); SEIL = lin('d9bf86'); GRAU = lin('9a978c'); GRAU2 = lin('6f6e69')


def auge(n, m, r, vorn=Y, farbe=DUNKEL):
    n.kugel(m, r, 9, 5, WEISS); q = Vector(m) + vorn * r * .72; n.kugel(q, r * .55, 8, 5, farbe); n.kugel(q + vorn * r * .36 + Vector((r * .15, 0, r * .22)), r * .17, 5, 3, glut(WEISS))


# ---------------------------------------------------------------- 12 Mammutkind Momo
F1, F2 = lin('8a5232'), lin('6d3d26'); FELL = bunt(F1, F2, lin('9c6240'))
n = neu(120)                                         # Leib auf vier dicken Beinen
for sx in (-1, 1):
    for y in (-1.15, .85):
        n.loft([n.ring((sx * .68, y, z), r, 8, .2) for z, r in ((0, .42), (.12, .44), (.7, .38), (1.35, .46))], lambda p: hell(F2, .8 if p.z < .15 else 1.0))
        for w in (-35, 0, 35): p = P(w, .4); n.klump((sx * .68 + p.x, y + p.y, .1), .12, CREME, .8)
n.loft([n.ring((0, y, z), lambda i, r=r: r * (1 + .07 * (i % 2)), 12, 0, Y) for y, z, r in ((-1.95, 1.7, .3), (-1.75, 1.75, .85), (-.9, 1.9, 1.12), (.1, 2.05, 1.22), (.95, 2.1, 1.05), (1.35, 2.1, .7))], FELL, True, True)
for i in range(26):                                  # Zotteln unten am Bauch
    s = -1 if i % 2 else 1; y = -1.6 + 2.7 * (i // 2) / 12
    n.blatt((s * 1.02, y, 1.75 - .1 * (i % 3)), (s * .18, .1, -1), .85, .42, hell(random.choice((F1, F2)), 1), .15, .2, 2)
for i in range(9): n.blatt((random.uniform(-.4, .4), -.9 + .25 * i, 3.05), (random.uniform(-.5, .5), -.7, .7), .55, .34, FELL(0), .2, .9, 2)
n.rohr([(0, -1.9, 1.85), (0, -2.2, 1.6), (0, -2.25, 1.15)], [.1, .07, .06], 6, F2); n.klump((0, -2.25, 1.02), .16, F2, 1.3)
fertig(n, "MomoLeib")
n = neu(121)                                         # Kopf, Drehpunkt im Nacken
n.loft([n.ring((0, y, z), r, 12, 0, (0, 1, d)) for y, z, r, d in ((-.2, .1, .55, .1), (.2, .25, .88, .1), (.7, .28, .92, 0), (1.15, .15, .7, -.2), (1.4, .0, .4, -.4))], FELL, True, True)
n.loft([n.ring((0, .45, z), r, 9) for z, r in ((.8, .72), (1.2, .6), (1.55, .3))], FELL)
for i in range(9): w = i * 40; n.blatt((P(w, .2) + Vector((0, .45, 1.45))), P(w, 1, .9), .6, .3, FELL(0), .2, .9, 2)
for s in (-1, 1):
    auge(n, (s * .52, 1.12, .42), .2, Vector((s * .25, .97, 0)))
    n.rohr([(s * .45, 1.2, -.18), (s * .62, 1.7, -.42), (s * .62, 2.15, -.32), (s * .45, 2.4, .02)], [.13, .12, .09, .02], 7, lambda *_: hell(CREME, random.uniform(.9, 1.05)))
    n.klump((s * .74, 1.0, .05), .13, lin('e58a78'), .7)
fertig(n, "MomoKopf")
n = neu(122); n.loft([[Vector((x * .95, y * .1 + .02, z)) for x, z in ((0, .35), (.55, .4), (.95, .1), (.9, -.45), (.45, -.8), (.08, -.4))] for y in (-.6, .6)], FELL, True, True); fertig(n, "MomoOhr")
for i, (r1, r2) in enumerate(((.27, .22), (.22, .18), (.18, .15))):   # drei Glieder vom Rüssel, hängen nach unten
    n = neu(123 + i); n.kugel((0, 0, 0), r1, 9, 5, F1); n.rohr([(0, 0, 0), (0, 0, -.32), (0, 0, -.62)], [r1, (r1 + r2) / 2, r2], 9, FELL)
    if i == 2: n.klump((0, .02, -.64), .19, lin('e58a78'), .6)
    fertig(n, "MomoRuessel%d" % i)
EIS = lin('9fdcf5')
for i in range(6):                                   # Eisblock aus sechs Stücken: vorne, Mitte, hinten, unten und oben
    n = neu(130 + i); y0 = (-2.7, -.75, 1.05)[i % 3]; y1 = (-.85, .95, 3.35)[i % 3]; o = i > 2; z0, z1 = (2.1, 4.2) if o else (0, 2.05)
    def lage(z, b, e, ry): return [Vector((x * b * random.uniform(.93, 1.05), y0 + (y1 - y0) * (.5 + y * .5) + random.uniform(-.08, .08) - y * ry, z + random.uniform(-.06, .06) * e)) for x, y in ((-1, -.9), (-.7, -1), (.7, -1), (1, -.9), (1, .9), (.7, 1), (-.7, 1), (-1, .9))]
    n.loft([lage(z0, 1.85 if not o else 1.75, 0, 0), lage((z0 + z1) / 2, 1.8, 1, .03), lage(z1, 1.75 if not o else 1.2, 1, .05 if not o else .25)], lambda *_: hell(EIS, random.uniform(.8, 1.25)), True, True)
    fertig(n, "MomoEis%d" % i)
n = neu(140)                                         # Boden: Schneerand und Pfütze
scheibe(n, .05, 3.2, 18, lin('6fc3e0')); scheibe(n, .07, 2.3, 14, lin('8fd8ee'))
for i in range(20): p = P(i * 18, 3.25 + .25 * (i % 2)); n.klump((p.x, p.y, .1), random.uniform(.3, .5), bunt(WEISS, lin('dff2fb')), .55)
for i in range(6): p = P(30 + i * 58, 3.9); kristall(n, p, (p.x * .08, p.y * .08, 1), random.uniform(.6, 1.1), .16, lin('a9e4fa'), lin('e8fbff'))
fertig(n, "MomoBoden")

# ---------------------------------------------------------------- 16 Popcorn-Vulkan
n = neu(160); L1, L2 = lin('5a3a34'), lin('43292a')
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .1 * ((i * 7) % 3 - 1)), 14, .1 * z) for z, r in ((0, 3.0), (.5, 2.55), (1.3, 1.9), (2.1, 1.35), (2.6, 1.12), (2.62, .85), (2.2, .72))], lambda *_: hell(random.choice((L1, L2)), random.uniform(.85, 1.2)), False)
scheibe(n, 2.25, .78, 12, glut(lin('ff9a2e')))
for i in range(9):                                    # glühende Rinnen
    w = i * 40 + 8; a = [P(w + d, r + .07, z) for d, r, z in ((0, 1.12, 2.62), (5, 1.42, 2.1), (-3, 1.95, 1.35), (4, 2.6, .6))][: 3 + i % 2]
    n.rohr(a, [.13, .1, .08, .04][: len(a)], 5, glut(lin('ff7a22') if i % 2 else lin('ffb03a')))
for i in range(12): p = P(i * 30 + 10, 3.1); n.klump((p.x, p.y, .12), random.uniform(.2, .42), bunt(L1, L2), .7)
for s in (-1, 1): auge(n, (s * .52, 1.88, 1.42), .27, Vector((0, .95, .3)))                # ein freundliches Gesicht
n.rohr([P(w, r, z) for w, r, z in ((-16, 2.22, .98), (-8, 2.36, .82), (0, 2.42, .77), (8, 2.36, .82), (16, 2.22, .98))], [.06, .08, .09, .08, .06], 6, DUNKEL)
fertig(n, "PopVulkan")
MAIS, MAIS2 = lin('ffd23f'), lin('f5b322'); BLATT = lin('6fae3a')
def kolben(n, m, d, g=1.0):
    m = Vector(m); d = Vector(d).normalized()
    n.rohr([m + d * t * g for t in (0, .12, .5, .85, 1.02)], [r * g for r in (.13, .21, .22, .15, .03)], 9, lambda *_: hell(random.choice((MAIS, MAIS2)), random.uniform(.9, 1.15)))
    q = d.orthogonal().normalized()
    for i in range(4): n.blatt(m, d + Matrix.Rotation(i * TAU / 4, 3, d) @ q * .45, .75 * g, .26 * g, BLATT, .25, .1, 2)
n = neu(161); kolben(n, (0, 0, -.5), (0, 0, 1)); fertig(n, "PopKolben")
n = neu(162)                                         # Korb voller Mais
n.loft([n.ring((0, 0, z), r, 12) for z, r in ((0, .62), (.3, .74), (.62, .84), (.7, .88), (.7, .78), (.45, .7))], lambda p: hell(SEIL, 1.1 if int(p.z * 9) % 2 else .8), True)
for i in range(7): p = P(i * 51, .4 if i else 0); kolben(n, (p.x, p.y, .3), (p.x * .6, p.y * .6, 1), .95)
fertig(n, "PopKorb")
for k in range(2):
    n = neu(163 + k); PC = bunt(WEISS, CREME, lin('ffe9a8'))
    n.klump((0, 0, .3), .3, PC, 1, .1)
    for i in range(6 + k): p = P(i * 60 + k * 25, .3, .3 + .16 * (-1) ** i); n.klump(p, .24, PC, 1, .12)
    n.klump((0, 0, .02 if k else .6), .17, lin('e8a63a'))
    fertig(n, "Popcorn%d" % k)

# ---------------------------------------------------------------- 19 Niesepilz Hatschi
n = neu(190); ST = lin('efe3d0'); ST2 = lin('d8c6b4')
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .04 * (i % 2)), 14) for z, r in ((0, 1.55), (.25, 1.4), (1.2, 1.18), (2.2, 1.1), (2.9, 1.0), (3.3, .95))], lambda *_: hell(random.choice((ST, ST2)), random.uniform(.95, 1.06)))
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .06 * (i % 2)), 16) for z, r in ((2.95, 1.0), (2.75, 1.75), (2.85, 1.75), (3.08, 1.0))], ST2)     # Kragen
for s in (-1, 1):
    n.klump((s * .78, .98, 1.35), .2, lin('f29a9a'), .6)
    n.rohr([(s * 1.1, .15, 1.5), (s * 1.75, .55, 1.25), (s * 1.95, 1.0, 1.55)], [.2, .17, .2], 7, ST)                                            # Ärmchen
fertig(n, "HatschiStiel")
n = neu(191); H1, H2 = lin('6a4fd0'), lin('8a63e8')
n.loft([n.ring((0, 0, z), r, 18, .1) for z, r in ((0, 1.0), (-.25, 2.7), (-.05, 3.05), (.55, 2.85), (1.25, 2.15), (1.75, 1.2), (1.95, .3))], lambda p: hell(lin('d9b8f0') if p.z < -.08 else random.choice((H1, H2)), random.uniform(.92, 1.1)))
for i in range(15):
    w = i * 137.5; t = .25 + .7 * i / 15; r = 2.95 * math.cos(t * 1.25); z = .2 + 1.65 * math.sin(t * 1.25)
    q = P(w, r, z); d = P(w, math.cos(t * 1.3), math.sin(t * 1.3)).normalized(); s = random.uniform(.2, .42)
    n.loft([n.ring(q + d * a, s * b, 8, 0, d) for a, b in ((-.12, 1), (.06, .95), (.1, .5))], glut(random.choice((lin('6ff0ff'), lin('b8ff8a'), lin('ffd0ff')))))
fertig(n, "HatschiHut")
n = neu(192); n.kugel((0, .2, 0), .34, 10, 6, lin('ff7f8f'), 0, 1, .9); n.kugel((-.12, .5, -.06), .07, 6, 3, lin('9a3a4c')); n.kugel((.12, .5, -.06), .07, 6, 3, lin('9a3a4c')); fertig(n, "HatschiNase")
n = neu(193); n.kugel((0, 0, 0), .24, 10, 6, WEISS); n.kugel((0, .17, 0), .13, 8, 5, lin('4a2f8a')); n.kugel((.03, .28, .05), .04, 5, 3, glut(WEISS)); fertig(n, "HatschiAuge")
n = neu(194); n.kugel((0, 0, 0), .27, 10, 5, ST2, .5, 1.0); fertig(n, "HatschiLid")
n = neu(195); n.kugel((0, 0, 0), .3, 10, 5, DUNKEL, 0, 1, 1); n.kugel((0, .14, -.12), .17, 8, 4, lin('e05a6a')); fertig(n, "HatschiMund")
for k, (a, b) in enumerate(((lin('5a5870'), lin('6d6b85')), (glut(lin('7df2ff')), glut(lin('ff9df0'))))):  # Lampe aus, Lampe an
    n = neu(196); n.loft([n.ring((0, 0, z), r, 8) for z, r in ((0, .2), (.5, .13), (.8, .12))], ST2)
    n.loft([n.ring((0, 0, z), r, 11) for z, r in ((.75, .15), (.68, .5), (.78, .55), (1.0, .42), (1.18, .08))], a)
    for i in range(6): p = P(i * 60, .4, 1.0); n.klump(p, .08, b)
    fertig(n, "HatschiLampe%d" % k)
n = neu(198)                                         # Moosboden mit Taschentüchern
for i in range(16): p = P(i * 22.5, 2.0 + .3 * (i % 3)); n.klump((p.x, p.y, .02), .42, bunt(lin('4f7d5a'), lin('3f6a5a')), .4)
for w, r in ((55, 2.9), (-70, 3.0), (120, 2.6)): p = P(w, r); n.klump((p.x, p.y, .12), .24, bunt(WEISS, lin('eef4ff')), .7, .35)
fertig(n, "HatschiBoden")

# ---------------------------------------------------------------- 20 Wolkenschafe
W1, W2 = lin('ffffff'), lin('dfeaf6')
n = neu(200)
for m, r in (((0, -.25, .95), .55), ((0, .25, 1.0), .52), ((.33, 0, 1.0), .42), ((-.33, 0, 1.0), .42), ((0, 0, 1.3), .45), ((0, -.65, 1.0), .33), ((.2, -.4, 1.25), .32), ((-.2, .35, 1.3), .32)): n.klump(m, r, bunt(W1, W2, a=.96, b=1.04), .9, .08)
for sx in (-1, 1):
    for y in (-.4, .35): stange(n, (sx * .24, y, .08), (sx * .24, y, .6), .08, DUNKEL, 6)
n.kugel((0, .85, 1.2), .3, 9, 5, lin('57506a'), 0, 1, 1.1); n.klump((0, .78, 1.55), .24, W1, .8)
for s in (-1, 1): auge(n, (s * .16, 1.08, 1.28), .09); n.blatt((s * .25, .8, 1.35), (s, 0, -.25), .42, .2, lin('57506a'), .2, .2, 1)
n.klump((0, 1.13, 1.1), .06, lin('f3a0ac'))
fertig(n, "Wolkenschaf")
n = neu(201); n.klump((0, 0, 0), .11, GOLD); n.rohr([(0, 0, .1), (0, 0, .16)], [.05, .05], 6, HOLZ2); fertig(n, "SchafGlocke")
n = neu(202)                                         # Gehege: vorne offen (Öffnung nach +Y)
rand = [P(w, 2.6) for w in range(45, 316, 27)]
for i, p in enumerate(rand):
    n.loft([n.ring((p.x, p.y, z), r, 7) for z, r in ((0, .13), (1.05, .11), (1.2, .02))], lambda *_: hell(HOLZ, random.uniform(.85, 1.15)))
    if i:
        q = rand[i - 1]
        for z in (.4, .82): d = p - q; brett(n, (p + q) / 2 + HOCH * z, d, HOCH, (d.length, .15, .07), hell(lin('b98654'), random.uniform(.9, 1.1)))
for i in range(12): p = P(i * 30, 2.0 * random.random()); n.klump((p.x, p.y, .03), .4, bunt(lin('d9c46a'), lin('e6d58a')), .3)
for s in (-1, 1):                                    # Torbogen
    p = P(s * 38, 2.6); stange(n, p, p + HOCH * 2.7, .13, HOLZ, 8)
a, b = P(-38, 2.6), P(38, 2.6); brett(n, (a + b) / 2 + HOCH * 2.6, X, HOCH, ((b - a).length + .7, .24, .2), HOLZ2)
for x in (-.75, 0, .75): n.klump(((a.x + b.x) / 2 + x, a.y, 2.95), .27, bunt(W1, W2, a=.96, b=1.04), .8)
fertig(n, "SchafGehege")
n = neu(203); stange(n, (0, 0, 0), (0, 0, 1.35), .07, HOLZ, 6); brett(n, (0, .06, 1.2), X, HOCH, (1.5, .75, .08), lin('e8cf98')); fertig(n, "SchafSchild")

# ---------------------------------------------------------------- 21 Falt-Kranich
PA, PB = lin('ffffff'), lin('ff8fb0'); PM = lin('f2576f'); PB2 = lin('e0355f')  # Unterseite des fertigen Kranichs: kräftiger, sonst verschwindet er im rosa Nebel
def papier(n, pts, z=0.0, f=PA, u=PB, muster=True):
    """dünnes Blatt aus Punkten (x, y, z), oben f, unten u, mit roten Tupfen"""
    v = [Vector((p[0], p[1], (p[2] if len(p) > 2 else 0) + z)) for p in pts]; m = sum(v, Vector()) / len(v)
    for a, b in zip(v, v[1:] + v[:1]): n.tri(m, a, b, f); n.tri(m - HOCH * .02, b - HOCH * .02, a - HOCH * .02, u)
    if muster:
        for t in (.35, .68):
            for q in v: c = m.lerp(q, t) + HOCH * .012; e = (q - m).normalized() * .1; g = Vector((-e.y, e.x, 0)); n.viereck(c - e, c + g, c + e, c - g, PM)
n = neu(210)                                         # runder Stein, zwei Pfosten mit Leine
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .03 * (i % 2)), 18) for z, r in ((0, 2.75), (.3, 2.7), (.42, 2.5))], lambda *_: hell(GRAU, random.uniform(.9, 1.1)))
scheibe(n, .43, 2.05, 18, hell(GRAU, 1.15))
for i in range(11): p = P(i * 33, 3.0); n.klump((p.x, p.y, .05), .22, bunt(lin('ffb7cf'), lin('7fae5a')), .5)
for s in (-1, 1): stange(n, (s * 2.6, -2.2, 0), (s * 2.6, -2.2, 3.3), .12, lin('c9463f'), 8); n.klump((s * 2.6, -2.2, 3.4), .19, GOLD)
n.rohr([(x * .52, -2.2, 3.15 - .5 * (1 - (x / 5) ** 2)) for x in range(-5, 6)], [.025] * 11, 4, SEIL)
fertig(n, "FaltPlatz")
n = neu(211); papier(n, [(-1.5, -1.5), (1.5, -1.5), (1.5, 1.5), (-1.5, 1.5)]); fertig(n, "Falt0")
n = neu(212); papier(n, [(-1.7, -.6), (1.7, -.6), (0, 1.3)], 0); papier(n, [(-1.6, -.55), (1.6, -.55), (0, 1.2, .1)], .1); fertig(n, "Falt1")
n = neu(213); papier(n, [(0, -1.1), (1.1, 0), (0, 1.1), (-1.1, 0)]); papier(n, [(0, -1.0), (1.0, 0, .12), (0, 1.0), (-1.0, 0, .12)], .08); fertig(n, "Falt2")
n = neu(214); papier(n, [(0, -1.5), (.55, .3, .16), (0, 1.0), (-.55, .3, .16)]); papier(n, [(0, -1.45), (.45, .3, .3), (0, .95), (-.45, .3, .3)], .1); fertig(n, "Falt3")
n = neu(215); papier(n, [(0, -1.5, .5), (.4, 0, .2), (0, .5), (-.4, 0, .2)]); papier(n, [(-.3, .1, .25), (.3, .1, .25), (.12, 1.3, 1.1), (-.12, 1.3, 1.1)]); papier(n, [(0, -.6), (.5, .1, .5), (0, .6, .1), (-.5, .1, .5)], .12); fertig(n, "Falt4")
n = neu(216)                                         # fertiger Kranich: Leib, Hals, Schwanz
o, ul, ur, h = Vector((0, 0, .75)), Vector((-.42, 0, .2)), Vector((.42, 0, .2)), Vector((0, 0, -.05))
v, hi = Vector((0, .95, .1)), Vector((0, -.95, .1))
for a, b, c, f in ((o, v, ur, PA), (o, ul, v, PA), (o, ur, hi, PA), (o, hi, ul, PA), (h, ur, v, PB2), (h, v, ul, PB2), (h, hi, ur, PB2), (h, ul, hi, PB2)): n.tri(a, b, c, f)
def spitz(a, b, br, f): a, b = Vector(a), Vector(b); g = X * br; k = HOCH * br * .8; n.tri(a - g, b, a + k, f); n.tri(a + k, b, a + g, f); n.tri(a - g, a + g, b, PB2)
spitz((0, .75, .12), (0, 1.75, 1.35), .17, PA); spitz((0, 1.68, 1.22), (0, 2.3, 1.05), .1, PM); spitz((0, -.75, .12), (0, -2.1, 1.0), .2, PA)
for s in (-1, 1): n.kugel((s * .06, 1.86, 1.27), .045, 5, 3, DUNKEL)
for y in (-.4, .0, .4): n.klump((0, y, .74 - abs(y) * .5), .07, PM)
fertig(n, "KranichLeib")
n = neu(217)                                         # rechter Flügel, Drehpunkt am Leib
a, b, c, d = Vector((0, .55, 0)), Vector((0, -.55, 0)), Vector((2.5, -.35, .1)), Vector((1.2, .55, .06))
for p, q, r in ((a, b, d), (b, c, d)): n.tri(p, q, r, PA); n.tri(p - HOCH * .02, r - HOCH * .02, q - HOCH * .02, PB2)
for t in (.3, .5, .7): m = Vector((2.5 * t, -.1, .1)); e = Vector((.1, 0, 0)); g = Vector((0, .1, 0)); n.viereck(m - e, m - g, m + e, m + g, PM)
fertig(n, "KranichFluegel")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "fernort.glb"), list(out.values()))
S = lambda f: Matrix.Scale(f, 4)
KOPF = T((0, 1.15, 2.45))
def russel(): return [("MomoRuessel0", KOPF @ T((0, 1.4, -.1)) @ R(.5, 4, 'X')), ("MomoRuessel1", KOPF @ T((0, 1.68, -.62)) @ R(.9, 4, 'X')), ("MomoRuessel2", KOPF @ T((0, 2.15, -1.0)) @ R(1.9, 4, 'X'))]
BILD = {
    12: [("MomoLeib", EINS), ("MomoKopf", KOPF), ("MomoOhr", KOPF @ T((.75, .25, .4))), ("MomoOhr", KOPF @ T((-.75, .25, .4)) @ R(math.pi, 4, 'Z')), ("MomoBoden", EINS)] + russel(),
    16: [("PopVulkan", EINS), ("Popcorn0", T((.3, 0, 3.0)) @ S(1.6)), ("Popcorn1", T((-1.2, .4, 3.7)) @ S(1.5)), ("Popcorn0", T((1.5, .2, 4.0)) @ S(1.5)), ("PopKorb", T((2.9, 1.9, 0)))],
    19: [("HatschiStiel", EINS), ("HatschiHut", T((0, 0, 3.2))), ("HatschiNase", T((0, 1.05, 1.62))), ("HatschiAuge", T((.4, .98, 2.15))), ("HatschiAuge", T((-.4, .98, 2.15))), ("HatschiMund", T((0, 1.02, .95))), ("HatschiBoden", EINS), ("HatschiLampe1", T((2.8, 1.2, 0))), ("HatschiLampe1", T((-2.8, 1.0, 0)))],
    20: [("SchafGehege", T((0, -3, 0))), ("Wolkenschaf", T((-1.0, .3, 0)) @ R(-.3, 4, 'Z')), ("Wolkenschaf", T((1.0, .8, .3)) @ R(.4, 4, 'Z')), ("Wolkenschaf", T((0, -2.7, 0)))],
    21: [("KranichLeib", T((0, 0, 1.2))), ("KranichFluegel", T((.05, 0, 1.8)) @ R(-.5, 4, 'Y')), ("KranichFluegel", T((-.05, 0, 1.8)) @ R(.5, 4, 'Y') @ R(math.pi, 4, 'Z')), ("FaltPlatz", T((0, 0, -.4)))],
}
for z, teile in BILD.items():
    objs = []
    for name, xf in teile:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    if len(sys.argv) > 1:
        render_icon(os.path.join(sys.argv[1], "fern%d.png" % z), objs, 560, cam_dir=(.7, 1.6, .55))
        continue
    p = os.path.join(D, "..", "icons", "sz_fern%d.png" % z)
    render_icon(p, objs, 480, cam_dir=(.6, 1.6, .5))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
