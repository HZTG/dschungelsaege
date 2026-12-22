# Update 86 Kleiderschrank, Update 149 neu: blauer Bauernschrank mit gemalten Blumen, geschwungenem Giebel und großem Filzhut obendrauf.
# Zwei Türen (Ursprung = Scharnier, damit sie im Spiel aufschwingen), innen Karohemden und Hüte, daneben ein ovaler Standspiegel.
# Blender: z oben, Front +Y (im Spiel -Z).
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wohn_kit import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
M = os.path.join(D, "..", "models")
R = random.Random(86)
BL = mat("StielBlau", (0.2, 0.42, 0.68)); BL2 = mat("StielBlauTief", (0.13, 0.28, 0.48)); CR = mat("StielCreme", (0.97, 0.88, 0.68)); WL = mat("StielHell", (0.8, 0.58, 0.34)); WDD = mat("StielDunkel", (0.38, 0.23, 0.12))
IRON = mat("Iron", (0.3, 0.3, 0.33), 0.7, 0.45); GOLD = mat("Gold", (1.0, 0.75, 0.2), 0.8, 0.3)
RED = mat("Karo", (0.82, 0.2, 0.15)); GRN = mat("KaroGruen", (0.25, 0.55, 0.26)); BLU = mat("KaroBlau", (0.25, 0.4, 0.75)); GEL = mat("KaroGelb", (0.96, 0.7, 0.2))
BLK = mat("KaroSchwarz", (0.12, 0.11, 0.12)); GLAS = mat("Spiegel", (0.75, 0.88, 0.95), 1.0, 0.05)
FILZ = mat("FilzHut", (0.36, 0.5, 0.26)); ROT = mat("BlueteRot", (0.9, 0.28, 0.24)); GELB = mat("BlueteGelb", (1.0, 0.8, 0.25)); LAUB = mat("BlattHell", (0.42, 0.68, 0.32)); FED = mat("Feder", (0.95, 0.55, 0.2))
W, T, H = 2.0, 0.9, 2.6

# ---- Korpus: Rückwand, Seiten, Böden, gedrechselte Ecksäulen, Kugelfüße, geschwungener Giebel
k = [box((W, 0.08, H), (0, -T / 2 + 0.04, H / 2 + 0.15), BL2)]
k += [box((0.1, T - 0.06, H), (s * (W / 2 - 0.05), -0.02, H / 2 + 0.15), BL, 0.01) for s in (-1, 1)]
for s in (-1, 1):  # Felder an den Seiten
    k += [oval(0.28, 0.75, 0.04, (0, 0, 0), CR, 14, 3)]; k[-1].rotation_euler = (0, 0, math.pi / 2); k[-1].location = (s * (W / 2 + 0.01), 0, 1.45)
k += [box((W, T, 0.12), (0, 0, 0.2), BL2, 0.02), box((W - 0.2, 0.7, 0.05), (0, -0.03, 2.15), WL)]
for sx in (-1, 1):
    k.append(dreh([(0.05, 0.15), (0.09, 0.3), (0.06, 0.5), (0.075, 1.4), (0.06, 2.4), (0.1, 2.6), (0.07, 2.75)], 8, CR, (sx * (W / 2 + 0.02), T / 2 - 0.02, 0)))
    for sy in (-1, 1): k.append(dreh([(0.06, 0), (0.13, 0.07), (0.07, 0.16)], 8, CR, (sx * (W / 2 - 0.1), sy * (T / 2 - 0.12), 0)))
g = [(-1.16, 2.74), (1.16, 2.74), (1.2, 2.86), (0.95, 2.9), (0.7, 3.02), (0.42, 3.2), (0.0, 3.27), (-0.42, 3.2), (-0.7, 3.02), (-0.95, 2.9), (-1.2, 2.86)]
def giebel(y, d, m, f=1.0):  # der Bogen ist nicht konvex: Streifen
    for (a, za), (b, zb) in zip(g[2:], g[3:]):
        if abs(a - b) > 0.01: k.append(prism([(b * f, 2.74), (a * f, 2.74), (a * f, 2.74 + (za - 2.74) * f), (b * f, 2.74 + (zb - 2.74) * f)], d, (0, y, 0), m, plane="XZ"))
giebel(0, T + 0.1, BL); giebel(T / 2 + 0.07, 0.05, CR, 0.86)
k.append(rohr([(x, T / 2 + 0.06, z + 0.02) for x, z in g[2:]], 0.05, GOLD, 5))
k += bluete((0, T / 2 + 0.11, 2.99), 0.17, ROT, GELB, 8)
for s in (-1, 1): k += bluete((s * 0.4, T / 2 + 0.11, 2.9), 0.1, GELB, ROT, 6) + [flaeche([(s * a, T / 2 + 0.11, z) for a, z in ((0.2, 2.94), (0.3, 3.03), (0.33, 2.92), (0.26, 2.88))], [(0, 1, 2, 3)], LAUB, True)]
# großer Filzhut mit Band und Feder: das Wahrzeichen
hx = 0.06
k += [dreh([(0.62, 0.0), (0.66, 0.05), (0.38, 0.06)], 14, FILZ, (hx, 0, 3.27), 1, 0.72), dreh([(0.37, 0), (0.38, 0.14)], 14, RED, (hx, 0, 3.32), 1, 0.8), dreh([(0.37, 0), (0.34, 0.22), (0.27, 0.36), (0.1, 0.38)], 14, FILZ, (hx, 0, 3.44), 1, 0.8),
      flaeche([(0.34, 0.28, 3.4), (0.5, 0.3, 3.68), (0.62, 0.26, 4.02), (0.42, 0.3, 3.78)], [(0, 1, 3), (1, 2, 3)], FED, True)]
# Kleiderstange mit Karohemden: Schultern, Ärmel, Streifen
k.append(cyl(0.025, W - 0.24, (0, -0.05, 2.0), IRON, rot=(0, 1.5708, 0)))
for i, m in enumerate([RED, GRN, GEL, BLU, RED]):
    x = -0.62 + i * 0.31
    k += [rohr([(x, -0.05, 1.86), (x, -0.05, 2.0), (x, -0.1, 2.04)], 0.012, IRON, 4), loft([[(x - 0.06, -0.33, z), (x + 0.06, -0.33, z), (x + 0.06, 0.25, z), (x - 0.06, 0.25, z)] if j < 2 else [(x - 0.04, -0.12, z), (x + 0.04, -0.12, z), (x + 0.04, 0.04, z), (x - 0.04, 0.04, z)] for j, z in enumerate((1.1, 1.76, 1.88))], m)]
    k += [box((0.128, 0.585, 0.05), (x, -0.04, z), BLK) for z in (1.3, 1.5, 1.68)] + [box((0.13, 0.05, 0.62), (x, y, 1.42), BLK) for y in (-0.2, 0.12)]
for i, (m, r) in enumerate([(RED, 0.18), (FILZ, 0.22), (GEL, 0.17)]):  # Hüte im Fach
    k += [dreh([(r, 0), (r * 1.02, 0.03), (r * 0.62, 0.04), (r * 0.6, 0.16), (r * 0.35, 0.24)], 10, m, (-0.55 + i * 0.55, 0, 2.18))]
schrank = join(k, "Schrank")

# ---- Türen: Ursprung am Scharnier (außen), Front +Y; helles Feld mit gemaltem Blumenstock
def tuer(sx, name):
    w = W / 2 - 0.06; cx = sx * (W / 2 - 0.05 - w / 2); y = T / 2 + 0.02
    p = [box((w, 0.06, H - 0.2), (cx, y, H / 2 + 0.15), BL, 0.012)]
    p += [oval(w * 0.36, 0.72, 0.03, (cx, y + 0.035, 1.72), CR, 16, 3.2), rohr([(cx + math.copysign(abs(math.cos(a)) ** 0.62, math.cos(a)) * w * 0.38, y + 0.04, 1.72 + math.copysign(abs(math.sin(a)) ** 0.62, math.sin(a)) * 0.75) for a in (i / 16 * math.tau for i in range(17))], 0.035, BL2, 5)]
    p += [oval(w * 0.36, 0.26, 0.03, (cx, y + 0.035, 0.62), CR, 14, 3.2), rohr([(cx + math.copysign(abs(math.cos(a)) ** 0.62, math.cos(a)) * w * 0.38, y + 0.04, 0.62 + math.copysign(abs(math.sin(a)) ** 0.62, math.sin(a)) * 0.29) for a in (i / 14 * math.tau for i in range(15))], 0.03, BL2, 5)]
    yy = y + 0.055
    p.append(rohr([(cx, yy, 1.12), (cx + 0.05, yy, 1.45), (cx - 0.04, yy, 1.8), (cx, yy, 2.1)], 0.016, LAUB, 4))
    for (dx, z, r, m, c) in ((0, 2.14, 0.15, ROT, GELB), (0.15, 1.74, 0.11, GELB, ROT), (-0.16, 1.58, 0.12, ROT, GELB), (0.12, 1.36, 0.08, FED, GELB)): p += bluete((cx + dx, yy + 0.01, z), r, m, c, 7)
    for (dx, z, s) in ((-0.1, 1.86, -1), (0.12, 1.55, 1), (-0.1, 1.32, -1), (0.1, 1.98, 1), (0.08, 1.16, 1)): p.append(flaeche([(cx, yy, z - 0.08), (cx + s * 0.1, yy, z - 0.04), (cx + s * 0.19, yy, z + 0.08), (cx + s * 0.06, yy, z + 0.04)], [(0, 1, 2, 3)], LAUB, True))
    p += bluete((cx, yy + 0.01, 0.62), 0.16, ROT, GELB, 8)
    for z in (0.42, 2.45): p.append(rohr([(sx * (W / 2 - 0.02), y + 0.04, z), (sx * (W / 2 - 0.3), y + 0.045, z), (sx * (W / 2 - 0.38), y + 0.045, z + 0.06)], [0.03, 0.022, 0.012], GOLD, 5))  # geschwungene Bänder
    p.append(ico(0.06, (cx - sx * (w / 2 - 0.09), y + 0.09, 1.3), GOLD, 1))
    return join(p, name, origin=(sx * (W / 2 - 0.02), y, 0))

tl = tuer(-1, "TuerL")
tr = tuer(1, "TuerR")

# ---- ovaler Standspiegel (rechts daneben), kippt in einem geschwungenen Gestell
X = W / 2 + 1.15
sp = [oval(0.36, 0.72, 0.03, (X, 0.13, 1.32), GLAS, 20), rahmen(0.39, 0.75, 0.05, (X, 0.12, 1.32), GOLD, 20), oval(0.38, 0.74, 0.03, (X, 0.09, 1.32), BL2, 20)]
for s in (-1, 1):
    sp += [rohr([(X + s * 0.46, 0.1, 0.12), (X + s * 0.5, 0.1, 0.7), (X + s * 0.46, 0.1, 1.35), (X + s * 0.5, 0.1, 1.75)], [0.05, 0.04, 0.045, 0.03], BL, 6), ico(0.06, (X + s * 0.5, 0.1, 1.78), GOLD, 1), rohr([(X + s * 0.46, -0.28, 0.04), (X + s * 0.46, -0.1, 0.14), (X + s * 0.46, 0.28, 0.14), (X + s * 0.46, 0.46, 0.04)], 0.045, BL, 5)]
sp += [rohr([(X - 0.46, 0.1, 0.3), (X, 0.1, 0.4), (X + 0.46, 0.1, 0.3)], 0.04, BL, 5)] + bluete((X, 0.17, 2.1), 0.13, ROT, GELB, 7)
spiegel = join(sp, "Spiegel")
for o in (schrank, tl, tr, spiegel): print(o.name, tri([o]))
export(os.path.join(M, "kleiderschrank.glb"), [schrank, tl, tr, spiegel])
render_icon(os.path.join(D, "..", "icons", "st_schrank.png"), [schrank, tl, tr, spiegel], 128, cam_dir=(0.9, 2.0, 0.9))
if len(sys.argv) > 1: render_icon(os.path.join(sys.argv[1], "schrank.png"), [schrank, tl, tr, spiegel], 560, cam_dir=(0.6, 1.8, 0.4))
print("ok")
