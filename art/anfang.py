# Update 158 "Fester Boden": die ersten zehn Minuten. Opa Ewald zum Laufen (gleiche Figur wie in art/geschichten.py, dort sitzt er)
# und Opas alte Axt, Stufe 1: Rost, Scharte, geflickter krummer Stiel mit rotem Lappen, sieben Kerben für sieben Riesen.
# Teile mit Drehpunkt im Gelenk (glb_mesh + "@pos"). Axt: Griffpunkt = Ursprung, Stiel entlang +Z, Schneide nach +Y (wie art/aexte.py).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
SKIN = mat("Haut", (0.93, 0.72, 0.58)); BEARD = mat("BartWeiss", (0.93, 0.93, 0.9)); HAT = mat("HutBraun", (0.35, 0.24, 0.15))
SHIRT = mat("HemdGruen", (0.22, 0.45, 0.28)); SHIRT2 = mat("HemdDunkel", (0.12, 0.25, 0.15)); PANTS = mat("HoseBlau", (0.25, 0.3, 0.45))
BOOT = mat("Stiefel", (0.25, 0.16, 0.1)); PIPE = mat("Pfeife", (0.3, 0.18, 0.1)); EMB = mat("Glut", (1.0, 0.4, 0.1), emit=(1.0, 0.35, 0.05))
from figur_kit import *
from mathutils import Vector
f = Figur(1.0, schulter=0.31, brust=0.32, taille=0.31, huefte=0.28, bauch=0.05, ruecken=0.05, arm=1.0)
beine(f, PANTS, BOOT)
rumpf(f, SHIRT, PANTS, guertel=BOOT)
f.add("Torso", *traeger(f, SHIRT2, 0.14, 0.64, 1.24, 0.06))
arme(f, SHIRT, SKIN, "gekrempelt")
kopf(f, SKIN, haar=BEARD, haarstil="glatze", bart=BEARD, bart2=pm("HairGrau"), bartstil="voll", blick="hart", mund="keiner", alt=True, nase=1.15)
f.add("Head", *hut(0.36, 0.22, 0.2, HAT, band=BOOT, z0=H + 0.17, oben=0.85))
f.add("Head", glied([(0.07, 0.24, H - 0.12), (0.09, 0.4, H - 0.15)], 0.02, PIPE, 6), cyl(0.045, 0.09, (0.09, 0.43, H - 0.1), PIPE, 8),
      cyl(0.035, 0.01, (0.09, 0.43, H - 0.055), EMB, 8))
opa = list(f.fertig({"LegL": "OpaBeinL", "LegR": "OpaBeinR", "Torso": "OpaRumpf", "ArmL": "OpaArmL", "ArmR": "OpaArmR", "Head": "OpaKopf"}).values())

# ---- Opas Axt: großer Kopf, leicht krummer Stiel
ROST = mat("MRost", (0.5, 0.33, 0.24), 0.55, 0.6); EISEN = mat("MEisen", (0.5, 0.5, 0.53), 0.85, 0.4); BLANK = mat("Schneide", (0.86, 0.87, 0.9), 1.0, 0.2)
STIEL = mat("HAlt", (0.5, 0.34, 0.2)); KERBE = mat("HDunkel", (0.24, 0.15, 0.09)); LEDER = mat("Leder", (0.38, 0.2, 0.08))
TUCH = mat("TuchRot", (0.75, 0.16, 0.12)); SEIL = mat("Rope", (0.8, 0.68, 0.45))
z = 0.76
a = [box((0.06, 0.065, 0.42), (0, 0.012, 0.1), STIEL, 0.015, rot=(-0.06, 0, 0)), box((0.056, 0.062, 0.46), (0, 0.01, 0.5), STIEL, 0.015, rot=(0.05, 0, 0)),
     box((0.05, 0.05, 0.1), (0, 0, z + 0.14), STIEL, 0.01)]
# Kopf: breiter Bart mit Scharte in der Schneide, hinten ein Hammer-Nacken
kopfp = [(-0.05, z + 0.09), (0.1, z + 0.08), (0.27, z + 0.2), (0.31, z + 0.06), (0.27, z + 0.02), (0.31, z - 0.03), (0.3, z - 0.2), (0.17, z - 0.17), (0.09, z - 0.09), (-0.05, z - 0.09)]
a += [prism(kopfp, 0.085, m=ROST, sharp={2, 3, 5, 6}), box((0.1, 0.12, 0.17), (0, -0.08, z), EISEN, 0.02), box((0.115, 0.05, 0.2), (0, 0.02, z), EISEN, 0.012)]
for y0, z0, h in ((0.305, z + 0.13, 0.12), (0.312, z - 0.115, 0.14)):   # frisch geschliffene Kanten
    a.append(box((0.018, 0.03, h), (0, y0 - 0.012, z0), BLANK, 0.004))
for k in range(7):  # sieben Kerben im Stiel
    a.append(box((0.066, 0.02, 0.011), (0, 0.035, 0.27 + k * 0.032), KERBE))
a += [cyl(0.052, 0.075, (0, 0.012, 0.565), TUCH, 7), box((0.02, 0.05, 0.13), (0.045, -0.035, 0.5), TUCH, 0.004, rot=(0.25, 0, 0.3)),
      box((0.02, 0.045, 0.1), (0.05, 0.03, 0.49), TUCH, 0.004, rot=(-0.3, 0, -0.2))]
a += [cyl(0.046, 0.014, (0, 0.0, 0.62 + i * 0.018), SEIL, 7) for i in range(3)]
a += [box((0.074, 0.08, 0.2), (0, 0.016, -0.02), LEDER, 0.012)] + [box((0.08, 0.086, 0.014), (0, 0.016, -0.09 + i * 0.045), KERBE) for i in range(4)]
axt = join(a, "OpasAxt")
export(os.path.join(M, "anfang.glb"), opa + [axt])
render_icon(os.path.join(I, "sa_20.png"), [axt], 128, cam_dir=(1.6, 0.2, 0.15))
for o in opa: o.hide_render = False
axt.hide_render = True
render_icon("/tmp/claude-0/r158-anfang-tmp/opa.png", opa, 256, cam_dir=(0.6, 1.8, 0.5))
print("ok anfang")
