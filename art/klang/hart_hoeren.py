"""Runde 216: Hörproben und Messung der harten Lieder. Mischt sie so zusammen wie bandhart.gd im Spiel (gleiche Töne, gleiche Lautstärken).
Aufruf: python art/klang/hart_hoeren.py ORDNER [Teil vom Titel]"""
import os, sys, subprocess
import numpy as np
import synth as S, lieder as L, hart_lieder as H, hart216 as K

SR = S.SR
DB = {"o": -2.0, "m": -1.0, "l": -1.0, "b": -9.5, "kick": -13.0, "snare": -7.5, "tom": -11.5, "hut": -10.0, "hutauf": -11.0, "krach": -7.0, "bell": -11.0}   # wie bandhart.DB
TROMMEL = {36: ("kick", 1.0, "kick"), 38: ("snare", 1.0, "snare"), 41: ("tom1", 1.0, "tom"), 45: ("tom2", 0.8, "tom"), 48: ("tom2", 1.1, "tom"), 42: ("hut", 1.0, "hut"), 46: ("hutauf", 1.0, "hutauf"), 51: ("hut", 0.62, "bell"), 49: ("krach", 1.0, "krach")}


def lies(p):
    r = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", p, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True).stdout
    return np.frombuffer(r, "<f4").astype(float)


KLANG = {n: lies(os.path.join(K.OUT, n + "_0.ogg"))[int(K.STILLE * SR):] for n in K.KL}
MARIMBA = lies(os.path.join(K.OUT, "marimba_0.ogg"))


def hoch(s, f):
    return np.interp(np.arange(0, len(s) - 1, f), np.arange(len(s)), s)


def rosi(m, sek):
    f = K.hz(m); t = np.arange(int((sek + .07) * SR)) / SR
    ober = [np.exp(-((f * k - 800) / 330) ** 2) + .55 * np.exp(-((f * k - 1200) / 350) ** 2) + .18 * np.exp(-((f * k - 2800) / 500) ** 2) + .35 / k for k in range(1, 13) if f * k < 9500]
    ph = 2 * np.pi * (f * t + f * .0018 * np.clip((t - .15) / .25, 0, 1) * np.sin(2 * np.pi * 5 * t))
    s = sum(o * np.sin(ph * (k + 1)) for k, o in enumerate(ober)) * .3 / np.sqrt(sum(o * o for o in ober))
    return s * np.minimum(1, t / .012) * (.45 + .55 * np.minimum(1, t / .07)) * np.clip((sek + .07 - t) / .07, 0, 1)


def zupf(m):                      # wie jukebox._make, weich
    f = K.hz(m); t = np.arange(int(1.2 * SR)) / SR
    return .55 * sum(np.sin(2 * np.pi * f * k * t) * abs(np.sin(np.pi * k * .18)) / k ** 1.4 * np.exp(-t * f * k ** .6 / 380) for k in range(1, 12))


def nah(n, liste): return min(liste, key=lambda x: abs(x - n))
def v_db(v): return max(-14.0, min(2.0, 20 * np.log10(v / 96) * .8))


def mischen(l):
    st, lang, ablauf = H.bauen(l, L)
    beat = 60 / l["bpm"]
    spur = {k: np.zeros(int((lang * beat + 3) * SR)) for k in ("gitarre", "bass", "trommel", "rosi", "floete", "marimba")}

    def rein(k, s, t, db, dauer=None, aus=.05):
        if dauer is not None:
            n = min(len(s), int((dauer + aus) * SR)); s = s[:n].copy()
            a = min(n, int(aus * SR)); s[-a:] *= np.linspace(1, 0, a)
        S.dazu(spur[k], s, t, 10 ** (db / 20))
    for t, n, d, v in st[H.HART_GITARRE]:
        if v == 100: s = nah(n, K.SOLO); rein("gitarre", hoch(KLANG["hart_l%d" % s], 2 ** ((n - s) / 12)), t * beat, DB["l"], d * beat)
        elif v == 72: rein("gitarre", zupf(L.in_lage(n, 40, 79)), t * beat, -12, d * beat + .18)
        else:
            n = L.in_lage(n, 36, 47); s = nah(n, K.GRIFF); a = "o" if v == 84 else "m"
            rein("gitarre", hoch(KLANG["hart_%s%d" % (a, s)], 2 ** ((n - s) / 12)), t * beat, DB[a], d * beat)
    for t, n, d, v in st[L.RONNY]:
        s = nah(n, K.BASS); rein("bass", hoch(KLANG["hart_b%d" % s], 2 ** ((n - s) / 12)), t * beat, DB["b"] + v_db(v), d * beat)
    for t, n, d, v in st[L.TROMMEL]:
        name, f, art = TROMMEL[n]; rein("trommel", hoch(KLANG["hart_" + name], f), t * beat, DB[art] + v_db(v))
    ges = [n for _, n, _, _ in st[L.ROSI]]; um = 12 * round((68 - sum(ges) / len(ges)) / 12)
    for t, n, d, v in st[L.ROSI]: rein("rosi", rosi(L.in_lage(n + um, 57, 81), d * beat * .9), t * beat, v_db(v) - 3)
    for k in (L.TIKI, L.TIKI2):
        for t, n, d, v in st[k]:
            n = L.in_lage(n, 62, 93); n = L.in_lage(n, 57, 82); s = nah(n, K.SOLO); rein("floete", hoch(KLANG["hart_l%d" % s], 2 ** ((n - s) / 12)), t * beat, DB["l"] - 5 + v_db(v), d * beat * .9)
    for t, n, d, v in st[L.FINE]: rein("marimba", hoch(MARIMBA, 2 ** ((L.in_lage(n, 55, 91) - 72) / 12)), t * beat, v_db(v) - 6)
    ba = [n for _, n, _, _ in st[L.RONNY]]
    return spur, ablauf, beat, sum(ba) / len(ba)


def bus(x):
    """Kompressor und Begrenzer wie jukebox.band_bus: ab -14 dB 3:1, Decke -1 dB"""
    n = 256; p = np.array([np.max(np.abs(x[i:i + n])) + 1e-9 for i in range(0, len(x), n)])
    h = np.zeros(len(p)); e = 0
    for i, v in enumerate(p):
        e = v if v > e else e * np.exp(-n / SR / .18) + v * (1 - np.exp(-n / SR / .18)); h[i] = e
    d = 20 * np.log10(h); g = np.where(d > -14, (d + 14) * (1 / 3 - 1), 0)
    y = x * np.interp(np.arange(len(x)), np.arange(len(p)) * n, 10 ** (g / 20))
    return y, float(np.mean(np.abs(y) > 10 ** (-1 / 20)))


def anteil(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / SR); a = np.abs(np.fft.rfft(x)) ** 2
    return 10 * np.log10(np.sum(a[(f >= lo) & (f < hi)]) / np.sum(a) + 1e-12)


if __name__ == "__main__":
    for i, l in enumerate(H.HART):
        if len(sys.argv) > 2 and sys.argv[2] not in l["t"]: continue
        spur, ablauf, beat, bmitte = mischen(l)
        x = sum(spur.values()); y, drueber = bus(x)
        rms = lambda s: 20 * np.log10(np.sqrt(np.mean(s ** 2)) + 1e-9)
        print("\n%s: %.0f s, Bass im Mittel %.1f (über 32 heißt: bleibt tief), Spitze vor dem Bus %.1f dB, über der Decke %.3f %%" % (l["t"], len(x) / SR, bmitte, 20 * np.log10(np.max(np.abs(x))), drueber * 100))
        print("  Spuren RMS", {k: round(rms(s), 1) for k, s in spur.items()}, "zusammen", round(rms(y), 1))
        for name, t0, n in ablauf:
            z = y[int(t0 * beat * SR):int((t0 + n * 4) * beat * SR)]
            print("  %s ab %5.1f s  %6.1f dB   tief<120 %5.1f  Matsch 200-500 %5.1f  Mitte 500-2k %5.1f  Biss 2-5k %5.1f  Luft>5k %5.1f" % (name, t0 * beat, rms(z), anteil(z, 20, 120), anteil(z, 200, 500), anteil(z, 500, 2000), anteil(z, 2000, 5000), anteil(z, 5000, 16000)))
        if len(sys.argv) > 1 and sys.argv[1] != "-":
            w = os.path.join(sys.argv[1], "band_hoerprobe_%d_%s.mp3" % (i + 1, "".join(c if c.isalnum() else "_" for c in l["t"].lower())))
            S.schreiben("/tmp/hart_probe.wav", np.clip(y / max(1, np.max(np.abs(y)) / .97), -1, 1))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/hart_probe.wav.wav" if os.path.exists("/tmp/hart_probe.wav.wav") else "/tmp/hart_probe.wav", "-b:a", "128k", w], check=True)
            os.remove("/tmp/hart_probe.wav")
