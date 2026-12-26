# Update 204: Taverne und Badehaus wachsen in Stufen (taverne.gd, badehaus.gd). Jede Stufe ist ein eigenes Teil und bleibt stehen.
# -> models/hausstufen.glb. Blender: z oben, Vorderseite +Y (Godot -Z), Ursprung = Knoten der Taverne / des Badehauses.
# VORSCHAU=Ordner NUR=TavStufe1,... rendert Probebilder. Stoff-Namen wie in spassviertel.py und handel.py (Muster, Steam-Farben)
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
WD = mat("WoodDark", (0.44, 0.26, 0.15)); WM = mat("WoodMid", (0.72, 0.47, 0.27)); WL = mat("WoodLight", (0.95, 0.7, 0.42)); RINDE = mat("BarkLog", (0.55, 0.36, 0.23))
CREME = mat("PutzCreme", (1.0, 0.92, 0.74)); STEIN = mat("StoneHell", (0.86, 0.82, 0.76)); STEIND = mat("StoneDark", (0.62, 0.6, 0.62)); EISEN = mat("MetalEisen", (0.36, 0.36, 0.42), 0.3, 0.5)
GOLD = mat("PutzGold", (1.0, 0.76, 0.2)); ROT = mat("LackRot", (0.93, 0.22, 0.2)); BLAU = mat("LackBlau", (0.22, 0.46, 0.92)); GRUEN = mat("LackGruen", (0.26, 0.7, 0.3)); WEISS = mat("LackWeiss", (1.0, 0.97, 0.9)); SCHWARZ = mat("LackSchwarz", (0.1, 0.08, 0.1))
LAUB = mat("Leaf", (0.36, 0.74, 0.28)); SEIL = mat("Strick", (0.86, 0.72, 0.48)); FEN = mat("WindowGlow", (1.0, 0.85, 0.5), emit=(0.7, 0.45, 0.12))
MOOSD = mat("RoofMoos", (0.4, 0.72, 0.3)); MOOSH = mat("RoofMoosHell", (0.62, 0.86, 0.36))
LAMP = [mat("LampionGelb", (1.0, 0.8, 0.35), emit=(0.9, 0.55, 0.12)), mat("LampionRot", (1.0, 0.4, 0.3), emit=(0.8, 0.16, 0.08)), mat("LampionBlau", (0.4, 0.75, 1.0), emit=(0.12, 0.4, 0.75))]
BIER = mat("BierLicht", (1.0, 0.62, 0.08), emit=(0.45, 0.2, 0.0)); SCHAUMB = mat("PutzSchaum", (1.0, 0.98, 0.92)); KRUG = mat("PutzKrug", (1.0, 0.86, 0.5))
PUTZ = mat("StonePutz", (0.95, 0.91, 0.83)); KACHEL = mat("StoneKachel", (0.16, 0.62, 0.68)); KACHELD = mat("StoneKachelDunkel", (0.1, 0.44, 0.55)); KACHELH = mat("StoneKachelHell", (0.55, 0.85, 0.84))
NASS = mat("Badewasser", (0.35, 0.78, 0.9)); SCHAUM = mat("Schaum", (0.97, 0.98, 1.0)); KUPFER = mat("KupferRohr", (0.85, 0.47, 0.27), 0.4, 0.45); PAPIER = mat("Papier", (0.96, 0.9, 0.74)); GELB = mat("LackEnte", (1.0, 0.8, 0.12)); ORANGE = mat("LackOrange", (1.0, 0.5, 0.12))
GLASG = mat("BadGlasGold", (1.0, 0.74, 0.32), emit=(0.42, 0.22, 0.05)); GLAST = mat("BadGlasTuerkis", (0.3, 0.78, 0.78), emit=(0.05, 0.3, 0.3))  # bunte Scheiben, nachts nur sanft
teile = []


def fertig(objs, name):
    o = join(objs, name); teile.append(o)
    print("%-16s %5d Dreiecke" % (name, dreiecke(o)))
    for x in teile: x.hide_render = x is not o
    vorschau(name, [o], ((0.6, 1.7, 0.6),))


def krug(x, y, z, g=1.0):  # wie in spassviertel.py
    return [dreh([(0.07 * g, 0), (0.085 * g, 0.16 * g)], BIER, 7, (x, y, z)), ico(0.085 * g, (x, y, z + 0.175 * g), SCHAUMB, 1, (1, 1, 0.7)),
            rohr([(x + 0.07 * g, y, z + 0.14 * g), (x + 0.15 * g, y, z + 0.12 * g), (x + 0.14 * g, y, z + 0.05 * g), (x + 0.07 * g, y, z + 0.03 * g)], 0.018 * g, KRUG, 4)]


# ================================================================ Taverne
# 1: Saft-Theke links (schaut nach rechts, +X) mit gestreiftem Dach, Stammtisch rechts aus einem halben Baumstamm
p = [kasten([(0.06, 0), (0.02, 0.6), (0.1, 0.98), (0.0, 1.02), (0.0, 1.1)], 0.72, 2.3, lambda r, k: WD if r == 0 else WL if r > 2 else (WM if k % 2 else GRUEN), (-4.5, 3.3, 0), 24, 7)]
for y in (2.24, 4.36): p += [rohr([(-4.82, y, 1.05), (-4.82, y, 2.5)], 0.06, WD, 6), rohr([(-4.18, y, 1.05), (-4.18, y, 2.25)], 0.06, WD, 6)]
for i in range(6):
    y = 3.3 + (i - 2.5) * 0.4
    p += [box((1.06, 0.4, 0.07), (-4.5, y, 2.42), (GRUEN, WEISS)[i % 2], rot=(0, 0.3, 0)), form([(-0.2, 0), (0.2, 0), (0, -0.2)], 0.05, (-3.99, y, 2.27), (GRUEN, WEISS)[i % 2], plane='YZ')]
p += [rohr([(4.05, 2.85, 0.98), (4.05, 5.45, 0.98)], 0.34, RINDE, 10), box((0.74, 2.66, 0.1), (4.05, 4.15, 1.14), WL, 0.02)]
for y in (3.3, 5.0): p += [rohr([(3.78, y, 0), (4.05, y, 0.75)], 0.09, WD, 5), rohr([(4.32, y, 0), (4.05, y, 0.75)], 0.09, WD, 5)]
for x, y in ((3.85, 3.2), (4.25, 3.7), (3.9, 4.3), (4.22, 4.8), (3.88, 5.2)): p += krug(x, y, 1.19)
p += [dreh([(0.1, 0), (0.14, 0.1), (0.08, 0.2)], BLAU, 7, (4.05, 4.02, 1.19))] + [ico(0.07, (4.05 + dx, 4.02 + dy, 1.47 + dz), m) for dx, dy, dz, m in ((0, 0, 0.04, ROT), (0.09, 0.04, 0, GELB), (-0.08, 0.05, 0, WEISS), (0.01, -0.09, 0, LAUB))]
p += [dreh([(0.24, 0), (0.2, 0.12), (0.07, 0.2), (0.055, 4.9)], lambda r, k: STEIND if r < 2 else WD, 7, (4.15, 5.75, 0)), ico(0.13, (4.15, 5.75, 4.98), GOLD, 1), rohr([(4.15, 5.75, 4.65), (3.15, 5.75, 4.65)], 0.035, WD, 5)]  # Banner am Mast, von der Straße zu sehen
p += [form([(3.22 + k * 0.28, 4.6), (3.5 + k * 0.28, 4.6), (3.5 + k * 0.28, 3.25 - 0.22 * (k == 1)), (3.36 + k * 0.28, 3.05 - 0.22 * (k == 1)), (3.22 + k * 0.28, 3.25 - 0.22 * (k == 1))], 0.05, (0, 5.75, 0), (GRUEN, WEISS)[k % 2]) for k in range(3)] + [form(kreis(0.3, 0.3, 10), 0.09, (3.64, 5.75, 3.95), GOLD), form(kreis(0.22, 0.22, 10), 0.12, (3.64, 5.75, 3.95), ROT)]
fertig(p, "TavStufe1")

# 2: Balkon über dem Tresen, mit Tür, Geländer und Blumen. Die Glocke ist ein eigenes Teil
p = [box((4.8, 0.36, 0.13), (-1.25, -0.87 + i * 0.37, 3.0), (WM, WL)[i % 2]) for i in range(4)]
p += [box((4.95, 0.16, 0.24), (-1.25, 0.3, 2.86), WD, 0.03)] + [box((0.16, 1.4, 0.2), (x, -0.35, 2.84), WD) for x in (-3.55, -2.0, -0.5, 1.05)]
for x in (-3.55, 1.05):
    p += [dreh([(0.19, 0), (0.15, 0.2), (0.11, 0.4), (0.11, 2.8)], WD, 8, (x, 0.24, 0)), rohr([(x, 0.24, 2.0), (x + (0.75 if x < 0 else -0.75), 0.24, 2.8)], 0.07, WD, 5)]
for x in (-3.55, -2.4, -1.25, -0.1, 1.05): p += [box((0.13, 0.13, 1.0), (x, 0.28, 3.55), WD, 0.02), ico(0.1, (x, 0.28, 4.1), ROT, 1)]
p += [box((4.7, 0.12, 0.1), (-1.25, 0.28, 3.98), WD, 0.02)] + [box((0.1, 1.2, 0.1), (x, -0.32, 3.98), WD, 0.02) for x in (-3.55, 1.05)]
for i in range(20):
    x = -3.43 + i * 0.2295
    if abs((x + 3.55) / 1.15 % 1 - 0.5) < 0.42: p.append(form([(-0.05, 3.08), (0.05, 3.08), (0.085, 3.45), (0.04, 3.93), (-0.04, 3.93), (-0.085, 3.45)], 0.05, (x, 0.28, 0), WL))
for x in (-3.55, 1.05):
    for y in (-0.75, -0.45, -0.15, 0.1): p.append(box((0.05, 0.08, 0.88), (x, y, 3.5), WL))
p += [form([(-0.42, 3.07), (0.42, 3.07), (0.42, 4.5), (0.3, 4.8), (0, 4.92), (-0.3, 4.8), (-0.42, 4.5)], 0.14, (0, -1.05, 0), GRUEN), form(kreis(0.2, n=10), 0.18, (0, -1.04, 4.35), FEN), ico(0.06, (0.3, -0.95, 3.9), GOLD)]
for x in (-3.0, -1.8, 0.45):  # Blumenkästen außen am Geländer
    p += [box((0.8, 0.2, 0.18), (x, 0.44, 3.72), WM, taper=(1.1, 1.2))] + [ico(0.12, (x - 0.3 + k * 0.2, 0.46, 3.88), (ROT, LAUB, GELB, LAUB)[k % 4]) for k in range(4)]
fertig(p, "TavStufe2")
p = [rohr([(0, 0, 0), (0, 0, -0.12)], 0.03, EISEN, 5), dreh([(0.3, -0.52), (0.24, -0.44), (0.18, -0.24), (0.1, -0.12)], GOLD, 10), ico(0.07, (0, 0, -0.55), EISEN), rohr([(0, 0, -0.55), (0, 0, -0.98)], 0.022, SEIL, 4), ico(0.07, (0, 0, -1.0), ROT)]
fertig(p, "TavGlocke")

# 3: Maibaum mit Kranz, von dort bunte Laternen an Seilen in alle Ecken
def lampion(x, y, z, m): return [dreh([(0.07, -0.36), (0.17, -0.27), (0.19, -0.18), (0.16, -0.07), (0.06, 0.0)], m, 7, (x, y, z)), dreh([(0.075, -0.4), (0.075, -0.34)], WD, 6, (x, y, z))]
SPITZE = Vector((0.45, 4.5, 5.5))
p = [dreh([(0.34, 0), (0.3, 0.12), (0.13, 0.22), (0.1, 6.2)], lambda r, k: STEIND if r < 2 else WD, 8, (0.45, 4.5, 0))]
for i in range(9): p.append(dreh([(0.128, 0), (0.122, 0.26)], (ROT, WEISS)[i % 2], 8, (0.45, 4.5, 0.6 + i * 0.52), deckel=False, boden=False))
p += [rohr([(0.45 + cos(a) * 0.6, 4.5 + sin(a) * 0.6, 5.35) for a in (k * tau / 12 for k in range(13))], 0.12, LAUB, 6)]
for k in range(6):
    a = k * tau / 6; p += [rohr([(0.45, 4.5, 5.95), (0.45 + cos(a) * 0.6, 4.5 + sin(a) * 0.6, 5.42)], 0.02, SEIL, 3), ico(0.1, (0.45 + cos(a) * 0.68, 4.5 + sin(a) * 0.68, 5.38), (ROT, GELB, WEISS)[k % 3])]
p += [dreh([(0.1, 0), (0.08, 2.9), (0.14, 3.0), (0.02, 3.15)], WD, 6, (4.8, 2.75, 0))]
nr = 0
for ziel in ((-4.6, 8.6, 3.2), (4.6, 8.6, 3.2), (4.8, 2.75, 3.0), (-4.0, 4.36, 2.42), (-1.25, 0.3, 4.1)):
    z = Vector(ziel); n = 7
    a = SPITZE + (z - SPITZE).normalized() * 0.15
    pf = [a.lerp(z, i / n) - Vector((0, 0, 4 * 0.38 * (i / n) * (1 - i / n))) for i in range(n + 1)]
    p.append(rohr(pf, 0.022, SCHWARZ, 3))
    for q in pf[2:-1]:
        p += lampion(q.x, q.y, q.z, LAMP[nr % 3]); nr += 1
fertig(p, "TavStufe3")

# 4: Turm an der linken Ecke mit Kuckucks-Uhr. Zeiger und Kuckuck sind eigene Teile, das Seil hängt vorn herunter
X, Y = -4.15, -1.9
p = [dreh([(1.0, 0), (1.0, 0.35), (0.94, 0.45), (0.9, 2.9)], lambda r, k: STEIND if r < 2 else (STEIN, STEIND, STEIN)[k % 3], 12, (X, Y, 0)), dreh([(0.98, 2.9), (0.98, 3.12)], WD, 12, (X, Y, 0)),
     dreh([(0.9, 3.12), (0.94, 5.0), (0.98, 7.1)], CREME, 12, (X, Y, 0), deckel=False, boden=False), dreh([(1.02, 7.0), (1.04, 7.2)], WD, 12, (X, Y, 0)),
     dreh([(1.05, 7.15), (0.95, 7.45), (0.62, 8.3), (0.3, 9.2), (0.04, 9.9)], lambda r, k: MOOSH if (k + r) % 4 == 0 else MOOSD, 12, (X, Y, 0))]
for k in range(6):
    a = k * tau / 6 + 0.52
    if abs(a - pi / 2) > 0.4: p.append(box((0.14, 0.14, 3.9), (X + cos(a) * 0.93, Y + sin(a) * 0.93, 5.05), WD, rot=(0, 0, a)))
p += bogenfenster(0.55, 0.9, WD, FEN, (X, Y + 0.95, 3.8))
F = Y + 1.0
p += [form(kreis(0.72, n=16), 0.16, (X, F, 5.35), WD), form(kreis(0.6, n=16), 0.2, (X, F, 5.35), WEISS)]
for k in range(12):
    a = k * tau / 12; p.append(box((0.06, 0.04, 0.14 if k % 3 == 0 else 0.07), (X + sin(a) * 0.5, F + 0.11, 5.35 + cos(a) * 0.5), ROT if k % 3 == 0 else SCHWARZ, rot=(0, a, 0)))
p += [form(stern(0.11), 0.03, (X, F + 0.115, 5.35 - 0.3), BLAU), ico(0.08, (X, F + 0.11, 5.35 + 0.3), GOLD)]  # unten Nacht, oben Mittag
p += [form([(-0.42, 6.15), (0.42, 6.15), (0.42, 6.7), (0, 7.05), (-0.42, 6.7)], 0.24, (X, F, 0), WM), form([(-0.27, 6.22), (0.27, 6.22), (0.27, 6.66), (0, 6.86), (-0.27, 6.66)], 0.05, (X, F + 0.12, 0), SCHWARZ), box((0.9, 0.3, 0.07), (X, F + 0.12, 6.14), WD, 0.02)]
p += [rohr([(X - 0.75, F - 0.25, 4.6), (X - 0.75, F + 0.18, 4.6)], 0.04, EISEN, 5), rohr([(X - 0.75, F + 0.16, 4.6), (X - 0.75, F + 0.16, 1.35)], 0.025, SEIL, 4), dreh([(0.06, 0), (0.11, 0.1), (0.05, 0.3)], ROT, 7, (X - 0.75, F + 0.16, 1.1))]
p += [rohr([(X + 0.2, F + 0.02, 4.68), (X + 0.2, F + 0.12, 4.4)], 0.02, EISEN, 4), dreh([(0.07, 0), (0.09, 0.12), (0.03, 0.34)], GOLD, 7, (X + 0.2, F + 0.14, 4.1))]
fertig(p, "TavStufe4")
fertig([box((0.09, 0.03, 0.5), (0, 0.03, 0.18), SCHWARZ, 0.01), form([(-0.12, 0.38), (0.12, 0.38), (0, 0.56)], 0.03, (0, 0.03, 0), ROT), ico(0.07, (0, 0.03, 0), GOLD)], "TavZeiger")
fertig([box((0.07, 0.6, 0.05), (0, -0.3, -0.16), WD), ico(0.17, (0, 0, 0), BLAU, 1, (0.9, 1.2, 0.95)), ico(0.12, (0, 0.13, 0.17), BLAU), dreh([(0.05, 0), (0.0, 0.14)], ORANGE, 5), ico(0.025, (0.09, 0.2, 0.2), SCHWARZ), ico(0.025, (-0.09, 0.2, 0.2), SCHWARZ),
        form([(0, 0), (0.2, 0.08), (0.24, 0.2), (0.06, 0.12)], 0.03, (0.12, -0.05, 0), ROT), form([(0, 0), (-0.2, 0.08), (-0.24, 0.2), (-0.06, 0.12)], 0.03, (-0.12, -0.05, 0), ROT)], "TavKuckuck")

# 5: Gold: Krone um den Riesenkrug mit goldenem Zapfhahn, Wetterhahn, Kugeln am Balkon, Stern am Maibaum
KX, KY = 3.0, 1.05
p = [dreh([(1.6, 3.98), (1.66, 4.06), (1.62, 4.42), (1.7, 4.5)], GOLD, 20, (KX, KY, 0), deckel=False, boden=False), dreh([(1.52, 4.5), (1.52, 3.98)], GOLD, 20, (KX, KY, 0), deckel=False, boden=False)]
for k in range(10):
    a = k * tau / 10; c = (KX + cos(a) * 1.6, KY + sin(a) * 1.6)
    p += schieb([form([(-0.42, 4.44), (0.42, 4.44), (0.12, 4.85), (0, 5.2), (-0.12, 4.85)], 0.1, (0, 0, 0), GOLD), ico(0.11, (0, 0, 5.26), (ROT, BLAU)[k % 2]), ico(0.1, (0, 0.08, 4.25), (BLAU, ROT)[k % 2])], (c[0], c[1], 0), (0, 0, a - pi / 2))
p += [rohr([(KX, KY + 1.15, 1.5), (KX, KY + 1.55, 1.5), (KX, KY + 1.62, 1.28)], [0.12, 0.09, 0.08], GOLD, 8), rohr([(KX, KY + 1.42, 1.5), (KX, KY + 1.42, 1.78)], 0.04, GOLD, 5), box((0.34, 0.09, 0.08), (KX, KY + 1.42, 1.8), ROT, 0.02), dreh([(0.2, 0), (0.14, 0.15), (0.14, 0.6), (0.36, 0.72), (0.36, 0.82)], [WM, GOLD], 12, (KX, KY + 1.62, 0)), dreh([(0.28, 0.8), (0.28, 0.835)], BIER, 12, (KX, KY + 1.62, 0))]
p += [rohr([(X, Y, 9.8), (X, Y, 10.5)], 0.04, GOLD, 5), form([(-0.5, 10.3), (0.1, 10.26), (0.36, 10.5), (0.52, 10.52), (0.4, 10.62), (0.3, 10.78), (0.16, 10.62), (-0.1, 10.5), (-0.4, 10.72), (-0.56, 10.55)], 0.07, (X, Y, 0.15), GOLD), form(stern(0.42), 0.12, (0.45, 4.5, 6.45), GOLD)]
p += [ico(0.15, (x, 0.28, 4.14), GOLD, 1) for x in (-3.55, -2.4, -1.25, -0.1, 1.05)] + [dreh([(0.155, 0), (0.155, 0.16)], GOLD, 8, (x, 0.24, 2.3), deckel=False, boden=False) for x in (-3.55, 1.05)]
p += [form(stern(0.34), 0.08, (0, 9.12, 3.62), GOLD)]
fertig(p, "TavStufe5")

# ================================================================ Badehaus
# Tafel mit dem Bauplan (steht immer, hier baut man aus), hängt an der Säule vorn links
p = [box((0.56, 0.07, 0.66), (0, 0, 0), WD, 0.03), box((0.44, 0.04, 0.52), (0, 0.045, -0.01), PAPIER, 0.01), form([(-0.14, -0.14), (0.14, -0.14), (0.14, 0.02), (0, 0.15), (-0.14, 0.02)], 0.02, (0, 0.07, 0), KACHEL)]
p += [box((0.05, 0.05, 0.44), (0.2, 0.1, -0.05), WL, 0.01, rot=(0, 0.35, 0)), box((0.22, 0.09, 0.1), (0.27, 0.1, 0.15), EISEN, 0.02, rot=(0, 0.35, 0))]
fertig(p, "BadPlan")

# 1: zweite Wanne vor dem Haus, Kupfer auf goldenen Füßen
p = [box((2.2, 0.76, 0.11), (1.55, 2.2, 0.055), PUTZ, 0.03)] + [box((0.42, 0.7, 0.03), (0.71 + i * 0.42, 2.2, 0.12), (KACHELH, KACHEL)[i % 2]) for i in range(5)]
p += [dreh([(0.55, 0.26), (0.8, 0.36), (0.92, 0.6), (0.98, 0.82)], KUPFER, 16, (1.55, 2.2, 0), 0.88, 0.36), dreh([(0.95, 0.8), (1.02, 0.82), (1.02, 0.88), (0.92, 0.9)], GOLD, 16, (1.55, 2.2, 0), 0.88, 0.36), dreh([(0.9, 0.85), (0.9, 0.905)], NASS, 16, (1.55, 2.2, 0), 0.88, 0.36)]
for dx in (-0.55, 0.55):
    for dy in (-0.2, 0.2): p += [rohr([(1.55 + dx, 2.2 + dy * 0.8, 0.42), (1.55 + dx * 1.12, 2.2 + dy * 1.15, 0.25), (1.55 + dx * 1.15, 2.2 + dy * 1.3, 0.14)], [0.08, 0.05, 0.075], GOLD, 5)]
for i in range(11):
    a = i * 0.93; p.append(ico(0.09 + 0.05 * (i % 3), (1.55 + cos(a) * 0.62, 2.2 + sin(a) * 0.2, 0.92), SCHAUM, 1, (1, 1, 0.7)))
p += [rohr([(2.36, 2.02, 0.12), (2.36, 2.02, 1.0), (2.28, 2.05, 1.16), (2.1, 2.1, 1.12)], 0.045, GOLD, 6)]
fertig(p, "BadStufe1")

# 2: Dampfbad im Obergeschoss: neues Stockwerk über den alten Kuppeln, oben neue Kuppeln. Die kleine Kuppel und das Handrad sind eigene Teile
def kuppel(x, y, z, a, h):
    return [dreh([(a * 1.07, 0), (a * 1.07, 0.16), (a, 0.2), (a, 0.32)], lambda r, k: GOLD if r == 1 else PUTZ, 20, (x, y, z)),
            dreh([(a * s, 0.32 + t * h) for s, t in ((1.0, 0), (1.05, 0.14), (1.0, 0.32), (0.86, 0.5), (0.62, 0.68), (0.34, 0.82), (0.12, 0.92), (0.04, 1.0))], lambda r, k: KACHELH if r == 1 else (KACHEL if (k // 2) % 2 else KACHELD), 20, (x, y, z)),
            ico(0.13, (x, y, z + h + 0.42), GOLD, 1), dreh([(0.05, 0), (0.0, 0.4)], GOLD, 6, (x, y, z + h + 0.5))]
p = [box((4.9, 3.6, 2.62), (0, 0, 4.28), PUTZ, 0.05), box((5.02, 3.72, 0.16), (0, 0, 3.12), KACHEL, 0.03), box((5.02, 3.72, 0.1), (0, 0, 5.2), GOLD, 0.02), box((5.2, 3.86, 0.22), (0, 0, 5.62), PUTZ, 0.05), box((5.26, 3.92, 0.08), (0, 0, 5.48), KACHELD, 0.02)]
for i in range(12): p.append(box((0.34, 0.05, 0.26), (-2.2 + i * 0.4, 1.81, 5.34), KACHEL if i % 2 else KACHELD, 0.01))
for i, x in enumerate((-1.65, -0.55, 0.55, 1.65)):
    p += bogenfenster(0.56, 1.15, GOLD, (GLASG, GLAST)[i % 2], (x, 1.84, 4.2))
    p += [box((0.62, 0.05, 0.22), (x, 1.82, 3.4), KACHEL, 0.01), ico(0.07, (x, 1.86, 5.0), GOLD)]
for x in (-1.1, 0.0, 1.1, -2.3, 2.3): p += [dreh([(0.15, 3.2), (0.1, 3.34), (0.09, 4.8), (0.16, 4.98), (0.16, 5.12)], lambda r, k: GOLD if r in (0, 3) else PUTZ, 8, (x, 1.9, 0))]
for s in (-1, 1): p += bogenfenster(0.7, 1.15, GOLD, GLASG, (s * 2.48, 0.2, 4.2), -s * pi / 2)
p += bogenfenster(0.7, 1.15, GOLD, GLASG, (0, -1.84, 4.2), pi)
for i in range(9): p.append(form([(-0.17, 0), (0.17, 0), (0, 0.2)], 0.04, (-2.28 + i * 0.57, 1.9, 5.72), KACHEL))
p += [dreh([(1.42, 0), (1.42, 0.42)], lambda r, k: (PUTZ, KACHEL)[k % 2], 20, (0.85, -0.1, 5.7))] + kuppel(0.85, -0.1, 6.1, 1.42, 1.6)
p += [rohr([(-1.95, -1.1, 5.6), (-1.95, -1.1, 7.0)], 0.09, KUPFER, 8), dreh([(0.15, 6.9), (0.17, 7.02), (0.05, 7.15)], KACHELD, 8, (-1.95, -1.1, 0))]
p += [rohr([(-2.35, 1.74, 1.3), (-2.35, 1.86, 1.3), (-2.52, 2.02, 1.5), (-2.52, 2.02, 3.3), (-2.4, 1.78, 3.5)], 0.055, KUPFER, 6), dreh([(0.09, 0), (0.09, 0.1)], GOLD, 6, (-2.52, 2.02, 2.2))]
fertig(p, "BadStufe2")
fertig(kuppel(-1.5, 0.55, 5.7, 0.6, 0.8), "BadKuppelKlein")
p = [rohr([(cos(k * tau / 10) * 0.2, 0, sin(k * tau / 10) * 0.2) for k in range(11)], 0.035, ROT, 5), ico(0.06, (0, 0.02, 0), GOLD)] + [box((0.38, 0.035, 0.035), (0, 0, 0), ROT, rot=(0, k * pi / 3, 0)) for k in range(3)]
fertig(p, "BadRad")

# 3: Riesen-Ente statt der kleinen Kuppel, sitzt in einer Schaum-Schale. Ente und Zugkette bewegen sich
p = [dreh([(0.62, 5.7), (0.9, 5.86), (0.92, 6.02), (0.82, 6.04)], [KACHEL, KACHELH], 16, (-1.5, 0.6, 0))] + [ico(0.17 + 0.06 * (i % 3), (-1.5 + cos(i * 0.7) * 0.68, 0.6 + sin(i * 0.7) * 0.68, 6.06), SCHAUM, 1, (1, 1, 0.7)) for i in range(9)]
fertig(p, "BadStufe3")
p = [ico(0.62, (0, -0.05, 0.42), GELB, 2, (0.95, 1.2, 0.78)), ico(0.42, (0, 0.38, 1.12), GELB, 2), form([(-0.5, 0.45), (-0.95, 0.95), (-0.35, 0.8)], 0.36, (0, 0, 0), GELB, plane='YZ')]
p += [ico(0.24, (0, 0.8, 1.04), ORANGE, 1, (1.0, 0.95, 0.34)), ico(0.18, (0, 0.76, 0.96), ORANGE, 1, (0.9, 0.9, 0.3))]
for s in (-1, 1): p += [ico(0.085, (s * 0.2, 0.7, 1.28), SCHWARZ), ico(0.03, (s * 0.2 + 0.02, 0.775, 1.31), WEISS), ico(0.34, (s * 0.52, -0.1, 0.5), GELB, 1, (0.35, 1.0, 0.7))]
p += [dreh([(0.3, 1.46), (0.33, 1.5), (0.31, 1.54)], ROT, 10, (0, 0.34, 0)), dreh([(0.2, 1.5), (0.19, 1.74), (0.05, 1.8)], ROT, 10, (0, 0.34, 0))]  # Bademütze
fertig(p, "BadRiesenente")
p = [rohr([(0, 0, 0), (0, 0, -0.8)], 0.02, GOLD, 4)] + [ico(0.035, (0, 0, -0.1 * k), GOLD) for k in range(1, 8)] + [ico(0.09, (0, 0, -0.88), GELB, 1), ico(0.06, (0, 0.03, -0.77), GELB), ico(0.03, (0, 0.095, -0.78), ORANGE)]
fertig(p, "BadKette")

# 4: goldene Kuppel-Rippen, Gold-Laternen und ein Wasserfall in die zweite Wanne. Das Wasser ist ein eigenes Teil
p = []
for k in range(10):
    a = k * tau / 10
    p.append(rohr([(0.85 + cos(a) * r * 1.42, -0.1 + sin(a) * r * 1.42, 6.42 + t * 1.6) for r, t in ((1.02, 0), (1.07, 0.14), (1.02, 0.32), (0.88, 0.5), (0.64, 0.68), (0.36, 0.82), (0.1, 0.94))], 0.05, GOLD, 5))
p += [form(stern(0.42, 8, 0.6), 0.1, (0.85, -0.1, 8.55), GOLD)]
for x in (-2.35, 2.35): p += [rohr([(x, 1.85, 5.6), (x, 2.12, 5.62), (x, 2.12, 5.45)], 0.035, GOLD, 5), dreh([(0.04, 0.0), (0.16, -0.08), (0.13, -0.38), (0.04, -0.44)][::-1], LAMP[0], 7, (x, 2.12, 5.45)), dreh([(0.17, -0.1), (0.03, 0.06)], GOLD, 7, (x, 2.12, 5.45))]
p += [box((0.9, 0.5, 0.1), (1.6, 2.02, 3.02), GOLD, 0.03), box((0.1, 0.5, 0.24), (1.15, 2.02, 3.1), GOLD, 0.03), box((0.1, 0.5, 0.24), (2.05, 2.02, 3.1), GOLD, 0.03), box((0.8, 0.5, 0.05), (1.6, 2.02, 3.1), NASS), ico(0.2, (1.6, 1.95, 3.32), GRUEN, 1, (1.2, 1, 0.8)), ico(0.08, (1.49, 2.02, 3.48), WEISS), ico(0.08, (1.71, 2.02, 3.48), WEISS), ico(0.04, (1.49, 2.09, 3.5), SCHWARZ), ico(0.04, (1.71, 2.09, 3.5), SCHWARZ)]  # Frosch sitzt in der Rinne
for i in range(11): p.append(ico(0.06, (-2.3 + i * 0.46, 1.95, 2.72), GOLD))
fertig(p, "BadStufe4")
ringe = [[Vector((x, y + (0.03 if k % 2 else 0), z)) for k, x in enumerate((-0.38, -0.19, 0, 0.19, 0.38))] + [Vector((x, y - 0.04, z)) for x in (0.38, 0, -0.38)] for y, z in ((0.0, 0.0), (0.06, -0.3), (0.08, -1.0), (0.08, -2.12))]
fertig([loft(ringe, lambda r, k: SCHAUM if (r + k) % 3 == 0 else NASS)], "BadWasserfall")

export(os.path.join(D, "..", "models", "hausstufen.glb"), teile)
print("Summe", sum(dreiecke(o) for o in teile))
