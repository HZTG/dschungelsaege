# C-Liste: Team-Bauwerk (Aussichtsturm), Wochen-Wettbewerb, Skulpturen-Park (bauwerk.gd, wettbewerb.gd, skulpturen.gd).
# Turm: Fundament, Stock (3.2 hoch, 5x), Plattform, Dach + Fahne + Fernrohr, Geruest (um das Stockwerk im Bau),
#       Kran (KranTurm, KranArm mit Drehpunkt oben, KranSeil 1 m lang nach unten, KranLast), Brettbock + BockBlatt,
#       Bautafel, Brett, KohleSack, Arbeiter + ArbeiterArm (Hammer, Drehpunkt Schulter), Besucher.
# Wettbewerb: WettBrett, Podest, Pokal, PokalRegal.  Park: Sockel, Schnitzbock, Rohling, Vorlagen, Parkbank, ParkSchild,
#       Motive Baer, Affe, Totem, Holzfaeller, Pilz, Tukan; Werkzeuge Messer, Kettensaege (Ursprung Griff).
# Vorderseite = Blender +Y (Godot -Z), Ursprung am Boden.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
STONE = mat("Stein", (0.55, 0.53, 0.5)); STONED = mat("SteinDunkel", (0.4, 0.39, 0.37))
ROOF = mat("RoofRed", (0.75, 0.28, 0.2)); ROOF2 = mat("RoofRedDark", (0.58, 0.2, 0.15))
IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5); STEEL = mat("Stahl", (0.78, 0.8, 0.84), 0.8, 0.3)
GELB = mat("KranGelb", (0.95, 0.72, 0.15)); GELBD = mat("KranGelbDunkel", (0.7, 0.5, 0.1))
FAHNE = mat("Fahne", (0.85, 0.2, 0.15)); SACK = mat("Sack", (0.62, 0.5, 0.33)); KOHLE = mat("Kohle", (0.12, 0.12, 0.13))
HEMD = mat("Karohemd", (0.75, 0.2, 0.18)); HEMD2 = mat("HemdBlau", (0.25, 0.4, 0.7)); HAUT = mat("Haut", (0.85, 0.62, 0.45))
HOSE = mat("Hose", (0.32, 0.26, 0.2)); SCHUH = mat("Schuh", (0.25, 0.18, 0.12)); BART = mat("Bart", (0.45, 0.25, 0.12))
GOLD = mat("Gold", (1.0, 0.78, 0.2), 0.85, 0.3); SILBER = mat("Silber", (0.82, 0.84, 0.88), 0.85, 0.3)
CARV = mat("Schnitzholz", (0.8, 0.6, 0.38)); CARVD = mat("SchnitzDunkel", (0.5, 0.33, 0.18)); CARVR = mat("SchnitzRot", (0.7, 0.3, 0.2))
CARVB = mat("SchnitzBlau", (0.3, 0.45, 0.65)); CARVG = mat("SchnitzGruen", (0.4, 0.6, 0.3)); SCHWARZ = mat("Schwarz", (0.08, 0.08, 0.08))
WEISS = mat("Weiss", (0.95, 0.93, 0.88)); PAPER = mat("Papier", (0.93, 0.86, 0.68)); GRAS = mat("Moos", (0.35, 0.55, 0.25))
objs = []

# ================================================================ Turm (6 x 6, Ecken bei +-2.8)
r = []
for i in range(4):  # Fundament: Steinring mit Holzkranz
    a = i * math.pi / 2
    r.append(box((7.0, 0.9, 0.6), (math.cos(a) * 3.05, math.sin(a) * 3.05, 0.3), STONE if i % 2 else STONED, 0.05, rot=(0, 0, a + math.pi / 2)))
r.append(box((6.2, 6.2, 0.55), (0, 0, 0.275), STONED, 0.04))
r.append(box((7.2, 7.2, 0.22), (0, 0, 0.69), WD, 0.03))
for x in (-2.8, 2.8):
    for y in (-2.8, 2.8):
        r.append(box((0.7, 0.7, 0.3), (x, y, 0.95), STONE, 0.05))  # Pfosten-Schuhe
objs.append(join(r, "Fundament"))

r = []
H = 3.2
for x in (-2.8, 2.8):
    for y in (-2.8, 2.8):
        r.append(box((0.36, 0.36, H), (x, y, H / 2), WD, 0.03))
d = math.hypot(5.6, H - 0.4)
ang = math.atan2(H - 0.4, 5.6)
for s in range(4):  # Kreuzstreben auf jeder Seite (knapp außen vor den Pfosten)
    a = s * math.pi / 2
    for k in (-1, 1):
        o = box((d, 0.14, 0.2), (0, 0, 0), WM, 0.02, rot=(0, k * ang, 0))
        o.rotation_euler = (0, 0, a)
        o.location = (math.sin(a) * 2.95, -math.cos(a) * 2.95, H / 2)
        r.append(o)
    o = box((5.6, 0.16, 0.22), (0, 0, 0), WL, 0.02)  # Riegel
    o.rotation_euler = (0, 0, a); o.location = (math.sin(a) * 2.95, -math.cos(a) * 2.95, 0.35)
    r.append(o)
for i in range(10):  # Boden aus Brettern
    r.append(box((0.58, 6.0, 0.14), (-2.7 + i * 0.6, 0, H - 0.07), WL if i % 2 else WM, 0.01))
for i in range(9):  # Leiter innen an der Rückwand
    r.append(box((0.9, 0.08, 0.08), (0, -2.5, 0.3 + i * 0.35), WD, 0.01))
for x in (-0.45, 0.45):
    r.append(box((0.1, 0.1, H), (x, -2.5, H / 2), WD, 0.01))
objs.append(join(r, "Stock"))

r = []  # Plattform: 8.4 x 8.4, Geländer, Streben nach unten
r.append(box((8.4, 8.4, 0.22), (0, 0, 0.11), WL, 0.02))
for i in range(14):
    r.append(box((0.08, 8.4, 0.02), (-3.9 + i * 0.6, 0, 0.23), WD))
for s in range(4):
    a = s * math.pi / 2
    o = box((8.4, 0.12, 0.12), (0, 0, 0), WM, 0.02); o.rotation_euler = (0, 0, a); o.location = (math.sin(a) * 4.1, -math.cos(a) * 4.1, 1.05); r.append(o)
    o = box((8.4, 0.08, 0.08), (0, 0, 0), WM, 0.01); o.rotation_euler = (0, 0, a); o.location = (math.sin(a) * 4.1, -math.cos(a) * 4.1, 0.6); r.append(o)
    for k in range(8):
        t = -3.85 + k * 1.1
        r.append(box((0.12, 0.12, 0.9), (math.cos(a) * t + math.sin(a) * 4.1, math.sin(a) * t - math.cos(a) * 4.1, 0.65), WD, 0.01))
for x in (-1, 1):
    for y in (-1, 1):
        r.append(box((0.18, 0.18, 1.9), (x * 3.3, y * 3.3, -0.7), WD, 0.02, rot=(y * 0.45, -x * 0.45, 0)))
objs.append(join(r, "Plattform"))

r = []  # Dach auf vier Pfosten, Fahnenmast
for x in (-3.6, 3.6):
    for y in (-3.6, 3.6):
        r.append(box((0.26, 0.26, 2.7), (x, y, 1.35 + 0.22), WD, 0.02))
for s in range(4):
    a = s * math.pi / 2
    o = box((7.6, 0.2, 0.24), (0, 0, 0), WM, 0.02); o.rotation_euler = (0, 0, a); o.location = (math.sin(a) * 3.6, -math.cos(a) * 3.6, 2.85); r.append(o)
roof = cyl(6.2, 2.2, (0, 0, 4.05), ROOF, 4, r2=0.2, rot=(0, 0, math.pi / 4))
r.append(roof)
r.append(cyl(6.3, 0.14, (0, 0, 2.98), ROOF2, 4, rot=(0, 0, math.pi / 4)))
r.append(cyl(0.09, 3.2, (0, 0, 6.6), WD, 6))
r.append(ico(0.16, (0, 0, 8.25), GOLD, 1))
objs.append(join(r, "Dach"))
r = [box((1.5, 0.04, 0.9), (0.75, 0, 0), FAHNE, 0.0), box((0.3, 0.05, 0.3), (0.75, 0, 0), WEISS)]
objs.append(join(r, "Fahne"))
r = [cyl(0.09, 0.9, (0, 0.1, 0), STEEL, 8, rot=(math.pi / 2, 0, 0), r2=0.06), cyl(0.1, 0.06, (0, 0.55, 0), GOLD, 8, rot=(math.pi / 2, 0, 0)),
     cyl(0.07, 0.08, (0, -0.37, 0), IRON, 8, rot=(math.pi / 2, 0, 0))]
objs.append(join(r, "Fernrohr"))
r = []
for k in range(3):
    a = k * 2 * math.pi / 3
    r.append(box((0.06, 0.06, 1.25), (math.cos(a) * 0.28, math.sin(a) * 0.28, 0.6), WD, 0.01, rot=(math.sin(a) * 0.4, -math.cos(a) * 0.4, 0)))
r.append(box((0.18, 0.18, 0.1), (0, 0, 1.2), IRON))
objs.append(join(r, "FernrohrBein"))

r = []  # Gerüst um ein Stockwerk: Stangen bei +-3.6, Laufbretter bei 1.6 und 3.2
for x in (-3.6, 0.0, 3.6):
    for y in (-3.6, 0.0, 3.6):
        if x == 0 and y == 0:
            continue
        r.append(cyl(0.07, H, (x, y, H / 2), STEEL, 6))
for z in (1.6, 3.15):
    for s in range(4):
        a = s * math.pi / 2
        o = box((7.4, 0.6, 0.06), (0, 0, 0), WL, 0.01); o.rotation_euler = (0, 0, a); o.location = (math.sin(a) * 3.35, -math.cos(a) * 3.35, z); r.append(o)
        o = cyl(0.04, 7.2, (0, 0, 0), STEEL, 5); o.rotation_euler = (0, math.pi / 2, a); o.location = (math.sin(a) * 3.65, -math.cos(a) * 3.65, z + 0.9); r.append(o)
objs.append(join(r, "Geruest"))

# ---- Kran: Mast 28 m, Arm mit Drehpunkt oben
r = [box((1.6, 1.6, 0.5), (0, 0, 0.25), STONED, 0.05)]
for x in (-0.4, 0.4):
    for y in (-0.4, 0.4):
        r.append(box((0.12, 0.12, 28.0), (x, y, 14.0), GELB, 0.01))
for i in range(14):
    z = 1.0 + i * 2.0
    for s in range(4):
        a = s * math.pi / 2
        o = box((1.05, 0.07, 0.07), (0, 0, 0), GELBD); o.rotation_euler = (0, -0.9 if i % 2 else 0.9, a); o.location = (math.sin(a) * 0.4, -math.cos(a) * 0.4, z + 1.0); r.append(o)
objs.append(join(r, "KranTurm"))
r = [box((1.0, 1.0, 0.4), (0, 0, 0.2), GELBD, 0.02)]
r.append(box((1.1, 1.2, 1.1), (0.75, 0.4, -0.45), GELB, 0.03))  # Kabine
r.append(box((0.9, 0.04, 0.6), (0.75, 1.01, -0.35), mat("Glas", (0.6, 0.8, 0.9), 0.1, 0.1)))
for z in (0.45, 1.25):
    for x in (-0.3, 0.3):
        r.append(box((0.1, 16.0, 0.1), (x, 4.0, z), GELB, 0.01))
for i in range(15):  # Gitter im Arm
    r.append(box((0.07, 0.07, 1.0), (0, -3.5 + i * 1.07, 0.85), GELBD, rot=(0.7 if i % 2 else -0.7, 0, 0)))
r.append(box((1.3, 1.6, 1.0), (0, -3.4, 0.0), STONE, 0.05))  # Gegengewicht
r.append(box((0.4, 0.4, 2.0), (0, 0, 1.3), GELBD))  # Spitze
r.append(box((0.5, 0.5, 0.25), (0, 9.0, 0.3), IRON, 0.02))  # Laufkatze bei y=9
objs.append(join(r, "KranArm"))
objs.append(join([box((0.04, 0.04, 1.0), (0, 0, -0.5), IRON)], "KranSeil"))
r = [box((0.12, 0.3, 0.3), (0, 0, -0.15), IRON, 0.02), cyl(0.12, 0.05, (0, 0, -0.4), STEEL, 6, rot=(math.pi / 2, 0, 0))]
for i in range(3):
    r.append(box((1.8, 0.22, 0.08), (0, -0.25 + i * 0.25, -0.75), WL if i % 2 else WM, 0.01))
    r.append(box((1.8, 0.22, 0.08), (0, -0.25 + i * 0.25, -0.84), WM, 0.01))
r.append(box((0.03, 0.8, 0.6), (-0.7, 0, -0.5), mat("Seil", (0.8, 0.7, 0.5)), rot=(0, 0.6, 0)))
r.append(box((0.03, 0.8, 0.6), (0.7, 0, -0.5), mat("Seil", (0.8, 0.7, 0.5)), rot=(0, -0.6, 0)))
objs.append(join(r, "KranLast"))

# ---- Brettbock mit Kreissäge (Blatt eigenes Teil bei (0, 0, 1.0), dreht um Godot X)
r = [box((2.4, 0.9, 0.12), (0, 0, 0.9), WL, 0.02)]
for x in (-1.05, 1.05):
    for y in (-0.35, 0.35):
        r.append(box((0.12, 0.12, 0.9), (x, y, 0.45), WD, 0.02))
r.append(box((0.5, 0.5, 0.35), (0, -0.25, 0.68), IRON, 0.02))  # Motor
r.append(box((0.08, 0.6, 0.35), (0.25, 0, 1.15), STEEL, rot=(0, 0, 0)))  # Schutzhaube
objs.append(join(r, "Brettbock"))
r = [cyl(0.38, 0.03, (0, 0, 0), STEEL, 16, rot=(0, math.pi / 2, 0))]
for k in range(8):
    a = k * math.pi / 4
    r.append(box((0.035, 0.1, 0.1), (0, math.cos(a) * 0.4, math.sin(a) * 0.4), STEEL, rot=(a, 0, 0)))
r.append(cyl(0.06, 0.06, (0, 0, 0), IRON, 6, rot=(0, math.pi / 2, 0)))
objs.append(join(r, "BockBlatt"))
objs.append(join([box((1.8, 0.24, 0.08), (0, 0, 0.04), WL, 0.01), box((1.8, 0.02, 0.02), (0, 0.11, 0.07), WM)], "Brett"))
r = [box((0.5, 0.4, 0.55), (0, 0, 0.28), SACK, 0.06, taper=(0.8, 0.85)), box((0.36, 0.28, 0.08), (0, 0, 0.58), KOHLE, 0.03)]
r.append(box((0.08, 0.08, 0.12), (0, 0, 0.62), mat("Seil", (0.8, 0.7, 0.5))))
objs.append(join(r, "KohleSack"))

# ---- Bautafel: 2.6 x 1.6 Fläche auf zwei Beinen (Mitte z=1.7), Vorderseite +Y
r = []
for x in (-1.4, 1.4):
    r.append(box((0.18, 0.18, 2.8), (x, 0, 1.4), WD, 0.02))
r.append(box((3.0, 0.12, 1.85), (0, 0, 1.7), WM, 0.02))
r.append(box((2.8, 0.03, 1.65), (0, 0.07, 1.7), PAPER))
for s in (-1, 1):
    r.append(box((3.4, 0.4, 0.06), (0, s * 0.17, 2.85), ROOF if s > 0 else ROOF2, 0.01, rot=(s * 0.45, 0, 0)))
objs.append(join(r, "Bautafel"))


# ---- Figuren
def figur(name, hemd, kopf):
    r = []
    for x in (-0.13, 0.13):
        r.append(box((0.17, 0.2, 0.8), (x, 0, 0.4), HOSE, 0.02))
        r.append(box((0.2, 0.3, 0.12), (x, 0.04, 0.06), SCHUH, 0.02))
    r.append(box((0.52, 0.32, 0.65), (0, 0, 1.12), hemd, 0.03, taper=(1.1, 1.0)))
    r.append(box((0.14, 0.14, 0.55), (-0.33, 0, 1.15), hemd, 0.02, rot=(0, 0.15, 0)))
    r.append(box((0.12, 0.12, 0.12), (-0.38, 0.03, 0.86), HAUT, 0.02))
    r.append(box((0.34, 0.32, 0.34), (0, 0, 1.64), HAUT, 0.04))
    r.append(box((0.08, 0.1, 0.08), (0, 0.19, 1.62), HAUT, 0.01))
    for sx in (-0.08, 0.08):
        r.append(box((0.05, 0.02, 0.05), (sx, 0.17, 1.7), SCHWARZ))
    r += kopf
    if name == "Besucher":
        r.append(box((0.14, 0.14, 0.55), (0.33, 0, 1.15), hemd, 0.02, rot=(0, -0.15, 0)))
        r.append(box((0.12, 0.12, 0.12), (0.38, 0.03, 0.86), HAUT, 0.02))
    objs.append(join(r, name))


figur("Arbeiter", HEMD, [cyl(0.22, 0.16, (0, 0, 1.86), GELB, 8, r2=0.17), cyl(0.27, 0.03, (0, 0.03, 1.79), GELB, 8),
                         box((0.3, 0.08, 0.12), (0, 0.17, 1.52), BART, 0.01)])
figur("Besucher", HEMD2, [cyl(0.3, 0.03, (0, 0, 1.83), mat("Strohhut", (0.9, 0.8, 0.45)), 8), cyl(0.18, 0.16, (0, 0, 1.92), mat("Strohhut", (0.9, 0.8, 0.45)), 8, r2=0.15)])
r = [box((0.14, 0.14, 0.55), (0, 0, -0.25), HEMD, 0.02), box((0.12, 0.12, 0.12), (0, 0, -0.56), HAUT, 0.02),
     box((0.05, 0.05, 0.35), (0, 0.12, -0.6), WD, rot=(1.57, 0, 0)), box((0.1, 0.22, 0.1), (0, 0.28, -0.6), IRON, 0.01)]
objs.append(join(r, "ArbeiterArm"))

# ================================================================ Wettbewerb
r = []  # Brett 3.2 breit, Fläche 2.9 x 1.7 (Mitte z=1.75)
for x in (-1.7, 1.7):
    r.append(box((0.22, 0.22, 3.4), (x, 0, 1.7), WD, 0.03))
r.append(box((3.4, 0.14, 2.0), (0, 0, 1.75), WM, 0.02))
r.append(box((2.95, 0.03, 1.75), (0, 0.08, 1.75), mat("Kork", (0.72, 0.55, 0.35))))
for x, y, c in ((-1.0, 2.25, PAPER), (0.9, 1.25, PAPER), (1.1, 2.3, mat("ZettelGelb", (0.95, 0.85, 0.4)))):
    r.append(box((0.5, 0.02, 0.35), (x, 0.1, y), c))
r.append(box((2.4, 0.12, 0.45), (0, 0.02, 3.0), WD, 0.02))
r.append(box((2.25, 0.03, 0.34), (0, 0.08, 3.0), WL, 0.01))
for s in (-1, 1):
    r.append(box((3.9, 0.45, 0.06), (0, s * 0.2, 3.38), ROOF if s > 0 else ROOF2, 0.01, rot=(s * 0.42, 0, 0)))
objs.append(join(r, "WettBrett"))
r = [box((1.2, 1.2, 1.0), (0, 0, 0.5), WL, 0.03), box((1.2, 1.2, 0.7), (-1.22, 0, 0.35), WM, 0.03), box((1.2, 1.2, 0.45), (1.22, 0, 0.225), WM, 0.03)]
r.append(box((3.8, 1.5, 0.08), (0, 0, 0.04), mat("Teppich", (0.7, 0.18, 0.15))))
for x, h in ((0, 1.0), (-1.22, 0.7), (1.22, 0.45)):
    r.append(box((1.24, 1.24, 0.08), (x, 0, h), WD, 0.01))
objs.append(join(r, "Podest"))
r = [box((0.3, 0.3, 0.08), (0, 0, 0.04), WD, 0.01), cyl(0.06, 0.18, (0, 0, 0.17), GOLD, 8), cyl(0.18, 0.28, (0, 0, 0.4), GOLD, 8, r2=0.26),
     cyl(0.08, 0.04, (0, 0, 0.27), GOLD, 8)]
for s in (-1, 1):
    r.append(box((0.06, 0.04, 0.2), (s * 0.3, 0, 0.42), GOLD, rot=(0, s * 0.3, 0)))
objs.append(join(r, "Pokal"))
r = []  # Regal 2.6 breit, Fächer bei z 0.1, 0.65, 1.2, 1.75
for x in (-1.25, 1.25):
    r.append(box((0.1, 0.5, 2.3), (x, 0, 1.15), WD, 0.02))
for z in (0.08, 0.63, 1.18, 1.73, 2.28):
    r.append(box((2.6, 0.5, 0.06), (0, 0, z), WM, 0.01))
r.append(box((2.6, 0.04, 2.3), (0, -0.23, 1.15), WD))
r.append(box((1.6, 0.08, 0.32), (0, 0.0, 2.5), WD, 0.02))
r.append(box((1.48, 0.03, 0.24), (0, 0.05, 2.5), GOLD))
objs.append(join(r, "PokalRegal"))

# ================================================================ Skulpturen-Park
r = [box((1.1, 1.1, 0.15), (0, 0, 0.075), STONED, 0.03), box((0.9, 0.9, 0.5), (0, 0, 0.4), STONE, 0.04), box((1.0, 1.0, 0.1), (0, 0, 0.7), STONED, 0.03),
     box((0.5, 0.03, 0.18), (0, 0.46, 0.42), GOLD)]
objs.append(join(r, "Sockel"))
r = [box((2.2, 1.0, 0.14), (0, 0, 0.85), WL, 0.02)]  # Schnitzbank, rechts davon der Drehteller (Godot x=-1.6)
for x in (-0.95, 0.95):
    for y in (-0.4, 0.4):
        r.append(box((0.14, 0.14, 0.85), (x, y, 0.42), WD, 0.02))
r.append(box((2.0, 0.8, 0.06), (0, 0, 0.25), WM, 0.01))
for i, x in enumerate((-0.7, -0.35, 0.0)):  # Schnitzeisen
    r.append(box((0.04, 0.3, 0.03), (x, 0.1, 0.94), STEEL, rot=(0, 0, 0.2 * i)))
    r.append(box((0.06, 0.12, 0.05), (x, -0.08, 0.94), WD, rot=(0, 0, 0.2 * i)))
r.append(cyl(0.55, 0.3, (1.6, 0, 0.15), STONED, 8))  # Drehteller-Sockel (Rohling steht bei x=1.6, z=0.3)
r.append(cyl(0.5, 0.06, (1.6, 0, 0.33), WD, 8))
for k in range(5):
    r.append(box((0.12, 0.08, 0.04), (0.4 + k * 0.3, -0.2 - (k % 2) * 0.2, 0.02), mat("Spaene", (0.9, 0.75, 0.5)), rot=(0, 0, k)))
objs.append(join(r, "Schnitzbock"))
r = [cyl(0.38, 1.7, (0, 0, 0.85), mat("Rinde", (0.45, 0.3, 0.18)), 9), cyl(0.34, 0.03, (0, 0, 1.71), CARV, 9)]
objs.append(join(r, "Rohling"))
r = [box((3.2, 0.45, 0.08), (0, 0, 1.0), WM, 0.01)]  # Vorlagen-Brett: 6 Plätze bei x = -1.35 + i*0.54, z 1.04
for x in (-1.5, 1.5):
    r.append(box((0.12, 0.4, 1.04), (x, 0, 0.52), WD, 0.02))
r.append(box((3.2, 0.06, 0.3), (0, -0.2, 1.75), WD, 0.02))
r.append(box((3.0, 0.03, 0.22), (0, -0.16, 1.75), WL))
for x in (-1.5, 1.5):
    r.append(box((0.08, 0.08, 0.8), (x, -0.2, 1.4), WD))
objs.append(join(r, "Vorlagen"))
r = [box((2.0, 0.5, 0.1), (0, 0, 0.48), WL, 0.02), box((2.0, 0.1, 0.45), (0, -0.25, 0.78), WL, 0.02)]
for x in (-0.85, 0.85):
    r.append(box((0.12, 0.45, 0.45), (x, 0, 0.22), WD, 0.02))
objs.append(join(r, "Parkbank"))
r = []
for x in (-1.6, 1.6):
    r.append(box((0.24, 0.24, 3.2), (x, 0, 1.6), WD, 0.03, taper=(0.8, 0.8)))
r.append(box((3.6, 0.16, 0.6), (0, 0, 2.85), WM, 0.02))
r.append(box((3.3, 0.03, 0.46), (0, 0.09, 2.85), WL, 0.01))
for x in (-1.6, 1.6):
    r.append(ico(0.3, (x, 0, 3.3), GRAS, 1))
objs.append(join(r, "ParkSchild"))


# ---- Motive (ca. 1.6 hoch, Ursprung am Boden)
def motiv(name, parts):
    objs.append(join(parts, name))


motiv("Baer", [box((0.7, 0.55, 0.75), (0, 0, 0.4), CARV, 0.06, taper=(0.85, 0.85)), box((0.6, 0.5, 0.5), (0, 0.02, 1.0), CARV, 0.05),
               box((0.45, 0.42, 0.38), (0, 0.04, 1.42), CARV, 0.05), box((0.2, 0.15, 0.14), (0, 0.27, 1.38), CARVD, 0.03),
               box((0.07, 0.04, 0.06), (0, 0.35, 1.42), SCHWARZ), box((0.13, 0.1, 0.13), (-0.18, 0, 1.66), CARV, 0.02), box((0.13, 0.1, 0.13), (0.18, 0, 1.66), CARV, 0.02),
               box((0.05, 0.03, 0.05), (-0.1, 0.25, 1.5), SCHWARZ), box((0.05, 0.03, 0.05), (0.1, 0.25, 1.5), SCHWARZ),
               box((0.16, 0.2, 0.45), (-0.36, 0.12, 0.98), CARV, 0.03, rot=(-0.6, 0, 0)), box((0.16, 0.2, 0.45), (0.36, 0.12, 0.98), CARV, 0.03, rot=(-0.6, 0, 0)),
               cyl(0.12, 0.25, (0, 0.34, 0.85), mat("Honig", (0.95, 0.65, 0.15)), 7)])
motiv("Affe", [box((0.4, 0.35, 0.5), (0, 0, 0.55), CARVD, 0.05), box((0.5, 0.42, 0.42), (0, 0, 1.05), CARVD, 0.05), box((0.34, 0.06, 0.28), (0, 0.21, 1.0), CARV, 0.03),
               box((0.16, 0.08, 0.16), (-0.3, 0, 1.12), CARV, 0.02), box((0.16, 0.08, 0.16), (0.3, 0, 1.12), CARV, 0.02),
               box((0.05, 0.03, 0.05), (-0.08, 0.25, 1.08), SCHWARZ), box((0.05, 0.03, 0.05), (0.08, 0.25, 1.08), SCHWARZ),
               box((0.12, 0.12, 0.7), (-0.32, 0, 1.25), CARVD, 0.02, rot=(0, 0.35, 0)), box((0.12, 0.12, 0.7), (0.32, 0, 1.25), CARVD, 0.02, rot=(0, -0.35, 0)),
               box((0.12, 0.12, 0.45), (-0.15, 0.05, 0.15), CARVD, 0.02), box((0.12, 0.12, 0.45), (0.15, 0.05, 0.15), CARVD, 0.02),
               box((0.18, 0.18, 0.18), (0, 0.0, 1.65), mat("Banane", (0.98, 0.84, 0.2)), 0.03, rot=(0, 0.5, 0.3)),
               box((0.08, 0.08, 0.5), (0, -0.25, 0.4), CARVD, 0.02, rot=(0.8, 0, 0))])
t = [box((0.7, 0.7, 0.3), (0, 0, 0.15), CARVD, 0.03)]
for i, c in enumerate((CARVR, CARVB, CARVG)):
    z = 0.3 + i * 0.45
    t.append(box((0.6, 0.6, 0.44), (0, 0, z + 0.22), CARV, 0.04))
    t.append(box((0.4, 0.05, 0.08), (0, 0.31, z + 0.12), c))
    t.append(box((0.1, 0.05, 0.1), (-0.14, 0.31, z + 0.3), SCHWARZ))
    t.append(box((0.1, 0.05, 0.1), (0.14, 0.31, z + 0.3), SCHWARZ))
    t.append(box((0.08, 0.08, 0.12), (0, 0.33, z + 0.22), c))
t.append(box((1.3, 0.2, 0.18), (0, 0, 1.45), CARVR, 0.03, taper=(0.4, 1)))
t.append(box((0.3, 0.3, 0.25), (0, 0, 1.62), CARVB, 0.04, taper=(0.3, 0.3)))
motiv("Totem", t)
motiv("Holzfaeller", [box((0.17, 0.2, 0.62), (-0.12, 0, 0.31), CARVD, 0.02), box((0.17, 0.2, 0.62), (0.12, 0, 0.31), CARVD, 0.02),
                      box((0.5, 0.32, 0.55), (0, 0, 0.88), CARVR, 0.03), box((0.3, 0.28, 0.3), (0, 0, 1.32), CARV, 0.04),
                      box((0.32, 0.12, 0.25), (0, 0.13, 1.2), CARVD, 0.02), cyl(0.2, 0.18, (0, 0, 1.55), CARVD, 6, r2=0.16),
                      box((0.12, 0.12, 0.5), (0.32, 0, 1.0), CARVR, 0.02, rot=(0, -0.5, 0)), box((0.12, 0.12, 0.5), (-0.32, 0, 1.0), CARVR, 0.02, rot=(0, 0.5, 0)),
                      box((0.06, 0.06, 1.0), (0.48, 0.05, 1.25), CARVD, rot=(0, -0.2, 0)), box((0.32, 0.06, 0.22), (0.6, 0.05, 1.68), STEEL, 0.01, rot=(0, -0.2, 0)),
                      box((0.04, 0.03, 0.04), (-0.07, 0.15, 1.36), SCHWARZ), box((0.04, 0.03, 0.04), (0.07, 0.15, 1.36), SCHWARZ)])
motiv("Pilz", [cyl(0.25, 0.9, (0, 0, 0.45), WEISS, 8, r2=0.2), cyl(0.75, 0.55, (0, 0, 1.15), CARVR, 8, r2=0.15),
               ico(0.12, (0.3, 0.35, 1.2), WEISS, 1), ico(0.1, (-0.35, 0.2, 1.25), WEISS, 1), ico(0.1, (0.0, -0.4, 1.22), WEISS, 1), ico(0.08, (0.05, 0.1, 1.42), WEISS, 1),
               box((0.05, 0.03, 0.08), (-0.08, 0.22, 0.6), SCHWARZ), box((0.05, 0.03, 0.08), (0.08, 0.22, 0.6), SCHWARZ),
               cyl(0.35, 0.3, (0.55, 0.2, 0.15), CARVD, 7, r2=0.2), cyl(0.12, 0.25, (0.55, 0.2, 0.4), WEISS, 6)])
motiv("Tukan", [cyl(0.35, 0.3, (0, 0, 0.15), CARVD, 8), box((0.12, 0.6, 0.12), (0, 0, 0.35), CARVD, 0.02),
                box((0.45, 0.5, 0.7), (0, 0, 0.8), SCHWARZ, 0.06, taper=(0.8, 0.8)), box((0.3, 0.06, 0.3), (0, 0.24, 0.95), WEISS, 0.03),
                box((0.38, 0.4, 0.36), (0, 0.02, 1.32), SCHWARZ, 0.05), box((0.18, 0.6, 0.2), (0, 0.48, 1.3), mat("Schnabel", (1.0, 0.6, 0.1)), 0.04, taper=(0.6, 0.8)),
                box((0.18, 0.12, 0.08), (0, 0.72, 1.3), CARVR, 0.02), ico(0.06, (-0.15, 0.1, 1.38), WEISS, 1), ico(0.06, (0.15, 0.1, 1.38), WEISS, 1),
                box((0.3, 0.3, 0.5), (0, -0.3, 0.45), SCHWARZ, 0.03, rot=(0.5, 0, 0))])

# ---- Werkzeuge (Ursprung Griff, Klinge nach +Y)
r = [box((0.05, 0.16, 0.06), (0, 0, 0), WD, 0.01), box((0.02, 0.24, 0.05), (0, 0.2, 0.0), STEEL, 0.0), box((0.07, 0.03, 0.08), (0, 0.08, 0), IRON)]
objs.append(join(r, "Messer"))
r = [box((0.16, 0.36, 0.22), (0, 0.0, 0.0), mat("SaegeOrange", (0.95, 0.45, 0.12)), 0.02), box((0.04, 0.62, 0.12), (0, 0.48, 0.0), STEEL, 0.01),
     box((0.05, 0.64, 0.02), (0, 0.48, 0.065), IRON), box((0.05, 0.64, 0.02), (0, 0.48, -0.065), IRON),
     box((0.04, 0.2, 0.04), (0, -0.12, 0.16), SCHWARZ), box((0.06, 0.06, 0.12), (0.1, 0.1, 0.1), SCHWARZ)]
objs.append(join(r, "Kettensaege"))

export(os.path.join(M, "bauwerk.glb"), objs)
print("OK bauwerk", len(objs))
