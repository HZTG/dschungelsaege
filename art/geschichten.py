# Update 64 Geschichten & Geheimnisse: Opa Ewald (alter Holzfaeller, sitzt am Feuer), Malfels (Hoehlenmalerei-Stein),
# SchatzX (Erdhaufen mit X), Sternwarte (Holzturm) + Fernrohr (dreht sich).
# Blender: z oben, Front +Y (Godot -Z). Ursprung am Boden.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
SKIN = mat("Haut", (0.93, 0.72, 0.58)); BEARD = mat("BartWeiss", (0.93, 0.93, 0.9)); HAT = mat("HutBraun", (0.35, 0.24, 0.15))
SHIRT = mat("HemdGruen", (0.22, 0.45, 0.28)); SHIRT2 = mat("HemdDunkel", (0.12, 0.25, 0.15)); PANTS = mat("HoseBlau", (0.25, 0.3, 0.45))
BOOT = mat("Stiefel", (0.25, 0.16, 0.1)); LOG = mat("Rinde", (0.45, 0.28, 0.15)); RING = mat("Jahresringe", (0.86, 0.66, 0.4))
PIPE = mat("Pfeife", (0.3, 0.18, 0.1)); EMB = mat("Glut", (1.0, 0.4, 0.1), emit=(1.0, 0.35, 0.05)); BLK = mat("Schwarz", (0.05, 0.05, 0.06))
ROCK = mat("Fels", (0.55, 0.52, 0.48)); ROCK2 = mat("FelsDunkel", (0.4, 0.38, 0.36)); MOSS = mat("Moos", (0.32, 0.52, 0.2))
DIRT = mat("Erde", (0.42, 0.3, 0.18)); XW = mat("XHolz", (0.75, 0.25, 0.15)); WD = mat("WoodMid", (0.58, 0.37, 0.2)); WDD = mat("WoodDark", (0.36, 0.2, 0.11))
BRASS = mat("Messing", (0.85, 0.65, 0.3), 0.9, 0.3); DOME = mat("Kuppel", (0.25, 0.3, 0.55)); STAR = mat("Sternchen", (1.0, 0.9, 0.5), emit=(1.0, 0.85, 0.4))

# ---- Opa Ewald auf Baumstamm
o = [cyl(0.32, 1.6, (0, 0, 0.32), LOG, 10, rot=(0, math.pi / 2, 0)), cyl(0.3, 0.02, (0.81, 0, 0.32), RING, 10, rot=(0, math.pi / 2, 0)),
     cyl(0.3, 0.02, (-0.81, 0, 0.32), RING, 10, rot=(0, math.pi / 2, 0))]
o += [box((0.62, 0.42, 0.7), (0, 0, 1.0), SHIRT, 0.05, taper=(0.9, 0.9)), box((0.64, 0.44, 0.08), (0, 0, 0.82), SHIRT2),
      box((0.64, 0.44, 0.08), (0, 0, 1.08), SHIRT2), box((0.66, 0.46, 0.12), (0, 0, 0.7), BOOT)]
for sx in (-1, 1):
    o += [box((0.22, 0.6, 0.22), (sx * 0.16, 0.3, 0.62), PANTS, 0.03), box((0.2, 0.22, 0.5), (sx * 0.16, 0.58, 0.3), PANTS, 0.03),
          box((0.24, 0.32, 0.16), (sx * 0.16, 0.66, 0.08), BOOT, 0.03), box((0.18, 0.18, 0.55), (sx * 0.4, 0.12, 0.98), SHIRT, 0.03, rot=(0.7, 0, 0)),
          ico(0.09, (sx * 0.4, 0.36, 0.82), SKIN, 1)]
o += [ico(0.24, (0, 0.02, 1.58), SKIN, 2, (1.0, 0.95, 1.05)), ico(0.24, (0, 0.14, 1.36), BEARD, 2, (1.1, 0.8, 1.35)),
      box((0.3, 0.1, 0.06), (0, 0.22, 1.55), BEARD, rot=(0, 0, 0)), ico(0.045, (0, 0.25, 1.6), SKIN, 1),
      ico(0.03, (-0.08, 0.21, 1.66), BLK, 1), ico(0.03, (0.08, 0.21, 1.66), BLK, 1),
      box((0.1, 0.02, 0.025), (-0.08, 0.22, 1.71), BEARD), box((0.1, 0.02, 0.025), (0.08, 0.22, 1.71), BEARD),
      cyl(0.36, 0.05, (0, 0, 1.78), HAT, 12), cyl(0.2, 0.22, (0, 0, 1.9), HAT, 10, r2=0.17), cyl(0.205, 0.05, (0, 0, 1.84), BOOT, 10),
      cyl(0.025, 0.2, (0.08, 0.34, 1.48), PIPE, 6, rot=(math.pi / 2, 0, 0)), cyl(0.045, 0.09, (0.08, 0.45, 1.52), PIPE, 8),
      cyl(0.035, 0.01, (0.08, 0.45, 1.57), EMB, 8)]
opa = join(o, "Opa")

# ---- Malfels: Felsbrocken mit glatter, heller Bildflaeche vorne (das Bild legt Godot als Sprite3D drauf)
f = [ico(1.0, (0, -0.2, 0.9), ROCK, 1, (1.3, 0.9, 1.0)), ico(0.6, (0.9, -0.3, 0.5), ROCK2, 1), ico(0.5, (-1.0, -0.1, 0.4), ROCK2, 1),
     box((1.3, 0.1, 0.95), (0, 0.62, 1.0), mat("Bildflaeche", (0.78, 0.68, 0.55))), ico(0.3, (0.6, -0.4, 1.7), MOSS, 1, (1.4, 1.0, 0.4))]
malfels = join(f, "Malfels")

# ---- Schatz-X: Erdhuegel mit zwei gekreuzten Brettern
x = [ico(0.7, (0, 0, 0), DIRT, 1, (1.0, 1.0, 0.25)), box((1.0, 0.14, 0.05), (0, 0, 0.17), XW, rot=(0, 0, 0.785)),
     box((1.0, 0.14, 0.05), (0, 0, 0.18), XW, rot=(0, 0, -0.785))]
schatzx = join(x, "SchatzX")

# ---- Sternwarte: Holzplattform auf 4 Pfosten, Leiter, Gelaender, kleine Kuppel hinten
s = [box((3.2, 3.2, 0.2), (0, 0, 2.6), WD, 0.03)]
for sx in (-1, 1):
    for sy in (-1, 1):
        s += [box((0.24, 0.24, 2.6), (sx * 1.45, sy * 1.45, 1.3), WDD), box((0.12, 0.12, 1.0), (sx * 1.5, sy * 1.5, 3.2), WDD)]
    s += [box((0.08, 3.1, 0.1), (sx * 1.5, 0, 3.55), WD), box((3.1, 0.08, 0.1), (0, sx * 1.5, 3.55), WD)]
for k in range(8):  # Leiter vorne
    s.append(box((0.8, 0.08, 0.06), (0, 1.7, 0.3 + k * 0.32), WD))
s += [box((0.08, 0.08, 2.7), (-0.4, 1.72, 1.35), WDD), box((0.08, 0.08, 2.7), (0.4, 1.72, 1.35), WDD),
      cyl(0.8, 1.0, (0, -0.8, 3.2), DOME, 12), ico(0.8, (0, -0.8, 3.7), DOME, 2, (1, 1, 0.8))]
for k in range(6):
    a = k * 1.05
    s.append(ico(0.05, (math.cos(a) * 0.62, -0.8 + math.sin(a) * 0.62, 4.1 + 0.1 * (k % 2)), STAR, 1))
warte = join(s, "Sternwarte")
fr = [cyl(0.12, 1.4, (0, 0.2, 0.45), BRASS, 10, r2=0.18, rot=(-1.0, 0, 0)), cyl(0.05, 0.9, (0, 0, 0.45), WDD, 6),
      box((0.5, 0.5, 0.05), (0, 0, 0.02), WDD)]
fernrohr = join(fr, "Fernrohr")

export(os.path.join(M, "geschichten.glb"), [opa, malfels, schatzx, warte, fernrohr])
for xo in (malfels, schatzx, warte, fernrohr):
    xo.hide_set(True); xo.hide_render = True
render_icon(os.path.join(I, "opa.png"), [opa], 128, cam_dir=(0.6, 1.8, 0.5))
