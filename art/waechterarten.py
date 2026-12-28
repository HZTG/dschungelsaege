# Update 199: zehn Wächter-Arten (waechter_trick.gd) -> models/waechterarten.glb. Je Art ein ganzer Körper W_<art> (26 m, Radius am Gesicht 3,3,
# das Gesicht setzt main.gd bei 9 m davor), dazu T_* = was beim Trick um ihn herum steht. Vorne = Blender +Y (Godot -Z).
# Das Material zeigt beide Seiten (blickfang.gdshader), darum nie zwei Flächen genau aufeinander. Mit Ordner als Aufruf-Wert: Vorschau.
from kit183 import *

HOLZ = lin('8a5a34'); HELL = lin('c49a62'); RINDE = lin('5f4430'); RINDE2 = lin('7a5a3e'); ROT = lin('d2503c'); CREME = lin('f4e3bd'); GRUEN = lin('5f9e3c'); MOOS = lin('6f8f3a')
DUNKEL = lin('2a211c'); WEISS = lin('fbf6e8'); GOLD = lin('f0b93a'); STEIN = lin('9a978a'); STEIN2 = lin('7d8078'); NACHT = lin('26385c'); ROSA = lin('ee86b4'); KOHLE = lin('2c2624'); GLUT = lin('ff7a1e'); EIS = lin('7fd4f2'); WOLKE = lin('eef3f6')
WATTE = lambda q=None, m=None: glut((.6, .62, .65), random.uniform(.9, 1.06) * (1 if q is None else .92 + .16 * max(q.z, -.7)))   # leuchtet ein wenig, sonst sieht Watte aus wie Stein
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def stamm(n, prof, col, k=14, beule=.07, krumm=(0, 0), dreh=0.0):
    """Stamm aus [(Höhe, Radius)], leicht beulig, nach oben um krumm versetzt, in sich gedreht"""
    b = [random.uniform(1 - beule, 1 + beule) for _ in range(k)]; hoch = prof[-1][0]
    n.loft([n.ring((krumm[0] * (z / hoch) ** 2, krumm[1] * (z / hoch) ** 2, z), lambda i, r=r: r * b[i], k, dreh * z / hoch) for z, r in prof], col)
def rillen(*cs): return lambda p: hell(cs[int((math.degrees(math.atan2(p.x, p.y)) + 180) / 26) % len(cs)], random.uniform(.9, 1.1))
def wurzeln(n, k, r, lang, dick, col, von=20):
    for i in range(k):
        w = von + i * 360 / k + random.uniform(-8, 8); l = lang * random.uniform(.85, 1.15)
        n.rohr([P(w, r * .7, 2.6), P(w, r + .4, 1.5), P(w + 6, r + l * .55, .7), P(w + 14, r + l, .05)], [dick, dick * .85, dick * .6, dick * .2], 7, col)
def busch(n, m, r, k, col, streu=.75):
    for i in range(k): v = Vector([random.gauss(0, .5) for _ in range(3)]) * r * streu; n.klump(Vector(m) + v, r * random.uniform(.5, .72), col, .8, .16)
def arm(n, s, col, a=(3.0, .2, 8.5), b=(6.0, 1.0, 10.5), c=(7.0, 2.0, 8.2), d=.75): n.rohr([(s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), (s * c[0], c[1], c[2])], [d, d * .75, d * .45], 8, col)
def zacke(n, p, d, lang, r, col, k=5): p = Vector(p); n.rohr([p, p + Vector(d).normalized() * lang], [r, .02], k, col)
def stern(n, m, r, d, col, dick=.3):
    m = Vector(m); d = Vector(d).normalized(); q = d.to_track_quat('Z', 'Y'); ps = [m + q @ Vector((math.sin(i * TAU / 10) * r * (1 if i % 2 == 0 else .45), math.cos(i * TAU / 10) * r * (1 if i % 2 == 0 else .45), 0)) for i in range(10)]
    for i in range(10): n.tri(ps[i], ps[(i + 1) % 10], m + d * r * dick, col); n.tri(ps[(i + 1) % 10], ps[i], m - d * r * dick, col)
def scheibe_(n, z, r, h, col, k=18, rand=None): n.loft([n.ring((0, 0, zz), rr, k) for zz, rr in ((z, r), (z + h, r * .97), (z + h, r * .8), (z + h * .7, r * .78))], rand or col, False); n.loft([n.ring((0, 0, z + h * .7), r * .78, k)], col, True)


# ---- 1 Wurzelkönig: Wurzelfüße, Wurzelbart, Krone aus hochgebogenen Wurzeln mit Leuchtspitzen
n = neu(1); c = rillen(RINDE, RINDE2, HOLZ); stamm(n, ((0, 4.6), (1.5, 3.9), (4, 3.4), (9, 3.3), (14, 3.2), (17, 3.8), (18.5, 4.1), (18.6, 3.2)), c)
wurzeln(n, 11, 3.8, 5.0, 1.0, bunt(RINDE, RINDE2))
for i in range(9): w = -44 + i * 11; l = 4.2 - abs(i - 4) * .6; n.rohr([P(w, 3.2, 7.0), P(w, 4.0, 6.0), P(w + 3, 3.9, 6.6 - l), P(w, 4.4, 5.9 - l)], [.42, .4, .26, .03], 6, bunt(RINDE2, HELL))
for i in range(9): w = i * 40; n.rohr([P(w, 3.6, 17.6), P(w, 5.2, 19.2), P(w, 5.0, 21.5), P(w, 4.0, 23.6 + (i % 2) * 1.6)], [.75, .62, .45, .1], 7, bunt(RINDE2, HOLZ)); n.klump(P(w, 3.95, 23.8 + (i % 2) * 1.6), .5, glut(lin('7dff9a')))
for w in (70, 110, 250, 290, 160, 200): busch(n, P(w, 4.4, 14.5), 2.3, 5, bunt(GRUEN, MOOS))
fertig(n, "W_wurzel")
n = neu(11); n.klump((0, 0, 1.7), 1.35, glut(lin('6dff8e')), 1.25, .12)                         # Knoten: Wurzeln halten ein leuchtendes Herz fest
for i in range(5): w = i * 72; n.rohr([P(w, 2.3, -.1), P(w + 8, 1.7, .55), P(w + 30, 1.5, 1.6), P(w + 62, 1.05, 2.8), P(w + 100, .3, 3.6 + .3 * (i % 2))], [.18, .28, .2, .15, .04], 7, bunt(RINDE2, HOLZ))
for i in range(5): n.rohr([P(i * 72 + 20, .9, .3), P(i * 72 + 34, 2.0, .5), P(i * 72 + 40, 3.0, .02)], [.3, .22, .04], 6, bunt(RINDE, RINDE2))
fertig(n, "T_Knoten")

# ---- 2 Panzerträger: gedrungen, Schildkrötenpanzer auf dem Rücken, kleiner runder Kopfbusch, Arme für den Schild
n = neu(2); c = rillen(lin('6f7a48'), lin('808a55'), lin('5e6a3e')); stamm(n, ((0, 5.0), (2, 4.2), (6, 3.5), (9, 3.3), (13, 3.2), (15, 2.6), (16, 1.4)), c); wurzeln(n, 6, 4.0, 2.6, 1.3, bunt(lin('6f7a48')))
for ring_, (h, w0, m) in enumerate(((3.6, 0, 7), (8.0, 16, 7), (12.4, 0, 6), (16.0, 16, 4))):
    for i in range(m):
        w = 180 + (i - (m - 1) / 2) * 32; r = [5.0, 6.3, 5.7, 3.6][ring_]; p = P(w, r, h); a = P(w, 1, .1 + ring_ * .28).normalized(); u = a.to_track_quat('Z', 'Y')
        k = [p + u @ Vector((math.cos(j * TAU / 6) * 2.5, math.sin(j * TAU / 6) * 2.5, 0)) for j in range(6)]; kk = [p + a * .8 + u @ Vector((math.cos(j * TAU / 6) * 1.6, math.sin(j * TAU / 6) * 1.6, 0)) for j in range(6)]; ku = [q - a * 1.8 for q in k]
        f = hell(random.choice((lin('7b6a3a'), lin('8d7a45'), lin('6a5f38'))), 1); n.loft([ku, k, kk], lambda q, f=f: hell(f, random.uniform(.85, 1.15)), True); n.klump(p + a * .9, .7, bunt(MOOS), .5)
busch(n, (0, .3, 17.6), 3.6, 14, bunt(GRUEN, MOOS))
for s in (-1, 1): arm(n, s, bunt(lin('6f7a48')), b=(5.6, 2.4, 8.8), c=(4.6, 4.6, 7.0), d=.95)
fertig(n, "W_panzer")
n = neu(21); q = lambda r, z: [Vector((math.sin(i / 16 * TAU) * r, z, math.cos(i / 16 * TAU) * r + 4.2)) for i in range(16)]          # Schild: steht vor ihm, Nabe bei 4,2 m
n.loft([q(3.2, -.5), q(3.9, -.35), q(3.9, .1), q(3.3, .25), q(3.2, .05), q(1.3, .55), q(1.0, 1.0), q(.02, 1.2)], bunt(STEIN, STEIN2), True, True)
for i in range(8): w = i * 45; p = Vector((math.sin(math.radians(w)) * 2.3, .42, math.cos(math.radians(w)) * 2.3 + 4.2)); n.klump(p, .36, glut(lin('7fe8ff')) if i % 2 else bunt(MOOS), 1)
fertig(n, "T_Schild")

# ---- 3 Schnarcher: dick, schief, Moosdecke mit Zipfeln, hängende Zweige, Trommelschlägel im Gürtel
n = neu(3); c = rillen(lin('a58a6a'), lin('97795a'), lin('b59a78')); stamm(n, ((0, 4.4), (2, 5.0), (5, 5.0), (7.5, 3.8), (9.5, 3.4), (13, 3.5), (17, 3.0), (20, 1.8)), c, 16, .05, (2.2, -.6)); wurzeln(n, 5, 4.2, 2.4, 1.2, bunt(lin('97795a')))
for i in range(16): w = 60 + i * 16; l = 5.6 + 1.2 * (i % 3); n.blatt(P(w, 3.6, 13.2), P(w, 1, -.35), l, 2.6, hell(MOOS if i % 2 else GRUEN, random.uniform(.9, 1.1)), .2, 1.4, 4)
for i in range(26):
    w = i * 360 / 26; r = 1.6 + (i % 3) * .5; a = P(w, r, 19.3 - (i % 3) * .5) + Vector((2.0, -.5, 0)); e = a + P(w, 4.2 + (i % 2)); l = random.uniform(4, 7) if 70 < w < 290 else 2.6
    n.rohr([a, a + P(w, 2.4, 1.3), e, e + Vector((0, 0, -l))], [.4, .3, .18, .05], 5, HOLZ)
    for t in (.15, .5, .85): n.klump(e + Vector((0, 0, -l * t)), .95 - .3 * t, bunt(lin('8fae4a'), lin('7a9c40')), 1.1, .2)
busch(n, (2.1, -.6, 20.6), 2.8, 9, bunt(lin('8fae4a'), lin('7a9c40')))
for s in (-1, 1): stange(n, (s * 4.4, 2.6, 6.2), (s * 5.9, 3.4, 1.4), .22, HELL); n.kugel((s * 6.0, 3.45, 1.2), .6, 8, 6, CREME)
fertig(n, "W_trommel")
n = neu(31); prof = ((.0, 1.35), (.12, 1.6), (.42, 1.75), (.5, 1.8), (.56, 1.7)); n.loft([n.ring((0, 0, z), r, 16) for z, r in prof], bunt(ROT, lin('b8402f')), False); n.loft([n.ring((0, 0, .53), 1.68, 16), n.ring((0, 0, .56), .7, 16)], CREME, True)
for i in range(12): stange(n, P(i * 30, 1.8, .5), P(i * 30 + 15, 1.5, .06), .05, GOLD, 4)
fertig(n, "T_Trommel")
n = neu(33)                                                                 # Runde 201: Mast mit Wimpel und zwei gekreuzten Schlägeln, sonst sieht man die flache Trommel hinter Büschen nicht
for i in range(7): stange(n, (0, 2.0, i * .62), (0, 2.0, (i + 1) * .62), .13, (ROT, CREME)[i % 2], 7)
n.kugel((0, 2.0, 4.5), .3, 8, 6, GOLD)
n.loft([[Vector((x, 2.0 + d, z)) for d, z in ((-.05, 4.2 - .75 * x / 2.3), (.05, 4.2 - .75 * x / 2.3), (.05, 2.7 + .75 * x / 2.3), (-.05, 2.7 + .75 * x / 2.3))] for x in (.1, 1.2, 2.3)], lambda p: hell(GOLD if p.x > 1.2 else ROT, 1), True, True)
for s in (-1, 1): stange(n, (s * -.75, 1.85, 1.5), (s * .75, 1.8, 3.0), .1, HELL); n.kugel((s * .85, 1.8, 3.1), .3, 8, 6, CREME)
fertig(n, "T_Wimpel")
n = neu(32); n.kugel((0, 0, 0), 1.0, 14, 9, lin('bfe9ff')); fertig(n, "T_Blase")

# ---- 4 Hamsterbacke: dicke Backen, Eichelhut, buschiger Eichhörnchen-Schweif, Vorratsloch
n = neu(4); c = rillen(lin('a8743c'), lin('96642f'), lin('b98448')); stamm(n, ((0, 4.3), (2, 4.4), (5, 4.1), (8, 3.5), (12, 3.3), (15, 3.6), (16, 3.4)), c, 15, .05); wurzeln(n, 6, 3.8, 2.6, 1.1, bunt(lin('96642f')))
for s in (-1, 1): n.kugel((s * 2.6, 2.5, 6.9), 1.75, 12, 8, bunt(lin('d8a05c'), lin('cf9450'), a=.95, b=1.05)); n.klump((s * 5.0, .2, 15.4), 1.2, bunt(lin('96642f')))
prof = ((15.2, 4.6), (15.0, 5.4), (16.0, 5.6), (18, 5.0), (20, 3.6), (21.3, 1.4), (21.6, .8), (24.2, .55), (24.8, .75)); n.loft([n.ring((0, 0, z), lambda i, r=r, e=e: r * (1.03 if (i + e) % 2 else .97), 20, .1 * e) for e, (z, r) in enumerate(prof)], bunt(lin('6e4a2e'), lin('7d5636'), lin('5f3f27')), True)
for i in range(15): t = i / 14; a = -.5 + t * 4.6; m = Vector((0, -5.2 - 2.6 * math.sin(a * .72), 2.0 + 15 * t - 1.5 * math.sin(a))); n.klump(m, 1.1 + 2.0 * math.sin(math.pi * min(1, t * .85 + .12)), bunt(lin('d9762c'), lin('e88a3a'), lin('c2621f')), 1, .22)
for i in range(7): w = -36 + i * 12; n.kugel(P(w, 4.1 + .3 * (i % 2), 1.0 + .7 * (i % 2)), .55, 7, 5, HELL); n.kugel(P(w, 4.1 + .3 * (i % 2), 1.25 + .7 * (i % 2)), .6, 7, 4, RINDE, .5)
fertig(n, "W_eicheln")
n = neu(41); n.kugel((0, 0, 1.0), .55, 10, 8, glut(lin('e8a83c')), platt=1.2); n.kugel((0, 0, 1.22), .64, 10, 7, bunt(RINDE), .5); stange(n, (0, 0, 1.8), (.1, 0, 2.15), .09, RINDE)
for s in (-1, 1): stange(n, (s * .2, 0, .5), (s * .24, .1, .1), .09, RINDE); brett(n, (s * .24, .2, .06), X, Y, (.24, .44, .12), ROT); n.kugel((s * .2, .47, 1.12), .13, 7, 5, WEISS); n.kugel((s * .2, .57, 1.12), .07, 6, 4, DUNKEL)
fertig(n, "T_Eichel")

# ---- 5 Eulenbaum: Federohren, Augenkränze, Schnabel, Schuppenbauch, Flügel aus Ästen
n = neu(5); c = rillen(lin('8c7a6a'), lin('7a6858'), lin('9d8b7a')); stamm(n, ((0, 3.9), (2, 4.4), (6, 4.3), (9, 3.7), (13, 3.9), (16, 3.6), (18, 2.4), (18.8, .4)), c, 16, .04)
for row in range(5):
    for i in range(9 - row % 2): w = (i - (8 - row % 2) / 2) * 11.5; p = P(w, 4.75 - row * .06, 6.0 - row * 1.15); n.blatt(p, Vector((p.x * .06, p.y * .06, -1)), 1.9, 1.3, hell((CREME, lin('d9c4a0'), lin('c2a67e'))[(i + row) % 3], random.uniform(.94, 1.06)), .15, 0, 1)
for s in (-1, 1):
    for i in range(16): w = i * 22.5; d = Vector((math.sin(math.radians(w)), .28, math.cos(math.radians(w)))); m = Vector((s * 1.75, 3.35, 9.0)) + d * 1.35; n.blatt(m, d, 1.35, .8, hell(CREME if i % 2 else HELL, random.uniform(.95, 1.05)), .15, 0, 1)
    for i in range(6): zacke(n, (s * (1.6 + i * .33), .8 - i * .15, 16.4), (s * (.55 + i * .16), .05, 1), 6.2 - i * .75, .62, hell(lin('7a6858'), .85 + .07 * i))
    for i in range(9): z = 13.4 - i * .9; n.blatt((s * 3.7, -.2, z), (s * (.75 - i * .05), -.35, -.75), 6.4 - i * .32, 1.9, hell(lin('7a6858') if i % 2 else lin('a08c76'), random.uniform(.9, 1.1)), .2, .25, 3)
    for j in (-1, 0, 1): n.rohr([(s * 1.8, 3.6, .8), (s * 1.8 + j * .9, 5.0, .7), (s * 1.8 + j * 1.2, 6.0, .06)], [.55, .42, .05], 6, GOLD)
n.rohr([(0, 3.6, 8.7), (0, 4.9, 8.2), (0, 5.0, 7.0)], [.85, .6, .04], 6, GOLD)
fertig(n, "W_starr")

# ---- 6 Wattebart: schlank, wie ein Korkenzieher gedreht, Wolkenbart, Wolkenhaube, Wetterfahne
n = neu(6); stamm(n, ((0, 4.4), (1.5, 3.3), (5, 2.9), (9, 3.2), (13, 2.6), (17, 2.2), (21, 1.6)), lambda p: hell((lin('8f9a94'), lin('75827c'))[int((math.degrees(math.atan2(p.x, p.y)) + 180 - p.z * 11) / 45) % 2], random.uniform(.92, 1.08)), 16, .12, (0, 0), 3.4); wurzeln(n, 7, 3.0, 3.2, .8, bunt(lin('75827c')))
for i in range(17): w = -64 + i * 8; t = 1 - abs(i - 8) / 8; n.klump(P(w, 3.5 + .5 * t, 6.9 - 2.9 * t * random.uniform(.5, 1)), 1.0 + .55 * t, WATTE, .95, .1)
for i in range(30): w = i * 47; r = 1.5 + 4.2 * random.random() ** .6; n.klump(P(w, r, 20.6 + random.uniform(-1.2, 2.6) * (1 - r / 7)), 1.9, WATTE, .8, .1)
stange(n, (0, 0, 21), (0, 0, 27), .14, STEIN2); brett(n, (0, 0, 26.2), X, Y, (4.2, .16, .16), GOLD); n.tri((2.0, 0, 26.8), (3.2, 0, 26.2), (2.0, 0, 25.6), GOLD); n.viereck((-2.1, .02, 26.9), (-1.2, .02, 26.3), (-1.2, .02, 26.1), (-2.1, .02, 25.5), ROT)
for s in (-1, 1): arm(n, s, bunt(lin('75827c')), a=(2.4, 0, 11.5), b=(5.4, .8, 13.6), c=(6.6, 1.2, 16.5), d=.6); busch(n, (s * 6.7, 1.2, 17.2), 1.5, 5, WATTE)
fertig(n, "W_wolke")
n = neu(61)
for i in range(34):
    w = i * 33.7; n.klump(P(w, 5.2 + random.uniform(-.4, .6), .9 + (i * 1.9) % 7.2), random.uniform(1.0, 1.6), WATTE, .7, .12)
for j in range(3): n.rohr([P(j * 120 + i * 9, 6.9 - i * .05, 1.2 + j * 2.1 + i * .06) for i in range(10)], [.05 + .05 * i for i in range(9)] + [.02], 5, WEISS)
fertig(n, "T_Wolkenring")

# ---- 7 Blütenschelm: grüner Stiel, riesige Blüte um den Kopf, zwei Blatthände, Ranken
n = neu(7); c = rillen(lin('5a8f45'), lin('4c7d3a'), lin('6ba050')); stamm(n, ((0, 4.0), (1.5, 3.2), (4, 2.9), (7, 3.1), (9.5, 3.4), (12.5, 3.0), (14, 1.6), (14.5, .3)), bunt(lin('f3c64a'), lin('f7d66a')), 16, .03)
stamm(n, ((0, 4.12), (1.5, 3.32), (4, 3.05), (5.4, 3.25), (5.8, 3.9)), c, 16, .03); wurzeln(n, 6, 3.4, 2.8, .8, bunt(lin('4c7d3a')))
for lage, (r0, l, b, f) in enumerate(((2.9, 9.0, 4.6, lin('d85c9c')), (2.7, 6.6, 3.9, ROSA))):
    for i in range(10): w = i * 36 + lage * 18; d = Vector((math.sin(math.radians(w)), -.32 + lage * .3, math.cos(math.radians(w)))); n.blatt(Vector((0, -.6 + lage * .7, 9.6)) + d * r0, d, l, b * 1.5, hell(f, random.uniform(.93, 1.07)), .22, .06, 3, .5)
for s in (-1, 1):
    n.rohr([(s * 2.6, .6, 4.6), (s * 5.4, 1.6, 5.6), (s * 6.6, 2.4, 7.4)], [.5, .4, .28], 7, lin('4c7d3a'))
    for j in range(4): n.blatt((s * 6.6, 2.4, 7.3), (s * (.1 + .35 * j), .3, 1.1 - .38 * j), 2.8, 1.1, hell(GRUEN, .9 + .07 * j), .2, .1, 1)
for i in range(6): w = i * 60 + 30; n.rohr([P(w, 3.6, .2), P(w + 25, 3.7, 2.0), P(w + 60, 3.4, 4.0)], [.22, .18, .05], 5, lin('6ba050')); n.klump(P(w + 60, 3.6, 4.1), .55, bunt(ROT, GOLD, WEISS))
fertig(n, "W_versteck")
n = neu(71); n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1.12 if i % 2 else .9), 12, z * .28) for z, r in ((.0, .5), (.35, .85), (1.1, 1.15), (1.9, .95), (2.6, .5), (3.0, .05))], lambda p: hell(ROSA if (int(math.degrees(math.atan2(p.x, p.y)) + 180) // 30) % 2 else lin('d85c9c'), random.uniform(.94, 1.06)), True)
for i in range(6): n.blatt(P(i * 60, .35, .1), P(i * 60, 1, .7), 1.7, .95, hell(GRUEN, random.uniform(.9, 1.1)), .2, .5, 2)
fertig(n, "T_Knospe")
n = neu(72)
for s in (-1, 1):
    for j in range(5): n.blatt((s * 3.4, .5, -1.3), (-s * (1.1 - .1 * j), .12 * (j % 2), -.15 + .38 * j), 4.0 - .2 * j, 1.25, hell(GRUEN, .86 + .07 * j), .18, .05, 2)
fertig(n, "T_Haende")

# ---- 8 Hitzkopf: verkohlt, Glutrisse, Flammenhaar, Dampf-Schlote als Ohren
n = neu(8); c = bunt(KOHLE, lin('3a322e'), lin('4a3f39')); stamm(n, ((0, 4.7), (1.5, 3.9), (5, 3.4), (9, 3.3), (13, 3.6), (16, 3.9), (17.4, 3.0), (17.6, .4)), c, 13, .09); wurzeln(n, 7, 3.8, 3.0, 1.1, c)
for i in range(11):
    w = 30 + i * 30; h = random.uniform(1.5, 4); pf = [P(w + random.uniform(-9, 9), 3.55 + .55 * max(0, 1 - z / 3) + (.2 if z > 12 else 0), z) for z in (h, h + 2.4, h + 4.6, h + 7.2, h + 9.5)]; n.rohr(pf, [.05, .26, .16, .24, .03], 4, glut(GLUT))
for i in range(22): w = i * 51; r = 3.1 * (i % 5) / 4.4; l = 7.5 - r * 1.1 + random.uniform(-1, 1); p = P(w, r, 17.0); n.rohr([p, p + P(w, .9, l * .3), p + P(w + 30, .5, l * .65), p + P(w, .1, l)], [1.05, 1.15, .6, .03], 6, glut((lin('ff4a14'), lin('ff8a1e'), lin('ffc23a'))[i % 3]))
for s in (-1, 1): n.rohr([(s * 3.0, 0, 12.4), (s * 4.8, 0, 12.8), (s * 5.2, 0, 14.6)], [.8, .8, .9], 9, bunt(STEIN2), False); n.loft([n.ring((s * 5.2, 0, 14.3), .72, 9)], glut(GLUT), True); arm(n, s, c, a=(3.2, .4, 6.6), b=(5.6, 1.4, 7.2), c=(6.2, 2.6, 9.6), d=.8)
fertig(n, "W_hitzkopf")
n = neu(81); n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1.05 if i % 3 else .93), 18) for z, r in ((.0, 2.1), (.24, 2.0), (.26, 1.7), (.14, 1.6))], bunt(STEIN, STEIN2), False); n.loft([n.ring((0, 0, .16), 1.62, 18), n.ring((0, 0, .18), .9, 18)], lambda p: glut(lin('3fa9e0') if p.length > 1.2 else lin('6cc6f0')), True)
for i in range(5): n.blatt(P(i * 72, 1.75, .2), P(i * 72 + 20, 1, 1.3), 1.5, .5, hell(GRUEN, random.uniform(.9, 1.1)), .2, .5, 2)
fertig(n, "T_Pfuetze")
n = neu(82)
for i in range(18): w = i * 20; l = 1.6 + 1.5 * ((i * 7) % 5) / 4; p = P(w, 4.9, .05); n.rohr([p, p + P(w, .3, l * .35), p + P(w + 40, .15, l)], [.5, .55, .02], 5, glut((lin('ff4a14'), lin('ff8a1e'), lin('ffc23a'))[i % 3]))
fertig(n, "T_Glut")

# ---- 9 Lampenkönig: Bündel aus Kristallsäulen, Kronleuchter mit bunten Lampen
n = neu(9); FA = [lin('ff7a8a'), lin('ffd75a'), lin('7df0a0'), lin('74c8ff'), lin('c79bff')]
stamm(n, ((0, 3.6), (4, 3.1), (9, 3.15), (14, 2.8), (18, 2.2)), rillen(lin('7fb0d8'), lin('6a9ac6'), lin('9cc8e8')), 9, .1)
for i in range(16): w = i * 22.5; vorn = w < 40 or w > 320; kristall(n, P(w, 3.0, .0), P(w, .16 if not vorn else .3, 1), (3.4 if vorn else 9.5) + (i * 5) % 6, .95 + .2 * (i % 3), hell((lin('8cc4e8'), lin('a9b8f0'), lin('9ce4dc'))[i % 3], 1), WEISS)
for w0, r, h in ((0, 6.4, 18.5), (30, 4.0, 21.5)):
    n.rohr([P(i * 20, r, h) for i in range(19)], [.24] * 19, 6, GOLD, False)
    for i in range(10 if r > 5 else 5): w = w0 + i * (36 if r > 5 else 72); stange(n, (0, 0, h + .8), P(w, r, h), .12, GOLD); stange(n, P(w, r, h), P(w, r, h - 1.0), .06, GOLD); kristall(n, P(w, r, h - .8), (0, 0, -1), 1.9, .52, glut(FA[i % 5]))
stange(n, (0, 0, 17), (0, 0, 24), .3, GOLD); kristall(n, (0, 0, 23.6), (0, 0, 1), 3.4, .9, glut(FA[3]))
fertig(n, "W_lichter")
n = neu(91); scheibe_(n, 0, 1.75, .22, (*lin('dfeaf2'), .5), 12, bunt(lin('8cc4e8'), lin('a9b8f0')))
for i in range(6): kristall(n, P(i * 60, 1.72, .05), P(i * 60, .5, 1), .8, .2, lin('8cc4e8'), WEISS)
fertig(n, "T_Platte")

# ---- 10 Sternengucker: nachtblau mit Sternen, spitzer Hut, langer Bart, Fernrohr
n = neu(10); c = rillen(NACHT, lin('2f4570'), lin('20304f')); stamm(n, ((0, 5.0), (2, 4.4), (6, 3.7), (9, 3.3), (12, 3.2), (14.5, 3.0)), c, 14, .05)
for i in range(30): w = 40 + (i * 67) % 280; z = 1.2 + (i * 3.7) % 11; r = 4.75 - z * .13; stern(n, P(w, r + .12, z), .42 + .25 * (i % 3), P(w, 1), glut(GOLD))
prof = ((14.0, 6.6), (13.7, 7.0), (14.3, 6.8), (14.9, 3.7), (18, 2.7), (21.5, 1.5), (24, .7), (25.6, .05)); n.loft([n.ring((.0 if z < 18 else (z - 18) ** 1.5 * .1, 0, z), r, 16) for z, r in prof], lambda p: hell(lin('4a3a8c') if p.z < 14.8 else lin('5a48a8'), random.uniform(.92, 1.08)), True)
n.loft([n.ring((0, 0, z), r, 16) for z, r in ((14.95, 3.95), (15.0, 4.05), (16.0, 3.75), (16.1, 3.5))], GOLD, False)
for i in range(7): stern(n, P(i * 51.4, 3.1 - i % 2 * .7, 18 + i % 2 * 2.3), .7, P(i * 51.4, 1, .25), glut(lin('fff0a8')))
stern(n, (2.2, 0, 26.3), 1.4, (0, 1, 0), glut(GOLD), .35)
for i in range(15): w = -38 + i * 5.4; t = 1 - abs(i - 7) / 7; n.blatt(P(w, 3.55, 7.2), (P(w, .3, -1)), 2.4 + 4.0 * t, 1.1, hell(lin('d8dcec'), random.uniform(.92, 1.06)), .2, .1, 3, .6)
n.rohr([(3.0, 1.0, 6.4), (5.0, 2.4, 7.0), (5.8, 3.6, 8.6)], [.7, .55, .4], 8, NACHT); n.rohr([(5.5, 2.6, 8.2), (5.9, 4.4, 9.6), (5.95, 4.6, 9.75), (6.5, 7.2, 11.8)], [.55, .55, .75, .8], 10, bunt(GOLD, lin('d9a02e'), a=.95, b=1.05)); n.klump((6.55, 7.3, 11.9), .6, glut(EIS))
fertig(n, "W_sterne")
n = neu(101); stern(n, (0, 0, 0), 1.3, (0, 1, 0), glut(GOLD), .38); fertig(n, "T_Stern")
n = neu(102); n.loft([n.ring((0, 0, z), r, 28) for z, r in ((.04, 2.1), (.1, 2.05), (.1, 1.85), (.04, 1.8))], glut(GOLD), False)
for i in range(8): stern(n, P(i * 45, 1.95, .14), .34, (0, 0, 1), glut(lin('fff0a8')), .25)
fertig(n, "T_Kreis")
n = neu(103); n.klump((0, 0, 0), .5, glut(GLUT), 1, .2); n.klump((0, 0, .1), .42, bunt(KOHLE), 1.25, .35); fertig(n, "T_Kohle")

raus(os.path.join(D, "..", "models", "waechterarten.glb"), list(out.values()))
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
if len(sys.argv) > 1:
    def gesicht(s=1.0):
        g = Netz()
        for x in (-1, 1): g.kugel((x * 1.15 * s, 3.3, 9), 1.08 * s, 10, 7, WEISS); g.kugel((x * 1.15 * s, 3.3 + .86 * s, 8.9), .5 * s, 8, 6, DUNKEL)
        g.kugel((0, 3.5, 7.4), .8, 8, 6, lin('591a14'), platt=.5); return g.obj("ges%s" % s, M)
    ges = {1: gesicht(), 1.5: gesicht(1.5)}
    for a in ("wurzel panzer trommel eicheln starr wolke versteck hitzkopf lichter sterne").split():
        if len(sys.argv) > 2 and a not in sys.argv[2:]: continue
        t = [(out["W_" + a], EINS), (ges[1.5 if a == "starr" else 1], EINS)] + {"panzer": [(out["T_Schild"], T((0, 5.2, 0)))], "trommel": [(out["T_Trommel"], T((-5, 8, 0))), (out["T_Trommel"], T((5, 9, 0))), (out["T_Wimpel"], T((-5, 8, 0))), (out["T_Wimpel"], T((5, 9, 0)))], "eicheln": [(out["T_Eichel"], T((x, 9, 0))) for x in (-4, 0, 4)], "wolke": [], "versteck": [(out["T_Knospe"], T((x, 9, 0))) for x in (-5, 5)],
            "hitzkopf": [(out["T_Pfuetze"], T((-7, 8, 0))), (out["T_Glut"], EINS)], "lichter": [(out["T_Platte"], T((x, 9, 0))) for x in (-5, 0, 5)], "sterne": [(out["T_Kreis"], T((-6, 9, 0))), (out["T_Stern"], T((-6, 9, 5)))]}.get(a, [])
        objs = []
        for o, xf in t: k = o.copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
        render_icon(os.path.join(sys.argv[1], a + ".png"), objs, 560, cam_dir=(.45, 1.6, .2))
        for k in objs: bpy.data.objects.remove(k)
