# Helfer (Idle-Arbeiter) + Dieb-Affe. Blick nach +Y. Jeder Helfer: "HelferN" (Koerper) + "ArmN" (Axt, Ursprung = Schulter).
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
SKIN = mat("Skin", (0.95, 0.66, 0.48)); WHITE = mat("EyeWhite", (1, 1, 1)); BLACK = mat("Black", (0.03, 0.03, 0.03))
YEL = mat("HardHat", (1.0, 0.78, 0.1)); VEST = mat("Vest", (1.0, 0.45, 0.1)); JEANS = mat("Jeans", (0.16, 0.26, 0.5))
BROWN = mat("Fur", (0.55, 0.33, 0.15)); BROWND = mat("FurDark", (0.38, 0.22, 0.1)); FACE = mat("MonkeyFace", (0.95, 0.78, 0.58))
TAIL = mat("BeaverTail", (0.3, 0.22, 0.16)); TOOTH = mat("Tooth", (1, 0.98, 0.9)); GREY = mat("Elephant", (0.6, 0.6, 0.68))
PINK = mat("EarPink", (0.85, 0.6, 0.65)); MET = mat("RoboMetal", (0.75, 0.8, 0.9), 0.7, 0.35); METD = mat("RoboDark", (0.35, 0.38, 0.45), 0.6, 0.4)
CY = mat("CyanGlow", (0.2, 1.0, 1.0), emit=(0.2, 1.0, 1.0)); RED = mat("Red", (0.85, 0.15, 0.12)); WOOD = mat("Wood", (0.62, 0.4, 0.22))
STEEL = mat("Steel", (0.8, 0.82, 0.88), 0.9, 0.25); MOSS = mat("Moss", (0.35, 0.6, 0.25)); BARK = mat("GolemBark", (0.45, 0.3, 0.18))
EMB = mat("EmberGlow", (1.0, 0.6, 0.1), emit=(1.0, 0.5, 0.1)); MASK = mat("BanditMask", (0.1, 0.1, 0.12)); CAP = mat("Cap", (0.2, 0.45, 0.85))

def eyes(x, y, z, r=0.08, out=None):
    o = []
    for s in (-1, 1):
        o.append(box((r * 1.6, r * 0.6, r * 1.8), (x * s, y, z), WHITE, 0.01))
        o.append(box((r * 0.8, r * 0.4, r * 1.0), (x * s, y + 0.03, z - 0.01), BLACK))
    return o

def axe(origin, length=0.6, scale=1.0):
    x, y, z = origin
    return [box((0.06 * scale, length, 0.06 * scale), (x, y + length / 2, z), WOOD),
            prism([(y + length - 0.05, z), (y + length + 0.05, z + 0.02), (y + length + 0.06, z + 0.22 * scale), (y + length - 0.08, z + 0.14 * scale)], 0.05 * scale, (x, 0, 0), STEEL, sharp={2})]

parts = {}
def helper(k, body, arm_origin, arm_parts):
    parts["Helfer%d" % k] = join(body, "Helfer%d" % k)
    parts["Arm%d" % k] = join(arm_parts, "Arm%d" % k, arm_origin)

# 0 Lehrling: kleiner Holzfaeller mit Bauhelm und Warnweste
b = [box((0.18, 0.2, 0.36), (-0.11, 0, 0.18), JEANS, 0.02), box((0.18, 0.2, 0.36), (0.11, 0, 0.18), JEANS, 0.02),
     box((0.46, 0.32, 0.4), (0, 0, 0.56), VEST, 0.04), box((0.48, 0.34, 0.06), (0, 0, 0.5), mat("Reflect", (0.9, 0.95, 0.4))),
     box((0.4, 0.36, 0.38), (0, 0, 0.96), SKIN, 0.05), box((0.44, 0.4, 0.12), (0, 0, 1.18), YEL, 0.03),
     box((0.36, 0.34, 0.12), (0, 0, 1.28), YEL, 0.04), box((0.46, 0.2, 0.04), (0, 0.2, 1.13), YEL),
     box((0.3, 0.1, 0.14), (0, 0.17, 0.82), mat("BeardLight", (0.75, 0.45, 0.2)), 0.02), box((0.14, 0.18, 0.3), (-0.3, 0, 0.6), SKIN, 0.02)] + eyes(0.08, 0.18, 0.98, 0.05)
helper(0, b, (0.3, 0, 0.75), [box((0.14, 0.16, 0.3), (0.3, 0, 0.62), SKIN, 0.02)] + axe((0.3, 0.05, 0.5)))
# 1 Biber: dicker Koerper, platter Schwanz, Nagezaehne
b = [ico(0.38, (0, 0, 0.4), BROWN, 1, (1, 1.1, 1.05)), ico(0.27, (0, 0.2, 0.82), BROWN, 1), box((0.5, 0.6, 0.08), (0, -0.55, 0.12), TAIL, 0.02, rot=(0.3, 0, 0)),
     box((0.14, 0.05, 0.12), (0, 0.45, 0.72), TOOTH), box((0.16, 0.12, 0.1), (0, 0.44, 0.82), BLACK, 0.02)] + eyes(0.1, 0.4, 0.92, 0.055)
for s in (-1, 1):
    b.append(box((0.1, 0.06, 0.1), (0.18 * s, 0.12, 1.06), BROWND))
helper(1, b, (0.28, 0.1, 0.55), [box((0.1, 0.1, 0.25), (0.28, 0.1, 0.45), BROWND, 0.02)] + axe((0.28, 0.12, 0.35), 0.45, 0.8))
# 2 Zahmer Affe mit blauer Muetze
def monkey(extra_head, mund=True):
    m = [ico(0.36, (0, 0, 0.5), BROWN, 1, (1, 0.9, 1.15)), box((0.36, 0.1, 0.4), (0, 0.27, 0.5), FACE, 0.05),
         ico(0.32, (0, 0, 1.08), BROWN, 1), box((0.34, 0.14, 0.26), (0, 0.24, 1.02), FACE, 0.05)] + eyes(0.09, 0.3, 1.1, 0.06)
    if mund:  # Update 106: Helfer bekommen ein Laune-Gesicht statt festem Mund
        m.append(box((0.16, 0.08, 0.06), (0, 0.32, 0.94), mat("Mouth", (0.5, 0.15, 0.12))))
    for s in (-1, 1):
        m += [box((0.08, 0.14, 0.16), (0.34 * s, 0, 1.1), FACE, 0.02), box((0.14, 0.14, 0.5), (0.36 * s, 0.05, 0.42), BROWN, 0.03, rot=(0, 0.35 * s, 0)),
              box((0.15, 0.2, 0.3), (0.14 * s, 0.02, 0.14), BROWND, 0.03)]
    m.append(box((0.07, 0.6, 0.07), (0, -0.45, 0.55), BROWN, rot=(0.9, 0, 0)))
    return m + extra_head
b = monkey([box((0.5, 0.5, 0.14), (0, 0, 1.36), CAP, 0.03), box((0.3, 0.22, 0.04), (0, 0.32, 1.3), CAP)], False)
helper(2, b, (0.32, 0.05, 0.75), [box((0.12, 0.12, 0.3), (0.32, 0.05, 0.62), BROWN, 0.02)] + axe((0.32, 0.08, 0.5)))
# 3 Zug-Ochse (Update 106, ersetzt den Elefanten): kantiger Ochse auf zwei Beinen, Hoerner, Kuhglocke, Axt
OX = mat("OchseFell", (0.55, 0.34, 0.18)); OXD = mat("OchseDunkel", (0.32, 0.19, 0.1)); HORN = mat("Horn", (0.93, 0.88, 0.72))
SNOUT = mat("Schnauze", (0.86, 0.66, 0.55)); BRASS = mat("Messing", (0.9, 0.7, 0.25), 0.8, 0.35); BLAZE = mat("Blesse", (0.96, 0.94, 0.88))
b = [box((0.26, 0.3, 0.62), (-0.24, 0, 0.31), OXD, 0.04), box((0.26, 0.3, 0.62), (0.24, 0, 0.31), OXD, 0.04),
     box((0.3, 0.34, 0.1), (-0.24, 0.02, 0.05), BLACK, 0.02), box((0.3, 0.34, 0.1), (0.24, 0.02, 0.05), BLACK, 0.02),
     box((0.92, 0.72, 0.8), (0, 0, 1.0), OX, 0.08, taper=(1.12, 1.05)), box((0.6, 0.12, 0.5), (0, 0.33, 0.95), SNOUT, 0.04),
     box((0.6, 0.55, 0.5), (0, 0.28, 1.65), OX, 0.06), box((0.22, 0.04, 0.2), (0, 0.565, 1.84), BLAZE),
     box((0.46, 0.2, 0.26), (0, 0.62, 1.52), SNOUT, 0.04), box((0.06, 0.03, 0.05), (-0.1, 0.725, 1.58), BLACK), box((0.06, 0.03, 0.05), (0.1, 0.725, 1.58), BLACK),
     cyl(0.07, 0.03, (0, 0.73, 1.5), BRASS, 8, rot=(math.pi / 2, 0, 0)),
     box((0.64, 0.6, 0.08), (0, 0.06, 1.38), mat("Halfter", (0.6, 0.18, 0.12)), 0.02), box((0.18, 0.12, 0.2), (0, 0.4, 1.24), BRASS, 0.03, taper=(1.4, 1.2))] + eyes(0.17, 0.56, 1.76, 0.065)
for s in (-1, 1):
    b += [box((0.22, 0.12, 0.1), (0.4 * s, 0.25, 1.86), HORN, 0.02), box((0.09, 0.09, 0.24), (0.52 * s, 0.25, 1.98), HORN, 0.02, taper=(0.5, 0.5)),
          box((0.18, 0.06, 0.12), (0.36 * s, 0.2, 1.7), OXD, 0.02, rot=(0, 0.3 * s, 0))]
b.append(box((0.2, 0.22, 0.45), (-0.55, 0.05, 1.0), OX, 0.03))  # linker Arm fest, rechter ist der Axt-Arm
b.append(box((0.08, 0.5, 0.08), (0, -0.4, 0.75), OXD, rot=(0.5, 0, 0)))
helper(3, b, (0.55, 0.1, 1.2), [box((0.2, 0.22, 0.42), (0.55, 0.1, 1.02), OX, 0.03), box((0.22, 0.24, 0.1), (0.55, 0.1, 0.8), BLACK, 0.02)] + axe((0.55, 0.15, 0.78), 0.8, 1.3))
# 4 Waschbaer-Bande (Update 106, ersetzt den Saege-Roboter): drei Waschbaeren aufeinander, der oberste hat die Saege
RG = mat("WaschbaerGrau", (0.52, 0.52, 0.55)); RD = mat("WaschbaerDunkel", (0.16, 0.16, 0.18)); RW = mat("WaschbaerWeiss", (0.92, 0.92, 0.9))
def waschbaer(z, x, sc, tilt):
    def B(size, loc, m, bev=0.02, rot=(0, 0, 0), taper=None):
        return box(tuple(v * sc for v in size), (x + loc[0] * sc, loc[1] * sc, z + loc[2] * sc), m, bev * sc, rot=(rot[0], rot[1] + tilt, rot[2]), taper=taper)
    p = [B((0.12, 0.14, 0.2), (-0.1, 0, 0.1), RD), B((0.12, 0.14, 0.2), (0.1, 0, 0.1), RD),
         B((0.38, 0.3, 0.34), (0, 0, 0.36), RG, 0.03, taper=(0.8, 0.85)), B((0.22, 0.06, 0.2), (0, 0.15, 0.34), RW),
         B((0.36, 0.3, 0.26), (0, 0.02, 0.66), RG, 0.03), B((0.38, 0.05, 0.09), (0, 0.17, 0.69), RD),
         B((0.18, 0.12, 0.1), (0, 0.2, 0.6), RW, 0.02), B((0.07, 0.04, 0.05), (0, 0.265, 0.625), BLACK),
         B((0.1, 0.06, 0.1), (-0.13, 0.02, 0.82), RD, 0.01, taper=(0.4, 0.6)), B((0.1, 0.06, 0.1), (0.13, 0.02, 0.82), RD, 0.01, taper=(0.4, 0.6)),
         B((0.12, 0.12, 0.3), (-0.22, 0.04, 0.38), RG, 0.02, rot=(0, -0.5, 0))]
    for i in range(4):  # geringelter Schwanz haengt hinten runter
        p.append(B((0.12, 0.12, 0.1), (0.05, -0.2 - i * 0.02, 0.36 - i * 0.1), RD if i % 2 else RG, 0.01))
    for s in (-1, 1):
        p += [B((0.072, 0.03, 0.054), (0.065 * s, 0.195, 0.69), WHITE), B((0.036, 0.03, 0.03), (0.065 * s, 0.205, 0.69), BLACK)]
    return p
b = waschbaer(0.0, 0.0, 0.85, 0.0) + waschbaer(0.62, 0.05, 0.78, 0.08) + waschbaer(1.19, -0.03, 0.72, -0.1)
for z, sc in ((0.0, 0.85), (0.62, 0.78)):  # untere halten die oberen an den Fuessen fest
    b.append(box((0.1 * sc, 0.1 * sc, 0.26 * sc), (0.2 * sc, 0.06, z + 0.55 * sc), RG, 0.02, rot=(0, 0.6, 0)))
b.append(box((0.5, 0.05, 0.05), (0.05, 0.12, 0.7), mat("BandeTuch", (0.75, 0.15, 0.12))))
helper(4, b, (0.2, 0.03, 1.48), [box((0.09, 0.09, 0.22), (0.2, 0.03, 1.38), RG, 0.02), box((0.05, 0.05, 0.14), (0.2, 0.05, 1.25), WOOD),
                                 box((0.03, 0.44, 0.12), (0.2, 0.25, 1.2), STEEL), prism([(0.03, 1.13), (0.47, 1.13), (0.47, 1.16), (0.03, 1.16)], 0.02, (0.2, 0, 0), METD)])
# 5 Specht-Trupp: grosser Specht mit roter Haube
b = [ico(0.32, (0, 0, 0.55), mat("PeckerBlack", (0.15, 0.15, 0.18)), 1, (1, 1, 1.3)), box((0.3, 0.1, 0.4), (0, 0.24, 0.55), WHITE, 0.04),
     ico(0.24, (0, 0.05, 1.0), mat("PeckerBlack", (0.15, 0.15, 0.18)), 1), box((0.2, 0.36, 0.14), (0, -0.02, 1.22), RED, 0.03, taper=(0.5, 0.8)),
     box((0.16, 0.22, 0.4), (0, -0.35, 0.3), mat("PeckerBlack", (0.15, 0.15, 0.18)), rot=(0.7, 0, 0))] + eyes(0.11, 0.2, 1.05, 0.05)
for s in (-1, 1):
    b.append(box((0.06, 0.25, 0.04), (0.08 * s, 0.05, 0.03), mat("Feet", (0.9, 0.6, 0.2))))
helper(5, b, (0, 0.2, 0.95), [box((0.08, 0.3, 0.08), (0, 0.38, 0.95), mat("Beak", (0.95, 0.75, 0.25)), taper=(0.5, 0.5))])
# 6 Holz-Golem: kantiger Baumriese mit Moos und Glutaugen
b = [box((0.4, 0.45, 0.7), (-0.3, 0, 0.35), BARK, 0.05), box((0.4, 0.45, 0.7), (0.3, 0, 0.35), BARK, 0.05),
     box((1.1, 0.8, 0.9), (0, 0, 1.15), BARK, 0.1, 2, taper=(1.15, 1.1)), box((0.7, 0.6, 0.55), (0, 0.05, 1.85), BARK, 0.08),
     box((1.2, 0.85, 0.15), (0, 0, 1.62), MOSS, 0.04), box((0.75, 0.65, 0.15), (0, 0.05, 2.15), MOSS, 0.04),
     ico(0.25, (0.25, -0.05, 2.3), MOSS, 1), box((0.14, 0.05, 0.08), (-0.15, 0.36, 1.9), EMB), box((0.14, 0.05, 0.08), (0.15, 0.36, 1.9), EMB)]
helper(6, b, (0.7, 0, 1.4), [box((0.32, 0.32, 0.7), (0.7, 0, 1.1), BARK, 0.04), box((0.4, 0.4, 0.3), (0.7, 0.1, 0.7), BARK, 0.05)])
# 7 Drohnen-Schwarm: schwebende Drohne mit Kreissaege
b = [box((0.5, 0.5, 0.18), (0, 0, 1.2), MET, 0.04), box((0.25, 0.05, 0.1), (0, 0.25, 1.2), CY)]
for sx in (-1, 1):
    for sy in (-1, 1):
        b += [box((0.5, 0.06, 0.05), (0.25 * sx, 0.25 * sy, 1.25), METD, rot=(0, 0, math.pi / 4 * sx * sy)),
              cyl(0.18, 0.02, (0.42 * sx, 0.42 * sy, 1.32), mat("Rotor", (0.2, 0.2, 0.22)), 8), cyl(0.03, 0.08, (0.42 * sx, 0.42 * sy, 1.28), METD, 6)]
helper(7, b, (0, 0, 1.05), [box((0.06, 0.06, 0.25), (0, 0, 0.95), METD), cyl(0.2, 0.03, (0, 0.15, 0.82), STEEL, 14, rot=(0, math.pi / 2, 0))])

# Update 106: Laune-Gesichter (Adrian: "Laune im Gesicht zeigen, nicht als Text"). Pro Helfer-Art vier Ausdruecke:
# "Gesicht<k>_froh/_ok/_muede/_grummel" (Mund + Lider/Brauen), Ursprung wie der Koerper.
MUND = mat("Mund", (0.35, 0.1, 0.08)); BRAUE = mat("Braue", (0.12, 0.08, 0.05)); SOOT = mat("Soot", (0.12, 0.1, 0.1))
# je Gesicht: (Augen-x, Augen-Vorderseite y, Augen-z, Augen-Breite, Augen-Hoehe, Mund y, Mund z, Mund-Breite, Lid-Material, Mund-Material)
def fe(x, y, z, r, my, mz, mw, lid, mm=MUND):
    return (x, y + r * 0.3, z, r * 1.6, r * 1.8, my, mz, mw, lid, mm)
FACES = {0: [fe(0.08, 0.18, 0.98, 0.05, 0.195, 0.905, 0.12, SKIN)],
         1: [fe(0.1, 0.4, 0.92, 0.055, 0.465, 0.77, 0.24, BROWN)],
         2: [fe(0.09, 0.3, 1.1, 0.06, 0.315, 0.95, 0.16, FACE)],
         3: [fe(0.17, 0.56, 1.76, 0.065, 0.725, 1.44, 0.26, OX)],
         4: [fe(0.065 * sc, 0.195 * sc, z + 0.69 * sc, 0.045 * sc, 0.265 * sc, z + 0.585 * sc, 0.12 * sc, RD) for z, sc in ((0.0, 0.85), (0.62, 0.78), (1.19, 0.72))],
         5: [(0.11, 0.2 + 0.015, 1.05, 0.08, 0.09, None, 0, 0, mat("PeckerBlack", (0.15, 0.15, 0.18)), MUND)],
         6: [(0.15, 0.385, 1.9, 0.14, 0.05, 0.37, 1.72, 0.3, BARK, SOOT)]}
def gesicht(k, mood):
    o = []
    for (ex, ey, ez, ew, eh, my, mz, mw, lid, mm) in FACES[k]:
        t = max(0.018, mw * 0.16)
        if my is not None:
            if mood == "froh":
                o += [box((mw * 0.6, 0.03, t), (0, my, mz), mm), box((mw * 0.22, 0.03, t), (-mw * 0.38, my, mz + t * 0.8), mm), box((mw * 0.22, 0.03, t), (mw * 0.38, my, mz + t * 0.8), mm)]
            elif mood == "ok":
                o.append(box((mw * 0.55, 0.03, t), (0, my, mz), mm))
            elif mood == "muede":
                o.append(box((mw * 0.3, 0.03, t * 1.3), (0, my, mz - t * 0.2), mm))
            else:
                o += [box((mw * 0.6, 0.03, t), (0, my, mz + t * 0.4), mm), box((mw * 0.22, 0.03, t), (-mw * 0.38, my, mz - t * 0.4), mm), box((mw * 0.22, 0.03, t), (mw * 0.38, my, mz - t * 0.4), mm)]
        for s in (-1, 1):
            if mood == "muede":  # halb zu
                o.append(box((ew * 1.15, 0.03, eh * 0.6), (ex * s, ey + 0.012, ez + eh * 0.25), lid))
            elif mood == "grummel":  # schraege Brauen
                o.append(box((ew * 1.2, 0.03, max(0.02, eh * 0.3)), (ex * s, ey + 0.015, ez + eh * 0.75), BRAUE, rot=(0, -0.45 * s, 0)))
            elif mood == "ok" and my is None:  # ohne Mund: gerade Brauen
                o.append(box((ew * 1.0, 0.03, max(0.016, eh * 0.22)), (ex * s, ey + 0.012, ez + eh * 0.8), BRAUE))
            elif mood == "froh":  # hochgezogene Brauen
                o.append(box((ew * 0.9, 0.03, max(0.016, eh * 0.22)), (ex * s, ey + 0.012, ez + eh * 0.95), BRAUE))
    return o
for k in FACES:
    for mood in ("froh", "ok", "muede", "grummel"):
        g = gesicht(k, mood)
        if g:
            parts["Gesicht%d_%s" % (k, mood)] = join(g, "Gesicht%d_%s" % (k, mood))

# Dieb-Affe (Gegner) mit Banditenmaske
parts["DiebAffe"] = join(monkey([box((0.6, 0.06, 0.1), (0, 0.32, 1.13), MASK), box((0.1, 0.3, 0.06), (-0.3, 0.15, 1.13), MASK),
                                 box((0.1, 0.3, 0.06), (0.3, 0.15, 1.13), MASK), box((0.16, 0.28, 0.06), (0.36, -0.15, 1.15), MASK)]), "DiebAffe")
export(os.path.join(D, "..", "models", "helfer.glb"))
for k in range(8):
    render_icon(os.path.join(D, "..", "icons", "helfer%d.png" % k), [parts["Helfer%d" % k], parts["Arm%d" % k]] + ([parts["Gesicht%d_froh" % k]] if "Gesicht%d_froh" % k in parts else []), 128, cam_dir=(0.8, 1.6, 0.6))
render_icon(os.path.join(D, "..", "icons", "affe.png"), [parts["DiebAffe"]], 128, cam_dir=(0.8, 1.6, 0.6))
print("OK")
