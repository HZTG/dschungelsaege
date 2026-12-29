"""Update 214: rechnet die Ecken der importierten Modelle so um, dass sie sich viel dichter packen lassen. Wird von pakete_klein.py benutzt.
Größe, Ecken, Dreiecke und Hüllen bleiben genau gleich, nur einzelne Bytes ändern sich:
- Godot speichert die Richtung einer Ecke als Drehachse + Winkel. Die Drehung um die eigene Achse ist frei (nur für Normal-Karten wichtig,
  die es hier nicht gibt). Wir nehmen immer den Winkel 180 Grad: dieselbe Richtung, aber der Winkel ist überall gleich.
- Richtung auf rund 0,25 Grad und Eckenfarbe auf 64 Stufen gerundet: sieht man nicht."""
import struct
import numpy as np

RUND = 32
COMPRESS = 1 << 29   # Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
VERTEX, NORMAL, COLOR = 1, 2, 8
KNOCHEN = 1 << 10 | 1 << 11
FEST = {1: 0, 2: 4, 3: 4, 4: 4, 10: 8, 11: 16, 12: 12, 13: 16, 14: 16, 15: 24, 16: 36, 17: 48, 18: 24, 20: 16, 23: 4, 40: 8, 41: 8, 45: 8, 46: 16, 47: 12, 50: 16, 51: 16, 52: 64}
LISTE = {31: 1, 32: 4, 33: 4, 35: 12, 36: 16, 37: 8, 48: 8, 49: 8, 53: 16}


class Leser:
    """liest die binären Godot-Dateien (Inhalt einer RSCC-Datei, Fassung 6) gerade weit genug, um die Flächen der Netze zu finden"""

    def __init__(self, b, nur_kopf=False):
        self.b, self.p, self.flaechen = b, 0, []
        if self.u32() or self.u32():
            raise ValueError("große Zahlen kann ich nicht")
        self.p = 16
        if self.u32() != 6:
            raise ValueError("andere Fassung der Datei")
        self.text()
        self.p += 8
        flags = self.u32()
        self.p += 8
        if flags & 8:
            self.text()
        self.p += 44
        self.namen = [self.text() for _ in range(self.u32())]
        for _ in range(self.u32()):
            self.text(), self.text()
            if flags & 2:
                self.p += 8
        orte = []
        self.ortsangaben = []
        for _ in range(self.u32()):
            self.text()
            self.ortsangaben.append(self.p)
            orte.append(struct.unpack_from("<Q", b, self.p)[0])
            self.p += 8
        for o in [] if nur_kopf else orte:
            self.p = o
            art = self.text()
            for _ in range(self.u32()):
                name = self.namen[self.u32()]
                w = self.wert()
                if art == "ArrayMesh" and name == "_surfaces":
                    self.flaechen += w

    def u32(self):
        self.p += 4
        return struct.unpack_from("<I", self.b, self.p - 4)[0]

    def text(self):
        n = self.u32()
        self.p += n
        return self.b[self.p - n:self.p].rstrip(b"\0").decode()

    def name(self):
        i = self.u32()
        if i & 0x80000000:
            n = i & 0x7FFFFFFF
            self.p += n
            return self.b[self.p - n:self.p].rstrip(b"\0").decode()
        return self.namen[i]

    def wert(self):
        t = self.u32()
        if t in FEST:
            self.p += FEST[t]
            if t in (3, 40):
                return struct.unpack_from("<i" if t == 3 else "<q", self.b, self.p - FEST[t])[0]
            return None
        if t in LISTE:
            n = self.u32()
            a = self.p
            self.p += (n * LISTE[t] + 3) & ~3
            return a, n
        if t == 5:
            return self.text()
        if t == 44:
            return self.text()
        if t == 34:
            return [self.text() for _ in range(self.u32())]
        if t == 22:
            n = struct.unpack_from("<HH", self.b, self.p)
            self.p += 4
            return [self.name() for _ in range(n[0] + (n[1] & 0x7FFF))]
        if t == 24:
            art = self.u32()
            if art == 1:      # von außen, alte Art
                return self.text(), self.text()
            if art in (2, 3):
                return self.u32()
            return None
        if t == 26:
            return {self.wert(): self.wert() for _ in range(self.u32() & 0x7FFFFFFF)}
        if t == 30:
            return [self.wert() for _ in range(self.u32() & 0x7FFFFFFF)]
        raise ValueError("unbekannter Wert %d bei %d" % (t, self.p))


def _achse(o):
    """Oktaeder -> Richtung, wie im Shader"""
    f = o / 65535.0 * 2 - 1
    z = 1 - np.abs(f).sum(1)
    t = np.maximum(-z, 0)[:, None]
    v = np.concatenate([f - t * np.sign(f), z[:, None]], 1)
    return v / np.linalg.norm(v, axis=1, keepdims=True)


def richtung(o, w):
    """Achse + Winkel -> Richtung der Ecke (axis_angle_to_tbn im Shader)"""
    x, y, z = _achse(o).T
    a = np.abs(w / 65535.0 * 2 - 1) * np.pi
    c, s = np.cos(a), np.sin(a)
    return np.stack([(1 - c) * z * x - s * y, (1 - c) * z * y + s * x, (1 - c) * z * z + c], 1)


def umrechnen(inhalt):
    """gibt den Inhalt gleich lang zurück; Flächen in anderem Format bleiben unberührt"""
    neu = bytearray(inhalt)
    for f in Leser(inhalt).flaechen:
        art, n = f["format"], f["vertex_count"]
        vo, vl = f["vertex_data"]
        if not art & COMPRESS or not art & NORMAL or art & KNOCHEN or vl != 12 * n or f.get("blend_shape_data", (0, 0))[1]:
            continue
        ecke = np.frombuffer(neu, "<u2", 4 * n, vo).reshape(n, 4)
        ax = np.frombuffer(neu, "<u2", 2 * n, vo + 8 * n).reshape(n, 2)
        if (ecke[:, 3] == 65535).all():   # war schon dran
            continue
        r = richtung(ax, ecke[:, 3])
        h = r + [0, 0, 1]
        l = np.linalg.norm(h, axis=1)
        h[l < 1e-3] = [1, 0, 0]
        h /= np.abs(h).sum(1)[:, None]                  # z >= 0, also ohne Umklappen
        neue_achse = np.minimum(np.round((h[:, :2] * 0.5 + 0.5) * 65535 / RUND) * RUND, 65535).astype("<u2")
        assert (richtung(neue_achse, np.full(n, 65535)) * r).sum(1).min() > 0.99998, "Richtung verrutscht"   # unter 0,4 Grad
        ecke[:, 3] = 65535
        ax[:] = neue_achse
        if art & COLOR:
            ao, al = f["attribute_data"]
            farbe = np.frombuffer(neu, "u1", al, ao).reshape(n, -1)[:, :3]
            farbe[:] = np.round(np.round(farbe / 255 * 63) * 255 / 63).astype("u1")
    return bytes(neu)


def ohne_magie(b):
    """RSRC-Datei -> Inhalt, wie er in einer RSCC-Datei steht: vier Zeichen weniger, also rücken alle Ortsangaben um vier vor"""
    inhalt = bytearray(b[4:])
    for p in Leser(bytes(inhalt), nur_kopf=True).ortsangaben:
        struct.pack_into("<Q", inhalt, p, struct.unpack_from("<Q", inhalt, p)[0] - 4)
    return bytes(inhalt)
