# Update 104 Rucksack-Blick (Frage 4 B): offener Leder-Rucksack von oben, innen 4x3 Fächer, Deckel nach hinten
# aufgeklappt, Riemen mit Schnallen, Seitenschlaufen. Ursprung = Boden-Mitte. Godot (x,y,z) = Blender (x,z,-y).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
LED = mat("Leder", (0.5, 0.3, 0.16)); LED2 = mat("LederDunkel", (0.36, 0.2, 0.1)); LED3 = mat("LederHell", (0.66, 0.44, 0.24))
FUT = mat("Futter", (0.72, 0.62, 0.42)); MET = mat("Messing", (0.85, 0.68, 0.3), 0.8, 0.35); ROPE = mat("Rope", (0.8, 0.68, 0.45))
r = [box((1.04, 0.78, 0.06), (0, 0, 0.03), LED2, 0.02)]
r += [box((1.04, 0.06, 0.36), (0, y, 0.2), LED, 0.02) for y in (-0.39, 0.39)]
r += [box((0.06, 0.78, 0.36), (x, 0, 0.2), LED, 0.02) for x in (-0.52, 0.52)]
r.append(box((0.98, 0.72, 0.02), (0, 0, 0.065), FUT))
for x in (-0.24, 0.0, 0.24):
    r.append(box((0.02, 0.72, 0.24), (x, 0, 0.18), LED3, 0.005))
for y in (-0.12, 0.12):
    r.append(box((0.98, 0.02, 0.24), (0, y, 0.18), LED3, 0.005))
# Nähte oben am Rand
for i in range(12):
    r.append(box((0.03, 0.07, 0.015), (-0.48 + i * 0.087, 0.39, 0.385), ROPE))
    r.append(box((0.03, 0.07, 0.015), (-0.48 + i * 0.087, -0.39, 0.385), ROPE))
# Deckel nach hinten aufgeklappt (hinten = -Y Blender = +Z Godot), mit Riemen und Schnallen
r.append(box((1.06, 0.55, 0.05), (0, -0.66, 0.5), LED, 0.03, rot=(-1.15, 0, 0)))
for x in (-0.3, 0.3):
    r.append(box((0.09, 0.62, 0.02), (x, -0.62, 0.53), LED2, 0.005, rot=(-1.15, 0, 0)))
    r.append(box((0.12, 0.03, 0.1), (x, -0.4, 0.42), MET, 0.01))
# Seitenschlaufen mit Seil
for x in (-0.58, 0.58):
    r.append(box((0.04, 0.3, 0.1), (x, 0.1, 0.25), LED2, 0.01))
    r.append(cyl(0.04, 0.32, (x, 0.1, 0.25), ROPE, 8, rot=(math.pi / 2, 0, 0)))
out = [join(r, "RucksackOffen")]
export(os.path.join(M, "rucksack3d.glb"), out)
print("OK rucksack3d")
