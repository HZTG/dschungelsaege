# vv-mitte: Logbuch, Flaschenpost, zwei neue Ziele für die Kanone (spaet_schiff.gd) und das Wunsch-Brett (wuensche.gd) -> models/schiffsding.glb
# Mit Ordner als Aufruf-Wert: nur Vorschau-Bilder.
from kit183 import *

HOLZ = lin('8a5a34'); HELL = lin('c49a62'); RAND = lin('e0b35a'); EISEN = lin('4a4f58'); PAPIER = lin('f6e8c4'); ROT = lin('c8402f'); KORK = lin('b98a56'); GLAS = lin('6fb58c')
X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
ROSA = [lin('f28ab2'), lin('f7a9c4'), lin('e8679b'), lin('ffd0df')]; WASSER = [lin('4bb3cf'), lin('5fc3da'), lin('3fa3c4')]


def fass(n, r, h, k=14, bauch=1.14):
    prof = [(r, 0), (r * bauch, h * .3), (r * bauch, h * .7), (r, h)]
    for i in range(k):
        a, b = i / k * TAU, (i + 1) / k * TAU; c = hell(HOLZ if i % 2 else lin('96653c'), random.uniform(.92, 1.08))
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            n.viereck((math.cos(a) * r0, math.sin(a) * r0, z0), (math.cos(b) * r0, math.sin(b) * r0, z0), (math.cos(b) * r1, math.sin(b) * r1, z1), (math.cos(a) * r1, math.sin(a) * r1, z1), c)
    for z in (h * .2, h * .8): n.loft([n.ring((0, 0, z - .05 * h), r * (bauch * .97 + .03), k), n.ring((0, 0, z + .05 * h), r * (bauch * .97 + .03), k)], EISEN, False)


# ---- Fass mit aufgeschlagenem Logbuch, dahinter Tintenfass und Feder
n = neu(1)
fass(n, .4, .92); scheibe(n, .92, .4, 14, HELL)
for s in (-1, 1):
    brett(n, (s * .19, .02, .965), X, Y, (.38, .52, .03), ROT); brett(n, (s * .185, .02, .995), Vector((1, 0, s * .06)), Y, (.35, .48, .04), PAPIER)
    for i in range(5): brett(n, (s * .185, -.16 + i * .085, 1.018 + .003), Vector((1, 0, s * .06)), Y, (.25 if i % 2 else .28, .018, .004), lin('8a7656'))
n.rohr([(-.27, -.27, .92), (-.27, -.27, 1.0)], [.05, .045], 7, EISEN); n.blatt((-.27, -.27, .98), (-.3, -.1, 1), .3, .07, (*PAPIER, 1.0), .2, .2, 1)
fertig(n, "Buchfass")
# ---- Flasche mit Korken und Brief, steht auf dem Boden (Ursprung unten)
n = neu(2)
n.loft([n.ring((0, 0, z), r, 9) for z, r in ((0, .055), (.02, .075), (.2, .075), (.255, .03), (.33, .026))], lambda m: hell(GLAS, random.uniform(.92, 1.12)), True)
n.rohr([(0, 0, .32), (0, 0, .37)], [.027, .03], 7, KORK); n.loft([n.ring((0, 0, .06), .078, 9), n.ring((0, 0, .17), .078, 9)], (*lin('ffe9a8'), 0.0), False)
fertig(n, "Flasche")
# ---- Blütenkissen: eine Riesenblüte zum Reinfallen
n = neu(3)
for r, h, k, c in ((3.3, .5, 9, ROSA[2]), (2.7, .95, 8, ROSA[0]), (1.9, 1.35, 7, ROSA[1])):
    for i in range(k):
        a = i / k * 360 + r * 40; m = P(a, r * .35, .1); o = P(a + 90, r * .36); g = P(a, r * .8, h * .75); s = P(a, r, h)
        for v in ((m - o * .5, m + o * .5, g + o, g - o),): n.viereck(*v, hell(c, random.uniform(.95, 1.06))); n.viereck(*v[::-1], hell(c, .82))
        n.tri(g - o, g + o, s, hell(c, 1.05)); n.tri(g + o, g - o, s, hell(c, .85))
for i in range(16): n.klump(P(i * 137, .32 * math.sqrt(i), .42), .34, bunt(lin('ffd54a'), lin('f7b733'), a=.95, b=1.08), .8, .1)
for i in range(6): a = i * 60 + 20; n.blatt(P(a, 1.2, .1), P(a, 1, .3), 3.2, 1.0, (*lin('5f9e3c'), 1.0), .2, .5, 2)
fertig(n, "Bluetenkissen")
# ---- Planschfass: halbes Riesenfass mit Wasser, Leiter und Gummi-Ente
n = neu(4)
R0, H = 2.3, 1.15; K = 20
for i in range(K):
    a, b = i / K * TAU, (i + 1) / K * TAU; c = hell(HOLZ if i % 2 else lin('a06c40'), random.uniform(.92, 1.08))
    q = lambda w, r, z: (math.cos(w) * r, math.sin(w) * r, z); h = H + (.06 if i % 2 else 0)
    n.viereck(q(a, R0 * .95, 0), q(b, R0 * .95, 0), q(b, R0, h), q(a, R0, h), c); n.viereck(q(a, R0, h), q(b, R0, h), q(b, R0 - .16, h), q(a, R0 - .16, h), RAND); n.viereck(q(b, R0 - .16, .5), q(a, R0 - .16, .5), q(a, R0 - .16, h), q(b, R0 - .16, h), hell(c, .8))
for z in (.25, .85): n.loft([n.ring((0, 0, z - .06), R0 * (.965 + z * .03) + .02, K), n.ring((0, 0, z + .06), R0 * (.965 + z * .03) + .03, K)], EISEN, False)
for r0, r1, c in ((R0 - .15, 1.4, WASSER[2]), (1.4, .7, WASSER[0]), (.7, .02, WASSER[1])): n.loft([n.ring((0, 0, .92), r0, K), n.ring((0, 0, .93 + .02 * (r0 < 1)), r1, K)], c, False)
for s in (-1, 1): stange(n, (s * .3, 3.0, 0), (s * .3, 2.2, 1.45), .05, HELL)
for i in range(4): f = .15 + i * .24; m = Vector((0, 3.0 - .8 * f, 1.45 * f)); stange(n, m - X * .3, m + X * .3, .045, HELL)
GELB = lin('ffd23f'); m = Vector((.8, .5, 1.02)); n.kugel(m, .24, 9, 6, GELB, platt=.7); n.kugel(m + Vector((.16, .06, .24)), .14, 8, 5, GELB); n.rohr([m + Vector((.27, .1, .23)), m + Vector((.38, .15, .22))], [.06, .02], 5, lin('f08a24'))
for s in (-1, 1): n.kugel(m + Vector((.25, .06 + s * .08, .3)), .025, 5, 3, lin('22222a'))
fertig(n, "Planschfass")
# ---- Wunsch-Brett: Holztafel auf zwei Pfosten mit Dach und Münz-Schlitz, Schrift kommt aus dem Spiel
n = neu(5)
for s in (-1, 1): stange(n, (s * .78, 0, -.05), (s * .78, 0, 2.02), .075, HOLZ, 7)
for i in range(4): brett(n, (0, .05, .92 + i * .27), X, Vector((0, 0, 1)), (1.72 + .06 * (i % 2), .255, .06), hell(HELL, random.uniform(.94, 1.06)))
for s in (-1, 1): brett(n, (0, s * .17, 2.09), X, Vector((0, 1, -s * .55)), (1.95, .42, .06), hell(ROT, 1.0 if s > 0 else .85))
brett(n, (0, .13, .62), X, Y, (.5, .3, .32), HOLZ); brett(n, (0, .13, .79), X, Y, (.56, .36, .04), RAND); brett(n, (0, .13, .815), X, Y, (.24, .035, .012), lin('22222a'))
fertig(n, "Wunschbrett")

raus(os.path.join(D, "..", "models", "schiffsding.glb"), list(out.values()))
if len(sys.argv) > 1:
    for name in out:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k)
        render_icon(os.path.join(sys.argv[1], name + ".png"), [k], 480, cam_dir=(.5, 1.5, .9)); bpy.data.objects.remove(k)
