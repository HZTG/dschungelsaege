# Update 198 Bandmitglieder für später (bandsuche.gd): Otter Olli (Banjo), Fledermaus Frieda (Glöckchen), Bär Basti (Tuba) und ihre Häuser im Wald.
# Dazu Koffer und Gepäck, die Schildkröte Trude der Band trägt (trudeband.gd). Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import glied, kugel
M = os.path.join(os.path.dirname(__file__), "..", "models")
W = os.path.join(os.path.dirname(__file__), "..", "icons")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
pi = math.pi
def m(n, c, *a, **k): return mat(n, c, *a, **k)
WL = m("WoodLight", (0.8, 0.58, 0.35)); WM = m("WoodMid", (0.64, 0.43, 0.25)); WD = m("WoodDark", (0.42, 0.27, 0.15)); RINDE = m("Bark", (0.43, 0.29, 0.18)); GOLD = m("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); GOLDD = m("GoldDunkel", (0.78, 0.52, 0.14), 0.4, 0.45); EISEN = m("Eisen", (0.35, 0.34, 0.36), 0.5, 0.5)
ROT = m("LackRot", (0.83, 0.24, 0.18)); LILA = m("LackLila", (0.5, 0.3, 0.72)); TUERK = m("LackTuerkis", (0.2, 0.68, 0.66)); WEISS = m("LackWeiss", (0.95, 0.92, 0.84)); LICHT = m("LampeGlow", (1.0, 0.86, 0.5), emit=(1.0, 0.72, 0.3)); MOOS = m("Moos", (0.36, 0.55, 0.2)); FELS = m("Felsen", (0.55, 0.54, 0.56)); FELSD = m("FelsenDunkel", (0.4, 0.39, 0.42)); DUNKEL = m("LochDunkel", (0.08, 0.06, 0.08))
AUGE = m("Pupil", (0.04, 0.03, 0.04)); AW = m("EyeWhite", (0.97, 0.96, 0.93)); NASE = m("Schnute", (0.12, 0.08, 0.09)); WANGE = m("Wange", (0.95, 0.55, 0.5)); MUND = m("Mund", (0.5, 0.14, 0.14)); LEDER = m("Leather", (0.42, 0.24, 0.1))
out = []
def N(s, name, origin=(0, 0, 0)): out.append(join(s, name, origin=origin))
def augen(x, y, z, r=0.075):
    s = []
    for q in (-1, 1): s += [ico(r * 1.35, (q * x, y - 0.02, z), AW, 2, (1, 0.7, 1.12)), ico(r, (q * x * 0.96, y + 0.045, z), AUGE, 2, (0.9, 0.55, 1.05)), ico(r * 0.34, (q * x * 0.96 + r * 0.3, y + 0.09, z + r * 0.4), AW, 1)]
    return s

# ---------------------------------------------------------------- Otter Olli: lang und schmal, blaue Mütze, dicker Schwanz
OF = m("FellOtter", (0.5, 0.33, 0.2)); OH = m("FellOtterHell", (0.86, 0.7, 0.5)); MU = m("StoffMuetze", (0.2, 0.42, 0.78)); MD = m("StoffMuetzeD", (0.95, 0.93, 0.88))
s = [glied([(0, 0, 0.1), (0, 0.02, 0.4), (0, 0, 0.7), (0, 0, 0.88)], [0.26, 0.29, 0.24, 0.17], OF, 10), glied([(0, 0.14, 0.14), (0, 0.16, 0.42), (0, 0.12, 0.74)], [0.17, 0.2, 0.13], OH, 9), glied([(0, -0.2, 0.18), (0, -0.55, 0.12), (0.12, -0.9, 0.2)], [0.14, 0.11, 0.04], OF, 8)]
for q in (-1, 1): s += [kugel((q * 0.16, 0.14, 0.06), 0.11, OF, 0.95, 1.6, 0.6)]
s += [cyl(0.2, 0.09, (0, 0.0, 0.86), MU, 10, r2=0.18), box((0.1, 0.05, 0.2), (-0.13, 0.19, 0.76), MU, 0.02, rot=(0.15, -0.15, 0))]
N(s, "OtterKoerper")
s = [kugel((0, 0.02, 1.1), 0.27, OF, 1.08, 0.98, 0.9), kugel((0, 0.23, 1.02), 0.14, OH, 1.35, 0.85, 0.75), ico(0.055, (0, 0.36, 1.08), NASE, 2, (1.3, 0.8, 0.9)), kugel((0, 0.325, 0.955), 0.04, MUND, 1.3, 0.5, 0.7)]
for q in (-1, 1): s += [kugel((q * 0.25, -0.02, 1.2), 0.065, OF, 1, 0.6, 1), ico(0.045, (q * 0.2, 0.22, 1.01), WANGE, 1, (1, 0.5, 0.7))] + [glied([(q * 0.12, 0.32, 1.0 + 0.03 * k), (q * 0.34, 0.3, 0.99 + 0.06 * k)], [0.008, 0.004], NASE, 4) for k in (-1, 0, 1)]
s += augen(0.12, 0.22, 1.16, 0.055) + [cyl(0.25, 0.1, (0, 0, 1.29), MD, 12, r2=0.24), kugel((0, -0.02, 1.36), 0.23, MU, 1, 1, 0.75), ico(0.07, (0, -0.02, 1.55), MD, 2)]
N(s, "OtterKopf", (0, 0, 0.86))
for q, nm in ((-1, "OtterArmL"), (1, "OtterArmR")):
    e = (-0.42, 0.34, 0.78) if q < 0 else (0.12, 0.42, 0.52)
    N([glied([(q * 0.21, 0.02, 0.76), (q * 0.36, 0.18, 0.62), e], [0.085, 0.075, 0.055], OF, 8), kugel(e, 0.07, OF)], nm, (q * 0.21, 0.02, 0.76))
# Haus: Biberburg aus Treibholz mit Steg, Fass und Wäscheleine
s = [kugel((0, -0.1, 0.35), 1.25, WD, 1.0, 0.95, 1.1), cyl(0.5, 0.2, (0, 0.93, 0.62), WM, 12, rot=(pi / 2 - 0.15, 0, 0)), cyl(0.41, 0.24, (0, 0.95, 0.62), DUNKEL, 12, rot=(pi / 2 - 0.15, 0, 0)), box((1.0, 1.0, 0.1), (0, 1.55, 0.12), WL, 0.02)]
for k in range(16):
    a = k * 0.83; r = 0.95 - 0.35 * (k % 3) / 3; z = 0.3 + 0.27 * (k % 4)
    if abs(math.sin(a) - 1) > 0.25: s.append(cyl(0.075, 1.25, (r * math.cos(a), r * 0.9 * math.sin(a) - 0.1, z + 0.12), (WM, WL, RINDE)[k % 3], 6, rot=(pi / 2 - 0.5 + 0.3 * (k % 3), 0.3 * (k % 2), a)))
s += [cyl(0.27, 0.62, (1.25, 0.75, 0.31), WM, 11, r2=0.25), cyl(0.285, 0.05, (1.25, 0.75, 0.16), EISEN, 11), cyl(0.28, 0.05, (1.25, 0.75, 0.46), EISEN, 11), ico(0.12, (0.0, -0.1, 1.78), LICHT, 2), cyl(0.03, 0.4, (0, -0.1, 1.6), EISEN, 6)]
s += [box((0.32, 0.03, 0.42), (-0.72, 0.92, 1.02), MU, 0.0, rot=(0, 0.05, 0)), box((0.2, 0.03, 0.3), (-1.08, 0.92, 1.05), ROT, 0.0, rot=(0, -0.06, 0)), cyl(0.05, 1.5, (-1.35, 0.92, 0.75), WD, 7), glied([(-1.35, 0.92, 1.42), (-0.9, 0.92, 1.24), (-0.45, 0.85, 1.28)], [0.012] * 3, WL, 4)]
N(s, "HausOlli")

# ---------------------------------------------------------------- Fledermaus Frieda: klein, große Ohren, Flügel als Arme, Glöckchen in den Händen
FF = m("FellFleder", (0.42, 0.32, 0.52)); FFH = m("FellFlederHell", (0.68, 0.56, 0.76)); FL = m("FluegelLila", (0.6, 0.4, 0.68)); SCHL = m("StoffSchleife", (0.95, 0.45, 0.6))
s = [kugel((0, 0, 0.42), 0.25, FF, 1.0, 0.92, 1.15), kugel((0, 0.09, 0.4), 0.2, FFH, 0.9, 0.85, 1.05)]
for q in (-1, 1): s += [glied([(q * 0.1, 0.02, 0.2), (q * 0.1, 0.03, 0.08), (q * 0.1, 0.1, 0.01)], [0.045, 0.04, 0.025], FF, 6)]
N(s, "FlederKoerper")
s = [kugel((0, 0.01, 0.86), 0.26, FF, 1.08, 0.95, 0.92), kugel((0, 0.2, 0.79), 0.11, FFH, 1.2, 0.8, 0.75), ico(0.04, (0, 0.31, 0.83), NASE, 1, (1.3, 0.8, 0.8)), kugel((0, 0.285, 0.735), 0.045, MUND, 1.3, 0.5, 0.7)]
for q in (-1, 1): s += [prism([(q * 0.06, 0), (q * 0.27, -0.03), (q * 0.34, 0.4), (q * 0.2, 0.34)][::1 if q > 0 else -1], 0.07, (0, -0.02, 1.0), FF, 0.01, plane='XZ'), prism([(q * 0.11, 0.05), (q * 0.24, 0.03), (q * 0.29, 0.3), (q * 0.2, 0.26)][::1 if q > 0 else -1], 0.04, (0, 0.03, 1.0), SCHL, 0.0, plane='XZ'), box((0.02, 0.03, 0.05), (q * 0.05, 0.29, 0.715), AW), ico(0.04, (q * 0.2, 0.2, 0.79), WANGE, 1, (1, 0.5, 0.7))]
s += augen(0.12, 0.19, 0.93, 0.062) + [kugel((q * 0.07 + 0.2, 0.1, 1.08), 0.07, SCHL, 1.2, 0.6, 0.9) for q in (-1, 1)] + [ico(0.035, (0.2, 0.14, 1.08), GOLD, 1)]
N(s, "FlederKopf", (0, 0, 0.66))
for q, nm in ((-1, "FlederArmL"), (1, "FlederArmR")):
    p = [(0.2, 0.6), (0.42, 0.78), (0.78, 0.66), (0.66, 0.5), (0.62, 0.32), (0.48, 0.38), (0.36, 0.2), (0.27, 0.32)]
    s = [prism([(q * a, b) for a, b in (p if q > 0 else p[::-1])], 0.025, (0, -0.02, 0), FL, 0.0, plane='XZ'), glied([(q * 0.2, 0, 0.6), (q * 0.42, 0, 0.78), (q * 0.78, 0, 0.66)], [0.035, 0.03, 0.02], FF, 6), glied([(q * 0.42, 0, 0.78), (q * 0.6, 0, 0.32)], [0.018, 0.01], FF, 5), glied([(q * 0.42, 0.0, 0.78), (q * 0.42, 0.12, 0.8)], [0.03, 0.025], FF, 6)]
    s += [cyl(0.02, 0.1, (q * 0.42, 0.13, 0.76), WD, 6), cyl(0.085, 0.13, (q * 0.42, 0.13, 0.66), GOLD, 10, r2=0.035), cyl(0.095, 0.02, (q * 0.42, 0.13, 0.595), GOLDD, 10), ico(0.03, (q * 0.42, 0.13, 0.575), EISEN, 1)]
    N(s, nm, (q * 0.2, 0, 0.6))
# Trapez, an dem sie über der Bühne hängt (oben 0)
N([cyl(0.03, 0.62, (0, 0, -0.3), WL, 8, rot=(0, pi / 2, 0))] + [cyl(0.012, 0.32, (q * 0.27, 0, -0.15), WD, 5) for q in (-1, 1)], "FlederTrapez")
# Haus: alter Glockenturm aus Holz auf Steinen, oben hängt eine Glocke
s = [box((1.5, 1.5, 0.35), (0, 0, 0.17), FELS, 0.06), box((1.3, 1.3, 1.5), (0, 0, 1.05), WM, 0.03, taper=(0.86, 0.86)), box((0.56, 0.1, 0.95), (0, 0.64, 0.8), WD, 0.02, rot=(0.06, 0, 0)), box((0.44, 0.12, 0.83), (0, 0.65, 0.77), LILA, 0.02, rot=(0.06, 0, 0)), ico(0.04, (0.14, 0.73, 0.77), GOLD, 1), box((1.24, 1.24, 0.1), (0, 0, 1.84), WD, 0.02), cyl(1.12, 0.85, (0, 0, 3.05), LILA, 4, rot=(0, 0, pi / 4), r2=0.02), ico(0.09, (0, 0, 3.5), GOLD, 2), cyl(0.3, 0.42, (0, 0, 2.28), GOLD, 12, r2=0.13), cyl(0.33, 0.05, (0, 0, 2.08), GOLDD, 12), ico(0.07, (0, 0, 2.03), EISEN, 1)]
for a in (-1, 1):
    for b in (-1, 1): s.append(box((0.11, 0.11, 0.85), (a * 0.5, b * 0.5, 2.25), WD, 0.01))
    s += [box((0.05, 1.32, 0.09), (a * 0.62, 0, 0.75), WL, 0.0), cyl(0.14, 0.08, (a * 0.5, 0.62, 1.4), LICHT, 5, rot=(pi / 2, 0, 0))]
N(s, "HausFrieda")

# ---------------------------------------------------------------- Bär Basti: dick, freundlich, grüne Hosenträger, winziger Hut
BF = m("FellBaer", (0.45, 0.28, 0.16)); BH = m("FellBaerHell", (0.78, 0.58, 0.38)); HOSE = m("StoffHose", (0.32, 0.45, 0.28)); HUT = m("StoffHut", (0.75, 0.22, 0.2))
s = [kugel((0, 0, 0.72), 0.56, BF, 1.05, 0.95, 1.12), kugel((0, 0.16, 0.74), 0.45, BH, 0.9, 0.86, 1.05), glied([(0, 0, 0.18), (0, 0, 0.44), (0, 0, 0.6)], [0.44, 0.56, 0.55], HOSE, 12), kugel((0, -0.52, 0.42), 0.12, BF)]
for q in (-1, 1): s += [kugel((q * 0.26, 0.12, 0.1), 0.19, BF, 0.95, 1.4, 0.62), glied([(q * 0.28, 0.44, 0.55), (q * 0.27, 0.42, 0.9), (q * 0.25, 0.1, 1.24), (q * 0.25, -0.35, 1.05), (q * 0.24, -0.5, 0.6)], [0.045] * 5, HOSE, 6), ico(0.05, (q * 0.28, 0.5, 0.6), GOLD, 1)]
N(s, "BaerKoerper")
s = [kugel((0, 0.03, 1.48), 0.4, BF, 1.08, 0.95, 0.92), kugel((0, 0.36, 1.37), 0.18, BH, 1.25, 0.9, 0.8), ico(0.08, (0, 0.52, 1.44), NASE, 2, (1.3, 0.8, 0.85)), kugel((0, 0.5, 1.29), 0.06, MUND, 1.3, 0.5, 0.7)]
for q in (-1, 1): s += [kugel((q * 0.34, -0.02, 1.78), 0.13, BF, 1, 0.6, 1), kugel((q * 0.34, 0.04, 1.78), 0.08, BH, 1, 0.6, 1), ico(0.065, (q * 0.28, 0.32, 1.35), WANGE, 1, (1, 0.5, 0.7))]
s += augen(0.17, 0.34, 1.57, 0.07) + [cyl(0.2, 0.03, (0.06, 0, 1.86), HUT, 12, rot=(0, 0.12, 0)), cyl(0.12, 0.17, (0.07, 0, 1.94), HUT, 10, rot=(0, 0.12, 0), r2=0.1), cyl(0.125, 0.045, (0.065, 0, 1.89), GOLD, 10, rot=(0, 0.12, 0))]
N(s, "BaerKopf", (0, 0, 1.16))
for q, nm in ((-1, "BaerArmL"), (1, "BaerArmR")):
    e = (q * 0.34, 0.64, 0.85) if q > 0 else (-0.42, 0.6, 0.72)
    N([glied([(q * 0.46, 0.02, 1.06), (q * 0.66, 0.24, 0.85), e], [0.17, 0.15, 0.12], BF, 8), kugel(e, 0.13, BF)], nm, (q * 0.46, 0.02, 1.06))
# Tuba: Rohrschlaufe, Ventile, großer Trichter schräg nach oben. Mundstück bei (0, 0.6, 1.3) vor dem Bären
s = [glied([(0.0, 0.62, 1.3), (0.12, 0.72, 1.22), (0.26, 0.76, 1.0), (0.2, 0.78, 0.62), (0.0, 0.8, 0.46), (-0.22, 0.78, 0.6), (-0.3, 0.76, 0.95), (-0.37, 0.715, 1.47)], [0.025, 0.035, 0.05, 0.065, 0.075, 0.085, 0.1, 0.135], GOLD, 10), cyl(0.13, 0.42, (-0.43, 0.7, 1.62), GOLD, 14, rot=(0.1, -0.3, 0), r2=0.36), cyl(0.375, 0.04, (-0.495, 0.68, 1.82), GOLDD, 14, rot=(0.1, -0.3, 0)), cyl(0.3, 0.02, (-0.5, 0.677, 1.845), DUNKEL, 14, rot=(0.1, -0.3, 0)), cyl(0.045, 0.04, (0, 0.6, 1.31), GOLDD, 8, rot=(pi / 2, 0, 0))]
s += [cyl(0.045, 0.34, (0.0 + 0.1 * k, 0.8, 0.78), GOLDD, 8) for k in (-1, 0, 1)] + [cyl(0.028, 0.06, (0.0 + 0.1 * k, 0.8, 0.97), WEISS, 8) for k in (-1, 0, 1)] + [glied([(-0.24, 0.8, 0.72), (0.0, 0.81, 0.66), (0.2, 0.8, 0.72)], [0.035] * 3, GOLD, 7)]
N(s, "Tuba")
# Haus: Höhle aus Felsen mit Moos, Honigtöpfe davor
s = [kugel((0, -0.35, 0.55), 1.45, FELS, 1.05, 0.85, 1.05), kugel((-1.0, 0.0, 0.35), 0.75, FELSD, 1, 0.9, 1.1), kugel((1.05, -0.05, 0.3), 0.7, FELSD, 1, 0.9, 1), kugel((0, -0.45, 1.5), 0.95, MOOS, 1.15, 0.9, 0.55), cyl(0.72, 0.5, (0, 0.72, 0.62), DUNKEL, 12, rot=(pi / 2 - 0.12, 0, 0))]
for k in range(9):
    a = -0.35 + k * (pi + 0.7) / 8; s.append(kugel((0.8 * math.cos(a), 0.95 - 0.08 * math.sin(a), 0.62 + 0.8 * math.sin(a)), 0.2, FELSD if k % 2 else FELS, 1, 0.9, 0.9))
TOPF = m("TopfTon", (0.75, 0.42, 0.24)); HONIG = m("Honig", (1.0, 0.66, 0.12), emit=(0.25, 0.12, 0.0))
for x, y, r in ((1.05, 0.95, 0.24), (1.42, 0.62, 0.19), (1.45, 1.1, 0.16)): s += [kugel((x, y, r), r, TOPF, 1, 1, 1.05), cyl(r * 0.72, r * 0.3, (x, y, r * 2.0), TOPF, 10), cyl(r * 0.6, r * 0.32, (x, y, r * 2.03), HONIG, 10)]
s += [box((0.7, 0.06, 0.3), (0, 0.98, 1.72), WL, 0.02, rot=(-0.1, 0, 0.03)), box((0.36, 0.08, 0.05), (0, 1.0, 1.72), GOLDD, 0.01, rot=(-0.1, 0, 0.03))]
N(s, "HausBasti")

# ---------------------------------------------------------------- Gepäck der Band für Trudes Panzer (Ursprung unten in der Mitte)
STOFF = m("StoffDecke", (0.72, 0.22, 0.24)); STOFFG = m("StoffDeckeGelb", (0.96, 0.76, 0.28))
N([box((1.0, 0.62, 0.62), (0, 0, 0.31), LILA, 0.04), box((1.06, 0.68, 0.07), (0, 0, 0.6), GOLD, 0.01), box((1.06, 0.68, 0.07), (0, 0, 0.03), GOLD, 0.01), cyl(0.2, 0.04, (0, 0.32, 0.31), DUNKEL, 14, rot=(pi / 2, 0, 0)), cyl(0.08, 0.06, (0, 0.32, 0.31), GOLD, 10, rot=(pi / 2, 0, 0))] + [ico(0.045, (q * 0.44, 0.33, z), GOLD, 1) for q in (-1, 1) for z in (0.12, 0.5)], "GepaeckBox")
N([cyl(0.42, 0.34, (0, 0, 0.17), ROT, 14), cyl(0.44, 0.05, (0, 0, 0.32), GOLD, 14), cyl(0.44, 0.05, (0, 0, 0.03), GOLD, 14), cyl(0.4, 0.03, (0, 0, 0.35), WEISS, 14), cyl(0.27, 0.26, (0.03, 0.02, 0.49), TUERK, 12), cyl(0.29, 0.04, (0.03, 0.02, 0.61), GOLD, 12), cyl(0.25, 0.03, (0.03, 0.02, 0.63), WEISS, 12)], "GepaeckTrommeln")
N([box((0.3, 0.2, 0.72), (0, 0, 0.38), LEDER, 0.09, seg=2), box((0.42, 0.21, 0.4), (0, 0, 0.24), LEDER, 0.12, seg=2), box((0.14, 0.17, 0.62), (0, 0, 0.95), LEDER, 0.05), box((0.32, 0.23, 0.05), (0, 0, 0.42), GOLD, 0.01), box((0.17, 0.2, 0.05), (0, 0, 0.92), GOLD, 0.01)], "GepaeckKoffer")
N([cyl(0.16, 1.3, (0, 0, 0.16), STOFF, 10, rot=(0, pi / 2, 0)), cyl(0.165, 0.07, (-0.4, 0, 0.16), STOFFG, 10, rot=(0, pi / 2, 0)), cyl(0.165, 0.07, (0.4, 0, 0.16), STOFFG, 10, rot=(0, pi / 2, 0))], "GepaeckVorhang")
export(os.path.join(M, "band198.glb"), out)
d = {o.name: o for o in out}
def bild(nm, teile, dir_=(0.35, 1.7, 0.35)):
    from PIL import Image
    p = os.path.join(W, nm + ".png"); render_icon(p, [d[t] for t in teile], 256, cam_dir=dir_)
    b = Image.open(p).convert("RGBA"); b = b.crop(b.getbbox()); g = int(max(b.size) * 1.04); q = Image.new("RGBA", (g, g)); q.paste(b, ((g - b.size[0]) // 2, (g - b.size[1]) // 2)); q.resize((128, 128), Image.LANCZOS).save(p)
bild("bm_olli", ["OtterKopf"]); bild("bm_frieda", ["FlederKopf"]); bild("bm_basti", ["BaerKopf"]); bild("mu_tuba", ["Tuba"], (-0.5, 1.7, 0.4))
if VOR:
    os.makedirs(VOR, exist_ok=True)
    for nm, t in (("Olli", ["OtterKoerper", "OtterKopf", "OtterArmL", "OtterArmR"]), ("Frieda", ["FlederKoerper", "FlederKopf", "FlederArmL", "FlederArmR"]), ("Basti", ["BaerKoerper", "BaerKopf", "BaerArmL", "BaerArmR", "Tuba"]), ("H1", ["HausOlli"]), ("H2", ["HausFrieda"]), ("H3", ["HausBasti"]), ("G1", ["GepaeckBox"]), ("G2", ["GepaeckTrommeln"]), ("G3", ["GepaeckKoffer"])):
        render_icon(os.path.join(VOR, nm + ".png"), [d[x] for x in t], 300, (0.6, 1.6, 0.45))
