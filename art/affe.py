# Banditen-Affe "Bruno" (Gegner): einzelne Teile zum Animieren. Ursprung jedes Teils = Gelenk.
# Blender: z oben, Gesicht +Y (Godot -Z). Teile: AffeKoerper (Huefte bei z 0.55), AffeKopf (Hals z 1.05),
# AffeArmL/R (Schulter), AffeBeinL/R (Huefte), AffeSchwanz (Steiss).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
FUR = mat("Fur", (0.45, 0.28, 0.15)); FURD = mat("FurDark", (0.32, 0.19, 0.1)); SKIN = mat("MonkeySkin", (0.9, 0.72, 0.55))
MASK = mat("BanditMask", (0.08, 0.08, 0.1)); BAND = mat("Bandana", (0.8, 0.12, 0.12)); DOT = mat("BandanaDot", (0.98, 0.95, 0.9))
VEST = mat("Vest", (0.25, 0.35, 0.2)); SACK = mat("LootSack", (0.72, 0.6, 0.4)); ROPE = mat("Rope", (0.55, 0.45, 0.3))
WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLACK = mat("Pupil", (0.05, 0.05, 0.06)); TOOTH = mat("Tooth", (1, 1, 0.92)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3)
parts = {}
from figur_kit import auf, auge, glied, huelle, keil, knolle, kugel, loft_z, pm, scheibe
from mathutils import Matrix, Vector
# Körper (Figuren-Baukasten): gedrungener facettierter Rumpf mit Weste, heller Bauch, Beute-Sack auf dem Rücken
rumpf = loft_z([(0.55, 0.24, 0.2, 0.2, 0.0), (0.7, 0.29, 0.25, 0.22, 0.01), (0.88, 0.3, 0.24, 0.23, 0.0), (1.02, 0.27, 0.2, 0.21, -0.01),
                (1.1, 0.16, 0.13, 0.14, -0.01)], FUR, 10)
k = [rumpf, kugel((0, 0.2, 0.8), 0.15, SKIN, 1.0, 0.4, 1.3),
     loft_z([(0.72, 0.31, 0.26, 0.245, 0.01), (0.88, 0.315, 0.255, 0.245, 0.0), (1.02, 0.285, 0.215, 0.225, -0.01)], VEST, 10, bogen=(1.95, 7.47)),
     loft_z([(0.58, 0.27, 0.23, 0.23, 0.0), (0.65, 0.29, 0.25, 0.23, 0.01)], FURD, 10),
     knolle((0, -0.36, 0.92), 0.26, 0.22, 0.3, SACK, 8, 4), kugel((0, -0.36, 1.22), 0.07, ROPE),
     glied([(0.18, 0.16, 1.02), (0.2, -0.1, 1.15), (0.17, -0.3, 1.2)], 0.022, ROPE, 5), glied([(-0.18, 0.16, 1.02), (-0.2, -0.1, 1.15), (-0.17, -0.3, 1.2)], 0.022, ROPE, 5),
     kugel((0.05, -0.62, 0.95), 0.04, GOLD, 1, 0.5, 1), kugel((-0.08, -0.6, 0.86), 0.035, GOLD, 1, 0.5, 1)]  # Münzen fallen raus
k.append(auf(k[3], 0, 0.615, (0.1, 0.02, 0.07), GOLD))  # Gürtelschnalle
parts["AffeKoerper"] = join(k, "AffeKoerper", origin=(0, 0, 0.55))
# Kopf: breites Gesicht, Banditenmaske, Bandana mit Knoten, freches Grinsen mit Zahnlücke, Ohren
kopf = knolle((0, 0, 1.3), 0.26, 0.24, 0.24, FUR, 10, 5)
gesicht = kugel((0, 0.17, 1.28), 0.19, SKIN, 1.15, 0.45, 0.8)
schnauze = kugel((0, 0.24, 1.15), 0.13, SKIN, 1.3, 0.7, 0.7)
h = [kopf, gesicht, schnauze, kugel((0, 0.33, 1.19), 0.035, FURD, 1.4, 0.7, 0.8),
     loft_z([(1.4, 0.265, 0.25, 0.25, 0.0), (1.48, 0.245, 0.23, 0.235, -0.01), (1.55, 0.15, 0.14, 0.15, -0.02)], BAND, 10),
     kugel((0, -0.25, 1.44), 0.06, BAND), keil((0.07, 0.04, 0.18), (0.05, -0.29, 1.34), BAND, (0.6, 0.6), rot=(0.5, 0, 0.3)),
     keil((0.07, 0.04, 0.18), (-0.05, -0.29, 1.36), BAND, (0.6, 0.6), rot=(0.7, 0, -0.3))]
bandana = h[4]
h += [auf(bandana, 0.12, 1.47, (0.05, 0.02, 0.05), DOT), auf(bandana, -0.13, 1.44, (0.05, 0.02, 0.05), DOT),
      auf(schnauze, 0, 1.12, (0.16, 0.02, 0.03), BLACK)]
h += [auf(schnauze, x, 1.1, (0.04, 0.025, 0.04), TOOTH, tiefe=-0.004) for x in (0.04, -0.05)]
for s in (-1, 1):
    # Kulleraugen in der Maske, freche statt böse Brauen, rote Wangen
    maske = scheibe(gesicht, 0.1 * s, 1.31, 0.185, 0.155, MASK, 0.02)
    h += [maske, *auge(maske, 0.098 * s, 1.31, 0.115, 0.125, -0.012 * s, WHITE, BLACK),
          auf(kopf, 0.11 * s, 1.415, (0.1, 0.03, 0.03), FURD, rot=(-0.3 if s > 0 else -0.1), tiefe=-0.004),
          scheibe(schnauze, 0.12 * s, 1.17, 0.05, 0.035, pm("LipsWange"), 0.014),
          kugel((0.27 * s, 0, 1.31), 0.09, SKIN, 0.45, 0.75, 1.0), kugel((0.29 * s, 0.01, 1.31), 0.055, FURD, 0.3, 0.6, 0.8)]
gross = Matrix.Translation(Vector((0, 0, 1.08))) @ Matrix.Scale(1.18, 4) @ Matrix.Translation(Vector((0, 0, -1.08)))
for o in h:  # großer Kopf wie bei allen Figuren
    o.matrix_world = gross @ o.matrix_world
parts["AffeKopf"] = join(h, "AffeKopf", origin=(0, 0, 1.08))
# Arme: lang, große Hand (Ursprung Schulter)
for s, nm in ((-1, "AffeArmL"), (1, "AffeArmR")):
    a = [glied([(0.3 * s, 0, 1.06), (0.38 * s, 0.0, 0.78), (0.4 * s, 0.02, 0.5), (0.4 * s, 0.03, 0.42)], [0.085, 0.072, 0.066, 0.06], FUR),
         kugel((0.4 * s, 0.03, 0.37), 0.08, SKIN, 1.0, 1.0, 0.9),
         huelle([Vector((0.35 * s, 0.07, 0.4)), Vector((0.34 * s, 0.13, 0.36)), Vector((0.37 * s, 0.1, 0.33)), Vector((0.36 * s, 0.06, 0.37))], SKIN)]
    parts[nm] = join(a, nm, origin=(0.34 * s, 0, 1.04))
for s, nm in ((-1, "AffeBeinL"), (1, "AffeBeinR")):
    l = [glied([(0.15 * s, 0, 0.58), (0.15 * s, 0.03, 0.4), (0.15 * s, 0.02, 0.26)], [0.1, 0.085, 0.08], FURD),
         huelle([Vector((0.15 * s + a * 0.09, y, z)) for a in (-1, 1) for (y, z) in ((-0.08, 0.28), (-0.09, 0.19), (0.2, 0.2), (0.22, 0.25))], SKIN)]
    parts[nm] = join(l, nm, origin=(0.15 * s, 0, 0.55))
pf = [Vector((0, -0.22 - i * 0.07, 0.62 + math.sin(i * 0.55) * 0.12 + i * 0.06)) for i in range(8)]
t = [glied(pf[i:i + 2], 0.045 - i * 0.003, FUR if i % 2 else FURD, 6) for i in range(7)]  # geringelter Schwanz
parts["AffeSchwanz"] = join(t, "AffeSchwanz", origin=(0, -0.2, 0.6))
export(os.path.join(D, "..", "models", "affe.glb"))
render_icon(os.path.join(D, "..", "icons", "affe.png"), list(parts.values()), 128, cam_dir=(0.9, 1.6, 0.5))
print("OK")
