# Update 42 "Auftraege, Jahreszeiten & Tiere": Auftragsbrett mit Zetteln, Tukan-Bote (Fluegel einzeln),
# Gummi-Ente (Angel-Fund) + Icons. Blender: z oben, Gesicht +Y (= Godot -Z).
# -> models/auftraege.glb (Brett, TukanKoerper, TukanFluegelL, TukanFluegelR, Ente)
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")

reset()
WOOD = mat("Wood", (0.55, 0.36, 0.2)); WOODD = mat("WoodDark", (0.33, 0.2, 0.1)); ROOF = mat("Roof", (0.62, 0.22, 0.15))
PAPER = mat("Paper", (0.95, 0.9, 0.75)); PAPER2 = mat("Paper2", (0.9, 0.82, 0.6)); RED = mat("Seal", (0.8, 0.15, 0.12))
INK = mat("Ink", (0.2, 0.15, 0.1)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.85, 0.3); NAIL = mat("Metal", (0.55, 0.55, 0.6), 0.8, 0.4)
BLACK = mat("Feather", (0.08, 0.08, 0.1)); WHITE = mat("Chest", (0.97, 0.95, 0.88)); BEAK = mat("Beak", (1.0, 0.55, 0.1))
BEAKT = mat("BeakTip", (0.85, 0.15, 0.1)); BLUE = mat("EyeRing", (0.3, 0.6, 0.95)); EYE = mat("Eye", (0.03, 0.03, 0.04))
DUCK = mat("Duck", (1.0, 0.85, 0.15)); DUCKB = mat("DuckBeak", (1.0, 0.5, 0.1))
out = []
# Auftragsbrett: zwei Pfosten, Brett, kleines Dach, Zettel mit Siegel, Stempelkarte, Glocke
b = [box((0.18, 0.18, 2.8), (-1.1, 0, 1.4), WOOD, 0.03), box((0.18, 0.18, 2.8), (1.1, 0, 1.4), WOOD, 0.03),
     box((2.4, 0.12, 1.5), (0, 0.02, 1.75), WOODD, 0.03),
     box((2.8, 1.0, 0.1), (0, -0.05, 2.85), ROOF, 0.03, rot=(0.25, 0, 0)), box((2.8, 1.0, 0.1), (0, -0.05, 2.85), ROOF, 0.03, rot=(-0.25, 0, 0)),
     box((2.0, 0.2, 0.3), (0, 0.06, 0.95), WOOD, 0.03)]
for i, (x, z, r) in enumerate([(-0.7, 2.0, 0.08), (0.0, 2.05, -0.05), (0.7, 1.98, 0.06), (-0.4, 1.4, -0.04), (0.45, 1.38, 0.07)]):
    b += [box((0.5, 0.02, 0.62), (x, 0.1, z), PAPER if i % 2 == 0 else PAPER2, 0, rot=(0, r, 0)),
          box((0.3, 0.025, 0.03), (x, 0.11, z + 0.15), INK), box((0.36, 0.025, 0.03), (x, 0.11, z + 0.05), INK),
          box((0.22, 0.025, 0.03), (x, 0.11, z - 0.05), INK), cyl(0.06, 0.03, (x + 0.12, 0.12, z - 0.2), RED, 8, rot=(1.57, 0, 0)),
          ico(0.03, (x, 0.13, z + 0.28), NAIL, 1)]
b += [box((0.7, 0.12, 0.12), (0, 0.06, 2.55), GOLD, 0.02), cyl(0.12, 0.2, (1.25, 0.2, 2.35), GOLD, 8, r2=0.05)]
out.append(join(b, "Brett"))
# Tukan: schwarzer Koerper, weisse Brust, riesiger Orange-Schnabel mit roter Spitze, blauer Augenring
t = [ico(0.28, (0, 0, 0), BLACK, 1, (0.85, 1.25, 0.9)), ico(0.2, (0, 0.2, 0.03), WHITE, 1, (0.85, 0.6, 0.8)),
     ico(0.2, (0, 0.28, 0.28), BLACK, 1),
     box((0.14, 0.5, 0.16), (0, 0.66, 0.26), BEAK, 0.05, taper=(0.6, 1.0)), box((0.12, 0.12, 0.13), (0, 0.9, 0.24), BEAKT, 0.04),
     box((0.3, 0.32, 0.06), (0, -0.48, -0.02), BLACK, 0.02, rot=(0.3, 0, 0)), box((0.18, 0.06, 0.06), (0, 0.42, 0.33), INK)]
for s in (-1, 1):
    t += [ico(0.06, (0.13 * s, 0.38, 0.34), BLUE, 1), ico(0.03, (0.16 * s, 0.4, 0.35), EYE, 1),
          box((0.04, 0.12, 0.04), (0.08 * s, -0.05, -0.28), BEAK, 0.01)]
t.append(box((0.26, 0.02, 0.18), (0, 0.16, -0.24), PAPER, 0, rot=(0.6, 0, 0)))  # Brief in den Krallen
out.append(join(t, "TukanKoerper"))
for s, nm in ((-1, "TukanFluegelL"), (1, "TukanFluegelR")):
    out.append(join([box((0.5, 0.36, 0.05), (0.33 * s, -0.04, 0.05), BLACK, 0.02, taper=(0.7, 1)),
                     box((0.22, 0.2, 0.051), (0.48 * s, -0.12, 0.05), WHITE, 0.01)], nm, origin=(0.12 * s, 0, 0.05)))
# Gummi-Ente
e = [ico(0.3, (0, 0, 0.25), DUCK, 2, (1.0, 1.25, 0.75)), ico(0.2, (0, 0.2, 0.6), DUCK, 2),
     box((0.16, 0.18, 0.07), (0, 0.42, 0.57), DUCKB, 0.03), box((0.2, 0.24, 0.12), (0, -0.33, 0.37), DUCK, 0.05, rot=(-0.5, 0, 0))]
for s in (-1, 1):
    e += [ico(0.04, (0.1 * s, 0.35, 0.66), EYE, 1)]
out.append(join(e, "Ente"))
export(os.path.join(M, "auftraege.glb"))
render_icon(os.path.join(I, "auftrag.png"), [out[0]], 128, cam_dir=(0.3, 1.8, 0.4))
render_icon(os.path.join(I, "tukan.png"), [out[1], out[2], out[3]], 128, cam_dir=(1.4, 1.2, 0.4))
render_icon(os.path.join(I, "item_ente.png"), [out[4]], 128, cam_dir=(0.9, 1.4, 0.6))
print("OK")
