# Update 39 (Adrian: "Gras Busch Pilz alles" neu): Pflanzen als echte facettierte Modelle statt Kugeln/Kegel.
# Materialien mit "Tint" werden im Spiel pro Exemplar eingefaerbt (MultiMesh-Farbe), der Rest behaelt seine Farbe.
# Blender: z oben. Ursprung unten Mitte. -> models/pflanzen.glb (Busch, Farn, Blume, Pilz, Stein, Gras)
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(3)
D = os.path.dirname(__file__)
LEAF = mat("TintLeaf", (0.95, 1.0, 0.9)); LEAFD = mat("TintLeafDark", (0.72, 0.8, 0.68)); BERRY = mat("Berry", (0.85, 0.15, 0.3))
STEM = mat("Stem", (0.35, 0.55, 0.2)); PET = mat("TintPetal", (1, 1, 1)); MID = mat("FlowerMid", (1.0, 0.85, 0.25))
CAP = mat("TintCap", (1, 1, 1)); DOT = mat("CapDot", (0.98, 0.96, 0.9)); MSTEM = mat("MushStem", (0.92, 0.88, 0.78)); GILL = mat("Gill", (0.75, 0.66, 0.55))
STONE = mat("Stone", (0.56, 0.55, 0.53)); STONED = mat("StoneDark", (0.42, 0.41, 0.4)); MOSS = mat("Moss", (0.38, 0.55, 0.22))
GRASS = mat("TintGrass", (0.9, 1.0, 0.85)); FERN = mat("TintFern", (0.9, 1.0, 0.85)); FERND = mat("TintFernDark", (0.7, 0.8, 0.66))
out = []
# Busch: Klumpen aus facettierten Blattbaellen + ein paar Beeren
b = []
for (x, y, z, r) in [(0, 0, 0.45, 0.5), (0.38, 0.1, 0.35, 0.38), (-0.36, -0.08, 0.36, 0.4), (0.1, -0.34, 0.33, 0.36), (-0.08, 0.34, 0.32, 0.34), (0.05, 0.02, 0.78, 0.32)]:
    b.append(ico(r, (x, y, z), LEAF if r > 0.37 else LEAFD, 1, (1, 1, 0.85)))
for i in range(6):
    a = random.random() * math.tau
    b.append(ico(0.05, (math.cos(a) * 0.48, math.sin(a) * 0.48, 0.3 + random.random() * 0.4), BERRY, 1))
out.append(join(b, "Busch"))
# Farn: Wedel, jeder aus 3 Abschnitten die nach aussen haengen, mit Fiederblaettchen
f = []
for i in range(7):
    a = i / 7 * math.tau + random.random() * 0.3
    ca, sa = math.cos(a), math.sin(a)
    px, py, pz, tilt = 0.0, 0.0, 0.05, 0.35
    for seg in range(2):
        l = 0.4 - seg * 0.08
        nx, ny, nz = px + ca * math.sin(tilt) * l, py + sa * math.sin(tilt) * l, pz + math.cos(tilt) * l
        mx, my, mz = (px + nx) / 2, (py + ny) / 2, (pz + nz) / 2
        f.append(box((0.03, 0.03, l), (mx, my, mz), STEM, rot=(0, tilt, a), taper=(0.7, 0.7)))
        for sd in (-1, 1):  # Fiederblaettchen
            f.append(box((0.16 - seg * 0.03, 0.06, 0.02), (mx - sa * sd * 0.07, my + ca * sd * 0.07, mz), FERN if seg % 2 == 0 else FERND, rot=(0, tilt * 0.5, a + sd * 0.4 + math.pi / 2)))
        px, py, pz = nx, ny, nz
        tilt += 0.45
out.append(join(f, "Farn"))
# Blume: Stiel, zwei Blaetter, 6 Bluetenblaetter um eine Mitte
fl = [cyl(0.02, 0.5, (0, 0, 0.25), STEM, 5), box((0.14, 0.05, 0.02), (0.07, 0, 0.15), STEM, rot=(0, -0.5, 0)), box((0.14, 0.05, 0.02), (-0.07, 0, 0.22), STEM, rot=(0, 0.5, 0)),
      cyl(0.05, 0.04, (0, 0, 0.52), MID, 7)]
for i in range(6):
    a = i / 6 * math.tau
    fl.append(box((0.1, 0.06, 0.02), (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.51), PET, 0.01, rot=(0, -0.25, a)))
out.append(join(fl, "Blume"))
# Pilz-Gruppe: grosser + zwei kleine, Kappe mit Punkten, Lamellen darunter
pz = []
for (x, y, s) in [(0, 0, 1.0), (0.22, 0.12, 0.6), (-0.16, 0.18, 0.45)]:
    pz += [cyl(0.06 * s, 0.32 * s, (x, y, 0.16 * s), MSTEM, 7, r2=0.05 * s),
           cyl(0.2 * s, 0.03 * s, (x, y, 0.31 * s), GILL, 9),
           cyl(0.21 * s, 0.14 * s, (x, y, 0.39 * s), CAP, 9, r2=0.06 * s)]
    for k in range(4):
        a = k / 4 * math.tau + s
        pz.append(box((0.04 * s, 0.04 * s, 0.02 * s), (x + math.cos(a) * 0.12 * s, y + math.sin(a) * 0.12 * s, 0.42 * s), DOT, rot=(0.4 * math.sin(a), -0.4 * math.cos(a), 0)))
out.append(join(pz, "Pilz"))
# Stein: facettierter Brocken mit Moosdecke und kleinem Begleitstein
st = [ico(0.6, (0, 0, 0.3), STONE, 1, (1.2, 0.95, 0.7)), ico(0.28, (0.62, 0.2, 0.12), STONED, 1, (1, 0.9, 0.7)),
      ico(0.45, (-0.05, 0.05, 0.6), MOSS, 1, (1.05, 0.85, 0.25))]
out.append(join(st, "Stein"))
# Grasbueschel: 11 spitze Halme, leicht gebogen
g = []
for i in range(11):
    a = random.random() * math.tau; r = random.random() * 0.12; h = random.uniform(0.25, 0.45); lean = random.uniform(0.1, 0.45)
    g.append(box((0.045, 0.02, h), (math.cos(a) * r + math.cos(a) * math.sin(lean) * h / 2, math.sin(a) * r + math.sin(a) * math.sin(lean) * h / 2, h / 2 * math.cos(lean)), GRASS, rot=(0, lean, a), taper=(0.1, 0.5)))
out.append(join(g, "Gras"))
export(os.path.join(D, "..", "models", "pflanzen.glb"))
for o in out:
    render_icon("/tmp/claude-0/prev/pf_%s.png" % o.name, [o], 192, cam_dir=(1.2, -1.6, 0.9))
print("OK")
