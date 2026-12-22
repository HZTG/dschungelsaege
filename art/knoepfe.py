# Handy-Knöpfe (touch.gd): Bilder für alles, was am PC nur eine Taste hat. Nur PNGs, Blick gerade von vorne leicht von oben.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
I = os.path.join(os.path.dirname(__file__), "..", "icons")
GOLD = mat("KGold", (1.0, 0.75, 0.22)); GRUEN = mat("KGruen", (0.42, 0.8, 0.28)); ROT = mat("KRot", (0.9, 0.25, 0.18)); CREME = mat("KCreme", (0.97, 0.9, 0.75))
HAUT = mat("KHaut", (0.95, 0.68, 0.48)); STOFF = mat("KStoff", (0.8, 0.18, 0.14)); HOLZ = mat("KHolz", (0.62, 0.38, 0.18)); STAHL = mat("KStahl", (0.55, 0.6, 0.66)); GLAS = mat("KGlas", (0.6, 0.9, 1.0), emit=(0.15, 0.35, 0.45))
LEDER = mat("KLeder", (0.55, 0.32, 0.16)); SOHLE = mat("KSohle", (0.25, 0.15, 0.08))


def pfeil(a, m, r0=0.0, r1=1.0, b=0.17, k=0.42):  # Pfeil in der Bildebene, Richtung a
    p = [(r0, -b), (r1 - k, -b), (r1 - k, -k), (r1, 0), (r1 - k, k), (r1 - k, b), (r0, b)]
    return prism([(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) for x, y in p], 0.26, m=m, bevel=0.04, plane='XZ')


def bogen(a0, a1, r, b, m):
    n = 14
    w = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
    return prism([(math.cos(a) * (r + b), math.sin(a) * (r + b)) for a in w] + [(math.cos(a) * (r - b), math.sin(a) * (r - b)) for a in reversed(w)], 0.26, m=m, bevel=0.03, plane='XZ')


def schuh(x, z, d):  # Sohlenabdruck
    q = lambda pts: [(x + (a * math.cos(d) - b * math.sin(d)), z + (a * math.sin(d) + b * math.cos(d))) for a, b in pts]
    return [prism(q([(-0.2, -0.05), (-0.26, 0.3), (-0.16, 0.56), (0.08, 0.6), (0.24, 0.38), (0.2, -0.05)]), 0.16, m=CREME, bevel=0.03, plane='XZ'),
            prism(q([(-0.16, -0.5), (-0.18, -0.2), (0.17, -0.2), (0.15, -0.5)]), 0.16, m=CREME, bevel=0.03, plane='XZ')]


b = {}
b["kn_springen"] = [pfeil(math.pi / 2, GRUEN, 0.0, 1.15, 0.2, 0.5), box((0.95, 0.4, 0.16), (0, 0, -0.2), HOLZ, 0.04), box((0.7, 0.3, 0.1), (0, 0, -0.4), GOLD, 0.03)]
hand = [box((0.62, 0.3, 0.6), (0, 0, 0), HAUT, 0.08), box((0.66, 0.36, 0.3), (0, 0, -0.42), STOFF, 0.05), box((0.17, 0.24, 0.42), (-0.42, 0, 0.12), HAUT, 0.05, rot=(0, -0.7, 0))]
for i, h in enumerate((0.36, 0.46, 0.42, 0.3)):
    hand.append(box((0.135, 0.24, h), (-0.235 + i * 0.157, 0, 0.27 + h / 2), HAUT, 0.05))
b["kn_benutzen"] = hand
b["kn_schleichen"] = schuh(-0.32, -0.25, 0.12) + schuh(0.32, 0.3, -0.12)
b["kn_lupe"] = [bogen(0, math.tau * 0.999, 0.52, 0.1, GOLD), cyl(0.45, 0.08, (0, 0.02, 0), GLAS, 20, rot=(math.pi / 2, 0, 0)), box((0.22, 0.22, 0.75), (0.68, 0, -0.68), HOLZ, 0.05, rot=(0, -math.pi / 4, 0)), box((0.07, 0.1, 0.3), (-0.16, -0.05, 0.14), CREME, 0.02, rot=(0, math.pi / 4, 0))]
b["kn_mehr"] = [box((0.5, 0.22, 0.5), (x, 0, z), m, 0.06) for x, z, m in ((-0.3, 0.3, GOLD), (0.3, 0.3, GRUEN), (-0.3, -0.3, ROT), (0.3, -0.3, GLAS))]
b["kn_umziehen"] = [pfeil(i * math.pi / 2, GOLD, 0.42, 1.05, 0.13, 0.32) for i in range(4)] + [box((0.46, 0.34, 0.34), (0, 0, -0.08), HOLZ, 0.03), prism([(-0.34, 0.08), (0.34, 0.08), (0, 0.38)], 0.44, m=ROT, bevel=0.03, plane='XZ')]
b["kn_drehen"] = [bogen(0.5, 5.4, 0.62, 0.14, GOLD), prism([(0.18, 0.12), (0.98, 0.1), (0.62, 0.72)], 0.32, m=GOLD, bevel=0.03, plane='XZ')]
b["kn_weg"] = [box((0.3, 0.26, 1.5), (0, 0.02 * s, 0), ROT, 0.05, rot=(0, s * math.pi / 4, 0)) for s in (1, -1)]
b["kn_fertig"] = [prism([(-0.75, 0.05), (-0.5, 0.3), (-0.2, 0.0), (0.5, 0.7), (0.75, 0.45), (-0.2, -0.5)], 0.28, m=GRUEN, bevel=0.04, plane='XZ')]
b["kn_zurueck"] = [pfeil(math.pi, GOLD, -0.6, 0.8, 0.2, 0.55)]
teile = {n: join(t, n) for n, t in b.items()}
for n, o in teile.items():
    render_icon(os.path.join(I, n + ".png"), [o], 128, cam_dir=(0.25, -2.0, 0.35))
