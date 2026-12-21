# Update 130 (Adrian 20:50: Grafik-Mix aus Pixeln und handgemalt): Kacheln für den Mix-Look.
# 32x32 Pixel = 2 m (16 Pixel pro Meter, überall gleich). Helle Graustufen mit leichtem Warmton,
# werden im Spiel mit der Materialfarbe multipliziert (nearest, scharf). "Gemalt": weiche Pinsel-Flecken,
# auf wenige Stufen gerundet, damit es Pixel bleiben und nicht matschig werden.
import os, random, math
from PIL import Image

D = os.path.join(os.path.dirname(__file__), "..", "textures")
S = 32


def flecken(seed, n=10, r=(3.0, 9.0), stark=0.09):
    rnd = random.Random(seed)
    bl = [(rnd.random() * S, rnd.random() * S, rnd.uniform(*r), rnd.choice((-1, 1)) * rnd.uniform(0.5, 1.0)) for _ in range(n)]
    def f(x, y):
        v = 0.0
        for bx, by, br, s in bl:
            dx = min(abs(x - bx), S - abs(x - bx)); dy = min(abs(y - by), S - abs(y - by))
            v += s * math.exp(-(dx * dx + dy * dy) / (br * br))
        return v * stark
    return f


def stufe(v, n=7):
    return round(v * n) / n


def save(name, fn, seed):
    rnd = random.Random(seed)
    img = Image.new("RGB", (S, S))
    for y in range(S):
        for x in range(S):
            v = max(0.5, min(1.0, 0.83 + (fn(x, y, rnd) - 0.92) * 1.15))  # Mitte ~0.86: Pixel klar sichtbar, aber nicht grob
            w = 1.0 + (v - 0.85) * 0.12   # helle Stellen etwas wärmer, dunkle etwas kühler
            img.putpixel((x, y), (int(min(255, v * w * 255)), int(v * 255), int(min(255, v * (2.0 - w) * 0.97 * 255))))
    img.save(os.path.join(D, "mix_" + name + ".png"))


def grund():
    fl = flecken(1, 12, (3, 10), 0.05)
    return lambda x, y, r: stufe(0.92 + fl(x, y) + r.choice((0, 0, -0.04, 0.04, -0.08, 0.05)))


def planken():  # Bretter je 4 Pixel (25 cm), Fugen, Maserung, versetzte Stöße, keine Nägel überall
    fl = flecken(2, 8, (3, 8), 0.06)
    rnd = random.Random(22)
    base = [rnd.uniform(0.82, 0.98) for _ in range(8)]
    stoss = [rnd.randrange(S) for _ in range(8)]
    def f(x, y, r):
        b = y // 4
        v = base[b] + fl(x, y)
        if y % 4 == 3: v = 0.58
        elif y % 4 == 0: v += 0.04
        if (x * 5 + b * 11) % 17 == 0 and y % 4 in (1, 2): v -= 0.07   # Maserung
        if x == stoss[b] and y % 4 != 3: v = 0.62
        return stufe(v)
    return f


def holz_glatt():  # Stiele, Griffe, Geschnitztes: nur Längs-Maserung, keine Bretter
    fl = flecken(3, 6, (4, 10), 0.035)
    return lambda x, y, r: stufe(0.93 + fl(x, y) - (0.07 if (y * 3 + (x // 6)) % 11 == 0 else 0.0) + r.choice((0, 0, -0.03, 0.03)))


def rinde():  # senkrechte Furchen, rau
    fl = flecken(4, 10, (2, 6), 0.08)
    rnd = random.Random(44)
    fur = [rnd.randrange(S) for _ in range(6)]
    def f(x, y, r):
        v = 0.86 + fl(x, y)
        for k, fx in enumerate(fur):
            if abs(x - (fx + int(1.5 * math.sin(y * 0.4 + k)))) % S == 0: v -= 0.22
        return stufe(v + r.choice((0, 0, -0.04, 0.03)))
    return f


def stein():  # Brocken mit dunklen Fugen und Licht oben
    fl = flecken(5, 9, (3, 7), 0.07)
    def f(x, y, r):
        row = y // 8
        off = 5 if row % 2 else 0
        cx = (x + off) % 10
        cy = y % 8
        v = 0.84 + fl(x, y) + (0.06 if cy <= 1 else 0.0) - (0.06 if cy >= 6 else 0.0)
        if cx == 0 or cy == 7: v = 0.55
        return stufe(v + r.choice((0, 0, -0.03)))
    return f


def dach():  # Schindeln 6 Pixel breit, Schatten unter jeder Reihe
    fl = flecken(6, 8, (3, 8), 0.05)
    def f(x, y, r):
        row = y // 6
        off = 3 if row % 2 else 0
        v = 0.9 + fl(x, y) - 0.3 * ((y % 6) / 5.0) ** 2
        if (x + off) % 6 == 0: v -= 0.18
        return stufe(v)
    return f


def stroh():
    fl = flecken(7, 6, (3, 8), 0.05)
    rnd = random.Random(77)
    halm = [rnd.uniform(0.8, 1.0) for _ in range(S)]
    return lambda x, y, r: stufe(halm[x] + fl(x, y) - (0.15 if y % 8 == 7 else 0.0))


def blatt():  # Laub: kleine helle Blatt-Tupfen auf dunklerem Grund
    fl = flecken(8, 14, (2, 5), 0.1)
    def f(x, y, r):
        v = 0.82 + fl(x, y)
        if (x * 7 + y * 13) % 9 == 0: v += 0.12
        if (x * 5 + y * 3) % 11 == 0: v -= 0.1
        return stufe(v)
    return f


def fell():
    fl = flecken(9, 10, (2, 5), 0.07)
    return lambda x, y, r: stufe(0.86 + fl(x, y) + (0.08 if (x + y * 2) % 5 == 0 else 0.0) - (0.08 if (x * 3 + y) % 7 == 0 else 0.0))


def haar():  # Bart und Haare: Strähnen von oben nach unten
    fl = flecken(10, 8, (2, 5), 0.06)
    return lambda x, y, r: stufe(0.86 + fl(x, y) + (0.1 if x % 3 == 0 else 0.0) - (0.08 if (x + y // 3) % 4 == 2 else 0.0))


def haut():  # fast glatt, nur weiche Flecken (vorher Stein-Körnung)
    fl = flecken(11, 6, (5, 12), 0.02)
    return lambda x, y, r: stufe(0.94 + fl(x, y) + r.choice((0, 0, 0, -0.02, 0.02)), 12)


def stoff():  # feines Gewebe, weiche Falten
    fl = flecken(12, 8, (4, 10), 0.035)
    return lambda x, y, r: stufe(0.9 + fl(x, y) - (0.04 if (x + y) % 2 == 0 else 0.0))


def leder():
    fl = flecken(13, 10, (2, 6), 0.08)
    return lambda x, y, r: stufe(0.88 + fl(x, y) + r.choice((0, 0, 0, -0.04)))


def metall():  # gebürstet, mit Glanzstreifen
    fl = flecken(14, 5, (4, 10), 0.05)
    return lambda x, y, r: stufe(0.86 + fl(x, y) + (0.1 if (x + y) % 16 < 2 else 0.0))


def erde():
    fl = flecken(15, 14, (2, 6), 0.1)
    return lambda x, y, r: stufe(0.86 + fl(x, y) + r.choice((0, 0, -0.06, 0.05)))


def papier():
    fl = flecken(16, 5, (5, 12), 0.02)
    return lambda x, y, r: stufe(0.94 + fl(x, y) + r.choice((0, 0, 0, -0.03)), 12)


ALLE = {"grund": grund, "planken": planken, "holz_glatt": holz_glatt, "rinde": rinde, "stein": stein, "dach": dach,
        "stroh": stroh, "blatt": blatt, "fell": fell, "haar": haar, "haut": haut, "stoff": stoff, "leder": leder,
        "metall": metall, "erde": erde, "papier": papier}

if __name__ == "__main__":
    for i, (k, mk) in enumerate(ALLE.items()):
        save(k, mk(), 100 + i)
    # Probebogen: alle Kacheln 4x groß nebeneinander
    bogen = Image.new("RGB", (S * 4 * 4 + 30, S * 4 * 4 + 30), (40, 30, 20))
    for i, k in enumerate(ALLE):
        im = Image.open(os.path.join(D, "mix_" + k + ".png")).resize((S * 4, S * 4), Image.NEAREST)
        bogen.paste(im, (6 + (i % 4) * (S * 4 + 6), 6 + (i // 4) * (S * 4 + 6)))
    bogen.save("/tmp/claude-0/mix_bogen.png")
