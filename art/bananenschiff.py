# vv-mitte, Zone 5: das Bananenschiff (spaet_banane.gd) -> models/bananenschiff.glb, icons/sz_5.png.
# Eine halb geschälte Riesenbanane hängt als Schiffschaukel in einem Gerüst. Drehpunkt = Mitte der Achse, die Banane liegt auf dem Kreis R darunter.
from kit183 import *

GELB = lin('ffd23a'); GELB2 = lin('f2b724'); GELB3 = lin('d99a1c'); GRUEN = lin('8fae3a'); BRAUN = lin('6d4a26'); CREME = lin('fff0c2'); CREME2 = lin('f3dca0'); HOLZ = lin('8a5a34'); HOLZ2 = lin('6b4427'); HELL = lin('c98d55'); SEIL = lin('e0c48a'); ROT = lin('d2452f'); BLAU = lin('2f86b8'); WEISS = lin('fbf4e2'); EISEN = lin('6b7178')
X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
R0 = 7.2; HOEHE = 9.3       # wie in spaet_banane.gd


def am(w, r=R0, y=0.0):
    """Punkt am Bogen: w Grad aus der Tiefe nach +X, Ursprung = Achse"""
    a = math.radians(w); return Vector((math.sin(a) * r, y, -math.cos(a) * r))


# ---- Gerüst: vorne und hinten je ein A aus dicken Stämmen, oben die Achse, Wimpel. Ursprung am Boden
n = neu(1)
for s in (-1, 1):
    y = s * 2.7
    for t in (-1, 1):
        n.rohr([(t * 4.6, y + s * .5, -.2), (t * 2.2, y + s * .2, 4.8), (t * .2, y, HOEHE + .35)], [.42, .36, .3], 8, bunt(HOLZ, HOLZ2))
        n.loft([n.ring((t * 4.6, y + s * .5, z), r, 9) for z, r in ((-.1, .95), (.25, .85), (.5, .5))], bunt(lin('8d8f86'), lin('777a72')), True)
    stange(n, (-3.4, y + s * .32, 2.7), (3.4, y + s * .32, 2.7), .2, HOLZ2, 7)
    n.klump((0, y, HOEHE + .1), .62, HOLZ2, 1, .06)
    for i in range(5): n.rohr([(-.35 + i * .02, y - .28 + i * .14, HOEHE - .4), (.35, y - .28 + i * .14, HOEHE + .4)], [.05, .05], 4, SEIL)
stange(n, (0, -3.3, HOEHE), (0, 3.3, HOEHE), .2, EISEN, 9)
for s in (-1, 1): n.klump((0, s * 3.35, HOEHE), .32, GELB2, 1, .05)
for s in (-1, 1):                       # Wimpel an den vorderen und hinteren Beinen
    for t in (-1, 1):
        for i in range(6):
            f = (i + .5) / 6; p = Vector((t * (.4 + 3.9 * f), s * 3.35, HOEHE + .1 - 8.2 * f - .5 * math.sin(f * math.pi)))
            c = (ROT, GELB, BLAU, WEISS)[i % 4]
            a, b, e = Vector((-.24, 0, .1)), Vector((.24, 0, .1)), Vector((0, 0, -.5)); o = Vector((0, .025, 0)); n.tri(p + a + o, p + e + o, p + b + o, c); n.tri(p + a - o, p + b - o, p + e - o, c)
fertig(n, "Geruest")

# ---- Banane: Ursprung = Achse. Halbe Röhre von -52 bis +52 Grad, innen creme, Rand oben, Bänke, Stangen zur Achse
n = neu(2)
K = 26; BIS = 52
def dick(w): return 1.25 * (1 - (abs(w) / 66.0) ** 2.6) + .1
def quer(w, f, tief=0.0):
    """Punkt der Schale: f 0..1 von der vorderen Kante unten herum zur hinteren"""
    a = math.radians(-100 + 200 * f); d = dick(w) - tief
    k = 1.0 + .06 * (abs(math.sin(a * 2.5)) - .5)      # leichte Kanten wie bei einer echten Banane
    return am(w, R0 + math.cos(a) * d * k * .95, math.sin(a) * d * k)
def schale(tief, col, aussen):
    M_ = 14
    for i in range(K):
        w0, w1 = -BIS + 2 * BIS * i / K, -BIS + 2 * BIS * (i + 1) / K
        for j in range(M_):
            a, b, c, d = quer(w0, j / M_, tief), quer(w1, j / M_, tief), quer(w1, (j + 1) / M_, tief), quer(w0, (j + 1) / M_, tief)
            f = col(w0, j)
            if aussen: n.viereck(a, b, c, d, f)
            else: n.viereck(d, c, b, a, f)
def gelb(w, j):
    kante = j in (2, 3, 7, 10, 11); c = GELB3 if kante else random.choice((GELB, GELB, GELB2))
    if abs(w) > 44: c = GRUEN if w < 0 else GELB3
    if random.random() < .025: c = BRAUN
    return hell(c, random.uniform(.92, 1.06))
schale(0, gelb, True); schale(.16, lambda w, j: hell(random.choice((CREME, CREME2)), random.uniform(.95, 1.04)), False)
for f in (0, 1):                       # Rand
    for i in range(K):
        w0, w1 = -BIS + 2 * BIS * i / K, -BIS + 2 * BIS * (i + 1) / K
        q = [quer(w0, f), quer(w1, f), quer(w1, f, .16), quer(w0, f, .16)]
        if f == 0: q.reverse()
        n.viereck(*q, CREME); n.viereck(*q[::-1], CREME)
# linkes Ende: Stiel. Rechtes Ende: die Frucht schaut heraus, drei Schalen-Lappen hängen herunter
n.rohr([am(-46), am(-56), am(-64, R0 - .1), am(-73, R0 - .45)], [.95, .62, .34, .3], 9, bunt(GRUEN, GELB2)); n.loft([n.ring(am(-73.5, R0 - .47), .33, 9, 0, am(-80) - am(-73))], BRAUN, True)
n.rohr([am(43), am(52), am(62, R0 - .05), am(70, R0 - .2), am(75, R0 - .3)], [1.0, .84, .72, .5, .12], 9, bunt(CREME, CREME2))
for a in (-1, 0, 1):
    b = am(52, R0 + (.75 if a == 0 else .1), a * .95); z = [b, b + Vector((.9, a * .55, -.35 if a == 0 else .15)), b + Vector((1.5, a * 1.0, -1.1 if a == 0 else -.7)), b + Vector((1.35, a * 1.2, -2.1 if a == 0 else -1.7))]
    for i, (p, q) in enumerate(zip(z, z[1:])):
        br = (.75, .8, .6, .1); s = Vector((0, 1, 0)) if a == 0 else Vector((.55, 0, .8))
        v = [p - s * br[i], p + s * br[i], q + s * br[i + 1], q - s * br[i + 1]]
        n.viereck(*v, hell(GELB, 1 - i * .06)); n.viereck(*v[::-1], hell(CREME2, 1 - i * .05))
for w in (-33, -14, 14, 33):           # vier Bänke quer
    m = am(w, R0 - .12); r = am(w).normalized(); t = Vector((math.cos(math.radians(w)), 0, math.sin(math.radians(w))))
    brett(n, m, t, Y, (.62, 1.9, .13), HELL); 
    for s in (-1, 1): brett(n, m + r * .45 + Y * s * .55, t, Y, (.16, .16, .8), HOLZ2)
for s in (-1, 1):                       # Stangen zur Achse, mit Haltegriff
    for w in (-23, 23): stange(n, am(w, R0 - .1, s * 1.12), Vector((0, s * 1.5, 0)), .09, HOLZ2, 6)
    n.klump((0, s * 1.5, 0), .34, EISEN, 1, .05)
for w in (-23, 23): stange(n, am(w, R0 - 1.15, -1.18), am(w, R0 - 1.15, 1.18), .07, ROT, 6)
fertig(n, "Banane")

# ---- Treppe vorne (zum Weg) und Glocke
n = neu(3)
for i in range(4): brett(n, (0, 1.75 + (3 - i) * .42, .14 + i * .24), X, Y, (2.0, .46, .24), hell(HELL if i % 2 else HOLZ, random.uniform(.93, 1.07)))
for s in (-1, 1): n.rohr([(s * .85, 3.2, -.1), (s * .85, 1.6, .75)], [.12, .12], 6, HOLZ2)
fertig(n, "Treppe")
n = neu(4)                              # Bananenstaude im Topf, Deko am Gerüst
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((0, .5), (.7, .68), (.78, .72), (.8, .58))], bunt(lin('b5623c'), lin('9c5030')), True)
n.rohr([(0, 0, .7), (.05, 0, 1.6), (0, .05, 2.4)], [.2, .17, .12], 7, bunt(GRUEN, lin('a89a45')))
for i in range(7): n.blatt((0, 0, 2.3), P(i * 51, 1, .75), 1.9, .62, hell(lin('5f9e35'), random.uniform(.85, 1.15)), .25, 1.5, 3)
for i in range(7): b = P(i * 51 + 20, .2, 1.95 - (i % 2) * .22); n.rohr([b, b + P(i * 51 + 20, .22, -.05), b + P(i * 51 + 20, .26, .2)], [.05, .085, .03], 5, GELB)
fertig(n, "Staude")

A = T((0, 0, HOEHE))
ob = [("Geruest", EINS), ("Banane", A @ R(-.38, 4, 'Y')), ("Treppe", EINS), ("Staude", T(P(-50, 7.2))), ("Staude", T(P(50, 7.2)))]
ende("bananenschiff", 5, ob, (.25, 1.6, .22), [(.3, 1.6, .2), (-.9, 1.4, .7), (1.2, .5, .25)])
