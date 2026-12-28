# Runde 204: drei große Entdeckungen für die späten Zonen -> models/spaet204.glb, icons/sz_15, sz_118, sz_124.png
#   15 Chamäleon Kalle (spaet_kalle.gd), 118 Flattervogel (spaet_vogel.gd), 124 Hampelmann Hannes (spaet_hannes.gd)
# Netz-Baukasten wie art/kuckuck.py: vorne = Blender +Y (Godot -Z). Aufruf: python art/spaet204.py [Ordner für Vorschau-Bilder]
from kit183 import *

HOLZ = lin('a8743f'); HOLZ2 = lin('77492a'); HELLH = lin('e0b272'); RINDE = lin('6d5a43'); RINDE2 = lin('4d3d31'); MOOS = lin('7fa83c'); LAUB = lin('3f8f4f'); LAUB2 = lin('63b35a')
SEIL = lin('d3b577'); EISEN = lin('5d636e'); GOLD = lin('f0b93e'); ROT = lin('d2493a'); GELB = lin('f2c23c'); BLAU = lin('3f86cf'); LILA = lin('9a5bd0'); GRUEN = lin('4fae58'); CREME = lin('f6e7c4')
WEISS = lin('fff8ea'); DUNKEL = lin('241a1c'); STEIN = lin('9a978c'); STEIN2 = lin('74726c'); HAUT = lin('eebd8c'); ROSA = lin('ef7f96'); JEANS = lin('35558f'); BART = lin('b5502a'); TUERK = lin('2fb0a6'); ORANGE = lin('ee8a35')
X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))


def oval(n, liste, col, k=12, hinten=True):
    """Körper längs X: (x, halbe Breite, halbe Höhe, Höhe der Mitte)"""
    r = [[Vector((x, math.cos(i / k * TAU) * b, z + math.sin(i / k * TAU) * h)) for i in range(k)] for x, b, h, z in liste]
    n.loft(r, col, True, hinten)


def platte(n, pk, y, d, col, rand=None):
    """Brett in der x/z-Ebene (Punkte rundherum), Dicke d um y"""
    m = sum((Vector((x, 0, z)) for x, z in pk), Vector()) / len(pk)
    for i in range(len(pk)):
        a, b = pk[i], pk[(i + 1) % len(pk)]
        n.tri((a[0], y + d / 2, a[1]), (b[0], y + d / 2, b[1]), (m.x, y + d / 2, m.z), hell(col, 1.05))
        n.tri((b[0], y - d / 2, b[1]), (a[0], y - d / 2, a[1]), (m.x, y - d / 2, m.z), hell(col, .85))
        n.viereck((a[0], y - d / 2, a[1]), (b[0], y - d / 2, b[1]), (b[0], y + d / 2, b[1]), (a[0], y + d / 2, a[1]), hell(rand or col, random.uniform(.7, .85)))


def knopf(n, x, y, z, r, d, col, k=10):
    n.loft([n.ring((x, y, z), r, k, 0, (0, 1, 0)), n.ring((x, y + d, z), r * .82, k, 0, (0, 1, 0))], col, True)


def rund(x, z, rx, rz, k=14, von=0.0, bis=1.0):
    return [(x + math.cos((von + (bis - von) * i / k) * TAU) * rx, z + math.sin((von + (bis - von) * i / k) * TAU) * rz) for i in range(k)]


# ================================================================ 15: Chamäleon Kalle
HAUTG = lin('8fca5a'); HAUTG2 = lin('5f9e43'); HAUTH = lin('d3ea96')
def schuppe(q): return hell(random.choice((HAUTG, HAUTG, HAUTG2)) if math.sin(q.x * 3.1) < .45 else HAUTH, random.uniform(.88, 1.1))

n = neu(1)                    # der Mangroven-Stamm, auf dem er sitzt, mit Stelzwurzeln
ast = [(-6.4, .2, .9), (-3.5, -.1, 1.15), (0, .05, 1.1), (3.4, -.1, 1.2), (6.0, .1, 1.7)]
n.rohr(ast, [.75, .95, 1.0, .92, .6], 11, lambda p: hell(MOOS, random.uniform(.85, 1.1)) if p.z > 1.75 and random.random() < .6 else hell(random.choice((RINDE, RINDE2)), random.uniform(.85, 1.15)), True, True)
n.loft([n.ring((-6.42, .2, .9), .6, 11, 0, (-1, 0, 0))], bunt(HELLH), True)
for x in (-5.2, -2.6, .6, 3.0, 5.2):
    for s in (-1, 1): stange(n, (x, s * .5, 1.0), (x + random.uniform(-.5, .5), s * random.uniform(1.7, 2.3), -.15), .28, bunt(RINDE), 6, .16)
stange(n, (6.6, -1.6, -.2), (7.9, -1.0, 4.6), .42, bunt(RINDE), 8, .3); stange(n, (7.9, -1.0, 4.6), (7.6, -.1, 7.6), .3, bunt(RINDE), 7, .14); stange(n, (7.8, -.6, 6.6), (6.5, 0, 7.35), .14, bunt(RINDE), 6, .09)
for m, r in (((8.0, -.7, 8.1), 1.3), ((8.6, -1.6, 7.2), 1.1), ((7.2, -1.3, 8.2), 1.05), ((7.0, .3, 8.5), .8)): n.klump(m, r, lambda q, p: hell(LAUB2 if q.z > .3 else LAUB, random.uniform(.85, 1.1)), .7)
for i in range(6): n.blatt((8.2 + random.uniform(-.7, .3), -.8, 7.0), (random.uniform(-1, 1), random.uniform(-.4, 1), .1), 1.5, .6, LAUB2, .2, .8, 2)
fertig(n, "KalleAst")

n = neu(2)                    # hinterer Teil mit zwei Beinen
def bein(n, x, s):
    n.rohr([(x, s * .75, 3.6), (x - .35, s * 1.65, 3.1), (x + .1, s * 1.05, 1.95)], [.42, .34, .26], 7, lambda p: schuppe(p))
    for d in (-1, 1): n.rohr([(x + .1, s * 1.05, 2.0), (x + .1 + d * .5, s * 1.0, 1.98), (x + .1 + d * .62, s * 1.12, 1.6)], [.24, .22, .1], 6, bunt(HAUTG2))
teile = [(-3.7, .42, .62, 3.55), (-3.0, .7, 1.1, 3.75), (-2.0, 1.0, 1.7, 4.1), (-.7, 1.18, 2.0, 4.35), (.6, 1.15, 1.95, 4.4), (1.7, .95, 1.55, 4.4), (2.7, .8, 1.2, 4.45)]
def stacheln(n, a):
    for (x, b, h, z), (x2, b2, h2, z2) in zip(a, a[1:]):
        for t in (.1, .43, .76):
            xx = x + (x2 - x) * t; zz = z + h + (z2 + h2 - z - h) * t - .08
            n.loft([[Vector((xx - .16, -.09, zz)), Vector((xx + .2, -.09, zz)), Vector((xx + .2, .09, zz)), Vector((xx - .16, .09, zz))], [Vector((xx - .18, 0, zz + .42))] * 4], hell(HAUTH, 1.0), False)
oval(n, teile[:4], schuppe); stacheln(n, teile[:4])
for s in (-1, 1): bein(n, -2.1, s)
fertig(n, "KalleHinten")
n = neu(3)
oval(n, teile[3:], schuppe); stacheln(n, teile[3:])
for s in (-1, 1): bein(n, 1.7, s)
fertig(n, "KalleVorn")
n = neu(4)                    # Ringelschwanz
pf = [Vector((-3.4, 0, 3.55))]; m = Vector((-5.6, 0, 4.55))
for i in range(30):
    a = math.radians(-52 - i * 21); r = 1.62 - i * .046
    pf.append(m + Vector((math.cos(a) * r, .015 * i, math.sin(a) * r)))
n.rohr(pf, [.56 - i * .0155 for i in range(len(pf))], 8, lambda p: schuppe(Vector((math.atan2(p.z - 4.55, p.x + 5.6) * 2.2, 0, 0))), True, True)
fertig(n, "KalleSchwanz")
n = neu(5)                    # Kopf, Ursprung im Nacken, Maul nach +X
oval(n, [(-.35, .78, 1.12, 0), (.5, .98, 1.18, .05), (1.4, .95, 1.0, 0), (2.2, .72, .7, -.1), (2.85, .48, .42, -.16), (3.1, .24, .2, -.16)], schuppe)
hut = [(-.9, .02, .1, 2.35), (-.5, .2, .55, 2.0), (.3, .42, .8, 1.4), (1.2, .36, .5, 1.0), (2.0, .1, .2, .62)]
oval(n, hut, bunt(HAUTG2, HAUTG), 8)
for s in (-1, 1):             # Lächeln
    n.rohr([(3.0, s * .3, -.2), (2.4, s * .64, -.36), (1.6, s * .89, -.4), (1.0, s * .98, -.12)], [.05, .06, .06, .04], 5, DUNKEL)
    n.klump((2.95, s * .2, .02), .07, DUNKEL, .8, .03)
    n.klump((1.0, s * .97, -.1), .16, ROSA, .8, .05)
fertig(n, "KalleKopf")
n = neu(6)                    # Auge: Kegel mit Pupille, schaut nach +Y
n.loft([n.ring((0, y, 0), r, 12, 0, (0, 1, 0)) for y, r in ((-.25, .62), (.12, .56), (.38, .36))], bunt(HAUTH, HAUTG), True)
n.kugel((0, .3, 0), .33, 10, 6, bunt(WEISS, a=.97, b=1.0)); n.klump((0, .56, 0), .17, DUNKEL, 1, .02); n.klump((.07, .7, .08), .05, glut(WEISS), 1, .02)
fertig(n, "KalleAuge")
n = neu(7); n.rohr([(0, 0, 0), (.5, 0, 0), (1, 0, 0)], [.17, .14, .13], 7, bunt(ROSA)); fertig(n, "KalleZunge")
n = neu(8); n.klump((.1, 0, 0), .42, bunt(ROSA), 1, .06); n.klump((.38, 0, .05), .28, bunt(lin('ff9fb0')), 1, .08); fertig(n, "KalleZungeEnde")
n = neu(9)                    # Mango am Zweig, Ursprung am Stiel
n.kugel((0, 0, -.75), .62, 10, 7, lambda p: hell(ORANGE if p.z < -.7 else GELB, random.uniform(.9, 1.1)), platt=1.2); stange(n, (0, 0, .1), (0, 0, -.1), .06, HOLZ2, 5); n.blatt((0, 0, 0), (.8, .5, .2), .8, .4, LAUB2)
fertig(n, "KalleMango")
for i, (nm, c) in enumerate((("Rot", ROT), ("Gelb", GELB), ("Blau", BLAU), ("Lila", LILA))):   # vier Trittsteine mit großen Blüten
    n = neu(20 + i)
    n.loft([n.ring((0, 0, z), lambda k, r=r: r * (1 + .05 * math.sin(k * 2.3 + i)), 14) for z, r in ((-.3, 1.32), (.1, 1.25), (.17, 1.1))], bunt(STEIN, STEIN2), True)
    for k in range(7):
        a = math.radians(k * 360 / 7); d = Vector((math.cos(a), math.sin(a), 0)); q = Vector((-d.y, d.x, 0)); z = Vector((0, 0, .2))
        p = [z + d * .22, z + d * .6 + q * .3, z + d * 1.0 + q * .13, z + d * 1.0 - q * .13, z + d * .6 - q * .3]
        mm = z + d * .6 + Vector((0, 0, .05))
        for j in range(5): n.tri(p[j], p[(j + 1) % 5], mm, hell(c, random.uniform(.88, 1.15)))
    n.loft([n.ring((0, 0, .19), .27, 9), n.ring((0, 0, .27), .18, 9)], bunt(CREME), True)
    fertig(n, "Tritt" + nm)

# ================================================================ 118: Flattervogel mit Laufrad
RR = 2.9
n = neu(30)                   # Laufrad, Achse längs X, Ursprung in der Mitte
for i in range(24):
    a = i / 24 * TAU; d = Vector((0, math.cos(a), math.sin(a))); t = X.cross(d)
    brett(n, d * (RR - .06), X, t, (3.0, 2 * RR * math.pi / 24 * .93, .14), (ROT, HELLH, HOLZ, HELLH)[i % 4])
for x in (-1.55, 1.55):
    r0 = [Vector((x - .11, math.cos(i / 24 * TAU) * (RR + .02), math.sin(i / 24 * TAU) * (RR + .02))) for i in range(24)]
    r1 = [Vector((x - .11, math.cos(i / 24 * TAU) * (RR + .34), math.sin(i / 24 * TAU) * (RR + .34))) for i in range(24)]
    for i in range(24):
        j = (i + 1) % 24; w = Vector((.22, 0, 0)); c = hell(HOLZ2 if i % 2 else HOLZ, random.uniform(.9, 1.1))
        n.viereck(r0[i], r0[j], r1[j], r1[i], c); n.viereck(r0[i] + w, r1[i] + w, r1[j] + w, r0[j] + w, c); n.viereck(r1[i], r1[j], r1[j] + w, r1[i] + w, hell(c, .85)); n.viereck(r0[i], r0[i] + w, r0[j] + w, r0[j], hell(c, .85))
        if i % 3 == 0: knopf(n, 0, 0, 0, .001, .001, GOLD, 3)
fertig(n, "Laufrad")
n = neu(31)                   # Gestell: Balken, Rollen und Pfosten daneben (Ursprung unter der Radmitte)
for x in (-1.55, 1.55):
    brett(n, (x, 0, .12), Y, X, (6.4, .5, .3), HOLZ2)
    for s in (-1, 1):
        n.loft([n.ring((x - .25, s * 1.75, .62), .3, 10, 0, X), n.ring((x + .25, s * 1.75, .62), .3, 10, 0, X)], bunt(EISEN), True, True)
        stange(n, (x, s * 3.6, 0), (x, s * 3.75, 3.6), .2, bunt(HOLZ), 7, .16); stange(n, (x, s * 3.7, 3.5), (x, s * 3.42, 3.2), .12, EISEN, 6)
        n.klump((x, s * 3.75, 3.75), .24, GOLD, 1, .05)
for s in (-1, 1): stange(n, (-1.55, s * 3.75, 3.35), (1.55, s * 3.75, 3.35), .1, bunt(HOLZ2), 6)
fertig(n, "RadGestell")
n = neu(32)                   # Turm: Steinsockel, dicker Mast, Streben, Riemenscheibe
n.loft([n.ring((0, 0, z), lambda k, r=r: r * (1 + .06 * math.sin(k * 2.7)), 13) for z, r in ((-.3, 1.9), (.5, 1.7), (.75, 1.35))], bunt(STEIN, STEIN2), True)
n.rohr([(0, 0, .5), (0, 0, 4), (0, 0, 9.0)], [.85, .74, .66], 11, bunt(HOLZ, HOLZ2)); n.loft([n.ring((0, 0, z), r, 11) for z, r in ((8.7, .78), (8.75, .9), (9.1, .9), (9.15, .55))], bunt(GOLD), True)
for i in range(4):
    a = math.radians(45 + 90 * i); d = Vector((math.cos(a), math.sin(a), 0)); stange(n, d * 1.75 + Vector((0, 0, .2)), d * .6 + Vector((0, 0, 4.6)), .17, bunt(HOLZ2), 6)
for z, c in ((5.6, ROT), (6.3, GELB), (7.0, TUERK)): n.loft([n.ring((0, 0, z), .75, 11), n.ring((0, 0, z + .35), .74, 11)], bunt(c), False)
for i in range(5): n.klump(P(i * 72 + 20, 1.8, .15), .4, bunt(MOOS), .7)
fertig(n, "VogelTurm")
n = neu(33); n.rohr([(0, 0, 0), (0, 0, -8)], [.42, .42], 9, bunt(HELLH)); fertig(n, "VogelStange")   # Ursprung oben am Vogel
n = neu(34)                   # Körper aus Brettern, schaut nach vorn; Ursprung am Bauch
def yoval(n, liste, col, k=12):
    n.loft([[Vector((math.cos(i / k * TAU) * b, y, z + math.sin(i / k * TAU) * h)) for i in range(k)] for y, b, h, z in liste], col, True, True)
def gefieder(q):
    if q.y > .3 and q.z < 1.2: return hell(CREME if q.z < .8 else GELB, random.uniform(.9, 1.08))
    return hell((TUERK, BLAU, TUERK)[int(abs(q.y * 1.3)) % 3], random.uniform(.88, 1.1))
yoval(n, [(-2.9, .3, .3, 1.15), (-2.0, .8, .75, 1.1), (-.6, 1.25, 1.2, 1.2), (.8, 1.2, 1.2, 1.45), (1.8, .85, .9, 2.0), (2.2, .75, .75, 2.6)], gefieder)
n.kugel((0, 2.45, 3.25), 1.15, 12, 8, lambda p: hell(ROT if p.z > 3.6 else BLAU, random.uniform(.9, 1.1)))
for s in (-1, 1):
    n.kugel((s * .62, 3.2, 3.55), .42, 10, 6, bunt(WEISS, a=.97, b=1.0)); n.klump((s * .72, 3.57, 3.6), .2, DUNKEL, 1, .02); n.klump((s * .66, 3.74, 3.7), .06, glut(WEISS), 1, .02)
    n.rohr([(s * .3, 3.3, 4.12), (s * .7, 3.45, 4.2), (s * 1.0, 3.2, 4.05)], [.07, .09, .05], 5, DUNKEL)
for i, (a, l) in enumerate(((-.5, 1.3), (-.18, 1.7), (.15, 1.5), (.45, 1.1))):      # Federschopf
    n.blatt((0, 2.2 - i * .15, 4.2), (a, -.35, 1.0), l, .5, (ROT, GELB, ORANGE, ROT)[i], .15, .1, 2)
for i in range(7):            # Schwanzfächer aus Brettern
    a = (i - 3) * .24; d = Vector((math.sin(a), -math.cos(a), .16)); brett(n, Vector((0, -2.5, 1.2)) + d * 1.9, d, Vector((math.cos(a), math.sin(a), 0)), (3.4, .72, .12), (ROT, GELB, TUERK, BLAU, TUERK, GELB, ROT)[i], 1)
for s in (-1, 1):             # Füße an der Stange
    stange(n, (s * .5, .5, .4), (s * .55, .6, -.3), .13, ORANGE, 6)
    for d in (-.35, 0, .35): stange(n, (s * .55, .6, -.3), (s * .55 + d, 1.15, -.42), .1, ORANGE, 5, .05)
fertig(n, "VogelKoerper")
n = neu(35)                   # Oberschnabel, Ursprung am Kopf (klappt auf)
yoval(n, [(0, .55, .42, .12), (.8, .48, .4, .16), (1.7, .28, .3, .02), (2.3, .05, .08, -.3)], lambda q: hell(ORANGE if q.y < 1.5 else ROT, random.uniform(.92, 1.08)), 9); fertig(n, "SchnabelOben")
n = neu(36); yoval(n, [(0, .5, .2, -.05), (.8, .42, .18, -.05), (1.7, .1, .08, -.02)], bunt(GELB, ORANGE), 9); fertig(n, "SchnabelUnten")
def fluegel(name, lang, breit, spitz, farben, k):
    n.rohr([(0, .1, 0), (lang, .1 - (0 if spitz < 1 else 0), 0)], [.22, .16], 7, bunt(HOLZ2))
    for i in range(k):
        x = (i + .5) * lang / k; l = breit * (1 - (1 - spitz) * (i / k) ** 1.6)
        brett(n, (x, -l / 2 + .25, -.02 - .06 * (i % 2)), Y, X, (l, lang / k * 1.12, .11), farben[i % len(farben)], 1)
        brett(n, (x, -l * .28 + .3, .1 + .05 * (i % 2)), Y, X, (l * .55, lang / k * 1.05, .1), hell(farben[(i + 1) % len(farben)], 1.08), 1)
    knopf(n, 0, 0, 0, .001, .001, GOLD, 3); fertig(n, name)
n = neu(37); fluegel("FluegelInnen", 3.4, 3.0, .95, (BLAU, TUERK), 6)
n = neu(38); fluegel("FluegelAussen", 3.6, 2.9, .4, (ROT, ORANGE, GELB), 7)
n = neu(39)                   # Windkessel: Ring aus Dauben, Gitter, dahinter der Trichter
n.loft([n.ring((0, 0, z), r, 18) for z, r in ((-.2, 2.75), (.32, 2.7), (.36, 2.4), (.2, 2.35))], bunt(HOLZ, HOLZ2), False)
n.loft([n.ring((0, 0, .1), 2.4, 18)], DUNKEL, True)
for i in range(7):
    x = (i - 3) * .64; l = math.sqrt(2.36 ** 2 - x * x) * 2; brett(n, (x, 0, .27), Y, X, (l, .2, .12), hell(HELLH, .95)); 
for y in (-1.1, 1.1): brett(n, (0, y, .2), X, Y, (4.1, .16, .1), HOLZ2)
n.rohr([(0, -2.4, .4), (0, -3.3, .9), (-.6, -4.0, .8), (-1.6, -4.4, .6)], [.75, .6, .5, .5], 9, bunt(ROT, lin('b83d30')))
fertig(n, "Windkessel")
n = neu(40)                   # Feder zum Fliegen
n.blatt((0, 0, 0), (1, 0, 0), .7, .22, WEISS, .2, .1, 2); fertig(n, "Feder")

# ================================================================ 124: Hampelmann Hannes
n = neu(50)                   # Gestell: zwei Pfosten hinten, oben ein Rahmen nach vorn
for s in (-1, 1):
    n.rohr([(s * 5.6, -1.2, -.3), (s * 5.5, -1.2, 7), (s * 5.35, -1.2, 15.2)], [.55, .45, .38], 9, bunt(HOLZ, HOLZ2))
    stange(n, (s * 7.3, -1.2, -.2), (s * 5.55, -1.2, 5.0), .24, bunt(HOLZ2), 7); stange(n, (s * 5.7, -4.4, -.2), (s * 5.5, -1.3, 6.0), .24, bunt(HOLZ2), 7)
    brett(n, (s * 5.35, 1.3, 14.9), Y, X, (6.0, .45, .5), HOLZ); stange(n, (s * 5.4, -1.1, 12.2), (s * 5.35, 2.2, 14.7), .17, bunt(HOLZ2), 6)
    n.klump((s * 5.35, -1.2, 15.5), .5, GOLD, 1, .05)
    n.loft([n.ring((s * 5.6, -1.2, z), r, 9) for z, r in ((-.1, 1.0), (.4, .85), (.6, .6))], bunt(STEIN, STEIN2), True)
brett(n, (0, -1.2, 14.9), X, Y, (11.6, .55, .6), HOLZ); brett(n, (0, 4.1, 14.9), X, Y, (11.4, .45, .5), HOLZ); brett(n, (0, .45, 14.9), X, Y, (11.2, .5, .5), HOLZ2)
for i in range(11):           # Wimpel an der vorderen Latte
    x = -4.6 + i * .92; c = (ROT, GELB, TUERK, LILA)[i % 4]
    n.tri((x - .3, 4.36, 14.6), (x + .3, 4.36, 14.6), (x, 4.36, 13.9), c); n.tri((x + .3, 4.34, 14.6), (x - .3, 4.34, 14.6), (x, 4.34, 13.9), hell(c, .8))
stange(n, (0, .45, 14.7), (0, .45, 12.6), .09, SEIL, 6)
for x in (-3.6, -1.2, 1.2, 3.6):
    n.loft([n.ring((x - .1, 4.1, 14.5), .32, 10, 0, X), n.ring((x + .1, 4.1, 14.5), .32, 10, 0, X)], bunt(GOLD), True, True); stange(n, (x, 4.1, 14.75), (x * .5, .6, 14.75), .05, SEIL, 5)
fertig(n, "HannesGestell")
ARMELROT, ARMELBLAU, BEINGELB, BEINGRUEN = ROT, BLAU, GELB, GRUEN
n = neu(51)                   # Rumpf und Kopf, Ursprung zwischen den Hüften
pk = [(-1.05, -.35), (1.05, -.35), (1.25, .8), (1.75, 2.6), (1.55, 3.3), (.6, 3.55), (-.6, 3.55), (-1.55, 3.3), (-1.75, 2.6), (-1.25, .8)]
platte(n, pk, 0, .8, CREME, HOLZ2)
for z, h in ((1.05, .3), (1.8, .3), (2.55, .3)): brett(n, (0, .43, z), X, Y, (2.75 + (z - 1) * .35, .06, h), hell(ROT, .95))
for x in (-.75, 0, .75): brett(n, (x, .46, 1.9), HOCH, Y, (2.5, .05, .22), hell(ROT, .75))
platte(n, [(-1.1, -.4), (1.1, -.4), (1.2, .55), (-1.2, .55)], .02, .9, JEANS); knopf(n, 0, .45, .3, .28, .12, GOLD)
for s in (-1, 1): brett(n, (s * .85, .47, 1.9), HOCH, Y, (3.0, .07, .3), JEANS)
stange(n, (0, 0, 3.4), (0, 0, 3.9), .4, HAUT, 9)
platte(n, rund(0, 5.0, 1.35, 1.4), 0, .8, HAUT, HOLZ)
bt = [(-1.42, 5.1), (-1.0, 4.7), (-.5, 4.5), (0, 4.6), (.5, 4.5), (1.0, 4.7), (1.42, 5.1), (1.3, 4.0), (.75, 3.2), (0, 2.85), (-.75, 3.2), (-1.3, 4.0)]
platte(n, bt, .32, .4, BART); platte(n, [(-1.0, 4.62), (-.45, 4.9), (0, 4.75), (.45, 4.9), (1.0, 4.62), (.5, 4.45), (0, 4.5), (-.5, 4.45)], .56, .16, hell(BART, 1.25))
n.kugel((0, .62, 4.98), .34, 9, 6, bunt(ROSA))
for s in (-1, 1):
    knopf(n, s * .52, .38, 5.4, .36, .08, WEISS, 12); knopf(n, s * .47, .45, 5.36, .17, .08, DUNKEL, 9); knopf(n, s * .42, .52, 5.44, .06, .04, glut(WEISS), 6)
    brett(n, (s * .55, .45, 5.95), Vector((1, 0, s * -.2)), Y, (.7, .14, .16), BART); knopf(n, s * .98, .38, 4.95, .2, .05, ROSA, 9)
    platte(n, rund(s * 1.42, 5.0, .25, .35, 9), 0, .5, HAUT)
    knopf(n, s * 1.6, .42, 2.95, .24, .3, EISEN)
fertig(n, "HannesRumpf")
n = neu(52)                   # Mütze, Ursprung oben auf dem Kopf
platte(n, [(-1.45, -.15), (1.45, -.15), (1.4, .25), (-1.4, .25)], 0, 1.05, hell(TUERK, .8)); platte(n, [(-1.35, .2), (1.35, .2), (1.15, .95), (.5, 1.35), (-.5, 1.35), (-1.15, .95)], 0, .95, TUERK); n.klump((0, 0, 1.55), .36, CREME, 1, .1)
fertig(n, "HannesHut")
def arm(name, col, axt):
    n = neu(53 + axt)
    platte(n, [(-.42, .35), (.42, .35), (.5, -1.4), (.42, -2.6), (-.42, -2.6), (-.5, -1.4)], 0, .55, col); platte(n, [(-.5, -2.5), (.5, -2.5), (.5, -2.85), (-.5, -2.85)], 0, .65, CREME)
    platte(n, rund(0, -3.2, .48, .45, 10), 0, .55, HAUT, HOLZ); knopf(n, 0, .28, 0, .22, .2, EISEN)
    if axt:
        stange(n, (0, .38, -2.2), (0, .38, -4.7), .11, HOLZ2, 6); platte(n, [(-.1, -4.0), (1.0, -3.75), (1.25, -4.2), (1.0, -4.75), (-.1, -4.5)], .38, .16, lin('b9c3cc'))
    else: platte(n, rund(.42, -3.05, .18, .26, 7), 0, .4, HAUT)
    fertig(n, name)
arm("HannesArmL", ARMELROT, 0); arm("HannesArmR", ARMELBLAU, 1)
for i, (nm, c) in enumerate((("HannesBeinL", BEINGELB), ("HannesBeinR", BEINGRUEN))):
    n = neu(56 + i); s = -1 if i == 0 else 1
    platte(n, [(-.5, .3), (.5, .3), (.48, -2.9), (-.48, -2.9)], 0, .6, c); platte(n, [(-.55, -2.7), (.55, -2.7), (.55, -3.05), (-.55, -3.05)], 0, .7, WEISS)
    platte(n, [(-.5, -3.0), (.5, -3.0), (.5 + (.55 if s > 0 else 0), -3.5), (.5 + (.55 if s > 0 else 0), -3.95), (-.5 - (.55 if s < 0 else 0), -3.95), (-.5 - (.55 if s < 0 else 0), -3.5)], 0, .85, HOLZ2, DUNKEL)
    knopf(n, 0, .3, 0, .24, .18, EISEN); fertig(n, nm)
for i, (nm, c) in enumerate((("Rot", ROT), ("Blau", BLAU), ("Gelb", GELB), ("Gruen", GRUEN))):   # Zugseile, Ursprung an der Rolle
    n = neu(60 + i); stange(n, (0, 0, 0), (0, 0, -12.2), .055, SEIL, 5)
    n.loft([n.ring((0, 0, z), r, 9) for z, r in ((-13.0, .05), (-12.9, .26), (-12.6, .3), (-12.3, .2), (-12.15, .07))], bunt(c), True)
    n.klump((0, 0, -11.9), .13, GOLD, 1, .04)
    fertig(n, "Zug" + nm)
n = neu(65)                   # Tafel mit dem Vorbild
for s in (-1, 1): stange(n, (s * 1.25, 0, -.2), (s * 1.15, 0, 3.4), .13, bunt(HOLZ2), 6); n.klump((s * 1.15, 0, 3.55), .2, GOLD, 1, .04)
stange(n, (0, -1.3, -.1), (0, -.1, 3.0), .1, HOLZ2, 6)
platte(n, [(-1.35, .7), (1.35, .7), (1.35, 3.3), (-1.35, 3.3)], 0, .14, lin('355c48')); 
for z in (.7, 3.3): brett(n, (0, .03, z), X, Y, (2.9, .22, .18), HOLZ)
fertig(n, "HannesTafel")

# ================================================================ Karten-Bilder, Vorschau, GLB
T = Matrix.Translation; R = Matrix.Rotation; EINS = Matrix.Identity(4); S = Matrix.Scale(-1, 4, (1, 0, 0))
KOPF = T((2.75, 0, 4.55))
kalle = [("KalleAst", EINS), ("KalleHinten", EINS), ("KalleVorn", EINS), ("KalleSchwanz", EINS), ("KalleKopf", KOPF), ("KalleMango", T((6.5, 0, 7.3))), ("KalleAuge", KOPF @ T((1.25, .85, .45)) @ R(-.4, 4, 'Z')), ("KalleAuge", KOPF @ T((1.25, -.85, .45)) @ R(math.pi, 4, 'Z'))]
for w, f in ((-51, "Rot"), (-17, "Gelb"), (17, "Blau"), (51, "Lila")): kalle.append(("Tritt" + f, T(P(w, 7.2))))
V = T((0, -3.2, 10.2))
vogel = [("VogelTurm", T((0, -3.2, 0))), ("VogelKoerper", V), ("VogelStange", V), ("SchnabelOben", V @ T((0, 3.35, 3.0))), ("SchnabelUnten", V @ T((0, 3.35, 2.85)) @ R(-.35, 4, 'X')), ("Laufrad", T((-4.7, 1.8, 3.2))), ("RadGestell", T((-4.7, 1.8, 0))), ("Windkessel", T((4.9, 2.4, 0)))]
for sp in (EINS, S):
    W = V @ sp @ T((.95, .5, 1.75)) @ R(-.35, 4, 'Y'); vogel += [("FluegelInnen", W), ("FluegelAussen", W @ T((3.35, 0, 0)) @ R(.3, 4, 'Y'))]
def hannes(m, al, ar, bl, br):
    return [("HannesRumpf", m), ("HannesHut", m @ T((0, 0, 6.15))), ("HannesArmL", m @ T((-1.6, .1, 2.95)) @ R(al, 4, 'Y')), ("HannesArmR", m @ T((1.6, .1, 2.95)) @ R(-ar, 4, 'Y')), ("HannesBeinL", m @ T((-.62, -.12, 0)) @ R(bl, 4, 'Y')), ("HannesBeinR", m @ T((.62, -.12, 0)) @ R(-br, 4, 'Y'))]
hm = [("HannesGestell", EINS), ("HannesTafel", T((7.4, 1.4, 0)))] + hannes(T((0, .45, 6.4)), 2.4, .1, .1, 1.1) + hannes(T((7.4, 1.6, 1.75)) @ Matrix.Scale(.155, 4), .1, 2.4, 1.1, .1)
for x, f in ((-3.6, "Rot"), (3.6, "Blau"), (-1.2, "Gelb"), (1.2, "Gruen")): hm.append(("Zug" + f, T((x, 4.1, 14.5))))
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "spaet204.glb"), list(out.values()))
for nr, liste, dirs in ((15, kalle, [(.25, 1.6, .35), (1.4, .9, .5)]), (118, vogel, [(.3, 1.6, .25), (-1.4, 1.0, .5)]), (124, hm, [(.25, 1.6, .1), (1.2, 1.2, .3)])):
    objs = []
    for name, xf in liste:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    if len(sys.argv) > 1:
        for i, r in enumerate(dirs): render_icon(os.path.join(sys.argv[1], "v%d_%d.png" % (nr, i)), objs, 640, cam_dir=r)
    else:
        p = os.path.join(D, "..", "icons", "sz_%d.png" % nr); render_icon(p, objs, 480, cam_dir=dirs[0])
        subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
