# Die geheime Huette: schaebige Holzbude im Wald mit lila Pflanzenlampen, Toepfe, Tabak- und Gras-Pflanzen
# (je 3 Wachstumsstufen) und Icons fuer Tabak, Gras, Zigarette, Joint, Zigarre. Blender: z oben, Front +Y.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(42)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
WD = mat("WoodOld", (0.36, 0.25, 0.16)); WG = mat("WoodGrey", (0.52, 0.47, 0.4)); WR = mat("WoodRot", (0.3, 0.2, 0.13))
TIN = mat("Tin", (0.55, 0.58, 0.6), 0.7, 0.5); RUST = mat("Rust", (0.55, 0.28, 0.14), 0.3, 0.8)
PURP = mat("PurpleGlow", (0.75, 0.3, 1.0), emit=(0.8, 0.25, 1.0)); PINK = mat("PinkGlow", (1.0, 0.4, 0.9), emit=(1.0, 0.3, 0.8))
TARP = mat("Tarp", (0.15, 0.3, 0.2)); SIGN = mat("Sign", (0.85, 0.8, 0.6)); RED = mat("Red", (0.8, 0.15, 0.12))
POT = mat("Pot", (0.62, 0.33, 0.2)); SOIL = mat("Soil", (0.2, 0.13, 0.08)); BLACK = mat("Black", (0.08, 0.08, 0.09))
TAB = mat("TabakLeaf", (0.42, 0.62, 0.22)); TABD = mat("TabakDry", (0.62, 0.42, 0.18)); TABF = mat("TabakFlower", (1.0, 0.65, 0.75))
GR = mat("GrasLeaf", (0.22, 0.6, 0.2)); GRD = mat("GrasDark", (0.15, 0.42, 0.15)); BUD = mat("Bud", (0.5, 0.75, 0.35)); HAIR = mat("Hairs", (0.95, 0.55, 0.2))
PAPER = mat("Paper", (0.97, 0.96, 0.92)); FILT = mat("Filter", (0.95, 0.65, 0.3)); EMBER = mat("Ember", (1.0, 0.4, 0.1), emit=(1.0, 0.3, 0.05))
CIG = mat("Cigar", (0.42, 0.26, 0.13)); BAND = mat("Band", (0.85, 0.15, 0.15)); GOLD = mat("Gold", (1.0, 0.78, 0.2), 0.9, 0.3)
GLASS = mat("Jar", (0.7, 0.85, 0.8)); LID = mat("Lid", (0.2, 0.2, 0.22), 0.6, 0.4)

# HARMLOS=1 python art/geheim.py: die Fassung für Steam (Naschküche mit warmem Licht), Pflanzen und Kaugummi stehen in harmlos.py
HARMLOS = bool(os.environ.get("HARMLOS"))
if HARMLOS:
    PURP = mat("WarmGlow", (1.0, 0.82, 0.45), emit=(1.0, 0.7, 0.3)); PINK = mat("WarmLampe", (1.0, 0.92, 0.7), emit=(1.0, 0.8, 0.45)); TARP = mat("Tarp2", (0.95, 0.5, 0.62))

def rot(o, r):
    o.rotation_euler = r
    return o

# ---------------------------------------------------------------- Huette (schief, geflickt, geheim)
h = [box((7.2, 5.6, 0.3), (0, 0, 0.15), WR, 0.03)]
for i in range(14):  # Bretter-Waende, ungleich, ein paar schief
    x = -3.25 + i * 0.5
    hh = 3.0 + random.uniform(-0.25, 0.15)
    h.append(box((0.48, 0.12, hh), (x, -2.65, hh / 2 + 0.3), random.choice((WD, WG, WR)), 0.02, rot=(0, random.uniform(-0.03, 0.03), 0)))
for i in range(11):
    y = -2.5 + i * 0.5
    for sx in (-3.5, 3.5):
        hh = 3.0 + random.uniform(-0.2, 0.1)
        h.append(box((0.12, 0.48, hh), (sx, y, hh / 2 + 0.3), random.choice((WD, WG, WR)), 0.02))
# Vorderwand mit Tuer-Loch (links) und vernageltem Fenster (rechts), lila Licht scheint durch Ritzen
for i in range(14):
    x = -3.25 + i * 0.5
    if -2.4 < x < -1.0:
        continue
    hh = 3.0 + random.uniform(-0.25, 0.1)
    h.append(box((0.47, 0.12, hh), (x, 2.65, hh / 2 + 0.3), random.choice((WD, WG, WR)), 0.02))
h += [box((1.5, 0.14, 0.25), (-1.7, 2.68, 3.05), WD, 0.02)]
h += [box((1.6, 0.06, 1.0), (1.6, 2.6, 1.9), PURP)]  # Fenster-Glow
for k, a in enumerate((0.35, -0.3, 0.1)):
    h.append(box((1.9, 0.08, 0.18), (1.6, 2.74, 1.55 + k * 0.33), WG, 0.01, rot=(0, a, 0)))
# Wellblech-Dach, schief und geflickt, mit Plane
for i in range(8):
    x = -3.5 + i * 1.0
    h.append(box((1.05, 6.4, 0.06), (x + 0.5, 0, 3.55 + (0.08 if i % 2 else 0.0)), TIN if i not in (2, 5) else RUST, 0.0, rot=(0.12, 0, 0)))
h += [box((2.6, 2.2, 0.05), (-1.2, -0.6, 3.75), TARP, 0.0, rot=(0.15, 0.05, 0.1))]
for (x, y) in ((-1.0, 0.5), (1.4, -1.2), (2.6, 1.1)):
    h.append(ico(0.18, (x, y, 3.8), ST if False else WG, 0))
# Schild "BETRETEN VERBOTEN" (rot durchgestrichen), Ofenrohr, Fass, Kabel
h += [box((1.3, 0.08, 0.7), (0.3, 2.78, 2.85), SIGN, 0.02, rot=(0, 0.08, 0)), box((1.1, 0.05, 0.12), (0.3, 2.83, 2.85), RED, rot=(0, 0.5, 0)),
      box((1.1, 0.05, 0.12), (0.3, 2.83, 2.85), RED, rot=(0, -0.5, 0)), cyl(0.18, 1.8, (2.6, -1.8, 4.2), RUST, 8),
      cyl(0.5, 1.1, (3.9, 2.0, 0.85), RUST, 10), cyl(0.52, 0.08, (3.9, 2.0, 1.15), BLACK, 10),
      cyl(0.03, 3.0, (-3.7, 2.5, 1.8), BLACK, 4, rot=(0.0, 0.25, 0.0))]
if HARMLOS:  # statt des Verbots-Schilds eine Tafel mit drei Kaugummi-Kugeln
    for o in h[-7:-4]:
        bpy.data.objects.remove(o)
    h = h[:-7] + h[-4:]
    h += [box((1.5, 0.08, 0.7), (0.3, 2.78, 2.85), SIGN, 0.04)] + [ico(0.2, (0.3 + (k - 1) * 0.45, 2.84, 2.85), mat("Kugel%d" % k, c), 2) for k, c in enumerate(((1.0, 0.45, 0.65), (0.4, 0.85, 0.65), (0.45, 0.65, 1.0)))]
# Innen: Pflanzentisch mit 3 lila Lampen (sichtbar durch die Tuer)
h += [box((5.6, 1.4, 0.12), (0.4, -1.6, 0.95), WD, 0.02)]
for x in (-1.4, 0.4, 2.2):
    h += [cyl(0.02, 1.4, (x, -1.6, 2.6), BLACK, 4), box((1.2, 0.5, 0.1), (x, -1.6, 1.95), BLACK, 0.02), box((1.1, 0.42, 0.04), (x, -1.6, 1.88), PINK)]
huette = join(h, "Huette")
if HARMLOS:
    exec(open(os.path.join(D, "harmlos.py")).read())
    sys.exit()

# ---------------------------------------------------------------- Topf
topf = join([cyl(0.38, 0.55, (0, 0, 0.28), POT, 10, r2=0.3), cyl(0.41, 0.1, (0, 0, 0.55), POT, 10), cyl(0.35, 0.04, (0, 0, 0.52), SOIL, 10)], "Topf")

# ---------------------------------------------------------------- Pflanzen
def tabak(stage):
    s = [0.45, 0.8, 1.15][stage]
    p = [cyl(0.04 * s + 0.02, 1.2 * s, (0, 0, 0.55 + 0.6 * s), TAB, 6)]
    n = [3, 5, 7][stage]
    for k in range(n):  # grosse, breite Tabakblaetter, unten gross, oben klein
        z = 0.65 + k * (1.0 * s / n)
        L = (0.75 - 0.35 * k / n) * s + 0.15
        leaf = prism([(0, 0), (L * 0.35, L * 0.45), (0, L), (-L * 0.35, L * 0.45)], 0.02, (0, 0, 0), TABD if (stage == 2 and k == 0) else TAB, plane='XY')
        leaf.location = (0, 0, z)
        rot(leaf, (0.9, 0, k * 2.4))
        p.append(leaf)
    if stage == 2:
        for k in range(5):
            a = k * math.tau / 5
            p.append(ico(0.07, (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.62 + 1.25 * s), TABF, 0, scale=(1, 1, 1.6)))
    return join(p, "Tabak%d" % (stage + 1))

def fan_leaf(L, m):
    """Stilisiertes 7-Finger-Blatt (gezackt) als flache Teile."""
    parts = []
    for f in range(7):
        a = (f - 3) * 0.42
        lf = L * (1.0 - abs(f - 3) * 0.18)
        pts = [(0, 0)]
        for t in range(1, 6):  # Zacken an den Raendern
            w = 0.09 * lf * math.sin(t / 6 * math.pi) * (1.25 if t % 2 else 0.85)
            pts.append((w, lf * t / 6))
        pts.append((0, lf))
        for t in range(5, 0, -1):
            w = 0.09 * lf * math.sin(t / 6 * math.pi) * (1.25 if t % 2 else 0.85)
            pts.append((-w, lf * t / 6))
        fp = prism(pts, 0.015, (0, 0, 0), m, plane='XY')
        rot(fp, (0, 0, a))
        parts.append(fp)
    return join(parts, "fan")

def gras(stage):
    s = [0.45, 0.8, 1.15][stage]
    p = [cyl(0.035 * s + 0.02, 1.3 * s, (0, 0, 0.55 + 0.65 * s), GRD, 6)]
    tiers = [2, 4, 5][stage]
    for k in range(tiers):
        z = 0.7 + k * (1.15 * s / tiers)
        for j in range(3):
            lf = fan_leaf((0.5 - 0.25 * k / tiers) * s + 0.12, GR if (k + j) % 2 else GRD)
            lf.location = (0, 0, z)
            rot(lf, (1.0 - 0.15 * k, 0, j * 2.09 + k * 0.6))
            p.append(lf)
    if stage == 2:  # dicke Blueten mit orangen Haerchen oben und an den Seiten
        for (x, y, z, r) in ((0, 0, 0.55 + 1.35 * s, 0.17), (0.25, 0.05, 0.6 + 0.9 * s, 0.11), (-0.22, -0.1, 0.6 + 0.75 * s, 0.11), (0.05, 0.25, 0.6 + 1.05 * s, 0.1)):
            p.append(ico(r, (x, y, z), BUD, 1, scale=(1, 1, 1.5)))
            for q in range(6):
                a = q * math.tau / 6
                p.append(box((0.02, 0.02, 0.08), (x + math.cos(a) * r * 0.8, y + math.sin(a) * r * 0.8, z + 0.05), HAIR))
    return join(p, "Gras%d" % (stage + 1))

plants = [tabak(0), tabak(1), tabak(2), gras(0), gras(1), gras(2)]
for o in plants:
    o.location.z = 0.0
export(os.path.join(M, "geheim.glb"), [huette, topf] + plants)

# ---------------------------------------------------------------- Icons
render_icon(os.path.join(I, "st_geheim.png"), [huette], 128, cam_dir=(1.3, 1.6, 0.8))
for o in [huette, topf] + plants:
    o.hide_render = True
tb = plants[2]; tb.hide_render = False
render_icon(os.path.join(I, "item_tabakpflanze.png"), [tb], 128, cam_dir=(1.2, 1.5, 0.5)); tb.hide_render = True
gb = plants[5]; gb.hide_render = False
render_icon(os.path.join(I, "item_graspflanze.png"), [gb], 128, cam_dir=(1.2, 1.5, 0.5)); gb.hide_render = True

def icon(name, objs, cam=(1.2, 1.4, 1.0)):
    o = join(objs, name)
    render_icon(os.path.join(I, "item_%s.png" % name), [o], 128, cam_dir=cam)
    o.hide_render = True

# getrocknete Tabakblaetter (Buendel)
icon("tabak", [rot(prism([(0, 0), (0.3, 0.45), (0, 1.0), (-0.3, 0.45)], 0.02, (0, 0, 0.03 * k), [TABD, TAB, TABD][k], plane='XY'), (0.12 * (k - 1), 0, a)) for k, a in enumerate((-0.4, 0.0, 0.4))] +
     [box((0.24, 0.1, 0.06), (0, 0.15, 0.1), mat("Twine", (0.8, 0.7, 0.45)))], cam=(0.5, 0.2, 1.0))
# Glas mit Blueten
icon("gras", [cyl(0.5, 1.0, (0, 0, 0.5), GLASS, 12), cyl(0.52, 0.18, (0, 0, 1.08), LID, 12)] +
     [ico(0.17, (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.3 + (k % 3) * 0.22), BUD, 1, scale=(1, 1, 1.3)) for k, a in enumerate([0, 1.2, 2.4, 3.6, 4.8, 0.6, 3.0])])
# Zigarette (weiss, Filter orange, Glut)
icon("zigarette", [cyl(0.08, 1.6, (0.15, 0, 0), PAPER, 10, rot=(0, math.pi / 2, 0)), cyl(0.082, 0.45, (-0.85, 0, 0), FILT, 10, rot=(0, math.pi / 2, 0)),
                   cyl(0.075, 0.06, (0.98, 0, 0), EMBER, 10, rot=(0, math.pi / 2, 0))], cam=(0.6, 1.4, 1.0))
# Joint (Tuete: vorne dicker, Spitze gedreht, Pappfilter)
icon("joint", [cyl(0.09, 1.9, (0, 0, 0), PAPER, 10, rot=(0, math.pi / 2, 0), r2=0.16), cyl(0.1, 0.3, (-1.05, 0, 0), mat("Card", (0.9, 0.85, 0.7)), 8, rot=(0, math.pi / 2, 0)),
               cyl(0.15, 0.18, (1.02, 0, 0), PAPER, 8, rot=(0, math.pi / 2, 0), r2=0.02), ico(0.04, (1.12, 0, 0), BUD, 0)], cam=(0.6, 1.4, 1.0))
# Zigarre mit Bauchbinde
icon("zigarre", [cyl(0.16, 1.9, (0, 0, 0), CIG, 12, rot=(0, math.pi / 2, 0)), cyl(0.165, 0.22, (-0.55, 0, 0), BAND, 12, rot=(0, math.pi / 2, 0)),
                 cyl(0.167, 0.06, (-0.55, 0, 0), GOLD, 12, rot=(0, math.pi / 2, 0)), cyl(0.15, 0.05, (0.96, 0, 0), EMBER, 12, rot=(0, math.pi / 2, 0))], cam=(0.6, 1.4, 1.0))
