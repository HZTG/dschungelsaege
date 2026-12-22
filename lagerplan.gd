extends RefCounted
## Update 132 Lagerplan (Adrian: "alles so eng", "unübersichtlich", "man soll richtig verstehen was was ist", "nimm dir mehr Platz").
## EINE Tabelle für alles, was im Camp steht: Lagerfeuer-Platz in der Mitte, vier Hauptstraßen zu vier Toren, eine Ringgasse,
## vier Viertel (Handwerk Südost, Handel Südwest, Wohnen Nordwest, Spaß Nordost), dazu Helfer-Hof (Südstraße) und Abenteuer (Nordstraße).
## - Module mit festem Platz: const LP := preload("res://lagerplan.gd"), dann LP.PLAN.<Name>.
## - Module mit Platzsuche: main.lager_platz(node, PLATZ) (Knoten-Name = Name im Plan). Kennt der Plan den Namen nicht, läuft die alte Suche.
## - Neue Gebäude über main.lager_suche / funktionen.platz bekommen zuerst einen freien Bauplatz aus FREI.
## Vorderseite ist immer lokal -Z. Winkel in Grad. Breite/Tiefe = Grundfläche samt Ausbau-Deko.

const MITTE := Vector3(0, 0, 270)
const PLATZ_R := 16.0     # Pflasterplatz ums Lagerfeuer
const RING_R := 35.0      # Ringgasse
const RING_B := 5.0
const STR_B := 7.0        # Hauptstraßen
const GASSE_R := 54.0     # Wohnstraße
const GASSE_B := 4.0
const GASSE_A := [-176.0, -97.0]
const TOR_R := 70.0       # Außentore; gleich main.ZR[0]
const RUND_R := 74.0      # Rundweg außen ums Camp, verbindet die Tore mit den Trampelpfaden
const RUND_B := 4.0
const AUSSEN_R := 80.0    # so weit laufen die Straßen vor dem Tor weiter
const VERSION := 2        # prog.lager_v: Spielstände mit altem Camp werden einmal umgebaut

const VIERTEL := {
	"handwerk": ["HANDWERK", Color(0.95, 0.6, 0.25), 45.0],
	"handel": ["HANDEL", Color(0.35, 0.62, 0.95), 135.0],
	"wohnen": ["WOHNEN", Color(0.92, 0.42, 0.35), -135.0],
	"spass": ["SPASS & FEIERABEND", Color(0.7, 0.48, 0.92), -45.0],
	"helfer": ["HELFER-HOF", Color(0.45, 0.85, 0.42), 90.0],
	"abenteuer": ["ABENTEUER", Color(0.3, 0.8, 0.7), -90.0],
	"mitte": ["LAGERFEUER-PLATZ", Color(0.95, 0.85, 0.55), 0.0],
}

## Name: [x, z, Drehung, Breite, Tiefe, Schild, Viertel]
const PLAN := {
	# Lagerfeuer-Platz
	"RitzTafel": [11.6, 277.5, 57.0, 4.4, 1.6, "Ritz-Tafel", "mitte"],
	"Schaukasten": [9.1, 280.9, 40.0, 2.0, 1.2, "Falter-Kasten", "mitte"],
	"TippsPult": [6.0, 282.2, 26.0, 1.5, 2.4, "Tipps", "mitte"],
	"Aufgaben": [-4.4, 282.9, -19.0, 3.0, 2.4, "Aufgaben", "mitte"],
	"TeamBrett": [-8.5, 281.3, -37.0, 3.0, 1.0, "Team-Brett", "mitte"],
	"Kartentisch": [-10.4, 277.4, -54.5, 2.9, 2.9, "Karte", "mitte"],
	"Lesepult": [-12.9, 275.5, -67.0, 1.2, 1.2, "Logbuch", "mitte"],
	"Post": [-13.9, 273.1, -77.5, 2.0, 1.5, "Post", "mitte"],
	"Kreidetafel": [-8.1, 274.6, -60.0, 1.6, 1.1, "Feierabend", "mitte"],
	"Erinnerungstruhe": [-3.5, 278.6, -22.0, 1.4, 1.0, "Truhe", "mitte"],
	"Radio": [13.6, 273.4, 76.0, 2.2, 2.2, "Radio", "mitte"],
	"Ente": [6.1, 276.6, 43.0, 1.5, 1.5, "Ente", "mitte"],
	# Handwerk
	"schmiede": [17.5, 287.5, -135.0, 11.8, 7.2, "Schmiede", "handwerk"],
	"WerkzeugWand": [23.3, 275.8, -104.0, 3.0, 1.0, "Werkzeug-Wand", "handwerk"],
	"werkbank": [43.0, 277.4, -0.0, 7.0, 2.4, "Werkbank", "handwerk"],
	"SaegeBank": [52.0, 277.4, -0.0, 3.2, 2.4, "Kettensägen-Bank", "handwerk"],
	"truhe": [41.7, 285.6, 69.5, 4.4, 2.4, "Holzlager", "handwerk"],
	"RohstoffRegal": [38.3, 292.6, 59.5, 4.7, 1.5, "Rohstoffe", "handwerk"],
	"ErzBank": [34.3, 298.3, 50.5, 2.8, 2.0, "Erz-Bank", "handwerk"],
	"AxtStaender": [30.3, 302.5, 43.0, 2.6, 1.2, "Axt-Ständer", "handwerk"],
	"schreinerei": [21.7, 310.0, 28.5, 6.8, 5.2, "Schreinerei", "handwerk"],
	"muehle": [55.9, 295.8, 65.2, 26.2, 12.4, "Sägemühle", "handwerk"],
	"Windrad": [64.0, 277.0, -0.0, 1.8, 1.8, "Windrad", "handwerk"],
	"garage": [42.7, 316.1, 42.8, 11.8, 9.8, "Werkstatt", "handwerk"],
	"erfinder": [31.6, 325.4, 29.7, 8.4, 7.2, "Baumeister", "handwerk"],
	"Koehlerplatz": [19.1, 330.9, 17.4, 9.2, 6.4, "Köhlerei", "handwerk"],
	"Kohlenmeiler": [17.0, 320.8, 18.5, 5.6, 4.0, "Kohlenmeiler", "handwerk"],
	"HolzTurm": [41.3, 298.9, 55.0, 2.6, 2.6, "Wackel-Turm", "handwerk"],
	"KarrenStand": [47.1, 288.5, 68.5, 5.2, 2.4, "Schubkarren", "handwerk"],
	# Helfer-Hof
	"huette": [8.8, 312.0, 90.0, 6.2, 2.0, "Helfer-Markt", "helfer"],
	"HelferWerkplatz": [7.8, 331.8, 90.0, 4.9, 3.0, "Helfer-Werkplatz", "helfer"],
	"Baumschule": [-8.4, 322.1, -90.0, 5.2, 3.4, "Baumschule", "helfer"],
	"BerufsTafel": [6.9, 294.0, -164.0, 5.4, 2.0, "Berufe", "helfer"],
	"ZunftTafel": [8.2, 323.0, 90.0, 3.2, 1.9, "Zünfte", "helfer"],
	# Handel
	"Holzhof": [-9.6, 332.6, -90.0, 8.8, 7.0, "Holzhof", "handel"],
	"rucksack": [-9.4, 293.2, 158.0, 10.2, 5.8, "Rucksack-Laden", "handel"],
	"auktion": [-23.0, 279.8, 113.0, 5.0, 3.0, "Holz-Auktion", "handel"],
	"Karawane": [-32.9, 302.9, -45.0, 14.0, 11.5, "Karawanen-Markt", "handel"],
	"Brot": [-43.8, 280.1, -77.0, 3.0, 2.0, "Bertas Brot", "handel"],
	"HolzKurs": [-29.1, 322.5, -29.0, 5.2, 2.0, "Holzpreise", "handel"],
	"AffenStand": [-38.7, 317.8, -39.0, 4.0, 3.6, "Affen-Stand", "handel"],
	"Laster": [-47.5, 311.3, -49.0, 3.4, 8.8, "Holz-Laster", "handel"],
	"hafen": [-57.1, 294.2, -67.0, 7.0, 7.0, "Luftschiff", "handel"],
	"Waschbach": [-58.0, 277.0, -0.0, 9.6, 3.3, "Waschbach", "handel"],
	# Wohnen
	"Grundstueck0": [-60.8, 251.4, -107.0, 12.0, 9.4, "Haus 1", "wohnen"],
	"MeinBaum0": [-43.4, 255.5, 71.5, 6.8, 6.2, "Mein Baum 1", "wohnen"],
	"Grundstueck1": [-52.7, 234.4, -124.0, 12.0, 9.4, "Haus 2", "wohnen"],
	"MeinBaum1": [-38.0, 244.4, 56.0, 6.8, 6.2, "Mein Baum 2", "wohnen"],
	"Grundstueck2": [-40.0, 220.6, -141.0, 12.0, 9.4, "Haus 3", "wohnen"],
	"MeinBaum2": [-28.8, 234.4, 39.0, 6.8, 6.2, "Mein Baum 3", "wohnen"],
	"Grundstueck3": [-23.8, 211.0, -158.0, 12.0, 9.4, "Haus 4", "wohnen"],
	"MeinBaum3": [-18.3, 228.0, 23.5, 6.8, 6.2, "Mein Baum 4", "wohnen"],
	"Gaertnerei": [-21.1, 257.3, 59.0, 13.2, 9.2, "Gärtnerei", "wohnen"],
	"KapiStall": [-9.2, 246.6, 21.5, 8.8, 8.4, "Kapi-Stall", "wohnen"],
	"Kleiderschrank": [-44.0, 264.7, -180.0, 2.3, 1.2, "Kleiderschrank", "wohnen"],
	"Tierhaus": [-8.6, 211.8, -90.0, 5.0, 5.0, "Tierhaus", "wohnen"],
	"GeschenkeBaum": [-8.2, 222.2, -90.0, 4.4, 4.4, "Geschenke-Baum", "wohnen"],
	# Spaß & Feierabend
	"rad": [6.9, 246.0, -16.0, 3.0, 2.0, "Glücksrad", "spass"],
	"Rangtafel": [16.8, 250.7, -41.0, 9.9, 2.3, "Rangliste", "spass"],
	"trophaeen": [23.4, 261.7, -70.5, 9.0, 2.6, "Trophäen", "spass"],
	"SkulpturenPark": [22.9, 231.9, 149.0, 13.8, 8.0, "Skulpturen-Park", "spass"],
	"WochenWettbewerb": [35.4, 243.8, 126.5, 11.2, 3.6, "Wettbewerb", "spass"],
	"teich": [43.1, 258.9, 104.5, 9.4, 9.4, "Angelteich", "spass"],
	"Halle": [31.9, 218.0, 148.5, 17.6, 14.0, "Glücks-Halle", "spass"],
	"Taverne": [48.0, 233.2, 127.5, 10.4, 17.0, "Taverne", "spass"],
	"FotoWand": [57.1, 243.4, 115.0, 5.2, 3.4, "Foto-Wand", "spass"],
	"Museum": [61.2, 257.5, 101.5, 12.6, 12.2, "Museum", "spass"],
	# Abenteuer
	"portal": [8.5, 228.5, 90.0, 5.2, 2.4, "Teleporter", "abenteuer"],
	"altar": [11.5, 218.7, 90.0, 9.0, 9.4, "Ur-Altar", "abenteuer"],
	"Abschiedstafel": [8.4, 210.1, 90.0, 3.6, 1.0, "Abschiedstafel", "abenteuer"],
	"ExpeditionsTor": [0.0, 201.4, -180.0, 9.4, 11.8, "Expedition", "abenteuer"],
	"Waechter": [-32.0, 184.0, -180.0, 12.0, 9.0, "Wächter-Tor", "abenteuer"],
	"Sternwarte": [-17.5, 184.0, -90.0, 4.0, 4.0, "Sternwarte", "abenteuer"],
	"Denkmal": [-9.0, 190.0, -90.0, 4.0, 4.0, "Denkmal", "abenteuer"],
	"AussichtsTurm": [23.0, 182.0, 90.0, 17.6, 13.2, "Aussichtsturm", "abenteuer"],
	# Update 134: Natur und Spaß
	"NaturEcke": [-11.7, 203.9, 10.0, 10.2, 3.6, "Natur-Ecke", "wohnen"],
	"DuellPlatz": [13.2, 255.7, 137.3, 7.2, 5.2, "Holzfäller-Duell", "spass"],
	"Flohmarkt": [-16.6, 307.0, -24.1, 6.3, 4.6, "Affen-Flohmarkt", "handel"],
	"WetterWette": [48.2, 247.6, 114.9, 5.4, 3.4, "Wetter-Wette", "spass"],
	"Wunschbrunnen": [18.0, 262.9, -158.6, 3.4, 4.2, "Wunschbrunnen", "spass"],
	"MessTafel": [5.3, 289.0, 105.6, 2.6, 2.1, "Mess-Tafel", "handwerk"],
	# neue Orte (ort7.gd), stehen erst ab ihrer Zone
	"Ruhmeshalle": [14.4, 203.7, -12.2, 9.2, 5.9, "Ruhmeshalle", "spass"],
	"Papiermuehle": [32.0, 312.0, 37.3, 8.7, 5.0, "Papiermühle", "handwerk"],
	"Wetterstation": [-7.9, 230.7, -168.7, 6.9, 3.0, "Wetterstation", "abenteuer"],
	"Zeitung": [-15.4, 281.1, -54.1, 5.6, 4.3, "Zeitung", "handel"],
	"Badehaus": [-20.3, 290.9, 135.9, 5.8, 4.8, "Badehaus", "handel"],
	"Harzkueche": [27.8, 280.4, -110.5, 5.4, 4.2, "Harz-Küche", "handwerk"],
	"WunderGarten": [-22.1, 333.8, 160.9, 8.0, 7.0, "Wunder-Garten", "handel"],
	"Leuchtturm": [-37.3, 287.0, -65.5, 4.6, 5.5, "Leuchtturm", "handel"],
}
## freie Bauplätze für neue Gebäude: [x, z, Drehung, Breite, Tiefe]
const FREI := [
	[-65.8, 285.8, 103.5, 8.0, 7.0],
	[-6.8, 310.5, -99.5, 6.0, 5.0],
	[-64.1, 263.3, 174.1, 6.0, 5.0],
	[-41.5, 323.8, 142.4, 6.0, 5.0],
	[-57.3, 305.9, 122.1, 6.0, 5.0],
	[-31.2, 330.3, 152.6, 6.0, 5.0],
	[-48.2, 285.8, -71.9, 6.0, 5.0],
]
## Holzschild je Gebäude: [x, z, Drehung], aus demselben Werkzeug (frei von Gebäuden und Straßen)
const SCHILDER := {
	"schmiede": [16.5, 295.5, -135.0],
	"werkbank": [46.9, 274.9, -0.0],
	"SaegeBank": [54.0, 274.9, -0.0],
	"truhe": [40.3, 282.3, 69.5],
	"RohstoffRegal": [38.0, 289.2, 59.5],
	"ErzBank": [33.7, 295.5, 50.5],
	"AxtStaender": [30.3, 300.0, 43.0],
	"schreinerei": [23.2, 304.7, 28.5],
	"muehle": [54.8, 280.4, 65.2],
	"garage": [43.1, 307.2, 42.8],
	"erfinder": [33.2, 318.9, 29.7],
	"Koehlerplatz": [22.5, 325.1, 17.4],
	"huette": [6.5, 308.5, 90.0],
	"HelferWerkplatz": [5.0, 328.9, 90.0],
	"Baumschule": [-5.4, 325.1, -90.0],
	"BerufsTafel": [4.9, 297.0, -164.0],
	"ZunftTafel": [5.9, 321.0, 90.0],
	"Holzhof": [-4.8, 337.4, -90.0],
	"rucksack": [-16.0, 295.0, 158.0],
	"auktion": [-26.7, 278.2, 113.0],
	"Karawane": [-22.7, 303.1, -45.0],
	"Brot": [-41.2, 281.5, -77.0],
	"HolzKurs": [-25.3, 321.9, -29.0],
	"AffenStand": [-34.9, 316.9, -39.0],
	"Laster": [-41.9, 309.2, -49.0],
	"hafen": [-51.1, 295.9, -67.0],
	"Waschbach": [-52.8, 274.1, -0.0],
	"Gaertnerei": [-22.5, 248.3, 59.0],
	"KapiStall": [-15.7, 243.2, 21.5],
	"Kleiderschrank": [-45.5, 266.1, -180.0],
	"Tierhaus": [-4.8, 214.7, -90.0],
	"GeschenkeBaum": [-4.7, 224.8, -90.0],
	"rad": [9.4, 244.3, -16.0],
	"Rangtafel": [22.4, 252.3, -41.0],
	"trophaeen": [27.3, 265.1, -70.5],
	"SkulpturenPark": [13.9, 232.6, 149.0],
	"WochenWettbewerb": [29.3, 240.8, 126.5],
	"teich": [36.0, 255.4, 104.5],
	"Halle": [19.7, 220.3, 148.5],
	"Taverne": [36.8, 234.7, 127.5],
	"FotoWand": [53.1, 241.9, 115.0],
	"Museum": [52.7, 252.4, 101.5],
	"portal": [6.0, 225.5, 90.0],
	"altar": [5.5, 213.8, 90.0],
	"ExpeditionsTor": [-5.1, 208.6, -180.0],
	"Waechter": [-38.4, 189.8, -180.0],
	"Sternwarte": [-14.2, 186.4, -90.0],
	"Denkmal": [-5.7, 192.4, -90.0],
	"AussichtsTurm": [15.1, 172.8, 90.0],
	"NaturEcke": [-7.7, 200.4, 10.0],
	"DuellPlatz": [7.4, 254.9, 137.3],
	"Flohmarkt": [-12.4, 308.9, -24.1],
	"WetterWette": [44.9, 246.9, 114.9],
	"Wunschbrunnen": [20.2, 265.4, -158.6],
	"MessTafel": [4.1, 286.7, 105.6],
	"Ruhmeshalle": [20.2, 204.9, -12.2],
	"Papiermuehle": [32.8, 306.9, 37.3],
	"Wetterstation": [-12.0, 233.9, -168.7],
	"Zeitung": [-10.6, 282.6, -54.1],
	"Badehaus": [-23.4, 287.9, 135.9],
	"Harzkueche": [26.3, 284.2, -110.5],
	"Leuchtturm": [-35.7, 290.3, -65.5],
	"WunderGarten": [-18.4, 337.6, 160.9],
}
## große Viertel-Schilder an den Ring-Kreuzungen: [Viertel, x, z, Drehung]
const VIERTEL_SCHILDER := [
	["spass", 30.6, 264.0, 90.0],
	["handwerk", 30.6, 276.0, 90.0],
	["handwerk", 6.0, 300.6, 0.0],
	["handel", -6.0, 300.6, 0.0],
	["handel", -30.6, 276.0, -90.0],
	["wohnen", -30.6, 264.0, -90.0],
	["wohnen", -6.0, 239.4, 180.0],
	["spass", 6.0, 239.4, 180.0],
]

## Mitte der Grundfläche im Raum der Station (die Modelle stehen nicht mittig auf ihrem Ursprung)
const VERSATZ := {"muehle": Vector2(-0.5, 1.28), "schmiede": Vector2(1.04, -0.25), "rucksack": Vector2(1.73, 0), "garage": Vector2(1.4, 2.53),
	"werkbank": Vector2(1.35, 0), "huette": Vector2(1.35, -0.1), "trophaeen": Vector2(1.35, 0), "altar": Vector2(0, 0.25), "schreinerei": Vector2(0, -0.2)}
## Anhängsel einer Station: steht sie nicht mehr am Plan-Platz (umgezogen), sucht das Anhängsel wieder selbst
const ANHANG := {"RohstoffRegal": "truhe", "KarrenStand": "truhe", "HolzTurm": "muehle", "WerkzeugWand": "schmiede"}
const FREI_AB := 9.0      # kleiner (m²) = Kleinkram, der verbraucht keinen Bauplatz

var main: Node
var vergeben := {}        # Name -> Nummer in FREI
var deko: Array = []      # [Mitte, Radius]: feste Dinge aus campschmuck.gd, dort wächst nichts und steht niemand


func _init(m: Node) -> void:
	main = m


# ---------------------------------------------------------------- Plätze

static func ort(name: String) -> Vector3:
	return Vector3(PLAN[name][0], 0, PLAN[name][1])


static func dreh(name: String) -> float:
	return deg_to_rad(float(PLAN[name][2]))


## Ursprung einer Station: Mitte der Grundfläche minus Versatz
static func station(k: String) -> Vector3:
	var v: Vector2 = VERSATZ.get(k, Vector2.ZERO)
	return ort(k) - Basis(Vector3.UP, dreh(k)) * Vector3(v.x, 0, v.y)


func am_platz(k: String) -> bool:
	return main.station_pos.has(k) and main._flat(main.station_pos[k]).distance_to(station(k)) < 1.0


## Kamera-Punkt vor einer Station (Kontrollbilder)
func vor(p: Vector3, weit: float) -> Vector3:
	for k in main.station_pos:
		if main._flat(main.station_pos[k]).distance_to(main._flat(p)) < 0.5:
			return main.st_ort(k, Vector3(0, 0.5, -weit))
	return p + main._flat(MITTE - p).normalized() * weit + Vector3(0, 0.5, 0)


## Knoten auf seinen Plan-Platz stellen (Mitte von platz = Mitte der Fläche). false = kein Platz im Plan, selbst suchen.
## neu_ok: Unbekanntes (neue Gebäude) darf einen freien Bauplatz nehmen.
func hin(n: Node3D, platz: AABB, neu_ok := false) -> bool:
	var nm := str(n.name)
	var e: Array = []
	if PLAN.has(nm):
		if ANHANG.has(nm) and not am_platz(ANHANG[nm]):
			return false
		e = PLAN[nm]
	elif neu_ok:
		var i := _bauplatz(nm, platz)
		if i >= 0:
			e = FREI[i]
	if e.is_empty():
		return false
	var b := Basis(Vector3.UP, deg_to_rad(float(e[2])))
	var m := platz.get_center()
	n.position = Vector3(e[0], 0, e[1]) - b * Vector3(m.x, 0, m.z)
	n.rotation = Vector3(0, deg_to_rad(float(e[2])), 0)
	if main.funktionen and n.is_inside_tree() and main.multiplayer.has_multiplayer_peer() and main.multiplayer.is_server():
		main.funktionen._roden(n, platz)
	return true


## kleinster freier Bauplatz, auf den es passt (-1 = keiner). Gleiche Reihenfolge = gleicher Platz auf allen Rechnern.
func _bauplatz(nm: String, platz: AABB) -> int:
	if vergeben.has(nm):
		return vergeben[nm]
	var g := platz.size
	if g.x * g.z < FREI_AB:
		return -1
	var best := -1
	for i in FREI.size():
		var f: Array = FREI[i]
		if i in vergeben.values() or g.x > float(f[3]) + 0.4 or g.z > float(f[4]) + 0.4:
			continue
		var besetzt := false
		for k in main.station_pos:  # dorthin umgezogene Station
			besetzt = besetzt or main._flat(main.station_pos[k]).distance_to(Vector3(f[0], 0, f[1])) < 8.0
		if not besetzt and (best < 0 or f[3] * f[4] < FREI[best][3] * FREI[best][4]):
			best = i
	if best >= 0:
		vergeben[nm] = best
	return best


## Strafpunkte für die alten Platz-Suchen: nicht auf Straßen und nicht auf fremde Plan-Flächen
func strafe(n: Node3D, platz: AABB) -> float:
	var s := 0.0
	var xf := n.global_transform
	for q in [platz.get_center(), platz.get_endpoint(0), platz.get_endpoint(1), platz.get_endpoint(4), platz.get_endpoint(5)]:
		var w: Vector3 = xf * q
		if auf_strasse(w):
			s += 400.0
		if flaeche(w, str(n.name)) != "":
			s += 400.0
	return s


## Name der Plan-Fläche, in der p liegt ("" = frei)
func flaeche(p: Vector3, ausser := "", rand := 0.0) -> String:
	for k in PLAN:
		if k != ausser and _drin(PLAN[k], p, rand):
			return k
	return ""


static func _drin(e: Array, p: Vector3, rand: float) -> bool:
	var l := Vector2(p.x - float(e[0]), p.z - float(e[1])).rotated(deg_to_rad(float(e[2])))
	return absf(l.x) < float(e[3]) * 0.5 + rand and absf(l.y) < float(e[4]) * 0.5 + rand


## Liegt p auf einer Straße oder dem Platz? (rand > 0 = auch knapp daneben)
static func auf_strasse(p: Vector3, rand := 0.0) -> bool:
	var x := p.x - MITTE.x
	var z := p.z - MITTE.z
	var r := Vector2(x, z).length()
	if r > AUSSEN_R:
		return false
	if r < PLATZ_R + rand or absf(x) < STR_B * 0.5 + rand or absf(z) < STR_B * 0.5 + rand:
		return true
	if absf(r - RING_R) < RING_B * 0.5 + rand or absf(r - RUND_R) < RUND_B * 0.5 + rand:
		return true
	var a := rad_to_deg(atan2(z, x))
	return absf(r - GASSE_R) < GASSE_B * 0.5 + rand and a > GASSE_A[0] and a < GASSE_A[1]


## Freie Wiese im Camp: weder Straße noch Grundfläche noch der Weg vor einer Tür
func gruen(p: Vector3) -> bool:
	return not auf_strasse(p, 0.6) and flaeche(p, "", 1.2) == "" and flaeche_frei(p) < 0 and not deko_nah(p, 0.4)


func deko_nah(p: Vector3, r: float) -> bool:
	for d in deko:
		if Vector2(p.x - d[0].x, p.z - d[0].z).length() < float(d[1]) + r:
			return true
	return false


static func flaeche_frei(p: Vector3) -> int:
	for i in FREI.size():
		if _drin(FREI[i], p, 0.0):
			return i
	return -1


static func schild_nah(p: Vector3, r: float) -> bool:
	for k in SCHILDER:
		if Vector2(p.x - float(SCHILDER[k][0]), p.z - float(SCHILDER[k][1])).length() < r:
			return true
	for v in VIERTEL_SCHILDER:
		if Vector2(p.x - float(v[1]), p.z - float(v[2])).length() < r + 2.5:  # die großen Tafeln brauchen freie Sicht
			return true
	return false


## Fußweg vom Südtor zu einem Ort im Camp, immer auf der Straße: Südstraße, dann Ringgasse bis auf seine Höhe
static func strassenweg(ziel: Vector3) -> Array:
	var out := [MITTE + Vector3(0, 0, TOR_R - 2.0)]
	var d := Vector2(ziel.x - MITTE.x, ziel.z - MITTE.z)
	if absf(d.x) < 14.0 and d.y > RING_R:  # liegt an der Südstraße
		out.append(MITTE + Vector3(0, 0, d.y))
		return out
	var a := d.angle()
	var n := maxi(1, ceili(absf(wrapf(a - PI / 2, -PI, PI)) / 0.3))
	for i in n + 1:
		var w := lerp_angle(PI / 2, a, float(i) / n)
		out.append(MITTE + Vector3(cos(w), 0, sin(w)) * RING_R)
	return out


## Viertel eines Punkts im Camp (nach Richtung)
static func viertel_bei(p: Vector3) -> String:
	var x := p.x - MITTE.x
	var z := p.z - MITTE.z
	return ("handwerk" if x >= 0.0 else "handel") if z >= 0.0 else ("spass" if x >= 0.0 else "wohnen")


## Straßen als Linien [von, bis, Breite] (Karte, Minikarte, Laternen)
static func linien() -> Array:
	var out := []
	for a in [0.0, 90.0, 180.0, -90.0]:
		var d := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		out.append([MITTE + d * PLATZ_R, MITTE + d * AUSSEN_R, STR_B])
	for b in [[RING_R, RING_B, -180.0, 180.0, 24], [GASSE_R, GASSE_B, GASSE_A[0], GASSE_A[1], 8], [RUND_R, RUND_B, -180.0, 180.0, 48]]:
		var alt := Vector3.INF
		for k in int(b[4]) + 1:
			var a := deg_to_rad(lerpf(b[2], b[3], float(k) / b[4]))
			var p: Vector3 = MITTE + Vector3(cos(a), 0, sin(a)) * float(b[0])
			if alt != Vector3.INF:
				out.append([alt, p, b[1]])
			alt = p
	return out


## Boden-Maske für den GROUND_SHADER, zwei Pixel je Meter: R = Straße, G = Hausboden und Türweg (beide als weiches Abstandsfeld:
## 0.5 = Kante, +-RAMPE Meter), B = Belag (Viertel), A = festgetretenes Gras rund ums Haus.
const MASKE_M := 168.0
const MASKE_N := 336
const RAMPE := 1.6
const TUERWEG_B := 1.1     # halbe Breite des Trampelwegs von der Haustür zur Straße
const TUERWEG_MAX := 11.0
const BELAG := {"handwerk": 0.9, "helfer": 0.5, "handel": 0.5, "wohnen": 0.1, "spass": 0.1, "abenteuer": 0.1}  # 0.9 Sägespäne, 0.5 Kies, 0.1 Erde


## Abstand zur nächsten Straßenkante in Metern, innen negativ
static func strasse_abst(p: Vector3) -> float:
	var x := p.x - MITTE.x
	var z := p.z - MITTE.z
	var r := Vector2(x, z).length()
	var d := r - PLATZ_R
	d = minf(d, maxf(minf(absf(x), absf(z)) - STR_B * 0.5, r - AUSSEN_R))
	d = minf(d, minf(absf(r - RING_R) - RING_B * 0.5, absf(r - RUND_R) - RUND_B * 0.5))
	var a := rad_to_deg(atan2(z, x))
	if a > GASSE_A[0] and a < GASSE_A[1]:
		d = minf(d, absf(r - GASSE_R) - GASSE_B * 0.5)
	return d


## Länge des Wegs von der Vorderkante bis zur Straße (0 = keine Straße davor)
static func tuerweg(e: Array) -> float:
	var b := Basis(Vector3.UP, deg_to_rad(float(e[2])))
	var l := 0.0
	while l < TUERWEG_MAX:
		if strasse_abst(Vector3(e[0], 0, e[1]) + b * Vector3(0, 0, -float(e[4]) * 0.5 - l)) < 0.0:
			return l
		l += 0.5
	return 0.0


static func maske() -> ImageTexture:
	var img := Image.create(MASKE_N, MASKE_N, false, Image.FORMAT_RGBA8)
	var s := MASKE_N / MASKE_M
	for px in MASKE_N:
		for pz in MASKE_N:
			var w := MITTE + Vector3((px + 0.5) / s - MASKE_M * 0.5, 0, (pz + 0.5) / s - MASKE_M * 0.5)
			img.set_pixel(px, pz, Color(clampf(0.5 - strasse_abst(w) / (2.0 * RAMPE), 0.0, 1.0), 0, 0.1, 0))
	for k in PLAN:
		var e: Array = PLAN[k]
		if e[6] == "mitte":
			continue
		var weg := tuerweg(e)
		var rad := (Vector2(e[3], e[4]).length() * 0.5 + 3.0 + weg)
		var c := Vector2(float(e[0]) - MITTE.x, float(e[1]) - MITTE.z)
		var ry := deg_to_rad(float(e[2]))
		var haus := Vector2(e[3], e[4]) * 0.5 - Vector2.ONE * 0.5
		for px in range(maxi(0, floori((c.x - rad + MASKE_M * 0.5) * s)), mini(MASKE_N, ceili((c.x + rad + MASKE_M * 0.5) * s))):
			for pz in range(maxi(0, floori((c.y - rad + MASKE_M * 0.5) * s)), mini(MASKE_N, ceili((c.y + rad + MASKE_M * 0.5) * s))):
				var l := (Vector2(px + 0.5, pz + 0.5) / s - Vector2.ONE * MASKE_M * 0.5 - c).rotated(ry)
				var q := l.abs() - haus
				var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 0.5  # gerundetes Rechteck
				if weg > 0.0 and l.y < 0.0:
					d = minf(d, maxf(absf(l.x) - TUERWEG_B, -l.y - float(e[4]) * 0.5 - weg - 1.0))
				var alt := img.get_pixel(px, pz)
				var g := clampf(0.5 - d / (2.0 * RAMPE), 0.0, 1.0)
				var tritt := clampf(1.0 - d / 3.0, 0.0, 1.0)
				img.set_pixel(px, pz, Color(alt.r, maxf(alt.g, g), BELAG[e[6]] if g > alt.g else alt.b, maxf(alt.a, tritt)))
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- Laufen: Affen und Störenfriede gehen um Wände herum

const FUEHLER := 1.3
const UM_WINKEL := [0.0, 0.6, 1.2, 1.85, 2.5]
const UM_MAX := 5.0       # so lange (s) sucht einer den Weg außen herum, dann nimmt er ein anderes Ziel


## Ein Schritt Richtung ziel. Steht dort etwas Festes (Haus, Zaun, Stamm), geht es an der Wand entlang.
## d merkt sich die Seite ("um": 1/-1/0), wie lange schon ("um_t") und ob es keinen Weg gibt ("fest").
## Kosten: ein Strahl je Schritt, solange der Weg frei ist, kein Suchen über alle Gebäude.
func schritt(d: Dictionary, von: Vector3, ziel: Vector3, weit: float, dt: float) -> Vector3:
	var to := Vector3(ziel.x - von.x, 0, ziel.z - von.z)
	var l := to.length()
	d["fest"] = false
	if l < 0.05:
		return von
	var dir := to / l
	var seite: float = d.get("um", 0.0)
	if not _wand(von, dir, minf(FUEHLER, l)):
		var ruhe: float = float(d.get("um_t", 0.0)) - dt * 0.5  # klingt langsam ab: Pendeln in einer Nische zählt weiter
		d["um_t"] = maxf(0.0, ruhe)
		if ruhe <= 0.0:
			d["um"] = 0.0
		return von + dir * minf(weit, l)
	d["um_t"] = float(d.get("um_t", 0.0)) + dt
	if float(d["um_t"]) > UM_MAX:
		d["fest"] = true
		d["um_t"] = 0.0
		d["um"] = 0.0
		return von
	if seite == 0.0:  # die Seite nehmen, die zuerst frei ist
		seite = 1.0
		for w in [0.6, 1.2, 1.85]:
			if not _wand(von, dir.rotated(Vector3.UP, w), FUEHLER):
				break
			if not _wand(von, dir.rotated(Vector3.UP, -w), FUEHLER):
				seite = -1.0
				break
		d["um"] = seite
	for s in [seite, -seite]:
		for w in UM_WINKEL.slice(1):
			var v := dir.rotated(Vector3.UP, w * s)
			if not _wand(von, v, FUEHLER):
				d["um"] = s
				return von + v * weit
	d["fest"] = true
	return von


## Affe auf dem Weg zu seinem Ziel. Weit weg von allen Spielern läuft er einfach geradeaus (dort sieht ihn keiner,
## und Kollisionen von Bäumen gibt es nur in Spielernähe).
func affe(m: Dictionary, weit: float, dt: float) -> Vector3:
	m.nah_t = float(m.get("nah_t", 0.0)) - dt
	if float(m.nah_t) <= 0.0:
		m.nah_t = 1.0
		m.nah = false
		for pl in main.players_node.get_children():
			m.nah = m.nah or main._flat(pl.global_position).distance_to(m.pos) < 100.0
	if not m.nah:
		return m.pos + (m.target - m.pos).limit_length(weit)
	var p := schritt(m, m.pos, m.target, weit, dt)
	if m.fest:  # kommt nicht hin: anderes Ziel, Verfolgung aufgeben
		m.timer = 0.0
		if m.state == "chase":
			m.state = "wander"
			m.cd = 6.0
	return p


func _wand(von: Vector3, dir: Vector3, weit: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(von + Vector3(0, 0.6, 0), von + Vector3(0, 0.6, 0) + dir * weit, 1)
	var h: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
	return not h.is_empty() and h.collider is StaticBody3D


# ---------------------------------------------------------------- Alte Spielstände

## Camp von vor Update 132: gemerkte Plätze verwerfen, Selbstgebautes auf Straßen und Bauplätzen zurückgeben (Holz und Geld).
## Gibt true zurück, wenn umgebaut wurde.
func umbau(data: Dictionary) -> bool:
	var p = data.get("prog")
	if typeof(p) != TYPE_DICTIONARY or int(p.get("lager_v", 1)) >= VERSION:
		return false
	data.erase("stations")
	for k in ["fk_platz", "bf_platz", "h2_platz", "ritz"]:  # ritz: Baum-Nummern, der Wald ist neu gewachsen
		p.erase(k)
	var tr = p.get("trampel")  # ausgetretene Felder, die jetzt im Camp liegen
	if typeof(tr) == TYPE_DICTIONARY:
		for k in tr.keys():
			var xz: PackedStringArray = str(k).split(",")
			if xz.size() == 2 and Vector2(float(xz[0]) * 5.0 - MITTE.x, float(xz[1]) * 5.0 - MITTE.z).length() < TOR_R + 4.0:
				tr.erase(k)
	return true


## Bauteile, die auf einer Straße oder einer Plan-Fläche stehen: abbauen, Holz und Geld zurück. Gibt die Anzahl zurück.
func bauteile_raeumen() -> int:
	var weg := []
	for id in main.pieces:
		var pc: Dictionary = main.pieces[id]
		var r: float = float(main.PIECES[pc.type].r) * 0.5
		if auf_strasse(pc.pos, r) or flaeche(pc.pos, "", r) != "":
			weg.append(id)
	for id in weg:
		var t: int = main.pieces[id].type
		main.wood_store += int(main.PIECES[t].cost)
		main.money += float(main.PIECES[t].get("geld", 0.0)) * main.geld_s()
		main.pieces[id].node.queue_free()
		main.pieces.erase(id)
	return weg.size()


## Nach dem Laden eines alten Camps: Bauteile abräumen, Helfer-Posten vor die Tore, Bescheid sagen
func nach_umbau() -> void:
	var n := bauteile_raeumen()
	var hws = main.prog.get("hw", [])
	if typeof(hws) == TYPE_ARRAY:
		for hw in hws:
			var po = hw.get("post") if typeof(hw) == TYPE_DICTIONARY else null
			if typeof(po) == TYPE_ARRAY and po.size() >= 2:
				var v := Vector2(float(po[0]) - MITTE.x, float(po[1]) - MITTE.z)
				if v.length() < TOR_R + 2.0:
					v = (v.normalized() if v.length() > 1.0 else Vector2.DOWN) * 88.0
					po[0] = v.x + MITTE.x
					po[1] = v.y + MITTE.z
	main.notify_local("Das Camp ist neu und viel größer! Alles hat jetzt seinen Platz an einer Straße.%s" % (" %d Bauteile standen im Weg: Holz und Geld sind zurück." % n if n > 0 else ""))


# ---------------------------------------------------------------- Prüfen (--selftest)

func selbsttest() -> Array:
	var f := []
	for a in PLAN:
		var ea: Array = PLAN[a]
		var ecken := [Vector3.ZERO]
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				ecken.append(Vector3(sx * ea[3], 0, sz * ea[4]))
		for q in ecken:
			var w := ort(a) + Basis(Vector3.UP, dreh(a)) * (q as Vector3)
			if flaeche(w, a) != "":
				f.append("plan %s auf %s" % [a, flaeche(w, a)])
			if ea[6] != "mitte" and a != "ExpeditionsTor" and auf_strasse(w):
				f.append("plan %s auf der straße" % a)
	for e in FREI:
		if flaeche(Vector3(e[0], 0, e[1])) != "" or auf_strasse(Vector3(e[0], 0, e[1])):
			f.append("bauplatz belegt %s" % str(e))
	var alt := {"stations": {"rad": [-9, 256, 0.0]}, "prog": {"fk_platz": {"Museum": [1, 2, 0.0, 113]}, "trampel": {"0,54": 3, "100,100": 2}}}
	if not umbau(alt) or alt.has("stations") or alt.prog.has("fk_platz") or alt.prog.trampel.size() != 1:
		f.append("umbau %s" % str(alt))
	if umbau({"stations": {}, "prog": {"lager_v": 2.0}}) or umbau({}):
		f.append("umbau neu")
	# Affe hinter einer Wand: muss außen herum ans Ziel, nie durch die Kiste
	var wand := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(10, 3, 4)
	cs.shape = bs
	wand.add_child(cs)
	main.add_child(wand)
	var c := Vector3(0, 0, 3000)  # leerer Boden weit draußen
	wand.global_position = c + Vector3(0, 1.5, 0)
	await main.get_tree().physics_frame
	await main.get_tree().physics_frame
	for start in [Vector3(0.3, 0, -6), Vector3(-4, 0, -5), Vector3(4.6, 0, -4)]:
		var d := {}  # wie ein Affe, der immer dasselbe Ziel will
		var p: Vector3 = c + start
		var ziel := c + Vector3(0.0, 0, 6)
		var drin := false
		for i in 400:
			p = schritt(d, p, ziel, 0.15, 0.05)
			drin = drin or (absf(p.x - c.x) < 5.0 and absf(p.z - c.z) < 2.0)
		if drin or p.distance_to(ziel) > 1.0:
			f.append("affe wand drin %s rest %.1f" % [drin, p.distance_to(ziel)])
	wand.queue_free()
	return f
