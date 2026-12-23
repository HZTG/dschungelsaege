"""Update 187: die Erkennungsmelodie "Hin und her" als fertige Aufnahme, alles errechnet.
thema.ogg (läuft im Kreis: Startmenü, Abspann), thema_gross.ogg (großer Moment), thema_kurz.ogg (neue Zone).
Die Noten kommen aus lieder.py, dieselben, die Fritz' Band spielt. Aufruf: python art/klang/thema.py"""
import os, sys
import numpy as np
import lieder as L
import synth as S
import geraeusche as G
from synth import SR, zeit, rauschen, filter_, band, bogen, dazu, knall, bums

LIED = L.LIEDER[0]
note = G.note
_kasten = {}


def merken(f):
    def g(*a):
        k = (f.__name__,) + a
        if k not in _kasten:
            S.saat(repr(k))
            _kasten[k] = f(*a)
        return _kasten[k]
    return g


@merken
def gitarre(n):          # Stahlsaite: hohe Teiltöne sterben zuerst, zwei leicht verstimmte Ebenen, Kasten bei 105 und 210 Hz
    t = zeit(2.2)
    f0 = note(n)
    s = np.zeros(len(t))
    for k in range(1, 26):
        f = f0 * k * np.sqrt(1 + 0.00012 * k * k)
        if f > SR * 0.45:
            break
        zupf = abs(np.sin(np.pi * k * 0.19)) / k ** 0.95
        tau = 1.15 / (1 + 0.28 * k) * (220 / f0) ** 0.35
        s += zupf * (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.0009 * t + 1.1)) * np.exp(-t / tau)
    s += 0.12 * bums(2.2, 215, 105, 0.03) + 0.1 * knall(2.2, 0.003, 1500, 7000)
    return s * np.minimum(1, t / 0.0015) * 0.45


@merken
def bass(n):             # Kontrabass, mit dem Daumen
    t = zeit(1.5)
    f0 = note(n)
    s = sum(a * np.sin(2 * np.pi * f0 * k * t) * np.exp(-t / tau) for k, a, tau in [(1, 1, 0.6), (2, 0.55, 0.35), (3, 0.3, 0.2), (4, 0.16, 0.12), (5, 0.08, 0.07)])
    return s * np.minimum(1, t / 0.006) + 0.12 * knall(1.5, 0.006, 300, 2500)


@merken
def holzstab(n):
    return G.stab(note(n), 1.2, 0.35)


def ton(n, d, art):      # gehaltene Stimmen: Flöte, Horn, Streicher
    sek = d + 0.12
    t = zeit(sek)
    f0 = note(n)
    if art == "horn":
        return G.horn(n, sek, 1.0, 0.9)
    zit = np.clip((t - 0.18) * 4, 0, 1)
    if art == "floete":
        ph = 2 * np.pi * np.cumsum(f0 * (1 - 0.018 * np.exp(-t / 0.02)) * (1 + 0.0055 * zit * np.sin(2 * np.pi * 5.4 * t))) / SR
        s = np.sin(ph) + 0.28 * np.sin(2 * ph) + 0.1 * np.sin(3 * ph) + 0.04 * np.sin(4 * ph)
        s = s * (1 + 0.1 * zit * np.sin(2 * np.pi * 5.4 * t)) + 0.16 * filter_(rauschen(sek), band(f0 * 0.9, f0 * 3.5)) * (0.5 + 1.8 * np.exp(-t / 0.04))
        return s * np.minimum(1, t / 0.03) * np.minimum(1, (sek - t) / 0.08)
    s = np.zeros(len(t))  # Streicher: drei leicht verstimmte Pulte
    for v in (-0.0042, 0.0007, 0.0038):
        ph = 2 * np.pi * np.cumsum(f0 * (1 + v) * (1 + 0.003 * np.sin(2 * np.pi * (4.7 + 90 * v) * t))) / SR + 300 * v
        for k in range(1, 10):
            if f0 * k < 6000:
                s += np.sin(k * ph) / k ** 1.5
    return s * 0.4 * np.minimum(1, t / 0.14) * np.minimum(1, (sek - t) / 0.12)


class Pult:
    def __init__(self, sek):
        self.s = np.zeros((int(sek * SR), 2))

    def __call__(self, x, t, v, wo=0.0):
        i = int(t * SR)
        x = x[: len(self.s) - i]
        a = (wo + 1) * np.pi / 4
        self.s[i:i + len(x), 0] += x * v * np.cos(a)
        self.s[i:i + len(x), 1] += x * v * np.sin(a)


SCHLAG = {36: ("conga", 0.50, -0.15), 41: ("bongo", 0.34, 0.2), 38: ("slap", 0.30, 0.1), 42: ("rassel", 0.30, 0.5), 46: ("schelle", 0.35, 0.5), 76: ("holzblock", 0.30, -0.4), 49: ("becken", 0.55, 0.3), 45: ("bongo", 0.36, 0.25), 48: ("bongo", 0.32, 0.3)}


@merken
def trommel(name, i):
    n = G.K[name][1]
    return S.fertig(G.K[name][0](i % n), G.K[name][2])


def spielen(teile, bpm, nach=2.4, voll=(), ab=0):
    """teile: Nummern aus dem Ablauf des Lieds, hintereinander. ab: so viele Takte vom ersten weglassen. voll: Stellen, an denen Hörner und Streicher dazukommen"""
    st, _, ablauf = L.bauen(LIED)
    sch = 60.0 / bpm
    takt = 4
    ablauf = [(n, a + ab * takt, k - ab) if i == teile[0] else (n, a, k) for i, (n, a, k) in enumerate(ablauf)]
    lang = sum(ablauf[i][2] for i in teile) * takt * sch
    trocken, nass = Pult(lang + nach), Pult(lang + nach)
    t0 = 0.0
    schlagzahl = 0
    for nr, ti in enumerate(teile):
        name, a, takte = ablauf[ti]
        e = a + takte * takt
        gross = nr in voll
        refrain = name in "RE"
        for wer, noten in st.items():
            for t, n, d, v in noten:
                if not a - 1e-6 <= t < e - 1e-6:
                    continue
                z = t0 + (t - a) * sch + S.u(0, 0.006)
                v = v / 100.0
                ds = d * sch
                if wer == L.FRITZ:
                    x = gitarre(n)
                    k = min(len(x), int((ds + 0.25) * SR))
                    x = x[:k] * bogen(k, [(0, 1), (max(0.0, 1 - 0.09 * SR / k), 1), (1, 0)])
                    trocken(x, z, 0.25 * v, -0.45); nass(x, z, 0.08 * v, -0.2)
                elif wer == L.RONNY:
                    x = bass(n)
                    k = min(len(x), int((ds + 0.08) * SR))
                    trocken(x[:k] * bogen(k, [(0, 1), (max(0.0, 1 - 0.05 * SR / k), 1), (1, 0)]), z, 0.30 * v, 0.0)
                elif wer == L.FINE:
                    trocken(holzstab(n), z, 0.30 * v, 0.45); nass(holzstab(n), z, 0.12 * v, 0.45)
                elif wer == L.TROMMEL:
                    k, laut, wo = SCHLAG.get(n, ("bongo", 0.3, 0.0))
                    schlagzahl += 1
                    trocken(trommel(k, schlagzahl), z, laut * v * 2.4, wo); nass(trommel(k, schlagzahl), z, laut * v * 0.5, wo)
                elif wer == L.ROSI:     # die Melodie: Strophe Flöte und Holzstäbe, Refrain Horn mit Flöte oben
                    if refrain:
                        x = ton(n - 12 if n > 74 else n, ds * 0.92, "horn")
                        trocken(x, z, 0.24 * v, -0.1); nass(x, z, 0.16 * v, -0.1)
                        y = ton(n + 12, ds * 0.92, "floete")
                        trocken(y, z, 0.10 * v, 0.2); nass(y, z, 0.07 * v, 0.2)
                    else:
                        y = ton(n + 12 if n < 70 else n, ds * 0.94, "floete")
                        trocken(y, z, 0.17 * v, 0.1); nass(y, z, 0.11 * v, 0.1)
                        trocken(holzstab(n), z, 0.20 * v, 0.2)
                else:
                    y = ton(n, ds * 0.9, "floete")
                    trocken(y, z, 0.10 * v, 0.3); nass(y, z, 0.08 * v, 0.3)
        quelle = LIED[{"I": "R", "E": "R"}.get(name, name)][0].split()
        for b in range(takte):       # Akkorde liegen als Streicher darunter, sie gehen Ton für Ton weiter
            zb = t0 + b * takt * sch
            if name == "E":
                akk = [quelle[-2], "1", "1"][b]
            elif name == "I":
                akk = quelle[-takte:][b]
            else:
                akk = quelle[b]
            if name == "E" and b == 2:
                continue
            ak = L.akkord(akk.split("/")[0], LIED)
            dauer = takt * sch * (1.7 if name == "E" and b == 1 else 1.0)
            for x in ak[1][:3]:
                n = L.in_lage(ak[0] + x, 55, 66)
                y = ton(n, dauer - 0.06, "streicher")
                v = (0.075 if refrain else 0.045) * (1.35 if gross else 1.0)
                trocken(y, zb, v * 0.6, [-0.6, 0.0, 0.6][x % 3]); nass(y, zb, v, 0.0)
                if gross:
                    y = ton(n + 12, dauer - 0.06, "streicher")
                    nass(y, zb, v * 0.6, 0.3)
            if not (name == "E" and b >= 1):    # die Säge: vor, zurück. Ihr Strich ist die Rassel des Lieds
                for k in range(4):
                    zug = trommel("ritsch", b * 4 + k)
                    trocken(zug if k % 2 == 0 else zug[::-1], zb + k * sch, 0.10 if refrain else 0.075, -0.3 if k % 2 == 0 else 0.3)
        t0 += takte * takt * sch
    # Hall: breiter Wald, links und rechts verschieden
    out = trocken.s
    for c in (0, 1):
        n = int(1.5 * SR)
        t = np.arange(n) / SR
        ir = filter_(np.random.default_rng(50 + c).normal(size=n) * np.exp(-t / 0.33) * np.minimum(1, t / 0.02), band(250, 5200, 1))
        ir /= np.sqrt(np.sum(ir ** 2))
        m = 1 << (len(out) + n).bit_length()
        out[:, c] += 0.55 * np.fft.irfft(np.fft.rfft(nass.s[:, c], m) * np.fft.rfft(ir, m), m)[: len(out)]
    return out, lang


def fertig(s, ziel):
    """Lautheit und weicher Begrenzer (wie Band und Master im Spiel)"""
    s = s - s.mean(0)
    p = filter_(np.mean(s, 1) ** 2, lambda f: 1 / (1 + (f / 3.0) ** 2))
    g = np.minimum(1, (np.sqrt(np.maximum(p, 1e-9)) / 0.11) ** -0.35)          # sanfte Verdichtung über 0,3 Sekunden
    s = s * g[:, None]
    s = s * 10 ** ((ziel - 10 * np.log10(np.mean(s ** 2))) / 20)
    k = 0.6
    z = np.abs(s) > k
    s[z] = np.sign(s[z]) * (k + 0.29 * np.tanh((np.abs(s[z]) - k) / 0.29))
    return s


def main():
    _, _, ablauf = L.bauen(LIED)
    print([(i, a[0], a[2]) for i, a in enumerate(ablauf)])
    # I0 S1 R2 S3 R4 B5 R6 E7
    s, lang = spielen([3, 4, 5, 6], LIED["bpm"], voll=(1, 3))
    n = int(lang * SR)
    kreis = s[:n].copy()
    kreis[: len(s) - n] += s[n:]          # der Nachklang läuft in den Anfang: keine Naht
    stuecke = [("thema", fertig(kreis, -17.0), 1)]
    s, _ = spielen([0, 7], 126, voll=(0, 1), ab=2)
    stuecke.append(("thema_gross", ausklang(fertig(s, -16.5)), 2))
    s, _ = spielen([7], 132, voll=(0,))
    stuecke.append(("thema_kurz", ausklang(fertig(s, -17.0)), 2))
    for name, x, g in stuecke:
        ziel = os.path.join(G.OUT, "..", "klaenge", name + ".ogg")
        S.schreiben(ziel, x, g)
        if os.environ.get("WAV"):
            S.schreiben(os.path.join(os.environ["WAV"], name + ".wav"), x)
        print("%-12s %5.1f s  %4d KB  Effektivwert %.1f dB  Spitze %.2f  lauteste 0,2 s %.1f" % (name, len(x) / SR, os.path.getsize(ziel) // 1024, 10 * np.log10(np.mean(x ** 2)), np.max(np.abs(x)), S.laut_db(np.mean(x, 1))))


def ausklang(s):
    n = int(1.3 * SR)
    ende = np.nonzero(np.abs(s).max(1) > 0.004)[0][-1]
    s = s[:ende]
    s[-n:] *= (np.linspace(1, 0, n) ** 1.5)[:, None]
    return s


if __name__ == "__main__":
    main()
