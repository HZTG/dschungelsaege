extends RefCounted
## Runde 218: alles, was man an der eigenen Figur wählen kann. Reine Daten; gebaut wird in figurbau.gd, gewählt in lookfenster.gd,
## geprüft in look.gd (req_look). static var statt const: feste Listen sind in Godot 4.4 nicht fadensicher.
## Gespeichert wird je Spieler in prog.look nur, was vom Anfang abweicht: kurze Schlüssel mit ganzen Zahlen.

## Schlüssel -> [größter Wert, Anfang]
static var WERTE := {
	"au": [10, 0], "af": [8, 0], "br": [7, 0], "na": [7, 0], "mu": [9, 0], "hf": [9, 0], "so": [2, 0], "nr": [3, 0], "bl": [7, 0],
	"ha": [8, 0], "bf": [10, 0], "bs": [6, 0],
	"kg": [100, 50], "kb": [100, 50], "ks": [100, 50], "kl": [100, 50],
	"ob": [11, 0], "ob_a": [18, 0], "ob_b": [18, 0], "ob_m": [12, 0], "ho": [9, 0], "ho_a": [18, 0], "ho_b": [18, 0], "ho_m": [12, 0],
	"sc": [10, 0], "sc_a": [18, 0], "sc_b": [18, 0], "ja": [8, 0], "ja_a": [18, 0], "ja_b": [18, 0], "ja_m": [12, 0],
	"um": [8, 0], "um_a": [18, 0], "um_b": [18, 0], "um_m": [12, 0], "hl": [7, 0], "hl_a": [18, 0], "hl_b": [18, 0],
	"tr": [2, 0], "mf": [18, 0],
	"hs": [100, 50], "hw": [100, 50], "hv": [100, 50], "bv": [100, 50], "ae": [3, 0], "tp": [3, 0], "tg": [100, 50], "tc": [18, 0],   # Runde 222: Hut (Sitz, Größe), Haare und Bart (Länge), Ärmel, Tattoo (Platz, Größe, Farbe)
}
## Runde 222: bei diesen Schlüsseln geht auch jede Farbe vom Farbkreis: FREI + 0xRRGGBB
static var FREI := 1 << 24
static var FARBKREIS := ["hf", "af", "bf", "mf", "tc", "ob_a", "ob_b", "ho_a", "ho_b", "sc_a", "sc_b", "ja_a", "ja_b", "um_a", "um_b", "hl_a", "hl_b"]

static var HAUT := [["Hell", Color(0.95, 0.68, 0.5)], ["Blass", Color(0.99, 0.82, 0.7)], ["Rosig", Color(0.97, 0.7, 0.6)], ["Sonnig", Color(0.87, 0.6, 0.38)], ["Oliv", Color(0.76, 0.56, 0.36)],
	["Bronze", Color(0.65, 0.42, 0.26)], ["Braun", Color(0.5, 0.31, 0.19)], ["Dunkel", Color(0.35, 0.21, 0.14)], ["Moosgrün", Color(0.52, 0.72, 0.38)], ["Mondblau", Color(0.55, 0.7, 0.9)]]
static var IRIS := [["Schwarz", Color(0.08, 0.06, 0.05)], ["Braun", Color(0.45, 0.25, 0.1)], ["Blau", Color(0.22, 0.5, 0.92)], ["Grün", Color(0.25, 0.65, 0.3)], ["Grau", Color(0.52, 0.58, 0.64)],
	["Bernstein", Color(0.95, 0.62, 0.12)], ["Türkis", Color(0.1, 0.75, 0.72)], ["Lila", Color(0.6, 0.35, 0.9)], ["Rot", Color(0.88, 0.2, 0.18)]]
## 0 = wie das Hemd-Aussehen vom Start (main.SKINS)
static var HAARFARBE := [["Wie am Anfang", Color(0.42, 0.18, 0.06)], ["Braun", Color(0.42, 0.18, 0.06)], ["Schwarz", Color(0.1, 0.08, 0.08)], ["Rot", Color(0.78, 0.28, 0.08)], ["Blond", Color(0.95, 0.76, 0.34)],
	["Grau", Color(0.62, 0.62, 0.62)], ["Weiß", Color(0.95, 0.94, 0.9)], ["Kastanie", Color(0.55, 0.3, 0.16)], ["Moosgrün", Color(0.35, 0.6, 0.28)], ["Blau", Color(0.25, 0.42, 0.9)], ["Rosa", Color(1.0, 0.5, 0.72)]]
## 0 = Farbe, die das Stück von allein hat
static var FARBEN := [["Eigene Farbe", Color.WHITE], ["Rot", Color(0.85, 0.16, 0.14)], ["Orange", Color(0.98, 0.52, 0.12)], ["Gelb", Color(1.0, 0.82, 0.18)], ["Hellgrün", Color(0.55, 0.8, 0.25)], ["Grün", Color(0.18, 0.52, 0.24)],
	["Türkis", Color(0.15, 0.68, 0.66)], ["Himmelblau", Color(0.42, 0.7, 0.95)], ["Blau", Color(0.18, 0.36, 0.8)], ["Jeansblau", Color(0.16, 0.26, 0.5)], ["Lila", Color(0.5, 0.28, 0.75)], ["Rosa", Color(1.0, 0.55, 0.75)],
	["Weinrot", Color(0.48, 0.1, 0.16)], ["Braun", Color(0.45, 0.27, 0.13)], ["Sand", Color(0.86, 0.72, 0.48)], ["Weiß", Color(0.95, 0.94, 0.9)], ["Grau", Color(0.5, 0.52, 0.55)], ["Dunkelgrau", Color(0.24, 0.25, 0.29)], ["Schwarz", Color(0.09, 0.09, 0.11)]]
## 0 = Muster, das das Stück von allein hat
static var MUSTER := ["Eigenes Muster", "Einfarbig", "Karo", "Ringel", "Streifen", "Punkte", "Zickzack", "Tarnflecken", "Rauten", "Blumen", "Sterne", "Herzen", "Blätter"]

## Woher man ein Stück hat: 0 = gleich da, Zahl = kostet so viel wie n Stämme, ["b", n] = n Bäume gefällt, ["z", n] = Zone n offen,
## ["r", n] = n Riesen gefällt, ["k", n] = Kapitel n geschafft, ["f"] = hängt irgendwann in einem gefällten Baum
## Jedes Stück: [Name, Woher, Farbe 1, Farbe 2, Muster (0 einfarbig, sonst Nummer in MUSTER minus 1)]
static var STUECKE := {
	"ob": [["Holzfällerhemd", 0, Color(0.85, 0.15, 0.15), Color(0.2, 0.05, 0.05), 1], ["Baum-T-Shirt", 0, Color(0.95, 0.94, 0.9), Color(0.2, 0.55, 0.26), 0], ["Ringelshirt", 0, Color(0.95, 0.94, 0.9), Color(0.18, 0.32, 0.7), 2],
		["Strickpulli", 6, Color(0.2, 0.5, 0.45), Color(0.95, 0.88, 0.7), 7], ["Kapuzenpulli", 10, Color(0.95, 0.55, 0.15), Color(0.32, 0.3, 0.36), 0], ["Trägershirt", 4, Color(0.2, 0.22, 0.26), Color(0.95, 0.9, 0.8), 0],
		["Hawaiihemd", ["z", 4], Color(0.15, 0.62, 0.7), Color(1.0, 0.85, 0.35), 8], ["Piratenhemd", ["b", 300], Color(0.96, 0.93, 0.85), Color(0.6, 0.12, 0.14), 0], ["Höhlenfell", ["f"], Color(0.82, 0.55, 0.24), Color(0.35, 0.2, 0.1), 0],
		["Hühnerpulli", 8, Color(0.97, 0.95, 0.9), Color(1.0, 0.72, 0.2), 0], ["Knochenhemd", 6, Color(0.12, 0.12, 0.15), Color(0.95, 0.93, 0.85), 0], ["Muskeln zum Anziehen", 12, Color(0.9, 0.62, 0.42), Color(0.85, 0.16, 0.14), 0]],
	"ho": [["Jeans", 0, Color(0.16, 0.26, 0.5), Color(0.3, 0.42, 0.68), 0], ["Kurze Hose", 0, Color(0.78, 0.62, 0.38), Color(0.55, 0.4, 0.22), 0], ["Latzhose", 0, Color(0.2, 0.36, 0.66), Color(0.36, 0.52, 0.8), 0],
		["Taschenhose", 5, Color(0.38, 0.42, 0.24), Color(0.28, 0.3, 0.17), 0], ["Lederhose", 12, Color(0.42, 0.25, 0.12), Color(0.55, 0.72, 0.3), 0], ["Schottenrock", ["z", 6], Color(0.12, 0.36, 0.24), Color(0.75, 0.14, 0.14), 1],
		["Schlafanzughose", 5, Color(0.42, 0.6, 0.92), Color(1.0, 0.95, 0.65), 9], ["Pumphose", ["f"], Color(0.6, 0.18, 0.45), Color(1.0, 0.78, 0.25), 0],
		["Tutu", 9, Color(1.0, 0.55, 0.75), Color(1.0, 0.88, 0.92), 0], ["Herzchen-Unterhose", 4, Color(0.97, 0.95, 0.92), Color(0.9, 0.2, 0.28), 10]],
	"sc": [["Stiefel", 0, Color(0.33, 0.18, 0.08), Color(0.38, 0.2, 0.08), 0], ["Turnschuhe", 0, Color(0.85, 0.18, 0.16), Color(0.98, 0.96, 0.92), 0], ["Gummistiefel", 4, Color(1.0, 0.8, 0.12), Color(0.25, 0.25, 0.28), 0],
		["Sandalen", 0, Color(0.5, 0.3, 0.14), Color(0.4, 0.22, 0.1), 0], ["Fellstiefel", 8, Color(0.5, 0.34, 0.2), Color(0.95, 0.92, 0.85), 0], ["Holzschuhe", ["b", 100], Color(0.85, 0.2, 0.18), Color(0.95, 0.9, 0.8), 0],
		["Häschen-Schuhe", ["f"], Color(0.98, 0.94, 0.92), Color(1.0, 0.6, 0.72), 0], ["Taucherflossen", ["f"], Color(0.1, 0.62, 0.72), Color(1.0, 0.82, 0.2), 0],
		["Entenfüße", 5, Color(1.0, 0.55, 0.1), Color(1.0, 0.7, 0.25), 0], ["Bärentatzen", 8, Color(0.42, 0.26, 0.14), Color(0.8, 0.62, 0.42), 0], ["Clownschuhe", 7, Color(0.88, 0.18, 0.16), Color(1.0, 0.82, 0.2), 0]],
	"ja": [["Keine Jacke", 0, Color.WHITE, Color.WHITE, 0], ["Lederweste", 0, Color(0.45, 0.27, 0.13), Color(0.62, 0.42, 0.22), 0], ["Regenjacke", 8, Color(1.0, 0.8, 0.12), Color(0.25, 0.32, 0.42), 0],
		["Fellweste", 12, Color(0.55, 0.38, 0.22), Color(0.88, 0.78, 0.6), 0], ["Fliegerjacke", 20, Color(0.36, 0.2, 0.1), Color(0.95, 0.88, 0.72), 0], ["Frack", ["r", 1], Color(0.1, 0.1, 0.13), Color(0.7, 0.12, 0.2), 0],
		["Poncho", ["z", 8], Color(0.8, 0.3, 0.12), Color(1.0, 0.85, 0.5), 5], ["Warnweste", 3, Color(1.0, 0.5, 0.08), Color(0.9, 0.92, 0.95), 0],
		["Schwimmring-Ente", 10, Color(1.0, 0.84, 0.2), Color(0.98, 0.96, 0.92), 0]],
	"um": [["Kein Umhang", 0, Color.WHITE, Color.WHITE, 0], ["Heldenumhang", 15, Color(0.8, 0.12, 0.14), Color(1.0, 0.8, 0.2), 0], ["Blätterumhang", ["k", 1], Color(0.85, 0.75, 0.25), Color(0.3, 0.6, 0.25), 0],
		["Königsmantel", ["r", 10], Color(0.6, 0.08, 0.2), Color(1.0, 0.8, 0.25), 0], ["Flickenumhang", ["f"], Color(0.5, 0.38, 0.25), Color(0.86, 0.72, 0.48), 0], ["Fledermaus-Umhang", ["f"], Color(0.14, 0.12, 0.2), Color(0.55, 0.1, 0.2), 0],
		["Schmetterlingsflügel", 14, Color(0.98, 0.52, 0.12), Color(0.12, 0.1, 0.14), 0], ["Haifischflosse", 9, Color(0.45, 0.55, 0.65), Color(0.24, 0.28, 0.36), 0], ["Dosen-Rakete", 16, Color(0.85, 0.16, 0.14), Color(0.95, 0.94, 0.9), 0]],
	"hl": [["Nichts", 0, Color.WHITE, Color.WHITE, 0], ["Schal", 4, Color(0.85, 0.18, 0.16), Color(0.98, 0.94, 0.85), 0], ["Fliege", 5, Color(0.75, 0.12, 0.18), Color(0.98, 0.85, 0.3), 0], ["Halstuch", 0, Color(0.2, 0.42, 0.85), Color(0.95, 0.95, 0.95), 5],
		["Blumenkette", ["f"], Color(0.55, 0.35, 0.95), Color.WHITE, 0], ["Holzfäller-Medaille", ["b", 1000], Color(0.2, 0.4, 0.85), Color(0.7, 0.42, 0.1), 0],
		["Würstchenkette", 6, Color(0.82, 0.36, 0.2), Color(0.98, 0.9, 0.75), 0], ["Endlos-Krawatte", 5, Color(0.18, 0.36, 0.8), Color(1.0, 0.82, 0.18), 0]],
}
## Runde 215: ab dieser Nummer stecken die Stücke in models/kleid215.glb (art/kleid215.py), zu kaufen auch am Affen-Flohmarkt
static var NEU215 := {"ob": 9, "ho": 8, "sc": 8, "ja": 8, "um": 6, "hl": 6}
static var ART := {"ob": "Oberteil", "ho": "Hose", "sc": "Schuhe", "ja": "Jacke", "um": "Umhang", "hl": "Hals"}

## Ärmel: 0 lang, 1 der Unterarm ist frei (Haut), 2 der ganze Arm ist frei
static var AERMEL := {"ob": [1, 1, 0, 0, 0, 2, 1, 0, 2, 0, 0, 0], "ja": [-1, -1, 0, -1, 0, 0, -1, -1, -1]}   # -1 = Jacke ohne Ärmel
static var SAUM := [0.0, 0.54, 0.47, 0.52, 0.56, 0.64, 0.8, 0.52, 1.3]   # so weit reichen die Jacken herunter
static var AERMEL_WAHL := ["Wie genäht", "Hochgekrempelt", "Ohne Ärmel", "Ohne Hemd"]
static var TAT_PLATZ := ["Unterarm", "Oberarm", "Brust", "Rücken"]
static var KURZ := [1, 4, 5, 9]        # Hosen, unter denen man das Bein sieht
static var UMSCHLAG := [0, 2]       # Hosen mit Umschlag über dem Stiefel, nicht über hohen Schuhen
static var HOCH := [2, 4, 9, 10]           # hohe Schuhe
static var EIGEN_TRAEGER := [2, 4]  # Hosen mit eigenen Trägern
static var DICK := [3, 4, 9]           # dicke Pullis: Gürtel und Hosenträger liegen darunter
static var HAUTKRAGEN := [5, 8]  # Oberteile, die Hals oder Schulter frei lassen

static var GESICHT := {
	"au": ["Kulleraugen", "Glubschaugen", "Knopfaugen", "Verschlafen", "Lachend", "Entschlossen", "Funkelnd", "Schielend", "Katzenaugen", "Eins groß, eins klein", "Zwinkernd"],
	"br": ["Gerade", "Buschig", "Dünn", "Durchgehend", "Grimmig", "Besorgt", "Eine hoch", "Keine"],
	"na": ["Knopfnase", "Kartoffelnase", "Stupsnase", "Adlernase", "Lange Nase", "Breite Nase", "Schnupfennase", "Mininase"],
	"mu": ["Lächeln", "Grinsen", "Zahnlücke", "Schief", "Staunen", "Zunge raus", "Schmollen", "Ernst", "Grashalm", "Kussmund"],
	"so": ["Keine", "Ein paar", "Ganz viele"], "nr": ["Keine", "Auf der Wange", "Über dem Auge", "Pflaster"],
	"bl": ["Keine", "Runde Brille", "Eckige Brille", "Sonnenbrille", "Herzbrille", "Monokel", "Fliegerbrille", "Augenklappe"],
	"ha": ["Haarkranz", "Kurz", "Wuschelig", "Scheitel", "Dutt", "Zopf", "Lang", "Irokese", "Locken"],
	"bs": ["Vollbart", "Kurzer Bart", "Schnurrbart", "Zwirbelbart", "Kinnbart", "Zopfbart", "Kein Bart"],
}
static var TRAEGER := ["Gürtel und Hosenträger", "Nur Gürtel", "Nichts davon"]

## Fertige Körper zum Antippen: [Name, Größe, Bauch, Schultern, Beine]
static var KOERPER := [["Ganz normal", 50, 50, 50, 50], ["Klein und dick", 10, 100, 60, 15], ["Lang und dünn", 100, 5, 20, 100], ["Bär", 85, 45, 100, 40], ["Kugel", 35, 100, 25, 0],
	["Zwerg", 0, 65, 90, 0], ["Storch", 75, 25, 10, 100], ["Gemütlich", 60, 85, 45, 45]]


## Fehlende und krumme Werte durch den Anfang ersetzen
static func wert(d: Dictionary, k: String) -> int:
	var v = d.get(k)
	if (v is int or v is float) and is_finite(float(v)) and v >= FREI and k in FARBKREIS:
		return mini(int(v), 2 * FREI - 1)
	return clampi(int(v), 0, WERTE[k][0]) if (v is int or v is float) and is_finite(float(v)) else int(WERTE[k][1])


## Farbe zu einem gespeicherten Wert: Nummer in der Liste oder frei vom Farbkreis
static func farbe(liste: Array, i: int) -> Color:
	return Color.hex((i - FREI) << 8 | 255) if i >= FREI else liste[clampi(i, 0, liste.size() - 1)][1]


static func erlaubt(k: String, i: int) -> bool:
	return WERTE.has(k) and i >= 0 and (i <= int(WERTE[k][0]) or k in FARBKREIS and i >= FREI and i < 2 * FREI)


## Wie viel vom Arm frei ist: 0 nichts, 1 der Unterarm, 2 der ganze Arm
static func arm_frei(d: Dictionary) -> int:
	var w := wert(d, "ae")
	if w > 0:
		return maxi(mini(w, 2), int(AERMEL.ob[wert(d, "ob")]) if AERMEL.ja[wert(d, "ja")] != 0 else 0)
	return 0 if AERMEL.ja[wert(d, "ja")] == 0 else int(AERMEL.ob[wert(d, "ob")])


## Für weltkopie.gd: so darf prog.look aussehen
static func form() -> Dictionary:
	var f := {"hut": 0, "hand": 0, "tat": "", "gurt": 0, "gang": 0, "kap": 0}
	for k in WERTE:
		f[k] = WERTE[k][0] if not k in FARBKREIS else 2 * FREI - 1
	return f


static func stueck_id(k: String, i: int) -> String:
	return "%s%d" % [k, i]


static func funde() -> Array:
	var l := []
	for k in STUECKE:
		for i in STUECKE[k].size():
			if STUECKE[k][i][1] is Array and STUECKE[k][i][1][0] == "f":
				l.append(stueck_id(k, i))
	return l
