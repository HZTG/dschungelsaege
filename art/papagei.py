# Begleiter-Papagei "Paco": Koerper + 2 Fluegel (Ursprung = Schulter, zum Flattern). Blender: z oben, Gesicht +Y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
RED = mat("ParrotRed", (0.9, 0.15, 0.12)); YEL = mat("ParrotYellow", (1.0, 0.8, 0.15)); BLU = mat("ParrotBlue", (0.15, 0.4, 0.9))
BEAK = mat("Beak", (0.95, 0.85, 0.6)); BEAKD = mat("BeakDark", (0.2, 0.18, 0.18)); WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLACK = mat("Pupil", (0.05, 0.05, 0.06))
FOOT = mat("Foot", (0.45, 0.45, 0.48))
b = [box((0.2, 0.22, 0.26), (0, 0, 0.2), RED, 0.04, taper=(0.85, 0.8)),        # Bauch
     box((0.18, 0.18, 0.17), (0, 0.04, 0.4), RED, 0.04),                       # Kopf
     box((0.13, 0.06, 0.1), (0, 0.12, 0.42), WHITE, 0.02),                     # helles Gesicht
     prism([(0.13, 0.42), (0.22, 0.4), (0.2, 0.33), (0.13, 0.35)], 0.07, (0, 0, 0), BEAK, plane='YZ', sharp={1}),  # Schnabel oben
     box((0.06, 0.05, 0.04), (0, 0.15, 0.33), BEAKD, 0.01),
     prism([(-0.08, 0.14), (-0.14, -0.05), (-0.2, -0.22), (-0.1, -0.22), (-0.04, 0.1)], 0.1, (0, 0, 0), BLU, plane='YZ'),  # Schwanz
     prism([(-0.1, 0.0), (-0.16, -0.18), (-0.12, -0.18)], 0.04, (0, 0, 0), YEL, plane='YZ'),
     box((0.06, 0.06, 0.06), (0, -0.02, 0.5), RED, 0.01, rot=(0.3, 0, 0)),    # Federschopf
     box((0.05, 0.05, 0.05), (0, -0.05, 0.53), YEL, 0.01, rot=(0.5, 0, 0))]
for s in (-1, 1):
    b += [box((0.04, 0.02, 0.05), (s * 0.05, 0.135, 0.44), BLACK), box((0.03, 0.09, 0.03), (s * 0.05, 0.03, 0.04), FOOT)]
body = join(b, "Papagei")
wings = []
for s, nm in ((-1, "PWingL"), (1, "PWingR")):
    w = [box((0.05, 0.2, 0.22), (s * 0.12, -0.02, 0.17), BLU, 0.02, taper=(1, 0.6)),
         box((0.055, 0.14, 0.08), (s * 0.12, 0.0, 0.25), YEL, 0.015),
         box((0.04, 0.12, 0.12), (s * 0.12, -0.08, 0.04), RED, 0.015)]
    wings.append(join(w, nm, origin=(s * 0.1, 0, 0.28)))
export(os.path.join(D, "..", "models", "papagei.glb"))
render_icon(os.path.join(D, "..", "icons", "papagei.png"), [body] + wings, 128, cam_dir=(1.3, 1.6, 0.6))
