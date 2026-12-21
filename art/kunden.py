# Update 90 (Adrian: "wo sind die ganzen Stammkunden"): die sechs Stammkunden der Schreinerei als Figuren,
# die mit ihrem Auftrag ins Camp kommen. Gleicher Stil wie Berta (art/dorf.py). Blender: z oben, Gesicht +Y.
# -> models/kunden.glb: Kunde0..Kunde5 (Reihenfolge wie main.KUNDEN)
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
from figur_kit import *
SKIN = pm("Skin"); RED = mat("Rot", (0.85, 0.2, 0.15))
WHITE = pm("HairWeiss"); GREY = pm("HairGrau"); BLACK = mat("SchwarzStoff", (0.12, 0.11, 0.13))
GOLD = mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3); BROWN = mat("LederBraun", (0.45, 0.28, 0.15)); WD = mat("StielHolz", (0.58, 0.37, 0.2))
GLAS = mat("Brillenglas", (0.75, 0.9, 1.0), 0.2, 0.1); RAND = mat("BrillenMetall", (0.3, 0.28, 0.26), 0.7, 0.4)


def person(hemd, hose, haut=SKIN, g=0.92, breit=1.0, rock=None, bauch=0.0, lang=True, **kopfarg):
    """Figuren-Baukasten: Stammkunde auf dem Figuren-Baukasten (art/figur_kit.py), gleiche Köpfe/Hände wie der Spieler."""
    f = Figur(g, breit)
    beine(f, hose, kurz=haut if rock else None)
    rumpf(f, hemd, hose, rock=rock, bauch=bauch)
    arme(f, hemd, haut, lang=lang)
    kopf(f, haut, **kopfarg)
    return f


out = []
# 0 Oma Erna: rosa Strickjacke, weisser Dutt, Gehstock, Brille, Umschlagtuch
SHAWL = mat("Strick", (0.9, 0.6, 0.7)); TUCH = mat("Tuch", (0.7, 0.4, 0.55)); ROCK = mat("RockStoff", (0.55, 0.35, 0.5))
f = person(SHAWL, ROCK, rock=ROCK, g=0.84, breit=0.85, haar=WHITE, haarstil="dutt", blick="freundlich", brauen=GREY)
f.add("Head", *brille(GLAS, RAND))
f.add("Torso", box((0.66, 0.46, 0.14), (0, 0.0, 1.17), TUCH, 0.05), keil((0.3, 0.06, 0.3), (0, 0.22, 1.02), TUCH, (0.2, 1.0)),
      cyl(0.03, 0.95, (0.46, 0.14, 0.47), WD, 6), box((0.18, 0.05, 0.05), (0.42, 0.14, 0.95), WD, 0.01))
out.append(f.fertig(einzeln="Kunde0"))
# 1 Kapitaen Krumm: blauer Mantel mit Goldknoepfen, Muetze mit Schirm, grauer Kurzbart, Pfeife
COAT = mat("KapitaenStoff", (0.2, 0.3, 0.6))
f = person(COAT, BLACK, g=0.94, breit=1.1, bauch=0.6, haar=GREY, haarstil="glatze", bart=GREY, bartstil="kurz", blick="gerade")
f.add("Head", cyl(0.26, 0.12, (0, 0, H + 0.27), COAT, 12), cyl(0.27, 0.04, (0, 0, H + 0.21), BLACK, 12),
      box((0.36, 0.14, 0.03), (0, 0.24, H + 0.21), BLACK, 0.01, rot=(-0.2, 0, 0)), box((0.12, 0.03, 0.06), (0, 0.27, H + 0.28), GOLD),
      box((0.04, 0.16, 0.04), (0.08, 0.3, H - 0.12), BROWN), box((0.07, 0.07, 0.09), (0.08, 0.38, H - 0.08), BROWN))
for k in range(3):
    f.add("Torso", box((0.04, 0.03, 0.04), (0, 0.33, 1.06 - k * 0.15), GOLD, 0.008))
out.append(f.fertig(einzeln="Kunde1"))
# 2 Baron von Ast: Zylinder, Monokel, goldene Weste, Zwirbel-Schnauzer, Frack
TAIL = mat("Frack", (0.15, 0.12, 0.2)); VEST = mat("Weste", (0.8, 0.62, 0.2))
f = person(TAIL, BLACK, g=0.98, haar=pm("HairBraun"), haarstil="kurz", bart=pm("HairBraun"), bartstil="schnauzer", blick="gerade")
f.add("Torso", box((0.26, 0.05, 0.42), (0, 0.205, 0.95), VEST, 0.01), box((0.04, 0.03, 0.04), (0, 0.235, 1.0), GOLD), box((0.04, 0.03, 0.04), (0, 0.235, 0.88), GOLD))
f.add("Head", cyl(0.2, 0.4, (0, 0, H + 0.45), BLACK, 12), cyl(0.31, 0.03, (0, 0, H + 0.26), BLACK, 12), cyl(0.205, 0.06, (0, 0, H + 0.3), RED, 12),
      cyl(0.055, 0.015, (0.1, 0.235, H + 0.055), GLAS, 10, rot=(math.pi / 2, 0, 0)), box((0.01, 0.01, 0.22), (0.15, 0.235, H - 0.06), GOLD))
out.append(f.fertig(einzeln="Kunde2"))
# 3 Lehrerin Lotte: gruenes Kleid, roter Zopf, Brille, Buecherstapel im Arm
DRESS = mat("KleidStoffGruen", (0.4, 0.7, 0.35)); ROT = pm("HairRot")
f = person(DRESS, DRESS, rock=DRESS, g=0.88, breit=0.85, haar=ROT, haarstil="zopf", blick="freundlich")
f.add("Head", *brille(GLAS, RAND))
zeige(f.t["ArmL"], (-0.34, 0, 1.12), (-0.26, 0.42, 0.78))  # linker Arm trägt die Bücher vor dem Bauch
for k, c in enumerate([(0.8, 0.2, 0.2), (0.2, 0.4, 0.8), (0.9, 0.75, 0.2)]):
    f.add("Torso", box((0.3, 0.22, 0.07), (-0.16, 0.42, 0.86 + k * 0.075), mat("Buch%d" % k, c), 0.01, rot=(0, 0, 0.08 * k)))
out.append(f.fertig(einzeln="Kunde3"))
# 4 Zirkus Zappo: roter Direktorfrack, gestreifter Hut, Zwirbelbart, Stock
ZR = mat("ZirkusFrack", (0.9, 0.2, 0.18)); ZY = mat("ZirkusGold", (1.0, 0.82, 0.2))
f = person(ZR, mat("Weisshose", (0.95, 0.95, 0.92)), g=0.94, haar=pm("HairSchwarz"), haarstil="kurz", bart=pm("HairSchwarz"), bartstil="schnauzer", blick="hart")
for k in range(4):
    f.add("Head", cyl(0.19, 0.09, (0, 0, H + 0.3 + k * 0.09), ZR if k % 2 else ZY, 12))
f.add("Head", cyl(0.3, 0.03, (0, 0, H + 0.25), BLACK, 12))
f.add("Torso", cyl(0.025, 1.0, (0.46, 0.16, 0.55), BLACK, 6), ico(0.05, (0.46, 0.16, 1.07), ZY, 1))
for k in range(3):
    f.add("Torso", box((0.04, 0.03, 0.04), (0, 0.235, 1.06 - k * 0.15), ZY, 0.008))
out.append(f.fertig(einzeln="Kunde4"))
# 5 Schmied Bruno: breit, Lederschuerze, Glatze mit Vollbart, Hammer am Guertel
SHIRT = mat("Hemdgrau", (0.55, 0.55, 0.6)); APRON = mat("Lederschuerze", (0.4, 0.24, 0.12)); BART = pm("HairSchwarz", (0.3, 0.17, 0.08))
f = person(SHIRT, BROWN, haut=pm("SkinWarm"), g=0.97, breit=1.25, lang=False, haar=BART, haarstil="glatze", bart=BART, bartstil="voll", blick="hart")
f.add("Torso", box((0.5, 0.05, 0.8), (0, 0.235, 0.7), APRON, 0.02), box((0.06, 0.06, 0.36), (-0.36, 0.1, 0.45), WD),
      box((0.18, 0.1, 0.1), (-0.36, 0.1, 0.66), mat("Eisen", (0.4, 0.4, 0.44), 0.7, 0.4), 0.01))
out.append(f.fertig(einzeln="Kunde5"))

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
