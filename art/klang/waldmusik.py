"""Update 217: Waldmusik, die wilder wird, je mehr du hackst. Alles errechnet und hier komponiert.
Je Stimmung fünf Schichten, die immer zugleich laufen: ruhe, trommel, bass, melodie, wild. waldmusik.gd dreht sie im Takt auf und zu.
-> klaenge/wm_STIMMUNG_SCHICHT.ogg. Taktlängen stehen auch in waldmusik.gd. Aufruf: python art/klang/waldmusik.py [STIMMUNG ...]
Noten wie in lieder.py (Stufen, ' hoch, , tief, R Pause). Alle 16 Takte lang, nur die trommel 8, zweimal hintereinander."""
import os, sys
import numpy as np
import lieder as L
import synth as S
import geraeusche as G
import thema as T
from synth import SR, zeit, dazu, u, filter_, band, rauschen, knall, bums, moden

LYDISCH = [0, 2, 4, 6, 7, 9, 11]
SCHICHT = ("ruhe", "trommel", "bass", "melodie", "wild")

# trommel, wild: je Takt ein Zeichen je Sechzehntel, zwei Takte im Wechsel, der letzte von acht ist der Wirbel. T tiefe Baumtrommel, c conga, b bongo, s slap,
# h Holzblock, r Rassel, S Schelle, k Klopfholz, g Glocke. bass: Zeichen je Achtel wie in lieder.py. zupf: Akkordtöne 1 bis 5 je Achtel.
STUECKE = {
 "sonnig": {"bpm": 104, "grund": 62, "leiter": L.DUR, "takt": 4, "lead": "marimba", "ruhe": "stab", "fell": 1.0,     # Bambus, Bananen, Teak, Orchideen
   "akk": "1 6 4 5 1 6 2 5 4 5 3 6 4 5 1 1",
   "mel": "3:.5 5:.5 R:.5 6:.5 5 3 | 1':1.5 6:.5 5 R | 6:.5 6:.5 R:.5 5:.5 4 6 | 5:1.5 2:.5 2 R | 3:.5 5:.5 R:.5 6:.5 5 1' | 3':1.5 1':.5 6 R | 4:.5 5:.5 6 4:.5 2:.5 1 | 2:2.5 R:1.5 |"
          "1':.5 6:.5 R:.5 4:.5 6:2 | 2':.5 7:.5 R:.5 5:.5 7:2 | 3':.5 2':.5 7 5 3 | 1':1.5 6:.5 3:2 | 4:.5 5:.5 6 1' 6 | 7:.5 6:.5 5 2:2 | 1:1.5 3:.5 5 3 | 1:2 R:2",
   "trommel": ("c..b..c.c..b.bs.", "c..b..c...cb..s."), "wirbel": "c.bbc.bbccbbs.s.", "wild": ("r.rrSrr.r.rrSrrr", "h.rhSr.hr.rhSrhr"), "bass": "1..5.18L", "zupf": "3.4.35.4"},
 "moosig": {"bpm": 86, "grund": 57, "leiter": L.DORISCH, "takt": 4, "lead": "floete", "ruhe": "streicher", "fell": 0.9,   # Kiefern, Farn, Nebel, Lianen, Wolken
   "akk": "1 4 1 7 3 4 2 1 6 7 1 4 3 7 1 1",
   "mel": "5:1.5 4:.5 3 1 | 4:2.5 6:.5 1' | 7:1.5 5:.5 3:2 | 2:3 R | 3:1.5 5:.5 7 5 | 6:2.5 5:.5 4 | 2:1.5 4:.5 3 2 | 1:3 R |"
          "6,:1 1 3 6 | 5:1.5 4:.5 2:2 | 3:1 5 1' 7 | 6:3 R | 7:1.5 5:.5 3 5 | 4:1.5 2:.5 7,:2 | 1:4 | R:4",
   "trommel": ("T...c...T..c..b.", "T...c.b.T...c..."), "wirbel": "T..cb.c.T.cbb.b.", "wild": ("r..rk.r.r..rk.rk", "r..rk.r.k.rrk.r."), "bass": "1...5.1L", "zupf": "1.3.5.3."},
 "sumpf": {"bpm": 96, "grund": 55, "leiter": L.MOLL, "takt": 4, "swing": 0.62, "lead": "blubber", "ruhe": "tief", "fell": 0.8,   # Mangroven, Pilze
   "akk": "1 1 4 1 6 4 5M 1 4 4 1 1 6 7 5M 5M",
   "mel": "1:.5 3:.5 4:.5 4#:.5 5 R | 5:.5 4:.5 3 1 R | 4:.5 6:.5 1' 6:.5 4:.5 R | 3:.5 1:.5 5, 1 R | 6:1 5:.5 6:.5 1' R | 6:.5 4:.5 1 4 R | 7,#:.5 2:.5 4:.5 2:.5 5 4 | 1:2 R:2 |"
          "R:.5 4:.5 6 1':1.5 6:.5 | 4 1:.5 4:.5 6 R | R:.5 3:.5 5 1':1.5 7:.5 | 5 3:.5 1:.5 5, R | 3':1 1' 6 3 | 2':1 7 4 2 | 5:.5 5:.5 R:.5 4:.5 2 7,# | 5,:2 R:2",
   "trommel": ("T.h.c.h.T.hTc.h.", "T.h.c.hbT.h.c.b."), "wirbel": "T.hbc.hbT.bbc.cc", "wild": ("r.rrk.r.r.rrk.rs", "k.rrs.r.k.rrs.kr"), "bass": "1.1.3.4L", "zupf": "..4...45"},
 "glut": {"bpm": 112, "grund": 52, "leiter": L.MOLL, "takt": 4, "lead": "horn", "ruhe": "tief", "fell": 0.88,      # Schluchten, Ebenholz, Vulkan, Asche, Uralte
   "akk": "1 1 6 7 1 4 6 5M 6 7 1 1 4 6 5M 1",
   "mel": "1:1.5 5:.5 5:2 | 4:.5 3:.5 2 1:2 | 3:1.5 6:.5 6:2 | 7:1 6:.5 5:.5 4 2 | 5:1.5 1':.5 1':2 | 6:.5 5:.5 4 1:2 | 3:1 4 6 3 | 5:3 R |"
          "1':1.5 6:.5 3 6 | 2':1.5 7:.5 4 7 | 3':2 1':1 5 | 1':3 R | 6:.5 5:.5 4 6 1' | 6:1 3 1 3 | 2:1 5 7# 5 | 1':2 R:2",
   "trommel": ("T..T..b.T.T.c.b.", "T..T..b.T..cc.bb"), "wirbel": "TT.bT.bbTcTcbbss", "wild": ("s.rrT.rrs.rrT.rs", "s.rrT.rTs.rTT.ss"), "bass": "11.1.1.L", "zupf": "1.1.3.1."},
 "glitzer": {"bpm": 78, "grund": 64, "leiter": LYDISCH, "takt": 4, "lead": "glas", "ruhe": "glas", "fell": 1.1,      # Kristalle, Sterne
   "akk": "1 2 1 6 3 2 6 5 1 2 3 6 4 2 1 1",
   "mel": "5:1 1' 7 3 | 4:2.5 2:.5 6 | 5:1 3 7, 1 | 3:3 R | 7:1 5 3' 2' | 1':1.5 6:.5 4:2 | 3:1 6 1' 5 | 2:3 R |"
          "3':1 7 5 1' | 2':1 6 4:2 | 7:1 3' 5' 2' | 1':3 R | 4:1 6 3' 1' | 2':1.5 6:.5 4 6 | 5:2 7 3 | 1:3 R",
   "trommel": ("c.....k.b..k....", "c.....k.b...k.b."), "wirbel": "c..k.bk.b.kbb.b.", "wild": ("S...g..rS..rg...", "S..rg...S.r.g.rr"), "bass": "1...5...", "zupf": "135.4.5."},
 "fest": {"bpm": 144, "grund": 65, "leiter": L.MIXO, "takt": 3, "lead": "geige", "ruhe": "zupf", "fell": 1.0,        # Ahorn, Kirschblüten, Gold, Schnee
   "akk": "1 4 1 7 1 4 5 1 4 1 7 4 2 7 1 1",
   "mel": "5:1 3:.5 4:.5 5 | 6:1.5 5:.5 4 | 3:1 5 1' | 7:2 R | 5:1 1':.5 7:.5 5 | 6:.5 4:.5 1 4 | 2:1 5 4 | 3:2 R |"
          "1':1.5 6:.5 4 | 5:1.5 3:.5 1 | 4:1 2 7, | 1:1 4 6 | 2':1.5 1':.5 6 | 7:1 4 2 | 1:3 | R:3",
   "trommel": ("T...c.b.c...", "T...c.b.c.b."), "wirbel": "T.b.c.b.cbbb", "wild": ("S.r.rrS.r.rr", "S.r.rrS.rrhh"), "bass": "1...5.", "zupf": "1.35.3"},
}


# ---------------------------------------------------------------- Instrumente (n = Note)

@T.merken
def glasstab(n):
    f = G.note(n)
    return moden(2.4, [(f, 0.75, 0.6), (f * 1.002, 0.9, 0.3), (f * 2.76, 0.25, 0.16), (f * 5.4, 0.08, 0.06)], an=0.004, streu=0)


@T.merken
def marimba(n):
    f = G.note(n)
    s = moden(1.2, [(f, 0.3, 1.0), (f * 3.93, 0.06, 0.24), (f * 9.2, 0.015, 0.1), (f * 1.003, 0.36, 0.2)], an=0.0018, streu=0)
    return dazu(s, G.holz(310, 0.012, 0.5, 0.08), 0, 0.2)


@T.merken
def zupf(n):
    return G.zupfer(G.note(n), 1.6, 0.35, 0.8)


def blubber(n, d):      # Holzrohr im Wasser: rund, jeder Ton kippt ein wenig von unten hinein
    sek = d + 0.12
    t = zeit(sek)
    f = G.note(n) * (1 - 0.12 * np.exp(-t / 0.025)) * (1 + 0.006 * np.sin(2 * np.pi * 5.6 * t) * np.clip(t * 4 - 1, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) + 0.45 * np.sin(3 * ph) * np.exp(-t / 0.2) + 0.2 * np.sin(5 * ph) * np.exp(-t / 0.08)
    return s * np.minimum(1, t / 0.012) * (0.45 + 0.55 * np.exp(-t / 0.25)) * np.minimum(1, (sek - t) / 0.08) * 0.8


def geige(n, d):
    sek = d + 0.1
    t = zeit(sek)
    ph = 2 * np.pi * np.cumsum(G.note(n) * (1 + 0.006 * np.sin(2 * np.pi * 5.7 * t) * np.clip(t * 5 - 0.8, 0, 1))) / SR
    s = sum(np.sin(k * ph) / k ** 1.25 for k in range(1, 14) if G.note(n) * k < 7500)
    s = filter_(s, lambda f: 0.6 + 0.9 / (1 + ((f - 480) / 130) ** 2) + 0.7 / (1 + ((f - 1300) / 400) ** 2) - 0.4 / (1 + (2600 / np.maximum(f, 1)) ** 4))
    return s * np.minimum(1, t / 0.05) * np.minimum(1, (sek - t) / 0.07) * 0.42


def spiele(art, n, d):
    if art == "marimba":
        return marimba(n)
    if art == "glas":
        return glasstab(n)
    if art == "stab":
        return T.holzstab(n)
    if art == "zupf":
        return zupf(n)
    if art == "blubber":
        return blubber(n, d)
    if art == "geige":
        return geige(n, d)
    return T.ton(n, d, art)     # floete, horn, streicher


@T.merken
def schlag(z, fell, i):
    if z == "T":
        return G.fell(66 * fell, 1.0, 0.24, 0.45, 1.5) + 0.5 * bums(1.0, 90 * fell, 50 * fell, 0.12) + 0.7 * G.fell(210 * fell, 1.0, 0.07, 0.5)
    if z == "c":
        return (G.fell(104 * fell, 0.6, 0.16, 0.8, 1.25) + 0.4 * G.fell(320 * fell, 0.6, 0.05, 0.3)) * 0.7
    if z == "b":
        return G.fell(186 * fell, 0.35, 0.09, 0.7) * 0.65
    if z == "s":
        return G.K["slap"][0](i % 2) * 0.7
    if z == "h":
        return G.holz(620, 0.03, 0.7, 0.2) * 0.4
    if z == "k":
        return G.holz(930, 0.022, 0.9, 0.15) * 0.4
    if z == "r":
        return G.K["rassel"][0](i % 2) * 0.35
    if z == "S":
        return G.K["schelle"][0](0) * 0.3
    return glasstab(88) * 0.3   # g


# ---------------------------------------------------------------- eine Stimmung

def backen(name):
    l = STUECKE[name]
    S.saat("wm_" + name)
    sch = 60.0 / l["bpm"]
    takt = l["takt"] * sch
    akk = [L.akkord(a, l) for a in l["akk"].split()]
    mel, _ = L.melodie(l["mel"], l)
    assert len(akk) == 16 and l["mel"].count("|") == 15, name
    hebe = 12 * round((73 - np.mean([n for _, n, _ in mel])) / 12)      # die ganze Melodie in die Mitte der Lage
    pruefen(name, akk, mel, l["takt"])
    swing = l.get("swing", 0.5)
    fell = l["fell"]
    aus = {}

    def puls(schlag_):          # Swing: das zweite Achtel kommt später
        g, r = divmod(schlag_ + 1e-9, 1.0)
        return (g + (r * 2 * swing if r < 0.5 else swing + (r - 0.5) * 2 * (1 - swing))) * sch

    def band_(takte):
        return np.zeros(int(round(takte * takt * SR)))

    def rein(s, x, t, v):       # was hinten übersteht, läuft vorn weiter: keine Naht
        i = int(round(t * SR)) % len(s)
        while len(x):
            n = min(len(x), len(s) - i)
            s[i:i + n] += x[:n] * v
            x, i = x[n:], 0

    # ruhe: liegende Akkorde, darüber einzelne Töne
    s = band_(16)
    lage = [L.in_lage(akk[0][0] + 60, 52, 63)]
    for b, (g, t) in enumerate(akk):
        for j, x in enumerate(t[:3]):
            n = L.in_lage(g + x, 53, 65)
            art = "horn" if l["ruhe"] == "tief" and j == 0 else "streicher"
            y = T.ton(n - (12 if l["ruhe"] == "tief" else 0), takt + 0.25, art)
            y = filter_(y, band(0, 1500, 1))
            rein(s, y * np.minimum(1, zeit(len(y) / SR + 0.01)[:len(y)] / 0.35), b * takt - 0.1, 0.075)
        zahl = l["takt"]
        for k, j in enumerate((0, 2, 1, 2)[:zahl] if b % 2 == 0 else (0, 1)):
            q = {"streicher": "stab", "tief": "marimba"}.get(l["ruhe"], l["ruhe"])
            n = L.in_lage(g + t[j], 64, 76)
            rein(s, spiele(q, n, sch), b * takt + k * sch * (1 if b % 2 == 0 else l["takt"] / 2) + u(0, 0.008), u(0.09, 0.13))
    aus["ruhe"] = s

    # trommel und wild
    for schicht in ("trommel", "wild"):
        takte = 8 if schicht == "trommel" else 16
        s = band_(takte)
        for b in range(takte):
            m = l["wirbel"] if b == 7 and schicht == "trommel" else l[schicht][b % 2]
            for k, z in enumerate(m):
                if z == ".":
                    continue
                laut = (1.0 if k % 4 == 0 else (0.8 if k % 2 == 0 else 0.62)) * u(0.88, 1.06)
                rein(s, schlag(z, fell, (b * 16 + k) % 6), b * takt + puls(k / 4) + u(0, 0.005), 0.55 * laut)
        aus[schicht] = s
    # wild: dazu kurze Akkorde auf der Zwei und der Vier-und, eine Oktave hoch
    for b, (g, t) in enumerate(akk):
        for wo in ((1.0, 2.5, 3.5) if l["takt"] == 4 else (1.0, 2.0)):
            for x in t[:3]:
                rein(aus["wild"], zupf(L.in_lage(g + x, 65, 77))[: int(0.32 * SR)] * np.linspace(1, 0, int(0.32 * SR)), b * takt + puls(wo) + u(0, 0.006), 0.16)

    # bass und zupfer
    s = band_(16)
    for b, (g, t) in enumerate(akk):
        nach = akk[(b + 1) % 16][0]
        ach = l["takt"] * 2
        for k, z in enumerate(l["bass"]):
            if z == ".":
                continue
            grund = L.in_lage(g, 33, 44)
            n = {"1": grund, "3": grund + t[1], "4": grund + 5, "5": L.in_lage(grund + t[2], 33, 47), "8": grund + 12, "L": L.in_lage(nach, 33, 44) - 1 if b % 2 else L.in_lage(nach, 33, 44) + 2}[z]
            lang = next((j for j in range(1, ach - k) if l["bass"][k + j] != "."), ach - k) * 0.5 * sch
            x = T.bass(n)[: int(min(1.45, lang + 0.05) * SR)].copy()
            x[-int(0.05 * SR):] *= np.linspace(1, 0, int(0.05 * SR))
            rein(s, x, b * takt + puls(k / 2) + u(0, 0.004), 0.42 * (1 if k == 0 else 0.82))
        for k, z in enumerate(l["zupf"]):
            if z != ".":
                j = int(z) - 1
                rein(s, zupf(L.in_lage(g + t[j % 3], 50, 61) + 12 * (j // 3)), b * takt + puls(k / 2) + u(0, 0.006), 0.13)
    aus["bass"] = s

    # melodie: beim zweiten Mal acht Takte mit einer zweiten Stimme darunter
    s = band_(16)
    for t0, n, d in mel:
        n += hebe
        tief = {"horn": -12, "blubber": -12, "geige": 0, "floete": 0}.get(l["lead"], 0)
        rein(s, spiele(l["lead"], n + tief, d * sch * 0.94), puls(t0) + u(0, 0.008), 0.26)
        if l["lead"] in ("marimba", "blubber", "horn"):
            rein(s, spiele({"marimba": "floete", "blubber": "marimba", "horn": "streicher"}[l["lead"]], n + (12 if n < 74 and l["lead"] == "marimba" else 0), d * sch * 0.9), puls(t0), 0.08)
        if t0 >= 8 * l["takt"] and d >= 1:
            g, t = akk[int(t0 // l["takt"])]
            unten = max([L.in_lage(g + x, n - 12, n - 1) for x in t[:3] if L.in_lage(g + x, n - 12, n - 1) <= n - 3] or [n - 12])
            rein(s, spiele(l["lead"], unten + tief, d * sch * 0.9), puls(t0) + 0.006, 0.12)
    aus["melodie"] = s

    # etwas Wald drumherum, im Kreis gerechnet
    for k in aus:
        x = aus[k]
        n = int(1.1 * SR)
        ir = filter_(np.random.default_rng(217).normal(size=n) * np.exp(-np.arange(n) / SR / 0.26), band(220, 3800, 1))
        ir[: int(0.012 * SR)] = 0
        ir /= np.sqrt(np.sum(ir ** 2))
        voll = np.zeros(len(x)); voll[:n] = ir
        x = x + np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(voll), len(x)) * {"trommel": 0.10, "wild": 0.10, "bass": 0.05}.get(k, 0.24)
        aus[k] = filter_kreis(x)
    # alle zusammen bleiben unter der Grenze; das Verhältnis der Schichten ist festgelegt
    for k, z in {"ruhe": -28.5, "trommel": -25.5, "bass": -26.0, "melodie": -24.5, "wild": -27.5}.items():
        aus[k] *= 10 ** ((z - S.laut_db(aus[k])) / 20)
        z = np.abs(aus[k]) > 0.3        # einzelne Trommelspitzen weich runden
        aus[k][z] = np.sign(aus[k][z]) * (0.3 + 0.2 * np.tanh((np.abs(aus[k][z]) - 0.3) / 0.2))
    summe = np.max(np.abs(sum(np.resize(aus[k], len(aus["ruhe"])) for k in SCHICHT)))
    assert summe < 1.0, (name, "zu laut", summe)
    for k in SCHICHT:
        sprung = np.max(np.abs(np.diff(aus[k])))
        assert abs(aus[k][0] - aus[k][-1]) <= sprung, (name, k, "Naht")
        assert len(aus["ruhe"]) in (len(aus[k]), 2 * len(aus[k])) or abs(len(aus["ruhe"]) - 2 * len(aus[k])) <= 1, (name, k, "Länge")
    return aus, takt


def pruefen(name, akk, mel, takt):
    """lange Töne dürfen sich nicht mit dem Akkord beißen (ein Halbton über einem Akkordton)"""
    for t, n, d in mel:
        g, tt = akk[int(t // takt)]
        rest = [(n - g - x) % 12 for x in tt[:3]]
        if d >= 1.5 and 1 in rest and 0 not in rest:
            print("   beißt sich:", name, "Takt", int(t // takt) + 1, "Note", n, "Akkord", g, tt)


def filter_kreis(x):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * band(62, 9000, 2)(f), len(x))


if __name__ == "__main__":
    nur = sys.argv[1:] or list(STUECKE)
    ordner = os.path.join(G.OUT)
    summe = 0
    for name in nur:
        teile, takt = backen(name)
        for k, x in teile.items():
            p = os.path.join(ordner, "wm_%s_%s.ogg" % (name, k))
            S.schreiben(p, x, 1 if k in ("trommel", "melodie") else 0)
            summe += os.path.getsize(p)
            if os.environ.get("WAV"):
                S.schreiben(os.path.join(os.environ["WAV"], "wm_%s_%s.wav" % (name, k)), x)
            print("%-8s %-8s %5.1f s %4d KB  laut %.1f  Spitze %.2f" % (name, k, len(x) / SR, os.path.getsize(p) // 1024, S.laut_db(x), np.max(np.abs(x))))
    print(summe // 1024, "KB")
