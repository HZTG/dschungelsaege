# Runde 196, Punkt 175: der leere Karawanen-Platz freut sich schon auf den Besuch. Schild, verpackte Stände und Wimpel.
# Aufruf: python art/schau198.py [Vorschau-Ordner] -> models/schau198.glb
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *
HOLZ = lin("8a5a33"); HELL = lin("c08a52"); TAFEL = lin("f0dcae"); ROT = lin("d8432f"); CREME = lin("f7e8c4"); SEIL = lin("c9a566")
GELB = lin("f5b82e"); TUERKIS = lin("23a39a"); LILA = lin("8657a8"); PLANE = lin("d9b98a"); GOLD = lin("f2c14e")

# ---- Schild: Brett zwischen zwei Pfählen, kleine Markise wie bei den Ständen, Laterne
n = neu(1)
for x in (-1.25, 1.25):
    stange(n, (x, 0, 0), (x, 0, 2.55), .1, HOLZ, 7, .08); n.kugel((x, 0, 2.6), .13, 7, 4, GOLD)
brett(n, (0, .02, 1.55), (1, 0, 0), (0, 1, 0), (2.5, .1, 1.06), HOLZ); brett(n, (0, .08, 1.55), (1, 0, 0), (0, 1, 0), (2.3, .04, .9), TAFEL)
for i in range(8):
    x0 = -1.4 + i * .35; c = ROT if i % 2 else CREME
    n.viereck((x0, -.12, 2.5), (x0, .5, 2.2), (x0 + .35, .5, 2.2), (x0 + .35, -.12, 2.5), c)
    n.tri((x0, .5, 2.2), (x0 + .175, .52, 2.02), (x0 + .35, .5, 2.2), hell(c, .9))
stange(n, (1.25, 0, 2.0), (1.62, .1, 2.0), .03, HOLZ, 5); n.kugel((1.6, .1, 1.78), .1, 6, 4, glut(lin("ffc45c"))); n.kugel((1.6, .1, 1.9), .09, 6, 3, HOLZ, .4)
fertig(n, "KaraSchild")

# ---- Bündel: Kisten unter einer Plane, verschnürt, oben die gerollte Markise
for k, (a, b) in enumerate(((ROT, CREME), (TUERKIS, CREME), (LILA, GELB), (GELB, ROT))):
    n = neu(10 + k)
    brett(n, (-.75, .28, .22), (1, .1, 0), (-.1, 1, 0), (.5, .5, .44), HELL)
    ringe = []
    for r, z in ((1.0, .0), (1.02, .25), (.9, .62), (.66, .86), (.02, .92)):
        ringe.append([Vector((math.copysign(abs(math.cos(w)) ** .55, math.cos(w)) * r * 1.02 * random.uniform(.97, 1.03) + .1, math.copysign(abs(math.sin(w)) ** .55, math.sin(w)) * r * .58 * random.uniform(.97, 1.03), z + (random.uniform(-.03, .03) if z else 0))) for w in (i / 14 * TAU for i in range(14))])
    n.loft(ringe, bunt(PLANE, hell(PLANE, .94)), False)
    for x in (-.35, .55):
        n.rohr([(x, -.62, .02), (x, -.6, .4), (x, -.45, .82), (x, 0, .97), (x, .45, .82), (x, .6, .4), (x, .62, .02)], [.03] * 7, 5, SEIL)
    for i in range(9):  # gerollte Markise
        stange(n, (-.8 + i * .2, .05, 1.08), (-.6 + i * .2, .05, 1.08), .14, a if i % 2 else b, 8)
    fertig(n, "KaraBuendel%d" % k)

# ---- Wimpel: Pfahl und eine Schnur bis x = 4.2
n = neu(20); stange(n, (0, 0, 0), (0, 0, 2.7), .07, HOLZ, 6, .05); n.kugel((0, 0, 2.75), .1, 6, 4, GOLD); fertig(n, "KaraPfahl")
n = neu(21); L = 4.2
pk = lambda t: Vector((t * L, 0, 2.62 - .5 * 4 * t * (1 - t)))
n.rohr([pk(i / 10) for i in range(11)], [.018] * 11, 4, SEIL)
for i in range(9):
    p = pk((i + .6) / 9.8); c = (ROT, GELB, TUERKIS, CREME, LILA)[i % 5]
    n.tri(p + Vector((-.16, 0, 0)), p + Vector((0, .03, -.36)), p + Vector((.16, 0, 0)), c)
fertig(n, "KaraWimpel")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "schau198.glb"), list(out.values()))
if len(sys.argv) > 1:
    for name, o in out.items(): render_icon(os.path.join(sys.argv[1], name + ".png"), [o], 420, cam_dir=(.6, 1.6, .5))
