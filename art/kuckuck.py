# zonen183, Zone 12: Große Kuckucksuhr (spaet_kuckuck.gd) -> models/kuckuck.glb, icons/sz_12.png.
# Uhrenhaus aus Ebenholz an einem alten Stamm, Sägeblatt als Pendel, Zapfen als Gewichte, unten die Drehscheibe mit geschnitzten Holzfällern.
from kit183 import *

EBEN = lin('4a3636'); EBEN2 = lin('352729'); BRETT = lin('7d5038'); BRETT2 = lin('6a4230'); ROT = lin('c4513c'); ROT2 = lin('a63f33'); CREME = lin('f6e7c4'); GOLD = lin('f0b93e'); GOLD2 = lin('c98f2a')
MOOS = lin('6f9a45'); LAUB = lin('4f8a48'); LAUB2 = lin('6fae52'); EISEN = lin('8d99a6'); EISEN2 = lin('66717e'); HAUT = lin('e9b98a'); BLAU = lin('4a86c9'); GRUEN = lin('4d9a55'); DUNKEL = lin('241a1c'); WEISS = lin('fff8ea'); STEIN = lin('8d8a86'); STEIN2 = lin('706d6a'); GELB = lin('ffd257'); ROSA = lin('ef8f86')
HEB = 5.0
X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))


def rahmen(n, pk, y0, y1, vorn, seite):
    """Vieleck in der x/z-Ebene, von y0 (hinten) bis y1 (vorn)"""
    m = sum((Vector((x, 0, z)) for x, z in pk), Vector()) / len(pk)
    for i in range(len(pk)):
        a, b = pk[i], pk[(i + 1) % len(pk)]
        n.tri((b[0], y1, b[1]), (a[0], y1, a[1]), (m.x, y1, m.z), vorn() if callable(vorn) else vorn)
        n.tri((a[0], y0, a[1]), (b[0], y0, b[1]), (m.x, y0, m.z), hell(seite, .8))
        n.viereck((a[0], y0, a[1]), (a[0], y1, a[1]), (b[0], y1, b[1]), (b[0], y0, b[1]), hell(seite, random.uniform(.85, 1.1)))


def blattwerk(n, m, r, dreh, c=LAUB):
    """geschnitztes Blatt, flach nach vorn"""
    q = R(dreh, 3, 'Y')
    for s in (-1, 1):
        pk = [Vector((0, 0, 0)), Vector((s * r * .45, .1, r * .35)), Vector((s * r * .3, .12, r * .62)), Vector((s * r * .36, .1, r * .8)), Vector((0, .05, r * 1.3))]
        for a, b in zip(pk[1:], pk[2:]): n.tri(Vector(m) + q @ pk[0], Vector(m) + q @ a, Vector(m) + q @ b, hell(c, 1.05 if s > 0 else .85))


# ---- Der Stamm hinten, sein Fuß und die Laube des Hauses
n = neu(1)
k = 14
def st(h, r): return [Vector((math.cos(i / k * TAU) * r * (1 + .1 * math.sin(i * 2.4)), -2.3 + math.sin(i / k * TAU) * r * (1 + .1 * math.cos(i * 3.1)), h)) for i in range(k)]
n.loft([st(0, 1.75), st(1.2, 1.6), st(5, 1.4), (st(11, 1.45)), st(19, 1.3), st(22.5, 1.0)], lambda p: hell(MOOS, random.uniform(.8, 1.1)) if p.z < 1.4 and random.random() < .4 else hell(random.choice((EBEN, EBEN2)), random.uniform(.9, 1.3)), True)
for i in range(6):            # Äste mit Laub über dem Dach
    d = P(60 + i * 60, 1, random.uniform(.5, 1.0)).normalized(); a = Vector((0, -2.3, 20 + (i % 3) * .8)); b = a + d * random.uniform(2.6, 3.8)
    stange(n, a, b, .4, EBEN2, 6, .18)
    for j in range(3): n.klump(b + Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-.2, 1.1))), random.uniform(1.0, 1.7), lambda q, p: hell(LAUB2 if q.z > .3 else LAUB, random.uniform(.85, 1.12)), .75)
n.loft([n.ring((0, 0, z), r, 20) for z, r in ((0, 3.25), (.34, 3.15))], bunt(STEIN, STEIN2), True)          # fester Kern
for i in range(5): n.klump(P(180 + (i - 2) * 38, 2.5, .3), random.uniform(.4, .7), lambda q, p: hell(MOOS if q.z > .5 else STEIN, random.uniform(.85, 1.1)), .7)
for x in (-3.1, 3.1):         # zwei Streben vom Stamm zum Haus
    brett(n, (x * .62, -.9, 9.6), X, (0, 1, .1), (.5, .5, .1), EBEN); stange(n, (x * .25, -1.4, 7.6), (x * .9, .6, 11.2), .3, EBEN2, 6)
# Haus: Körper z 11 bis 17.4, Giebel bis 21.6
W = 3.9
pk = [(-W, 11), (W, 11), (W, 17.2), (0, 21.0), (-W, 17.2)]
rahmen(n, pk, -1.6, 2.4, lambda: hell(BRETT, random.uniform(.9, 1.05)), EBEN)
for i in range(9):            # Bretter-Fugen
    x = -W + (i + .5) * 2 * W / 9; h = 21.0 - abs(x) * 3.8 / W
    brett(n, (x, 2.44, (11.1 + h - .5) / 2), X, Y, (.78, .14, h - .6 - 11.1), hell(BRETT if i % 2 else BRETT2, random.uniform(.92, 1.08)))
for x in (-W, W): brett(n, (x, 2.5, 14.1), X, Y, (.55, .5, 6.6), EBEN)
brett(n, (0, 2.5, 11.0), X, Y, (2 * W + 1.1, .7, .6), EBEN); brett(n, (0, .4, 10.85), X, Y, (2 * W + .3, 3.9, .3), EBEN2)
for s in (-1, 1):             # Dach: Schindeln in Reihen
    a = Vector((0, 0, 22.0)); b = Vector((s * (W + 1.5), 0, 16.1)); d = (b - a)
    quer = d.normalized().cross(Y) * s
    if quer.z < 0: quer = -quer
    for r in range(8):
        for j in range(6):
            m = a + d * ((r + .55) / 8) + Y * (-2.1 + j * 1.05 + (r % 2) * .22) + quer * (.12 + .05 * (r % 2))
            brett(n, m, d, Y, (d.length / 8 * 1.25, 1.0, .2), hell(random.choice((ROT, ROT2)), random.uniform(.88, 1.12)))
    for y in (-2.65, 3.6): brett(n, (a + b) / 2 + Y * y, d, Y, (d.length + .5, .3, .7), EBEN)
stange(n, (0, -2.8, 22.1), (0, 3.8, 22.1), .28, EBEN2, 6)
for i in range(-3, 4): blattwerk(n, (i * 1.15, 2.86, 11.1), 1.2, math.pi + i * .12, LAUB if i % 2 else LAUB2)       # Schnitzwerk unter dem Haus
for s in (-1, 1):
    for t in (.25, .5, .75): blattwerk(n, (s * 5.4 * t, 3.78, 22 - 5.9 * t - .2), 1.0, s * 1.0 + math.pi, LAUB2)
for i in range(3): blattwerk(n, (0, 3.8, 21.6), 1.3, (i - 1) * .8, GOLD)
# Zifferblatt
n.loft([n.ring((0, y, 14.2), r, 24, 0, (0, 1, 0)) for y, r in ((2.45, 2.75), (2.75, 2.7), (2.78, 2.35))], bunt(GOLD, GOLD2, a=.95), False)
n.loft([[Vector((math.cos(i / 24 * TAU) * 2.38, 2.76, 14.2 + math.sin(i / 24 * TAU) * 2.38)) for i in range(24)][::-1]], CREME, True)
for i in range(12):
    a = i / 12 * TAU; d = Vector((math.sin(a), 0, math.cos(a))); brett(n, Vector((0, 2.82, 14.2)) + d * 1.95, d.cross(Y), Y, (.34 if i % 3 == 0 else .16, .12, .62 if i % 3 == 0 else .4), ROT if i % 3 == 0 else EBEN2)
# dunkle Öffnung für den Kuckuck
brett(n, (0, 2.5, 18.35), X, Y, (2.5, .3, 2.5), DUNKEL)
for x in (-1.32, 1.32): brett(n, (x, 2.62, 18.35), X, Y, (.26, .4, 2.7), GOLD2)
brett(n, (0, 2.62, 17.0), X, Y, (3.2, .8, .26), GOLD2); brett(n, (0, 2.62, 19.7), X, Y, (2.9, .4, .24), GOLD2)
for v in n.v:                 # das Haus sitzt 5 m höher: über den Kronen von Zone 12
    if v.z > 7: v.z += HEB
fertig(n, "Uhr")

n = neu(2)                    # Türflügel: Angel bei x = 0, reicht nach +X (der andere wird gespiegelt)
brett(n, (.6, 0, 0), X, Y, (1.18, .14, 2.4), ROT); brett(n, (.6, .1, 0), X, Y, (.7, .08, 1.7), hell(ROT, 1.25))
n.klump((.6, .15, .2), .24, GELB, 1, .04)
fertig(n, "Tuer")
for name, lang, breit, c in (("ZeigerS", 1.25, .34, EBEN2), ("ZeigerM", 1.95, .22, EBEN2)):
    n = neu(3)
    brett(n, (0, .04, lang * .42), X, Y, (breit, .1, lang * .95), c, .7); n.tri((-breit * 1.1, .1, lang * .8), (0, .1, lang * 1.08), (breit * 1.1, .1, lang * .8), c); n.tri((-breit * 1.1, .1, lang * .8), (breit * 1.1, .1, lang * .8), (0, .1, lang * .6), c)
    n.klump((0, .08, 0), .24, GOLD, 1, .03)
    fertig(n, name)

n = neu(4)                    # Pendel: Ursprung oben am Haus, unten ein großes Sägeblatt
stange(n, (0, 0, 0), (0, 0, -9.6), .15, GOLD2, 6)
z = -10.2; zz = 44
aussen = [Vector((math.cos(i / zz * TAU) * (1.66 if i % 2 else 1.44), 0, z + math.sin(i / zz * TAU) * (1.66 if i % 2 else 1.44))) for i in range(zz)]
for y in (-.09, .09):
    for i in range(zz):
        a, b = aussen[i] + Y * y, aussen[(i + 1) % zz] + Y * y; m = Vector((0, y, z))
        n.tri(*((b, a, m) if y > 0 else (a, b, m)), hell(EISEN, 1.05 + .08 * (i % 3)))
for i in range(zz):
    a, b = aussen[i], aussen[(i + 1) % zz]; n.viereck(a - Y * .09, b - Y * .09, b + Y * .09, a + Y * .09, EISEN2)
n.loft([n.ring((0, y, z), .55, 10, 0, (0, 1, 0)) for y in (-.18, .18)], GOLD, True, True)
fertig(n, "Pendel")

n = neu(5)                    # Gewicht: Tannenzapfen an der Kette, Ursprung oben am Zapfen, Kette 8.6 m nach oben
for r in range(7):
    for i in range(9):
        a = (i + r * .5) / 9 * TAU; rr = (.42, .62, .7, .68, .58, .42, .22)[r]; m = Vector((math.cos(a) * rr, math.sin(a) * rr, -.25 - r * .27))
        n.blatt(m, (math.cos(a), math.sin(a), -.9), .5, .42, hell(BRETT if (i + r) % 2 else BRETT2, random.uniform(.9, 1.15)), .3)
n.kugel((0, 0, -1.1), .62, 9, 6, EBEN2, platt=1.5)
for i in range(34): n.loft([n.ring((0, 0, .05 + i * .36 + dz), r, 5, i, (0, 0, 1)) for dz, r in ((0, .05), (.07, .11), (.25, .11), (.32, .05))], GOLD if i % 2 else GOLD2, True, True)
fertig(n, "Gewicht")

n = neu(5)                    # Zugseil mit Holzgriff, Ursprung am Griff, 9.4 m Seil nach oben
stange(n, (0, 0, .1), (0, 0, 14.2), .06, CREME, 5); n.loft([n.ring((0, 0, zz_), r, 8) for zz_, r in ((-.32, .1), (-.2, .24), (.05, .2), (.22, .08))], ROT, True, True); n.klump((0, 0, .3), .13, CREME, .8, .05)
fertig(n, "Seil")

# ---- Der Kuckuck: Ursprung am Bauch, schaut nach vorn
n = neu(6)
blau = lin('5f8fc0'); hellb = lin('a9cbe6')
n.loft([n.ring((0, y, zz_), r, 10, 0, (0, 1, zq)) for y, zz_, r, zq in ((-2.0, -.15, .12, .2), (-1.2, -.05, .55, .15), (-.2, 0, .85, 0), (.55, .3, .75, .5), (.95, .75, .6, 1), (1.1, 1.25, .5, 1))], lambda p: hell(hellb if p.z < -.1 or p.y > .75 and p.z < .7 else blau, random.uniform(.9, 1.1)), True, True)
n.kugel((0, 1.15, 1.35), .62, 10, 7, bunt(blau))
for s in (-1, 1): n.klump((s * .5, 1.45, 1.55), .2, WEISS, 1, .03); n.klump((s * .6, 1.55, 1.57), .11, DUNKEL, 1, .03)
n.loft([n.ring((0, y, 1.35 + .05), r, 6, 0, (0, 1, 0)) for y, r in ((1.6, .24), (2.35, .02))], GELB)
for i in range(4): n.blatt((0, 1.0, 1.85), (0, -.5 - i * .1, 1 - i * .25), .75, .22, ROT if i % 2 else GELB)
for i in range(3): n.blatt((0, -1.8, -.1), ((i - 1) * .3, -1, .15), 1.5, .5, hell(blau, .8 + i * .1), .15)
stange(n, (0, -.2, -.8), (0, -.2, -1.15), .14, GOLD2, 6); brett(n, (0, -2.2, -1.2), X, HOCH, (.5, .16, 5.2), GOLD2)      # Schiebe-Brett ins Haus
fertig(n, "Kuckuck")
n = neu(7)                    # Flügel nach +X, Ursprung Schulter
for i in range(5): n.blatt((.05, .25 - i * .22, 0), (1, -.25 - i * .22, .05), 1.75 - i * .16, .5, hell(blau if i % 2 else hellb, .95), .12)
n.klump((.25, 0, 0), .35, blau, .6, .06)
fertig(n, "Fluegel")
n = neu(8)                    # Unterschnabel, Ursprung Gelenk
n.loft([n.ring((0, y, 0), r, 6, 0, (0, 1, 0)) for y, r in ((0, .2), (.6, .02))], hell(GELB, .85), True, True)
fertig(n, "Schnabel")

n = neu(9)                    # Zahnrad, Achse x
for i in range(12):
    a = i / 12 * TAU; d = Vector((0, math.cos(a), math.sin(a))); brett(n, d * 1.28, X, d.cross(X), (.24, .3, .36), GOLD2, .8)
n.loft([n.ring((x, 0, 0), 1.16, 12, 0, (1, 0, 0)) for x in (-.13, .13)], bunt(GOLD, GOLD2, a=.95), False)
for x, um in ((-.13, 0), (.13, 1)):
    for i in range(12):
        a0, a1 = i / 12 * TAU, (i + 1) / 12 * TAU; p = [Vector((x, math.cos(a) * r, math.sin(a) * r)) for a, r in ((a0, 1.16), (a1, 1.16), (a1, .8), (a0, .8))]
        n.viereck(*(p if um else p[::-1]), GOLD)
for i in range(3):
    a = i / 6 * TAU * 1.0; d = Vector((0, math.cos(a), math.sin(a))); brett(n, (0, 0, 0), X, d.cross(X), (.16, .22, 1.8), GOLD2)
n.loft([n.ring((x, 0, 0), .26, 8, 0, (1, 0, 0)) for x in (-.3, .3)], EBEN2, True, True)
fertig(n, "Rad")

# ---- Drehscheibe: Ring r 3.2 bis 6.7, Höhe 0.3
n = neu(10)
for i in range(24):
    w0, w1 = i * 15 + .4, i * 15 + 14.6; c = hell((BRETT, CREME, BRETT2, ROT)[i % 4] if i % 2 else (BRETT, BRETT2)[i // 2 % 2], random.uniform(.85, 1.0))
    n.viereck(P(w1, 3.3, .3), P(w0, 3.3, .3), P(w0, 6.7, .3), P(w1, 6.7, .3), c); n.viereck(P(w0, 6.7, .3), P(w0, 6.7, -.05), P(w1, 6.7, -.05), P(w1, 6.7, .3), hell(EBEN, random.uniform(.9, 1.15)))
    if i % 2 == 0: n.klump(P(i * 15, 6.45, .32), .13, GOLD, .7, .05)
fertig(n, "Scheibe")


def kerl(n, m, ry, hemd, bart, arme=True, muetze=ROT):
    """geschnitzter Holzfäller, 1.9 m, schaut nach ry (Grad, 0 = +Y)"""
    q = R(math.radians(-ry), 3, 'Z'); m = Vector(m); p = lambda x, y, z: m + q @ Vector((x, y, z))
    for s in (-1, 1): stange(n, p(s * .2, 0, 0), p(s * .18, 0, .7), .17, lin('4d5f86'), 6, .2); n.klump(p(s * .21, .1, .06), .2, EBEN2, .6, .05)
    n.loft([n.ring(p(0, 0, z), r, 8) for z, r in ((.62, .38), (1.0, .44), (1.32, .36), (1.42, .15))], lambda _: hell(hemd, random.uniform(.88, 1.1)), True)
    n.kugel(p(0, 0, 1.66), .3, 8, 6, HAUT); n.klump(p(0, .3, 1.64), .08, ROSA, 1, .05)
    for s in (-1, 1): n.klump(p(s * .12, .26, 1.74), .05, DUNKEL, 1, .02)
    for i in range(5): n.klump(p((i - 2) * .11, .2 - abs(i - 2) * .05, 1.5 - (2 - abs(i - 2)) * .06), .15, bart, 1, .08)
    n.kugel(p(0, -.02, 1.76), .33, 8, 4, muetze, .5, 1.0); n.klump(p(0, 0, 2.12), .1, WEISS, 1, .1)
    if arme:
        for s in (-1, 1): stange(n, p(s * .42, 0, 1.25), p(s * .3, .5, 1.05), .12, hemd, 6, .1); n.klump(p(s * .3, .55, 1.05), .12, HAUT, 1, .05)


n = neu(11)                   # zwei Säger am Bock (sie stehen links und rechts, Säge in der Mitte extra)
kerl(n, (-1.35, 0, 0), 90, BLAU, lin('c97b3a')); kerl(n, (1.35, 0, 0), -90, GRUEN, WEISS, muetze=BLAU)
n.rohr([(0, -.9, .85), (0, .9, .85)], [.3, .3], 9, bunt(EBEN)); 
for y, s in ((-.9, -1), (.9, 1)): n.loft([n.ring((0, y + s * .01, .85), .26, 9, 0, (0, s, 0))], CREME, True)
for y in (-.6, .6):
    for s in (-1, 1): stange(n, (s * .45, y, 0), (-s * .28, y, 1.05), .07, BRETT, 5)
fertig(n, "Saeger")
n = neu(12)
brett(n, (0, 0, .12), X, Y, (2.0, .05, .26), EISEN)
for i in range(12): n.tri((-.96 + i * .16, 0, .0), (-.8 + i * .16, 0, .0), (-.88 + i * .16, 0, -.1), EISEN2)
for s in (-1, 1): stange(n, (s * 1.0, 0, .1), (s * 1.0, 0, .5), .05, BRETT, 5)
fertig(n, "Blattsaege")
n = neu(13)                   # Hacker vor dem Klotz, Arm mit Axt extra (Gelenk Schulterhöhe 1.25)
kerl(n, (0, -.75, 0), 0, ROT, EBEN2, False, GRUEN); n.loft([n.ring((0, .55, z), .42, 9) for z in (0, .55)], bunt(EBEN)); n.loft([n.ring((0, .55, .56), .4, 9)], CREME, True)
fertig(n, "Hacker")
n = neu(14)
for s in (-1, 1): stange(n, (s * .42, 0, 0), (s * .08, .62, 0), .12, ROT, 6, .1)
n.klump((0, .66, 0), .15, HAUT, 1, .05); stange(n, (0, .5, 0), (0, 1.45, .06), .05, BRETT, 5); brett(n, (0, 1.38, -.12), X, HOCH, (.1, .5, .3), EISEN)
fertig(n, "HackArm")
n = neu(15)                   # Träger mit Stamm auf der Schulter, daneben ein Eichhörnchen
kerl(n, (0, 0, 0), 0, GELB, lin('7a4a2c'), True, ROT); n.rohr([(.55, -1.3, 1.5), (.55, 1.2, 1.62)], [.24, .24], 8, bunt(EBEN))
for y, zz_, s in ((-1.31, 1.5, -1), (1.21, 1.62, 1)): n.loft([n.ring((.55, y, zz_), .2, 8, 0, (0, s, 0))], CREME, True)
n.klump((-.95, .3, .35), .28, lin('b9622e'), 1.2, .06); n.klump((-.95, .45, .75), .2, lin('b9622e'), 1, .05); n.rohr([(-.95, .1, .2), (-.95, -.35, .5), (-.95, -.3, 1.0)], [.1, .22, .1], 6, lin('d5803f'))
fertig(n, "Traeger")
n = neu(16)                   # Bär mit Glocke
fell = lin('8a5a3a')
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((0, .5), (.5, .72), (1.2, .62), (1.55, .3))], bunt(fell), True); n.kugel((0, .08, 1.85), .46, 9, 6, bunt(fell)); n.klump((0, .5, 1.75), .22, CREME, .8, .05); n.klump((0, .7, 1.8), .09, DUNKEL, 1, .05)
for s in (-1, 1): n.klump((s * .36, 0, 2.22), .16, fell, 1, .05); n.klump((s * .18, .46, 1.98), .06, DUNKEL, 1, .03); stange(n, (s * .55, .1, 1.3), (s * .35, .7, 1.2), .17, fell, 6, .14); n.klump((s * .32, .15, .08), .25, fell, .6, .05)
n.klump((0, .55, .8), .3, CREME, 1.2, .05)
n.loft([n.ring((0, .8, z), r, 9) for z, r in ((.75, .32), (.9, .24), (1.2, .18), (1.28, .05))], bunt(GOLD, a=.95)); n.klump((0, .8, .74), .09, GOLD2, 1, .03)
fertig(n, "Baer")

S = Matrix.Scale(-1, 4, (1, 0, 0)); G = Matrix.Scale(1.3, 4)
KUCK = T((0, 4.2, 23.4))
haus = [("Uhr", EINS), ("Scheibe", EINS), ("Tuer", T((-1.2, 2.75, 23.35)) @ R(2.0, 4, 'Z')), ("Tuer", T((1.2, 2.75, 23.35)) @ R(-2.0, 4, 'Z') @ S), ("ZeigerS", T((0, 2.85, 19.2)) @ R(1.0, 4, 'Y')), ("ZeigerM", T((0, 2.95, 19.2)) @ R(-.9, 4, 'Y')),
        ("Pendel", T((0, .6, 15.9)) @ R(.22, 4, 'Y')), ("Gewicht", T((-2.95, 1.7, 4.4))), ("Gewicht", T((2.95, 1.7, 7.0))), ("Seil", T((0, 2.2, 1.7))), ("Kuckuck", KUCK), ("Schnabel", KUCK @ T((0, 1.62, 1.25)) @ R(-.5, 4, 'X')), ("Fluegel", KUCK @ T((.7, .3, .4)) @ R(-.5, 4, 'Y')), ("Fluegel", KUCK @ S @ T((.7, .3, .4)) @ R(-.5, 4, 'Y')),
        ("Rad", T((4.25, 1.2, 18.2))), ("Rad", T((4.25, -.65, 20.0)))]
for w, f in ((45, "Saeger"), (135, "Traeger"), (225, "Baer"), (315, "Hacker")): haus.append((f, T(P(w, 5.0, .3)) @ R(math.radians(-w), 4, 'Z') @ G))
haus += [("Blattsaege", T(P(45, 5.0, .3)) @ R(math.radians(-45), 4, 'Z') @ G @ T((0, 0, 1.0))), ("HackArm", T(P(315, 5.0, .3)) @ R(math.radians(45), 4, 'Z') @ G @ T((0, -.75, 1.25)) @ R(.9, 4, 'X'))]
ende("kuckuck", 12, haus, (.35, 1.6, .2), [(.35, 1.6, .12), (1.3, 1.0, .1), (.1, 1.6, .9)])
