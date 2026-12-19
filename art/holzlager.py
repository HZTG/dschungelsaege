# Holzlager wie in The Forest: Kufen-Gestell mit Eckpfosten, Staemme liegen quer (die Staemme selbst setzt das Spiel).
# Blender: z oben, +Y vorne. Breite x 3.6, Tiefe y 2.0. Innenraum fuer Staemme: x -1.6..1.6, y -0.85..0.85, z 0.35..2.0
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
WOOD = mat("RackWood", (0.55, 0.36, 0.2)); DARK = mat("RackDark", (0.36, 0.23, 0.12)); ROPE = mat("Rope", (0.78, 0.66, 0.42))
IRON = mat("Iron", (0.4, 0.4, 0.44), 0.6, 0.5); SIGN = mat("Sign", (0.72, 0.52, 0.3)); INKM = mat("SignInk", (0.25, 0.14, 0.06))
p = []
for y in (-0.95, 0.95):  # Kufen, vorne hochgebogen
    p += [box((3.9, 0.26, 0.24), (0, y, 0.12), DARK, 0.04), box((0.4, 0.26, 0.24), (2.05, y, 0.26), DARK, 0.04, rot=(0, -0.6, 0))]
for x in (-1.3, -0.45, 0.45, 1.3):  # Querbretter als Boden
    p.append(box((0.3, 2.1, 0.1), (x, 0, 0.29), WOOD, 0.02))
for x in (-1.75, 1.75):
    for y in (-0.95, 0.95):
        p += [box((0.22, 0.22, 2.1), (x, y, 1.3), WOOD, 0.04, taper=(0.85, 0.85)),
              box((0.27, 0.27, 0.12), (x, y, 1.9), ROPE, 0.02), box((0.27, 0.27, 0.12), (x, y, 0.9), ROPE, 0.02),
              box((0.16, 0.16, 0.18), (x, y, 2.42), DARK, 0.03, taper=(0.4, 0.4))]   # angespitzte Pfostenenden
    p += [box((0.14, 1.9, 0.14), (x, 0, 2.1), WOOD, 0.03), box((0.12, 0.12, 2.3), (x, 0, 1.25), DARK, 0.02, rot=(0.98, 0, 0)),
          box((0.06, 0.32, 0.32), (x * 1.04, -0.95, 0.24), IRON)]
# Schild vorne: "HOLZ" in Kerben
p += [box((1.0, 0.08, 0.5), (0, -1.05, 2.35), SIGN, 0.03), box((0.06, 0.06, 0.4), (-0.42, -1.04, 2.0), ROPE), box((0.06, 0.06, 0.4), (0.42, -1.04, 2.0), ROPE)]
for i, x in enumerate((-0.3, -0.1, 0.1, 0.3)):
    p.append(box((0.08, 0.03, 0.28), (x, -1.1, 2.35), INKM))
rack = join(p, "Holzlager")
export(os.path.join(D, "..", "models", "holzlager.glb"))
render_icon(os.path.join(D, "..", "icons", "st_holzlager.png"), [rack], 128, cam_dir=(1.0, -1.6, 1.0))
print("OK")
