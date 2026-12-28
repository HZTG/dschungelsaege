"""Update 187: misst einen Ordner voller Klänge. Aufruf: messen.py ORDNER
Lautheit (lauteste 0,2 s), Spitze, Dauer, Schwerpunkt des Klangbilds, wie viele Anteile (1 = nackter Ton, viel = Geräusch), ähnlichste Nachbarn."""
import glob, os, sys
import numpy as np
from synth import lesen, laut_db


def bild(s, sr):
    """Klangbild als 24 Bänder mal 12 Zeitstücke, dazu Schwerpunkt und Reinheit"""
    m = max(1024, len(s))
    sp = np.abs(np.fft.rfft(s * np.hanning(len(s)), m)) ** 2 + 1e-12
    f = np.fft.rfftfreq(m, 1 / sr)
    mitte = np.sum(f * sp) / np.sum(sp)
    top = np.sort(sp)[::-1]
    anteile = int(np.searchsorted(np.cumsum(top) / np.sum(top), 0.9)) * (sr / m) # Breite in Hz, die 90 Prozent der Kraft trägt
    kanten = np.geomspace(60, sr / 2, 25)
    st = []
    win = 512
    for i in range(0, max(1, len(s) - win), max(1, (len(s) - win) // 11 or 1)):
        q = np.abs(np.fft.rfft(s[i:i + win] * np.hanning(len(s[i:i + win])), 1024)) ** 2
        ff = np.fft.rfftfreq(1024, 1 / sr)
        st.append([np.sum(q[(ff >= a) & (ff < b)]) for a, b in zip(kanten, kanten[1:])])
    st = np.log10(np.array(st[:12] + [st[-1]] * max(0, 12 - len(st))) + 1e-9)
    return mitte, anteile, np.maximum(st, st.max() - 5)


def alle(ordner):
    out = {}
    for p in sorted(glob.glob(os.path.join(ordner, "*.wav"))):
        s, sr = lesen(p)
        if len(s) < 200:
            continue
        m, a, b = bild(s, sr)
        out[os.path.basename(p)[:-4]] = dict(laut=laut_db(s, sr), spitze=np.max(np.abs(s)), dauer=len(s) / sr, mitte=m, breite=a, bild=b)
    return out


def aehnlich(a, b):
    x, y = a["bild"] - a["bild"].mean(), b["bild"] - b["bild"].mean()
    r = np.sum(x * y) / np.sqrt(np.sum(x ** 2) * np.sum(y ** 2))
    d = min(a["dauer"], b["dauer"]) / max(a["dauer"], b["dauer"])
    return r * (0.5 + 0.5 * d)


def stimmlage(s, sr):
    """Grundton alle 10 ms (Selbstähnlichkeit 60 bis 600 Hz), 0 = stumm oder Hauch"""
    w, out = int(0.04 * sr), []
    for i in range(0, len(s) - w, int(0.01 * sr)):
        x = s[i:i + w] * np.hanning(w)
        r = np.fft.irfft(np.abs(np.fft.rfft(x, 4 * w)) ** 2)[:w] / (np.fft.irfft(np.abs(np.fft.rfft(np.hanning(w), 4 * w)) ** 2)[:w] + 1e-9)
        a, b = int(sr / 600), int(sr / 60)
        spitzen = [k for k in range(a + 1, b) if r[k] >= r[k - 1] and r[k] >= r[k + 1]]
        top = max([r[k] for k in spitzen], default=0)
        ok = np.std(x) > 0.08 * np.std(s) and top > 0.45 * r[0]
        out.append(sr / next(k for k in spitzen if r[k] > 0.88 * top) if ok else 0.0)
    return np.array(out)


def sprache(ordner):
    """Update 217: klingt es gesprochen? Spanne der Melodie, Stille zwischen Silben, Härte der Einsätze, Anteil über 1 kHz, Hebung am Ende"""
    for p in sorted(glob.glob(os.path.join(ordner, "*.wav"))):
        s, sr = lesen(p)
        f = stimmlage(s, sr)
        ton = 12 * np.log2(f[f > 0] / np.median(f[f > 0]))
        w = int(0.02 * sr)
        h = np.array([np.sqrt(np.mean(s[i:i + w] ** 2)) for i in range(0, len(s) - w, w // 2)])
        still = np.mean(h < 0.02 * h.max())
        hart = np.max(np.diff(h)) / h.max()
        sp = np.abs(np.fft.rfft(s)) ** 2
        ff = np.fft.rfftfreq(len(s), 1 / sr)
        hell = 10 * np.log10(sp[ff > 1000].sum() / sp[ff <= 1000].sum())
        print("%-18s %5.2f s  Ton %4d Hz  Spanne %4.1f Halbtöne  Ende %+5.1f  Stille %2d %%  Einsatz %.2f  über 1 kHz %5.1f dB" % (
            os.path.basename(p)[:-4], len(s) / sr, np.median(f[f > 0]), np.percentile(ton, 95) - np.percentile(ton, 5), np.mean(ton[-6:]) - np.mean(ton[-24:-14]), 100 * still, hart, hell))


if __name__ == "__main__" and sys.argv[1] == "sprache":
    sprache(sys.argv[2])
elif __name__ == "__main__":
    d = alle(sys.argv[1])
    for a in d:  # Varianten müssen sich hören lassen: gleiche Zahlen = derselbe Klang
        for b in d:
            if a < b and a.rsplit("_", 1)[0] == b.rsplit("_", 1)[0] and aehnlich(d[a], d[b]) > 0.995:
                print("GLEICH", a, b)
    for k, v in d.items():
        n = sorted(((aehnlich(v, w), q) for q, w in d.items() if q != k and q.rstrip("0123456789_") != k.rstrip("0123456789_")), reverse=True)[:1]
        print("%-16s laut %6.1f  spitze %.2f  %5.2f s  Mitte %5d Hz  Breite %6.0f Hz  wie %s %.2f%s" % (
            k, v["laut"], v["spitze"], v["dauer"], v["mitte"], v["breite"], n[0][1] if n else "", n[0][0] if n else 0, "  UEBERSTEUERT" if v["spitze"] > 0.99 else ""))
