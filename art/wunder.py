# Wunder-Garten (wunder.gd): Bühne mit 12 Sockeln und Laternenbaum -> models/wunder.glb, dazu 12 Bilder icons/wu_14..25.png.
# Netz-Baukasten wie art/blickfang.py (gleicher Shader). Blender: vorne +Y. Aufruf: python art/wunder.py [Vorschau-Bild]
import os, sys, math, random, subprocess
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(145)
M = bpy.data.materials.new("Wunder")
M.use_nodes = True
farbe = M.node_tree.nodes.new("ShaderNodeVertexColor"); farbe.layer_name = "Col"
M.node_tree.links.new(farbe.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])


def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))


STEIN = lin('bdb8aa'); STEIN2 = lin('96928a'); MOOS = lin('6f9a3a'); HOLZ = lin('8a5a34'); HOLZ2 = lin('5f3d24')
SCHILD = lin('dcb67c'); LAUB = lin('4f9a45'); LAUB2 = lin('79bf4c'); KIES = lin('f0dcb0')
# gleich wunder.gd SOCKEL: x, y (vorne = +), Höhe
SOCKEL = [(3.3 * math.sin(math.radians(-105 + 30 * i)), 0.6 - 3.3 * math.cos(math.radians(-105 + 30 * i)), 0.95) for i in range(8)]
SOCKEL += [(1.9 * math.sin(math.radians(a)), 0.6 - 1.9 * math.cos(math.radians(a)), 0.55) for a in (-75, -25, 25, 75)]
out = []

n = Netz()
rand = [(3.9, 2.0), (3.95, 0.2), (3.7, -1.6), (2.7, -2.8), (1.2, -3.35), (-1.2, -3.35), (-2.7, -2.8), (-3.7, -1.6), (-3.95, 0.2), (-3.9, 2.0), (-2.4, 3.1), (0, 3.4), (2.4, 3.1)]
rand.reverse()
n.loft([[Vector((x, y, 0)) for x, y in rand], [Vector((x * 0.98, y * 0.98, 0.1)) for x, y in rand]], lambda p: hell(KIES, random.uniform(0.9, 1.1)))
for i, (x, y) in enumerate(rand):       # Einfassung aus Feldsteinen, vorne offen
    x2, y2 = rand[(i + 1) % len(rand)]
    for t in (0.0, 0.33, 0.66):
        px, py = x + (x2 - x) * t, y + (y2 - y) * t
        if py > 2.4 and abs(px) < 1.6: continue
        n.klump((px * 0.98, py * 0.98, 0.1), random.uniform(0.17, 0.27), lambda nn, p: MOOS if nn.z > 0.6 else hell(STEIN, random.uniform(0.85, 1.05)), 0.75)
for i in range(9):                      # Trittplatten zum Baum
    n.loft([n.ring((random.uniform(-0.22, 0.22), 2.9 - i * 0.48, 0.1), 0.27, 7, i), n.ring((random.uniform(-0.05, 0.05), 2.9 - i * 0.48, 0.14), 0.24, 7, i)], hell(STEIN, random.uniform(0.9, 1.15)))
for x, y, h in SOCKEL:
    r = 0.5
    n.loft([n.ring((x, y, z), rr, 8, math.pi / 8) for z, rr in ((0.05, r * 1.12), (0.16, r * 1.12), (0.18, r * 0.92), (h - 0.14, r * 0.84), (h - 0.12, r * 1.05), (h, r * 1.05))],
           lambda p: MOOS if p.z > h - 0.05 and random.random() < 0.18 else hell(STEIN if p.z > 0.2 else STEIN2, random.uniform(0.88, 1.1)))
    y0 = y + r * 0.84 + 0.05            # Holztafel nach vorn
    P = [Vector((x + a * 0.36, y0, h - 0.31 + b * 0.13)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    Q = [p - Vector((0, 0.1, 0)) for p in P]
    n.viereck(P[1], P[0], P[3], P[2], SCHILD)
    for i in range(4):
        j = (i + 1) % 4; n.viereck(P[i], P[j], Q[j], Q[i], HOLZ2)
# Laternenbaum hinten in der Mitte: knorriger Stamm, vier Äste, flache Laubkissen
b0 = Vector((0, -2.95, 0))
n.rohr([b0, b0 + Vector((0.05, 0, 0.5)), b0 + Vector((-0.08, 0.05, 1.5)), b0 + Vector((0.06, 0.1, 2.5)), b0 + Vector((0, 0.1, 3.3))], [0.42, 0.27, 0.23, 0.2, 0.12], 8, lambda p: hell(HOLZ, random.uniform(0.8, 1.1)))
for a in range(5):
    w = a / 5 * TAU + 0.4
    n.rohr([b0 + Vector((math.cos(w) * 0.25, math.sin(w) * 0.25, 0.22)), b0 + Vector((math.cos(w) * 0.62, math.sin(w) * 0.5, 0.05))], [0.13, 0.03], 5, HOLZ2)
AST = [(-1.9, 0.75, 2.75), (1.9, 0.75, 2.85), (-1.0, 0.95, 3.35), (1.05, 0.95, 3.4)]
for x, y, z in AST:
    n.rohr([b0 + Vector((0, 0.08, z - 0.75)), b0 + Vector((x * 0.5, y * 0.6, z - 0.2)), b0 + Vector((x, y, z))], [0.14, 0.1, 0.05], 6, lambda p: hell(HOLZ, random.uniform(0.8, 1.05)))
for x, y, z, r in ((-1.9, 0.55, 3.0, 0.72), (1.9, 0.55, 3.1, 0.74), (-1.0, 0.6, 3.65, 0.85), (1.05, 0.6, 3.7, 0.85), (0, 0.3, 4.05, 0.95), (-0.35, -0.05, 3.55, 0.75), (0.6, -0.05, 3.45, 0.7)):
    n.klump(b0 + Vector((x, y, z)), r, lambda nn, p: hell(LAUB2 if nn.z > 0.35 else LAUB, random.uniform(0.85, 1.15)), 0.55, 0.18)
out.append(n.obj("WunderGarten", M))

n = Netz()                              # Laterne, Aufhängung im Ursprung
n.rohr([(0, 0, 0), (0, 0, -0.18)], [0.012, 0.012], 4, HOLZ2)
n.loft([n.ring((0, 0, -0.3), 0.14, 6), n.ring((0, 0, -0.17), 0.03, 6)], HOLZ2, True, True)
n.loft([n.ring((0, 0, -0.5), 0.09, 6), n.ring((0, 0, -0.4), 0.13, 6), n.ring((0, 0, -0.3), 0.1, 6)], (1.0, 0.74, 0.3, 0.0), False, True)
out.append(n.obj("WunderLampe", M))
# Baum vom Baumhaus (garten.gd _baumhaus): Stamm 10 m, Krone ab 9,7 m, damit sie weder Dach noch Plattform berührt
n = Netz()
n.loft([n.ring((x, y, z), lambda i, r=r, z=z: r * (1 + 0.22 * max(0, 1 - z / 1.5) * (i % 2)), 10, z * 0.05) for x, y, z, r in ((0, 0, 0, 1.0), (0, 0, 0.5, 0.82), (0.03, 0, 1.6, 0.7), (0.06, 0, 3.2, 0.64), (0, 0.02, 5, 0.6), (-0.05, 0.02, 6.5, 0.58), (0, 0, 8.2, 0.5), (0.03, 0, 9.6, 0.42), (0.1, 0.1, 11.5, 0.2))],
       lambda p: hell(HOLZ, random.uniform(0.72, 1.1)))
for a in range(6):
    w = a / 6 * TAU + 0.3
    n.rohr([(math.cos(w) * 0.6, math.sin(w) * 0.6, 0.6), (math.cos(w) * 1.1, math.sin(w) * 1.1, 0.12), (math.cos(w) * 1.35, math.sin(w) * 1.35, -0.1)], [0.22, 0.16, 0.05], 5, lambda p: hell(HOLZ2, random.uniform(0.9, 1.2)))
KR = [(-1.9, 0.9, 10.9, 1.35), (1.7, 1.3, 10.8, 1.4), (1.9, -0.8, 11.2, 1.3), (-1.5, -1.1, 11.3, 1.4), (0.1, 1.9, 11.4, 1.35), (0, -0.1, 12.6, 1.75), (-0.9, 0.7, 12.0, 1.4), (1.0, 0.5, 12.1, 1.4)]
for x, y, z, r in KR[:5]:
    n.rohr([(0.02, 0, 9.3), (x * 0.55, y * 0.55, z - 0.7), (x, y, z)], [0.3, 0.2, 0.08], 6, HOLZ)
for x, y, z, r in KR:
    n.klump((x, y, z), r, lambda nn, p: hell(LAUB2 if nn.z > 0.35 else LAUB, random.uniform(0.82, 1.12)), 0.62, 0.17)
    for k in range(7):                  # Blattspitzen brechen die glatten Flächen
        w = random.random() * TAU
        n.blatt((x + math.cos(w) * r * 0.8, y + math.sin(w) * r * 0.8, z + random.uniform(-0.1, 0.4) * r), (math.cos(w), math.sin(w), 0.25), 0.7, 0.4, hell(LAUB2, random.uniform(0.85, 1.1)), 0.3, 0.7, 1)
out.append(n.obj("BaumhausBaum", M))
raus(os.path.join(D, "..", "models", "wunder.glb"), out)
if len(sys.argv) > 1:
    render_icon(sys.argv[1], out[-1:], 640, cam_dir=(0.6, 1.6, 0.1))

# Bilder der zwölf Wunder fürs Fenster, aus den fertigen Modellen
BILD = {15: ("zonen", "UferFrosch"), 19: ("zonen", "Riesenpilz"), 20: ("zonen", "Moosstamm"), 24: ("zonen", "KristallGruppe")}
for glb in ("blickfang", "zonen"):
    bpy.ops.import_scene.gltf(filepath=os.path.join(D, "..", "models", glb + ".glb"))
    if glb == "blickfang":
        for m in bpy.data.materials:
            if m.name.startswith("Blickfang") and m.use_nodes:
                f = m.node_tree.nodes.new("ShaderNodeVertexColor")
                m.node_tree.links.new(f.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
for z in range(14, 26):
    o = bpy.data.objects[BILD[z][1] if z in BILD else "Blick%d" % z]
    pf = os.path.join(D, "..", "icons", "wu_%d.png" % z)
    render_icon(pf, [o], 256, cam_dir=(0.5, 1.6, 0.6))
    # Rand weg, damit das Bild im Medaillon groß ist (Pillow steckt im System-Python, nicht in Blender)
    subprocess.run(["python3", "-c", "import sys; from PIL import Image as I; b = I.open(sys.argv[1]).convert('RGBA'); b = b.crop(b.getbbox()); b.thumbnail((118, 118)); w = I.new('RGBA', (128, 128)); w.paste(b, ((128 - b.width) // 2, (128 - b.height) // 2)); w.save(sys.argv[1])", pf], check=True)
