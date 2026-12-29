"""Update 187: Bausteine für alle eigenen Klänge. Nur numpy, nichts aufgenommen, nichts geladen."""
import os, subprocess, wave, zlib
import numpy as np

SR = 32000
RNG = np.random.default_rng(187)


def saat(name):
    """gleicher Name = gleicher Klang, auch wenn sich anderes ändert"""
    global RNG
    RNG = np.random.default_rng(zlib.crc32(name.encode()))
    return RNG


def zeit(sek):
    return np.arange(int(sek * SR)) / SR


def leer(sek):
    return np.zeros(int(sek * SR))


def dazu(s, x, t0=0.0, v=1.0):
    i = int(round(t0 * SR))
    if i < len(s) and len(x):
        x = x[: len(s) - i]
        s[i:i + len(x)] += x * v
    return s


def u(a, b):
    return RNG.uniform(a, b)


def moden(sek, liste, an=0.0008, streu=0.012):
    """schwingender Körper: [(Hz, Abklingzeit s, Stärke)]"""
    t = zeit(sek)
    s = np.zeros(len(t))
    for f, tau, amp in liste:
        f *= u(1 - streu, 1 + streu)
        if f < SR * 0.47:
            s += amp * np.sin(2 * np.pi * f * t + u(0, 0.6)) * np.exp(-t / tau)
    return s * np.minimum(1, t / an)


def filter_(s, kurve):
    """beliebiger Frequenzgang: kurve(Hz) -> Verstärkung"""
    n = len(s)
    m = 1 << (2 * n - 1).bit_length() if n < 200000 else n
    f = np.fft.rfftfreq(m, 1 / SR)
    return np.fft.irfft(np.fft.rfft(s, m) * kurve(f), m)[:n]


def band(lo, hi, steil=2):
    def k(f):
        g = np.ones(len(f))
        if lo:
            g *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** (2 * steil))
        if hi:
            g *= 1 / np.sqrt(1 + (f / hi) ** (2 * steil))
        return g
    return k


def rauschen(sek, lo=0, hi=0, steil=2):
    x = filter_(RNG.normal(size=int(sek * SR)), band(lo, hi, steil))
    return x / (np.std(x) + 1e-9) * 0.3


def weich(sek, hz):
    """langsam wandernder Zufall -1..1 (Wind, Wackeln)"""
    n = int(sek * SR)
    k = max(4, int(sek * hz) + 3)
    return np.interp(np.arange(n), np.linspace(0, n, k), RNG.uniform(-1, 1, k))


def bogen(n, punkte):
    """Hüllkurve: [(Anteil 0..1, Wert)]"""
    return np.interp(np.linspace(0, 1, n), [p[0] for p in punkte], [p[1] for p in punkte])


def knall(sek, tau, lo=0, hi=0):
    t = zeit(sek)
    return rauschen(sek, lo, hi) * np.exp(-t / tau) * np.minimum(1, t / 0.0006)


def bums(sek, f0, f1, tau, fall=None):
    """tiefer Schlag, dessen Ton absackt"""
    t = zeit(sek)
    f = f1 + (f0 - f1) * np.exp(-t / (fall or tau * 0.5))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau) * np.minimum(1, t / 0.0015)


def koerner(sek, anzahl, bau, dichte=lambda x: x):
    """viele kleine Ereignisse: bau(i) -> Klang, dichte biegt die Verteilung"""
    s = leer(sek)
    for i in range(anzahl):
        x = bau(i)
        dazu(s, x, dichte(u(0, 1)) * max(0.0, sek - len(x) / SR), u(0.3, 1.0))
    return s


def blase(f, sek=0.09, steig=3.0):
    """eine Luftblase im Wasser: kurzer Ton, der nach oben kippt"""
    t = zeit(sek)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + steig * t)) / SR) * np.exp(-t / (sek * 0.22)) * np.minimum(1, t / 0.002)


def stimme(sek, tonhoehe, mund, laut, rauh=0.0, hauch=0.03, ober=40, neigung=1.0):
    """Kehle und Mund. tonhoehe: [(Anteil, Hz)], mund: [(Anteil, F1, F2, F3)], laut: [(Anteil, 0..1)]"""
    n = int(sek * SR)
    f = bogen(n, tonhoehe) * (1 + 0.012 * weich(sek, 9) + rauh * 0.5 * weich(sek, 60))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.linspace(0, 1, n)
    fs = [np.interp(x, [m[0] for m in mund], [m[k] for m in mund]) for k in (1, 2, 3)]
    breit = (90, 130, 200)
    s = np.zeros(n)

    def raum(h):
        return sum(g / (1 + ((h - c) / (b * (1 + c / 2500))) ** 2) for c, b, g in zip(fs, breit, (1.0, 0.7, 0.35))) + 0.015
    for k in range(1, ober + 1):
        h = f * k
        if h.min() > SR * 0.45:
            break
        s += np.sin(k * ph + u(0, 6.28)) * raum(h) / k ** neigung * (h < SR * 0.46)
    s /= np.max(np.abs(s)) + 1e-9
    if rauh:
        s *= 1 + rauh * weich(sek, 90)
    luft = rauschen(sek, 500, 5000)
    return (s + hauch * luft * 3) * bogen(n, laut)


def note(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def horn(n, sek, v=1.0, weichheit=1.0):
    """Holzhorn wie bei den Waldarbeitern: wird beim Anblasen heller"""
    t = zeit(sek)
    f = note(n) * (1 - 0.02 * np.exp(-t / 0.03)) * (1 + 0.004 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.25) * 4, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    kraft = np.minimum(1, t / 0.05) * np.minimum(1, (sek - t) / 0.09)
    s = np.zeros(len(t))
    for k in range(1, 12):
        if note(n) * k < SR * 0.45:
            s += np.sin(k * ph) * kraft ** (0.6 + 0.35 * k) * np.exp(-0.36 * weichheit * (k - 1))
    return (s + 0.02 * rauschen(sek, 800, 4000) * kraft) * v


def raum(s, sek=0.35, anteil=0.12, hell=5000):
    """kleiner Hall aus Holz und Laub, kein Badezimmer"""
    n = int(sek * SR)
    t = np.arange(n) / SR
    zust = RNG.bit_generator.state
    ir = filter_(np.random.default_rng(5).normal(size=n) * np.exp(-t / (sek * 0.22)), band(200, hell, 1))
    RNG.bit_generator.state = zust
    ir[: int(0.006 * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2))
    m = 1 << (len(s) + n).bit_length()
    nass = np.fft.irfft(np.fft.rfft(s, m) * np.fft.rfft(ir, m), m)[: len(s) + n]
    out = np.concatenate([s, np.zeros(n)])
    return out + nass * anteil


def schleife(s, blend=0.4):
    """Ende in den Anfang blenden: läuft ohne Naht im Kreis"""
    n = int(blend * SR)
    k = np.sqrt(np.linspace(0, 1, n))
    out = s[:-n].copy()
    out[:n] = s[:n] * k + s[-n:] * k[::-1]
    return out


# ---------------------------------------------------------------- Messen

def laut_db(s, sr=SR):
    """Lautheit der lautesten 0,2 Sekunden, grob wie das Ohr gewichtet (tiefe Töne zählen weniger)"""
    n = len(s)
    m = 1 << (n + 1024).bit_length()
    f = np.fft.rfftfreq(m, 1 / sr)
    f2 = np.maximum(f, 1.0) ** 2
    a = 12194.0 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194.0 ** 2)) * 1.2589
    x = np.fft.irfft(np.fft.rfft(s, m) * np.sqrt(a), m)[:n]     # Wurzel: Mitte zwischen A-Gewichtung und nichts
    w = int(0.2 * sr)
    e = np.cumsum(np.concatenate([[0], x ** 2]))
    if n <= w:
        return 10 * np.log10(e[-1] / w + 1e-12)
    return 10 * np.log10(np.max(e[w:] - e[:-w]) / w + 1e-12)


def fertig(s, ziel, aus=0.02, spitze=0.89):
    """auf Lautheit bringen, Spitzen weich runden statt abschneiden, sauber enden"""
    s = s - np.mean(s)
    ende = np.nonzero(np.abs(s) > np.max(np.abs(s)) * 0.0012)[0][-1] + 1 if aus else len(s)
    s = s[:ende]
    s = s * 10 ** ((ziel - laut_db(s)) / 20)
    p = np.max(np.abs(s))
    if p > spitze * 0.8:       # nur was über 80 Prozent liegt, wird rund
        k = spitze * 0.8
        z = np.abs(s) > k
        s[z] = np.sign(s[z]) * (k + (spitze - k) * np.tanh((np.abs(s[z]) - k) / (spitze - k)))
    if aus:
        n = min(len(s) // 2, int(aus * SR))
        s[-n:] *= np.linspace(1, 0, n) ** 1.5
        s[:16] *= np.linspace(0, 1, 16)
    return s


def schreiben(pfad, s, guete=4, rate=0):
    """s: mono oder (n, 2). rate: kleinere Abtastrate für die Datei, spart Platz"""
    kan = 1 if s.ndim == 1 else 2
    tmp = pfad + ".wav"
    with wave.open(tmp, "wb") as w:
        w.setnchannels(kan); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(s, -1, 1) * 32700).astype("<i2").tobytes())
    if pfad.endswith(".ogg"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", *(["-ar", str(rate)] if rate else []), "-c:a", "libvorbis", "-q:a", str(guete), pfad], check=True)
        os.remove(tmp)
    else:
        os.replace(tmp, pfad)


def lesen(pfad):
    with wave.open(pfad, "rb") as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
        if w.getnchannels() == 2:
            x = x.reshape(-1, 2).mean(1)
        return x, w.getframerate()
