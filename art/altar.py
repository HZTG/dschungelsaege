# Update 56 Ur-Altar neu (Adrian: "ur altar vieleicht auch anschauen ... seele geben"): runde Ruinen-Plattform mit Runenring,
# sechs alte Saeulen (zwei umgestuerzt), Wurzel-Sockel, zwei Feuerschalen. Schwebendes goldenes Saegeblatt und Runensteine extra.
# Blender: z oben, Front +Y. Godot (x,y,z) = Blender (x,-z,y)... genauer: Godot z = -Blender y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
ST = mat("TempleStone", (0.6, 0.58, 0.52)); STD = mat("TempleStoneDark", (0.44, 0.43, 0.4)); STL = mat("StoneLight", (0.72, 0.7, 0.63))
MOSS = mat("Moss", (0.33, 0.58, 0.24)); VINE = mat("Vine", (0.22, 0.48, 0.2)); FLOW = mat("Blume", (0.95, 0.45, 0.6))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.85, 0.3); GOLDD = mat("GoldDark", (0.75, 0.52, 0.15), 0.85, 0.35)
RUNE = mat("RuneGold", (1.0, 0.8, 0.3), emit=(1.0, 0.65, 0.1)); GLUT = mat("Glut", (1.0, 0.45, 0.1), emit=(1.0, 0.35, 0.05))
ROOT = mat("Root", (0.42, 0.3, 0.2))

TAU = math.tau
a = [cyl(4.4, 0.3, (0, 0, 0.15), STD, 16, bevel=0.04), cyl(3.5, 0.28, (0, 0, 0.44), ST, 16, bevel=0.04),
     cyl(2.2, 0.26, (0, 0, 0.71), STL, 12, bevel=0.03)]
for k in range(16):                                  # Runenring auf der unteren Stufe
    an = k * TAU / 16
    a.append(box((0.32, 0.12, 0.03), (math.cos(an) * 3.95, math.sin(an) * 3.95, 0.31), RUNE, rot=(0, 0, an + math.pi / 2)))
a += [box((1.8, 0.5, 0.15), (0, 4.65, 0.08), STD), box((1.6, 0.45, 0.14), (0, 3.7, 0.37), ST)]  # Stufen vorne
# Sockel: Steinstumpf mit Wurzeln, goldener Ring, Schale oben
a += [cyl(0.95, 1.5, (0, 0, 1.55), ST, 8, r2=0.72, bevel=0.03), cyl(1.15, 0.22, (0, 0, 2.4), STL, 8, bevel=0.03),
      cyl(1.0, 0.08, (0, 0, 2.53), GOLD, 16), cyl(0.85, 0.06, (0, 0, 2.56), RUNE, 16)]
for k in range(5):
    an = k * TAU / 5 + 0.3
    a.append(box((1.2, 0.32, 0.3), (math.cos(an) * 1.05, math.sin(an) * 1.05, 0.95), ROOT, 0.04, rot=(0, -0.45, an)))
for k in range(4):                                   # Runen am Sockel
    an = k * TAU / 4 + TAU / 8
    a.append(box((0.08, 0.22, 0.42), (math.cos(an) * 0.86, math.sin(an) * 0.86, 1.6), RUNE, rot=(0, 0, an)))
# Saeulen im Kreis (r 3.0), hinten hoch, vorne niedrig/umgestuerzt
hs = [4.4, 3.4, 2.2, 1.0, 2.6, 3.8]
for k in range(6):
    an = k * TAU / 6 + TAU / 12 - math.pi / 2       # Luecke vorne (+Y) zwischen zwei Saeulen
    x, y = math.cos(an) * 3.0, math.sin(an) * 3.0
    h = hs[k]
    a += [box((0.75, 0.75, 0.25), (x, y, 0.7), STD, 0.03), box((0.52, 0.52, h), (x, y, 0.58 + h / 2), ST, 0.05, rot=(0, 0, an)),
          box((0.12, 0.04, h * 0.5), (x - math.cos(an) * 0.27, y - math.sin(an) * 0.27, 0.58 + h * 0.5), RUNE, rot=(0, 0, an + math.pi / 2))]
    if h > 2.5:
        a += [box((0.72, 0.72, 0.22), (x, y, 0.58 + h + 0.1), STL, 0.03), ico(0.28, (x + 0.15, y, 0.58 + h + 0.25), MOSS, 1, (1.3, 1.1, 0.6))]
        for v in range(3):                           # Ranken
            a.append(box((0.06, 0.06, h * (0.35 + 0.15 * v)), (x + math.cos(an + v) * 0.28, y + math.sin(an + v) * 0.28, 0.58 + h - h * (0.17 + 0.07 * v)), VINE))
        a.append(ico(0.07, (x + math.cos(an + 1) * 0.3, y + math.sin(an + 1) * 0.3, 0.58 + h * 0.6), FLOW))
    else:                                            # abgebrochen: Bruchstueck liegt daneben
        a.append(box((0.5, 0.5, 1.4), (x + math.cos(an) * 1.0, y + math.sin(an) * 1.0, 0.35), ST, 0.05, rot=(math.pi / 2, 0, an + 0.4)))
        a.append(ico(0.3, (x, y, 0.58 + h), STD, 1, (1.0, 1.0, 0.5)))
# Feuerschalen vorne links/rechts
for sx in (-1, 1):
    x, y = sx * 2.0, 2.6
    a += [cyl(0.18, 0.9, (x, y, 0.9), STD, 6), cyl(0.5, 0.3, (x, y, 1.45), GOLDD, 8, r2=0.32), cyl(0.4, 0.05, (x, y, 1.6), GLUT, 8)]
altar = join(a, "UrAltar")

# Schwebendes Saegeblatt (Achse = Blender Y = Godot Z, Ursprung in der Mitte)
b = [cyl(1.15, 0.1, (0, 0, 0), GOLD, 24, rot=(math.pi / 2, 0, 0)), cyl(0.8, 0.12, (0, 0, 0), GOLDD, 24, rot=(math.pi / 2, 0, 0)),
     cyl(0.32, 0.2, (0, 0, 0), STD, 8, rot=(math.pi / 2, 0, 0)), cyl(0.2, 0.24, (0, 0, 0), RUNE, 8, rot=(math.pi / 2, 0, 0))]
for k in range(18):
    an = k * TAU / 18
    r = 1.22
    b.append(box((0.26, 0.09, 0.24), (math.cos(an) * r, 0, math.sin(an) * r), GOLD, rot=(0, -an + 0.5, 0)))
for k in range(6):                                   # Loecher / Runen im Blatt
    an = k * TAU / 6
    b.append(box((0.12, 0.14, 0.12), (math.cos(an) * 0.58, 0, math.sin(an) * 0.58), RUNE, rot=(0, -an, 0)))
blatt = join(b, "UrBlatt")
rune = join([box((0.34, 0.16, 0.5), (0, 0, 0), STL, 0.04), box((0.14, 0.03, 0.3), (0, 0.085, 0.02), RUNE), box((0.24, 0.03, 0.06), (0, 0.085, 0.1), RUNE)], "UrRune")

export(os.path.join(M, "altar.glb"), [altar, blatt, rune])
blatt.location = (0, 0, 3.6); bpy.context.view_layer.update()
render_icon(os.path.join(I, "x_altar.png"), [altar, blatt], 128, cam_dir=(1.1, 1.7, 0.9))
blatt.location = (0, 0, 0); bpy.context.view_layer.update()
render_icon(os.path.join(I, "ur_blatt.png"), [blatt], 128, cam_dir=(0.08, 1.0, 0.12))
