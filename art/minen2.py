# Update 67 Mine & Inseln 2: Zwerg Bruni (steht), Fischer Fiete (Insel-Dorf), Felsspalte (zwei Felsplatten mit Spalt),
# Bambus (ein Rohr mit Knoten und Blaettern), Truhe2 (Schatzkiste hinter dem Wasserfall), Bahnstuetze (Holzbock).
# Blender: z oben, Front +Y (Godot -Z). Ursprung am Boden.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
SKIN = mat("Haut", (0.93, 0.72, 0.58)); BLK = mat("Schwarz", (0.05, 0.05, 0.06)); WHITE = mat("Weiss", (0.95, 0.95, 0.92))
RED = mat("BartRot", (0.78, 0.3, 0.12)); HELM = mat("HelmGelb", (0.9, 0.7, 0.2), 0.4, 0.5); LAMP = mat("Lampe", (1, 0.95, 0.7), emit=(1, 0.9, 0.6))
TUNIC = mat("ZwergBlau", (0.25, 0.32, 0.55)); BELT = mat("Guertel", (0.3, 0.18, 0.1)); GOLD = mat("Gold", (0.95, 0.75, 0.25), 0.9, 0.3)
BOOT = mat("Stiefel", (0.25, 0.16, 0.1)); PANTS = mat("HoseBraun", (0.38, 0.26, 0.16)); IRON = mat("Eisen", (0.55, 0.56, 0.6), 0.8, 0.4)
COAT = mat("Regenjacke", (0.98, 0.78, 0.15)); COAT2 = mat("RegenjackeDunkel", (0.8, 0.6, 0.08)); BEARD = mat("BartGrau", (0.75, 0.73, 0.7))
WD = mat("WoodMid", (0.58, 0.37, 0.2)); WDD = mat("WoodDark", (0.36, 0.2, 0.11)); NET = mat("Netz", (0.85, 0.82, 0.7))
ROCK = mat("Fels", (0.55, 0.52, 0.48)); ROCK2 = mat("FelsDunkel", (0.4, 0.38, 0.36)); MOSS = mat("Moos", (0.32, 0.52, 0.2))
GLOW = mat("SpaltGlow", (0.6, 0.9, 1.0), emit=(0.5, 0.85, 1.0))
BAM = mat("Bambus", (0.55, 0.72, 0.28)); BAM2 = mat("BambusKnoten", (0.42, 0.56, 0.2)); BLATT = mat("BambusBlatt", (0.35, 0.62, 0.22))

# ---- Zwerg Bruni: klein, breit, roter Zopfbart, Grubenhelm mit Lampe, Spitzhacke ueber der Schulter
b = [box((0.75, 0.5, 0.6), (0, 0, 0.75), TUNIC, 0.06, taper=(0.9, 0.9)), box((0.78, 0.52, 0.1), (0, 0, 0.55), BELT),
     box((0.16, 0.04, 0.12), (0, 0.27, 0.55), GOLD)]
for sx in (-1, 1):
    b += [box((0.24, 0.26, 0.42), (sx * 0.18, 0, 0.22), PANTS, 0.03), box((0.28, 0.36, 0.14), (sx * 0.18, 0.04, 0.07), BOOT, 0.03),
          box((0.18, 0.18, 0.5), (sx * 0.46, 0.02, 0.75), TUNIC, 0.03, rot=(0, sx * 0.2, 0)), ico(0.1, (sx * 0.52, 0.04, 0.48), SKIN, 1)]
b += [ico(0.26, (0, 0.02, 1.27), SKIN, 2), ico(0.27, (0, 0.14, 1.06), RED, 2, (1.1, 0.8, 1.3)),
      cyl(0.08, 0.35, (0, 0.24, 0.78), RED, 6), ico(0.06, (0, 0.25, 0.6), GOLD, 1), ico(0.06, (0, 0.27, 1.29), SKIN, 1, (1, 1, 0.9)),
      ico(0.035, (-0.09, 0.23, 1.36), BLK, 1), ico(0.035, (0.09, 0.23, 1.36), BLK, 1),
      box((0.12, 0.03, 0.04), (-0.09, 0.24, 1.42), RED), box((0.12, 0.03, 0.04), (0.09, 0.24, 1.42), RED),
      ico(0.29, (0, 0, 1.44), HELM, 2, (1.0, 1.0, 0.7)), cyl(0.33, 0.04, (0, 0, 1.38), HELM, 12), cyl(0.07, 0.08, (0, 0.27, 1.5), LAMP, 8, rot=(math.pi / 2, 0, 0)),
      cyl(0.03, 1.1, (0.36, -0.2, 1.0), WDD, 6, rot=(0.0, 0.9, 0)), box((0.55, 0.07, 0.07), (0.76, -0.2, 1.4), IRON, rot=(0, 0.9 - math.pi / 2, 0))]
bruni = join(b, "Bruni")

# ---- Fischer Fiete: gelber Regenmantel, Suedwester, grauer Bart, Angel
f = [box((0.6, 0.42, 0.95), (0, 0, 1.0), COAT, 0.06, taper=(0.85, 0.85)), box((0.62, 0.44, 0.06), (0, 0, 0.6), COAT2)]
for k in range(3):
    f.append(ico(0.035, (0, 0.22, 0.85 + k * 0.18), BLK, 1))
for sx in (-1, 1):
    f += [box((0.22, 0.26, 0.5), (sx * 0.15, 0, 0.27), mat("Gummistiefel", (0.15, 0.3, 0.2)), 0.03),
          box((0.17, 0.17, 0.6), (sx * 0.38, 0.05, 1.1), COAT, 0.03, rot=(0, sx * 0.15, 0)), ico(0.09, (sx * 0.42, 0.08, 0.78), SKIN, 1)]
f += [ico(0.24, (0, 0.02, 1.7), SKIN, 2), ico(0.22, (0, 0.13, 1.56), BEARD, 2, (1.1, 0.8, 1.0)), ico(0.05, (0, 0.25, 1.72), mat("Nase", (0.95, 0.6, 0.5)), 1),
      ico(0.03, (-0.08, 0.21, 1.78), BLK, 1), ico(0.03, (0.08, 0.21, 1.78), BLK, 1),
      ico(0.27, (0, -0.02, 1.88), COAT, 2, (1, 1, 0.55)), cyl(0.34, 0.04, (0, -0.06, 1.84), COAT, 12, rot=(-0.15, 0, 0)),
      cyl(0.02, 2.4, (0.45, 0.6, 1.6), WDD, 6, rot=(-0.8, 0, 0)), cyl(0.05, 0.06, (0.45, 0.2, 1.1), IRON, 8, rot=(0, math.pi / 2, 0)),
      box((0.4, 0.3, 0.3), (-0.5, 0.1, 0.15), WD, 0.03), box((0.3, 0.22, 0.04), (-0.5, 0.1, 0.31), NET)]
fiete = join(f, "Fiete")

# ---- Felsspalte: zwei hohe Platten, die sich oben fast beruehren, innen leuchtet es
s = [box((1.6, 2.2, 4.2), (-1.05, 0, 2.0), ROCK, 0.15, rot=(0, 0.12, 0)), box((1.6, 2.2, 4.0), (1.05, 0, 1.9), ROCK2, 0.15, rot=(0, -0.12, 0)),
     ico(0.9, (-1.6, 0.4, 0.4), ROCK2, 1), ico(0.7, (1.7, -0.3, 0.3), ROCK, 1), ico(0.5, (-0.9, 0.2, 4.1), MOSS, 1, (1.6, 1.4, 0.5)),
     ico(0.45, (1.0, -0.2, 3.9), MOSS, 1, (1.4, 1.6, 0.5)), box((0.25, 0.3, 2.4), (0, -0.6, 1.2), GLOW)]
spalte = join(s, "Felsspalte")

# ---- Bambus: ein langes Rohr (6 m) mit Knoten und Blattbueschel
m = [cyl(0.09, 6.0, (0, 0, 3.0), BAM, 8)]
for k in range(1, 9):
    m.append(cyl(0.105, 0.08, (0, 0, k * 0.7), BAM2, 8))
for k in range(5):
    a = k * 1.3
    z = 3.8 + k * 0.5
    m.append(box((0.9, 0.18, 0.03), (math.cos(a) * 0.45, math.sin(a) * 0.45, z), BLATT, rot=(0, 0.3, a)))
bambus = join(m, "Bambus")

# ---- Schatztruhe 2
t = [box((1.0, 0.65, 0.55), (0, 0, 0.28), WD, 0.03), ico(0.5, (0, 0, 0.55), WD, 1, (1.0, 0.65, 0.35)),
     box((1.04, 0.08, 0.6), (0, 0.0, 0.3), IRON), box((0.1, 0.69, 0.9), (-0.35, 0, 0.45), IRON), box((0.1, 0.69, 0.9), (0.35, 0, 0.45), IRON),
     box((0.16, 0.06, 0.18), (0, 0.34, 0.5), GOLD)]
truhe = join(t, "Truhe2")

# ---- Holzbock fuer die Lore-Bahn (3.5 m hoch)
h = [box((0.22, 0.22, 3.5), (-0.6, 0, 1.75), WDD, rot=(0, 0.12, 0)), box((0.22, 0.22, 3.5), (0.6, 0, 1.75), WDD, rot=(0, -0.12, 0)),
     box((1.6, 0.3, 0.2), (0, 0, 3.4), WD), box((1.3, 0.12, 0.12), (0, 0, 1.6), WD, rot=(0, 0.6, 0))]
bock = join(h, "Bahnbock")

export(os.path.join(M, "minen2.glb"), [bruni, fiete, spalte, bambus, truhe, bock])
for xo in (fiete, spalte, bambus, truhe, bock):
    xo.hide_set(True); xo.hide_render = True
render_icon(os.path.join(I, "bruni.png"), [bruni], 128, cam_dir=(0.6, 1.8, 0.5))
bruni.hide_set(True); bruni.hide_render = True
fiete.hide_set(False); fiete.hide_render = False
render_icon(os.path.join(I, "fiete.png"), [fiete], 128, cam_dir=(0.6, 1.8, 0.5))
