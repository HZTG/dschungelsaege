# v24 Welt: Steinkreis der geheimen Lichtungen, Dschungel-Pilz, Goldpilz (+ Icons). Blender: z oben.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(24)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
ST = mat("Stone", (0.55, 0.55, 0.52)); STD = mat("StoneDark", (0.4, 0.4, 0.4)); MOSS = mat("Moss", (0.3, 0.55, 0.22))
RUNE = mat("Rune", (0.35, 0.95, 0.85), emit=(0.3, 1.0, 0.8)); FLOW = mat("Flower", (1.0, 0.45, 0.7)); FLOW2 = mat("Flower2", (1.0, 0.85, 0.3))
CAP = mat("Cap", (0.85, 0.15, 0.12)); DOT = mat("Dot", (1, 1, 0.95)); STEM = mat("Stem", (0.95, 0.9, 0.78))
GCAP = mat("GoldCap", (1.0, 0.75, 0.15), 0.8, 0.3, emit=(0.6, 0.4, 0.05)); GRASS = mat("Grass", (0.35, 0.65, 0.25))

# ---------------------------------------------------------------- Steinkreis
s = [cyl(5.0, 0.06, (0, 0, 0.03), GRASS, 24)]
for i in range(7):
    a = i * math.tau / 7
    h = random.uniform(2.0, 2.9)
    x, y = math.cos(a) * 4.0, math.sin(a) * 4.0
    s += [box((0.8, 0.55, h), (x, y, h / 2), random.choice((ST, STD)), 0.12, rot=(random.uniform(-0.08, 0.08), random.uniform(-0.08, 0.08), a + math.pi / 2)),
          box((0.84, 0.6, 0.5), (x, y, 0.3), MOSS, 0.1, rot=(0, 0, a + math.pi / 2)),
          box((0.3, 0.06, 0.3), (x * 0.96, y * 0.96, h * 0.6), RUNE, rot=(0, 0, a + math.pi / 2))]
s += [box((1.6, 1.0, 0.7), (0, 0, 0.35), ST, 0.1), box((1.62, 1.02, 0.12), (0, 0, 0.72), MOSS, 0.04),
      ico(0.35, (0, 0, 1.15), RUNE, 1)]  # leuchtender Kristall auf dem Altar
for i in range(26):  # Blumen
    a = random.uniform(0, math.tau); r = random.uniform(1.2, 4.6)
    s += [cyl(0.02, 0.3, (math.cos(a) * r, math.sin(a) * r, 0.15), GRASS, 4), ico(0.08, (math.cos(a) * r, math.sin(a) * r, 0.32), random.choice((FLOW, FLOW2)), 0)]
steinkreis = join(s, "Steinkreis")

# ---------------------------------------------------------------- Pilze
def pilz(name, cap, dots):
    p = [cyl(0.09, 0.32, (0, 0, 0.16), STEM, 8, r2=0.07), cyl(0.3, 0.16, (0, 0, 0.36), cap, 10, r2=0.08), cyl(0.27, 0.03, (0, 0, 0.3), STEM, 10)]
    if dots:
        for i in range(6):
            a = i * math.tau / 6 + 0.3
            p.append(ico(0.045, (math.cos(a) * 0.19, math.sin(a) * 0.19, 0.42), DOT, 0, scale=(1, 1, 0.5)))
        p.append(ico(0.05, (0, 0, 0.45), DOT, 0, scale=(1, 1, 0.5)))
    return join(p, name)

pz = pilz("Pilz", CAP, True)
gp = pilz("Goldpilz", GCAP, False)
export(os.path.join(M, "welt.glb"), [steinkreis, pz, gp])
for o in (steinkreis, pz, gp):
    o.hide_render = True
for o, n, cam in ((pz, "item_pilz", (1.0, -1.2, 0.8)), (gp, "item_goldpilz", (1.0, -1.2, 0.8)), (steinkreis, "x_lichtung", (1.0, -1.3, 1.1))):
    o.hide_render = False
    render_icon(os.path.join(I, n + ".png"), [o], 128, cam_dir=cam)
    o.hide_render = True

# ---------------------------------------------------------------- v26: Icons Holzkiste + Tagebuch-Seite (nur PNG)
CW = mat("ChestWood", (0.55, 0.34, 0.17)); BAND = mat("ChestBand", (1.0, 0.78, 0.25), 0.9, 0.3); PARCH = mat("Parch", (0.93, 0.85, 0.65)); INK = mat("Ink", (0.25, 0.15, 0.08))
kiste = join([box((0.9, 0.6, 0.5), (0, 0, 0.25), CW, 0.04), box((0.92, 0.62, 0.22), (0, 0, 0.6), CW, 0.08),
              box((0.94, 0.08, 0.84), (0, 0, 0.42), BAND), box((0.12, 0.66, 0.12), (0, 0, 0.5), BAND), box((0.14, 0.05, 0.16), (0, -0.33, 0.45), BAND)], "Kiste")
seite = join([box((0.7, 0.9, 0.02), (0, 0, 0.0), PARCH, 0.0, rot=(0.0, 0.0, 0.08)), cyl(0.07, 0.72, (0, 0.45, 0.06), PARCH, 8, rot=(0, math.pi / 2, 0.08)),
              cyl(0.07, 0.72, (0, -0.45, 0.06), PARCH, 8, rot=(0, math.pi / 2, 0.08))] +
             [box((0.5 - (i % 3) * 0.1, 0.03, 0.01), (-0.02, 0.28 - i * 0.12, 0.015), INK, rot=(0, 0, 0.08)) for i in range(6)], "Seite")
for o, n, cam in ((kiste, "item_kiste", (1.0, -1.3, 0.9)), (seite, "item_seite", (0.3, -0.5, 1.2))):
    render_icon(os.path.join(I, n + ".png"), [o], 128, cam_dir=cam)
    o.hide_render = True
