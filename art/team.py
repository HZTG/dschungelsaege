# Freundes-Platz (Update 161): Wippe, Überraschungs-Kiste, Barbier, Zettel-Brett, Erinnerungsbuch, Schnitzbank, Stativ,
# hoher Beutel, Vögel, Pfeife, Schlafmatte, Paddel, Pfeil, Sägemehl, Griff-Muster.
# Blick nach +Y (Blender) = Vorderseite. Bewegliche Teile sind eigene Objekte, ihr Ursprung ist der Drehpunkt.
import sys, os
from math import pi, sin, cos
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
HOLZ = mat("WoodMid", (0.62, 0.41, 0.23)); HELL = mat("WoodLight", (0.82, 0.62, 0.38)); DUNK = mat("WoodDark", (0.38, 0.24, 0.13))
RINDE = mat("BarkLog", (0.47, 0.3, 0.17)); STIRN = mat("StirnholzEnd", (0.88, 0.7, 0.44)); STIEL = mat("StielHell", (0.72, 0.5, 0.28))
EISEN = mat("MetalIron", (0.36, 0.38, 0.42), 0.6, 0.5); MESS = mat("BrassGold", (0.9, 0.68, 0.25), 0.7, 0.35)
ROT = mat("ClothRed", (0.8, 0.2, 0.15)); WEISS = mat("ClothWhite", (0.96, 0.93, 0.85)); BLAU = mat("ClothBlue", (0.22, 0.45, 0.72)); GELB = mat("ClothYellow", (0.96, 0.74, 0.2)); GRUEN = mat("ClothGreen", (0.3, 0.55, 0.25))
LEDER = mat("LederRot", (0.6, 0.2, 0.14)); LEDERB = mat("LederBraun", (0.45, 0.27, 0.15)); STEIN = mat("StoneGrey", (0.58, 0.57, 0.54))
PAP = mat("PaperCream", (0.96, 0.92, 0.78)); TINT = mat("BlackInk", (0.15, 0.12, 0.1)); GLAS = mat("GlasSpiegel", (0.72, 0.88, 0.95)); STROH = mat("StrohMatte", (0.88, 0.73, 0.4))
FELL = mat("FellBraun", (0.5, 0.31, 0.18)); GES = mat("HautAffe", (0.9, 0.7, 0.5)); AUGEW = mat("EyeWhite", (1, 1, 1)); PUP = mat("Pupil", (0.05, 0.04, 0.04)); MUND = mat("Mouth", (0.45, 0.1, 0.1))
LAMPE = mat("LampGlowRed", (1.0, 0.2, 0.12), emit=(1.0, 0.1, 0.05)); SPAN = mat("SpanErde", (0.95, 0.79, 0.5)); FEDER = mat("FederBlau", (0.2, 0.42, 0.75)); FEDERH = mat("FederHell", (0.95, 0.9, 0.8)); SCHN = mat("SchnabelEye", (1.0, 0.6, 0.12))
P = []
Q = (0, pi / 2, 0)   # liegend entlang x
V = (pi / 2, 0, 0)   # liegend entlang y

def fertig(objs, name, origin=(0, 0, 0)):
    P.append(join(objs, name, origin))

def stange(a, b, r, m, n=7, r2=None):
    """Rundholz von Punkt a nach b"""
    a, b = Vector(a), Vector(b); d = b - a
    e = d.to_track_quat('Z', 'Y').to_euler()
    return cyl(r, d.length, tuple((a + b) / 2), m, n, tuple(e), r2=r2)

# ---------------------------------------------------------------- Wippe: ein dicker Stamm über einem Bock (Ursprung = Achse)
o = [cyl(0.2, 4.6, (0, 0, 0), RINDE, 9, Q), cyl(0.185, 4.66, (0, 0, 0), STIRN, 9, Q)]
for s in (-1, 1):
    o += [box((0.62, 0.46, 0.1), (s * 1.95, 0, 0.2), HELL, 0.03), box((0.5, 0.38, 0.05), (s * 1.95, 0, 0.27), ROT if s < 0 else BLAU, 0.02)]
    o += [stange((s * 1.42, -0.0, 0.1), (s * 1.46, 0, 0.72), 0.045, DUNK), cyl(0.045, 0.62, (s * 1.46, 0, 0.72), HOLZ, 7, V)]
    o += [cyl(0.215, 0.07, (s * 0.5, 0, 0), EISEN, 9, Q)]
o += [cyl(0.05, 0.12, (0.9, 0.17, 0.12), RINDE, 6, (0.9, 0, 0)), cyl(0.06, 0.12, (-1.0, -0.17, 0.1), RINDE, 6, (-0.9, 0, 0))]
fertig(o, "Wippe")
o = []
for s in (-1, 1):  # Bock: zwei A-Rahmen, der Stamm liegt dazwischen
    o += [stange((s * 0.34, -0.55, 0.0), (s * 0.34, 0.06, 0.86), 0.085, DUNK), stange((s * 0.34, 0.55, 0.0), (s * 0.34, -0.06, 0.86), 0.085, DUNK)]
    o += [box((0.12, 0.78, 0.1), (s * 0.34, 0, 0.3), HOLZ, 0.02)]
o += [cyl(0.05, 0.9, (0, 0, 0.62), EISEN, 8, Q)]
fertig(o, "WippeBock")

# ---------------------------------------------------------------- Überraschungs-Kiste
o = [box((1.0, 0.8, 0.62), (0, 0, 0.37), ROT, 0.03), box((1.08, 0.88, 0.1), (0, 0, 0.07), DUNK, 0.02), box((1.06, 0.86, 0.08), (0, 0, 0.66), GELB, 0.02)]
for x in (-0.5, 0.5):
    for y in (-0.4, 0.4): o.append(box((0.11, 0.11, 0.6), (x, y, 0.37), GELB, 0.02))
for x in (-0.24, 0.0, 0.24): o.append(box((0.13, 0.03, 0.13), (x, 0.41, 0.38), WEISS if x else BLAU, 0.01, rot=(0, pi / 4, 0)))
fertig(o, "Kiste")
fertig([box((1.1, 0.9, 0.12), (0, 0.44, 0.05), ROT, 0.03), box((1.14, 0.12, 0.05), (0, 0.44, 0.13), GELB, 0.01), box((0.12, 0.94, 0.05), (0, 0.44, 0.13), GELB, 0.01), box((0.16, 0.08, 0.2), (0, 0.9, 0.0), MESS, 0.02)], "KisteDeckel")
fertig([cyl(0.035, 0.18, (0.09, 0, 0), EISEN, 7, Q), box((0.05, 0.06, 0.26), (0.18, 0, 0.1), EISEN, 0.01), cyl(0.05, 0.16, (0.26, 0, 0.22), HELL, 8, Q)], "KisteKurbel")
o = []
for i in range(9):  # Spiralfeder
    a, b = i * 1.5, (i + 1) * 1.5
    o.append(stange((cos(a) * 0.17, sin(a) * 0.17, i * 0.09), (cos(b) * 0.17, sin(b) * 0.17, (i + 1) * 0.09), 0.026, EISEN, 5))
z = 1.08
o += [ico(0.3, (0, 0, z), FELL, 2), ico(0.21, (0, 0.17, z - 0.05), GES, 2, (1.0, 0.7, 0.85)), ico(0.1, (-0.31, 0, z + 0.03), GES, 1), ico(0.1, (0.31, 0, z + 0.03), GES, 1)]
for s in (-1, 1): o += [ico(0.075, (s * 0.1, 0.27, z + 0.08), AUGEW, 1), ico(0.036, (s * 0.09, 0.335, z + 0.08), PUP, 1)]
o += [box((0.22, 0.05, 0.09), (0, 0.32, z - 0.11), MUND, 0.02), box((0.16, 0.02, 0.03), (0, 0.35, z - 0.085), AUGEW), cyl(0.24, 0.06, (0, 0, z + 0.24), GELB, 9), cyl(0.17, 0.42, (0, 0, z + 0.44), BLAU, 8, r2=0.02), ico(0.06, (0, 0, z + 0.67), ROT, 1)]
fertig(o, "KisteAffe")

# ---------------------------------------------------------------- Barbier: Stuhl und Spiegel
o = [cyl(0.42, 0.1, (0, 0, 0.05), DUNK, 10), cyl(0.09, 0.4, (0, 0, 0.28), EISEN, 8), box((0.74, 0.7, 0.14), (0, 0, 0.5), LEDER, 0.05), box((0.74, 0.14, 0.8), (0, -0.36, 0.95), LEDER, 0.05, rot=(0.14, 0, 0)), box((0.4, 0.14, 0.22), (0, -0.45, 1.45), LEDER, 0.05, rot=(0.14, 0, 0))]
for s in (-1, 1): o += [box((0.1, 0.62, 0.08), (s * 0.42, 0.0, 0.8), HELL, 0.02), box((0.08, 0.08, 0.3), (s * 0.42, 0.24, 0.65), MESS, 0.01), box((0.08, 0.08, 0.3), (s * 0.42, -0.24, 0.65), MESS, 0.01)]
o += [box((0.5, 0.26, 0.06), (0, 0.5, 0.2), HOLZ, 0.02), box((0.08, 0.3, 0.06), (0, 0.32, 0.22), EISEN, 0.01)]
fertig(o, "BarbierStuhl")
o = [box((0.16, 0.16, 2.1), (-0.62, 0, 1.05), DUNK, 0.03), box((0.16, 0.16, 2.1), (0.62, 0, 1.05), DUNK, 0.03), box((1.1, 0.08, 1.05), (0, 0, 1.45), HELL, 0.03), box((0.92, 0.03, 0.88), (0, 0.055, 1.45), GLAS), box((1.44, 0.34, 0.08), (0, 0.12, 0.82), HOLZ, 0.02)]
o += [cyl(0.07, 0.62, (0.62, 0.17, 1.6), WEISS, 9), cyl(0.09, 0.06, (0.62, 0.17, 1.93), MESS, 9), cyl(0.09, 0.06, (0.62, 0.17, 1.27), MESS, 9)]
for i, c in enumerate((ROT, BLAU, ROT, BLAU)): o.append(cyl(0.075, 0.07, (0.62, 0.17, 1.38 + i * 0.145), c, 9, (0.35, 0, 0)))
o += [cyl(0.07, 0.12, (-0.36, 0.16, 0.92), WEISS, 8), stange((-0.36, 0.16, 0.95), (-0.28, 0.18, 1.14), 0.025, HELL), ico(0.05, (-0.27, 0.18, 1.15), FEDERH, 1), box((0.2, 0.05, 0.03), (0.05, 0.18, 0.88), EISEN, 0.01, rot=(0, 0, 0.4)), box((0.14, 0.05, 0.05), (0.2, 0.24, 0.88), DUNK, 0.01, rot=(0, 0, 0.4)), box((0.24, 0.16, 0.05), (-0.08, 0.14, 0.88), BLAU, 0.01)]
fertig(o, "BarbierSpiegel")

# ---------------------------------------------------------------- Zettel-Brett mit Dach, Papier, Stift
o = [cyl(0.11, 2.5, (-1.35, 0, 1.25), RINDE, 7), cyl(0.11, 2.5, (1.35, 0, 1.25), RINDE, 7), box((2.5, 0.09, 1.35), (0, 0, 1.45), HELL, 0.03)]
for z in (0.8, 2.1): o.append(box((2.66, 0.14, 0.12), (0, 0.01, z), DUNK, 0.02))
for z in (1.16, 1.62): o.append(box((2.5, 0.1, 0.03), (0, 0.0, z), HOLZ))
for s in (-1, 1): o.append(box((3.1, 0.5, 0.07), (0, s * 0.2, 2.6), ROT if s > 0 else LEDER, 0.02, rot=(-s * 0.55, 0, 0)))
o += [cyl(0.06, 3.14, (0, 0, 2.73), DUNK, 7, Q), box((1.9, 0.07, 0.34), (0, 0.26, 2.3), DUNK, 0.03), box((1.8, 0.03, 0.25), (0, 0.3, 2.3), HELL, 0.01)]
fertig(o, "ZettelBrett")
fertig([box((0.5, 0.012, 0.52), (0, 0, -0.2), PAP), ico(0.035, (0, 0.03, 0.02), ROT, 1)] + [box((0.36 - 0.1 * (k == 3), 0.004, 0.022), (-0.05 * (k == 3), 0.008, -0.1 - k * 0.085), TINT) for k in range(4)], "Zettel")
fertig([box((0.44, 0.012, 0.2), (0, 0.014, -0.2), GRUEN, rot=(0, -0.5, 0))], "ZettelFertig")

# ---------------------------------------------------------------- Pult mit dem Erinnerungsbuch
o = [cyl(0.26, 0.12, (0, 0, 0.06), DUNK, 8), cyl(0.09, 0.85, (0, 0, 0.5), RINDE, 7), box((0.9, 0.6, 0.07), (0, 0.02, 1.0), HOLZ, 0.02, rot=(-0.45, 0, 0)), box((0.9, 0.06, 0.12), (0, 0.3, 0.9), DUNK, 0.01, rot=(-0.45, 0, 0))]
o += [box((0.72, 0.46, 0.05), (0, 0.0, 1.065), BLAU, 0.01, rot=(-0.45, 0, 0))]
for s in (-1, 1): o += [box((0.32, 0.42, 0.06), (s * 0.165, -0.0, 1.105), PAP, 0.01, rot=(-0.45, 0, s * 0.02)), box((0.2, 0.15, 0.01), (s * 0.165, -0.06, 1.165), (GELB if s < 0 else GRUEN), rot=(-0.45, 0, 0))]
o += [box((0.05, 0.5, 0.012), (0.03, 0.08, 1.115), ROT, rot=(-0.45, 0, 0))]
fertig(o, "BuchPult")

# ---------------------------------------------------------------- Schnitzbank mit Stiel im Schraubstock
o = [box((1.5, 0.55, 0.1), (0, 0, 0.78), HOLZ, 0.02)]
for x in (-0.62, 0.62):
    for y in (-0.18, 0.18): o.append(stange((x * 1.05, y * 1.3, 0), (x, y, 0.75), 0.05, DUNK))
o += [box((0.22, 0.26, 0.2), (-0.38, 0, 0.92), EISEN, 0.02), box((0.22, 0.26, 0.2), (0.3, 0, 0.92), EISEN, 0.02), cyl(0.028, 0.34, (-0.38, 0.24, 0.92), EISEN, 6, V), cyl(0.05, 1.15, (0, 0, 1.03), STIEL, 9, Q)]
for i in range(5): o.append(cyl(0.056, 0.035, (-0.2 + i * 0.09, 0, 1.03), DUNK if i % 2 else ROT, 9, Q))
o += [box((0.24, 0.035, 0.012), (0.6, 0.16, 0.84), EISEN, 0.0, rot=(0, 0, 0.6)), box((0.13, 0.05, 0.04), (0.47, 0.07, 0.85), LEDERB, 0.01, rot=(0, 0, 0.6)), cyl(0.22, 0.1, (0.1, 0.2, 0.05), SPAN, 8, r2=0.05), cyl(0.15, 0.07, (-0.35, 0.12, 0.035), SPAN, 7, r2=0.03)]
fertig(o, "Schnitzbank")

# ---------------------------------------------------------------- Stativ mit alter Kamera (Linse nach +Y), Lämpchen extra
o = [stange((0, 0, 1.12), (sin(a) * 0.5, cos(a) * 0.5, 0), 0.04, HELL) for a in (0, 2 * pi / 3, 4 * pi / 3)] + [cyl(0.1, 0.1, (0, 0, 1.15), MESS, 8), box((0.46, 0.34, 0.4), (0, -0.06, 1.42), DUNK, 0.03), box((0.5, 0.05, 0.44), (0, -0.25, 1.42), HELL, 0.01), box((0.5, 0.05, 0.44), (0, 0.12, 1.42), HELL, 0.01)]
o += [cyl(0.14, 0.18, (0, 0.23, 1.42), MESS, 10, V), cyl(0.11, 0.02, (0, 0.325, 1.42), GLAS, 10, V), box((0.12, 0.16, 0.1), (-0.12, -0.05, 1.67), LEDERB, 0.02), cyl(0.12, 0.05, (0.16, -0.02, 1.66), MESS, 8)]
o += [box((0.56, 0.06, 0.5), (0, -0.31, 1.36), TINT, 0.02, rot=(0.12, 0, 0)), box((0.56, 0.36, 0.03), (0, -0.14, 1.645), TINT, 0.01)]
fertig(o, "Stativ")
fertig([ico(0.055, (0, 0, 0), LAMPE, 1)], "StativLampe")

# ---------------------------------------------------------------- hoher Pfahl mit Beutel: nur von den Schultern aus zu erreichen
o = [stange((0, 0, 0), (0.1, 0, 2.4), 0.17, RINDE, 8, 0.14), stange((0.1, 0, 2.35), (0.02, 0, 4.7), 0.14, RINDE, 8, 0.1), stange((0.03, 0, 4.45), (0.03, 1.1, 4.62), 0.075, RINDE, 7), stange((0.05, 0, 3.75), (0.03, 0.62, 4.5), 0.05, DUNK, 6)]
o += [cyl(0.34, 0.16, (0, 0, 0.08), STEIN, 7), cyl(0.27, 0.14, (0.02, 0, 0.22), STEIN, 7), cyl(0.155, 0.06, (0.1, 0, 2.38), WEISS, 8), box((0.36, 0.05, 0.3), (0.08, 0.2, 1.55), HELL, 0.02), box((0.05, 0.03, 0.2), (0.08, 0.235, 1.53), ROT), box((0.14, 0.03, 0.045), (0.05, 0.24, 1.6), ROT, rot=(0, -0.7, 0)), box((0.14, 0.03, 0.045), (0.11, 0.24, 1.6), ROT, rot=(0, 0.7, 0))]
fertig(o, "HochPfahl")
fertig([cyl(0.02, 0.34, (0, 0, -0.17), WEISS, 5), cyl(0.07, 0.1, (0, 0, -0.36), ROT, 7), cyl(0.05, 0.16, (0, 0, -0.47), LEDERB, 8, r2=0.1), ico(0.25, (0, 0, -0.7), LEDERB, 2, (1, 1, 1.0)), box((0.15, 0.04, 0.15), (0, 0.22, -0.7), GELB, 0.01, rot=(0, pi / 4, 0))], "Beutel")

# ---------------------------------------------------------------- Vogel (Pfiff scheucht ihn auf)
fertig([ico(0.16, (0, 0, 0), FEDER, 1, (0.75, 1.5, 0.75)), ico(0.1, (0, 0.24, 0.05), FEDER, 1), cyl(0.035, 0.12, (0, 0.36, 0.04), SCHN, 5, (-pi / 2, 0, 0), r2=0.0), box((0.14, 0.24, 0.03), (0, -0.3, 0.02), FEDER, rot=(0.2, 0, 0)), ico(0.1, (0, 0.03, -0.06), FEDERH, 1, (0.8, 1.4, 0.7))], "Vogel")
fertig([prism([(0, 0.13), (0.24, 0.1), (0.52, -0.1), (0.24, -0.1), (0, -0.12)], 0.03, m=FEDER, plane='XY')], "VogelFluegel")
# ---------------------------------------------------------------- Pfeife, Paddel, Matte, Kissen, Pfeil, Sägemehl, Klecks
fertig([cyl(0.05, 0.2, (0, 0.06, 0), HELL, 8, V), cyl(0.06, 0.09, (0, 0.18, 0), DUNK, 8, V), box((0.05, 0.05, 0.03), (0, 0.06, 0.045), DUNK)], "Pfeife")
fertig([cyl(0.035, 1.5, (0, 0, 0.1), STIEL, 7), cyl(0.05, 0.16, (0, 0, 0.88), DUNK, 7, Q), box((0.26, 0.05, 0.5), (0, 0, -0.85), HELL, 0.03, taper=(0.55, 1)), box((0.27, 0.055, 0.07), (0, 0, -0.98), ROT, 0.01)], "Paddel")
fertig([box((0.8, 1.7, 0.1), (0, 0, 0.05), STROH, 0.03), box((0.74, 1.1, 0.07), (0, -0.24, 0.12), ROT, 0.03), box((0.76, 0.16, 0.08), (0, 0.3, 0.13), WEISS, 0.03), box((0.56, 0.34, 0.14), (0, 0.62, 0.16), WEISS, 0.05)], "Schlafmatte")
fertig([box((0.3, 0.12, 0.7), (0, 0, 0.75), GELB, 0.03), cyl(0.42, 0.12, (0, 0, 0.0), GELB, 3), prism([(-0.42, 0.48), (0.42, 0.48), (0, 0)], 0.14, m=GELB, plane='XZ', bevel=0.02), box((0.33, 0.15, 0.1), (0, 0, 1.0), ROT, 0.02)][0:1] + [], "PfeilTeil")
P.pop(); 
for ob in list(bpy.context.scene.objects):
    if ob.name not in [q.name for q in P]: bpy.data.objects.remove(ob)
fertig([box((0.24, 0.12, 0.62), (0, 0, 0.72), GELB, 0.03), prism([(-0.4, 0.46), (0.4, 0.46), (0, 0)], 0.14, m=GELB, plane='XZ', bevel=0.02), box((0.27, 0.15, 0.1), (0, 0, 0.94), ROT, 0.02)], "Pfeil")
fertig([ico(0.1, (0, 0, 0.02), SPAN, 1, (1.3, 1.0, 0.55)), ico(0.06, (0.1, 0.05, 0.02), SPAN, 1, (1, 1, 0.6)), box((0.07, 0.03, 0.01), (-0.09, 0.05, 0.06), HELL, rot=(0.3, 0.4, 0.8)), box((0.07, 0.03, 0.01), (0.03, -0.07, 0.07), HELL, rot=(-0.3, 0.2, 2.1))], "Saegemehl")
fertig([ico(0.14, (0, 0, 0), GELB, 1, (1.2, 0.3, 1)), ico(0.07, (0.16, 0, 0.08), GELB, 1, (1, 0.35, 1)), ico(0.06, (-0.15, 0, -0.1), GELB, 1, (1, 0.35, 1.2)), ico(0.05, (0.04, 0, -0.18), GELB, 1, (0.8, 0.35, 1.6))], "Klecks")

# ---------------------------------------------------------------- Griff-Muster, über den Axtstiel gesteckt (Stiel entlang z, Griff bei 0, Kopf bei 0.75)
R = 0.052
def ring(z, h, m, r=R, rot=(0, 0, 0)): return cyl(r, h, (0, 0, z), m, 9, rot)
fertig([ring(0.16 + i * 0.075, 0.03, m) for i, m in enumerate((ROT, WEISS, ROT, WEISS, ROT))], "Griff0")
fertig([ring(0.15 + i * 0.06, 0.028, GELB, R, (0.5, 0, i * 1.0)) for i in range(6)], "Griff1")
o = []
for i in range(16):
    a = i * 0.75; o.append(ico(0.02, (cos(a) * 0.045, sin(a) * 0.045, 0.13 + i * 0.022), BLAU, 1))
fertig(o + [ring(0.11, 0.025, WEISS), ring(0.49, 0.025, WEISS)], "Griff2")
o = []
for i in range(5):
    for k in range(4):
        a = k * pi / 2; o.append(box((0.035, 0.035, 0.035), (cos(a) * 0.043, sin(a) * 0.043, 0.16 + i * 0.07), GRUEN, rot=(0.78, 0.78 * (k % 2), a)))
fertig(o + [ring(0.12, 0.022, DUNK), ring(0.48, 0.022, DUNK)], "Griff3")
o = [ring(0.18, 0.12, LEDERB, 0.056), ring(0.42, 0.05, MESS, 0.056)]
o += [box((0.012, 0.02, 0.2), (0.05, 0, 0.36), ROT, rot=(0.0, 0.25, 0)), ico(0.045, (0.09, 0, 0.24), FEDERH, 1, (0.5, 0.35, 1.8)), ico(0.045, (0.1, 0.05, 0.27), FEDER, 1, (0.5, 0.35, 1.8))]
fertig(o, "Griff4")
fertig([ring(0.15 + i * 0.05, 0.02, MESS, 0.05 + 0.006 * (i % 2)) for i in range(7)] + [ico(0.028, (0, 0.055, 0.3), ROT, 1)], "Griff5")

if os.environ.get("VORSCHAU"):
    for ob in P: render_icon(os.environ["VORSCHAU"] + "/%s.png" % ob.name, [ob], 200, cam_dir=(0.7, 1.6, 0.55))
export(os.path.join(D, "..", "models", "team.glb"), P)
print("FERTIG", len(P), sum(len(ob.data.polygons) for ob in P))
