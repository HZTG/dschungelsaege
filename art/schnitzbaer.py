# Bild vom geschnitzten Bären für die Schnitzbank (feste.fill_schnitzen, Fund 195) -> icons/fig_baer.png. Blender: z oben, Front +Y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
I = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "icons")
H = mat("WoodMid", (0.6, 0.38, 0.2)); HL = mat("WoodLight", (0.82, 0.6, 0.36)); HD = mat("WoodDark", (0.2, 0.11, 0.06)); ST = mat("Stirnholz", (0.72, 0.5, 0.28))
b = [cyl(0.62, 0.16, (0, 0, 0.08), ST, 9, bevel=0.02), cyl(0.64, 0.05, (0, 0, 0.03), H, 9)]  # sitzt auf einer Baumscheibe
b += [ico(0.42, (0, -0.04, 0.6), H, 1, (1.0, 0.85, 1.08)), ico(0.27, (0, 0.2, 0.56), HL, 1, (0.95, 0.65, 1.1))]
b += [ico(0.37, (0, 0.06, 1.2), H, 1, (1.05, 0.92, 0.92)), ico(0.17, (0, 0.36, 1.1), HL, 1, (1.1, 0.9, 0.8)), ico(0.065, (0, 0.52, 1.16), HD, 1, (1.3, 0.8, 0.9))]
for s in (-1, 1):
    b += [ico(0.13, (s * 0.28, 0.0, 1.5), H, 1, (1, 0.6, 1)), ico(0.075, (s * 0.28, 0.065, 1.5), HL, 1, (1, 0.6, 1)), ico(0.045, (s * 0.14, 0.385, 1.28), HD, 1)]
    b += [ico(0.16, (s * 0.42, 0.14, 0.74), H, 1, (0.8, 0.95, 1.5)), ico(0.19, (s * 0.3, 0.36, 0.3), H, 1, (0.95, 1.2, 0.85)), ico(0.1, (s * 0.31, 0.56, 0.32), HL, 1, (1, 0.5, 1))]
render_icon(os.path.join(I, "fig_baer.png"), [join(b, "Baer")], 128, cam_dir=(0.55, 1.6, 0.35))
