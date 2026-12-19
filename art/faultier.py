# Faultier "Fritz" sitzt im Schneidersitz am Lagerfeuer und spielt Gitarre.
# Blender: z oben, Gesicht +Y (Godot -Z). Teile: FritzKoerper (mit Beinen + Gitarre), FritzKopf (Hals), FritzArm (Schlagarm, Schulter).
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
FUR = mat("SlothFur", (0.5, 0.4, 0.3)); FURD = mat("SlothFurDark", (0.36, 0.28, 0.2)); FACE = mat("SlothFace", (0.86, 0.77, 0.6))
EYE = mat("SlothEyePatch", (0.22, 0.15, 0.1)); WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLACK = mat("Pupil", (0.05, 0.05, 0.06))
CLAW = mat("Claw", (0.92, 0.88, 0.75)); STRAW = mat("Straw", (0.9, 0.75, 0.38)); RIB = mat("HatBand", (0.75, 0.18, 0.15))
GUIT = mat("GuitarBody", (0.85, 0.45, 0.15)); GUITD = mat("GuitarDark", (0.35, 0.2, 0.1)); STR = mat("String", (0.9, 0.9, 0.85), 0.8, 0.3)
SHIRT = mat("HawaiiShirt", (0.15, 0.55, 0.6)); FLOWER = mat("Flower", (0.98, 0.85, 0.35))
parts = {}
# Rumpf: birnenfoermig, offenes Hawaiihemd, Schneidersitz
k = [box((0.7, 0.55, 0.55), (0, 0, 0.55), FUR, 0.12, taper=(0.82, 0.82)),
     box((0.4, 0.06, 0.45), (0, 0.27, 0.55), FACE, 0.05),
     box((0.74, 0.5, 0.42), (0, -0.04, 0.62), SHIRT, 0.06, taper=(0.85, 0.9)),
     box((0.3, 0.53, 0.44), (0, -0.02, 0.61), FUR, 0.05)]                         # Hemd offen vorne
for p in ((0.3, 0.1, 0.7), (-0.32, -0.1, 0.55), (0.25, -0.25, 0.5), (-0.2, -0.27, 0.75)):
    k.append(box((0.08, 0.08, 0.08), p, FLOWER, 0.02))
for s in (-1, 1):  # gekreuzte Beine + Krallenfuesse
    k += [box((0.55, 0.2, 0.18), (0.12 * s, 0.22, 0.12), FURD, 0.06, rot=(0, 0, 0.35 * s)),
          box((0.16, 0.18, 0.12), (-0.24 * s, 0.38, 0.1), FURD, 0.04)]
    for c in (-1, 0, 1):
        k.append(box((0.03, 0.1, 0.03), (-0.24 * s + c * 0.05, 0.49, 0.07), CLAW, rot=(0.5, 0, 0)))
# Gitarre quer vor dem Bauch (Hals nach links oben), linke Pfote greift den Hals
g = [box((0.42, 0.1, 0.36), (0.12, 0.38, 0.45), GUIT, 0.08), box((0.32, 0.1, 0.28), (-0.15, 0.38, 0.5), GUIT, 0.07),
     cyl(0.07, 0.03, (0.02, 0.44, 0.47), GUITD, rot=(1.5708, 0, 0)),
     box((0.7, 0.06, 0.08), (-0.6, 0.39, 0.62), GUITD, 0.01, rot=(0, -0.22, 0)),
     box((0.14, 0.07, 0.12), (-0.98, 0.39, 0.71), GUITD, 0.02, rot=(0, -0.22, 0)),
     box((0.9, 0.012, 0.04), (-0.4, 0.44, 0.58), STR, rot=(0, -0.22, 0)),
     box((0.14, 0.12, 0.13), (-0.72, 0.38, 0.65), FUR, 0.04),
     box((0.04, 0.12, 0.04), (-0.68, 0.45, 0.6), CLAW), box((0.04, 0.12, 0.04), (-0.75, 0.45, 0.62), CLAW),
     box((0.14, 0.4, 0.14), (-0.5, 0.18, 0.75), FUR, 0.04, rot=(0.6, 0, -0.9))]      # linker Arm
parts["FritzKoerper"] = join(k + g, "FritzKoerper", origin=(0, 0, 0))
# Kopf: Augenflecken, muede Lider, schiefes Laecheln, Strohhut mit Blume
h = [box((0.5, 0.44, 0.42), (0, 0, 1.08), FUR, 0.12),
     box((0.42, 0.1, 0.32), (0, 0.19, 1.06), FACE, 0.08),
     box((0.1, 0.06, 0.07), (0, 0.26, 1.04), BLACK, 0.02),
     box((0.16, 0.03, 0.03), (0, 0.25, 0.96), FURD, rot=(0, 0.12, 0))]
for s in (-1, 1):
    h += [box((0.16, 0.04, 0.09), (0.11 * s, 0.24, 1.11), EYE, 0.02, rot=(0, 0.3 * s, 0)),
          box((0.07, 0.03, 0.06), (0.1 * s, 0.26, 1.11), WHITE), box((0.04, 0.03, 0.03), (0.1 * s, 0.275, 1.1), BLACK),
          box((0.09, 0.035, 0.035), (0.1 * s, 0.27, 1.14), FURD)]
h += [cyl(0.42, 0.03, (0, 0, 1.3), STRAW, verts=12), cyl(0.24, 0.16, (0, 0, 1.38), STRAW, verts=12),
      cyl(0.245, 0.04, (0, 0, 1.34), RIB, verts=12), box((0.08, 0.06, 0.08), (0.2, 0.12, 1.36), FLOWER, 0.02)]
parts["FritzKopf"] = join(h, "FritzKopf", origin=(0, 0, 0.88))
# Schlagarm rechts, Pfote ueber dem Schallloch
a = [box((0.15, 0.15, 0.36), (0.42, 0.1, 0.72), FUR, 0.04, rot=(0.6, 0, 0.35)),
     box((0.14, 0.13, 0.14), (0.3, 0.4, 0.55), FUR, 0.04)]
for c in (-1, 0, 1):
    a.append(box((0.03, 0.12, 0.03), (0.3 + c * 0.04, 0.48, 0.5), CLAW, rot=(0.9, 0, 0)))
parts["FritzArm"] = join(a, "FritzArm", origin=(0.36, 0, 0.85))
export(os.path.join(D, "..", "models", "faultier.glb"))
render_icon(os.path.join(D, "..", "icons", "faultier.png"), list(parts.values()), 128, cam_dir=(0.6, 1.6, 0.6))
print("OK")
