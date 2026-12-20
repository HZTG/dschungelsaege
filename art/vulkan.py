# Update 37 "Vulkan-Gebiet": Vulkan (Landmarke, kein Feuer: nur gluehende Spalten), Lava-Bombe, Obsidian.
# Blender: z oben. -> models/vulkan.glb, icons/item_obsidian.png
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import bpy, bmesh
reset()
random.seed(7)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
ROCK = mat("VolcRock", (0.24, 0.21, 0.2)); ROCK2 = mat("VolcRockLight", (0.38, 0.33, 0.3)); ASH = mat("Ash", (0.5, 0.47, 0.44))
LAVA = mat("LavaGlow", (1.0, 0.45, 0.1), emit=(2.6, 0.9, 0.15)); OBS = mat("Obsidian", (0.08, 0.06, 0.12), 0.3, 0.15)
OBS2 = mat("ObsidianShine", (0.45, 0.3, 0.65), 0.5, 0.1); GRASS = mat("VolcMoss", (0.3, 0.42, 0.2))

def cone_ring(rings, segs, name, m):
    """rings: [(radius, z)] von unten nach oben, Rauschen fuer Facetten"""
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); rows = []
    for ri, (r, z) in enumerate(rings):
        row = []
        for s in range(segs):
            a = s / segs * math.tau
            rr = r * (1 + random.uniform(-0.08, 0.08)) if 0 < ri < len(rings) - 1 else r
            row.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z + (random.uniform(-0.6, 0.6) if 0 < ri < len(rings) - 1 else 0))))
        rows.append(row)
    for i in range(len(rows) - 1):
        for s in range(segs):
            t = (s + 1) % segs
            bm.faces.new((rows[i][s], rows[i][t], rows[i + 1][t], rows[i + 1][s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o.data.materials.append(m)
    bpy.context.view_layer.objects.active = o
    return o

parts = []
# Berg: aussen hoch, oben Kraterrand, innen runter zum Lavasee
outer = cone_ring([(32, 0), (27, 8), (21, 18), (15, 28), (10.5, 37), (8.5, 41), (7.0, 40), (5.5, 34)], 22, "Berg", ROCK)
parts.append(outer)
parts.append(cyl(5.6, 0.6, (0, 0, 34.2), LAVA, 16))  # Lavasee im Krater
# gluehende Lava-Rinnen vom Kraterrand nach unten (abgekuehlt, kein Feuer): Band-Mesh auf der Flanke
PROF = [(32, 0), (27, 8), (21, 18), (15, 28), (10.5, 37), (8.5, 41)]
def surf_r(z):
    for (r0, z0), (r1, z1) in zip(PROF, PROF[1:]):
        if z0 <= z <= z1:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return PROF[-1][0]
def ribbon(a0, name, zend):
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); prev = None; a = a0; z = 40.5; w = 0.5
    while z > zend:
        a += random.uniform(-0.05, 0.05)
        r = surf_r(z) + 0.35
        c = (math.cos(a), math.sin(a)); t = (-c[1], c[0])
        L = bm.verts.new((c[0] * r + t[0] * w, c[1] * r + t[1] * w, z)); R = bm.verts.new((c[0] * r - t[0] * w, c[1] * r - t[1] * w, z))
        if prev: bm.faces.new((L, R, prev[1], prev[0]))
        prev = (L, R); z -= 2.2; w = min(1.5, w + 0.12)
    bm.to_mesh(me); bm.free()
    o.data.materials.append(LAVA)
    return o
for k in range(6):
    parts.append(ribbon(k / 6 * math.tau + random.uniform(-0.3, 0.3), "Rinne%d" % k, random.uniform(8, 22)))
# helle Felsbrocken und Moos am Fuss
for k in range(26):
    a = random.uniform(0, math.tau); r = random.uniform(27, 34)
    parts.append(ico(random.uniform(1.0, 2.6), (math.cos(a) * r, math.sin(a) * r, 0.4), ROCK2 if k % 3 else GRASS, 1, (1, 1, random.uniform(0.5, 0.9))))
for k in range(10):
    a = random.uniform(0, math.tau); r = random.uniform(12, 24)
    parts.append(ico(random.uniform(0.8, 1.6), (math.cos(a) * r, math.sin(a) * r, 40 - r * 1.35), ASH, 1))
vul = join(parts, "Vulkan")

# Lava-Bombe (gluehender Brocken) und Obsidian-Stueck
bomb = join([ico(0.55, (0, 0, 0), ROCK, 1, (1, 0.9, 0.85)), ico(0.42, (0.12, 0.1, 0.1), LAVA, 1)], "Bombe")
ob = [box((0.5, 0.35, 0.3), (0, 0, 0.15), OBS, rot=(0.2, 0.1, 0.4)), box((0.3, 0.25, 0.42), (0.18, 0.05, 0.25), OBS, rot=(0.5, 0.3, 0.1)),
      box((0.12, 0.3, 0.05), (0.0, -0.18, 0.28), OBS2, rot=(0.3, 0, 0.4)), box((0.22, 0.2, 0.25), (-0.18, 0.1, 0.18), OBS, rot=(0.1, 0.6, 0.9))]
obs = join(ob, "Obsidian")
export(os.path.join(M, "vulkan.glb"), [vul, bomb, obs])
render_icon(os.path.join(I, "item_obsidian.png"), [obs], 128, cam_dir=(1.2, -1.6, 1.0))
os.makedirs("/tmp/claude-0/t39", exist_ok=True)
render_icon("/tmp/claude-0/t39/vulkan.png", [vul], 512, cam_dir=(1.2, -1.6, 0.45))
print("ok vulkan")
