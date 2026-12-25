# Update 199: sieben neue Gebäude für die späten Zonen (kugelbahn.gd, wolkenmaschine.gd, nussknacker.gd, ballon.gd, spiegelhaus.gd,
# minicamp.gd, spieluhr.gd) -> models/spaetbauten.glb und icons/sb_*.png. Vorne = Blender +Y (Godot -Z).
# Das Material zeigt beide Seiten (blickfang.gdshader), darum nie zwei Flächen genau aufeinander.
# Mit Ordner als Aufruf-Wert: nur Vorschau-Bilder. Maße, die im Spiel gebraucht werden, stehen auch in den gd-Dateien.
from kit183 import *

HOLZ = lin('8a5a34'); HELL = lin('c49a62'); HELL2 = lin('d6b27a'); RINDE = lin('6e4a2e'); ROT = lin('d2503c'); CREME = lin('f4e3bd'); BLAU = lin('3f7fb5'); GRUEN = lin('5f9e3c')
DUNKEL = lin('2a211c'); WEISS = lin('fbf6e8'); EISEN = lin('4a4f58'); GOLD = lin('f0b93a'); KUPFER = lin('c8743c'); STEIN = lin('a9a493'); NACHT = lin('26385c'); LILA = lin('8a5fb5'); HAUT = lin('e8b083')
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
def auge(n, m, r=.07, d=Y): m = Vector(m); n.kugel(m, r, 7, 5, WEISS); n.kugel(m + Vector(d).normalized() * r * .55, r * .62, 6, 4, DUNKEL)
def boden(n, b, t, h=.08, c=HELL):
    k = round(b / .62)
    for i in range(k): brett(n, (-b / 2 + (i + .5) * b / k, 0, h / 2), Y, X, (t, b / k - .03, h), hell(c, random.uniform(.9, 1.08)))
def fass(n, prof, col, k=14, deckel=True, m=(0, 0)): n.loft([n.ring((m[0], m[1], z), r, k) for z, r in prof], col, deckel)
def fahne(n, p, c=ROT, s=.8): p = Vector(p); stange(n, p, p + Z * .9, .045, HOLZ); f = [p + Z * .9, p + Vector((s, 0, .68)), p + Z * .42]; n.tri(*f, c)
def dach(n, z0, z1, r, k, a, b, volant=.35):
    for i in range(k):
        u, v = i / k * 360, (i + 1) / k * 360; c = a if i % 2 else b; p, q, o = P(u, r, z0), P(v, r, z0), Vector((0, 0, z1))
        n.tri(q, p, o, c); n.tri(p, q, Vector((0, 0, z1 - .15)), hell(c, .72)); m = P((u + v) / 2, r, z0 - volant); n.tri(p, q, m, c)

# ================================ Kugelbahn: Turm mit Wendel, Klangstäbe, Schale. bahn() steht genauso in kugelbahn.gd
SR = 2.3
def wendel(u): w = 90 + 900 * u; return P(w, SR, 6.0 - 4.1 * u)
n = neu(1); boden(n, 7.0, 6.2)
for w in (45, 135, 225, 315): stange(n, P(w, 1.35, .02), P(w, 1.15, 7.0), .13, HOLZ); 
for z in (1.6, 3.4, 5.2):
    for w in (45, 135, 225, 315): stange(n, P(w, 1.3, z), P(w + 90, 1.3, z + .9), .06, HELL)
fass(n, ((6.5, .001), (6.55, 1.7), (6.75, 1.7), (6.8, .001)), bunt(HELL), 12, False)
dach(n, 7.7, 9.4, 2.1, 12, ROT, CREME)
for w in (45, 135, 225, 315): stange(n, P(w, 1.3, 6.7), P(w, 1.5, 7.75), .08, HOLZ)
n.kugel((0, 0, 9.45), .2, 8, 5, GOLD); fahne(n, (0, 0, 9.5), BLAU)
N = 75
for i in range(N):                                                              # Rinne: Boden und zwei Wangen
    a, b = 90 + 900 * i / N, 90 + 900 * (i + 1) / N; za, zb = 6.0 - 4.1 * i / N, 6.0 - 4.1 * (i + 1) / N; c = hell(HELL2 if i % 2 else HELL, random.uniform(.94, 1.06))
    q = lambda w, r, z: P(w, r, z)
    n.viereck(q(b, SR - .3, zb - .2), q(b, SR + .3, zb - .2), q(a, SR + .3, za - .2), q(a, SR - .3, za - .2), c)
    n.viereck(q(a, SR - .3, za - .26), q(a, SR + .3, za - .26), q(b, SR + .3, zb - .26), q(b, SR - .3, zb - .26), hell(c, .7))
    for r in (SR - .3, SR + .3):
        o = [q(a, r, za - .26), q(b, r, zb - .26), q(b, r, zb + .08), q(a, r, za + .08)]; n.viereck(*o, HOLZ)
for i in range(20): w = 90 + 45 * i; stange(n, P(w, 1.25, 5.65 - 4.1 * i / 20), P(w, SR + .25, 5.72 - 4.1 * i / 20), .05, EISEN, 5)
for s in (-.3, .3): stange(n, (-SR + s, -.05, 1.72), (-SR + s, 1.75, 1.6), .06, HOLZ)       # Auslauf links nach vorn
for i in range(6): brett(n, (-SR, .15 + i * .3, 1.65 - i * .022), X, Y, (.6, .27, .06), hell(HELL2, random.uniform(.92, 1.06)))
for w, z in ((90, 5.9),): stange(n, (SR, 0, .02), (SR, 0, 6.4), .09, EISEN); stange(n, (SR + .45, 0, .02), (SR + .45, 0, 6.4), .06, EISEN)
for x in (-2.75, 2.35):
    stange(n, (x, 2.5, .02), (x, 2.5, 1.3 - .17 * (x + 2.75)), .09, HOLZ)
stange(n, (-2.8, 2.22, 1.22), (2.4, 2.22, .5), .05, HOLZ); stange(n, (-2.8, 2.78, 1.22), (2.4, 2.78, .5), .05, HOLZ)
fertig(n, "KugelTurm")
n = neu(2)
for i in range(1): brett(n, (0, 0, 0), X, Y, (.5, 1.0, .1), WEISS); 
for s in (-1, 1): n.kugel((0, s * .38, .06), .04, 6, 3, EISEN)
fertig(n, "KlangStab")
n = neu(3); fass(n, ((.0, .35), (.1, .5), (.45, .62), (.5, .62), (.5, .52), (.15, .4)), bunt(HOLZ, RINDE), 14, True); fertig(n, "KugelSchale")
n = neu(4); fass(n, ((-.24, .12), (-.2, .28), (.02, .3), (.02, .24), (-.14, .22)), KUPFER, 10, True); fertig(n, "KugelBecher")
n = neu(5); fass(n, ((0, .3), (.7, .36), (.75, .36), (.75, .3), (.6, .28)), bunt(HELL, HOLZ), 12, True)
for i in range(9): w = i * 40; n.kugel(P(w, .16 if i else 0, .72), .13, 8, 6, [ROT, BLAU, GOLD, GRUEN, LILA][i % 5])
fertig(n, "KugelKorb")

# ================================ Wolken-Maschine: Schlot-Mündung (0, -.4, 5.6), Blasebalg eigenes Stück
n = neu(10); boden(n, 6.0, 5.4)
for w in (45, 135, 225, 315): n.rohr([P(w, 1.35, .15) + Vector((0, -.4, 0)), P(w, 1.1, .9) + Vector((0, -.4, 0))], [.2, .16], 7, EISEN)
fass(n, ((.6, .7), (.9, 1.35), (1.6, 1.6), (2.4, 1.5), (3.0, 1.0), (3.2, .55)), bunt(KUPFER, a=.92, b=1.08), 16, True, (0, -.4))
for z, r in ((1.6, 1.63), (2.45, 1.5)): fass(n, ((z - .09, r), (z - .09, r + .07), (z + .09, r + .07), (z + .09, r)), GOLD, 16, False, (0, -.4))
for i in range(16): n.kugel(Vector((0, -.4, 0)) + P(i * 22.5, 1.7, 1.6), .05, 5, 3, HELL2)
fass(n, ((3.1, .5), (4.3, .42), (4.6, .55), (5.2, .95), (5.6, 1.15), (5.6, 1.0), (5.0, .6)), bunt(CREME, WEISS), 14, True, (0, -.4))
fass(n, ((4.35, .46), (4.35, .54), (4.55, .56), (4.55, .5)), ROT, 14, False, (0, -.4))
n.rohr([(0, 1.05, 1.9), (0, 1.3, 1.9)], [.52, .52], 14, GOLD); n.rohr([(0, 1.25, 1.9), (0, 1.34, 1.9)], [.42, .42], 14, NACHT)       # Schauglas
for i in range(5): n.kugel((-.2 + .1 * i, 1.35, 1.8 + .12 * math.sin(i * 2)), .1, 6, 4, WEISS)
n.rohr([(1.4, .3, 1.2), (2.0, .7, .9)], [.14, .14], 8, EISEN)                                                                # Rohr zum Blasebalg
for s in (-1, 1): stange(n, (-2.6 + (s + 1) * .9, 1.6, .02), (-2.6 + (s + 1) * .9, 1.6, 2.6), .08, HOLZ)                           # Tafel mit neun Haken
brett(n, (-1.7, 1.6, 1.75), X, Z, (2.0, 1.5, .1), hell(NACHT, 1.4)); brett(n, (-1.7, 1.6, 2.6), X, Y, (2.3, .4, .1), ROT)
fertig(n, "WolkenKessel")
n = neu(11)                                                                     # Balg: Ursprung Scharnier, wird in der Höhe gestaucht
for i in range(4): fass(n, ((i * .28, .72), (i * .28 + .14, .52), (i * .28 + .28, .72)), bunt(lin('9c4a34')), 10, False)
fass(n, ((1.12, .78), (1.24, .78)), HELL, 10, True); fass(n, ((-.06, .78), (.04, .78)), HELL, 10, True)
stange(n, (0, 0, 1.2), (0, 1.1, 1.55), .07, HOLZ); brett(n, (0, 1.1, 1.55), X, Y, (.7, .14, .12), RINDE)
fertig(n, "Blasebalg")
def kreise(nr, name, pkt):
    n = neu(20 + nr)
    for x, z, r in pkt:
        k = max(1, round(r * 3))
        n.klump((x, 0, z), r, lambda q, m: hell(WEISS, .93 + .07 * max(q.z, -.6)), .95, .1); n.klump((x + r * .3, r * .35, z), r * .75, lambda q, m: hell(WEISS, .95 + .06 * max(q.z, -.6)), .95, .12); n.klump((x - r * .3, -r * .35, z), r * .75, lambda q, m: hell(WEISS, .95 + .06 * max(q.z, -.6)), .95, .12)
    fertig(n, "Wolke%d" % nr)
kreise(0, "Ente", [(-.9, .1, .42), (-.4, 0, .55), (.15, 0, .55), (.6, .2, .45), (.8, .75, .4), (1.25, .7, .2), (1.45, .68, .13), (-1.35, .35, .2)])
kreise(1, "Herz", [(-.45, .55, .5), (.45, .55, .5), (0, .3, .5), (-.65, .15, .35), (.65, .15, .35), (-.3, -.25, .4), (.3, -.25, .4), (0, -.7, .3), (0, -1.0, .15)])
kreise(2, "Axt", [(-.1, -1.2, .2), (-.1, -.85, .2), (-.1, -.5, .2), (-.1, -.15, .2), (-.1, .2, .2), (-.1, .55, .24), (.35, .6, .38), (.75, .6, .36), (.9, .95, .25), (.9, .25, .25), (-.4, .6, .2)])
kreise(3, "Hut", [(-1.2, -.3, .22), (-.8, -.35, .26), (-.4, -.35, .28), (0, -.35, .28), (.4, -.35, .28), (.8, -.35, .26), (1.2, -.3, .22), (-.35, .1, .42), (.35, .1, .42), (-.25, .55, .35), (.3, .5, .35)])
kreise(4, "Kapi", [(-.9, .1, .5), (-.35, .15, .58), (.25, .15, .55), (.8, .5, .42), (1.2, .4, .3), (.65, .95, .12), (-.95, -.5, .17), (-.45, -.5, .17), (.2, -.5, .17), (.55, -.45, .17)])
kreise(5, "Fisch", [(-.2, 0, .5), (.3, 0, .55), (.8, 0, .4), (1.15, 0, .2), (-.7, 0, .32), (-1.1, .3, .27), (-1.1, -.3, .27), (.2, .6, .2)])
kreise(6, "Baum", [(0, -1.1, .2), (0, -.75, .2), (0, -.4, .22), (-.6, .1, .4), (0, .1, .5), (.6, .1, .4), (-.35, .6, .4), (.35, .6, .4), (0, 1.0, .33)])
kreise(7, "Schnecke", [(-1.0, -.4, .2), (-.6, -.42, .25), (-.1, -.42, .27), (.4, -.42, .27), (.85, -.3, .25), (1.1, .1, .22), (1.2, .5, .1), (1.0, .5, .1), (-.35, .2, .45), (.1, .35, .42), (-.05, .7, .35)])
kreise(8, "Mond", [(.2, 1.0, .25), (-.25, .8, .35), (-.55, .4, .42), (-.62, -.05, .45), (-.5, -.5, .42), (-.18, -.85, .35), (.25, -1.0, .25)])

# ================================ Riesen-Nussknacker (Holzfäller), Kiefer dreht um (0, .55, 3.95)
def nk(n):
    boden(n, 5.4, 4.8)
    fass(n, ((.05, 1.5), (.55, 1.5), (.6, 1.35)), bunt(STEIN, a=.9, b=1.05), 12)
    for s in (-1, 1):
        n.rohr([(s * .48, .0, .6), (s * .48, .0, 1.7)], [.38, .34], 9, NACHT); brett(n, (s * .48, .28, .72), X, Y, (.62, .95, .32), DUNKEL)
        n.rohr([(s * 1.0, .0, 3.1), (s * 1.28, .1, 2.4), (s * 1.12, .35, 1.8)], [.3, .27, .22], 8, ROT); n.kugel((s * 1.12, .42, 1.7), .22, 7, 5, HAUT)
        brett(n, (s * .95, 0, 3.25), X, Y, (.62, .8, .16), GOLD)
    fass(n, ((1.6, .85), (1.9, 1.0), (2.6, 1.02), (3.2, .92), (3.4, .5)), lambda p: hell(ROT if (int((p.z + 9) * 3) + int((math.atan2(p.y, p.x) + 9) * 3)) % 2 else hell(ROT, .62), 1), 18)
    fass(n, ((1.72, 1.0), (1.72, 1.06), (1.95, 1.08), (1.95, 1.0)), DUNKEL, 14, False); brett(n, (0, 1.06, 1.84), X, Z, (.36, .3, .1), GOLD)
    for s in (-1, 1): stange(n, (s * .45, .92, 1.9), (s * .38, .85, 3.3), .07, NACHT, 5)
    fass(n, ((3.35, .72), (3.45, .78), (4.9, .74), (5.0, .5)), HAUT, 12)                                          # Kopf
    brett(n, (0, .72, 3.92), X, Z, (.98, .62, .1), DUNKEL)                                                       # Maul
    for i in range(6): brett(n, (-.38 + i * .152, .79, 4.17), X, Z, (.13, .16, .06), WEISS)
    n.kugel((0, .88, 4.45), .17, 8, 6, hell(ROT, 1.2))
    for s in (-1, 1): auge(n, (s * .3, .72, 4.62), .13); brett(n, (s * .3, .78, 4.83), (1, 0, -.25 * s), Z, (.36, .1, .1), RINDE); n.rohr([(s * .08, .86, 4.3), (s * .4, .84, 4.24), (s * .62, .7, 4.38)], [.1, .09, .03], 6, RINDE)
    for i in range(9): w = 60 + i * 30; n.klump(P(w, .72, 3.75), .3, bunt(RINDE), 1.3, .15)                            # Bart hinten herum
    fass(n, ((4.88, .98), (4.98, 1.0), (5.02, .8), (5.6, .78), (5.75, .6), (5.8, .001)), bunt(GRUEN), 14, False); fass(n, ((5.0, .82), (5.0, .85), (5.2, .84), (5.2, .8)), GOLD, 14, False); n.blatt((.75, .1, 5.1), (.3, -.1, 1), 1.0, .3, ROT)
    stange(n, (1.12, .5, .55), (1.12, .5, 3.3), .07, HOLZ); q = [(1.12, .5, 3.35), (1.12, 1.15, 3.5), (1.12, 1.2, 2.75), (1.12, .5, 2.95)]
    for d in (-.05, .05): n.viereck(*[(p[0] + d, p[1], p[2]) for p in q], hell(EISEN, 1.8))
n = neu(30); nk(n); fertig(n, "NkLeib")
n = neu(31); brett(n, (0, .22, -.12), X, Y, (.92, .5, .3), HAUT)
for i in range(6): brett(n, (-.38 + i * .152, .42, .06), X, Z, (.13, .14, .08), WEISS)
for i in range(7): n.klump((-.42 + i * .14, .4 - abs(i - 3) * .04, -.45 - .12 * (3 - abs(i - 3)) / 3), .24, bunt(RINDE), 1.6, .15)
fertig(n, "NkKiefer")
n = neu(32); stange(n, (0, 0, 0), (0, 0, 1.5), .07, HOLZ); n.kugel((0, 0, 1.55), .17, 8, 6, ROT); fertig(n, "NkHebel")
n = neu(33); n.kugel((0, 0, 0), .42, 10, 7, bunt(HELL, HOLZ), 0, 1, 1.15); fass(n, ((-.02, .44), (.02, .46), (.06, .44)), RINDE, 10, False); n.kugel((0, 0, .5), .08, 5, 3, RINDE); fertig(n, "Riesennuss")
n = neu(34); n.kugel((0, 0, 0), .42, 10, 7, bunt(HELL, HOLZ), 0, .5); scheibe(n, .0, .36, 10, HELL2); fertig(n, "NussHaelfte")
n = neu(35); fass(n, ((0, .6), (.6, .75), (.68, .75), (.68, .66), (.5, .6)), bunt(HELL, HOLZ), 12)
for i in range(6): p = P(i * 60, .34 if i else 0, .72 + (.25 if i == 0 else 0)); n.kugel(p, .3, 8, 5, bunt(HELL, HOLZ), 0, 1, 1.1)
fertig(n, "NussKorb")
n = neu(36); n.kugel((0, 0, .26), .27, 8, 5, lin('9d9a94')); n.kugel((0, .27, .34), .19, 8, 5, lin('b3afa7')); n.rohr([(0, -.22, .15), (.15, -.5, .06), (0, -.75, .1)], [.04, .03, .015], 5, HAUT)
for s in (-1, 1): n.kugel((s * .15, .2, .55), .12, 7, 4, HAUT); auge(n, (s * .08, .43, .4), .035)
n.kugel((0, .47, .32), .035, 5, 3, ROT); fertig(n, "UeMaus")
n = neu(37); n.kugel((0, 0, .3), .28, 9, 6, GOLD); n.kugel((0, .1, .66), .2, 8, 5, hell(GOLD, 1.12)); n.rohr([(0, .27, .66), (0, .42, .63)], [.07, .01], 5, lin('e07a2a'))
for s in (-1, 1): auge(n, (s * .1, .24, .73), .035); n.blatt((s * .24, 0, .36), (s, -.4, .1), .3, .18, hell(GOLD, .85)); stange(n, (s * .1, .05, .06), (s * .1, .05, 0), .03, lin('e07a2a'), 4)
fertig(n, "UeKueken")
n = neu(38); stange(n, (0, 0, 0), (0, 0, .75), .04, GRUEN)
for i in range(8): n.blatt((0, 0, .78), P(i * 45, 1, .35), .42, .24, [ROT, lin('e88a9c')][i % 2])
n.kugel((0, 0, .82), .11, 7, 4, GOLD)
for s in (-1, 1): n.blatt((0, 0, .2), (s, .2, .6), .4, .18, GRUEN)
fertig(n, "UeBlume")
n = neu(39); n.kugel((0, 0, .22), .28, 9, 5, GRUEN, 0, 1, .75); 
for s in (-1, 1): auge(n, (s * .14, .16, .42), .08); n.rohr([(s * .24, -.1, .16), (s * .36, .12, .05), (s * .3, .28, .03)], [.09, .06, .05], 6, hell(GRUEN, .85))
fertig(n, "UeFrosch")
n = neu(40); n.rohr([(0, -.4, .06), (0, .1, .1), (0, .4, .12), (0, .5, .3)], [.05, .12, .11, .08], 7, HAUT); n.kugel((0, -.02, .36), .28, 9, 6, bunt(LILA, a=.85, b=1.15))
for s in (-1, 1): stange(n, (s * .05, .5, .34), (s * .1, .56, .52), .02, HAUT, 4); n.kugel((s * .1, .56, .54), .035, 5, 3, DUNKEL)
fertig(n, "UeSchnecke")
n = neu(41); n.kugel((0, 0, .35), .32, 10, 7, glut(GOLD), 0, 1, 1.15); fertig(n, "UeGoldnuss")

# ================================ Fesselballon: Korb-Ursprung = Korbboden, Hülle gehört dazu
n = neu(50)
def ball(z): t = z / 6.4; return max(.02, 3.0 * math.sin(math.pi * min(1, .1 + .9 * t) ** 1.25) ** .72) if t < 1 else .02
S = 16; zs = [0, .5, 1.1, 1.9, 2.8, 3.7, 4.6, 5.4, 6.0, 6.35]
for a, b in zip(zs, zs[1:]):
    for i in range(S):
        u, v = i / S * 360, (i + 1) / S * 360; c = [ROT, CREME, BLAU, CREME][i % 4]; c = GOLD if 2.8 <= a < 3.7 and i % 2 == 0 else c
        ra, rb = [max(.05, 3.0 * math.sqrt(max(0, 1 - ((z - 3.6) / 3.6) ** 2)) if z > 3.6 else .75 + 2.25 * math.sin(z / 3.6 * math.pi / 2)) for z in (a, b)]
        n.viereck(P(v, ra, a + 3.4), P(u, ra, a + 3.4), P(u, rb, b + 3.4), P(v, rb, b + 3.4), hell(c, .9 + .03 * i % 3 * .04))
n.kugel((0, 0, 9.8), .7, 10, 4, ROT, .5, 1, .5)
for w in range(0, 360, 45): stange(n, P(w, .75, 3.45), P(w, 1.0, 1.1), .025, RINDE, 4)
fass(n, ((3.3, .72), (3.45, .8), (3.55, .75)), HOLZ, 16, False)
fertig(n, "BallonHuelle")
n = neu(51); fass(n, ((0, .95), (.02, 1.05), (.55, 1.12), (1.05, 1.15), (1.12, 1.2), (1.18, 1.15), (1.18, 1.02), (.1, .92)), lambda p: hell(HELL if int(p.z * 7) % 2 else HELL2, random.uniform(.9, 1.05)), 16, True)
for w in range(0, 360, 60): n.klump(P(w + 30, 1.25, .75), .2, bunt(HELL2), 1.3, .1)
for w in range(0, 360, 30): n.blatt(P(w, 1.18, 1.15), P(w, .4, -1), .3, .16, [ROT, GOLD][w // 30 % 2])
fertig(n, "BallonKorb")
n = neu(52); fass(n, ((0, 3.6), (.2, 3.55), (.2, 2.2), (.3, 2.15), (.3, .001)), bunt(HELL, HOLZ), 20, False)
for s in (-1, 1): brett(n, (s * 1.0, -2.3, .75), Y, Z, (.9, 1.2, .14), HOLZ)
n.rohr([(-.9, -2.3, .95), (.9, -2.3, .95)], [.38, .38], 12, bunt(HELL2, RINDE), True, True); n.rohr([(1.1, -2.3, .95), (1.45, -2.3, .95)], [.05, .05], 5, EISEN); stange(n, (1.45, -2.3, .95), (1.45, -1.9, 1.2), .06, EISEN)
for i in range(3): brett(n, (0, 2.0 + .5 * i, .24 - .08 * i), X, Y, (1.6, .5, .1), HELL)
for w in (60, 120, 240, 300): stange(n, P(w, 3.2, .02), P(w, 3.2, 1.2), .07, HOLZ); n.kugel(P(w, 3.2, 1.25), .13, 7, 4, [ROT, GOLD][w // 60 % 2])
fertig(n, "BallonPlatz")

# ================================ Spiegel-Haus: fünf Nischen im Abstand 1.9, Glas bei y = .55, Rückwand -1.2
n = neu(60); boden(n, 10.0, 4.2)
BREIT = 1.9
brett(n, (0, -1.35, 1.6), X, Z, (9.9, 3.0, .12), hell(NACHT, .8)); brett(n, (0, -.4, 3.15), X, Y, (9.9, 2.0, .12), hell(NACHT, .7))
for i in range(6): x = (i - 2.5) * BREIT; brett(n, (x, -.4, 1.6), Y, Z, (1.95, 3.0, .12), hell(NACHT, 1.1)); brett(n, (x, .58, 1.65), X, Z, (.3, 3.1, .16), HELL); n.kugel((x, .62, 3.35), .17, 8, 5, GOLD)
for i in range(5):
    x = (i - 2) * BREIT; c = [ROT, BLAU, GOLD, GRUEN, LILA][i]
    brett(n, (x, .6, .4), X, Z, (1.62, .5, .16), c); n.rohr([(x + math.cos(a / 8 * math.pi) * .82, .66, 2.55 + math.sin(a / 8 * math.pi) * .5) for a in range(9)], [.09] * 9, 6, GOLD)
    brett(n, (x, 1.45, .21), X, Y, (1.1, .9, .07), hell(c, 1.1)); n.kugel((x, .7, 3.12), .13, 8, 5, c)
for i in range(18):                                                              # Dach wie ein Jahrmarkts-Zelt
    x0, x1 = -5.1 + i * 10.2 / 18, -5.1 + (i + 1) * 10.2 / 18; c = ROT if i % 2 else CREME; h = lambda x: 4.55 - .06 * abs(x)
    a, b, d, e = (x0, 1.0, 3.3), (x1, 1.0, 3.3), (x1, -.4, h(x1)), (x0, -.4, h(x0)); n.viereck(a, b, d, e, c); n.viereck(e, d, (x1, -1.6, 3.3), (x0, -1.6, 3.3), hell(c, .85)); n.viereck(b, a, (x0, -1.6, 3.28), (x1, -1.6, 3.28), hell(c, .6))
    m = ((x0 + x1) / 2, 1.02, 2.98); n.tri(b, a, m, c)
for s in (-1, 1): q = [(s * 5.1, 1.0, 3.3), (s * 5.1, -.4, 4.25), (s * 5.1, -1.6, 3.3)]; n.tri(*(q if s < 0 else q[::-1]), CREME); fahne(n, (s * 4.9, -.4, 4.2), [ROT, 0, BLAU][s + 1])
fertig(n, "SpiegelHaus")

# ================================ Mini-Camp: Tischplatte auf .8, Radius 2.9 (75 m Camp), Pavillon drumherum
n = neu(70); fass(n, ((0, 3.7), (.05, 3.65), (.05, .001)), bunt(STEIN, a=.9, b=1.06), 18, False)
fass(n, ((.1, 1.2), (.3, .8), (.55, .8), (.65, 2.6), (.68, 3.05), (.86, 3.1), (.86, 2.95), (.8, 2.92)), bunt(HOLZ, RINDE), 24, False)
scheibe(n, .8, 2.93, 24, lin('7cab4a'))
W = lin('d9bd86')
def bahn_(a, b, br): d = (Vector(b) - Vector(a)).normalized(); s = Vector((-d.y, d.x, 0)) * br / 2; a, b = Vector((*a, .806)), Vector((*b, .806)); n.viereck(a - s, b - s, b + s, a + s, W)
for a, b in (((0, -2.9), (0, 2.9)), ((-2.9, 0), (2.9, 0))): bahn_(a, b, .23)
for s in (-1, 1): bahn_((-2.6, s * 1.15), (2.6, s * 1.15), .18)
for i in range(36): bahn_(tuple(P(i * 10, 2.83))[:2], tuple(P(i * 10 + 10, 2.83))[:2], .12)
scheibe(n, .81, .5, 16, W)
for w in range(30, 390, 60): stange(n, P(w, 3.5, .02), P(w, 3.35, 3.3), .09, HOLZ); n.kugel(P(w, 3.35, 3.35), .14, 7, 4, GOLD)
dach(n, 3.4, 4.9, 3.75, 18, GRUEN, CREME, .3); n.kugel((0, 0, 4.95), .2, 8, 5, GOLD)
fertig(n, "MiniTisch")
def haus(nr, w, d):
    n = neu(71 + nr); brett(n, (0, 0, .07), X, Y, (.3, .22, .14), w)
    for s in (-1, 1): n.viereck(*([(-.18, s * .15, .13), (.18, s * .15, .13), (.18, 0, .26), (-.18, 0, .26)][::-s]), hell(d, 1 if s > 0 else .85)); 
    for s in (-1, 1): q = [(s * .15, -.11, .14), (s * .15, .11, .14), (s * .15, 0, .24)]; n.tri(*(q if s > 0 else q[::-1]), w)
    brett(n, (.04, .112, .06), X, Z, (.07, .11, .01), DUNKEL); brett(n, (-.07, .112, .08), X, Z, (.05, .05, .01), glut(lin('ffcf66')))
    fertig(n, "MiniHaus%d" % nr)
for i, (w, d) in enumerate(((HELL, ROT), (CREME, BLAU), (HELL2, GRUEN), (HELL, LILA), (CREME, KUPFER))): haus(i, w, d)
n = neu(80); [stange(n, P(w, .1, 0), P(w + 180, .03, .1), .016, RINDE, 4) for w in range(0, 360, 72)]; n.klump((0, 0, .08), .05, glut(lin('ff9a3c')), 1.6, .2); fertig(n, "MiniFeuer")
n = neu(81); stange(n, (0, 0, 0), (0, 0, .12), .02, RINDE, 5); n.klump((0, 0, .2), .11, bunt(GRUEN), 1.0, .2); fertig(n, "MiniBaum")
n = neu(82); fass(n, ((0, .035), (.07, .045), (.1, .03)), WEISS, 7); n.kugel((0, 0, .125), .035, 6, 4, HAUT); fertig(n, "MiniLeut")

# ================================ Riesen-Spieluhr: Scheibe auf .8, dreht um Z; Deckel klappt um (0, -3.0, .9)
n = neu(90); fass(n, ((0, 3.6), (.2, 3.55), (.25, 3.2), (.7, 3.2), (.78, 3.35), (.9, 3.35), (.9, 3.12), (.7, 3.1), (.7, .001)), bunt(HOLZ, RINDE, a=.92, b=1.1), 24, False)
for i in range(24): w = i * 15; brett(n, P(w, 3.24, .47), P(w + 90, 1), Z, (.42, .3, .05), [ROT, BLAU, GOLD, GRUEN][i % 4])
brett(n, (0, 3.6, .14), X, Y, (1.7, .7, .28), HELL); brett(n, (0, 3.4, .42), X, Y, (1.5, .5, .28), HELL2)
fertig(n, "UhrKasten")
n = neu(91)
for i in range(24):
    a, b = i * 15, i * 15 + 15; c = hell(CREME if i % 2 else lin('e8a0a8'), random.uniform(.96, 1.04)); n.tri(P(b, 3.05, .1), P(a, 3.05, .1), (0, 0, .1), c); n.viereck(P(a, 3.05, 0), P(b, 3.05, 0), P(b, 3.05, .1), P(a, 3.05, .1), GOLD)
fass(n, ((.1, .6), (.3, .5), (.35, .3), (1.5, .2), (1.6, .42), (1.7, .42)), GOLD, 12)
for i in range(8): n.blatt((0, 0, 1.7), P(i * 45, 1, .9), .5, .22, [ROT, WEISS][i % 2])
n.kugel((0, 0, 1.95), .2, 8, 5, glut(lin('ffd27a'))); fertig(n, "UhrScheibe")
n = neu(92)                                                                     # Deckel: liegt zu über der Scheibe, Scharnier im Ursprung
n.loft([n.ring((0, 3.0, z), r, 24) for z, r in ((0, 3.25), (.25, 3.25), (.6, 2.7), (.8, 1.8), (.88, .001))], bunt(HOLZ, RINDE, a=.92, b=1.1), False)
n.loft([n.ring((0, 3.0, z), r, 24)[::-1] for z, r in ((0, 3.2), (.02, 3.0), (.2, 2.6), (.28, .001))], NACHT, False)
for i in range(14): p = P(i * 137, .5 + .16 * i); n.kugel((p.x, p.y + 3.0, .14 + .01 * i), .09 + .03 * (i % 3), 6, 4, glut(lin('ffe49a')))
for i in range(12): p = P(i * 30, 3.1); n.kugel((p.x, p.y + 3.0, .3), .12, 7, 4, GOLD)
fertig(n, "UhrDeckel")
n = neu(93); n.rohr([(0, 0, 0), (.5, 0, 0)], [.07, .07], 6, EISEN); stange(n, (.5, 0, 0), (.5, 0, .6), .07, EISEN); n.rohr([(.42, 0, .6), (.85, 0, .6)], [.09, .09], 8, ROT, True, True); fertig(n, "UhrKurbel")
for i, (k, h) in enumerate(((ROT, NACHT), (BLAU, RINDE), (GRUEN, DUNKEL), (GOLD, LILA), (LILA, GRUEN))):
    n = neu(94 + i)
    for s in (-1, 1): n.rohr([(s * .13, 0, .05), (s * .12, 0, .5)], [.09, .11], 7, h); brett(n, (s * .13, .06, .05), X, Y, (.18, .32, .1), DUNKEL); n.rohr([(s * .24, 0, .95), (s * .5, .12, 1.12), (s * .62, .1, 1.4)], [.08, .07, .06], 6, k); n.kugel((s * .62, .1, 1.46), .08, 6, 4, HAUT)
    fass(n, ((.45, .2), (.6, .28), (.95, .27), (1.05, .12)), lambda p, k=k: hell(k, 1 if int((p.z + 3) * 9) % 2 else .75), 10); n.kugel((0, 0, 1.27), .24, 9, 6, HAUT); fass(n, ((1.36, .3), (1.4, .3), (1.42, .22), (1.6, .2), (1.64, .001)), h if i != 0 else k, 10, False)
    for s in (-1, 1): auge(n, (s * .09, .21, 1.31), .035); n.kugel((s * .14, .18, 1.22), .04, 5, 3, lin('e88a7c'))
    n.klump((0, .17, 1.12), .15, bunt([RINDE, GOLD, WEISS, DUNKEL, KUPFER][i]), 1.0, .15); fertig(n, "UhrFigur%d" % i)

raus(os.path.join(D, "..", "models", "spaetbauten.glb"), list(out.values()))
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
def bild(name, teile, ziel, gr, ri):
    objs = []
    for t, xf in teile: k = out[t].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    render_icon(ziel, objs, gr, cam_dir=ri)
    for k in objs: bpy.data.objects.remove(k)
BILDER = {
    "kugel": ([("KugelTurm", EINS), ("KugelSchale", T((2.95, 2.5, .15))), ("KugelKorb", T((-1.0, 2.5, .18)))] + [("KlangStab", T((-2.3 + i * .62, 2.5, 1.28 - i * .085))) for i in range(8)], (.5, 1.6, .35)),
    "wolke": ([("WolkenKessel", EINS), ("Blasebalg", T((2.1, .9, .3))), ("Wolke0", T((0, -.4, 7.2)) @ Matrix.Scale(1.4, 4))], (.3, 1.6, .2)),
    "nuss": ([("NkLeib", EINS), ("NkKiefer", T((0, .55, 3.95)) @ R(-.5, 4, 'X')), ("NkHebel", T((-1.7, .6, .4)) @ R(-.4, 4, 'Y')), ("NussKorb", T((1.9, 1.6, .18)))], (.35, 1.6, .15)),
    "ballon": ([("BallonPlatz", EINS), ("BallonHuelle", T((0, 0, .3))), ("BallonKorb", T((0, 0, .3)))], (.4, 1.6, .15)),
    "spiegel": ([("SpiegelHaus", EINS)], (.25, 1.6, .3)),
    "mini": ([("MiniTisch", EINS)] + [("MiniHaus%d" % (i % 5), T(P(i * 27, .9 + .4 * (i % 4), .81))) for i in range(24)], (.4, 1.6, .35)),
    "uhr": ([("UhrKasten", EINS), ("UhrScheibe", T((0, 0, .72))), ("UhrDeckel", T((0, -3.0, .92)) @ R(math.radians(80), 4, 'X')), ("UhrKurbel", T((3.3, 0, .55)))] + [("UhrFigur%d" % i, T(P(i * 72, 2.0, .82))) for i in range(5)], (.3, 1.6, .45)),
}
if len(sys.argv) > 1:
    for k, (t, r) in BILDER.items():
        if len(sys.argv) < 3 or k in sys.argv[2:]: bild(k, t, os.path.join(sys.argv[1], k + ".png"), 560, r)
    if len(sys.argv) < 3: bild("ueber", [(k, T((i * .9, 0, 0))) for i, k in enumerate(["UeMaus", "UeKueken", "UeBlume", "UeFrosch", "UeSchnecke", "UeGoldnuss"])] + [("Wolke%d" % i, T((i * 3 - 9, -3, 2))) for i in range(9)], os.path.join(sys.argv[1], "ueber.png"), 900, (0, 1, .25))
else:
    for k, (t, r) in BILDER.items():
        p = os.path.join(D, "..", "icons", "sb_%s.png" % k); bild(k, t, p, 480, r)
        subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
