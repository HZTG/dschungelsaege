# Update 41 "Musik & Freunde": Radio (Kofferradio auf Baumstumpf), Bongo-Trommeln fuer den Affen-Trommler,
# Fahnenmast fuer das Team-Wappen. Blender: z oben, Gesicht +Y (= Godot -Z).
# -> models/band.glb (Radio, RadioBoxL, RadioBoxR, Bongos, Stumpf, Mast)
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")

reset()
WOOD = mat("Wood", (0.55, 0.36, 0.2)); WOODD = mat("WoodDark", (0.33, 0.2, 0.1)); BARK = mat("BarkStump", (0.38, 0.26, 0.15))
RING = mat("WoodRing", (0.78, 0.6, 0.38)); METAL = mat("Metal", (0.62, 0.62, 0.66), 0.8, 0.35); BLACK = mat("Speaker", (0.08, 0.08, 0.09))
RED = mat("RadioRed", (0.78, 0.2, 0.14)); CREAM = mat("Cream", (0.95, 0.88, 0.7)); GLOW = mat("Dial", (1.0, 0.75, 0.3), emit=(1.0, 0.6, 0.2))
SKIN = mat("DrumSkin", (0.92, 0.84, 0.66)); ROPE = mat("Rope", (0.75, 0.62, 0.4)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.85, 0.3)
out = []
# Baumstumpf (Sockel fuer Radio)
st = [cyl(0.55, 0.7, (0, 0, 0.35), BARK, 9, r2=0.48), cyl(0.5, 0.06, (0, 0, 0.71), RING, 9)]
for i in range(5):
    a = i / 5 * math.tau
    st.append(box((0.18, 0.5, 0.16), (math.cos(a) * 0.55, math.sin(a) * 0.55, 0.08), BARK, 0.03, rot=(0, 0, a + 1.57), taper=(0.6, 0.6)))
out.append(join(st, "Stumpf"))
# Kofferradio: roter Kasten, cremefarbene Front, Senderskala glimmt, Griff, Antenne
r = [box((1.1, 0.42, 0.62), (0, 0, 1.05), RED, 0.05),
     box((1.0, 0.04, 0.5), (0, 0.21, 1.05), CREAM, 0.02),
     box((0.36, 0.03, 0.1), (0, 0.235, 1.22), GLOW, 0.01),
     box((0.04, 0.035, 0.12), (0.05, 0.25, 1.22), BLACK),
     cyl(0.05, 0.05, (0.36, 0.24, 1.22), METAL, 8, rot=(1.57, 0, 0)), cyl(0.05, 0.05, (-0.36, 0.24, 1.22), METAL, 8, rot=(1.57, 0, 0)),
     cyl(0.03, 0.5, (0.35, 0, 1.55), METAL, 6), cyl(0.025, 0.7, (0.35, -0.05, 2.0), METAL, 6, rot=(0.25, 0.2, 0)),
     ico(0.04, (0.44, -0.14, 2.33), METAL, 1)]
for x in (-0.3, 0.3):
    r += [cyl(0.03, 0.3, (x, 0, 1.43), METAL, 6)]
r.append(box((0.66, 0.06, 0.06), (0, 0, 1.58), WOODD, 0.02))
out.append(join(r, "Radio"))
# Lautsprecher als eigene Teile (pumpen im Takt)
for s, nm in ((-1, "RadioBoxL"), (1, "RadioBoxR")):
    out.append(join([cyl(0.17, 0.05, (0.27 * s, 0.24, 0.98), BLACK, 12, rot=(1.57, 0, 0)),
                     cyl(0.07, 0.06, (0.27 * s, 0.26, 0.98), METAL, 10, rot=(1.57, 0, 0))], nm, origin=(0.27 * s, 0.24, 0.98)))
# Bongos: zwei ausgehoehlte Staemme mit Fell, Seilschnuere, kleiner Hocker
b = []
for x, h, rr in ((-0.34, 0.75, 0.26), (0.3, 0.62, 0.22)):
    b += [cyl(rr, h, (x, 0, h / 2), WOOD, 10, r2=rr * 0.8), cyl(rr * 1.02, 0.05, (x, 0, h + 0.01), SKIN, 10),
          cyl(rr * 1.05, 0.05, (x, 0, h * 0.55), ROPE, 10), cyl(rr * 0.85, 0.06, (x, 0, 0.03), WOODD, 10)]
    for i in range(6):
        a = i / 6 * math.tau
        b.append(box((0.025, 0.025, h * 0.45), (x + math.cos(a) * rr * 0.98, math.sin(a) * rr * 0.98, h * 0.78), ROPE))
b += [cyl(0.24, 0.42, (0, -0.75, 0.21), WOODD, 8), cyl(0.26, 0.05, (0, -0.75, 0.44), RING, 8)]
out.append(join(b, "Bongos"))
# Fahnenmast: Holzpfahl, goldene Kugel, Seil, Steinsockel
m = [box((0.9, 0.9, 0.35), (0, 0, 0.17), mat("Stone", (0.55, 0.52, 0.48)), 0.06),
     cyl(0.12, 6.0, (0, 0, 3.2), WOOD, 8, r2=0.08), ico(0.2, (0, 0, 6.3), GOLD, 1),
     cyl(0.012, 5.6, (0.1, 0.0, 3.2), ROPE, 4), box((0.08, 0.2, 0.08), (0.12, 0, 1.2), WOODD)]
out.append(join(m, "Mast"))
export(os.path.join(M, "band.glb"))
render_icon(os.path.join(I, "radio.png"), [out[0], out[1], out[2], out[3]], 128, cam_dir=(0.7, 1.8, 0.7))
print("OK")
