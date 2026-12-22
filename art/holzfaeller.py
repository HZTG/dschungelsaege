# Comic-Holzfaeller (Held), gebaut aus dem Figuren-Baukasten (art/figur_kit.py). Gesicht zeigt nach +Y (Godot -Z).
# Teile (Ursprung am Gelenk, player.gd): LegL/LegR (Hüfte), Torso, ArmL/ArmR (Schulter), Head (Hals, mit Bart und Mütze).
# Material-Namen Shirt/Hat/Wool/Beard/BeardLight/Leather färben player.gd und look.gd je Look um, also nicht umbenennen.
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

# Fassbrust, breite Schultern, schmalere Hüfte, kräftige Unterarme
f = Figur(1.0, schulter=0.33, brust=0.35, taille=0.26, huefte=0.26, tief=1.12, arm=1.12, bein=1.05)
beine(f, JEANS, stulpe=JEANS2)
rumpf(f, SHIRT, JEANS, LEATHER, GOLD)
f.add("Torso", *traeger(f, LEATHER))
f.add("Torso", auf(f.rumpf_obj, -0.15, 1.02, (0.13, 0.025, 0.12), SHIRT2), auf(f.rumpf_obj, -0.15, 1.07, (0.03, 0.03, 0.03), GOLD, tiefe=-0.012),
      *knoepfe(f, WOOL, (0.8, 0.94, 1.08)))
for s in (-1, 1):  # Clips der Hosenträger
    f.add("Torso", auf(f.rumpf_obj, s * 0.15, 0.66, (0.09, 0.03, 0.05), GOLD, tiefe=-0.004))
arme(f, SHIRT, SKIN, "gekrempelt")
kopf(f, SKIN, haar=BEARD, haarstil="muetze", bart=BEARD, bart2=BEARD2, bartstil="voll", blick="gerade", mund="keiner", kinn=1.15)
f.add("Head", *muetze(HAT, WOOL, WOOL))
parts = f.fertig()
out = os.path.join(os.path.dirname(__file__), "..", "models", "holzfaeller.glb")
export(out)
render_icon(os.path.join(os.path.dirname(__file__), "preview_holzfaeller.png"), list(parts.values()), 512, cam_dir=(0.6, 1.6, 0.5))
print("OK", out, {k: len(v.data.polygons) for k, v in parts.items()})
