# Kantiger Comic-Holzfaeller, gebaut aus dem Figuren-Baukasten (art/figur_kit.py). Gesicht zeigt nach +Y (wird in Godot zu -Z).
# Teile (Ursprung am Gelenk, player.gd): LegL/LegR (Hüfte), Torso, ArmL/ArmR (Schulter), Head (Hals, mit Bart und Mütze).
# Material-Namen Shirt/Hat/Beard/BeardLight färbt player.gd je Look um, also nicht umbenennen.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
reset()
SKIN = pm("Skin")
BEARD = pm("Beard"); BEARD2 = pm("BeardLight")
SHIRT = mat("Shirt", (0.8, 0.1, 0.1)); SHIRT2 = mat("ShirtCuff", (0.62, 0.08, 0.08))
HAT = mat("Hat", (0.85, 0.12, 0.1)); WOOL = mat("Wool", (0.92, 0.9, 0.85))
JEANS = mat("Jeans", (0.16, 0.26, 0.5)); JEANS2 = mat("JeansCuff", (0.3, 0.42, 0.68))
LEATHER = pm("Leather"); GOLD = mat("Gold", PAL["Gold"], metal=0.8, rough=0.3)

f = Figur(1.0)
beine(f, JEANS, stulpe=JEANS2)
rumpf(f, SHIRT, JEANS, LEATHER, GOLD)
t = []
for s in (-1, 1):  # Hosenträger mit Clips, Brusttasche mit Knopf
    t += [box((0.08, 0.04, 0.6), (0.16 * s, 0.215, 0.92), LEATHER, taper=(1.0, 1.0), rot=(0.06, 0, 0)),
          box((0.08, 0.52, 0.04), (0.17 * s, 0.0, 1.22), LEATHER),
          box((0.09, 0.05, 0.05), (0.16 * s, 0.235, 0.68), GOLD, 0.01)]
t += [box((0.13, 0.03, 0.11), (-0.14, 0.228, 1.04), SHIRT2, 0.012), box((0.03, 0.02, 0.03), (-0.14, 0.245, 1.08), GOLD),
      box((0.03, 0.02, 0.03), (0, 0.235, 0.96), WOOL), box((0.03, 0.02, 0.03), (0, 0.24, 0.82), WOOL)]  # Hemdknöpfe
f.add("Torso", *t)
arme(f, SHIRT, SKIN, krempel=SHIRT2)
kopf(f, SKIN, haar=BEARD, haarstil="muetze", bart=BEARD, bart2=BEARD2, bartstil="voll", blick="hart")
f.add("Head", *muetze(HAT, WOOL, WOOL))
parts = f.fertig()
out = os.path.join(os.path.dirname(__file__), "..", "models", "holzfaeller.glb")
export(out)
render_icon(os.path.join(os.path.dirname(__file__), "preview_holzfaeller.png"), list(parts.values()), 512, cam_dir=(0.6, 1.6, 0.5))
print("OK", out)
