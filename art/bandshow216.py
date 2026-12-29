# Runde 216 Band-Show (bandshow.gd, bandkleid.gd, bandregen.gd): Affen mit Trommeln, Affen, die ins Publikum springen, der Waldriese hinter der Bühne,
# Boxentürme, Bühnenkleidung für die Band (auf einen Kopf mit Radius 1 gebaut), Singende Säge, Taktstock-Axt, Note, Töpfe und Holzteile, die auf dem Boden hüpfen.
# Farbe mit Alpha 0 leuchtet, Alpha .75 bewegt der Shader (shaders/bandshow.gdshader), Alpha .35 = Auge vom Riesen.
# Aufruf: python art/bandshow216.py [Ordner für Vorschau-Bilder]
from kit183 import *
FELL, FELL2, HAUT, DUNKEL = lin('6b4a35'), lin('7d583f'), lin('d8ab84'), lin('17120f')
ROT, GOLD, WEISS, STAHL, SCHW = lin('d8322c'), lin('f2b632'), lin('f4eedd'), lin('b9c0cc'), lin('1d1b22')
def arm(c): return (*c[:3], .75)


def affenkopf(n, m, kippen=0.0, offen=False):
    """m = Mitte, kippen: 0 schaut nach vorn (+Y), 1 nach oben"""
    v = Vector((0, 1 - kippen, kippen)).normalized(); o = Vector((0, -kippen, 1 - kippen)).normalized(); x = Vector((1, 0, 0)); m = Vector(m)
    q = lambda a, b, c: m + x * a + v * b + o * c
    n.kugel(m, .27, 10, 7, bunt(FELL, FELL2))
    n.klump(q(0, .16, -.07), .17, HAUT, .85, .04); n.klump(q(-.09, .19, .08), .1, HAUT, 1.0, .03); n.klump(q(.09, .19, .08), .1, HAUT, 1.0, .03)
    for s in (-1, 1):
        n.klump(q(s * .28, 0, .02), .09, HAUT, 1.0, .05); n.klump(q(s * .09, .27, .09), .05, WEISS, 1.0, .02); n.klump(q(s * .085, .31, .09), .026, DUNKEL, 1.0, .02)
    n.klump(q(0, .31, -.09), .07 if offen else .035, DUNKEL, .8, .03)
    n.rohr([q(0, -.02, .12), q(0, -.02, .24)], [.285, .22], 10, ROT); n.klump(q(0, -.02, .31), .07, WEISS, 1.0, .1)


# ---- Affe mit Trommel, sitzt. Arme: Alpha .75, Schulter bei y (Blender z) .74
n = neu(2161)
n.rohr([(0, -.02, .16), (0, 0, .4), (0, .02, .78)], [.3, .31, .2], 9, bunt(FELL, FELL2)); n.klump((0, .2, .5), .2, HAUT, 1.1, .05)
affenkopf(n, (0, .03, 1.04), offen=True)
for s in (-1, 1):
    n.rohr([(s * .2, .05, .2), (s * .48, .36, .2), (s * .36, .66, .12)], [.12, .1, .07], 6, bunt(FELL, FELL2)); n.klump((s * .34, .72, .12), .1, HAUT, .7, .08)
    n.rohr([(s * .22, .02, .76), (s * .42, .22, .62), (s * .17, .46, .7)], [.085, .075, .06], 6, arm(FELL2)); n.klump((s * .16, .49, .7), .075, arm(HAUT), .8, .08)
n.rohr([(0, .5, .02), (0, .5, .3), (0, .5, .6)], [.2, .27, .25], 10, bunt(lin('b5532c'), lin('c9683a'), a=.95, b=1.05)); n.rohr([(0, .5, .6), (0, .5, .64)], [.265, .26], 10, WEISS)
for k in range(10): n.blatt(P(k * 36, .25, .56) + Vector((0, .5, 0)), (math.sin(k * .628) * .2, math.cos(k * .628) * .2, -1), .22, .1, GOLD)
n.rohr([(0, -.24, .2), (.2, -.5, .25), (.12, -.62, .6), (-.05, -.55, .8)], [.05, .045, .04, .02], 5, FELL)
fertig(n, "Trommelaffe")
# ---- Affe im Flug und auf Händen: liegt auf dem Rücken, Bauch nach oben
n = neu(2162)
n.rohr([(0, -.34, 0), (0, 0, .03), (0, .34, .02)], [.2, .27, .18], 9, bunt(FELL, FELL2)); n.klump((0, .02, .2), .2, HAUT, .7, .05); affenkopf(n, (0, .52, .1), 1.0, True)
for s in (-1, 1):
    n.rohr([(s * .16, .24, .05), (s * .5, .42, .14), (s * .78, .66, .34)], [.085, .07, .055], 6, arm(FELL2)); n.klump((s * .82, .7, .37), .09, arm(HAUT), .8, .08)
    n.rohr([(s * .12, -.3, .03), (s * .34, -.62, .16), (s * .42, -.92, .06)], [.1, .085, .06], 6, arm(FELL)); n.klump((s * .43, -.98, .1), .1, arm(HAUT), .8, .08)
fertig(n, "Springaffe")

# ---- Waldriese: Kopf und Schultern, 5 m breit. Augen: Alpha 0 (Glut) und .35 (Pupille), Mitte auf Höhe 2.5
n = neu(2163); RI, RI2, MOOS, MOOS2 = lin('5c4632'), lin('6f5439'), lin('4f8a34'), lin('78b144')
n.rohr([(0, -.4, -1.6), (0, -.3, -.4), (0, -.2, .4)], [4.2, 3.6, 1.5], 13, lambda *_: hell(random.choice((RI, RI2, MOOS)), random.uniform(.85, 1.1)))
n.rohr([(0, 0, .2), (0, .1, 1.2), (0, .1, 2.6), (0, 0, 3.7), (0, -.1, 4.2)], [1.5, 2.1, 2.25, 1.9, 1.1], 13, bunt(RI, RI2, a=.85, b=1.15))
for w in range(0, 360, 24):
    r = random.uniform(1.3, 1.9); n.klump(P(w, r, random.uniform(3.7, 4.2)), random.uniform(.55, .85), bunt(MOOS, MOOS2), .75, .18)
n.klump((0, 0, 4.4), 1.3, bunt(MOOS, MOOS2), .6, .15)
for s in (-1, 1):
    n.kugel((s * .92, 1.86, 2.5), .56, 10, 7, glut(lin('ffd23c'), 1.0)); n.klump((s * .88, 2.36, 2.48), .2, (*DUNKEL, .35), 1.15, .03)
    brett(n, (s * .95, 2.2, 3.22), (1, 0, -s * .28), (0, 1, 0), (1.5, .7, .42), RI)   # Brauen
    n.klump((s * 1.0, 2.35, 3.45), .35, bunt(MOOS, MOOS2), .6, .2)
    n.rohr([(s * 1.4, -.2, 3.7), (s * 2.3, -.3, 4.9), (s * 2.5, -.3, 6.1)], [.3, .22, .08], 7, bunt(RI2)); n.rohr([(s * 2.15, -.3, 4.75), (s * 3.3, -.2, 5.3), (s * 3.7, -.2, 6.0)], [.19, .14, .05], 6, bunt(RI2))
    n.rohr([(s * 2.42, -.3, 5.3), (s * 1.8, -.2, 6.2)], [.13, .05], 5, bunt(RI2))
    for p in ((2.5, 6.1), (3.7, 6.0), (1.8, 6.2), (3.2, 5.35)):
        for k in range(3): n.blatt((s * p[0], -.25, p[1]), (random.uniform(-1, 1), random.uniform(-.5, .8), random.uniform(.2, 1)), .75, .42, MOOS2 if k else MOOS)
n.klump((0, 2.35, 1.95), .5, bunt(RI2), .85, .12)   # Nase
n.rohr([(-1.1, 1.95, 1.25), (-.5, 2.12, 1.02), (.5, 2.12, 1.02), (1.1, 1.95, 1.25)], [.1, .2, .2, .1], 7, DUNKEL)
for x in (-.55, .1, .5): brett(n, (x, 2.2, 1.12), (1, 0, 0), (0, 1, 0), (.26, .2, .24), WEISS)
for x, z, r in ((-2.4, .5, .5), (2.7, .3, .6), (-3.0, -.3, .4)): n.rohr([(x, .9, z - .4), (x, .9, z)], [.12, .1], 6, WEISS); n.kugel((x, .9, z), r * .8, 9, 4, bunt(ROT, a=.95), .45, 1.0, .8)
fertig(n, "Riese")
# seine Hand: Zeigefinger und kleiner Finger oben. Ursprung am Handgelenk
n = neu(2164)
n.rohr([(0, 0, -3.4), (0, 0, -1.2), (0, 0, .1)], [.62, .5, .42], 9, bunt(RI, RI2, MOOS)); brett(n, (0, 0, .75), (1, 0, 0), (0, 1, 0), (1.5, .7, 1.2), RI2)
for x, l in ((-.58, 1.5), (.58, 1.25)): n.rohr([(x, 0, 1.2), (x * 1.12, .05, 1.2 + l * .55), (x * 1.18, .1, 1.2 + l)], [.23, .2, .12], 7, bunt(RI, RI2))
for x in (-.2, .2): n.rohr([(x, .1, 1.3), (x, .48, 1.35), (x, .52, .9)], [.21, .21, .16], 6, bunt(RI, RI2))
n.rohr([(.8, .1, .5), (.55, .55, .8), (-.1, .62, .95)], [.23, .2, .15], 6, bunt(RI)); n.klump((0, -.25, .1), .55, bunt(MOOS, MOOS2), .7, .2)
fertig(n, "RiesenHand")

# ---- Boxenturm 1.3 breit, 2.5 hoch. Lautsprecher: Alpha .75, pumpt nach vorn
n = neu(2165)
for z in (.55, 1.6):
    brett(n, (0, 0, z), (1, 0, 0), (0, 1, 0), (1.3, .75, 1.02), SCHW)
    for x in (-.33, .33):
        for y in (-.24, .24):
            m = Vector((x, .385, z + y)); n.loft([n.ring(m + Vector((0, a, 0)), r, 10, 0, Vector((0, 1, 0))) for r, a in ((.225, 0), (.2, .035), (.17, .01))], STAHL, False)
            n.loft([n.ring(m + Vector((0, a, 0)), r, 10, 0, Vector((0, 1, 0))) for r, a in ((.18, .02), (.09, -.02), (.05, .03))], arm(lin('4a4650')), True)
    for x in (-.62, .62): brett(n, (x, .39, z), (1, 0, 0), (0, 1, 0), (.07, .05, 1.0), GOLD)
brett(n, (0, .02, 2.3), (1, 0, 0), (0, 1, 0), (1.24, .6, .36), SCHW); brett(n, (0, .33, 2.3), (1, 0, 0), (0, 1, 0), (1.1, .03, .2), GOLD)
for k in range(6): n.klump((-.42 + k * .13, .36, 2.3), .036, SCHW, 1.0, .02)
n.klump((.44, .37, 2.3), .05, glut(lin('ff4030')), 1.0, .02)
fertig(n, "Boxenturm")

# ---- Köpfe der Band, Radius 1, vorne +Y
def brille(n, c, zack=False):
    for s in (-1, 1):
        if zack: n.loft([[Vector((s * .42 + a, y, .16 + b)) for a, b in ((-.36, .22), (.36, .3 if s > 0 else .2), (.26, -.2), (-.2, -.22))] for y in (.92, 1.1)], c, True)
        else: n.loft([n.ring((s * .42, y, .14), r, 10, 0, Vector((0, 1, 0))) for y, r in ((.92, .36), (1.08, .36), (1.12, .29))], c, True)
        n.rohr([(s * .72, .95, .2), (s * 1.02, .25, .2)], [.05, .05], 5, c)
        n.blatt((s * .42 - .16, 1.13, .24), (1, 0, .35), .26, .08, WEISS)
    n.rohr([(-.12, 1.0, .2), (.12, 1.0, .2)], [.06, .06], 5, c)
def kopfband(n, c, z=.55, r=1.0, b=.26): n.loft([n.ring((0, 0, z + d), r + e, 14) for d, e in ((-b / 2, .02), (b / 2, -.05))], c, False)
def strubbel(n, cs, lang, k=16, von=70, oben=.7):
    for i in range(k):
        w = von + (360 - 2 * von) * i / (k - 1); d = P(w, 1); n.rohr([P(w, .72, oben), P(w, 1.12, oben - .35), P(w + random.uniform(-6, 6), 1.12, oben - .35 - lang * random.uniform(.8, 1.1))], [.26, .22, .05], 5, hell(random.choice(cs), random.uniform(.85, 1.15)))
n = neu(2170); brille(n, SCHW); kopfband(n, ROT, .62)   # Rock: Sonnenbrille, rotes Band mit Zipfeln
for a in (-.25, .2): n.blatt((a, -.98, .62), (a * 2, -.6, -1), .9, .3, ROT)
for k in range(5): n.klump(P(-50 + k * 25, 1.03, .62), .07, WEISS, 1.0, .1)
fertig(n, "Kopf0")
n = neu(2171)   # Metal: roter Kamm und Nietenband
for k in range(9):
    a = math.radians(2 + k * 16); m = Vector((0, math.cos(a + .5) * .82, math.sin(a + .5) * .82 + .05)); n.rohr([m, m * 1.35 + Vector((0, -.05, 0)), m * (1.8 if 1 < k < 7 else 1.55) + Vector((0, -.12, 0))], [.17, .16, .02], 5, hell(random.choice((ROT, lin('ff5a24'))), random.uniform(.9, 1.15)))
kopfband(n, SCHW, .5, 1.02, .3)
for k in range(12): n.rohr([P(k * 30, .98, .5), P(k * 30, 1.28, .5)], [.09, .01], 5, STAHL)
fertig(n, "Kopf1")
n = neu(2172); strubbel(n, (lin('c79a4a'), lin('e0bb68')), .95)   # Grunge: Strickmütze, lange Strähnen
n.loft([n.ring((0, -.03 - k * .05, z), r, 12) for k, (z, r) in enumerate(((.42, 1.06), (.62, 1.1), (.95, .92), (1.25, .55), (1.38, .1)))], lambda *_: hell(random.choice((lin('4c6b4a'), lin('5a7c55'))), random.uniform(.9, 1.1)), True); n.loft([n.ring((0, 0, z), 1.13, 12) for z in (.38, .62)], lin('34502f'), False)
fertig(n, "Kopf2")
n = neu(2173); brille(n, ROT, True)   # Nu Metal: Kappe verkehrt herum, zackige Brille, kurze Zöpfe
n.loft([n.ring((0, 0, z), r, 14) for z, r in ((.5, 1.05), (.85, .95), (1.12, .6), (1.2, .08))], bunt(ROT, a=.92), True); n.loft([[Vector((math.sin(a) * r, -math.cos(a) * r, .52 + d)) for a in [math.radians(x) for x in range(-50, 51, 20)]] + [] for r, d in ((1.0, .02), (1.65, -.12))], ROT, False)
n.loft([[Vector((math.sin(a) * r, -math.cos(a) * r, .47 + d)) for a in [math.radians(x) for x in range(50, -51, -20)]] for r, d in ((1.0, .02), (1.65, -.12))], SCHW, False)
for w in (95, 120, 145, 215, 240, 265): n.rohr([P(w, 1.0, .4), P(w, 1.15, -.1), P(w, 1.12, -.7)], [.12, .11, .04], 5, SCHW); n.klump(P(w, 1.12, -.72), .09, GOLD, 1.0, .05)
fertig(n, "Kopf3")
n = neu(2174); brille(n, GOLD); strubbel(n, (SCHW, lin('3a2c55')), 1.0, 14)   # Goldene Nieten: Belohnung
kopfband(n, SCHW, .62, 1.05, .36)
for k in range(12): n.rohr([P(k * 30, 1.0, .62), P(k * 30, 1.42, .7)], [.1, .01], 5, GOLD)
fertig(n, "Kopf4")

# ---- Singende Säge: sitzt vor dem Bauch (Ursprung Füße der Figur). Blatt gebogen, Griff unten, Bogen quer
n = neu(2180); q = []
for i in range(11):
    t = i / 10; w = t * 1.5; q.append((Vector((-.18 + math.sin(w * 1.2) * .3 - t * .12, .5, .62 + t * 1.05)), .17 - .09 * t))
for (a, ra), (b, rb) in zip(q, q[1:]):
    for y, c in ((.01, STAHL), (-.01, hell(STAHL, .8))):
        d = Vector((0, y, 0)); e = [a + d - Vector((ra, 0, 0)), a + d + Vector((ra, 0, 0)), b + d + Vector((rb, 0, 0)), b + d - Vector((rb, 0, 0))]
        n.viereck(*(e if y < 0 else e[::-1]), c)
    m = (a + b) / 2 - Vector(((ra + rb) / 2, 0, 0)); n.tri(m + Vector((0, 0, .045)), m + Vector((-.05, 0, 0)), m - Vector((0, 0, .045)), hell(STAHL, 1.1)); n.tri(m - Vector((0, 0, .045)), m + Vector((-.05, 0, 0)), m + Vector((0, 0, .045)), STAHL)
brett(n, (-.2, .5, .52), (1, 0, .2), (0, 1, 0), (.4, .09, .3), lin('a8522a')); brett(n, (-.2, .5, .52), (1, 0, .2), (0, 1, 0), (.18, .11, .1), lin('5e2a16'))
fertig(n, "Saege")
n = neu(2181); n.rohr([(-.55, 0, 0), (0, 0, .1), (.55, 0, 0)], [.02, .025, .02], 6, lin('7a3d1e')); n.rohr([(-.55, 0, -.015), (.55, 0, -.015)], [.012, .012], 5, WEISS); brett(n, (.55, 0, 0), (1, 0, 0), (0, 1, 0), (.12, .05, .08), GOLD)
fertig(n, "Bogen")
# ---- Taktstock: kleine Axt mit Schleife, Ursprung am Griff
n = neu(2182); n.rohr([(0, 0, -.12), (0, 0, .62)], [.035, .028], 7, lin('b5793f')); brett(n, (.09, 0, .55), (1, 0, 0), (0, 1, 0), (.26, .05, .2), STAHL, 1.25); brett(n, (.23, 0, .55), (1, 0, 0), (0, 1, 0), (.04, .03, .28), WEISS)
for s in (-1, 1): n.blatt((0, .04, .1), (s, .2, .4), .2, .12, ROT); n.blatt((0, .04, .1), (s * .4, .2, -1), .26, .07, ROT)
fertig(n, "Taktaxt")
# ---- Note (leuchtet), Topf, Holzteil
n = neu(2183); C = glut(WEISS); n.klump((-.1, 0, 0), .13, C, .75, .02); n.klump((.24, 0, .07), .13, C, .75, .02); brett(n, (.0, 0, .26), (1, 0, 0), (0, 1, 0), (.045, .05, .55), C); brett(n, (.34, 0, .33), (1, 0, 0), (0, 1, 0), (.045, .05, .55), C); brett(n, (.17, 0, .56), (1, 0, .2), (0, 1, 0), (.39, .06, .13), C)
fertig(n, "Note")
n = neu(2184); n.loft([n.ring((0, 0, z), r, 11) for z, r in ((0, .3), (.12, .38), (.42, .4), (.46, .44))], bunt(lin('8c95a4'), a=.9), False, True); n.loft([n.ring((0, 0, z), r, 11) for z, r in ((.46, .44), (.44, .37), (.3, .36))], lin('5c6472'), False); n.loft([n.ring((0, 0, .32), .36, 11)], (*lin('5fb4e8'), .75), True)
for s in (-1, 1): n.rohr([(s * .4, 0, .3), (s * .54, 0, .36), (s * .4, 0, .42)], [.03, .035, .03], 5, SCHW)
fertig(n, "Topf")
n = neu(2185); n.klump((0, 0, .05), .09, lin('c98a4b'), .7, .3); fertig(n, "Span")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "bandshow216.glb"), list(out.values()))
for name, teil in [("bk_%d" % k, "Kopf%d" % k) for k in range(5)] + [("bi_saege", "Saege"), ("bi_taktaxt", "Taktaxt"), ("bi_frage", "Trommelaffe")]:   # Bilder für das Fenster
    p = os.path.join(D, "..", "icons", name + ".png"); render_icon(p, [out[teil]], 256, cam_dir=(.5, 1.6, .35))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]).convert('RGBA'); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
if len(sys.argv) > 1:
    for namen, bild in ((["Trommelaffe", "Springaffe", "Boxenturm", "Topf"], "a"), (["Kopf0", "Kopf1", "Kopf2", "Kopf3", "Kopf4"], "b"), (["Riese", "RiesenHand"], "c"), (["Saege", "Bogen", "Taktaxt", "Note"], "d")):
        objs = []; x = 0
        for k in namen:
            o = out[k].copy(); bpy.context.scene.collection.objects.link(o); b = [c[0] for c in o.bound_box]; o.location.x = -(x + max(b)); x += max(b) - min(b) + .3; objs.append(o); bpy.context.view_layer.update()
        render_icon(os.path.join(sys.argv[1], "show_%s.png" % bild), objs, 700, cam_dir=(.3, 1.6, .35))
