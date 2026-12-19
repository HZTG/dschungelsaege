# Ur-Altar, Landeplatz, Luftschiff, Tempel. Godot (x,y,z) = Blender (x,-z,y).
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
ST = mat("TempleStone", (0.62, 0.6, 0.52)); STD = mat("TempleStoneDark", (0.48, 0.46, 0.4)); MOSS = mat("Moss", (0.35, 0.6, 0.25))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3); RUNE = mat("RuneGold", (1.0, 0.75, 0.2), emit=(1.0, 0.65, 0.1))
PAD = mat("PadStone", (0.5, 0.5, 0.55)); YEL = mat("PadYellow", (0.95, 0.82, 0.3)); RED = mat("LampRed", (1, 0.3, 0.3), emit=(1, 0.2, 0.2))
ENV = mat("Envelope", (0.92, 0.35, 0.3)); ENV2 = mat("EnvelopeStripe", (1.0, 0.85, 0.3)); WD = mat("WoodDark", (0.46, 0.29, 0.16))
WL = mat("WoodLight", (0.74, 0.52, 0.31)); ROPE = mat("Rope", (0.8, 0.7, 0.5)); MET = mat("Metal", (0.4, 0.42, 0.46), 0.7, 0.4)
out = {}
# Ur-Altar: 3 Stufen (4/3/2 m), Saeulen mit Runen, Saegeblatt schwebt bei z 3.2
a = []
for s in range(3):
    w = 4.0 - s
    a.append(box((w, w, 0.5), (0, 0, 0.25 + s * 0.5), [ST, STD, ST][s], 0.05))
    a.append(box((w + 0.06, w + 0.06, 0.08), (0, 0, 0.47 + s * 0.5), STD))
for x in (-1.6, 1.6):
    a += [box((0.5, 0.5, 3.6), (x, 0, 1.8), ST, 0.05), box((0.7, 0.7, 0.25), (x, 0, 3.7), STD, 0.03),
          box((0.12, 0.05, 0.5), (x, 0.27, 2.2), RUNE), box((0.3, 0.05, 0.1), (x, 0.27, 2.6), RUNE), box((0.7, 0.7, 0.2), (x, 0, 0.1), STD)]
a += [box((4.0, 0.4, 0.35), (0, 0, 4.0), ST, 0.04), box((1.0, 0.1, 0.25), (0, 0.22, 4.0), RUNE), ico(0.3, (1.3, 0.5, 1.05), MOSS, 1), ico(0.25, (-1.2, -0.6, 0.6), MOSS, 1)]
out["Altar"] = join(a, "Altar")
# Landeplatz (r 3.4)
p = [cyl(3.4, 0.3, (0, 0, 0.15), PAD, 12, bevel=0.03), cyl(2.6, 0.04, (0, 0, 0.32), YEL, 12)]
p += [box((0.4, 2.0, 0.05), (-0.6, 0, 0.35), PAD), box((0.4, 2.0, 0.05), (0.6, 0, 0.35), PAD), box((1.2, 0.4, 0.05), (0, 0, 0.35), PAD)]  # H
for k in range(4):
    an = k * math.tau / 4 + math.tau / 8
    x, y = math.cos(an) * 3.0, math.sin(an) * 3.0
    p += [box((0.16, 0.16, 1.2), (x, y, 0.75), MET), box((0.3, 0.3, 0.3), (x, y, 1.45), RED, 0.04)]
out["Pad"] = join(p, "Pad")
# Luftschiff: facettierte Huelle (Laenge entlang Godot z = Blender y), Streifen, Gondel, Flossen hinten (Godot -z = Blender +y)
s = [ico(1.0, (0, 0, 3.7), ENV, 2, (3.4, 7.4, 1.9))]
for y in (-3.5, 0.0, 3.5):
    s.append(ico(1.0, (0, y, 3.7), ENV2, 2, (3.45 - abs(y) * 0.32, 0.35, 1.93 - abs(y) * 0.18)))
for sx in (-1, 1):
    s.append(prism([(5.5, 3.5), (8.2, 3.5), (8.4, 5.4)], 0.15, (sx * 0.9, 0, 0), ENV2, plane='YZ'))
s += [prism([(5.5, 3.6), (8.2, 3.6), (8.4, 1.8)], 0.15, (0, 0, 0), ENV2, plane='YZ')]
s += [box((1.8, 3.2, 0.9), (0, 0, 1.0), WL, 0.05), box((2.0, 3.4, 0.15), (0, 0, 1.5), WD), box((1.9, 0.15, 0.5), (0, -1.65, 1.0), WD)]
for x in (-0.8, 0.8):
    for y in (-1.3, 1.3):
        s.append(box((0.05, 0.05, 2.0), (x, y, 2.4), ROPE))
s += [box((0.5, 0.5, 0.4), (0, -0.8, 1.7), mat("Crate", (0.6, 0.42, 0.22)), 0.03), box((0.4, 0.4, 0.4), (0.4, 0.6, 1.7), mat("Crate", (0.6, 0.42, 0.22)), 0.03),
      cyl(0.25, 0.6, (0, 8.0, 3.6), MET, 8, rot=(math.pi / 2, 0, 0))]
out["Schiff"] = join(s, "Schiff")
# Tempel: 4 Stufen (10/7.8/5.6/3.4 m, je 1.4 hoch), Treppe vorne, Saeulen oben
t = []
for k in range(4):
    w = 10.0 - k * 2.2
    t.append(box((w, w, 1.4), (0, 0, 0.7 + k * 1.4), [ST, STD, ST, STD][k], 0.08))
    t.append(box((w + 0.1, w + 0.1, 0.12), (0, 0, 1.36 + k * 1.4), STD))
for k in range(10):  # Treppe nach vorne (+Y)
    t.append(box((2.2, 0.55, 0.56 * (k + 1)), (0, 5.2 - k * 0.5, 0.28 * (k + 1)), ST if k % 2 else STD))
for x in (-1.2, 1.2):
    for y in (-1.2, 1.2):
        t.append(box((0.4, 0.4, 2.4), (x, y, 6.8), ST, 0.04))
t += [box((3.2, 3.2, 0.35), (0, 0, 8.15), STD, 0.04), box((2.4, 2.4, 0.5), (0, 0, 8.55), ST, 0.04, taper=(0.5, 0.5)),
      ico(0.8, (3.8, -3.6, 1.6), MOSS, 1), ico(0.6, (-3.0, 2.6, 3.0), MOSS, 1), ico(0.5, (2.2, 1.8, 4.4), MOSS, 1),
      box((0.4, 0.05, 0.6), (-2.4, 3.92, 2.1), RUNE), box((0.4, 0.05, 0.6), (2.4, 3.92, 2.1), RUNE)]
out["Tempel"] = join(t, "Tempel")
export(os.path.join(D, "..", "models", "extra.glb"))
for k, o in out.items():
    render_icon(os.path.join(D, "..", "icons", "x_" + k.lower() + ".png"), [o], 160, cam_dir=(1.0, 1.6, 0.9))
print("OK")
