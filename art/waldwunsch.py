# vv-kauf: die großen Spaß-Wünsche im Wald ab Zone 15 (krabbe, blechdrache, schaukelstuhl, kettenflieger, sumo, riesenrad, holzrakete, holzriese),
# dazu Riesentrommel und Regenbogen -> models/waldwunsch.glb und icons/ww_*.png
# Vorne = Blender +Y (Godot -Z). Mit Ordner als Aufruf-Wert: nur Vorschau-Bilder. Alles, was sich bewegt, ist links und rechts gleich gebaut.
from kit183 import *

HOLZ = lin('8a5a34'); HELL = lin('c49a62'); HELL2 = lin('d6b27a'); RINDE = lin('6e4a2e'); RAND = lin('e0b35a'); ROT = lin('d2503c'); CREME = lin('f4e3bd'); BLAU = lin('3f7fb5'); GRUEN = lin('5f9e3c')
DUNKEL = lin('2a211c'); WEISS = lin('fbf6e8'); EISEN = lin('4a4f58'); GOLD = lin('f0b93a'); ROSA = lin('f28ab2'); ROSA2 = lin('ffc4d8'); LILA = lin('7a5bb0'); STEIN = lin('8d8a86'); STEIN2 = lin('75726f')
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
KS = [ROT, GOLD, BLAU, GRUEN, LILA]
def auge(n, m, r=.07, d=Y, f=.62): m = Vector(m); n.kugel(m, r, 8, 6, WEISS); n.kugel(m + Vector(d).normalized() * r * .55, r * f, 7, 5, DUNKEL); n.kugel(m + Vector(d).normalized() * r * 1.05 + Z * r * .3, r * .2, 5, 3, WEISS)
def oval(n, ys, col, k=12, vorn=True, hint=True):
    """Körper entlang Y: ys = (y, Mitte z, Halbbreite x, Halbhöhe z)"""
    n.loft([[Vector((math.cos(i / k * TAU) * rx, y, z + math.sin(i / k * TAU) * rz)) for i in range(k)][::-1] for y, z, rx, rz in ys][::-1], col, hint, vorn)
def turm(n, m, zr, k, col, auf=True, zu=False): n.loft([n.ring((m[0], m[1], z), r, k) for z, r in zr], col, auf, zu)
def kissen(n, m, c, b=.62, t=.5, lehne=True, d=1):
    m = Vector(m); brett(n, m, X, Y, (b, t, .12), c)
    if lehne: brett(n, m + Vector((0, -d * t * .55, .3)), X, Z, (b, .55, .1), hell(c, .9))
def beide(n, f):
    f(n, -1); f(n, 1)
def flaeche(n, ps, c, c2=None):
    """Fläche aus Punkten, von beiden Seiten zu sehen"""
    for a, b in zip(ps[1:], ps[2:]): n.tri(ps[0], a, b, c); n.tri(ps[0], b, a, c2 or hell(c, .85))
def planken(c1, c2, h=3.0): return lambda m: hell(c1 if int((m.z + 20) * h) % 2 else c2, random.uniform(.95, 1.05))
def dauben(c1, c2, k=16): return lambda m: hell(c1 if int((math.atan2(m.y, m.x) / TAU + 1) * k + .01) % 2 else c2, random.uniform(.95, 1.05))

# ================================ Plane: das verhüllte Ding, bevor man es kauft (Radius 2.6, Höhe 3)
n = neu(1); K = 18
q = [[Vector((math.cos(i / K * TAU) * r * (1 + (.1 if i % 3 == 0 else -.03) * (z < 1.5)), math.sin(i / K * TAU) * r * (1 + (.1 if i % 3 == 0 else -.03) * (z < 1.5)), z)) for i in range(K)] for r, z in ((2.75, .02), (2.35, .5), (2.1, 1.5), (1.75, 2.3), (1.0, 2.85), (.3, 3.0))]
n.loft(q, bunt(lin('5f86a8'), lin('54799a'), a=.93, b=1.07), True)
for w in (0, 60, 120): n.rohr([P(w, 2.95, .12), P(w, 2.5, .8), P(w, 2.3, 1.5), P(w, 1.9, 2.36), P(w, 1.1, 2.95), P(w, 0, 3.08), P(w + 180, 1.1, 2.95), P(w + 180, 1.9, 2.36), P(w + 180, 2.3, 1.5), P(w + 180, 2.5, .8), P(w + 180, 2.95, .12)], [.06] * 11, 5, HELL2)
for i in range(6): brett(n, P(i * 60, 2.85, .15), P(i * 60 + 90, 1), Z, (.16, .5, .16), HOLZ)
fertig(n, "Plane")

# ================================ Riesentrommel (Zone 6, Ziel der Kanone) und Regenbogen
n = neu(2)
turm(n, (0, 0), ((0, 2.1), (.75, 2.35), (1.5, 2.1)), 20, dauben(ROT, CREME, 10), False)
scheibe(n, 1.5, 2.1, 20, lin('f7ead0')); scheibe(n, 1.505, .8, 16, lin('e8cfa0'))
for z in (.08, 1.45): n.loft([n.ring((0, 0, z - .1), 2.2, 20), n.ring((0, 0, z + .1), 2.2, 20)], GOLD, False)
for i in range(10): a, b = i * 36, i * 36 + 18; n.rohr([P(a, 2.26, .15), P(a + 9, 2.45, .75), P(b, 2.26, 1.4), P(a + 27, 2.45, .75), P(a + 36, 2.26, .15)], [.04] * 5, 5, HELL2)
for i in range(4): n.klump(P(i * 90 + 45, 2.5, .15), .35, bunt(STEIN, STEIN2), .7)
fertig(n, "Riesentrommel")
n = neu(3)
for j, c in enumerate(('e8503a', 'f39a2b', 'ffd84a', '6cc24a', '3fa0e0', '7a5bd0')):
    r0, r1 = 5.6 - j * .24, 5.36 - j * .24
    for i in range(28):
        a, b = i / 28 * math.pi, (i + 1) / 28 * math.pi; f = lambda w, r: Vector((math.cos(w) * r, 0, math.sin(w) * r)); v = [f(a, r0), f(b, r0), f(b, r1), f(a, r1)]
        n.viereck(*v, glut(lin(c), .8)); n.viereck(*[p - Y * .04 for p in v[::-1]], glut(lin(c), .8))
fertig(n, "Regenbogen")

# ================================ Krabbe Berta (Zone 15). Leib: Ursprung Boden Mitte, Hüfte 1.35 hoch
n = neu(10); C1, C2, C3 = lin('e0603a'), lin('c94a2e'), lin('f3a578')
turm(n, (0, 0), ((.95, .9), (1.15, 1.9), (1.5, 2.35), (1.95, 2.15), (2.35, 1.45), (2.52, .7)), 18, lambda m: hell(C1 if m.z > 1.35 else C3, random.uniform(.94, 1.06)), True, True)
for i in range(len(n.v)): n.v[i].y *= .78
for i in range(9): w = i * 40 + 10; n.kugel(P(w, 1.75 - .1 * (i % 2), 2.05) * 1.0 if False else Vector((math.sin(math.radians(w)) * 1.7, math.cos(math.radians(w)) * 1.3, 2.08)), .16, 7, 5, C3)
for x, y, i in ((-.62, .42, 0), (.62, .42, 1), (-.62, -.55, 2), (.62, -.55, 3)): brett(n, (x, y, 2.5), X, Y, (.85, .75, .3), HOLZ); kissen(n, (x, y, 2.7), KS[i], .8, .62)
for s in (-1, 1):
    n.rohr([(s * .5, 1.45, 1.8), (s * .62, 1.72, 2.4), (s * .6, 1.8, 2.75)], [.14, .11, .13], 7, C2); auge(n, (s * .6, 1.86, 2.95), .32, (s * .12, 1, .1), .55)
n.rohr([(-.55, 1.78, 1.5), (-.2, 1.86, 1.36), (.2, 1.86, 1.36), (.55, 1.78, 1.5)], [.05, .06, .06, .05], 6, DUNKEL)
for s in (-1, 1): n.kugel((s * .95, 1.52, 1.62), .2, 7, 5, ROSA)
fertig(n, "KrabbenLeib")
n = neu(11)                                                                   # Bein: Ursprung Hüfte, geht nach +X, Fuß 1.35 tiefer
n.rohr([(-.1, 0, 0), (1.05, 0, .55), (1.25, 0, .5)], [.24, .2, .17], 7, bunt(C1, a=.95, b=1.05)); n.rohr([(1.2, 0, .55), (1.75, 0, -.4), (1.95, 0, -1.35)], [.19, .14, .05], 7, bunt(C2, a=.95, b=1.05))
n.kugel((1.2, 0, .53), .22, 7, 5, C3); fertig(n, "KrabbenBein")
n = neu(12)                                                                   # Arm: Ursprung Schulter, geht nach +Y, Gelenk der Zange (0, 1.75, .5)
n.rohr([(0, -.1, 0), (0, .8, .1), (0, 1.35, .4)], [.24, .22, .3], 8, bunt(C1, a=.95, b=1.05)); n.kugel((0, 1.75, .45), .5, 10, 7, C1, platt=.85)
n.rohr([(0, 2.0, .3), (0, 2.6, .22), (0, 3.0, .55)], [.36, .27, .05], 8, bunt(C2, a=.95, b=1.05))
for i in range(4): n.rohr([(0, 2.25 + i * .18, .5 + i * .01), (0, 2.25 + i * .18, .68)], [.07, .01], 5, WEISS)
fertig(n, "KrabbenArm")
n = neu(13); n.rohr([(0, 0, .1), (0, .55, .42), (0, 1.0, .35), (0, 1.3, .02)], [.34, .32, .22, .04], 8, bunt(C1, a=.95, b=1.05)); fertig(n, "KrabbenZange")
n = neu(14)                                                                   # Zylinder (Krabbe und Holzriese), Ursprung Krempe
turm(n, (0, 0), ((0, 1.0), (.06, 1.02), (.1, .98)), 16, lin('2b2836'), True, True); turm(n, (0, 0), ((.08, .62), (1.15, .7), (1.2, .68)), 16, lin('2f2b3c'), True); turm(n, (0, 0), ((.1, .66), (.34, .68)), 16, ROT, False)
n.blatt((.6, .2, .2), (.3, -.1, 1), 1.0, .3, (*GOLD, 1.0), .2, .5, 2); fertig(n, "Zylinder")

# ================================ Blechdrache Funki (Zone 16). Leib: Ursprung Bauch-Mitte
n = neu(20); D1, D2, KU = lin('4f9a86'), lin('3f8272'), lin('cf7b43')
blech = lambda m: hell(KU if int((m.y + 20) * 1.35) % 4 == 0 else (D1 if int((m.y + 20) * 2.7) % 2 else D2), random.uniform(.93, 1.08))
oval(n, ((-2.5, .25, .35, .35), (-1.8, .1, .85, .8), (-.6, 0, 1.15, 1.05), (.7, .05, 1.1, 1.0), (1.6, .35, .7, .7)), blech)
n.rohr([(0, 1.4, .4), (0, 2.1, 1.0), (0, 2.55, 1.9), (0, 2.9, 2.5)], [.62, .5, .42, .45], 10, blech)
oval(n, ((2.35, 2.95, .4, .42), (2.75, 3.0, .68, .6), (3.4, 2.98, .62, .5), (4.1, 2.85, .48, .3), (4.45, 2.85, .36, .22)), bunt(D1, a=.95, b=1.08))
for s in (-1, 1):
    auge(n, (s * .5, 3.35, 3.38), .24, (s * .45, 1, .15)); n.rohr([(s * .35, 2.6, 3.4), (s * .5, 2.2, 3.9), (s * .4, 1.95, 4.35)], [.16, .11, .02], 7, GOLD); n.kugel((s * .2, 4.42, 3.03), .09, 6, 4, KU)
    for y in (-1.3, .9): n.rohr([(s * .75, y, -.5), (s * 1.05, y + .15, -1.1), (s * .95, y + .4, -1.6)], [.36, .28, .2], 8, bunt(D2)); [n.rohr([(s * .95 + k * .13, y + .45, -1.62), (s * .95 + k * .15, y + .8, -1.72)], [.08, .02], 5, GOLD) for k in (-1, 0, 1)]
n.rohr([(0, -2.2, .25), (0, -3.2, .1), (0, -4.0, .4), (0, -4.6, 1.0)], [.5, .33, .22, .12], 9, blech); flaeche(n, [Vector((0, -4.4, .8)), Vector((-.55, -5.0, 1.25)), Vector((0, -5.6, 1.9)), Vector((.55, -5.0, 1.25))], KU)
for i in range(9):
    y = 2.0 - i * .62 if i < 1 else 1.0 - i * .52
    if i > 6: n.rohr([(0, y - .3, .55 - (i - 6) * .1), (0, y - .5, 1.05 - (i - 6) * .12)], [.18, .02], 4, GOLD)
for y, i in ((1.05, 0), (.25, 1), (-.55, 2), (-1.35, 3)): kissen(n, (0, y, 1.1), KS[i], .72, .55); stange(n, (-.4, y + .33, 1.35), (.4, y + .33, 1.35), .04, EISEN, 5)
for y in (-1.0, 0, 1.0): [n.kugel((s * 1.02, y, .35), .07, 5, 3, GOLD) for s in (-1, 1)]
turm(n, (0, -1.95), ((.7, .16), (1.35, .13), (1.4, .2)), 8, KU, True)
fertig(n, "DracheLeib")
n = neu(21)                                                                   # Flügel nach +X, vorne wie hinten gleich, Ursprung Schulter
a = Vector((0, 0, 0)); e = Vector((2.1, 0, .75)); sp = Vector((4.6, 0, .35))
n.rohr([a, e, sp], [.16, .12, .05], 7, KU)
for s in (-1, 1):
    r = [Vector((.2, s * .95, 0)), Vector((1.4, s * 1.45, .1)), Vector((2.6, s * 1.5, .2)), Vector((3.7, s * 1.0, .25)), sp]
    flaeche(n, [a, r[0], r[1], e], lin('e0a04e')); flaeche(n, [e, r[1], r[2]], lin('d9923f')); flaeche(n, [e, r[2], r[3]], lin('e0a04e')); flaeche(n, [e, r[3], r[4]], lin('d9923f'))
    for p in r[1:4]: n.rohr([e, p], [.07, .03], 5, KU)
fertig(n, "DracheFluegel")
n = neu(22); oval(n, ((-.1, 0, .42, .14), (.6, -.04, .42, .14), (1.35, 0, .3, .1)), bunt(KU)); [n.rohr([(s * .28, .9 + k * .2, .08), (s * .28, .9 + k * .2, .26)], [.05, .01], 4, WEISS) for s in (-1, 1) for k in (0, 1, 2)]; fertig(n, "DracheKiefer")
n = neu(23)                                                                   # Nest aus Lavastein, Ursprung Boden
for i in range(16): w = i * 22.5; n.klump(P(w, 2.9 + .25 * (i % 2), .35), random.uniform(.6, .9), bunt(lin('3b3331'), lin('4a403c')), .85, .2)
turm(n, (0, 0), ((.02, 2.9), (.3, 2.4), (.32, .1)), 16, lambda m: hell(lin('463b37'), random.uniform(.85, 1.1)), True)
for i in range(9): w = i * 40 + 8; n.klump(P(w, 1.7 + .5 * (i % 2), .34), .22, glut(lin('ff7a2a'), 1.0), .5, .1)
for s in (-1, 1): stange(n, (s * 1.3, .9, .2), (s * .9, .9, 1.0), .1, EISEN); stange(n, (s * 1.3, -1.3, .2), (s * .9, -1.3, 1.0), .1, EISEN)
fertig(n, "DracheNest")
n = neu(24)                                                                   # Blasebalg zum Treten
brett(n, (0, 0, .1), X, Y, (1.1, 1.6, .16), HOLZ); brett(n, (0, .05, .75), X, Vector((0, 1, .22)), (1.1, 1.6, .14), HELL)
for i in range(4): brett(n, (0, .05, .22 + i * .13), X, Y, (.95 - .08 * (i % 2), 1.35 - .08 * (i % 2), .1), ROT if i % 2 else DUNKEL)
n.rohr([(0, .8, .3), (0, 1.4, .3)], [.14, .07], 7, KU); fertig(n, "Blasebalg")

# ================================ Riesen-Schaukelstuhl (Zone 17). Ursprung Boden Mitte, Kufen-Kreis Radius 8.5
n = neu(30); RK = 8.5
for s in (-1, 1):
    ps = [Vector((s * 2.9, math.sin(a) * RK, RK - math.cos(a) * RK + .14)) for a in [(-.46 + i * .092) for i in range(11)]]; n.rohr(ps, [.17] * 11, 7, bunt(RINDE, HOLZ), True, True)
    for y, z in ((1.7, .35), (-1.7, .35)): stange(n, (s * 2.75, y, z), (s * 2.6, y * .95, 3.0), .19, HOLZ, 8)
    stange(n, (s * 2.62, 1.65, 2.9), (s * 2.75, 1.75, 4.45), .15, HOLZ, 8); stange(n, (s * 2.6, -1.6, 2.9), (s * 2.7, -2.7, 8.2), .19, HOLZ, 8); n.kugel((s * 2.7, -2.72, 8.35), .3, 8, 6, RAND)
    brett(n, (s * 2.75, .1, 4.5), X, Vector((0, 1, -.03)), (.5, 4.2, .16), HELL); stange(n, (s * 2.68, -1.2, 1.2), (s * 2.68, 1.2, 1.2), .11, HELL)
for i in range(6): brett(n, (0, 1.5 - i * .62, 3.05), X, Y, (5.6, .56, .16), hell(HELL, random.uniform(.93, 1.07)))
for i in range(9): x = -2.1 + i * .525; stange(n, (x, -1.72, 3.1), (x * 1.02, -2.62, 7.3), .085, HELL2, 6)
for z, y in ((7.3, -2.62), (5.2, -2.17)): brett(n, (0, y, z), X, Vector((0, -.21, 1)), (5.5, .75 if z > 6 else .3, .2), HOLZ)
for i in range(5): brett(n, ((i - 2) * 1.02, -2.5, 7.35), Vector((1, 0, 1)), Vector((-1, 0, 1)), (.36, .36, .1), KS[i])
for i in range(5): x = (i - 2) * 1.02; n.klump((x, .1, 3.22), .56, bunt(KS[i], a=.95, b=1.05), .3, .05); n.klump((x, -1.25, 3.75), .5, bunt(KS[(i + 2) % 5], a=.95, b=1.05), .9, .05)
fertig(n, "RiesenStuhl")
n = neu(31); F1, F2 = lin('e39a4a'), lin('c97a30')                           # schlafende Katze, Kopf nach +X
def fell(m): return hell(F2 if int((m.x + 20) * 2.3) % 3 == 0 else F1, random.uniform(.95, 1.06))
n.loft([[Vector((x, math.cos(i / 12 * TAU) * ry, max(.02, z + math.sin(i / 12 * TAU) * rz))) for i in range(12)] for x, z, ry, rz in ((-1.9, .7, .35, .4), (-1.5, .85, .95, .85), (-.4, .95, 1.15, 1.0), (.7, .8, .95, .8), (1.2, .7, .6, .6))], fell, True, True)
n.kugel((1.6, .35, .75), .72, 12, 8, F1); n.kugel((2.1, .5, .55), .32, 8, 6, CREME); n.kugel((2.38, .56, .66), .09, 6, 4, ROSA)
for y in (-.1, .85): n.rohr([(1.45, y, 1.2), (1.4, y + (.1 if y > .5 else -.1), 1.75)], [.26, .03], 4, F2)
for y, z in ((.12, .92), (.82, .92)): n.rohr([(2.17, y - .13, z), (2.26, y, z - .07), (2.17, y + .13, z)], [.03, .035, .03], 5, DUNKEL)
for s in (0, 1): n.rohr([(1.0, .9 - s * 1.6, .3), (1.9, 1.15 - s * 1.7, .2)], [.24, .22], 8, F1)
for y in (.2, .8): [n.rohr([(2.3, y, .55), (2.75, y + (.35 if y > .5 else -.35), .5 + k * .15)], [.012, .006], 3, WEISS) for k in (0, 1)]
fertig(n, "RiesenKatze")
n = neu(32); n.rohr([(0, 0, 0), (-.7, .25, .05), (-1.2, .9, .1), (-1.1, 1.7, .15)], [.24, .22, .2, .12], 8, fell); fertig(n, "KatzenSchwanz")
n = neu(33)                                                                   # Stehlampe 7.4 hoch
turm(n, (0, 0), ((0, 1.1), (.2, 1.0), (.35, .3)), 14, HOLZ, True); n.rohr([(0, 0, .3), (0, 0, 2.5), (0, 0, 6.2)], [.13, .2, .1], 9, bunt(HOLZ, RINDE)); [turm(n, (0, 0), ((z, .24), (z + .1, .28), (z + .2, .24)), 9, RAND) for z in (1.4, 3.6)]
q = [n.ring((0, 0, z), r, 16) for z, r in ((5.4, 1.75), (7.2, .95))]; n.loft(q, dauben(ROT, CREME, 16), False); n.loft([r[::-1] for r in q], glut(lin('ffdf9a'), .9), False); n.kugel((0, 0, 6.1), .38, 9, 6, glut(lin('fff0b8')))
for i in range(16): w = i * 22.5; stange(n, P(w, 1.75, 5.4), P(w, 1.75, 5.15), .035, GOLD, 4)
stange(n, (.5, 0, 5.8), (.5, 0, 4.0), .025, EISEN, 4); n.kugel((.5, 0, 3.95), .1, 6, 4, GOLD); fertig(n, "RiesenLampe")

# ================================ Kettenflieger (Zone 19): Pilz mit acht Sitzen
n = neu(40); PS = lin('d9d3ee')
turm(n, (0, 0), ((0, 1.9), (.35, 1.75), (.36, 1.2)), 16, lin('4c4a78'), True); turm(n, (0, 0), ((.3, 1.15), (1.2, .85), (4.0, .7), (6.6, .78)), 14, bunt(PS, lin('c3bbe0'), a=.94, b=1.05), True)
turm(n, (0, 0), ((5.2, .72), (5.0, 1.35), (5.05, 1.4), (5.3, .75)), 14, lin('efe9ff'), False)
for i in range(8): w = i * 45; n.klump(P(w, 1.55, .4), .2, glut(lin('6fd0ff'), .9), 1.3, .1)
fertig(n, "PilzMast")
n = neu(41)                                                                   # Hut, dreht sich, Ursprung (0,0,6.6), Haken bei Radius 4
H1, H2 = lin('5566c8'), lin('4453a8')
turm(n, (0, 0), ((-.55, 4.5), (-.1, 4.75), (.7, 4.2), (1.7, 2.9), (2.35, 1.3), (2.5, .3)), 24, lambda m: hell(H1 if random.random() < .5 else H2, random.uniform(.95, 1.08)), True)
n.loft([n.ring((0, 0, z), r, 24) for z, r in ((.1, .6), (-.35, 2.6), (-.55, 4.5))], dauben(lin('b9b1e6'), lin('9a90d0'), 24), False)
for w, r, z, g in [(i * 60 + 10, 3.6, 1.15, .42) for i in range(6)] + [(i * 72 + 40, 2.2, 2.0, .34) for i in range(5)] + [(i * 30, 4.62, .2, .16) for i in range(12)]: n.klump(P(w, r, z), g, glut(lin('7fe0ff') if int(w) % 20 else lin('c8f4ff'), .95), .6, .05)
for i in range(8): w = i * 45; stange(n, P(w, 3.6, -.45), P(w, 4.1, -.6), .09, GOLD)
fertig(n, "PilzHut")
n = neu(42)                                                                   # Sitz: Ursprung am Haken, hängt 3.6 nach unten, schaut nach +Y
for s in (-1, 1):
    for y in (-.24, .24): stange(n, (s * .08, 0, 0), (s * .36, y, -3.2), .022, EISEN, 4)
    brett(n, (s * .36, 0, -3.4), Y, Z, (.6, .5, .07), HOLZ)
brett(n, (0, 0, -3.6), X, Y, (.78, .6, .1), ROT); brett(n, (0, -.28, -3.3), X, Z, (.72, .6, .07), HELL); stange(n, (-.36, .32, -3.22), (.36, .32, -3.22), .035, GOLD, 5); fertig(n, "Kettensitz")
n = neu(43)                                                                   # Pilz-Musiker mit Trommel, schaut nach +Y
turm(n, (0, 0), ((0, .4), (.5, .34), (1.0, .36)), 10, lin('f0e6d0'), True); turm(n, (0, 0), ((1.02, .8), (1.16, .82), (1.48, .6), (1.7, .2)), 12, bunt(lin('e0559a'), lin('cc4688'), a=.95, b=1.06), True, True)
for i in range(5): n.klump(P(i * 72 + 20, .62, 1.42), .11, glut(lin('ffd6f0'), .9), .6, .05)
for s in (-1, 1): auge(n, (s * .15, .33, .78), .09); n.rohr([(s * .34, .05, .62), (s * .5, .4, .55), (s * .3, .62, .58)], [.06, .055, .06], 5, lin('f0e6d0'))
n.rohr([(-.1, .35, .6), (0, .37, .55), (.1, .35, .6)], [.02] * 3, 4, DUNKEL); turm(n, (0, .72), ((.12, .24), (.45, .24)), 10, BLAU, False); scheibe(n, .45, .24, 10, CREME, (0, .72)); fertig(n, "PilzMusiker")
n = neu(44)                                                                   # Glas voller Glühwürmchen auf einem Stein
n.klump((0, 0, .3), .7, bunt(STEIN, STEIN2), .7); turm(n, (0, 0), ((.7, .42), (.9, .5), (1.5, .5), (1.7, .36)), 12, glut(lin('d9ff7a'), .55), False); turm(n, (0, 0), ((1.68, .4), (1.85, .4)), 12, HOLZ, True); n.rohr([(-.4, 0, 1.75), (0, 0, 2.3), (.4, 0, 1.75)], [.03] * 3, 5, EISEN); fertig(n, "Gluehglas")

# ================================ Sumo-Kapis (Zone 21)
n = neu(50); turm(n, (0, 0), ((0, 4.7), (.35, 4.4), (.36, .1)), 28, lambda m: hell(lin('cda56c'), random.uniform(.95, 1.05)), True)
n.rohr([P(i * 15, 3.9, .42) for i in range(25)], [.17] * 25, 7, bunt(lin('e8cf86'), lin('d6ba6c')), False); [brett(n, (s * .5, 0, .37), Y, X, (1.3, .16, .02), WEISS) for s in (-1, 1)]
for i in range(26): m = P(i * 137, .85 * math.sqrt(i), .375); n.tri(m, m + P(i * 50, .16), m + P(i * 50 + 80, .12), ROSA2)
fertig(n, "SumoRing")
n = neu(51); B1, B2 = lin('a5733f'), lin('8a5c30')                           # dickes Kapi steht aufrecht, schaut nach +Y, Ursprung zwischen den Füßen
turm(n, (0, 0), ((.55, .8), (.95, 1.3), (1.6, 1.5), (2.2, 1.35), (2.75, .95), (3.0, .5)), 16, bunt(B1, a=.95, b=1.05), True, True)
n.kugel((0, .55, 1.65), 1.12, 14, 9, lin('c99a62'))
turm(n, (0, 0), ((.75, 1.18), (1.0, 1.42), (1.25, 1.5)), 16, ROT, False); brett(n, (0, 1.32, .75), X, Z, (.75, .8, .14), hell(ROT, .9)); brett(n, (0, 1.6, 1.12), X, Z, (.9, .3, .16), GOLD)
oval(n, ((-.35, 3.45, .5, .5), (.1, 3.55, .72, .62), (.8, 3.45, .62, .52), (1.2, 3.38, .48, .4), (1.3, 3.36, .36, .3)), bunt(B1, a=.98, b=1.1))
brett(n, (0, 1.28, 3.42), X, Z, (.66, .4, .1), lin('5e3d24')); n.kugel((0, -.1, 4.25), .24, 8, 6, DUNKEL); n.rohr([(0, -.05, 4.05), (0, -.1, 4.15)], [.2, .1], 7, DUNKEL)
for s in (-1, 1):
    auge(n, (s * .52, .8, 3.78), .15, (s * .5, 1, .1)); n.rohr([(s * .72, .72, 4.06), (s * .3, .98, 3.95)], [.05, .06], 5, DUNKEL); n.rohr([(s * .55, -.1, 3.95), (s * .68, -.15, 4.25)], [.2, .1], 7, B2); n.kugel((s * .13, 1.34, 3.5), .05, 5, 3, DUNKEL)
    n.rohr([(s * .65, .1, .8), (s * .78, .2, .3), (s * .78, .35, .02)], [.55, .42, .45], 10, bunt(B2), True, True)
    n.rohr([(s * 1.05, 0, 2.5), (s * 1.6, .55, 2.15), (s * 1.15, 1.45, 2.2)], [.42, .36, .3], 9, bunt(B1)); n.kugel((s * 1.05, 1.62, 2.22), .34, 8, 6, B2); brett(n, (s * .12, 1.36, 3.15), X, Z, (.16, .22, .06), WEISS)
    brett(n, (s * 1.0, -.12, 2.98), X, Y, (.72, .72, .16), HOLZ); kissen(n, (s * 1.0, -.12, 3.1), GOLD if s > 0 else BLAU, .66, .6)
fertig(n, "SumoKapi")
n = neu(52)                                                                   # Schiedsrichter-Huhn 1.5 hoch mit Fächer
oval(n, ((-.6, .95, .12, .2), (-.3, .8, .4, .42), (.15, .78, .45, .45), (.42, .95, .3, .35)), bunt(WEISS, a=.93, b=1.0)); n.rohr([(0, .3, 1.0), (0, .42, 1.4)], [.28, .2], 8, WEISS); n.kugel((0, .45, 1.5), .24, 9, 6, WEISS); n.rohr([(0, .64, 1.48), (0, .88, 1.42)], [.08, .01], 5, GOLD)
for s in (-1, 1): auge(n, (s * .14, .6, 1.58), .055, (s, 1, 0)); stange(n, (s * .17, 0, .45), (s * .17, .05, .02), .035, GOLD, 5); brett(n, (s * .17, .12, .03), X, Y, (.2, .3, .04), GOLD)
for k in range(3): n.kugel((0, .36 + k * .1, 1.76), .08, 6, 4, ROT)
turm(n, (0, .44), ((1.68, .3), (1.72, .3)), 10, DUNKEL, True, True); turm(n, (0, .44), ((1.72, .16), (2.0, .13)), 8, DUNKEL, True); fertig(n, "SumoHuhn")
n = neu(53); stange(n, (0, 0, 0), (0, 0, .5), .04, HOLZ, 5); [flaeche(n, [Vector((0, 0, .42)), Vector((math.sin(a) * .55, 0, .42 + math.cos(a) * .6)), Vector((math.sin(a + .42) * .55, 0, .42 + math.cos(a + .42) * .6))], ROT if i % 2 else CREME) for i, a in enumerate([-1.05 + k * .42 for k in range(5)])]; fertig(n, "Faecher")
n = neu(54)                                                                   # Blüten-Kanone, Rohr zeigt nach +Y und oben
brett(n, (0, -.1, .4), X, Y, (.7, 1.2, .3), HOLZ); [n.loft([n.ring((s * .42, -.1, .4), .4, 12, 0, X), n.ring((s * .54, -.1, .4), .4, 12, 0, X)], RAND, True, True) for s in (-1, 1)]
r = [Vector((0, -.5, .55)), Vector((0, .2, 1.05)), Vector((0, .8, 1.5)), Vector((0, .95, 1.62))]; n.rohr(r, [.36, .32, .34, .46], 10, ROSA, False, True); n.kugel((0, .82, 1.5), .3, 8, 5, ROSA2)
for i in range(5): a = i / 5 * TAU; n.kugel(r[3] + Vector((math.cos(a) * .42, -math.sin(a) * .28, math.sin(a) * .34)), .2, 6, 4, ROSA2)
fertig(n, "BluetenKanone")

# ================================ Goldenes Riesenrad (Zone 22): Nabe 12.6 hoch, Radius 10.4, dreht sich um Y (man schaut von vorn darauf)
n = neu(60); G1, G2 = lin('f0bd3f'), lin('d99c28')
for y in (-2.1, 2.1):
    for s in (-1, 1): stange(n, (s * 5.6, y * 1.25, -.05), (0, y * .85, 12.6), .3, bunt(G1, G2, a=.95, b=1.05), 8, .24)
    stange(n, (-3.7, y * 1.1, 4.3), (3.7, y * 1.1, 4.3), .16, HELL); stange(n, (-1.9, y, 8.4), (1.9, y, 8.4), .14, HELL)
stange(n, (0, -2.2, 12.6), (0, 2.2, 12.6), .42, EISEN, 12); [n.kugel((0, y, 12.6), .75, 10, 7, ROT) for y in (-2.2, 2.2)]
turm(n, (0, 0), ((0, 3.3), (.3, 3.1), (.31, .1)), 20, bunt(HELL, HELL2, a=.95, b=1.05), True)
fertig(n, "RadStuetze")
n = neu(61)                                                                   # Rad, Ursprung Nabe
RR = 10.4
for y in (-1.1, 1.1):
    for r, d in ((RR, .16), (6.2, .1)): n.rohr([Vector((math.sin(i / 40 * TAU) * r, y, math.cos(i / 40 * TAU) * r)) for i in range(41)], [d] * 41, 6, bunt(G1, G2, a=.95, b=1.08), False)
    for i in range(16): a = i / 16 * TAU; stange(n, (0, y * .6, 0), (math.sin(a) * RR, y, math.cos(a) * RR), .075 if i % 2 else .11, HELL2 if i % 2 else G1, 5)
for i in range(8): a = i / 8 * TAU; stange(n, (math.sin(a) * RR, -1.15, math.cos(a) * RR), (math.sin(a) * RR, 1.15, math.cos(a) * RR), .12, EISEN, 7)
for s in (-1, 1): n.loft([n.ring((0, s * 1.2, 0), 1.5, 16, 0, Y * s), n.ring((0, s * 1.35, 0), 1.35, 16, 0, Y * s)], ROT, True); [brett(n, (math.sin(i / 8 * TAU) * .95, s * 1.38, math.cos(i / 8 * TAU) * .95), X, Z, (.3, .3, .08), GOLD) for i in range(8)]
fertig(n, "Rad")
n = neu(62)                                                                   # Gondel: Ursprung Aufhängung, Boden 2.5 tiefer, zwei Bänke nebeneinander, schaut nach +Y
def gondel(c1, c2):
    for s in (-1, 1): stange(n, (s * .1, 0, .05), (s * 1.0, 0, -.55), .05, EISEN, 5); stange(n, (s * 1.0, 0, -.5), (s * 1.0, 0, -1.8), .05, EISEN, 5)
    turm(n, (0, 0), ((-2.55, .75), (-2.35, 1.05), (-1.65, 1.2)), 16, dauben(c1, c2, 16), False, True); scheibe(n, -2.32, 1.0, 16, HELL); turm(n, (0, 0), ((-1.7, 1.26), (-1.58, 1.26)), 16, GOLD, False)
    turm(n, (0, 0), ((-.55, 1.45), (-.2, .95), (.02, .1)), 16, dauben(c2, c1, 16), True); n.loft([n.ring((0, 0, -.55), 1.45, 16)[::-1]], hell(c1, .7), True)
    brett(n, (0, -.4, -2.02), X, Y, (1.6, .6, .12), HELL); brett(n, (0, -.72, -1.65), X, Z, (1.5, .5, .09), HELL2)
gondel(ROT, CREME); fertig(n, "GondelRot"); n = neu(63); gondel(BLAU, CREME); fertig(n, "GondelBlau")
n = neu(64)                                                                   # Lampen, zwei Sätze zum Abwechseln
for i in range(20): a = i / 20 * TAU; [n.kugel((math.sin(a) * RR, y, math.cos(a) * RR), .24, 7, 5, glut(lin(('ffe08a', 'ff8a7a', '8ad8ff', 'b8ff9a')[i % 4]), 1.0)) for y in (-1.3, 1.3)]
for i in range(8): a = (i + .5) / 8 * TAU; [n.kugel((math.sin(a) * 6.2, y, math.cos(a) * 6.2), .17, 6, 4, glut(lin('ffe9b0'))) for y in (-1.25, 1.25)]
fertig(n, "RadLichter")
n = neu(65)                                                                   # Leierkasten mit Wägelchen, Kurbel an der rechten Seite (.62, 0, 1.15)
brett(n, (0, 0, .95), X, Y, (1.15, .8, .85), ROT); brett(n, (0, 0, 1.42), X, Y, (1.3, .95, .1), GOLD); [stange(n, (-.4 + i * .16, .43, .75), (-.4 + i * .16, .43, 1.1 + .22 * math.sin(i * .6)), .055, GOLD, 6) for i in range(6)]
for s in (-1, 1): n.loft([n.ring((s * .66, 0, .4), .4, 12, 0, X), n.ring((s * .74, 0, .4), .4, 12, 0, X)], RAND, True, True); stange(n, (s * .35, -.4, 1.0), (s * .35, -1.1, .95), .04, HOLZ, 5)
fertig(n, "Leierkasten")
n = neu(66); stange(n, (0, 0, 0), (.16, 0, 0), .04, EISEN, 5); stange(n, (.16, 0, 0), (.16, 0, .3), .035, EISEN, 5); stange(n, (.16, 0, .3), (.36, 0, .3), .05, HOLZ, 6); fertig(n, "Leierkurbel")
n = neu(67); A1, A2 = lin('7a4a2a'), lin('e2b98a')                            # Affe mit rotem Hut, steht, schaut nach +Y
turm(n, (0, 0), ((.35, .26), (.7, .32), (1.0, .22)), 10, bunt(A1), True, True); n.kugel((0, .02, 1.3), .32, 10, 7, A1); n.kugel((0, .18, 1.24), .24, 9, 6, A2); turm(n, (0, 0), ((1.55, .2), (1.85, .2)), 9, ROT, True); stange(n, (.05, 0, 1.85), (.2, 0, 1.75), .02, GOLD, 4)
for s in (-1, 1): n.kugel((s * .33, 0, 1.33), .12, 7, 5, A2); auge(n, (s * .1, .36, 1.35), .06); n.rohr([(s * .15, 0, .42), (s * .2, .05, .05), (s * .2, .15, .03)], [.11, .09, .08], 6, A1)
n.rohr([(-.26, 0, .92), (-.45, .3, .8), (-.4, .55, .95)], [.09, .08, .08], 6, A1); n.rohr([(.26, 0, .92), (.6, .15, .95), (.75, .55, 1.1)], [.09, .08, .08], 6, A1); n.rohr([(0, -.25, .45), (0, -.6, .5), (0, -.7, .9), (0, -.5, 1.05)], [.06, .05, .04, .03], 5, A1); fertig(n, "LeierAffe")

# ================================ Holzrakete Sternschnuppe (Zone 23): 10.5 hoch, vier Sitze auf den Flossen
n = neu(70)
turm(n, (0, 0), ((0, 4.6), (.22, 4.4), (.23, .1)), 24, lambda m: hell(STEIN if random.random() < .5 else STEIN2, random.uniform(.92, 1.08)), True); turm(n, (0, 0), ((.23, 2.0), (.55, 1.8), (.56, 1.3)), 16, EISEN, False)
for i in range(12): w = i * 30; brett(n, P(w, 3.9, .24), P(w + 90, 1), P(w, 1), (.8, .5, .03), GOLD if i % 2 else DUNKEL)
fertig(n, "RaketenPlatz")
n = neu(71)
turm(n, (0, 0), ((.9, .75), (1.3, 1.15), (3.2, 1.45), (5.4, 1.4), (7.2, 1.05)), 16, dauben(HELL, HELL2, 16), False, True); turm(n, (0, 0), ((7.2, 1.1), (8.4, .75), (9.6, .3), (10.2, .04)), 16, bunt(ROT, a=.95, b=1.06), True)
for z, r in ((1.35, 1.2), (3.2, 1.49), (5.4, 1.44), (7.15, 1.12)): turm(n, (0, 0), ((z - .09, r), (z + .09, r)), 16, EISEN, False)
turm(n, (0, 0), ((.55, .85), (.95, .55)), 14, EISEN, False, True)
for w in (45, 225): m = P(w, 1.36, 4.6); d = P(w, 1); n.loft([n.ring(m, .52, 14, 0, d), n.ring(m + d * .16, .5, 14, 0, d)], GOLD, False); n.loft([n.ring(m + d * .1, .42, 14, 0, d)], glut(lin('9fe0ff'), .8), True)
for i in range(4):
    w = i * 90; d = P(w, 1); s = P(w + 90, 1); o = lambda r, z, b=0: d * r + s * b + Z * z
    for b in (-.13, .13): v = [o(1.2, 1.2, b), o(1.4, 3.6, b), o(2.4, 2.4, b), o(2.95, .55, b), o(2.5, .5, b), o(1.1, 1.0, b)]; [n.tri(v[0], p, q, hell(BLAU if i % 2 else ROT, random.uniform(.92, 1.06))) if b > 0 else n.tri(v[0], q, p, hell(BLAU if i % 2 else ROT, random.uniform(.92, 1.06))) for p, q in zip(v[1:], v[2:])]
    rn = [(1.4, 3.6), (2.4, 2.4), (2.95, .55), (2.5, .5)]; [n.viereck(o(*p, -.13), o(*q, -.13), o(*q, .13), o(*p, .13), GOLD) for p, q in zip(rn, rn[1:])]
    m = d * 2.15; brett(n, m + Z * 2.55, s, d, (.95, .8, .14), HOLZ); brett(n, m + Z * 2.68, s, d, (.8, .66, .12), KS[i]); brett(n, d * 1.8 + Z * 3.1, s, Z, (.8, .85, .1), hell(KS[i], .9)); [stange(n, m + s * .45 * k - d * .3 + Z * 3.0, m + s * .45 * k + d * .35 + Z * 3.0, .045, GOLD, 5) for k in (-1, 1)]
fertig(n, "Holzrakete")
n = neu(72); K = 20                                                           # Fallschirm, Ursprung = Spitze der Rakete
q = [n.ring((0, 0, z), r, K) for z, r in ((5.2, 4.3), (6.6, 3.7), (7.6, 2.3), (8.0, .2))]; n.loft(q, dauben(ROT, CREME, 10), True); n.loft([r[::-1] for r in q], dauben(hell(ROT, .8), hell(CREME, .85), 10), False)
for i in range(10): stange(n, P(i * 36, 4.3, 5.2), (0, 0, 0), .025, EISEN, 4)
fertig(n, "Fallschirm")
def kiste(n, c):
    brett(n, (0, 0, .5), X, Y, (1.5, 1.1, .95), HOLZ); [brett(n, (0, 0, z), X, Y, (1.6, 1.2, .1), RAND) for z in (.08, .95)]
    for i in range(3): x = (i - 1) * .45; stange(n, (x, 0, .9), (x, 0, 1.7), .13, c[i], 8); n.rohr([(x, 0, 1.7), (x, 0, 2.05)], [.18, .01], 8, GOLD)
n = neu(73); kiste(n, [ROT, BLAU, ROT]); z = [Vector((math.sin(i / 10 * TAU) * (.38 if i % 2 == 0 else .16), .57, .5 + math.cos(i / 10 * TAU) * (.38 if i % 2 == 0 else .16))) for i in range(10)]; [n.tri((0, .57, .5), z[i], z[(i + 1) % 10], GOLD) for i in range(10)]; fertig(n, "KisteStern")
n = neu(74); kiste(n, [lin('9a6b3f'), GOLD, lin('9a6b3f')]); n.kugel((0, .56, .5), .3, 9, 6, lin('9a6b3f')); n.kugel((0, .8, .42), .17, 7, 5, lin('5e3d24')); [auge(n, (s * .14, .8, .62), .05) or n.kugel((s * .22, .6, .76), .08, 6, 4, lin('7d5430')) for s in (-1, 1)]; fertig(n, "KisteKapi")

# ================================ Holzriese Hugo (Zone 25): Hüfte 5.6 hoch, Rumpf 5 hoch, Kopf 2.6
W1, W2, W3 = lin('9c6b42'), lin('87592f'), lin('c79a5e'); MOOS = lin('6f9a44')
n = neu(80)                                                                   # Bein: Ursprung Hüfte, Fuß 5.6 tiefer
n.kugel((0, 0, 0), .85, 10, 7, EISEN); turm(n, (0, 0), ((-2.7, .7), (-1.5, .85), (-.4, .75)), 12, dauben(W1, W2, 12), True, True); n.kugel((0, 0, -2.85), .72, 10, 7, RAND); turm(n, (0, 0), ((-4.9, .95), (-3.8, .85), (-3.1, .65)), 12, dauben(W2, W1, 12), True, True)
brett(n, (0, .45, -5.2), X, Y, (1.9, 3.1, .8), W2); brett(n, (0, .45, -5.55), X, Y, (2.05, 3.3, .14), EISEN); [n.klump((x, 1.95, -5.15), .42, bunt(W3), .8, .06) for x in (-.6, 0, .6)]
fertig(n, "RiesenBein")
n = neu(81)                                                                   # Rumpf: Ursprung Hüft-Mitte
turm(n, (0, 0), ((-.6, 1.3), (.1, 1.9), (1.6, 2.35), (3.4, 2.5), (4.5, 2.05), (5.0, 1.1)), 18, dauben(W1, W2, 18), True, True)
for z, r in ((.2, 1.97), (2.5, 2.5), (4.2, 2.26)): turm(n, (0, 0), ((z - .14, r), (z + .14, r + .02)), 18, EISEN, False)
stange(n, (-2.4, 0, 3.9), (-3.1, 0, 3.9), .7, EISEN, 10); stange(n, (2.4, 0, 3.9), (3.1, 0, 3.9), .7, EISEN, 10)
for s in (-1, 1): stange(n, (s * 1.0, 0, -.3), (s * 1.9, 0, -.3), .5, EISEN, 8); brett(n, (s * 2.25, 0, 4.95), X, Y, (1.5, 1.6, .16), HOLZ); kissen(n, (s * 2.25, .05, 5.12), KS[0 if s > 0 else 2], 1.0, .8); stange(n, (s * 1.8, .65, 5.0), (s * 1.8, .65, 5.75), .06, GOLD, 5); stange(n, (s * 2.75, .65, 5.0), (s * 2.75, .65, 5.75), .06, GOLD, 5); stange(n, (s * 1.8, .65, 5.75), (s * 2.75, .65, 5.75), .06, GOLD, 5)
n.loft([n.ring((0, 2.3, 3.2), 1.02, 18, 0, Y), n.ring((0, 2.62, 3.2), 1.0, 18, 0, Y)], GOLD, False); n.loft([n.ring((0, 2.5, 3.2), .86, 18, 0, Y)], DUNKEL, True)
for i in range(3): brett(n, (0, 2.2, 1.7 - i * .42), X, Z, (.9 - i * .1, .16, .16), EISEN)
for w, r, z in ((150, 2.35, 4.3), (200, 2.3, 4.45), (100, 2.4, 4.1), (240, 2.1, 1.0), (170, 2.2, 1.2)): n.klump(P(w, r, z), .5, bunt(MOOS, lin('5c8438')), .6, .2)
fertig(n, "RiesenRumpf")
n = neu(82)                                                                   # Kopf: Ursprung Hals
turm(n, (0, 0), ((-.1, .7), (.25, .7)), 12, EISEN, False); turm(n, (0, 0), ((.2, 1.1), (.5, 1.5), (1.9, 1.55), (2.5, 1.2), (2.65, .6)), 16, dauben(W3, lin('b98a50'), 16), True, True); turm(n, (0, 0), ((2.0, 1.58), (2.2, 1.5)), 16, EISEN, False)
for s in (-1, 1):
    m = Vector((s * .58, 1.38, 1.5)); n.loft([n.ring(m, .42, 12, 0, Y), n.ring(m + Y * .25, .42, 12, 0, Y)], EISEN, False); n.loft([n.ring(m + Y * .2, .36, 12, 0, Y)], glut(lin('ffd76a')), True); n.kugel(m + Y * .24, .14, 7, 5, DUNKEL); brett(n, m + Vector((0, .25, .52)), Vector((1, 0, -s * .18)), Z, (.85, .16, .2), RINDE)
    n.loft([n.ring((s * 1.5, 0, 1.3), .45, 10, 0, X * s), n.ring((s * 1.75, 0, 1.3), .4, 10, 0, X * s)], GOLD, True); n.rohr([(s * 1.7, 0, 1.3), (s * 2.0, 0, 1.6), (s * 2.0, 0, 2.3)], [.12, .12, .2], 8, EISEN)
n.kugel((0, 1.65, 1.08), .3, 8, 6, ROT); q = [Vector((x, 1.5 - abs(x) * .12, .72 - .18 * math.cos(x * 1.7))) for x in (-.75, -.4, 0, .4, .75)]; n.rohr(q, [.07, .09, .1, .09, .07], 6, DUNKEL); [brett(n, (x, 1.52, .62), X, Z, (.2, .2, .08), WEISS) for x in (-.24, .24)]
fertig(n, "RiesenKopf")
n = neu(83); n.kugel((0, 0, 0), .95, 11, 8, W3); turm(n, (0, 0), ((-2.7, .55), (-1.5, .68), (-.6, .6)), 12, dauben(W1, W2, 12), True, True); turm(n, (0, 0), ((-1.6, .72), (-1.35, .72)), 12, EISEN, False); fertig(n, "RiesenArm")
n = neu(84)                                                                   # Unterarm mit offener Hand: Ursprung Ellbogen, zeigt nach +Y, Sitz bei (0, 3.3, .55)
n.kugel((0, 0, 0), .7, 10, 7, RAND); n.loft([n.ring((0, y, 0), r, 12, 0, Y) for y, r in ((.3, .52), (1.4, .68), (2.3, .6))], dauben(W2, W1, 12), True, True)
brett(n, (0, 3.2, -.05), X, Y, (1.7, 1.9, .4), W3); [n.rohr([((i - 1.5) * .45, 4.05, 0), ((i - 1.5) * .47, 4.55, .15), ((i - 1.5) * .45, 4.75, .65)], [.2, .19, .14], 7, bunt(W3)) for i in range(4)]
for s in (-1, 1): n.rohr([(s * .8, 2.8, 0), (s * 1.15, 3.1, .3), (s * 1.0, 3.3, .75)], [.2, .19, .14], 7, bunt(W3))
kissen(n, (0, 3.2, .25), GRUEN, 1.1, .9, False); fertig(n, "RiesenHand")
n = neu(85); hz = [(0, -.8), (.75, .05), (.72, .5), (.38, .72), (0, .42), (-.38, .72), (-.72, .5), (-.75, .05)]; v = [Vector((x, 0, z)) for x, z in hz]; m = Vector((0, .3, .05))
for i in range(8): n.tri(m, v[(i + 1) % 8], v[i], glut(lin('ff5a6e'), .8 + .1 * (i % 3))); n.tri(m, v[i], v[(i + 1) % 8], glut(lin('ff5a6e'), .8))
fertig(n, "RiesenHerz")

raus(os.path.join(D, "..", "models", "waldwunsch.glb"), list(out.values()))
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
def bild(ziel, teile, gr, ri):
    objs = []
    for t, xf in teile: k = out[t].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    render_icon(ziel, objs, gr, cam_dir=ri)
    for k in objs: bpy.data.objects.remove(k)
def D3(w, a='Z'): return R(math.radians(w), 4, a)
BILDER = {
    "krabbe": ([("KrabbenLeib", EINS)] + [("KrabbenBein", T((s * 1.9, y, 1.35)) @ D3((0 if s > 0 else 180) + s * y * 16)) for s in (-1, 1) for y in (-.9, 0, .9)] + [("KrabbenArm", T((s * 1.5, 1.1, 1.5)) @ D3(-s * 28)) for s in (-1, 1)] + [("KrabbenZange", T((s * 1.5, 1.1, 1.5)) @ D3(-s * 28) @ T((0, 1.75, .55)) @ D3(25, 'X')) for s in (-1, 1)] + [("Zylinder", T((0, -1.2, 2.3)))], (.6, 1.6, .5)),
    "drache": ([("DracheNest", EINS), ("DracheLeib", T((0, 0, 2.4))), ("DracheKiefer", T((0, 3.0, 4.95)) @ D3(-14, 'X')), ("DracheFluegel", T((.9, .4, 2.9)) @ D3(-25, 'Y')), ("DracheFluegel", T((-.9, .4, 2.9)) @ D3(180) @ D3(-25, 'Y')), ("Blasebalg", T((3.8, 1.5, 0)))], (.9, 1.5, .5)),
    "stuhl": ([("RiesenStuhl", EINS), ("RiesenKatze", T((-5.5, 2.0, 0))), ("KatzenSchwanz", T((-7.3, 2.0, .6))), ("RiesenLampe", T((5.0, -1.5, 0)))], (.4, 1.6, .35)),
    "flieger": ([("PilzMast", EINS), ("PilzHut", T((0, 0, 6.6)))] + [("Kettensitz", T(P(i * 45, 4.1, 6.0)) @ D3(-i * 45 - 90) @ D3(28, 'Y')) for i in range(8)] + [("PilzMusiker", T(P(w, 3.4))) for w in (-25, 0, 25)] + [("Gluehglas", T(P(w, 6))) for w in (60, -60)], (.4, 1.6, .15)),
    "sumo": ([("SumoRing", EINS), ("SumoKapi", T((-1.75, 0, .36)) @ D3(-90)), ("SumoKapi", T((1.75, 0, .36)) @ D3(90)), ("SumoHuhn", T((0, -3.0, .4))), ("Faecher", T((.6, -2.8, 1.5))), ("BluetenKanone", T((5.6, 1.5, 0)) @ D3(60)), ("BluetenKanone", T((-5.6, 1.5, 0)) @ D3(-60))], (.35, 1.6, .5)),
    "rad": ([("RadStuetze", EINS), ("Rad", T((0, 0, 12.6))), ("RadLichter", T((0, 0, 12.6)))] + [("GondelRot" if i % 2 else "GondelBlau", T((math.sin(i / 8 * TAU) * 10.4, 0, 12.6 + math.cos(i / 8 * TAU) * 10.4))) for i in range(8)] + [("Leierkasten", T((5.8, 5.2, 0))), ("LeierAffe", T((5.8, 3.9, 0)))], (.5, 1.6, .1)),
    "rakete": ([("RaketenPlatz", EINS), ("Holzrakete", T((0, 0, .2))), ("KisteStern", T((5.2, 2, 0))), ("KisteKapi", T((-5.2, 2, 0)))], (.7, 1.5, .3)),
    "riese": ([("RiesenBein", T((s * 1.45, 0, 5.6))) for s in (-1, 1)] + [("RiesenRumpf", T((0, 0, 5.6))), ("RiesenKopf", T((0, 0, 10.6))), ("RiesenHerz", T((0, 2.52, 8.8))), ("Zylinder", T((0, -.1, 13.1)) @ Matrix.Scale(1.5, 4))] + [("RiesenArm", T((s * 3.6, 0, 9.5))) for s in (-1, 1)] + [("RiesenHand", T((s * 3.6, 0, 6.8))) for s in (-1, 1)], (.5, 1.6, .25)),
}
if len(sys.argv) > 1:
    for k, (t, r) in BILDER.items(): bild(os.path.join(sys.argv[1], k + ".png"), t, 640, r)
    for t in ("Plane", "Riesentrommel", "Regenbogen", "Fallschirm", "SumoHuhn", "PilzMusiker"): bild(os.path.join(sys.argv[1], "t_" + t + ".png"), [(t, EINS)], 380, (.6, 1.5, .5))
else:
    for k, (t, r) in list(BILDER.items()) + [("trommel", ([("Riesentrommel", EINS)], (.6, 1.5, .7))), ("regenbogen", ([("Regenbogen", EINS)], (.1, 1.6, .2)))]:
        p = os.path.join(D, "..", "icons", "ww_%s.png" % k); bild(p, t, 480, r)
        subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
