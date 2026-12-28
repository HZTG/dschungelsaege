"""Update 187: alle gebackenen Geräusche -> klaenge/NAME_VARIANTE.ogg und klaenge/liste.gd. Alles selbst errechnet, keine Aufnahmen.
Aufruf: python art/klang/geraeusche.py [NAME ...]    (braucht numpy und ffmpeg)

K = {Name: (Bauplan, Varianten, Lautheit in dB, Schleife)}. Der Bauplan bekommt die Nummer der Variante."""
import os, sys
import numpy as np
import synth as S
from synth import zeit, leer, dazu, u, moden, filter_, band, rauschen, weich, bogen, knall, bums, koerner, blase, stimme, raum, schleife, SR

HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HIER, "..", "..", "klaenge")
K = {}


def klang(name, n=1, laut=-20.0, loop=False, guete=3):
    def d(f):
        K[name] = (f, n, laut, loop, guete)
        return f
    return d


# ================================================================ Holz

def holz(f, tau=0.03, hart=0.5, sek=0.25):
    """trockenes Stück Holz: gebogene Stab-Moden (1 : 2,76 : 5,4), Fasern dämpfen die hohen zuerst"""
    s = moden(sek, [(f, tau, 1.0), (f * 2.76, tau * 0.45, 0.5 * hart + 0.2), (f * 5.4, tau * 0.2, 0.35 * hart), (f * 1.52, tau * 0.6, 0.3)])
    dazu(s, knall(0.02, 0.003, 700, 6000), 0, 0.9 * hart)
    return s


@klang("klack", 5, -21)
def _(i):
    s = holz(430 * 1.09 ** i, 0.022, 0.8, 0.2)
    dazu(s, holz(610 * 1.05 ** i, 0.012, 0.5, 0.1), u(0.012, 0.022), 0.45)
    return raum(s, 0.12, 0.10)


@klang("pop", 4, -20)
def _(i):       # Korken aus dem Astloch: hohl, weich, rund
    t = zeit(0.16)
    f = (360 + 40 * i) * (1 + 0.9 * np.exp(-t / 0.012))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.028) * np.minimum(1, t / 0.002)
    s += 0.35 * moden(0.16, [(900 + 60 * i, 0.012, 1), (1750, 0.006, 0.5)])
    dazu(s, knall(0.02, 0.004, 400, 3500), 0, 0.35)
    return raum(s, 0.12, 0.08)


@klang("klopf", 4, -20)
def _(i):       # Fingerknöchel oder Hammer auf einem dicken Brett
    s = holz(235 * 1.07 ** i, 0.04, 0.55, 0.3)
    dazu(s, bums(0.25, 150, 95, 0.04), 0, 0.6)
    return raum(s, 0.18, 0.10)


@klang("hammer", 4, -17)
def _(i):       # Nagel in Holz: Eisen oben, Brett unten, je Schlag sitzt er tiefer
    s = holz(300 * 1.05 ** i, 0.035, 0.7, 0.4)
    dazu(s, moden(0.4, [(2350 * 1.06 ** i, 0.05, 0.35), (3810, 0.035, 0.22), (5230, 0.02, 0.12)], streu=0.03), 0.0005)
    dazu(s, bums(0.2, 170, 105, 0.035), 0, 0.55)
    return raum(s, 0.2, 0.1)


@klang("knack", 4, -18)
def _(i):       # Ast bricht: ein harter Riss, danach ein paar Fasern
    s = leer(0.45)
    dazu(s, knall(0.05, 0.006, 900, 9000), 0, 1.6)
    dazu(s, moden(0.2, [(u(480, 720), 0.012, 0.9), (u(1300, 1900), 0.007, 0.8), (u(230, 300), 0.02, 0.6)]))
    for _ in range(4 + i):
        dazu(s, knall(0.02, 0.0025, 1500, 9000) + moden(0.02, [(u(900, 2600), 0.004, 0.5)]), u(0.02, 0.22) ** 1.2, u(0.15, 0.5))
    return raum(s, 0.2, 0.1)


@klang("holzblock", 1, -21.5)
def _(i):       # Schlagzeug, gestimmt auf 880 Hz
    s = moden(0.22, [(880, 0.045, 1.0), (880 * 2.62, 0.016, 0.3), (440, 0.02, 0.25)], streu=0)
    return dazu(s, knall(0.01, 0.0018, 1500, 9000), 0, 0.5)


@klang("creak", 4, -20)
def _(i):       # altes Holz ächzt: Ruckgleiten, das den Stamm zum Klingen bringt
    sek = u(0.75, 1.1)
    s = leer(sek)
    t, f0, f1 = 0.0, 26 + 6 * i, 58 + 12 * (3 - i)
    while t < sek - 0.05:
        x = t / sek
        st = np.sin(np.pi * x ** 0.7) * u(0.55, 1.0)
        dazu(s, moden(0.05, [(180 + 45 * x + 14 * i, 0.016, 0.8), (355 + 90 * x, 0.012, 0.7), (760 + 180 * x, 0.006, 0.4), (1650, 0.003, 0.2)]), t, st)
        t += u(0.75, 1.25) / (f0 + (f1 - f0) * x)
    return raum(s, 0.3, 0.12)


@klang("tuer", 3, -18)
def _(i):       # Holztür: Angel quietscht leise, Brett schlägt an, Riegel fällt
    s = leer(1.0)
    dazu(s, K["creak"][0](i)[: int(0.55 * SR)] * np.linspace(1, 0.4, int(0.55 * SR)), 0, 0.35)
    a = 0.52
    dazu(s, holz(120, 0.07, 0.4, 0.4), a, 1.0)
    dazu(s, bums(0.3, 110, 62, 0.07), a, 0.9)
    dazu(s, moden(0.2, [(1420, 0.02, 0.4), (2650, 0.012, 0.25)]) + holz(520, 0.015, 0.8, 0.2), a + 0.09, 0.45)
    return raum(s, 0.3, 0.14)


@klang("kiste", 3, -18)
def _(i):       # Deckel auf: Scharnier, dann schlägt er hinten an
    s = leer(0.7)
    dazu(s, moden(0.15, [(1900, 0.02, 0.4), (3300, 0.012, 0.3)]) + holz(600, 0.015, 0.8, 0.15), 0, 0.7)
    dazu(s, K["creak"][0](3)[: int(0.28 * SR)], 0.04, 0.3)
    dazu(s, holz(170 + 14 * i, 0.06, 0.4, 0.35), 0.3, 1.0)
    dazu(s, bums(0.25, 130, 80, 0.05), 0.3, 0.6)
    return raum(s, 0.25, 0.12)


@klang("ratter", 4, -23)
def _(i):       # ein Zahn einer Holzratsche
    s = holz(960 * 1.05 ** i, 0.009, 1.0, 0.07)
    return dazu(s, holz(1500, 0.005, 0.7, 0.04), 0.009, 0.4)


@klang("rumpel", 3, -20)
def _(i):       # Rad rollt über Wurzeln
    s = filter_(rauschen(0.75, 40, 320), band(50, 300)) * (1 + weich(0.75, 14)) * bogen(int(0.75 * SR), [(0, 0), (0.05, 1), (0.6, 0.7), (1, 0)])
    for k in range(5):
        a = 0.04 + k * 0.12 + u(0, 0.04)
        dazu(s, bums(0.16, u(120, 150), 70, 0.03), a, u(0.5, 1.0))
        dazu(s, holz(u(260, 420), 0.02, 0.5, 0.12), a + 0.004, u(0.3, 0.7))
    return raum(s, 0.2, 0.08)


@klang("ritsch", 4, -21)
def _(i):       # ein Zug mit der Handsäge: Zähne greifen einzeln, Brett singt leise mit
    sek = 0.34
    n = int(sek * SR)
    zug = bogen(n, [(0, 0), (0.15, 0.8), (0.6, 1), (1, 0)])
    ph = np.cumsum(130 + 170 * zug) / SR
    zahn = np.exp(-((ph % 1.0)) * 5.0)
    s = rauschen(sek, 900, 7000) * zahn * zug * 1.6
    s += filter_(rauschen(sek, 250, 900), lambda f: 1 / (1 + ((f - 430 - 25 * i) / 60) ** 2)) * zug * 1.4
    return raum(s, 0.15, 0.08)


@klang("fass", 2, -18)
def _(i):       # leeres Fass
    s = moden(0.6, [(104 + 9 * i, 0.09, 0.7), (187, 0.10, 0.9), (292, 0.08, 0.8), (455, 0.05, 0.6), (730, 0.03, 0.4)])  # Dauben und Eisenreifen: hohl, nicht wie eine Trommel
    return raum(dazu(s, knall(0.03, 0.006, 300, 3000), 0, 0.6), 0.3, 0.15)


@klang("wuerfel", 3, -20)
def _(i):       # Würfel im Holzbecher, dann auf dem Tisch
    s = leer(0.95)
    t = 0.0
    while t < 0.5:
        dazu(s, holz(u(1100, 1700), 0.008, 1.0, 0.06), t, u(0.3, 0.8)); t += u(0.025, 0.06)
    p, d = 0.56, 0.11
    for k in range(5):
        dazu(s, holz(u(700, 1200), 0.014, 1.0, 0.1), p, 0.85 ** k); p += d; d *= 0.66
    return raum(s, 0.2, 0.1)


# ================================================================ Stein, Erde, Schnee

@klang("stein", 4, -17)
def _(i):       # Hacke auf Stein: kurz, hart, ein paar Splitter
    s = moden(0.3, [(u(1900, 2300), 0.018, 0.5), (u(3300, 3900), 0.012, 0.45), (u(680, 820), 0.016, 0.8), (5200, 0.006, 0.4)])
    dazu(s, knall(0.05, 0.005, 1200, 11000), 0, 1.2)
    dazu(s, bums(0.12, 190, 110, 0.02), 0, 0.5)
    for _ in range(5):
        dazu(s, moden(0.03, [(u(2500, 6000), 0.004, 1)]) + knall(0.03, 0.002, 3000, 0) * 0.4, u(0.05, 0.27), u(0.05, 0.25))
    return raum(s, 0.25, 0.1)


@klang("erz", 3, -18)
def _(i):       # Erzbrocken springt heraus: Stein und ein kleiner Glanz
    s = np.concatenate([K["stein"][0](i), leer(0.35)])
    dazu(s, moden(0.6, [(2637 * 1.12 ** i, 0.16, 0.35), (4186 * 1.12 ** i, 0.09, 0.2), (6100, 0.05, 0.12)]), 0.03)
    return s


@klang("erde", 4, -20)
def _(i):       # Spaten sticht, Krümel fallen
    s = rauschen(0.55, 250, 3200) * bogen(int(0.55 * SR), [(0, 0), (0.05, 1), (0.22, 0.35), (0.4, 0.12), (1, 0)])
    dazu(s, bums(0.15, 130, 75, 0.03), 0.02, 0.6)
    dazu(s, koerner(0.4, 26, lambda k: knall(0.012, 0.002, 700, 5000)), 0.12, 0.7)
    return s


@klang("schnee", 4, -21)
def _(i):       # Schnee gibt nach: viele kleine Kristalle brechen
    s = leer(0.3)
    for _ in range(70):
        dazu(s, knall(0.01, 0.0016, 1800, 9000), u(0, 0.18) ** 0.9, u(0.1, 0.8))
    s += rauschen(0.3, 300, 1400) * bogen(len(s), [(0, 0), (0.1, 0.8), (0.5, 0.25), (1, 0)])
    return dazu(s, bums(0.12, 110, 70, 0.03), 0, 0.35)


@klang("step_gras", 5, -27)
def _(i):
    sek = 0.2
    s = rauschen(sek, 900, 6500) * bogen(int(sek * SR), [(0, 0), (0.12, 1), (0.35, 0.3), (0.55, 0.5), (1, 0)])
    dazu(s, koerner(0.16, 16, lambda k: knall(0.01, 0.0015, 2500, 0)), 0, 0.8)
    return dazu(s, bums(0.12, u(95, 120), 65, 0.025), 0.005, 0.55)


@klang("step_erde", 5, -26)
def _(i):
    s = bums(0.2, u(125, 150), 75, 0.028) * 0.9
    dazu(s, rauschen(0.2, 350, 2600) * bogen(int(0.2 * SR), [(0, 0), (0.06, 1), (0.3, 0.2), (1, 0)]), 0, 0.8)
    return dazu(s, koerner(0.14, 9, lambda k: knall(0.012, 0.002, 1000, 6000)), 0.03, 0.7)


@klang("step_holz", 5, -25)
def _(i):
    s = holz(u(150, 185), 0.035, 0.35, 0.25)
    dazu(s, bums(0.15, 120, 78, 0.03), 0, 0.7)
    return dazu(s, holz(u(300, 380), 0.02, 0.4, 0.15), u(0.05, 0.075), 0.3)


@klang("step_schnee", 5, -26)
def _(i):
    return K["schnee"][0](i)[: int(0.26 * SR)]


@klang("step_sand", 4, -28)
def _(i):
    s = rauschen(0.22, 700, 3600) * bogen(int(0.22 * SR), [(0, 0), (0.35, 1), (0.6, 0.6), (1, 0)])
    return dazu(s, bums(0.1, 90, 60, 0.02), 0.01, 0.5)


@klang("step_stein", 4, -26)
def _(i):
    s = moden(0.14, [(u(420, 520), 0.014, 0.8), (u(1200, 1500), 0.007, 0.5), (2600, 0.004, 0.3)])
    dazu(s, bums(0.1, 140, 90, 0.02), 0, 0.6)
    return dazu(s, koerner(0.08, 5, lambda k: knall(0.008, 0.0015, 2500, 0)), 0.02, 0.5)


# ================================================================ Wasser

@klang("platsch", 4, -18)
def _(i):       # etwas Schweres fällt ins Wasser: Schlag, Krone, dann blubbert es zu
    s = leer(0.95)
    dazu(s, bums(0.2, 210, 70, 0.045), 0, 0.8)
    dazu(s, rauschen(0.8, 500, 6000) * bogen(int(0.8 * SR), [(0, 0), (0.02, 1), (0.15, 0.55), (0.3, 0.35), (1, 0)]), 0, 0.9)
    for k in range(16):
        dazu(s, blase(u(280, 900), u(0.05, 0.12), u(2, 5)), 0.05 + u(0, 0.6), u(0.12, 0.5))
    return s


@klang("plumps", 3, -20)
def _(i):       # weicher Fall auf den Waldboden
    s = bums(0.45, 125 - 8 * i, 52, 0.07)
    dazu(s, rauschen(0.4, 150, 1600) * bogen(int(0.4 * SR), [(0, 0), (0.03, 1), (0.2, 0.25), (1, 0)]), 0, 0.8)
    dazu(s, koerner(0.35, 18, lambda k: knall(0.012, 0.002, 1200, 7000)), 0.05, 0.5)
    return s


@klang("spritz", 4, -21)
def _(i):       # Spritzer: viele kleine Tropfen
    s = rauschen(0.5, 500, 3800) * bogen(int(0.5 * SR), [(0, 0), (0.05, 0.8), (0.2, 0.2), (1, 0)])
    for k in range(26):
        dazu(s, blase(u(600, 2000), u(0.03, 0.07), u(3, 9)), u(0.0, 0.40), u(0.3, 0.9))
    return s


@klang("blubber", 3, -21)
def _(i):       # Topf kocht
    s = leer(1.1)
    for k in range(17):
        dazu(s, blase(u(150, 420), u(0.07, 0.16), u(1.5, 4)), u(0, 0.95), u(0.3, 1.0))
    s += rauschen(1.1, 800, 3000) * 0.05
    return s


@klang("z_tropf", 4, -23)
def _(i):       # ein Tropfen in einer Pfütze
    s = leer(0.5)
    dazu(s, knall(0.01, 0.001, 2500, 0), 0, 0.3)
    dazu(s, blase(780 * 1.13 ** i, 0.16, 4.5), 0.012, 1.0)
    dazu(s, blase(1250 * 1.1 ** i, 0.07, 6), 0.1, 0.25)
    return raum(s, 0.7, 0.35)


@klang("schluck", 2, -21)
def _(i):       # austrinken
    s = leer(0.75)
    for k in range(3):
        dazu(s, blase(210 + 25 * k, 0.12, 5) + 0.3 * rauschen(0.12, 300, 1500) * bogen(int(0.12 * SR), [(0, 0), (0.3, 1), (1, 0)]), k * 0.22, 1.0)
    return s


@klang("angel", 2, -22)
def _(i):       # Leine surrt, Schwimmer fällt ins Wasser
    s = leer(1.0)
    t = zeit(0.45)
    sur = np.sin(2 * np.pi * np.cumsum(420 - 230 * t / 0.45) / SR) ** 9 * rauschen(0.45, 1200, 7000) * 3
    dazu(s, sur * bogen(len(t), [(0, 0), (0.15, 1), (1, 0.1)]))
    dazu(s, blase(420, 0.12, 4), 0.5, 1.0)
    return dazu(s, K["spritz"][0](i), 0.5, 0.35)


# ================================================================ Luft, Stoff, Papier, Feuer

@klang("wusch", 4, -21)
def _(i):       # etwas fliegt vorbei: schnell da, schnell weg
    sek = 0.42 + 0.05 * i
    n = int(sek * SR)
    x = np.linspace(0, 1, n)
    roh = S.RNG.normal(size=n)
    s = np.zeros(n)
    for f, a, b in [(420, 0.3, 0.16), (900, 0.42, 0.15), (1800, 0.5, 0.13), (3300, 0.52, 0.1)]:   # die Mitte wandert hoch und wieder runter
        s += filter_(roh, lambda q, f=f: 1 / (1 + ((q - f) / (f * 0.4)) ** 2)) * np.exp(-((x - a) / b) ** 2)
    return s


@klang("schwung", 3, -22)
def _(i):       # lange Bö: ein Riese, ein Ast, ein Segel
    n = int(1.5 * SR)
    s = rauschen(1.5, 160, 900) * (1 + 0.4 * weich(1.5, 6)) * bogen(n, [(0, 0), (0.35, 0.7), (0.5, 1), (0.7, 0.4), (1, 0)])
    return s + rauschen(1.5, 1200, 4500) * bogen(n, [(0, 0), (0.42, 0.1), (0.52, 0.5), (0.68, 0.1), (1, 0)])


@klang("raschel", 5, -23)
def _(i):       # Laub: trockene Blätter reiben aneinander, keins wie das andere
    s = leer(0.6)
    for k in range(60):
        l = u(0.01, 0.035)
        x = rauschen(l, u(1500, 3000), u(6000, 11000)) * bogen(int(l * SR), [(0, 0), (0.2, 1), (1, 0)])
        dazu(s, x, u(0, 1) ** 1.4 * 0.5, u(0.1, 1.0))
    return s


@klang("papier", 4, -23)
def _(i):       # eine Seite umblättern
    s = leer(0.5)
    n = int(0.42 * SR)
    dazu(s, rauschen(0.42, 2200, 9000) * (0.6 + 0.6 * np.abs(weich(0.42, 70))) * bogen(n, [(0, 0), (0.15, 0.5), (0.55, 1), (0.7, 0.2), (1, 0)]))
    dazu(s, knall(0.05, 0.007, 500, 4000), 0.3, 0.8)
    for k in range(9):
        dazu(s, knall(0.008, 0.001, 3000, 0), u(0.02, 0.4), u(0.2, 0.6))
    return s


@klang("stoff", 3, -23)
def _(i):       # Tuch schlägt aus: Fahne, Hose, Vorhang
    s = leer(0.45)
    for a, v in [(0.0, 0.7), (0.13, 1.0), (0.24, 0.5)][: 2 + (i % 2)]:
        dazu(s, rauschen(0.16, 250, 2600) * bogen(int(0.16 * SR), [(0, 0), (0.15, 1), (0.4, 0.3), (1, 0)]), a, v)
        dazu(s, bums(0.1, 160, 90, 0.02), a + 0.01, 0.4 * v)
    return s


@klang("zisch", 3, -21)
def _(i):       # Dampf oder Glut im Wasser
    s = rauschen(0.9, 2200 + 300 * i, 11000) * bogen(int(0.9 * SR), [(0, 0), (0.03, 1), (0.25, 0.55), (0.6, 0.2), (1, 0)])
    return s * (1 + 0.35 * weich(0.9, 45))


@klang("dampf", 2, -20)
def _(i):
    s = rauschen(1.6, 700, 7000) * bogen(int(1.6 * SR), [(0, 0), (0.05, 1), (0.3, 0.6), (1, 0)])
    return s * (1 + 0.3 * weich(1.6, 30))


@klang("balg", 3, -22)
def _(i):       # Blasebalg: Leder, Luft, kleines Ventil
    s = rauschen(0.6, 180, 1300) * bogen(int(0.6 * SR), [(0, 0), (0.2, 0.8), (0.55, 1), (1, 0)])
    dazu(s, K["creak"][0](2)[: int(0.3 * SR)], 0.02, 0.18)
    return dazu(s, holz(330, 0.02, 0.4, 0.12), 0.0, 0.5)


@klang("pusten", 2, -22)
def _(i):
    s = rauschen(0.8, 400, 3500) * bogen(int(0.8 * SR), [(0, 0), (0.08, 1), (0.4, 0.6), (1, 0)])
    return s + rauschen(0.8, 5000, 9000) * bogen(int(0.8 * SR), [(0, 0), (0.05, 0.5), (0.3, 0.1), (1, 0)])


@klang("z_wind", 2, -25)
def _(i):       # Bö im Wald
    n = int(2.6 * SR)
    s = rauschen(2.6, 120, 700) * bogen(n, [(0, 0), (0.4, 1), (0.65, 0.7), (1, 0)]) * (1 + 0.4 * weich(2.6, 3))
    pf = filter_(S.RNG.normal(size=n), lambda f: 1 / (1 + ((f - 540 - 60 * i) / 26) ** 2))
    return s + pf / np.std(pf) * 0.05 * bogen(n, [(0, 0), (0.45, 1), (0.7, 0.2), (1, 0)])


@klang("z_laub", 3, -26)
def _(i):
    s = leer(1.1)
    for k in range(45):
        dazu(s, rauschen(0.03, 2000, 8000) * bogen(int(0.03 * SR), [(0, 0), (0.2, 1), (1, 0)]), (u(0, 1) + u(0, 1)) * 0.5, u(0.1, 0.8))
    return s


# ================================================================ Metall

def glas(f, tau, sek, v=1.0):
    return moden(sek, [(f, tau, v), (f * 2.41, tau * 0.45, 0.35 * v), (f * 4.2, tau * 0.2, 0.18 * v)], streu=0)


def stab(f, sek=1.0, tau=0.35, v=1.0):
    """Daumenklavier aus Metall auf Holz: warm, klarer Ton, leises Holz am Anfang"""
    s = moden(sek, [(f, tau, 1.0), (f * 2, tau * 0.35, 0.16), (f * 5.6, tau * 0.12, 0.18), (f * 0.5, tau * 0.3, 0.12)], an=0.0015, streu=0)
    return dazu(s, holz(460, 0.012, 0.6, 0.08), 0, 0.16) * v


def muenze(f, v=1.0):
    return moden(0.5, [(f, 0.11, 0.6), (f * 1.52, 0.085, 0.6), (f * 2.17, 0.05, 0.45), (f * 2.9, 0.03, 0.3), (f * 0.52, 0.02, 0.3)], streu=0.02) * v


@klang("coin", 5, -21)
def _(i):       # zwei Münzen fallen aufeinander: Metall, keine Melodie
    s = leer(0.6)
    dazu(s, muenze(u(2350, 2900)), 0, 0.9)
    dazu(s, muenze(u(2700, 3400)), u(0.045, 0.075), 0.7)
    dazu(s, muenze(u(3000, 3600)), u(0.12, 0.17), 0.25)
    return dazu(s, holz(420, 0.012, 0.6, 0.1), 0.0, 0.35)


@klang("geldregen", 2, -22)
def _(i):       # Beutel wird ausgeschüttet
    s = leer(1.0)
    for k in range(17):
        dazu(s, muenze(u(2200, 3800)), u(0, 1) ** 1.3 * 0.6, u(0.2, 0.8))
    return raum(s, 0.2, 0.08)


@klang("kasse", 1, -21)
def _(i):       # Schublade springt auf, Glöckchen, Münzen
    s = leer(1.25)
    dazu(s, holz(190, 0.04, 0.5, 0.3), 0, 0.9)
    dazu(s, K["ratter"][0](1), 0.03, 0.5)
    dazu(s, moden(1.0, [(2093, 0.28, 0.5), (2093 * 2.76, 0.12, 0.3), (2093 * 5.4, 0.05, 0.12)], streu=0), 0.07, 0.8)
    dazu(s, K["geldregen"][0](0)[: int(0.7 * SR)], 0.16, 0.6)
    return raum(s, 0.25, 0.1)


@klang("amboss", 3, -17)
def _(i):       # Hammer auf Amboss: singt lange, aber nicht schrill
    f = 1180 * 1.03 ** i
    s = moden(1.3, [(f, 0.35, 0.5), (f * 1.83, 0.28, 0.45), (f * 2.67, 0.2, 0.35), (f * 3.9, 0.1, 0.25), (f * 0.41, 0.05, 0.6)], streu=0.01)
    dazu(s, knall(0.03, 0.003, 1500, 0), 0, 1.0)
    dazu(s, bums(0.15, 190, 105, 0.025), 0, 0.5)
    dazu(s, moden(0.6, [(f * 1.01, 0.15, 0.3), (f * 1.85, 0.1, 0.2)]), 0.13, 0.35)     # Hammer springt nach
    return raum(s, 0.3, 0.08)


@klang("scheppern", 3, -19)
def _(i):       # Blech fällt um
    s = leer(1.0)
    p, d = 0.0, 0.19
    for k in range(5):
        dazu(s, moden(0.5, [(u(480, 560), 0.06, 0.6), (u(1100, 1300), 0.07, 0.6), (u(1900, 2300), 0.05, 0.5), (u(3000, 3600), 0.03, 0.35), (u(4300, 5200), 0.02, 0.2)]) + knall(0.5, 0.005, 1000, 8000), p, 0.8 ** k)
        p += d; d *= 0.72
    return s


@klang("kette", 3, -23)
def _(i):       # Glieder einer Eisenkette
    s = leer(0.8)
    for k in range(13):
        f = u(1700, 2600)
        dazu(s, moden(0.15, [(f, 0.018, 0.6), (f * 1.7, 0.014, 0.5), (f * 2.6, 0.008, 0.35)]), k * 0.05 + u(0, 0.02), u(0.3, 0.9))
    return s


@klang("glocke", 1, -19)
def _(i):       # Handglocke mit Griff
    f = 1047
    s = moden(1.5, [(f, 0.42, 0.7), (f * 2.0, 0.3, 0.35), (f * 2.74, 0.24, 0.4), (f * 3.76, 0.14, 0.25), (f * 5.4, 0.06, 0.18), (f * 1.004, 0.4, 0.4)], streu=0)
    dazu(s, knall(0.01, 0.0015, 2000, 0), 0, 0.5)
    return dazu(s, moden(0.9, [(f, 0.25, 0.6), (f * 2.74, 0.15, 0.3), (f * 3.76, 0.08, 0.2)], streu=0), 0.19, 0.5)


@klang("bell", 1, -18)
def _(i):       # große Bronzeglocke: Schlagton, tiefer Summer, kleine Terz
    f = 392.0
    s = moden(4.0, [(f * 0.5, 1.6, 0.55), (f, 0.95, 0.7), (f * 1.19, 0.8, 0.45), (f * 1.5, 0.6, 0.3), (f * 2.0, 0.65, 0.5), (f * 2.51, 0.35, 0.25), (f * 3.01, 0.26, 0.22), (f * 4.1, 0.14, 0.15), (f * 1.003, 0.9, 0.35)], an=0.002, streu=0)
    dazu(s, knall(0.05, 0.006, 600, 5000), 0, 0.5)
    return s


@klang("boing", 3, -20)
def _(i):       # Holzlineal am Tisch: schwingt, wird schneller und leiser
    sek = 0.75
    t = zeit(sek)
    f = (88 + 14 * i) * (1 + 1.5 * (t / sek) ** 0.8)
    ph = np.cumsum(f) / SR
    puls = np.exp(-(ph % 1.0) * 6) - 0.16
    s = filter_(puls, lambda q: 1 / (1 + ((q - 420) / 260) ** 2) + 0.5 / (1 + ((q - 1500) / 500) ** 2)) * np.exp(-t / 0.2)
    return dazu(s, holz(260, 0.03, 0.6, 0.2), 0, 0.3)


@klang("kamera", 1, -22)
def _(i):       # Verschluss auf, zu, Rädchen
    s = leer(0.5)
    dazu(s, knall(0.03, 0.003, 1200, 8000) + moden(0.03, [(1500, 0.006, 0.6), (3100, 0.004, 0.4)]), 0.0, 0.8)
    dazu(s, knall(0.04, 0.004, 900, 7000) + moden(0.04, [(1100, 0.008, 0.7), (2500, 0.005, 0.4)]), 0.075, 1.0)
    for k in range(9):
        dazu(s, K["ratter"][0](k % 4), 0.17 + k * 0.026, 0.22)
    return s


@klang("prost", 3, -20)
def _(i):       # zwei Holzkrüge, es schwappt
    s = leer(0.7)
    dazu(s, holz(330 + 20 * i, 0.035, 0.6, 0.3), 0, 1.0)
    dazu(s, holz(395 + 25 * i, 0.03, 0.6, 0.3), 0.007, 0.8)
    for k in range(5):
        dazu(s, blase(u(350, 800), 0.07, 3), 0.06 + u(0, 0.3), u(0.1, 0.3))
    return raum(s, 0.25, 0.12)


@klang("ticktack", 2, -26)
def _(i):       # Uhrwerk
    s = holz(1150 if i == 0 else 860, 0.012, 1.0, 0.12)
    return dazu(s, moden(0.1, [(3400, 0.008, 0.3)]), 0, 0.6)


# ================================================================ Zauber und Meldungen: Daumenklavier, Windspiel, Holzhorn

C5 = 523.25


def note(n):
    return 440.0 * 2 ** ((n - 69) / 12)


@klang("spieluhr", 1, -20)
def _(i):       # ein einzelner Ton (C5), damit Spieluhren, Glockenpilze und Rätsel saubere Melodien spielen
    return raum(stab(C5, 1.3, 0.4) + 0.25 * glas(C5 * 2, 0.25, 1.3), 0.5, 0.12)


@klang("ping", 1, -21)
def _(i):       # Hinweis: zwei Holzzungen, Quarte hoch
    s = leer(0.9)
    dazu(s, stab(note(74), 0.8, 0.2), 0, 0.8)
    dazu(s, stab(note(79), 0.8, 0.26), 0.085, 1.0)
    return raum(s, 0.35, 0.12)


@klang("pling", 3, -23)
def _(i):       # Glasperle auf Stein
    return raum(glas([1319, 1480, 1661][i], 0.16, 0.6), 0.4, 0.15)


@klang("perfekt", 3, -22)
def _(i):       # genau getroffen: ein sattes Tock mit Glanz obendrauf
    s = leer(0.8)
    dazu(s, holz(520, 0.03, 0.7, 0.2), 0, 0.8)
    dazu(s, stab(note([79, 81, 83][i]), 0.7, 0.2), 0.012, 0.8)
    dazu(s, glas(note([91, 93, 95][i]), 0.13, 0.6), 0.05, 0.35)
    return raum(s, 0.3, 0.12)


@klang("herz", 2, -23)
def _(i):       # gestreichelt: weich, zwei Töne wie ein Kuscheln
    s = leer(1.0)
    dazu(s, stab(note(67), 0.9, 0.22), 0, 0.8)
    dazu(s, stab(note([76, 74][i]), 0.9, 0.3), 0.13, 0.8)
    return raum(filter_(s, band(0, 2600, 1)), 0.4, 0.15)


@klang("buy", 2, -21)
def _(i):       # gekauft: Münze auf den Tisch, dann drei Holzzungen (der Anfang vom Lied des Spiels)
    s = leer(1.4)
    dazu(s, K["coin"][0](i), 0, 0.5)
    for k, n in enumerate([67, 72, 79]):
        dazu(s, stab(note(n), 1.0, 0.3), 0.09 + 0.1 * k, 0.75)
        dazu(s, holz(note(n) / 2, 0.02, 0.5, 0.12), 0.09 + 0.1 * k, 0.25)
    return raum(s, 0.4, 0.12)


@klang("funkeln", 2, -24)
def _(i):       # Windspiel aus Glas und Bambus, kein Lauf nach oben
    s = leer(2.0)
    for k in range(15):
        n = [84, 86, 88, 91, 93, 96, 98][int(u(0, 7))]
        dazu(s, glas(note(n), u(0.12, 0.3), 0.9), u(0, 1) ** 1.3 * 1.0, u(0.15, 0.6))
    for k in range(6):
        dazu(s, holz(u(900, 1500), 0.02, 0.4, 0.15), u(0, 0.8), u(0.08, 0.2))
    return raum(s, 0.8, 0.25)


@klang("warnung", 1, -20)
def _(i):       # zwei tiefe Klopfer auf den hohlen Stamm
    s = leer(0.9)
    for a, f in [(0.0, 165.0), (0.2, 139.0)]:
        dazu(s, moden(0.6, [(f, 0.09, 1.0), (f * 2.7, 0.04, 0.5), (f * 5.1, 0.015, 0.3)], streu=0) + 0.6 * knall(0.6, 0.004, 500, 4000), a)
    return raum(s, 0.35, 0.15)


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


@klang("fanfare", 2, -20)
def _(i):       # Waldhorn-Ruf, der Anfang von "Hin und her": sol do sol re, und ein Akkord
    s = leer(2.6)
    for a, n, d in [(0.0, 62, 0.16), (0.16, 67, 0.16), (0.32, 62, 0.16), (0.48, 69, 0.16)]:
        dazu(s, horn(n, d + 0.05), a, 0.55)
    for n, v in [(71, 0.5), (67, 0.4), (62, 0.4), (55, 0.35)] if i == 0 else [(74, 0.5), (71, 0.35), (67, 0.4), (55, 0.35)]:
        dazu(s, horn(n, 1.15), 0.66, v)
    dazu(s, bums(0.5, 120, 65, 0.1) + 0.3 * knall(0.5, 0.02, 200, 2000), 0.66, 0.5)
    return raum(s, 0.7, 0.2)


@klang("klingel", 2, -20)
def _(i):       # gewonnen: Holzklatschen, Daumenklavier rollt auf einen Akkord
    s = leer(1.9)
    for k in range(3):
        dazu(s, holz(700 + 90 * k, 0.02, 0.9, 0.15), k * 0.075, 0.6)
    akk = [67, 74, 79, 83, 86] if i == 0 else [64, 71, 76, 79, 86]
    for k, n in enumerate(akk):
        dazu(s, stab(note(n), 1.5, 0.45), 0.24 + 0.028 * k, 0.6)
    dazu(s, K["rassel"][0](0), 0.24, 0.5)
    return raum(s, 0.5, 0.16)


# ================================================================ Band

@klang("rassel", 2, -24)
def _(i):       # Kürbis mit Kernen: erst sammeln, dann schlagen
    s = leer(0.17)
    for k in range(34):
        a = 0.02 + abs(S.RNG.normal(0, 0.016)) if k > 8 else u(0, 0.02)
        dazu(s, knall(0.02, 0.003, 3200, 0) + moden(0.02, [(u(2800, 3600), 0.004, 0.3)]), a, u(0.2, 0.7) * (1 if k > 8 else 0.3))
    return s


@klang("schelle", 1, -22)
def _(i):       # Schellenkranz
    s = leer(0.55)
    for k in range(26):
        f = u(4200, 8200)
        dazu(s, moden(0.35, [(f, u(0.03, 0.1), 0.4), (f * 1.37, 0.04, 0.3)]), abs(S.RNG.normal(0, 0.025)), u(0.2, 0.7))
    return dazu(s, knall(0.03, 0.006, 3000, 0), 0, 0.5)


@klang("becken", 1, -21, guete=5)
def _(i):       # gehämmertes Becken: hundert unharmonische Töne, die hohen kommen erst nach dem Schlag
    t = zeit(2.0)
    s = np.zeros(len(t))
    for k in range(110):
        f = 380 * (1 + k * u(0.9, 1.1)) ** 0.78
        if f < 15000:
            s += np.sin(2 * np.pi * f * u(0.98, 1.02) * t + u(0, 6.3)) * np.exp(-t / u(0.25, 0.8) * (1 + f / 9000)) * u(0.3, 1) * (1 - 0.8 * np.exp(-t * 60) * (f > 3000))
    s /= np.max(np.abs(s))
    return s + rauschen(2.0, 5000, 0) * np.exp(-t / 0.25) * 0.4


def fell(f, sek, tau, schlag, tief=1.35):
    """Trommelfell mit seinen echten Nebentönen (1 : 1,59 : 2,14 : 2,30 : 2,65)"""
    t = zeit(sek)
    kipp = 1 + (tief - 1) * np.exp(-t / 0.018)
    s = np.zeros(len(t))
    for r, a, d in [(1, 1.0, 1), (1.59, 0.45, 0.5), (2.14, 0.3, 0.35), (2.3, 0.2, 0.3), (2.65, 0.18, 0.22), (3.5, 0.1, 0.15)]:
        s += a * np.sin(2 * np.pi * np.cumsum(f * r * kipp) / SR) * np.exp(-t / (tau * d))
    s *= np.minimum(1, t / 0.0012)
    return dazu(s, knall(0.03, 0.004, 500, 5000), 0, schlag)


@klang("bongo", 1, -21.5)
def _(i):       # gestimmt auf 150 Hz
    return raum(fell(150, 0.35, 0.09, 0.8), 0.12, 0.06)


@klang("conga", 1, -21)
def _(i):       # gestimmt auf 96 Hz
    return raum(fell(96, 0.6, 0.17, 0.5, 1.25), 0.15, 0.06)


@klang("slap", 2, -22)
def _(i):
    s = fell(260, 0.2, 0.03, 2.2)
    return dazu(s, knall(0.08, 0.012, 1200, 8000), 0.001, 1.0)


@klang("marimba", 1, -17)
def _(i):       # C5, Rosenholzplatte über einem Bambusrohr
    s = moden(1.3, [(C5, 0.26, 1.0), (C5 * 3.93, 0.055, 0.26), (C5 * 9.2, 0.014, 0.12), (C5 * 1.003, 0.34, 0.25)], an=0.0018, streu=0)
    return dazu(s, holz(310, 0.012, 0.5, 0.08), 0, 0.22)


def zupfer(f, sek, hell, tau, bauch=()):
    """gezupfte Saite aus Teiltönen mit Steifheit, Zupfstelle bei einem Fünftel"""
    t = zeit(sek)
    s = np.zeros(len(t))
    for k in range(1, 26):
        fk = f * k * np.sqrt(1 + 0.00012 * k * k)
        if fk > SR * 0.45:
            break
        s += np.sin(np.pi * k * 0.2) / k ** (1.6 - 0.6 * hell) * np.sin(2 * np.pi * fk * t * 1.0 + 0.3 * k) * np.exp(-t * (1 / tau + k * (1.0 + 1.2 * (1 - hell))))
    s *= np.minimum(1, t / 0.0015)
    for b, a in bauch:
        s = s + a * filter_(s, lambda q, b=b: 1 / (1 + ((q - b) / 25) ** 2))
    return dazu(s, knall(0.02, 0.003, 400, 3500), 0, 0.12)


@klang("pluck", 1, -19)
def _(i):       # Darmsaite, A3
    return raum(zupfer(220, 1.3, 0.55, 0.5, [(105, 0.4), (210, 0.6)]), 0.2, 0.06)


@klang("kontrabass", 1, -21)
def _(i):       # A1
    return zupfer(55, 1.7, 0.45, 0.75, [(62, 0.5), (98, 1.0), (165, 0.5)])


@klang("kontrabass2", 1, -19)
def _(i):       # A2
    return zupfer(110, 1.7, 0.45, 0.6, [(98, 0.7), (165, 0.6)])


# ================================================================ Tiere

@klang("bird", 6, -23)
def _(i):       # sechs verschiedene Vögel
    s = leer(0.9)
    art = i % 6

    def ton(sek, pk, v=1.0, zitter=0, tiefe=0):
        t = zeit(sek)
        f = bogen(len(t), pk) * (1 + tiefe * np.sin(2 * np.pi * zitter * t))
        ph = 2 * np.pi * np.cumsum(f) / SR
        return (np.sin(ph) + 0.12 * np.sin(2 * ph)) * bogen(len(t), [(0, 0), (0.2, 1), (0.7, 0.8), (1, 0)]) * v
    if art == 0:
        for k in range(4):
            dazu(s, ton(0.07, [(0, 3900 - 150 * k), (1, 2900)]), k * 0.11, 1 - 0.15 * k)
    elif art == 1:
        dazu(s, ton(0.22, [(0, 2300), (0.4, 2700), (1, 2650)]), 0)
        dazu(s, ton(0.3, [(0, 2050), (1, 1950)], 1, 27, 0.05), 0.28)
    elif art == 2:
        dazu(s, ton(0.6, [(0, 4200), (1, 5000)], 1, 34, 0.16))
    elif art == 3:
        for k, f in enumerate([3100, 3500, 2800, 3900]):
            dazu(s, ton(0.09, [(0, f), (0.5, f * 1.12), (1, f * 0.95)]), k * 0.15 + u(0, 0.02))
    elif art == 4:
        dazu(s, ton(0.16, [(0, 1700), (1, 2400)]), 0); dazu(s, ton(0.35, [(0, 2500), (0.3, 1900), (1, 1750)]), 0.2)
    else:
        for k in range(7):
            dazu(s, ton(0.04, [(0, 5200), (1, 4300)]), k * 0.07, 0.5 + 0.07 * k)
    return raum(s, 0.6, 0.22)


@klang("quak", 4, -23)
def _(i):       # Frosch: Knarren aus Einzelstößen, die Schallblase klingt nach
    s = leer(0.6)
    for a, l in [(0.0, 0.19), (0.27, 0.23)][: 1 + (i % 2) or 2]:
        n = int(l * SR)
        ph = np.cumsum(bogen(n, [(0, 62 + 6 * i), (1, 95 + 8 * i)])) / SR
        st = np.exp(-(ph % 1.0) * 9) - 0.1
        x = filter_(st, lambda q: 1 / (1 + ((q - 720 - 60 * i) / 140) ** 2) + 0.8 / (1 + ((q - 1650 - 90 * i) / 220) ** 2) + 0.15)
        dazu(s, x * bogen(n, [(0, 0), (0.1, 0.7), (0.6, 1), (1, 0)]), a)
    return raum(s, 0.3, 0.12)


@klang("ente", 4, -19)
def _(i):       # näselt, fällt ab
    s = leer(0.7)
    for k in range([1, 2, 3, 2][i]):
        x = stimme(0.17 - 0.015 * k, [(0, 330 - 20 * k), (0.2, 380 - 25 * k), (1, 250)], [(0, 900, 1500, 2700), (0.4, 1150, 1900, 2900), (1, 850, 1400, 2600)], [(0, 0), (0.1, 1), (0.7, 0.7), (1, 0)], rauh=0.5, hauch=0.05, ober=30, neigung=0.35)
        dazu(s, x, k * 0.2, 1 - 0.2 * k)
    return s


@klang("huhu", 2, -20)
def _(i):       # Eule
    s = leer(1.6)
    f = 370 - 30 * i
    for a, l, h in [(0.0, 0.24, 1.0), (0.42, 0.16, 0.97), (0.62, 0.8, 1.02)]:
        t = zeit(l)
        ff = f * h * bogen(len(t), [(0, 0.93), (0.25, 1.0), (0.8, 1.0), (1, 0.9)])
        ph = 2 * np.pi * np.cumsum(ff) / SR
        x = (np.sin(ph) + 0.1 * np.sin(2 * ph) + 0.05 * np.sin(3 * ph)) * bogen(len(t), [(0, 0), (0.25, 1), (0.7, 0.9), (1, 0)])
        dazu(s, x + rauschen(l, 250, 900) * 0.12 * bogen(len(t), [(0, 0), (0.3, 1), (1, 0)]), a)
    return raum(s, 1.0, 0.35)


def affe(sek, toene, laut, rauh=0.25):
    return stimme(sek, toene, [(0, 600, 1500, 3000), (0.5, 850, 1750, 3200), (1, 500, 1200, 2900)], laut, rauh=rauh, hauch=0.08, ober=22, neigung=0.7)


@klang("kicher", 5, -21)
def _(i):       # Affe lacht: kurze Ausatmer, jeder etwas tiefer
    n = [5, 4, 6, 3, 5][i]
    s = leer(0.15 * n + 0.15)
    f = u(620, 820)
    for k in range(n):
        l = u(0.07, 0.095)
        dazu(s, affe(l, [(0, f * 0.8), (0.3, f * 1.15), (1, f * 0.85)], [(0, 0), (0.25, 1), (1, 0)]), k * 0.13 + u(0, 0.015), 1 - 0.1 * k)
        dazu(s, rauschen(0.04, 1200, 5000) * bogen(int(0.04 * SR), [(0, 0), (0.4, 1), (1, 0)]), k * 0.13 + 0.085, 0.12)
        f *= 0.95
    return s


@klang("schnatter", 4, -20)
def _(i):       # Affe schimpft
    s = leer(0.75)
    t = 0.0
    while t < 0.6:
        l = u(0.045, 0.085)
        f = u(430, 760)
        dazu(s, affe(l, [(0, f), (1, f * u(0.7, 1.3))], [(0, 0), (0.2, 1), (1, 0)], 0.6), t, u(0.5, 1.0))
        t += l + u(0.01, 0.04)
    return s


@klang("huiii", 3, -20)
def _(i):       # Affe fliegt durch die Luft
    return raum(affe(1.15, [(0, 480), (0.18, 700 + 60 * i), (0.6, 980 + 70 * i), (1, 560)], [(0, 0), (0.1, 0.9), (0.7, 1), (1, 0)], 0.1), 0.4, 0.15)


@klang("quiek", 4, -21)
def _(i):       # Ferkel
    s = leer(0.6)
    for k in range(1 + i % 2):
        f = u(850, 1050)
        dazu(s, stimme(0.2 + 0.06 * (i == 0), [(0, f), (0.3, f * 1.45), (1, f * 0.9)], [(0, 900, 2300, 3600), (1, 1100, 2700, 3900)], [(0, 0), (0.12, 1), (0.7, 0.8), (1, 0)], rauh=0.45, hauch=0.1, ober=14, neigung=0.5), k * 0.26)
    return s


@klang("grunz", 4, -18)
def _(i):       # schnarchendes Einatmen durch die Schnauze
    s = leer(0.6)
    for k in range(1 + i % 2):
        l = 0.22 + 0.03 * i
        x = stimme(l, [(0, 68), (0.5, 88), (1, 60)], [(0, 380, 900, 2200), (0.5, 520, 1150, 2300), (1, 350, 850, 2100)], [(0, 0), (0.2, 1), (0.8, 0.8), (1, 0)], rauh=0.9, hauch=0.25, ober=40, neigung=0.5)
        dazu(s, x, k * 0.27, 1 - 0.25 * k)
    return s


@klang("schnurr", 1, -22)
def _(i):       # Katze: 25 Stöße je Sekunde, ein- und ausatmen
    sek = 2.2
    t = zeit(sek)
    ph = np.cumsum(25 + 1.5 * weich(sek, 3)) / SR
    st = np.exp(-(ph % 1.0) * 5)
    atem = 0.55 + 0.45 * np.sin(2 * np.pi * t / sek * 2 - 1.2)
    s = rauschen(sek, 90, 520) * st * atem + filter_(st, band(40, 160)) * atem * 0.5
    return s * bogen(len(t), [(0, 0), (0.1, 1), (0.88, 1), (1, 0)])


@klang("summ", 1, -25)
def _(i):       # Bienen: drei kommen näher und fliegen weiter
    sek = 1.9
    s = leer(sek)
    for f, a, b in [(215, 0.35, 0.3), (236, 0.55, 0.25), (187, 0.7, 0.3)]:
        n = len(s)
        x = np.linspace(0, 1, n)
        ph = np.cumsum(f * (1 + 0.05 * weich(sek, 6) - 0.05 * (x - a))) / SR
        s += filter_((ph % 1.0) * 2 - 1, band(180, 2600, 1)) * np.exp(-((x - a) / b) ** 2) * (1 + 0.2 * weich(sek, 25))
    return s * bogen(len(s), [(0, 0), (0.08, 1), (0.9, 1), (1, 0)])


@klang("specht", 3, -19)
def _(i):       # Trommelwirbel am hohlen Ast, wird schneller und leiser
    s = leer(1.1)
    t, d = 0.0, 0.066
    k = 0
    while t < 0.85:
        dazu(s, holz(640 + 70 * i, 0.016, 0.8, 0.1), t, np.exp(-k * 0.09) * min(1, 0.6 + 0.2 * k))
        t += d; d *= 0.965; k += 1
    return raum(s, 0.7, 0.25)


@klang("fledermaus", 3, -25)
def _(i):       # Flattern und Fiepsen
    s = leer(0.8)
    for k in range(11):
        dazu(s, rauschen(0.04, 200, 1800) * bogen(int(0.04 * SR), [(0, 0), (0.3, 1), (1, 0)]), k * 0.065 + u(0, 0.01), u(0.3, 0.7))
    for k in range(4):
        t = zeit(0.03)
        dazu(s, np.sin(2 * np.pi * np.cumsum(7200 - 3300 * t / 0.03) / SR) * np.sin(np.pi * t / 0.03), u(0, 0.7), 0.35)
    return s


@klang("huhn", 3, -20)
def _(i):       # gack gack
    s = leer(0.9)
    for k in range([2, 3, 4][i]):
        lang = k == [1, 2, 3][i]
        l = 0.28 if lang else 0.085
        dazu(s, stimme(l, [(0, 420), (0.35, 640 if lang else 500), (1, 380)], [(0, 700, 1500, 2700), (0.4, 1000, 1900, 3000), (1, 700, 1500, 2700)], [(0, 0), (0.1, 1), (1, 0)], rauh=0.4, hauch=0.06, ober=20, neigung=0.6), k * 0.17, 1.0 if lang else 0.6)
    return s


@klang("tapir", 2, -20)
def _(i):       # pfeift durch den Rüssel
    s = leer(0.8)
    x = stimme(0.5, [(0, 900), (0.25, 1350 + 120 * i), (0.8, 1150), (1, 800)], [(0, 1100, 2400, 3500), (1, 1100, 2400, 3500)], [(0, 0), (0.15, 1), (0.8, 0.8), (1, 0)], rauh=0.15, hauch=0.3, ober=6, neigung=1.8)
    dazu(s, x)
    return dazu(s, rauschen(0.12, 300, 1600) * bogen(int(0.12 * SR), [(0, 0), (0.3, 1), (1, 0)]), 0.55, 0.6)


@klang("kapi", 3, -22)
def _(i):       # Wasserschwein: glucksen und ein kleiner Pieps
    s = leer(0.7)
    for k in range(4):
        dazu(s, stimme(0.06, [(0, 150), (1, 210)], [(0, 500, 1000, 2400), (1, 600, 1300, 2500)], [(0, 0), (0.3, 1), (1, 0)], rauh=0.3, ober=30, neigung=0.8), k * 0.085, 0.5 + 0.12 * k)
    t = zeit(0.16)
    ph = 2 * np.pi * np.cumsum(bogen(len(t), [(0, 1500), (0.5, 2100 + 150 * i), (1, 1800)])) / SR
    return dazu(s, (np.sin(ph) + 0.2 * np.sin(2 * ph)) * np.sin(np.pi * t / 0.16), 0.38, 0.35)


@klang("z_grille", 3, -27)
def _(i):       # Grille: Zähne über die Flügelkante
    s = leer(0.75)
    f = 3900 + 280 * i
    for k in range(4):
        t = zeit(0.085)
        dazu(s, np.sin(2 * np.pi * f * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 95 * t)) * np.sin(np.pi * t / 0.085), k * 0.16, 0.6 + 0.12 * k)
    return s


@klang("kuckuck", 1, -19)
def _(i):       # Holzpfeifen mit Blasebalg
    s = leer(1.1)
    for a, l, f in [(0.0, 0.26, 659.3), (0.38, 0.4, 523.3)]:
        t = zeit(l)
        ph = 2 * np.pi * f * t
        x = (np.sin(ph) + 0.14 * np.sin(3 * ph) + 0.05 * np.sin(5 * ph)) * bogen(len(t), [(0, 0), (0.12, 1), (0.8, 0.95), (1, 0)])
        dazu(s, x + rauschen(l, 500, 2600) * 0.12 * bogen(len(t), [(0, 0.5), (0.15, 1), (1, 0.4)]), a)
        dazu(s, holz(700, 0.01, 0.8, 0.06), a, 0.25)
    return raum(s, 0.4, 0.12)


# ================================================================ Menschen

@klang("klatsch", 3, -19)
def _(i):       # zwei Hände
    s = leer(0.25)
    dazu(s, knall(0.2, 0.012, 700, 4200), 0, 1.2)
    dazu(s, knall(0.2, 0.02, 300, 1500), 0.0025, 0.7)
    dazu(s, moden(0.1, [(u(950, 1300), 0.008, 0.6)]), 0)
    return raum(s, 0.2, 0.12)


@klang("applaus", 1, -20)
def _(i):       # zwanzig Paar Hände
    s = leer(3.0)
    for p in range(20):
        t, d, f = u(0, 0.4), u(0.2, 0.32), u(900, 1700)
        while t < 2.6:
            dazu(s, knall(0.05, u(0.007, 0.014), f * 0.6, f * 3), t, u(0.3, 0.8) * min(1, (2.9 - t)))
            t += d * u(0.9, 1.1)
    return raum(s, 0.4, 0.15) * bogen(len(raum(s, 0.4, 0.15)), [(0, 0.3), (0.12, 1), (0.6, 0.8), (1, 0)])


@klang("ausruf", 2, -19)
def _(i):       # Marktschreier ohne Worte: "Ho-olz! Ho-olz!"
    s = leer(1.3)
    for k, (a, l, f) in enumerate([(0.0, 0.42, 165), (0.6, 0.55, 185)]):
        f *= 1 + 0.12 * i
        x = stimme(l, [(0, f * 0.9), (0.25, f * 1.25), (0.7, f * 1.1), (1, f * 0.75)], [(0, 350, 750, 2500), (0.15, 520, 880, 2600), (0.7, 480, 900, 2600), (0.85, 330, 1500, 2500), (1, 320, 1700, 2500)], [(0, 0), (0.08, 1), (0.75, 0.9), (1, 0)], rauh=0.12, hauch=0.05)
        dazu(s, rauschen(0.06, 600, 3000) * bogen(int(0.06 * SR), [(0, 0), (0.5, 1), (1, 0)]), a, 0.4)
        dazu(s, x, a + 0.03)
        dazu(s, rauschen(0.1, 3500, 9000) * bogen(int(0.1 * SR), [(0, 0), (0.3, 1), (1, 0)]), a + l, 0.25)
    return raum(s, 0.4, 0.12)


@klang("pfiff", 2, -21)
def _(i):       # auf zwei Fingern: hoch, Kippe, runter
    sek = 0.85
    t = zeit(sek)
    f = bogen(len(t), [(0, 1500), (0.16, 2700 + 120 * i), (0.3, 2500), (0.36, 1900), (0.6, 2850 + 120 * i), (0.85, 2700), (1, 1700)]) * (1 + 0.012 * weich(sek, 30))
    ph = 2 * np.pi * np.cumsum(f) / SR
    v = bogen(len(t), [(0, 0), (0.05, 1), (0.28, 0.9), (0.34, 0.15), (0.42, 1), (0.85, 0.8), (1, 0)])
    return raum((np.sin(ph) + 0.08 * np.sin(2 * ph) + 0.10 * filter_(rauschen(sek, 1500, 5000), band(1500, 5000))) * v, 0.6, 0.18)


@klang("trillerpfeife", 2, -21)
def _(i):       # Kugel aus Kork in einer Holzpfeife
    sek = [0.55, 0.9][i]
    t = zeit(sek)
    dreh = np.sin(2 * np.pi * np.cumsum(33 + 5 * weich(sek, 5)) / SR)
    ph = 2 * np.pi * np.cumsum(2350 + 170 * dreh) / SR
    ph2 = 2 * np.pi * np.cumsum(2790 + 150 * dreh) / SR
    return raum((np.sin(ph) + 0.6 * np.sin(ph2) + 0.25 * rauschen(sek, 1800, 6000)) * (0.65 + 0.35 * dreh) * bogen(len(t), [(0, 0), (0.05, 1), (0.85, 0.9), (1, 0)]), 0.3, 0.1)


@klang("biss", 4, -20)
def _(i):       # reinbeißen, kauen
    s = leer(0.5)
    for a, v in [(0.0, 1.0), (0.2, 0.5), (0.34, 0.35)]:
        for k in range(14):
            dazu(s, knall(0.02, u(0.001, 0.004), u(600, 1800), 8000), a + u(0, 0.06), v * u(0.2, 0.9))
        dazu(s, bums(0.08, 190, 120, 0.015), a, 0.4 * v)
    return s


@klang("husten", 2, -20)
def _(i):
    s = leer(0.8)
    for k in range(2 + i):
        dazu(s, stimme(0.17, [(0, 190), (1, 110)], [(0, 700, 1300, 2600), (1, 450, 1000, 2400)], [(0, 0), (0.06, 1), (0.35, 0.4), (1, 0)], rauh=0.8, hauch=0.8, ober=30, neigung=0.8), k * 0.25, 1 - 0.2 * k)
    return s


@klang("feuerzeug", 1, -23)
def _(i):       # Rädchen, Funke, Flamme
    s = leer(0.5)
    dazu(s, rauschen(0.05, 3000, 0) * np.abs(np.sin(2 * np.pi * 90 * zeit(0.05))), 0.0, 1.0)
    dazu(s, moden(0.05, [(2800, 0.006, 0.6)]), 0.045)
    return dazu(s, rauschen(0.35, 200, 1500) * bogen(int(0.35 * SR), [(0, 0), (0.12, 1), (0.4, 0.3), (1, 0)]), 0.07, 0.7)


@klang("ziehen", 1, -25)
def _(i):
    s = rauschen(0.7, 1200, 5000) * bogen(int(0.7 * SR), [(0, 0), (0.4, 1), (1, 0)])
    return dazu(s, koerner(0.6, 14, lambda k: knall(0.01, 0.0015, 2500, 0)), 0.05, 0.6)


# ================================================================ Groß und laut

@klang("bumm", 3, -16)
def _(i):       # Sprengung: Druck, Grollen, Brocken
    s = leer(1.6)
    dazu(s, bums(1.2, 120, 38 + 3 * i, 0.22, 0.05), 0, 1.0)
    dazu(s, rauschen(1.5, 50, 900) * bogen(int(1.5 * SR), [(0, 0), (0.01, 1.4), (0.12, 0.6), (0.4, 0.2), (1, 0)]))
    dazu(s, knall(0.1, 0.01, 800, 7000), 0, 0.8)
    dazu(s, koerner(1.1, 22, lambda k: bums(0.08, u(120, 260), 90, 0.012) + 0.5 * knall(0.08, 0.004, 700, 5000)), 0.15, 0.35)
    return raum(s, 0.8, 0.2, 2500)


@klang("fall", 3, -18)
def _(i):       # etwas Großes kippt und schlägt auf
    s = leer(1.7)
    for k in range(13):
        a = 0.55 * (1 - (1 - k / 13) ** 1.6)
        dazu(s, knall(0.03, 0.004, 700, 7000) + moden(0.03, [(u(400, 900), 0.008, 0.8)]), a, 0.3 + 0.03 * k)
    dazu(s, rauschen(0.75, 500, 3500) * bogen(int(0.75 * SR), [(0, 0), (0.8, 1), (1, 0)]), 0, 0.5)
    dazu(s, bums(0.8, 105, 46, 0.14), 0.72, 1.3)
    dazu(s, rauschen(0.9, 80, 1500) * bogen(int(0.9 * SR), [(0, 0), (0.02, 1), (0.2, 0.3), (1, 0)]), 0.72, 1.0)
    dazu(s, K["raschel"][0](i), 0.8, 0.6)
    return raum(s, 0.5, 0.14, 3000)


@klang("donner", 3, -17)
def _(i):       # Blitz reißt, dann rollt es davon
    s = leer(4.2)
    if i < 2:
        for k in range(20):
            dazu(s, knall(0.05, 0.007, 500, 9000), u(0, 0.16), u(0.3, 1.0))
    n = int(4.0 * SR)
    r = rauschen(4.0, 28, 220) * (1 + 0.9 * weich(4.0, 5)) * bogen(n, [(0, 0), (0.04, 1), (0.2, 0.8), (0.35, 0.9), (0.6, 0.35), (1, 0)])
    dazu(s, r, 0.05, 1.7)
    return dazu(s, rauschen(3.0, 200, 900) * (1 + weich(3.0, 7)) * bogen(int(3.0 * SR), [(0, 0), (0.05, 1), (0.3, 0.3), (1, 0)]), 0.05, 0.5)


@klang("rakete", 2, -21)
def _(i):       # Feuerwerk steigt
    n = int(1.1 * SR)
    s = rauschen(1.1, 900, 6000) * bogen(n, [(0, 0), (0.04, 1), (0.6, 0.5), (1, 0)]) * (1 + 0.3 * weich(1.1, 60))
    ph = 2 * np.pi * np.cumsum(bogen(n, [(0, 1100), (1, 2300 + 200 * i)]) * (1 + 0.01 * weich(1.1, 40))) / SR
    return s + 0.12 * np.sin(ph) * bogen(n, [(0, 0), (0.3, 1), (1, 0)])


@klang("feuerwerk", 3, -17)
def _(i):       # Knall am Himmel, dann knistert es
    s = leer(2.0)
    dazu(s, bums(0.6, 160, 58, 0.09, 0.02), 0, 1.1)
    dazu(s, knall(0.4, 0.05, 150, 3500), 0, 1.0)
    for k in range(80 if i else 45):
        dazu(s, knall(0.012, u(0.001, 0.003), 2500, 0), 0.22 + (u(0, 1) + u(0, 1)) * 0.6, u(0.05, 0.3))
    return raum(s, 1.2, 0.3, 2800)


@klang("z_grollen", 2, -22)
def _(i):       # tief unter der Erde
    s = rauschen(2.2, 26, 130) * (1 + 0.8 * weich(2.2, 8)) * bogen(int(2.2 * SR), [(0, 0), (0.3, 1), (0.6, 0.8), (1, 0)])
    return s + koerner(2.2, 12, lambda k: bums(0.1, u(90, 150), 60, 0.02)) * 0.25


@klang("sz_horn", 1, -18)
def _(i):       # Riesenhorn: drei Männer hoch, zwei Töne
    s = leer(3.0)
    dazu(s, horn(43, 2.7, 1.0, 0.7)); dazu(s, horn(50, 2.3, 0.35), 0.35); dazu(s, horn(31, 2.7, 0.7, 0.5))
    return raum(s, 1.4, 0.3, 2500)


@klang("sz_wal", 2, -18)
def _(i):       # Wolkenwal: gleitet, knarrt, antwortet sich selbst
    s = leer(4.0)
    pk = [[(0, 130), (0.25, 210), (0.5, 175), (0.8, 260), (1, 150)], [(0, 230), (0.3, 160), (0.6, 280), (1, 120)]][i]
    dazu(s, stimme(2.8, pk, [(0, 300, 700, 1800), (0.5, 450, 950, 2000), (1, 280, 650, 1700)], [(0, 0), (0.2, 1), (0.8, 0.8), (1, 0)], rauh=0.08, hauch=0.03, ober=12, neigung=1.5))
    dazu(s, stimme(1.2, [(0, 360), (0.5, 520), (1, 420)], [(0, 500, 1100, 2000), (1, 600, 1200, 2100)], [(0, 0), (0.3, 1), (1, 0)], ober=6, neigung=1.8), 2.4, 0.3)
    return raum(s, 2.0, 0.55, 2500)


@klang("sz_schnarch", 2, -23)
def _(i):       # Riese schnarcht: Gaumen flattert, dann pfeift er aus
    s = leer(2.6)
    dazu(s, stimme(1.35, [(0, 46), (0.6, 62 + 6 * i), (1, 50)], [(0, 300, 800, 2000), (0.6, 480, 1150, 2200), (1, 320, 800, 2000)], [(0, 0), (0.35, 0.7), (0.8, 1), (1, 0)], rauh=0.9, hauch=0.3, ober=50, neigung=0.5))
    n = int(1.0 * SR)
    p = filter_(S.RNG.normal(size=n), lambda f: 1 / (1 + ((f - 1050) / 45) ** 2))
    dazu(s, p / np.std(p) * 0.06 * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 1.55)
    return dazu(s, rauschen(1.0, 300, 2200) * bogen(n, [(0, 0), (0.25, 0.5), (1, 0)]), 1.5, 0.5)


@klang("gast_schnarch", 2, -26)
def _(i):       # Gast schnarcht im Bett: erst schnurrt der Gaumen, dann pfeift es leise durch die Zähne
    s = leer(2.5)
    dazu(s, stimme(1.1, [(0, 88), (0.6, 112 + 10 * i), (1, 92)], [(0, 380, 1100, 2300), (0.6, 560, 1400, 2500), (1, 400, 1100, 2300)], [(0, 0), (0.4, 0.6), (0.85, 1), (1, 0)], rauh=0.8, hauch=0.35, ober=26, neigung=0.9))
    t = zeit(0.85)
    f = 760 + 130 * i - 170 * t / 0.85 + 14 * np.sin(2 * np.pi * 6 * t)
    dazu(s, np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.16 * bogen(len(t), [(0, 0), (0.25, 1), (0.7, 0.6), (1, 0)]), 1.35)
    return dazu(s, rauschen(0.9, 500, 2600) * bogen(int(0.9 * SR), [(0, 0), (0.25, 0.35), (1, 0)]), 1.33, 0.4)


@klang("sz_stern", 3, -22)
def _(i):       # Sterne: Glas, das man anstreicht, darüber ein paar Tropfen Licht
    s = leer(3.0)
    akk = [[72, 79, 86], [74, 81, 86], [71, 79, 83]][i]
    t = zeit(2.6)
    for k, n in enumerate(akk):
        x = np.sin(2 * np.pi * note(n) * t + 0.4 * np.sin(2 * np.pi * 4.2 * t + k)) + 0.2 * np.sin(2 * np.pi * note(n) * 2.01 * t)
        dazu(s, x * bogen(len(t), [(0, 0), (0.12, 0.8), (0.4, 0.5), (1, 0)]), 0.07 * k, 0.3)
    for k in range(6):
        dazu(s, glas(note(akk[k % 3] + 12), 0.25, 1.0), 0.05 + u(0, 1.0), u(0.15, 0.45))
    return raum(s, 1.4, 0.35)


@klang("z_kling", 1, -22)
def _(i):       # Kristall, C6
    return raum(glas(1046.5, 0.5, 1.6) + 0.3 * glas(1046.5 * 1.004, 0.6, 1.6), 0.9, 0.25)


@klang("z_summ", 1, -23)
def _(i):       # der Wald summt: drei tiefe Stimmen, Mund zu
    s = leer(2.2)
    for n in (43, 50, 55):
        dazu(s, stimme(2.0, [(0, note(n) * 0.98), (0.2, note(n)), (1, note(n))], [(0, 260, 700, 2000), (1, 260, 700, 2000)], [(0, 0), (0.3, 1), (0.7, 1), (1, 0)], ober=14, neigung=1.5), u(0, 0.06), 0.5)
    return raum(s, 0.8, 0.25)


@klang("ei_wehwah", 1, -18)
def _(i):       # Pech gehabt: Tuba rutscht eine Treppe runter und setzt sich
    s = leer(2.1)
    for a, l, x, y in [(0.0, 0.22, 53, 52), (0.27, 0.22, 56, 54), (0.54, 0.24, 49, 48)]:
        t = zeit(l); s2 = tuba(l, [(0, x), (1, y)]); dazu(s, s2, a, 0.8)
    dazu(s, tuba(0.95, [(0, 46), (0.25, 45), (1, 33)], 0.35), 0.86, 1.0)
    return raum(s, 0.4, 0.12)


def tuba(l, noten, wackel=0.0):
    n = int(l * SR)
    t = zeit(l)
    f = 440 * 2 ** ((bogen(n, noten) - 69) / 12) * (1 + 0.03 * wackel * np.sin(2 * np.pi * 6 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    kr = np.minimum(1, t / 0.03) * np.minimum(1, (l - t) / 0.06)
    return sum(np.sin(k * ph) * kr ** (0.5 + 0.3 * k) * np.exp(-0.33 * (k - 1)) for k in range(1, 12)) * 0.5


@klang("ei_mond", 1, -22)
def _(i):       # Mondklang: tiefes Glas, fünf Töne schweben nacheinander herein
    s = leer(4.0)
    for k, n in enumerate([55, 62, 69, 71, 78]):
        t = zeit(3.4 - 0.4 * k)
        dazu(s, (np.sin(2 * np.pi * note(n) * t) + 0.3 * np.sin(2 * np.pi * note(n) * 1.004 * t)) * bogen(len(t), [(0, 0), (0.15, 1), (1, 0)]), 0.38 * k, 0.4)
    return raum(s, 1.5, 0.4)


# ================================================================ Maschinen

@klang("bahn_puff", 4, -19)
def _(i):       # ein Auspuffschlag der Waldbahn
    s = rauschen(0.3, 90, 1500) * bogen(int(0.3 * SR), [(0, 0), (0.06, 1), (0.3, 0.35), (1, 0)])
    return dazu(s, bums(0.2, 105 + 6 * i, 60, 0.04), 0, 0.9)


@klang("bahn_zisch", 1, -21)
def _(i):
    s = rauschen(1.4, 1100, 8000) * bogen(int(1.4 * SR), [(0, 0), (0.06, 1), (0.35, 0.45), (1, 0)])
    return s * (1 + 0.25 * weich(1.4, 50))


@klang("bahn_pfiff", 1, -17)
def _(i):       # Dampfpfeife: drei Holzpfeifen, offener Klang (sol, do, re)
    s = leer(1.9)
    for a, l in [(0.0, 0.3), (0.4, 1.15)]:
        t = zeit(l)
        kipp = 1 - 0.07 * np.exp(-t / 0.05) - 0.05 * np.clip((t - l + 0.18) / 0.18, 0, 1)
        x = sum(np.sin(2 * np.pi * np.cumsum(f * kipp) / SR + k) + 0.25 * np.sin(4 * np.pi * np.cumsum(f * kipp) / SR) for k, f in enumerate((392.0, 523.3, 587.3)))
        dazu(s, (x * 0.3 + 0.35 * rauschen(l, 700, 5000)) * bogen(len(t), [(0, 0), (0.08, 1), (0.85, 0.9), (1, 0)]), a)
    return raum(s, 1.0, 0.3)


def motor(sek, dreh, rauh=0.3, zyl=2, unruhe=None):
    """Zweitakter: jede Zündung ein Stoß durch den Auspuff. dreh: [(Anteil, Zündungen je Sekunde)]"""
    n = int(sek * SR)
    f = bogen(n, dreh) * (1 + 0.02 * weich(sek, 12))
    ph = np.cumsum(f) / SR
    nr = np.floor(ph).astype(int)
    st = S.RNG.uniform(1 - rauh, 1, nr.max() + 2)[nr] * np.where(nr % zyl == 0, 1.0, 0.72)
    st = st * np.exp(-(ph % 1.0) * 5)
    s = filter_(st - np.mean(st), lambda q: 1 / (1 + ((q - 130) / 70) ** 2) + 0.7 / (1 + ((q - 340) / 120) ** 2) + 0.4 / (1 + ((q - 900) / 400) ** 2) + 0.05)
    return s + rauschen(sek, 600, 5000) * st * 0.25, ph


@klang("saege_zug", 2, -20)
def _(i):       # Anreißseil: Ratsche und Feder zurück
    s = leer(0.6)
    t, d = 0.0, 0.03
    while t < 0.3:
        dazu(s, K["ratter"][0](int(u(0, 4))), t, 0.7); t += d; d = max(0.011, d * 0.88)
    dazu(s, bums(0.12, 110, 70, 0.03), 0.28, 1.0)
    return dazu(s, rauschen(0.22, 900, 5000) * bogen(int(0.22 * SR), [(0, 0), (0.3, 1), (1, 0)]), 0.33, 0.5)


@klang("saege_stotter", 2, -19)
def _(i):       # springt fast an
    s, _ph = motor(1.1, [(0, 30), (0.35, 44), (1, 9)], 0.6)
    return s * bogen(len(s), [(0, 0), (0.05, 1), (0.6, 0.8), (1, 0)])


@klang("saege_heult", 1, -16)
def _(i):       # springt an, dreht hoch, Kette singt
    sek = 3.3
    pk = [(0, 34), (0.12, 60), (0.2, 150), (0.45, 172), (0.55, 150), (0.75, 178), (1, 70)]
    s, ph = motor(sek, pk, 0.25)
    kette = filter_(rauschen(sek, 2000, 8000) * (0.6 + 0.4 * np.sin(2 * np.pi * ph * 3)), band(1800, 8000)) * bogen(len(s), [(0, 0), (0.18, 0.1), (0.4, 0.8), (0.8, 0.9), (1, 0)])
    return (s + 0.5 * kette) * bogen(len(s), [(0, 0), (0.02, 1), (0.9, 1), (1, 0)])


@klang("bw_saege", 3, -20)
def _(i):       # Baustelle: zwei Züge mit der Bügelsäge
    s = leer(0.9)
    dazu(s, K["ritsch"][0](i), 0, 1.0); dazu(s, K["ritsch"][0]((i + 1) % 4), 0.4, 0.8)
    return s


@klang("hupe", 1, -17)
def _(i):       # Laster: Gummiball-Hupe, zwei Zungen
    s = leer(0.85)
    for a, l in [(0, 0.2), (0.27, 0.42)]:
        x = stimme(l, [(0, 185), (0.1, 208), (0.85, 205), (1, 170)], [(0, 480, 1150, 2500), (1, 480, 1150, 2500)], [(0, 0), (0.06, 1), (0.85, 0.9), (1, 0)], rauh=0.15, ober=30, neigung=0.35)
        y = stimme(l, [(0, 250), (0.1, 277), (0.85, 274), (1, 230)], [(0, 480, 1150, 2500), (1, 480, 1150, 2500)], [(0, 0), (0.06, 1), (0.85, 0.9), (1, 0)], ober=24, neigung=0.35)
        dazu(s, x + 0.7 * y, a)
    return s


# ---------------------------------------------------------------- Dauerklänge (laufen im Kreis)

@klang("l_motor", 1, -20, True)
def _(i):       # Laster im Leerlauf
    s, _ph = motor(3.4, [(0, 28), (1, 28)], 0.22, 4)
    return schleife(filter_(s, band(0, 1400, 1)))


@klang("l_feuer", 1, -24, True)
def _(i):       # Lagerfeuer: Luft zieht, Harz knackt
    sek = 7.4
    s = rauschen(sek, 90, 700) * (0.5 + 0.2 * weich(sek, 5)) + rauschen(sek, 1500, 6000) * 0.05
    for k in range(75):
        dazu(s, knall(0.03, u(0.001, 0.005), u(800, 2500), 9000), u(0, sek - 0.1), u(0.1, 1.0) ** 2 * 1.4)
    for k in range(6):
        a = u(0, sek - 0.3)
        for q in range(5):
            dazu(s, knall(0.02, 0.002, 1500, 0), a + u(0, 0.12), u(0.3, 1.2))
    return schleife(s)


@klang("l_bach", 1, -25, True)
def _(i):       # Bach über Steine
    sek = 7.4
    s = rauschen(sek, 500, 4000) * (0.18 + 0.04 * weich(sek, 4))
    for k in range(330):
        dazu(s, blase(u(320, 1500) , u(0.03, 0.1), u(1, 5)), u(0, sek - 0.12), u(0.04, 0.3))
    return schleife(s)


@klang("l_fall", 1, -21, True)
def _(i):       # Wasserfall
    sek = 6.4
    s = rauschen(sek, 90, 700) * (1 + 0.15 * weich(sek, 6)) + rauschen(sek, 900, 7000) * (0.7 + 0.12 * weich(sek, 9))
    for k in range(90):
        dazu(s, blase(u(150, 500), u(0.06, 0.14), u(1, 3)), u(0, sek - 0.2), u(0.1, 0.4))
    return schleife(s)


@klang("l_rad", 1, -24, True)
def _(i):       # Holzrad dreht sich: acht Schaufeln, eine knarrt
    sek = 6.4
    s = leer(sek)
    for k in range(8):
        a = k * 0.75
        dazu(s, holz(190 + 12 * (k % 3), 0.04, 0.35, 0.3), a, 0.5)
        dazu(s, K["creak"][0](k % 4)[: int(0.6 * SR)], a + 0.15, 0.35 if k % 4 == 1 else 0.12)
    return schleife(s)


@klang("l_werk", 1, -23, True)
def _(i):       # Sägewerk: Riemen, Welle, Blatt im Holz
    sek = 4.4
    t = zeit(sek)
    s = rauschen(sek, 60, 400) * (0.7 + 0.3 * np.sin(2 * np.pi * 7 * t))
    blatt = filter_(rauschen(sek, 1500, 7000), lambda f: 0.4 + 1.6 / (1 + ((f - 2300) / 260) ** 2)) * (0.5 + 0.5 * np.clip(np.sin(2 * np.pi * 0.5 * t) * 2, -0.4, 1))
    for k in range(int(sek * 3.5)):
        dazu(s, holz(300, 0.02, 0.5, 0.1), k / 3.5, 0.3)
    return schleife(s + 0.35 * blatt)


@klang("l_regen", 1, -23, True)
def _(i):       # Regen auf großen Blättern
    sek = 7.4
    s = rauschen(sek, 700, 8000) * 0.4
    for k in range(700):
        f = u(500, 1600)
        dazu(s, moden(0.03, [(f, 0.005, 0.8), (f * 2.3, 0.003, 0.4)]) + 0.5 * knall(0.03, 0.0015, 1500, 0), u(0, sek - 0.05), u(0.05, 0.6) ** 1.5)
    return schleife(s)


@klang("l_bienen", 1, -28, True)
def _(i):
    sek = 5.4
    s = leer(sek)
    for f in (188, 201, 214, 226, 240, 263):
        ph = np.cumsum(f * (1 + 0.03 * weich(sek, 5))) / SR
        s += filter_((ph % 1.0) * 2 - 1, band(170, 2200, 1)) * (0.6 + 0.4 * weich(sek, 2))
    return schleife(s)


@klang("kueken", 3, -23)
def _(i):       # piep piep, gleitet nach unten
    s = leer(0.6)
    for k in range(2 + i % 2):
        t = zeit(0.085)
        f = u(3300, 3900) * (1 + 0.16 * np.sin(np.pi * np.minimum(1, t / 0.05)) - 1.8 * t)
        ph = 2 * np.pi * np.cumsum(f) / SR
        dazu(s, (np.sin(ph) + 0.18 * np.sin(2 * ph)) * np.sin(np.pi * t / 0.085) ** 0.7, k * u(0.14, 0.18), u(0.7, 1.0))
    return raum(s, 0.2, 0.08)


@klang("biber", 3, -21)
def _(i):       # Nagezähne in Holz, dann ein zufriedenes Brummeln
    s = leer(1.0)
    a = 0.0
    for k in range(7 + i):
        dazu(s, holz(u(900, 1250), 0.01, 0.9, 0.05) + knall(0.05, 0.004, 1200, 7000) * 0.5, a, u(0.5, 1.0))
        a += u(0.05, 0.07)
    dazu(s, stimme(0.32, [(0, 210), (0.4, 260 + 25 * i), (1, 180)], [(0, 380, 1050, 2400), (1, 300, 900, 2300)], [(0, 0), (0.2, 1), (0.7, 0.8), (1, 0)], 0.35, 0.05), a + 0.05, 0.6)
    return s


@klang("schere", 3, -23)
def _(i):       # zwei Klingen gleiten übereinander und schnappen zu
    s = leer(0.4)
    n = int(0.12 * SR)
    dazu(s, rauschen(0.12, 3200 + 400 * i, 9000) * np.linspace(0.1, 1, n) ** 1.5, 0, 0.5)
    dazu(s, moden(0.25, [(2900 + 210 * i, 0.03, 0.5), (4700 + 300 * i, 0.022, 0.5), (7100, 0.012, 0.3)]) + knall(0.25, 0.002, 2000, 0), 0.118, 0.8)
    return s


# ================================================================ Update 217: der perfekte Treffer, je Holzart ein eigener Klang
# Nummern wie HOLZ_VON in hackklang.gd. Tief und trocken oder hell und lang: am Klang erkennt man den Baum.

def pf_holz(i):         # Kiefer, Tanne: warmes Brett, zwei Lagen
    f = 294 * (1, 1.04, 0.97, 1.02, 0.95)[i]
    s = holz(f, 0.09, 0.6, 0.7)
    dazu(s, holz(f * 1.5, 0.07, 0.4, 0.5), u(0.018, 0.03), 0.6)
    dazu(s, bums(0.3, 150, 88, 0.05), 0, 0.7)
    return raum(s, 0.35, 0.16)


def pf_bambus(i):       # hohles Rohr: nur die ungeraden Teiltöne, dazu Luft im Rohr und ein zweites Rohr daneben
    f = 233 * (1, 1.03, 0.96, 1.0, 1.05)[i]
    def rohr(f, v):
        x = moden(0.8, [(f, 0.13, 1.0), (f * 3.02, 0.045, 0.42), (f * 5.05, 0.02, 0.2)])
        luft = filter_(rauschen(0.8, 150, 3000), lambda h: 1 / (1 + ((h - f) / 28) ** 2) + 0.4 / (1 + ((h - 3 * f) / 50) ** 2))
        return (x + luft * np.exp(-zeit(0.8) / 0.07) * 2.2 + 0.4 * knall(0.8, 0.003, 900, 5000)) * v
    s = rohr(f, 1.0)
    return raum(dazu(s, rohr(f * (1.5, 1.335, 1.5, 1.26, 1.335)[i], 0.55), u(0.05, 0.075)), 0.4, 0.18)


def pf_weich(i):        # Gummi, Lianen, Wolken: federt zurück
    t = zeit(0.75)
    f = 172 * (1, 1.05, 0.95, 1.08, 0.98)[i] * (1 + 0.5 * np.exp(-t / 0.03) + 0.05 * np.sin(2 * np.pi * (11 + i) * t) * np.exp(-t / 0.16))
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = (np.sin(ph) + 0.35 * np.sin(2 * ph) * np.exp(-t / 0.06) + 0.12 * np.sin(3 * ph) * np.exp(-t / 0.03)) * np.exp(-t / 0.13) * np.minimum(1, t / 0.002)
    return raum(dazu(s, knall(0.05, 0.01, 200, 1600), 0, 0.7), 0.25, 0.1)


def pf_hart(i):         # Mahagoni, Ebenholz, Uraltholz: tief und wuchtig wie eine Schlitztrommel
    f = 98 * (1, 1.04, 0.96, 1.07, 0.98)[i]
    s = moden(1.1, [(f, 0.24, 1.0), (f * 2.0, 0.15, 0.8), (f * 3.35, 0.1, 0.85), (f * 6.1, 0.04, 0.6)])  # die oberen Teiltöne trägt auch der kleine Lautsprecher am Handy
    dazu(s, bums(0.5, 118, 48, 0.12), 0, 0.9)
    dazu(s, knall(0.06, 0.007, 500, 4500), 0, 1.5)
    return raum(dazu(s, holz(f * 4.1, 0.03, 0.8, 0.2), u(0.02, 0.03), 0.35), 0.55, 0.2)


def pf_kristall(i):     # Kristall, Prisma: Glocke aus Glas
    f = 784 * (1, 1.122, 0.944, 1.06, 1.0)[i]
    s = moden(1.7, [(f, 0.5, 0.8), (f * 1.003, 0.6, 0.35), (f * 2.76, 0.26, 0.42), (f * 5.4, 0.11, 0.2), (f * 0.5, 0.2, 0.3)], streu=0.001)
    dazu(s, moden(1.0, [(f * 1.5, 0.3, 0.4), (f * 4.1, 0.1, 0.12)], streu=0.001), (0.07, 0.09, 0.06, 0.11, 0.08)[i])
    return raum(dazu(s, bums(0.15, 190, 120, 0.03), 0, 0.5), 0.8, 0.22)


def pf_sproede(i):      # Glutholz, Asche: reißt auf, Glut knistert nach
    s = leer(0.8)
    for a, v in ((0, 1.0), (u(0.025, 0.04), 0.7), (u(0.07, 0.1), 0.5)):
        dazu(s, knall(0.06, 0.008, 700, 7000) + moden(0.06, [(u(430, 520), 0.018, 0.9), (u(1050, 1300), 0.008, 0.5)]), a, v)
    dazu(s, bums(0.4, 125, 62, 0.08), 0, 1.0)
    for _ in range(12 + 2 * i):
        dazu(s, knall(0.015, 0.002, 1800, 9000), 0.12 + 0.55 * u(0, 1) ** 1.6, u(0.08, 0.35))
    return raum(s, 0.35, 0.14)


def pf_saftig(i):       # Banane, Farn: es schmatzt und ploppt
    s = leer(0.6)
    dazu(s, bums(0.3, 175, 78, 0.07), 0, 1.0)
    dazu(s, filter_(rauschen(0.14, 250, 1800), band(250, 1500)) * bogen(int(0.14 * SR), [(0, 0), (0.1, 1), (0.4, 0.35), (0.6, 0.6), (1, 0)]), 0, 1.0)
    for k in range(3):
        dazu(s, blase(u(330, 420) * 1.26 ** k, 0.09, 4.0), 0.05 + 0.055 * k + u(0, 0.012), 0.55)
    return raum(s, 0.2, 0.1)


def pf_pilz(i):         # Pilz: dumpf und rund, wie ein dickes Kissen
    f = 87 * (1, 1.06, 0.95, 1.1, 1.0)[i]
    s = moden(0.7, [(f, 0.15, 1.2), (f * 2.3, 0.09, 0.8), (f * 4.1, 0.055, 0.75)], an=0.004)
    dazu(s, bums(0.4, 170, f, 0.09), 0, 0.6)
    dazu(s, filter_(rauschen(0.3, 60, 700), band(60, 560)) * np.exp(-zeit(0.3) / 0.06) * np.minimum(1, zeit(0.3) / 0.008), 0.004, 1.1)
    return filter_(raum(s, 0.3, 0.12, 900), band(0, 700, 2))


def pf_metall(i):       # Goldholz, Steinholz: kleiner Gong
    f = 311 * (1, 1.05, 0.95, 1.02, 1.08)[i]
    s = moden(1.5, [(f, 0.42, 0.8), (f * 1.51, 0.3, 0.45), (f * 2.02, 0.34, 0.5), (f * 2.74, 0.2, 0.3), (f * 3.76, 0.13, 0.25), (f * 5.2, 0.07, 0.16)], streu=0.006)
    s *= 1 + 0.12 * np.sin(2 * np.pi * 5.5 * zeit(1.5))
    return raum(dazu(dazu(s, bums(0.3, 130, 70, 0.06), 0, 0.8), knall(0.03, 0.003, 1500, 8000), 0, 0.8), 0.6, 0.18)


def pf_klang(i):        # Teak, Ahorn, Kirsche: Klangstab mit Quinte
    f = 294 * (1, 1.0, 1.122, 0.944, 1.06)[i]
    def platte(f):
        return moden(1.1, [(f, 0.24, 1.0), (f * 3.93, 0.06, 0.3), (f * 9.2, 0.014, 0.12), (f * 1.003, 0.3, 0.3)], an=0.0015, streu=0.001)
    s = platte(f)
    dazu(s, platte(f * (1.5, 2.0, 1.5, 1.5, 1.26)[i]), (0.055, 0.07, 0.05, 0.06, 0.065)[i], 0.6)
    return raum(dazu(dazu(s, bums(0.25, 140, 85, 0.045), 0, 0.6), holz(520, 0.014, 0.7, 0.1), 0, 0.4), 0.5, 0.16)


def pf_stern(i):        # Sternholz: ein Ton, von dem Funken fallen
    f = 587 * (1, 1.06, 0.944, 1.0, 1.122)[i]
    s = moden(1.8, [(f, 0.42, 0.7), (f * 1.006, 0.5, 0.5), (f * 2, 0.24, 0.3)], an=0.004, streu=0.001)
    for k, q in enumerate((3.0, 2.52, 2.24, 2.0, 1.5)):
        dazu(s, moden(0.6, [(f * q, 0.13, 0.3), (f * q * 2.76, 0.03, 0.08)], streu=0.002), 0.06 + 0.055 * k + u(0, 0.012), 0.9 - 0.12 * k)
    return raum(dazu(s, bums(0.3, 110, 62, 0.06), 0, 0.8), 0.9, 0.24)


def pf_nass(i):         # Mangrove, Nebelholz: tiefer Schlag, dann gluckst es
    s = holz(150 * (1, 1.05, 0.95, 1.08, 1.0)[i], 0.07, 0.35, 0.8)
    dazu(s, bums(0.4, 115, 58, 0.09), 0, 1.0)
    dazu(s, rauschen(0.18, 500, 3200) * np.exp(-zeit(0.18) / 0.035), 0, 0.7)
    for k in range(3 + i % 2):
        dazu(s, blase(u(420, 760), u(0.07, 0.12), u(2.5, 5)), 0.09 + 0.07 * k + u(0, 0.03), u(0.35, 0.6))
    return raum(s, 0.35, 0.16)


for _nr, _bau in enumerate((pf_holz, pf_bambus, pf_weich, pf_hart, pf_kristall, pf_sproede, pf_saftig, pf_pilz, pf_metall, pf_klang, pf_stern, pf_nass)):
    K["pf_%d" % _nr] = (_bau, 5, -17.0, False, 2)


# ================================================================ Update 217: Brabbeln. Jeder Charakter hat eine Stimme, Worte gibt es keine
# Eine Kehle mit fünf Mundräumen spricht erfundene Silben am Stück: der Mund wandert, nichts wird aneinandergeklebt.

VOKAL = {"a": (740, 1240, 2500), "e": (470, 1880, 2550), "i": (310, 2150, 2850), "o": (460, 860, 2450), "u": (330, 800, 2300), "ö": (440, 1480, 2250), "ä": (580, 1650, 2480), "ə": (490, 1400, 2450)}
# Anlaut: Mundstellung (0 = wie der Vokal), wie laut die Kehle dabei bleibt, Hauch, Dauer
ANLAUT = {"m": (260, 1050, 2200, 0.34, 0.0, 0.075), "n": (270, 1500, 2450, 0.34, 0.0, 0.065), "b": (280, 850, 2250, 0.10, 0.0, 0.055), "d": (300, 1700, 2600, 0.10, 0.1, 0.05), "g": (300, 1950, 2250, 0.10, 0.1, 0.055),
          "w": (310, 900, 2250, 0.42, 0.06, 0.06), "l": (350, 1200, 2700, 0.55, 0.0, 0.06), "j": (300, 2150, 2850, 0.6, 0.02, 0.065), "h": (0, 0, 0, 0.12, 0.7, 0.06), "": (0, 0, 0, 0.6, 0.0, 0.025)}
# Name: Tonhöhe Hz, Mundgröße (klein = hoch), Silben je Sekunde, Spanne in Halbtönen, rau, Hauch, zittrig, dunkel (Abfall der Obertöne), Anlaute, Vokale
STIMMEN = {
    "tief": (92, 0.86, 4.1, 5.0, 0.06, 0.05, 0.0, 1.05, "mbwdgl", "ouaöə"),
    "brummig": (112, 0.92, 4.4, 4.0, 0.16, 0.06, 0.0, 1.0, "mmbgwn", "uoəaö"),
    "mann": (126, 1.0, 5.0, 6.5, 0.03, 0.05, 0.0, 0.95, "bdnlmwhg", "aeoəiu"),
    "frau": (203, 1.13, 5.2, 7.5, 0.02, 0.07, 0.0, 1.05, "ldnmwjh", "aeiəoä"),
    "hell": (246, 1.18, 5.6, 9.0, 0.02, 0.06, 0.0, 1.0, "ljdnwbh", "iaeəäo"),
    "kind": (305, 1.34, 5.0, 8.5, 0.02, 0.06, 0.0, 1.1, "bdmnwlj", "aeiuoə"),
    "opa": (134, 0.97, 3.6, 7.0, 0.28, 0.12, 0.030, 0.95, "hnmbwdj", "aəoäeö"),
    "oma": (212, 1.10, 3.9, 7.5, 0.14, 0.12, 0.032, 1.0, "njlhmdw", "eaiəöo"),
    "hektisch": (178, 1.05, 7.4, 8.0, 0.03, 0.08, 0.0, 0.9, "dbdgnljb", "aeiəäu"),
    "verschlafen": (108, 0.95, 2.9, 5.0, 0.08, 0.2, 0.0, 1.25, "mnhwlm", "oaəuöo"),
    "affe": (262, 1.26, 6.2, 11.0, 0.05, 0.08, 0.0, 0.9, "gjnbhwg", "uiaeou"),
    "tier": (345, 1.48, 5.8, 8.0, 0.1, 0.1, 0.0, 1.05, "mnwbjl", "öäəieu"),
}


def brabbel(name, silben, frage):
    ton, gross, tempo, spanne, rau, hauch, zitter, dunkel, anlaute, vokale = STIMMEN[name]
    takt = 1 / 400.0
    R = S.RNG
    t = 0.03
    ph, betont = [], R.integers(0, 2)
    zeiten, mund, laut, luft, hoch = [0.0], [None], [0.0], [0.0], [(0.0, u(0, 2))]
    alt = ("", "")
    for k in range(silben):
        ende = k == silben - 1
        while True:         # nie zweimal dieselbe Silbe hintereinander
            neu = (R.choice(list(anlaute)) if u(0, 1) > 0.12 or k == 0 else "", R.choice(list(vokale)))
            if neu != alt:
                break
        alt = neu
        stark = (k + betont) % 2 == 0 and u(0, 1) < 0.85 or ende
        d = 1 / tempo * float(np.exp(R.normal(0, 0.16))) * (1.18 if stark else 0.82) * (1.55 if ende else 1.0)
        f1, f2, f3, kl, hl, cd = ANLAUT[neu[0]]
        v = np.array(VOKAL[neu[1]], float)
        w = np.array(VOKAL[R.choice(["i", "u"])], float) if stark and neu[1] in "aoä" and u(0, 1) < 0.35 else v    # ei, au: der Mund wandert mit
        c = np.array([f1, f2, f3], float) if f1 else v
        cd = min(cd * u(0.85, 1.25), d * 0.4)
        a = (1.0 if stark else 0.68) * u(0.88, 1.08) * (1 - 0.22 * k / silben)
        for zt, m, l, h in ((t, c * 0.6 + v * 0.4, kl * a, hl), (t + cd * 0.6, c, kl * a, hl), (t + cd + 0.03, v, a, 0.0), (t + d * 0.72, v * 0.3 + w * 0.7, a * 0.92, 0.0), (t + d, w * 0.85 + np.array(VOKAL["ə"]) * 0.15, a * (0.62 if not ende else 0.35), 0.0)):
            if zt > zeiten[-1]:
                zeiten.append(zt); mund.append(m); laut.append(l); luft.append(h)
        # Melodie in Halbtönen: sinkt über den Satz, betonte Silben springen, eine Frage hebt sich am Ende
        x = k / max(1, silben - 1)
        st = spanne * (0.28 - 0.55 * x) + (spanne * u(0.18, 0.5) if stark else -spanne * u(0.0, 0.18))
        if frage and k >= silben - 2:
            st = spanne * (-0.25 if not ende else 0.15)
        hoch.append((t + cd + 0.02, st))
        if ende:
            hoch.append((t + d * 0.5, st + (max(3.5, spanne * 0.5) if frage else -spanne * 0.2)))
            hoch.append((t + d, st + (max(6.5, spanne) if frage else -spanne * 0.55)))
        else:
            hoch.append((t + d * 0.6, st + u(-0.8, 0.8)))
        t += d
        if not ende and k and u(0, 1) < 0.13:       # kurz Luft holen
            zeiten.append(t + 0.05); mund.append(w); laut.append(0.05); luft.append(0.12)
            t += u(0.07, 0.13)
    zeiten.append(t + 0.09); mund.append(mund[-1]); laut.append(0.0); luft.append(0.05)
    zeiten.append(t + 0.16); mund.append(mund[-1]); laut.append(0.0); luft.append(0.0)
    mund[0] = mund[1]
    n = int((t + 0.16) / takt)
    g = np.arange(n) * takt

    def spur(z, w, ms):     # weiche Kurve durch die Punkte
        k = np.hanning(max(3, int(ms / 1000 / takt) | 1))
        y = np.interp(g, z, w)
        return np.convolve(np.pad(y, len(k) // 2, mode="edge"), k / k.sum(), "valid")[:n]
    A, L = spur(zeiten, laut, 32), spur(zeiten, luft, 30)
    F = [spur(zeiten, [m[j] for m in mund], 45) * gross for j in range(3)] + [np.full(n, 3450.0 * gross), np.full(n, 4400.0 * gross)]
    hz = [h for h in hoch]
    kurve = spur([h[0] for h in hz], [h[1] for h in hz], 90)
    wand = np.interp(g, np.linspace(0, g[-1], max(4, int(g[-1] * 7))), R.normal(0, 0.28, max(4, int(g[-1] * 7))))       # kleine Unruhe
    f0 = ton * 2 ** ((kurve + wand) / 12) * (1 + zitter * np.sin(2 * np.pi * 5.3 * g + 2 * np.sin(2 * np.pi * 0.7 * g)))
    f0 *= 1 + R.normal(0, 0.004 + rau * 0.035, n)
    ns = int(n * takt * SR)
    ts = np.arange(ns) / SR
    auf = lambda y: np.interp(ts, g, y)
    phase = 2 * np.pi * np.cumsum(auf(f0)) / SR
    breit = [70, 95, 140, 220, 320]
    s = np.zeros(ns)

    def mundraum(h):        # fünf Hohlräume hintereinander, mit ihrer Verzögerung: das macht es warm statt schnarrend
        r = np.ones(len(h), complex)
        for f, b in zip(F, breit):
            r = r * f ** 2 / (f ** 2 - h ** 2 + 1j * h * b * (0.7 + 0.3 * gross) * (1 + 0.5 * hauch * 4))
        return r
    for k in range(1, int(6200 / (ton * 0.7)) + 1):
        h = f0 * k
        if h.min() > 6200:
            break
        r = mundraum(h) / k ** (0.92 + 0.16 * dunkel) * (h < 7000)
        fl = 1 + (0.05 + rau * 0.5) * np.interp(g, np.linspace(0, g[-1], max(4, int(g[-1] * 38))), R.normal(0, 1, max(4, int(g[-1] * 38))))
        s += auf(np.abs(r) * A ** (1 + 0.045 * k) * fl) * np.sin(k * phase + auf(np.unwrap(np.angle(r))))     # leise Silben sind auch dunkler
    s /= np.percentile(np.abs(s), 99.7) + 1e-9
    lw = filter_(rauschen(ns / SR, 400, 5200)[:ns], lambda f: 1 / (1 + ((f - 1500 * gross) / 700) ** 2) + 0.45 / (1 + ((f - 2700 * gross) / 900) ** 2))
    lw /= np.std(lw) * 3
    s += lw * (auf(A) * hauch * (0.7 + 0.6 * np.cos(phase)) + auf(L) * 0.16)
    if rau:                 # raue Kehle: jede zweite Schwingung etwas schwächer, mal mehr, mal weniger
        s *= 1 - rau * 0.9 * (0.5 + 0.5 * np.cos(phase / 2)) * (0.6 + 0.4 * weich(ns / SR, 5)[:ns])
    return raum(filter_(s, band(70, 6500, 2)), 0.2, 0.07, 3500)


# je Stimme: zwei kurze Ausrufe, vier Sätze, zwei Fragen (Reihenfolge wie in sprechblasen.gd)
SATZ = ((2, 0), (3, 0), (6, 0), (8, 0), (7, 0), (10, 0), (5, 1), (7, 1))
for _name in STIMMEN:
    K["br_" + _name] = ((lambda n: lambda i: brabbel(n, *SATZ[i]))(_name), len(SATZ), -21.0, False, 2)
@klang("schief", 5, -20)
def _(i):       # Runde 215: daneben gespielt, es soll zum Lachen klingen
    sek = [0.55, 0.42, 0.5, 0.6, 0.48][i]
    t = zeit(sek); n = len(t)
    if i == 0:      # eine Saite rutscht vom Finger: tief hinunter und wieder ein Stück hoch
        f = bogen(n, [(0, 196), (0.25, 170), (0.7, 92), (1, 118)]) * (1 + 0.03 * np.sin(2 * np.pi * 9 * t))
        ph = 2 * np.pi * np.cumsum(f) / SR
        s = sum(np.sin(k * ph) * np.exp(-t * (3 + 1.6 * k)) / k for k in range(1, 9))
    elif i == 1:    # Kiekser: überschlägt sich nach oben
        f = bogen(n, [(0, 330), (0.35, 345), (0.42, 1020), (0.8, 930), (1, 700)]) * (1 + 0.025 * np.sin(2 * np.pi * 22 * t))
        ph = 2 * np.pi * np.cumsum(f) / SR
        s = (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)) * bogen(n, [(0, 0), (0.05, 1), (0.6, 0.8), (1, 0)])
    elif i == 2:    # wie eine beleidigte Ente im Horn
        s = stimme(sek, [(0, 250), (0.3, 215), (1, 120)], [(0, 700, 1500, 2600), (0.5, 900, 1250, 2500), (1, 420, 900, 2300)], [(0, 0), (0.06, 1), (0.7, 0.8), (1, 0)], rauh=0.5, ober=30, neigung=0.6)
    elif i == 3:    # Feder: schwingt aus und eiert
        f = 150 * (1 + 0.5 * np.exp(-t / 0.1) * np.sin(2 * np.pi * 14 * t))
        ph = np.cumsum(f) / SR
        s = filter_(np.exp(-(ph % 1.0) * 5) - 0.18, lambda q: 1 / (1 + ((q - 520) / 300) ** 2) + 0.6 / (1 + ((q - 1700) / 400) ** 2)) * np.exp(-t / 0.2)
    else:           # zwei Töne, die sich nicht mögen, sacken zusammen ab
        f = bogen(n, [(0, 262), (0.3, 258), (1, 196)])
        a, b = 2 * np.pi * np.cumsum(f) / SR, 2 * np.pi * np.cumsum(f * 1.068) / SR
        s = sum((np.sin(k * a) + np.sin(k * b)) / k ** 1.2 for k in range(1, 7)) * bogen(n, [(0, 0), (0.03, 1), (0.5, 0.7), (1, 0)])
    return raum(s, 0.2, 0.08)


# ================================================================ backen

def main():
    os.makedirs(OUT, exist_ok=True)
    nur = sys.argv[1:]
    summe = 0
    for name, (bau, n, laut, loop, guete) in K.items():
        for i in range(n):
            if nur and name not in nur:
                continue
            S.saat("%s%d" % (name, i))
            s = S.fertig(bau(i), laut, 0.0 if loop else 0.02)
            S.schreiben(os.path.join(OUT, "%s_%d.ogg" % (name, i)), s, guete)
            if os.environ.get("WAV"):
                S.schreiben(os.path.join(os.environ["WAV"], "%s_%d.wav" % (name, i)), s)
    with open(os.path.join(OUT, "liste.gd"), "w", encoding="utf-8") as f:
        f.write("## Erzeugt von art/klang/geraeusche.py: gebackene Klänge, Name -> Anzahl der Varianten. l_ = läuft im Kreis\nconst LISTE := {\n")
        for name, e in K.items():
            f.write('\t"%s": %d,\n' % (name, e[1]))
        f.write("}\n")
    da = {"%s_%d.ogg" % (k, i) for k, e in K.items() for i in range(e[1])}
    for x in os.listdir(OUT):
        if x.endswith(".ogg"):
            if x not in da and not x.startswith(("thema", "wm_")):
                os.remove(os.path.join(OUT, x))
            else:
                summe += os.path.getsize(os.path.join(OUT, x))
    print(len(K), "Klänge,", len(da), "Dateien,", summe // 1024, "KB")


if __name__ == "__main__":
    main()
