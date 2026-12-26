# Runde 204: der Wunsch-Abend der Band (wunschabend.gd) und der Hut fürs Trinkgeld (bandhut.gd) -> models/wunsch204.glb
# Acht Geschenke der Gäste (stehen auf der Bühne und bewegen sich im Takt), das Wunsch-Schild am Stiel, der Hut mit Münzen.
# Netz-Baukasten wie art/kuckuck.py: vorne = Blender +Y (Godot -Z). Aufruf: python art/wunsch204.py [Ordner für Vorschau-Bilder]
from kit183 import *

HOLZ = lin('a8743f'); HOLZ2 = lin('77492a'); HELLH = lin('e8bf86'); GOLD = lin('f3bd3c'); GOLD2 = lin('c98a24'); ROT = lin('d2453a'); ROT2 = lin('a8322c'); GELB = lin('f4cb45'); BLAU = lin('3f86cf'); LILA = lin('8e55cf')
GRUEN = lin('4fae58'); GRUEN2 = lin('378a48'); CREME = lin('f8eacb'); WEISS = lin('fff8ea'); DUNKEL = lin('241a1c'); TERRA = lin('c8683e'); TERRA2 = lin('a34f2e'); TUERK = lin('2fb0a6'); SILBER = lin('c4d0dc'); SCHW = lin('33343c'); ROSA = lin('ef7f96'); ORANGE = lin('ee8a35')
X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
def dreh(n, liste, col, k=12, m=(0, 0)): n.loft([n.ring((m[0], m[1], z), r, k) for r, z in liste], col, True, True)
def flach(n, r, d, m, achse, col, k=12): n.loft([n.ring(Vector(m) - Vector(achse) * d / 2, r, k, 0, achse), n.ring(Vector(m) + Vector(achse) * d / 2, r, k, 0, achse)], col, True, True)

n = neu(1)                    # Spiegelkugel, Ursprung oben am Haken
n.kugel((0, 0, -.72), .5, 16, 11, lambda p: hell(random.choice((SILBER, SILBER, WEISS, TUERK, ROSA, GELB)), random.uniform(.75, 1.15)))
flach(n, .13, .1, (0, 0, -.2), HOCH, GOLD, 8); stange(n, (0, 0, -.2), (0, 0, .5), .025, SCHW, 5); fertig(n, "Spiegelkugel")
n = neu(2)                    # Topf vom Kaktus
dreh(n, [(.24, 0), (.33, .34), (.38, .35), (.38, .46), (.31, .46), (.31, .42)], bunt(TERRA, TERRA2), 11); fertig(n, "KaktusTopf")
n = neu(3)                    # Kaktus mit Sonnenbrille, Ursprung am Fuß
def rippe(p): return hell(GRUEN if int(math.atan2(p.y, p.x) * 2.6 + 9) % 2 else GRUEN2, random.uniform(.92, 1.1))
n.rohr([(0, 0, 0), (0, 0, .35), (0, 0, .8), (0, 0, 1.02), (0, 0, 1.12)], [.22, .27, .26, .18, .05], 12, rippe)
for s, z in ((-1, .4), (1, .55)): n.rohr([(s * .2, 0, z), (s * .44, 0, z + .02), (s * .5, 0, z + .16), (s * .5, 0, z + .4), (s * .5, 0, z + .47)], [.1, .11, .12, .1, .03], 8, rippe)
for s in (-1, 1): flach(n, .1, .05, (s * .115, .26, .78), Y, DUNKEL, 9)
brett(n, (0, .27, .81), X, Y, (.42, .04, .04), DUNKEL)
n.rohr([(-.1, .265, .56), (0, .285, .51), (.1, .265, .56)], [.02, .03, .02], 5, DUNKEL)
for a in range(5): n.blatt((0, 0, 1.1), (math.cos(a * 1.257), math.sin(a * 1.257), .5), .24, .15, ROSA, .2)
fertig(n, "Kaktus")
n = neu(4)                    # goldenes Mikrofon auf dem Ständer
dreh(n, [(.3, 0), (.27, .07), (.06, .12)], bunt(GOLD2, GOLD), 12); stange(n, (0, 0, .1), (0, 0, 1.25), .035, GOLD, 7); flach(n, .06, .08, (0, 0, .85), HOCH, GOLD2, 8)
n.rohr([(0, -.02, 1.22), (0, .03, 1.34), (0, .06, 1.62), (0, .07, 1.72)], [.09, .15, .16, .08], 10, lambda p: hell(GOLD if int(p.z * 16) % 2 else GOLD2, random.uniform(.95, 1.15)))
brett(n, (0, .2, 1.5), HOCH, X, (.26, .06, .05), WEISS); fertig(n, "Goldmikro")
for i, s in enumerate((-1, 1)):   # zwei Gummistiefel, Ursprung an der Hacke
    n = neu(5 + i)
    n.rohr([(0, 0, .12), (0, 0, .3), (0, -.02, .62)], [.15, .14, .17], 9, bunt(GELB)); flach(n, .185, .07, (0, -.02, .62), HOCH, ORANGE, 9)
    n.rohr([(0, -.08, .13), (0, .14, .13), (0, .33, .1)], [.15, .15, .1], 8, bunt(GELB)); brett(n, (0, .12, .025), Y, X, (.6, .28, .05), ORANGE, .95)
    n.klump((s * .13, .02, .42), .06, ROT, .6, .05); fertig(n, "Stiefel" + "LR"[i])
n = neu(7)                    # Metronom
dreh(n, [(.42, 0), (.4, .08), (.33, .1), (.14, 1.0), (.1, 1.06)], bunt(HOLZ, HOLZ2), 4); brett(n, (0, .235, .5), (1, 0, 0), (0, 1, .27), (.2, .03, .62), CREME, .6); n.klump((0, 0, 1.12), .09, GOLD, 1, .04); fertig(n, "Metronom")
n = neu(8); stange(n, (0, 0, 0), (0, 0, .82), .022, SILBER, 5); brett(n, (0, 0, .62), X, Y, (.17, .07, .13), GOLD, .75); fertig(n, "MetronomPendel")
n = neu(9)                    # Blubber-Lampe: Fuß und Deckel, Glas leuchtet
dreh(n, [(.27, 0), (.2, .12), (.13, .26), (.2, .4)], bunt(LILA), 11); dreh(n, [(.13, 1.12), (.09, 1.2), (.03, 1.32)], bunt(LILA), 11)
n.loft([n.ring((0, 0, z), r, 11) for z, r in ((.4, .195), (.7, .2), (1.12, .125))], glut(lin('ff9a5c'), .75), False); fertig(n, "Blubberlampe")
n = neu(10); n.klump((0, 0, 0), .09, glut(lin('fff0a0')), 1.15, .08); fertig(n, "Blubb")
n = neu(11)                   # Grammofon: Kasten und Trichter
brett(n, (0, 0, .2), X, Y, (.72, .66, .4), HOLZ, .94); brett(n, (0, 0, .03), X, Y, (.82, .76, .06), HOLZ2); stange(n, (.36, .1, .2), (.52, .1, .2), .025, SILBER, 5); stange(n, (.52, .1, .2), (.52, .1, .36), .025, SILBER, 5)
n.rohr([(0, -.3, .4), (0, -.42, .75), (0, -.3, 1.0), (0, .0, 1.15), (0, .22, 1.24), (0, .3, 1.27)], [.05, .06, .09, .17, .34, .46], 11, lambda p: hell(GOLD if int(math.atan2(p.z - 1.2, p.x) * 1.75 + 9) % 2 else ROT, random.uniform(.93, 1.1)), False)
fertig(n, "Grammofon")
n = neu(12); flach(n, .27, .03, (0, 0, 0), HOCH, SCHW, 16); flach(n, .1, .04, (0, 0, 0), HOCH, ROT, 10); brett(n, (.19, 0, .02), X, Y, (.1, .02, .01), WEISS); fertig(n, "Schallplatte")
n = neu(13)                   # Aufzieh-Frosch, Becken extra
n.rohr([(0, 0, 0), (0, 0, .3), (0, .02, .52)], [.26, .3, .2], 10, lambda p: hell(CREME if p.y > .14 and p.z < .5 else GRUEN, random.uniform(.92, 1.1)))
n.kugel((0, .05, .72), .29, 10, 6, bunt(GRUEN), platt=.8)
for s in (-1, 1):
    n.kugel((s * .16, .1, .95), .12, 8, 5, bunt(GRUEN)); n.klump((s * .17, .2, .97), .075, WEISS, 1, .02); n.klump((s * .17, .26, .97), .04, DUNKEL, 1, .02)
    n.rohr([(s * .22, 0, .1), (s * .4, .1, .08), (s * .36, .32, .04)], [.12, .1, .05], 6, bunt(GRUEN2))
n.rohr([(-.18, .29, .68), (0, .345, .62), (.18, .29, .68)], [.02, .025, .02], 5, DUNKEL)
stange(n, (0, -.25, .4), (0, -.42, .4), .03, GOLD2, 5); brett(n, (0, -.44, .4), X, HOCH, (.24, .12, .04), GOLD); fertig(n, "Trommelfrosch")
n = neu(14); stange(n, (0, 0, 0), (0, .3, .02), .05, GRUEN, 6); flach(n, .2, .03, (.03, .36, .02), X, GOLD, 12); flach(n, .06, .06, (.03, .36, .02), X, GOLD2, 8); fertig(n, "FroschArm")
n = neu(15)                   # Wunsch-Schild am Stiel (Ursprung = Hand), Bild und Titel klebt das Spiel darauf
stange(n, (0, 0, -.45), (0, 0, .95), .035, HOLZ2, 6)
for i, w in enumerate((1.12, 1.18, 1.1, 1.16)): brett(n, (0, .05, .82 + i * .26), X, Y, (w, .06, .25), hell(HELLH, random.uniform(.93, 1.05)))
for s in (-1, 1): brett(n, (s * .47, .0, 1.2), HOCH, Y, (1.02, .05, .08), HOLZ2)
for x in (-.47, .47):
    for z in (.82, 1.6): flach(n, .03, .03, (x, .09, z), Y, GOLD2, 6)
fertig(n, "Wunschschild")
n = neu(16)                   # der Hut fürs Trinkgeld, umgedreht auf einer kleinen Kiste
brett(n, (0, 0, .2), X, Y, (.8, .62, .4), HOLZ, .97)
for x in (-.3, 0, .3): brett(n, (x, .32, .2), HOCH, Y, (.36, .03, .22), hell(HELLH, random.uniform(.85, 1.0)))
n.loft([n.ring((0, 0, z), r, 14) for z, r in ((.42, .2), (.44, .27), (.7, .33))], bunt(ROT2), False, True); n.loft([n.ring((0, 0, z), r, 14) for z, r in ((.55, .305), (.64, .33))], bunt(GELB), False)
n.loft([n.ring((0, 0, z), r, 14) for z, r in ((.7, .33), (.74, .5), (.77, .51), (.74, .32), (.47, .24))], bunt(ROT, ROT2), True); fertig(n, "Trinkhut")
def muenze(n, m, a, r=.075): flach(n, r, .025, m, a, bunt(GOLD, GOLD2, a=.95), 8)
n = neu(17); muenze(n, (0, 0, 0), Y, .085); fertig(n, "Muenze")
for i, (m, h, r) in enumerate(((10, .1, .16), (22, .2, .2), (40, .32, .23))):
    n = neu(18 + i); dreh(n, [(.25, .47), (.27, .5 + h * .4), (r * .6, .5 + h)], bunt(GOLD2), 11)
    for k in range(m):
        a = random.random() * TAU; q = math.sqrt(random.random()); muenze(n, (math.cos(a) * q * .25, math.sin(a) * q * .25, .52 + h * (1.05 - q)), (random.uniform(-.6, .6), random.uniform(-.6, .6), 1))
    fertig(n, "Haufen%d" % (i + 1))

T = Matrix.Translation; R = Matrix.Rotation; EINS = Matrix.Identity(4)
raus(os.path.join(D, "..", "models", "wunsch204.glb"), list(out.values()))
bild = [("Spiegelkugel", T((-3.2, 0, 1.5))), ("KaktusTopf", T((-2.3, 0, 0))), ("Kaktus", T((-2.3, 0, .4))), ("Goldmikro", T((-1.5, 0, 0))), ("StiefelL", T((-.95, 0, 0))), ("StiefelR", T((-.6, 0, 0)) @ R(.3, 4, 'X')), ("Metronom", T((.05, 0, 0))), ("MetronomPendel", T((.05, .25, .2)) @ R(.4, 4, 'Y')),
        ("Blubberlampe", T((.8, 0, 0))), ("Grammofon", T((1.6, 0, 0))), ("Schallplatte", T((1.6, .08, .43))), ("Trommelfrosch", T((2.6, 0, 0))), ("FroschArm", T((2.35, .1, .42)) @ R(-.5, 4, 'Z')), ("FroschArm", T((2.85, .1, .42)) @ R(.5, 4, 'Z')), ("Wunschschild", T((3.8, 0, .4))), ("Trinkhut", T((5.0, 0, 0))), ("Haufen2", T((5.0, 0, 0)))]
if len(sys.argv) > 1:
    objs = []
    for name, xf in bild:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    for i in range(3):
        render_icon(os.path.join(sys.argv[1], "w%d.png" % i), [o for o in objs if -3.8 + i * 3.1 < o.matrix_world.translation.x <= -.7 + i * 3.1], 640, cam_dir=(.35, 1.6, .45))
