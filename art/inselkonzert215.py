# Runde 215: der Weg zum Insel-Konzert (inselkonzert.gd) -> models/inselkonzert215.glb
# Tafel mit der ganzen Insel als Relief, sieben Marken und Laternen am Weg, Krone, Gäste für den vollen Platz (je Art ein MultiMesh), Himmelslaterne.
# Vorne = +Y (Godot -Z). Alpha 0 = leuchtet (Stoff: zonen.blick_stoff). Vorschau: python art/inselkonzert215.py Ordner
from kit183 import *

Y = Vector((0, 1, 0)); X = Vector((1, 0, 0))
DUNKEL, WEISS, CREME, GOLD, GOLD2 = lin('1b1620'), lin('fbfbf6'), lin('fbeccb'), lin('ffc93c'), lin('d9932a')
HO, HD, HL = lin('b87a45'), lin('6f4427'), lin('dba566')
ROT, BLAU, SAND, GR1, GR2, MEER, MEER2 = lin('d2453a'), lin('3c7fc0'), lin('f0d79a'), lin('5ba347'), lin('3f8339'), lin('3fb6c9'), lin('2a93b0')
FEUER = lin('ffc861')
# Stationen auf dem Relief (x, z), dieselben Werte stehen in inselkonzert.gd ORTE. Von vorn gesehen ist +X links, dort fängt der Weg an
ORTE = [(1.82, .98), (1.3, 1.55), (.62, .98), (.05, 1.62), (-.62, 1.08), (-1.2, 1.72), (-1.85, 1.2)]

def flach(n, punkte, y, col, dick=0.0, seite=None):
    """Fläche nach vorn aus (x, z)-Punkten gegen den Uhrzeigersinn von vorn gesehen, dick = Kante nach hinten"""
    p = [Vector((x, y, z)) for x, z in punkte]; m = sum(p, Vector()) / len(p)
    for i in range(len(p)):
        a, b = p[i], p[(i + 1) % len(p)]
        t = [m, a, b]
        if (a - m).cross(b - m).y < 0: t = [m, b, a]
        n.tri(*t, col(m) if callable(col) else col)
        if dick:
            q = [a, b, b - Y * dick, a - Y * dick]
            if (q[1] - q[0]).cross(q[3] - q[0]).dot(a - m) < 0: q = q[::-1]
            n.viereck(*q, seite or hell(col(m) if callable(col) else col, .7))
def kreis(x, z, r, k, dreh=0.0, rz=None): return [(x + math.cos(i / k * TAU + dreh) * r, z + math.sin(i / k * TAU + dreh) * (rz or r)) for i in range(k)]

# ---------------------------------------------------------------- Tafel: zwei dicke Pfosten, Brett 5 x 2.4, Dach aus Schindeln, Insel mit Strand, Bergen und Weg
n = neu(2190)
for s in (-1, 1):
    n.loft([n.ring((s * 2.55, 0, z), lambda i, r=r: r * (1 + .06 * (i % 2)), 9) for z, r in ((0, .2), (.15, .17), (2.9, .15), (3.1, .16))], lambda p: hell(HD, random.uniform(.88, 1.15)), True, False)
    for i in range(5): p = P(i * 72, .24); n.klump((s * 2.55 + p.x, p.y, .06), .12, hell(lin('9a978c'), random.uniform(.8, 1.1)), .7)
for i in range(6): brett(n, (0, 0, .62 + .4 * i), (1, 0, 0), (0, 1, 0), (4.95, .14, .385), hell(HO, random.uniform(.88, 1.06)))
for s in (-1, 1):                                      # Dach
    for r in range(3):
        for i in range(11): brett(n, (-2.6 + .52 * i, s * (.12 + .17 * r), 3.2 - .1 * r), (1, 0, 0), (0, 1, s * -.55), (.5, .26, .05), hell((ROT, lin('b8382f'))[(i + r) % 2], random.uniform(.9, 1.1)))
stange(n, (-2.85, 0, 3.27), (2.85, 0, 3.27), .06, HD, 6)
flach(n, kreis(0, 1.42, 2.36, 28, 0, .98), .085, MEER2, .02)
for i in range(16): x = random.uniform(-2.1, 2.1); z = 1.42 + random.choice((-1, 1)) * random.uniform(.62, .84) * math.sqrt(max(0, 1 - (x / 2.36) ** 2)); flach(n, [(x - .1, z), (x + .1, z + .015), (x, z + .04)], .092, hell(MEER, 1.25))
insel = [(math.cos(a) * 2.12 * (1 + .06 * math.sin(3 * a + 1)), 1.38 + math.sin(a) * .74 * (1 + .1 * math.sin(4 * a))) for a in (i * TAU / 26 for i in range(26))]
flach(n, insel, .12, SAND, .035)
flach(n, [(x * .93, 1.38 + (z - 1.38) * .86) for x, z in insel], .15, GR1, .03)
for i in range(34):                                    # Bäume und Berge auf dem Relief, weg vom Pfad
    a = random.uniform(0, TAU); r = math.sqrt(random.random()) * .8; x, z = math.cos(a) * 1.95 * r, 1.38 + math.sin(a) * .62 * r
    if min(math.hypot(x - a_, z - b_) for a_, b_ in ORTE) < .27: continue
    h = random.uniform(.1, .17); c = hell(random.choice((GR2, lin('2f6f3f'), lin('6fb04a'))), random.uniform(.9, 1.15))
    n.loft([n.ring((x, .16, z), h * .62, 6, 0, Y), n.ring((x, .16 + h * .5, z), h * .5, 6, .5, Y), n.ring((x, .16 + h * .9, z), h * .1, 6, 0, Y)], c, True)
for x, z, h in ((-.02, 1.0, .2), (-.2, 1.2, .24), (-1.6, 1.62, .16)): n.loft([n.ring((x, .15, z), h, 6, 0, Y), n.ring((x, .15 + h * .6, z), h * .5, 6, 0, Y)], hell(lin('8d8577'), 1), False); n.loft([n.ring((x, .15 + h * .6, z), h * .5, 6, 0, Y), n.ring((x, .15 + h, z), h * .06, 6, 0, Y)], WEISS, True)
for a, b in zip(ORTE, ORTE[1:]):                       # der Weg aus hellen Steinen
    k = 7
    for i in range(1, k): t = i / k; x = a[0] + (b[0] - a[0]) * t; z = a[1] + (b[1] - a[1]) * t + .07 * math.sin(t * math.pi * 2); n.kugel((x, .165, z), .042, 6, 4, hell(CREME, random.uniform(.92, 1.06)))
brett(n, (0, .1, 2.72), (1, 0, 0), (0, 0, 1), (3.3, .4, .06), HD); brett(n, (0, .135, 2.72), (1, 0, 0), (0, 0, 1), (3.14, .3, .03), CREME)
fertig(n, "Tafel")

# ---------------------------------------------------------------- Marken: Scheibe r .24 mit Zeichen, Mitte = Ursprung, liegt auf y = 0 auf
def marke(i, zeichnen):
    n = neu(2200 + i)
    n.loft([n.ring((0, 0, 0), .25, 14, 0, Y), n.ring((0, .05, 0), .25, 14, 0, Y), n.ring((0, .065, 0), .2, 14, 0, Y)], lambda p: hell(GOLD if p.x ** 2 + p.z ** 2 > .19 ** 2 else CREME, random.uniform(.94, 1.06)), True)
    zeichnen(n); fertig(n, "Marke%d" % i)
def m0(n):                                             # Pauke: die Musiker
    n.rohr([(0, .07, -.1), (0, .12, -.02), (0, .12, .05)], [.07, .11, .115], 10, ROT, True); n.rohr([(0, .12, .05), (0, .12, .065)], [.12, .12], 10, WEISS, True)
    for s in (-1, 1): stange(n, (s * .03, .17, .07), (s * .13, .12, .16), .012, HD, 5); n.kugel((s * .13, .12, .16), .028, 6, 4, GOLD)
def stern(n, r, y, c, x=0, z=0): flach(n, [(x + math.sin(i * TAU / 10) * (r if i % 2 == 0 else r * .45), z + math.cos(i * TAU / 10) * (r if i % 2 == 0 else r * .45)) for i in range(10)], y, c, .03)
def m1(n): stern(n, .17, .1, lin('ff9a2e'))
def m2(n): flach(n, kreis(0, 0, .155, 16), .095, lambda m: GOLD, .03); flach(n, kreis(0, 0, .06, 10), .1, ROT); flach(n, kreis(0, 0, .015, 6), .104, DUNKEL)
def m3(n):                                             # Gitarre: Straßenmusik
    flach(n, kreis(-.03, -.07, .085, 12), .1, HO, .03); flach(n, kreis(.02, .01, .06, 10), .1, HO, .03); flach(n, kreis(-.01, -.03, .028, 8), .104, DUNKEL); stange(n, (.03, .1, .03), (.12, .1, .16), .014, HD, 5)
def m4(n):                                             # Pfauenfeder
    stange(n, (-.03, .08, -.17), (0, .08, .0), .01, GR2, 5); flach(n, kreis(0, .04, .1, 12, 0, .13), .09, GR1, .02); flach(n, kreis(0, .05, .065, 10, 0, .08), .097, GOLD); flach(n, kreis(0, .055, .042, 9, 0, .05), .102, BLAU); flach(n, kreis(0, .055, .02, 7), .106, DUNKEL)
def m5(n):                                             # Rad vom Bandwagen
    n.loft([n.ring((0, .07, 0), .155, 14, 0, Y), n.ring((0, .11, 0), .155, 14, 0, Y), n.ring((0, .11, 0), .115, 14, 0, Y), n.ring((0, .07, 0), .115, 14, 0, Y)], HD, False)
    for i in range(6): a = i * TAU / 6; stange(n, (0, .09, 0), (math.cos(a) * .13, .09, math.sin(a) * .13), .014, HL, 5)
    n.kugel((0, .1, 0), .035, 7, 5, ROT)
def m6(n):                                             # Bühne mit Vorhang
    flach(n, [(-.14, -.13), (.14, -.13), (.14, -.08), (-.14, -.08)], .11, HL, .04)
    for i in range(6): x = -.125 + .05 * i; flach(n, [(x - .025, -.08), (x + .025, -.08), (x + .025, .09), (x - .025, .09)], .09 + .012 * (i % 2), (ROT, hell(ROT, .8))[i % 2])
    flach(n, [(-.15, .08), (.15, .08), (.12, .14), (-.12, .14)], .11, GOLD, .03)
for i, f in enumerate((m0, m1, m2, m3, m4, m5, m6)): marke(i, f)
n = neu(2210)                                          # noch nicht geschafft: leere Holzscheibe mit Loch
n.loft([n.ring((0, 0, 0), .24, 12, 0, Y), n.ring((0, .035, 0), .24, 12, 0, Y), n.ring((0, .04, 0), .2, 12, 0, Y)], lambda p: hell(HD, random.uniform(.9, 1.1)), True); stern(n, .1, .046, hell(HD, .6)); fertig(n, "MarkeLeer")
for name, glas in (("LampeAn", glut(FEUER)), ("LampeAus", hell(DUNKEL, 3))):   # kleine Laterne am Haken über der Marke
    n = neu(2211); stange(n, (0, 0, .0), (0, .17, .03), .014, HD, 5); n.rohr([(0, .17, .02), (0, .17, -.02)], [.02, .07], 6, HD, True, True)
    n.rohr([(0, .17, -.02), (0, .17, -.13)], [.055, .055], 6, glas); n.rohr([(0, .17, -.13), (0, .17, -.155)], [.07, .06], 6, HD, True, True); fertig(n, name)
n = neu(2213)                                          # Krone auf dem Dach: goldener Stern mit Strahlen und Noten
stange(n, (0, 0, -.05), (0, 0, .5), .05, GOLD2, 7)
for i in range(9): a = math.radians(-80 + 20 * i); d = Vector((math.sin(a), 0, math.cos(a))); n.kugel(Vector((0, 0, .62)) + d * .62, .05, 6, 4, glut(FEUER)); stange(n, Vector((0, -.03, .62)) + d * .3, Vector((0, -.03, .62)) + d * .58, .018, GOLD2, 5)
stern(n, .4, .06, GOLD, 0, .62); stern(n, .25, .08, hell(lin('ffe28a'), 1.0), 0, .62)
fertig(n, "Krone")

# ---------------------------------------------------------------- Gäste, schauen nach +Y, halten eine Laterne am Stock hoch
def lampion(n, a, b, c):
    a, b = Vector(a), Vector(b); stange(n, a, b, .016, HD, 5); m = b + Vector((0, .1, -.12)); stange(n, b, m + Vector((0, 0, .1)), .008, HD, 4)
    n.loft([n.ring(m + Vector((0, 0, z)), r, 7) for z, r in ((-.11, .05), (-.05, .1), (.04, .1), (.1, .05))], glut(c), True, True)
def gesicht(n, m, r, d=.09, s_=.03):
    for s in (-1, 1): n.kugel(Vector(m) + Vector((s * d, r, 0)), s_, 6, 4, DUNKEL)
n = neu(2220); C1, C2 = lin('a8673f'), lin('8b5233')   # Wasserschwein auf den Hinterbeinen
for s in (-1, 1): n.kugel((s * .14, .08, .06), .1, 7, 4, C2)
n.loft([n.ring((0, y, z), r, 9) for z, y, r in ((.05, 0, .22), (.3, .0, .31), (.65, .0, .27), (.85, .03, .2))], bunt(C1, C2), True)
n.loft([n.ring((0, y, z), r, 8, 0, Y) for y, z, r in ((-.16, 1.02, .14), (-.02, 1.05, .22), (.18, 1.02, .2), (.33, .98, .15))], bunt(C1, lin('b87548')), True, True); n.kugel((0, .34, 1.02), .07, 7, 4, DUNKEL)
gesicht(n, (0, 0, 1.13), .17, .13)
for s in (-1, 1): n.kugel((s * .15, -.08, 1.23), .055, 6, 4, C2)
stange(n, (.24, .05, .7), (.36, .3, .85), .06, C2, 6, .05); stange(n, (-.24, .05, .7), (-.3, .22, 1.05), .06, C2, 6, .05); lampion(n, (.36, .3, .7), (.38, .32, 1.62), FEUER); fertig(n, "Gast0")
n = neu(2221); S1, S2 = lin('8fae4c'), lin('6d5a34')   # Schildkröte mit Halstuch
for s in (-1, 1): n.kugel((s * .15, .06, .06), .1, 7, 4, S1)
n.loft([n.ring((0, y, z), r, 9) for z, y, r in ((.05, 0, .2), (.35, .03, .27), (.7, .02, .2))], lambda p: hell(CREME if p.y > .1 else S1, random.uniform(.92, 1.05)), True)
n.loft([n.ring((0, y, z), r, 8, 0, (0, -1, .15)) for y, z, r in ((-.02, .42, .36), (-.16, .44, .32), (-.28, .46, .16))], bunt(S2, lin('8a7340')), True)
n.rohr([(0, .04, .68), (0, .08, .86)], [.09, .09], 7, S1); n.kugel((0, .1, 1.0), .17, 9, 6, S1); gesicht(n, (0, .1, 1.05), .14, .08); n.rohr([(0, .05, .72), (0, .05, .78)], [.14, .12], 8, ROT, True, True)
stange(n, (-.2, .05, .6), (-.36, .3, .8), .055, S1, 6, .045); stange(n, (.2, .05, .6), (.3, .2, .95), .055, S1, 6, .045); lampion(n, (-.36, .3, .62), (-.38, .32, 1.5), lin('ff9ab0')); fertig(n, "Gast1")
n = neu(2222); F1 = lin('56b347')                      # Frosch mit Strohhut
for s in (-1, 1): n.kugel((s * .2, .1, .07), .12, 7, 4, F1)
n.loft([n.ring((0, y, z), r, 9) for z, y, r in ((.03, 0, .24), (.28, .03, .3), (.55, .02, .24), (.62, .05, .27), (.78, .04, .24), (.86, .02, .1))], lambda p: hell(CREME if p.y > .14 and p.z < .55 else F1, random.uniform(.92, 1.08)), True)
for s in (-1, 1): n.kugel((s * .14, .1, .88), .09, 7, 5, F1); n.kugel((s * .14, .16, .9), .055, 7, 4, WEISS); n.kugel((s * .14, .2, .9), .03, 5, 4, DUNKEL)
n.rohr([(0, -.03, .9), (0, -.03, .93)], [.3, .28], 10, SAND, True, True); n.rohr([(0, -.03, .92), (0, -.03, 1.06)], [.17, .13], 9, SAND, True)
stange(n, (.24, .05, .5), (.36, .28, .72), .05, F1, 6, .04); stange(n, (-.24, .05, .5), (-.32, .2, .85), .05, F1, 6, .04); lampion(n, (.36, .28, .55), (.38, .3, 1.45), lin('9fe8ff')); fertig(n, "Gast2")
n = neu(2223); H1 = lin('f1c39a')                      # Dorfbewohner mit Latzhose
for s in (-1, 1): stange(n, (s * .1, 0, 0), (s * .1, 0, .5), .085, BLAU, 7, .095); n.kugel((s * .1, .05, .04), .09, 6, 4, HD)
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((.45, .2), (.7, .23), (1.0, .2), (1.08, .1))], lambda p: hell(BLAU if p.z < .8 else GOLD, random.uniform(.92, 1.06)), True)
n.kugel((0, .01, 1.25), .18, 9, 6, H1); gesicht(n, (0, .01, 1.28), .165, .07, .025); n.kugel((0, .19, 1.23), .035, 5, 4, hell(H1, .9)); n.rohr([(0, 0, 1.32), (0, 0, 1.36)], [.27, .25], 10, ROT, True, True); n.rohr([(0, 0, 1.35), (0, 0, 1.5)], [.17, .12], 9, ROT, True)
stange(n, (-.22, .0, .98), (-.34, .25, 1.12), .055, GOLD, 6, .045); stange(n, (.22, 0, .98), (.28, .12, 1.36), .055, GOLD, 6, .045); lampion(n, (-.34, .25, .95), (-.36, .27, 1.88), lin('b6ff9a')); fertig(n, "Gast3")
n = neu(2230)                                          # Himmelslaterne, Ursprung unten
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((0, .2), (.12, .27), (.5, .33), (.7, .24), (.76, .08))], lambda p: glut(hell(lin('ffb347') if p.z < .35 else lin('ff8a3c'), random.uniform(.9, 1.1))), True, False); n.rohr([(0, 0, -.02), (0, 0, .03)], [.21, .21], 9, HD); fertig(n, "Laterne")

print("Dreiecke", {k: len(o.data.polygons) for k, o in out.items()}); print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "inselkonzert215.glb"), list(out.values()))
if len(sys.argv) > 1:
    teile = [("Tafel", EINS), ("Krone", T((0, 0, 3.27)))]
    for i, (x, z) in enumerate(ORTE): teile += [("Marke%d" % i if i < 5 else "MarkeLeer", T((x, .165, z))), ("LampeAn" if i < 5 else "LampeAus", T((x, .12, z + .4)))]
    def zeigen(t, datei, r):
        objs = []
        for name, xf in t: k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
        render_icon(os.path.join(sys.argv[1], datei), objs, 900, cam_dir=r)
        for o in objs: bpy.data.objects.remove(o)
    zeigen(teile, "ik0.png", (.15, 1.7, .15)); zeigen([("Gast%d" % i, T((i * 1.1, 0, 0))) for i in range(4)] + [("Laterne", T((4.4, 0, .3)))], "ik1.png", (.3, 1.7, .3))
