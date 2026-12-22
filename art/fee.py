# Tutorial-Fee "Lumi": kleine Dschungel-Fee aus Blatt und Gluehlicht. Koerper + 2 Fluegel (Ursprung = Ruecken, zum Flattern).
# Blender: z oben, Gesicht +Y.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
SKIN = mat("FeeSkin", (0.98, 0.82, 0.66)); LEAF = mat("FeeKleidTuch", (0.3, 0.75, 0.3)); LEAFD = mat("FeeRockTuch", (0.16, 0.5, 0.2))
HAIR = mat("FeeHaar", (1.0, 0.72, 0.2), emit=(1.0, 0.6, 0.1)); WHITE = mat("FeeAugeW", (0.97, 0.97, 0.95)); EYE = mat("FeeAuge", (0.1, 0.35, 0.2))
WING = mat("FeeFluegel", (0.35, 0.9, 0.85), emit=(0.2, 0.8, 0.7)); GLOW = mat("FeeGlut", (1.0, 0.95, 0.5), emit=(1.0, 0.9, 0.3))
BROWN = mat("FeeStabStiel", (0.45, 0.28, 0.12)); PINK = mat("FeeWange", (1.0, 0.55, 0.55))
sys.path.insert(0, D)
from figur_kit import auf, glied, huelle, knolle, kugel, loft_z
from mathutils import Vector
# Figuren-Baukasten: facettierter Kopf mit Strubbelhaar, Blattkleid als Loft, Zackenrock aus Blatt-Hüllen
kopf = knolle((0, 0.01, 0.39), 0.1, 0.095, 0.1, SKIN, 10, 5)
b = [kopf, loft_z([(0.08, 0.06, 0.05, 0.05, 0.0), (0.2, 0.075, 0.06, 0.06, 0.0), (0.29, 0.05, 0.04, 0.04, 0.0)], LEAF, 8),
     huelle([p for p in (Vector((a * 0.1, b_ * 0.09, 0.49)) for a in (-1, 1) for b_ in (-0.6, 1))] + [Vector((0, -0.1, 0.38)), Vector((0.105, -0.05, 0.38)),
             Vector((-0.105, -0.05, 0.38)), Vector((0, 0.02, 0.52)), Vector((0, 0.08, 0.47))], HAIR),  # Haarkappe
     huelle([Vector((-0.02, 0.0, 0.5)), Vector((0.03, 0.0, 0.5)), Vector((0.04, -0.02, 0.66)), Vector((0.0, 0.02, 0.52))], HAIR),  # Strubbel-Spitzen
     huelle([Vector((0.04, 0.0, 0.49)), Vector((0.09, 0.0, 0.48)), Vector((0.14, -0.02, 0.6)), Vector((0.06, 0.02, 0.5))], HAIR),
     huelle([Vector((-0.03, 0.05, 0.53)), Vector((0.03, 0.05, 0.53)), Vector((0, 0.06, 0.62))], LEAF)]  # Blatt-Krone
for i in range(6):  # Zackenrock aus Blättern
    w = i * math.tau / 6
    c, d = Vector((math.cos(w), math.sin(w), 0)), Vector((-math.sin(w), math.cos(w), 0))
    b.append(huelle([c * 0.04 + Vector((0, 0, 0.12)), c * 0.04 + d * 0.04 + Vector((0, 0, 0.1)), c * 0.04 - d * 0.04 + Vector((0, 0, 0.1)),
                     c * 0.15 + Vector((0, 0, -0.03))], LEAFD))
for s in (-1, 1):
    b += [glied([(0.035 * s, 0, 0.06), (0.035 * s, 0.01, -0.12)], [0.02, 0.015], SKIN, 6),
          auf(kopf, 0.045 * s, 0.4, (0.055, 0.02, 0.06), WHITE), auf(kopf, 0.045 * s, 0.395, (0.032, 0.026, 0.042), EYE, tiefe=-0.002),
          auf(kopf, 0.075 * s, 0.355, (0.03, 0.02, 0.018), PINK)]
b += [glied([(-0.07, 0.0, 0.27), (-0.11, 0.02, 0.15)], [0.02, 0.016], SKIN, 6),                    # Arm links
      glied([(0.07, 0.0, 0.27), (0.12, 0.08, 0.24)], [0.02, 0.016], SKIN, 6),                      # Arm rechts (hält Stab)
      glied([(0.13, 0.04, 0.15), (0.14, 0.17, 0.38)], 0.012, BROWN, 5), kugel((0.14, 0.19, 0.39), 0.035, GLOW)]
body = join(b, "Fee")
wings = []
for s, nm in ((-1, "FeeFluegelL"), (1, "FeeFluegelR")):
    w = [prism([(0.03, 0.0), (0.16, 0.17), (0.3, 0.15), (0.27, 0.02)], 0.02, (0, -0.1, 0.26), WING, plane='XZ'),
         prism([(0.03, 0.0), (0.2, -0.06), (0.17, -0.16), (0.06, -0.1)], 0.02, (0, -0.1, 0.26), WING, plane='XZ')]
    if s < 0:
        for o in w: o.scale.x = -1
    wings.append(join(w, nm, origin=(0, -0.08, 0.26)))
# Figuren-Baukasten: echte Feengröße (0.62 m statt 0.82 m x2.2 im Spiel), Skala im Spiel 1 -> gleiche Pixelgröße wie alle Figuren
S = 0.75
for o in [body] + wings:
    o.location = o.location * S
    o.scale = (S, S, S)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
export(os.path.join(D, "..", "models", "fee.glb"))
render_icon(os.path.join(D, "..", "icons", "fee.png"), [body] + wings, 128, cam_dir=(1.1, 1.3, 0.35))
