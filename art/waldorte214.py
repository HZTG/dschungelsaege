# Update 214 "Wald": die drei Orte (Baumstreit Zone 3, Trampolin-Netz Zone 5, großes Domino Zone 6), Riesenspecht, Tildas Stiefel,
# Überraschungen beim Hacken und beim letzten Schlag -> models/waldorte214.glb, icons/sz_fern<Zone>.png
# Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/waldorte214.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0))
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('e0473c'); GOLD = lin('ffc93c'); BLAU = lin('3f7fd0'); ROSA = lin('ff9ec4')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); HELL = lin('c99a62'); SEIL = lin('d9bf86'); GRAU = lin('9a978c'); GRAU2 = lin('6f6e69'); METALL = lin('b9c2c9')
GRUEN = lin('6fae3a'); GRUEN2 = lin('4f8a2e'); MOOS = lin('6d9440'); SCHNITT = lin('e2bd84'); BRAUN = lin('9c6240')
ST = bunt(GRAU, GRAU2, lin('87857c'))


def auge(n, m, r, vorn=Y, farbe=DUNKEL):
    n.kugel(m, r, 9, 5, WEISS); q = Vector(m) + vorn * r * .72; n.kugel(q, r * .55, 8, 5, farbe); n.kugel(q + vorn * r * .36 + Vector((r * .15, 0, r * .22)), r * .17, 5, 3, glut(WEISS))


def lofti(n, zr, k, col, dreh=0.0, m=(0, 0), wellig=0.0):
    n.loft([n.ring((m[0], m[1], z), lambda i, r=r: r * (1 + wellig * (i % 2)), k, dreh) for z, r in zr], col, True, True)


# ---------------------------------------------------------------- Letzter Schlag
n = neu(1); ZA = bunt(BRAUN, lin('7d4a2c'))
for i in range(7): z = .02 + .06 * i; r = (.07, .12, .14, .13, .11, .08, .04)[i]; n.loft([n.ring((0, 0, z + d), lambda j, f=f: r * f * (1 if j % 2 else .82), 8, i * .4) for d, f in ((0, .8), (.03, 1.1), (.06, .7))], ZA)
fertig(n, "FinZapfen")
n = neu(2); n.klump((0, 0, 0), .05, GOLD)
for i in range(5): p = P(i * 72, 1); n.blatt(p * .03, (p.x, p.y, .35), .2, .17, ROSA if i % 2 else lin('ffc0d8'), .2, .1, 2)
fertig(n, "FinBluete")
n = neu(3); GE = lin('e8fff2')                                          # freundlicher Waldgeist
n.loft([n.ring((0, 0, z), lambda i, r=r, z=z: r * (1 + (.18 if z < .15 else 0) * (i % 2)), 12) for z, r in ((0, .42), (.3, .36), (.8, .36), (1.15, .3), (1.35, .1))], lambda *_: glut(GE, random.uniform(.8, .95)), True)
for s in (-1, 1): n.kugel((s * .13, .31, .98), .06, 7, 5, DUNKEL); n.klump((s * .24, .27, .85), .045, ROSA, .6); n.rohr([(s * .33, .05, .8), (s * .55, .15, .95)], [.1, .06], 6, glut(GE, .9))
n.kugel((0, .33, .82), .06, 7, 4, lin('c04a5c')); n.blatt((0, 0, 1.33), (.4, 0, 1), .35, .18, GRUEN, .3, .2, 2); fertig(n, "FinGeist")
n = neu(4)
for m, r in (((0, 0, 0), .42), ((.42, 0, -.06), .3), ((-.42, 0, -.05), .32), ((.18, .1, .22), .3), ((-.2, -.05, .2), .28)): n.klump(m, r, bunt(WEISS, lin('e4eefa'), a=.95, b=1.03), .8)
for s in (-1, 1): n.kugel((s * .13, .38, .02), .04, 6, 4, DUNKEL); n.klump((s * .24, .33, -.08), .04, ROSA, .6)
n.rohr([P(w, .4, z) for w, z in ((-12, -.07), (0, -.11), (12, -.07))], [.012] * 3, 4, DUNKEL); fertig(n, "FinWolke")
def stern(n, r, tief, col):
    v = [Vector((math.sin(i * math.pi / 5) * (r if i % 2 == 0 else r * .45), 0, math.cos(i * math.pi / 5) * (r if i % 2 == 0 else r * .45))) for i in range(10)]
    for i in range(10): a, b = v[i], v[(i + 1) % 10]; n.tri(Y * tief, a, b, hell(col, 1.05 if i % 2 else .9) + (0.0,)); n.tri(-Y * tief, b, a, hell(col, .9) + (0.0,))
n = neu(5); stern(n, .3, .1, lin('ffe27a')); fertig(n, "FinStern")
n = neu(6); n.blatt((0, -.7, 0), (0, 1, .1), 1.5, .95, GRUEN, .3, .35, 5); n.rohr([(0, -.7, 0), (0, -1.0, .1)], [.03, .02], 5, GRUEN2); fertig(n, "FinBlatt")
n = neu(7); kristall(n, (0, 0, -.2), (0, 0, 1), .45, .1, lin('7fe0ff'), glut(lin('d8f8ff'))); fertig(n, "FinKristall")
n = neu(8)                                                              # Ring aus Asche, liegt flach
n.rohr([P(w, 1.0) for w in range(0, 361, 24)], [.14] * 16, 6, bunt(lin('b9b4c4'), lin('9c96aa'))); fertig(n, "FinRing")
n = neu(9)                                                              # Regenbogen, 5 m breit
for i, c in enumerate(('ff6a5c', 'ffb04a', 'ffe56a', '7fd36a', '5fb0f0', 'a07fe8')):
    r = 2.6 - .17 * i; q = [[Vector((math.cos(w) * rr, 0, math.sin(w) * rr)) for w in [math.pi * k / 18 for k in range(19)]] for rr in (r, r - .17)]
    for k in range(18):
        for a, b, c2, d in ((q[0][k], q[0][k + 1], q[1][k + 1], q[1][k]), (q[1][k], q[1][k + 1], q[0][k + 1], q[0][k])): n.viereck(a, b, c2, d, glut(lin(c), .95))
fertig(n, "FinBogen")

# ---------------------------------------------------------------- Überraschungen beim Hacken
n = neu(20); EI = bunt(lin('c9622e'), lin('b5521f'))                     # Eichhörnchen
n.kugel((0, 0, .2), .16, 9, 6, EI, 0, 1, 1.15); n.kugel((0, .13, .19), .1, 7, 5, CREME); n.kugel((0, .1, .44), .13, 9, 6, EI); n.kugel((0, .2, .4), .06, 6, 4, CREME); n.klump((0, .26, .42), .02, DUNKEL)
for s in (-1, 1): n.blatt((s * .07, .06, .53), (s * .2, 0, 1), .14, .08, lin('b5521f'), .2, .1, 1); n.kugel((s * .06, .2, .47), .025, 6, 4, DUNKEL); n.rohr([(s * .12, .06, .28), (s * .06, .2, .27)], [.04, .03], 5, EI); n.klump((s * .1, .12, .03), .07, lin('b5521f'), .6)
n.rohr([(0, -.1, .1), (0, -.3, .2), (0, -.36, .48), (0, -.24, .7), (0, -.12, .68)], [.07, .13, .16, .13, .04], 8, EI); n.klump((0, .24, .28), .055, BRAUN); fertig(n, "HwEich")
n = neu(21); bogen = [Vector((x, 0, z)) for x, z in ((-.24, 0), (-.24, .42), (-.14, .56), (.14, .56), (.24, .42), (.24, 0))]       # kleine Tür im Stamm
n.loft([[p + Y * y for p in bogen] for y in (0, .03)], DUNKEL, True); n.rohr([p + Y * .04 for p in bogen], [.045] * 6, 5, HELL); brett(n, (0, .1, -.03), X, Y, (.62, .2, .05), HELL); fertig(n, "HwTuer")
n = neu(22); b2 = [Vector((x, 0, z)) for x, z in ((0, .01), (0, .41), (.1, .54), (.36, .54), (.46, .41), (.46, .01))]             # Türblatt, Angel links
n.loft([[p + Y * y for p in b2] for y in (.03, .07)], ROT, True, True); n.klump((.38, .09, .26), .03, GOLD); scheibe(n, 0, .001, 3, ROT); n.loft([n.ring((.23, .072, .36), r, 8, 0, Y) for r in (.09, .001)], lin('a9e0f5')); fertig(n, "HwTuerBlatt")
n = neu(23); MA = bunt(lin('a89a92'), lin('988a82'))                     # Maus mit Schlafmütze
n.kugel((0, 0, .16), .13, 9, 6, MA, 0, 1, 1.15); n.kugel((0, .06, .36), .11, 9, 6, MA); n.loft([n.ring((0, y, .34), r, 7, 0, Y) for y, r in ((.12, .07), (.21, .015))], MA); n.klump((0, .215, .345), .02, ROSA)
for s in (-1, 1): n.loft([n.ring((s * .1, .05, .45), r, 8, 0, Y) for r in (.07, .001)], ROSA); n.loft([n.ring((s * .1, .045, .45), r, 8, 0, -Y) for r in (.07, .001)], MA); n.kugel((s * .045, .15, .4), .018, 5, 3, DUNKEL)
n.loft([n.ring((x, 0, z), r, 9, 0, (x * 2, 0, 1)) for x, z, r in ((0, .43, .1), (.03, .52, .07), (.12, .6, .03))], BLAU); n.klump((.15, 0, .6), .035, WEISS); n.rohr([(0, -.12, .06), (0, -.28, .05), (.08, -.4, .12)], [.018, .014, .008], 5, ROSA); fertig(n, "HwMaus")
n = neu(24)                                                             # Unterhose mit Herzchen
q = [Vector((x, 0, z)) for x, z in ((-.42, .25), (.42, .25), (.46, -.12), (.12, -.2), (0, -.02), (-.12, -.2), (-.46, -.12))]
n.loft([[p * .96 + Y * y for p in q] if abs(y) > .06 else [p + Y * y for p in q] for y in (-.09, -.05, .05, .09)], WEISS, True, True); brett(n, (0, 0, .25), X, Y, (.88, .22, .07), ROT)
for x, z in ((-.24, .05), (.02, .1), (.27, .03), (-.05, -.02 + .16)):
    for s in (-1, 1): n.klump((x + s * .025, .1, z + .02), .035, ROT, 1, 0)
    n.klump((x, .1, z - .015), .035, ROT, 1, 0)
fertig(n, "HwHose")
n = neu(25)                                                             # kleiner Specht, sitzt am Stamm
n.kugel((0, 0, .2), .13, 9, 6, lambda p: DUNKEL if p.y < 0 else CREME, 0, 1, 1.4); n.kugel((0, .04, .46), .1, 9, 6, lambda p: ROT if p.z > .48 else WEISS); n.loft([n.ring((0, y, .45), r, 5, 0, Y) for y, r in ((.12, .035), (.32, .004))], GRAU2)
for s in (-1, 1): n.kugel((s * .06, .1, .48), .02, 5, 3, DUNKEL); n.blatt((s * .11, -.03, .32), (s * .2, -.3, -1), .32, .13, DUNKEL, .1, .1, 2)
n.blatt((0, -.08, .08), (0, -.25, -1), .28, .1, DUNKEL, .1, .1, 1); n.blatt((0, -.02, .54), (0, -.7, .6), .16, .08, ROT, .1, .1, 1); fertig(n, "HwSpecht")
n = neu(26); n.kugel((0, 0, .07), .07, 8, 5, lin('c98a3e'), 0, 1, 1.25); n.kugel((0, 0, .14), .08, 8, 4, HOLZ2, .45, 1); stange(n, (0, 0, .2), (.01, 0, .26), .012, HOLZ2, 4); fertig(n, "HwNuss")
n = neu(27); brett(n, (0, 0, 0), X, HOCH, (.5, .34, .03), CREME); n.tri((-.25, .02, .17), (.25, .02, .17), (0, .03, -.02), hell(CREME, .85)); n.klump((0, .035, -.01), .045, ROT, 1, 0)
for s in (-1, 1): n.blatt((s * .24, 0, .05), (s, 0, .5), .38, .22, WEISS, .1, .1, 2)
fertig(n, "HwBrief")
n = neu(28)                                                             # verschlafenes Gesicht in der Rinde (zu)
for s in (-1, 1): n.rohr([Vector((s * .2 + math.cos(w) * .11, .03, .2 - math.sin(w) * .06)) for w in (0, .8, 1.6, 2.4, math.pi)], [.02] * 5, 4, DUNKEL)
n.klump((0, .06, .08), .07, HOLZ, 1.1); fertig(n, "HwSchlaf")
n = neu(29); n.loft([n.ring((0, y, -.14), lambda i, r=r: r, 10, 0, Y) for y, r in ((.0, .15), (.05, .16), (.04, .11), (.02, .001))], lambda p: DUNKEL if p.y < .045 else HOLZ2); fertig(n, "HwMund")

# ---------------------------------------------------------------- Tilda Tausendfuß und ihre Stiefel
FB = [(ROT, GOLD), (BLAU, WEISS), (GRUEN, lin('fff06a')), (lin('9a5fd0'), ROSA), (lin('f08a2c'), lin('5fd0c0'))]
for k, (a, b) in enumerate(FB):
    n = neu(40 + k)                                                    # Stiefel, 0,5 m hoch, Spitze nach vorn
    n.loft([n.ring((0, y, z), lambda i, r=r, l=l: r * (1 + (l if 1 < i < 5 else 0)), 10) for z, r, y, l in ((.04, .13, .05, .75), (.12, .135, .04, .7), (.2, .125, .0, .2), (.32, .12, -.02, 0), (.46, .135, -.02, 0))], a)
    n.loft([n.ring((0, y, z), lambda i, r=r, l=l: r * (1 + (l if 1 < i < 5 else 0)), 10) for z, r, y, l in ((0, .15, .05, .75), (.05, .15, .05, .75))], HOLZ2, True, True)
    lofti(n, ((.44, .15), (.52, .15)), 10, b, m=(0, -.02)); scheibe(n, .521, .115, 10, DUNKEL, (0, -.02))
    for i in range(6): p = P(i * 60 + 20, .125, .32); n.klump((p.x, p.y - .02, p.z + .04 * (i % 2)), .035, b, 1, 0)
    fertig(n, "TStiefel%d" % k)
n = neu(46); brett(n, (0, 0, 0), X, HOCH, (.3, .38, .012), CREME)
for z in (.11, .05, -.01, -.07): brett(n, (-.01 if z else 0, .008, z), X, HOCH, (.2, .02, .004), lin('7a6a5a'))
n.klump((.1, .012, -.14), .03, ROT, .5); fertig(n, "TZettel")
TI, TI2 = lin('7bc96a'), lin('56a84c')
n = neu(47)                                                             # Glied mit zwei Beinen (Fuß bei z=0, Stiefel kommen extra)
n.kugel((0, 0, .72), .34, 11, 7, lambda p: hell(TI if p.z > .6 else lin('d8f0a8'), random.uniform(.93, 1.06)), 0, 1, .95)
n.loft([n.ring((0, y, .72), .345, 11, 0, Y) for y in (-.05, .05)], TI2)
for s in (-1, 1): n.rohr([(s * .24, 0, .55), (s * .4, 0, .5), (s * .38, 0, .3)], [.055, .05, .05], 6, TI2)
fertig(n, "TildaGlied")
n = neu(48)                                                             # Kopf mit Hut, Drehpunkt im Hals
n.kugel((0, .15, .25), .42, 13, 8, bunt(TI, hell(TI, .95)), 0, 1, .95)
for s in (-1, 1):
    auge(n, (s * .17, .47, .34), .12); n.klump((s * .28, .46, .15), .06, ROSA, .6)
    for i in range(3): n.rohr([(s * (.2 + .05 * i), .5, .44), (s * (.24 + .08 * i), .56, .53 - .03 * i)], [.012, .006], 3, DUNKEL)
    n.rohr([(s * .12, .1, .6), (s * .3, .15, .95), (s * .42, .25, 1.0)], [.03, .022, .02], 5, TI2); n.klump((s * .44, .26, 1.0), .06, GOLD)
n.rohr([P(w, .43, z) + Vector((0, .15, 0)) for w, z in ((-30, .16), (-14, .08), (0, .055), (14, .08), (30, .16))], [.018] * 5, 4, DUNKEL)
lofti(n, ((.56, .4), (.6, .38)), 14, lin('f2d27a')); lofti(n, ((.6, .24), (.82, .2)), 12, lin('f2d27a')); lofti(n, ((.6, .25), (.67, .245)), 12, ROT); n.klump((.2, .18, .68), .08, ROSA)
fertig(n, "TildaKopf")
n = neu(49); WU = bunt(lin('f29a8c'), lin('e88a7e'))                     # Egon der Regenwurm, schaut aus einem Stiefel (Drehpunkt unten)
n.loft([n.ring((.03 * math.sin(z * 9), .02 + z * .1, z), r, 10) for z, r in ((0, .1), (.12, .105), (.15, .09), (.27, .105), (.3, .09), (.42, .11), (.52, .1), (.58, .04))], WU, True, True)
for s in (-1, 1): auge(n, (s * .055, .13, .45), .05); n.klump((s * .09, .11, .37), .025, ROSA, .6)
n.rohr([(-.04, .165, .35), (0, .175, .33), (.04, .165, .35)], [.01] * 3, 4, DUNKEL)
lofti(n, ((.56, .17), (.58, .16)), 11, DUNKEL, m=(0, .06)); lofti(n, ((.58, .11), (.76, .12)), 11, DUNKEL, m=(0, .06)); lofti(n, ((.58, .115), (.62, .115)), 11, ROT, m=(0, .06)); fertig(n, "EgonKopf")

# ---------------------------------------------------------------- Zone 3: zwei Bäume streiten sich
for k, (c1, c2) in enumerate(((lin('8a5f3e'), lin('764e32')), (lin('a08a72'), lin('8a745e')))):
    n = neu(60 + k); RI = bunt(c1, c2)
    n.loft([n.ring((.12 * math.sin(z * .8 + k * 2), 0, z), lambda i, r=r: r * (1 + .12 * (i % 2)), 14, z * .06) for z, r in ((0, 1.35), (.35, 1.0), (1.2, .82), (2.6, .78), (3.8, .82), (4.8, .95), (5.3, .6))], RI, True)
    for i in range(7): p = P(i * 51 + 20, .95); n.rohr([p + HOCH * .45, p * 1.5 + HOCH * .1, p * 2.0], [.26, .18, .04], 6, RI)
    n.klump((0, .95, 2.75), .3, hell(c1, 1.1), 1.25)                  # Nase
    fertig(n, "StrStamm%d" % k)
    n = neu(62 + k); LB = bunt(*((lin('4f9440'), lin('62a84c'), lin('3f8236')) if k == 0 else (lin('d98a34'), lin('e8a844'), lin('c26a2c'))))
    for m, r in (((0, 0, .5), 1.7), ((1.4, .3, .2), 1.15), ((-1.4, .2, .3), 1.2), ((.5, -.9, .4), 1.2), ((-.4, .7, 1.4), 1.1), ((.7, .3, 1.7), .9)): n.klump(m, r, LB, .78, .16, 2)
    for i in range(20): w = i * 137.5; p = P(w, 1.9, .3 + .07 * i); n.blatt(p, (p.x, p.y, 1.0 - .1 * i), .7, .4, LB(0), .3, .4, 2)
    fertig(n, "StrKrone%d" % k)
    n = neu(64 + k)                                                    # Ast-Arm mit Finger, Drehpunkt an der Schulter, zeigt nach +X
    n.rohr([(0, 0, 0), (.8, .1, -.12), (1.6, .25, .1), (2.1, .3, .12)], [.24, .19, .15, .13], 8, RI)
    for d, l in (((1, .3, .1), .62), ((.6, .3, .9), .3), ((.7, .7, .3), .28), ((.6, -.4, .6), .3)): d = Vector(d).normalized(); a = Vector((2.05, .3, .12)); n.rohr([a, a + d * l * .6, a + d * l], [.08, .06, .03], 5, RI)
    n.blatt((1.2, .2, .1), (.3, .2, 1), .5, .3, LB(0), .3, .3, 2); fertig(n, "StrArm%d" % k)
n = neu(66); n.kugel((0, 0, 0), .27, 12, 7, WEISS); fertig(n, "StrAuge")
n = neu(67); n.kugel((0, .2, 0), .13, 9, 6, DUNKEL); n.kugel((.04, .31, .06), .04, 5, 3, glut(WEISS)); fertig(n, "StrPupille")
n = neu(68); n.rohr([(-.32, .05, -.05), (0, .12, .06), (.32, .05, 0)], [.07, .1, .07], 6, bunt(MOOS, GRUEN2)); fertig(n, "StrBraue")
n = neu(69); n.loft([n.ring((0, y, 0), lambda i, r=r: r * (1.25 if i in (0, 5) else 1), 10, 0, Y) for y, r in ((0, .34), (.1, .36), (.08, .27), (.02, .001))], lambda p: HOLZ2 if p.y > .07 else DUNKEL); n.kugel((0, .05, -.16), .15, 8, 4, lin('e05a6a'), 0, 1, .5); fertig(n, "StrMund")
n = neu(70); n.rohr([(-.4, 0, .06), (-.2, .06, -.04), (0, .08, -.06), (.2, .06, -.04), (.4, 0, .06)], [.03, .06, .07, .06, .03], 6, DUNKEL); fertig(n, "StrMundZu")
n = neu(71)                                                             # Schleife für Berta
for s in (-1, 1): n.loft([[Vector((s * x, y, z * f)) for y, z in ((-.08, -1), (.08, -1), (.1, 1), (-.06, 1))] for x, f in ((.05, .1), (.5, .32), (.6, .3))], ROT, True, True)
n.klump((0, .02, 0), .15, hell(ROT, .85)); fertig(n, "StrSchleife")
n = neu(72)
for s in (-1, 1): n.rohr([(0, .05, 0), (s * .3, .12, -.05), (s * .6, .05, .02), (s * .75, 0, .22)], [.1, .13, .09, .03], 6, lin('efe6d8'))
fertig(n, "StrBart")
n = neu(73)                                                             # Richterbank zwischen den beiden: Stumpf mit Hammer
lofti(n, ((0, .55), (.12, .46), (.72, .42), (.8, .46)), 12, lambda p: SCHNITT if p.z > .75 else hell(HOLZ, random.uniform(.85, 1.12)), wellig=.05)
scheibe(n, .803, .38, 12, SCHNITT); fertig(n, "StrBank")
n = neu(74); n.rohr([(0, 0, 0), (0, .55, .02)], [.035, .035], 6, HELL); n.loft([n.ring((x, .6, .02), .13, 9, 0, X) for x in (-.19, .19)], HOLZ2, True, True)
for x in (-.13, .13): n.loft([n.ring((x + d, .6, .02), .137, 9, 0, X) for d in (-.02, .02)], GOLD)
fertig(n, "StrHammer")
n = neu(75); n.klump((0, 0, 0), .14, bunt(ROT, lin('c93a30')), 1); n.klump((.03, .03, .12), .03, GRUEN2); fertig(n, "StrApfel")

# ---------------------------------------------------------------- Zone 5: das Trampolin-Netz
n = neu(80); RI = bunt(lin('7a5a40'), lin('6a4c34'))                      # krummer Stamm, der das Netz hält (steht bei x = 3,7)
n.loft([n.ring((x, 0, z), lambda i, r=r: r * (1 + .1 * (i % 2)), 11, z * .1) for x, z, r in ((.3, 0, .72), (.15, .4, .5), (0, 1.3, .42), (.1, 3.0, .36), (.5, 4.8, .3), (.35, 6.2, .22), (-.2, 7.2, .1))], RI, True)
for i in range(6): p = P(i * 60, .5); n.rohr([(p.x + .3, p.y, .3), (p.x * 1.8 + .3, p.y * 1.8, .05), (p.x * 2.4 + .3, p.y * 2.4, 0)], [.17, .11, .03], 5, RI)
for i in range(16): w = i * 137.5; p = P(w, .3 + .06 * i, 6.7 + .06 * (i % 5)); n.blatt((p.x - .1, p.y, p.z), (p.x, p.y, .4), 1.5, .6, random.choice((GRUEN, GRUEN2)), .3, .5, 3)
fertig(n, "NetzStamm")
n = neu(81); SI = lin('eef4ff')                                         # Netz, 3 m Radius, Speichen und Ringe
RAD = 12; pkt = lambda k, r: Vector((math.cos(k * TAU / RAD) * r, math.sin(k * TAU / RAD) * r * .82, -.32 * (1 - (r / 3.1) ** 2)))
for k in range(RAD): n.rohr([pkt(k, r) for r in (0, 1.0, 2.0, 3.1)], [.035, .03, .03, .04], 4, SI)
for r in (.45, .85, 1.25, 1.65, 2.05, 2.45, 2.85): n.rohr([pkt(k, r * (1 if k % 1 == 0 else .95)) for k in range(RAD + 1)], [.022] * (RAD + 1), 3, SI)
for k in range(RAD): a, b = pkt(k, 3.1), pkt(k + 1, 3.1); n.rohr([a, (a + b) / 2 * .97, b], [.035] * 3, 4, SI)
for i in range(26): k = random.randrange(RAD); r = random.choice((.45, .85, 1.25, 1.65, 2.05, 2.45, 2.85)); q = pkt(k, r); n.kugel(q + HOCH * .03, .05, 5, 3, glut(lin('c8f0ff')))
fertig(n, "NetzNetz")
n = neu(82)                                                             # Haltefäden zu einem Stamm (rechte Seite, gespiegelt für links)
for y, z in ((1.9, .9), (.7, 1.4), (-.7, 1.4), (-1.9, .9)): a = Vector((2.35 if abs(y) > 1 else 3.0, y * .85, 0)); n.rohr([a, (a + Vector((3.72, y * .1, z))) / 2 - HOCH * .05, Vector((3.72, y * .1, z))], [.035] * 3, 4, SI)
fertig(n, "NetzFaden")
SP = bunt(lin('5a3f8f'), lin('4c3380'))
n = neu(83); n.kugel((0, -.55, .1), .55, 13, 8, lambda p: hell(lin('ffd76a') if (int(p.z * 9 + 20) % 3 == 0) else lin('5a3f8f'), random.uniform(.94, 1.06)), 0, 1, .92); n.kugel((0, .12, 0), .28, 10, 6, SP); fertig(n, "SelmaLeib")
n = neu(84); n.kugel((0, .16, .05), .36, 12, 8, SP)                       # Kopf mit runder Brille
for s in (-1, 1):
    auge(n, (s * .16, .44, .13), .12); n.rohr([Vector((s * .16 + math.cos(w * TAU / 10) * .155, .53, .13 + math.sin(w * TAU / 10) * .155)) for w in range(11)], [.018] * 11, 4, GOLD); n.klump((s * .26, .4, -.06), .05, ROSA, .6)
n.rohr([(-.02, .55, .15), (.02, .55, .15)], [.02, .02], 4, GOLD); n.rohr([P(w, .52, z) for w, z in ((-24, -.03), (-10, -.09), (10, -.09), (24, -.03))], [.016] * 4, 4, DUNKEL)
for i in range(5): n.blatt((0, .05, .38), ((i - 2) * .3, -.2, 1), .22, .08, lin('7a5cb8'), .1, .1, 1)
fertig(n, "SelmaKopf")
n = neu(85); n.rohr([(0, 0, 0), (.45, 0, .5), (.95, 0, .25), (1.15, 0, -.35)], [.075, .06, .05, .035], 6, SP); n.klump((1.15, 0, -.36), .07, ROSA); fertig(n, "SelmaBein")
n = neu(86); brett(n, (0, 0, 0), X, HOCH, (1.5, .95, .08), HOLZ); brett(n, (0, .05, 0), X, HOCH, (1.34, .8, .02), lin('2f4a3a'));
for s in (-1, 1): stange(n, (s * .6, 0, .45), (s * .6, 0, 1.3), .02, SI, 4)
fertig(n, "NetzTafel")
n = neu(87); PI2 = lin('f2725c')                                          # Pilz als erste Stufe zum Hochhüpfen
lofti(n, ((0, .3), (.25, .2), (.42, .22)), 10, CREME); n.loft([n.ring((0, 0, z), r, 14) for z, r in ((.42, .2), (.36, .72), (.46, .78), (.6, .62), (.68, .2))], lambda p: CREME if p.z < .4 else PI2, True)
for i in range(6): p = P(i * 60, .5, .6); n.klump(p, .08, WEISS, .5)
fertig(n, "NetzPilz")

# ---------------------------------------------------------------- Zone 6: das große Domino
for k in range(3):
    n = neu(90 + k); TO = bunt(lin('b8a68c'), lin('a5927a'), lin('c4b59c')); h = (5.4, 5.0, 5.7)[k]
    n.loft([n.ring((.05 * math.sin(z + k), .04 * math.cos(z * 1.3), z), lambda i, r=r: r * (1 + .1 * (i % 2)), 10, .1 * z) for z, r in ((0, .58), (.25, .47), (h * .5, .4), (h * .85, .36), (h, .3))], TO, True, True)
    for i in range(5): p = P(i * 72 + k * 20, .3); n.blatt((p.x * .7, p.y * .7, h - .08), (p.x * .25, p.y * .25, 1), random.uniform(.3, .6), .22, TO(0), 0, 0, 1)   # Splitter an der Bruchstelle
    for w, z, l in ((60, 2.2, .7), (-110, 3.4, .55), (170, 1.4, .4)): p = P(w + k * 40, .38, z); d = P(w + k * 40, 1); n.rohr([p, p + d * l * .6 + HOCH * .2, p + d * l + HOCH * .45], [.09, .06, .03], 5, TO)
    n.loft([n.ring((0, .4, 2.6), r, 8, 0, Y) for r in (.13, .001)], DUNKEL); fertig(n, "DomStamm%d" % k)
n = neu(93)                                                             # Gestell und Gong am Ende
for s in (-1, 1): stange(n, (s * 1.9, 0, 0), (s * 1.75, 0, 4.4), .17, lin('b0423a'), 9); lofti(n, ((0, .42), (.25, .34)), 9, ST, m=(s * 1.9, 0))
brett(n, (0, 0, 4.45), X, HOCH, (4.9, .3, .34), lin('b0423a')); brett(n, (0, 0, 4.72), X, HOCH, (5.3, .14, .46), lin('8f2f2a'))
for s in (-1, 1): n.klump((s * 2.6, 0, 4.85), .17, GOLD); stange(n, (s * .7, 0, 4.35), (s * .55, 0, 3.6), .03, SEIL, 5)
fertig(n, "DomRahmen")
n = neu(94); n.loft([n.ring((0, y, 0), r, 20, 0, Y) for y, r in ((-.06, 1.3), (.04, 1.36), (.1, 1.3), (.08, 1.05), (.12, 1.0), (.12, .45), (.24, .38), (.26, .001))], lambda p: hell(lin('e8b23f') if (Vector((p.x, 0, p.z)).length > 1.1 or Vector((p.x, 0, p.z)).length < .42) else lin('d09a30'), random.uniform(.95, 1.06)), True)
fertig(n, "DomGong")                                                     # Drehpunkt in der Mitte
n = neu(95); stange(n, (0, 0, 0), (0, 0, 1.5), .08, HOLZ, 7); brett(n, (0, .08, 1.35), X, HOCH, (1.7, .8, .09), HELL); fertig(n, "DomSchild")
n = neu(96); lofti(n, ((0, .5), (.1, .44)), 9, bunt(lin('6b4a2e'), MOOS)); fertig(n, "DomLoch")

# ---------------------------------------------------------------- Riesenspecht (Rumpf 1 m, wird im Spiel vergrößert)
SW = bunt(lin('26222e'), lin('302b3a')); RO = bunt(ROT, lin('c93a30'))
n = neu(100); n.loft([n.ring((0, y, z), r, 11, 0, Y) for y, z, r in ((-.75, -.02, .1), (-.5, 0, .24), (0, 0, .33), (.4, .06, .28), (.62, .14, .18))], lambda p: hell(CREME, random.uniform(.94, 1.02)) if p.z < -.03 else SW(0), True, True)
for s in (-1, 1): n.rohr([(s * .13, -.1, -.28), (s * .14, -.05, -.45), (s * .14, .08, -.5)], [.045, .035, .02], 5, lin('f0b04a'))
fertig(n, "SpLeib")
n = neu(101); n.kugel((0, .12, .1), .25, 11, 7, lambda p: RO(0) if p.z > .16 else (WEISS if abs(p.x) > .1 else SW(0)))    # Kopf, Drehpunkt im Hals
n.loft([n.ring((0, y, .08), r, 7, 0, Y) for y, r in ((.3, .1), (.6, .06), (.98, .012))], bunt(lin('e8d9b0'), lin('d4c394')), True)
for s in (-1, 1): auge(n, (s * .17, .26, .16), .075, Vector((s * .5, .86, 0)))
for i in range(5): n.blatt((0, .05 - .06 * i, .3), (0, -.6 - .15 * i, 1 - .15 * i), .34, .14, RO(0), .1, .1, 2)
fertig(n, "SpKopf")
n = neu(102)                                                            # rechter Flügel, Drehpunkt am Leib
for i in range(7): t = i / 6; n.blatt((.25 * i, .22 - .06 * i, 0), (.35 + t * .9, -1 + t * .8, 0), .95 - .1 * abs(i - 3), .3, SW(0) if i % 2 else hell(lin('302b3a'), 1), .08, .1, 3); n.klump((.28 * i + .1, .02 - .05 * i, .015), .06, WEISS, .4, 0)
n.loft([[Vector((x, y + .2 - x * .16, z)) for y, z in ((.12 * f, 0), (0, .07 * f), (-.3 * f, 0), (0, -.05 * f))] for x, f in ((0, 1), (.8, .9), (1.7, .3))], SW, True, True); fertig(n, "SpFluegel")
n = neu(103)
for i in range(5): n.blatt((0, 0, 0), ((i - 2) * .22, -1, -.05), .8 - .08 * abs(i - 2), .2, SW(0), .05, .05, 2)
fertig(n, "SpSchwanz")

if __name__ == "__main__":
    print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
    BILD = {
        1: [("TildaKopf", T((-.1, .3, .72)))] + [e for i in range(5) for xf in [T((.62 * i * math.sin(.25 * i), -.62 * i * math.cos(.12 * i), 0)) @ R(.22 * i, 4, 'Z')] for e in [("TildaGlied", xf), ("TStiefel%d" % (2 * i % 5), xf @ T((-.38, 0, 0))), ("TStiefel%d" % ((2 * i + 1) % 5), xf @ T((.38, 0, 0)))]],
        3: [("StrStamm0", T((-2.6, 0, 0))), ("StrKrone0", T((-2.6, 0, 5.2))), ("StrStamm1", T((2.6, 0, 0))), ("StrKrone1", T((2.6, 0, 5.2))), ("StrBank", T((0, 1.5, 0))), ("StrBart", T((2.6, .95, 2.35))), ("StrSchleife", T((-2.6, .5, 6.3)) @ Matrix.Scale(1.6, 4))]
            + [(t, T((sx * 2.6 + s * .34, .78, 3.4 + d))) for sx in (-1, 1) for s in (-1, 1) for t, d in (("StrAuge", 0), ("StrPupille", 0), ("StrBraue", .38))] + [("StrMund", T((sx * 2.6, .88, 2.0))) for sx in (-1, 1)]
            + [("StrArm0", T((-1.8, .3, 3.0))), ("StrArm1", T((1.8, .3, 3.0)) @ R(math.pi, 4, 'Z') @ Matrix.Scale(-1, 4, Y))],
        5: [("NetzStamm", T((3.7, 0, 0))), ("NetzStamm", T((-3.7, 0, 0)) @ R(math.pi, 4, 'Z')), ("NetzNetz", T((0, 0, 1.7))), ("NetzFaden", T((0, 0, 1.7))), ("NetzFaden", T((0, 0, 1.7)) @ R(math.pi, 4, 'Z')), ("SelmaLeib", T((0, 0, 3.6))), ("SelmaKopf", T((0, .35, 3.6)))]
            + [("SelmaBein", T((s * .2, .2 - .15 * i, 3.6)) @ R((0 if s > 0 else math.pi) + (.5 - .33 * i) * s, 4, 'Z')) for s in (-1, 1) for i in range(4)],
        6: [("DomRahmen", T((0, -3.6, 0))), ("DomGong", T((0, -3.6, 2.4)))] + [("DomStamm%d" % (i % 3), T((-1.6 + i * .4, -1 + i * 1.6, 0)) @ R(-.35 + .12 * i, 4, 'X')) for i in range(4)],
    }
    if len(sys.argv) > 1:
        objs = []
        for i, name in enumerate(out):
            k = out[name].copy(); bpy.context.scene.collection.objects.link(k); g = max(k.dimensions) or 1; f = 1.6 / g; c = sum((Vector(b) for b in k.bound_box), Vector()) / 8
            k.matrix_world = T((-(i % 10) * 2.0, 0, -(i // 10) * 2.1)) @ R(-.45, 4, 'Z') @ Matrix.Scale(f, 4) @ T(-c); objs.append(k)
        render_icon(os.path.join(sys.argv[1], "waldorte214.png"), objs, 1600, cam_dir=(0, 1, .25)); print(list(enumerate(out)))
    else:
        raus(os.path.join(D, "..", "models", "waldorte214.glb"), list(out.values()))
    for z, teile in BILD.items():
        objs = []
        for name, xf in teile: k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
        p = os.path.join(sys.argv[1], "fern%d.png" % z) if len(sys.argv) > 1 else os.path.join(D, "..", "icons", "sz_fern%d.png" % z)
        render_icon(p, objs, 480, cam_dir=(.6, 1.6, .5))
        if len(sys.argv) < 2: subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
