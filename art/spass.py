# Freizeit-Paket: Wetter-Wette, Wunschbrunnen mit Walzen, Holzfäller-Duell, Affen-Flohmarkt, Musikanten, Maßband.
# -> models/spass.glb und icons/kram_*.png (nur mit "icons" als Argument). Blender: z oben, Vorderseite +Y (Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
HIER = os.path.dirname(os.path.abspath(__file__))
WL = mat("WoodLight", (0.76, 0.54, 0.32)); WD = mat("WoodDark", (0.42, 0.27, 0.15)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
BARK = mat("Bark", (0.38, 0.26, 0.15)); STIRN = mat("Stirnholz", (0.88, 0.7, 0.45))
ST = mat("Stein", (0.6, 0.6, 0.57)); STD = mat("SteinDunkel", (0.44, 0.45, 0.43)); MOOS = mat("Moos", (0.36, 0.5, 0.22))
DACH = mat("Schindel", (0.55, 0.28, 0.18)); MESS = mat("Messing", (0.92, 0.72, 0.28), 0.6, 0.4); EIS = mat("Eisen", (0.34, 0.35, 0.38), 0.5, 0.5)
ROT = mat("TuchRot", (0.82, 0.2, 0.16)); BLAU = mat("TuchBlau", (0.24, 0.44, 0.78)); GELB = mat("TuchGelb", (0.97, 0.78, 0.22)); GRUEN = mat("TuchGruen", (0.32, 0.6, 0.28))
WEISS = mat("PapierHell", (0.95, 0.92, 0.82)); SCHW = mat("PupilDunkel", (0.09, 0.08, 0.08)); PERG = mat("PapierBeige", (0.9, 0.8, 0.58))
SONNE = mat("Gelb", (1.0, 0.8, 0.16)); ORA = mat("Orange", (0.98, 0.55, 0.14)); WOLKE = mat("WolleWeiss", (0.93, 0.95, 0.98)); WOLKD = mat("WolleGrau", (0.66, 0.72, 0.8))
TROPF = mat("TropfenBlau", (0.25, 0.55, 0.95)); BRAUN = mat("KokosBraun", (0.42, 0.25, 0.13)); MGR = mat("MeloneGruen", (0.22, 0.55, 0.22)); MROT = mat("MeloneRot", (0.93, 0.26, 0.24))
BLATT = mat("Blatt", (0.36, 0.68, 0.24)); STAHL = mat("Stahl", (0.78, 0.8, 0.84), 0.4, 0.4); LEDER = mat("Leder", (0.5, 0.3, 0.16)); SEIL = mat("Strick", (0.78, 0.65, 0.42))
ROSA = mat("HautRosa", (0.95, 0.6, 0.6)); HAUT = mat("Haut", (0.96, 0.76, 0.6)); WASSER = mat("WaterDeep", (0.15, 0.45, 0.6)); BART = mat("BartWeiss", (0.95, 0.95, 0.93)); LILA = mat("TuchLila", (0.55, 0.32, 0.72))
P2 = math.pi / 2
teile = []

def stern(r, dick, loc, m, plane='XZ', z=5, inn=0.45):
    pts = []
    for i in range(z * 2):
        a = P2 + i * math.pi / z
        q = r if i % 2 == 0 else r * inn
        pts.append((math.cos(a) * q, math.sin(a) * q))
    return prism(pts, dick, loc, m, plane=plane)

def fertig(objs, name, origin=(0, 0, 0)):
    o = join(objs, name, origin); teile.append(o); return o

def kugelring(x, y, z, r, m, n=8, d=0.03):
    return [box((d, d, d), (x + math.cos(i * math.tau / n) * r, y, z + math.sin(i * math.tau / n) * r), m) for i in range(n)]

# ================================================================ Wetter-Wette
r = [box((0.18, 0.18, 2.7), (s * 1.45, 0, 1.35), WD, 0.02) for s in (-1, 1)]
r += [box((0.32, 0.32, 0.2), (s * 1.45, 0, 0.1), STD, 0.04) for s in (-1, 1)]
for i in range(5):
    r.append(box((2.72, 0.08, 0.25), (0, 0.0, 1.05 + i * 0.262), WL if i % 2 else WM, 0.012))
r += [box((2.9, 0.12, 0.1), (0, 0.0, 0.88), WD, 0.015), box((2.9, 0.12, 0.1), (0, 0.0, 2.29), WD, 0.015), box((0.08, 0.13, 1.34), (0, 0.01, 1.58), WD)]
for s in (-1, 1):  # zwei Papier-Felder
    r += [box((1.08, 0.03, 1.0), (s * 0.67, 0.055, 1.52), PERG)]
    r += [box((1.18, 0.05, 0.05), (s * 0.67, 0.07, 1.52 + t * 0.52), WD) for t in (-1, 1)]
    r += [box((0.05, 0.05, 1.08), (s * 0.67 + t * 0.56, 0.07, 1.52), WD) for t in (-1, 1)]
for s in (-1, 1):  # Dach
    r.append(box((3.5, 0.72, 0.09), (0, s * 0.3, 2.78), DACH, 0.015, rot=(-s * 0.55, 0, 0)))
    r.append(box((0.1, 0.62, 0.36), (s * 1.45, 0, 2.62), WM, taper=(1, 0.2)))
r.append(box((3.56, 0.14, 0.09), (0, 0, 2.99), WD, 0.02))
r.append(box((0.05, 0.05, 0.5), (0.0, 0, 3.24), EIS))
for s in (-1, 1):  # Podeste: Froschglas links, Barometer rechts
    x = s * 2.15
    r += [cyl(0.36, 0.78, (x, 0.05, 0.39), BARK, 9), cyl(0.33, 0.05, (x, 0.05, 0.8), STIRN, 9), cyl(0.18, 0.012, (x, 0.05, 0.83), WM, 9)]
r += [cyl(0.42, 0.1, (2.15, 0.02, 1.36), WD, 12, rot=(P2, 0, 0)), cyl(0.36, 0.03, (2.15, 0.08, 1.36), WEISS, 12, rot=(P2, 0, 0)), box((0.16, 0.12, 0.2), (2.15, 0.02, 0.9), WD, 0.02)]
r += [stern(0.09, 0.02, (2.38, 0.1, 1.5), SONNE, z=6), box((0.05, 0.02, 0.1), (1.92, 0.1, 1.48), TROPF), box((0.03, 0.02, 0.07), (2.0, 0.1, 1.56), TROPF)]
r += kugelring(2.15, 0.1, 1.36, 0.3, WD, 12, 0.022)
fertig(r, "WetterTafel")
fertig([box((0.035, 0.025, 0.3), (0, 0.0, 0.11), ROT), cyl(0.045, 0.04, (0, 0, 0), MESS, 8, rot=(P2, 0, 0))], "WetterZeiger")
r = [box((0.03, 0.03, 0.72), (s * 0.09, 0, 0.36), WL) for s in (-1, 1)] + [box((0.2, 0.025, 0.03), (0, 0, 0.08 + i * 0.12), WM) for i in range(6)]
r += [cyl(0.25, 0.04, (0, 0, 0.02), WASSER, 10), ico(0.05, (0.13, 0.08, 0.05), ST), ico(0.04, (-0.12, -0.1, 0.05), STD)]
fertig(r, "WetterLeiter")
r = [box((0.02, 0.5, 0.03), (0, 0, 0), EIS), prism([(0.2, 0.02), (0.34, 0.0), (0.2, -0.02)], 0.03, (0, 0, 0), ROT),
     prism([(-0.14, 0.05), (0.02, 0.0), (0.13, 0.06), (0.15, 0.2), (0.06, 0.2), (-0.02, 0.14), (-0.13, 0.17)], 0.05, (0, 0, 0.05), MESS),
     prism([(-0.12, 0.08), (-0.27, 0.1), (-0.32, 0.2), (-0.26, 0.28), (-0.12, 0.18)], 0.04, (0, 0, 0.05), ROT), box((0.055, 0.1, 0.1), (0, 0.11, 0.28), MESS, 0.01),
     box((0.03, 0.08, 0.05), (0, 0.1, 0.35), ROT), box((0.03, 0.06, 0.03), (0, 0.18, 0.28), ORA), box((0.03, 0.03, 0.1), (0, 0, 0.03), EIS)]
fertig(r, "WetterHahn")
fertig([box((1.12, 0.05, 1.06), (0, 0, -0.53), BLAU, 0.01)] + [box((0.09, 0.075, 1.04), (-0.48 + i * 0.24, 0, -0.53), GELB if i % 2 else BLAU, 0.01) for i in range(5)] + [box((1.2, 0.05, 0.05), (0, 0, 0.0), WD)], "WetterVorhang")
r = [cyl(0.2, 0.05, (0, 0, 0), SONNE, 12, rot=(P2, 0, 0)), stern(0.4, 0.03, (0, -0.02, 0), ORA, z=10, inn=0.62)]
r += [box((0.04, 0.02, 0.06), (s * 0.07, 0.03, 0.04), SCHW) for s in (-1, 1)] + [box((0.1, 0.02, 0.025), (0, 0.03, -0.08), SCHW)] + [box((0.025, 0.02, 0.04), (s * 0.06, 0.03, -0.062), SCHW) for s in (-1, 1)]
fertig(r, "WSonne")
def wolke(m, z=0.0, y=0.0, k=1.0):
    return [cyl(q * k, 0.05 + i * 0.012, (x * k, y, z + h * k), m, 9, rot=(P2, 0, 0)) for i, (x, h, q) in enumerate(((0.0, 0.07, 0.2), (-0.2, 0, 0.14), (0.2, 0.0, 0.15), (0.03, -0.05, 0.13)))]
r = wolke(WOLKD, 0.14) + [prism([(-0.04, 0), (0.04, 0), (0, 0.14)], 0.04, (x, 0, z), TROPF, plane='XZ') for x, z in ((-0.2, -0.22), (0.0, -0.3), (0.2, -0.2), (-0.09, -0.4), (0.13, -0.42))]
fertig(r, "WRegen")
r = []
for i, (b, x) in enumerate(((0.6, 0.03), (0.72, -0.03), (0.64, 0.05), (0.5, -0.05))):
    r.append(box((b, 0.05, 0.09), (x, 0, 0.26 - i * 0.17), WOLKD if i % 2 else WOLKE, 0.03))
fertig(r, "WNebel")
r = []
for i, (b, z) in enumerate(((0.5, 0.2), (0.62, 0.0), (0.44, -0.2))):
    r += [box((b, 0.05, 0.06), (-0.08, 0, z), TROPF if i != 1 else BLAU, 0.01)]
    for a in range(6):
        w = -P2 + a * 0.75
        r.append(cyl(0.032, 0.05 + 0.004 * (a % 2 + 1), (-0.08 + b / 2 + math.cos(w) * 0.075, 0, z + 0.075 + math.sin(w) * 0.075), TROPF if i != 1 else BLAU, 7, rot=(P2, 0, 0)))
fertig(r, "WWind")
fertig([ico(q, (x, y, z), WOLKD if z < 0.05 else WOLKE, 1, (1, 0.8, 0.7)) for x, y, z, q in ((-0.45, 0, 0, 0.32), (0, 0.05, 0.12, 0.45), (0.42, -0.05, 0.02, 0.34), (0.1, 0.22, 0.0, 0.32), (-0.12, -0.2, 0.02, 0.33))], "Regenwolke")

# ================================================================ Wunschbrunnen
r = []
for ring in range(3):
    for i in range(10):
        a = (i + (ring % 2) * 0.5) * math.tau / 10
        r.append(box((0.62, 0.3, 0.27), (math.cos(a) * 1.02, math.sin(a) * 1.02, 0.14 + ring * 0.27), ST if (i + ring) % 3 else STD, 0.045, rot=(0, 0, a + P2)))
for i in range(10):
    a = i * math.tau / 10
    r.append(box((0.74, 0.42, 0.1), (math.cos(a) * 1.02, math.sin(a) * 1.02, 0.86), WM if i % 2 else WL, 0.02, rot=(0, 0, a + P2)))
r += [cyl(0.88, 0.02, (0, 0, 0.55), WASSER, 14)]
for i, a in enumerate((0.6, 2.1, 3.7, 5.2)):
    r.append(ico(0.12, (math.cos(a) * 1.2, math.sin(a) * 1.2, 0.05), MOOS, 1, (1.5, 1, 0.6)))
for s in (-1, 1):
    r += [box((0.2, 0.24, 2.95), (s * 1.06, 0, 1.475), WD, 0.03), box((0.1, 0.1, 0.6), (s * 0.86, 0, 2.66), WD, rot=(0, -s * 0.8, 0))]
    r += [box((3.0, 1.12, 0.1), (0, s * 0.47, 3.12), DACH, 0.02, rot=(-s * 0.7, 0, 0))]
    for t in range(3):
        r.append(box((3.04, 0.05, 0.05), (0, s * (0.24 + t * 0.32), 3.39 - t * 0.27), WD, rot=(-s * 0.7, 0, 0)))
r += [box((3.1, 0.18, 0.12), (0, 0, 3.5), WD, 0.03), cyl(0.06, 2.2, (0, 0, 2.12), EIS, 8, rot=(0, P2, 0))]
# Rahmen um die Mitte: Fenster-Balken oben und unten, zwei Zeiger-Pflöcke
r += [box((1.96, 0.1, 0.1), (0, 0.46, z), WL, 0.02) for z in (1.72, 2.52)]
r += [box((0.1, 0.5, 0.1), (s * 0.96, 0.22, z), WL, 0.02) for s in (-1, 1) for z in (1.72, 2.52)]
r += [prism([(0, -0.1), (0, 0.1), (-s * 0.17, 0)], 0.08, (s * 0.92, 0.46, 2.12), ROT, plane='XZ') for s in (-1, 1)]
fertig(r, "Brunnen")
# Walze: Sechseck-Trommel um X, sechs Bilder. Bild k sitzt bei Winkel k*60 Grad (k=0 vorn, +Y; danach nach oben)
R = 0.36
def drehen(objs, w):
    for o in objs:
        o.rotation_euler.rotate_axis('X', 0)
        M = Matrix.Rotation(w, 4, 'X')
        o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
        o.data.transform(M)
    return objs
def bild(k):
    y = R * math.cos(math.pi / 6) + 0.012
    if k == 0:  # Banane
        pts = [(math.cos(a) * 0.15, math.sin(a) * 0.15 + 0.06) for a in [math.pi + i * math.pi / 6 for i in range(7)]]
        pts += [(math.cos(a) * 0.09, math.sin(a) * 0.07 + 0.075) for a in [math.tau - i * math.pi / 6 for i in range(7)]]
        return [prism(pts, 0.04, (0, y, 0), SONNE, plane='XZ'), box((0.04, 0.045, 0.05), (-0.13, y, 0.09), BRAUN)]
    if k == 1:  # Kokos
        return [cyl(0.13, 0.05, (0, y, 0), BRAUN, 9, rot=(P2, 0, 0))] + [box((0.03, 0.02, 0.03), (x, y + 0.03, z), SCHW) for x, z in ((-0.04, 0.05), (0.04, 0.05), (0, -0.02))]
    if k == 2:  # Melone
        halb = lambda q: [(math.cos(math.pi + i * math.pi / 8) * q, math.sin(math.pi + i * math.pi / 8) * q + 0.07) for i in range(9)]
        return [prism(halb(0.17), 0.035, (0, y, 0), MGR, plane='XZ'), prism(halb(0.135), 0.045, (0, y, 0.005), MROT, plane='XZ')] + [box((0.02, 0.05, 0.03), (x, y, z), SCHW) for x, z in ((-0.06, 0.02), (0.06, 0.02), (0, -0.02))]
    if k == 3:  # Blatt
        return [prism([(0, -0.16), (0.1, -0.05), (0.09, 0.06), (0, 0.17), (-0.09, 0.06), (-0.1, -0.05)], 0.035, (0, y, 0), BLATT, plane='XZ'), box((0.02, 0.045, 0.28), (0, y, -0.01), MGR)]
    if k == 4:  # Axt
        return [box((0.035, 0.04, 0.3), (0.03, y, -0.01), WD, rot=(0, 0.25, 0)), prism([(0.06, 0.03), (0.06, 0.14), (-0.09, 0.17), (-0.13, 0.08), (-0.09, 0.0)], 0.04, (0, y, 0), STAHL, plane='XZ')]
    return [stern(0.16, 0.045, (0, y, 0), MESS)]
r = [cyl(R, 0.5, (0, 0, 0), WL, 6, rot=(0, P2, 0))]
for o in r:
    o.data.transform(Matrix.Rotation(math.pi / 6, 4, 'X') if False else Matrix.Identity(4))
r += [cyl(R + 0.03, 0.05, (s * 0.25, 0, 0), WD, 6, rot=(0, P2, 0)) for s in (-1, 1)]
for o in r:
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
# liegt eine Fläche (nicht eine Kante) vorn bei +Y?
def vorn_flaeche(o):
    return max(abs(p.normal.y) for p in o.data.polygons if abs(p.normal.x) < 0.1)
if vorn_flaeche(r[0]) < 0.99:
    for o in r: o.data.transform(Matrix.Rotation(math.pi / 6, 4, 'X'))
for k in range(6):
    r += drehen(bild(k), k * math.pi / 3)
fertig(r, "Walze")
fertig([box((0.07, 0.07, 0.42), (0, 0, -0.18), EIS, 0.01), cyl(0.05, 0.1, (0.0, 0, 0), EIS, 8, rot=(0, P2, 0)), cyl(0.05, 0.28, (0.16, 0, -0.38), WL, 8, rot=(0, P2, 0))], "BrunnenKurbel")
r = [cyl(0.17, 0.3, (0, 0, 0.15), WM, 9, r2=0.22)] + [cyl(0.215, 0.035, (0, 0, z), EIS, 9) for z in (0.09, 0.24)] + [box((0.03, 0.03, 0.34), (s * 0.1, 0, 0.4), EIS, rot=(0, -s * 0.655, 0)) for s in (-1, 1)] + [cyl(0.02, 0.05, (0, 0, 0.53), EIS, 6)]
fertig(r, "Eimer")

# ================================================================ Holzfäller-Duell
r = []
for x in (-0.55, 0.32):
    for s in (-1, 1):
        r.append(box((0.11, 0.11, 1.12), (x, s * 0.02, 0.5), WM if s > 0 else WD, 0.015, rot=(s * 0.62, 0, 0)))
r += [box((1.0, 0.09, 0.09), (-0.11, s * 0.24, 0.2), WL, 0.01) for s in (-1, 1)]
fertig(r, "DuellBock")
r = [box((0.16, 0.16, 3.3), (s * 1.15, 0, 1.65), WD, 0.02) for s in (-1, 1)]
r += [box((0.5, 0.7, 0.14), (s * 1.15, 0, 0.07), STD, 0.03) for s in (-1, 1)] + [box((2.7, 0.2, 0.18), (0, 0, 3.32), WM, 0.03)]
r += [box((0.1, 0.1, 0.62), (s * 0.92, 0, 3.02), WD, rot=(0, s * 0.78, 0)) for s in (-1, 1)]
r += [prism([(-0.45, 0.02), (0.45, 0.02), (0.3, 0.42), (-0.3, 0.42)], 0.1, (0, 0, 3.4), WL, plane='XZ')]
for s in (-1, 1):  # gekreuzte Äxte auf dem Balken
    r += [box((0.05, 0.05, 0.62), (s * 0.05, 0.08, 3.62), WM, rot=(0, s * 0.8, 0)), prism([(0, 0), (s * 0.02, 0.17), (s * 0.17, 0.12), (s * 0.18, -0.04)], 0.05, (s * 0.24, 0.08, 3.76), STAHL, plane='XZ')]
for s, m in ((-1, ROT), (1, BLAU)):  # Fortschritts-Leisten mit Kerben
    x = s * 1.62
    r += [box((0.42, 0.08, 2.5), (x, 0.0, 1.55), WL, 0.02), box((0.1, 0.02, 2.2), (x, 0.045, 1.55), WD), box((0.5, 0.12, 0.12), (x, 0, 2.85), m, 0.02), box((0.3, 0.3, 0.3), (x, 0, 0.15), STD, 0.04)]
    r += [box((0.26, 0.02, 0.025), (x, 0.05, 0.45 + i * 0.22), WM) for i in range(11)]
fertig(r, "DuellTor")
fertig([box((0.07, 0.07, 1.5), (0, 0, -0.75), WL, 0.01), cyl(0.2, 0.42, (0, 0, -1.55), WM, 9, rot=(P2, 0, 0)), cyl(0.21, 0.06, (0, 0.14, -1.55), EIS, 9, rot=(P2, 0, 0)), cyl(0.21, 0.06, (0, -0.14, -1.55), EIS, 9, rot=(P2, 0, 0)), cyl(0.05, 0.24, (0, 0, 0), EIS, 8, rot=(P2, 0, 0))], "DuellPendel")
r = [box((0.3, 0.1, 0.14), (0, 0.1, 0), m2, 0.02) for m2 in (MESS,)] + [prism([(-0.2, 0.0), (-0.32, -0.09), (-0.32, 0.09)], 0.08, (0, 0.1, 0), ROT, plane='XZ'), prism([(0.2, 0.0), (0.32, -0.09), (0.32, 0.09)], 0.08, (0, 0.1, 0), ROT, plane='XZ')]
fertig(r, "DuellMarke")
r = [cyl(0.36, 0.5, (0, 0, 0.35), WM, 10, r2=0.3), cyl(0.31, 0.04, (0, 0, 0.61), mat("LederHell", (0.9, 0.78, 0.58)), 10)] + [box((0.03, 0.03, 0.46), (math.cos(i * math.tau / 8) * 0.345, math.sin(i * math.tau / 8) * 0.345, 0.35), SEIL) for i in range(8)] + [box((0.09, 0.09, 0.14), (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.07), WD) for a in (0.5, 2.6, 4.7)]
fertig(r, "Trommel")

# ================================================================ Affen-Flohmarkt
r = []
for i in range(4):  # Tisch aus Kisten und Brettern
    r.append(box((3.0, 0.22, 0.06), (0, -0.36 + i * 0.24, 0.8), WL if i % 2 else WM, 0.01))
for x in (-1.2, 1.2):
    r.append(box((0.5, 0.7, 0.76), (x, 0, 0.39), WM, 0.02))
    r += [box((0.54, 0.74, 0.06), (x, 0, z), WD) for z in (0.12, 0.66)]
for i in range(6):  # Flicken-Decke vorn über der Kante
    r.append(box((0.38, 0.04, 0.42 + 0.08 * (i % 3)), (-0.95 + i * 0.38, 0.5, 0.62 - 0.04 * (i % 3)), (ROT, GELB, BLAU, GRUEN, LILA, WEISS)[i], 0.01))
    r.append(box((0.38, 0.56, 0.02), (-0.95 + i * 0.38, 0.22, 0.845), (ROT, GELB, BLAU, GRUEN, LILA, WEISS)[i]))
for x, h in ((-1.6, 2.5), (1.6, 2.7)):
    r.append(cyl(0.07, h, (x, -0.75, h / 2), BARK, 7))
    r.append(cyl(0.06, h - 0.35, (x, 0.75, (h - 0.35) / 2), BARK, 7))
for i in range(7):  # Plane aus Flicken, schief
    x = -1.5 + i * 0.5
    r.append(box((0.5, 1.75, 0.04), (x, 0.0, 2.36 + 0.035 * i), (GELB, GRUEN, ROT, WEISS, BLAU, GELB, ROT)[i], rot=(-0.2, -0.067, 0)))
    r.append(prism([(-0.25, 0), (0.25, 0), (0, -0.2)], 0.03, (x, 0.87, 2.17 + 0.035 * i), (GELB, GRUEN, ROT, WEISS, BLAU, GELB, ROT)[i], plane='XZ'))
fertig(r, "FlohStand")
r = [box((0.08, 0.36, 2.3), (s * 0.98, 0, 1.15), WD, 0.015) for s in (-1, 1)] + [box((1.92, 0.34, 0.05), (0, 0, z), WL, 0.01) for z in (0.3, 0.92, 1.54)] + [box((1.92, 0.03, 1.9), (0, -0.16, 1.25), WM)] + [box((2.2, 0.44, 0.08), (0, 0, 2.32), WD, 0.02)]
r += [prism([(-0.7, 0), (0.7, 0), (0.6, 0.34), (-0.6, 0.34)], 0.06, (0, 0.12, 2.37), WL, plane='XZ')]
fertig(r, "KramRegal")
fertig([box((0.62, 0.4, 0.02), (0, 0, 0), PERG)], "PreisZettel")
# ---- 12 Kuriositäten, je rund 0.35 m, stehen auf z = 0
K = {}
def kram(name, objs): K[name] = fertig(objs, "Kram_" + name)
kram("teekanne", [ico(0.13, (0, 0, 0.14), BLAU, 2, (1, 1, 0.9)), cyl(0.07, 0.03, (0, 0, 0.26), WEISS, 8), ico(0.025, (0, 0, 0.29), ROT), box((0.04, 0.04, 0.17), (0.17, 0, 0.17), BLAU, rot=(0, 0.8, 0)), box((0.03, 0.03, 0.15), (-0.18, 0, 0.15), WEISS), box((0.07, 0.03, 0.03), (-0.15, 0, 0.21), WEISS), box((0.07, 0.03, 0.03), (-0.15, 0, 0.09), WEISS), cyl(0.08, 0.02, (0, 0, 0.01), WEISS, 8)])
kram("kuckucksuhr", [box((0.22, 0.12, 0.24), (0, 0, 0.18), WM, 0.01), box((0.2, 0.16, 0.03), (-0.075, 0, 0.35), DACH, rot=(0, -0.75, 0)), box((0.2, 0.16, 0.03), (0.075, 0, 0.35), DACH, rot=(0, 0.75, 0)), cyl(0.075, 0.02, (0, 0.065, 0.16), WEISS, 12, rot=(P2, 0, 0)), box((0.012, 0.012, 0.06), (0, 0.08, 0.18), SCHW), box((0.045, 0.012, 0.012), (0.02, 0.08, 0.16), SCHW), box((0.05, 0.06, 0.05), (0, 0.08, 0.29), GELB, 0.01), box((0.02, 0.04, 0.015), (0, 0.12, 0.29), ORA), cyl(0.012, 0.06, (0, 0, 0.03), WD, 6)])
kram("gartenzwerg", [cyl(0.1, 0.18, (0, 0, 0.12), BLAU, 8, r2=0.07), ico(0.075, (0, 0, 0.25), HAUT), cyl(0.085, 0.2, (0, -0.01, 0.38), ROT, 8, r2=0.0), prism([(-0.07, 0.06), (0.07, 0.06), (0, -0.1)], 0.05, (0, 0.06, 0.21), BART, plane='XZ'), ico(0.02, (0, 0.08, 0.26), ROSA), box((0.08, 0.1, 0.05), (0.06, 0.03, 0.025), SCHW, 0.01), box((0.08, 0.1, 0.05), (-0.06, 0.03, 0.025), SCHW, 0.01), box((0.02, 0.02, 0.3), (0.13, 0.04, 0.15), WD), box((0.12, 0.02, 0.05), (0.13, 0.04, 0.3), EIS)])
kram("grammophon", [box((0.24, 0.24, 0.1), (0, 0, 0.05), WM, 0.01), cyl(0.1, 0.015, (0, 0.0, 0.11), SCHW, 12), cyl(0.03, 0.02, (0, 0, 0.115), ROT, 8), box((0.02, 0.02, 0.18), (-0.1, -0.06, 0.18), MESS), cyl(0.03, 0.2, (-0.02, 0.04, 0.31), MESS, 9, rot=(-1.0, 0.5, 0), r2=0.15), box((0.05, 0.015, 0.015), (0.14, 0, 0.05), EIS)])
kram("flaschenpost", [cyl(0.075, 0.2, (0, 0, 0.1), mat("Flaschengruen", (0.3, 0.6, 0.42)), 9), cyl(0.075, 0.06, (0, 0, 0.23), mat("Flaschengruen", (0.3, 0.6, 0.42)), 9, r2=0.03), cyl(0.03, 0.07, (0, 0, 0.29), mat("Flaschengruen", (0.3, 0.6, 0.42)), 9), cyl(0.026, 0.05, (0, 0, 0.34), mat("Kork", (0.75, 0.58, 0.38)), 8), box((0.09, 0.02, 0.1), (0, 0.075, 0.11), PERG), box((0.1, 0.025, 0.015), (0, 0.076, 0.11), ROT)])
kram("globus", [cyl(0.09, 0.03, (0, 0, 0.015), WD, 9), box((0.02, 0.02, 0.07), (0, 0, 0.06), MESS), ico(0.12, (0, 0, 0.2), TROPF, 2)] + [ico(0.05, (math.cos(a) * 0.085, math.sin(a) * 0.085, 0.2 + h), BLATT) for a, h in ((1.2, 0.03), (2.4, -0.03), (4.0, 0.04), (5.4, -0.02))] + [box((0.015, 0.02, 0.05), (0, 0, 0.33), MESS)])
kram("taucherhelm", [ico(0.15, (0, 0, 0.19), mat("Kupfer", (0.85, 0.5, 0.28), 0.5, 0.4), 2), cyl(0.14, 0.06, (0, 0, 0.03), MESS, 10), cyl(0.08, 0.05, (0, 0.13, 0.2), MESS, 10, rot=(P2, 0, 0)), cyl(0.06, 0.055, (0, 0.135, 0.2), SCHW, 10, rot=(P2, 0, 0)), cyl(0.045, 0.04, (0.14, 0, 0.2), MESS, 8, rot=(0, P2, 0)), cyl(0.045, 0.04, (-0.14, 0, 0.2), MESS, 8, rot=(0, P2, 0)), box((0.05, 0.02, 0.03), (0, 0, 0.35), MESS)])
kram("rollschuh", [box((0.13, 0.32, 0.03), (0, 0, 0.09), EIS), box((0.12, 0.28, 0.08), (0, 0, 0.15), ROT, 0.02), box((0.12, 0.15, 0.16), (0, -0.07, 0.26), ROT, 0.02), box((0.06, 0.02, 0.16), (0, 0.01, 0.26), WEISS), box((0.125, 0.155, 0.03), (0, -0.07, 0.33), WEISS)] + [cyl(0.045, 0.04, (x, y, 0.045), GELB, 9, rot=(0, P2, 0)) for x in (-0.07, 0.07) for y in (-0.1, 0.1)])
kram("regenschirm", [box((0.02, 0.02, 0.4), (0, 0, 0.2), WD), cyl(0.2, 0.12, (0, 0, 0.36), LILA, 8, r2=0.01), box((0.06, 0.02, 0.02), (0.03, 0, 0.02), WD), cyl(0.07, 0.03, (0, 0, 0.015), ST, 8), ico(0.02, (0, 0, 0.43), MESS)])
kram("gebiss", [box((0.2, 0.16, 0.04), (0, 0, 0.06), ROSA, 0.015), box((0.2, 0.16, 0.04), (0, -0.01, 0.19), ROSA, 0.015, rot=(0.25, 0, 0))] + [box((0.034, 0.03, 0.045), (-0.08 + i * 0.04, 0.07, 0.095), WEISS if i != 3 else MESS, 0.005) for i in range(5)] + [box((0.034, 0.03, 0.045), (-0.08 + i * 0.04, 0.08, 0.165), WEISS, 0.005) for i in range(5)] + [box((0.05, 0.03, 0.03), (0.13, 0, 0.1), EIS), cyl(0.03, 0.02, (0.16, 0, 0.1), MESS, 8, rot=(0, P2, 0)), box((0.14, 0.1, 0.04), (0, 0, 0.02), WD)])
kram("kaktus", [cyl(0.075, 0.1, (0, 0, 0.05), ORA, 9, r2=0.1), cyl(0.06, 0.2, (0, 0, 0.19), GRUEN, 8), ico(0.06, (0, 0, 0.29), GRUEN), box((0.09, 0.05, 0.05), (0.08, 0, 0.18), GRUEN, 0.01), box((0.05, 0.05, 0.1), (0.12, 0, 0.22), GRUEN, 0.01), cyl(0.1, 0.015, (0, 0, 0.33), LEDER, 9), cyl(0.05, 0.05, (0, 0, 0.355), LEDER, 9), box((0.02, 0.01, 0.025), (-0.02, 0.06, 0.24), SCHW), box((0.02, 0.01, 0.025), (0.025, 0.06, 0.24), SCHW)])
kram("nussknacker", [box((0.13, 0.1, 0.05), (0, 0, 0.025), GRUEN, 0.01), box((0.045, 0.06, 0.1), (-0.03, 0, 0.1), WEISS), box((0.045, 0.06, 0.1), (0.03, 0, 0.1), WEISS), box((0.12, 0.09, 0.13), (0, 0, 0.21), ROT, 0.01), box((0.1, 0.09, 0.1), (0, 0, 0.32), HAUT, 0.01), box((0.07, 0.03, 0.03), (0, 0.05, 0.295), WEISS), box((0.06, 0.03, 0.03), (0, 0.045, 0.265), BART), box((0.11, 0.1, 0.09), (0, 0, 0.41), SCHW, 0.01), box((0.06, 0.02, 0.03), (0, 0.055, 0.4), MESS), box((0.03, 0.05, 0.13), (-0.08, 0, 0.2), ROT), box((0.03, 0.05, 0.13), (0.08, 0, 0.2), ROT)] + [box((0.018, 0.01, 0.02), (s * 0.025, 0.05, 0.34), SCHW) for s in (-1, 1)])

# ================================================================ Musikanten: Instrumente (Ursprung = Haltepunkt), Podest, Hut
r = [cyl(0.2, 0.08, (0, 0, 0), WEISS, 12, rot=(P2, 0, 0)), cyl(0.215, 0.05, (0, -0.01, 0), WM, 12, rot=(P2, 0, 0)), box((0.52, 0.035, 0.05), (0.42, 0, 0), WD), box((0.13, 0.04, 0.09), (0.72, 0, 0), WM, 0.01), box((0.03, 0.03, 0.12), (-0.08, 0.05, 0), WD)]
r += [box((0.62, 0.008, 0.008), (0.3, 0.052, -0.018 + i * 0.012), STAHL) for i in range(4)] + [box((0.03, 0.03, 0.03), (0.68 + 0.05 * (i % 2), 0, 0.06 if i < 2 else -0.06), MESS) for i in range(4)]
fertig(r, "IBanjo")
r = [cyl(0.028, 0.62, (0, 0.26, 0), WL, 8, rot=(P2, 0, 0)), cyl(0.034, 0.05, (0, -0.04, 0), WD, 8, rot=(P2, 0, 0)), cyl(0.036, 0.05, (0, 0.54, 0), MESS, 8, rot=(P2, 0, 0))] + [box((0.02, 0.025, 0.01), (0, 0.18 + i * 0.07, 0.026), SCHW) for i in range(5)]
fertig(r, "IFloete")
r = [box((0.06, 0.24, 0.42), (0.0, 0, 0), ROT, 0.02), box((0.02, 0.1, 0.36), (0.035, 0.1, 0), WEISS)] + [box((0.012, 0.06, 0.02), (0.045, 0.12, -0.14 + i * 0.045), SCHW) for i in range(7)]
fertig(r, "IAkkoSeite")
fertig([box((0.045, 0.22 - 0.03 * (i % 2), 0.38 - 0.03 * (i % 2)), (-0.27 + i * 0.045 * 1.5, 0, 0), SCHW if i % 2 else GELB) for i in range(9)], "IAkkoBalg")
r = [ico(0.1, (0, 0, 0), mat("GeigenHolz", (0.7, 0.32, 0.12)), 1, (1, 1.1, 0.45)), ico(0.085, (0, 0.14, 0), mat("GeigenHolz", (0.7, 0.32, 0.12)), 1, (1, 1.1, 0.45)), box((0.03, 0.32, 0.03), (0, 0.34, 0.03), WD), box((0.045, 0.05, 0.05), (0, 0.52, 0.03), WM), box((0.012, 0.5, 0.006), (0, 0.24, 0.055), STAHL), box((0.07, 0.02, 0.05), (0, 0.04, 0.05), WL)]
fertig(r, "IGeige")
fertig([box((0.02, 0.02, 0.66), (0, 0, 0.18), WD), box((0.008, 0.008, 0.6), (0, 0.03, 0.18), WEISS), box((0.03, 0.05, 0.05), (0, 0.01, -0.12), SCHW)], "IBogen")
r = [cyl(0.024 + 0.012 * i, 0.3, (0, 0.14 + i * 0.27, -0.09 * i), WL if i % 2 else WM, 8, rot=(-P2 - 0.32, 0, 0), r2=0.034 + 0.012 * i) for i in range(5)] + [cyl(0.08, 0.26, (0, 1.46, -0.42), WL, 10, rot=(-P2 - 0.1, 0, 0), r2=0.2)]
fertig(r, "IHorn")
r = [cyl(0.62, 0.16, (0, 0, 0.08), BARK, 11), cyl(0.58, 0.03, (0, 0, 0.17), STIRN, 11), cyl(0.36, 0.008, (0, 0, 0.187), WM, 11), cyl(0.28, 0.01, (0, 0, 0.188), STIRN, 11)]
fertig(r, "IPodest")
fertig([cyl(0.24, 0.02, (0, 0, 0.01), LEDER, 11), cyl(0.15, 0.15, (0, 0, 0.09), LEDER, 11, r2=0.17), cyl(0.145, 0.01, (0, 0, 0.165), SCHW, 11)] + [cyl(0.035, 0.012, (x, y, 0.178), MESS, 8) for x, y in ((0, 0), (0.05, 0.05), (-0.06, 0.03))], "IHut")
fertig([ico(0.07, (0, 0, 0.0), ORA, 1, (1, 1, 1.2)), box((0.03, 0.03, 0.2), (0, 0, -0.14), WD), cyl(0.074, 0.02, (0, 0, 0), GRUEN, 8)], "IRassel")
r = [cyl(0.02, 0.4, (0, 0, 0.2), WL, 6), ico(0.05, (0, 0, 0.42), ROT)]
fertig(r, "ISchlegel")

# ================================================================ Stamm messen
fertig([cyl(0.13, 0.07, (0, 0, 0), LEDER, 12, rot=(0, P2, 0)), cyl(0.135, 0.02, (0.03, 0, 0), MESS, 12, rot=(0, P2, 0)), cyl(0.135, 0.02, (-0.03, 0, 0), MESS, 12, rot=(0, P2, 0)), box((0.05, 0.02, 0.09), (0.06, 0, 0.04), MESS), cyl(0.018, 0.05, (0.09, 0, 0.08), WL, 7, rot=(0, P2, 0))], "MessRolle")
fertig([box((0.09, 0.03, 0.11), (0, 0, 0), MESS, 0.01), box((0.09, 0.08, 0.02), (0, -0.04, 0.05), MESS), box((0.05, 0.05, 0.05), (0, 0.03, 0.02), ROT, 0.01)], "MessHaken")
r = [box((0.42, 0.07, 3.1), (-0.72, 0, 1.55), GELB, 0.01)] + [box((0.2 if i % 5 else 0.34, 0.02, 0.025), (-0.61 if i % 5 else -0.68, 0.04, 0.15 + i * 0.15), SCHW) for i in range(20)]
r += [box((0.5, 0.3, 0.2), (-0.72, 0, 0.1), STD, 0.04), box((0.12, 0.12, 1.9), (0.85, 0, 0.95), WD, 0.02), box((0.3, 0.3, 0.16), (0.85, 0, 0.08), STD, 0.04)]
r += [box((1.34, 0.06, 0.26), (0.24, 0.0, 0.92 + i * 0.262), WL if i % 2 else WM, 0.012) for i in range(5)] + [box((1.42, 0.09, 0.07), (0.24, 0, z), WD, 0.01) for z in (0.76, 2.13)]
fertig(r, "MessTafel")
fertig([prism([(-0.16, 0.09), (-0.16, -0.09), (0.04, 0)], 0.06, (0, 0.06, 0), ROT, plane='XZ')], "MessMarke")

export(os.path.join(HIER, "..", "models", "spass.glb"), teile)
if "icons" in sys.argv:
    for n, o in K.items():
        render_icon(os.path.join(HIER, "..", "icons", "kram_%s.png" % n), [o], cam_dir=(0.7, 1.6, 0.8))
    for n in ("WSonne", "WRegen", "WNebel", "WWind"):
        render_icon(os.path.join(HIER, "..", "icons", "wetter_%s.png" % n[1:].lower()), [t for t in teile if t.name == n], cam_dir=(0.15, 1.6, 0.1))
if "schau" in sys.argv:
    ziel = sys.argv[sys.argv.index("schau") + 1]
    for n in sys.argv[sys.argv.index("schau") + 2:]:
        render_icon(os.path.join(ziel, "p_%s.png" % n), [t for t in teile if t.name == n], size=300, cam_dir=(0.7, 1.7, 0.6))
