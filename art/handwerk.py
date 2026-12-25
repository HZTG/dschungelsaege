# Update 113 Handwerk: Köhlerplatz (Meiler + Lehmofen + Lehmtrog + Ziegel-Palette + Glut-Esse + Kohle-Kiste),
# Zunft-Tafel (Rollen-Karriere), Abzeichen + Embleme fürs Outfit, Kettensägen-Pflege (Feile, Ölkanne, Kanister).
# Ursprung = Platz-Mitte am Boden, Vorderseite = Blender +Y (Godot -Z). Godot (x,y,z) = Blender (x,z,-y).
# Bewegliche Teile haben ihren Drehpunkt im Ursprung (OfenTuer: Scharnier links, Blasebalg: hinten).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
ROOF = mat("RoofGreen", (0.32, 0.6, 0.3)); ROOF2 = mat("RoofGreenDark", (0.24, 0.45, 0.22))
IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5); STEEL = mat("Stahl", (0.78, 0.8, 0.84), 0.8, 0.3)
ERDE = mat("Erde", (0.42, 0.3, 0.2)); ERDE2 = mat("ErdeDunkel", (0.3, 0.21, 0.14)); ASCHE = mat("Asche", (0.5, 0.48, 0.45))
LEHM = mat("Lehm", (0.72, 0.45, 0.28)); LEHM2 = mat("LehmNass", (0.55, 0.34, 0.22)); STEIN = mat("Stein", (0.55, 0.55, 0.52))
ZIEGEL = mat("Ziegel", (0.7, 0.3, 0.2)); KOHLE = mat("Kohle", (0.1, 0.1, 0.11), 0.2, 0.6)
GLUT = mat("Glut", (1.0, 0.45, 0.12), emit=(1.0, 0.4, 0.1)); PAPER = mat("Papier", (0.93, 0.86, 0.68))
RINDE = mat("Rinde", (0.42, 0.27, 0.15)); HOLZ = mat("Stirnholz", (0.85, 0.66, 0.42)); RED = mat("RotKnauf", (0.8, 0.18, 0.12))
LEDER = mat("Leder", (0.45, 0.28, 0.15)); MESS = mat("Messing", (0.85, 0.65, 0.25), 0.7, 0.35)
GELB = mat("GelbKanne", (0.9, 0.72, 0.15), 0.3, 0.5)


def stamm(l, loc, rot, rr=0.13):
    """Stamm mit Rinde und hellen Stirnflächen (liegt entlang seiner lokalen z-Achse vor der Drehung)."""
    return [cyl(rr, l, loc, RINDE, 7, rot=rot), cyl(rr * 0.8, l + 0.02, loc, HOLZ, 7, rot=rot)]


r = []
def fleck(rx, ry, z, m, zack):  # unregelmäßiger, runder Boden statt einer eckigen Platte
    p = []
    for i in range(26):
        a = i * math.tau / 26
        q = (abs(math.cos(a)) ** 4 + abs(math.sin(a)) ** 4) ** -0.25  # zwischen Kreis und Rechteck: alles steht noch drauf
        w = q * (0.97 + zack * math.sin(i * 2.3) * math.cos(i * 5.1))
        p.append((math.cos(a) * rx * w, 0.2 + math.sin(a) * ry * w))
    return prism(p, 0.03, (0, 0, z), m, plane="XY")


r.append(fleck(4.3, 3.05, 0.015, mat("ErdePlatz", (0.85, 0.64, 0.42)), 0.06))
r.append(fleck(3.7, 2.5, 0.027, mat("ErdePlatzDunkel", (0.76, 0.58, 0.4)), 0.09))
# ---- Meiler-Platz links: Aschering + Steinkranz
MX, MY = -2.4, -0.4
r.append(cyl(2.0, 0.03, (MX, MY, 0.05), ASCHE, 14))
for i in range(14):
    a = i * math.tau / 14
    r.append(ico(0.2, (MX + math.cos(a) * 2.05, MY + math.sin(a) * 2.05, 0.1), STEIN, 1, (1.2, 1.0, 0.7)))
# Erdhaufen mit Schaufel hinten links
r.append(ico(0.75, (-3.9, 2.3, 0.05), ERDE2, 1, (1.0, 0.8, 0.55)))
r.append(box((0.06, 0.06, 1.2), (-3.6, 2.35, 0.75), WL, 0.01, rot=(0, 0.5, 0)))
r.append(box((0.28, 0.04, 0.34), (-3.88, 2.35, 0.28), IRON, 0.01, rot=(0, 0.5, 0)))
# Holzvorrat vorne links (Stämme quer)
for i, (x, z) in enumerate([(-1.45, 0.14), (-1.15, 0.14), (-0.85, 0.14), (-1.3, 0.38), (-1.0, 0.38)]):
    r += stamm(1.4, (x, 2.55, z), (math.pi / 2, 0, 0))
for x in (-1.65, -0.65):
    r.append(box((0.1, 0.1, 0.6), (x, 1.95, 0.3), WD))
    r.append(box((0.1, 0.1, 0.6), (x, 3.15, 0.3), WD))
# ---- Lehmofen rechts hinten: Steinsockel, Kuppel, Tür-Loch vorne, Kamin hinten
OX, OY = 2.4, -1.0
r.append(box((2.6, 2.4, 0.5), (OX, OY, 0.25), STEIN, 0.04))
r.append(ico(1.15, (OX, OY, 0.5), LEHM, 2, (1.0, 1.0, 0.85)))
r.append(box((0.9, 0.3, 0.75), (OX, OY + 1.06, 0.88), LEHM, 0.05))        # Tür-Rahmen (Wulst)
r.append(box((0.62, 0.12, 0.52), (OX, OY + 1.17, 0.84), KOHLE))            # dunkle Öffnung
r.append(cyl(0.2, 1.1, (OX + 0.3, OY - 0.6, 1.6), LEHM2, 8))               # Kamin
r.append(cyl(0.26, 0.12, (OX + 0.3, OY - 0.6, 2.15), STEIN, 8))
for i in range(6):  # Ziegel-Kranz unten an der Kuppel
    a = i * math.tau / 6 + 0.3
    r.append(box((0.26, 0.13, 0.08), (OX + math.cos(a) * 1.18, OY + math.sin(a) * 1.18, 0.55), ZIEGEL, rot=(0, 0, a + math.pi / 2)))
# ---- Lehmtrog rechts vorne
TX, TY = 3.7, 1.7
r.append(box((1.0, 1.4, 0.45), (TX, TY, 0.225), WD, 0.02))
r.append(box((0.84, 1.24, 0.06), (TX, TY, 0.43), LEHM2))
for (x, y) in ((-0.2, -0.3), (0.15, 0.2), (-0.1, 0.4)):
    r.append(ico(0.14, (TX + x, TY + y, 0.47), LEHM, 1, (1.0, 1.0, 0.5)))
r.append(box((0.06, 0.06, 1.0), (TX + 0.3, TY - 0.45, 0.85), WL, 0.01, rot=(0.3, -0.2, 0)))  # Spaten
r.append(box((0.22, 0.04, 0.3), (TX + 0.3, TY - 0.55, 0.42), IRON, 0.01, rot=(0.3, -0.2, 0)))
# ---- Ziegel-Palette (Ziegel kommen als einzelne Teile drauf)
r.append(box((1.2, 0.8, 0.12), (2.0, 1.6, 0.06), WM, 0.01))
for y in (-0.3, 0, 0.3):
    r.append(box((1.2, 0.1, 0.06), (2.0, 1.6 + y, 0.15), WL))
# ---- Glut-Esse vorne mitte: gemauerter Herd, Haube, Kamin, kleiner Amboss
EX, EY = 0.2, 1.2
r.append(box((1.1, 0.9, 0.8), (EX, EY, 0.4), ZIEGEL, 0.03))
r.append(box((0.8, 0.6, 0.06), (EX, EY, 0.82), KOHLE))
r.append(box((1.2, 1.0, 0.5), (EX, EY, 2.05), STEIN, 0.03, taper=(0.35, 0.35)))
r.append(cyl(0.16, 0.8, (EX, EY, 2.6), IRON, 8))
for x in (-0.5, 0.5):
    r.append(box((0.1, 0.1, 1.05), (EX + x, EY - 0.38, 1.3), IRON))
r.append(box((0.42, 0.2, 0.18), (EX + 1.0, EY + 0.15, 0.62), IRON, 0.02, taper=(1.3, 1.0)))  # Amboss
r.append(box((0.24, 0.2, 0.5), (EX + 1.0, EY + 0.15, 0.27), WD, 0.02))
# ---- Kohle-Kiste hinten mitte (offen, Kohle kommt als Stücke rein)
KX, KY = 0.3, -2.4
r.append(box((1.0, 0.7, 0.06), (KX, KY, 0.05), WD))
for (sx, sy, x, y) in ((1.0, 0.06, 0, -0.32), (1.0, 0.06, 0, 0.32), (0.06, 0.7, -0.47, 0), (0.06, 0.7, 0.47, 0)):
    r.append(box((sx, sy, 0.5), (KX + x, KY + y, 0.27), WM, 0.01))
# ---- Schild vorne
r.append(box((0.14, 0.14, 2.2), (0.95, 3.1, 1.1), WD, 0.02))
r.append(box((1.5, 0.08, 0.45), (0.95, 3.16, 1.95), WD, 0.02))
r.append(box((1.36, 0.04, 0.33), (0.95, 3.21, 1.95), PAPER, 0.01))
platz = join(r, "Koehlerplatz")

# ---- Meiler-Teile (Ursprung = Meiler-Mitte am Boden)
s = [cyl(0.07, 2.0, (0, 0, 1.0), WD, 6)]  # Quandel (Mittelpfahl)
for ring, (rad, n, h) in enumerate(((0.35, 6, 1.6), (0.75, 10, 1.35), (1.15, 14, 1.0), (1.5, 18, 0.65))):
    for i in range(n):
        a = i * math.tau / n + ring * 0.2
        tilt = 0.12 + ring * 0.08
        s += stamm(h, (math.cos(a) * rad, math.sin(a) * rad, h / 2), (tilt * math.sin(a), -tilt * math.cos(a), 0), 0.11)
stapel = join(s, "MeilerStapel")
e = [ico(1.75, (0, 0, 0), ERDE2, 2, (1.0, 1.0, 0.95))]
e.append(box((4.0, 4.0, 2.0), (0, 0, -1.0), ERDE2))  # unten zu (wird gleich weggeschnitten)
erde = e[0]
bm = bmesh.new(); bm.from_mesh(erde.data)
for v in bm.verts:
    v.co.z = max(v.co.z, 0.0)
bm.to_mesh(erde.data); bm.free()
bpy.data.objects.remove(e[1])
e = [erde]
for i in range(8):  # Luftlöcher (Rauch kommt hier raus)
    a = i * math.tau / 8
    e.append(box((0.16, 0.16, 0.1), (math.cos(a) * 1.12, math.sin(a) * 1.12, 1.27), KOHLE, rot=(0.5 * math.sin(a), -0.5 * math.cos(a), 0)))
for i in range(10):  # Grasbüschel / Rasensoden obenauf
    a = i * 2.4
    rr = 0.5 + (i % 3) * 0.35
    e.append(box((0.34, 0.26, 0.08), (math.cos(a) * rr, math.sin(a) * rr, 1.65 - rr * 0.45), ROOF2, rot=(0.4 * math.sin(a), -0.4 * math.cos(a), a)))
e.append(cyl(0.12, 0.25, (0, 0, 1.7), KOHLE, 6))  # Kopfloch
erde_o = join(e, "MeilerErde")
k = [cyl(1.6, 0.12, (0, 0, 0.06), ASCHE, 12, r2=1.3)]
for i in range(26):
    a = i * 2.39
    rr = (i % 7) * 0.2
    k.append(ico(0.16, (math.cos(a) * rr, math.sin(a) * rr, 0.14 + (1.3 - rr) * 0.22), KOHLE, 1, (1.3, 0.9, 0.7)))
kohle_h = join(k, "MeilerKohle")

tuer = join([box((0.66, 0.05, 0.56), (0.33, 0, 0), IRON, 0.01), cyl(0.05, 0.08, (0.52, 0.05, 0), MESS, 6, rot=(math.pi / 2, 0, 0)),
             box((0.04, 0.06, 0.5), (0.02, 0, 0), IRON)], "OfenTuer")
glut = join([box((0.56, 0.1, 0.44), (0, 0, 0), GLUT)], "OfenGlut")
esse_glut = join([ico(0.12, (x, y, 0), GLUT, 1, (1.2, 1.0, 0.5)) for (x, y) in ((-0.2, -0.1), (0.05, 0.1), (0.22, -0.05), (-0.05, -0.15), (0.12, 0.18))], "EsseGlut")
balg = join([prism([(0, -0.08), (0.7, -0.02), (0.7, 0.02), (0, 0.08)], 0.36, (0, 0, 0), LEDER, plane='YZ'),
             box((0.36, 0.7, 0.03), (0, 0.35, 0.08), WM), box((0.06, 0.25, 0.04), (0, -0.12, 0.08), WD),
             cyl(0.03, 0.3, (0, 0.85, 0), IRON, 6, rot=(math.pi / 2, 0, 0))], "Blasebalg")
ziegel = join([box((0.26, 0.13, 0.08), (0, 0, 0.04), ZIEGEL, 0.008)], "ZiegelStein")
kst = join([ico(0.09, (0, 0, 0.05), KOHLE, 1, (1.3, 1.0, 0.7))], "KohleStueck")
lehm = join([ico(0.12, (0, 0, 0), LEHM2, 1, (1.2, 1.0, 0.8))], "LehmKlumpen")
holzstueck = join(stamm(0.9, (0, 0, 0), (0, math.pi / 2, 0), 0.12), "MeilerScheit")

# ---- Zunft-Tafel (Rollen-Karriere): Pfosten, Brett mit Dach, vier Wappen-Plätze
z = []
for x in (-1.3, 1.3):
    z.append(box((0.18, 0.18, 2.9), (x, 0, 1.45), WD, 0.02))
z.append(box((2.8, 0.12, 1.7), (0, 0, 1.75), WM, 0.02))
z.append(box((2.6, 0.04, 1.5), (0, 0.07, 1.75), PAPER, 0.01))
z.append(box((2.4, 0.08, 0.3), (0, 0.1, 2.38), WD, 0.01))
for s_ in (-1, 1):
    z.append(box((3.2, 0.5, 0.07), (0, s_ * 0.2, 2.95), ROOF if s_ > 0 else ROOF2, 0.01, rot=(s_ * 0.4, 0, 0)))
for i in range(4):
    x = -0.95 + i * 0.633
    z.append(prism([(-0.2, 0.25), (0.2, 0.25), (0.2, -0.05), (0, -0.25), (-0.2, -0.05)], 0.05, (x, 0.12, 1.95), WD, plane='XZ'))
    z.append(cyl(0.03, 0.1, (x, 0.12, 2.22), MESS, 6, rot=(math.pi / 2, 0, 0)))
z.append(box((1.6, 0.6, 0.08), (0, 0.35, 0.85), WL, 0.01))  # Ablage
tafel = join(z, "ZunftTafel")

# ---- Abzeichen (Schild am Outfit; Ursprung Mitte, Vorderseite +Y) und Embleme
abz = join([prism([(-0.06, 0.07), (0.06, 0.07), (0.06, -0.01), (0, -0.075), (-0.06, -0.01)], 0.018, (0, 0, 0), MESS, plane='XZ')], "Abzeichen")
em = {}
em["faeller"] = join([box((0.014, 0.008, 0.11), (0, 0.012, 0), WD, rot=(0, a, 0)) for a in (0.7, -0.7)] +
                     [box((0.044, 0.016, 0.03), (s_ * 0.03, 0.014, 0.034), RED, rot=(0, s_ * 0.7, 0)) for s_ in (-1, 1)], "Emblem_faeller")
em["traeger"] = join(stamm(0.08, (0, 0.014, 0.0), (0, math.pi / 2, 0), 0.018) + stamm(0.08, (0, 0.014, 0.034), (0, math.pi / 2, 0), 0.018), "Emblem_traeger")
em["angler"] = join([ico(0.036, (-0.006, 0.014, 0.0), GELB, 1, (1.3, 0.5, 0.75)), ico(0.006, (-0.03, 0.032, 0.008), KOHLE, 1),
                     prism([(0.03, 0), (0.066, 0.03), (0.066, -0.03)], 0.012, (0, 0.012, 0), GELB, plane='XZ')], "Emblem_angler")
em["koehler"] = join([ico(0.02, (x, 0.014, zz), KOHLE, 1) for (x, zz) in ((-0.02, -0.01), (0.02, -0.01), (0.0, 0.022))], "Emblem_koehler")

# ---- Kettensägen-Pflege (Ursprung = Griff)
feile = join([box((0.025, 0.025, 0.12), (0, 0, 0.0), WL, 0.004), cyl(0.009, 0.2, (0, 0, 0.16), STEEL, 6)], "Feile")
kanne = join([cyl(0.07, 0.12, (0, 0, 0), GELB, 10), cyl(0.04, 0.03, (0, 0, 0.075), GELB, 10),
              cyl(0.008, 0.2, (0, 0.08, 0.1), MESS, 5, rot=(-0.9, 0, 0)), box((0.02, 0.1, 0.02), (0, -0.06, 0.04), IRON)], "Oelkanne")
kan = join([box((0.22, 0.1, 0.28), (0, 0, 0), RED, 0.01), box((0.14, 0.03, 0.03), (0, 0, 0.16), RED),
            cyl(0.022, 0.05, (0.08, 0, 0.16), IRON, 6)], "Kanister")

export(os.path.join(M, "handwerk.glb"), [platz, stapel, erde_o, kohle_h, tuer, glut, esse_glut, balg, ziegel, kst, lehm, holzstueck,
                                          tafel, abz, feile, kanne, kan] + list(em.values()))
print("OK handwerk")
