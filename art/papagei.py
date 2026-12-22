# Begleiter-Papagei "Paco": Koerper + 2 Fluegel (Ursprung = Schulter, zum Flattern). Blender: z oben, Gesicht +Y.
import sys, os, math
import bpy
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
RED = mat("ParrotRed", (0.9, 0.15, 0.12)); YEL = mat("ParrotYellow", (1.0, 0.8, 0.15)); BLU = mat("ParrotBlue", (0.15, 0.4, 0.9))
BEAK = mat("Beak", (0.95, 0.85, 0.6)); BEAKD = mat("BeakDark", (0.2, 0.18, 0.18)); WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLACK = mat("Pupil", (0.05, 0.05, 0.06))
FOOT = mat("Foot", (0.45, 0.45, 0.48))
from figur_kit import auf, glied, huelle, knolle, kugel
from mathutils import Vector
# Figuren-Baukasten: facettierter Tropfenkörper, gebogener Hakenschnabel, Federschopf und Schwanzfedern als Hüllen
bauch = knolle((0, 0, 0.21), 0.11, 0.12, 0.15, RED, 8, 5)
kopf = knolle((0, 0.04, 0.41), 0.09, 0.09, 0.09, RED, 8, 4)
gesicht = kugel((0, 0.1, 0.42), 0.06, WHITE, 1.1, 0.5, 0.9)
b = [bauch, kopf, gesicht,
     huelle([Vector((a * 0.03, 0.12, z)) for a in (-1, 1) for z in (0.44, 0.38)] + [Vector((0, 0.2, 0.42)), Vector((0, 0.22, 0.36)), Vector((0, 0.19, 0.33))], BEAK),
     huelle([Vector((a * 0.025, 0.12, 0.36)) for a in (-1, 1)] + [Vector((0, 0.17, 0.34)), Vector((0, 0.13, 0.33))], BEAKD),
     huelle([Vector((a * 0.06, -0.06, 0.12)) for a in (-1, 1)] + [Vector((a * 0.05, -0.2, -0.2)) for a in (-1, 1)] + [Vector((0, -0.14, -0.22))], BLU),  # Schwanz
     huelle([Vector((a * 0.03, -0.08, 0.05)) for a in (-1, 1)] + [Vector((0, -0.17, -0.18)), Vector((0, -0.12, -0.18))], YEL),
     huelle([Vector((0, 0.03, 0.48)), Vector((0, -0.08, 0.56)), Vector((0.02, -0.02, 0.48)), Vector((-0.02, -0.02, 0.48))], RED),  # Federschopf
     huelle([Vector((0, -0.01, 0.49)), Vector((0, -0.1, 0.52)), Vector((0.015, -0.05, 0.48)), Vector((-0.015, -0.05, 0.48))], YEL)]
for s in (-1, 1):
    b += [auf(gesicht, s * 0.045, 0.44, (0.03, 0.02, 0.04), BLACK, tiefe=-0.002),
          glied([(s * 0.05, 0.0, 0.08), (s * 0.05, 0.04, 0.02)], 0.018, FOOT, 5),
          glied([(s * 0.05, 0.03, 0.02), (s * 0.05, 0.09, 0.015)], 0.012, FOOT, 4)]
# Rosi auf der Bühne (bandspiel.gd): Körper ohne Unterschnabel, der Unterschnabel klappt beim Singen auf (Ursprung = Gelenk)
rosi = []
for o in b:
    c = o.copy()
    c.data = o.data.copy()
    bpy.context.scene.collection.objects.link(c)
    rosi.append(c)
schnabel = rosi.pop(4)
body = join(b, "Papagei")
rosi_k = join(rosi, "RosiKoerper")
rosi_s = join([schnabel, huelle([Vector((a * 0.018, 0.125, 0.363)) for a in (-1, 1)] + [Vector((0, 0.165, 0.348)), Vector((0, 0.13, 0.35))], mat("Zunge", (0.85, 0.35, 0.35)))],
              "RosiSchnabel", origin=(0, 0.115, 0.365))
wings = []
for s, nm in ((-1, "PWingL"), (1, "PWingR")):
    w = [huelle([Vector((s * 0.11 + s * d, y, z)) for d in (0, 0.03) for (y, z) in ((0.06, 0.29), (-0.08, 0.27), (-0.08, 0.02), (-0.02, -0.06), (0.05, 0.1))], BLU),
         huelle([Vector((s * 0.12 + s * d, y, z)) for d in (0, 0.03) for (y, z) in ((0.06, 0.29), (-0.06, 0.28), (-0.05, 0.2), (0.05, 0.21))], YEL),
         huelle([Vector((s * 0.12 + s * d, y, z)) for d in (0, 0.025) for (y, z) in ((-0.02, 0.06), (-0.12, 0.08), (-0.1, -0.05))], RED)]
    wings.append(join(w, nm, origin=(s * 0.1, 0, 0.28)))
export(os.path.join(D, "..", "models", "papagei.glb"))
render_icon(os.path.join(D, "..", "icons", "papagei.png"), [body] + wings, 128, cam_dir=(1.3, 1.6, 0.6))
