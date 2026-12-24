# Update 168 Einfälle: Witze-Baum, Spiegel-Teich, Flaschen-Bach, Drachen-Bock, Glitzer-Loch, Mond, Pech-Sachen, Trompete, Ast, Schnecke,
# Kapitel-Stücke für die Kleidung, Ruhe-Bank mit Kieseln, Papierbooten und Schnitz-Figuren.
# Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
rnd = random.Random(1684)
pi = math.pi; TAU = 2 * pi
WL = mat("WoodLight", (0.8, 0.58, 0.35)); WM = mat("WoodMid", (0.64, 0.43, 0.25)); WD = mat("WoodDark", (0.42, 0.27, 0.15))
RINDE = mat("Bark", (0.5, 0.34, 0.21)); RINDE2 = mat("BarkDark", (0.34, 0.22, 0.14)); STIRN = mat("Stirnholz", (0.87, 0.67, 0.42))
LAUB = mat("Leaf", (0.38, 0.66, 0.25)); LAUB2 = mat("LeafDark", (0.24, 0.48, 0.22)); MOOS = mat("Moos", (0.46, 0.62, 0.24)); GRAS = mat("Gras", (0.44, 0.68, 0.28))
STEIN = mat("Stein", (0.6, 0.59, 0.55)); STEIN2 = mat("SteinDunkel", (0.44, 0.43, 0.42)); ERDE = mat("Erde", (0.42, 0.28, 0.18)); ERDE2 = mat("ErdeHell", (0.55, 0.38, 0.25))
ROT = mat("StoffRot", (0.83, 0.24, 0.18)); GELB = mat("StoffGelb", (0.95, 0.76, 0.26)); BLAU = mat("StoffBlau", (0.2, 0.42, 0.78)); GRUEN = mat("StoffGruen", (0.3, 0.58, 0.3)); WEISS = mat("LackWeiss", (0.95, 0.92, 0.84))
GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); EISEN = mat("Eisen", (0.35, 0.34, 0.36), 0.5, 0.5); TAU_ = mat("Strick", (0.8, 0.66, 0.42)); PAP = mat("Papier", (0.95, 0.9, 0.76)); KORK = mat("Kork", (0.7, 0.5, 0.3))
AUGW = mat("AugeWeiss", (0.97, 0.95, 0.9)); AUGS = mat("AugeSchwarz", (0.08, 0.06, 0.06)); ZUNGE = mat("ZungeRot", (0.86, 0.36, 0.36)); MUND = mat("MundDunkel", (0.2, 0.08, 0.07)); ZAHN = mat("ZahnWeiss", (0.96, 0.93, 0.84))
out = []
def N(s, name): out.append(join(s, name)); return out[-1]
def kreis(n, r, ph=0.0): return [(r * math.cos(i * TAU / n + ph), r * math.sin(i * TAU / n + ph), i * TAU / n + ph) for i in range(n)]
def stein(x, y, z, r, m=None):
    o = ico(r, (x, y, z), m or rnd.choice([STEIN, STEIN, STEIN2]), 1, (rnd.uniform(.9, 1.3), rnd.uniform(.85, 1.15), rnd.uniform(.55, .8))); return o
def rohr(pts, r, m, v=6, r2=None):
    s = []
    for i in range(len(pts) - 1):
        a, b = Vector(pts[i]), Vector(pts[i + 1]); d = b - a
        k0 = r + ((r2 if r2 is not None else r) - r) * i / (len(pts) - 1); k1 = r + ((r2 if r2 is not None else r) - r) * (i + 1) / (len(pts) - 1)
        s.append(cyl(k0, d.length * 1.06, (a + b) / 2, m, v, d.to_track_quat('Z', 'Y').to_euler(), r2=k1))
    return s

# ---- Witze-Baum: dicker, runder Komiker mit Fliege. Gesicht vorn (+Y) bei z 2 bis 3,3
prof = [(1.75, 0), (1.38, .35), (1.3, 1.0), (1.42, 1.9), (1.36, 2.9), (1.1, 3.8), (.92, 4.8)]
s = []
for i in range(len(prof) - 1):
    a, b = prof[i], prof[i + 1]; s.append(cyl(a[0], b[1] - a[1], (0, 0, (a[1] + b[1]) / 2), RINDE, 11, r2=b[0]))
for i in range(9):
    a = i * TAU / 9 + .25
    if abs(((a - pi / 2 + pi) % TAU) - pi) < .75: continue
    s.append(box((.12, .16, 2.4), (1.36 * math.cos(a), 1.36 * math.sin(a), 1.9), RINDE2, .03, rot=(0, 0, a)))
for i in range(7):
    a = i * TAU / 7 + .5; s.append(cyl(.34, 1.5, (1.75 * math.cos(a), 1.75 * math.sin(a), .16), RINDE, 7, (0, pi / 2, a), r2=.08))
s += [ico(.36, (0, 1.5, 2.35), RINDE2, 1, (1, 1.05, .85)), ico(.15, (-.12, 1.78, 2.44), RINDE, 1)]   # Knollennase
for q in (-1, 1): s.append(ico(.27, (q * .82, 1.12, 2.1), mat("BackeRosa", (.85, .48, .36)), 1, (1, .5, .8)))
for q in (-1, 1): s += rohr([(q * .7, -.1, 4.5), (q * 1.5, -.2, 5.3), (q * 2.1, 0, 6.2)], .42, RINDE, 8, .22)
N(s, "WitzStamm")
s = []
for i, (x, y, z, r) in enumerate([(0, 0, 6.9, 1.9), (1.7, .2, 6.2, 1.35), (-1.7, .1, 6.3, 1.4), (.6, 1.25, 6.1, 1.2), (-.7, -1.2, 6.3, 1.3), (.9, -1.1, 6.8, 1.2), (-.9, 1.1, 6.9, 1.15), (0, .1, 8.1, 1.1)]):
    s.append(ico(r, (x, y, z), (LAUB, LAUB2, LAUB)[i % 3], 1, (1, 1, .74)))
N(s, "WitzKrone")
s = [ico(.31, (0, 0, 0), AUGW, 2), cyl(.15, .05, (0, .29, 0), AUGS, 9, (pi / 2, 0, 0)), ico(.05, (.06, .33, .07), AUGW, 1)]
N(s, "WitzAuge")
s = [box((.74, .2, .17), (0, 0, 0), RINDE2, .05), box((.3, .16, .12), (.32, 0, -.06), RINDE2, .04, rot=(0, .35, 0))]
N(s, "WitzBraue")
s = [cyl(.36, .5, (0, 0, 0), RINDE, 9, (pi / 2, 0, 0))]
N(s, "WitzLid")
s = [box((1.15, .2, .12), (0, 0, 0), MUND, .04), box((.18, .22, .3), (-.6, 0, .09), MUND, .04, rot=(0, -.5, 0)), box((.18, .22, .3), (.6, 0, .09), MUND, .04, rot=(0, .5, 0))]
N(s, "WitzMundZu")
s = [cyl(.62, .24, (0, 0, 0), MUND, 11, (pi / 2, 0, 0)), box((.95, .1, .17), (0, .12, .36), ZAHN, .03), ico(.34, (0, .1, -.3), ZUNGE, 1, (1.1, .35, .7))]
o = N(s, "WitzMundAuf"); o.scale = (1.1, 1, .82); bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
s = [box((.24, .2, .24), (0, 0, 0), GELB, .05)]
for q in (-1, 1): s.append(box((.2, .18, .55), (q * .36, 0, 0), ROT, .04, rot=(0, q * pi / 2, 0), taper=(1.0, 1.0))); s.append(box((.36, .14, .66), (q * .52, 0, 0), ROT, .05)); s += [ico(.07, (q * .5, .08, .17), WEISS), ico(.07, (q * .6, .08, -.12), WEISS)]
N(s, "WitzFliege")
s = rohr([(0, 0, 0), (0, .5, -.35), (0, 1.0, -.2)], .16, RINDE, 7, .1)
for k in (-1, 0, 1): s += rohr([(0, .98, -.2), (k * .16, 1.25, -.1 + .05 * abs(k))], .06, RINDE2, 5, .03)
N(s, "WitzArm")
# ---- Spiegel-Teich: runder Steinrand, Schilf, Holztafel mit Handspiegel. Wasser r 2,55 bei z 0,12 baut das Spiel
s = [cyl(2.75, .06, (0, 0, .03), ERDE, 18)]
for x, y, a in kreis(20, 2.75): s.append(stein(x * rnd.uniform(.98, 1.03), y * rnd.uniform(.98, 1.03), .13, rnd.uniform(.28, .4)))
for x, y, a in kreis(9, 3.1, .3):
    if y > 1.4: continue
    for k in range(4): s.append(box((.05, .05, rnd.uniform(.7, 1.3)), (x + rnd.uniform(-.2, .2), y + rnd.uniform(-.2, .2), .5), GRAS, rot=(rnd.uniform(-.2, .2), rnd.uniform(-.2, .2), 0), taper=(.3, .3)))
    s.append(ico(.3, (x * 1.03, y * 1.03, .1), MOOS, 1, (1.2, 1.2, .5)))
for q in (-1, 1): s.append(cyl(.07, 1.7, (1.0 + q * .0, -3.15, .85), WD, 7)) if q == 1 else None
s = [x for x in s if x]
s += [cyl(.46, .1, (1.0, -3.1, 1.75), GOLD, 14, (pi / 2, 0, 0)), cyl(.37, .13, (1.0, -3.1, 1.75), mat("SpiegelGlas", (.7, .87, .95), .3, .1), 14, (pi / 2, 0, 0)), ico(.09, (1.0, -3.08, 2.25), GOLD)]
N(s, "TeichRing")
# ---- Flaschen-Bach: Quelle links (-X), Bach nach rechts, Steinbogen "Zum Meer". Wasser: Streifen bei z 0,16 (Spiel)
s = [box((6.6, 2.6, .06), (0, 0, .03), ERDE)]
for i in range(15):
    x = -3.1 + i * .44
    for q in (-1, 1): s.append(stein(x, q * (1.05 + .1 * math.sin(i * 1.7 + q)), .15, rnd.uniform(.25, .36)))
for x, y, z, r in [(-3.5, 0, .5, .8), (-3.7, .7, .4, .6), (-3.7, -.7, .45, .62), (-3.8, 0, 1.15, .55)]: s.append(ico(r, (x, y, z), STEIN, 1, (1, 1, .85)))
s += [cyl(.16, .5, (-2.95, 0, .85), WM, 8, (0, pi / 2 + .25, 0)), cyl(.11, .52, (-2.94, 0, .85), AUGS, 8, (0, pi / 2 + .25, 0))]
for i in range(7):
    a = i * pi / 6; s.append(box((.95, .5, .42), (3.35, 1.12 * math.cos(a), .12 + 1.05 * math.sin(a)), (STEIN, STEIN2)[i % 2], .06, rot=(-a + pi / 2, 0, 0)))
s += [box((.3, 1.9, 1.0), (3.62, 0, .5), AUGS), ico(.95, (4.1, 0, .55), GRAS, 1, (.9, 1.7, .9)), ico(.35, (3.4, .5, 1.45), MOOS, 1, (1.2, 1, .5))]
N(s, "BachBett")
s = [cyl(.09, 2.0, (0, 0, 1.0), WD, 7), box((1.7, .1, .5), (.35, .1, 1.75), WL, .03), prism([(-.28, 0), (.28, 0), (0, .4)], .1, (0, 0, 0), WL)]
s[-1].rotation_euler = (0, pi / 2, 0); s[-1].location = (1.2, .1, 1.75); s[-1].data.update()
s = s[:2] + [cyl(.33, .1, (1.2, .1, 1.75), WL, 3, (pi / 2, pi / 2, 0))]
N(s, "MeerSchild")
s = [cyl(.09, .9, (-.5, 0, .45), WD, 7), cyl(.09, .9, (.5, 0, .45), WD, 7), box((1.5, .62, .08), (0, 0, .93), WL, .02, rot=(-.12, 0, 0)), box((.5, .38, .02), (-.35, .02, .99), PAP, rot=(-.12, 0, .2)), box((.3, .02, .02), (-.3, .1, 1.02), BLAU, rot=(0, 0, .9)),
     box((1.3, .5, .4), (0, 0, .3), WM, .03)]
N(s, "FlaschenPult")
GLAS = mat("FlascheGlas", (.45, .75, .55), .1, .15)
s = [cyl(.09, .26, (0, 0, .13), GLAS, 9), cyl(.09, .08, (0, 0, .3), GLAS, 9, r2=.04), cyl(.04, .1, (0, 0, .38), GLAS, 8), cyl(.035, .06, (0, 0, .45), KORK, 7), cyl(.094, .13, (0, 0, .14), PAP, 9)]
N(s, "Flasche")
# ---- Drachen-Bock (oben auf dem Turm) und Haspel
s = []
for q in (-1, 1): s += [box((.08, .08, 1.5), (q * .42, .12, .72), WD, .01, rot=(.17, 0, 0)), box((.08, .08, 1.5), (q * .42, -.16, .72), WD, .01, rot=(-.17, 0, 0))]
s += [box((1.05, .08, .08), (0, 0, 1.42), WM, .01), box((1.05, .46, .06), (0, 0, .42), WL, .01)]
for i, m in enumerate((ROT, GELB, BLAU, GRUEN)): s += [cyl(.09, .2, (-.33 + i * .22, 0, .55), WL, 8), cyl(.075, .02, (-.33 + i * .22, 0, .655), m, 8)]
N(s, "DrachenBock")
s = [cyl(.07, .34, (0, 0, 0), WL, 8, (0, pi / 2, 0)), cyl(.1, .18, (0, 0, 0), TAU_, 9, (0, pi / 2, 0)), cyl(.15, .03, (-.1, 0, 0), ROT, 9, (0, pi / 2, 0)), cyl(.15, .03, (.1, 0, 0), ROT, 9, (0, pi / 2, 0))]
N(s, "Haspel")
s = [box((.05, .03, .24), (0, 0, 0), WEISS, taper=(1, 1))]
for q in (-1, 1): s.append(prism([(0, 0), (q * .17, .1), (q * .17, -.1)], .03, (0, 0, 0), WEISS, plane='XZ'))
N(s, "Schleife")
# ---- Glitzer-Loch
s = [cyl(.55, .05, (0, 0, .025), ERDE, 11), cyl(.36, .06, (0, 0, .03), mat("ErdeDunkel", (.24, .16, .11)), 10)]
for x, y, a in kreis(9, .5, .2): s.append(ico(rnd.uniform(.12, .2), (x, y, .07), rnd.choice([ERDE, ERDE2]), 1, (1.1, 1.1, .7)))
N(s, "GrabLoch")
s = []
for i, (m, x, y, z, r) in enumerate([(mat("JuwelBlauGlow", (.35, .75, 1), .1, .2, (.2, .5, .9)), 0, 0, .2, .17), (mat("JuwelRosaGlow", (1, .45, .75), .1, .2, (.8, .25, .5)), .2, .1, .14, .13), (mat("JuwelGelbGlow", (1, .85, .35), .1, .2, (.9, .6, .15)), -.18, .1, .13, .12), (GOLD, .08, -.17, .1, .1)]): s.append(ico(r, (x, y, z), m, 1, (.8, .8, 1.35)))
N(s, "Glitzer")
# ---- Mond: Kopf r 1, Gesicht vorn. Lider, Mund und Mütze einzeln
MOND = mat("MondGlow", (.99, .93, .72), 0, .9, (.75, .68, .45)); MOND2 = mat("MondFleckGlow", (.9, .81, .58), 0, .9, (.55, .48, .3)); MSW = mat("MondAugeSchwarz", (.2, .14, .2))
s = [ico(1.0, (0, 0, 0), MOND, 3)]
for a, h, r in [(.9, .5, .2), (2.5, .62, .16), (2.3, -.45, .22), (.75, -.5, .13), (4.2, .2, .3), (5.2, -.3, .25), (3.7, -.5, .18)]:
    d = Vector((math.cos(a) * math.cos(h), math.sin(a) * math.cos(h), math.sin(h))); s.append(cyl(r, .05, d * .985, MOND2, 9, d.to_track_quat('Z', 'Y').to_euler()))
s.append(ico(.15, (0, 1.02, -.08), MOND2, 2, (1, .8, .9)))
N(s, "Mond")
N([ico(.13, (0, 0, 0), MSW, 2, (.8, .4, 1.15)), ico(.04, (.03, .05, .05), AUGW)], "MondAuge")
N([box((.3, .06, .05), (0, 0, 0), MSW, .02), box((.05, .06, .09), (.15, 0, .03), MSW, .01)], "MondLid")
N([cyl(.12, .06, (0, 0, 0), MUND, 9, (pi / 2, 0, 0))], "MondMund")
s = [cyl(.86, .16, (0, 0, 0), WEISS, 12), cyl(.8, .75, (0, 0, .4), BLAU, 11, r2=.42)] + rohr([(0, 0, .7), (.35, 0, 1.1), (.85, 0, 1.05), (1.15, 0, .65)], .42, BLAU, 9, .1) + [ico(.17, (1.2, 0, .5), WEISS, 1)]
for i in range(8): a = i * 2.3; s.append(ico(.07, (.74 * math.cos(a) * (1 - i * .03), .74 * math.sin(a) * (1 - i * .03), .2 + i * .05), GELB))
N(s, "MondMuetze")
s = [cyl(.2, .55, (0, 0, .27), RINDE, 9), cyl(.21, .05, (0, 0, .56), STIRN, 9), ico(.17, (0, 0, .74), MOND, 1, (1, .9, .8)), ico(.06, (.13, .09, .63), MOND2)]
N(s, "MondKruemel")
# ---- Pech: Torte, Klecks, Schale, Eimer
SAHNE = mat("SahneWeiss", (.98, .95, .87)); TEIG = mat("TeigBraun", (.82, .58, .3))
s = [cyl(.27, .1, (0, 0, .05), TEIG, 12, r2=.32), cyl(.3, .06, (0, 0, .12), SAHNE, 12), ico(.09, (0, 0, .22), mat("KirscheRot", (.8, .1, .14)))]
for x, y, a in kreis(8, .22): s.append(ico(.085, (x, y, .17), SAHNE))
N(s, "Torte")
s = [cyl(.26, .05, (0, 0, 0), SAHNE, 11, (pi / 2, 0, 0))]
for i in range(9): a = i * .7; r = rnd.uniform(.2, .32); s.append(ico(rnd.uniform(.05, .11), (r * math.cos(a), 0, r * math.sin(a)), SAHNE, 1, (1, .5, 1)))
s.append(ico(.07, (.06, .05, .1), mat("KirscheRot", (.8, .1, .14))))
N(s, "TortenKlecks")
BAN = mat("BananeGelb", (.97, .82, .25)); s = [cyl(.05, .1, (0, 0, .12), WD, 6), ico(.08, (0, 0, .07), BAN)]
for i in range(4): a = i * pi / 2 + .4; s += rohr([(0, 0, .08), (.14 * math.cos(a), .14 * math.sin(a), .05), (.3 * math.cos(a), .3 * math.sin(a), .02)], .05, BAN, 5, .02)
N(s, "BananenSchale")
FI = mat("FischBlau", (.4, .64, .78)); FI2 = mat("FischBauch", (.9, .86, .72))
s = [ico(.2, (0, 0, 0), FI, 1, (.55, 1.7, 1)), ico(.16, (0, .04, -.06), FI2, 1, (.6, 1.6, .8)), prism([(-.3, 0), (-.55, .2), (-.48, 0), (-.55, -.2)], .05, (0, 0, 0), FI), box((.04, .2, .12), (0, 0, .2), FI)]
for q in (-1, 1): s += [ico(.055, (q * .09, .2, .06), AUGW), ico(.028, (q * .13, .22, .06), AUGS)]
N(s, "PechFisch")
# ---- Trompete (Mundstück bei y 0, Trichter nach vorn), Ast, Schnecke, Notenblatt
s = rohr([(0, 0, 0), (0, .62, 0)], .026, GOLD, 7) + [cyl(.045, .05, (0, 0, 0), GOLD, 8, (pi / 2, 0, 0)), cyl(.17, .26, (0, .73, 0), GOLD, 10, (pi / 2, 0, 0), r2=.03), cyl(.125, .02, (0, .862, 0), AUGS, 10, (pi / 2, 0, 0))]
s += rohr([(0, .16, 0), (0, .12, -.07), (0, .2, -.13), (0, .44, -.13), (0, .5, -.07), (0, .46, 0)], .022, GOLD, 6)
for i in range(3): s += [cyl(.022, .15, (0, .25 + i * .07, .0), GOLD, 6), cyl(.026, .02, (0, .25 + i * .07, .09), WEISS, 6)]
N(s, "Trompete")
s = rohr([(-1.5, 0, 0), (-.5, .1, .1), (.6, 0, 0), (1.5, -.15, .15)], .17, RINDE, 7, .07) + rohr([(-.3, .1, .08), (.1, .6, .3)], .08, RINDE, 6, .04) + rohr([(.6, 0, 0), (1.0, -.5, .2)], .07, RINDE, 6, .03)
s += [cyl(.15, .03, (-1.52, 0, 0), STIRN, 7, (0, pi / 2, 0)), ico(.42, (.15, .7, .35), LAUB, 1, (1, 1, .6)), ico(.45, (1.1, -.6, .25), LAUB2, 1, (1, 1, .6)), ico(.5, (1.6, -.15, .2), LAUB, 1, (1, 1, .6))]
N(s, "AstBruch")
SN = mat("SchneckeHaut", (.86, .72, .48)); s = [ico(.1, (0, 0, .06), SN, 1, (.8, 2.4, .6)), ico(.08, (0, .24, .13), SN), cyl(.13, .12, (0, -.06, .2), mat("HausOrange", (.86, .46, .24)), 10, (0, pi / 2, 0)), cyl(.085, .14, (0, -.06, .2), GELB, 9, (0, pi / 2, 0)), cyl(.04, .16, (0, -.06, .2), mat("HausOrange", (.86, .46, .24)), 8, (0, pi / 2, 0))]
for q in (-1, 1): s += rohr([(q * .03, .27, .18), (q * .07, .33, .3)], .014, SN, 5) + [ico(.028, (q * .07, .33, .31), AUGS)]
s += [box((.2, .02, .16), (0, -.21, .36), WEISS), cyl(.012, .24, (0, -.2, .3), WD, 5)]
N(s, "Schnecke")
# ---- Kapitel-Stücke. Alle im Raum der Figur (Torso-Raum bzw. Kopf-Raum), Vorderseite +Y
s = [cyl(.215, .1, (0, 0, 1.33), ROT, 11, r2=.17), cyl(.235, .05, (0, 0, 1.29), GELB, 11)]   # 1 Halstuch
s += [prism([(-.21, 1.31), (.21, 1.31), (0, .98)], .05, (0, .27, 0), ROT, plane='XZ'), ico(.05, (0, .32, 1.27), GELB)]
for x, z in ((-.09, 1.24), (.09, 1.24), (0, 1.12)): s.append(ico(.022, (x, .3, z), WEISS))
N(s, "Kapitel0")
s = []   # 2 Affen-Feder mit Löffel-Orden an der Brust links
s += [cyl(.075, .025, (-.2, .265, 1.12), GOLD, 10, (pi / 2, 0, 0)), cyl(.055, .03, (-.2, .27, 1.12), mat("AffenBraun", (.5, .32, .2)), 9, (pi / 2, 0, 0)), box((.05, .015, .12), (-.23, .262, 1.0), ROT, rot=(0, .15, 0)), box((.05, .015, .12), (-.17, .262, 1.0), GELB, rot=(0, -.15, 0)), ico(.013, (-.22, .29, 1.135), AUGS), ico(.013, (-.18, .29, 1.135), AUGS)]
N(s, "Kapitel1")
s = []   # 3 Moos-Schultern mit kleinem Bäumchen
for q in (-1, 1): s += [ico(.17, (q * .37, 0, 1.24), MOOS, 1, (1.05, 1, .6)), ico(.09, (q * .45, .07, 1.23), LAUB2, 1, (1, 1, .7))]
s += rohr([(.38, 0, 1.3), (.39, 0, 1.48)], .025, RINDE, 6) + [ico(.11, (.39, 0, 1.56), LAUB, 1, (1, 1, .85)), ico(.035, (-.36, .05, 1.36), mat("PilzRot", (.85, .25, .2)), 1, (1, 1, .7)), ico(.03, (-.42, -.03, 1.35), WEISS)]
N(s, "Kapitel2")
s = [prism([(0, .33), (.1, .2), (.16, .02), (.1, -.14), (0, -.2), (-.1, -.14), (-.16, .02), (-.1, .2)], .03, (0, -.31, 1.03), GOLD, plane='XZ'), box((.02, .05, .5), (0, -.325, 1.05), mat("GoldDunkel", (.75, .52, .14), .4, .4))]   # 4 goldenes Blatt auf dem Rücken
for q in (-1, 1):
    for k in range(3): s.append(box((.13, .045, .016), (q * .06, -.325, .98 + k * .09), mat("GoldDunkel", (.75, .52, .14), .4, .4), rot=(0, -q * .7, 0)))
N(s, "Kapitel3")
s = []   # 5 Umhang aus Mega-Baum-Rinde mit Laubkragen
for i in range(7):
    a = pi + (i + .5) * pi / 7; x, y = math.cos(a), math.sin(a); s.append(box((.19, .05, .86), (x * .42, y * .33 - .05, .9), (RINDE, RINDE2)[i % 2], .015, rot=(.12 * -y, .12 * x, a + pi / 2), taper=(.72, 1)))
for i in range(9): a = pi * .94 + i * pi * 1.12 / 8; s.append(ico(.1, (math.cos(a) * .3, math.sin(a) * .24, 1.33), (LAUB, LAUB2)[i % 2], 1, (1, 1, .8)))
s += [cyl(.06, .03, (0, .265, 1.24), GOLD, 9, (pi / 2, 0, 0)), box((.4, .03, .035), (0, .235, 1.25), GOLD, .01)]
N(s, "Kapitel4")
# ---- Ruhe-Bank: halber Stamm als Bank, Korb mit Papier, Kiesel, Regal für die Schnitz-Figuren. Man sitzt und schaut nach vorn (+Y)
s = [cyl(.34, 2.3, (0, 0, .34), RINDE, 10, (0, pi / 2, 0)), box((2.26, .56, .07), (0, 0, .55), STIRN, .02)]
for q in (-1, 1): s += [box((.16, .5, .22), (q * .8, 0, .1), WD, .02), cyl(.07, 1.0, (q * 1.05, -.27, .95), WD, 7)]
s += [box((2.3, .09, .24), (0, -.29, 1.12), WL, .02), box((2.5, .3, .05), (0, -.33, 1.46), WM, .01)]
for i in range(9): s.append(stein(1.45 + rnd.uniform(-.18, .18), .15 + rnd.uniform(-.18, .18), .07 + (.09 if i > 5 else 0), .09, (STEIN, STEIN2)[i % 2]))
s += [cyl(.24, .26, (-1.5, .1, .14), mat("Korb", (.75, .55, .3)), 10, r2=.28), box((.32, .3, .05), (-1.5, .1, .29), PAP, rot=(0, .1, .3)), box((.3, .32, .03), (-1.48, .08, .33), WEISS, rot=(0, .05, -.2))]
N(s, "RuheBank")
N([ico(.11, (0, 0, 0), STEIN2, 1, (1.1, .9, .32))], "FlachStein")
def flach(pts, m, z=0.0, d=.012): return prism(pts, d, (0, 0, z), m, plane='XY')
N([flach([(-.3, -.21), (.3, -.21), (.3, .21), (-.3, .21)], PAP)], "Falt0")
N([flach([(-.21, -.15), (.21, -.15), (.21, .15), (-.21, .15)], PAP), flach([(-.21, -.15), (.21, -.15), (.21, .13), (-.21, .13)], WEISS, .014)], "Falt1")
N([flach([(-.2, -.12), (.2, -.12), (0, .17)], PAP), box((.42, .07, .02), (0, -.13, .012), WEISS)], "Falt2")
N([flach([(-.17, 0), (0, -.17), (.17, 0), (0, .17)], WEISS), box((.02, .3, .012), (0, 0, .012), PAP)], "Falt3")
s = []
for q in (-1, 1): s.append(prism([(-.2, .16), (.2, .16), (.11, 0), (-.11, 0)], .02, (q * .055, 0, 0), WEISS)); s[-1].rotation_euler = (0, q * .32, 0)
s += [prism([(-.1, .03), (.1, .03), (0, .27)], .025, (0, 0, 0), PAP), box((.1, .22, .015), (0, 0, .02), WEISS), cyl(.02, .07, (0, .1, .07), GELB, 6), ico(.02, (0, .1, .125), mat("KerzeGlow", (1, .8, .35), emit=(1, .65, .2)))]
N(s, "PapierBoot")
N([cyl(.11, .34, (0, 0, .17), RINDE, 8), cyl(.112, .02, (0, 0, .345), STIRN, 8)], "SchnitzRoh")
N([box((.024, .012, .2), (0, 0, .1), mat("Stahl", (.8, .82, .85), .6, .3), taper=(.4, 1)), cyl(.022, .13, (0, 0, -.05), WD, 6)], "Messer")
HO = STIRN; HD = WM
s = [cyl(.1, .16, (0, 0, .08), HO, 8, r2=.085), ico(.085, (0, .01, .22), HO), ico(.04, (0, .085, .2), HD)]  # Bär
for q in (-1, 1): s += [ico(.03, (q * .06, 0, .3), HO), ico(.012, (q * .03, .085, .245), AUGS), ico(.04, (q * .09, .05, .1), HO)]
N(s, "Schnitz0")
s = [ico(.1, (0, -.02, .08), HO, 1, (.8, 1.3, .8)), ico(.065, (0, .09, .21), HO), box((.05, .07, .02), (0, .165, .2), HD, .005), prism([(-.13, .08), (-.2, .17), (-.1, .13)], .05, (0, 0, 0), HO)]
for q in (-1, 1): s.append(ico(.011, (q * .045, .13, .225), AUGS))
N(s, "Schnitz1")
s = [cyl(.075, .15, (0, 0, .08), HO, 8), ico(.075, (0, .01, .21), HO), ico(.055, (0, .055, .2), WL, 1, (1.1, .7, .8))]  # Affe
for q in (-1, 1): s += [ico(.035, (q * .09, 0, .22), HO, 1, (.5, 1, 1)), ico(.011, (q * .028, .09, .225), AUGS)] + rohr([(q * .07, .02, .14), (q * .12, .06, .06)], .02, HO, 5)
s += rohr([(0, -.07, .04), (0, -.15, .08), (0, -.14, .18)], .016, HO, 5)
N(s, "Schnitz2")
s = [cyl(.095, .17, (0, 0, .085), HO, 8, r2=.07), ico(.07, (0, .01, .2), WL), cyl(.075, .16, (0, 0, .3), HD, 8, r2=.01), prism([(-.075, .2), (.075, .2), (0, .05)], .05, (0, .075, 0), HD, plane='XZ'), ico(.025, (0, .09, .205), HO)]  # Zwerg
N(s, "Schnitz3")
s = [ico(.12, (0, 0, .15), HO, 1, (.5, 1.35, .95)), prism([(-.13, .15), (-.26, .26), (-.22, .15), (-.26, .04)], .04, (0, 0, 0), HD), cyl(.05, .05, (0, 0, .02), HD, 8), box((.03, .1, .07), (0, 0, .28), HD)]  # Fisch
for q in (-1, 1): s.append(ico(.015, (q * .055, .1, .18), AUGS))
N(s, "Schnitz4")
export(os.path.join(M, "einfall168.glb"), out)
if VOR:
    os.makedirs(VOR, exist_ok=True)
    for o in out:
        if not o.name.startswith("Falt"): render_icon(os.path.join(VOR, o.name + ".png"), [o], 220, (0.6, 1.6, 0.6) if o.name not in ("Kapitel3", "Kapitel4") else (.6, -1.6, .5))
