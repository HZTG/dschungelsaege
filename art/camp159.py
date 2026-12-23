# Update 159: Ableger vom Mega-Baum (4 Größen), Beet darum, Wahrzeichen der vier Viertel (oben auf den Gassen-Toren),
# Such-Pfahl "Wo ist was?", Farbtopf-Regal und der Doppel-Rahmen "Vorher und heute".
# Blender: z oben, +Y = vorne (im Spiel -Z). Ursprung am Boden, Wahrzeichen: Ursprung = Oberkante vom Tor-Balken. -> models/camp159.glb
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wohn_kit import *
from math import sin, cos, pi, tau
D = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(D, "..", "models")
VORSCHAU = sys.argv[1] if len(sys.argv) > 1 else ""
reset(); rnd = random.Random(159)
RI = mat("RindeMega", (0.5, 0.36, 0.33)); RI2 = mat("RindeMegaHell", (0.66, 0.48, 0.38))
LA = [mat("LaubTief", (0.16, 0.45, 0.24)), mat("LaubMitte", (0.32, 0.68, 0.27)), mat("LaubHell", (0.6, 0.86, 0.32))]
LSP = mat("LaubSpitze", (0.78, 0.93, 0.42)); RUNE = mat("LampRune", (0.75, 0.45, 1.0), emit=(0.55, 0.25, 0.95))
STEIN = mat("SteinHell", (0.7, 0.69, 0.66)); STEIN2 = mat("SteinTief", (0.52, 0.52, 0.55)); ERDE = mat("ErdeDunkel", (0.36, 0.24, 0.15))
WL = mat("WoodLight", (0.88, 0.66, 0.4)); WM = mat("WoodMid", (0.7, 0.48, 0.28)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); PAP = mat("Papier", (0.97, 0.92, 0.77))
EIS = mat("StahlHell", (0.82, 0.86, 0.9), 0.4, 0.4); DUN = mat("IronDark", (0.3, 0.3, 0.35), 0.5, 0.5); GOLD = mat("GoldHell", (1.0, 0.78, 0.22), 0.4, 0.4)
ROT = mat("LackRot", (0.92, 0.27, 0.2)); BLAU = mat("LackBlau", (0.25, 0.52, 0.92)); GELB = mat("LackGelb", (1.0, 0.8, 0.2)); GRUEN = mat("LackGruen", (0.4, 0.75, 0.32)); LILA = mat("LackLila", (0.66, 0.42, 0.9)); ORA = mat("LackOrange", (0.97, 0.56, 0.18)); WEISS = mat("LackWeiss", (0.98, 0.96, 0.9)); TUER = mat("LackTuerkis", (0.25, 0.75, 0.7))
FEN = mat("LampFenster", (1.0, 0.85, 0.5), emit=(0.6, 0.42, 0.14)); PINK = mat("LackPink", (0.98, 0.55, 0.68))
SACK = mat("SackJute", (0.8, 0.63, 0.4)); GLAS = mat("GlasHell", (0.7, 0.88, 0.96))
out = []
def N(o, name): out.append(join(o, name))
def kugel(loc, r, s=(1, 1, 0.78), bl=16, gr=0.4):
    return [busch(loc, r, LA, s, 2, 0.08, rnd), laubblaetter(loc, r, LSP, bl, gr, s, rnd)]
def blatt(p, richt, L, m, b=0.45, haengt=0.25):  # großes einzelnes Blatt mit Knick
    p = Vector(p); d = Vector(richt).normalized(); q = d.cross(UP).normalized(); o = UP * L * 0.12
    v = [p, p + d * L * 0.45 + q * L * b * 0.5 + o, p + d * L - UP * L * haengt, p + d * L * 0.45 - q * L * b * 0.5 + o, p + d * L * 0.5 - UP * L * 0.02]
    v += [x - UP * 0.03 for x in v]
    return flaeche(v, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (6, 5, 9), (7, 6, 9), (8, 7, 9), (5, 8, 9)], m)
# ---- 1 Keimling: dicker krummer Stiel, zwei Riesen-Blätter, oben eine Knospe
s = [rohr([(0, 0, 0), (0.05, 0, 0.35), (-0.04, 0.02, 0.75), (0.02, 0, 1.15)], [0.13, 0.1, 0.085, 0.07], GRUEN, 8)]
s += [blatt((0, 0, 0.72), (1, 0.3, 0.35), 0.85, LA[1]), blatt((0, 0, 0.8), (-1, 0.15, 0.4), 0.8, LA[2]), blatt((0, 0, 1.1), (0.4, 0.5, 1), 0.42, LSP), blatt((0, 0, 1.1), (-0.5, 0.2, 1), 0.38, LSP), blatt((0, 0, 1.1), (0.1, -0.6, 1), 0.38, LA[2])]
s += [box((0.05, 0.03, 0.2), (0.0, 0.1, 0.4), RUNE, 0.01)]
N(s, "Abl1")
def baum(h, r, krone, name, runen, wurzeln):
    kr = lambda t: (sin(t * 3.0) * 0.06 * h, cos(t * 2.2) * 0.03 * h - 0.03 * h)
    pts = [(kr(t)[0], kr(t)[1], t * h) for t in (i / 8 for i in range(9))]
    s = [rohr(pts, [r * (1.35 if i == 0 else 1.0) * (1 - 0.055 * i) for i in range(9)], RI, 9, 0.05, rnd)]
    for k in range(wurzeln):
        a = k / wurzeln * tau + 0.4; w = r * 2.6
        s.append(rohr([(cos(a) * r * 0.5, sin(a) * r * 0.5, h * 0.13), (cos(a) * r * 1.3, sin(a) * r * 1.3, h * 0.05), (cos(a) * w, sin(a) * w, -0.05)], [r * 0.4, r * 0.34, r * 0.13], RI2 if k % 2 else RI, 6, 0.05, rnd))
    for k in range(4 if h > 4 else 2):
        a = k * 1.7 + 0.5; z = h * (0.62 + 0.08 * k)
        s.append(rohr([(kr(z / h)[0], kr(z / h)[1], z), (cos(a) * h * 0.13, sin(a) * h * 0.13, z + h * 0.1), (cos(a) * h * 0.24, sin(a) * h * 0.24, z + h * 0.22)], [r * 0.4, r * 0.28, r * 0.16], RI2, 6, 0.05, rnd))
    for (x, y, z, q) in krone:
        s += kugel((x, y, z), q, bl=int(10 + q * 7), gr=0.22 + q * 0.12)
    for k in range(runen):  # leuchtende Runen wie am großen Mega-Baum, nach vorn
        a = pi / 2 + (k - (runen - 1) / 2) * 0.55 + 0.1 * (k % 2); z = h * (0.2 + 0.09 * k); t = z / h
        s.append(box((0.1 * r + 0.03, 0.06, 0.34 * r + 0.08), (kr(t)[0] + cos(a) * r * 0.95, kr(t)[1] + sin(a) * r * 0.95, z), RUNE, 0.01, rot=(0, 0.3 * (-1) ** k, a - pi / 2)))
    N(s, name)
baum(2.1, 0.17, [(0, 0, 2.45, 0.75), (0.5, 0.1, 2.0, 0.5), (-0.48, 0.05, 2.15, 0.48), (0.05, -0.4, 2.2, 0.45)], "Abl2", 2, 4)
baum(4.4, 0.36, [(0, 0, 5.1, 1.5), (1.35, 0.2, 4.4, 1.0), (-1.3, 0.3, 4.6, 1.05), (0.2, -1.2, 4.6, 1.0), (0.1, 1.1, 4.3, 0.85), (-0.2, 0, 6.0, 0.95)], "Abl3", 4, 6)
baum(7.2, 0.62, [(0, 0, 8.4, 2.4), (2.4, 0.5, 7.3, 1.55), (-2.3, 0.6, 7.6, 1.65), (0.7, -2.2, 7.4, 1.5), (-1.2, -1.8, 7.0, 1.3), (0.5, 2.1, 7.2, 1.4), (-0.3, 0.1, 10.0, 1.5), (1.4, -0.4, 9.3, 1.2)], "Abl4", 6, 8)
# ---- Beet: Ring aus runden Steinen, Erde, niedriger Zaun aus Ästen, vorn ein Schild auf krummem Pfahl
s = [dreh([(1.35, 0.0), (1.3, 0.16), (0.8, 0.24), (0.2, 0.27)], 14, ERDE)]
for k in range(15):
    a = k / 15 * tau
    s.append(stein((cos(a) * 1.42, sin(a) * 1.42, 0.12), 0.27 + 0.05 * (k % 3), STEIN if k % 2 else STEIN2, rnd))
for k in range(9):
    a = rnd.uniform(0, tau); q = rnd.uniform(0.75, 1.15)
    s += [laubblaetter((cos(a) * q, sin(a) * q, 0.2), 0.1, LA[1 + k % 2], 5, 0.2, (1, 1, 1), rnd, 0.2)]
    if k % 3 == 0: s += bluete((cos(a) * q, sin(a) * q, 0.42), 0.12, WEISS, GELB, 5, (cos(a), sin(a), 1.2))
s += [rohr([(-0.6, 1.5, 0), (-0.6, 1.52, 0.5)], 0.06, WD, 7), rohr([(0.6, 1.5, 0), (0.6, 1.52, 0.5)], 0.06, WD, 7), box((1.6, 0.09, 0.56), (0, 1.56, 0.66), WD, 0.05, rot=(0.3, 0, 0)), box((1.48, 0.05, 0.46), (0, 1.61, 0.675), PAP, 0.02, rot=(0.3, 0, 0))]
N(s, "AblBeet")
# ---- Wahrzeichen (etwa 2,2 m hoch), von beiden Seiten gut zu erkennen (quer = X)
# Handwerk: gekreuzte Axt und Hammer vor Sägeblatt
def rad(z, r, zn, d, m):
    p = []
    for k in range(zn):
        a = k / zn * tau; p += [(cos(a) * r, z + sin(a) * r), (cos(a + 0.12) * r * 1.16, z + sin(a + 0.12) * r * 1.16)]
    return prism(p, d, (0, 0, 0), m, plane="XZ")
s = [rad(1.2, 0.95, 14, 0.12, EIS), cyl(0.36, 0.2, (0, 0, 1.2), ROT, 12, (pi / 2, 0, 0)), cyl(0.12, 0.26, (0, 0, 1.2), GOLD, 8, (pi / 2, 0, 0))]
for q in (-1, 1):
    y = 0.16 * q
    for t in (-1, 1):
        s.append(cyl(0.085, 2.5, (0, y, 1.25), WL, 8, (0, 0.7 * t, 0)))
    a = prism([(-0.12, -0.2), (0.32, -0.34), (0.55, -0.05), (0.32, 0.3), (-0.12, 0.2)], 0.16, (0, 0, 0), EIS, 0.02, "XZ"); a.rotation_euler = (0, 0.7, 0); a.location = (0.78, y, 2.12); s.append(a)
    s.append(box((0.72, 0.24, 0.36), (-0.78, y, 2.12), DUN, 0.05, rot=(0, -0.7, 0)))
N(s, "WzHandwerk")
# Handel: praller Geldsack mit Münzen
s = [dreh([(0.55, 0.0), (0.85, 0.35), (0.88, 0.8), (0.62, 1.25), (0.3, 1.5), (0.26, 1.6), (0.5, 1.95)], 12, SACK), cyl(0.34, 0.14, (0, 0, 1.55), ROT, 10)]
for q in (-1, 1):
    s += [cyl(0.42, 0.1, (0, 0.82 * q, 0.75), GOLD, 14, (pi / 2, 0, 0)), box((0.1, 0.12, 0.44), (0, 0.86 * q, 0.75), ORA, 0.02), box((0.3, 0.12, 0.09), (0, 0.86 * q, 0.66), ORA, 0.02)]
    s += [cyl(0.4, 0.12, (1.15 * q, 0.1, 0.4), GOLD, 14, (pi / 2, 0, 0.2 * q)), cyl(0.34, 0.12, (0.95 * q, -0.25, 0.06), GOLD, 12)]
N(s, "WzHandel")
# Wohnen: Häuschen mit Herz und Schornstein
s = [box((1.5, 1.0, 0.95), (0, 0, 0.5), WEISS, 0.06)]
for q in (-1, 1):
    s += [box((1.35, 1.35, 0.14), (0.52 * q, 0, 1.32), ROT, 0.04, rot=(0, 0.78 * q, 0)), box((0.34, 0.1, 0.62), (0, 0.5 * q, 0.35), WD, 0.04), box((0.28, 0.1, 0.3), (0.5, 0.5 * q, 0.55), FEN, 0.02), box((0.28, 0.1, 0.3), (-0.5, 0.5 * q, 0.55), FEN, 0.02)]
    s += [ico(0.13, (-0.09, 0.5 * q, 1.25), PINK, 1, (1, 0.6, 1)), ico(0.13, (0.09, 0.5 * q, 1.25), PINK, 1, (1, 0.6, 1)), cyl(0.0, 0.26, (0, 0.5 * q, 1.12), PINK, 6, (0, 0, 0), 0.19)]
    s.append(prism([(-0.75, 0.95), (0.75, 0.95), (0, 1.72)], 0.08, (0, 0.44 * q, 0), WEISS, plane="XZ"))
s += [box((0.28, 0.3, 0.8), (0.52, -0.1, 1.75), STEIN, 0.03), box((0.38, 0.4, 0.12), (0.52, -0.1, 2.15), STEIN2, 0.03)]
N(s, "WzWohnen")
# Spaß: zwei bunte Würfel und ein Party-Hut mit Bommel
def wuerfel(x, z, g, m, rz, ry):
    o = [box((g, g, g), (0, 0, 0), m, 0.09, 2)]
    for q in (-1, 1):
        for (a, b) in ((0, 0), (0.27, 0.27), (-0.27, -0.27), (0.27, -0.27), (-0.27, 0.27)): o.append(cyl(0.085 * g, 0.05, (a * g, q * g * 0.5, b * g), WEISS, 8, (pi / 2, 0, 0)))
        for b in (-0.22, 0.22): o.append(cyl(0.085 * g, 0.05, (q * g * 0.5, b * g, b * g), WEISS, 8, (0, pi / 2, 0)))
    j = join(o, "w"); j.rotation_euler = (0, ry, rz); j.location = (x, 0, z); return j
s = [wuerfel(-0.6, 0.55, 0.95, LILA, 0.25, 0.0), wuerfel(0.55, 0.62, 1.05, ORA, -0.3, 0.16)]
s += [cyl(0.5, 1.15, (-0.1, 0, 1.6), GELB, 12, (0, 0.12, 0), 0.04), cyl(0.36, 0.2, (-0.07, 0, 1.55), PINK, 12, (0, 0.12, 0), 0.29), cyl(0.2, 0.17, (0.0, 0, 1.9), TUER, 12, (0, 0.12, 0), 0.14), ico(0.17, (0.0, 0, 2.2), ROT, 1)]
N(s, "WzSpass")
# ---- Such-Pfahl: krummer Stamm, bunte Arme in alle Richtungen, obenauf eine Riesen-Lupe
s = [rohr([(0, 0, 0), (0.05, 0, 1.0), (-0.04, 0, 2.0), (0.02, 0, 3.0)], [0.2, 0.15, 0.14, 0.13], WD, 9, 0.04, rnd)]
for k in range(7): s.append(stein((cos(k * 0.9) * 0.3, sin(k * 0.9) * 0.3, 0.06), 0.16, STEIN if k % 2 else STEIN2, rnd))
for i, (m, w) in enumerate(((ORA, -0.5), (BLAU, pi + 0.5), (ROT, pi - 0.45), (LILA, 0.45))):
    a = prism([(0.0, -0.13), (0.85, -0.13), (1.08, 0.0), (0.85, 0.13), (0.0, 0.13)], 0.08, (0, 0, 0), m, 0.015, "XZ"); a.rotation_euler = (0, 0, w); a.location = (0, 0, 2.62 - i * 0.3); s.append(a)
s += [cyl(0.05, 0.62, (0.0, 0, 3.15), WD, 8), cyl(0.42, 0.08, (0, 0, 3.75), GLAS, 16, (pi / 2, 0, 0))]
bpy.ops.mesh.primitive_torus_add(major_radius=0.44, minor_radius=0.07, major_segments=16, minor_segments=6, location=(0, 0, 3.75), rotation=(pi / 2, 0, 0)); t_ = bpy.context.active_object; t_.data.materials.append(GOLD); s.append(t_)
s += [box((0.95, 0.09, 0.42), (0, 0.24, 1.25), WD, 0.04), box((0.85, 0.05, 0.32), (0, 0.29, 1.25), PAP, 0.02)]
N(s, "SuchPfahl")
# ---- Farbtopf-Regal: krummes Holzregal, offene Töpfe, Riesen-Pinsel, Kleckse
s = []
for q in (-1, 1): s.append(rohr([(q * 0.95, -0.2, 0), (q * 1.0, -0.2, 0.9), (q * 0.93, -0.2, 1.9)], [0.1, 0.085, 0.075], WD, 8, 0.04, rnd))
s += [box((2.1, 0.55, 0.09), (0, 0, 0.45), WL, 0.03), box((2.1, 0.55, 0.09), (0, 0, 1.05), WL, 0.03, rot=(0, 0.015, 0)), box((2.3, 0.12, 0.5), (0, -0.15, 1.85), WD, 0.05), box((2.14, 0.06, 0.38), (0, -0.07, 1.85), PAP, 0.02)]
for i, m in enumerate((ROT, ORA, GELB, GRUEN, TUER, BLAU, LILA, WEISS)):
    x = -0.75 + (i % 4) * 0.5; z = 0.5 if i < 4 else 1.1
    s += [cyl(0.19, 0.3, (x, 0.04, z + 0.15), EIS, 10, r2=0.2), cyl(0.17, 0.04, (x, 0.04, z + 0.3), m, 10), box((0.12, 0.03, 0.2), (x + 0.03, 0.24, z + 0.22), m, 0.02), box((0.09, 0.02, 0.1), (x - 0.06, 0.235, z + 0.12), m, 0.02)]
s += [cyl(0.05, 1.3, (1.2, 0.05, 0.75), WL, 8, (0, 0.12, 0)), box((0.24, 0.12, 0.16), (1.12, 0.05, 1.42), EIS, 0.02, rot=(0, 0.12, 0)), box((0.22, 0.1, 0.32), (1.09, 0.05, 1.66), ROT, 0.05, rot=(0, 0.12, 0))]
for (x, y, m) in ((-0.6, 0.42, BLAU), (0.3, 0.46, GELB), (0.75, 0.38, ROT)): s.append(cyl(0.16, 0.02, (x, y, 0.02), m, 9))
N(s, "FarbRegal")
# ---- Doppel-Rahmen: zwei Bilder nebeneinander auf einem Bock, oben je ein Schild, dazwischen ein Pfeil. Bildflächen: 1,02 x 0,64 bei (+-0,57, 1,35), y 0,06
s = []
for q in (-1, 1):
    s += [rohr([(q * 1.12, -0.05, 0), (q * 1.1, -0.05, 1.0), (q * 1.14, -0.05, 2.1)], [0.09, 0.075, 0.065], WD, 8, 0.04, rnd), rohr([(q * 1.0, -0.6, 0), (q * 1.1, -0.1, 1.2)], 0.05, WM, 7)]
    s += [box((1.12, 0.06, 0.74), (q * 0.57, 0.0, 1.35), GOLD if q < 0 else WM, 0.03), box((1.02, 0.03, 0.64), (q * 0.57, 0.035, 1.35), DUN), box((0.8, 0.06, 0.24), (q * 0.57, 0.02, 1.9), PAP, 0.03)]
s += [box((2.45, 0.1, 0.1), (0, -0.06, 0.9), WD, 0.03), box((2.45, 0.1, 0.1), (0, -0.06, 2.06), WD, 0.03)]
N(s, "VorherRahmen")
export(os.path.join(M, "camp159.glb"), out)
if VORSCHAU:
    os.makedirs(VORSCHAU, exist_ok=True)
    for o in out: render_icon(os.path.join(VORSCHAU, o.name + ".png"), [o], 320, (0.5, 1.6, 0.45))
