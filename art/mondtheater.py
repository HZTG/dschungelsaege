# zonen183, Zone 19: Mondtheater (spaet_mondtheater.gd) -> models/mondtheater.glb, icons/sz_19.png.
# Riesenpilz als Dach, Leinwand zwischen zwei Pilzen, Bühne aus Stämmen, geschnitztes Publikum, flache Schattenfiguren.
from kit183 import *

LILA = lin('6d5bb8'); LILA2 = lin('8f7ad6'); DUNKEL = lin('3a2d63'); STIEL = lin('d9cdf0'); STIEL2 = lin('bfb0e0'); LICHT = lin('7ff0e0'); ROSA = lin('ff8fd0')
HOLZ = lin('8a5f43'); HELL = lin('c08a5a'); ROT = lin('b8324a'); ROT2 = lin('8f2540'); GOLD = lin('f3c258'); MOND = lin('ffeab0'); WAND = lin('f2e8bd')
SCH = lin('1d1438'); LAUB = lin('4f9a72'); ORANGE = lin('ff9a3d')
LW = 6.5; LU = 1.5; LO = 9.3; LY = -2.6        # Leinwand: halbe Breite, unten, oben, Tiefe (wie im Skript)

# ---- Riesenpilz: Stiel hinter der Leinwand, Hut über den Kronen
n = neu(1)
ST = [((0, -7.2, 0), 2.9), ((.2, -7.1, 2.5), 2.1), ((.5, -6.8, 9), 1.75), ((.2, -6.4, 18), 1.6), ((0, -6, 26), 1.9), ((0, -6, 29.6), 2.6)]
n.loft([n.ring(p, r, 14) for p, r in ST], bunt(STIEL, STIEL2), False)
for i in range(9):
    a = i * 40 + 11; h = 3 + i * 2.5; m = Vector((0, -6.8, h)) + P(a, 1.7)
    n.loft([n.ring(m + Vector((0, 0, dz)), r, 8) for dz, r in ((-.25, .3), (0, 1.0), (.3, .55), (.42, .05))], glut(LICHT if i % 2 else ROSA, .8), True, True)
for i in range(11):
    a = i * 33 - 5; q = Vector((0, -7.2, 0)) + P(a, 2.5, .5)
    if abs(q.x) > 6 or q.y > -4.2: continue
    n.kugel(q, .55, 7, 4, hell(STIEL2, .8))
fertig(n, "Stiel")
n = neu(2)                    # Hut, Ursprung unter dem Hut in der Mitte
PRO = ((1.9, .6), (6.5, -.1), (10.4, -.9), (11.0, -.3), (10.4, 1.4), (8.4, 3.9), (5.6, 5.8), (2.6, 6.9), (.05, 7.2))
K = 26
rr = lambda i, r: r * (1 + .035 * math.sin(i * 3) + .02 * math.cos(i * 5))
Q = [[Vector((math.cos(i / K * TAU) * rr(i, r), math.sin(i / K * TAU) * rr(i, r), h)) for i in range(K)] for r, h in PRO]
for s, (a, b) in enumerate(zip(Q, Q[1:])):
    for i in range(K):
        j = (i + 1) % K
        if s < 2: c = glut(LICHT, .75) if i % 2 else (*hell(LILA2, .9), 1)
        else: c = hell(random.choice((LILA, LILA2, LILA)), random.uniform(.85, 1.12))
        n.viereck(a[i], a[j], b[j], b[i], c)
for i in range(17):           # leuchtende Tupfen
    a = random.uniform(0, 360); t = random.uniform(.12, .85); s = 3 + min(4, int(t * 5)); u = t * 5 % 1
    r = PRO[s][0] * (1 - u) + PRO[s + 1][0] * u; h = PRO[s][1] * (1 - u) + PRO[s + 1][1] * u
    d = Vector((PRO[s][1] - PRO[s + 1][1], PRO[s][0] - PRO[s + 1][0]))
    ax = (P(a, 1) * abs(d.x) + HOCH * abs(d.y)).normalized(); m = P(a, r, h); g = random.uniform(.6, 1.25)
    n.loft([n.ring(m + ax * z, g * f, 8, 0, ax) for z, f in ((-.3, 1), (.12, .95), (.28, .5))], glut(ROSA if i % 3 else LICHT, .85), True)
fertig(n, "Hut")
n = neu(3)                    # Mondsichel auf dem Hut, dreht sich langsam. Ursprung auf der Hutspitze
stange(n, (0, 0, -.5), (0, 0, 2.2), .22, GOLD, 7, .12)
def sichel(n, m, R0, dick, col, k=18):
    a = [Vector((math.cos(w) * R0, 0, math.sin(w) * R0)) for w in [math.radians(50 + 260 * i / k) for i in range(k + 1)]]
    e0, e1 = a[0], a[-1]; mi = (e0 + e1) / 2; r2 = (e0 - mi).length * 1.08
    b = [mi + Vector((-math.sqrt(max(0, 1 - (1 - 2 * i / k) ** 2)) * r2 * .8, 0, (1 - 2 * i / k) * (e0 - mi).length)) for i in range(k + 1)]
    m = Vector(m); y = Vector((0, dick, 0))
    for i in range(k):
        f = lambda s: col if s else hell(col, .8)
        d = math.sin(i / k * math.pi) * .8 + .2; d2 = math.sin((i + 1) / k * math.pi) * .8 + .2
        A, A2, B, B2 = m + a[i], m + a[i + 1], m + b[i], m + b[i + 1]; M = (A + B) / 2; M2 = (A2 + B2) / 2
        for s in (1, -1):
            n.viereck(A, A2, M2 + y * d2 * s, M + y * d * s, col); n.viereck(M + y * d * s, M2 + y * d2 * s, B2, B, (*hell(col[:3], .85), *col[3:]))
sichel(n, (.6, 0, 4.7), 2.7, .55, glut(MOND, .95))
fertig(n, "Sichel")

# ---- Bühne, Leinwand, Rahmen, Rampe, Lichter
n = neu(4)
for i in range(18): x = -7.2 + i * .847; brett(n, (x, .1, .78), (1, 0, 0), (0, 1, 0), (.8, 5.2, .22), hell(random.choice((HOLZ, HELL)), random.uniform(.85, 1.1)))
for i in range(13): x = -7.1 + i * 1.183; stange(n, (x, 2.55, 0), (x, 2.55, .72), .3, hell(HOLZ, random.uniform(.7, .95)), 7)
for x in (-7.3, 7.3):
    for y in (-2.2, -.6, 1.0): stange(n, (x, y, 0), (x, y, .7), .3, hell(HOLZ, .8), 7)
n.viereck((-LW, LY, LU), (LW, LY, LU), (LW, LY, LO), (-LW, LY, LO), glut(WAND, .8))
for x0, r in ((-4.6, 3.0), (-1.2, 2.2), (1.7, 2.8), (4.7, 2.4)):  # Hügel aus farbigem Pergament
    ps = [Vector((max(-LW, min(LW, x0 + math.cos(math.radians(w)) * r * 1.25)), LY + .03 + x0 * .001, LU + math.sin(math.radians(w)) * r * .5)) for w in range(0, 181, 20)]
    for a, b in zip(ps, ps[1:]): n.tri((x0, LY + .03 + x0 * .001, LU), b, a, glut(lin('8f86a8'), .5))
for x in (-LW - .55, LW + .55):                        # zwei Pilze halten die Leinwand
    n.loft([n.ring((x, LY - .1, z), r, 10) for z, r in ((0, 1.0), (1, .62), (6, .5), (10.4, .62))], bunt(STIEL, STIEL2), False)
    n.loft([n.ring((x, LY - .1, z), r, 12) for z, r in ((10.2, .6), (10.0, 2.0), (10.3, 2.25), (11.3, 1.6), (11.9, .1))], bunt(ROSA, lin('d874b8')), True)
    for i in range(6): n.kugel(Vector((x, LY - .1, 10.85)) + P(i * 60, 1.85), .24, 6, 4, glut(LICHT))
stange(n, (-LW - .6, LY + .05, LO + .15), (LW + .6, LY + .05, LO + .15), .34, hell(HOLZ, 1.1), 9)
stange(n, (-LW - .4, LY - .1, LU - .2), (LW + .4, LY - .1, LU - .2), .24, HOLZ, 8)
for i in range(13):                                    # Zackenborte
    x = -6 + i; c = ROT if i % 2 else GOLD
    n.viereck((x - .5, LY + .36, LO + .25), (x + .5, LY + .36, LO + .25), (x + .4, LY + .36, LO - .45), (x - .4, LY + .36, LO - .45), c); n.tri((x - .4, LY + .36, LO - .45), (x + .4, LY + .36, LO - .45), (x, LY + .36, LO - .85), hell(c, .9))
for x in (-5.4, 5.4):                                  # Treppen links und rechts
    for s in range(3): brett(n, (x, 2.95 + s * .5, .66 - s * .25), (1, 0, 0), (0, 1, 0), (2.2, .56, .16), hell(HELL, 1 - s * .06))
    for d in (-1, 1): brett(n, (x + d * 1.0, 3.4, .3), (1, 0, 0), (0, .9, -.43), (.12, 1.7, .2), hell(HOLZ, .8))
for x in (-3, 0, 3):                                   # Muschel-Lampen am Bühnenrand
    n.loft([n.ring((x, 2.62, .9 + z), lambda i, r=r: r, 9) for z, r in ((0, .18), (.12, .34), (.3, .42))], bunt(GOLD), False)
    n.kugel((x, 2.55, 1.18), .24, 8, 5, glut(MOND))
fertig(n, "Buehne")
n = neu(5)                    # Vorhang-Hälfte: 1 m breit nach +X, wird im Spiel breit gezogen
for i in range(12):
    x0, x1 = i / 12, (i + 1) / 12; y0, y1 = (.05 if i % 2 else 0), (0 if i % 2 else .05)
    n.viereck((x0, y0, 0), (x1, y1, 0), (x1, y1, 1), (x0, y0, 1), ROT if i % 2 else ROT2)
    for d in (-.01, .01): n.viereck((x0, y0 + d, .0), (x1, y1 + d, .0), (x1, y1 + d, .035), (x0, y0 + d, .035), GOLD)
fertig(n, "Vorhang")

# ---- Zuschauerraum
n = neu(6)
REIHEN = [(6.2, 2.0, 5.2), (8.6, 2.4, 6.2)]
for y, a, b in REIHEN:
    for s in (-1, 1):
        n.loft([n.ring((s * x, y, .36), .3, 9, 0, (1, 0, 0)) for x in (a - .2, b + .2)], bunt(HOLZ, a=.75, b=1.0), True, True)
        for x in (a + .3, b - .3): brett(n, (s * x, y, .1), (1, 0, 0), (0, 1, 0), (.3, .7, .2), hell(HOLZ, .7))
for s in (-1, 1):                                      # Pilzlaternen am Gang
    stange(n, (s * 1.5, 9.9, 0), (s * 1.5, 9.9, 1.3), .14, STIEL, 7, .1)
    n.loft([n.ring((s * 1.5, 9.9, z), r, 9) for z, r in ((1.2, .1), (1.15, .5), (1.4, .42), (1.62, .05))], glut(LICHT if s > 0 else ROSA, .9), True)
fertig(n, "Baenke")


def tier(n, x, y, art):
    """geschnitztes Tier auf der Bank, schaut zur Bühne (-Y)"""
    c = dict(baer=lin('9a6b45'), hase=lin('cbb79a'), fuchs=lin('d07a3a'), eule=lin('a58b6b'), frosch=lin('6f9a4a'))[art]; z = .62; g = 1.25 if art == 'baer' else 1.0
    n.loft([n.ring((x, y, z + h * g), r * g, 9) for h, r in ((0, .42), (.3, .48), (.75, .34), (.85, .2))], bunt(c), True)
    k = Vector((x, y - .05, z + 1.12 * g)); n.kugel(k, .38 * g, 9, 6, hell(c, 1.08))
    for s in (-1, 1):
        n.kugel(k + Vector((s * .15, -.33, .06)) * g, .075, 6, 4, SCH)
        o = k + Vector((s * .22, .02, .3)) * g
        if art == 'hase': n.klump(o + Vector((0, 0, .3)), .15, bunt(c), 2.6)
        elif art == 'baer': n.kugel(o + Vector((s * .08, 0, 0)), .16, 6, 4, hell(c, .8))
        elif art == 'frosch': n.kugel(o, .16, 6, 4, hell(c, 1.2))
        else: stange(n, o - Vector((0, 0, .08)), o + Vector((s * .06, 0, .28)), .14, hell(c, .8), 5, .01)
        stange(n, Vector((x + s * .4 * g, y - .1, z + .55 * g)), Vector((x + s * .16, y - .5 * g, z + .62 * g)), .1, hell(c, .92), 6)
    n.kugel(k + Vector((0, -.36, -.08)) * g, .13, 6, 4, GOLD if art == 'eule' else hell(c, 1.3))


n = neu(7)
for x, y, a in ((-4.4, 6.2, 'baer'), (3.1, 6.2, 'hase'), (5.6, 8.6, 'frosch'), (-3.0, 8.6, 'eule')): tier(n, x, y, a)
fertig(n, "PublikumA")
n = neu(8)
for x, y, a in ((-2.8, 6.2, 'fuchs'), (4.7, 6.2, 'eule'), (3.2, 8.6, 'baer'), (-5.4, 8.6, 'hase')): tier(n, x, y, a)
fertig(n, "PublikumB")

# ---- Gong (startet das Stück) und Kiste mit den Figuren
n = neu(9)
for s in (-1, 1): stange(n, (s * .8, 0, 0), (s * .7, 0, 2.3), .1, HOLZ, 7)
stange(n, (-1.0, 0, 2.3), (1.0, 0, 2.3), .12, hell(HOLZ, 1.15), 7)
for x in (-.3, .3): stange(n, (x, 0, 2.3), (x, 0, 1.85), .03, DUNKEL, 4)
fertig(n, "Gestell")
n = neu(10)                   # Gongscheibe: Ursprung an der Aufhängung
n.loft([n.ring((0, y, -.95), r, 16, 0, (0, 1, 0)) for y, r in ((-.06, .58), (-.08, .66), (.08, .66), (.06, .56))], bunt(GOLD), True, True)
for s in (-1, 1): n.loft([n.ring((0, s * .1, -.95), r, 12, 0, (0, s, 0)) for r in (.26, .05)], glut(MOND, .8), True)
fertig(n, "Gong")
n = neu(11)
brett(n, (0, 0, .35), (1, 0, 0), (0, 1, 0), (1.5, .85, .7), HOLZ); brett(n, (0, -.42, 1.0), (1, 0, 0), (0, .25, 1), (1.5, .75, .1), hell(HELL, .9))
for x in (-.6, .6): brett(n, (x, 0, .36), (1, 0, 0), (0, 1, 0), (.12, .9, .74), GOLD)
for i, (x, c) in enumerate(((-.45, lin('9a6b45')), (0, STIEL), (.45, lin('d07a3a')))):
    n.kugel((x, .08, .82), .24, 8, 5, c)
    for s in (-1, 1): n.kugel((x + s * .09, .28, .87), .045, 5, 3, SCH); n.kugel((x + s * .17, .05, 1.02), .08, 5, 3, hell(c, .8))
fertig(n, "Kiste")


# ---- Schattenfiguren: flach in x/z, Blickseite +Y, schauen nach +X. Fuß bei 0
def fl(n, ps, col, y=0.0):
    """gefüllte Fläche als Fächer um die Mitte"""
    y += len(n.f) * .00006; ps = [Vector((p[0], y, p[1])) for p in ps]; m = sum(ps, Vector()) / len(ps)
    for a, b in zip(ps, ps[1:] + ps[:1]):
        if (a - m).cross(b - m).y < 0: a, b = b, a
        n.tri(m, a, b, col)
def ei(n, x, z, rx, rz, col=SCH, y=0.0, k=12, w=0):
    c, s = math.cos(math.radians(w)), math.sin(math.radians(w))
    fl(n, [(x + math.cos(i / k * TAU) * rx * c - math.sin(i / k * TAU) * rz * s, z + math.cos(i / k * TAU) * rx * s + math.sin(i / k * TAU) * rz * c) for i in range(k)], col, y)
AUGE = glut(WAND, .9)
n = neu(20)                   # Holzfäller: Bart, Mütze, Träger
fl(n, [(-.3, .0), (-.02, .0), (-.02, .75), (-.3, .75)], SCH); fl(n, [(.08, 0), (.42, 0), (.42, .12), (.32, .16), (.32, .75), (.04, .75)], SCH)
ei(n, 0, 1.05, .42, .5); ei(n, .05, 1.72, .3, .32); fl(n, [(.0, 1.35), (.52, 1.5), (.36, 1.75), (.0, 1.75)], SCH); fl(n, [(-.32, 1.82), (.34, 1.82), (.2, 2.15), (-.25, 2.12)], SCH); ei(n, -.2, 2.2, .12, .12)
fl(n, [(.3, 1.8), (.55, 1.8), (.55, 1.87), (.3, 1.87)], SCH); ei(n, .17, 1.76, .05, .05, AUGE, .01, 6)
fl(n, [(-.12, .7), (-.04, .7), (.0, 1.5), (-.08, 1.5)], glut(ROT, .7), .01)
fertig(n, "Mann")
n = neu(21)                   # Bär
fl(n, [(-.5, 0), (-.05, 0), (-.05, .7), (-.5, .7)], SCH); fl(n, [(.08, 0), (.55, 0), (.45, .7), (.08, .7)], SCH)
ei(n, 0, 1.05, .62, .68); ei(n, .15, 1.95, .42, .38); ei(n, .52, 1.86, .24, .17); ei(n, -.1, 2.28, .15, .15); ei(n, .3, 2.32, .13, .13); ei(n, -.62, .8, .13, .13)
ei(n, .3, 2.02, .055, .055, AUGE, .01, 6); fl(n, [(-.1, 1.62), (.42, 1.55), (.4, 1.66), (-.1, 1.73)], glut(ORANGE, .7), .01)
fertig(n, "Baer")
n = neu(22)                   # Affe mit Ringelschwanz
fl(n, [(-.22, 0), (.0, 0), (.02, .6), (-.2, .6)], SCH); fl(n, [(.08, 0), (.34, 0), (.26, .6), (.05, .6)], SCH)
ei(n, 0, .9, .32, .45); ei(n, .08, 1.55, .33, .3); ei(n, .3, 1.46, .2, .16); ei(n, -.22, 1.6, .14, .16)
sp = [(-.25 - .3 * math.sin(t * 2.2) - .28 * t, .55 + .75 * t + .18 * math.sin(t * 6)) for t in [i / 9 for i in range(10)]]
for a, b in zip(sp, sp[1:]): fl(n, [(a[0], a[1] - .06), (b[0], b[1] - .06), (b[0], b[1] + .06), (a[0], a[1] + .06)], SCH)
ei(n, .2, 1.62, .05, .05, AUGE, .01, 6); fl(n, [(-.18, .78), (.3, .78), (.3, .9), (-.18, .9)], glut(LICHT, .7), .01)
fertig(n, "Affe")
n = neu(23)                   # Eule mit Hut
for x in (-.1, .18): fl(n, [(x - .05, 0), (x + .05, 0), (x + .05, .3), (x - .05, .3)], SCH); fl(n, [(x - .08, 0), (x + .2, 0), (x + .02, .1)], SCH)
ei(n, 0, .95, .5, .72); ei(n, .06, 1.62, .42, .36); fl(n, [(.4, 1.62), (.68, 1.5), (.42, 1.44)], SCH); fl(n, [(-.35, 1.75), (-.42, 2.1), (-.1, 1.92)], SCH)
fl(n, [(-.5, 1.9), (.52, 1.9), (.52, 1.97), (-.5, 1.97)], SCH); fl(n, [(-.25, 1.95), (.3, 1.95), (.25, 2.45), (-.2, 2.45)], SCH); fl(n, [(-.24, 2.0), (.29, 2.0), (.28, 2.1), (-.23, 2.1)], glut(ROSA, .7), .01)
ei(n, .2, 1.67, .12, .12, AUGE, .01, 8); ei(n, .22, 1.67, .05, .05, SCH, .02, 6)
fertig(n, "Eule")
n = neu(24)                   # Arm mit Axt, Ursprung Schulter, zeigt nach +X
fl(n, [(-.08, -.1), (.62, -.08), (.62, .08), (-.08, .1)], SCH, .015); ei(n, .64, 0, .11, .11, SCH, .015, 8)
fl(n, [(.58, -.35), (.68, -.35), (.7, .85), (.6, .85)], SCH, .015); fl(n, [(.55, .55), (1.0, .42), (1.08, .72), (1.0, .98), (.55, .86)], SCH, .015); fl(n, [(1.0, .45), (1.08, .72), (1.0, .95), (.93, .7)], AUGE, .02)
fertig(n, "Arm")

# ---- Kulissen: Baum, Stern, Mond, Bett aus Wolken
n = neu(30)
fl(n, [(-.75, 0), (.75, 0), (.42, .8), (.38, 3.4), (-.38, 3.4), (-.42, .8)], SCH); fl(n, [(-.3, 2.5), (-1.6, 3.6), (-1.5, 3.8), (-.25, 3.0)], SCH); fl(n, [(.3, 2.3), (1.5, 3.5), (1.35, 3.7), (.2, 2.9)], SCH)
for x, z, r in ((0, 4.6, 1.5), (-1.5, 4.1, 1.0), (1.45, 4.0, 1.0), (-.9, 5.5, 1.0), (.95, 5.4, 1.0)): ei(n, x, z, r, r * .82, SCH)
for x, z, r in ((0, 4.7, 1.2), (-1.5, 4.2, .72), (1.45, 4.1, .72), (-.9, 5.55, .72), (.95, 5.45, .72)): ei(n, x, z, r, r * .8, glut(LAUB, .8), .01, 9)
ei(n, -.12, 1.9, .07, .1, AUGE, .01, 6); ei(n, .16, 1.9, .07, .1, AUGE, .01, 6); fl(n, [(-.2, 1.5), (.24, 1.5), (.12, 1.38), (-.08, 1.38)], AUGE, .01)
fertig(n, "Baum")
n = neu(31)
for g, c, y in ((.62, SCH, 0), (.46, glut(ORANGE, .95), .012)): fl(n, [(math.sin(i / 10 * TAU) * g * (1 if i % 2 == 0 else .48), math.cos(i / 10 * TAU) * g * (1 if i % 2 == 0 else .48)) for i in range(10)], c, y)
fertig(n, "Stern")
n = neu(32)                   # müder Mond mit Schlafmütze (rollt also nicht, er rutscht)
ei(n, 0, 1.25, 1.25, 1.25, SCH, 0, 20); ei(n, 0, 1.25, 1.12, 1.12, glut(ORANGE, .85), .01, 20)
for x in (-.35, .45): fl(n, [(x - .22, 1.45), (x + .22, 1.45), (x + .1, 1.33), (x - .1, 1.33)], SCH, .02)
ei(n, .08, .85, .14, .18, SCH, .02, 8); fl(n, [(-1.0, 1.85), (.9, 2.05), (.2, 2.9), (-1.2, 2.8), (-1.75, 2.2)], SCH, .02); fl(n, [(-.9, 1.95), (.75, 2.12), (.15, 2.75), (-1.1, 2.65), (-1.5, 2.25)], glut(lin('7a6be0'), .8), .025); ei(n, -1.75, 2.05, .2, .2, SCH, .02, 8)
fertig(n, "Mond")
n = neu(33)
for x, r in ((-1.2, .5), (-.5, .7), (.3, .75), (1.1, .55)): ei(n, x, .3, r, r * .7, SCH)
for x, r in ((-1.2, .4), (-.5, .58), (.3, .62), (1.1, .45)): ei(n, x, .3, r, r * .66, glut(lin('b9c8ff'), .8), .01)
fertig(n, "Wolke")

halb = lambda s: T((s * LW, LY + .3, LU)) @ Matrix.Diagonal((-s * 1.5, 1, LO - LU, 1))
F = lambda x, z=0, g=1.0: T((x, LY + .1, LU + .1 + z)) @ Matrix.Scale(g, 4)
MIT = [("Stiel", EINS), ("Buehne", EINS), ("Baenke", EINS), ("PublikumA", EINS), ("PublikumB", EINS), ("Vorhang", halb(1)), ("Vorhang", halb(-1)),
       ("Gestell", T((-6.3, 1.4, .89))), ("Gong", T((-6.3, 1.4, .89 + 2.3))), ("Kiste", T((6.3, 1.3, .89))),
       ("Baum", F(3)), ("Mann", F(.4, 0, 1.9)), ("Arm", F(.4, 2.5, 1.9)), ("Baer", F(-2.2, 0, 1.5)), ("Eule", F(-4.3, 0, 1.4)), ("Stern", F(-1, 6)), ("Mond", F(-3.2, 4.6, .8))]
ende("mondtheater", 19, MIT + [("Hut", T((0, -6, 29))), ("Sichel", T((0, -6, 36)))] if len(sys.argv) > 1 else MIT[1:], (.2, 1.6, .5), [(.15, 1.6, .35), (.5, 1.6, .15), (.1, 1.2, .9)])
