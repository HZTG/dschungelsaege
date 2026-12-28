# Update 199: die 25 Leute aus den Zonen (natur.glb) zum Laufen zerlegt: Rumpf, BeinL, BeinR, ArmL. Den rechten Arm gibt es schon (ZoneNArm).
# Dazu ihr Gesicht als Bild für die Entdecker-Wand: icons/zl_N.png. Nach art/natur.py neu starten.  -> models/besuch199.glb
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import bpy
from mathutils import Vector
D = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(M, "natur.glb"))
alle = {o.name: o for o in bpy.data.objects}
aus = []
for z in range(1, 26):
    o, arm = alle["Zone%d" % z], alle["Zone%dArm" % z]
    schulter = arm.matrix_world.translation.copy()
    if "--bilder" in sys.argv:
        kopf = o.copy(); kopf.data = o.data.copy(); bpy.context.scene.collection.objects.link(kopf)
        import bmesh
        bm = bmesh.new(); bm.from_mesh(kopf.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < schulter.z * 0.93], context="VERTS"); bm.to_mesh(kopf.data); bm.free()
        render_icon(os.path.join(I, "zl_%d.png" % z), [kopf], 128, cam_dir=(0.35, 1.7, 0.15))
        bpy.data.objects.remove(kopf)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    vorher = set(bpy.data.objects)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=0.00005); bpy.ops.mesh.separate(type="LOOSE"); bpy.ops.object.mode_set(mode="OBJECT")
    stuecke = [o] + [n for n in bpy.data.objects if n not in vorher]
    g = schulter.z / 1.12
    gr = {"Rumpf": [], "BeinL": [], "BeinR": [], "ArmL": []}
    for s in stuecke:
        ec = [s.matrix_world @ Vector(c) for c in s.bound_box]
        oben, x0, x1 = max(c.z for c in ec), min(c.x for c in ec), max(c.x for c in ec)
        mx = (x0 + x1) / 2
        if oben < 0.66 * g and x0 * x1 > 0: gr["BeinL" if mx < 0 else "BeinR"].append(s)
        elif oben < 1.22 * g and mx < -schulter.x * 0.72 and x1 < -0.1 * g: gr["ArmL"].append(s)
        else: gr["Rumpf"].append(s)
    for k, l in gr.items():
        if not l: print("LEER", z, k); continue
        org = (0, 0, 0) if k == "Rumpf" else (-schulter.x, 0, schulter.z) if k == "ArmL" else (0.17 * g * (-1 if k == "BeinL" else 1), 0, 0.55 * g)
        aus.append(join(l, "Besuch%d%s" % (z, k), org))
export(os.path.join(M, "besuch199.glb"), aus)
print("OK", len(aus), {o.name: len(o.data.polygons) for o in aus if o.name.startswith(("Besuch3", "Besuch11"))})
