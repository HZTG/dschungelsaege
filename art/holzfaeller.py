# Kantiger Comic-Holzfaeller. Gesicht zeigt nach +Y (wird in Godot zu -Z).
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
SKIN = mat("Skin", (0.95, 0.66, 0.48))
BEARD = mat("Beard", (0.42, 0.18, 0.06))
BEARD2 = mat("BeardLight", (0.55, 0.26, 0.09))
SHIRT = mat("Shirt", (0.8, 0.1, 0.1))
HAT = mat("Hat", (0.85, 0.12, 0.1))
WOOL = mat("Wool", (0.92, 0.9, 0.85))
JEANS = mat("Jeans", (0.16, 0.26, 0.5))
JEANS2 = mat("JeansCuff", (0.3, 0.42, 0.68))
BOOT = mat("Boot", (0.33, 0.18, 0.08))
SOLE = mat("Sole", (0.1, 0.07, 0.05))
LEATHER = mat("Leather", (0.38, 0.2, 0.08))
GOLD = mat("Gold", (1.0, 0.72, 0.15), metal=0.8, rough=0.3)
WHITE = mat("EyeWhite", (1, 1, 1))
BLACK = mat("Black", (0.02, 0.02, 0.02))
RED = mat("Lips", (0.6, 0.18, 0.15))

parts = {}
# --- Beine (Pivot an der Huefte)
for side, nm in [(-1, "LegL"), (1, "LegR")]:
    x = 0.17 * side
    o = [box((0.25, 0.27, 0.36), (x, 0, 0.38), JEANS, 0.03, taper=(1.08, 1.05)),
         box((0.28, 0.3, 0.09), (x, 0, 0.2), JEANS2, 0.02),
         box((0.27, 0.42, 0.14), (x, 0.07, 0.09), BOOT, 0.04),
         box((0.29, 0.45, 0.045), (x, 0.07, 0.022), SOLE, 0.01),
         box((0.22, 0.12, 0.05), (x, 0.24, 0.14), BOOT, 0.02),
         box((0.12, 0.04, 0.02), (x, 0.2, 0.17), LEATHER)]
    parts[nm] = join(o, nm, (x, 0, 0.55))
# --- Koerper
t = [box((0.64, 0.44, 0.58), (0, 0, 0.92), SHIRT, 0.07, 2, taper=(1.12, 1.0)),
     box((0.52, 0.12, 0.34), (0, 0.2, 0.8), SHIRT, 0.05),            # Bauch
     box((0.66, 0.48, 0.1), (0, 0, 0.6), LEATHER, 0.02),              # Guertel
     box((0.16, 0.05, 0.12), (0, 0.25, 0.6), GOLD, 0.015),             # Schnalle
     box((0.08, 0.04, 0.58), (-0.17, 0.235, 0.9), LEATHER),            # Hosentraeger
     box((0.08, 0.04, 0.58), (0.17, 0.235, 0.9), LEATHER),
     box((0.08, 0.5, 0.04), (-0.17, 0.0, 1.2), LEATHER),
     box((0.08, 0.5, 0.04), (0.17, 0.0, 1.2), LEATHER),
     box((0.11, 0.02, 0.09), (-0.14, 0.23, 1.02), SHIRT, 0.01),          # Brusttasche
     box((0.5, 0.42, 0.1), (0, 0, 0.5), JEANS, 0.03),                   # Hosenbund
     box((0.36, 0.3, 0.08), (0, 0.02, 1.23), SHIRT, 0.03)]               # Kragen
for side in (-1, 1):
    t.append(box((0.14, 0.04, 0.12), (0.09 * side, 0.2, 1.22), SHIRT, 0.01, rot=(0.3, 0, 0.5 * side)))
parts["Torso"] = join(t, "Torso", (0, 0, 0))
# --- Arme (Pivot an der Schulter)
for side, nm in [(-1, "ArmL"), (1, "ArmR")]:
    x = 0.4 * side
    a = [box((0.21, 0.22, 0.3), (x, 0, 0.99), SHIRT, 0.04, taper=(1.1, 1.1)),
         ico(0.13, (x, 0, 1.1), SHIRT, 1, (1, 1, 0.8)),
         box((0.23, 0.24, 0.08), (x, 0, 0.82), SHIRT, 0.02),               # hochgekrempelt
         box((0.16, 0.17, 0.16), (x, 0, 0.72), SKIN, 0.03, taper=(0.9, 0.9)),
         box((0.18, 0.2, 0.16), (x, 0.01, 0.6), SKIN, 0.04),               # Faust
         box((0.07, 0.08, 0.07), (x - 0.06 * side, 0.08, 0.63), SKIN, 0.015)]  # Daumen
    parts[nm] = join(a, nm, (x, 0, 1.12))
# --- Kopf (Pivot am Hals)
H = 1.5
h = [box((0.46, 0.44, 0.46), (0, 0, H), SKIN, 0.07, 2),
     box((0.11, 0.14, 0.12), (0, 0.25, H - 0.02), SKIN, 0.03, taper=(0.8, 0.7)),   # Knollennase
     box((0.07, 0.1, 0.12), (-0.24, 0, H), SKIN, 0.02), box((0.07, 0.1, 0.12), (0.24, 0, H), SKIN, 0.02)]
for side in (-1, 1):
    h += [box((0.09, 0.03, 0.07), (0.1 * side, 0.215, H + 0.06), WHITE, 0.01),
          box((0.045, 0.03, 0.05), (0.1 * side, 0.228, H + 0.055), BLACK),
          box((0.15, 0.06, 0.05), (0.1 * side, 0.22, H + 0.13), BEARD, 0.015, rot=(0, 0.25 * side, 0)),  # buschige Brauen
          box((0.06, 0.08, 0.2), (0.215 * side, 0.08, H - 0.05), BEARD, 0.02)]                             # Koteletten
# Grosser Vollbart (kantige Bloecke)
h += [box((0.5, 0.2, 0.26), (0, 0.17, H - 0.2), BEARD, 0.05, taper=(1.0, 1.0)),
      box((0.42, 0.2, 0.22), (0, 0.2, H - 0.38), BEARD, 0.05, taper=(1.15, 1.0)),
      box((0.28, 0.17, 0.16), (0, 0.22, H - 0.53), BEARD, 0.04, taper=(1.3, 1.0)),
      box((0.12, 0.12, 0.1), (0, 0.24, H - 0.63), BEARD, 0.03, taper=(1.8, 1.0)),
      box((0.16, 0.05, 0.12), (-0.11, 0.29, H - 0.3), BEARD2, 0.02, rot=(0.2, 0, 0.2)),   # Straehnen
      box((0.16, 0.05, 0.12), (0.11, 0.29, H - 0.36), BEARD2, 0.02, rot=(0.2, 0, -0.2)),
      box((0.14, 0.07, 0.07), (-0.08, 0.29, H - 0.08), BEARD2, 0.02, rot=(0, -0.35, 0)),   # Schnurrbart
      box((0.14, 0.07, 0.07), (0.08, 0.29, H - 0.08), BEARD2, 0.02, rot=(0, 0.35, 0)),
      box((0.1, 0.03, 0.03), (0, 0.27, H - 0.15), RED)]
h += [box((0.44, 0.07, 0.2), (0, -0.215, H + 0.04), BEARD, 0.02),     # Haare hinten
      box((0.36, 0.06, 0.08), (0, -0.22, H - 0.09), BEARD, 0.02)]
# Wollmuetze mit Umschlag und Bommel
h += [cyl(0.25, 0.1, (0, 0, H + 0.21), HAT, 10, bevel=0.02),
      cyl(0.245, 0.2, (0, -0.01, H + 0.34), HAT, 10, r2=0.16),
      cyl(0.262, 0.1, (0, 0, H + 0.2), WOOL, 10, bevel=0.015),
      ico(0.085, (0, -0.02, H + 0.5), WOOL, 1)]
parts["Head"] = join(h, "Head", (0, 0, H))
out = os.path.join(os.path.dirname(__file__), "..", "models", "holzfaeller.glb")
export(out)
render_icon(os.path.join(os.path.dirname(__file__), "preview_holzfaeller.png"), list(parts.values()), 512, cam_dir=(0.6, 1.6, 0.5))
print("OK", out)
