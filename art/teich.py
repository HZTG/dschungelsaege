# Angelteich mit Steg, Steinen, Schilf, Seerosen. Blender: z oben, Steg zeigt nach -Y (Godot +Z = Richtung Camp-Mitte).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from spass_kit import *
reset()
random.seed(7)
D = os.path.dirname(__file__)
WATER = mat("Water", (0.2, 0.55, 0.75), 0.0, 0.15); DEEP = mat("WaterDeep", (0.12, 0.38, 0.6), 0.0, 0.15)
ST = mat("Stone", (0.55, 0.55, 0.52)); STD = mat("StoneDark", (0.42, 0.42, 0.4)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WL = mat("WoodLight", (0.74, 0.52, 0.31))
REED = mat("Reed", (0.35, 0.6, 0.25)); CAT = mat("Cattail", (0.45, 0.28, 0.15)); LILY = mat("Lily", (0.3, 0.7, 0.3)); PINK = mat("Blossom", (1.0, 0.55, 0.75))
ROD = mat("Rod", (0.3, 0.2, 0.1)); RED = mat("Bobber", (0.95, 0.2, 0.15)); WHITE = mat("White2", (0.95, 0.95, 0.95))
GRASS = mat("LeafMoos", (0.4, 0.62, 0.26)); FI = mat("Fisch", (1.0, 0.5, 0.12)); FI2 = mat("Fisch2", (1.0, 0.82, 0.5)); FLO = mat("Fisch3", (0.95, 0.28, 0.12)); EYE = mat("Eye", (0.05, 0.05, 0.05)); BLAU = mat("WoodBlau", (0.16, 0.5, 0.68))
SEIL = mat("Rope", (0.8, 0.68, 0.45)); PFAD = mat("Papier", (0.98, 0.9, 0.7)); EIMER = mat("Bucket", (0.5, 0.52, 0.56), 0.6, 0.4)
t = [cyl(4.2, 0.12, (0, 0, 0.06), WATER, 24), cyl(2.4, 0.13, (0.3, 0.4, 0.07), DEEP, 18)]
for k in range(22):  # Steinrand: runde, flach gedrückte Kiesel in drei Größen
    a = k * math.tau / 22 + random.uniform(-0.05, 0.05); s = random.choice((0.36, 0.46, 0.58))
    if abs(math.cos(a) * 4.4) < 0.95 and math.sin(a) < 0: continue  # hier liegt der Steg
    o = ico(s, (0, 0, 0), ST if k % 3 else STD, 2, (1.15, 0.85, 0.62)); schieb([o], (math.cos(a) * 4.4, math.sin(a) * 4.4, 0.14), (0, 0, a + 1.3)); t.append(o)
# Steg nach -Y: krumme Bretter auf runden Pfosten mit Tau
for i in range(8):
    t.append(kasten([(0.03, 0), (0, 0.03), (0, 0.07), (0.03, 0.1)], 1.42 + 0.1 * math.sin(i * 2.3), 0.31, WL if i % 3 else WD, (0.03 * math.sin(i * 1.7), -1.98 - i * 0.335, 0.4), 12))
for x in (-0.8, 0.8):
    for y in (-2.0, -4.3):
        t += [dreh([(0.11, 0), (0.1, 1.05), (0.13, 1.08), (0.07, 1.17)], WD, 8, (x, y, 0)), dreh([(0.105, 0), (0.15, 0.04), (0.15, 0.1), (0.105, 0.14)], SEIL, 8, (x, y, 0.86))]
    t.append(rohr([(x, -2.0 - 2.3 * k / 5, 0.93 - 1.3 * (k / 5) * (1 - k / 5)) for k in range(6)], 0.03, SEIL, 5))
# Angel am Steg, Schwimmer und Eimer
t += [rohr([(0.5, -2.7, 0.5), (0.5, -2.2, 1.25), (0.5, -1.7, 1.85), (0.5, -1.15, 2.15)], [0.05, 0.04, 0.03, 0.018], ROD, 6), rohr([(0.5, -1.15, 2.15), (0.5, -0.95, 1.1), (0.5, -0.85, 0.25)], 0.01, WHITE, 3),
      ico(0.12, (0.5, -0.85, 0.2), RED, 2), dreh([(0.13, 0), (0.18, 0.27), (0.2, 0.28), (0.17, 0.27), (0.15, 0.18)], EIMER, 10, (-0.45, -3.6, 0.5))]
# Ruderboot
bug = []
for x, b, h in ((-1.15, 0.05, 0.5), (-0.85, 0.3, 0.42), (-0.3, 0.45, 0.36), (0.35, 0.44, 0.36), (0.95, 0.32, 0.42)):
    bug.append([(b, x, h), (b * 0.75, x, 0.16), (0, x, 0.1), (-b * 0.75, x, 0.16), (-b, x, h), (-b * 0.8, x, h), (0, x, 0.2), (b * 0.8, x, h)])
boot = [loft(bug, lambda r, b: BLAU if b in (0, 3) else WD if b in (1, 2) else WL)]
for y in (-0.35, 0.4): boot.append(kasten([(0, 0), (0, 0.05)], 0.72, 0.2, WL, (0, y, 0.32), 8))
boot += [rohr([(-0.75, 0.15, 0.3), (0.0, 0.05, 0.43), (0.85, -0.1, 0.52)], 0.025, WD, 5), form(kreis(0.2, 0.08, 8), 0.03, (-0.85, 0.16, 0.28), WL)]
t += schieb(boot, (-2.7, -0.7, 0.03), (0, 0, 0.35))
# Riesenfisch am Pfosten: das Wahrzeichen, aus jeder Richtung ein Fisch
t += [dreh([(0.17, 0), (0.12, 0.3), (0.1, 1.9)], WD, 8, (-2.7, -4.05, 0)), dreh([(0.13, 0), (0.17, 0.05), (0.17, 0.16), (0.13, 0.21)], SEIL, 8, (-2.7, -4.05, 1.6))]
koerper = [(-0.95, 0.09, 0.1), (-0.75, 0.13, 0.2), (-0.4, 0.27, 0.42), (0.05, 0.36, 0.55), (0.5, 0.33, 0.5), (0.85, 0.22, 0.32), (1.02, 0.1, 0.14)]
fisch = [loft([[(x, math.cos(a) * b, math.sin(a) * h) for a in [q * math.tau / 10 for q in range(10)]] for x, b, h in koerper], lambda r, q: FI2 if q in (6, 7, 8) else FLO if r == 2 or r == 0 else FI),
         form([(-0.85, 0.0), (-1.2, -0.52), (-1.5, -0.55), (-1.28, 0.0), (-1.5, 0.55), (-1.2, 0.52)], 0.1, (0, 0, 0), FLO, mitte=(-1.1, 0)),
         form([(-0.45, 0.4), (0.4, 0.45), (0.25, 0.75), (-0.05, 0.92), (-0.5, 0.8)], 0.08, (0, 0, 0), FLO)]
for s in (-1, 1):
    fisch += [ico(0.13, (0.62, s * 0.27, 0.16), WHITE, 2), ico(0.07, (0.67, s * 0.37, 0.18), EYE, 1)]
    fl = form([(0.1, 0.05), (-0.4, 0.2), (-0.5, -0.05), (-0.35, -0.25)], 0.05, (0, 0, 0), FLO); fisch += schieb([fl], (0.1, s * 0.4, -0.1), (s * 0.35, 0, 0))
t += schieb(fisch, (-2.7, -4.05, 2.35), (0, -0.18, 0.12))
# Schilf in Büscheln und Rohrkolben
for k in range(5):
    a = 0.45 + k * 0.55; x, y = math.cos(a) * 3.85, math.sin(a) * 3.85
    for q in range(5):
        w = q * math.tau / 5 + k; h = random.uniform(1.0, 1.7); t.append(rohr([(x + math.cos(w) * 0.1, y + math.sin(w) * 0.1, 0.08), (x + math.cos(w) * 0.17, y + math.sin(w) * 0.17, h * 0.6), (x + math.cos(w) * 0.36, y + math.sin(w) * 0.36, h)], [0.05, 0.045, 0.008], REED, 4))
    t += [rohr([(x, y, 0.08), (x + 0.03, y, 1.75)], 0.02, REED, 4), dreh([(0.03, 0), (0.08, 0.05), (0.08, 0.3), (0.03, 0.36)], CAT, 7, (x + 0.03, y, 1.55))]
# Seerosen mit Kerbe und Blüte
for (x, y, r) in ((-1.5, 1.6, 0.5), (1.9, -0.7, 0.42), (-0.4, 2.7, 0.45), (2.3, 1.5, 0.52), (-0.7, 1.4, 0.3)):
    t.append(form([(0.08, 0)] + [(math.cos(w) * r, math.sin(w) * r) for w in [0.3 + k * (math.tau - 0.6) / 10 for k in range(11)]], 0.04, (x, y, 0.16), LILY, 'XY', mitte=(0, 0)))
    if r > 0.42:
        t += [form(stern(0.24, 7, 0.55), 0.05, (x, y, 0.21), PINK, 'XY'), form(stern(0.16, 7, 0.55, 0.3), 0.05, (x, y, 0.27), WHITE, 'XY'), ico(0.06, (x, y, 0.31), FI2, 1)]
print("Teich Dreiecke", sum(dreiecke(o) for o in t))
teich = join(t, "Teich")
export(os.path.join(D, "..", "models", "teich.glb"))
render_icon(os.path.join(D, "..", "icons", "st_teich.png"), [teich], 128, cam_dir=(1.0, -1.4, 1.2))
vorschau("Teich", [teich], ((-0.9, -1.7, 0.7), (1.2, 1.5, 0.8)))
# Fisch-Icons (nur PNG)
FISH = {"fisch": ((0.35, 0.6, 0.4), (0.9, 0.85, 0.4)), "kugelfisch": ((0.95, 0.7, 0.25), (1.0, 0.95, 0.7)), "goldfisch": ((1.0, 0.75, 0.15), (1.0, 0.9, 0.4))}
for k, (c1, c2) in FISH.items():
    m1 = mat(k + "1", c1, 0.6 if k == "goldfisch" else 0.0, 0.4); m2 = mat(k + "2", c2)
    if k == "kugelfisch":
        f = [ico(0.5, (0, 0, 0.5), m1, 1)] + [box((0.05, 0.05, 0.25), (math.cos(a) * 0.5, 0, 0.5 + math.sin(a) * 0.5), m2, rot=(0, -a + math.pi / 2, 0)) for a in [i * math.tau / 10 for i in range(10)]]
    else:
        f = [ico(0.45, (0, 0, 0.5), m1, 1, (1.5, 0.5, 0.85)), box((0.5, 0.06, 0.25), (0.25, 0, 0.3), m2)]
    f += [prism([(-0.6, 0.5), (-1.05, 0.85), (-1.05, 0.15)], 0.06, (0, 0, 0), m1, plane='XZ'), box((0.1, 0.05, 0.1), (0.4, -0.22 if k != "kugelfisch" else -0.45, 0.6), mat("Eye", (0.05, 0.05, 0.05)))]
    render_icon(os.path.join(D, "..", "icons", "item_" + k + ".png"), f, 128, cam_dir=(0.2, -1.6, 0.4))
B1 = mat("Boot", (0.4, 0.26, 0.15)); B2 = mat("Sole", (0.2, 0.15, 0.1))
boot = [box((0.4, 0.5, 1.0), (0, 0, 0.6), B1, 0.06), box((0.45, 1.0, 0.3), (0, 0.25, 0.15), B1, 0.06), box((0.47, 1.02, 0.08), (0, 0.25, 0.0), B2), ico(0.15, (0.25, 0.6, 0.35), REED, 1)]
render_icon(os.path.join(D, "..", "icons", "item_stiefel.png"), boot, 128, cam_dir=(1.4, -1.0, 0.5))
