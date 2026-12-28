# Update 213 Camp: Nachtwächter, Fundbüro mit Verwalter, Vorarbeiter-Huhn, Camp-Katze, Vogelscheuche aus Stroh, Plakat-Ständer,
# Bett-Baum, Statuen-Sockel mit Blumen, Riesenmond und zwölf Marotten-Dinge für die Helfer.
# Blender: z oben, Vorderseite +Y (= Godot -Z). Aufruf: python art/camp213.py [Bilderordner]
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr, blatt, kreis
from mathutils import Vector
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
pi = math.pi
random.seed(213)
SKIN = pm("Skin"); GOLD = pm("Gold"); PUP = pm("Pupil"); AUGW = pm("EyeWhite")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
ROT = mat("StoffRot", (0.8, 0.24, 0.17)); GELB = mat("StoffGelb", (0.93, 0.74, 0.25)); GRUEN = mat("StoffGruen", (0.28, 0.5, 0.3)); BLAU = mat("StoffBlau", (0.18, 0.32, 0.58))
LILA = mat("StoffLila", (0.55, 0.36, 0.66)); WEISS = mat("HemdWeiss", (0.93, 0.91, 0.84)); ROSA = mat("WesteRosa", (0.9, 0.5, 0.56))
STEIN = mat("Stone", (0.6, 0.6, 0.57)); STEIN2 = mat("StoneHell", (0.72, 0.72, 0.68)); LAUB = mat("LeafGruen", (0.33, 0.6, 0.24)); LAUB2 = mat("LeafHell", (0.5, 0.72, 0.28))
STROH = mat("Stroh", (0.93, 0.76, 0.36)); STROH2 = mat("StrohDunkel", (0.8, 0.6, 0.24)); SACK = mat("Sackleinen", (0.78, 0.66, 0.47)); NAHT = mat("Naht", (0.3, 0.2, 0.13))
BLECH = mat("TopfBlech", (0.55, 0.58, 0.62), 0.7, 0.4); LICHT = mat("LichtWarm", (1.0, 0.82, 0.42), emit=(1.0, 0.7, 0.3)); STIEFEL = mat("Stiefel", (0.3, 0.2, 0.12))
RINDE = mat("Bark", (0.42, 0.28, 0.17)); HOLZ = mat("Stirnholz", (0.82, 0.64, 0.4)); PAPIER = mat("Papier", (0.96, 0.92, 0.8))
parts = []


def fig(name, hose, hemd, haut, extra, arm_mat, g=1.0, form=None, schuh=STIEFEL, rock=None, art="lang", **k):
    f = Figur(g, **(form or {}))
    beine(f, hose, schuh=schuh); rumpf(f, hemd, hose, rock=rock); arme(f, arm_mat, haut, art); kopf(f, haut, **k); extra(f)
    parts.extend(f.fertig({"Torso": name, "Head": name + "Kopf", "ArmL": name + "ArmL", "ArmR": name + "ArmR", "LegL": name + "BeinL", "LegR": name + "BeinR"}).values())


# ---- Nachtwächter Alwin: Schlafmütze, langer Schal, Umhang, Laterne am Stock, Horn
MANTEL = mat("MantelNacht", (0.2, 0.26, 0.45)); KRAGEN = mat("MantelHell", (0.36, 0.44, 0.68))
def waechter(f):
    f.add("Torso", schale(f, MANTEL, 0.52, 1.24, 0.05, bogen=(pi - 0.55, 2 * pi + 0.55), n=9), schale(f, KRAGEN, 1.04, 1.27, 0.085, n=11))
    f.add("Torso", loft_z([(1.2, 0.22, 0.21, 0.2, 0), (1.28, 0.23, 0.22, 0.21, 0), (1.35, 0.19, 0.19, 0.18, 0)], ROT, 11), keil((0.13, 0.05, 0.5), (0.13, 0.27, 0.98), ROT, (0.9, 1), rot=(0.12, 0, -0.05)))
    for z in (0.82, 0.92): f.add("Torso", box((0.135, 0.055, 0.035), (0.13, 0.278 - (0.98 - z) * 0.1, z), GELB, rot=(0.12, 0, 0)))
    f.add("Torso", rohr([(-0.2, 0.24, 0.72), (-0.11, 0.3, 0.68), (0.0, 0.29, 0.72), (0.03, 0.27, 0.82)], [0.025, 0.035, 0.05, 0.085], GOLD, 8))
    f.add("Head", dreh([(0.0, H + 0.13), (0.285, H + 0.13), (0.3, H + 0.17), (0.285, H + 0.22), (0.0, H + 0.23)], WEISS, 12))
    f.add("Head", rohr([(0, 0, H + 0.2), (0, -0.02, H + 0.36), (0.1, -0.05, H + 0.5), (0.27, -0.06, H + 0.5), (0.38, -0.05, H + 0.36)], [0.265, 0.215, 0.15, 0.085, 0.035], BLAU, 10), kugel((0.39, -0.05, H + 0.29), 0.085, WEISS))
fig("Nachtwaechter", BLAU, WEISS, SKIN, waechter, MANTEL, 1.0, dict(bauch=0.08, brust=0.31, taille=0.3, huefte=0.28), haar=pm("HairGrau"), haarstil="kurz",
    bart=pm("HairGrau"), bartstil="schnauzer", blick="freundlich", mund="laecheln", wangen=True, alt=True)
# Laterne am Stock: Ursprung = Faust, Stock nach vorn, Laterne hängt vorn
o = [rohr([(0, -0.35, -0.08), (0, 0.3, 0.05), (0, 0.72, 0.24)], [0.028, 0.026, 0.022], WD, 6), cyl(0.008, 0.12, (0, 0.7, 0.18), BLECH, 5)]
o += [dreh([(0.0, 0.13), (0.03, 0.13), (0.13, 0.06), (0.13, 0.04), (0.0, 0.04)], BLECH, 8, loc=(0, 0.7, 0)), dreh([(0.0, -0.24), (0.12, -0.24), (0.12, -0.2), (0.0, -0.2)], BLECH, 8, loc=(0, 0.7, 0)), dreh([(0.0, -0.2), (0.085, -0.2), (0.1, -0.08), (0.085, 0.04), (0.0, 0.04)], LICHT, 8, loc=(0, 0.7, 0))]
o += [cyl(0.009, 0.25, (0.115 * math.cos(a), 0.7 + 0.115 * math.sin(a), -0.08), BLECH, 4) for a in [pi / 4 + k * pi / 2 for k in range(4)]]
parts.append(join(o, "NwLaterne"))

# ---- Fundbüro-Verwalter Zacharias: drei Hüte übereinander, zwei verschiedene Schuhe, Weste voller Anhänger
def verwalter(f):
    f.add("Torso", schale(f, LILA, 0.58, 1.2, 0.024, bogen=(pi - 1.0, 2 * pi + 1.0), n=9))
    for i, (x, z, m) in enumerate([(-0.24, 1.0, GOLD), (-0.2, 0.86, ROT), (0.24, 1.02, PAPIER), (0.2, 0.88, GOLD), (-0.23, 0.74, PAPIER), (0.22, 0.74, BLAU)]): f.add("Torso", auf(f.rumpf_obj, x, z, (0.07, 0.07, 0.09), m, rot=0.3 * (-1) ** i))
    f.add("Torso", keil((0.2, 0.05, 0.1), (0, 0.23, 1.22), GELB, (0.5, 1)), kugel((0, 0.25, 1.2), 0.04, ROT))
    f.add("Head", *brille(mat("Glas", (0.75, 0.88, 0.95)), GOLD, f.kopf_obj))
    for a in hut(0.36, 0.23, 0.17, GRUEN, ROT): f.add("Head", a)
    for a in hut(0.27, 0.19, 0.2, mat("HutSchwarz", (0.17, 0.15, 0.22)), GELB, z0=H + 0.35, kipp=0.0): f.add("Head", a)
    f.add("Head", *[p for p in hut(0.2, 0.13, 0.12, ROT, WEISS, z0=H + 0.56)])
fig("Verwalter", mat("HoseBeige", (0.7, 0.6, 0.42)), WEISS, pm("SkinHell"), verwalter, WEISS, 1.0, dict(schulter=0.27, brust=0.26, taille=0.22, huefte=0.23), schuh=ROT, haar=pm("HairWeiss"), haarstil="kurz",
    bart=pm("HairWeiss"), bartstil="zwirbel", blick="schlau", mund="schief", alt=True)

# ---- Das vollgestopfte Regal (5.6 breit, Vorderseite +Y), Dach, Theke
o = [box((5.7, 0.12, 2.9), (0, -0.95, 1.5), WM, 0.02)]
for x in (-2.8, -0.95, 0.95, 2.8): o.append(box((0.14, 1.0, 3.0 if abs(x) > 2 else 2.7), (x, -0.45, 1.5 if abs(x) > 2 else 1.35), WD, 0.02))
for z in (0.12, 0.98, 1.84, 2.7): o.append(box((5.6, 0.98, 0.09), (0, -0.45, z), WL, 0.015))
for s in (-1, 1): o.append(box((6.3, 1.05, 0.1), (0, -0.45 + s * 0.46, 3.18 - 0.0), ROT if s > 0 else GRUEN, 0.02, rot=(-s * 0.42, 0, 0)))
for i in range(9): o.append(box((0.35, 1.1, 0.03), (-2.8 + i * 0.7, 0.03, 3.245), WEISS if i % 2 else ROT, rot=(-0.42, 0, 0)))
for x in (-2.8, 2.8): o.append(prism([(-1.35, 3.0), (0.45, 3.0), (-0.45, 3.4)], 0.1, (x, 0, 0), WM, plane='YZ'))
# Krempel in jedem Fach (deterministisch): Kisten, Hüte, Stiefel, Uhr, Schirm, Töpfe, Bücher, Stämme, Teddy, Ball, Ente
def stamm_(x, z, l=0.8, r=0.13, y=-0.4): return [cyl(r, l, (x, y, z + r), RINDE, 8, rot=(pi / 2, 0, 0)), cyl(r * 0.88, 0.02, (x, y + l / 2 + 0.004, z + r), HOLZ, 8, rot=(pi / 2, 0, 0))]
def stiefel_(x, z, m, y=-0.2): return [rohr([(x, y - 0.12, z + 0.34), (x, y - 0.12, z + 0.1)], [0.085, 0.09], m, 8), keil((0.17, 0.34, 0.13), (x, y - 0.03, z + 0.065), m, (1, 1))]
def huete_(x, z, m, b, y=-0.3): return [dreh([(0, 0), (0.24, 0), (0.24, 0.025), (0.14, 0.03), (0.125, 0.17), (0, 0.185)], m, 10, loc=(x, y, z)), dreh([(0.0, 0.03), (0.148, 0.03), (0.143, 0.07), (0.0, 0.07)], b, 10, loc=(x, y, z))]
def kiste_(x, z, s, m, y=-0.4): return [box((s, s, s * 0.8), (x, y, z + s * 0.4), m, 0.015), box((s * 1.02, 0.03, 0.05), (x, y + s / 2, z + s * 0.55), WD)]
def buch_(x, z, n): return [box((0.08, 0.34, 0.4 - 0.05 * (i % 3)), (x + i * 0.09, -0.35, z + 0.2 - 0.025 * (i % 3)), [ROT, BLAU, GELB, GRUEN, LILA][i % 5], 0.006, rot=(0, 0.12 if i == n - 1 else 0, 0)) for i in range(n)]
F0, F1, F2, F3 = 0.17, 1.03, 1.89, 2.75
for i in range(3): o += stamm_(-2.45 + i * 0.29, F0)
for i in range(2): o += stamm_(-2.3 + i * 0.29, F0 + 0.23)
o += kiste_(-1.35, F0, 0.55, WL) + stiefel_(-1.45, F0 + 0.44, ROT, -0.3) + stiefel_(-1.2, F0 + 0.44, GRUEN, -0.34)
o += [knolle((-0.35, -0.35, F0 + 0.34), 0.38, 0.34, 0.36, SACK, 10), rohr([(-0.35, -0.35, F0 + 0.62), (-0.33, -0.34, F0 + 0.78)], [0.1, 0.16], SACK, 8), kugel((0.45, -0.25, F0 + 0.21), 0.24, ROT), kugel((0.45, -0.24, F0 + 0.21), 0.243, WEISS, 0.3, 1, 1)]
o += kiste_(1.45, F0, 0.62, mat("KisteBlau", (0.35, 0.52, 0.66))) + [dreh([(0, 0), (0.16, 0), (0.2, 0.26), (0.18, 0.26), (0.15, 0.04), (0, 0.04)], BLECH, 10, loc=(2.3, -0.3, F0))] + huete_(1.45, F0 + 0.5, GELB, ROT) + stamm_(2.35, F0 + 0.28, 0.6, 0.1)
o += buch_(-2.6, F1, 7) + [dreh([(0, 0), (0.24, 0), (0.24, 0.07), (0, 0.07)], GOLD, 14, loc=(-1.4, -0.12, F1 + 0.3), rot=(-pi / 2, 0, 0)), dreh([(0, 0), (0.2, 0), (0.2, 0.012), (0, 0.012)], PAPIER, 14, loc=(-1.4, -0.045, F1 + 0.3), rot=(-pi / 2, 0, 0)), box((0.02, 0.02, 0.15), (-1.4, -0.03, F1 + 0.36), PUP), box((0.11, 0.02, 0.02), (-1.36, -0.03, F1 + 0.3), PUP), box((0.3, 0.2, 0.08), (-1.4, -0.16, F1 + 0.04), WD)]
TED = mat("TeddyFell", (0.72, 0.5, 0.28)); TED2 = mat("TeddyHell", (0.9, 0.74, 0.5))
o += [knolle((-0.4, -0.3, F1 + 0.2), 0.19, 0.17, 0.2, TED, 9), kugel((-0.4, -0.27, F1 + 0.47), 0.17, TED), kugel((-0.4, -0.13, F1 + 0.44), 0.07, TED2)] + [kugel((-0.4 + s * 0.13, -0.3, F1 + 0.6), 0.06, TED) for s in (-1, 1)] + [kugel((-0.4 + s * 0.06, -0.12, F1 + 0.51), 0.022, PUP) for s in (-1, 1)] + [kugel((-0.4 + s * 0.14, -0.1, F1 + 0.07), 0.08, TED2) for s in (-1, 1)]
o += huete_(0.35, F1, LILA, GELB) + huete_(0.35, F1 + 0.17, GRUEN, WEISS) + huete_(0.38, F1 + 0.34, ROT, GELB)
o += stiefel_(1.25, F1, GELB) + stiefel_(1.5, F1, BLAU, -0.26) + kiste_(2.2, F1, 0.5, WM) + [kugel((2.05, -0.3, F1 + 0.5), 0.11, mat("Kokos", (0.45, 0.3, 0.18))), kugel((2.3, -0.32, F1 + 0.51), 0.12, mat("Melone", (0.35, 0.62, 0.3))), kugel((2.18, -0.12, F1 + 0.48), 0.09, ROT)]
o += kiste_(-2.35, F2, 0.5, GELB) + huete_(-2.35, F2 + 0.4, BLAU, ROT, -0.4) + [knolle((-1.45, -0.35, F2 + 0.2), 0.24, 0.3, 0.2, GELB, 9), kugel((-1.45, -0.13, F2 + 0.45), 0.15, GELB), keil((0.14, 0.12, 0.05), (-1.45, 0.02, F2 + 0.43), ROT, (1, 1))] + [kugel((-1.45 + s * 0.08, -0.02, F2 + 0.5), 0.025, PUP) for s in (-1, 1)]
for i in range(3): o += stamm_(-0.6 + i * 0.27, F2, 0.75, 0.12)
o += stamm_(-0.46, F2 + 0.21, 0.6, 0.12) + buch_(0.35, F2, 4) + stiefel_(1.3, F2, LILA) + stiefel_(1.55, F2, STIEFEL, -0.28) + [dreh([(0, 0), (0.1, 0), (0.2, 0.2), (0.12, 0.42), (0.14, 0.5), (0, 0.5)], mat("Porzellan", (0.45, 0.68, 0.78)), 10, loc=(2.3, -0.35, F2))] + kiste_(1.98, F2, 0.32, ROT, -0.2)
# auf und am Regal: Schirm, Ruder, Leiter, Laken quillt heraus
o += [rohr([(3.0, 0.02, 0.0), (2.98, -0.05, 1.7)], [0.03, 0.03], WD, 6), keil((0.26, 0.05, 0.6), (2.98, -0.07, 1.95), WL, (0.6, 1)), rohr([(-3.02, 0.05, 0.03), (-2.99, -0.05, 1.2)], [0.02, 0.09], LILA, 8), rohr([(-2.99, -0.05, 1.2), (-2.98, -0.05, 1.4), (-2.9, -0.05, 1.42)], [0.018, 0.018, 0.018], WD, 5)]
o += [keil((0.5, 0.06, 0.5), (0.85, 0.05, 0.82), ROSA, (0.5, 1), rot=(0.1, 0.15, 0)), keil((0.3, 0.05, 0.4), (-1.0, 0.05, 1.7), GELB, (0.7, 1), rot=(0.1, -0.1, 0))]
parts.append(join(o, "FundRegal"))
o = [box((2.6, 0.7, 0.08), (0, 0, 0.98), WL, 0.02), box((2.45, 0.55, 0.92), (0, 0, 0.48), WM, 0.02)] + [box((0.1, 0.05, 0.92), (x, 0.28, 0.48), WD, 0.01) for x in (-1.2, -0.4, 0.4, 1.2)]
o += [dreh([(0, 0), (0.13, 0), (0.12, 0.05), (0.07, 0.09), (0.02, 0.1), (0.02, 0.13), (0, 0.13)], GOLD, 12, loc=(-0.95, 0.12, 1.02)), box((0.5, 0.36, 0.05), (0.2, 0.05, 1.045), PAPIER, 0.005, rot=(0, 0, 0.1)), box((0.52, 0.38, 0.025), (0.2, 0.05, 1.03), ROT, 0.005, rot=(0, 0, 0.1)), rohr([(0.42, 0.1, 1.07), (0.52, -0.04, 1.3)], [0.008, 0.03], WEISS, 5), kugel((0.95, 0.0, 1.13), 0.12, mat("Kokos", (0.45, 0.3, 0.18)))]
parts.append(join(o, "FundTheke"))

# ---- Vorarbeiter-Huhn: rund, gelber Helm, Trillerpfeife, Klemmbrett unterm Flügel
FED = mat("FederWeiss", (0.96, 0.95, 0.9)); FED2 = mat("FederBraun", (0.78, 0.5, 0.28)); SCHN = mat("SchnabelOrange", (0.96, 0.55, 0.13)); KAMM = mat("KammRot", (0.86, 0.17, 0.14)); HELM = mat("HardHat", (1.0, 0.8, 0.12)); HELMR = mat("HardHatRand", (0.9, 0.66, 0.05))
parts.append(join([knolle((0, 0, 0.44), 0.26, 0.32, 0.25, FED, 12, 6), knolle((0, 0.14, 0.5), 0.2, 0.2, 0.22, FED, 10)] + [keil((0.07, 0.34, 0.2), (0.07 * k, -0.33, 0.66), FED2 if k % 2 else FED, (0.8, 0.6), rot=(0.75, 0, 0.15 * k)) for k in (-2, -1, 0, 1, 2)] + [loft_z([(0.68, 0.125, 0.125, 0.125, 0.16), (0.75, 0.12, 0.12, 0.12, 0.16)], mat("Warnweste", (1.0, 0.5, 0.1)), 10), kugel((0, 0.33, 0.62), 0.045, GOLD)], "ChefHuhn"))
o = [rohr([(0, 0, -0.05), (0, 0.02, 0.12)], [0.14, 0.12], FED, 10), knolle((0, 0.03, 0.2), 0.155, 0.17, 0.155, FED, 11), keil((0.1, 0.17, 0.09), (0, 0.24, 0.18), SCHN, (0.9, 0.95), rot=(-0.12, 0, 0)), keil((0.07, 0.06, 0.12), (0, 0.2, 0.05), KAMM, (0.6, 0.8))]
for s in (-1, 1): o += [kugel((0.1 * s, 0.13, 0.24), 0.05, AUGW), kugel((0.115 * s, 0.163, 0.24), 0.03, PUP), box((0.1, 0.03, 0.025), (0.09 * s, 0.17, 0.305), FED2, rot=(0, s * 0.4, 0))]
o += [dreh([(0, 0.27), (0.205, 0.27), (0.215, 0.29), (0.18, 0.31), (0.165, 0.4), (0.09, 0.465), (0, 0.475)], HELM, 12, loc=(0, 0.01, 0)), box((0.045, 0.3, 0.05), (0, 0.01, 0.45), HELMR, 0.01), keil((0.26, 0.12, 0.03), (0, 0.22, 0.285), HELM, (1, 1))]
parts.append(join(o, "ChefHuhnKopf"))
for s, n in ((-1, "L"), (1, "R")):
    fl = [knolle((0.03 * s, -0.06, -0.06), 0.05, 0.2, 0.14, FED, 8, 5), keil((0.05, 0.14, 0.08), (0.03 * s, -0.24, -0.05), FED2, (1, 0.5), rot=(0.3, 0, 0))]
    if s > 0: fl += [box((0.03, 0.24, 0.3), (0.085, 0.0, -0.1), WD, 0.005), box((0.012, 0.2, 0.25), (0.104, 0.0, -0.11), PAPIER), box((0.02, 0.08, 0.03), (0.108, 0.0, 0.035), BLECH)] + [box((0.006, 0.13, 0.012), (0.112, 0.0, -0.05 - 0.045 * i), PUP) for i in range(4)]
    parts.append(join(fl, "ChefFluegel" + n))
    parts.append(join([cyl(0.022, 0.2, (0, 0, -0.1), SCHN, 6)] + [keil((0.04, 0.15, 0.03), (0.045 * k, 0.05, -0.205), SCHN, (1, 1), rot=(0, 0, -0.4 * k)) for k in (-1, 0, 1)] + [keil((0.035, 0.08, 0.03), (0, -0.05, -0.205), SCHN, (1, 1))], "ChefBein" + n))

# ---- Camp-Katze Mieze: dreifarbig, dick, einzelne Beine und Schwanz (kann sich hinlegen)
FELL = mat("CatWeissFell", (0.95, 0.92, 0.86)); ORA = mat("CatOrange", (0.93, 0.58, 0.24)); DKL = mat("CatDunkel", (0.27, 0.22, 0.2)); RSA = mat("CatPink", (0.94, 0.58, 0.58)); GRN = mat("CatAuge", (0.42, 0.72, 0.36))
parts.append(join([knolle((0, 0, 0), 0.2, 0.36, 0.19, FELL, 12, 6), knolle((0.07, -0.12, 0.06), 0.15, 0.21, 0.145, ORA, 9), knolle((-0.08, 0.1, 0.07), 0.13, 0.14, 0.13, DKL, 8), dreh([(0.1, 0), (0.155, 0), (0.155, 0.05), (0.1, 0.05)], ROT, 11, loc=(0, 0.3, 0.05), rot=(-1.0, 0, 0)), kugel((0, 0.39, -0.05), 0.045, GOLD)], "MiezeRumpf"))
o = [knolle((0, 0.05, 0.08), 0.205, 0.18, 0.17, FELL, 12, 6), knolle((0.09, 0.03, 0.13), 0.125, 0.155, 0.13, ORA, 8), knolle((-0.1, 0.02, 0.14), 0.11, 0.14, 0.12, DKL, 8), knolle((0, 0.19, 0.03), 0.085, 0.06, 0.06, FELL, 8), kugel((0, 0.245, 0.06), 0.026, RSA)]
for s in (-1, 1):
    m = ORA if s > 0 else DKL
    o += [huelle([Vector((s * 0.05, 0.07, 0.2)), Vector((s * 0.19, 0.06, 0.15)), Vector((s * 0.11, 0.0, 0.18)), Vector((s * 0.15, 0.04, 0.34))], m), huelle([Vector((s * 0.08, 0.078, 0.2)), Vector((s * 0.165, 0.072, 0.17)), Vector((s * 0.14, 0.055, 0.295))], RSA)]
    o += [kugel((s * 0.085, 0.2, 0.105), 0.056, GRN), kugel((s * 0.085, 0.238, 0.105), 0.032, PUP, 0.7, 1, 1.3)] + [box((0.13, 0.006, 0.006), (s * 0.13, 0.23, 0.035 - 0.02 * k), PUP, rot=(0, s * (0.15 - 0.25 * k), s * 0.3)) for k in (0, 1)]
parts.append(join(o, "MiezeKopf"))
parts.append(join([rohr([(0, 0, 0), (0, -0.16, 0.06), (0, -0.26, 0.2), (0, -0.25, 0.36), (0, -0.2, 0.45)], [0.05, 0.052, 0.052, 0.05, 0.03], ORA, 7), kugel((0, -0.21, 0.44), 0.055, DKL)], "MiezeSchwanz"))
parts.append(join([rohr([(0, 0, 0.03), (0, 0, -0.17)], [0.065, 0.05], FELL, 7), knolle((0, 0.03, -0.18), 0.06, 0.08, 0.04, FELL, 7)], "MiezeBein"))

# ---- Vogelscheuche: Strohteile in den Maßen des Holzfällers (gleiche Drehpunkte), Pfahl und Querholz bleiben immer stehen
def halme(cx, cy, z, r, n, l, runter=True):
    return [rohr([(cx + r * 0.6 * math.cos(a), cy + r * 0.6 * math.sin(a), z), (cx + r * 1.25 * math.cos(a), cy + r * 1.25 * math.sin(a), z + (-l if runter else l) * random.uniform(0.7, 1.1))], [0.03, 0.008], STROH if i % 2 else STROH2, 4) for i, a in enumerate([2 * pi * k / n for k in range(n)])]
parts.append(join([cyl(0.06, 1.5, (0, -0.24, 0.72), WD, 7), cyl(0.045, 1.7, (0, -0.24, 1.14), WM, 6, rot=(0, pi / 2, 0)), rohr([(-0.07, -0.3, 1.2), (0.07, -0.18, 1.08)], [0.02, 0.02], SACK, 5), rohr([(0.07, -0.3, 1.2), (-0.07, -0.18, 1.08)], [0.02, 0.02], SACK, 5), knolle((0, -0.24, 0.0), 0.34, 0.3, 0.12, STEIN, 9)], "VsPfahl"))
parts.append(join([loft_z([(0.5, 0.28, 0.2, 0.19, 0), (0.7, 0.33, 0.25, 0.2, 0), (0.95, 0.31, 0.24, 0.2, 0), (1.17, 0.32, 0.18, 0.18, 0), (1.3, 0.15, 0.12, 0.12, 0)], SACK, 9), box((0.18, 0.03, 0.17), (0.13, 0.235, 0.84), ROT, 0.01, rot=(0.05, 0, 0.08)), box((0.14, 0.03, 0.15), (-0.12, 0.225, 1.02), BLAU, 0.01, rot=(-0.2, 0.1, 0))] + halme(0, 0, 0.56, 0.26, 14, 0.2) + halme(0, 0, 1.28, 0.14, 8, 0.08, False), "VsTorso"))
def vsarm(n):
    return join([loft_pfad([(Vector((0, 0, 0.05)), 0.09, 0.09), (Vector((0, 0, -0.25)), 0.1, 0.1), (Vector((0, 0, -0.46)), 0.085, 0.085)], SACK, 7), box((0.12, 0.03, 0.12), (0, 0.1, -0.22), GELB, 0.01)] + halme(0, 0, -0.42, 0.075, 8, 0.2), n)
parts += [vsarm("VsArmL"), vsarm("VsArmR")]
def vsbein(n, m):
    return join([loft_pfad([(Vector((0, 0, 0.06)), 0.13, 0.13), (Vector((0, 0.02, -0.2)), 0.12, 0.12), (Vector((0, 0, -0.36)), 0.11, 0.11)], m, 7), box((0.13, 0.03, 0.12), (0.02, 0.125, -0.18), ROT, 0.01)] + halme(0, 0, -0.33, 0.1, 9, 0.18), n)
parts += [vsbein("VsBeinL", SACK), vsbein("VsBeinR", mat("SackDunkel", (0.62, 0.5, 0.34)))]
o = [knolle((0, 0, 0.06), 0.3, 0.27, 0.32, SACK, 11, 6), loft_z([(-0.27, 0.12, 0.12, 0.12, 0), (-0.2, 0.15, 0.15, 0.15, 0), (-0.14, 0.12, 0.12, 0.12, 0)], ROT, 9), kugel((0, 0.27, 0.04), 0.06, ROT)]
for s in (-1, 1): o += [dreh([(0, 0), (0.06, 0), (0.06, 0.02), (0, 0.02)], [BLAU, PUP][s > 0], 9, loc=(s * 0.11, 0.24, 0.13), rot=(-pi / 2, 0, 0)), rohr([(s * 0.05, 0.25, -0.08), (s * 0.12, 0.24, -0.06), (s * 0.18, 0.205, 0.0)], [0.012, 0.012, 0.012], NAHT, 4)] + [box((0.012, 0.02, 0.05), (s * x, y, z), NAHT) for x, y, z in ((0.05, 0.255, -0.08), (0.11, 0.245, -0.063), (0.165, 0.22, -0.02))]
o += halme(0, 0, 0.18, 0.26, 16, 0.22)
parts.append(join(o, "VsKopf"))
# Strohbart: sitzt bis der echte Bart kommt nicht da. Krähe auf dem Arm
KR = mat("KraeheSchwarz", (0.16, 0.15, 0.2))
parts.append(join([knolle((0, 0, 0.13), 0.09, 0.15, 0.1, KR, 9), kugel((0, 0.12, 0.25), 0.085, KR), keil((0.05, 0.12, 0.05), (0, 0.23, 0.24), SCHN, (0.8, 0.9)), keil((0.09, 0.18, 0.04), (0, -0.19, 0.12), KR, (1, 1), rot=(0.3, 0, 0))] + [kugel((s * 0.055, 0.17, 0.28), 0.022, AUGW) for s in (-1, 1)] + [kugel((s * 0.062, 0.183, 0.28), 0.012, PUP) for s in (-1, 1)] + [cyl(0.01, 0.06, (s * 0.035, 0, 0.03), SCHN, 4) for s in (-1, 1)], "VsKraehe"))

# ---- Plakat-Ständer: Bretterwand mit Dächlein, Papier extra (flattert, Ursprung = Oberkante Mitte)
o = [box((0.12, 0.12, 2.5), (s * 0.82, 0, 1.25), WD, 0.015) for s in (-1, 1)] + [box((1.6, 0.06, 0.29), (0, 0, 0.75 + i * 0.3), [WL, WM][i % 2], 0.01) for i in range(5)]
o += [box((2.0, 0.34, 0.06), (0, s * 0.13, 2.52), ROT, 0.01, rot=(-s * 0.55, 0, 0)) for s in (-1, 1)] + [knolle((s * 0.82, 0, 0.03), 0.2, 0.18, 0.1, STEIN, 7) for s in (-1, 1)]
parts.append(join(o, "PlakatStand"))
o = [box((1.24, 0.02, 1.4), (0, 0, -0.7), PAPIER, 0.0), box((1.12, 0.012, 0.045), (0, 0.012, -0.07), ROT), box((1.12, 0.012, 0.045), (0, 0.012, -1.33), ROT)] + [box((0.045, 0.012, 1.3), (s * 0.54, 0.012, -0.7), ROT) for s in (-1, 1)]
o += [box((1.0, 0.014, 0.75), (0, 0.012, -0.68), mat("PlakatNacht", (0.24, 0.26, 0.5)))] + [keil((0.5, 0.01, 0.75), (s * 0.27, 0.021, -0.68), GELB, (0.15, 1), rot=(0, s * 0.35, 0)) for s in (-1, 1)] + [kugel((s * 0.57, 0.02, -0.04), 0.03, BLECH) for s in (-1, 1)]
parts.append(join(o, "PlakatPapier"))

# ---- Der Baum im Bett: Wurzeln über der Matratze, Stamm, Krone, Kissen und Decke hängen drin (Ursprung = Matratze)
o = [rohr([(0, 0, -0.05), (0.04, 0.02, 0.45), (-0.05, 0.0, 0.9), (0.02, 0, 1.3)], [0.17, 0.12, 0.1, 0.07], RINDE, 8), rohr([(-0.03, 0, 0.8), (-0.35, 0.05, 1.12)], [0.06, 0.03], RINDE, 6), rohr([(-0.02, 0, 0.95), (0.33, -0.04, 1.2)], [0.055, 0.03], RINDE, 6)]
for a in (0.3, 1.4, 2.5, 3.6, 4.6, 5.6): o.append(rohr([(0.05 * math.cos(a), 0.05 * math.sin(a), 0.1), (0.25 * math.cos(a), 0.25 * math.sin(a), 0.06), (0.42 * math.cos(a), 0.48 * math.sin(a), -0.06)], [0.07, 0.045, 0.015], RINDE, 5))
parts.append(join(o, "BettBaum"))
o = [knolle((0, 0, 0.2), 0.52, 0.5, 0.38, LAUB, 11, 5), knolle((-0.42, 0.06, 0.0), 0.3, 0.3, 0.24, LAUB2, 9), knolle((0.4, -0.05, 0.05), 0.32, 0.3, 0.25, LAUB, 9), knolle((0.05, 0.25, -0.02), 0.28, 0.24, 0.2, LAUB2, 9)] + [kugel(p, 0.055, ROT) for p in ((0.2, 0.48, 0.15), (-0.3, 0.38, 0.05), (0.5, 0.2, 0.0), (-0.1, 0.5, 0.35))]
o += [knolle((-0.12, 0.0, 0.62), 0.26, 0.17, 0.1, WEISS, 8), keil((0.4, 0.06, 0.55), (0.5, 0.22, -0.22), BLAU, (0.8, 1), rot=(0.1, 0.1, -0.5)), box((0.34, 0.07, 0.05), (0.49, 0.225, -0.1), WEISS, rot=(0.1, 0.1, -0.5))]
parts.append(join(o, "BettKrone"))

# ---- Statue: Sockel mit Schildchen, Blumenstrauß, Kranz, Taube
parts.append(join([box((1.15, 1.15, 0.16), (0, 0, 0.08), STEIN, 0.02), box((0.95, 0.95, 0.26), (0, 0, 0.29), STEIN2, 0.02), box((1.06, 1.06, 0.08), (0, 0, 0.46), STEIN, 0.02), box((0.62, 0.03, 0.17), (0, 0.485, 0.29), GOLD, 0.005)] + [knolle((x, y, 0.03), 0.13, 0.1, 0.07, LAUB, 6) for x, y in ((0.55, 0.5), (-0.58, 0.45), (-0.5, -0.58))], "StatueSockel"))
def blume(x, y, z, m, dx=0.0, dy=0.0):
    p = Vector((x + dx, y + dy, z))
    return [rohr([(x, y, 0.0), tuple(p)], [0.012, 0.01], LAUB, 4), kugel(p, 0.035, GELB)] + [kugel(p + Vector((0.055 * math.cos(a), 0.055 * math.sin(a), 0)), 0.035, m) for a in [k * 2 * pi / 5 for k in range(5)]]
for i, m in enumerate((ROT, LILA, WEISS)):
    parts.append(join(sum([blume(0.03 * math.cos(a), 0.03 * math.sin(a), 0.3 + 0.05 * (k % 2), m if k % 2 else GELB if m is not GELB else ROT, 0.1 * math.cos(a), 0.1 * math.sin(a)) for k, a in enumerate([q * 2 * pi / 5 for q in range(5)])], []) + [dreh([(0, 0), (0.08, 0), (0.11, 0.14), (0, 0.14)], [WM, BLAU, ROSA][i], 9)], "StatueBlume%d" % i))
o = [kreis(0.3, 0.035, (0, 0, 0), LAUB, 14, 5, rot=(pi / 2, 0, 0))]
for k in range(10): a = k * 2 * pi / 10; o.append(kugel((0.31 * math.cos(a), 0.31 * math.sin(a), 0.02), 0.06, (ROT, GELB, LILA, WEISS, ROSA)[k % 5]))
parts.append(join(o, "StatueKranz"))
TAUB = mat("TaubeGrau", (0.68, 0.72, 0.8))
parts.append(join([knolle((0, 0, 0.12), 0.09, 0.15, 0.1, TAUB, 9), kugel((0, 0.12, 0.25), 0.08, TAUB), keil((0.03, 0.08, 0.03), (0, 0.21, 0.24), SCHN, (0.8, 0.9)), keil((0.1, 0.17, 0.03), (0, -0.19, 0.11), WEISS, (1, 1))] + [kugel((s * 0.055, 0.165, 0.27), 0.017, PUP) for s in (-1, 1)] + [cyl(0.01, 0.06, (s * 0.035, 0, 0.02), SCHN, 4) for s in (-1, 1)], "StatueTaube"))

# ---- Riesenmond (Radius 1, wird skaliert)
MO = mat("MondHell", (0.98, 0.95, 0.8), emit=(0.18, 0.17, 0.13)); MO2 = mat("MondDunkel", (0.86, 0.82, 0.66), emit=(0.1, 0.1, 0.08))
o = [ico(1.0, (0, 0, 0), MO, 3)]
for i in range(16):
    d = Vector((random.uniform(-1, 1), random.uniform(0.1, 1), random.uniform(-1, 1))).normalized(); r = random.uniform(0.08, 0.24)
    k = dreh([(0, 0), (r, 0), (r * 1.05, 0.02), (0, 0.03)], MO2, 11)
    k.matrix_world = Matrix.Translation(d * (math.sqrt(1 - r * r) - 0.012)) @ Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
    o.append(k)
parts.append(join(o, "Riesenmond"))

# ---- Zwölf Marotten-Dinge für die Helfer (Ursprung = unten Mitte, Größe für einen 1.5-m-Helfer)
def teller(p, m, n=12, **k): return dreh(p, m, n, **k)
o = [rohr([(0, 0, 0), (0, 0, 0.95)], [0.02, 0.02], WD, 5)]
for k in range(8): a = k * pi / 4; o.append(huelle([Vector((0, 0, 1.0)), Vector((0, 0, 0.97))] + [Vector((0.62 * math.cos(b), 0.62 * math.sin(b), 0.78 + dz)) for b in (a, a + pi / 4) for dz in (0, 0.02)], ROT if k % 2 else WEISS))
parts.append(join(o + [kugel((0, 0, 1.03), 0.04, GOLD)], "MarSchirm"))
parts.append(join([kreis(0.24, 0.045, (0, 0, 0), LAUB, 12, 5, rot=(pi / 2, 0, 0))] + [kugel((0.25 * math.cos(k * pi / 4), 0.25 * math.sin(k * pi / 4), 0.02), 0.065, (ROSA, GELB, WEISS, LILA)[k % 4]) for k in range(8)], "MarKranz"))
parts.append(join([knolle((0, 0, 0), 0.3, 0.13, 0.2, WEISS, 10), box((0.5, 0.02, 0.03), (0, 0.125, 0.05), BLAU), box((0.5, 0.02, 0.03), (0, 0.125, -0.05), BLAU)], "MarKissen"))
parts.append(join([rohr([(0, -0.07, 0), (0, 0.08, 0.02)], [0.018, 0.015], PUP, 5)], "MarFalter"))
parts.append(join([huelle([Vector((0, -0.02, 0)), Vector((0.2, 0.1, 0.01)), Vector((0.22, 0.02, 0.0)), Vector((0.03, 0.06, 0.01)), Vector((0.02, 0, 0.01))], LILA), huelle([Vector((0, 0.0, 0)), Vector((0.15, -0.13, 0.01)), Vector((0.19, -0.03, 0.0)), Vector((0.02, -0.06, 0.01))], GELB)], "MarFalterFluegel"))
o = [teller([(0, -0.07), (0.2, -0.07), (0.21, 0), (0.2, 0.07), (0, 0.07)], ROT, 14, loc=(0, 0, 0.24), rot=(pi / 2, 0, 0)), teller([(0, 0), (0.165, 0), (0, 0.012)], PAPIER, 14, loc=(0, 0.07, 0.24), rot=(-pi / 2, 0, 0)), box((0.02, 0.02, 0.12), (0, 0.088, 0.29), PUP), box((0.09, 0.02, 0.02), (0.035, 0.088, 0.24), PUP)]
o += [teller([(0, 0), (0.08, 0), (0.06, 0.05), (0, 0.07)], GOLD, 9, loc=(s * 0.12, 0, 0.42), rot=(0, s * 0.5, 0)) for s in (-1, 1)] + [cyl(0.018, 0.08, (s * 0.12, 0, 0.03), GOLD, 5) for s in (-1, 1)]
parts.append(join(o, "MarWecker"))
parts.append(join([box((0.2, 0.28, 0.02), (s * 0.1, 0, 0.02), BLAU, 0.004, rot=(0, s * -0.25, 0)) for s in (-1, 1)] + [box((0.185, 0.25, 0.03), (s * 0.095, 0, 0.045), PAPIER, 0.004, rot=(0, s * -0.25, 0)) for s in (-1, 1)] + [box((0.12, 0.012, 0.006), (s * 0.1, 0.07 - 0.045 * i, 0.066), NAHT, rot=(0, s * -0.25, 0)) for s in (-1, 1) for i in range(4)], "MarBuch"))
o = [knolle((0, 0, 0.16), 0.13, 0.19, 0.13, GELB, 10), kugel((0, 0.14, 0.34), 0.115, GELB), keil((0.1, 0.1, 0.035), (0, 0.26, 0.33), SCHN, (1, 1)), keil((0.1, 0.12, 0.08), (0, -0.2, 0.22), GELB, (0.6, 0.6), rot=(0.7, 0, 0))] + [kugel((s * 0.06, 0.22, 0.38), 0.022, PUP) for s in (-1, 1)] + [knolle((s * 0.13, -0.02, 0.18), 0.03, 0.12, 0.07, STROH2, 7) for s in (-1, 1)] + [keil((0.08, 0.13, 0.03), (s * 0.06, 0.03, 0.015), SCHN, (1, 1)) for s in (-1, 1)]
parts.append(join(o, "MarEnte"))
WOL = mat("WolkeGrau", (0.8, 0.84, 0.92))
parts.append(join([knolle((0, 0, 0), 0.3, 0.2, 0.17, WOL, 10), knolle((-0.25, 0, -0.03), 0.18, 0.15, 0.12, WOL, 8), knolle((0.26, 0.02, -0.02), 0.2, 0.16, 0.13, WOL, 8), knolle((0.08, 0, 0.12), 0.18, 0.15, 0.13, WOL, 8)], "MarWolke"))
parts.append(join([teller([(0, 0), (0.14, 0), (0.15, 0.22), (0, 0.22)], mat("KanneGruen", (0.3, 0.62, 0.5)), 10), rohr([(0, 0.13, 0.06), (0, 0.3, 0.24)], [0.03, 0.02], BLECH, 6), teller([(0, 0), (0.06, 0.03), (0, 0.03)], BLECH, 8, loc=(0, 0.31, 0.25), rot=(-0.8, 0, 0)), rohr([(0, -0.12, 0.05), (0, -0.25, 0.14), (0, -0.12, 0.24)], [0.016, 0.016, 0.016], BLECH, 5)], "MarKanne"))
parts.append(join([teller([(0, 0), (0.2, 0), (0.2, 0.22), (0, 0.22)], ROT, 12), teller([(0, 0.21), (0.21, 0.21), (0.21, 0.25), (0, 0.255)], WEISS, 12), teller([(0, 0), (0.21, 0), (0.21, 0.03), (0, 0.03)], GOLD, 12)] + [box((0.012, 0.012, 0.2), (0.205 * math.cos(k * pi / 5), 0.205 * math.sin(k * pi / 5), 0.12), GOLD) for k in range(10)], "MarTrommel"))
parts.append(join([rohr([(0, 0, 0), (0.03, 0, 0.35), (0, 0, 0.72)], [0.006, 0.006, 0.006], PAPIER, 4), knolle((0, 0, 0.95), 0.21, 0.21, 0.25, ROT, 11), keil((0.06, 0.06, 0.05), (0, 0, 0.7), ROT, (0.4, 0.4)), kugel((-0.07, 0.15, 1.05), 0.035, WEISS)], "MarBallon"))
parts.append(join([teller([(0, 0), (0.12, 0), (0.17, 0.2), (0.15, 0.2), (0, 0.17)], mat("Terrakotta", (0.8, 0.42, 0.26)), 10), rohr([(0, 0, 0.16), (0.02, 0, 0.34), (-0.02, 0.02, 0.5)], [0.02, 0.018, 0.015], LAUB, 5), kugel((-0.02, 0.03, 0.55), 0.07, GELB)] + [kugel((-0.02 + 0.11 * math.cos(a), 0.02, 0.55 + 0.11 * math.sin(a)), 0.06, ROSA) for a in [k * 2 * pi / 6 for k in range(6)]] + [knolle((s * 0.1, 0, 0.32), 0.09, 0.04, 0.03, LAUB2, 6) for s in (-1, 1)], "MarTopf"))

export(os.path.join(M, "camp213.glb"), parts)
if len(sys.argv) > 1 and sys.argv[-1].startswith("/"):
    aus = sys.argv[-1]
    gruppen = {n: [n] for n in "NwLaterne FundRegal FundTheke VsKraehe PlakatStand PlakatPapier BettBaum BettKrone StatueSockel StatueBlume0 StatueKranz Riesenmond MarSchirm MarWecker MarBuch MarEnte MarWolke MarKanne MarTrommel MarBallon MarTopf VsKopf VsTorso ChefHuhnKopf MiezeKopf".split()}
    gruppen["Nachtwaechter"] = [p.name for p in parts if p.name.startswith("Nachtwaechter")]; gruppen["Verwalter"] = [p.name for p in parts if p.name.startswith("Verwalter")]
    for g, ns in gruppen.items():
        render_icon(os.path.join(aus, g + ".png"), [p for p in parts if p.name in ns], 240, cam_dir=(0.8, 1.7, 0.6))
