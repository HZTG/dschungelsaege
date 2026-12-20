# Update 72 Waechter & Expedition: Expeditions-Tor (Steinbogen mit Runen + Nebel-Fuellung), Waechter-Stein (Trophaee),
# Nebel-Pilz, Nebel-Truhe. Blender: z oben, Front +Y (Godot -Z). Ursprung am Boden.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
STONE = mat("Stein", (0.45, 0.47, 0.5)); STD = mat("SteinDunkel", (0.28, 0.3, 0.33)); MOSS = mat("Moos", (0.28, 0.48, 0.22))
RUNE = mat("Rune", (0.4, 0.9, 1.0), emit=(0.3, 0.8, 1.0)); FOG = mat("NebelTor", (0.55, 0.75, 1.0), emit=(0.35, 0.6, 1.0))
WDD = mat("WoodDark", (0.36, 0.2, 0.11)); GOLD = mat("Gold", (0.95, 0.75, 0.25), 0.9, 0.3); IRON = mat("Eisen", (0.5, 0.52, 0.56), 0.8, 0.35)
CAP = mat("PilzHut", (0.35, 0.55, 1.0), emit=(0.2, 0.45, 1.0)); STEMM = mat("PilzStiel", (0.85, 0.88, 0.95))

# ---- Expeditions-Tor: zwei kantige Saeulen, schwerer Sturz, Runen, Nebel-Flaeche
t = []
for sx in (-1, 1):
    t += [box((1.0, 1.0, 0.5), (sx * 2.3, 0, 0.25), STD, 0.06), box((0.8, 0.8, 4.4), (sx * 2.3, 0, 2.6), STONE, 0.08, taper=(0.85, 0.85)),
          box((0.3, 0.06, 0.3), (sx * 2.3, 0.42, 2.0), RUNE), box((0.3, 0.06, 0.3), (sx * 2.3, 0.42, 3.2), RUNE),
          box((0.9, 0.85, 0.15), (sx * 2.3, 0.02, 0.95), MOSS, 0.03)]
t += [box((5.8, 1.1, 0.9), (0, 0, 5.2), STONE, 0.1), box((2.0, 1.15, 1.0), (0, 0, 5.9), STD, 0.08, taper=(0.7, 0.9)),
      ico(0.35, (0, 0.55, 5.95), RUNE, 1), box((4.0, 0.06, 0.18), (0, 0.56, 5.0), RUNE)]
for k in range(5):
    t.append(box((0.5, 1.0, 0.25), (-2.0 + k, 0.1, 0.06), STD, 0.04))
tor = join(t, "ExpTor")
fl = join([box((3.8, 0.08, 4.6), (0, 0, 2.6), FOG)], "ExpNebel")

# ---- Waechter-Stein (Trophaee im Camp): Stele mit Rune, Moos, Stufe
w = [box((0.9, 0.9, 0.25), (0, 0, 0.12), STD, 0.04), box((0.55, 0.4, 1.5), (0, 0, 1.0), STONE, 0.06, taper=(0.8, 0.8)),
     box((0.25, 0.05, 0.25), (0, 0.21, 1.25), RUNE), box((0.56, 0.41, 0.2), (0, 0, 0.35), MOSS, 0.03)]
stein = join(w, "WStein")

# ---- Nebel-Pilz (leuchtet blau)
p = [cyl(0.12, 0.6, (0, 0, 0.3), STEMM, 8, r2=0.09), cyl(0.42, 0.22, (0, 0, 0.68), CAP, 10, r2=0.12),
     ico(0.06, (0.18, 0.1, 0.78), STEMM, 1), ico(0.05, (-0.15, -0.12, 0.76), STEMM, 1)]
pilz = join(p, "NebelPilz")

# ---- Nebel-Truhe (Schatz am Ende der Expedition)
c = [box((1.4, 0.9, 0.7), (0, 0, 0.35), WDD, 0.05), box((1.45, 0.95, 0.12), (0, 0, 0.1), IRON, 0.02),
     box((1.45, 0.95, 0.4), (0, 0, 0.9), WDD, 0.08), box((0.2, 0.05, 0.25), (0, 0.48, 0.72), GOLD),
     box((0.1, 0.97, 1.2), (-0.5, 0, 0.6), IRON), box((0.1, 0.97, 1.2), (0.5, 0, 0.6), IRON), ico(0.1, (0, 0.5, 1.0), RUNE, 1)]
truhe = join(c, "NebelTruhe")

export(os.path.join(M, "waechter.glb"), [tor, fl, stein, pilz, truhe])
render_icon(os.path.join(I, "x_waechter.png"), [stein])
