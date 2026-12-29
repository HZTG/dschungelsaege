# Gemeinsamer Figuren-Baukasten, zweite Fassung: kantig-modellierte Low-Poly-Formen statt Klötze.
# Rümpfe, Arme und Beine sind Lofts aus Ringen (8-12 Seiten, Brust/Bauch/Hüfte je Person), Köpfe haben Kinn,
# Kiefer, Wangenknochen und Stirn; Nase, Ohren, Hände, Stiefel, Haare und Bärte sind konvexe Hüllen.
# Gesichtsteile werden per Strahl auf die Kopffläche gesetzt und nach ihr ausgerichtet.
# Maße in "Spieler-Metern" (g = 1: Hüfte 0.55, Schulter 1.12, Hals 1.5); jede Figur wird mit g skaliert.
# Blender: z oben, Gesicht +Y (Godot -Z). Materialnamen treffen main.DETAIL_TEX bzw. MIX_KEIN.
import math
import bpy
import bmesh
from mathutils import Euler, Matrix, Vector
from lib import box, cyl, ico, join, mat, prism

# ---------------------------------------------------------------- Palette (sRGB)
PAL = {
    "Skin": (0.95, 0.68, 0.5), "SkinHell": (0.98, 0.78, 0.62), "SkinWarm": (0.82, 0.56, 0.38), "SkinDunkel": (0.6, 0.4, 0.27),
    "Beard": (0.42, 0.18, 0.06), "BeardLight": (0.55, 0.26, 0.09),
    "HairRot": (0.72, 0.32, 0.1), "HairBraun": (0.42, 0.25, 0.12), "HairGrau": (0.78, 0.78, 0.76), "HairWeiss": (0.93, 0.92, 0.88),
    "HairSchwarz": (0.14, 0.11, 0.1), "HairBlond": (0.88, 0.7, 0.36),
    "EyeWhite": (0.97, 0.96, 0.92), "Pupil": (0.08, 0.06, 0.05), "Mouth": (0.42, 0.14, 0.12), "Lips": (0.75, 0.32, 0.32),
    "Tooth": (0.98, 0.96, 0.9), "LipsWange": (0.95, 0.55, 0.5), "Falte": (0.75, 0.5, 0.38),
    "Leather": (0.38, 0.2, 0.08), "Boot": (0.33, 0.18, 0.08), "Sole": (0.1, 0.07, 0.05), "Gold": (1.0, 0.72, 0.15),
}
TEILE = ("LegL", "LegR", "Torso", "ArmL", "ArmR", "Head")
PIVOT = {"LegL": (-0.17, 0, 0.55), "LegR": (0.17, 0, 0.55), "ArmL": (-0.4, 0, 1.12), "ArmR": (0.4, 0, 1.12), "Head": (0, 0, 1.5), "Torso": (0, 0, 0)}
H = 1.5  # Hals-Pivot, Kopfmitte
# Dritte Fassung (Adrian 22.12.: "süßer, weniger realistisch, Mix aus alt und neu"): große runde Köpfe, Kulleraugen mit
# Glanzpunkt, Knopfnase, rote Wangen, runder Bart, dickere Hände und Stiefel. Umrisse bleiben modelliert, keine Klötze.
KOPF = 1.28  # Kopf (mit Hut, Bart, Brille) wächst um den Hals, look.gd/player.gd rechnen mit demselben Wert
KOPF_AN = 1.29
AUGE = 1.2   # Tieraugen


def pm(name, rgb=None, **kw):
    """Material aus der Palette (oder eigene Farbe)."""
    return mat(name, rgb or PAL[name], **kw)


# ---------------------------------------------------------------- Grundformen
def _obj(bm, m, name="t"):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    if m:
        o.data.materials.append(m)
    return o


def huelle(pts, m):
    """Konvexe Hülle um Punkte: Nase, Ohr, Hand, Stiefel, Bart-Zotte."""
    bm = bmesh.new()
    for p in pts:
        bm.verts.new(Vector(p))
    bmesh.ops.convex_hull(bm, input=list(bm.verts))
    for v in [v for v in bm.verts if not v.link_faces]:
        bm.verts.remove(v)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(bm, m)


def _ring(c, u, v, ru, rvf, rvb, n, bogen=None):
    pts = []
    if bogen is None:  # geschlossen, eine Fläche zeigt genau nach vorn
        winkel = [2 * math.pi * (i + 0.5) / n - math.pi / 2 for i in range(n)]
    else:  # Teilring (Schürze, Latz): Bogen von a0 bis a1, die Sehne schließt
        winkel = [bogen[0] + (bogen[1] - bogen[0]) * i / n for i in range(n + 1)]
    for a in winkel:
        s = math.sin(a)
        pts.append(c + u * (ru * math.cos(a)) + v * ((rvf if s > 0 else rvb) * s))
    return pts


def loft_z(ringe, m, n=10, bogen=None, x=0.0):
    """Stehender Loft: ringe = [(z, rx, ry_vorn, ry_hinten, dy)], von unten nach oben. bogen=(a0, a1) für Teilschalen."""
    rs = [_ring(Vector((x, dy, z)), Vector((1, 0, 0)), Vector((0, 1, 0)), rx, ryf, ryb, n, bogen) for z, rx, ryf, ryb, dy in ringe]
    return _loft(rs, m)


def loft_pfad(pfad, m, n=8, vorn=Vector((0, 1, 0))):
    """Glied entlang eines Pfads: pfad = [(Punkt, r_quer, r_vorn)], Querschnitt senkrecht zum Pfad."""
    pts = [Vector(p[0]) for p in pfad]
    rs = []
    for i, (p, ru, rv) in enumerate(pfad):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        ref = vorn if abs(t.dot(vorn)) < 0.9 else Vector((0, 0, 1))
        u = t.cross(ref).normalized()
        v = u.cross(t).normalized()
        rs.append(_ring(Vector(p), u, v, ru, rv, rv, n))
    return _loft(rs, m)


def _loft(rs, m):
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in r] for r in rs]
    k = len(vs[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(k):
            j = (i + 1) % k
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(vs[0][::-1]); bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(bm, m)


def auf(ziel, x, z, size, m, rot=0.0, tiefe=0.006, von=1.0, y0=None):
    """Setzt einen flachen Quader (size = Breite, Dicke, Höhe) auf die Fläche von ziel bei (x, z), nach der Fläche
    ausgerichtet und um rot um die Flächennormale gedreht. von = +1 vorn, -1 hinten."""
    bpy.context.view_layer.update()
    o = Vector((x, (2.0 if y0 is None else y0) * von, z))
    ok, p, nrm, _ = ziel.ray_cast(o, Vector((0, -von, 0)))
    if not ok:
        p, nrm = Vector((x, 0.2 * von, z)), Vector((0, von, 0))
    yv = nrm.normalized()
    xv = yv.cross(Vector((0, 0, 1)))
    if xv.length < 0.3:
        xv = Vector((1, 0, 0))
    xv.normalize()
    zv = xv.cross(yv).normalized()
    mrot = Matrix((xv, yv, zv)).transposed().to_4x4() @ Euler((0, rot, 0)).to_matrix().to_4x4()
    b = box(size, (0, 0, 0), m)
    b.matrix_world = Matrix.Translation(p + yv * (size[1] / 2 - tiefe)) @ mrot
    return b


def scheibe(ziel, x, z, w, h, m, dick=0.02, tiefe=0.006, rot=0.0):
    """Runde flache Scheibe (Achteck-Oval) auf der Fläche von ziel: Augen, Wangen."""
    b = auf(ziel, x, z, (w, dick, h), m, rot, tiefe)
    mw, pts = b.matrix_world.copy(), []
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10
        pts += [mw @ Vector((w / 2 * math.cos(a), d * dick / 2, h / 2 * math.sin(a))) for d in (-1, 1)]
    bpy.data.objects.remove(b, do_unlink=True)
    return huelle(pts, m)


def auge(ziel, x, z, w, h, innen, weiss=None, pupille=None):
    """Kullerauge: weißes Oval, große Pupille leicht nach innen, weißer Glanzpunkt oben. innen = Versatz der Pupille in x."""
    weiss, pupille = weiss or pm("EyeWhite"), pupille or pm("Pupil")
    return [scheibe(ziel, x, z, w, h, weiss), scheibe(ziel, x + innen, z - h * 0.04, w * 0.62, h * 0.72, pupille, 0.026, -0.002),
            scheibe(ziel, x + innen - w * 0.12, z + h * 0.13, w * 0.24, h * 0.24, pm("EyeWhite"), 0.03, -0.008)]


def drehe(objs, pivot, euler):
    """Dreht Teile um einen Gelenkpunkt (feste Posen)."""
    p = Vector(pivot)
    r = Matrix.Translation(p) @ Euler(euler, 'XYZ').to_matrix().to_4x4() @ Matrix.Translation(-p)
    for o in objs:
        o.matrix_world = r @ o.matrix_world
    return objs


def zeige(objs, pivot, ziel, strecke=1.0):
    """Richtet einen hängenden Arm (Schulter = pivot) auf ziel aus; strecke > 1 macht ihn länger."""
    p = Vector(pivot)
    q = Vector((0, 0, -1)).rotation_difference((Vector(ziel) - p).normalized())
    r = Matrix.Translation(p) @ q.to_matrix().to_4x4() @ Matrix.Scale(strecke, 4, (0, 0, 1)) @ Matrix.Translation(-p)
    for o in objs:
        o.matrix_world = r @ o.matrix_world
    return objs


def keil(size, loc, m, unten=(0.4, 0.5), vor=0.0, rot=(0, 0, 0), bevel=0.0):
    """Quader, dessen Unterseite zusammenläuft (für Kleinteile, Strähnen)."""
    sx, sy, sz = size
    ux, uy = unten
    pts = [Vector((a * sx / 2, b * sy / 2, sz / 2)) for a in (-1, 1) for b in (-1, 1)]
    pts += [Vector((a * sx * ux / 2, b * sy * uy / 2 + vor, -sz / 2)) for a in (-1, 1) for b in (-1, 1)]
    r = Euler(rot).to_matrix()
    return huelle([Vector(loc) + r @ p for p in pts], m)


def kugel(c, r, m, sx=1.0, sy=1.0, sz=1.0):
    """Facettierte Knolle (Bommel, Dutt, Nase eines Tiers) aus 14 Punkten."""
    c = Vector(c)
    pts = [c + Vector((a * r * sx, b * r * sy, d * r * sz)) * 0.62 for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
    pts += [c + Vector(v) for v in ((r * sx, 0, 0), (-r * sx, 0, 0), (0, r * sy, 0), (0, -r * sy, 0), (0, 0, r * sz), (0, 0, -r * sz))]
    return huelle(pts, m)


def knolle(c, rx, ry, rz, m, n=10, stufen=5, ryb=None):
    """Facettierter Ellipsoid aus Ringen (Tierkörper und -köpfe); ryb = Tiefe nach hinten."""
    c = Vector(c)
    ryb = ryb or ry
    ringe = []
    for i in range(stufen):
        phi = -math.pi / 2 + math.pi * (i + 0.5) / stufen
        k = math.cos(phi)
        ringe.append((c.z + rz * math.sin(phi), rx * k, ry * k, ryb * k, c.y))
    return loft_z(ringe, m, n, x=c.x)


def glied(pfad, r, m, n=7):
    """Tierglied/Schwanz entlang Punkten; r = ein Radius oder einer je Punkt."""
    rs = r if isinstance(r, (list, tuple)) else [r] * len(pfad)
    return loft_pfad([(Vector(p), q, q) for p, q in zip(pfad, rs)], m, n)


def augen(ziel, cx, ex, ez, ew, eh, weiss=None, pupille=None, blick=0.1):
    """Augenpaar (Weiß + Pupille) per Strahl auf ziel, symmetrisch um cx."""
    o = []
    for s in (-1, 1):
        o += auge(ziel, cx + ex * s, ez, ew * AUGE, eh * AUGE, -blick * ew * s, weiss, pupille)
    return o


LAUNEN = ("froh", "ok", "muede", "grummel")


def launen(ziel, augen_, mund, lid, mm=None, braue=None):
    """Laune-Gesichter (Mund + Lider/Brauen) per Strahl auf ziel (ohne Augen schießen, Lider liegen dann davor).
    augen_: [(cx, ex, ez, ew, eh)], mund: [(cx, mz, mw)] (leer = kein Mund). -> {laune: [objs]}"""
    mm, braue = mm or pm("Mouth"), braue or pm("HairSchwarz")
    out = {}
    for l in LAUNEN:
        o = []
        for cx, mz, mw in mund:
            t = max(0.018, mw * 0.16)
            if l in ("froh", "grummel"):  # Mundwinkel hoch bzw. runter
                w = 1 if l == "froh" else -1
                o.append(auf(ziel, cx, mz + (0 if w > 0 else t * 0.3), (mw * 0.6, 0.02, t), mm, tiefe=-0.004))
                o += [auf(ziel, cx + s * mw * 0.4, mz + w * t * 0.5, (mw * 0.3, 0.02, t), mm, rot=-0.5 * s * w, tiefe=-0.004) for s in (-1, 1)]
            elif l == "ok":
                o.append(auf(ziel, cx, mz, (mw * 0.55, 0.02, t), mm, tiefe=-0.004))
            else:
                o.append(auf(ziel, cx, mz - t * 0.2, (mw * 0.3, 0.02, t * 1.3), mm, tiefe=-0.004))
        for cx, ex, ez, ew, eh in augen_:
            ew, eh = ew * AUGE, eh * AUGE
            for s in (-1, 1):
                x = cx + ex * s
                if l == "muede":  # halb zu
                    o.append(auf(ziel, x, ez + eh * 0.25, (ew * 1.15, 0.02, eh * 0.55), lid, tiefe=-0.012))
                elif l == "grummel":  # schräge Brauen, innen tief
                    o.append(auf(ziel, x, ez + eh * 0.72, (ew * 1.2, 0.02, max(0.02, eh * 0.3)), braue, rot=-0.45 * s, tiefe=-0.012))
                elif l == "froh":
                    o.append(auf(ziel, x, ez + eh * 0.95, (ew * 0.9, 0.02, max(0.016, eh * 0.22)), braue, rot=0.15 * s, tiefe=-0.01))
                elif not mund:  # ohne Mund: gerade Brauen
                    o.append(auf(ziel, x, ez + eh * 0.8, (ew, 0.02, max(0.016, eh * 0.22)), braue, tiefe=-0.01))
        out[l] = o
    return out


# ---------------------------------------------------------------- Figur
class Figur:
    """Sammelt Teile je Gelenk und skaliert am Ende alles mit g (Ursprung = zwischen den Füßen).
    Körperform (Einheitsmaß): schulter (halbe Breite), brust, taille, huefte, bauch (nach vorn), busen,
    arm/bein (Dicke), ruecken (Buckel), tief (Rumpftiefe)."""

    def __init__(self, g=1.0, **form):
        self.g = g
        self.lang = 0.0  # so viel längere Beine (nur für Figuren aus einem Stück, einzeln=)
        self.f = dict(schulter=0.33, brust=0.33, taille=0.27, huefte=0.26, bauch=0.0, busen=0.0, arm=1.0, bein=1.0,
                      ruecken=0.0, tief=1.0)
        self.f.update(form)
        # weicher: schmalere Schultern, rundere Mitte, kräftigere Arme und Beine
        self.f["schulter"] *= 0.94
        self.f["taille"] = max(self.f["taille"] * 1.05, self.f["brust"] * 0.86)
        self.f["bauch"] += 0.025
        self.f["arm"] *= 1.1
        self.f["bein"] *= 1.1
        self.t = {k: [] for k in TEILE}
        self.rumpf_obj = None
        self.kopf_obj = None

    def add(self, teil, *objs):
        self.t[teil] += list(objs)
        return objs

    def schulter(self, side):
        """Schultergelenk in Einheitsmaß (Arm-Pivot)."""
        return (side * (self.f["schulter"] + 0.07), 0, 1.12)

    def pivot(self, teil):
        if teil.startswith("Arm"):
            x, y, z = self.schulter(-1 if teil == "ArmL" else 1)
        elif teil.startswith("Leg"):
            x, y, z = self.huefte(-1 if teil == "LegL" else 1), 0, 0.55
        else:
            x, y, z = PIVOT[teil]
        return (x * self.g, y * self.g, z * self.g)

    def huefte(self, side):
        return 0.17 * side * min(1.25, max(0.75, self.f["huefte"] / 0.26))

    def fertig(self, namen=None, einzeln=None):
        """namen: Teil -> Objektname (fehlende Teile wandern in "Torso"). einzeln: ein Objekt für alles."""
        am = Matrix.Translation(Vector((0, 0, KOPF_AN)))
        for o in self.t["Head"]:
            o.matrix_world = am @ Matrix.Scale(KOPF, 4) @ am.inverted() @ o.matrix_world
        if self.lang:  # Runde 214: die Stiefel bleiben, darüber wird das Bein gestreckt, alles andere rückt hoch
            for teil, objs in self.t.items():
                for o in objs:
                    if not teil.startswith("Leg"):
                        o.matrix_world = Matrix.Translation((0, 0, self.lang)) @ o.matrix_world
                        continue
                    mw, inv = o.matrix_world.copy(), o.matrix_world.inverted()
                    for v in o.data.vertices:
                        w = mw @ v.co
                        w.z += self.lang * min(1.0, max(0.0, (w.z - 0.215) / 0.3))
                        v.co = inv @ w
        sk = Matrix.Scale(self.g, 4)
        for objs in self.t.values():
            for o in objs:
                o.matrix_world = sk @ o.matrix_world
        if einzeln:
            return join([o for objs in self.t.values() for o in objs], einzeln)
        namen = namen or {k: k for k in TEILE}
        res, rest = {}, []
        for teil, objs in self.t.items():
            if teil in namen and objs:
                res[teil] = join(objs, namen[teil], self.pivot(teil))
            else:
                rest += objs
        if rest:
            tor = res.get("Torso")
            res["Torso"] = join(rest + ([tor] if tor else []), namen.get("Torso", "Torso"))
        return res


# ---------------------------------------------------------------- Körper
def rumpf_ringe(f):
    """Querschnitte des Oberkörpers (z, rx, ry vorn, ry hinten, dy) nach der Körperform."""
    k = f.f
    sch, br, ta, hu, ba, bu, ru, ti = k["schulter"], k["brust"], k["taille"], k["huefte"], k["bauch"], k["busen"], k["ruecken"], k["tief"]
    return [(0.46, hu, 0.17 * ti, 0.19 * ti, 0.0),
            (0.62, hu * 1.02 + ba * 0.3, (0.18 + ba * 0.6) * ti, 0.18 * ti, 0.0),
            (0.78, ta + ba * 0.5, (0.185 + ba) * ti, 0.17 * ti, 0.0),
            (0.93, (ta + br) / 2 + ba * 0.3, (0.2 + ba * 0.7 + bu * 0.5) * ti, (0.18 + ru * 0.5) * ti, 0.0),
            (1.06, br, (0.22 + bu + ba * 0.2) * ti, (0.2 + ru) * ti, 0.0),
            (1.17, sch, 0.19 * ti, (0.19 + ru) * ti, -ru * 0.3),
            (1.25, sch * 0.6, 0.14 * ti, (0.14 + ru * 0.6) * ti, -ru * 0.5),
            (1.32, 0.12, 0.1, 0.1, -ru * 0.6)]


def rumpf_bei(f, z0, z1, plus=0.0):
    """Ringe des Rumpfs zwischen z0 und z1 (interpoliert), um plus vergrößert."""
    alle = rumpf_ringe(f)

    def bei(z):
        if z <= alle[0][0]:
            return alle[0]
        for a, b in zip(alle, alle[1:]):
            if a[0] <= z <= b[0]:
                t = (z - a[0]) / (b[0] - a[0])
                return tuple(a[i] + (b[i] - a[i]) * t for i in range(5))
        return alle[-1]
    zs = [z0] + [r[0] for r in alle if z0 < r[0] < z1] + [z1]
    return [(z, rx + plus, ryf + plus, ryb + plus, dy) for z, rx, ryf, ryb, dy in (bei(z) for z in zs)]


def schale(f, m, z0, z1, plus=0.015, bogen=None, n=10):
    """Kleidungsschale über dem Rumpf (Weste, Schürze, Latz, Gürtel); bogen = nur ein Teil des Umfangs."""
    return loft_z(rumpf_bei(f, z0, z1, plus), m, n, bogen)


VORN = (0.25, math.pi - 0.25)  # Bogen für Schürze/Latz: nur die Vorderseite


def rumpf(f, hemd, hose, guertel=None, schnalle=None, kragen=None, rock=None, saum=True):
    """Oberkörper als Loft, Hosenbund, Gürtel, Hemdsaum, Kragen; rock = Kleid/Mantel bis übers Knie."""
    guertel = guertel or pm("Leather")
    tor = loft_z(rumpf_bei(f, 0.6, 1.32), hemd, 10)
    f.rumpf_obj = tor
    t = [tor, loft_z(rumpf_bei(f, 0.46, 0.62, 0.004), hose, 10)]
    if saum and not rock:  # Hemdsaum hängt ein Stück über den Gürtel
        t.append(schale(f, hemd, 0.6, 0.67, 0.012))
    if guertel and not rock:
        t.append(schale(f, guertel, 0.555, 0.615, 0.02))
        if schnalle:
            t.append(auf(t[-1], 0, 0.585, (0.12, 0.03, 0.08), schnalle))
    k = f.f
    t.append(loft_z([(1.25, k["schulter"] * 0.5, 0.15, 0.13, 0.0), (1.31, 0.16, 0.15, 0.12, 0.0), (1.35, 0.14, 0.13, 0.11, 0.0)], kragen or hemd, 10))
    if rock:
        hu = k["huefte"]
        t.append(loft_z([(0.26, hu + 0.13, 0.25, 0.25, 0.0), (0.45, hu + 0.07, 0.21 + k["bauch"] * 0.3, 0.21, 0.0),
                         (0.64, hu + 0.015, 0.195 + k["bauch"] * 0.6, 0.19, 0.0)], rock, 12))
        t.append(loft_z([(0.25, hu + 0.145, 0.265, 0.265, 0.0), (0.29, hu + 0.135, 0.255, 0.255, 0.0)], rock, 12))  # Saum
    f.add("Torso", *t)
    return tor


def arme(f, aermel, haut, art="gekrempelt", handschuh=None, nur=None, faust=True):
    """Arme: Schulterkappe (steckt im Rumpf), Bizeps, Ellbogen, kräftiger Unterarm, Fäustling.
    art: gekrempelt (Ärmel bis über den Ellbogen mit Umschlag), lang, kurz."""
    d = f.f["arm"]
    for side, nm in [(-1, "ArmL"), (1, "ArmR")]:
        if nur and nm != nur:
            continue
        sx, _, sz = f.schulter(side)

        def P(dx, y, z):
            return Vector((sx + side * dx, y, z))
        # Deltamuskel wächst aus dem Rumpf heraus, keine aufgesetzte Schulterkugel
        oben = [(P(-0.095, 0, sz + 0.03), 0.05 * d, 0.07 * d), (P(-0.03, 0, sz - 0.02), 0.096 * d, 0.104 * d),
                (P(0.0, 0, sz - 0.08), 0.094 * d, 0.096 * d), (P(0.01, 0, 0.97), 0.084 * d, 0.088 * d)]
        if art == "lang":
            a = [loft_pfad(oben + [(P(0.012, 0.01, 0.85), 0.085 * d, 0.09 * d), (P(0.012, 0.02, 0.75), 0.088 * d, 0.085 * d),
                                   (P(0.012, 0.02, 0.672), 0.08 * d, 0.078 * d)], aermel, 8),
                 loft_pfad([(P(0.012, 0.02, 0.69), 0.088 * d, 0.086 * d), (P(0.012, 0.02, 0.665), 0.086 * d, 0.084 * d)], aermel, 8)]  # Bündchen
        else:
            ende = 0.8 if art == "gekrempelt" else 0.93
            a = [loft_pfad(oben + [(P(0.01, 0.005, ende), 0.09 * d, 0.09 * d)], aermel, 8),
                 loft_pfad([(P(0.01, 0, 0.96), 0.08 * d, 0.08 * d), (P(0.012, 0.01, 0.84), 0.074 * d, 0.075 * d),
                            (P(0.012, 0.02, 0.75), 0.088 * d, 0.082 * d), (P(0.012, 0.02, 0.665), 0.062 * d, 0.06 * d)], haut, 8)]
            if art == "gekrempelt":  # Umschlag: dicker Wulst am Ärmelende
                a.append(loft_pfad([(P(0.01, 0.005, ende + 0.045), 0.1 * d, 0.1 * d), (P(0.01, 0.005, ende - 0.005), 0.096 * d, 0.096 * d)], aermel, 8))
        a += hand(sx + side * 0.012, 0.6, handschuh or haut, side, faust, d)
        f.add(nm, *a)


def hand(x, z, m, side, faust=True, d=1.0):
    """Fäustling: Handrücken + gekrümmter Fingerblock + Daumen (Megabonk-Hand)."""
    w, t = 0.084 * min(d, 1.25), 0.07 * min(d, 1.25)
    def acht(zz, ww, tt, yy=0.0):  # Achteck statt Kasten: Knöchel und Handballen abgeschrägt
        return [Vector((x + a * ww * u, yy + b * tt * v, zz)) for a in (-1, 1) for b in (-1, 1) for u, v in ((1, 0.55), (0.6, 1))]
    if faust:
        pts = acht(z + 0.065, w * 0.92, t) + acht(z - 0.015, w, t * 1.12, 0.02)
        pts += [Vector((x + a * w * 0.8, 0.065, z - 0.075)) for a in (-1, 1)] + [Vector((x + a * w * 0.75, -0.005, z - 0.08)) for a in (-1, 1)]
    else:
        pts = acht(z + 0.065, w, t * 0.8) + acht(z - 0.1, w * 0.85, t * 0.6)
    o = [huelle(pts, m)]
    tx = x - side * w * 0.95
    o.append(huelle([Vector((tx, 0.0, z + 0.05)), Vector((tx - side * 0.025, 0.04, z + 0.02)), Vector((tx + side * 0.01, 0.05, z + 0.06)),
                     Vector((tx - side * 0.012, 0.08, z - 0.02)), Vector((tx + side * 0.015, 0.075, z - 0.03)), Vector((tx, 0.02, z - 0.01))], m))
    return o


def beine(f, hose, schuh=None, stulpe=None, kurz=None, pfote=False, sitzend=False):
    """Beine mit Knie (leicht vorn), Wade, Stiefel mit Sohle, Kappe und Schnürung. kurz: Haut unter Rock/kurzer Hose."""
    schuh = schuh or pm("Boot")
    sohle = schuh if pfote else pm("Sole")
    d = f.f["bein"]
    for side, nm in [(-1, "LegL"), (1, "LegR")]:
        x = f.huefte(side)
        if sitzend:  # Oberschenkel waagrecht nach vorn, Unterschenkel senkrecht
            pf = [(Vector((x, -0.02, 0.6)), 0.13 * d, 0.13 * d), (Vector((x, 0.25, 0.58)), 0.12 * d, 0.115 * d),
                  (Vector((x, 0.48, 0.56)), 0.1 * d, 0.1 * d), (Vector((x, 0.53, 0.4)), 0.1 * d, 0.1 * d),
                  (Vector((x, 0.53, 0.2)), 0.088 * d, 0.088 * d)]
            fy = 0.53
        else:
            pf = [(Vector((x, 0, 0.62)), 0.135 * d, 0.14 * d), (Vector((x, 0.0, 0.45)), 0.122 * d, 0.125 * d),
                  (Vector((x, 0.022, 0.33)), 0.1 * d, 0.105 * d), (Vector((x, 0.0, 0.25)), 0.105 * d, 0.11 * d),
                  (Vector((x, 0.0, 0.17)), 0.09 * d, 0.095 * d)]
            fy = 0.0
        o = [loft_pfad(pf if not kurz else pf[:2], hose, 8)]
        if kurz:
            o.append(loft_pfad([(pf[1][0], 0.1 * d, 0.1 * d)] + [(p, r * 0.82, rv * 0.82) for p, r, rv in pf[2:]], kurz, 8))
        if stulpe:
            o.append(loft_pfad([(Vector((x, fy, 0.25)), 0.114 * d, 0.12 * d), (Vector((x, fy, 0.18)), 0.114 * d, 0.12 * d)], stulpe, 8))
        bw = 0.118 * min(d, 1.2)
        pts = [Vector((x + a * bw * 0.85, fy + b * 0.1, 0.21)) for a in (-1, 1) for b in (-1, 1)]
        pts += [Vector((x + a * bw, fy + b, 0.035)) for a in (-1, 1) for b in (-0.12, 0.17)]
        pts += [Vector((x + a * bw * 0.8, fy + 0.23, 0.05)) for a in (-1, 1)] + [Vector((x + a * bw * 0.7, fy + 0.16, 0.13)) for a in (-1, 1)]
        boot = huelle(pts, schuh)
        o.append(boot)
        o.append(huelle([Vector((x + a * (bw + 0.012), fy + b, z)) for a in (-1, 1) for b in (-0.135, 0.2) for z in (0.0, 0.04)]
                        + [Vector((x + a * bw * 0.85, fy + 0.245, z)) for a in (-1, 1) for z in (0.0, 0.04)], sohle))
        if not pfote:
            for zz in (0.15, 0.11):  # Schnürung
                o.append(auf(boot, x, zz, (0.07, 0.02, 0.012), pm("Leather"), y0=fy + 1.0))
        f.add(nm, *o)


# ---------------------------------------------------------------- Kopf
def kopf_ringe(breit=1.0, kinn=1.0, jung=0.0):
    """Schädel-Querschnitte: Kinn, Kiefer, Mund, Wangenknochen, Augen, Braue, Stirn, Scheitel."""
    b, k = breit, kinn
    return [(H - 0.245, 0.12 * k * b, 0.12, 0.07, 0.05 - jung * 0.01),
            (H - 0.205, 0.185 * k * b, 0.18, 0.12, 0.03),
            (H - 0.12, 0.232 * b * (0.9 + 0.1 * k), 0.218, 0.175, 0.02),
            (H - 0.02, 0.246 * b, 0.226, 0.212, 0.01),
            (H + 0.07, 0.24 * b, 0.222, 0.225, 0.0),
            (H + 0.13, 0.226 * b, 0.21, 0.22, 0.0),
            (H + 0.19, 0.195 * b, 0.178, 0.2, -0.01),
            (H + 0.235, 0.12 * b, 0.1, 0.135, -0.02)]


BLICK = {"hart": (-0.16, 0.125), "freundlich": (0.18, 0.142), "stolz": (0.25, 0.146), "schlau": (-0.12, 0.132), "gerade": (0.05, 0.138)}


def kopf(f, haut, haar=None, haarstil="kurz", bart=None, bart2=None, bartstil=None, brauen=None, blick="hart",
         mund="ernst", nase=1.0, ohren=True, breit=1.0, kinn=1.0, frau=False, wangen=False, alt=False, jung=0.0, augen=1.0):
    """Kopf mit Hals, Ohren, Nase, Augen (Weiß + Pupille), Brauen, Mund. Pivot = Hals.
    blick: hart, freundlich, stolz, schlau, gerade. mund: ernst, laecheln, grinsen, schief, stolz, grimmig, keiner."""
    k = loft_z(kopf_ringe(breit, kinn, jung), haut, 12)
    f.kopf_obj = k
    h = [k, loft_pfad([(Vector((0, -0.01, H - 0.36)), 0.11, 0.1), (Vector((0, 0.0, H - 0.2)), 0.1, 0.1)], haut, 8)]  # Hals
    vy = 0.205
    n = nase
    h.append(kugel((0, vy + 0.03 + 0.012 * n, H - 0.035), 0.05 * n, haut, 1.1, 0.95, 0.9))  # Knopfnase
    if ohren:
        for s in (-1, 1):
            ex = s * (0.232 * breit)
            h.append(huelle([Vector((ex, -0.03, H + 0.08)), Vector((ex + s * 0.045, -0.05, H + 0.07)), Vector((ex + s * 0.05, -0.02, H + 0.03)),
                             Vector((ex + s * 0.04, -0.03, H - 0.04)), Vector((ex, 0.02, H - 0.05)), Vector((ex, 0.03, H + 0.05)),
                             Vector((ex + s * 0.02, -0.06, H - 0.01))], haut))
    p = pm("Pupil")
    brauen = brauen or haar or bart or pm("HairBraun")
    rb, bz = BLICK[blick]
    for s in (-1, 1):
        ex = 0.097 * s * breit
        eh = 0.118 * augen * (0.88 if blick in ("hart", "schlau") else 1.0)
        h += auge(k, ex, H + 0.045, 0.098 * augen, eh, -0.008 * s)
        r = rb * s if not (blick == "schlau" and s < 0) else 0.25 * s
        h.append(auf(k, ex, H + bz, (0.115, 0.035, 0.036 if not frau else 0.022), brauen, rot=r))  # rot > 0 senkt das äußere Ende
        if frau:  # Wimpern außen oben
            h.append(auf(k, ex + 0.052 * s, H + 0.092, (0.036, 0.026, 0.015), p, rot=-0.5 * s))
        h.append(scheibe(k, 0.155 * s * breit, H - 0.055, 0.075 if wangen else 0.06, 0.045 if wangen else 0.036, pm("LipsWange"), 0.012))
        if alt:  # Falten unter den Augen
            h.append(auf(k, ex, H - 0.022, (0.06, 0.012, 0.01), pm("Falte")))
    lm = pm("Lips") if frau else pm("Mouth")
    mz = H - 0.125
    if mund in ("laecheln", "stolz", "grinsen", "schief"):
        br = {"laecheln": 0.1, "stolz": 0.075, "grinsen": 0.13, "schief": 0.1}[mund]
        h.append(auf(k, 0, mz, (br * 0.6, 0.02, 0.022), lm))
        for s in (-1, 1):
            hoch = 0.4 if not (mund == "schief" and s < 0) else 0.0
            h.append(auf(k, s * br * 0.42, mz + 0.004 + hoch * 0.02, (br * 0.32, 0.02, 0.02), lm, rot=-hoch * s))
        if mund == "grinsen":
            h.append(auf(k, 0, mz - 0.001, (br * 0.48, 0.024, 0.013), pm("Tooth")))
    elif mund == "grimmig":
        h.append(auf(k, 0, mz, (0.09, 0.02, 0.02), lm))
        for s in (-1, 1):
            h.append(auf(k, s * 0.055, mz - 0.008, (0.03, 0.02, 0.018), lm, rot=0.4 * s))
    elif mund == "ernst":  # kleines, zufriedenes Lächeln
        h.append(auf(k, 0, mz, (0.05, 0.02, 0.02), lm))
        for s in (-1, 1):
            h.append(auf(k, s * 0.034, mz + 0.006, (0.026, 0.02, 0.018), lm, rot=-0.3 * s))
    if haar:
        h += haare(f, haar, haarstil, breit)
    if bartstil:
        h += baerte(f, bart or haar, bart2 or bart or haar, bartstil, breit)
    f.add("Head", *h)
    return k


def _schaedel(breit, zmin, aussen=1.06, hinten=1.0, zmax=9.0):
    """Punkte etwas außerhalb des Schädels zwischen zmin und zmax (für Haarkappen und Bärte als Hülle)."""
    pts = []
    for z, rx, ryf, ryb, d in kopf_ringe(breit):
        if not (zmin <= z <= zmax):
            continue
        for i in range(12):
            a = 2 * math.pi * (i + 0.5) / 12 - math.pi / 2
            s = math.sin(a)
            ry = (ryf if s > 0 else ryb * hinten) * aussen
            pts.append(Vector((rx * aussen * math.cos(a), d + ry * s, z + (0.02 if z > H + 0.2 else 0.0))))
    return pts


def haare(f, m, stil, breit=1.0):
    """Frisuren als Volumen: kurz, glatze, dutt, zopf, lang, strubbel, muetze (nur Nacken/Seiten), seitenscheitel."""
    o = []
    if stil in ("kurz", "dutt", "zopf", "lang", "strubbel", "seitenscheitel"):
        pts = [p for p in _schaedel(breit, H + 0.12, 1.08) if p.y < 0.16 or p.z > H + 0.17]
        pts += [p for p in _schaedel(breit, H - 0.1, 1.07, 1.06) if p.y < -0.06]
        o.append(huelle(pts, m))
    if stil in ("muetze", "glatze"):  # Haarkranz hinten und über den Ohren
        pts = [p for p in _schaedel(breit, H - 0.1, 1.07, 1.07, H + 0.13) if p.y < -0.02]
        o.append(huelle(pts, m))
    if stil == "strubbel":
        for i, x in enumerate((-0.13, -0.03, 0.08, 0.16)):
            o.append(keil((0.11, 0.09, 0.12), (x * breit, 0.12, H + 0.23 - 0.01 * (i % 2)), m, (0.3, 0.3), vor=0.05, rot=(-1.0, 0, 0.3 - 0.2 * i)))
    if stil == "seitenscheitel":
        o.append(keil((0.24, 0.12, 0.08), (-0.06 * breit, 0.1, H + 0.235), m, (0.4, 0.5), vor=0.04, rot=(-0.6, 0, 0.3)))
    if stil == "dutt":
        o.append(kugel((0, -0.17, H + 0.25), 0.1, m, 1.0, 0.9, 0.85))
    if stil == "zopf":  # dicker Zopf nach hinten unten
        o.append(loft_pfad([(Vector((0, -0.2, H + 0.12)), 0.06, 0.06), (Vector((0, -0.27, H + 0.0)), 0.07, 0.065),
                            (Vector((0, -0.27, H - 0.2)), 0.055, 0.05), (Vector((0, -0.25, H - 0.38)), 0.02, 0.02)], m, 6))
    if stil == "lang":  # bis auf die Schultern
        o.append(huelle([p for p in _schaedel(breit, H - 0.05, 1.09, 1.09) if p.y < 0.04]
                        + [Vector((a * 0.24 * breit, b, H - 0.33)) for a in (-1, 1) for b in (-0.2, 0.0)], m))
    return o


def baerte(f, m, m2, stil, breit=1.0):
    """voll: großer geschwungener Holzfäller-Bart mit Zotten und Schnauzer. schnauzer, zwirbel, kinn, kurz, zopf (Zwerg)."""
    o = []
    if stil in ("voll", "zopf"):
        # Runde 214: rund statt kantig. Der Umriss folgt einem Bogen von den Koteletten bis zur Spitze, die Strähnen liegen
        # wie Schindeln darauf und schwingen unten leicht nach vorn, nichts steht mehr seitlich ab.
        jaw = [p for p in _schaedel(breit, H - 0.26, 1.07, 1.0, H - 0.01) if -0.1 < p.y < 0.2 and (p.z < H - 0.15 or abs(p.x) > 0.16)]
        voll = stil == "voll"
        tief = 0.47 if voll else 0.45
        umriss = [(0.262, 0.05, H - 0.05), (0.272, 0.09, H - 0.13), (0.27, 0.125, H - 0.21), (0.245, 0.155, H - 0.29), (0.195, 0.18, H - 0.365), (0.125, 0.2, H - 0.425), (0.05, 0.215, H - tief)]
        pts = jaw + [Vector((s * x * breit, y, z)) for x, y, z in umriss for s in (-1, 1)]
        pts += [Vector((s * x * breit, y, z)) for x, y, z in ((0.2, 0.2, H - 0.18), (0.21, 0.225, H - 0.25), (0.16, 0.262, H - 0.31), (0.105, 0.27, H - 0.385), (0.1, 0.262, H - 0.17), (0.105, 0.292, H - 0.25), (0.04, 0.292, H - 0.34), (0.035, 0.27, H - 0.43)) for s in (-1, 1)]
        pts += [Vector((s * 0.13, 0.08, H - 0.34)) for s in (-1, 1)]
        o.append(huelle(pts, m))
        if voll:
            def straehne(x0, y0, z0, x1, z1, br, mm, vor=0.02):  # breite, unten spitze Strähne auf dem Bart
                ym = max(y0, 0.24) + vor
                return huelle([Vector((x0 + a * br * 0.6, y0 - 0.03, z0)) for a in (-1, 1)] + [Vector((x0 + a * br * 0.25, y0 + 0.014, z0 - 0.015)) for a in (-1, 1)]
                              + [Vector((x0 * 0.45 + x1 * 0.55 + a * br, ym - 0.05, (z0 + z1) / 2)) for a in (-1, 1)] + [Vector(((x0 + x1) / 2, ym + 0.012, (z0 + z1) / 2 + 0.01))]
                              + [Vector((x1, ym - 0.005, z1)), Vector((x1, ym - 0.06, z1 + 0.05))], mm)
            for s in (-1, 1):
                o.append(straehne(s * 0.222, 0.16, H - 0.19, s * 0.2, H - 0.4, 0.052, m2, 0.0))
                o.append(straehne(s * 0.135, 0.252, H - 0.19, s * 0.135, H - 0.475, 0.056, m, 0.024))
                o.append(straehne(s * 0.066, 0.275, H - 0.225, s * 0.06, H - 0.52, 0.05, m2, 0.03))
            o.append(straehne(0.0, 0.284, H - 0.21, 0.012, H - 0.565, 0.05, m, 0.045))
        else:  # Zwergen-Zopfbart
            o.append(loft_pfad([(Vector((0, 0.24, H - 0.45)), 0.07, 0.06), (Vector((0, 0.27, H - 0.62)), 0.055, 0.05),
                                (Vector((0, 0.27, H - 0.8)), 0.04, 0.035), (Vector((0, 0.26, H - 0.9)), 0.02, 0.02)], m2, 6))
        o += _schnauzer(m2 if stil == "voll" else m, 1.0)
        o.append(auf(f.kopf_obj, 0, H - 0.148, (0.08, 0.03, 0.034), pm("Mouth"), tiefe=-0.03))  # lacht im Bart
        o.append(auf(f.kopf_obj, 0, H - 0.139, (0.06, 0.03, 0.014), pm("Tooth"), tiefe=-0.034))
    elif stil in ("schnauzer", "zwirbel"):
        o += _schnauzer(m, 0.85, zwirbel=stil == "zwirbel")
    elif stil == "kinn":
        o.append(huelle([Vector((a * 0.05, 0.18, H - 0.17)) for a in (-1, 1)] + [Vector((a * 0.04, 0.1, H - 0.2)) for a in (-1, 1)]
                        + [Vector((0, 0.19, H - 0.33)), Vector((0, 0.14, H - 0.3))], m))
    elif stil == "kurz":  # gepflegter Kurzbart um den Kiefer
        jaw = [p for p in _schaedel(breit, H - 0.27, 1.05, 1.0, H - 0.06) if p.y > -0.07 and (p.z < H - 0.15 or abs(p.x) > 0.15)]
        o.append(huelle(jaw + [Vector((0, 0.23, H - 0.31))], m))
        o += _schnauzer(m, 0.8)
    return o


def _schnauzer(m, s=1.0, zwirbel=False):
    """Geschwungen: dick unter der Nase, die Spitze läuft aus (zwirbel: nach oben)."""
    o = []
    for side in (-1, 1):
        weg = [(0.008, 0.25, H - 0.082, 0.026), (0.06 * s, 0.252, H - 0.088, 0.034), (0.118 * s, 0.226, H - (0.098 if zwirbel else 0.115), 0.026),
               (0.165 * s, 0.188, H - (0.06 if zwirbel else 0.162), 0.008)]
        for a, b in zip(weg, weg[1:]):
            o.append(huelle([Vector((side * x, y + dy * r, z + dz * r)) for x, y, z, r in (a, b) for dy, dz in ((0.7, 0.35), (0.7, -0.5), (-1.0, 0.95), (-1.0, -1.05))], m))
    return o


# ---------------------------------------------------------------- Hüte / Kleinteile (Kopf-Oberseite H + 0.24)
def muetze(m, rand, bommel=None):
    """Wollmütze mit Umschlag und Bommel, sitzt über Stirn und Ohren."""
    o = [loft_z([(H + 0.12, 0.245, 0.235, 0.25, 0.0), (H + 0.22, 0.235, 0.225, 0.24, -0.01), (H + 0.33, 0.19, 0.18, 0.2, -0.02),
                 (H + 0.41, 0.1, 0.1, 0.11, -0.03), (H + 0.44, 0.04, 0.04, 0.04, -0.03)], m, 12),
         loft_z([(H + 0.1, 0.262, 0.252, 0.265, 0.0), (H + 0.2, 0.258, 0.248, 0.262, 0.0)], rand, 12)]
    if bommel:
        o.append(kugel((0, -0.03, H + 0.5), 0.09, bommel))
    return o


def hut(r_krempe, r_kopf, hoehe, m, band=None, z0=H + 0.17, krempe=0.03, n=12, oben=0.92, kipp=0.0):
    """Hut mit Krempe (Zylinder, Filzhut, Strohhut): Krempe, Kopfteil (oben = Verjüngung), optional Band."""
    o = [loft_z([(z0, r_krempe, r_krempe, r_krempe, 0.0), (z0 + krempe, r_krempe * 0.97, r_krempe * 0.97, r_krempe * 0.97, 0.0)], m, n),
         loft_z([(z0, r_kopf, r_kopf, r_kopf, 0.0), (z0 + hoehe, r_kopf * oben, r_kopf * oben, r_kopf * oben, 0.0)], m, n)]
    if band:
        rb = r_kopf * (1 - (1 - oben) * 0.15) + 0.008
        o.append(loft_z([(z0 + krempe, rb, rb, rb, 0.0), (z0 + krempe + 0.05, rb * 0.99, rb * 0.99, rb * 0.99, 0.0)], band, n))
    if kipp:
        drehe(o, (0, 0, H), (kipp, 0, 0))
    return o


def brille(m_glas, m_rand, kopfobj, breit=1.0):
    """Runde Brille: nur der Rand, damit die Kulleraugen dahinter zu sehen sind (m_glas = kleiner Lichtstreif)."""
    o = []
    for s in (-1, 1):
        x, z = 0.1 * s * breit, H + 0.045
        b = auf(kopfobj, x, z, (0.1, 0.02, 0.1), m_rand, tiefe=-0.02)
        mw = b.matrix_world.copy()
        bpy.data.objects.remove(b, do_unlink=True)
        ring = [mw @ Vector((0.07 * math.cos(w), 0, 0.078 * math.sin(w))) for w in [2 * math.pi * i / 12 for i in range(13)]]
        o += [glied(ring[i:i + 2], 0.011, m_rand, 5) for i in range(12)]
        o.append(auf(kopfobj, x + 0.03, z + 0.035, (0.012, 0.01, 0.04), m_glas, rot=0.5, tiefe=-0.03))
    o.append(auf(kopfobj, 0, H + 0.06, (0.06, 0.022, 0.016), m_rand, tiefe=-0.026))
    return o


def knoepfe(f, m, zs, x=0.0, gr=0.035):
    return [auf(f.rumpf_obj, x, z, (gr, 0.02, gr), m) for z in zs]


def traeger(f, m, x=0.15, z0=0.62, z1=1.22, breite=0.07):
    """Hosenträger: Kette flacher Streifen, die der Brust folgen, hinten über den Rücken."""
    o = []
    n = 5
    for side in (-1, 1):
        for i in range(n):
            z = z0 + (z1 - z0) * (i + 0.5) / n
            o.append(auf(f.rumpf_obj, side * x, z, (breite, 0.02, (z1 - z0) / n + 0.035), m))
        for i in range(3):
            z = z0 + (z1 - z0) * (i + 0.5) / 3
            o.append(auf(f.rumpf_obj, side * x, z, (breite, 0.02, (z1 - z0) / 3 + 0.04), m, von=-1))
    return o
