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
from mathutils import Euler, Vector
SKIN = pm("Skin"); RED = mat("Rot", (0.85, 0.2, 0.15))
WHITE = pm("HairWeiss"); GREY = pm("HairGrau"); BLACK = mat("SchwarzStoff", (0.12, 0.11, 0.13))
GOLD = mat("Messing", (0.9, 0.7, 0.25), 0.9, 0.3); BROWN = mat("LederBraun", (0.45, 0.28, 0.15)); WD = mat("StielHolz", (0.58, 0.37, 0.2))
GLAS = mat("Brillenglas", (0.75, 0.9, 1.0), 0.2, 0.1); RAND = mat("BrillenMetall", (0.3, 0.28, 0.26), 0.7, 0.4)


def person(hemd, hose, haut=SKIN, g=0.92, rock=None, art="lang", form=None, **kopfarg):
    """Stammkunde auf dem Figuren-Baukasten (art/figur_kit.py): gleiche Köpfe und Hände wie der Spieler, eigene Statur."""
    f = Figur(g, **(form or {}))
    beine(f, hose, kurz=haut if rock else None)
    rumpf(f, hemd, hose, rock=rock)
    arme(f, hemd, haut, art)
    kopf(f, haut, **kopfarg)
    return f


def beugen(f, winkel, kopf_hoch):
    """Alte Leute: Oberkörper nach vorn gebeugt (um die Hüfte), Kopf wieder hoch."""
    oben = f.t["Torso"] + f.t["ArmL"] + f.t["ArmR"] + f.t["Head"]
    drehe(oben, (0, 0, 0.55), (-winkel, 0, 0))
    hals = Euler((-winkel, 0, 0)).to_matrix() @ Vector((0, 0, H - 0.55)) + Vector((0, 0, 0.55))
    drehe(f.t["Head"], hals, (kopf_hoch, 0, 0))


def nach_beugen(p, winkel):
    return Euler((-winkel, 0, 0)).to_matrix() @ (Vector(p) - Vector((0, 0, 0.55))) + Vector((0, 0, 0.55))


out = []
# 0 Oma Erna: klein und gebeugt, rosa Strickjacke, Umschlagtuch, weisser Dutt, Brille, Gehstock, liebes Lächeln
SHAWL = mat("Strick", (0.9, 0.6, 0.7)); TUCH = mat("Tuch", (0.7, 0.4, 0.55)); ROCK = mat("RockStoff", (0.55, 0.35, 0.5))
f = person(SHAWL, ROCK, rock=ROCK, g=0.8, form=dict(schulter=0.25, brust=0.27, taille=0.26, huefte=0.29, busen=0.03, ruecken=0.05, arm=0.85, bein=0.85),
           haar=WHITE, haarstil="dutt", blick="freundlich", mund="laecheln", brauen=GREY, frau=True, wangen=True, alt=True, kinn=0.85)
f.add("Head", *brille(GLAS, RAND, f.kopf_obj))
f.add("Torso", schale(f, TUCH, 1.02, 1.3, 0.03, n=10), schale(f, TUCH, 0.85, 1.05, 0.025, bogen=VORN, n=6))
beugen(f, 0.3, 0.25)
hd = nach_beugen((0.36, 0.06, 0.6), 0.3)
f.lang = 0.16  # Frau Moos hatte zu kurze Beine
f.add("Torso", loft_pfad([(Vector((hd.x, hd.y + 0.02, -f.lang)), 0.025, 0.025), (Vector((hd.x, hd.y + 0.01, hd.z + 0.05)), 0.025, 0.025)], WD, 6),
      box((0.06, 0.18, 0.05), (hd.x, hd.y - 0.04, hd.z + 0.07), WD, 0.01))
out.append(f.fertig(einzeln="Kunde0"))
# 1 Kapitaen Krumm: dicker Bauch, blauer Mantel mit Goldknöpfen, Mütze mit Schirm, grauer Kurzbart, Pfeife, verschmitzt
COAT = mat("KapitaenStoff", (0.2, 0.3, 0.6))
f = person(COAT, BLACK, g=0.95, form=dict(schulter=0.32, brust=0.33, taille=0.34, huefte=0.31, bauch=0.12, arm=1.05),
           haar=GREY, haarstil="glatze", bart=GREY, bartstil="kurz", blick="schlau", mund="keiner", nase=1.25, wangen=True)
f.add("Head", loft_z([(H + 0.15, 0.25, 0.25, 0.25, -0.01), (H + 0.27, 0.27, 0.27, 0.27, -0.02), (H + 0.33, 0.25, 0.25, 0.25, -0.02)], COAT, 12),
      loft_z([(H + 0.13, 0.252, 0.25, 0.252, -0.01), (H + 0.17, 0.252, 0.25, 0.252, -0.01)], BLACK, 12),
      huelle([Vector((a * 0.16, 0.2, H + 0.15)) for a in (-1, 1)] + [Vector((a * 0.14, 0.36, H + 0.12)) for a in (-1, 1)]
             + [Vector((a * 0.16, 0.2, H + 0.17)) for a in (-1, 1)], BLACK),
      box((0.12, 0.03, 0.06), (0, 0.27, H + 0.26), GOLD),
      loft_pfad([(Vector((0.08, 0.22, H - 0.13)), 0.015, 0.015), (Vector((0.1, 0.36, H - 0.15)), 0.015, 0.015)], BROWN, 5),
      loft_z([(H - 0.16, 0.035, 0.035, 0.035, 0.38), (H - 0.06, 0.04, 0.04, 0.04, 0.38)], BROWN, 6, x=0.1))
f.add("Torso", *knoepfe(f, GOLD, (0.72, 0.86, 1.0, 1.12), x=-0.08), *knoepfe(f, GOLD, (0.72, 0.86, 1.0, 1.12), x=0.08))
f.lang = 0.15  # Kapitän Kork hatte zu kurze Beine
out.append(f.fertig(einzeln="Kunde1"))
# 2 Baron von Ast: groß und dünn, Frack, goldene Weste, Zylinder, Monokel, Zwirbelbart, stolz
TAIL = mat("Frack", (0.15, 0.12, 0.2)); VEST = mat("Weste", (0.8, 0.62, 0.2))
f = person(TAIL, BLACK, g=1.06, form=dict(schulter=0.27, brust=0.27, taille=0.21, huefte=0.22, tief=0.85, arm=0.8, bein=0.8),
           haar=pm("HairBraun"), haarstil="seitenscheitel", bart=pm("HairBraun"), bartstil="zwirbel", blick="stolz", mund="stolz", kinn=1.1, breit=0.92, nase=1.2)
f.add("Torso", schale(f, VEST, 0.66, 1.14, 0.008, bogen=(0.9, math.pi - 0.9), n=4), *knoepfe(f, GOLD, (0.76, 0.86, 0.96)))
f.add("Torso", loft_z([(0.6, 0.2, 0.05, 0.21, 0.0), (0.4, 0.16, 0.03, 0.17, -0.02)][::-1], TAIL, 8))   # Frackschöße hinten
f.add("Head", *hut(0.3, 0.19, 0.42, BLACK, band=RED, oben=1.05, n=12),
      auf(f.kopf_obj, 0.093, H + 0.055, (0.085, 0.022, 0.085), GLAS, tiefe=-0.014), box((0.006, 0.006, 0.22), (0.14, 0.24, H - 0.06), GOLD))
out.append(f.fertig(einzeln="Kunde2"))
# 3 Lehrerin Lotte: jung und schlank, grünes Kleid, roter Zopf, Brille, Bücher im Arm, freundlich
DRESS = mat("KleidStoffGruen", (0.4, 0.7, 0.35)); ROT = pm("HairRot")
f = person(DRESS, DRESS, rock=DRESS, g=0.9, form=dict(schulter=0.25, brust=0.26, taille=0.19, huefte=0.26, busen=0.04, tief=0.9, arm=0.78, bein=0.8),
           haar=ROT, haarstil="zopf", blick="freundlich", mund="laecheln", frau=True, kinn=0.8, jung=1.0, breit=0.93, nase=0.75, wangen=True)
f.add("Head", *brille(GLAS, RAND, f.kopf_obj, 0.93))
zeige(f.t["ArmL"], f.schulter(-1), (-0.22, 0.42, 0.78))  # linker Arm trägt die Bücher vor dem Bauch
for k, c in enumerate([(0.8, 0.2, 0.2), (0.2, 0.4, 0.8), (0.9, 0.75, 0.2)]):
    f.add("Torso", box((0.28, 0.2, 0.065), (-0.12, 0.38, 0.84 + k * 0.068), mat("Buch%d" % k, c), 0.01, rot=(0, 0, 0.08 * k)))
out.append(f.fertig(einzeln="Kunde3"))
# 4 Zirkus Zappo: schlaksig, roter Direktorfrack, gestreifter Hut, Zwirbelbart, Stock, verschlagenes Grinsen
ZR = mat("ZirkusFrack", (0.9, 0.2, 0.18)); ZY = mat("ZirkusGold", (1.0, 0.82, 0.2))
f = person(ZR, mat("Weisshose", (0.95, 0.95, 0.92)), g=0.98, form=dict(schulter=0.28, brust=0.28, taille=0.22, huefte=0.23, tief=0.85, arm=0.72, bein=0.72),
           haar=pm("HairSchwarz"), haarstil="kurz", bart=pm("HairSchwarz"), bartstil="zwirbel", blick="schlau", mund="schief", kinn=1.2, breit=0.9, nase=1.3)
for k in range(4):
    r0 = 0.17 + 0.008 * k
    f.add("Head", loft_z([(H + 0.2 + k * 0.08, r0, r0, r0, 0.0), (H + 0.28 + k * 0.08, r0 + 0.008, r0 + 0.008, r0 + 0.008, 0.0)], ZR if k % 2 else ZY, 12))
f.add("Head", loft_z([(H + 0.19, 0.29, 0.29, 0.29, 0.0), (H + 0.215, 0.28, 0.28, 0.28, 0.0)], BLACK, 12))
f.add("Torso", loft_pfad([(Vector((0.42, 0.14, 0.0)), 0.02, 0.02), (Vector((0.42, 0.12, 1.02)), 0.02, 0.02)], BLACK, 6), kugel((0.42, 0.12, 1.06), 0.045, ZY),
      *knoepfe(f, ZY, (0.78, 0.92, 1.06)))
f.add("Torso", loft_z([(0.62, 0.2, 0.05, 0.22, 0.0), (0.32, 0.15, 0.03, 0.17, -0.03)][::-1], ZR, 8))   # Frackschöße
out.append(f.fertig(einzeln="Kunde4"))
# 5 Schmied Bruno: riesig, Glatze, schwarzer Vollbart, Lederschürze, Hammer am Gürtel, grimmig
SHIRT = mat("Hemdgrau", (0.55, 0.55, 0.6)); APRON = mat("Lederschuerze", (0.4, 0.24, 0.12)); BART = pm("HairSchwarz", (0.3, 0.17, 0.08))
f = person(SHIRT, BROWN, haut=pm("SkinWarm"), g=1.04, art="gekrempelt", form=dict(schulter=0.4, brust=0.42, taille=0.34, huefte=0.31, bauch=0.04, tief=1.15, arm=1.4, bein=1.25),
           haar=BART, haarstil="glatze", bart=BART, bartstil="voll", blick="hart", mund="keiner", breit=1.08, kinn=1.25, nase=1.2)
f.add("Torso", schale(f, APRON, 0.36, 1.18, 0.02, bogen=VORN, n=6), auf(f.rumpf_obj, 0, 1.0, (0.2, 0.025, 0.12), APRON, tiefe=-0.02),
      loft_pfad([(Vector((-0.36, 0.12, 0.34)), 0.025, 0.025), (Vector((-0.36, 0.12, 0.62)), 0.025, 0.025)], WD, 6),
      box((0.18, 0.09, 0.09), (-0.36, 0.12, 0.66), mat("Eisen", (0.4, 0.4, 0.44), 0.7, 0.4), 0.01))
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
