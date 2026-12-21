# Update 36 "Werkzeuge & Waffen": Runen-Amboss neben der Schmiede + 4 Runensteine (Icons).
# Blender: z oben, Front +Y (= Godot -Z). -> models/runen.glb, icons/rune_*.png
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
WD = mat("WoodDark", (0.42, 0.26, 0.14)); WL = mat("WoodLight", (0.7, 0.5, 0.3))
IRON = mat("Iron", (0.25, 0.25, 0.28), 0.85, 0.4); STEEL = mat("Steel", (0.62, 0.64, 0.68), 0.9, 0.3)
STONE = mat("RuneStone", (0.42, 0.42, 0.46)); STONE2 = mat("RuneStoneDark", (0.3, 0.3, 0.34))
RUNES = {"blitz": (1.0, 0.85, 0.2), "gier": (0.35, 1.0, 0.35), "wind": (0.4, 0.9, 1.0), "schatz": (0.85, 0.45, 1.0)}
GLOW = {k: mat("Glow_" + k, c, emit=(c[0] * 1.6, c[1] * 1.6, c[2] * 1.6)) for k, c in RUNES.items()}
out = []

# Amboss auf Baumstumpf, Runenkreis aus 4 leuchtenden Bodenplatten, Hammer
a = [cyl(0.55, 0.7, (0, 0, 0.35), WD, 9), cyl(0.5, 0.06, (0, 0, 0.72), WL, 9),
     box((0.5, 0.35, 0.16), (0, 0, 0.83), IRON, 0.02), box((0.3, 0.25, 0.22), (0, 0, 1.0), IRON, 0.02),
     box((0.95, 0.4, 0.18), (0.08, 0, 1.2), IRON, 0.03), box((0.35, 0.22, 0.12), (0.62, 0, 1.24), IRON, 0.02, taper=(0.4, 0.6)),
     box((0.6, 0.06, 0.05), (0.1, 0.21, 1.22), GLOW["blitz"]),
     cyl(0.045, 0.7, (0.05, 0.08, 1.33), WL, 6, rot=(0, math.pi / 2, 0.5)), box((0.13, 0.26, 0.13), (-0.27, -0.08, 1.35), STEEL, 0.02, rot=(0, 0, 0.5))]
for i, k in enumerate(RUNES):
    ang = math.pi / 4 + i * math.pi / 2
    x, y = math.cos(ang) * 1.05, math.sin(ang) * 1.05
    # Grafik: flache Runenplatten im Boden statt stehender Steine (die standen vor dem Amboss im Blick)
    a += [box((0.42, 0.3, 0.08), (x, y, 0.04), STONE, 0.02, rot=(0, 0, ang)), box((0.18, 0.12, 0.03), (x, y, 0.09), GLOW[k], rot=(0, 0, ang))]
out.append(join(a, "Amboss"))

def rune_stone(k, name):
    s = [box((0.7, 0.3, 0.95), (0, 0, 0.48), STONE, 0.06, taper=(0.8, 0.9)), box((0.62, 0.26, 0.12), (0, 0, 0.05), STONE2, 0.03)]
    c = GLOW[k]; y = -0.16
    if k == "blitz":
        s += [box((0.08, 0.04, 0.32), (0.04, y, 0.66), c, rot=(0, 0.45, 0)), box((0.22, 0.04, 0.07), (0.0, y, 0.5), c), box((0.08, 0.04, 0.32), (-0.04, y, 0.32), c, rot=(0, 0.45, 0))]
    elif k == "gier":
        s += [cyl(0.16, 0.04, (0, y, 0.5), c, 10, rot=(math.pi / 2, 0, 0)), cyl(0.09, 0.05, (0, y - 0.01, 0.5), STONE, 10, rot=(math.pi / 2, 0, 0)), box((0.05, 0.04, 0.46), (0, y, 0.5), c)]
    elif k == "wind":
        for j in range(3):
            s.append(box((0.4 - j * 0.08, 0.04, 0.05), (0.02 * j, y, 0.32 + j * 0.17), c, rot=(0, -0.15 + j * 0.15, 0)))
    else:
        s += [box((0.3, 0.04, 0.3), (0, y, 0.5), c, rot=(0, math.pi / 4, 0)), box((0.12, 0.05, 0.12), (0, y - 0.01, 0.5), STONE, rot=(0, math.pi / 4, 0))]
    return join(s, name)

stones = []
for k in RUNES:
    o = rune_stone(k, "Rune_" + k)
    stones.append(o)
out += stones
export(os.path.join(M, "runen.glb"), out)
for o in stones:
    k = o.name.split("_")[1]
    render_icon(os.path.join(I, "rune_%s.png" % k), [o], 128, cam_dir=(0.5, -1.6, 0.5))
os.makedirs("/tmp/claude-0/t40", exist_ok=True)
render_icon("/tmp/claude-0/t40/amboss.png", [out[0]], 384, cam_dir=(1.2, -1.6, 0.9))
print("ok runen")
