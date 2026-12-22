# v19 Schreinerei (Moebel bauen + Auftragsbrett) und die Moebel selbst als Icons. Blender: z oben, Front +Y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
WD = mat("WoodDark", (0.42, 0.26, 0.14)); WL = mat("WoodLight", (0.78, 0.56, 0.33)); WM = mat("WoodMid", (0.6, 0.4, 0.22))
ROOF = mat("RoofRed", (0.7, 0.22, 0.16)); MET = mat("Metal", (0.55, 0.57, 0.6), 0.8, 0.35); ST = mat("Stone", (0.55, 0.55, 0.52))
PAPER = mat("Paper", (0.93, 0.86, 0.68)); RED = mat("Red", (0.85, 0.2, 0.15)); GOLD = mat("Gold", (1.0, 0.75, 0.2), 0.9, 0.3)
BLUE = mat("Blue", (0.25, 0.45, 0.85)); COAL = mat("Coal", (0.1, 0.1, 0.11), 0.0, 0.9); SACK = mat("Sack", (0.7, 0.58, 0.38))
GLOW = mat("Glow", (1.0, 0.45, 0.1), emit=(1.0, 0.35, 0.05))

# --- Station: offene Werkstatt aus hellem Holz: steiles, schiefes Schindeldach (Giebel nach vorn), Rundholz-Pfosten,
# große Säge im Giebel, Holzlager-Anbau links. Innen Hobelbank, Sägebock, Bretterstapel, rechts außen das Auftragsbrett.
from bau_kit import *
RL = mat("RoofHoney", (0.86, 0.62, 0.32)); RLD = mat("RoofHoneyDark", (0.68, 0.44, 0.2)); BARKM = mat("BarkLog", (0.45, 0.29, 0.17)); STIRN = mat("StirnholzEnd", (0.88, 0.7, 0.44))
LAMPE = mat("LampGlow", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3)); TUERKIS = mat("WoodTeal", (0.18, 0.5, 0.52))
o = [box((6.4, 4.6, 0.35), (0, 0, 0.17), ST, 0.05), box((5.7, 4.2, 0.06), (0, 0, 0.37), WL)]
rnd = random.Random(3)
for i in range(8):  # senkrechte Bretter, oben ungleich lang
    x = -2.5 + i * 0.72
    o.append(box((0.73, 0.2, 3.3), (x, -2.0, 1.95), (WM, WL, WM, WD)[i % 4], 0.03))
for sx in (-1, 1):
    for i in range(6):
        o.append(box((0.2, 0.71, 3.1), (sx * 2.85, -1.7 + i * 0.7, 1.85), (WM, WL, WM)[i % 3], 0.03))
    o += [cyl(0.22, 3.6, (sx * 2.85, 2.1, 1.9), BARKM, 7, r2=0.18), cyl(0.3, 0.3, (sx * 2.85, 2.1, 0.35), ST, 7),
          box((0.16, 0.16, 1.5), (sx * 2.3, 2.1, 3.05), WD, rot=(0, -sx * 0.8, 0))]
    o.append(cyl(0.17, 4.7, (sx * 2.85, 0.05, 3.55), BARKM, 7, rot=(pi / 2, 0, 0)))  # Pfetten
o.append(cyl(0.19, 6.2, (0, 2.1, 3.55), BARKM, 7, rot=(0, pi / 2, 0)))
for s in (-1, 1):
    o.append(cyl(0.17, 0.04, (s * 3.12, 2.1, 3.55), STIRN, 7, rot=(0, pi / 2, 0)))
PROF = [(3.5, 3.5), (2.35, 4.5), (0.0, 6.95)]
o += stell(dach(5.1, PROF, RL, RLD, WD, 0.15, 0.6, 8), (0, 0.05, 0), pi / 2)
o += stell([giebel(PROF, 0, WM, 0.14, 3.55, 0.75)], (0, -1.95, 0), pi / 2)
o += stell([giebel([(2.2, 4.6), (0.0, 6.65)], 0, WL, 0.12, 3.75, 0.3)], (0, 2.0, 0), pi / 2)
for x in (-1.2, -0.6, 0, 0.6, 1.2):
    o.append(box((0.05, 0.05, 2.3 - abs(x) * 1.0), (x, 2.08, 4.9 - abs(x) * 0.5), WM))
# Zugsäge quer im Giebel: gezahntes Blatt mit zwei Griffen
za = [(-1.35, 0.32), (1.35, 0.32)] + [q for i in range(12) for q in ((1.35 - i * 0.225, 0.0), (1.24 - i * 0.225, -0.2))] + [(-1.35, 0.0)]
o += [prism(za, 0.07, (0, 2.2, 4.35), MET, plane="XZ")]
for s in (-1, 1):
    o.append(cyl(0.09, 0.75, (s * 1.45, 2.2, 4.45), TUERKIS, 6))
# Anbau links: stehende Bretter und Rundholz unter Pultdach
o += [box((0.9, 3.4, 0.14), (-3.05, -0.35, 2.75), RLD, 0.03, rot=(0, -0.5, 0)), box((0.9, 3.4, 0.12), (-3.0, -0.35, 2.68), WD, rot=(0, -0.5, 0))]
for i in range(6):
    o.append(box((0.12, 0.34, 1.9 + (i * 7 % 4) * 0.13), (-3.08, -1.6 + i * 0.42, 1.25), (WL, WM, RL)[i % 3], 0.02, rot=(0, 0.08, 0)))
# Türkis gerahmte Laternen am Eingang
o += laterne(-2.85, 2.28, 2.55, MET, LAMPE, 0.35) + laterne(2.85, 2.28, 2.55, MET, LAMPE, 0.35)
# Hobelbank mit Schraubstock
o += [box((3.0, 1.0, 0.18), (-0.6, -1.0, 1.0), WL, 0.03)]
for x in (-1.9, 0.7):
    for y in (-1.35, -0.65):
        o.append(box((0.16, 0.16, 0.95), (x, y, 0.5), WD))
o += [box((0.35, 0.25, 0.3), (0.95, -0.55, 1.1), MET, 0.02), cyl(0.04, 0.6, (0.95, -0.25, 1.1), MET, 6, rot=(math.pi / 2, 0, 0))]
# Saege an der Wand, Hammer
o += [prism([(0, 0), (1.4, 0), (1.4, 0.35)], 0.03, (-2.2, -1.78, 2.5), MET, plane='XZ'), box((0.3, 0.06, 0.4), (-2.35, -1.76, 2.6), WD)]
o += [box((0.08, 0.08, 0.6), (1.8, -1.75, 2.4), WD), box((0.3, 0.1, 0.12), (1.8, -1.72, 2.72), MET)]
# Saegebock + Brett
for x in (1.6, 2.4):
    o.append(box((0.12, 0.9, 0.12), (x, 0.9, 0.7), WD, rot=(0, 0, 0)))
    o.append(box((0.1, 0.1, 0.8), (x, 0.55, 0.4), WD, rot=(0.4, 0, 0)))
    o.append(box((0.1, 0.1, 0.8), (x, 1.25, 0.4), WD, rot=(-0.4, 0, 0)))
o.append(box((1.6, 0.35, 0.06), (2.0, 0.9, 0.82), WL))
# Bretterstapel links vorne
for k in range(5):
    o.append(box((2.0, 0.42, 0.1), (-2.0, 1.2 + (k % 2) * 0.04, 0.4 + k * 0.11), WL if k % 2 else WM, 0.01))
# Fertiger Stuhl vor der Tuer
o += [box((0.6, 0.6, 0.08), (0.4, 1.6, 0.55), WL, 0.02), box((0.6, 0.08, 0.6), (0.4, 1.32, 0.88), WL, 0.02)]
for dx in (-0.25, 0.25):
    for dy in (-0.25, 0.25):
        o.append(box((0.07, 0.07, 0.52), (0.4 + dx, 1.6 + dy, 0.27), WD))
# Auftragsbrett an der rechten Wand aussen (mit Zetteln)
o += [box((0.12, 1.8, 1.2), (3.1, 0.6, 2.0), WD, 0.03)]
for (y, z, c) in ((0.15, 2.2, PAPER), (0.65, 2.25, PAPER), (1.1, 2.15, PAPER), (0.4, 1.7, PAPER), (0.95, 1.7, RED)):
    o.append(box((0.03, 0.38, 0.42), (3.18, y, z), c))
# Schild ueber dem Eingang
o += [box((2.4, 0.12, 0.6), (0, 2.42, 3.2), WL, 0.03), box((2.6, 0.08, 0.76), (0, 2.38, 3.2), TUERKIS, 0.03), box((1.1, 0.06, 0.12), (0, 2.5, 3.2), WD), box((0.16, 0.06, 0.34), (-0.45, 2.5, 3.2), MET)]
st = join(o, "Schreinerei")
export(os.path.join(M, "schreinerei.glb"), [st])
render_icon(os.path.join(I, "st_schreinerei.png"), [st], 128, cam_dir=(1.3, 1.6, 0.9))
st.hide_set(True); st.hide_render = True

# --- Moebel (je ein Objekt, fuer Icons und spaeter als Deko)
def legs(cx, cy, w, d, h, m, r=0.06):
    return [box((r, r, h), (cx + sx * w / 2, cy + sy * d / 2, h / 2), m) for sx in (-1, 1) for sy in (-1, 1)]

items = {}
items["stuhl"] = join([box((0.9, 0.9, 0.1), (0, 0, 0.9), WL, 0.02), box((0.9, 0.1, 0.9), (0, -0.42, 1.4), WL, 0.02),
                       box((0.7, 0.06, 0.12), (0, -0.4, 1.6), WM)] + legs(0, 0, 0.75, 0.75, 0.9, WD), "Stuhl")
items["tisch"] = join([box((1.8, 1.1, 0.12), (0, 0, 1.0), WL, 0.03), box((1.6, 0.9, 0.12), (0, 0, 0.85), WM)] + legs(0, 0, 1.55, 0.85, 1.0, WD, 0.1), "Tisch")
items["schrank"] = join([box((1.2, 0.7, 2.0), (0, 0, 1.05), WM, 0.04), box((0.56, 0.06, 1.7), (-0.29, 0.36, 1.1), WL, 0.02),
                         box((0.56, 0.06, 1.7), (0.29, 0.36, 1.1), WL, 0.02), ico(0.05, (-0.06, 0.41, 1.1), GOLD), ico(0.05, (0.06, 0.41, 1.1), GOLD),
                         box((1.3, 0.8, 0.1), (0, 0, 2.1), WD, 0.02)], "Schrank")
pf = [box((1.2, 0.45, 0.5), (0, 0, 1.0), WL, 0.08), box((0.35, 0.35, 0.7), (0.65, 0, 1.4), WL, 0.05, rot=(0, -0.4, 0)),
      box((0.55, 0.32, 0.3), (0.9, 0, 1.75), WL, 0.05), box((0.1, 0.36, 0.25), (0.45, 0, 1.5), RED), ico(0.05, (1.0, 0.17, 1.82), COAL),
      box((0.5, 0.48, 0.08), (-0.05, 0, 1.28), RED, 0.02)]
for x in (-0.45, 0.45):
    pf += [box((0.1, 0.1, 0.6), (x, -0.15, 0.55), WM), box((0.1, 0.1, 0.6), (x, 0.15, 0.55), WM)]
pf += [prism([(-1.2, 0.15), (0, 0), (1.2, 0.15), (1.2, 0.25), (0, 0.1), (-1.2, 0.25)], 0.1, (0, 0.2, 0.0), WD, plane='XZ'),
       prism([(-1.2, 0.15), (0, 0), (1.2, 0.15), (1.2, 0.25), (0, 0.1), (-1.2, 0.25)], 0.1, (0, -0.2, 0.0), WD, plane='XZ')]
items["pferd"] = join(pf, "Pferd")
items["boot"] = join([prism([(-1.6, 0.6), (-1.2, 0.0), (1.2, 0.0), (1.7, 0.7), (1.4, 0.7), (1.0, 0.15), (-1.0, 0.15), (-1.3, 0.6)], 1.0, (0, 0, 0), WM, plane='XZ'),
                      box((2.6, 1.0, 0.1), (0, 0, 0.12), WL), box((0.3, 0.9, 0.08), (0, 0, 0.45), WD),
                      box((0.06, 0.06, 1.8), (0.3, 0, 1.2), WD), prism([(0, 0), (0, 1.3), (0.9, 0.1)], 0.03, (0.35, 0, 0.5), PAPER, plane='XZ')], "Boot")
items["thron"] = join([box((1.2, 1.0, 0.3), (0, 0, 0.6), RED, 0.05), box((1.4, 1.1, 0.5), (0, 0, 0.25), GOLD, 0.04),
                       box((1.3, 0.25, 2.0), (0, -0.5, 1.5), GOLD, 0.05), box((1.0, 0.1, 1.5), (0, -0.37, 1.5), RED, 0.03),
                       box((0.2, 1.0, 0.5), (-0.65, 0, 1.0), GOLD, 0.04), box((0.2, 1.0, 0.5), (0.65, 0, 1.0), GOLD, 0.04),
                       ico(0.14, (-0.55, -0.5, 2.6), BLUE), ico(0.14, (0.55, -0.5, 2.6), BLUE), ico(0.18, (0, -0.5, 2.65), RED)], "Thron")
items["kohle"] = join([cyl(0.5, 0.9, (0, 0, 0.45), SACK, 8, r2=0.38), cyl(0.38, 0.12, (0, 0, 0.92), SACK, 8)] +
                      [ico(0.17, (math.cos(a) * 0.2, math.sin(a) * 0.2, 1.05 + (k % 2) * 0.08), COAL, 0) for k, a in enumerate([0, 1.3, 2.6, 3.9, 5.2])] +
                      [ico(0.08, (0.05, 0.1, 1.22), GLOW, 0)], "Kohle")
items["karte"] = join([box((1.4, 1.0, 0.03), (0, 0, 0.02), PAPER), cyl(0.07, 1.0, (-0.7, 0, 0.07), PAPER, 8, rot=(math.pi / 2, 0, 0)),
                       cyl(0.07, 1.0, (0.7, 0, 0.07), PAPER, 8, rot=(math.pi / 2, 0, 0)),
                       box((0.25, 0.05, 0.02), (0.25, 0.15, 0.045), RED, rot=(0, 0, 0.8)), box((0.25, 0.05, 0.02), (0.25, 0.15, 0.045), RED, rot=(0, 0, -0.8))] +
                      [box((0.08, 0.05, 0.02), (-0.45 + k * 0.14, -0.2 + math.sin(k) * 0.12, 0.045), mat("Ink", (0.3, 0.2, 0.12))) for k in range(5)], "Karte")
export(os.path.join(M, "moebel.glb"), list(items.values()))
for k, ob in items.items():
    render_icon(os.path.join(I, "item_%s.png" % k), [ob], 128, cam_dir=(1.2, 1.5, 0.9))
