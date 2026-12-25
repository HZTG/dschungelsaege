# Update 171: verborgene Orte -> models/verborgen.glb und icons/vb_*.png
# Gleicher Netz-Baukasten und gleiche Farben wie art/ecken.py (dessen Kopf wird mitbenutzt). Blender: vorne +Y (Godot -Z).
# Maße, die auch in verb_dorf.gd, verb_wurzel.gd, verb_labyrinth.gd stehen: HAUS, HAUS_R, pfad(), quer(), FELD, HALB
import os
_kopf = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ecken.py")).read().split("# ================================================================ 1 Schatz")[0]
exec(_kopf)
WAND = lin('b9a88a'); WAND2 = lin('8f7f68'); ALGE = lin('5f7d3a'); ALGE2 = lin('3f5f34'); SAND = lin('b79c6b'); SCHLICK = lin('7d6a4a'); SCHLICK2 = lin('5d4f3a')
DACH = lin('a2503a'); DACH2 = lin('7c3a30'); SCHIEFER = lin('55657a'); PAPIER = lin('ead9ae'); LEDER = lin('7a4a2a'); BLATT_D = lin('2f6b34'); BLATT_H = lin('58963f')
GTUERK = glut(lin('4ff0c8')); GLILA = glut(lin('a58bff')); GWARM = glut(lin('ffc861')); GROSA = glut(lin('ff7a5c')); WURZ = lin('6b4a36'); WURZ2 = lin('4a3228'); HOEHLE = lin('4b3a34'); HOEHLE2 = lin('392c2b')
WOLLE = lin('c93a35'); FELL = lin('8a5a3a'); FELL2 = lin('6a4029'); STRICK = lin('3f7f86'); SCHWARZ = lin('1f1a1c'); WEISS = lin('f2ede0')
U = lambda *a: random.uniform(*a)


def setze(n, tief, m, w):
    """tief(k) baut in ein leeres Netz k; das wird um w Grad (wie P) gedreht und nach m gesetzt. Vorne +Y zeigt danach nach P(w)"""
    k = Netz(); tief(k)
    r = Matrix.Rotation(-math.radians(w), 3, 'Z'); m = Vector(m); i = len(n.v)
    n.v += [r @ v + m for v in k.v]; n.f += [tuple(x + i for x in f) for f in k.f]; n.c += k.c


def scheibe(n, m, r, k, col, r2=0): n.loft([n.ring(m, r, k), n.ring((m[0], m[1], m[2] + .001), max(r2, .01), k)], col, False)


# ================================================================ Schatzkarte: vier Stellen
n = neu(1)                               # Zone 3: alter Drachen im Dornbusch-Bäumchen
n.rohr([(0, .5, 0), (.1, .55, 1.0), (-.1, .5, 2.0), (.05, .45, 3.0)], [.26, .2, .15, .08], 7, bunt(RINDE))
for a, z, l in ((20, 1.6, 1.2), (150, 2.0, 1.1), (260, 2.3, 1.0), (330, 2.7, .8)):
    e = Vector((0, .5, z)) + P(a, l, .7); stange(n, (0, .5, z), e, .08, RINDE2, 5, .04)
    for i in range(3): n.klump(e + Vector((U(-.3, .3), U(-.3, .3), U(-.1, .3))), U(.35, .55), lambda nn, p, k=U(.9, 1.1): hell(LAUB if nn.z > .1 else LAUB2, k), .7)
for w in range(0, 360, 40): farn(n, P(w + 11, 2.3 + (w % 3) * .2), .6)
for w in (60, 200, 300): fels(n, P(w, 2.4, .1), U(.3, .5))
for i in range(7): n.klump(P(i * 51 + 10, 1.6, .06), .1, bunt((GOLD, CREME, ROSA)[i % 3]), .6)
fertig(n, "KStelle0")
n = neu(2)                               # Drachen: Raute mit Gesicht, Schwanz aus Schleifen
r = [(0, 0, .75), (.5, 0, .15), (0, 0, -.7), (-.5, 0, .15)]
for a, b_, c in ((0, 1, ROT), (1, 2, GOLD), (2, 3, ROT), (3, 0, GOLD)): n.tri((0, .1, .12), r[a], r[b_], c)
stange(n, r[0], r[2], .025, HOLZ2, 4); stange(n, r[1], r[3], .025, HOLZ2, 4)
for sg in (-1, 1): n.kugel((sg * .15, .11, .25), .05, 6, 3, DUNKEL)
n.rohr([(-.16, .1, .02), (0, .12, -.07), (.16, .1, .02)], [.022] * 3, 4, DUNKEL)
for i in range(5):
    z = -.85 - i * .22; x = .1 * math.sin(i * 1.7); stange(n, (x, 0, z + .22), (.1 * math.sin(i * 1.7 + 1.7), 0, z), .012, SEIL, 4)
    for sg in (-1, 1): n.tri((x, 0, z), (x + sg * .13, .02, z + .07), (x + sg * .13, .02, z - .07), (BLAU, ROT, GOLD)[i % 3])
fertig(n, "KDrachen")
n = neu(3)                               # Zone 4: kleiner Brunnen mit Kurbel
for z in range(3):
    for i in range(12): brett(n, P(i * 30 + z * 15, .95, .16 + z * .27), P(i * 30 + z * 15 + 90, 1), P(i * 30 + z * 15, 1), HOCH, (.5, .3, .26), hell(STEIN if (i + z) % 3 else STEIN2, U(.9, 1.1)))
scheibe(n, (0, 0, .2), .85, 12, SCHLAMM)
for sg in (-1, 1): stange(n, (sg * .95, 0, 0), (sg * .95, 0, 2.3), .09, HOLZ2)
stange(n, (-1.05, 0, 1.75), (1.35, 0, 1.75), .1, HOLZ); stange(n, (1.35, 0, 1.75), (1.35, 0, 1.4), .05, EISEN); stange(n, (1.35, 0, 1.4), (1.6, 0, 1.4), .05, HOLZ)
for i in range(4): n.rohr([(-.18 + i * .12, .12 * math.cos(a / 6 * TAU), 1.75 + .12 * math.sin(a / 6 * TAU)) for a in range(7)], [.03] * 7, 4, SEIL)
for sg in (-1, 1): brett(n, (0, sg * .42, 2.42), X, Vector((0, sg, -.62)), Vector((0, sg * .62, 1)), (2.5, 1.0, .08), DACH if sg > 0 else DACH2)
for w in range(20, 360, 45): farn(n, P(w, 1.7 + (w % 4) * .2), .55)
for w in (70, 170, 290): fels(n, P(w, 2.3, .1), U(.3, .55))
fertig(n, "KStelle1")
n = neu(4)                               # Eimer mit Flasche
n.loft([n.ring((0, 0, 0), .2, 9), n.ring((0, 0, .34), .27, 9)], lambda p: hell(HOLZ, U(.88, 1.1)), False); scheibe(n, (0, 0, .05), .2, 9, DUNKEL)
n.rohr([(-.26, 0, .32), (0, 0, .62), (.26, 0, .32)], [.02] * 3, 4, EISEN); stange(n, (0, 0, .6), (0, 0, 1.4), .02, SEIL, 4)
n.loft([n.ring((.02, 0, .08), .1, 7), n.ring((.03, 0, .38), .1, 7), n.ring((.04, 0, .48), .045, 7), n.ring((.05, 0, .6), .05, 7)], lin('6fc49a')); stange(n, (.05, 0, .58), (.055, 0, .68), .04, HELLH, 6)
fertig(n, "KEimer")
n = neu(5)                               # Zone 5: Stumpf mit Elsternnest voller Glitzer
stamm(n, .62, 1.15, 5, wurzeln=6, seiten=11, oben=.92)
for i in range(34):
    a = U(0, TAU); r0 = U(.42, .66); z = 1.2 + U(0, .22); stange(n, (math.cos(a) * r0, math.sin(a) * r0, z), (math.cos(a + .9) * r0, math.sin(a + .9) * r0, z + U(-.05, .08)), .03, hell(HOLZ2, U(.8, 1.25)), 4)
scheibe(n, (0, 0, 1.2), .45, 9, ERDE)
for i, c in enumerate((GOLD, EISEN, GOLD, TUERK, ROT)): n.klump(P(i * 72 + 60, .3, 1.27), .09, hell(c, 1.2))
n.rohr([(.3 + .1 * math.cos(a), -.1 + .1 * math.sin(a), 1.4) for a in [i / 8 * TAU for i in range(9)]], [.022] * 9, 4, GOLD); stange(n, (.3, 0, 1.4), (.3, .3, 1.38), .02, GOLD, 4)
brett(n, (-.35, .1, 1.42), (1, .3, .2), (0, 1, 0), HOCH, (.09, .3, .02), hell(EISEN, 1.4))
for w in range(0, 360, 36): farn(n, P(w, 1.9 + (w % 5) * .15), .6)
for w in (30, 140, 230): fels(n, P(w, 2.4, .1), U(.3, .5))
fertig(n, "KStelle2")
n = neu(6)                               # Elster
n.klump((0, -.02, .2), .19, lambda nn, p: WEISS if p.z < .2 and p.y > -.05 else SCHWARZ, .95, .04); n.klump((0, .16, .42), .12, SCHWARZ, 1, .04)
n.loft([n.ring((0, .26, .42), .045, 5, 0, Y), n.ring((0, .42, .39), .008, 5, 0, Y)], lin('2c2a30'))
for sg in (-1, 1): n.kugel((sg * .07, .24, .46), .03, 6, 3, WEISS); n.kugel((sg * .085, .26, .46), .016, 5, 3, DUNKEL); brett(n, (sg * .17, -.08, .22), (0, 1, -.2), HOCH, X, (.34, .16, .04), lin('2b4a78')); stange(n, (sg * .06, 0, .06), (sg * .06, .04, -.02), .014, HELLH, 4)
brett(n, (0, -.42, .2), X, (0, 1, .15), HOCH, (.1, .55, .03), lin('24304e')); fertig(n, "KElster")
n = neu(7)                               # Zone 6: Steintisch, Brotdose, vergessenes Picknick
for sg in (-1, 1): fels(n, (sg * .5, 0, .3), .42, platt=1.1, moos=False)
n.loft([n.ring((0, 0, .72), lambda i: .95 + .08 * math.sin(i * 2.3), 11), n.ring((0, 0, .92), lambda i: 1.0 + .08 * math.sin(i * 2.3), 11)], lambda p: hell(STEIN, U(.92, 1.08)))
kiste(n, (0, 0, 1.02), (.62, .42, .2), BLAU); kiste(n, (0, 0, 1.08), (.54, .34, .1), CREME)
brett(n, (.05, .0, 1.12), (1, .3, 0), (-.3, 1, 0), HOCH, (.3, .24, .08), lin('8d9a4c')); n.klump((.05, 0, 1.18), .08, lin('a9c46a'), .6)
n.loft([n.ring((-.62, .3, .92), .1, 8), n.ring((-.62, .3, 1.12), .12, 8)], ROT, False)
for sg, w in ((-1, 0), (1, 1)):
    n.rohr([(sg * 1.75, -.55, .26), (sg * 1.75, .55, .26)], [.26, .26], 9, bunt(RINDE))
    for e in (-.55, .55): scheibe(n, (sg * 1.75, e, .26), .01, 3, HELLH)
for w in range(20, 360, 40): farn(n, P(w, 2.5), .5)
for i in range(9): n.klump(P(150 - i * 3, 1.1 + i * .16, .03), .035, DUNKEL)
fertig(n, "KStelle3")
n = neu(8); kiste(n, (0, .2, .06), (.66, .46, .1), hell(BLAU, 1.12)); kiste(n, (0, .43, .02), (.12, .04, .12), EISEN); brett(n, (0, .2, .115), X, Y, HOCH, (.3, .2, .01), CREME); fertig(n, "KDeckel")
n = neu(9)                               # Kartenstück, gerissen
pk = [(-.22, -.15), (-.05, -.18), (.08, -.14), (.22, -.17), (.19, 0), (.23, .15), (.05, .17), (-.1, .14), (-.21, .17), (-.24, 0)]
for sg in (0, .012):
    for i in range(10): a, b_ = pk[i], pk[(i + 1) % 10]; n.tri((0, sg, .2), (a[0], sg, a[1] + .2), (b_[0], sg, b_[1] + .2), hell(PAPIER, 1 + .06 * (i % 2)))
for a, b_ in (((-.15, .1), (-.02, .16)), ((-.02, .16), (.06, .27)), ((.06, .27), (.16, .26))): stange(n, (a[0], .02, a[1]), (b_[0], .02, b_[1]), .01, HOLZ2, 4)
for a in (-1, 1): stange(n, (.1 - .04, .02, .13 - .04 * a), (.1 + .04, .02, .13 + .04 * a), .014, ROT, 4)
fertig(n, "Schnipsel")

# ================================================================ Der langweilige Stumpf
n = neu(20); stamm(n, 1.05, .95, 21, wurzeln=8, seiten=14, oben=.95)
n.loft([n.ring((0, 0, .955), .9, 14), n.ring((0, 0, .96), .3, 14)], DUNKEL, False)
stange(n, (2.15, 1.55, 0), (2.15, 1.55, 1.9), .08, HOLZ2); brett(n, (2.15, 1.62, 1.42), X, Y, HOCH, (1.35, .1, .85), HELLH)
for z in (1.02, 1.82): brett(n, (2.15, 1.63, z), X, Y, HOCH, (1.42, .12, .07), HOLZ2)
brett(n, (-2.4, .4, .5), (.25, 1, 0), (1, -.25, 0), HOCH, (1.7, .45, .1), HOLZ)
for sg in (-1, 1): brett(n, (-2.4 + sg * .15, .4 + sg * .6, .24), (.25, 1, 0), (1, -.25, 0), HOCH, (.12, .4, .46), HOLZ2)
for w in range(10, 360, 26):
    if not 20 < w < 60 and not 265 < w < 300: farn(n, P(w, 2.6 + (w % 7) * .18), .55)
for w, r in ((100, 2.4), (215, 2.8), (330, 3.4)): fels(n, P(w, r, .1), U(.3, .55))
for i in range(6): pilz(n, P(150 + i * 13, 1.6 + .1 * (i % 2)), .2 + .06 * (i % 3), .12, bunt(ROT))
fertig(n, "LangStumpf")
n = neu(21)                              # Deckel: Ringe, Moos, ein Vogel-Nest-Zweig. Ursprung in der Mitte, oben auf dem Stumpf
n.loft([n.ring((0, 0, -.02), 1.03, 14), n.ring((0, 0, .13), 1.0, 14)], bunt(RINDE), False)
for a, b_, c in ((1.0, .72, HELLH), (.72, .66, RING), (.66, .4, HELLH), (.4, .34, RING), (.34, .02, HELLH)): n.loft([n.ring((0, 0, .13), a, 14), n.ring((0, 0, .131), b_, 14)], c, False)
n.loft([n.ring((0, 0, -.02), .02, 14), n.ring((0, 0, -.021), 1.03, 14)], HELLH, False)
for w in (30, 75, 250, 290): n.klump(P(w, .85, .14), .2, bunt(MOOS), .5)
fertig(n, "LangDeckel")
n = neu(22); scheibe(n, (0, 0, .97), .86, 14, DUNKEL); scheibe(n, (0, 0, .975), .42, 12, GWARM); [stange(n, (sg * .26, -.5, .9), (sg * .26, -.62, 1.75), .05, HOLZ) for sg in (-1, 1)]; [stange(n, (-.26, -.5 - .12 * k, 1.05 + .3 * k), (.26, -.5 - .12 * k, 1.05 + .3 * k), .04, HOLZ) for k in (0, 1, 2)]; fertig(n, "LangSchein")

# ================================================================ Opas Geheimversteck: 9.4 x 6.8 m, gewölbte Bretterdecke
n = neu(30); BX, BY, H = 4.7, 3.4, 2.0
kiste(n, (0, 0, -.04), (2 * BX + .2, 2 * BY + .2, .04), ERDE)  # Erde unter den Dielen, sonst scheint der Himmel durch die Fugen
for i in range(12):
    for j in range(3):
        x0 = -BX + i * 2 * BX / 12; brett(n, (x0 + BX / 12, -BY + (j + .5) * 2 * BY / 3, .03), X, Y, HOCH, (2 * BX / 12 - .03, 2 * BY / 3 - .03, .08), hell(HOLZ, U(.8, 1.08)))
bog = [(-BY, 0), (-BY, 1.0), (-BY, H), (-BY * .8, 2.62), (-BY * .42, 2.98), (0, 3.08), (BY * .42, 2.98), (BY * .8, 2.62), (BY, H), (BY, 1.0), (BY, 0)]
for i in range(10):                      # Wände und Decke aus Brettern, dazwischen Erde
    x0 = -BX + i * 2 * BX / 10
    for a, b_ in zip(bog, bog[1:]): n.viereck((x0 + .02, a[0], a[1]), (x0 + 2 * BX / 10 - .02, a[0], a[1]), (x0 + 2 * BX / 10 - .02, b_[0], b_[1]), (x0 + .02, b_[0], b_[1]), hell(HOLZ2 if (i + bog.index(a)) % 3 else HOLZ, U(.82, 1.08)))
for a, b_ in zip(bog, bog[1:]): n.viereck((-BX, a[0] * 1.01, a[1] * 1.01), (BX, a[0] * 1.01, a[1] * 1.01), (BX, b_[0] * 1.01, b_[1] * 1.01), (-BX, b_[0] * 1.01, b_[1] * 1.01), ERDE)
for sx in (-1, 1):
    for i in range(9):
        y0, y1 = 1.03 * (-BY + i * 2 * BY / 9), 1.03 * (-BY + (i + 1) * 2 * BY / 9); h = lambda y: 2.35 + 1.08 * (1 - min(1.0, abs(y) / BY) ** 2.2)
        n.viereck((sx * BX, y0, 0), (sx * BX, y1, 0), (sx * BX, y1, h(y1)), (sx * BX, y0, h(y0)), hell(HOLZ if i % 2 else HOLZ2, U(.82, 1.05)))
for x_ in (-2.9, 0, 2.9):                 # Balken, daran Wurzeln
    for a, b_ in zip(bog, bog[1:]): stange(n, (x_, a[0] * .97, a[1] * .98), (x_, b_[0] * .97, b_[1] * .98), .1, RINDE2, 6)
for i in range(7):
    x_ = -4 + i * 1.35; y = U(-2.4, 2.4); n.rohr([(x_, y, 2.9), (x_ + .2, y + .1, 2.6), (x_ + .15, y + .3, 2.3)], [.09, .06, .015], 5, WURZ)
fertig(n, "Versteck")
n = neu(31)                              # Möbel (Blender y = -Godot z)
def moebel(n):
    # Schreibtisch hinten mit Heft, Planwand darüber
    brett(n, (.4, 2.85, .78), X, Y, HOCH, (1.9, .8, .08), HELLH)
    for sx in (-.45, 1.25):
        for y in (2.55, 3.15): stange(n, (sx, y, 0), (sx, y, .76), .05, HOLZ2, 6)
    for sg in (-1, 1): brett(n, (.5 + sg * .17, 2.75, .86), (1, 0, -.12 * sg), Y, HOCH, (.34, .44, .03), PAPIER); [brett(n, (.5 + sg * .17, 2.6 + k * .08, .885), X, Y, HOCH, (.24, .012, .005), HOLZ2) for k in range(4)]
    n.loft([n.ring((1.1, 2.95, .82), .07, 7), n.ring((1.1, 2.95, .98), .08, 7)], ROT, False)
    for i in range(3): stange(n, (1.08 + i * .02, 2.95, .84), (1.02 + i * .07, 2.95 + .04 * i, 1.16), .012, (GOLD, BLAU, LAUB)[i], 4)
    kiste(n, (.4, 2.2, .3), (.5, .5, .6), HOLZ2)
    brett(n, (.4, 3.3, 1.72), X, Y, HOCH, (2.7, .05, 1.35), hell(PAPIER, .96))
    for sg in (-1, 1): brett(n, (.4 + sg * 1.36, 3.28, 1.72), X, Y, HOCH, (.08, .08, 1.42), HOLZ2); brett(n, (.4, 3.28, 1.72 + sg * .69), X, Y, HOCH, (2.8, .08, .08), HOLZ2)
    f = 3.25                              # Zeichnungen auf dem Plan: Dorf im See, Wurzeln, Hecken-Labyrinth, Wege
    brett(n, (-.35, f, 1.45), X, Y, HOCH, (.7, .02, .28), BLAU); [n.tri((-.55 + i * .2, f - .02, 1.55), (-.35 + i * .2, f - .02, 1.55), (-.45 + i * .2, f - .02, 1.72), DACH) for i in range(3)]
    stange(n, (.45, f, 1.7), (.45, f, 2.05), .05, RINDE); n.kugel((.45, f + .02, 2.12), .17, 8, 4, LAUB, .0, 1.0, .8); [n.rohr([(.45, f, 1.7), (.45 + s * .12, f, 1.55), (.45 + s * .3, f, 1.42)], [.03, .025, .01], 4, GOLD) for s in (-1, 0, 1)]
    for k in range(3): [brett(n, (1.2 + sx * (.32 - k * .1), f, 1.6), X, Y, HOCH, (.03, .02, .64 - k * .2), LAUB2) for sx in (-1, 1)]; [brett(n, (1.2, f, 1.6 + sz * (.32 - k * .1)), X, Y, HOCH, (.64 - k * .2, .02, .03), LAUB2) for sz in ((1,) if k % 2 else (1, -1))]
    for a, b_ in (((-.35, 1.75), (.1, 1.95)), ((.1, 1.95), (.35, 1.6)), ((.6, 1.55), (.85, 1.9))): stange(n, (a[0], f, a[1]), (b_[0], f, b_[1]), .012, ROT, 4)
    # Bett links vorne mit Flickendecke
    kiste(n, (-3.5, -1.5, .3), (1.5, 2.5, .28), HOLZ); kiste(n, (-3.5, -1.5, .5), (1.4, 2.4, .16), CREME)
    for i in range(3):
        for j in range(4): kiste(n, (-3.95 + i * .46, -2.35 + j * .42, .6), (.44, .4, .06), hell((ROT, BLAU, GOLD, LAUB)[(i * 3 + j) % 4], U(.85, 1.05)))
    n.klump((-3.5, -.62, .66), .36, WEISS, .45, .05); kiste(n, (-3.5, -2.8, .6), (1.5, .1, 1.0), HOLZ2); kiste(n, (-3.5, -.22, .75), (1.5, .1, 1.3), HOLZ2)
    # Regal rechts hinten: Gläser, Schiff
    for z in (.5, 1.08, 1.66): kiste(n, (4.4, 1.3, z), (.5, 2.0, .06), HOLZ)
    for y in (.32, 2.28): kiste(n, (4.4, y, .95), (.5, .07, 1.9), HOLZ2)
    for i in range(5): n.loft([n.ring((4.35, .6 + i * .36, .54), .1, 7), n.ring((4.35, .6 + i * .36, .76), .1, 7)], (TUERK, GOLD, ROT, LAUB, LILA)[i], False); scheibe(n, (4.35, .6 + i * .36, .78), .1, 7, HOLZ2)
    n.loft([[(4.3, 1.55, 1.75), (4.4, 1.55, 1.75), (4.4, 1.6, 1.7), (4.3, 1.6, 1.7)], [(4.2, 1.45, 1.95), (4.5, 1.45, 1.95), (4.5, 2.2, 1.95), (4.2, 2.2, 1.95)]], HOLZ); stange(n, (4.35, 1.8, 1.9), (4.35, 1.8, 2.5), .02, HOLZ2, 4); n.tri((4.35, 1.8, 2.45), (4.35, 1.8, 2.0), (4.35, 2.15, 2.05), WEISS)
    for i in range(4): brett(n, (4.35, .5 + i * .1, 1.29), Y, X, HOCH, (.07, .3, .36), (ROT, BLAU, LAUB, GOLD)[i])
    # Truhe hinten links
    for z in (.12, .34, .54): kiste(n, (-3.0, 2.2, z), (1.3, .8, .2), hell(HOLZ, 1 + .1 * (z - .3)))
    for sg in (-.5, .5): kiste(n, (-3.0 + sg, 2.2, .33), (.12, .86, .66), GOLD)
    # Leiter zum Ausgang, Licht von oben
    for sg in (-1, 1): stange(n, (3.6 + sg * .3, -2.85, 0), (3.6 + sg * .3, -2.95, 2.8), .05, HOLZ, 6)
    for i in range(7): stange(n, (3.3, -2.86 - .013 * i, .35 + i * .36), (3.9, -2.86 - .013 * i, .35 + i * .36), .035, HELLH, 5)
    n.loft([n.ring((3.6, -2.55, 2.75), .5, 10), n.ring((3.6, -2.55, 2.76), .02, 10)], glut(lin('dff5d8')), False)
    # Teppich, Holzschwert, Laterne
    for a, c in ((1.5, ROT), (1.15, CREME), (.8, BLAU), (.4, GOLD)): scheibe(n, (.3, -.2, .085 + (1.5 - a) * .006), a, 16, c)
    stange(n, (2.2, 3.2, .1), (2.35, 3.25, 1.3), .05, HELLH, 4); brett(n, (2.31, 3.2, .95), X, Y, HOCH, (.4, .08, .07), HOLZ2)
    stange(n, (.4, .2, 3.05), (.4, .2, 2.4), .015, SEIL, 4); n.loft([n.ring((.4, .2, 2.1), .13, 8), n.ring((.4, .2, 2.32), .13, 8)], GWARM); scheibe(n, (.4, .2, 2.34), .17, 8, EISEN); scheibe(n, (.4, .2, 2.09), .17, 8, EISEN)
moebel(n); fertig(n, "VersteckMoebel")
n = neu(32); kiste(n, (0, 0, .6), (1.12, .62, .05), DUNKEL)
for i in range(16): n.klump((U(-.45, .45), U(-.22, .22), .65), .12, lambda *_: hell(GOLD, U(.9, 1.3)), .6)
for i in range(5): n.kugel((U(-.4, .4), U(-.2, .2), .74), .06, 7, 4, (BLAU, ROT, TUERK, LILA, LAUB)[i])
stange(n, (.3, .0, .7), (.42, .05, 1.0), .035, HOLZ, 5); stange(n, (.42, .05, 1.0), (.34, .05, 1.16), .03, HOLZ, 5); stange(n, (.42, .05, 1.0), (.54, .05, 1.14), .03, HOLZ, 5); fertig(n, "VTruheGold")
n = neu(33)
for i in range(6):
    a, b_ = math.pi * i / 6, math.pi * (i + 1) / 6
    p = [Vector((sx, .4 - math.cos(t) * .42, math.sin(t) * .34)) for t in (a, b_) for sx in (-.67, .67)]
    n.viereck(p[0], p[1], p[3], p[2], hell(HOLZ, .9 + .08 * i))
    for sx in (-.67, .67): n.tri((sx, .4, 0), (sx, p[0].y, p[0].z), (sx, p[2].y, p[2].z), HOLZ2)
kiste(n, (0, .82, .06), (.2, .06, .22), GOLD); fertig(n, "VTruheDeckel")
n = neu(34); n.loft([n.ring((0, 0, 0), .2, 10), n.ring((0, 0, .12), .2, 10)], HOLZ2); n.loft([n.ring((0, 0, .12), .17, 10), n.ring((0, 0, .15), .17, 10)], GOLD)
n.loft([n.ring((0, 0, .15), .07, 7), n.ring((0, 0, .36), .02, 7)], ROSA); n.kugel((0, 0, .41), .05, 7, 4, CREME); [stange(n, (sg * .02, 0, .32), (sg * .13, 0, .46), .012, CREME, 4) for sg in (-1, 1)]; fertig(n, "VSpieluhr")
n = neu(35)                              # Herr Klops
n.klump((0, 0, .2), .2, bunt(FELL), 1.05, .04); n.klump((0, .02, .5), .18, bunt(FELL), .95, .04); n.klump((0, .14, .46), .11, HELLH, .8, .03); n.klump((0, .13, .2), .12, HELLH, 1, .03)
for sg in (-1, 1): n.klump((sg * .19, 0, .52), .07, HELLH, 1, .03); n.kugel((sg * .07, .165, .56), .028, 6, 3, DUNKEL); n.rohr([(sg * .16, .02, .3), (sg * .3, .1, .18), (sg * .28, .18, .06)], [.05, .045, .045], 6, FELL2); n.rohr([(sg * .1, .1, .06), (sg * .17, .3, .05)], [.06, .055], 6, FELL2)
n.rohr([(-.05, .24, .43), (0, .25, .41), (.05, .24, .43)], [.01] * 3, 4, DUNKEL); brett(n, (0, .16, .33), X, Y, HOCH, (.3, .04, .06), ROT); fertig(n, "VKlops")
n = neu(36); [n.tri((0, .32, 0), (sg * .26, -.25, .04), (sg * .03, -.25, 0), hell(WEISS, .95 + .05 * sg)) for sg in (-1, 1)]; [n.tri((0, .32, 0), (sg * .03, -.25, 0), (0, -.25, -.1), hell(WEISS, .85)) for sg in (-1, 1)]; stange(n, (0, 0, 0), (0, 0, .7), .006, SEIL, 3); fertig(n, "VFlieger")

# ================================================================ Versunkenes Dorf
HAUS_R = 6.0; HAUS = [62, 118, 242, 298]
n = neu(50); K = 40
prof = [(17.5, -.05), (16.2, 1.0), (14.8, 2.2), (13.4, 3.4), (13.0, 3.6), (12.1, 3.6), (11.3, 2.92), (10.6, 2.33), (9.9, 1.74), (9.2, 1.14), (8.6, .64), (8.1, .3), (5.4, .24), (3.4, .15), (1.8, .05), (0.02, .04)]
ph = [U(0, TAU) for _ in range(3)]
def bpt(i, j):
    r, z = prof[j]; w = i / K * 360; a = w / 360 * TAU
    if 1 <= j <= 3: r += .25 * math.sin(5 * a + ph[0]) + .15 * math.sin(9 * a + ph[1] + j)
    return P(w, r, z + (.06 * math.sin(7 * a + j * 2 + ph[2]) if 1 <= j <= 9 and j not in (4, 5) else 0))
for j in range(len(prof) - 1):
    for i in range(K):
        q = [bpt(i, j), bpt((i + 1) % K, j), bpt((i + 1) % K, j + 1), bpt(i, j + 1)]
        c = [MOOS2, MOOS2, MOOS, MOOS, SAND, MOOS, SAND, SCHLICK, ALGE2, SCHLICK, SCHLICK2, SCHLICK, SCHLICK2, SCHLAMM, SCHLAMM][j]
        for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3])): n.tri(*t, hell(c, U(.88, 1.12)))
for i in range(11): brett(n, P(8 + U(-1, 1), 16.8 - i * .36, .42 + i * .31), P(98, 1), P(8, 1), HOCH, (1.5, .34, .16), hell(HOLZ, U(.85, 1.1)))     # Stufen außen
for i in range(11): brett(n, P(8 + U(-1.5, 1.5), 11.9 - i * .36, 3.5 - i * .302), P(98, 1), P(8, 1), HOCH, (1.5, .34, .16), hell(HOLZ2, U(.85, 1.15)))   # Stufen innen
for w in range(34, 350, 19): fels(n, P(w + U(-4, 4), 17.0, .2), U(.4, .85))
for w in range(20, 356, 28): fels(n, P(w + U(-5, 5), 12.7 + U(-.15, .15), 3.6), U(.22, .42))
fertig(n, "DorfBecken")

def haus(n, i, dach):
    b, t, h, f, d = 1.8, 1.55, 2.0, 3.15, .12           # halbe Breite, halbe Tiefe, Wandhöhe, First, Dicke
    def wand(x0, y0, x1, y1, z0, z1):
        m = Vector(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)); l = Vector((x1 - x0, y1 - y0, 0))
        k = max(1, round((z1 - z0) / .5))
        for q in range(k): brett(n, (m.x, m.y, z0 + (q + .5) * (z1 - z0) / k), l, l.cross(HOCH), HOCH, (l.length, 2 * d, (z1 - z0) / k), hell(ALGE if z0 + q * .5 < .4 else (WAND if (q + i) % 2 else WAND2), U(.9, 1.08)))
    wand(-b, t, -.62, t, 0, h); wand(.62, t, b, t, 0, h); wand(-.62, t, .62, t, 1.8, h)
    wand(-b, -t, b, -t, 0, h)
    for sg in (-1, 1): wand(sg * b, -t, sg * b, -.45, 0, h); wand(sg * b, .45, sg * b, t, 0, h); wand(sg * b, -.45, sg * b, .45, 0, .85); wand(sg * b, -.45, sg * b, .45, 1.6, h)
    for sg in (-1, 1): n.tri((-b, sg * t, h), (b, sg * t, h), (0, sg * t, f), WAND); n.tri((-b, sg * (t - .15), h), (b, sg * (t - .15), h), (0, sg * (t - .15), f), WAND2)
    for sg in (-1, 1):
        for a in range(4):
            for c in range(5):
                if (a * 5 + c + i * 3) % 13 == 4: continue        # fehlende Ziegel
                u = (a + .5) / 4; m = Vector((sg * (b + .22) * (1 - u), -t - .2 + (c + .5) * (2 * t + .4) / 5, h - .16 + (f - h + .3) * u))
                brett(n, m, (sg * (b + .22), 0, -(f - h + .3)), Y, (sg * (f - h + .3), 0, b + .22), (.62, (2 * t + .4) / 5 - .02, .1), hell(ALGE if (a + c * 2 + i) % 7 == 0 else dach, U(.82, 1.12)))
    stange(n, (0, -t - .3, f + .12), (0, t + .3, f + .12), .09, HOLZ2)
    for sg in (-1, 1): stange(n, (sg * .68, t + .1, 0), (sg * .68, t + .1, 1.85), .08, HOLZ2, 5)
    brett(n, (0, t + .1, 1.88), X, Y, HOCH, (1.6, .16, .14), HOLZ2); brett(n, (0, 0, .03), X, Y, HOCH, (2 * b - .2, 2 * t - .2, .06), SCHLICK)
    brett(n, (-.95, t + .42, .85), (.75, .65, 0), (-.65, .75, 0), HOCH, (.95, .08, 1.7), HOLZ)                       # offene Tür
    for sg in (-1, 1):                                                                                             # Seegras an den Ecken
        for k in range(4): n.blatt((sg * (b + .15), t - .3 - k * .8, 0), (sg * .3, U(-.3, .3), 1), U(.7, 1.3), .14, hell(ALGE, U(.8, 1.2)), .2, .4, 2)
    # Einrichtung (hinten -t). Dinge zum Finden liegen auf den Tischen, Höhe 0.72 minus Boden 0.24
    if i == 0:                                              # Bäckerei: Ofen, Steinbrote
        n.kugel((-.95, -.9, .3), .62, 9, 4, STEIN, .3, 1, 1.2); kiste(n, (-.95, -.42, .45), (.4, .3, .4), DUNKEL)
        for k in range(4): n.klump((.2 + k * .3, -1.2, .55), .13, SAND, .7)
        brett(n, (.65, -1.2, .42), X, Y, HOCH, (1.4, .5, .08), HOLZ)
    if i == 1:                                              # Uhrmacher
        for k, z in ((-1.0, 1.2), (-.2, 1.35), (.7, 1.15)): n.loft([n.ring((k, -1.42, z), .26, 9, 0, Y), n.ring((k, -1.36, z), .26, 9, 0, Y)], HOLZ2); n.loft([n.ring((k, -1.35, z), .2, 9, 0, Y), n.ring((k, -1.34, z), .01, 9, 0, Y)], CREME, False); stange(n, (k, -1.32, z), (k + .12, -1.32, z), .015, DUNKEL, 4); stange(n, (k, -1.32, z), (k + .03, -1.32, z - .08), .015, DUNKEL, 4)
    if i == 2:                                              # Schule: Tafel und Bank
        brett(n, (0, -1.4, 1.2), X, Y, HOCH, (1.9, .06, .9), lin('2e4a3a')); [stange(n, (-.7 + k * .35, -1.35, 1.3 - .1 * (k % 2)), (-.5 + k * .35, -1.35, 1.35), .015, WEISS, 4) for k in range(5)]
        n.loft([n.ring((.5, -1.34, 1.0), .13, 7, 0, Y), n.ring((.5, -1.33, 1.0), .1, 7, 0, Y)], WEISS, False); brett(n, (-.7, -.2, .3), X, Y, HOCH, (1.2, .3, .08), HOLZ)
    if i == 3:                                              # Wohnhaus: Bett, darin schläft ein Fisch
        kiste(n, (.95, -.6, .25), (1.2, 1.6, .3), HOLZ); kiste(n, (.95, -.75, .45), (1.1, 1.2, .14), BLAU); n.klump((.95, .0, .5), .25, WEISS, .5)
        n.klump((.95, -.05, .62), .18, TUERK, .9); n.tri((.95, -.3, .62), (1.12, -.5, .7), (.8, -.5, .7), TUERK); n.kugel((1.06, .06, .7), .04, 6, 3, WEISS)
    s = 1 if i in (0, 2) else -1                           # Tisch, auf dem das Fundstück liegt (nach außen = -Y)
    q = [(.95, -.85), (-.9, -.8), (.95, -.7), (-.95, -.85)][i]
    kiste(n, (-q[0] if 1 else 0, q[1], .42), (.6, .5, .1), HELLH); stange(n, (-q[0], q[1], 0), (-q[0], q[1], .4), .1, HOLZ2)

n = neu(51)
for i, w in enumerate(HAUS): setze(n, lambda k, i=i: haus(k, i, (DACH, SCHIEFER, DACH2, SCHIEFER)[i]), P(w, HAUS_R, .24), w + 180)
def turm(n):                                                # Kirchturm mit offener Glockenstube, Tür vorne
    b = 1.25
    for z in range(9):
        for s in range(4):
            r = Matrix.Rotation(s * math.pi / 2, 3, 'Z')
            for k in range(3):
                if s == 0 and k == 1 and z < 4: continue
                if 7.3 > z > 5.9 + .1 and k == 1: continue
                brett(n, r @ Vector((-b + .42 + k * .84, b, .23 + z * .46)), r @ X, r @ Y, HOCH, (.84, .24, .46), hell(ALGE if z < 1 else (ALGE2 if (z * 3 + k + s) % 8 == 0 else (STEIN if (z + k) % 2 else STEIN2)), U(.9, 1.1)))
    for s in range(4): r = Matrix.Rotation(s * math.pi / 2, 3, 'Z'); brett(n, r @ Vector((0, b + .12, 4.2)), r @ X, r @ Y, HOCH, (2.9, .3, .16), HOLZ2)
    for sx in (-1, 1):
        for sy in (-1, 1): stange(n, (sx * 1.15, sy * 1.15, 4.2), (sx * 1.15, sy * 1.15, 5.2), .13, HOLZ2)
    for s in range(4):
        a, c = [Vector((math.cos(s * TAU / 4 + TAU / 8 + e) * 2.1, math.sin(s * TAU / 4 + TAU / 8 + e) * 2.1, 5.1)) for e in (0, TAU / 4)]; sp = Vector((0, 0, 7.4))
        for q in range(4):
            u0, u1 = q / 4, (q + 1) / 4; n.viereck(a.lerp(sp, u0), c.lerp(sp, u0), c.lerp(sp, u1), a.lerp(sp, u1), hell(DACH if (q + s) % 2 else DACH2, U(.92, 1.08)))
        n.tri(a, c, (0, 0, 5.1), HOLZ2)
    stange(n, (0, 0, 7.3), (0, 0, 8.0), .04, EISEN); n.klump((0, 0, 8.12), .17, GOLD, .7, .03); n.tri((-.12, 0, 8.12), (-.42, 0, 8.3), (-.42, 0, 7.95), GOLD); n.tri((0, 0, 8.2), (.12, 0, 8.42), (-.12, 0, 8.36), GOLD); n.tri((.3, 0, 8.12), (.12, 0, 8.2), (.12, 0, 8.04), GOLD)
    brett(n, (0, 0, .03), X, Y, HOCH, (2.3, 2.3, .06), SCHLICK); stange(n, (0, -.1, .7), (0, -.1, 4.5), .025, SEIL, 5); n.klump((0, -.1, .72), .08, SEIL)
    for sg in (-1, 1): stange(n, (sg * .48, b + .1, 0), (sg * .48, b + .1, 1.85), .08, HOLZ2, 5)
    n.tri((-.6, b + .14, 1.84), (.6, b + .14, 1.84), (0, b + .14, 2.3), HOLZ2)
setze(n, turm, P(180, HAUS_R, .24), 0)
for z in range(2):                                          # Brunnen in der Mitte, darin wohnt der Bürgermeister
    for i in range(14): brett(n, P(i * 360 / 14 + z * 13, 1.55, .3 + z * .32), P(i * 360 / 14 + z * 13 + 90, 1), P(i * 360 / 14 + z * 13, 1), HOCH, (.7, .32, .32), hell(STEIN if (i + z) % 3 else STEIN2, U(.92, 1.1)))
n.loft([n.ring((0, 0, .62), 1.78, 14), n.ring((0, 0, .74), 1.78, 14), n.ring((0, 0, .74), 1.32, 14), n.ring((0, 0, .5), 1.32, 14)], bunt(STEIN), False)
fertig(n, "DorfHaeuser")
n = neu(52)                                                 # Kleinkram ohne Kollision
scheibe(n, (0, 0, .6), 1.36, 14, lin('4a9fb0'))
for w in (32, 90, 148, 212, 270, 328):                       # Laternen
    p = P(w, 4.3, .1); stange(n, p, p + HOCH * 1.75, .06, EISEN, 6); n.loft([n.ring(p + HOCH * 1.75, .13, 6), n.ring(p + HOCH * 2.05, .16, 6)], hell(CREME, .7)); n.loft([n.ring(p + HOCH * 2.05, .22, 6), n.ring(p + HOCH * 2.25, .02, 6)], EISEN)
for i in range(46):
    w = i * 137.5 % 360; r = 2.6 + 5.4 * ((i * .618) % 1)
    if any(abs((w - h + 180) % 360 - 180) < 24 and r > 4.0 for h in HAUS + [180]) or 355 < w or w < 18: continue
    for k in range(3): n.blatt(P(w + k * 2, r, .1), (U(-.4, .4), U(-.4, .4), 1), U(.4, 1.1), .12, hell(ALGE if i % 2 else ALGE2, U(.8, 1.25)), .2, .5, 2)
for w, r in ((22, 7.0), (150, 7.6), (205, 7.5), (333, 7.4)): p = P(w, r, .3); n.rohr([p, p + Vector((.0, 0, .7))], [.3, .3], 9, bunt(HOLZ)); [n.rohr([p + HOCH * z, p + HOCH * (z + .06)], [.32, .32], 9, EISEN) for z in (.15, .5)]
p = P(345, 5.0, .3)                                          # Karren mit gebrochenem Rad
brett(n, p + HOCH * .4, (1, .3, .15), (-.3, 1, 0), HOCH, (1.5, .9, .1), HOLZ); [n.rohr([p + Vector((sx, .55, .3)), p + Vector((sx, .63, .3))], [.36, .36], 10, HOLZ2) for sx in (-.4,)]; stange(n, p + Vector((.7, .3, .5)), p + Vector((1.6, .5, .15)), .05, HOLZ2)
g = P(30, 7.6, .45); stange(n, g, g + Vector((.8, .2, 0)), .03, WEISS, 5); [stange(n, g + Vector((.1 + k * .15, .03 * k, -.16)), g + Vector((.1 + k * .15, .03 * k, .16)), .018, WEISS, 4) for k in range(5)]; n.klump(g, .13, WEISS)   # Fischgräte
p = P(16, 12.75, 3.6); stange(n, p, p + HOCH * 1.8, .08, HOLZ2); brett(n, p + Vector((0, .05, 1.32)), X, Y, HOCH, (1.7, .08, .75), HELLH)       # Schild
p = P(350, 12.0, 3.3); stange(n, P(350, 8.6, .4), P(350, 8.6, 4.2), .09, WEISS); [brett(n, P(350, 8.6, .7 + k * .5), X, Y, HOCH, (.22, .22, .16), ROT) for k in range(7)]   # Pegel-Latte
for i in range(8): brett(n, P(300, 12.4 - i * .32, 3.72), P(30, 1), P(300, 1), HOCH, (1.1, .28, .08), hell(HOLZ, U(.85, 1.1)))                 # Steg
for r in (10.2, 11.4): [stange(n, P(300, r) + P(30, sg * .5) + HOCH * (1.2), P(300, r) + P(30, sg * .5) + HOCH * 4.1, .08, HOLZ2) for sg in (-1, 1)]
for w in range(24, 340, 13):
    for k in range(3): n.blatt(P(w + k * 1.5, 11.75, 3.2), (U(-.2, .2), U(-.2, .2), 1), U(.7, 1.2), .07, hell(LAUB, U(.8, 1.2)), .2, .2, 2)      # Schilf
fertig(n, "DorfKram")
n = neu(53); scheibe(n, (0, 0, 0), 12.3, 32, lin('3f93b8')); fertig(n, "DorfWasser")
n = neu(54)                                                 # erleuchtete Fenster, Laternen
for w in HAUS:
    def fen(k):
        for sg in (-1, 1): brett(k, (sg * 1.8, 0, 1.22), Y, X, HOCH, (.86, .05, .72), GWARM)
        for sg in (-1, 1): brett(k, (sg * 1.24, 1.72, 1.2), X, Y, HOCH, (.55, .06, .55), GWARM); brett(k, (sg * 1.24, 1.76, 1.2), X, Y, HOCH, (.05, .06, .6), HOLZ2)
    setze(n, fen, P(w, HAUS_R, .24), w + 180)
for w in (32, 90, 148, 212, 270, 328): p = P(w, 4.3, .1); n.loft([n.ring(p + HOCH * 1.74, .15, 6), n.ring(p + HOCH * 2.06, .18, 6)], GWARM)
fertig(n, "DorfFenster")
n = neu(55)
for w in HAUS + [180]:
    for k in range(5): q = P(w, HAUS_R) + Vector((U(-1.3, 1.3), U(-1.3, 1.3), 0)); scheibe(n, q, U(.12, .32), 7, GWARM)
fertig(n, "DorfSchimmer")
n = neu(56); n.loft([[(-.35, -1.4, 0), (.35, -1.4, 0), (.35, 1.0, 0), (0, 1.5, .1), (-.35, 1.0, 0)], [(-.6, -1.55, .5), (.6, -1.55, .5), (.6, 1.1, .5), (0, 1.9, .65), (-.6, 1.1, .5)]], lambda p: hell(HOLZ, U(.85, 1.1)), False)
[brett(n, (0, y, .38), X, Y, HOCH, (1.05, .3, .07), HELLH) for y in (-.8, .3)]; n.loft([[(-.35, -1.4, .03), (.35, -1.4, .03), (.35, 1.0, .03), (-.35, 1.0, .03)], [(-.3, -1.3, .04), (.3, -1.3, .04), (.3, .9, .04), (-.3, .9, .04)]], HOLZ2); stange(n, (.5, -.9, .5), (.75, 1.1, .56), .04, HOLZ2); fertig(n, "Kahn")
n = neu(57)                                                 # Bürgermeister Wels: Kopf, Barteln, Hut, Amtskette
GRAU = lin('5f7a78'); BAUCH = lin('d9d2b0')
n.loft([n.ring((0, -.05, -.5), .5, 12), n.ring((0, 0, .1), .62, 12), n.ring((0, .05, .5), .58, 12), n.ring((0, .02, .82), .36, 12), n.ring((0, 0, .95), .1, 12)], lambda p: hell(BAUCH if p.y > .3 and p.z < .3 else GRAU, U(.92, 1.08)))
n.loft([n.ring((0, .42, .34), lambda i: .46 if i % 6 < 3 else .42, 12, 0, (0, .5, 1)), n.ring((0, .5, .42), .3, 12, 0, (0, .5, 1))], lin('c98f7a'))
n.rohr([(-.4, .5, .33), (0, .72, .27), (.4, .5, .33)], [.03, .035, .03], 5, DUNKEL)
for sg in (-1, 1):
    n.kugel((sg * .3, .42, .72), .12, 9, 5, WEISS); n.kugel((sg * .32, .53, .73), .06, 7, 4, DUNKEL); n.rohr([(sg * .32, .55, .42), (sg * .75, .75, .5), (sg * 1.0, .6, .2)], [.04, .03, .01], 5, GRAU)
    n.rohr([(sg * .15, .64, .28), (sg * .22, .8, .1), (sg * .2, .78, -.1)], [.025, .02, .008], 4, GRAU); n.tri((sg * .55, 0, .3), (sg * .95, -.1, .5), (sg * .9, 0, 0), hell(GRAU, .85))
for i in range(11): a = -1.2 + i * .24; n.klump((math.sin(a) * .62, .06 + math.cos(a) * .6, .02 - .1 * math.cos(a)), .07, hell(GOLD, U(.95, 1.2)), .6, .04)
n.kugel((0, .74, -.14), .11, 8, 4, GOLD); n.loft([n.ring((0, -.05, .9), .46, 12), n.ring((0, -.05, .95), .46, 12)], SCHWARZ); n.loft([n.ring((0, -.05, .95), .28, 12), n.ring((0, -.07, 1.4), .3, 12)], SCHWARZ); n.loft([n.ring((0, -.05, .97), .295, 12), n.ring((0, -.055, 1.07), .295, 12)], ROT, False)
fertig(n, "Wels")
n = neu(58); n.loft([n.ring((0, 0, -.75), .42, 10), n.ring((0, 0, -.6), .32, 10), n.ring((0, 0, -.25), .24, 10), n.ring((0, 0, -.05), .08, 10)], lambda p: hell(GOLD, U(.85, 1.05))); n.klump((0, 0, -.75), .1, EISEN); stange(n, (-1.1, 0, 0), (1.1, 0, 0), .06, HOLZ2); fertig(n, "DorfGlocke")
n = neu(59); n.klump((0, 0, .09), .17, GOLD, .5, .03); n.tri((-.14, 0, .09), (-.33, .1, .09), (-.33, -.1, .09), GOLD); n.kugel((.09, .06, .15), .025, 5, 3, DUNKEL); fertig(n, "DFund0")
n = neu(60); n.loft([n.ring((0, 0, .02), .15, 12), n.ring((0, 0, .08), .15, 12)], GOLD); scheibe(n, (0, 0, .085), .12, 12, WEISS); stange(n, (0, 0, .1), (0, .09, .1), .01, DUNKEL, 4); stange(n, (0, 0, .1), (.06, 0, .1), .01, DUNKEL, 4); n.rohr([(0, .15, .05), (.1, .25, .03), (.02, .33, .03), (.14, .4, .03)], [.015] * 4, 4, GOLD); fertig(n, "DFund1")
n = neu(61); brett(n, (0, 0, .04), X, Y, HOCH, (.32, .42, .05), BLAU); brett(n, (.01, 0, .075), X, Y, HOCH, (.3, .4, .02), PAPIER); brett(n, (0, 0, .09), X, Y, HOCH, (.32, .42, .015), BLAU); brett(n, (0, .06, .1), X, Y, HOCH, (.2, .1, .01), CREME); fertig(n, "DFund2")
n = neu(62); n.loft([n.ring((0, 0, 0), .16, 8), n.ring((0, 0, .24), .06, 8)], ROSA); n.kugel((0, 0, .33), .09, 8, 5, CREME); [n.kugel((sg * .035, .08, .35), .014, 5, 3, DUNKEL) for sg in (-1, 1)]; [n.blatt((U(-.05, .05), -.02, .4), (U(-1, 1), U(-1, .3), .2), .26, .05, hell(ALGE, U(.8, 1.3)), .2, 1.6, 2) for i in range(9)]; [stange(n, (sg * .05, 0, .2), (sg * .17, .04, .13), .02, CREME, 5) for sg in (-1, 1)]; fertig(n, "DFund3")
n = neu(63); brett(n, (0, 0, .22), X, (0, 1, .25), (0, -.25, 1), (.62, .05, .34), GOLD); brett(n, (0, .03, .23), X, (0, 1, .25), (0, -.25, 1), (.56, .03, .28), CREME); [brett(n, (-.18 + k * .09, .055, .24), X, (0, 1, .25), (0, -.25, 1), (.05, .01, .12), DUNKEL) for k in range(5)]; fertig(n, "DFund4")
for k, name in ((0, "Muschel"), (1, "MuschelOben")):
    n = neu(64 + k)
    for i in range(9):
        a, b_ = math.radians(-70 + i * 15.5), math.radians(-70 + (i + 1) * 15.5); c = hell(lin('e6b8a2') if i % 2 else lin('f3dcc8'), 1)
        n.tri((0, -.14, .03 * k), (math.sin(a) * .26, -.14 + math.cos(a) * .32, .03 + .02 * k), (math.sin(b_) * .26, -.14 + math.cos(b_) * .32, .03 + .02 * k), hell(c, .8)); m = (math.sin((a + b_) / 2) * .16, -.14 + math.cos((a + b_) / 2) * .2, .14 if k else -.03)
        n.tri((0, -.14, .03 * k), m, (math.sin(a) * .26, -.14 + math.cos(a) * .32, .03 + .02 * k), c); n.tri((0, -.14, .03 * k), (math.sin(b_) * .26, -.14 + math.cos(b_) * .32, .03 + .02 * k), m, c); n.tri(m, (math.sin(b_) * .26, -.14 + math.cos(b_) * .32, .03 + .02 * k), (math.sin(a) * .26, -.14 + math.cos(a) * .32, .03 + .02 * k), c)
    if k == 0: n.kugel((0, .02, .06), .05, 8, 5, glut(lin('fff4e0')))
    if k == 1: n.v = [v + Vector((0, .14, 0)) for v in n.v]          # dreht sich hinten am Scharnier
    fertig(n, name)

# ================================================================ Der Wald von unten: Tor
n = neu(80)
# Riesiger alter Stumpf, dessen Wurzeln wie Beine stehen; dazwischen geht es hinab
for i, w in enumerate((38, 72, 112, 150, 188, 226, 262, 300, 330)):
    r = 5.6 + U(-.3, .7)
    n.rohr([P(w * .55 + 80, .9, 5.6), P(w, 2.1, 4.9), P(w, 3.3, 3.5), P(w + U(-5, 5), 4.4, 1.6), P(w + U(-7, 7), r, -.1)], [1.15, .95, .72, .55, .3], 8, bunt(WURZ if i % 2 else WURZ2))
    n.klump(P(w, 2.9, 4.5), U(.5, .8), bunt(MOOS), .5)
    for k in range(2): e = P(w + U(-14, 14), r - .6 + k * .5, .0); n.rohr([P(w, 4.0, 2.0), e + HOCH * .5, e], [.24, .17, .08], 6, bunt(WURZ2))
n.rohr([(0, -.4, 4.4), (.1, -.5, 6.2), (0, -.6, 8.0)], [2.5, 2.1, 1.85], 12, bunt(WURZ)); scheibe(n, (0, -.6, 8.02), 1.8, 12, HELLH); scheibe(n, (0, -.6, 8.04), 1.1, 12, RING); scheibe(n, (0, -.6, 8.06), .9, 12, HELLH)
for i in range(7): krone(n, P(i * 51, 1.6, 8.2) + Vector((0, -.6, 0)), .7, 4)
# Erdhügel hinten, Loch nach vorne offen mit Stufen
for w in range(75, 290, 16):
    for r, z, g in ((2.6, .5, 1.0), (3.2, .2, .8), (2.2, 1.5, .8)): n.klump(P(w, r, z), g, lambda nn, p, k=U(.88, 1.1): hell(MOOS2 if nn.z > .5 else ERDE, k), .85)
n.loft([n.ring((0, .1, .02), lambda i: 1.75, 14), n.ring((0, .1, .03), .02, 14)], hell(DUNKEL, .6), False)
for i in range(4): fels(n, P((-42, 42, -58, 58)[i], 2.3 + .4 * (i > 1), .15), .55)
for i in range(6): pilz(n, P(-30 + i * 12 if i != 2 else 60, 3.4 + .3 * (i % 2)), U(.25, .5), U(.18, .28), GTUERK if i % 2 else GLILA)
fertig(n, "WurzelTor")
n = neu(81)
for a, z, c in ((1.7, .05, lin('1f6e5e')), (1.35, .07, lin('2f9e84')), (.95, .09, lin('4ff0c8'))): scheibe(n, (0, .1, z), a, 14, glut(c))
for i, w in enumerate((38, 72, 300, 330)): n.rohr([P(w - 6, 2.0, 4.3), P(w - 5, 3.0, 3.2), P(w - 4, 3.95, 1.6), P(w - 4, 4.7, .4)], [.05, .05, .045, .02], 4, GTUERK if i % 2 else GLILA)
fertig(n, "WurzelTorGlut")

# ================================================================ Gang (Godot z = -Blender y): pfad(t) wie in verb_wurzel.gd
def pfad(t): return Vector((5.5 * math.sin(t * TAU), -(-32 + 64 * t), 0))
def quer(t): v = pfad(t + .01) - pfad(t - .01); vx, vz = v.x, -v.y; q = Vector((vz, vx, 0)); return q.normalized()    # Godot (vz, 0, -vx) -> Blender (vz, vx)
def halb(t): return 3.1 + 5.2 * math.exp(-((t - .5) / .085) ** 2)
HOEHLE = lin('9a7f70'); HOEHLE2 = lin('75625f'); WURZ = lin('94704f'); WURZ2 = lin('74553f')
n = neu(90); S = 64; R = 16
def gp(s, i):
    t = s / S; tt = min(max(t, -.02), 1.02); a = math.pi * i / R; h = halb(tt); hoch = 3.7 + 2.6 * math.exp(-((tt - .5) / .1) ** 2)
    k = 1 + .07 * math.sin(s * 1.9 + i * 2.3) + .05 * math.sin(s * .7 - i * 1.3)
    return pfad(tt) + quer(tt) * math.cos(a) * h * (k if 0 < i < R else 1) + HOCH * (math.sin(a) ** .7 * hoch * k if 0 < i < R else 0)
for s in range(-1, S + 1):
    for i in range(R): n.viereck(gp(s, i), gp(s, i + 1), gp(s + 1, i + 1), gp(s + 1, i), hell((HOEHLE, HOEHLE2, lin('8a6a50'))[(s * 2 + i * 3) % 3 if (s + i) % 5 else 1], U(.85, 1.15)))
    t0, t1 = [min(max(x / S, -.02), 1.02) for x in (s, s + 1)]
    for j in range(6):
        a, b_ = [(-1 + 2 * (j + q) / 6) for q in (0, 1)]
        n.viereck(pfad(t0) + quer(t0) * a * halb(t0), pfad(t0) + quer(t0) * b_ * halb(t0), pfad(t1) + quer(t1) * b_ * halb(t1), pfad(t1) + quer(t1) * a * halb(t1), hell((ERDE2 if j in (2, 3) else (MOOS2 if (s + j) % 4 == 0 else ERDE)), U(.82, 1.08)))
for t, sg in ((-.02, 1), (1.02, -1)):
    for i in range(R): n.tri(pfad(t) + HOCH * 1.2, gp(t * S, i), gp(t * S, i + 1), hell(HOEHLE, U(.85, 1.1)))
for s in range(0, S, 3):                                    # Wurzelbögen quer über die Decke, an den Wänden hinunter
    t = s / S; o = [pfad(t + .006 * math.sin(i)) + quer(t) * math.cos(math.pi * i / 10) * halb(t) * .97 + HOCH * (math.sin(math.pi * i / 10) ** .7 * (3.62 + 2.6 * math.exp(-((t - .5) / .1) ** 2)) + .02) for i in range(11)]
    n.rohr(o, [U(.13, .3) * (1 if i in (0, 10) else .8) for i in range(11)], 6, bunt(WURZ if s % 2 else WURZ2))
for i in range(60):                                         # hängende Haarwurzeln
    t = (i + .5) / 60; q = quer(t) * U(-.7, .7) * halb(t); z = 3.5 + 2.4 * math.exp(-((t - .5) / .1) ** 2); p = pfad(t) + q + HOCH * z; l = U(.5, 1.0) + (1.2 if .42 < t < .58 else 0)
    n.rohr([p, p + Vector((U(-.1, .1), U(-.1, .1), -l * .5)), p + Vector((U(-.2, .2), U(-.2, .2), -l))], [.06, .04, .01], 4, WURZ)
fertig(n, "Gang")
n = neu(91)                                                  # leuchtende Adern in den Wänden, Käferchen an der Decke
for i in range(26):
    t = .03 + i * .0365; sg = 1 if i % 2 else -1
    if t > .98: break
    wd = lambda tt, g: pfad(tt) + quer(tt) * sg * math.cos(math.radians(g)) * halb(tt) * .955 + HOCH * math.sin(math.radians(g)) ** .7 * (3.7 + 2.6 * math.exp(-((tt - .5) / .1) ** 2)) * .955; pts = [wd(t + .007 * math.sin(k * 1.1 + i), 3 + k * 9) for k in range(8)]
    n.rohr(pts, [.05, .06, .055, .05, .045, .04, .03, .01], 4, (GTUERK, GLILA, GTUERK, GWARM)[i % 4])
for i in range(90):
    t = U(.02, .98); a = U(.35, math.pi - .35); z = 3.45 + 2.4 * math.exp(-((t - .5) / .1) ** 2); n.klump(pfad(t) + quer(t) * math.cos(a) * halb(t) * .9 + HOCH * math.sin(a) ** .7 * z * .96, U(.03, .06), (GTUERK, GLILA, GWARM)[i % 3])
fertig(n, "GangGlut")
n = neu(92)                                                  # Pilze, Farne, Schneckenhäuser am Rand
for i in range(70):
    t = U(.03, .97); sg = random.choice((-1, 1)); q = halb(t) * U(.76, .92)
    if any(abs(t - k) < .025 for k in (.27, .73)) or (abs(t - .5) < .03 and sg < 0) or any(abs(t - k) < .02 for k in (.1, .2, .34, .66, .8, .9)): continue
    p = pfad(t) + quer(t) * sg * q
    if i % 4 == 3: farn(n, p, U(.4, .7), lin('3f9a7a'))
    else:
        for k in range(3): pilz(n, p + Vector((U(-.25, .25), U(-.25, .25), 0)), U(.2, .75), U(.12, .34), (GTUERK, GLILA, GROSA)[(i + k // 2) % 3], lin('d8d2c4'))
fertig(n, "GangPilze")
n = neu(93)                                                  # Leiter aus Wurzeln, oben Tageslicht. Rückwand hinten (-Y)
for sg in (-1, 1): n.rohr([(sg * .45, -.6, 0), (sg * .4, -.7, 1.6), (sg * .35, -.6, 3.4)], [.1, .08, .07], 6, WURZ)
for i in range(8): n.rohr([(-.42, -.62, .4 + i * .4), (0, -.56, .36 + i * .4), (.42, -.62, .4 + i * .4)], [.05, .045, .05], 5, HOLZ)
scheibe(n, (0, -.2, 3.3), .75, 12, glut(lin('eafbd8'))); fertig(n, "GangLeiter")
n = neu(94)                                                  # Wurzel eines Baums, von der Decke bis in den Boden, mit leuchtenden Adern
n.rohr([(0, 0, 3.9), (.08, .05, 2.8), (-.06, 0, 1.5), (0, 0, .5), (0, 0, -.05)], [.5, .36, .32, .4, .7], 10, bunt(WURZ))
for i in range(5): n.rohr([P(i * 72, .4, .7), P(i * 72 + 8, .85, .25), P(i * 72 + 14, 1.35, -.03)], [.15, .11, .04], 5, bunt(WURZ2)); n.rohr([P(i * 72 + 30, .4, 3.0), P(i * 72 + 34, .8, 3.5), P(i * 72 + 38, 1.2, 3.8)], [.14, .11, .08], 5, bunt(WURZ2))
for i in range(4): n.rohr([P(i * 90 + z * 40, (.45 if z < .7 else .36 if z < 2.4 else .43) + .015, z) for z in (.3, .8, 1.4, 2.0, 2.6, 3.2)], [.02, .03, .03, .03, .03, .02], 4, GTUERK)
fertig(n, "Wurzelstamm")
n = neu(95); n.kugel((0, 0, 0), .13, 8, 5, glut(lin('8affdc'))); fertig(n, "Saft")
n = neu(96); n.rohr([(0, 0, 0), (0, 0, 1.0), (0, 0, 1.55)], [.4, .28, .34], 10, bunt(HOLZ)); n.rohr([(0, -.1, 1.5), (0, -.5, 2.2), (0, -.9, 3.6)], [.16, .14, .14], 7, lin('b0713a')); [n.rohr([(0, 0, z), (0, 0, z + .08)], [.42 - z * .1, .42 - z * .1], 10, EISEN) for z in (.15, .75)]; stange(n, (0, 0, 1.25), (0, .5, 1.25), .07, EISEN); n.rohr([(.2, 0, .5), (.5, .1, .4), (.55, .1, .1)], [.08, .08, .09], 6, lin('b0713a')); fertig(n, "PumpFuss")
n = neu(97)                                                  # Rad steht quer zur Y-Achse
n.rohr([(.52 * math.cos(i / 16 * TAU), .08, .52 * math.sin(i / 16 * TAU)) for i in range(17)], [.055] * 17, 6, ROT); [stange(n, (0, .08, 0), (.5 * math.cos(i / 5 * TAU), .08, .5 * math.sin(i / 5 * TAU)), .035, HOLZ, 5) for i in range(5)]; n.kugel((0, .1, 0), .1, 8, 4, GOLD); stange(n, (.52, .08, 0), (.52, .36, 0), .05, HELLH, 6); fertig(n, "PumpRad")
n = neu(98)                                                  # Sockel: Wurzelschale um das Herz, von oben und unten
for i in range(8): n.rohr([P(i * 45, 1.9, -.05), P(i * 45 + 10, 1.3, .5), P(i * 45 + 24, .95, 1.1), P(i * 45 + 40, 1.0, 1.7)], [.34, .26, .16, .05], 6, bunt(WURZ if i % 2 else WURZ2)); n.rohr([P(i * 45 + 20, 2.4, 6.4), P(i * 45 + 10, 1.4, 5.0), P(i * 45, .9, 4.2), P(i * 45 - 12, 1.1, 3.5)], [.4, .28, .18, .05], 6, bunt(WURZ2 if i % 2 else WURZ))
n.klump((0, 0, .1), 1.3, bunt(MOOS2), .35); fertig(n, "HerzSockel")
n = neu(99)                                                  # Herz: große Knolle mit Lappen, glüht
for i in range(6): a = i / 6 * TAU; n.klump((.42 * math.cos(a), .42 * math.sin(a), .05 * (i % 2)), .62, (GROSA, glut(lin('ff9a5c')))[i % 2], 1.25, .06)
n.klump((0, 0, -.7), .4, glut(lin('e0503f')), 1.1, .08); n.klump((0, 0, .75), .4, glut(lin('ffc861')), 1.0, .08); [n.rohr([P(i * 90, .62, .5), P(i * 90 + 25, .8, 0), P(i * 90 + 40, .58, -.6)], [.07, .08, .04], 5, WURZ) for i in range(4)]; fertig(n, "Herz")
n = neu(100)
for i in range(12): a = i * 30; n.rohr([P(a, 1.5, .06), P(a + 6, 3.2, .05), P(a - 4, 5.2, .05), P(a + 3, 7.0, .06)], [.09, .07, .05, .02], 4, (GROSA, GWARM)[i % 2])
fertig(n, "HerzStrahlen")
n = neu(101)                                                 # Wurzelwicht: Rübe mit Blattschopf und Eimer voll Licht
C = lin('c9906a'); n.loft([n.ring((0, 0, .12), .14, 9), n.ring((0, 0, .3), .25, 9), n.ring((0, 0, .5), .24, 9), n.ring((0, 0, .66), .1, 9)], bunt(C)); n.klump((0, .24, .4), .05, hell(C, 1.15))
for sg in (-1, 1): n.kugel((sg * .1, .21, .48), .055, 7, 4, WEISS); n.kugel((sg * .1, .255, .48), .028, 6, 3, DUNKEL); n.rohr([(sg * .1, 0, .14), (sg * .11, .03, .0)], [.05, .06], 5, WURZ); n.rohr([(sg * .23, .03, .38), (sg * .3, .18, .3)], [.035, .035], 5, C)
n.rohr([(-.07, .245, .33), (0, .255, .3), (.07, .245, .33)], [.012] * 3, 4, DUNKEL)
for i in range(6): a = i / 6 * TAU; n.blatt((0, 0, .64), (math.cos(a) * .5, math.sin(a) * .5, 1), .38, .13, hell(LAUB, U(.85, 1.2)), .25, .8, 2)
n.loft([n.ring((0, .3, .16), .11, 8), n.ring((0, .3, .34), .15, 8)], HOLZ, False); scheibe(n, (0, .3, .31), .13, 8, GTUERK); n.rohr([(-.15, .3, .33), (0, .3, .46), (.15, .3, .33)], [.012] * 3, 4, EISEN); fertig(n, "Wicht")

# ================================================================ Labyrinth
FELD = 2.7; HALB = 12.15
for v in range(2):
    n = neu(120 + v); L = FELD / 2 + .2                         # Heckenstück entlang X, oben rund geschnitten, kleine Blüten
    ql = [(-.34, 0), (-.4, .9), (-.38, 1.9), (-.2, 2.45), (.2, 2.45), (.38, 1.9), (.4, .9), (.34, 0)]
    xs = [-L + i * 2 * L / 5 for i in range(6)]
    o = {(i, j): Vector((x + (U(-.08, .08) if 0 < i < 5 else 0), q[0] * U(.9, 1.12), q[1] * U(.96, 1.04))) for i, x in enumerate(xs) for j, q in enumerate(ql)}
    for i in range(5):
        for j in range(7):
            for t in ((o[i, j], o[i + 1, j], o[i + 1, j + 1]), (o[i, j], o[i + 1, j + 1], o[i, j + 1])): n.tri(*t, hell((BLATT_D, BLATT_H, LAUB2)[(i * 2 + j + v) % 3] if j != 3 else BLATT_H, U(.85, 1.15)))
    for i in (0, 5): m = Vector((xs[i], 0, 1.2)); [n.tri(m, o[i, j], o[i, j + 1], BLATT_D) for j in range(7)]
    for i in range(16):
        sg = 1 if i % 2 else -1; z = U(.25, 2.3); n.klump((U(-L + .15, L - .15), sg * (.4 if z < 1.9 else .28), z), U(.1, .2), lambda nn, p, k=U(.9, 1.2): hell(BLATT_H if nn.z > 0 else BLATT_D, k), .7)
    for i in range(5): n.klump((U(-L, L), (1 if i % 2 else -1) * .47, U(.8, 2.1)), .055, WEISS if v else ROSA)
    fertig(n, "HeckeStueck%d" % v)
n = neu(122)                                                 # Kiesboden
for i in range(18):
    for j in range(18): x0, y0 = -HALB + i * 1.35, -HALB + j * 1.35; n.viereck((x0, y0, .03), (x0 + 1.35, y0, .03), (x0 + 1.35, y0 + 1.35, .03), (x0, y0 + 1.35, .03), hell(SAND if (i * 7 + j * 3) % 5 else hell(SAND, .86), U(.94, 1.06)))
for i in range(5): n.viereck((-1.3 + U(-.1, .1), HALB + i, .02), (1.3 + U(-.1, .1), HALB + i, .02), (1.2, HALB + i + 1, .02), (-1.2, HALB + i + 1, .02), hell(SAND, U(.92, 1.05)))
for i in range(150): n.klump((U(-HALB, HALB), U(-HALB, HALB), .03), U(.04, .08), bunt(STEIN), .5)
fertig(n, "LabBoden")
n = neu(123)                                                 # Tor: zwei Heckensäulen mit Eulen, Bogen, Schild
for sg in (-1, 1):
    for z in range(5): n.klump((sg * 1.75, HALB + .15, .35 + z * .62), .62, lambda nn, p, k=U(.9, 1.12): hell(BLATT_H if nn.z > .1 else BLATT_D, k), .9, .06)
    k = Vector((sg * 1.75, HALB + .15, 3.55)); n.klump(k, .42, bunt(LAUB2), 1.15, .05); [n.kugel(k + Vector((s * .16, .36, .12)), .12, 8, 4, GOLD) for s in (-1, 1)]; [n.kugel(k + Vector((s * .16, .47, .12)), .05, 6, 3, DUNKEL) for s in (-1, 1)]; n.tri(k + Vector((-.05, .42, 0)), k + Vector((.05, .42, 0)), k + Vector((0, .5, -.13)), HELLH); [n.blatt(k + Vector((s * .25, .1, .3)), (s * .4, 0, 1), .3, .16, LAUB2) for s in (-1, 1)]
for i in range(9): a = math.pi * i / 8; n.klump((1.55 * math.cos(a), HALB + .1, 2.9 + 1.25 * math.sin(a)), .36, lambda nn, p, k=U(.9, 1.12): hell(BLATT_H if nn.z > .1 else BLATT_D, k), .9, .08)
brett(n, (0, HALB + .24, 3.42), X, Y, HOCH, (2.35, .1, .8), HELLH); [stange(n, (s * .9, HALB + .22, 3.8), (s * .9, HALB + .15, 4.1), .02, SEIL, 4) for s in (-1, 1)]; [brett(n, (0, HALB + .25, 3.42 + s * .4), X, Y, HOCH, (2.45, .12, .07), HOLZ2) for s in (-1, 1)]
fertig(n, "LabTor")
n = neu(124)                                                 # Mitte: Pflaster, Laternen, gestapelte Kreuzworträtsel, Teekanne
for r, k, c in ((3.5, 26, STEIN), (2.8, 20, STEIN2), (2.1, 16, STEIN), (1.4, 11, STEIN2), (.7, 6, STEIN)):
    for i in range(k): brett(n, P(i * 360 / k + r * 9, r, .035), P(i * 360 / k + r * 9 + 90, 1), P(i * 360 / k + r * 9, 1), HOCH, (TAU * r / k * .9, .6, .06), hell(c, U(.88, 1.1)))
for w in (35, 145, 215, 325): p = P(w, 3.75 if 1 else 0); stange(n, p, p + HOCH * 2.2, .07, HOLZ2); n.loft([n.ring(p + HOCH * 2.15, .15, 6), n.ring(p + HOCH * 2.5, .19, 6)], GWARM); n.loft([n.ring(p + HOCH * 2.5, .28, 6), n.ring(p + HOCH * 2.75, .03, 6)], ROT)
for k in range(9): brett(n, (-2.3 + U(-.05, .05), -.9 + U(-.05, .05), .1 + k * .07), (1, U(-.3, .3), 0), (U(-.3, .3), 1, 0), HOCH, (.5, .65, .06), (PAPIER, CREME, ROT, PAPIER, BLAU)[k % 5])
fertig(n, "LabMitte")
n = neu(125)                                                 # Ohrensessel, vorne +Y
S1 = lin('9c4b3f'); S2 = lin('7d382f')
kiste(n, (0, .05, .42), (1.5, 1.3, .5), S1); kiste(n, (0, -.55, 1.35), (1.6, .35, 1.9), S1); [kiste(n, (s * .85, .1, .75), (.3, 1.3, .55), S2) for s in (-1, 1)]; [kiste(n, (s * .8, -.35, 1.75), (.22, .6, .95), S2) for s in (-1, 1)]; [stange(n, (sx * .65, sy, 0), (sx * .65, sy, .2), .09, HOLZ2) for sx in (-1, 1) for sy in (-.5, .55)]; n.rohr([(-.8, -.55, 2.3), (0, -.55, 2.45), (.8, -.55, 2.3)], [.17] * 3, 7, S2)
fertig(n, "Sessel")
n = neu(126); n.loft([n.ring((0, 0, .72), .92, 16), n.ring((0, 0, .82), .95, 16)], HELLH); scheibe(n, (0, 0, .821), .7, 16, RING, .64); stange(n, (0, 0, 0), (0, 0, .72), .13, HOLZ2); [n.rohr([(0, 0, .3), P(i * 90 + 45, .35, .12), P(i * 90 + 45, .6, .03)], [.08, .07, .06], 5, HOLZ2) for i in range(4)]
n.kugel((-.62, -.4, .95), .14, 9, 5, BLAU, 0, 1, .85); n.rohr([(-.5, -.35, .95), (-.38, -.3, 1.05)], [.035, .02], 5, BLAU); n.klump((-.62, -.4, 1.09), .035, GOLD); n.loft([n.ring((.66, -.35, .82), .05, 8), n.ring((.66, -.35, .93), .085, 8)], CREME, False); fertig(n, "LabTisch")
n = neu(127)                                                 # Baldrian: Stier in Strickjacke, sitzt. Kopf und Arme eigene Teile
for i, (z, r) in enumerate(((.72, .56), (1.0, .64), (1.35, .66), (1.62, .5))): n.klump((0, -.05, z), r, lambda nn, p, k=U(.93, 1.07): hell(CREME if abs(p.x) < .13 and p.y > .3 else STRICK, k), .75, .05)
for k in range(4): n.kugel((.0, .58 - .02 * k, .85 + k * .22), .04, 6, 3, GOLD)
for s in (-1, 1): n.rohr([(s * .3, .1, .72), (s * .36, .75, .76), (s * .37, .82, .3), (s * .37, .85, .08)], [.25, .22, .17, .17], 8, bunt(FELL2)); n.klump((s * .37, .95, .1), .2, SCHWARZ, .6, .04); n.rohr([(s * .37, .82, .3), (s * .37, .84, .14)], [.21, .24], 8, WEISS)
n.rohr([(-.45, .2, 1.75), (0, .42, 1.62), (.45, .2, 1.75), (.2, -.2, 1.85), (-.2, -.2, 1.85), (-.45, .2, 1.75)], [.13] * 6, 6, bunt(WOLLE)); n.rohr([(.1, .45, 1.55), (.2, .72, 1.1), (.5, .9, .82), (1.0, .75, .4), (1.35, .6, .1)], [.12, .11, .1, .1, .1], 6, lambda p: hell(WOLLE if int(p.z * 9) % 2 else CREME, 1))
fertig(n, "Baldrian")
n = neu(128)                                                 # Kopf, Ursprung am Hals
n.klump((0, 0, .28), .42, bunt(FELL), .95, .05); n.loft([n.ring((0, .25, .2), .3, 10, 0, Y), n.ring((0, .5, .12), .27, 10, 0, Y), n.ring((0, .62, .11), .2, 10, 0, Y)], lin('d8b08e')); [n.kugel((s * .1, .62, .17), .04, 6, 3, DUNKEL) for s in (-1, 1)]
n.rohr([(-.09, .62, .08), (-.07, .7, -.03), (.07, .7, -.03), (.09, .62, .08)], [.02] * 4, 5, GOLD); n.rohr([(-.18, .5, -.08), (0, .57, -.11), (.18, .5, -.08)], [.018] * 3, 4, DUNKEL)
for s in (-1, 1):
    n.kugel((s * .19, .31, .43), .1, 9, 5, WEISS); n.kugel((s * .19, .395, .41), .045, 7, 4, DUNKEL); n.kugel((s * .19, .315, .455), .112, 9, 3, FELL2, .52, 1.0); n.rohr([(s * .3, 0, .55), (s * .62, .0, .66), (s * .72, .05, .95)], [.11, .09, .02], 7, CREME); n.klump((s * .5, -.05, .38), .15, bunt(FELL2), .5, .04)
n.klump((0, .1, .68), .22, bunt(lin('4a2c1e')), .8, .16); n.rohr([(-.3, .4, .43), (-.1, .42, .43), (.1, .42, .43), (.3, .4, .43)], [.012] * 4, 4, GOLD); fertig(n, "BaldrianKopf")
n = neu(129); n.rohr([(0, 0, 0), (.08, .1, -.38), (-.16, .5, -.44)], [.21, .19, .15], 8, lambda p: hell(STRICK, U(.93, 1.07))); n.klump((-.22, .6, -.43), .15, FELL2, .8, .05); stange(n, (-.1, .58, -.42), (-.4, .86, -.18), .018, HELLH, 5); n.klump((-.4, .86, -.18), .04, GOLD); fertig(n, "BaldrianArm")
k_ = n; n = neu(129); n.v = [Vector((-v.x, v.y, v.z)) for v in map(Vector, k_.v)]; n.f = [tuple(reversed(f)) for f in k_.f]; n.c = list(k_.c); fertig(n, "BaldrianArmL")
n = neu(130); n.loft([n.ring((0, 0, 0), .13, 10), n.ring((0, 0, .04), .13, 10), n.ring((0, 0, .05), .115, 10), n.ring((0, 0, .27), .09, 10)], lambda p: ROT if .03 > p.z else (CREME if .13 < p.z < .2 else hell(HOLZ, 1.1))); fertig(n, "NussBecher")
n = neu(131); n.klump((0, 0, .05), .06, lin('b5783f'), 1, .06); n.klump((0, 0, .09), .035, HOLZ2); fertig(n, "Nuss")
n = neu(132)
for i in range(5): a = i * 1.3; n.rohr([(math.cos(a + k * .7) * (.55 - .06 * i), math.sin(a + k * .7) * (.4 - .04 * i), .12 + i * .15) for k in range(9)], [.13] * 9, 6, lambda p: hell(WOLLE if int((p.x + p.y) * 7) % 2 else (GOLD if int(p.x * 5) % 3 == 0 else CREME), U(.94, 1.06)))
fertig(n, "SchalStueck")
n = neu(133); n.kugel((0, 0, .22), .22, 10, 6, bunt(WOLLE)); [n.rohr([(.225 * math.cos(a) * math.cos(k), .225 * math.sin(a), .22 + .225 * math.cos(a) * math.sin(k)) if i % 2 else (.225 * math.cos(a) * math.cos(k), .225 * math.cos(a) * math.sin(k), .22 + .225 * math.sin(a)) for a in [j / 9 * TAU for j in range(10)]], [.018] * 10, 4, hell(WOLLE, 1.35)) for i, k in enumerate((0, .6, 1.2, 1.8, 2.4))]; n.rohr([(.15, .1, .05), (.4, .3, .03), (.3, .55, .03), (.6, .7, .03)], [.02] * 4, 4, WOLLE); fertig(n, "Knaeuel")
n = neu(134); n.rohr([(.0, .1, 0), (.12, .7, .01), (-.12, 1.4, 0), (.08, 2.1, .01), (0, FELD + .1, 0)], [.035] * 5, 4, WOLLE); fertig(n, "Faden")
def zwerg(n): n.klump((0, 0, .3), .3, bunt(BLAU), 1, .05); n.klump((0, .02, .68), .2, CREME, 1, .04); n.loft([n.ring((0, 0, .78), .24, 9), n.ring((0, -.05, 1.35), .02, 9)], ROT); n.klump((0, .17, .55), .17, WEISS, 1.2, .08); n.klump((0, .22, .7), .05, ROSA); [brett(n, (s * .08, .2, .76), X, Y, HOCH, (.09, .02, .015), DUNKEL) for s in (-1, 1)]
def hase(n):
    f = lambda nn, p, k=1: hell(BLATT_H if nn.z > 0 else BLATT_D, U(.9, 1.12)); n.klump((0, 0, .42), .42, f, 1.05, .06); n.klump((0, .12, .98), .28, f, 1, .06); [n.klump((s * .14, .05, 1.42), .13, f, 2.0, .05) for s in (-1, 1)]; n.klump((0, -.38, .35), .14, WEISS); [n.kugel((s * .11, .37, 1.05), .04, 6, 3, DUNKEL) for s in (-1, 1)]; n.klump((0, .4, .95), .04, ROSA)
def weiser(n):
    stange(n, (0, 0, 0), (0, 0, 1.7), .07, HOLZ2)
    for z, w, c in ((1.45, 20, HELLH), (1.15, -160, HOLZ), (.85, 95, HELLH)): v = P(w, 1); brett(n, v * .3 + HOCH * z, v, v.cross(HOCH), HOCH, (.8, .06, .2), c); brett(n, v * .72 + HOCH * z, (v + HOCH), v.cross(HOCH), (HOCH - v), (.14, .06, .14), c)
def schnecke(n): n.rohr([(0, -.4, .08), (0, 0, .12), (0, .35, .12), (0, .5, .35)], [.05, .14, .13, .09], 7, lin('d8c08a')); [stange(n, (s * .04, .5, .4), (s * .1, .58, .62), .018, lin('d8c08a'), 4) or n.kugel((s * .1, .58, .64), .035, 6, 3, DUNKEL) for s in (-1, 1)]; [n.rohr([((.34 - .04 * j) * 0 + s * .02 * j, -.05 + (.34 - .028 * j) * math.cos(j * .6), .46 + (.34 - .028 * j) * math.sin(j * .6)) for j in range(12)], [.14 - .008 * j for j in range(12)], 6, bunt(ROT)) for s in (1,)]
def bank(n): brett(n, (0, 0, .45), X, Y, HOCH, (1.3, .42, .1), STEIN); [kiste(n, (s * .45, 0, .2), (.2, .36, .4), STEIN2) for s in (-1, 1)]; n.klump((-.3, 0, .62), .16, WOLLE, .6); kiste(n, (.3, 0, .52), (.36, .26, .03), PAPIER)
for i, fn in enumerate((zwerg, hase, weiser, schnecke, bank)): n = neu(140 + i); fn(n); fertig(n, "LabDeko%d" % i)

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "verborgen.glb"), list(out.values()))
if "--nurmodell" in sys.argv: sys.exit()


# ---------------------------------------------------------------- Zeichnungen für die Weltkarte
def lage(name, *orte):
    a = []
    for o in orte:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.location = o[:3]; k.rotation_euler = (math.radians(o[4]) if len(o) > 4 else 0, math.radians(o[3]) if len(o) > 3 else 0, 0); a.append(k)
    return a


GRUPPE = {"karte": lage("Schnipsel", (0, 0, 0)), "stumpf": lage("LangStumpf", (0, 0, 0)) + lage("LangDeckel", (0, 0, .98)), "dorf": lage("DorfHaeuser", (0, 0, 0)),
    "wurzel": lage("WurzelTor", (0, 0, 0)) + lage("WurzelTorGlut", (0, 0, 0)), "labyrinth": lage("Baldrian", (0, 0, 0)) + lage("BaldrianKopf", (0, .1, 1.92)) + lage("Sessel", (0, -.25, 0))}
BLICKE = {"karte": (0, 1.6, .1), "dorf": (.4, 1.6, 1.1)}
for z, objs in GRUPPE.items():
    ziel = os.path.join(D, "..", "icons", "vb_%s.png" % z)
    render_icon(ziel, objs, 420, cam_dir=BLICKE.get(z, (.55, 1.6, .45)))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", ziel], check=True)
