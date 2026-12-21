# Gemeinsamer Figuren-Baukasten (Figuren-Kritik, Abschnitt A): eine Familie für Spieler, Lehrling, Kunden,
# Dorf-Leute, Stammkunden und Ronny. Maße in "Spieler-Metern" (g = 1: Hüfte 0.55, Schulter 1.12, Hals 1.5,
# Kopf 0.46 = 3.75 Köpfe). Jede Figur wird mit g gleichmäßig skaliert, damit Köpfe, Hände und Augen überall
# gleich gebaut sind. Blender: z oben, Gesicht +Y (Godot -Z).
# Materialnamen treffen main.DETAIL_TEX (Skin/Beard/Hair/Shirt/Hose/Jeans/Leather/Boot/Fur/Metal) bzw. MIX_KEIN
# (EyeWhite/Pupil/Mouth), damit alle Figuren dieselbe 16-px-pro-Meter-Kachel bekommen.
import math
import bmesh
from mathutils import Euler, Matrix, Vector
from lib import box, cyl, ico, join, mat, prism

# ---------------------------------------------------------------- Palette (sRGB)
PAL = {
    "Skin": (0.95, 0.68, 0.5), "SkinHell": (0.98, 0.78, 0.62), "SkinWarm": (0.82, 0.56, 0.38), "SkinDunkel": (0.6, 0.4, 0.27),
    "Beard": (0.42, 0.18, 0.06), "BeardLight": (0.55, 0.26, 0.09),
    "HairRot": (0.72, 0.32, 0.1), "HairBraun": (0.42, 0.25, 0.12), "HairGrau": (0.78, 0.78, 0.76), "HairWeiss": (0.93, 0.92, 0.88),
    "HairSchwarz": (0.12, 0.1, 0.1),
    "EyeWhite": (0.97, 0.96, 0.92), "Pupil": (0.06, 0.05, 0.05), "Mouth": (0.45, 0.16, 0.13),
    "Leather": (0.38, 0.2, 0.08), "Boot": (0.33, 0.18, 0.08), "Sole": (0.1, 0.07, 0.05), "Gold": (1.0, 0.72, 0.15),
}
TEILE = ("LegL", "LegR", "Torso", "ArmL", "ArmR", "Head")
PIVOT = {"LegL": (-0.17, 0, 0.55), "LegR": (0.17, 0, 0.55), "ArmL": (-0.4, 0, 1.12), "ArmR": (0.4, 0, 1.12), "Head": (0, 0, 1.5), "Torso": (0, 0, 0)}
H = 1.5  # Hals-Pivot, Kopfmitte


def pm(name, rgb=None, **kw):
    """Material aus der Palette (oder eigene Farbe)."""
    return mat(name, rgb or PAL[name], **kw)


def keil(size, loc, m, unten=(0.4, 0.5), vor=0.0, rot=(0, 0, 0), bevel=0.0):
    """Quader, dessen Unterseite auf unten=(sx, sy) zusammenläuft und um vor nach +Y rückt: Bart-Zotte, Haarsträhne."""
    o = box(size, loc, m, rot=rot)
    bm = bmesh.new(); bm.from_mesh(o.data)
    for v in bm.verts:
        if v.co.z < 0:
            v.co.x *= unten[0]; v.co.y *= unten[1]; v.co.y += vor
    bm.to_mesh(o.data); bm.free()
    if bevel:
        from lib import _finish
        _finish(o, None, bevel)
    return o


def drehe(objs, pivot, euler):
    """Dreht Teile um einen Gelenkpunkt (für feste Posen: Arm am Bass, Buch im Arm)."""
    p = Vector(pivot)
    r = Matrix.Translation(p) @ Euler(euler, 'XYZ').to_matrix().to_4x4() @ Matrix.Translation(-p)
    for o in objs:
        o.matrix_world = r @ o.matrix_world
    return objs


def zeige(objs, pivot, ziel, strecke=1.0):
    """Richtet einen hängenden Arm (Schulter = pivot) auf ziel aus; strecke > 1 macht ihn länger (Waschbär-Arme)."""
    p = Vector(pivot)
    q = Vector((0, 0, -1)).rotation_difference((Vector(ziel) - p).normalized())
    r = Matrix.Translation(p) @ q.to_matrix().to_4x4() @ Matrix.Scale(strecke, 4, (0, 0, 1)) @ Matrix.Translation(-p)
    for o in objs:
        o.matrix_world = r @ o.matrix_world
    return objs


class Figur:
    """Sammelt Teile je Gelenk und skaliert am Ende alles mit g (Ursprung = zwischen den Füßen)."""

    def __init__(self, g=1.0, breit=1.0):
        self.g = g
        self.b = breit
        self.t = {k: [] for k in TEILE}

    def add(self, teil, *objs):
        self.t[teil] += list(objs)
        return objs

    def pivot(self, teil):
        x, y, z = PIVOT[teil]
        if teil.startswith("Arm"):
            x *= self.b
        return (x * self.g, y * self.g, z * self.g)

    def fertig(self, namen=None, einzeln=None):
        """namen: Teil -> Objektname (fehlende Teile wandern in "Torso"). einzeln: ein Objekt für alles."""
        g = self.g
        for objs in self.t.values():
            for o in objs:
                o.location = o.location * g
                o.scale = o.scale * g
        if einzeln:
            return join([o for objs in self.t.values() for o in objs], einzeln)
        namen = namen or {k: k for k in TEILE}
        res = {}
        rest = []
        for teil, objs in self.t.items():
            if teil in namen and objs:
                res[teil] = join(objs, namen[teil], self.pivot(teil))
            else:
                rest += objs
        if rest:
            tor = res.get("Torso")
            alles = rest + ([tor] if tor else [])
            res["Torso"] = join(alles, namen.get("Torso", "Torso"))
        return res


# ---------------------------------------------------------------- Körper
def beine(f, hose, schuh=None, stulpe=None, kurz=False, pfote=False):
    schuh = schuh or pm("Boot")
    sohle = schuh if pfote else pm("Sole")
    for side, nm in [(-1, "LegL"), (1, "LegR")]:
        x = 0.17 * side
        o = [box((0.25, 0.27, 0.36), (x, 0, 0.38), hose, 0.03, taper=(1.08, 1.05)),
             box((0.27, 0.36, 0.13), (x, 0.05, 0.1), schuh, 0.04),
             box((0.29, 0.42, 0.045), (x, 0.06, 0.022), sohle, 0.01),
             box((0.23, 0.1, 0.07), (x, 0.22, 0.12), schuh, 0.03),                       # Stiefelkappe
             box((0.03, 0.02, 0.1), (x - 0.03, 0.185, 0.16), pm("Leather"), 0.0),        # Schnürung
             box((0.03, 0.02, 0.1), (x + 0.03, 0.185, 0.16), pm("Leather"), 0.0)]
        if pfote:  # Tierfuß: keine Schnürung, Zehen-Kerben
            o = o[:4] + [box((0.03, 0.04, 0.05), (x + d, 0.27, 0.06), sohle, 0.0) for d in (-0.06, 0.0, 0.06)]
        if stulpe:
            o.append(box((0.28, 0.3, 0.08), (x, 0, 0.2), stulpe, 0.02))
        if kurz:  # nackte Wade unter kurzer Hose / Rock
            o[0] = box((0.25, 0.27, 0.16), (x, 0, 0.48), hose, 0.03)
            o.append(box((0.18, 0.2, 0.22), (x, 0, 0.28), kurz, 0.03))
        f.add(nm, *o)


def rumpf(f, hemd, hose, guertel=None, schnalle=None, kragen=None, bauch=0.0, rock=None):
    """V-förmiger Oberkörper (breite Brust, schmalere Hüfte), Gürtel, Hosenbund, Kragen."""
    b = f.b
    guertel = guertel or pm("Leather")
    t = [box((0.62 * b, 0.42, 0.6), (0, 0, 0.93), hemd, 0.07, 2, taper=(1.14, 1.04)),
         box((0.58 * b, 0.38, 0.16), (0, 0, 0.6), guertel if not rock else hemd, 0.03),
         box((0.5 * b, 0.4, 0.1), (0, 0, 0.5), hose, 0.03),
         box((0.34, 0.3, 0.08), (0, 0.02, 1.24), kragen or hemd, 0.03)]
    if not rock:
        t[1] = box((0.6 * b, 0.44, 0.09), (0, 0, 0.6), guertel, 0.02)
    if schnalle:
        t.append(box((0.14, 0.05, 0.1), (0, 0.225, 0.6), schnalle, 0.015))
    if bauch:
        t.append(box((0.5 * b, 0.14 * bauch + 0.04, 0.34), (0, 0.18 + 0.05 * bauch, 0.78), hemd, 0.06))
    for side in (-1, 1):  # Kragenspitzen
        t.append(box((0.13, 0.04, 0.11), (0.09 * side, 0.18, 1.23), kragen or hemd, 0.01, rot=(0.3, 0, 0.5 * side)))
    if rock:  # Rock/Kleid: weiter Kegel über den Oberschenkeln
        t.append(box((0.6 * b, 0.46, 0.42), (0, 0, 0.38), rock, 0.05, taper=(0.82, 0.86)))
    f.add("Torso", *t)


def hand(x, z, m, side, offen=False):
    """Fausthand (Megabonk-Fäustling): Handfläche, Fingerblock, Daumen."""
    o = [box((0.16, 0.17, 0.12), (x, 0.0, z + 0.03), m, 0.03),
         box((0.16, 0.13, 0.1), (x, 0.045, z - 0.07) if not offen else (x, 0.0, z - 0.09), m, 0.03),
         box((0.06, 0.08, 0.08), (x - 0.075 * side, 0.07, z + 0.0), m, 0.015, rot=(0, 0, -0.3 * side))]
    return o


def arme(f, aermel, haut, krempel=None, handschuh=None, lang=False, nur=None):
    b = f.b
    for side, nm in [(-1, "ArmL"), (1, "ArmR")]:
        if nur and nm != nur:
            continue
        x = 0.4 * side * b
        a = [box((0.22, 0.24, 0.32), (x, 0, 0.98), aermel, 0.05, taper=(1.12, 1.1)),
             box((0.26, 0.28, 0.17), (x - 0.01 * side, 0, 1.15), aermel, 0.06)]                         # Schulter
        if lang:
            a.append(box((0.2, 0.22, 0.2), (x, 0, 0.75), aermel, 0.04, taper=(1.05, 1.05)))
            a.append(box((0.21, 0.23, 0.05), (x, 0, 0.665), krempel or aermel, 0.015))
        else:
            a.append(box((0.24, 0.26, 0.08), (x, 0, 0.83), krempel or aermel, 0.02))             # Krempe
            a.append(box((0.16, 0.18, 0.16), (x, 0, 0.73), haut, 0.03, taper=(0.92, 0.92)))
        a += hand(x, 0.6, handschuh or haut, side)
        f.add(nm, *a)


# ---------------------------------------------------------------- Kopf
def kopf(f, haut, haar=None, haarstil="kurz", bart=None, bart2=None, bartstil=None, brauen=None,
         blick="hart", mund=True, nase=1.0, ohren=True, kopf=(0.46, 0.44, 0.46)):
    """Kopf mit Hals, Ohren, Brauenwulst, Augen (Weiß + Pupille), Braue, Nase, Mund. Pivot = Hals."""
    kx, ky, kz = kopf
    vy = ky / 2  # Gesichtsfläche
    w = pm("EyeWhite"); p = pm("Pupil")
    brauen = brauen or haar or bart or pm("HairBraun")
    h = [box((kx, ky, kz), (0, 0, H), haut, 0.07, 2),
         box((0.24, 0.24, 0.16), (0, -0.01, H - 0.27), haut, 0.03),                                # Hals
         box((kx - 0.06, 0.05, 0.07), (0, vy + 0.005, H + 0.12), haut, 0.025),                     # Brauenwulst
         box((0.12 * nase, 0.12, 0.13), (0, vy + 0.035, H - 0.02), haut, 0.035, taper=(0.75, 0.7))]  # Knollennase
    if ohren:
        for s in (-1, 1):
            h.append(box((0.06, 0.1, 0.13), (s * (kx / 2 + 0.01), -0.01, H), haut, 0.02))
    for s in (-1, 1):
        ex = 0.1 * s
        # Augen sitzen unter dem Wulst, nur 1 cm vor der Gesichtsfläche: wirkt eingesetzt statt aufgeklebt
        h += [box((0.095, 0.02, 0.08), (ex, vy - 0.0, H + 0.055), w, 0.008),
              box((0.045, 0.02, 0.055), (ex - 0.008 * s, vy + 0.008, H + 0.05), p)]
        if blick == "hart":       # tief, innen nach unten: grimmig-cool
            rb = (0, -0.28 * s, 0); bz = H + 0.115
        elif blick == "freundlich":  # leicht gehoben
            rb = (0, 0.12 * s, 0); bz = H + 0.125
        else:                     # gerade
            rb = (0, 0, 0); bz = H + 0.12
        h.append(box((0.15, 0.06, 0.05), (ex, vy + 0.03, bz), brauen, 0.012, rot=rb))
    if mund and not bartstil == "voll":
        h.append(box((0.12, 0.02, 0.03), (0, vy, H - 0.12), pm("Mouth"), 0.005))
    if haar:
        h += haare(haar, haarstil, kx, ky, kz)
    if bartstil:
        h += baerte(bart or haar, bart2 or bart or haar, bartstil, kx, ky)
    f.add("Head", *h)
    return h


def haare(m, stil, kx=0.46, ky=0.44, kz=0.46):
    """Frisuren: kurz, glatze, dutt, zopf, lang, strubbel, muetze."""
    o = []
    top = H + kz / 2
    if stil in ("kurz", "dutt", "zopf", "lang", "strubbel"):
        o.append(box((kx + 0.03, ky + 0.02, 0.09), (0, -0.01, top - 0.02), m, 0.03))            # Haarkappe
    if stil in ("kurz", "dutt", "zopf", "lang", "strubbel", "muetze"):  # muetze: nur was unter der Mütze rausschaut
        o += [box((kx + 0.03, 0.07, kz * 0.62), (0, -ky / 2 - 0.005, H + 0.06), m, 0.025)]      # Hinterkopf
        for s in (-1, 1):
            o.append(box((0.04, 0.14, 0.12), (s * (kx / 2 + 0.005), -0.08, H + 0.12), m, 0.012))
    if stil == "glatze":  # Haarkranz
        o += [box((kx + 0.02, 0.06, 0.12), (0, -ky / 2, H + 0.02), m, 0.02)]
        for s in (-1, 1):
            o.append(box((0.04, 0.24, 0.12), (s * (kx / 2 + 0.005), -0.08, H + 0.04), m, 0.015))
    if stil == "strubbel":  # Strähnen nach vorn
        for i, x in enumerate((-0.12, 0.0, 0.12)):
            o.append(keil((0.13, 0.1, 0.1), (x, ky / 2 - 0.04, top - 0.03 - 0.015 * (i % 2)), m, (0.5, 0.4), vor=0.03, rot=(-0.5, 0, 0.2 * (1 - i))))
    if stil == "dutt":
        o += [box((0.2, 0.18, 0.18), (0, -0.16, top + 0.02), m, 0.05)]
    if stil == "zopf":
        o += [keil((0.13, 0.1, 0.42), (0, -ky / 2 - 0.04, H - 0.16), m, (0.6, 0.6), bevel=0.02)]
    if stil == "lang":
        o += [box((kx + 0.05, 0.1, 0.5), (0, -ky / 2 + 0.01, H - 0.1), m, 0.03, taper=(1.0, 1.0))]
        for s in (-1, 1):
            o.append(box((0.06, 0.22, 0.42), (s * (kx / 2 + 0.02), -0.09, H - 0.04), m, 0.02))
    return o


def baerte(m, m2, stil, kx=0.46, ky=0.44):
    """voll: zotteliger Holzfäller-Vollbart in Klumpen mit Schnauzer. schnauzer, kinn, kranz (kurz)."""
    vy = ky / 2
    o = []
    if stil == "voll":
        o += [box((kx + 0.04, 0.2, 0.24), (0, vy - 0.06, H - 0.2), m, 0.05),                      # Kiefer-Masse
              keil((kx - 0.02, 0.22, 0.24), (0, vy - 0.02, H - 0.4), m, (0.72, 0.8), vor=0.02, bevel=0.03)]
        for s in (-1, 1):  # Koteletten -> Wangen
            o.append(keil((0.07, 0.16, 0.3), (s * (kx / 2 - 0.005), 0.06, H - 0.07), m, (1.0, 0.8), vor=0.03, bevel=0.015))
        # Zotten unten: Mitte am längsten, außen kürzer, leicht nach außen gekippt
        for i, (x, ln, d) in enumerate([(-0.16, 0.14, 0.15), (-0.08, 0.2, 0.17), (0.0, 0.25, 0.18), (0.08, 0.2, 0.17), (0.16, 0.14, 0.15)]):
            o.append(keil((0.12, d, ln), (x, vy - 0.01, H - 0.5 - ln / 2 + 0.07), m, (0.55, 0.6), vor=0.025, rot=(0.08, -x * 1.0, 0), bevel=0.015))
        # helle Strähnen vorn auf der Masse
        for x, z in ((-0.11, H - 0.3), (0.1, H - 0.34), (0.0, H - 0.4)):
            o.append(keil((0.08, 0.05, 0.16), (x, vy + 0.1, z), m2, (0.4, 0.6), vor=0.01, rot=(0.15, 0, -x)))
        # Schnauzer, Enden hängen
        for s in (-1, 1):
            o.append(keil((0.15, 0.08, 0.08), (0.075 * s, vy + 0.07, H - 0.1), m2, (0.55, 0.7), rot=(0, -0.45 * s, 0), bevel=0.012))
        o.append(box((0.09, 0.02, 0.025), (0, vy + 0.06, H - 0.16), pm("Mouth"), 0.004))
    elif stil == "schnauzer":
        for s in (-1, 1):
            o.append(keil((0.15, 0.06, 0.07), (0.075 * s, vy + 0.045, H - 0.09), m, (0.55, 0.7), rot=(0, -0.45 * s, 0), bevel=0.01))
    elif stil == "kinn":
        o.append(keil((0.14, 0.08, 0.16), (0, vy + 0.0, H - 0.25), m, (0.4, 0.6), vor=0.02, bevel=0.012))
    elif stil == "kurz":  # Stoppel-/Kurzbart um den Kiefer
        o += [box((kx + 0.02, 0.12, 0.14), (0, vy - 0.03, H - 0.18), m, 0.04)]
        for s in (-1, 1):
            o.append(box((0.05, 0.2, 0.2), (s * (kx / 2 - 0.005), 0.04, H - 0.06), m, 0.015))
    return o


# ---------------------------------------------------------------- Hüte / Kleinteile (auf Kopf-Oberseite H + 0.23)
def muetze(m, rand, bommel=None):
    o = [cyl(0.25, 0.1, (0, 0, H + 0.21), m, 10, bevel=0.02),
         cyl(0.245, 0.2, (0, -0.01, H + 0.34), m, 10, r2=0.16),
         cyl(0.262, 0.1, (0, 0, H + 0.2), rand, 10, bevel=0.015)]
    if bommel:
        o.append(ico(0.085, (0, -0.02, H + 0.5), bommel, 1))
    return o


def brille(m_glas, m_rand, ky=0.44):
    o = [box((0.3, 0.02, 0.02), (0, ky / 2 + 0.025, H + 0.06), m_rand)]
    for s in (-1, 1):
        o.append(box((0.11, 0.015, 0.09), (0.1 * s, ky / 2 + 0.02, H + 0.05), m_glas, 0.01))
        o.append(box((0.02, 0.2, 0.02), (s * 0.235, 0.12, H + 0.07), m_rand))
    return o
