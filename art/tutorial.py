# Update 108 "Tutorial ohne Textwand": Lehrling (junger Holzfäller, macht die ersten Schritte vor),
# Tipps-Pult mit Buch (am Lagerfeuer) und der Ziel-Pfeil über dem aktuellen Ziel.
# Teile mit Drehpunkt im Ursprung (glb_mesh + "@pos"): LehrBeinL/R (Hüfte), LehrRumpf, LehrKopf (Hals),
# LehrArmL/R (Schulter), LehrAxt (Griff), TbPult, TbBuch, TbDeckel (Buchrücken), TutPfeil (Spitze unten).
# Vorderseite = Blender +Y (Godot -Z). Godot (x,y,z) = Blender (x,z,-y).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
SKIN = mat("Skin", (0.95, 0.68, 0.5)); FRECK = mat("Sommersprossen", (0.72, 0.42, 0.25))
SHIRT = mat("HemdGruen", (0.24, 0.55, 0.32)); SHIRT2 = mat("HemdGruenDunkel", (0.16, 0.4, 0.22))
PANTS = mat("HoseBraun", (0.45, 0.33, 0.2)); PANTS2 = mat("HoseFlicken", (0.62, 0.48, 0.28))
BOOT = mat("Boot", (0.33, 0.18, 0.08)); SOLE = mat("Sole", (0.1, 0.07, 0.05)); LEATHER = mat("Leather", (0.38, 0.2, 0.08))
HELM = mat("HelmGelb", (0.98, 0.76, 0.12)); HELM2 = mat("HelmGelbDunkel", (0.85, 0.58, 0.08))
HAIR = mat("HairRot", (0.72, 0.32, 0.1)); WHITE = mat("EyeWhite", (1, 1, 1)); BLACK = mat("Black", (0.02, 0.02, 0.02))
RULER = mat("Zollstock", (0.95, 0.8, 0.2)); STEEL = mat("Stahl", (0.78, 0.8, 0.84), 0.8, 0.3); IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5)
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
ROOF = mat("RoofRed", (0.78, 0.27, 0.2)); COVER = mat("BuchRot", (0.6, 0.14, 0.12)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3)
PAPER = mat("Papier", (0.95, 0.89, 0.72)); LEAF = mat("Leaf", (0.3, 0.6, 0.25))
GLOW = mat("PfeilGold", (1.0, 0.8, 0.2), emit=(1.0, 0.7, 0.15)); LAMP = mat("LampeLicht", (1.0, 0.85, 0.4), emit=(1.0, 0.75, 0.3))
P = {}

# ---------------------------------------------------------------- Lehrling (Figuren-Baukasten: Figuren-Baukasten, ca. 1.65 m, schmaler)
from figur_kit import *
from mathutils import Vector
f = Figur(0.86, schulter=0.28, brust=0.28, taille=0.235, huefte=0.235, arm=0.82, bein=0.85, tief=0.95)  # schlaksig
beine(f, PANTS, BOOT)
for s in (-1, 1):  # Flicken am Knie
    f.add("LegL" if s < 0 else "LegR", auf(f.t["LegL" if s < 0 else "LegR"][0], f.huefte(s) + 0.02 * s, 0.4, (0.11, 0.02, 0.11), PANTS2))
rumpf(f, SHIRT, PANTS, LEATHER, kragen=SHIRT2)
hx = f.huefte(1) + 0.08
f.add("Torso", huelle([Vector((hx + a * 0.065, 0.2 + b * 0.03, z)) for a in (-1, 1) for b in (-1, 1) for z in (0.45, 0.58)], LEATHER),  # Tasche
      auf(f.rumpf_obj, -0.17, 0.52, (0.05, 0.025, 0.22), RULER, rot=0.25),     # Zollstock
      auf(f.rumpf_obj, 0.13, 1.04, (0.11, 0.02, 0.1), SHIRT2),                  # Brusttasche
      *traeger(f, LEATHER, 0.13, 0.64, 1.24, 0.06))
arme(f, SHIRT, SKIN, "gekrempelt", handschuh=LEATHER)
kopf(f, SKIN, haar=HAIR, haarstil="strubbel", blick="freundlich", mund="schief", jung=1.0, kinn=0.9, nase=0.85, augen=1.1)
for s in (-1, 1):
    for i in range(3):  # Sommersprossen
        f.add("Head", auf(f.kopf_obj, s * (0.08 + i * 0.03), H - 0.03 + (i % 2) * 0.02, (0.02, 0.012, 0.02), FRECK))
# zu großer gelber Helm mit Grat und Schirm, sitzt auf der Haarkappe
f.add("Head", loft_z([(H + 0.2, 0.28, 0.28, 0.28, 0.0), (H + 0.33, 0.27, 0.26, 0.27, -0.01), (H + 0.45, 0.19, 0.18, 0.19, -0.01),
                      (H + 0.49, 0.08, 0.08, 0.08, -0.01)], HELM, 10),
      loft_z([(H + 0.19, 0.33, 0.37, 0.32, 0.02), (H + 0.225, 0.32, 0.36, 0.31, 0.02)], HELM2, 10),
      keil((0.07, 0.5, 0.06), (0, -0.01, H + 0.46), HELM2, (0.8, 0.9)))
P.update({k: v for k, v in f.fertig({"LegL": "LehrBeinL", "LegR": "LehrBeinR", "Torso": "LehrRumpf", "ArmL": "LehrArmL",
                                       "ArmR": "LehrArmR", "Head": "LehrKopf"}).items()})
ax = [cyl(0.025, 0.66, (0, 0.28, 0), WM, 6, rot=(math.pi / 2, 0, 0)),
      box((0.06, 0.1, 0.11), (0, 0.56, 0.0), IRON, 0.01),
      box((0.03, 0.14, 0.16), (0, 0.56, -0.12), STEEL, 0.005, taper=(1.0, 1.25)),
      box((0.05, 0.05, 0.05), (0, -0.06, 0), LEATHER, 0.01)]
P["LehrAxt"] = join(ax, "LehrAxt", (0, 0, 0))

# ---------------------------------------------------------------- Tipps-Pult mit Dach und Laterne
pu = []
for a in (0, math.pi / 2):
    pu.append(box((0.9, 0.16, 0.12), (0, 0, 0.06), WD, 0.02, rot=(0, 0, a)))         # Fuß-Kreuz
pu += [box((0.18, 0.18, 0.95), (0, 0, 0.55), WM, 0.02, taper=(0.8, 0.8)),
       box((0.3, 0.3, 0.08), (0, 0, 1.02), WD, 0.015)]
top = box((0.72, 0.52, 0.05), (0, 0, 1.12), WL, 0.015, rot=(-0.35, 0, 0))
pu.append(top)
pu.append(box((0.72, 0.04, 0.05), (0, 0.255, 1.06), WD, 0.01, rot=(-0.35, 0, 0)))    # Leiste, die das Buch hält
for x in (-0.42, 0.42):                                                              # zwei Pfosten hinten + Dach
    pu.append(box((0.08, 0.08, 1.95), (x, -0.42, 0.975), WD, 0.015))
pu += [box((1.1, 0.75, 0.05), (0, -0.12, 2.0), ROOF, 0.02, rot=(-0.4, 0, 0)),
       box((1.12, 0.08, 0.08), (0, -0.42, 1.94), WD, 0.015)]
for i in range(4):                                                                   # Schindel-Kanten
    pu.append(box((1.12, 0.06, 0.03), (0, 0.18 - i * 0.18, 2.12 - i * 0.07), mat("RoofRedDark", (0.6, 0.2, 0.15)), 0.005, rot=(-0.4, 0, 0)))
# Laterne rechts am Pfosten
pu += [box((0.2, 0.04, 0.04), (0.5, -0.42, 1.7), IRON),
       box((0.12, 0.12, 0.16), (0.58, -0.42, 1.55), LAMP, 0.01),
       box((0.15, 0.15, 0.03), (0.58, -0.42, 1.645), IRON), box((0.15, 0.15, 0.03), (0.58, -0.42, 1.455), IRON),
       box((0.02, 0.02, 0.08), (0.58, -0.42, 1.68), IRON)]
# kleines Blatt-Schnitzwerk vorne am Pfosten
pu.append(prism([(0, 0), (0.08, 0.1), (0, 0.22), (-0.08, 0.1)], 0.03, (0, 0.1, 0.55), LEAF, plane='XZ'))
P["TbPult"] = join(pu, "TbPult", (0, 0, 0))
# Buch (flach, Ursprung Mitte Unterseite); Deckel dreht um den Buchrücken (links, x = -0.21)
bk = [box((0.44, 0.31, 0.02), (0, 0, 0.01), COVER, 0.004),
      box((0.41, 0.28, 0.05), (0.005, 0, 0.045), PAPER, 0.003),
      box((0.04, 0.31, 0.08), (-0.215, 0, 0.04), COVER, 0.006)]
for i in range(5):
    bk.append(box((0.002, 0.26, 0.004), (0.2085, 0, 0.026 + i * 0.009), mat("PapierKante", (0.8, 0.72, 0.55))))
bk.append(box((0.03, 0.006, 0.12), (0.05, 0.14, 0.02), mat("Lesezeichen", (0.85, 0.2, 0.2))))
P["TbBuch"] = join(bk, "TbBuch", (0, 0, 0))
dk = [box((0.44, 0.31, 0.02), (0, 0, 0.08), COVER, 0.004),
      box((0.1, 0.1, 0.01), (0.0, 0, 0.093), GOLD, 0.003, rot=(0, 0, math.pi / 4)),
      prism([(0, -0.07), (0.05, 0), (0, 0.08), (-0.05, 0)], 0.008, (0, 0, 0.098), LEAF, plane='XY')]
for cx in (-0.2, 0.2):
    for cy in (-0.135, 0.135):
        dk.append(box((0.05, 0.05, 0.022), (cx, cy, 0.08), GOLD, 0.004))
P["TbDeckel"] = join(dk, "TbDeckel", (-0.215, 0, 0.08))

# ---------------------------------------------------------------- Ziel-Pfeil (zeigt nach unten, Spitze im Ursprung)
pf = [box((0.2, 0.2, 0.55), (0, 0, 0.72), GLOW, 0.02),
      cyl(0.36, 0.45, (0, 0, 0.225), GLOW, 4, r2=0.0, rot=(math.pi, 0, 0))]
P["TutPfeil"] = join(pf, "TutPfeil", (0, 0, 0))

export(os.path.join(M, "tutorial.glb"))
print("OK tutorial.glb")
