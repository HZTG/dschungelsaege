# Gemeinsames für die Orte von Update 170: Farben, P(teile, name), fertig(). Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr, kreis, blatt, stern, ringstueck
from mathutils import Vector
reset(); random.seed(170)
M = os.path.join(os.path.dirname(__file__), "..", "models")
pi, sin, cos, tau = math.pi, math.sin, math.cos, math.tau
AUGW = pm("EyeWhite"); PUP = pm("Pupil"); GOLD = pm("Gold")
WL = mat("WoodLight", (0.76, 0.54, 0.32)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23)); RI = mat("Bark", (0.45, 0.3, 0.18)); ST = mat("Stirnholz", (0.86, 0.68, 0.43)); RID = mat("BarkDark", (0.34, 0.22, 0.13))
STROH = mat("Stroh", (0.93, 0.76, 0.38)); ERDE = mat("Erde", (0.36, 0.24, 0.14)); STEIN = mat("Stone", (0.62, 0.62, 0.58)); STEIN2 = mat("StoneDark", (0.48, 0.48, 0.46)); LAUB = mat("LeafGruen", (0.36, 0.62, 0.25)); LAUB2 = mat("LeafHell", (0.52, 0.74, 0.3))
SEIL = mat("Seil", (0.82, 0.7, 0.48)); GLAS = mat("Glas", (0.72, 0.88, 0.95), 0.0, 0.15); DUNKEL = mat("PupilDunkel", (0.14, 0.09, 0.06))
F = {n: mat("Lack" + n, c) for n, c in (("Rot", (0.86, 0.26, 0.22)), ("Blau", (0.3, 0.58, 0.82)), ("Gelb", (0.98, 0.8, 0.3)), ("Weiss", (0.97, 0.95, 0.88)), ("Rosa", (0.97, 0.6, 0.72)), ("Lila", (0.62, 0.42, 0.82)), ("Tuerkis", (0.4, 0.78, 0.74)), ("Orange", (0.98, 0.6, 0.25)), ("Gruen", (0.35, 0.62, 0.4)))}
parts = []
def P(o, n): parts.append(join(o, n))
def pf(x, y, h, r=0.08, m=RI): return [rohr([(x, y, 0), (x, y, h)], [r, r * 0.9], m, 8), dreh([(r * 0.95, 0), (0.0, r)], ST, 8, loc=(x, y, h))]
def zwei(f): return [o for s in (-1, 1) for o in f(s)]
def fertig(datei, bilder=None):
    export(os.path.join(M, datei + ".glb"), parts)
    print("Dreiecke", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in parts})
    if not (len(sys.argv) > 1 and sys.argv[-1].startswith("/")): return
    D = {o.name: o for o in parts}
    for n, l in (bilder or {o.name: [(o.name, 0, 0, 0)] for o in parts}).items():
        zeig = []
        for t in l:
            o = D[t[0]].copy(); bpy.context.scene.collection.objects.link(o); o.location = t[1:4]; o.rotation_euler = (0, 0, t[4] if len(t) > 4 else 0); zeig.append(o)
        bpy.context.view_layer.update(); render_icon(os.path.join(sys.argv[-1], n + ".png"), zeig, 340, cam_dir=(0.8, 1.7, 0.6))
        for o in zeig: bpy.data.objects.remove(o)
