# Update 149 Abenteuer-Viertel (Adrian: "sternwarte ordentlich machen", "nicht jedes gebäude soll gleich aussehen", "alles was so
# kantig und einfach nur boxen sind, mach's schön"): Sternwarte, Teleporter, Abschiedstafel, Expeditions-Tor, Wächter-Tor,
# Denkmal, Wetterstation. Jedes hat eigene Form, Farbe und ein großes Zeichen. Front = Blender +Y (Godot -Z), Ursprung am Boden.
# Aufruf mit "bild": Kontrollbilder statt Icons (python abenteuer.py bild ORDNER)
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from wild_kit import *
reset()
random.seed(149)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
WL = mat("WoodHell", (0.80, 0.57, 0.33)); WM = mat("WoodMid", (0.60, 0.38, 0.21)); WD = mat("WoodDark", (0.38, 0.23, 0.13))
RINDE = mat("Rinde", (0.46, 0.30, 0.18)); RING = mat("Jahresringe", (0.90, 0.70, 0.42))
GOLD = mat("Gold", (1.0, 0.77, 0.24), 0.6, 0.35); MESS = mat("Messing", (0.93, 0.68, 0.26), 0.6, 0.35); EISEN = mat("Eisen", (0.27, 0.28, 0.33), 0.5, 0.5)
STEIN = mat("Stein", (0.60, 0.58, 0.56)); STEIND = mat("SteinDunkel", (0.38, 0.38, 0.42)); MOOS = mat("Moos", (0.36, 0.62, 0.22))
SEIL = mat("Strick", (0.84, 0.72, 0.48)); PAP = mat("Papier", (0.95, 0.88, 0.70)); LICHT = mat("Window", (1.0, 0.80, 0.36), 0, 0.5, emit=(0.9, 0.55, 0.16))
teile = {}


def N(objs, name):
    teile[name] = dreiecke(join(objs, name))


# ================================================================ STERNWARTE: runder heller Turm, Wendeltreppe, Balkon, Kuppel + Fernrohr
PUTZ = mat("Putz", (0.93, 0.86, 0.72)); BLAU = mat("KuppelBlau", (0.13, 0.17, 0.46)); BLAU2 = mat("KuppelRippe", (0.22, 0.29, 0.66))
STERN = mat("SternGold", (1.0, 0.84, 0.30), 0, 0.5, emit=(0.9, 0.6, 0.12)); NACHT = mat("KarteNacht", (0.10, 0.13, 0.36))
LINSE = mat("LinseGlas", (0.55, 0.85, 1.0), 0, 0.2, emit=(0.25, 0.6, 0.9)); ROT = mat("TeppichStoff", (0.72, 0.20, 0.24))
grad = math.radians
BALKON = 2.8
w = [dreh([(2.02, 0), (2.02, 0.12), (1.9, 0.18)], STEIND, 20), dreh([(1.36, 0.14), (1.36, 0.42), (1.22, 0.62)], STEIN, 18),
     dreh([(1.16, 0.6), (1.06, 2.5), (1.04, 4.55)], PUTZ, 18), dreh([(1.12, 2.42), (1.18, 2.5), (1.18, 2.66)], BLAU2, 18),
     dreh([(1.05, 4.5), (1.3, 4.72), (1.58, 4.86), (1.62, 5.02)], BLAU2, 20), dreh([(1.64, 4.9), (1.72, 4.94), (1.72, 5.04), (1.64, 5.08)], GOLD, 24)]
for i in range(20):  # Zahnkranz, auf dem die Kuppel läuft
    a = i * tau / 20
    w.append(box((0.1, 0.12, 0.1), pol(1.74, a, 4.99), MESS, rot=(0, 0, a)))
N_ST = 16
A0, A1 = grad(132), grad(370)
for i in range(N_ST):  # Wendeltreppe außen herum
    a = A0 + (A1 - A0) * i / N_ST; b = A0 + (A1 - A0) * (i + 1.12) / N_ST; z = BALKON * (i + 1) / N_ST
    w.append(ringstueck(1.0, 2.02, a, b, max(0.1, z - 0.3), z - 0.05, STEIN if i % 2 else STEIND, 2))
    w.append(ringstueck(1.0, 2.05, a, b, z - 0.05, z, WL, 2))
gel = []
for i in range(0, N_ST + 1, 2):
    a = A0 + (A1 - A0) * i / N_ST; z = BALKON * i / N_ST
    w.append(rohr([pol(1.98, a, z), pol(1.98, a, z + 0.85)], 0.035, MESS, 5)); w.append(ico(0.06, pol(1.98, a, z + 0.88), GOLD, 1))
for i in range(25):
    a = A0 + (A1 - A0) * i / 24; gel.append(pol(1.98, a, BALKON * i / 24 + 0.82))
w.append(rohr(gel, 0.03, BLAU2, 5))
B0, B1 = grad(8), grad(172)
w += [ringstueck(1.0, 2.05, B0, B1, BALKON - 0.16, BALKON, WM, 12), ringstueck(1.96, 2.09, B0, B1, BALKON - 0.22, BALKON + 0.03, BLAU2, 12)]
for i in range(9):
    a = grad(26) + (B1 - grad(26)) * i / 8
    w.append(rohr([pol(1.98, a, BALKON), pol(1.98, a, BALKON + 0.85)], 0.035, MESS, 5)); w.append(ico(0.06, pol(1.98, a, BALKON + 0.88), GOLD, 1))
for h in (0.45, 0.82):
    w.append(rohr([pol(1.98, grad(26) + (B1 - grad(26)) * i / 14, BALKON + h) for i in range(15)], 0.03, BLAU2, 5))
for g in (30, 62, 118, 150):  # geschwungene Balkon-Stützen
    a = grad(g); w.append(rohr([pol(1.05, a, 1.75), pol(1.25, a, 2.3), pol(1.9, a, 2.62)], [0.07, 0.08, 0.06], WD, 5))
# Türen unten und oben, leuchtend, runder Wulst; Sternkarten-Scheibe dazwischen
for z, y in ((0.18, 1.13), (BALKON, 1.04)):
    w += [tueren_bogen(0.74, 1.62, LICHT, (0, y, z), 0.14), bogenrahmen(0.86, 1.72, 0.07, WD, (0, y + 0.05, z))]
    w += [box((0.05, 0.05, 1.45), (0, y + 0.08, z + 0.74), WD), box((0.7, 0.05, 0.05), (0, y + 0.08, z + 0.95), WD)]
w += [ringstueck(1.2, 1.98, grad(74), grad(106), 0.12, 0.2, ROT, 3)]
w += [cyl(0.36, 0.08, (0, 1.17, 2.22), NACHT, 20, rot=(pi / 2, 0, 0)), kreis(0.36, 0.05, (0, 1.2, 2.22), GOLD, 20, 5), stern(0.2, 0.06, (0, 1.22, 2.22), STERN)]
for k in range(6):
    w.append(ico(0.025, (cos(k * 1.05) * 0.27, 1.22, 2.22 + sin(k * 1.05) * 0.27), STERN, 1))
for g, z in ((205, 2.35), (255, 1.55), (330, 1.7), (215, 3.7), (270, 3.9), (325, 3.7), (30, 3.75), (150, 3.75)):  # Bullaugen
    a = grad(g); r = 1.17 - (z - 0.6) * 0.03
    w += setze([cyl(0.2, 0.1, (0, 0, 0), LICHT, 10, rot=(pi / 2, 0, 0)), kreis(0.21, 0.04, (0, 0.05, 0), MESS, 12, 5), box((0.4, 0.04, 0.04), (0, 0.06, 0), MESS)], pol(r - 0.06, a, z), (0, 0, a - pi / 2))
# Kartentisch am Eingang: schräge Sternkarte, Kartenrollen
kt = [dreh([(0.2, 0), (0.12, 0.1), (0.07, 0.4), (0.12, 0.8)], WD, 8), box((0.74, 0.5, 0.06), (0, 0, 0.88), WM, 0.02, rot=(0.5, 0, 0)), box((0.64, 0.42, 0.02), (0, 0.02, 0.925), NACHT, rot=(0.5, 0, 0))]
kp = [(-0.24, -0.08), (-0.1, 0.1), (0.05, 0.02), (0.14, 0.13), (0.25, -0.1)]
kp = [Vector((x, 0.02 + y * cos(0.5), 0.945 + y * sin(0.5))) for x, y in kp]
kt += [ico(0.032, p, STERN, 1) for p in kp] + [rohr([p, q], 0.01, STERN, 4) for p, q in zip(kp, kp[1:])]
kt += [cyl(0.06, 0.5, (0.0, -0.3, 0.62), PAP, 7, rot=(0, pi / 2, 0)), cyl(0.05, 0.5, (0.03, -0.3, 0.72), PAP, 7, rot=(0, pi / 2, 0))]
w += setze(kt, (1.18, 1.36, 0.14), (0, 0, grad(-42)))
# Armillar-Kugel am Balkon-Ende
ar = [dreh([(0.13, 0), (0.05, 0.12), (0.05, 0.5), (0.09, 0.55)], WD, 7), kreis(0.26, 0.022, (0, 0, 0.82), GOLD, 16, 4), kreis(0.26, 0.022, (0, 0, 0.82), GOLD, 16, 4, rot=(0, 0, pi / 2)),
      kreis(0.27, 0.022, (0, 0, 0.82), MESS, 16, 4, rot=(pi / 2 + 0.4, 0, 0)), ico(0.1, (0, 0, 0.82), BLAU2, 1)]
w += setze(ar, pol(1.68, grad(160), BALKON))
N(w, "Warte")

# Kuppel (dreht sich, Ursprung = Drehpunkt auf dem Kranz): 24 Felder, Spalt vorn, goldene Sterne
R = 1.6
KS = 24
def spalt(a, z):
    return abs(a - pi / 2) < grad(16) and z > 0.2
prof = [(R, 0.0), (R, 0.1)] + [(cos(e) * R, 0.1 + sin(e) * R) for e in (grad(x) for x in (12, 25, 38, 51, 64, 77))] + [(0.02, 0.1 + R)]
k = [dreh(prof, BLAU, KS, luecke=lambda a, z: spalt(a, z) and z < R * 0.98, start=tau / KS / 2)]
k.append(dreh([(r * 0.93, z * 0.93 + 0.02) for r, z in prof], mat("KuppelInnen", (0.55, 0.36, 0.2)), KS, luecke=lambda a, z: spalt(a, z) and z < R * 0.95, start=tau / KS / 2))
for s in (-1, 1):  # goldene Kanten am Spalt
    k.append(rohr([(s * cos(grad(74)) * cos(e) * R * 1.02, sin(grad(74)) * cos(e) * R * 1.02, 0.1 + sin(e) * R * 1.02) for e in (grad(x) for x in (0, 14, 28, 42, 56, 70, 84))], 0.05, GOLD, 5))
k += [dreh([(R + 0.02, -0.02), (R + 0.09, 0.03), (R + 0.02, 0.13)], GOLD, KS), dreh([(0.3, R + 0.02), (0.22, R + 0.14), (0.08, R + 0.2), (0.05, R + 0.5)], GOLD, 10)]
k.append(kreis(0.22, 0.05, (0, 0, R + 0.72), STERN, 14, 5, von=grad(60), bis=grad(300)))
k.append(stern(0.13, 0.05, (0.1, 0, R + 0.72), STERN))
rs = random.Random(7)
for e, n, gr in ((20, 9, 0.17), (43, 7, 0.14), (64, 4, 0.11)):
    for i in range(n):
        a = pi / 2 + (i + 1) / (n + 1) * tau * 0.94 + 0.19 + (0.06 if n % 2 else -0.05)
        el = grad(e + rs.uniform(-4, 4)); q = Vector((cos(a) * cos(el), sin(a) * cos(el), sin(el)))
        o = stern(gr * rs.uniform(0.85, 1.15), 0.035, (0, 0, 0), STERN)
        o.rotation_euler = q.to_track_quat('Y', 'Z').to_euler(); o.location = q * R * 1.0 + Vector((0, 0, 0.1))
        k.append(o)
for i in range(16):
    a = pi / 2 + 0.45 + rs.random() * 5.3; el = grad(rs.uniform(10, 72)); k.append(ico(0.035, Vector((cos(a) * cos(el), sin(a) * cos(el), sin(el))) * R * 1.005 + Vector((0, 0, 0.1)), STERN, 1))
N(k, "WarteKuppel")
# Fernrohr (kippt um Godot X, Ursprung = Drehpunkt in der Kuppel), zeigt nach +Y
q = (-pi / 2, 0, 0)
f = [dreh([(0.2, -0.75), (0.22, -0.3), (0.26, 0.5)], MESS, 14, rot=q), dreh([(0.3, 0.45), (0.33, 1.2), (0.37, 2.0), (0.43, 2.1), (0.43, 2.28)], MESS, 14, rot=q), dreh([(0.35, 2.29), (0.02, 2.31)], LINSE, 14, rot=q),
     dreh([(0.1, -1.15), (0.09, -0.9), (0.15, -0.74)], WD, 10, rot=q)]
for y, r in ((-0.3, 0.25), (0.5, 0.34), (1.25, 0.36), (1.95, 0.4)):
    f.append(dreh([(r - 0.04, y - 0.07), (r + 0.02, y - 0.05), (r + 0.02, y + 0.05), (r - 0.04, y + 0.07)], BLAU2 if y > 0 else GOLD, 14, rot=q))
f += [rohr([(0.42, 0.1, 0.32), (0.42, 1.1, 0.42)], [0.05, 0.07], GOLD, 7), rohr([(0.2, 0.5, 0.15), (0.42, 0.5, 0.35)], 0.03, EISEN, 5), cyl(0.09, 0.95, (0, 0, 0), EISEN, 8, rot=(0, pi / 2, 0)),
      cyl(0.18, 0.08, (0.48, 0, 0), GOLD, 10, rot=(0, pi / 2, 0)), cyl(0.18, 0.08, (-0.48, 0, 0), GOLD, 10, rot=(0, pi / 2, 0))]
N(f, "WarteRohr")

# ================================================================ TELEPORTER: zwei verdrehte Wurzeln bilden den Ring, violette Kristalle
VIO = mat("WurzelRinde", (0.42, 0.24, 0.52)); VIO2 = mat("WurzelRindeHell", (0.62, 0.38, 0.70)); KR = mat("KristallLila", (0.75, 0.38, 1.0), 0, 0.3, emit=(0.42, 0.12, 0.7))
KR2 = mat("KristallTuerkis", (0.25, 0.95, 0.9), 0, 0.3, emit=(0.08, 0.6, 0.6)); SOCK = mat("SteinLila", (0.46, 0.42, 0.58)); SOCKH = mat("SteinLilaHell", (0.62, 0.57, 0.74))
p = []
def oval(prof, m, n=18):
    o = dreh(prof, m, n); o.scale = (1.0, 0.42, 1.0); bpy.context.view_layer.update()
    return o
p += [oval([(2.62, 0), (2.62, 0.16), (2.5, 0.22)], SOCK), oval([(2.2, 0.2), (2.2, 0.36), (2.1, 0.42)], SOCKH)]
for ph, m in ((0.0, VIO), (tau / 3, VIO2), (2 * tau / 3, VIO)):
    pts = []; ra = []
    for i in range(61):
        t = i / 60 * tau - pi / 2; v = ph + i / 60 * tau * 7
        r = 2.0 + cos(v) * 0.17; pts.append((cos(t) * r, sin(v) * 0.2, 2.2 + sin(t) * r)); ra.append(0.17 + 0.03 * sin(t * 3 + ph))
    p.append(rohr(pts, ra, m, 6))
for s in (-1, 1):  # Wurzelfüße krallen sich in den Sockel
    for dx, dy in ((0.55, 0.25), (0.35, -0.4), (0.75, -0.05)):
        p.append(rohr([(s * 1.25, 0, 0.62), (s * (1.3 + dx * 0.5), dy * 0.7, 0.62), (s * (1.4 + dx), dy, 0.2), (s * (1.5 + dx * 1.15), dy * 1.2, 0.12)], [0.24, 0.19, 0.12, 0.03], VIO2 if dy < 0 else VIO, 6))
rs = random.Random(3)
for i, g in enumerate((90, 52, 128, 18, 162, -14, 194)):  # Kristalle rundum, oben der größte
    a = grad(g); d = Vector((cos(a), 0, sin(a))); b = Vector((0, 0, 2.2)) + d * 2.12; L = (0.95, 0.62, 0.62, 0.5, 0.5, 0.42, 0.42)[i]
    p.append(kristall(b, d, L, L * 0.24, KR if i % 2 == 0 else KR2, 6))
    for s in (-1, 1):
        p.append(kristall(b + Vector((-d.z, 0, d.x)) * s * L * 0.2, d + Vector((-d.z, 0.25 * s, d.x)) * s * 0.55, L * 0.55, L * 0.15, KR2 if i % 2 == 0 else KR, 5))
for x, y in ((-2.2, 0.55), (2.25, 0.5), (2.2, -0.5), (-2.15, -0.55)):
    for j in range(3):
        p.append(kristall((x + rs.uniform(-0.12, 0.12), y + rs.uniform(-0.1, 0.1), 0.05), (rs.uniform(-0.4, 0.4), rs.uniform(-0.3, 0.3), 1), rs.uniform(0.3, 0.6), 0.09, KR if j % 2 else KR2, 5))
for x, y in ((-1.6, 0.6), (1.4, 0.72), (0.9, -0.75), (-0.7, -0.8)):
    p.append(ico(0.22, (x, y, 0.4), MOOS, 1, (1.5, 0.9, 0.4)))
for i in range(5):  # Runen-Pfeile am Boden zeigen in den Ring
    p.append(prism([(-0.16, 0), (0.16, 0), (0, -0.18)][::-1], 0.03, ((i - 2) * 0.62, 0.62, 0.43), KR2, plane='XY'))
N(p, "Portal")
N([dreh([(1.78, -0.02), (1.78, 0.02)], KR2, 32, rot=(pi / 2, 0, 0))], "PortalScheibe")

# ================================================================ ABSCHIEDSTAFEL: zwei runde Flügel, links bleibt (Baum), rechts fliegt weg (Vogel)
GRN = mat("SchildHolzGruen", (0.25, 0.62, 0.28)); GRND = mat("SchildHolzGruenD", (0.14, 0.40, 0.20)); RTS = mat("SchildHolzRot", (0.82, 0.25, 0.18)); RTSD = mat("SchildHolzRotD", (0.55, 0.14, 0.12))
WEISS = mat("Weiss", (0.97, 0.95, 0.90))
a = []
for s, m, md in ((1, GRN, GRND), (-1, RTS, RTSD)):  # +x = von vorn links = BLEIBT
    a += [tueren_bogen(1.56, 3.02, md, (s * 0.8, 0.0, 0.42), 0.12, 10), tueren_bogen(1.44, 2.9, m, (s * 0.8, 0.045, 0.46), 0.1, 10), bogenrahmen(1.58, 3.04, 0.07, WD, (s * 0.8, 0.02, 0.42), 10, 6)]
    a += [box((1.42, 0.03, 1.62), (s * 0.76, 0.11, 1.44), PAP, 0.0), box((1.46, 0.05, 0.3), (s * 0.76, 0.116, 2.38), m, 0.02)]
    a += [rohr([(s * 1.45, 0, 0.55), (s * 1.5, 0.02, 0.2), (s * 1.62, 0.1, 0.0)], [0.09, 0.1, 0.14], WM, 6)]
a += [rohr([(0, 0, 0), (0, 0, 2.95), (0, 0, 3.15)], [0.12, 0.09, 0.05], WD, 7), ico(0.13, (0, 0, 3.22), LICHT, 1), dreh([(0.2, 3.32), (0.03, 3.5)], EISEN, 8), dreh([(0.15, 3.06), (0.17, 3.1)], EISEN, 8)]
# Zeichen im Bogen: Bäumchen mit Herzkrone / Vogel im Flug
a += [rohr([(0.8, 0.12, 2.6), (0.8, 0.13, 2.86)], 0.045, WM, 6), ico(0.17, (0.68, 0.12, 2.99), GRND, 1, (1, 0.5, 1)), ico(0.17, (0.92, 0.12, 2.99), GRND, 1, (1, 0.5, 1)), ico(0.19, (0.8, 0.13, 3.1), MOOS, 1, (1, 0.5, 1))]
a += [ico(0.12, (-0.8, 0.13, 2.86), WEISS, 1, (1.6, 0.5, 0.75)), blatt((-0.78, 0.14, 2.88), (0.5, 0.1, 1), 0.42, 0.24, WEISS, 0.7, 3, 0.1, (1, 0, -0.4)), blatt((-0.84, 0.14, 2.88), (-0.7, 0.1, 0.8), 0.42, 0.24, WEISS, 0.7, 3, 0.1, (1, 0, 0.6)),
      dreh([(0.035, 0), (0.002, 0.12)], GOLD, 5, (-1.0, 0.13, 2.86), rot=(0, -pi / 2, 0))]
for x, z in ((1.5, 0.62), (0.15, 0.5), (1.36, 3.05), (1.52, 2.6)):
    a.append(blatt((x, 0.08, z), (0.3 if x > 1 else -0.2, 0.7, 0.6), 0.34, 0.2, MOOS, 0.9, 3))
N(a, "Abschiedstafel")

# ================================================================ EXPEDITION: Zeltplanen-Tor mit riesigem Kompass, Strohdach-Ausguck, Logbuch-Zelt
PLANE = mat("PlaneOrange", (0.95, 0.52, 0.16)); PLANEH = mat("PlaneCreme", (0.97, 0.87, 0.65)); NROT = mat("NadelRot", (0.86, 0.17, 0.13)); STROH = mat("Stroh", (0.93, 0.76, 0.34)); STROHD = mat("StrohDunkel", (0.76, 0.56, 0.22))
TUERK = mat("KistenHolzTuerkis", (0.20, 0.58, 0.56)); LEDER = mat("Leder", (0.52, 0.29, 0.15))
t = []
for s in (-1, 1):
    t += [rohr([(s * 1.72, 0, 0), (s * 1.7, 0, 2.0), (s * 1.62, 0, 4.1)], [0.24, 0.19, 0.15], RINDE, 8), cyl(0.15, 0.04, (s * 1.62, 0, 4.12), RING, 8), dreh([(0.42, 0), (0.36, 0.22), (0.25, 0.34)], STEIN, 9, (s * 1.72, 0, 0))]
    for z in (0.95, 2.85, 3.35):
        t.append(dreh([(0.235, z - 0.09), (0.25, z), (0.235, z + 0.09)], SEIL, 8, (s * 1.69, 0, 0)))
    # Fackel-Laterne außen am Pfosten
    t += [rohr([(s * 1.66, 0.12, 2.98), (s * 1.66, 0.42, 3.02), (s * 1.66, 0.46, 2.86)], 0.025, EISEN, 5), dreh([(0.15, 0.24), (0.03, 0.36)], EISEN, 7, (s * 1.66, 0.46, 2.5)), cyl(0.1, 0.24, (s * 1.66, 0.46, 2.62), LICHT, 7), cyl(0.13, 0.04, (s * 1.66, 0.46, 2.48), EISEN, 7)]
    # Planenflügel: abgespanntes Segel zur Seite
    bm = bmesh.new(); g = []
    for i in range(6):
        u = i / 5; x = s * (1.62 + u * 1.5); zo = 3.75 - u * 2.15 + sin(u * pi) * -0.28; zu = 1.75 - u * 1.0
        g.append([bm.verts.new((x, sin(u * pi) * 0.22 - 0.05 - v * 0.05, zo + (zu - zo) * v)) for v in (0, 0.33, 0.66, 1)])
    for q0, q1 in zip(g, g[1:]):
        for j in range(3):
            bm.faces.new((q0[j], q1[j], q1[j + 1], q0[j + 1]))
    if s < 0:
        t.append(aus(bm, PLANE))
    else:
        bm.free()
# geschwungener Querbalken + Planen-Volant
t += [rohr([(-2.25, 0, 3.78), (-1.2, 0, 3.6), (0, 0, 3.52), (1.2, 0, 3.6), (2.25, 0, 3.78)], [0.12, 0.17, 0.19, 0.17, 0.12], RINDE, 8)]
for i in range(9):
    x = -1.42 + i * 0.355
    t.append(prism([(x - 0.18, 3.36), (x + 0.18, 3.36), (x + 0.18, 3.08), (x, 2.93), (x - 0.18, 3.08)][::-1], 0.05, (0, 0.17, 0), PLANE if i % 2 else PLANEH, plane='XZ'))
# Schild "ERKUNDUNG" an Seilen (Fläche bleibt auf y=0.1)
t += [box((2.24, 0.1, 0.5), (0, 0.04, 2.55), WL, 0.05), rohr([(-0.9, 0.02, 3.1), (-0.9, 0.02, 2.78)], 0.025, SEIL, 4), rohr([(0.9, 0.02, 3.1), (0.9, 0.02, 2.78)], 0.025, SEIL, 4)]
# Riesen-Kompass auf dem Balken
c = (0, 0.05, 4.62)
t += [cyl(0.98, 0.22, c, WD, 24, rot=(pi / 2, 0, 0)), kreis(0.98, 0.1, (0, 0.14, 4.62), MESS, 28, 6), cyl(0.88, 0.05, (0, 0.17, 4.62), PAP, 24, rot=(pi / 2, 0, 0)), stern(0.8, 0.05, (0, 0.2, 4.62), TUERK, zacken=4, innen=0.3), stern(0.5, 0.045, (0, 0.2, 4.62), MESS, zacken=4, innen=0.4, rot=(0, pi / 4, 0))]
nd = [prism([(-0.13, 0), (0, 0), (0, 0.76)], 0.05, m=NROT, plane='XZ'), prism([(0, 0), (0.13, 0), (0, 0.76)], 0.05, m=NROT, plane='XZ'), prism([(-0.13, 0), (0.13, 0), (0, -0.76)][::-1], 0.05, m=WEISS, plane='XZ'), cyl(0.1, 0.1, (0, 0.02, 0), GOLD, 10, rot=(pi / 2, 0, 0))]
t += setze(nd, (0, 0.3, 4.62), (0, 0.45, 0))
t += [dreh([(0.13, 0), (0.17, 0.08), (0.06, 0.18)], MESS, 8, (0, 0.05, 5.66)), kreis(0.13, 0.04, (0, 0.05, 5.94), MESS, 12, 5)]
# Rucksack mit Schlafrolle lehnt am rechten Pfosten (von vorn links), Paddel am anderen
rk = [dreh([(0.3, 0), (0.36, 0.2), (0.33, 0.62), (0.2, 0.78)], TUERK, 9), ico(0.24, (0, 0.24, 0.3), PLANE, 1, (1, 0.6, 0.9)), cyl(0.15, 0.86, (0, 0, 0.92), PLANEH, 9, rot=(0, pi / 2, 0)), cyl(0.16, 0.08, (-0.25, 0, 0.92), LEDER, 9, rot=(0, pi / 2, 0)), cyl(0.16, 0.08, (0.25, 0, 0.92), LEDER, 9, rot=(0, pi / 2, 0)), box((0.07, 0.06, 0.6), (-0.15, 0.31, 0.45), LEDER, rot=(0.1, 0, 0)), box((0.07, 0.06, 0.6), (0.15, 0.31, 0.45), LEDER, rot=(0.1, 0, 0))]
t += setze(rk, (2.35, 0.25, 0), (0, 0, 0.2))
N(t, "Tor")
# Logbuch: Tafel im kleinen Zeltdach, davor Pult mit dickem Buch
lb = [rohr([(x, 0, 0), (x * 0.97, 0, 2.5)], [0.1, 0.07], RINDE, 7) for x in (-0.98, 0.98)]
lb += [box((1.8, 0.08, 1.14), (0, 0, 1.52), mat("Kork", (0.72, 0.52, 0.30)), 0.02)]
bm = bmesh.new(); g = []
for i in range(9):  # Zeltdach, geschwungen
    u = -1 + i / 4; z = 2.98 - abs(u) ** 0.75 * 0.42
    g.append([bm.verts.new((u * 1.22, y, z - abs(y) * 0.25)) for y in (0.42, 0.0, -0.32)])
for i, (q0, q1) in enumerate(zip(g, g[1:])):
    for j in range(2):
        bm.faces.new((q0[j], q1[j], q1[j + 1], q0[j + 1]))
lb.append(aus(bm, PLANE))
lb += [box((1.2, 0.05, 0.3), (0, 0.075, 2.33), WL, 0.03)]
lb += [box((0.85, 0.03, 0.62), (-0.4, 0.06, 1.55), PAP), rohr([(-0.72, 0.09, 1.42), (-0.5, 0.09, 1.62), (-0.35, 0.09, 1.5), (-0.12, 0.09, 1.72)], 0.018, NROT, 4), box((0.12, 0.02, 0.03), (-0.1, 0.09, 1.73), NROT, rot=(0, 0.8, 0)), box((0.12, 0.02, 0.03), (-0.1, 0.09, 1.73), NROT, rot=(0, -0.8, 0)), ico(0.07, (-0.6, 0.075, 1.72), MOOS, 1, (1.4, 0.3, 0.8)), ico(0.06, (-0.24, 0.075, 1.4), MOOS, 1, (1.4, 0.3, 0.8))]
for i in range(4):
    lb.append(box((0.27, 0.025, 0.2), (0.3 + (i % 2) * 0.36, 0.06, 1.8 - i * 0.2), (PAP, TUERK, PLANEH, PLANE)[i], rot=(0, random.uniform(-0.18, 0.18), 0)))
lb += [dreh([(0.24, 0), (0.12, 0.12), (0.09, 0.6), (0.16, 0.92)], RINDE, 8, (0, 0.75, 0)), box((0.62, 0.44, 0.06), (0, 0.75, 1.0), WM, 0.02, rot=(0.35, 0, 0)), box((0.56, 0.36, 0.04), (0, 0.76, 1.04), NROT, rot=(0.35, 0, 0)),
       box((0.26, 0.32, 0.06), (-0.135, 0.76, 1.085), PAP, 0.01, rot=(0.35, -0.12, 0)), box((0.26, 0.32, 0.06), (0.135, 0.76, 1.085), PAP, 0.01, rot=(0.35, 0.12, 0)), rohr([(0.3, 0.66, 1.03), (0.42, 0.6, 1.32)], [0.012, 0.03], WEISS, 5)]
N(lb, "Logbuch")
# Ausguck: vier schräge Rundhölzer, runder Korb, spitzes Strohdach (Boden auf 3.0 m, Leiter vorn)
au = [rohr([(x * 0.96, y * 0.96, 0), (x * 0.78, y * 0.78, 3.0), (x * 0.72, y * 0.72, 4.7)], [0.12, 0.1, 0.08], RINDE, 7) for x in (-1, 1) for y in (-1, 1)]
au += [dreh([(1.12, 2.86), (1.12, 3.0)], WM, 12)]
for i in range(16):  # Korb aus stehenden Latten, vorn offen für die Leiter
    a_ = i * tau / 16
    if abs((a_ - pi / 2 + pi) % tau - pi) > 0.36:
        au.append(rohr([pol(1.06, a_, 2.9), pol(1.12, a_, 3.72)], 0.075, TUERK if i % 2 else PLANEH, 4))
au += [rohr([pol(1.13, pi / 2 + 0.42 + (tau - 0.84) * i / 16, 3.74) for i in range(17)], 0.05, SEIL, 5)]
au += [dreh([(1.5, 4.42), (1.0, 4.86), (0.45, 5.5), (0.06, 6.05)], STROH, 12), dreh([(1.56, 4.34), (1.5, 4.5), (1.2, 4.66)], STROHD, 12), dreh([(1.08, 4.8), (0.9, 5.02)], STROHD, 12), rohr([(0, 0, 5.95), (0, 0, 6.6)], 0.03, WD, 5), prism([(0, 6.3), (0.55, 6.44), (0, 6.6)][::-1], 0.03, m=PLANE, plane='XZ')]
for s in (-1, 1):
    au.append(rohr([(s * 0.3, 1.5, 0), (s * 0.28, 1.12, 3.55)], 0.045, WL, 5))
for i in range(9):
    z = 0.28 + i * 0.35; au.append(rohr([(-0.32, 1.5 - z * 0.107, z), (0.32, 1.5 - z * 0.107, z)], 0.035, WM, 5))
for s in (-1, 1):
    au.append(rohr([(s * 0.94, 0.94, 0.7), (-s * 0.8, 0.8, 2.6)], 0.05, WM, 5)); au.append(rohr([(0.94, s * 0.94, 0.7), (0.8, -s * 0.8, 2.6)], 0.05, WM, 5))
N(au, "Ausguck")

# ================================================================ WÄCHTER-TOR: zwei uralte Baumriesen neigen sich zueinander, Gesicht mit Geweih
BORK = mat("WaechterRinde", (0.30, 0.38, 0.36)); BORKH = mat("WaechterRindeHell", (0.44, 0.54, 0.48)); RUNE = mat("Rune", (0.4, 0.95, 1.0), emit=(0.2, 0.75, 0.95)); LAUB = mat("LaubBlau", (0.16, 0.50, 0.46)); LAUBH = mat("LaubBlauHell", (0.30, 0.70, 0.58))
g = []
for s in (-1, 1):
    for dx, dy, r in ((0, 0, 0.55), (0.42, 0.28, 0.32), (0.3, -0.34, 0.34)):  # verdrehte Stämme
        g.append(rohr([(s * (2.75 + dx), dy * 1.3, 0), (s * (2.5 + dx * 0.7), dy, 1.2), (s * (2.45 + dx * 0.3), -dy * 0.8, 2.9), (s * (2.0 + dx * 0.2), dy * 0.4, 4.3), (s * 1.1, 0, 5.15), (0, 0, 5.4)], [r * 1.25, r, r * 0.95, r * 0.9, r * 0.8, r * 0.7], BORK if dx == 0 else BORKH, 8))
    for a_ in (0.2, 1.4, 2.7, 3.9, 5.2):  # Wurzeln
        d = pol(1, a_); b = Vector((s * 2.8, 0, 0))
        if d.x * s < -0.5: d.x *= 0.45
        g.append(rohr([b + Vector((0, 0, 0.75)) + d * 0.35, b + d * 0.85 + Vector((0, 0, 0.32)), b + d * 1.35 + Vector((0, 0, 0.02))], [0.24, 0.16, 0.04], BORK, 6))
    for z, x in ((1.3, 2.5), (2.3, 2.42), (3.3, 2.32)):  # Runen auf dem Stamm
        q0 = (s * x, 0.62 if z < 3 else 0.5, z)
        g += [kreis(0.17, 0.035, q0, RUNE, 10, 4), rohr([(q0[0], q0[1], z - 0.3), (q0[0], q0[1] + 0.02, z + 0.3)], 0.03, RUNE, 4)]
    # Geweih-Äste
    g.append(rohr([(s * 0.75, 0, 5.8), (s * 1.5, -0.05, 6.5), (s * 1.9, 0, 7.4), (s * 1.75, 0, 8.1)], [0.2, 0.15, 0.1, 0.03], BORKH, 6))
    g.append(rohr([(s * 1.6, 0, 6.65), (s * 2.4, 0, 6.95), (s * 2.75, 0, 7.55)], [0.12, 0.09, 0.02], BORKH, 6))
    g.append(rohr([(s * 1.85, 0, 7.3), (s * 1.35, 0.1, 7.75)], [0.09, 0.02], BORKH, 5))
    for x, y, z, r in ((1.75, 0, 8.15, 0.5), (2.8, 0, 7.6, 0.46), (1.3, 0.1, 7.8, 0.32), (2.95, 0, 4.2, 0.5), (3.15, 0.1, 1.9, 0.34)):
        g.append(ico(r, (s * x, y, z), LAUB, 1, (1.1, 0.9, 0.75))); g.append(ico(r * 0.62, (s * x - 0.1, y + r * 0.45, z + r * 0.4), LAUBH, 1, (1.1, 0.9, 0.7)))
# Gesicht: Kopfklotz aus Wurzelholz, schläfrige Augen, Moosbart
g += [ico(1.0, (0, 0.05, 5.65), BORK, 2, (1.3, 0.85, 0.82)), ico(0.24, (0, 0.92, 5.52), BORKH, 1, (0.9, 1.0, 1.5)), ico(0.5, (0, -0.1, 6.35), LAUB, 1, (1.6, 1.1, 0.6)), ico(0.32, (0.3, 0.2, 6.55), LAUBH, 1, (1.4, 1, 0.6))]
for s in (-1, 1):
    g += [ico(0.27, (s * 0.5, 0.74, 5.72), STEIND, 1, (1.1, 0.5, 0.9)), ico(0.17, (s * 0.5, 0.88, 5.7), RUNE, 1, (1.1, 0.5, 0.9)), rohr([(s * 0.14, 0.92, 5.86), (s * 0.5, 0.98, 6.06), (s * 0.95, 0.7, 5.98)], [0.1, 0.13, 0.05], BORKH, 6)]
for i in range(7):  # Bart aus hängendem Moos
    x = (i - 3) * 0.24; L = 0.75 - abs(i - 3) * 0.13
    g.append(rohr([(x, 0.72, 5.3), (x * 1.05, 0.78, 5.1 - L * 0.3), (x * 1.0, 0.62, 5.25 - L)], [0.13, 0.12, 0.02], MOOS, 5))
for i in range(6):  # Trittplatten
    g.append(dreh([(0.42, 0), (0.38, 0.1)], STEIND if i % 2 else STEIN, 7, ((i % 2 - 0.5) * 1.3 + (i // 2 - 1) * 0.15, -0.9 + (i // 2) * 0.95, 0), start=i))
N(g, "WaechterTor")
bm = bmesh.new()  # Nebel-Vorhang in Bogenform, UV für den Wirbel
uv = bm.loops.layers.uv.new("UVMap")
pts = [(-2.15, 0.02), (2.15, 0.02), (2.05, 2.9), (1.6, 4.0), (0.8, 4.7), (0, 4.9), (-0.8, 4.7), (-1.6, 4.0), (-2.05, 2.9)]
fl = bm.faces.new([bm.verts.new((x, 0, z)) for x, z in pts])
for l in fl.loops:
    l[uv].uv = (l.vert.co.x / 5.0 + 0.5, 1.0 - l.vert.co.z / 5.0)
N([aus(bm, mat("NebelLicht", (0.55, 0.85, 1.0), emit=(0.35, 0.7, 1.0)))], "WaechterNebel")

# ================================================================ DENKMAL: goldene Riesen-Axt im Lorbeerkranz auf hellem Rundsockel
MARM = mat("SteinHell", (0.90, 0.85, 0.76)); MARMD = mat("SteinSand", (0.72, 0.62, 0.48)); LORB = mat("LorbeerLaub", (0.22, 0.60, 0.26))
o = [dreh([(2.05, 0), (2.05, 0.2), (1.95, 0.26)], MARMD, 20), dreh([(1.7, 0.24), (1.7, 0.46), (1.6, 0.52)], MARM, 20), dreh([(1.38, 0.5), (1.3, 0.62), (1.24, 1.5), (1.42, 1.62), (1.42, 1.76)], MARM, 16), dreh([(1.45, 1.52), (1.5, 1.58), (1.45, 1.66)], GOLD, 20)]
o += [box((2.02, 0.5, 0.86), (0, 1.13, 1.1), WD, 0.05), box((2.12, 0.1, 0.09), (0, 1.39, 1.52), GOLD, 0.02), box((2.12, 0.1, 0.09), (0, 1.39, 0.68), GOLD, 0.02)]
for s in (-1, 1):
    o.append(box((0.09, 0.1, 0.92), (s * 1.03, 1.39, 1.1), GOLD, 0.02))
# Baumstumpf mit Wurzeln, Jahresringe
o += [dreh([(1.02, 1.72), (0.82, 1.95), (0.76, 2.5)], RINDE, 11, wob=lambda a, z: 1 + 0.07 * sin(a * 5)), cyl(0.7, 0.05, (0, 0, 2.5), RING, 11), cyl(0.42, 0.06, (0, 0, 2.51), WM, 11), cyl(0.36, 0.07, (0, 0, 2.51), RING, 11)]
for i in range(6):
    a_ = i * tau / 6 + 0.5; o.append(rohr([pol(0.62, a_, 2.15), pol(0.98, a_, 1.9), pol(1.25, a_ + 0.12, 1.77)], [0.2, 0.15, 0.05], RINDE, 6))
# Axt steht aufrecht im Stumpf, Schneide unten rechts, Blick +Y
ax = [rohr([(0, 0, -0.5), (0.03, 0, 0.6), (-0.03, 0, 1.6), (0.05, 0, 2.55), (0.12, 0, 2.75)], [0.1, 0.085, 0.085, 0.1, 0.13], WM, 8), dreh([(0.11, 2.62), (0.15, 2.7), (0.1, 2.85)], GOLD, 8, (0.12, 0, 0))]
kopf = [(-0.22, 0.24), (0.22, 0.2), (0.62, 0.42), (0.86, 0.0), (0.88, -0.5), (0.7, -0.95), (0.42, -0.42), (0.22, -0.3), (-0.22, -0.28), (-0.4, 0.0)]
bm = bmesh.new()  # Axtkopf mit dünner Schneide
vs = []
for si in (-1, 1):
    vs.append([bm.verts.new((x, si * (0.02 if x > 0.6 else 0.17 if x < 0.3 else 0.1), z)) for x, z in kopf])
    m_ = bm.verts.new((0.1, si * 0.2, -0.03))
    for i in range(len(kopf)):
        bm.faces.new((vs[-1][i], vs[-1][(i + 1) % len(kopf)], m_))
for i in range(len(kopf)):
    j = (i + 1) % len(kopf); bm.faces.new((vs[0][i], vs[0][j], vs[1][j], vs[1][i]))
kp_ = aus(bm, GOLD, (0, 0, 2.1)); kp_.scale = (1.3, 1.3, 1.3); bpy.context.view_layer.update(); ax.append(kp_)
o += setze(ax, (0, 0, 2.45), (0, 0.0, 0))
# Lorbeerkranz: zwei Zweige im Kreis, offen oben, darüber ein Stern
for s in (-1, 1):
    pts = [(s * sin(t_) * 1.42, -0.12, 3.95 - cos(t_) * 1.42) for t_ in (grad(4 + 148 * i / 14) for i in range(15))]
    o.append(rohr(pts, [0.075] * 10 + [0.06, 0.05, 0.045, 0.035, 0.02], GOLD, 5))
    for i in range(1, 14):
        q0, q1 = Vector(pts[i]), Vector(pts[min(i + 1, 14)]); d = (q1 - q0).normalized(); n_ = Vector((d.z, 0, -d.x))
        for e in (-1, 1):
            o.append(blatt(q0, d * 0.75 + n_ * e * 0.8 + Vector((0, 0.1, 0)), 0.44, 0.24, LORB if (i + e) % 3 else GOLD, 0.0, 2, 0.35, d.cross(Vector((0, 1, 0))) + d * 0.3))
o += [stern(0.36, 0.12, (0, -0.1, 5.75), GOLD), rohr([(-0.35, -0.02, 2.62), (0, 0.06, 2.55), (0.35, -0.02, 2.62)], 0.08, ROT, 6)]
for i in range(8):  # Blumen am Sockel
    a_ = i * tau / 8 + 0.4
    if abs(a_ - pi / 2) > 0.6:
        o += [ico(0.2, pol(1.72, a_, 0.33), MOOS, 1, (1.3, 1.1, 0.6)), ico(0.09, pol(1.8, a_ + 0.06, 0.47), (ROT, GOLD, WEISS)[i % 3], 1)]
N(o, "Denkmal")

# ================================================================ WETTERSTATION: Häuschen unter einem Riesen-Regenschirm, Wolken-Tafel
HBL = mat("HimmelHolz", (0.36, 0.66, 0.90)); HBLD = mat("HimmelHolzDunkel", (0.20, 0.42, 0.68)); SCHB = mat("SchirmStoffBlau", (0.14, 0.42, 0.86)); SCHW = mat("SchirmStoffWeiss", (0.96, 0.95, 0.90)); SCHG = mat("SchirmStoffGelb", (1.0, 0.78, 0.20)); WOLK = mat("WolkeWeiss", (0.95, 0.97, 1.0))
KUPF = mat("Kupfer", (0.80, 0.46, 0.26), 0.6, 0.4); TINT = mat("Tinte", (0.14, 0.11, 0.14))
b = [dreh([(1.12, 0), (1.12, 0.3), (1.02, 0.42)], STEIN, 14)]
b[0].scale = (0.92, 0.74, 1.0)
b += [box((1.62, 1.16, 0.12), (0, 0.04, 0.48), WM, 0.03)]
for i in range(9):  # runde Rückwand aus Brettern
    a_ = pi + pi * i / 8; q0 = (cos(a_) * 0.78, sin(a_) * 0.62 + 0.1, 1.1)
    b.append(box((0.31, 0.09, 1.2), q0, HBL if i % 2 else HBLD, 0.02, rot=(0, 0, a_ + pi / 2)))
b += [rohr([(s * 0.8, 0.52, 0.5), (s * 0.8, 0.52, 1.72)], 0.08, WL, 6) for s in (-1, 1)] + [rohr([(0, 0.52, 0.5), (0, 0.52, 1.72)], 0.055, WL, 6)]
for s in (-1, 1):
    b.append(rohr([(s * 0.8, 0.54, 1.35), (s * 0.62, 0.56, 1.58), (s * 0.4, 0.56, 1.66), (s * 0.18, 0.56, 1.58), (0, 0.54, 1.35)], 0.05, WL, 5))
b += [box((1.86, 1.3, 0.12), (0, 0.0, 1.76), HBLD, 0.04)]
# Barometer mit Messingrand (Zeiger steht im Spiel bei y=0.72)
b += [cyl(0.44, 0.18, (0, 0.58, 1.98), WD, 16, rot=(pi / 2, 0, 0)), kreis(0.42, 0.055, (0, 0.66, 1.98), MESS, 18, 5), cyl(0.36, 0.04, (0, 0.665, 1.98), PAP, 16, rot=(pi / 2, 0, 0))]
for i in range(7):
    a_ = -1.6 + i * 0.533; b.append(box((0.035, 0.02, 0.08), (sin(a_) * 0.29, 0.69, 1.98 + cos(a_) * 0.29), TINT if i % 3 else NROT, rot=(0, a_, 0)))
# Blumenkasten
b.append(box((1.6, 0.26, 0.2), (0, 0.8, 0.46), WM, 0.04))
for i in range(6):
    b += [ico(0.1, (-0.62 + i * 0.25, 0.86, 0.6), MOOS, 1, (1, 1, 0.7)), ico(0.075, (-0.62 + i * 0.25, 0.9, 0.7), (NROT, SCHG, WEISS)[i % 3], 1)]
# Riesenschirm: 8 Bahnen, blau/weiß, eine gelbe; Bogenkante, Spitze, Stock mit Griff
RS = 1.5
for i in range(8):
    bm = bmesh.new(); a0 = i * tau / 8 + tau / 16; g_ = []
    for e, z in ((0.03, 3.62), (0.35, 3.5), (0.68, 3.2), (0.92, 2.78), (1.0, 2.5)):
        zeile = []
        for u in (0, 0.5, 1):
            a_ = a0 + u * tau / 8; r = RS * e * (cos(tau / 16) + 0.05 if u == 0.5 else 1.0)
            zeile.append(bm.verts.new((cos(a_) * r, sin(a_) * r * 0.92, z + (0.14 if u == 0.5 and e == 1.0 else 0.04 if u == 0.5 else 0.0))))
        g_.append(zeile)
    for q0, q1 in zip(g_, g_[1:]):
        for j in (0, 1):
            bm.faces.new((q0[j], q0[j + 1], q1[j + 1], q1[j]))
    b.append(aus(bm, SCHG if i in (1, 5) else (SCHB if i % 2 else SCHW)))
    b.append(rohr([(cos(a0) * RS * e, sin(a0) * RS * e * 0.92, z - 0.02) for e, z in ((0.05, 3.62), (0.35, 3.5), (0.68, 3.2), (0.92, 2.78), (1.01, 2.48))], 0.025, EISEN, 4))
    b.append(ico(0.05, (cos(a0) * RS * 1.01, sin(a0) * RS * 0.93, 2.47), GOLD, 1))
b += [rohr([(0, 0, 1.7), (0, 0, 3.6)], 0.055, WD, 7), dreh([(0.1, 3.58), (0.06, 3.7), (0.02, 3.98)], GOLD, 8)]
# Mast + Regenmesser an den alten Stellen (Windbecher, Fahne, Wasserstand sitzen dort)
b += [rohr([(-1.75, -0.4, 0), (-1.75, -0.4, 4.62)], [0.11, 0.055], WEISS, 8), dreh([(0.26, 0), (0.2, 0.2), (0.12, 0.26)], STEIN, 8, (-1.75, -0.4, 0)), rohr([(-2.15, -0.4, 3.95), (-1.35, -0.4, 3.95)], 0.03, EISEN, 5), ico(0.09, (-1.35, -0.4, 3.95), GOLD, 1)]
for z in (0.9, 1.9, 2.9):
    b.append(dreh([(0.115, z - 0.2), (0.1, z + 0.2)], NROT, 8, (-1.75, -0.4, 0)))
b += [dreh([(0.18, 0), (0.09, 0.08), (0.06, 0.8), (0.14, 0.84)], WM, 8, (-1.75, 0.6, 0)), rohr([(-1.89, 0.56, 0.82), (-1.89, 0.56, 1.5)], 0.03, EISEN, 5), dreh([(0.1, 1.42), (0.22, 1.62), (0.24, 1.66)], KUPF, 10, (-1.75, 0.6, 0))]
for i in range(4):
    b.append(box((0.1, 0.02, 0.025), (-1.66, 0.7, 0.98 + i * 0.13), TINT))
# Vorhersage-Tafel: blauer Rahmen, Wolke obendrauf, Sonne schaut heraus
for x in (1.42, 4.38):
    b += [rohr([(x, 0.05, 0), (x, 0.05, 2.75)], [0.11, 0.08], HBLD, 8), ico(0.12, (x, 0.05, 2.8), SCHG, 1), dreh([(0.24, 0), (0.18, 0.18)], STEIN, 8, (x, 0.05, 0))]
b += [box((2.9, 0.12, 1.62), (2.9, 0.05, 1.48), HBLD, 0.03), box((2.72, 0.05, 1.42), (2.9, 0.115, 1.43), WL)]
b += [box((2.7, 0.3, 0.44), (2.9, 0.25, 2.56), HBLD, 0.05)]
for i in range(4):
    b.append(box((0.62, 0.04, 0.62), (1.9 + i * 0.667, 0.16, 1.62), HBL, 0.02))
for x, z, r in ((2.0, 2.92, 0.26), (2.38, 3.08, 0.36), (2.85, 3.14, 0.4), (3.3, 3.02, 0.33), (3.66, 2.9, 0.24)):
    b.append(ico(r, (x, 0.1, z), WOLK, 2 if r > 0.35 else 1, (1.1, 0.7, 0.85)))
b += [cyl(0.34, 0.1, (3.62, -0.08, 3.26), SCHG, 14, rot=(pi / 2, 0, 0))]
for i in range(9):
    s_ = setze([prism([(-0.08, 0.38), (0.08, 0.38), (0, 0.6)], 0.07, m=SCHG, plane='XZ')], (3.62, -0.08, 3.26), (0, i * tau / 9, 0)); b += s_
for i, x in enumerate((2.2, 2.7, 3.15)):  # Tropfen als Zier am Kopfbrett
    b.append(dreh([(0.01, -0.09), (0.06, 0.0), (0.045, 0.05), (0.01, 0.16)], HBL, 7, (1.72 if i == 0 else 4.08 if i == 1 else 4.24, 0.42, 2.56 if i < 2 else 2.5)))
N(b, "Wetterstation")

export(os.path.join(M, "abenteuer.glb"), list(teile.values()))
if len(sys.argv) > 2 and sys.argv[1] == "bild":
    z = sys.argv[3].split(",") if len(sys.argv) > 3 else list(teile)
    teile["WarteKuppel"].location = (0, 0, 5.04); teile["WarteKuppel"].rotation_euler = (0, 0, -0.5)
    teile["WarteRohr"].location = (0, 0, 5.3); teile["WarteRohr"].rotation_euler = (0.75, 0, -0.5)
    bpy.context.view_layer.update()
    for n_ in z:
        gr = [teile[n_]]
        if n_ == "Warte": gr += [teile["WarteKuppel"], teile["WarteRohr"]]
        render_icon(os.path.join(sys.argv[2], n_ + ".png"), gr, 480, cam_dir=(0.75, 1.7, 0.55))
else:
    teile["WarteKuppel"].location = (0, 0, 5.04); teile["WarteRohr"].location = (0, 0, 5.3); teile["WarteRohr"].rotation_euler = (0.75, 0, 0)
    bpy.context.view_layer.update()
    render_icon(os.path.join(I, "st_portal.png"), [teile["Portal"]], 160, cam_dir=(1.0, 1.6, 0.9))
    render_icon(os.path.join(I, "st_denkmal.png"), [teile["Denkmal"]], 128, cam_dir=(1.0, 1.7, 0.7))
    render_icon(os.path.join(I, "st_sternwarte.png"), [teile["Warte"], teile["WarteKuppel"], teile["WarteRohr"]], 160, cam_dir=(1.0, 1.6, 0.7))
print("OK abenteuer")
