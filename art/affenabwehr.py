# Update 110: Affen verscheuchen + Holz-Kurs (affen.gd, kurs.gd).
# Werkzeuge (Ursprung = Griff-Mitte, damit sie in der Hand sitzen):
#   Topf (Lärm-Topf, verbeult), Kelle, SpritzeRohr (Bambus), SpritzeKolben, Koeder (Korb mit Bananen)
# Orte: AffenStand (Verkaufsstand mit Theke und Dach), KursTafel (Kreidetafel auf Beinen), Ausrufer + AusruferArm (mit Glocke)
# Vorderseite = Blender +Y (Godot -Z), Ursprung am Boden.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5); TIN = mat("Blech", (0.68, 0.7, 0.72), 0.7, 0.35)
BAMB = mat("Bambus", (0.66, 0.78, 0.33)); BAMBD = mat("BambusDunkel", (0.45, 0.58, 0.2))
BAN = mat("Banane", (0.98, 0.84, 0.2)); BANT = mat("BananeSpitze", (0.35, 0.26, 0.12))
KORB = mat("Korb", (0.72, 0.56, 0.3)); KORBD = mat("KorbDunkel", (0.52, 0.38, 0.18))
ROOF = mat("RoofRed", (0.75, 0.28, 0.2)); ROOF2 = mat("RoofRedDark", (0.58, 0.2, 0.15))
TAFEL = mat("Tafel", (0.16, 0.27, 0.2)); KREIDE = mat("Kreide", (0.93, 0.93, 0.88))
STOFF = mat("Schuerze", (0.35, 0.45, 0.7)); HEMD = mat("Hemd", (0.85, 0.78, 0.6)); HAUT = mat("Haut", (0.85, 0.62, 0.45))
HUT = mat("Hut", (0.3, 0.22, 0.14)); GOLD = mat("Messing", (0.9, 0.7, 0.25), 0.8, 0.35); HOSE = mat("Hose", (0.32, 0.26, 0.2))
objs = []

# ---- Lärm-Topf: Ursprung am Henkel
r = [cyl(0.2, 0.26, (0, 0.28, -0.05), TIN, 10, r2=0.18)]
r.append(cyl(0.215, 0.04, (0, 0.28, 0.09), IRON, 10))  # Rand
r.append(box((0.07, 0.12, 0.05), (0, 0.06, 0.05), WD, 0.01))  # Stiel
r.append(box((0.06, 0.26, 0.04), (0, -0.08, 0.04), WD, 0.01, rot=(0.15, 0, 0)))
r.append(box((0.1, 0.06, 0.08), (0.18, 0.36, -0.08), IRON, rot=(0, 0, 0.5)))  # Beule
objs.append(join(r, "Topf"))
# ---- Kelle: Ursprung am Griff
r = [box((0.05, 0.05, 0.5), (0, 0, 0.18), WL, 0.01)]
r.append(cyl(0.09, 0.07, (0, 0.03, 0.46), TIN, 8, r2=0.05))
r.append(box((0.07, 0.07, 0.1), (0, 0, -0.08), WD, 0.01))
objs.append(join(r, "Kelle"))
# ---- Bambus-Spritze: Rohr entlang +Y (vorn), Ursprung am Griff
r = [cyl(0.075, 0.8, (0, 0.25, 0), BAMB, 8, rot=(math.pi / 2, 0, 0))]
for y in (-0.08, 0.25, 0.58):
    r.append(cyl(0.085, 0.05, (0, y, 0), BAMBD, 8, rot=(math.pi / 2, 0, 0)))
r.append(cyl(0.05, 0.16, (0, 0.72, 0), BAMBD, 8, rot=(math.pi / 2, 0, 0), r2=0.025))  # Düse
r.append(box((0.24, 0.05, 0.05), (0, -0.1, 0), WD, 0.01))  # Griffbrett
objs.append(join(r, "SpritzeRohr"))
r = [cyl(0.03, 0.5, (0, -0.1, 0), WL, 6, rot=(math.pi / 2, 0, 0)), box((0.26, 0.06, 0.06), (0, -0.36, 0), WD, 0.01)]
objs.append(join(r, "SpritzeKolben"))


# ---- Bananen-Köder: Korb mit Bananen, Ursprung am Korbboden
def banane(x, y, z, rz, kipp=0.0):
    out = []
    for i in range(3):  # gebogen aus 3 Stücken
        a = (i - 1) * 0.35
        out.append(box((0.07, 0.07, 0.12), (x + math.sin(a + rz) * 0.0, y + i * 0.0, z + i * 0.1 - abs(i - 1) * 0.03), BAN, 0.01,
                       rot=(a + kipp, 0, rz)))
    out.append(box((0.03, 0.03, 0.04), (x, y, z + 0.32 - 0.03), BANT, rot=(0.35 + kipp, 0, rz)))
    return out


r = [cyl(0.26, 0.22, (0, 0, 0.11), KORB, 8, r2=0.3)]
for z in (0.05, 0.13, 0.2):
    r.append(cyl(0.3 - (0.2 - z) * 0.2 + 0.01, 0.03, (0, 0, z), KORBD, 8))
r.append(box((0.04, 0.05, 0.32), (-0.27, 0, 0.36), KORBD, rot=(0, -0.5, 0)))  # Henkel
r.append(box((0.04, 0.05, 0.32), (0.27, 0, 0.36), KORBD, rot=(0, 0.5, 0)))
r.append(box((0.3, 0.05, 0.04), (0, 0, 0.5), KORBD))
for k, (x, y) in enumerate(((-0.1, 0.06), (0.06, -0.05), (0.1, 0.1), (-0.04, -0.1))):
    r += banane(x, y, 0.18, k * 0.9, 0.4)
objs.append(join(r, "Koeder"))

# ---- Affen-Stand: Theke 2.8 x 1.0, zwei Pfosten, schräges Dach, Schildbrett oben
r = []
r.append(box((2.8, 0.9, 0.1), (0, 0, 0.95), WL, 0.02))  # Thekenplatte
r.append(box((2.7, 0.06, 0.45), (0, 0.42, 0.68), WM, 0.01))  # Front, unten offen
for x in (-1.3, 1.3):
    r.append(box((0.14, 0.8, 0.9), (x, 0, 0.45), WD, 0.02))
for i in range(5):  # Latten auf der Front
    r.append(box((0.08, 0.04, 0.42), (-1.0 + i * 0.5, 0.46, 0.68), WD, 0.01))
for x in (-1.35, 1.35):
    r.append(box((0.16, 0.16, 2.7), (x, -0.4, 1.35), WD, 0.02))
    r.append(box((0.1, 1.0, 0.1), (x, 0.0, 2.38), WD, 0.02, rot=(0.35, 0, 0)))  # Update 132: Strebe statt Vorderpfosten, der Stand ist vorn offen
r.append(box((3.0, 0.16, 0.14), (0, -0.4, 2.68), WM, 0.02))
for i in range(6):  # Dach: rot gestreifte Bretter, nach vorn abfallend
    r.append(box((0.54, 1.5, 0.06), (-1.35 + i * 0.54, 0.1, 2.68), ROOF if i % 2 else ROOF2, 0.01, rot=(-0.1, 0, 0)))
r.append(box((2.2, 0.08, 0.5), (0, -0.48, 3.0), WD, 0.02))  # Schildbrett (Text kommt in Godot)
r.append(box((2.06, 0.03, 0.38), (0, -0.43, 3.0), WL, 0.01))
r.append(box((2.4, 0.3, 0.06), (0, -0.4, 1.7), WM, 0.01))  # Regalbrett hinten mit Haken
for x in (-0.8, 0.0, 0.8):
    r.append(box((0.04, 0.16, 0.04), (x, -0.25, 1.66), IRON))
# Bananen-Kiste neben der Theke
r.append(box((0.6, 0.5, 0.4), (1.75, 0.2, 0.2), WM, 0.02))
for z in (0.08, 0.32):
    r.append(box((0.62, 0.52, 0.06), (1.75, 0.2, z), WD, 0.01))
for k in range(4):
    r += banane(1.6 + (k % 2) * 0.25, 0.1 + (k // 2) * 0.2, 0.38, k * 1.3, 1.3)
objs.append(join(r, "AffenStand"))

# ---- Kurs-Tafel: 3.2 breit, Tafelfläche 3.0 x 1.9 (Mitte z=1.85), Kreideleiste, Kopfbrett, kleines Dach
r = []
for x in (-1.7, 1.7):
    r.append(box((0.2, 0.2, 3.4), (x, 0, 1.7), WD, 0.03, taper=(0.85, 0.85)))
    r.append(box((0.5, 0.5, 0.12), (x, 0, 0.06), WD, 0.02))  # Fuß
r.append(box((3.4, 0.12, 2.1), (0, 0, 1.85), WM, 0.02))  # Rahmen
r.append(box((3.0, 0.04, 1.9), (0, 0.07, 1.85), TAFEL, 0.0))  # Tafel
r.append(box((3.2, 0.26, 0.07), (0, 0.16, 0.8), WL, 0.01))  # Kreideleiste
for i, x in enumerate((-0.9, -0.6, 0.7)):
    r.append(box((0.14, 0.04, 0.04), (x, 0.18, 0.86), KREIDE, rot=(0, 0, 0.2 * i)))
r.append(box((0.22, 0.1, 0.08), (1.1, 0.2, 0.87), WD, 0.01))  # Schwamm
r.append(box((2.2, 0.1, 0.42), (0, 0.02, 3.15), WD, 0.02))  # Kopfbrett
r.append(box((2.06, 0.03, 0.32), (0, 0.08, 3.15), WL, 0.01))
for s in (-1, 1):
    r.append(box((3.8, 0.45, 0.06), (0, s * 0.2, 3.52), ROOF if s > 0 else ROOF2, 0.01, rot=(s * 0.42, 0, 0)))
objs.append(join(r, "KursTafel"))

# ---- Ausrufer: Holzhändler mit Schürze und Hut, rechter Arm mit Glocke eigenes Teil (Drehpunkt Schulter)
r = []
for x in (-0.13, 0.13):
    r.append(box((0.17, 0.2, 0.8), (x, 0, 0.4), HOSE, 0.02))
    r.append(box((0.2, 0.3, 0.12), (x, 0.04, 0.06), HUT, 0.02))
r.append(box((0.52, 0.32, 0.65), (0, 0, 1.12), HEMD, 0.03, taper=(1.1, 1.0)))
r.append(box((0.46, 0.04, 0.6), (0, 0.17, 1.02), STOFF, 0.01))  # Schürze
r.append(box((0.14, 0.14, 0.55), (-0.33, 0, 1.15), HEMD, 0.02, rot=(0, 0.15, 0)))  # linker Arm (Hand in der Hüfte)
r.append(box((0.12, 0.12, 0.12), (-0.38, 0.03, 0.86), HAUT, 0.02))
r.append(box((0.34, 0.32, 0.34), (0, 0, 1.64), HAUT, 0.04))  # Kopf
r.append(box((0.08, 0.1, 0.08), (0, 0.19, 1.62), HAUT, 0.01))  # Nase
r.append(box((0.3, 0.06, 0.06), (0, 0.17, 1.53), HUT, 0.01))  # Schnurrbart
r.append(cyl(0.32, 0.04, (0, 0, 1.83), HUT, 8))  # Hutkrempe
r.append(cyl(0.19, 0.24, (0, 0, 1.96), HUT, 8, r2=0.16))
r.append(cyl(0.195, 0.05, (0, 0, 1.88), ROOF, 8))
objs.append(join(r, "Ausrufer"))
r = [box((0.14, 0.14, 0.55), (0, 0, -0.25), HEMD, 0.02), box((0.12, 0.12, 0.12), (0, 0, -0.56), HAUT, 0.02),
     box((0.04, 0.04, 0.16), (0, 0.06, -0.66), WD), cyl(0.1, 0.16, (0, 0.06, -0.8), GOLD, 8, r2=0.05)]
objs.append(join(r, "AusruferArm"))

export(os.path.join(M, "affenabwehr.glb"), objs)
print("OK affenabwehr")
