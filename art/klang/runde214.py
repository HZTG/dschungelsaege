"""Runde 214: neu gebaute Geräusche. geraeusche.py ruft am Ende eintragen(K) auf, das ersetzt die alten Baupläne mit demselben Namen.
Warum neu: klang bei jedem Mal gleich, auf dem Handylautsprecher (unter 450 Hz bleibt nichts übrig) kaum zu hören, oder Meldung zu grell."""
import numpy as np
import synth as S
import reden
from synth import SR, zeit, leer, dazu, u, moden, filter_, band, rauschen, weich, bogen, knall, bums, koerner, note, horn, raum, laut_db


def handy(s):
    """was ein kleiner Lautsprecher davon übrig lässt"""
    return filter_(s, lambda f: 1 / np.sqrt(1 + (450 / np.maximum(f, 1)) ** 6))


def hoerbar(s, verlust=3.0):
    """Tiefe Klänge bekommen Obertöne, bis am Handy höchstens so viele dB fehlen. Das Ohr ergänzt den tiefen Ton von selbst."""
    tief = filter_(s, band(0, 420))
    p = np.max(np.abs(tief)) + 1e-9
    ober = filter_(np.tanh(4 * tief / p + 0.8) * p, band(500, 2400, 2))
    ober *= np.std(s) / (np.std(ober) + 1e-9)
    for v in np.arange(0, 2.0, 0.08):
        x = s + v * ober
        if laut_db(x) - laut_db(handy(x)) <= verlust:
            break
    return x


def brett(f, sek=0.3, hart=0.6, hohl=0.0):
    """Holzstück mit zufälliger Trefferstelle: jedes Mal schwingen andere Anteile"""
    ort = u(0.12, 0.46)
    l = [(f * r * u(0.97, 1.03), t, abs(np.sin(np.pi * ort * n)) * a) for n, (r, t, a) in enumerate(((1, 0.045, 1.0), (2.76, 0.022, 0.9), (5.4, 0.010, 0.6 * hart + 0.2), (8.9, 0.005, 0.5 * hart)), 1)]
    s = moden(sek, l)
    if hohl:
        dazu(s, moden(sek, [(f * 1.9 * u(0.95, 1.05), 0.03, hohl), (f * 3.3, 0.016, hohl * 0.6)]))
    dazu(s, knall(0.02, u(0.002, 0.004), 700, 7000), 0, 0.7 * hart)
    return s


# ---------------------------------------------------------------- Holz und Dinge

def knack(i):       # Ast bricht: erst reißen Fasern, dann der Bruch, dann rieselt es
    s = leer(0.5)
    t = 0.0
    for k in range(2 + i % 3):
        dazu(s, knall(0.02, 0.002, 1200, 7000) + 0.7 * moden(0.02, [(u(700, 1600), 0.005, 1)]), t, 0.25 + 0.12 * k)
        t += u(0.012, 0.04)
    dazu(s, knall(0.06, 0.006, 700, 6500), t, 1.0)
    dazu(s, brett(u(260, 420), 0.25, 0.9), t, 1.1)
    dazu(s, koerner(0.28, 9, lambda k: knall(0.012, 0.0015, 1600, 8000)), t + 0.03, 0.35)
    return raum(s, 0.2, 0.1)


def klopf(i):
    s = brett(u(210, 300), 0.3, 0.6, 0.35)
    dazu(s, bums(0.2, 150, 95, 0.035), 0, 0.45)
    return raum(hoerbar(s, 2.5), 0.18, 0.10)


def kiste(i):       # wird abgestellt: eine Kante, dann alle vier, Inhalt klappert
    s = leer(0.8)
    a = u(0.05, 0.09)
    dazu(s, brett(u(150, 185), 0.4, 0.5, 0.5), 0, 0.55)
    dazu(s, brett(u(125, 155), 0.5, 0.5, 0.6), a, 1.0)
    dazu(s, bums(0.35, 120, 62, 0.06), a, 0.7)
    for k in range(3 + i):
        dazu(s, brett(u(420, 800), 0.12, 0.6), a + 0.05 + u(0, 0.25), u(0.08, 0.25))
    return raum(hoerbar(s, 2.5), 0.25, 0.1)


def creak(i):       # Baum ächzt: ruckt, hält an, gibt nach; der Ton rutscht dabei
    sek = [0.9, 1.15, 0.8, 1.3][i]
    s = leer(sek)
    lage, t, x0 = u(0.85, 1.2), 0.0, u(0.35, 0.6)
    tempo = weich(sek, 5)
    while t < sek - 0.05:
        x = t / sek
        st = (np.sin(np.pi * min(1, x / x0) ** 0.8 / 2) if x < x0 else (1 - (x - x0) / (1 - x0)) ** 0.7) * u(0.45, 1.0)
        f = lage * (1 + 0.35 * x + 0.12 * tempo[int(t * SR)])
        dazu(s, moden(0.06, [(235 * f, 0.014, 0.7), (520 * f, 0.012, 0.9), (890 * f, 0.007, 0.55), (1720 * f, 0.004, 0.3)]), t, st)
        t += u(0.7, 1.3) / (30 + 55 * x + 14 * tempo[int(t * SR)])
    return raum(s, 0.35, 0.14)


def pop(i):         # Fenster geht auf: weiches Holz gleitet, dann ein rundes Tock
    s = leer(0.22)
    t = zeit(0.14)
    f = (470, 520, 440, 560)[i] * (1 + 0.5 * np.exp(-t / 0.010))
    dazu(s, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.024) * np.minimum(1, t / 0.003), 0.022)
    dazu(s, 0.3 * brett(u(600, 760), 0.12, 0.25), 0.024)
    dazu(s, rauschen(0.05, 700, 3000) * np.hanning(int(0.05 * SR)), 0, 0.12)
    return raum(s, 0.14, 0.09, 3500)


def fass_dumpf(i, f0, f1, tau):
    s = bums(0.45, f0 - 8 * i, f1, tau)
    dazu(s, rauschen(0.4, 200, 1900) * bogen(int(0.4 * SR), [(0, 0), (0.03, 1), (0.2, 0.25), (1, 0)]), 0, 0.8)
    dazu(s, koerner(0.35, 10 + 5 * i, lambda k: knall(0.012, 0.002, 1000, 6000)), 0.04, 0.45)
    return hoerbar(s, 2.5)


def boing(i):       # Holzlineal am Tisch, jedes Mal anders lang
    sek = [0.55, 0.75, 0.95][i]
    t = zeit(sek)
    f = [150, 118, 92][i] * (1 + 0.9 * (t / sek) ** 1.3)
    ph = np.cumsum(f) / SR
    stoss = np.exp(-(ph % 1.0) * 9) - 0.11
    s = filter_(stoss, lambda q: 1 / (1 + ((q - 620 - 90 * i) / 260) ** 2) + 0.7 / (1 + ((q - 1500) / 420) ** 2) + 0.3 / (1 + ((q - 240) / 90) ** 2)) * np.exp(-t / (sek * 0.3)) * np.minimum(1, t / 0.002)
    return raum(hoerbar(s, 2.0), 0.15, 0.08)


def huhu(i):        # Eule: hohl gepustet, mit Oberton, damit man sie auch am Handy hört
    s = leer(1.6)
    f = 430 - 45 * i
    for a, l, h in [(0.0, 0.24, 1.0), (0.42, 0.16, 0.97), (0.62, 0.75, 1.02)]:
        t = zeit(l)
        ff = f * h * bogen(len(t), [(0, 0.9), (0.25, 1.0), (0.8, 1.0), (1, 0.88)]) * (1 + 0.01 * weich(l, 9))
        ph = 2 * np.pi * np.cumsum(ff) / SR
        x = (np.sin(ph) + 0.28 * np.sin(2 * ph) + 0.10 * np.sin(3 * ph)) * bogen(len(t), [(0, 0), (0.25, 1), (0.7, 0.9), (1, 0)])
        dazu(s, x + rauschen(l, 350, 1200) * 0.2 * bogen(len(t), [(0, 0), (0.3, 1), (1, 0)]), a)
    return raum(s, 0.9, 0.3)


# ---------------------------------------------------------------- Schritte: Ferse, dann Ballen, nie zweimal gleich

def schritt(ferse, ballen, sek=0.26):
    s = leer(sek)
    a = u(0.055, 0.085)
    dazu(s, ferse(), 0, u(0.5, 1.0))
    dazu(s, ballen(), a, u(0.35, 1.0))
    k = u(-0.5, 0.5)                # mal heller, mal dumpfer
    return filter_(s, lambda f: np.clip((np.maximum(f, 50) / 900) ** k, 0.3, 3))


def halme(lo, hi, l):
    n = int(l * SR)
    return rauschen(l, lo * u(0.8, 1.2), hi * u(0.8, 1.2)) * (0.6 + 0.6 * np.abs(weich(l, 60))) * bogen(n, [(0, 0), (u(0.1, 0.35), 1), (0.6, u(0.2, 0.5)), (1, 0)])


def step_gras(i):
    return schritt(lambda: dazu(halme(600, 4200, 0.12), bums(0.1, u(130, 170), 80, 0.02), 0, 0.5), lambda: halme(1000, 6000, u(0.09, 0.15)))


def step_erde(i):
    return hoerbar(schritt(lambda: dazu(halme(300, 2200, 0.1), bums(0.1, u(130, 170), 80, 0.025), 0, 0.9), lambda: dazu(halme(500, 3200, 0.1), koerner(0.1, 5 + i, lambda k: knall(0.01, 0.0018, 1000, 6000)), 0, 0.8)), 2.5)


def step_holz(i):
    f = u(170, 240)
    return hoerbar(schritt(lambda: dazu(brett(f, 0.2, 0.35, 0.5), bums(0.12, 130, 85, 0.025), 0, 0.5), lambda: brett(f * u(1.2, 1.5), 0.15, 0.3, 0.3)), 2.5)


def step_stein(i):
    klick = lambda: dazu(moden(0.12, [(u(480, 700), 0.012, 0.8), (u(1100, 1700), 0.007, 0.6)]), bums(0.1, 150, 95, 0.02), 0, 0.5)
    return schritt(klick, lambda: dazu(0.8 * klick(), koerner(0.09, 3 + i, lambda k: knall(0.008, 0.0015, 2000, 7000)), 0, 0.6))


# ---------------------------------------------------------------- Meldungen: Holz, Kalimba und weiches Horn statt heller Glöckchen

def zunge(n, sek=0.9, tau=0.24, v=1.0):
    """Daumenklavier, mit der Fingerkuppe gespielt: kein harter Anschlag, wenig oben"""
    s = moden(sek, [(note(n), tau, 1.0), (note(n) * 2, tau * 0.4, 0.14), (note(n) * 3.01, tau * 0.2, 0.05), (note(n) * 0.5, tau * 0.5, 0.18)], an=0.006, streu=0.001)
    return dazu(s, brett(420, 0.08, 0.1), 0, 0.10) * v


def folge(noten, abstand, sek, **k):
    s = leer(sek)
    for j, n in enumerate(noten):
        dazu(s, zunge(n, min(1.0, sek), **k), j * abstand * u(0.95, 1.05), 0.75 + 0.1 * j)
    return raum(filter_(s, band(0, 3200, 1)), 0.4, 0.14, 3500)


def ping(i):
    return folge([(74, 79), (72, 79), (76, 79)][i], 0.09, 0.85)


def warnung(i):     # zwei Klopfer auf den hohlen Stamm, auch am Handy zu hören
    s = leer(0.75)
    for a, f in [(0.0, 330.0), (0.17, 262.0)]:
        dazu(s, moden(0.5, [(f, 0.07, 0.8), (f * 2, 0.06, 0.6), (f * 2.7, 0.03, 0.4), (f * 0.5, 0.06, 0.4)], streu=0) + 0.3 * knall(0.5, 0.004, 400, 3000), a)
    return raum(s, 0.3, 0.13, 3000)


def muenze(v=1.0):
    f = u(1750, 2500)
    return moden(0.4, [(f, 0.09, 0.7), (f * 1.52, 0.06, 0.45), (f * 2.17, 0.03, 0.22), (f * 0.52, 0.02, 0.35)], an=0.0012, streu=0.02) * v


def coin(i):        # Münzen in die Hand: wärmer als vorher, 2 bis 4 Stück
    s = leer(0.5)
    t = 0.0
    for k in range(2 + i % 3):
        dazu(s, muenze(), t, 0.95 - 0.2 * k)
        t += u(0.04, 0.09)
    return dazu(s, brett(u(380, 460), 0.1, 0.4), 0, 0.3)


def kasse(i):       # verkauft: Schublade, Münzen rutschen, ein warmer Zweiklang
    s = leer(1.1)
    dazu(s, brett(u(190, 230), 0.3, 0.5, 0.4), 0, 0.8)
    t = 0.05
    for k in range(5 + i):
        dazu(s, muenze(), t, u(0.15, 0.4)); t += u(0.02, 0.07)
    for k, n in enumerate([(67, 76), (69, 76), (67, 74)][i]):
        dazu(s, zunge(n, 0.8, 0.26), 0.10 + 0.09 * k, 0.7)
    return raum(filter_(s, band(0, 4200, 1)), 0.25, 0.1)


def buy(i):         # gekauft: Münze auf den Tisch, drei Töne (Anfang vom Lied des Spiels)
    s = folge([(67, 72, 79), (64, 72, 76), (67, 74, 79)][i], 0.1, 1.15)
    return dazu(s, coin(0), 0, 0.35)


def klingel(i):     # gewonnen: Holz klatscht, die Zungen rollen auf einen Akkord
    akk = [(67, 74, 79, 83), (64, 71, 76, 79), (69, 74, 78, 81)][i]
    s = leer(1.35)
    for k in range(2):
        dazu(s, brett(u(560, 700), 0.12, 0.5), k * 0.08, 0.4)
    for k, n in enumerate(akk):
        dazu(s, zunge(n, 1.1, 0.34), 0.17 + 0.04 * k, 0.6)
    return raum(filter_(s, band(0, 3400, 1)), 0.45, 0.16, 3500)


def fanfare(i):     # Waldhorn, kürzer und weicher, vier verschiedene Rufe
    lauf, akk = [((62, 67, 69), (71, 67, 62)), ((67, 69, 71), (74, 71, 67)), ((62, 66, 69), (74, 69, 66)), ((64, 67, 71), (72, 67, 64))][i]
    s = leer(1.75)
    for k, n in enumerate(lauf):
        dazu(s, horn(n, 0.19, weichheit=1.6), 0.13 * k, 0.5)
    for n, v in zip(akk + (akk[2] - 12,), (0.5, 0.36, 0.36, 0.3)):
        dazu(s, horn(n, 0.85, weichheit=1.8), 0.42, v)
    return raum(filter_(s, band(120, 3000, 1)), 0.6, 0.2, 3000)


def funkeln(i):     # Windspiel, tiefer und mit weniger Glas
    s = leer(1.6)
    for k in range(9):
        n = [76, 79, 81, 84, 86, 88, 91][int(u(0, 7))]
        dazu(s, zunge(n, 0.8, u(0.14, 0.26)), u(0, 1) ** 1.2 * 0.75, u(0.2, 0.6))
    return raum(filter_(s, band(0, 4500, 1)), 0.7, 0.24)


# ---------------------------------------------------------------- Affen: derselbe gerechnete Mund wie bei den Leuten (reden.py), nur kleiner

def affenlaut(art, i):
    return raum(reden.affe(art, i), 0.25, 0.08, 4500)


# ---------------------------------------------------------------- Motorsäge ("Wild und laut")

def saege(sek, dreh, last, kette, leer_=0.0, rund=False):
    """Zweitakter mit Auspuff und Kette. dreh: Zündungen je s [(Anteil, Hz)], last 0..1: wie schwer sie zieht, kette 0..1. rund: läuft ohne Naht im Kreis"""
    n = int(sek * SR)
    f = bogen(n, dreh)
    if rund:            # Unruhe, die am Ende wieder da ist, wo sie anfing, und eine ganze Zahl Zündungen
        x = np.arange(n) / n
        w = sum(np.sin(2 * np.pi * (k * x + u(0, 1))) * u(0.4, 1) / k ** 0.5 for k in range(1, 9))
        f = f * (1 + (0.012 + 0.03 * last + 0.03 * leer_) * w / 2)
        f *= 2 * round(np.sum(f) / SR / 2) / (np.sum(f) / SR)
    else:
        f = f * (1 + (0.02 + 0.05 * leer_) * weich(sek, 11))
    ph = np.cumsum(f) / SR
    nr = np.floor(ph).astype(int) % max(1, int(round(ph[-1])))
    m = nr.max() + 2
    st = S.RNG.uniform(1 - 0.22 - 0.3 * leer_, 1, m)
    if leer_:           # im Leerlauf setzt mal eine Zündung aus: blubb, blubb-blubb
        st[S.RNG.random(m) < 0.20 * leer_] *= 0.15
    p = ph % 1.0
    knallt = np.exp(-p * (7 - 2.5 * last)) * np.minimum(1, p / 0.015) * st[nr]
    luft = S.RNG.normal(size=n)
    auspuff = lambda q: 0.6 / (1 + ((q - 150) / 80) ** 2) + 1.0 / (1 + ((q - 430) / 150) ** 2) + 0.9 / (1 + ((q - 980) / 300) ** 2) + 0.9 / (1 + ((q - 2100) / 700) ** 2) + 0.5 / (1 + ((q - 3600) / 900) ** 2)
    def kreis(x, kurve):            # im Kreis gefiltert, dann passt auch die Naht
        if not rund:
            return filter_(x, kurve)
        return np.fft.irfft(np.fft.rfft(x) * kurve(np.fft.rfftfreq(n, 1 / SR)), n)
    s = kreis(knallt - np.mean(knallt), auspuff)
    s = s / (np.std(s) + 1e-9)
    s = np.tanh(s * (0.9 + 0.8 * last)) * 0.8       # der Auspuff schreit, rauer unter Last
    s += 0.22 * kreis(luft * knallt, band(500, 3800, 2)) / 0.3
    if kette:           # Kettenglieder rasseln im Takt der Zündung, unter Last frisst sie sich ins Holz
        zahn = 0.5 + 0.5 * np.sin(2 * np.pi * ph * 2)
        s += kette * 0.36 * kreis(S.RNG.normal(size=n) * zahn, band(1700, 6000, 2))
    if last:
        s += last * 0.38 * kreis(S.RNG.normal(size=n) * (0.35 + 0.65 * (0.5 + 0.5 * np.sin(2 * np.pi * ph)) ** 2), lambda q: 1 / (1 + ((q - 760) / 260) ** 2) + 0.5 / (1 + ((q - 2600) / 700) ** 2))
    return s


def saege_leer(i):      # Leerlauf: blubbert und stolpert
    return saege(2.4, [(0, 31), (1, 31)], 0.0, 0.06, 1.0, True)


def saege_voll(i):      # Vollgas in der Luft
    return saege(1.6, [(0, 128), (1, 128)], 0.15, 0.7, 0.0, True)


def saege_holz(i):      # im Holz: Drehzahl geht runter, heult dagegen an, Späne fliegen
    return saege(2.4, [(0, 92), (0.2, 84), (0.38, 101), (0.55, 82), (0.8, 98), (1, 92)], 1.0, 0.8, 0.0, True)


def saege_an(i):        # Anlassen: Seil, spuckt, noch einmal, dann springt sie brüllend an
    s = leer(1.25)
    for a, l in [(0.0, 0.17), (0.27, 0.19)]:
        dazu(s, rauschen(l, 700, 3600) * bogen(int(l * SR), [(0, 0), (0.3, 1), (0.8, 0.8), (1, 0)]), a, 0.8)
        for k in range(8):
            dazu(s, brett(u(700, 1000), 0.04, 0.7), a + l * (k / 8) ** 0.8, 0.35)
        x = saege(0.13, [(0, 26), (1, 40)], 0.3, 0.0, 0.5)
        dazu(s, x * bogen(len(x), [(0, 0), (0.1, 1), (1, 0)]), a + l * 0.8, 0.5)
    x = saege(0.68, [(0, 30), (0.2, 62), (0.5, 150), (0.75, 138), (1, 128)], 0.45, 0.5)
    return dazu(s, x * bogen(len(x), [(0, 0), (0.06, 0.8), (0.4, 1.1), (0.75, 1), (1, 0)]), 0.56, 0.9)


def saege_heult(i):     # großer Auftritt: springt an, heult dreimal auf
    x = saege(2.8, [(0, 32), (0.08, 60), (0.2, 158), (0.3, 80), (0.42, 170), (0.52, 90), (0.66, 182), (0.85, 172), (1, 60)], 0.4, 0.8)
    return x * bogen(len(x), [(0, 0), (0.03, 0.9), (0.2, 1), (0.3, 0.7), (0.42, 1), (0.52, 0.7), (0.66, 1.05), (0.9, 0.9), (1, 0)])


def saege_stotter(i):
    x = saege(0.95, [(0, 34), (0.3, 52 + 12 * i), (1, 8)], 0.3, 0.1, 0.8)
    return x * bogen(len(x), [(0, 0), (0.05, 1), (0.6, 0.8), (1, 0)])


def eintragen(K):
    neu = {
        "knack": (knack, 4, -19), "klopf": (klopf, 5, -20), "kiste": (kiste, 3, -19), "creak": (creak, 4, -20), "pop": (pop, 4, -21.5), "plumps": (lambda i: fass_dumpf(i, 135, 56, 0.06), 3, -20), "boing": (boing, 3, -21), "huhu": (huhu, 2, -21),
        "step_gras": (step_gras, 5, -27), "step_erde": (step_erde, 5, -26), "step_holz": (step_holz, 5, -26), "step_stein": (step_stein, 4, -26),
        "ping": (ping, 3, -22), "warnung": (warnung, 1, -21), "coin": (coin, 5, -22), "kasse": (kasse, 3, -21.5), "buy": (buy, 3, -21.5), "klingel": (klingel, 3, -21.5), "fanfare": (fanfare, 4, -21.5), "funkeln": (funkeln, 2, -24),
        "kicher": (lambda i: affenlaut("kicher", i), 5, -21), "schnatter": (lambda i: affenlaut("schnatter", i), 4, -21), "huiii": (lambda i: affenlaut("huiii", i), 3, -21),
        "saege_an": (saege_an, 2, -17), "saege_heult": (saege_heult, 1, -16), "saege_stotter": (saege_stotter, 2, -19),
        "l_saege_leer": (saege_leer, 1, -20, True), "l_saege_voll": (saege_voll, 1, -17, True), "l_saege_holz": (saege_holz, 1, -16, True),
    }
    for name, (bau, n, laut, *rest) in neu.items():
        K[name] = (bau, n, laut, bool(rest), 2)
