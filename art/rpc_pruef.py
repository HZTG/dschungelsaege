#!/usr/bin/env python3
"""Prüft alle Netz-Aufrufe im Spiel: python3 art/rpc_pruef.py (Update 224, nach dem unwrap_fx-Fehler aus 222).
Jeder Aufruf .rpc()/.rpc_id() und jeder Aufruf einer Funktion aus dem Spiel braucht (mit .rpc: eine Funktion mit @rpc) die passende Zahl Angaben
und bei festen Werten die passende Art. rpc_id(1, ..) braucht any_peer und call_local, sonst hört der Gastgeber sich selbst nicht.
shortcut: Wem ein Objekt gehört, rät er am Namen (gleicher Name in mehreren Dateien: eine passende genügt), genauer erst mit Typen."""
import glob, os, re, sys

WURZEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
NUR_WIRT = ("frage.gd",)  # läuft nur beim Gastgeber, er fragt sich selbst
NUR_GAST = ("req_hello", "req_steam_gast")  # main._on_connected, läuft nur beim Gast
GODOT = set("""play stop start bind call emit append add remove insert clear get set has find reset update size show hide connect wait pop push load save open close format hash name text color length count sort fill slice queue_free draw setup""".split())  # so heißen auch Funktionen der Engine
AUF, ZU = "([{", ")]}"


def kahl(t):
    """Kommentare weg, Texte innen mit x gefüllt: so zählen Kommas und Klammern darin nicht"""
    aus, i = [], 0
    while i < len(t):
        c = t[i]
        if c == "#":
            while i < len(t) and t[i] != "\n":
                aus.append(" "); i += 1
            continue
        if c in "\"'":
            q = c * 3 if t[i:i + 3] == c * 3 else c
            j = i + len(q)
            while j < len(t) and t[j:j + len(q)] != q:
                j += 2 if t[j] == "\\" else 1
            j = min(len(t), j + len(q))
            aus.append(c + "".join("\n" if z == "\n" else "x" for z in t[i + 1:j - 1]) + c)
            i = j
            continue
        aus.append(c); i += 1
    return "".join(aus)


def klammer(t, i):
    """t[i] ist die offene Klammer. Gibt (Teile, Ende)"""
    tief, teile, von = 0, [], i + 1
    for j in range(i, len(t)):
        if t[j] in AUF:
            tief += 1
        elif t[j] in ZU:
            tief -= 1
            if tief == 0:
                teile.append(t[von:j])
                return [x.strip() for x in teile if x.strip()], j
        elif t[j] == "," and tief == 1:
            teile.append(t[von:j]); von = j + 1
    return [], len(t)


def art(x):
    if re.fullmatch(r"-?\d+", x): return "int"
    if re.fullmatch(r"-?\d+\.\d*", x): return "float"
    if re.match(r"&?[\"'][^\"']*[\"']$", x): return "String"
    if x in ("true", "false"): return "bool"
    if x[:1] == "[" and x[-1:] == "]" and x.count("[") == 1: return "Array"
    if x[:1] == "{" and x[-1:] == "}" and x.count("{") == 1: return "Dictionary"
    m = re.match(r"(Vector[234]i?|Color|Transform3D|Packed\w+Array)\(", x)
    return m.group(1) if m and x.endswith(")") and klammer(x, x.index("("))[1] == len(x) - 1 else ""


def passt(hat, will):
    return not hat or not will or hat == will or will == "Variant" or (hat, will) in (("int", "float"), ("float", "int"), ("String", "StringName"), ("int", "bool"), ("bool", "int"), ("float", "bool"), ("bool", "float")) \
        or hat == "Array" and will.startswith(("Packed", "Array"))


def lesen():
    texte, funk, eltern = {}, {}, {}
    for p in sorted(glob.glob(os.path.join(WURZEL, "*.gd"))):
        d = os.path.basename(p)
        roh = open(p, encoding="utf-8").read()
        texte[d] = t = kahl(roh)
        m = re.search(r'^extends\s+"res://([^"]+)"', roh, re.M)
        eltern[d] = m.group(1) if m else None
        for m in re.finditer(r"^([ \t]*)((?:@rpc(?:\([^)]*\))?\s+)?)(?:static\s+)?func\s+(\w+)\s*\(", t, re.M):
            a, _ = klammer(t, m.end() - 1)
            anm = ""
            if m.group(2):
                anm = roh[m.start(2):m.end(2)] if len(roh) == len(t) else m.group(2)
            funk.setdefault(d, {})[m.group(3)] = {"d": d, "n": m.group(3), "rpc": bool(m.group(2)), "anm": anm,
                "arten": [(re.search(r":\s*([\w]+)", x.split("=")[0]) or [None, ""])[1] for x in a], "min": sum("=" not in x for x in a), "max": len(a)}
    return texte, funk, eltern


def main():
    texte, funk, eltern = lesen()
    for d, t in texte.items():
        assert len(t) == len(open(os.path.join(WURZEL, d), encoding="utf-8").read()), d
    kinder = {}
    for d, e in eltern.items():
        kinder.setdefault(e, []).append(d)

    def kette(d):
        aus = []
        while d in texte:
            aus.append(d); d = eltern[d]
        return aus

    def unten(d):
        return [d] + [x for k in kinder.get(d, []) for x in unten(k)]

    def finde(d, name):
        for x in kette(d):
            if name in funk.get(x, {}):
                return [funk[x][name]]
        return [funk[x][name] for x in unten(d) if name in funk.get(x, {})]

    ueberall = {}
    for d in funk:
        for n, f in funk[d].items():
            ueberall.setdefault(n, []).append(f)
    netz = {n for n, l in ueberall.items() if any(f["rpc"] for f in l)}
    schlecht, zahl = [], 0
    for d, t in texte.items():
        for m in re.finditer(r"(?<![\w])((?:[\w\]\)]+\s*\.\s*)*)(\w+)\.rpc(_id)?[ \t]*\(|(?<![\w.])((?:[\w]+\.)*)(\w+)[ \t]*\(", t):
            fern = m.group(2) is not None
            vor, name = (m.group(1) or "", m.group(2)) if fern else (m.group(4) or "", m.group(5))
            if not fern and (name not in ueberall or re.search(r"func\s+$", t[:m.start()][-12:])):
                continue
            if name in ("self", "super"):
                continue
            vorher = t[m.start() - 1:m.start()]
            arg, _ = klammer(t, m.end() - 1)
            zeile = t.count("\n", 0, m.start()) + 1
            zahl += 1
            if fern and m.group(3):
                if not arg:
                    schlecht.append(f"{d}:{zeile} {name}.rpc_id ohne Empfänger"); continue
                wer, arg = arg[0], arg[1:]
            else:
                wer = ""
            v = vor.replace(" ", "").rstrip(".")
            wahl = finde(d, name) if v in ("", "self") and vorher not in (".", ")", "]") else []
            fest = bool(wahl)
            if not wahl:
                if v in ("", "self") and vorher not in (".", ")", "]") and not fern:
                    continue
                if not fern and name not in netz and name in GODOT:
                    continue
                besitzer = v.split(".")[-1] + ".gd"
                wahl = finde(besitzer, name) if besitzer in texte else []
                wahl = wahl or ueberall.get(name, [])
            if fern:
                n_rpc = [f for f in wahl if f["rpc"]]
                if not n_rpc:
                    schlecht.append(f"{d}:{zeile} {vor}{name}: keine @rpc-Funktion mit dem Namen"); continue
                wahl = n_rpc
            elif not wahl:
                continue
            gut = [f for f in wahl if f["min"] <= len(arg) <= f["max"]]
            if not gut:
                schlecht.append(f"{d}:{zeile} {vor}{name}: {len(arg)} Angaben, gebraucht " + " oder ".join(sorted({f"{f['min']}..{f['max']} ({f['d']})" for f in wahl}))); continue
            if not any(all(passt(art(a), w) for a, w in zip(arg, f["arten"])) for f in gut):
                schlecht.append(f"{d}:{zeile} {vor}{name}: falsche Art {[art(a) for a in arg]}, gebraucht {gut[0]['arten']} ({gut[0]['d']})")
            if wer == "1" and not d.endswith("_zweit.gd") and d not in NUR_WIRT and name not in NUR_GAST and "is_server()" not in t[max(0, m.start() - 900):m.start()]:
                anm = [f["anm"] for f in gut]
                if not any("any_peer" in a for a in anm):
                    schlecht.append(f"{d}:{zeile} {vor}{name}: geht an den Gastgeber, aber ohne any_peer ({gut[0]['d']})")
                elif not any("call_local" in a for a in anm):
                    schlecht.append(f"{d}:{zeile} {vor}{name}: der Gastgeber kann sich selbst nicht rufen, call_local fehlt ({gut[0]['d']})")
    print("\n".join(schlecht))
    print(f"{zahl} Aufrufe geprüft, {len(schlecht)} Fehler")
    return bool(schlecht)


if __name__ == "__main__":
    sys.exit(main())
