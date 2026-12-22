# Fabrik: Halle, Trichter, Maschinenkoerper M0..M4 (drehende Teile bleiben im Spiel). Godot (x,y,z) = Blender (x,-z,y).
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
RUST = mat("SteelRed", (0.78, 0.32, 0.2), 0.5, 0.5); RUSTD = mat("SteelRedDark", (0.58, 0.22, 0.14), 0.5, 0.5)
CON = mat("Concrete", (0.5, 0.48, 0.45)); COND = mat("ConcreteDark", (0.4, 0.38, 0.36)); YEL = mat("Hazard", (0.95, 0.8, 0.15))
BLK = mat("Hazard2", (0.12, 0.12, 0.13)); MET = mat("Metal", (0.55, 0.57, 0.6), 0.7, 0.4); METD = mat("MetalDark", (0.32, 0.33, 0.36), 0.7, 0.4)
ORA = mat("MachineOrange", (0.95, 0.55, 0.15)); GRN = mat("MachineGreen", (0.3, 0.65, 0.35)); BRICK = mat("Brick", (0.68, 0.32, 0.22))
BRICKD = mat("BrickDark", (0.5, 0.22, 0.16)); WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16))
BLUE = mat("RoofBlue", (0.3, 0.55, 0.85)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3); GLASS = mat("Glass", (0.6, 0.8, 0.9))
out = {}
# Halle
h = [box((25, 13, 0.12), (0.5, -2.5, 0.06), CON)]
for i in range(-12, 13, 2):
    h.append(box((0.04, 13, 0.125), (i + 0.5, -2.5, 0.062), COND))  # Bodenfugen
for x in (-11.5, -3.5, 4.5, 12.5):
    for y in (3.5, -8.5):
        h += [box((0.5, 0.5, 7), (x, y, 3.5), RUST, 0.03), box((0.9, 0.9, 0.3), (x, y, 0.15), COND, 0.03)]
    h += [box((0.4, 12.5, 0.5), (x, -2.5, 7.0), RUST, 0.02)]
    for k in range(5):  # Fachwerk-Streben
        h.append(box((0.12, 2.6, 0.12), (x, 3.5 - 1.25 - k * 2.5, 6.4), RUSTD, rot=(0.5 if k % 2 else -0.5, 0, 0)))
for y in (3.5, -8.5):
    h.append(box((24.5, 0.4, 0.5), (0.5, y, 7.0), RUST, 0.02))
for x in range(-12, 13, 3):
    h += [box((0.7, 0.25, 0.13), (x + 0.15, 3.6, 0.07), YEL), box((0.7, 0.25, 0.13), (x + 0.85, 3.6, 0.07), BLK)]
for y in (-1.0, -4.0):  # Glas-Oberlichter
    h.append(box((24, 1.6, 0.08), (0.5, y, 7.3), GLASS))
h += [box((2.6, 0.3, 1.0), (0.5, 3.6, 8.6), mat("Sign", (0.2, 0.25, 0.3))), box((2.8, 0.25, 0.1), (0.5, 3.6, 9.1), YEL)]
# Grafik: Wellblech-Waende (hinten, Ostseite ganz, vorne oben; Westseite bleibt offenes Tor zum Camp) mit Fensterband
CLAD = mat("Cladding", (0.6, 0.64, 0.68), 0.4, 0.6); CLADD = mat("CladdingDark", (0.45, 0.49, 0.54), 0.4, 0.6)
def wall(axis, pos, a0, a1, z0, z1, win=None):
    """Wellblech-Platte aussen an den Stuetzen. axis 'x': Platte laengs x bei y=pos; 'y': laengs y bei x=pos."""
    out_ = 1 if (axis == 'x' and pos > 0) or (axis == 'y' and pos > 0) else -1
    L = a1 - a0; c = (a0 + a1) / 2
    def pl(sz, lo, m): return box(sz if axis == 'x' else (sz[1], sz[0], sz[2]), lo if axis == 'x' else (lo[1], lo[0], lo[2]), m)
    spans = [(z0, z1)] if win is None else [(z0, win[0]), (win[1], z1)]
    w = []
    for s0, s1 in spans:
        w.append(pl((L, 0.1, s1 - s0), (c, pos, (s0 + s1) / 2), CLAD))
        k = a0 + 0.4
        while k < a1:
            w.append(pl((0.14, 0.08, s1 - s0), (k, pos + out_ * 0.08, (s0 + s1) / 2), CLADD))
            k += 0.8
    if win:
        w.append(pl((L, 0.06, win[1] - win[0]), (c, pos - out_ * 0.02, (win[0] + win[1]) / 2), GLASS))
        for z in win:
            w.append(pl((L, 0.2, 0.15), (c, pos + out_ * 0.05, z), RUSTD))
    return w
h += wall('x', -8.81, -11.8, 12.8, 0.0, 7.2, (4.4, 5.6))   # Rueckwand (Godot +z)
h += wall('y', 12.81, -8.8, 3.8, 0.0, 7.2, (4.4, 5.6))     # Ostwand
h += wall('x', 3.81, -11.8, 12.8, 4.2, 7.2)                # Vorderseite oben (unten offen, Maschinen sichtbar)
h += wall('y', -11.81, -8.8, 3.8, 5.6, 7.2)                # Westtor: nur Sturz ueber dem Trichter
out["Halle"] = join(h, "Halle")
# Dach (eigenes Teil: am Handy von oben wird es weggelassen)
d = []
for y0, y1 in ((3.95, -0.2), (-1.8, -3.2), (-4.8, -8.95)):   # Luecken = Glas-Oberlichter
    d.append(box((24.8, y0 - y1, 0.1), (0.5, (y0 + y1) / 2, 7.4), CLAD))
    x = -11.5
    while x < 12.8:
        d.append(box((0.14, y0 - y1, 0.08), (x, (y0 + y1) / 2, 7.48), CLADD))
        x += 1.0
for y in (3.95, -8.95):
    d.append(box((25.0, 0.2, 0.35), (0.5, y, 7.4), RUST))
for x in (-11.95, 12.95):
    d.append(box((0.2, 13.1, 0.35), (x, -2.5, 7.4), RUST))
out["HalleDach"] = join(d, "HalleDach")
# Runde 149: Trichter richtig herum, Maschinen mit Rädern, Rohren, Rundungen statt glatter Kästen; Drehteile als eigene Modelle
import random
from bau_kit import dach
rn = random.Random(1490); pi, sin, cos = math.pi, math.sin, math.cos
GLUT = mat("Glut", (1.0, 0.36, 0.05), emit=(1.0, 0.36, 0.05)); GLUT.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.25
LICHT = mat("Licht", (1.0, 0.85, 0.5), emit=(1.0, 0.8, 0.4)); LICHT.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.4
KUPF = mat("Kupfer", (0.86, 0.5, 0.28), 0.7, 0.4); RED = mat("Lackrot", (0.84, 0.22, 0.16)); WEISS = mat("Lackweiss", (0.95, 0.93, 0.86)); GRND = mat("MachineGreenDark", (0.22, 0.5, 0.28))
BLUED = mat("Dachblau2", (0.2, 0.42, 0.68)); BLUE2 = mat("Dachblau", (0.3, 0.55, 0.85)); RI = mat("Rinde", (0.48, 0.32, 0.19)); STI = mat("Stirnholz", (0.88, 0.7, 0.45)); BR2 = mat("BrickHell", (0.8, 0.42, 0.28))


def stange(a, b, r, m, n=8, r2=None):
    a, b = Vector(a), Vector(b); d = b - a
    o = cyl(r, d.length, (0, 0, 0), m, n, r2=r2)
    o.data.transform(d.to_track_quat('Z', 'Y').to_matrix().to_4x4()); o.location = (a + b) / 2
    return o


def warn(b, y, z, x0=0.0):
    """Warnstreifen quer vor der Maschine"""
    n = int(b / 0.3)
    return [box((b / n - 0.01, 0.05, 0.2), (x0 - b / 2 + (k + 0.5) * b / n, y, z), YEL if k % 2 else BLK, rot=(0, 0.0, 0)) for k in range(n)]


def nieten(pts, m, r=0.045): return [ico(r, q, m, 1) for q in pts]


t = [cyl(0.42, 1.5, (0, 0, 2.35), ORA, 10, r2=1.55), cyl(1.62, 0.16, (0, 0, 3.1), METD, 10), cyl(1.4, 0.1, (0, 0, 3.16), BLK, 10), cyl(0.44, 0.5, (0, 0, 1.45), METD, 10, r2=0.4), box((0.9, 0.7, 0.25), (0.25, 0, 1.12), METD, 0.04, rot=(0, 0.25, 0))]
for k in range(10):
    a = k * pi / 5 + pi / 10
    t.append(box((0.62, 0.07, 0.2), (cos(a) * 1.56, sin(a) * 1.56, 2.9), YEL if k % 2 else BLK, rot=(0, 0, a + pi / 2)))
for a in (pi / 4, 3 * pi / 4, 5 * pi / 4, 7 * pi / 4):
    t += [stange((cos(a) * 1.25, sin(a) * 1.25, 0), (cos(a) * 1.0, sin(a) * 1.0, 2.6), 0.1, METD, 7), box((0.36, 0.36, 0.08), (cos(a) * 1.25, sin(a) * 1.25, 0.04), COND, 0.02)]
for k in range(4):
    a, b = pi / 4 + k * pi / 2, pi / 4 + (k + 1) * pi / 2
    t.append(stange((cos(a) * 1.2, sin(a) * 1.2, 0.7), (cos(b) * 1.2, sin(b) * 1.2, 0.7), 0.05, RUST, 6))
for (x, y, w) in ((-0.5, 0.2, 0.5), (0.35, -0.3, -0.6), (0.1, 0.5, 1.7)):  # Stämme schauen oben raus
    t += [stange((x, y, 2.6), (x + sin(w) * 0.5, y + cos(w) * 0.2, 3.75), 0.2, RI, 8), stange((x + sin(w) * 0.5, y + cos(w) * 0.2, 3.75), (x + sin(w) * 0.505, y + cos(w) * 0.202, 3.765), 0.17, STI, 8)]
out["Trichter"] = join(t, "Trichter")

# M0 Bandsaege: Tisch auf Gestell, Motorhaube mit Rippen, Schutzbogen ueber dem Blatt, Stamm davor
m = [box((3, 2.2, 0.18), (0, 0, 0.1), COND, 0.04), box((2.7, 1.9, 0.95), (0, 0, 0.68), ORA, 0.12, 2), box((3.05, 2.2, 0.26), (0, 0, 1.31), METD, 0.04)]
m += [cyl(0.06, 2.1, (-1.35 + k * 0.3, 0, 1.47), MET, 7, rot=(pi / 2, 0, 0)) for k in range(10)]
m += [cyl(0.42, 0.9, (0.95, -0.62, 1.8), RED, 12, rot=(0, pi / 2, 0)), cyl(0.3, 0.12, (1.45, -0.62, 1.8), METD, 10, rot=(0, pi / 2, 0)), cyl(0.12, 0.6, (0.25, -0.62, 1.8), MET, 8, rot=(0, pi / 2, 0))]
m += [cyl(0.45, 0.05, (0.65 + k * 0.15, -0.62, 1.8), RUSTD, 12, rot=(0, pi / 2, 0)) for k in range(5)]
for k in range(7):  # Schutzbogen
    a = 0.35 + k * (pi - 0.7) / 6
    m.append(box((0.62, 0.36, 0.09), (cos(a) * 1.16, 0, 1.9 + sin(a) * 1.16), YEL if k % 2 else ORA, 0.02, rot=(0, -a + pi / 2, 0)))
m += [stange((s * 1.12, 0, 1.3), (s * 1.12, 0, 2.3), 0.07, METD, 6) for s in (-1, 1)]
m += [box((0.34, 0.24, 0.5), (-1.3, 1.0, 1.0), BLK, 0.03), cyl(0.07, 0.06, (-1.38, 1.14, 1.12), RED, 8, rot=(pi / 2, 0, 0)), cyl(0.07, 0.06, (-1.22, 1.14, 1.12), GRN, 8, rot=(pi / 2, 0, 0)), cyl(0.09, 0.05, (-1.3, 1.14, 0.9), WEISS, 8, rot=(pi / 2, 0, 0))]
m += warn(2.4, 0.97, 0.45, 0.15) + nieten([(x, 0.97, 0.98) for x in (-0.9, -0.45, 0.0, 0.45, 0.9)], METD)
out["M0"] = join(m, "M0")
m = [cyl(0.95, 0.06, (0, 0, 0), MET, 24), cyl(0.3, 0.1, (0, 0, 0), RED, 12), cyl(0.09, 0.2, (0, 0, 0), METD, 8)]
for k in range(16):
    a = k * pi / 8
    m.append(prism([(0.88, -0.14), (1.1, 0.12), (0.9, 0.16)], 0.055, (0, 0, 0), WEISS, plane='XY')); m[-1].rotation_euler = (0, 0, a)
m += [cyl(0.09, 0.07, (cos(k * 1.257) * 0.6, sin(k * 1.257) * 0.6, 0), BLK, 8) for k in range(5)]
out["M0Blatt"] = join(m, "M0Blatt")

# M1 Recycler: runder Kessel-Unterbau, Trichterwangen, Rohr mit Auswurf
m = [box((2.5, 2.5, 0.18), (0, 0, 0.1), COND, 0.04), cyl(1.18, 1.1, (0, 0, 0.72), GRN, 10, r2=1.05), cyl(1.22, 0.12, (0, 0, 0.32), GRND, 10), cyl(1.1, 0.12, (0, 0, 1.22), GRND, 10)]
for s in (-1, 1):
    m += [box((0.22, 1.5, 1.5), (s * 1.36, 0, 1.75), GRND, 0.08), cyl(0.34, 0.14, (s * 1.5, 0, 2.0), METD, 10, rot=(0, pi / 2, 0)), box((2.6, 0.1, 0.72), (0, s * 0.92, 1.62), GRN, 0.03, rot=(s * -0.5, 0, 0))]
    m += nieten([(s * 1.49, y, z) for y in (-0.6, 0.6) for z in (1.15, 2.35)], MET, 0.06)
m += [stange((0.7, -0.75, 1.1), (0.95, -1.05, 2.9), 0.2, MET, 9), stange((0.95, -1.05, 2.9), (0.55, -1.0, 3.25), 0.21, MET, 9), cyl(0.24, 0.1, (0.86, -0.94, 2.2), METD, 9)]
for k in range(3):  # Recycling-Pfeile
    a = k * 2 * pi / 3 + pi / 2
    m.append(prism([(cos(a + 0.55) * 0.42, sin(a + 0.55) * 0.42), (cos(a - 0.35) * 0.42, sin(a - 0.35) * 0.42), (cos(a - 0.35) * 0.27, sin(a - 0.35) * 0.27), (cos(a + 0.4) * 0.22, sin(a + 0.4) * 0.22)], 0.06, (0, 1.14, 0.75), WEISS, plane='XZ'))
    m.append(prism([(cos(a - 0.35) * 0.5, sin(a - 0.35) * 0.5), (cos(a - 0.85) * 0.36, sin(a - 0.85) * 0.36), (cos(a - 0.35) * 0.18, sin(a - 0.35) * 0.18)], 0.06, (0, 1.14, 0.75), WEISS, plane='XZ'))
m += [box((0.5, 0.42, 0.3), (-0.95, 0.95, 0.3), WL, 0.03)] + [box((0.16, 0.1, 0.06), (-0.95 + rn.uniform(-0.15, 0.15), 0.95 + rn.uniform(-0.12, 0.12), 0.47), STI, rot=(rn.random(), rn.random(), rn.random())) for k in range(7)]
out["M1"] = join(m, "M1")
m = [cyl(0.5, 2.5, (0, 0, 0), METD, 12)]
for k in range(5):
    for i in range(6):
        a = i * pi / 3 + k * 0.35
        m.append(box((0.3, 0.16, 0.2), (cos(a) * 0.58, sin(a) * 0.58, -1.0 + k * 0.5), MET, 0.02, rot=(0, 0, a), taper=(0.6, 0.6)))
out["M1Trommel"] = join(m, "M1Trommel")

# M2 Trocken-Ofen: Ziegelreihen, gewoelbtes Dach, Bogentuer mit Glut (Blender -Y), Schornstein
m = [box((2.9, 2.5, 1.9), (0, 0, 1.0), BRICKD), box((3.2, 2.8, 0.2), (0, 0, 0.1), COND, 0.05)]
for row in range(6):
    for s in (-1, 1):
        off = 0.25 if row % 2 else 0.0
        for k in range(6):
            x = -1.25 + k * 0.5 + off
            if x > 1.45 or (s < 0 and abs(x) < 0.85 and row < 5): continue
            m.append(box((0.46, 0.14, 0.26), (min(x, 1.27), s * 1.27, 0.36 + row * 0.3), (BRICK, BR2, BRICK, BRICK)[(k + row * 3) % 4], 0.03))
        for k in range(5):
            y = -1.02 + k * 0.5 + off * 0.8
            if y > 1.2: continue
            m.append(box((0.14, 0.46, 0.26), (s * 1.47, min(y, 1.08), 0.36 + row * 0.3), (BRICK, BRICK, BR2)[(k + row) % 3], 0.03))
for k in range(7):  # Tonnendach quer
    a = (k + 0.5) * pi / 7
    m.append(box((3.2, 0.64, 0.16), (0, cos(a) * 1.3, 2.02 + sin(a) * 0.72), COND if k % 2 else CON, 0.03, rot=(math.atan2(cos(a) * 0.72, -sin(a) * 1.3) + pi, 0, 0)))
m += [box((2.9, 2.2, 0.5), (0, 0, 2.15), BRICKD), box((1.2, 0.1, 1.1), (0, -1.3, 0.85), GLUT), cyl(0.6, 0.1, (0, -1.3, 1.35), GLUT, 14, rot=(pi / 2, 0, 0))]
for k in range(9):
    a = k * pi / 8
    m.append(box((0.3, 0.24, 0.3), (cos(a) * 0.76, -1.34, 1.35 + sin(a) * 0.76), COND if k % 2 else CON, 0.03, rot=(0, -a, 0)))
m += [box((0.3, 0.24, 1.05), (s * 0.76, -1.34, 0.8), CON, 0.03) for s in (-1, 1)] + [box((0.07, 0.07, 1.5), (x, -1.4, 0.95), METD) for x in (-0.4, 0.4)]
m += [box((0.68, 0.68, 0.5), (0.9, 0.6, 2.6 + k * 0.5), (BRICK, BRICKD)[k % 2], 0.04) for k in range(5)] + [box((0.95, 0.95, 0.2), (0.9, 0.6, 5.05), COND, 0.04), cyl(0.24, 0.3, (0.9, 0.6, 5.25), METD, 9, r2=0.2)]
m += [cyl(0.24, 0.1, (-0.7, 1.36, 1.3), WEISS, 12, rot=(pi / 2, 0, 0)), cyl(0.29, 0.07, (-0.7, 1.35, 1.3), METD, 12, rot=(pi / 2, 0, 0)), box((0.04, 0.04, 0.2), (-0.66, 1.43, 1.36), RED, rot=(0, 0.6, 0))]
out["M2"] = join(m, "M2")
m = [cyl(0.26, 0.85, (0, 0, 0.1), GLUT, 7, r2=0.01), cyl(0.2, 0.62, (-0.28, 0.02, 0.0), GLUT, 7, r2=0.01), cyl(0.2, 0.66, (0.28, 0.02, 0.0), GLUT, 7, r2=0.01), cyl(0.13, 0.5, (0.05, -0.12, 0.0), LICHT, 6, r2=0.01)]
m += [stange((-0.5, -0.05, -0.35), (0.45, 0.05, -0.25), 0.1, RI, 7), stange((-0.4, 0.08, -0.25), (0.5, -0.06, -0.35), 0.1, RI, 7)]
out["M2Feuer"] = join(m, "M2Feuer")

# M3 Schreinerei: Werkhaeuschen mit Fachwerk, Fenster, blauem Schindeldach, Stuhl als Zeichen am Giebel
m = [box((3.4, 3.0, 0.2), (0, 0, 0.1), COND, 0.04), box((3.1, 2.7, 1.95), (0, 0, 1.15), WEISS)]
m += [box((0.24, 0.24, 2.1), (sx * 1.55, sy * 1.35, 1.2), WD, 0.03) for sx in (-1, 1) for sy in (-1, 1)]
m += [box((3.3, 0.14, 0.2), (0, s * 1.36, z), WD, 0.02) for s in (-1, 1) for z in (0.3, 2.1)] + [box((0.14, 2.9, 0.2), (s * 1.56, 0, z), WD, 0.02) for s in (-1, 1) for z in (0.3, 2.1)]
m += [box((0.12, 0.13, 2.0), (s * 1.0, y, 1.2), WD, rot=(0, s * 0.42, 0)) for s in (-1, 1) for y in (1.36,)] + [box((0.13, 0.12, 2.1), (s * 1.56, 0, 1.2), WD, rot=(0.75, 0, 0)) for s in (-1, 1)]
m += [box((1.1, 0.1, 0.85), (0, 1.37, 1.35), LICHT), box((1.3, 0.2, 0.12), (0, 1.4, 0.88), WL, 0.02), box((1.3, 0.16, 0.12), (0, 1.4, 1.82), WL, 0.02), box((0.08, 0.14, 0.9), (0, 1.4, 1.35), WL), box((1.1, 0.14, 0.08), (0, 1.4, 1.35), WL)] + [box((0.12, 0.16, 0.95), (s * 0.6, 1.4, 1.35), WL, 0.02) for s in (-1, 1)]
m += [box((1.1, 0.12, 1.7), (0, -1.38, 1.05), WD, 0.02), box((1.3, 0.16, 0.14), (0, -1.4, 1.95), WL, 0.02), ico(0.07, (0.4, -1.48, 1.05), GOLD, 1)]
m += dach(3.7, [(1.75, 1.95), (0.0, 3.25)], BLUE2, BLUED, WD, 0.13, 0.42, 3) + [prism([(-1.45, 2.1), (1.45, 2.1), (0, 3.15)], 0.14, (s * 1.5, 0, 0), WL) for s in (-1, 1)]
m += [box((0.5, 0.5, 0.07), (0, 0, 3.85), WL, 0.02), box((0.5, 0.07, 0.5), (0, -0.22, 4.12), WL, 0.02)] + [stange((x, y, 3.3), (x * 0.9, y * 0.9, 3.85), 0.04, WD, 6) for x in (-0.22, 0.22) for y in (-0.22, 0.22)]
m += [box((0.9, 0.5, 0.12), (-1.0, 1.75, 0.55), WL, 0.02), stange((-1.35, 1.75, 0), (-1.2, 1.75, 0.5), 0.05, WD, 6), stange((-0.65, 1.75, 0), (-0.8, 1.75, 0.5), 0.05, WD, 6)] + [box((0.7, 0.14, 0.05), (-1.0, 1.65 + k * 0.17, 0.64), STI) for k in range(2)]
out["M3"] = join(m, "M3")

# M4 Verkaufskiste: Holzkiste mit Eisenbaendern, Markise, Muenzschlitz, Ware oben
m = [box((2.4, 2.4, 0.16), (0, 0, 0.1), WD, 0.03), box((2.1, 2.1, 1.3), (0, 0, 0.8), WD)]
for k in range(4):
    z = 0.32 + k * 0.33
    m += [box((2.36, 0.12, 0.29), (0, s * 1.12, z), WL if k % 2 else RI, 0.03) for s in (-1, 1)] + [box((0.12, 2.1, 0.29), (s * 1.12, 0, z), RI if k % 2 else WL, 0.03) for s in (-1, 1)]
m += [box((0.2, 0.2, 1.5), (sx * 1.1, sy * 1.1, 0.8), METD, 0.03) for sx in (-1, 1) for sy in (-1, 1)] + nieten([(sx * 1.1, sy * 1.21, z) for sx in (-1, 1) for sy in (-1, 1) for z in (0.3, 0.8, 1.3)], GOLD)
m += [box((2.45, 2.45, 0.12), (0, 0, 1.5), WL, 0.04), box((0.8, 0.1, 0.5), (0, 1.2, 0.95), GOLD, 0.04), box((0.42, 0.04, 0.07), (0, 1.26, 0.98), BLK), box((0.8, 0.1, 0.5), (0, -1.2, 0.95), GOLD, 0.04), box((0.42, 0.04, 0.07), (0, -1.26, 0.98), BLK)]
m += [stange((s * 1.1, -0.9, 1.5), (s * 1.1, -0.9, 3.0), 0.07, WD, 7) for s in (-1, 1)] + [stange((s * 1.1, 0.9, 1.5), (s * 1.1, 0.9, 2.65), 0.07, WD, 7) for s in (-1, 1)]
m += [box((0.32, 2.3, 0.08), (-1.12 + k * 0.32, 0, 2.88), RED if k % 2 else WEISS, 0.02, rot=(-0.19, 0, 0)) for k in range(8)] + [cyl(0.16, 0.06, (-1.12 + k * 0.32, 1.14, 2.58), RED if k % 2 else WEISS, 8, rot=(pi / 2, 0, 0)) for k in range(8)]
out["M4"] = join(m, "M4")
m = [cyl(0.5, 0.12, (0, 0, 0), GOLD, 18), cyl(0.4, 0.15, (0, 0, 0), KUPF, 18), cyl(0.36, 0.16, (0, 0, 0), GOLD, 18), prism([(-0.16, -0.05), (0.16, -0.05), (0.0, 0.22)], 0.19, (0, 0, 0), KUPF, plane='XY'), box((0.07, 0.16, 0.19), (0, -0.12, 0), KUPF)]
out["M4Muenze"] = join(m, "M4Muenze")
export(os.path.join(D, "..", "models", "fabrik.glb"))
for k, o in out.items():
    if k in ("Trichter", "M0", "M1", "M2", "M3", "M4"):
        render_icon(os.path.join(D, "..", "icons", "fab_" + k.lower() + ".png"), [o], 128, cam_dir=(1.0, -1.6, 0.9))
print("OK")
