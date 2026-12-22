# Update 86 Kleiderschrank (Adrian: "nen kleiderschrank fuer die kleidung outfits"): rustikaler Holzfaeller-Schrank,
# zwei Tueren (Ursprung = Scharnier, damit sie im Spiel aufschwingen), innen Karohemden und Huete, daneben ein Standspiegel.
# Blender: z oben, Front +Y (im Spiel -Z).
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
WOOD = mat("Wood", (0.6, 0.38, 0.2)); WDD = mat("WoodDark", (0.36, 0.21, 0.1)); WL = mat("WoodLight", (0.78, 0.56, 0.32))
IRON = mat("Iron", (0.3, 0.3, 0.33), 0.7, 0.45); GOLD = mat("Gold", (1.0, 0.75, 0.2), 0.9, 0.3)
RED = mat("Karo", (0.78, 0.14, 0.1)); GRN = mat("KaroGruen", (0.2, 0.48, 0.22)); BLU = mat("KaroBlau", (0.2, 0.32, 0.65))
BLK = mat("Schwarz", (0.08, 0.08, 0.1)); GLAS = mat("Spiegel", (0.75, 0.88, 0.95), 1.0, 0.05)
W, T, H = 2.0, 0.9, 2.6

# ---- Korpus: Rueckwand, Seiten, Boden, Deckel mit Krone, Fuesse
k = [box((W, 0.08, H), (0, -T / 2 + 0.04, H / 2 + 0.15), WDD),
     box((0.1, T, H), (-W / 2 + 0.05, 0, H / 2 + 0.15), WOOD, 0.01),
     box((0.1, T, H), (W / 2 - 0.05, 0, H / 2 + 0.15), WOOD, 0.01),
     box((W, T, 0.1), (0, 0, 0.2), WOOD),
     box((W + 0.16, T + 0.14, 0.14), (0, 0, H + 0.2), WDD, 0.02),
     box((W + 0.04, T + 0.06, 0.1), (0, 0, H + 0.32), WOOD, 0.02),
     box((W, 0.06, 0.08), (0, -0.05, 1.55), WDD),  # Fach-Brett
     box((W - 0.2, T - 0.1, 0.05), (0, 0, 2.15), WL)]
for sx in (-1, 1):
    for sy in (-1, 1):
        k.append(box((0.14, 0.14, 0.16), (sx * (W / 2 - 0.08), sy * (T / 2 - 0.08), 0.07), WDD, 0.02, taper=(1.2, 1.2)))
# Krone: zwei gekreuzte Aexte aus Holz
for s in (-1, 1):
    k.append(box((0.06, 0.05, 0.75), (0, T / 2 - 0.05, H + 0.62), WL, 0.01, rot=(0, s * 0.7, 0)))
    k.append(prism([(0.0, 0.0), (0.22 * s, 0.06), (0.26 * s, 0.24), (0.04 * s, 0.2)], 0.06,
                   loc=(s * 0.18, T / 2 - 0.05, H + 0.82), m=IRON, plane='XZ'))
k.append(box((0.5, 0.05, 0.16), (0, T / 2, H + 0.38), WDD, 0.01))
# Kleiderstange mit Karohemden
k.append(cyl(0.025, W - 0.24, (0, -0.05, 2.0), IRON, rot=(0, 1.5708, 0)))
for i, m in enumerate([RED, GRN, RED, BLU, RED]):
    x = -0.62 + i * 0.31
    k.append(box((0.03, 0.03, 0.12), (x, -0.05, 1.93), IRON))
    k.append(box((0.08, 0.5, 0.62), (x, -0.05, 1.55), m, 0.02, taper=(1.0, 1.15)))
    k.append(box((0.085, 0.51, 0.05), (x, -0.05, 1.45), BLK))  # Karo-Streifen
    k.append(box((0.085, 0.51, 0.05), (x, -0.05, 1.65), BLK))
# Huete oben im Fach
for i, (m, r) in enumerate([(RED, 0.18), (WDD, 0.22), (GRN, 0.17)]):
    x = -0.55 + i * 0.55
    k.append(cyl(r, 0.04, (x, 0, 2.2), m, 10))
    k.append(cyl(r * 0.65, 0.18, (x, 0, 2.31), m, 10, r2=r * 0.55))
schrank = join(k, "Schrank")

# ---- Tueren: Ursprung am Scharnier (aussen), Front +Y
def tuer(sx, name):
    w = W / 2 - 0.06
    cx = sx * (W / 2 - 0.05 - w / 2)
    y = T / 2 + 0.02
    p = [box((w, 0.06, H - 0.2), (cx, y, H / 2 + 0.15), WOOD, 0.012)]
    for z in (0.55, 1.35, 2.15):  # aufgesetzte Leisten
        p.append(box((w - 0.16, 0.03, 0.08), (cx, y + 0.04, z), WDD))
    p.append(box((0.08, 0.03, H - 0.5), (cx + sx * (w / 2 - 0.1), y + 0.04, H / 2 + 0.15), WDD))
    p.append(box((0.08, 0.03, H - 0.5), (cx - sx * (w / 2 - 0.1), y + 0.04, H / 2 + 0.15), WDD))
    for z in (0.5, 2.2):  # Eisenbaender
        p.append(box((0.36, 0.035, 0.07), (sx * (W / 2 - 0.22), y + 0.05, z), IRON, 0.01))
    p.append(ico(0.05, (cx - sx * (w / 2 - 0.12), y + 0.09, 1.3), GOLD))  # Knauf
    # Mondsichel-Ausschnitt angedeutet
    p.append(box((0.16, 0.02, 0.16), (cx, y + 0.045, 2.35), BLK, rot=(0, 0.785, 0)))
    return join(p, name, origin=(sx * (W / 2 - 0.02), y, 0))

tl = tuer(-1, "TuerL")
tr = tuer(1, "TuerR")

# ---- Standspiegel (rechts daneben)
sp = [box((0.08, 0.08, 1.9), (W / 2 + 0.75, 0.1, 1.05), WOOD, 0.01),
      box((0.08, 0.08, 1.9), (W / 2 + 1.55, 0.1, 1.05), WOOD, 0.01),
      box((0.88, 0.1, 0.1), (W / 2 + 1.15, 0.1, 2.0), WDD, 0.01),
      box((0.88, 0.1, 0.1), (W / 2 + 1.15, 0.1, 0.4), WDD, 0.01),
      box((0.72, 0.03, 1.5), (W / 2 + 1.15, 0.13, 1.2), GLAS),
      box((1.1, 0.5, 0.08), (W / 2 + 1.15, 0.1, 0.04), WDD, 0.02)]
spiegel = join(sp, "Spiegel")
export(os.path.join(M, "kleiderschrank.glb"), [schrank, tl, tr, spiegel])
render_icon(os.path.join(D, "..", "icons", "st_schrank.png"), [schrank, tl, tr, spiegel], 128, cam_dir=(0.9, 2.0, 0.9))
print("ok")
