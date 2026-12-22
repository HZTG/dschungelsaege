# Faultier "Fritz": sitzt auf einem Baumstamm am Lagerfeuer und spielt Gitarre. Cousine "Fine": eigene Figur an der Marimba,
# ohne Gitarre, je ein Schlegel fest in der Hand (die Arme schwingen in dorf.gd über die Platten).
# Figuren-Baukasten (art/figur_kit.py): facettierte Lofts und Hüllen statt Klötze.
# Blender: z oben, Gesicht +Y (Godot -Z). Teile: FritzKoerper (mit Stamm, Beinen, Gitarre, linkem Arm), FritzKopf (Hals),
# FritzArm (Schlagarm, Schulter); FineKoerper, FineKopf (Hals), FineArmL/R (Schulter, Schlegelkopf ruht auf Plattenhöhe).
import sys, os, math, random
import bpy
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import *
from mathutils import Matrix, Vector
random.seed(11)
D = os.path.dirname(__file__)
FUR = mat("SlothFur", (0.56, 0.45, 0.33)); FURD = mat("SlothFurDark", (0.4, 0.31, 0.22)); FURL = mat("SlothFurLight", (0.7, 0.6, 0.45))
FACE = mat("SlothFace", (0.9, 0.82, 0.66)); EYE = mat("SlothEyeStripe", (0.24, 0.16, 0.1)); WHITE = mat("EyeWhite", (0.97, 0.97, 0.95))
BLACK = mat("Pupil", (0.06, 0.05, 0.05)); NOSE = mat("SlothNose", (0.18, 0.12, 0.1)); MOUTH = mat("Mouth", (0.45, 0.2, 0.18))
CLAW = mat("Claw", (0.93, 0.89, 0.76)); STRAW = mat("StrawHat", (0.92, 0.77, 0.4)); RIB = mat("HatBand", (0.75, 0.18, 0.15))
GUIT = mat("GuitarBody", (0.88, 0.5, 0.18)); GUITD = mat("GuitarDark", (0.33, 0.19, 0.09)); HOLE = mat("SoundHole", (0.12, 0.07, 0.04)); STR = mat("String", (0.92, 0.92, 0.85), 0.8, 0.3)
SHIRT = mat("HawaiiShirt", (0.14, 0.58, 0.62)); FLOWER = mat("Flower", (0.98, 0.86, 0.35)); FLOWR = mat("FlowerRed", (0.95, 0.35, 0.3))
BARK = mat("LogBark", (0.42, 0.28, 0.16)); RING = mat("LogRing", (0.85, 0.68, 0.45))
# Fine: helleres, rötliches Fell, Sommerkleid, Blüte am Ohr
FFUR = mat("FineFur", (0.72, 0.56, 0.44)); FFURD = mat("FineFurDark", (0.52, 0.38, 0.3)); FFACE = mat("FineFace", (0.97, 0.88, 0.76))
KLEID = mat("FineKleidStoff", (0.92, 0.45, 0.55)); TUPF = mat("FineKleidTupfen", (0.99, 0.95, 0.9)); LIPS = pm("Lips")
STIEL = mat("SchlegelStiel", (0.82, 0.64, 0.42)); MALLET = mat("Schlegel", (0.95, 0.85, 0.5))
parts = {}


def kopie(obs):
    out = []
    for o in obs:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        out.append(c)
    return out


def zotteln(c, rx, ry, rz, n, m, z0=-0.6):
    """Fellzotteln als kleine, nach unten spitze Keile rund um eine Form."""
    out = []
    for i in range(n):
        a = random.uniform(0, math.tau); b = random.uniform(z0, 0.8)
        p = (c[0] + math.cos(a) * math.cos(b) * rx, c[1] + math.sin(a) * math.cos(b) * ry, c[2] + math.sin(b) * rz)
        out.append(keil((0.09, 0.06, 0.12), p, m, (0.2, 0.3), rot=(0.25 * math.sin(a), -0.25 * math.cos(a), a)))
    return out


def kopf_gross(h):
    """Großer Kopf wie bei allen Figuren, um den Hals vergrößert."""
    v = Vector((0, 0, 1.2))
    for o in h:
        o.matrix_world = Matrix.Translation(v) @ Matrix.Scale(1.15, 4) @ Matrix.Translation(-v) @ o.matrix_world


def stamm():
    return [cyl(0.26, 1.5, (0, 0.05, 0.26), BARK, 9, rot=(0, math.pi / 2, 0)), cyl(0.22, 0.02, (0.76, 0.05, 0.26), RING, 9, rot=(0, math.pi / 2, 0)),
            cyl(0.22, 0.02, (-0.76, 0.05, 0.26), RING, 9, rot=(0, math.pi / 2, 0))]


def rumpf_sitzend(fur, furd, furl):
    """Birnenförmiger Sitzkörper, heller Bauch, Beine hängen über den Stamm, lange Krallenfüße."""
    r = loft_z([(0.5, 0.3, 0.26, 0.26, 0.0), (0.7, 0.36, 0.31, 0.28, 0.02), (0.9, 0.35, 0.29, 0.27, 0.02), (1.08, 0.3, 0.24, 0.24, 0.0),
                (1.2, 0.19, 0.17, 0.17, 0.0)], fur, 10)
    k = [r, kugel((0, 0.24, 0.84), 0.2, furl, 0.95, 0.35, 1.2)]
    for s in (-1, 1):
        k += [glied([(0.2 * s, 0.05, 0.56), (0.21 * s, 0.36, 0.5), (0.22 * s, 0.42, 0.24)], [0.11, 0.1, 0.09], furd),
              huelle([Vector((0.22 * s + a * 0.09, y, z)) for a in (-1, 1) for (y, z) in ((0.36, 0.16), (0.36, 0.04), (0.56, 0.04), (0.54, 0.1))], fur)]
        k += [glied([(0.22 * s + c * 0.05, 0.54, 0.07), (0.22 * s + c * 0.055, 0.66, 0.03)], [0.018, 0.006], CLAW, 4) for c in (-1, 0, 1)]
    return k, r


def hand_krallen(p, m, vor=(0, 0.1, 0.05)):
    """Pfote als Knolle mit drei langen Krallen."""
    p = Vector(p)
    o = [kugel(p, 0.075, m, 1.0, 0.9, 0.9)]
    o += [glied([p + Vector((c * 0.035, 0.03, 0.0)), p + Vector((c * 0.04 + vor[0], vor[1], vor[2]))], [0.015, 0.005], CLAW, 4) for c in (-1, 0, 1)]
    return o


def kopf_faultier(fur, furd, face, lid, frau=False):
    """Fellkranz, helle Gesichtsmaske, schräge dunkle Augenstreifen, müde Lider, breites Lächeln."""
    k = knolle((0, 0.02, 1.43), 0.27, 0.24, 0.23, fur, 12, 5)
    m = kugel((0, 0.15, 1.41), 0.21, face, 1.15, 0.5, 0.85)
    sn = kugel((0, 0.25, 1.31), 0.11, face, 1.25, 0.6, 0.7)
    h = [k, m, sn, kugel((0, 0.32, 1.36), 0.045, NOSE, 1.3, 0.7, 0.8), auf(sn, 0, 1.275, (0.11, 0.02, 0.024), LIPS if frau else MOUTH)]
    h += [auf(sn, 0.065 * s, 1.29, (0.05, 0.02, 0.022), LIPS if frau else MOUTH, rot=-0.6 * s) for s in (-1, 1)]
    for s in (-1, 1):
        fleck = scheibe(m, 0.12 * s, 1.445, 0.215, 0.14, EYE, 0.02, rot=0.4 * s)
        h += [fleck, *auge(fleck, 0.108 * s, 1.455, 0.105, 0.11, -0.008 * s, WHITE, BLACK),
              auf(fleck, 0.108 * s, 1.502, (0.115, 0.034, 0.03), lid, tiefe=-0.014, rot=0.12 * s),  # verschlafenes Lid
              scheibe(sn, 0.13 * s, 1.325, 0.055, 0.036, pm("LipsWange"), 0.014),
              kugel((0.27 * s, -0.01, 1.46), 0.06, furd, 0.5, 0.8, 0.9)]
        if frau:  # Wimpern außen
            h.append(auf(m, 0.165 * s, 1.49, (0.035, 0.036, 0.014), BLACK, rot=-0.5 * s, tiefe=-0.02))
    h += zotteln((0, -0.02, 1.45), 0.26, 0.22, 0.22, 9, fur, z0=-0.1)
    return h, k


# ---------------------------------------------------------------- Fritz
k, rf = rumpf_sitzend(FUR, FURD, FURL)
k = stamm() + k
hemd = loft_z([(0.72, 0.385, 0.33, 0.3, 0.02), (0.9, 0.375, 0.31, 0.29, 0.02), (1.08, 0.32, 0.26, 0.26, 0.0), (1.18, 0.23, 0.2, 0.2, 0.0)],
              SHIRT, 10, bogen=(math.pi / 2 + 0.5, 2.5 * math.pi - 0.5))  # offenes Hawaiihemd
k.append(hemd)
for i, (x, z) in enumerate(((0.3, 1.02), (-0.33, 0.86), (0.33, 0.8), (-0.28, 1.06))):
    k.append(auf(hemd, x, z, (0.08, 0.02, 0.08), FLOWER if i % 2 else FLOWR, rot=0.6))
for x, z in ((0.25, 0.9), (-0.22, 0.96)):
    k.append(auf(hemd, x, z, (0.08, 0.02, 0.08), FLOWR, rot=0.2, von=-1))
k += zotteln((0, 0, 0.95), 0.33, 0.27, 0.3, 8, FURD)
# Gitarre schräg vor dem Bauch, Hals nach links oben (Hals, Saiten und Kopf auf einer Linie)
g = [loft_pfad([((0.34, 0.4, 0.79), 0.08, 0.05), ((0.27, 0.4, 0.79), 0.19, 0.06), ((0.12, 0.4, 0.79), 0.21, 0.06), ((-0.03, 0.4, 0.8), 0.14, 0.06),
                ((-0.16, 0.4, 0.81), 0.16, 0.06), ((-0.3, 0.4, 0.82), 0.09, 0.05)], GUIT, 10)]  # Korpus mit Taille
g += [cyl(0.085, 0.02, (0.0, 0.47, 0.8), HOLE, 12, rot=(math.pi / 2, 0, 0)), cyl(0.1, 0.012, (0.0, 0.468, 0.8), GUITD, 12, rot=(math.pi / 2, 0, 0)),
      box((0.04, 0.03, 0.16), (0.2, 0.47, 0.77), GUITD)]
drehe(g, (0.0, 0.4, 0.8), (0, 0.32, 0))
ang = 0.32
C = (0.05, 0.4, 0.8)
dv = (-math.cos(ang), 0.0, math.sin(ang))


def along(t, dy=0.0):
    return (C[0] + dv[0] * t, C[1] + dy, C[2] + dv[2] * t)


g += [box((0.75, 0.07, 0.08), along(0.68, 0.02), GUITD, 0.01, rot=(0, ang, 0)),   # Hals
      box((0.22, 0.08, 0.13), along(1.15, 0.02), GUITD, 0.02, rot=(0, ang, 0)),   # Kopf
      box((0.02, 0.075, 0.09), along(1.04, 0.025), CLAW, rot=(0, ang, 0))]          # Sattel
for i in range(4):  # Bünde
    g.append(box((0.012, 0.075, 0.085), along(0.45 + i * 0.13, 0.025), STR, rot=(0, ang, 0)))
for i in range(6):  # Saiten vom Steg bis zum Sattel
    off = (i - 2.5) * 0.012
    c = along(0.43, 0.065)
    g.append(box((1.24, 0.006, 0.006), (c[0] + dv[2] * off, c[1], c[2] - dv[0] * off), STR, rot=(0, ang, 0)))
for i in range(3):  # Stimmwirbel
    for sd in (-1, 1):
        c = along(1.09 + i * 0.05, 0.02)
        g.append(box((0.03, 0.03, 0.06), (c[0] + dv[2] * sd * 0.08, c[1], c[2] - dv[0] * sd * 0.08), CLAW, rot=(0, ang, 0)))
# linker Arm greift den Hals (lange Krallen)
arm_l = [glied([(-0.3, 0.03, 1.12), (-0.52, 0.18, 1.0), (-0.72, 0.4, 1.04)], [0.085, 0.075, 0.065], FUR)] + hand_krallen((-0.75, 0.45, 1.06), FURL, (0, 0.06, 0.08))
# Auf der Bühne (bandspiel.gd) rutscht die Greifhand am Hals: Rumpf ohne linken Arm und der Arm als eigene Teile
rumpf_b = kopie(k + g)
greif_b = kopie(arm_l)
parts["FritzKoerper"] = join(k + g + arm_l, "FritzKoerper", origin=(0, 0, 0))
parts["FritzRumpf"] = join(rumpf_b, "FritzRumpf", origin=(0, 0, 0))
parts["FritzGreif"] = join(greif_b, "FritzGreif", origin=(0, 0, 0))
h, kf = kopf_faultier(FUR, FURD, FACE, FURL)
h += hut(0.48, 0.27, 0.2, STRAW, band=RIB, z0=1.69, n=14)
h += [kugel((0.22, 0.16, 1.77), 0.055, FLOWR), kugel((0.22, 0.2, 1.77), 0.025, FLOWER)]
kopf_gross(h)
parts["FritzKopf"] = join(h, "FritzKopf", origin=(0, 0, 1.2))
# Schlagarm rechts mit langen Krallen über dem Schallloch
a = [glied([(0.32, 0.03, 1.12), (0.44, 0.2, 0.98), (0.26, 0.42, 0.88)], [0.085, 0.075, 0.065], FUR)] + hand_krallen((0.22, 0.45, 0.86), FURL, (0, 0.1, -0.06))
parts["FritzArm"] = join(a, "FritzArm", origin=(0.38, 0, 1.18))

# ---------------------------------------------------------------- Cousine Fine (Marimba)
k, rfi = rumpf_sitzend(FFUR, FFURD, FFACE)
kleid = loft_z([(0.5, 0.4, 0.36, 0.34, 0.03), (0.62, 0.38, 0.33, 0.3, 0.02), (0.9, 0.365, 0.3, 0.28, 0.02), (1.08, 0.31, 0.25, 0.25, 0.0),
                (1.16, 0.25, 0.21, 0.21, 0.0)], KLEID, 10)
k = stamm() + k + [kleid]
for x, z in ((0.0, 0.95), (0.2, 0.75), (-0.22, 0.8), (0.25, 1.02), (-0.15, 1.05), (0.08, 0.66)):
    k.append(auf(kleid, x, z, (0.05, 0.02, 0.05), TUPF))
    k.append(auf(kleid, -x, z + 0.03, (0.05, 0.02, 0.05), TUPF, von=-1))
k += [loft_z([(1.12, 0.27, 0.23, 0.23, 0.0), (1.17, 0.24, 0.21, 0.21, 0.0)], TUPF, 10)]  # Kragen
k += zotteln((0, 0, 1.0), 0.3, 0.25, 0.22, 5, FFURD, z0=0.2)
parts["FineKoerper"] = join(k, "FineKoerper", origin=(0, 0, 0))
h, kfi = kopf_faultier(FFUR, FFURD, FFACE, FFACE, frau=True)
for i in range(5):  # Blüte am rechten Ohr
    w = i * math.tau / 5
    h.append(kugel((0.24 + 0.045 * math.cos(w), 0.05, 1.6 + 0.045 * math.sin(w)), 0.035, FLOWR, 1, 0.5, 1))
h += [kugel((0.24, 0.07, 1.6), 0.025, FLOWER), loft_z([(1.57, 0.26, 0.235, 0.24, 0.0), (1.61, 0.25, 0.225, 0.235, -0.01)], KLEID, 12)]  # Haarband
kopf_gross(h)
parts["FineKopf"] = join(h, "FineKopf", origin=(0, 0, 1.2))
# Arme mit Schlegel: Kopf des Schlegels ruht in Ruhe genau auf Plattenhöhe vor ihr (Marimba in dorf.gd)
for s, nm in ((-1, "FineArmL"), (1, "FineArmR")):
    sh = Vector((0.33 * s, 0.04, 1.14)); el = Vector((0.4 * s, 0.28, 0.94)); hd = Vector((0.26 * s, 0.5, 0.86)); kopf_s = Vector((0.2 * s, 0.81, 0.62))
    a = [glied([sh, el, hd], [0.08, 0.07, 0.062], FFUR)] + hand_krallen(hd, FFACE, (0, 0.03, 0.09))
    a += [glied([hd + (hd - kopf_s).normalized() * 0.06, kopf_s], 0.013, STIEL, 5), kugel(kopf_s, 0.04, MALLET)]
    parts[nm] = join(a, nm, origin=tuple(sh))

export(os.path.join(D, "..", "models", "faultier.glb"))
render_icon(os.path.join(D, "..", "icons", "faultier.png"), [parts[n] for n in ("FritzKoerper", "FritzKopf", "FritzArm")], 128, cam_dir=(0.5, 1.6, 0.5))
print("OK", {k: len(v.data.polygons) for k, v in parts.items()})
