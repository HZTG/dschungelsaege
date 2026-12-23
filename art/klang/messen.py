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


if __name__ == "__main__":
    d = alle(sys.argv[1])
    for a in d:  # Varianten müssen sich hören lassen: gleiche Zahlen = derselbe Klang
        for b in d:
            if a < b and a.rsplit("_", 1)[0] == b.rsplit("_", 1)[0] and aehnlich(d[a], d[b]) > 0.995:
                print("GLEICH", a, b)
    for k, v in d.items():
        n = sorted(((aehnlich(v, w), q) for q, w in d.items() if q != k and q.rstrip("0123456789_") != k.rstrip("0123456789_")), reverse=True)[:1]
        print("%-16s laut %6.1f  spitze %.2f  %5.2f s  Mitte %5d Hz  Breite %6.0f Hz  wie %s %.2f%s" % (
            k, v["laut"], v["spitze"], v["dauer"], v["mitte"], v["breite"], n[0][1] if n else "", n[0][0] if n else 0, "  UEBERSTEUERT" if v["spitze"] > 0.99 else ""))
