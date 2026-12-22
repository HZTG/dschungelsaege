# Rauchzeug zum Anfassen (rauchen.gd): Zigarette, Joint und Zigarre in Teilen, damit sie Zug für Zug kürzer werden.
# Blender +Y = vorn (Godot -Z). Rumpf ist genau 1 lang ab dem Ursprung und wird im Spiel in der Länge gestaucht.
# Dazu Glut, Asche, Rauchring und die Sterne für geworfene Affen (schleichen.gd).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
VOR = (-math.pi / 2, 0, 0)  # Zylinder zeigt nach vorn
PAPIER = mat("PaperZig", (0.97, 0.95, 0.9), emit=(0.11, 0.105, 0.095)); NAHT = mat("PaperNaht", (0.86, 0.82, 0.74)); FILTER = mat("FilterKorn", (0.93, 0.62, 0.28)); RING = mat("FilterRing", (0.98, 0.8, 0.35))
PAPPE = mat("CardTip", (0.86, 0.76, 0.56)); GRUEN = mat("CardStreifen", (0.35, 0.62, 0.28))
BLATT = mat("ZigarreBlatt", (0.44, 0.26, 0.13)); BLATTD = mat("ZigarreDunkel", (0.33, 0.18, 0.09)); BINDE = mat("ZigarreBinde", (0.78, 0.12, 0.14)); GOLD = mat("GoldBinde", (1.0, 0.78, 0.25), 0.7, 0.35)
GLUT = mat("GlutRot", (1.0, 0.36, 0.06), emit=(1.0, 0.3, 0.04)); ASCHE = mat("AscheGrau", (0.62, 0.61, 0.6)); ASCHED = mat("AscheDunkel", (0.4, 0.39, 0.39))
STERN = mat("SternGelb", (1.0, 0.86, 0.25), emit=(0.3, 0.17, 0.0)); RAUCH = mat("GlowRauch", (0.95, 0.95, 0.96))


def rohr(r, von, bis, m, n=10, r2=None):
    return cyl(r, bis - von, (0, (von + bis) / 2, 0), m, n, rot=VOR, r2=r2)


teile = []
def fertig(name, objs):
    teile.append(join(objs, name))


# Zigarette: Filter mit Goldring, weißes Papier mit Naht
fertig("ZigEnde", [rohr(0.0195, -0.02, 0.07, FILTER), rohr(0.0202, 0.058, 0.066, RING)])
fertig("ZigRumpf", [rohr(0.018, 0, 1, PAPIER), box((0.004, 1, 0.003), (0.004, 0.5, 0.0175), NAHT)])
# Joint: Pappfilter mit grünem Streifen, vorn dicker; der Zipfel brennt beim Anzünden ab
fertig("JointEnde", [rohr(0.018, -0.02, 0.06, PAPPE, 8), rohr(0.0188, 0.03, 0.042, GRUEN, 8)])
fertig("JointRumpf", [rohr(0.0185, 0, 1, PAPIER, 9, 0.031), box((0.004, 1, 0.003), (0.0, 0.5, 0.0245), NAHT, rot=(0.0125, 0, 0.03))])
fertig("JointZipfel", [rohr(0.031, 0, 0.02, PAPIER, 9, 0.024), rohr(0.024, 0.02, 0.055, NAHT, 7, 0.006), cyl(0.012, 0.03, (0.004, 0.066, 0.006), PAPIER, 6, rot=(-1.1, 0, 0.3), r2=0.008)])
# Zigarre: rundes Mundstück, Bauchbinde, gewickeltes Blatt
fertig("ZigarreEnde", [rohr(0.024, -0.03, 0.0, BLATTD, 12, 0.036), rohr(0.036, 0.0, 0.1, BLATT, 12), rohr(0.0385, 0.03, 0.082, BINDE, 12), rohr(0.0392, 0.03, 0.037, GOLD, 12),
                       rohr(0.0392, 0.075, 0.082, GOLD, 12), cyl(0.016, 0.006, (0, 0.056, 0.038), GOLD, 8)])
wickel = [rohr(0.036, 0, 1, BLATT, 12)]
for i in range(4):  # schräge Blattkanten
    wickel.append(cyl(0.0372, 0.02, (0, 0.14 + i * 0.24, 0), BLATTD, 12, rot=(-math.pi / 2 + 0.035, 0, 0)))
fertig("ZigarreRumpf", wickel)
# Glut und Asche auf Radius 1, werden je Sorte skaliert. Glut = Ring mit Bröseln, Asche = krumme Kappe davor
fertig("Glut", [rohr(1.06, -0.25, 0.3, GLUT, 9, 0.98)])
fertig("Asche", [rohr(1.0, 0.25, 0.8, ASCHE, 8, 0.92), rohr(0.93, 0.78, 1.0, ASCHED, 7, 0.55), ico(0.32, (0.5, 0.75, 0.55), ASCHED, 0), ico(0.28, (-0.6, 0.6, -0.3), ASCHE, 0)])
# Rauchring: dicker, leicht eiernder Reifen, Loch zeigt nach vorn
import random
random.seed(4)
bm = bmesh.new()
N, M = 14, 6
vs = []
for i in range(N):
    a = i * math.tau / N
    d = 0.24 * random.uniform(0.82, 1.18)
    R = 1.0 + 0.05 * math.sin(a * 3)
    vs.append([bm.verts.new((math.cos(a) * (R + d * math.cos(b)), 0.8 * d * math.sin(b), math.sin(a) * (R + d * math.cos(b)))) for b in [k * math.tau / M for k in range(M)]])
for i in range(N):
    for k in range(M):
        bm.faces.new((vs[i][k], vs[(i + 1) % N][k], vs[(i + 1) % N][(k + 1) % M], vs[i][(k + 1) % M]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
me = bpy.data.meshes.new("Rauchring"); bm.to_mesh(me); bm.free()
o = bpy.data.objects.new("Rauchring", me); bpy.context.collection.objects.link(o); me.materials.append(RAUCH)
fertig("Rauchring", [o])
# dicker Stern
pk = [(math.sin(i * math.tau / 10) * (1.0 if i % 2 == 0 else 0.5), math.cos(i * math.tau / 10) * (1.0 if i % 2 == 0 else 0.5)) for i in range(10)]
bm = bmesh.new()
v = [bm.verts.new((x * 0.12, 0, z * 0.12)) for x, z in pk]; a = bm.verts.new((0, 0.05, 0)); b = bm.verts.new((0, -0.05, 0))
for i in range(10):
    bm.faces.new((v[i], v[(i + 1) % 10], a)); bm.faces.new((v[(i + 1) % 10], v[i], b))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
me = bpy.data.meshes.new("Stern"); bm.to_mesh(me); bm.free()
o = bpy.data.objects.new("Stern", me); bpy.context.collection.objects.link(o); me.materials.append(STERN)
fertig("Stern", [o])
export(os.path.join(D, "..", "models", "rauchzeug.glb"))
for t in teile:
    print(t.name, sum(len(p.vertices) - 2 for p in t.data.polygons))
if len(sys.argv) > 1:  # Vorschau: alles nebeneinander
    x = 0
    for t in teile:
        t.location.x = x; x += 0.1
        if "Rumpf" in t.name: t.scale.y = 0.2
        if t.name in ("Glut", "Asche"): t.scale = (0.03,) * 3
        if t.name == "Rauchring": t.scale = (0.04,) * 3
        if t.name == "Stern": t.scale = (0.3,) * 3
    render_icon(sys.argv[1], teile, 700, cam_dir=(0.3, 0.8, 1.0))
