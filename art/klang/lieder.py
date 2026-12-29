"""Update 187: die eigenen Lieder der Band. Hier komponiert, von hier kommen
  bandlieder.gd   (Jukebox, Band, Mitspielen: sieben Stimmen als Text)
  lieder/*.mid    (Bibliothek: die 25 Zonen-Melodien aus art/musikanten.py als Datei zum Laden)
Aufruf: python art/klang/lieder.py            (braucht nur Python)

Melodie: Stufe[:Schläge], ' = Oktave höher, , = tiefer, # b = Halbton, R = Pause, | = Taktstrich.
Akkorde: je Takt eine Stufe der Tonleiter, / teilt den Takt, M m 7 ändern die Art (5M = Dur-Fünfer in Moll).
Muster: ein Zeichen je Achtel. Gitarre D ab, U auf, B Basston, 1 bis 4 einzelne Saite. Bass 1 Grundton, 5 Quinte, 8 Oktave,
3 Terz, L Schritt zum nächsten Akkord. Marimba 1 bis 6 Akkordtöne von unten nach oben, 8 Zweiklang. Trommeln siehe GM."""
import os, struct, sys
import re
import hart_lieder

HIER = os.path.dirname(os.path.abspath(__file__))
WURZEL = os.path.join(HIER, "..", "..")
DUR = [0, 2, 4, 5, 7, 9, 11]
MOLL = [0, 2, 3, 5, 7, 8, 10]
DORISCH = [0, 2, 3, 5, 7, 9, 10]
MIXO = [0, 2, 4, 5, 7, 9, 10]
GM = {"c": 36, "t": 41, "m": 45, "h": 48, "s": 38, "b": 76, "r": 42, "R": 46, "k": 49}
# Stimme: (Nummer, GM-Instrument). Daran erkennt bandsatz.gd, wer was spielt
ROSI, TIKI, TIKI2, FRITZ, RONNY, FINE, TROMMEL = (0, 53), (1, 73), (2, 73), (3, 25), (4, 32), (5, 12), (6, 0)

LIEDER = [
 {"t": "Hin und her", "wie": "Das Lied der Dschungelsäge. Vor, zurück, und der Baum fällt um.", "bpm": 112, "grund": 67, "leiter": DUR,
  "form": "I S R S R B R E",
  "S": ("6 5 4 1 6 5 4 5", "3:1.5 3:.5 6 5 | 4:.5 3:.5 2:3 | 1:1.5 1:.5 4 3 | 2:.5 1:.5 5,:3 | 6,:1.5 7,:.5 1 3 | 2:1.5 3:.5 4 2 | 1 6 5 4 | 5:2 2 R"),
  "R": ("1 4 5 1 6 4 5 1", "5,:.5 1:.5 5,:.5 2:.5 5,:.5 3:.5 5 | 4:.5 3:.5 2:.5 1:.5 6,:2 | 5,:.5 2:.5 5,:.5 3:.5 5,:.5 4:.5 5 | 4:.5 3:.5 2:.5 1:.5 3:2 | 3:.5 5:.5 3:.5 6:.5 3:.5 7:.5 1' | 6:1.5 5:.5 4 1' | 7:.5 6:.5 5:.5 4:.5 2 5 | 1:3 R"),
  "B": ("4 5 3 6 4 5 5 5", "1':2 6 4 | 2':2 7 5 | 3':1.5 2':.5 7 5 | 6:3 R | 4:.5 5:.5 6 1' 6 | 5:.5 6:.5 7 2' 7 | 2':.5 1':.5 7:.5 6:.5 5:.5 4:.5 3:.5 2:.5 | 5,:1 R:3"),
  "muster": {"S": dict(g="B.DUB.DU", b="1...5..L", m="", c="c...t.m.", r="r.r.r.r."), "R": dict(g="B.DUBUDU", b="1.1.5.5L", m="1.3.4.3.", c="c.sct.sh", r="rrrrrrrr"),
   "B": dict(g="D...D...", b="1.......", m="1234543.", c="c.......", r="r...r...")}},

 {"t": "Kapi in der Badewanne", "wie": "Ganz gemütlich. Blubb.", "bpm": 92, "grund": 65, "leiter": DUR, "swing": 0.62,
  "form": "I S R B R E",
  "S": ("1 4 1 5 1 4 5 1", "3 5:.5 5:.5 6:.5 5:.5 3 | 4:.5 4:.5 6 4:2 | R:.5 3:.5 5:.5 3:.5 1' 6 | 5:3 R | 3 5:.5 5:.5 6:.5 5:.5 3 | 4:.5 4:.5 1' 6:2 | R:.5 7:.5 6:.5 5:.5 4 2 | 1:3 R"),
  "R": ("6 2 5 1 6 4 5 1", "1' 1' 6:2 | R:.5 4:.5 6:.5 4:.5 2:2 | 7 7 5:2 | R:.5 3:.5 5:.5 3:.5 1:2 | 1' 1' 6:2 | R:.5 6:.5 1':.5 2':.5 6:2 | 7:.5 1':.5 7:.5 5:.5 4 2 | 1:3 R"),
  "B": ("4 1 2 5 4 3 2 5", "6:1.5 5:.5 4:2 | 5:1.5 4:.5 3:2 | 4:1.5 3:.5 2 4 | 5:3 R | 1':1.5 7:.5 6:2 | 7:1.5 5:.5 3:2 | 2:.5 3:.5 4:.5 6:.5 2' 1' | 7:3 R"),
  "muster": {"S": dict(g="..D...D.", b="1..15.3.", m="", c="..b.c.b.", r="r.rrr.rr"), "R": dict(g="..DU..DU", b="1..15.8L", m="..8...8.", c="..s.c.sh", r="rrRrrrRr"),
   "B": dict(g="1.2.3.2.", b="1...5...", m="1.3.5.3.", c="c.....b.", r="r.r.r.r.")}},

 {"t": "Der Specht hat Schluckauf", "wie": "Schnell und frech. Hick!", "bpm": 150, "grund": 67, "leiter": DUR,
  "form": "I S R S R B R E",
  "S": ("1 1 4 1 5 4 5 1", "1:.5 1:.5 1:.5 3:.5 5 R | 5:.5 5:.5 5:.5 6:.5 3 R | 4:.5 4:.5 4:.5 6:.5 1' 6 | 5:3 R | 2:.5 2:.5 2:.5 4:.5 7 R | 6:.5 6:.5 6:.5 5:.5 4 R | 3:.5 4:.5 5:.5 3:.5 2 7, | 1:3 R"),
  "R": ("1 1 4 5 5 4 5 1", "R:.5 5:.5 1' R:.5 5:.5 1' | 7:.5 6:.5 5 3:2 | R:.5 4:.5 1' R:.5 4:.5 1' | 6:.5 5:.5 3 2:2 | R:.5 5:.5 2' R:.5 5:.5 2' | 1':.5 7:.5 6 4:2 | 3:.5 3:.5 5:.5 5:.5 7:.5 6:.5 5:.5 2:.5 | 1 R 1' R"),
  "B": ("6 3 4 1 6 3 4 5", "6:2 1':2 | 7:1.5 5:.5 3:2 | 4:2 6 1' | 5:3 R | 6:2 1':2 | 7:1.5 5:.5 3:2 | 4:.5 5:.5 6:.5 7:.5 1' 2' | 7:3 R"),
  "muster": {"S": dict(g="B.D.B.D.", b="1...5...", m="", c="c.b.c.bb", r="r.R.r.R."), "R": dict(g="B.DUB.DU", b="1.5.1.5L", m="13243243", c="c.s.c.ss", r="rrRrrrRr"),
   "B": dict(g="1.3.2.3.", b="1...1..L", m="1...3...", c="c...t...", r="r...r...")}},

 {"t": "Mondlicht im Harzeimer", "wie": "Langsamer Walzer für zwei. Oder für einen und einen Baum.", "bpm": 104, "grund": 62, "leiter": MOLL, "takt": 3,
  "form": "I S R B R E",
  "S": ("1 1 6 3 4 1 5M 5M 1 3 4 1 4 6 5M 1", "5, 1 2 | 3:2 2 | 1:1.5 7,:.5 6, | 5,:3 | 4 3 2 | 3:2 1 | 7,#:1.5 1:.5 2 | 5,:3 | 5, 1 2 | 3:2 5 | 6:1.5 5:.5 4 | 3:3 | 4 3 2 | 1:2 6, | 7,#:1.5 2:.5 4 | 1:2 R"),
  "R": ("6 7 3 1 4 7 3 5M 6 7 3 1 4 5M 1 1", "1':2 6 | 7:2 4 | 5:1.5 4:.5 3 | 1:3 | 4:2 6 | 7:1.5 6:.5 4 | 5:3 | 2:2 R | 1':2 6 | 7:2 2' | 3':1.5 2':.5 7 | 5:3 | 4 5 6 | 5 4 2 | 1:3 | 1:2 R"),
  "B": ("3 7 6 5 3 7 4 5M", "5 7 3' | 2':2 7 | 1' 6 3 | 5:3 | 5 7 3' | 2':1.5 1':.5 7 | 6 5 4 | 5:2 R"),
  "muster": {"S": dict(g="B.3.4.", b="1.....", m="", c="c.....", r="..r.r."), "R": dict(g="B.D.D.", b="1....L", m="1.3.5.", c="c.b.b.", r="r.r.r."),
   "B": dict(g="1.2.3.", b="1.....", m="123454", c="......", r="....r.")}},

 {"t": "Affen klauen keine Noten", "wie": "Die Affen sagen, sie waren es nicht. Zum Tanzen.", "bpm": 126, "grund": 65, "leiter": DUR,
  "form": "I S R S R B R E",
  "S": ("1 1 4 5 1 1 5 1", "3:.5 3 5:1.5 3 | 5:.5 5 3:1.5 1 | 4:.5 4 6:1.5 4 | 5:2.5 R:1.5 | 3:.5 3 5:1.5 3 | 6:.5 5 3:1.5 1 | 2:.5 3 4:1.5 7, | 1:3 R"),
  "R": ("4 1 5 1 4 1 5 1", "6:.5 6:.5 6 1':.5 6 4:.5 | 5:3 R | 5:.5 5:.5 5 7:.5 5 4:.5 | 3:3 R | 6:.5 6:.5 6 1':.5 6 4:.5 | 5:.5 6:.5 5 3:2 | 2:.5 2:.5 4 7:.5 6 5:.5 | 1':3 R"),
  "B": ("6 3 4 1 6 3 2 5", "1':1.5 7:.5 6 3 | 5:1.5 4:.5 3:2 | 4:1.5 5:.5 6 4 | 3:3 R | 1':1.5 7:.5 6 3 | 5:1.5 7:.5 5:2 | 6:.5 5:.5 4:.5 3:.5 4 6 | 5:3 R"),
  "muster": {"S": dict(g="D..U.UD.", b="1..15.5.", m="", c="c.bmc.b.", r="rRrrrRrr"), "R": dict(g="D.DU.UDU", b="1..15.8L", m="1.34.13.", c="c.bmt.hs", r="rRrrrRrr"),
   "B": dict(g="1.3.2.3.", b="1..1....", m="5..3..1.", c="c..c....", r="r.r.r.r.")}},

 {"t": "Opas Stiefel tanzen allein", "wie": "Stampfen erwünscht. Die Stiefel fangen an.", "bpm": 184, "grund": 64, "leiter": DORISCH, "takt": 3, "schlag": 1.5,
  "form": "I S S R R S B R R E",
  "S": ("1 1 7 7 1 1 7 1", "1:.5 3:.5 5:.5 4:.5 3:.5 2:.5 | 1 5,:.5 1:1.5 | 7,:.5 2:.5 4:.5 3:.5 2:.5 1:.5 | 2 7,:.5 5,:1.5 | 1:.5 3:.5 5:.5 6:.5 5:.5 4:.5 | 5 3:.5 1:1.5 | 4:.5 3:.5 2:.5 3 7,:.5 | 1:2 R"),
  "R": ("1/4 3 7/5 7 1 5/4 7 1", "5 5:.5 6:1.5 | 7 6:.5 5:1.5 | 4 4:.5 5:1.5 | 6 5:.5 4:1.5 | 5 5:.5 1':1.5 | 7 5:.5 6:1.5 | 5:.5 4:.5 3:.5 2 7,:.5 | 1:2 R"),
  "B": ("4 1 4 5 4 1 7 7", "6 1':.5 6:1.5 | 5 3:.5 1:1.5 | 4 6:.5 1':1.5 | 2':1.5 7:1.5 | 6 1':.5 6:1.5 | 5 6:.5 5 3:.5 | 4:.5 5:.5 4:.5 2 4:.5 | 7:2 R"),
  "muster": {"S": dict(g="B.UD.U", b="1..5..", m="", c="c.bt.b", r="r.rr.r"), "R": dict(g="D.UD.U", b="1.15.L", m="135135", c="c.st.s", r="rrrrrr"),
   "B": dict(g="1.2.3.", b="1.....", m="1.3.5.", c="c.....", r="r..r..")}},

 {"t": "Regen auf dem Bananenblatt", "wie": "Weich und warm, für verregnete Nachmittage.", "bpm": 108, "grund": 65, "leiter": DUR, "sieben": True,
  "form": "I S R S R B R E",
  "S": ("1 6 2 5 3 6 2 5", "5:1.5 3:.5 5:.5 3:1.5 | 1:3 R | 4:1.5 2:.5 4:.5 2:1.5 | 7,:3 R | 2:.5 3:.5 5 7:.5 5:1.5 | 6:1.5 5:.5 3:2 | 4:.5 3:.5 2 6:.5 4:1.5 | 5:3 R"),
  "R": ("4 5 3 6 2 5 1 1", "1':1.5 6:.5 1':.5 6:1.5 | 7:1.5 5:.5 7:2 | 5:1.5 7:.5 6:.5 5:1.5 | 3:3 R | 4:.5 5:.5 6 1':.5 2':1.5 | 7:1.5 6:.5 5:.5 4:1.5 | 3:2.5 2:.5 1 | 5,:2 R:2"),
  "B": ("6 3 4 1 6 3 2 5", "1':2 7:.5 6:1.5 | 7:1.5 5:.5 3:2 | 6:2 5:.5 4:1.5 | 5:1.5 3:.5 1:2 | 1':2 7:.5 6:1.5 | 7:1.5 2':.5 7:2 | 6:.5 5:.5 4:.5 6:.5 1' 6 | 5:3 R"),
  "muster": {"S": dict(g="B..DB.D.", b="1..15..5", m="", c="c..b..b.", r="rrrrrrrr"), "R": dict(g="B..DBU.D", b="1..15..L", m="..3.4..5", c="c.bcc.b.", r="rrrrrrrr"),
   "B": dict(g="1.2.3.4.", b="1...5...", m="5...4...", c="c.....b.", r="r.r.r.r.")}},

 {"t": "Alle hüpfen, Baum fällt", "wie": "Laut. Sehr laut. Am Ende liegt etwas.", "bpm": 158, "grund": 62, "leiter": MIXO,
  "form": "I S R S R B R E",
  "S": ("1 7 4 1 1 7 4 5M", "1 1 3 5 | 4:1.5 2:.5 7,:2 | 1 1 4 6 | 5:3 R | 5 5 6 5 | 7:1.5 5:.5 4:2 | 6 5 4 3 | 2:3 R"),
  "R": ("1 4 1 5M 1 4 7 1", "1':.5 1':.5 1' R 7 | 6:.5 6:.5 6 R 5 | 3 5:.5 4:.5 3 1 | 2:3 R | 1':.5 1':.5 1' R 7 | 6:.5 6:.5 6 R 5 | 4:.5 5:.5 6:.5 7:.5 6 4 | 5 7 1' R"),
  "B": ("6 4 1 7 6 4 7 5M", "6:3 1' | 4:3 R | 5:3 3 | 4:3 R | 6:3 1' | 2':3 1' | 2':.5 1':.5 7:.5 6:.5 5:.5 4:.5 3:.5 2:.5 | 5 R:3"),
  "muster": {"S": dict(g=".U.U.U.U", b="1.1.5.5.", m="", c="c.s.c.s.", r="r.R.r.R."), "R": dict(g="DU.UDU.U", b="11885588", m="8...8...", c="c.sccmsh", r="rrRrrrRr"),
   "B": dict(g="D.......", b="1.......", m="1.3.4.3.", c="c.....m.", r="r...r...")}},

 {"t": "Tango mit dem Baumstumpf", "wie": "Er führt. Man merkt es kaum.", "bpm": 118, "grund": 62, "leiter": MOLL,
  "form": "I S R S R B R E",
  "S": ("1 1 5M 5M 5M 5M 5M 1", "1:1.5 1:.5 3 2 | 1:1.5 5,:.5 1:2 | 2:1.5 2:.5 4 3 | 2:3 R | 7,#:1.5 2:.5 4 6 | 5:1.5 4:.5 2:2 | 4 3:.5 2:.5 7,# 2 | 1:3 R"),
  "R": ("4 1 4 3 4 1 5M 1", "6:.5 5:.5 4 1' 6 | 5:1.5 3:.5 5:2 | 4:.5 5:.5 6 4 2 | 3:3 R | 6:.5 5:.5 4 1' 6 | 5:1.5 1':.5 5:2 | 4 3:.5 2:.5 7,# 2 | 1 5, 1 R"),
  "B": ("6 7 3 3 4 1 5M 5M", "3:2 1' 6 | 4:2 2' 7 | 5:1.5 4:.5 3 7 | 5:3 R | 6:.5 6:.5 6 4 1' | 5:.5 5:.5 5 3 1 | 2 4 5 7# | 5:2 R:2"),
  "muster": {"S": dict(g="D..D.D..", b="1..15...", m="", c="c..cs...", r="r...r.r."), "R": dict(g="D..DD.DU", b="1..15.5L", m="1.3.5.3.", c="c..cs.hm", r="r.r.r.rr"),
   "B": dict(g="B.3.4.3.", b="1...1..L", m="5...3...", c="c.......", r="r...r...")}},

 {"t": "Dschungel-Blues (Fritz)", "wie": "Fritz hat ihn selbst geschrieben. Sagt er.", "bpm": 104, "grund": 64, "leiter": MIXO, "swing": 0.66, "sieben": True,
  "form": "I S S B S E",
  "S": ("1 4 1 1 4 4 1 1 5M 4 1 5M", "5,:.5 1:.5 3b:.5 3:.5 5 5 | 6:.5 5:.5 3b:.5 1:.5 1:2 | R:4 | R:4 | 5,:.5 1:.5 3b:.5 3b:.5 4 4 | 6:.5 5:.5 3b:.5 1:.5 4:2 | R:4 | R:4 | 5:.5 5:.5 7:.5 5:.5 4 2 | 4:.5 4:.5 6:.5 4:.5 3b 1 | 5,:.5 1:.5 3b:.5 3:.5 1:2 | R:4"),
  "B": ("4 4 1 1 4 4 5M 5M", "1':1.5 6:.5 1' 6 | 4:.5 5:.5 6 4:2 | 5:1.5 3:.5 5 3 | 1:3 R | 1':1.5 6:.5 1' 6 | 4:.5 5:.5 6 1':2 | 7:.5 6:.5 5:.5 4:.5 2 4 | 5:2 R:2"),
  "muster": {"S": dict(g="B.DUB.DU", b="1.3.5.6L", m="", c="c.sbc.s.", r="r.rrr.rr"), "B": dict(g="D..UD..U", b="1.3.5.6L", m="..8...8.", c="c.s.c.sh", r="rrr.rrr.")}},

 # Update 215: zehn neue Lieder. Drei wilde, vier alberne, drei langsame. Im Band-Buch die Seiten "Laut und wild" und "Leise und verträumt"
 {"t": "Der Donner tanzt", "wie": "Wild und schnell. Ronnys Bass rennt vorneweg.", "bpm": 168, "grund": 64, "leiter": MOLL,
  "form": "I S R S R B R E",
  "S": ("1 1 7 7 6 6 5M 5M", "1:.5 1:.5 5, 1 3 | 4:.5 3:.5 1 5,:2 | 7,:.5 7,:.5 4, 7, 2 | 4:.5 2:.5 7, 4,:2 | 6,:.5 6,:.5 1 3 1 | 3:.5 1:.5 6, 3:2 | 2:.5 2:.5 5, 2 4 | 7,#:.5 1:.5 2 5,:2"),
  "R": ("1 6 3 7 1 6 5M 1", "5:1.5 5:.5 1' 5 | 6:.5 5:.5 3 1:2 | 5:1.5 7:.5 5 3 | 4:1.5 2:.5 7,:2 | 5:1.5 5:.5 1' 3' | 1':.5 7:.5 6 3:2 | 2':.5 1':.5 7# 5 2 | 1:3 R"),
  "B": ("4 4 1 1 6 7 5M 5M", "4:2 6 4 | 1':3 R | 3:2 5 3 | 5:3 R | 6:.5 5:.5 3 1 3 | 4:.5 5:.5 7 4 2 | 5:.5 4:.5 2:.5 4:.5 5:.5 6:.5 7#:.5 2':.5 | 5 R:3"),
  "muster": {"S": dict(g="BUDUBUDU", b="1.11.11L", m="", c="c.s.c.ss", r="rrRrrrRr"), "R": dict(g="DUDUDUDU", b="1.815.8L", m="1.3.4.8.", c="c.sbc.sh", r="rRrRrRrR"),
   "B": dict(g="D..D..D.", b="1..1..1.", m="5.4.3.1.", c="t..t..m.", r="r...r...")}},

 {"t": "Die Ameisen haben es eilig", "wie": "Kleine Füße, großes Tempo. Wer zuerst da ist, wartet.", "bpm": 176, "grund": 64, "leiter": DUR,
  "form": "I S R S R B R E",
  "S": ("1 5 5 1 4 1 2 5", "5:.5 4:.5 3:.5 4:.5 5:.5 3:.5 1 | 2:.5 3:.5 4:.5 2:.5 7, 5, | 7,:.5 1:.5 2:.5 3:.5 4:.5 3:.5 2 | 1:.5 3:.5 5:.5 3:.5 1 R | 6:.5 6:.5 4:.5 6:.5 1':.5 6:.5 4 | 5:.5 5:.5 3:.5 5:.5 1 3 | 4:.5 3:.5 4:.5 6:.5 4 2 | 5:.5 4:.5 3:.5 2:.5 7, R"),
  "R": ("1 4 5 1 1 4 5 1", "1' R 5 R | 6:.5 6:.5 6:.5 5:.5 4 R | 7 R 5 R | 5:.5 5:.5 5:.5 4:.5 3 R | 1' R 5 R | 4:.5 5:.5 6:.5 7:.5 1' 6 | 7:.5 6:.5 5:.5 4:.5 2:.5 4:.5 7, | 1 1 1 R"),
  "B": ("6 2 5 1 6 2 5 5", "3:2 1:2 | 4:2 2:2 | 5:1.5 4:.5 2:2 | 3:3 R | 1':2 6:2 | 4:2 6:2 | 5:.5 5:.5 5:.5 5:.5 5:.5 5:.5 5:.5 5:.5 | 5:2 R:2"),
  "muster": {"S": dict(g="B.U.B.U.", b="1...5...", m="", c="c.b.c.b.", r="rrrrrrrr"), "R": dict(g="BUDUBUDU", b="1.5.1.5L", m="13431343", c="c.s.c.sh", r="rrRrrrRr"),
   "B": dict(g="1.3.2.3.", b="1.....5.", m="8...8...", c="b.b.b.b.", r="r...r...")}},

 {"t": "Wasserrutsche ins Nass", "wie": "Festhalten! Am Ende macht es platsch.", "bpm": 206, "grund": 62, "leiter": MIXO, "takt": 3, "schlag": 1.5,
  "form": "I S S R R B S R R E",
  "S": ("1 1 7 4 1 1 7 1", "1:.5 3:.5 5:.5 1' 5:.5 | 6:.5 5:.5 4:.5 3 1:.5 | 2:.5 4:.5 7:.5 2' 7:.5 | 6:.5 5:.5 4:.5 1:1.5 | 1:.5 3:.5 5:.5 1' 5:.5 | 3':.5 2':.5 1':.5 5 3:.5 | 4:.5 3:.5 2:.5 7, 2:.5 | 1:2 R"),
  "R": ("4 1 7 4 4 1 7 1", "1':1.5 6:1.5 | 5:.5 6:.5 5:.5 3:1.5 | 7:1.5 4:1.5 | 6:.5 5:.5 6:.5 1':1.5 | 1':1.5 2':.5 1':.5 6:.5 | 5:.5 3:.5 5:.5 1':1.5 | 7:.5 6:.5 5:.5 4:.5 3:.5 2:.5 | 1:2 R"),
  "B": ("6 4 6 4 2 2 7 7", "6:3 | 1':1.5 6:1.5 | 3':3 | 1':1.5 4:1.5 | 2:.5 4:.5 6:.5 4:1.5 | 2':.5 1':.5 6:.5 4:1.5 | 7:.5 6:.5 5:.5 4:.5 5:.5 6:.5 | 7:2 R"),
  "muster": {"S": dict(g="BUDBUD", b="1.51.5", m="", c="c.bs.b", r="rrrrrr"), "R": dict(g="DUDDUD", b="1.815L", m="135135", c="c.ts.h", r="rRrrRr"),
   "B": dict(g="1.32.3", b="1.....", m="1.3.5.", c="c.....", r="r..r..")}},

 {"t": "Der Elefant ist heiser", "wie": "Er singt trotzdem. Tief, langsam und mit vielen Pausen.", "bpm": 96, "grund": 63, "leiter": DUR, "swing": 0.64,
  "form": "I S R S R B R E",
  "S": ("1 1 5 5 5 5 1 1", "1 R 5, R | 1:.5 2:.5 3 1:2 | 2 R 5, R | 2:.5 3:.5 4 2:2 | 4:1.5 3:.5 2 5 | 4:.5 4:.5 2 7,:2 | 1:.5 1:.5 R 5,:.5 5,:.5 R | 1 R 1' R"),
  "R": ("4 1 5 1 4 1 2/5 1", "6:1.5 6:.5 4 1' | 5:3 R | 2:1.5 4:.5 2 7 | 5:3 R | 6:.5 5:.5 6:.5 5:.5 4 6 | 5:.5 4:.5 5:.5 4:.5 3 5 | 4 6 5 2 | 1:3 R"),
  "B": ("6 6 4 4 2 2 5 5", "6, R 1 R | 3:2 1:2 | 4, R 6, R | 1:2 6,:2 | 2:.5 2:.5 4 6 4 | 1':1.5 6:.5 4:2 | 5 4 2 7, | 5,:1 R:3"),
  "muster": {"S": dict(g="B...B...", b="1...5...", m="", c="c...t...", r="..r...r."), "R": dict(g="..D...DU", b="1..15.3L", m="..3...4.", c="c.b.t.b.", r="r.rrr.rr"),
   "B": dict(g="B...D...", b="1...1...", m="1...3...", c="t...t...", r="r.......")}},

 {"t": "Wer hat den Käse gesehen?", "wie": "Leise schleichen. Der Dieb hört auch gern Musik.", "bpm": 132, "grund": 62, "leiter": DORISCH,
  "form": "I S R S R B R E",
  "S": ("1 1 4 1 1 1 5M 1", "1 R 3 R | 5:.5 4:.5 3:.5 4:.5 5 R | 6 R 4 R | 5:.5 3:.5 4:.5 2:.5 1 R | 1 R 3 R | 5:.5 6:.5 7:.5 6:.5 5 R | 2':.5 1':.5 7:.5 6:.5 5 2 | 1 1 1 R"),
  "R": ("7 1 7 1 4 1 5M 1", "4:.5 4:.5 4 2' 7 | 5:.5 5:.5 5 1' R | 4:.5 4:.5 4 7 2' | 3':1.5 2':.5 1':2 | 1' 6 4 6 | 5 3 1 3 | 2:.5 3:.5 4:.5 5:.5 7# 2 | 1 5, 1 R"),
  "B": ("3 7 4 1 3 7 5M 5M", "5:2 7:2 | 4:2 2:2 | 6:1.5 5:.5 4:2 | 3:3 R | 5:2 7:2 | 2':2 7:2 | 2 R 4 R | 5 R 7# R"),
  "muster": {"S": dict(g="B...3...", b="1...3...", m="", c="b...b...", r="..r...r."), "R": dict(g="B.D.B.DU", b="1.5.8.5L", m="1...3...", c="c.b.c.bb", r="r.r.r.rr"),
   "B": dict(g="1.2.3.4.", b="1.......", m="5.3.5.3.", c="....b...", r="r...r...")}},

 {"t": "Das Huhn läuft rückwärts", "wie": "Es sagt, vorwärts kann ja jeder.", "bpm": 142, "grund": 65, "leiter": DUR,
  "form": "I S R S R B R E",
  "S": ("1 5 6 3 4 1 5 1", "1':.5 7:.5 6:.5 5:.5 3 5 | 7:.5 6:.5 5:.5 4:.5 2 R | 6:.5 5:.5 4:.5 3:.5 1 3 | 5:.5 4:.5 3:.5 2:.5 7, R | 4:.5 4:.5 R 6:.5 6:.5 R | 5:.5 5:.5 R 3:.5 3:.5 R | 2:.5 3:.5 4:.5 5:.5 7 5 | 1' R 1 R"),
  "R": ("4 4 1 1 5 5 1 1", "6 1' 6 4 | 6:.5 5:.5 4:.5 5:.5 6 R | 5 1' 5 3 | 5:.5 4:.5 3:.5 4:.5 5 R | 2 7 5 2 | 2:.5 3:.5 4:.5 3:.5 2 R | 3:.5 4:.5 5:.5 6:.5 5 3 | 1:2 R:2"),
  "B": ("2 5 1 6 2 5 1 5", "4:2 6:2 | 5:2 2:2 | 3:2 5:2 | 1:3 R | 4:1.5 5:.5 6:2 | 7:1.5 6:.5 5:2 | 1':.5 7:.5 1':.5 5:.5 3 5 | 2':2 7 R"),
  "muster": {"S": dict(g="D.U.D.U.", b="1.3.5.3.", m="", c="c.h.c.h.", r="rr.rrr.r"), "R": dict(g="B.DUB.DU", b="1..55..L", m="1.4.1.4.", c="c.s.cbs.", r="r.Rrr.Rr"),
   "B": dict(g="1.2.3.2.", b="1...5..L", m="1...8...", c="c.......", r="r.r.r.r.")}},

 {"t": "Das Faultier kommt gleich", "wie": "Bestimmt. Irgendwann. Schaukel so lange mit.", "bpm": 80, "grund": 64, "leiter": DUR,
  "form": "I S R B R E",
  "S": ("1 4 1 4 6 4 5 5", "R 3 5:1.5 3:.5 | 4:1.5 3:.5 1:2 | R 3 5:1.5 6:.5 | 4:3 R | R 1' 6:1.5 5:.5 | 4:1.5 5:.5 6:2 | 5:1.5 4:.5 2 4 | 5:3 R"),
  "R": ("1 5 6 4 1 5 4 1", "5 1' 5 3 | 2:1.5 4:.5 2:2 | 3 6 3 1 | 4:3 R | 5 1' 3':1.5 1':.5 | 7:1.5 5:.5 2:2 | 4:.5 5:.5 6:.5 5:.5 4 6 | 5:1.5 3:.5 1:2"),
  "B": ("2 3 4 5 2 3 4 5", "4:3 2 | 5:3 3 | 6:3 4 | 7:3 R | 6:1.5 4:.5 2:2 | 7:1.5 5:.5 3:2 | 1':1.5 6:.5 4:2 | 2':2 R:2"),
  "muster": {"S": dict(g="..U...U.", b="1..3.5..", m="", c="....c...", r="r.r.r.rr"), "R": dict(g="..UU..UU", b="1..35.3L", m="..8...8.", c="b...c.b.", r="r.rrr.rr"),
   "B": dict(g="..3...4.", b="1.......", m="1.3.5.3.", c="....c...", r="..r...r.")}},

 {"t": "Rosi zählt die Sterne", "wie": "Ganz langsam. Bei hundert schläft sie ein.", "bpm": 74, "grund": 60, "leiter": DUR, "sieben": True,
  "form": "I S R B R E",
  "S": ("1 3 4 5 1 3 4 5", "3:2 5:1.5 3:.5 | 2:3 R | 1:2 4:1.5 3:.5 | 2:3 R | 3:2 5:1.5 1':.5 | 7:3 R | 6:1.5 5:.5 4:2 | 5:3 R"),
  "R": ("6 4 1 5 6 4 5 1", "1':2 6 3 | 4:1.5 5:.5 6:2 | 5:2 3 1 | 2:3 R | 1':2 6 3' | 3':1.5 1':.5 6:2 | 5:1.5 6:.5 7 2' | 1':3 R"),
  "B": ("2 5 3 6 2 5 1 5", "4:1.5 3:.5 2 4 | 5:1.5 4:.5 2:2 | 7:1.5 6:.5 5 3 | 6:3 R | 4:1.5 5:.5 6 1' | 7:1.5 6:.5 5:2 | 3:1.5 5:.5 1':2 | 2':2 R:2"),
  "muster": {"S": dict(g="1.3.4.3.", b="1.......", m="", c="........", r="....r..."), "R": dict(g="B.3.4.3.", b="1...5...", m="1...3...", c="c.......", r="r...r..."),
   "B": dict(g="1.2.3.4.", b="1.......", m="5...4...", c="........", r="....r...")}},

 {"t": "Nebel über dem See", "wie": "Ein stiller Walzer. Man hört die Ruder.", "bpm": 88, "grund": 62, "leiter": DORISCH, "takt": 3,
  "form": "I S R S B R E",
  "S": ("1 7 1 4 1 7 5 1", "5:2 3 | 4:2 2 | 1:1.5 2:.5 3 | 4:3 | 5:2 1' | 7:2 4 | 5:1.5 4:.5 2 | 1:3"),
  "R": ("3 7 4 1 3 7 5 1", "7:2 5 | 2':2 7 | 1':1.5 7:.5 6 | 5:3 | 7:1.5 1':.5 3' | 2':2 7 | 7:1.5 6:.5 5 | 1':2 R"),
  "B": ("4 1 4 1 3 7 5 5", "6:2 4 | 5:2 3 | 1':2 6 | 5:3 | 3:1.5 5:.5 7 | 4:1.5 7:.5 2' | 7 5 2 | 5:2 R"),
  "muster": {"S": dict(g="B.3.4.", b="1.....", m="", c="......", r="..r.r."), "R": dict(g="B.D.4.", b="1...5.", m="1.3.5.", c="c.....", r="..r.r."),
   "B": dict(g="1.2.3.", b="1.....", m="5.4.3.", c="......", r="....r.")}},

 {"t": "Das letzte Licht im Lager", "wie": "Für den Moment, wenn alle schon gähnen und keiner gehen will.", "bpm": 126, "grund": 62, "leiter": MOLL, "takt": 3, "schlag": 1.5,
  "form": "I S R S R B R E",
  "S": ("1 6 3 7 1 6 7 1", "5,:.5 1:.5 3:.5 5:1.5 | 3 1:.5 6,:1.5 | 7,:.5 3:.5 5:.5 7:1.5 | 4 2:.5 7,:1.5 | 1:.5 3:.5 5:.5 1':1.5 | 6 3:.5 1:1.5 | 2:.5 4:.5 3:.5 2 7,:.5 | 1:3"),
  "R": ("6 7 1 1 6 7 4 5M", "1':1.5 3' 1':.5 | 2':1.5 7:1.5 | 5:.5 3:.5 5:.5 1':1.5 | 5:3 | 6:1.5 1' 6:.5 | 7:1.5 2':1.5 | 1':.5 6:.5 4:.5 6:1.5 | 5:1.5 7#:1.5"),
  "B": ("4 1 4 1 3 7 6 5M", "4:1.5 6:1.5 | 5 3:.5 1:1.5 | 1' 6:.5 4:1.5 | 5:3 | 3 5:.5 7:1.5 | 4 7:.5 2':1.5 | 1' 6:.5 3:1.5 | 2:2 R"),
  "muster": {"S": dict(g="123432", b="1.....", m="", c="......", r="r..r.."), "R": dict(g="B23B34", b="1..5.L", m="1..3..", c="c..b..", r="r.rr.r"),
   "B": dict(g="1..2..", b="1.....", m="135531", c="......", r="r.....")}},
]


def ton(tok, l):
    s, _, d = tok.partition(":")
    dur = float(d) if d else 1.0
    if s[0] == "R":
        return None, dur
    st = int(s[0]) - 1
    return l["grund"] + l["leiter"][st] + 12 * s.count("'") - 12 * s.count(",") + s.count("#") - s.count("b"), dur


def melodie(text, l):
    """[(Schlag, Note, Dauer)] und Länge"""
    t, out = 0.0, []
    takt = l.get("takt", 4)
    for k, teil in enumerate(text.split("|")):
        a = t
        for q in teil.split():
            m, d = ton(q, l)
            if m is not None:
                out.append((t, m, d))
            t += d
        assert abs(t - a - takt) < 1e-6, (l["t"], "Takt", k + 1, teil, t - a)
    return out, t


def akkord(tok, l):
    """Stufe -> (Grundton 0..11, [Töne über dem Grundton])"""
    st = int(tok[0]) - 1
    le = l["leiter"]
    f = lambda z: le[(st + z) % 7] + 12 * ((st + z) // 7) - le[st]
    t = [0, f(2), f(4)]
    if "M" in tok:
        t[1], t[2] = 4, 7
    if "m" in tok:
        t[1] = 3
    if l.get("sieben"):
        t.append(10 if "M" in tok or (l["leiter"] is MIXO) else f(6))
    elif "M" in tok:
        t.append(10)
    return (l["grund"] + le[st]) % 12, t


def in_lage(n, a, b):
    while n < a: n += 12
    while n > b: n -= 12
    return n


def griff(ak, alt=None):
    """Gitarre: Basston und drei bis vier Töne darüber, nah am letzten Griff"""
    r, t = ak
    best = None
    for u in range(4):
        oben = sorted(in_lage(r + x, 52 + u * 2, 63 + u * 2) for x in t[1:] + [0])[-4:]
        w = abs(sum(oben) / len(oben) - (alt if alt else 59))
        if best is None or w < best[0]:
            best = (w, oben)
    return in_lage(r, 40, 51), best[1]


class Stimme:
    def __init__(s): s.n = []          # (Schlag, Note oder [Noten], Dauer, Anschlag)
    def dazu(s, t, n, d, v): s.n.append((t, n, d, v))


def bauen(l):
    """-> ({Stimme: [(t, note(n), d, v)]}, Länge in Schlägen, [Teile])"""
    takt, sch = l.get("takt", 4), l.get("schlag", 1.0)
    st = {k: Stimme() for k in (ROSI, TIKI, TIKI2, FRITZ, RONNY, FINE, TROMMEL)}
    t0, alt = 0.0, None
    teile = l["form"].split()
    letzter_refrain = max(i for i, x in enumerate(teile) if x in "RS")
    haupt = "R" if "R" in l else "S"
    zaehl = {}
    ablauf = []
    for ti, name in enumerate(teile):
        zaehl[name] = zaehl.get(name, 0) + 1
        nr = zaehl[name]
        quelle = {"I": haupt, "E": haupt}.get(name, name)
        akk, mel = l[quelle]
        akk = akk.split()
        noten, lang = melodie(mel, l)
        n = len(akk)
        assert abs(n * takt - lang) < 1e-6, (l["t"], name, n, lang / takt)
        if name == "I":        # Vorspiel: das Ende des Refrains, die Flöte sagt es an
            h = min(4, n // 2) if n < 12 else 4
            weg = (n - h) * takt
            akk, noten = akk[-h:], [(t - weg, m, d) for t, m, d in noten if t >= weg - 1e-6]
            if not noten or l.get("sieben") and name == "I" and quelle == "S":
                akk, noten = l[quelle][0].split()[:4], melodie("|".join(l[quelle][1].split("|")[:4]), l)[0]
            n = len(akk)
        if name == "E":        # Schluss: letzte zwei Takte noch einmal, dann ein langer Akkord
            e = [melodie(x, l)[0] for x in l[quelle][1].split("|")]
            i2 = max(k for k in range(n - 1) if e[k] and k < n - 1)
            akk = [akk[i2], "1", "1"]
            noten = e[i2] + [(takt, in_lage(l["grund"], 60, 74), takt * 1.5)]
            n = 3
        mu = l["muster"].get({"I": "S", "E": "R" if "R" in l["muster"] else "S"}.get(name, name))
        laut = {"I": 0.85, "S": 0.88, "R": 1.0, "B": 0.85, "E": 1.0}[name]
        ablauf.append((name, t0, n))
        # Melodie
        wer = TIKI if name in "IB" else ROSI
        if name == "B" and "R" not in l:
            wer = TIKI
        for t, m, d in noten:
            st[wer].dazu(t0 + t, m + (12 if wer == TIKI else 0), d, 100 * laut * (1.0 if t % takt < 0.01 else 0.92))
        # Refrain: die Flöte zieht beim zweiten Mal mit, eine Terz oder Sexte darüber, immer passend zum Akkord
        if name == haupt and nr >= 2:
            for t, m, d in noten:
                if d < 0.9:
                    continue
                ak = akkord(akk[int(t // takt)].split("/")[-1 if (t % takt) >= takt / 2 else 0], l)
                hoch = [x for x in range(m + 3, m + 10) if (x - ak[0]) % 12 in [y % 12 for y in ak[1]]]
                if hoch:
                    st[TIKI2].dazu(t0 + t, hoch[0] + 12, d, 66)
        # Antwort: wo Rosi Luft holt, spielt die Flöte (oder im Blues die Gitarre) eine kleine Figur
        if name in "SR" and wer == ROSI:
            ende = 0.0
            for t, m, d in noten + [(n * takt, 0, 0)]:
                luecke = t - ende
                if luecke >= takt - 0.01 or (luecke >= 0.9 and name == "S" and nr >= 2):
                    a = ende if luecke >= takt - 0.01 else ende - min(1.0, takt / 3)
                    while a < t - 0.6:
                        ak = akkord(akk[min(n - 1, int(a // takt))].split("/")[0], l)
                        lauf = sorted(in_lage(ak[0] + x, 72, 86) for x in ak[1])
                        if int(a // takt) % 2:
                            lauf = lauf[::-1]
                        i = int(round((a % takt) / 0.5))
                        if i % 4 != 3 and a + 0.5 <= t + 0.01:
                            st[TIKI].dazu(t0 + a, lauf[i % len(lauf)], 0.5, 74)
                        a += 0.5
                ende = max(ende, t + d)
        # Begleitung
        for b in range(n):
            tt = t0 + b * takt
            schluss = name == "E" and b >= 1
            ganz = akk[b].split("/")
            bruch = name == "B" and b == n - 1 and noten and noten[-1][0] < (n - 1) * takt + 0.1 and noten[-1][2] <= 1.0   # der Baum ist gefallen: Stille
            if schluss:
                if b == 1:
                    ak = akkord("1", l)
                    ba, ob = griff(ak, alt)
                    for z, x in enumerate([ba] + ob):
                        st[FRITZ].dazu(tt + 0.03 * z, x, takt * 1.5, 96)
                    st[RONNY].dazu(tt, in_lage(ak[0], 28, 39), takt * 1.5, 104)
                    for z, x in enumerate(ak[1][:3]):
                        st[FINE].dazu(tt + 0.25 * z, in_lage(ak[0], 60, 71) + x, 1.0, 88)
                    st[TROMMEL].dazu(tt, GM["k"], 2.0, 92)
                    st[TROMMEL].dazu(tt, GM["c"], 0.5, 112)
                continue
            acht = int(round(takt * 2))
            wirbel = b == n - 1 and name in "ISR" and not schluss
            for i in range(acht):
                t = tt + i * 0.5
                ak = akkord(ganz[int(i * len(ganz) / acht)], l)
                nach = akkord((akk[b + 1] if b + 1 < n else akk[0]).split("/")[0], l)
                if bruch:
                    if i == 0:
                        ba, ob = griff(ak, alt)
                        for z, x in enumerate([ba] + ob):
                            st[FRITZ].dazu(tt + 0.02 * z, x, 1.0, 110)
                        st[RONNY].dazu(tt, in_lage(ak[0], 28, 39), 1.0, 118)
                        st[TROMMEL].dazu(tt, GM["c"], 0.5, 124)
                        st[TROMMEL].dazu(tt, GM["k"], 1.5, 100)
                    elif i >= acht - 2:
                        st[TROMMEL].dazu(t, GM["hs"[i % 2]], 0.4, 96)
                    continue
                eins = i == 0
                ba, ob = griff(ak, alt)
                alt = sum(ob) / len(ob)
                g = mu["g"][i]
                gv = (92 if eins else 78) * laut
                if g == "D":
                    for z, x in enumerate(([ba] if eins else []) + ob):
                        st[FRITZ].dazu(t + 0.02 * z, x, 0.9, gv)
                elif g == "U":
                    for z, x in enumerate(ob[::-1][:3]):
                        st[FRITZ].dazu(t + 0.02 * z, x, 0.45, gv * 0.8)
                elif g == "B":
                    st[FRITZ].dazu(t, ba if i < acht / 2 else in_lage(ba + 7, 40, 54), 1.0, gv)
                elif g != ".":
                    st[FRITZ].dazu(t, ([ba] + ob)[(int(g) - 1) % (len(ob) + 1)], 1.4, gv)
                x = mu["b"][i]
                if x != ".":
                    r = in_lage(ak[0], 28, 39)
                    if x == "L":
                        ziel = in_lage(nach[0], 28, 39)
                        note = ziel - 1 if ziel > r else ziel + 1 if ziel < r else r + ak[1][2]
                    else:
                        note = r + {"1": 0, "3": ak[1][1], "5": ak[1][2], "6": 9, "8": 12}[x]
                    lang_ = 0.5
                    while i + lang_ * 2 < acht and mu["b"][i + int(lang_ * 2)] == "." and lang_ < 2:
                        lang_ += 0.5
                    st[RONNY].dazu(t, note, lang_ * 0.92, (104 if eins else 88) * laut)
                m = mu["m"][i] if mu["m"] else "."
                if m == "." and not mu["m"] and nr >= 2 and name == "S":  # zweite Strophe: Marimba kommt dazu
                    m = "1.3.4.3."[i % 8] if takt == 4 else "1.3.4."[i % 6]
                if m != ".":
                    leiter = [in_lage(ak[0], 60, 71) + y + o for o in (0, 12) for y in ak[1][:3]]
                    if m == "8":
                        for y in leiter[1:3]:
                            st[FINE].dazu(t, y, 0.5, 80 * laut)
                    else:
                        st[FINE].dazu(t, leiter[int(m) - 1], 0.5, (84 if eins else 72) * laut)
                dr = [mu["c"][i], mu["r"][i]]
                if wirbel and i >= acht - 4:
                    dr = ["hhmt"[i - acht + 4], "r"]
                if name == "I" and b < 1:
                    dr[0] = "." if not eins else "c"
                for z, x in enumerate(dr):
                    if x != ".":
                        st[TROMMEL].dazu(t, GM[x], 0.4, {"c": 104, "t": 96, "s": 88, "b": 70, "r": 76 if i % 2 == 0 else 58, "R": 74}.get(x, 88) * laut)
            if b == 0 and name in "RB" and not bruch:
                st[TROMMEL].dazu(tt, GM["k"], 2.0, 84)
        t0 += n * takt
    sw = l.get("swing")
    if sw:                 # Achtel schaukeln
        f = lambda t: int(t) + ((t % 1) / 0.5 * sw if t % 1 <= 0.5 else sw + (t % 1 - 0.5) / 0.5 * (1 - sw))
        for s in st.values():
            s.n = [(f(t + 1e-9), n, f(t + d) - f(t), v) for t, n, d, v in s.n]
    return {k: sorted(v.n, key=lambda e: (e[0], e[1])) for k, v in st.items()}, t0, ablauf


def zahl(x):
    return ("%.3f" % x).rstrip("0").rstrip(".").lstrip("0") or "0"


def als_text(l):
    """Format von jukebox.gd text_notes(): @Stimme:Instrument, %Takt:Schlag, !Anschlag, Note-Dauer, R = Pause, a+b zusammen"""
    st, lang, _ = hart_lieder.bauen(l, sys.modules[__name__]) if "bass" in l else bauen(l)
    out = ["%%%d:%s" % (l.get("takt", 4), zahl(l.get("schlag", 1.0)))]
    for k, noten in st.items():
        out.append("@%s:%d" % ("9" if k == TROMMEL else k[0], k[1]))
        t, va = 0.0, 0
        for i, (a, n, d, v) in enumerate(noten):
            if abs(a - t) > 0.004:
                out.append("R-%s" % zahl(a - t) if a > t else "Z-%s" % zahl(t - a))
                t = a if a > t else t - float(zahl(t - a))
            v = int(round(v / 4.0)) * 4
            if v != va:
                out.append("!%d" % v); va = v
            nach = noten[i + 1][0] if i + 1 < len(noten) else a + d
            if abs(nach - a - d) < 0.004:
                out.append("%d-%s" % (n, zahl(d))); t += float(zahl(d))
            else:
                out.append("%d-%s~" % (n, zahl(d)))       # ~ = die Uhr bleibt stehen
    return " ".join(out)


def pruefen(l):
    """Handwerk nachrechnen: Umfang, betonte Töne im Akkord, größter Sprung"""
    st, lang, ablauf = bauen(l)
    mel = [n for n in st[ROSI]]
    ges = [n for _, n, _, _ in mel]
    um = 12 * round((68 - sum(ges) / len(ges)) / 12)
    takt = l.get("takt", 4)
    gut = alle = 0
    for name, t0, n in ablauf:
        if name in "SRB":
            akk = l[name][0].split()
            for t, m, d in melodie(l[name][1], l)[0]:
                if d >= 1.0 and (t % takt < 0.01 or (takt == 4 and abs(t % takt - 2) < 0.01)):
                    ak = akkord(akk[int(t // takt)].split("/")[-1 if t % takt >= takt / 2 else 0], l)
                    alle += 1
                    gut += (m - ak[0]) % 12 in [y % 12 for y in ak[1]]
    sek = lang * 60.0 / l["bpm"]
    print("%-30s %5.1f s  Rosi %d bis %d%s  betonte Töne im Akkord %d von %d  größter Sprung %d  Töne %d" % (
        l["t"], sek, min(ges) + um, max(ges) + um, "" if min(ges) + um >= 57 and max(ges) + um <= 81 else "  ZU WEIT", gut, alle,
        max(abs(a - b) for a, b in zip(ges, ges[1:])), sum(len(v) for v in st.values())))


def gd_schreiben():
    with open(os.path.join(WURZEL, "bandlieder.gd"), "w", encoding="utf-8") as f:
        f.write("## Erzeugt von art/klang/lieder.py (dort ändern): die eigenen Lieder der Band, sieben Stimmen als Text für jukebox.gd text_notes().\n")
        f.write("static var SONGS := [\n")
        for l in LIEDER:
            f.write('\t{"t": "%s", "bpm": %d, "wie": "%s", "n": "%s"},\n' % (l["t"], l["bpm"], l["wie"], als_text(l)))
        for l in hart_lieder.HART:             # Runde 216: "hart" schaltet in bandhart.gd auf verzerrte Gitarre
            f.write('\t{"t": "%s", "bpm": %d, "wie": "%s", "hart": true, "stil": "%s", "n": "%s"},\n' % (l["t"], l["bpm"], l["wie"], re.split("[.!]", l["wie"])[0], als_text(l)))
        f.write("]\n")


if __name__ == "__main__":
    for l in LIEDER:
        pruefen(l)
    if "nur" not in sys.argv:
        gd_schreiben()
        print(os.path.getsize(os.path.join(WURZEL, "bandlieder.gd")), "Bytes")
