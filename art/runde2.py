# Neue Runde: "Der Dschungel erinnert sich". Altes Lager, Affen-Museum, Baum der euch kennt und die Dinge der fünf Jahre
# -> models/runde2.glb, icons/eck_<art>.png. Baukasten aus art/runden.py. Maße stehen auch in runde_erinnern.gd und runde_jahr.gd.
# Aufruf: python art/runde2.py [--nurmodell] [--vorschau Ordner]
import os
_kopf = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "runden.py")).read().split("# ================================================================ 1 Kaugummi")[0].replace("__file__", "%r" % os.path.abspath(__file__))
exec(_kopf)
SONNE = lin('f6c945'); GRUEN = lin('6fae3e')

# ================================================================ 1 Euer altes Lager
n = neu(1)
SEGEL = lin('cdb68a')                    # Zelt, vorne offen, das Dach hängt durch und ist geflickt
for sx in (-1, 1): holz(n, (sx * 1.6, 1.0, 0), (sx * .05, 1.0, 2.6), .09, HOLZ2, 6); holz(n, (sx * 1.6, -2.2, 0), (sx * .05, -2.2, 2.3), .09, HOLZ2, 6)
holz(n, (0, 1.3, 2.5), (0, -2.5, 2.25), .08, HOLZ2, 6)
for sx in (-1, 1):
    for k in range(6):
        for h in range(4):
            q = lambda a, b: Vector((sx * (.05 + 1.65 * b), 1.05 - a * .55, 2.52 - .05 * a - 2.4 * b - .28 * math.sin(a / 6 * math.pi) * math.sin(b * math.pi)))
            c = hell(SEGEL, U(.82, 1.05)) if (k, h) not in ((1, 2), (4, 1)) else lin('a5553f')
            p = [q(k, h / 4), q(k + 1, h / 4), q(k + 1, (h + 1) / 4), q(k, (h + 1) / 4)]; n.viereck(*(p if sx > 0 else p[::-1]), c)
for i in range(18): sx = i % 2 * 2 - 1; b = U(.05, .85); a = U(0, 6); n.klump((sx * (.05 + 1.65 * b), 1.05 - a * .55, 2.56 - .05 * a - 2.4 * b - .2 * math.sin(b * math.pi)), U(.2, .42), bunt(MOOS if i % 3 else MOOS2), .5, .06)
for i in range(9): w = i * 40; fels(n, P(w, .75, .1) + Vector((2.6, 1.6, 0)), .24, platt=.8)          # kalte Feuerstelle, darin wächst ein Bäumchen
stange(n, (2.6, 1.6, 0), (2.7, 1.6, 1.3), .07, RINDE, 6, .04); krone(n, (2.72, 1.6, 1.6), .55, 9)
holz(n, (3.9, .3, .28), (4.3, 2.6, .28), .28, RINDE); [n.klump((3.95 + i * .1, .6 + i * .5, .55), .22, bunt(MOOS), .4, .05) for i in range(4)]
kiste(n, (-1.1, -1.6, .3), (.8, .6, .6), HOLZ); kiste(n, (-1.1, -1.6, .64), (.86, .66, .08), HOLZ2)
for x in (-3.4, -1.9): holz(n, (x, 2.7, 0), (x, 2.7, 1.9), .1, HOLZ2, 6)                             # Namenstafel, Schrift kommt aus dem Spiel
brett(n, (-2.65, 2.75, 1.35), X, Y, HOCH, (1.9, .1, .95), HELLH); brett(n, (-2.65, 2.72, 1.9), X, Y, HOCH, (2.1, .3, .1), HOLZ2)
holz(n, (1.1, 3.0, .0), (1.1, 2.4, .1), .3, RINDE)                                                       # Baumscheibe auf Kante
n.loft([n.ring((1.1, 2.9, .95), .92, 18, 0, Y), n.ring((1.1, 3.1, .95), .92, 18, 0, Y)], bunt(RINDE), False); ringe(n, (1.1, 3.1, .95), .9, 18, Y)
for w in (20, 60, 100, 140, 180, 220, 262, 300, 335): farn(n, P(w, 5.6 + .5 * math.sin(w)), .8)
for w in (45, 160, 245, 285): pilz(n, P(w, 5.0), .5, .32, bunt((ROT, LILA)[w % 2]))
fertig(n, "LagerPlatz")
for i, (g, r) in enumerate((((1.7, .25, .8), .3), ((1.5, .25, 1.5), .4), ((2.5, .35, 1.0), .36))):         # Moos zum Abkratzen: Tafel, Scheibe, Figuren
    n = neu(10 + i)
    for k in range(26): n.klump((U(-.5, .5) * g[0], U(-.2, .5) * g[1], U(-.5, .5) * g[2]), r * U(.55, 1.0), bunt(MOOS if k % 3 else MOOS2), .8, .08)
    for k in range(5): n.blatt((U(-.5, .5) * g[0], g[1], U(-.4, .5) * g[2]), (U(-1, 1), .6, .5), .5, .16, LAUB, .3, .8, 2)
    fertig(n, "LagerMoos%d" % i)
for i, c in enumerate((ROT, BLAU, GRUEN, SONNE)):                                                      # Holzfiguren von euch, von Affen geschnitzt
    n = neu(20 + i); k = lin('d8a566')
    n.loft([n.ring((0, 0, 0), .42, 10), n.ring((0, 0, .22), .4, 10)], bunt(RINDE), False); ringe(n, (0, 0, .22), .4, 10)
    for q in (-1, 1): brett(n, (q * .13, 0, .42), X, Y, HOCH, (.2, .24, .42), lin('5b6f9a')); n.rohr([(q * .3, 0, 1.12), (q * .5, .12, .95), (q * (.55 if q > 0 else .42), .3, 1.15)], [.09, .08, .07], 6, k)
    brett(n, (0, 0, .92), X, Y, HOCH, (.56, .36, .62), c, .9); n.klump((.03, .02, 1.45), .29, bunt(k, .95, 1.05), .95, .04)
    auge(n, (-.11, .25, 1.52), .085); auge(n, (.13, .25, 1.48), .06); n.rohr([(-.12, .29, 1.33), (.02, .31, 1.27), (.16, .27, 1.36)], [.025] * 3, 4, DUNKEL)
    n.loft([n.ring((0, 0, 1.62), .4, 10), n.ring((0, 0, 1.68), .38, 10), n.ring((0, 0, 1.7), .25, 10), n.ring((.04, 0, 1.95), .2, 10), n.ring((.04, 0, 1.96), .01, 10)], hell(c, .8))
    stange(n, (.55, .3, .75), (.55, .3, 1.7), .04, HOLZ2, 5); brett(n, (.68, .3, 1.6), X, Y, HOCH, (.32, .05, .24), EISEN)
    brett(n, (0, .43, .12), X, Y, HOCH, (.85, .06, .24), HELLH)
    fertig(n, "LagerFigur%d" % i)

# ================================================================ 2 Affen-Museum
n = neu(30)
for sx in (-1, 1):                       # zwei schiefe Säulen, Giebel aus Bananen
    n.rohr([(sx * 2.5, -.2, 0), (sx * 2.35, -.2, 1.7), (sx * 2.6, -.2, 3.5)], [.36, .3, .34], 10, bunt(CREME)); [reif(n, (sx * 2.5, -.2, h), .42, .2, HOLZ, 10) for h in (0, 3.35)]
brett(n, (0, -.2, 3.75), (1, 0, .03), Y, HOCH, (6.2, .8, .3), HOLZ)
for sx in (-1, 1): brett(n, (sx * 1.6, -.2, 4.55), (1, 0, -sx * .42), Y, (sx * .42, 0, 1), (3.5, .7, .18), HOLZ2)
brett(n, (0, -.15, 4.2), X, Y, HOCH, (2.6, .3, .7), HELLH, .9)
for i in range(3): a = -.5 + i * .5; n.rohr([(a * .9, .1, 5.25), (a * 1.5, .15, 5.6), (a * 1.7, .1, 6.1)], [.1, .17, .04], 6, bunt(SONNE))
brett(n, (0, -1.9, 1.6), X, Y, HOCH, (5.2, .16, 3.2), lin('8b4a52')); [brett(n, (-2.4 + i * .8, -1.8, 1.6), X, Y, HOCH, (.1, .1, 3.2), GOLD) for i in range(7)]      # Stoffwand
for x, y in ((-3.0, 2.1), (-1.05, 2.7), (1.05, 2.7), (3.0, 2.1)):                                       # vier Sockel, Orte auch in runde_erinnern.gd
    n.loft([n.ring((x, y, 0), .5, 10), n.ring((x, y, .15), .42, 10), n.ring((x, y, .82), .38, 10), n.ring((x, y, .95), .47, 10)], bunt(RINDE), False); ringe(n, (x, y, .95), .47, 10)
    brett(n, (x, y + .47, .5), X, Y, HOCH, (.8, .05, .3), HELLH)
for a, b_ in (((-4.0, 1.4), (-3.9, 3.2)), ((-3.9, 3.2), (-1.2, 3.9)), ((1.2, 3.9), (3.9, 3.2)), ((3.9, 3.2), (4.0, 1.4))):    # Absperrseil
    p, q = Vector((*a, 0)), Vector((*b_, 0)); [(holz(n, m, m + HOCH * .8, .07, HOLZ2, 6), n.kugel(m + HOCH * .88, .11, 7, 4, GOLD)) for m in (p, q)]
    n.rohr([p.lerp(q, t / 6) + HOCH * (.72 - .22 * math.sin(t / 6 * math.pi)) for t in range(7)], [.045] * 7, 5, ROT)
for w in (60, 100, 140, 200, 240, 300): farn(n, P(w, 5.5), .8)
fertig(n, "MuseumHaus")

# ================================================================ 3 Der Baum, der euch kennt
n = neu(40); stamm(n, 1.7, 6.2, 41, wurzeln=9, seiten=16, oben=.8)
krone(n, (0, 0, 6.9), 3.3, 34); [krone(n, P(w, 2.3, 5.9), 1.3, 10) for w in (60, 180, 300)]
for q in (-1, 1): n.rohr([(q * 1.3, 0, 3.6), (q * 2.6, .5, 3.3), (q * 3.3, 1.1, 4.2)], [.36, .26, .16], 8, bunt(RINDE)); [n.rohr([(q * 3.3, 1.1, 4.2), (q * (3.2 + .3 * j), 1.3, 4.8)], [.1, .04], 5, RINDE2) for j in range(3)]
for q in (-1, 1): auge(n, (q * .62, 1.5, 3.3), .42)
n.klump((0, 1.85, 2.75), .42, bunt(RINDE), .9, .06)                                                     # Nase
for i in range(13): x = -1.05 + i * .175; n.klump((x, 1.62 - .25 * x * x, 1.55 - .55 * (1 - abs(x)) * U(.6, 1)), .34, bunt(MOOS if i % 3 else MOOS2), 1.3, .1)     # Bart aus Moos
for x in (-3.0, 0, 3.0): holz(n, (x, 3.6 if x else 4.1, 0), (x, 3.6 if x else 4.1, 1.05), .1, HOLZ2, 6); brett(n, (x, 3.66 if x else 4.16, 1.3), X, Y, HOCH, (1.9, .12, .62), HELLH)     # drei Antworten
for w in (75, 110, 150, 195, 235, 280): farn(n, P(w, 5.2), .8)
fertig(n, "KennerBaum")
n = neu(41); n.klump((0, 0, 0), .5, DUNKEL, .5, .02); n.rohr([(-.55, .1, .12), (0, .18, -.02), (.55, .1, .12)], [.1] * 3, 6, bunt(RINDE)); n.rohr([(-.5, .1, -.14), (0, .16, -.26), (.5, .1, -.14)], [.1] * 3, 6, bunt(RINDE2)); fertig(n, "KennerMund")
n = neu(42); [n.rohr([(q * .22, 0, 0), (q * .65, .06, .16), (q * 1.1, 0, .02)], [.08, .15, .07], 6, bunt(MOOS2)) for q in (-1, 1)]; fertig(n, "KennerBrauen")

# ================================================================ 4 Fünf Jahre: je ein großes und ein kleines Ding, Fuß bei 0
for i, (h, r, c) in enumerate(((1.35, .85, ROT), (.7, .5, LILA))):
    n = neu(50 + i); n.loft([n.ring((0, 0, 0), .24 * r / .5, 8), n.ring((.03, 0, h * .5), .16 * r / .5, 8), n.ring((0, 0, h), .19 * r / .5, 8)], bunt(CREME), False)
    n.loft([n.ring((0, 0, h - .1), r * f, 14) for f in (.2, .97)], hell(CREME, .8), False); n.loft([n.ring((0, 0, h - .1 + z * r), r * f, 14) for z, f in ((0, .97), (.12, 1.02), (.34, .86), (.52, .55), (.6, .03))], bunt(c, .92, 1.08))
    for k in range(7): w = k * 51 + 12; f = .82 if k % 2 else .5; n.klump(P(w, r * f, h - .1 + r * (.3 if k % 2 else .5)), r * .15, WEISS, .5, .03)
    for w in (40, 160, 280): n.blatt(P(w, .2), (math.sin(w), math.cos(w), .9), .45, .14, LAUB, .2, 1.2, 2)
    fertig(n, "JahrPilz%d" % i)
for i, (h, c) in enumerate(((1.9, BLAU), (1.3, ROSA))):
    n = neu(54 + i); n.rohr([(0, 0, 0), (-.08, 0, h * .55), (.05, .1, h * .92), (.32, .3, h), (.5, .42, h * .9)], [.08, .07, .06, .05, .04], 6, bunt(GRUEN))
    for w in (30, 150, 270): n.blatt((0, 0, .05), (math.sin(w), math.cos(w), 1.0), .9, .22, hell(LAUB, U(.85, 1.1)), .25, 1.2, 3)
    m = Vector((.5, .42, h * .9)); n.loft([n.ring(m + HOCH * z, r, 12) for z, r in ((0, .1), (-.1, .24), (-.32, .3), (-.5, .42))], bunt(c, .92, 1.1), False); n.loft([n.ring(m + HOCH * z, r, 12) for z, r in ((-.5, .42), (-.3, .27), (-.06, .1))], hell(c, .7), False)
    n.kugel(m - HOCH * .52, .1, 7, 4, SONNE); fertig(n, "JahrGlocke%d" % i)
for i, (h, c) in enumerate(((2.1, lin('ffb347')), (1.5, lin('ff7f6a')))):
    n = neu(58 + i); n.rohr([(0, 0, 0), (.06, 0, h * .6), (.1, .1, h), (.35, .35, h + .12)], [.09, .07, .06, .04], 6, bunt(RINDE)); fels(n, (0, 0, .05), .25)
    m = Vector((.35, .35, h - .28)); stange(n, m + HOCH * .4, m + HOCH * .28, .02, SEIL, 4)
    n.loft([n.ring(m + HOCH * z, r, 10) for z, r in ((-.3, .14), (-.18, .28), (0, .33), (.18, .28), (.3, .14))], glut(c)); [reif(n, m + HOCH * z, .16, .05, HOLZ2, 10) for z in (-.34, .29)]
    for a in range(5): n.rohr([m + P(a * 72, .15, .3), m + P(a * 72, .35, 0), m + P(a * 72, .15, -.3)], [.018] * 3, 4, HOLZ2)
    fertig(n, "JahrLaterne%d" % i)
for i, c in enumerate((ROT, BLAU)):
    n = neu(62 + i); [brett(n, (q * .14, .08, .07), X, Y, HOCH, (.22, .36, .14), DUNKEL) for q in (-1, 1)]
    n.loft([n.ring((0, 0, .1), .3, 10), n.ring((0, 0, .3), .36, 10), n.ring((0, 0, .75), .24, 10)], bunt((BLAU, GRUEN)[i])); reif(n, (0, 0, .4), .355, .08, DUNKEL, 10); n.klump((0, .33, .44), .07, GOLD, 1, .01)
    n.klump((0, 0, .92), .25, HAUT, .95, .02); n.klump((0, .27, .93), .09, ORANGE, 1, .02); [auge(n, (q * .11, .2, 1.03), .055) for q in (-1, 1)]
    for k in range(9): w = -70 + k * 17.5; n.klump(P(w, .23, .74 - .1 * math.cos(math.radians(w))), .13, bunt(WEISS, .92, 1), 1.3, .04)
    for q in (-1, 1): n.rohr([(q * .24, 0, .72), (q * .42, .1, .52), (q * .34, .26, .5)], [.08, .07, .07], 6, hell((BLAU, GRUEN)[i], .9))
    n.loft([n.ring((0, 0, 1.05), .3, 10), n.ring((0, -.02, 1.2), .22, 10), n.ring((.02, -.06, 1.5), .1, 10), n.ring((.08, -.12, 1.7), .02, 10)], bunt(c, .95, 1.06)); n.kugel((.08, -.12, 1.7), .06, 6, 4, WEISS)
    fertig(n, "JahrZwerg%d" % i)
for i, (h, r, c) in enumerate(((1.8, .62, SONNE), (1.1, .46, lin('f0628a')))):
    n = neu(66 + i); n.rohr([(0, 0, 0), (.07, 0, h * .5), (0, 0, h)], [.08, .07, .06], 6, bunt(GRUEN)); [n.blatt((.05, 0, h * t), (q, .3, .5), .7, .3, LAUB, .3, 1.0, 3) for q, t in ((-1, .25), (1, .45))]
    v = Vector((0, .9, .45)).normalized(); u = Vector((1, 0, 0)); o = v.cross(u); m = Vector((0, .05, h))
    for k in range(12): a = k * TAU / 12; n.blatt(m, u * math.cos(a) + o * math.sin(a) + v * .15, r, .3 * r / .5, hell(c, .9 + .2 * (k % 2)), .1, .4, 2)
    n.kugel(m + v * .04, r * .38, 9, 5, lin('8a5226') if i == 0 else SONNE); [auge(n, m + v * r * .32 + u * q * r * .16 - o * .02, r * .1, v) for q in (-1, 1)]
    fertig(n, "JahrBlume%d" % i)

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()), {k: len(o.data.polygons) for k, o in out.items()})
raus(os.path.join(D, "..", "models", "runde2.glb"), list(out.values()))
if "--nurmodell" in sys.argv: sys.exit()


def lage(*orte):
    a = []
    for o in orte:
        k = out[o[0]].copy(); bpy.context.scene.collection.objects.link(k); k.location = o[1:4]; k.rotation_euler = (0, 0, math.radians(o[4]) if len(o) > 4 else 0); a.append(k)
    return a


GRUPPE = {"altlager": lage(("LagerPlatz", 0, 0, 0), ("LagerFigur0", -.9, 4.0, 0), ("LagerFigur1", .3, 4.2, 0), ("LagerMoos0", -2.65, 2.85, 1.35)),
    "museum": lage(("MuseumHaus", 0, 0, 0)), "kenner": lage(("KennerBaum", 0, 0, 0), ("KennerMund", 0, 1.75, 2.2), ("KennerBrauen", 0, 1.8, 3.85)),
    "jahr": lage(*[("Jahr%s%d" % (k, j), i * 1.9 + j * .95, 0, 0) for i, k in enumerate(("Pilz", "Glocke", "Laterne", "Zwerg", "Blume")) for j in (0, 1)])}
bpy.context.view_layer.update()
if "--vorschau" in sys.argv:
    GRUPPE["figuren"] = lage(*[("LagerFigur%d" % i, i * 1.4, 0, 0) for i in range(4)], *[("LagerMoos%d" % i, 6.5 + i * 2.6, 0, .8) for i in range(3)])
    for z in GRUPPE: render_icon(os.path.join(sys.argv[sys.argv.index("--vorschau") + 1], z + ".png"), GRUPPE[z], 640, cam_dir=(.35, 1.6, .35))
    sys.exit()
for z, k in (("pilze", "Pilz"), ("glocken", "Glocke"), ("laternen", "Laterne"), ("zwerge", "Zwerg"), ("blumen", "Blume")): GRUPPE["jahr_" + z] = lage(("Jahr%s0" % k, 0, 0, 0), ("Jahr%s1" % k, 1.1, .3, 0))
bpy.context.view_layer.update()
for z in [q for q in GRUPPE if q != "jahr"]:
    ziel = os.path.join(D, "..", "icons", "eck_%s.png" % z); render_icon(ziel, GRUPPE[z], 420, cam_dir=(.45, 1.6, .5))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", ziel], check=True)
