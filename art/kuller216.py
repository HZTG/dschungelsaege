# Runde 215 Kullertal: Seifenkisten, Rennstrecke, Limbo, Stille Post, Malen, Riesen-Kostüm, Yeti und Ufo
# -> models/kuller216.glb, icons/sz_kullertal.png, sz_yeti.png. Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/kuller216.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0)); Z = HOCH
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('e0473c'); GOLD = lin('ffc93c'); BLAU = lin('3f7fd0'); ROSA = lin('ff9ec4')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); HELL = lin('c99a62'); SEIL = lin('d9bf86'); GRAU = lin('9a978c'); GRAU2 = lin('6f6e69'); METALL = lin('b9c2c9')
GRUEN = lin('6fae3a'); GRUEN2 = lin('4f8a2e'); TINTE = lin('3a2a22'); GELB = lin('ffd84a'); LILA = lin('8c62c9'); TUERKIS = lin('49c5b6')


def auge(n, m, r, vorn=Y, farbe=DUNKEL):
    n.kugel(m, r, 7, 4, WEISS); q = Vector(m) + vorn * r * .68; n.kugel(q, r * .58, 6, 3, farbe); n.kugel(q + vorn * r * .4 + Vector((r * .17, 0, r * .24)), r * .18, 4, 2, glut(WEISS))


def lofti(n, zr, k, col, dreh=0.0, m=(0, 0)):
    n.loft([n.ring((m[0], m[1], z), r, k, dreh) for z, r in zr], col, True, True)


def leib(n, teile, k, col, x=0.0):
    """Rumpf entlang Y: (y, z, halbe Breite, halbe Höhe)"""
    n.loft([[Vector((x + math.cos(i / k * TAU) * b, y, z + math.sin(i / k * TAU) * h)) for i in range(k)][::-1] for y, z, b, h in teile], col, True, True)


def rad(n, m, r, b, k, col, nabe=None):
    """Scheibe quer (Achse X)"""
    m = Vector(m); n.loft([n.ring(m + X * s * b / 2, rr, k, 0, X) for s, rr in ((-1, r * .9), (-.8, r), (.8, r), (1, r * .9))], col, True, True)
    if nabe: n.loft([n.ring(m + X * s * b * .62, r * .24, 6, 0, X) for s in (-1, 1)], nabe, True, True)


def kiste(n, m, g, col): brett(n, m, X, Y, g, col)


# ---------------------------------------------------------------- Eingang: ein großes Fass im Hügel
n = neu(1)
erde = bunt(GRUEN, GRUEN2, lin('7d9c45'))
n.kugel((0, -1.4, -.5), 4.0, 14, 6, erde, .5, 1, .95)
for i in range(9): w = 60 + i * 30; n.klump(P(w, 3.8, .1), random.uniform(.35, .7), bunt(GRAU, GRAU2)() if i % 2 else GRUEN2)
n.loft([n.ring((0, y, 1.7), r, 16, 0, Y) for y, r in ((1.2, 1.75), (1.9, 1.95), (2.5, 1.9), (2.75, 1.78))], lambda p: hell(HOLZ if int(math.atan2(p.x, p.z - 1.7) * 6) % 2 else HELL, random.uniform(.9, 1.08)), False)
for y, r in ((1.6, 1.92), (2.45, 1.97)): n.loft([n.ring((0, y + d, 1.7), r + .02, 16, 0, Y) for d in (-.09, .09)], GRAU2, False)
n.loft([n.ring((0, 2.76, 1.7), r, 16, 0, Y) for r in (1.8, 1.45)], HOLZ2, False)
n.loft([n.ring((0, 2.2, 1.7), 1.5, 16, 0, Y)], glut(lin('ffb347'), .55), True)
for i in range(3): n.loft([n.ring((0, 2.24 + .02 * i, 1.7), r, 14, 0, Y) for r in (1.25 - .4 * i, 1.1 - .4 * i)], glut(lin('fff0b0'), .9), False)
brett(n, (0, 2.85, 3.95), X, Z, (4.6, .95, .14), HELL); brett(n, (0, 2.8, 3.95), X, Z, (4.8, 1.12, .1), HOLZ2)
for s in (-1, 1):
    stange(n, (s * 2.35, 2.75, 0), (s * 2.35, 2.75, 5.0), .1, HOLZ, 6)
    n.blatt((s * 2.35, 2.75, 4.95), (s * 1, 0, -.1), 1.1, .7, (ROT, BLAU)[s > 0], .1, .1, 2)
kiste(n, (0, 3.2, .1), (2.6, .9, .2), HOLZ)
fertig(n, "KuTor")
n = neu(2); rad(n, (0, 0, 0), .55, .5, 12, bunt(HOLZ, HELL)); [n.loft([n.ring(X * s, .57, 12, 0, X), n.ring(X * (s + .08), .57, 12, 0, X)], GRAU2, False) for s in (-.2, .12)]; fertig(n, "KuFass")

# ---------------------------------------------------------------- Tal: Zaun, Baum, Tribüne, Bogen, Werkstatt, Podest, Pokale
n = neu(3)
for x in (-1.9, 1.9): stange(n, (x, 0, -.3), (x, 0, 1.05), .1, HOLZ, 6)
for z in (.45, .85): stange(n, (-2.0, .05, z + random.uniform(-.05, .05)), (2.0, .05, z), .07, HELL, 5)
fertig(n, "KuZaun")
n = neu(4); stange(n, (0, 0, -.4), (0, 0, 2.6), .28, HOLZ2, 7, .17)
for m, r in (((0, 0, 3.6), 1.55), ((.8, .3, 3.1), .95), ((-.8, -.2, 3.2), 1.0), ((0, -.4, 4.7), .95)): n.klump(m, r, bunt(GRUEN, GRUEN2, lin('86c04a'))(), .85, .12)
fertig(n, "KuBaum")
n = neu(5); stange(n, (0, 0, -.4), (0, 0, 1.2), .2, HOLZ2, 6)
for i in range(4): lofti(n, ((1.0 + i * 1.05, 1.55 - .33 * i), (2.5 + i * 1.05, .05)), 8, bunt(lin('3f7a3a'), lin('4f8d44')), i * .4)
fertig(n, "KuTanne")
n = neu(6)
for i in range(3):
    kiste(n, (0, -.95 * i, .42 + .48 * i), (5.6, .62, .12), HELL)
    for x in (-2.5, 0, 2.5): kiste(n, (x, -.95 * i, .18 + .24 * i), (.14, .5, .36 + .48 * i), HOLZ)
fertig(n, "KuTribuene")
n = neu(7)
for s in (-1, 1):
    n.rohr([(s * 4.7, 0, -.5), (s * 4.75, 0, 2.5), (s * 4.6, 0, 5.2)], [.34, .28, .24], 8, bunt(HOLZ, HOLZ2)); n.klump((s * 4.6, 0, 5.4), .5, GRUEN2)
brett(n, (0, 0, 4.75), X, Z, (9.4, 1.15, .2), HELL); brett(n, (0, -.02, 4.75), X, Z, (9.7, 1.35, .14), HOLZ2)
for i in range(11): n.blatt((-4.2 + .84 * i, .12, 4.15), (0, 0, -1), .62, .5, (ROT, GELB, BLAU, WEISS)[i % 4], .05, 0, 1)
fertig(n, "KuBogen")
n = neu(8)                                                              # offene Werkstatt, 5 x 4 m
for x in (-2.5, 2.5):
    for y in (-1.9, 1.9): stange(n, (x, y, 0), (x, y, 3.0 if y > 0 else 2.5), .14, HOLZ, 6)
brett(n, (0, 0, 2.95), X, Vector((0, 1, .13)), (5.9, 4.6, .14), ROT)
for i in range(5): brett(n, (-2.4 + 1.2 * i, 0, 3.05), X, Vector((0, 1, .13)), (.42, 4.62, .06), CREME)
brett(n, (0, -1.95, 1.2), X, Z, (5.0, 2.3, .1), HELL)
kiste(n, (-1.5, -1.5, .85), (1.7, .7, .12), HELL); [kiste(n, (x, -1.5, .4), (.1, .6, .8), HOLZ) for x in (-2.2, -.8)]
for i, c in enumerate((METALL, ROT, GELB, BLAU)): brett(n, (-2.1 + .42 * i, -1.86, 1.7), X, Z, (.1, .5, .05), HOLZ); brett(n, (-2.1 + .42 * i, -1.84, 1.98), X, Z, (.28, .14, .08), c)
rad(n, (2.0, -1.55, .38), .38, .16, 10, HELL, HOLZ2); rad(n, (1.65, -1.6, .3), .3, .16, 10, HOLZ, GRAU)
lofti(n, ((0, 1.6), (.12, 1.6), (.16, 1.5)), 14, bunt(HOLZ, HELL), 0, (.6, .5))
fertig(n, "KuWerkstatt")
n = neu(9)
for x, h, c in ((0, 1.0, GOLD), (-1.35, .68, METALL), (1.35, .42, lin('c9824a'))): kiste(n, (x, 0, h / 2), (1.3, 1.2, h), HELL); kiste(n, (x, .62, h * .5), (.7, .05, h * .6), c); kiste(n, (x, 0, h + .02), (1.34, 1.24, .05), c)
fertig(n, "KuPodest")
n = neu(10)
for x in (-1.6, 1.6): kiste(n, (x, 0, 1.2), (.14, .5, 2.4), HOLZ)
for z in (.35, 1.05, 1.75): kiste(n, (0, 0, z), (3.2, .5, .09), HELL)
kiste(n, (0, 0, 2.45), (3.6, .7, .12), ROT); brett(n, (0, -.24, 1.2), X, Z, (3.2, 2.4, .05), HOLZ2)
fertig(n, "KuRegal")
for nm, c in (("KuPokal0", GOLD), ("KuPokal1", METALL), ("KuPokal2", lin('c9824a'))):
    n = neu(11); kiste(n, (0, 0, .05), (.26, .26, .1), HOLZ2); lofti(n, ((.1, .08), (.2, .04), (.26, .1), (.36, .17), (.52, .19)), 9, bunt(c, a=.95, b=1.1))
    for s in (-1, 1): n.rohr([(s * .17, 0, .48), (s * .3, 0, .44), (s * .27, 0, .3), (s * .14, 0, .28)], [.024] * 4, 5, c)
    n.klump((0, .19, .42), .05, ROT); fertig(n, nm)

# ---------------------------------------------------------------- Hindernisse
n = neu(20); FE = bunt(WEISS, CREME)                                      # Huhn
n.kugel((0, 0, .42), .3, 7, 5, FE, 0, 1, .92); n.kugel((0, .2, .78), .16, 6, 4, FE); n.blatt((0, .33, .77), (0, 1, -.15), .2, .14, GOLD, .3, 0, 1)
for i in range(3): n.blatt((0, .12 + .09 * i, .9), (0, .1, 1), .13, .1, ROT)
for s in (-1, 1): n.blatt((s * .24, .12, .48), (s * .3, -1, .1), .42, .28, CREME, .3); n.klump((s * .13, .27, .82), .03, DUNKEL); stange(n, (s * .1, 0, .16), (s * .1, .03, 0), .025, GOLD, 4)
for i in (-1, 0, 1): n.blatt((0, -.22, .5), (i * .4, -1, .9), .4, .2, CREME, .3)
fertig(n, "HiHuhn")
n = neu(21); KA = lin('a97a4c'); kf = bunt(KA, lin('956a40'))              # schlafendes Kapi
leib(n, [(-1.0, .42, .3, .3), (-.75, .5, .55, .48), (0, .52, .62, .52), (.6, .48, .52, .45)], 11, kf); leib(n, [(.45, .55, .36, .34), (.85, .5, .38, .36), (1.3, .42, .3, .28), (1.4, .4, .2, .2)], 9, kf)
for s in (-1, 1): n.klump((s * .28, .6, .92), .1, HOLZ2); n.rohr([(s * .2, 1.0, .82), (s * .3, 1.06, .76)], [.025, .025], 4, TINTE); n.klump((s * .1, 1.42, .48), .05, TINTE); n.klump((s * .55, .5, .1), .16, HOLZ2, .6)
n.blatt((-.3, .75, .95), (1, 0, 0), .6, .7, lin('7aa6e8'), .1, 0, 1); n.klump((.38, .75, .95), .1, WEISS); fertig(n, "HiKapi")
n = neu(22); n.kugel((0, 0, .62), .75, 7, 4, bunt(GELB, lin('e0b84a'), lin('f0cc60')), 0, 1, .82); [n.loft([n.ring((0, 0, z), .77, 9, 0), n.ring((0, 0, z + .07), .77, 9, 0)], ROT, False) for z in (.45, .8)]; fertig(n, "HiHeu")
n = neu(23); lofti(n, ((0, .3), (.5, .24), (.7, .3)), 8, CREME); n.kugel((0, 0, .62), .95, 11, 6, lambda p: hell(ROT, random.uniform(.92, 1.06)), .45, 1, .7)
for i in range(5): n.kugel(P(i * 72 + 20, .62, 1.0), .16, 5, 2, WEISS, .5)
fertig(n, "HiPilz")
n = neu(24); brett(n, (0, 0, .3), X, Y, (.62, .4, .24), ROSA); brett(n, (0, 0, .44), X, Y, (.5, .3, .06), hell(ROSA, 1.2))
for i in range(4): n.kugel(P(i * 90, .38, .3 + .16 * (i % 3)), .1, 5, 3, glut(lin('dff6ff'), .9))
fertig(n, "HiSeife")
n = neu(25); lofti(n, ((-.02, 1.75), (.05, 1.6)), 11, bunt(lin('5a3d28'), lin('6b4a30'))); [n.kugel(P(w, r, .04), .16, 6, 3, lin('7d5a3c'), .5) for w, r in ((20, .8), (140, 1.0), (250, .6))]; fertig(n, "HiPfuetze")
n = neu(26)                                                              # Seifenschaum: hier saust man los
lofti(n, ((-.02, 1.5), (.05, 1.4)), 10, glut(lin('bff0ff'), .75))
for i in range(9): n.kugel(P(i * 41, random.uniform(.3, 1.35), .05), random.uniform(.14, .26), 5, 2, WEISS, .5)
for i in range(3): brett(n, (-.35, -.6 + .6 * i, .09), Vector((1, 1, 0)), Vector((-1, 1, 0)), (.9, .16, .05), BLAU); brett(n, (.28, -.6 + .6 * i, .09), Vector((1, -1, 0)), Vector((1, 1, 0)), (.9, .16, .05), BLAU)
fertig(n, "HiSchaum")
n = neu(27)                                                              # Schanze, 4 m breit, 3,2 m lang
for i in range(6): y = -1.6 + .55 * i; h = .02 + .2 * i ** 1.15; brett(n, (0, y + .27, h * .75 + .08), X, Vector((0, 1, .33)), (4.2, .6, .12), HELL if i % 2 else HOLZ)
for s in (-1, 1): stange(n, (s * 1.9, 1.5, 0), (s * 1.9, 1.5, 1.0), .1, HOLZ2, 5); stange(n, (s * 1.9, 1.5, 1.2), (s * 1.9, 1.5, 2.1), .05, HOLZ, 4); n.blatt((s * 1.9, 1.5, 2.05), (s, 0, 0), .7, .45, GELB, .1, 0, 1)
fertig(n, "HiSchanze")
n = neu(28)                                                              # Pfeil-Schild für die Abkürzung
stange(n, (0, 0, 0), (0, 0, 2.4), .1, HOLZ, 6); brett(n, (0, .1, 2.1), X, Z, (1.9, .75, .1), GELB)
for d in (-1, 1): brett(n, (-.45, .17, 2.1 + d * .13), Vector((1, 0, d * .9)), Vector((-d * .9, 0, 1)), (.6, .16, .05), ROT)
brett(n, (.25, .17, 2.1), X, Z, (.9, .16, .05), ROT); fertig(n, "HiPfeil")
n = neu(29)                                                              # Tor im Fels für die Abkürzung
for w in range(-80, 81, 20): n.klump((math.sin(math.radians(w)) * 3.2, random.uniform(-.3, .3), math.cos(math.radians(w)) * 3.3 + .1), random.uniform(.95, 1.25), bunt(GRAU, GRAU2)())
n.klump((-3.4, 0, .4), 1.1, GRAU2); n.klump((3.4, 0, .4), 1.1, GRAU); auge(n, (-.8, 1.0, 4.1), .4); auge(n, (.8, 1.0, 4.1), .4); fertig(n, "HiFels")

# ---------------------------------------------------------------- Wagen: Mitte auf der Straße, Räder kommen einzeln (0,38 hoch), Sitz bei y = -.25, z = .55
n = neu(40)                                                              # Obstkiste
kiste(n, (0, 0, .42), (1.0, 2.1, .1), HOLZ2)
for z in (.58, .8):
    for s in (-1, 1): kiste(n, (s * .5, -.1, z), (.07, 1.9, .17), (HELL, HOLZ)[s > 0]); kiste(n, (0, -.1 + s * .95, z), (1.0, .07, .17), HELL)
for x in (-.5, .5):
    for y in (-1.0, .82): kiste(n, (x, y, .66), (.11, .11, .55), HOLZ2)
brett(n, (0, .92, .72), X, Z, (.6, .3, .04), ROT); n.klump((0, .97, .72), .1, GELB, .9); fertig(n, "RuKiste")
n = neu(41); rin = lambda p: hell(HELL if abs(p.y) > 1.18 else (HOLZ if random.random() < .6 else HOLZ2), random.uniform(.92, 1.06))   # Baumstamm
leib(n, [(-1.3, .66, .46, .4), (-1.2, .66, .54, .46), (.9, .66, .54, .46), (1.3, .66, .44, .38)], 10, rin); kiste(n, (0, -.25, 1.06), (.62, .95, .1), DUNKEL)
n.klump((.4, .7, 1.02), .2, GRUEN2); n.rohr([(-.45, .4, .85), (-.75, .5, 1.15)], [.09, .06], 6, HOLZ); n.klump((-.8, .52, 1.25), .22, GRUEN); auge(n, (-.2, 1.2, .9), .13); auge(n, (.2, 1.2, .9), .13); fertig(n, "RuStamm")
n = neu(42); wa = lambda p: hell(WEISS, random.uniform(.95, 1.03))       # Badewanne
n.loft([[Vector((math.cos(i / 14 * TAU) * a, math.sin(i / 14 * TAU) * b - .05, z)) for i in range(14)] for a, b, z in ((.32, .8, .38), (.52, 1.12, .55), (.6, 1.25, 1.0), (.68, 1.34, 1.04), (.66, 1.32, 1.1), (.55, 1.18, 1.06), (.5, 1.1, .92))], wa, False, True)
n.loft([[Vector((math.cos(i / 14 * TAU) * .53, math.sin(i / 14 * TAU) * 1.13 - .05, .95)) for i in range(14)]], lin('9fe0f5'), True)
for i in range(8): n.kugel((random.uniform(-.4, .4), .3 + random.uniform(0, .7), .97), random.uniform(.1, .18), 6, 3, WEISS, .3)
n.rohr([(0, 1.15, 1.05), (0, 1.15, 1.35), (0, .95, 1.38), (0, .88, 1.24)], [.05] * 4, 6, GOLD); n.kugel((.32, .7, 1.12), .13, 7, 4, GELB); n.klump((.32, .82, 1.24), .075, GELB); n.blatt((.32, .87, 1.23), (0, 1, 0), .12, .09, ROT); fertig(n, "RuWanne")
n = neu(43); ba = lambda p: hell(HOLZ2 if abs(p.y) > 1.5 else GELB, random.uniform(.94, 1.05))   # Banane
leib(n, [(-1.75, 1.35, .07, .08), (-1.55, 1.18, .2, .16), (-.9, .72, .44, .32), (0, .55, .5, .3), (.9, .7, .42, .3), (1.5, 1.08, .2, .16), (1.7, 1.24, .1, .1)], 7, ba)
kiste(n, (0, -.25, .84), (.6, .8, .06), DUNKEL); kiste(n, (0, 0, .4), (.7, 1.5, .1), HOLZ); fertig(n, "RuBanane")
n = neu(44)                                                              # Klohäuschen ohne Tür
kiste(n, (0, -.1, .42), (1.05, 1.7, .1), HOLZ2)
for s in (-1, 1): brett(n, (s * .55, -.55, 1.4), Y, Z, (.85, 1.9, .07), (HELL, HOLZ)[s > 0])
brett(n, (0, -.97, 1.4), X, Z, (1.12, 1.9, .07), HELL); brett(n, (0, -.5, 2.42), X, Vector((0, 1, .25)), (1.45, 1.4, .1), ROT)
kiste(n, (0, -.6, .62), (.9, .7, .35), HOLZ); lofti(n, ((.79, .28), (.84, .3)), 10, WEISS, 0, (0, -.5)); n.klump((0, -.5, .85), .13, DUNKEL, .2)
rad(n, (.44, -.35, 1.15), .12, .14, 8, WEISS); n.blatt((0, .02, 2.15), (0, 0, -1), .01, .01, ROT)
n.loft([n.ring((0, .1, 2.2), r, 5, .3, Y) for r in (.2, .1)], GOLD, True); brett(n, (0, .72, .62), X, Z, (.8, .35, .06), HELL); fertig(n, "RuKlo")
n = neu(45); rad(n, (0, 0, 0), .38, .16, 11, lambda p: hell(HELL if abs(p.x) > .07 and p.length < .33 else HOLZ2, random.uniform(.92, 1.08)), HOLZ); fertig(n, "RaHolz")
n = neu(46); rad(n, (0, 0, 0), .42, .3, 8, bunt(GRAU, GRAU2), DUNKEL); fertig(n, "RaStein")
n = neu(47); rad(n, (0, 0, 0), .4, .2, 12, lambda p: hell(GELB if abs(p.x) > .08 else lin('f0a830'), random.uniform(.95, 1.05)), ROT)
for i in range(4): a = i * 1.57; [brett(n, (s * .105, math.cos(a) * .24, math.sin(a) * .24), Y, Z, (.1, .1, .03), lin('d89a28')) for s in (-1, 1)]
fertig(n, "RaKaese")
n = neu(48); n.loft([n.ring(X * s * .035, r, 14, 0, X) for s, r in ((-1, .4), (-1, .45), (1, .45), (1, .4), (-1, .4))], DUNKEL, False)
for i in range(5): a = i * math.pi / 5; stange(n, (0, math.cos(a) * .41, math.sin(a) * .41), (0, -math.cos(a) * .41, -math.sin(a) * .41), .012, METALL, 3)
n.klump((0, 0, 0), .07, ROT); fertig(n, "RaRad")
n = neu(49); [n.rohr([(s * .25, .55, 0), (s * .3, .3, .22), (s * .16, .05, .34)], [.025] * 3, 4, SEIL) for s in (-1, 1)]; stange(n, (-.4, .55, 0), (.4, .55, 0), .045, HOLZ, 5); fertig(n, "LeSeil")
n = neu(50); stange(n, (0, .5, -.1), (0, .1, .5), .04, HELL, 5); n.kugel((0, .04, .62), .16, 8, 5, HELL, 0, 1, .7); fertig(n, "LeLoeffel")
n = neu(51); stange(n, (0, .55, -.1), (0, .28, .36), .04, METALL, 5); n.loft([n.ring((0, .28, .36), r, 12, 0, (0, -.5, .86)) for r in (.27, .2)], DUNKEL, False); n.loft([n.ring((0, .275, .345), r, 12, 0, (0, -.5, .86)) for r in (.2, .27)], DUNKEL, False)
n.klump((0, .28, .37), .07, ROT); [stange(n, (0, .28, .36), (math.cos(a) * .24, .28 + math.sin(a) * .2, .36 + math.sin(a) * .12), .02, METALL, 3) for a in (.5, 2.6, 4.7)]; fertig(n, "LeTraktor")
n = neu(52); stange(n, (0, -1.0, .4), (0, -1.15, 1.75), .05, HOLZ, 5); kiste(n, (0, -1.18, 1.75), (.22, .4, .22), ROT); fertig(n, "QuProp")
n = neu(53); [brett(n, (s * .45, 0, 0), X, Vector((0, .5, s * .87)), (.9, .2, .04), (GELB, WEISS)[s > 0]) for s in (-1, 1)]; n.klump((0, 0, 0), .1, ROT); fertig(n, "QuBlatt")
n = neu(54); stange(n, (0, 0, 0), (0, 0, 1.5), .035, HOLZ, 5); q = [n.ring((0, 0, z), r, 8, 0) for z, r in ((1.12, 1.15), (1.38, .85), (1.55, .4), (1.6, .02))]
for a, b in zip(q, q[1:]):
    for i in range(8): j = (i + 1) % 8; n.viereck(a[i], a[j], b[j], b[i], (ROT, CREME)[i % 2])
n.klump((0, 0, 1.65), .06, GOLD); fertig(n, "QuSchirm")
n = neu(55); kiste(n, (0, 0, .75), (.5, .1, .08), HOLZ); [stange(n, (s * .24, 0, 0), (s * .24, 0, .75), .035, HOLZ, 4) for s in (-1, 1)]; lofti(n, ((.2, .24), (.26, .22), (.55, .15), (.66, .06)), 9, bunt(GOLD, a=.94, b=1.08)); n.klump((0, 0, .18), .07, TINTE); fertig(n, "QuGlocke")
n = neu(56); n.kugel((0, .1, 0), .3, 9, 6, bunt(ROT, a=.95, b=1.05), 0, 1, .9); n.klump((-.24, .05, .1), .13, ROT); n.loft([n.ring((0, y, 0), r, 9, 0, Y) for y, r in ((-.32, .19), (-.12, .22))], WEISS, True, True); fertig(n, "QuFaust")
n = neu(57); n.rohr([(math.cos(i * 1.3) * .11, i / 12, math.sin(i * 1.3) * .11) for i in range(13)], [.02] * 13, 3, METALL); fertig(n, "QuFeder")   # 1 m lang nach vorn

# ---------------------------------------------------------------- Limbo: Stumpf mit Kerbe und der Stamm, Drehpunkt am Anfang, 8,5 m
n = neu(60); lofti(n, ((-.3, .75), (0, .62), (.55, .5), (.7, .48)), 10, bunt(HOLZ, HOLZ2)); scheibe(n, .71, .44, 10, HELL); kiste(n, (0, -.7, 1.0), (.5, .35, 2.6), HOLZ2); fertig(n, "LiStumpf")
n = neu(61); n.rohr([(0, 0, 0), (2.5, 0, 0), (6, 0, .02), (8.6, 0, 0)], [.36, .33, .28, .2], 9, lambda p: hell(HOLZ if random.random() < .65 else HOLZ2, random.uniform(.9, 1.08)), True, True)
for m, r in (((8.8, 0, 0), .95), ((8.2, .5, .3), .6), ((8.3, -.5, .1), .62), ((9.5, 0, .1), .6)): n.klump(m, r, bunt(GRUEN, GRUEN2)())
for i in range(5): brett(n, (2.8 + .7 * i, 0, 0), X, Y, (.18, .74, .74), (ROT, WEISS)[i % 2])
auge(n, (1.6, .3, .1), .15); auge(n, (2.05, .3, .1), .15); n.rohr([(1.6, .36, -.12), (1.85, .37, -.2), (2.1, .36, -.12)], [.03] * 3, 4, TINTE); fertig(n, "LiStamm")

# ---------------------------------------------------------------- Stille Post: hohler Stamm als Flüster-Rohr, Schild fürs Camp
n = neu(65)
n.rohr([(-1.7, 0, .95), (-.6, 0, 1.05), (.6, .06, 1.0), (1.7, 0, .95)], [.42, .4, .4, .42], 10, lambda p: hell(HOLZ if random.random() < .6 else HOLZ2, random.uniform(.9, 1.08)), False)
for s in (-1, 1):
    n.loft([n.ring((s * 1.7, 0, .95), r, 10, 0, X * s) for r in (.42, .3)], HELL, False); n.loft([n.ring((s * 1.62, 0, .95), .31, 10, 0, X * s)], DUNKEL, True)
    n.rohr([(s * 1.7, 0, .95), (s * 2.0, 0, 1.0), (s * 2.25, 0, 1.05)], [.3, .42, .62], 10, GOLD, False)
    brett(n, (s * .9, 0, .3), X, Y, (.3, .9, .6), HOLZ2)
n.klump((.3, .1, 1.45), .22, GRUEN2); lofti(n, ((1.4, .06), (1.6, .05)), 6, CREME, 0, (-.4, 0)); n.kugel((-.4, 0, 1.6), .16, 8, 4, ROT, .5); fertig(n, "PoRohr")
n = neu(66)
for x in (-1.0, 1.0): stange(n, (x, 0, 0), (x, 0, 2.2), .08, HOLZ, 6)
brett(n, (0, 0, 1.5), X, Z, (2.5, 1.15, .1), HELL); brett(n, (0, -.03, 1.5), X, Z, (2.7, 1.32, .07), HOLZ2); brett(n, (0, .02, 2.27), X, Vector((0, 1, -.4)), (2.9, .5, .07), ROT)
n.kugel((1.15, .1, 2.05), .16, 8, 5, METALL); fertig(n, "PoSchild")
n = neu(67); lofti(n, ((0, .24), (.4, .3), (.42, .28)), 10, bunt(HOLZ, HELL)); lofti(n, ((.36, .27), (.48, .12)), 9, bunt(GELB, HELL)); n.rohr([(-.29, 0, .4), (-.2, 0, .68), (.2, 0, .68), (.29, 0, .4)], [.018] * 4, 4, GRAU2); fertig(n, "MaEimer")

# ---------------------------------------------------------------- Riesen-Kostüm: Kuh Knut. Gürtel bei z = .9, Beine kommen von den Spielern
FL = lambda p: hell(TINTE if (math.sin(p.x * 2.6 + 1) + math.sin(p.y * 2.2) + math.sin(p.z * 3.1)) > .95 else WEISS, random.uniform(.95, 1.04))
n = neu(70); leib(n, [(-.75, 1.75, .82, .85), (-.2, 1.75, .86, .92), (.35, 1.8, .7, .8), (.6, 1.95, .45, .55)], 13, FL); n.rohr([(0, .4, 2.1), (0, .7, 2.6), (0, .85, 2.9)], [.5, .42, .36], 9, FL); fertig(n, "KoVorn")
n = neu(71)                                                              # Kopf, Drehpunkt im Hals
leib(n, [(-.35, .12, .42, .42), (.2, .12, .5, .46), (.7, 0, .42, .34), (1.05, -.08, .46, .34), (1.2, -.08, .36, .26)], 11, lambda p: hell(lin('ffb8c8'), random.uniform(.96, 1.04)) if p.y > .8 else FL(p))
for s in (-1, 1): auge(n, (s * .3, .42, .42), .2); n.blatt((s * .4, -.1, .3), (s, 0, -.1), .65, .4, TINTE if s > 0 else WEISS, .3); n.rohr([(s * .25, -.05, .5), (s * .45, 0, .8), (s * .38, .05, 1.0)], [.08, .06, .02], 6, CREME); n.klump((s * .17, 1.18, 0), .07, TINTE)
n.klump((0, .1, .6), .2, HOLZ, .8); n.rohr([(-.25, 1.12, -.28), (0, 1.18, -.36), (.25, 1.12, -.28)], [.03] * 3, 4, TINTE); lofti(n, ((-.75, .15), (-.7, .14), (-.55, .1), (-.48, .03)), 8, GOLD, 0, (0, -.05)); fertig(n, "KoKopf")
n = neu(72); leib(n, [(-.65, 1.7, .55, .6), (-.4, 1.72, .84, .85), (.2, 1.75, .88, .92), (.75, 1.75, .82, .85)], 13, FL); n.kugel((0, .1, .82), .32, 8, 5, lin('ffb8c8'), 0, 1, .7); [n.klump((x, .1 + y, .6), .07, lin('ff9ab0')) for x in (-.12, .12) for y in (-.12, .12)]; fertig(n, "KoHinten")
n = neu(73); n.rohr([(0, 0, 0), (0, -.12, -.5), (0, -.1, -1.0)], [.05, .04, .04], 5, WEISS); n.klump((0, -.1, -1.1), .16, TINTE); fertig(n, "KoSchwanz")
n = neu(74); n.loft([n.ring((0, y, 1.75), .83, 13, 0, Y) for y in (0, .33, .66, 1.0)], lambda p: hell(CREME if int(p.y * 9) % 2 else WEISS, random.uniform(.95, 1.03)), False); fertig(n, "KoMitte")   # dehnt sich, 1 m
n = neu(75); kiste(n, (0, 0, .4), (1.9, 1.0, .8), HOLZ); brett(n, (0, -.5, 1.1), X, Vector((0, -.3, 1)), (1.95, 1.0, .12), HELL); kiste(n, (0, 0, .82), (1.7, .8, .1), TINTE); [kiste(n, (x, 0, .42), (.1, 1.04, .84), GOLD) for x in (-.7, .7)]
n.klump((-.4, .1, .95), .3, WEISS); n.klump((.3, 0, .95), .3, TINTE); n.klump((.1, .2, 1.0), .2, lin('ffb8c8')); fertig(n, "KoTruhe")

# ---------------------------------------------------------------- Yeti, sitzt. Fuß und Socke mit Ferse im Ursprung, Zehen nach oben vorn
FE = bunt(lin('eef4fa'), lin('d9e6f2'), lin('c8d8ea')); HA = lin('8fb4d8')
def zotteln(n, m, r, k, lang, h=0.0):
    for i in range(k): w = i * 360 / k + random.uniform(-9, 9); n.blatt(Vector(m) + P(w, r, h), P(w, .5, -1), lang, .42, FE(), .25, .15, 1)
n = neu(80); n.kugel((0, 0, 1.75), 1.75, 13, 8, FE, 0, 1, 1.05); n.kugel((0, .75, 1.55), 1.25, 11, 6, lambda p: hell(HA, random.uniform(.96, 1.05)), .1, .9)
for h, r in ((2.9, 1.2), (2.2, 1.68), (1.4, 1.72), (.7, 1.5)): zotteln(n, (0, 0, 0), r, 13, .8, h)
fertig(n, "YeLeib")
n = neu(81); n.kugel((0, 0, .75), 1.05, 10, 6, FE, 0, 1, .95); n.kugel((0, .5, .62), .72, 9, 5, lambda p: hell(HA, random.uniform(.97, 1.05)), .08, .92); zotteln(n, (0, -.1, 0), .95, 12, .6, .95); zotteln(n, (0, 0, 0), .5, 8, .5, 1.72)
for s in (-1, 1): auge(n, (s * .33, 1.02, .82), .2); n.rohr([(s * .55, 1.0, 1.12), (s * .22, 1.12, 1.2)], [.05, .05], 5, FE())
n.kugel((0, 1.18, .58), .17, 8, 5, lin('5f7fae')); n.rohr([(-.35, 1.08, .32), (0, 1.17, .2), (.35, 1.08, .32)], [.035] * 3, 4, TINTE); [kiste(n, (x, 1.16, .2), (.1, .06, .13), WEISS) for x in (-.13, .13)]; fertig(n, "YeKopf")
n = neu(82); n.rohr([(0, 0, 0), (0, .15, -.8), (0, .5, -1.55)], [.5, .46, .4], 8, FE); [n.blatt((math.cos(a) * .4, .15 + math.sin(a) * .4, -.4 - .5 * (i % 3)), (math.cos(a) * .4, math.sin(a) * .4, -1), .6, .4, FE(), .25, .1, 1) for i, a in enumerate(x * .7 for x in range(9))]
n.kugel((0, .62, -1.75), .42, 8, 5, HA); [n.rohr([(.28 * math.cos(a), .8 + .1 * abs(math.cos(a)), -1.9), (.36 * math.cos(a), 1.05, -2.05)], [.13, .1], 5, HA) for a in (.3, 1.2, 1.9, 2.8)]; fertig(n, "YeArm")
n = neu(83); n.rohr([(0, -1.7, .5), (0, -.9, .55), (0, 0, .5)], [.62, .55, .5], 9, FE); n.loft([[Vector((x * b, y, .45 + z * h)) for x, z in ((-1, -.6), (-.6, -1), (.6, -1), (1, -.6), (1, .7), (.5, 1), (-.5, 1), (-1, .7))] for y, b, h in ((-.1, .45, .45), (.2, .5, .55))], HA, True, True)
brett(n, (0, .22, .95), X, Z, (.95, 1.5, .5), lin('9fc3e6')); [n.kugel((-.42 + .21 * i, .3, 1.78 - .05 * abs(i - .5)), .17 - .012 * i, 7, 5, lin('7fa8e0')) for i in range(5)]
[n.blatt((x, -.2, .85), (x, -.4, .4), .5, .35, FE(), .3) for x in (-.4, 0, .4)]; fertig(n, "YeFuss")
for var, (a, b, c) in enumerate(((ROT, CREME, GRUEN), (BLAU, GELB, WEISS), (LILA, TUERKIS, ROSA))):     # Socke: Schaft nach hinten, Fuß nach oben (passt über YeFuss)
    n = neu(84 + var); q = lambda p, a=a, b=b, c=c: hell(c if p.z > 1.55 else (a if int((p.y if p.z < .75 else p.z) * 4 + 20) % 2 else b), random.uniform(.93, 1.05))
    n.loft([[Vector((x * .66, y, .5 + z * .62)) for x, z in ((-1, 0), (-.7, -.72), (0, -1), (.7, -.72), (1, 0), (.7, .72), (0, 1), (-.7, .72))] for y in (-1.5, -1.42, -1.15, -.9, -.6, -.3)], lambda p, a=a, q=q: hell(a, 1.05) if p.y < -1.2 else q(p), False)
    n.loft([[Vector((x * bb, .1 + y * t, z)) for x, y in ((-1, -.7), (-.6, -1), (.6, -1), (1, -.7), (1, .7), (.6, 1), (-.6, 1), (-1, .7))] for z, bb, t in ((-.12, .55, .42), (.3, .66, .6), (1.0, .64, .5), (1.6, .62, .45), (1.95, .5, .34), (2.08, .2, .12))], q, True, True); fertig(n, "YeSocke%d" % var)
n = neu(87); [n.klump((x, y, z), r, bunt(GRAU, lin('a9b4bd'))(), .8) for x, y, z, r in ((0, -.4, .3, 1.7), (1.5, -.9, .1, .9), (-1.6, -.7, .1, 1.0))]; [n.klump((x, y, z), r, WEISS, .45) for x, y, z, r in ((0, -.6, 1.35, 1.25), (1.5, -.9, .75, .7), (-1.6, -.7, .85, .75), (.9, .9, .05, .6), (-1.2, 1.1, .04, .7))]; fertig(n, "YeFels")
n = neu(88); [n.kugel((0, 0, 0), .34, 9, 6, bunt(ROT, a=.9, b=1.1))]; [n.rohr([(math.cos(a) * .33, math.sin(a) * .33 * math.cos(t), math.sin(a) * .33 * math.sin(t)) for a in (x * 1.05 for x in range(7))], [.03] * 7, 3, hell(ROT, 1.2)) for t in (.3, 1.6)]; fertig(n, "YeKnaeuel")

# ---------------------------------------------------------------- Ufo
n = neu(90); lofti(n, ((-.55, 1.0), (-.4, 1.7), (-.05, 3.1), (.12, 3.2), (.3, 3.0), (.75, 1.6), (.85, 1.4)), 18, lambda p: hell(METALL if p.z > .1 else GRAU2, random.uniform(.93, 1.07)))
n.kugel((0, 0, .8), 1.35, 12, 6, lin('8fe3d0'), .5, 1, .85); lofti(n, ((-.72, .95), (-.55, 1.0)), 12, glut(lin('c8ff9a')))
brett(n, (0, 2.95, .3), X, Vector((0, -.8, .5)), (1.3, .5, .05), GELB); [stange(n, (s * 1.3, -1.3, -.3), (s * 1.9, -1.9, -.9), .06, METALL, 4) for s in (-1, 1)]; fertig(n, "UfRumpf")
n = neu(91); [n.klump(P(i * 30, 3.12, .1), .17, glut((lin('ff7a6a'), lin('ffe27a'), lin('8affb0'))[i % 3]), 1, 0) for i in range(12)]; fertig(n, "UfLichter")
n = neu(92); AL = bunt(lin('8fd45a'), lin('7cc24a')); lofti(n, ((0, .22), (.35, .26), (.55, .12)), 8, TUERKIS); n.kugel((0, 0, .85), .42, 9, 5, AL, 0, 1, .85)
for s in (-1, 1): auge(n, (s * .17, .33, .92), .14); stange(n, (s * .15, 0, 1.15), (s * .28, 0, 1.5), .025, GRUEN2, 4); n.kugel((s * .28, 0, 1.52), .07, 6, 4, glut(GELB)); n.rohr([(s * .22, 0, .45), (s * .42, .15, .35)], [.05, .05], 5, AL)
fertig(n, "UfAlien")
n = neu(93); kiste(n, (0, 0, .28), (.6, .24, .42), (.45, .2, .08)); n.rohr([(-.1, 0, .49), (-.08, 0, .58), (.08, 0, .58), (.1, 0, .49)], [.02] * 4, 4, TINTE); [n.klump((x, .13, z), .07, c, .3) for x, z, c in ((-.18, .36, GELB), (.12, .2, TUERKIS), (.2, .4, ROSA))]; fertig(n, "UfKoffer")
n = neu(94); [n.rohr([(s * .08, 0, .1), (s * .16, 0, .32), (s * .22, .03, .45)], [.02] * 3, 4, METALL) for s in (-1, 1)]; [n.kugel((s * .22, .03, .48), .07, 6, 4, glut(GELB)) for s in (-1, 1)]; n.loft([n.ring((0, 0, z), .27, 10, 0) for z in (.04, .11)], METALL, False); fertig(n, "UfHaarreif")
# Andenken vom Mars: Eiswaffel-Lampe, Mars-Stein, Schneekugel, Wackel-Alien, Ufo-Modell
n = neu(95); n.klump((0, 0, .2), .26, bunt(lin('d9603a'), lin('b8482c'))()); [n.klump(P(w, .2, .3), .07, lin('8a3420')) for w in (20, 150, 260)]; fertig(n, "UfAnd0")
n = neu(96); lofti(n, ((0, .24), (.12, .2)), 10, HOLZ2); n.kugel((0, 0, .32), .24, 10, 6, lin('bfeaf5')); lofti(n, ((.2, .16), (.24, .17)), 10, WEISS); fertig(n, "UfAnd1")
n = neu(97); lofti(n, ((0, .16), (.05, .16)), 9, ROT); n.rohr([(0, 0, .05), (.03, 0, .15), (-.03, 0, .22)], [.03] * 3, 4, METALL); n.kugel((0, 0, .38), .18, 8, 5, AL); [auge(n, (s * .08, .14, .41), .06) for s in (-1, 1)]; fertig(n, "UfAnd2")

if __name__ == "__main__":
    print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
    S = lambda f: Matrix.Scale(f, 4)
    wagen = lambda ru, ra, le, x: [(ru, T((x, 0, 0))), (le, T((x, .25, .75)))] + [(ra, T((x + a, b, .4))) for a in (-.66, .66) for b in (-.8, .8)]
    BILD = {
        "kullertal": [("KuTor", EINS)] + wagen("RuKiste", "RaRad", "LeTraktor", 3.6) + [("KuFass", T((-3.4, 3.2, .55)))],
        "yeti": [("YeFels", EINS), ("YeLeib", T((0, 0, .9))), ("YeKopf", T((0, .1, 3.9))), ("YeArm", T((-1.5, .2, 3.3))), ("YeArm", T((1.5, .2, 3.3))), ("YeFuss", T((-.8, 2.4, 0))), ("YeSocke0", T((.8, 2.4, 0)))],
        "a_wagen": wagen("RuKiste", "RaHolz", "LeSeil", 0) + wagen("RuStamm", "RaStein", "LeLoeffel", 2.5) + wagen("RuWanne", "RaKaese", "LeTraktor", 5) + wagen("RuBanane", "RaRad", "LeSeil", 7.5) + wagen("RuKlo", "RaHolz", "LeSeil", 10) + [("QuProp", EINS), ("QuBlatt", T((0, -1.4, 1.75))), ("QuSchirm", T((2.5, -.9, .9))), ("QuGlocke", T((5, 1.2, 1.1))), ("QuFeder", T((7.5, 1.2, .7))), ("QuFaust", T((7.5, 2.4, .7))), ("HiHuhn", T((10, .9, .6)))],
        "a_hind": [(m, T((i * 3.2, 0, 0))) for i, m in enumerate(("HiHuhn", "HiKapi", "HiHeu", "HiPilz", "HiSeife", "HiPfuetze", "HiSchaum", "HiSchanze", "HiPfeil"))] + [("HiFels", T((33, 0, 0)))],
        "a_tal": [(m, T((i * 6.5, 0, 0))) for i, m in enumerate(("KuZaun", "KuBaum", "KuTanne", "KuTribuene", "KuWerkstatt", "KuPodest", "KuRegal"))] + [("KuBogen", T((50, 0, 0)))],
        "a_spiel": [("LiStumpf", EINS), ("LiStamm", T((0, 0, 1.2)) @ R(-.3, 4, 'Y')), ("PoRohr", T((14, 0, 0))), ("PoSchild", T((18.5, 0, 0))), ("MaEimer", T((21, 0, 0))), ("KoTruhe", T((23, 0, 0)))],
        "a_kuh": [("KoVorn", T((0, 1, 0))), ("KoMitte", T((0, -.7, 0))), ("KoHinten", T((0, -1.4, 0))), ("KoKopf", T((0, 1.9, 2.95))), ("KoSchwanz", T((0, -2.0, 2.1)))],
        "a_ufo": [("UfRumpf", T((0, 0, 3))), ("UfLichter", T((0, 0, 3))), ("UfAlien", T((3.5, 1, 0))), ("UfKoffer", T((4.6, 1, 0))), ("UfHaarreif", T((5.5, 1, 0))), ("UfAnd0", T((6.3, 1, 0))), ("UfAnd1", T((7, 1, 0))), ("UfAnd2", T((7.7, 1, 0))), ("KuPokal0", T((8.5, 1, 0))), ("KuPokal1", T((9.2, 1, 0)))],
    }
    if len(sys.argv) < 2: raus(os.path.join(D, "..", "models", "kuller216.glb"), list(out.values()))
    for z, teile in BILD.items():
        if z.startswith("a_") and len(sys.argv) < 2: continue
        objs = []
        for name, xf in teile: k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
        p = os.path.join(sys.argv[1], z + ".png") if len(sys.argv) > 1 else os.path.join(D, "..", "icons", "sz_%s.png" % z)
        render_icon(p, objs, 800 if len(sys.argv) > 1 else 480, cam_dir=(.7, 1.6, .6))
        for o in objs: bpy.data.objects.remove(o)
        if len(sys.argv) < 2: subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
