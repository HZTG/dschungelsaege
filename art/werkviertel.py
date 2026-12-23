# Update 149: eigene Häuser im Handwerks-Viertel: Garage (stahlblau, Tonnendach), Baumeister-Hütte (schief und bunt),
# Schreinerei (Minze, Riesen-Stuhl), Köhlerplatz (Flaschenofen), Kohlenmeiler, Windrad, Papiermühle (gefaltetes Papierdach), Harz-Küche
# (Bernstein-Kuppel). Bewegliche Teile und Kleinkram kommen weiter aus den alten glb-Dateien, darum bleiben alle Plätze gleich.
# Ursprung am Boden, Vorderseite = Blender +Y (Godot (x, y, z) = Blender (x, z, -y)). -> models/werkviertel.glb
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from werk_kit import *
from bau_kit import laterne, bogen

D = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(D, "..", "models")
VORSCHAU = sys.argv[1] if len(sys.argv) > 1 else ""
reset()
WL = mat("WoodLight", (0.88, 0.66, 0.4)); WM = mat("WoodMid", (0.7, 0.48, 0.28)); WD = mat("WoodDark", (0.5, 0.32, 0.18)); BARK = mat("BarkLog", (0.56, 0.36, 0.21)); STIRN = mat("StirnholzEnd", (0.96, 0.78, 0.48)); RING = mat("StirnholzRing", (0.76, 0.52, 0.28))
CREME = mat("WoodCreme", (0.98, 0.91, 0.74)); STEIN = mat("SteinHell", (0.66, 0.65, 0.64)); STEIND = mat("SteinTief", (0.46, 0.46, 0.5)); PAPER = mat("Papier", (0.97, 0.92, 0.77))
IRON = mat("IronDark", (0.32, 0.32, 0.36), 0.5, 0.5); STAHL = mat("StahlHell", (0.8, 0.84, 0.88), 0.4, 0.4); SCHWARZ = mat("GummiSchwarz", (0.2, 0.2, 0.22)); KUPFER = mat("KupferHell", (0.95, 0.55, 0.32), 0.3, 0.45)
ROT = mat("LackRot", (0.92, 0.25, 0.17)); GELB = mat("LackGelb", (1.0, 0.78, 0.16)); BLAU = mat("LackBlau", (0.2, 0.48, 0.85)); GRUEN = mat("LackGruen", (0.38, 0.72, 0.3)); WEISS = mat("LackWeiss", (0.98, 0.97, 0.92)); MESS = mat("MessingHell", (0.98, 0.76, 0.3), 0.4, 0.4)
LICHT = mat("LampGlow", (1.0, 0.85, 0.5), emit=(1.0, 0.7, 0.3)); FEN = mat("GlasWarm", (1.0, 0.9, 0.6), emit=(0.45, 0.33, 0.12)); GLUT = mat("Glut", (1.0, 0.38, 0.06), emit=(0.42, 0.11, 0.01)); KOHLE = mat("Kohle", (0.17, 0.17, 0.2))
GRAS = mat("GrasGruen", (0.42, 0.72, 0.27)); GRAS2 = mat("GrasHell", (0.56, 0.82, 0.32))
BER = mat("BernsteinDach", (1.0, 0.6, 0.12))
out = []


def N(o, name, origin=(0, 0, 0)):
    out.append(join(o, name, origin))


def rundfenster(x, y, z, r, rahmen, glas=None):
    return [cyl(r + 0.13, 0.14, (x, y, z), rahmen, 12, (pi / 2, 0, 0)), cyl(r, 0.2, (x, y, z), glas or FEN, 12, (pi / 2, 0, 0)), box((0.07, 0.24, r * 2), (x, y, z), rahmen), box((r * 2, 0.24, 0.07), (x, y, z), rahmen)]


# ================================================================ Garage: Halle x -4..4, y -7..1, Rolltor vorn; der rote Magnet kommt aus main.gd (0, 0.6, 5.6)
B1 = mat("BlechBlau", (0.3, 0.52, 0.8)); B2 = mat("BlechBlauHell", (0.46, 0.67, 0.92)); BW = mat("WoodBlau", (0.32, 0.55, 0.82)); BW2 = mat("WoodBlauHell", (0.44, 0.66, 0.9))
s = [box((8.6, 8.6, 0.3), (0, -3, 0.15), STEIN, 0.05), box((7.6, 7.6, 0.04), (0, -3, 0.31), STEIND)]
TON = rundbogen(4.35, 2.35, 2.5, 10, 0.9)
s += bahnen(TON, -7.35, 1.35, [B1, B2], 9, 0.12, "y", 0.07)
for x in (-1, 1):
    s += bretter(-7, 1, x * 4.0, 0.3, 2.75, [BW, BW2], 0.8, True, 0.2) + [box((0.3, 8.0, 0.24), (x * 4.02, -3, 0.75), CREME, 0.04)]
    s += [box((0.34, 0.34, 3.0), (x * 2.62, 1.0, 1.5), GELB, 0.06), box((0.4, 0.4, 0.35), (x * 2.62, 1.0, 1.0), SCHWARZ, 0.04), box((0.4, 0.4, 0.35), (x * 2.62, 1.0, 1.9), SCHWARZ, 0.04)]
s += giebelwand(TON, -6.95, [BW, BW2], 0.3, "y", n=10, dick=0.2)
s += giebelwand(TON, 0.95, [BW, BW2], lambda q: 3.3 if abs(q) < 2.6 else 0.3, "y", n=16, dick=0.2) + [haut(TON, 1.3, 1.55, CREME, 0.26, "y", -0.05)]
s.append(haut([(-2.85, 2.95), (-2.5, 3.2), (-1.4, 3.35), (0, 3.4), (1.4, 3.35), (2.5, 3.2), (2.85, 2.95)], 0.8, 1.2, GELB, 0.24, "y"))
for i in range(5):  # Rolltor, halb offen
    s.append(box((4.95, 0.1, 0.27), (0, 1.0, 3.15 - i * 0.28), STAHL if i % 2 else B2, 0.02))
s.append(box((4.95, 0.14, 0.26), (0, 1.02, 1.8), SCHWARZ, 0.03))
for i in range(6):
    s.append(prism([(-0.28, -0.12), (0.06, -0.12), (0.28, 0.12), (-0.06, 0.12)], 0.17, (-2.1 + i * 0.84, 1.02, 1.8), GELB, plane="XZ"))
s += rad(0.72, 0.36, (0, 1.2, 4.1), SCHWARZ, STAHL, ROT)  # Rad im Giebel
s += schraubenschluessel(5.0, (-3.55, 1.55, 2.85), ROT, STAHL, 0.1)  # Riesen-Schlüssel lehnt links am Tor
for x, y in ((2.2, -5.5), (2.2, -2.0), (-2.2, -4.0)):
    z = 4.45
    s += [cyl(0.34, 0.75, (x, y, z), STAHL, 8), cyl(0.52, 0.3, (x, y, z + 0.5), B1, 8, r2=0.08)]
s += [box((2.4, 0.9, 0.14), (-2.4, -1.2, 1.05), WL, 0.03), box((2.3, 0.8, 0.7), (-2.4, -1.2, 0.65), ROT, 0.05)]
for i in range(3):
    s.append(cyl(0.42, 0.24, (3.0, -0.4, 0.45 + i * 0.25), SCHWARZ, 12, bevel=0.05))
s += rad(0.55, 0.24, (-3.8, -3.2, 1.6), SCHWARZ, GELB, IRON, "x", 12) + [box((0.8, 0.45, 0.45), (1.2, 0.0, 0.55), ROT, 0.06), box((0.5, 0.08, 0.1), (1.2, 0.0, 0.86), STAHL, 0.02)]
s += [cyl(0.2, 2.2, (0, -3, 5.75), GELB, 8), box((0.28, 4.2, 0.28), (0, -1.2, 6.75), GELB, 0.05), box((0.16, 0.16, 1.5), (0, -2.35, 6.25), GELB, rot=(0.75, 0, 0)), cyl(0.03, 0.75, (0, 0.6, 6.35), IRON, 6), cyl(0.18, 0.34, (0, 0.6, 6.68), IRON, 8, (0, pi / 2, 0))]
for i, x in enumerate((3.75, 4.35)):
    s += fass(x, 1.75 + i * 0.35, 0, 0.36, 0.95, BLAU if i else ROT, STAHL)
N(s, "Garage")

# ================================================================ Baumeister-Hütte: innen 7.2 x 6 frei für die sieben Modelltische, Eingang +Y, Schild (0, 3.1, 3.55)
LILA = mat("RoofLila", (0.62, 0.4, 0.85)); LILA2 = mat("RoofLilaHell", (0.76, 0.55, 0.96)); PINKD = mat("RoofPink", (1.0, 0.5, 0.62)); GELBD = mat("RoofGelb", (1.0, 0.8, 0.3)); TUERD = mat("RoofTuerkis", (0.3, 0.8, 0.8))
BU = [mat("WoodTuerkis", (0.35, 0.8, 0.78)), mat("WoodKoralle", (1.0, 0.55, 0.42)), mat("WoodSonne", (1.0, 0.82, 0.38)), CREME, mat("WoodFlieder", (0.74, 0.6, 0.94)), WL]
PLAN = mat("BauplanBlau", (0.2, 0.45, 0.85))
W, T = 3.6, 3.0; rnd = random.Random(99)
s = [box((7.7, 6.5, 0.06), (0, 0, 0.03), STEIN)]
for i in range(15):
    s.append(box((2 * W, 0.39, 0.1), (0, -T + 0.2 + i * 0.4, 0.07), WM if i % 2 else WL))
s += bretter(-W, W, -T, 0.1, 2.35, BU, 0.6, zack=0.22, seed=3)
for q in (-1, 1):
    s += bretter(-T, T - 0.35, q * W, 0.1, 2.35, BU, 0.6, True, zack=0.25, seed=5 + q)
    s.append(box((0.24, 2 * T, 0.26), (q * W, 0, 2.88), WD, 0.04))
s += [box((2 * W, 0.24, 0.26), (0, -T, 2.88), WD, 0.04), box((2 * W + 0.4, 0.34, 0.34), (0, T, 2.96), WD, 0.06)]
for i, x in enumerate((-W, -W / 3, W / 3, W)):
    s += [cyl(0.19, 3.0, (x, T, 1.5), (BU[1], BU[0], BU[4], BU[2])[i], 8), cyl(0.3, 0.28, (x, T, 0.2), STEIN, 8, r2=0.24), cyl(0.27, 0.16, (x, T, 2.7), CREME, 8), cyl(0.15, 3.0, (x, -T, 1.5), WD, 7)]
HUT = [(-4.25, 2.75), (-3.1, 3.25), (-2.0, 4.15), (-1.1, 5.45), (-0.35, 7.1), (0.35, 7.55), (0.95, 6.5), (1.7, 5.0), (2.7, 3.85), (4.2, 2.95)]  # schiefer Zipfel
s += schindeln(HUT, -3.5, 3.55, [LILA, LILA2, LILA, LILA2, PINKD, GELBD, TUERD], 0.72, 0.14, "y", 12, 1.4)
s += giebelwand(HUT, T, [BU[3], BU[2], BU[0], BU[1], BU[3], BU[4]], 3.1, "y", n=12, dick=0.16) + giebelwand(HUT, -T, BU, 3.0, "y", n=12, dick=0.16)
s += [haut(HUT, 3.5, 3.72, GELB, 0.28, "y", -0.06)]
s += [box((3.1, 0.1, 0.66), (0, T + 0.09, 3.55), PAPER, 0.02), box((3.4, 0.08, 0.9), (0, T + 0.07, 3.55), BLAU, 0.06)]
# großer Bauplan im Giebel mit aufgemaltem Haus
s += [box((1.75, 0.1, 1.35), (0.05, T + 0.12, 4.85), PLAN, 0.03)] + [cyl(0.12, 1.95, (0.05, T + 0.16, 4.85 + k * 0.72), PAPER, 8, (0, pi / 2, 0)) for k in (-1, 1)]
def strich(x0, z0, x1, z1):
    return box((hypot(x1 - x0, z1 - z0) + 0.05, 0.03, 0.06), ((x0 + x1) / 2 + 0.05, T + 0.18, (z0 + z1) / 2 + 4.85), WEISS, rot=(0, -atan2(z1 - z0, x1 - x0), 0))
s += [strich(-0.4, -0.45, 0.4, -0.45), strich(-0.4, -0.45, -0.4, 0.05), strich(0.4, -0.45, 0.4, 0.05), strich(-0.58, 0.05, 0, 0.48), strich(0, 0.48, 0.58, 0.05), strich(-0.1, -0.45, -0.1, -0.12), strich(0.12, -0.12, 0.12, -0.45), strich(-0.1, -0.12, 0.12, -0.12)]
s += rundfenster(0.3, T + 0.1, 6.1, 0.34, WD)
# gelber Riesen-Schutzhelm sitzt schief auf dem Zipfel
h = [schale([rund(1.12, 0, 14, 1.0), rund(1.12, 0.14, 14, 1.0)], GELB), schale([rund(0.86, 0.1, 14, 1.0), rund(0.88, 0.42, 14, 1.0), rund(0.72, 0.76, 14, 1.0), rund(0.4, 0.97, 14, 1.0), rund(0.05, 1.03, 14, 1.0)], GELB),
     haut(rundbogen(0.93, 0.12, 0.98, 8, 0.8), -0.13, 0.13, WEISS, 0.1, "x"), box((0.7, 0.55, 0.12), (0, 1.15, 0.07), GELB, 0.06), box((0.42, 0.1, 0.36), (0, 0.9, 0.42), ROT, 0.05)]
for o_ in h:
    o_.matrix_world = Matrix.Translation((0.3, 1.9, 7.35)) @ Matrix.Rotation(-0.28, 4, "Y") @ Matrix.Rotation(-0.08, 4, "X") @ o_.matrix_basis
s += h
# Kran: Mast hinten links, Ausleger nach vorn, die Last pendelt im Spiel
KX, KY, KZ = -2.75, 3.3, 7.3
s += [cyl(0.17, 5.2, (KX, -1.6, 4.9), ROT, 8), box((0.26, 6.4, 0.26), (KX, 0.4, KZ), ROT, 0.05), box((0.2, 0.2, 2.3), (KX, -0.75, 6.55), ROT, rot=(-0.8, 0, 0)), box((0.6, 0.7, 0.6), (KX, -2.7, KZ - 0.1), IRON, 0.08), ico(0.2, (KX, -1.6, KZ + 0.3), GELB), cyl(0.2, 0.4, (KX, KY, KZ - 0.05), IRON, 8, (0, pi / 2, 0))]
N([cyl(0.03, 1.3, (0, 0, -0.65), IRON, 5), box((0.22, 0.12, 0.26), (0, 0, -1.4), GELB, 0.04), cyl(0.02, 0.7, (-0.25, 0, -1.72), IRON, 4, (0, 0.8, 0)), cyl(0.02, 0.7, (0.25, 0, -1.72), IRON, 4, (0, -0.8, 0))]
  + [box((1.15, 0.5, 0.11), (0, 0, -2.0 - k * 0.13), (BU[2], BU[1], BU[0])[k], 0.02) for k in range(3)], "KranLast")
# innen: Baupläne an der Rückwand, Hängelampe; draußen Fass mit Plan-Rollen und ein Riesen-Hammer
for i, x in enumerate((-2.2, 0.0, 2.2)):
    s += [box((1.3, 0.06, 0.8), (x, -T + 0.12, 2.15), PLAN, 0.02, rot=(0, (0.05, -0.04, 0.03)[i], 0)), box((0.7, 0.03, 0.05), (x, -T + 0.17, 2.3), WEISS), box((0.05, 0.03, 0.4), (x - 0.3, -T + 0.17, 2.1), WEISS), box((0.05, 0.03, 0.4), (x + 0.3, -T + 0.17, 2.1), WEISS), box((0.65, 0.03, 0.05), (x, -T + 0.17, 1.92), WEISS)]
s += [cyl(0.02, 1.0, (0, 0, 3.6), IRON, 5), cyl(0.36, 0.26, (0, 0, 3.12), GELB, 10, r2=0.08), ico(0.17, (0, 0, 2.98), LICHT)]
s += fass(3.75, 2.75, 0.05, 0.3, 0.7, WL, IRON, 8)
for i in range(4):
    a = i * 1.6
    s += [cyl(0.09, 1.1, (3.75 + cos(a) * 0.13, 2.75 + sin(a) * 0.13, 1.0), PLAN if i % 2 else PAPER, 7, (sin(a) * -0.12, cos(a) * 0.12, 0)), cyl(0.1, 0.08, (3.75 + cos(a) * 0.13, 2.75 + sin(a) * 0.13, 1.0), ROT, 7, (sin(a) * -0.12, cos(a) * 0.12, 0))]
N(s, "BaumHuette")

# ================================================================ Schreinerei: Minz-Dach mit Giebel nach vorn, oben ein Riesen-Stuhl
MI = mat("RoofMinze", (0.42, 0.85, 0.68)); MI2 = mat("RoofMinzeHell", (0.62, 0.95, 0.8)); MI3 = mat("RoofMinzeTief", (0.28, 0.7, 0.58)); KIR = mat("StielKirsche", (0.9, 0.3, 0.24)); KIR2 = mat("StielKirscheHell", (1.0, 0.45, 0.34))
s = [box((6.4, 4.6, 0.35), (0, 0, 0.17), STEIN, 0.06), box((5.7, 4.2, 0.06), (0, 0, 0.37), WL)]
s += bretter(-2.85, 2.85, -2.0, 0.3, 3.6, [CREME, WL, CREME], 0.7, dick=0.2)
for q in (-1, 1):
    s += bretter(-2.05, 2.0, q * 2.85, 0.3, 3.4, [CREME, WL], 0.68, True, 0.2)
    s += [cyl(0.24, 3.6, (q * 2.85, 2.1, 1.9), KIR, 8, r2=0.19), cyl(0.36, 0.3, (q * 2.85, 2.1, 0.4), STEIN, 8, r2=0.3), cyl(0.3, 0.16, (q * 2.85, 2.1, 3.1), CREME, 8), box((0.18, 0.18, 1.5), (q * 2.3, 2.1, 3.05), KIR, 0.03, rot=(0, -q * 0.8, 0)), cyl(0.17, 4.7, (q * 2.85, 0.05, 3.55), BARK, 7, (pi / 2, 0, 0))]
s += stamm(6.2, 0.2, (0, 2.1, 3.58), KIR, STIRN)
SP = [(-3.55, 3.35), (-2.9, 3.6), (-1.95, 4.4), (-1.0, 5.65), (-0.45, 6.3), (0.45, 6.3), (1.0, 5.65), (1.95, 4.4), (2.9, 3.6), (3.55, 3.35)]
s += schindeln(SP, -2.5, 2.6, [MI, MI2, MI3], 0.62, 0.14, "y", 21, 1.3) + giebelwand(SP, -1.95, [CREME, WL], 3.5, "y", n=10) + giebelwand(SP, 2.0, [CREME, WEISS], 3.62, "y", n=11) + [haut(SP, 2.52, 2.76, KIR, 0.26, "y", -0.05)]
za = [(-1.35, 0.34), (1.35, 0.34)] + [q for i in range(12) for q in ((1.35 - i * 0.225, 0.0), (1.24 - i * 0.225, -0.2))] + [(-1.35, 0.0)]
s += [prism(za, 0.08, (0, 2.2, 4.45), STAHL, plane="XZ")] + [cyl(0.11, 0.85, (q * 1.45, 2.2, 4.55), KIR, 7) for q in (-1, 1)] + rundfenster(0, 2.12, 5.45, 0.33, KIR)
# Riesen-Stuhl auf dem First
CZ = 6.35
for q in (-1, 1):
    s += [cyl(0.13, 1.2, (q * 0.62, 1.1, CZ + 0.45), KIR, 7, r2=0.1), cyl(0.12, 3.0, (q * 0.62, -0.25, CZ + 1.35), KIR, 7), ico(0.2, (q * 0.62, -0.25, CZ + 2.9), GELB), cyl(0.07, 1.3, (q * 0.62, 0.42, CZ + 0.55), KIR2, 6, (pi / 2, 0, 0))]
s += [box((1.6, 1.7, 0.2), (0, 0.43, CZ + 1.1), KIR2, 0.08), cyl(0.07, 1.2, (0, 1.1, CZ + 0.5), KIR2, 6, (0, pi / 2, 0)), haut([(-0.66, CZ + 2.2), (-0.3, CZ + 2.36), (0, CZ + 2.4), (0.3, CZ + 2.36), (0.66, CZ + 2.2)], -0.33, -0.17, KIR2, 0.36, "y"), box((1.25, 0.12, 0.26), (0, -0.25, CZ + 1.75), KIR2, 0.05)]
for x in (-0.3, 0, 0.3):
    s.append(cyl(0.06, 0.8, (x, -0.25, CZ + 1.75), KIR2, 6))
s += [box((0.95, 3.4, 0.14), (-3.05, -0.35, 2.75), MI3, 0.04, rot=(0, -0.5, 0))]  # Anbau mit Brettern
for i in range(6):
    s.append(box((0.12, 0.34, 1.9 + (i * 7 % 4) * 0.13), (-3.08, -1.6 + i * 0.42, 1.25), (WL, WM, STIRN)[i % 3], 0.02, rot=(0, 0.08, 0)))
s += laterne(-2.85, 2.28, 2.45, IRON, LICHT, 0.35) + laterne(2.85, 2.28, 2.45, IRON, LICHT, 0.35)
s += [box((3.0, 1.0, 0.18), (-0.6, -1.0, 1.0), WL, 0.04)] + [cyl(0.1, 0.95, (x, y, 0.5), WD, 6) for x in (-1.9, 0.7) for y in (-1.35, -0.65)]
s += [box((0.35, 0.25, 0.3), (0.95, -0.55, 1.1), STAHL, 0.04), cyl(0.04, 0.6, (0.95, -0.25, 1.1), STAHL, 6, (pi / 2, 0, 0)), prism([(0, 0), (1.4, 0), (1.4, 0.35)], 0.04, (-2.2, -1.82, 2.5), STAHL, plane="XZ"), box((0.3, 0.08, 0.4), (-2.35, -1.8, 2.6), KIR, 0.05)]
for x in (1.6, 2.4):
    s += [box((0.12, 0.9, 0.12), (x, 0.9, 0.7), WD), box((0.1, 0.1, 0.8), (x, 0.55, 0.4), WD, rot=(0.4, 0, 0)), box((0.1, 0.1, 0.8), (x, 1.25, 0.4), WD, rot=(-0.4, 0, 0))]
s.append(box((1.6, 0.35, 0.06), (2.0, 0.9, 0.82), WL))
for k in range(5):
    s.append(box((2.0, 0.42, 0.1), (-2.0, 1.2 + (k % 2) * 0.04, 0.45 + k * 0.11), WL if k % 2 else WM))
s += [box((0.6, 0.6, 0.08), (0.4, 1.6, 0.6), KIR2, 0.03), box((0.6, 0.08, 0.6), (0.4, 1.32, 0.93), KIR2, 0.03)] + [cyl(0.04, 0.3, (0.4 + a, 1.6 + b, 0.48), KIR, 5) for a in (-0.25, 0.25) for b in (-0.25, 0.25)]
s += [box((0.12, 1.8, 1.2), (3.1, 0.6, 2.0), KIR, 0.05)] + [box((0.03, 0.38, 0.42), (3.18, y, z), PAPER if z != 1.72 else GELB) for (y, z) in ((0.15, 2.25), (0.65, 2.3), (1.1, 2.2), (0.4, 1.7), (0.95, 1.72))]
# Hobel als Zeichen über dem Eingang
s += [box((2.7, 0.08, 0.84), (0, 2.36, 3.1), KIR, 0.08), box((2.45, 0.12, 0.62), (0, 2.38, 3.1), PAPER, 0.03), box((1.5, 0.12, 0.2), (0, 2.46, 2.98), WM, 0.04), ico(0.15, (0.5, 2.46, 3.16), KIR), prism([(-0.25, -0.05), (-0.05, -0.05), (-0.3, 0.3), (-0.45, 0.24)], 0.12, (0, 2.46, 3.05), STAHL, plane="XZ"), cyl(0.09, 0.12, (-0.75, 2.46, 3.22), STIRN, 8, (pi / 2, 0, 0))]
N(s, "Schreinerei")

# ================================================================ Köhlerplatz: Flaschenofen, Kupferhaube über der Esse; Meiler-Teile, Tür, Glut kommen aus handwerk.glb
LEHM = mat("LehmZiegel", (0.95, 0.52, 0.32)); LEHM2 = mat("LehmZiegelTief", (0.78, 0.36, 0.22)); ASCHE = mat("AscheHell", (0.58, 0.55, 0.54)); ERDE = mat("ErdeTief", (0.5, 0.35, 0.24)); NASS = mat("LehmNass", (0.7, 0.45, 0.3))
s = [schale([rund(4.3, 0.0, 26, 0.72, 2, 0, 0.2), rund(4.25, 0.03, 26, 0.72, 2, 0, 0.2)], mat("ErdePlatz", (0.97, 0.82, 0.58))), schale([rund(3.7, 0.02, 26, 0.68, 2, 0, 0.2), rund(3.65, 0.05, 26, 0.68, 2, 0, 0.2)], mat("ErdePlatzTief", (0.9, 0.72, 0.48)))]
MX, MY = -2.4, -0.4
s += [cyl(2.0, 0.05, (MX, MY, 0.05), mat("SandHell", (0.96, 0.9, 0.74)), 16), cyl(1.35, 0.02, (MX, MY, 0.085), ASCHE, 14)]  # Update 159: heller Sandkreis, nur in der Mitte Asche
for (x, y) in ((-0.55, 3.0), (3.95, -2.6), (-3.9, -2.4)):  # drei hohe Laternen: abends ist der Platz warm und hell
    s += [cyl(0.09, 2.7, (x, y, 1.35), WM, 7), box((0.7, 0.09, 0.09), (x + 0.22, y, 2.62), WM, 0.02), cyl(0.18, 0.12, (x, y, 0.06), STEIN, 8), cyl(0.2, 0.34, (x + 0.48, y, 2.3), LICHT, 8, r2=0.15), cyl(0.27, 0.14, (x + 0.48, y, 2.53), KUPFER, 8, r2=0.06)]
for i in range(16):
    a = i * tau / 16
    s.append(ico(0.24, (MX + cos(a) * 2.05, MY + sin(a) * 2.05, 0.1), STEIN if i % 2 else STEIND, 1, (1.2, 1.0, 0.8)))
s += [ico(0.75, (-3.9, 2.3, 0.05), ERDE, 1, (1.0, 0.8, 0.6)), cyl(0.04, 1.3, (-3.6, 2.35, 0.8), KIR, 6, (0, 0.5, 0)), box((0.3, 0.05, 0.36), (-3.9, 2.35, 0.26), STAHL, 0.02, rot=(0, 0.5, 0))]
for (x, z) in ((-1.45, 0.17), (-1.13, 0.17), (-0.81, 0.17), (-1.29, 0.45), (-0.97, 0.45)):
    s += stamm(1.4, 0.16, (x, 2.55, z), BARK, STIRN, (pi / 2, 0, 0), 7)
OX, OY = 2.4, -1.0
ofen = [(1.28, 0.0), (1.3, 0.42), (1.16, 0.44), (1.16, 0.9), (1.08, 1.3), (0.86, 1.8), (0.6, 2.25), (0.45, 2.7), (0.42, 3.05), (0.56, 3.1), (0.56, 3.32)]
for k, (a, b) in enumerate(zip(ofen, ofen[1:])):
    s.append(schale([rund(a[0], a[1], 14, 1, 0, OX, OY), rund(b[0], b[1], 14, 1, 0, OX, OY)], STEIND if k < 2 or k > 7 else (LEHM if k % 2 else LEHM2)))
s += [cyl(0.4, 0.04, (OX, OY, 3.33), KOHLE, 10)]
for i in range(5):  # Glutschlitze rundum
    a = -2.6 + i * 0.95 - 0.4
    s.append(box((0.12, 0.22, 0.3), (OX + cos(a) * 0.97, OY + sin(a) * 0.97, 1.5), GLUT, 0.03, rot=(0, -0.35, a)))
s += [box((0.72, 0.12, 0.56), (OX, OY + 1.13, 0.84), KOHLE)] + [prism([(cos(a) * 0.4, sin(a) * 0.3), (cos(a) * 0.62, sin(a) * 0.5), (cos(a + 0.45) * 0.62, sin(a + 0.45) * 0.5), (cos(a + 0.45) * 0.4, sin(a + 0.45) * 0.3)], 0.3, (OX, OY + 1.05, 1.08), (STEIN, STEIND)[i % 2], plane="XZ") for i, a in enumerate([k * pi / 7 for k in range(7)])]
for q in (-1, 1):
    s.append(box((0.2, 0.3, 0.55), (OX + q * 0.5, OY + 1.05, 0.83), STEIN, 0.03))
TX, TY = 3.7, 1.7  # Lehmtrog
s += [box((1.0, 1.4, 0.45), (TX, TY, 0.225), WM, 0.06), box((0.8, 1.2, 0.06), (TX, TY, 0.43), NASS)] + [ico(0.16, (TX + x, TY + y, 0.47), LEHM, 1, (1, 1, 0.5)) for (x, y) in ((-0.2, -0.3), (0.15, 0.2), (-0.1, 0.4))]
s += [cyl(0.035, 1.0, (TX + 0.3, TY - 0.45, 0.85), KIR, 6, (0.3, -0.2, 0)), box((0.22, 0.04, 0.3), (TX + 0.3, TY - 0.55, 0.42), STAHL, 0.02, rot=(0.3, -0.2, 0))]
s.append(box((1.2, 0.8, 0.12), (2.0, 1.6, 0.06), WM)); s += [box((1.2, 0.1, 0.06), (2.0, 1.6 + y, 0.15), WL) for y in (-0.3, 0, 0.3)]
EX, EY = 0.2, 1.2  # Glut-Esse
s += [schale([rund(0.62, 0, 12, 0.84, 2, EX, EY), rund(0.56, 0.72, 12, 0.84, 2, EX, EY)], LEHM2), schale([rund(0.66, 0.7, 12, 0.84, 2, EX, EY), rund(0.66, 0.83, 12, 0.84, 2, EX, EY)], STEIND), box((0.8, 0.6, 0.06), (EX, EY, 0.83), KOHLE)]
s += [schale([rund(0.72, 1.8, 12, 0.85, 1, EX, EY), rund(0.62, 2.05, 12, 0.85, 1, EX, EY), rund(0.28, 2.4, 12, 1, 0, EX, EY), rund(0.18, 2.6, 12, 1, 0, EX, EY)], KUPFER), cyl(0.17, 0.6, (EX, EY, 2.8), IRON, 8), cyl(0.25, 0.1, (EX, EY, 3.05), KUPFER, 8)]
for x in (-0.5, 0.5):
    s.append(cyl(0.05, 1.05, (EX + x, EY - 0.38, 1.3), IRON, 6))
s += [box((0.42, 0.22, 0.18), (EX + 1.0, EY + 0.15, 0.62), STAHL, 0.03, taper=(1.3, 1.0)), cyl(0.2, 0.52, (EX + 1.0, EY + 0.15, 0.27), BARK, 8)]
KX, KY = 0.3, -2.4  # Kohle-Kiste
s.append(box((1.0, 0.7, 0.06), (KX, KY, 0.05), WD)); s += [box((a, b, 0.5), (KX + x, KY + y, 0.27), WM, 0.02) for (a, b, x, y) in ((1.0, 0.06, 0, -0.32), (1.0, 0.06, 0, 0.32), (0.06, 0.7, -0.47, 0), (0.06, 0.7, 0.47, 0))]
# Schild auf krummem Stamm, oben ein Haufen glühender Kohle
s += [cyl(0.12, 2.2, (0.95, 3.1, 1.1), BARK, 7), box((1.62, 0.08, 0.55), (0.95, 3.16, 1.95), KOHLE, 0.06), box((1.42, 0.05, 0.36), (0.95, 3.21, 1.95), PAPER, 0.02)]
for i, (x, z, r, m) in enumerate(((-0.4, 2.35, 0.24, KOHLE), (0.0, 2.4, 0.3, KOHLE), (0.42, 2.34, 0.22, KOHLE), (0.18, 2.66, 0.2, KOHLE), (-0.2, 2.56, 0.15, GLUT), (0.3, 2.5, 0.12, GLUT), (-0.05, 2.76, 0.1, GLUT))):
    s.append(ico(r, (0.95 + x, 3.1, z), m, 1, (1.1, 0.8, 0.9)))
N(s, "Koehlerplatz")

# ================================================================ Kohlenmeiler (berufe.gd): runde Erdkuppel mit Holzkranz, Glut-Löchern und Riesen-Schaufel
s = [schale([rund(1.45, 0, 14), rund(1.36, 0.3, 14), rund(1.18, 0.7, 14), rund(0.9, 1.06, 14), rund(0.52, 1.3, 14), rund(0.24, 1.38, 14)], ERDE), cyl(0.3, 0.16, (0, 0, 1.42), KOHLE, 9, r2=0.2), cyl(0.17, 0.06, (0, 0, 1.5), GLUT, 7)]
for i in range(16):
    a = i * tau / 16; l = 0.85 + 0.12 * (i % 3)
    s += [cyl(0.13, l, (cos(a) * 1.33, sin(a) * 1.33, l * 0.45), BARK, 6, (-0.42 * sin(a), 0.0, 0) if False else (0.4 * sin(a), -0.4 * cos(a), 0)), cyl(0.105, l + 0.04, (cos(a) * 1.33, sin(a) * 1.33, l * 0.45), STIRN, 6, (0.4 * sin(a), -0.4 * cos(a), 0))]
for i in range(6):
    a = i * tau / 6 + 0.3
    s.append(ico(0.13, (cos(a) * 0.97, sin(a) * 0.97, 1.0), GLUT, 0))
    s += bueschel(cos(a + 0.5) * 0.7, sin(a + 0.5) * 0.7, 1.2, [GRAS, GRAS2], 0.2, i, 2)
s += [cyl(0.06, 2.1, (-1.3, -1.25, 1.3), KIR, 7, (0, 0.12, 0)), prism([(-0.3, 0.45), (0.3, 0.45), (0.3, 0.05), (0.0, -0.22), (-0.3, 0.05)], 0.08, (-1.43, -1.25, 0.2), STAHL, plane="XZ"), box((0.4, 0.1, 0.1), (-1.17, -1.25, 2.35), KIR, 0.03, rot=(0, 0.12, 0))]
N(s, "Meiler")

# ================================================================ Windrad (spiel6.gd): schlanker Bretterturm mit oranger Zwiebelhaube und Schwanzflosse, Rotor = Papier-Windrädchen
R = [(0.68, 0), (0.62, 1.0), (0.57, 2.0), (0.52, 3.0), (0.47, 4.0), (0.43, 5.0), (0.4, 6.0)]
s = [cyl(0.8, 0.35, (0, 0, 0.17), STEIN, 10, r2=0.72)]
for i, (a, b) in enumerate(zip(R, R[1:])):
    s.append(schale([rund(a[0], a[1], 10), rund(b[0], b[1], 10)], WM if i % 2 else WL)); s.append(cyl(b[0] + 0.05, 0.1, (0, 0, b[1]), CREME, 10))
s += [schale([rund(0.52, 6.0, 10), rund(0.6, 6.25, 10), rund(0.56, 6.75, 10), rund(0.32, 7.15, 10), rund(0.1, 7.35, 10), rund(0.03, 7.7, 10)], BER), ico(0.12, (0, 0, 7.72), GELB), cyl(0.12, 0.5, (0, 0.6, 6.7), IRON, 8, (pi / 2, 0, 0)), box((0.52, 0.1, 1.1), (0, 0.6, 0.65), WM, 0.05), cyl(0.26, 0.07, (0, 0.6, 1.2), WM, 10, (pi / 2, 0, 0)), ico(0.05, (0.15, 0.67, 0.7), GELB)]
s += rundfenster(0, 0.5, 3.2, 0.2, CREME) + [cyl(0.07, 1.1, (0, -0.85, 6.7), WM, 6, (pi / 2, 0, 0)), prism([(-1.2, -0.12), (-1.2, 0.12), (-1.75, 0.5), (-1.55, 0.0), (-1.75, -0.5)], 0.08, (0, 0, 6.7), ROT)]
N(s, "Windrad")
s = [cyl(0.24, 0.34, (0, 0.02, 0), GELB, 10, (pi / 2, 0, 0))]
for i in range(6):
    f = (ROT, GELB, BLAU, WEISS, GRUEN, PINKD)[i]; fl = [box((0.1, 0.06, 1.8), (0, 0.02, 1.0), CREME)]
    fl.append(koerper([(0, 0.06, 0.25), (0, 0.06, 1.95), (0.72, 0.24, 1.75), (0.42, 0.2, 0.75), (0, 0.1, 0.25), (0, 0.1, 1.95), (0.72, 0.28, 1.75), (0.42, 0.24, 0.75)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], f))
    s += dreh(fl, i * tau / 6, (0, 0, 0))
N(s, "WindradRotor")

# ================================================================ Papiermühle (7.2 x 3.8) mit Kartograf (x < -1.4): Dach wie gefaltetes Papier, obenauf Papierrolle und Riesen-Feder
HIM = mat("WoodHimmel", (0.4, 0.68, 0.95)); HIM2 = mat("WoodHimmelHell", (0.62, 0.82, 1.0)); PD = mat("PapierDach", (1.0, 0.98, 0.9)); PD2 = mat("PapierDachBlau", (0.72, 0.87, 0.98)); BREI = mat("PapierBrei", (0.93, 0.89, 0.78)); TINTE = mat("TinteBlau", (0.16, 0.24, 0.5))
b = [box((7.2, 3.8, 0.14), (0, 0, 0.07), STEIN, 0.05)]
for x in (-3.4, -1.25, 1.1, 3.4):
    b += [cyl(0.15, 2.5, (x, 1.7, 1.39), HIM, 8), cyl(0.24, 0.24, (x, 1.7, 0.24), STEIN, 8, r2=0.2), cyl(0.2, 0.14, (x, 1.7, 2.3), WEISS, 8), cyl(0.14, 2.6, (x, -1.7, 1.44), HIM, 7)]
    b += [box((0.1, 0.1, 0.75), (x + q * 0.28, 1.7, 2.34), WEISS, rot=(0, -q * 0.78, 0)) for q in (-1, 1)]
b += bretter(-3.4, 3.4, -1.76, 0.14, 2.75, [HIM2, WEISS, HIM2, HIM], 0.6, dick=0.18)
b += [box((7.1, 0.2, 0.2), (0, 1.7, 2.72), WEISS, 0.04), box((7.1, 0.2, 0.2), (0, -1.7, 2.72), WEISS, 0.04)]
nf = 14
for i in range(nf):  # Falten: jede Bahn kippt gegen die nächste
    x0, x1 = -3.85 + 7.7 * i / nf, -3.85 + 7.7 * (i + 1) / nf
    h0, h1 = (0.0, 0.34) if i % 2 else (0.34, 0.0)
    for q in (-1, 1):
        e = [(x0, q * 2.2, 2.72 + h0), (x1, q * 2.2, 2.72 + h1), (x1, 0, 3.85 + h1), (x0, 0, 3.85 + h0)]
        b.append(koerper(e + [(x, y, z + 0.09) for x, y, z in e], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], PD if i % 2 else PD2))
for x in (-3.4, 3.4):
    b.append(prism([(-1.8, 2.8), (1.8, 2.8), (0, 3.85)], 0.14, (x, 0, 0), HIM2, plane="YZ"))
b += [cyl(0.55, 2.3, (1.5, 0.1, 4.55), PD, 14, (0, pi / 2, 0)), cyl(0.38, 2.36, (1.5, 0.1, 4.55), PD2, 12, (0, pi / 2, 0)), cyl(0.24, 2.42, (1.5, 0.1, 4.55), PD, 10, (0, pi / 2, 0)), cyl(0.1, 2.9, (1.5, 0.1, 4.55), WM, 8, (0, pi / 2, 0)),
      haut([(0.55, 4.6), (0.66, 4.2), (0.86, 3.85), (1.25, 3.58), (1.75, 3.36)], 0.45, 2.55, PD, 0.05, "x")]
for q in (-1, 1):
    b += [box((0.16, 0.5, 1.0), (1.5 + q * 1.3, 0.1, 4.2), HIM, 0.05)]
# Riesen-Feder im Tintenfass, über dem Kartografen
fe = [cyl(0.05, 3.0, (0, 0, 1.3), WEISS, 6, r2=0.02), prism([(0.03, 0.7), (0.32, 1.0), (0.5, 1.7), (0.42, 2.4), (0.08, 3.05), (0.0, 2.9)], 0.05, (0, 0, 0), BLAU, plane="XZ"), prism([(-0.03, 0.8), (0.0, 2.9), (0.05, 3.0), (-0.3, 2.35), (-0.4, 1.7), (-0.26, 1.1)], 0.05, (0, 0, 0), HIM2, plane="XZ")]
for o_ in fe:
    o_.matrix_world = Matrix.Translation((-2.2, 0.0, 4.35)) @ Matrix.Rotation(-0.35, 4, "Y") @ o_.matrix_basis
b += fe + [schale([rund(0.5, 3.9, 10, 1, 0, -2.2, 0), rund(0.55, 4.25, 10, 1, 0, -2.2, 0), rund(0.3, 4.5, 10, 1, 0, -2.2, 0), rund(0.34, 4.66, 10, 1, 0, -2.2, 0)], TINTE)]
b += [box((1.7, 0.8, 0.5), (2.4, -0.6, 0.4), HIM, 0.05), box((1.5, 0.6, 0.06), (2.4, -0.6, 0.64), BREI), box((0.14, 0.3, 1.9), (1.5, -0.6, 1.1), WM, 0.02), box((0.14, 0.3, 1.9), (3.25, -0.6, 1.1), WM, 0.02), box((1.9, 0.34, 0.14), (2.38, -0.6, 1.5), WM, 0.02)]
b += fass(1.05, 0.55, 0.14, 0.52, 0.72, HIM2, IRON) + [cyl(0.42, 0.03, (1.05, 0.55, 0.86), BREI, 10)]
b += [box((0.14, 0.9, 1.2), (0.72, -0.85, 0.74), WD, 0.02), box((0.14, 0.9, 1.2), (-0.92, -0.85, 0.74), WD, 0.02)]
b += [box((1.3, 0.8, 0.08), (-0.1, 0.6, 0.86), WL, 0.03)] + [cyl(0.055, 0.7, (-0.1 + sx * 0.56, 0.6 + sy * 0.3, 0.49), WD, 6) for sx in (-1, 1) for sy in (-1, 1)]
b += [cyl(0.015, 4.6, (1.1, 1.45, 2.3), IRON, 5, (0, pi / 2, 0)), box((0.3, 0.3, 0.8), (2.9, 1.2, 0.54), ROT, 0.05), cyl(0.12, 0.36, (2.9, 1.2, 0.95), IRON, 8, (0, pi / 2, 0))]
b += [box((1.35, 0.95, 0.07), (-2.35, 0.55, 1.02), WM, 0.02, rot=(0.32, 0, 0)), box((1.15, 0.78, 0.02), (-2.35, 0.56, 1.07), PAPER, rot=(0.32, 0, 0))]
b += [cyl(0.055, h, (x, y, z), WD, 6) for (x, y, z, h) in ((-2.95, 0.2, 0.55, 0.85), (-1.75, 0.2, 0.55, 0.85), (-2.95, 0.9, 0.44, 0.62), (-1.75, 0.9, 0.44, 0.62))]
b += fass(-3.05, -1.05, 0.14, 0.32, 0.55, WL, IRON)
for i in range(6):
    a = i * 1.05; q = (-3.05 + cos(a) * 0.14, -1.05 + sin(a) * 0.14, 0.95); w = (sin(a) * 0.15, cos(a) * 0.15, 0)
    b += [cyl(0.05, 0.75, q, PAPER, 6, w), cyl(0.056, 0.06, q, ROT, 6, w)]
b += [box((1.7, 0.06, 1.1), (-2.2, -1.6, 1.75), WM, 0.03), box((1.55, 0.06, 0.95), (-2.2, -1.56, 1.75), PAPER)]
for (x, z, r, m) in ((-2.5, 1.85, 0.24, GRUEN), (-2.0, 1.6, 0.2, GELB), (-1.75, 1.95, 0.16, BLAU)):
    b.append(cyl(r, 0.03, (x, -1.52, z), m, 8, (pi / 2, 0, 0)))
b += [box((0.2, 0.02, 0.05), (-1.95, -1.5, 1.78), ROT, rot=(0, w, 0)) for w in (0.78, -0.78)]
b += [box((0.5, 0.5, 0.5), (-1.55, -1.2, 0.39), HIM, 0.04), cyl(0.03, 0.3, (-1.55, -1.2, 0.8), MESS, 6)]
for x in (2.2, -2.35):
    b += [box((1.76, 0.1, 0.48), (x, 1.84, 2.62), TINTE, 0.05), box((1.58, 0.04, 0.32), (x, 1.895, 2.62), PAPER)]
b += [box((0.14, 1.9, 2.3), (3.32, -0.75, 1.3), HIM2, 0.02), cyl(0.46, 0.2, (3.34, -0.75, 1.75), WEISS, 12, (0, pi / 2, 0)), cyl(0.34, 0.24, (3.34, -0.75, 1.75), FEN, 12, (0, pi / 2, 0))]
for i in range(7):
    b += stamm(0.6, 0.13, (-3.72, -0.9 + (i % 4) * 0.27 + (0.135 if i > 3 else 0), 0.13 + (0.23 if i > 3 else 0)), BARK, STIRN, n=7)
N(b, "Papiermuehle")

# ================================================================ Harz-Küche (4.8 x 3.4): runde Bernstein-Kuppel, Harz tropft vom Rand, obenauf ein Riesen-Tropfen
BER2 = mat("BernsteinHell", (1.0, 0.74, 0.25)); HARZ = mat("HarzGlow", (1.0, 0.56, 0.1), emit=(0.12, 0.05, 0.0)); WAB = mat("WoodHonig", (0.98, 0.72, 0.34)); WAB2 = mat("WoodHonigTief", (0.85, 0.52, 0.22))
b = [schale([rund(2.55, 0.0, 20, 0.7, 3), rund(2.5, 0.12, 20, 0.7, 3)], STEIN)]
b += bretter(-2.2, 2.2, -1.52, 0.12, 2.6, [WAB, WAB2, WAB], 0.5, dick=0.2)
for x in (-2.2, 2.2):
    b += [cyl(0.17, 2.4, (x, 1.45, 1.32), WAB2, 8, r2=0.13), cyl(0.26, 0.22, (x, 1.45, 0.22), STEIN, 8, r2=0.2), cyl(0.2, 0.14, (x, 1.45, 2.3), GELB, 8), cyl(0.15, 2.5, (x, -1.5, 1.37), WAB2, 7)]
sy = 0.76
KU = [(2.66, 2.46), (2.7, 2.64), (2.4, 3.05), (1.85, 3.45), (1.2, 3.74), (0.62, 3.9), (0.3, 4.02)]
for k, (a_, c_) in enumerate(zip(KU, KU[1:])):
    b.append(schale([rund(a_[0], a_[1], 20, sy, 2.2 if k < 2 else 1.0), rund(c_[0], c_[1], 20, sy, 2.2 if k < 1 else 1.0)], BER if k % 2 else BER2))
rnd = random.Random(7)
for i, (x, y, z) in enumerate(rund(2.62, 2.5, 20, sy, 2.2)):  # Tropfen am Rand, über dem Schild keine
    if y > 0 and abs(x) < 1.5:
        continue
    l = 0.18 + rnd.random() * 0.3
    b += [cyl(0.05, l, (x * 0.99, y * 0.99, z - l / 2), HARZ, 6, r2=0.09), ico(0.11, (x * 0.99, y * 0.99, z - l), HARZ, 1, (1, 1, 1.25))]
b += [schale([rund(0.18, 3.95, 12), rund(0.52, 4.2, 12), rund(0.62, 4.5, 12), rund(0.5, 4.85, 12), rund(0.26, 5.2, 12), rund(0.03, 5.6, 12)], HARZ)]
b += [cyl(0.2, 1.3, (-1.7, -0.7, 3.8), KUPFER, 8), cyl(0.32, 0.3, (-1.7, -0.7, 4.6), KUPFER, 8, r2=0.06), cyl(0.25, 0.1, (-1.7, -0.7, 4.2), IRON, 8)]
for i in range(9):
    a = i * tau / 9
    b.append(box((0.42, 0.28, 0.36), (0.55 + cos(a) * 0.62, 0.05 + sin(a) * 0.62, 0.3), STEIND if i % 2 else STEIN, 0.07, rot=(0, 0, a + pi / 2)))
b += [ico(0.3, (0.55, 0.05, 0.2), GLUT, 1, (1.2, 1.2, 0.5))] + [cyl(0.07, 0.9, (0.55, 0.05, 0.25), BARK, 6, (pi / 2, 0, i * 1.05)) for i in range(3)]
b += [cyl(0.3, 0.16, (0.55, 0.05, 0.47), KUPFER, 12, r2=0.48), cyl(0.48, 0.4, (0.55, 0.05, 0.72), KUPFER, 12, r2=0.58), cyl(0.63, 0.07, (0.55, 0.05, 0.93), MESS, 12), cyl(0.53, 0.03, (0.55, 0.05, 0.955), WD, 12)]
b += [cyl(0.24, 2.0, (1.75, -0.9, 1.12), BARK, 8)]
for z in (0.75, 1.35):
    b += [box((0.26, 0.05, 0.12), (1.75, -0.66, z + 0.28), HARZ), cyl(0.13, 0.2, (1.75, -0.56, z), WL, 8, r2=0.16), cyl(0.13, 0.02, (1.75, -0.56, z + 0.1), HARZ, 8)]
b += [box((1.7, 0.3, 0.06), (-0.4, -1.22, 1.35), WL), box((1.7, 0.3, 0.06), (-0.4, -1.22, 1.85), WL)]
for i in range(7):
    m = (HARZ, GRUEN, ROT, HARZ, BLAU, HARZ, GELB)[i]
    b += [cyl(0.085, 0.2, (-1.1 + i * 0.235, -1.2, 1.48), m, 7), cyl(0.06, 0.05, (-1.1 + i * 0.235, -1.2, 1.605), STIRN, 7)]
    if i % 2 == 0:
        b += [cyl(0.1, 0.22, (-1.1 + i * 0.235, -1.2, 1.99), m, 7), cyl(0.07, 0.05, (-1.1 + i * 0.235, -1.2, 2.125), STIRN, 7)]
b += [box((1.5, 0.7, 0.08), (-1.4, 0.55, 0.9), WL, 0.03)] + [cyl(0.06, 0.74, (-1.4 + sx * 0.64, 0.55 + sy_ * 0.26, 0.49), WD, 6) for sx in (-1, 1) for sy_ in (-1, 1)]
b += [box((1.9, 0.1, 0.52), (0, 1.58, 2.5), WAB2, 0.07), box((1.58, 0.04, 0.32), (0, 1.635, 2.5), PAPER)]
N(b, "HarzKueche")

# ---------------------------------------------------------------- Axt-Ständer (beute.gd hängt die Äxte an die Stangen)
b = []
for sx in (-1, 1):
    b += stamm(2.05, 0.13, (sx * 1.15, 0, 1.02), BARK, STIRN, (0, sx * 0.05, 0), 8, RING)
    b += stamm(0.3, 0.3, (sx * 1.17, 0, 0.15), BARK, STIRN, (0, 0, 0), 9, RING)
    b += [cyl(0.155, 0.12, (sx * 1.15, 0, 1.42), ROT, 8), cyl(0.15, 0.07, (sx * 1.15, 0, 1.25), GELB, 8)]
    b += [cyl(0.055, 0.62, (sx * 1.02, 0, 0.5), WM, 6, (0, sx * 0.6, 0))]
for z in (1.85, 0.95):
    b += stamm(2.75, 0.095, (0, 0, z), WM, STIRN, (0, pi / 2, 0), 8)
    b += [cyl(0.03, 0.34, (-0.9 + i * 0.6 + d, 0, z + 0.02), MESS, 6, (pi / 2, 0, 0)) for i in range(4) for d in (-0.09, 0.09)]
N(b, "AxtStaenderHolz")

for o in out:
    print(o.name, dreiecke(o), "Dreiecke", len(o.data.materials), "Stoffe")
if VORSCHAU:
    for o in out:
        if o.name not in ("KranLast", "WindradRotor"):
            render_icon(VORSCHAU + "/p_%s.png" % o.name.lower(), [o], 460, (0.7, 1.6, 0.6))
    byn = {o.name: o for o in out}; I = os.path.join(D, "..", "icons")
    for n_, i_ in (("Schreinerei", "st_schreinerei"), ("BaumHuette", "st_erfinder"), ("Garage", "st_werkstatt")):
        render_icon(os.path.join(I, i_ + ".png"), [byn[n_]], 128, (1.0, 1.6, 0.8))
export(os.path.join(M, "werkviertel.glb"), out)
