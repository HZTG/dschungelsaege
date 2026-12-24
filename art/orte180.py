# Update 180 Späte Orte zum Wiederkommen -> models/orte180.glb. Blender: z oben, Vorderseite +Y (= Godot -Z).
# Schlägel für die Kristall-Orgel, vier kleine Wetter-Blüten und Blumenkette (Knospe), acht Zierteile aus Sternen (Schmiede),
# Schneeburg in acht Teilen, Laterne, Eisloch und Schneekugel (Winterinsel), Futterschale (Goldkäfer).
# Aufruf: python art/orte180.py [-- Ordner für Vorschau-Bilder]
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import glied, kugel
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
pi = math.pi
WL = mat("WoodLight", (0.8, 0.58, 0.35)); WM = mat("WoodMid", (0.64, 0.43, 0.25)); WD = mat("WoodDark", (0.42, 0.27, 0.15))
GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); EISEN = mat("Eisen", (0.35, 0.34, 0.36), 0.5, 0.5)
STERN = mat("SternGlow", (1.0, 0.88, 0.42), emit=(0.4, 0.27, 0.05)); MOND = mat("MondGlow", (0.72, 0.84, 1.0), emit=(0.12, 0.2, 0.4))
KRIST = mat("KristallHell", (0.6, 0.88, 1.0), emit=(0.08, 0.2, 0.28)); LILA = mat("LackLila", (0.55, 0.36, 0.8)); ROT = mat("LackRot", (0.86, 0.26, 0.2)); BLAU = mat("LackBlau", (0.27, 0.5, 0.85)); TUERK = mat("LackTuerkis", (0.25, 0.75, 0.7))
GRUEN = mat("Laub", (0.38, 0.62, 0.25)); ROSA = mat("BluteRosa", (0.97, 0.55, 0.7)); GELB = mat("BluteGelb", (1.0, 0.82, 0.3)); WEISS = mat("BluteWeiss", (0.97, 0.95, 0.9))
AUGE = mat("Pupil", (0.04, 0.03, 0.04)); WANGE = mat("Wange", (0.95, 0.55, 0.5)); LEDER = mat("Leder", (0.48, 0.3, 0.17))
SN = mat("SchneeHell", (0.95, 0.97, 1.0)); SB = mat("SchneeBlau", (0.76, 0.86, 0.97)); EIS = mat("EisBlau", (0.5, 0.78, 0.95)); WASSER = mat("EisLoch", (0.1, 0.26, 0.42)); KOHLE = mat("Kohle", (0.12, 0.11, 0.13)); KAROTTE = mat("Karotte", (0.95, 0.5, 0.15))
LICHT = mat("LampeGlow", (1.0, 0.86, 0.5), emit=(1.0, 0.72, 0.3))
out = []
def N(s, name, origin=(0, 0, 0)): out.append(join(s, name, origin=origin))
def stern(r, dick, loc, m, innen=0.5):
    p = [(math.sin(k * pi / 5) * (r if k % 2 == 0 else r * innen), math.cos(k * pi / 5) * (r if k % 2 == 0 else r * innen)) for k in range(10)]
    return prism(p, dick, loc, m, plane='XZ')
def ring(r, d, z, m, n=16, mitte=(0, 0)):
    return [box((2 * pi * r / n * 1.12, d, d), (mitte[0] + r * math.sin(a), mitte[1] + r * math.cos(a), z), m, 0.0, rot=(0, 0, -a)) for a in (k * 2 * pi / n for k in range(n))]

# ---------------------------------------------------------------- Orgel: ein Schlägel (Griff unten, zeigt nach vorn)
N([glied([(0, 0, 0), (0, 0.42, 0.12)], [0.035, 0.028], WD, 7), kugel((0, 0.47, 0.135), 0.1, KRIST, 1, 1, 1), cyl(0.045, 0.06, (0, 0.06, 0.02), GOLD, 8, rot=(-1.29, 0, 0))], "Schlaegel")

# ---------------------------------------------------------------- Knospe: vier kleine Blüten, je Wetter eine, 0,9 m hoch
def stiel(h=0.62):
    s = [glied([(0, 0, 0), (0.05, 0, h * 0.5), (0, 0, h)], [0.045, 0.035, 0.03], GRUEN, 6)]
    for q in (-1, 1): s.append(ico(0.17, (q * 0.17, 0.02, 0.16), GRUEN, 1, (1.1, 0.5, 0.28)))
    return s
s = stiel() + [ico(0.13, (0, 0.05, 0.72), WD, 2, (1, 0.6, 1))]
for k in range(10): a = k * pi / 5; s.append(ico(0.13, (0.23 * math.cos(a), 0.02, 0.72 + 0.23 * math.sin(a)), GELB, 1, (1.0, 0.35, 1.0)))
N(s, "KnBluete0")
s = stiel() + [cyl(0.1, 0.34, (0, 0, 0.78), BLAU, 9, r2=0.27), cyl(0.24, 0.02, (0, 0, 0.945), EIS, 9)]
for k in range(5): a = k * 2 * pi / 5; s.append(ico(0.09, (0.27 * math.cos(a), 0.27 * math.sin(a), 0.95), BLAU, 1, (1, 1, 0.5)))
N(s, "KnBluete1")
s = stiel(0.7) + [kugel((0, 0, 0.8), 0.13, MOND)]
for k in range(6): a = k * pi / 3; s.append(glied([(0.05 * math.cos(a), 0.05 * math.sin(a), 0.68), (0.24 * math.cos(a), 0.24 * math.sin(a), 0.84), (0.16 * math.cos(a), 0.16 * math.sin(a), 1.02)], [0.05, 0.08, 0.02], LILA, 5))
N(s, "KnBluete2")
s = stiel() + [ico(0.1, (0, 0.05, 0.74), GELB, 2)]
for k, m in enumerate((ROT, KAROTTE, GELB, GRUEN, BLAU, LILA)): a = k * pi / 3; s.append(ico(0.15, (0.21 * math.cos(a), 0.02, 0.74 + 0.21 * math.sin(a)), m, 1, (1, 0.4, 1)))
N(s, "KnBluete3")
# Blumenkette um den Hals (Figur: Hals bei 1,2 m, Schultern 0,35 breit)
s = []
for k in range(14):
    a = k * 2 * pi / 14
    x, y = 0.4 * math.sin(a), 0.36 * math.cos(a); z = 1.24 - 0.16 * max(0, math.cos(a))
    s += [ico(0.085, (x, y, z), (ROSA, GELB, WEISS, ROT)[k % 4], 1, (1, 1, 0.8)), ico(0.035, (x * 1.18, y * 1.18, z + 0.02), (GELB, ROT, GELB, WEISS)[k % 4], 1)]
N(s, "Blumenkette")

# ---------------------------------------------------------------- Goldkäfer: Holzschale mit Obst
s = [cyl(0.5, 0.26, (0, 0, 0.13), WM, 12, r2=0.66), cyl(0.58, 0.03, (0, 0, 0.255), WD, 12)] + ring(0.62, 0.08, 0.27, WL, 12)
N(s, "Schale")
N([kugel((-0.2, 0.05, 0.4), 0.2, GRUEN), kugel((0.2, 0.12, 0.38), 0.17, ROT), kugel((0.05, -0.22, 0.38), 0.18, GELB), kugel((0.02, 0.05, 0.58), 0.16, KAROTTE), glied([(-0.25, -0.15, 0.4), (-0.1, -0.3, 0.52), (0.12, -0.3, 0.55)], [0.05, 0.08, 0.04], GELB, 6)], "Obst")

# ---------------------------------------------------------------- Schmiede: acht Zierteile, schon am Platz der Figur (0 = Füße, Blick +Y)
s = [stern(0.17, 0.07, (0, 0.3, 0.62), STERN), box((0.74, 0.02, 0.1), (0, 0.235, 0.6), LEDER, 0.0), box((0.74, 0.02, 0.1), (0, -0.275, 0.6), LEDER, 0.0)]
s += [box((0.02, 0.52, 0.1), (q * 0.365, -0.02, 0.6), LEDER, 0.0) for q in (-1, 1)]
N(s, "Zier0")
def haken(q): return [box((0.12, 0.08, 0.05), (q * 0.37, 0.0, 0.7), LEDER, 0.01), cyl(0.012, 0.14, (q * 0.46, 0, 0.63), GOLD, 5), box((0.14, 0.02, 0.02), (q * 0.42, 0, 0.7), GOLD)]
s = haken(-1) + [cyl(0.1, 0.03, (-0.46, 0, 0.56), GOLD, 8), cyl(0.1, 0.03, (-0.46, 0, 0.34), GOLD, 8), kugel((-0.46, 0, 0.45), 0.08, MOND)] + [cyl(0.012, 0.2, (-0.46 + 0.085 * math.cos(a), 0.085 * math.sin(a), 0.45), GOLD, 4) for a in (k * pi / 2 + 0.4 for k in range(4))]
N(s, "Zier1")
s = haken(-1)
for k, (dx, dz) in enumerate(((0, 0), (-0.02, 0.0), (0.02, 0))): 
    x, y, z = -0.46 + dx, (k - 1) * 0.12, 0.5 - 0.05 * (k == 1)
    s += [cyl(0.075, 0.12, (x, y, z), (STERN, GOLD, STERN)[k], 8, r2=0.03), kugel((x, y, z - 0.07), 0.025, EISEN)]
s.append(box((0.03, 0.3, 0.03), (-0.46, 0, 0.58), GOLD))
N(s, "Zier2")
s = []  # Mond auf der linken Schulter, mit schlafendem Gesicht
for k in range(9):
    a = -2.2 + k * 4.4 / 8
    s.append(ico(0.045 + 0.045 * math.cos((k - 4) / 4 * pi / 2.2), (-0.44 - 0.13 * math.cos(a) , 0.0, 1.42 + 0.15 * math.sin(a)), MOND, 1))
s += [ico(0.018, (-0.55, 0.095, 1.45), AUGE, 1, (1.6, 0.5, 0.5)), ico(0.02, (-0.52, 0.09, 1.4), WANGE, 1, (1, 0.5, 0.7))]
N(s, "Zier3")
s = [kugel((0.8, 0, 0), 0.1, ROT), kugel((-0.4, 0.69, 0.05), 0.13, TUERK), kugel((-0.4, -0.69, -0.03), 0.08, GOLD)] + ring(0.2, 0.025, 0.05, GOLD, 12, (-0.4, 0.69))
N(s, "Zier4")   # kreist um den Bauch, Ursprung in der Mitte
s = []  # Flügelchen für einen Stiefel (Ursprung = Hüfte, Stiefel 0,45 tiefer), zeigt nach +X
for k, (dz, l) in enumerate(((0.05, 0.24), (0.0, 0.2), (-0.05, 0.15))): s.append(glied([(0.14, 0.0, -0.38 + dz * 0.4), (0.2 + l * 0.6, -0.06, -0.33 + dz * 2), (0.16 + l, -0.14, -0.26 + dz * 3)], [0.03, 0.045, 0.012], (STERN, WEISS, WEISS)[k], 5))
N(s, "Zier5")
s = [stern(0.26, 0.15, (0, 0, 0.27), STERN, 0.6), ico(0.032, (-0.07, 0.085, 0.31), AUGE, 1), ico(0.032, (0.07, 0.085, 0.31), AUGE, 1), ico(0.03, (-0.13, 0.08, 0.25), WANGE, 1, (1, 0.5, 0.7)), ico(0.03, (0.13, 0.08, 0.25), WANGE, 1, (1, 0.5, 0.7)), box((0.07, 0.02, 0.02), (0, 0.085, 0.235), AUGE)]
N(s, "Zier6")
N(ring(0.135, 0.05, -0.4, GOLD, 10) + ring(0.135, 0.035, -0.32, STERN, 10) + [stern(0.07, 0.05, (0, 0.15, -0.36), STERN)], "Zier7")   # Armreif, Ursprung = Schulter

# ---------------------------------------------------------------- Winterinsel: Schneeburg, 8 Teile, Mitte = 0, Tor vorne (+Y), etwa 7 x 7 m
def mauer(a, b, h=1.5):
    ax, ay = a; bx, by = b; l = math.hypot(bx - ax, by - ay); w = math.atan2(by - ay, bx - ax); s = []
    n = max(2, round(l / 0.72))
    for z in range(3):
        for k in range(n + z % 2):
            t0, t1 = max(0, (k - 0.5 * (z % 2)) / n), min(1, (k + 1 - 0.5 * (z % 2)) / n); t = (t0 + t1) / 2
            s.append(box((l * (t1 - t0) - 0.025, 0.55 + 0.03 * ((k + z) % 2), h / 3 - 0.02), (ax + (bx - ax) * t, ay + (by - ay) * t, h / 3 * (z + 0.5)), (SN, SB)[(k * 2 + z) % 3 == 0], 0.05, rot=(0, 0, w)))
    for k in range(n):
        if k % 2 == 0: s.append(box((0.42, 0.5, 0.34), (ax + (bx - ax) * (k + 0.5) / n, ay + (by - ay) * (k + 0.5) / n, h + 0.16), SN, 0.06, rot=(0, 0, w)))
    return s
def turm(x, y, h, dach):
    s = []
    for z in range(int(h / 0.5)):
        for k in range(8):
            a = k * pi / 4 + (z % 2) * pi / 8
            s.append(box((0.72, 0.4, 0.48), (x + 0.75 * math.cos(a), y + 0.75 * math.sin(a), 0.25 + z * 0.5), (SN, SB)[(k + z) % 3 == 0], 0.06, rot=(0, 0, a + pi / 2)))
    s += [cyl(0.72, h, (x, y, h / 2), SB, 8), cyl(1.12, 0.22, (x, y, h + 0.08), SN, 10)]
    if dach: s += [cyl(1.02, 1.3, (x, y, h + 0.84), dach, 10, r2=0.04), kugel((x, y, h + 1.5), 0.12, GOLD)]
    else:
        for k in range(6): a = k * pi / 3; s.append(box((0.4, 0.26, 0.36), (x + 0.92 * math.cos(a), y + 0.92 * math.sin(a), h + 0.34), SN, 0.05, rot=(0, 0, a + pi / 2)))
    return s
B = 3.1
N(turm(-B, -B, 2.5, None), "Burg0")
N(mauer((-B + 0.75, -B), (B - 0.75, -B)), "Burg1")
N(turm(B, -B, 2.5, None), "Burg2")
N(mauer((-B, -B + 0.75), (-B, B - 0.75)) + mauer((B, -B + 0.75), (B, B - 0.75)), "Burg3")
N(turm(-B, B, 2.0, BLAU), "Burg4")
N(turm(B, B, 2.0, ROT), "Burg5")
s = mauer((-B + 0.75, B), (-1.15, B)) + mauer((1.15, B), (B - 0.75, B))   # Torbogen
for k in range(9): a = k * pi / 8; s.append(box((0.52, 0.62, 0.42), (1.2 * math.cos(a), B, 1.55 + 1.1 * math.sin(a)), (EIS, SN)[k % 2], 0.05, rot=(0, -a + pi / 2, 0)))
s += [box((0.45, 0.62, 1.5), (q * 1.2, B, 0.75), SN, 0.06) for q in (-1, 1)]
N(s, "Burg6")
s = [box((1.5, 1.2, 0.35), (0, -1.5, 0.17), EIS, 0.06), box((1.0, 0.8, 0.55), (0, -1.6, 0.6), SN, 0.08), box((1.1, 0.25, 1.5), (0, -2.0, 1.05), EIS, 0.08)]   # Eis-Thron und Fahnenstange
s += [box((0.2, 0.7, 0.4), (q * 0.5, -1.55, 0.95), EIS, 0.06) for q in (-1, 1)] + [ico(0.17, (0, -2.0, 1.95), KRIST, 1, (0.8, 0.8, 1.5)), ico(0.12, (-0.4, -2.0, 1.85), KRIST, 1, (0.8, 0.8, 1.4)), ico(0.12, (0.4, -2.0, 1.85), KRIST, 1, (0.8, 0.8, 1.4))]
N(s, "Burg7")
# Laterne am Pfahl, 1,7 m. Licht extra
N([box((0.12, 0.12, 1.5), (0, 0, 0.75), WD, 0.02), box((0.5, 0.09, 0.09), (0.17, 0, 1.5), WD, 0.02), cyl(0.012, 0.12, (0.36, 0, 1.42), EISEN, 5), cyl(0.17, 0.08, (0.36, 0, 1.36), EISEN, 6, r2=0.05), cyl(0.15, 0.04, (0.36, 0, 1.02), EISEN, 6), ico(0.2, (0, 0, 0.04), SN, 1, (1.6, 1.6, 0.6))] + [box((0.025, 0.025, 0.3), (0.36 + 0.12 * math.cos(a), 0.12 * math.sin(a), 1.18), EISEN) for a in (k * pi / 2 + 0.78 for k in range(4))], "SchneeLaterne")
N([ico(0.105, (0.36, 0, 1.17), LICHT, 2, (0.9, 0.9, 1.25))], "LaterneFeuer")
s = [cyl(0.72, 0.03, (0, 0, 0.045), WASSER, 14)] + [ico(0.17, (0.8 * math.cos(a), 0.8 * math.sin(a), 0.05), (SN, SB, EIS)[k % 3], 1, (1.1, 1.1, 0.7)) for k, a in enumerate(i * 2 * pi / 15 for i in range(15))]
N(s, "Eisloch")
N([ico(0.5, (0, 0, 0.42), SN, 2)], "SMKugel")
s = [cyl(0.06, 0.34, (0, 0.38, 2.02), KAROTTE, 6, rot=(-pi / 2, 0, 0), r2=0.005)] + [ico(0.05, (q * 0.13, 0.3, 2.14), KOHLE, 1) for q in (-1, 1)] + [ico(0.05, (0, 0.52 - 0.02 * k, 1.35 - 0.2 * k), KOHLE, 1) for k in range(2)]
s += [glied([(q * 0.36, 0, 1.4), (q * 0.75, 0.05, 1.62), (q * 0.9, 0.08, 1.85)], [0.035, 0.03, 0.02], WD, 5) for q in (-1, 1)] + [cyl(0.36, 0.05, (0, 0, 2.32), KOHLE, 12), cyl(0.24, 0.36, (0, 0, 2.5), KOHLE, 12), cyl(0.25, 0.07, (0, 0, 2.38), ROT, 12)]
N(s, "SMGesicht")
export(os.path.join(M, "orte180.glb"), out)
if VOR:
    os.makedirs(VOR, exist_ok=True)
    n = {o.name: o for o in out}
    G = {"zier": ["Zier0", "Zier1", "Zier3", "Blumenkette"], "burg": ["Burg%d" % k for k in range(8)], "laterne": ["SchneeLaterne", "LaterneFeuer"], "schale": ["Schale", "Obst"]}
    for k in G: render_icon(os.path.join(VOR, k + ".png"), [n[x] for x in G[k]], 360, (0.8, 1.6, 0.8))
    for x in ["Schlaegel", "KnBluete0", "KnBluete1", "KnBluete2", "KnBluete3", "Zier2", "Zier4", "Zier5", "Zier6", "Zier7", "Eisloch", "SMGesicht"]: render_icon(os.path.join(VOR, x + ".png"), [n[x]], 240, (0.6, 1.6, 0.6))
if "--ohne" not in sys.argv:   # Kacheln im Fenster der Sternen-Schmiede
    n = {o.name: o for o in out}
    import subprocess
    for k in range(8):
        p = os.path.join(M, "..", "icons", "zier_%d.png" % k)
        render_icon(p, [n["Zier%d" % k]], 512, (0.5, 1.6, 0.55) if k != 1 else (-1.2, 1.4, 0.4))
        subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((256, 256), Image.LANCZOS).save(sys.argv[1])", p])
