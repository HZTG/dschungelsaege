# Update 194: die vier Tafel-Gruppen am Lagerfeuer. Hinter jeder Gruppe steht ein Pfosten mit Namensschild, davon laufen Wimpel zu beiden Enden.
# TafelTeam, TafelAufgaben, TafelErinnerung, TafelPost: Ursprung = Lagerfeuer (lagerplan.MITTE), Winkel wie im Plan (Osten 0, Süden 90).
# BrettTitel: Schildchen für das Zettel-Brett. FreundeSchild: Namensschild vom Freundes-Platz.
# Aufruf: tafeln.py [/ordner für Probebilder]
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
from math import radians
reset()
D = os.path.dirname(os.path.abspath(__file__))
WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23)); WL = mat("WoodLight", (0.82, 0.62, 0.38)); SEIL = mat("Seil", (0.85, 0.72, 0.48))
STEIN = mat("Stone", (0.62, 0.61, 0.57)); CREME = mat("TuchCreme", (0.96, 0.9, 0.74)); ROT = mat("ClothRot", (0.85, 0.28, 0.22)); GELB = mat("ClothGelb", (1.0, 0.78, 0.22))
LILA = mat("ClothLila", (0.6, 0.4, 0.85)); BLAU = mat("ClothBlau", (0.25, 0.5, 0.88)); MESS = mat("Messing", (0.85, 0.62, 0.25), 0.6, 0.4)
aus = []

def ort(r, a, h=0.0):
    a = radians(a); return (r * cos(a), -r * sin(a), h)

def pfosten(r, a, h, dick):
    x, y, _ = ort(r, a)
    o = [rohr([(x, y, 0), (x + 0.02, y, h * 0.5), (x, y, h)], [dick * 1.15, dick, dick * 0.9], WD, 7), dreh([(dick * 1.5, h - 0.03), (dick * 1.6, h + 0.04), (dick * 0.7, h + 0.12)], WM, 7, (x, y, 0))]
    return o + [dreh([(dick * 2.6, 0), (dick * 2.4, 0.09), (dick * 1.5, 0.15)], STEIN, 7, (x, y, 0))]

def zeichen(art):
    if art == "herz": return [form(herz(0.2), 0.12, (0, 0, 0.12), ROT)]
    if art == "stern": return [form(stern(0.25), 0.12, (0, 0, 0.16), GELB)]
    if art == "uhr": return [dreh([(0.17, -0.06), (0.17, -0.02), (0.13, 0.0), (0.03, 0.15), (0.13, 0.3), (0.17, 0.32), (0.17, 0.36)], LILA, 8), dreh([(0.19, -0.1), (0.19, -0.05)], MESS, 8), dreh([(0.19, 0.35), (0.19, 0.4)], MESS, 8)]
    return [box((0.5, 0.08, 0.32), (0, 0, 0.16), CREME, 0.02), form([(-0.23, 0.3), (0.23, 0.3), (0, 0.12)], 0.12, (0, 0, 0), BLAU), dreh([(0.05, -0.07), (0.05, 0.07)], ROT, 8, (0, 0, 0))]

def gruppe(name, farbe, schild, enden, art):
    """schild = (r, Winkel, Mitte vom Schild), enden = [(r, Winkel, Höhe), ...]"""
    r, a, h = schild
    o = pfosten(r, a, h + 0.2, 0.09)
    b = 2.5
    s = [form(schildform(b, 0.62), 0.09, (0, 0.13, h), WD), form(schildform(b - 0.12, 0.5), 0.12, (0, 0.14, h), WL)] + zeichen(art) 
    for t in s[2:]: t.location.z += h + 0.4; t.location.y += 0.1
    schieb(s, ort(r, a), (0, 0, radians(-a) + pi / 2))
    o += s
    for re, ae, he in enden:
        o += pfosten(re, ae, he, 0.065)
        p, q = Vector(ort(r, a, h - 0.05)), Vector(ort(re, ae, he - 0.08))
        o += wimpel(tuple(p), tuple(q), (farbe, CREME), n=max(4, round((q - p).length / 0.62)), durch=0.28, gr=0.3, seil=SEIL)
    aus.append(join(o, name))

gruppe("TafelTeam", ROT, (13.62, 129.6, 4.45), [(13.1, 102.9, 3.1), (12.75, 167.4, 4.0)], "herz")
gruppe("TafelAufgaben", GELB, (13.3, -132.3, 4.15), [(12.9, -103.2, 3.2), (12.6, -154, 3.0)], "stern")
gruppe("TafelErinnerung", LILA, (13.72, 61.7, 3.95), [(13.4, 77.9, 2.8), (13.3, 31.0, 3.4)], "uhr")
gruppe("TafelPost", BLAU, (12.95, -58.4, 3.5), [(12.95, -68.2, 2.9), (12.7, -43.2, 2.8)], "brief")

aus.append(join([box((1.5, 0.06, 0.24), (0, 0, 0), WD, 0.02), box((1.42, 0.08, 0.17), (0, 0, 0), WL, 0.02)], "BrettTitel"))
o = [t for s in (-1, 1) for t in (rohr([(s * 1.35, 0, 0), (s * 1.33, 0, 1.2), (s * 1.3, 0, 2.3)], [0.1, 0.085, 0.08], WD, 7), dreh([(0.24, 0), (0.22, 0.1), (0.14, 0.17)], STEIN, 7, (s * 1.35, 0, 0)))]
o += [form(schildform(3.1, 0.66), 0.1, (0, 0.06, 2.05), WD), form(schildform(2.96, 0.52), 0.13, (0, 0.07, 2.05), WL), form(herz(0.2), 0.13, (0, 0.04, 2.5), ROT)]
aus.append(join(o, "FreundeSchild"))
export(os.path.join(D, "..", "models", "tafeln.glb"), aus)
print("OK", {o.name: len(o.data.polygons) for o in aus})
if sys.argv[-1].startswith("/"):
    for t in aus: render_icon(sys.argv[-1] + "/%s.png" % t.name, [t], 500, cam_dir=(0.3, 1.7, 0.3) if t.name[0] != "T" else (0, 0.1, 1.7) )
