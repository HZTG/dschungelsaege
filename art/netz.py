# Kleiner Netz-Baukasten für Natur-Modelle: eine Fläche je Modell, Farbe je Dreieck (ein Material = ein Zeichen-Aufruf).
# Alpha der Farbe sagt dem Shader, was es ist: 1 = eigene Farbe, 0.5 = Farbe des Exemplars, 0 = leuchtet in der Farbe des Exemplars.
import math, random
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

TAU = math.tau


class Netz:
    def __init__(self):
        self.v = []; self.f = []; self.c = []
        self.weit = []     # dieselbe Form für die Ferne (obj_weit): [(a, b, c, Farbe)]
        self.fein = False  # True: das Folgende kommt nur in die genaue Form

    def tri(self, a, b, c, col):
        if not self.fein: self.weit.append((Vector(a), Vector(b), Vector(c), col if len(col) == 4 else (*col, 1.0)))
        i = len(self.v)
        self.v += [Vector(a), Vector(b), Vector(c)]
        self.f.append((i, i + 1, i + 2))
        self.c.append(col if len(col) == 4 else (*col, 1.0))

    def viereck(self, a, b, c, d, col):
        self.tri(a, b, c, col); self.tri(a, c, d, col)

    def loft(self, ringe, col, deckel=True, boden=False):
        """ringe: Liste von Punktlisten (gleich lang). col = Farbe oder fn(Mitte des Dreiecks)"""
        fn = col if callable(col) else (lambda p: col)
        n = len(ringe[0])
        for r0, r1 in zip(ringe, ringe[1:]):
            for i in range(n):
                j = (i + 1) % n
                m = (Vector(r0[i]) + Vector(r1[j])) / 2
                self.viereck(r0[i], r0[j], r1[j], r1[i], fn(m))
        for r, an, um in ((ringe[-1], deckel, False), (ringe[0], boden, True)):
            if an:
                m = sum((Vector(p) for p in r), Vector()) / n
                for i in range(n):
                    a, b = r[i], r[(i + 1) % n]
                    self.tri(m, b if um else a, a if um else b, fn(m))

    def ring(self, m, r, n, dreh=0.0, achse=None):
        """Kreis um m, quer zu achse; r = Zahl oder fn(i)"""
        q = Vector(achse).to_track_quat('Z', 'Y') if achse is not None else None
        out = []
        for i in range(n):
            a = i / n * TAU + dreh
            rr = r(i) if callable(r) else r
            p = Vector((math.cos(a) * rr, math.sin(a) * rr, 0))
            out.append(Vector(m) + (q @ p if q else p))
        return out

    def rohr(self, pfad, radien, n, col, deckel=True, boden=False):
        """Röhre entlang eines Pfads"""
        pfad = [Vector(p) for p in pfad]
        def ringe(k): return [self.ring(p, radien[i], k, 0.0, pfad[min(i + 1, len(pfad) - 1)] - pfad[max(i - 1, 0)]) for i, p in enumerate(pfad)]
        if n > 3 and not self.fein and not callable(col):  # von weitem genügt ein Dreikant
            g = Netz(); g.loft(ringe(3), col, deckel, boden); self.weit += g.weit
            self.fein = True; self.loft(ringe(n), col, deckel, boden); self.fein = False
        else:
            self.loft(ringe(n), col, deckel, boden)

    def klump(self, m, r, col, platt=0.85, zack=0.14, sub=1):
        """kantiger Klumpen (20 Dreiecke): Blätterbüschel, Fels"""
        t = (1 + 5 ** 0.5) / 2
        roh = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
        rot = Matrix.Rotation(random.random() * TAU, 3, 'Z') @ Matrix.Rotation(random.random() * TAU, 3, 'X')
        ps = []
        for p in roh:
            q = rot @ Vector(p).normalized() * r * random.uniform(1 - zack, 1 + zack)
            ps.append(Vector(m) + Vector((q.x, q.y, q.z * platt)))
        fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
        klein = r < 0.12 and not self.fein and not callable(col)
        if klein:  # von weitem ein Achtflächner
            m = Vector(m); x, y, z = Vector((r, 0, 0)), Vector((0, r, 0)), Vector((0, 0, r * platt))
            for u, v, w in ((x, y, z), (y, -x, z), (-x, -y, z), (-y, x, z), (y, x, -z), (-x, y, -z), (-y, -x, -z), (x, -y, -z)): self.weit.append((m + u, m + v, m + w, col if len(col) == 4 else (*col, 1.0)))
            self.fein = True
        for a, b, c in fs:
            n = (ps[b] - ps[a]).cross(ps[c] - ps[a]).normalized()
            self.tri(ps[a], ps[b], ps[c], col(n, (ps[a] + ps[b] + ps[c]) / 3) if callable(col) else col)
        if klein: self.fein = False

    def blatt(self, p, d, lang, breit, col, knick=0.25, haengt=0.0, teile=1, spitz=0.35):
        """gefaltetes Blatt ab p in Richtung d; haengt = biegt sich nach unten. 4 Dreiecke je Teil (Spitze 2)"""
        p = Vector(p); d = Vector(d).normalized()
        quer = d.cross(Vector((0, 0, 1)))
        quer = quer.normalized() if quer.length > 0.01 else Vector((1, 0, 0))
        c2 = tuple(x * 0.82 for x in col[:3]) + tuple(col[3:])
        alt = (p, p, p); m = p
        if teile == 1 and not self.fein:  # von weitem: Umriss des Blatts als ein Dreieck
            b = quer * breit * 0.63; n = d.cross(quer) * breit * 0.1
            s = p + (d + Vector((0, 0, -haengt * 0.5))).normalized() * lang * 0.5; s = s + (d + Vector((0, 0, -haengt))).normalized() * lang * 0.5
            w = p.lerp(s, 0.22) + n
            self.weit.append((w - b, w + b, s, tuple(x * 0.91 for x in col[:3]) + tuple(col[3:])))
        vorher = self.fein; self.fein = vorher or teile == 1
        for i in range(teile + 1):
            t = (i + 1) / (teile + 1)
            dd = (d + Vector((0, 0, -haengt * t))).normalized()
            m2 = m + dd * lang / (teile + 1)
            if i == teile:
                self.tri(alt[1], alt[0], m2, col); self.tri(alt[0], alt[2], m2, c2)
                break
            b = breit * (1.0 if i == 0 else 1.0 - spitz * i / teile)
            hoch = quer.cross(dd) * -b * knick
            l, r = m2 + quer * b * 0.5 - hoch, m2 - quer * b * 0.5 - hoch
            if i == 0:
                self.tri(p, m2, l, col); self.tri(p, r, m2, c2)
            else:
                self.viereck(alt[0], m2, l, alt[1], col); self.viereck(alt[0], alt[2], r, m2, c2)
            alt = (m2, l, r); m = m2
        self.fein = vorher

    def kugel(self, m, r, n, stufen, col, von=0.0, bis=1.0, platt=1.0):
        """Kuppel/Kugel aus Ringen; von/bis 0 = unten, 1 = Spitze"""
        ringe = []
        for i in range(stufen + 1):
            a = (von + (bis - von) * i / stufen) * math.pi - math.pi / 2
            ringe.append(self.ring((m[0], m[1], m[2] + math.sin(a) * r * platt), max(math.cos(a) * r, 0.001), n, 0.2 * i))
        self.loft(ringe, col, False)

    def versteckt(self, tris, rest=0.0, unten=-1.0):
        """Welche Dreiecke sieht man von außen aus keiner Richtung (oder höchstens zum Anteil rest)? Sieben Punkte je Dreieck, 300 Richtungen.
        unten: so steil von unten schaut nie jemand hin (-1 = von überall, -0.35 = was auf dem Boden steht)"""
        baum = BVHTree.FromPolygons([tuple(p) for t in tris for p in t[:3]], [(i * 3, i * 3 + 1, i * 3 + 2) for i in range(len(tris))], all_triangles=True)
        ziele = []
        for k in range(300):
            z = 1 - 2 * (k + 0.5) / 300; r = math.sqrt(1 - z * z); ziele.append(Vector((math.cos(k * 2.39996) * r, math.sin(k * 2.39996) * r, z)))
        ziele = [d for d in ziele if d.z >= unten]
        weg = set()
        for i, (a, b, c, _) in enumerate(tris):
            if (b - a).cross(c - a).length < 1e-9: weg.add(i); continue  # ohne Fläche (blatt mit teile = 0)
            punkte = [a * u + b * v + c * w for u, v, w in ((1 / 3, 1 / 3, 1 / 3), (.94, .03, .03), (.03, .94, .03), (.03, .03, .94), (.49, .49, .02), (.02, .49, .49), (.49, .02, .49))]
            frei = 0; genug = rest * len(punkte) * len(ziele)
            for p in punkte:
                frei += sum(1 for d in ziele if baum.ray_cast(p + d * 0.0005, d)[0] is None)
                if frei > genug: break
            else: weg.add(i)
        return weg

    def innen_weg(self, unten=-1.0):
        """Was ganz im Laub steckt, zeichnet niemand: am Aussehen ändert sich nichts"""
        weg = self.versteckt([(self.v[f[0]], self.v[f[1]], self.v[f[2]], None) for f in self.f], 0.0, unten)
        behalten = [i for i in range(len(self.f)) if i not in weg]
        self.v = [self.v[k] for i in behalten for k in self.f[i]]; self.c = [self.c[i] for i in behalten]
        self.f = [(i * 3, i * 3 + 1, i * 3 + 2) for i in range(len(behalten))]

    def obj_weit(self, name, mat, unten=-1.0):
        """die Form für die Ferne: einfache Blätter, ohne Verstecktes"""
        z = Netz(); weg = self.versteckt(self.weit, 0.05, unten)
        for i, t in enumerate(self.weit):
            if i not in weg: z.tri(*t)
        return z.obj(name, mat)

    def obj(self, name, mat):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in self.v], [], self.f)
        ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
        for p, c in zip(me.polygons, self.c):
            for li in p.loop_indices:
                ca.data[li].color = c
        me.color_attributes.active_color = ca
        me.materials.append(mat)
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        for p in me.polygons: p.use_smooth = False
        print("%-14s %4d Dreiecke" % (name, len(self.f)))
        return o


def raus(pfad, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=pfad, export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_vertex_color='ACTIVE')
