# Baumteile fuer den MultiMesh-Wald (weiss + Vertex-Farben als Schattierung, Zonenfarbe kommt pro Instanz dazu).
# Normmasse: Trunk Hoehe 1 (z -0.5..0.5), unten r=1, oben r=0.78. Ball: ~r 1 um 0. Cone: r 1 unten, Hoehe 1 (z -0.5..0.5).
# v15: kantig statt rund, Facetten-Schattierung, Rindenleisten, gezackte Kiefern-Etagen.
import sys, os, random, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import bmesh
reset()
random.seed(15)
W = mat("White", (1, 1, 1))
D = os.path.dirname(__file__)


def shade(o, fn):
    """Faerbt jede Flaeche: fn(face_center, normal) -> Helligkeit oder (r,g,b)."""
    me = o.data
    ca = me.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER')
    for p in me.polygons:
        v = fn(p.center, p.normal)
        c = (v, v, v) if isinstance(v, float) else v
        for li in p.loop_indices:
            ca.data[li].color = (min(c[0], 1), min(c[1], 1), min(c[2], 1), 1)
    me.color_attributes.active_color = ca


def jitter(o, amt):
    bm = bmesh.new(); bm.from_mesh(o.data)
    for v in bm.verts:
        v.co += Vector((random.uniform(-amt, amt), random.uniform(-amt, amt), random.uniform(-amt, amt)))
    bm.to_mesh(o.data); bm.free()


# --- Stamm: 7 Kanten, leicht verdreht, Rindenleisten, Wurzelanlaeufe
t = [cyl(1.0, 1.0, (0, 0, 0), W, 7, r2=0.78)]
for k in range(7):
    a = k * math.tau / 7 + 0.22
    t.append(box((0.16, 0.12, 0.92), (math.cos(a) * 0.9, math.sin(a) * 0.9, -0.02), W, rot=(0, 0, a), taper=(0.75, 0.7)))
for k in range(5):
    a = k * math.tau / 5 + 0.3
    t.append(box((0.55, 0.38, 0.12), (math.cos(a) * 0.88, math.sin(a) * 0.88, -0.46), W, rot=(0, 0, a), taper=(0.35, 0.55)))
trunk = join(t, "Trunk")
shade(trunk, lambda c, n: (lambda b: (b * 0.86, b * 0.98, b * 0.72) if c.z < -0.38 else b)(
    0.58 + 0.42 * (c.z + 0.5) * (0.82 + 0.18 * abs(math.sin(math.atan2(c.y, c.x) * 3.5)))))

# --- Kugelkrone: kantige Blaetterbueschel, unten dunkel, oben hell, ein paar Lichtflecken
b = []
cl = [(0, 0, 0.05, 0.7), (0.52, 0.08, -0.08, 0.5), (-0.5, 0.12, -0.02, 0.52), (0.06, 0.52, 0.0, 0.5),
      (0.0, -0.52, -0.06, 0.5), (0.1, 0.02, 0.5, 0.48), (0.38, -0.32, 0.32, 0.36), (-0.32, 0.36, 0.3, 0.38),
      (-0.36, -0.36, -0.28, 0.4), (0.36, 0.38, -0.3, 0.38), (-0.12, -0.2, -0.5, 0.42)]
for (x, y, z, r) in cl:
    o = ico(r, (x, y, z), W, 0 if r < 0.45 else 1, (1, 1, 0.82))
    jitter(o, r * 0.12)
    o.rotation_euler = (random.random() * 3, random.random() * 3, random.random() * 3)
    b.append(o)
ball = join(b, "Ball")
def leaf_shade(c, n):
    v = 0.55 + 0.35 * min(max((c.z + 0.6) / 1.2, 0), 1) + 0.12 * max(n.z, 0) + random.uniform(-0.06, 0.06)
    return (v * 1.02, v, v * 0.9) if random.random() < 0.12 else v
shade(ball, leaf_shade)

# --- Kegelkrone: 4 gezackte Etagen (Sternform), Unterseiten dunkel
c = []
for (z0, z1, r) in [(-0.5, -0.05, 1.0), (-0.24, 0.18, 0.8), (0.0, 0.36, 0.58), (0.22, 0.5, 0.36)]:
    me = bpy.data.meshes.new("tier"); o = bpy.data.objects.new("tier", me); bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); n = 10; ring = []
    for i in range(n):
        a = i * math.tau / n + z0
        rr = r * (1.0 if i % 2 == 0 else 0.68)
        ring.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z0 - (0.05 if i % 2 == 0 else 0.0))))
    tip = bm.verts.new((0, 0, z1)); bot = bm.verts.new((0, 0, z0 + 0.06))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((ring[i], ring[j], tip)); bm.faces.new((ring[j], ring[i], bot))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); o.data.materials.append(W)
    c.append(o)
cone = join(c, "Cone")
shade(cone, lambda c, n: 0.45 if n.z < -0.2 else 0.62 + 0.38 * (c.z + 0.5) + random.uniform(-0.05, 0.05))

bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(D, "..", "models", "baeume.glb"), export_format='GLB', use_selection=True,
                          export_apply=True, export_yup=True, export_vertex_color='ACTIVE')
print("OK")
