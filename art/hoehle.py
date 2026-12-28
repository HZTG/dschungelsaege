# Update 218: die Kopfüber-Höhle -> models/hoehle.glb, icons/vb_hoehle.png, icons/ein_kopfbaum.png
# Gleicher Netz-Baukasten wie art/verborgen.py. Blender: vorne +Y (Godot -Z). Maße, die auch in kopfhoehle.gd und hoehle_drin.gd stehen:
# Halle 70 m lang (Blender y -32 bis 38), Decke H = 10 m, See y -4 bis 12, Tor y 24.
# Was an der Decke steht (HBaum, HDorf, Kopfüberlinge), ist aufrecht gebaut und wird in Godot auf den Kopf gedreht.
import os
_kopf = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ecken.py")).read().split("# ================================================================ 1 Schatz")[0]
exec(_kopf)
U = lambda *a: random.uniform(*a)
H = 10.0
FELS = lin('6a6fae'); FELS2 = lin('535c96'); FELS3 = lin('8a78c0'); BODEN = lin('6673ae'); BODEN2 = lin('58659c'); WANDT = lin('4f8fa0')
HOLZ = lin('b07a4c'); HOLZ2 = lin('8a5c3a')
WIESE = lin('4fae7a'); WIESE2 = lin('2f8a70'); SANDH = lin('7f78b8'); NADEL = lin('2fa58c'); NADEL2 = lin('1f7a78'); HOLZL = lin('9a6a8a'); HOLZL2 = lin('6d4a70')
GT = glut(lin('4ff0c8')); GL = glut(lin('b48bff')); GW = glut(lin('ffc861')); GR = glut(lin('ff8ac0')); GB = glut(lin('7fc4ff')); WEISS = lin('f2ede0'); SCHWARZ = lin('1f1a24')
PILZROT = lin('d8567a'); PILZBL = lin('5a78d8'); PILZGE = lin('e8a94a')


def scheibe(n, m, r, k, col, r2=0): n.loft([n.ring(m, r, k), n.ring((m[0], m[1], m[2] + .001), max(r2, .01), k)], col, False)


# ================================================================ Eingang im Wald: ein Baum, der auf dem Kopf steht
n = neu(1)
for i in range(30):                      # die Krone liegt unten und ist innen hohl, vorne ein Loch
    w = i * 360 / 15 + (12 if i >= 15 else 0); hz = .75 if i < 15 else 2.1
    if (min(w % 360, 360 - w % 360) < 40 and i < 15) or (min(w % 360, 360 - w % 360) < 20): continue
    n.klump(P(w, 3.0 if i < 15 else 2.6, hz), U(1.05, 1.3), lambda nn, p, k=U(.9, 1.1): hell(LAUB if nn.z > .1 else LAUB2, k), .9, .12)
for i in range(9): n.klump(P(i * 40 + 8, 1.55, 3.35), U(.95, 1.15), lambda nn, p, k=U(.95, 1.15): hell(LAUB if nn.z > 0 else LAUB2, k), .8, .12)
for w in (-26, 26): fels(n, P(w, 3.5, .55), .8); fels(n, P(w * 1.05, 3.2, 1.6), .62)
fels(n, P(0, 3.15, 2.55), .95, platt=.6); fels(n, P(-20, 3.2, 2.3), .6); fels(n, P(20, 3.2, 2.35), .6)
n.rohr([(0, 0, 3.0), (.12, .05, 4.6), (-.1, 0, 6.4), (0, 0, 8.0)], [.62, .7, .8, 1.05], 12, bunt(RINDE), False)   # Stamm wird nach oben dicker
for i in range(9):                       # Wurzeln greifen in den Himmel
    w = i * 40 + U(-7, 7); l = U(1.5, 2.4); d = P(w, 1)
    n.rohr([d * .55 + HOCH * 7.6, d * 1.15 + HOCH * 8.4, d * (1.0 + l * .6) + HOCH * (8.7 + U(0, .5)), d * (1.0 + l) + HOCH * (9.2 + U(-.3, .9))], [.42, .32, .2, .04], 7, bunt(RINDE2 if i % 2 else RINDE))
    if i % 3 == 0: n.klump(d * (1.0 + l * .5) + HOCH * 8.95, .2, bunt(ERDE2), .8)
n.klump((0, 0, 8.15), 1.05, bunt(ERDE), .45, .1)
for w, r in ((95, 1.0), (215, 1.1), (330, .9)): farn(n, P(w, r, 8.5), .5)     # oben auf den Wurzeln wächst Gras
for w in range(50, 330, 31): farn(n, P(w, 4.2 + (w % 3) * .2), .55)
for i in range(8): pilz(n, P(38 + i * 9 if i < 4 else -38 - (i - 4) * 9, 4.2), .22 + .06 * (i % 3), .15, GT if i % 2 else GL)
q = P(33, 4.35); stange(n, q, q + HOCH * 1.75, .08, HOLZ2)                     # Schild, das auf dem Kopf hängt
brett(n, q + HOCH * 1.35 + Y * .08, X, Y, HOCH, (1.15, .08, .62), HELLH); [brett(n, q + HOCH * z + Y * .09, X, Y, HOCH, (1.22, .1, .06), HOLZ2) for z in (1.02, 1.68)]
v = q + HOCH * 1.35 + Y * .135                                                # darauf ein Baum mit der Spitze nach unten
for z, b in ((.16, .26), (.02, .2), (-.12, .13)): n.tri(v + Vector((-b, 0, z)), v + Vector((0, 0, z - .2)), v + Vector((b, 0, z)), hell(LAUB2, 1.05))
brett(n, v + HOCH * .21, X, Y, HOCH, (.07, .02, .12), HOLZ2)
fertig(n, "HTor0")
n = neu(2); scheibe(n, (0, 2.2, .06), 1.35, 14, glut(lin('2f7f8a'))); scheibe(n, (0, 2.2, .075), .95, 14, GT); scheibe(n, (0, 2.2, .09), .5, 12, glut(lin('eafff6')))
for i in range(3):                       # Strudel im Loch
    n.rohr([(math.cos(i * TAU / 3 + k * .5) * (1.2 - k * .16), 2.2 + math.sin(i * TAU / 3 + k * .5) * (1.2 - k * .16), .12) for k in range(7)], [.05] * 7, 4, glut(lin('eafff6')))
fertig(n, "HTorGlut")

# ================================================================ Die Halle in fünf Stücken
STUETZ = [(-32, 3.2, 5.0), (-29, 5.0, 6.2), (-25, 6.4, 8.4), (-21, 9.5, 9.9), (-17, 12.6, H), (-6, 13.0, H), (4, 13.0, H), (14, 12.4, H), (19, 10.0, H), (23, 7.4, H), (24, 7.0, 7.0), (26, 7.2, 7.0), (31, 7.6, 7.4), (36, 5.0, 6.0), (38, 2.4, 4.5)]
def mass(y):
    for (a, w0, h0), (b, w1, h1) in zip(STUETZ, STUETZ[1:]):
        if a <= y <= b: t = (y - a) / (b - a); return w0 + (w1 - w0) * t, h0 + (h1 - h0) * t
    return STUETZ[-1][1:]
def see(x, y):                           # Boden: Mulde für den See, in der Mitte die Insel
    if not -4.6 < y < 12.6: return 0.0
    rand = min(1.0, (y + 4.6) / 1.6, (12.6 - y) / 1.6); t = -.75 * max(0.0, rand); ins = math.hypot(x, y - 4)
    return t if ins > 4.2 else (.22 if ins < 2.9 else .22 + (t - .22) * (ins - 2.9) / 1.3)
NB = 14
def schnitt(y, k):
    w, h = mass(y); r = random.Random(int(y * 10) + 5); f = min(1.0, w / 8)
    b = [Vector((-w + 2 * w * i / NB, y, see(-w + 2 * w * i / NB, y))) for i in range(NB + 1)]
    wr = [Vector((w + (d + r.uniform(-.3, .3)) * f, y + r.uniform(-.25, .25), h * z)) for d, z in ((.55, .13), (1.0, .3), (1.25, .5), (1.0, .7), (.55, .87))]
    o = [Vector((w - 2 * w * i / NB, y, h)) for i in range(NB + 1)]
    wl = [Vector((-w - (d + r.uniform(-.3, .3)) * f, y + r.uniform(-.25, .25), h * z)) for d, z in ((.55, .87), (1.0, .7), (1.25, .5), (1.0, .3), (.55, .13))]
    return b + wr + o + wl
GRENZ = [-32, -18, -4, 10, 24, 38]
def farbe_h(i, m, y):
    ol = NB + 6; ku = lambda a, b: hell(a if random.random() < .6 else b, U(.88, 1.1))
    if i < NB:
        if -4.4 < y < 12.4 and see(m.x, m.y) < -.1: return ku(SANDH, FELS)
        return ku(WIESE2, WIESE) if -4.4 < y < 12.4 else ku(WIESE2, WANDT) if abs(m.x) > mass(y)[0] - 2.2 else ku(SANDH, FELS3) if abs(m.x - math.sin(y * .35)) < 1.4 and y < 23 else ku(BODEN, BODEN2)
    if ol <= i < ol + NB:                # Decke = Wiese der Kopfüberlinge, in der Mitte ihr Trampelpfad
        if y > 24.2 or y < -26: return ku(FELS, FELS2)
        return ku(SANDH, FELS3) if abs(m.x - math.sin(y * .35) * 1.2) < 1.3 and -21 < y < 20 else ku(WIESE, WIESE2)
    h_ = m.z / H + random.uniform(-.12, .12)   # Wände: unten moosig türkis, oben violett
    return ku(WANDT, WIESE2) if h_ < .2 else ku(FELS3, FELS) if h_ > .68 else ku(FELS, FELS2)
for s in range(5):
    n = neu(10 + s); ys = [GRENZ[s] + 2 * i for i in range((GRENZ[s + 1] - GRENZ[s]) // 2 + 1)]
    for a, b in zip(ys, ys[1:]):
        r0, r1 = schnitt(a, 0), schnitt(b, 0); k = len(r0)
        for i in range(k):
            j = (i + 1) % k; m = (r0[i] + r1[j]) / 2
            n.tri(r0[i], r1[j], r0[j], farbe_h(i, m, m.y)); n.tri(r0[i], r1[i], r1[j], farbe_h(i, m, m.y))
    if s == 0:
        r = schnitt(-32, 0); m = Vector((0, -32.6, 2.4))
        for i in range(len(r)): n.tri(m, r[i], r[(i + 1) % len(r)], hell(FELS2, U(.8, 1.1)))
    if s == 4:
        r = schnitt(38, 0); m = Vector((0, 38.8, 2.2))
        for i in range(len(r)): n.tri(m, r[(i + 1) % len(r)], r[i], hell(FELS2, U(.8, 1.1)))
        w0, h0 = 7.6, H                  # Wand mit dem runden Tor bei y = 24: Loch mit Halbmesser 1.7 um die Höhe 1.75
        loch = [Vector((math.cos(a) * 1.7, 24.0, 1.75 + math.sin(a) * 1.75)) for a in [i / 24 * TAU for i in range(24)]]
        def aussen(p): d = (p - Vector((0, 24, 1.75))).normalized(); t = min((w0 / abs(d.x)) if abs(d.x) > .01 else 99, ((H - 1.75) / d.z) if d.z > .01 else 99, (1.75 / -d.z) if d.z < -.01 else 99); return Vector((0, 24, 1.75)) + d * t
        for i in range(24):
            a, b = loch[i], loch[(i + 1) % 24]; c, e = aussen(a), aussen(b); q0, q1 = a.lerp(c, .4), b.lerp(e, .4)
            for y_ in (-.45, .45):
                o = Vector((0, y_, 0)); n.viereck(a + o, b + o, q1 + o, q0 + o, hell(FELS3, U(.88, 1.1))); n.viereck(q0 + o, q1 + o, e + o, c + o, hell(FELS, U(.85, 1.1)))
            n.viereck(a - Y * .45, b - Y * .45, b + Y * .45, a + Y * .45, hell(FELS2, U(.9, 1.1)))
            if (c - e).length > .01 and abs(c.x - e.x) > .01 and abs(c.z - e.z) > .01: n.tri(c - Y * .45, e - Y * .45, Vector((math.copysign(w0, c.x), 23.55, H if c.z > 2 else 0)), hell(FELS, .95))
    fertig(n, "Halle%d" % s)

# ================================================================ Schmuck je Stück (keine Kollision nötig)
def kristall(n, m, d, l, r, col):
    m = Vector(m); d = Vector(d).normalized(); n.loft([n.ring(m, r, 5, 0, d), n.ring(m + d * l * .7, r * .95, 5, .3, d), n.ring(m + d * l, .01, 5, .3, d)], lambda p: glut(hell(col, U(.75, 1.15))))
def wandpunkt(y, sg, z):
    w, h = mass(y); return Vector((sg * (w + .9), y, z * h))
for s in range(5):
    n = neu(30 + s); y0, y1 = GRENZ[s], GRENZ[s + 1]
    for i in range(9):                   # Leuchtkristalle in den Wänden
        y = U(y0 + 1, y1 - 1); sg = 1 if i % 2 else -1; z = U(.12, .85); p = wandpunkt(y, sg, z)
        if abs(y - 24) < 1.5: continue
        for k in range(3): kristall(n, p + Vector((0, U(-.4, .4), U(-.3, .3))), (-sg, U(-.6, .6), U(-.6, .6)), U(.7, 1.5), U(.1, .2), (GT, GL, GB)[i % 3])
    for i in range(26):                  # Boden: kleine Sterne, für die da oben ist er der Himmel
        y = U(y0 + .5, y1 - .5); w = mass(y)[0]; x = U(-w * .92, w * .92)
        if -5 < y < 13: continue
        g = U(.05, .12); c = (GW, GB, glut(lin('fff3d0')))[i % 3]; a = U(0, 2)
        for k in range(4): n.tri((x + math.cos(a + k * TAU / 4) * g * 1.6, y + math.sin(a + k * TAU / 4) * g * 1.6, .025), (x + math.cos(a + (k + .5) * TAU / 4) * g * .5, y + math.sin(a + (k + .5) * TAU / 4) * g * .5, .025), (x + math.cos(a + (k - .5) * TAU / 4) * g * .5, y + math.sin(a + (k - .5) * TAU / 4) * g * .5, .025), c); n.tri((x, y, .025), (x + math.cos(a + (k - .5) * TAU / 4) * g * .5, y + math.sin(a + (k - .5) * TAU / 4) * g * .5, .025), (x + math.cos(a + (k + .5) * TAU / 4) * g * .5, y + math.sin(a + (k + .5) * TAU / 4) * g * .5, .025), c)
    for i in range(10):                  # Pilze und Farne am Fuß der Wände
        y = U(y0 + 1, y1 - 1); sg = 1 if i % 2 else -1; w = mass(y)[0]
        if -5.5 < y < 13.5 or abs(y - 24) < 1.6: continue
        p = Vector((sg * (w - U(.3, 1.1)), y, 0)); pilz(n, p, U(.4, 1.3), U(.25, .6), (GT, GL, GR, GB)[i % 4], hell(SANDH, 1.3))
        for k in range(2): farn(n, p + Vector((U(-.6, .6), U(-.6, .6), 0)), U(.4, .7), WIESE2)
    for i in range(int((y1 - y0) / 1.7)):  # Leuchtsteine säumen den Weg zum Ring und zum Tor
        y = y0 + .8 + i * 1.7
        if y < -30 or -8 < y < 18 or y > 34: continue
        for sg in (-1, 1): n.klump((math.sin(y * .35) * (y < 23) + sg * 1.75 + U(-.12, .12), y + U(-.3, .3), .05), U(.1, .17), (GT, GL, GB)[i % 3], .6, .1)
    fertig(n, "HDeko%d" % s)
def hoch_kopf(k, n):                     # aufrecht gebautes Netz an die Decke hängen
    i = len(n.v); n.v += [Vector((-v.x, v.y, H - v.z)) for v in map(Vector, k.v)]; n.f += [tuple(x + i for x in f) for f in k.f]; n.c += k.c
n = neu(40)                              # die Wiese an der Decke: Gras, Blümchen, Pilze (von unten hängen sie herab)
k = Netz()
for i in range(120):
    y = U(-20, 21); x = U(-11.5, 11.5)
    if abs(x) < 1.8 or abs(x) > mass(y)[0] - .6: continue
    if i % 3: farn(k, (x, y, 0), U(.3, .6), (WIESE, NADEL)[i % 2])
    elif i % 2: pilz(k, (x, y, 0), U(.25, .7), U(.15, .35), (GR, GT, GL)[i % 9 // 3], WEISS)
    else: stange(k, (x, y, 0), (x + .05, y, .4), .02, WIESE2, 4); k.klump((x + .05, y, .45), .11, (GW, GR, GB)[i % 9 // 3], .6)
hoch_kopf(k, n); fertig(n, "HWiese")

n = neu(41)                              # Felsbogen quer über dem Weg (y -22), unten flach: dort steht Bommel kopfüber, Unterseite 3.4 m
rb = []
for i in range(13):
    x = -10.4 + i * 20.8 / 12; q = abs(x) / 10.4; u = 3.4 - .9 * max(0, q - .55) / .45; o = 4.5 + 1.1 * q * q + U(-.12, .12); t = 1.15 + .7 * q
    rb.append([Vector((x, -22 - t, u)), Vector((x, -22 - t * 1.15, (u + o) / 2 + U(-.1, .1))), Vector((x, -22 - t * .7, o)), Vector((x, -22 + t * .7, o)), Vector((x, -22 + t * 1.15, (u + o) / 2 + U(-.1, .1))), Vector((x, -22 + t, u))])
n.loft(rb, lambda p: hell(WIESE if p.z < 3.42 else FELS3 if random.random() < .5 else FELS, U(.88, 1.1)), False)
for i in range(16): x = U(-6, 6); y = -22 + U(-1.0, 1.0); n.blatt((x, y, 3.42), (U(-.5, .5), U(-.5, .5), -1), U(.2, .45), .1, hell(WIESE2, U(.9, 1.2)), .2, 0, 1) if abs(x - 1.6) > .7 else None
for i in range(5): x = -5 + i * 2.4; pilz(n, (x, -22 + U(-.4, .4), 4.6), .4, .22, (GT, GL, GR)[i % 3])
fertig(n, "HBogen")

# ================================================================ Ein Baum der Höhe, aufrecht gebaut. Fuß 0 = an der Decke, Spitze 9.4 m
n = neu(50)
n.rohr([(0, 0, 0), (.03, 0, 1.2), (-.03, .02, 3), (0, 0, 7.0), (0, 0, 9.0)], [.5, .38, .32, .2, .13], 9, bunt(HOLZL))
for i in range(6): w = i * 60 + 10; n.rohr([P(w, .35, .5), P(w + 6, .8, .18), P(w + 10, 1.35, -.03)], [.18, .14, .04], 5, bunt(HOLZL2))
for i, (z, r) in enumerate(((2.0, 2.0), (3.2, 1.75), (4.35, 1.45), (5.4, 1.15), (6.3, .8))):
    k_ = 11; d = i * .4
    a = n.ring((0, 0, z), lambda j, r=r: r * (1.0 if j % 2 else .78), k_ * 2, d); b = n.ring((0, 0, z + 1.5), .16, k_ * 2, d)
    n.loft([a, b], lambda p: hell(NADEL if random.random() < .6 else NADEL2, U(.85, 1.15)), False)
    n.loft([n.ring((0, 0, z + .32), .2, k_ * 2, d), a], lambda p: hell(NADEL2, U(.7, .9)), False)
    for j in range(5): w = j * 72 + i * 31; n.klump(P(w, r * .93, z + .02), .1, (GT, GW, GR)[(i + j) % 3], 1.3, .05)   # Leuchtzapfen
for i in range(7): n.blatt((0, 0, 8.85), P(i * 51, 1, .55), .55, .2, hell(NADEL, U(.95, 1.2)), .2, .7, 2)
n.klump((0, 0, 9.15), .16, GW, 1.2, .05)
fertig(n, "HBaum")
n = neu(51); n.rohr([(0, 0, 0), (0, 0, .28)], [.52, .4], 9, bunt(HOLZL), False); scheibe(n, (0, 0, .28), .4, 9, lin('e9c3d2')); scheibe(n, (0, 0, .285), .2, 9, lin('c997b4'))
for i in range(6): w = i * 60 + 10; n.rohr([P(w, .35, .25), P(w + 6, .8, .14), P(w + 10, 1.35, -.03)], [.16, .13, .04], 5, bunt(HOLZL2))
fertig(n, "HStumpf")
n = neu(52); n.rohr([(0, -1.2, 0), (0, 1.2, 0)], [.34, .31], 10, bunt(HOLZL), False)     # Stamm, liegt längs y, Mitte im Ursprung
for y, r, u in ((-1.2, .34, 1), (1.2, .31, -1)):
    for a, b, c in ((r, r * .72, lin('e9c3d2')), (r * .72, r * .6, lin('b983a4')), (r * .6, .01, lin('e9c3d2'))): n.loft([n.ring((0, y, 0), a, 10, 0, Y), n.ring((0, y - .002 * u, 0), b, 10, 0, Y)], c, False)
fertig(n, "HStamm")

n = neu(53); n.blatt((0, -.12, 0), (0, 1, 0), .26, .13, hell(LAUB, 1.1), .3, 0, 1); fertig(n, "HBlatt")

# ================================================================ Rad: Achse längs y, Halbmesser 4. Wasser schiebt außen (+x) nach oben, innen fährt das Holz nach unten
n = neu(60); RR = 4.0
for y in (-.75, .75):
    for r_ in (RR - .55, 1.3): n.rohr([(math.cos(i / 20 * TAU) * r_, y, math.sin(i / 20 * TAU) * r_) for i in range(21)], [.13] * 21, 5, bunt(HOLZ2))
    for i in range(10): a = i / 10 * TAU; stange(n, (math.cos(a) * .3, y, math.sin(a) * .3), (math.cos(a) * (RR - .5), y, math.sin(a) * (RR - .5)), .1, HOLZ, 5)
stange(n, (0, -1.3, 0), (0, 1.3, 0), .3, HOLZ2, 8)
for i in range(10):                      # Schaufeln, vorne mit Kante, darauf liegt der Stamm
    a = i / 10 * TAU; d = Vector((math.cos(a), 0, math.sin(a))); t = Vector((-d.z, 0, d.x))
    brett(n, d * (RR - .1), d, Y, t, (1.1, 1.62, .1), hell(HOLZ, U(.9, 1.1))); brett(n, d * (RR + .4) + t * .14, d, Y, t, (.1, 1.62, .32), HOLZ2)
n.kugel((0, -1.32, 0), .22, 8, 4, GOLD); n.kugel((0, 1.32, 0), .22, 8, 4, GOLD)
fertig(n, "HRad")
n = neu(61)                              # Gestell (Ursprung = Radmitte, 5 m hoch), Rutsche unten zur Seite -x
for y in (-1.15, 1.15):
    for sg in (-1, 1): stange(n, (sg * 1.5, y * 1.12, -5), (0, y, .1), .16, HOLZ2); stange(n, (sg * 1.2, y * 1.12, 5), (0, y, -.1), .12, HOLZ2)
    brett(n, (0, y * 1.08, -3.6), X, Y, HOCH, (2.4, .14, .2), HOLZ)
for i in range(7): t = i / 6; brett(n, (-4.1 - t * 2.9, 0, -4.28 - t * .5), (-1, 0, -.17), Y, (-.17, 0, 1), (.46, 1.7, .08), hell(HELLH, U(.85, 1.1)))
for sg in (-1, 1): stange(n, (-3.9, sg * .9, -4.05), (-7.0, sg * .9, -4.6), .09, HOLZ2); stange(n, (-3.9, sg * .9, -5), (-3.9, sg * .9, -4.0), .1, HOLZ2)
fertig(n, "HGestell")
n = neu(62)                              # Rinne an der Decke, aufrecht gebaut: Länge 1 längs x, wird gestreckt
for a in range(5):
    u0, u1 = [math.pi * (1 + (a + q) / 5) for q in (0, 1)]; n.viereck((-.5, math.cos(u0) * 1.35, .42 + math.sin(u0) * .4), (.5, math.cos(u0) * 1.35, .42 + math.sin(u0) * .4), (.5, math.cos(u1) * 1.35, .42 + math.sin(u1) * .4), (-.5, math.cos(u1) * 1.35, .42 + math.sin(u1) * .4), hell(HOLZ if a % 2 else HELLH, U(.88, 1.05)))
for sg in (-1, 1): brett(n, (0, sg * 1.37, .42), X, Y, HOCH, (1, .12, .14), HOLZ2)
fertig(n, "HRinne")

# ================================================================ Kopfüberlinge: rund, flauschig, große Augen. Vorne +Y, Größe 1 m
def ling(seed, fell, bauch, hut):
    n = neu(seed)
    n.kugel((0, 0, .44), .41, 13, 8, lambda p: hell(bauch if p.y > .2 and .16 < p.z < .68 and abs(p.x) < .27 else fell, U(.92, 1.08)), 0, 1, 1.02)
    for i in range(16): w = i * 360 / 16 + U(-6, 6); n.blatt(P(w, .3, .2 + .1 * (i % 2)), P(w, 1, -.5), .24, .16, hell(fell, U(.85, 1.15)), .2, .6, 1) if not (w < 40 or w > 320) else None
    for sg in (-1, 1):
        n.kugel((sg * .145, .335, .56), .105, 9, 5, WEISS); n.kugel((sg * .135, .415, .565), .055, 8, 4, SCHWARZ); n.kugel((sg * .155, .455, .59), .018, 5, 3, WEISS)
        n.klump((sg * .15, .16, .05), .13, hell(bauch, .8), .55, .05); n.klump((sg * .27, .33, .43), .055, lin('f08a9a'), .7, .04)
        n.rohr([(sg * .3, -.02, .72), (sg * .5, -.04, .86), (sg * .62, -.02, .7)], [.09, .1, .035], 6, hell(fell, 1.08))       # Schlappohren
    n.klump((0, .43, .46), .05, lin('f08a9a'), .8, .04); n.rohr([(-.1, .4, .38), (0, .43, .345), (.1, .4, .38)], [.013] * 3, 4, SCHWARZ)
    if hut == "pilz": n.kugel((0, 0, .74), .4, 11, 4, bunt(PILZROT), .5, 1, .75); [n.klump(P(w, .28, .9), .06, CREME, .5, .04) for w in (20, 110, 200, 300)]; n.klump((0, 0, 1.02), .07, CREME, .5, .04)
    if hut == "muetze": n.rohr([(0, 0, .74), (0, -.02, .95), (.08, -.05, 1.15), (.3, -.05, 1.12)], [.34, .24, .13, .05], 9, lambda p: hell(PILZGE if int(p.z * 9) % 2 else PILZBL, U(.93, 1.07))); n.klump((.34, -.05, 1.08), .09, CREME, 1, .08); n.rohr([P(i * 45, .33, .75) for i in range(9)], [.06] * 9, 5, CREME)
    if hut == "dutt": n.klump((0, -.05, .9), .24, bunt(lin('d9d2ea')), .9, .08); n.klump((0, -.08, 1.12), .13, bunt(lin('d9d2ea')), 1, .08); stange(n, (-.2, -.08, 1.05), (.2, -.08, 1.2), .02, GOLD, 4); [n.rohr([(sg * .145 + math.cos(a / 8 * TAU) * .13, .44, .56 + math.sin(a / 8 * TAU) * .13) for a in range(9)], [.014] * 9, 4, GOLD) for sg in (-1, 1)]
    if hut == "helm": n.kugel((0, 0, .72), .37, 11, 4, bunt(PILZGE), .5, 1, .8); n.loft([n.ring((0, .03, .72), .37, 11), n.ring((0, .05, .7), .47, 11)], hell(PILZGE, .9), False); n.klump((0, .34, .88), .08, GW, .8, .04)
    return n
for i, a in enumerate(((lin('8f6fd0'), lin('d9c8f4'), "pilz"), (lin('e08a4a'), lin('f7dcb4'), "muetze"), (lin('4fb0a8'), lin('cdeee2'), "dutt"), (lin('d86a8c'), lin('f8d2dc'), "helm"))): fertig(ling(70 + i, *a), "HLing%d" % i)
n = neu(75); n.rohr([(0, 0, 0), (.02, .1, -.14), (0, .22, -.2)], [.06, .06, .05], 6, lin('d9c8f4')); n.klump((0, .25, -.2), .075, WEISS, 1, .05); fertig(n, "HArm")

# ================================================================ Dorf an der Decke, aufrecht. x ist beim Umdrehen gespiegelt
def pilzhaus(n, m, r, h, kappe, ry):
    k = Netz(); k.rohr([(0, 0, 0), (0, 0, h * .5), (0, 0, h)], [r * .72, r * .62, r * .58], 11, bunt(CREME), False)
    k.kugel((0, 0, h - .15), r * 1.25, 13, 5, lambda p: hell(kappe, U(.9, 1.1)), .5, 1, .85); k.loft([k.ring((0, 0, h - .1), r * .56, 13), k.ring((0, 0, h - .15), r * 1.25, 13)], hell(CREME, .78), False)
    for i in range(9): w = i * 40 + 13; k.klump(P(w, r * (1.0 if i % 2 else .62), h - .15 + r * (.62 if i % 2 else .9)), .16 if i % 2 else .22, WEISS, .5, .05)
    t = r * .66; brett(k, (0, t, .55), X, Y, HOCH, (.62, .1, 1.1), HOLZ2); k.loft([k.ring((0, t + .02, 1.1), .31, 10, 0, Y), k.ring((0, t + .08, 1.1), .31, 10, 0, Y)], HOLZ2); k.klump((.2, t + .1, .6), .04, GOLD, 1, .03)
    for w in (62, -62, 180): p = P(w, r * .64, h * .58); d = P(w, 1); k.loft([k.ring(p, .27, 9, 0, d), k.ring(p + d * .07, .27, 9, 0, d)], HOLZ2); k.loft([k.ring(p + d * .075, .2, 9, 0, d), k.ring(p + d * .08, .01, 9, 0, d)], GW, False)
    k.rohr([(r * .55, -.2, h + r * .5), (r * .55, -.2, h + r * 1.25)], [.13, .13], 7, bunt(STEIN)); k.loft([k.ring((r * .55, -.2, h + r * 1.24), .19, 7), k.ring((r * .55, -.2, h + r * 1.38), .19, 7)], STEIN2)
    r_ = Matrix.Rotation(-math.radians(ry), 3, 'Z'); i = len(n.v); n.v += [r_ @ v + Vector(m) for v in k.v]; n.f += [tuple(x + i for x in f) for f in k.f]; n.c += k.c
n = neu(80)
pilzhaus(n, (7.2, 2.2, 0), 1.5, 1.9, PILZROT, -80); pilzhaus(n, (-7.0, 5.2, 0), 1.7, 2.1, PILZBL, 80); pilzhaus(n, (6.6, 9.6, 0), 1.3, 1.7, PILZGE, -100)
for x, y in ((4.4, 5.6), (-4.6, 9.4)):   # Bänke
    brett(n, (x, y, .42), Y, X, HOCH, (1.5, .42, .1), HOLZ); [brett(n, (x, y + s * .5, .2), Y, X, HOCH, (.16, .36, .4), HOLZ2) for s in (-1, 1)]
brett(n, (-3.6, 1.6, .55), X, Y, HOCH, (1.3, .9, .08), HELLH); stange(n, (-3.6, 1.6, 0), (-3.6, 1.6, .55), .14, HOLZ2)                         # Teetisch
for x, y in ((-4.0, 1.4), (-3.2, 1.8)): n.loft([n.ring((x, y, .59), .07, 8), n.ring((x, y, .72), .1, 8)], WEISS, False); scheibe(n, (x, y, .7), .09, 8, GW)
for x, y, h in ((3.0, -1.0, 2.4), (-2.8, 3.2, 2.5), (3.0, 7.2, 2.4), (-2.8, 11.2, 2.5)):       # Laternen am Pfad
    stange(n, (x, y, 0), (x, y, h), .07, HOLZ2); s = -.45 if x > 0 else .45; stange(n, (x, y, h - .1), (x + s, y, h), .05, HOLZ2); stange(n, (x + s, y, h), (x + s, y, h - .22), .015, SEIL, 4)
    n.loft([n.ring((x + s, y, h - .52), .13, 6), n.ring((x + s, y, h - .22), .13, 6)], GW); n.loft([n.ring((x + s, y, h - .22), .2, 6), n.ring((x + s, y, h - .08), .02, 6)], PILZROT); scheibe(n, (x + s, y, h - .53), .16, 6, HOLZ2)
for i in range(10): a = i * 36; brett(n, Vector((-6.4, -1.2, .3)) + P(a, .75), P(a + 90, 1), P(a, 1), HOCH, (.5, .2, .6), hell(STEIN if i % 2 else STEIN2, U(.9, 1.1)))   # Brunnen
scheibe(n, (-6.4, -1.2, .45), .68, 10, GB)
for x in (-7.2, -5.6): stange(n, (x, -1.2, .4), (x, -1.2, 1.9), .07, HOLZ2)
brett(n, (-6.4, -1.45, 1.95), X, (0, 1, .6), (0, -.6, 1), (2.1, .75, .08), PILZROT); brett(n, (-6.4, -.95, 1.95), X, (0, 1, -.6), (0, .6, 1), (2.1, .75, .08), PILZROT)
for i in range(16):                      # Zaun um den Garten hinter dem blauen Haus, darin Leuchtrüben
    x = -10.4 + (i % 8) * .45; y = 7.9 if i < 8 else 10.4; brett(n, (x, y, .3), X, Y, HOCH, (.22, .06, .6 + .08 * (i % 2)), hell(HELLH, U(.85, 1.1)))
for i in range(9): x, y = -10 + (i % 3) * 1.1, 8.5 + (i // 3) * .65; n.klump((x, y, .08), .17, (GR, GW, GT)[i % 3], .8, .06); [n.blatt((x, y, .18), (U(-.6, .6), U(-.6, .6), 1), .35, .12, WIESE, .2, .5, 1) for _ in range(3)]
fertig(n, "HDorf")
n = neu(81)                              # Wäscheleine und Lichterkette zwischen Häusern (keine Kollision)
def leine(a, b, durch, k): a, b = Vector(a), Vector(b); return [a.lerp(b, i / k) - HOCH * durch * 4 * (i / k) * (1 - i / k) for i in range(k + 1)]
l = leine((5.8, 3.2, 3.0), (-5.6, 5.0, 3.2), .45, 12); n.rohr(l, [.018] * 13, 4, SEIL)
for i, p in enumerate(l[1:-1]): n.klump(p - HOCH * .12, .11, (GW, GR, GT, GB)[i % 4], 1.2, .05)
l = leine((5.6, 8.7, 2.6), (3.0, 7.2, 2.3), .15, 5); n.rohr(l, [.015] * 6, 4, SEIL)
for p, c in ((l[1], ROT), (l[2], WEISS), (l[3], PILZBL)): n.viereck(p + X * -.16, p + X * .16, p + Vector((.18, .02, -.42)), p + Vector((-.18, -.02, -.42)), c)
fertig(n, "HLeinen")
n = neu(82); n.klump((0, 0, 0), .2, bunt(PILZBL), .85, .05); n.rohr([(0, .15, .02), (0, .3, .06), (0, .36, .16)], [.05, .04, .03], 6, PILZBL); n.rohr([(0, -.16, .1), (0, -.34, .06), (0, -.18, -.1)], [.025] * 3, 5, PILZBL); n.klump((0, 0, .19), .06, GOLD, .8, .05); fertig(n, "HKanne")

# ================================================================ Kipp-Ring, Blumen, Tor, Schatz
n = neu(90)
n.loft([n.ring((0, 0, 0), 1.5, 18), n.ring((0, 0, .1), 1.42, 18)], bunt(FELS3), False); n.loft([n.ring((0, 0, .1), 1.42, 18), n.ring((0, 0, .1), 1.05, 18)], bunt(SANDH), False)
scheibe(n, (0, 0, .09), 1.05, 18, lin('2a2f5c'))
for i in range(2):                       # zwei Pfeile im Kreis: hier dreht es dich um
    a0 = i * math.pi + .3; bog = [(math.cos(a0 + k * .33) * .68, math.sin(a0 + k * .33) * .68, .12) for k in range(8)]; n.rohr(bog, [.07] * 8, 4, GT)
    e = Vector(bog[-1]); t = (Vector(bog[-1]) - Vector(bog[-2])).normalized(); q = Vector((-t.y, t.x, 0)); n.tri(e + q * .24, e - q * .24, e + t * .38, GT); n.tri(e - q * .24 + HOCH * .02, e + q * .24 + HOCH * .02, e + t * .38 + HOCH * .02, GT)
for i in range(9): pilz(n, P(i * 40, 1.42, .05), .2 + .07 * (i % 3), .13, (GT, GL, GR)[i % 3], WEISS)
fertig(n, "HRing")
def blume(auf):
    n = neu(92); n.rohr([(0, 0, 0), (.06, 0, .5), (0, 0, 1.05)], [.08, .06, .06], 6, WIESE2)
    for w in (70, -80, 180): n.blatt(P(w, .06, .15), P(w, 1, .5), .75, .3, hell(WIESE, U(.9, 1.1)), .25, .8, 2)
    m = Vector((0, .1, 1.35))
    for i in range(9):
        w = i / 9 * TAU; d = Vector((math.cos(w), .15 if auf else .55, math.sin(w))); r = .34 if auf else .2
        n.blatt(m + Vector((math.cos(w), 0, math.sin(w))) * r * .7 - Y * .06, d, .55 if auf else .42, .34, (GR if auf else hell(PILZROT, U(.62, .75))), .15, 0, 2)
    n.kugel(m, .3, 10, 6, (glut(lin('ffdf8a')) if auf else lin('9a7a4a')))
    for sg in (-1, 1):
        if auf: n.kugel(m + Vector((sg * .11, .27, .05)), .045, 6, 4, SCHWARZ)
        else: n.rohr([m + Vector((sg * .11 - .06, .275, .05)), m + Vector((sg * .11, .295, .015)), m + Vector((sg * .11 + .06, .275, .05))], [.012] * 3, 4, SCHWARZ)
    n.rohr([m + Vector((x * .1, .28 - .03 * abs(x), -.08 + (.035 * abs(x) if auf else -.02 * abs(x)))) for x in (-1, -.4, .4, 1)], [.016] * 4, 4, SCHWARZ)
    return n
fertig(blume(True), "HBlumeAuf"); fertig(blume(False), "HBlumeZu")
n = neu(95)                              # Türstein: ein Gesicht, das andersherum lacht. Ursprung = Mitte, Halbmesser 1.7
n.loft([n.ring((0, -.18, 0), 1.72, 24, 0, Y), n.ring((0, .18, 0), 1.72, 24, 0, Y)], bunt(FELS3)); n.loft([n.ring((0, -.18, 0), .01, 24, 0, Y), n.ring((0, -.18, 0), 1.72, 24, 0, Y)], bunt(FELS3), False)
for sg in (-1, 1):
    n.kugel((sg * .55, -.2, 0), .3, 10, 5, WEISS); n.kugel((sg * .5, -.42, 0), .14, 8, 4, SCHWARZ)
for z in (-1.5, .15): n.rohr([(math.sin(a) * .95, -.24, z + math.cos(a) * .95) for a in [-.75 + k * .25 for k in range(7)]], [.075] * 7, 5, SCHWARZ)          # zwei Bögen: erst mürrischer Mund und Braue, umgedreht ein Lachen
for w in range(0, 360, 30): n.klump((math.cos(math.radians(w)) * 1.55, -.2, math.sin(math.radians(w)) * 1.55), .1, SANDH, .8, .06)
fertig(n, "HTuer")
n = neu(96); n.kugel((0, 0, 0), .24, 9, 5, GR); [n.blatt((math.cos(a) * .15, 0, math.sin(a) * .15), (math.cos(a), -.2, math.sin(a)), .32, .2, GR, .15, 0, 1) for a in [i / 7 * TAU for i in range(7)]]; fertig(n, "HLampeAn")
n = neu(97); n.kugel((0, 0, 0), .24, 9, 5, hell(PILZROT, .4)); [n.blatt((math.cos(a) * .15, 0, math.sin(a) * .15), (math.cos(a), -.2, math.sin(a)), .32, .2, hell(PILZROT, .45), .15, 0, 1) for a in [i / 7 * TAU for i in range(7)]]; fertig(n, "HLampeAus")
def kopfbaum(n, gr=1.0):                 # das Möbel: ein Bogen aus Wurzelholz, daran hängt ein Topf verkehrt herum, das Bäumchen wächst nach unten
    n.loft([n.ring((0, 0, 0), .42, 12), n.ring((0, 0, .07), .38, 12)], bunt(HOLZL2)); n.rohr([(-.33, 0, .05), (-.42, 0, .6), (-.36, 0, 1.2), (-.12, 0, 1.55), (.1, 0, 1.52)], [.07, .06, .055, .05, .045], 7, bunt(HOLZL))
    n.klump((-.4, .0, .35), .07, GT, .6, .05); n.klump((-.38, .05, 1.0), .06, GR, .6, .05); n.blatt((-.4, 0, .8), (-1, .3, .8), .2, .1, WIESE, .2, .4, 1)
    stange(n, (.08, 0, 1.54), (.08, 0, 1.44), .02, GOLD, 5)
    n.loft([n.ring((.08, 0, 1.44), .13, 10), n.ring((.08, 0, 1.22), .19, 10), n.ring((.08, 0, 1.17), .22, 10), n.ring((.08, 0, 1.12), .22, 10)], bunt(PILZBL)); scheibe(n, (.08, 0, 1.13), .19, 10, ERDE)
    n.rohr([(.08, 0, 1.13), (.1, 0, .95), (.07, 0, .7)], [.045, .035, .02], 6, bunt(HOLZL))
    for z, r in ((.98, .3), (.8, .24), (.63, .17)): a = n.ring((.08, 0, z), lambda j, r=r: r * (1 if j % 2 else .76), 16); n.loft([a, n.ring((.08, 0, z - .24), .02, 16)], lambda p: hell(NADEL if random.random() < .6 else NADEL2, U(.85, 1.15)), False); n.loft([n.ring((.08, 0, z - .05), .03, 16), a], hell(NADEL2, .8), False); [n.klump(Vector((.08, 0, z)) + P(w + z * 90, r * .9), .03, GW, 1.2, .05) for w in (0, 120, 240)]
    n.klump((.08, 0, .37), .05, GW, 1, .05)
n = neu(98); kopfbaum(n); fertig(n, "Ein_kopfbaum")
n = neu(99)                              # Schatzkammer: Sockel, Kristallkranz, Wurzeln von oben
n.loft([n.ring((0, 0, 0), 1.3, 14), n.ring((0, 0, .35), 1.15, 14), n.ring((0, 0, .36), .8, 14), n.ring((0, 0, .8), .7, 14)], bunt(FELS3)); [kristall(n, P(w, 1.5), P(w, .5, 1), U(.6, 1.1), .14, (GT, GL, GR, GB)[i % 4]) for i, w in enumerate(range(0, 360, 36)) if not (w < 40 or w > 320)]
fertig(n, "HSockel")
n = neu(100)                             # Strickleiter mit Lichtkreis: Heimweg. Hängt 5 m hoch
for sg in (-1, 1): n.rohr([(sg * .32, 0, 0), (sg * .33, .05, 1.6), (sg * .31, 0, 3.4), (sg * .32, 0, 5.4)], [.035] * 4, 5, SEIL)
for i in range(14): stange(n, (-.36, .0, .3 + i * .38), (.36, .0, .3 + i * .38), .045, HELLH, 5)
fertig(n, "HLeiter")
n = neu(101); k = Netz()                 # große Leucht-Ranken, die vom Boden zur Decke wachsen (für beide Seiten schön)
for i, (x, y) in enumerate(((-11.2, -13), (11.4, -17), (-11.6, 3), (11.4, 11), (-9.4, 17))):
    pf = [(x + math.sin(z * .9 + i) * .35, y + math.cos(z * .8 + i) * .35, z) for z in [q * H / 8 for q in range(9)]]; n.rohr(pf, [.24, .17, .14, .12, .11, .12, .14, .17, .24], 7, bunt(WIESE2), False)
    for j, p in enumerate(pf[1:-1]):
        a = j * 2.2 + i; d = Vector((math.cos(a), math.sin(a), .2)); n.blatt(p, d, .9, .42, hell(WIESE, U(.85, 1.15)), .25, .5, 2); n.klump(Vector(p) - d * .3, .13, (GT, GL, GR, GW)[(i + j) % 4], 1.2, .05)
fertig(n, "HRanken")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "hoehle.glb"), list(out.values()))
if "--nurmodell" in sys.argv: sys.exit()


def lage(name, *orte):
    a = []
    for o in orte:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.location = o[:3]; k.rotation_euler = (math.radians(o[4]) if len(o) > 4 else 0, math.radians(o[3]) if len(o) > 3 else 0, 0); a.append(k)
    return a
for ziel, objs, blick in (("vb_hoehle", lage("HTor0", (0, 0, 0)) + lage("HTorGlut", (0, 0, 0)), (.35, 1.6, .25)), ("ein_kopfbaum", lage("Ein_kopfbaum", (0, 0, 0)), (.3, 1.6, .35))):
    ziel = os.path.join(D, "..", "icons", ziel + ".png")
    render_icon(ziel, objs, 420, cam_dir=blick)
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", ziel], check=True)
