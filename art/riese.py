# Update 172 (v_43): der schlafende Berg-Riese (spaet_riese.gd) -> models/riese.glb, icons/sz_13.png. Netz-Baukasten wie art/spaetzonen.py.
# Vorne = Blender +Y (Godot -Z). Jedes Teil hat seinen Ursprung im Gelenk: Rumpf in der Hüfte, Kopf am Hals, Arm an der Schulter, Bein an der Hüfte.
import os, sys, math, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector, Matrix
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Riese"); M.use_nodes = True
fa = M.node_tree.nodes.new("ShaderNodeVertexColor"); fa.layer_name = "Col"
M.node_tree.links.new(fa.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
out = {}


def neu(seed): random.seed(seed); return Netz()
def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def fertig(n, name): out[name] = n.obj(name, M)
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)


FELS = lin('9c968a'); FELS2 = lin('7d786f'); GRAS = lin('77a63e'); GRAS2 = lin('568c38'); LAUB = lin('4d9a43'); LAUB2 = lin('3a7a3c'); RINDE = lin('6f4a32')
CREME = lin('f4e3c0'); DUNKEL = lin('2b1c16'); IRIS = lin('4e9e5c'); ROSA = lin('e79a86'); WASSER = lin('5fc6d8'); WASSER2 = lin('a6ecee'); GELB = lin('f2c944'); LILA = lin('b98be0'); WEISS = lin('fff6e6')


def haut(p, gruen):
    """Fels, vorne und oben bewachsen"""
    f = random.uniform(.88, 1.12)
    return hell(GRAS if random.random() < .7 else GRAS2, f) if gruen else hell(FELS if random.random() < .7 else FELS2, f)


def oval(z, b, t, vor, k=14, seed=0):
    r = random.Random(seed)
    return [Vector((math.cos(i / k * TAU) * b * r.uniform(.94, 1.06), vor + math.sin(i / k * TAU) * t * r.uniform(.94, 1.06), z)) for i in range(k)]


def flecken(n, stellen, r, col):
    for p in stellen: n.klump(p, r * random.uniform(.7, 1.3), hell(col, random.uniform(.88, 1.12)), .6)


# ---- Rumpf: Hüfte z 0, Schultern z 7.4, Bauch nach vorn
n = neu(1)
n.loft([oval(-1.4, 2.2, 1.7, 0, seed=1), oval(-.4, 3.3, 2.5, .1, seed=2), oval(1.4, 3.8, 3.1, .5, seed=3), oval(3.2, 3.9, 3.2, .55, seed=4), oval(5.0, 3.9, 2.8, .2, seed=5), oval(6.8, 3.9, 2.4, 0, seed=6), oval(7.9, 2.7, 1.9, 0, seed=7), oval(8.4, 1.6, 1.4, .1, seed=8)],
       lambda p: haut(p, p.y > .9 or (p.x > 2.6 and p.y > -.6)), True, True)
for i in range(26):
    a = random.uniform(.15, .85) * math.pi; z = random.uniform(.2, 7.2)
    n.klump((math.cos(a) * 3.5, .4 + math.sin(a) * 2.8, z), random.uniform(.35, .75), lambda q, p: hell(GRAS, random.uniform(.85, 1.15)), .6)
for i in range(12):
    a = random.uniform(1.05, 1.95) * math.pi; n.klump((math.cos(a) * 3.5, .2 + math.sin(a) * 2.5, random.uniform(0, 7)), random.uniform(.5, .9), hell(FELS2, random.uniform(.9, 1.15)), .8)
for i in range(14):                      # Blumen auf dem Bauch
    a = random.uniform(.25, .75) * math.pi; n.klump((math.cos(a) * 3.6, .5 + math.sin(a) * 3.35, random.uniform(.8, 5.5)), .16, random.choice((GELB, LILA, WEISS)), 1, .05)
n.klump((0, 3.75, 2.2), .32, FELS2, 1, .05)     # Bauchnabel
fertig(n, "Rumpf")

# ---- Bäume auf dem Bauch: die schüttelt er ab
n = neu(2)
for x, z, h in ((-1.7, 1.2, 3.4), (1.2, .6, 2.8), (.2, 4.0, 3.9), (-2.0, 4.6, 2.9), (2.1, 3.6, 3.3), (1.5, 6.2, 2.6)):
    y = 3.3 - abs(x) * .35 - max(0, z - 4) * .22
    stange(n, (x, y - .4, z), (x, y + h * .45, z), .2, RINDE, 6, .15)
    for k in range(3):
        r = (1.15 - k * .28) * h / 3.3; y0 = y + h * (.3 + k * .22)
        n.loft([n.ring((x, y0, z), r, 8, k * .4, (0, 1, 0)), n.ring((x, y0 + h * .34, z), .05, 8, k * .4, (0, 1, 0))], lambda p: hell(LAUB if random.random() < .6 else LAUB2, random.uniform(.88, 1.12)), False, True)
fertig(n, "Baeume")

# ---- Kopf: Hals z 0, Gesicht +Y, Haare aus Gras und Büschen
n = neu(3)
n.loft([oval(-.4, 1.3, 1.2, 0, 14, 11), oval(.4, 2.0, 1.7, .1, 14, 12), oval(1.4, 2.6, 2.3, .15, 14, 13), oval(2.7, 2.7, 2.4, .1, 14, 14), oval(3.8, 2.4, 2.1, 0, 14, 15), oval(4.7, 1.4, 1.3, -.1, 14, 16)],
       lambda p: haut(p, p.z > 4.0 or p.y < -1.2 and p.z > 1.5), True, True)
n.loft([[Vector((x * w, y, z)) for x, z in ((-.62, 1.75), (.62, 1.75), (.42, 2.7), (-.42, 2.7))] for y, w in ((2.0, 1.0), (3.0, 1.05), (3.5, .7))], lambda p: hell(FELS2, random.uniform(.95, 1.15)), True)   # Nase
n.klump((0, 3.3, 1.95), .62, hell(FELS2, 1.1), .8, .06)
for x in (-1, 1):
    n.klump((x * 2.65, 0, 2.3), .7, hell(FELS, .95), 1.0, .1); n.klump((x * 1.5, 2.05, 1.5), .42, ROSA, .6, .05)
    n.rohr([(x * .5, 2.45, 3.35), (x * 1.1, 2.4, 3.62), (x * 1.75, 2.0, 3.4)], [.24, .3, .16], 6, GRAS2)     # Augenbrauen aus Moos
for i in range(26):
    a = random.random() * TAU; f = random.uniform(.2, 1); n.klump((math.cos(a) * 2.0 * f, math.sin(a) * 1.8 * f - .3, 4.9 - f * f * .9), random.uniform(.5, .95), lambda q, p: hell(LAUB if q.z > 0 else LAUB2, random.uniform(.85, 1.15)), .9)
for i in range(15):                      # Bart
    a = math.pi * (.12 + .76 * i / 14); n.klump((math.cos(a) * 1.75, .35 + math.sin(a) * 1.75, .45 - math.sin(a) * .35), random.uniform(.42, .62), hell(GRAS2, random.uniform(.85, 1.2)), 1.2)
fertig(n, "Kopf")
n = neu(4)                               # offene Augen
for x in (-1, 1):
    n.kugel((x * 1.12, 2.12, 2.85), .5, 10, 6, WEISS); n.klump((x * 1.08, 2.52, 2.85), .26, IRIS, 1, .03); n.klump((x * 1.07, 2.68, 2.85), .15, DUNKEL, 1, .03); n.klump((x * 1.07 + .1, 2.77, 2.98), .06, WEISS, 1, .02)
fertig(n, "Augen")
n = neu(5)                               # zu: Lider mit Wimpern aus Gras
for x in (-1, 1):
    n.kugel((x * 1.12, 2.12, 2.85), .55, 10, 6, hell(FELS, .92)); n.rohr([(x * .65, 2.52, 2.72), (x * 1.12, 2.72, 2.58), (x * 1.6, 2.45, 2.72)], [.06] * 3, 5, DUNKEL)
    for k in range(3): n.blatt((x * (.8 + .3 * k), 2.62, 2.62), (x * .2, .6, -.6), .4, .12, GRAS2, .2, .3, 1)
fertig(n, "Lider")
n = neu(6)                               # Mund: Ursprung in der Mitte, das Spiel zieht ihn beim Gähnen auf
n.loft([[Vector((math.cos(i / 12 * TAU) * r, y, math.sin(i / 12 * TAU) * r * .5)) for i in range(12)] for r, y in ((.95, -.25), (.95, .12), (.72, .16))], hell(FELS2, .9), False)
n.loft([[Vector((math.cos(i / 12 * TAU) * .72, .15, math.sin(i / 12 * TAU) * .36)) for i in range(12)]], DUNKEL, True)
for x in (-.3, .3): n.klump((x, .16, .28), .16, WEISS, 1, .08)
fertig(n, "Mund")

# ---- Gliedmaßen, links und rechts gleich
def glied(name, seed, teile, gruen):
    n = neu(seed)
    n.rohr([p for p, r in teile], [r for p, r in teile], 10, lambda p: haut(p, random.random() < gruen and p.y > -.2))
    return n
n = glied("Oberarm", 7, [((0, 0, .6), .9), ((0, 0, 0), 1.35), ((0, 0, -1.8), 1.15), ((0, 0, -3.7), .95)], .55)
for i in range(7): n.klump((random.uniform(-.8, .8), random.uniform(-.3, .9), random.uniform(-1.4, .9)), random.uniform(.35, .6), hell(GRAS, random.uniform(.85, 1.1)), .7)
fertig(n, "Oberarm")
n = glied("Unterarm", 8, [((0, 0, .3), .9), ((0, 0, -1.0), 1.1), ((0, 0, -2.8), .85), ((0, 0, -3.3), .8)], .3)
n.klump((0, .1, -4.0), 1.15, lambda q, p: hell(FELS, random.uniform(.9, 1.1)), 1.0, .1)
for i in range(4): stange(n, (-.75 + i * .5, .35, -4.4), (-.8 + i * .53, .75, -5.5), .3, bunt := hell(FELS, .95 + .05 * i), 6, .22)
stange(n, (.7, .5, -3.7), (.95, 1.4, -4.3), .32, hell(FELS, 1.05), 6, .24)
fertig(n, "Unterarm")
n = glied("Oberbein", 9, [((0, 0, .5), 1.2), ((0, 0, -.4), 1.75), ((0, 0, -2.2), 1.55), ((0, 0, -4.2), 1.25)], .6)
for i in range(6): n.klump((random.uniform(-.9, .9), random.uniform(.5, 1.3), random.uniform(-3.6, -.6)), random.uniform(.35, .65), hell(GRAS, random.uniform(.85, 1.1)), .7)
fertig(n, "Oberbein")
n = glied("Unterbein", 10, [((0, 0, .3), 1.2), ((0, 0, -.8), 1.4), ((0, 0, -2.9), 1.1), ((0, 0, -3.7), 1.15)], .35)
n.loft([[Vector((x, y, z)) for x, y in ((-1.1, -1.2), (1.1, -1.2), (1.35, 1.6), (.7, 2.3), (-.7, 2.3), (-1.35, 1.6))] for z in (-4.6, -3.9)] + [[Vector((x * .8, y * .75, -3.3)) for x, y in ((-1.1, -1.2), (1.1, -1.2), (1.35, 1.6), (.7, 2.3), (-.7, 2.3), (-1.35, 1.6))]], lambda p: hell(FELS2, random.uniform(.9, 1.12)), True, True)
for i in range(5): n.klump((-1.05 + i * .52, 2.25, -4.1), .42 if i else .52, hell(FELS, random.uniform(1.0, 1.15)), .9, .06)
fertig(n, "Unterbein")

# ---- Das Tal: Felsenring hinten herum (vorne 100 Grad offen), Wiese, Weg, warme Quelle bei (5, -5)
n = neu(20)
def P(w, r, h=0.0): return Vector((math.sin(math.radians(w)) * r, math.cos(math.radians(w)) * r, h))
for i in range(24):
    w = 50 + i * (260 / 23.0); g = random.uniform(2.1, 2.7)
    n.klump(P(w, 17.4, .9), g, lambda q, p: hell(GRAS, random.uniform(.85, 1.1)) if q.z > .72 else hell(FELS if random.random() < .6 else FELS2, random.uniform(.88, 1.1)), random.uniform(1.2, 1.75), .12)
    if i % 2: n.klump(P(w + 4, 15.4, .3), random.uniform(.8, 1.3), hell(FELS, random.uniform(.9, 1.1)), .8)
for i in range(13): n.klump(P(5 + (i % 2) * 3 + i * 2.2, 18.5 - i * 1.25, -.03), random.uniform(.5, .72), hell(FELS, random.uniform(1.0, 1.2)), .22, .1)      # Trittsteine
for i in range(14):
    a = i / 14 * TAU; n.klump((5 + math.cos(a) * 3.3, -5 + math.sin(a) * 3.0, .12), random.uniform(.5, .75), lambda q, p: hell(FELS, random.uniform(.9, 1.15)), .75)
n.loft([[Vector((5 + math.cos(i / 14 * TAU) * r, -5 + math.sin(i / 14 * TAU) * r * .92, .3)) for i in range(14)] for r in (3.1, 1.6)], lambda p: hell(WASSER, random.uniform(.92, 1.1)), False)
n.loft([[Vector((5 + math.cos(i / 14 * TAU) * r, -5 + math.sin(i / 14 * TAU) * r * .92, .3)) for i in range(14)] for r in (1.6, .8)], lambda p: hell(WASSER2, random.uniform(.92, 1.05)), True)
for i in range(70):
    a = random.random() * TAU; r = random.uniform(5, 14); p = Vector((math.cos(a) * r, math.sin(a) * r, 0))
    if (p - Vector((5, -5, 0))).length < 4.2 or p.x < -5 or p.y > 9 or abs(p.x - 3) < 1.6 and p.y > 0: continue
    n.blatt(p, (.2, 0, 1), .45, .1, GRAS2, .2, .2, 1); n.klump(p + Vector((.1, 0, .5)), .15, random.choice((GELB, LILA, WEISS, ROSA)), .8, .05)
fertig(n, "Tal")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "riese.glb"), list(out.values()))


def lage(name, xf):
    k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; return k
T = Matrix.Translation; R = Matrix.Rotation
h = T((0, 0, 8.6)); b = h
stand = [lage("Rumpf", b), lage("Baeume", b), lage("Kopf", b @ T((0, .1, 8.2))), lage("Augen", b @ T((0, .1, 8.2))), lage("Mund", b @ T((0, 2.3, 9.35)))]
for s in (-1, 1):
    a = b @ T((s * 4.3, 0, 6.6)) @ R(math.radians(-s * 12), 4, 'Y')
    stand += [lage("Oberarm", a), lage("Unterarm", a @ T((0, 0, -3.7)) @ R(math.radians(15), 4, 'X'))]
    c = b @ T((s * 1.9, 0, -.2)); stand += [lage("Oberbein", c), lage("Unterbein", c @ T((0, 0, -4.1)))]
render_icon(os.path.join(D, "..", "icons", "sz_13.png"), stand, 620, cam_dir=(.45, 1.6, .2))
import subprocess
subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", os.path.join(D, "..", "icons", "sz_13.png")])
if len(sys.argv) > 1:
    render_icon(os.path.join(sys.argv[1], "riese.png"), stand, 700, cam_dir=(.6, 1.6, .15)); render_icon(os.path.join(sys.argv[1], "tal.png"), [out["Tal"]], 700, cam_dir=(.4, 1.6, 1.1))
