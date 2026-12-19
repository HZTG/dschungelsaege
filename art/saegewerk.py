# Saegewerk (ersetzt die alte Muehle). Blender: z oben, Godot z = -Blender y.
# Halle 10x6 hinten (Blender y -7..-1), vorne Foerderband entlang x (y -0.6, Hoehe 1.0), Kreissaege in der Mitte,
# Wasserrad rechts. Eigene Teile zum Animieren: Saegeblatt (dreht um Blender-Y), Wasserrad (dreht um Blender-X).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
WOOD = mat("SawWood", (0.62, 0.42, 0.24)); DARK = mat("SawDark", (0.38, 0.24, 0.13)); PLANK = mat("Plank", (0.85, 0.66, 0.42))
ROOF = mat("SawRoof", (0.78, 0.24, 0.18)); ROOFD = mat("SawRoofDark", (0.55, 0.16, 0.12)); STONE = mat("Stone", (0.55, 0.55, 0.58))
IRON = mat("Iron", (0.35, 0.36, 0.4), 0.7, 0.45); STEEL = mat("Steel", (0.82, 0.84, 0.9), 0.9, 0.25); YEL = mat("Warn", (1.0, 0.78, 0.15))
WATER = mat("Water", (0.3, 0.6, 0.85), 0.0, 0.1); ROPE = mat("Rope", (0.78, 0.66, 0.42)); SIGN = mat("Sign", (0.72, 0.52, 0.3)); INKM = mat("SignInk", (0.25, 0.14, 0.06))
p = []
# Steinsockel + Holzboden
p += [box((10.4, 6.4, 0.4), (0, -4, 0.2), STONE, 0.05), box((10.0, 6.0, 0.15), (0, -4, 0.47), PLANK)]
for i in range(9):
    p.append(box((0.05, 6.0, 0.02), (-4.4 + i * 1.1, -4, 0.55), DARK))
# Fachwerk: Pfosten, Balken, Streben
for x in (-4.8, -1.6, 1.6, 4.8):
    for y in (-6.8, -1.2):
        p.append(box((0.34, 0.34, 4.4), (x, y, 2.7), DARK, 0.04))
    p.append(box((0.26, 5.9, 0.3), (x, -4, 4.8), DARK, 0.03))
for y in (-6.8, -1.2):
    p.append(box((10.0, 0.3, 0.32), (0, y, 4.8), DARK, 0.03))
    for x in (-3.2, 3.2):
        p.append(box((0.18, 0.18, 2.2), (x, y, 3.8), WOOD, rot=(0, 0.8 if x < 0 else -0.8, 0)))
# Rueckwand + halbe Seitenwaende aus Brettern
for i in range(10):
    p.append(box((0.98, 0.14, 4.2), (-4.4 + i * 0.98, -6.85, 2.6), WOOD if i % 2 else PLANK, 0.02))
for x in (-4.95, 4.95):
    for j in range(5):
        p.append(box((0.14, 1.1, 2.0), (x, -6.3 + j * 1.15, 1.5), WOOD if j % 2 else PLANK, 0.02))
# Satteldach mit Ueberstand + First
for s in (-1, 1):
    p.append(box((11.2, 3.9, 0.22), (0, -4 + s * 1.65, 5.95), ROOF, 0.03, rot=(-s * 0.55, 0, 0)))
    for i in range(6):
        p.append(box((11.3, 0.1, 0.08), (0, -4 + s * (0.5 + i * 0.55), 6.6 - i * 0.33), ROOFD, rot=(-s * 0.55, 0, 0)))
p.append(box((11.4, 0.35, 0.3), (0, -4, 7.0), DARK, 0.04))
# Schild
p += [box((3.6, 0.16, 0.8), (0, -0.98, 5.2), SIGN, 0.04)]
for i in range(9):
    p.append(box((0.18, 0.05, 0.45), (-1.45 + i * 0.36, -1.08, 5.2), INKM))
# Foerderband vorne: Gestell, Rollen, Bandflaeche, Warnstreifen
p += [box((12.4, 1.3, 0.12), (0, -0.6, 1.0), DARK, 0.02)]
for x in [-5.8 + i * 1.45 for i in range(9)]:
    p += [box((0.18, 0.18, 1.0), (x, -0.05, 0.5), DARK), box((0.18, 0.18, 1.0), (x, -1.15, 0.5), DARK)]
for i in range(20):
    p.append(cyl(0.09, 1.2, (-5.9 + i * 0.62, -0.6, 1.1), IRON, 8, rot=(math.pi / 2, 0, 0)))
for s in (-1, 1):
    p.append(box((12.4, 0.08, 0.2), (0, -0.6 + s * 0.68, 1.12), YEL))
# Saegebock + Schutzhaube ueber dem Blatt
p += [box((1.4, 1.6, 0.9), (0, -0.6, 0.45), IRON, 0.05), box((0.5, 0.5, 1.6), (0, -0.6, 2.5), IRON, 0.05),
      box((1.8, 0.4, 0.6), (0, -0.6, 3.0), YEL, 0.08)]
# Bretterstapel rechts, Holzhaufen links
for k in range(4):
    for i in range(3):
        p.append(box((2.0, 0.42, 0.1), (5.9, -2.6 + i * 0.45, 0.6 + k * 0.12), PLANK if (i + k) % 2 else WOOD, 0.01))
# Wasserrad-Lager + Rinne
p += [box((0.4, 0.4, 3.0), (6.0, -4.9, 1.5), DARK), box((0.4, 0.4, 3.0), (6.0, -3.1, 1.5), DARK),
      box((2.8, 1.2, 0.3), (7.2, -4.0, 4.25), WOOD), box((2.8, 1.0, 0.08), (7.2, -4.0, 4.42), WATER),
      box((4.5, 2.2, 0.06), (7.0, -4.0, 0.05), WATER)]
hall = join(p, "Saegewerk")
# Saegeblatt mit Zaehnen (Flaeche in XZ, dreht um Y)
b = [cyl(1.15, 0.06, (0, -0.6, 1.9), STEEL, 24, rot=(math.pi / 2, 0, 0)), cyl(0.25, 0.12, (0, -0.6, 1.9), IRON, 8, rot=(math.pi / 2, 0, 0))]
for i in range(18):
    a = i * math.tau / 18
    b.append(box((0.18, 0.05, 0.18), (math.cos(a) * 1.18, -0.6, 1.9 + math.sin(a) * 1.18), STEEL, rot=(0, -a + 0.6, 0), taper=(0.1, 1.0)))
blade = join(b, "Saegeblatt", origin=(0, -0.6, 1.9))
# Wasserrad (dreht um X)
w = [cyl(0.3, 2.0, (6.0, -4.0, 2.2), DARK, 8, rot=(0, math.pi / 2, 0))]
for s in (-0.7, 0.7):
    for i in range(8):
        a = i * math.tau / 8
        w.append(box((0.12, 0.12, 2.0), (6.0 + s, -4.0 + math.cos(a) * 1.0, 2.2 + math.sin(a) * 1.0), WOOD, rot=(a, 0, 0)))
for i in range(10):
    a = i * math.tau / 10
    w.append(box((1.6, 0.08, 0.5), (6.0, -4.0 + math.cos(a) * 1.9, 2.2 + math.sin(a) * 1.9), PLANK, rot=(a + math.pi / 2, 0, 0)))
for s in (-0.7, 0.7):
    for i in range(10):
        a = i * math.tau / 10 + 0.31
        w.append(box((0.1, 1.2, 0.14), (6.0 + s, -4.0 + math.cos(a) * 1.75, 2.2 + math.sin(a) * 1.75), DARK, rot=(a + math.pi / 2, 0, 0)))
wheel = join(w, "Wasserrad", origin=(6.0, -4.0, 2.2))
export(os.path.join(D, "..", "models", "saegewerk.glb"))
render_icon(os.path.join(D, "..", "icons", "st_muehle.png"), [hall, blade, wheel], 128, cam_dir=(1.0, 1.6, 0.9))
print("OK")
