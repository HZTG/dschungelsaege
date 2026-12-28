# Update 115 "Welt-Sachen groß" (welt6.gd und Teile): Baumkisten mit Seltenheit, Ritz-Sammlung, Windrad an der Mühle,
# Waschbach, Spitzhacken-Erzfelsen + Erz-Bank, Baustellen-Gerüst, Lesepult (Tagebuch), Kartentisch (Weltkarte), Team-Brett.
# Ursprung = Mitte am Boden, Vorderseite = Blender +Y (Godot -Z). Bewegliche Teile haben den Drehpunkt im Ursprung.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5); STEEL = mat("Stahl", (0.78, 0.8, 0.84), 0.8, 0.3)
GOLD = mat("Gold", (1.0, 0.78, 0.2), 0.8, 0.3); PURP = mat("Juwel", (0.62, 0.3, 0.95), 0.2, 0.2)
TEAL = mat("JuwelHell", (0.35, 0.95, 0.9), 0.1, 0.2); RED = mat("RotKnauf", (0.8, 0.18, 0.12))
PAPER = mat("Papier", (0.93, 0.86, 0.68)); INK = mat("Tinte", (0.3, 0.18, 0.08)); ROOF = mat("RoofGreen", (0.32, 0.6, 0.3))
STONE = mat("Stein", (0.55, 0.55, 0.58)); STONED = mat("SteinDunkel", (0.4, 0.4, 0.43)); MUD = mat("Matsch", (0.36, 0.25, 0.14))
WATER = mat("Water", (0.3, 0.6, 0.85), 0.0, 0.1); GRASS = mat("Gras", (0.35, 0.6, 0.25)); SAND = mat("Sand", (0.85, 0.75, 0.52))
KUPF = mat("Kupfer", (0.92, 0.5, 0.22), 0.5, 0.4); EIS = mat("Eisenerz", (0.62, 0.38, 0.3), 0.4, 0.5)
GLUT = mat("Glut", (1.0, 0.36, 0.06), 0.0, 0.5, emit=(0.32, 0.06, 0.0)); KRIS = mat("Kristall", (0.2, 0.68, 0.95), 0.1, 0.3, emit=(0.0, 0.1, 0.2))  # schwach: sonst nur weiße Klumpen
BLUE = mat("Blau", (0.25, 0.45, 0.8)); GREEN = mat("Gruen", (0.3, 0.65, 0.3)); YEL = mat("Gelb", (0.95, 0.8, 0.2))
out = []

# ---------------------------------------------------------------- Kisten (4 Seltenheiten), Deckel mit Scharnier hinten
BAND = [WD, IRON, GOLD, PURP]
for k in range(4):
    r = [box((0.7, 0.46, 0.36), (0, 0, 0.18), WL if k < 2 else WM, 0.02)]
    for x in (-0.3, 0.3):
        r.append(box((0.07, 0.5, 0.38), (x, 0, 0.19), BAND[k], 0.01))
    r.append(box((0.74, 0.06, 0.06), (0, 0.24, 0.05), BAND[k]))
    if k == 3:
        r.append(ico(0.07, (0, 0.25, 0.22), TEAL, 1))
    out.append(join(r, "Kiste%d" % k))
    d = [box((0.72, 0.48, 0.12), (0, 0.24, 0.06), WL if k < 2 else WM, 0.02, taper=(0.92, 0.85))]
    for x in (-0.3, 0.3):
        d.append(box((0.08, 0.5, 0.14), (x, 0.24, 0.06), BAND[k], 0.01))
    d.append(box((0.12, 0.05, 0.12), (0, 0.5, 0.0), GOLD if k > 0 else IRON))  # Schliessblech vorne
    out.append(join(d, "Deckel%d" % k))  # Drehpunkt = Scharnier hinten oben
out.append(join([box((0.16, 0.08, 0.15), (0, 0, 0), GOLD, 0.01), cyl(0.06, 0.04, (0, 0, 0.11), STEEL, 8, rot=(math.pi / 2, 0, 0), r2=0.06)], "Schloss"))
out.append(join([box((0.05, 0.05, 0.95), (0, 0, 0.47), RED, 0.005), box((0.05, 0.2, 0.05), (0, 0.08, 0.95), STEEL, 0.005, rot=(0.5, 0, 0)),
                 box((0.05, 0.14, 0.04), (0, 0.05, 0.0), STEEL, 0.005, rot=(-0.4, 0, 0))], "Brecheisen"))
out.append(join([cyl(0.09, 0.025, (0, 0, 0), GOLD, 10, rot=(math.pi / 2, 0, 0))], "Muenze"))
out.append(join([cyl(0.05, 0.02, (0, 0, 0.12), GOLD, 8, rot=(math.pi / 2, 0, 0)), box((0.025, 0.02, 0.18), (0, 0, 0.0), GOLD),
                 box((0.05, 0.02, 0.03), (0.035, 0, -0.06), GOLD)], "Schluessel"))

# ---------------------------------------------------------------- Ritz-Sammlung: Tafel-Totem mit 12 Plaketten-Plätzen
r = []
for x in (-1.7, 1.7):
    r.append(box((0.3, 0.3, 3.2), (x, 0, 1.6), WD, 0.03, taper=(0.85, 0.85)))
r.append(box((3.6, 0.16, 2.2), (0, 0, 1.75), WM, 0.02))
r.append(box((3.9, 0.5, 0.12), (0, 0, 3.0), WD, 0.02))
for s in (-1, 1):
    r.append(box((4.2, 0.55, 0.06), (0, s * 0.22, 3.2), ROOF, 0.01, rot=(s * 0.45, 0, 0)))
r.append(box((1.6, 0.06, 0.32), (0, 0.11, 2.72), PAPER, 0.01))  # Kopf-Schild (Schrift kommt als Label)
out.append(join(r, "RitzTafel"))
out.append(join([box((0.78, 0.06, 0.42), (0, 0, 0), WD, 0.015), box((0.68, 0.04, 0.32), (0, 0.03, 0), mat("Rinde", (0.66, 0.5, 0.32)))], "RitzPlakette"))
herz = []  # Herz aus zwei Bögen + Spitze, als Umriss geritzt
pts = []
for i in range(25):
    t = i / 24 * 2 * math.pi
    pts.append((16 * math.sin(t) ** 3 / 16 * 0.32, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16 * 0.32))
inner = [(a * 0.78, b * 0.78 + 0.01) for a, b in pts]
for i in range(len(pts) - 1):
    a, b = pts[i], pts[i + 1]
    c, d = inner[i + 1], inner[i]
    herz.append(prism([a, b, c, d], 0.03, (0, 0, 0), RED, plane='XZ'))
out.append(join(herz, "Herz"))

# ---------------------------------------------------------------- Windrad an der Mühle (Turm + Rotor)
r = []
for sx in (-1, 1):
    for sy in (-1, 1):
        r.append(box((0.16, 0.16, 6.6), (sx * 0.55, sy * 0.55, 3.25), WD, 0.02, rot=(-sy * 0.07, sx * 0.07, 0)))
for z in (1.4, 2.9, 4.4):
    r.append(box((1.3 - z * 0.06, 0.08, 0.1), (0, 0.5 - z * 0.03, z), WM))
    r.append(box((1.3 - z * 0.06, 0.08, 0.1), (0, -0.5 + z * 0.03, z), WM))
r.append(box((0.9, 1.2, 0.5), (0, 0, 6.7), WM, 0.03))
r.append(box((0.08, 1.2, 0.5), (0, -1.0, 6.7), WL, 0.01))  # Fahne hinten
r.append(box((1.0, 1.3, 0.08), (0, 0, 7.0), ROOF, 0.01))
out.append(join(r, "Windrad"))
rot = [cyl(0.18, 0.3, (0, 0, 0), IRON, 8, rot=(math.pi / 2, 0, 0))]
for i in range(6):
    a = i * math.pi / 3
    rot.append(box((0.12, 0.05, 1.9), (math.sin(a) * 1.0, 0.05, math.cos(a) * 1.0), WD, 0.005, rot=(0, a, 0)))
    rot.append(box((0.42, 0.03, 1.4), (math.sin(a) * 1.15 + math.cos(a) * 0.2, 0.1, math.cos(a) * 1.15 - math.sin(a) * 0.2), PAPER if i % 2 else WL, 0.005, rot=(0, a, 0)))
out.append(join(rot, "WindradRotor"))

# ---------------------------------------------------------------- Laub/Schlamm: Fußspur, Matsch-Fleck, Waschbach
out.append(join([box((0.13, 0.24, 0.012), (0, 0.02, 0.006), MUD, taper=(1, 1)), box((0.11, 0.08, 0.012), (0, -0.14, 0.006), MUD)], "Fussspur"))
out.append(join([ico(0.1, (0, 0, 0), MUD, 1, (1.0, 0.35, 0.8)), ico(0.05, (0.08, 0.01, 0.05), MUD, 1, (1, 0.4, 1))], "Matschfleck"))
r = [box((9.0, 2.6, 0.06), (0, 0, 0.03), SAND, 0.0)]
r.append(box((8.6, 1.5, 0.05), (0, 0, 0.07), WATER))
for i, (x, y, s) in enumerate([(-4.2, 1.1, 0.45), (-2.6, -1.2, 0.35), (-0.6, 1.25, 0.5), (1.6, -1.25, 0.4), (3.5, 1.15, 0.38), (4.4, -1.0, 0.5), (0.4, 0.2, 0.3)]):
    r.append(ico(s, (x, y, 0.08), STONE if i % 2 else STONED, 1, (1.2, 1.0, 0.55)))
for x in (-0.9, -0.3, 0.3, 0.9):  # Wasch-Steg quer über den Bach
    r.append(box((0.5, 2.8, 0.08), (x + 0.0, 0, 0.32), WL, 0.01))
for x in (-1.1, 1.1):
    for y in (-1.3, 1.3):
        r.append(box((0.14, 0.14, 0.5), (x, y, 0.2), WD, 0.01))
r.append(box((0.5, 0.1, 0.7), (1.6, 1.0, 0.45), WM, 0.01, rot=(0.3, 0, 0)))  # Waschbrett
for z in range(5):
    r.append(box((0.46, 0.04, 0.04), (1.6, 1.03 + z * 0.0, 0.25 + z * 0.12), WD, rot=(0.3, 0, 0)))
out.append(join(r, "Waschbach"))

# ---------------------------------------------------------------- Spitzhacke: Erzfelsen (4 Erze) + Erz-Bank
ERZ = [KUPF, EIS, GLUT, KRIS]
for k in range(4):
    r = [ico(0.75, (0, 0, 0.45), STONED if k % 2 else STONE, 1, (1.2, 1.0, 0.8)), ico(0.45, (0.55, 0.3, 0.3), STONE, 1, (1, 1, 0.8))]
    for j in range(5):
        a = j * 1.3 + k
        r.append(box((0.16, 0.16, 0.3), (math.cos(a) * 0.75, math.sin(a) * 0.65, 0.4 + 0.25 * (j % 2)), ERZ[k], 0.0, rot=(a, 0.6, a * 0.5)))
    if k == 3:
        for j in range(3):
            r.append(cyl(0.1, 0.55, (0.2 * j - 0.2, -0.2, 0.95), KRIS, 6, rot=(0.3 * (j - 1), 0.2, 0), r2=0.02))
    out.append(join(r, "Erzfels%d" % k))
r = [box((2.4, 1.0, 0.12), (0, 0, 0.9), WM, 0.02)]
for x in (-1.05, 1.05):
    for y in (-0.38, 0.38):
        r.append(box((0.14, 0.14, 0.86), (x, y, 0.43), WD, 0.01))
r.append(box((0.6, 0.5, 0.35), (-0.7, 0, 1.13), IRON, 0.04, taper=(1.2, 1)))  # kleiner Amboss
r.append(box((0.2, 0.3, 0.5), (0.7, 0, 1.2), WD, 0.02))  # Schleifbock
for i, m in enumerate([KUPF, EIS, GLUT, KRIS]):  # Erz-Kisten davor
    r.append(box((0.45, 0.4, 0.3), (-0.95 + i * 0.63, 0.85, 0.15), WL, 0.02))
    r.append(ico(0.14, (-0.95 + i * 0.63, 0.85, 0.34), m, 1))
r.append(box((2.6, 0.12, 1.6), (0, -0.62, 1.7), WD, 0.02))  # Rückwand mit Haken
for i in range(3):
    r.append(box((0.06, 0.12, 0.06), (-0.8 + i * 0.8, -0.52, 2.2), IRON))
r.append(box((1.4, 0.05, 0.3), (0, -0.54, 2.35), PAPER, 0.01))
out.append(join(r, "ErzBank"))
out.append(join([cyl(0.32, 0.1, (0, 0, 0), STONE, 12, rot=(0, math.pi / 2, 0)), cyl(0.05, 0.3, (0, 0, 0), IRON, 6, rot=(0, math.pi / 2, 0))], "ErzBankRad"))

# ---------------------------------------------------------------- Baustelle: Gerüst (1 x 1 m Raster, wird skaliert) + Schild
r = []
for x in (-0.5, 0.5):
    for y in (-0.5, 0.5):
        r.append(box((0.06, 0.06, 1.0), (x, y, 0.5), WL))
for z in (0.3, 0.95):
    for s in (-0.5, 0.5):
        r.append(box((1.0, 0.04, 0.05), (0, s, z), WM))
        r.append(box((0.04, 1.0, 0.05), (s, 0, z), WM))
r.append(box((1.35, 0.03, 0.05), (0, 0.5, 0.6), WD, rot=(0, 0.75, 0)))
out.append(join(r, "Geruest"))
out.append(join([box((0.08, 0.08, 1.2), (0, 0, 0.6), WD), box((0.8, 0.06, 0.5), (0, 0.05, 1.15), YEL, 0.01),
                 box((0.66, 0.02, 0.06), (0, 0.09, 1.15), INK, rot=(0, 0.6, 0)), box((0.66, 0.02, 0.06), (0, 0.09, 1.15), INK, rot=(0, -0.6, 0))], "Bauschild"))
out.append(join([box((0.12, 0.12, 0.32), (0, 0, 0.16), WD, 0.01), box((0.32, 0.16, 0.14), (0, 0, 0.36), IRON, 0.02)], "Bauhammer"))

# ---------------------------------------------------------------- Lesepult mit offenem Tagebuch
r = [box((0.7, 0.6, 0.12), (0, 0, 0.06), WD, 0.02), box((0.22, 0.22, 1.0), (0, 0, 0.55), WM, 0.02, taper=(0.8, 0.8))]
r.append(box((0.9, 0.62, 0.08), (0, 0, 1.12), WD, 0.02, rot=(0.35, 0, 0)))
r.append(box((0.4, 0.5, 0.05), (-0.21, 0.02, 1.19), PAPER, 0.005, rot=(0.35, 0, 0.08)))
r.append(box((0.4, 0.5, 0.05), (0.21, 0.02, 1.19), PAPER, 0.005, rot=(0.35, 0, -0.08)))
r.append(box((0.84, 0.56, 0.03), (0, 0, 1.16), RED, 0.005, rot=(0.35, 0, 0)))  # Einband
for i in range(4):
    r.append(box((0.28, 0.01, 0.015), (-0.21, 0.1 - i * 0.09, 1.24 - i * 0.03), INK, rot=(0.35, 0, 0)))
r.append(cyl(0.05, 0.2, (0.35, 0.2, 1.24), mat("Kerze", (0.95, 0.92, 0.8)), 6))
r.append(box((0.04, 0.25, 0.02), (0.3, -0.15, 1.2), WD, rot=(0.35, 0, 0.3)))  # Feder
out.append(join(r, "Lesepult"))

# ---------------------------------------------------------------- Kartentisch: Tisch mit Relief (Ringe der Zonen, Camp in der Mitte)
r = []
for x in (-1.1, 1.1):
    for y in (-1.1, 1.1):
        r.append(box((0.16, 0.16, 0.9), (x, y, 0.45), WD, 0.01))
r.append(box((2.7, 2.7, 0.12), (0, 0, 0.96), WM, 0.02))
r.append(box((2.5, 2.5, 0.04), (0, 0, 1.04), PAPER, 0.0))
ZF = [GRASS, mat("Gras2", (0.28, 0.5, 0.22)), mat("Gras3", (0.25, 0.42, 0.25)), mat("Moos", (0.4, 0.45, 0.3)), STONE]
for i in range(5):
    rr = 1.15 - i * 0.2
    r.append(cyl(rr, 0.04 + i * 0.03, (0, 0, 1.08 + i * 0.03), ZF[i], 16))
r.append(cyl(0.12, 0.08, (0, 0, 1.28), WL, 8))  # Camp
r.append(box((0.04, 0.04, 0.3), (0, 0, 1.42), WD))
r.append(box((0.18, 0.02, 0.12), (0.09, 0, 1.52), RED))
out.append(join(r, "Kartentisch"))
out.append(join([cyl(0.035, 0.18, (0, 0, 0.09), WD, 6), ico(0.06, (0, 0, 0.2), WL, 1)], "KartenPin"))

# ---------------------------------------------------------------- Team-Brett: Pinnwand mit vier Feldern und kleinem Dach
r = []
for x in (-1.3, 1.3):
    r.append(box((0.2, 0.2, 2.6), (x, 0, 1.3), WD, 0.02))
r.append(box((2.6, 0.12, 1.6), (0, 0, 1.6), WM, 0.02))
for i in range(4):
    r.append(box((0.55, 0.04, 0.95), (-0.93 + i * 0.62, 0.07, 1.55), PAPER, 0.005))
r.append(box((2.9, 0.5, 0.08), (0, 0.05, 2.55), ROOF, 0.01, rot=(0.25, 0, 0)))
out.append(join(r, "TeamBrett"))

export(os.path.join(M, "welt6.glb"), out)
print("OK welt6", len(out))
