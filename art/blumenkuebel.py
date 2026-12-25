# Blumenkübel zum Bauen (main.PIECES, Fund 195): dicker Tontopf mit Rand, Erde, Blättern und fünf Blumen. -> models/blumenkuebel.glb
# Blender: z oben, Front +Y (= Godot -Z). Ursprung unten in der Mitte.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models")
TON = mat("Ton", (0.78, 0.4, 0.24)); TOND = mat("TonDunkel", (0.6, 0.28, 0.16)); ERDE = mat("Soil", (0.32, 0.2, 0.12))
LAUB = mat("Leaf", (0.3, 0.62, 0.24)); LAUB2 = mat("Leaf2", (0.42, 0.72, 0.28)); GELB = mat("Gelb", (1.0, 0.82, 0.2))
BLUETEN = [mat("BlueteRot", (0.92, 0.24, 0.24)), mat("BlueteWeiss", (0.97, 0.95, 0.88)), mat("BlueteLila", (0.6, 0.36, 0.86)),
           mat("BlueteOrange", (1.0, 0.55, 0.15)), mat("BluetePink", (0.98, 0.45, 0.65))]
t = [cyl(0.34, 0.5, (0, 0, 0.25), TON, 8, r2=0.48), cyl(0.54, 0.14, (0, 0, 0.53), TON, 8, bevel=0.02), cyl(0.4, 0.08, (0, 0, 0.04), TOND, 8),
     cyl(0.45, 0.05, (0, 0, 0.31), TOND, 8), cyl(0.46, 0.03, (0, 0, 0.6), ERDE, 8)]
for i in range(9):  # Blätter hängen über den Rand
    a = i * math.tau / 9
    t.append(prism([(0, -0.09), (0.2, -0.12), (0.36, 0), (0.2, 0.12), (0, 0.09)], 0.04, (0, 0, 0), (LAUB, LAUB2)[i % 2]))
    o = t[-1]
    o.rotation_euler = (0, -0.35 + 0.5 * (i % 2), a)
    o.location = (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.64)
t.append(ico(0.27, (0, 0, 0.68), LAUB, 1, (1.1, 1.1, 0.7)))
for i, m in enumerate(BLUETEN):  # eine hohe Blume in der Mitte, vier rundherum
    a = 0.5 + (i - 1) * math.tau / 4
    r = 0.0 if i == 0 else 0.27
    x, y, h = math.cos(a) * r, math.sin(a) * r, 1.12 if i == 0 else 0.92 + 0.06 * (i % 2)
    t.append(cyl(0.025, h - 0.62, (x, y, (h + 0.62) / 2), LAUB2, 5))
    for k in range(5):
        b = k * math.tau / 5
        t.append(box((0.13, 0.1, 0.05), (x + math.cos(b) * 0.085, y + math.sin(b) * 0.085, h), m, 0.015, rot=(0, -0.35, b)))
    t.append(ico(0.055, (x, y, h + 0.035), GELB, 1))
k = join(t, "Blumenkuebel")
export(os.path.join(M, "blumenkuebel.glb"), [k])
if len(sys.argv) > 1:
    render_icon(sys.argv[1], [k], 400, cam_dir=(1.0, 1.6, 0.8))
