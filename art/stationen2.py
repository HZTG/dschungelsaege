# Update 89 "Stationen neu" (Adrian: "Schmiede schöner machen und das Dach ist schief, vielleicht alle Stationen schöner"):
# neue, detailreiche Camp-Stationen. Ursprung = Stationspunkt, Front = Blender +Y (im Spiel -Z), z oben.
# Daecher entstehen mit dach() exakt von der Traufe zum First, damit nichts mehr schief sitzt.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
WL = mat("WoodLight", (0.76, 0.54, 0.32)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WD = mat("WoodDark", (0.36, 0.22, 0.11))
PUTZ = mat("Putz", (0.9, 0.83, 0.68)); STONE = mat("Stone", (0.6, 0.6, 0.62)); STONED = mat("StoneDark", (0.42, 0.42, 0.46))
BRICK = mat("Ziegel", (0.62, 0.3, 0.2)); SLATE = mat("Slate", (0.34, 0.37, 0.48)); SLATE2 = mat("SlateDark", (0.26, 0.28, 0.38))
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); METAL = mat("Metal", (0.55, 0.57, 0.6), 0.8, 0.3)
GLUT = mat("Glut", (1.0, 0.38, 0.06), 0.0, 0.5, emit=(0.42, 0.11, 0.01)); SOOT = mat("Soot", (0.1, 0.09, 0.09))
LEDER = mat("Leder", (0.45, 0.25, 0.13)); WATER = mat("Water", (0.2, 0.45, 0.6)); WIN = mat("Window", (0.95, 0.75, 0.35), 0.0, 0.5, emit=(0.5, 0.32, 0.1))
LOGEND = mat("LogEnd", (0.85, 0.68, 0.42))
out = {}


def dach(x0, x1, y0, y1, z_traufe, z_first, m1, m2, dick=0.2, reihen=4):
    """Satteldach entlang Y: First in der Mitte von x0..x1. Jede Seite aus ueberlappenden Schindel-Reihen."""
    r = []
    xm = (x0 + x1) / 2
    h = z_first - z_traufe
    for s in (-1, 1):
        ex = x1 if s > 0 else x0
        run = abs(ex - xm)
        ang = math.atan2(h, run)
        ln = math.hypot(run, h)
        nx, nz = s * math.sin(ang), math.cos(ang)  # Normale nach aussen oben
        for k in range(reihen):
            t0 = k / reihen
            t1 = min(1.0, (k + 1) / reihen + 0.06)
            tc = (t0 + t1) / 2
            cx = ex + (xm - ex) * tc
            cz = z_traufe + h * tc
            lift = dick * (0.5 + 0.4 * (k % 2))
            r.append(box((ln * (t1 - t0), y1 - y0, dick), (cx + nx * lift, (y0 + y1) / 2, cz + nz * lift),
                         m1 if k % 2 == 0 else m2, 0.02, rot=(0, s * ang, 0)))
    r.append(box((0.32, y1 - y0 + 0.16, 0.32), (xm, (y0 + y1) / 2, z_first + 0.22), WD, 0.03))  # Firstbalken
    return r


def giebel(x0, x1, y, z0, z1, m):
    return prism([(x0, z0), (x1, z0), ((x0 + x1) / 2, z1)], 0.16, (0, y, 0), m, plane='XZ')


def fachwerk(x0, x1, y, z0, z1, along='x'):
    """Wand mit Putzfeldern und dunklen Balken (Rahmen, Stiele, Streben). along='y': Wand bei x=y, entlang Y."""
    L = x1 - x0
    H = z1 - z0
    r = []
    off = 0.11 if y >= 0 else -0.11
    def b(sz, a, z, rot=0.0):  # a = Position entlang der Wand
        if along == 'x':
            return box(sz, (a, y + off, z), WD, 0.015, rot=(0, rot, 0))
        return box((sz[1], sz[0], sz[2]), (y + off, a, z), WD, 0.015, rot=(rot, 0, 0))
    if along == 'x':
        r.append(box((L, 0.18, H), ((x0 + x1) / 2, y, z0 + H / 2), PUTZ))
    else:
        r.append(box((0.18, L, H), (y, (x0 + x1) / 2, z0 + H / 2), PUTZ))
    for z in (z0 + 0.08, z1 - 0.08):
        r.append(b((L, 0.12, 0.16), (x0 + x1) / 2, z))
    n = max(2, int(L / 1.3))
    for i in range(n + 1):
        a = x0 + L * i / n
        r.append(b((0.16, 0.12, H), a, z0 + H / 2))
        if i < n and i % 2 == 0:
            ang = math.atan2(H, L / n)
            r.append(b((math.hypot(H, L / n) - 0.1, 0.1, 0.13), a + L / n / 2, z0 + H / 2, -ang if along == 'x' else ang))
    return r


# ================================================================ Schmiede (Update 149, Adrian: "die Schmiede erkennt man kaum")
# Dunkler Basalt, geschwungenes Kupferrot-Dach, glühendes Feuertor nach vorn, dicker Schlot mit Glutschlitzen, Riesen-Amboss auf dem Vordach.
# Haus x -4.1..1.7, y -2.6..2.6; offene Esse unter Vordach bei x 2.8 (Glut im Spiel bei Blender (2.8, 0.75, 0.9)); Amboss (1.5, -2.5)
import bau_kit as bk
BASALT = mat("BasaltStein", (0.3, 0.31, 0.38)); BASALT2 = mat("BasaltSteinHell", (0.43, 0.44, 0.52))
ROT = mat("SchmiedeDach", (0.8, 0.27, 0.13)); ROT2 = mat("SchmiedeDachDunkel", (0.6, 0.17, 0.09)); KUPFER = mat("Kupfer", (0.86, 0.5, 0.26), 0.6, 0.35)
s = [box((8.8, 6.6, 0.3), (-0.2, 0, 0.15), STONED, 0.04)]
random.seed(4)
for i in range(18):  # Pflastersteine
    s.append(box((random.uniform(0.6, 1.0), random.uniform(0.5, 0.8), 0.06), (random.uniform(-4.2, 3.9), random.uniform(-3.0, 3.0), 0.31), STONE, 0.02))
# Wände: hinten und an den Seiten Basalt mit einzelnen vorstehenden Steinen, vorn das Feuertor
TX, TR = -1.2, 1.25   # Tor: Mitte und Radius
def stein_wand(x, y, w, d, h):
    r = [box((w, d, h), (x, y, 0.3 + h / 2), BASALT, 0.05)]
    for k in range(int(max(w, d) * h * 0.9)):
        z = random.uniform(0.6, 0.1 + h)
        for v in (-1, 1):
            if w > d:
                r.append(box((random.uniform(0.4, 0.75), 0.08, 0.28), (x + random.uniform(-0.45, 0.45) * w, y + v * d / 2, z), BASALT2, 0.03))
            else:
                r.append(box((0.08, random.uniform(0.4, 0.75), 0.28), (x + v * w / 2, y + random.uniform(-0.45, 0.45) * d, z), BASALT2, 0.03))
    return r
s += stein_wand(-1.2, -2.45, 5.8, 0.35, 3.4) + stein_wand(-3.95, 0, 0.35, 5.2, 3.4) + stein_wand(1.55, 0, 0.35, 5.2, 3.4)
s += stein_wand(-3.35, 2.45, 1.55, 0.35, 3.4) + stein_wand(0.95, 2.45, 1.55, 0.35, 3.4)
bogen = [(TX + math.cos(w) * TR, 2.0 + math.sin(w) * TR) for w in [math.pi * i / 10 for i in range(11)]]
for i in range(10):  # Wand über dem Bogen, Stück für Stück
    (xa, za), (xb, zb) = bogen[i], bogen[i + 1]
    s.append(prism([(xb, zb), (xa, za), (xa, 3.7), (xb, 3.7)], 0.35, (0, 2.45, 0), BASALT, plane='XZ'))
for i in range(11):  # Keilsteine rund um das Tor, der oberste aus Kupfer
    w = math.pi * i / 10
    s.append(box((0.42, 0.55, 0.36), (TX + math.cos(w) * (TR + 0.2), 2.5, 2.0 + math.sin(w) * (TR + 0.2)), KUPFER if i == 5 else (BASALT2 if i % 2 else STONED), 0.05, rot=(0, -w, 0)))
for v in (-1, 1):
    for k in range(4):
        s.append(box((0.44, 0.55, 0.4), (TX + v * (TR + 0.2), 2.5, 0.5 + k * 0.43), BASALT2 if k % 2 else STONED, 0.05))
# Im Tor: großer Ofen mit Glut (die Flammen sind Teilchen, amboss.gd), davor ein Eisengitter halb hoch
s += [box((2.6, 0.3, 3.0), (TX, 0.95, 1.7), SOOT), box((2.3, 1.2, 0.5), (TX, 1.6, 0.55), BRICK, 0.05), box((2.0, 0.9, 0.16), (TX, 1.65, 0.86), GLUT, 0.05)]
for i, x in enumerate((-0.8, -0.4, 0.0, 0.42, 0.8)):  # glühende Kohlen
    s.append(ico(0.26, (TX + x, 2.0 + 0.1 * (i % 2), 0.92), SOOT if i % 2 else GLUT, 1, (1.1, 0.8, 0.7)))
for i in range(7):
    s.append(cyl(0.035, 0.85, (TX - 1.05 + i * 0.35, 2.42, 0.72), IRON, 6))
s.append(box((2.4, 0.08, 0.1), (TX, 2.42, 1.15), IRON, 0.02))
# rundes glühendes Fenster an der Seite, Giebel
s += [cyl(0.5, 0.42, (-3.95, 0.2, 2.5), WIN, 10, rot=(0, math.pi / 2, 0)), cyl(0.62, 0.36, (-3.95, 0.2, 2.5), IRON, 10, rot=(0, math.pi / 2, 0)),
      box((0.46, 0.08, 1.0), (-3.95, 0.2, 2.5), IRON), box((0.46, 1.0, 0.08), (-3.95, 0.2, 2.5), IRON)]
prof = [(3.75, 3.35), (2.55, 3.95), (1.35, 5.05), (0.0, 6.9)]   # unten flach, oben steil: Zipfeldach
s += bk.stell(bk.dach(6.3, prof, ROT, ROT2, WD, 0.16, 0.6, 7)+ [bk.giebel(prof, 2.55, BASALT, 0.2, 3.6, 0.75), bk.giebel(prof, -2.55, BASALT, 0.2, 3.6, 0.75)], (-1.2, 0, 0), math.pi / 2)
for v in (-1, 1):  # Kupferspitzen am First
    s += [cyl(0.13, 0.9, (-1.2, v * 3.0, 7.35), KUPFER, 6, r2=0.02), ico(0.2, (-1.2, v * 3.0, 7.05), KUPFER, 1)]
# Riesen-Amboss auf einem Balken über dem Tor: das Wahrzeichen, dahinter gekreuzte Hämmer
AZ = 4.25
s += [box((2.7, 0.9, 0.22), (TX, 3.05, AZ - 0.22), WD, 0.04)]
for v in (-1, 1):
    s.append(box((0.18, 1.0, 0.18), (TX + v * 1.1, 2.95, AZ - 0.65), WD, 0.02, rot=(-0.8, 0, 0)))
s += [box((1.15, 0.6, 0.22), (TX, 3.1, AZ), IRON, 0.05), box((0.62, 0.42, 0.42), (TX, 3.1, AZ + 0.28), IRON, 0.06), box((1.5, 0.62, 0.4), (TX + 0.1, 3.1, AZ + 0.68), METAL, 0.06),
      cyl(0.2, 0.8, (TX - 0.98, 3.1, AZ + 0.7), METAL, 8, rot=(0, -math.pi / 2, 0), r2=0.03), box((1.3, 0.5, 0.05), (TX + 0.1, 3.1, AZ + 0.89), GLUT, 0.01)]
for v in (-1, 1):
    s += [box((0.13, 0.12, 2.3), (TX + v * 0.42, 2.78, AZ + 1.35), WL, 0.02, rot=(0, v * 0.62, 0)),
          box((0.78, 0.4, 0.44), (TX + v * 1.12, 2.78, AZ + 2.32), KUPFER if v > 0 else METAL, 0.06, rot=(0, v * 0.62, 0))]
# Schlot: achteckig, wird nach oben schmaler, Eisenbänder und Glutschlitze
CX, CY = 2.85, -1.0
s += [cyl(0.95, 4.2, (CX, CY, 2.3), BASALT, 8, r2=0.72), cyl(0.72, 2.3, (CX, CY, 5.5), BRICK, 8, r2=0.55), cyl(0.8, 0.35, (CX, CY, 6.7), STONED, 8, r2=0.88),
      cyl(0.55, 0.06, (CX, CY, 6.9), GLUT, 8)]
for z, r in ((1.6, 0.93), (3.0, 0.85), (4.4, 0.77), (5.6, 0.68)):
    s.append(cyl(r, 0.16, (CX, CY, z), IRON, 8))
for z in (3.7, 5.0):
    for w in (0.4, 2.0, 3.55, 5.1):
        s.append(box((0.16, 0.16, 0.6), (CX + math.cos(w) * 0.72, CY + math.sin(w) * 0.72, z), GLUT, 0.03, rot=(0, 0, w)))
# Vordach über der Esse: Kupferblech auf Eisenpfosten, fällt nach aussen
s += [cyl(0.1, 2.9, (4.1, 1.6, 1.45), IRON, 8), cyl(0.1, 2.9, (4.1, -1.6, 1.45), IRON, 8), box((0.16, 3.6, 0.16), (4.1, 0, 2.9), IRON)]
pa = math.atan2(0.75, 2.4)
for i in range(7):
    s.append(box((2.85, 0.53, 0.12), (2.95, -1.68 + i * 0.56, 3.3 + 0.05 * (i % 2)), KUPFER if i % 2 else ROT, 0.02, rot=(0, pa, 0)))
# Esse: gemauerter Herd mit Glut, Haube zum Schornstein
s += [box((1.8, 1.6, 0.85), (2.8, 0.2, 0.75), BRICK, 0.03), box((1.9, 1.7, 0.1), (2.8, 0.2, 1.2), STONED, 0.02),
      box((1.2, 1.0, 0.08), (2.8, 0.3, 1.26), GLUT), box((0.9, 0.3, 0.4), (2.8, 1.02, 0.55), SOOT),
      box((1.6, 1.4, 0.7), (2.85, -0.6, 2.35), BRICK, 0.03, taper=(0.6, 0.6))]
# Blasebalg
s += [prism([(0, 0), (1.1, 0.12), (1.1, -0.12)], 0.7, (1.55, -0.7, 1.05), LEDER, plane='XZ'),
      box((1.15, 0.72, 0.05), (2.0, -0.7, 1.2), WM, rot=(0, -0.11, 0)), box((1.15, 0.72, 0.05), (2.0, -0.7, 0.9), WM, rot=(0, 0.11, 0)),
      box((0.5, 0.1, 0.1), (1.35, -0.7, 1.05), WD)]
# Amboss auf Baumstumpf (Update 106: raus aus dem Steinsockel, frei hinter der Esse; Hammer ist ein eigenes Teil)
AX, AY = 2.45, -2.85
s += [cyl(0.42, 0.7, (AX, AY, 0.65), WM, 10), cyl(0.36, 0.71, (AX, AY, 0.65), LOGEND, 10),
      box((0.55, 0.35, 0.25), (AX, AY, 1.12), IRON, 0.02), box((0.95, 0.42, 0.22), (AX, AY, 1.35), IRON, 0.03),
      prism([(0, 0), (0.45, 0.08), (0, 0.18)], 0.3, (AX + 0.47, AY, 1.3), IRON, plane='XZ')]
hammer = [box((0.06, 0.06, 0.5), (AX - 0.2, AY, 1.66), WD, rot=(0, 0.5, 0)), box((0.25, 0.14, 0.12), (AX - 0.3, AY, 1.88), IRON)]
# Loeschfass mit Wasser
s += [cyl(0.42, 0.9, (3.9, -2.4, 0.75), WM, 10), cyl(0.44, 0.08, (3.9, -2.4, 0.55), IRON, 10), cyl(0.44, 0.08, (3.9, -2.4, 1.0), IRON, 10),
      cyl(0.36, 0.04, (3.9, -2.4, 1.18), WATER, 10)]
# Werkzeug-Brett an der rechten Hauswand: Zangen, Hammer
s.append(box((0.08, 1.8, 1.0), (1.8, 0.9, 2.4), WM))
for i in range(4):
    y = 0.2 + i * 0.45
    s += [box((0.05, 0.06, 0.6), (1.9, y, 2.35), IRON), box((0.06, 0.2, 0.12), (1.9, y, 2.7), METAL if i % 2 else IRON)]
# Eisenstangen-Stapel, Kohlesack
for i in range(4):
    s.append(box((1.4, 0.08, 0.08), (3.6, 2.4 - i * 0.12, 0.38 + (i % 2) * 0.08), METAL))
s += [box((0.5, 0.4, 0.6), (-4.4, 1.9, 0.6), LEDER, 0.1), box((0.4, 0.3, 0.1), (-4.4, 1.9, 0.95), SOOT)]
# Schleifstein (Update 106: die Scheibe ist ein eigenes Teil und dreht sich beim Schleifen)
stein = [cyl(0.4, 0.14, (-4.55, -1.0, 1.0), STONE, 12, rot=(0, math.pi / 2, 0))]
s += [box((0.6, 0.12, 0.9), (-4.55, -1.32, 0.55), WD), box((0.6, 0.12, 0.9), (-4.55, -0.68, 0.55), WD)]
out["Schmiede"] = join(s, "Schmiede")
out["SchmiedeHammer"] = join(hammer, "SchmiedeHammer")
out["SchmiedeStein"] = join(stein, "SchmiedeStein", origin=(-4.55, -1.0, 1.0))

# ================================================================ Rucksack-Laden (Ausruester-Zelt)
# Zelt x -3..3, y -2.5..2.5, offene Front (+Y) mit gestreiftem Vordach; Rucksaecke von klein bis riesig auf Regalen
CANVAS = mat("Canvas", (0.93, 0.86, 0.68)); CANVAS2 = mat("CanvasRed", (0.78, 0.26, 0.18))
GREEN = mat("PackGreen", (0.33, 0.5, 0.25)); BLUE = mat("PackBlue", (0.25, 0.4, 0.62)); ORANGE = mat("PackOrange", (0.9, 0.5, 0.15))
ROPE = mat("Rope", (0.78, 0.66, 0.45))
s = [box((6.6, 5.6, 0.25), (0, 0, 0.12), WM, 0.03)]  # Holzboden
for i in range(6):  # Dielen-Fugen
    s.append(box((0.04, 5.6, 0.02), (-2.75 + i * 1.1, 0, 0.26), WD))
s += dach(-3.1, 3.1, -2.7, 2.6, 2.2, 4.3, CANVAS, CANVAS2, 0.12, 6)  # Zeltdach, rot-weiss gestreift
s += [giebel(-3.1, 3.1, -2.7, 2.2, 4.3, CANVAS), box((6.0, 0.1, 2.0), (0, -2.65, 1.2), CANVAS)]  # Rueckwand
for x in (-3.0, 3.0):
    s.append(box((0.1, 5.2, 2.0), (x, -0.1, 1.2), CANVAS))
    for y in (-2.5, 2.5):
        s.append(cyl(0.12, 2.2, (x, y, 1.2), WD, 8))
# Vordach-Wimpel vorne
for i in range(9):
    s.append(prism([(0, 0), (0.6, 0), (0.3, -0.45)], 0.04, (-2.7 + i * 0.6, 2.68, 2.25), CANVAS2 if i % 2 else CANVAS, plane='XZ'))
# Regal hinten mit Rucksaecken in drei Groessen
s += [box((5.0, 0.6, 0.08), (0, -2.2, 1.0), WL), box((5.0, 0.6, 0.08), (0, -2.2, 1.9), WL)]
for x in (-2.45, 2.45):
    s.append(box((0.1, 0.6, 2.0), (x, -2.2, 1.0), WD))
def pack(x, y, z, k, m):
    r = [box((0.5 * k, 0.32 * k, 0.62 * k), (x, y, z + 0.31 * k), m, 0.08 * k),
         box((0.44 * k, 0.12 * k, 0.3 * k), (x, y + 0.2 * k, z + 0.22 * k), m, 0.05 * k),
         box((0.5 * k, 0.34 * k, 0.12 * k), (x, y, z + 0.66 * k), WD, 0.03 * k),
         cyl(0.09 * k, 0.5 * k, (x, y - 0.02 * k, z + 0.78 * k), CANVAS2, 8, rot=(0, math.pi / 2, 0))]
    for sx in (-0.15, 0.15):
        r.append(box((0.05 * k, 0.04 * k, 0.5 * k), (x + sx * k, y - 0.17 * k, z + 0.35 * k), LEDER))
    return r
for i, (m, k) in enumerate([(GREEN, 0.7), (BLUE, 0.75), (ORANGE, 0.7), (GREEN, 0.8)]):
    s += pack(-1.8 + i * 1.2, -2.15, 1.05, k, m)
for i, (m, k) in enumerate([(BLUE, 0.9), (ORANGE, 0.95), (GREEN, 0.9)]):
    s += pack(-1.5 + i * 1.5, -2.15, 1.95, k, m)
# Riesen-Rucksack als Blickfang vorne links, Schaufensterpuppe-Staender rechts
s += pack(-2.0, 1.4, 0.25, 2.1, ORANGE)
s += [cyl(0.08, 1.5, (2.0, 1.2, 1.0), WD, 6), box((0.7, 0.12, 0.08), (2.0, 1.2, 1.7), WD)]
s += pack(2.0, 1.05, 0.95, 1.0, GREEN)
# Ladentheke mit Waage und Seilrollen
s += [box((2.2, 0.8, 0.95), (0.3, 0.6, 0.72), WM, 0.03), box((2.4, 0.95, 0.08), (0.3, 0.6, 1.22), WL, 0.02)]
for i in range(3):
    s.append(cyl(0.18, 0.14, (-0.4 + i * 0.4, 0.6, 1.33), ROPE, 10))
s += [box((0.3, 0.3, 0.08), (0.9, 0.55, 1.3), METAL), cyl(0.03, 0.4, (0.9, 0.55, 1.5), METAL, 6), box((0.6, 0.05, 0.03), (0.9, 0.55, 1.7), METAL)]
# Holzschild ueber dem Eingang mit Rucksack-Symbol
s += [box((1.8, 0.1, 0.7), (0, 2.75, 3.0), WM, 0.03), box((0.4, 0.06, 0.5), (0, 2.82, 3.0), ORANGE, 0.05),
      box((0.3, 0.06, 0.1), (0, 2.82, 3.2), WD)]
# Kisten und Seil draussen
s += [box((0.8, 0.8, 0.7), (3.7, 1.6, 0.35), WL, 0.03), box((0.6, 0.6, 0.55), (3.6, 1.5, 0.98), WM, 0.03),
      cyl(0.35, 0.18, (3.8, 0.4, 0.09), ROPE, 12), cyl(0.25, 0.14, (3.8, 0.4, 0.25), ROPE, 12)]
out["Rucksack"] = join(s, "Rucksack")

# ================================================================ Werkstatt (Holz-Magnet)
# Halle x -4..4, y -7..1 (im Spiel z -1..7), grosses Rolltor vorne (+Y = y 1), Magnet-Kran oben (bleibt im Spiel extra)
CORR = mat("Wellblech", (0.55, 0.32, 0.25)); CORR2 = mat("WellblechDark", (0.45, 0.25, 0.2))
PAINT = mat("Paint", (0.35, 0.5, 0.65)); YEL = mat("Yellow", (0.95, 0.75, 0.15)); RUB = mat("Rubber", (0.12, 0.12, 0.13))
s = [box((8.4, 8.4, 0.3), (0, -3, 0.15), STONED, 0.03)]
for x0, x1 in ((-4.0, -2.5), (2.5, 4.0)):  # Holzwaende links/rechts vom Tor
    s.append(box((x1 - x0, 0.2, 3.6), ((x0 + x1) / 2, 0.95, 2.1), WM))
for x in (-4.0, 4.0):
    s.append(box((0.2, 8.0, 3.6), (x, -3, 2.1), WM))
    for i in range(6):
        s.append(box((0.24, 0.08, 3.6), (x, 0.4 - i * 1.35, 2.1), WD))
s.append(box((8.0, 0.2, 3.6), (0, -6.95, 2.1), WM))
s += dach(-4.4, 4.4, -7.3, 1.4, 3.9, 5.4, CORR, CORR2, 0.12, 5)
s += [giebel(-4.0, 4.0, 0.95, 3.9, 5.3, WM), giebel(-4.0, 4.0, -6.95, 3.9, 5.3, WM)]
# Rolltor mit Lamellen, halb offen; Warnstreifen
s.append(box((5.0, 0.12, 0.2), (0, 1.05, 3.8), WD))
for i in range(6):
    s.append(box((4.9, 0.1, 0.28), (0, 1.02, 3.6 - i * 0.3), PAINT if i % 2 else METAL, 0.01))
for i in range(5):
    s.append(box((0.5, 0.06, 0.18), (-2.2 + i * 1.1, 1.08, 1.8), YEL if i % 2 == 0 else SOOT, rot=(0, 0.5, 0)))
s += [box((0.25, 0.25, 3.8), (-2.5, 1.0, 1.9), WD), box((0.25, 0.25, 3.8), (2.5, 1.0, 1.9), WD)]
# Rundes Fenster im Giebel
s += [cyl(0.5, 0.1, (0, 1.06, 4.5), WD, 12, rot=(math.pi / 2, 0, 0)), cyl(0.4, 0.12, (0, 1.07, 4.5), WIN, 12, rot=(math.pi / 2, 0, 0))]
# drinnen sichtbar: Werkbank, Zahnraeder, Reifen-Stapel, Werkzeugkiste
s += [box((2.4, 0.9, 0.12), (-2.4, -1.2, 1.0), WL), box((2.4, 0.9, 0.9), (-2.4, -1.2, 0.5), WD)]
for i in range(3):
    s.append(cyl(0.38, 0.22, (2.9, -0.3, 0.45 + i * 0.24), RUB, 14))
s.append(cyl(0.2, 0.24, (2.9, -0.3, 1.2), METAL, 10))
s += [cyl(0.5, 0.12, (-3.85, -2.5, 2.6), METAL, 12, rot=(0, math.pi / 2, 0)), cyl(0.3, 0.13, (-3.85, -3.5, 2.2), IRON, 10, rot=(0, math.pi / 2, 0))]
s += [box((0.7, 0.4, 0.45), (1.2, 0.0, 0.53), CANVAS2, 0.04), box((0.72, 0.42, 0.06), (1.2, 0.0, 0.78), METAL)]
# Kran-Ausleger auf dem Dach (der rote Magnet haengt im Spiel darunter)
s += [box((0.25, 0.25, 1.6), (0, -3, 6.0), YEL), box((0.25, 4.0, 0.25), (0, -1.2, 6.7), YEL), cyl(0.03, 0.9, (0, 0.6, 6.25), IRON, 6)]
# Schild "WERKSTATT" mit Hufeisen-Magnet
s += [box((2.6, 0.12, 0.7), (0, 1.15, 4.0 - 0.1), WM, 0.03), box((0.5, 0.08, 0.45), (-0.9, 1.22, 3.9), CANVAS2, 0.08)]
# Oelfaesser neben dem Tor
for i, x in enumerate((3.4, 4.0)):
    s += [cyl(0.32, 0.9, (x + 0.3, 1.7 + i * 0.3, 0.45), PAINT if i else CANVAS2, 12), cyl(0.33, 0.05, (x + 0.3, 1.7 + i * 0.3, 0.6), METAL, 12)]
out["Werkstatt"] = join(s, "Werkstatt")

export(os.path.join(M, "stationen2.glb"), list(out.values()))
TEILE = ("SchmiedeHammer", "SchmiedeStein")  # Update 106: Teile der Schmiede, kein eigenes Symbol
for k, o in out.items():
    if k in TEILE:
        continue
    render_icon(os.path.join(D, "..", "icons", "st2_" + k.lower() + ".png"), [o] + ([out[t] for t in TEILE] if k == "Schmiede" else []), 256, cam_dir=(1.0, 1.6, 0.9), lens=50)
print("ok")
