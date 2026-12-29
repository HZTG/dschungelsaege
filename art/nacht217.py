# Runde 217 "Nachts ist etwas los": leuchtende Pflanzen (nachtglut.gd), Schlafwandler, Gespenst, Himmelsgemüse vom Polarlicht, geheime Party, Mondleiter
# -> models/nacht217.glb. Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. Bei Gn... färbt nachtglut.gd das Leuchten je Zone ein. Vorschau: python art/nacht217.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0))
DUNKEL = lin('1b1620'); CREME = lin('fff1d8'); WEISS = lin('fbfbf6'); ROT = lin('e0473c'); GOLD = lin('ffc93c'); BLAU = lin('3f7fd0'); ROSA = lin('ff9ec4')
HOLZ = lin('8a5a38'); HOLZ2 = lin('5f3c26'); HELL = lin('c99a62'); METALL = lin('b9c2c9'); GRAU = lin('6f6e78'); LILA = lin('8a63c9')
GRUEN = lin('4f8a4a'); GRUEN2 = lin('3a6b48'); GRUEN3 = lin('8fcf4a'); SCHNITT = lin('e2bd84')
STIEL = lin('4b8a68'); BLATTD = lin('2f6a55')
L = glut((1, 1, 1)); L2 = glut((.62, .62, .62)); L3 = glut((.34, .34, .34))


def lofti(n, zr, k, col, dreh=0.0, m=(0, 0), wellig=0.0, boden=False):
    n.loft([n.ring((m[0], m[1], z), lambda i, r=r: r * (1 + wellig * (i % 2)), k, dreh) for z, r in zr], col, True, boden)


_klump = Netz.klump
def klump(self, m, r, col, *a, **k):
    """kleine Punkte genügen als Achtflächner (die Pflanzen werden hundertfach gezeichnet)"""
    if r > .045: return _klump(self, m, r, col, *a, **k)
    m = Vector(m); x, y, z = Vector((r, 0, 0)), Vector((0, r, 0)), Vector((0, 0, r))
    for u, v, w in ((x, y, z), (y, -x, z), (-x, -y, z), (-y, x, z), (y, x, -z), (-x, y, -z), (-y, -x, -z), (x, -y, -z)): self.tri(m + u, m + v, m + w, col)
Netz.klump = klump


def auge(n, m, r, farbe=DUNKEL):
    m = Vector(m); n.kugel(m, r, 7, 4, WEISS); n.kugel(m + Y * r * .7, r * .55, 6, 3, farbe)


# ---------------------------------------------------------------- Leuchtende Pflanzen (Höhe um 1 m)
n = neu(1)                                                              # Laternen-Glocken
for i, (w, h) in enumerate(((10, 1.0), (135, .8), (255, .62))):
    p = P(w, 1); q = [Vector((0, 0, 0)), p * .1 + HOCH * h * .6, p * .3 + HOCH * h, p * .46 + HOCH * (h - .06)]
    n.rohr(q, [.035, .028, .02, .014], 5, STIEL); m = q[-1]
    n.loft([n.ring(m + HOCH * z, r, 6) for z, r in ((0, .04), (-.09, .13), (-.2, .15), (-.27, .2))], lambda c, m=m: L if c.z < m.z - .16 else L2, False); n.kugel(m - HOCH * .25, .06, 5, 3, L)
for i in range(4): p = P(i * 90 + 40, 1); n.blatt((0, 0, .02), (p.x, p.y, .55), .42, .16, BLATTD, .3, .5, 2)
fertig(n, "GnGlocke")
n = neu(2)                                                              # Schnecken-Farn mit Lichtpunkten
for i in range(6):
    p = P(i * 60, 1); g = .75 + .35 * (i % 2); q = []
    for t in range(9):
        if t < 5: q.append(p * (.05 + .05 * t) + HOCH * g * t / 5)
        else: a = (t - 4) * 1.15; q.append(p * (.25 + .13 * math.sin(a)) + HOCH * (g * .82 + .13 * math.cos(a) - .02 * t))
    n.rohr(q, [.035, .034, .032, .03, .028, .025, .022, .02, .03], 4, BLATTD if i % 2 else STIEL)
    for t in (1, 2, 3, 4): n.klump(q[t] + p * .05, .035, L)
    n.klump(q[-1], .06, L)
fertig(n, "GnFarn")
n = neu(3)                                                              # Seestern-Kelch
n.rohr([(0, 0, 0), (0, 0, .34)], [.05, .06], 6, STIEL)
for i in range(7): p = P(i * 51.4, 1); n.blatt(p * .03 + HOCH * .34, (p.x, p.y, .75), .46, .2, L2, .3, .5, 2)
for i in range(5): p = P(i * 72 + 20, 1); n.blatt(p * .02 + HOCH * .36, (p.x, p.y, 1.8), .3, .13, L, .3, .3, 1); n.blatt((0, 0, .03), (p.x, p.y, .3), .44, .2, BLATTD, .25, .2, 2)
n.klump((0, 0, .46), .08, L); fertig(n, "GnKelch")
n = neu(4)                                                              # Pusteblume
for w, h, r in ((0, .95, .2), (150, .66, .14)):
    p = P(w, .1); m = p + HOCH * h; n.rohr([P(w, .02), p * .6 + HOCH * h * .5, m], [.03, .022, .018], 5, STIEL); n.klump(m, r * .3, L2)
    for i in range(18):
        z = 1 - 2 * (i + .5) / 18; s = math.sqrt(1 - z * z); d = Vector((math.cos(i * 2.4) * s, math.sin(i * 2.4) * s, z)); a = m + d * r
        n.tri(m + d * r * .3, a + d.orthogonal() * .008, a - d.orthogonal() * .008, L3); n.klump(a, .028, L)
for i in range(5): p = P(i * 72, 1); n.blatt((0, 0, .02), (p.x, p.y, .3), .36, .12, BLATTD, .25, .2, 2)
fertig(n, "GnPuste")
n = neu(5)                                                              # Koralle
def ast(a, d, l, r, t):
    b = a + d * l; n.rohr([a, b], [r, r * .7], 5, STIEL if t == 2 else L3 if t == 1 else L2)
    if t == 0: n.klump(b, r * 1.7, L); return
    for w in (-1, 1): e = Vector((random.uniform(-.8, .8), random.uniform(-.8, .8), 0)); ast(b, (d + e * .75 + HOCH * .3).normalized(), l * .78, r * .72, t - 1)
for i in range(3): ast(P(i * 120, .04), (P(i * 120, .55) + HOCH).normalized(), .32, .055, 2)
fertig(n, "GnKoralle")
n = neu(6)                                                              # Kringel-Ranke mit Leuchtbeere
q = [Vector((math.cos(t * .75) * .13 * (1 - t / 16), math.sin(t * .75) * .13 * (1 - t / 16), t * .085)) for t in range(13)]
n.rohr(q, [.04 - .0022 * t for t in range(13)], 5, STIEL)
for t in (3, 6, 9): d = q[t].normalized(); n.blatt(q[t], (d.x, d.y, .4), .24, .13, BLATTD, .3, .4, 2)
q2 = [q[-1], q[-1] + Vector((.1, 0, .1)), q[-1] + Vector((.24, 0, .04)), q[-1] + Vector((.27, 0, -.08))]; n.rohr(q2, [.014] * 4, 4, STIEL); n.kugel(q2[-1] - HOCH * .1, .13, 7, 5, L)
for t in (2, 5, 8): n.klump(q[t] * 1.35 + HOCH * .03, .04, L)
fertig(n, "GnRanke")
n = neu(7)                                                              # Kristall-Blume
for i in range(6): p = P(i * 60 + 15, 1); kristall(n, p * .05, (p.x * .7, p.y * .7, 1), .4 + .14 * (i % 2), .065, L2, L, 5)
kristall(n, (0, 0, 0), (0, 0, 1), .8, .09, L2, L, 5); n.klump((0, 0, .03), .16, GRAU, .4); fertig(n, "GnKristall")
n = neu(8)                                                              # Pilze mit leuchtenden Lamellen
for x, y, h, r in ((0, 0, .62, .3), (.27, .1, .36, .2), (-.2, .2, .26, .16), (.02, -.26, .42, .2)):
    n.rohr([(x * .8, y * .8, 0), (x, y, h * .6), (x, y, h)], [.055, .04, .045], 6, lin('d9d4e8')); lofti(n, ((h - .02, .04), (h - .01, r)), 8, L, m=(x, y)); lofti(n, ((h - .01, r), (h + r * .35, r * .8), (h + r * .62, r * .3)), 8, LILA, m=(x, y))
    for i in range(4): n.klump((x + math.cos(i * 1.7) * r * .55, y + math.sin(i * 1.7) * r * .55, h + r * .48), r * .13, L, .6)
fertig(n, "GnPilz")

# ---------------------------------------------------------------- Schlafwandler
n = neu(20)                                                             # Zipfelmütze, sitzt im Ursprung auf dem Kopf
for i, (z0, r0, z1, r1, x0, x1) in enumerate(((0, .21, .1, .2, 0, 0), (.1, .2, .2, .16, 0, .03), (.2, .16, .29, .11, .03, .1), (.29, .11, .32, .07, .1, .2), (.32, .07, .26, .045, .2, .3))):
    n.loft([n.ring((x0, 0, z0), r0, 8), n.ring((x1, 0, z1), r1, 8)], (BLAU, CREME)[i % 2], True)
n.rohr([Vector((math.cos(a) * .21, math.sin(a) * .21, .01)) for a in [i * TAU / 10 for i in range(11)]], [.045] * 11, 5, CREME); n.klump((.33, 0, .2), .075, CREME); fertig(n, "Zipfel")
n = neu(21)                                                             # Bett auf vier Beinen
brett(n, (0, 0, .36), X, Y, (1.25, 2.3, .16), HOLZ); [brett(n, (sx * .56, sy * 1.08, .3), X, Y, (.13, .13, .6), HOLZ2) for sx in (-1, 1) for sy in (-1, 1)]
brett(n, (0, -1.12, .75), X, Y, (1.25, .12, .7), HOLZ); brett(n, (0, 1.12, .52), X, Y, (1.25, .12, .4), HOLZ); brett(n, (0, 0, .5), X, Y, (1.12, 2.1, .16), CREME)
n.kugel((0, -.78, .62), .32, 9, 5, WEISS, 0, 1, .42); [n.klump((s * .56, -1.12, 1.14), .09, GOLD) for s in (-1, 1)]; fertig(n, "Bett")
n = neu(22)
for i in range(5): brett(n, (0, -.25 + .3 * i, .62), X, Y, (1.24, .3, .16), (BLAU, CREME, ROT, CREME, GOLD)[i])
fertig(n, "Decke")

# ---------------------------------------------------------------- Das ängstliche Gespenst (Höhe 1,5 m, Füße im Ursprung)
G = glut(lin('b9c8e8'), .55); G2 = glut(lin('8fa4d0'), .5)
n = neu(30); n.loft([n.ring((0, 0, z), lambda i, r=r, w=w: r * (1 + w * (i % 2)), 12) for z, r, w in ((.0, .5, .2), (.16, .46, .1), (.5, .4, 0), (.95, .4, 0), (1.25, .34, 0), (1.45, .2, 0), (1.52, .03, 0))], lambda p: G if p.z > .3 else G2, False)
fertig(n, "Geist")
n = neu(31); n.rohr([(0, 0, 0), (0, .08, -.2), (0, .1, -.4)], [.1, .1, .05], 6, G); fertig(n, "GeistArm")
n = neu(32)
for s in (-1, 1): n.kugel((s * .14, .36, 1.12), .1, 8, 5, DUNKEL, 0, 1, 1.3); n.klump((s * .14 + .03, .45, 1.17), .032, L)
[n.klump((s * .25, .34, .98), .06, glut(ROSA, .8), .5) for s in (-1, 1)]; fertig(n, "GeistAugen")
n = neu(33); n.kugel((0, .4, .88), .055, 7, 4, DUNKEL); fertig(n, "GeistMund")
n = neu(34); n.kugel((0, .36, .8), .17, 9, 5, DUNKEL, 0, 1, 1.25); n.blatt((0, .46, .7), (0, .3, -1), .18, .13, ROT, .2, .2, 1); fertig(n, "GeistBuh")
n = neu(35); brett(n, (0, 0, .5), X, Y, (.08, .06, 1.0), HOLZ2); brett(n, (0, .04, .95), X, Y, (1.1, .05, .5), SCHNITT); fertig(n, "GeistSchild")

# ---------------------------------------------------------------- Himmelsgemüse, wächst wo das Polarlicht den Boden berührt (1,2 bis 1,6 m)
def beiblatt(n, k=5, l=.6):
    for i in range(k): p = P(i * 360 / k + 20, 1); n.blatt((0, 0, .02), (p.x, p.y, .5), l, l * .42, GRUEN if i % 2 else GRUEN2, .3, .5, 2)
def gesicht(n, y, z, g=1.0):
    for s in (-1, 1): auge(n, (s * .13 * g, y, z), .075 * g)
n = neu(40); beiblatt(n); n.rohr([(0, 0, 0), (0, 0, .3)], [.09, .06], 6, STIEL); n.kugel((0, 0, .52), .3, 9, 5, L2, 0, 1, 1.25)
for i in range(6): p = P(i * 60, 1); n.blatt(p * .16 + HOCH * .3, (p.x * .5, p.y * .5, 1), .62, .3, GRUEN3, .35, -.5, 2)
fertig(n, "PoKnospe")
n = neu(41); beiblatt(n)                                                 # Sternbirne
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((.05, .15), (.2, .42), (.5, .5), (.8, .36), (1.05, .24), (1.2, .1))], glut(lin('ffd84a'), .55)); gesicht(n, .46, .62)
for i in range(5):
    a = i * 72; p = P(a, .1, 1.0); q = Vector((math.sin(math.radians(a)) * .34, 0, 1.42 + math.cos(math.radians(a)) * .34)); m = Vector((0, 0, 1.42))
    l = m + (q - m) * .45 + Y * .0; s = Vector((math.cos(math.radians(a)), 0, -math.sin(math.radians(a)))) * .13
    for t in (-1, 1): n.tri(q, l + s, m + Y * .1 * t, glut(GOLD)); n.tri(q, l - s, m + Y * .1 * t, glut(lin('fff0a0')))
fertig(n, "PoBirne")
n = neu(42); beiblatt(n, 4, .5)                                          # Wolkenkohl
for m, r in (((0, 0, .62), .42), ((.36, .05, .5), .28), ((-.36, .02, .52), .3), ((.12, .1, .95), .27), ((-.17, -.05, .9), .26)): n.klump(m, r, bunt(glut(lin('dfeaff'), .7), glut(WEISS, .75)) if False else glut(lin('dfeaff'), .6), .85, .08)
gesicht(n, .42, .68); fertig(n, "PoKohl")
n = neu(43)                                                              # Singende Rübe
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((.0, .3), (.25, .46), (.6, .5), (.85, .38), (.98, .12))], lambda p: glut(lin('ff5fa8'), .55) if p.z > .45 else glut(lin('ffd9ea'), .6)); gesicht(n, .44, .66)
n.kugel((0, .46, .38), .12, 8, 4, DUNKEL, 0, 1, 1.3)
for i in range(6): p = P(i * 60, 1); n.blatt((0, 0, .92), (p.x * .5, p.y * .5, 1), .75, .22, GRUEN3 if i % 2 else GRUEN, .3, .5, 2)
fertig(n, "PoRuebe")
n = neu(44)                                                              # Raketen-Gurke
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((.2, .2), (.35, .27), (.9, .29), (1.25, .2), (1.45, .04))], lambda p: glut(lin('4fd86a'), .5) if int(p.z * 7) % 2 else glut(lin('8ff08a'), .5), True, True); gesicht(n, .27, .95, .85)
for i in range(4): p = P(i * 90 + 45, 1); n.tri(p * .2 + HOCH * .55, p * .5 + HOCH * .02, p * .2 + HOCH * .22, ROT); n.tri(p * .2 + HOCH * .22, p * .5 + HOCH * .02, p * .2 + HOCH * .55, ROT)
n.loft([n.ring((0, 0, z), r, 7) for z, r in ((.08, .17), (.22, .12))], METALL, True, True); fertig(n, "PoGurke")
n = neu(45); beiblatt(n)                                                 # Kicher-Erbsen in der Schote
q = [Vector((-.62 + .155 * i, 0, .55 + .3 * ((i - 4) / 4) ** 2)) for i in range(9)]; n.rohr(q, [.02, .1, .16, .19, .2, .19, .16, .1, .02], 7, GRUEN); n.rohr([(0, 0, 0), (0, 0, .4)], [.07, .05], 6, STIEL)
for i in range(1, 8, 2): n.kugel(q[i] + Y * .13 + HOCH * .06, .15, 8, 5, glut(lin('a8ff5a'), .6)); [n.klump(q[i] + Vector((s * .05, .27, .1)), .025, DUNKEL) for s in (-1, 1)]
fertig(n, "PoErbse")
n = neu(46); beiblatt(n)                                                 # Regenbogen-Melone
RB = [glut(lin(c), .6) for c in ('ff5a5a', 'ffa43c', 'ffe24a', '5ae06a', '4aa8ff', 'a06aff')]
g = 12; ringe = [n.ring((0, 0, .5 + math.sin(a) * .46), max(math.cos(a) * .56, .01), g) for a in [-1.45 + i * .48 for i in range(7)]]
for r0, r1 in zip(ringe, ringe[1:]):
    for i in range(g): j = (i + 1) % g; n.viereck(r0[i], r0[j], r1[j], r1[i], RB[i % 6])
gesicht(n, .54, .58); n.rohr([(0, 0, .95), (.06, 0, 1.12), (.18, 0, 1.14)], [.04, .03, .02], 5, GRUEN2); fertig(n, "PoMelone")

# ---------------------------------------------------------------- Geheime Party
n = neu(50)                                                             # DJ-Pult aus einem halben Stamm mit zwei Baumscheiben
brett(n, (0, 0, .45), X, Y, (2.0, .7, .9), HOLZ); brett(n, (0, 0, .94), X, Y, (2.2, .85, .1), SCHNITT); brett(n, (0, .37, .5), X, Y, (1.7, .04, .55), HOLZ2)
for i in range(7): brett(n, (-.72 + .24 * i, .4, .5), X, Y, (.15, .04, .15 + .3 * abs(math.sin(i * 1.7))), glut((lin('ff5a9e'), lin('5ad0ff'), lin('ffe24a'))[i % 3]))
brett(n, (0, -.05, 1.03), X, Y, (.34, .4, .08), DUNKEL); [n.klump((x, .05 * y, 1.09), .03, glut(c)) for x, y, c in ((-.1, 1, ROT), (0, -1, GOLD), (.1, 1, lin('5ad0ff')))]; fertig(n, "DjPult")
n = neu(51); lofti(n, ((0, .3), (.05, .3)), 14, HOLZ2, boden=True)
for i in range(3): lofti(n, ((.05 + .004 * i, .28 - .08 * i), (.054 + .004 * i, .28 - .08 * i)), 14, (SCHNITT, HELL, ROT)[i])
brett(n, (.18, 0, .062), X, Y, (.1, .03, .01), WEISS); fertig(n, "DjScheibe")
n = neu(52)                                                             # Lautsprecher: hohler Stamm mit zwei Pilzhüten
n.loft([n.ring((0, 0, z), r, 10) for z, r in ((0, .5), (.2, .44), (1.7, .42), (1.75, .36))], bunt(HOLZ, HOLZ2)); scheibe(n, 1.751, .35, 10, SCHNITT)
for z, r in ((.62, .33), (1.28, .22)): n.loft([n.ring((0, y, z), q, 10, 0, Y) for y, q in ((.38, r), (.46, r), (.47, r * .82), (.4, r * .3))], lambda p: DUNKEL); n.kugel((0, .42, z), r * .3, 7, 4, L)
fertig(n, "DjBox")
n = neu(53); n.loft([n.ring((0, 0, z), r, 8) for z, r in ((0, .15), (.13, .1), (.26, .05), (.38, .005))], lambda p: (ROT, GOLD, BLAU)[int(p.z * 9) % 3]); n.klump((0, 0, .39), .05, glut(GOLD)); fertig(n, "PartyHut")
n = neu(54); n.rohr([Vector((math.sin(a) * .24, 0, math.cos(a) * .24)) for a in [-1.5 + i * .5 for i in range(7)]], [.03] * 7, 5, DUNKEL); [n.kugel((s * .24, 0, 0), .1, 8, 4, ROT) for s in (-1, 1)]; [n.klump((s * .33, 0, 0), .04, glut(GOLD)) for s in (-1, 1)]; fertig(n, "Kopfhoerer")
n = neu(56)                                                             # Tarn-Busch, dahinter verstecken sich die Tiere
for i in range(9): p = P(i * 40, .2 + .16 * (i % 3), .3 + .18 * (i % 4)); n.klump(p, .3, bunt(GRUEN, GRUEN2, lin('5f9c34')), .85, .2)
fertig(n, "TarnBusch")

# ---------------------------------------------------------------- Mondleiter
n = neu(60)                                                             # ein Stück Leiter, 2 m hoch, steht im Ursprung
for s in (-1, 1): n.rohr([(s * .55, 0, 0), (s * .57, .02, 1), (s * .55, 0, 2.04)], [.075, .07, .075], 6, bunt(HOLZ, HELL)); n.rohr([(s * .55, 0, -.06), (s * .55, 0, .1)], [.1, .1], 6, SCHNITT)
for i in range(4): stange(n, (-.6, 0, .3 + .5 * i), (.6, 0, .3 + .5 * i), .05, SCHNITT if i % 2 else HELL, 6)
fertig(n, "LeiterStueck")
n = neu(61)                                                             # Fuß mit Stützen und Steinen
for s in (-1, 1): stange(n, (s * 1.6, -.9, 0), (s * .55, 0, 2.4), .1, HOLZ, 6); stange(n, (s * 1.6, .9, 0), (s * .55, 0, 2.4), .1, HOLZ2, 6); [n.klump((s * 1.6, y, .1), .3, GRAU, .7) for y in (-.9, .9)]
brett(n, (0, 0, .06), X, Y, (1.8, 1.0, .12), HOLZ2); fertig(n, "LeiterFuss")
n = neu(62)                                                             # Korb mit Seilrolle
lofti(n, ((0, .5), (.1, .56), (.55, .62), (.6, .66), (.66, .62)), 10, bunt(HELL, HOLZ), boden=True); [n.rohr([P(w, .6, .6), P(w, .3, 1.7), (0, 0, 2.1)], [.025] * 3, 4, CREME) for w in (45, 135, 225, 315)]; n.kugel((0, 0, 2.15), .1, 7, 4, METALL); fertig(n, "LeiterKorb")
n = neu(63)                                                             # die neue Birne, Gewinde unten
BI = glut(lin('ffe9a0')); n.kugel((0, 0, .95), .48, 11, 7, BI); n.loft([n.ring((0, 0, z), r, 9) for z, r in ((.32, .2), (.45, .24), (.62, .36))], BI)
for i in range(4): lofti(n, ((.03 + .08 * i, .17), (.07 + .08 * i, .21), (.11 + .08 * i, .17)), 9, METALL, boden=i == 0)
fertig(n, "MondBirne")
n = neu(64); n.kugel((0, 0, .95), .48, 11, 7, lin('3a3540')); n.loft([n.ring((0, 0, z), r, 9) for z, r in ((.32, .2), (.45, .24), (.62, .36))], lin('2c2830'))
for i in range(4): lofti(n, ((.03 + .08 * i, .17), (.07 + .08 * i, .21), (.11 + .08 * i, .17)), 9, METALL, boden=i == 0)
n.rohr([(-.2, .42, .9), (0, .49, 1.05), (.05, .5, .95), (.22, .42, 1.1)], [.015] * 4, 4, CREME); fertig(n, "MondBirneAlt")
n = neu(65)                                                             # der Mond aus der Nähe: Kugel (Radius 5) mit Kratern, unten die Fassung. Kein Gesicht
KR = [(Vector((.5, .8, .3)).normalized(), .28), (Vector((-.6, .7, .1)).normalized(), .2), (Vector((-.1, .9, .55)).normalized(), .16), (Vector((.8, -.2, .5)).normalized(), .3), (Vector((-.7, -.5, .4)).normalized(), .26), (Vector((.1, -.9, 0)).normalized(), .24), (Vector((.15, .95, -.25)).normalized(), .14)]
def mondpunkt(a, b):
    d = Vector((math.cos(a) * math.cos(b), math.cos(a) * math.sin(b), math.sin(a))); r = 5.0
    for k, w in KR:
        t = d.angle(k) / w
        if t < 1: r -= .45 * (1 - t * t)
        elif t < 1.35: r += .14 * (1 - abs(t - 1.17) / .18)
    return d * r
H = 20; V = 12
ringe = [[mondpunkt(-1.32 + (1.55 + 1.32) * v / V, h * TAU / H) for h in range(H)] for v in range(V + 1)]
def mfarbe(p):
    d = p.normalized(); return hell(lin('8f94b8'), .8) if any(d.angle(k) < w * .95 for k, w in KR) else hell(lin('b9bdd6'), random.uniform(.93, 1.05))
n.loft(ringe, mfarbe); lofti(n, ((-5.3, .8), (-5.2, 1.0), (-4.7, 1.0)), 12, METALL, boden=True); lofti(n, ((-5.31, .45), (-5.3, .45)), 10, DUNKEL, boden=True); fertig(n, "MondNah")
n = neu(66); [brett(n, (0, -.6 + .3 * i, 0), X, Y, (2.6, .27, .1), (HELL, HOLZ)[i % 2]) for i in range(5)]; [stange(n, (s * 1.2, y, 0), (s * 1.2, y, .8), .05, HOLZ2, 5) for s in (-1, 1) for y in (-.62, .62)]; [stange(n, (s * 1.2, -.62, .78), (s * 1.2, .62, .78), .04, HOLZ, 5) for s in (-1, 1)]; fertig(n, "LeiterPodest")
n = neu(67); brett(n, (0, 0, .3), X, Y, (.9, .6, .6), ROT); brett(n, (0, 0, .62), X, Y, (.95, .65, .06), hell(ROT, .7)); n.rohr([(-.2, 0, .64), (-.2, 0, .78), (.2, 0, .78), (.2, 0, .64)], [.03] * 4, 5, METALL); brett(n, (0, .31, .3), X, Y, (.3, .02, .3), WEISS); fertig(n, "WerkzeugKiste")
n = neu(68); lofti(n, ((0, .22), (.1, .23), (.2, .15), (.24, .03)), 9, GOLD); lofti(n, ((0, .3), (.03, .3)), 9, GOLD, boden=True); fertig(n, "BauHelm")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()), len(out))
if len(sys.argv) < 2:
    raus(os.path.join(D, "..", "models", "nacht217.glb"), list(out.values()))
elif sys.argv[1] == "--bilder":                                                # Bildchen für die Entdecker-Wand
    for nm, teile in {"nacht_schlaf": ["Zipfel"], "nacht_geist": ["Geist", "GeistAugen", "GeistMund"], "nacht_polar": ["PoMelone"], "nacht_party": ["DjBox"], "nacht_mond": ["MondBirne"]}.items():
        render_icon(os.path.join(D, "..", "icons", nm + ".png"), [out[t] for t in teile], 96, cam_dir=(.5, 1.6, .6))
else:
    namen = list(out)
    for s in range(0, len(namen), 12):
        objs = []
        for i, nm in enumerate(namen[s:s + 12]):
            o = out[nm]; g = max(max(o.dimensions), .01)
            k = o.copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = T(((i % 4) * -2.2, 0, -(i // 4) * 2.2)) @ Matrix.Scale(1.7 / g, 4); objs.append(k)
        render_icon(os.path.join(sys.argv[1], "n217_%d.png" % (s // 12)), objs, 900, cam_dir=(.25, 1.6, .35))
        for o in objs: bpy.data.objects.remove(o)
        print(s // 12, namen[s:s + 12])
