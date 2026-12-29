# Runde 219 "Leute": Quatschplatz (Bühne mit Dach und Vorhang, Programm-Tafel) und die Requisiten für Beschwerde-Stelle, Gericht, Wahrsagerin,
# Talentshow, Zauberer und Verkäufer -> models/leute219.glb. Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/leute219.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0)); Z = Vector((0, 0, 1))
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('c8382c'); GOLD = lin('ffc93c'); BLAU = lin('3f7fd0'); LILA = lin('7a4fc0'); ROSA = lin('ff9ec4')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); HELL = lin('c99a62'); GRUEN = lin('6fae3a'); METALL = lin('b9c2c9'); MET2 = lin('7d8890'); PAPIER = lin('f4e8c6')


def kasten(n, m, g, col, verj=1.0): brett(n, m, X, Y, g, col, verj)


def stoffbahn(n, x0, x1, y, z0, z1, falten, c1, c2, tief=.07):
    """Vorhang mit Falten, vorn sichtbar (+Y) und hinten"""
    k = falten * 4; reihen = []
    for z, f in ((z0, 1.0), ((z0 + z1) / 2, .75), (z1, .55)):
        reihen.append([Vector((x0 + (x1 - x0) * i / k, y + math.sin(i / 4 * TAU) * tief * f, z)) for i in range(k + 1)])
    for a, b in zip(reihen, reihen[1:]):
        for i in range(k):
            c = hell(c1 if i % 4 in (0, 1) else c2, random.uniform(.94, 1.05))
            n.viereck(a[i + 1], a[i], b[i], b[i + 1], c); n.viereck(a[i], a[i + 1], b[i + 1], b[i], hell(c2, .8))


# ---------------------------------------------------------------- Bühne 5.2 breit, vorn y = -0.2, hinten y = -2.6 (Godot z 0.2 bis 2.6), Dach zum Draufstehen auf 2.95
n = neu(1)
for i in range(8): kasten(n, (-2.24 + i * .64, -1.4, .19), (.62, 2.4, .1), hell(HELL if i % 2 else HOLZ, random.uniform(.93, 1.06)))
kasten(n, (0, -.24, .08), (5.1, .07, .16), HOLZ2); kasten(n, (0, -2.55, .08), (5.1, .07, .16), HOLZ2)
for s in (-1, 1): kasten(n, (s * 2.52, -1.4, .08), (.07, 2.3, .16), HOLZ2)
for i in range(5): n.klump((-2.2 + i * 1.1, -.185, .1), .055, GOLD if i % 2 else ROT, .9)
for s in (-1, 1):
    for y in (-.36, -2.42): kasten(n, (s * 2.45, y, 1.56), (.16, .16, 2.66), HOLZ if y > -1 else HOLZ2); n.klump((s * 2.45, y + .0, .32), .13, GOLD, .6)
stoffbahn(n, -2.38, 2.38, -2.42, .26, 2.72, 7, LILA, lin('5c38a0'))
for s in (-1, 1):                                                       # seitliche Vorhänge, gerafft
    stoffbahn(n, s * 2.4 if s < 0 else 1.78, -1.78 if s < 0 else 2.4, -.5, .28, 2.7, 2, ROT, lin('9c2820'), .06)
    n.rohr([(s * 1.74, -.42, 1.25), (s * 2.1, -.36, 1.12), (s * 2.42, -.42, 1.3)], [.035, .045, .035], 5, GOLD)
kasten(n, (0, -1.4, 2.88), (5.5, 2.75, .12), HOLZ2)                       # Dach
for i in range(11): kasten(n, (-2.5 + i * .5, -1.4, 2.96), (.47, 2.75, .05), hell(HELL, random.uniform(.85, 1.02)))
for i in range(11):                                                     # Zacken-Blende vorn
    x = -2.5 + i * .5; c = (ROT, CREME)[i % 2]
    q = [Vector((x - .25, .0, 2.98)), Vector((x + .25, .0, 2.98)), Vector((x + .25, .0, 2.62)), Vector((x, .0, 2.42)), Vector((x - .25, .0, 2.62))]
    for a in ((0, 2, 1), (0, 4, 2), (4, 3, 2)): n.tri(q[a[0]], q[a[1]], q[a[2]], c); n.tri(q[a[0]], q[a[2]], q[a[1]], hell(c, .75))

fertig(n, "QuBuehne")

n = neu(2)                                                              # Namensschild über der Blende
kasten(n, (0, 0, 0), (2.5, .09, .5), HOLZ2); kasten(n, (0, .035, 0), (2.36, .06, .38), PAPIER)
for s in (-1, 1): n.klump((s * 1.25, .02, 0), .17, GOLD, .9); n.klump((s * 1.25, .13, 0), .09, ROT)
fertig(n, "QuSchild")

n = neu(3)                                                              # Programm-Tafel 1.3 x 2.0 auf zwei Beinen, Ursprung Boden
for s in (-1, 1): kasten(n, (s * .55, 0, .95), (.1, .1, 1.9), HOLZ2)
kasten(n, (0, .02, 1.22), (1.24, .07, 1.2), HOLZ); kasten(n, (0, .045, 1.22), (1.1, .06, 1.06), lin('2c4a3c'))
n.rohr([(-.78, 0, 1.86), (0, 0, 2.16), (.78, 0, 1.86)], [.07, .09, .07], 6, ROT, True, True); n.klump((0, 0, 2.2), .12, GOLD)
fertig(n, "QuTafel")

n = neu(4)                                                              # Pult: Amt, Richter, Wahrsagerin, Verkäufer
kasten(n, (0, 0, .92), (1.75, .74, .09), HELL); kasten(n, (0, .26, .45), (1.55, .06, .86), HOLZ); kasten(n, (0, .3, .45), (1.2, .04, .56), HOLZ2)
for s in (-1, 1): kasten(n, (s * .74, -.02, .44), (.08, .56, .88), HOLZ2)
n.klump((0, .33, .45), .12, GOLD, .9, .06); fertig(n, "QuPult")

n = neu(5)                                                              # Riesen-Stempel, Ursprung unten
kasten(n, (0, 0, .05), (.34, .22, .1), ROT); kasten(n, (0, 0, .13), (.3, .18, .07), HOLZ); stange(n, (0, 0, .15), (0, 0, .4), .035, HOLZ2, 6); n.klump((0, 0, .45), .085, HOLZ)
fertig(n, "QuStempel")
n = neu(6)                                                              # Papierberg
for i in range(9): brett(n, (random.uniform(-.03, .03), random.uniform(-.03, .03), .025 + i * .045), (math.cos(i * 1.7) , math.sin(i * 1.7) * .25, 0), (-math.sin(i * 1.7) * .25, math.cos(i * 1.7), 0), (.36, .27, .04), hell(PAPIER, random.uniform(.88, 1.05)))
fertig(n, "QuPapier")

n = neu(7)                                                              # Anklagebank: kleiner Zaun, Ursprung Boden, offen nach hinten
for i in range(7): stange(n, (-.6 + i * .2, .42, 0), (-.6 + i * .2, .42, .62), .028, HOLZ, 5)
for s in (-1, 1):
    for y in (.2, -.05, -.3): stange(n, (s * .6, y, 0), (s * .6, y, .62), .028, HOLZ, 5)
    kasten(n, (s * .6, .05, .65), (.08, .82, .07), HOLZ2)
kasten(n, (0, .42, .65), (1.28, .09, .07), HOLZ2); fertig(n, "QuAnklage")

n = neu(8)                                                              # Kristallkugel auf Kissen
n.loft([n.ring((0, 0, z), r, 10) for z, r in ((0, .2), (.06, .24), (.12, .16))], LILA, True, True)
for w in range(4): n.klump(P(w * 90 + 45, .22, .04), .04, GOLD)
n.kugel((0, 0, .34), .25, 11, 7, lambda p: glut(lin('8fd8ff') if math.sin(p.z * 14 + p.x * 9) > .1 else lin('c08cff'), 1.0)); n.kugel((.09, .16, .44), .045, 6, 4, glut(WEISS)); fertig(n, "QuKugel")

n = neu(9)                                                              # Zauberkiste 1 x .9 x 2.1, vorn offen (Tür extra)
kasten(n, (0, -.43, 1.05), (1.0, .05, 2.0), BLAU); kasten(n, (0, 0, .04), (1.06, .94, .08), HOLZ2); kasten(n, (0, 0, 2.08), (1.1, .98, .1), LILA)
for s in (-1, 1): kasten(n, (s * .49, 0, 1.05), (.05, .88, 1.98), LILA); [n.klump((s * .53, -.25 + .25 * i, .5 + .55 * i), .06, GOLD) for i in range(3)]
n.klump((0, 0, 2.22), .13, GOLD); fertig(n, "QuKiste")
n = neu(10)                                                             # Tür, Ursprung = Angel links unten
kasten(n, (.49, 0, 1.0), (.98, .05, 1.95), LILA); kasten(n, (.49, .02, 1.0), (.8, .04, 1.72), BLAU)
def stern(m, r, c):
    p = [Vector((m[0] + math.sin(i / 10 * TAU) * r * (1 if i % 2 == 0 else .45), m[1], m[2] + math.cos(i / 10 * TAU) * r * (1 if i % 2 == 0 else .45))) for i in range(10)]
    for i in range(10): n.tri(Vector(m), p[(i + 1) % 10], p[i], c); n.tri(Vector(m), p[i], p[(i + 1) % 10], c)
stern((.49, .05, 1.25), .26, GOLD); stern((.25, .05, .7), .12, CREME); stern((.74, .05, .62), .14, GOLD); stern((.75, .05, 1.65), .09, CREME); n.klump((.88, .05, 1.0), .05, GOLD); fertig(n, "QuTuer")

n = neu(11)                                                             # leerer Sockel mit Kissen und Preisschild
n.loft([n.ring((0, 0, z), r, 8) for z, r in ((0, .24), (.06, .24), (.08, .17), (.78, .15), (.8, .23), (.87, .23))], bunt(CREME, lin('ece0c4')), True, True)
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 if i % 2 else .92), 8) for z, r in ((.87, .15), (.92, .2), (.97, .15))], ROT, True, True)
brett(n, (0, .24, .66), X, Y, (.26, .02, .16), PAPIER); fertig(n, "QuSockel")

n = neu(12)                                                             # Pokal: der Goldene Quatschkopf (lacht, schielt)
kasten(n, (0, 0, .06), (.34, .34, .12), HOLZ2); n.loft([n.ring((0, 0, z), r, 10) for z, r in ((.12, .12), (.16, .05), (.26, .05), (.3, .13))], GOLD)
n.kugel((0, 0, .5), .24, 9, 6, bunt(GOLD, lin('ffb92a')))
for s in (-1, 1): n.kugel((s * .09, .19, .57), .062, 6, 4, WEISS); n.kugel((s * .07, .24, .58 + s * .02), .028, 6, 4, DUNKEL); n.rohr([(s * .22, 0, .56), (s * .4, 0, .6), (s * .38, 0, .42), (s * .22, 0, .4)], [.03] * 4, 3, GOLD)
n.rohr([(-.12, .2, .43), (0, .24, .37), (.12, .2, .43)], [.022, .035, .022], 5, ROT); n.klump((0, .25, .49), .04, lin('ff8f3a')); fertig(n, "QuPokal")

n = neu(13)                                                             # Eimer (kippt über dem Falschen aus), Ursprung Mitte
n.loft([n.ring((0, 0, z), r, 10) for z, r in ((-.16, .13), (.16, .19), (.16, .165), (-.1, .12))], bunt(METALL, MET2), True, False); scheibe(n, .1, .165, 10, lin('5fb4ea'))
n.rohr([(-.18, 0, .15), (-.1, 0, .33), (.1, 0, .33), (.18, 0, .15)], [.012] * 4, 4, MET2); fertig(n, "QuEimer")

n = neu(14)                                                             # Zeitung vom Pechvogel, Ursprung Mitte, aufgeschlagen
for s in (-1, 1):
    a = Vector((0, .0, 0)); b = Vector((s * .27, -.07, 0)); u = Z * .2
    p = [a - u, b - u, b + u, a + u]
    n.viereck(*(p if s < 0 else p[::-1]), PAPIER); n.viereck(*(p[::-1] if s < 0 else p), hell(PAPIER, .9))
    for i in range(4): brett(n, (s * .135, -.03, .11 - i * .07), (s * .27, -.07, 0), (0.07, .27 * s, 0), (.18, .006, .022), MET2)
fertig(n, "QuZeitung")

n = neu(15)                                                             # Pfotenabdruck, liegt flach auf dem Boden
PF = lin('5a4030')
def fleck(x, y, r): n.loft([[Vector((x + math.cos(i / 7 * TAU) * r, y + math.sin(i / 7 * TAU) * r, .012)) for i in range(7)]], PF, True)
fleck(0, -.03, .075); [fleck(math.sin(w) * .12, .02 + math.cos(w) * .09, .034) for w in (-.95, -.32, .32, .95)]; fertig(n, "QuPfote")

n = neu(16)                                                             # Hinweis-Schildchen auf einem Stab
stange(n, (0, 0, 0), (0, 0, .75), .03, HOLZ2, 5); kasten(n, (0, .03, .86), (.8, .04, .36), PAPIER); kasten(n, (0, .01, .86), (.86, .04, .42), ROT); fertig(n, "QuHinweis")
n = neu(17)                                                             # Glocke auf dem Dach mit Galgen
for s in (-1, 1): kasten(n, (s * .32, 0, .42), (.08, .08, .84), HOLZ2)
kasten(n, (0, 0, .86), (.8, .1, .09), HOLZ); fertig(n, "QuGestell")
n = neu(18); n.loft([n.ring((0, 0, z), r, 12) for z, r in ((0, .05), (-.05, .12), (-.22, .15), (-.34, .22), (-.36, .22), (-.33, .17))], bunt(GOLD, lin('f5b52a')), True, True); n.klump((0, 0, -.38), .055, HOLZ2); fertig(n, "QuGlocke")

if len(sys.argv) > 1:
    objs = []
    for i, name in enumerate(out):
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); g = max(k.dimensions) or 1; c = sum((Vector(b) for b in k.bound_box), Vector()) / 8
        k.matrix_world = T((-(i % 6) * 2.0, 0, -(i // 6) * 2.1)) @ R(-.35, 4, 'Z') @ Matrix.Scale(1.7 / g, 4) @ T(-c); objs.append(k)
    render_icon(os.path.join(sys.argv[1], "leute219.png"), objs, 1400, cam_dir=(.3, 1, .25)); print(list(enumerate(out)))
else:
    raus(os.path.join(D, "..", "models", "leute219.glb"), list(out.values()))
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
