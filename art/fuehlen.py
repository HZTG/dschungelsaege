# v33 "Faellen mit Gefuehl": Eichhoernchen, Vogel (Koerper + Fluegel zum Flattern), Harz-Tropfen (+ Icon).
# Blender: z oben, Gesicht +Y (Godot -Z). Export -> models/fuehlen.glb
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
reset()
FUR = mat("SqFur", (0.72, 0.36, 0.12)); FURL = mat("SqBelly", (0.95, 0.82, 0.62)); FURD = mat("SqDark", (0.45, 0.2, 0.07))
WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLACK = mat("Pupil", (0.05, 0.05, 0.06)); NUT = mat("Nut", (0.55, 0.36, 0.16)); CAP = mat("NutCap", (0.38, 0.25, 0.12))
# Eichhoernchen (ca. 0.45 m): sitzt aufrecht, haelt eine Eichel, dicker gelockter Schwanz
s = [box((0.16, 0.14, 0.2), (0, 0, 0.14), FUR, 0.04, taper=(0.8, 0.85)),
     box((0.1, 0.04, 0.14), (0, 0.07, 0.14), FURL, 0.02),
     box((0.13, 0.13, 0.12), (0, 0.04, 0.3), FUR, 0.035),                       # Kopf
     box((0.07, 0.07, 0.06), (0, 0.11, 0.28), FURL, 0.02),                      # Schnauze
     box((0.025, 0.02, 0.02), (0, 0.15, 0.29), BLACK),                           # Nase
     box((0.035, 0.02, 0.04), (0.04, 0.1, 0.33), WHITE), box((0.035, 0.02, 0.04), (-0.04, 0.1, 0.33), WHITE),
     box((0.018, 0.012, 0.025), (0.045, 0.112, 0.33), BLACK), box((0.018, 0.012, 0.025), (-0.035, 0.112, 0.33), BLACK),
     box((0.035, 0.02, 0.07), (0.045, 0.02, 0.39), FUR, taper=(0.4, 0.6)), box((0.035, 0.02, 0.07), (-0.045, 0.02, 0.39), FUR, taper=(0.4, 0.6)),
     box((0.012, 0.01, 0.03), (0.045, 0.02, 0.44), FURD), box((0.012, 0.01, 0.03), (-0.045, 0.02, 0.44), FURD),  # Pinselohren
     box((0.05, 0.08, 0.04), (0.06, 0.04, 0.02), FUR, 0.01), box((0.05, 0.08, 0.04), (-0.06, 0.04, 0.02), FUR, 0.01),  # Fuesse
     box((0.035, 0.05, 0.08), (0.04, 0.09, 0.18), FUR, 0.01, rot=(-0.6, 0, 0)), box((0.035, 0.05, 0.08), (-0.04, 0.09, 0.18), FUR, 0.01, rot=(-0.6, 0, 0)),
     ico(0.035, (0, 0.13, 0.2), NUT, 1, (1, 1, 1.2)), box((0.07, 0.07, 0.025), (0, 0.13, 0.235), CAP, 0.01)]
# Schwanz: Segmente in einem S-Bogen nach oben, buschig
for k in range(6):
    a = k / 5.0
    y = -0.1 - 0.12 * math.sin(a * 2.4)
    z = 0.06 + 0.42 * a
    sz = 0.1 + 0.05 * math.sin(a * math.pi)
    s.append(box((sz * 0.9, sz, sz), (0, y, z), FUR if k % 2 == 0 else FURD, 0.03, rot=(0.4 - a * 1.2, 0, 0)))
s.append(box((0.12, 0.1, 0.1), (0, -0.02, 0.5), FUR, 0.03, rot=(-0.6, 0, 0)))
sq = join(s, "Eichhoernchen")
# Vogel (Tukan-artig klein, bunt): Koerper + ein Fluegel (wird in Godot gespiegelt)
BL = mat("BirdBlue", (0.15, 0.4, 0.85)); BY = mat("BirdYellow", (1.0, 0.8, 0.15)); BO = mat("BirdBeak", (1.0, 0.5, 0.1)); BD = mat("BirdDark", (0.08, 0.1, 0.2))
b = [box((0.14, 0.26, 0.13), (0, 0, 0), BL, 0.04, taper=(0.7, 0.8)), box((0.1, 0.06, 0.09), (0, 0.11, -0.01), BY, 0.02),
     box((0.11, 0.11, 0.1), (0, 0.15, 0.06), BL, 0.03), box((0.05, 0.12, 0.05), (0, 0.26, 0.05), BO, 0.01, taper=(0.4, 0.5)),
     box((0.02, 0.02, 0.025), (0.05, 0.18, 0.09), WHITE), box((0.02, 0.02, 0.025), (-0.05, 0.18, 0.09), WHITE),
     box((0.012, 0.012, 0.015), (0.058, 0.185, 0.09), BLACK), box((0.012, 0.012, 0.015), (-0.058, 0.185, 0.09), BLACK),
     box((0.12, 0.14, 0.03), (0, -0.18, 0.02), BD, 0.01, taper=(1.3, 1.0))]
bird = join(b, "Vogel")
w = [box((0.24, 0.16, 0.025), (0.13, 0, 0.03), BL, 0.01, taper=(0.6, 1.0)), box((0.1, 0.1, 0.02), (0.27, -0.02, 0.03), BD, 0.01)]
wing = join(w, "Fluegel")
# Harz-Tropfen auf einem Rindenstueck
AM = mat("Amber", (0.8, 0.38, 0.04), 0.0, 0.15, emit=(0.25, 0.1, 0.0)); BARK = mat("BarkChip", (0.4, 0.26, 0.15)); HL = mat("Shine", (1, 1, 1), emit=(0.8, 0.8, 0.8))
h = [box((0.5, 0.3, 0.08), (0, 0, 0.04), BARK, 0.03), ico(0.16, (0, 0, 0.2), AM, 1, (1, 1, 1.2)),
     box((0.1, 0.1, 0.18), (0, 0, 0.38), AM, 0.04, taper=(0.2, 0.2)), ico(0.04, (0.06, -0.12, 0.27), HL, 0),
     ico(0.07, (0.17, 0.06, 0.1), AM, 1)]
harz = join(h, "Harz")
export(os.path.join(M, "fuehlen.glb"), [sq, bird, wing, harz])
render_icon(os.path.join(I, "item_harz.png"), [harz], 128, cam_dir=(1.0, -1.5, 0.8))
render_icon("/tmp/claude-0/t43/eich.png", [sq], 256, cam_dir=(1.2, 1.6, 0.5))
render_icon("/tmp/claude-0/t43/vogel.png", [bird, wing], 256, cam_dir=(1.0, 1.4, 0.8))
print("ok fuehlen")
