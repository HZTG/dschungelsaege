# Runde 215 Tiere: Kuschelschlange Kordula, Krokodil Knirsch, Herr Schnorchel, Tante Emmas Laden, der Wummbo, Bananenmaschine und Affenurlaub
# -> models/tiere215.glb, icons/sz_fern2.png, sz_fern4.png, sz_fern8.png, sz_fern10.png. Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Vorschau: python art/tiere215.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0))
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('e0473c'); GOLD = lin('ffc93c'); BLAU = lin('3f7fd0'); ROSA = lin('ff9ec4')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); HELL = lin('c99a62'); SEIL = lin('d9bf86'); GRAU = lin('9a978c'); GRAU2 = lin('6f6e69'); METALL = lin('b9c2c9')
GRUEN = lin('6fae3a'); GRUEN2 = lin('4f8a2e'); MOOS = lin('6d9440'); BRAUN = lin('9c6240'); TINTE = lin('3a2a22')


def auge(n, m, r, vorn=Y, farbe=DUNKEL):
    n.kugel(m, r, 10, 6, WEISS); q = Vector(m) + vorn * r * .68; n.kugel(q, r * .6, 9, 5, farbe); n.kugel(q + vorn * r * .4 + Vector((r * .17, 0, r * .24)), r * .18, 5, 3, glut(WEISS))


def lofti(n, zr, k, col, dreh=0.0, m=(0, 0), wellig=0.0):
    n.loft([n.ring((m[0], m[1], z), lambda i, r=r: r * (1 + wellig * (i % 2)), k, dreh) for z, r in zr], col, True, True)


def leib(n, teile, k, col, x=0.0):
    """Rumpf entlang Y: (y, z, halbe Breite, halbe Höhe)"""
    n.loft([[Vector((x + math.cos(i / k * TAU) * b, y, z + math.sin(i / k * TAU) * h)) for i in range(k)][::-1] for y, z, b, h in teile], col, True, True)


def herz(n, m, g, col, vorn=Y):
    for s in (-1, 1): n.kugel(Vector(m) + X * s * g * .42 + HOCH * g * .3, g * .52, 8, 5, col)
    n.loft([n.ring(Vector(m) + HOCH * g * z, g * r, 8, 0) for z, r in ((-.95, .02), (-.3, .55), (.25, .82))], col, True)


# ---------------------------------------------------------------- Kordula: Schuppenglied (1 m lang, Radius 1), Kopf, Schalring
SCH = lin('5fb98a'); SCH2 = lin('3f9a74'); BAUCH = lin('ffe9b8'); FLECK = lin('ffb347')
for var in range(2):
    n = neu(3 + var)
    def f(p, var=var):
        if p.z < -.55: return hell(BAUCH, random.uniform(.95, 1.04))
        if var and p.z > .45: return hell(FLECK, random.uniform(.94, 1.06))
        return hell(SCH if var == 0 or p.z > 0 else SCH2, random.uniform(.93, 1.05))
    leib(n, [(-.62, 0, .9, .9), (-.3, 0, .99, .99), (.3, 0, .99, .99), (.62, 0, .9, .9)], 14, f); fertig(n, "KoGlied%d" % var)
n = neu(6)                                                              # Kopf: Drehpunkt im Nacken, Radius ungefähr 1
fk = lambda p: hell(BAUCH, random.uniform(.95, 1.03)) if p.z < -.22 else hell(SCH, random.uniform(.95, 1.05))
leib(n, [(-.5, 0, .8, .8), (0, .05, 1.0, .92), (.7, .12, 1.12, .95), (1.3, .06, 1.02, .78), (1.75, -.02, .74, .52), (1.95, -.05, .35, .25)], 16, fk)
for s in (-1, 1):
    n.kugel((s * .62, .95, .82), .34, 11, 7, fk); auge(n, (s * .64, 1.1, .86), .27)
    n.klump((s * .84, 1.32, .02), .17, ROSA, .6, .05); n.klump((s * .2, 1.92, .1), .045, SCH2)
    n.rohr([(s * .5, .78, 1.16), (s * .7, .85, 1.3), (s * .92, .8, 1.2)], [.035, .06, .03], 5, SCH2)
n.rohr([(math.sin(a) * .8, 1.02 + math.cos(a) * .88, -.24 + .16 * abs(math.sin(a)) ** 2) for a in (i * .22 for i in range(-5, 6))], [.03] * 11, 5, TINTE, True, True)
for i in range(3): n.klump((0, .1 - .35 * i, .98 - .06 * i), .16, FLECK, .5, .05)
fertig(n, "KoKopf")
n = neu(7); n.rohr([(0, 0, 0), (0, .35, -.02), (0, .5, .04)], [.05, .05, .045], 5, lin('e8475f'))
for s in (-1, 1): n.rohr([(0, .48, .04), (s * .12, .68, .1)], [.035, .012], 4, lin('e8475f'))
fertig(n, "KoZunge")
n = neu(8)                                                              # Lider: geschlossen und zufrieden
for s in (-1, 1): n.kugel((s * .64, 1.12, .87), .3, 11, 7, SCH2)
for s in (-1, 1): n.rohr([(s * .64 + math.sin(a) * .22, 1.4 + .02 * math.cos(a), .86 - math.cos(a) * .1) for a in (-1.3, -.65, 0, .65, 1.3)], [.025] * 5, 4, TINTE)
fertig(n, "KoLid")
for var, c in enumerate((lin('e85d5d'), lin('fff1d8'), lin('4a90d9'), lin('ffc93c'))):   # Strickringe um den Hals
    n = neu(9 + var); n.loft([n.ring((0, y, 0), lambda i, r=r: r * (1.02 if i % 2 else .97), 20, 0, Y) for y, r in ((-.2, 1.02), (-.16, 1.13), (0, 1.18), (.16, 1.13), (.2, 1.02))], lambda p, c=c: hell(c, random.uniform(.9, 1.08)), False); fertig(n, "KoSchal%d" % var)
n = neu(14); [brett(n, (0, .05 * (i % 2), -.35 - .34 * i), X, Y, (.62, .14, .33), (lin('e85d5d'), CREME)[i % 2]) for i in range(4)]
for i in range(5): stange(n, (-.24 + .12 * i, 0, -1.5), (-.26 + .13 * i, 0, -1.72), .03, lin('e85d5d'), 4)
fertig(n, "KoSchalEnde")
n = neu(15); lofti(n, ((0, 3.5), (.14, 3.3), (.2, 2.6)), 20, bunt(lin('8f9f52'), lin('a3ae5e'), lin('7b8f48')))              # Nest aus Moos und Kissen
for i in range(7): w = i * 51 + 10; m = P(w, 3.15, .3); n.kugel(m, .42, 10, 6, (ROSA, BLAU, GOLD, CREME)[i % 4], 0, 1, .55)
fertig(n, "KoNest")

# ---------------------------------------------------------------- Knirsch: liegt auf dem Bauch, Kopf in zwei Teilen, 8 Zähne einzeln
KR = lin('6f9f45'); KR2 = lin('54803a'); KB = lin('e9e2a8')
kf = lambda p: hell(KB, random.uniform(.95, 1.04)) if p.z < .32 else hell(KR if random.random() < .7 else KR2, random.uniform(.93, 1.06))
n = neu(20); leib(n, [(-5.0, .18, .05, .06), (-4.2, .28, .22, .22), (-3.0, .48, .45, .42), (-1.9, .66, .78, .6), (-.6, .74, 1.0, .7), (.6, .72, .95, .68), (1.3, .72, .74, .6)], 14, kf)
for i in range(9):
    y = .9 - .62 * i; h = .3 - .015 * i
    for s in ((-1, 1) if i < 5 else (0,)): n.blatt((s * .3, y, 1.38 - .06 * i - max(0, i - 3) * .13), (s * .15, -.5, 1), h + .1, .3, KR2, .2, 0, 1)
for s in (-1, 1):
    for y, w in ((.8, .5), (-1.5, -.4)):
        n.rohr([(s * .75, y, .62), (s * 1.3, y + w * .3, .5), (s * 1.42, y + w, .12)], [.28, .24, .19], 8, bunt(KR, KR2))
        for d in (-1, 0, 1): n.rohr([(s * 1.42, y + w, .1), (s * (1.42 + .2 * d), y + w + .32, .06)], [.1, .05], 5, KR2)
fertig(n, "KnLeib")
n = neu(21)                                                             # Oberkopf, Drehpunkt am Kiefergelenk
ko = lambda p: hell(lin('d9677a'), random.uniform(.95, 1.04)) if p.z < -.02 and p.y > .2 else hell(KR if random.random() < .75 else KR2, random.uniform(.95, 1.06))
def schnauze(rows, col, k=12):
    ring = []
    for y, z, b, h in rows:
        ring.append([Vector((math.cos(i / k * TAU) * b, y, z + (math.sin(i / k * TAU) * h if math.sin(i / k * TAU) > 0 else math.sin(i / k * TAU) * .06))) for i in range(k)][::-1])
    n.loft(ring, col, True, True)
schnauze([(-.5, .05, .68, .55), (0, .05, .8, .66), (.55, .04, .78, .55), (1.1, .02, .62, .34), (2.0, .02, .58, .27), (2.45, .02, .6, .3), (2.68, .02, .42, .2)], ko)
for s in (-1, 1):
    n.kugel((s * .42, .35, .66), .3, 10, 6, bunt(KR, KR2)); auge(n, (s * .43, .5, .74), .23)
    n.kugel((s * .24, 2.5, .3), .13, 8, 5, KR2); n.klump((s * .24, 2.6, .34), .05, DUNKEL)
fertig(n, "KnKopf")
n = neu(22)                                                             # Unterkiefer mit Zunge
ku = lambda p: hell(KB, random.uniform(.95, 1.03)) if p.z < 0 else hell(lin('c9566b'), 1)
ring = []
for y, b, h in ((-.4, .6, .4), (0, .74, .38), (.6, .72, .33), (1.1, .58, .27), (2.0, .54, .23), (2.4, .54, .22), (2.6, .36, .14)):
    ring.append([Vector((math.cos(i / 12 * TAU) * b, y, (math.sin(i / 12 * TAU) * h if math.sin(i / 12 * TAU) < 0 else math.sin(i / 12 * TAU) * .05))) for i in range(12)][::-1])
n.loft(ring, ku, True, True)
n.loft([[Vector((x * b, y, z + (.05 if abs(x) < .5 else 0))) for x, z in ((-1, .05), (-.4, .12), (.4, .12), (1, .05))] for y, b in ((.1, .28), (1.0, .34), (1.7, .32), (1.95, .16))], lin('f08aa0'), True, True)
fertig(n, "KnKiefer")
n = neu(23); n.loft([n.ring((0, 0, z), r, 7, 0) for z, r in ((-.03, .13), (.16, .14), (.3, .07), (.36, .005))], lambda p: hell(WEISS, random.uniform(.95, 1.02)), True); fertig(n, "KnZahn")
n = neu(24); n.loft([n.ring((0, 0, z), lambda i, r=r: r * random.uniform(.9, 1.15), 7, 0) for z, r in ((.0, .15), (.16, .165), (.28, .1), (.345, .02))], bunt(lin('a8953c'), lin('8a9a3a'), lin('7a6a34')), True)
n.klump((.1, .1, .15), .05, GRUEN2); fertig(n, "KnBelag")
n = neu(25); n.kugel((0, 0, 0), .42, 11, 7, lambda p: hell(lin('ff9a8a'), random.uniform(.97, 1.03))); fertig(n, "KnBacke")
n = neu(26); TU = lin('e85d5d')                                           # Tuch um Kiefer und Kopf, oben eine Schleife
n.loft([[Vector((math.sin(a) * rx, y, .03 + math.cos(a) * (1.02 if math.cos(a) > 0 else .92) * rz)) for a in (i * TAU / 20 for i in range(20))] for y, rx, rz in ((-.17, .84, .72), (-.1, .92, .79), (.1, .92, .79), (.17, .84, .72))], lambda p: hell(WEISS if random.random() < .12 else TU, random.uniform(.93, 1.05)), False)
for s in (-1, 1): n.blatt((0, 0, .8), (s * .8, 0, .7), .75, .36, TU, .35, .2, 3); n.blatt((0, 0, .8), (s * .6, -.3, -.1), .5, .2, hell(TU, .85), .2, .4, 2)
n.klump((0, 0, .82), .12, hell(TU, .9)); fertig(n, "KnTuch")
n = neu(27); stange(n, (0, 0, 0), (0, 0, 2.1), .07, BLAU, 8); brett(n, (0, 0, 2.4), X, Y, (.24, .13, .66), hell(BLAU, 1.15))      # Zahnbürste, 2,7 m lang, Griff unten
for i in range(5):
    for d in (-1, 1): brett(n, (d * .055, .16, 2.17 + .115 * i), X, HOCH, (.09, .09, .2), WEISS if i % 2 else lin('7fd4f0'))
fertig(n, "KnBuerste")
n = neu(28); lofti(n, ((0, .5), (.08, .5), (.95, .42), (1.0, .42)), 14, lambda p: hell(lin('8fd3e8') if p.z < .75 else WEISS, random.uniform(.96, 1.04))); scheibe(n, 1.005, .38, 14, glut(lin('dff6ff'), .9)); fertig(n, "KnBecher")
n = neu(29)                                                              # Tube Zahnpasta, liegt
n.loft([[Vector((x * b, y, z * h + .24)) for x, z in ((-1, 0), (-.6, .8), (0, 1), (.6, .8), (1, 0), (.6, -.8), (0, -1), (-.6, -.8))][::-1] for y, b, h in ((-.95, .34, .02), (-.4, .32, .15), (.35, .26, .24), (.5, .12, .12))], lambda p: hell(WEISS if abs(p.y + .3) > .22 else ROT, random.uniform(.96, 1.03)), True, True)
n.loft([n.ring((0, y, .24), r, 9, 0, Y) for y, r in ((.5, .13), (.72, .13))], BLAU, True); [n.klump((0, .82 + .1 * i, .16 - .03 * i), .1, (WEISS, lin('9fe6f5'))[i % 2], .8) for i in range(3)]; fertig(n, "KnTube")
n = neu(30); n.rohr([(0, 0, 0), (.02, 0, .3), (-.02, 0, .62)], [.05, .06, .012], 6, bunt(HOLZ, HELL), True, True); fertig(n, "KnSplitter")
n = neu(31); stange(n, (0, 0, -.9), (0, 0, .1), .05, HOLZ, 6); brett(n, (0, .04, .55), X, HOCH, (1.9, .95, .07), CREME); brett(n, (0, .02, .55), X, HOCH, (2.02, 1.07, .05), ROT); herz(n, (.98, .1, 1.0), .16, ROT); herz(n, (-.98, .1, 1.0), .16, ROT); fertig(n, "KnSchild")

# ---------------------------------------------------------------- Herr Schnorchel, der Ameisenbär mit der Staubsauger-Nase
AB = lin('7d6a5c'); AB2 = lin('5b4a40'); ABH = lin('e6d9c2')
af = lambda p: hell(ABH, random.uniform(.95, 1.04)) if abs(p.x) > .3 and .1 < p.y < .5 and p.z > .85 else hell(AB if random.random() < .7 else AB2, random.uniform(.92, 1.07))
n = neu(40); leib(n, [(-1.0, 1.0, .2, .22), (-.75, 1.02, .42, .42), (-.1, 1.06, .5, .5), (.5, 1.1, .42, .44), (.85, 1.18, .27, .28)], 12, af)
for i in range(8): n.blatt((0, .6 - .2 * i, 1.5 - abs(i - 3) * .02), (0, -.9, .55), .34, .16, AB2, .2, .2, 1)
fertig(n, "ScLeib")
n = neu(41)                                                              # Kopf, Drehpunkt im Hals; die Schnauze läuft in einen Schlauch aus
leib(n, [(-.15, 0, .24, .25), (.15, .03, .27, .28), (.5, -.02, .2, .2), (.75, -.07, .13, .13)], 11, lambda p: hell(AB, random.uniform(.94, 1.07)))
for s in (-1, 1): auge(n, (s * .17, .3, .17), .085); n.kugel((s * .22, -.02, .27), .1, 8, 5, AB2); n.klump((s * .23, .38, -.02), .05, ROSA, .6)
brett(n, (0, .3, .34), X, Y, (.44, .36, .03), DUNKEL); lofti(n, ((.35, .15), (.58, .16)), 10, DUNKEL, 0, (0, .3)); lofti(n, ((.36, .165), (.41, .165)), 10, ROT, 0, (0, .3)); fertig(n, "ScKopf")
n = neu(42)                                                              # Schlauch mit Düse: Drehpunkt an der Schnauze
S = [(0, 0, 0), (0, .3, .02), (0, .62, -.08), (0, .88, -.32), (0, .98, -.62)]
for i in range(14):
    t = i / 13 * 3.999; a = Vector(S[int(t)]); b = Vector(S[int(t) + 1]); p = a.lerp(b, t % 1); d = b - a; r = .1 if i % 2 else .078
    n.loft([n.ring(p - d.normalized() * .05, r * .85, 9, 0, d), n.ring(p, r, 9, 0, d), n.ring(p + d.normalized() * .05, r * .85, 9, 0, d)], hell(lin('6f7f92'), .9 if i % 2 else 1.1), True, True)
brett(n, (0, 1.02, -.72), X, Y, (.72, .26, .14), ROT); brett(n, (0, 1.02, -.8), X, Y, (.76, .3, .04), DUNKEL); fertig(n, "ScSchlauch")
n = neu(43); lofti(n, ((-.72, .14), (-.35, .13), (.05, .17)), 8, bunt(AB, AB2)); brett(n, (0, .08, -.74), X, Y, (.24, .34, .1), AB2); fertig(n, "ScBein")
n = neu(44)                                                              # buschiger Schwanz
for i in range(9):
    for s in (-1, 1): n.blatt((0, -.12 * i, .04 * i), (s * (.5 - .03 * i), -1, .5 - .08 * i), .75, .3, (AB, AB2)[i % 2], .2, .5, 2)
fertig(n, "ScSchwanz")
n = neu(45); SA = lin('c94f43')                                           # Staubbeutel auf dem Rücken, Radius 1, wächst im Spiel
n.kugel((0, 0, .8), 1.0, 14, 9, lambda p: hell(SA if (int((math.atan2(p.x, p.y) + 9) * 14 / TAU)) % 2 else lin('e8dcc0'), random.uniform(.95, 1.04)), 0, 1, .85); brett(n, (0, .72, 1.45), X, HOCH, (.5, .12, .06), METALL); fertig(n, "ScBeutel")
n = neu(46)                                                              # Laubhaufen
for i in range(34): w = random.uniform(0, 360); r = random.uniform(0, .85); n.blatt(P(w, r, .1 + .42 * (1 - r)), (random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-.1, .5)), .42, .3, (lin('d9822b'), lin('c9622e'), lin('e8b23f'), GRUEN)[i % 4], .2, .2, 1)
lofti(n, ((0, .85), (.22, .6), (.42, .15)), 9, bunt(lin('b5702e'), lin('9c6240'))); fertig(n, "ScLaub")
n = neu(47)                                                              # Ameise am Fallschirm
for y, r in ((-.09, .07), (0, .045), (.09, .06)): n.kugel((0, y, 0), r, 8, 5, lin('7a3428'))
for s in (-1, 1):
    n.kugel((s * .03, .135, .03), .018, 5, 3, WEISS); n.rohr([(s * .02, .12, .05), (s * .06, .17, .13)], [.008, .005], 3, DUNKEL)
    for y in (-.06, 0, .06): n.rohr([(s * .03, y, 0), (s * .1, y, .02), (s * .13, y, -.08)], [.01, .009, .006], 3, DUNKEL)
    for y in (-.2, .2): stange(n, (0, 0, .05), (s * .22, y, .52), .005, CREME, 3)
n.loft([n.ring((0, 0, z), r, 12, 0) for z, r in ((.5, .36), (.62, .32), (.72, .2), (.76, .01))], lambda p: hell((ROT, WEISS)[int((math.atan2(p.x, p.y) + 9) * 6 / TAU) % 2], 1), True); fertig(n, "ScAmeise")

# ---------------------------------------------------------------- Tante Emmas Laden: sitzt auf Trudes Panzer (Plattform bei 2,75 m)
n = neu(50); DA = lin('d8564c')
brett(n, (0, 0, 2.78), X, Y, (3.1, 3.7, .1), HELL)
for sx in (-1, 1):
    for sy in (-1, 1): stange(n, (sx * 1.42, sy * 1.7, 2.8), (sx * 1.42, sy * 1.7, 5.0), .07, HOLZ, 7)
    brett(n, (sx * 1.38, 0, 3.72), X, Y, (.34, 3.1, .08), HELL); brett(n, (sx * 1.46, 0, 3.25), Y, HOCH, (3.1, .9, .06), hell(HOLZ, 1.1))
    for i in range(7):                                                     # Markise, abwechselnd rot und weiß
        c = WEISS if i % 2 else DA; y = -1.8 + 3.6 / 7 * i; b = 3.6 / 7; q = [Vector((0, y, 5.7)), Vector((0, y + b, 5.7)), Vector((sx * 2.0, y + b, 4.85)), Vector((sx * 2.0, y, 4.85))]
        n.viereck(*q, c); n.viereck(*q[::-1], hell(c, .8)); u = [q[3], q[2], q[2] - HOCH * .22, q[3] - HOCH * .22]; n.viereck(*u, hell(c, .92)); n.viereck(*u[::-1], hell(c, .85))
    for i, c in enumerate(('ffc93c', '7ac45a', 'ff8a5c', 'a07fe8', '5fb0f0', 'ff9ec4')):   # Gläser und Beutel auf der Theke
        y = -1.3 + .52 * i
        if i % 2: lofti(n, ((3.76, .13), (4.02, .13), (4.06, .09)), 9, lin(c), 0, (sx * 1.38, y)); lofti(n, ((4.06, .1), (4.12, .1)), 9, HOLZ, 0, (sx * 1.38, y))
        else: n.kugel((sx * 1.38, y, 3.92), .17, 8, 6, lin(c)); n.klump((sx * 1.38, y, 4.1), .06, SEIL)
    n.rohr([(sx * 1.75, -1.9, 4.75), (sx * 1.72, -1.93, 4.5)], [.02, .02], 4, SEIL); n.kugel((sx * 1.72, -1.93, 4.38), .13, 8, 5, glut(lin('ffdc8a')))
for y in (-1.75, 1.75): brett(n, (0, y, 5.0), X, HOCH, (2.9, .12, .1), HOLZ)
stange(n, (0, -1.85, 5.72), (0, 1.85, 5.72), .06, HOLZ, 6); brett(n, (0, 1.86, 4.72), X, HOCH, (1.9, .5, .07), CREME); fertig(n, "EmLaden")
n = neu(54)                                                              # hängender Korb, Drehpunkt oben an der Markise
for sx in (-1, 1): [n.rohr([(sx * .02, sy * .02, 0), (sx * .05, sy * .3, -2.75)], [.014, .014], 4, SEIL) for sy in (-1, 1)]
n.loft([[Vector((math.cos(a) * .24 * f, math.sin(a) * .38 * f, z)) for a in (i * TAU / 12 for i in range(12))] for z, f in ((-3.05, .8), (-2.72, 1.0))], bunt(HELL, HOLZ), False, True); n.loft([[Vector((math.cos(a) * .24 * f, math.sin(a) * .38 * f, z)) for a in (i * TAU / 12 for i in range(12))][::-1] for z, f in ((-3.0, .75), (-2.72, .95))], hell(HOLZ, .7), False)
n.rohr([(math.cos(a) * .24, math.sin(a) * .38, -2.72) for a in (i * TAU / 12 for i in range(13))], [.03] * 13, 4, HOLZ); fertig(n, "EmKorb")
n = neu(51); n.loft([n.ring((0, 0, z), r, 12, 0) for z, r in ((-.2, .17), (-.12, .13), (.04, .1), (.1, .03))], GOLD, True); n.klump((0, 0, -.2), .045, HOLZ2); fertig(n, "EmGlocke")
n = neu(52)                                                              # Brille, Haarknoten und Halstuch für Trudes Kopf
for s in (-1, 1): n.rohr([(s * .3 + math.cos(a) * .2, 0, math.sin(a) * .2) for a in (i * TAU / 12 for i in range(13))], [.026] * 13, 5, GOLD)
stange(n, (-.1, 0, .02), (.1, 0, .02), .026, GOLD, 5); fertig(n, "EmBrille")
n = neu(53); n.kugel((0, 0, .1), .3, 11, 7, bunt(lin('d9d4de'), lin('c4bfcc'))); n.kugel((0, -.05, .45), .19, 9, 6, bunt(lin('d9d4de'), lin('c4bfcc'))); stange(n, (-.32, -.05, .5), (.32, -.05, .42), .025, ROT, 5); fertig(n, "EmDutt")

# ---------------------------------------------------------------- Der Wummbo: so groß wie ein Haus. Ursprung am Boden unter der Mitte, Beine hängen bei 3 m
PELZ = lin('8c7358'); PELZ2 = lin('725c46'); PELZ3 = lin('a3886a')
def wf(p):
    if p.z > 5.05 + .25 * math.sin(p.y * 2.3 + p.x): return hell(random.choice((MOOS, GRUEN2, lin('7fa84a'))), random.uniform(.9, 1.1))
    return hell(random.choice((PELZ, PELZ, PELZ2)) if p.z > 3.3 else PELZ3, random.uniform(.92, 1.07))
n = neu(60); leib(n, [(-4.1, 4.2, .5, .5), (-3.7, 4.25, 1.4, 1.2), (-2.6, 4.4, 2.1, 1.6), (-.8, 4.45, 2.4, 1.6), (1.0, 4.45, 2.35, 1.6), (2.5, 4.4, 2.0, 1.5), (3.4, 4.35, 1.4, 1.15), (3.8, 4.3, .9, .8)], 22, wf)
for i in range(70):                                                       # Zotteln am Bauch
    w = random.uniform(-2.9, 3.0); s = random.choice((-1, 1)); b = 2.25 - abs(w) * .22; n.blatt((s * b * random.uniform(.75, 1), w, random.uniform(3.4, 4.0)), (s * .25, random.uniform(-.3, .1), -1), random.uniform(.6, 1.1), .4, random.choice((PELZ, PELZ2, PELZ3)), .2, .2, 1)
brett(n, (0, -.3, 6.02), X, Y, (2.7, 3.6, .14), HELL)                      # Holzdeck mit Geländer
for sx in (-1, 1):
    for y in (-2.0, -.9, .3, 1.4): stange(n, (sx * 1.3, y, 5.9), (sx * 1.3, y, 6.75), .05, HOLZ, 6)
    n.rohr([(sx * 1.3, y, 6.72 - .07 * (i % 2)) for i, y in enumerate((-2.0, -1.45, -.9, -.3, .3, .85, 1.4))], [.035] * 7, 5, SEIL)
    n.rohr([(sx * (.4 + .5 * i), -.3, 6.35) for i in (0, .1)], [.02, .02], 3, HOLZ)
for x, y, h in ((1.0, -2.8, 1.5), (-1.1, -2.6, 1.9), (-.2, -3.2, 1.2), (1.15, 2.2, 1.0)):    # kleine Bäume auf dem Rücken
    z = 6.0 - .28 * max(0, abs(y) - 2.0) ** 1.5 - .1; n.rohr([(x, y, z - .5), (x + .05, y, z + h * .5)], [.11, .07], 6, HOLZ2)
    for d in range(3): n.klump((x + random.uniform(-.2, .2), y + random.uniform(-.2, .2), z + h * .5 + .25 * d), .5 - .1 * d, bunt(GRUEN, GRUEN2, lin('86b84a')) if 0 else random.choice((GRUEN, GRUEN2, lin('86b84a'))), .8)
brett(n, (-.75, 2.35, 6.35), X, Y, (.5, .5, .5), lin('5fb0f0')); n.loft([[Vector((-.75 + x * .4, 2.35 + y * .4, z)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z in (6.6,)] + [[Vector((-.75, 2.35, 6.98))] * 4], ROT, True, True); n.loft([n.ring((-.75, 2.61, 6.38), r, 8, 0, Y) for r in (.1, .001)], DUNKEL)
stange(n, (-.75, 2.35, 5.6), (-.75, 2.35, 6.12), .06, HOLZ, 6)
for i in range(26): w = random.uniform(-3, 3); x = random.uniform(-1.9, 1.9); z = 4.45 + 1.62 * math.sqrt(max(0, 1 - (x / 2.45) ** 2)) - .06 * w * w; n.klump((x, w, z), .09, (ROSA, WEISS, GOLD, lin('a07fe8'))[i % 4], .7)
fertig(n, "WuLeib")
n = neu(61)                                                              # Kopf, Drehpunkt im Nacken
hf = lambda p: hell(lin('e6d3b4'), random.uniform(.95, 1.04)) if p.y > 1.55 and p.z < .25 else hell(random.choice((PELZ, PELZ2, PELZ)), random.uniform(.93, 1.07))
leib(n, [(-.6, 0, .75, .75), (.1, .1, 1.1, 1.05), (.9, .1, 1.2, 1.1), (1.6, -.1, 1.0, .8), (2.2, -.25, .85, .6), (2.5, -.28, .5, .35)], 16, hf)
n.kugel((0, 2.5, .05), .3, 11, 7, DUNKEL, 0, 1, .7); n.kugel((.08, 2.72, .16), .07, 6, 4, glut(WEISS))
for s in (-1, 1):
    auge(n, (s * .62, 1.35, .72), .24); n.klump((s * .85, 1.6, .1), .2, ROSA, .6, .05); n.blatt((s * .5, 1.3, 1.02), (s * .5, .45, -.05), .62, .2, PELZ3, .2, .3, 1)
    n.blatt((s * .95, .2, .75), (s * 1, -.2, .1), 1.5, .85, PELZ2, .3, .6, 3); n.blatt((s * .98, .25, .72), (s * 1, -.18, .06), 1.2, .5, ROSA, .3, .6, 3)
    q = [Vector((s * .4, .3, 1.0)), Vector((s * .75, .1, 1.7)), Vector((s * 1.35, .15, 2.1)), Vector((s * 1.5, .3, 2.7))]    # Geweih aus Ästen mit Laternen
    n.rohr(q, [.14, .11, .08, .04], 7, bunt(HOLZ, HOLZ2)); n.rohr([q[1], q[1] + Vector((-s * .1, .25, .7))], [.08, .03], 5, HOLZ); n.rohr([q[2], q[2] + Vector((s * .55, .1, .1))], [.06, .03], 5, HOLZ)
    for p in (q[1] + Vector((-s * .1, .25, .7)), q[3], q[2] + Vector((s * .55, .1, .1))):
        n.klump(p, .24, random.choice((GRUEN, lin('86b84a'))), .7); stange(n, p, p - HOCH * .35, .012, SEIL, 3); n.kugel(p - HOCH * .46, .12, 8, 5, glut(lin('ffdf8a')))
n.rohr([(math.sin(a) * .62, 1.98 + math.cos(a) * .52, -.45 + .12 * abs(math.sin(a)) ** 2) for a in (i * .25 for i in range(-5, 6))], [.035] * 11, 5, TINTE, True, True)
for i in range(16): w = i * 24; n.blatt((math.sin(w) * .5, .9 + .07 * i, -.75), (math.sin(w) * .3, .1, -1), random.uniform(.7, 1.2), .3, random.choice((MOOS, lin('7fa84a'))), .2, .1, 1)     # Moosbart
fertig(n, "WuKopf")
n = neu(62)
for s in (-1, 1): n.kugel((s * .62, 1.36, .73), .27, 11, 7, PELZ2); n.rohr([(s * .62 + math.sin(a) * .2, 1.62, .7 - math.cos(a) * .1) for a in (-1.2, -.6, 0, .6, 1.2)], [.025] * 5, 4, TINTE)
fertig(n, "WuLid")
n = neu(63); lofti(n, ((-2.75, .6), (-1.7, .52), (-.6, .6), (.5, .72)), 12, bunt(PELZ, PELZ2)); lofti(n, ((-3.0, .72), (-2.8, .74), (-2.55, .6)), 12, bunt(PELZ2, PELZ3))
for w in (-28, 0, 28): n.kugel(P(w, .66, -2.88), .16, 7, 5, CREME)
for i in range(9): n.blatt(P(i * 40, .5, -2.1), P(i * 40, .3, -1), .7, .4, random.choice((PELZ, PELZ3, MOOS)), .2, 0, 1)
fertig(n, "WuBein")
n = neu(64); n.rohr([(0, 0, 0), (0, -.7, -.1), (0, -1.3, -.6), (0, -1.6, -1.3)], [.28, .2, .14, .1], 8, bunt(PELZ, PELZ2))
for i in range(10): n.blatt((0, -1.58, -1.2), P(i * 36, .35, -1), .9, .3, random.choice((MOOS, PELZ2, GRUEN)), .2, .2, 1)
fertig(n, "WuSchwanz")
n = neu(65)                                                              # Fußabdruck voller Blumen
for i in range(13): p = P(i * 137, .16 * i ** .5 + .1); n.rohr([p, p + HOCH * .22], [.012, .008], 3, GRUEN2); [n.blatt(p + HOCH * .22, P(w, 1, .3), .12, .1, (ROSA, WEISS, GOLD, lin('a07fe8'))[i % 4], .1, .1, 0) or n.tri(p + HOCH * .22, p + HOCH * .25 + P(w - 30, .1), p + HOCH * .25 + P(w + 30, .1), (ROSA, WEISS, GOLD, lin('a07fe8'))[i % 4]) for w in range(0, 360, 72)]; n.klump(p + HOCH * .24, .03, GOLD)
fertig(n, "WuBlume")

# ---------------------------------------------------------------- Bananen-Schäl-Maschine der Affen (4 x 2 m), drei Baustufen
n = neu(70); brett(n, (0, 0, .12), X, Y, (4.2, 1.9, .24), HOLZ)
for i in range(9): brett(n, (-1.85 + .46 * i, 0, .27), X, Y, (.42, 1.86, .06), hell(HELL, random.uniform(.88, 1.08)))
for x in (-1.9, 1.9): stange(n, (x, -.7, .2), (x, -.7, 2.6), .08, HOLZ2, 7)
brett(n, (0, -.7, 2.6), X, HOCH, (4.0, .16, .12), HOLZ2); fertig(n, "MaBoden")
n = neu(71)                                                              # Kessel mit Auge und Rohren
ME = lin('c98a4a'); n.kugel((0, -.1, 1.15), .72, 14, 9, lambda p: hell(ME, random.uniform(.93, 1.08))); lofti(n, ((.28, .55), (.6, .4)), 10, HOLZ2, 0, (0, -.1))
n.loft([n.ring((0, y, 1.2), r, 12, 0, Y) for y, r in ((.5, .34), (.66, .34), (.66, .26))], METALL, False); n.loft([n.ring((0, .63, 1.2), r, 12, 0, Y) for r in (.27, .001)], glut(lin('ffd76a')))
for i in range(12): n.klump(Vector((0, -.1, 1.15)) + Vector((math.cos(i * TAU / 12) * .73, .05, math.sin(i * TAU / 12) * .73)), .05, METALL)
n.rohr([(-.5, -.2, 1.6), (-.7, -.3, 2.2), (-.35, -.35, 2.6), (-.35, -.35, 3.0)], [.12, .12, .12, .14], 8, METALL); n.rohr([(.6, -.1, 1.3), (1.1, -.1, 1.5), (1.45, 0, 1.3), (1.45, .1, .9)], [.13, .13, .13, .16], 8, lin('8fa0ad')); fertig(n, "MaKessel")
n = neu(72)                                                              # Trichter links, Rutsche rechts
n.loft([n.ring((-1.35, -.1, z), r, 10, 0) for z, r in ((1.5, .16), (1.75, .2), (2.35, .62), (2.42, .64))], lambda p: hell(lin('5fb0f0'), random.uniform(.92, 1.06)), False); n.loft([n.ring((-1.35, -.1, z), r, 10, 0)[::-1] for z, r in ((1.75, .17), (2.4, .6))], hell(lin('5fb0f0'), .6), False)
stange(n, (-1.35, -.1, .25), (-1.35, -.1, 1.55), .13, METALL, 8); n.rohr([(-1.35, -.1, 1.1), (-.9, -.1, 1.0), (-.6, -.1, 1.1)], [.12, .12, .14], 8, METALL)
brett(n, (1.45, .55, .62), X, (0, .85, -.4), (.6, 1.1, .06), lin('e8b23f'))
for s in (-1, 1): brett(n, (1.45 + s * .3, .55, .7), X, (0, .85, -.4), (.05, 1.1, .2), lin('d09a30'))
fertig(n, "MaTeile")
n = neu(73); zah = [Vector((math.cos(i * TAU / 24) * (.5 if i % 4 < 2 else .4), 0, math.sin(i * TAU / 24) * (.5 if i % 4 < 2 else .4))) for i in range(24)]; n.loft([[p + Y * y for p in zah][::-1] for y in (-.06, .06)], lambda p: hell(ROT, random.uniform(.92, 1.06)), True, True); n.klump((0, .08, 0), .1, GOLD); fertig(n, "MaRad")
n = neu(74); stange(n, (0, 0, 0), (0, 0, .75), .04, METALL, 6); n.kugel((0, 0, .82), .12, 9, 6, ROT); n.kugel((0, 0, 0), .11, 8, 5, HOLZ2); fertig(n, "MaHebel")
n = neu(75); stange(n, (0, 0, 0), (0, 0, .5), .05, METALL, 6); n.kugel((0, 0, .58), .13, 9, 6, glut(WEISS)); fertig(n, "MaLampe")
n = neu(76)                                                              # Banane und Schale
n.rohr([(-.28, 0, .12), (-.14, 0, .03), (.06, 0, 0), (.25, 0, .1), (.32, 0, .17)], [.03, .08, .09, .06, .025], 7, lin('fff3c4')); fertig(n, "MaBanane")
n = neu(77); [n.blatt((0, 0, .02), P(w, 1, .25), .36, .16, lin('ffd23c'), .3, .5, 2) for w in range(0, 360, 90)]; n.klump((0, 0, .06), .05, HOLZ2); fertig(n, "MaSchale")

# ---------------------------------------------------------------- Affen: Fußball und Urlaub
n = neu(80); [stange(n, (s * .8, 0, 0), (s * .62, 0, 2.2), .05, HOLZ, 6) for s in (-1, 1)]; stange(n, (0, -.6, 0), (0, 0, 2.1), .045, HOLZ, 6); brett(n, (0, .04, 1.45), X, HOCH, (1.7, 1.15, .06), lin('2f5a40')); brett(n, (0, .02, 1.45), X, HOCH, (1.82, 1.27, .05), HOLZ2)
for x, z in ((-.5, 1.75), (-.1, 1.3), (.45, 1.65)): n.rohr([(x + math.cos(a) * .1, .08, z + math.sin(a) * .1) for a in (i * TAU / 8 for i in range(9))], [.014] * 9, 3, WEISS)
n.rohr([(-.4, .08, 1.72), (0, .08, 1.5), (.3, .08, 1.62)], [.014] * 3, 3, GOLD); [n.rohr([(.4 - d, .08, 1.05 - d), (.6 + d - .1, .08, 1.25)], [.014] * 2, 3, ROT) for d in (0,)]; fertig(n, "FuTafel")
n = neu(81); lofti(n, ((0, .3), (.12, .3), (.14, .22), (.24, .2)), 10, HOLZ2); lofti(n, ((.24, .08), (.42, .06), (.5, .16), (.8, .27), (.86, .28)), 12, lambda p: hell(GOLD, random.uniform(.92, 1.08)))
for s in (-1, 1): n.rohr([(s * .24, 0, .82), (s * .42, 0, .74), (s * .36, 0, .56), (s * .17, 0, .54)], [.025] * 4, 5, GOLD)
n.rohr([(-.14, .28, .66), (0, .31, .6), (.16, .28, .7)], [.03, .05, .02], 6, lin('ffe98a')); fertig(n, "FuPokal")
n = neu(82)                                                              # Liegestuhl
for s in (-1, 1): stange(n, (s * .36, -.75, .75), (s * .36, .65, .08), .035, HOLZ, 6); stange(n, (s * .36, -.45, .05), (s * .36, .35, .42), .035, HOLZ, 6)
n.loft([[Vector((x, y, z + d)) for x, d in ((-.33, 0), (.33, 0), (.33, -.03), (-.33, -.03))] for y, z in ((-.75, .78), (-.35, .42), (.1, .3), (.6, .2))], lambda p: hell((lin('3fb6c9'), WEISS)[int((p.x + 2) * 6) % 2], 1), True, True); fertig(n, "UrLiege")
n = neu(83); stange(n, (0, 0, 0), (0, 0, 2.3), .04, WEISS, 6); n.loft([n.ring((0, 0, z), r, 12, 0) for z, r in ((1.95, 1.25), (2.2, .85), (2.42, .02))], lambda p: hell((ROT, WEISS, GOLD, BLAU)[int((math.atan2(p.x, p.y) + 9) * 12 / TAU) % 4], 1), False); n.loft([n.ring((0, 0, z), r, 12, 0)[::-1] for z, r in ((1.95, 1.25), (2.4, .02))], CREME, False); fertig(n, "UrSchirm")
n = neu(84); [brett(n, (-.28 + .14 * i, 0, .02), X, Y, (.14, 1.7, .03), (ROSA, WEISS)[i % 2]) for i in range(5)]; fertig(n, "UrTuch")
n = neu(85)
for s in (-1, 1): brett(n, (s * .085, 0, 0), X, HOCH, (.14, .1, .03), DUNKEL); stange(n, (s * .15, 0, .02), (s * .17, -.2, .02), .01, DUNKEL, 4)
stange(n, (-.03, 0, .03), (.03, 0, .03), .012, DUNKEL, 4); fertig(n, "UrBrille")
n = neu(86); brett(n, (0, 0, .32), X, HOCH, (.85, .58, .26), lin('b5521f')); [brett(n, (x, 0, .32), X, HOCH, (.08, .6, .28), HOLZ2) for x in (-.25, .25)]; n.rohr([(-.12, 0, .6), (-.1, 0, .72), (.1, 0, .72), (.12, 0, .6)], [.02] * 4, 5, HOLZ2)
for x, z, c in ((-.05, .4, GOLD), (.08, .25, ROSA), (.33, .45, lin('5fb0f0'))): n.loft([n.ring((x, .135, z), r, 8, 0, Y) for r in (.07, .001)], c)
fertig(n, "UrKoffer")
n = neu(87); brett(n, (0, 0, 0), X, HOCH, (.3, .19, .12), DUNKEL); n.loft([n.ring((0, y, 0), r, 9, 0, Y) for y, r in ((.05, .08), (.15, .075), (.151, .001))], METALL); brett(n, (.09, 0, .12), X, HOCH, (.08, .05, .06), ROT); fertig(n, "UrKamera")

if __name__ == "__main__":
    print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
    S = lambda f: Matrix.Scale(f, 4)
    def kringel(i): w = .42 * i; r = 2.3 - .035 * i; return Vector((math.cos(w) * r, math.sin(w) * r, .5 + .03 * i))
    ZAHN = [(s * .5, .75 + .5 * i) for s in (-1, 1) for i in range(4)]
    kn = T((0, 1.5, .62)); auf = R(.45, 4, 'X')
    krok = [("KnLeib", EINS), ("KnKopf", kn @ auf), ("KnKiefer", kn @ R(-.1, 4, 'X')), ("KnTuch", kn @ T((0, .1, .05))), ("KnBacke", kn @ T((.72, .6, -.05)))] + [("KnZahn", kn @ R(-.1, 4, 'X') @ T((x, y, .03))) for x, y in ZAHN] + [("KnZahn", kn @ auf @ T((x, y, 0)) @ R(math.pi, 4, 'Y')) for x, y in ZAHN]
    BILD = {
        2: [("KoGlied%d" % (i % 2), T(kringel(i)) @ R(.42 * i, 4, 'Z') @ S(.5)) for i in range(34)] + [("KoKopf", T((1.5, 1.6, 1.9)) @ R(-.3, 4, 'Z') @ S(.62)), ("KoSchal0", T((1.35, 1.2, 1.75)) @ R(-.5, 4, 'X') @ S(.55)), ("KoSchal1", T((1.3, 1.0, 1.6)) @ R(-.5, 4, 'X') @ S(.55))],
        4: [("ScLeib", EINS), ("ScKopf", T((0, 1.0, 1.25))), ("ScSchlauch", T((0, 1.72, 1.18))), ("ScSchwanz", T((0, -.95, 1.0))), ("ScBeutel", T((0, -.1, 1.35)) @ S(.42)), ("ScLaub", T((.3, 2.9, 0)))] + [("ScBein", T((x, y, .8))) for x in (-.3, .3) for y in (-.6, .5)],
        10: krok,
        8: [("MaBoden", EINS), ("MaKessel", EINS), ("MaTeile", EINS), ("MaRad", T((.62, .86, 2.05)))] + [("MaHebel", T((x, .8, .3))) for x in (-1.45, -.5, .5, 1.45)],
        90: [("WuLeib", EINS), ("WuKopf", T((0, 3.7, 4.5))), ("WuSchwanz", T((0, -4.0, 4.4)))] + [("WuBein", T((x, y, 3.0))) for x in (-1.45, 1.45) for y in (-2.3, 2.2)],
        91: [("EmLaden", EINS), ("MaBoden", T((6, 0, 0))), ("MaKessel", T((6, 0, 0))), ("MaTeile", T((6, 0, 0))), ("MaRad", T((6, .9, 2.0))), ("UrLiege", T((10, 0, 0))), ("UrSchirm", T((11, 0, 0))), ("FuTafel", T((12.8, 0, 0))), ("FuPokal", T((14, 0, 0))), ("UrKoffer", T((10, 1.4, 0)))],
    }
    if len(sys.argv) < 2: raus(os.path.join(D, "..", "models", "tiere215.glb"), list(out.values()))
    for z, teile in BILD.items():
        if z >= 90 and len(sys.argv) < 2: continue
        objs = []
        for name, xf in teile: k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
        p = os.path.join(sys.argv[1], "t%d.png" % z) if len(sys.argv) > 1 else os.path.join(D, "..", "icons", "sz_fern%d.png" % z)
        render_icon(p, objs, 700 if len(sys.argv) > 1 else 480, cam_dir=(1.0, 1.5, .55))
        for o in objs: bpy.data.objects.remove(o)
        if len(sys.argv) < 2: subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
