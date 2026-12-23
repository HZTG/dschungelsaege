# Besuch aus dem Camp (hausgast.gd): Lotte, Oma Frieda und Koch Kuno zum Laufen und Sitzen (sonst wie campleben.py und campleben159.py),
# Fritz ohne Baumstamm und Gitarre (aus faultier.glb), das Bänkchen mit zwei Stufen vor dem Haus und fünf kleine Mitbringsel.
# Opa Ewald kommt aus anfang.glb. Vorderseite +Y (Godot -Z). Aufruf: hausgast.py [/ordner für Probebilder]
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
from figur_kit import *
import bpy, bmesh
from math import pi, cos, sin
from mathutils import Vector
reset()
D = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(D, "..", "models")
teile = {}
BOOT = mat("Stiefel", (0.25, 0.16, 0.1)); GLAS = mat("Glas", (0.75, 0.88, 0.95)); BLK = mat("BrilleSchwarz", (0.12, 0.1, 0.1)); GOLD = mat("Gold", (1.0, 0.76, 0.24), 0.5, 0.35)
WEISS = mat("StoffWeiss", (0.95, 0.93, 0.88)); ROT = mat("StoffRot", (0.8, 0.24, 0.17)); LILA = mat("StoffLila", (0.55, 0.36, 0.66)); BRAUN = mat("StoffBraun", (0.48, 0.32, 0.22))
GRUEN = mat("Schuerze", (0.3, 0.52, 0.3)); KLEID = mat("KleidBraunStoff", (0.5, 0.33, 0.24)); SKIN = mat("Haut", (0.93, 0.72, 0.58)); VORN = (0.35, pi - 0.35)


def gast(name, hose, hemd, haut, extra, g, form_, **k):
    f = Figur(g, **form_)
    beine(f, hose, schuh=BOOT); rumpf(f, hemd, hose); arme(f, hemd, haut, "lang"); kopf(f, haut, **k); extra(f)
    for o in f.fertig({a: name + b for a, b in (("Torso", "Rumpf"), ("Head", "Kopf"), ("ArmL", "ArmL"), ("ArmR", "ArmR"), ("LegL", "BeinL"), ("LegR", "BeinR"))}).values(): teile[o.name] = o


def lotte(f):
    f.add("Torso", schale(f, GRUEN, 0.5, 1.1, 0.022, bogen=VORN, n=6)); f.add("Head", *brille(GLAS, BLK, f.kopf_obj))
def koch(f):
    f.add("Torso", schale(f, WEISS, 0.5, 1.12, 0.022, bogen=VORN, n=6))
    f.add("Head", loft_z([(H + 0.15, 0.25, 0.24, 0.25, 0), (H + 0.3, 0.25, 0.24, 0.25, 0)], WEISS, 12), knolle((0, 0, H + 0.4), 0.33, 0.32, 0.16, WEISS, 10))
def oma(f):
    f.add("Torso", schale(f, LILA, 0.86, 1.24, 0.05, n=10)); f.add("Head", *brille(GLAS, GOLD, f.kopf_obj))
gast("Lotte", KLEID, KLEID, SKIN, lotte, 0.83, dict(schulter=0.27, brust=0.28, taille=0.26, huefte=0.29, busen=0.04, ruecken=0.03, arm=0.9, bein=0.9),
     haar=pm("HairGrau"), haarstil="dutt", blick="schlau", mund="schief", frau=True, alt=True, kinn=0.9)
gast("Kuno", BRAUN, ROT, SKIN, koch, 0.86, dict(bauch=0.14, brust=0.36, taille=0.36, huefte=0.32, schulter=0.35), haar=pm("HairRot"), haarstil="glatze",
     bart=pm("HairRot"), bartstil="schnauzer", blick="freundlich", mund="grinsen", wangen=True)
gast("Frieda", BRAUN, ROT, pm("SkinHell"), oma, 0.86, dict(ruecken=0.05, busen=0.05, taille=0.3, huefte=0.31, bauch=0.04), haar=pm("HairWeiss"), haarstil="dutt",
     blick="freundlich", mund="laecheln", frau=True, alt=True, wangen=True)

# ---- Fritz: der sitzende Rumpf, nur ohne Stamm und ohne Gitarre
vorher = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(M, "faultier.glb"))
neu_da = [o for o in bpy.data.objects if o not in vorher]
fritz = next(o for o in neu_da if o.name.startswith("FritzRumpf"))
bm = bmesh.new(); bm.from_mesh(fritz.data)
weg = {i for i, m in enumerate(fritz.data.materials) if any(k in m.name for k in ("Log", "Guitar", "Sound", "String"))}
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in weg], context="FACES")
# (FritzRumpf hat keinen linken Arm, den spiegelt hausgast.gd.) Stimmwirbel der Gitarre heißen Claw wie die Krallen: links oben draußen
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x < -0.6], context="VERTS")
bm.to_mesh(fritz.data); bm.free()
fritz.name = "FritzRumpfOhne"; fritz.data.name = fritz.name; teile[fritz.name] = fritz
for o in neu_da:
    if o is not fritz: bpy.data.objects.remove(o)

# ---- Bänkchen und Mitbringsel (jedes höchstens 0.17 breit, Ursprung unten in der Mitte)
WD = mat("WoodDark", (0.46, 0.26, 0.15)); WM = mat("WoodMid", (0.72, 0.46, 0.26)); WL = mat("WoodLight", (0.92, 0.7, 0.42)); BLATT = mat("Leaf", (0.36, 0.66, 0.28)); GELB = mat("TuchGelb", (0.98, 0.78, 0.28)); EIS = mat("EisenDunkel", (0.33, 0.33, 0.38), 0.4, 0.5)
CREME = mat("TuchCreme", (0.98, 0.9, 0.72)); TON = mat("SteinTon", (0.8, 0.42, 0.26))
def neu(o, name): teile[name] = join(o, name)
neu([box((0.5, 0.17, 0.035), (0, 0.07, 0.3), WL, 0.012), box((0.5, 0.17, 0.035), (0, -0.08, 0.47), WL, 0.012)] + [box((0.035, 0.15, 0.29), (x, 0.07, 0.145), WD, 0.01) for x in (-0.2, 0.2)] + [box((0.035, 0.15, 0.46), (x, -0.08, 0.23), WD, 0.01) for x in (-0.2, 0.2)] + [box((0.4, 0.03, 0.08), (0, 0.07, 0.24), WM, 0.01)], "Baenkchen")
neu([kugel((0, -0.01, 0.06), 0.06, WL, 0.85, 1.2, 0.8), kugel((0, 0.05, 0.13), 0.042, WL), keil((0.035, 0.05, 0.02), (0, 0.1, 0.125), GELB, (0.6, 0.6)), keil((0.05, 0.05, 0.04), (0, -0.085, 0.085), WM, (0.4, 0.6)), fleck(0.008, (0.036, 0.072, 0.143), (1, 0.4, 0.2), BLK), fleck(0.008, (-0.036, 0.072, 0.143), (-1, 0.4, 0.2), BLK)], "MitOpa")
neu([kugel((0, 0, 0.06), 0.055, WM, 1, 0.9, 1.1), kugel((0, 0.01, 0.145), 0.045, WM), kugel((0, 0.045, 0.135), 0.026, WL, 1.2, 0.7, 0.9), kugel((0.05, 0, 0.15), 0.018, WL), kugel((-0.05, 0, 0.15), 0.018, WL), fleck(0.007, (0.017, 0.053, 0.16), (0.2, 1, 0.2), BLK), fleck(0.007, (-0.017, 0.053, 0.16), (-0.2, 1, 0.2), BLK), rohr([(0, -0.04, 0.04), (0.03, -0.09, 0.07), (0.01, -0.08, 0.13)], 0.009, WD, 5)], "MitLotte")
neu([dreh([(0.075, 0), (0.08, 0.02), (0.08, 0.09)], ROT, 12), dreh([(0.085, 0.09), (0.085, 0.105), (0.05, 0.125), (0.0, 0.13)], CREME, 12), kugel((0, 0, 0.14), 0.014, GOLD), form(herz(0.035), 0.01, (0, 0.08, 0.05), CREME)], "MitFrieda")
neu([dreh([(0.05, 0), (0.075, 0.02), (0.08, 0.08), (0.082, 0.09)], EIS, 12), dreh([(0.08, 0.09), (0.05, 0.11), (0.0, 0.115)], EIS, 12), kugel((0, 0, 0.125), 0.014, ROT), rohr([(0.075, 0, 0.07), (0.1, 0, 0.075), (0.075, 0, 0.085)], 0.008, WD, 5), rohr([(-0.075, 0, 0.07), (-0.1, 0, 0.075), (-0.075, 0, 0.085)], 0.008, WD, 5)], "MitKuno")
neu([dreh([(0.04, 0), (0.06, 0.03), (0.062, 0.08), (0.052, 0.1)], TON, 10), rohr([(0, 0, 0.08), (0.01, 0, 0.2)], 0.008, BLATT, 5), blatt((0, 0, 0.12), (1, 0.2, 0.5), 0.08, 0.035, BLATT), kugel((0.01, 0.005, 0.21), 0.02, GELB)] + [kugel((0.01 + 0.035 * cos(a), 0.0, 0.21 + 0.035 * sin(a)), 0.02, ROT, 1, 0.5, 1) for a in [k * pi / 3 for k in range(6)]], "MitFritz")

export(os.path.join(M, "hausgast.glb"), list(teile.values()))
if sys.argv[-1].startswith("/"):
    for n in ("Lotte", "Kuno", "Frieda"): render_icon(sys.argv[-1] + "/%s.png" % n, [o for k, o in teile.items() if k.startswith(n)], 260, cam_dir=(0.6, 1.7, 0.4))
    for n in ("FritzRumpfOhne", "Baenkchen", "MitOpa", "MitLotte", "MitFrieda", "MitKuno", "MitFritz"): render_icon(sys.argv[-1] + "/%s.png" % n, [teile[n]], 260, cam_dir=(0.6, 1.7, 0.6))
print("OK", {k: dreiecke(o) for k, o in teile.items()})
