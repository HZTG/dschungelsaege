# Update 122 (C-Liste): Außenposten, Wegweiser-Netz, Händler-Karawane.
# Teile (Ursprung = Boden-Mitte, Vorderseite = Blender +Y = Godot -Z):
#  Außenposten: PostenBauplatz, PostenZelt, PostenFeuer, PostenKiste, PostenStapel, PostenDach
#  Wegweiser:   WegPfosten, WegArm (zeigt nach +X, Ursprung am Pfosten), Gondel (Korb, Ursprung = Korb-Boden), GondelRolle
#  Karawane:    EselKoerper, EselBein, LamaKoerper, LamaBein (Ursprung Hüfte oben), Last (Packtaschen + Bündel),
#               StandGestell, StandDach (Ursprung oben), StandKisten, WaageBalken (Ursprung Drehpunkt), WaageSchale
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
CANV = mat("Zeltplane", (0.78, 0.7, 0.5)); CANV2 = mat("ZeltplaneDunkel", (0.6, 0.52, 0.36))
ROPE = mat("Seil", (0.85, 0.76, 0.52)); STONE = mat("Stein", (0.52, 0.5, 0.47)); STONE2 = mat("SteinDunkel", (0.38, 0.37, 0.35))
ASH = mat("Asche", (0.22, 0.2, 0.19)); IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5)
FIRE2 = mat("FlammeGelb", (1.0, 0.85, 0.3), emit=(1.0, 0.8, 0.25))
RED = mat("Markise", (0.78, 0.22, 0.14)); CREAM = mat("Creme", (0.93, 0.86, 0.68)); TEAL = mat("Tuerkis", (0.2, 0.55, 0.55))
ROOF = mat("RoofGreen", (0.32, 0.6, 0.3)); ROOF2 = mat("RoofGreenDark", (0.24, 0.45, 0.22))
GREY = mat("Eselgrau", (0.55, 0.53, 0.5)); GREYD = mat("EselDunkel", (0.33, 0.31, 0.3)); BELLY = mat("EselBauch", (0.82, 0.8, 0.76))
LAMA = mat("Lamawolle", (0.9, 0.84, 0.72)); LAMAD = mat("LamaBraun", (0.55, 0.38, 0.24)); HOOF = mat("Huf", (0.18, 0.15, 0.13))
BLANK = mat("Decke", (0.75, 0.25, 0.3)); BLANK2 = mat("DeckeGelb", (0.95, 0.72, 0.2)); EYE = mat("Auge", (0.08, 0.06, 0.05))
LEATHER = mat("Leder", (0.5, 0.3, 0.15))
out = []

# ---------------------------------------------------------------- Außenposten
r = []
for x, y in ((-3.6, -3.6), (3.6, -3.6), (3.6, 3.6), (-3.6, 3.6)):
    r.append(box((0.14, 0.14, 0.75), (x, y, 0.37), WM, 0.02, taper=(0.4, 0.4)))
    r.append(box((0.2, 0.06, 0.12), (x, y, 0.62), RED, 0.01))  # rotes Fähnchen
for a, b in (((-3.6, -3.6), (3.6, -3.6)), ((3.6, -3.6), (3.6, 3.6)), ((3.6, 3.6), (-3.6, 3.6)), ((-3.6, 3.6), (-3.6, -3.6))):
    dx, dy = b[0] - a[0], b[1] - a[1]
    r.append(box((math.hypot(dx, dy), 0.03, 0.03), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.55), ROPE, rot=(0, 0, math.atan2(dy, dx))))
# Schild "Bauplatz" vorne links
for x in (-2.75, -1.65):  # Runde 210: zwei Pfosten, Bretter, Leisten hinten, Dächlein. Vorher ein glatter Kasten, von hinten leer
    r.append(box((0.13, 0.13, 1.85), (x, 3.88, 0.92), WD, 0.02))
for i in range(3):
    r.append(box((1.56 - 0.06 * (i % 2), 0.07, 0.235), (-2.2 + 0.03 * (i - 1), 3.98, 1.06 + i * 0.245), WL if i % 2 else WM, 0.015))
for x in (-2.45, -1.95):
    r.append(box((0.1, 0.05, 0.72), (x, 3.925, 1.3), WD, 0.01))
for s_ in (-1, 1):
    r.append(box((1.0, 0.42, 0.06), (-2.2 + s_ * 0.44, 3.92, 1.86), RED if s_ > 0 else CANV, 0.01, rot=(0, s_ * 0.32, 0)))
r += [ico(0.17, (-1.38, 3.88, 0.17), BLANK2, 1, (1, 1.15, 0.85)), cyl(0.25, 0.035, (-1.38, 3.9, 0.1), BLANK2, 9)]  # Bauhelm liegt am Pfosten
r += [box((0.07, 0.07, 0.75), (-3.0, 3.95, 0.4), WM, 0.01, rot=(0.12, 0.22, 0)), box((0.36, 0.13, 0.15), (-3.09, 3.99, 0.78), GREYD, 0.02, rot=(0.12, 0.22, 0))]  # Hammer lehnt am Schild
# ein paar Bretter und Pflöcke liegen bereit
for i in range(4):
    r.append(box((2.2, 0.28, 0.06), (1.2, -1.0 + i * 0.05, 0.04 + i * 0.065), WL if i % 2 else WM, 0.01, rot=(0, 0, 0.05 * i)))
out.append(join(r, "PostenBauplatz"))

# Zelt: A-Rahmen, Plane, Eingang vorne (+Y)
r = []
L, Wd, H = 2.6, 2.4, 1.9
half = Wd / 2
s = math.hypot(half, H)
ang = math.atan2(H, half)
for side in (-1, 1):
    r.append(box((s + 0.05, L, 0.05), (side * half / 2, 0, H / 2), CANV if side < 0 else CANV2, 0.01, rot=(0, side * ang, 0)))
r.append(prism([(-half, 0.02), (half, 0.02), (0, H)], 0.04, (0, -L / 2, 0), CANV2, plane='XZ'))  # Rückwand
for x in (-1, 1):  # Eingangsklappen, zurückgeschlagen
    r.append(prism([(0, 0.02), (x * half * 0.55, 0.02), (0, H * 0.95)], 0.04, (0, L / 2 + 0.02, 0), CANV, plane='XZ'))
for y in (-L / 2 - 0.05, L / 2 + 0.05):
    r.append(box((0.08, 0.08, H + 0.2), (0, y, (H + 0.2) / 2), WD, 0.01))
r.append(box((0.07, L + 0.3, 0.07), (0, 0, H + 0.02), WD, 0.01))
for y in (-L / 2 - 0.05, L / 2 + 0.05):  # Spannseile + Heringe
    for x in (-1, 1):
        r.append(box((0.03, 0.03, 1.3), (x * 0.45, y + (0.45 if y > 0 else -0.45), H * 0.6), ROPE, rot=((0.65 if y > 0 else -0.65), 0, 0)))
        r.append(box((0.06, 0.06, 0.2), (x * 0.45, y + (0.86 if y > 0 else -0.86), 0.08), WM))
r.append(box((1.6, 1.2, 0.08), (0, -0.3, 0.05), mat("Schlafsack", (0.3, 0.45, 0.6)), 0.02))  # Schlafsack drinnen
out.append(join(r, "PostenZelt"))

# Lagerfeuer
r = []
for i in range(9):
    a = i * math.tau / 9
    r.append(box((0.32, 0.26, 0.22), (math.cos(a) * 0.72, math.sin(a) * 0.72, 0.1), STONE if i % 2 else STONE2, 0.04, rot=(0, 0, a)))
r.append(cyl(0.55, 0.04, (0, 0, 0.02), ASH, 9))
for i in range(4):
    a = i * math.pi / 4
    r.append(box((1.0, 0.13, 0.13), (0, 0, 0.18 + i * 0.03), WD, 0.02, rot=(0, -0.35, a)))
# zwei Sitzstämme
for x in (-1.6, 1.6):
    r.append(cyl(0.2, 1.3, (x, 0.2, 0.2), WM, 7, rot=(math.pi / 2, 0, 0)))
out.append(join(r, "PostenFeuer"))

# Verkaufskiste: Kiste mit Schlitz, Schild-Brett, Münz-Rutsche
r = []
r.append(box((1.3, 0.9, 0.85), (0, 0, 0.45), WM, 0.04))
for z in (0.2, 0.5, 0.75):
    r.append(box((1.34, 0.94, 0.06), (0, 0, z), WD, 0.01))
r.append(box((1.4, 1.0, 0.1), (0, 0, 0.92), WL, 0.03))
r.append(box((0.6, 0.12, 0.04), (0, 0.15, 0.98), IRON))  # Einwurf-Schlitz
r.append(box((0.12, 0.12, 1.5), (-0.55, -0.4, 0.75), WD, 0.02))
r.append(box((0.12, 0.12, 1.5), (0.55, -0.4, 0.75), WD, 0.02))
r.append(box((1.35, 0.08, 0.5), (0, -0.42, 1.55), WL, 0.02))
r.append(box((1.5, 0.35, 0.06), (0, -0.32, 1.86), ROOF, 0.01, rot=(0.3, 0, 0)))
out.append(join(r, "PostenKiste"))

# Holzstapel-Gestell: zwei Böcke, Stämme liegen entlang X (Godot legt sie hinein)
r = []
for x in (-1.1, 1.1):
    r.append(box((0.24, 1.5, 0.18), (x, 0, 0.12), WD, 0.02))
    for y in (-0.7, 0.7):
        r.append(box((0.14, 0.14, 1.4), (x, y, 0.7), WM, 0.02))
r.append(box((0.08, 1.6, 0.08), (-1.1, 0, 1.38), WL))
r.append(box((0.08, 1.6, 0.08), (1.1, 0, 1.38), WL))
out.append(join(r, "PostenStapel"))

# Dach über dem Stapel (Stufe 3) mit Laterne
r = []
for x in (-1.6, 1.6):
    for y in (-1.15, 1.15):
        r.append(box((0.16, 0.16, 2.5), (x, y, 1.25), WD, 0.02))
for s2 in (-1, 1):
    r.append(box((3.7, 1.45, 0.08), (0, s2 * 0.62, 2.72), ROOF if s2 > 0 else ROOF2, 0.01, rot=(-s2 * 0.4, 0, 0)))
r.append(box((3.6, 0.14, 0.14), (0, 0, 2.98), WD, 0.01))
r.append(box((0.05, 0.05, 0.35), (1.6, 1.25, 2.3), IRON))
r.append(box((0.2, 0.2, 0.26), (1.6, 1.25, 2.02), FIRE2, 0.02))
out.append(join(r, "PostenDach"))

# ---------------------------------------------------------------- Wegweiser
r = []
r.append(box((0.22, 0.22, 3.2), (0, 0, 1.6), WD, 0.03, taper=(0.85, 0.85)))
r.append(box((0.5, 0.5, 0.14), (0, 0, 3.25), WM, 0.03))
r.append(cyl(0.38, 0.4, (0, 0, 3.5), ROOF2, 4, r2=0.02))  # spitzes Dach
r.append(box((0.6, 0.6, 0.2), (0, 0, 0.1), STONE2, 0.04))
for a in range(4):  # Steine um den Fuß
    r.append(box((0.25, 0.22, 0.16), (math.cos(a * 1.57 + 0.4) * 0.45, math.sin(a * 1.57 + 0.4) * 0.45, 0.08), STONE, 0.04, rot=(0, 0, a)))
# kleine Seilrolle oben (für die Seilbahn)
r.append(box((0.06, 0.5, 0.06), (0, 0.22, 3.05), IRON))
r.append(cyl(0.14, 0.08, (0, 0.47, 3.05), IRON, 10, rot=(0, math.pi / 2, 0)))
out.append(join(r, "WegPfosten"))
# Arm: Brett mit Pfeilspitze nach +X, Ursprung am Pfosten
out.append(join([prism([(0.12, -0.16), (1.25, -0.16), (1.5, 0.0), (1.25, 0.16), (0.12, 0.16)], 0.07, (0, 0, 0), WL, 0.01, plane='XZ'),
                 box((0.06, 0.1, 0.38), (0.2, 0, 0), WD)], "WegArm"))
# Gondel: Holzkorb, vier Seile nach oben zur Rolle
r = []
r.append(box((1.1, 1.1, 0.08), (0, 0, 0.04), WD, 0.02))
for i in range(4):
    a = i * math.pi / 2
    r.append(box((1.1, 0.07, 0.7), (math.cos(a) * 0.52, math.sin(a) * 0.52, 0.42), WM if i % 2 else WL, 0.01, rot=(0, 0, a + math.pi / 2)))
for x in (-0.5, 0.5):
    for y in (-0.5, 0.5):
        r.append(box((0.03, 0.03, 2.3), (x * 0.6, y * 0.6, 1.9), ROPE, rot=(-y * 0.22, x * 0.22, 0)))
out.append(join(r, "Gondel"))
out.append(join([cyl(0.18, 0.12, (0, 0, 0), IRON, 10, rot=(0, math.pi / 2, 0)), box((0.1, 0.1, 0.5), (0, 0, -0.25), IRON)], "GondelRolle"))

# ---------------------------------------------------------------- Karawane: Esel, Lama, Packtaschen
def tier(name, fell, dunkel, hals, kopf_h, ohr, wolle):
    r = []
    r.append(box((0.5, 1.15, 0.5), (0, 0, 0.98), fell, 0.06, taper=(0.95, 0.95)))       # Rumpf (Kopf vorne +Y)
    r.append(box((0.42, 0.8, 0.12), (0, 0, 0.72), BELLY if not wolle else fell, 0.03))
    r.append(box((0.24, 0.3, hals), (0, 0.55, 1.05 + hals / 2), fell, 0.04, rot=(-0.35 if not wolle else -0.12, 0, 0)))
    r.append(box((0.26, 0.48, 0.26), (0, 0.78 if not wolle else 0.66, kopf_h), fell, 0.04))   # Kopf
    r.append(box((0.2, 0.2, 0.18), (0, 1.0 if not wolle else 0.88, kopf_h - 0.05), dunkel, 0.03))  # Schnauze
    for x in (-1, 1):
        r.append(box((0.06, 0.08, ohr), (x * 0.1, 0.66 if not wolle else 0.55, kopf_h + 0.12 + ohr / 2), dunkel if not wolle else fell, 0.01, rot=(0, x * 0.25, 0), taper=(0.5, 0.6)))
        r.append(box((0.03, 0.05, 0.05), (x * 0.135, 0.92 if not wolle else 0.8, kopf_h + 0.06), EYE))
    r.append(box((0.08, 0.08, 0.45), (0, -0.62, 1.0), dunkel, 0.01, rot=(0.35, 0, 0)))  # Schwanz
    if not wolle:
        r.append(box((0.06, 0.5, 0.12), (0, 0.4, 1.32), dunkel, 0.01, rot=(-0.6, 0, 0)))  # Mähne
    else:
        for i in range(5):  # Woll-Büschel
            r.append(box((0.54, 0.22, 0.2), (0, -0.45 + i * 0.22, 1.25), fell, 0.06))
    return join(r, name, (0, 0, 0))

esel = tier("EselKoerper", GREY, GREYD, 0.42, 1.55, 0.36, False)
lama = tier("LamaKoerper", LAMA, LAMAD, 0.95, 2.05, 0.22, True)
out += [esel, lama]
out.append(join([box((0.12, 0.12, 0.72), (0, 0, -0.36), GREY, 0.02, taper=(0.8, 0.8)), box((0.13, 0.14, 0.08), (0, 0.01, -0.7), HOOF, 0.01)], "EselBein", (0, 0, 0)))
out.append(join([box((0.12, 0.12, 0.72), (0, 0, -0.36), LAMA, 0.02, taper=(0.8, 0.8)), box((0.13, 0.14, 0.08), (0, 0.01, -0.7), LAMAD, 0.01)], "LamaBein", (0, 0, 0)))
r = []
r.append(box((0.62, 0.7, 0.06), (0, 0, 1.25), BLANK, 0.01))  # Decke
r.append(box((0.64, 0.12, 0.08), (0, 0.3, 1.25), BLANK2, 0.01))
for x in (-1, 1):
    r.append(box((0.22, 0.5, 0.42), (x * 0.38, 0, 0.98), LEATHER, 0.04))   # Packtaschen
    r.append(box((0.04, 0.3, 0.2), (x * 0.5, 0, 1.0), BLANK2, 0.01))
r.append(cyl(0.14, 0.9, (0, -0.05, 1.42), WL, 7, rot=(0, math.pi / 2, 0)))  # Holz-Bündel quer
r.append(cyl(0.12, 0.9, (0, 0.2, 1.4), WM, 7, rot=(0, math.pi / 2, 0)))
r.append(box((0.05, 0.6, 0.05), (0, 0.07, 1.56), ROPE))
out.append(join(r, "Last"))

# ---------------------------------------------------------------- Marktstand
r = []
r.append(box((2.4, 1.0, 0.1), (0, 0.2, 0.95), WL, 0.02))                   # Theke
r.append(box((2.4, 0.08, 0.85), (0, 0.68, 0.48), WM, 0.02))               # Front-Brett
for x in (-1.1, 1.1):
    r.append(box((0.14, 0.14, 2.5), (x, -0.3, 1.25), WD, 0.02))  # Update 132: nur hinten Pfosten, vorn offen
    r.append(box((0.1, 0.95, 0.1), (x, 0.08, 2.1), WD, 0.02, rot=(0.45, 0, 0)))  # Strebe trägt die Markise
    r.append(box((0.12, 0.12, 0.9), (x, 0.62, 0.45), WD, 0.02))
r.append(box((2.3, 0.08, 0.08), (0, -0.3, 2.45), WD))
out.append(join(r, "StandGestell"))
r = []
n = 6
for i in range(n):  # gestreifte Markise, Ursprung oben hinten
    r.append(box((2.6 / n, 1.4, 0.05), (-1.3 + 2.6 / n * (i + 0.5), 0.6, -0.07), RED if i % 2 == 0 else CREAM, 0.0, rot=(-0.1, 0, 0)))
for i in range(n):  # Zacken vorne
    r.append(prism([(-1.3 + 2.6 / n * i, 0), (-1.3 + 2.6 / n * (i + 1), 0), (-1.3 + 2.6 / n * (i + 0.5), -0.2)], 0.04, (0, 1.3, -0.14), RED if i % 2 == 0 else CREAM, plane='XZ'))
out.append(join(r, "StandDach", (0, 0, 0)))
r = []
r.append(box((0.6, 0.5, 0.45), (-1.6, 0.1, 0.22), WM, 0.03))
r.append(box((0.5, 0.45, 0.4), (-1.55, 0.05, 0.65), WL, 0.03))
r.append(cyl(0.3, 0.7, (1.6, 0.2, 0.35), WD, 8))  # Fass
r.append(cyl(0.31, 0.06, (1.6, 0.2, 0.2), IRON, 8))
r.append(cyl(0.31, 0.06, (1.6, 0.2, 0.5), IRON, 8))
r.append(box((0.9, 0.6, 0.08), (0, -0.6, 0.05), TEAL, 0.01))  # Teppich
out.append(join(r, "StandKisten"))
# Waage für den Holz-Ankauf: Balken (Ursprung Drehpunkt) + Schale (Ursprung Aufhängung)
out.append(join([box((1.7, 0.08, 0.1), (0, 0, 0), IRON, 0.01), cyl(0.06, 0.14, (0, 0, 0), IRON, 8, rot=(math.pi / 2, 0, 0)),
                 box((0.12, 0.12, 0.25), (0, 0, 0.17), RED, 0.01, taper=(0.3, 0.3))], "WaageBalken"))
out.append(join([box((0.02, 0.02, 0.55), (x * 0.14, y * 0.14, -0.27), IRON) for x in (-1, 1) for y in (-1, 1)] +
                [cyl(0.32, 0.06, (0, 0, -0.56), mat("Messing", (0.85, 0.65, 0.25), 0.6, 0.4), 10)], "WaageSchale"))

export(os.path.join(M, "draussen.glb"), out)
print("OK draussen", len(out))
