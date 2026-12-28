# vv-mitte, Zone 6: das Schiff im Baum (spaet_schiff.gd) -> models/baumschiff.glb, icons/sz_6.png.
# Ein altes Schiff hängt in den Teak-Bäumen: Wendeltreppe um den dicken Stamm am Heck, vorne die Kanone, unten der Laubhaufen.
from kit183 import *

RUMPF = [lin('8a4b2c'), lin('7a4026'), lin('96573a')]; DECK = [lin('c49a62'), lin('b58a55'), lin('cfa770')]; RAND = lin('e0b35a'); ROT = lin('c8402f'); RINDE = lin('7a5234'); RINDE2 = lin('684428'); MOOS = lin('6f9c3c'); MOOS2 = lin('587f31'); LAUB = [lin('8fb63c'), lin('a9c44a'), lin('7ba235')]; HERBST = [lin('e2902f'), lin('d96c2b'), lin('f0b43c'), lin('b9bb3f')]; TUCH = lin('f0e6cc'); TUCH2 = lin('d9caa4'); EISEN = lin('4c5058'); EISEN2 = lin('6a7078'); GOLD = lin('f0c040'); HOLZ2 = lin('6b4427'); SEIL = lin('d9bd84'); DUNKEL = lin('2c2420')
X, Y, HOCH = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
DZ = 9.6; HECK = -5.2; BUG = 5.4; FUSS = -2.8           # Deck, Schiffslänge, Stamm-Mitte (wie in spaet_schiff.gd)
W0, DREH, R0, R1 = -30, 440, 1.9, 4.1


def halb(x):
    s = (x - HECK) / (BUG - HECK); return 1.75 + .5 * min(1, s * 3) if s < .5 else 2.25 * max(0.0, 1 - ((s - .5) / .5) ** 2.3) + .06
def kiel(x):
    s = (x - HECK) / (BUG - HECK); return 7.35 + 2.0 * max(0, (s - .62) / .38) ** 2 + .7 * max(0, (.14 - s) / .14)
def reling(x):
    s = (x - HECK) / (BUG - HECK); return DZ + .95 + .9 * max(0, (s - .55) / .45) ** 2 + (.75 if x < -3.6 else 0)
def offen(x, seite): return seite > 0 and -2.35 < x < .75
def spant(x, seite, f):
    """f 0 = Kiel, 1 = Reling"""
    k, o = kiel(x), DZ if offen(x, seite) else reling(x); z = k + (o - k) * f; h = max(0, min(1, (z - k) / (DZ - k)))
    return Vector((x, seite * halb(x) * (1 - (1 - h) ** 2.4) * (1 + .05 * f), z))


n = neu(1)
N = 22; xs = [HECK + (BUG - HECK) * i / N for i in range(N + 1)]; PL = 7
for s in (-1, 1):
    for a, b in zip(xs, xs[1:]):
        for j in range(PL):
            f0, f1 = j / PL, (j + 1) / PL; q = [spant(a, s, f0), spant(b, s, f0), spant(b, s, f1), spant(a, s, f1)]
            if s > 0: q.reverse()
            c = hell(RUMPF[j % 3], random.uniform(.9, 1.1)) if j != 5 else hell(ROT, random.uniform(.9, 1.08))
            if j == 0 and random.random() < .5: c = hell(MOOS2, random.uniform(.9, 1.1))
            n.viereck(*q, c)
        if not offen((a + b) / 2, s):                                  # Innenwand und Handlauf
            t0, t1 = spant(a, s, 1), spant(b, s, 1); i0, i1 = t0 - Y * s * .16, t1 - Y * s * .16
            u0, u1 = Vector((a, i0.y, DZ)), Vector((b, i1.y, DZ)); q = [u0, u1, i1, i0]
            if s < 0: q.reverse()
            n.viereck(*q, hell(RUMPF[2], random.uniform(.9, 1.1)))
            h0, h1 = t0 + HOCH * .1 + Y * s * .06, t1 + HOCH * .1 + Y * s * .06; g0, g1 = i0 + HOCH * .1 - Y * s * .06, i1 + HOCH * .1 - Y * s * .06
            for q in ([h0, h1, g1, g0], [g0, g1, i1, i0], [t0, t1, h1, h0]):
                if s > 0: q = q[::-1]
                if q[0] is not None: n.viereck(*q, RAND)
    for x in (-2.35, .75):
        if s > 0: brett(n, spant(x + (-.1 if x < 0 else .1), 1, 1) + Vector((0, -.08, -.1)), X, Y, (.2, .3, 1.5), RAND)
for a, b in zip(xs, xs[1:]):                                            # Deck, quer liegende Planken
    y0, y1 = halb(a), halb(b); n.viereck((a, -y0, DZ), (b, -y1, DZ), (b, y1, DZ), (a, y0, DZ), hell(random.choice(DECK), random.uniform(.93, 1.06)))
x = HECK; q = [spant(x, -1, 1 - j / PL) for j in range(PL + 1)] + [spant(x, 1, j / PL) for j in range(PL + 1)]; q.append(q[0])   # Heckspiegel mit Fenstern
for p, r in zip(q, q[1:]): m = Vector((x, 0, 9.4)); n.tri(m, p, r, hell(RUMPF[1], random.uniform(.92, 1.08))); n.tri(m + X * .14, r + X * .14, p + X * .14, RUMPF[2])
brett(n, (x + .02, 0, reling(x) + .05), Y, X, (3.9, .3, .16), RAND)
for y in (-.95, 0, .95): brett(n, (x - .03, y, 9.55), Y, HOCH, (.62, .7, .1), RAND); brett(n, (x - .07, y, 9.55), Y, HOCH, (.46, .54, .1), (*lin('ffd98a'), 0.0))
n.rohr([(BUG - .3, 0, 10.9), (BUG + .9, 0, 11.7), (BUG + 2.0, 0, 12.3)], [.2, .15, .07], 7, HOLZ2)                   # Bugspriet und Galionsfigur: ein goldener Tukan
n.kugel((BUG + .25, 0, 10.35), .42, 9, 6, GOLD); n.kugel((BUG + .5, 0, 10.85), .32, 9, 6, GOLD); n.rohr([(BUG + .7, 0, 10.88), (BUG + 1.15, 0, 10.85), (BUG + 1.4, 0, 10.62)], [.2, .17, .03], 7, lin('e8772a'))
for s in (-1, 1): n.kugel((BUG + .66, s * .22, 10.98), .07, 6, 4, DUNKEL)
for s, x in ((1, 1.6), (1, 3.0), (-1, -3.2), (-1, -.9), (-1, 1.4), (-1, 3.0)):   # Bullaugen
    p = spant(x, s, .52); d = Vector((0, s, -.35)); n.rohr([p - d * .05, p + d * .08], [.33, .33], 10, GOLD); n.rohr([p + d * .08, p + d * .1], [.23, .22], 10, (*lin('9fd6ea'), .9))
for i in range(9): x = -4.6 + i * 1.05; s = random.choice((-1, 1)); p = spant(x, s, .15); n.rohr([p, p + Vector((.05, s * .12, -.7)), p + Vector((-.05, s * .1, -1.5 - random.random()))], [.05, .045, .02], 4, MOOS); n.klump(p, .3, bunt(MOOS, MOOS2), .5, .2)
fertig(n, "Schiff")

# ---- dicker Stamm mit Wendeltreppe (am Heck), dünnerer Baum als Mast durch das Deck, Äste halten den Rumpf
n = neu(2)
def dick(r, z, k=11):
    f = max(0, 1 - z / 1.7) ** 2; return n.ring((FUSS, 0, z), lambda i: r * (1 + .07 * math.sin(i * 2.4)) + f * (1.1 if i % 3 == 0 else .35), k * 2, z * .05)
n.loft([dick(1.9 - .02 * z, z) for z in (-.1, .3, .8, 1.7, 3.2, 5, 6.6, 7.6)], bunt(RINDE, RINDE2), True)
for w in (60, 120, 240, 300):
    a = P(w, 1.4, 6.0) + X * FUSS; b = P(w, 2.0, 7.9) + X * (FUSS + (.8 if w < 180 else -.2)); 
    if w < 180: n.rohr([a, (a + b) / 2 + P(w, .25), b], [.45, .36, .28], 7, bunt(RINDE, RINDE2))
stuf = 34
for i in range(stuf):
    w = W0 + DREH * (i + .5) / stuf; z = DZ * (i + 1) / stuf; a, b = P(w, R0 + .1, z - .08) + X * FUSS, P(w, R1, z - .08) + X * FUSS
    if z > 7.6: a = P(w, 2.55, z - .08) + X * FUSS
    breit = math.radians(DREH / stuf) * R1 * 1.1
    brett(n, (a + b) / 2, b - a, P(w + 90, 1), ((b - a).length, breit, .16), hell(random.choice(DECK), random.uniform(.85, 1.1)))
    if i % 3 == 1:
        g = P(w, R1 - .1, z) + X * FUSS; stange(n, g, g + HOCH, .07, HOLZ2, 5)
        if i > 1: v = P(W0 + DREH * (i - 2.5) / stuf, R1 - .1, DZ * (i - 2) / stuf) + X * FUSS; n.rohr([v + HOCH * .95, (v + g) / 2 + HOCH * .84, g + HOCH * .95], [.04] * 3, 4, SEIL)
    if z > 7.6 and i % 2: stange(n, b + Vector((0, 0, -.1)), P(w, 1.9, z - 1.7) + X * FUSS, .08, HOLZ2, 5)
MX = 1.9                                                                  # der Mast ist ein lebender Baum
n.loft([n.ring((MX + .25 * math.sin(z * .4), .1 * math.sin(z * .7), z), lambda i: (.78 - z * .028) * (1 + .08 * math.sin(i * 2.2)) + max(0, 1 - z) ** 2 * (.6 if i % 2 else .2), 12) for z in (-.1, .4, 1, 3, 5.5, 8, 10, 12.5, 15)], bunt(RINDE, RINDE2), True)
for w in (0, 180): a = Vector((MX, 0, 6.2)); n.rohr([a, a + Vector((0, .7 if w == 0 else -.7, .7)), a + Vector((0, 1.25 if w == 0 else -1.25, 1.75))], [.36, .3, .2], 7, bunt(RINDE))
for i in range(13): w = i * 360 / 6.5; r = 1.35 if i < 7 else .7; n.klump(P(w, r, 15.2 + (0 if i < 7 else 1.0) + random.uniform(-.2, .3)) + X * MX, random.uniform(.95, 1.25), bunt(*LAUB, a=.85, b=1.1), .75, .16)
stange(n, (MX, -2.1, 13.2), (MX, 2.1, 13.2), .12, HOLZ2, 7)                 # Rahe mit zerrissenem Segel
for i in range(6):
    y0 = -1.9 + i * .633; y1 = y0 + .633; l0, l1 = 2.3 + (i % 2) * .5, 2.3 + ((i + 1) % 2) * .5; q = [Vector((MX + .12, y0, 13.15)), Vector((MX + .12, y1, 13.15)), Vector((MX + .5, y1, 12.1)), Vector((MX + .5, y0, 12.1))]
    r = [q[3], q[2], Vector((MX + .4, y1, 13.1 - l1)), Vector((MX + .4, y0, 13.1 - l0))]; c = hell(TUCH if i % 2 else lin('d65b45'), random.uniform(.95, 1.04))
    for v in (q, r): n.viereck(*v, c); n.viereck(*[p - X * .03 for p in v[::-1]], hell(c, .92))
fertig(n, "Baum")

# ---- Steuerrad (Ursprung Nabe, dreht um die Längsachse X) und sein Ständer, Glocke (Ursprung oben), Kanone (Ursprung Lager, Rohr nach oben +Z)
n = neu(3)
K = 16
n.loft([[Vector((o, math.cos(i / K * TAU) * r, math.sin(i / K * TAU) * r)) for i in range(K)] for r, o in ((.62, -.06), (.76, -.06), (.76, .06), (.62, .06), (.62, -.06))], bunt(HOLZ2, lin('8a5a34')), False)
for i in range(8): a = i / 8 * TAU; d = Vector((0, math.cos(a), math.sin(a))); n.rohr([d * .1, d * .7, d * .78, d * .95, d * 1.06], [.05, .05, .045, .075, .04], 5, RAND)
n.rohr([(-.12, 0, 0), (.12, 0, 0)], [.17, .17], 9, GOLD); n.rohr([(.12, 0, 0), (-.12, 0, 0)], [.17, .17], 9, GOLD)
fertig(n, "Rad")
n = neu(4)
brett(n, (0, 0, .6), X, Y, (.34, .5, 1.2), HOLZ2); brett(n, (0, 0, 1.22), X, Y, (.5, .7, .12), RAND)
fertig(n, "Staender")
n = neu(5)
n.rohr([(0, 0, .12), (0, 0, -.1)], [.05, .05], 6, EISEN)
n.loft([n.ring((0, 0, -z), r, 12) for z, r in ((.62, .34), (.55, .29), (.3, .22), (.12, .17), (.06, .06))], bunt(GOLD, lin('d9a52f')), True); n.kugel((0, 0, -.62), .08, 6, 4, EISEN)
fertig(n, "Glocke")
n = neu(6)
n.loft([n.ring((0, 0, z), r, 14) for z, r in ((-.62, .12), (-.6, .5), (-.35, .66), (.2, .64), (.25, .7), (.38, .7), (.43, .6), (1.15, .56), (1.2, .68), (1.42, .68))] + [n.ring((0, 0, z), r, 14) for z, r in ((1.42, .5), (.5, .48))], bunt(EISEN, EISEN2, a=.94, b=1.06), False)
scheibe(n, .5, .48, 14, DUNKEL); n.kugel((0, 0, -.72), .16, 8, 5, GOLD)
for s in (-1, 1): stange(n, (0, s * .5, 0), (0, s * .95, 0), .13, GOLD, 8); n.kugel((0, s * .95, 0), .13, 7, 4, GOLD)
n.rohr([(-.6, 0, -.15), (-.82, 0, -.1), (-.86, 0, .12)], [.05, .04, .03], 5, SEIL)
fertig(n, "Kanone")
n = neu(7)                                                                 # Lafette mit Rädern
for s in (-1, 1):
    brett(n, (0, s * .82, .45), X, Y, (1.7, .16, .5), ROT); brett(n, (.05, s * .82, .8), X, Y, (.6, .16, .4), ROT)
    for x in (-.55, .55): n.rohr([(x, s * .88, .28), (x, s * 1.04, .28)], [.28, .28], 10, HOLZ2); n.rohr([(x, s * 1.04, .28), (x, s * 1.08, .28)], [.1, .09], 7, GOLD)
brett(n, (0, 0, .4), Y, X, (1.6, .5, .16), HOLZ2)
fertig(n, "Lafette")
n = neu(8)                                                                 # Laubhaufen, weich
for i in range(26): w, r = random.random() * 360, math.sqrt(random.random()) * 2.0; n.klump(P(w, r, .55 * (1 - (r / 2.4) ** 2)), random.uniform(.55, .85), bunt(*HERBST, a=.85, b=1.1), .6, .2)
for i in range(46): w, r = random.random() * 360, random.uniform(.6, 3.2); n.blatt(P(w, r, .95 * max(.05, 1 - (r / 2.5) ** 2) + .12), P(random.random() * 360, 1, random.uniform(-.1, .5)), .55, .3, hell(random.choice(HERBST), random.uniform(.9, 1.15)), .2)
fertig(n, "Laubhaufen")

ob = [("Schiff", EINS), ("Baum", EINS), ("Staender", T((-4.1, 0, DZ))), ("Rad", T((-3.8, 0, DZ + 1.35))), ("Glocke", T((MX - .75, 0, DZ + 2.3))), ("Lafette", T((3.75, 0, DZ))), ("Kanone", T((3.75, 0, DZ + .95)) @ R(-.35, 4, 'X')), ("Laubhaufen", T((3.2, 8.4, 0)))]
ende("baumschiff", 6, ob, (.5, 1.6, .25), [(.35, 1.6, .2), (1.4, 1.1, .5), (-1.2, 1.3, .7)])
