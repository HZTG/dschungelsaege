# Update 171: Sternstein, Finsternis-Blumen, drei Höfe hinter zugewachsenen Türen, Vertauschter Tag -> models/himmel.glb und icons/vb_*.png, icons/hi_*.png
# Gleicher Netz-Baukasten wie art/ecken.py. Blender: vorne +Y (Godot -Z). Winkel: 0 = vorne, dann nach +X.
# Maße, die auch in verb_tuer.gd stehen: HOF_R, TUER_B, bahn(), SCHEIBE_R
import os
_kopf = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ecken.py")).read().split("# ================================================================ 1 Schatz")[0]
exec(_kopf)
U = lambda *a: random.uniform(*a)
WEISS = lin('f2ede0'); SCHWARZ = lin('1f1a1c'); BLATT_D = lin('2f6b34'); BLATT_H = lin('58963f'); GRAS = lin('6a9b45'); GRAS2 = lin('5a8a3c'); ZIEGEL = lin('b0684a'); ZIEGEL2 = lin('8f4f3a')
GBLAU = glut(lin('9fd8ff')); GWARM = glut(lin('ffd27a')); GTUERK = glut(lin('5ff0d0')); GLILA = glut(lin('b79bff')); GROSA = glut(lin('ff8fc8')); GELB = glut(lin('fff0a0')); GRUENG = glut(lin('9ff08a'))
def scheibe(n, m, r, k, col, r2=0): n.loft([n.ring(m, r, k), n.ring((m[0], m[1], m[2] + .001), max(r2, .01), k)], col, False)
def zacken(n, m, r, col, dick=.12, k=5, x=X, z=HOCH):
    m = Vector(m); y = Vector(z).cross(Vector(x)); r_ = [m + (Vector(x) * math.sin(i / (2 * k) * TAU) + Vector(z) * math.cos(i / (2 * k) * TAU)) * (r if i % 2 == 0 else r * .46) for i in range(2 * k)]
    for i in range(2 * k):
        a, b_ = r_[i], r_[(i + 1) % (2 * k)]
        n.tri(m + y * dick, a, b_, hell(col, 1.05 if i % 2 else .92) if len(col) == 3 else col); n.tri(m - y * dick, b_, a, hell(col, .9) if len(col) == 3 else col)


# ================================================================ Sternstein
n = neu(1)                               # Krater, 2.1 m: Wall aus Erde, in der Mitte dunkel, glühende Risse
n.loft([n.ring((0, 0, -.12), lambda i: 2.15 + .16 * math.sin(i * 2.3), 16), n.ring((0, 0, .36), lambda i: 1.62 + .1 * math.sin(i * 1.9), 16), n.ring((0, 0, .3), lambda i: 1.35 + .06 * math.sin(i * 2.7), 16), n.ring((0, 0, .06), .7, 16), n.ring((0, 0, .05), .01, 16)], lambda p: hell(ERDE2 if p.length > 1.5 else (ERDE if p.length > .8 else DUNKEL), U(.88, 1.12)))
for i in range(13): n.klump(P(i * 28 + U(-6, 6), U(1.5, 1.95), .22), U(.12, .26), bunt(STEIN2 if i % 3 else ERDE), .8, .1)
for w in (10, 85, 160, 230, 300): n.rohr([P(w, .35, .09), P(w + 9, .75, .11), P(w - 3, 1.15, .24)], [.035, .03, .012], 4, GWARM)
fertig(n, "HKrater")
n = neu(2)                               # Sternstein, 0.6 m: dunkler Stein, aus dem fünf Zacken leuchten
n.klump((0, 0, .3), .27, lambda nn, p, k=1: hell(lin('4a4766'), U(.85, 1.2)), .95, .1)
for w, z in ((0, .3), (72, .42), (144, .2), (216, .42), (288, .22)): n.rohr([P(w, .16, .3 + (z - .3) * .5), P(w, .43, z)], [.13, .01], 5, lambda p: GWARM if p.length > .42 else GELB)
n.rohr([(0, 0, .42), (.03, 0, .72)], [.13, .01], 5, GWARM); fertig(n, "Sternstein")
n = neu(3); zacken(n, (0, 0, 0), .13, GWARM, .05); fertig(n, "SternNiete")
n = neu(4); zacken(n, (0, 0, 0), .5, GELB, .16); fertig(n, "SternFlug")

# ================================================================ Finsternis-Blumen: 0 Mondkelch 1 Schattenglocke 2 Sternrad 3 Laternenmohn 4 Nachtsonne (0.7 bis 1.1 m hoch)
def stiel(n, h, k=0):
    n.rohr([(0, 0, 0), (.05, .02, h * .5), (0, 0, h)], [.035, .028, .024], 5, bunt(lin('4b6f7a')))
    for w in (30, 150, 270): n.blatt((0, 0, .04), P(w + k * 20, 1, .55), .42, .12, hell(lin('3f7a68'), U(.85, 1.15)), .15, 1.3, 2)
def bl(n, m, r, menge, l, br, h, col, dreh=0):
    for i in range(menge): n.blatt(m, P(i * 360 / menge + dreh, 1, h), l, br, col if len(col) > 3 else hell(col, U(.9, 1.12)), .2, 1.2, 2)
def auf0(n): stiel(n, .8); bl(n, (0, 0, .8), 0, 6, .36, .13, .9, lin('dfe8ff')); bl(n, (0, 0, .8), 0, 6, .28, .1, 1.6, GBLAU, 30); n.kugel((0, 0, .92), .06, 7, 4, GELB)
def auf1(n):
    stiel(n, .95, 1)
    for w, h in ((0, .95), (130, .78), (240, .6)):
        a = P(w, .2, h); n.rohr([(0, 0, h - .1), P(w, .12, h + .06), a], [.02, .018, .012], 4, lin('4b6f7a')); n.loft([n.ring(a, .03, 8), n.ring(a - HOCH * .1, .09, 8), n.ring(a - HOCH * .2, .12, 8), n.ring(a - HOCH * .24, .15, 8)], lin('6a4fb0'), False); n.kugel(a - HOCH * .2, .055, 6, 4, GLILA)
def auf2(n):
    stiel(n, .75, 2); zacken(n, (0, .02, .85), .3, lin('ff9f6a'), .03, 8); zacken(n, (0, .06, .85), .19, GROSA, .03, 8); n.kugel((0, .08, .85), .06, 7, 4, GELB)
def auf3(n):
    stiel(n, .7, 3); n.loft([n.ring((0, 0, .7), .05, 9), n.ring((0, 0, .78), .17, 9), n.ring((0, 0, .92), .2, 9), n.ring((0, 0, 1.02), .13, 9)], lambda p: GTUERK if int(p.z * 14) % 2 else lin('1f8f83'), False); n.kugel((0, 0, .85), .1, 7, 4, GELB); bl(n, (0, 0, 1.0), 0, 5, .2, .07, .8, lin('2fb8a0'))
def auf4(n):
    stiel(n, 1.0, 4); bl(n, (0, 0, 1.0), 0, 12, .42, .1, .35, lin('2c2350')); bl(n, (0, 0, 1.02), 0, 12, .3, .08, .55, GWARM, 15); n.kugel((0, 0, 1.05), .13, 9, 5, SCHWARZ, 0, 1, .7); n.loft([n.ring((0, 0, 1.06), .15, 12), n.ring((0, 0, 1.09), .13, 12)], GELB, False)
for i, fn in enumerate((auf0, auf1, auf2, auf3, auf4)): n = neu(10 + i); fn(n); fertig(n, "FBlume%d" % i)
n = neu(20); stiel(n, .55); n.loft([n.ring((0, 0, .53), .05, 7), n.ring((0, 0, .62), .1, 7), n.ring((0, 0, .78), .015, 7)], lambda p: hell(lin('3f6f6a'), U(.85, 1.2))); fertig(n, "FKnospe")

# ================================================================ Höfe: runde Mauer 5.9 m, Tür vorne (1.7 m breit), 2.7 m hoch
HOF_R, TUER_B, H = 5.9, 1.7, 2.7
def hof(name, seed, art):
    n = neu(seed); k = 26; w0 = 10.2; s = (360 - 2 * w0) / k
    for i in range(k):
        w = w0 + (i + .5) * s; m = P(w, HOF_R); t = P(w + 90, 1); a = P(w, 1); br = TAU * HOF_R * s / 360 * 1.05
        if art == 0:                         # Bruchstein, oben Kappe
            for j in range(5): brett(n, m + HOCH * (.27 + j * .5) + t * (br * .25 if j % 2 else 0), t, a, HOCH, (br * .97, .5 - .03 * (j % 2), .48), hell(STEIN if (i + j) % 3 else STEIN2, U(.88, 1.1)))
            brett(n, m + HOCH * 2.62, t, a, HOCH, (br, .66, .18), hell(STEIN2, U(.9, 1.1)))
        elif art == 1:                       # bunte alte Bretter
            for j in range(3): h = H - .25 + U(-.2, .25); brett(n, m + t * ((j - 1) * br / 3) + HOCH * h / 2, t, a, HOCH, (br / 3 * .95, .14, h), hell((HOLZ, lin('5f8f96'), HELLH, HOLZ2, lin('b86a4a'))[(i * 3 + j) % 5], U(.85, 1.08)))
            for z in (.6, 1.9): brett(n, m + a * -.12 + HOCH * z, t, a, HOCH, (br, .1, .16), HOLZ2)
        else:                                # Ziegel mit rot-weißem Sims
            for j in range(9): brett(n, m + HOCH * (.14 + j * .27) + t * (br * .2 if j % 2 else -br * .05), t, a, HOCH, (br * .97, .4 - .02 * (j % 2), .25), hell(ZIEGEL if (i * 2 + j) % 3 else ZIEGEL2, U(.86, 1.1)))
            brett(n, m + HOCH * 2.58, t, a, HOCH, (br, .56, .22), ROT if i % 2 else CREME)
    for sg in (-1, 1):                       # Türpfosten und Sturz
        kiste(n, (sg * 1.0, HOF_R - .02, 1.3), (.34, .66, 2.6), hell((STEIN2, HOLZ2, ZIEGEL2)[art], 1.05)); n.klump((sg * 1.0, HOF_R, 2.95), .24, bunt((STEIN, HOLZ, CREME)[art]), 1, .05)
    brett(n, (0, HOF_R - .02, 2.74), X, Y, HOCH, (2.5, .6, .3), hell((STEIN, HOLZ, ZIEGEL)[art], 1.0))
    fertig(n, name)
    n = neu(seed + 50)                       # Efeu: außen und oben drüber, Büschel hängen nicht nach innen
    for i in range(46):
        w = 18 + i * 324 / 45; h = U(.25, 2.6)
        for j in range(3): n.klump(P(w + U(-3, 3), HOF_R + .32 + U(0, .1), h + (j - 1) * .33), U(.2, .32), lambda nn, p, q=U(.88, 1.12): hell(BLATT_H if nn.z > .1 else BLATT_D, q), .8, .14)
    for i in range(22): n.klump(P(20 + i * 15, HOF_R + U(-.05, .15), H + .05), U(.28, .42), lambda nn, p, q=U(.9, 1.12): hell(LAUB if nn.z > .1 else LAUB2, q), .6, .14)
    for i in range(16): farn(n, P(24 + i * 20.5, HOF_R + .75), .5)
    fertig(n, name + "Efeu")
for i, nm in enumerate(("HofA", "HofB", "HofC")): hof(nm, 30 + i, i)
n = neu(40)                              # Tür, Angel links (Ursprung unten an der Angel, Blatt nach +X)
for i in range(5): brett(n, (.17 + i * .333, 0, 1.28), X, Y, HOCH, (.32, .1, 2.5), hell(lin('5a7f4e'), U(.82, 1.08)))
for z in (.5, 2.0): brett(n, (.83, .07, z), X, Y, HOCH, (1.6, .05, .16), EISEN)
brett(n, (.83, -.07, 1.25), (1.5, 0, 1.6), Y, (-1.6, 0, 1.5), (2.0, .05, .16), HOLZ2)
n.kugel((1.42, .13, 1.2), .08, 7, 4, GOLD); n.kugel((1.42, -.13, 1.2), .08, 7, 4, GOLD); fertig(n, "HofTuer")
for r in range(3):                       # Ranken in drei Lagen vor der Tür, Ursprung in der Türmitte unten
    n = neu(41 + r)
    for i in range(4):
        x = -.75 + i * .5 + U(-.1, .1) + r * .12; pts = [(x + .22 * math.sin(j * 1.4 + i + r), .16 + .1 * r + .05 * math.sin(j * 2 + i), j * .45) for j in range(7)]; n.rohr(pts, [.075, .07, .06, .06, .05, .045, .03], 5, bunt(lin('4f5f32')))
        for j in range(1, 7): n.klump(Vector(pts[j]) + Vector((U(-.15, .15), .08, U(-.1, .1))), U(.15, .25), lambda nn, p, q=U(.9, 1.12): hell(BLATT_H if nn.z > .1 else BLATT_D, q), .8, .14)
    if r == 2:
        for i in range(5): n.klump((U(-.8, .8), .55, .4 + i * .45), .09, bunt((ROSA, CREME, LILA)[i % 3]), .7, .1)
    fertig(n, "HofRanke%d" % r)
n = neu(45); brett(n, (0, 0, 0), X, Y, HOCH, (1.15, .07, .5), HELLH); brett(n, (0, 0, .27), X, Y, HOCH, (1.25, .1, .06), HOLZ2); fertig(n, "HofSchild")
def boden(n, c, c2):
    for r in range(3):
        for i in range(16): n.viereck(P(i * 22.5, r * 1.9, .03), P(i * 22.5, r * 1.9 + 1.9, .03), P(i * 22.5 + 22.5, r * 1.9 + 1.9, .03), P(i * 22.5 + 22.5, r * 1.9 + .001, .03), hell(c if (i + r) % 2 else c2, U(.94, 1.06)))

# ---------------- Hof A: Garten der Nacht. Beete bei 60 Grad Schritten, Radius 3.9, Teich in der Mitte
n = neu(50); boden(n, GRAS, GRAS2)
for i in range(14): brett(n, P(U(-7, 7), 5.6 - i * .32, .045), P(U(0, 30) + 90, 1), P(U(0, 30), 1), HOCH, (U(.5, .8), .3, .05), hell(STEIN, U(.85, 1.1))) if i < 12 else None
n.loft([n.ring((0, 0, .02), 1.45, 14), n.ring((0, 0, .3), 1.4, 14), n.ring((0, 0, .3), 1.12, 14), n.ring((0, 0, .1), 1.08, 14)], lambda p: hell(STEIN if int(math.atan2(p.x, p.y) * 5) % 2 else STEIN2, U(.95, 1.06)), False)
for w in (60, 120, 180, 240, 300):
    m = P(w, 4.0); n.loft([n.ring(m, .82, 11), n.ring(m + HOCH * .26, .78, 11), n.ring(m + HOCH * .26, .6, 11)], lambda p: hell(STEIN2, U(.85, 1.12)), False); scheibe(n, m + HOCH * .22, .64, 11, ERDE)
for w in (90, 270): brett(n, P(w, 4.35, .45), P(w + 90, 1), P(w, 1), HOCH, (1.5, .45, .1), HOLZ); [brett(n, P(w, 4.35, .2) + P(w + 90, .55) * s, P(w + 90, 1), P(w, 1), HOCH, (.12, .4, .4), HOLZ2) for s in (-1, 1)]
for w in (30, 150, 210, 330): farn(n, P(w, 4.9), .7); farn(n, P(w + 6, 4.3), .5)
for w in (150, 210): fels(n, P(w, 5.0, .15), .4)
fertig(n, "GartenKram")
n = neu(51); scheibe(n, (0, 0, .22), 1.12, 14, lin('2f5f7f')); [n.loft([n.ring(P(w, .7, .235), .2, 7), n.ring(P(w, .7, .245), .02, 7)], BLATT_H, False) for w in (40, 170, 290)]; fertig(n, "GartenTeich")
n = neu(52); stange(n, (0, 0, 0), (0, 0, .5), .035, HOLZ2); brett(n, (0, .04, .58), X, Y, HOCH, (.42, .05, .3), HELLH); n.rohr([(-.07, .08, .63), (0, .08, .69), (.07, .08, .63), (0, .08, .56), (0, .08, .53)], [.018] * 5, 4, DUNKEL); n.kugel((0, .08, .48), .022, 5, 3, DUNKEL); fertig(n, "GartenZettel")
n = neu(53); stange(n, (0, 0, 0), (0, 0, 1.9), .06, HOLZ2); n.rohr([(0, 0, 1.85), (0, .2, 2.05), (0, .42, 1.95)], [.05, .04, .03], 5, HOLZ2); n.loft([n.ring((0, .42, 1.9), .14, 6), n.ring((0, .42, 1.96), .04, 6)], EISEN); n.loft([n.ring((0, .42, 1.42), .12, 6), n.ring((0, .42, 1.47), .14, 6)], EISEN); zacken(n, (0, .42, 1.68), .17, GWARM, .08); fertig(n, "GartenLaterne")

# ---------------- Hof B: Murmelbahn. bahn(u) steht genauso in verb_tuer.gd
def bahn_punkte():
    a = [P(25 + i * 10, 4.7, 2.5 - 1.6 * i / 31) for i in range(32)]
    return a + [P(338, 4.15, .87), P(334, 3.4, .84), P(328, 2.4, .81), P(318, 1.35, .78)]
n = neu(60); boden(n, lin('c0a36c'), lin('b29560'))
pk = bahn_punkte()
for i in range(len(pk) - 1):                 # Rinne: Boden und zwei Seiten
    a, b_ = pk[i], pk[i + 1]; t = (b_ - a).normalized(); q = t.cross(HOCH).normalized(); f = hell(HOLZ if i % 2 else HELLH, U(.92, 1.06)); m = (a + b_) / 2 - HOCH * .16; l = (b_ - a).length * 1.06
    brett(n, m, t, q, HOCH, (l, .3, .05), f); [brett(n, m + q * s * .17 + HOCH * .08, t, q, HOCH, (l, .05, .2), hell(HOLZ2, U(.95, 1.1))) for s in (-1, 1)]
for i in range(1, 32, 3): stange(n, (pk[i].x, pk[i].y, 0), pk[i] - HOCH * .18, .06, HOLZ2); 
for i in range(2): stange(n, (pk[33 + i].x, pk[33 + i].y, 0), pk[33 + i] - HOCH * .18, .05, HOLZ2)
for i in range(8): c = (ROT, lin('e8893a'), GOLD, BLATT_H, TUERK, BLAU, LILA, ROSA)[i]; w = 105 + i * 10; brett(n, P(w, 4.28, 2.5 - 1.6 * (i + 8) / 31 + .02), P(w + 90, 1), P(w, 1), HOCH, (.46, .42 - i * .025, .05), c); stange(n, P(w, 4.28), P(w, 4.28, 2.5 - 1.6 * (i + 8) / 31), .025, EISEN, 4)
for s in (-1, 1): stange(n, P(17.5, 4.7) + P(107.5, .2) * s, P(17.5, 4.7, 3.0) + P(107.5, .2) * s, .055, HOLZ2)
brett(n, P(17.5, 4.7, 3.02), P(107.5, 1), P(17.5, 1), HOCH, (.7, .5, .08), ROT); kiste(n, P(17.5, 4.7, .3), (.7, .6, .6), HOLZ)
n.loft([n.ring((0, 0, .05), .5, 16), n.ring((0, 0, .5), .3, 16), n.ring((0, 0, .78), 1.28, 16), n.ring((0, 0, .84), 1.32, 16), n.ring((0, 0, .78), 1.2, 16), n.ring((0, 0, .5), .2, 16)], lambda p: hell(ROT if int(math.atan2(p.x, p.y) * 5.09 + 20) % 2 else CREME, U(.95, 1.05)), False)
scheibe(n, (0, 0, .5), .2, 12, DUNKEL)
for i, c in enumerate((GOLD, BLATT_H, ROT, BLAU, LILA)):
    m = P(100 + i * 40, 1.75); n.loft([n.ring(m, .26, 9), n.ring(m + HOCH * .24, .32, 9), n.ring(m + HOCH * .22, .26, 9), n.ring(m + HOCH * .06, .2, 9)], c, False); scheibe(n, m + HOCH * .06, .21, 9, hell(c, .6)); brett(n, P(100 + i * 40, 1.0, .3), P(100 + i * 40, 1, -.18), P(190 + i * 40, 1), HOCH, (.95, .2, .04), HOLZ)
for w in (60, 300): brett(n, P(w, 2.9, .42), P(w + 90, 1), P(w, 1), HOCH, (1.3, .42, .1), HOLZ); [brett(n, P(w, 2.9, .19) + P(w + 90, .45) * s, P(w + 90, 1), P(w, 1), HOCH, (.1, .36, .38), HOLZ2) for s in (-1, 1)]
fertig(n, "MurmelBahn")
n = neu(61); n.kugel((0, 0, 0), .13, 11, 7, lambda p: GELB if int(math.atan2(p.x, p.y) * 1.6 + p.z * 22 + 30) % 3 == 0 else lin('4d8fd8')); fertig(n, "Murmel")
n = neu(62); n.loft([n.ring((0, 0, -.02), .16, 8), n.ring((0, 0, .1), .2, 8)], EISEN, False); scheibe(n, (0, 0, -.01), .16, 8, DUNKEL); fertig(n, "MurmelLift")
n = neu(63); [brett(n, P(i * 90, .36), P(i * 90, 1), P(i * 90 + 90, 1), HOCH, (.6, .24, .03), (ROT, CREME, BLAU, GOLD)[i]) for i in range(4)]; n.kugel((0, 0, 0), .07, 7, 4, GOLD); fertig(n, "MurmelRad")     # liegt flach, dreht um die Hochachse
n = neu(64); stange(n, (0, 0, -.1), (0, 0, .28), .02, SEIL, 4); n.loft([n.ring((0, 0, -.12), .19, 10), n.ring((0, 0, -.02), .14, 10), n.ring((0, 0, .1), .08, 10), n.ring((0, 0, .12), .01, 10)], GOLD, False); n.kugel((0, 0, -.14), .05, 6, 4, HOLZ2); fertig(n, "MurmelGlocke")

# ---------------- Hof C: Karussell, Scheibe 3.4 m
n = neu(70); boden(n, lin('b9a88a'), lin('ab9978'))
stange(n, P(150, 4.65), P(150, 4.65, 1.05), .1, HOLZ2); kiste(n, P(150, 4.65, 1.1), (.42, .42, .3), ROT)
for w in (40, 100, 215, 320):
    p = P(w, 4.9); stange(n, p, p + HOCH * 2.3, .05, HOLZ2); n.loft([n.ring(p + HOCH * 2.25, .13, 7), n.ring(p + HOCH * 2.5, .17, 7)], GWARM); n.loft([n.ring(p + HOCH * 2.5, .24, 7), n.ring(p + HOCH * 2.7, .02, 7)], ROT)
for a, b_ in ((40, 100), (215, 320)):
    for i in range(9): q = P(a, 4.9, 2.3).lerp(P(b_, 4.9, 2.3), (i + .5) / 9); q.z -= .5 * math.sin((i + .5) / 9 * math.pi); q = q.normalized() * max(q.length, 4.55) if Vector((q.x, q.y)).length < 4.4 else q; n.tri(q + Vector((-.12, 0, .1)), q + Vector((.12, 0, .1)), q - HOCH * .14, (ROT, GOLD, BLAU, CREME)[i % 4]); n.tri(q + Vector((.12, 0, .1)), q + Vector((-.12, 0, .1)), q - HOCH * .14, (ROT, GOLD, BLAU, CREME)[i % 4])
fertig(n, "KaruKram")
n = neu(71); k = 24                      # Scheibe mit Säule und Zeltdach, dreht sich
for i in range(k):
    w = i * 360 / k; e = w + 360 / k; c = (HELLH, HOLZ)[i % 2]
    n.viereck(P(w, .5, .34), P(w, 3.4, .34), P(e, 3.4, .34), P(e, .5, .34), hell(c, U(.94, 1.05))); n.viereck(P(e, 3.4, .06), P(e, 3.4, .34), P(w, 3.4, .34), P(w, 3.4, .06), (ROT, CREME)[i % 2])
    n.tri(P(w, 3.55, 2.95), P(e, 3.55, 2.95), (0, 0, 4.1), (ROT, CREME)[(i // 2) % 2]); n.tri(P(e, 3.55, 2.95), P(w, 3.55, 2.95), (0, 0, 4.02), hell((ROT, CREME)[(i // 2) % 2], .75))
    n.viereck(P(w, 3.56, 2.65), P(e, 3.56, 2.65), P(e, 3.56, 2.97), P(w, 3.56, 2.97), (GOLD, BLAU)[i % 2]); n.viereck(P(e, 3.54, 2.65), P(w, 3.54, 2.65), P(w, 3.54, 2.97), P(e, 3.54, 2.97), hell((GOLD, BLAU)[i % 2], .8))
    if i % 2: n.kugel(P(w, 3.6, 2.66), .05, 5, 3, GWARM)
n.loft([n.ring((0, 0, .34), .55, 12), n.ring((0, 0, 1.2), .42, 12), n.ring((0, 0, 2.4), .42, 12), n.ring((0, 0, 3.4), .3, 12)], lambda p: hell((CREME, TUERK)[int(math.atan2(p.x, p.y) * 1.91 + 12) % 2], U(.95, 1.05)))
n.kugel((0, 0, 4.12), .16, 8, 5, GWARM)
for i in range(6): stange(n, P(i * 60 + 30, 2.4, .34), P(i * 60 + 30, 2.4, 3.3), .035, GOLD, 6)
fertig(n, "KaruScheibe")
def augen(n, m, s, g=.05): [(n.kugel(Vector(m) + X * q * s, g, 6, 4, WEISS), n.kugel(Vector(m) + X * q * s * 1.12 + Y * g * .7, g * .55, 5, 3, SCHWARZ)) for q in (-1, 1)]
def ente(n): n.klump((0, 0, .1), .36, bunt(GOLD), .8, .04); n.klump((0, .34, .5), .2, bunt(GOLD), 1, .04); brett(n, (0, .56, .48), X, Y, HOCH, (.2, .22, .06), lin('e8893a')); augen(n, (0, .46, .6), .09); brett(n, (0, -.4, .3), X, (0, 1, -.7), HOCH, (.24, .3, .06), GOLD); brett(n, (0, -.05, .4), X, Y, HOCH, (.36, .34, .06), ROT)
def sau(n): n.klump((0, 0, .1), .38, bunt(lin('f0a0a8')), .85, .04); n.klump((0, .42, .3), .24, bunt(lin('f0a0a8')), 1, .04); n.loft([n.ring((0, .62, .27), .1, 8, 0, Y), n.ring((0, .7, .27), .1, 8, 0, Y)], lin('d97a88')); augen(n, (0, .58, .4), .1); [n.blatt((q * .14, .4, .48), (q * .4, .1, 1), .2, .09, lin('d97a88'), .2, 1, 2) for q in (-1, 1)]; [stange(n, (q * .2, y, -.05), (q * .22, y, -.32), .07, lin('d97a88')) for q in (-1, 1) for y in (-.2, .22)]; brett(n, (0, -.05, .43), X, Y, HOCH, (.4, .34, .06), BLAU)
def frosch(n): n.klump((0, 0, .08), .38, lambda nn, p, k=1: hell(CREME if nn.z < -.3 else lin('6fbf4f'), U(.94, 1.08)), .75, .04); n.klump((0, .3, .32), .27, bunt(lin('6fbf4f')), .75, .03); augen(n, (0, .38, .55), .15, .085); n.rohr([(-.18, .54, .3), (0, .58, .25), (.18, .54, .3)], [.015] * 3, 4, DUNKEL); [n.rohr([(q * .3, -.1, .05), (q * .5, .05, .0), (q * .45, .3, -.2)], [.11, .08, .06], 6, lin('4f9a3a')) for q in (-1, 1)]; brett(n, (0, -.08, .36), X, Y, HOCH, (.38, .3, .06), GOLD)
def schnecke(n): n.rohr([(0, -.5, -.1), (0, 0, -.02), (0, .4, .02), (0, .52, .35)], [.05, .17, .15, .11], 8, lin('d8c08a')); n.klump((0, -.08, .3), .33, bunt(LILA), 1, .03); [n.kugel((q * .1, .58, .58), .045, 6, 3, SCHWARZ) or stange(n, (q * .05, .52, .4), (q * .1, .57, .57), .018, lin('d8c08a'), 4) for q in (-1, 1)]; brett(n, (0, -.05, .62), X, Y, HOCH, (.34, .3, .06), CREME)
def hahn(n): n.klump((0, 0, .15), .32, bunt(WEISS), .95, .04); n.klump((0, .3, .55), .17, bunt(WEISS), 1.1, .04); augen(n, (0, .4, .6), .08, .04); n.loft([n.ring((0, .44, .54), .05, 5, 0, Y), n.ring((0, .58, .52), .005, 5, 0, Y)], GOLD); [n.klump((0, .3 - i * .08, .78 - i * .02), .07, ROT) for i in range(3)]; [n.blatt((0, -.25, .25), (q * .3, -.6, 1), .55, .1, (ROT, BLATT_D, BLAU)[i], .5, 1, 3) for i, q in enumerate((-1, 0, 1))]; brett(n, (0, -.02, .46), X, Y, HOCH, (.36, .3, .06), LILA)
def fisch(n): n.loft([n.ring((0, .62, .2), .02, 9, 0, Y), n.ring((0, .4, .2), .22, 9, 0, Y), n.ring((0, 0, .2), .3, 9, 0, Y), n.ring((0, -.35, .2), .1, 9, 0, Y), n.ring((0, -.45, .2), .05, 9, 0, Y)], lambda p: hell(lin('e8893a') if int(p.y * 6 + 9) % 3 else CREME, U(.94, 1.06))); augen(n, (0, .42, .32), .17, .06); [n.tri((0, -.4, .2), (0, -.8, .2 + s * .3), (0, -.62, .2), lin('e8893a')) or n.tri((0, -.4, .2), (0, -.62, .2), (0, -.8, .2 + s * .3), lin('e8893a')) for s in (-1, 1)]; brett(n, (0, -.02, .5), X, Y, HOCH, (.36, .34, .06), TUERK)
for i, fn in enumerate((ente, sau, frosch, schnecke, hahn, fisch)): n = neu(72 + i); fn(n); fertig(n, "KaruTier%d" % i)
n = neu(80); stange(n, (0, 0, 0), (0, .16, 0), .05, EISEN); brett(n, (.2, .16, 0), X, Y, HOCH, (.45, .06, .08), EISEN); stange(n, (.4, .16, 0), (.4, .4, 0), .05, HELLH); fertig(n, "KaruKurbel")

# ================================================================ Vertauschter Tag
n = neu(90)                              # Affen-Holzladen: Theke, Regal mit Scheiten, Dach aus Bananenblättern
kiste(n, (0, .7, .5), (2.6, .55, 1.0), HOLZ); [kiste(n, (-1.05 + i * .42, .99, .5), (.36, .04, .8), hell(HELLH, U(.85, 1.05))) for i in range(6)]; kiste(n, (0, .7, 1.03), (2.8, .72, .08), HELLH)
for sx in (-1, 1): stange(n, (sx * 1.35, .75, 0), (sx * 1.35, .75, 2.5), .07, HOLZ2); stange(n, (sx * 1.35, -.95, 0), (sx * 1.35, -.95, 2.8), .07, HOLZ2)
for i in range(9): x = -1.55 + i * .39; brett(n, (x, -.1, 2.76 - .03 * (i % 2)), X, (0, 1, -.14), (0, .14, 1), (.42, 2.5, .05), hell(LAUB if i % 2 else LAUB2, U(.92, 1.12))); n.tri((x - .2, 1.12, 2.6), (x + .2, 1.12, 2.6), (x, 1.5, 2.3), LAUB); n.tri((x + .2, 1.12, 2.6), (x - .2, 1.12, 2.6), (x, 1.5, 2.3), LAUB2)
for z, m in ((.2, 7), (.46, 6), (.72, 5)):
    for i in range(m): x = -(m - 1) * .15 + i * .3; stange(n, (x, -1.25, z), (x, -.65, z), .135, RINDE, 8); [scheibe(n, (x, 0, 0), .001, 3, HELLH) for _ in ()]; n.loft([n.ring((x, -.645, z), .13, 8, 0, Y), n.ring((x, -.644, z), .01, 8, 0, Y)], HELLH, False)
stange(n, (-.9, .75, 1.2), (-.35, .75, 1.2), .12, RINDE, 8); n.loft([n.ring((-.34, .75, 1.2), .115, 8, 0, X), n.ring((-.339, .75, 1.2), .01, 8, 0, X)], HELLH, False); n.klump((.75, .72, 1.14), .1, GOLD); n.klump((.92, .76, 1.13), .08, lin('b5783f'))
brett(n, (0, .82, 2.2), X, Y, HOCH, (2.3, .08, .5), HELLH); fertig(n, "TauschStand")
n = neu(91)                              # Axt mit weichem Blatt-Kissen, Griff unten am Ursprung
stange(n, (0, 0, -.35), (0, 0, 1.35), .055, HOLZ); brett(n, (0, .2, 1.1), X, HOCH, Y, (.26, .34, .34), LAUB2, 1.0); brett(n, (0, .52, 1.1), X, HOCH, Y, (.24, .46, .34), LAUB, 1.75); [stange(n, (sg * .15, .1, 1.1), (sg * .2, .68, 1.1 + z), .015, BLATT_H, 4) for sg in (-1, 1) for z in (-.3, 0, .3)]; stange(n, (0, -.1, 1.15), (0, .12, 1.15), .09, SEIL); fertig(n, "BlattAxt")
n = neu(92)                              # Opas Tanzboden: Baumscheibe
n.loft([n.ring((0, 0, 0), 1.35, 16), n.ring((0, 0, .28), 1.32, 16)], bunt(RINDE), False)
for a, b_, c in ((1.32, 1.0, HELLH), (1.0, .94, RING), (.94, .6, HELLH), (.6, .54, RING), (.54, .02, HELLH)): n.loft([n.ring((0, 0, .28), a, 16), n.ring((0, 0, .281), b_, 16)], c, False)
for w in range(20, 360, 40): n.klump(P(w, 1.42, .06), .1, bunt((ROSA, GOLD, CREME)[w % 3]), .7)
fertig(n, "TanzBoden")
n = neu(93)                              # Wegweiser, der auf dem Kopf steht: Spitze im Boden, Erdklumpen obendrauf
stange(n, (0, 0, 0), (0, 0, 2.0), .08, HOLZ2); n.klump((0, 0, 2.1), .26, bunt(ERDE), .8, .15); [n.blatt((0, 0, 2.2), P(w, 1, .9), .3, .06, LAUB, .2, 1, 2) for w in (20, 140, 260)]; brett(n, (0, .1, 1.2), X, Y, HOCH, (1.7, .08, .7), HELLH); fertig(n, "KopfSchild")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()), {k: len(o.data.polygons) for k, o in out.items() if len(o.data.polygons) > 3000})
raus(os.path.join(D, "..", "models", "himmel.glb"), list(out.values()))
if "--nurmodell" in sys.argv: sys.exit()


def lage(*orte):
    a = []
    for o in orte:
        k = out[o[0]].copy(); bpy.context.scene.collection.objects.link(k); k.location = o[1:4]; k.rotation_euler = (0, 0, math.radians(o[4]) if len(o) > 4 else 0); a.append(k)
    return a


GRUPPE = {"vb_tuer": lage(("HofTuer", -.83, 0, 0), ("HofRanke0", 0, 0, 0), ("HofRanke2", 0, 0, 0)), "vb_garten": lage(("FBlume4", 0, 0, 0), ("FBlume1", .5, -.1, 0), ("FBlume0", -.5, -.1, 0)),
    "vb_murmel": lage(("Murmel", 0, 0, 0)), "vb_karussell": lage(("KaruScheibe", 0, 0, 0), ("KaruTier0", 0, 2.4, 1.1, 90)), "hi_stein": lage(("Sternstein", 0, 0, 0))}
GRUPPE.update({"hi_blume%d" % i: lage(("FBlume%d" % i, 0, 0, 0)) for i in range(5)})
for z, objs in GRUPPE.items():
    ziel = os.path.join(D, "..", "icons", "%s.png" % z)
    render_icon(ziel, objs, 420, cam_dir=(.45, 1.6, .5))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", ziel], check=True)
