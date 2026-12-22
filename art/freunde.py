# Update 63 Mit Freunden 2: ein Paket zum Auspacken (der Geschenke-Baum steht in art/wohnen.py, GBaum).
# Blender: z oben, Front +Y (Godot -Z). Objekte: Paket (Ursprung Boden), PaketDeckel (sitzt auf dem Paket).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.9, 0.3); RED = mat("Rot", (0.88, 0.2, 0.2))


# ---- Paket (0.6 m) mit Schleife; Deckel separat zum Aufklappen
def paket(name, w, h, m, band):
    p = [box((w, w, h), (0, 0, h / 2), m, 0.01), box((0.1, w + 0.01, h + 0.01), (0, 0, h / 2), band), box((w + 0.01, 0.1, h + 0.01), (0, 0, h / 2), band)]
    return join(p, name)
pk = paket("Paket", 0.6, 0.42, RED, GOLD)
d = [box((0.66, 0.66, 0.12), (0, 0, 0.06), RED, 0.01), box((0.1, 0.67, 0.13), (0, 0, 0.06), GOLD), box((0.67, 0.1, 0.13), (0, 0, 0.06), GOLD)]
for sx in (-1, 1):
    d.append(ico(0.11, (sx * 0.1, 0, 0.17), GOLD, 1, (1.2, 0.5, 0.7)))
deckel = join(d, "PaketDeckel")

export(os.path.join(M, "freunde.glb"), [pk, deckel])
