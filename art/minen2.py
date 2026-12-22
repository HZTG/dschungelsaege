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
from figur_kit import *
from mathutils import Vector
# Figuren-Baukasten: Zwerg, klein und breit (im Spiel x1.15), roter Zopfbart, Grubenhelm mit Lampe, Spitzhacke über der Schulter
fb = Figur(0.75, schulter=0.4, brust=0.42, taille=0.4, huefte=0.34, bauch=0.06, arm=1.3, bein=1.25, tief=1.1)
beine(fb, PANTS, BOOT)
rumpf(fb, TUNIC, PANTS, BELT, GOLD)
arme(fb, TUNIC, SKIN, "gekrempelt")
kopf(fb, SKIN, haar=RED, haarstil="muetze", bart=RED, bartstil="zopf", blick="stolz", mund="keiner", nase=1.4, breit=1.1)
fb.add("Head", loft_z([(H + 0.15, 0.27, 0.27, 0.27, 0.0), (H + 0.28, 0.26, 0.25, 0.26, -0.01), (H + 0.38, 0.17, 0.16, 0.17, -0.01)], HELM, 10),
       loft_z([(H + 0.14, 0.3, 0.3, 0.3, 0.0), (H + 0.17, 0.3, 0.3, 0.3, 0.0)], HELM, 10),
       cyl(0.07, 0.08, (0, 0.29, H + 0.25), LAMP, 8, rot=(math.pi / 2, 0, 0)), kugel((0, 0.27, H - 0.82), 0.05, GOLD))
fb.add("Torso", glied([(-0.2, -0.3, 0.55), (0.55, -0.22, 1.55)], 0.03, WDD, 6),
       huelle([Vector((0.55 + a, -0.22, 1.55 + b)) for a, b in ((-0.3, 0.05), (0.3, -0.05), (0.0, 0.04), (0.0, -0.04))]
              + [Vector((0.55, -0.26, 1.55)), Vector((0.55, -0.18, 1.55))], IRON))
b = [fb.fertig(einzeln="Bruni_")]
bruni = join(b, "Bruni")

# ---- Fischer Fiete: gelber Regenmantel, Südwester, grauer Bart, Angel (Figuren-Baukasten)
ff = Figur(0.88, schulter=0.32, brust=0.33, taille=0.31, huefte=0.29, bauch=0.04, arm=1.0)
beine(ff, mat("Gummistiefel", (0.15, 0.3, 0.2)), schuh=mat("GummistiefelSohle", (0.12, 0.24, 0.16)))
rumpf(ff, COAT, COAT, rock=COAT)
ff.add("Torso", *knoepfe(ff, BLK, (0.85, 1.0, 1.15), gr=0.04))
arme(ff, COAT, SKIN, "lang")
kopf(ff, SKIN, haar=BEARD, haarstil="kurz", bart=BEARD, bartstil="kurz", blick="freundlich", mund="laecheln", nase=1.3, wangen=True)
ff.add("Head", loft_z([(H + 0.12, 0.26, 0.27, 0.27, -0.02), (H + 0.27, 0.25, 0.25, 0.26, -0.03), (H + 0.36, 0.13, 0.13, 0.14, -0.04)], COAT, 10),
       loft_z([(H + 0.1, 0.32, 0.3, 0.42, -0.06), (H + 0.13, 0.31, 0.29, 0.41, -0.06)], COAT2, 10))  # Südwester, hinten lang
hx = ff.schulter(1)[0] + 0.012
ff.add("Torso", glied([(hx, 0.02, 0.5), (hx, 1.2, 2.3)], [0.022, 0.01], WDD, 6), cyl(0.05, 0.06, (hx + 0.06, 0.12, 0.72), IRON, 8, rot=(0, math.pi / 2, 0)),
       box((0.4, 0.3, 0.3), (-0.55, 0.1, 0.15), WD, 0.03), box((0.3, 0.22, 0.04), (-0.55, 0.1, 0.31), NET))
f = [ff.fertig(einzeln="Fiete_")]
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
