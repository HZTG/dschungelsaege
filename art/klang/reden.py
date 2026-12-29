"""Runde 214: was der Mund aus mund.py sagt und wie. Erfundene Worte, aber gesprochen wie Menschen reden:
betonte Silben sind länger, lauter und offener, unbetonte huschen vorbei; am Satzende wird es langsam und tief; eine Frage hebt sich;
vor langen Sätzen hört man Luft holen; die Stimme zittert nie gleichmäßig. Elf Aufnahmen je Figur:
0-1 kurz, 2-5 Satz, 6-7 Frage, 8-9 Ausruf, 10 lachen, gähnen oder brummeln."""
import zlib
import numpy as np
import mund
from mund import SR, TAKT

# Zungenrücken (Ring, Höhe) und Lippen, mit mund.formanten() auf echte Vokale abgestimmt
VOKAL = {"a": (15.5, 2.7, 1.5), "e": (30, 3.0, 1.1), "i": (27, 2.2, 1.5), "o": (21, 2.2, 0.8), "u": (23, 2.2, 0.55), "ö": (26, 3.0, 0.8), "ü": (26, 2.2, 1.1), "ä": (25, 3.4, 1.5), "ə": (15, 3.4, 0.8)}
# Mitlaut: Art, Ort (Ring; 41 = Lippen), Enge cm, Dauer s, stimmhaft 0..1, Zischen
LAUT = {"m": ("nase", 41, -0.4, 0.075, 1.0, 0), "n": ("nase", 36, -0.4, 0.065, 1.0, 0), "b": ("zu", 41, -0.5, 0.06, 0.45, 0), "d": ("zu", 36, -0.5, 0.05, 0.45, 0), "g": ("zu", 23, -0.5, 0.06, 0.45, 0),
        "p": ("zu", 41, -0.5, 0.085, 0.0, 0), "t": ("zu", 36, -0.5, 0.08, 0.0, 0), "k": ("zu", 23, -0.5, 0.085, 0.0, 0), "f": ("reib", 41, 0.42, 0.085, 0.0, 0.5), "s": ("reib", 37, 0.4, 0.09, 0.0, 0.55), "S": ("reib", 32, 0.45, 0.09, 0.0, 0.9),
        "x": ("reib", 21, 0.45, 0.08, 0.0, 0.8), "h": ("hauch", 0, 9, 0.055, 0.0, 0), "w": ("reib", 41, 0.6, 0.055, 0.85, 0.12), "l": ("gleit", 36, 0.75, 0.055, 0.9, 0), "j": ("gleit", 28, 0.6, 0.06, 0.9, 0.05), "r": ("roll", 20, 0.65, 0.065, 0.85, 0.1), "": ("", 0, 9, 0.02, 1.0, 0)}
# Hz, Halsgröße (klein = lang und tief), Silben je Sekunde, Spanne in Halbtönen, Pressung 0..1, Hauch, rau, zittrig, Anlaute, Vokale, Auslaute
STIMMEN = {
    "tief": (88, 0.86, 4.0, 6.0, 0.62, 0.10, 0.10, 0.0, "bmdgrwbl", "oauaöə", "mnlr"),
    "brummig": (106, 0.90, 4.6, 5.0, 0.72, 0.12, 0.30, 0.0, "mbgrmknw", "uoaəöo", "mrxn"),
    "mann": (122, 0.95, 5.2, 7.5, 0.60, 0.12, 0.08, 0.0, "bdnlmwhgtfr", "aeoəiuä", "nlsrm"),
    "frau": (202, 1.10, 5.4, 9.0, 0.56, 0.20, 0.05, 0.0, "ldnmwjhtSf", "aeiəoäü", "nlsm"),
    "hell": (238, 1.15, 5.9, 11.0, 0.58, 0.18, 0.05, 0.0, "ljdnwbhtk", "iaeəäoü", "nls"),
    "kind": (298, 1.32, 5.3, 11.0, 0.62, 0.22, 0.08, 0.0, "bdmnwljt", "aeiuoə", "nm"),
    "opa": (128, 0.95, 3.7, 8.0, 0.66, 0.26, 0.40, 0.035, "hnmbwdjr", "aəoäeö", "mnxr"),
    "oma": (205, 1.06, 4.1, 9.0, 0.60, 0.26, 0.24, 0.035, "njlhmdwS", "eaiəöoü", "njls"),
    "hektisch": (168, 1.02, 7.6, 9.5, 0.68, 0.16, 0.08, 0.0, "dbtgnljkp", "aeiəäu", "tsn"),
    "verschlafen": (104, 0.94, 3.1, 5.0, 0.36, 0.42, 0.18, 0.0, "mnhwlmj", "oaəuöo", "mnm"),
    "affe": (285, 1.24, 6.0, 14.0, 0.66, 0.20, 0.22, 0.0, "gkhwhjg", "uauoia", "k"),
    "tier": (330, 1.42, 6.0, 9.0, 0.58, 0.24, 0.20, 0.0, "mnwbjl", "öäəieu", "m"),
    "waschbaer": (255, 1.30, 6.6, 12.0, 0.70, 0.22, 0.42, 0.0, "rrwrmjrg", "öäüəöi", "rr"),
}
ANZAHL = 11
ARTEN = ("kurz", "kurz", "satz", "satz", "satz", "satz", "frage", "frage", "ruf", "ruf", "extra")
FUESSE = ((1,), (2,), (2, 1), (3, 2), (2, 2), (3, 2, 2), (2, 2), (3, 2, 2), (1, 1), (2, 1, 1), ())      # Silben je Wort, die erste ist betont


def unruhe(R, n, hz):
    """langsam wandernder Zufall, weich, Streuung etwa 1"""
    k = max(4, int(n * TAKT * hz) + 3)
    p = np.convolve(R.normal(0, 1, k + 2), [0.25, 0.5, 0.25], "valid") * 1.6
    x = np.linspace(0, k - 1, n)
    i = np.minimum(x.astype(int), k - 2)
    f = 0.5 - 0.5 * np.cos(np.pi * (x - i))
    return p[i] * (1 - f) + p[i + 1] * f


class Spur:
    """Punkte (s, Wert), dazwischen gleitet es: Zunge, Lippen, Gaumen und Kehle sind verschieden träge"""
    def __init__(self, wert):
        self.p = [(0.0, wert)]

    def __call__(self, t, wert):
        self.p.append((max(t, self.p[-1][0] + 1e-4), wert))

    def kurve(self, n, ms):
        t = np.arange(n) * TAKT
        y = np.interp(t, [p[0] for p in self.p], [p[1] for p in self.p])
        k = np.hanning(max(3, int(ms) | 1))
        return np.convolve(np.pad(y, len(k) // 2, mode="edge"), k / k.sum(), "valid")[:n]


class Satz:
    def __init__(self, name, nr):
        self.name, self.nr, self.art = name, nr, ARTEN[nr]
        self.R = np.random.default_rng(zlib.crc32(("reden %s %d" % (name, nr)).encode()))
        self.ton, self.gross, self.tempo, self.spanne, self.press, self.hauch, self.rau, self.zitter, self.an, self.vok, self.ausl = STIMMEN[name]
        v = VOKAL["ə"]
        self.zi, self.zd, self.li, self.kl = Spur(v[0]), Spur(v[1]), Spur(v[2]), Spur(0.0)
        self.zu, self.ei, self.ed, self.se = Spur(1.6), Spur(30), Spur(1.6), Spur(0.01)
        self.lu, self.ho, self.pr = Spur(0.0), Spur(0.0), Spur(self.press)       # Hauch an der Kehle, Melodie in Halbtönen, Pressung
        self.reib, self.platz, self.roll = [], [], []      # (Ring, von, bis, Stärke), (Zeit, Ring, Stärke), (von, bis)
        self.t = 0.04

    def u(self, a, b):
        return self.R.uniform(a, b)

    def mitlaut(self, c, v, stark, ende=False):
        """Enge schließen und öffnen, die Zunge ist dabei schon auf dem Weg zum Vokal"""
        art, ort, eng, d, st, z = LAUT[c]
        d *= self.u(0.85, 1.25) * (1.1 if stark else 0.8) * (5.2 / self.tempo) ** 0.6
        t, laut = self.t, self.letzt
        if art in ("nase", "zu", "reib", "gleit", "roll"):
            s, i = (self.zu, None) if ort == 41 else (self.ed, self.ei)
            if i:
                i(t - 0.035, ort); i(t + d + 0.03, ort)
            s(t - 0.03, 1.6); s(t + 0.004, eng); s(t + d - 0.012, eng if art != "roll" else eng + 0.15); s(t + d + (0.018 if art != "gleit" else 0.035), 1.6)
        if art == "nase":
            self.se(t - 0.045, 0.01); self.se(t, 0.42); self.se(t + d, 0.40); self.se(t + d + 0.06, 0.01)
        self.kl(t - 0.012, laut); self.kl(t + 0.012, laut * st * (0.7 if art != "nase" else 0.85)); self.kl(t + d - 0.008, laut * st * 0.8)
        nach = 0.0
        if z:
            self.reib.append((ort + 2 if ort < 41 else 42, t - 0.005, t + d + 0.005, z * (1.0 if stark else 0.7)))
            self.lu(t - 0.01, 0.0); self.lu(t + 0.01, 0.08); self.lu(t + d, 0.05)
        if art == "zu":
            self.platz.append((t + d - 0.002, ort, (0.28 if st == 0 else 0.13) * (1.0 if stark else 0.6)))
            if st == 0 and not ende:
                nach = self.u(0.018, 0.034) * (1.2 if stark else 0.7)
                self.lu(t + d - 0.01, 0.0); self.lu(t + d + 0.004, 0.5); self.lu(t + d + nach, 0.05)
                self.kl(t + d + nach * 0.6, 0.0)
        if art == "hauch":
            self.lu(t - 0.01, 0.0); self.lu(t + 0.02, 0.42); self.lu(t + d, 0.25); self.lu(t + d + 0.04, 0.0)
        if art == "roll":
            self.roll.append((t, t + d + 0.02))
        self.t += d + nach

    def silbe(self, an, vok, aus, d, laut, stark):
        v = VOKAL[vok]
        if not stark:                       # unbetont: der Mund macht den Weg nur halb
            v = tuple(0.6 * a + 0.4 * b for a, b in zip(v, VOKAL["ə"]))
        v = (v[0] + self.u(-0.8, 0.8), v[1] + self.u(-0.08, 0.08), v[2] * self.u(0.92, 1.05))
        for s, w in zip((self.zi, self.zd, self.li), v):
            s(self.t + 0.01, w * 0.75 + s.p[-1][1] * 0.25)
        self.mitlaut(an, v, stark)
        a = self.t
        z = VOKAL[str(self.R.choice(["i", "u"]))] if stark and vok in "aoä" and self.u(0, 1) < 0.35 else v       # ei, au: der Mund wandert weiter
        for s, w, y in zip((self.zi, self.zd, self.li), v, z):
            s(a + 0.02, w); s(a + d * 0.35, w); s(a + d * 0.85, 0.35 * w + 0.65 * y)
        self.kl(a + 0.022, laut); self.kl(a + d * 0.45, laut * self.u(0.94, 1.04)); self.kl(a + d * 0.9, laut * 0.8)
        self.letzt = laut * 0.75
        self.t = a + d
        if aus:
            self.mitlaut(aus, v, False, True)
        return a, a + d

    def atem(self, d=0.28, staerke=0.10):
        """Luft holen: Mund halb offen, es rauscht leise und wird heller"""
        t = self.t
        self.kl(t, 0.0); self.lu(t, 0.0); self.lu(t + d * 0.6, staerke); self.lu(t + d, 0.0)
        self.li(t + 0.05, 1.3); self.zi(t + 0.05, 17); self.zi(t + d, 24)
        self.t = t + d + 0.03

    def reden(self):
        R, art = self.R, self.art
        muede = self.name == "verschlafen"
        if art in ("satz", "ruf") and self.nr in (3, 5, 9) or muede and self.nr in (2, 4):
            self.atem(self.u(0.2, 0.34) * (1.5 if muede else 1.0) * (0.6 if self.name == "hektisch" else 1.0), 0.12 if self.name in ("opa", "oma", "verschlafen") else 0.07)
        else:
            self.kl(0.03, 0.0)
        self.letzt = 0.3
        worte = FUESSE[self.nr]
        gesamt = sum(worte)
        k, alt = 0, ("", "")
        gipfel = int(R.integers(0, len(worte))) if art == "satz" else (len(worte) - 1 if art == "frage" else 0)    # ein Wort trägt den Satz
        kraft = 1.18 if art == "ruf" else 0.95
        self.ho(0.0, self.spanne * (0.1 if art != "ruf" else 0.4))
        for w, m in enumerate(worte):
            for j in range(m):
                stark = j == 0
                ende = k == gesamt - 1
                while True:
                    neu = (str(R.choice(list(self.an))) if stark or self.u(0, 1) < 0.85 else "", str(R.choice(list(self.vok))) if stark or self.u(0, 1) < 0.35 else "ə")
                    if neu[0] != alt[0] and neu != alt:
                        break
                alt = neu
                aus = str(R.choice(list(self.ausl))) if self.u(0, 1) < (0.45 if j == m - 1 else 0.15) else ""
                if art == "frage" and ende:         # der letzte Vokal muss frei hochgehen können
                    aus, neu = str(self.R.choice(["", "", "n", "m"])), (neu[0], str(self.R.choice([q for q in self.vok if q != "ə"])))
                d = 0.62 / self.tempo * float(np.exp(R.normal(0, 0.17))) * (1.35 if stark else 0.62) * (1.25 if w == gipfel and stark else 1.0) * ((1.75 if art != "frage" else 2.6) if ende else 1.0)
                x = k / max(1, gesamt - 1)
                laut = (1.0 if stark or art == "frage" and ende else 0.62) * kraft * (1.12 if w == gipfel and stark else 1.0) * (1 - 0.25 * x * (art != "frage")) * self.u(0.9, 1.08)
                a, b = self.silbe(neu[0], neu[1], aus, d, laut, stark)
                self.melodie(a, b, x, w == gipfel, stark, ende)
                k += 1
            if w < len(worte) - 1 and self.u(0, 1) < (0.55 if muede else 0.3):       # kleine Denkpause
                self.kl(self.t + 0.03, 0.0)
                self.t += self.u(0.08, 0.2) * (1.6 if muede else 1.0)
                self.letzt = 0.0
        self.kl(self.t + 0.05, 0.05); self.kl(self.t + 0.11, 0.0)
        self.lu(self.t, 0.0); self.lu(self.t + 0.04, 0.10 + 0.25 * self.hauch); self.lu(self.t + 0.16, 0.0)     # die letzte Luft geht mit raus
        self.t += 0.2

    def melodie(self, a, b, x, traegt, stark, ende):
        """Halbtöne um die eigene Tonlage. Unbetonte Silben liegen auf dem Weg, nur betonte setzen einen Gipfel"""
        s, m = self.spanne, (a + b) / 2
        grund = s * (0.18 - 0.5 * x)
        if self.art == "ruf":
            grund = s * (0.45 - 0.75 * x)
        if self.art == "frage":
            grund = s * (0.12 - 0.35 * x)
            if ende:
                self.ho(a, -0.28 * s); self.ho(a + 0.45 * (b - a), -0.15 * s); self.ho(b - 0.03, 0.9 * s); self.ho(b + 0.1, 0.95 * s)
                self.pr(b, self.press - 0.12)
                return
        if stark:
            h = s * (self.u(0.5, 0.75) if traegt else self.u(0.12, 0.32)) * (1.25 if self.art == "ruf" else 1.0)
            self.ho(a - 0.01, grund + 0.1 * h); self.ho(a + (b - a) * self.u(0.4, 0.65), grund + h)
            self.pr(m, min(0.92, self.press + (0.10 if traegt else 0.03) + (0.08 if self.art == "ruf" else 0)))
            if not ende:
                self.ho(b + 0.02, grund + 0.25 * h)
        elif self.u(0, 1) < 0.4:
            self.ho(m, grund - s * self.u(0.0, 0.12))
        if ende:
            self.ho(b, -0.55 * s); self.ho(b + 0.12, -0.7 * s)
            self.pr(b, max(0.2, self.press - 0.15))
            self.knarzt = b - 0.09          # ganz unten fängt die Stimme an zu knarren

    # ---- lachen, gähnen, brummeln

    def lachen(self, n, vok, gab, hoch, laut=1.0, rau=False):
        self.letzt = 0.0
        d = gab
        for k in range(n):
            v = VOKAL[vok]
            for s, w in zip((self.zi, self.zd, self.li), v):
                s(self.t, w + 0.0)
            a = self.t
            x = k / max(1, n - 1)
            st = laut * (0.75 + 0.35 * np.sin(np.pi * min(1.0, 0.25 + x))) * self.u(0.85, 1.05) * (1 - 0.35 * x)
            self.kl(a, 0.0); self.kl(a + d * 0.22, st); self.kl(a + d * 0.48, st * 0.6); self.kl(a + d * 0.62, 0.0)
            self.lu(a, 0.09); self.lu(a + d * 0.3, 0.02); self.lu(a + d * 0.6, 0.10 * (1 - 0.5 * x)); self.lu(a + d * 0.95, 0.05)
            self.ho(a, self.spanne * (hoch - 0.75 * x) - 1.5); self.ho(a + d * 0.3, self.spanne * (hoch - 0.75 * x) + self.u(0, 1.5)); self.ho(a + d * 0.6, self.spanne * (hoch - 0.75 * x) - 3)
            self.t += d
            d *= self.u(1.0, 1.10)
        self.lu(self.t + 0.05, 0.05); self.lu(self.t + 0.12, 0.0)
        self.atem(0.3, 0.06)
        self.kl(self.t + 0.02, 0.0)

    def extra(self):
        n = self.name
        self.letzt = 0.0
        if n == "verschlafen":          # gähnt: ein, weit auf, seufzend hinunter
            self.atem(0.55, 0.07)
            t = self.t
            for q, v in ((0.0, "ə"), (0.25, "a"), (0.75, "a"), (1.1, "o"), (1.35, "u")):
                for s, w in zip((self.zi, self.zd, self.li), VOKAL[v]):
                    s(t + q, w)
            self.kl(t, 0.0); self.kl(t + 0.15, 0.7); self.kl(t + 0.6, 0.9); self.kl(t + 1.2, 0.3); self.kl(t + 1.4, 0.0)
            self.ho(t, 2.0); self.ho(t + 0.35, 8.0); self.ho(t + 0.8, 3.0); self.ho(t + 1.4, -5.0)
            self.lu(t, 0.02); self.lu(t + 0.9, 0.05); self.lu(t + 1.35, 0.10); self.lu(t + 1.6, 0.0)
            self.pr(t + 0.4, 0.5); self.pr(t + 1.3, 0.2)
            self.t = t + 1.45
            for _ in range(2):          # und schmatzt
                self.mitlaut("p", VOKAL["ə"], False)
                self.t += 0.1
        elif n == "brummig":            # hmpf, dann brummelt er mit geschlossenem Mund weiter
            for d, h, l in ((0.16, 1.0, 1.0), (0.12, -1.0, 0.7), (0.34, 2.5, 1.0), (0.26, -4.0, 0.75)):
                t = self.t
                self.zu(t - 0.02, -0.3); self.zu(t + d + 0.03, -0.3); self.se(t - 0.02, 0.45); self.se(t + d, 0.45)
                self.kl(t, 0.0); self.kl(t + 0.03, l); self.kl(t + d * 0.7, l * 0.8); self.kl(t + d, 0.0)
                self.ho(t, h); self.ho(t + d * 0.4, h + 1.5); self.ho(t + d, h - 2.5)
                self.t += d + self.u(0.05, 0.12)
            self.zu(self.t, -0.3); self.zu(self.t + 0.03, 0.45)
            self.reib.append((42, self.t, self.t + 0.16, 0.5)); self.lu(self.t, 0.3); self.lu(self.t + 0.16, 0.0)
        elif n == "waschbaer":          # schnurrt und schnattert in einem, wie Waschbären es tun, hinten hoch
            self.lachen(3, "ü", 0.11, 0.5)
            t = self.t
            for q, h, l in ((0.0, 0.0, 0.0), (0.06, 1.0, 1.0), (0.45, 4.0, 0.9), (0.7, 9.0, 0.7), (0.8, 6.0, 0.0)):
                self.kl(t + q, l); self.ho(t + q, h)
            for s, w in zip((self.zi, self.zd, self.li), VOKAL["ö"]):
                s(t, w)
            self.roll.append((t, t + 0.75))
            self.t = t + 0.8
        elif n == "affe":               # u-u-u, dann überschlägt er sich: a-a-a
            for k in range(3):
                self.lachen(1, "u", 0.17, 0.1 + 0.18 * k, 0.8)
                self.t -= 0.30
            self.lachen(4, "a", 0.13, 0.85, 1.1)
        elif n == "hektisch":           # oh oh oh oh, ganz schnell
            self.lachen(5, "o", 0.115, 0.55)
        else:
            z = {"mann": (4, "a", 0.17, 0.45), "tief": (4, "o", 0.23, 0.35), "frau": (5, "a", 0.15, 0.6), "hell": (6, "i", 0.125, 0.65), "kind": (6, "i", 0.12, 0.6), "opa": (4, "ö", 0.21, 0.4), "oma": (5, "ə", 0.17, 0.5), "tier": (5, "ü", 0.11, 0.6)}[n]
            self.lachen(*z)

    def plan(self):
        """alle Spuren -> Durchmesser, Gaumen, Strömung und Geräusche für mund.rechnen"""
        self.knarzt = None
        self.extra() if self.art == "extra" else self.reden()
        R, n = self.R, int((self.t + 0.08) / TAKT)
        d = mund.ringe(self.zi.kurve(n, 70), self.zd.kurve(n, 70), self.li.kurve(n, 80), self.ei.kurve(n, 10), self.ed.kurve(n, 26), self.zu.kurve(n, 26))
        for a, b in self.roll:              # Zäpfchen oder Zunge flattert
            t = np.arange(n) * TAKT
            m = (t > a) & (t < b)
            d[:, 18:22] *= np.where(m, 0.72 + 0.28 * np.sin(2 * np.pi * np.cumsum(25 + 2 * unruhe(R, n, 6)) * TAKT), 1.0)[:, None]
        kl, lu, ho, pr = np.clip(self.kl.kurve(n, 24), 0, None), np.clip(self.lu.kurve(n, 24), 0, None), self.ho.kurve(n, 75), self.pr.kurve(n, 90)
        # nichts bleibt genau gleich: Tonhöhe wandert langsam, zittert klein, die Kraft auch
        ho = ho + 0.35 * unruhe(R, n, 3.5) + 0.16 * unruhe(R, n, 14)
        t = np.arange(n) * TAKT
        zit = self.zitter * np.sin(2 * np.pi * np.cumsum(5.4 + 0.8 * unruhe(R, n, 2)) * TAKT) * (0.6 + 0.4 * np.clip(unruhe(R, n, 2), -1, 1))
        f0 = self.ton * 2 ** (ho / 12) * (1 + zit) / self.gross
        kl = kl * (1 + 0.10 * unruhe(R, n, 9) + 2.0 * zit)
        ns = n * int(SR * TAKT)
        auf = lambda y: np.interp(np.arange(ns) / SR, t, y)
        ph = np.cumsum(auf(f0)) / SR
        nr = np.floor(ph).astype(int)
        # jede Schwingung der Stimmlippen ein wenig anders, raue Stimmen mehr, am Satzende knarrt es
        z = nr.max() + 2
        ruck, wucht = R.normal(0, 0.006 + 0.028 * self.rau, z), 1 + R.normal(0, 0.03 + 0.12 * self.rau, z)
        wucht[1::2] *= 1 - 0.30 * self.rau
        ph2 = ph + np.interp(ph, np.arange(z), np.cumsum(ruck) - np.arange(z) * np.mean(ruck))
        ph2 = np.maximum.accumulate(ph2)
        nr = np.clip(np.floor(ph2).astype(int), 0, z - 1)
        K, P = auf(kl), np.clip(auf(pr) + 0.12 * (auf(kl) - 0.8), 0.05, 0.93)
        w = wucht[nr]
        if self.knarzt and self.gross < 1.2:
            kn = np.clip((np.arange(ns) / SR - self.knarzt) / 0.08, 0, 1) * (0.35 + 0.65 * self.rau)
            w = w * np.where(nr % 2 == 1, 1 - 0.75 * kn, 1.0)
        rd = np.clip(3 * (1 - P), 0.5, 2.7)
        welle = mund.lippen(ph2 - np.floor(ph2), rd) * K * w * P ** 0.25
        rausch = R.normal(0, 1, ns)
        rausch = np.convolve(rausch, [0.25, 0.5, 0.25], "same")       # die Kehle rauscht dunkler als die Zähne
        offen = 0.35 + 0.65 * np.clip(np.sin(2 * np.pi * (ph2 % 1.0)), 0, 1)       # Hauch kommt im Takt der Stimmlippen
        q = welle + rausch * (0.22 * self.hauch * K * offen * (1.15 - P) * 2 + 0.55 * auf(lu))
        orte = []
        x = np.arange(ns) / SR
        for ort, a, b, st in self.reib:
            h = np.clip(np.minimum((x - a) / 0.02, (b - x) / 0.025), 0, 1)
            orte.append((min(ort, 43), R.normal(0, 1, ns) * h * h * (3 - 2 * h) * 0.09 * st * (0.6 + 0.4 * offen * (K > 0.2) + 0.4 * (K <= 0.2))))
        for a, ort, st in self.platz:       # der Druck entlädt sich
            k = x - a
            orte.append((min(ort + 1, 43), np.where(k >= 0, st * 2.0 ** (-np.clip(k, 0, 1) * 260), 0.0) * (0.6 + 0.5 * R.normal(0, 1, ns)) * (k < 0.05)))
        return dict(brust=welle, d=d, segel=np.clip(self.se.kurve(n, 45), 0.01, None), quelle=q, orte=orte)


def warm(s, gross, brust):
    """Brustkorb und Wangen geben tiefe Töne ab, auch wenn der Mund zu ist; oben wird es weich, wie Gemurmel ein paar Schritte weiter"""
    m = 2 * len(s)
    f = np.fft.rfftfreq(m, 1 / SR)
    tief = np.fft.rfft(brust, m) / (1 + (f / 260) ** 2) ** 1.5 * (f / 90) / (1 + f / 90) * 0.10
    oben = 1 / np.sqrt(1 + (f / (3400 * gross ** 0.4)) ** 3) / np.sqrt(1 + (f / 7500) ** 8)
    unten = 1 / np.sqrt(1 + (70 / np.maximum(f, 1)) ** 4)
    return np.fft.irfft((np.fft.rfft(s, m) * oben + tief) * unten, m)[: len(s)]


def kleiner(s, faktor):
    """kleiner Kopf: schneller abspielen (über das Spektrum, ohne Treppen)"""
    m = int(len(s) / faktor)
    k = min(m, len(s)) // 2 + 1
    f = np.fft.rfft(s)
    g = np.zeros(m // 2 + 1, complex)
    g[: min(k, len(g))] = f[: min(k, len(g))]
    return np.fft.irfft(g, m) * m / len(s)


class Affe(Satz):
    """Runde 214: kichern, schimpfen, durch die Luft sausen, alles mit demselben Mund"""
    def __init__(self, laut, nr):
        super().__init__("affe", 10)
        self.R = np.random.default_rng(zlib.crc32(("affe %s %d" % (laut, nr)).encode()))
        self.laut, self.i = laut, nr
        self.ton = 285 * self.u(0.92, 1.12)

    def extra(self):
        self.letzt = 0.0
        if self.laut == "kicher":       # hi-hi-hi, u-hu-hu-ha: jedes anders lang und hoch
            n, v, g, h = ((5, "i", 0.115, 0.75), (4, "u", 0.14, 0.5), (6, "ä", 0.105, 0.8), (3, "a", 0.15, 0.65), (5, "ü", 0.12, 0.95))[self.i]
            self.lachen(n, v, g, h)
        elif self.laut == "schnatter":  # schimpft: kurze harte Silben, die durcheinander springen
            for k in range(5 + self.i % 2):
                self.letzt = 0.3
                a, b = self.silbe(str(self.R.choice(list("kgtj"))), str(self.R.choice(list("äaei"))), "k" if self.u(0, 1) < 0.3 else "", self.u(0.035, 0.07), self.u(0.8, 1.15), True)
                self.ho(a, self.u(0, 6)); self.ho(b, self.u(3, 13))
            self.kl(self.t + 0.03, 0.0)
            self.pr(0.1, 0.85)
        else:                           # huiii: Schwung holen, steil hoch, oben jauchzen, runter
            t, l = self.t, self.u(0.85, 1.15)
            for q, v in ((0.0, "u"), (0.14, "u"), (0.32, "i"), (1.0, "i")):
                for s, w in zip((self.zi, self.zd, self.li), VOKAL[v]):
                    s(t + q * l, w)
            top = (13, 16, 11)[self.i]
            self.kl(t, 0.0); self.kl(t + 0.05, 0.8); self.kl(t + 0.7 * l, 1.05); self.kl(t + l, 0.0)
            self.lu(t, 0.25); self.lu(t + 0.06, 0.03); self.lu(t + l, 0.10)
            self.ho(t, 0.0); self.ho(t + 0.35 * l, top * 0.7); self.ho(t + (0.6 + 0.08 * self.i) * l, top); self.ho(t + l, top - 9)
            for k in range(6):          # oben wackelt die Stimme vor Freude
                self.ho(t + (0.7 + 0.045 * k) * l, top - 1.5 * k + (2 if k % 2 else -2))
            self.t = t + l


fertig = {}
affen = {}


def affe(laut, nr):
    if not affen:
        l = [Affe(a, i) for a, n in (("kicher", 5), ("schnatter", 4), ("huiii", 3)) for i in range(n)]
        plaene = [s.plan() for s in l]
        for s, p, x in zip(l, plaene, mund.rechnen(plaene)):
            affen[(s.laut, s.i)] = kleiner(warm(x, s.gross, p["brust"]), s.gross)
    return affen[(laut, nr)]


def brabbel(name, nr):
    """rechnet beim ersten Aufruf alle Figuren auf einmal"""
    if not fertig:
        l = [Satz(n, i) for n in STIMMEN for i in range(ANZAHL)]
        # Zeit im Schlauch läuft langsamer oder schneller, damit nach kleiner() Tempo und Tonhöhe stimmen
        plaene = []
        for s in l:
            s.tempo /= s.gross
            plaene.append(s.plan())
        l2 = sorted(range(len(l)), key=lambda i: len(plaene[i]["quelle"]))
        for a in range(0, len(l2), 48):
            teil = l2[a:a + 48]
            for i, x in zip(teil, mund.rechnen([plaene[i] for i in teil])):
                fertig[(l[i].name, l[i].nr)] = kleiner(warm(x, l[i].gross, plaene[i]["brust"]), l[i].gross)
    return fertig[(name, nr)]
