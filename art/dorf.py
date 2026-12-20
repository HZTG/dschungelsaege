# Update 73 "Camp wird zum Dorf": Waschbaer Wilma? nein: Waschbaer Ronny mit Kontrabass (Fritz' Band), Marimba fuer Cousine Fine,
# Baeckerin Berta mit Brotstand, Briefkasten mit Tukan-Post, Laternen-Opa, Nachtmarkt-Stand mit Waren.
# Blender: z oben, Gesicht +Y (= Godot -Z). Ursprung am Boden. -> models/dorf.glb
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
FUR = mat("WFell", (0.55, 0.55, 0.58)); FURD = mat("WFellDunkel", (0.22, 0.22, 0.25)); FURL = mat("WFellHell", (0.9, 0.9, 0.88))
EYE = mat("Auge", (0.03, 0.03, 0.04)); NOSE = mat("Nase", (0.08, 0.06, 0.06)); SHIRT = mat("WHemd", (0.85, 0.3, 0.25))
BASS = mat("BassHolz", (0.62, 0.3, 0.12), 0.1, 0.45); BASSD = mat("BassDunkel", (0.18, 0.1, 0.06)); STR = mat("Saite", (0.85, 0.8, 0.6), 0.8, 0.3)
WD = mat("WoodMid", (0.58, 0.37, 0.2)); WDD = mat("WoodDark", (0.36, 0.2, 0.11)); WDL = mat("WoodLight", (0.82, 0.64, 0.42))
MAR = mat("Marimbaholz", (0.7, 0.32, 0.2)); BRASS = mat("Messing", (0.85, 0.65, 0.3), 0.9, 0.3); MALLET = mat("Schlegel", (0.95, 0.85, 0.5))
SKIN = mat("Haut", (0.85, 0.62, 0.45)); APRON = mat("Schuerze", (0.95, 0.93, 0.88)); DRESS = mat("Kleid", (0.35, 0.55, 0.8))
HAIR = mat("Haar", (0.55, 0.3, 0.15)); BREAD = mat("Brot", (0.78, 0.5, 0.22)); BREADL = mat("Kruste", (0.9, 0.72, 0.42))
RED = mat("Rot", (0.85, 0.2, 0.15)); YEL = mat("Gelb", (1.0, 0.8, 0.25)); TUKB = mat("TukanSchwarz", (0.07, 0.07, 0.09)); BEAK = mat("Schnabel", (1.0, 0.55, 0.1))
GREY = mat("Grau", (0.7, 0.7, 0.72)); COAT = mat("Mantel", (0.3, 0.32, 0.45)); GLOW = mat("Laternenlicht", (1, 0.8, 0.4), emit=(1, 0.65, 0.25))
CLOTH1 = mat("Stoff1", (0.5, 0.25, 0.6)); CLOTH2 = mat("Stoff2", (0.2, 0.45, 0.6)); TEA = mat("Tee", (0.4, 0.8, 0.5), emit=(0.2, 0.5, 0.3))
STAR = mat("Sternstaub", (0.8, 0.85, 1.0), emit=(0.6, 0.7, 1.0)); BAG = mat("Beutel", (0.55, 0.4, 0.25))

# ---- Waschbaer Ronny: steht, Maske, Ringelschwanz. Arm rechts zupft (eigenes Teil, Schulter als Ursprung)
w = [ico(0.34, (0, 0, 0.62), FUR, 2, (0.9, 0.8, 1.15)), ico(0.24, (0, 0.12, 0.6), FURL, 1, (0.8, 0.5, 0.9)),
     box((0.5, 0.36, 0.28), (0, 0, 0.75), SHIRT, 0.06, taper=(0.9, 0.9)),
     ico(0.27, (0, 0.02, 1.12), FUR, 2, (1.1, 0.95, 0.9)), box((0.48, 0.1, 0.12), (0, 0.22, 1.15), FURD, 0.04),
     ico(0.11, (0, 0.27, 1.05), FURL, 1, (1.1, 1.0, 0.7)), ico(0.04, (0, 0.36, 1.07), NOSE, 1)]
for s in (-1, 1):
    w += [ico(0.05, (0.11 * s, 0.27, 1.16), EYE, 1), ico(0.09, (0.2 * s, -0.02, 1.36), FURD, 1, (1, 0.6, 1.2)),
          ico(0.05, (0.2 * s, 0.02, 1.35), FURL, 1, (1, 0.5, 1.1)),
          box((0.13, 0.15, 0.36), (0.12 * s, 0.02, 0.18), FURD, 0.04), box((0.15, 0.2, 0.06), (0.12 * s, 0.05, 0.03), FURD, 0.03)]
w += [box((0.11, 0.11, 0.42), (-0.28, 0.12, 0.85), FUR, 0.04, rot=(0.6, 0.2, 0))]  # linker Arm greift den Hals
for k in range(5):  # Ringelschwanz
    w.append(ico(0.1 - k * 0.008, (0.02, -0.28 - k * 0.12, 0.34 + k * 0.05), FURD if k % 2 else FUR, 1))
waschbaer = join(w, "Waschbaer")
arm = join([box((0.11, 0.11, 0.4), (0.3, 0.1, 0.82), FUR, 0.04), ico(0.07, (0.3, 0.12, 0.6), FURD, 1)], "WArm", origin=(0.3, 0.1, 1.0))

# ---- Kontrabass: grosser Korpus mit Taille, Hals, Schnecke, Saiten, Stachel. Steht schraeg vor ihm
b = [ico(0.42, (0, 0, 0.55), BASS, 2, (1.0, 0.45, 0.8)), ico(0.34, (0, 0, 1.05), BASS, 2, (0.95, 0.45, 0.62)),
     box((0.1, 0.06, 1.0), (0, 0.17, 1.55), BASSD, 0.02), box((0.12, 0.1, 0.18), (0, 0.06, 2.1), BASSD, 0.03),
     ico(0.07, (0, 0.06, 2.24), BASSD, 1), cyl(0.02, 0.25, (0, 0, 0.12), GREY, 6),
     box((0.16, 0.05, 0.05), (0, 0.2, 0.55), WDD), box((0.12, 0.03, 0.09), (0, 0.2, 0.9), WDL)]
for k in range(4):
    x = -0.045 + k * 0.03
    b.append(box((0.008, 0.008, 1.75), (x, 0.21, 1.3), STR))
for s in (-1, 1):
    b.append(box((0.03, 0.02, 0.16), (0.14 * s, 0.2, 0.92), BASSD, rot=(0, 0.25 * s, 0)))  # f-Loecher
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
bk = [box((0.4, 0.3, 0.7), (0, 0, 0.75), DRESS, 0.06, taper=(0.75, 0.8)), box((0.34, 0.05, 0.55), (0, 0.16, 0.7), APRON, 0.02),
      ico(0.2, (0, 0, 1.3), SKIN, 2), ico(0.21, (0, -0.04, 1.38), HAIR, 1, (1, 1, 0.8)), ico(0.1, (0, -0.16, 1.5), HAIR, 1),
      ico(0.03, (-0.07, 0.18, 1.33), EYE, 1), ico(0.03, (0.07, 0.18, 1.33), EYE, 1), box((0.08, 0.02, 0.02), (0, 0.19, 1.24), RED)]
for s in (-1, 1):
    bk += [box((0.12, 0.12, 0.45), (0.25 * s, 0.05, 0.95), DRESS, 0.03, rot=(0.3, 0, 0)), ico(0.06, (0.27 * s, 0.17, 0.75), SKIN, 1),
           box((0.12, 0.16, 0.4), (0.1 * s, 0, 0.2), SKIN, 0.03)]
baeckerin = join(bk, "Baeckerin")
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
lo = [box((0.38, 0.3, 0.8), (0, 0, 0.6), COAT, 0.06, taper=(0.8, 0.85)), ico(0.18, (0, 0, 1.2), SKIN, 2), box((0.3, 0.06, 0.12), (0, 0.15, 1.08), GREY, 0.03),
      cyl(0.22, 0.04, (0, 0, 1.34), WDD, 10), cyl(0.13, 0.16, (0, 0, 1.42), WDD, 10), ico(0.03, (-0.06, 0.16, 1.24), EYE, 1), ico(0.03, (0.06, 0.16, 1.24), EYE, 1),
      cyl(0.015, 2.2, (0.3, 0.1, 1.2), WDL, 5), box((0.12, 0.12, 0.16), (0.3, 0.1, 2.3), GLOW, 0.02)]
for s in (-1, 1):
    lo.append(box((0.12, 0.15, 0.35), (0.1 * s, 0, 0.12), COAT, 0.03))
lampenopa = join(lo, "Lampenopa")

# ---- Nachtmarkt-Stand (Stoffdach, Laterne) + Waren
ns = [box((1.6, 0.7, 0.85), (0, 0, 0.42), WDD, 0.04), box((1.7, 0.8, 0.06), (0, 0, 0.87), WD, 0.02),
      box((0.07, 0.07, 1.3), (-0.78, -0.3, 1.5), WDD), box((0.07, 0.07, 1.3), (0.78, -0.3, 1.5), WDD),
      box((1.9, 1.1, 0.05), (0, 0.05, 2.15), CLOTH1, 0.02, rot=(0.3, 0, 0)), box((0.18, 0.18, 0.25), (0.78, 0.25, 1.95), GLOW, 0.03)]
marktstand = join(ns, "Marktstand")
tee = join([cyl(0.09, 0.2, (0, 0, 0.1), TEA, 8), cyl(0.06, 0.05, (0, 0, 0.22), WDL, 8)], "WareTee")
staub = join([ico(0.12, (0, 0, 0.1), BAG, 1, (1, 1, 1.2)), ico(0.06, (0, 0, 0.24), STAR, 1)], "WareStaub")
kiste = join([box((0.3, 0.22, 0.2), (0, 0, 0.1), WD, 0.02), box((0.32, 0.24, 0.04), (0, 0, 0.2), WDD)], "WareKiste")

export(os.path.join(M, "dorf.glb"), [waschbaer, arm, kontrabass, marimba, sch, baeckerin, brotstand, brot, briefkasten, lampenopa, marktstand, tee, staub, kiste])
render_icon(os.path.join(I, "waschbaer.png"), [waschbaer, arm, kontrabass])
