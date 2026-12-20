# Update 98 "Runen-Juwelen" (Adrian 20:05: "die runen so wie juwelen auf der waffe, die zeichen zeigen und leuchten").
# Eine Fassung (Messing-Ring mit Krallen), ein geschliffener Stein und je Rune ein Zeichen (gleiche Formen wie die
# Runensteine am Amboss, art/runen.py). Einheitsgroesse: Stein-Radius 1, alles schaut nach +X (flache Seite der Klinge).
# -> models/runenjuwel.glb (geladen von player.gd). Godot skaliert auf die Axt.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
BRASS = mat("Messing", (0.85, 0.62, 0.25), 0.9, 0.3)
DARK = mat("FassungDunkel", (0.25, 0.2, 0.15), 0.6, 0.5)
GEM = mat("Stein", (1, 1, 1), 0.1, 0.15)   # wird in Godot pro Rune eingefaerbt
GLY = mat("Zeichen", (1, 1, 1))             # leuchtet in Godot
out = []

# Fassung: flacher Ring (Achse X), dunkler Boden, 6 Krallen
f = [cyl(1.25, 0.35, (0.0, 0, 0), BRASS, 12, rot=(0, math.pi / 2, 0)), cyl(1.05, 0.38, (0.02, 0, 0), DARK, 12, rot=(0, math.pi / 2, 0))]
for i in range(6):
    a = i * math.tau / 6 + 0.26
    f.append(box((0.5, 0.22, 0.32), (0.32, math.cos(a) * 1.08, math.sin(a) * 1.08), BRASS, 0.03, rot=(a, 0, 0)))
out.append(join(f, "Fassung"))

# Stein: geschliffen, vorne flache Tafel (Platz fuer das Zeichen)
g = [ico(1.0, (0.25, 0, 0), GEM, 1, (0.55, 1, 1)), box((0.1, 1.15, 1.15), (0.72, 0, 0), GEM, 0.0, rot=(math.pi / 4, 0, 0))]
out.append(join(g, "Juwel"))

# Zeichen: duenne Striche in der YZ-Ebene bei x = 0.8 (Blender Y = waagerecht, Z = senkrecht)
X = 0.8
T = 0.06
def s(w, h, y, z, rot=0.0):
    return box((T, w, h), (X, y, z), GLY, rot=(rot, 0, 0))
gl = {
    "blitz": [s(0.16, 0.6, 0.08, 0.32, -0.45), s(0.44, 0.14, 0.0, 0.0), s(0.16, 0.6, -0.08, -0.32, -0.45)],
    "gier": [s(0.12, 1.0, 0, 0)] + [s(0.48, 0.12, 0, z) for z in (0.3, -0.3)] + [s(0.12, 0.6, 0.24, 0), s(0.12, 0.6, -0.24, 0)],
    "wind": [s(0.8 - j * 0.16, 0.11, 0.04 * j, -0.34 + j * 0.34, 0.15 - j * 0.15) for j in range(3)],
    "schatz": [s(0.6, 0.6, 0, 0.05, math.pi / 4), s(0.12, 0.45, 0.18, -0.4, 0.5), s(0.12, 0.45, -0.18, -0.4, -0.5)],
}
for k, parts in gl.items():
    if k == "schatz":  # Raute innen hohl: dunkler Kern davor
        parts.append(box((T + 0.02, 0.32, 0.32), (X + 0.01, 0, 0.05), GEM, rot=(math.pi / 4, 0, 0)))
    out.append(join(parts, "Glyph_" + k))

export(os.path.join(M, "runenjuwel.glb"), out)
print("OK runenjuwel", [o.name for o in out])
