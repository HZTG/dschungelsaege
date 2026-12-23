# zonen183, Zone 16: Geysir-Floß (spaet_geysir.gd) -> models/geysir.glb, icons/sz_16.png.
# Krater mit Rampe, Floß aus Glutholz mit Geländer und Dampfpfeife, Wassersäule (1 m hoch, das Spiel zieht sie lang), Ofen mit Rohr, Druckuhr.
from kit183 import *

FELS = lin('6b4a45'); FELS2 = lin('543a39'); FELS3 = lin('86594c'); GLUT = lin('ff7a2a'); GLUT2 = lin('ffb347'); HOLZ = lin('9a5a3a'); HOLZ2 = lin('7c4530'); HELL = lin('dba06a'); SEIL = lin('e0c48a')
WASSER = lin('45c4d8'); WASSER2 = lin('8be6ec'); SCHAUM = lin('f2fdff'); EISEN = lin('7c8590'); EISEN2 = lin('596069'); GOLD = lin('f0b93e'); GOLD2 = lin('c98f2a'); CREME = lin('f6e7c4'); ROT = lin('cf4a35'); DUNKEL = lin('241a1c'); GRUEN = lin('6fae52')
X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))

# ---- Krater: Rand innen r 3.2, Höhe 1.0; vorne Rampe; glühende Risse
n = neu(1)
K = 26
def kr(r, h, wild): return [P(i * 360 / K, r + random.Random(i * 13 + int(r * 10)).uniform(-wild, wild), h + random.Random(i * 7 + int(r * 10)).uniform(-wild, wild) * .5 - (.45 if (i in (0, 1, 2, K - 1, K - 2)) and 4.5 < r < 6 else 0)) for i in range(K)][::-1]
n.loft([kr(6.4, -.05, .5), kr(5.2, .55, .3), kr(4.2, .98, .06), kr(3.3, 1.0, .02), kr(3.15, .1, .02)], lambda p: hell(random.choice((FELS, FELS2, FELS3)), random.uniform(.88, 1.15)), False)
n.loft([[P(i * 360 / K, r, .55) for i in range(K)][::-1] for r in (3.3, 1.6)], bunt(WASSER, a=.9), False); n.loft([[P(i * 360 / K, r, .55) for i in range(K)][::-1] for r in (1.6, .8)], bunt(WASSER2), True)
for i in range(15):           # Risse: Glut-Bänder am Hang
    w = 40 + i * 20; a = P(w, 4.5, .95); b = P(w + random.uniform(-6, 6), 5.3, .58); c = P(w + random.uniform(-9, 9), 6.5, .08)
    for p, q, r0, r1 in ((a, b, .07, .13), (b, c, .13, .05)): n.rohr([p, q], [r0, r1], 4, glut(random.choice((GLUT, GLUT2))), False)
for i in range(16):           # Basalt-Säulen und Brocken um den Krater, vorne frei
    w = 38 + i * 19; h = random.uniform(.7, 2.4) if i % 3 else random.uniform(2.6, 4.2); r = random.uniform(7.6, 8.6); m = P(w, r)
    if i in (0, 1, 14, 15): h = .7
    for j in range(3):
        q = m + Vector((random.uniform(-.7, .7), random.uniform(-.7, .7), 0)); hh = h * random.uniform(.6, 1.0)
        n.loft([n.ring(q + HOCH * zz, .5, 6, .3) for zz in (-.1, hh)], hell(random.choice((FELS, FELS2)), random.uniform(.85, 1.15)), False); n.loft([n.ring(q + HOCH * hh, .5, 6, .3)], hell(FELS3, 1.15), True)
for i in range(7):            # Rampe vorne: Bretter von y 7.4 (Boden) bis y 3.35 (Rand)
    t = i / 6; brett(n, (random.uniform(-.06, .06), 7.4 - t * 3.8, .1 + t * .97), X, (0, -3.8, .97), (2.5, .6, .14), hell((HELL, HOLZ)[i % 2], random.uniform(.9, 1.08)))
for s in (-1, 1):
    n.rohr([(s * 1.05, 7.3, .0), (s * 1.05, 3.5, 1.0)], [.14, .14], 6, HOLZ2)
    for y, z in ((7.2, 0), (5.4, .5), (3.8, .9)): stange(n, (s * 1.45, y, z - .1), (s * 1.45, y, z + 1.15), .1, HOLZ2, 6)
    n.rohr([(s * 1.45, 7.2, 1.05), (s * 1.45, 6.3, 1.1), (s * 1.45, 5.4, 1.55), (s * 1.45, 4.6, 1.65), (s * 1.45, 3.8, 1.95)], [.05] * 5, 5, SEIL)
fertig(n, "Krater")

# ---- Floß: Ursprung Mitte Deck (Oberkante z 0), r 2.9
n = neu(2)
for i in range(11):
    x = -2.6 + i * .52; l = math.sqrt(max(.5, 2.95 ** 2 - x * x))
    n.rohr([(x, -l, -.27), (x, l, -.27)], [.27, .27], 8, bunt(HOLZ if i % 2 else HOLZ2)); 
    for s in (-1, 1): n.loft([n.ring((x, s * (l + .01), -.27), r, 8, 0, (0, s, 0)) for r in (.26, .14)], hell(HELL, 1.05), True)
for y in (-1.5, 1.5): brett(n, (0, y, -.5), X, Y, (5.2, .4, .16), HOLZ2)
for i in range(1, 12):        # Geländer, vorne (i = 0) offen
    a = P(i * 30, 2.72); stange(n, a, a + HOCH * 1.12, .1, HOLZ2, 6); n.klump(a + HOCH * 1.18, .15, ROT if i % 2 else GOLD, 1, .05)
for z in (.55, 1.02):
    for i in range(1, 11): n.rohr([P(i * 30, 2.72, z), P(i * 30 + 15, 2.68, z - .07), P(i * 30 + 30, 2.72, z)], [.05] * 3, 5, SEIL)
stange(n, (0, 0, 0), (0, 0, 2.3), .14, HOLZ2, 7)      # Mast mit Dampfpfeife
n.rohr([(0, .2, .1), (0, .2, 2.0), (0, .1, 2.35)], [.07, .07, .07], 6, EISEN)
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((2.3, .2), (2.42, .24), (2.5, .2), (2.55, .27), (3.0, .27), (3.1, .16), (3.2, .02))], bunt(GOLD, GOLD2, a=.95)); n.loft([n.ring((0, 0, z), .28, 9) for z in (2.62, 2.7)], DUNKEL)
stange(n, (0, .3, 2.75), (.0, .75, 2.85), .05, GOLD2, 5); stange(n, (0, .74, 2.85), (0, .74, 1.5), .035, SEIL, 5); n.klump((0, .74, 1.45), .13, ROT, 1, .05)
for s in (-1, 1): n.rohr([P(s * 118, 1.9, .05), P(s * 118 + 1, 1.9, .5)], [.42, .42], 9, bunt(HOLZ)); n.loft([n.ring(P(s * 118, 1.9, .51), .4, 9)], HELL, True)      # zwei Hocker
fertig(n, "Floss")
n = neu(3)                    # Riegel vorne, Gelenk am linken Pfosten, reicht nach +X (2.8 m)
stange(n, (0, 0, 0), (2.8, 0, 0), .1, ROT, 6)
for i in range(3): stange(n, (.45 + i * .8, 0, 0), (.8 + i * .8, 0, 0), .105, CREME, 6)
fertig(n, "Riegel")

# ---- Wassersäule, 1 m hoch, Ursprung unten; Schaumkranz
n = neu(4)
k = 18
def ws(r, h, d): return [Vector((math.cos((i + d) / k * TAU) * r * (1.14 if i % 3 == 0 else .92 if i % 3 == 1 else 1.0), math.sin((i + d) / k * TAU) * r * (1.14 if i % 3 == 0 else .92 if i % 3 == 1 else 1.0), h)) for i in range(k)]
ringe = [ws(2.2, 0, 0), ws(1.7, .12, .7), ws(1.5, .5, 2.2), ws(1.65, .88, 3.6), ws(2.1, 1.0, 4.4)]
for a, b in zip(ringe, ringe[1:]):
    for i in range(k):
        j = (i + 1) % k; c = (SCHAUM, WASSER2, WASSER, WASSER2, WASSER, WASSER)[i % 6]; n.viereck(a[i], a[j], b[j], b[i], hell(c, random.uniform(.95, 1.1)))
fertig(n, "Saeule")
n = neu(5)
for ring, (r, m) in enumerate(((2.3, 13), (1.4, 8))):
    for i in range(m): n.klump(P(i * 360 / m, r + random.uniform(-.2, .3), random.uniform(-.3, .25)), random.uniform(.5, .85), hell(random.choice((SCHAUM, SCHAUM, WASSER2)), random.uniform(.95, 1.05)), .8)
fertig(n, "Schaum")

# ---- Ofen: Maul nach vorn (+Y), Rohr nach hinten zum Krater, Schornstein, Holzstapel daneben
n = neu(6)
n.loft([[Vector((math.cos(i / 12 * TAU) * r * 1.15, math.sin(i / 12 * TAU) * r - .1, z)) for i in range(12)] for z, r in ((0, 1.35), (1.0, 1.4), (1.9, 1.15), (2.5, .6))], bunt(FELS, FELS2, FELS3), True)
n.loft([[Vector((math.cos(i / 10 * TAU) * r, y, .95 + math.sin(i / 10 * TAU) * r)) for i in range(10)][::-1] for y, r in ((1.0, .95), (1.55, .9), (1.5, .68))], bunt(EISEN, EISEN2), False)
n.loft([[Vector((math.cos(i / 10 * TAU) * r, 1.46, .95 + math.sin(i / 10 * TAU) * r)) for i in range(10)][::-1] for r in (.7, .35)], glut(GLUT), False); n.loft([[Vector((math.cos(i / 10 * TAU) * .36, 1.46, .95 + math.sin(i / 10 * TAU) * .36)) for i in range(10)][::-1]], glut(GLUT2), True)
for i in range(3): stange(n, (-.4 + i * .4, 1.2, .5), (-.35 + i * .35, 1.75, .62), .11, HOLZ2, 6)
n.loft([n.ring((0, -.1, z), r, 9) for z, r in ((2.3, .42), (3.9, .36), (3.95, .5), (4.2, .5))], bunt(EISEN2, EISEN), False)
for z in (2.9, 3.5): n.loft([n.ring((0, -.1, z + d), .44, 9) for d in (0, .12)], GOLD2)
n.rohr([(1.1, -.6, .8), (2.4, -1.0, .75), (3.3, -1.3, .6), (4.4, -1.7, .55)], [.34, .34, .34, .34], 8, bunt(EISEN, EISEN2), False)
for a in ((1.7, -.8, .78), (3.3, -1.3, .6)): n.klump(a, .48, GOLD2, 1, .04)
for r in range(3):            # Stapel links vom Ofen
    for i in range(4 - r): x = -2.4 - i * .5 - r * .25; n.rohr([(x, -.7, .25 + r * .42), (x, .7, .25 + r * .42)], [.24, .24], 7, bunt(HOLZ, HOLZ2)); n.loft([n.ring((x, .71, .25 + r * .42), .21, 7, 0, (0, 1, 0))], HELL, True)
fertig(n, "Ofen")
n = neu(7)                    # ein Scheit, fliegt ins Feuer
n.rohr([(0, -.5, 0), (0, .5, 0)], [.16, .16], 7, bunt(HOLZ), True); 
for s in (-1, 1): n.loft([n.ring((0, s * .505, 0), .15, 7, 0, (0, s, 0))], HELL, True)
fertig(n, "Scheit")

# ---- Druckuhr: Pfosten, großes Zifferblatt nach vorn, Feld Rot rechts
n = neu(8)
stange(n, (0, -.15, -.1), (0, -.15, 3.0), .22, HOLZ2, 7); 
for i in range(5): n.klump(P(i * 72, .4, .05), .3, hell(FELS, random.uniform(.9, 1.2)), .7)
n.loft([n.ring((0, y, 3.2), r, 20, 0, (0, 1, 0)) for y, r in ((-.1, 1.35), (.22, 1.4), (.26, 1.18))], bunt(GOLD, GOLD2, a=.95), False)
for i in range(18):           # Bogen von 225 bis -45 Grad, die letzten Felder rot
    w0, w1 = math.radians(225 - i * 15), math.radians(225 - (i + 1) * 15)
    p = lambda w, r: Vector((-math.cos(w) * r, .24, 3.2 + math.sin(w) * r))
    n.viereck(p(w0, .62), p(w1, .62), p(w1, 1.2), p(w0, 1.2), ROT if i > 14 else GOLD if i > 10 else GRUEN if i > 5 else WASSER2)
n.loft([[Vector((math.cos(i / 20 * TAU) * 1.2, .23, 3.2 + math.sin(i / 20 * TAU) * 1.2)) for i in range(20)][::-1]], CREME, True)
n.rohr([(0, -.15, .6), (.7, -.5, .3), (1.4, -1.6, .2)], [.1] * 3, 6, EISEN, False)
fertig(n, "Druckuhr")
n = neu(9)                    # Zeiger, zeigt nach oben
n.tri((-.09, .3, -.25), (.09, .3, -.25), (0, .3, 1.02), DUNKEL); n.tri((.09, .26, -.25), (-.09, .26, -.25), (0, .26, 1.02), DUNKEL); n.klump((0, .3, 0), .16, ROT, 1, .03)
fertig(n, "Zeiger")

H = 13.0
ob = [("Krater", EINS), ("Saeule", T((0, 0, .6)) @ Matrix.Diagonal((1, 1, H - 1.2, 1))), ("Schaum", T((0, 0, .8))), ("Schaum", T((0, 0, H - 1))), ("Floss", T((0, 0, H))), ("Riegel", T((-1.36, 2.36, H + .75))),
      ("Ofen", T(P(-62, 8.3)) @ R(math.radians(20), 4, 'Z')), ("Druckuhr", T(P(48, 7.6)) @ R(math.radians(-20), 4, 'Z')), ("Zeiger", T(P(48, 7.6)) @ R(math.radians(-20), 4, 'Z') @ T((0, 0, 3.2)) @ R(-1.6, 4, 'Y'))]
ende("geysir", 16, ob, (.3, 1.6, .25), [(.3, 1.6, .2), (.1, 1.6, 1.2), (-1.2, 1.2, .3)])
