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
# Trichter
t = [cyl(1.6, 1.6, (0, 0, 2.4), ORA, 10, r2=0.5)]
t.append(cyl(1.65, 0.15, (0, 0, 3.2), METD, 10))
for x in (-0.8, 0.8):
    for y in (-0.6, 0.6):
        t.append(box((0.18, 0.18, 1.8), (x, y, 0.9), METD, 0.02))
for k in range(5):
    t.append(box((0.32, 0.08, 0.3), (-0.75 + k * 0.38, 1.25, 3.2), YEL if k % 2 else BLK))
out["Trichter"] = join(t, "Trichter")
# M0 Bandsaege
m = [box((3, 2.2, 1.4), (0, 0, 0.7), ORA, 0.06), box((3.1, 2.3, 0.15), (0, 0, 1.45), METD, 0.02), box((1.2, 0.6, 0.5), (1.0, -0.6, 1.8), MET, 0.04),
     box((0.3, 0.3, 0.6), (-1.6, 0, 1.8), BLK, 0.03), cyl(0.12, 0.05, (-1.6, 0.15, 2.0), mat("Button", (0.9, 0.15, 0.1)), 8, rot=(math.pi / 2, 0, 0))]
for k in range(4):
    m.append(box((0.6, 0.06, 0.25), (-1.1 + k * 0.7, 1.12, 0.3), YEL if k % 2 else BLK))
out["M0"] = join(m, "M0")
# M1 Recycler
m = [box((2.4, 2.4, 1.6), (0, 0, 0.8), GRN, 0.06), box((0.4, 0.4, 2.6), (-1.3, 0, 1.3), METD, 0.03), box((0.4, 0.4, 2.6), (1.3, 0, 1.3), METD, 0.03),
     prism([(-1.2, 1.6), (1.2, 1.6), (0.8, 1.1), (-0.8, 1.1)], 2.2, (0, 0, 0), mat("MachineGreenDark", (0.22, 0.5, 0.28)), plane='XZ'),
     box((0.8, 0.1, 0.6), (0, 1.22, 0.8), mat("Recycle", (0.95, 0.95, 0.9)))]
out["M1"] = join(m, "M1")
# M2 Trocken-Ofen (Tuer nach Godot +z = Blender -Y)
m = [box((3, 2.6, 2.4), (0, 0, 1.2), BRICK, 0.05)]
for k in range(7):
    m.append(box((3.05, 2.65, 0.05), (0, 0, 0.3 + k * 0.33), BRICKD))
m += [box((1.4, 0.15, 1.2), (0, -1.3, 0.95), METD, 0.03), box((3.2, 2.8, 0.25), (0, 0, 2.5), COND, 0.04),
      box((0.7, 0.7, 3.0), (0.9, 0.6, 3.6), BRICK, 0.04), box((0.9, 0.9, 0.25), (0.9, 0.6, 5.15), COND)]
out["M2"] = join(m, "M2")
# M3 Schreinerei
m = [box((3.4, 3.0, 2.2), (0, 0, 1.1), WL, 0.05)]
for k in range(6):
    m.append(box((0.06, 3.02, 2.1), (-1.5 + k * 0.6, 0, 1.1), WD))
m += [cyl(2.8, 1.4, (0, 0, 2.9), BLUE, 4, r2=0.05, rot=(0, 0, math.pi / 4)), box((1.0, 0.12, 1.3), (0, -1.52, 0.65), WD),
      box((0.6, 0.6, 0.1), (0, 0, 3.9), WL), box((0.6, 0.1, 0.6), (0, 0.25, 4.2), WL)]
for x in (-0.25, 0.25):
    for y in (-0.25, 0.25):
        m.append(box((0.06, 0.06, 0.35), (x, y, 3.7), WD))
out["M3"] = join(m, "M3")
# M4 Verkaufskiste
m = [box((2.4, 2.4, 1.6), (0, 0, 0.8), WL, 0.05)]
for k in range(4):
    m.append(box((2.45, 2.45, 0.1), (0, 0, 0.2 + k * 0.4), WD))
m += [box((0.15, 2.5, 1.65), (-1.15, 0, 0.82), METD), box((0.15, 2.5, 1.65), (1.15, 0, 0.82), METD), box((0.8, 0.1, 0.5), (0, -1.22, 1.0), GOLD)]
out["M4"] = join(m, "M4")
export(os.path.join(D, "..", "models", "fabrik.glb"))
for k, o in out.items():
    if not k.startswith("Halle"):
        render_icon(os.path.join(D, "..", "icons", "fab_" + k.lower() + ".png"), [o], 128, cam_dir=(1.0, -1.6, 0.9))
print("OK")
