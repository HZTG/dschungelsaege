# Runde 218: alles, was man an der eigenen Figur ändern kann, als Einzelteile je Gelenk (figurbau.gd setzt sie zu einem Netz zusammen).
# Objektname "<Teil>_<Gelenk>", zum Beispiel "Ob3_Torso", "Ob3_ArmL". Ursprung = Gelenk, gleiche Maße wie art/holzfaeller.py.
# Farben, die der Spieler wählt, stehen im Material-Namen: F1 (Hauptfarbe mit Muster), F2 (zweite Farbe), Haut, Haar, Haar2, Iris, Gurt.
# Alles liegt in Schichten auf denselben Rumpf-Ringen (rumpf_bei, 10 Ecken), darum sticht auch mit dickem Bauch nichts durch.
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from figur_kit import _loft, _ring, _schaedel, _schnauzer
reset()
pi = math.pi
HAUT = mat("Haut", (0.95, 0.68, 0.5)); HAAR = mat("Haar", (0.42, 0.18, 0.06)); HAAR2 = mat("Haar2", (0.55, 0.26, 0.09))
F1 = mat("F1Stoff", (0.8, 0.12, 0.1)); F2 = mat("F2Stoff", (0.95, 0.9, 0.8)); GURT = mat("GurtLeder", (0.38, 0.2, 0.08))
F1L = mat("F1Leder", (0.8, 0.12, 0.1)); F2L = mat("F2Leder", (0.95, 0.9, 0.8)); F1F = mat("F1Fell", (0.6, 0.45, 0.3)); F2F = mat("F2Fell", (0.95, 0.93, 0.88))
IRIS = mat("Iris", (0.2, 0.4, 0.8)); WEISS = pm("EyeWhite"); PUP = pm("Pupil"); MUND = pm("Mouth"); ZAHN = pm("Tooth")
GOLD = mat("Gold", PAL["Gold"], metal=0.8); SOHLE = pm("Sole"); SCHNUR = mat("SchnurStoff", (0.95, 0.93, 0.86)); BRAUN = mat("BodenLeder", (0.33, 0.18, 0.08))
ROT = mat("RotKnallig", (0.88, 0.16, 0.14)); GRUEN = mat("BlattGruen", (0.3, 0.6, 0.24)); GRUEN2 = mat("BlattHell", (0.5, 0.75, 0.3))
SCHWARZ = mat("SchwarzPlast", (0.1, 0.1, 0.12)); GLASD = mat("GlasDunkel", (0.12, 0.13, 0.2)); GLASH = mat("GlasHell", (0.75, 0.9, 1.0))
ROSA = mat("RosaZunge", (0.95, 0.45, 0.5)); SOMMER = mat("Sommersprosse", (0.72, 0.42, 0.27)); NARBE = mat("Narbe", (0.98, 0.76, 0.68))
SILBER = mat("Reflexband", (0.88, 0.9, 0.92)); HOLZ = mat("HolzStiel", (0.72, 0.5, 0.28)); FELLW = mat("FellWeiss", (0.96, 0.94, 0.9))
GELB = mat("GelbBluete", (1.0, 0.82, 0.25)); PINK = mat("PinkBluete", (0.98, 0.45, 0.62)); BLAU = mat("BlauBluete", (0.35, 0.55, 0.95))

f = Figur(1.0, schulter=0.33, brust=0.35, taille=0.26, huefte=0.26, tief=1.12, arm=1.12, bein=1.05)
D = f.f["arm"]; B = f.f["bein"]; SX = f.schulter(1)[0]
KM = Matrix.Translation(Vector((0, 0, KOPF_AN))) @ Matrix.Scale(KOPF, 4) @ Matrix.Translation(Vector((0, 0, -KOPF_AN)))
RUMPF = loft_z(rumpf_bei(f, 0.46, 1.32), HAUT, 10)   # Ziel für Strahlen
SCHAEDEL = loft_z(kopf_ringe(), HAUT, 12)
alle = []


def teil(name, gelenk, *objs):
    objs = [o for o in objs if o]
    if gelenk == "Head":
        for o in objs:
            o.matrix_world = KM @ o.matrix_world
    alle.append(join(objs, "%s_%s" % (name, gelenk), f.pivot(gelenk)))


def seiten(name, gelenk, bau):
    """bau(side) für links und rechts"""
    for s, k in ((-1, "L"), (1, "R")):
        teil(name, gelenk + k, *bau(s))


def ziel(plus, z0=0.46, z1=1.32):
    """Unsichtbare Schale, auf die Taschen und Knöpfe gesetzt werden"""
    o = schale(f, HAUT, z0, z1, plus); bpy.context.view_layer.update(); return o


def weg(o):
    bpy.data.objects.remove(o, do_unlink=True)


def A(side, dx, y, z):
    return Vector((side * (SX + dx), y, z))


# ================================================================ Haut
def arm_haut(side):
    d = D
    return [loft_pfad([(A(side, -0.095, 0, 1.13), 0.045 * d, 0.06 * d), (A(side, -0.03, 0, 1.09), 0.084 * d, 0.09 * d), (A(side, 0, 0, 1.03), 0.082 * d, 0.084 * d),
                       (A(side, 0.01, 0, 0.94), 0.075 * d, 0.077 * d), (A(side, 0.012, 0.01, 0.84), 0.074 * d, 0.075 * d),
                       (A(side, 0.012, 0.02, 0.75), 0.088 * d, 0.082 * d), (A(side, 0.012, 0.02, 0.665), 0.062 * d, 0.06 * d)], HAUT, 8)]


def bein_haut(side):
    x = f.huefte(side)
    return [loft_pfad([(Vector((x, 0, 0.5)), 0.105 * B, 0.11 * B), (Vector((x, 0.01, 0.36)), 0.088 * B, 0.092 * B), (Vector((x, 0.0, 0.27)), 0.092 * B, 0.096 * B),
                       (Vector((x, 0.0, 0.12)), 0.068 * B, 0.072 * B)], HAUT, 8)]


seiten("Haut", "Arm", arm_haut)
seiten("Hand", "Arm", lambda s: hand(s * (SX + 0.012), 0.6, HAUT, s, True, D))
seiten("Stulpe", "Arm", lambda s: [loft_pfad([(A(s, 0.012, 0.02, 0.7), 0.092 * D, 0.09 * D), (A(s, 0.012, 0.02, 0.63), 0.082 * D, 0.08 * D)], F1L, 8)])  # Handschuh-Stulpe
seiten("Haut", "Leg", bein_haut)
teil("Haut", "Torso", loft_z(rumpf_bei(f, 1.0, 1.32), HAUT, 10), loft_z([(1.27, 0.15, 0.13, 0.12, 0), (1.34, 0.125, 0.115, 0.1, 0)], HAUT, 10))
o = [loft_z(kopf_ringe(), HAUT, 12), loft_pfad([(Vector((0, -0.01, H - 0.36)), 0.11, 0.1), (Vector((0, 0.0, H - 0.2)), 0.1, 0.1)], HAUT, 8)]
for s in (-1, 1):
    ex = s * 0.232
    o.append(huelle([Vector((ex, -0.03, H + 0.08)), Vector((ex + s * 0.045, -0.05, H + 0.07)), Vector((ex + s * 0.05, -0.02, H + 0.03)),
                     Vector((ex + s * 0.04, -0.03, H - 0.04)), Vector((ex, 0.02, H - 0.05)), Vector((ex, 0.03, H + 0.05)), Vector((ex + s * 0.02, -0.06, H - 0.01))], HAUT))
teil("Haut", "Head", *o)
teil("Wange0", "Head", *[scheibe(SCHAEDEL, 0.155 * s, H - 0.055, 0.066, 0.04, pm("LipsWange"), 0.012) for s in (-1, 1)])

# ================================================================ Augen
K = SCHAEDEL
EX, EZ = 0.097, H + 0.045


def aug(x, z, w, h, innen=0.0, iris=0.66, pup=0.4, rot=0.0, runter=0.02):
    """Weiß, farbige Iris, Pupille, Glanzpunkt"""
    r = min(w, h * 0.92)
    return [scheibe(K, x, z, w, h, WEISS, rot=rot), scheibe(K, x + innen, z - h * runter, r * iris, r * iris * 1.12, IRIS, 0.026, -0.002),
            scheibe(K, x + innen, z - h * runter, r * pup, r * pup * 1.15, PUP, 0.027, -0.006), scheibe(K, x + innen - w * 0.13, z + h * 0.13, w * 0.2, w * 0.2, WEISS, 0.03, -0.009)]


def bogen(x, z, br, ho, m, dick=0.02, n=5, auf_=1, tiefe=-0.004, ziel_=None, breit=None):
    """Bogen aus kurzen Strichen: geschlossene Augen, Münder"""
    o = []
    for i in range(n):
        t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
        h0, h1 = auf_ * ho * (1 - t0 * t0), auf_ * ho * (1 - t1 * t1)
        dx, dz = (t1 - t0) * br / 2, h1 - h0
        o.append(auf(ziel_ or K, x + (t0 + t1) * br / 4, z + (h0 + h1) / 2, (math.hypot(dx, dz) + 0.006, 0.02, dick), m, rot=-math.atan2(dz, dx), tiefe=tiefe))
    return o


def beide(fn):
    return [q for s in (-1, 1) for q in fn(s)]


teil("Auge0", "Head", *beide(lambda s: aug(EX * s, EZ, 0.1, 0.118, -0.008 * s)))                                     # Kulleraugen
teil("Auge1", "Head", *beide(lambda s: aug(EX * s * 1.04, EZ + 0.004, 0.13, 0.142, 0.0, 0.62, 0.34)))                # große Glubschaugen
teil("Auge2", "Head", *beide(lambda s: [scheibe(K, EX * s, EZ, 0.058, 0.078, PUP), scheibe(K, EX * s - 0.01, EZ + 0.017, 0.018, 0.02, WEISS, 0.024, -0.003)]))  # Knopfaugen
teil("Auge3", "Head", *beide(lambda s: aug(EX * s, EZ - 0.004, 0.11, 0.1, 0.0, 0.7, 0.42, runter=0.12)
                             + [auf(K, EX * s, EZ + 0.026, (0.122, 0.034, 0.052), HAUT, tiefe=-0.012), auf(K, EX * s, EZ - 0.001, (0.122, 0.036, 0.012), HAAR, tiefe=-0.013)]))  # verschlafen
teil("Auge4", "Head", *beide(lambda s: bogen(EX * s, EZ - 0.012, 0.11, 0.045, PUP, 0.022)))                           # lacht (zu)
teil("Auge5", "Head", *beide(lambda s: aug(EX * s, EZ, 0.112, 0.1, -0.006 * s, 0.68, 0.38)
                             + [auf(K, EX * s, EZ + 0.047, (0.135, 0.036, 0.046), HAUT, rot=-0.34 * s, tiefe=-0.013), auf(K, EX * s, EZ + 0.022, (0.128, 0.038, 0.012), PUP, rot=-0.34 * s, tiefe=-0.014)]))  # entschlossen
teil("Auge6", "Head", *beide(lambda s: aug(EX * s, EZ, 0.116, 0.136, 0.0, 0.86, 0.56) + [scheibe(K, EX * s + 0.02, EZ - 0.036, 0.02, 0.02, WEISS, 0.03, -0.01)]
                             + [auf(K, (EX + 0.066) * s, EZ + 0.045 - 0.022 * i, (0.034, 0.024, 0.012), PUP, rot=-(0.7 - 0.45 * i) * s, tiefe=-0.004) for i in range(2)]))  # Funkelaugen mit Wimpern
teil("Auge7", "Head", *beide(lambda s: aug(EX * s, EZ, 0.108, 0.118, -0.024 * s, 0.5, 0.3)))                          # schielt
teil("Auge8", "Head", *beide(lambda s: [scheibe(K, EX * s, EZ, 0.122, 0.096, IRIS, rot=-0.22 * s), scheibe(K, EX * s, EZ, 0.026, 0.086, PUP, 0.026, -0.003), scheibe(K, EX * s - 0.02, EZ + 0.02, 0.018, 0.018, WEISS, 0.028, -0.006)]))  # Katzenaugen
teil("Auge9", "Head", *(aug(-EX * 1.05, EZ + 0.008, 0.142, 0.152, 0.004, 0.42, 0.24) + aug(EX, EZ - 0.006, 0.084, 0.09, 0.0, 0.6, 0.36)))  # eins groß, eins klein
teil("Auge10", "Head", *(aug(-EX, EZ, 0.1, 0.118, 0.008) + bogen(EX, EZ - 0.008, 0.105, 0.034, PUP, 0.02)))          # zwinkert

# ---------------------------------------------------------------- Brauen: knapp über den Augen, unter dem Mützenrand
BZ = H + 0.121


def braue(w, h, rot, dz=0.0, t=0.034, dx=0.0):
    return lambda s: [auf(K, (EX + dx) * s, BZ + dz, (w, t, h), HAAR, rot=rot * s)]


teil("Braue0", "Head", *beide(braue(0.112, 0.03, 0.05)))
teil("Braue1", "Head", *beide(lambda s: [auf(K, (EX - 0.03) * s, BZ + 0.004, (0.07, 0.05, 0.05), HAAR, rot=-0.15 * s), auf(K, (EX + 0.032) * s, BZ - 0.004, (0.075, 0.046, 0.042), HAAR, rot=0.4 * s)]))  # buschig
teil("Braue2", "Head", *beide(braue(0.1, 0.015, 0.12, 0.004, 0.026)))                                                # dünn
teil("Braue3", "Head", *[auf(K, x, BZ - abs(x) * 0.06, (0.09, 0.042, 0.036), HAAR, rot=x * 1.2, tiefe=-0.002) for x in (-0.13, -0.045, 0.045, 0.13)])  # durchgehend
teil("Braue4", "Head", *beide(braue(0.125, 0.036, -0.4, -0.002)))                                                      # grimmig
teil("Braue5", "Head", *beide(braue(0.105, 0.028, 0.45, 0.0)))                                                        # besorgt
teil("Braue6", "Head", *([auf(K, -EX, BZ + 0.016, (0.112, 0.034, 0.03), HAAR, rot=0.25), auf(K, EX, BZ - 0.008, (0.112, 0.034, 0.03), HAAR, rot=-0.22)]))  # eine hoch

# ---------------------------------------------------------------- Nasen
VY = 0.235
teil("Nase0", "Head", kugel((0, VY + 0.012, H - 0.035), 0.05, HAUT, 1.1, 0.95, 0.9))                                  # Knopf
teil("Nase1", "Head", knolle((0, VY + 0.018, H - 0.045), 0.082, 0.07, 0.062, HAUT, 8, 4))                             # Kartoffel
teil("Nase2", "Head", huelle([Vector((a * 0.03, VY - 0.03, H - 0.06)) for a in (-1, 1)] + [Vector((a * 0.022, VY + 0.035, H - 0.028)) for a in (-1, 1)]
                             + [Vector((0, VY + 0.03, H - 0.006)), Vector((0, VY - 0.03, H + 0.045))], HAUT))          # Stups
teil("Nase3", "Head", huelle([Vector((0, VY - 0.03, H + 0.075)), Vector((a := 0.026, VY + 0.0, H + 0.03)), Vector((-0.026, VY + 0.0, H + 0.03)), Vector((0.02, VY + 0.062, H + 0.0)), Vector((-0.02, VY + 0.062, H + 0.0)),
                              Vector((0, VY + 0.05, H - 0.085)), Vector((0.05, VY - 0.02, H - 0.06)), Vector((-0.05, VY - 0.02, H - 0.06))], HAUT))  # Adler
teil("Nase4", "Head", loft_pfad([(Vector((0, VY - 0.04, H - 0.03)), 0.045, 0.045), (Vector((0, VY + 0.06, H - 0.022)), 0.036, 0.036), (Vector((0, VY + 0.15, H - 0.008)), 0.03, 0.03), (Vector((0, VY + 0.175, H - 0.004)), 0.016, 0.016)], HAUT, 7))  # lang
teil("Nase5", "Head", huelle([Vector((a * 0.03, VY - 0.03, H + 0.04)) for a in (-1, 1)] + [Vector((a * 0.03, VY + 0.035, H - 0.02)) for a in (-1, 1)] + [Vector((a * 0.088, VY - 0.012, H - 0.055)) for a in (-1, 1)]
                             + [Vector((a * 0.055, VY + 0.024, H - 0.07)) for a in (-1, 1)] + [Vector((a * 0.07, VY - 0.012, H - 0.03)) for a in (-1, 1)], HAUT))  # breit
teil("Nase6", "Head", knolle((0, VY + 0.024, H - 0.035), 0.066, 0.06, 0.058, ROT, 8, 4), kugel((-0.022, VY + 0.07, H - 0.012), 0.013, WEISS))  # rote Schnupfnase
teil("Nase7", "Head", huelle([Vector((0.024, VY - 0.02, H - 0.03)), Vector((-0.024, VY - 0.02, H - 0.03)), Vector((0, VY + 0.012, H - 0.02)), Vector((0, VY - 0.02, H - 0.006)), Vector((0, VY - 0.01, H - 0.048))], HAUT))  # ganz klein

# ---------------------------------------------------------------- Münder (bei Vollbart rückt figurbau.gd sie nach vorn in den Bart)
MZ = H - 0.128
teil("Mund0", "Head", *bogen(0, MZ + 0.012, 0.1, 0.016, MUND, 0.02, 4, -1, tiefe=0.005))                                            # lächelt
g = [auf(K, 0, MZ, (0.13, 0.02, 0.046), MUND, tiefe=-0.004), auf(K, 0, MZ + 0.008, (0.112, 0.024, 0.02), ZAHN, tiefe=-0.006)]
teil("Mund1", "Head", *g, *[auf(K, s * 0.066, MZ + 0.018, (0.03, 0.02, 0.022), MUND, rot=-0.7 * s, tiefe=0.005) for s in (-1, 1)])  # grinst breit
teil("Mund2", "Head", auf(K, 0, MZ, (0.11, 0.02, 0.05), MUND, tiefe=0.005), *[auf(K, x, MZ + 0.012, (0.028, 0.024, 0.024), ZAHN, tiefe=0.003) for x in (-0.036, 0.036)])  # Zahnlücke
teil("Mund3", "Head", *[auf(K, x, MZ + z, (0.045, 0.02, 0.02), MUND, rot=r, tiefe=0.005) for x, z, r in ((-0.036, -0.004, 0.0), (0.0, 0.0, -0.18), (0.036, 0.014, -0.5))])  # schief
teil("Mund4", "Head", scheibe(K, 0, MZ - 0.004, 0.062, 0.074, MUND, 0.02, 0.005), scheibe(K, 0, MZ - 0.024, 0.04, 0.026, ROSA, 0.024, 0.005))  # staunt
teil("Mund5", "Head", *bogen(0, MZ + 0.014, 0.12, 0.014, MUND, 0.024, 4, -1, tiefe=0.005), huelle([Vector((x, y, z)) for x in (-0.026, 0.026) for y, z in ((0.2, MZ), (0.246, MZ - 0.002))]
                                                                              + [Vector((x, 0.256, MZ - 0.05)) for x in (-0.018, 0.018)] + [Vector((x, 0.236, MZ - 0.052)) for x in (-0.018, 0.018)], ROSA))  # Zunge raus
teil("Mund6", "Head", *bogen(0, MZ - 0.012, 0.09, 0.02, MUND, 0.02, 4, 1, tiefe=0.005))                                            # schmollt
teil("Mund7", "Head", auf(K, 0, MZ, (0.085, 0.02, 0.018), MUND, tiefe=0.005))                                        # ernst
teil("Mund8", "Head", auf(K, 0, MZ, (0.08, 0.02, 0.02), MUND, tiefe=0.005), glied([(0.03, 0.225, MZ), (0.09, 0.3, MZ + 0.012), (0.14, 0.35, MZ - 0.006)], [0.008, 0.007, 0.005], GRUEN, 5),
     huelle([Vector(v) for v in ((0.12, 0.33, MZ + 0.008), (0.165, 0.36, MZ + 0.03), (0.2, 0.385, MZ - 0.012), (0.15, 0.36, MZ - 0.024), (0.16, 0.35, MZ))], GRUEN2))  # Grashalm
teil("Mund9", "Head", kugel((0, 0.226, MZ + 0.012), 0.026, ROSA, 1.1, 0.8, 0.62), kugel((0, 0.224, MZ - 0.014), 0.03, ROSA, 1.1, 0.8, 0.6))  # Kussmund

# ---------------------------------------------------------------- Sommersprossen, Narben, Brillen
SP = [(0.13, -0.02), (0.165, -0.035), (0.142, -0.052)]
teil("Spross1", "Head", *[scheibe(K, s * x, H + z, 0.017, 0.017, SOMMER, 0.02, -0.001) for s in (-1, 1) for x, z in SP])
teil("Spross2", "Head", *[scheibe(K, s * x, H + z, 0.018, 0.018, SOMMER, 0.02, -0.001) for s in (-1, 1) for x, z in SP + [(0.075, -0.04), (0.105, -0.06), (0.19, -0.015), (0.12, 0.118), (0.05, 0.13)]])
naht = lambda x, z, n, dz, rot: [auf(K, x + math.sin(rot) * dz * (i - (n - 1) / 2), z + math.cos(rot) * dz * (i - (n - 1) / 2), (0.036, 0.022, 0.009), NARBE, rot=rot, tiefe=-0.004) for i in range(n)]
teil("Narbe1", "Head", auf(K, 0.15, H - 0.05, (0.012, 0.02, 0.1), NARBE, rot=0.5, tiefe=-0.002), *naht(0.15, H - 0.05, 3, 0.028, 0.5))  # Wange
teil("Narbe2", "Head", auf(K, -EX - 0.02, H + 0.12, (0.014, 0.044, 0.062), NARBE, rot=-0.25, tiefe=-0.004), auf(K, -EX - 0.036, H - 0.034, (0.014, 0.022, 0.05), NARBE, rot=-0.25, tiefe=-0.002))  # übers Auge
PFL = mat("PflasterStoff", (0.96, 0.8, 0.6)); PFL2 = mat("PflasterWeiss", (0.99, 0.95, 0.88))
teil("Narbe3", "Head", auf(K, 0.15, H - 0.05, (0.1, 0.022, 0.036), PFL, rot=0.5, tiefe=-0.004), auf(K, 0.15, H - 0.05, (0.036, 0.024, 0.036), PFL2, rot=0.5, tiefe=-0.006))  # Pflaster


def ring_auge(x, z, rx, rz, m, r=0.011, n=12, a0=0.0, y=0.262, ecken=False):
    pkt = [(x + rx * math.cos(a0 + 2 * pi * i / n), z + rz * math.sin(a0 + 2 * pi * i / n)) for i in range(n + 1)]
    ps = [Vector((px, y - abs(px) * 0.25, pz)) for px, pz in pkt]
    return [glied(ps[i:i + 2], r, m, 5) for i in range(n)]


def buegel(m, z=EZ + 0.01, r=0.01, x0=0.185):
    return [glied([(s * x0, 0.215, z), (s * 0.262, 0.1, z), (s * 0.272, -0.03, z)], r, m, 5) for s in (-1, 1)]


def flaeche(x, z, w, h, m, form, y=0.262):
    ps = [Vector((x + px * w / 2, y - abs(x + px * w / 2) * 0.25 + d, z + pz * h / 2)) for px, pz in form for d in (-0.008, 0.006)]
    return huelle(ps, m)


teil("Brille1", "Head", *[q for s in (-1, 1) for q in ring_auge(EX * s, EZ, 0.075, 0.078, GOLD)], glied([(-0.03, 0.262, EZ + 0.012), (0.03, 0.262, EZ + 0.012)], 0.01, GOLD, 5), *buegel(GOLD, x0=0.17))  # rund
teil("Brille2", "Head", *[q for s in (-1, 1) for q in ring_auge(EX * s, EZ, 0.102, 0.098, SCHWARZ, 0.014, 4, pi / 4)], glied([(-0.03, 0.262, EZ + 0.02), (0.03, 0.262, EZ + 0.02)], 0.012, SCHWARZ, 5), *buegel(SCHWARZ, x0=0.17))  # eckig
ECK = [(-1, 0.55), (-0.8, 1), (0.8, 1), (1, 0.55), (0.7, -0.75), (0.3, -1), (-0.3, -1), (-0.7, -0.75)]
teil("Brille3", "Head", *[flaeche(EX * s, EZ, 0.158, 0.126, GLASD, ECK) for s in (-1, 1)], *[flaeche(EX * s - 0.03, EZ + 0.02, 0.05, 0.022, GLASH, [(-1, -1), (-0.4, 1), (1, 1), (0.4, -1)], 0.27) for s in (-1, 1)],
     flaeche(0, EZ + 0.045, 0.1, 0.022, SCHWARZ, [(-1, -1), (-1, 1), (1, 1), (1, -1)]), *buegel(SCHWARZ, EZ + 0.03, x0=0.17))  # Sonnenbrille
herz = lambda x: [flaeche(x + s * 0.034, EZ + 0.012, 0.09, 0.1, ROT, [(-1, 0.3), (-0.6, 0.95), (0.4, 1), (1, 0.4), (-s * 0.75, -1.35), (1, 0.0), (-1, 0.0)]) for s in (-1, 1)]
teil("Brille4", "Head", *herz(-EX), *herz(EX), flaeche(0, EZ + 0.02, 0.06, 0.022, ROT, [(-1, -1), (-1, 1), (1, 1), (1, -1)]), *buegel(ROT, x0=0.17),
     *[flaeche(EX * s - 0.034, EZ + 0.03, 0.026, 0.026, WEISS, [(-1, 0), (0, 1), (1, 0), (0, -1)], 0.27) for s in (-1, 1)])  # Herzchen
teil("Brille5", "Head", *ring_auge(EX, EZ, 0.075, 0.078, GOLD, 0.012), glied([(0.165, 0.222, EZ - 0.02), (0.2, 0.2, EZ - 0.16), (0.16, 0.2, EZ - 0.26)], 0.006, GOLD, 5))  # Monokel
teil("Brille6", "Head", *[flaeche(EX * s * 0.98, EZ, 0.2, 0.15, SCHWARZ, ECK, 0.258) for s in (-1, 1)], *[flaeche(EX * s * 0.98, EZ, 0.156, 0.108, mat("GlasOrange", (1.0, 0.6, 0.15)), ECK, 0.272) for s in (-1, 1)],
     *[flaeche(EX * s - 0.036, EZ + 0.02, 0.044, 0.02, WEISS, [(-1, -1), (-0.4, 1), (1, 1), (0.4, -1)], 0.28) for s in (-1, 1)],
     loft_z([(EZ - 0.026, 0.262, 0.2, 0.244, 0.0), (EZ + 0.026, 0.262, 0.2, 0.244, 0.0)], SCHWARZ, 12, (pi - 0.35, 2 * pi + 0.35)))  # Fliegerbrille mit Band
teil("Brille7", "Head", flaeche(-EX, EZ - 0.002, 0.15, 0.142, SCHWARZ, ECK), glied([(-0.03, 0.258, EZ + 0.05), (0.08, 0.222, H + 0.118), (0.2, 0.13, H + 0.15)], 0.01, SCHWARZ, 5),
     glied([(-0.165, 0.22, EZ + 0.02), (-0.255, 0.08, EZ + 0.03), (-0.27, -0.05, EZ + 0.03)], 0.01, SCHWARZ, 5))  # Augenklappe

# ================================================================ Haare (unter Hüten drückt figurbau.gd sie flach)
f.kopf_obj = SCHAEDEL
for i, stil in enumerate(["muetze", "kurz", "strubbel", "seitenscheitel", "dutt", "zopf", "lang"]):
    teil("Haar%d" % i, "Head", *haare(f, HAAR, stil))
kranz = haare(f, HAAR, "muetze")
teil("Haar7", "Head", *[huelle([Vector((a * 0.035, y0, z)) for a in (-1, 1) for y0, z in ((y, H + 0.2 - abs(y) * 0.25), (y - 0.1, H + 0.2 - abs(y - 0.1) * 0.3))]
                               + [Vector((a * 0.012, y - 0.1, H + 0.4 - abs(y) * 0.45)) for a in (-1, 1)], HAAR if j % 2 else HAAR2) for j, y in enumerate((0.17, 0.09, 0.01, -0.07, -0.15))])  # Irokese
o = haare(f, HAAR, "kurz")
for j in range(18):
    a, h = j * 2.4, 0.02 + 0.235 * (j / 17)
    r = 0.235 * math.sqrt(max(0.0, 1 - ((h - 0.02) / 0.3) ** 2))
    x, y = r * math.cos(a), r * 0.95 * math.sin(a) - 0.02
    if y > 0.12 and h < 0.16:
        y = 0.1 - y
    o.append(kugel((x, y, H + h + 0.02), 0.078, HAAR if j % 3 else HAAR2))
teil("Haar8", "Head", *o)  # Locken

# ================================================================ Bärte
for i, stil in enumerate(["voll", "kurz", "schnauzer", "zwirbel", "kinn", "zopf"]):
    vor = set(bpy.context.scene.objects)
    o = baerte(f, HAAR, HAAR2, stil)
    if stil in ("voll", "zopf"):  # den Mund bringt das Gesicht selbst mit
        for q in o[-2:]:
            weg(q)
        o = o[:-2]
    teil("Bart%d" % i, "Head", *o)
teil("Muetze", "Head", *[x for x in muetze(F1, F2F, F2F)])


# ================================================================ Oberteile
def rock_oben(m, z0=0.6, plus=0.0, saum=None, sz=0.67):
    return [loft_z(rumpf_bei(f, z0, 1.32, plus), m, 10), schale(f, saum or m, z0, sz, plus + 0.012)]


def kragen(m, dick=0.0, z1=1.35):
    return loft_z([(1.25, f.f["schulter"] * 0.5 + dick, 0.15 + dick, 0.13 + dick, 0.0), (1.31, 0.16 + dick, 0.15 + dick, 0.12 + dick, 0.0), (z1, 0.14 + dick, 0.13 + dick, 0.11 + dick, 0.0)], m, 10)


def aermel(s, m, ende, k=1.0, puff=0.0):
    """Ärmel von der Schulter bis zur Höhe ende (0.672 = Handgelenk)"""
    d = D * k
    pf = [(A(s, -0.095, 0, 1.15), 0.05 * d, 0.07 * d), (A(s, -0.03, 0, 1.1), 0.096 * d, 0.104 * d), (A(s, 0.0, 0, 1.04), 0.094 * d, 0.096 * d), (A(s, 0.01, 0, 0.97), 0.086 * d, 0.09 * d)]
    for z, r in ((0.85, 0.088), (0.75, 0.094), (0.672, 0.084)):
        if z > ende + 0.02:
            pf.append((A(s, 0.012, 0.012, z), (r + puff * (1 if z > 0.7 else 0.4)) * d, (r + puff * (1 if z > 0.7 else 0.4)) * d))
    zz = {True: 0.09, False: 0.086}[ende > 0.8]
    pf = [p for p in pf if p[0].z > ende + 0.02] + [(A(s, 0.012, 0.014, ende), zz * d, zz * d)]
    return loft_pfad(pf, m, 8)


def buendchen(s, m, z, k=1.0, h=0.05, r=0.1):
    return loft_pfad([(A(s, 0.011, 0.012, z + h), r * D * k, r * D * k), (A(s, 0.011, 0.012, z), r * D * k * 0.97, r * D * k * 0.97)], m, 8)


R0 = f.rumpf_obj = ziel(0.0)
# 0 Holzfällerhemd
teil("Ob0", "Torso", *rock_oben(F1), kragen(F1), auf(R0, -0.15, 1.02, (0.13, 0.025, 0.12), F2), *[auf(R0, 0, z, (0.034, 0.02, 0.034), WEISS) for z in (0.8, 0.94, 1.08)])
seiten("Ob0", "Arm", lambda s: [aermel(s, F1, 0.8), buendchen(s, F1, 0.795)])
# 1 T-Shirt mit Baum
teil("Ob1", "Torso", *rock_oben(F1), loft_z([(1.25, 0.175, 0.16, 0.14, 0), (1.31, 0.165, 0.15, 0.125, 0)], F2, 10),
     *[auf(R0, 0, z, (w, 0.02, 0.052), F2, tiefe=0.0) for z, w in ((0.9, 0.2), (0.945, 0.15), (0.99, 0.1), (1.03, 0.05))], auf(R0, 0, 0.862, (0.05, 0.02, 0.04), F2, tiefe=0.0))
seiten("Ob1", "Arm", lambda s: [aermel(s, F1, 0.92, 1.04), buendchen(s, F2, 0.905, 1.04, 0.022, 0.092)])
# 2 Ringelshirt
teil("Ob2", "Torso", *rock_oben(F1), loft_z([(1.25, 0.175, 0.16, 0.14, 0), (1.3, 0.17, 0.155, 0.13, 0)], F1, 10))
seiten("Ob2", "Arm", lambda s: [aermel(s, F1, 0.672), buendchen(s, F1, 0.665, 1.0, 0.03, 0.09)])
# 3 Strickpulli mit Rollkragen
STR = mat("F1Strick", (0.8, 0.12, 0.1)); STR2 = mat("F2Strick", (0.95, 0.9, 0.8))
teil("Ob3", "Torso", *rock_oben(STR, 0.57, 0.018, STR2, 0.65), kragen(STR2, 0.035, 1.38), loft_z([(1.3, 0.2, 0.185, 0.16, 0), (1.35, 0.2, 0.185, 0.16, 0)], STR2, 10))
seiten("Ob3", "Arm", lambda s: [aermel(s, STR, 0.672, 1.1), buendchen(s, STR2, 0.655, 1.06, 0.06, 0.092)])
# 4 Kapuzenpulli
R1 = ziel(0.014)
teil("Ob4", "Torso", *rock_oben(F1, 0.57, 0.014, F2, 0.63), kragen(F1, 0.03, 1.36),
     huelle([Vector((a * 0.2, -0.16, 1.3)) for a in (-1, 1)] + [Vector((a * 0.17, -0.33, 1.26)) for a in (-1, 1)] + [Vector((0, -0.34, 1.12)), Vector((0, -0.24, 1.06))]
            + [Vector((a * 0.12, -0.17, 1.38)) for a in (-1, 1)] + [Vector((a * 0.1, -0.28, 1.37)) for a in (-1, 1)], F1),
     auf(R1, 0, 0.8, (0.26, 0.03, 0.13), F2), *[auf(R1, s * 0.055, 1.12, (0.018, 0.024, 0.15), SCHNUR) for s in (-1, 1)])
seiten("Ob4", "Arm", lambda s: [aermel(s, F1, 0.672, 1.07), buendchen(s, F2, 0.66, 1.04, 0.045, 0.09)])
# 5 Trägershirt (Haut_Torso kommt darunter dazu)
rs = rumpf_bei(f, 0.6, 1.1, 0.006)
teil("Ob5", "Torso", loft_z(rs, F1, 10), schale(f, F1, 0.6, 0.67, 0.016), schale(f, F2, 1.085, 1.11, 0.014),
     *[auf(R0, s * 0.155, z, (0.085, 0.024, 0.09), F1, von=v) for s in (-1, 1) for z in (1.13, 1.2) for v in (1, -1)], *[box((0.085, 0.2, 0.024), (s * 0.155, 0, 1.255), F1) for s in (-1, 1)])
# 6 Hawaiihemd
teil("Ob6", "Torso", *rock_oben(F1, 0.56, 0.01, None, 0.6), loft_z([(1.27, 0.15, 0.135, 0.12, 0), (1.33, 0.128, 0.118, 0.1, 0)], HAUT, 10),
     auf(R0, 0, 1.17, (0.08, 0.03, 0.14), HAUT), *[auf(R0, s * 0.085, 1.2, (0.07, 0.045, 0.16), F2, rot=0.45 * s) for s in (-1, 1)], *[auf(R1, 0, z, (0.03, 0.02, 0.03), F2) for z in (0.72, 0.86, 1.0)])
seiten("Ob6", "Arm", lambda s: [aermel(s, F1, 0.9, 1.1), buendchen(s, F2, 0.885, 1.12, 0.02, 0.094)])
# 7 Piratenhemd mit Puffärmeln
teil("Ob7", "Torso", *rock_oben(F1), loft_z([(1.27, 0.15, 0.135, 0.12, 0), (1.33, 0.128, 0.118, 0.1, 0)], HAUT, 10), auf(R0, 0, 1.13, (0.1, 0.03, 0.2), HAUT),
     *[auf(R0, s * 0.07, 1.13, (0.05, 0.05, 0.24), F2, rot=0.16 * s) for s in (-1, 1)], *[auf(R0, 0, z, (0.13, 0.044, 0.014), SCHNUR, rot=0.35 * (-1) ** i) for i, z in enumerate((1.08, 1.13, 1.18))])
seiten("Ob7", "Arm", lambda s: [aermel(s, F1, 0.71, 1.08, 0.03), buendchen(s, F2, 0.66, 1.0, 0.045, 0.09), buendchen(s, F2, 0.7, 1.0, 0.014, 0.112)])
# 8 Höhlenfell über einer Schulter
o = [loft_z(rumpf_bei(f, 0.56, 1.1, 0.012), F1F, 10)]
for i in range(10):
    a = 2 * pi * (i + 0.5) / 10
    r = rumpf_bei(f, 0.56, 0.6, 0.03)[0]
    x, y = r[1] * math.cos(a), (r[2] if math.sin(a) > 0 else r[3]) * math.sin(a)
    o.append(huelle([Vector((x * k + dx, y * k + dy, 0.6)) for k in (0.9, 1.02) for dx, dy in ((-0.07 * math.sin(a), 0.07 * math.cos(a)), (0.07 * math.sin(a), -0.07 * math.cos(a)))] + [Vector((x * 1.02, y * 1.02, 0.47 - 0.03 * (i % 2)))], F1F))
o += [auf(R0, -0.13 - 0.05 * i, z, (0.17, 0.034, 0.1), F1F, von=v, rot=0.4 * v) for v in (1, -1) for i, z in enumerate((1.12, 1.19))] + [box((0.17, 0.24, 0.04), (-0.19, 0, 1.24), F1F, rot=(0, -0.35, 0))]
teil("Ob8", "Torso", *o, glied([(-0.16, 0.2, 1.215), (-0.23, 0.2, 1.2)], 0.022, mat("KnochenWeiss", (0.95, 0.92, 0.82)), 6))


# ================================================================ Gürtel und Hosenträger
o = [schale(f, GURT, 0.555, 0.615, 0.02)]
teil("Gurt", "Torso", *o, auf(o[0], 0, 0.585, (0.12, 0.03, 0.08), GOLD))
teil("Traeger", "Torso", *traeger(f, GURT), *[auf(R0, s * 0.15, 0.66, (0.09, 0.03, 0.05), GOLD, tiefe=-0.004) for s in (-1, 1)])


# ================================================================ Hosen (Bund am Rumpf, Rest an den Beinen)
def bund(m, plus=0.004, z1=0.62):
    return loft_z(rumpf_bei(f, 0.46, z1, plus), m, 10)


def hosenbein(s, m, unten, weit=1.0, ende=None):
    """unten = bis zu dieser Höhe, weit = Faktor am Saum"""
    x = f.huefte(s)
    ps = [(0.62, 0.135, 0.14, 0), (0.45, 0.122, 0.125, 0), (0.33, 0.1, 0.105, 0.022), (0.25, 0.105, 0.11, 0), (0.17, 0.09, 0.095, 0)]
    if unten > 0.17:
        ps = [p for p in ps if p[0] > unten + 0.03] + [(unten, ende or 0.112, (ende or 0.112) + 0.004, 0.01)]
    n = len(ps)
    k = lambda i: 1 + (weit - 1) * (i / (n - 1)) if i else 1
    return loft_pfad([(Vector((x, y, z)), a * B * k(i), b * B * k(i)) for i, (z, a, b, y) in enumerate(ps)], m, 8)


def saum(s, m, z, h, r):
    x = f.huefte(s)
    return loft_pfad([(Vector((x, 0.004, z + h)), r * B, r * 1.05 * B), (Vector((x, 0.004, z)), r * B, r * 1.05 * B)], m, 8)


def an_bein(s, y, z, size, m, plus=0.13):
    """Tasche außen am Oberschenkel"""
    x = f.huefte(s)
    return box(size, (x + s * plus * B, y, z), m, 0.008)


teil("Ho0", "Torso", bund(F1)); seiten("Ho0", "Leg", lambda s: [hosenbein(s, F1, 0.17)])
seiten("Ho0u", "Leg", lambda s: [saum(s, F2, 0.18, 0.07, 0.114)])
teil("Ho1", "Torso", bund(F1), auf(schale(f, HAUT, 0.46, 0.62, 0.004), 0.05, 0.54, (0.014, 0.02, 0.12), SCHNUR)); seiten("Ho1", "Leg", lambda s: [hosenbein(s, F1, 0.36, 1.0, 0.126), saum(s, F2, 0.355, 0.03, 0.13)])
R2 = ziel(0.004)
# 2 Latzhose
lt = schale(f, F1, 0.58, 1.02, 0.02, (0.62, pi - 0.62), 5)
teil("Ho2", "Torso", bund(F1, 0.012, 0.66), lt, auf(R1, 0, 0.88, (0.17, 0.05, 0.13), F2, tiefe=-0.004), schale(f, F1, 0.6, 0.76, 0.02, (pi - 0.62, 2 * pi + 0.62), 7),
     *[auf(R0, s * 0.155, z, (0.075, 0.024, 0.115), F1, tiefe=0.0) for s in (-1, 1) for z in (1.05, 1.14, 1.2)], *[auf(R0, s * 0.155, z, (0.075, 0.024, 0.13), F1, von=-1, tiefe=0.0) for s in (-1, 1) for z in (0.8, 0.91, 1.02, 1.13, 1.2)],
     *[auf(R0, s * 0.155, 1.0, (0.055, 0.05, 0.055), GOLD) for s in (-1, 1)])
seiten("Ho2", "Leg", lambda s: [hosenbein(s, F1, 0.17, 1.08)]); seiten("Ho2u", "Leg", lambda s: [saum(s, F2, 0.175, 0.06, 0.116)])
# 3 Hose mit Taschen
teil("Ho3", "Torso", bund(F1)); seiten("Ho3", "Leg", lambda s: [hosenbein(s, F1, 0.17, 1.14), an_bein(s, 0.0, 0.36, (0.07, 0.17, 0.14), F1, 0.105), an_bein(s, 0.0, 0.43, (0.078, 0.18, 0.045), F2, 0.107)])
# 4 Lederhose mit Latz-Stickerei
teil("Ho4", "Torso", bund(F1L, 0.006), auf(R2, 0, 0.545, (0.24, 0.03, 0.15), F1L), *[auf(R2, s * 0.11, 0.56, (0.02, 0.04, 0.12), F2L) for s in (-1, 1)], auf(R2, 0, 0.5, (0.2, 0.04, 0.02), F2L),
     *[auf(R0, s * 0.15, 0.69 + 0.095 * i, (0.07, 0.022, 0.11), F1L, von=v) for s in (-1, 1) for i in range(6) for v in (1, -1)], auf(R0, 0, 0.98, (0.3, 0.03, 0.075), F1L), auf(R0, 0, 0.98, (0.1, 0.044, 0.04), F2L))
seiten("Ho4", "Leg", lambda s: [hosenbein(s, F1L, 0.33, 1.0, 0.122), saum(s, F2L, 0.325, 0.022, 0.126)])
# 5 Schottenrock: jede Hälfte hängt am eigenen Bein, darum kommt beim Laufen kein Knie durch
def rockhaelfte(s, m, m2, oben=0.57, unten=0.3):
    rs = []
    for z, rx, ry in ((oben, 0.13, 0.215), (0.45, 0.165, 0.25), (unten, 0.2, 0.285)):
        rs.append(_ring(Vector((s * (0.135 + (oben - z) * 0.05), 0, z)), Vector((1, 0, 0)), Vector((0, 1, 0)), rx, ry, ry, 12))
    rs2 = [_ring(Vector((s * (0.135 + (oben - z) * 0.05), 0, z)), Vector((1, 0, 0)), Vector((0, 1, 0)), rx, ry, ry, 12) for z, rx, ry in ((unten + 0.035, 0.199, 0.284), (unten - 0.012, 0.21, 0.295))]
    return [_loft(rs, m), _loft(rs2, m2)]


teil("Ho5", "Torso", bund(F1, 0.008)); teil("Ho5t", "Torso", auf(R2, 0, 0.5, (0.12, 0.1, 0.13), FELLW, tiefe=-0.02), auf(R2, 0, 0.56, (0.13, 0.11, 0.03), GURT, tiefe=-0.02))
seiten("Ho5", "Leg", lambda s: rockhaelfte(s, F1, F2))
# 6 Schlafanzughose
teil("Ho6", "Torso", bund(F1, 0.008), *[auf(R2, s * 0.03, 0.53, (0.018, 0.034, 0.1), F2, rot=0.3 * s) for s in (-1, 1)]); seiten("Ho6", "Leg", lambda s: [hosenbein(s, F1, 0.17, 1.3), saum(s, F2, 0.155, 0.03, 0.122)])
# 7 Pumphose
def pump(s):
    x = f.huefte(s)
    return [loft_pfad([(Vector((x, 0, 0.62)), 0.14 * B, 0.15 * B), (Vector((x, 0, 0.48)), 0.16 * B, 0.18 * B), (Vector((x, 0, 0.36)), 0.165 * B, 0.19 * B), (Vector((x, 0, 0.27)), 0.13 * B, 0.14 * B), (Vector((x, 0, 0.24)), 0.1 * B, 0.1 * B)], F1, 8),
            saum(s, F2, 0.21, 0.045, 0.106)]


teil("Ho7", "Torso", bund(F1, 0.014)); seiten("Ho7", "Leg", pump)


# ================================================================ Schuhe
BW = 0.118 * min(B, 1.2)


def schuh(s, m, sohle, breit=1.0, lang=0.0, hoch=0.21, sh=0.04, spitze=0.13, vorn=0.23):
    x = f.huefte(s)
    bw = BW * breit
    pts = [Vector((x + a * bw * 0.85, b * 0.1, hoch)) for a in (-1, 1) for b in (-1, 1)] + [Vector((x + a * bw, b, 0.035)) for a in (-1, 1) for b in (-0.12, 0.17 + lang)]
    pts += [Vector((x + a * bw * 0.8, vorn + lang, 0.05)) for a in (-1, 1)] + [Vector((x + a * bw * 0.7, 0.16 + lang, spitze)) for a in (-1, 1)]
    return [huelle(pts, m), huelle([Vector((x + a * (bw + 0.012), b, z)) for a in (-1, 1) for b in (-0.135, 0.2 + lang) for z in (0.0, sh)]
                                  + [Vector((x + a * bw * 0.85, vorn + 0.015 + lang, z)) for a in (-1, 1) for z in (0.0, sh)], sohle)]


def schnuere(o, s, m, zs=(0.15, 0.11), b=0.07):
    return [auf(o, f.huefte(s), z, (b, 0.02, 0.014), m, y0=1.0) for z in zs]


def s0(s):
    o = schuh(s, F1L, SOHLE); return o + schnuere(o[0], s, F2)


def s1(s):  # Turnschuhe
    o = schuh(s, F1, WEISS, 1.02, 0.0, 0.17, 0.05, 0.12); x = f.huefte(s)
    return o + schnuere(o[0], s, WEISS, (0.15, 0.125, 0.1), 0.08) + [box((0.012, 0.13, 0.03), (x + s * BW * 1.0, 0.03, 0.085), F2, rot=(0.35, 0, 0)), huelle([Vector((x + a * BW * 0.8, 0.246, z)) for a in (-1, 1) for z in (0.03, 0.075)] + [Vector((x + a * BW * 0.74, 0.19, 0.115)) for a in (-1, 1)], WEISS)]


def s2(s):  # Gummistiefel
    x = f.huefte(s)
    return schuh(s, F1L, F2L, 1.04, 0.0, 0.2, 0.045, 0.14) + [loft_pfad([(Vector((x, 0, 0.14)), 0.108 * B, 0.112 * B), (Vector((x, 0, 0.3)), 0.128 * B, 0.134 * B)], F1L, 8), saum(s, F2L, 0.29, 0.03, 0.134)]


def s3(s):  # Sandalen
    x = f.huefte(s)
    fuss = huelle([Vector((x + a * BW * 0.8, b, z)) for a in (-1, 1) for b, z in ((-0.1, 0.03), (0.17, 0.03), (0.15, 0.09), (-0.09, 0.14), (0.04, 0.15))], HAUT)
    zeh = [kugel((x + (k - 1) * 0.055, 0.2, 0.06), 0.034, HAUT) for k in range(3)]
    return [fuss, *zeh, huelle([Vector((x + a * (BW + 0.012), b, z)) for a in (-1, 1) for b in (-0.135, 0.2) for z in (0.0, 0.035)] + [Vector((x + a * BW * 0.8, 0.25, z)) for a in (-1, 1) for z in (0.0, 0.035)], F1L),
            huelle([Vector((x + a * BW * k, b, z)) for a in (-1, 1) for b in (0.07, 0.12) for k, z in ((0.96, 0.03), (0.86, 0.108))], F1L),
            saum(s, F1L, 0.15, 0.03, 0.082)]


def s4(s):  # Fellstiefel
    x = f.huefte(s); o = schuh(s, F1L, SOHLE, 1.05)
    return o + [saum(s, F2F, 0.19, 0.08, 0.135), kugel((x - s * 0.02, 0.17, 0.19), 0.03, F2F), loft_pfad([(Vector((x, 0, 0.13)), 0.128 * B, 0.13 * B), (Vector((x, 0, 0.16)), 0.128 * B, 0.13 * B)], GURT, 8)]


def s5(s):  # Holzschuhe
    x = f.huefte(s); bw = BW * 1.06
    return [huelle([Vector((x + a * bw, b, 0.0)) for a in (-1, 1) for b in (-0.13, 0.15)] + [Vector((x + a * bw, b, z)) for a in (-1, 1) for b, z in ((-0.13, 0.12), (0.12, 0.13))] + [Vector((x + a * bw * 0.6, 0.24, 0.02)) for a in (-1, 1)] + [Vector((x, 0.3, 0.12)), Vector((x, 0.27, 0.05))], HOLZ),
            auf_punkt(x, 0.17, 0.128, F1), saum(s, F2, 0.11, 0.07, 0.084)]


def auf_punkt(x, y, z, m):
    return kugel((x, y, z - 0.012), 0.036, m, 1.0, 1.0, 0.6)


def s6(s):  # Häschen-Schuhe
    x = f.huefte(s); y = 0.12
    o = [knolle((x, 0.06, 0.085), BW * 1.12, 0.2, 0.09, F1F, 10, 4, 0.19), saum(s, F1F, 0.13, 0.05, 0.1)]
    for e in (-1, 1):
        o.append(huelle([Vector((x + e * 0.03 + a * 0.022, y - 0.02 - 0.03 * k, 0.15 + 0.1 * k)) for a in (-1, 1) for k in (0, 1)] + [Vector((x + e * 0.03 + a * 0.02, y - 0.06 - 0.03 * k, 0.15 + 0.1 * k)) for a in (-1, 1) for k in (0, 1)] + [Vector((x + e * 0.035, y - 0.1, 0.29))], F1F))
        o.append(kugel((x + e * 0.045, 0.238, 0.115), 0.013, PUP))
    return o + [kugel((x, 0.262, 0.088), 0.02, PINK), huelle([Vector((x + a * BW, b, z)) for a in (-1, 1) for b in (-0.12, 0.2) for z in (0, 0.025)], F2)]


def s7(s):  # Taucherflossen
    x = f.huefte(s)
    o = [huelle([Vector((x + a * BW * 0.9, b, z)) for a in (-1, 1) for b, z in ((-0.11, 0.0), (0.12, 0.0), (0.1, 0.11), (-0.1, 0.13))], F1L)]
    o.append(huelle([Vector((x + a * BW * 0.8, 0.08, z)) for a in (-1, 1) for z in (0.0, 0.07)] + [Vector((x + s * 0.03 + a * BW * 1.45, 0.44, z)) for a in (-1, 1) for z in (0.0, 0.02)] + [Vector((x + s * 0.03, 0.48, z)) for z in (0.0, 0.02)], F1L))
    return o + [huelle([Vector((x + k * BW * 0.6 + a * 0.012, 0.13, z)) for a in (-1, 1) for z in (0.02, 0.078)] + [Vector((x + s * 0.03 + k * BW * 1.05 + a * 0.012, 0.44, z)) for a in (-1, 1) for z in (0.0, 0.032)], F2L) for k in (-1, 0, 1)] + [saum(s, HAUT, 0.12, 0.06, 0.072)]


for i, fn in enumerate((s0, s1, s2, s3, s4, s5, s6, s7)):
    seiten("Sc%d" % i, "Leg", fn)

# ================================================================ Jacken (Schicht 0.035 über dem Hemd)
P = 0.036
OFFEN = lambda a: (pi / 2 + a, pi / 2 + 2 * pi - a)
RJ = ziel(P)


def mantel(m, z0, z1, a, plus=P, n=13):
    return loft_z(rumpf_bei(f, z0, z1, plus), m, n, OFFEN(a)) if a else loft_z(rumpf_bei(f, z0, z1, plus), m, 10)


def revers(m, x=0.115, z=1.06, h=0.3, rot=0.22, b=0.055):
    return [auf(RJ, s * (x + math.sin(rot) * dz), z + dz, (b, 0.03, h / 3 + 0.02), m, rot=rot * s) for s in (-1, 1) for dz in (-h / 3, 0, h / 3)]


# 1 Lederweste
teil("Ja1", "Torso", mantel(F1L, 0.54, 1.21, 0.42), *revers(F2L), *[auf(RJ, s * 0.17, 0.74, (0.12, 0.03, 0.09), F2L) for s in (-1, 1)], *[auf(RJ, 0.115, z, (0.03, 0.04, 0.03), GOLD) for z in (0.68, 0.8, 0.92)])
# 2 Regenjacke, geschlossen, mit Kapuze
teil("Ja2", "Torso", mantel(F1L, 0.47, 1.3, 0), loft_z([(0.43, 0.375, 0.3, 0.3, 0), (0.62, 0.315, 0.26, 0.25, 0)], F1L, 10), kragen(F1L, 0.05, 1.37), *[auf(RJ, 0, 0.56 + 0.12 * i, (0.035, 0.03, 0.13), F2L) for i in range(6)],
     *[auf(RJ, 0, z, (0.07, 0.046, 0.04), HOLZ) for z in (0.66, 0.86, 1.06)], *[auf(RJ, s * 0.18, 0.72, (0.13, 0.04, 0.05), F2L) for s in (-1, 1)],
     huelle([Vector((a * 0.22, -0.18, 1.32)) for a in (-1, 1)] + [Vector((a * 0.16, -0.37, 1.26)) for a in (-1, 1)] + [Vector((0, -0.37, 1.1)), Vector((0, -0.25, 1.04))] + [Vector((a * 0.12, -0.18, 1.4)) for a in (-1, 1)] + [Vector((a * 0.1, -0.31, 1.38)) for a in (-1, 1)], F1L))
seiten("Ja2", "Arm", lambda s: [aermel(s, F1L, 0.69, 1.16), buendchen(s, F2L, 0.68, 1.1, 0.03, 0.1)])
# 3 Fellweste
o = [mantel(F1F, 0.52, 1.2, 0.36)]
for z, nn in ((0.54, 11), (0.78, 11), (1.0, 11)):
    r = rumpf_bei(f, z, z + 0.02, P + 0.002)[0]
    for i in range(nn):
        a = pi / 2 + 0.5 + (2 * pi - 1.0) * i / (nn - 1)
        x, y = r[1] * math.cos(a), (r[2] if math.sin(a) > 0 else r[3]) * math.sin(a)
        tx, ty = -math.sin(a) * 0.075, math.cos(a) * 0.075
        o.append(huelle([Vector((x * 0.97 + k * tx, y * 0.97 + k * ty, z + 0.07)) for k in (-1, 1)] + [Vector((x * 1.07 + k * tx * 0.8, y * 1.07 + k * ty * 0.8, z + 0.03)) for k in (-1, 1)] + [Vector((x * 1.06, y * 1.06, z - 0.07))], F1F if (i + int(z * 10)) % 2 else F2F))
teil("Ja3", "Torso", *o, loft_z([(1.19, 0.3, 0.2, 0.22, 0), (1.26, 0.27, 0.19, 0.21, 0)], F2F, 13, OFFEN(0.5)))
# 4 Fliegerjacke mit Fellkragen
teil("Ja4", "Torso", mantel(F1L, 0.56, 1.24, 0.2), schale(f, F2L, 0.54, 0.61, P + 0.012, OFFEN(0.2), 13), loft_z([(1.2, 0.27, 0.215, 0.23, 0), (1.29, 0.24, 0.2, 0.22, 0), (1.35, 0.19, 0.17, 0.18, 0)], F2F, 13, OFFEN(0.45)),
     *[auf(RJ, s * 0.075, 1.12, (0.075, 0.05, 0.2), F2F, rot=0.35 * s) for s in (-1, 1)], *[auf(RJ, s * 0.19, 0.76, (0.09, 0.03, 0.035), GOLD, rot=0.6 * s) for s in (-1, 1)], auf(RJ, -0.18, 1.0, (0.1, 0.03, 0.07), GOLD))
seiten("Ja4", "Arm", lambda s: [aermel(s, F1L, 0.69, 1.16), buendchen(s, F2F, 0.67, 1.1, 0.05, 0.102)])
# 5 Frack mit Schößen
teil("Ja5", "Torso", mantel(F1, 0.64, 1.24, 0.36), *revers(F2, 0.12, 1.08, 0.28, 0.25, 0.07), *[auf(RJ, s * 0.15, z, (0.034, 0.03, 0.034), GOLD) for s in (-1, 1) for z in (0.72, 0.84)],
     *[huelle([Vector((s * x, y, z)) for x, z in ((0.03, 0.72), (0.28, 0.72), (0.25, 0.42), (0.1, 0.26), (0.05, 0.3)) for y in (-0.225 - (0.72 - z) * 0.12, -0.255 - (0.72 - z) * 0.12)], F1) for s in (-1, 1)], auf(RJ, 0.2, 1.05, (0.06, 0.04, 0.05), WEISS, rot=0.3))
seiten("Ja5", "Arm", lambda s: [aermel(s, F1, 0.7, 1.12), buendchen(s, WEISS, 0.655, 1.0, 0.05, 0.09), buendchen(s, F2, 0.7, 1.1, 0.03, 0.098)])
# 6 Poncho: Glocke mit Fransen, die Arme schauen unten heraus
PR = [(0.78, 0.5, 0.36, 0.34, 0), (0.98, 0.47, 0.315, 0.3, 0), (1.14, 0.42, 0.26, 0.26, 0), (1.24, 0.27, 0.2, 0.2, 0), (1.33, 0.17, 0.165, 0.14, 0)]
o = [loft_z(PR, F1, 12), loft_z([(0.77, 0.51, 0.37, 0.35, 0), (0.815, 0.507, 0.367, 0.347, 0)], F2, 12), loft_z([(1.3, 0.2, 0.19, 0.165, 0), (1.35, 0.175, 0.17, 0.145, 0)], F2, 12)]
for i in range(16):
    a = 2 * pi * i / 16
    c, sn = math.cos(a), math.sin(a)
    o.append(huelle([Vector((0.5 * c * k - 0.03 * sn * q, (0.36 if sn > 0 else 0.34) * sn * k + 0.03 * c * q, 0.78)) for k in (0.95, 1.01) for q in (-1, 1)] + [Vector((0.5 * c, 0.35 * sn, 0.69))], F2))
teil("Ja6", "Torso", *o)
# 7 Warnweste
teil("Ja7", "Torso", mantel(F1, 0.52, 1.21, 0.1), schale(f, SILBER, 0.62, 0.68, P + 0.01, OFFEN(0.1), 13), schale(f, SILBER, 0.78, 0.84, P + 0.01, OFFEN(0.1), 13),
     *[auf(RJ, s * 0.17, z, (0.06, 0.024, 0.13), SILBER, von=v) for s in (-1, 1) for z in (0.92, 1.03, 1.13) for v in (1, -1)], auf(RJ, 0, 0.86, (0.03, 0.02, 0.64), F2))


# ================================================================ Umhänge (Schicht 0.06, weht im Shader: figur.gdshader kennt sie am Namen Um)
def umhang(m, unten=0.3, breit=1.0, zacken=0, dick=0.02, m2=None, oben=1.27):
    o, n, st = [], 8, 5
    def P(u, v, tief):   # u -1..1 quer, v 0 oben .. 1 unten
        z = oben + (unten - oben) * v
        w = (0.27 + 0.17 * min(1.0, v * 2.2) + 0.06 * v) * breit
        y = -(0.225 + 0.075 * min(1.0, v * 3)) * (1 - 0.32 * u * u) - 0.03 * v
        y -= 0.02 * math.cos(u * 3 * pi) * v
        if v == 1 and zacken:
            z += 0.07 * abs(((u + 1) * zacken / 2) % 1 - 0.5) * 2
        return Vector((u * w, y - tief, z))
    bm = bmesh.new()
    g = [[[bm.verts.new(P(-1 + 2 * i / (n * (2 if zacken else 1)), j / st, t)) for i in range(n * (2 if zacken else 1) + 1)] for j in range(st + 1)] for t in (0.0, dick)]
    k = len(g[0][0])
    for t in (0, 1):
        for j in range(st):
            for i in range(k - 1):
                q = (g[t][j][i], g[t][j][i + 1], g[t][j + 1][i + 1], g[t][j + 1][i])
                bm.faces.new(q)
    for j in range(st):
        for i in (0, k - 1):
            bm.faces.new((g[0][j][i], g[1][j][i], g[1][j + 1][i], g[0][j + 1][i]))
    for i in range(k - 1):
        for j in (0, st):
            bm.faces.new((g[0][j][i], g[0][j][i + 1], g[1][j][i + 1], g[1][j][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    from figur_kit import _obj
    o.append(_obj(bm, m))
    return o, P


def schliesse(m, m2=GOLD):
    return [loft_z([(1.2, 0.3, 0.215, 0.24, 0), (1.27, 0.25, 0.2, 0.22, 0), (1.32, 0.19, 0.18, 0.18, 0)], m, 13, OFFEN(0.55)), *[kugel((s * 0.13, 0.205, 1.235), 0.034, m2) for s in (-1, 1)], glied([(-0.13, 0.215, 1.23), (0, 0.24, 1.2), (0.13, 0.215, 1.23)], 0.012, m2, 5)]


o, _ = umhang(F1); teil("Um1", "Torso", *o, *schliesse(F1))
o, PU = umhang(GRUEN, 0.42, 0.98)
for j in range(5):
    for i in range(6):
        u, v = -0.86 + 1.72 * (i + 0.5 * (j % 2)) / 5.5, 0.12 + 0.2 * j
        p = PU(u, v, 0.03)
        o.append(huelle([p + Vector((a * 0.075, 0.012, 0.02)) for a in (-1, 1)] + [p + Vector((0, -0.02, 0.07)), p + Vector((0, -0.028, 0.0)), p + Vector((0, 0.0, -0.13))], (GRUEN2, GRUEN, F1)[(i + j) % 3]))
teil("Um2", "Torso", *o, *schliesse(GRUEN2, HOLZ))
o, PU = umhang(F1, 0.24, 1.06)
o += [kugel(PU(-1 + i / 4.0, 0.985, 0.012), 0.062, FELLW, 1.15, 0.8, 0.8) for i in range(9)]
o += [kugel(PU(s, v, 0.01), 0.05, FELLW, 0.8, 0.9, 1.5) for s in (-1, 1) for v in (0.2, 0.36, 0.52, 0.68, 0.84)]
teil("Um3", "Torso", *o, loft_z([(1.18, 0.33, 0.235, 0.26, 0), (1.26, 0.3, 0.225, 0.25, 0), (1.32, 0.22, 0.2, 0.2, 0)], FELLW, 13, OFFEN(0.45)),
     *[kugel((0.29 * math.cos(a), 0.235 * math.sin(a), 1.24), 0.018, SCHWARZ) for a in (0.2, 0.9, 2.24, 2.94, 3.9, 4.7, 5.5)], glied([(-0.12, 0.24, 1.22), (0, 0.265, 1.19), (0.12, 0.24, 1.22)], 0.014, GOLD, 5))
o, PU = umhang(F1, 0.36, 1.0)
for i, (u, v, m) in enumerate(((-0.55, 0.3, F2), (0.35, 0.42, ROT), (-0.2, 0.62, GELB), (0.62, 0.74, BLAU), (-0.66, 0.84, GRUEN2), (0.12, 0.88, F2), (0.05, 0.22, BLAU))):
    p = PU(u, v, 0.024)
    o.append(box((0.15, 0.014, 0.14), p, m, rot=(0, 0.3 * (-1) ** i, 0)))
    o += [box((0.03, 0.02, 0.008), p + Vector((a * 0.075, 0, 0.03)), SCHNUR) for a in (-1, 1)]
teil("Um4", "Torso", *o, *schliesse(F2, HOLZ))
o, _ = umhang(F1, 0.24, 1.1, 5); teil("Um5", "Torso", *o, loft_z([(1.2, 0.3, 0.215, 0.24, 0), (1.3, 0.25, 0.2, 0.23, -0.01), (1.44, 0.31, 0.16, 0.29, -0.03)], F2, 13, OFFEN(0.9)), kugel((0, 0.235, 1.2), 0.04, ROT), glied([(-0.16, 0.2, 1.235), (0, 0.235, 1.2), (0.16, 0.2, 1.235)], 0.012, GOLD, 5))

# ================================================================ Um den Hals
hz = lambda z, k: [(z - 0.045, 0.2 * k, 0.185 * k, 0.17 * k, 0), (z, 0.225 * k, 0.21 * k, 0.19 * k, 0), (z + 0.045, 0.19 * k, 0.175 * k, 0.16 * k, 0)]
teil("Ha1", "Torso", loft_z(hz(1.275, 1.06), F1, 10), loft_z(hz(1.33, 0.95), F1, 10), *[auf(RJ, 0.13, 1.17 - 0.09 * i, (0.1, 0.045, 0.095), F1 if i % 2 else F2, rot=-0.08, tiefe=-0.004) for i in range(4)],
     *[auf(RJ, 0.13 + 0.03 * q, 0.835, (0.018, 0.03, 0.05), F2, tiefe=-0.004) for q in (-1, 0, 1)])  # Schal
fl = lambda s: huelle([Vector((s * 0.015, y, 1.235 + z)) for y in (0.235, 0.28) for z in (-0.022, 0.022)] + [Vector((s * 0.115, y, 1.235 + z)) for y in (0.225, 0.275) for z in (-0.058, 0.058)], F1)
teil("Ha2", "Torso", fl(-1), fl(1), kugel((0, 0.262, 1.235), 0.032, F2), loft_z([(1.225, 0.23, 0.2, 0.18, 0), (1.255, 0.215, 0.19, 0.17, 0)], F2, 10))  # Fliege
teil("Ha3", "Torso", loft_z(hz(1.28, 1.02), F1, 10), huelle([Vector((s * 0.17, 0.2, 1.27)) for s in (-1, 1)] + [Vector((0, 0.3, 1.24)), Vector((0, 0.3, 1.02)), Vector((0, 0.24, 1.27))] + [Vector((s * 0.09, 0.285, 1.15)) for s in (-1, 1)], F1),
     huelle([Vector((s * 0.05, -0.2, 1.29)) for s in (-1, 1)] + [Vector((s * 0.11, -0.27, 1.17)) for s in (-1, 1)] + [Vector((0, -0.24, 1.24)), Vector((0, -0.25, 1.3))], F2))  # Halstuch
o = []
for i in range(14):
    a = 2 * pi * i / 14
    c, sn = math.cos(a), math.sin(a)
    z = 1.18 - 0.1 * max(0, sn) + 0.05 * max(0, -sn)
    r = rumpf_bei(f, min(z, 1.2), 1.31, 0.05)[0]
    p = Vector((min(r[1], 0.29) * c, (r[2] if sn > 0 else r[3]) * sn, z))
    o.append(kugel(p, 0.052, (PINK, GELB, F1, WEISS)[i % 4], 1, 0.9, 0.9)); o.append(kugel(p * 1.0 + Vector((0.03 * c, 0.045 * sn, 0.0)), 0.02, GELB if i % 4 != 1 else ROT))
teil("Ha4", "Torso", *o)  # Blumenkette
o = [glied([(s * 0.17, 0.12, 1.29), (s * 0.13, 0.235, 1.14), (s * 0.05, 0.29, 0.99), (0, 0.295, 0.96)], 0.018, F1, 5) for s in (-1, 1)]
med = [Vector((0.075 * math.cos(2 * pi * i / 10), y, 0.92 + 0.075 * math.sin(2 * pi * i / 10))) for i in range(10) for y in (0.285, 0.315)]
teil("Ha5", "Torso", *o, huelle(med, GOLD), box((0.018, 0.02, 0.06), (0.004, 0.318, 0.918), F2), box((0.024, 0.02, 0.016), (-0.008, 0.318, 0.942), F2))  # Medaille

for o in list(bpy.context.scene.objects):
    if o not in alle:
        weg(o)
out = os.path.join(os.path.dirname(__file__), "..", "models", "figur218.glb")
export(out, alle)
n = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in alle}
print("OK", len(alle), "Teile", sum(n.values()), "Dreiecke")
print({k: v for k, v in n.items() if v > 300})
if "--blend" in sys.argv:
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[-1])
