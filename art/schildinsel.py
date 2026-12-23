# Update 172 (v_40): die Wandernde Insel, eine Schildkröte mit einem Dorf auf dem Panzer (schildinsel.gd) -> models/schildinsel.glb
# Netz-Baukasten wie art/riese.py. Kopf = Blender +Y (Godot -Z), der Steg zum Ufer liegt rechts (+X). Boden im Dorf: z 3.15, Wasser: z -0.45.
import os, sys, math, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Insel"); M.use_nodes = True
fa = M.node_tree.nodes.new("ShaderNodeVertexColor"); fa.layer_name = "Col"
M.node_tree.links.new(fa.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
out = {}


def neu(seed): random.seed(seed); return Netz()
def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def glut(c): return (*c, 0.0)
def bunt(c, a=.88, b=1.12): return lambda *_: hell(c, random.uniform(a, b))
def fertig(n, name): out[name] = n.obj(name, M)
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)


PANZ = lin('4f8a5a'); PANZ2 = lin('86b85a'); RAND = lin('c98f3a'); HAUT = lin('6fa3a0'); HAUT2 = lin('4f7f82'); BAUCH = lin('e6d9a4'); GRAS = lin('77a63e'); GRAS2 = lin('568c38'); SAND = lin('d9bf86')
HOLZ = lin('a8743f'); HOLZ2 = lin('77492a'); HELLH = lin('e0b272'); LAUB = lin('4d9a43'); LAUB2 = lin('3a7a3c'); STEIN = lin('9a978c'); CREME = lin('f4e3c0'); DUNKEL = lin('2b1c16'); WARM = glut(lin('ffc861')); WASSER = lin('5fc6d8')
ROT = lin('d9492f'); GELB = lin('f2c944'); BLAU = lin('4b86c8'); LILA = lin('a978d8'); ROSA = lin('ef8f7a'); WEISS = lin('fff6e6')
H = 3.15
A, B = 14.0, 17.0


def ell(f, z, k=28): return [Vector((math.cos(i / k * TAU) * A * f, math.sin(i / k * TAU) * B * f, z)) for i in range(k)]


# ================================================================ Panzer mit Dorf
n = neu(1)
def schuppe(p):
    w = int((math.atan2(p.y / B, p.x / A) / TAU + .5) * 14); return hell(PANZ if (w + int(p.z * 1.4)) % 2 else PANZ2, random.uniform(.93, 1.07))
n.loft([ell(.8, -1.4), ell(.97, -.7), ell(1.0, .1)], bunt(BAUCH), False, True)
n.loft([ell(1.0, .1), ell(1.0, .8), ell(.95, 1.7), ell(.87, 2.6), ell(.79, H)], schuppe, False)
n.loft([ell(.79, H), ell(.5, H + .02), ell(.2, H + .03)], lambda p: hell(GRAS if random.random() < .7 else GRAS2, random.uniform(.92, 1.08)), True)
for i in range(28):                      # Rand-Schuppen und Moos
    a = (i + .5) / 28 * TAU; m = Vector((math.cos(a) * A * 1.02, math.sin(a) * B * 1.02, .5))
    if abs(math.atan2(m.y, m.x)) > .12: n.klump(m, random.uniform(.95, 1.15), hell(RAND, random.uniform(.88, 1.12)), .5, .1)
    if i % 3 == 0: n.klump((math.cos(a) * A * .9, math.sin(a) * B * .9, 2.2), random.uniform(.5, .9), hell(GRAS, random.uniform(.85, 1.1)), .5)
def platte(m, r, col, k=9): n.loft([n.ring((m[0], m[1], H + .02), r, k, random.random()), n.ring((m[0], m[1], H + .1), r * .92, k, random.random() * .1)], bunt(col, .93, 1.07), True)
for i in range(6): platte((10.2 - i * 1.7, math.sin(i * 1.1) * .5), .75, STEIN)      # Weg vom Steg zum Dorfplatz
platte((-1.0, .3), 3.3, SAND, 16)
for a in (100, 165, 235, 300):
    for k in range(3): r = 3.6 + k * 1.35; platte((-1 + math.cos(math.radians(a)) * r, .3 + math.sin(math.radians(a)) * r), .5, STEIN)
# Hütten: runde Wände, Dach wie ein kleiner Panzer
HUETTEN = [(-4.2, 8.3, 1.9, ROT, 285), (-7.4, 3.2, 2.0, BLAU, 340), (-5.2, -6.4, 1.8, GELB, 50), (2.6, -9.0, 1.9, LILA, 100)]
for x, y, r, farbe, w in HUETTEN:
    n.loft([n.ring((x, y, H), r, 12), n.ring((x, y, H + 1.9), r * .95, 12)], lambda p: hell(CREME, random.uniform(.9, 1.04)), False)
    for i in range(12): a = i / 12 * TAU; stange(n, (x + math.cos(a) * r, y + math.sin(a) * r, H), (x + math.cos(a) * r * .97, y + math.sin(a) * r * .97, H + 1.95), .1, HOLZ2, 5)
    n.loft([n.ring((x, y, H + 1.75), r * 1.35, 12), n.ring((x, y, H + 2.0), r * 1.32, 12), n.ring((x, y, H + 2.8), r * .95, 12), n.ring((x, y, H + 3.4), r * .4, 12), n.ring((x, y, H + 3.55), .1, 12)],
           lambda p, f=farbe, x=x, y=y: hell(f, (1.12 if int((math.atan2(p.y - y, p.x - x) / TAU + .5) * 12) % 2 else .86) * random.uniform(.95, 1.05)), True, True)
    d = Vector((math.cos(math.radians(w)), math.sin(math.radians(w)), 0)); q = Vector((-d.y, d.x, 0)); m = Vector((x, y, H)) + d * (r + .02)
    ecken = [m - q * .5, m + q * .5, m + q * .5 + Vector((0, 0, 1.15)), m + Vector((0, 0, 1.5)), m - q * .5 + Vector((0, 0, 1.15))]
    aus = [e + d * .1 for e in ecken]
    for i in range(5): n.tri(aus[i], aus[(i + 1) % 5], m + d * .1 + Vector((0, 0, .7)), HOLZ); n.viereck(ecken[i], ecken[(i + 1) % 5], aus[(i + 1) % 5], aus[i], HOLZ2)
    n.klump(m + d * .16 + q * .3 + Vector((0, 0, .7)), .07, GELB, 1, .05)
    for s in (-1, 1):
        dd = Vector((math.cos(math.radians(w + s * 58)), math.sin(math.radians(w + s * 58)), 0)); f = Vector((x, y, H + 1.15)) + dd * (r + .03); n.klump(f, .27, WARM, 1, .05)
        qq = Vector((-dd.y, dd.x, 0)); stange(n, f - qq * .36 - Vector((0, 0, .32)), f + qq * .36 - Vector((0, 0, .32)), .08, HOLZ, 5)
        for t in (-.2, 0, .2): n.klump(f + qq * t - Vector((0, 0, .2)) + dd * .06, .09, random.choice((ROT, LILA, GELB)), 1, .1)
    stange(n, (x, y, H + 3.4), (x, y, H + 4.1), .04, HOLZ2, 5); n.tri((x, y, H + 4.1), (x + .5, y, H + 3.95), (x, y, H + 3.8), farbe); n.tri((x, y, H + 3.8), (x + .5, y, H + 3.95), (x, y, H + 4.1), farbe)
# Palmen
for x, y, h, kx in ((-8.6, -2.4, 4.2, -.8), (3.6, 9.6, 4.8, .9), (6.2, -6.4, 3.9, .8), (-8.9, -5.6, 3.4, -.7)):
    n.rohr([(x, y, H - .1), (x + kx * .3, y, H + h * .5), (x + kx, y, H + h)], [.3, .2, .16], 7, bunt(HOLZ, .8, 1.1))
    for i in range(8): a = i / 8 * TAU; n.blatt((x + kx, y, H + h), (math.cos(a), math.sin(a), .55), 2.3, .7, LAUB if i % 2 else LAUB2, .25, 1.3, 3)
    for i in range(3): a = i * 2.1; n.klump((x + kx + math.cos(a) * .25, y + math.sin(a) * .25, H + h - .15), .19, HOLZ2, 1, .08)
# Marktstand (Oma Kröt steht davor), Feuerstelle mit Topf, Leuchtpfähle, Wimpel
sx, sy = 5.0, 5.0
for dx in (-1.3, 1.3):
    for dy in (-.6, .6): stange(n, (sx + dx, sy + dy, H), (sx + dx, sy + dy, H + 2.2 + .25 * (dy < 0)), .08, HOLZ2, 5)
n.loft([[Vector((sx + dx, sy + dy, z)) for dx, dy in ((-1.4, -.5), (1.4, -.5), (1.4, .5), (-1.4, .5))] for z in (H + .85, H + 1.0)], bunt(HELLH), True, True)
for i in range(6):
    x0, x1 = sx - 1.6 + i * 3.2 / 6, sx - 1.6 + (i + 1) * 3.2 / 6; c = ROT if i % 2 else CREME
    a, b, c1, d1 = (x0, sy - .95, H + 2.35), (x1, sy - .95, H + 2.35), (x1, sy + .85, H + 2.1), (x0, sy + .85, H + 2.1); n.viereck(a, b, c1, d1, c); n.viereck(d1, c1, b, a, hell(c, .8))
for i, c in enumerate((ROT, GELB, LILA, ROSA, BLAU)): n.klump((sx - 1.0 + i * .5, sy - .05, H + 1.16), .2, c, 1, .08)
for i in range(8): a = i / 8 * TAU; n.klump((-1 + math.cos(a) * .75, .3 + math.sin(a) * .75, H + .18), .22, bunt(STEIN), .8)
for a in (0.5, 2.6, 4.7): stange(n, (-1 + math.cos(a) * .6, .3 + math.sin(a) * .6, H + .1), (-1, .3, H + .45), .1, HOLZ2, 5)
n.klump((-1, .3, H + .32), .3, WARM, 1.3, .2)
pf = [(8.8, 2.6), (8.8, -2.6), (1.5, 6.5), (-6.0, -1.6), (0.4, -5.4)]
for x, y in pf: stange(n, (x, y, H), (x, y, H + 2.3), .08, HOLZ2, 6); n.klump((x, y, H + 2.5), .24, WARM, 1.2, .05); n.klump((x, y, H + 2.8), .2, HOLZ2, .5, .05)
def wimpel(a, b, k=9):
    a, b = Vector(a), Vector(b); alt = a
    for i in range(1, k + 1):
        t = i / k; p = a.lerp(b, t) - Vector((0, 0, math.sin(t * math.pi) * .5)); n.rohr([alt, p], [.025, .025], 3, HOLZ2, False)
        c = (ROT, GELB, BLAU, LILA)[i % 4]; m = (alt + p) / 2; u = m - Vector((0, 0, .4)); n.tri(alt, p, u, c); n.tri(p, alt, u, c); alt = p
wimpel((8.8, 2.6, H + 2.4), (1.5, 6.5, H + 2.4)); wimpel((1.5, 6.5, H + 2.4), (-6.0, -1.6, H + 2.4), 13); wimpel((-6.0, -1.6, H + 2.4), (.4, -5.4, H + 2.4)); wimpel((.4, -5.4, H + 2.4), (8.8, -2.6, H + 2.4), 11)
# Geländer rund ums Dorf, am Steg offen
k = 40; alt = None
for i in range(k + 1):
    a = i / k * TAU; p = Vector((math.cos(a) * A * .775, math.sin(a) * B * .775, H))
    if abs(math.atan2(p.y, p.x)) < .2: alt = None; continue
    stange(n, p, p + Vector((0, 0, .85)), .07, HOLZ2, 5)
    if alt is not None: stange(n, alt + Vector((0, 0, .75)), p + Vector((0, 0, .75)), .05, HELLH, 4)
    alt = p
for i in range(60):                      # Gras und Blumen
    a = random.random() * TAU; f = random.uniform(.35, .74); p = Vector((math.cos(a) * A * f, math.sin(a) * B * f, H))
    if p.x > 5 and abs(p.y) < 2.2 or any((p - Vector((x, y, H))).length < r + .9 for x, y, r, *_ in HUETTEN) or (p - Vector((sx, sy, H))).length < 2.2 or (p - Vector((-1, .3, H))).length < 3.6: continue
    n.blatt(p, (random.uniform(-.4, .4), .1, 1), .45, .12, GRAS2, .2, .2, 1); n.klump(p + Vector((.1, 0, .42)), .12, random.choice((GELB, LILA, WEISS, ROSA)), .8, .05)
fertig(n, "Panzer")
n = neu(2)                               # Steg zum Ufer: von x 10.6 (Dorf) bis x 18.6 (Sand), nur wenn sie angelegt hat
for i in range(14):
    t = i / 13; x = 10.7 + 7.9 * t; z = H + .06 - (H - .02) * t; n.loft([[Vector((x + dx, dy, z + dx * -.39)) for dx, dy in ((-.26, -1.2), (.26, -1.2), (.26, 1.2), (-.26, 1.2))] for z in (z - .1, z)], bunt(HOLZ), True, True)
for s in (-1, 1):
    stange(n, (10.6, s * 1.05, H - .1), (18.6, s * 1.05, -.15), .13, HOLZ2, 6)
    p = [Vector((10.7 + 7.9 * t, s * 1.15, H - (H - .02) * t)) for t in (.02, .34, .66, .98)]
    for q in p: stange(n, q, q + Vector((0, 0, 1.0)), .07, HOLZ2, 5)
    n.rohr([q + Vector((0, 0, .92)) for q in p], [.045] * 4, 4, HELLH)
fertig(n, "Steg")
# ================================================================ Kopf: Ursprung am Halsansatz (0, 15.2, 0.4)
n = neu(3)
n.rohr([(0, -1.6, -.3), (0, 1.2, .2), (0, 3.6, 1.3), (0, 5.2, 2.4)], [2.6, 2.4, 2.1, 1.9], 12, lambda p: hell(HAUT if random.random() < .75 else HAUT2, random.uniform(.92, 1.08)))
n.loft([[Vector((math.cos(a) * w, 6.4 + y, 3.1 + math.sin(a) * h)) for a in [k / 14 * TAU for k in range(14)]] for y, w, h in ((-2.4, 1.5, 1.4), (-1.3, 2.6, 2.1), (.4, 2.8, 2.3), (2.0, 2.4, 1.9), (3.1, 1.6, 1.3), (3.5, .8, .7))], lambda p: hell(BAUCH if p.z < 2.2 else HAUT, random.uniform(.92, 1.08)), True, True)
n.rohr([(-2.35, 7.6, 2.5), (-1.5, 9.4, 2.35), (0, 10.0, 2.45), (1.5, 9.4, 2.35), (2.35, 7.6, 2.5)], [.11] * 5, 5, HAUT2, False)
for x in (-1, 1):
    n.kugel((x * 2.1, 7.5, 4.1), .95, 12, 7, WEISS); n.klump((x * 2.55, 8.15, 4.15), .52, lin('c98f3a'), 1, .03); n.klump((x * 2.75, 8.45, 4.18), .32, DUNKEL, 1, .03); n.klump((x * 2.85, 8.6, 4.45), .11, WEISS, 1, .02)
    n.klump((x * .5, 9.75, 3.3), .16, HAUT2, 1, .03); n.klump((x * 2.25, 8.5, 2.9), .42, ROSA, .7, .04)
for i in range(16): a = random.random() * TAU; f = random.random() ** .5; n.klump((math.cos(a) * 1.7 * f, 6.0 + math.sin(a) * 1.6 * f, 5.3 - f * .35), random.uniform(.4, .75), hell(GRAS, random.uniform(.85, 1.12)), .6)
n.rohr([(0, 5.8, 5.3), (.15, 5.8, 6.3), (.05, 5.7, 7.2)], [.18, .13, .1], 6, HOLZ)
for i in range(7): a = i / 7 * TAU; n.blatt((.05, 5.7, 7.2), (math.cos(a), math.sin(a), .5), 1.4, .45, LAUB if i % 2 else LAUB2, .25, 1.2, 2)
fertig(n, "Kopf")
n = neu(4)
for x in (-1, 1): n.kugel((x * 2.12, 7.52, 4.1), 1.02, 12, 7, bunt(HAUT, .9, 1.0)); n.rohr([(x * 1.6, 8.35, 3.95), (x * 2.5, 8.5, 3.75), (x * 3.05, 7.9, 3.95)], [.07] * 3, 4, DUNKEL, False)
fertig(n, "Lider")
def flosse(name, l, seed):
    n = neu(seed)
    n.loft([[Vector((x, y0 + math.cos(a) * b, z + math.sin(a) * h)) for a in [k / 8 * TAU for k in range(8)]] for x, y0, b, h, z in ((0, 0, 1.6, .9, 0), (l * .35, .5, 1.9, .55, -.2), (l * .7, -.4, 1.5, .4, -.35), (l, -1.8, .6, .2, -.45))], lambda p: hell(HAUT if random.random() < .7 else HAUT2, random.uniform(.9, 1.1)), True)
    fertig(n, name)
flosse("Flosse", 8.0, 5); flosse("FlosseH", 4.5, 6)
# ================================================================ Dorfbewohner: kleine Schildkröten auf zwei Beinen (1.3 hoch), schauen nach +Y
def kroet(name, seed, hut, panzer):
    n = neu(seed)
    for x in (-.2, .2): stange(n, (x, 0, 0), (x, 0, .35), .13, HAUT, 6); n.klump((x, .09, .06), .17, HAUT, .6, .04)
    n.kugel((0, .05, .62), .36, 9, 6, BAUCH); n.kugel((0, -.14, .66), .44, 9, 6, lambda p: hell(panzer if (int(p.z * 7) + int(p.x * 7 + 9)) % 2 else hell(panzer, 1.25), random.uniform(.95, 1.05)))
    for s in (-1, 1): n.rohr([(s * .34, .05, .78), (s * .52, .16, .6), (s * .48, .32, .5)], [.09, .08, .07], 6, HAUT)
    n.kugel((0, .12, 1.18), .3, 10, 6, bunt(HAUT, .95, 1.05))
    for s in (-1, 1): n.kugel((s * .14, .34, 1.25), .09, 7, 4, WEISS); n.klump((s * .14, .415, 1.25), .045, DUNKEL, 1, .02); n.klump((s * .2, .36, 1.1), .045, ROSA, .7, .02)
    n.rohr([(-.1, .39, 1.06), (0, .42, 1.03), (.1, .39, 1.06)], [.015] * 3, 4, DUNKEL, False)
    if hut == "tuch":
        n.kugel((0, .08, 1.24), .34, 10, 6, bunt(ROT, .92, 1.08), .52, 1.0); n.klump((0, -.24, 1.2), .12, ROT, 1, .1); n.rohr([(.5, .34, 0), (.48, .34, .95), (.36, .36, 1.05)], [.035] * 3, 5, HOLZ2)
        for s in (-1, 1): n.loft([n.ring((s * .14, .44, 1.25), .11, 8, 0, (0, 1, 0)), n.ring((s * .14, .45, 1.25), .085, 8, 0, (0, 1, 0))], GELB, False)
    elif hut == "stroh":
        n.loft([n.ring((0, .1, 1.36), .52, 10), n.ring((0, .1, 1.42), .3, 10), n.ring((0, .1, 1.66), .2, 10)], bunt(GELB, .85, 1.05), True, True)
    else:
        n.blatt((0, .1, 1.44), (.1, .3, 1), .45, .25, LAUB, .2, .8, 2)
    fertig(n, name)
kroet("Oma", 7, "tuch", lin('8a5a9e')); kroet("Fischer", 8, "stroh", PANZ); kroet("Kind", 9, "blatt", lin('d98a3a'))
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "schildinsel.glb"), list(out.values()))


def lage(name, p, w=0.0, sp=1.0):
    k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.location = p; k.rotation_euler = (0, 0, math.radians(w)); k.scale = (sp, 1, 1); return k
if len(sys.argv) > 1:
    alles = [lage("Panzer", (0, 0, 0)), lage("Steg", (0, 0, 0)), lage("Kopf", (0, 15.2, .4)), lage("Flosse", (11, 9, 0), 15), lage("Flosse", (-11, 9, 0), -15, -1), lage("FlosseH", (9.5, -12, 0), -20), lage("FlosseH", (-9.5, -12, 0), 20, -1)]
    alles += [lage("Oma", (5, 3.4, H), 180, 1), lage("Fischer", (-3, -2.4, H), 0), lage("Kind", (1.4, 1.4, H), 90)]
    render_icon(os.path.join(sys.argv[1], "insel.png"), alles, 900, cam_dir=(1.3, 1.5, .9))
    render_icon(os.path.join(sys.argv[1], "oma.png"), [out["Oma"]], 300, cam_dir=(.5, 1.6, .3))
