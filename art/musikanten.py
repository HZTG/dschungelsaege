"""25 kurze Eigen-Melodien, eine je Zone -> musikanten/z01.ogg ... z25.ogg (mono).
Alle Töne sind exakt gleichstufig gestimmt (A4 = 440 Hz), der Takt liegt probengenau fest.
Aufruf: /tmp/.../python art/musikanten.py [nr ...]   (braucht numpy und ffmpeg)

Schreibweise: Stufe[:Schläge], Stufe 1-7, ' = Oktave höher, , = Oktave tiefer, # = Halbton höher, R = Pause, ohne Zahl = 1 Schlag.
Aufbau jeder Melodie: A1 A2 B A2 (je Teil zwei Takte). Akkorde: Stufe je Takt, acht Takte."""
import os, subprocess, sys, wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "musikanten")
DUR = [0, 2, 4, 5, 7, 9, 11]
MOLL = [0, 2, 3, 5, 7, 8, 10]
DORISCH = [0, 2, 3, 5, 7, 9, 10]
MIXO = [0, 2, 4, 5, 7, 9, 10]

# Zone: (Instrument, Schläge/min, Grundton MIDI, Tonleiter, Schläge je Takt, Akkorde, A1, A2, B)
LIEDER = {
 1: ("banjo", 132, 67, DUR, 4, "1 1 4 5 6 4 1 5", "1:.5 2:.5 3 5 3 | 6:.5 5:.5 3 5:2", "4:.5 5:.5 6 1' 6 | 5:.5 3:.5 2 1:2", "6 1' 6:.5 5:.5 3 | 5:.5 4:.5 3:.5 2:.5 5:2"),
 2: ("floete", 92, 72, DUR, 3, "1 4 5 1 6 4 1 1", "3 5 1' | 1':1.5 7:.5 6", "5 4 2 | 1:3", "6 1' 6 | 5:1.5 4:.5 3"),
 3: ("marimba", 116, 65, DORISCH, 4, "1 1 4 1 7 4 1 1", "1:.5 3:.5 5:.5 3:.5 6 5 | 1:.5 3:.5 5:.5 7:.5 5:2", "6:.5 5:.5 4:.5 3:.5 4 2 | 3:.5 2:.5 7,:.5 2:.5 1:2", "7 5:.5 7:.5 1' 7 | 6:.5 5:.5 4:.5 6:.5 5:2"),
 4: ("bass", 108, 43, MIXO, 4, "1 1 7 4 1 1 7 1", "1 1':.5 7:.5 5 R:.5 5:.5 | 1 3:.5 4:.5 5:2", "7, 2:.5 4:.5 5 4 | 3:.5 4:.5 3:.5 2:.5 1:2", "1' 7:.5 5:.5 6 5 | 4:.5 5:.5 4:.5 3:.5 2:2"),
 5: ("banjo", 148, 69, DUR, 4, "1 5 1 5 4 1 5 1", "5:.5 3:.5 5 5:.5 3:.5 5 | 6:.5 4:.5 2 5:2", "5:.5 6:.5 5 4 3 | 2:.5 3:.5 2 1:2", "1':.5 7:.5 6 1' 6 | 5:.5 4:.5 3 2:2"),
 6: ("akkordeon", 126, 62, DUR, 3, "1 1 5 5 4 1 5 1", "5 3:.5 4:.5 5 | 1' 5:2", "4 2:.5 3:.5 4 | 3 1:2", "6 4:.5 5:.5 6 | 5 3:2"),
 7: ("horn", 66, 58, DUR, 4, "1 1 4 1 5 4 1 1", "1:1.5 5:.5 5:2 | 3:1.5 5:.5 1':2", "1' 6 4 6 | 5:4", "2':1.5 1':.5 7 5 | 6 5 3:2"),
 8: ("geige", 104, 69, DUR, 3, "1 6 4 5 1 4 5 1", "3:1.5 4:.5 5 | 1':2 6", "6 5 4 | 5:3", "1' 2' 3' | 2':1.5 1':.5 6"),
 9: ("trommel", 112, 62, MOLL, 4, "1 1 6 7 1 4 5 1", "1:.5 1:.5 5 3:.5 4:.5 5 | 6:.5 5:.5 3 5:2", "6:.5 6:.5 1' 6:.5 5:.5 4 | 7,:.5 2:.5 1 1:2", "1' 7:.5 5:.5 6 4 | 5:.5 4:.5 3:.5 2:.5 5:2"),
 10: ("marimba", 96, 60, MOLL, 3, "1 1 4 5 6 7 1 1", "1:.5 5:.5 3:.5 5:.5 1' | 7:.5 5:.5 3:.5 2:.5 1", "4:.5 1':.5 6:.5 4:.5 2 | 5:.5 7,:.5 2:.5 5:.5 1", "6:.5 1':.5 3':.5 1':.5 6 | 7:.5 2':.5 7:.5 5:.5 5"),
 11: ("floete", 118, 74, DORISCH, 4, "1 4 1 7 4 4 1 1", "1:.5 2:.5 3:.5 5:.5 6 5 | 4:.5 5:.5 6:.5 4:.5 5:2", "1':.5 7:.5 6:.5 5:.5 6 3 | 2:.5 3:.5 2:.5 7,:.5 1:2", "6:.5 1':.5 6 5:.5 6:.5 4 | 3:.5 5:.5 4:.5 2:.5 3:2"),
 12: ("horn", 72, 55, MIXO, 4, "1 7 4 1 7 4 5 1", "5, 1:1.5 2:.5 3 | 4 2 7,:2", "4:1.5 3:.5 4 6 | 5:4", "1' 7 6 4 | 5:1.5 4:.5 2:2"),
 13: ("floete", 88, 76, DUR, 4, "1 1 6 5 4 1 5 1", "1 2 3 5 | 6:1.5 5:.5 3:2", "1' 6 5 3 | 2:1.5 3:.5 5:2", "6 5:.5 6:.5 1' 6 | 5 3 2:2"),
 14: ("geige", 124, 67, DORISCH, 4, "1 1 7 7 1 4 5 1", "1:.5 2:.5 3:.5 1:.5 5 5 | 4:.5 5:.5 4:.5 3:.5 1:2", "2:.5 3:.5 4:.5 2:.5 7, 2 | 4:.5 3:.5 2:.5 7,:.5 1:2", "5:.5 6:.5 7:.5 5:.5 1' 7 | 6:.5 5:.5 4:.5 6:.5 5:2"),
 15: ("akkordeon", 104, 64, MOLL, 4, "1 5 1 5 4 1 5 1", "1 R:.5 1:.5 3:.5 2:.5 1 | 5:1.5 4:.5 2:2", "3 R:.5 3:.5 5:.5 4:.5 3 | 2:1.5 7,:.5 1:2", "6:1.5 5:.5 4 6 | 5:1.5 3:.5 1:2"),
 16: ("trommel", 138, 57, MOLL, 4, "1 6 7 1 1 6 7 1", "1:.5 1:.5 1' 7:.5 5:.5 5 | 6:.5 6:.5 5 3:2", "4:.5 4:.5 7 6:.5 5:.5 4 | 5:.5 4:.5 2 1:2", "1':.5 7:.5 1' 3' 1' | 7:.5 6:.5 5 6:2"),
 17: ("bass", 84, 40, MOLL, 3, "1 1 6 7 4 1 5 1", "1:1.5 2:.5 3 | 5:2 3", "6 5 4 | 2:1.5 3:.5 2", "4 6 1' | 5:2 3"),
 18: ("marimba", 108, 72, DUR, 4, "1 3 4 5 6 3 4 1", "5:.5 1':.5 3':.5 1':.5 5 3 | 7:.5 5:.5 3:.5 5:.5 7:2", "6:.5 1':.5 6:.5 4:.5 6 1' | 7:.5 5:.5 2':.5 7:.5 1':2", "3':.5 2':.5 1':.5 6:.5 1' 3' | 2':.5 7:.5 5:.5 3:.5 5:2"),
 19: ("trommel", 94, 69, DUR, 4, "1 6 2 5 4 3 2 1", "1 3:.5 5:.5 7 5 | 6 3:.5 5:.5 1':2", "2':.5 1':.5 6 4 6 | 5 2:.5 3:.5 1:2", "6 1':.5 6:.5 4 1' | 7 5:.5 7:.5 3:2"),
 20: ("floete", 72, 71, DORISCH, 3, "1 7 4 1 6 7 4 1", "5:2 1' | 7:1.5 6:.5 5", "4:2 6 | 5:3", "1':2 2' | 7 6 4"),
 21: ("geige", 112, 74, DUR, 3, "4 5 3 6 4 5 1 1", "6 1' 3' | 2':2 5", "7:.5 1':.5 7 5 | 6:3", "4 6 1' | 7:.5 6:.5 5 2"),
 22: ("banjo", 120, 72, DUR, 3, "1 4 1 5 6 4 5 1", "1:.5 3:.5 5:.5 1':.5 5 | 6:.5 1':.5 6:.5 4:.5 6", "5:.5 1':.5 3':.5 1':.5 5 | 2:.5 5:.5 7:.5 5:.5 1'", "3':.5 1':.5 6:.5 1':.5 3' | 2':.5 7:.5 5:.5 7:.5 2'"),
 23: ("akkordeon", 80, 69, MOLL, 3, "1 4 7 3 6 4 5 1", "3 1' 7 | 6:2 4", "2 7 6 | 5:3", "1' 3' 2' | 1':1.5 6:.5 4"),
 24: ("marimba", 128, 76, DUR, 4, "1 5 6 4 1 5 4 1", "1':.5 5:.5 3:.5 5:.5 1' 3' | 2':.5 7:.5 5:.5 7:.5 2':2", "6:.5 1':.5 3':.5 1':.5 6 5 | 4:.5 6:.5 1':.5 6:.5 1':2", "3' 2':.5 1':.5 5 3' | 2':.5 1':.5 7:.5 5:.5 7:2"),
 25: ("horn", 60, 53, MOLL, 4, "1 6 7 1 4 6 5 1", "1 3 5 1' | 6:3 5", "7:1.5 6:.5 5 4 | 5:4", "4 6 1' 3' | 2':1.5 1':.5 6:2"),
}


def hz(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def ton(tok, grund, leiter):
    s, _, d = tok.partition(":")
    dur = float(d) if d else 1.0
    if s[0] == "R":
        return None, dur
    st = int(s[0]) - 1
    return grund + leiter[st] + 12 * s.count("'") - 12 * s.count(",") + s.count("#"), dur


def huelle(n, an, ab):
    e = np.ones(n)
    a = min(n, int(an * SR)); b = min(n, int(ab * SR))
    e[:a] = np.linspace(0, 1, a)
    e[n - b:] *= np.linspace(1, 0, b) ** 1.5
    return e


def saite(f, sek, hell, halt):
    """Gezupfte Saite aus Teiltönen: exakt gestimmt (Karplus-Strong wäre auf ganze Proben gerundet)"""
    t = np.arange(int(sek * SR)) / SR
    x = np.zeros(len(t))
    for k in range(1, 15):
        if f * k > SR * 0.45:
            break
        amp = np.sin(np.pi * k * 0.18) / k ** (1.0 if hell else 1.5)
        x += amp * np.sin(2 * np.pi * f * k * t + k) * np.exp(-t * (1.0 / halt + k * (1.1 if hell else 1.8)))
    return x * huelle(len(t), 0.002, 0.03)


def klang(inst, f, sek):
    lang = {"banjo": 0.9, "marimba": 0.9, "trommel": 1.4, "bass": 1.0}.get(inst)
    n = int((sek * 0.95 + 0.08 if lang is None else lang) * SR)
    t = np.arange(n) / SR
    if inst == "banjo":
        return saite(f, n / SR, True, 0.35)
    if inst == "bass":
        return saite(f, n / SR, False, 0.7) * 1.3
    if inst == "marimba":
        return (np.sin(2 * np.pi * f * t) * np.exp(-t * 5) + 0.28 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t * 16) + 0.06 * np.sin(2 * np.pi * 10 * f * t) * np.exp(-t * 40)) * huelle(n, 0.003, 0.05)
    if inst == "trommel":  # Zungentrommel: weich, mit Oktave und Duodezime
        return (np.sin(2 * np.pi * f * t) * np.exp(-t * 3) + 0.35 * np.sin(4 * np.pi * f * t) * np.exp(-t * 5) + 0.15 * np.sin(6 * np.pi * f * t) * np.exp(-t * 9)) * huelle(n, 0.005, 0.1)
    vib = np.clip((t - 0.25) * 4, 0, 1)
    ph = 2 * np.pi * f * t
    if inst == "floete":
        ph = ph + 0.010 * f / 5.2 * np.sin(2 * np.pi * 5.2 * t) * vib * 0.6
        x = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph) + 0.02 * np.random.default_rng(1).normal(size=n)
        return x * huelle(n, 0.035, 0.08) * 0.8
    if inst == "geige":
        ph = ph + 0.006 * f / 5.6 * np.sin(2 * np.pi * 5.6 * t) * vib
        form = lambda q: 1.0 + 0.9 * np.exp(-((q - 900) / 500) ** 2) + 0.7 * np.exp(-((q - 2600) / 800) ** 2)
        x = sum(np.sin(k * ph) / k ** 1.25 * form(f * k) for k in range(1, 13) if f * k < SR * 0.45)
        return x * huelle(n, 0.05, 0.08) * 0.45
    if inst == "akkordeon":
        x = sum((np.sin(k * ph) + np.sin(k * ph * 1.0015)) / k ** (1.1 if k % 2 else 1.6) for k in range(1, 12) if f * k < SR * 0.45)
        return x * huelle(n, 0.03, 0.07) * 0.34
    # horn (Alphorn)
    auf = np.clip(t * 9, 0, 1)
    x = sum(np.sin(k * ph) * np.exp(-0.42 * (k - 1)) * auf ** (k * 0.4) for k in range(1, 10) if f * k < SR * 0.45)
    return x * huelle(n, 0.06, 0.12) * 0.75


def spielen(nr):
    inst, bpm, grund, leiter, takt, akk, a1, a2, b = LIEDER[nr]
    s = 60.0 / bpm
    teile = [a1, a2, b, a2]
    laenge = 8 * takt * s
    out = np.zeros(int((laenge + 1.6) * SR))

    def dazu(x, t0, vol):
        i = int(round(t0 * SR))
        x = x[: len(out) - i]
        out[i:i + len(x)] += x * vol

    t = 0.0
    noten = []
    for ti, teil in enumerate(teile):
        toks = [q for q in teil.split() if q != "|"]
        summe = sum(ton(q, grund, leiter)[1] for q in toks)
        assert abs(summe - 2 * takt) < 1e-6, (nr, ti, summe)
        assert abs(sum(ton(q, grund, leiter)[1] for q in teil.split("|")[0].split()) - takt) < 1e-6, (nr, ti, "Takt 1")
        for q in toks:
            m, d = ton(q, grund, leiter)
            if m is not None:
                noten.append((t, d))
                dazu(klang(inst, hz(m), d * s), t * s, 0.95 if abs(t % takt) < 1e-6 else 0.8)
            t += d
    # Begleitung: leiser Grundton auf der Eins, Akkordtöne auf den anderen Schlägen
    tief = grund
    while tief > 50: tief -= 12
    for takt_i, st in enumerate(akk.split()):
        k = int(st) - 1
        stufen = [leiter[(k + z) % 7] + 12 * ((k + z) // 7) for z in (0, 2, 4)]
        for sch in range(takt):
            t0 = (takt_i * takt + sch) * s
            if sch == 0 or (takt == 4 and sch == 2):
                dazu(saite(hz(tief + stufen[0 if sch == 0 else 2] - (12 if tief + stufen[2] > 60 and sch else 0)), 0.8, False, 0.5), t0, 0.34)
            else:
                for z in (1, 2):
                    dazu(saite(hz(tief + 12 + stufen[z]), 0.4, True, 0.16), t0, 0.12)
    # kleiner Raum (zwei leise Echos)
    d1, d2 = int(0.043 * SR), int(0.091 * SR)
    nass = out.copy(); nass[d1:] += out[:-d1] * 0.16; nass[d2:] += out[:-d2] * 0.1
    nass *= 0.8 / np.max(np.abs(nass))
    nass[-int(0.2 * SR):] *= np.linspace(1, 0, int(0.2 * SR))
    pfad = os.path.join(OUT, "z%02d" % nr)
    with wave.open(pfad + ".wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((nass * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", pfad + ".wav", "-c:a", "libvorbis", "-q:a", "1", pfad + ".ogg"], check=True)
    os.remove(pfad + ".wav")
    return laenge, noten


def melodie(nr):
    """[ms, Note, Dauer in ms, ...] der Melodie: danach bewegen sich die Figuren (musikanten.gd)"""
    inst, bpm, grund, leiter, takt, akk, a1, a2, b = LIEDER[nr]
    t, aus = 0.0, []
    for q in " ".join([a1, a2, b, a2]).split():
        if q != "|":
            m, d = ton(q, grund, leiter)
            if m is not None:
                aus += [round(t * 60000 / bpm), m, round(d * 60000 / bpm)]
            t += d
    return aus


def noten_schreiben():
    with open(os.path.join(OUT, "noten.gd"), "w", encoding="utf-8") as f:
        f.write("## Erzeugt von art/musikanten.py: Melodie je Zone als [ms, MIDI-Note, Dauer in ms, ...]\nconst NOTEN := {\n")
        for nr in LIEDER:
            f.write("\t%d: %s,\n" % (nr, melodie(nr)))
        f.write("}\n")


if __name__ == "__main__":  # "noten" schreibt nur die Notenliste neu, ohne die Aufnahmen anzufassen
    os.makedirs(OUT, exist_ok=True)
    noten_schreiben()
    if sys.argv[1:] == ["noten"]:
        sys.exit()
    for nr in ([int(a) for a in sys.argv[1:]] or LIEDER):
        l, n = spielen(nr)
        print(nr, LIEDER[nr][0], "%.1f s" % l, len(n), "Töne")
