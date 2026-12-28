"""Update 187: Klingt eine Melodie des Spiels wie ein bekanntes Lied? Verglichen werden die Tonschritte (egal in welcher Tonart),
nicht der Rhythmus. Die Vergleichsliste sind nur Liedanfänge als Tonschritte, sie kommt nirgends ins Spiel.
Aufruf: python art/klang/melodie_pruefen.py   (Ende 1, wenn eine Melodie zu ähnlich ist)"""
import glob, os, re, sys
HIER = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HIER, os.path.join(HIER, "..")]
import lieder

G = os.path.join(HIER, "..", "..")
# Liedanfang in Halbtönen über dem Grundton
BEKANNT = {
 "Alle meine Entchen": "0 2 4 5 7 7 9 9 9 9 7", "Bruder Jakob": "0 2 4 0 0 2 4 0 4 5 7", "Bruder Jakob Mitte": "7 9 7 5 4 0 7 9 7 5 4 0",
 "Ode an die Freude": "4 4 5 7 7 5 4 2 0 0 2 4 4 2 2", "When the Saints": "0 4 5 7 0 4 5 7 0 4 5 7 4 0 4 2", "Drunken Sailor": "7 7 7 7 7 0 3 7 5 5 5 5 5 -2 2 5",
 "Stille Nacht": "7 9 7 4 7 9 7 4 14 14 11 12 12 7", "O du lieber Augustin": "7 9 7 5 4 0 0 2 -5 -5 4 0 0", "Hänschen klein": "7 4 4 5 2 2 0 2 4 5 7 7 7",
 "Kuckuck": "7 4 7 4 2 0 2 0", "Morgen kommt der Weihnachtsmann": "0 0 7 7 9 9 7 5 5 4 4 2 2 0", "Oh Susanna": "0 2 4 7 7 9 7 4 0 2 4 4 2 0 2",
 "Yankee Doodle": "0 0 2 4 0 4 2 0 0 2 4 0 -1", "Row your boat": "0 0 0 2 4 4 2 4 5 7", "Greensleeves": "0 3 5 7 9 7 5 2 -2 0 2 3 0 0 -1 0 2 -1 -5",
 "Scarborough Fair": "0 0 7 7 7 2 3 2 0 7 10 12 10 7 9 5 7", "La Cucaracha": "0 0 0 5 9 0 0 0 5 9", "Amazing Grace": "0 5 9 5 9 7 5 2 0", "Jingle Bells": "4 4 4 4 4 4 4 7 0 2 4",
 "Für Elise": "7 6 7 6 7 2 5 3 0", "Bergkönig": "0 2 3 5 7 3 7 6 2 6 5 1 5", "Morgenstimmung": "7 4 2 0 2 4 7 4 2 0 2 4 2 4", "Can-Can": "0 2 5 4 2 7 7 7 9 4 5 2 2",
 "Schwanensee": "7 0 2 3 5 7 3 7 3 7 0 3 0 -4 3 0", "Wiegenlied": "4 4 7 4 4 7 4 7 12 11 9 9 7", "Kleine Nachtmusik": "0 -5 0 -5 0 -5 0 4 7 5 2 5 2 5 2 -1 2 -5",
 "Fuchs du hast die Gans": "0 2 4 5 7 7 7 7 9 5 12 9 7", "Hoch soll er leben": "0 0 4 4 7 7 4", "Happy Birthday": "0 0 2 0 5 4 0 0 2 0 7 5", "O Tannenbaum": "-5 0 0 0 2 4 4 4 2 4 5 -1 2 0",
 "Hänsel und Gretel": "7 4 4 7 4 4 2 2 0 2 4", "Der Mond ist aufgegangen": "0 2 0 5 4 2 0 4 4 4 9 7 5 4", "Kalinka": "7 5 2 3 5 3 2 0 7 0", "Korobeiniki": "7 2 3 5 3 2 0 0 3 7 5 3 2",
 "Sakura": "0 0 2 0 0 2 0 2 3 2 0 2 0 -4", "London Bridge": "7 9 7 5 4 5 7 2 4 5 4 5 7", "Mary had a lamb": "4 2 0 2 4 4 4 2 2 2 4 7 7", "Old MacDonald": "0 0 0 -5 -3 -3 -5 4 4 2 2 0",
 "Bella Ciao": "0 5 7 8 5 0 5 7 8 5", "Auld lang syne": "0 5 5 5 9 7 5 7 9 5 5 9 12 14", "My Bonnie": "-5 4 2 0 2 0 -3 -5 -8", "Clementine": "0 0 0 -5 4 4 4 0 0 4 7 7 5 4 2",
 "Funiculi": "12 12 11 9 7 4 5 9 7", "La Paloma": "0 0 2 4 7 4 0 7 7 5", "O sole mio": "7 5 4 2 0 0 2 4 0 -1 -3", "Tarantella": "0 0 0 0 1 0 0 3 0 0 0 1 0", "Brautchor": "0 5 5 5 0 7 4 5 0 5 10 9 7 5",
 "Hochzeitsmarsch": "12 11 6 9 7 5 2 0", "Wilhelm Tell": "0 0 0 0 0 0 0 0 5 7 9 0 0 0 0 0 5 9 9 7 4 0", "Toreador": "7 9 7 4 4 4 2 4 5 4 5 2 7 4", "Mozart Türkisch": "11 9 8 9 12 14 12 11 12 16",
 "Radetzky": "0 0 0 0 0 0 0 0 5 5 9 9 7 7 5", "Donauwalzer": "0 0 4 7 7 19 19 16 16", "Walkürenritt": "0 -5 0 3 0 3 0 3 7 3 7", "Entertainer": "2 3 4 12 4 12 4 12", "Maple Leaf": "7 0 4 7 6 0 4 6",
 "House rising sun": "0 0 2 3 7 5 0 12 12 12 10 7", "Swing low": "4 0 4 0 0 -3 -5 0 0 0 0 4 7 7", "Kumbaya": "0 4 7 7 7 9 9 7", "Go tell it": "4 4 2 0 -3 -5 0 2 0 2 4 2 0", "Danny Boy": "-1 0 2 4 2 4 9 7 4 2 0 -3",
 "Westminster": "4 0 2 -5 -5 2 4 0", "Over the rainbow": "0 12 11 7 9 11 12 0 9 7", "Singing in the rain": "7 9 7 4 7 9 7 4", "Pink Panther": "3 4 6 7 3 4 6 7 12 11 4 7 11",
 "Mission": "0 0 3 5 0 0 -2 -1", "James Bond": "0 2 2 2 2 0 0 0 0 3 3 3 3 2 2 2", "Star Wars": "0 7 5 4 2 12 7 5 4 2 12 7 5 4 5 2", "Imperial": "0 0 0 -4 3 0 -4 3 0 7 7 7 8 3 -1 -4 3 0",
 "Harry Potter": "0 5 8 7 5 12 10 7 5 8 7 3 6 0", "Fluch der Karibik": "0 3 5 5 5 7 8 8 8 10 7 7 5 3 3 5", "Indiana Jones": "4 5 7 12 2 4 5 7 9 11 17", "Jurassic Park": "0 -1 0 -5 -7 0 -1 0 -5 -7", "Herr der Ringe Auenland": "0 2 4 7 4 2 0 4 7 9 12 11 7 4 5 4 2",
 "Spiel: Klempner": "16 16 16 12 16 19 7", "Spiel: Klempner Teil 2": "12 7 4 9 11 10 9 7 16 19 21", "Spiel: Klempner Höhle": "0 12 -3 9 -2 10", "Spiel: Schwert und Prinzessin": "0 -5 0 0 2 4 5 7", "Spiel: Kiste auf": "7 8 9 10 11 12 13 14 15",
 "Spiel: Rätsel gelöst": "7 6 3 -3 -4 4 8 12", "Spiel: Igel": "0 9 0 11 9 11 7", "Spiel: Bauernhof": "0 4 7 12 11 7 9 7 4", "Spiel: Wiese (ruhig)": "0 7 11 12 7 4", "Spiel: Taschenmonster": "0 0 0 0 -5 5 4 2 0",
 "Spiel: Runde gewonnen": "0 0 0 0 -4 -2 0 -2 0", "Spiel: Münze": "0 5 0 5", "Wellerman": "7 0 0 0 0 3 7 7 7", "Row Jimmy Affenlied": "0 2 4 0 7 7 7 9 7", "Dschungelbuch: Gemütlichkeit": "0 2 5 7 9 5 9 7", "Löwe schläft": "0 2 4 2 4 5 4 2 0 2 4 2",
 "Lambada": "7 5 3 2 0 0 3 2 0 -2 0", "Axel F": "0 3 0 0 5 0 -2 0 7 0 0 8 7 3", "Sandmann": "0 4 2 0 4 7 5 4 2", "Biene Maja": "0 4 7 9 7 4 0 2 4", "Pippi": "0 5 9 5 7 10 9 7 5 9 7 5 4", "Sendung mit der Maus": "0 4 7 0 4 7 9 7 5 4",
 "Zauberlehrling": "7 0 3 7 6 0 3 6", "Peer Anitra": "7 6 7 0 12 10 8 7", "Bolero": "12 11 12 14 12 11 9 12 12 9 12", "Säbeltanz": "0 0 0 0 0 0 0 0 0 0 1 0 -2", "Hummelflug": "12 11 10 9 10 9 8 7", "Ententanz": "0 0 2 2 -3 -3 0 0 0 2 2 -3",
 "Macarena": "0 0 0 0 0 0 0 0 2 4", "Bolognese": "0 0 0 5 5 5 9 9 9 12", "Atemlos": "7 7 5 4 2 0 0 2 4", "Tetris B": "7 3 5 2 3 0 -1 7 3 5 2 3 7 12 11", "Camptown": "7 7 4 7 9 7 4 4 2 4 2", "Cotton Eye": "0 0 0 -3 0 0 0 4 7 7", "Turkey Straw": "4 2 0 0 0 -5 -3 -5 0 0 2 4 4",
}


def spiel_melodien():
    out = {}
    for l in lieder.LIEDER:
        for k in "SRB":
            if k in l:
                out["Band: %s, Teil %s" % (l["t"], k)] = [m for _, m, _ in lieder.melodie(l[k][1], l)[0]]
    import waldmusik
    for name, l in waldmusik.STUECKE.items():
        out["Waldmusik %s" % name] = [m for _, m, _ in lieder.melodie(l["mel"], l)[0]]
    n = {}
    exec(open(os.path.join(G, "art", "musikanten.py"), encoding="utf-8").read().split("def huelle")[0].replace("import numpy as np", ""), {"__file__": os.path.join(G, "art", "musikanten.py")}, n)
    for z, (inst, bpm, gr, le, takt, akk, a1, a2, b) in n["LIEDER"].items():
        out["Musikant Zone %d" % z] = [m for m in (_deg(q, gr, le) for q in " ".join([a1, a2, b, a2]).split() if q != "|") if m is not None]
    wz = open(os.path.join(G, "waldzonen.gd"), encoding="utf-8").read()
    skala = {k: eval(v) for k, v in re.findall(r"(?:const|static var) (DUR|MOLL|MYST|HELL) := (\[.*?\])", wz)}
    for z, s, m in re.findall(r'(\d+): \[[\d.]+, (DUR|MOLL|MYST|HELL), \d+, "\w+", "([\d-]+)"\]', wz):
        out["Waldlied Zone %s" % z] = [skala[s][int(c) % 5] + 12 * (int(c) // 5) for c in m if c != "-"]
    namen = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    ka = open(os.path.join(G, "karaoke.gd"), encoding="utf-8").read()
    for t, block in re.findall(r'\{"t": "([^"]+)".*?"z": \[(.*?)\]\]\}', ka, re.S):
        toks = " ".join(re.findall(r'", "([A-GR][^"]*)", (?:true|false)', block)).split()
        out["Karaoke: %s" % t] = [12 * int(q.split("-")[0][-1]) + namen[q[0]] + ("#" in q) for q in toks if q[0] != "R"]
    sh = re.search(r'SHANTY = \(.*?140, "([^"]+)"', open(os.path.join(G, "art", "lieder.py"), encoding="utf-8").read())[1]
    out["Bibliothek: Holzfäller-Shanty"] = [12 * int(q.split("-")[0][-1]) + namen[q[0]] + ("#" in q) for q in sh.split() if q[0] != "R"]
    for f in sorted(glob.glob(os.path.join(G, "*.gd"))):
        if f.endswith("waldzonen.gd"):
            continue
        s = open(f, encoding="utf-8").read()
        for i, (name, werte) in enumerate(re.findall(r"(?:const|static var) ([A-Z_]*(?:LIED|MELODIE|TOENE|LAUF|MOTIV)[A-Z_]*) *:?=\s*(\[[-\d., ]+\])", s)):
            w = eval(werte)
            if len(w) < 6:
                continue
            if all(0.4 <= x <= 3.0 for x in w) and any(isinstance(x, float) and x % 1 for x in w):
                import math
                w = [round(12 * math.log2(x)) for x in w]
            out["%s %s %d" % (os.path.basename(f), name, i)] = w
    return out


def _deg(tok, gr, le):
    s = tok.partition(":")[0]
    return None if s[0] == "R" else gr + le[int(s[0]) - 1] + 12 * s.count("'") - 12 * s.count(",") + s.count("#")


def schritte(m):
    return [b - a for a, b in zip(m, m[1:])]


def laengster(a, b):
    """längstes gemeinsames Stück zweier Schrittfolgen, das nicht nur aus Tonwiederholungen oder reiner Tonleiter besteht"""
    best = (0, 0)
    for i in range(len(a)):
        for j in range(len(b)):
            n = 0
            while i + n < len(a) and j + n < len(b) and a[i + n] == b[j + n]:
                n += 1
            st = a[i:i + n]
            if n > best[0] and len(set(st)) >= 3:
                best = (n, j)
    return best


if __name__ == "__main__":
    mel = spiel_melodien()
    schlecht = 0
    for name, m in mel.items():
        a = schritte(m)
        r = []
        for bn, bt in BEKANNT.items():
            b = schritte([int(x) for x in bt.split()])
            n, j = laengster(a, b)
            r.append((n / len(b) if j == 0 else 0.6 * n / len(b), n, bn, j))
        r.sort(reverse=True)
        lang = max(r, key=lambda x: x[1])
        warn = lang[1] >= 7 or (r[0][0] >= 0.6 and r[0][1] >= 5)
        schlecht += warn
        if warn or "-v" in sys.argv:
            print("%s %-52s am ähnlichsten: %s (%d Schritte gleich, %d%%), %s (%d)" % ("!!" if warn else "ok", name, r[0][2], r[0][1], r[0][0] * 100, lang[2], lang[1]))
    # Melodien des Spiels untereinander
    ks = list(mel)
    for i, x in enumerate(ks):
        for y in ks[i + 1:]:
            n, _ = laengster(schritte(mel[x]), schritte(mel[y]))
            if n >= 9 and x.split(",")[0] != y.split(",")[0]:
                print("== %s und %s: %d Schritte gleich" % (x, y, n))
    print("%d Melodien gegen %d bekannte Anfänge geprüft, %d zu ähnlich" % (len(mel), len(BEKANNT), schlecht))
    sys.exit(1 if schlecht else 0)
