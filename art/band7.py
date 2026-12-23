# Update 170 Band: Dachs Dudo (Pauke), Igel Ivo (Flöte), Häsin Hanni (Gesang), ihre Häuser im Wald, Plakat, Suchzettel, Stimmungs-Lampe,
# Klangwerkstatt mit Klavier, Harfe, Klangstäben und Horn, Band-Wagen. Blender: z oben, Vorderseite +Y (= Godot -Z).
# Materialien "Klangholz..." färbt das Spiel in der Farbe der Holzart (klangholz.gd).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import glied, kugel
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
pi = math.pi
WL = mat("WoodLight", (0.8, 0.58, 0.35)); WM = mat("WoodMid", (0.64, 0.43, 0.25)); WD = mat("WoodDark", (0.42, 0.27, 0.15))
RINDE = mat("Bark", (0.43, 0.29, 0.18)); STIRN = mat("Stirnholz", (0.87, 0.67, 0.42)); PAP = mat("Papier", (0.95, 0.88, 0.7)); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4)
EISEN = mat("Eisen", (0.35, 0.34, 0.36), 0.5, 0.5); ROT = mat("LackRot", (0.83, 0.24, 0.18)); LILA = mat("LackLila", (0.5, 0.3, 0.72)); TUERK = mat("LackTuerkis", (0.2, 0.68, 0.66)); WEISS = mat("LackWeiss", (0.95, 0.92, 0.84))
LICHT = mat("LampeGlow", (1.0, 0.86, 0.5), emit=(1.0, 0.72, 0.3)); AUS = mat("LampeAus", (0.5, 0.45, 0.4)); MOOS = mat("Moos", (0.36, 0.55, 0.2)); LAUB = mat("Laub", (0.72, 0.42, 0.16)); LAUB2 = mat("LaubGelb", (0.86, 0.62, 0.2))
AUGE = mat("Pupil", (0.04, 0.03, 0.04)); AW = mat("EyeWhite", (0.97, 0.96, 0.93)); NASE = mat("Schnute", (0.12, 0.08, 0.09)); WANGE = mat("Wange", (0.95, 0.55, 0.5)); MUND = mat("Mund", (0.5, 0.14, 0.14)); FELL = mat("Trommelhaut", (0.93, 0.85, 0.68))
KH = mat("Klangholz", (0.86, 0.86, 0.86)); KHD = mat("KlangholzDunkel", (0.58, 0.58, 0.58)); TASTE = mat("TasteWeiss", (0.96, 0.94, 0.88)); SCHW = mat("TasteSchwarz", (0.08, 0.07, 0.08)); SAITE = mat("SaiteHell", (0.95, 0.9, 0.7))
out = []
def N(s, name, origin=(0, 0, 0)): out.append(join(s, name, origin=origin))
def augen(x, y, z, r=0.075):
    s = []
    for q in (-1, 1):
        s += [ico(r * 1.35, (q * x, y - 0.02, z), AW, 2, (1, 0.7, 1.12)), ico(r, (q * x * 0.96, y + 0.045, z), AUGE, 2, (0.9, 0.55, 1.05)), ico(r * 0.34, (q * x * 0.96 + r * 0.3, y + 0.09, z + r * 0.4), AW, 1)]
    return s

# ---------------------------------------------------------------- Dachs Dudo, rund und gemütlich, rote Weste
DG = mat("FellGrau", (0.46, 0.45, 0.47)); DS = mat("FellSchwarz", (0.13, 0.12, 0.14)); DW = mat("FellWeiss", (0.94, 0.92, 0.87)); WESTE = mat("WesteRot", (0.78, 0.2, 0.16))
s = [kugel((0, 0, 0.5), 0.4, DG, 1.05, 0.92, 1.1), kugel((0, 0.13, 0.48), 0.32, DW, 0.85, 0.85, 1.05), ico(0.12, (0, -0.4, 0.3), DG, 2, (0.9, 1.3, 0.8))]
for q in (-1, 1):
    s += [glied([(q * 0.42, 0.02, 0.72), (q * 0.36, 0.26, 0.55), (q * 0.27, 0.3, 0.26)], [0.1, 0.13, 0.09], WESTE, 8), kugel((q * 0.2, 0.12, 0.09), 0.13, DS, 0.95, 1.5, 0.7), ico(0.03, (q * 0.2, 0.37, 0.5), GOLD, 1)]
N(s, "DachsKoerper")
s = [kugel((0, 0.02, 1.12), 0.34, DW, 1.05, 0.98, 0.9), kugel((0, 0.33, 1.03), 0.15, DW, 0.95, 1.15, 0.8), ico(0.065, (0, 0.5, 1.07), NASE, 2, (1.2, 0.8, 0.9)), box((0.13, 0.02, 0.025), (0, 0.475, 0.965), MUND, 0.01)]
for q in (-1, 1):
    s += [glied([(q * 0.1, 0.38, 1.1), (q * 0.185, 0.22, 1.2), (q * 0.21, 0.0, 1.32), (q * 0.17, -0.2, 1.3)], [0.045, 0.1, 0.12, 0.08], DS, 8), kugel((q * 0.29, -0.04, 1.36), 0.09, DS, 1, 0.6, 1.1), kugel((q * 0.29, 0.0, 1.36), 0.055, DW, 1, 0.6, 1.1), ico(0.05, (q * 0.27, 0.26, 1.0), WANGE, 1, (1, 0.5, 0.7))]
s += augen(0.15, 0.3, 1.18, 0.066)
N(s, "DachsKopf", (0, 0, 0.86))
for q, nm in ((-1, "DachsArmL"), (1, "DachsArmR")):
    s = [glied([(q * 0.36, 0.02, 0.76), (q * 0.5, 0.2, 0.62), (q * 0.38, 0.46, 0.68)], [0.11, 0.1, 0.08], DG, 8), kugel((q * 0.37, 0.49, 0.69), 0.09, DS, 1, 1, 0.9), glied([(q * 0.36, 0.42, 0.68), (q * 0.27, 0.86, 0.8)], [0.025, 0.02], WL, 6), ico(0.085, (q * 0.26, 0.9, 0.81), ROT, 2)]
    N(s, nm, (q * 0.36, 0.02, 0.76))
# Große Pauke auf drei Füßen. Fell oben 0,62
s = [cyl(0.44, 0.36, (0, 0, 0.42), TUERK, 14, r2=0.4), cyl(0.46, 0.06, (0, 0, 0.59), GOLD, 14), cyl(0.42, 0.03, (0, 0, 0.61), FELL, 14), cyl(0.43, 0.05, (0, 0, 0.25), GOLD, 14)]
for k in range(8):
    a = k * pi / 4 + 0.2
    s.append(box((0.035, 0.035, 0.32), (0.45 * math.cos(a), 0.45 * math.sin(a), 0.42), WEISS, 0.01, rot=(0, 0, a)))
for k in range(3):
    a = k * 2 * pi / 3 + pi / 2
    s.append(glied([(0.3 * math.cos(a), 0.3 * math.sin(a), 0.25), (0.44 * math.cos(a), 0.44 * math.sin(a), 0.02)], [0.04, 0.05], WD, 6))
N(s, "Pauke")

# ---------------------------------------------------------------- Igel Ivo, schüchtern, grüner Schal
IB = mat("FellBeige", (0.9, 0.74, 0.53)); IS = mat("StachelBraun", (0.36, 0.23, 0.14)); IS2 = mat("StachelHell", (0.58, 0.4, 0.24)); SCHAL = mat("SchalGruen", (0.35, 0.66, 0.3))
s = [kugel((0, 0.05, 0.36), 0.28, IB, 1.0, 0.9, 1.1), kugel((0, -0.1, 0.42), 0.34, IS, 1.05, 0.85, 1.15)]
for z, n, r in ((0.2, 7, 0.32), (0.38, 8, 0.36), (0.56, 7, 0.33)):
    for k in range(n):
        a = pi + pi * (k + 0.5) / n
        s.append(cyl(0.065, 0.2, (r * math.cos(a) * 1.02, r * math.sin(a) * 0.86 - 0.08, z + 0.02), IS2 if k % 2 else IS, 5, rot=(-pi / 2 * math.sin(a) * 1.0 if False else (1.15 * -math.sin(a)), 1.15 * math.cos(a), 0), r2=0.004))
for q in (-1, 1): s.append(kugel((q * 0.13, 0.16, 0.06), 0.09, IB, 0.9, 1.5, 0.65))
s += [cyl(0.24, 0.11, (0, 0.03, 0.66), SCHAL, 10, r2=0.21), box((0.11, 0.05, 0.27), (0.13, 0.24, 0.52), SCHAL, 0.02, rot=(0.1, 0.12, 0))]
N(s, "IgelKoerper")
s = [kugel((0, 0.07, 0.9), 0.25, IB, 1.05, 0.95, 0.95), kugel((0, -0.05, 0.96), 0.28, IS, 1.08, 0.85, 1.0), kugel((0, 0.31, 0.86), 0.085, IB, 0.9, 1.3, 0.8), ico(0.055, (0, 0.42, 0.88), NASE, 2)]
for z, n, r in ((0.86, 6, 0.29), (1.03, 7, 0.27)):
    for k in range(n):
        a = pi + pi * (k + 0.5) / n
        s.append(cyl(0.06, 0.18, (r * math.cos(a), r * math.sin(a) * 0.85 - 0.04, z + 0.03), IS2 if k % 2 else IS, 5, rot=(1.0 * -math.sin(a), 1.0 * math.cos(a), 0), r2=0.004))
for k in range(5):
    s.append(cyl(0.06, 0.17, (-0.18 + k * 0.09, 0.05, 1.18 + 0.02 * (2 - abs(k - 2))), IS2 if k % 2 else IS, 5, rot=(-0.35, -0.5 + k * 0.25, 0), r2=0.004))
for q in (-1, 1): s += [kugel((q * 0.24, 0.08, 1.05), 0.075, IB, 1, 0.55, 1.05), ico(0.045, (q * 0.19, 0.25, 0.8), WANGE, 1, (1, 0.5, 0.7))]
s += augen(0.115, 0.24, 0.94, 0.05)
N(s, "IgelKopf", (0, 0, 0.7))
for q, nm in ((-1, "IgelArmL"), (1, "IgelArmR")):
    e = (0.33, 0.4, 0.8) if q > 0 else (0.02, 0.4, 0.8)
    s = [glied([(q * 0.24, 0.05, 0.58), (q * 0.33 if q > 0 else -0.26, 0.24, 0.6), e], [0.075, 0.07, 0.045], IB, 7), kugel(e, 0.055, IB, 1, 1, 0.9)]
    N(s, nm, (q * 0.24, 0.05, 0.58))

# ---------------------------------------------------------------- Häsin Hanni, lange Ohren, gelbes Kleid, Blume
HF = mat("FellCreme", (0.93, 0.84, 0.72)); HI = mat("OhrRosa", (0.95, 0.66, 0.64)); KL = mat("StoffKleid", (0.96, 0.74, 0.22)); KS = mat("StoffSaum", (0.98, 0.94, 0.82)); BL = mat("BluteRosa", (0.93, 0.36, 0.52))
s = [cyl(0.42, 0.5, (0, 0, 0.36), KL, 14, r2=0.19), cyl(0.44, 0.07, (0, 0, 0.13), KS, 14), kugel((0, 0, 0.62), 0.215, KL, 1.0, 0.85, 1.05), cyl(0.2, 0.05, (0, 0, 0.6), KS, 12), kugel((0, -0.38, 0.3), 0.12, HF)]
for q in (-1, 1): s.append(kugel((q * 0.14, 0.12, 0.06), 0.1, HF, 0.9, 1.6, 0.6))
N(s, "HasKoerper")
s = [kugel((0, 0.03, 1.02), 0.28, HF, 1.05, 0.95, 0.98), kugel((0, 0.25, 0.94), 0.11, KS, 1.2, 0.8, 0.75), ico(0.04, (0, 0.35, 0.99), WANGE, 1, (1.2, 0.8, 0.8)), kugel((0, 0.325, 0.88), 0.045, MUND, 1.1, 0.5, 0.8)]
for q in (-1, 1):
    s += [glied([(q * 0.11, -0.02, 1.22), (q * 0.17, -0.05, 1.5), (q * 0.25, 0.0, 1.76), (q * 0.36, 0.05, 1.78)] if q > 0 else [(-0.11, -0.02, 1.22), (-0.15, -0.05, 1.5), (-0.16, -0.05, 1.86)], [0.07, 0.1, 0.075, 0.035] if q > 0 else [0.07, 0.1, 0.03], HF, 8),
          glied([(q * 0.125, 0.05, 1.27), (q * 0.165, 0.03, 1.5), (q * 0.17, 0.02, 1.68)], [0.03, 0.055, 0.02], HI, 6), ico(0.05, (q * 0.2, 0.21, 0.93), WANGE, 1, (1, 0.5, 0.7))]
for k in range(5):
    a = k * 2 * pi / 5
    s.append(kugel((-0.2 + 0.065 * math.cos(a), 0.12, 1.25 + 0.065 * math.sin(a)), 0.045, BL, 1, 0.6, 1))
s += [ico(0.035, (-0.2, 0.15, 1.25), GOLD, 1)] + augen(0.13, 0.22, 1.06, 0.06)
N(s, "HasKopf", (0, 0, 0.78))
for q, nm in ((-1, "HasArmL"), (1, "HasArmR")):
    s = [kugel((q * 0.2, 0, 0.72), 0.085, KL), glied([(q * 0.21, 0, 0.7), (q * 0.29, 0.02, 0.5), (q * 0.3, 0.07, 0.34)], [0.055, 0.05, 0.045], HF, 7), kugel((q * 0.3, 0.08, 0.31), 0.06, HF)]
    N(s, nm, (q * 0.2, 0, 0.72))

# ---------------------------------------------------------------- Häuser im Wald
# Dudo: riesiger hohler Baumstumpf mit runder Tür und Schornstein
s = [cyl(1.25, 2.0, (0, 0, 1.0), RINDE, 12, r2=1.05), cyl(1.1, 0.08, (0, 0, 2.02), STIRN, 12), cyl(0.75, 0.02, (0, 0, 2.07), WM, 12), cyl(0.55, 0.03, (0, 0, 2.07), STIRN, 12), cyl(0.5, 0.2, (0, 1.08, 0.85), WD, 14, rot=(pi / 2 - 0.1, 0, 0)), cyl(0.43, 0.24, (0, 1.09, 0.85), ROT, 14, rot=(pi / 2 - 0.1, 0, 0)), ico(0.05, (0.25, 1.24, 0.85), GOLD, 1), cyl(0.17, 0.9, (0.45, -0.35, 2.4), EISEN, 8), cyl(0.24, 0.1, (0.45, -0.35, 2.88), EISEN, 8), box((1.2, 0.5, 0.12), (0, 1.4, 0.06), WM, 0.02)]
for a in (0.3, 1.2, 2.0, 2.9, 3.9, 4.8, 5.6): s.append(glied([(0.95 * math.cos(a), 0.95 * math.sin(a), 0.6), (1.4 * math.cos(a), 1.4 * math.sin(a), 0.12), (1.75 * math.cos(a), 1.75 * math.sin(a), 0.0)], [0.25, 0.2, 0.08], RINDE, 6))
for q in (-1, 1): s += [cyl(0.2, 0.12, (q * 0.72, 0.86, 1.45), WD, 10, rot=(pi / 2 - 0.1, 0, -q * 0.7)), cyl(0.15, 0.15, (q * 0.72, 0.87, 1.45), LICHT, 10, rot=(pi / 2 - 0.1, 0, -q * 0.7))]
N(s, "HausDudo")
# Ivo: Laubhaufen mit Pilzdach und winziger Tür
PILZ = mat("PilzHut", (0.8, 0.26, 0.2)); PUNKT = mat("PilzPunkt", (0.97, 0.93, 0.85)); STIEL = mat("PilzFuss", (0.93, 0.86, 0.72))
s = [cyl(0.72, 1.3, (0, 0, 0.65), STIEL, 12, r2=0.6), kugel((0, 0, 1.32), 1.3, PILZ, 1, 1, 0.62), cyl(1.18, 0.1, (0, 0, 1.18), PUNKT, 14), box((0.5, 0.14, 0.8), (0, 0.66, 0.42), WD, 0.04), box((0.4, 0.16, 0.7), (0, 0.68, 0.4), SCHAL, 0.04), ico(0.035, (0.12, 0.78, 0.4), GOLD, 1), cyl(0.15, 0.1, (0.42, 0.52, 0.85), LICHT, 9, rot=(pi / 2, 0, -0.7))]
for a, z, r in ((0.4, 1.75, 0.16), (1.6, 1.9, 0.2), (2.7, 1.7, 0.17), (4.0, 1.85, 0.19), (5.2, 1.65, 0.16)):
    w = math.sqrt(max(0.0, 1 - ((z - 1.32) / 0.806) ** 2)) * 1.28
    s.append(kugel((w * math.cos(a), w * math.sin(a), z), r, PUNKT, 1, 1, 0.5))
for k in range(9):
    a = k * 0.7 + 1.9
    s.append(kugel((1.0 * math.cos(a), 0.95 * math.sin(a), 0.1), 0.34, LAUB if k % 2 else LAUB2, 1, 1, 0.6))
N(s, "HausIvo")
# Hanni: grüner Hügel mit runder Tür, Balkon-Bühne und Vorhang
s = [kugel((0, -0.3, 0.2), 1.55, MOOS, 1.0, 0.85, 1.05), cyl(0.62, 0.2, (0, 0.86, 0.72), WD, 14, rot=(pi / 2 - 0.12, 0, 0)), cyl(0.53, 0.24, (0, 0.88, 0.72), KL, 14, rot=(pi / 2 - 0.12, 0, 0)), ico(0.05, (0.32, 1.02, 0.72), GOLD, 1), cyl(0.95, 0.16, (0, 1.7, 0.08), WM, 14), cyl(0.88, 0.05, (0, 1.7, 0.175), WL, 14)]
for q in (-1, 1): s += [cyl(0.06, 1.9, (q * 0.95, 1.05, 0.95), WD, 7), cyl(0.13, 1.4, (q * 0.86, 1.05, 1.05), ROT, 8, r2=0.2), ico(0.09, (q * 0.95, 1.05, 1.95), GOLD, 1)]
s += [box((2.0, 0.1, 0.24), (0, 1.05, 1.78), ROT, 0.03)] + [kugel((-0.8 + k * 0.4, 1.09, 1.64), 0.12, ROT, 1.2, 0.5, 1) for k in range(5)]
for a, r in ((0.5, 1.2), (2.4, 1.15), (3.6, 1.2), (5.4, 1.1)): s += [ico(0.08, (r * math.cos(a), -0.3 + r * 0.85 * math.sin(a), 1.08), BL, 1), ico(0.035, (r * math.cos(a), -0.3 + r * 0.85 * math.sin(a), 1.16), GOLD, 1)]
N(s, "HausHanni")

# ---------------------------------------------------------------- Bühne: Plakat, Suchzettel, Lampen
s = [box((1.04, 0.06, 1.34), (0, 0, 0), WD, 0.02), box((0.94, 0.07, 1.24), (0, 0.005, 0), PAP), box((0.94, 0.074, 0.09), (0, 0.006, -0.5), ROT), box((0.94, 0.074, 0.05), (0, 0.006, 0.57), ROT)]
for q in (-1, 1): s.append(ico(0.03, (q * 0.42, 0.045, 0.57), GOLD, 1))
N(s, "KonzertPlakat")
s = [box((0.92, 0.05, 1.2), (0, 0, 0), WD, 0.02)] + [box((0.34, 0.07, 0.42), (x, 0.005, z), PAP, 0.0, rot=(0, r, 0)) for x, z, r in ((-0.22, 0.26, 0.06), (0.22, 0.24, -0.05), (0.0, -0.26, 0.03))] + [ico(0.025, (x, 0.05, z), ROT, 1) for x, z in ((-0.22, 0.44), (0.22, 0.42), (0.0, -0.08))]
N(s, "SuchBrett")
def stern(m, r=0.19, d=0.1):
    pts = [((r if k % 2 == 0 else r * 0.48) * math.sin(k * pi / 5), (r if k % 2 == 0 else r * 0.48) * math.cos(k * pi / 5)) for k in range(10)]
    return prism(pts, d, (0, 0, -0.32), m, plane='XZ')
N([cyl(0.012, 0.2, (0, 0, -0.08), WD, 5), stern(LICHT), cyl(0.05, 0.05, (0, 0, -0.14), GOLD, 7)], "SternAn")
N([cyl(0.012, 0.2, (0, 0, -0.08), WD, 5), stern(AUS), cyl(0.05, 0.05, (0, 0, -0.14), GOLD, 7)], "SternAus")

# ---------------------------------------------------------------- Klangwerkstatt: Bank mit Dach und Regal
s = [box((2.7, 0.75, 0.09), (0, 0.42, 0.86), WL, 0.02), box((2.5, 0.6, 0.06), (0, 0.42, 0.3), WM, 0.02), box((2.8, 0.1, 2.1), (0, -0.62, 1.05), WM, 0.02), box((2.8, 0.42, 0.06), (0, -0.4, 1.32), WL, 0.02), box((2.8, 0.42, 0.06), (0, -0.4, 1.86), WL, 0.02)]
for q in (-1, 1): s += [cyl(0.08, 0.84, (q * 1.2, 0.68, 0.42), WD, 7), cyl(0.08, 0.84, (q * 1.2, 0.16, 0.42), WD, 7), cyl(0.09, 2.5, (q * 1.42, 0.7, 1.25), RINDE, 8), cyl(0.09, 2.5, (q * 1.42, -0.66, 1.25), RINDE, 8), box((3.2, 1.05, 0.08), (0, 0.02 + q * 0.44, 2.72), (LILA if q > 0 else TUERK), 0.02, rot=(-q * 0.42, 0, 0))]
s += [box((0.26, 0.3, 0.2), (-1.05, 0.45, 1.0), EISEN, 0.03), cyl(0.05, 0.5, (0.95, 0.45, 0.94), WD, 7, rot=(0, pi / 2, 0.4)), box((0.4, 0.1, 0.06), (0.4, 0.55, 0.94), EISEN, 0.01, rot=(0, 0, 0.5))]
N(s, "Klangwerkstatt")
# Klavier, spielt man im Stehen. Tasten +Y, Höhe 0,82
s = [box((1.36, 0.42, 1.24), (0, -0.12, 0.62), KH, 0.03), box((1.44, 0.5, 0.07), (0, -0.12, 1.27), KHD, 0.02), box((1.36, 0.32, 0.1), (0, 0.22, 0.74), KHD, 0.02), box((1.2, 0.03, 0.4), (0, 0.095, 1.0), KHD, 0.01), box((0.6, 0.05, 0.3), (0, 0.13, 1.07), PAP, rot=(0.2, 0, 0))]
for q in (-1, 1): s += [cyl(0.05, 0.7, (q * 0.6, 0.3, 0.35), KHD, 8, r2=0.07), box((0.08, 0.34, 0.16), (q * 0.66, 0.22, 0.84), KH, 0.02)]
for k in range(14): s.append(box((0.08, 0.24, 0.04), (-0.55 + k * 0.0846, 0.23, 0.81), TASTE, 0.006))
for k in (0, 1, 3, 4, 5, 7, 8, 10, 11, 12): s.append(box((0.045, 0.14, 0.04), (-0.508 + k * 0.0846, 0.18, 0.84), SCHW, 0.006))
N(s, "KlangKlavier")
# Harfe zum Umhängen
s = [glied([(-0.26, 0, -0.4), (-0.3, 0, 0.0), (-0.22, 0, 0.42), (0.0, 0, 0.5), (0.24, 0, 0.32), (0.34, 0, 0.36)], [0.06, 0.05, 0.05, 0.045, 0.04, 0.03], KH, 8), glied([(-0.26, 0, -0.4), (0.05, 0, -0.1), (0.32, 0, 0.34)], [0.09, 0.075, 0.05], KHD, 8), ico(0.07, (0.36, 0, 0.38), GOLD, 1)]
for k in range(8):
    u = (k + 1) / 9.0
    x = -0.26 + 0.56 * u
    s.append(cyl(0.006, 0.78 * (1 - u) + 0.08, (x, 0, (-0.38 + 0.68 * u) + 0.5 * (0.78 * (1 - u) + 0.08)), SAITE, 4))
N(s, "KlangHarfe")
# Klangstäbe auf einem Rahmen, umgehängt
s = [box((0.86, 0.04, 0.05), (0, 0.12, -0.03), KHD, 0.01), box((0.86, 0.04, 0.05), (0, -0.1, -0.03), KHD, 0.01)]
for k in range(8): s.append(box((0.085, 0.4 - k * 0.026, 0.035), (-0.37 + k * 0.106, 0.01, 0.015), KH, 0.01))
N(s, "KlangStaebe")
# Waldhorn aus Holz
s = [glied([(0, 0.0, 0.3), (0.02, 0.03, 0.12), (-0.12, 0.08, -0.08), (0.04, 0.14, -0.2), (0.2, 0.18, -0.06), (0.16, 0.24, 0.12)], [0.028, 0.035, 0.045, 0.055, 0.07, 0.1], KH, 9), cyl(0.1, 0.2, (0.13, 0.3, 0.24), KH, 12, rot=(-0.7, -0.2, 0), r2=0.22), cyl(0.19, 0.03, (0.1, 0.38, 0.34), KHD, 12, rot=(-0.7, -0.2, 0)), cyl(0.04, 0.05, (0, -0.01, 0.33), GOLD, 8)]
N(s, "KlangHorn")

# ---------------------------------------------------------------- Band-Wagen: Kastenwagen mit rundem Dach, Fenstern, Bank hinten. Fährt nach +Y
s = [box((1.7, 3.6, 0.16), (0, 0, 0.78), WD, 0.03), box((1.66, 2.7, 1.25), (0, 0.2, 1.48), LILA, 0.04), box((1.72, 2.76, 0.12), (0, 0.2, 0.92), GOLD, 0.02), box((1.72, 2.76, 0.1), (0, 0.2, 2.1), GOLD, 0.02), cyl(0.98, 2.95, (0, 0.2, 1.98), TUERK, 16, rot=(pi / 2, 0, 0)), box((1.66, 2.7, 0.3), (0, 0.2, 1.98), LILA)]
s += [cyl(1.0, 0.1, (0, y, 1.98), GOLD, 16, rot=(pi / 2, 0, 0)) for y in (-1.22, 1.62)]
for q in (-1, 1):
    for y in (-0.55, 0.65): s += [box((0.08, 0.86, 0.74), (q * 0.83, y, 1.6), WEISS, 0.03), box((0.1, 0.7, 0.58), (q * 0.835, y, 1.6), SCHW, 0.02), box((0.16, 0.9, 0.07), (q * 0.9, y, 1.2), WM, 0.01)]
    s += [cyl(0.05, 0.3, (q * 0.72, 1.85, 1.95), WD, 6), ico(0.13, (q * 0.72, 1.85, 1.8), LICHT, 1), box((0.09, 1.5, 0.09), (q * 0.4, 2.45, 0.6), WM, 0.02)]
s += [box((0.7, 0.08, 1.05), (0, -1.17, 1.4), WM, 0.02), box((1.5, 0.45, 0.1), (0, -1.55, 0.98), WL, 0.02), box((1.2, 0.35, 0.08), (0, -1.78, 0.45), WM, 0.02), box((1.3, 0.5, 0.1), (0, 1.75, 1.1), WL, 0.02), cyl(0.12, 0.6, (0.5, -0.7, 3.0), EISEN, 8), cyl(0.18, 0.08, (0.5, -0.7, 3.32), EISEN, 8)]
N(s, "BandWagen")
s = [cyl(0.5, 0.09, (0, 0, 0), WD, 14, rot=(0, pi / 2, 0)), cyl(0.41, 0.1, (0, 0, 0), WL, 14, rot=(0, pi / 2, 0)), cyl(0.12, 0.2, (0, 0, 0), GOLD, 10, rot=(0, pi / 2, 0))] + [box((0.12, 0.09, 0.84), (0, 0, 0), ROT, 0.01, rot=(k * pi / 4, 0, 0)) for k in range(4)]
N(s, "BandRad")
export(os.path.join(M, "band7.glb"), out)
if VOR:
    os.makedirs(VOR, exist_ok=True)
    G = {"dachs": ["DachsKoerper", "DachsKopf", "DachsArmL", "DachsArmR"], "igel": ["IgelKoerper", "IgelKopf", "IgelArmL", "IgelArmR"], "hase": ["HasKoerper", "HasKopf", "HasArmL", "HasArmR"]}
    n = {o.name: o for o in out}
    drin = sum(G.values(), [])
    for k in G: render_icon(os.path.join(VOR, k + ".png"), [n[x] for x in G[k]], 300, (0.7, 1.6, 0.4))
    for o in out:
        if o.name not in drin: render_icon(os.path.join(VOR, o.name + ".png"), [o], 300, (0.9, 1.6, 0.6))
