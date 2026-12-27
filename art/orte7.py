# Orte 7: Badehaus, Wetterstation, Papiermuehle mit Kartograf, Dschungel-Zeitung, Harz-Kueche, Leuchtturm, Ruhmeshalle, Polaroid.
# Blick nach +Y (Blender) = Vorderseite. Bewegliche Teile sind eigene Objekte, ihr Ursprung ist der Drehpunkt.
import sys, os
from math import pi, sin, cos
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import bau_kit as bk
reset()
D = os.path.dirname(__file__)
HOLZ = mat("WoodMid", (0.62, 0.41, 0.23)); HELL = mat("WoodLight", (0.8, 0.6, 0.36)); DUNK = mat("WoodDark", (0.38, 0.24, 0.13))
BAUM = mat("BarkLog", (0.47, 0.3, 0.17)); STIRN = mat("StirnholzEnd", (0.86, 0.68, 0.42))
STEIN = mat("StoneGrey", (0.58, 0.57, 0.54)); STEIND = mat("StoneDark", (0.4, 0.39, 0.38))
EISEN = mat("MetalIron", (0.36, 0.38, 0.42), 0.6, 0.5); MESS = mat("BrassGold", (0.9, 0.68, 0.25), 0.7, 0.35); KUPF = mat("CopperPot", (0.8, 0.42, 0.24), 0.7, 0.4)
GOLD = mat("GoldStatue", (1.0, 0.78, 0.26), 0.8, 0.3)
ROT = mat("RoofRed", (0.68, 0.24, 0.17)); BLAU = mat("RoofBlue", (0.25, 0.42, 0.56)); GRUEN = mat("RoofGreen", (0.3, 0.46, 0.27))
STOFFR = mat("ClothRed", (0.78, 0.22, 0.17)); STOFFW = mat("ClothWhite", (0.95, 0.92, 0.84)); STOFFB = mat("ClothBlue", (0.32, 0.55, 0.72)); STOFFG = mat("ClothYellow", (0.95, 0.75, 0.25))
PAP = mat("PaperCream", (0.95, 0.91, 0.79)); TINT = mat("BlackInk", (0.15, 0.12, 0.1)); BREI = mat("PaperPulp", (0.85, 0.8, 0.68))
NASS = mat("Badewasser", (0.42, 0.72, 0.85)); SCHAUM = mat("Schaum", (0.97, 0.98, 1.0)); GELB = mat("EnteGelb", (1.0, 0.82, 0.15)); ORA = mat("SchnabelOrange", (1.0, 0.5, 0.1))
HARZ = mat("HarzGlow", (1.0, 0.56, 0.1), emit=(0.9, 0.38, 0.04)); GLUT = mat("Glut", (1.0, 0.4, 0.08), emit=(1.0, 0.35, 0.05))
LEUCHT = mat("LichtLinse", (1.0, 0.92, 0.65)); GLAS = mat("GlasHell", (0.75, 0.9, 0.95)); HAUT = mat("Haut", (0.95, 0.7, 0.52)); BART = mat("Bart", (0.5, 0.27, 0.12))
LAUB = mat("LeafGreen", (0.35, 0.6, 0.27)); REGEN = mat("RegenBlau", (0.25, 0.5, 0.85))
P = []

def fertig(objs, name, origin=(0, 0, 0)):
    P.append(join(objs, name, origin))

def staemme(x0, x1, y, z0, n, r=0.15, laengs=True, m=None):
    """liegende Rundbalken-Wand; laengs = entlang x, sonst entlang y (dann ist y = fester x-Wert)"""
    o = []
    for i in range(n):
        z = z0 + r + i * r * 1.86
        if laengs:
            o.append(cyl(r, x1 - x0, ((x0 + x1) / 2, y, z), m or HOLZ, 7, (0, pi / 2, 0)))
        else:
            o.append(cyl(r, x1 - x0, (y, (x0 + x1) / 2, z), m or HOLZ, 7, (pi / 2, 0, 0)))
    return o

DACH2 = {ROT: mat("RoofRedDark", (0.54, 0.18, 0.13)), BLAU: mat("RoofBlueDark", (0.18, 0.32, 0.44)), GRUEN: mat("RoofGreenDark", (0.22, 0.36, 0.2))}

def satteldach(cx, cy, z, bx, by, h, m, dick=0.12):
    """First entlang x: leicht geschwungenes Schindeldach mit Windbrettern (bau_kit)"""
    gross = min(1.0, by / 4.0)
    profil = [(by / 2 + 0.06, z - 0.04), (by * 0.27, z + h * 0.36), (0.0, z + h)]
    o = bk.dach(bx, profil, m, DACH2[m], DUNK, dick, 0.4 * gross, seed=int(bx * 10))
    return bk.stell(o, (cx, cy, 0))

def baender(x, y, z, dy=0.0, m=None):
    """Kopfbänder: zwei schräge Streben oben am Pfosten, entlang x (dy = 0) oder quer"""
    return [box((0.09, 0.09, 0.78), (x + s * 0.27, y + dy, z - 0.3), m or DUNK, 0.02, rot=(0, -s * 0.78, 0)) for s in (-1, 1)]

def gaube_schmuck(x, y, z, bx, h, m):
    """Giebelfeld nach vorn: Bretter-Rippen"""
    n = int(bx / 0.8)
    o = []
    for i in range(-n // 2 + 1, n // 2 + 1):
        hh = h * (1 - abs(i * 0.8) / (bx / 2)) - 0.12
        if hh > 0.15:
            o.append(box((0.09, 0.07, hh), (x + i * 0.8, y, z + hh / 2), m, 0.01))
    return o

def giebel(cx, y, z, by, h, m, dick=0.1):
    """Dreieck quer zum First (Flaeche schaut nach +-x)"""
    me = bpy.data.meshes.new("g"); a = dick / 2
    v = [(cx - a, y - by / 2, z), (cx - a, y + by / 2, z), (cx - a, y, z + h), (cx + a, y - by / 2, z), (cx + a, y + by / 2, z), (cx + a, y, z + h)]
    me.from_pydata(v, [], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)])
    o = bpy.data.objects.new("g", me); bpy.context.scene.collection.objects.link(o); me.materials.append(m)
    return o

def giebel_vorn(x, y, z, bx, h, m, dick=0.12):
    me = bpy.data.meshes.new("g"); a = dick / 2
    v = [(x - bx / 2, y - a, z), (x + bx / 2, y - a, z), (x, y - a, z + h), (x - bx / 2, y + a, z), (x + bx / 2, y + a, z), (x, y + a, z + h)]
    me.from_pydata(v, [], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)])
    o = bpy.data.objects.new("g", me); bpy.context.scene.collection.objects.link(o); me.materials.append(m)
    return o

def pfosten(x, y, h, r=0.12, m=None, z=0.0):
    return [cyl(r, h, (x, y, z + h / 2), m or BAUM, 7), cyl(r * 1.35, 0.12, (x, y, z + 0.06), STEIN, 7)]

def fass(x, y, z, r, h, m=None):
    o = [cyl(r, h * 0.5, (x, y, z + h * 0.25), m or HELL, 10, r2=r * 1.12), cyl(r * 1.12, h * 0.5, (x, y, z + h * 0.75), m or HELL, 10, r2=r)]
    for k in (0.18, 0.82):
        o.append(cyl(r * 1.09, 0.06, (x, y, z + h * k), EISEN, 10))
    return o

# ================================================================ Badehaus: Boden 5.0 x 3.6
b = [box((5.0, 3.6, 0.16), (0, 0, 0.08), HELL, 0.03)]
for i in range(9):
    b.append(box((0.03, 3.6, 0.02), (-2.22 + i * 0.555, 0, 0.165), DUNK))
b += staemme(-2.4, 2.4, -1.65, 0.16, 8)                       # Rueckwand
b += staemme(-1.65, 0.6, -2.35, 0.16, 8, laengs=False)        # Seite beim Ofen
for x, y in ((-2.35, 1.55), (2.35, 1.55), (0.15, 1.55)):
    b += pfosten(x, y, 2.55, 0.11, z=0.16)
b += pfosten(2.35, -1.6, 2.55, 0.13, z=0.16)
b.append(box((4.9, 0.18, 0.18), (0, 1.55, 2.72), HOLZ, 0.02)); b.append(box((4.9, 0.18, 0.18), (0, -1.6, 2.5), HOLZ, 0.02))
b += satteldach(0, 0, 2.72, 5.4, 4.0, 1.0, BLAU)
b += [giebel(-2.35, 0, 2.76, 3.4, 0.82, HELL), giebel(2.35, 0, 2.76, 3.4, 0.82, HELL)]
# Dusche rechts im Bild (x = -1.25): Trennwand, Wasserfass oben, Rohr, Brause
b += staemme(-1.5, 0.9, 0.12, 0.16, 7, 0.09, laengs=False, m=HELL)
b += fass(-1.2, -1.0, 2.02, 0.42, 0.62)
b += [box((1.1, 0.12, 0.1), (-1.2, -1.0, 1.97), DUNK), cyl(0.05, 0.75, (-1.2, -0.62, 2.12), KUPF, 6, (pi / 2, 0, 0)), cyl(0.05, 0.2, (-1.2, -0.27, 2.06), KUPF, 6), cyl(0.1, 0.12, (-1.2, -0.27, 1.95), KUPF, 8, r2=0.05), cyl(0.2, 0.05, (-1.2, -0.27, 1.88), KUPF, 8)]
b += [cyl(0.025, 2.2, (-1.15, 0.92, 2.2), EISEN, 6, (0, pi / 2, 0)), box((1.5, 1.4, 0.04), (-1.2, -0.3, 0.18), STEIN, 0.01)]
# Ofen mit Kessel hinten links
b += [box((0.62, 0.62, 0.7), (-1.95, -1.1, 0.51), STEIN, 0.05), box((0.3, 0.06, 0.24), (-1.95, -0.78, 0.45), GLUT), cyl(0.27, 0.6, (-1.95, -1.1, 1.14), KUPF, 9), cyl(0.09, 2.6, (-1.95, -1.1, 2.7), EISEN, 7), cyl(0.15, 0.1, (-1.95, -1.1, 4.02), EISEN, 7)]
# Zuber (Badebottich)
b += [cyl(0.95, 0.72, (1.3, -0.2, 0.52), HELL, 14), cyl(0.99, 0.07, (1.3, -0.2, 0.36), EISEN, 14), cyl(0.99, 0.07, (1.3, -0.2, 0.74), EISEN, 14), cyl(0.86, 0.04, (1.3, -0.2, 0.885), NASS, 14)]
for i in range(9):
    a = i * 0.72; b.append(ico(0.09 + 0.05 * (i % 3), (1.3 + cos(a) * 0.62, -0.2 + sin(a) * 0.62, 0.92), SCHAUM, 1, (1, 1, 0.6)))
b += [box((0.5, 0.34, 0.2), (1.3, 1.0, 0.26), HOLZ, 0.02), box((0.5, 0.3, 0.1), (1.3, 0.72, 0.43), HOLZ, 0.02)]
# Bank mit Handtuechern, Haken mit Bademantel
b += [box((0.9, 0.4, 0.08), (0.95, -1.28, 0.6), HOLZ, 0.02), box((0.08, 0.36, 0.42), (0.58, -1.28, 0.36), DUNK), box((0.08, 0.36, 0.42), (1.32, -1.28, 0.36), DUNK)]
for i, m in enumerate((STOFFR, STOFFW, STOFFB)):
    b.append(box((0.42, 0.3, 0.09), (0.86, -1.28, 0.69 + i * 0.09), m, 0.03))
b += [box((0.36, 0.1, 0.72), (1.9, -1.45, 1.35), STOFFR, 0.04), box((0.12, 0.09, 0.45), (1.68, -1.45, 1.45), STOFFR, 0.03), box((0.12, 0.09, 0.45), (2.12, -1.45, 1.45), STOFFR, 0.03)]
b += [box((1.9, 0.1, 0.46), (0, 1.68, 2.62), DUNK, 0.03), box((1.78, 0.04, 0.36), (0, 1.735, 2.62), HELL)]
fertig(b, "Badehaus")
v = [box((0.13, 0.05 + 0.05 * (i % 2), 1.86), (0.06 + i * 0.115, 0, -0.95), STOFFW if i % 2 else STOFFB, 0.02) for i in range(10)]
fertig(v, "BadVorhang")   # Ursprung = Stange links, waechst nach +x
fertig([ico(0.12, (0, 0, 0.08), GELB, 1, (1, 1.25, 0.8)), ico(0.08, (0, 0.1, 0.2), GELB, 1), box((0.07, 0.07, 0.03), (0, 0.19, 0.19), ORA), box((0.05, 0.08, 0.05), (0, -0.15, 0.13), GELB)], "BadEnte")
fertig([box((0.2, 0.13, 0.09), (0, 0, 0.045), HARZ, 0.03)], "HarzSeife")

# ================================================================ Wetterstation: Wetterhaeuschen, Mast, Tafel
b = [box((1.9, 1.5, 0.5), (0, 0, 0.25), STEIN, 0.05)]
b += [box((1.6, 0.14, 1.15), (0, -0.55, 1.08), HOLZ, 0.02), box((0.14, 1.1, 1.15), (-0.73, 0, 1.08), HOLZ, 0.02), box((0.14, 1.1, 1.15), (0.73, 0, 1.08), HOLZ, 0.02)]
b += [box((0.16, 0.14, 1.15), (0, 0.5, 1.08), HOLZ, 0.02), box((1.6, 0.14, 0.24), (0, 0.5, 1.6), HOLZ, 0.02)]
b += satteldach(0, 0, 1.68, 2.0, 1.7, 0.72, ROT, 0.1)
b += [giebel(-0.73, 0, 1.7, 1.4, 0.58, HELL), giebel(0.73, 0, 1.7, 1.4, 0.58, HELL)]
for x in (-0.4, 0.4):  # Tueren mit Herz-Laeden
    b += [box((0.06, 0.05, 0.86), (x - 0.31, 0.6, 0.94), HELL), box((0.06, 0.05, 0.86), (x + 0.31, 0.6, 0.94), HELL)]
b += [box((1.66, 0.42, 0.06), (0, 0.72, 0.53), HELL, 0.02)]
for i in range(6):  # Blumenkasten
    b += [ico(0.07, (-0.62 + i * 0.25, 0.9, 0.62), STOFFR if i % 2 else STOFFG), ico(0.06, (-0.5 + i * 0.25, 0.92, 0.57), LAUB)]
# Mast hinten links
b += [cyl(0.09, 4.6, (-1.75, -0.4, 2.3), DUNK, 7, r2=0.06), cyl(0.2, 0.2, (-1.75, -0.4, 0.1), STEIN, 7), cyl(0.03, 0.9, (-1.75, -0.4, 3.9), EISEN, 6, (0, pi / 2, 0))]
# Regenmesser vorn links
b += [cyl(0.05, 0.8, (-1.75, 0.6, 0.4), DUNK, 6), cyl(0.13, 0.05, (-1.75, 0.6, 0.82), EISEN, 8), cyl(0.05, 0.9, (-1.88, 0.55, 0.85), EISEN, 5), cyl(0.17, 0.14, (-1.75, 0.6, 1.5), KUPF, 8, r2=0.2)]
for i in range(4):
    b.append(box((0.1, 0.02, 0.02), (-1.66, 0.7, 0.98 + i * 0.13), TINT))
# Vorhersage-Tafel rechts
b += pfosten(1.45, 0.05, 2.5, 0.09) + pfosten(4.35, 0.05, 2.5, 0.09)
b += [box((2.86, 0.12, 1.6), (2.9, 0.05, 1.5), DUNK, 0.03), box((2.7, 0.05, 1.44), (2.9, 0.12, 1.5), HELL)]
b += [box((3.3, 0.6, 0.09), (2.9, 0.1, 2.56), ROT, 0.03)]
for i in range(4):
    b.append(box((0.6, 0.04, 0.6), (1.9 + i * 0.667, 0.16, 1.62), DUNK, 0.02))
# Barometer am Mast-Fuss: grosses Zifferblatt
b += [cyl(0.42, 0.1, (-0.0, 0.62, 1.98), MESS, 12, (pi / 2, 0, 0)), cyl(0.35, 0.03, (0, 0.68, 1.98), PAP, 12, (pi / 2, 0, 0))]
for i in range(7):
    a = -2.2 + i * 0.733; b.append(box((0.03, 0.02, 0.08), (sin(a) * 0.28, 0.7, 1.98 + cos(a) * 0.28), TINT, rot=(0, a, 0)))
fertig(b, "Wetterstation")
fertig([box((0.045, 0.03, 0.28), (0, 0, 0.11), STOFFR), cyl(0.05, 0.05, (0, 0, 0), MESS, 8, (pi / 2, 0, 0))], "WetterZeiger")
def mann(x, y, hemd, extra):
    return [box((0.09, 0.1, 0.18), (x - 0.06, y, 0.13), STOFFB), box((0.09, 0.1, 0.18), (x + 0.06, y, 0.13), STOFFB), box((0.25, 0.17, 0.24), (x, y, 0.33), hemd, 0.03), box((0.2, 0.19, 0.19), (x, y, 0.55), HAUT, 0.03),
        box((0.03, 0.02, 0.04), (x - 0.045, y + 0.1, 0.57), TINT), box((0.03, 0.02, 0.04), (x + 0.045, y + 0.1, 0.57), TINT)] + extra
fig = [box((1.3, 0.12, 0.04), (0, 0, 0.02), DUNK), cyl(0.05, 0.1, (0, 0, 0), EISEN, 7)]
fig += mann(-0.4, 0, STOFFR, [box((0.18, 0.06, 0.12), (-0.4, 0.09, 0.48), BART), cyl(0.015, 0.7, (-0.24, 0.05, 0.55), DUNK, 5), cyl(0.24, 0.14, (-0.27, 0.03, 0.9), STOFFB, 8, r2=0.02), box((0.24, 0.22, 0.06), (-0.4, 0, 0.67), STOFFR, 0.02)])
fig += mann(0.4, 0, STOFFG, [cyl(0.2, 0.03, (0.4, 0, 0.65), HELL, 9), cyl(0.1, 0.08, (0.4, 0, 0.7), HELL, 8), box((0.24, 0.06, 0.22), (0.4, -0.09, 0.5), BART, 0.02)])
fertig(fig, "WetterDreh")
bech = [cyl(0.03, 0.14, (0, 0, 0), EISEN, 6)]
for i in range(3):
    a = i * 2 * pi / 3; bech += [box((0.34, 0.02, 0.02), (cos(a) * 0.17, sin(a) * 0.17, 0.04), EISEN, rot=(0, 0, a)), cyl(0.1, 0.1, (cos(a) * 0.36, sin(a) * 0.36, 0.04), STOFFR if i == 0 else KUPF, 7, (pi / 2, 0, a), r2=0.03)]
fertig(bech, "WindBecher")
fertig([box((0.03, 0.75, 0.05), (0, 0.05, 0.1), EISEN), cyl(0.09, 0.2, (0, 0.5, 0.1), STOFFR, 5, (-pi / 2, 0, 0), r2=0.0), box((0.03, 0.26, 0.26), (0, -0.4, 0.14), STOFFR), cyl(0.03, 0.2, (0, 0, 0.02), EISEN, 6)], "WindFahne")
fertig([cyl(0.075, 1.0, (0, 0, 0.5), REGEN, 8)], "RegenStand")
# Wetter-Taefelchen (0.5 x 0.5, Vorderseite +Y)
def platte(m):
    return [box((0.54, 0.04, 0.54), (0, 0, 0), m, 0.02)]
sonne = platte(STOFFB) + [cyl(0.12, 0.05, (0, 0.04, 0), GELB, 10, (pi / 2, 0, 0))] + [box((0.035, 0.04, 0.1), (sin(i * pi / 4) * 0.19, 0.04, cos(i * pi / 4) * 0.19), GELB, rot=(0, i * pi / 4, 0)) for i in range(8)]
fertig(sonne, "TafelSonne")
def wolke(m):
    return [ico(0.1, (-0.1, 0.05, 0.05), m, 1, (1, 0.4, 0.9)), ico(0.13, (0.03, 0.05, 0.09), m, 1, (1, 0.4, 0.9)), ico(0.09, (0.14, 0.05, 0.05), m, 1, (1, 0.4, 0.9)), box((0.3, 0.05, 0.09), (0.02, 0.05, 0.01), m, 0.02)]
fertig(platte(STEIN) + wolke(STOFFW) + [box((0.025, 0.03, 0.1), (-0.1 + i * 0.08, 0.04, -0.12 - 0.04 * (i % 2)), REGEN, rot=(0, 0.25, 0)) for i in range(4)], "TafelRegen")
fertig(platte(STOFFB) + wolke(STOFFW), "TafelWolke")
fertig(platte(STOFFR) + [box((0.09, 0.05, 0.22), (0, 0.04, 0.05), GELB, 0.02), box((0.09, 0.05, 0.08), (0, 0.04, -0.14), GELB, 0.02)], "TafelEreignis")

# ================================================================ Papiermuehle (7.2 x 3.8) mit Kartograf rechts im Bild (x < -1.4)
b = [box((7.2, 3.8, 0.14), (0, 0, 0.07), STEIN, 0.03)]
for x in (-3.4, -1.25, 1.1, 3.4):
    b += pfosten(x, -1.7, 2.9, 0.13, z=0.14)
    b += pfosten(x, 1.7, 2.5, 0.13, z=0.14)
b += staemme(-3.4, 3.4, -1.75, 0.14, 9, 0.15)
b += [box((7.0, 0.16, 0.16), (0, 1.7, 2.7), HOLZ, 0.02)]
b += satteldach(0, 0, 2.8, 7.6, 4.3, 1.15, GRUEN)
b += [giebel(-3.4, 0, 2.84, 3.8, 1.0, HELL), giebel(3.4, 0, 2.84, 3.8, 1.0, HELL)]
# Stampfwerk links (x = 2.4): Trog, Fuehrung, Welle
b += [box((1.7, 0.8, 0.5), (2.4, -0.6, 0.4), DUNK, 0.03), box((1.5, 0.6, 0.06), (2.4, -0.6, 0.64), BREI), box((0.14, 0.3, 1.9), (1.5, -0.6, 1.1), HOLZ, 0.02), box((0.14, 0.3, 1.9), (3.25, -0.6, 1.1), HOLZ, 0.02), box((1.9, 0.34, 0.14), (2.38, -0.6, 1.5), HOLZ, 0.02)]
# Bottich mit Papierbrei
b += fass(1.05, 0.55, 0.14, 0.5, 0.72, HOLZ) + [cyl(0.47, 0.03, (1.05, 0.55, 0.85), BREI, 10)]
# Trockentrommel-Bock (x = -0.1)
b += [box((0.14, 0.9, 1.2), (0.72, -0.85, 0.74), DUNK, 0.02), box((0.14, 0.9, 1.2), (-0.92, -0.85, 0.74), DUNK, 0.02)]
# Ablage-Tisch
b += [box((1.3, 0.8, 0.08), (-0.1, 0.6, 0.86), HELL, 0.02)] + [box((0.09, 0.09, 0.7), (-0.1 + sx * 0.56, 0.6 + sy * 0.3, 0.49), DUNK) for sx in (-1, 1) for sy in (-1, 1)]
# Waescheleine fuer Papier unterm Vordach
b += [cyl(0.015, 4.6, (1.1, 1.45, 2.3), EISEN, 5, (0, pi / 2, 0))]
# Hebel-Bock vorn links
b += [box((0.3, 0.3, 0.8), (2.9, 1.2, 0.54), DUNK, 0.03), cyl(0.12, 0.36, (2.9, 1.2, 0.95), EISEN, 8, (0, pi / 2, 0))]
# Kartograf: schraeger Tisch, Karten-Fass, Regal
b += [box((1.35, 0.95, 0.07), (-2.35, 0.55, 1.02), HOLZ, 0.02, rot=(0.32, 0, 0)), box((1.15, 0.78, 0.02), (-2.35, 0.56, 1.07), PAP, rot=(0.32, 0, 0))]
b += [box((0.1, 0.1, 0.85), (-2.95, 0.2, 0.55), DUNK), box((0.1, 0.1, 0.85), (-1.75, 0.2, 0.55), DUNK), box((0.1, 0.1, 0.62), (-2.95, 0.9, 0.44), DUNK), box((0.1, 0.1, 0.62), (-1.75, 0.9, 0.44), DUNK)]
b += fass(-3.05, -1.05, 0.14, 0.3, 0.55)
for i in range(6):
    a = i * 1.05; b += [cyl(0.05, 0.75, (-3.05 + cos(a) * 0.14, -1.05 + sin(a) * 0.14, 0.95), PAP, 6, (sin(a) * 0.15, cos(a) * 0.15, 0)), cyl(0.055, 0.05, (-3.05 + cos(a) * 0.14, -1.05 + sin(a) * 0.14, 0.95), STOFFR, 6, (sin(a) * 0.15, cos(a) * 0.15, 0))]
b += [box((1.6, 0.06, 1.0), (-2.2, -1.54, 1.75), PAP), box((1.7, 0.08, 0.08), (-2.2, -1.53, 2.27), DUNK), box((1.7, 0.08, 0.08), (-2.2, -1.53, 1.23), DUNK)]
for i, (x, z, r, m) in enumerate(((-2.5, 1.85, 0.24, LAUB), (-2.0, 1.6, 0.2, STOFFG), (-1.75, 1.95, 0.16, STOFFB))):
    b.append(cyl(r, 0.03, (x, -1.505, z), m, 7, (pi / 2, 0, 0)))
b += [box((0.3, 0.02, 0.04), (-2.2, -1.5, 1.72), TINT, rot=(0, 0.5, 0)), box((0.18, 0.02, 0.04), (-1.92, -1.5, 1.78), STOFFR, rot=(0, 0.78, 0)), box((0.18, 0.02, 0.04), (-1.92, -1.5, 1.78), STOFFR, rot=(0, -0.78, 0))]
b += [box((0.5, 0.5, 0.5), (-1.55, -1.2, 0.39), HOLZ, 0.02), cyl(0.03, 0.3, (-1.55, -1.2, 0.8), MESS, 6)]
for x in (2.2, -2.35):
    b += [box((1.7, 0.1, 0.42), (x, 1.84, 2.62), DUNK, 0.03), box((1.58, 0.04, 0.32), (x, 1.895, 2.62), HELL)]
for x in (-3.4, -1.25, 1.1, 3.4):
    b += baender(x, 1.7, 2.62)
b += bk.schornstein(1.05, -1.1, 2.9, 4.35, 0.5, STEIN, STEIND)
b += bk.stell(bk.fenster(0.8, 0.75, DUNK, GLAS, GRUEN), (3.42, -0.75, 1.75), -pi / 2)  # Seitenfenster in halber Wand
b += [box((0.14, 1.9, 2.3), (3.32, -0.75, 1.3), HELL, 0.02)]
b += [cyl(0.13, 0.6, (-3.72, -0.9 + i * 0.27, 0.13), BAUM, 7, (0, pi / 2, 0)) for i in range(4)] + [cyl(0.13, 0.6, (-3.72, -0.76 + i * 0.27, 0.36), BAUM, 7, (0, pi / 2, 0)) for i in range(3)]
fertig(b, "Papiermuehle")
fertig([box((0.24, 0.24, 1.2), (0, 0, 0.6), HOLZ, 0.03), box((0.32, 0.32, 0.26), (0, 0, 0.13), EISEN, 0.03), box((0.36, 0.08, 0.1), (0, 0.16, 1.0), DUNK)], "Stampfer")
tr = [cyl(0.55, 1.4, (0, 0, 0), KUPF, 12, (0, pi / 2, 0)), cyl(0.1, 1.75, (0, 0, 0), EISEN, 7, (0, pi / 2, 0)), cyl(0.57, 0.9, (0, 0, 0), PAP, 12, (0, pi / 2, 0))]
for s in (-1, 1):
    for i in range(4):
        tr.append(box((0.05, 0.1, 0.95), (s * 0.72, 0, 0), DUNK, rot=(i * pi / 4, 0, 0)))
fertig(tr, "PapierTrommel")
rad = [cyl(0.09, 0.4, (0, 0, 0), EISEN, 7, (0, pi / 2, 0))]
for i in range(8):
    a = i * pi / 4
    rad += [box((0.1, 0.09, 1.5), (0, 0, 0), HOLZ, rot=(a, 0, 0))] if i < 4 else []
    rad.append(box((0.34, 0.1, 0.62), (0, -sin(a) * 0.78, cos(a) * 0.78), HELL, rot=(a + pi / 2, 0, 0)))
fertig(rad, "MuehlRad")
fertig([box((0.6, 0.44, 0.02), (0, 0, 0.01), PAP)], "PapierBlatt")
fertig([box((0.42, 0.01, 0.58), (0, 0, -0.31), PAP), box((0.05, 0.05, 0.09), (-0.14, 0, 0.0), HOLZ), box((0.05, 0.05, 0.09), (0.14, 0, 0.0), HOLZ)], "PapierNass")
fertig([cyl(0.03, 0.75, (0, 0, 0.37), DUNK, 6), ico(0.08, (0, 0, 0.78), STOFFR, 1)], "Hebel")
fertig([ico(0.24, (0, 0, 0.0), STOFFB, 2), ico(0.14, (0.1, 0.12, 0.08), LAUB, 1), ico(0.12, (-0.12, -0.08, -0.06), LAUB, 1), ico(0.1, (0.08, -0.15, 0.08), STOFFG, 1), cyl(0.02, 0.62, (0, 0, 0), MESS, 6)], "Globus")
fertig([box((0.02, 0.02, 0.2), (0, 0, 0.1), TINT), box((0.05, 0.02, 0.24), (0.02, 0, 0.26), STOFFW, rot=(0, 0.2, 0))], "Feder")

# ================================================================ Dschungel-Zeitung (5.0 x 3.0)
b = [box((5.0, 3.0, 0.14), (0, 0, 0.07), HELL, 0.03)]
b += staemme(-2.3, 2.3, -1.35, 0.14, 9)
for x in (-2.3, 2.3):
    b += pfosten(x, 1.25, 2.5, 0.12, z=0.14)
    b += pfosten(x, -1.35, 2.9, 0.13, z=0.14)
b += [box((4.8, 0.16, 0.16), (0, 1.25, 2.7), HOLZ, 0.02)]
b += [box((5.3, 3.4, 0.12), (0, 0, 2.95), HOLZ, 0.03, rot=(-0.1, 0, 0))]
for i in range(11):  # gestreifte Markise
    b.append(box((0.47, 0.75, 0.05), (-2.35 + i * 0.47, 1.72, 2.6), STOFFR if i % 2 else STOFFW, rot=(-0.55, 0, 0)))
# Druckerpresse links (x = 1.35)
b += [box((1.5, 1.0, 0.75), (1.35, -0.45, 0.52), DUNK, 0.04), box((1.2, 0.8, 0.05), (1.35, -0.45, 0.91), EISEN), box((0.2, 0.26, 1.75), (0.7, -0.45, 1.4), HOLZ, 0.03), box((0.2, 0.26, 1.75), (2.0, -0.45, 1.4), HOLZ, 0.03), box((1.6, 0.34, 0.26), (1.35, -0.45, 2.24), HOLZ, 0.03), box((1.2, 0.2, 0.1), (1.35, -0.45, 1.72), DUNK)]
b += [box((0.5, 0.42, 0.34), (0.28, -0.95, 0.31), HOLZ, 0.02), cyl(0.13, 0.22, (0.28, -0.95, 0.59), TINT, 8)]
# Theke rechts mit Zeitungen
b += [box((1.7, 0.6, 0.95), (-1.3, 0.75, 0.61), HOLZ, 0.03), box((1.85, 0.75, 0.08), (-1.3, 0.75, 1.12), HELL, 0.02)]
for i in range(3):
    b += [box((0.4, 0.3, 0.14 + i * 0.05), (-1.85 + i * 0.52, 0.72, 1.23 + i * 0.025), PAP, 0.01), box((0.3, 0.03, 0.03), (-1.85 + i * 0.52, 0.72, 1.31 + i * 0.05), TINT)]
# grosse Titelseite in der Mitte hinten
b += [box((2.0, 0.1, 1.78), (-1.05, -1.16, 1.75), DUNK, 0.03), box((1.84, 0.04, 1.64), (-1.05, -1.09, 1.75), PAP)]
b += [box((2.9, 0.1, 0.46), (0, 1.38, 3.2), DUNK, 0.03), box((2.78, 0.04, 0.36), (0, 1.435, 3.2), HELL)]
fertig(b, "ZeitungsHaus")
fertig([box((1.05, 0.7, 0.12), (0, 0, 0.06), EISEN, 0.02), cyl(0.09, 1.0, (0, 0, 0.6), MESS, 8), box((0.9, 0.55, 0.03), (0, 0, -0.01), TINT)], "PressPlatte")
fertig([cyl(0.09, 0.1, (0, 0, 0), EISEN, 8, (pi / 2, 0, 0))] + [box((0.07, 0.07, 1.1), (0, 0, 0), HELL, rot=(0, i * pi / 3, 0)) for i in range(3)] + [ico(0.07, (sin(i * pi / 3) * 0.55, 0, cos(i * pi / 3) * 0.55), STOFFR) for i in range(6)], "PressRad")
fertig([box((0.44, 0.34, 0.02), (0, 0, 0.01), PAP), box((0.36, 0.05, 0.005), (0, 0.11, 0.023), TINT), box((0.16, 0.14, 0.005), (-0.09, -0.02, 0.023), STEIN), box((0.14, 0.14, 0.005), (0.1, -0.02, 0.023), STEIND)], "ZeitungBlatt")

# ================================================================ Harz-Kueche (4.8 x 3.4)
b = [box((4.8, 3.4, 0.12), (0, 0, 0.06), STEIN, 0.03)]
b += staemme(-2.2, 2.2, -1.5, 0.12, 8)
for x in (-2.2, 2.2):
    b += pfosten(x, 1.45, 2.4, 0.12, z=0.12)
    b += pfosten(x, -1.5, 2.7, 0.13, z=0.12)
b += [box((4.6, 0.15, 0.15), (0, 1.45, 2.56), HOLZ, 0.02)]
b += satteldach(0, 0, 2.62, 5.1, 3.9, 0.95, ROT)
b += [giebel(-2.2, 0, 2.66, 3.3, 0.8, HELL), giebel(2.2, 0, 2.66, 3.3, 0.8, HELL)]
# Feuerstelle mit Kessel
for i in range(9):
    a = i * 2 * pi / 9; b.append(box((0.4, 0.26, 0.34), (0.55 + cos(a) * 0.62, 0.05 + sin(a) * 0.62, 0.29), STEIND if i % 2 else STEIN, 0.05, rot=(0, 0, a + pi / 2)))
b += [ico(0.3, (0.55, 0.05, 0.2), GLUT, 1, (1.2, 1.2, 0.5))] + [cyl(0.07, 0.9, (0.55, 0.05, 0.25), BAUM, 6, (pi / 2, 0, i * 1.05)) for i in range(3)]
b += [cyl(0.46, 0.4, (0.55, 0.05, 0.72), KUPF, 12, r2=0.58), cyl(0.3, 0.14, (0.55, 0.05, 0.47), KUPF, 12, r2=0.46), cyl(0.62, 0.07, (0.55, 0.05, 0.93), KUPF, 12), cyl(0.53, 0.03, (0.55, 0.05, 0.955), DUNK, 12)]
# Tropf-Stamm mit Eimern an der Rueckwand
b += [cyl(0.24, 2.0, (1.75, -0.9, 1.12), BAUM, 8)]
for z in (0.75, 1.35):
    b += [box((0.26, 0.05, 0.1), (1.75, -0.66, z + 0.28), HARZ), cyl(0.13, 0.2, (1.75, -0.56, z), HELL, 8, r2=0.16), cyl(0.13, 0.02, (1.75, -0.56, z + 0.09), HARZ, 8)]
# Regal mit Glaesern
b += [box((1.7, 0.3, 0.06), (-0.4, -1.22, 1.35), HELL), box((1.7, 0.3, 0.06), (-0.4, -1.22, 1.85), HELL)]
for i in range(7):
    m = (HARZ, LAUB, STOFFR, HARZ, STOFFB, HARZ, STOFFG)[i]
    b += [cyl(0.085, 0.2, (-1.1 + i * 0.235, -1.2, 1.48), m, 8), cyl(0.06, 0.05, (-1.1 + i * 0.235, -1.2, 1.605), STIRN, 8)]
    if i % 2 == 0:
        b += [cyl(0.1, 0.22, (-1.1 + i * 0.235, -1.2, 1.99), m, 8), cyl(0.07, 0.05, (-1.1 + i * 0.235, -1.2, 2.125), STIRN, 8)]
# Arbeitstisch rechts
b += [box((1.5, 0.7, 0.08), (-1.4, 0.55, 0.9), HELL, 0.02)] + [box((0.1, 0.1, 0.74), (-1.4 + sx * 0.64, 0.55 + sy * 0.26, 0.49), DUNK) for sx in (-1, 1) for sy in (-1, 1)]
b += [box((1.7, 0.1, 0.42), (0, 1.58, 2.5), DUNK, 0.03), box((1.58, 0.04, 0.32), (0, 1.635, 2.5), HELL)]
fertig(b, "HarzKueche")
fertig([cyl(0.52, 0.05, (0, 0, 0), HARZ, 12)], "HarzSud")
fertig([ico(0.1, (0, 0, 0), HARZ, 1, (1, 1, 0.8))], "HarzBlase")
fertig([cyl(0.03, 1.3, (0, 0, 0.55), HOLZ, 6), box((0.18, 0.05, 0.22), (0, 0, -0.1), HOLZ, 0.02)], "KochLoeffel")
fertig([cyl(0.035, 0.7, (0, 0, 0.35), DUNK, 6), cyl(0.07, 0.2, (0, 0, 0.72), STOFFW, 7), ico(0.085, (0, 0, 0.86), GLUT, 1, (1, 1, 1.5))], "HarzFackel")
fertig([cyl(0.11, 0.2, (0, 0, 0.1), HARZ, 8), cyl(0.12, 0.04, (0, 0, 0.21), STIRN, 8), cyl(0.02, 0.24, (0.03, 0, 0.3), HOLZ, 5)], "HarzLeim")
fertig([ico(0.08, (0, 0, 0.08), HARZ, 1), box((0.1, 0.02, 0.09), (0.11, 0, 0.08), STOFFR, rot=(0, 0.4, 0)), box((0.1, 0.02, 0.09), (-0.11, 0, 0.08), STOFFR, rot=(0, -0.4, 0))], "HarzBonbon")
fertig([cyl(0.045, 0.5, (0, 0, 0.06), HOLZ, 6, (0, pi / 2, 0)), cyl(0.06, 0.26, (0.05, 0, 0.06), HARZ, 7, (0, pi / 2, 0))], "HarzGriff")

# ================================================================ Leuchtturm (Fuss 4.6 breit, 17 m hoch)
b = [cyl(2.2, 0.7, (0, 0, 0.35), STEIND, 10, r2=2.05), cyl(2.0, 0.6, (0, 0, 1.0), STEIN, 10, r2=1.8)]
z, r = 1.3, 1.6
for i in range(7):  # Schuesse aus Rundholz, rot und weiss
    r2 = r - 0.085
    b.append(cyl(r, 1.6, (0, 0, z + 0.8), STOFFW if i % 2 else STOFFR, 12, r2=r2))
    b.append(cyl(r2 + 0.07, 0.12, (0, 0, z + 1.6), DUNK, 12))
    z += 1.6; r = r2
b += [cyl(1.75, 0.16, (0, 0, z + 0.1), HOLZ, 12), cyl(1.05, 0.5, (0, 0, z - 0.2), HOLZ, 12, r2=1.65)]
for i in range(12):
    a = i * pi / 6; b.append(cyl(0.045, 0.85, (cos(a) * 1.62, sin(a) * 1.62, z + 0.58), DUNK, 5))
b += [cyl(1.67, 0.07, (0, 0, z + 1.0), DUNK, 12), cyl(0.85, 0.45, (0, 0, z + 0.4), HOLZ, 10)]
for i in range(6):
    a = i * pi / 3 + 0.2; b.append(cyl(0.05, 1.5, (cos(a) * 0.82, sin(a) * 0.82, z + 1.35), EISEN, 6))
b += [cyl(1.15, 0.12, (0, 0, z + 2.14), DUNK, 10), cyl(1.2, 0.95, (0, 0, z + 2.65), ROT, 10, r2=0.12), ico(0.16, (0, 0, z + 3.2), MESS)]
TURM_LAMPE = z + 1.3
b += [box((0.95, 0.3, 1.75), (0, 1.62, 2.0), DUNK, 0.05), box((0.78, 0.1, 1.55), (0, 1.76, 1.98), HELL, 0.03), ico(0.05, (0.26, 1.83, 1.95), MESS), box((1.3, 0.8, 0.3), (0, 2.0, 1.05), STEIN, 0.04), box((1.3, 1.2, 0.3), (0, 2.1, 0.75), STEIN, 0.04), box((1.3, 1.6, 0.55), (0, 2.2, 0.3), STEIN, 0.04)]
for zz in (4.6, 7.8, 11.0):  # Fenster
    rr = 1.6 - 0.085 * (zz - 1.3) / 1.6
    b += [box((0.55, 0.16, 0.7), (0, rr - 0.03, zz), DUNK, 0.03), box((0.4, 0.06, 0.55), (0, rr + 0.05, zz), LEUCHT)]
# Harz-Tank mit Klappe neben der Tuer
b += fass(1.45, 1.75, 0.0, 0.42, 0.95) + [cyl(0.36, 0.03, (1.45, 1.75, 0.96), DUNK, 10), cyl(0.045, 1.2, (1.3, 1.45, 1.35), KUPF, 6)]
fertig(b, "Leuchtturm")
fertig([cyl(0.12, 1.0, (0, 0, 0), EISEN, 7), box((0.62, 0.42, 0.62), (0, 0, 0.05), MESS, 0.06), cyl(0.3, 0.1, (0, 0.25, 0.05), LEUCHT, 10, (pi / 2, 0, 0)), cyl(0.3, 0.1, (0, -0.25, 0.05), LEUCHT, 10, (pi / 2, 0, 0))], "TurmLampe")

# ================================================================ Ruhmeshalle (8.4 x 5.2)
b = [box((8.4, 5.2, 0.16), (0, 0, 0.08), STEIND, 0.03), box((8.0, 4.8, 0.16), (0, 0, 0.24), STEIN, 0.03)]
b += [box((3.0, 0.5, 0.16), (0, 2.72, 0.08), STEIN, 0.03)]
b += staemme(-3.8, 3.8, -2.2, 0.32, 11, 0.17)
b += staemme(-2.2, -0.4, -3.8, 0.32, 11, 0.17, laengs=False) + staemme(-2.2, -0.4, 3.8, 0.32, 11, 0.17, laengs=False)
for x in (-3.75, -1.9, 1.9, 3.75):  # dicke Saeulen aus Staemmen
    b += [cyl(0.24, 3.3, (x, 2.0, 1.97), BAUM, 9), cyl(0.36, 0.2, (x, 2.0, 0.42), STEIN, 9), cyl(0.34, 0.18, (x, 2.0, 3.6), MESS, 9)]
b += [box((8.2, 0.42, 0.34), (0, 2.0, 3.84), HOLZ, 0.04), box((0.36, 4.4, 0.3), (-3.8, -0.1, 3.8), HOLZ, 0.03), box((0.36, 4.4, 0.3), (3.8, -0.1, 3.8), HOLZ, 0.03), box((8.0, 0.36, 0.3), (0, -2.2, 3.8), HOLZ, 0.03)]
# Giebeldach, First von vorn nach hinten
b += bk.stell(bk.dach(5.5, [(4.5, 3.9), (2.4, 4.72), (0.0, 5.75)], ROT, DACH2[ROT], DUNK, 0.15, 0.6, seed=8), (0, 0, 0), pi / 2)
b += [giebel_vorn(0, 2.05, 4.0, 8.0, 1.45, HELL), giebel_vorn(0, -2.2, 4.0, 8.0, 1.45, HELL)] + gaube_schmuck(0, 2.13, 4.0, 8.0, 1.45, DUNK)
b += [box((8.3, 0.12, 0.12), (0, 2.24, 3.98), MESS, 0.02)]
for x in (-3.75, -1.9, 1.9, 3.75):  # Messing-Ringe und Kapitell
    b += [cyl(0.27, 0.07, (x, 2.0, z), MESS, 9) for z in (0.62, 3.3)] + [box((0.72, 0.72, 0.14), (x, 2.0, 3.72), HOLZ, 0.03)]
for x in (-2.83, 2.83):  # lange Banner zwischen den Säulen
    b += [cyl(0.04, 1.1, (x, 2.12, 3.45), MESS, 6, (0, pi / 2, 0)), box((0.86, 0.05, 1.25), (x, 2.12, 2.8), STOFFR, 0.01), box((0.86, 0.055, 0.1), (x, 2.12, 2.3), GOLD),
          box((0.5, 0.04, 0.5), (x, 2.12, 2.17), STOFFR, rot=(0, pi / 4, 0)), cyl(0.2, 0.04, (x, 2.15, 2.9), GOLD, 8, (pi / 2, 0, 0))]
for s in (-1, 1):  # Feuerschalen neben der Treppe (Licht, kein Schaden)
    b += [cyl(0.2, 0.7, (s * 1.85, 2.62, 0.35), STEIN, 8, r2=0.14), cyl(0.2, 0.2, (s * 1.85, 2.62, 0.78), MESS, 8, r2=0.36), ico(0.2, (s * 1.85, 2.62, 0.96), GLUT, 1, (1, 1, 1.3))]
b += [cyl(0.5, 0.1, (0, 2.16, 4.62), MESS, 12, (pi / 2, 0, 0)), cyl(0.4, 0.05, (0, 2.22, 4.62), DUNK, 12, (pi / 2, 0, 0))]
for s in (-1, 1):  # gekreuzte Aexte im Giebel
    b += [box((0.06, 0.05, 0.72), (0, 2.27, 4.62), HELL, rot=(0, s * 0.7, 0)), box((0.2, 0.06, 0.16), (s * 0.24 + s * 0.05, 2.27, 4.84), EISEN, rot=(0, s * 0.7, 0))]
# Sockel der Rekorde (hinten sechs), Statuen-Sockel vorn Mitte
for i in range(6):
    x = 3.0 - i * 1.2
    b += [box((0.92, 0.8, 0.1), (x, -1.45, 0.37), STEIND, 0.02), box((0.74, 0.62, 0.85), (x, -1.45, 0.84), STEIN, 0.03, taper=(0.9, 0.9)), box((0.86, 0.74, 0.08), (x, -1.45, 1.3), HELL, 0.02), box((0.62, 0.05, 0.4), (x, -1.13, 0.86), MESS, 0.02), box((1.06, 0.05, 0.74), (x, -1.99, 2.62), DUNK, 0.02), box((0.98, 0.04, 0.66), (x, -1.95, 2.62), PAP)]
b += [cyl(0.95, 0.2, (0, 0.55, 0.42), STEIND, 10), cyl(0.8, 0.5, (0, 0.55, 0.72), STEIN, 10, r2=0.72), cyl(0.82, 0.1, (0, 0.55, 1.0), MESS, 10)]
b += [box((1.0, 0.06, 0.32), (0, 1.33, 0.72), DUNK, 0.02), box((0.12, 0.7, 0.3), (0, 0.98, 0.7), STEIN)]
for i in range(8):  # roter Laeufer
    b.append(box((1.3, 0.16, 0.02), (0, 1.62 + i * 0.105, 0.33), STOFFR))
fertig(b, "Ruhmeshalle")
# goldene Statue: der Held aus holzfaeller.py (gleicher Baukasten), ganz aus Gold: hebt die Axt, die andere Faust in der Hüfte
import figur_kit as fk
def gold(n, c): return mat("GoldStatue" + n, c, 0.3, 0.35, emit=tuple(0.17 * x ** 2.2 for x in c))  # leuchtet etwas: in der Halle ist es schattig
GHELL = gold("Hell", (1.0, 0.89, 0.52)); GHEMD = gold("Hemd", (1.0, 0.76, 0.24)); GMITT = gold("Mitte", (0.95, 0.63, 0.15)); GDUNK = gold("Dunkel", (0.6, 0.33, 0.07))
MATS.update({n: GHELL for n in ("EyeWhite", "Tooth")}); MATS.update({n: GDUNK for n in ("Pupil", "Mouth", "Sole", "Leather")}); MATS.update({n: GMITT for n in ("LipsWange", "Boot")})
f = fk.Figur(0.95, schulter=0.33, brust=0.35, taille=0.26, huefte=0.26, tief=1.12, arm=1.12, bein=1.05)
fk.beine(f, GMITT, stulpe=GHELL)
fk.rumpf(f, GHEMD, GMITT, GDUNK, GHELL)
f.add("Torso", *fk.traeger(f, GDUNK)); f.add("Torso", *fk.knoepfe(f, GHELL, (0.8, 0.94, 1.08)))
fk.kopf(f, GHELL, haar=GDUNK, haarstil="muetze", bart=GDUNK, bart2=GMITT, bartstil="voll", blick="gerade", mund="keiner", kinn=1.15)
f.add("Head", *fk.muetze(GHEMD, GHELL, GHELL))
def arm(side, ellbogen, faust, zug):
    """Arm mit Ellbogen: Ärmel bis zum Umschlag, Unterarm, Faust. zug = Richtung der Finger"""
    s = Vector(f.schulter(side)); e = Vector(ellbogen); h = Vector(faust); u = e.lerp(h, 0.18)
    k = [fk.loft_pfad([(s + Vector((-side * 0.1, 0, 0.0)), 0.07, 0.08), (s, 0.118, 0.12), (s.lerp(e, 0.55), 0.108, 0.108), (e, 0.108, 0.108), (u, 0.112, 0.112)], GHEMD, 8),
         fk.loft_pfad([(e.lerp(h, 0.12), 0.126, 0.126), (e.lerp(h, 0.3), 0.122, 0.122)], GHELL, 8),
         fk.loft_pfad([(e, 0.08, 0.08), (e.lerp(h, 0.5), 0.1, 0.1), (h, 0.075, 0.075)], GHELL, 8), fk.kugel(h, 0.135, GHELL, 1.0, 1.0, 1.1)]
    q = Vector(zug).normalized() * 0.1
    return k + [fk.kugel(h + q + Vector((0, 0, z)), 0.06, GHELL) for z in (-0.045, 0.045)]
f.add("Torso", *arm(1, (0.71, 0.05, 0.98), (0.7, 0.2, 1.36), (-0.6, 0.8, 0)), *arm(-1, (-0.75, -0.06, 0.9), (-0.42, 0.13, 0.68), (0.6, 0.8, 0)))
# Axt: Stiel durch die rechte Faust, Blatt neben dem Kopf nach außen
kopf_ = [(-0.1, 0.1), (0.1, 0.08), (0.3, 0.22), (0.36, 0.05), (0.34, -0.14), (0.26, -0.25), (0.1, -0.09), (-0.1, -0.1)]
axt = [fk.loft_pfad([(Vector((0, 0.02, -0.38)), 0.055, 0.045), (Vector((0, 0, -0.22)), 0.042, 0.036), (Vector((0, 0, 0.55)), 0.036, 0.032)], GDUNK, 6),
       prism(kopf_, 0.11, (0, 0, 0.42), GMITT, plane='XZ'), prism([(0.29, 0.21), (0.3, 0.22), (0.4, 0.05), (0.37, -0.15), (0.26, -0.25), (0.31, -0.02)], 0.06, (0, 0, 0.42), GHELL, plane='XZ')]
for o in axt: o.matrix_world = Matrix.Translation((0.7, 0.2, 1.36)) @ Matrix.Rotation(0.2, 4, 'Y') @ Matrix.Scale(1.3, 4) @ o.matrix_world
f.add("Torso", *axt)
f.fertig(einzeln="fig")
g = [bpy.context.active_object]
g[0].location.z += 0.05
g += [cyl(0.6, 0.06, (0, 0.03, 0.03), GMITT, 12, r2=0.56)]
fertig(g, "RuhmStatue")
def baumstueck(x, h, r=0.09):
    return [cyl(r, h, (x, 0, h / 2), BAUM, 7), cyl(r * 0.98, 0.02, (x, 0, h + 0.01), STIRN, 7)]
fertig([box((0.05, 0.05, 0.62), (0, 0, 0.33), HOLZ, rot=(0, 0.4, 0)), box((0.26, 0.05, 0.18), (0.2, 0, 0.56), GOLD, 0.01, rot=(0, 0.4, 0)), box((0.05, 0.05, 0.62), (0, 0.04, 0.33), HOLZ, rot=(0, -0.4, 0)), box((0.26, 0.05, 0.18), (-0.2, 0.04, 0.56), GOLD, 0.01, rot=(0, -0.4, 0))], "Ruhm_combo")
fertig([cyl(0.07, 0.5, (-0.24 + i * 0.15, 0, 0.24 - i * 0.025), BAUM, 7, (0, 0.15 + i * 0.27, 0)) for i in range(4)] + [cyl(0.05, 0.02, (0.3, 0, 0.02), GOLD, 6)], "Ruhm_domino")
fertig([cyl(0.13, 0.045, (0.13 * cos(i * 2.1) * (i < 9), 0.12 * sin(i * 2.1) * (i < 9), 0.03 + (i // 3) * 0.05 if i < 9 else 0.18 + (i - 9) * 0.05), GOLD, 9) for i in range(13)], "Ruhm_verkauf")
fertig([cyl(0.07, 0.3, (0, 0, 0.15), BAUM, 7), cyl(0.27, 0.26, (0, 0, 0.36), LAUB, 7, r2=0.1), cyl(0.21, 0.24, (0, 0, 0.53), LAUB, 7, r2=0.06), cyl(0.14, 0.22, (0, 0, 0.7), LAUB, 7, r2=0.0), ico(0.05, (0, 0, 0.83), GOLD)], "Ruhm_gross")
fertig([cyl(0.22, 0.24, (0, 0, 0.12), BAUM, 9), cyl(0.21, 0.02, (0, 0, 0.25), STIRN, 9), box((0.04, 0.04, 0.5), (0.1, 0, 0.42), HOLZ, rot=(0, 0.6, 0)), box((0.2, 0.05, 0.16), (0.0, 0, 0.29), GOLD, 0.01, rot=(0, 0.6, 0))], "Ruhm_baeume")
fertig([cyl(0.09, 0.56, (x, 0, zz), BAUM, 7, (pi / 2, 0, 0)) for x, zz in ((-0.18, 0.09), (0, 0.09), (0.18, 0.09), (-0.09, 0.25), (0.09, 0.25), (0, 0.41))] + [cyl(0.085, 0.58, (x, 0, zz), STIRN, 7, (pi / 2, 0, 0)) for x, zz in ((-0.18, 0.09), (0, 0.09), (0.18, 0.09), (-0.09, 0.25), (0.09, 0.25), (0, 0.41))], "Ruhm_holz")

# ================================================================ Polaroid: Waescheklammer und Laempchen fuer die Foto-Wand
fertig([box((0.035, 0.03, 0.1), (0, 0, 0), HELL), box((0.05, 0.035, 0.015), (0, 0, 0.015), EISEN)], "Klammer")
fertig([cyl(0.02, 0.04, (0, 0, 0.0), DUNK, 6), ico(0.04, (0, 0, -0.04), LEUCHT, 1, (1, 1, 1.3))], "Laempchen")

import os as _o
if _o.environ.get("VORSCHAU"):
    for n in ("Papiermuehle", "Ruhmeshalle", "RuhmStatue", "Badehaus", "Zeitung", "Harzkueche"):
        w = [o for o in P if o.name.lower().startswith(n.lower())][:1]
        if w: render_icon(_o.environ["VORSCHAU"] + "/%s.png" % n, w, 420, cam_dir=(0.7, 1.6, 0.55))
export(os.path.join(D, "..", "models", "orte7.glb"), P)
print("LAMPE", TURM_LAMPE, "Dreiecke", sum(len(o.data.loop_triangles) or len(o.data.polygons) for o in P))
