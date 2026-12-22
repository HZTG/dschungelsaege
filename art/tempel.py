# Update 149 Dschungel-Tempel (Adrian schickte ein Bild: nur gestapelte Kisten mit einer Ziegel-Textur): ein uralter Holzfäller-Gott.
# Drei runde, brüchige Terrassen, breite Treppe nach vorn (+Y), oben ein versteinerter Riesen-Baumstumpf mit Gesicht:
# Axtklingen-Nase, leuchtende Augen, der offene Mund ist die Schatzkammer. Krone aus Riesenblättern, Wurzeln und Ranken überall.
# Maße für die Kollision stehen in tempel.gd (Terrassen 6.0/4.9/3.9 m, je 1.3 hoch; Treppe y 8.7 -> 3.6).
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from wild_kit import *
reset()
random.seed(15)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
SAND = mat("TempelStein", (0.74, 0.62, 0.43)); SANDD = mat("TempelSteinDunkel", (0.50, 0.42, 0.33)); PLATTE = mat("TempelLehm", (0.60, 0.52, 0.36))
RINDE = mat("GottRinde", (0.50, 0.37, 0.27)); RINDEH = mat("GottRindeHell", (0.68, 0.50, 0.33)); WURZ = mat("WurzelRinde", (0.40, 0.27, 0.18))
MOOS = mat("Moos", (0.38, 0.66, 0.20)); MOOSD = mat("MoosDunkel", (0.22, 0.46, 0.18)); BL1 = mat("BlattTuerkis", (0.10, 0.56, 0.48)); BL2 = mat("BlattGruen", (0.34, 0.70, 0.22)); BL3 = mat("BlattOrange", (0.98, 0.52, 0.14))
RUNE = mat("RuneTuerkis", (0.30, 1.0, 0.85), emit=(0.04, 0.36, 0.27)); GOLD = mat("Gold", (1.0, 0.76, 0.24), 0.25, 0.45); INNEN = mat("MaulErde", (0.20, 0.13, 0.12)); BLU = mat("BluetenBlatt", (0.98, 0.42, 0.62))
WD = mat("WoodDark", (0.36, 0.21, 0.12)); EISEN = mat("Eisen", (0.30, 0.31, 0.35), 0.5, 0.5)
H = 1.3
RAD = (6.0, 4.9, 3.9)
OBEN = 3 * H
t = []
rs = random.Random(4)
def treppe_frei(a, r, rand=1.75):  # vorn bleibt die Treppe frei
    return not (sin(a) > 0 and abs(cos(a) * r) < rand)
for k, r in enumerate(RAD):  # Terrassen: Kern + Kranz aus einzelnen, verschieden hohen, runden Steinen
    z = k * H
    t.append(dreh([(r - 0.18, z), (r - 0.3, z + H - 0.06), (r - 0.42, z + H)], (SANDD, PLATTE, SANDD)[k], 22, wob=lambda a, z: 1 + 0.012 * sin(a * 7)))
    n = int(r * 3.6)
    for i in range(n):
        a = i * tau / n + k * 0.2
        if not treppe_frei(a, r):
            continue
        luecke = rs.random() < 0.12
        for lage, (h0, h1) in enumerate(((0.02, 0.62), (0.64, H + 0.05))):
            if luecke and lage == 1:
                continue
            aa = a + lage * pi / n; b = tau / n * 0.48
            if not treppe_frei(aa, r):
                continue
            o = ringstueck(r - 0.5, r + rs.uniform(-0.06, 0.1) - lage * 0.07, aa - b, aa + b, z + h0, z + h1 + rs.uniform(-0.1, 0.06) * lage, SAND if rs.random() < 0.65 else SANDD, 1)
            t.append(o)
        if luecke:  # herausgebrochener Stein liegt davor
            t.append(ico(0.3, pol(r + 0.35, a, z + 0.16), SAND, 1, (1.1, 0.8, 0.7)))
    for i in range(7):  # Moospolster auf den Kanten
        a = rs.uniform(0, tau)
        if treppe_frei(a, r, 2.3):
            t.append(ico(rs.uniform(0.32, 0.6), pol(r - 0.2, a, z + H), MOOS if i % 2 else MOOSD, 1, (1.2, 1.2, 0.42)))
for i in range(9):  # Runen auf der mittleren Terrasse
    a = pi / 2 + (i - 4) * 0.62 + (0.0 if i != 4 else pi)
    if treppe_frei(a, RAD[1], 2.0):
        o = [kreis(0.24, 0.05, (0, 0, 0), RUNE, 8, 3), rohr([(0, 0, -0.42), (0, 0, 0.42)], 0.05, RUNE, 3), rohr([(-0.2, 0, 0.42 * (-1) ** i), (0, 0, 0.24 * (-1) ** i)], 0.045, RUNE, 3), rohr([(0.2, 0, 0.42 * (-1) ** i), (0, 0, 0.24 * (-1) ** i)], 0.045, RUNE, 3)]
        t += setze(o, pol(RAD[1] + 0.1, a, H * 1.5), (0, 0, a - pi / 2))
# ---- Treppe: 13 Stufen, jede aus 2-3 ausgetretenen Platten, ein paar gebrochen
NS = 13
for i in range(NS):
    y = 8.7 - (i + 0.5) * 5.1 / NS; z = OBEN * (i + 1) / NS
    t.append(box((2.5, 0.5, 0.34), (0, y - 0.05, z - 0.2), SANDD))
    xs = [-1.3, rs.uniform(-0.5, 0.1), 1.3] if i % 3 else [-1.3, -0.45, 0.45, 1.3]
    for a, b in zip(xs, xs[1:]):
        if i in (3, 8) and b == 1.3:
            b = 0.95  # abgebrochene Ecke
        t.append(box((b - a - 0.05, 0.46, 0.16), ((a + b) / 2, y + rs.uniform(-0.03, 0.03), z - 0.075), SAND if (i + int(a * 3)) % 3 else PLATTE, rot=(rs.uniform(-0.02, 0.02), rs.uniform(-0.015, 0.015), 0)))
t.append(prism([(8.55, 0), (3.5, OBEN - 0.35), (3.5, 0)], 2.4, m=SANDD))
for s in (-1, 1):  # geschwungene Wangen: zwei steinerne Schlangenwurzeln neben der Treppe
    p = [(s * 1.62, 3.5, OBEN + 0.3), (s * 1.6, 4.6, OBEN - 0.45), (s * 1.66, 5.8, 2.35), (s * 1.6, 7.1, 1.35), (s * 1.7, 8.2, 0.55), (s * 1.95, 8.9, 0.28), (s * 2.45, 9.0, 0.12)]
    t.append(rohr(p, [0.3, 0.34, 0.38, 0.4, 0.38, 0.28, 0.08], WURZ, 8))
    t.append(prism([(8.2, 0), (3.6, OBEN - 0.1), (3.6, 0)], 0.5, (s * 1.55, 0, 0), SANDD))
# ---- Runde Steinköpfe unten links und rechts: dicke Backen, schmale Leuchtaugen, Moos-Mütze
def kopf(x, y, z, r, dreht):
    o = [ico(r, (0, 0, r * 0.95), SAND, 2 if r > 0.8 else 1, (1.0, 0.92, 1.05)), dreh([(r * 1.05, 0), (r * 1.0, r * 0.3)], SANDD, 12), ico(r * 0.3, (0, r * 0.88, r * 0.95), SANDD, 1, (0.8, 0.7, 1.3)),
         rohr([(-r * 0.72, r * 0.62, r * 1.38), (-r * 0.3, r * 0.9, r * 1.42), (0, r * 0.94, r * 1.3), (r * 0.3, r * 0.9, r * 1.42), (r * 0.72, r * 0.62, r * 1.38)], [r * 0.08, r * 0.15, r * 0.13, r * 0.15, r * 0.08], SANDD, 6),
         rohr([(-r * 0.42, r * 0.78, r * 0.52), (0, r * 0.93, r * 0.44), (r * 0.42, r * 0.78, r * 0.52)], [r * 0.07, r * 0.11, r * 0.07], SANDD, 5), ico(r * 0.72, (0, -r * 0.1, r * 1.75), MOOS, 1, (1.1, 1.0, 0.42)), ico(r * 0.2, (r * 0.4, r * 0.4, r * 1.85), BLU, 1)]
    for s in (-1, 1):
        o += [ico(r * 0.17, (s * r * 0.42, r * 0.8, r * 1.13), RUNE, 1, (1.4, 0.6, 0.55)), ico(r * 0.32, (s * r * 0.6, r * 0.6, r * 0.7), SAND, 1), rohr([(s * r * 0.95, 0, r * 1.25), (s * r * 1.12, 0, r * 0.95), (s * r * 0.95, 0, r * 0.65)], r * 0.14, SANDD, 5)]
    return setze(o, (x, y, z), (0, 0, dreht))
t += kopf(-3.2, 7.4, 0, 0.95, 0.12) + kopf(3.2, 7.4, 0, 0.95, -0.12)
t += kopf(-4.3, -4.5, 0, 0.7, 2.4) + kopf(4.55, 1.35, H, 0.5, -1.3) + kopf(-4.55, 1.35, H, 0.5, 1.3)

# ---- Der Gott: versteinerter Baumstumpf, Mund = Kammer (2.6 breit, 2.5 hoch)
MB, MH = 1.32, 2.45
def riefen(a, z):
    return 1 + 0.045 * sin(a * 9) + 0.025 * sin(a * 17 + z)
def maul(a, z):
    x = cos(a) * 2.75
    return sin(a) > 0 and abs(x) < MB + 0.12 and z < OBEN + MH - (0.45 if abs(x) > 1.0 else 0.0)
t.append(dreh([(3.05, OBEN), (2.8, OBEN + 0.8), (2.72, OBEN + 1.6), (2.78, OBEN + 2.45), (2.9, OBEN + 3.2), (2.72, OBEN + 4.3), (2.75, OBEN + 5.1), (3.0, OBEN + 5.7)], RINDE, 34, luecke=maul, wob=riefen))
t.append(dreh([(0.05, OBEN + 5.35), (2.85, OBEN + 5.5)], RINDEH, 20)); t.append(dreh([(0.05, OBEN + 5.42), (1.7, OBEN + 5.5)], PLATTE, 16))
# Kammer innen: Halbrund mit Tonnendecke, dunkel, Runenring hinten
k = []
bm = bmesh.new(); zl = []
for yy, f in ((2.55, 1.0), (1.2, 1.0), (-0.3, 0.96), (-0.9, 0.7)):
    zl.append([bm.verts.new((x * f, yy, OBEN + 0.03 + z * f)) for x, z in ((-1.4, 0), (-1.45, 1.5), (-1.05, 2.25), (0, 2.55), (1.05, 2.25), (1.45, 1.5), (1.4, 0))])
for p, q in zip(zl, zl[1:]):
    for i in range(6):
        bm.faces.new((p[i], p[i + 1], q[i + 1], q[i]))
bm.faces.new(zl[-1])
t.append(aus(bm, INNEN)); t.append(box((2.7, 3.6, 0.08), (0, 0.9, OBEN + 0.02), PLATTE))
t += [kreis(0.72, 0.06, (0, -0.82, OBEN + 1.35), RUNE, 18, 4), stern(0.5, 0.06, (0, -0.84, OBEN + 1.35), RUNE, zacken=8, innen=0.6)]
# Lippen und Zähne
t.append(rohr([(-1.5, 2.62, OBEN - 0.02), (-1.62, 2.55, OBEN + 1.0), (-1.32, 2.72, OBEN + 1.95), (-0.65, 2.92, OBEN + 2.42), (0, 3.0, OBEN + 2.52), (0.65, 2.92, OBEN + 2.42), (1.32, 2.72, OBEN + 1.95), (1.62, 2.55, OBEN + 1.0), (1.5, 2.62, OBEN - 0.02)], [0.32, 0.27, 0.27, 0.3, 0.32, 0.3, 0.27, 0.27, 0.32], RINDEH, 8))
for x, h in ((-0.95, 0.42), (-0.5, 0.36), (0.5, 0.36), (0.95, 0.42)):  # Sägezähne oben
    t.append(rohr([(x, 2.75, OBEN + 2.2 - abs(x) * 0.22), (x * 0.98, 2.8, OBEN + 2.2 - abs(x) * 0.22 - h)], [0.2, 0.03], SAND, 5))
# Nase = Axtklinge, Stiel läuft als Nasenrücken in die Stirn
nase = [(-0.22, 1.0), (0.22, 1.0), (0.3, 0.45), (0.85, -0.12), (0.45, -0.38), (0, -0.46), (-0.45, -0.38), (-0.85, -0.12), (-0.3, 0.45)]
bm = bmesh.new(); vo = [bm.verts.new((x, 3.42 if z > 0.3 else 3.3, OBEN + 3.25 + z)) for x, z in nase]; hi = [bm.verts.new((x * 1.05, 2.5, OBEN + 3.25 + z)) for x, z in nase]; mi = bm.verts.new((0, 3.62, OBEN + 3.3))
for i in range(len(nase)):
    j = (i + 1) % len(nase); bm.faces.new((vo[i], vo[j], mi)); bm.faces.new((vo[i], vo[j], hi[j], hi[i]))
t.append(aus(bm, SAND))
t.append(rohr([(0, 3.1, OBEN + 4.0), (0, 3.05, OBEN + 4.9), (0, 3.15, OBEN + 6.0), (0, 3.2, OBEN + 6.25)], [0.2, 0.17, 0.19, 0.24], RINDEH, 7))
for z in (4.35, 4.6, 4.85):
    t.append(dreh([(0.22, z - 0.07), (0.25, z), (0.22, z + 0.07)], GOLD, 8, (0, 3.08, OBEN)))
for s in (-1, 1):  # Augen, Brauen, Wangen, Ohr-Äste
    t += [ico(0.62, (s * 1.22, 2.38, OBEN + 3.72), INNEN, 1, (1.15, 0.55, 0.85)), ico(0.4, (s * 1.2, 2.66, OBEN + 3.68), RUNE, 2, (1.1, 0.42, 0.75)), ico(0.13, (s * 1.14, 2.85, OBEN + 3.68), INNEN, 1, (0.7, 0.5, 1.5))]
    t.append(rohr([(s * 0.35, 3.12, OBEN + 4.05), (s * 1.0, 3.05, OBEN + 4.45), (s * 1.8, 2.5, OBEN + 4.55), (s * 2.5, 1.7, OBEN + 4.25)], [0.22, 0.32, 0.27, 0.08], RINDEH, 7))
    t.append(ico(0.55, (s * 1.95, 2.05, OBEN + 2.75), RINDEH, 1, (0.9, 0.8, 0.7)))
    t.append(rohr([(s * 2.6, 0, OBEN + 3.0), (s * 3.4, 0.1, OBEN + 3.3), (s * 3.9, 0, OBEN + 4.0), (s * 3.8, 0, OBEN + 4.7)], [0.42, 0.33, 0.22, 0.05], RINDE, 7))
    for dx, dz, r in ((3.85, 4.75, 0.55), (4.2, 4.3, 0.36)):
        t.append(ico(r, (s * dx, 0, OBEN + dz), MOOS if r > 0.5 else MOOSD, 1, (1.1, 1.0, 0.65)))
# Dach: Krone aus Riesenblättern, hinten hoch, dazu Büsche und Blüten
for i in range(11):
    a = pi / 2 + (i - 5) * 0.47; hoch = 1.0 if i % 2 else 0.8
    vorn = abs(i - 5) < 1
    d = pol(0.55, a, 1.0)
    if not vorn:
        t.append(blatt(pol(2.35, a, OBEN + 5.5), d, 3.6 * hoch, 1.5, (BL1, BL2, BL2, BL1, BL3)[i % 5], 1.15, 5, 0.3))
for i in range(9):  # zweiter Kranz: steil nach oben, Mitte am höchsten
    a = pi / 2 + (i - 4) * 0.35 + pi
    t.append(blatt(pol(1.5, a, OBEN + 5.5), pol(0.28, a, 1.0), 3.9 - abs(i - 4) * 0.35, 1.25, (BL2, BL1, BL3, BL2, BL1, BL2, BL3, BL1, BL2)[i], 0.35, 5, 0.3))
for i in range(10):
    a = i * tau / 10 + 0.2; t.append(ico(rs.uniform(0.5, 0.8), pol(2.5, a, OBEN + 5.7), MOOS if i % 2 else MOOSD, 1, (1.1, 1.1, 0.55)))
    if i % 2:
        t.append(ico(0.2, pol(2.95, a, OBEN + 6.0), BLU, 1))
# Hängeranken am Kopf und an den Terrassen (nicht vor Mund, Augen und Treppe)
for i in range(16):
    a = pi / 2 + 0.95 + i * (tau - 1.9) / 15; L = rs.uniform(1.4, 4.2); p = [pol(2.95, a, OBEN + 5.6), pol(3.12, a + 0.03, OBEN + 5.6 - L * 0.5), pol(3.02, a - 0.02, OBEN + 5.6 - L)]
    t.append(rohr(p, [0.08, 0.06, 0.03], MOOSD, 3))
    for j in range(3):
        q = p[1].lerp(p[2], j / 2.5); t.append(blatt(q, pol(1, a + (j - 1) * 0.9, -0.3), 0.5, 0.3, BL2 if j % 2 else MOOS, 0.8, 2, 0.2))
    if i % 4 == 0:
        t.append(ico(0.16, p[2], BLU, 1))
# Wurzeln: fließen vom Gott über die Terrassen bis auf den Waldboden
for i, a in enumerate((2.55, 3.35, 4.1, 4.75, 5.5, 6.2, 0.55, 2.15, 0.98)):
    kurz = i > 6
    p = [pol(2.7, a, OBEN + 1.1), pol(3.35, a + 0.04, OBEN + 0.3), pol(3.95, a + 0.1, OBEN + 0.12), pol(4.35, a + 0.14, OBEN - 0.75), pol(4.85, a + 0.12, 2 * H + 0.14)]
    r = [0.5, 0.42, 0.34, 0.3, 0.27]
    if not kurz:
        p += [pol(5.2, a + 0.05, 1.9), pol(5.75, a, H + 0.14), pol(6.2, a - 0.05, 0.75), pol(6.8, a - 0.1, 0.1), pol(7.5, a - 0.12, 0.0)]; r += [0.26, 0.25, 0.22, 0.17, 0.04]
    else:
        p.append(pol(5.1, a + 0.05, 2 * H - 0.35)); r.append(0.05)
    t.append(rohr(p, r, WURZ if i % 2 else RINDE, 6))
# Farne auf den Terrassen
for i in range(9):
    a = rs.uniform(0, tau); k_ = i % 3; r = RAD[k_] - 0.45
    if treppe_frei(a, r, 2.6):
        for j in range(5):
            t.append(blatt(pol(r, a, k_ * H + H), pol(1, j * tau / 5 + a, 0.9), 0.95, 0.3, BL2 if i % 2 else BL1, 1.4, 3, 0.2))
# zwei Feuerschalen-Säulen am Mund: Baumstümpfe mit leuchtender Rune
for s in (-1, 1):
    t += [dreh([(0.32, OBEN), (0.24, OBEN + 0.15), (0.2, OBEN + 0.8), (0.34, OBEN + 0.95), (0.4, OBEN + 1.15)], SANDD, 9, (s * 2.25, 3.05, 0)), ico(0.27, (s * 2.25, 3.05, OBEN + 1.25), RUNE, 1, (1, 1, 1.3))]
tempel = dreiecke(join(t, "TempelGott"))

# ---- Truhe (steht in der Kammer) und der Schatz darin (eigenes Teil: leuchtet, solange etwas da ist)
c = [box((1.3, 0.8, 0.12), (0, 0, 0.06), SANDD, 0.03), box((1.16, 0.72, 0.5), (0, 0, 0.36), WD, 0.05)]
for x in (-0.5, 0, 0.5):
    c += [box((0.1, 0.78, 0.56), (x, 0, 0.37), GOLD, 0.02)]
c += [box((0.24, 0.08, 0.24), (0, 0.4, 0.5), GOLD, 0.03), box((1.2, 0.76, 0.06), (0, 0, 0.62), GOLD, 0.02), box((1.02, 0.58, 0.04), (0, 0, 0.64), INNEN)]
for i in range(6):  # offener runder Deckel, nach hinten geklappt
    a = -0.25 + i * 0.42
    c.append(box((1.16, 0.2, 0.07), (0, -0.5 - sin(a) * 0.3, 0.98 - cos(a) * 0.3), WD, 0.015, rot=(a, 0, 0)))
truhe = dreiecke(join(c, "TempelTruhe"))
g = [ico(0.42, (0, 0, 0.0), GOLD, 1, (1.15, 0.62, 0.4))]
rs = random.Random(2)
for i in range(14):
    a = rs.uniform(0, tau); q = rs.uniform(0.1, 0.4); g.append(cyl(0.09, 0.035, (cos(a) * q * 1.1, sin(a) * q * 0.55, 0.13 + (0.4 - q) * 0.25), GOLD, 7, rot=(rs.uniform(-0.6, 0.6), rs.uniform(-0.6, 0.6), 0)))
g += [kristall((0.1, 0, 0.1), (0.1, 0.1, 1), 0.48, 0.13, GOLD, 6), kristall((-0.2, 0.05, 0.08), (-0.4, 0.1, 1), 0.34, 0.09, GOLD, 5)]
schatz = dreiecke(join(g, "TempelSchatz"))
export(os.path.join(M, "tempel.glb"), [tempel, truhe, schatz])
truhe.location = (0, 1.1, OBEN + 0.05); schatz.location = (0, 1.1, OBEN + 0.72); bpy.context.view_layer.update()
if len(sys.argv) > 2 and sys.argv[1] == "bild":
    render_icon(os.path.join(sys.argv[2], "tempel1.png"), [tempel, truhe, schatz], 900, cam_dir=(0.55, 1.7, 0.45))
    render_icon(os.path.join(sys.argv[2], "tempel2.png"), [tempel, truhe, schatz], 600, cam_dir=(-1.6, -1.0, 0.7))
else:
    render_icon(os.path.join(I, "x_tempel.png"), [tempel, truhe, schatz], 160, cam_dir=(0.7, 1.7, 0.6))
print("OK tempel")
