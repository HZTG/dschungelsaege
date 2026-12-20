# Update 100 "Talent-Baum" (Adrian 20:38: "der upgrade baum hat prioritaet", Frage 20 A "Echter Baum im Camp":
# an seinen Aesten wachsen die Faehigkeiten, der Baum wird mit jeder groesser). Neben dem Ur-Altar.
# Blender: z oben. Ast = Einheitslaenge 1 entlang +Z, wird in Godot zwischen zwei Knoten gestreckt. -> models/talentbaum.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(100)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
BARK = mat("Rinde", (0.33, 0.21, 0.12)); BARK2 = mat("RindeHell", (0.45, 0.3, 0.17)); MOSS = mat("Moos", (0.33, 0.5, 0.2))
LEAF = mat("Blatt", (0.3, 0.58, 0.22)); LEAF2 = mat("BlattHell", (0.45, 0.7, 0.28))
GOLD = mat("GoldFrucht", (1.0, 0.66, 0.08), 0.7, 0.3, emit=(0.18, 0.09, 0.0)); BUD = mat("Knospe", (0.42, 0.5, 0.24))
WD = mat("WoodDark", (0.36, 0.22, 0.11)); PAPER = mat("Papier", (0.93, 0.86, 0.68))
out = []

# ---- Stamm: knorrige Achteck-Stuecke, leicht versetzt, Wurzeln, Moos
s = []
segs = 7
for i in range(segs):
    t = i / segs
    r0 = 0.62 - 0.32 * t
    r1 = 0.62 - 0.32 * (i + 1) / segs
    off = (math.sin(i * 1.7) * 0.06, math.cos(i * 1.3) * 0.06)
    s.append(cyl(r0, 3.4 / segs + 0.04, (off[0], off[1], 3.4 * (i + 0.5) / segs), BARK if i % 2 else BARK2, 8, r2=r1,
                 rot=(0, 0, i * 0.4)))
for k in range(6):  # Wurzeln
    a = k * math.tau / 6 + 0.3
    s.append(box((1.1, 0.28, 0.34), (math.cos(a) * 0.75, math.sin(a) * 0.75, 0.12), BARK, 0.03,
                 rot=(0, -0.35, a), taper=(0.5, 0.7)))
for k in range(4):  # Rinden-Rillen
    a = k * math.tau / 4 + 0.7
    s.append(box((0.06, 0.12, 2.4), (math.cos(a) * 0.5, math.sin(a) * 0.5, 1.4), BARK2, 0.01, rot=(0, 0, a)))
s.append(ico(0.4, (0.3, -0.45, 0.35), MOSS, 1, (1.3, 0.6, 0.5)))
s.append(ico(0.3, (-0.4, 0.4, 0.2), MOSS, 1, (1.2, 0.7, 0.4)))
out.append(join(s, "TalentStamm"))

# ---- Ast: Einheitslaenge 1 entlang +Z, verjuengt, mit zwei Zweiglein
a = [cyl(0.17, 1.04, (0, 0, 0.5), BARK, 7, r2=0.11)]
a.append(cyl(0.04, 0.35, (0.1, 0, 0.55), BARK2, 5, rot=(0, 0.9, 0), r2=0.02))
a.append(cyl(0.035, 0.3, (-0.08, 0.04, 0.3), BARK2, 5, rot=(0.3, -0.8, 0), r2=0.015))
a.append(ico(0.12, (0.24, 0, 0.66), LEAF, 1, (1.2, 0.8, 0.8)))
out.append(join(a, "TalentAst"))

# ---- Knospe: noch nicht gelernt (geschlossen, gruen-braun, Kelchblaetter)
b = [ico(0.2, (0, 0, -0.22), BUD, 1, (0.85, 0.85, 1.25)), cyl(0.03, 0.12, (0, 0, -0.02), BARK, 6)]
for k in range(4):
    ang = k * math.tau / 4
    b.append(box((0.12, 0.04, 0.22), (math.cos(ang) * 0.13, math.sin(ang) * 0.13, -0.16), LEAF, 0.01,
                 rot=(0, 0.35, ang), taper=(0.3, 1)))
out.append(join(b, "TalentKnospe"))

# ---- Frucht: gelernt (goldene, facettierte Frucht mit Blattkappe), haengt vom Ursprung nach unten
f = [ico(0.27, (0, 0, -0.34), GOLD, 1, (1, 1, 1.1)), cyl(0.03, 0.12, (0, 0, -0.04), BARK, 6)]
for k in range(3):
    ang = k * math.tau / 3
    f.append(box((0.22, 0.05, 0.03), (math.cos(ang) * 0.11, math.sin(ang) * 0.11, -0.08), LEAF2, 0.01,
                 rot=(0, -0.3, ang), taper=(0.4, 1)))
out.append(join(f, "TalentFrucht"))

# ---- Krone: Blaetterbuesche um einen Knoten, waechst mit dem Baum
k = []
for i in range(7):
    ang = i * math.tau / 7
    rr = 0.55 if i % 2 else 0.35
    k.append(ico(random.uniform(0.38, 0.55), (math.cos(ang) * rr, math.sin(ang) * rr, random.uniform(0.1, 0.45)),
                 LEAF if i % 2 else LEAF2, 1, (1, 1, 0.75)))
k.append(ico(0.5, (0, 0, 0.6), LEAF2, 1, (1, 1, 0.7)))
out.append(join(k, "TalentKrone"))

# ---- Schild vor dem Baum (Blender +Y = Godot -Z zeigt zum Weg)
t = [box((0.14, 0.14, 1.2), (-0.7, 0, 0.6), WD, 0.01), box((0.14, 0.14, 1.2), (0.7, 0, 0.6), WD, 0.01),
     box((1.8, 0.1, 0.5), (0, 0.04, 1.05), BARK2, 0.02), box((1.6, 0.04, 0.38), (0, 0.1, 1.05), PAPER, 0.01)]
out.append(join(t, "TalentSchild"))

# ---- Update 102: Kristall-Büschel für die eigenen Upgrade-Bäume (Farbe setzt das Spiel), Spitze zeigt +Z (Godot +Y)
KR = mat("Kristall", (0.9, 0.95, 1.0), 0.1, 0.15)
c = [cyl(0.09, 0.3, (0, 0, 0.15), KR, 6, r2=0.0), cyl(0.09, 0.08, (0, 0, -0.04), KR, 6, r2=0.0, rot=(math.pi, 0, 0)),
     cyl(0.05, 0.18, (0.08, 0.02, 0.07), KR, 6, r2=0.0, rot=(0, 0.5, 0)), cyl(0.045, 0.15, (-0.06, -0.05, 0.06), KR, 6, r2=0.0, rot=(0.4, -0.45, 0))]
out.append(join(c, "TalentKristall"))

# ---- Update 105: geschliffener Upgrade-Juwel (Farbe setzt das Spiel) + goldene Fassung mit Krallen, Spitze +Z
J = [cyl(0.16, 0.16, (0, 0, 0.18), KR, 8),                      # Gürtel
     cyl(0.16, 0.16, (0, 0, 0.34), KR, 8, r2=0.07),              # Krone (Tafel oben)
     cyl(0.16, 0.2, (0, 0, 0.0), KR, 8, r2=0.0, rot=(math.pi, 0, 0))]  # Spitze unten
out.append(join(J, "UpgJuwel"))
GO = mat("GoldFassung", (0.95, 0.7, 0.2), 0.9, 0.3)
F = [cyl(0.19, 0.06, (0, 0, -0.02), GO, 12, r2=0.15)]
for i in range(4):
    a_ = i * math.pi / 2 + math.pi / 4
    F.append(box((0.04, 0.04, 0.22), (math.cos(a_) * 0.17, math.sin(a_) * 0.17, 0.1), GO, rot=(-math.sin(a_) * 0.35, math.cos(a_) * 0.35, 0)))
F.append(cyl(0.05, 0.2, (0, 0, -0.14), GO, 8))
out.append(join(F, "UpgFassung"))

export(os.path.join(M, "talentbaum.glb"), out)
print("OK talentbaum", [o.name for o in out])
