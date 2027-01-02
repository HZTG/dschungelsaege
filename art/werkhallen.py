# Update 149: Werkstatthalle (Petrol, Sägezahn-Dach, Riesen-Sägeblatt und Riesen-Axt) und Lagerhalle (Rundstämme, Grasdach,
# Riesen-Stammenden). Vorher standen beide als Zwillinge der Markthalle in hallen.py. Boden, Pfosten, Buchten und Schilder
# stehen genau wie dort (hallen.gd). Ursprung = Mitte am Boden, offene Vorderseite = Blender +Y. -> models/werkhallen.glb
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from werk_kit import *
from bau_kit import laterne

D = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(D, "..", "models")
VORSCHAU = sys.argv[1] if len(sys.argv) > 1 else ""
H = 4.0
reset()
WL = mat("WoodLight", (0.84, 0.62, 0.36)); WD = mat("WoodDark", (0.42, 0.26, 0.14)); WM = mat("WoodMid", (0.66, 0.44, 0.25))
PAPER = mat("Papier", (0.95, 0.89, 0.73)); SOCKEL = mat("SteinSockel", (0.56, 0.55, 0.55)); IRON = mat("IronDark", (0.27, 0.27, 0.3), 0.5, 0.5)
GLUT = mat("Laternenlicht", (1.0, 0.8, 0.42), emit=(1.0, 0.66, 0.28)); STAHL = mat("StahlHell", (0.8, 0.84, 0.88), 0.4, 0.4); SCHNEIDE = mat("StahlSchneide", (0.95, 0.97, 1.0), 0.3, 0.3)
ROT = mat("StielRot", (0.9, 0.28, 0.16)); GELB = mat("BlechGelb", (1.0, 0.76, 0.18))
PETROL = mat("WoodPetrol", (0.12, 0.52, 0.56)); PETROL2 = mat("WoodPetrolHell", (0.2, 0.64, 0.66)); BLECH = mat("BlechPetrol", (0.1, 0.45, 0.52)); BLECH2 = mat("BlechPetrolHell", (0.17, 0.58, 0.63))
CREME = mat("WoodCreme", (0.96, 0.88, 0.7)); GLAS = mat("GlasWarm", (1.0, 0.9, 0.6), emit=(0.45, 0.33, 0.12))
BARK = mat("BarkLog", (0.52, 0.33, 0.19)); BARK2 = mat("BarkLogHell", (0.62, 0.41, 0.24)); STIRN = mat("StirnholzEnd", (0.96, 0.78, 0.48)); RING = mat("StirnholzRing", (0.76, 0.52, 0.28))
GRAS = mat("GrasDach", (0.42, 0.74, 0.26)); GRAS2 = mat("GrasDachHell", (0.56, 0.84, 0.32)); GRAS3 = mat("GrasDachTief", (0.3, 0.6, 0.24)); ERDE = mat("ErdeDach", (0.45, 0.31, 0.2))
PINK = mat("BluetePink", (1.0, 0.5, 0.66)); WEISS = mat("BlueteWeiss", (1.0, 0.98, 0.92))


def pfosten_x(w, buchten):
    X = w / 2
    return [-X + 0.2] + [((a[0] + a[1] / 2) + (b[0] - b[1] / 2)) / 2 for a, b in zip(buchten, buchten[1:])] + [X - 0.2]


def schilder(Y, buchten, holz, dach, sb=7.6, mx=0.0):
    """großes Schild auf dem Dach (Breite sb, Mitte mx) und je Bucht ein Brett: dort sitzt die Schrift aus hallen.gd"""
    r = []
    for s in (-1, 1):
        r += [cyl(0.14, 2.7, (mx + s * (sb / 2 + 0.25), Y - 0.45, H + 1.5), holz, 8), ico(0.2, (mx + s * (sb / 2 + 0.25), Y - 0.45, H + 2.9), GELB)]
    r += [box((sb + 0.3, 0.16, 1.5), (mx, Y - 0.38, H + 1.75), holz, 0.06), box((sb, 0.08, 1.2), (mx, Y - 0.29, H + 1.75), PAPER, 0.02)]
    r.append(haut([(mx - sb / 2 - 0.5, H + 2.45), (mx - sb / 4, H + 2.72), (mx, H + 2.82), (mx + sb / 4, H + 2.72), (mx + sb / 2 + 0.5, H + 2.45)], Y - 0.68, Y - 0.08, dach, 0.13, "y"))
    for x, b in buchten:
        bb = min(b + 0.5, 3.6)
        for s in (-1, 1):
            r.append(box((0.05, 0.05, 0.35), (x + s * (bb / 2 - 0.25), Y - 0.25, H - 0.2), IRON))
        r += [box((bb + 0.16, 0.1, 0.94), (x, Y - 0.25, H - 0.78), holz, 0.03), box((bb, 0.14, 0.78), (x, Y - 0.25, H - 0.78), PAPER, 0.01)]
    return r


def innenlampen(buchten):
    """über jeder Bucht eine Lampe mit weißem Schirm, das Licht dazu macht hallen.gd"""
    r = []
    for x, b in buchten:
        r += [cyl(0.03, 0.5, (x, -0.2, H - 0.25), IRON, 5), cyl(0.42, 0.22, (x, -0.2, H - 0.58), CREME, 10, r2=0.16), ico(0.19, (x, -0.2, H - 0.7), GLUT)]
    return r


def spitzhacke(l, loc, w=-0.1):
    """Riesen-Spitzhacke in der XZ-Ebene: Stiel nach unten, gebogener Kopf mit zwei hellen Spitzen"""
    x, y, z = loc; t = z + l * 0.4; b = 1.75
    bogen = [(b * sin(a) / sin(1.0), 0.95 * (cos(a) - 1) / (1 - cos(1.0))) for a in [-1 + i / 4 for i in range(9)]]
    innen = [(px * 0.97, pz - 0.72 * (1 - abs(px) / b) - 0.04) for px, pz in bogen]
    o = [box((0.26, 0.26, l), (x, y, z), ROT, 0.04), box((0.36, 0.34, 0.5), (x, y, z - l * 0.43), GELB, 0.04), box((0.56, 0.5, 0.75), (x, y, t - 0.05), GELB, 0.06)]
    for i in range(8):
        q = [bogen[i], bogen[i + 1], innen[i + 1], innen[i]]
        o.append(prism([(px, pz + 0.2) for px, pz in q], 0.44 if 1 < i < 6 else 0.3, (x, y, t), STAHL if 1 < i < 6 else SCHNEIDE, plane="XZ"))
    return dreh(o, w, loc)


def kettensaege(loc):
    """Riesen-Kettensäge, das Schwert zeigt schräg nach oben"""
    x, y, z = loc; g = 2.9
    schwert = [(0.5, -0.34), (g, -0.34), (g + 0.28, -0.2), (g + 0.38, 0.0), (g + 0.28, 0.2), (g, 0.34), (0.5, 0.34)]
    o = [prism(schwert, 0.16, loc, STAHL, plane="XZ"), box((g - 0.9, 0.2, 0.16), (x + g / 2 + 0.3, y, z), ROT, 0.02),
         box((1.6, 0.62, 1.15), (x - 0.25, y, z), ROT, 0.16), box((0.7, 0.7, 0.7), (x - 0.45, y, z - 0.05), IRON, 0.1), cyl(0.27, 0.78, (x - 0.45, y, z - 0.05), GELB, 10, (pi / 2, 0, 0)),
         box((0.16, 0.66, 0.9), (x + 0.42, y, z + 0.8), IRON, 0.05, rot=(0, -0.25, 0)), box((1.0, 0.24, 0.2), (x - 0.35, y, z + 1.05), IRON, 0.06), box((0.2, 0.24, 0.6), (x - 0.8, y, z + 0.78), IRON, 0.05),
         box((0.22, 0.26, 0.9), (x - 1.45, y, z), IRON, 0.06), box((0.6, 0.26, 0.2), (x - 1.2, y, z + 0.42), IRON, 0.05), box((0.6, 0.26, 0.2), (x - 1.2, y, z - 0.42), IRON, 0.05)]
    for i in range(7):   # Zähne oben und unten
        for s in (-1, 1):
            o.append(prism([(-0.14, 0.0), (0.14, 0.0), (0.1 * s, 0.24 * s)], 0.2, (x + 0.8 + i * 0.34, y, z + s * 0.34), SCHNEIDE, plane="XZ"))
    return dreh(o, -0.72, loc)


# ================================================================ Werkstatthalle
def werkstatt():
    w, d = 25.4, 6.4
    buchten = [(-8.2, 7.0), (-2.2, 2.6), (1.9, 3.2), (6.1, 2.8), (10.2, 3.0)]
    X, Y = w / 2, d / 2
    r = [box((w, d, 0.06), (0, 0, 0.03), SOCKEL)]
    n = 41
    for i in range(n):
        r.append(box((w / n - 0.05, d - 0.3, 0.05), (-X + w / n * (i + 0.5), 0, 0.075), WM if i % 3 else WL))
    r += bretter(-X, X, -Y + 0.12, 0.05, 3.3, [CREME, WL, CREME], 0.62, dick=0.12)
    for z in (0.7, 2.6):
        r.append(box((w, 0.08, 0.18), (0, -Y + 0.22, z), PETROL2))
    for s in (-1, 1):
        r += bretter(-Y + 0.1, -Y + 0.1 + d * 0.62, s * (X - 0.12), 0.05, 3.3, [PETROL2, PETROL], 0.62, quer=True, dick=0.12)
        r.append(box((0.18, d * 0.62, 0.2), (s * (X - 0.12), -Y + d * 0.31, 3.3), CREME, 0.03))
    px = pfosten_x(w, buchten)
    for x in px:
        r += [box((0.32, 0.32, H), (x, Y - 0.25, H / 2), PETROL, 0.05), box((0.54, 0.54, 0.3), (x, Y - 0.25, 0.15), SOCKEL, 0.05), box((0.4, 0.4, 0.14), (x, Y - 0.25, 1.1), GELB, 0.03),
              box((0.24, 0.24, H), (x, -Y + 0.3, H / 2), PETROL), box((0.2, d - 0.3, 0.24), (x, 0, H - 0.1), PETROL)]
        for s in (-1, 1):
            if abs(x + s * 0.6) < X:
                r.append(box((0.14, 0.14, 1.0), (x + s * 0.36, Y - 0.25, H - 0.5), CREME, rot=(0, s * 0.75, 0)))
    r += [box((w + 0.3, 0.36, 0.34), (0, Y - 0.25, H + 0.08), CREME, 0.05), box((w + 0.3, 0.26, 0.28), (0, -Y + 0.3, H + 0.06), CREME)]
    # Sägezahn-Dach: sechs gebogene Bleche, dazwischen stehende Fenster
    n = 6; b = (w + 0.5) / n
    for i in range(n):
        x0 = -(w + 0.5) / 2 + b * i
        prof = [(x0 - 0.12, H + 2.15), (x0 + b * 0.22, H + 1.98), (x0 + b * 0.5, H + 1.5), (x0 + b * 0.78, H + 0.8), (x0 + b + 0.1, H + 0.16)]
        r += bahnen(prof, -Y - 0.35, Y - 0.5, [BLECH, BLECH2], 7, 0.1, "y", 0.06)
        for y in (-Y + 0.1, Y - 0.75):
            r.append(prism([(x0 + 0.05, H + 0.2), (x0 + b, H + 0.2), (x0 + b * 0.78, H + 0.76), (x0 + b * 0.5, H + 1.44), (x0 + b * 0.22, H + 1.9), (x0 + 0.05, H + 2.05)], 0.12, (0, y, 0), CREME if i % 2 else PETROL2, plane="XZ"))
            r.append(cyl(0.42, 0.2, (x0 + b * 0.3, y, H + 0.95), GLAS, 10, (pi / 2, 0, 0)))
            r.append(cyl(0.54, 0.16, (x0 + b * 0.3, y, H + 0.95), PETROL if i % 2 else CREME, 10, (pi / 2, 0, 0)))
        r += [box((0.1, d - 1.1, 1.5), (x0 + 0.02, -0.3, H + 1.15), GLAS), box((0.18, d - 0.9, 0.16), (x0, -0.3, H + 0.34), CREME)]
        for k in range(6):
            r.append(box((0.18, 0.12, 1.75), (x0, -Y + 0.35 + k * 1.02, H + 1.15), CREME))
    # Runde 224: über jeder Bucht steht riesig, was man dort bekommt (von der Straße aus zu erkennen): Hammer und Schraubenschlüssel,
    # Axt, Kettensäge, Spitzhacke, Sägeblatt (eigenes Teil, dreht sich)
    y = Y - 0.3
    r += hammer(4.0, (-11.0, y + 0.15, H + 2.0), ROT, STAHL, GELB, -0.5) + schraubenschluessel(3.9, (-11.0, y - 0.2, H + 2.0), GELB, STAHL, 0.55)
    r += axt(4.6, (-2.5, y, H + 2.35), ROT, STAHL, SCHNEIDE, GELB, 0.12) + kettensaege((1.9, y, H + 1.25)) + spitzhacke(4.6, (6.0, y, H + 2.5))
    for x in (-11.0, -2.3, 1.2, 6.0):
        r.append(box((1.0, 0.5, 0.5), (x, y - 0.1, H + 0.4), PETROL, 0.06))
    r += [box((0.3, 0.6, 3.0), (10.2, Y - 0.62, H + 1.5), PETROL, 0.05), cyl(0.2, 0.9, (10.2, Y - 0.35, H + 2.3), IRON, 8, (pi / 2, 0, 0))]
    r += schilder(Y, buchten, PETROL, BLECH2, 4.2, -6.6)
    for x in px[1:-1]:
        r += laterne(x, Y - 0.1, 2.55, IRON, GLUT, 0.35)
    r += innenlampen(buchten)
    return join(r, "Werkstatthalle")


# ================================================================ Lagerhalle
def lager():
    w, d = 18.7, 6.0
    buchten = [(-5.75, 5.2), (0.4, 4.7), (6.15, 4.4)]
    X, Y = w / 2, d / 2; rnd = random.Random(5)
    r = [box((w, d, 0.06), (0, 0, 0.03), SOCKEL)]
    n = 30
    for i in range(n):
        r.append(box((w / n - 0.05, d - 0.3, 0.05), (-X + w / n * (i + 0.5), 0, 0.075), WL if i % 3 else WM))
    r += blockwand(-X + 0.1, X - 0.1, -Y + 0.2, 0.06, 3.5, [WL, STIRN], 0.21)
    for s in (-1, 1):
        r += blockwand(-Y - 0.05, -Y + d * 0.62, s * (X - 0.18), 0.06, 3.5, [BARK, BARK2], 0.2, True, STIRN)
    px = pfosten_x(w, buchten)
    for x in px:  # Stämme mit Astgabel als Pfosten
        r += [cyl(0.24, H, (x, Y - 0.25, H / 2), BARK, 8, r2=0.18), cyl(0.38, 0.32, (x, Y - 0.25, 0.16), SOCKEL, 8, r2=0.3),
              cyl(0.15, H, (x, -Y + 0.36, H / 2), BARK, 7), cyl(0.13, d - 0.3, (x, 0, H - 0.1), BARK2, 7, (pi / 2, 0, 0))]
        for s in (-1, 1):
            if abs(x + s * 0.6) < X:
                r.append(cyl(0.11, 1.15, (x + s * 0.4, Y - 0.25, H - 0.45), BARK2, 6, (0, s * 0.8, 0), r2=0.08))
    r += stamm(w + 0.6, 0.22, (0, Y - 0.25, H + 0.06), BARK, STIRN) + stamm(w + 0.6, 0.2, (0, -Y + 0.3, H + 0.04), BARK, STIRN)
    # Grasdach: Sparren aus Rundholz, Erdschicht, dicke runde Grasbahnen
    prof = [(-Y - 0.35, H + 0.12), (-Y + 0.7, H + 0.72), (-1.2, H + 1.55), (0, H + 1.75), (1.2, H + 1.55), (Y - 0.75, H + 0.76), (Y - 0.1, H + 0.32)]
    for i in range(24):
        x = -X + 0.1 + (w - 0.2) * i / 23
        for (y0, z0, y1, z1) in ((Y + 0.3, H + 0.18, 0, H + 1.72), (-Y - 0.6, H + 0.1, 0, H + 1.72)):
            l = hypot(y1 - y0, z1 - z0) * 0.32
            wi = atan2(z1 - z0, abs(y1 - y0)); s = 1 if y0 > 0 else -1
            c = (x, y0 - s * cos(wi) * l / 2, z0 + sin(wi) * l / 2)
            r += stamm(l, 0.13, c, BARK2, STIRN, (pi / 2 - s * wi, 0, 0), 6) if s > 0 else [cyl(0.13, l, c, BARK2, 5, (pi / 2 - s * wi, 0, 0))]
    r.append(haut(prof, -X - 0.25, X + 0.25, ERDE, 0.14))
    n = 14; b = (w + 0.7) / n
    for i in range(n):
        r.append(haut(prof[0:], -X - 0.35 + b * i, -X - 0.35 + b * (i + 1), (GRAS, GRAS2, GRAS, GRAS3)[i % 4], 0.26 + 0.1 * ((i * 5) % 3), "x", 0.12))
    for i in range(12):
        x = rnd.uniform(-X + 0.4, X - 0.4); y = rnd.uniform(-2.2, 1.4)
        r += bueschel(x, y, H + 2.2 - abs(y) * 0.42, [GRAS2, GRAS, GRAS3], 0.34, i)
        r += blume(x + 0.5, y + 0.3, H + 2.3 - abs(y + 0.3) * 0.42, GRAS3, (PINK, WEISS, GELB)[i % 3], ROT if i % 3 == 2 else GELB, 0.32, 0.13)
    for s in (-1, 1):
        r += giebelwand([(-Y + 0.1, H + 0.2), (-1.2, H + 1.5), (0, H + 1.7), (1.2, H + 1.5), (Y - 0.4, H + 0.3)], s * (X - 0.15), [WL, WM], H + 0.05, n=8, dick=0.12, rein=0.02)
        # Riesen-Stammenden: drei dicke Stämme liegen auf dem Dachrand
        for (dx, z, rr) in ((-0.95, 0.0, 0.92), (0.95, 0.0, 0.88), (0.0, 1.52, 0.86)):
            r += stamm(1.9, rr, (s * 6.75 + dx, Y - 1.0, H + 1.08 + z), BARK, STIRN, (pi / 2, 0, 0), 11, RING)
        r += [box((4.1, 1.5, 0.2), (s * 6.75, Y - 0.95, H + 0.25), WD, 0.04), cyl(0.12, 1.3, (s * 6.75 - 2.0, Y - 0.35, H + 0.8), WD, 6), cyl(0.12, 1.3, (s * 6.75 + 2.0, Y - 0.35, H + 0.8), WD, 6)]
    r += schilder(Y, buchten, BARK, GRAS2)
    for x in px[1:-1]:
        r += laterne(x, Y - 0.1, 2.55, IRON, GLUT, 0.35)
    r += innenlampen(buchten)
    return join(r, "Lagerhalle")


out = [werkstatt(), lager()]
blatt = join(saegeblatt(2.0, (10.2, 3.2 - 0.05, H + 2.3), STAHL, ROT, IRON, 14, 0.14), "HallenBlatt", (10.2, 3.2 - 0.05, H + 2.3))
for o in out + [blatt]:
    print(o.name, dreiecke(o), "Dreiecke", len(o.data.materials), "Stoffe")
if VORSCHAU:
    render_icon(VORSCHAU + "/werkstatthalle.png", [out[0], blatt], 700, (0.5, 1.6, 0.6)); render_icon(VORSCHAU + "/lagerhalle.png", [out[1]], 700, (0.5, 1.6, 0.6))
export(os.path.join(M, "werkhallen.glb"), out + [blatt])
