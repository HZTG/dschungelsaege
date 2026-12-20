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
GLUT = mat("Glut", (1.0, 0.45, 0.08), 0.0, 0.5, emit=(1.0, 0.35, 0.05)); SOOT = mat("Soot", (0.1, 0.09, 0.09))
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


# ================================================================ Schmiede
# Haus x -4.1..1.7, y -2.6..2.6; offene Esse unter Vordach bei x 2.8 (Glut im Spiel bei Blender (2.8, 0.75, 0.9)); Amboss (1.5, -2.5)
s = [box((8.8, 6.6, 0.3), (-0.2, 0, 0.15), STONED, 0.04)]
random.seed(4)
for i in range(18):  # Pflastersteine
    s.append(box((random.uniform(0.6, 1.0), random.uniform(0.5, 0.8), 0.06), (random.uniform(-4.2, 3.9), random.uniform(-3.0, 3.0), 0.31), STONE, 0.02))
s.append(box((5.8, 5.4, 1.3), (-1.2, 0, 0.95), STONE, 0.05, 2))  # Stein-Sockel
for i in range(4):
    s.append(box((5.86, 5.46, 0.05), (-1.2, 0, 0.5 + i * 0.3), STONED))
s += fachwerk(-4.1, 1.7, 2.62, 1.6, 3.7) + fachwerk(-4.1, 1.7, -2.62, 1.6, 3.7)
s += fachwerk(-2.62, 2.62, -4.1, 1.6, 3.7, along='y') + fachwerk(-2.62, 2.62, 1.7, 1.6, 3.7, along='y')
s += [giebel(-4.1, 1.7, 2.62, 3.7, 5.5, PUTZ), giebel(-4.1, 1.7, -2.62, 3.7, 5.5, PUTZ), box((0.14, 0.14, 1.6), (-1.2, 2.74, 4.45), WD)]
s += dach(-4.7, 2.3, -3.1, 3.1, 3.55, 5.6, SLATE, SLATE2, 0.18, 5)
# Tuer + Fenster mit Laeden vorne (+Y)
s += [box((1.1, 0.12, 2.0), (-2.6, 2.72, 1.3), WM, 0.02), box((1.3, 0.14, 0.18), (-2.6, 2.74, 2.35), WD),
      box((0.08, 0.06, 0.08), (-2.2, 2.82, 1.3), IRON)]
for i in range(4):
    s.append(box((0.04, 0.13, 1.9), (-3.05 + i * 0.3, 2.73, 1.3), WD))
s += [box((1.0, 0.1, 0.8), (-0.4, 2.7, 2.65), WIN), box((1.2, 0.14, 0.12), (-0.4, 2.74, 3.1), WD), box((1.2, 0.14, 0.12), (-0.4, 2.74, 2.2), WD),
      box((0.45, 0.08, 0.9), (-1.2, 2.76, 2.65), WM, 0.01), box((0.45, 0.08, 0.9), (0.4, 2.76, 2.65), WM, 0.01)]
# Schornstein aus Ziegeln ueber der Esse
s += [box((1.2, 1.2, 6.3), (2.85, -1.0, 3.3), BRICK, 0.03), box((1.45, 1.45, 0.25), (2.85, -1.0, 6.5), STONED, 0.02),
      box((0.8, 0.8, 0.1), (2.85, -1.0, 6.65), SOOT)]
for i in range(9):
    s.append(box((1.24, 1.24, 0.04), (2.85, -1.0, 0.8 + i * 0.6), STONED))
# Vordach ueber der Esse: Pultdach auf zwei Pfosten, faellt nach aussen
s += [box((0.22, 0.22, 2.9), (4.1, 1.6, 1.45), WD, 0.02), box((0.22, 0.22, 2.9), (4.1, -1.6, 1.45), WD, 0.02),
      box((0.2, 3.6, 0.2), (4.1, 0, 2.9), WD)]
pa = math.atan2(0.75, 2.4)
s += [box((2.8, 3.9, 0.14), (2.95, 0, 3.3), SLATE, 0.02, rot=(0, pa, 0)), box((2.8, 0.12, 0.12), (2.95, 1.95, 3.42), WD, rot=(0, pa, 0))]
# Esse: gemauerter Herd mit Glut, Haube zum Schornstein
s += [box((1.8, 1.6, 0.85), (2.8, 0.2, 0.75), BRICK, 0.03), box((1.9, 1.7, 0.1), (2.8, 0.2, 1.2), STONED, 0.02),
      box((1.2, 1.0, 0.08), (2.8, 0.3, 1.26), GLUT), box((0.9, 0.3, 0.4), (2.8, 1.02, 0.55), SOOT),
      box((1.6, 1.4, 0.7), (2.85, -0.6, 2.35), BRICK, 0.03, taper=(0.6, 0.6))]
# Blasebalg
s += [prism([(0, 0), (1.1, 0.12), (1.1, -0.12)], 0.7, (1.55, -0.7, 1.05), LEDER, plane='XZ'),
      box((1.15, 0.72, 0.05), (2.0, -0.7, 1.2), WM, rot=(0, -0.11, 0)), box((1.15, 0.72, 0.05), (2.0, -0.7, 0.9), WM, rot=(0, 0.11, 0)),
      box((0.5, 0.1, 0.1), (1.35, -0.7, 1.05), WD)]
# Amboss auf Baumstumpf mit Hammer
s += [cyl(0.42, 0.7, (1.5, -2.5, 0.65), WM, 10), cyl(0.36, 0.71, (1.5, -2.5, 0.65), LOGEND, 10),
      box((0.55, 0.35, 0.25), (1.5, -2.5, 1.12), IRON, 0.02), box((0.95, 0.42, 0.22), (1.5, -2.5, 1.35), IRON, 0.03),
      prism([(0, 0), (0.45, 0.08), (0, 0.18)], 0.3, (1.97, -2.5, 1.3), IRON, plane='XZ'),
      box((0.06, 0.06, 0.5), (1.3, -2.5, 1.66), WD, rot=(0, 0.5, 0)), box((0.25, 0.14, 0.12), (1.2, -2.5, 1.88), IRON)]
# Loeschfass mit Wasser
s += [cyl(0.42, 0.9, (3.9, -2.4, 0.75), WM, 10), cyl(0.44, 0.08, (3.9, -2.4, 0.55), IRON, 10), cyl(0.44, 0.08, (3.9, -2.4, 1.0), IRON, 10),
      cyl(0.36, 0.04, (3.9, -2.4, 1.18), WATER, 10)]
# Werkzeug-Brett an der rechten Hauswand: Zangen, Hammer
s.append(box((0.08, 1.8, 1.0), (1.82, 0.9, 2.4), WM))
for i in range(4):
    y = 0.2 + i * 0.45
    s += [box((0.05, 0.06, 0.6), (1.9, y, 2.35), IRON), box((0.06, 0.2, 0.12), (1.9, y, 2.7), METAL if i % 2 else IRON)]
# Eisenstangen-Stapel, Kohlesack
for i in range(4):
    s.append(box((1.4, 0.08, 0.08), (3.6, 2.4 - i * 0.12, 0.38 + (i % 2) * 0.08), METAL))
s += [box((0.5, 0.4, 0.6), (-4.4, 1.9, 0.6), LEDER, 0.1), box((0.4, 0.3, 0.1), (-4.4, 1.9, 0.95), SOOT)]
# Schleifstein
s += [cyl(0.4, 0.14, (-4.55, -1.0, 1.0), STONE, 12, rot=(0, math.pi / 2, 0)), box((0.6, 0.12, 0.9), (-4.55, -1.32, 0.55), WD),
      box((0.6, 0.12, 0.9), (-4.55, -0.68, 0.55), WD)]
# Zunftschild am Arm: gekreuzte Axt und Hammer
s += [box((0.1, 1.2, 0.1), (-4.2, 3.2, 3.3), WD), box((0.9, 0.08, 0.7), (-4.2, 3.7, 2.85), WM, 0.02),
      box((0.06, 0.04, 0.6), (-4.2, 3.75, 2.85), WD, rot=(0, 0.7, 0)), box((0.06, 0.04, 0.6), (-4.2, 3.75, 2.85), WD, rot=(0, -0.7, 0)),
      box((0.22, 0.05, 0.16), (-4.02, 3.76, 3.05), METAL), box((0.2, 0.05, 0.12), (-4.4, 3.76, 3.05), IRON)]
out["Schmiede"] = join(s, "Schmiede")

export(os.path.join(M, "stationen2.glb"), list(out.values()))
for k, o in out.items():
    render_icon(os.path.join(D, "..", "icons", "st2_" + k.lower() + ".png"), [o], 256, cam_dir=(1.0, 1.6, 0.9), lens=50)
print("ok")
