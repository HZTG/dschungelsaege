# Update 55 Gluecks-Halle (Adrian: "mehr glueckspiel vieleicht ne glueckspiel halle mit automaten usw").
# Blender: z oben, Front (offene Seite) +Y. Godot dreht die Halle so, dass die Front zum Camp zeigt.
# Objekte: Halle (Gebaeude), Automat (Holz-Bandit, Ursprung am Boden), Hebel (Drehpunkt), Spieltisch, Schale (Kokos-Huetchen).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
WD = mat("WoodDark", (0.36, 0.2, 0.11)); WM = mat("WoodMid", (0.58, 0.37, 0.2)); WL = mat("WoodLight", (0.8, 0.58, 0.34))
CARPET = mat("Carpet", (0.45, 0.1, 0.16)); CARPET2 = mat("CarpetGold", (0.85, 0.62, 0.2))
WALL = mat("Tapete", (0.14, 0.32, 0.22)); GOLD = mat("Gold", (1.0, 0.76, 0.22), 0.9, 0.3)
ROOF = mat("RoofPurple", (0.36, 0.16, 0.42)); SIGN = mat("SignDark", (0.12, 0.06, 0.16))
RED = mat("Red", (0.86, 0.16, 0.14)); FELT = mat("Felt", (0.12, 0.48, 0.24)); BLACK = mat("Black", (0.05, 0.05, 0.07), 0.0, 0.4)
MET = mat("Metal", (0.7, 0.72, 0.76), 0.9, 0.25); KOKOS = mat("Kokos", (0.42, 0.26, 0.14)); KOKOSIN = mat("KokosInnen", (0.95, 0.92, 0.85))
LEAF = mat("Leaf", (0.25, 0.6, 0.2)); POT = mat("Pot", (0.75, 0.38, 0.2)); STONE = mat("Stone", (0.55, 0.54, 0.5))
NEONP = mat("NeonPink", (1.0, 0.4, 0.85), emit=(1.0, 0.25, 0.8)); NEONB = mat("NeonBlau", (0.4, 0.85, 1.0), emit=(0.2, 0.7, 1.0))

W, Dp, H = 16.0, 12.0, 5.0
o = [box((W + 0.6, Dp + 0.6, 0.12), (0, 0, 0.06), STONE),            # flacher Sockel (man laeuft drueber)
     box((W - 0.8, Dp - 1.0, 0.03), (0, -0.2, 0.13), CARPET)]
for y in (-4.0, 0.0, 4.0):                                             # goldene Teppich-Streifen
    o.append(box((W - 0.8, 0.12, 0.035), (0, y, 0.135), CARPET2))
o.append(box((1.6, Dp - 1.0, 0.035), (0, -0.2, 0.135), CARPET2))       # Mittelgang
o.append(box((1.3, Dp - 1.0, 0.04), (0, -0.2, 0.14), RED))
# Waende: hinten und Seiten, innen Tapete mit Goldstreifen
o += [box((W, 0.4, H), (0, -Dp / 2, H / 2), WD, 0.04),
      box((W - 0.8, 0.05, H - 0.4), (0, -Dp / 2 + 0.23, H / 2), WALL)]
for x in [k * 1.4 - 7.0 for k in range(11)]:
    o.append(box((0.06, 0.03, H - 0.5), (x, -Dp / 2 + 0.26, H / 2), GOLD))
for sx in (-1, 1):
    o += [box((0.4, Dp, H), (sx * W / 2, 0, H / 2), WD, 0.04),
          box((0.05, Dp - 0.8, H - 0.4), (sx * (W / 2 - 0.23), 0, H / 2), WALL)]
    for y in [k * 1.4 - 5.6 for k in range(9)]:
        o.append(box((0.03, 0.06, H - 0.5), (sx * (W / 2 - 0.26), y, H / 2), GOLD))
    o.append(box((0.5, 0.5, H + 0.3), (sx * W / 2, Dp / 2, (H + 0.3) / 2), WM, 0.05))   # Eckpfosten vorne
    o.append(box((0.5, 0.5, H + 0.3), (sx * 3.2, Dp / 2, (H + 0.3) / 2), WM, 0.05))     # Pfosten am Eingang
    o.append(box((W / 2 - 3.2, 0.3, 1.2), (sx * (W / 4 + 1.6), Dp / 2, 0.6), WM, 0.03)) # Bruestung links/rechts
    o.append(box((W / 2 - 3.0, 0.4, 0.1), (sx * (W / 4 + 1.6), Dp / 2, 1.25), GOLD))
    o.append(cyl(0.45, 0.6, (sx * 4.2, Dp / 2 + 1.0, 0.3), POT, 8, r2=0.35))              # Palmen-Toepfe
    for k in range(5):
        a = k * math.tau / 5
        o.append(box((1.4, 0.35, 0.06), (sx * 4.2 + math.cos(a) * 0.6, Dp / 2 + 1.0 + math.sin(a) * 0.6, 1.3 - 0.12),
                     LEAF, rot=(0, -0.5, a)))
    o.append(cyl(0.08, 1.0, (sx * 4.2, Dp / 2 + 1.0, 0.9), WM, 6))
# Dach: gestreiftes Tonnendach hinter der Schauwand, zwei Ecktürme mit Zwiebelhauben, Bogen-Eingang mit Lichterkranz
from bau_kit import *
STREIF = mat("TuchCreme", (0.93, 0.82, 0.62)); TUCHP = mat("TuchLila", (0.45, 0.18, 0.5)); BULB = mat("Lichterkette", (1.0, 0.85, 0.5), emit=(1.0, 0.7, 0.3))
o += [box((W + 0.8, Dp + 0.8, 0.35), (0, 0, H + 0.17), WD, 0.05), box((W + 1.0, Dp + 1.0, 0.12), (0, 0, H + 0.36), GOLD, 0.02)]
seg = 10
for i in range(seg):  # Tonne quer: Bahnen laufen von links nach rechts über das Haus
    w0, w1 = pi * i / seg, pi * (i + 1) / seg
    R, HO = W / 2 + 0.1, 3.3
    x0, z0, x1, z1 = -cos(w0) * R, sin(w0) * HO, -cos(w1) * R, sin(w1) * HO
    lang, wi = hypot(x1 - x0, z1 - z0), atan2(z1 - z0, x1 - x0)
    for k in range(6):
        y = -Dp / 2 + (k + 0.5) * (Dp - 0.6) / 6
        o.append(box((lang * 1.05, (Dp - 0.6) / 6, 0.2), ((x0 + x1) / 2, y, H + 0.35 + (z0 + z1) / 2), STREIF if k % 2 else TUCHP, rot=(0, -wi, 0)))
n = 14
rueck = [(-cos(pi * i / n) * (W / 2), sin(pi * i / n) * 3.2) for i in range(n + 1)]
o += [prism(rueck, 0.2, (0, -Dp / 2 + 0.1, H + 0.35), WD, plane='XZ'), prism(rueck, 0.2, (0, Dp / 2 - 0.6, H + 0.35), WD, plane='XZ')]
# Schauwand vorn hinter dem Schild, oben geschwungen
schau = [(-6.4, 0.0), (6.4, 0.0), (6.4, 2.6), (5.2, 3.0), (4.2, 3.9), (2.4, 4.5), (0.0, 4.75), (-2.4, 4.5), (-4.2, 3.9), (-5.2, 3.0), (-6.4, 2.6)]
o += [prism(schau, 0.3, (0, Dp / 2 + 0.2, H - 0.1), ROOF, plane='XZ')]
for (a0, a1) in zip(schau[2:], schau[3:]):
    l0 = hypot(a1[0] - a0[0], a1[1] - a0[1])
    o.append(box((l0 + 0.1, 0.46, 0.2), ((a0[0] + a1[0]) / 2, Dp / 2 + 0.2, H - 0.1 + (a0[1] + a1[1]) / 2), GOLD, 0.03, rot=(0, -atan2(a1[1] - a0[1], a1[0] - a0[0]), 0)))
    for t in (0.25, 0.75):
        o.append(ico(0.12, (a0[0] + (a1[0] - a0[0]) * t, Dp / 2 + 0.46, H - 0.1 + a0[1] + (a1[1] - a0[1]) * t), BULB))
stern = [(cos(pi / 2 + k * pi / 5) * (0.62 if k % 2 == 0 else 0.27), sin(pi / 2 + k * pi / 5) * (0.62 if k % 2 == 0 else 0.27)) for k in range(10)]
o += [prism(stern, 0.26, (0, Dp / 2 + 0.3, H + 4.15), GOLD, plane='XZ')]
o += [box((10.9, 0.35, 2.1), (0, Dp / 2 + 0.6, H + 2.0), SIGN, 0.06),   # Schild (Text + Lampen kommen aus Godot)
      box((11.3, 0.25, 0.14), (0, Dp / 2 + 0.6, H + 3.1), GOLD), box((11.3, 0.25, 0.14), (0, Dp / 2 + 0.6, H + 0.9), GOLD),
      box((0.14, 0.25, 2.3), (-5.6, Dp / 2 + 0.6, H + 2.0), GOLD), box((0.14, 0.25, 2.3), (5.6, Dp / 2 + 0.6, H + 2.0), GOLD)]
# Ecktürme
for s in (-1, 1):
    x, y = s * (W / 2 - 0.25), Dp / 2 - 0.1
    o += [cyl(0.95, H + 2.4, (x, y, (H + 2.4) / 2), ROOF, 8), cyl(1.1, 0.5, (x, y, 0.25), STONE, 8), cyl(1.12, 0.22, (x, y, H + 0.3), GOLD, 8), cyl(1.12, 0.22, (x, y, H + 2.3), GOLD, 8),
          cyl(1.0, 0.7, (x, y, H + 2.75), RED, 8, r2=1.3), cyl(1.3, 0.8, (x, y, H + 3.5), RED, 8, r2=0.85), cyl(0.85, 0.7, (x, y, H + 4.25), RED, 8, r2=0.25), cyl(0.25, 0.7, (x, y, H + 4.9), GOLD, 8, r2=0.03), ico(0.16, (x, y, H + 5.3), BULB)]
    for k in range(8):
        w = (k + 0.5) * pi / 4
        o.append(box((0.1, 0.42, 1.1), (x + cos(w) * 0.9, y + sin(w) * 0.9, H + 1.3), BULB if k % 2 else GOLD, 0.02, rot=(0, 0, w)))
        o.append(ico(0.09, (x + cos(w) * 1.13, y + sin(w) * 1.13, H + 2.32), BULB))
# Außenwände: lila Felder mit Goldleisten und leuchtenden Rauten
for s in (-1, 1):
    x = s * (W / 2 + 0.21)
    o += [box((0.06, Dp - 1.2, 0.5), (x, -0.3, 0.35), STONE), box((0.1, Dp - 1.2, 0.12), (x, -0.3, 4.35), GOLD), box((0.1, Dp - 1.2, 0.12), (x, -0.3, 0.7), GOLD)]
    for k in range(4):
        y = -4.6 + k * 2.75
        o += [box((0.06, 2.2, 3.2), (x, y, 2.5), ROOF), box((0.12, 0.85, 0.85), (x + s * 0.02, y, 2.6), GOLD, 0.02, rot=(pi / 4, 0, 0)), box((0.16, 0.6, 0.6), (x + s * 0.02, y, 2.6), BULB, 0.02, rot=(pi / 4, 0, 0))]
# Eingangsbogen: Stützen, dann der Bogen über dem Eingang mit Lampenkranz
o += [box((0.45, 0.4, 1.95), (-2.975, Dp / 2 + 0.15, 0.97), GOLD, 0.03), box((0.45, 0.4, 1.95), (2.975, Dp / 2 + 0.15, 0.97), GOLD, 0.03),
      box((W - 1.2, 0.3, 0.8), (0, Dp / 2 + 0.05, H - 0.3), WD, 0.03), bogen(2.75, 3.2, 0.4, (0, Dp / 2 + 0.15, 1.9), GOLD, 12)]
for k in range(13):
    w = pi * k / 12
    o.append(ico(0.1, (cos(w) * 2.97, Dp / 2 + 0.4, 1.9 + sin(w) * 2.97), BULB))
for s in (-1, 1):  # gestreifte Markisen über den Seitenfenstern
    for k in range(6):
        o.append(box((0.62, 1.3, 0.1), (s * (3.75 + k * 0.62), Dp / 2 + 0.55, 3.75), STREIF if k % 2 else RED, 0.02, rot=(-0.5, 0, 0)))
# Neon-Roehren innen unter der Decke
o += [box((W - 1.4, 0.08, 0.08), (0, -Dp / 2 + 0.35, H - 0.45), NEONP), box((0.08, Dp - 1.4, 0.08), (-W / 2 + 0.35, 0, H - 0.45), NEONB),
      box((0.08, Dp - 1.4, 0.08), (W / 2 - 0.35, 0, H - 0.45), NEONB)]
# Jackpot-Tafel hinten in der Mitte (Zahl kommt aus Godot)
o += [box((4.0, 0.2, 1.3), (-3.2, -Dp / 2 + 0.35, 3.75), SIGN, 0.04), box((4.2, 0.15, 0.1), (-3.2, -Dp / 2 + 0.38, 4.42), GOLD),
      box((4.2, 0.15, 0.1), (-3.2, -Dp / 2 + 0.38, 3.08), GOLD)]
halle = join(o, "Halle")

# --- Holz-Bandit: Kasten mit Kuppel, Bildschirm-Fenster (Walzen kommen aus Godot), Muenzschacht
a = [box((1.3, 0.95, 1.15), (0, 0, 0.58), RED, 0.05),
     box((1.2, 0.8, 0.9), (0, -0.05, 1.6), RED, 0.05, taper=(1.0, 0.85)),
     box((1.36, 1.0, 0.1), (0, 0, 1.17), GOLD, 0.02),
     box((1.0, 0.06, 0.62), (0, 0.36, 1.55), BLACK),
     box((1.12, 0.05, 0.1), (0, 0.36, 1.9), GOLD), box((1.12, 0.05, 0.1), (0, 0.36, 1.2), GOLD),
     box((1.3, 0.75, 0.32), (0, -0.05, 2.18), GOLD, 0.06),
     cyl(0.3, 0.32, (0, -0.05, 2.5), RED, 10, r2=0.12),
     ico(0.13, (0, -0.05, 2.72), NEONP),
     box((0.7, 0.3, 0.12), (0, 0.55, 1.05), MET, 0.03),            # Ablage
     box((0.6, 0.12, 0.25), (0, 0.48, 0.4), BLACK),                # Muenzausgabe
     box((0.16, 0.04, 0.22), (0.35, 0.49, 0.85), GOLD)]
for x in (-0.3, 0.0, 0.3):
    a.append(box((0.18, 0.12, 0.07), (x, 0.62, 1.13), NEONB if x != 0.0 else NEONP))
automat = join(a, "Automat")
hebel = join([cyl(0.05, 0.9, (0, 0, 0.45), MET, 6), ico(0.12, (0, 0, 0.95), RED), cyl(0.1, 0.12, (0, 0, 0.0), MET, 8, rot=(0, math.pi / 2, 0))], "Hebel")

# --- Spieltisch: gruener Filz mit Goldrand, schwere Beine
t = [box((2.6, 1.5, 0.12), (0, 0, 1.0), WD, 0.04), box((2.4, 1.3, 0.04), (0, 0, 1.075), FELT), box((2.7, 1.6, 0.06), (0, 0, 0.92), GOLD)]
for sx in (-1, 1):
    for sy in (-1, 1):
        t.append(box((0.16, 0.16, 0.92), (sx * 1.1, sy * 0.55, 0.46), WM, 0.03))
t.append(box((2.2, 0.08, 0.5), (0, -0.55, 0.6), WM))
tisch = join(t, "Spieltisch")
schale = join([cyl(0.24, 0.22, (0, 0, 0.11), KOKOS, 10, r2=0.13), cyl(0.13, 0.02, (0, 0, 0.225), KOKOS, 10),
               cyl(0.235, 0.02, (0, 0, 0.005), KOKOSIN, 10)], "Schale")

export(os.path.join(M, "halle.glb"), [halle, automat, hebel, tisch, schale])
for x in (automat, hebel, tisch, schale):
    x.hide_set(True); x.hide_render = True
render_icon(os.path.join(I, "st_halle.png"), [halle], 128, cam_dir=(1.0, 1.7, 0.9))
halle.hide_set(True); halle.hide_render = True

automat.hide_set(False); automat.hide_render = False
render_icon(os.path.join(I, "automat.png"), [automat], 128, cam_dir=(1.0, 1.6, 0.7))
