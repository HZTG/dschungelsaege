# Update 214 "Wald": Kleinzeug am Wegrand, Verstecke, Kisten zum Zerhauen, Mitbringsel aus dem Weltall -> models/wald214.glb
# Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/wald214.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0))
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('e0473c'); GOLD = lin('ffc93c'); BLAU = lin('3f7fd0')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); HELL = lin('c99a62'); SEIL = lin('d9bf86'); GRAU = lin('9a978c'); GRAU2 = lin('6f6e69'); METALL = lin('b9c2c9')
GRUEN = lin('6fae3a'); GRUEN2 = lin('4f8a2e'); MOOS = lin('6d9440'); SCHNITT = lin('e2bd84')
ST = bunt(GRAU, GRAU2, lin('87857c'))


def auge(n, m, r, vorn=Y, farbe=DUNKEL):
    n.kugel(m, r, 9, 5, WEISS); q = Vector(m) + vorn * r * .72; n.kugel(q, r * .55, 8, 5, farbe); n.kugel(q + vorn * r * .36 + Vector((r * .15, 0, r * .22)), r * .17, 5, 3, glut(WEISS))


def lofti(n, zr, k, col, dreh=0.0, m=(0, 0), wellig=0.0):
    n.loft([n.ring((m[0], m[1], z), lambda i, r=r: r * (1 + wellig * (i % 2)), k, dreh) for z, r in zr], col, True, True)


def gras(n, r, k=7, col=(GRUEN, GRUEN2)):
    for i in range(k): p = P(i * 360 / k + 12, r); n.blatt(p, (p.x * .5, p.y * .5, 1), random.uniform(.22, .4), .1, random.choice(col), .3, .2, 2)


# ---------------------------------------------------------------- Dinge zum Anfassen
n = neu(1); n.rohr([(0, 0, 0), (.04, .02, .6), (0, 0, 1.25)], [.035, .03, .03], 6, GRUEN)
for i in range(7): p = P(i * 51, .12); n.blatt(p, (p.x * 4, p.y * 4, .35), .75, .24, random.choice((GRUEN, GRUEN2)), .3, .2, 3)
fertig(n, "PusteStiel")
n = neu(2); n.kugel((0, 0, 0), .1, 8, 5, lin('b9a06a'))
for i in range(46):
    t = i / 46 * 2 - 1; w = i * 137.5; r = math.sqrt(1 - t * t); d = Vector((math.cos(math.radians(w)) * r, math.sin(math.radians(w)) * r, t))
    n.rohr([d * .1, d * .4], [.007, .007], 3, CREME); q = d.orthogonal().normalized()
    for j in range(3): n.blatt(d * .4, (d + Matrix.Rotation(j * TAU / 3, 3, d) @ q * .8), .15, .09, WEISS, .1, .2, 1)
fertig(n, "PusteKopf")
n = neu(3)
for j in range(3):
    d = Matrix.Rotation(j * TAU / 3, 3, 'Z') @ Vector((1, 0, .5)).normalized(); n.rohr([(0, 0, 0), (0, 0, .12)], [.008, .008], 3, CREME); n.blatt((0, 0, .12), d, .13, .08, WEISS, .1, .2, 1)
n.klump((0, 0, 0), .025, HOLZ); fertig(n, "PusteSamen")

n = neu(5); n.rohr([(0, 0, 0), (-.06, 0, .8), (.05, 0, 1.6), (.4, .05, 2.0), (.72, .05, 1.86)], [.07, .06, .05, .045, .03], 7, GRUEN2)
for i in range(5): p = P(i * 72, .08); n.blatt(p, (p.x * 6, p.y * 6, .5), .85, .3, random.choice((GRUEN, GRUEN2)), .3, .2, 3)
fertig(n, "GlockeStiel")
n = neu(6); LILA, LILA2 = lin('8a6bf0'), lin('6a4bd0')                 # Blüte hängt, Drehpunkt oben
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + (.16 if z < -.6 else 0) * (i % 2)), 12) for z, r in ((0, .07), (-.1, .22), (-.35, .3), (-.62, .42), (-.6, .36), (-.3, .24))], lambda p: hell(LILA if p.z > -.5 else lin('b9a2ff'), random.uniform(.9, 1.1)))
n.rohr([(0, 0, -.1), (0, 0, -.58)], [.02, .02], 5, GOLD); n.klump((0, 0, -.62), .075, glut(GOLD)); fertig(n, "GlockeBluete")

for i, (r, h) in enumerate(((.55, .34), (.44, .3), (.34, .27), (.25, .22), (.15, .18))):   # Steinmännchen, Ursprung unten
    n = neu(10 + i); lofti(n, ((0, r * .8), (h * .35, r), (h * .75, r * .92), (h, r * .6)), 9, ST, i * .7, wellig=.06)
    if i == 3:
        for s in (-1, 1): auge(n, (s * .09, .2, .14), .05)
        n.rohr([P(w, .25, z) for w, z in ((-20, .07), (0, .045), (20, .07))], [.012] * 3, 4, DUNKEL)
    if i == 4: n.blatt((0, 0, .16), (.3, 0, 1), .22, .1, GRUEN, .3, .2, 2)
    fertig(n, "Stein%d" % i)

n = neu(16)                                                             # Trommelstamm: liegender hohler Baum mit drei Fellen obenauf
n.loft([n.ring((x, 0, .5), lambda i, r=r: r * (1 + .05 * (i % 2)), 12, 0, X) for x, r in ((-1.35, .36), (-1.35, .5), (0, .54), (1.35, .5), (1.35, .36), (1.1, .3))], lambda p: hell(HOLZ, random.uniform(.85, 1.15)) if abs(p.x) < 1.3 else SCHNITT, True, True)
for i, r in enumerate((.36, .3, .24)):
    m = (-.85 + .85 * i, 0); lofti(n, ((.8, r * 1.02), (.98, r * 1.08)), 12, hell((ROT, GOLD, BLAU)[i], 1), m=m)
for s in (-1, 1): brett(n, (s * .8, 0, .06), X, Y, (.3, 1.1, .16), HOLZ2)
for i in range(7): n.klump((random.uniform(-1.2, 1.2), random.choice((-.5, .5)), .55 + random.random() * .2), .13, bunt(MOOS, GRUEN2), .5)
fertig(n, "Trommelstamm")
n = neu(17); lofti(n, ((0, 1.0), (.1, .96), (.14, .8)), 14, bunt(CREME, lin('f3dcae'), a=.96, b=1.04)); fertig(n, "TrommelFell")

n = neu(20); SK = lin('e7b98a')                                         # Schnecke: Fuß und Kopf, Haus extra
n.loft([n.ring((0, y, z), r, 9, 0, (0, 1, d)) for y, z, r, d in ((-1.0, .06, .05, 0), (-.6, .13, .22, 0), (0, .16, .3, 0), (.5, .2, .26, .3), (.8, .5, .2, 1), (.95, .8, .2, .6), (1.1, .9, .1, .2))], bunt(SK, hell(SK, .88)), True, True)
for s in (-1, 1): n.rohr([(s * .1, .95, .95), (s * .2, 1.05, 1.35)], [.04, .03], 5, SK); auge(n, (s * .2, 1.06, 1.4), .1)
n.rohr([P(w, .2, z) + Vector((0, .93, 0)) for w, z in ((-35, .8), (0, .73), (35, .8))], [.02] * 3, 4, HOLZ2)
fertig(n, "SchneckeLeib")
n = neu(21); H1, H2 = lin('d9623c'), lin('f2a24a')
def windung(p): d = Vector((0, p.y, p.z - .62)); w = math.atan2(d.z, d.y) / TAU; return hell(H1 if (d.length * 3.6 + w) % 1.0 < .5 else H2, random.uniform(.94, 1.06))
n.loft([n.ring((x, 0, .62), r, 16, 0, X) for x, r in ((-.3, .06), (-.29, .2), (-.24, .36), (-.12, .5), (.12, .5), (.24, .36), (.29, .2), (.3, .06))], windung, True, True); fertig(n, "SchneckeHaus")

n = neu(25); stange(n, (0, 0, 0), (0, 0, 2.0), .07, HOLZ, 7, .05); lofti(n, ((0, .32), (.12, .26)), 8, ST); gras(n, .33); n.klump((0, 0, 2.02), .1, GOLD); fertig(n, "WindradStab")
n = neu(26)                                                             # Rad, dreht sich um Y (Godot Z)
for i in range(8):
    w = i * TAU / 8; a = Vector((math.cos(w), 0, math.sin(w))); b = Vector((-math.sin(w), 0, math.cos(w))); c = (ROT, GOLD, BLAU, GRUEN)[i % 4]
    p, q, r = a * .08, a * .72 + b * .02, a * .5 + b * .4 + Y * .13
    n.tri(p, q, r, c); n.tri(p, r, q, hell(c, .75)); n.tri(p, r, a * .2 + b * .2, hell(c, 1.2)); n.tri(p, a * .2 + b * .2, r, hell(c, .8))
n.klump((0, .06, 0), .1, GOLD); fertig(n, "WindradRad")

n = neu(30); stange(n, (0, 0, 0), (0, 0, 1.35), .07, HOLZ2, 7); gras(n, .12)   # Vogelhaus mit rundem Loch
brett(n, (0, 0, 1.65), X, Y, (.62, .55, .6), lin('5fa8c9')); brett(n, (0, .02, 1.36), X, Y, (.75, .75, .06), HOLZ)
for s in (-1, 1):
    a, b = Vector((0, 0, 2.3)), Vector((s * .48, 0, 1.9)); d = (b - a).normalized(); brett(n, (a + b) / 2, d, Y, ((b - a).length + .06, .8, .07), ROT)
n.loft([[Vector((x, y, z)) for x, z in ((-.31, 1.95), (.31, 1.95), (0, 2.24))] for y in (-.27, .27)], lin('5fa8c9'), True, True)
n.loft([n.ring((0, y, 1.72), r, 12, 0, Y) for y, r in ((.275, .2), (.29, .17), (.285, .001))], lambda p: HOLZ if abs(p.y - .285) < .012 and (Vector((p.x, 0, p.z - 1.72)).length > .12) else DUNKEL)
stange(n, (0, .26, 1.47), (0, .45, 1.47), .025, HOLZ2, 5); fertig(n, "Vogelhaus")
n = neu(31); VG = lin('ffd23f')                                         # Vögelchen, Ursprung hinten am Loch
n.kugel((0, 0, 0), .15, 10, 6, VG, 0, 1, 1.05); n.loft([n.ring((0, y, 0), r, 5, 0, Y) for y, r in ((.13, .05), (.26, .005))], lin('ff8c2e'))
for s in (-1, 1): n.kugel((s * .07, .12, .05), .028, 6, 4, DUNKEL); n.blatt((s * .13, 0, .03), (s * .4, -1, -.2), .2, .13, lin('e6a91e'), .1, .1, 1)
for i in range(3): n.blatt((0, -.02, .14), ((i - 1) * .4, -.3, 1), .12, .05, ROT, .1, .1, 1)
fertig(n, "Hausvogel")

n = neu(35); PG = lin('3f8f6a')                                         # alte Pumpe mit Trog
lofti(n, ((0, .26), (.08, .24), (.1, .15), (1.1, .14), (1.14, .2), (1.24, .2), (1.4, .05)), 10, lambda p: hell(PG, random.uniform(.88, 1.12)))
n.rohr([(0, .1, .85), (0, .42, .87), (0, .5, .72)], [.07, .065, .07], 8, PG); brett(n, (0, .85, .2), X, Y, (.7, .62, .4), HOLZ); brett(n, (0, .85, .405), X, Y, (.56, .48, .01), lin('58b8e8')); gras(n, .32, 6)
fertig(n, "Pumpe")
n = neu(36); n.rohr([(0, 0, 0), (0, -.35, .12), (0, -.75, -.25)], [.035, .035, .03], 6, METALL); n.klump((0, -.78, -.28), .06, ROT); fertig(n, "PumpeHebel")
n = neu(37); n.kugel((0, 0, 0), .07, 7, 5, glut(lin('8fdcff'))); n.loft([n.ring((0, 0, z), r, 7) for z, r in ((.03, .055), (.14, .002))], glut(lin('8fdcff'))); fertig(n, "Tropfen")

n = neu(40)                                                             # Kicherpilze: drei Stück, der große hat ein Gesicht
lofti(n, ((0, .26), (.15, .2), (.62, .17), (.7, .2)), 10, bunt(CREME, lin('f0dfc0'), a=.96, b=1.04))
for s in (-1, 1): auge(n, (s * .085, .19, .5), .055); n.klump((s * .15, .15, .38), .035, lin('f29a9a'), .6)
n.rohr([P(w, .2, z) for w, z in ((-28, .39), (0, .33), (28, .39))], [.014] * 3, 4, DUNKEL); fertig(n, "KicherStiel")
n = neu(41); KH = lin('f25f8e')
n.loft([n.ring((0, 0, z), r, 14, .1) for z, r in ((.02, .15), (-.06, .5), (.03, .56), (.2, .47), (.36, .26), (.42, .04))], lambda p: CREME if p.z < 0 else hell(KH, random.uniform(.92, 1.1)))
for i in range(8): w = i * 137.5; t = .3 + .09 * i; q = P(w, .54 * math.cos(t), .03 + .4 * math.sin(t)); n.klump(q, .07, WEISS, .7)
fertig(n, "KicherHut")

n = neu(45); brett(n, (0, 0, .3), X, Y, (.75, .75, .5), lin('7a3b8f')); brett(n, (0, 0, .04), X, Y, (.86, .86, .08), GOLD); brett(n, (0, 0, .57), X, Y, (.82, .82, .06), GOLD)   # Spieldose
for s in (-1, 1): n.klump((s * .2, .385, .3), .08, GOLD, 1, 0); n.klump((s * .38, 0, .3), .08, GOLD, 1, 0)
fertig(n, "SpieldoseKasten")
n = neu(46); brett(n, (0, .38, .03), X, Y, (.84, .8, .08), lin('8f4aa6')); brett(n, (0, .38, -.012), X, Y, (.66, .62, .01), CREME); fertig(n, "SpieldoseDeckel")   # Drehpunkt an der hinteren Kante
n = neu(47); n.rohr([(0, 0, 0), (.18, 0, 0), (.18, 0, .16)], [.02] * 3, 5, METALL); n.klump((.2, 0, .18), .045, ROT); fertig(n, "SpieldoseKurbel")
n = neu(48)                                                             # tanzender Bär im Rock
lofti(n, ((0, .02), (.04, .22), (.12, .2), (.2, .09)), 12, lin('ff9ec4'), wellig=.12); n.kugel((0, 0, .27), .1, 9, 6, lin('9c6240')); n.kugel((0, 0, .44), .095, 9, 6, lin('9c6240')); n.kugel((0, .08, .42), .045, 6, 4, CREME); n.klump((0, .125, .435), .015, DUNKEL)
for s in (-1, 1): n.klump((s * .075, 0, .53), .035, HOLZ2); n.kugel((s * .035, .085, .47), .012, 5, 3, DUNKEL); n.rohr([(s * .08, 0, .3), (s * .2, 0, .42), (s * .08, 0, .6)], [.03, .027, .025], 5, lin('9c6240'))
fertig(n, "SpieldoseTanz")

n = neu(50); stange(n, (0, 0, 0), (0, 0, 2.5), .09, HOLZ, 7, .07); n.klump((0, 0, 2.55), .13, ROT); lofti(n, ((0, .35), (.14, .27)), 8, ST); gras(n, .36, 8); fertig(n, "WirrPfosten")
for i, c in enumerate((HELL, lin('8fc46a'), lin('e8a24e'))):
    n = neu(51 + i); u = [Vector((x, .09, z)) for x, z in ((-.35, -.15), (.75, -.15), (1.0, 0), (.75, .15), (-.35, .15))]
    n.loft([[p + Y * .07 for p in u], u], hell(c, 1), True, True)
    for x in (0, .3, .55): brett(n, (x, .165, 0), X, HOCH, (.16, .06, .012), hell(c, .45))
    fertig(n, "WirrSchild%d" % i)

n = neu(55); stange(n, (0, -.1, 0), (0, -.1, 2.3), .07, HOLZ2, 7); brett(n, (0, -.02, 1.25), X, HOCH, (.5, .75, .08), BLAU); brett(n, (0, .03, 1.25), X, HOCH, (.12, .7, .04), WEISS)   # Hampelmann, Bauch und Kopf fest
n.kugel((0, .02, 1.88), .22, 11, 7, CREME); n.loft([n.ring((0, .02, z), r, 9) for z, r in ((2.0, .24), (2.05, .2), (2.42, .01))], ROT); n.klump((0, .02, 2.44), .06, GOLD); n.klump((0, .24, 1.86), .05, ROT)
for s in (-1, 1): n.kugel((s * .08, .2, 1.95), .03, 6, 4, DUNKEL); n.klump((s * .13, .19, 1.82), .035, lin('f29a9a'), .6)
n.rohr([P(w, .215, z) + Vector((0, .02, 0)) for w, z in ((-32, 1.8), (0, 1.74), (32, 1.8))], [.013] * 3, 4, HOLZ2); gras(n, .12); fertig(n, "HampelLeib")
n = neu(56); n.rohr([(0, 0, 0), (0, 0, -.5)], [.07, .06], 6, BLAU); n.klump((0, 0, -.55), .085, CREME); n.klump((0, .02, 0), .06, GOLD); fertig(n, "HampelArm")
n = neu(57); n.rohr([(0, 0, 0), (0, 0, -.6)], [.09, .07], 6, ROT); n.klump((0, .06, -.65), .1, HOLZ2, .8); n.klump((0, .02, 0), .06, GOLD); fertig(n, "HampelBein")
n = neu(58); n.rohr([(0, 0, 0), (0, 0, -.42)], [.012, .012], 4, SEIL); n.klump((0, 0, -.46), .06, GOLD); fertig(n, "HampelSchnur")

# ---------------------------------------------------------------- Kisten, Fässer, Zäune, Felsen, Melonen, Kürbisse
n = neu(60)
for i in range(4): brett(n, (0, 0, .13 + .25 * i), X, Y, (.96, .96, .23), hell(HELL, random.uniform(.85, 1.1)))
for sx in (-1, 1):
    for sy in (-1, 1): brett(n, (sx * .47, sy * .47, .5), X, Y, (.13, .13, 1.04), HOLZ)
for s in (-1, 1): brett(n, (0, s * .5, .5), (1, 0, .8), Y, (1.05, .05, .13), HOLZ); brett(n, (s * .5, 0, .5), (0, 1, .8), X, (1.05, .05, .13), HOLZ)
fertig(n, "Kiste")
n = neu(61); lofti(n, ((0, .4), (.3, .5), (.6, .53), (.9, .5), (1.2, .4)), 12, lambda p: hell(HOLZ, random.uniform(.82, 1.18)))
for z, r in ((.2, .49), (.95, .5)): lofti(n, ((z, r), (z + .09, r)), 12, METALL)
scheibe(n, 1.205, .36, 12, HELL); fertig(n, "Fass")
n = neu(62)                                                             # altes Zaunstück, 2 m breit
for i, (x, h, sch) in enumerate(((-1, 1.15, .05), (-.33, 1.0, -.09), (.33, 1.1, .04), (1, .95, .12))): brett(n, (x + sch * .5, 0, h / 2), X, Y, (.17, .1, h), hell(lin('a88a66'), random.uniform(.85, 1.1)), .8)
brett(n, (0, -.09, .72), (1, 0, .05), HOCH, (2.3, .13, .06), hell(lin('a88a66'), .8)); brett(n, (0, -.09, .33), (1, 0, -.04), HOCH, (2.25, .13, .06), hell(lin('a88a66'), .72)); gras(n, .3, 5); fertig(n, "Zaun")
n = neu(63); n.klump((0, 0, .42), .72, ST, .78, .16); n.klump((.55, .2, .2), .34, ST, .8, .14); n.klump((-.2, .1, .92), .3, bunt(MOOS, GRUEN2), .35); fertig(n, "Fels")
n = neu(64); MG, MG2 = lin('3f8f3a'), lin('8fcf5a')
def rippen(n, r, k, h, ca, cb, m=(0, 0)): n.loft([n.ring((m[0], m[1], z * h), lambda i, q=q: r * q * (1 if i % 2 else .93), k) for z, q in ((0, .35), (.12, .75), (.35, 1.0), (.62, 1.0), (.88, .7), (1.0, .2))], lambda p: hell(ca if int((math.atan2(p.y - m[1], p.x - m[0]) / TAU + 1) * k) % 2 else cb, random.uniform(.95, 1.05)), True, True)
rippen(n, .44, 16, .78, MG, MG2); n.rohr([(0, 0, .76), (.05, .02, .9), (.14, .02, .93)], [.03, .025, .02], 5, HOLZ2); fertig(n, "Melone")
n = neu(65); KO, KO2 = lin('ef8a24'), lin('d9701a'); rippen(n, .52, 14, .72, KO, KO2); n.rohr([(0, 0, .68), (.03, 0, .86), (.12, .04, .95)], [.07, .05, .045], 6, GRUEN2); n.blatt((0, 0, .72), (-1, .4, .4), .38, .3, GRUEN, .2, .3, 2); fertig(n, "Kuerbis")
# Stücke, die davonfliegen
n = neu(66); brett(n, (0, 0, 0), X, Y, (.62, .06, .16), HELL); fertig(n, "StueckBrett")
n = neu(67); n.klump((0, 0, 0), .2, ST, .8, .25); fertig(n, "StueckStein")
n = neu(68); n.loft([n.ring((0, 0, z), r, 9) for z, r in ((-.2, .1), (-.12, .3), (.02, .38))], MG); scheibe(n, .021, .36, 9, CREME); scheibe(n, .03, .31, 9, lin('f0484f'))
for i in range(6): p = P(i * 60, .17, .035); n.klump(p, .028, DUNKEL, 1.4)
fertig(n, "StueckMelone")
n = neu(69); n.loft([n.ring((0, 0, z), r, 9) for z, r in ((-.2, .1), (-.12, .32), (.02, .4))], KO); scheibe(n, .021, .37, 9, lin('ffd07a')); scheibe(n, .03, .2, 9, lin('e8a24e')); fertig(n, "StueckKuerbis")

# ---------------------------------------------------------------- Verstecke
n = neu(70); lofti(n, ((0, .8), (.1, .68), (.6, .6), (.7, .6)), 13, lambda p: hell(HOLZ, random.uniform(.82, 1.15)), wellig=.06)   # hohler Stumpf
lofti(n, ((.705, .52), (.706, .3)), 13, DUNKEL)
for i in range(5): p = P(i * 72 + 20, .72); n.rohr([p + HOCH * .25, p * 1.45 + HOCH * .06, p * 1.8], [.14, .1, .03], 6, HOLZ)
fertig(n, "VStumpf")
n = neu(71); lofti(n, ((0, .63), (.06, .66), (.14, .62)), 13, lambda p: HOLZ if p.z < .1 else SCHNITT)     # Deckel, Drehpunkt an der hinteren Kante
for r in (.48, .33, .18): n.loft([n.ring((0, 0, .142 + (.5 - r) * .01), q, 13) for q in (r, r - .05)], HELL)
fertig(n, "VDeckel")
n = neu(72); LB = bunt(lin('d9822b'), lin('c25a26'), lin('e8b23f'), lin('9c4a24'))    # Laubhaufen
n.loft([n.ring((0, 0, z), r, 12, z) for z, r in ((0, 1.0), (.25, .85), (.5, .5), (.62, .1))], LB, True, True)
for i in range(54): w = i * 137.5; t = random.random(); p = P(w, .95 * (1 - t * .85), .08 + .55 * t); n.blatt(p, (p.x + random.uniform(-.4, .4), p.y + random.uniform(-.4, .4), .4), .32, .22, LB(0), .3, .4, 2)
fertig(n, "VLaub")
n = neu(73); n.loft([n.ring((0, y, .32), r, 12, 0, Y) for y, r in ((-.75, .4), (-.35, .5), (.1, .53), (.5, .5), (.74, .43), (.74, .37), (.3, .4))], lambda p: hell(HOLZ, random.uniform(.8, 1.15)), True)  # Fass liegt halb vergraben
n.loft([n.ring((0, y, .32), .54, 12, 0, Y) for y in (.32, .42)], METALL); n.loft([n.ring((0, y, .32), r, 12, 0, Y) for y, r in ((.3, .4), (.29, .01))], DUNKEL)
for i in range(9): n.klump((random.choice((-.55, .55)) * random.uniform(.9, 1.2), -.8 + .19 * i, .04), .24, bunt(lin('6b4a2e'), MOOS), .6)
fertig(n, "VFass")
n = neu(74); lofti(n, ((0, .44), (.07, .44)), 12, HELL); brett(n, (0, 0, .1), X, Y, (.82, .13, .06), HOLZ); fertig(n, "VFassDeckel")  # liegt flach, wird in Godot aufgestellt
n = neu(75); n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .1 * ((i * 5) % 3 - 1)), 11, z) for z, r in ((0, .8), (.35, .78), (.7, .55), (.86, .15))], ST, False, True)  # hohler Pappfelsen mit Griff
n.klump((.3, .55, .55), .2, bunt(MOOS, GRUEN2), .4); n.klump((-.35, .5, .3), .16, bunt(MOOS, GRUEN2), .4); brett(n, (0, .79, .3), X, HOCH, (.3, .05, .05), HELL); fertig(n, "VFels")
n = neu(76)                                                            # Wurzelhöhle: Hügel mit dunklem Loch
n.loft([n.ring((0, -.25, z), r, 13, z * .4) for z, r in ((0, 1.35), (.45, 1.2), (.85, .85), (1.05, .3))], bunt(lin('5d8038'), lin('6d9440'), lin('55702f')), True, True)
n.loft([n.ring((0, y, .42), r, 11, 0, (0, 1, .15)) for y, r in ((.93, .5), (1.02, .42), (.98, .36), (.8, .3))], lambda p: HOLZ if p.y > .9 else DUNKEL); n.loft([n.ring((0, .99, .42), r, 11, 0, (0, 1, .15)) for r in (.37, .01)], DUNKEL)
for s in (-1, 1): n.rohr([(s * .2, .5, 1.05), (s * .5, 1.0, .75), (s * .62, 1.25, .2), (s * .8, 1.45, .0)], [.11, .1, .09, .04], 6, HOLZ); n.rohr([(0, .3, 1.1), (s * .1, .98, .95), (s * .3, 1.2, .55)], [.08, .06, .02], 5, HOLZ2)
fertig(n, "VHoehle")
n = neu(77)
for s in (-1, 1): n.kugel((s * .13, 0, 0), .085, 8, 5, glut(lin('ffe066'))); n.kugel((s * .13, .06, 0), .04, 6, 4, DUNKEL)
fertig(n, "VAugen")
n = neu(78); BU = bunt(lin('3f7a34'), lin('4f9440'), lin('356b2f'))   # dichter Busch, teilt sich
for m, r in (((0, 0, .45), .55), ((.35, .15, .35), .4), ((-.3, .2, .4), .42), ((0, -.3, .5), .45)): n.klump(m, r, BU, .9, .12)
for i in range(16): w = i * 137.5; p = P(w, .62, .3 + .03 * i); n.blatt(p, (p.x, p.y, .5), .34, .2, BU(0), .3, .3, 2)
for i in range(6): p = P(i * 60 + 10, .6, .35 + .08 * i); n.klump(p, .055, ROT)
fertig(n, "VBusch")

# ---------------------------------------------------------------- Mitbringsel aus dem Weltall (etwa 0,4 m)
n = neu(80); KA = lin('ffe07a')                                         # Mondkäse: Stück mit Löchern
k = [Vector((0, -.05, 0))] + [P(w, .5) for w in (-28, -14, 0, 14, 28)]
n.loft([[p + HOCH * z for p in k] for z in (0, .26)], lambda *_: hell(KA, random.uniform(.92, 1.08)), True, True)
for p, r in (((.0, .2, .262), .07), ((.1, .35, .262), .05), ((-.1, .36, .262), .045), ((0, .485, .13), .06), ((.14, .45, .09), .035)): n.klump(p, r, lin('d9a83a'), .5, 0)
fertig(n, "AllKaese")
n = neu(81); lofti(n, ((0, .13), (.05, .17), (.3, .17), (.36, .11)), 10, glut(lin('8f7dff'))); lofti(n, ((.36, .13), (.44, .13)), 8, HOLZ)       # Glas Sternenstaub
for i in range(12): w = i * 137.5; n.klump(P(w, .172, .05 + .02 * i), .022, glut(lin('fff4a8')))
fertig(n, "AllGlas")
n = neu(82); n.kugel((0, 0, .25), .19, 12, 7, bunt(lin('ff8f6a'), lin('ffb27a'))); r1, r2 = [[Vector((math.cos(i * TAU / 16) * r, math.sin(i * TAU / 16) * r, .25 + math.cos(i * TAU / 16) * r * .35)) for i in range(16)] for r in (.27, .4)]
for i in range(16): j = (i + 1) % 16; n.viereck(r1[i], r1[j], r2[j], r2[i], glut(lin('ffe9a0'))); n.viereck(r2[i], r2[j], r1[j], r1[i], lin('d9b86a'))
fertig(n, "AllPlanet")
n = neu(83); n.kugel((0, 0, 0), .3, 12, 8, lambda p: lin('2c3f5e') if p.y > .1 and abs(p.z) < .16 else hell(WEISS, random.uniform(.94, 1.0)))       # Helm für den Kopf
lofti(n, ((-.3, .24), (-.2, .27)), 12, GRAU); stange(n, (.27, 0, .1), (.3, 0, .42), .012, METALL, 4); n.klump((.3, 0, .44), .04, glut(ROT)); fertig(n, "AllHelm")
n = neu(84); stange(n, (0, 0, -.1), (0, 0, .3), .018, WEISS, 5); n.kugel((0, 0, .42), .14, 9, 6, glut(lin('7fe6ff')))                               # Kometen-Lolli
for i in range(5): n.blatt((-.08, 0, .44), (-1, (i - 2) * .3, .1 * (i % 2)), .42 - .05 * abs(i - 2), .1, glut(lin('ffd86a') if i % 2 else lin('ff9a5a')), .1, .1, 2)
fertig(n, "AllLolli")
n = neu(85); lofti(n, ((.0, .05), (.06, .22), (.16, .32), (.165, .29), (.08, .16), (.05, .02)), 12, METALL); stange(n, (0, 0, .04), (0, 0, .3), .014, GRAU2, 4); n.klump((0, 0, .31), .04, glut(ROT))      # Schüssel von einem Satelliten
for s in (-1, 1): brett(n, (s * .38, 0, .08), X, Y, (.34, .22, .02), BLAU); stange(n, (s * .2, 0, .08), (s * .1, 0, .08), .015, GRAU2, 4)
fertig(n, "AllSchuessel")

if __name__ == "__main__":
    print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
    if len(sys.argv) > 1:                                               # Vorschau: alles nebeneinander
        objs = []
        for i, name in enumerate(out):
            k = out[name].copy(); bpy.context.scene.collection.objects.link(k); g = max(k.dimensions) or 1; f = 1.6 / g; c = sum((Vector(b) for b in k.bound_box), Vector()) / 8
            k.matrix_world = T((-(i % 10) * 2.0, 0, -(i // 10) * 2.1)) @ R(-.45, 4, 'Z') @ Matrix.Scale(f, 4) @ T(-c); objs.append(k)
        render_icon(os.path.join(sys.argv[1], "wald214.png"), objs, 1600, cam_dir=(0, 1, .25))
        print(list(enumerate(out)))
    else:
        raus(os.path.join(D, "..", "models", "wald214.glb"), list(out.values()))
