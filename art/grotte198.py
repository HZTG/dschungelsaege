# Runde 196, Punkt 162: die geheimen Grotten hinter den Wasserfällen. Zwei Räume mit eigenem Gesicht, beide mit versunkenem Teich,
# Glühwürmchen-Fäden an der Decke und fünf Klangdingen am Ufer. 0 = Lichterbaum (Türkis), 1 = Kristallorgel (Violett).
# Alpha 0 = leuchtet, 0.8 = Fels mit Platten, Rissen und Moos (malt shaders/grotte198.gdshader). Aufruf: python art/grotte198.py [Vorschau-Ordner] -> models/grotte198.glb
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *
R0 = 12.4


def schale(k):
    """Boden mit Teichmulde und Insel, Wand mit Felsbändern, Decke mit Loch"""
    n = neu(40 + k); N = 40
    dunkel, mitte, hoch, moos, sand = ((lin("2b4a55"), lin("3f6b72"), lin("243a52"), lin("4f9a5c"), lin("8f8a6e")), (lin("4a3563"), lin("6b4b85"), lin("33284f"), lin("8c5aa0"), lin("8a7590")))[k]
    zack = [random.uniform(-.55, .45) for _ in range(N)]
    def ring(r, h, z=0.0, rau=0.0):
        return [Vector((math.sin(i / N * TAU) * (r + zack[i] * z), math.cos(i / N * TAU) * (r + zack[i] * z), h + random.uniform(-rau, rau))) for i in range(N)]
    boden = [ring(.02, .5), ring(1.1, .46, .1, .05), ring(1.75, .12, .25, .04), ring(2.3, -.42, .3), ring(3.9, -.45, .3), ring(4.9, -.12, .5, .03), ring(5.7, .02, .5, .02), ring(7.6, .03, 0, .03), ring(9.6, .05, 0, .04), ring(11.3, .16, 1.0, .08)]
    fb = [moos, moos, sand, hell(sand, .7), hell(sand, .8), sand, mitte, mitte, mitte]
    for a, b, c in zip(boden, boden[1:], fb):
        for i in range(N):
            j = (i + 1) % N; fels = c is mitte
            if fels: random.random()  # hier wurde früher je Viereck gewürfelt: so bleibt jede Ecke (und damit die Lauffläche) an ihrem Platz
            v = random.uniform(.88, 1.1); n.viereck(a[i], b[i], b[j], a[j], (*c, .8) if fels else hell(c, v))
    wand = [boden[-1], ring(R0 + .1, .9, 1.4, .15), ring(R0 - .1, 2.0, 1.3, .2), ring(R0 + .35, 2.7, 1.2, .2), ring(R0 - .5, 3.9, 1.5, .25), ring(R0 - .9, 4.6, 1.2, .25), ring(R0 - 2.6, 6.1, 1.3, .3), ring(R0 - 5.2, 7.5, 1.1, .3), ring(R0 - 8.0, 8.4, .8, .25), ring(2.2, 8.9, .5, .1), ring(1.9, 11.5, .3)]
    fw = [hell(mitte, .85), dunkel, hell(mitte, 1.15), dunkel, hell(mitte, 1.05), hoch, hell(hoch, .95), hoch, dunkel, hell(mitte, 1.3)]
    for a, b, c in zip(wand, wand[1:], fw):
        for i in range(N):
            j = (i + 1) % N; unten = a[i].z < 1.2
            if unten: random.random()
            v = hell(c, random.uniform(.84, 1.14)); n.viereck(a[i], b[i], b[j], a[j], (*v, .8) if unten else v)
    n.loft([ring(2.0, 11.4)], glut(lin("fff2c8")), True)  # Tageslicht oben im Schacht
    for _ in range(46):  # Tropfsteine an der Decke, nie über dem Licht
        w = random.uniform(0, 360); r = random.uniform(3.4, 10.6); h = 8.7 - 3.6 * (r / 11) ** 2.2
        l = random.uniform(.5, 1.7); n.rohr([P(w, r, h + .5), P(w, r, h - l * .5), P(w, r, h - l)], [random.uniform(.2, .42), .14, .015], 6, hell(random.choice((dunkel, mitte, hoch)), random.uniform(.9, 1.2)))
    for w in range(18, 345, 11):  # Fuß der Wand: Stalagmiten und Brocken, vorn beim Ausgang bleibt frei
        if 158 < w < 202: continue
        r = random.uniform(10.5, 11.3); g = random.uniform(.5, 1.0)
        if random.random() < .5: n.rohr([P(w, r, 0), P(w + 1, r, g * .9), P(w, r, g * 2.0)], [.42 * g + .12, .24 * g, .02], 6, hell(mitte, random.uniform(.8, 1.2)))
        else: n.klump(P(w, r, .2), .7 * g, hell(random.choice((mitte, sand)), random.uniform(.75, 1.0)), .8)
    for i in range(34):  # runde Ufersteine
        w = i / 34 * 360 + random.uniform(-3, 3)
        n.klump(P(w, random.uniform(5.0, 5.35), .03), random.uniform(.16, .36), hell(sand, random.uniform(.75, 1.25)), .62)
    for i in range(16):
        n.klump(P(random.uniform(0, 360), random.uniform(1.9, 4.4), -.42), random.uniform(.1, .22), hell(sand, random.uniform(.7, 1.1)), .6)
    fertig(n, "GSchale%d" % k)


def boden(k):
    """Kleinkram auf dem Fels, nur fürs Auge (wassergrotte.gd: keine Kollision): flache Platten, Kiesel, Moospolster. Der Weg vom Ausgang bleibt frei."""
    n = neu(170 + k); stein, moos = ((lin("3f6b72"), lin("4f9a5c")), (lin("6b4b85"), lin("8c5aa0")))[k]
    def platz(a, b):
        while True:
            w = random.uniform(0, 360); r = random.uniform(a, b)
            if not (156 < w < 204): return w, r
    for _ in range(26):
        w, r = platz(5.9, 10.6); g = random.uniform(.3, .75); ecken = random.randint(5, 7); d = random.random() * TAU; f = [random.uniform(.72, 1.1) for _ in range(ecken)]; m = P(w, r, 0)
        n.loft([[m + Vector((math.cos(i / ecken * TAU + d) * g * f[i] * v, math.sin(i / ecken * TAU + d) * g * f[i] * v, h)) for i in range(ecken)] for v, h in ((1.0, -.02), (.9, .085 + .03 * g))], hell(stein, random.uniform(.85, 1.3)))
    for _ in range(9):
        w, r = platz(6.0, 10.4)
        for _ in range(random.randint(3, 6)): n.klump(P(w, r, .05) + Vector((random.uniform(-.4, .4), random.uniform(-.4, .4), 0)), random.uniform(.05, .13), hell(stein, random.uniform(.8, 1.5)), .7)
    for _ in range(16):
        w, r = platz(5.8, 10.8)
        for _ in range(random.randint(2, 4)): n.klump(P(w, r, .03) + Vector((random.uniform(-.35, .35), random.uniform(-.35, .35), 0)), random.uniform(.14, .32), hell(moos, random.uniform(.6, 1.05)), .4)
    fertig(n, "GBoden%d" % k)


def faeden(k):
    """Glühwürmchen-Fäden: dünne Schnüre mit leuchtenden Tropfen, drei Gruppen, die nacheinander aufleuchten"""
    f = ((lin("7ffce0"), lin("9fe8ff"), lin("d8ffc0")), (lin("e4a0ff"), lin("ffb6dd"), lin("a8b8ff")))[k]
    for g in range(3):
        n = neu(60 + k * 5 + g)
        for _ in range(46):
            w = random.uniform(0, 360); r = random.uniform(2.7, 10.4); h = 8.75 - 3.6 * (r / 11) ** 2.2; l = random.uniform(.5, 2.1) * (1.0 if r < 8 else .6)
            p = P(w, r, h); c = f[g]
            n.tri(p + Vector((-.006, 0, .2)), p + Vector((.006, 0, .2)), p + Vector((0, 0, -l)), hell(c, .45))
            for i in range(int(l / .2)):
                q = p + Vector((random.uniform(-.01, .01), 0, -.1 - i * .2)); s = .02 + .012 * (i % 3 == 0)
                n.rohr([q + Vector((0, 0, s * 1.6)), q, q - Vector((0, 0, s * 1.6))], [.001, s, .001], 3, glut(c, random.uniform(.7, 1.1)), False)
        fertig(n, "GFaeden%d%d" % (k, g))


def lichterbaum():
    n = neu(80); RI = lin("e8f0e4"); RD = lin("a9bdb8")
    st = [(0, 0, .3), (.12, .05, 1.0), (-.1, .1, 1.8), (.1, 0, 2.6), (.05, -.05, 3.1)]
    n.rohr(st, [.42, .28, .24, .2, .13], 9, bunt(RI, RD))
    for i in range(7): n.rohr([(0, 0, .55), P(i * 51 + 8, .6, .5), P(i * 51 + 14, 1.05, .32)], [.16, .1, .03], 5, bunt(RI, RD))
    for i in range(11):
        w = i * 360 / 11 + random.uniform(-9, 9); h = 2.2 + (i % 3) * .42; r = random.uniform(1.5, 2.2)
        a = [Vector((0, 0, h)), P(w, r * .5, h + .75), P(w, r, h + .72)]
        n.rohr(a, [.1, .06, .025], 5, bunt(RI, RD))
        for t in range(7):  # hängende Lichterzweige
            q = a[1].lerp(a[2], t / 6) + Vector((random.uniform(-.12, .12), random.uniform(-.12, .12), 0)); l = random.uniform(.9, 1.9)
            n.tri(q + Vector((-.01, 0, 0)), q + Vector((.01, 0, 0)), q - Vector((0, 0, l)), RD)
            for s in range(int(l / .24)):
                c = random.choice((lin("9ffff0"), lin("fff4b0"), lin("c8ffd8")))
                m = q - Vector((0, 0, .1 + s * .24)); d = P(random.uniform(0, 360), .1)
                n.blatt(m, d - Vector((0, 0, .08)), .17, .09, glut(c, random.uniform(.55, 1.0)))
    for i in range(16): n.klump(P(random.uniform(0, 360), random.uniform(.5, 1.5), .45), random.uniform(.12, .3), hell(lin("5fb06a"), random.uniform(.85, 1.2)), .5)
    fertig(n, "GMitte0")


def orgel():
    n = neu(90); A = lin("9a5fd0"); B = lin("d7a5ff"); GR = lin("5a4a6a")
    for i in range(12): n.klump(P(i * 30, random.uniform(.8, 1.4), .3), random.uniform(.35, .55), hell(GR, random.uniform(.85, 1.2)), .7)
    for i in range(9):  # Orgelpfeifen, in der Mitte am höchsten
        x = (i - 4) * .3; h = 3.6 - abs(i - 4) * .42 + (i % 2) * .18
        kristall(n, (x, -.12 * abs(i - 4) * .5, .3), (x * .06, -.03, 1), h, .17, glut(hell((A, lin("c070d8"), lin("7a78e0"))[i % 3], 1.0)) if i % 2 else hell(B, .95), glut(lin("ffd9ff")) if i % 2 else None, 6)
    for i in range(22): kristall(n, P(random.uniform(0, 360), random.uniform(.7, 1.4), .35), (P(random.uniform(0, 360), .6, 0) + Vector((0, 0, 1))), random.uniform(.35, .9), random.uniform(.07, .13), random.choice((A, B, glut(lin("e8b0ff")))), None, 5)
    fertig(n, "GMitte1")


def ton(k):
    if k == 0:  # Glockenblüte auf gebogenem Stiel, Blüte hängt vorn über
        n = neu(100); ST = lin("4fa86a"); BL = lin("58c8e8"); BH = lin("b8f4ff")
        n.rohr([(0, 0, 0), (.02, -.12, .7), (0, -.05, 1.35), (0, .2, 1.62), (0, .42, 1.5)], [.075, .06, .05, .04, .03], 6, ST)
        for w in (40, 130, 220, 300): n.blatt((0, 0, .05), P(w, 1, .75), .75, .22, hell(ST, random.uniform(.85, 1.2)), haengt=.6, teile=2)
        m = Vector((0, .42, 1.52)); rr = [(.05, .02), (.17, -.08), (.23, -.28), (.27, -.42), (.38, -.56)]
        ringe = [[m + Vector((math.cos(i / 10 * TAU) * r * (1.12 if j == 4 and i % 2 else 1), math.sin(i / 10 * TAU) * r * (1.12 if j == 4 and i % 2 else 1), z - (.06 if j == 4 and i % 2 else 0))) for i in range(10)] for j, (r, z) in enumerate(rr)]
        n.loft(ringe[:3], bunt(BL), False); n.loft(ringe[2:], glut(BH, .85), False)
        n.kugel(m + Vector((0, 0, -.42)), .09, 7, 4, glut(lin("fff0a0")))
    else:  # Klangkristall in einem Steinring
        n = neu(101)
        for i in range(8): n.klump(P(i * 45, .36, .08), random.uniform(.14, .2), hell(lin("6a5a7c"), random.uniform(.85, 1.2)), .7)
        kristall(n, (0, 0, 0), (0, 0, 1), 1.75, .24, lin("b27ae8"), glut(lin("ffd0ff")), 6)
        for w, l in ((60, .7), (190, .85), (300, .55)): kristall(n, P(w, .2, 0), P(w, .4, 1), l, .11, glut(lin("d890ff"), .8), None, 5)
    fertig(n, "GTon%d" % k)


def rest():
    n = neu(110); GR = lin("7c8a86")  # Hörstein: große Schnecke aus Stein, die Rille leuchtet
    n.klump((0, 0, .1), .62, hell(GR, .8), .5)
    pf = []; ra = []
    for i in range(30):
        w = i / 29 * TAU * 2.2; r = .52 * (1 - i / 34); pf.append(Vector((math.cos(w) * r, .02 + i * .006, .85 + math.sin(w) * r))); ra.append(.17 * (1 - i / 40))
    n.rohr(pf, ra, 6, bunt(GR, lin("93a19a")))
    n.rohr([p + Vector((0, ra[i] * .82, 0)) for i, p in enumerate(pf)], [.035] * 30, 4, glut(lin("ffe9a0")))
    fertig(n, "GHoeren")
    for k, (a, b) in enumerate(((lin("5ff0d8"), lin("fff0c8")), (lin("ff9ad8"), lin("f4dcff")))):  # Leuchtpilze
        n = neu(120 + k)
        for i in range(8):
            p = P(random.uniform(0, 360), random.uniform(.0, .6), 0); h = random.uniform(.18, .75); r = h * random.uniform(.38, .55); q = p + Vector((random.uniform(-.08, .08), random.uniform(-.08, .08), h))
            n.rohr([p, (p + q) / 2 + Vector((.02, 0, 0)), q], [.045, .035, .035], 5, b)
            n.loft([n.ring(q + Vector((0, 0, z * r)), r * f, 9) for f, z in ((.5, -.08), (1.0, 0), (.86, .28), (.5, .5), (.05, .6))], glut(a, random.uniform(.6, .95)), False)
        fertig(n, "GPilze%d" % k)
        n = neu(130 + k)
        for i in range(9): kristall(n, P(random.uniform(0, 360), random.uniform(0, .5), 0), P(random.uniform(0, 360), .5, 1), random.uniform(.5, 1.7), random.uniform(.1, .22), (lin("4fb8c8"), lin("a064d8"))[k] if i % 2 else glut((lin("8ff4ff"), lin("ffb0f0"))[k], .75), None, 6)
        fertig(n, "GKristall%d" % k)
    n = neu(140); RO = lin("ffd6da"); KI = lin("f05a6e"); AU = lin("2a2030")  # Olm: rosa Wassertier mit Kiemenfedern (Kopf nach vorn)
    n.rohr([(0, .5, .03), (0, .36, .05), (0, .12, .05), (0, -.25, .04), (0, -.62, .03), (0, -1.0, .02)], [.1, .19, .13, .15, .1, .02], 8, bunt(RO, a=.95, b=1.05), True, True)
    for s in (-1, 1):
        for i, w in enumerate((.5, .9, 1.3)): n.blatt((s * .15, .3, .1), (s, -.45 + i * .1, w * .7), .3, .1, glut(KI, .8))
        n.kugel((s * .1, .47, .14), .032, 6, 4, AU); n.blatt((s * .12, .05, 0), (s, .4, -.1), .2, .06, RO); n.blatt((s * .11, -.32, 0), (s, -.3, -.1), .18, .06, RO)
    n.tri((0, -.3, .16), (0, -1.05, .1), (0, -.75, .24), glut(KI, .6))
    fertig(n, "GOlm")
    n = neu(150)  # Seerose
    for i in range(3):
        m = P(i * 120 + 20, .38, 0); n.loft([[m + P(a * 32 + 20, .34) for a in range(11)]], hell(lin("4fa86a"), .85 + .12 * i), True)
    for i in range(12): n.blatt((0, 0, .02), P(i * 30, 1, .5 if i % 2 else 1.3), .26, .12, glut((lin("ffd8f0"), lin("fff4d0"))[i % 2], .8))
    fertig(n, "GRose")


def linie(n, pts, c, r=.05):
    n.rohr(pts, [r] * len(pts), 5, c)


def bild(k):
    """Leuchtende Wandmalerei (Linien vor der Wand, Ebene x/z): 0 = Wasserschweine im Reigen, 1 = Zwerge mit Laterne"""
    n = neu(160 + k); c = (glut(lin("ffe28a")), glut(lin("ffd0f0")))[k]; v = lambda x, z: Vector((x, 0, z))
    kreis = lambda x, z, r, m=12: [v(x + math.cos(i / m * TAU) * r, z + math.sin(i / m * TAU) * r) for i in range(m + 1)]
    if k == 0:
        linie(n, kreis(0, 1.55, .34), c); [linie(n, [v(math.cos(a) * .46, 1.55 + math.sin(a) * .46), v(math.cos(a) * .68, 1.55 + math.sin(a) * .68)], c) for a in (i / 9 * TAU for i in range(9))]
        for x, s in ((-1.9, 1), (1.9, -1), (-.62, 1), (.62, -1)):
            z = .1 + (.32 if abs(x) < 1 else 0)
            linie(n, [v(x - s * .45, z + .25), v(x - s * .42, z + .58), v(x + s * .1, z + .66), v(x + s * .2, z + .82), v(x + s * .52, z + .8), v(x + s * .55, z + .58), v(x + s * .3, z + .5), v(x + s * .25, z + .25), v(x - s * .45, z + .25)], c)
            linie(n, [v(x - s * .35, z + .25), v(x - s * .45, z)], c); linie(n, [v(x + s * .18, z + .25), v(x + s * .34, z + .04)], c)
    else:
        for i in range(4):
            x = -1.8 + i * 1.2; z = .1 + .12 * i
            linie(n, kreis(x, z + .62, .17), c); linie(n, [v(x - .2, z + .74), v(x, z + 1.18), v(x + .2, z + .74)], c)
            linie(n, [v(x - .22, z + .1), v(x - .17, z + .45), v(x + .17, z + .45), v(x + .22, z + .1), v(x - .22, z + .1)], c)
            linie(n, [v(x + .17, z + .4), v(x + .5, z + .5)], c); linie(n, kreis(x + .55, z + .34, .1, 6), glut(lin("fff2a8")))
        linie(n, [v(-2.3, 1.9), v(-1.2, 2.25), v(0, 2.35), v(1.2, 2.25), v(2.3, 1.9)], c)
    fertig(n, "GBild%d" % k)


for k in (0, 1): schale(k); faeden(k); ton(k); bild(k); boden(k)
lichterbaum(); orgel(); rest()
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "grotte198.glb"), list(out.values()))
if len(sys.argv) > 1:
    for name, o in out.items():
        if "Schale" in name or "Faeden" in name: continue
        render_icon(os.path.join(sys.argv[1], name + ".png"), [o], 420, cam_dir=(.6, 1.6, .5))
