"""Runde 216: Klang für die harten Lieder der Band (bandhart.gd). Einzelne Töne, daraus setzt das Spiel die Lieder zusammen.
Verzerrte Gitarre (offener Griff, abgedämpft, einzelne Solo-Töne), dröhnender Bass, hartes Schlagzeug. Alles gerechnet, nichts aufgenommen.
Aufruf: python art/klang/hart216.py            -> klaenge/hart_*.ogg   (danach oggklein, siehe dort)
Jede Datei fängt mit STILLE Sekunden Ruhe an: so weit im Voraus startet das Spiel den Ton und trifft den Schlag auf die Millisekunde."""
import os, sys
import numpy as np
import synth as S
from synth import SR, filter_, band, bogen

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "klaenge")
STILLE = 0.06
UE = 4                              # Verzerren bei vierfacher Rate, sonst spiegeln sich Obertöne und es wird Matsch
GRIFF = [36, 40, 44, 48, 52]        # Grundtöne der Griffe, dazwischen stimmt das Spiel um höchstens zwei Halbtöne
SOLO = [57, 61, 65, 69, 73, 77, 81]
BASS = [28, 32, 36, 40, 44, 48, 52]


def hz(m): return 440.0 * 2 ** ((m - 69) / 12)


def saite(f, sek, tau, hell=1.0, stelle=0.17, daempf=0.0, vib=None):
    """gezupfte Saite aus Obertönen, bei UE-facher Rate. hohe Obertöne klingen schneller ab"""
    n = int(sek * SR * UE); t = np.arange(n) / (SR * UE)
    ph = 2 * np.pi * (np.cumsum(f * (vib if vib is not None else np.ones(n))) / (SR * UE))
    s = np.zeros(n)
    for k in range(1, int(min(70, 9000 / f)) + 1):
        a = abs(np.sin(np.pi * k * stelle)) / k ** (1.05 / hell)
        tk = tau / (1 + 0.10 * k + daempf * k * k)
        s += a * np.sin(ph * k * np.sqrt(1 + 0.00006 * k * k) + S.u(0, 6.28)) * np.exp(-t / tk)
    return s


def f_ue(s, kurve):                 # filter_ bei der hohen Rate
    m = 1 << (len(s) + 4096).bit_length()
    f = np.fft.rfftfreq(m, 1 / (SR * UE))
    return np.fft.irfft(np.fft.rfft(s, m) * kurve(f), m)[:len(s)]


def runter(s):
    return f_ue(s, lambda f: 1 / np.sqrt(1 + (f / (SR * 0.42)) ** 24))[::UE]


def glocke(f, m, breit, db):
    return 10 ** (db / 20 * np.exp(-(np.log2(np.maximum(f, 1) / m) / breit) ** 2))


def box(f):
    """Lautsprecher-Kiste: unten straff, Bauch bei 120, Kerbe bei 420 gegen Matsch, Biss bei 2,4 kHz, oben zu"""
    g = band(75, 0, 2)(f) / np.sqrt(1 + (f / 4700) ** 8)
    return g * glocke(f, 125, 0.6, 3.5) * glocke(f, 420, 0.8, -5) * glocke(f, 2400, 0.7, 5) * glocke(f, 850, 0.6, 1.5)


def amp(s, gain, schief=0.18, straff=130):
    s = s / (np.max(np.abs(s)) + 1e-9)
    s = f_ue(s, lambda f: band(straff, 0, 1)(f) * glocke(f, 900, 1.4, 5) / np.sqrt(1 + (f / 7000) ** 4))   # vor der Röhre: Tiefen raus, Mitte rein
    x = np.tanh(gain * s + schief) - np.tanh(schief)
    x = f_ue(x, lambda f: band(60, 0, 1)(f) / np.sqrt(1 + (f / 9000) ** 4))
    x = np.tanh(1.8 * x)
    return filter_(runter(x), box)


def anschlag(sek, hoehe=2600, v=1.0):
    n = int(sek * SR * UE); t = np.arange(n) / (SR * UE)
    r = f_ue(S.RNG.normal(size=n), lambda f: glocke(f, hoehe, 0.8, 0) * 0 + np.exp(-(np.log2(np.maximum(f, 1) / hoehe) / 0.8) ** 2))
    return v * r / (np.std(r) + 1e-9) * np.exp(-t / 0.004)


def ausklang(s, sek=0.12):
    n = int(sek * SR); s[-n:] *= np.linspace(1, 0, n) ** 1.5
    return s


def griff(m):
    """Grundton, Quinte, Oktave. Zwei Gitarren, ganz leicht verstimmt und versetzt: breit statt dünn"""
    out = 0
    for z, (c, dt) in enumerate(((0.9985, 0), (1.0015, 0.007))):
        s = sum(v * saite(hz(m + i) * c * S.u(0.9995, 1.0005), 1.9, 1.5, 1.15) for i, v in ((0, 1), (7, 0.8), (12, 0.6)))
        s = s / np.max(np.abs(s)) + anschlag(1.9, v=0.10)
        x = amp(s, 13)
        out = out + np.roll(x, int(dt * SR)) * (1 if z == 0 else 0.9)
    t = np.arange(len(out)) / SR
    return ausklang(out * np.exp(-t / 1.7), 0.3)


def stumm(m):
    """Handballen auf der Saite: kurz, tief, mit Druck"""
    s = sum(v * saite(hz(m + i) * S.u(0.999, 1.001), 0.32, 0.085, 1.3, 0.12, 0.004) for i, v in ((0, 1), (7, 0.55)))
    s = s / np.max(np.abs(s)) + anschlag(0.32, 2200, 0.16)
    x = amp(s, 9, straff=90)
    x = x + 0.5 * filter_(x, lambda f: np.exp(-(np.log2(np.maximum(f, 1) / 110) / 0.5) ** 2))
    t = np.arange(len(x)) / SR
    return ausklang(x * np.exp(-t / 0.10), 0.05)


def solo(m):
    """ein Ton, singt lang, wackelt nach einer Viertelsekunde"""
    n = int(1.9 * SR * UE); t = np.arange(n) / (SR * UE)
    vib = 1 + 0.0065 * np.clip((t - 0.22) / 0.3, 0, 1) * np.sin(2 * np.pi * 5.6 * t)
    s = saite(hz(m), 1.9, 2.6, 1.0, 0.24, vib=vib)
    s = s / np.max(np.abs(s)) + anschlag(1.9, 2800, 0.12)
    x = amp(s, 10, 0.25, 200)
    x = filter_(x, lambda f: glocke(f, 1300, 0.8, 3) / np.sqrt(1 + (f / 4200) ** 4))
    e = np.zeros(int(0.28 * SR) + len(x)); e[:len(x)] = x
    for k in (1, 2): i = int(0.14 * k * SR); e[i:i + len(x)] += x * 0.16 / k
    return ausklang(e[:len(x)], 0.35)


def bass(m):
    """unten rund, oben knurrend. Die Obertöne hört man auch am kleinen Handy-Lautsprecher"""
    f = hz(m)
    s = saite(f, 1.8, 1.7, 1.1, 0.14); s = s / np.max(np.abs(s))
    tief = runter(f_ue(s, lambda q: 1 / np.sqrt(1 + (q / 190) ** 6)))
    tief /= np.max(np.abs(tief))
    knurr = f_ue(s + anschlag(1.8, 2300, 0.14), lambda q: band(180, 0, 1)(q))
    knurr = runter(np.tanh(9 * knurr / np.max(np.abs(knurr)) + 0.3))
    knurr = filter_(knurr, lambda q: band(240, 0, 1)(q) * glocke(q, 800, 0.9, 5) * glocke(q, 2300, 0.6, 3) / np.sqrt(1 + (q / 3600) ** 6))
    knurr /= np.max(np.abs(knurr))
    t = np.arange(len(tief)) / SR
    return ausklang(np.tanh(1.15 * (0.75 * tief + 0.42 * knurr * (0.55 + 0.45 * np.exp(-t / 0.5)))) * np.exp(-t / 1.9), 0.25)


def kick():
    s = S.bums(0.42, 175, 50, 0.13, 0.022)
    S.dazu(s, S.knall(0.03, 0.004, 1800, 6500), 0, 1.3); S.dazu(s, S.bums(0.05, 900, 300, 0.008), 0, 0.5)
    return np.tanh(1.8 * filter_(s, lambda f: glocke(f, 330, 0.8, -7) * glocke(f, 62, 0.5, 3)))


def snare():
    s = S.bums(0.4, 290, 195, 0.075, 0.02) * 0.9
    S.dazu(s, S.moden(0.3, [(333, 0.05, .5), (512, 0.035, .35), (720, 0.02, .25)]))
    S.dazu(s, S.knall(0.35, 0.085, 1500, 8500), 0.001, 1.5); S.dazu(s, S.knall(0.02, 0.003, 2500, 9000), 0, 1.8)
    return S.raum(np.tanh(1.6 * s), 0.35, 0.30, 7000)


def tom(f):
    s = S.bums(0.6, f * 1.6, f, 0.19, 0.035)
    S.dazu(s, S.moden(0.4, [(f * 1.59, 0.08, .35), (f * 2.14, 0.05, .2)])); S.dazu(s, S.knall(0.03, 0.004, 1200, 6000), 0, 0.9)
    return S.raum(np.tanh(1.5 * s), 0.3, 0.16)


def blech(sek, tau, lo, hi, n=40, an=0.0):
    t = S.zeit(sek)
    s = sum(S.u(.3, 1) * np.sin(2 * np.pi * S.u(lo, hi) * t + S.u(0, 6)) * np.exp(-t / (tau * S.u(.5, 1.3))) for _ in range(n)) / n ** .5
    s = s + S.rauschen(sek, lo, 0) * np.exp(-t / tau) * 2.2
    return s * np.minimum(1, (t + 0.0005) / (an + 0.0005))


KL = {}
def neu(name, bau, laut, guete): KL[name] = (bau, laut, guete)
for m_ in GRIFF: neu("hart_o%d" % m_, lambda m=m_: griff(m), -15, 0); neu("hart_m%d" % m_, lambda m=m_: stumm(m), -14.5, 1)
for m_ in SOLO: neu("hart_l%d" % m_, lambda m=m_: solo(m), -15, 0)
for m_ in BASS: neu("hart_b%d" % m_, lambda m=m_: bass(m), -14, 0)
neu("hart_kick", kick, -13, 2); neu("hart_snare", snare, -12, 1)
neu("hart_tom1", lambda: tom(88), -13, 1); neu("hart_tom2", lambda: tom(150), -13, 1)
neu("hart_hut", lambda: blech(0.12, 0.022, 5200, 11500), -18, 1); neu("hart_hutauf", lambda: blech(0.5, 0.16, 4600, 11500), -17, 0)
neu("hart_krach", lambda: blech(1.7, 0.42, 2400, 11000, 60, 0.002), -14, -1)


def bauen(name):
    bau, laut, _ = KL[name]
    S.saat(name)
    s = bau()
    return S.fertig(s, laut, 0.0)


if __name__ == "__main__":
    sum_ = 0
    for name, (_, _, guete) in KL.items():
        if sys.argv[1:] and name not in sys.argv[1:]: continue
        p = os.path.join(OUT, name + "_0.ogg")
        S.schreiben(p, np.concatenate([np.zeros(int(STILLE * SR)), bauen(name)]), guete)
        sum_ += os.path.getsize(p)
    print(len(KL), "Töne", sum_ // 1024, "KB")
