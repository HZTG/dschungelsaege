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
b = [box((0.16, 0.13, 0.2), (0, 0, 0.18), LEAF, 0.02, taper=(0.7, 0.75)),     # Blattkleid oben
     prism([(-0.12, 0.08), (0.12, 0.08), (0.17, -0.04), (0.06, 0.0), (0.0, -0.07), (-0.06, 0.0), (-0.17, -0.04)], 0.16, (0, 0, 0.0), LEAFD, plane='XZ'),  # Zackenrock
     box((0.04, 0.04, 0.12), (-0.035, 0.0, -0.08), SKIN), box((0.04, 0.04, 0.12), (0.035, 0.0, -0.08), SKIN),  # Beine
     box((0.2, 0.18, 0.19), (0, 0.01, 0.39), SKIN, 0.04),                       # Kopf
     box((0.22, 0.19, 0.08), (0, -0.01, 0.5), HAIR, 0.03),                      # Haar oben
     box((0.08, 0.08, 0.16), (0, -0.09, 0.4), HAIR, 0.02),                      # Haar hinten
     prism([(-0.02, 0.52), (0.04, 0.68), (0.07, 0.52)], 0.05, (0, -0.02, 0), HAIR, plane='YZ', sharp={1}),  # Strubbel-Spitze
     prism([(-0.06, 0.5), (-0.13, 0.62), (0.0, 0.53)], 0.05, (0.06, 0, 0), HAIR, plane='YZ', sharp={1}),
     box((0.06, 0.03, 0.06), (-0.045, 0.1, 0.4), WHITE), box((0.06, 0.03, 0.06), (0.045, 0.1, 0.4), WHITE),
     box((0.035, 0.03, 0.045), (-0.045, 0.112, 0.395), EYE), box((0.035, 0.03, 0.045), (0.045, 0.112, 0.395), EYE),
     box((0.035, 0.02, 0.02), (-0.075, 0.1, 0.355), PINK), box((0.035, 0.02, 0.02), (0.075, 0.1, 0.355), PINK),
     box((0.035, 0.04, 0.13), (-0.1, 0.02, 0.2), SKIN, rot=(0, 0.4, 0)),        # Arm links
     box((0.035, 0.04, 0.13), (0.1, 0.04, 0.22), SKIN, rot=(-0.6, -0.4, 0)),    # Arm rechts (haelt Stab)
     cyl(0.012, 0.26, (0.14, 0.12, 0.27), BROWN, 6, rot=(-0.5, 0, 0)),          # Zauberstab
     ico(0.035, (0.14, 0.19, 0.39), GLOW, 1),                                   # Leuchtkugel am Stab
     prism([(-0.03, 0.55), (0.0, 0.62), (0.03, 0.55)], 0.02, (0, 0.04, 0), LEAF, plane='XZ')]  # Blatt-Krone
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
