# Runde 215: Autogrammstunde (autogramm.gd) und Straßenmusik (strassenmusik.gd) -> models/bandfans215.glb
# Vorne = Blender +Y (Godot -Z), Ursprung = Mitte am Boden.
from kit183 import *

HO, HD, HL = lin("b87a45"), lin("6f4427"), lin("dba566")
ROT, BLAU, GOLD, CREME, NACHT, GRUEN = lin("d2453a"), lin("3c7fc0"), lin("f4be3c"), lin("fbeccb"), lin("34406f"), lin("5ba347")
def tuch(n, z0, z1, b, t, col, k=26):
    """Tischtuch, das unten in Zacken schwingt"""
    def ring(z, auf, zack): return [Vector((math.copysign(min(abs(math.cos(a)) * 1.35, 1.0), math.cos(a)) * (b / 2 + auf), math.copysign(min(abs(math.sin(a)) * 1.35, 1.0), math.sin(a)) * (t / 2 + auf), z - (zack if i % 2 else 0))) for i, a in enumerate(j * TAU / k for j in range(k))]
    n.loft([ring(z0, .05, .07), ring((z0 + z1) / 2, .03, 0), ring(z1, .0, 0), ring(z1 + .012, -.03, 0)], lambda p: hell(col, random.uniform(.92, 1.06)), True)

# ---------------------------------------------------------------- Tisch mit Stempelkissen, Karten und Schild
n = neu(2154)
for x in (-.55, .55):
    for y in (-.22, .22): stange(n, (x * 1.06, y * 1.1, 0), (x, y, .72), .045, HD, 6)
brett(n, (0, 0, .76), (1, 0, 0), (0, 1, 0), (1.4, .72, .07), HO)
tuch(n, .56, .8, 1.34, .66, ROT)
for i in range(3): brett(n, (-.42 + .02 * i, -.05 + .015 * i, .83 + .018 * i), (1, .1 * i, 0), (-.1 * i, 1, 0), (.24, .17, .016), (CREME, GOLD, CREME)[i])
n.rohr([(.4, .02, .81), (.4, .02, .86)], [.17, .17], 14, HD, True, True)
n.rohr([(.4, .02, .85), (.4, .02, .875)], [.14, .14], 14, NACHT, True, True)
n.rohr([(0.02, -.2, .81), (0.02, -.2, .97)], [.07, .06], 9, BLAU, True, False)
for k, c in enumerate((GOLD, GRUEN, ROT)): n.rohr([(.02, -.2, .85), (.02 + .05 * (k - 1), -.2, 1.16)], [.013, .01], 5, c, True, True)
stange(n, (1.25, 0, 0), (1.25, .02, 1.14), .05, HD, 7); n.kugel((1.25, .02, 1.52), .06, 8, 6, GOLD)   # Schild neben dem Tisch: darüber verdeckte es die Gesichter
brett(n, (1.25, .02, 1.3), (1, 0, 0), (0, 0, 1), (.98, .36, .06), HL)
for y in (-.015, .055): brett(n, (1.25, y, 1.3), (1, 0, 0), (0, 0, 1), (.88, .27, .02), CREME)
fertig(n, "Tisch")

# ---------------------------------------------------------------- Stempel (Ursprung = Stempelfläche) und Abdrücke, weiß zum Einfärben
n = neu(2155)
n.rohr([(0, 0, .0), (0, 0, .03)], [.085, .085], 12, NACHT, True, True)
n.rohr([(0, 0, .03), (0, 0, .08), (0, 0, .11), (0, 0, .2), (0, 0, .24)], [.09, .09, .035, .032, .05], 12, HO, True, True)
n.kugel((0, 0, .27), .06, 9, 7, ROT)
fertig(n, "Stempel")
W = (1.0, 1.0, 1.0)
def flach(name, punkte, seed):
    n = neu(seed); mitte = Vector((0, 0, .012)); p = [Vector((x, y, .012)) for x, y in punkte]
    for i in range(len(p)): n.tri(mitte, p[i], p[(i + 1) % len(p)], W)
    fertig(n, name)
flach("Abdruck0", [(math.sin(i * TAU / 10) * (.09 if i % 2 == 0 else .042), math.cos(i * TAU / 10) * (.09 if i % 2 == 0 else .042)) for i in range(10)], 1)
flach("Abdruck1", [(.085 * math.sin(t) ** 3, .0053 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in (i * TAU / 16 for i in range(16))], 2)
flach("Abdruck2", [(math.sin(i * TAU / 20) * (.09 if i % 4 < 2 else .055), math.cos(i * TAU / 20) * (.09 if i % 4 < 2 else .055)) for i in range(20)], 3)

# ---------------------------------------------------------------- offener Gitarrenkoffer für die Münzen, vorne = zu den Leuten
def koffer_umriss(k=22):
    out_ = []
    for i in range(k):
        a = i * TAU / k; x = math.cos(a); y = math.sin(a)
        b = .2 + .1 * max(0, math.cos(a)) + .03 * math.cos(2 * a)     # dicker Bauch rechts
        out_.append((x * .62, y * b))
    return out_
n = neu(2156)
u = koffer_umriss()
n.loft([[Vector((x * f, y * f, z)) for x, y in u] for f, z in ((.93, 0), (1.0, .05), (1.0, .17), (.92, .17), (.9, .06))], lambda p: lin("4a3a5e") if p.z > .01 else HD, True)
n.loft([[Vector((x * .9, y * .9, .065)) for x, y in u]], lin("c33b52"), True)
deckel = [[Vector((x * f, -.2 - h * math.cos(.35) , .09 + (y + .3) * .98 + h * .3)) for x, y in u] for f, h in ((1.0, .0), (1.0, .1), (.92, .14))]
n.loft(deckel, lin("4a3a5e"), True)
n.loft([[Vector((x * .9, -.198, .09 + (y + .3) * .98)) for x, y in reversed(u)]], lin("c33b52"), True)
for x in (-.35, .3): brett(n, (x, .28 if x > 0 else .22, .15), (1, 0, 0), (0, 0, 1), (.07, .06, .03), GOLD)
fertig(n, "Koffer")
n = neu(2157)
n.rohr([(0, 0, 0), (0, 0, .02)], [.055, .055], 10, GOLD, True, True)
n.rohr([(0, 0, .02), (0, 0, .024)], [.036, .036], 10, hell(GOLD, .72), True, True)
fertig(n, "Muenze")
# kleine Spieldose, die den Takt gibt: Kiste mit Kurbel und Trichter
n = neu(2158)
brett(n, (0, 0, .16), (1, 0, 0), (0, 1, 0), (.36, .3, .3), HO); brett(n, (0, 0, .33), (1, 0, 0), (0, 1, 0), (.42, .36, .04), HD)
for x in (-.12, .12):
    for y in (-.1, .1): n.kugel((x, y, .02), .035, 7, 5, HD)
n.rohr([(-.05, 0, .34), (-.05, 0, .46), (-.02, .08, .56)], [.03, .03, .04], 8, GOLD, True, False)
n.loft([n.ring(Vector((-.02, .08, .56)) + Vector((.1, .8, .5)).normalized() * t, r, 12, 0, Vector((.1, .8, .5)).normalized()) for t, r in ((0, .045), (.1, .07), (.2, .12), (.27, .2))], lambda p: GOLD, False)
n.loft([list(reversed(n.ring(Vector((-.02, .08, .56)) + Vector((.1, .8, .5)).normalized() * t, r, 12, 0, Vector((.1, .8, .5)).normalized()))) for t, r in ((0, .04), (.1, .065), (.2, .115), (.27, .2))], lambda p: hell(GOLD, .7), False)
fertig(n, "Spieldose")
n = neu(2159)
stange(n, (0, 0, 0), (.07, 0, 0), .014, lin("8a8f99"), 6); stange(n, (.07, 0, 0), (.07, 0, .1), .014, lin("8a8f99"), 6); stange(n, (.07, 0, .1), (.14, 0, .1), .022, ROT, 7)
fertig(n, "Kurbel")
print({k: len(o.data.polygons) for k, o in out.items()})
raus(os.path.join(D, "..", "models", "bandfans215.glb"), list(out.values()))
if len(sys.argv) > 1:
    out["Stempel"].matrix_world = T((1.3, 0, 0)) @ Matrix.Scale(2, 4); out["Koffer"].matrix_world = T((0, 1.4, 0)); out["Spieldose"].matrix_world = T((-1.4, .8, 0)); out["Kurbel"].matrix_world = T((-1.2, .8, .2)); out["Muenze"].matrix_world = T((1.2, .8, 0)) @ Matrix.Scale(2, 4)
    for i in range(3): out["Abdruck%d" % i].matrix_world = T((1.1 + i * .3, 1.4, 0))
    bpy.context.view_layer.update()
    render_icon(os.path.join(sys.argv[1], "fans.png"), list(out.values()), 900, cam_dir=(.5, 1.7, .8))
