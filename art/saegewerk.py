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
WATER = mat("Water", (0.3, 0.6, 0.85), 0.0, 0.1); ROPE = mat("Rope", (0.78, 0.66, 0.42))
from bau_kit import *
ROT = mat("WoodRed", (0.7, 0.2, 0.15)); ROTD = mat("WoodRedDark", (0.52, 0.14, 0.11)); WEISS = mat("WoodWhite", (0.92, 0.88, 0.78))
SCHIEFER = mat("RoofSlate", (0.24, 0.32, 0.38)); SCHIEFERD = mat("RoofSlateDark", (0.16, 0.22, 0.28)); BARKL = mat("BarkLog", (0.45, 0.29, 0.17)); STIRN = mat("StirnholzEnd", (0.88, 0.7, 0.44))
GLUT = mat("LampGlow", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3)); FEN = mat("Window", (1.0, 0.85, 0.5), emit=(0.6, 0.4, 0.1))
p = []
# Rote Scheune mit geknicktem Schieferdach, Quergiebel mit großem Sägeblatt über der Säge und Dachreiter
p += [box((10.4, 6.4, 0.4), (0, -4, 0.2), STONE, 0.05), box((10.0, 6.0, 0.15), (0, -4, 0.47), PLANK)]
for x in (-4.8, -2.4, 2.4, 4.8):
    p += [box((0.36, 0.36, 4.5), (x, -1.2, 2.6), DARK, 0.04), box((0.5, 0.5, 0.35), (x, -1.2, 0.6), STONE, 0.05)]
for x in (-4.8, 4.8):
    p.append(box((0.36, 0.36, 4.5), (x, -6.8, 2.6), DARK, 0.04))
p += [box((10.0, 0.32, 0.36), (0, -1.2, 4.75), DARK, 0.03)]
for (x, w) in ((-4.25, -0.8), (-2.95, 0.8), (2.95, -0.8), (4.25, 0.8), (-1.85, -0.8), (1.85, 0.8)):
    p.append(box((0.18, 0.18, 1.5), (x, -1.2, 4.1), DARK, rot=(0, w, 0)))
for i in range(10):  # Rückwand
    p.append(box((1.0, 0.16, 4.4), (-4.5 + i * 1.0, -6.85, 2.7), ROT if i % 3 else ROTD, 0.02))
for s in (-1, 1):  # Seiten: hinten zu, vorne halbhoch
    for j in range(6):
        h = 4.4 if j < 3 else 1.9
        p.append(box((0.16, 0.95, h), (s * 4.95, -6.3 + j * 0.95, 0.5 + h / 2), ROT if j % 3 else ROTD, 0.02))
    p.append(box((0.24, 2.9, 0.16), (s * 4.95, -3.0, 2.45), WEISS, 0.02))
    p.append(box((0.26, 0.16, 4.4), (s * 4.95, -3.95, 2.7), WEISS, 0.02))
PROF = [(3.75, 4.55), (2.3, 6.9), (0.0, 7.95)]
p += stell(dach(11.0, PROF, SCHIEFER, SCHIEFERD, WEISS, 0.16, 0.7, 2), (0, -4, 0))
for x in (-4.95, 4.95):
    p += stell([giebel(PROF, x, ROT, 0.16, 4.93, 0.6)], (0, -4, 0))
    q = 1 if x > 0 else -1
    p += stell(fenster(0.9, 1.0, WEISS, FEN), (x + q * 0.08, -4, 6.2), -q * pi / 2)
    p += [box((0.22, 5.6, 0.2), (x, -4, 4.85), WEISS, 0.02)]
# Quergiebel vorn
QP = [(2.35, 5.0), (1.75, 6.5), (0.0, 7.75)]
p += stell(dach(3.6, QP, SCHIEFER, SCHIEFERD, WEISS, 0.16, 0.7, 6), (0, -2.35, 0), pi / 2)
p += stell([giebel(QP, 0, ROT, 0.16, 4.9, 0.35)], (0, -0.95, 0), pi / 2)
p += [cyl(0.95, 0.1, (0, -0.82, 6.05), STEEL, 24, rot=(pi / 2, 0, 0)), cyl(0.3, 0.16, (0, -0.8, 6.05), YEL, 12, rot=(pi / 2, 0, 0)), cyl(0.1, 0.22, (0, -0.8, 6.05), IRON, 8, rot=(pi / 2, 0, 0))]
for i in range(14):
    w = i * math.tau / 14
    p.append(box((0.26, 0.09, 0.26), (cos(w) * 0.98, -0.82, 6.05 + sin(w) * 0.98), STEEL, rot=(0, -w + 0.6, 0), taper=(0.1, 1.0)))
# Dachreiter mit Lüftungsfenstern und Spitzdach
p += [box((1.5, 1.5, 1.3), (-3.0, -4, 8.2), ROT, 0.03), box((1.7, 1.7, 0.16), (-3.0, -4, 7.75), WEISS, 0.02), box((1.75, 1.75, 0.16), (-3.0, -4, 8.85), WEISS, 0.02),
      cyl(1.45, 1.2, (-3.0, -4, 9.5), SCHIEFER, 4, rot=(0, 0, pi / 4), r2=0.08), ico(0.14, (-3.0, -4, 10.15), YEL)]
for k in range(4):
    w = k * pi / 2
    for z in (8.05, 8.3, 8.55):
        p.append(box((0.9, 0.12, 0.12) if k % 2 else (0.12, 0.9, 0.12), (-3.0 + cos(w) * 0.76, -4 + sin(w) * 0.76, z), SCHIEFERD))
# Laternen am Eingang
p += laterne(-2.4, -1.05, 3.1, IRON, GLUT, 0.4) + laterne(2.4, -1.05, 3.1, IRON, GLUT, 0.4)
# Rundholz-Lager in der Halle
for (y, z) in ((-6.2, 0.85), (-5.6, 0.85), (-5.9, 1.35)):
    p += [cyl(0.3, 4.2, (-2.4, y, z), BARKL, 8, rot=(0, pi / 2, 0)), cyl(0.25, 0.04, (-0.28, y, z), STIRN, 8, rot=(0, pi / 2, 0)), cyl(0.25, 0.04, (-4.52, y, z), STIRN, 8, rot=(0, pi / 2, 0))]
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
