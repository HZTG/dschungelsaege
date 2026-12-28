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
from figur_kit import *
from mathutils import Vector
# Figuren-Baukasten: alter Holzfäller, sitzt, Unterarme auf den Knien, weißer Rauschebart, Pfeife
f = Figur(1.0, schulter=0.31, brust=0.32, taille=0.31, huefte=0.28, bauch=0.05, ruecken=0.05, arm=1.0)
beine(f, PANTS, BOOT, sitzend=True)
rumpf(f, SHIRT, PANTS, guertel=BOOT)
f.add("Torso", *traeger(f, SHIRT2, 0.14, 0.64, 1.24, 0.06))
arme(f, SHIRT, SKIN, "gekrempelt")
for s in (-1, 1):
    zeige(f.t["ArmL" if s < 0 else "ArmR"], f.schulter(s), (0.25 * s, 0.42, 0.66))
kopf(f, SKIN, haar=BEARD, haarstil="glatze", bart=BEARD, bart2=pm("HairGrau"), bartstil="voll", blick="freundlich", mund="keiner", alt=True, nase=1.15)
f.add("Head", *hut(0.36, 0.22, 0.2, HAT, band=BOOT, z0=H + 0.17, oben=0.85))
HARMLOS = bool(os.environ.get("HARMLOS"))  # HARMLOS=1 python art/geschichten.py: nur das Bild ohne Pfeife für Steam (im Modell blendet plattform.stoff() sie aus)
if not HARMLOS: f.add("Head", glied([(0.07, 0.24, H - 0.12), (0.09, 0.4, H - 0.15)], 0.02, PIPE, 6), cyl(0.045, 0.09, (0.09, 0.43, H - 0.1), PIPE, 8),
      cyl(0.035, 0.01, (0.09, 0.43, H - 0.055), EMB, 8))
o = f.fertig(einzeln="Opa_")
o = [o, cyl(0.27, 1.6, (0, -0.06, 0.27), LOG, 10, rot=(0, math.pi / 2, 0)), cyl(0.25, 0.02, (0.81, -0.06, 0.27), RING, 10, rot=(0, math.pi / 2, 0)),
     cyl(0.25, 0.02, (-0.81, -0.06, 0.27), RING, 10, rot=(0, math.pi / 2, 0))]
opa = join(o, "Opa")
if HARMLOS:
    render_icon(os.path.join(I, "harmlos", "opa.png"), [opa], 128, cam_dir=(0.6, 1.8, 0.5))
    sys.exit()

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
