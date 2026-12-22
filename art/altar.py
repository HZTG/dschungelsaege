# Update 56 Ur-Altar neu (Adrian: "ur altar vieleicht auch anschauen ... seele geben"): runde Ruinen-Plattform mit Runenring,
# sechs geschwungene Steinhauer mit Goldspitzen, Wurzel-Sockel, zwei Feuerschalen. Schwebendes goldenes Saegeblatt und Runensteine extra.
# Blender: z oben, Front +Y. Godot (x,y,z) = Blender (x,-z,y)... genauer: Godot z = -Blender y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from wild_kit import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
ST = mat("TempleStone", (0.74, 0.62, 0.46)); STD = mat("TempleStoneDark", (0.50, 0.36, 0.30)); STL = mat("HornHell", (0.94, 0.84, 0.64))
MOSS = mat("Moss", (0.33, 0.58, 0.24)); VINE = mat("Vine", (0.22, 0.48, 0.2)); FLOW = mat("Blume", (0.95, 0.45, 0.6))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.25, 0.45); GOLDD = mat("GoldDark", (0.75, 0.52, 0.15), 0.25, 0.45)
RUNE = mat("RuneGold", (1.0, 0.8, 0.3), emit=(0.42, 0.27, 0.04)); GLUT = mat("Glut", (1.0, 0.45, 0.1), emit=(0.42, 0.15, 0.02))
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
    a.append(rohr([pol(0.6, an, 1.7), pol(0.98, an + 0.05, 1.25), pol(1.35, an + 0.15, 0.95), pol(1.85, an + 0.3, 0.86)], [0.2, 0.19, 0.14, 0.03], ROOT, 6))
for k in range(4):                                   # Runen am Sockel
    an = k * TAU / 4 + TAU / 8
    a.append(box((0.08, 0.22, 0.42), (math.cos(an) * 0.86, math.sin(an) * 0.86, 1.6), RUNE, rot=(0, 0, an)))
# Update 149: statt eckiger Saeulen sechs geschwungene Steinhauer, die wie eine Krone das Goldblatt umgreifen (Fuss r 3.0, Spitze r 2.45)
hs = [4.9, 4.4, 3.5, 3.5, 4.4, 4.9]
rs = random.Random(5)
for k in range(6):
    an = k * TAU / 6 + TAU / 12 - math.pi / 2       # Luecke vorne (+Y) zwischen zwei Hauern
    h = hs[k]
    p = [pol(r, an, 0.5 + h * t) for r, t in ((2.95, 0.0), (3.28, 0.18), (3.42, 0.42), (3.3, 0.66), (2.95, 0.86), (2.45, 1.0))]
    a += [rohr(p, [0.42, 0.4, 0.34, 0.27, 0.18, 0.1], STL, 8), dreh([(0.62, 0.42), (0.58, 0.72), (0.42, 0.86)], STD, 9, pol(2.98, an))]
    a.append(rohr([p[3].lerp(p[4], 0.55), p[4], p[4].lerp(p[5], 0.6), p[5] - pol(0.2, an, -0.12)], [0.235, 0.21, 0.16, 0.01], GOLD, 8))  # goldene Spitze
    for t_, r_ in ((1, 0.43), (2, 0.38)):
        d_ = (p[t_ + 1] - p[t_ - 1]).normalized(); a.append(rohr([p[t_] - d_ * 0.08, p[t_] + d_ * 0.08], r_, GOLDD, 8))
    for t_ in (1.5, 2.5):                                # Leucht-Runen innen
        q = p[int(t_)].lerp(p[int(t_) + 1], 0.5) - pol(0.31 if t_ < 2 else 0.27, an)
        a += [box((0.05, 0.1, 0.42), q, RUNE, rot=(0, 0, an)), box((0.05, 0.28, 0.08), q, RUNE, rot=(0, 0, an))]
    a += [ico(0.3, pol(3.1, an + 0.12, 0.72), MOSS, 1, (1.3, 1.1, 0.5))]
    if k % 2:                                            # Ranke schlingt sich hoch
        a.append(rohr([p[0].lerp(p[3], i / 14) + (pol(1, an + i * 0.9) * (0.44 - 0.009 * i)) for i in range(15)], 0.05, VINE, 4))
        for i in range(4):
            a.append(ico(0.09, p[1].lerp(p[3], i / 3) + pol(0.42, an + i * 1.7), FLOW, 1))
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
