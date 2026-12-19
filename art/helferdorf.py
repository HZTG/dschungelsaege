# Update 35 "Rollen & Helfer": Unterkuenfte im Helfer-Dorf (Zelt, Huette, Haeuschen) + Feuerbank.
# Blender: z oben, Front +Y (= Godot -Z). Ursprung unten in der Mitte. -> models/helferdorf.glb
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
WD = mat("WoodDark", (0.42, 0.26, 0.14)); WL = mat("WoodLight", (0.76, 0.54, 0.32)); WM = mat("WoodMid", (0.6, 0.4, 0.22))
CAN = mat("Canvas", (0.78, 0.7, 0.5)); CAN2 = mat("CanvasPatch", (0.55, 0.62, 0.38)); ROPE = mat("Rope", (0.75, 0.62, 0.4))
DARK = mat("Dark", (0.08, 0.06, 0.05)); RED = mat("Red", (0.8, 0.2, 0.15)); GRN = mat("Green", (0.3, 0.6, 0.25))
ROOF = mat("RoofMoss", (0.35, 0.45, 0.2)); STONE = mat("Stone", (0.5, 0.5, 0.48)); MET = mat("Metal", (0.3, 0.3, 0.32), 0.8, 0.4)
WIN = mat("WindowLight", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3)); FLOW = mat("Flower", (1.0, 0.45, 0.6)); FLOW2 = mat("Flower2", (1.0, 0.85, 0.2))
out = []

# Stufe 1: Zelt (A-Form, Flicken, Heringe mit Seil, Schlafsack innen)
z = []
for s in (-1, 1):
    z.append(box((1.75, 2.4, 0.06), (s * 0.62, 0, 0.72), CAN, 0.01, rot=(0, s * 0.92, 0)))
z += [box((0.5, 0.07, 0.5), (0.55, 0.55, 0.85), CAN2, rot=(0, 0.92, 0)),
      prism([(-1.2, 0), (1.2, 0), (0, 1.42)], 0.05, (0, -1.18, 0), CAN, plane='XZ'),
      cyl(0.05, 1.6, (0, 1.22, 0.78), WD, 6), cyl(0.05, 1.6, (0, -1.22, 0.78), WD, 6),
      box((0.08, 2.6, 0.08), (0, 0, 1.45), WD),
      prism([(-0.55, 0), (0.55, 0), (0, 0.9)], 0.04, (0, 1.19, 0), DARK, plane='XZ'),  # Eingang
      box((0.7, 1.5, 0.18), (0, 0.1, 0.09), RED, 0.05)]
for s in (-1, 1):
    for y in (-1.0, 1.0):
        z += [box((0.03, 0.03, 1.2), (s * 1.0, y, 0.75), ROPE, rot=(0, s * -0.9, 0)), cyl(0.04, 0.3, (s * 1.45, y, 0.12), WL, 5)]
out.append(join(z, "Zelt"))

# Stufe 2: kleine Blockhuette (Rundstaemme, Bretterdach, Tuer, Fenster mit Licht)
h = []
for i in range(6):
    zz = 0.18 + i * 0.34
    h += [cyl(0.17, 2.9, (0, 1.2, zz), WM if i % 2 else WL, 7, rot=(0, math.pi / 2, 0)),
          cyl(0.17, 2.9, (0, -1.2, zz), WL if i % 2 else WM, 7, rot=(0, math.pi / 2, 0)),
          cyl(0.17, 2.7, (1.3, 0, zz + 0.17), WM, 7, rot=(math.pi / 2, 0, 0)),
          cyl(0.17, 2.7, (-1.3, 0, zz + 0.17), WL, 7, rot=(math.pi / 2, 0, 0))]
for s in (-1, 1):
    for k in range(5):
        h.append(box((1.85, 0.62, 0.1), (s * 0.78, -1.25 + k * 0.62, 2.62), WD if k % 2 else WM, 0.02, rot=(0, s * 0.6, 0)))
h += [prism([(-1.3, 0), (1.3, 0), (0, 1.0)], 0.12, (0, 1.32, 2.12), WL, plane='XZ'),
      prism([(-1.3, 0), (1.3, 0), (0, 1.0)], 0.12, (0, -1.32, 2.12), WL, plane='XZ'),
      box((0.75, 0.08, 1.3), (0.6, 1.4, 0.68), WD), ico(0.05, (0.85, 1.46, 0.7), MET, 0),
      box((0.55, 0.06, 0.5), (-0.55, 1.4, 1.2), WIN), box((0.65, 0.09, 0.06), (-0.55, 1.43, 1.2), WD), box((0.06, 0.09, 0.6), (-0.55, 1.43, 1.2), WD),
      box((2.3, 0.5, 0.12), (0, 1.75, 0.06), WL)]
out.append(join(h, "Huette"))

# Stufe 3: Haeuschen auf Stelzen mit Veranda, Laterne, Blumenkasten, Kamin
q = []
for x in (-1.4, 1.4):
    for y in (-1.3, 1.9):
        q.append(cyl(0.12, 1.0, (x, y, 0.5), WD, 6))
q += [box((3.2, 3.6, 0.15), (0, 0.3, 1.05), WL, 0.02),
      box((2.8, 2.5, 1.9), (0, -0.3, 2.07), WM, 0.03)]
for k in range(5):
    q.append(box((2.85, 0.04, 0.08), (0, 0.96, 1.35 + k * 0.36), WD))
for s in (-1, 1):
    q.append(box((1.95, 3.0, 0.12), (s * 0.85, -0.3, 3.45), ROOF, 0.03, rot=(0, s * 0.68, 0)))
q += [prism([(-1.45, 0), (1.45, 0), (0, 0.95)], 0.12, (0, 0.97, 3.0), WL, plane='XZ'),
      box((0.7, 0.08, 1.3), (0.6, 0.98, 1.78), WD), box((0.55, 0.06, 0.5), (-0.65, 0.98, 2.2), WIN),
      box((0.7, 0.2, 0.18), (-0.65, 1.08, 1.9), WD), ico(0.08, (-0.85, 1.12, 2.0), FLOW, 0), ico(0.08, (-0.65, 1.12, 2.02), FLOW2, 0), ico(0.08, (-0.45, 1.12, 2.0), FLOW, 0),
      box((0.45, 0.45, 1.3), (0.9, -1.0, 3.8), STONE, 0.04),
      box((0.06, 0.06, 0.7), (1.45, 1.95, 1.5), WD), box((0.3, 0.06, 0.06), (1.32, 1.95, 1.85), WD),
      box((0.18, 0.18, 0.26), (1.2, 1.95, 1.68), WIN), box((0.22, 0.22, 0.05), (1.2, 1.95, 1.83), MET)]
for k in range(3):  # Treppe
    q.append(box((0.8, 0.3, 0.08), (0.6, 2.25 + k * 0.3, 0.85 - k * 0.32), WL))
q += [box((3.2, 0.06, 0.06), (0, 2.08, 1.6), WD), box((0.06, 0.06, 0.55), (-1.55, 2.08, 1.35), WD)]
out.append(join(q, "Haeuschen"))

# Feuerbank fuer den Feierabend (halber Stamm auf zwei Kloetzen)
b = [cyl(0.25, 2.4, (0, 0, 0.52), WL, 8, rot=(0, math.pi / 2, 0)), cyl(0.2, 0.42, (-0.85, 0, 0.21), WD, 7), cyl(0.2, 0.42, (0.85, 0, 0.21), WD, 7)]
out.append(join(b, "Bank"))

export(os.path.join(M, "helferdorf.glb"), out)
os.makedirs("/tmp/claude-0/t41", exist_ok=True)
for o in out:
    render_icon("/tmp/claude-0/t41/%s.png" % o.name, [o], 256, cam_dir=(1.2, 1.6, 0.8))
print("ok helferdorf")
