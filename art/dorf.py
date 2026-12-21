# Update 73 "Camp wird zum Dorf": Waschbaer Wilma? nein: Waschbaer Ronny mit Kontrabass (Fritz' Band), Marimba fuer Cousine Fine,
# Baeckerin Berta mit Brotstand, Briefkasten mit Tukan-Post, Laternen-Opa, Nachtmarkt-Stand mit Waren.
# Blender: z oben, Gesicht +Y (= Godot -Z). Ursprung am Boden. -> models/dorf.glb
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from mathutils import Vector, Euler
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
FUR = mat("WFell", (0.55, 0.55, 0.58)); FURD = mat("WFellDunkel", (0.22, 0.22, 0.25)); FURL = mat("WFellHell", (0.9, 0.9, 0.88))
EYE = mat("Auge", (0.03, 0.03, 0.04)); NOSE = mat("Nase", (0.08, 0.06, 0.06)); SHIRT = mat("WHemd", (0.85, 0.3, 0.25))
BASS = mat("BassGriffholz", (0.62, 0.3, 0.12), 0.1, 0.45); BASSD = mat("BassGriffbrett", (0.18, 0.1, 0.06)); STR = mat("Saite", (0.85, 0.8, 0.6), 0.8, 0.3)
WD = mat("WoodMid", (0.58, 0.37, 0.2)); WDD = mat("WoodDark", (0.36, 0.2, 0.11)); WDL = mat("WoodLight", (0.82, 0.64, 0.42))
MAR = mat("Marimbaholz", (0.7, 0.32, 0.2)); BRASS = mat("Messing", (0.85, 0.65, 0.3), 0.9, 0.3); MALLET = mat("Schlegel", (0.95, 0.85, 0.5))
SKIN = mat("Haut", (0.85, 0.62, 0.45)); APRON = mat("Schuerze", (0.95, 0.93, 0.88)); DRESS = mat("KleidStoff", (0.35, 0.55, 0.8))
HAIR = mat("Haar", (0.55, 0.3, 0.15)); BREAD = mat("Brot", (0.78, 0.5, 0.22)); BREADL = mat("Kruste", (0.9, 0.72, 0.42))
RED = mat("Rot", (0.85, 0.2, 0.15)); YEL = mat("Gelb", (1.0, 0.8, 0.25)); TUKB = mat("TukanSchwarz", (0.07, 0.07, 0.09)); BEAK = mat("Schnabel", (1.0, 0.55, 0.1))
GREY = mat("Grau", (0.7, 0.7, 0.72)); COAT = mat("MantelStoff", (0.3, 0.32, 0.45)); GLOW = mat("Laternenlicht", (1, 0.8, 0.4), emit=(1, 0.65, 0.25))
CLOTH1 = mat("Stoff1", (0.5, 0.25, 0.6)); CLOTH2 = mat("Stoff2", (0.2, 0.45, 0.6)); TEA = mat("Tee", (0.4, 0.8, 0.5), emit=(0.2, 0.5, 0.3))
STAR = mat("Sternstaub", (0.8, 0.85, 1.0), emit=(0.6, 0.7, 1.0)); BAG = mat("Beutel", (0.55, 0.4, 0.25))

# ---- Waschbaer Ronny (Figuren-Baukasten: auf dem Figuren-Baukasten, ca. 2.0 m mit Ohren, so groß wie der Spieler).
# Steht hinter dem Kontrabass: linke Hand am Hals, rechter Arm (WArm, Ursprung Schulter) zupft über dem Korpus.
from figur_kit import *
FUR = mat("Fur", (0.55, 0.55, 0.58)); FURD = mat("FurDark", (0.22, 0.22, 0.25)); FURL = mat("FurLight", (0.9, 0.9, 0.88))
VEST = mat("WWeste", (0.85, 0.3, 0.25)); NOSE = mat("PupilNase", (0.06, 0.05, 0.05))
RG = 1.05
# Lage des Basses relativ zu Ronny (Blender); dorf.gd setzt dieselben Werte (Godot: x, 0, -y, Drehung x 0.1 / z 0.32)
BASS_ORT = Vector((0.3, 0.44, 0.0)); BASS_ROT = Euler((0.1, -0.32, 0.0), 'XYZ')
def am_bass(z, y=0.17):
    return BASS_ORT + BASS_ROT.to_matrix() @ Vector((0, y, z))
def ronny(spielt):
    f = Figur(RG, 0.85)
    beine(f, FUR, schuh=FURD, pfote=True)
    rumpf(f, FUR, FURD, guertel=FURD)
    f.add("Torso", box((0.36, 0.06, 0.4), (0, 0.205, 0.86), FURL, 0.04, taper=(1.1, 1.0)))       # heller Bauch
    for s_ in (-1, 1):  # offene rote Weste
        f.add("Torso", box((0.14, 0.44, 0.5), (s_ * 0.22, 0.0, 0.92), VEST, 0.04, taper=(1.1, 1.0)))
    arme(f, FUR, FURD, lang=True, krempel=FURD)
    kopf(f, FUR, brauen=FURD, blick="freundlich", ohren=False, nase=0.5)
    vy = 0.22
    f.add("Head", box((0.44, 0.03, 0.13), (0, vy - 0.006, H + 0.05), FURD, 0.02),                 # Maske
          box((0.2, 0.14, 0.13), (0, vy + 0.06, H - 0.07), FURL, 0.03, taper=(0.9, 0.8)),          # Schnauze
          box((0.07, 0.05, 0.05), (0, vy + 0.135, H - 0.04), NOSE, 0.015),
          box((0.08, 0.02, 0.02), (0, vy + 0.13, H - 0.12), pm("Mouth"), 0.004))
    for s_ in (-1, 1):
        f.add("Head", box((0.14, 0.08, 0.17), (s_ * 0.16, -0.05, H + 0.3), FURD, 0.02, taper=(0.35, 0.6)),   # Ohren
              box((0.08, 0.03, 0.1), (s_ * 0.16, -0.005, H + 0.28), FURL, 0.01, taper=(0.35, 0.6)),
              keil((0.07, 0.14, 0.16), (s_ * 0.245, 0.06, H - 0.06), FURL, (0.3, 0.6), vor=-0.02, bevel=0.01))  # Backen-Puschel
    for k in range(6):  # Ringelschwanz: Kette aus Klötzen nach hinten unten
        w_ = 0.19 - k * 0.02
        f.add("Torso", box((w_, 0.17, w_), (0.03 * k, -0.28 - k * 0.12, 0.55 - k * 0.06 + 0.012 * k * k), FURD if k % 2 else FUR, 0.03, rot=(0.5 - k * 0.12, 0, 0)))
    if not spielt:
        return f.fertig(einzeln="WaschbaerStand")  # Händler am Nachtmarkt: Arme hängen
    # Arme: Ziele in Einheitsmaß (vor dem Skalieren mit RG)
    zeige(f.t["ArmL"], (-0.4 * 0.85, 0, 1.12), am_bass(1.45, 0.12) / RG)
    zeige(f.t["ArmR"], (0.4 * 0.85, 0, 1.12), am_bass(1.0) / RG, strecke=1.2)
    return f.fertig({"ArmR": "WArm", "Torso": "Waschbaer"})


teile = ronny(True)
waschbaer = teile["Torso"]; arm = teile["ArmR"]
waschbaer_stand = ronny(False)

# ---- Kontrabass (Figuren-Baukasten: echte 1.9 m, kantig wie die Figuren): Korpus mit Taille, Griffbrett, Schnecke, Saiten, Stachel
b = [box((0.68, 0.22, 0.56), (0, 0, 0.42), BASS, 0.07, 2, taper=(0.85, 1.0)),            # unterer Bauch
     box((0.42, 0.21, 0.16), (0, 0, 0.74), BASS, 0.04),                                  # Taille
     box((0.54, 0.21, 0.36), (0, 0, 0.96), BASS, 0.06, 2, taper=(0.7, 1.0)),             # oberer Bauch
     box((0.09, 0.07, 0.95), (0, 0.13, 1.25), BASSD, 0.015),                             # Griffbrett
     box((0.08, 0.08, 0.6), (0, 0.06, 1.45), BASS, 0.02),                                # Hals
     box((0.1, 0.1, 0.16), (0, 0.05, 1.8), BASS, 0.03), box((0.08, 0.12, 0.08), (0, 0.08, 1.9), BASSD, 0.03),  # Wirbelkasten, Schnecke
     cyl(0.018, 0.14, (0, 0, 0.07), GREY, 6),                                            # Stachel
     box((0.16, 0.04, 0.12), (0, 0.13, 0.5), WDL, 0.01, taper=(0.7, 1.0)),               # Steg
     box((0.1, 0.03, 0.24), (0, 0.12, 0.26), BASSD, 0.01, taper=(1.4, 1.0))]             # Saitenhalter
for k in range(4):
    x = -0.03 + k * 0.02
    b.append(box((0.006, 0.006, 1.5), (x, 0.172, 1.0), STR))
for s_ in (-1, 1):
    b.append(box((0.03, 0.02, 0.18), (0.14 * s_, 0.11, 0.62), BASSD, rot=(0, 0.2 * s_, 0)))  # f-Loecher
    b.append(cyl(0.015, 0.1, (0.07 * s_, 0.05, 1.82), GREY, 6, rot=(0, math.pi / 2, 0)))       # Wirbel
kontrabass = join(b, "Kontrabass")

# ---- Marimba fuer Cousine Fine (Faultier-Modell aus faultier.glb, nur heller)
m = [box((1.4, 0.06, 0.06), (0, -0.2, 0.7), WDD), box((1.4, 0.06, 0.06), (0, 0.2, 0.7), WDD)]
for s in (-1, 1):
    m += [box((0.06, 0.5, 0.7), (0.68 * s, 0, 0.35), WDD), box((0.06, 0.06, 0.7), (0.68 * s, 0, 0.35), WDD)]
for k in range(10):
    x = -0.6 + k * 0.133
    ln = 0.5 - k * 0.025
    m += [box((0.11, ln, 0.04), (x, 0, 0.75), MAR, 0.01), cyl(0.035, 0.45 - k * 0.02, (x, 0, 0.5), BRASS, 6)]
marimba = join(m, "Marimba")
sch = join([cyl(0.012, 0.35, (0, 0, 0.17), WDL, 5), ico(0.035, (0, 0, 0.36), MALLET, 1)], "Schlegel")

# ---- Baeckerin Berta + Brotstand + Brot
f = Figur(0.86, 0.88)  # Figuren-Baukasten: Baukasten
beine(f, DRESS, kurz=SKIN)
rumpf(f, DRESS, DRESS, rock=DRESS, bauch=0.5)
arme(f, DRESS, SKIN, krempel=APRON)
kopf(f, SKIN, haar=HAIR, haarstil="dutt", blick="freundlich")
f.add("Torso", box((0.44, 0.05, 0.62), (0, 0.27, 0.62), APRON, 0.02), box((0.6, 0.46, 0.06), (0, 0.0, 0.68), APRON, 0.01))
f.add("Head", box((0.36, 0.3, 0.06), (0, -0.02, H + 0.26), APRON, 0.02), box((0.4, 0.06, 0.08), (0, 0.15, H + 0.24), APRON, 0.02))
baeckerin = f.fertig(einzeln="Baeckerin")
st = [box((2.0, 0.8, 0.9), (0, 0, 0.45), WD, 0.04), box((2.1, 0.9, 0.08), (0, 0, 0.92), WDL, 0.02),
      box((0.08, 0.08, 1.4), (-0.95, -0.35, 1.6), WDD), box((0.08, 0.08, 1.4), (0.95, -0.35, 1.6), WDD),
      box((2.3, 1.2, 0.06), (0, 0.0, 2.3), RED, 0.02, rot=(0.25, 0, 0))]
for k in range(5):
    st.append(box((0.4, 1.21, 0.07), (-0.9 + k * 0.45, 0.0, 2.31), APRON if k % 2 else RED, 0.0, rot=(0.25, 0, 0)))
brotstand = join(st, "Brotstand")
brot = join([ico(0.14, (0, 0, 0.09), BREAD, 1, (1.5, 0.9, 0.7)), box((0.03, 0.15, 0.02), (-0.06, 0, 0.17), BREADL), box((0.03, 0.15, 0.02), (0.06, 0, 0.17), BREADL)], "Brot")

# ---- Briefkasten mit Tukan obendrauf
bf = [box((0.08, 0.08, 1.0), (0, 0, 0.5), WDD), box((0.45, 0.35, 0.35), (0, 0, 1.15), YEL, 0.04), box((0.3, 0.02, 0.05), (0, 0.18, 1.2), EYE),
      ico(0.13, (0, -0.02, 1.45), TUKB, 1, (0.9, 1, 1.2)), box((0.08, 0.3, 0.09), (0, 0.18, 1.52), BEAK, 0.03, taper=(0.6, 1))]
briefkasten = join(bf, "Briefkasten")

# ---- Laternen-Opa mit Stange
f = Figur(0.84, 0.9)  # Figuren-Baukasten: Baukasten, Laternenstange in der rechten Hand
beine(f, COAT)
rumpf(f, COAT, COAT, rock=COAT)
arme(f, COAT, SKIN, lang=True)
kopf(f, SKIN, haar=pm("HairGrau"), haarstil="glatze", bart=pm("HairGrau"), bartstil="kurz", blick="gerade")
f.add("Head", cyl(0.27, 0.04, (0, 0, H + 0.24), WDD, 10), cyl(0.2, 0.2, (0, 0, H + 0.34), WDD, 10, r2=0.17))
f.add("Torso", cyl(0.02, 2.62, (0.36, 0.02, 1.43), WDL, 5), box((0.14, 0.14, 0.18), (0.36, 0.02, 2.8), GLOW, 0.02),
      box((0.18, 0.18, 0.03), (0.36, 0.02, 2.9), WDD), box((0.18, 0.18, 0.03), (0.36, 0.02, 2.7), WDD))
lampenopa = f.fertig(einzeln="Lampenopa")

# ---- Nachtmarkt-Stand (Stoffdach, Laterne) + Waren
ns = [box((1.6, 0.7, 0.85), (0, 0, 0.42), WDD, 0.04), box((1.7, 0.8, 0.06), (0, 0, 0.87), WD, 0.02),
      box((0.07, 0.07, 1.3), (-0.78, -0.3, 1.5), WDD), box((0.07, 0.07, 1.3), (0.78, -0.3, 1.5), WDD),
      box((1.9, 1.1, 0.05), (0, 0.05, 2.15), CLOTH1, 0.02, rot=(0.3, 0, 0)), box((0.18, 0.18, 0.25), (0.78, 0.25, 1.95), GLOW, 0.03)]
marktstand = join(ns, "Marktstand")
tee = join([cyl(0.09, 0.2, (0, 0, 0.1), TEA, 8), cyl(0.06, 0.05, (0, 0, 0.22), WDL, 8)], "WareTee")
staub = join([ico(0.12, (0, 0, 0.1), BAG, 1, (1, 1, 1.2)), ico(0.06, (0, 0, 0.24), STAR, 1)], "WareStaub")
kiste = join([box((0.3, 0.22, 0.2), (0, 0, 0.1), WD, 0.02), box((0.32, 0.24, 0.04), (0, 0, 0.2), WDD)], "WareKiste")

export(os.path.join(M, "dorf.glb"), [waschbaer, arm, waschbaer_stand, kontrabass, marimba, sch, baeckerin, brotstand, brot, briefkasten, lampenopa, marktstand, tee, staub, kiste])
kontrabass.location = BASS_ORT; kontrabass.rotation_euler = BASS_ROT  # nur fürs Icon, Export ist schon durch
render_icon(os.path.join(I, "waschbaer.png"), [waschbaer, arm, kontrabass])
