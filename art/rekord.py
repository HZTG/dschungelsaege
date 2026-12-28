# Update 198: Rekord-Tafel neben den großen Spaß-Dingen (spassrekorde.gd). Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
pi = math.pi
WL = mat("WoodLight", (0.8, 0.58, 0.35)); WM = mat("WoodMid", (0.64, 0.43, 0.25)); WD = mat("WoodDark", (0.42, 0.27, 0.15)); FELD = mat("TafelDunkel", (0.3, 0.18, 0.09))
ROT = mat("LackRot", (0.83, 0.24, 0.18)); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); SILBER = mat("SilberHell", (0.82, 0.85, 0.9), 0.4, 0.35); BRONZE = mat("BronzeWarm", (0.78, 0.45, 0.22), 0.4, 0.45); LEER = mat("KerbeDunkel", (0.22, 0.13, 0.07))
out = []
def N(s, name, origin=(0, 0, 0)): out.append(join(s, name, origin=origin))
def stern(r, x, y, z, m, d=0.03):
    p = []
    for k in range(10):
        a = pi / 2 + k * pi / 5; q = r if k % 2 == 0 else r * 0.45
        p.append((q * math.cos(a), q * math.sin(a)))
    return prism(p, d, (x, y, z), m, 0.004, plane='XZ')
# Zwei Pfosten, dunkles Feld für die Schrift, Leiste mit drei Haken, kleines Dach mit Pokal
s = [box((0.12, 0.12, 1.95), (q * 0.68, 0, 0.97), WD, 0.02) for q in (-1, 1)]
s += [box((1.3, 0.07, 0.72), (0, 0, 1.42), FELD, 0.01), box((1.42, 0.12, 0.08), (0, 0.01, 1.8), WL, 0.02), box((1.42, 0.12, 0.08), (0, 0.01, 1.04), WL, 0.02), box((1.3, 0.09, 0.42), (0, 0, 0.77), WM, 0.02)]
s += [box((0.98, 0.34, 0.06), (q * 0.4, 0, 2.1), ROT, 0.015, rot=(0, q * 0.42, 0)) for q in (-1, 1)]
s += [cyl(0.03, 0.07, (x, 0.07, 0.93), GOLD, 6, rot=(pi / 2, 0, 0)) for x in (-0.4, 0, 0.4)] + [cyl(0.135, 0.02, (x, 0.05, 0.74), LEER, 14, rot=(pi / 2, 0, 0)) for x in (-0.4, 0, 0.4)]
s += [cyl(0.05, 0.12, (0, 0, 2.33), GOLD, 8, r2=0.02), cyl(0.05, 0.2, (0, 0, 2.47), GOLD, 10, r2=0.13), cyl(0.09, 0.03, (0, 0, 2.27), GOLD, 10)]
N(s, "RekordTafel")
for nm, m in (("RekordBronze", BRONZE), ("RekordSilber", SILBER), ("RekordGold", GOLD)):
    N([prism([(-0.07, 0.2), (0.07, 0.2), (0.045, 0.06), (-0.045, 0.06)], 0.02, (0, 0.0, 0), ROT, 0, plane='XZ'), cyl(0.125, 0.035, (0, 0, -0.02), m, 16, rot=(pi / 2, 0, 0), bevel=0.008), stern(0.085, 0, 0.025, -0.02, m)], nm)
export(os.path.join(M, "rekord.glb"), out)
if VOR:
    os.makedirs(VOR, exist_ok=True)
    for o in out: render_icon(os.path.join(VOR, o.name + ".png"), [o], 300, (0.5, 1.6, 0.4))
