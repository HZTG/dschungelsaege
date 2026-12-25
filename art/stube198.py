# Runde 196, Punkt 174: jede der vier Hütten hat innen ihr eigenes Gesicht: 0 Sonne, 1 Sterne, 2 Blumen, 3 Pilze.
# Alles hängt über 2,3 m (Möbel reichen bis 2,2 m): Lampe in der Mitte, Girlande an drei Wänden, Wappen an der Rückwand; dazu ein Teppich.
# Maße für die Hütte (innen 1,85 m bis zur Wand), im Blockhaus streckt haus.gd die Breite. Alpha 0 = leuchtet.
# Aufruf: python art/stube198.py [Vorschau-Ordner] -> models/stube198.glb
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *
W = 1.8
HOLZ = lin("7a4d2c"); HELL = lin("c89a60"); SEIL = lin("c9a566"); CREME = lin("fbeecb"); GOLD = lin("f5b92e"); ORANGE = lin("ee7a22"); BLAU = lin("2f6fc4"); NACHT = lin("23356e"); ROT = lin("d8432f")
ROSA = lin("f27aa6"); GRUEN = lin("58a848"); GRUEND = lin("37783a"); LILA = lin("8a5fc0"); WEISS = lin("fffaf0"); MINT = lin("6cc9a0"); TUERKIS = lin("5ff0d8"); BRAUN = lin("5a3520")


def rund(n, m, x, y, r, k, col, zack=0.0, d=.03):
    """flache Scheibe (oder Stern mit zack) in der Ebene x/y, Vorderseite = x kreuz y"""
    m = Vector(m); x = Vector(x).normalized(); y = Vector(y).normalized(); z = x.cross(y) * d
    p = [m + (x * math.cos(i / k * TAU + math.pi / 2) + y * math.sin(i / k * TAU + math.pi / 2)) * r * (1 - zack * (i % 2)) for i in range(k)]
    for i in range(k):
        j = (i + 1) % k; n.tri(m + z, p[i] + z * .5, p[j] + z * .5, col); n.tri(m - z, p[j] - z * .5, p[i] - z * .5, hell(col, .8) if len(col) < 4 else col); n.viereck(p[i] - z * .5, p[j] - z * .5, p[j] + z * .5, p[i] + z * .5, hell(col, .9) if len(col) < 4 else col)


def sonne(n, m, x, y, r, leucht=False):
    c = (lambda q: glut(q, .9)) if leucht else (lambda q: q)
    rund(n, Vector(m) - Vector(x).cross(Vector(y)).normalized() * .012, x, y, r, 24, c(ORANGE), .34); rund(n, m, x, y, r * .62, 14, c(GOLD), 0, .045)


def stern(n, m, x, y, r, col): rund(n, m, x, y, r, 10, col, .52, .045)


def blume(n, m, x, y, r, col, mitte=GOLD):
    m = Vector(m); x = Vector(x).normalized(); y = Vector(y).normalized(); z = x.cross(y)
    for i in range(6): a = i / 6 * TAU; d = x * math.cos(a) + y * math.sin(a); rund(n, m + d * r * .55, x, y, r * .42, 7, hell(col, 1.0 if i % 2 else .88), 0, .02)
    rund(n, m + z * .02, x, y, r * .3, 8, mitte, 0, .035)


def pilz(n, m, r, col, hoch=None, leucht=False):
    m = Vector(m); h = hoch or r * 1.1; n.rohr([m, m + Vector((0, 0, h))], [r * .34, r * .24], 7, CREME)
    n.loft([n.ring(m + Vector((0, 0, h + z * r)), r * f, 11) for f, z in ((.35, -.05), (1.0, 0), (.9, .3), (.55, .56), (.05, .66))], glut(col, .8) if leucht else col, False)
    for i in range(5): n.klump(m + Vector((math.cos(i * 1.26 + .4) * r * .68, math.sin(i * 1.26 + .4) * r * .68, h + .43 * r)), r * .13, WEISS, .5)


X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# Wandpunkte der Girlande: linke Wand, Rückwand, rechte Wand: (Punkt, x-Achse, schaut in den Raum)
def wand():
    for s, x in ((-1, Y), (1, -Y)):
        yield [(Vector((s * W, 1.5 - i * .5, 2.42)), x) for i in range(7)]
    yield [(Vector((-1.5 + i * .5, -W, 2.42)), -X) for i in range(7) if not 2 <= i <= 4]


def schnur(n, pts, col=SEIL):
    for (a, _), (b, _) in zip(pts, pts[1:]):
        if (a - b).length > .7: continue
        n.rohr([a, (a + b) / 2 - Z * .07, b], [.013] * 3, 4, col)


for i in range(4):
    n = neu(200 + i); fuss = Vector((0, 0, 3.86)); g = random.Random(5 + i)
    # ---- Girlande
    for pts in wand():
        schnur(n, pts, GRUEND if i in (2, 3) else SEIL)
        for j, (p, x) in enumerate(pts):
            v = x.cross(Z)
            if i == 0:
                if j % 2: sonne(n, p + v * .05, x, Z, .17)
                else:  # Kornbündel
                    for k in range(7): d = (Vector((0, 0, -1)) + x * (k - 3) * .11).normalized(); q = p + v * .04 + Z * .08; stange(n, q, q + d * .3, .009, HELL, 4); n.klump(q + d * .33, .035, GOLD, 1.6)
                    n.rohr([p + v * .04 - x * .05, p + v * .04 + x * .05], [.03] * 2, 6, ROT)
            elif i == 1:
                q = p - Z * .02 + v * .03; c = (BLAU, CREME, NACHT)[j % 3]; n.tri(q - x * .17, q - Z * .34, q + x * .17, c); stern(n, q - Z * .12 + v * .015, x, Z, .075, GOLD if j % 3 != 1 else BLAU)
            elif i == 2:
                blume(n, p + v * .05, x, Z, .15, (ROSA, WEISS, LILA, GOLD)[j % 4], GOLD if j % 4 != 3 else ORANGE)
                for s in (-1, 1): n.blatt(p + v * .03, x * s - Z * .5, .22, .09, GRUEN)
            else:
                if j % 2:  # Glas mit Glühwürmchen
                    q = p - Z * .1 + v * .09; stange(n, p + v * .09 + Z * .02, q, .01, SEIL, 4); n.rohr([q, q - Z * .03], [.055, .055], 8, HOLZ); n.rohr([q - Z * .03, q - Z * .06, q - Z * .2], [.05, .07, .06], 8, glut(lin("cfe88a"), .5))
                    for _ in range(4): n.kugel(q - Z * g.uniform(.06, .18) + x * g.uniform(-.06, .06) + v * .055, .014, 5, 3, glut(lin("f4ff9a")))
                else:
                    pilz(n, p + v * .07 - Z * .12, .1, ROT if j % 4 else ORANGE)
                    for s in (-1, 0, 1): n.blatt(p + v * .03 + x * s * .06, x * s * .5 - Z, .28, .07, hell(GRUEN, g.uniform(.8, 1.1)), haengt=.3)
    # ---- Wappen an der Rückwand (Blender -Y), Namensbrett darunter bei z 2.36
    m = Vector((0, -W + .02, 2.86)); x = -X; q_ = 1.0
    if i == 3: m = Vector((0, -1.38, 2.72)); q_ = .68; [stange(n, (a, -1.39, 2.9), (a, -1.39, 3.12), .01, SEIL, 4) for a in (-.14, .14)]  # hier fällt das Dach nach hinten ab: das Wappen hängt an zwei Seilen davor
    rund(n, m, x, Z, .4 * q_, 18, HOLZ); rund(n, m + Y * .03, x, Z, .35 * q_, 18, (lin("fff0b8"), NACHT, lin("cfe9b0"), lin("bfe6d2"))[i])
    if i == 0: sonne(n, m + Y * .075, x, Z, .3)
    elif i == 1: stern(n, m + Y * .075, x, Z, .27, GOLD); [stern(n, m + Y * .06 + X * a + Z * b, x, Z, .06, CREME) for a, b in ((-.25, .12), (.24, .16), (-.16, -.23), (.22, -.16))]
    elif i == 2: blume(n, m + Y * .075, x, Z, .29, ROSA)
    else:
        rund(n, m + Y * .06 - Z * .1 * q_, x, Z, .1 * q_, 8, CREME); hut = [m + Y * .085 + X * math.cos(a) * .25 * q_ + Z * (math.sin(a) * .24 - .02) * q_ for a in (k / 8 * math.pi for k in range(9))]
        for a, b in zip(hut, hut[1:]): n.tri(m + Y * .1, a, b, ROT)
        for a, b in ((-.1, .08), (.09, .11), (.0, .17)): rund(n, m + Y * .1 + X * a * q_ + Z * b * q_, x, Z, .035 * q_, 7, WEISS)
    brett(n, (0, -W + .05, 2.37), X, Y, (1.0, .05, .22), HOLZ); brett(n, (0, -W + .08, 2.37), X, Y, (.92, .03, .16), CREME)
    # ---- Lampe
    if i == 0:
        stange(n, fuss, (0, 0, 3.2), .014, SEIL, 4); sonne(n, (0, 0, 3.05), X, Z, .3, True); sonne(n, (0, 0, 3.05), Y, Z, .29, True)
        n.rohr([Vector((math.cos(k / 14 * TAU) * .5, math.sin(k / 14 * TAU) * .5, 2.72)) for k in range(15)], [.03] * 15, 6, HOLZ)
        for k in range(4): a = k * TAU / 4 + .4; q = Vector((math.cos(a) * .5, math.sin(a) * .5, 2.72)); stange(n, (0, 0, 3.2), q, .01, SEIL, 4); n.rohr([q, q + Z * .14], [.04, .035], 7, CREME); n.klump(q + Z * .19, .035, glut(GOLD), 1.7)
    elif i == 1:
        stange(n, fuss, (0, 0, 3.3), .014, SEIL, 4); stange(n, (-.62, 0, 3.3), (.62, 0, 3.3), .02, HOLZ, 5); stange(n, (0, -.62, 3.27), (0, .62, 3.27), .02, HOLZ, 5)
        for k, (a, b, l) in enumerate(((-.6, 0, .35), (.6, 0, .55), (0, -.6, .6), (0, .6, .3), (0, 0, .5), (-.3, 0, .62), (.3, 0, .3))):
            q = Vector((a, b, 3.28 - l)); stange(n, (a, b, 3.28), q, .007, SEIL, 4); r = .2 if k == 4 else .11 + .02 * (k % 2); c = glut((GOLD, CREME, lin("a8d0ff"))[k % 3], .95); stern(n, q - Z * r, X, Z, r, c); stern(n, q - Z * r, Y, Z, r, c)
    elif i == 2:
        for k in range(3): a = k * TAU / 3; stange(n, fuss, (math.cos(a) * .4, math.sin(a) * .4, 2.95), .01, SEIL, 4)
        n.loft([n.ring((0, 0, z), r, 12) for r, z in ((.08, 2.66), (.32, 2.74), (.42, 2.95))], bunt(HELL, hell(HELL, .85)), False, True)
        for k in range(16): a = g.uniform(0, TAU); r = g.uniform(.05, .4); n.klump((math.cos(a) * r, math.sin(a) * r, 2.99), .1, hell(GRUEN, g.uniform(.8, 1.1)), .7)
        for k in range(12): a = k * TAU / 12; d = Vector((math.cos(a), math.sin(a), 0)); blume(n, d * (.3 + .13 * (k % 2)) + Z * (3.09 - .1 * (k % 2)), d.cross(Z), (Z - d * .25).normalized() if k % 2 else -d, .11, (ROSA, WEISS, LILA, ORANGE)[k % 4])
        for k in range(8): a = k * TAU / 8 + .2; q = Vector((math.cos(a) * .42, math.sin(a) * .42, 2.95)); l = g.uniform(.25, .42); n.rohr([q, q + Vector((math.cos(a) * .06, math.sin(a) * .06, -l * .5)), q - Z * l], [.012] * 3, 4, GRUEND); [n.blatt(q - Z * l * t, Vector((math.cos(a + t * 9), math.sin(a + t * 9), -.3)), .1, .07, GRUEN) for t in (.3, .55, .8, 1)]
        for k in range(3): n.kugel((math.cos(k * 2.1) * .16, math.sin(k * 2.1) * .16, 3.14), .055, 7, 4, glut(lin("ffd98a")))
    else:
        stange(n, fuss, (0, 0, 3.32), .016, GRUEND, 4)
        n.loft([n.ring((0, 0, z), r, 16) for r, z in ((.03, 3.34), (.24, 3.27), (.45, 3.08), (.52, 2.9))], ROT, False); n.loft([n.ring((0, 0, z), r, 16) for r, z in ((.52, 2.9), (.3, 2.92), (.1, 2.95))], glut(lin("ffe2b0"), .95), True)
        for k in range(9): a = k * TAU / 9; r = .36 if k % 2 else .47; n.klump((math.cos(a) * r, math.sin(a) * r, 3.17 if k % 2 else 3.02), .06, WEISS, .6)
        for k in range(5): a = k * TAU / 5; q = Vector((math.cos(a) * .4, math.sin(a) * .4, 2.9)); l = .16 + .08 * (k % 2); stange(n, q, q - Z * l, .008, GRUEND, 4); pilz(n, q - Z * (l + .1), .06, TUERKIS, leucht=True)
    fertig(n, "Stube%d" % i)
    # ---- Teppich, liegt flach (oben = +Z)
    n = neu(220 + i); a, b = ((ORANGE, lin("fff0b8")), (NACHT, lin("5b8fd8")), (GRUEND, lin("f6d6e2")), (lin("b83a34"), lin("bfe6d2")))[i]
    el = lambda f, z: [Vector((math.cos(k / 26 * TAU) * .78 * f, math.sin(k / 26 * TAU) * .59 * f, z)) for k in range(26)]
    n.loft([el(1, 0), el(1, .03), el(.84, .034)], a, False); n.loft([el(.84, .034), el(.8, .034)], WEISS, False); n.loft([el(.8, .034)], b, True)
    for k in range(26): p = el(.97, .012)[k]; n.klump(p, .035, WEISS if k % 2 else a, .4)
    if i == 0: sonne(n, (0, 0, .05), -X, -Y, .33)
    elif i == 1: stern(n, (0, 0, .05), -X, -Y, .32, GOLD); [stern(n, (p, q, .045), -X, -Y, .08, CREME) for p, q in ((-.42, .1), (.42, -.08), (-.3, -.26), (.32, .24))]
    elif i == 2: blume(n, (0, 0, .05), X, Y, .33, ROSA)
    else:
        rund(n, (0, .12, .045), X, Y, .11, 8, CREME, 0, .01); hut = [Vector((math.cos(q) * .33, .04 - math.sin(q) * .28, .052)) for q in (k / 9 * math.pi for k in range(10))]
        for p, q in zip(hut, hut[1:]): n.tri((0, .04, .056), q, p, ROT)
        for p, q in ((-.14, -.06), (.12, -.05), (0, -.15)): rund(n, (p, q, .056), X, Y, .045, 7, WEISS, 0, .008)
    fertig(n, "Teppich%d" % i)

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "stube198.glb"), list(out.values()))
if len(sys.argv) > 1:
    for name, o in out.items(): render_icon(os.path.join(sys.argv[1], name + ".png"), [o], 520, cam_dir=(.3, 1.6, -.15) if "Stube" in name else (.1, 1.0, 1.6))
