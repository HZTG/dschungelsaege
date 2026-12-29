# Runde 215 "Leute": Eichhörnchen Rudi Pump mit seinen Verkleidungen, Flohzirkus im Bauchladen, Eiswagen, Pizza-Tisch, Werkstatt vom großen Erfinder,
# Blatt-Schirm der Fledermäuse -> models/leute215.glb. Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/leute215.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0)); Z = Vector((0, 0, 1))
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('d9402f'); GOLD = lin('ffc93c'); BLAU = lin('3f7fd0'); ROSA = lin('ff9ec4')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); HELL = lin('c99a62'); GRUEN = lin('6fae3a'); GRUEN2 = lin('4f8a2e'); METALL = lin('b9c2c9'); MET2 = lin('7d8890'); KUPFER = lin('d08a4e'); PAPIER = lin('f4e8c6'); MINT = lin('9fe0c4')
FELL = bunt(lin('cf6a30'), lin('bb5826')); FELL2 = bunt(lin('a8481c'), lin('943c16'))


def rad(n, m, r, dick, zaehne, col, achse=Y):
    q = [n.ring(Vector(m) + Vector(achse) * s * dick / 2, lambda i: r * (1.18 if i % 4 < 2 else .92), zaehne * 4, 0, achse) for s in (-1, 1)]
    n.loft(q, col, True, True)


def kasten(n, m, g, col, verj=1.0): brett(n, m, X, Y, g, col, verj)


# ---------------------------------------------------------------- Rudi (1 m groß, Gelenke: Kopf 0.62, Arme 0.5, Beine 0.16, Schwanz 0.2)
n = neu(1)
n.loft([n.ring((0, y, z), r, 10) for z, y, r in ((.08, 0, .1), (.14, 0, .2), (.28, 0, .235), (.44, 0, .19), (.58, 0, .12), (.64, 0, .08))], FELL, True, True)
n.loft([n.ring((0, y, z), lambda i, b=b: b, 7, 0, (0, 1, .1)) for z, y, b in ((.3, .1, .15), (.3, .215, .13), (.31, .25, .06))], CREME); fertig(n, "RudiLeib")
n = neu(2)                                                              # Kopf, Ursprung am Hals
n.kugel((0, .01, .17), .21, 10, 7, FELL, 0, 1, .95); n.kugel((0, .17, .1), .1, 8, 5, CREME, 0, 1, .8); n.klump((0, .27, .14), .035, DUNKEL)
for s in (-1, 1):
    n.blatt((s * .11, .02, .31), (s * .22, 0, 1), .25, .15, lin('b5521f'), .25, .05, 2); n.blatt((s * .11, .035, .32), (s * .2, .05, 1), .16, .08, ROSA, .2, 0, 1)
    n.kugel((s * .09, .165, .22), .062, 8, 5, WEISS); n.kugel((s * .085, .213, .225), .036, 7, 4, DUNKEL); n.kugel((s * .075, .243, .24), .012, 4, 3, glut(WEISS))
    n.klump((s * .16, .13, .1), .045, lin('ff8f6a'), .7)
    n.tri((s * .005, .262, .085), (s * .055, .256, .085), (s * .03, .262, .015), WEISS); n.tri((s * .055, .256, .085), (s * .005, .262, .085), (s * .03, .262, .015), WEISS)
fertig(n, "RudiKopf")
n = neu(3); n.rohr([(0, 0, 0), (0, .03, -.13), (0, .07, -.24)], [.06, .05, .042], 7, FELL, True, True); n.klump((0, .085, -.27), .055, lin('8a3a14')); fertig(n, "RudiArm")
n = neu(4); n.kugel((0, 0, -.02), .09, 7, 4, FELL, 0, 1, 1.0); n.loft([n.ring((0, .07, z), lambda i, f=f: f * (.16 if i in (1, 2) else .1), 6, 0) for z, f in ((-.16, .9), (-.12, 1.05), (-.07, .6))], lin('8a3a14'), True, True); fertig(n, "RudiBein")
n = neu(5); n.rohr([(0, 0, 0), (0, -.2, .06), (0, -.34, .3), (0, -.33, .58), (0, -.2, .78), (0, -.02, .8), (0, .06, .7)], [.07, .15, .21, .23, .2, .13, .03], 9, lambda p: (FELL if p.y < -.24 or p.z > .7 else FELL2)()); fertig(n, "RudiSchwanz")

# ---- Verkleidungen (Kopf-Sachen: Ursprung wie RudiKopf; Leib-Sachen: wie RudiLeib)
n = neu(6)                                                              # Nasenbrille mit Schnurrbart
for s in (-1, 1): n.rohr([Vector((s * .1 + math.sin(a) * .085, .27, .225 + math.cos(a) * .085)) for a in [i * TAU / 8 for i in range(9)]], [.016] * 9, 4, DUNKEL); n.loft([[Vector((s * x, y, z)) for x, y, z in ((0, .3, .1), (.1, .3, .12), (.2, .24, .07), (.24, .2, .12), (.12, .27, .05), (0, .29, .055))], [Vector((s * x, y + .03, z)) for x, y, z in ((0, .3, .1), (.1, .3, .12), (.2, .24, .07), (.24, .2, .12), (.12, .27, .05), (0, .29, .055))]], DUNKEL, True, True)
n.klump((0, .32, .15), .062, lin('ffb890')); stange(n, (-.03, .27, .23), (.03, .27, .23), .014, DUNKEL, 4); fertig(n, "RuNase")
n = neu(7)                                                              # Tante Gerdas Kopftuch
n.kugel((0, -.02, .17), .245, 10, 6, lambda p: hell(BLAU if (int(p.x * 14 + 20) + int(p.z * 14)) % 3 else WEISS, 1), .12, 1, .98); b = [i for i in range(len(n.f)) if (n.v[i * 3] + n.v[i * 3 + 1] + n.v[i * 3 + 2]).y / 3 > .085 and (n.v[i * 3] + n.v[i * 3 + 1] + n.v[i * 3 + 2]).z / 3 < .32]
n.v = [v for i in range(len(n.f)) if i not in b for v in n.v[i * 3:i * 3 + 3]]; n.c = [c for i, c in enumerate(n.c) if i not in b]; n.f = [(i * 3, i * 3 + 1, i * 3 + 2) for i in range(len(n.c))]
n.klump((0, .16, -.03), .055, BLAU)
for s in (-1, 1): n.blatt((0, .17, -.03), (s * 1, .3, -.5), .17, .1, BLAU, .2, .3, 1)
fertig(n, "RuTuch")
n = neu(8)                                                              # ihr Kleid mit Punkten
n.loft([n.ring((0, 0, z), lambda i, r=r, w=w: r * (1 + w * (i % 2)), 14) for z, r, w in ((.03, .34, .1), (.1, .33, .08), (.32, .27, .03), (.47, .215, 0), (.58, .15, 0))], lambda p: ROSA if (int(math.atan2(p.x, p.y) * 4 + 30) + int(p.z * 11)) % 4 else WEISS, False); fertig(n, "RuKleid")
n = neu(9)                                                              # falscher Rauschebart am Gummi
n.loft([n.ring((0, y, z), lambda i, r=r: r * (1 if i % 2 else .8), 10) for z, y, r in ((-.32, .2, .02), (-.2, .2, .09), (-.05, .19, .14), (.05, .17, .15), (.1, .15, .1))], bunt(WEISS, lin('dcdce4')), True, True); fertig(n, "RuBart")
n = neu(10)                                                             # Gips am Bein (Ursprung wie RudiBein)
n.rohr([(0, 0, .02), (0, .01, -.12)], [.12, .125], 8, WEISS, True, True); kasten(n, (0, .13, -.06), (.05, .012, .016), ROT); kasten(n, (0, .131, -.06), (.016, .012, .05), ROT); fertig(n, "RuGips")
n = neu(11); stange(n, (0, 0, 0), (0, 0, .62), .02, HELL, 5); stange(n, (-.1, 0, .64), (.1, 0, .64), .03, ROT, 5); fertig(n, "RuKruecke")
n = neu(12)                                                             # Busch, vorn schauen die Augen heraus
for i in range(13):
    w = i * 137.5; h = .16 + .062 * i; r = .33 * math.sin(math.pi * min(1, (i + 2) / 15)); p = P(w, r, h)
    if not (p.y > .12 and .6 < h < .95): n.klump(p, .24, lambda nn, q: hell(GRUEN if nn.z > .2 else GRUEN2, random.uniform(.88, 1.12)), .85)
for w, h in ((30, .95), (-40, .5), (75, .4), (-110, .8)): n.klump(P(w, .44, h), .05, ROSA)
fertig(n, "RuBusch")
n = neu(13)                                                             # Sack voll Nüsse, trägt er auf dem Rücken
SA = bunt(lin('c9a56a'), lin('b8935a')); n.loft([n.ring((0, 0, z), r, 9) for z, r in ((-.3, .16), (-.24, .27), (-.05, .3), (.14, .22), (.24, .1), (.27, .09))], SA, False, True); n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .15 * (i % 2)), 10) for z, r in ((.24, .1), (.36, .17))], SA, True); n.rohr([P(w, .1, .25) for w in range(0, 361, 45)], [.02] * 9, 4, ROT)
for w in (0, 100, 220): n.klump(P(w, .08, .37), .07, HOLZ)
fertig(n, "RuSack")
n = neu(14)                                                             # Schuldschein mit Pfote, Ursprung Mitte
n.loft([[Vector((x, y, z)) for x, z in ((-.15, -.2), (.15, -.2), (.15, .2), (-.15, .2))] for y in (-.006, .006)], PAPIER, True, True)
for i in range(4): kasten(n, (-.01, .009, .14 - i * .055), (.22 - .03 * (i % 2), .004, .016), HOLZ2)
n.klump((.06, .008, -.12), .03, ROT, .3)
for i in range(3): n.klump((.03 + i * .03, .008, -.075 - .012 * (i % 2 == 0)), .013, ROT, .5)
fertig(n, "Schein")
n = neu(15)                                                             # eine Nuss, gut zu sehen
n.loft([n.ring((0, 0, z), r, 8) for z, r in ((-.13, .02), (-.08, .09), (.02, .12), (.08, .11))], bunt(lin('b5763a'), lin('a5682e')), True, True); n.loft([n.ring((0, 0, z), r, 8) for z, r in ((.06, .135), (.1, .13), (.15, .07), (.17, .02))], bunt(HOLZ2, HOLZ), True, True); stange(n, (0, 0, .16), (.02, 0, .22), .015, HOLZ2, 4); fertig(n, "Nuss")
n = neu(16)                                                             # Zettel-Stapel für die Gläubiger-Versammlung: kleiner Richterhammer
stange(n, (0, 0, 0), (0, 0, .34), .02, HELL, 5); n.rohr([(-.12, 0, .36), (.12, 0, .36)], [.07, .07], 8, HOLZ, True, True); fertig(n, "Hammer")

# ---------------------------------------------------------------- Flohzirkus: Bauchladen, hängt vor dem Bauch (Ursprung Mitte Platte)
n = neu(20)
kasten(n, (0, 0, -.05), (.95, .62, .07), HOLZ); n.loft([n.ring((0, 0, z), .27, 14) for z in (-.012, .03)], lambda p: ROT if int(math.atan2(p.x, p.y) * 7 / math.pi + 14) % 2 else WEISS, False); scheibe(n, .0, .26, 14, lin('e8c98a'))
for s in (-1, 1):
    stange(n, (s * .44, -.27, -.02), (s * .44, -.27, .52), .018, GOLD, 5); n.klump((s * .44, -.27, .55), .04, ROT)
    n.rohr([(s * .46, -.3, -.02), (s * .34, -.6, .35)], [.02, .02], 4, HOLZ2)
q = [Vector((x, -.27, z)) for x, z in ((-.44, .5), (-.22, .44), (0, .42), (.22, .44), (.44, .5))]
for i in range(4): a, b = q[i], q[i + 1]; c = (a + b) / 2 - Z * .11; n.tri(a, b, c, (ROT, GOLD, BLAU, ROT)[i]); n.tri(b, a, c, (ROT, GOLD, BLAU, ROT)[i])
kasten(n, (0, .32, -.045), (.8, .02, .12), GOLD); fertig(n, "FlohLaden")
n = neu(21); stange(n, (-.05, 0, 0), (-.05, 0, -.2), .005, WEISS, 3); stange(n, (.05, 0, 0), (.05, 0, -.2), .005, WEISS, 3); stange(n, (-.07, 0, -.2), (.07, 0, -.2), .011, GOLD, 5); fertig(n, "FlohTrapez")
n = neu(22); brett(n, (0, 0, 0), X, Y, (.26, .07, .018), BLAU); n.klump((-.11, 0, .014), .02, ROT, .3); n.klump((.11, 0, .014), .02, GOLD, .3); fertig(n, "FlohWippe")
n = neu(23); n.rohr([(0, -.09, .05), (0, .0, .09), (0, .1, .14)], [.04, .038, .045], 8, DUNKEL, True, True); [rad(n, (s * .05, 0, .04), .04, .02, 3, GOLD, X) for s in (-1, 1)]; fertig(n, "FlohKanone")
n = neu(24); n.kugel((0, 0, 0), .05, 8, 5, lambda p: ROT if int(math.atan2(p.x, p.y) * 4 / math.pi + 8) % 2 else WEISS); fertig(n, "FlohBall")

# ---------------------------------------------------------------- Eiswagen 2.4 x 1.3, Vorderseite +Y
n = neu(30)
kasten(n, (0, 0, .75), (2.1, .95, .8), MINT); kasten(n, (0, 0, 1.18), (2.25, 1.1, .07), WEISS); kasten(n, (0, .49, .75), (1.7, .03, .5), WEISS); kasten(n, (0, 0, .36), (2.0, .85, .06), HOLZ)
for x in (-.75, .75): rad(n, (x, .5, .34), .32, .07, 6, HOLZ); n.klump((x, .55, .34), .07, GOLD)
stange(n, (-.95, -.5, .7), (-1.0, -.9, .85), .03, HOLZ2); stange(n, (.95, -.5, .7), (1.0, -.9, .85), .03, HOLZ2)
stange(n, (-.85, -.3, 1.2), (-.85, -.3, 2.55), .035, WEISS); stange(n, (.85, -.3, 1.2), (.85, -.3, 2.55), .035, WEISS)
q = [[Vector((-1.2 + 2.4 * i / 8, y, z)) for i in range(9)] for y, z in ((-.65, 2.4), (-.25, 2.75), (.7, 2.3))]
for r0, r1 in zip(q, q[1:]):
    for i in range(8): c = ROSA if i % 2 else WEISS; n.viereck(r0[i], r0[i + 1], r1[i + 1], r1[i], c); n.viereck(r1[i], r1[i + 1], r0[i + 1], r0[i], hell(c, .8))
for i in range(8): a, b = q[2][i], q[2][i + 1]; m = (a + b) / 2 - Z * .16; c = ROSA if i % 2 else WEISS; n.tri(a, m, b, c); n.tri(a, b, m, c)
for i in range(6): n.loft([n.ring((-.75 + i * .3, .15, z), .11, 8) for z in (1.21, 1.27)], MET2, False)
n.rohr([(-.18, .515, .62), (0, .53, .62)], [.0, .0], 3, HELL); n.loft([n.ring((0, .55, z), r, 8) for z, r in ((.56, .01), (.8, .11))], HELL); n.klump((0, .55, .87), .11, ROSA, .9, .06)
for s in (-1, 1): n.loft([n.ring((s * .45, .55, z), r, 8) for z, r in ((.6, .01), (.78, .08))], HELL); n.klump((s * .45, .55, .83), .085, GRUEN if s > 0 else HOLZ, .9, .06)
fertig(n, "EisWagen")
n = neu(31); n.loft([n.ring((0, 0, z), r, 8) for z, r in ((-.16, .008), (.05, .06), (.065, .066))], lambda p: HELL if int(p.z * 40 + math.atan2(p.x, p.y) * 3 + 30) % 2 else lin('dfb277'), True); fertig(n, "EisTuete")
n = neu(32); n.kugel((0, 0, 0), .075, 9, 6, bunt(WEISS, a=.93, b=1.0), 0, 1, .9); n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 if i % 2 else .85), 10) for z, r in ((-.05, .07), (-.035, .085), (-.015, .073))], WEISS, False); fertig(n, "EisKugel")

# ---------------------------------------------------------------- Pizza
n = neu(40)
kasten(n, (0, 0, .8), (2.1, .85, .08), HELL)
for x in (-.92, .92):
    for y in (-.32, .32): kasten(n, (x, y, .38), (.1, .1, .76), HOLZ2)
kasten(n, (.72, -.12, .9), (.55, .5, .14), HOLZ); n.klump((.6, -.05, .99), .09, ROT); n.klump((.78, -.18, .99), .09, GRUEN); n.klump((.86, .02, .98), .07, GOLD); n.klump((.66, -.24, .98), .08, lin('b03a5c'))
stange(n, (-.95, .3, .86), (-.55, -.25, .87), .03, HOLZ, 6); fertig(n, "PizzaTisch")
n = neu(41); n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .02 * (i % 3)), 16) for z, r in ((0, .34), (.02, .385), (.05, .385), (.055, .34), (.035, .325))], bunt(lin('e8b871'), lin('dca55c')), False, True); scheibe(n, .036, .33, 16, ROT); fertig(n, "PizzaTeig")
n = neu(42); n.loft([[Vector((math.sin(i / 14 * TAU) * r * random.uniform(.85, 1.06), math.cos(i / 14 * TAU) * r * random.uniform(.85, 1.06), z)) for i in range(14)] for z, r in ((.036, .3), (.052, .26))], bunt(lin('ffd75a'), lin('ffe48c')), True); fertig(n, "PizzaKaese")
n = neu(43); w = [TAU / 8 * i / 4 - TAU / 16 for i in range(5)]                 # ein Achtel mit Rand, Spitze in der Mitte, zeigt nach +Y
def q43(r, z): return [Vector((math.sin(a) * r, math.cos(a) * r, z)) for a in w]
for (r0, z0, r1, z1, c) in ((.0, .03, .33, .03, ROT), (.0, .045, .29, .045, lin('ffd75a')), (.29, .045, .3, .03, lin('ffe48c')), (.325, .03, .335, .06, lin('e8b871')), (.335, .06, .385, .055, lin('dca55c')), (.385, .055, .385, .012, lin('e8b871')), (.385, .012, .0, .0, lin('dca55c'))):
    a, b = q43(r0, z0), q43(r1, z1)
    for i in range(4): n.viereck(a[i], b[i], b[i + 1], a[i + 1], hell(c, random.uniform(.94, 1.04))) if r0 and r1 else (n.tri(a[i], b[i], b[i + 1], c) if r1 else n.tri(a[i], b[i], a[i + 1], c))
for s in (0, 4):
    p = [Vector((math.sin(w[s]) * r, math.cos(w[s]) * r, z)) for r, z in ((0, 0), (.385, .012), (.385, .055), (.335, .06), (.3, .045), (0, .045))]
    for i in range(1, 5): n.tri(*((p[0], p[i], p[i + 1]) if s else (p[0], p[i + 1], p[i])), lin('e8c98a'))
fertig(n, "PizzaStueck")

# ---------------------------------------------------------------- Der große Erfinder: Bühne mit Maschine 4.6 x 3.4, Tafel hinten, Vorderseite +Y
n = neu(50)
for i in range(6): brett(n, (-2.05 + i * .82, 0, .06), X, Y, (.8, 3.2, .12), HELL if i % 2 else HOLZ)
for x in (-2.35, 2.35): kasten(n, (x, -1.5, 1.35), (.14, .14, 2.7), HOLZ2)
kasten(n, (0, -1.5, 1.55), (4.6, .08, 1.6), HOLZ2); kasten(n, (0, -1.45, 2.45), (4.9, .2, .14), HOLZ)
for i in range(10): x = -1.8 + (i % 5) * .9; z = 1.95 - (i // 5) * .75; kasten(n, (x, -1.445, z), (.6, .02, .56), lin('4a3324'))
kasten(n, (-1.75, -.75, .72), (1.0, .65, .08), HELL); kasten(n, (-1.75, -.75, .4), (.85, .5, .58), HOLZ); n.klump((-2.0, -.7, .83), .09, METALL); stange(n, (-1.7, -.6, .78), (-1.45, -.8, .8), .025, ROT, 5); rad(n, (-1.65, -.9, .85), .1, .04, 4, GOLD, Z); fertig(n, "ErfBuehne")
n = neu(51)                                                             # die Maschine, Ursprung Mitte am Boden der Bühne
n.loft([n.ring((0, 0, z), r, 10) for z, r in ((0, .62), (.1, .68), (.75, .7), (1.05, .5), (1.12, .3))], lambda p: hell(KUPFER if int(math.atan2(p.x, p.y) * 5 / math.pi + 10) % 2 else METALL, random.uniform(.92, 1.08)), True)
for z in (.14, .72): n.rohr([P(w, .7, z) for w in range(0, 361, 30)], [.035] * 13, 4, GOLD)
n.kugel((0, .6, .5), .24, 10, 5, glut(lin('8fe8ff'), .8), 0, 1, 1); n.rohr([Vector((math.sin(a) * .25, .68, .5 + math.cos(a) * .25)) for a in [i * TAU / 10 for i in range(11)]], [.04] * 11, 5, GOLD)
n.rohr([(-.45, -.2, .8), (-.75, -.25, 1.3), (-.6, -.2, 1.65), (-.35, -.1, 1.7)], [.09, .09, .1, .14], 7, MET2); n.rohr([(.6, 0, .5), (1.0, .05, .55), (1.12, .2, .8)], [.1, .1, .16], 7, MET2)
for s in (-1, 1): n.klump((s * .3, .62, .18), .05, glut(ROT if s < 0 else GRUEN))
kasten(n, (.95, .1, .12), (.5, .5, .12), HOLZ); fertig(n, "ErfMaschine")
n = neu(52); n.loft([n.ring((0, 0, z), r, 10) for z, r in ((0, .1), (.12, .13), (.4, .42), (.46, .43))], lambda p: hell(ROT if p.z > .38 else GOLD, 1), False); n.loft([n.ring((0, 0, z), r, 10)[::-1] for z, r in ((.12, .12), (.45, .41))], lin('7a4a20'), False); fertig(n, "ErfTrichter")
n = neu(53); rad(n, (0, 0, 0), .3, .08, 7, bunt(GOLD, lin('e0a82c'))); rad(n, (0, .05, 0), .12, .06, 4, MET2); fertig(n, "ErfRad")
n = neu(54); stange(n, (0, 0, 0), (0, 0, .5), .03, METALL, 6); n.klump((0, 0, .55), .09, ROT, 1, .04); fertig(n, "ErfHebel")
n = neu(55); kasten(n, (0, 0, 0), (.5, .02, .46), PAPIER); rad(n, (-.08, .015, .03), .1, .01, 5, BLAU); kasten(n, (.12, .013, -.02), (.12, .006, .2), BLAU); n.klump((.15, .012, -.16), .05, GOLD, 1, .04); kasten(n, (0, .013, .19), (.36, .006, .03), HOLZ2); fertig(n, "ErfPatent")

# ---------------------------------------------------------------- Schirm: großes Blatt an zwei Stielen, Ursprung Mitte
n = neu(60)
kr = [[Vector((math.sin(i / 12 * TAU) * r * (1 + .06 * (i % 2)), math.cos(i / 12 * TAU) * r * .8 * (1 + .06 * (i % 2)), z)) for i in range(12)] for r, z in ((.95, -.16), (.6, .02), (.2, .1))]
GR = lambda p: hell(GRUEN if int(math.atan2(p.x, p.y) * 6 / math.pi + 12) % 2 else GRUEN2, 1)
n.loft(kr, GR, True); n.loft([k[::-1] for k in kr], lambda p: hell(GRUEN2, .8), True)
for s in (-1, 1): n.rohr([(s * .05, 0, .1), (s * .5, 0, .06), (s * .9, 0, -.13)], [.03, .025, .015], 4, lin('b8d878'))
fertig(n, "Schirm")

if len(sys.argv) > 1:
    objs = []
    for i, name in enumerate(out):
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); g = max(k.dimensions) or 1; c = sum((Vector(b) for b in k.bound_box), Vector()) / 8
        k.matrix_world = T((-(i % 9) * 2.0, 0, -(i // 9) * 2.1)) @ R(-.45, 4, 'Z') @ Matrix.Scale(1.6 / g, 4) @ T(-c); objs.append(k)
    rudi = lambda dx, extra: [(T((dx, 0, 2.4)) @ xf, nm) for nm, xf in [("RudiLeib", EINS), ("RudiKopf", T((0, 0, .62))), ("RudiArm", T((-.17, .02, .5))), ("RudiArm", T((.17, .02, .5))), ("RudiBein", T((-.11, .03, .16))), ("RudiBein", T((.11, .03, .16))), ("RudiSchwanz", T((0, -.12, .16)))] + extra]
    for xf, nm in rudi(0, []) + rudi(-1.3, [("RuNase", T((0, 0, .62)))]) + rudi(-2.6, [("RuTuch", T((0, 0, .62))), ("RuKleid", EINS)]) + rudi(-3.9, [("RuBart", T((0, 0, .62))), ("RuGips", T((.11, .03, .16)))]) + rudi(-5.2, [("RuBusch", EINS)]) + rudi(-6.5, [("RuSack", T((0, -.38, .6)))]):
        k = out[nm].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = R(-.35, 4, 'Z') @ T((0, 0, 0)) @ xf if False else xf @ EINS; objs.append(k)
    render_icon(os.path.join(sys.argv[1], "leute215.png"), objs, 1500, cam_dir=(.35, 1, .22)); print(list(enumerate(out)))
else:
    raus(os.path.join(D, "..", "models", "leute215.glb"), list(out.values()))
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
