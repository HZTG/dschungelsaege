"""Runde 216: fünf harte Lieder, rund zwei Minuten lang, hier komponiert. lieder.py hängt sie an bandlieder.gd an.
Jedes hat Vorspiel, Strophe, Refrain, Breakdown, Bass-Solo und Gitarren-Solo.
Griffe und Bass: Halbtöne über dem Grundton der Tonart, dann die Art, dann :Sechzehntel. Art x = abgedämpft, o = offen, c = klar gezupft. R = Pause.
Schlagzeug: 16 Zeichen je Zeile. k Bassdrum, s Snare, t m h Toms, r Hi-Hat, R offene Hi-Hat, b Becken-Glocke, K großes Becken.
Melodie und Solo wie in lieder.py: Stufe:Schläge.
Am Anschlag erkennt bandhart.gd, wie die Gitarre gespielt wird: 56 abgedämpft, 72 klar, 84 offener Griff, 100 einzelner Solo-Ton."""

MOLL = [0, 2, 3, 5, 7, 8, 10]
PHRYG = [0, 1, 3, 5, 7, 8, 10]
MIXO = [0, 2, 4, 5, 7, 9, 10]
ART = {"x": 56, "c": 72, "o": 84}
SATZ = {"I": 8, "S": 8, "R": 8, "D": 8, "X": 4, "L": 8, "E": 2}

# Schlagzeug zum Wiederverwenden: [Trommeln, Becken]
D = {
 "galopp": ["k.kkk.kkk.kkk.kk", "....s.......s...", "r...r...r...r..."],
 "treib": ["k.....k.k.k.....", "....s.......s...", "r.r.r.r.r.r.r.R."],
 "voll": ["k.k...k.k.k...k.", "....s.......s...", "R...R...R...R..."],
 "vollK": ["k.k...k.k.k...k.", "....s.......s...", "K...R...R...R..."],
 "halb": ["k..k..k.....k...", "........s.......", "b...b...b...b..."],
 "halbK": ["k..k..k.....k...", "........s.......", "K...b...b...b..."],
 "groove": ["k..k....k.k....k", "....s..s....s...", "r.rrr.rrr.rrr.R."],
 "grooveK": ["k..k....k.k....k", "....s..s....s...", "K.r.r.r.r.r.r.R."],
 "leise": ["k.......k.......", "................", "r.r.r.r.r.r.r.r."],
 "ticken": ["k...............", "................", "r...r...r...r..."],
 "wirbel": ["k...k...k...k...", "s.sss.sshhmmttts", "K..............."],
 "wirbel2": ["k.......k.......", "ssssh.h.m.m.t.t.", "................"],
 "rock": ["k.......k.k.....", "....s.......s...", "R.R.R.R.R.R.R.R."],
 "rockK": ["k.......k.k.....", "....s.......s...", "K.R.R.R.R.R.R.R."],
 "strophe": ["k.....k...k.....", "....s.......s...", "r.r.r.r.r.r.r.r."],
 "nichts": ["k...............", "................", "K..............."],
}

HART = [
 {"t": "Stampf, bis der Stumpf wackelt", "wie": "Metal! Der Stumpf wackelt wirklich. Er hat es zugegeben.", "bpm": 160, "grund": 64, "leiter": MOLL, "bass": 28,
  "form": "I S R S R D X L R R E",
  "S": dict(g=["0x:2 0x:1 0x:1 0x:2 0x:1 0x:1 0x:2 6o:2 5o:4", "0x:2 0x:1 0x:1 0x:2 0x:1 0x:1 3o:4 1o:4", "0x:2 0x:1 0x:1 0x:2 0x:1 0x:1 0x:2 6o:2 5o:4", "0x:2 0x:1 0x:1 0x:2 8o:2 7o:4 3o:4"],
   d=["galopp", "galopp", "galopp", "treib"], mel="1:.5 1:.5 1:.5 3:.5 1 R | 1:.5 1:.5 4:.5 3:.5 1 R | 1:.5 1:.5 1:.5 3:.5 5 4 | 3:1.5 2:.5 1 R | 5:.5 5:.5 5:.5 6:.5 5 R | 4:.5 4:.5 5:.5 4:.5 3 R | 3:.5 4:.5 5 1' 7 | 5:3 R"),
  "R": dict(g=["0o:6 0o:6 0o:4", "8o:6 8o:6 8o:2 10o:2", "3o:6 3o:6 3o:4", "10o:6 10o:6 10o:2 11o:2", "0o:6 0o:6 0o:4", "8o:6 8o:6 8o:4", "5o:6 5o:6 5o:4", "7o:4 7x:2 7x:2 7o:4 11o:4"], d=["vollK", "voll", "voll", "voll", "vollK", "voll", "voll", "wirbel"],
   mel="5:1.5 1':.5 3':2 | 3' 2':.5 1':1.5 6 | 5:1.5 7:.5 2':2 | 2' 1':.5 7:1.5 4 | 5:1.5 1':.5 3':2 | 1':.5 1':.5 3' 1' 6 | 4 6 1' 6 | 7#:2 5 R"),
  "D": dict(g=["0x:3 0x:3 0x:2 0o:4 R:2 1o:2", "0x:3 0x:3 0x:2 6o:4 5o:4"], d=["halbK", "halb"], m=["12:4 15:4 18:4 17:4", "12:4 15:4 13:8"]),
  "X": dict(b=["0:2 0:1 0:1 12:2 10:2 7:2 10:2 12:4", "0:2 0:1 0:1 15:2 12:2 10:2 7:2 5:2 6:2", "0:1 0:1 12:1 0:1 0:1 10:1 0:1 0:1 7:1 0:1 0:1 6:1 5:2 3:2", "0:2 3:2 5:2 6:2 7:4 11:4"], d=["ticken"]),
  "L": dict(g=["0o:8 0x:2 0x:2 0x:2 0x:2", "8o:8 8x:2 8x:2 8x:2 8x:2", "3o:8 3x:2 3x:2 3x:2 3x:2", "10o:8 10x:2 10x:2 10x:2 10x:2", "0o:8 0x:2 0x:2 0x:2 0x:2", "8o:8 8x:2 8x:2 8x:2 8x:2", "5o:8 5x:2 5x:2 5x:2 5x:2", "7o:8 11o:8"], d=["vollK", "voll", "voll", "voll", "vollK", "voll", "voll", "wirbel"],
   solo="1' 7:.5 5:.5 3:.5 4:.5 5 | 6:.25 1':.25 3':.25 1':.25 6:.25 1':.25 3':.25 1':.25 2' 1' | 7:.5 5:.5 3:.5 5:.5 7:2 | 7:.25 1':.25 2':.5 1':.5 7:.5 4 5 | 1':.25 7:.25 5:.25 7:.25 1':.25 7:.25 5:.25 3:.25 1 3 | 3:.5 6:.5 1':.5 3':.5 2':.5 1':.5 6 | 6:.25 5:.25 4:.25 5:.25 6:.25 1':.25 2':.25 1':.25 3':2 | 2':.5 7#:.5 5:.5 2:.5 5:2")},

 {"t": "Regen im Werkzeugkasten", "wie": "Grunge. Erst ganz leise, dann rostet es richtig laut.", "bpm": 108, "grund": 67, "leiter": MOLL, "bass": 31,
  "form": "I S R S D X L R E",
  "S": dict(g=["0c:2 7c:2 12c:2 7c:2 15c:2 12c:2 7c:4", "3c:2 10c:2 15c:2 10c:2 19c:2 15c:2 10c:4", "5c:2 12c:2 17c:2 12c:2 20c:2 17c:2 12c:4", "8c:2 15c:2 20c:2 15c:2 7c:2 14c:2 19c:4"],
   b=["0:6 0:2 0:6 1:2", "3:6 3:2 3:6 4:2", "5:6 5:2 5:6 7:2", "8:8 7:8"], d=["leise", "strophe", "strophe", "strophe"],
   mel="R 5 5:.5 4:.5 3 | 3:1.5 2:.5 7,:2 | R 1 4:.5 5:.5 6 | 5:1.5 3:.5 2:2 | R 5 5:.5 4:.5 3 | 3:1.5 5:.5 7:2 | 6 5:.5 4:.5 4:2 | 3:1.5 1:.5 2:2"),
  "R": dict(g=["0o:4 0o:2 0x:2 3o:4 3o:4", "5o:4 5o:2 5x:2 1o:4 1o:4", "0o:4 0o:2 0x:2 3o:4 3o:4", "8o:4 8o:4 7o:4 7o:4"], d=["rockK", "rock", "rock", "rock", "rockK", "rock", "rock", "wirbel2"],
   mel="1':1.5 7:.5 5:2 | 4:1.5 5:.5 6b:2 | 1' 7:.5 5:.5 3 5 | 6:1.5 5:.5 2:2 | 1':1.5 2':.5 3':2 | 1':1.5 6:.5 6b:2 | 5 7 1'  5 | 3:1.5 1:.5 2:2"),
  "D": dict(g=["0o:16", "1o:16", "0o:6 0x:2 0x:2 0x:2 6o:4", "5o:8 1o:8"], d=["halbK", "halb"], m=["12:2 19:2 15:2 19:2 12:2 19:2 15:2 19:2", "13:2 20:2 17:2 20:2 13:2 20:2 17:2 20:2"]),
  "X": dict(b=["0:3 0:3 12:2 10:2 7:2 5:2 3:2", "3:3 3:3 15:2 12:2 10:2 7:4", "5:3 5:3 17:2 15:2 12:2 10:2 8:2", "8:2 7:2 5:2 3:2 1:4 0:4"], d=["ticken", "leise"]),
  "L": dict(g=["0o:4 0o:2 0x:2 3o:4 3o:4", "5o:4 5o:2 5x:2 1o:4 1o:4", "0o:4 0o:2 0x:2 3o:4 3o:4", "8o:4 8o:4 7o:4 7o:4"], d=["rockK", "rock", "rock", "rock", "rockK", "rock", "rock", "wirbel2"],
   solo="1:2 3:.5 4:.5 5 | 6:1.5 5:.5 4 6b, | 1:.5 3:.5 5:.5 1':.5 7:.5 5:.5 3 | 3:.5 1:.5 6,:.5 1:.5 2:2 | 1':1.5 7:.25 5:.25 7 5 | 4:.5 6:.5 1':.5 6:.5 4:.5 2b:.5 6b, | 1:.25 3:.25 4:.25 5:.25 7:.25 5:.25 4:.25 3:.25 5 1' | 1':1.5 6:.5 5:.5 4:.5 2")},

 {"t": "Motoröl und Moos", "wie": "Nu Metal. Knie weich, Kopf runter, und los.", "bpm": 104, "grund": 66, "leiter": PHRYG, "bass": 30,
  "form": "I S R S D X L R E",
  "S": dict(g=["R:16", "R:8 0x:2 0x:2 1o:4", "R:16", "R:8 6o:4 5o:4"], b=["0:3 0:3 0:2 R:2 0:2 1:2 0:2", "0:3 0:3 0:2 R:2 3:2 1:4", "0:3 0:3 0:2 R:2 0:2 1:2 0:2", "0:3 0:3 0:2 6:4 5:4"], d=["groove"],
   m=["12:2 19:2 13:2 19:2 12:2 18:2 13:4", "12:2 19:2 13:2 19:2 15:2 13:2 12:4"],
   mel="1:.5 1:.25 1:.25 3:.5 1:.5 R:.5 1:.5 2 | 1:.5 1:.25 1:.25 3:.5 4:.5 3 R | 5:.5 5:.25 5:.25 4:.5 3:.5 R:.5 3:.5 2 | 1:.5 2:.5 3:.5 2:.5 1 R | 1:.5 1:.25 1:.25 3:.5 1:.5 R:.5 1:.5 2 | 5:.5 5:.25 5:.25 6:.5 5:.5 3 R | 4:.5 4:.25 4:.25 5:.5 6:.5 5 4 | 3:.5 2:.5 1 R:2"),
  "R": dict(g=["0o:3 0o:3 0x:2 3o:4 1o:4", "0o:3 0o:3 0x:2 6o:4 5o:4", "0o:3 0o:3 0x:2 3o:4 1o:4", "8o:8 1o:8"], d=["grooveK", "groove", "groove", "groove", "grooveK", "groove", "groove", "wirbel2"],
   mel="5:3 4:.5 3:.5 | 5:2 5b:2 | 1':3 7:.5 5:.5 | 6:2 4:2 | 5:3 4:.5 3:.5 | 5 1' 7 5 | 1':2 3' 2' | 1':3 R"),
  "D": dict(g=["0o:2 R:2 0x:2 0x:2 R:2 0o:2 1o:4", "0o:2 R:2 0x:2 0x:2 R:2 6o:2 5o:4", "0o:2 R:2 0x:2 0x:2 R:2 0o:2 1o:4", "0x:2 0x:2 0x:2 0x:2 0o:8"], d=["halbK", "halb"], m=["24:8 25:8", "24:4 18:4 19:8"]),
  "X": dict(b=["0:3 12:1 0:2 10:2 0:3 12:1 13:2 12:2", "0:3 7:1 0:2 6:2 0:3 5:1 3:2 1:2", "0:3 12:1 15:2 13:2 12:3 10:1 7:2 6:2", "8:2 7:2 6:2 5:2 3:2 1:2 0:4"], d=["leise", "groove"]),
  "L": dict(g=["0o:3 0o:3 0x:2 3o:4 1o:4", "0o:3 0o:3 0x:2 6o:4 5o:4", "0o:3 0o:3 0x:2 3o:4 1o:4", "8o:8 1o:8"], d=["grooveK", "groove"],
   solo="1':2 2':.5 1':.5 7 | 5b:.5 5:.5 5b:.5 4:.5 1:2 | 1:.25 2:.25 3:.25 5:.25 1':.25 7:.25 5:.25 3:.25 4 2 | 1' 6:.5 4:.5 2:2 | 3':1.5 2':.5 1':2 | 7:.25 1':.25 7:.25 5:.25 5b:.25 5:.25 5b:.25 4:.25 5 1 | 3:.5 5:.5 7:.5 1':.5 3' 2' | 1':3 R")},

 {"t": "Vollgas durchs Unterholz", "wie": "Rock! Festhalten, die Zweige kommen von links.", "bpm": 142, "grund": 69, "leiter": MIXO, "bass": 33,
  "form": "I S R S R D X L R R E",
  "S": dict(g=["0o:2 0x:2 0x:2 3o:2 0x:2 0x:2 5o:4", "0o:2 0x:2 0x:2 3o:2 5o:2 3o:2 0o:4", "0o:2 0x:2 0x:2 3o:2 0x:2 0x:2 5o:4", "10o:4 5o:4 0o:8"], d=["treib", "treib", "treib", "strophe"],
   mel="1:.5 1:.5 3b:.5 3:.5 5 R | 6:.5 5:.5 3:.5 1:.5 3b 1 | 1:.5 1:.5 3b:.5 3:.5 5 6 | 7:1.5 6:.5 5:2 | 5:.5 5:.5 6:.5 5:.5 1' R | 7:.5 6:.5 5:.5 3:.5 3b 1 | 5:.5 6:.5 7:.5 6:.5 5 3 | 2:1.5 4:.5 1:2"),
  "R": dict(g=["0o:4 0o:2 0o:4 0o:2 0x:2 0x:2", "10o:4 10o:2 10o:4 10o:2 10x:2 10x:2", "5o:4 5o:2 5o:4 5o:2 5x:2 5x:2", "0o:4 0o:2 0o:4 3o:2 5o:4", "0o:4 0o:2 0o:4 0o:2 0x:2 0x:2", "10o:4 10o:2 10o:4 10o:2 10x:2 10x:2", "5o:4 5o:4 7o:4 7o:4", "0o:8 0x:2 0x:2 3o:2 4o:2"], d=["vollK", "voll", "voll", "voll", "vollK", "voll", "voll", "wirbel"],
   mel="3 5 5:.5 3:.5 1 | 2:1.5 4:.5 7:2 | 6 1' 1':.5 6:.5 4 | 5:3 R | 3 5 5:.5 6:.5 1' | 2' 1':.5 7:1.5 4 | 6:.5 6:.5 1' 2' 7 | 1':3 R"),
  "D": dict(g=["0o:12 3o:4", "10o:12 5o:4", "0x:4 0x:4 0x:2 0x:2 3o:4", "5o:8 7o:8"], d=["halbK", "halb"], m=["12:2 16:2 19:2 16:2 22:2 19:2 16:4", "10:2 14:2 17:2 14:2 22:2 17:2 14:4"]),
  "X": dict(b=["0:2 0:2 3:2 4:2 7:2 9:2 10:2 9:2", "0:2 0:2 12:2 10:2 9:2 7:2 4:2 3:2", "5:2 5:2 8:2 9:2 12:2 14:2 15:2 14:2", "12:2 10:2 7:2 5:2 3:2 4:2 7:4"], d=["ticken", "strophe"]),
  "L": dict(g=["0o:4 0x:2 0x:2 0o:4 0x:2 0x:2", "0o:4 0x:2 0x:2 3o:4 0x:2 0x:2", "5o:4 5x:2 5x:2 5o:4 5x:2 5x:2", "0o:4 0x:2 0x:2 0o:4 0x:2 0x:2", "7o:4 7x:2 7x:2 7o:4 7x:2 7x:2", "5o:4 5x:2 5x:2 5o:4 5x:2 5x:2", "0o:4 0x:2 0x:2 3o:4 4o:4", "7o:8 7x:2 7x:2 7o:4"], d=["rockK", "rock", "rock", "rock"], sg=57,
   solo="5:.5 6:.5 1':.5 2':.5 3b' 1' | 3b':.25 3':.25 1':.25 6:.25 5:.5 6:.5 1':2 | 1':.5 6:.5 4:.5 6:.5 1':.5 2':.5 4' | 5':1.5 3b':.5 1':2 | 2':.25 4':.25 2':.25 7:.25 5:.5 7:.5 2':2 | 1':.25 2':.25 1':.25 6:.25 4:.5 6:.5 1' 4' | 5':.5 3b':.5 1':.5 6:.5 5:.5 3b:.5 1 | 2:.5 5:.5 7:.5 2':.5 5':2")},

 {"t": "Die Wurzel schläft nicht", "wie": "Alternative Metal. Ganz unten brummt etwas mit.", "bpm": 124, "grund": 65, "leiter": MOLL, "bass": 29,
  "form": "I S R S R D X L R E",
  "S": dict(g=["0x:3 0x:3 3o:3 0x:3 1o:4", "0x:3 0x:3 5o:3 3o:3 0o:4", "0x:3 0x:3 3o:3 0x:3 1o:4", "8o:6 7o:6 3o:4"], d=["treib", "treib", "treib", "groove"], m=["R:16", "R:8 24:2 27:2 31:4"],
   mel="5:1.5 4:.5 3:2 | 4 3:.5 2:.5 1:2 | 5:1.5 4:.5 3 2b | 1:3 R | 5:1.5 6:.5 5:2 | 1' 7:.5 5:.5 4:2 | 5 4 3 2b | 3:1.5 2:.5 1:2"),
  "R": dict(g=["8o:6 8o:6 8o:4", "10o:6 10o:6 10o:4", "0o:6 0o:6 0o:4", "3o:6 3o:6 2o:4", "8o:6 8o:6 8o:4", "10o:6 10o:6 10o:4", "5o:6 5o:6 5o:4", "7o:6 7o:6 7o:4"], d=["vollK", "voll", "voll", "voll", "vollK", "voll", "voll", "wirbel"],
   mel="1':3 7:.5 1':.5 | 2':2 7:2 | 1':1.5 5:.5 5:2 | 7 5 3 2 | 1':3 7:.5 1':.5 | 2' 3' 2' 7 | 1' 6 4 6 | 5:2 7#:2"),
  "D": dict(g=["0x:3 0x:3 0x:3 0x:3 0x:2 0x:2", "0x:3 0x:3 0x:3 0x:3 1o:4", "0x:3 0x:3 0x:3 0x:3 0x:2 0x:2", "6o:8 5o:4 1o:4"], d=["halbK", "halb"], m=["12:3 15:3 19:3 15:3 18:4", "12:3 15:3 19:3 15:3 13:4"]),
  "X": dict(b=["0:3 0:3 12:3 10:3 7:4", "0:3 0:3 15:3 12:3 10:4", "5:3 5:3 17:3 15:3 12:4", "8:2 7:2 5:2 3:2 1:2 3:2 0:4"], d=["ticken", "leise"]),
  "L": dict(g=["8o:6 8o:6 8o:4", "10o:6 10o:6 10o:4", "0o:6 0o:6 0o:4", "3o:6 3o:6 2o:4", "8o:6 8o:6 8o:4", "10o:6 10o:6 10o:4", "5o:6 5o:6 5o:4", "7o:6 7o:6 7o:4"], d=["vollK", "voll", "voll", "voll", "vollK", "voll", "voll", "wirbel"],
   solo="1':1.5 6:.5 3 6 | 7:.5 2':.5 4':1 2':2 | 5:.25 7:.25 1':.25 7:.25 5:.25 4:.25 3:.25 4:.25 5:2 | 7:1.5 5:.5 3:.5 4:.5 2 | 3':1.5 2':.5 1':.5 6:.5 3 | 4:.5 7:.5 2':.25 1':.25 7:.25 4:.25 7:2 | 6:.5 1':.5 4':.5 1':.5 3':.5 1':.5 6 | 5:.5 7#:.5 2':.5 5:.5 7#:2")},
]


def teile_16(text, gross=16):
    """'0x:2 R:4' -> [(Sechzehntel, Wert, Art, Länge)]"""
    out, t = [], 0
    for q in text.split():
        w, _, n = q.partition(":")
        n = int(n)
        if w != "R":
            art = w[-1] if w[-1] in "xoc" else ""
            out.append((t, int(w.rstrip("xoc")), art, n))
        t += n
    assert t == gross, (text, t)
    return out


def bauen(l, L):
    """wie lieder.bauen: ({Stimme: [(Schlag, Note, Dauer, Anschlag)]}, Länge, Ablauf). L = Modul lieder"""
    st = {k: L.Stimme() for k in (L.ROSI, L.TIKI, L.TIKI2, HART_GITARRE, L.RONNY, L.FINE, L.TROMMEL)}
    t0, ablauf, zaehl = 0.0, [], {}
    for name in l["form"].split():
        zaehl[name] = zaehl.get(name, 0) + 1
        nr, n = zaehl[name], SATZ[name]
        q = l[{"I": "S", "E": "R"}.get(name, name)]
        if name == "I":
            n = 4
        ablauf.append((name, t0, n))
        if q.get("mel") and name in "SR":
            for t, m, d in L.melodie(q["mel"], l)[0]:
                st[L.ROSI].dazu(t0 + t, m, d, 100 if name == "R" else 92)
                if name == "R" and nr >= 2 and d >= 0.9:           # zweite Stimme eine Terz oder Quarte darüber
                    hoch = [x for x in range(m + 3, m + 6) if (x - l["grund"]) % 12 in l["leiter"]]
                    st[L.TIKI2].dazu(t0 + t, hoch[0] + 12, d, 68)
        if name == "I":            # der Anfang gehört der Gitarre, die Flöte ruft einmal
            for t, m, d in L.melodie("|".join(l["R"]["mel"].split("|")[6:8]), l)[0]:
                st[L.TIKI].dazu(t0 + 8 + t, m + 12, d, 84)
        if name == "D":
            for t, m, d in L.melodie("|".join(l["S"]["mel"].split("|")[2:4]), l)[0]:
                st[L.TIKI].dazu(t0 + 24 + t, m + 12, d, 80)
        if q.get("solo") and name == "L":
            alt = l["grund"]; l["grund"] = q.get("sg", alt)
            for t, m, d in L.melodie(q["solo"], l)[0]:
                st[HART_GITARRE].dazu(t0 + t, m, d, 100)
            l["grund"] = alt
        for b in range(n):
            tt = t0 + b * 4
            if name == "E":
                if b == 0:
                    st[HART_GITARRE].dazu(tt, l["bass"] + 24, 7.0, 84); st[L.RONNY].dazu(tt, l["bass"], 7.0, 112)
                    st[L.ROSI].dazu(tt, L.in_lage(l["grund"], 64, 75), 6.0, 104); st[L.FINE].dazu(tt, l["bass"] + 36, 1.0, 90)
                    st[L.TROMMEL].dazu(tt, L.GM["k"], 4.0, 112); st[L.TROMMEL].dazu(tt, L.GM["c"], .5, 120)
                continue
            g = teile_16(q["g"][b % len(q["g"])]) if q.get("g") else []
            for i, w, art, lang in g:
                n_ = l["bass"] + 24 + (w % 12 if art != "c" else w)
                if name == "L" and art == "x":     # unter dem Solo macht der Bass die kleinen Schläge
                    continue
                if name == "L" and any(abs(t0 + b * 4 + i / 4 - s[0]) < 0.12 for s in st[HART_GITARRE].n if s[3] == 100):
                    continue                        # Fritz hat nur zwei Hände
                st[HART_GITARRE].dazu(tt + i / 4, n_, lang / 4, ART[art])
            ba = teile_16(q["b"][b % len(q["b"])]) if q.get("b") else [(i, w % 12 + (12 if name in "LI" and w % 12 < 5 and l["bass"] < 31 else 0), a, n2) for i, w, a, n2 in g]
            for i, w, art, lang in ba:
                st[L.RONNY].dazu(tt + i / 4, l["bass"] + w, lang / 4 * 0.94, 112 if name == "X" else 104 if i % 4 == 0 else 92)
            if q.get("m") and (name != "S" or nr >= 2 or l["t"].startswith("Motor")):
                for i, w, art, lang in teile_16(q["m"][b % len(q["m"])]):
                    st[L.FINE].dazu(tt + i / 4, L.in_lage(l["bass"] + 36 + w - 12, 57, 90), lang / 4, 84)
            d = D[q["d"][b % len(q["d"])]]
            if b == n - 1 and name in "ISDX":
                d = D["wirbel2"]
            if name == "I" and b < 2 or name == "S" and nr == 1 and b < 1:
                d = D["ticken"]
            for z, reihe in enumerate(d):
                for i, c in enumerate(reihe):
                    if c != ".":
                        gm = L.GM["k"] if z == 2 and c == "K" else L.GM["c"] if c == "k" else 51 if c == "b" and z == 2 else L.GM[c]
                        st[L.TROMMEL].dazu(tt + i / 4, gm, 0.25 if c != "K" else 2.0, {"k": 112, "s": 112, "K": 100, "r": 76 if i % 4 == 0 else 60, "R": 72, "b": 76}.get(c, 100))
        t0 += n * 4
    return {k: sorted(v.n, key=lambda e: (e[0], e[1])) for k, v in st.items()}, t0, ablauf


HART_GITARRE = (3, 30)
