# Update 147: große offene Hallen, in denen mehrere kleine Stationen nebeneinander stehen (lagerplan.gd HALLEN, hallen.gd).
# Je Halle ein Modell: Dielenboden, Rück- und Seitenwände, Pfosten zwischen den Buchten, Dach, großes Schild.
# Ursprung = Mitte am Boden, offene Vorderseite = Blender +Y (Godot -Z). Buchten: (Mitte x, Breite) aus scratch/plan147.
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from bau_kit import dach, giebel, laterne

M = os.path.join(os.path.dirname(__file__), "..", "models")
HALLEN = {
    "Werkstatthalle": (25.4, 6.4, [(-8.2, 7.0), (-2.2, 2.6), (1.9, 3.2), (6.1, 2.8), (10.2, 3.0)], ("RoofRed", (0.72, 0.33, 0.2), (0.56, 0.24, 0.15))),
    "Lagerhalle": (18.7, 6.0, [(-5.75, 5.2), (0.4, 4.7), (6.15, 4.4)], ("RoofGreen", (0.36, 0.56, 0.3), (0.27, 0.43, 0.23))),
    "Markthalle": (22.8, 6.4, [(-8.9, 3.0), (-4.2, 4.0), (1.5, 5.0), (7.8, 5.2)], ("RoofBlue", (0.27, 0.47, 0.68), (0.2, 0.36, 0.54))),
}
H = 4.0        # Traufe
FIRST = 5.9

reset()
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.42, 0.26, 0.14)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
PAPER = mat("Papier", (0.95, 0.89, 0.73)); SOCKEL = mat("Sockel", (0.52, 0.5, 0.47))
IRON = mat("IronDark", (0.27, 0.27, 0.3), 0.5, 0.5); GLUT = mat("Laternenlicht", (1.0, 0.8, 0.42), emit=(1.0, 0.66, 0.28))

for name, (w, d, buchten, (dn, d1, d2)) in HALLEN.items():
    rnd = random.Random(name)
    r = []
    X, Y = w / 2, d / 2
    # Boden: Steinrand und Dielen quer zur Halle
    r.append(box((w, d, 0.06), (0, 0, 0.03), SOCKEL))
    n = round(w / 0.62)
    for i in range(n):
        r.append(box((w / n - 0.05, d - 0.3, 0.05), (-X + w / n * (i + 0.5), 0, 0.075), WM if i % 3 else WL, 0.0))
    # Rückwand aus stehenden Brettern, unterschiedlich hoch gesägt; Luft unter der Traufe
    n = round(w / 0.55)
    for i in range(n):
        hh = 3.15 + rnd.choice((0, 0.08, 0.16))
        r.append(box((w / n - 0.04, 0.1, hh), (-X + w / n * (i + 0.5), -Y + 0.12, hh / 2 + 0.05), WM if rnd.random() < 0.7 else WL))
    for z in (0.7, 2.6):
        r.append(box((w, 0.08, 0.18), (0, -Y + 0.21, z), WD))
    # Seitenwände: hinten halb geschlossen
    for s in (-1, 1):
        m = 6
        for i in range(m):
            l = (d * 0.62) / m
            r.append(box((0.1, l - 0.04, 3.2), (s * (X - 0.12), -Y + l * (i + 0.5) + 0.1, 1.65), WM if i % 2 else WL))
        r.append(box((0.14, d * 0.62, 0.18), (s * (X - 0.12), -Y + d * 0.31, 3.2), WD))
    # Pfosten vorn: an den Enden und zwischen den Buchten
    px = [-X + 0.2] + [((a[0] + a[1] / 2) + (b[0] - b[1] / 2)) / 2 for a, b in zip(buchten, buchten[1:])] + [X - 0.2]
    for x in px:
        r.append(box((0.32, 0.32, H), (x, Y - 0.25, H / 2), WD, 0.03))
        r.append(box((0.52, 0.52, 0.3), (x, Y - 0.25, 0.15), SOCKEL, 0.04))
        r.append(box((0.24, 0.24, H), (x, -Y + 0.3, H / 2), WD, 0.02))
        r.append(box((0.2, d - 0.3, 0.24), (x, 0, H - 0.1), WD, 0.02))
        for s in (-1, 1):  # Kopfbänder
            if abs(x + s * 0.6) < X:
                r.append(box((0.14, 0.14, 1.0), (x + s * 0.36, Y - 0.25, H - 0.5), WM, 0.01, rot=(0, s * 0.75, 0)))
    r.append(box((w + 0.3, 0.34, 0.32), (0, Y - 0.25, H + 0.08), WD, 0.03))
    r.append(box((w + 0.3, 0.26, 0.28), (0, -Y + 0.3, H + 0.06), WD, 0.03))
    # Dach mit Schindeln, Giebel aus Brettern
    R1, R2 = mat(dn, d1), mat(dn + "Dark", d2)
    prof = [(Y + 0.45, H - 0.02), (0.0, FIRST)]
    r += dach(w + 0.9, prof, R1, R2, WD, reihe=0.7, seed=len(name))
    for s in (-1, 1):
        r.append(giebel([(Y, H + 0.1), (0.0, FIRST)], s * (X - 0.1), WL, 0.12, rein=0.05))
    # großes Schild auf dem Dach: zwei Pfosten, helles Brett
    sb = 7.6
    for s in (-1, 1):
        r.append(box((0.22, 0.22, 2.3), (s * (sb / 2 - 0.5), Y - 0.55, H + 1.35), WD, 0.02))
    r.append(box((sb + 0.3, 0.16, 1.5), (0, Y - 0.38, H + 1.75), WD, 0.04))
    r.append(box((sb, 0.08, 1.2), (0, Y - 0.29, H + 1.75), PAPER, 0.02))
    r.append(box((sb + 0.7, 0.5, 0.14), (0, Y - 0.38, H + 2.56), R2, 0.03))
    # je Bucht ein hängendes Namensbrett unter dem Balken
    for x, b in buchten:
        bb = min(b + 0.5, 3.6)
        for s in (-1, 1):
            r.append(box((0.05, 0.05, 0.35), (x + s * (bb / 2 - 0.25), Y - 0.25, H - 0.2), IRON))
        r.append(box((bb + 0.14, 0.1, 0.92), (x, Y - 0.25, H - 0.78), WD, 0.02))
        r.append(box((bb, 0.14, 0.78), (x, Y - 0.25, H - 0.78), PAPER, 0.01))
    for x in px[1:-1]:
        r += laterne(x, Y - 0.1, 2.55, IRON, GLUT, 0.35)
    join(r, name)
export(os.path.join(M, "hallen.glb"))
