# Banditen-Affe "Bruno" (Gegner): einzelne Teile zum Animieren. Ursprung jedes Teils = Gelenk.
# Blender: z oben, Gesicht +Y (Godot -Z). Teile: AffeKoerper (Huefte bei z 0.55), AffeKopf (Hals z 1.05),
# AffeArmL/R (Schulter), AffeBeinL/R (Huefte), AffeSchwanz (Steiss).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
FUR = mat("Fur", (0.45, 0.28, 0.15)); FURD = mat("FurDark", (0.32, 0.19, 0.1)); SKIN = mat("MonkeySkin", (0.9, 0.72, 0.55))
MASK = mat("BanditMask", (0.08, 0.08, 0.1)); BAND = mat("Bandana", (0.8, 0.12, 0.12)); DOT = mat("BandanaDot", (0.98, 0.95, 0.9))
VEST = mat("Vest", (0.25, 0.35, 0.2)); SACK = mat("LootSack", (0.72, 0.6, 0.4)); ROPE = mat("Rope", (0.55, 0.45, 0.3))
WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLACK = mat("Pupil", (0.05, 0.05, 0.06)); TOOTH = mat("Tooth", (1, 1, 0.92)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3)
parts = {}
# Koerper: gedrungener Rumpf mit Weste, heller Bauch, Beute-Sack auf dem Ruecken
k = [box((0.56, 0.42, 0.55), (0, 0, 0.82), FUR, 0.08, taper=(0.85, 0.85)),
     box((0.34, 0.06, 0.38), (0, 0.21, 0.8), SKIN, 0.04),
     box((0.6, 0.44, 0.34), (0, 0, 0.92), VEST, 0.05, taper=(0.9, 0.95)),
     box((0.22, 0.47, 0.36), (0, 0.0, 0.91), FUR, 0.03),             # Westen-Oeffnung vorne
     box((0.58, 0.44, 0.1), (0, 0, 0.62), FURD, 0.03),                # Guertel-Fell
     box((0.12, 0.05, 0.1), (0, 0.23, 0.62), GOLD, 0.01),            # Guertelschnalle
     ico(0.3, (0, -0.36, 0.92), SACK, 1, (1, 0.8, 1.1)), box((0.14, 0.12, 0.12), (0, -0.36, 1.22), ROPE, 0.03),
     box((0.04, 0.45, 0.04), (0.2, -0.1, 1.0), ROPE, rot=(0.5, 0, 0)), box((0.04, 0.45, 0.04), (-0.2, -0.1, 1.0), ROPE, rot=(0.5, 0, 0)),
     box((0.07, 0.05, 0.07), (0.05, -0.62, 0.95), GOLD), box((0.06, 0.05, 0.06), (-0.08, -0.6, 0.86), GOLD)]  # Muenzen fallen raus
parts["AffeKoerper"] = join(k, "AffeKoerper", origin=(0, 0, 0.55))
# Kopf: breites Gesicht, Banditenmaske, Bandana mit Knoten, freches Grinsen mit Zahnluecke, Ohren
h = [box((0.5, 0.44, 0.44), (0, 0, 1.3), FUR, 0.08),
     box((0.4, 0.12, 0.3), (0, 0.2, 1.25), SKIN, 0.05),
     box((0.26, 0.12, 0.14), (0, 0.27, 1.14), SKIN, 0.04),               # Schnauze
     box((0.2, 0.04, 0.04), (0, 0.33, 1.11), BLACK),                     # Grinsen
     box((0.05, 0.03, 0.05), (0.04, 0.34, 1.09), TOOTH), box((0.05, 0.03, 0.05), (-0.05, 0.34, 1.09), TOOTH),
     box((0.48, 0.06, 0.1), (0, 0.27, 1.34), MASK),                      # Maske
     box((0.1, 0.05, 0.06), (0, 0.29, 1.2), FURD)]                       # Nase
for s in (-1, 1):
    h += [box((0.11, 0.04, 0.08), (0.11 * s, 0.3, 1.34), WHITE), box((0.05, 0.03, 0.06), (0.1 * s, 0.32, 1.33), BLACK),
          box((0.12, 0.03, 0.04), (0.11 * s, 0.31, 1.42), FURD, rot=(0, -0.35 * s, 0)),                   # boese Augenbrauen
          box((0.08, 0.16, 0.18), (0.29 * s, 0, 1.32), SKIN, 0.03), box((0.06, 0.1, 0.12), (0.31 * s, 0.01, 1.32), FURD),
          box((0.16, 0.05, 0.16), (0.33 * s, -0.04, 1.36), MASK, rot=(0.3, 0, 0.4 * s))]                 # Maskenbaender
h += [box((0.54, 0.48, 0.14), (0, -0.01, 1.5), BAND, 0.04, taper=(0.9, 0.9)),
      box((0.06, 0.03, 0.06), (0.12, 0.23, 1.52), DOT), box((0.06, 0.03, 0.06), (-0.14, 0.22, 1.47), DOT), box((0.06, 0.03, 0.06), (0.2, 0.0, 1.57), DOT),
      box((0.12, 0.12, 0.12), (0, -0.27, 1.48), BAND, 0.03),
      box((0.08, 0.2, 0.08), (0.06, -0.38, 1.38), BAND, 0.02, rot=(0.6, 0, 0.3)), box((0.08, 0.2, 0.08), (-0.06, -0.38, 1.4), BAND, 0.02, rot=(0.8, 0, -0.3))]
parts["AffeKopf"] = join(h, "AffeKopf", origin=(0, 0, 1.08))
# Arme: lang, Hand gross (Ursprung Schulter)
for s, nm in ((-1, "AffeArmL"), (1, "AffeArmR")):
    a = [box((0.15, 0.15, 0.36), (0.38 * s, 0, 0.88), FUR, 0.04), box((0.13, 0.13, 0.3), (0.4 * s, 0.02, 0.58), FUR, 0.04),
         box((0.17, 0.17, 0.14), (0.4 * s, 0.03, 0.38), SKIN, 0.04), box((0.05, 0.1, 0.08), (0.35 * s, 0.1, 0.36), SKIN, 0.01)]
    parts[nm] = join(a, nm, origin=(0.34 * s, 0, 1.04))
for s, nm in ((-1, "AffeBeinL"), (1, "AffeBeinR")):
    l = [box((0.17, 0.18, 0.3), (0.15 * s, 0, 0.42), FURD, 0.04), box((0.2, 0.3, 0.1), (0.15 * s, 0.06, 0.24), SKIN, 0.03)]
    parts[nm] = join(l, nm, origin=(0.15 * s, 0, 0.55))
t = []
for i in range(7):  # geringelter Schwanz
    a = i * 0.55
    t.append(box((0.08, 0.08, 0.14), (0, -0.25 - i * 0.07, 0.62 + math.sin(a) * 0.12 + i * 0.06), FUR if i % 2 else FURD, 0.02))
parts["AffeSchwanz"] = join(t, "AffeSchwanz", origin=(0, -0.2, 0.6))
export(os.path.join(D, "..", "models", "affe.glb"))
render_icon(os.path.join(D, "..", "icons", "affe.png"), list(parts.values()), 128, cam_dir=(0.9, 1.6, 0.5))
print("OK")
