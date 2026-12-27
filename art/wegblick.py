# Runde 209: ein bewegter Blickfang am Wegrand für die Zonen 21 bis 25 (wegblick.gd) -> models/wegblick.glb
# 21 Klapperbambus und Papierschirm, 22 Goldpfau, 23 Sternen-Uhr, 24 Regenbogen-Kreisel, 25 Alter Steinkopf
# Platz: Kreis mit 2,2 m. Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/wegblick.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0))
GRAU = lin('9a978c'); GRAU2 = lin('6f6e69'); MOOS = lin('6f9a3a'); MOOS2 = lin('4f7d33')
BAMB = lin('b7c552'); BAMB2 = lin('86a03c'); SEIL = lin('d9bf86'); HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26')
ROT = lin('d8433f'); ROSA = lin('ff9fc0'); CREME = lin('fff1d8'); WASSER = lin('6fd0e0')
GOLD = lin('ffc93c'); GOLD2 = lin('d99a1e'); BLAU = lin('2257c8'); BLAU2 = lin('17398f'); TUERK = lin('25c8c0'); DUNKEL = lin('1b1620')


def stein(moos=.5): return lambda n, p: MOOS if n.z > moos else (GRAU if n.z > -.1 else GRAU2)
def fels(n, m, r, platt=.75, moos=.55): n.klump(m, r, stein(moos), platt, .18)


# ---------------------------------------------------------------- 21 Kirschblütengarten
n = neu(21)
for i in range(9):                                  # Becken: Steine im Kreis
    p = P(i * 40, .98); fels(n, (p.x + .35, p.y + .45, .2), .36)
scheibe(n, .3, .92, 14, WASSER, (.35, .45))
for i in range(6): p = P(i * 63, .25 + .1 * i); n.klump((p.x + .35, p.y + .45, .32), .06, bunt(ROSA, CREME), .3)
for s in (-1, 1): stange(n, (.35 + s * .3, -.75, 0), (.35 + s * .3, -.75, 1.35), .075, BAMB2, 7)   # Gestell der Wippe
stange(n, (-.05, -.75, 1.05), (.75, -.75, 1.05), .04, HOLZ2, 6)
stange(n, (.35, -1.75, 0), (.35, -1.75, 2.0), .1, BAMB, 8)                                        # Zulauf
stange(n, (.35, -1.85, 1.78), (.35, -1.0, 1.62), .075, BAMB2, 7)
stange(n, (.35, -.99, 1.6), (.35, -.96, 1.28), .035, glut(lin('9fe6f2')), 5)                     # Wasserstrahl
fels(n, (.35, -1.45, .2), .34); fels(n, (1.3, -.9, .16), .3); fels(n, (-1.45, -.5, .2), .34)
n.loft([n.ring((-1.2, .9, z), r, 6) for z, r in ((0, .3), (.18, .3), (.22, .16), (.75, .14), (.8, .34), (.92, .34))], GRAU)   # Steinlaterne
n.loft([n.ring((-1.2, .9, z), .2, 6) for z in (.92, 1.22)], glut(lin('ffd98a')))
n.loft([n.ring((-1.2, .9, z), r, 6) for z, r in ((1.22, .46), (1.3, .42), (1.52, .1), (1.66, .05))], GRAU2)
stange(n, (-1.05, -.95, 0), (-1.05, -.95, 3.0), .07, HOLZ, 7)                                       # Mast vom Schirm
fertig(n, "KirschFest")
n = neu(22)                                          # Wippe: Drehpunkt im Ursprung, vorne offen über dem Becken
n.rohr([(0, -.62, 0), (0, -.3, 0), (0, .3, 0), (0, .98, 0)], [.13, .145, .145, .13], 9, lambda *_: BAMB)
for y in (-.55, -.05, .5): n.rohr([(0, y - .03, 0), (0, y + .03, 0)], [.165, .165], 9, BAMB2)
n.loft([n.ring((0, .985, 0), .1, 9, 0, Y)], DUNKEL)
fertig(n, "KirschWippe")
n = neu(23)                                          # Papierschirm, dreht sich um den Mast
k = 14; o = Vector((0, 0, .62)); rand = [P(i * 360 / k, 1.75, -.12 if i % 2 else 0) for i in range(k)]; mi = [P(i * 360 / k, .95, .4) for i in range(k)]
for i in range(k):
    j = (i + 1) % k; c = ROT if i % 2 else ROSA
    n.tri(o, mi[j], mi[i], c); n.viereck(mi[i], mi[j], rand[j], rand[i], hell(CREME, 1.0) if i % 2 else c)
    n.tri(o - HOCH * .05, mi[i] - HOCH * .05, mi[j] - HOCH * .05, hell(c, .75)); n.viereck(rand[i] - HOCH * .03, rand[j] - HOCH * .03, mi[j] - HOCH * .05, mi[i] - HOCH * .05, hell(c, .75))
    stange(n, (0, 0, .1), mi[i] - HOCH * .06, .014, HOLZ2, 3)
    if i % 2 == 0: stange(n, rand[i], rand[i] - HOCH * .38, .012, SEIL, 3); n.klump(rand[i] - HOCH * .42, .075, bunt(ROSA, CREME))
n.klump((0, 0, .68), .11, GOLD)
fertig(n, "KirschSchirm")

# ---------------------------------------------------------------- 22 Goldener Hain: Pfau auf einem Stumpf
n = neu(30); W = lin('7a4a2c')
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .1 * (i % 2)), 12) for z, r in ((0, 1.35), (.25, 1.05), (.95, .95), (1.0, .9))], lambda *_: hell(W, random.uniform(.85, 1.1)))
scheibe(n, 1.01, .88, 12, lin('f0cf94')); scheibe(n, 1.02, .55, 12, lin('d9a860')); scheibe(n, 1.03, .3, 10, lin('f0cf94'))
for i in range(7): p = P(25 + i * 52, 1.55 + .15 * (i % 2)); n.klump((p.x, p.y, .08), .2, bunt(GOLD, GOLD2), .5)
for i in range(3): p = P(-35 + i * 35, 1.3); stange(n, (p.x, p.y, 0), (p.x, p.y, .3), .05, CREME, 6); n.kugel((p.x, p.y, .27), .16, 8, 3, ROT, .5, 1, .8)
fertig(n, "PfauFest")
n = neu(31)                                          # Leib: Füße im Ursprung
for s in (-1, 1):
    stange(n, (s * .16, 0, 0), (s * .14, -.04, .5), .035, GOLD2, 5)
    for w in (-30, 0, 30): stange(n, (s * .16, 0, .03), Vector((s * .16, 0, .02)) + P(w, .2), .02, GOLD2, 4)
n.loft([n.ring(m, r, 10, 0, d) for m, r, d in (((0, -.62, .62), .06, (0, 1, .1)), ((0, -.4, .7), .27, (0, 1, .1)), ((0, -.05, .78), .38, (0, 1, .2)), ((0, .25, .92), .33, (0, 1, .7)), ((0, .4, 1.2), .2, (0, .4, 1)), ((0, .44, 1.6), .13, (0, .1, 1)), ((0, .47, 1.85), .13, (0, .1, 1)))], lambda p: hell(BLAU if p.z < 1.15 else TUERK if p.z < 1.35 else BLAU, random.uniform(.85, 1.2)))
n.kugel((0, .5, 1.95), .2, 10, 6, BLAU)
n.rohr([(0, .66, 1.95), (0, .92, 1.88)], [.075, .01], 6, GOLD)
for s in (-1, 1):
    n.kugel((s * .125, .59, 2.0), .07, 8, 5, CREME); n.kugel((s * .15, .635, 2.0), .038, 6, 4, DUNKEL)
    n.blatt((s * .33, .15, .9), (s * .12, -1, -.05), .75, .42, TUERK, .15, .1, 3)
for w in (-40, -20, 0, 20, 40):
    e = Vector((math.sin(math.radians(w)) * .32, .42, 2.12 + math.cos(math.radians(w)) * .32)); stange(n, (0, .47, 2.1), e, .012, GOLD2, 3); n.klump(e, .055, TUERK)
fertig(n, "PfauLeib")
n = neu(32)                                          # eine Radfeder: steht nach oben, dreht sich um den Ursprung
stange(n, (0, 0, 0), (0, 0, 1.75), .025, GOLD2, 4, .015)
def flach(z, a, b, c, y, k=10, um=1): n.loft([[Vector((math.sin(i / k * TAU * um) * a, y, z + math.cos(i / k * TAU * um) * b)) for i in range(k)]], c, True)
um = [Vector((x, 0, z)) for x, z in ((0, .35), (.11, .9), (.24, 1.45), (.3, 1.8), (.2, 2.12), (0, 2.25), (-.2, 2.12), (-.3, 1.8), (-.24, 1.45), (-.11, .9))]
for i in range(10): n.tri(Vector((0, .02, 1.6)), um[(i + 1) % 10], um[i], hell(lin('2fb56a') if i % 2 else lin('55cf6e'), 1)); n.tri(Vector((0, -.02, 1.6)), um[i], um[(i + 1) % 10], lin('2a8f5a'))
for r, c, y in ((.21, GOLD, .035), (.145, TUERK, .05), (.085, BLAU2, .065)):
    v = [Vector((math.sin(i / 9 * TAU) * r, y, 1.85 + math.cos(i / 9 * TAU) * r)) for i in range(9)]
    for i in range(9): n.tri(Vector((0, y, 1.85)), v[(i + 1) % 9], v[i], c if r < .2 else glut(lin('ffb92e'), .8))
fertig(n, "PfauFeder")

# ---------------------------------------------------------------- 23 Sternenwald: Uhrwerk mit Planeten
n = neu(40); ST = lin('5a5f86'); ST2 = lin('454a6e')
n.loft([n.ring((0, 0, z), r, 8, .2) for z, r in ((0, 1.35), (.3, 1.35), (.34, 1.05), (.6, 1.0))], ST); scheibe(n, .6, 1.0, 8, ST2)
for i in range(8): p = P(i * 45, 1.2); n.klump((p.x, p.y, .36), .09, glut(lin('ffe9a0')))
n.loft([n.ring((0, 0, z), r, 8) for z, r in ((.6, .34), (.85, .18), (2.2, .13), (2.3, .22))], GOLD2)
n.kugel((0, 0, 2.62), .42, 12, 7, glut(lin('ffc64a')))
for i in range(10): d = P(i * 36, 1, .12 if i % 2 else -.12); a = Vector((0, 0, 2.62)); q = d.cross(HOCH).normalized() * .1; n.tri(a + d * .4 + q, a + d * .4 - q, a + d * .72, glut(lin('ffdf80'))); n.tri(a + d * .4 - q, a + d * .4 + q, a + d * .72, glut(lin('ffdf80')))
fertig(n, "UhrFest")
def arm(name, r, z, dicke, col, extra=None):
    n = neu(len(name)); n.rohr([n0 for n0 in ((0, 0, 0), (0, r * .6, 0), (0, r, z * .4), (0, r, z))], [.035] * 4, 5, GOLD2); n.rohr([(0, 0, -.06), (0, 0, .06)], [.2, .2], 10, GOLD)
    n.kugel((0, r, z + dicke * .9), dicke, 11, 7, col)
    if extra: extra(n, Vector((0, r, z + dicke * .9)))
    fertig(n, name)
def ring(n, m):
    q = [[m + Vector((math.cos(i / 18 * TAU) * r, math.sin(i / 18 * TAU) * r, math.cos(i / 18 * TAU) * r * .35)) for i in range(18)] for r in (.42, .68)]
    for i in range(18): j = (i + 1) % 18; n.viereck(q[0][i], q[0][j], q[1][j], q[1][i], GOLD); n.viereck(q[1][i], q[1][j], q[0][j], q[0][i], GOLD2)
def mond(n, m): stange(n, m, m + Vector((.42, .1, .3)), .015, GOLD2, 3); n.kugel(m + Vector((.42, .1, .3)), .1, 7, 4, glut(lin('fff3c4')))
arm("UhrArm1", 1.0, .35, .19, lambda p: lin('ff7a5c') if p.z > .5 else lin('d9503f'))
arm("UhrArm2", 1.5, .75, .28, lambda p: lin('4fc3ff') if (p.z * 7) % 1 < .55 else lin('8be08a'), mond)
arm("UhrArm3", 1.55, 1.75, .32, lambda p: lin('f7b8e8') if (p.z * 5) % 1 < .5 else lin('b884ff'), ring)

# ---------------------------------------------------------------- 24 Kristall-Hain: Regenbogen-Kreisel
BUNT = [lin(h) for h in ('ff5a5a', 'ff9d3c', 'ffe04a', '5be07a', '4ab4ff', 'b06bff')]
n = neu(50)
for i in range(11): p = P(i * 33, 1.25); fels(n, (p.x, p.y, .12), .34, .7, 2)
for i in range(6): p = P(i * 60 + 12, 1.2); kristall(n, p, (p.x * .28, p.y * .28, 1), .9 + .35 * (i % 2), .16, BUNT[i], hell(BUNT[i], 1.3))
scheibe(n, .16, 1.15, 12, glut(lin('bfe9ff'), .8)); scheibe(n, .18, .6, 12, glut(lin('ffffff'), .9))
fertig(n, "KreiselFest")
n = neu(51)                                          # Kern: Mitte im Ursprung, sechs bunte Seiten
q = [n.ring((0, 0, z), r, 6) for z, r in ((-1.15, .02), (-.1, .55), (.25, .55), (.95, .02))]
for a, b, f in zip(q, q[1:], (.8, 1.0, 1.25)):
    for i in range(6): j = (i + 1) % 6; n.viereck(a[i], a[j], b[j], b[i], glut(hell(BUNT[i], f), .85))
fertig(n, "KreiselKern")
n = neu(52)                                          # Ring aus Splittern
for i in range(12): p = P(i * 30, 1.35, .12 * (-1) ** i); kristall(n, p - HOCH * .22, (0, 0, 1), .44, .085, BUNT[i % 6], glut(hell(BUNT[i % 6], 1.3)), 5)
fertig(n, "KreiselRing")

# ---------------------------------------------------------------- 25 Uralt-Grenze: alter Steinkopf mit Moosbart
n = neu(60); SK = lin('a59a8c'); SK2 = lin('857b72')
def haut(p): return hell(SK if p.z > .8 else SK2, random.uniform(.9, 1.08))
def lage(z, b, t, y=0): return [Vector((x * b, y + yy * t, z)) for x, yy in ((-1, -.55), (-.55, -1), (.55, -1), (1, -.55), (1, .45), (.62, 1), (-.62, 1), (-1, .45))]
n.loft([lage(0, 1.5, 1.05), lage(.35, 1.4, 1.0), lage(1.05, 1.3, .88), lage(1.2, 1.34, .92)], haut)          # Kinn, Mund liegt davor
n.loft([lage(1.2, 1.34, .92), lage(2.0, 1.4, .92), lage(2.28, 1.45, 1.0), lage(2.75, 1.38, .95), lage(3.15, 1.05, .7, -.1), lage(3.3, .5, .35, -.15)], haut)
brett(n, (0, 1.02, 2.42), X, Y, (2.35, .42, .3), SK2, .9)                                                  # Stirnwulst
n.loft([[Vector((x * b, y, z)) for x, y in ((-1, .85), (1, .85), (1, .85 + t), (-1, .85 + t))] for z, b, t in ((1.32, .36, .52), (1.5, .33, .5), (2.35, .15, .2))], lambda *_: hell(SK, 1.06))   # Nase
for s in (-1, 1):
    n.loft([[Vector((s * .62 + math.sin(i / 10 * TAU) * r, .93 + y, 1.95 + math.cos(i / 10 * TAU) * r * .8)) for i in range(10)] for r, y in ((.33, 0), (.3, .02))], DUNKEL)
    n.loft([[Vector((s * 1.42 + s * x, y, z)) for x, y in ((0, -.3), (.24, -.2), (.24, .22), (0, .3))] for z in (1.35, 1.6, 2.25, 2.45)], SK2)          # Ohren
    for i in range(3): n.blatt((s * (.5 + .3 * i), -.1, 3.1 - .12 * i), (s * .5, .3, .8), .55, .2, bunt(MOOS, MOOS2)(), .2, .5, 2)
stange(n, (.1, -.2, 3.2), (.16, -.15, 3.8), .06, HOLZ, 5)                                                         # ein Bäumchen auf dem Kopf
for p in ((.16, -.15, 3.95), (.4, -.1, 3.8), (-.1, -.25, 3.8)): n.klump(p, .26, bunt(lin('b678e8'), lin('8d54c9')))
for i in range(5): p = P(-80 + i * 40, 1.72); fels(n, (p.x, p.y * .85, .1), .24)
fertig(n, "KopfFest")
n = neu(61)                                          # Unterkiefer mit Moosbart, Drehpunkt hinten oben
n.loft([[Vector((x * b, y, z)) for x, y in ((-1, 0), (1, 0), (.8, t), (-.8, t))] for z, b, t in ((-.62, .7, .34), (-.3, .92, .5), (0, .95, .5))], hell(SK, 1.02))
for i in range(6): brett(n, (-.62 + .25 * i, .38, .07), X, Y, (.2, .16, .16), CREME)
for i in range(9): x = -.8 + .2 * i; n.blatt((x, .47, -.12 - .1 * (i % 2)), (0, .35, -1), .62 + .25 * (1 - abs(x)), .24, bunt(MOOS, MOOS2)(), .2, .3, 2)
fertig(n, "KopfKiefer")
n = neu(62); n.kugel((0, 0, 0), .27, 10, 6, CREME, 0, 1, .85); n.kugel((0, .17, 0), .14, 9, 5, glut(lin('35e0c8'))); n.kugel((0, .255, 0), .07, 7, 4, DUNKEL); fertig(n, "KopfAuge")
n = neu(63); n.kugel((0, 0, 0), .32, 10, 6, hell(SK2, .95), .5, 1, .9); fertig(n, "KopfLid")                       # Halbkugel, klappt nach vorn zu

# kugel, loft und rohr fragen die Farbe mit dem Mittelpunkt, klump mit (Richtung, Punkt)
print("Dreiecke", {k: len(o.data.polygons) for k, o in out.items()})
raus(os.path.join(D, "..", "models", "wegblick.glb"), list(out.values()))
if len(sys.argv) > 1:
    def zeig(name, teile):
        objs = []
        for t, xf in teile: k = out[t].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
        render_icon(os.path.join(sys.argv[1], "wb_%s.png" % name), objs, 420, cam_dir=(.5, 1.7, .35))
    zeig("21", [("KirschFest", EINS), ("KirschWippe", T((.35, -.75, 1.05))), ("KirschSchirm", T((-1.05, -.95, 2.75)))])
    zeig("22", [("PfauFest", EINS), ("PfauLeib", T((0, .1, 1.02)))] + [("PfauFeder", T((0, -.45, 1.65)) @ R(math.radians(w), 4, 'Y')) for w in range(-80, 81, 20)])
    zeig("23", [("UhrFest", EINS), ("UhrArm1", T((0, 0, 1.0))), ("UhrArm2", T((0, 0, 1.3)) @ R(2.4, 4, 'Z')), ("UhrArm3", T((0, 0, 1.6)) @ R(4.5, 4, 'Z'))])
    zeig("24", [("KreiselFest", EINS), ("KreiselKern", T((0, 0, 2.2))), ("KreiselRing", T((0, 0, 2.15)))])
    zeig("25", [("KopfFest", EINS), ("KopfKiefer", T((0, .8, 1.12))), ("KopfAuge", T((.62, .86, 1.95))), ("KopfAuge", T((-.62, .86, 1.95)))])
