# Enten-Sockel im Camp (entensockel.gd): Stufe, Block mit Holz-Rahmen fürs Schild, Platte mit 10 Mulden für die kleinen
# Enten, runder Aufsatz für die goldene. Grundfläche 1.46 x 1.46 m. Vorderseite = Blender +Y (Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
ST = mat("Stone", (0.78, 0.76, 0.71)); SD = mat("StoneDark", (0.56, 0.55, 0.53)); WD = mat("WoodDark", (0.46, 0.29, 0.16))
s = [box((1.46, 1.46, 0.16), (0, 0, 0.08), SD, 0.04), box((1.1, 1.1, 0.78), (0, 0, 0.55), ST, 0.05, taper=(0.96, 0.96)),
     box((1.36, 1.36, 0.14), (0, 0, 0.99), ST, 0.04), cyl(0.3, 0.24, (0, 0, 1.18), ST, 10, bevel=0.03),
     box((1.12, 0.07, 0.7), (0, 0.555, 0.54), WD, 0.02)]
for i in range(10):
    a = i * math.tau / 10
    s.append(cyl(0.095, 0.012, (math.sin(a) * 0.51, math.cos(a) * 0.51, 1.063), SD, 8))
export(os.path.join(os.path.dirname(__file__), "..", "models", "ente.glb"), [join(s, "EntenSockel")])
