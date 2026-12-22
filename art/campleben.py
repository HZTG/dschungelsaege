# Update 114 Camp-Leben: Stammkunden (3 Figuren + Schlagarm), Feierabend am Feuer (Kreidetafel, Stock, Stockbrot,
# Marshmallow), Nachtleben (Nachtfalter, Leuchtpilz, Schaukasten), Neustart (Abschiedstafel, Erinnerungs-Truhe + Deckel).
# Blender: z oben, Vorderseite +Y (= Godot -Z). Figuren: Ursprung zwischen den Füßen. Arme: Ursprung an der Schulter.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
SKIN = mat("Skin", (0.95, 0.68, 0.5)); SKIN2 = mat("SkinDunkel", (0.6, 0.4, 0.27)); BLK = mat("BrillenMetall", (0.2, 0.18, 0.16), 0.6, 0.4)
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
BOOT = mat("Stiefel", (0.3, 0.2, 0.12))
parts = []


from figur_kit import *
from mathutils import Vector


def figur(name, hose, hemd, haut, extra, arm_mat, groesse=1.0, form=None, **kopfarg):
    """Stammkunde auf dem Figuren-Baukasten (art/figur_kit.py). Körper + rechter Arm (Ursprung Schulter)."""
    f = Figur(0.9 * groesse, **(form or {}))
    beine(f, hose, schuh=BOOT)
    rumpf(f, hemd, hose)
    arme(f, arm_mat, haut, "lang")
    kopf(f, haut, **kopfarg)
    extra(f)
    t = f.fertig({"Torso": name, "ArmR": name + "Arm"})
    parts.extend([t["Torso"], t["ArmR"]])


def kopftuch(m):
    """Eng anliegendes Tuch über dem Oberkopf, Knoten im Nacken."""
    return [loft_z([(H + 0.12, 0.242, 0.232, 0.245, 0.0), (H + 0.2, 0.228, 0.218, 0.238, -0.01), (H + 0.265, 0.13, 0.12, 0.14, -0.02)], m, 12),
            kugel((0, -0.24, H + 0.1), 0.06, m, 1.2, 0.8, 0.9),
            keil((0.08, 0.04, 0.14), (0.03, -0.25, H - 0.0), m, (0.5, 0.6), rot=(0.2, 0, 0.3))]


# Bootsbauerin Mara: blaue Latzhose, rotes Kopftuch, dicker Zopf, Hammer am Gürtel
BLAU = mat("Latzhose", (0.2, 0.35, 0.6)); WEISS = mat("HemdWeiss", (0.9, 0.88, 0.8)); ROT = mat("Kopftuch", (0.82, 0.2, 0.15)); ZOPF = pm("HairBraun")
def mara(f):
    hx = f.huefte(1) + 0.15
    f.add("Torso", schale(f, BLAU, 0.6, 1.02, 0.022, bogen=VORN, n=6), *traeger(f, BLAU, 0.13, 0.98, 1.24, 0.06),
          loft_pfad([(Vector((hx, 0.1, 0.4)), 0.025, 0.025), (Vector((hx, 0.1, 0.62)), 0.025, 0.025)], WD, 6),
          keil((0.17, 0.07, 0.07), (hx, 0.1, 0.64), mat("Eisen", (0.35, 0.35, 0.38), 0.6, 0.5), (0.8, 0.8)))
    f.add("Head", *kopftuch(ROT))
figur("SkMara", BLAU, WEISS, SKIN, mara, WEISS, 0.95, dict(schulter=0.29, brust=0.3, taille=0.25, huefte=0.29, busen=0.05, arm=0.95),
      haar=ZOPF, haarstil="zopf", blick="stolz", mund="laecheln", frau=True, wangen=True)

# Imker Bruno: gelber Anzug, runder Hut mit Schleier hinten, Rauchkanne
GELB = mat("ImkerGelbStoff", (0.93, 0.8, 0.35)); NETZ = mat("Schleier", (0.32, 0.32, 0.3)); HUT = mat("StrohHut", (0.85, 0.72, 0.42))
def bruno(f):
    f.add("Head", *hut(0.37, 0.23, 0.15, HUT))
    f.add("Head", loft_z([(H - 0.12, 0.31, 0.31, 0.31, 0.0), (H + 0.17, 0.3, 0.3, 0.3, 0.0)], NETZ, 12, bogen=(math.pi + 0.3, 2 * math.pi - 0.3)))
    hx = -(f.schulter(1)[0] + 0.012)
    BLECH = mat("Blech", (0.65, 0.66, 0.68), 0.7, 0.4)
    f.add("Torso", cyl(0.09, 0.22, (hx, 0.12, 0.4), BLECH, 8), cyl(0.045, 0.07, (hx, 0.12, 0.54), BLECH, 6, r2=0.02),
          loft_pfad([(Vector((hx, 0.03, 0.58)), 0.015, 0.015), (Vector((hx, 0.1, 0.52)), 0.015, 0.015)], WD, 5))
figur("SkBruno", GELB, GELB, SKIN2, bruno, GELB, 1.05, dict(schulter=0.34, brust=0.35, taille=0.31, huefte=0.28, bauch=0.05, arm=1.1),
      haar=pm("HairSchwarz"), haarstil="kurz", bart=pm("HairSchwarz"), bartstil="kurz", blick="freundlich", mund="laecheln")

# Schnitzerin Lotte: grüne Schürze, graue Haare im Dutt, Brille, verschmitzt
GRUEN = mat("Schuerze", (0.3, 0.52, 0.3)); BRAUN = mat("KleidBraunStoff", (0.5, 0.33, 0.24)); GRAU = pm("HairGrau")
def lotte(f):
    f.add("Torso", schale(f, GRUEN, 0.5, 1.1, 0.022, bogen=VORN, n=6))
    f.add("Head", *brille(mat("Glas", (0.75, 0.88, 0.95)), BLK, f.kopf_obj))
figur("SkLotte", BRAUN, BRAUN, SKIN, lotte, BRAUN, 0.92, dict(schulter=0.27, brust=0.28, taille=0.26, huefte=0.29, busen=0.04, ruecken=0.03, arm=0.9, bein=0.9),
      haar=GRAU, haarstil="dutt", blick="schlau", mund="schief", frau=True, alt=True, kinn=0.9)

# Kreidetafel am Feuer (Staffelei), Tafel-Fläche zeigt nach +Y
TAFEL = mat("Schiefertafel", (0.14, 0.18, 0.16)); KREIDE = mat("Kreide", (0.95, 0.95, 0.9))
t = []
for s in (-1, 1):
    t.append(box((0.1, 0.1, 1.9), (0.62 * s, 0.12, 0.95), WD, 0.02, rot=(-0.12, 0, 0)))
t.append(box((0.09, 0.09, 1.8), (0, -0.35, 0.88), WD, 0.02, rot=(0.32, 0, 0)))
t += [box((1.36, 0.08, 1.0), (0, 0.2, 1.25), WM, 0.02, rot=(-0.12, 0, 0)), box((1.22, 0.04, 0.86), (0, 0.25, 1.25), TAFEL, rot=(-0.12, 0, 0)),
      box((1.3, 0.16, 0.05), (0, 0.32, 0.72), WL, 0.01), box((0.12, 0.04, 0.04), (0.3, 0.36, 0.76), KREIDE)]
parts.append(join(t, "Kreidetafel"))

# Stockbrot-Stock (Länge entlang +Y, Griff am Ursprung), Teig, Marshmallow
parts.append(join([cyl(0.025, 1.3, (0, 0.65, 0), WD, 6, rot=(math.pi / 2, 0, 0))], "Stock"))
TEIG = mat("Teig", (0.93, 0.84, 0.62))
parts.append(join([box((0.09, 0.28, 0.09), (0, 0, 0), TEIG, 0.03)] + [box((0.11, 0.035, 0.11), (0, -0.1 + i * 0.07, 0), TEIG, 0.02, rot=(0, 0.4, 0)) for i in range(4)], "Stockbrot"))
parts.append(join([box((0.1, 0.12, 0.1), (0, 0, 0), mat("Marsh", (0.98, 0.96, 0.92)), 0.03)], "Marsh"))

# Nachtfalter: Körper + zwei Flügelpaare (flach, Ursprung Körpermitte)
FL = mat("FalterFluegel", (0.78, 0.68, 0.5)); FD = mat("FalterAuge", (0.35, 0.22, 0.4))
f = [box((0.03, 0.12, 0.03), (0, 0, 0), WD)]
for s in (-1, 1):
    f += [box((0.11, 0.08, 0.005), (0.065 * s, 0.02, 0), FL, rot=(0, 0, 0.3 * s)),
          box((0.08, 0.06, 0.005), (0.05 * s, -0.05, 0), FL, rot=(0, 0, -0.3 * s)), box((0.025, 0.025, 0.007), (0.07 * s, 0.02, 0), FD)]
parts.append(join(f, "Falter"))

# Leuchtpilz (Kappe leuchtet, eckig)
PSTIEL = mat("PilzStiel", (0.86, 0.86, 0.78)); PKAPPE = mat("PilzLeucht", (0.3, 0.95, 0.85), emit=(0.2, 0.9, 0.8))
p = [cyl(0.05, 0.22, (0, 0, 0.11), PSTIEL, 6), cyl(0.16, 0.1, (0, 0, 0.25), PKAPPE, 6, r2=0.05),
     cyl(0.035, 0.14, (0.12, 0.05, 0.07), PSTIEL, 5), cyl(0.09, 0.06, (0.12, 0.05, 0.16), PKAPPE, 5, r2=0.03)]
parts.append(join(p, "Leuchtpilz"))

# Schaukasten (Nacht-Sammlung): Holzkasten auf Beinen, Glasfront +Y, zwei Fächer, Dach
GLAS = mat("Glasfront", (0.7, 0.85, 0.9), 0.0, 0.1); MOOS = mat("Moos", (0.25, 0.42, 0.2))
k = []
for x in (-0.75, 0.75):
    for y in (-0.3, 0.3):
        k.append(box((0.1, 0.1, 0.8), (x, y, 0.4), WD, 0.01))
k += [box((1.7, 0.75, 0.08), (0, 0, 0.84), WM, 0.01), box((1.7, 0.75, 0.08), (0, 0, 1.94), WM, 0.01),
      box((1.7, 0.06, 1.1), (0, -0.35, 1.39), WM), box((0.08, 0.75, 1.1), (-0.81, 0, 1.39), WD), box((0.08, 0.75, 1.1), (0.81, 0, 1.39), WD),
      box((1.56, 0.6, 0.05), (0, 0, 1.38), WL), box((1.5, 0.55, 0.04), (0, 0, 0.9), MOOS),
      box((1.9, 1.0, 0.08), (0, 0, 2.08), WD, 0.02, rot=(0, 0, 0)), box((0.6, 0.06, 0.2), (0, 0.39, 2.0), WL)]
parts.append(join(k, "Schaukasten"))
parts.append(join([box((1.56, 0.02, 1.0), (0, 0.36, 1.39), GLAS)], "SchaukastenGlas"))

# Abschiedstafel (zwei Spalten: BLEIBT grün / GEHT rot), auf zwei Pfosten, Fläche +Y
GRN = mat("GruenSchild", (0.25, 0.55, 0.25)); RTS = mat("RotSchild", (0.7, 0.22, 0.16)); PAP = mat("Papier", (0.93, 0.86, 0.68))
a = [box((0.16, 0.16, 2.6), (-1.5, 0, 1.3), WD, 0.02), box((0.16, 0.16, 2.6), (1.5, 0, 1.3), WD, 0.02),
     box((3.2, 0.1, 1.7), (0, 0.05, 1.65), WM, 0.02), box((1.45, 0.03, 1.5), (-0.76, 0.11, 1.6), PAP), box((1.45, 0.03, 1.5), (0.76, 0.11, 1.6), PAP),
     box((1.45, 0.04, 0.22), (0.76, 0.12, 2.38), GRN), box((1.45, 0.04, 0.22), (-0.76, 0.12, 2.38), RTS),
     box((3.5, 0.5, 0.1), (0, 0, 2.58), WD, 0.02, rot=(0, 0, 0))]
parts.append(join(a, "Abschiedstafel"))

# Erinnerungs-Truhe: Körper (Ursprung Boden-Mitte) + Deckel (Ursprung Scharnier hinten oben)
GOLD = mat("Beschlag", (0.95, 0.75, 0.25), 0.7, 0.4)
c = [box((1.2, 0.75, 0.6), (0, 0, 0.3), WM, 0.03), box((1.24, 0.79, 0.08), (0, 0, 0.05), WD),
     box((0.08, 0.8, 0.62), (-0.45, 0, 0.31), GOLD), box((0.08, 0.8, 0.62), (0.45, 0, 0.31), GOLD), box((0.16, 0.04, 0.18), (0, 0.39, 0.5), GOLD)]
parts.append(join(c, "Truhe"))
d = [box((1.24, 0.79, 0.2), (0, 0, 0.7), WM, 0.04), box((0.08, 0.83, 0.22), (-0.45, 0, 0.7), GOLD), box((0.08, 0.83, 0.22), (0.45, 0, 0.7), GOLD)]
parts.append(join(d, "TruheDeckel", origin=(0, -0.38, 0.6)))

export(os.path.join(M, "campleben.glb"))
print("OK", len(parts))
