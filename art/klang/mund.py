"""Runde 214 (Adrian: "Zu sehr nach Roboter"): ein ganzer Mund zum Rechnen, für Leute, Affen und den Waschbären.
Statt Töne zu filtern läuft die Luft hier wirklich durch einen Schlauch aus 44 Ringen (Hals, Zunge, Lippen) und einen zweiten (Nase).
Stimmlippen pressen Luft hinein, Zunge und Lippen verengen den Schlauch: daraus entstehen Vokale, Zischen, Platzen und Nasale von selbst.
Bauart: Kelly-Lochbaum-Rohr mit LF-Stimmquelle (Lehrbuch). Nur numpy, keine Aufnahmen. Alle Sätze einer Liste werden zusammen gerechnet."""
import numpy as np

SR = 32000
UNTER = 3                # innere Schritte je Abtastwert: 96 000 je Sekunde, ein Ring ist 3,6 mm lang
N, NASE, AB = 44, 28, 17  # Ringe im Mund, in der Nase, Abzweig zur Nase
TAKT = 0.001             # Mundstellung jede Millisekunde


def ringe(zi, zd, lippe, enge_i, enge_d, zu):
    """Durchmesser aller Ringe (cm), Zeit mal Ring. zi, zd: Zungenrücken; lippe: Öffnung vorn; enge: Zungenspitze oder -wurzel; zu: Lippen für m, b, f"""
    i = np.arange(N)[None, :]
    zi, zd, lippe, enge_i, enge_d, zu = (np.asarray(x, float)[:, None] for x in (zi, zd, lippe, enge_i, enge_d, zu))
    d = np.where(i < 6.5, 0.6, np.where(i < 12, 1.1, 1.5)) * np.ones((len(zi), 1))
    k = (1.5 - (2 + (zd - 2) / 1.5) + 1.7) * np.cos(1.1 * np.pi * (zi - i) / 22.0)
    k = k * np.where((i == 10) | (i == 38), 0.8, 1.0)
    d = np.where((i >= 10) & (i < 39), 1.5 - k, d)
    d = np.where(i >= 39, np.minimum(d, lippe), d)
    breit = np.interp(enge_i, [25, 32], [9.0, 5.0])
    for ort, eng, w in ((enge_i, enge_d, breit), (np.full_like(enge_i, 41.0), zu, np.full_like(enge_i, 3.0))):
        p = np.abs(i - ort) - 0.5
        s = np.where(p <= 0, 0.0, np.where(p > w, 1.0, 0.5 * (1 - np.cos(np.pi * np.clip(p / w, 0, 1)))))
        d = np.where(eng < d, eng + (d - eng) * s, d)
    return np.maximum(d, 0.03)


def _reflex(a, b):
    return (a - b) / np.maximum(a + b, 1e-6)


def lippen(phase, rd):
    """LF-Modell: Strömung an den Stimmlippen. phase 0..1, rd 0.5 (gepresst) .. 2.7 (behaucht)"""
    ra, rk = -0.01 + 0.048 * rd, 0.224 + 0.118 * rd
    rg = (rk / 4) * (0.5 + 1.2 * rk) / (0.11 * rd - ra * (0.5 + 1.2 * rk))
    tp = 1 / (2 * rg)
    te = tp + tp * rk
    e = 1 / ra
    sh = np.exp(-e * (1 - te))
    dl = 1 - sh
    unten = -(te - tp) / 2 + ((1 / e) * (sh - 1) + (1 - te) * sh) / dl
    om = np.pi / tp
    s = np.sin(om * te)
    al = np.log(np.maximum(np.pi * s * unten / (tp * 2), 1e-9)) / (tp / 2 - te)
    e0 = -1 / (s * np.exp(al * te))
    return np.where(phase > te, (-np.exp(-e * (phase - te)) + sh) / dl, e0 * np.exp(al * phase) * np.sin(om * phase))


def rechnen(saetze):
    """saetze: Liste aus dict(d=Ringe [T, 44], segel=[T], quelle=[n], orte=[(Ring, Rauschen [n])]). T = Millisekunden, n = Abtastwerte. Gibt eine Liste Töne zurück."""
    B = len(saetze)
    n = max(len(s["quelle"]) for s in saetze)
    T = max(len(s["d"]) for s in saetze) + 1
    je = int(SR * TAKT) * UNTER
    r = np.zeros((T, N, B)); zaeh = np.zeros((T, N, B)); rl = np.zeros((T, B)); rr = np.zeros((T, B)); rn = np.zeros((T, B))
    q = np.zeros((n, B))
    orte = sorted({(ort, b) for b, s in enumerate(saetze) for ort, _ in s["orte"]})
    oi, ob = np.array([o[0] for o in orte], int), np.array([o[1] for o in orte], int)
    laerm = np.zeros((n, len(orte)))
    x = np.arange(NASE)
    nd = np.minimum(np.where(2 * x / NASE < 1, 0.4 + 1.6 * 2 * x / NASE, 0.5 + 1.5 * (2 - 2 * x / NASE)), 1.9)
    na = nd ** 2
    nr = _reflex(na[:-1], na[1:])[:, None]
    for b, s in enumerate(saetze):
        d = np.vstack([s["d"], np.repeat(s["d"][-1:], T - len(s["d"]), 0)])
        v = np.concatenate([s["segel"], np.full(T - len(s["segel"]), s["segel"][-1])]) ** 2
        a = d ** 2
        zaeh[:, :, b] = 0.9985 * (1 - 0.5 * np.exp(-d / 0.06))       # in engen Spalten reibt sich die Welle tot, sonst staut sie sich und knallt beim Öffnen
        r[:, 1:, b] = _reflex(a[:, :-1], a[:, 1:])
        su = a[:, AB] + a[:, AB + 1] + v + 1e-6
        rl[:, b], rr[:, b], rn[:, b] = (2 * a[:, AB] - su) / su, (2 * a[:, AB + 1] - su) / su, (2 * v - su) / su
        q[: len(s["quelle"]), b] = s["quelle"]
        for ort, w in s["orte"]:
            laerm[: len(w), orte.index((ort, b))] += w
    R = np.zeros((N, B)); L = np.zeros((N, B)); jr = np.zeros((N, B)); jl = np.zeros((N + 1, B))
    NR = np.zeros((NASE, B)); NL = np.zeros((NASE, B)); njr = np.zeros((NASE, B)); njl = np.zeros((NASE + 1, B))
    aus = np.zeros((n, B)); rand = np.zeros(B)
    stumm = ~np.any(laerm != 0, axis=1)
    for k in range(n):
        m, rest = divmod(k * UNTER, je)
        m = min(m, T - 1)
        m1 = min(m + 1, T - 1)
        for uu in range(UNTER):
            f = (rest + uu) / je
            rm = r[m] * (1 - f) + r[m1] * f
            a, c, e = rl[m] * (1 - f) + rl[m1] * f, rr[m] * (1 - f) + rr[m1] * f, rn[m] * (1 - f) + rn[m1] * f
            jr[0] = L[0] * 0.75 + q[k]
            rand += 0.42 * (R[N - 1] - rand)           # hohe Töne gehen an den Lippen hinaus statt zurück: klingt nach Mund, nicht nach Rohr
            jl[N] = rand * -0.88
            w = rm[1:] * (R[:-1] + L[1:])
            jr[1:] = R[:-1] - w
            jl[1:N] = L[1:] + w
            g, h, o = R[AB - 1].copy(), L[AB].copy(), NL[0].copy()
            jl[AB] = a * g + (1 + a) * (o + h)
            jr[AB] = c * h + (1 + c) * (g + o)
            njr[0] = e * o + (1 + e) * (h + g)
            njl[NASE] = NR[NASE - 1] * -0.85
            w = nr * (NR[:-1] + NL[1:])
            njr[1:] = NR[:-1] - w
            njl[1:NASE] = NL[1:] + w
            R, jr = jr * zaeh[m], R
            L[:] = jl[1:] * zaeh[m]
            NR, njr = njr * 0.998, NR
            NL[:] = njl[1:] * 0.998
            if not stumm[k]:
                R[oi, ob] += laerm[k] * 0.5
                L[oi, ob] += laerm[k] * 0.5
            aus[k] += R[N - 1] + NR[NASE - 1]
    return [aus[: len(s["quelle"]), b] / UNTER for b, s in enumerate(saetze)]


def formanten(stellungen, anzahl=3):
    """Hohlräume der Mundstellungen [(zi, zd, lippe)] nachmessen: Hz der ersten Gipfel"""
    n = 1600
    st = np.array(stellungen, float)
    e = np.full(len(st), 9.0)
    d = ringe(st[:, 0], st[:, 1], st[:, 2], np.full(len(st), 30.0), e, e)
    q = np.zeros(n); q[0] = 1.0
    out = []
    for x in rechnen([dict(d=np.repeat(k[None], 2, 0), segel=np.full(2, 0.01), quelle=q, orte=[]) for k in d]):
        sp = np.abs(np.fft.rfft(x * np.exp(-np.arange(n) / 700), 8192))
        g = [i for i in range(30, len(sp) - 1) if sp[i] > sp[i - 1] and sp[i] >= sp[i + 1]]
        out.append([i * SR / 8192 for i in g[:anzahl]])
    return out
