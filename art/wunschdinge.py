# vv-mitte: die großen Spaß-Wünsche im Camp (wippe.gd, karussell.gd, elefant.gd) -> models/wunschdinge.glb und icons/wd_*.png
# Vorne = Blender +Y (Godot -Z). Mit Ordner als Aufruf-Wert: nur Vorschau-Bilder.
from kit183 import *

HOLZ = lin('8a5a34'); HELL = lin('c49a62'); HELL2 = lin('d6b27a'); RINDE = lin('6e4a2e'); RAND = lin('e0b35a'); ROT = lin('d2503c'); CREME = lin('f4e3bd'); BLAU = lin('3f7fb5'); GRUEN = lin('5f9e3c')
DUNKEL = lin('2a211c'); WEISS = lin('fbf6e8'); EISEN = lin('4a4f58'); GOLD = lin('f0b93a'); HEU = [lin('e3bd55'), lin('d3a63e'), lin('f0d079')]
X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
def auge(n, m, s, r=.07, d=Y): m = Vector(m); n.kugel(m, r, 7, 5, WEISS); n.kugel(m + Vector(d).normalized() * r * .55, r * .62, 6, 4, DUNKEL)

# ================================ Wippe: Balken entlang X, Ursprung des Balkens = Drehpunkt
n = neu(1)
n.loft([n.ring((0, 0, z), lambda i: r * (1 + .07 * math.sin(i * 2.3)) + (.3 if z < .1 and i % 3 == 0 else 0), 14) for z, r in ((-.05, 1.0), (.25, .82), (.9, .72), (1.15, .7))], bunt(RINDE, HOLZ), True)
scheibe(n, 1.152, .55, 12, HELL2)
for s in (-1, 1): brett(n, (0, s * .66, 1.35), X, Y, (.42, .16, 1.0), RAND); n.rohr([(0, s * .58, 1.62), (0, s * .8, 1.62)], [.13, .13], 8, EISEN)
fertig(n, "WippeBock")
n = neu(2)
K = 10
def halbstamm(x, r): return [Vector((x, math.cos(math.pi + i / K * math.pi) * r, math.sin(math.pi + i / K * math.pi) * r * .8)) for i in range(K + 1)]
xs = [-4.7, -4.5, -2, 0, 2, 4.5, 4.7]; rs = [.5, .56, .57, .6, .57, .56, .5]
for a, b, r, q in zip(xs, xs[1:], rs, rs[1:]):
    u, v = halbstamm(a, r), halbstamm(b, q)
    for i in range(K): n.viereck(u[i], v[i], v[i + 1], u[i + 1], hell(random.choice([RINDE, HOLZ]), random.uniform(.9, 1.1)))
    n.viereck(u[0], u[-1], v[-1], v[0], hell(HELL, random.uniform(.95, 1.05)))
for x, s in ((-4.7, 1), (4.7, -1)):
    u = halbstamm(x, .5); m = Vector((x, 0, 0))
    for i in range(K): n.tri(m, *((u[i], u[i + 1]) if s < 0 else (u[i + 1], u[i])), HELL2)
for i in range(3): x = -4.15 + i * .85; brett(n, (x, 0, .05), X, Y, (.5, .78, .09), [ROT, GOLD, BLAU][i]); stange(n, (x + .36, -.36, 0), (x + .36, -.36, .5), .04, EISEN, 5); stange(n, (x + .36, .36, 0), (x + .36, .36, .5), .04, EISEN, 5); stange(n, (x + .36, -.4, .5), (x + .36, .4, .5), .045, RAND, 5)
brett(n, (4.0, 0, .03), X, Y, (1.1, .95, .07), GRUEN)
for i in range(3): brett(n, (4.0, 0, .07 + .001 * i), (1, 1 - i, 0), (0, 0, 1), (.7, .02, .09), WEISS)
fertig(n, "WippeBalken")
n = neu(3)                                                                    # Turm, Ursprung Boden Mitte, Podest 4.3 hoch, offen nach -X
for x in (-.75, .75):
    for y in (-.75, .75): stange(n, (x * 1.15, y * 1.15, -.05), (x, y, 4.3), .11, HOLZ); 
for x in (.75,):
    for y in (-.75, .75): stange(n, (x, y, 4.3), (x, y, 5.3), .07, HOLZ)
for i in range(4): brett(n, (-.63 + i * .42, 0, 4.32), Y, X, (1.8, .4, .1), hell(HELL, random.uniform(.92, 1.06)))
stange(n, (.75, -.8, 5.2), (.75, .8, 5.2), .06, RAND)
for z in (1.4, 2.8):
    for s in (-1, 1): stange(n, (-.84, s * .8, z), (.84, s * .8, z + .9), .06, HELL); stange(n, (s * .84, -.8, z), (s * .84, .8, z), .06, HELL)
for y in (-.3, .3): stange(n, (1.75, y, -.05), (.8, y, 4.5), .06, HELL)
for i in range(11): t = (i + .6) / 11.5; m = Vector((1.75 - .95 * t, 0, 4.5 * t)); stange(n, m - Y * .32, m + Y * .32, .045, HELL, 5)
stange(n, (.75, .75, 5.3), (.75, .75, 6.2), .05, HOLZ); q = [Vector((.75, .75, 6.15)), Vector((.75, 1.6, 6.0)), Vector((.75, .75, 5.75))]; n.tri(*q, ROT); n.tri(*q[::-1], hell(ROT, .85))
fertig(n, "WippeTurm")
n = neu(4)                                                                    # Heuhaufen
for i in range(24): w, r = random.random() * 360, math.sqrt(random.random()) * 1.7; n.klump(P(w, r, .5 * (1 - (r / 2.1) ** 2)), random.uniform(.5, .75), bunt(*HEU, a=.88, b=1.08), .65, .22)
for i in range(70): w, r = random.random() * 360, random.uniform(.3, 2.5); p = P(w, r, max(.05, .95 * (1 - (r / 2.2) ** 2)) + .05); d = P(random.random() * 360, .3, random.uniform(.02, .25)); o = P(random.random() * 360, .02); c = hell(random.choice(HEU), random.uniform(.9, 1.15)); n.tri(p - o, p + o, p + d, c); n.tri(p + o, p - o, p + d, c)
fertig(n, "Heuhaufen")
def kapi(n, fell=lin('9a6b3f'), fell2=lin('7d5430'), schnauze=lin('5e3d24')):
    """dickes Wasserschwein, schaut nach +Y, Ursprung zwischen den Füßen"""
    n.loft([[Vector((math.cos(i / 10 * TAU) * r * 1.02, y, .78 + math.sin(i / 10 * TAU) * r * .9)) for i in range(10)][::-1] for y, r in ((-.95, .2), (-.85, .5), (-.4, .66), (.2, .64), (.6, .5), (.75, .35))][::-1], bunt(fell, a=.93, b=1.06), True, True)
    n.loft([[Vector((math.cos(i / 8 * TAU + .39) * rx, y, z + math.sin(i / 8 * TAU + .39) * rz)) for i in range(8)][::-1] for y, z, rx, rz in ((.45, 1.12, .3, .3), (.7, 1.25, .37, .36), (1.1, 1.2, .35, .32), (1.38, 1.14, .3, .27), (1.45, 1.12, .24, .2))][::-1], bunt(fell, a=.98, b=1.1), True)
    brett(n, (0, 1.43, 1.12), X, (0, 0, 1), (.4, .3, .08), schnauze)
    for s in (-1, 1):
        n.kugel((s * .09, 1.48, 1.2), .035, 5, 3, DUNKEL); auge(n, (s * .33, .98, 1.38), s, .065, (s, .4, .2)); n.rohr([(s * .25, .66, 1.5), (s * .3, .62, 1.66)], [.1, .06], 6, fell2)
        for y in (-.6, .45): n.rohr([(s * .36, y, .5), (s * .38, y + .03, .08), (s * .38, y + .1, .0)], [.17, .13, .14], 7, bunt(fell2), True, True)
    for s in (-1, 1): brett(n, (s * .05, 1.49, .97), X, (0, 0, 1), (.08, .12, .03), WEISS)
n = neu(5); kapi(n)
n.rohr([(0, .4, .86), (0, .62, 1.0)], [.66, .5], 10, ROT)                                             # Halstuch
fertig(n, "Klops")

# ================================ Karussell: Scheibe dreht um Z (Ursprung Boden Mitte)
RADIUS = 4.3
n = neu(6)
S = 24
for i in range(S):
    a, b = i / S * TAU, (i + 1) / S * TAU; q = lambda w, r, z: Vector((math.cos(w) * r, math.sin(w) * r, z)); c = hell(HELL if i % 2 else HELL2, random.uniform(.95, 1.05))
    n.viereck(q(a, .5, .3), q(a, RADIUS, .3), q(b, RADIUS, .3), q(b, .5, .3), c); n.viereck(q(a, RADIUS, .08), q(b, RADIUS, .08), q(b, RADIUS, .3), q(a, RADIUS, .3), ROT if i % 2 else CREME)
MZ = 4.1
n.loft([n.ring((0, 0, z), r, 12) for z, r in ((.3, .75), (.55, .62), (1.9, .55), (2.1, .7), (2.3, .55), (MZ, .5))], bunt(CREME, a=.96, b=1.04), False)
for i in range(12): w = i * 30 + 15; brett(n, P(w, .61, 1.2), P(w + 90, 1), (0, 0, 1), (.2, 1.0, .05), [ROT, BLAU, GOLD, GRUEN][i % 4])
for i in range(S):                                                             # Dach, gestreift, mit Volant
    a, b = i / S * TAU, (i + 1) / S * TAU; c = ROT if i % 2 else CREME; q = lambda w, r, z: Vector((math.cos(w) * r, math.sin(w) * r, z)); R1 = 4.75
    v = [q(a, R1, MZ - .1), q(b, R1, MZ - .1), Vector((0, 0, 5.9))]; n.tri(*v, hell(c, random.uniform(.97, 1.03))); n.tri(v[1], v[0], Vector((0, 0, 5.75)), hell(c, .8))
    m = (a + b) / 2; t = [q(a, R1, MZ - .1), q(b, R1, MZ - .1), q(b, R1 + .03, MZ - .4), q(m, R1 + .03, MZ - .65), q(a, R1 + .03, MZ - .4)]
    for (u, w_, x_) in ((3, 2, 1), (3, 1, 0), (3, 0, 4)): n.tri(t[u], t[w_], t[x_], c); n.tri(t[x_], t[w_], t[u], hell(c, .85))
for i in range(12): w = i * 30; n.kugel(P(w, 4.78, MZ - .02), .09, 6, 4, (*lin('ffdf8a'), 0.0))
n.kugel((0, 0, 6.0), .28, 9, 6, GOLD); stange(n, (0, 0, 6.1), (0, 0, 6.9), .05, HOLZ); f = [Vector((0, 0, 6.9)), Vector((.8, 0, 6.7)), Vector((0, 0, 6.45))]; n.tri(*f, GOLD); n.tri(*f[::-1], GOLD)
fertig(n, "KarussellRund")
n = neu(7)                                                                    # fester Boden mit Stufe rundherum
n.loft([n.ring((0, 0, 0), 4.95, 28), n.ring((0, 0, .12), 4.9, 28), n.ring((0, 0, .12), 4.35, 28)], bunt(lin('a9a493'), lin('98937f')), False)
fertig(n, "KarussellBoden")
def stab(n): n.rohr([(0, -.05, -.9), (0, -.05, 2.75)], [.05, .05], 7, GOLD); brett(n, (0, -.05, .05), X, Y, (.95, .12, .08), EISEN)
def sattel(n, z, c): n.klump((0, -.18, z), .32, bunt(c), .35, .06); n.rohr([(0, -.45, z), (0, -.52, z + .28)], [.22, .16], 7, c)
# Tiere: Ursprung = Boden unter dem Sattel, Sattel etwa 1.1 hoch, schauen nach +Y
n = neu(10); alt = len(n.v); kapi(n)
for i in range(alt, len(n.v)): n.v[i] = n.v[i] * .85 + Vector((0, 0, -.05))
stab(n); sattel(n, 1.13, ROT); fertig(n, "TierKapi")
n = neu(11)                                                                   # Frosch
G1, G2 = lin('6cbf3f'), lin('8fd45c')
n.loft([[Vector((math.cos(i / 10 * TAU) * rx, y, .72 + math.sin(i / 10 * TAU) * rz)) for i in range(10)][::-1] for y, rx, rz in ((-.8, .25, .2), (-.55, .52, .4), (.1, .6, .46), (.6, .58, .4), (.95, .4, .24))][::-1], bunt(G1, a=.94, b=1.06), True, True)
for s in (-1, 1):
    n.kugel((s * .34, .62, 1.16), .22, 8, 6, G2); auge(n, (s * .38, .76, 1.2), s, .15, (s * .3, 1, .2))
    n.rohr([(s * .45, -.45, .7), (s * .88, -.2, .75), (s * .72, -.55, .15), (s * .8, -.05, .05)], [.2, .19, .12, .15], 7, bunt(G1)); n.rohr([(s * .42, .5, .55), (s * .55, .65, .1), (s * .6, .85, .04)], [.13, .1, .12], 6, bunt(G1))
n.rohr([(-.4, .88, .78), (0, 1.0, .68), (.4, .88, .78)], [.03, .035, .03], 5, lin('3c7a26')); n.rohr([(0, .95, .7), (0, 1.12, .6), (.02, 1.16, .42)], [.1, .09, .06], 6, lin('e8567a'))
stab(n); sattel(n, 1.17, GOLD); fertig(n, "TierFrosch")
n = neu(12)                                                                   # Tukan
S1 = lin('26262e'); n.loft([[Vector((math.cos(i / 10 * TAU) * r, y, z + math.sin(i / 10 * TAU) * r * 1.05)) for i in range(10)][::-1] for y, z, r in ((-.85, .62, .14), (-.55, .72, .42), (0, .8, .52), (.45, .95, .46), (.7, 1.15, .3))][::-1], bunt(S1, a=.9, b=1.25), True, True)
n.kugel((0, .68, 1.42), .36, 10, 7, S1); n.kugel((0, .82, 1.32), .29, 9, 6, WEISS)
n.rohr([(0, .95, 1.42), (0, 1.35, 1.44), (0, 1.7, 1.32), (0, 1.88, 1.12)], [.2, .19, .14, .04], 8, lambda m: lin('f39a2b') if m.y < 1.62 else lin('c4352b'))
for s in (-1, 1):
    auge(n, (s * .27, .86, 1.52), s, .085, (s, .5, .1)); n.blatt((s * .45, .35, 1.0), (s * .35, -1, -.15), 1.05, .55, (*S1, 1.0), .15, .3, 2); n.blatt((s * .47, .35, 1.0), (s * .35, -1, -.15), .9, .4, (*BLAU, 1.0), .15, .3, 2)
    n.rohr([(s * .2, .05, .35), (s * .22, .1, .08)], [.06, .05], 5, lin('f39a2b')); brett(n, (s * .22, .2, .05), X, Y, (.2, .36, .06), lin('f39a2b'))
for k in (-1, 0, 1): n.blatt((k * .08, -.75, .68), (k * .25, -1, .25), .7, .22, (*(ROT if k == 0 else S1), 1.0), .1, .1, 1)
stab(n); sattel(n, 1.26, GRUEN); fertig(n, "TierTukan")
n = neu(13)                                                                   # Krokodil
K1, K2 = lin('4f8a4a'), lin('7fb266')
n.loft([[Vector((math.cos(i / 10 * TAU) * rx, y, z + math.sin(i / 10 * TAU) * rz)) for i in range(10)][::-1] for y, z, rx, rz in ((-1.9, .5, .05, .08), (-1.3, .5, .2, .22), (-.6, .62, .46, .38), (.1, .68, .54, .42), (.6, .72, .42, .34), (.9, .75, .36, .28))][::-1], bunt(K1, a=.92, b=1.08), True, True)
for z, h, r in ((.86, .13, .32), (.62, .09, .3)): n.loft([[Vector((sx * r * f, y, z + sz * h * (1 if y < 1.2 else .75))) for sx, sz in ((-1, -1), (1, -1), (1, .6), (.6, 1), (-.6, 1), (-1, .6))][::-1] for y, f in ((.7, 1.0), (1.2, .85), (1.8, .7), (1.9, .5))][::-1], bunt(K1 if z > .7 else K2), True, True)
for s in (-1, 1):
    n.kugel((s * .22, .88, 1.06), .13, 7, 5, K1); auge(n, (s * .24, .95, 1.09), s, .09, (s * .5, 1, .3)); n.kugel((s * .1, 1.82, .97), .05, 5, 3, K2)
    for i in range(5): n.rohr([(s * (.27 - i * .012), 1.1 + i * .17, .76), (s * (.27 - i * .012), 1.1 + i * .17, .66)], [.045, .01], 4, WEISS)
    for y in (-.5, .5): n.rohr([(s * .42, y, .55), (s * .62, y + .05, .3), (s * .62, y + .15, .06)], [.15, .12, .13], 6, bunt(K1))
for i in range(7): y = -1.5 + i * .32; h = .62 + .5 * math.exp(-((y - .1) / .8) ** 2); n.rohr([(0, y, h - .02), (0, y - .06, h + .2)], [.1, .015], 4, K2) if abs(y + .2) > .35 else None
stab(n); sattel(n, 1.1, ROT); fertig(n, "TierKrokodil")
n = neu(14)                                                                   # Affe auf allen Vieren
A1, A2 = lin('7a4a2a'), lin('e2b98a')
n.loft([[Vector((math.cos(i / 10 * TAU) * r, y, z + math.sin(i / 10 * TAU) * r)) for i in range(10)][::-1] for y, z, r in ((-.75, .82, .2), (-.5, .85, .4), (0, .86, .46), (.45, .9, .42), (.65, .98, .28))][::-1], bunt(A1, a=.93, b=1.08), True, True)
n.kugel((0, .85, 1.35), .4, 10, 7, A1); n.kugel((0, 1.06, 1.27), .3, 9, 6, A2); n.rohr([(-.14, 1.32, 1.16), (0, 1.36, 1.1), (.14, 1.32, 1.16)], [.025, .03, .025], 5, lin('8a3b2a'))
for s in (-1, 1):
    n.kugel((s * .42, .82, 1.4), .15, 7, 5, A2); auge(n, (s * .13, 1.29, 1.42), s, .085); n.rohr([(s * .3, .42, .75), (s * .4, .5, .35), (s * .4, .6, .06)], [.13, .11, .13], 6, bunt(A1)); n.rohr([(s * .3, -.42, .7), (s * .42, -.4, .32), (s * .42, -.25, .06)], [.15, .11, .13], 6, bunt(A1))
n.rohr([(0, -.72, .9), (0, -1.05, 1.1), (0, -1.05, 1.5), (0, -.8, 1.62), (0, -.7, 1.45)], [.07, .06, .055, .05, .03], 6, bunt(A1))
stab(n); sattel(n, 1.28, BLAU); fertig(n, "TierAffe")
n = neu(15)                                                                   # Schildkröte
P1, P2 = lin('8a6a35'), lin('6e8f3e')
prof = [(.92, .5), (.9, .62), (.72, .92), (.4, 1.1), (.02, 1.15)]
n.loft([[Vector((math.cos(i / 12 * TAU) * r * .82, math.sin(i / 12 * TAU) * r - .05, z)) for i in range(12)] for r, z in prof], lambda m: hell(P1 if int((math.atan2(m.y, m.x) + 7) * 1.91) % 2 else lin('a88445'), random.uniform(.92, 1.08)), False)
n.loft([[Vector((math.cos(i / 12 * TAU) * r * .82, math.sin(i / 12 * TAU) * r - .05, z)) for i in range(12)][::-1] for r, z in ((.92, .5), (.6, .4), (.05, .38))], CREME, False)
n.rohr([(0, .75, .62), (0, 1.0, .82), (0, 1.12, 1.0)], [.2, .18, .2], 8, bunt(P2)); n.kugel((0, 1.22, 1.08), .28, 9, 6, P2)
for s in (-1, 1):
    auge(n, (s * .2, 1.38, 1.18), s, .08, (s * .4, 1, .1))
    for y in (-.55, .5): n.rohr([(s * .55, y, .5), (s * .78, y + .05, .25), (s * .8, y + .12, .05)], [.18, .16, .17], 7, bunt(P2))
n.rohr([(-.1, 1.48, 1.0), (0, 1.5, .97), (.1, 1.48, 1.0)], [.015] * 3, 4, DUNKEL)
stab(n); sattel(n, 1.16, ROT); fertig(n, "TierSchildkroete")

# ================================ Elefant aus Holz. Ursprung Boden Mitte, Kopf nach +Y. Kopf und Rüssel einzeln
E1, E2, E3 = lin('8f9db0'), lin('7f8ea3'), lin('a7b4c4')
n = neu(20)
def planken(c1=E1, c2=E2): return lambda m: hell(c1 if int((m.z + 9) * 3.2) % 2 else c2, random.uniform(.95, 1.05))
n.loft([[Vector((math.cos(i / 14 * TAU) * r * .92, y, 2.75 + math.sin(i / 14 * TAU) * r)) for i in range(14)][::-1] for y, r in ((-2.35, .4), (-2.15, 1.0), (-1.5, 1.42), (-.4, 1.52), (.7, 1.42), (1.35, 1.1), (1.55, .7))][::-1], planken(), True, True)
for s in (-1, 1):
    for y in (-1.45, .75):
        n.loft([n.ring((s * .82, y, z), r, 10) for z, r in ((-.03, .55), (.12, .56), (.3, .47), (1.3, .46), (2.3, .58))], planken(), False)
        for k in (-1, 0, 1): n.klump((s * .82 + k * .24, y + .47, .12), .13, bunt(CREME), .8, .05)
n.rohr([(0, -2.3, 3.0), (0, -2.7, 2.6), (0, -2.75, 1.9)], [.1, .08, .06], 6, E2); n.klump((0, -2.75, 1.75), .17, bunt(HOLZ), 1.4, .2)
for s, y0, y1 in ((0, -1.35, .75),):                                             # Decke mit zwei Bänken auf dem Rücken
    for i in range(7):
        w0, w1 = -78 + i * 22.3, -78 + (i + 1) * 22.3; f = lambda w, y: Vector((math.sin(math.radians(w)) * 1.52, y, 2.75 + math.cos(math.radians(w)) * 1.62)); c = (ROT, GOLD, ROT, BLAU, ROT, GOLD, ROT)[i]
        n.viereck(f(w0, y0), f(w1, y0), f(w1, y1), f(w0, y1), c)
for y in (-.95, -.05): brett(n, (0, y, 4.55), X, Y, (1.3, .42, .1), HELL); brett(n, (0, y - .24, 4.85), X, (0, -.2, 1), (1.3, .5, .07), HELL2); [stange(n, (s * .55, y, 4.2), (s * .55, y, 4.55), .06, HOLZ, 5) for s in (-1, 1)]
for z in range(11): m = Vector((1.75 - z * .035, -.45, .25 + z * .38)); stange(n, m - Y * .3, m + Y * .3, .045, HELL2, 5)      # Leiter an der Seite
for y in (-.75, -.15): stange(n, (1.78, y, -.05), (1.36, y, 4.55), .06, HOLZ)
fertig(n, "ElefantLeib")
n = neu(21)                                                                   # Kopf, Ursprung Nacken (0, 1.45, 3.5)
n.loft([[Vector((math.cos(i / 12 * TAU) * r * 1.02, y, z + math.sin(i / 12 * TAU) * r)) for i in range(12)][::-1] for y, z, r in ((-.25, .1, .6), (.2, .25, 1.0), (.8, .25, 1.05), (1.25, .1, .8), (1.45, -.05, .5))][::-1], planken(), True, True)
for s in (-1, 1):
    alt = len(n.f); m = Vector((s * .92, .35, .45)); r = [m + Vector((s * math.cos(a) * rr, -.25 - .25 * math.cos(a), math.sin(a) * rr)) for a, rr in ((1.75, .9), (1.1, 1.35), (.45, 1.55), (-.2, 1.5), (-.8, 1.35), (-1.35, 1.1), (-1.9, .6))]
    for a, b in zip(r, r[1:]): q = (m, b, a) if s > 0 else (m, a, b); n.tri(*q, hell(E3, random.uniform(.94, 1.04))); n.tri(*q[::-1], hell(lin('e6a9a0'), random.uniform(.94, 1.04)))
    auge(n, (s * .62, 1.08, .62), s, .17, (s * .5, 1, .05)); n.rohr([(s * .5, 1.2, -.35), (s * .62, 1.75, -.55), (s * .6, 2.15, -.3)], [.14, .11, .02], 7, WEISS)
n.rohr([(-.35, 1.3, -.48), (0, 1.42, -.6), (.35, 1.3, -.48)], [.05, .06, .05], 5, hell(E2, .6))
n.loft([n.ring((0, .1, 1.12), .62, 10), n.ring((0, .1, 1.3), .55, 10)], GOLD, True); brett(n, (0, -.25, 1.6), X, (0, -.25, 1), (.9, .6, .08), ROT)   # Sitz des Lenkers
fertig(n, "ElefantKopf")
n = neu(22)                                                                   # Rüssel, Ursprung am Ansatz, zeigt nach +Y und oben
pf = [Vector((0, -.1, -.1)), Vector((0, .45, -.3)), Vector((0, .95, -.25)), Vector((0, 1.4, .1)), Vector((0, 1.75, .55))]
n.rohr(pf, [.42, .36, .3, .25, .27], 10, planken(E1, E3), False); n.rohr([pf[-1], pf[-1] - (pf[-1] - pf[-2]).normalized() * .06], [.27, .2], 10, DUNKEL)
d = (pf[-1] - pf[-2]).normalized(); n.loft([n.ring(pf[-1] - d * .03, .28, 10, 0, d), n.ring(pf[-1] + d * .1, .3, 10, 0, d), n.ring(pf[-1] + d * .1, .19, 10, 0, d), n.ring(pf[-1] - d * .1, .17, 10, 0, d)], GOLD, False)
fertig(n, "ElefantRuessel")
n = neu(23)                                                                   # Wasserfass daneben, aus dem er trinkt
R0, H = .8, .95
for i in range(14):
    a, b = i / 14 * TAU, (i + 1) / 14 * TAU; q = lambda w, r, z: (math.cos(w) * r, math.sin(w) * r, z); c = hell(HOLZ if i % 2 else lin('9a683c'), random.uniform(.92, 1.08))
    n.viereck(q(a, R0 * .9, 0), q(b, R0 * .9, 0), q(b, R0, H), q(a, R0, H), c); n.viereck(q(a, R0, H), q(b, R0, H), q(b, R0 - .1, H), q(a, R0 - .1, H), RAND)
scheibe(n, H - .1, R0 - .08, 14, lin('5fc3da')); [n.loft([n.ring((0, 0, z - .05), R0 * (.92 + z * .08) + .02, 14), n.ring((0, 0, z + .05), R0 * (.92 + z * .08) + .03, 14)], EISEN, False) for z in (.2, .75)]
fertig(n, "Wasserfass")

raus(os.path.join(D, "..", "models", "wunschdinge.glb"), list(out.values()))
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
def bild(name, teile, ziel, gr, ri):
    objs = []
    for t, xf in teile: k = out[t].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    render_icon(ziel, objs, gr, cam_dir=ri)
    for k in objs: bpy.data.objects.remove(k)
KREIS = ["TierKapi", "TierFrosch", "TierTukan", "TierKrokodil", "TierAffe", "TierSchildkroete"]
def platz(i): w = i * 60; return T(P(w, 3.2, .35 + .2 * (i % 2))) @ R(math.radians(-w - 90), 4, 'Z')
BILDER = {
    "wippe": ([("WippeBock", EINS), ("WippeBalken", T((0, 0, 1.62)) @ R(math.radians(-17), 4, 'Y')), ("WippeTurm", T((5.4, 0, 0))), ("Klops", T((5.4, 0, 4.4)) @ R(math.radians(90), 4, 'Z')), ("Heuhaufen", T((-3.6, 4.0, 0)))], (.25, 1.6, .5)),
    "karussell": ([("KarussellBoden", EINS), ("KarussellRund", EINS)] + [(t, platz(i)) for i, t in enumerate(KREIS)], (.4, 1.6, .25)),
    "elefant": ([("ElefantLeib", EINS), ("ElefantKopf", T((0, 1.45, 3.5))), ("ElefantRuessel", T((0, 2.75, 3.35))), ("Wasserfass", T((-2.0, 2.4, 0)))], (.9, 1.5, .35)),
}
if len(sys.argv) > 1:
    for k, (t, r) in BILDER.items(): bild(k, t, os.path.join(sys.argv[1], k + ".png"), 640, r)
    for t in ["Klops"] + KREIS: bild(t, [(t, EINS)], os.path.join(sys.argv[1], "t_" + t + ".png"), 380, (.9, 1.4, .5))
else:
    for k, (t, r) in list(BILDER.items()) + [("tier%d" % i, ([(t, EINS)], (.9, 1.4, .5))) for i, t in enumerate(KREIS) if i > 1] + [("klops", ([("Klops", EINS)], (.9, 1.4, .5)))]:
        p = os.path.join(D, "..", "icons", "wd_%s.png" % k); bild(k, t, p, 480, r)
        subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
