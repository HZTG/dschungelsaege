# Camp-Stationen. Ursprung = Stationspunkt. Godot (x,y,z) = Blender (x,-z,y). Vorderseite = Blender +Y.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
ROOF = mat("RoofRed", (0.78, 0.27, 0.2)); ROOF2 = mat("RoofRedDark", (0.6, 0.18, 0.14)); ROOFG = mat("RoofGreen", (0.32, 0.6, 0.3))
STONE = mat("Stone", (0.58, 0.58, 0.6)); STONED = mat("StoneDark", (0.4, 0.4, 0.44)); METAL = mat("Metal", (0.5, 0.52, 0.56), 0.7, 0.4)
THATCH = mat("Thatch", (0.86, 0.7, 0.36)); CLOTH = mat("Cloth", (0.95, 0.85, 0.6)); CLOTHR = mat("ClothRed", (0.85, 0.3, 0.25))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3); BLUE = mat("Blue", (0.35, 0.55, 0.8)); WIN = mat("Window", (0.25, 0.3, 0.38))
LEAF = mat("Leaf", (0.3, 0.6, 0.25)); LOG = mat("LogEnd", (0.85, 0.68, 0.42))
out = {}

def planks(x0, x1, y, z0, z1, m, n=None, along='x', t=0.14, alt=None):
    """Bretterwand: einzelne senkrechte Bretter mit kleinen Fugen und Farbwechsel."""
    L = (x1 - x0)
    n = n or max(2, int(L / 0.55))
    w = L / n
    res = []
    H = z1 - z0  # dunkle Rueckwand, damit die Fugen keine Loecher sind
    if along == 'x':
        res.append(box((L, t * 0.5, H), ((x0 + x1) / 2, y, z0 + H / 2), WD))
    else:
        res.append(box((t * 0.5, L, H), (y, (x0 + x1) / 2, z0 + H / 2), WD))
    for i in range(n):
        c = x0 + w * (i + 0.5)
        mm = alt if (alt and i % 3 == 1) else m
        h = (z1 - z0) - (0.06 if i % 2 else 0)
        if along == 'x':
            res.append(box((w - 0.04, t, h), (c, y, z0 + h / 2), mm))
        else:
            res.append(box((t, w - 0.04, h), (y, c, z0 + h / 2), mm))
    return res

def gable(w, d, z, h, cy, m, m2, over=0.5):
    """Satteldach entlang Y, zwei schraege Dachflaechen + Firstbalken."""
    import math
    hw = w / 2 + over
    ang = math.atan2(h, w / 2)
    ln = math.hypot(hw, h * hw / (w / 2))
    r = []
    for s in (-1, 1):
        r.append(box((ln, d + over * 2, 0.22), (s * hw / 2, cy, z + h / 2 + 0.02), m if s < 0 else m2, rot=(0, s * ang, 0)))
    r.append(box((0.3, d + over * 2 + 0.1, 0.3), (0, cy, z + h + 0.08), WD))
    r.append(prism([(-w / 2, z), (w / 2, z), (0, z + h)], d - 0.2, (0, cy, 0), WL, plane='XZ'))  # Giebel
    return r

def post(x, y, z0, z1, m=WD, r=0.18):
    return box((r * 2, r * 2, z1 - z0), (x, y, (z0 + z1) / 2), m, 0.03)

def log_pile(x, y, z, n=3, rows=2, m=WM):
    r = []
    for row in range(rows):
        for i in range(n - row):
            xx = x + (i - (n - row - 1) / 2) * 0.52
            r.append(cyl(0.25, 1.8, (xx, y, z + 0.25 + row * 0.44), m, 8, rot=(math.pi / 2, 0, 0)))
            r.append(cyl(0.2, 1.82, (xx, y, z + 0.25 + row * 0.44), LOG, 8, rot=(math.pi / 2, 0, 0)))
    return r

# ---- Saegemuehle (Huelle x -5..5, y -7..-1, h 5; Saege vorne bei y -0.6, z 2.2)
m = [box((10.6, 6.6, 0.6), (0, -4, 0.3), STONE, 0.08, 2)]
m += planks(-5, 5, -1.07, 0.6, 5, WL, alt=WM) + planks(-5, 5, -6.93, 0.6, 5, WL, alt=WM)
m += planks(-7, -1, -4.93, 0.6, 5, WL, along='y', alt=WM) + planks(-7, -1, 4.93, 0.6, 5, WL, along='y', alt=WM)
for x in (-5, 5):
    for y in (-1, -7):
        m.append(post(x, y, 0.6, 5.2, r=0.24))
m += [box((10.2, 0.3, 0.3), (0, -1.0, 5.05), WD), box((10.2, 0.3, 0.3), (0, -7.0, 5.05), WD)]
r = gable(10, 6, 5.1, 2.6, -4, ROOF, ROOF2, 0.6)
m += r
m += [box((5.2, 1.8, 0.25), (0, -0.4, 1.3), WD, 0.03), post(-2.3, 0.3, 0, 1.2, WD, 0.14), post(2.3, 0.3, 0, 1.2, WD, 0.14),
      post(-2.3, -1.0, 0, 1.2, WD, 0.14), post(2.3, -1.0, 0, 1.2, WD, 0.14),
      box((1.6, 0.12, 1.2), (-3.0, -1.06, 2.9), WIN), box((1.6, 0.12, 1.2), (3.0, -1.06, 2.9), WIN),
      box((1.8, 0.16, 0.14), (-3.0, -1.0, 3.55), WD), box((1.8, 0.16, 0.14), (3.0, -1.0, 3.55), WD),
      box((0.9, 0.9, 2.2), (3.6, -5.5, 7.0), STONED, 0.05), box((1.1, 1.1, 0.25), (3.6, -5.5, 8.15), STONE)]
m += log_pile(6.5, -3.5, 0, 3, 2)
out["Muehle"] = join(m, "Muehle")

# ---- Schmiede (Haus x -4..2, y -2.5..2.5, h 3.5; Ofen bei x 2.8; Amboss bei (1.5,-2.5))
s = [box((6.4, 5.4, 0.4), (-1, 0, 0.2), STONED, 0.05)]
for x in (-4, 2):
    for y in (-2.5, 2.5):
        s.append(post(x, y, 0.4, 3.6, WD, 0.22))
s += [box((6.0, 5.0, 2.0), (-1, 0, 1.4), STONE, 0.06, 2)]
for i in range(6):  # Steinreihen-Muster
    s.append(box((6.1, 5.1, 0.06), (-1, 0, 0.7 + i * 0.32), STONED))
s += planks(-4, 2, 2.43, 2.4, 3.6, WM) + planks(-4, 2, -2.43, 2.4, 3.6, WM)
s += gable(6, 5, 3.6, 1.8, 0, mat("Slate", (0.38, 0.4, 0.5)), mat("SlateDark", (0.3, 0.32, 0.42)), 0.5)
s += [box((1.1, 1.1, 5.2), (-3, 1.5, 3.0), STONED, 0.05), box((1.3, 1.3, 0.3), (-3, 1.5, 5.7), STONE)]
s += [cyl(1.25, 1.9, (2.8, 0, 0.95), STONE, 8, r2=0.8, bevel=0.04), box((1.0, 0.4, 0.8), (2.8, 0.85, 0.85), mat("Soot", (0.12, 0.1, 0.1))),
      cyl(0.35, 1.2, (2.8, 0, 2.4), STONED, 6)]
s += [box((0.9, 0.5, 0.5), (1.5, -2.5, 0.75), METAL, 0.04), box((0.5, 0.4, 0.5), (1.5, -2.5, 0.25), WD),
      box((0.4, 0.2, 0.15), (2.05, -2.5, 0.92), METAL), box((0.6, 0.45, 0.12), (1.5, -2.5, 1.05), mat("Iron", (0.3, 0.3, 0.33), 0.8, 0.4))]
s += [box((0.08, 0.6, 0.08), (-1.5 + i * 0.5, 2.58, 2.9), METAL) for i in range(4)]  # Werkzeug an der Wand
out["Schmiede"] = join(s, "Schmiede")

# ---- Rucksack-Laden: Zelt (r 4, h 4.5) mit Fahne und Kisten
t = [cyl(4.0, 3.3, (0, 0, 1.65), CLOTH, 8, r2=2.2), cyl(2.25, 1.4, (0, 0, 4.0), CLOTHR, 8, r2=0.15)]
for k in range(8):
    a = k * math.tau / 8 + math.tau / 16
    t.append(box((0.12, 0.12, 3.3), (math.cos(a) * 3.65, math.sin(a) * 3.65, 1.65), WD, rot=(0, 0, 0)))
t += [box((1.8, 0.2, 2.4), (0, 3.55, 1.2), mat("TentDoor", (0.5, 0.32, 0.2))), cyl(0.06, 2.4, (0, 0, 5.7), WD, 6),
      prism([(0, 6.5), (0, 6.0), (1.0, 6.25)], 0.04, m=CLOTHR, plane='XZ'),
      box((0.9, 0.9, 0.9), (2.6, 2.4, 0.45), WM, 0.05), box((0.7, 0.7, 0.7), (3.3, 1.5, 0.35), WL, 0.05),
      ico(0.75, (2.5, 2.0, 0.65), mat("Backpack", (0.55, 0.38, 0.22)), 1, (1, 0.8, 1.1)),
      box((0.5, 0.15, 0.6), (2.5, 2.65, 0.6), mat("Strap", (0.35, 0.22, 0.12)))]
out["Rucksack"] = join(t, "Rucksack")

# ---- Werkstatt: Halle (x -4..4, y -7..1, h 4), Rolltor vorne, Magnet oben
g = [box((8.4, 8.4, 0.3), (0, -3, 0.15), STONED, 0.04)]
g += planks(-7, 1, -3.93, 0.3, 4, BLUE, along='y', alt=mat("Blue2", (0.3, 0.48, 0.72))) + planks(-7, 1, 3.93, 0.3, 4, BLUE, along='y', alt=mat("Blue2", (0.3, 0.48, 0.72)))
g += planks(-4, 4, -6.93, 0.3, 4, BLUE)
g += [box((1.5, 0.16, 3.7), (-3.25, 0.93, 2.15), BLUE), box((1.5, 0.16, 3.7), (3.25, 0.93, 2.15), BLUE), box((8, 0.16, 0.9), (0, 0.93, 3.55), BLUE)]
for i in range(8):
    g.append(box((5.0, 0.12, 0.34), (0, 1.0, 0.45 + i * 0.37), METAL if i % 2 else mat("Metal2", (0.62, 0.64, 0.68), 0.7, 0.4)))
for x in (-4, 4):
    for y in (1, -7):
        g.append(post(x, y, 0.3, 4.2, METAL, 0.2))
g += gable(8, 8, 4.1, 1.2, -3, METAL, mat("Metal3", (0.42, 0.44, 0.48), 0.7, 0.4), 0.4)
g += [box((1.6, 0.8, 0.9), (2.6, 1.7, 0.45), mat("Toolbox", (0.85, 0.2, 0.15)), 0.04), cyl(0.5, 0.9, (-2.6, 1.6, 0.45), mat("Barrel", (0.3, 0.45, 0.3)), 10)]
out["Werkstatt"] = join(g, "Werkstatt")

# ---- Auktion: Podest mit Pult, Pfosten, Stoffdach
a = [box((4.2, 2.2, 1.2), (0, 0, 0.6), WM, 0.05)]
a += planks(-2.1, 2.1, 1.12, 0, 1.2, WL, alt=WD)
a += [post(-1.8, 0, 1.2, 3.0, WD, 0.12), post(1.8, 0, 1.2, 3.0, WD, 0.12), box((1.0, 0.7, 1.0), (0, 0.4, 1.7), WD, 0.04),
      box((1.2, 0.8, 0.1), (0, 0.4, 2.25), WL), box((4.6, 2.6, 0.12), (0, 0, 3.05), CLOTHR)]
for i in range(6):
    a.append(box((0.76, 0.12, 0.35), (-1.9 + i * 0.76, 1.3, 2.85), CLOTHR if i % 2 else CLOTH))
a += [cyl(0.05, 0.5, (0.4, 0.5, 2.5), WD, 6, rot=(0, 0.6, 0)), box((0.25, 0.15, 0.15), (0.6, 0.5, 2.7), WD)]  # Hammer
out["Auktion"] = join(a, "Auktion")

# ---- Gluecksrad: nur Gestell (Rad selbst dreht sich im Spiel)
w = [box((2.2, 1.4, 0.3), (0, 0, 0.15), WD, 0.04), post(-0.3, 0.1, 0.3, 3.6, WM, 0.15), post(0.3, 0.1, 0.3, 3.6, WM, 0.15),
     box((0.9, 0.5, 0.3), (0, 0.15, 3.55), WD), prism([(-0.15, 4.85), (0.15, 4.85), (0, 4.5)], 0.1, (0, 0.55, 0), GOLD, plane='XZ')]
out["Rad"] = join(w, "Rad")

# ---- Helfer-Huette: Baumhaus auf Stelzen (x -2.5..2.5, y -3..1, h 3), Tuer vorne (y 1)
h = [post(-2.4, 0.9, 0, 3.4, WD, 0.2), post(2.4, 0.9, 0, 3.4, WD, 0.2), post(-2.4, -2.9, 0, 3.4, WD, 0.2), post(2.4, -2.9, 0, 3.4, WD, 0.2),
     box((5.4, 4.4, 0.25), (0, -1, 0.15), WM)]
h += planks(-2.5, 2.5, 0.93, 0.3, 3, WL, alt=WM) + planks(-2.5, 2.5, -2.93, 0.3, 3, WL, alt=WM)
h += planks(-3, 1, -2.43, 0.3, 3, WL, along='y') + planks(-3, 1, 2.43, 0.3, 3, WL, along='y')
h += [box((1.3, 0.2, 2.1), (0, 1.02, 1.25), WD), box((0.12, 0.1, 0.12), (0.45, 1.15, 1.2), GOLD),
      box((1.0, 0.15, 0.8), (-1.6, 1.0, 2.0), WIN), box((1.0, 0.15, 0.8), (1.6, 1.0, 2.0), WIN)]
h += gable(5, 4, 3.0, 1.8, -1, ROOFG, mat("RoofGreenDark", (0.25, 0.5, 0.25)), 0.5)
h += [ico(0.9, (2.8, -2.6, 4.2), LEAF, 1), ico(0.7, (-2.9, 0.4, 4.0), LEAF, 1), box((0.6, 0.2, 0.5), (0, 1.2, 3.4), WL)]
out["Huette"] = join(h, "Huette")

# ---- Team-Truhe (3.2 x 2 x 1.6 + runder Deckel), Metallbeschlaege
c = [box((3.2, 2.0, 1.6), (0, 0, 0.8), WM, 0.05)]
c += planks(-1.6, 1.6, 1.01, 0, 1.6, WL, n=6, alt=WD)
c += [cyl(1.0, 3.26, (0, 0, 1.6), WL, 8, rot=(0, math.pi / 2, 0))]
for x in (-1.3, 0, 1.3):
    c.append(box((0.2, 2.08, 1.68), (x, 0, 0.82), GOLD))
    c.append(cyl(1.04, 0.2, (x, 0, 1.6), GOLD, 8, rot=(0, math.pi / 2, 0)))
out["Truhe"] = join(c, "Truhe")

# ---- Werkbank
b = [box((3.6, 1.8, 0.25), (0, 0, 1.0), WL, 0.03)]
for x in (-1.6, 1.6):
    for y in (-0.7, 0.7):
        b.append(post(x, y, 0, 0.9, WD, 0.11))
b += [box((3.4, 1.6, 0.1), (0, 0, 0.3), WM), box((3.8, 0.15, 2.2), (0, -0.95, 2.2), WD, 0.03)]
b += planks(-1.9, 1.9, -0.86, 1.1, 3.3, WM, alt=WL, t=0.05)
b += [box((0.9, 0.5, 0.3), (-0.8, 0, 1.27), METAL, 0.03), box((0.12, 0.8, 0.12), (0.7, -0.2, 1.2), WD),
      box((0.3, 0.15, 0.15), (0.7, 0.2, 1.2), METAL), box((0.08, 0.06, 0.7), (-1.2, -0.85, 2.4), METAL),
      box((0.5, 0.06, 0.08), (0.2, -0.85, 2.6), METAL), cyl(0.25, 0.06, (1.2, -0.85, 2.3), METAL, 12, rot=(math.pi / 2, 0, 0))]
out["Werkbank"] = join(b, "Werkbank")

# ---- Teleporter: Steinring mit Runen auf Plattform (Scheibe leuchtet im Spiel)
p = [box((5.0, 2.0, 0.3), (0, 0, 0.15), STONE, 0.05), box((4.0, 1.6, 0.2), (0, 0, 0.4), STONED, 0.04)]
for i in range(12):
    a2 = math.tau * i / 12
    p.append(box((0.95, 0.75, 0.75), (math.cos(a2) * 2.05, 0, 2.2 + math.sin(a2) * 2.05), STONE if i % 2 else STONED, 0.06, rot=(0, -a2, 0)))
    if i % 3 == 0:
        p.append(box((0.3, 0.05, 0.3), (math.cos(a2) * 2.05, 0.4, 2.2 + math.sin(a2) * 2.05), mat("Rune", (0.3, 0.9, 1.0), emit=(0.2, 0.8, 1.0)), rot=(0, -a2, 0)))
out["Portal"] = join(p, "Portal")

# ---- Trophaeen-Regal
r = [box((6, 2.2, 0.8), (0, 0, 0.4), WD, 0.05), box((6.2, 2.4, 0.25), (0, 0, 0.92), GOLD, 0.03)]
r += planks(-3, 3, 1.11, 0, 0.8, WM, alt=WL, t=0.04)
r += [post(-2.9, -1.0, 0.9, 3.4, WD, 0.12), post(2.9, -1.0, 0.9, 3.4, WD, 0.12), box((6.2, 0.4, 0.3), (0, -1.0, 3.5), WM),
      box((2.4, 0.15, 0.6), (0, -0.9, 3.5), CLOTHR)]
out["Trophaeen"] = join(r, "Trophaeen")

export(os.path.join(D, "..", "models", "camp.glb"))
os.makedirs(os.path.join(D, "..", "icons"), exist_ok=True)
for k, o in out.items():
    render_icon(os.path.join(D, "..", "icons", "st_" + k.lower() + ".png"), [o], 160, cam_dir=(1.0, 1.6, 0.9), lens=50)
print("OK")
