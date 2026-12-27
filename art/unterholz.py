# Überarbeitung Zonen: Unterholz. Jedes Modell ist eine einzige Fläche mit Farbe je Dreieck (art/netz.py), alle teilen sich
# ein Material (shaders/unterholz.gdshader). Blender: z oben, Ursprung unten Mitte. -> models/unterholz.glb
# Welche Zone was bekommt, steht in unterholz.gd.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
from netz import *
reset()
random.seed(140)
W = mat("White", (1, 1, 1))
D = os.path.dirname(os.path.abspath(__file__))
out = []
T = 0.5; G = 0.0                       # Alpha: Farbe des Exemplars / leuchtet
def t(v, w=0.0): return (min(1, v * (1 + w)), v, max(0, v * (1 - w)), T)   # Farbe des Exemplars in Helligkeit v
def e(r, g, b): return (r, g, b, 1.0)  # eigene Farbe
def lin(r, g, b): return e(*[c ** 2.2 for c in (r, g, b)])
STIEL = lin(0.4, 0.58, 0.24); HOLZ = lin(0.46, 0.33, 0.22); HOLZH = lin(0.62, 0.46, 0.3); CREME = lin(0.95, 0.9, 0.78)
def w(a, r=1.0, h=0.0): return Vector((math.cos(a) * r, math.sin(a) * r, h))
def fertig(z, name):  # Update 210: was keiner sieht, bleibt weg. "...Weit" ist dieselbe Form mit weniger Dreiecken für weiter hinten (unterholz.gd, nur Handy)
    z.innen_weg(-0.35); out.append(z.obj(name, W)); out.append(z.obj_weit(name + "Weit", W, -0.35))
def laub(n, m): return t(0.5 + 0.35 * min(max(m.z / 0.9, 0), 1) + 0.15 * max(n.z, 0) + random.uniform(-0.05, 0.05), 0.04)


# ---- Gras: gebogene Halme, unten dunkel
z = Netz()
for i in range(13):
    a = i * 2.399; r = 0.2 * math.sqrt(i / 13); p = w(a, r); h = random.uniform(0.28, 0.6); o = w(a + 1.4 + random.random(), 0.028)
    m = p + w(a, 0.08 + r * 0.3, h * 0.6); s = p + w(a, 0.24 + r * 0.6, h)
    z.fein = True; z.viereck(p - o, p + o, m + o * 0.8, m - o * 0.8, t(0.5)); z.tri(m - o * 0.8, m + o * 0.8, s, t(random.uniform(0.8, 1.0), 0.05)); z.fein = False
    z.weit.append((p - o * 1.4, p + o * 1.4, s, t(0.66, 0.02)))
fertig(z, "Gras")
# ---- Farn: gebogene Wedel mit gezacktem Rand
z = Netz()
for i in range(9):
    a = i / 9 * TAU + random.uniform(-0.2, 0.2); l = random.uniform(0.75, 1.0); d = w(a, 0.55, 0.85).normalized(); q = w(a + math.pi / 2)
    m = Vector((0, 0, 0)); alt = None
    for k in range(6):
        s = k / 5; b = 0.17 * math.sin(min(1, s * 1.9 + 0.12) * math.pi / 2) * (1 - s ** 2.2)
        if alt is not None:
            v = 0.55 + 0.4 * s; z.fein = True
            for sd, vv in ((1, v), (-1, v * 0.8)):
                z.tri(alt, m, alt + q * sd * b * 1.25 + d * 0.13 + Vector((0, 0, -b * 0.3)), t(vv, 0.05))
                z.tri(alt.lerp(m, 0.5), m, alt.lerp(m, 0.5) + q * sd * b * 1.1 + d * 0.13 + Vector((0, 0, -b * 0.3)), t(vv * 0.9, 0.05))
                z.weit.append((alt, m, alt.lerp(m, 0.3) + q * sd * b * 1.2 + d * 0.13 + Vector((0, 0, -b * 0.3)), t(vv * 0.96, 0.05)))
            z.fein = False
        alt = m.copy(); m = m + d * l / 5; d = (d + Vector((0, 0, -0.33))).normalized()
fertig(z, "Farn")
# ---- Busch: Klumpen mit Blattspitzen und Blüten-Tupfen
z = Netz()
KL = [(0, 0, 0.42, 0.42), (0.36, 0.1, 0.28, 0.32), (-0.34, -0.1, 0.3, 0.34), (0.06, -0.34, 0.26, 0.3), (-0.06, 0.33, 0.27, 0.29)]
for (x, y, h, r) in KL: z.klump((x, y, h), r, laub, 0.85)
for (x, y, h, r) in KL:
    for _ in range(7):
        a = random.random() * TAU; el = random.uniform(-0.1, 1.2); d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        z.blatt(Vector((x, y, h)) + d * r * 0.8, d, random.uniform(0.17, 0.28), 0.1, t(random.uniform(0.72, 1.0), 0.05), 0.2, 0.4, 0)
fertig(z, "Busch")
# ---- Breitblatt: große gefaltete Blätter an Stielen
z = Netz()
for i in range(8):
    a = i * 2.399; h = random.uniform(0.3, 0.75); r = 0.16 + 0.24 * (1 - h); k = w(a, r, h)
    o = w(a + 1.57, 0.012); z.tri(-o, o, k, STIEL)
    z.blatt(k, w(a, 1, 0.35), random.uniform(0.5, 0.72), 0.36, t(random.uniform(0.68, 1.0), 0.03), 0.3, 1.0, 2, 0.3)
fertig(z, "Breitblatt")


def blueten(name, art, n):
    """schlanke Stiele, kleine klare Blüten"""
    z = Netz()
    for i in range(n):
        a = i * 2.399 + art; r = 0.24 * math.sqrt((i + 0.4) / n); h = random.uniform(0.3, 0.52) * (1.15 if art == 2 else 1.0); p = w(a, r); k = w(a, r * 1.5, h); o = w(a + 1.57, 0.012)
        z.tri(p - o, p + o, k, STIEL)
        z.blatt(p, w(a + 0.9, 1, 0.8), 0.2, 0.05, (*STIEL[:3], 1), 0.2, 0.6, 0)
        if art == 0:    # Margerite: acht schmale Blütenblätter, leicht nach oben offen
            for j in range(7):
                b = j / 7 * TAU; q = w(b + 1.57, 0.02); s = k + w(b, 0.075, 0.018)
                z.tri(k, s - q, s + q, t(0.86 + 0.14 * (j % 2)))
            m = k + Vector((0, 0, 0.02)); ri = z.ring(m, 0.026, 4)
            z.tri(ri[0], ri[1], ri[2], lin(1.0, 0.8, 0.25)); z.tri(ri[0], ri[2], ri[3], lin(0.95, 0.68, 0.2))
        elif art == 1:  # Mohn: Schale
            for j in range(5):
                b = j / 5 * TAU; b2 = b + TAU / 5
                z.tri(k, k + w(b, 0.062, 0.055), k + w(b2, 0.062, 0.055), t(0.78 + 0.2 * (j % 2)))
        else:           # Lupine: Kerze aus kleinen Glocken
            for j in range(9):
                b = j * 2.1; hh = j / 9; rr = 0.036 * (1 - hh * 0.7); c = k + Vector((0, 0, -0.1 + 0.24 * hh))
                z.tri(c + w(b, rr * 0.3, 0.02), c + w(b - 0.9, rr), c + w(b + 0.9, rr, -0.012), t(0.62 + 0.38 * hh))
    fertig(z, name)
blueten("Margerite", 0, 6); blueten("Mohn", 1, 6); blueten("Lupine", 2, 6)
# ---- Orchidee: gebogene Rispe mit großen Lippen-Blüten
z = Netz()
for i in range(3):
    a = i * 2.1; z.blatt((0, 0, 0), w(a, 1, 0.5), 0.42, 0.13, (*STIEL[:3], 1), 0.3, 0.9, 1)
    pts = [w(a, 0.02 + 0.32 * (k / 5) ** 1.6, 0.75 * math.sin(k / 5 * 1.9)) for k in range(6)]
    for p, q in zip(pts, pts[1:]):
        o = w(a + 1.57, 0.01); z.tri(p - o, p + o, q, STIEL)
    for q in pts[2:]:
        for j in range(5):
            b = j / 5 * TAU + 0.3; f = w(a + 1.57, math.cos(b)) + Vector((0, 0, math.sin(b))); s = w(a, 0.02)
            z.tri(q + s, q + f * 0.085 + w(a + 1.57, 0.03 * math.sin(b)), q + f * 0.085 - w(a + 1.57, 0.03 * math.sin(b)) + Vector((0, 0, 0.03 * math.cos(b))), t(0.7 + 0.3 * (j % 2)))
        z.tri(q + w(a, 0.05), q + w(a + 1.57, 0.022, -0.03), q + w(a - 1.57, 0.022, -0.03), lin(1.0, 0.85, 0.4))
fertig(z, "Orchidee")


def pilz(name, glanz):
    z = Netz()
    for (x, y, s) in [(0, 0, 1.0), (0.2, 0.1, 0.62), (-0.14, 0.17, 0.46)]:
        st = lin(0.8, 0.84, 1.0) if glanz else CREME; g = Netz()
        g.loft([g.ring((x, y, 0), 0.07 * s, 3), g.ring((x, y, 0.3 * s), 0.045 * s, 3)], st, False)
        g.loft([g.ring((x, y, h * s), r * s, 6) for r, h in [(0.17, 0.28), (0.2, 0.33), (0.14, 0.43)]], lambda m: t(0.7 + 0.3 * min(1, (m.z / s - 0.28) / 0.16)))
        g.loft([g.ring((x, y, 0.3 * s), 0.05 * s, 6), g.ring((x, y, 0.28 * s), 0.17 * s, 6)], (0.8, 0.9, 1.0, G) if glanz else lin(0.78, 0.66, 0.52), False)
        z.weit += g.weit; z.fein = True
        z.loft([z.ring((x, y, 0), 0.07 * s, 6), z.ring((x, y, 0.3 * s), 0.045 * s, 6)], st, False)
        prof = [(0.17, 0.28), (0.2, 0.33), (0.15, 0.42), (0.06, 0.47)]
        z.loft([z.ring((x, y, h * s), r * s, 8) for r, h in prof], lambda m: t(0.7 + 0.3 * min(1, (m.z / s - 0.28) / 0.16)))
        z.loft([z.ring((x, y, 0.3 * s), 0.05 * s, 8), z.ring((x, y, 0.28 * s), 0.17 * s, 8)], (0.8, 0.9, 1.0, G) if glanz else lin(0.78, 0.66, 0.52), False)
        for k in range(5):
            a = k * 2.4; r = 0.06 + 0.02 * k; m = Vector((x, y, 0)) + w(a, r * s, (0.475 - 1.6 * r * r * 1.6) * s); ri = z.ring(m, 0.024 * s, 4, achse=w(a, 0.6, 1))
            c = (0.85, 1.0, 1.0, G) if glanz else CREME
            z.tri(ri[0], ri[1], ri[2], c); z.tri(ri[0], ri[2], ri[3], c)
            if k < 3 and s > 0.6: z.weit.append((ri[0], ri[1], ri[2] * 0.5 + ri[3] * 0.5, c))
        z.fein = False
    fertig(z, name)
pilz("Pilz", False); pilz("Leuchtpilz", True)


def fels(n, m, c=(0.66, 0.65, 0.62), moos=True):
    if moos and n.z > 0.72: return t(0.6 + 0.3 * n.z + random.uniform(-0.06, 0.06))
    v = 0.62 + 0.38 * max(0, n.z) + 0.16 * n.x + random.uniform(-0.05, 0.05); return lin(c[0] * v, c[1] * v, c[2] * v)
z = Netz()
z.klump((0, 0, 0.26), 0.58, fels, 0.78, 0.2); z.klump((0.6, 0.18, 0.1), 0.3, fels, 0.75, 0.2); z.klump((-0.42, 0.42, 0.06), 0.2, fels, 0.75, 0.2)
fertig(z, "Fels")
# ---- Glutfels: schwarzer Brocken, in den Spalten glüht es
z = Netz()
def kohle(n, m): return fels(n, m, (0.27, 0.23, 0.24), False)
z.klump((0, 0, 0.2), 0.42, (1.0, 0.42, 0.08, G), 0.7, 0.05)
for i in range(6):
    a = i * 1.05; z.klump(w(a, 0.3, 0.2), 0.25, kohle, 0.95, 0.25)
z.klump((0, 0, 0.5), 0.27, kohle, 0.7, 0.25)
fertig(z, "Glutfels")
# ---- Streu: Blätter oder Blütenblätter flach auf dem Boden
z = Netz()
for i in range(22):
    a = i * 2.399; r = 1.0 * math.sqrt(i / 22) + random.uniform(-0.1, 0.1); p = w(a, r, 0.03 + 0.03 * random.random()); b = random.random() * TAU
    l = w(b, random.uniform(0.09, 0.14), random.uniform(0, 0.05)); q = w(b + 1.57, 0.05)
    v = random.uniform(0.62, 1.0); z.tri(p - l, p + q, p + l, t(v, 0.05)); z.tri(p - l, p + l, p - q, t(v * 0.85))
fertig(z, "Streu")
# ---- Kristalle
z = Netz()
for (x, y, h, r, k) in [(0, 0, 0.85, 0.1, 0.05), (0.18, 0.06, 0.55, 0.08, 0.3), (-0.16, 0.08, 0.6, 0.085, -0.25), (0.04, -0.17, 0.4, 0.07, 0.1), (-0.12, -0.14, 0.3, 0.06, -0.3)]:
    d = Vector((k, y * 1.4, 1)).normalized(); p = Vector((x, y, -0.05))
    z.loft([z.ring(p, r * 0.7, 5, achse=d), z.ring(p + d * h * 0.7, r, 5, achse=d), z.ring(p + d * h, 0.005, 5, achse=d)], lambda m: (*t(random.uniform(0.6, 1.0))[:3], G if random.random() < 0.3 else T), False)
fertig(z, "Kristall")
# ---- Schilf mit Kolben
z = Netz()
for i in range(12):
    a = i * 2.399; p = w(a, 0.22 * math.sqrt(i / 12)); h = random.uniform(0.8, 1.5); z.blatt(p, w(a, 0.14, 1), h, 0.05, t(random.uniform(0.6, 0.95), 0.04), 0.2, 0.25, 1)
for i in range(3):
    p = w(i * 2.2, 0.12); h = 1.1 + 0.16 * i; o = w(i, 0.012); z.tri(p - o, p + o, p + Vector((0, 0, h + 0.35)), STIEL)
    z.loft([z.ring(p + Vector((0, 0, h)), 0.035, 5), z.ring(p + Vector((0, 0, h + 0.2)), 0.035, 5)], lin(0.42, 0.26, 0.15))
fertig(z, "Schilf")
# ---- Bambus-Schösslinge
z = Netz()
for i in range(4):
    a = i * 1.9; p = w(a, 0.14); h = random.uniform(1.0, 1.9); s = p + w(a, 0.16, h)
    z.loft([z.ring(p, 0.035, 5), z.ring(p.lerp(s, 0.5), 0.03, 5), z.ring(s, 0.012, 5)], lambda m: t(0.72 + 0.2 * random.random(), 0.02), False)
    for k in range(6):
        b = random.random() * TAU; z.blatt(p.lerp(s, 0.45 + 0.1 * k), w(b, 1, 0.1), random.uniform(0.25, 0.4), 0.055, t(random.uniform(0.75, 1.0), 0.05), 0.2, 0.7, 0)
fertig(z, "Schoesslinge")
# ---- Ast: liegender Zweig mit Moos und Baumpilzen
z = Netz()
def ast(m): return HOLZ if m.z < 0.13 else t(0.75)
z.rohr([(-0.9, 0.1, 0.1), (-0.2, -0.05, 0.13), (0.5, 0.04, 0.12), (1.0, -0.1, 0.09)], [0.13, 0.12, 0.09, 0.03], 6, ast)
z.rohr([(-0.1, 0, 0.14), (0.1, 0.3, 0.3), (0.2, 0.55, 0.34)], [0.06, 0.045, 0.015], 4, HOLZ, False)
z.rohr([(0.35, 0, 0.12), (0.55, -0.25, 0.22)], [0.045, 0.012], 4, HOLZ, False)
ri = z.ring((-0.91, 0.1, 0.1), 0.115, 6, achse=(1, 0, 0)); [z.tri(ri[0], ri[k + 1], ri[k], HOLZH) for k in range(1, 5)]
for x in (-0.6, -0.42): z.klump((x, -0.12, 0.17), 0.07, CREME, 0.35, 0.05)
fertig(z, "Ast")
# ---- Dornbusch: kahl, verkohlt (Aschewald, Vulkan)
z = Netz()
for i in range(9):
    a = i * 2.399; h = random.uniform(0.4, 0.8); m = w(a, 0.12, h * 0.55); s = w(a + 0.3, 0.32, h); o = w(a + 1.57, 0.022)
    z.viereck(-o, o, m + o * 0.7, m - o * 0.7, lin(0.24, 0.21, 0.2)); z.tri(m - o * 0.7, m + o * 0.7, s, lin(0.34, 0.31, 0.3)); z.tri(m - o * 0.6, m + o * 0.6, m + w(a - 0.8, 0.22, 0.18), lin(0.3, 0.27, 0.26))
    if i % 2: z.klump(s, 0.045, t(1.0), 0.8, 0.1)
fertig(z, "Dornbusch")
# ---- Sternblume: leuchtet nachts
z = Netz()
for i in range(4):
    a = i * 2.399; r = 0.2 * math.sqrt(i / 4); h = random.uniform(0.28, 0.5); p = w(a, r); k = w(a, r * 1.4, h); o = w(a + 1.57, 0.011); z.tri(p - o, p + o, k, lin(0.25, 0.36, 0.46))
    z.blatt(p, w(a + 1, 1, 0.5), 0.22, 0.06, lin(0.25, 0.4, 0.5), 0.2, 0.7, 0)
    for j in range(5):
        b = j / 5 * TAU; s = k + w(b, 0.12, 0.045); q = w(b + 1.57, 0.03)
        z.tri(k, k + w(b, 0.04, 0.02) - q, s, (0.8, 0.8, 1.0, G)); z.tri(k, s, k + w(b, 0.04, 0.02) + q, (1.0, 1.0, 1.0, G))
fertig(z, "Sternblume")
# ---- Tuempelchen: Pfütze mit Seerosen (nur Mangrovensumpf)
z = Netz()
def rand(r, h, a0=0.0): return [w(a0 + k / 11 * TAU, r * (1 + 0.13 * math.sin(k * 2.3) + 0.07 * math.cos(k * 4.1)), h) for k in range(11)]
z.loft([rand(1.0, 0.012), rand(0.93, 0.035)], lin(0.36, 0.3, 0.2), False)
z.loft([rand(0.93, 0.035), rand(0.55, 0.036)], lin(0.4, 0.64, 0.62), False); z.loft([rand(0.55, 0.036), rand(0.1, 0.037)], lin(0.5, 0.74, 0.71))
for (x, y, r, a) in [(0.38, 0.12, 0.25, 0.4), (-0.1, 0.46, 0.2, 2.0), (-0.42, -0.08, 0.27, 3.4), (0.12, -0.5, 0.18, 5.0), (0.02, 0.02, 0.2, 1.2)]:
    m = Vector((x, y, 0.05))
    for k in range(7):
        b = a + 0.3 + k / 7 * (TAU - 0.6); b2 = a + 0.3 + (k + 1) / 7 * (TAU - 0.6)
        z.tri(m, m + w(b, r, 0.012), m + w(b2, r, 0.012), lin(*[c * (0.86 + 0.14 * (k % 2)) for c in (0.4, 0.62, 0.3)]))
for (x, y, s) in [(0.02, 0.02, 1.0), (-0.36, 0.0, 0.7)]:
    m = Vector((x, y, 0.07))
    for (n, r, h, br, v) in [(8, 0.2, 0.08, 0.055, 0.8), (6, 0.13, 0.15, 0.045, 1.0)]:
        for k in range(n):
            a = k / n * TAU; q = w(a + 1.57, br * s); g = m + w(a, r * 0.6 * s, h * 0.45 * s)
            z.tri(m, g - q, g + q, t(v * 0.85)); z.tri(g - q, m + w(a, r * s, h * s), g + q, t(v))
    z.klump(m + Vector((0, 0, 0.05 * s)), 0.04 * s, lin(1.0, 0.82, 0.3), 0.9, 0.05)
fertig(z, "Tuempelchen")
# ---- Kringel: Ranken, die sich oben einrollen, mit Trichterblüten (nur Lianen-Dickicht)
z = Netz()
for i in range(3):
    a = i * 2.2; h = (1.75, 1.35, 1.0)[i]; p = w(a, 0.1); mx = 0.27 - 0.04 * i
    pfad = [p + w(a, 0.05 + 0.1 * (k / 5) ** 2, h * k / 5) for k in range(5)]
    c = pfad[-1] + w(a, mx, 0.12)     # Mitte der Schnecke
    for k in range(13):
        b = math.pi - k / 12 * TAU * 1.45; r = mx * (1 - k / 12 * 0.78); pfad.append(c + w(a, math.cos(b) * r, math.sin(b) * r))
    dick = [0.055 - 0.035 * k / 17 for k in range(18)]; farbe = lambda m: t(0.62 + 0.3 * min(1, m.z / 1.9), 0.04)
    z.fein = True; z.rohr(pfad, dick, 5, farbe); z.fein = False
    teil = [0, 2, 4] + list(range(6, 18, 2)) + [17]; g = Netz(); g.rohr([pfad[k] for k in teil], [dick[k] * 1.1 for k in teil], 3, farbe, False); z.weit += g.weit
    for k in (1, 2, 3, 4):
        z.blatt(pfad[k], w(a + 1.7 * k, 1, 0.35), 0.34, 0.15, t(0.8 + 0.05 * k, 0.05), 0.25, 0.8, 1)
    for k in (3, 6):
        m = pfad[k]; d = w(a + 1.3 * k + 0.6, 1, -0.25).normalized()
        z.loft([z.ring(m, 0.02, 6, achse=d), z.ring(m + d * 0.15, 0.04, 6, achse=d), z.ring(m + d * 0.23, 0.105, 6, achse=d)], lambda q: lin(1.0, 0.42, 0.16) if random.random() < 0.6 else lin(1.0, 0.56, 0.2), False)
fertig(z, "Kringel")
raus(os.path.join(D, "..", "models", "unterholz.glb"), out)
print("OK")
