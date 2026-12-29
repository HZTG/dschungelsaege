# Update 216 "Mehr zu entdecken": klatschende Blätter-Hände, Stumpf mit Wurzeln, besondere Bäume, Wanderer, Kletterbaum, kleine Höhlen und die
# Orte aus der Ideenliste (Wurzel-Telefon, Maulwurf-Post, Windrad, Pilz-Aufzug, Hecken, Treibsand, Lichtung) -> models/wald216.glb, icons/sz_fern<x>.png
# Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/wald216.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0))
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('e0473c'); GOLD = lin('ffc93c'); BLAU = lin('3f7fd0'); ROSA = lin('ff9ec4')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); HELL = lin('c99a62'); GRAU = lin('9a978c'); GRAU2 = lin('6f6e69'); METALL = lin('b9c2c9'); LILA = lin('8a63c9')
GRUEN = lin('6fae3a'); GRUEN2 = lin('4f8a2e'); GRUEN3 = lin('8fcf4a'); SCHNITT = lin('e2bd84'); BRAUN = lin('9c6240'); ERDE = lin('6b4a2e'); SAND = lin('e8c987'); SAND2 = lin('cfa962')
RI = bunt(HOLZ, HOLZ2, lin('74492c')); LB = bunt(GRUEN, GRUEN2, lin('5f9c34')); ED = bunt(ERDE, lin('5a3d25'), lin('7d5836')); SA = bunt(SAND, lin('dcb873'), lin('f0d597'))

_kugel = Netz.kugel
def sparsam(self, m, r, n, stufen, *a, **k): _kugel(self, m, r, *((4, 2) if r < .03 else (5, 3) if r < .09 else (6, 4) if r < .2 else (n, stufen)), *a, **k)   # die App hat kaum noch Platz
Netz.kugel = sparsam


def lofti(n, zr, k, col, dreh=0.0, m=(0, 0), wellig=0.0, boden=False):
    n.loft([n.ring((m[0], m[1], z), lambda i, r=r: r * (1 + wellig * (i % 2)), k, dreh) for z, r in zr], col, True, boden)


def auge(n, m, r, farbe=DUNKEL):
    m = Vector(m); n.kugel(m, r, 8, 5, WEISS); n.kugel(m + Y * r * .7, r * .55, 7, 4, farbe); n.kugel(m + Y * r * 1.05 + Vector((r * .15, 0, r * .22)), r * .18, 5, 3, glut(WEISS))


# ---------------------------------------------------------------- Hacken
n = neu(1)                                                              # Hand aus Blättern, Handgelenk im Ursprung, Fläche nach +Y
n.rohr([(0, -.35, -.75), (0, -.05, -.35), (0, 0, 0)], [.1, .07, .09], 6, HOLZ)
G1 = glut(lin('6fbf3a'), .8); G2 = glut(lin('9be04f'), .8); G3 = glut(lin('4f9a2c'), .8)   # leuchtet ein wenig, sonst ist sie im Schatten schwarz
n.blatt((0, 0, -.02), (0, .1, 1), .5, .55, G1, .12, 0, 2, .2)
for w, l in ((-48, .5), (-20, .66), (6, .72), (30, .62)): n.blatt((0, 0, .1), (math.sin(math.radians(w)), .1, math.cos(math.radians(w))), l, .24, G2 if w % 4 else G1, .15, 0, 2, .3)
n.blatt((.1, 0, .05), (1, .1, .35), .42, .2, G3, .15, 0, 1); fertig(n, "BlattHand")
n = neu(2); lofti(n, ((.0, .62), (.25, .52), (.75, .5)), 10, RI); scheibe(n, .752, .5, 10, SCHNITT); scheibe(n, .756, .28, 10, lin('c99a62')); scheibe(n, .76, .24, 10, SCHNITT)
for i in range(6): p = P(i * 60 + 9, 1); n.rohr([p * .4 + HOCH * .12, p * .85 + HOCH * -.12, p * 1.15 + HOCH * (-.5 if i % 2 else -.3)], [.17, .1, .03], 5, RI)
n.rohr([(0, 0, .1), (.05, 0, -.4), (-.05, .1, -.8)], [.3, .16, .03], 6, RI); fertig(n, "WurzelStumpf")
n = neu(3); n.rohr([P(w, .8, .02 + .05 * (i % 2)) for i, w in enumerate(range(0, 361, 30))], [.2] * 13, 5, ED); lofti(n, ((.0, .74), (.03, .7)), 12, lin('3a2718')); fertig(n, "Grube")
n = neu(4); n.klump((0, 0, 0), .16, ED, .7, .2); fertig(n, "Erdklumpen")
def wurm(n, col, brille):
    n.rohr([(0, 0, 0), (0, 0, .3), (0, .03, .5), (0, .1, .66)], [.11, .11, .12, .1], 8, col); n.rohr([(0, .0, .2), (0, 0, .28)], [.125, .125], 8, hell(col, .8))
    for s in (-1, 1): auge(n, (s * .06, .15, .66), .055)
    if brille:
        for s in (-1, 1): n.rohr([Vector((s * .07 + math.cos(a) * .07, .22, .66 + math.sin(a) * .07)) for a in [i * TAU / 8 for i in range(9)]], [.012] * 9, 4, GOLD)
    n.rohr([P(w, .13, .56) + Y * .06 for w in (-30, 0, 30)], [.012] * 3, 4, DUNKEL)
n = neu(5); wurm(n, ROSA, True); lofti(n, ((.74, .13), (.76, .13), (.76, .08), (.88, .075)), 8, DUNKEL, m=(0, .08)); fertig(n, "WurmPapa")
n = neu(6); wurm(n, lin('ffb58a'), False); n.klump((.1, .1, .78), .06, ROT); n.klump((-.02, .1, .78), .06, ROT); fertig(n, "WurmMama")
n = neu(7)                                                              # Ringelsocke, hängt am Bund
for i in range(6): lofti(n, ((-.1 * i - .1, .1), (-.1 * i, .1)), 8, (ROT, CREME)[i % 2], boden=True)
n.rohr([(0, 0, -.55), (0, .1, -.66), (0, .3, -.68)], [.1, .11, .07], 8, BLAU); fertig(n, "Socke")

# ---------------------------------------------------------------- Besondere Bäume
n = neu(10); lofti(n, ((-.42, .22), (-.38, .21), (-.12, .13), (0, .05)), 9, GOLD, boden=True); n.klump((0, 0, -.45), .07, HOLZ2); stange(n, (0, 0, 0), (0, 0, .2), .012, HOLZ2, 4); fertig(n, "BaumGlocke")
n = neu(11); n.kugel((0, 0, -.3), .2, 10, 6, glut(lin('ffb04a')), 0, 1, .85); lofti(n, ((-.16, .1), (-.1, .1)), 8, ROT); lofti(n, ((-.5, .08), (-.46, .1)), 8, ROT); stange(n, (0, 0, -.1), (0, 0, .2), .012, HOLZ2, 4); fertig(n, "BaumLampion")
n = neu(12); n.klump((0, 0, -.2), .15, bunt(CREME, WEISS), 1, .3); n.klump((.1, .03, -.12), .1, CREME, 1, .3); n.klump((-.09, .05, -.14), .1, lin('ffe9a8'), 1, .3); stange(n, (0, 0, -.1), (0, 0, .15), .01, HOLZ2, 4); fertig(n, "BaumPopcorn")
n = neu(13)                                                             # Regenschirm
stange(n, (0, 0, -.9), (0, 0, .05), .02, HOLZ2, 5); n.rohr([(0, 0, -.9), (0, .08, -.98), (0, .15, -.9)], [.02] * 3, 5, HOLZ2)
for i in range(8): a, b = P(i * 45, .62, -.3), P(i * 45 + 45, .62, -.3); n.tri((0, 0, 0), a, b, (ROT, CREME)[i % 2]); n.tri((0, 0, -.02), b, a, hell((ROT, CREME)[i % 2], .7))
fertig(n, "BaumSchirm")
n = neu(14)                                                             # Herz
for s in (-1, 1): n.kugel((s * .09, 0, -.12), .12, 8, 5, ROT)
n.loft([n.ring((0, 0, z), r, 8) for z, r in ((-.4, .005), (-.18, .2), (-.12, .17))], ROT); stange(n, (0, 0, -.05), (0, 0, .2), .01, HOLZ2, 4); fertig(n, "BaumHerz")
n = neu(15); lofti(n, ((-.34, .2), (-.3, .24), (-.05, .24), (0, .1)), 10, lambda p: lin('ffd76a') if p.z > -.2 else lin('f2a53a'), boden=True); fertig(n, "BaumLaterne")

# ---------------------------------------------------------------- Wanderer: was sie dabei haben
n = neu(20)                                                             # Tür mit Rahmen
for s in (-1, 1): brett(n, (s * .52, 0, 1.0), X, Y, (.12, .16, 2.0), HOLZ2)
brett(n, (0, 0, 2.03), X, Y, (1.2, .18, .14), HOLZ2); fertig(n, "TuerRahmen")
n = neu(21); brett(n, (.46, 0, .98), X, Y, (.92, .07, 1.92), ROT); brett(n, (.46, .04, 1.4), X, Y, (.5, .02, .6), lin('f0776a')); brett(n, (.46, .04, .55), X, Y, (.5, .02, .6), lin('f0776a')); n.klump((.82, .08, .95), .05, GOLD); fertig(n, "TuerBlatt")
n = neu(22); lofti(n, ((0, .17), (.26, .22), (.27, .26), (.34, .26)), 10, lin('c9622e'), boden=True); scheibe(n, .335, .23, 10, ERDE)   # Günther
n.rohr([(0, 0, .3), (.03, 0, .5), (0, 0, .68)], [.04, .04, .05], 6, GRUEN2)
for i in range(6): p = P(i * 60, 1); n.blatt((0, 0, .5), (p.x, p.y, .5), .34, .14, GRUEN if i % 2 else GRUEN3, .25, .3, 2)
n.kugel((0, 0, .8), .15, 9, 6, GRUEN3); auge(n, (-.06, .1, .84), .045); auge(n, (.06, .1, .84), .045); n.rohr([P(w, .15, .75) for w in (-25, 0, 25)], [.012] * 3, 4, DUNKEL); n.blatt((0, 0, .93), (.2, 0, 1), .2, .1, GRUEN, .3, .2); fertig(n, "Guenther")
n = neu(23); brett(n, (0, 0, .16), X, Y, (1.0, 2.0, .3), WEISS)
for i in range(5): brett(n, (0, -.8 + .4 * i, .16), X, Y, (1.02, .12, .32), BLAU)
brett(n, (0, .75, .38), X, Y, (.8, .4, .16), ROSA); fertig(n, "Matratze")
n = neu(24)
for s in (-1, 1): n.rohr([Vector((s * .13 + math.cos(a) * .1, 0, math.sin(a) * .1)) for a in [i * TAU / 10 for i in range(11)]], [.018] * 11, 4, DUNKEL)
stange(n, (-.03, 0, 0), (.03, 0, 0), .016, DUNKEL, 4); fertig(n, "Brille")
n = neu(25); brett(n, (0, 0, .62), X, Y, (1.2, .7, .7), lin('7fd0e8')); brett(n, (0, 0, .99), X, Y, (1.3, .8, .07), CREME)                                                      # Eiswagen
for s in (-1, 1): n.rohr([Vector((s * .64, -.05 + math.cos(a) * .3, .32 + math.sin(a) * .3)) for a in [i * TAU / 10 for i in range(11)]], [.045] * 11, 5, ROT); stange(n, (s * .55, -.3, .7), (s * .5, -1.0, .95), .03, HOLZ2, 5)
stange(n, (0, 0, 1.0), (0, 0, 2.1), .035, WEISS, 6)
for i in range(8): a, b = P(i * 45, 1.0, 1.95), P(i * 45 + 45, 1.0, 1.95); n.tri((0, 0, 2.35), a, b, (ROSA, CREME)[i % 2]); n.tri((0, 0, 2.33), b, a, hell((ROSA, CREME)[i % 2], .75))
for i, c in enumerate((ROSA, CREME, lin('8a5a38'))): n.kugel((-.35 + .35 * i, 0, 1.06), .15, 8, 4, c, .45, 1)
fertig(n, "Eiswagen")
n = neu(26); n.loft([n.ring((0, 0, z), r, 8) for z, r in ((0, .02), (.24, .09))], HELL); n.kugel((0, 0, .3), .1, 8, 5, ROSA); n.kugel((0, 0, .43), .08, 8, 5, CREME); n.klump((0, 0, .52), .03, ROT); fertig(n, "Eistuete")
n = neu(27); n.rohr([P(w, .2) for w in range(0, 361, 45)], [.03] * 9, 5, GOLD)
for i in range(6): p = P(i * 60, .2); n.loft([n.ring(p + HOCH * z, r, 4) for z, r in ((0, .06), (.2, .005))], GOLD); n.klump(p + HOCH * .2, .025, glut(ROT))
fertig(n, "Krone")
n = neu(28); BA = bunt(lin('8a5836'), lin('7a4c2e'))                       # Tanzbär
n.kugel((0, 0, .95), .62, 11, 8, BA, 0, 1, 1.15); n.kugel((0, .22, .9), .48, 10, 7, lin('c79a6a'), 0, 1, 1.15); n.kugel((0, .1, 1.95), .42, 11, 7, BA); n.kugel((0, .42, 1.85), .2, 8, 5, lin('d9b283')); n.klump((0, .6, 1.92), .07, DUNKEL, .7)
for s in (-1, 1): n.kugel((s * .3, .02, 2.28), .14, 7, 5, BA); n.kugel((s * .16, .4, 2.05), .05, 6, 4, DUNKEL); n.rohr([(s * .5, .05, 1.35), (s * .85, .2, 1.55), (s * .95, .3, 1.95)], [.18, .16, .15], 7, BA); n.rohr([(s * .28, .05, .4), (s * .32, .1, 0.02)], [.24, .22], 8, BA, boden=True)
for i in range(16): p = P(i * 22.5, .62, .78); q = P(i * 22.5 + 22.5, .62, .78); n.tri(p, q, P(i * 22.5 + 11, .95, .5), ROSA if i % 2 else lin('ffd0e2')); n.tri(q, p, P(i * 22.5 + 11, .95, .5), lin('e07fa8'))
fertig(n, "TanzBaer")

# ---------------------------------------------------------------- Schatz und Klettern
n = neu(30); brett(n, (0, 0, .03), (1, 1, 0), (-1, 1, 0), (1.7, .26, .06), ROT); brett(n, (0, 0, .05), (1, -1, 0), (1, 1, 0), (1.7, .26, .06), hell(ROT, .85)); fertig(n, "KreuzHolz")
n = neu(31)                                                             # Kletterbaum: Stamm 10 m, Krone darüber
n.loft([n.ring((math.sin(z * .6) * .12, math.cos(z * .5) * .1, z), lambda i, r=r: r * (1.0 + .12 * (i % 2)), 12, z * .12) for z, r in ((0, 1.5), (.5, 1.15), (1.6, 1.0), (4, .92), (7, .84), (10, .78))], bunt(lin('9a6a42'), lin('7f5433'), lin('8c5e3a')))
for i in range(6): p = P(i * 60, 1); n.rohr([p * .9 + HOCH * .7, p * 1.6 + HOCH * .15, p * 2.0], [.3, .2, .05], 6, RI)
fertig(n, "KletterStamm")
n = neu(32)
for i in range(9): p = P(i * 40, 2.5, 1.2 + .5 * (i % 3)); n.klump(p, 1.25, LB, .7)
n.klump((0, 0, 2.7), 1.7, LB, .65); fertig(n, "KletterKrone")
n = neu(33); n.loft([n.ring((0, .55, z), lambda i: .62, 9) for z in (-.16, 0)], RI, False, True); scheibe(n, .0, .62, 9, SCHNITT, (0, .55)); n.klump((.3, .8, .0), .13, GRUEN3, .4); stange(n, (0, -.2, -.35), (0, .35, -.1), .1, HOLZ2, 5); fertig(n, "KletterStufe")
n = neu(34); n.rohr([P(w, 1.5, .25 + .05 * (i % 2)) for i, w in enumerate(range(0, 361, 24))], [.3] * 16, 6, bunt(HELL, HOLZ, lin('b0824c'))); lofti(n, ((0, 1.1), (.12, 1.5)), 12, bunt(HOLZ, lin('b0824c')), boden=True); fertig(n, "Riesennest")
n = neu(35); n.kugel((0, 0, .45), .4, 10, 7, bunt(lin('bfe6f0'), lin('a9dbe8')), 0, 1, 1.2)
for i in range(6): n.klump(P(i * 61, .34, .3 + .12 * (i % 3)), .06, lin('7a5fc0'), .5)
fertig(n, "Riesenei")
n = neu(36)                                                             # Riesenblatt zum Schweben
n.blatt((0, -1.2, 0), (0, 1, .05), 2.5, 1.9, GRUEN3, .25, .12, 5); n.rohr([(0, -.4, -.02), (0, -.1, -.75)], [.03, .03], 5, GRUEN2); fertig(n, "BlattSchirm")

# ---------------------------------------------------------------- kleine Höhlen: ein Raum, innen sichtbar
n = neu(40); q = [n.ring((0, 0, 0), 9.0, 16)]
n.loft([n.ring((0, 0, z), lambda i, r=r: r * random.uniform(.94, 1.04), 16) for z, r in ((-.1, 9.0), (1.5, 9.4), (3.4, 8.2), (5.0, 5.6), (5.8, 2.4))], bunt(lin('7a6a86'), lin('6a5c78'), lin('8a7a92')), True); fertig(n, "RaumFels")
n = neu(41); n.loft([n.ring((0, 0, z), r, 18) for z, r in ((-.3, 9.2), (0, 9.2))], ED, False); scheibe(n, 0, 9.2, 18, lin('8d7a66')); scheibe(n, .01, 6.5, 14, lin('9c8872')); fertig(n, "RaumBoden")
n = neu(42); n.klump((0, 0, .5), .9, bunt(GRAU, GRAU2), .9); n.klump((.9, .1, .3), .6, bunt(GRAU, GRAU2)); n.klump((-.9, .1, .35), .65, bunt(GRAU, GRAU2)); n.klump((-.6, 0, 1.4), .5, bunt(GRAU, GRAU2)); n.klump((.6, 0, 1.4), .5, bunt(GRAU, GRAU2)); n.klump((0, 0, 1.85), .6, bunt(GRAU, GRAU2))
n.loft([n.ring((0, .75, .82), r, 10, 0, Y) for r in (.72, .001)], DUNKEL); n.rohr([Vector((math.cos(a) * .72, .78, .82 + math.sin(a) * .72)) for a in [i * TAU / 12 for i in range(13)]], [.12] * 13, 5, bunt(GRUEN, GRUEN2)); fertig(n, "Hoehlenloch")
n = neu(43); KAE = bunt(lin('ffd257'), lin('f8c23f')); n.loft([[Vector((x, y, z)) for x, y in ((-1.0, -.6), (1.0, -.6), (0, 1.1))] for z in (0, .8)], KAE, True, True)
for p, r in (((-.35, .0, .82), .16), ((.3, -.25, .82), .2), ((.05, .5, .82), .12)): n.kugel(p, r, 8, 3, lin('d99a2a'), .4, .6)
for p in ((-.52, .28, .45), (.45, .38, .3)): n.klump(p, .17, lin('d99a2a'))
fertig(n, "Kaese")
n = neu(44); lofti(n, ((0, .8), (.1, .8), (.12, .7)), 12, bunt(WEISS, CREME)); fertig(n, "Tanzplatte")
n = neu(45)                                                             # Glitzerkugel
for i in range(6):
    for j in range(10):
        a0, a1 = (i / 6 - .5) * math.pi, ((i + 1) / 6 - .5) * math.pi; w0, w1 = j * TAU / 10, (j + 1) * TAU / 10; f = lambda a, w: Vector((math.cos(a) * math.cos(w), math.cos(a) * math.sin(w), math.sin(a))) * .55
        n.viereck(f(a0, w0), f(a0, w1), f(a1, w1), f(a1, w0), glut(random.choice((WEISS, lin('9fe0ff'), ROSA, lin('ffe27a')))) if (i + j) % 3 == 0 else METALL)
stange(n, (0, 0, .5), (0, 0, 1.6), .03, DUNKEL, 5); fertig(n, "Glitzerkugel")

# ---------------------------------------------------------------- Maulwurf (Post, Disko)
n = neu(50); PE = bunt(lin('4a3f55'), lin('3f354a')); n.kugel((0, 0, .5), .4, 11, 8, PE, 0, 1, 1.25); n.kugel((0, .14, .42), .3, 9, 6, lin('8a7a92'), 0, 1, 1.2)
n.rohr([(0, .3, .78), (0, .52, .74)], [.12, .06], 7, lin('8a7a92')); n.kugel((0, .56, .74), .075, 7, 5, ROSA)
for s in (-1, 1): n.kugel((s * .13, .33, .92), .04, 5, 4, DUNKEL); n.rohr([(s * .33, .1, .55), (s * .5, .32, .5)], [.1, .13], 6, PE); [n.klump((s * .5 + d, .42, .48), .045, ROSA) for d in (-.07, 0, .07)]; n.klump((s * .18, .15, .05), .13, ROSA, .5)
fertig(n, "Maulwurf")
n = neu(51); lofti(n, ((0, .27), (.12, .29), (.14, .3)), 10, BLAU); n.blatt((0, .2, .03), (0, 1, 0), .24, .4, DUNKEL, .1, 0, 1); n.klump((0, .29, .09), .05, GOLD); fertig(n, "PostMuetze")
n = neu(52); lofti(n, ((0, .95), (.3, .72), (.55, .5)), 11, ED, wellig=.12); lofti(n, ((.55, .5), (.56, .34)), 11, lin('3a2718')); fertig(n, "Huegel")
n = neu(53); brett(n, (0, 0, .5), X, Y, (.9, .55, 1.0), ROT); n.loft([[Vector((x, y, z)) for x, z in ((-.5, 1.0), (.5, 1.0), (0, 1.3))] for y in (-.32, .32)], hell(ROT, .8), True, True); brett(n, (0, .285, .72), X, Y, (.55, .02, .1), DUNKEL); brett(n, (0, .285, .4), X, Y, (.5, .02, .3), CREME); fertig(n, "Postkasten")

# ---------------------------------------------------------------- Wurzel-Telefon
n = neu(55); n.loft([n.ring((math.sin(z) * .1, 0, z), lambda i, r=r: r * (1 + .14 * (i % 2)), 11, z * .2) for z, r in ((0, 1.1), (.4, .7), (1.3, .58), (2.3, .62), (2.6, .3))], RI)
for i in range(7): p = P(i * 51 + 20, 1); n.rohr([p * .6 + HOCH * .4, p * 1.3 + HOCH * .1, p * 2.1 + HOCH * -.05], [.24, .15, .04], 6, RI)
n.loft([n.ring((0, y, 1.55), r, 12, 0, Y) for y, r in ((.5, .46), (.62, .46), (.64, .3))], HELL)
for i in range(9): a = i * TAU / 11 + .4; n.kugel((math.cos(a) * .37, .65, 1.55 + math.sin(a) * .37), .065, 6, 4, GOLD)
n.rohr([(-.6, .1, 2.2), (-.85, .2, 2.15), (-.9, .35, 2.25)], [.09, .07, .06], 6, RI); n.klump((.2, .1, 2.7), .35, LB, .6); n.klump((-.25, 0, 2.65), .3, LB, .6); fertig(n, "WurzelTel")
n = neu(56); n.rohr([(0, 0, -.35), (0, -.12, 0), (0, 0, .35)], [.06, .055, .06], 6, HOLZ2)
for z in (-.36, .36): n.loft([n.ring((0, y, z), r, 9, 0, Y) for y, r in ((-.05, .08), (.1, .17), (.12, .1))], HELL)
fertig(n, "Hoerer")

# ---------------------------------------------------------------- Windrad, das schläft
n = neu(60); n.loft([n.ring((0, 0, z), r, 10) for z, r in ((0, 2.0), (.4, 1.85), (3.5, 1.35), (6.0, 1.15), (6.4, 1.35))], lambda p: hell(CREME, random.uniform(.92, 1.05)) if p.z > .4 else hell(GRAU, random.uniform(.8, 1.1)), False)
n.loft([n.ring((0, 0, z), r, 10) for z, r in ((6.35, 1.55), (7.3, .9), (8.0, .05))], bunt(ROT, lin('c93a30'))); brett(n, (0, 1.75, .85), X, Y, (.9, .25, 1.7), HOLZ2); brett(n, (0, 1.86, .85), X, Y, (.7, .1, 1.5), HELL); n.rohr([(0, 1.0, 6.9), (0, 1.75, 6.9)], [.16, .12], 7, HOLZ2)
n.klump((.0, 1.35, 3.95), .24, ROSA, .9); fertig(n, "WindTurm")
n = neu(61); n.kugel((0, .06, 0), .3, 9, 5, GOLD)
for i in range(4):
    a = i * TAU / 4; d = Vector((math.cos(a), 0, math.sin(a))); q = Vector((-math.sin(a), 0, math.cos(a)))
    stange(n, (0, 0, 0), d * 3.0, .07, HOLZ2, 5)
    for k in range(4): n.viereck(d * (.8 + .55 * k), d * (.8 + .55 * k) + q * .85, d * (1.27 + .55 * k) + q * .85, d * (1.27 + .55 * k), (CREME, ROSA)[k % 2]); n.viereck(d * (.8 + .55 * k) + q * .85 - Y * .02, d * (.8 + .55 * k) - Y * .02, d * (1.27 + .55 * k) - Y * .02, d * (1.27 + .55 * k) + q * .85 - Y * .02, hell((CREME, ROSA)[k % 2], .85))
fertig(n, "WindFluegel")
n = neu(62); n.rohr([(-.3, 0, .02), (-.1, .06, -.08), (.1, .06, -.08), (.3, 0, .02)], [.05, .06, .06, .05], 6, DUNKEL); [stange(n, (x, .05, -.07), (x * 1.3, .1, -.2), .02, DUNKEL, 4) for x in (-.2, 0, .2)]; fertig(n, "AugeZu")
n = neu(63); n.loft([n.ring((x, 0, z), r, 9) for x, z, r in ((0, 0, .95), (0, .3, .85), (.15, .9, .55), (.5, 1.4, .3), (.95, 1.5, .1))], lambda p: BLAU if int(p.z * 5) % 2 else lin('dfe9f5')); n.kugel((1.05, 0, 1.45), .2, 8, 5, WEISS); fertig(n, "WindMuetze")

# ---------------------------------------------------------------- Pilz-Aufzug
n = neu(65); n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .1 * (i % 2)), 12, z * .05) for z, r in ((0, 1.5), (.6, 1.1), (5, .95), (10, .9), (13.5, 1.1))], bunt(CREME, lin('f0dfc0'), lin('e6d0ab'))); fertig(n, "LiftStamm")
n = neu(66); n.kugel((0, 0, 13.0), 3.4, 14, 5, lin('d8564a'), .5, 1, .62); n.loft([n.ring((0, 0, 13.0), r, 16) for r in (3.4, 1.0)], CREME, False)
for i in range(9): p = P(i * 40 + 11, 2.5 - .9 * (i % 2)); z = 13.0 + math.sqrt(max(0, 3.4 ** 2 - p.length ** 2)) * .62; n.kugel((p.x, p.y, z - .06), .38, 6, 2, WEISS, .4, 1, .5)
fertig(n, "LiftHut")
n = neu(67); lofti(n, ((-.35, .3), (-.12, 1.0), (0, 1.05)), 12, bunt(lin('f2a53a'), lin('ffbf5e')), boden=True); scheibe(n, .005, 1.0, 12, CREME); fertig(n, "LiftPlatte")
n = neu(68); lofti(n, ((-.5, .4), (-.16, 1.6), (0, 1.7)), 13, bunt(LILA, lin('a07fe0')), boden=True); scheibe(n, .005, 1.65, 13, lin('e6dcf5')); fertig(n, "LiftBalkon")

# ---------------------------------------------------------------- Heckentiere
HE = bunt(GRUEN2, lin('3f7a2a'), lin('5c9a36'))
n = neu(70); [n.klump((x, y, z), .55, HE, .95, .1) for x in (-.35, .35) for y in (-.35, .35) for z in (.45, 1.15)]; fertig(n, "HeckeKlotz")
n = neu(71); n.klump((0, -.25, .6), .62, HE, 1, .08); n.klump((0, .35, 1.2), .42, HE, 1, .08); n.klump((0, -.85, .65), .2, HE)
for s in (-1, 1): n.rohr([(s * .16, .3, 1.5), (s * .22, .2, 1.95), (s * .28, .15, 2.25)], [.13, .14, .05], 6, HE); n.klump((s * .3, .35, .15), .22, HE, .7); auge(n, (s * .17, .68, 1.32), .08)
n.klump((0, .78, 1.15), .07, ROSA); fertig(n, "HeckeHase")
n = neu(72); n.klump((0, -.3, .95), .75, HE, .9, .08); n.klump((0, .55, 1.35), .5, HE, 1, .08); n.rohr([(0, .95, 1.3), (0, 1.3, .85), (0, 1.35, .3), (0, 1.6, .15)], [.2, .16, .13, .09], 7, HE)
for s in (-1, 1): n.klump((s * .6, .45, 1.4), .38, HE, 1.1); n.rohr([(s * .4, .15, .6), (s * .4, .15, 0)], [.2, .2], 7, HE); n.rohr([(s * .4, -.75, .6), (s * .4, -.75, 0)], [.2, .2], 7, HE); auge(n, (s * .22, .96, 1.55), .08)
fertig(n, "HeckeElefant")
n = neu(73); n.klump((0, -.3, .55), .65, HE, .75, .08); n.rohr([(0, .2, .7), (0, .5, 1.2), (0, .35, 1.75), (0, .5, 2.1), (0, .8, 2.1)], [.24, .17, .15, .2, .12], 7, HE); n.loft([n.ring((0, y, 2.08), r, 6, 0, Y) for y, r in ((.85, .09), (1.12, .02))], lin('f2a53a'))
for s in (-1, 1): n.blatt((s * .35, .1, .7), (s * .5, -1, .5), 1.1, .7, GRUEN2, .2, .0, 2); auge(n, (s * .13, .66, 2.2), .06)
n.blatt((0, -.8, .7), (0, -1, .8), .6, .5, GRUEN2, .2, 0, 2); fertig(n, "HeckeSchwan")
n = neu(74)                                                             # Heckenschere
for s in (-1, 1): brett(n, (s * .04, .45, 0), (1, s * .1, 0), (-s * .1, 1, 0), (.07, .8, .03), METALL); stange(n, (s * .02, 0, 0), (s * .2, -.5, 0), .035, HOLZ2, 5)
fertig(n, "HeckenSchere")

# ---------------------------------------------------------------- Treibsand
n = neu(80); n.rohr([P(w, 3.1, .0) for w in range(0, 361, 24)], [.42] * 16, 6, SA)
for i in range(8): n.klump(P(i * 45 + 10, 3.3, .1), .3 + .12 * (i % 3), bunt(GRAU, lin('c2ae88')), .7)
fertig(n, "SandRand")
n = neu(81)
for j in range(6):
    r0, r1 = 3.0 * j / 6, 3.0 * (j + 1) / 6
    for i in range(18): a, b = P(i * 20 + j * 14, r0, .03 * (j % 2)), P(i * 20 + 20 + j * 14, r0, .03 * (j % 2)); c, d = P(i * 20 + 20 + j * 14 + 14, r1, .03 * ((j + 1) % 2)), P(i * 20 + j * 14 + 14, r1, .03 * ((j + 1) % 2)); n.viereck(a, b, c, d, hell(SAND if (i + j) % 3 else SAND2, random.uniform(.95, 1.05)))
fertig(n, "SandFlaeche")

# ---------------------------------------------------------------- Lichtung
n = neu(85); n.rohr([(0, 0, 0), (.05, 0, .25)], [.09, .07], 7, CREME); n.kugel((.05, 0, .22), .22, 9, 4, LILA, .5, 1, .8); [n.klump(P(i * 90, .13, .32), .04, glut(lin('d8b8ff')), .5) for i in range(4)]; fertig(n, "LichtPilz")
n = neu(86)
for s in (-1, 1): n.kugel((s * .22, .1, .1), .2, 8, 5, BRAUN, 0, 1, .7); n.kugel((s * .22, .22, .08), .13, 7, 4, BRAUN, 0, 1, .6); [n.klump((s * .22 + d, .36, .06), .05, CREME) for d in (-.08, 0, .08)]
fertig(n, "LichtFuesse")
n = neu(87); n.rohr([(0, 0, 0), (.05, 0, .8), (0, 0, 1.7)], [.1, .08, .09], 7, GRUEN2); [n.blatt((0, 0, .5 + .3 * i), (P(i * 130, 1).x, P(i * 130, 1).y, .5), .8, .4, GRUEN, .3, .3, 2) for i in range(3)]
for i in range(9): p = P(i * 40, 1); n.blatt((0, 0, 1.75), (p.x, p.y, .45), .75, .42, (ROSA, lin('ffd76a'), lin('ffb0d0'))[i % 3], .2, .25, 3)
n.kugel((0, 0, 1.8), .24, 9, 5, GOLD); fertig(n, "WunschBlume")
n = neu(88); lofti(n, ((0, .5), (.12, .3), (.7, .22), (.74, .9), (.82, .9)), 12, RI, boden=True); scheibe(n, .825, .88, 12, SCHNITT)
for i, c in enumerate((ROSA, BLAU, GOLD, LILA)): p = P(i * 90 + 20, .58, .83); lofti(n, ((.83, .07), (.98, .11)), 8, c, m=(p.x, p.y))
lofti(n, ((.83, .16), (.95, .22), (1.1, .2), (1.16, .08)), 9, CREME); n.rohr([(.18, 0, .95), (.34, 0, 1.1)], [.05, .03], 5, CREME); n.klump((0, 0, 1.2), .05, ROT); fertig(n, "TeeTisch")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()), len(out))
raus(os.path.join(D, "..", "models", "wald216.glb"), list(out.values()))


def bild(pfad, teile, px, richtung=(.6, 1.6, .5)):
    objs = []
    for name, xf in teile:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    render_icon(pfad, objs, px, cam_dir=richtung)
    for o in objs: bpy.data.objects.remove(o)


BILD = {"tel": [("WurzelTel", EINS), ("Hoerer", T((-.95, .5, 2.2)))], "maul": [("Huegel", EINS), ("Maulwurf", T((0, .1, .35))), ("PostMuetze", T((0, .02, 1.35)))], "wind": [("WindTurm", EINS), ("WindFluegel", T((0, 1.75, 6.9)) @ R(.5, 4, 'Y'))],
        "lift": [("LiftStamm", EINS), ("LiftHut", EINS), ("LiftBalkon", T((1.6, 1, 5))), ("LiftPlatte", T((-1.6, 1.2, 8)))], "hecken": [("HeckeElefant", EINS)], "brief": [("Postkasten", EINS)], "sand": [("SandRand", EINS), ("SandFlaeche", EINS)],
        "klett": [("KletterStamm", EINS), ("KletterKrone", T((0, 0, 9)))], "raum": [("Hoehlenloch", EINS)]}
if len(sys.argv) > 1:
    namen = list(out)
    for s in range(0, len(namen), 12):
        t = []; x = 0.0; y = 0.0
        for i, nm in enumerate(namen[s:s + 12]):
            o = out[nm]; g = max(max(o.dimensions), .01); t.append((nm, T(((i % 4) * -2.2, 0, -(i // 4) * 2.2)) @ Matrix.Scale(1.7 / g, 4)))
        bild(os.path.join(sys.argv[1], "w216_%d.png" % (s // 12)), t, 900, (.25, 1.6, .35))
        print(s // 12, namen[s:s + 12])
else:
    for k, t in BILD.items():
        p = os.path.join(D, "..", "icons", "sz_fern_%s.png" % k); bild(p, t, 480)
        subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((96, 96), Image.LANCZOS).quantize(48).save(sys.argv[1])", p])
