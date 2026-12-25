# Update 198: was die Bühne am Konzert-Bogen mit den Band-Sternen dazubekommt (buehne.gd): Lichterketten, Scheinwerfer, Vorhang, Nebelkiste,
# Funkentopf und der große Stern. Alles hängt am Bogen (Säulen bei x = 3.7, Unterkante 3.05). Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import glied, kugel
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
pi = math.pi
WM = mat("WoodMid", (0.64, 0.43, 0.25)); WD = mat("WoodDark", (0.42, 0.27, 0.15)); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); GOLDD = mat("GoldDunkel", (0.78, 0.52, 0.14), 0.4, 0.45); EISEN = mat("Eisen", (0.35, 0.34, 0.36), 0.5, 0.5); SEIL = mat("SeilDunkel", (0.25, 0.18, 0.12))
SAMT = mat("StoffSamt", (0.72, 0.12, 0.16)); SAMTD = mat("StoffSamtDunkel", (0.5, 0.07, 0.11)); LILA = mat("LackLila", (0.5, 0.3, 0.72)); TUERK = mat("LackTuerkis", (0.2, 0.68, 0.66)); SCHW = mat("LochDunkel", (0.1, 0.08, 0.08))
LICHT = mat("LampeGlow", (1.0, 0.92, 0.65), emit=(1.0, 0.78, 0.4))
LB = [mat("GlowRot", (1.0, 0.25, 0.2), emit=(0.55, 0.06, 0.04)), mat("GlowGelb", (1.0, 0.85, 0.35), emit=(0.6, 0.36, 0.03)), mat("GlowBlau", (0.25, 0.55, 1.0), emit=(0.03, 0.2, 0.6))]
out = []
def N(s, name, origin=(0, 0, 0)): out.append(join(s, name, origin=origin))
def rohr(p, r, m, n=6): return glied(p, [r] * len(p) if not isinstance(r, list) else r, m, n)
def stern(r, m, d, y=0, z=0):
    p = [((r if k % 2 == 0 else r * 0.46) * math.cos(pi / 2 + k * pi / 5), (r if k % 2 == 0 else r * 0.46) * math.sin(pi / 2 + k * pi / 5)) for k in range(10)]
    return prism(p, d, (0, y, z), m, 0.02, plane='XZ')
# Drei Girlanden in Bögen über die ganze Breite, Lämpchen in drei Farben (jede Farbe ein eigenes Teil, sie blinken im Takt)
def bogen(x0, x1, z0, tief, y): return [(x0 + (x1 - x0) * k / 10, y, z0 - tief * 4 * (k / 10) * (1 - k / 10)) for k in range(11)]
ketten = [bogen(-3.55, -1.2, 3.02, 0.5, 0.22), bogen(-1.2, 1.2, 3.02, 0.42, 0.22), bogen(1.2, 3.55, 3.02, 0.5, 0.22), bogen(-3.9, 0.0, 4.35, 0.62, 0.24), bogen(0.0, 3.9, 4.35, 0.62, 0.24)]
N([rohr(k, 0.018, SEIL, 5) for k in ketten], "KettenSeil")
orte = [p for k in ketten for p in k[1:-1]]
for f, nm in enumerate(("KettenRot", "KettenGelb", "KettenBlau")):
    N([ico(0.1, (x, y, z - 0.11), LB[f], 1, (1, 1, 1.25)) for i, (x, y, z) in enumerate(orte) if i % 3 == f] + [cyl(0.035, 0.05, (x, y, z - 0.015), WD, 6) for i, (x, y, z) in enumerate(orte) if i % 3 == f], nm)
# Scheinwerfer: Bügel fest, Topf dreht sich um den Ursprung, leuchtet nach unten
N([box((0.44, 0.06, 0.05), (0, 0, 0.3), EISEN, 0.01), cyl(0.03, 0.16, (0, 0, 0.38), EISEN, 6)] + [box((0.03, 0.05, 0.34), (q * 0.21, 0, 0.15), EISEN, 0.005) for q in (-1, 1)], "LampeBuegel")
N([cyl(0.13, 0.34, (0, 0, 0.0), LILA, 12, r2=0.09), cyl(0.18, 0.08, (0, 0, -0.18), GOLD, 12, r2=0.14), cyl(0.15, 0.02, (0, 0, -0.225), LICHT, 12), cyl(0.05, 0.05, (0, 0, 0.19), EISEN, 8)] + [cyl(0.025, 0.03, (q * 0.17, 0, 0), GOLD, 6, rot=(0, pi / 2, 0)) for q in (-1, 1)] + [box((0.012, 0.15, 0.12), (q * 0.13, 0.12, -0.25), SCHW, 0, rot=(0.5, 0, 0)) for q in (-0.5, 0.5)], "LampeTopf")
# Vorhang: Stange und eine Hälfte (Ursprung an der Säule, sie wird zum Zuziehen breiter)
N([cyl(0.045, 7.0, (0, -0.3, 2.98), GOLD, 8, rot=(0, pi / 2, 0)), ico(0.1, (-3.52, -0.3, 2.98), GOLD, 2), ico(0.1, (3.52, -0.3, 2.98), GOLD, 2)], "VorhangStange")
s = []
for k in range(7):
    x = 0.07 + k * 0.13
    s += [glied([(x, -0.3 + 0.05 * (k % 2), 2.98), (x, -0.3 + 0.07 * (k % 2), 1.6), (x * 1.04, -0.3 + 0.05 * (k % 2), 0.12)], [0.07, 0.085, 0.1], SAMT if k % 2 else SAMTD, 7), cyl(0.02, 0.06, (x, -0.3, 3.0), GOLD, 6)]
    s += [cyl(0.1, 0.1, (x * 1.04, -0.3 + 0.05 * (k % 2), 0.14), GOLD, 7)]
s += [box((0.98, 0.16, 0.16), (0.47, -0.29, 2.84), SAMTD, 0.03)]
N(s, "VorhangHaelfte")
N([rohr([(0.02, -0.18, 1.3), (0.35, -0.12, 1.16), (0.75, -0.16, 1.22), (0.98, -0.28, 1.32)], 0.045, GOLD), ico(0.08, (0.35, -0.1, 1.05), GOLD, 1), cyl(0.06, 0.2, (0.35, -0.1, 0.92), GOLDD, 8, r2=0.02)], "VorhangBand")
# Nebelkiste mit Kurbel und Trichter
N([box((0.5, 0.42, 0.36), (0, 0, 0.24), TUERK, 0.04), box((0.54, 0.46, 0.05), (0, 0, 0.44), GOLD, 0.01), cyl(0.09, 0.2, (0, 0.28, 0.26), GOLDD, 10, rot=(-pi / 2, 0, 0), r2=0.16), cyl(0.12, 0.02, (0, 0.38, 0.26), SCHW, 10, rot=(-pi / 2, 0, 0)), cyl(0.05, 0.2, (-0.14, -0.05, 0.55), EISEN, 8), cyl(0.09, 0.03, (-0.14, -0.05, 0.66), EISEN, 8)] + [cyl(0.07, 0.06, (x, y, 0.05), WD, 8, rot=(0, pi / 2, 0)) for x in (-0.2, 0.2) for y in (-0.14, 0.14)], "NebelKiste")
# Funkentopf auf dem Bogen
N([cyl(0.1, 0.22, (0, 0, 0.11), GOLD, 10, r2=0.17), cyl(0.18, 0.05, (0, 0, 0.23), LILA, 10), cyl(0.14, 0.02, (0, 0, 0.255), SCHW, 10), stern(0.07, GOLDD, 0.03, 0.15, 0.13)], "FunkenTopf")
# Der große Stern der Band, dreht sich über der Riesen-Gitarre
s = [stern(0.75, GOLD, 0.16), stern(0.52, LICHT, 0.24), cyl(0.05, 0.5, (0, 0, -0.75), EISEN, 8)]
for k in range(5):
    a = pi / 2 + k * 2 * pi / 5
    s.append(ico(0.07, (0.68 * math.cos(a), 0, 0.68 * math.sin(a)), LB[k % 3], 1, (1, 1.8, 1)))
N(s, "BandStern")
export(os.path.join(M, "buehne198.glb"), out)
if VOR:
    os.makedirs(VOR, exist_ok=True)
    for o in out: render_icon(os.path.join(VOR, o.name + ".png"), [o], 300, (0.5, 1.6, 0.3))
