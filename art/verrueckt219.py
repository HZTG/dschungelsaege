# Runde 219 Verrückt -> models/verrueckt219.glb (knopf.gd, kopierer.gd, sofa.gd, erzaehler.gd, redetag.gd, verkehrt.gd)
# Blender: z oben, vorne = +Y (Godot -Z). Bewegliche Teile haben ihren Ursprung am Gelenk
import sys, os
import bpy
from math import pi, sin, cos
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset()
_box = box
def box(size, loc, m=None, bevel=0.0, seg=1, **k): return _box(size, loc, m, bevel if min(size) > 0.085 and max(size) > 0.5 else 0.0, 1, **k)
out = []
def N(s, name, o=(0, 0, 0)): out.append(join(s, name, o))
WD = mat("WoodDark", (0.36, 0.2, 0.11)); WM = mat("WoodMid", (0.6, 0.39, 0.21)); WL = mat("WoodLight", (0.8, 0.59, 0.35))
STEIN = mat("Stone", (0.62, 0.62, 0.6)); STEIND = mat("StoneDark", (0.44, 0.45, 0.46)); EISEN = mat("Metal", (0.5, 0.52, 0.56), 0.6, 0.4)
GELB = mat("StoffGelb", (0.97, 0.76, 0.14)); SCHW = mat("AugeSchwarz", (0.07, 0.07, 0.09)); ROT = mat("LackRot", (0.9, 0.13, 0.1), 0, 0.35)
ROTD = mat("LackDunkel", (0.6, 0.08, 0.08), 0, 0.4); WEISS = mat("Papier", (0.97, 0.95, 0.88)); GRAU = mat("Plastik", (0.83, 0.82, 0.76)); GRAUD = mat("PlastikDunkel", (0.4, 0.42, 0.46))
GLAS = mat("GlasGruen", (0.45, 0.85, 0.75), 0, 0.2); LICHT = mat("LichtHell", (0.75, 1.0, 0.85), emit=(0.6, 1.0, 0.8)); BLAU = mat("StoffBlau", (0.22, 0.5, 0.85)); CREME = mat("StoffCreme", (0.95, 0.9, 0.76))
SOFA = mat("StoffSofa", (0.78, 0.3, 0.2)); SOFAH = mat("StoffSofaHell", (0.9, 0.44, 0.27)); GOLD = mat("Gold", (0.95, 0.75, 0.25), 0.5, 0.35); BLATT = mat("Blatt", (0.32, 0.62, 0.22)); BLATTH = mat("BlattHell", (0.5, 0.76, 0.3)); RINDE = mat("Rinde", (0.43, 0.27, 0.15))

# ================================ der Knopf
s = [cyl(1.15, 0.22, (0, 0, 0.11), STEIND, 12), cyl(0.98, 0.34, (0, 0, 0.37), STEIN, 12), cyl(0.74, 0.1, (0, 0, 0.58), EISEN, 14)]
for k in range(12): s.append(box((0.3, 0.05, 0.3), (0.97 * cos(k * pi / 6 + pi / 12), 0.97 * sin(k * pi / 6 + pi / 12), 0.37), GELB if k % 2 else SCHW, rot=(0, 0, k * pi / 6 + pi / 12 - pi / 2)))
for k in range(4): s.append(ico(0.07, (0.86 * cos(k * pi / 2 + 0.8), 0.86 * sin(k * pi / 2 + 0.8), 0.56), GOLD, 1))
N(s, "KnopfSockel")
N([cyl(0.6, 0.2, (0, 0, 0.1), ROTD, 16), cyl(0.6, 0.16, (0, 0, 0.28), ROT, 16, r2=0.5), cyl(0.5, 0.09, (0, 0, 0.4), ROT, 16, r2=0.28), box((0.24, 0.07, 0.03), (-0.2, 0.22, 0.43), WEISS, rot=(-0.2, 0, 0.7))], "KnopfRot")
s = [cyl(0.075, 2.0, (0, 0, 1.0), WD, 7), box((1.9, 0.09, 0.84), (0, 0.06, 1.62), WM, 0.03), box((1.74, 0.05, 0.68), (0, 0.1, 1.62), CREME, 0.02)]
for q in (-1, 1): s += [cyl(0.035, 0.05, (q * 0.86, 0.12, 1.95), EISEN, 6, (pi / 2, 0, 0)), cyl(0.035, 0.05, (q * 0.86, 0.12, 1.29), EISEN, 6, (pi / 2, 0, 0))]
N(s, "KnopfSchild")
N([cyl(0.06, 0.5, (0, 0, -0.25), CREME, 7), box((0.2, 0.36, 0.14), (0, 0.07, -0.55), ROT, 0.04), box((0.22, 0.38, 0.05), (0, 0.07, -0.63), WEISS)], "KnopfBein")
s = [box((0.12, 0.2, 2.3), (q * 0.62, 0, 1.15), WD, 0.02) for q in (-1, 1)] + [box((1.5, 0.24, 0.16), (0, 0, 2.36), WD, 0.03), box((1.12, 0.04, 2.2), (0, -0.07, 1.15), SCHW), box((1.5, 0.7, 0.08), (0, 0.1, 0.04), STEIN, 0.02)]
N(s, "KnopfRahmen")
N([box((1.1, 0.08, 2.2), (0.55, 0, 1.15), BLAU, 0.02), box((0.8, 0.03, 0.7), (0.55, 0.05, 1.65), WL), box((0.8, 0.03, 0.8), (0.55, 0.05, 0.7), WL), ico(0.06, (0.98, 0.08, 1.1), GOLD, 1)], "KnopfTuer")

# ================================ der Kopierer
s = [box((2.5, 1.5, 0.95), (0, 0, 0.62), GRAU, 0.06), box((2.3, 1.3, 0.16), (0, 0, 0.08), GRAUD), box((2.56, 1.56, 0.1), (0, 0, 1.08), GRAUD, 0.03), box((1.7, 1.2, 0.03), (-0.3, 0, 1.135), GLAS)]
s += [box((1.0, 0.5, 0.36), (-0.3, 0.98, 0.18), GRAUD, 0.03), box((1.0, 0.24, 0.36), (-0.3, 0.86, 0.5), GRAUD, 0.03)]   # Tritt
s += [box((0.5, 0.9, 0.05), (0.95, 0.1, 1.15), SCHW), box((0.34, 0.22, 0.03), (0.95, 0.35, 1.18), LICHT)] + [cyl(0.05, 0.05, (0.82 + 0.13 * (k % 3), 0.1 - 0.14 * (k // 3), 1.18), (ROT, GELB, BLATT, WEISS, BLAU, WEISS)[k], 7) for k in range(6)]
s += [box((0.08, 1.0, 0.16), (1.27, 0, 0.62), SCHW), box((0.9, 1.05, 0.05), (1.68, 0, 0.42), GRAUD, rot=(0, -0.16, 0)), box((0.06, 1.05, 0.2), (2.1, 0, 0.43), GRAUD)]   # Schlitz und Ablage rechts
s += [box((0.9, 0.03, 0.12), (-0.6, 0.765, 0.5 + k * 0.17), GRAUD) for k in range(3)] + [box((0.5, 0.02, 0.3), (0.65, 0.76, 0.8), GELB, rot=(0, 0.12, 0)), box((0.09, 0.03, 0.14), (0.65, 0.775, 0.85), SCHW, rot=(0, 0.12, 0))]
for x in (-1.0, 1.0):
    for y in (-0.55, 0.55): s.append(cyl(0.1, 0.12, (x, y, 0.06), SCHW, 8, (0, pi / 2, 0)))
s += [cyl(0.02, 0.9, (-1.2, -0.72, 1.5), EISEN, 6, (0.25, 0.1, 0)), ico(0.09, (-1.16, -0.84, 1.95), ROT, 1)]
N(s, "KoGeraet")
N([box((1.84, 1.36, 0.14), (0, 0.68, 0.07), GRAU, 0.04), box((1.6, 1.1, 0.03), (0, 0.68, -0.01), WEISS), box((0.5, 0.1, 0.06), (0, 1.38, 0.06), GRAUD)], "KoDeckel")
N([box((0.12, 1.2, 0.05), (0, 0, 0), LICHT)], "KoLicht")
N([box((0.8, 0.03, 1.1), (0, 0, 0), WEISS)], "KoBlatt")
s = [box((0.34, 1.0, 0.02), (q * 0.17, -0.05, 0.05), WEISS, rot=(0, q * -0.22, 0), taper=None) for q in (-1, 1)] + [box((0.03, 1.0, 0.18), (0, -0.05, -0.02), WEISS), box((0.12, 0.2, 0.02), (0, 0.48, 0.03), ROT)]
N(s, "KoFlieger")
s = [box((0.06, 1.5, 0.07), (q * 0.36, 0.1, 0.36), WL, rot=(0.12, 0, 0)) for q in (-1, 1)] + [box((0.06, 0.07, 0.7), (q * 0.36, 0.5, 0.3), WL, rot=(0.5, 0, 0)) for q in (-1, 1)] + [box((0.06, 0.07, 1.0), (q * 0.36, -0.75, 0.68), WL, rot=(0.65, 0, 0)) for q in (-1, 1)]
for k in range(8): s.append(box((0.66, 0.18, 0.03), (0, 0.72 - k * 0.17, 0.44 - k * 0.012), (BLAU, WEISS)[k % 2]))
for k in range(4): s.append(box((0.66, 0.03, 0.19), (0, -0.6 - k * 0.11, 0.48 + k * 0.155), (BLAU, WEISS)[k % 2], rot=(0.65, 0, 0)))
N(s, "KoLiege")
s = [box((1.7, 0.6, 0.08), (0, 0, 0.95), WL, 0.02), box((1.6, 0.05, 0.85), (0, 0.24, 0.48), WM), box((1.8, 0.9, 0.06), (0, 0.05, 2.05), GELB, rot=(-0.15, 0, 0))] + [cyl(0.04, 2.0, (q * 0.82, 0.2, 1.0), WD, 6) for q in (-1, 1)]
s += [cyl(0.16, 0.34, (-0.5, 0, 1.16), GLAS, 9), cyl(0.17, 0.03, (-0.5, 0, 1.34), WL, 9)] + [cyl(0.06, 0.14, (0.1 + 0.2 * k, 0.05, 1.06), GELB, 7, r2=0.08) for k in range(3)] + [box((1.1, 0.03, 0.4), (0, 0.28, 0.55), CREME)]
N(s, "KoStand")
N([cyl(0.03, 1.5, (0, 0, 0.35), WL, 6), box((1.3, 0.04, 0.62), (0, 0.03, 1.25), CREME, 0.01)], "KoDemo")
s = [box((1.0, 0.7, 0.75), (0, 0, 0.375), WL, 0.01), box((1.02, 0.4, 0.03), (0, 0.5, 0.86), WL, rot=(0.7, 0, 0)), box((0.6, 0.4, 0.02), (0, 0, 0.77), BLAU), box((0.3, 0.02, 0.2), (0.2, 0.36, 0.5), ROT)] + [cyl(0.05, 0.02, (-0.3 + 0.13 * k, 0.36, 0.5), (GELB, BLATT)[k % 2], 7, (pi / 2, 0, 0)) for k in range(3)]
N(s, "KoKarton")

# ================================ das Sofa
s = [box((3.9, 1.3, 0.14), (0, 0, 0.42), WD, 0.03), box((3.5, 0.9, 0.3), (0, 0.06, 0.64), SOFA, 0.06), box((3.7, 0.3, 0.95), (0, -0.5, 0.98), SOFA, 0.1, rot=(0.12, 0, 0))]
for k in range(4):
    x = -1.275 + k * 0.85
    s += [box((0.81, 0.84, 0.2), (x, 0.1, 0.85), SOFAH, 0.07), box((0.8, 0.2, 0.62), (x, -0.32, 1.2), SOFAH, 0.07, rot=(0.12, 0, 0)), ico(0.04, (x, -0.2, 1.22), GOLD, 1)]
for q in (-1, 1): s += [box((0.3, 1.15, 0.72), (q * 1.85, 0.03, 0.85), SOFA, 0.09), cyl(0.2, 1.17, (q * 1.85, 0.03, 1.22), SOFAH, 10, (pi / 2, 0, 0)), cyl(0.12, 0.03, (q * 1.85, 0.625, 1.22), GOLD, 9, (pi / 2, 0, 0))]
s += [box((1.3, 0.5, 0.5), (0, -0.98, 0.74), EISEN, 0.05), box((1.0, 0.3, 0.14), (0, -0.98, 1.05), ROT, 0.03)] + [cyl(0.1, 0.3, (-0.36 + k * 0.24, -0.98, 1.2), GRAUD, 8) for k in range(4)]
for q in (-1, 1): s += [cyl(0.07, 0.9, (q * 0.78, -1.05, 1.15), EISEN, 8, (-0.35, 0, 0)), cyl(0.1, 0.12, (q * 0.78, -1.2, 1.58), GRAUD, 8, (-0.35, 0, 0))]
s += [cyl(0.03, 1.25, (2.12, 0.35, 1.05), GOLD, 7), cyl(0.3, 0.32, (2.12, 0.42, 1.75), GELB, 10, (-0.5, 0, 0), r2=0.16), ico(0.1, (2.12, 0.52, 1.66), LICHT, 1)]   # Stehlampe als Scheinwerfer
s += [box((0.5, 0.36, 0.07), (-0.4, 0.75, 0.36), WL, rot=(0.2, 0, 0)), box((0.4, 0.3, 0.03), (-0.4, 0.77, 0.41), BLAU, rot=(0.2, 0, 0))]
for k, (x, m) in enumerate(((-1.5, BLAU), (1.42, GELB))): s.append(box((0.42, 0.14, 0.42), (x, -0.12, 1.16), m, 0.05, rot=(0.25, 0.3 - k * 0.6, 0)))
N(s, "SoSofa")
N([cyl(0.34, 0.2, (0, 0, 0), SCHW, 12, (0, pi / 2, 0)), cyl(0.2, 0.22, (0, 0, 0), GOLD, 8, (0, pi / 2, 0)), box((0.23, 0.06, 0.3), (0, 0, 0), GRAUD)], "SoRad")
s = [cyl(0.09, 0.03, (0, 0, 0), EISEN, 8)] + [box((0.13, 0.03, 0.03), (0.07 * cos(k * 0.9), 0.07 * sin(k * 0.9), 0.02 + k * 0.026), EISEN, rot=(0, 0, k * 0.9 + pi / 2)) for k in range(14)]
N(s, "SoFeder")
s = [cyl(2.6, 0.03, (0, 0, 0.015), ROTD, 20), cyl(2.2, 0.035, (0, 0, 0.0175), CREME, 20), cyl(1.7, 0.04, (0, 0, 0.02), SOFA, 20)]
s += [cyl(0.075, 2.2, (-2.75, 0.7, 1.1), WD, 7), box((1.5, 0.09, 0.95), (-2.75, 0.76, 1.75), WM, 0.03), box((1.36, 0.05, 0.8), (-2.75, 0.8, 1.75), CREME, 0.02)]
s += [cyl(0.24, 0.62, (2.75, -0.5, 0.31), ROT, 10), cyl(0.25, 0.07, (2.75, -0.5, 0.45), WEISS, 10), cyl(0.07, 0.12, (2.75, -0.5, 0.68), EISEN, 7), box((0.05, 0.3, 0.05), (2.75, -0.4, 0.75), EISEN)]   # Benzinfass
N(s, "SoPlatz")

# ================================ der Erzähler
s = [cyl(0.62, 0.72, (0, 0.35, 0.36), RINDE, 10, r2=0.55), cyl(0.56, 0.04, (0, 0.35, 0.73), WL, 10), box((2.0, 0.85, 0.09), (0, 0.35, 0.79), WM, 0.03)]
s += [box((0.72, 0.4, 0.14), (0, 0.42, 0.9), SCHW, 0.03), box((0.62, 0.22, 0.12), (0, 0.55, 1.0), GRAUD), cyl(0.05, 0.86, (0, 0.55, 1.1), EISEN, 8, (0, pi / 2, 0)), box((0.44, 0.02, 0.46), (0, 0.6, 1.3), WEISS, rot=(-0.15, 0, 0))]
s += [cyl(0.03, 0.03, (-0.24 + 0.08 * (k % 7), 0.24 + 0.07 * (k // 7), 0.985), WEISS, 6) for k in range(14)]
s += [box((0.4, 0.5, 0.05), (0.74 + 0.02 * (k % 2), 0.36, 0.86 + 0.05 * k), WEISS, rot=(0, 0, 0.12 * ((k * 7) % 5 - 2))) for k in range(8)] + [cyl(0.07, 0.16, (-0.72, 0.5, 0.92), BLAU, 8), cyl(0.012, 0.42, (-0.7, 0.5, 1.12), WEISS, 5, (0.3, 0.2, 0)), box((0.02, 0.1, 0.3), (-0.64, 0.42, 1.3), CREME, rot=(0.3, 0.2, 0))]
s += [ico(0.13, (x, y, 0.1), WEISS, 1) for x, y in ((-1.15, 0.9), (-0.9, 1.12), (1.2, 0.95), (0.9, 1.2), (-1.3, 0.2))] + [cyl(0.32, 0.42, (0, -0.55, 0.21), WL, 9)]
s += [cyl(0.05, 1.7, (1.35, 0.0, 0.85), WD, 7), box((1.1, 0.07, 0.62), (1.35, 0.05, 1.5), CREME, 0.02)]
N(s, "ErPult")
N([cyl(0.3, 0.08, (0, 0, 0.02), ROTD, 12), cyl(0.27, 0.1, (0.03, 0, 0.1), ROTD, 12, r2=0.14), cyl(0.02, 0.08, (0.03, 0, 0.18), ROTD, 5)], "ErMuetze")
N([box((0.3, 0.02, 0.4), (0, 0, 0.2), WEISS)] + [box((0.22, 0.03, 0.02), (0, 0, 0.09 + 0.06 * k), GRAUD) for k in range(5)], "ErSeite")

# ================================ Gesicht für alles, was heute redet
N([ico(0.17, (0, 0, 0), WEISS, 1, (1, 0.45, 1.1)), ico(0.08, (0, 0.06, -0.01), SCHW, 1, (1, 0.5, 1.15)), ico(0.025, (0.03, 0.1, 0.04), WEISS, 1)], "RdAuge")
N([box((0.32, 0.07, 0.07), (0, 0.03, 0), SCHW)], "RdBraue")
N([ico(0.2, (0, 0, 0), ROTD, 1, (1.25, 0.3, 0.8)), ico(0.1, (0, 0.05, -0.08), mat("Zunge", (0.95, 0.5, 0.5)), 1, (1.1, 0.4, 0.6)), box((0.26, 0.03, 0.06), (0, 0.06, 0.1), WEISS)], "RdMund")

# ================================ verkehrte Größen: der Riesenbaum für die Hand, das winzige Ei
s = [cyl(0.055, 0.5, (0, 0, 0.25), RINDE, 8, r2=0.035)] + [cyl(0.025, 0.12, (0.05 * cos(k * 1.26), 0.05 * sin(k * 1.26), 0.03), RINDE, 5, (0.7 * sin(k * 1.26), -0.7 * cos(k * 1.26), 0), r2=0.01) for k in range(5)]
for x, y, z, r in ((0, 0, 0.62, 0.17), (0.12, 0.03, 0.56, 0.11), (-0.12, 0.02, 0.57, 0.12), (0.02, -0.12, 0.56, 0.11), (0, 0.11, 0.58, 0.1), (0.02, 0, 0.74, 0.1)): s.append(ico(r, (x, y, z), BLATTH if z > 0.6 else BLATT, 1, (1, 1, 0.8)))
N(s, "VgBaum")
N([ico(0.09, (0, 0, 0.1), CREME, 1, (0.8, 0.8, 1.05))], "VgEi")
bpy.ops.object.select_all(action='DESELECT')
for o in out: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "verrueckt219.glb"), export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_texcoords=False)
if len(sys.argv) > 1:   # Vorschau: python art/verrueckt219.py Ordner
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sc.render.resolution_x = 1500; sc.render.resolution_y = 850; sc.display.shading.color_type = "MATERIAL"; sc.display.shading.light = "STUDIO"
    for m in bpy.data.materials: m.diffuse_color = m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
    x = 0; y = 0
    for i, o in enumerate(out):
        o.location = (x, y, 0); x += max(1.4, o.dimensions.x + 0.5)
        if x > 13: x = 0; y -= 4
    bpy.ops.object.camera_add(location=(6, 24, 15)); c = bpy.context.object; c.data.lens = 38
    c.rotation_euler = (Vector((6, -5, 0)) - c.location).to_track_quat("-Z", "Y").to_euler(); sc.camera = c
    sc.render.filepath = os.path.join(sys.argv[1], "v219.png"); bpy.ops.render.render(write_still=True)
