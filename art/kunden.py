# Update 90 (Adrian: "wo sind die ganzen Stammkunden"): die sechs Stammkunden der Schreinerei als Figuren,
# die mit ihrem Auftrag ins Camp kommen. Gleicher Stil wie Berta (art/dorf.py). Blender: z oben, Gesicht +Y.
# -> models/kunden.glb: Kunde0..Kunde5 (Reihenfolge wie main.KUNDEN)
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
SKIN = mat("Haut", (0.85, 0.62, 0.45)); EYE = mat("Auge", (0.03, 0.03, 0.04)); RED = mat("Rot", (0.85, 0.2, 0.15))
WHITE = mat("Weisshaar", (0.92, 0.92, 0.9)); GREY = mat("Grau", (0.6, 0.6, 0.62)); BLACK = mat("Schwarz", (0.1, 0.1, 0.12))
GOLD = mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3); BROWN = mat("Braun", (0.45, 0.28, 0.15)); WD = mat("WoodMid", (0.58, 0.37, 0.2))
GLAS = mat("Brillenglas", (0.75, 0.9, 1.0), 0.2, 0.1)


def person(kleid, haar, hose=None, gross=1.0, breit=1.0):
    """Grundfigur wie Berta: Rumpf, Kopf, Augen, Mund, Arme, Beine. Gibt Teile-Liste zurueck."""
    hose = hose or kleid
    g, b = gross, breit
    p = [box((0.42 * b, 0.3 * b, 0.7 * g), (0, 0, 0.42 + 0.35 * g), kleid, 0.06, taper=(0.8, 0.85)),
         ico(0.2, (0, 0, 0.82 + 0.5 * g), SKIN, 2),
         ico(0.03, (-0.07, 0.18, 0.85 + 0.5 * g), EYE, 1), ico(0.03, (0.07, 0.18, 0.85 + 0.5 * g), EYE, 1),
         box((0.08, 0.02, 0.02), (0, 0.19, 0.76 + 0.5 * g), RED)]
    for s in (-1, 1):
        p += [box((0.12, 0.12, 0.45 * g), ((0.22 + 0.04 * b) * s, 0.03, 0.42 + 0.5 * g), kleid, 0.03, rot=(0.15, 0, 0.12 * s)),
              ico(0.06, ((0.25 + 0.05 * b) * s, 0.08, 0.18 + 0.5 * g), SKIN, 1),
              box((0.13, 0.16, 0.42), (0.1 * s, 0, 0.21), hose, 0.03), box((0.14, 0.22, 0.07), (0.1 * s, 0.04, 0.035), BLACK, 0.02)]
    if haar:
        p.append(ico(0.21, (0, -0.04, 0.9 + 0.5 * g), haar, 1, (1, 1, 0.8)))
    return p, 0.82 + 0.5 * g  # Kopfhoehe


out = []
# 0 Oma Erna: rosa Strickjacke, weisser Dutt, Gehstock, Brille
SHAWL = mat("Strick", (0.9, 0.6, 0.7))
p, hz = person(SHAWL, WHITE, gross=0.85)
p += [ico(0.1, (0, -0.16, hz + 0.13), WHITE, 1), box((0.5, 0.32, 0.1), (0, 0, hz - 0.28), mat("Tuch", (0.7, 0.4, 0.55)), 0.04),
      cyl(0.025, 0.85, (0.32, 0.12, 0.42), WD, 6), box((0.16, 0.04, 0.04), (0.26, 0.12, 0.86), WD)]
for s in (-1, 1):
    p.append(cyl(0.045, 0.02, (0.07 * s, 0.2, hz + 0.03), GLAS, 10, rot=(math.pi / 2, 0, 0)))
out.append(join(p, "Kunde0"))
# 1 Kapitaen Krumm: blauer Mantel mit Goldknoepfen, Muetze, grauer Bart, Pfeife
COAT = mat("Kapitaensblau", (0.2, 0.3, 0.6))
p, hz = person(COAT, None, BLACK, gross=1.05, breit=1.15)
p += [cyl(0.21, 0.12, (0, 0, hz + 0.17), COAT, 12), cyl(0.23, 0.04, (0, 0.04, hz + 0.12), BLACK, 12),
      box((0.12, 0.04, 0.06), (0, 0.2, hz + 0.19), GOLD), ico(0.16, (0, 0.1, hz - 0.12), GREY, 1, (1.1, 0.8, 0.9)),
      box((0.04, 0.16, 0.04), (0.08, 0.28, hz - 0.08), BROWN), box((0.07, 0.07, 0.08), (0.08, 0.36, hz - 0.04), BROWN)]
for k in range(3):
    p.append(ico(0.025, (0, 0.17, 0.95 - k * 0.15), GOLD, 1))
out.append(join(p, "Kunde1"))
# 2 Baron von Ast: Zylinder, Monokel, goldene Weste, Schnurrbart
TAIL = mat("Frack", (0.15, 0.12, 0.2)); VEST = mat("Weste", (0.8, 0.62, 0.2))
p, hz = person(TAIL, BROWN, BLACK, gross=1.1)
p += [box((0.26, 0.05, 0.4), (0, 0.15, 0.95), VEST), cyl(0.15, 0.32, (0, 0, hz + 0.33), BLACK, 12), cyl(0.24, 0.03, (0, 0, hz + 0.17), BLACK, 12),
      cyl(0.155, 0.05, (0, 0, hz + 0.22), RED, 12), cyl(0.05, 0.015, (0.07, 0.2, hz + 0.03), GLAS, 10, rot=(math.pi / 2, 0, 0)),
      box((0.18, 0.03, 0.03), (0, 0.2, hz - 0.03), BROWN, rot=(0, 0.15, 0))]
out.append(join(p, "Kunde2"))
# 3 Lehrerin Lotte: gruenes Kleid, Zopf, Brille, Buecherstapel im Arm
DRESS = mat("LotteGruen", (0.4, 0.7, 0.35))
p, hz = person(DRESS, mat("Rothaar", (0.75, 0.35, 0.15)), gross=1.0)
p += [ico(0.07, (0, -0.2, hz - 0.1), mat("Rothaar", (0.75, 0.35, 0.15)), 1, (1, 1, 2.2))]
for s in (-1, 1):
    p.append(cyl(0.05, 0.02, (0.07 * s, 0.2, hz + 0.03), GLAS, 10, rot=(math.pi / 2, 0, 0)))
for k, c in enumerate([(0.8, 0.2, 0.2), (0.2, 0.4, 0.8), (0.9, 0.75, 0.2)]):
    p.append(box((0.26, 0.2, 0.06), (-0.2, 0.2, 0.75 + k * 0.065), mat("Buch%d" % k, c), 0.01, rot=(0, 0, 0.1 * k)))
out.append(join(p, "Kunde3"))
# 4 Zirkus Zappo: roter Direktorfrack, gestreifter Hut, Zwirbelbart, Peitschenstock
ZR = mat("Zirkusrot", (0.9, 0.2, 0.18)); ZY = mat("Zirkusgelb", (1.0, 0.82, 0.2))
p, hz = person(ZR, BLACK, mat("Weisshose", (0.95, 0.95, 0.92)), gross=1.0)
for k in range(4):
    p.append(cyl(0.15, 0.08, (0, 0, hz + 0.2 + k * 0.08), ZR if k % 2 else ZY, 12))
p += [cyl(0.25, 0.03, (0, 0, hz + 0.16), BLACK, 12), box((0.24, 0.03, 0.03), (0, 0.2, hz - 0.03), BLACK, rot=(0, 0, 0.0)),
      cyl(0.02, 0.9, (0.33, 0.15, 0.75), BLACK, 6, rot=(0.3, 0, 0)), ico(0.04, (0.33, 0.28, 1.18), ZY, 1)]
for k in range(3):
    p.append(ico(0.03, (0, 0.17, 0.95 - k * 0.15), ZY, 1))
out.append(join(p, "Kunde4"))
# 5 Schmied Bruno: breit, Lederschuerze, Glatze mit Vollbart, Hammer am Guertel
SHIRT = mat("Hemdgrau", (0.55, 0.55, 0.6)); APRON = mat("Lederschuerze", (0.4, 0.24, 0.12))
p, hz = person(SHIRT, None, BROWN, gross=1.05, breit=1.35)
p += [box((0.42, 0.05, 0.75), (0, 0.17, 0.72), APRON, 0.03), ico(0.19, (0, 0.08, hz - 0.12), mat("Bart", (0.35, 0.2, 0.1)), 1, (1.1, 0.9, 1.0)),
      box((0.5, 0.32, 0.06), (0, 0, 0.62), BLACK), box((0.05, 0.05, 0.35), (-0.3, 0.12, 0.5), WD), box((0.16, 0.1, 0.09), (-0.3, 0.12, 0.7), GREY)]
out.append(join(p, "Kunde5"))

# ---- Moebel aus der Schreinerei, klein genug zum Tragen (Ursprung unten Mitte) und der Lieferkarren
WL = mat("WoodLight", (0.82, 0.64, 0.42)); WDD = mat("WoodDark", (0.36, 0.2, 0.11)); SACK = mat("Sack", (0.62, 0.5, 0.32))
COAL = mat("Kohle", (0.12, 0.11, 0.11)); PAPER = mat("Papier", (0.95, 0.9, 0.75)); CLOTH = mat("Stoff", (0.75, 0.3, 0.25))
def m_stuhl():
    r = [box((0.5, 0.5, 0.06), (0, 0, 0.45), WL, 0.01), box((0.5, 0.06, 0.5), (0, -0.22, 0.73), WL, 0.01)]
    for x in (-0.21, 0.21):
        for y in (-0.21, 0.21):
            r.append(box((0.06, 0.06, 0.45), (x, y, 0.22), WDD))
    return r
def m_tisch():
    r = [box((1.0, 0.7, 0.07), (0, 0, 0.72), WL, 0.01)]
    for x in (-0.42, 0.42):
        for y in (-0.28, 0.28):
            r.append(box((0.07, 0.07, 0.7), (x, y, 0.35), WDD))
    return r
MOE = {
    "stuhl": m_stuhl(),
    "tisch": m_tisch(),
    "kohle": [box((0.45, 0.35, 0.5), (0, 0, 0.25), SACK, 0.1), ico(0.08, (0.05, 0, 0.53), COAL, 1), ico(0.07, (-0.08, 0.04, 0.52), COAL, 1)],
    "karte": [cyl(0.07, 0.6, (0, 0, 0.07), PAPER, 10, rot=(0, math.pi / 2, 0)), box((0.04, 0.16, 0.16), (0.3, 0, 0.07), CLOTH)],
    "schrank": [box((0.8, 0.45, 1.5), (0, 0, 0.75), WL, 0.02), box((0.02, 0.02, 1.3), (0, 0.23, 0.78), WDD), box((0.04, 0.03, 0.12), (0.08, 0.24, 0.8), mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3))],
    "pferd": [box((0.7, 0.22, 0.25), (0, 0, 0.5), WL, 0.05), box((0.22, 0.2, 0.32), (0.38, 0, 0.72), WL, 0.04), box((0.06, 0.2, 0.1), (0.3, 0, 0.8), CLOTH),
              prism([(-0.5, 0.0), (0.5, 0.0), (0.0, 0.1)], 0.06, (0, -0.16, 0.08), WDD, plane='XZ'), prism([(-0.5, 0.0), (0.5, 0.0), (0.0, 0.1)], 0.06, (0, 0.16, 0.08), WDD, plane='XZ'),
              box((0.06, 0.06, 0.3), (-0.25, -0.12, 0.25), WDD), box((0.06, 0.06, 0.3), (0.25, 0.12, 0.25), WDD), box((0.06, 0.06, 0.3), (0.25, -0.12, 0.25), WDD), box((0.06, 0.06, 0.3), (-0.25, 0.12, 0.25), WDD)],
    "boot": [box((1.2, 0.5, 0.25), (0, 0, 0.15), WL, 0.08, taper=(1.1, 1.1)), box((0.5, 0.45, 0.04), (0, 0, 0.29), WDD), cyl(0.03, 0.8, (0, 0, 0.6), WDD, 6), prism([(0, 0.3), (0, 0.9), (0.4, 0.35)], 0.02, (0.02, 0, 0), PAPER, plane='XZ')],
    "thron": [box((0.8, 0.7, 0.4), (0, 0, 0.2), WL, 0.03), box((0.8, 0.12, 1.3), (0, -0.3, 0.85), WL, 0.03), box((0.7, 0.6, 0.06), (0, 0, 0.43), CLOTH, 0.02),
              ico(0.08, (-0.3, -0.3, 1.55), mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3), 1), ico(0.08, (0.3, -0.3, 1.55), mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3), 1)],
    "holzkiste": [box((0.6, 0.5, 0.45), (0, 0, 0.23), WL, 0.02), box((0.62, 0.06, 0.06), (0, 0.25, 0.3), WDD), box((0.62, 0.06, 0.06), (0, -0.25, 0.3), WDD)],
    "leiter": [box((0.05, 0.05, 1.6), (-0.2, 0, 0.8), WDD), box((0.05, 0.05, 1.6), (0.2, 0, 0.8), WDD)] + [box((0.4, 0.04, 0.04), (0, 0, 0.2 + i * 0.3), WL) for i in range(5)],
    "fass": [cyl(0.28, 0.6, (0, 0, 0.3), WL, 12), cyl(0.29, 0.05, (0, 0, 0.12), WDD, 12), cyl(0.29, 0.05, (0, 0, 0.48), WDD, 12)],
    "glaterne": [box((0.25, 0.25, 0.35), (0, 0, 0.2), mat("Laternenlicht", (1, 0.8, 0.4), emit=(1, 0.65, 0.25)), 0.02), box((0.3, 0.3, 0.05), (0, 0, 0.4), WDD), cyl(0.02, 0.12, (0, 0, 0.48), WDD, 6)],
    "haengematte": [cyl(0.12, 1.0, (0, 0, 0.12), CLOTH, 10, rot=(0, math.pi / 2, 0)), cyl(0.02, 0.3, (0.55, 0, 0.12), SACK, 6, rot=(0, math.pi / 2, 0))],
}
for k, parts in MOE.items():
    out.append(join(parts, "M_" + k))
# Lieferkarren fuer Grossauftraege: Ladeflaeche 1.6 x 1.0 auf Hoehe 0.6, zwei Raeder, Deichsel nach +Y
c = [box((1.6, 1.1, 0.08), (0, 0, 0.6), WL, 0.02), box((1.6, 0.06, 0.3), (0, 0.53, 0.78), WDD), box((1.6, 0.06, 0.3), (0, -0.53, 0.78), WDD),
     box((0.06, 1.1, 0.3), (0.78, 0, 0.78), WDD), box((0.06, 1.1, 0.3), (-0.78, 0, 0.78), WDD), cyl(0.04, 1.4, (0, 0, 0.42), WDD, 6, rot=(math.pi / 2, 0, 0))]
for y in (-0.62, 0.62):
    c += [cyl(0.42, 0.08, (0, y, 0.42), WL, 12, rot=(math.pi / 2, 0, 0)), cyl(0.1, 0.1, (0, y, 0.42), WDD, 8, rot=(math.pi / 2, 0, 0))]
c += [box((0.06, 1.0, 0.06), (0.95, 0.25, 0.55), WDD, rot=(0, 0, 0)), box((0.06, 1.0, 0.06), (0.95, -0.25, 0.55), WDD)]
out.append(join(c, "Karren"))

export(os.path.join(M, "kunden.glb"), out)
print("ok")
