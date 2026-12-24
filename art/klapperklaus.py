# vv-mitte, Zone 3: Klapper-Klaus (spaet_klaus.gd) -> models/klapperklaus.glb, icons/sz_3.png.
# Ein Saurier-Gerippe, dessen acht Rippen ein Xylofon sind. Der Kopf schaut nach +X, vorne (+Y) ist der Weg.
from kit183 import *

BEIN = lin('efe3c4'); BEIN2 = lin('dccb9f'); BEIN3 = lin('c4ae7d'); DUNKEL = lin('4a3a2c'); HOLZ = lin('8a5a34'); HOLZ2 = lin('6b4427'); MOOS = lin('6d9a3a'); MOOS2 = lin('557f30'); STEIN = lin('9a968a'); STEIN2 = lin('807c72'); ROT = lin('d9423a'); WEISS = lin('fff8ea'); FARN = lin('5aa03a')
FARBEN = ['d9423a', 'ef7d2a', 'f2c12e', '6cb33f', '2fa58d', '2f86c8', '6a57c0', 'd3559a']   # wie FARBEN in spaet_klaus.gd
KN = bunt(BEIN, BEIN2, a=.94, b=1.05)
ABST = .74                     # Rippen-Abstand, wie in spaet_klaus.gd
HUEFTE = 3.3


def knochen(n, a, b, r, k=7, ende=1.55):
    """Knochen mit dicken Enden"""
    a, b = Vector(a), Vector(b); d = b - a
    n.rohr([a - d.normalized() * r * .5, a, a + d * .14, a + d * .5, b - d * .14, b, b + d.normalized() * r * .5], [r * .8, r * ende, r * 1.05, r * .8, r * 1.05, r * ende, r * .8], k, KN)
    n.rohr([a - d.normalized() * r * .3, a - d.normalized() * r * .52], [r * .9, r * .3], k, BEIN2)


def wirbel(n, m, r, d, dorn=.0):
    d = Vector(d).normalized(); m = Vector(m)
    n.rohr([m - d * r * .75, m - d * r * .5, m + d * r * .5, m + d * r * .75], [r * .7, r, r, r * .7], 8, KN)
    n.rohr([m - d * r * .7, m - d * r * .78], [r * .72, r * .2], 8, BEIN3)
    if dorn: n.rohr([m + Vector((0, 0, r * .6)), m + Vector((-.06, 0, r + dorn))], [r * .5, r * .22], 5, bunt(BEIN2, BEIN3))


# ---- Rückgrat mit Becken und Schulter. Ursprung = Hüfthöhe, Mitte der Rippen
n = neu(1)
for i in range(11):
    x = -3.7 + i * .74; z = .28 * math.sin((x + 3.7) / 7.4 * math.pi)
    wirbel(n, (x, 0, z), .3, (1, 0, .12 * math.cos((x + 3.7) / 7.4 * math.pi)), .34)
for s in (-1, 1):
    n.loft([n.ring((x, s * y, z), r, 7, 0, (0, s, -.5)) for x, y, z, r in ((-3.1, .15, .05, .5), (-3.1, .5, -.05, .62), (-3.05, .8, -.3, .42))], KN, True)      # Becken
    n.loft([n.ring((x, s * y, z), r, 7, 0, (0, s, -.8)) for x, y, z, r in ((3.2, .2, .1, .32), (3.25, .6, -.25, .42), (3.35, .85, -.75, .26))], KN, True)     # Schulterblatt
for i in range(4):                                                                   # Hals
    t = i / 3; wirbel(n, (3.95 + t * .75, 0, .35 + t * 1.15), .27 - t * .02, (.5, 0, .8), .2)
fertig(n, "Rueckgrat")

# ---- acht Rippen: Ursprung oben am Rückgrat, vorne ein buntes Band
for i in range(8):
    n = neu(10 + i); g = 1.0 - abs(i - 3.6) * .055; f = lin(FARBEN[i])
    for s in (-1, 1):
        pf = [Vector((0, s * y * g, z * g)) for y, z in ((.12, 0), (.62, -.05), (1.08, -.5), (1.2, -1.1), (.98, -1.7), (.55, -2.05))]
        n.rohr(pf, [.13, .17, .19, .19, .17, .09], 7, KN); n.rohr([pf[0], pf[0] - (pf[1] - pf[0]) * .02], [.12, .05], 7, BEIN3)
        a, b = pf[2], pf[3]; n.rohr([a + (b - a) * .05, a + (b - a) * .1, a + (b - a) * .95, b + (pf[4] - b) * .12, b + (pf[4] - b) * .16], [.17, .235, .235, .23, .16], 8, bunt(f, a=.94, b=1.06))
    fertig(n, "Rippe%d" % i)

# ---- Schädel, Ursprung am Hals. Große runde Augenhöhlen, ein Farn als Frisur, Zahnlücke
n = neu(3)
def quad(x, y, z, b, h): return [Vector((x, y + sy * b, z + sz * h)) for sy, sz in ((-1, -1), (-.5, -1.12), (.5, -1.12), (1, -1), (1.05, .3), (.6, 1), (-.6, 1), (-1.05, .3))]
n.loft([quad(*q)[::-1] for q in ((-.25, 0, .3, .3, .3), (.05, 0, .42, .72, .6), (.75, 0, .45, .74, .62), (1.05, 0, .32, .56, .42), (1.9, 0, .24, .5, .34), (2.35, 0, .2, .36, .24))][::-1], KN, True, True)
for s in (-1, 1):
    m = Vector((.62, s * .72, .62))
    n.rohr([m, m + Y * s * .06 if False else m + Vector((0, s * .1, 0))], [.36, .34], 12, DUNKEL)
    n.rohr([m + Vector((0, s * .02, 0)), m + Vector((0, s * .15, 0)), m + Vector((0, s * .1, 0))], [.45, .42, .33], 12, bunt(BEIN2), False)
    n.kugel(m + Vector((.04, s * .08, 0)), .19, 8, 5, WEISS); n.kugel(m + Vector((.09, s * .23, .02)), .085, 7, 4, DUNKEL)
    n.kugel((2.2, s * .2, .44), .07, 6, 3, DUNKEL)
    for i in range(6):
        if s == 1 and i == 3: continue                                               # Zahnlücke
        x = 1.0 + i * .24; b = .5 - i * .035; n.rohr([(x, s * b, -.06), (x + .02, s * b, -.16), (x + .03, s * b, -.38)], [.1, .1, .02], 5, WEISS)
alt = len(n.f)
for w in (-40, 0, 45, 95, 160, -110): n.blatt((.3, 0, 1.0), Vector((math.cos(math.radians(w)) * .7, math.sin(math.radians(w)) * .7, .9)), 1.25, .34, hell(FARN, random.uniform(.85, 1.2)), .2, 1.3, 3)
for a, b, c in list(n.f[alt:]): n.tri(n.v[c], n.v[b], n.v[a], hell(FARN, .8))     # von unten sieht man die Frisur auch
fertig(n, "Schaedel")
n = neu(4)
n.loft([quad(*q)[::-1] for q in ((-.1, 0, -.1, .5, .16), (.7, 0, -.12, .52, .17), (1.6, 0, -.08, .42, .14), (1.95, 0, -.04, .28, .1))][::-1], bunt(BEIN2, BEIN), True, True)
for s in (-1, 1):
    for i in range(5): x = .85 + i * .24; b = .42 - i * .03; n.rohr([(x, s * b, .0), (x, s * b, .22)], [.08, .015], 5, WEISS)
fertig(n, "Kiefer")

# ---- Schwanz-Stück (vier hängen hintereinander), Bein, Ärmchen
n = neu(5)
for i in range(3): wirbel(n, (-.35 - i * .56, 0, 0), .27 - i * .025, (1, 0, 0), .2)
fertig(n, "Schwanz")
n = neu(6)
knochen(n, (0, 0, 0), (.75, 0, -1.35), .22); knochen(n, (.75, 0, -1.4), (-.25, 0, -2.55), .17); knochen(n, (-.25, 0, -2.55), (.1, 0, -3.12), .13)
for w in (-28, 0, 28): d = Vector((math.cos(math.radians(w)), math.sin(math.radians(w)), 0)); n.rohr([Vector((.05, 0, -3.1)), Vector((.05, 0, -3.13)) + d * .5, Vector((.05, 0, -3.18)) + d * .85], [.15, .13, .1], 6, KN); n.rohr([Vector((.05, 0, -3.18)) + d * .85, Vector((.05, 0, -3.27)) + d * 1.12], [.1, .02], 5, DUNKEL)
fertig(n, "Bein")
n = neu(7)
knochen(n, (0, 0, 0), (-.25, 0, -.6), .1, 6); knochen(n, (-.25, 0, -.62), (.3, 0, -.9), .08, 6)
for s in (-1, 0, 1): n.rohr([(.32, 0, -.9), (.5, s * .1, -.93), (.58, s * .13, -1.05)], [.05, .045, .01], 4, BEIN2)
fertig(n, "Arm")

# ---- Boden: Steinplatten, Moos, Farne. Pult mit Tafel vorne links, zwei Schlägel aus Knochen
n = neu(8)
for i in range(15): w = i * 24; n.klump(P(w, 5.6 + random.uniform(-.4, .5), -.02), random.uniform(.35, .75), bunt(STEIN, STEIN2) if i % 3 else bunt(MOOS, MOOS2), .5, .2)
for x, y in ((-3.0, 1.0), (-3.0, -1.0)): n.loft([n.ring((x, y, z), r, 9) for z, r in ((-.1, .85), (.03, .75))], bunt(STEIN, STEIN2), True)
for w in (-62, -115, 62, 118, 150, -150):
    for i in range(6): n.blatt(P(w, 5.2, .1), P(i * 60 + w, 1, 1.0), 1.5, .34, hell(FARN, random.uniform(.8, 1.15)), .2, 1.4, 3)
fertig(n, "Boden")
n = neu(9)                                                                          # Tafel: 2.6 breit, Mitte auf 1.55, lehnt zurück
for s in (-1, 1): n.rohr([(s * 1.1, -.25, 0), (s * 1.1, 0, 2.15)], [.09, .07], 6, bunt(HOLZ2))
d = Vector((0, .115, .993)); brett(n, (0, .02, 1.5), X_ := Vector((1, 0, 0)), d, (2.6, 1.15, .1), HOLZ)
for s in (-1, 1): brett(n, Vector((0, .02, 1.5)) + d * s * .6, X_, d, (2.76, .12, .17), HOLZ2)
fertig(n, "Tafel")
n = neu(12)
n.rohr([(0, 0, 0), (0, 0, .9)], [.045, .06], 6, BEIN2); n.kugel((0, 0, 1.0), .17, 8, 5, ROT)
fertig(n, "Schlaegel")

A = T((0, 0, HUEFTE))
ob = [("Boden", EINS), ("Rueckgrat", A), ("Schaedel", A @ T((4.75, 0, 1.75)) @ R(-.6, 4, 'Z')), ("Kiefer", A @ T((4.95, 0, 1.68)) @ R(-.6, 4, 'Z') @ R(.28, 4, 'Y')), ("Tafel", T((-6.2, 2.6, 0)) @ R(.4, 4, "Z"))]
ob += [("Rippe%d" % i, A @ T(((3.5 - i) * ABST, 0, .2))) for i in range(8)]
ob += [("Bein", A @ T((-3.1, s * .85, -.15))) for s in (-1, 1)] + [("Arm", A @ T((3.4, s * .85, -.8))) for s in (-1, 1)]
m = A @ T((-4.0, 0, 0))
for i in range(4): ob.append(("Schwanz", m @ Matrix.Scale(.86 ** i, 4))); m = m @ T((-1.72 * .86 ** i, 0, 0)) @ R(.12, 4, 'Y')
ende("klapperklaus", 3, ob, (.35, 1.6, .3), [(.35, 1.6, .25), (1.3, 1.2, .35), (-.8, 1.4, .4)])
