# Drehtisch in Ego-Sicht (v34, Geheime Huette 2): Haende (offen/greifen) mit Karo-Aermel, Drehschale + Deckel,
# Tablett, Papes, Paper, Filter, Joint/Zigarette/Zigarre, Tabakblatt, Lampe, Deko. Dazu Feuerwerks-Rakete.
# Massstab: 5x echte Groesse (Hand ~1 m), passt zu pixelize_mat. Blender: z oben, Finger zeigen nach +Y.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(34)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
SKIN = mat("Skin", (0.95, 0.66, 0.48)); NAIL = mat("Nail", (0.98, 0.82, 0.74))
RED = mat("Plaid", (0.78, 0.14, 0.12)); DARK = mat("PlaidDark", (0.16, 0.05, 0.05)); HAIRM = mat("ArmHair", (0.45, 0.25, 0.12))
WD = mat("WoodOld", (0.36, 0.25, 0.16)); WG = mat("WoodGrey", (0.52, 0.47, 0.4)); WR = mat("WoodRot", (0.3, 0.2, 0.13))
TIN = mat("TrayTin", (0.5, 0.52, 0.56), 0.7, 0.45); TRAYP = mat("TrayPurple", (0.45, 0.2, 0.65))
PURP = mat("PurpleGlow", (0.75, 0.3, 1.0), emit=(0.8, 0.25, 1.0)); BLACK = mat("Black", (0.08, 0.08, 0.09))
BOWLW = mat("BowlWood", (0.55, 0.36, 0.2)); METAL = mat("Metal", (0.62, 0.64, 0.68), 0.85, 0.35)
BUD = mat("Bud", (0.5, 0.75, 0.35)); GR = mat("GrasLeaf", (0.22, 0.6, 0.2)); HAIR = mat("Hairs", (0.95, 0.55, 0.2))
TABD = mat("TabakDry", (0.62, 0.42, 0.18)); TABL = mat("TabakLeafDark", (0.45, 0.28, 0.12))
PAPER = mat("Paper", (0.97, 0.96, 0.92)); CARD = mat("Card", (0.9, 0.82, 0.62)); FILT = mat("Filter", (0.95, 0.65, 0.3))
PACK = mat("PapesPack", (0.95, 0.5, 0.15)); CIG = mat("Cigar", (0.42, 0.26, 0.13)); BAND = mat("Band", (0.85, 0.15, 0.15))
GOLD = mat("Gold", (1.0, 0.78, 0.2), 0.9, 0.3); GLASS = mat("Jar", (0.7, 0.85, 0.8))
ASH = mat("Ash", (0.35, 0.35, 0.37)); POT = mat("Pot", (0.62, 0.33, 0.2)); SOIL = mat("Soil", (0.2, 0.13, 0.08))
WHITE = mat("PackWhite", (0.96, 0.95, 0.9))
out = []


def seg(x, y0, z, length, w, curl, m=SKIN):
    """Fingerglied ab (x,y0,z) Richtung +Y, um curl (rad) nach unten gebogen. Gibt Teil + Endpunkt."""
    dy, dz = math.cos(curl) * length, -math.sin(curl) * length
    o = box((w, length + w * 0.3, w * 0.95), (x, y0 + dy / 2, z + dz / 2), m, w * 0.28, 2, rot=(-curl, 0, 0))
    return o, (y0 + dy, z + dz)


def hand(name, grip):
    """Rechte Hand, Handflaeche unten, Finger nach +Y, Daumen links (-X). grip: Finger eingerollt (Pinzettengriff)."""
    p = []
    # Aermel: rotes Karohemd mit dunklen Streifen, hochgekrempelt
    p.append(cyl(0.34, 1.0, (0, -1.0, 0.05), RED, 10, rot=(math.pi / 2, 0, 0), r2=0.3))
    for k in range(3):
        p.append(cyl(0.355 - k * 0.012, 0.07, (0, -1.38 + k * 0.32, 0.05), DARK, 10, rot=(math.pi / 2, 0, 0)))
    for a in (0.0, 1.57, 3.14, 4.71):
        p.append(box((0.06, 1.0, 0.03), (math.sin(a) * 0.33, -1.0, 0.05 + math.cos(a) * 0.33), DARK, rot=(0, a, 0)))
    p.append(cyl(0.38, 0.18, (0, -0.52, 0.05), RED, 10, rot=(math.pi / 2, 0, 0), bevel=0.03))  # Umschlag
    # Unterarm mit ein paar Haaren
    p.append(cyl(0.22, 0.5, (0, -0.3, 0.03), SKIN, 8, rot=(math.pi / 2, 0, 0), r2=0.2))
    for i in range(6):
        p.append(box((0.015, 0.09, 0.015), (random.uniform(-0.12, 0.12), random.uniform(-0.45, -0.15), 0.22), HAIRM, rot=(0.4, 0, random.uniform(-0.6, 0.6))))
    # Handflaeche + Knoechel
    p.append(box((0.5, 0.5, 0.17), (0, 0.18, 0.0), SKIN, 0.05, 2, taper=(1.0, 0.92)))
    p.append(box((0.48, 0.1, 0.14), (0, 0.42, -0.01), SKIN, 0.04))
    lens = (0.17, 0.2, 0.18, 0.14)
    for i, x in enumerate((0.18, 0.06, -0.06, -0.18)):
        c1, c2 = (0.25, 0.35) if not grip else (1.0, 1.25)
        if grip and i >= 2:  # Zeige- und Mittelfinger greifen fein
            c1, c2 = 0.75, 0.9
        o1, (y1, z1) = seg(x, 0.42, 0.0, lens[i], 0.105, c1)
        o2, (y2, z2) = seg(x, y1, z1, lens[i] * 0.85, 0.095, c1 + c2)
        p += [o1, o2, box((0.06, 0.04, 0.02), (x, y2 - 0.03, z2 + 0.045), NAIL, rot=(-(c1 + c2), 0, 0))]
    # Daumen
    ta = 0.5 if not grip else 1.15
    p.append(box((0.12, 0.26, 0.12), (-0.3, 0.12, -0.03), SKIN, 0.035, rot=(0, 0.2, ta)))
    tx, ty = -0.3 - math.sin(ta) * 0.2, 0.12 + math.cos(ta) * 0.2
    p.append(box((0.11, 0.18, 0.11), (tx, ty, -0.06), SKIN, 0.03, rot=(-0.2 if not grip else -0.6, 0.2, ta + 0.25)))
    return join(p, name, (0, 0, 0))


out += [hand("HandOffen", False), hand("HandGriff", True)]

# Tablett mit lila Blatt-Druck
t = [box((3.6, 2.2, 0.05), (0, 0, 0.025), TIN, 0.01)]
for (sx, sy, lx, ly) in ((3.6, 0.07, 0, 1.1), (3.6, 0.07, 0, -1.1), (0.07, 2.2, 1.8, 0), (0.07, 2.2, -1.8, 0)):
    t.append(box((sx, sy, 0.16), (lx, ly, 0.08), TIN, 0.02))
for (x, y, a) in ((1.35, 0.7, 0.4), (-1.4, -0.75, 2.5), (1.45, -0.7, -0.8)):
    o = prism([(0, -0.25), (0.12, 0.0), (0, 0.25), (-0.12, 0.0)], 0.01, (0, 0, 0), TRAYP, plane='XY')
    o.location = (x, y, 0.055); o.rotation_euler = (0, 0, a)
    t.append(o)
out.append(join(t, "Tablett"))

# Drehschale (Grinder) aus Holz mit Kraeutern, Deckel aus Metall mit Riffeln (dreht sich in Godot)
s = [cyl(0.55, 0.28, (0, 0, 0.14), BOWLW, 14, bevel=0.03), cyl(0.47, 0.05, (0, 0, 0.27), SOIL, 14)]
for i in range(18):
    a = random.uniform(0, 6.28); r = random.uniform(0, 0.38)
    s.append(ico(random.uniform(0.05, 0.09), (math.cos(a) * r, math.sin(a) * r, 0.3), random.choice((BUD, GR, BUD)), 1))
for i in range(6):
    a = random.uniform(0, 6.28)
    s.append(box((0.01, 0.04, 0.01), (math.cos(a) * 0.25, math.sin(a) * 0.25, 0.35), HAIR))
out.append(join(s, "Schale"))
d = [cyl(0.58, 0.16, (0, 0, 0.08), METAL, 16, bevel=0.02), cyl(0.3, 0.05, (0, 0, 0.18), TRAYP, 8)]
for i in range(16):
    a = i / 16 * math.tau
    d.append(box((0.05, 0.08, 0.14), (math.cos(a) * 0.59, math.sin(a) * 0.59, 0.08), METAL, rot=(0, 0, a)))
o = prism([(0, -0.18), (0.08, 0.0), (0, 0.18), (-0.08, 0.0)], 0.01, (0, 0, 0), GR, plane='XY')
o.location = (0, 0, 0.21)
d.append(o)
out.append(join(d, "Deckel"))

# Papes-Heftchen, Paper, Filter
out.append(join([box((0.7, 0.42, 0.07), (0, 0, 0.035), PACK, 0.01), box((0.6, 0.3, 0.01), (0, -0.02, 0.075), WHITE),
                 box((0.66, 0.08, 0.02), (0, 0.24, 0.05), PAPER)], "Papes"))
out.append(join([box((2.6, 0.9, 0.012), (0, 0, 0.006), PAPER)], "Papier"))
out.append(join([box((0.5, 0.18, 0.01), (0, 0, 0.005), CARD)], "FilterKarte"))
out.append(join([cyl(0.075, 0.2, (0, 0, 0), CARD, 10, rot=(0, math.pi / 2, 0))], "FilterRolle"))
out.append(join([cyl(0.075, 0.24, (0, 0, 0), FILT, 10, rot=(0, math.pi / 2, 0))], "Filter"))

# Fertige Sachen (entlang X, Mundstueck bei -X)
out.append(join([cyl(0.08, 2.2, (0.2, 0, 0), PAPER, 10, rot=(0, math.pi / 2, 0)), cyl(0.081, 0.42, (-1.1, 0, 0), FILT, 10, rot=(0, math.pi / 2, 0)),
                 cyl(0.06, 0.04, (1.31, 0, 0), TABD, 10, rot=(0, math.pi / 2, 0))], "Zigarette"))
out.append(join([cyl(0.075, 2.5, (0.1, 0, 0), PAPER, 10, rot=(0, math.pi / 2, 0), r2=0.13), cyl(0.075, 0.3, (-1.2, 0, 0), CARD, 10, rot=(0, math.pi / 2, 0)),
                 cyl(0.13, 0.25, (1.48, 0, 0), PAPER, 10, rot=(0, math.pi / 2, 0), r2=0.02)], "Joint"))
out.append(join([cyl(0.17, 2.4, (0, 0, 0), CIG, 10, rot=(0, math.pi / 2, 0)), ico(0.17, (1.2, 0, 0), CIG, 1, (0.5, 1, 1)),
                 cyl(0.15, 0.04, (-1.21, 0, 0), TABL, 10, rot=(0, math.pi / 2, 0)), cyl(0.178, 0.22, (-0.6, 0, 0), BAND, 10, rot=(0, math.pi / 2, 0)),
                 cyl(0.18, 0.05, (-0.6, 0, 0), GOLD, 10, rot=(0, math.pi / 2, 0))], "Zigarre"))
out.append(join([prism([(-1.3, 0), (-0.9, 0.35), (0, 0.5), (0.9, 0.35), (1.3, 0), (0.9, -0.35), (0, -0.5), (-0.9, -0.35)], 0.01, (0, 0, 0.005), TABL, plane='XY'),
                 box((2.5, 0.03, 0.012), (0, 0, 0.012), TABD)], "Blatt"))

# Lampe: Kabel, Schirm, lila Birne
out.append(join([cyl(0.02, 3.0, (0, 0, 1.5), BLACK, 4), cyl(0.7, 0.5, (0, 0, -0.1), BLACK, 12, r2=0.15),
                 ico(0.25, (0, 0, -0.3), PURP, 2)], "Lampe"))
# Deko: Aschenbecher mit Kippe, Feuerzeug, Kraeuterglas, Pflanze
a = [cyl(0.42, 0.14, (0, 0, 0.07), ASH, 12, bevel=0.02), cyl(0.33, 0.03, (0, 0, 0.14), BLACK, 12)]
for k in range(4):
    ang = k * math.pi / 2
    a.append(box((0.12, 0.1, 0.06), (math.cos(ang) * 0.4, math.sin(ang) * 0.4, 0.14), BLACK, rot=(0, 0, ang)))
a += [cyl(0.05, 0.4, (0.15, 0.05, 0.19), PAPER, 8, rot=(0, math.pi / 2, 0.3)), cyl(0.051, 0.12, (0.32, 0.1, 0.19), FILT, 8, rot=(0, math.pi / 2, 0.3))]
out.append(join(a, "Aschenbecher"))
out.append(join([box((0.22, 0.12, 0.42), (0, 0, 0.21), BAND, 0.03), box((0.22, 0.12, 0.1), (0, 0, 0.47), METAL, 0.01),
                 cyl(0.03, 0.05, (0.05, 0, 0.54), METAL, 6)], "Feuerzeug"))
g = [cyl(0.32, 0.6, (0, 0, 0.3), GLASS, 12), cyl(0.34, 0.12, (0, 0, 0.66), METAL, 12, bevel=0.02)]
for i in range(9):
    g.append(ico(0.09, (random.uniform(-0.18, 0.18), random.uniform(-0.18, 0.18), random.uniform(0.12, 0.45)), BUD, 1))
out.append(join(g, "Glas"))
pl = [cyl(0.35, 0.45, (0, 0, 0.22), POT, 10, r2=0.28), cyl(0.3, 0.04, (0, 0, 0.44), SOIL, 10), cyl(0.03, 0.9, (0, 0, 0.85), GR, 5)]
for k in range(7):
    ang = k * 2.4; hgt = 0.6 + k * 0.1
    for f in (-0.5, 0, 0.5):
        o = prism([(0, 0), (0.05, 0.25), (0, 0.5), (-0.05, 0.25)], 0.01, (0, 0, 0), GR, plane='XZ')
        o.location = (0, 0, hgt); o.rotation_euler = (0.9, 0, ang + f)
        pl.append(o)
pl.append(ico(0.12, (0, 0, 1.35), BUD, 1, (1, 1, 1.5)))
out.append(join(pl, "Pflanze"))
# Tisch und Rueckwand aus alten Brettern
tb = []
for i in range(12):
    tb.append(box((10.0, 0.5, 0.2), (random.uniform(-0.1, 0.1), -3.0 + i * 0.5, -0.1 + random.uniform(-0.02, 0.0)), random.choice((WD, WG, WR)), 0.02))
out.append(join(tb, "Tisch"))
wl = []
for i in range(22):
    hh = 7.0 + random.uniform(-0.3, 0.2)
    wl.append(box((0.5, 0.15, hh), (-5.25 + i * 0.5, 0, hh / 2), random.choice((WD, WG, WR)), 0.02, rot=(0, random.uniform(-0.02, 0.02), 0)))
for (y, ang) in ((2.2, 0.06), (4.6, -0.04)):
    wl.append(box((10.5, 0.15, 0.3), (0, 0.12, y), WD, 0.02, rot=(0, ang, 0)))
out.append(join(wl, "Wand"))
export(os.path.join(M, "drehtisch.glb"), out)

# ---------------------------------------------------------------- Feuerwerks-Rakete (eigene Datei + Icon)
reset()
ROCKR = mat("RocketRed", (0.9, 0.15, 0.12)); ROCKW = mat("RocketWhite", (0.96, 0.95, 0.9)); ROCKB = mat("RocketBlue", (0.2, 0.35, 0.9))
STICK = mat("Stick", (0.6, 0.45, 0.25)); FUSE = mat("Fuse", (0.25, 0.2, 0.15)); GOLD = mat("Gold", (1.0, 0.78, 0.2), 0.9, 0.3)
r = [cyl(0.16, 0.9, (0, 0, 0.75), ROCKR, 10)]
for k in range(3):
    r.append(cyl(0.165, 0.1, (0, 0, 0.45 + k * 0.3), ROCKW, 10))
r += [cyl(0.17, 0.35, (0, 0, 1.37), ROCKB, 10, r2=0.0), cyl(0.18, 0.06, (0, 0, 1.2), GOLD, 10),
      cyl(0.025, 1.6, (0.2, 0, 0.0), STICK, 5), cyl(0.012, 0.25, (0, 0, 0.2), FUSE, 4, rot=(0.4, 0, 0))]
for k in range(3):
    ang = k * math.tau / 3
    f = prism([(0, 0), (0.22, -0.05), (0, 0.3)], 0.02, (0, 0, 0), ROCKB, plane='XZ')
    f.location = (math.cos(ang) * 0.16, math.sin(ang) * 0.16, 0.3); f.rotation_euler = (0, 0, ang)
    r.append(f)
rk = join(r, "Rakete")
export(os.path.join(M, "feuerwerk.glb"), [rk])
render_icon(os.path.join(I, "item_feuerwerk.png"), [rk], 128, cam_dir=(1.0, -1.4, 0.5))
print("ok drehtisch + feuerwerk")
