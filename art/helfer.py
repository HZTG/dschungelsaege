# Helfer (Idle-Arbeiter) + Dieb-Affe. Blick nach +Y. Jeder Helfer: "HelferN" (Koerper) + "ArmN" (Werkzeug-Arm, Ursprung = Schulter).
# Figuren-Baukasten (art/figur_kit.py): facettierte Körper aus Ringen und Hüllen statt Klötzen, Augen per Strahl auf die Fläche.
# Laune-Gesichter "Gesicht<k>_froh/_ok/_muede/_grummel" (Mund + Lider/Brauen), Ursprung wie der Koerper.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import *
from mathutils import Matrix, Vector
D = os.path.dirname(__file__)
SKIN = pm("Skin"); WHITE = pm("EyeWhite"); BLACK = mat("Black", (0.03, 0.03, 0.03))
YEL = mat("HardHat", (1.0, 0.78, 0.1)); YELD = mat("HardHatRand", (0.85, 0.6, 0.08)); VEST = mat("Vest", (1.0, 0.45, 0.1))
JEANS = mat("Jeans", (0.16, 0.26, 0.5)); REFL = mat("Reflect", (0.9, 0.95, 0.4))
BROWN = mat("Fur", (0.55, 0.33, 0.15)); BROWND = mat("FurDark", (0.38, 0.22, 0.1)); FACE = mat("MonkeyFace", (0.95, 0.78, 0.58))
TAIL = mat("BeaverTail", (0.3, 0.22, 0.16)); TOOTH = pm("Tooth"); BAUCH = mat("FurBauch", (0.72, 0.5, 0.3))
MET = mat("RoboMetal", (0.75, 0.8, 0.9), 0.7, 0.35); METD = mat("RoboDark", (0.35, 0.38, 0.45), 0.6, 0.4)
CY = mat("CyanGlow", (0.2, 1.0, 1.0), emit=(0.2, 1.0, 1.0)); RED = mat("Red", (0.85, 0.15, 0.12)); WOOD = mat("Wood", (0.62, 0.4, 0.22))
STEEL = mat("Steel", (0.8, 0.82, 0.88), 0.9, 0.25); MOSS = mat("Moss", (0.35, 0.6, 0.25)); BARK = mat("GolemBark", (0.45, 0.3, 0.18))
EMB = mat("EmberGlow", (1.0, 0.6, 0.1), emit=(1.0, 0.5, 0.1)); MASK = mat("BanditMask", (0.1, 0.1, 0.12)); CAP = mat("Cap", (0.2, 0.45, 0.85))
MUND = mat("Mund", (0.35, 0.1, 0.08)); BRAUE = mat("Braue", (0.12, 0.08, 0.05)); SOOT = mat("Soot", (0.12, 0.1, 0.1))


def axe(origin, length=0.6, scale=1.0):
    x, y, z = origin
    return [box((0.06 * scale, length, 0.06 * scale), (x, y + length / 2, z), WOOD),
            prism([(y + length - 0.05, z), (y + length + 0.05, z + 0.02), (y + length + 0.06, z + 0.22 * scale), (y + length - 0.08, z + 0.14 * scale)], 0.05 * scale, (x, 0, 0), STEEL, sharp={2})]


parts = {}


def helper(k, body, arm_origin, arm_parts, aug=None, mund=None, lid=None, mm=MUND, ew_pupille=None):
    """Körper zuerst ohne Augen verbinden: Laune-Teile und Augen werden per Strahl auf die nackte Fläche gesetzt."""
    nm = "Helfer%d" % k
    b = join(body, nm)
    if aug is not None:
        for l, o in launen(b, aug, mund or [], lid, mm, BRAUE).items():
            if o:
                parts["Gesicht%d_%s" % (k, l)] = join(o, "Gesicht%d_%s" % (k, l))
        eyes = []
        for cx, ex, ez, ew, eh in aug:
            eyes += augen(b, cx, ex, ez, ew, eh, WHITE, BLACK)
        b = join([b] + eyes, nm)
    parts[nm] = b
    parts["Arm%d" % k] = join(arm_parts, "Arm%d" % k, arm_origin)


def skaliere(objs, s):
    for o in objs:
        o.matrix_world = Matrix.Scale(s, 4) @ o.matrix_world
    return objs


# 0 Lehrling: kleiner Holzfäller auf dem Baukasten, Bauhelm, Warnweste, Axt
G0 = 0.7
f = Figur(G0, schulter=0.3, brust=0.31, taille=0.27, huefte=0.26, arm=1.05, bein=1.05)
beine(f, JEANS)
rumpf(f, mat("HemdKariert", (0.75, 0.2, 0.15)), JEANS, kragen=VEST)
f.add("Torso", schale(f, VEST, 0.66, 1.26, 0.02, bogen=(math.pi / 2 + 0.3, 2.5 * math.pi - 0.3), n=12),
      schale(f, REFL, 0.82, 0.88, 0.03, bogen=(math.pi / 2 + 0.3, 2.5 * math.pi - 0.3), n=12))
arme(f, mat("HemdKariert", (0.75, 0.2, 0.15)), SKIN, "gekrempelt")
kopf(f, SKIN, haar=pm("BeardLight"), haarstil="kurz", bart=pm("BeardLight"), bartstil="kurz", blick="gerade", mund="keiner", jung=0.5)
f.add("Head", loft_z([(H + 0.2, 0.27, 0.27, 0.27, 0.0), (H + 0.33, 0.26, 0.25, 0.26, -0.01), (H + 0.44, 0.17, 0.16, 0.17, -0.01)], YEL, 10),
      loft_z([(H + 0.19, 0.31, 0.35, 0.3, 0.02), (H + 0.22, 0.3, 0.34, 0.29, 0.02)], YELD, 10))
hx = f.schulter(1)[0] + 0.012
f.add("ArmR", *axe((hx, 0.05, 0.6)))
l0 = launen(f.kopf_obj, [(0, 0.093, H + 0.055, 0.082, 0.068)], [(0, H - 0.125, 0.12)], SKIN, MUND, BRAUE)
t0 = f.fertig({"Torso": "Helfer0", "ArmR": "Arm0"})
parts["Helfer0"], parts["Arm0"] = t0["Torso"], t0["ArmR"]
for l, o in l0.items():
    parts["Gesicht0_%s" % l] = join(skaliere(o, G0), "Gesicht0_%s" % l)

# 1 Biber: dicker Körper, platter Kellenschwanz, Nagezähne
b = [knolle((0, 0, 0.42), 0.34, 0.36, 0.42, BROWN, 10, 6, ryb=0.34), knolle((0, 0.16, 0.88), 0.25, 0.24, 0.26, BROWN, 10, 5, ryb=0.2),
     kugel((0, 0.37, 0.8), 0.12, BAUCH, 1.25, 0.8, 0.75), kugel((0, 0.47, 0.84), 0.045, BLACK, 1.3, 0.8, 0.8),
     box((0.1, 0.04, 0.1), (0, 0.44, 0.71), TOOTH), glied([(-0.28, 0.1, 0.62), (-0.32, 0.2, 0.42)], [0.075, 0.065], BROWND),
     kugel((-0.32, 0.22, 0.39), 0.065, BROWND)]
b.append(kugel((0, 0.29, 0.42), 0.2, BAUCH, 0.9, 0.4, 1.1))  # heller Bauch als Wölbung
b.append(huelle([Vector((a * w, y, z + dz)) for a in (-1, 1) for (w, y, z) in ((0.14, -0.28, 0.2), (0.25, -0.5, 0.14), (0.22, -0.8, 0.08), (0.1, -0.9, 0.06))
                 for dz in (-0.035, 0.035)], TAIL))
for s in (-1, 1):
    b += [kugel((0.17 * s, 0.07, 1.09), 0.06, BROWND, 1, 0.6, 1), kugel((0.15 * s, 0.14, 0.06), 0.1, BROWND, 1, 1.4, 0.6)]
helper(1, b, (0.28, 0.1, 0.55), [glied([(0.28, 0.1, 0.62), (0.31, 0.17, 0.4)], [0.075, 0.065], BROWND), kugel((0.31, 0.18, 0.37), 0.065, BROWND)]
       + axe((0.31, 0.15, 0.36), 0.45, 0.8), aug=[(0, 0.1, 0.95, 0.08, 0.08)], mund=[(0, 0.755, 0.14)], lid=BROWN)


# 2 Zahmer Affe mit blauer Mütze (Grundform auch für den Dieb-Affen)
def monkey(arme=1):
    m = [knolle((0, 0, 0.55), 0.3, 0.28, 0.4, BROWN, 10, 6, ryb=0.3), knolle((0, 0, 1.08), 0.29, 0.27, 0.28, BROWN, 10, 5),
         kugel((0, 0.18, 1.11), 0.2, FACE, 1.15, 0.45, 0.75), kugel((0, 0.25, 0.98), 0.13, FACE, 1.25, 0.7, 0.75),
         glied([(0, -0.24, 0.4), (0, -0.48, 0.52), (0, -0.6, 0.78), (0.04, -0.52, 0.95), (0.06, -0.4, 0.98)], [0.05, 0.045, 0.04, 0.035, 0.03], BROWN, 6)]
    m.append(kugel((0, 0.23, 0.52), 0.17, FACE, 0.95, 0.4, 1.15))
    for s in (-1, 1):
        m += [kugel((0.31 * s, 0, 1.1), 0.09, FACE, 0.45, 0.7, 1),
              glied([(0.14 * s, 0, 0.32), (0.15 * s, 0.04, 0.16), (0.15 * s, 0.02, 0.07)], [0.09, 0.08, 0.075], BROWND),
              kugel((0.15 * s, 0.08, 0.04), 0.09, BROWND, 1, 1.5, 0.5)]
        if s < 0 or arme == 2:
            m += [glied([(0.27 * s, 0.02, 0.84), (0.37 * s, 0.05, 0.56), (0.4 * s, 0.08, 0.32)], [0.075, 0.065, 0.06], BROWN),
                  kugel((0.4 * s, 0.08, 0.27), 0.065, FACE)]
    return m


AFFE_AUG = [(0, 0.085, 1.13, 0.075, 0.085)]
b = monkey() + [loft_z([(1.24, 0.28, 0.27, 0.28, 0.0), (1.33, 0.25, 0.24, 0.25, 0.0), (1.4, 0.14, 0.13, 0.14, 0.0)], CAP, 10),
                huelle([Vector((a * w, y, z)) for a in (-1, 1) for (w, y) in ((0.19, 0.2), (0.16, 0.39)) for z in (1.25, 1.28)], CAP)]
helper(2, b, (0.32, 0.05, 0.75), [glied([(0.27, 0.02, 0.84), (0.34, 0.06, 0.6), (0.34, 0.08, 0.5)], [0.075, 0.065, 0.06], BROWN),
                                  kugel((0.34, 0.08, 0.5), 0.065, FACE)] + axe((0.34, 0.06, 0.5)),
       aug=AFFE_AUG, mund=[(0, 0.95, 0.15)], lid=FACE)

# 3 Zug-Ochse: kräftiger Ochse auf zwei Beinen, Hörner, Kuhglocke, Axt
OX = mat("OchseFell", (0.55, 0.34, 0.18)); OXD = mat("OchseDunkel", (0.32, 0.19, 0.1)); HORN = mat("Horn", (0.93, 0.88, 0.72))
SNOUT = mat("Schnauze", (0.86, 0.66, 0.55)); BRASS = mat("Messing", (0.9, 0.7, 0.25), 0.8, 0.35); BLAZE = mat("Blesse", (0.96, 0.94, 0.88))
HALF = mat("Halfter", (0.6, 0.18, 0.12))
b = [loft_z([(0.62, 0.38, 0.3, 0.3, 0.0), (0.9, 0.46, 0.38, 0.34, 0.02), (1.15, 0.5, 0.4, 0.36, 0.02), (1.35, 0.44, 0.34, 0.32, 0.0),
             (1.47, 0.28, 0.24, 0.24, 0.02)], OX, 10),
     knolle((0, 0.3, 1.68), 0.3, 0.29, 0.26, OX, 10, 5, ryb=0.24), kugel((0, 0.55, 1.53), 0.2, SNOUT, 1.2, 0.62, 0.72),
     loft_z([(1.4, 0.3, 0.33, 0.27, 0.06), (1.45, 0.3, 0.33, 0.27, 0.06)], HALF, 10),
     huelle([Vector((a * w, 0.43 + b_ * w, z)) for a in (-1, 1) for b_ in (-1, 1) for (w, z) in ((0.05, 1.34), (0.09, 1.18))], BRASS),
     cyl(0.07, 0.03, (0, 0.74, 1.5), BRASS, 8, rot=(math.pi / 2, 0, 0)),
     glied([(-0.5, 0.05, 1.33), (-0.58, 0.08, 1.05), (-0.58, 0.12, 0.84)], [0.12, 0.1, 0.09], OX), kugel((-0.58, 0.12, 0.8), 0.1, BLACK, 1, 1, 0.8),
     glied([(0, -0.32, 0.8), (0, -0.42, 0.55), (0, -0.44, 0.38)], 0.03, OXD, 5), kugel((0, -0.44, 0.33), 0.06, OXD)]
b += [kugel((0, 0.33, 1.0), 0.26, SNOUT, 1.0, 0.3, 1.0), kugel((0, 0.52, 1.8), 0.09, BLAZE, 1.0, 0.5, 1.2)]
for s in (-1, 1):
    b += [glied([(0.25 * s, 0, 0.75), (0.26 * s, 0.03, 0.42), (0.25 * s, 0, 0.14)], [0.15, 0.13, 0.12], OXD),
          kugel((0.25 * s, 0.03, 0.07), 0.14, BLACK, 1, 1.2, 0.5),
          glied([(0.22 * s, 0.28, 1.84), (0.42 * s, 0.28, 1.9), (0.53 * s, 0.3, 2.01), (0.56 * s, 0.3, 2.12)], [0.06, 0.05, 0.035, 0.012], HORN, 6),
          huelle([Vector((s * 0.28, 0.24, 1.76)), Vector((s * 0.28, 0.2, 1.68)), Vector((s * 0.45, 0.22, 1.7)), Vector((s * 0.44, 0.19, 1.73)),
                  Vector((s * 0.3, 0.27, 1.72))], OXD),
          auf(b[2], 0.08 * s, 1.56, (0.05, 0.02, 0.04), BLACK)]
helper(3, b, (0.55, 0.1, 1.2), [glied([(0.5, 0.1, 1.33), (0.58, 0.12, 1.05), (0.58, 0.15, 0.84)], [0.12, 0.1, 0.09], OX),
                                kugel((0.58, 0.15, 0.8), 0.1, BLACK, 1, 1, 0.8)] + axe((0.58, 0.15, 0.78), 0.8, 1.3),
       aug=[(0, 0.16, 1.76, 0.075, 0.075)], mund=[(0, 1.45, 0.24)], lid=OX)

# 4 Waschbär-Bande: drei Waschbären aufeinander, der oberste hat die Säge
RG = mat("WaschbaerGrau", (0.52, 0.52, 0.55)); RD = mat("WaschbaerDunkel", (0.16, 0.16, 0.18)); RW = mat("WaschbaerWeiss", (0.92, 0.92, 0.9))
BANDE = [(0.0, 0.0, 0.85, 0.0), (0.62, 0.05, 0.78, 0.08), (1.19, -0.03, 0.72, -0.1)]


def waschbaer(z, x, sc, tilt, links=True):
    p = [knolle((0, 0, 0.38), 0.19, 0.16, 0.2, RG, 8, 5), knolle((0, 0.02, 0.66), 0.18, 0.15, 0.14, RG, 10, 4),
         huelle([Vector((a * 0.07, 0.12, 0.69)) for a in (-1, 1)] + [Vector((a * 0.08, 0.12, 0.6)) for a in (-1, 1)] + [Vector((0, 0.27, 0.63)), Vector((0, 0.2, 0.68))], RW),
         kugel((0, 0.265, 0.635), 0.03, BLACK)]
    p.append(kugel((0, 0.12, 0.37), 0.1, RW, 1.0, 0.45, 1.1))
    for s in (-1, 1):
        p += [glied([(0.1 * s, 0, 0.24), (0.1 * s, 0.02, 0.04)], 0.065, RD, 6),
              huelle([Vector((0.14 * s, 0.08, 0.66)), Vector((0.14 * s, 0.08, 0.58)), Vector((0.24 * s, 0.03, 0.6)), Vector((0.14 * s, -0.03, 0.62))], RW),
              auf(p[1], 0.065 * s, 0.69, (0.11, 0.02, 0.07), RD, rot=-0.25 * s),
              huelle([Vector((0.11 * s + 0.06 * math.cos(w), 0.0 + d, 0.8 + 0.06 * math.sin(w))) for w in (0, 1.0, 2.1, 3.14, 4.4, 5.0) for d in (-0.02, 0.02)], RD)]
        if s < 0 and links:
            p.append(glied([(-0.17, 0.02, 0.48), (-0.24, 0.06, 0.32)], 0.05, RG, 6))
    for i in range(4):  # geringelter Schwanz hängt hinten runter
        p.append(glied([(0.05, -0.18 - i * 0.02, 0.38 - i * 0.1), (0.05, -0.2 - i * 0.02, 0.29 - i * 0.1)], 0.06 - i * 0.006, RD if i % 2 else RG, 7))
    r = Matrix.Translation((x, 0, z)) @ Matrix.Rotation(tilt, 4, 'Y') @ Matrix.Scale(sc, 4)
    for o in p:
        o.matrix_world = r @ o.matrix_world
    return p


b = []
for i, (z, x, sc, tilt) in enumerate(BANDE):
    b += waschbaer(z, x, sc, tilt)
for z, sc in ((0.0, 0.85), (0.62, 0.78)):  # untere halten die oberen an den Füßen fest
    b.append(glied([(0.15 * sc, 0.03, z + 0.48 * sc), (0.17 * sc, 0.08, z + 0.72 * sc)], 0.045 * sc, RG, 6))
b.append(loft_z([(0.68, 0.18, 0.17, 0.15, 0.0), (0.72, 0.18, 0.17, 0.15, 0.0)], mat("BandeTuch", (0.75, 0.15, 0.12)), 8, x=0.05))
helper(4, b, (0.17, 0.03, 1.48), [glied([(0.14, 0.03, 1.5), (0.2, 0.05, 1.3)], 0.04, RG, 6), box((0.05, 0.05, 0.14), (0.2, 0.05, 1.25), WOOD),
                                  box((0.03, 0.44, 0.12), (0.2, 0.25, 1.2), STEEL), prism([(0.03, 1.13), (0.47, 1.13), (0.47, 1.16), (0.03, 1.16)], 0.02, (0.2, 0, 0), METD)],
       aug=[(x, 0.065 * sc, z + 0.69 * sc, 0.045 * sc, 0.05 * sc) for z, x, sc, t in BANDE],
       mund=[(x, z + 0.585 * sc, 0.1 * sc) for z, x, sc, t in BANDE], lid=RD)

# 5 Specht-Trupp: Grünspecht. Vorgebeugter schlanker Körper, langer Stützschwanz, rote Haube, Meißelschnabel (= Arm, pickt)
PG = mat("FederGruen", (0.36, 0.58, 0.2)); PGD = mat("FederGruenDark", (0.2, 0.36, 0.14)); PC = mat("FederBauch", (0.93, 0.88, 0.66))
PB = mat("PeckerBlack", (0.13, 0.13, 0.15)); PR = mat("FederRot", (0.9, 0.14, 0.1)); PF = mat("KralleGrau", (0.42, 0.4, 0.38))
b = [loft_pfad([((0, -0.32, 0.3), 0.08, 0.07), ((0, -0.2, 0.42), 0.19, 0.17), ((0, -0.06, 0.62), 0.25, 0.23), ((0, 0.08, 0.82), 0.22, 0.2), ((0, 0.16, 0.98), 0.14, 0.13)], PG, 9),
     loft_pfad([((0, -0.13, 0.36), 0.08, 0.08), ((0, 0.02, 0.5), 0.17, 0.15), ((0, 0.13, 0.7), 0.17, 0.14), ((0, 0.2, 0.88), 0.11, 0.1)], PC, 8),
     kugel((0, 0.2, 1.12), 0.19, PG, 0.95, 1.1, 0.95)]
kp = b[2]
b += [huelle([Vector((a * 0.1, y, z)) for a in (-1, 1) for (y, z) in ((0.32, 1.24), (0.12, 1.29), (0.0, 1.14))] + [Vector((0, 0.26, 1.34)), Vector((0, 0.04, 1.4)), Vector((0, -0.3, 1.36)), Vector((0, -0.1, 1.14))], PR)]  # Haube, nach hinten gekämmt
for s in (-1, 1):
    b += [huelle([Vector((s * x, y, z)) for (x, y, z) in ((0.12, 0.36, 1.1), (0.17, 0.3, 1.12), (0.18, 0.16, 1.06), (0.12, 0.36, 1.03), (0.17, 0.22, 0.98), (0.1, 0.2, 1.02))], PB),   # schwarze Maske
          huelle([Vector((s * x, y, z)) for (x, y, z) in ((0.11, 0.35, 1.03), (0.17, 0.26, 1.0), (0.16, 0.16, 0.92), (0.1, 0.33, 0.96), (0.1, 0.2, 0.9))], PR)]                          # roter Bartstreif
    # Flügel liegt am Körper, Spitze läuft nach hinten unten, mit hellen Querbändern
    b.append(huelle([Vector((s * x, y, z)) for (x, y, z) in ((0.2, 0.12, 0.9), (0.27, -0.02, 0.82), (0.29, 0.02, 0.62), (0.25, -0.12, 0.46), (0.14, -0.4, 0.24), (0.2, -0.2, 0.7), (0.12, -0.36, 0.3))], PGD))
    for k, (y, z) in enumerate(((-0.02, 0.62), (-0.11, 0.51), (-0.2, 0.42))):
        b.append(box((0.03, 0.035, 0.17 - k * 0.03), (s * (0.272 - k * 0.026), y, z), PC, rot=(-0.55, 0, 0)))
    b += [glied([(0.11 * s, -0.02, 0.4), (0.13 * s, 0.08, 0.22), (0.13 * s, 0.02, 0.05)], [0.055, 0.035, 0.03], PF, 6)]
    for w in (-0.5, 0.0, 0.5):  # Zehen
        b.append(glied([(0.13 * s, 0.02, 0.035), (0.13 * s + math.sin(w) * 0.17, 0.02 + math.cos(w) * 0.17, 0.02)], [0.028, 0.014], PF, 5))
    b.append(glied([(0.13 * s, 0.02, 0.035), (0.13 * s, -0.12, 0.02)], [0.028, 0.014], PF, 5))
for x in (-0.07, 0.0, 0.07):  # steifer Keilschwanz, stützt hinten ab
    b.append(huelle([Vector((x + a * 0.045, y, z)) for a in (-1, 1) for (y, z) in ((-0.24, 0.36), (-0.28, 0.42))] + [Vector((x * 1.9, -0.62 + abs(x) * 1.2, 0.03)), Vector((x * 1.4, -0.52 + abs(x), 0.07))], PB if x else PGD))
helper(5, b, (0, 0.33, 1.1), [huelle([Vector((a * 0.065, 0.32, 1.1 + c)) for a in (-1, 1) for c in (-0.055, 0.055)] + [Vector((a * 0.022, 0.72, 1.1 + c)) for a in (-1, 1) for c in (-0.02, 0.01)], mat("Beak", (0.62, 0.55, 0.42)))],
       aug=[(0, 0.105, 1.15, 0.075, 0.085)], mund=[], lid=PG)

# 6 Holz-Golem: kantiger Baumriese mit Moos und Glutaugen
b = [loft_z([(0.75, 0.5, 0.36, 0.36, 0.0), (1.1, 0.58, 0.42, 0.4, 0.02), (1.45, 0.62, 0.44, 0.42, 0.0), (1.62, 0.45, 0.36, 0.34, 0.0)], BARK, 7),
     loft_z([(1.58, 0.34, 0.32, 0.3, 0.05), (1.85, 0.35, 0.33, 0.3, 0.05), (2.1, 0.3, 0.27, 0.27, 0.04), (2.16, 0.18, 0.16, 0.16, 0.04)], BARK, 7),
     loft_z([(1.55, 0.66, 0.47, 0.45, 0.0), (1.66, 0.5, 0.4, 0.38, 0.0)], MOSS, 7),
     loft_z([(2.08, 0.33, 0.3, 0.3, 0.04), (2.2, 0.2, 0.18, 0.18, 0.04)], MOSS, 7), kugel((0.2, -0.05, 2.22), 0.2, MOSS),
     glied([(-0.66, 0, 1.45), (-0.74, 0.05, 1.05), (-0.74, 0.1, 0.78)], [0.2, 0.17, 0.16], BARK, 7), kugel((-0.74, 0.12, 0.66), 0.2, BARK, 1, 1, 0.8)]
for s in (-1, 1):
    b += [glied([(0.28 * s, 0, 0.8), (0.3 * s, 0.03, 0.4), (0.3 * s, 0, 0.08)], [0.22, 0.2, 0.24], BARK, 7)]
helper(6, b, (0.7, 0, 1.4), [glied([(0.66, 0, 1.45), (0.74, 0.05, 1.05), (0.74, 0.1, 0.78)], [0.2, 0.17, 0.16], BARK, 7),
                             kugel((0.74, 0.12, 0.66), 0.2, BARK, 1, 1, 0.8)])
# Golem: Glutaugen statt Augenweiß, Laune über Lider aus Rinde und Ruß-Mund
gol = parts["Helfer6"]
for l, o in launen(gol, [(0, 0.15, 1.9, 0.14, 0.05)], [(0, 1.72, 0.3)], BARK, SOOT, BRAUE).items():
    parts["Gesicht6_%s" % l] = join(o, "Gesicht6_%s" % l)
parts["Helfer6"] = join([gol] + [auf(gol, 0.15 * s, 1.9, (0.14, 0.02, 0.06), EMB) for s in (-1, 1)], "Helfer6")

# 7 Drohnen-Schwarm: schwebende Drohne mit Kreissäge
b = [loft_z([(1.11, 0.22, 0.22, 0.22, 0.0), (1.17, 0.27, 0.27, 0.27, 0.0), (1.25, 0.27, 0.27, 0.27, 0.0), (1.3, 0.18, 0.18, 0.18, 0.0)], MET, 8)]
b.append(auf(b[0], 0, 1.2, (0.22, 0.02, 0.07), CY))
for sx in (-1, 1):
    for sy in (-1, 1):
        b += [glied([(0.15 * sx, 0.15 * sy, 1.24), (0.42 * sx, 0.42 * sy, 1.27)], 0.025, METD, 5),
              cyl(0.18, 0.02, (0.42 * sx, 0.42 * sy, 1.32), mat("Rotor", (0.2, 0.2, 0.22)), 8), cyl(0.03, 0.08, (0.42 * sx, 0.42 * sy, 1.28), METD, 6)]
helper(7, b, (0, 0, 1.05), [box((0.06, 0.06, 0.25), (0, 0, 0.95), METD), cyl(0.2, 0.03, (0, 0.15, 0.82), STEEL, 14, rot=(0, math.pi / 2, 0))])

# Dieb-Affe (Gegner) mit Banditenmaske
da = join(monkey(arme=2) + [kugel((0.08, -0.27, 1.14), 0.05, MASK), keil((0.06, 0.03, 0.16), (0.12, -0.29, 1.06), MASK, (0.6, 0.6), rot=(0.3, 0, 0.4))], "DiebAffe")
maske = [auf(da, 0.085 * s, 1.13, (0.17, 0.02, 0.1), MASK, rot=-0.15 * s) for s in (-1, 1)]
da = join([da] + maske + [auf(da, 0, 0.95, (0.14, 0.02, 0.025), MUND)], "DiebAffe")
cx, ex, ez, ew, eh = AFFE_AUG[0]
parts["DiebAffe"] = join([da] + [o for s in (-1, 1) for o in (auf(da, ex * s, ez, (ew, 0.02, eh * 0.8), WHITE), auf(da, ex * s, ez, (ew * 0.5, 0.026, eh * 0.5), BLACK, tiefe=-0.002))]
                         + [auf(da, ex * s, ez + eh * 0.6, (ew * 1.2, 0.02, 0.025), BRAUE, rot=-0.45 * s, tiefe=-0.012) for s in (-1, 1)], "DiebAffe")

export(os.path.join(D, "..", "models", "helfer.glb"))
for k in range(8):
    render_icon(os.path.join(D, "..", "icons", "helfer%d.png" % k), [parts["Helfer%d" % k], parts["Arm%d" % k]] + ([parts["Gesicht%d_froh" % k]] if "Gesicht%d_froh" % k in parts else []), 128, cam_dir=(0.8, 1.6, 0.6))
render_icon(os.path.join(D, "..", "icons", "affe.png"), [parts["DiebAffe"]], 128, cam_dir=(0.8, 1.6, 0.6))
print("OK", sorted(k for k in parts if k.startswith("Gesicht")).__len__(), {k: len(v.data.polygons) for k, v in parts.items() if not k.startswith("Gesicht")})
