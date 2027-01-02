extends RefCounted
## Update 132 Lagerplan (Adrian: "alles so eng", "unübersichtlich", "man soll richtig verstehen was was ist", "nimm dir mehr Platz").
## EINE Tabelle für alles, was im Camp steht: Lagerfeuer-Platz in der Mitte, vier Hauptstraßen zu vier Toren, zwei Quergassen,
## vier Viertel (Handwerk Südost, Handel Südwest, Wohnen Nordwest, Spaß Nordost), dazu Helfer-Hof (Südstraße) und Abenteuer (Nordstraße).
## Update 147 (Adrian: "alles durcheinander", "nicht so viele kleine Stationen"): alles steht rechtwinklig in geraden Reihen an der
## Ost-/Weststraße und an zwei Quergassen; kleine Stationen teilen sich große Hallen (HALLEN, hallen.gd).
## - Module mit festem Platz: const LP := preload("res://lagerplan.gd"), dann LP.PLAN.<Name>.
## - Module mit Platzsuche: main.lager_platz(node, PLATZ) (Knoten-Name = Name im Plan). Kennt der Plan den Namen nicht, läuft die alte Suche.
## - Neue Gebäude über main.lager_suche / funktionen.platz bekommen zuerst einen freien Bauplatz aus FREI.
## Vorderseite ist immer lokal -Z. Winkel in Grad. Breite/Tiefe = Grundfläche samt Ausbau-Deko.

const MITTE := Vector3(0, 0, 270)
const PLATZ_R := 13.0     # Pflasterplatz ums Lagerfeuer
const STR_B := 6.0        # Hauptstraßen
const GASSE_Z := 30.0     # Update 147: zwei gerade Gassen quer durchs Camp (nördlich und südlich der Mitte)
const GASSE_B := 5.0
const TOR_R := 70.0       # Außentore; gleich main.ZR[0]
const RUND_R := 74.0      # Rundweg außen ums Camp, verbindet die Tore mit den Trampelpfaden
const RUND_B := 4.0
const AUSSEN_R := 80.0    # so weit laufen die Straßen vor dem Tor weiter
const VERSION := 4        # prog.lager_v: Spielstände mit altem Camp werden einmal umgebaut (Update 159: alles näher zusammen)

const VIERTEL := {
	"handwerk": ["HANDWERK", Color(0.95, 0.6, 0.25), 45.0],
	"handel": ["HANDEL", Color(0.35, 0.62, 0.95), 135.0],
	"wohnen": ["WOHNEN", Color(0.92, 0.42, 0.35), -135.0],
	"spass": ["SPASS & FEIERABEND", Color(0.7, 0.48, 0.92), -45.0],
	"helfer": ["HELFERHOF", Color(0.45, 0.85, 0.42), 90.0],
	"abenteuer": ["ABENTEUER", Color(0.3, 0.8, 0.7), -90.0],
	"mitte": ["LAGERFEUERPLATZ", Color(0.95, 0.85, 0.55), 0.0],
}

## Name: [x, z, Drehung, Breite, Tiefe, Schild, Viertel]
const PLAN := {
	# Lagerfeuer-Platz
	"RitzTafel": [9.81, 278.61, 48.7, 4.0, 1.2, "Ritztafel", "mitte"],
	"Schaukasten": [5.17, 281.98, 23.4, 1.9, 1.0, "Falterkasten", "mitte"],
	"TippsPult": [-3.76, 258.45, -162.0, 1.5, 2.4, "Tipps", "mitte"],
	"Aufgaben": [-6.74, 259.47, -147.4, 3.0, 2.4, "Aufgaben", "mitte"],
	"RundenChor": [-7.6, 285.0, -90.0, 4.9, 1.8, "Chor", "mitte"],
	"TeamBrett": [-6.64, 280.88, -31.4, 3.9, 1.0, "Teambrett", "mitte"],
	"Kartentisch": [-8.86, 262.67, -129.6, 2.9, 2.9, "Karte", "mitte"],
	"Lesepult": [3.36, 282.30, 16.0, 1.0, 1.0, "Tagebuch", "mitte"],
	"Post": [5.60, 258.82, 153.4, 2.0, 1.5, "Post", "mitte"],
	"Kreidetafel": [-3.80, 281.86, -17.8, 1.6, 1.1, "Feierabend", "mitte"],
	"Erinnerungstruhe": [3.30, 280.30, 17.8, 1.4, 1.0, "Truhe", "mitte"],
	"Radio": [10.8, 274.2, 69.0, 2.2, 2.2, "Radio", "mitte"],
	"Ente": [5.0, 276.5, 38.0, 1.5, 1.5, "Ente", "mitte"],
	"Karaoke": [3.33, 268.39, 115.8, 1.7, 1.7, "Karaoke", "mitte"],  # Update 169: spassort.gd, stehen erst nach und nach
	"GeheimKasten": [4.7, 256.1, 90.0, 1.4, 1.4, "Geheime Aufträge", "spass"],
	"Bowling": [60.9, 256.8, 180.0, 6.4, 17.4, "Bowling", "spass"],
	"TeamTag": [-6.3, 230.4, -90.0, 11.0, 4.0, "Blau gegen Rot", "abenteuer"],
	"Klangwerkstatt": [5.3, 245.35, 90.0, 3.2, 2.2, "Klangwerkstatt", "spass"],  # Update 170: aus Holz wird Musik
	"Bandwagen": [4.0, 291.9, 90.0, 6.6, 1.9, "Bandwagen", "handel"],
	"Tauziehen": [35.1, 224.1, 180.0, 5.0, 2.4, "Tauziehen", "spass"],
	"KuerbisPlatz": [21.0, 212.0, 180.0, 14.0, 9.6, "Kürbisfußball", "spass"],
	"BlattLaube": [-17.0, 220.0, -90.0, 5.2, 5.2, "Blattlaube", "abenteuer"],  # megawelt186: Riesenblätter vom Mega-Baum
	"FotoTor": [11.0, 205.4, 180.0, 4.8, 1.3, "Bild der Woche", "mitte"],  # Update 168
	# Handwerk
	"schmiede": [19.9, 278.8, 0.0, 11.8, 7.2, "Schmiede", "handwerk"],
	"WerkzeugWand": [34.8, 293.7, 180.0, 3.0, 1.0, "Werkzeugwand", "handwerk"],
	"werkbank": [53.2, 293.0, 180.0, 7.0, 2.4, "Werkbank", "handwerk"],
	"SaegeBank": [43.1, 293.0, 180.0, 3.2, 2.4, "Kettensägenbank", "handwerk"],
	"truhe": [42.4, 277.7, 0.0, 4.4, 2.4, "Holzlager", "handwerk"],
	"RohstoffRegal": [36.5, 277.3, 0.0, 4.7, 1.5, "Rohstoffe", "handwerk"],
	"ErzBank": [38.9, 293.2, 180.0, 2.8, 2.0, "Erzbank", "handwerk"],
	"AxtStaender": [47.2, 293.6, 180.0, 2.6, 1.2, "Axtständer", "handwerk"],
	"schreinerei": [50.1, 277.8, 0.0, 6.8, 5.2, "Schreinerei", "handwerk"],
	"muehle": [18.1, 289.3, 180.0, 26.2, 12.4, "Sägemühle", "handwerk"],
	"Windrad": [62.6, 277.0, 0.0, 1.8, 1.8, "Windrad", "handwerk"],
	"garage": [16.4, 309.4, 0.0, 11.8, 9.8, "Garage", "handwerk"],
	"erfinder": [27.6, 308.1, 0.0, 8.4, 7.2, "Baumeister", "handwerk"],
	"Koehlerplatz": [37.5, 307.7, 0.0, 9.2, 6.4, "Köhlerei", "handwerk"],
	"Kohlenmeiler": [46.0, 306.5, 0.0, 5.6, 4.0, "Kohlenmeiler", "handwerk"],
	"HolzTurm": [55.9, 276.5, 0.0, 2.6, 2.6, "Holzturm", "handwerk"],
	"Uebungsstamm": [12.2, 280.0, 0.0, 3.5, 1.4, "Übungsstamm", "handwerk"],
	"KarrenStand": [30.4, 277.7, 0.0, 5.2, 2.4, "Schubkarren", "handwerk"],
	# Helfer-Hof
	"huette": [5.8, 307.1, 90.0, 6.2, 2.0, "Helfermarkt", "helfer"],
	"HelferWerkplatz": [6.3, 314.1, 90.0, 4.9, 3.0, "Helferwerkplatz", "helfer"],
	"Baumschule": [-6.5, 317.6, -90.0, 5.2, 3.4, "Baumschule", "helfer"],
	"BerufsTafel": [-5.8, 306.7, -90.0, 5.4, 2.0, "Berufe", "helfer"],
	"ZunftTafel": [-5.8, 312.2, -90.0, 3.2, 1.9, "Zünfte", "helfer"],
	"Vogelscheuche": [-8.8, 304.6, -90.0, 1.8, 1.8, "Vogelscheuche", "helfer"],  # Update 213
	"Schattentheater": [43.0, 196.5, 180.0, 8.6, 12.6, "Schattentheater", "spass"],
	"Fundbuero": [-8.2, 331.2, -90.0, 7.0, 6.4, "Fundbüro", "helfer"],
	# Handel
	"Holzhof": [-18.4, 278.7, 0.0, 8.8, 7.0, "Holzhof", "handel"],
	"rucksack": [-29.0, 278.1, 0.0, 10.2, 5.8, "Rucksackladen", "handel"],
	"auktion": [-45.1, 278.0, 0.0, 5.0, 3.0, "Holzauktion", "handel"],
	"Karawane": [-17.8, 289.8, 180.0, 14.0, 11.5, "Karawanenmarkt", "handel"],
	"Brot": [-55.5, 277.5, 0.0, 3.0, 2.0, "Bertas Brot", "handel"],
	"HolzKurs": [-38.8, 277.5, 0.0, 5.2, 2.0, "Tagesangebot", "handel"],
	"AffenStand": [-50.8, 278.3, 0.0, 4.0, 3.6, "Affenstand", "handel"],
	"Laster": [-27.6, 291.1, 180.0, 3.4, 8.8, "Holzlaster", "handel"],
	"hafen": [-23.1, 308.0, 0.0, 7.0, 7.0, "Luftschiff", "handel"],
	"Waschbach": [-48.8, 293.9, 180.0, 9.6, 3.3, "Waschbach", "handel"],
	# Wohnen
	"Grundstueck0": [-17.0, 249.2, 0.0, 12.0, 9.4, "Haus 1", "wohnen"],
	"MeinBaum0": [-27.5, 247.6, 0.0, 6.8, 6.2, "Mein Baum 1", "wohnen"],
	"Grundstueck1": [-38.0, 249.2, 0.0, 12.0, 9.4, "Haus 2", "wohnen"],
	"MeinBaum1": [-48.5, 247.6, 0.0, 6.8, 6.2, "Mein Baum 2", "wohnen"],
	"Grundstueck2": [-15.2, 230.8, 180.0, 12.0, 9.4, "Haus 3", "wohnen"],
	"MeinBaum2": [-25.7, 232.4, 180.0, 6.8, 6.2, "Mein Baum 3", "wohnen"],
	"Grundstueck3": [-36.2, 230.8, 180.0, 12.0, 9.4, "Haus 4", "wohnen"],
	"MeinBaum3": [-46.7, 232.4, 180.0, 6.8, 6.2, "Mein Baum 4", "wohnen"],
	"Gaertnerei": [-30.5, 260.2, 180.0, 13.2, 9.2, "Gärtnerei", "wohnen"],
	"KapiStall": [-18.4, 260.6, 180.0, 8.8, 8.4, "Kapistall", "wohnen"],
	"Kleiderschrank": [-45.8, 264.2, 180.0, 2.3, 1.2, "Kleiderschrank", "wohnen"],
	"Tierhaus": [-40.7, 262.3, 180.0, 5.0, 5.0, "Tierhaus", "wohnen"],
	"GeschenkeBaum": [-7.0, 252.9, -90.0, 4.4, 4.4, "Geschenkebaum", "wohnen"],
	# Spaß & Feierabend
	"rad": [56.4, 245.5, 0.0, 3.0, 2.0, "Glücksrad", "spass"],
	"Rangtafel": [18.9, 263.6, 180.0, 9.9, 2.3, "Rangliste", "spass"],
	"trophaeen": [29.5, 263.5, 180.0, 9.0, 2.6, "Trophäen", "spass"],
	"SkulpturenPark": [22.4, 231.5, 180.0, 13.8, 8.0, "Skulpturenpark", "spass"],
	"WochenWettbewerb": [40.7, 263.0, 180.0, 11.2, 3.6, "Wettbewerb", "spass"],
	"teich": [35.1, 230.8, 180.0, 9.4, 9.4, "Angelteich", "spass"],
	"Halle": [31.3, 251.5, 0.0, 17.6, 14.0, "Glückshalle", "spass"],
	"Taverne": [16.2, 253.0, 0.0, 10.4, 17.0, "Taverne", "spass"],
	"FotoWand": [11.8, 233.8, 180.0, 5.2, 3.4, "Fotowand", "spass"],
	"Museum": [47.5, 250.6, 0.0, 12.6, 12.2, "Museum", "spass"],
	# Abenteuer
	"portal": [6.0, 232.7, 90.0, 5.2, 2.4, "Teleporter", "abenteuer"],
	"altar": [9.5, 224.4, 90.0, 9.0, 9.4, "Steinaltar", "abenteuer"],
	"Abschiedstafel": [5.3, 216.9, 90.0, 3.6, 1.0, "Abschiedstafel", "abenteuer"],
	"ExpeditionsTor": [0.0, 201.4, -180.0, 9.4, 11.8, "Erkundungstor", "abenteuer"],
	"Waechter": [-32.0, 184.0, -180.0, 12.0, 9.0, "Nebeltor", "abenteuer"],
	"Sternwarte": [-17.5, 184.0, -90.0, 4.0, 4.0, "Sternwarte", "abenteuer"],
	"Denkmal": [-9.0, 190.0, -90.0, 4.0, 4.0, "Denkmal", "abenteuer"],
	"AussichtsTurm": [23.0, 182.0, 90.0, 17.6, 13.2, "Aussichtsturm", "abenteuer"],
	# Update 134: Natur und Spaß
	"NaturEcke": [-53.6, 263.0, 180.0, 10.2, 3.6, "Naturecke", "wohnen"],
	"DuellPlatz": [7.4, 250.6, 90.0, 7.2, 5.2, "Holzfällerduell", "spass"],
	"Flohmarkt": [-7.1, 291.6, -90.0, 6.3, 4.6, "Affenflohmarkt", "handel"],
	"RuheBank": [41.6, 228.2, 90.0, 3.6, 1.8, "Ruhebank", "spass"],  # Update 168
	"WetterWette": [43.6, 233.8, 180.0, 5.4, 3.4, "Wetterwette", "spass"],
	"Wunschbrunnen": [-6.9, 247.6, -90.0, 3.4, 4.2, "Wunschbrunnen", "spass"],
	"MessTafel": [59.6, 276.2, 0.0, 2.6, 2.1, "Messtafel", "handwerk"],
	# neue Orte (ort7.gd), stehen erst ab ihrer Zone
	"Ruhmeshalle": [52.0, 261.9, 180.0, 9.2, 5.9, "Ruhmeshalle", "spass"],
	"Papiermuehle": [7.3, 322.9, 90.0, 8.7, 5.0, "Papiermühle", "handwerk"],
	"Wetterstation": [-6.3, 211.6, -90.0, 6.9, 3.0, "Wetterstation", "abenteuer"],
	"AbreissKalender": [-31.5, 284.2, -90.0, 2.6, 1.6, "Kalender", "handel"],  # Runde 217: ab dem ersten verrückten Tag (tagwahl.gd)
	"SchlafBaum": [-38.6, 286.0, -90.0, 5.7, 5.7, "Schlafbaum", "handel"],  # Runde 217: Hängematten für vier (schlafplatz.gd)
	"Zeitung": [-33.2, 293.4, 180.0, 5.6, 4.3, "Zeitung", "handel"],
	"Badehaus": [-40.0, 293.1, 180.0, 5.8, 4.8, "Badehaus", "handel"],
	"Harzkueche": [-6.9, 324.5, -90.0, 5.4, 4.2, "Harzküche", "handwerk"],
	"WunderGarten": [-14.5, 308.0, 0.0, 8.0, 7.0, "Wundergarten", "handel"],
	"Leuchtturm": [-30.0, 307.2, 0.0, 4.6, 5.5, "Leuchtturm", "handel"],
	# Update 159: neue Orte
	"FreundeHuetten": [-41.4, 307.5, 0.0, 16.0, 6.0, "Hütten für Freunde", "wohnen"],
	"OpasGarten": [-8.0, 220.7, -90.0, 8.0, 6.0, "Opas Garten", "abenteuer"],
	"GastHuette": [7.3, 331.2, 90.0, 5.0, 6.0, "Gästehütte", "wohnen"],
	"ZettelBrett": [-9.38, 278.64, -47.3, 2.6, 1.2, "Schwarzes Brett", "mitte"],
	"BilderWand": [-11.61, 275.40, -65.0, 4.7, 1.1, "Unsere Gesichter", "mitte"],
	"GastPlatz": [-4.8, 271.5, -73.0, 1.6, 1.4, "Platz für den Gast", "mitte"],
	"VorherHeute": [7.28, 280.89, 33.8, 2.4, 1.0, "Vorher und heute", "mitte"],
	"SuchPfahl": [3.67, 258.26, 162.7, 1.2, 1.2, "Wo ist was?", "mitte"],
	"Farbtoepfe": [7.88, 260.29, 140.9, 2.6, 1.2, "Campfarben", "mitte"],
	# Update 170
	"Tierweide": [-62.7, 256.0, 180.0, 10.4, 9.0, "Tierweide", "wohnen"],
	"TierKarre": [-67.4, 263.0, 90.0, 1.4, 3.6, "Struppis Karre", "wohnen"],  # Update 181
	"Bienenwiese": [-64.2, 281.0, -90.0, 9.0, 6.4, "Bienenwiese", "handel"],
	"Riesenkunst": [52.4, 233.2, 180.0, 11.0, 6.4, "Riesenskulpturen", "spass"],
	"KleinerLaden": [-57.7, 292.9, 180.0, 6.0, 5.0, "Kleiner Laden", "handel"],
	"Festwiese": [-20.5, 321.8, -90.0, 14.0, 16.0, "Festwiese", "spass"],
	"KasiTafel": [-8.55, 244.1, 0.0, 4.4, 2.6, "Kasimirs Tafel", "spass"],  # Update 179
	"Rivale": [10.4, 214.6, 90.0, 3.0, 3.0, "Kasimir von Span", "spass"],
	"Biber": [31.0, 322.5, 90.0, 13.0, 16.0, "Bibersee", "spass"],
	"FischRegal": [18.0, 318.5, 180.0, 5.4, 1.8, "Fischregal", "spass"],
	"RathausBaum": [-20.0, 208.0, -90.0, 9.0, 9.0, "Rathaus", "spass"],
	"Zuchtgarten": [-54.6, 306.8, 0.0, 7.8, 6.4, "Zuchtgarten", "handel"],
	# vv-mitte: große Wünsche nur zum Spaß
	# Update 216
	"AffenWurf": [-47.0, 316.0, 0.0, 7.0, 4.2, "Affenweitwurf", "spass"],
	"WackelTurm": [50.0, 224.5, 0.0, 4.6, 4.6, "Wackelturm", "spass"],
	"SchneckenRennen": [48.0, 312.0, 180.0, 8.4, 5.0, "Schneckenrennen", "spass"],
	"TukanPost": [-4.0, 244.0, -90.0, 2.0, 1.2, "Tukanpost", "spass"],
	"FotoRaetsel": [9.0, 244.0, 0.0, 2.0, 1.2, "Fotorätsel", "spass"],
	"ErfinderBuehne": [-56.0, 247.1, 0.0, 6.0, 5.0, "Erfinderbühne", "wohnen"],  # Runde 215
	"EichelHaus": [-12.5, 262.0, -90.0, 2.0, 2.0, "Pumpels Eichel", "wohnen"],  # Runde 215: erst nach dem Nussfest
	"Eisdiele": [61.0, 244.0, 0.0, 2.8, 2.0, "Eisdiele", "spass"],  # Runde 215
	"Traubogen": [-49.0, 225.0, 90.0, 6.0, 4.8, "Traubogen", "wohnen"],  # Runde 215
	"Detektei": [-30.0, 210.0, 0.0, 6.0, 4.8, "Detektei", "wohnen"],  # Runde 215
	"RonnysBude": [-62.0, 264.0, 180.0, 6.4, 4.2, "Ronnys Bude", "wohnen"],  # Runde 217
	"KapiKarren": [-12.0, 258.0, 180.0, 1.8, 3.8, "Kapikarren", "wohnen"],
	"KapiWippe": [17.0, 328.5, 90.0, 13.0, 10.0, "Kapiwippe", "spass"],
	"Karussell": [-26.0, 219.0, -90.0, 11.0, 11.0, "Tierkarussell", "spass"],
	"ErinnerungsEcke": [5.6, 211.0, 90.0, 5.6, 1.9, "Globus und Opas Fotos", "abenteuer"],  # Update 196: am Weg zur Expedition
	"EntdeckerWand": [-61.5, 274.5, 0.0, 6.4, 1.5, "Entdeckerwand", "handel"],  # Runde 196
	"Klausi": [-2.9, 274.9, -31.0, 3.8, 1.6, "Klausi", "mitte"],
	"RiesenElefant": [63.0, 286.0, 0.0, 7.4, 8.0, "Riesenelefant", "spass"],
	# Update 199: Gebäude für die späten Zonen (spaetbau.gd)
	"Kugelbahn": [32.5, 212.8, 0.0, 7.2, 7.6, "Kugelbahn", "spass"],
	"WolkenMaschine": [61.5, 294.0, 180.0, 6.2, 5.6, "Wolkenmaschine", "handwerk"],
	"Nussknacker": [-63.5, 246.0, 0.0, 5.6, 5.4, "Nussknacker", "wohnen"],
	"SeifenWanne": [-55.0, 233.0, 180.0, 7.4, 7.4, "Seifenwanne", "wohnen"],
	"SpiegelHaus": [-21.5, 334.0, 180.0, 10.4, 4.6, "Spiegelhaus", "handel"],
	"MiniCamp": [-36.0, 325.2, 180.0, 7.6, 7.6, "Camp im Kleinen", "handel"],
	"Spieluhr": [43.0, 220.0, 0.0, 7.4, 8.0, "Riesenspieluhr", "spass"],
	"Ableger": [0.0, 262.4, -180.0, 3.4, 3.4, "Ableger vom Mega-Baum", "mitte"],
}
## Update 194: die Tafeln am Lagerfeuer stehen in vier Gruppen, jede mit Namensschild und Wimpeln (campmitte.gd, art/tafeln.py).
## Modell: [Name, Winkel, Höhe und Abstand vom Schild, was dort steht]. Winkel und Abstand wie in art/tafeln.py,
## zuletzt die Pfosten an den Enden der Wimpel [Abstand, Winkel]
const GRUPPEN := {
	"TafelTeam": ["Teamwand", 129.6, 4.45, 13.62, ["BilderWand", "ZettelBrett", "TeamBrett", "Kreidetafel"], [[13.1, 102.9], [12.75, 167.4]]],
	"TafelAufgaben": ["Aufgabenwand", -132.3, 4.15, 13.3, ["Aufgaben", "TippsPult", "Kartentisch"], [[12.9, -103.2], [12.6, -154.0]]],
	"TafelErinnerung": ["Erinnerungsecke", 61.7, 3.95, 13.72, ["RitzTafel", "VorherHeute", "Schaukasten", "Lesepult", "Erinnerungstruhe"], [[13.4, 77.9], [13.3, 31.0]]],
	"TafelPost": ["Postecke", -58.4, 3.5, 12.95, ["Post", "SuchPfahl", "Farbtoepfe"], [[12.95, -68.2], [12.7, -43.2]]],
}


## Wo die Pfosten der Tafel-Gruppen im Boden stecken (Laternen und Tafeln halten Abstand)
static func gruppen_pfosten(nur := "") -> Array:
	var out := []
	for k in GRUPPEN:
		if nur != "" and k != nur:
			continue
		var g: Array = GRUPPEN[k]
		for p in [[g[3], g[1]]] + g[5]:
			out.append(MITTE + Vector3.RIGHT.rotated(Vector3.DOWN, deg_to_rad(p[1])) * float(p[0]))
	return out


## Große Hallen (hallen.gd): die Stationen darin stehen in PLAN, jede hat ihre eigene Bucht. [x, z, Drehung, Breite, Tiefe, Schild, Viertel]
const HALLEN := {
	"Werkstatthalle": [45.0, 292.3, 180.0, 25.4, 6.4, "WERKSTATT", "handwerk"],
	"Lagerhalle": [36.2, 278.2, 0.0, 18.7, 6.0, "HOLZLAGER", "handwerk"],
	"Markthalle": [-46.6, 278.4, 0.0, 22.8, 6.4, "MARKTHALLE", "handel"],
}
## Update 179: feste Bauplätze für Sachen aus Brettern (bretter.gd): [x, z, Drehung, Breite, Tiefe]. Kein Gebäude, darum nicht in PLAN.
const BAU := {
	"BauHochsitz": [21.5, 221.8, -90.0, 3.0, 5.0],
	"BauGasseNord": [60.0, 234.5, 180.0, 3.2, 1.9],
	"BauSuedOst": [5.7, 337.0, 90.0, 3.2, 1.9],
	"BauSuedWest": [-5.7, 337.0, -90.0, 3.2, 1.9],
	"BauOst": [66.0, 276.6, 0.0, 3.2, 1.9],
	"AxtMalplatz": [60.8, 304.6, 0.0, 2.6, 2.4, "Axtmalplatz", "handwerk"],  # Runde 217
	"BauGasse": [53.5, 304.6, 0.0, 3.2, 1.9],
}
## Runde 215: acht runde Steinplätze für eigene Sachen (schmuckplatz.gd), gut zu sehen vom Weg aus: [x, z, Drehung, Breite, Tiefe]
const SCHMUCK := {
	"SchmuckFeuerNord": [-8.0, 257.0, -90.0, 2.7, 2.5],
	"SchmuckNordtor": [6.4, 204.4, 0.0, 2.7, 2.5],
	"SchmuckSued": [-14.0, 337.0, -101.0, 2.7, 2.5],
	"SchmuckSpass": [38.4, 214.0, -22.0, 2.7, 2.5],
	"SchmuckWohnen": [-61.0, 235.5, -150.0, 2.7, 2.5],
	"SchmuckHandwerk": [57.2, 304.6, 24.0, 2.7, 2.5],
	"SchmuckHandel": [-60.5, 304.5, -24.0, 2.7, 2.5],
	"SchmuckOsttor": [66.5, 265.0, 150.0, 2.7, 2.5],
}
## freie Bauplätze für neue Gebäude: [x, z, Drehung, Breite, Tiefe]
const FREI := [
	[-36.0, 216.0, -90.0, 6.0, 5.0],
]
## Holzschild je Gebäude: [x, z, Drehung], aus demselben Werkzeug (frei von Gebäuden und Straßen)
const SCHILDER := {
	"garage": [20.9, 303.8, 0.0],
	"Denkmal": [-5.7, 192.4, -90.0],
	"schreinerei": [54.1, 274.2, 0.0],
	"HelferWerkplatz": [3.9, 311.3, 90.0],
	"Baumschule": [-3.9, 319.0, -90.0],
	"Karawane": [-20.6, 296.3, 180.0],
	"Laster": [-30.9, 296.4, 180.0],
	"hafen": [-19.2, 303.6, 0.0],
	"Waschbach": [-52.4, 296.4, 180.0],
	"Kleiderschrank": [-47.3, 265.7, 180.0],
	"Tierhaus": [-43.6, 265.7, 180.0],
	"GeschenkeBaum": [-3.9, 250.3, -90.0],
	"rad": [58.3, 243.6, 0.0],
	"teich": [30.0, 236.4, 180.0],
	"portal": [3.9, 229.7, 90.0],
	"altar": [3.9, 219.5, 90.0],
	"Waechter": [-38.4, 189.8, -180.0],
	"Sternwarte": [-14.2, 186.4, -90.0],
	"NaturEcke": [-59.1, 265.7, 180.0],
}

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


## "Viertel HANDWERK, in der Halle WERKSTATT." Für das Tipps-Buch: kein Ort mehr von Hand getippt, der nach einem Umbau nicht stimmt
static func wo(name: String) -> String:
	var e: Array = PLAN[name]
	if e[6] == "mitte":
		if gruppe(name) != "":
			return TranslationServer.translate("Auf dem Platz am Lagerfeuer: %s.") % TranslationServer.translate(gruppe(name))
		return TranslationServer.translate("Auf dem Platz am Lagerfeuer.")
	var viertel: String = TranslationServer.translate(VIERTEL[e[6]][0])
	for h in HALLEN:
		if _drin(HALLEN[h], ort(name), 0.0):
			return TranslationServer.translate("Viertel %s, in der Halle %s.") % [viertel, TranslationServer.translate(HALLEN[h][5])]
	var nah := ""
	for n in PLAN:  # der nächste große Nachbar im selben Viertel
		if n != name and PLAN[n][6] == e[6] and PLAN[n][3] * PLAN[n][4] >= FREI_AB and (nah == "" or ort(n).distance_to(ort(name)) < ort(nah).distance_to(ort(name))):
			nah = n
	return TranslationServer.translate("Viertel %s, gleich neben: %s.") % [viertel, TranslationServer.translate(PLAN[nah][5])]


## Zu welcher Tafel-Gruppe gehört der Ort? ("" = zu keiner)
static func gruppe(name: String) -> String:
	for g in GRUPPEN.values():
		if name in g[4]:
			return g[0]
	return ""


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
	elif BAU.has(nm):
		e = BAU[nm]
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
	if ausser == "":
		for k in HALLEN:
			if _drin(HALLEN[k], p, rand):
				return k
	for k in BAU:
		if k != ausser and _drin(BAU[k], p, rand):
			return k
	for k in SCHMUCK:
		if k != ausser and _drin(SCHMUCK[k], p, rand):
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
	return absf(r - RUND_R) < RUND_B * 0.5 + rand or (r < RUND_R and absf(absf(z) - GASSE_Z) < GASSE_B * 0.5 + rand)


## Freie Wiese im Camp: weder Straße noch Grundfläche noch der Weg vor einer Tür
func gruen(p: Vector3) -> bool:
	return not auf_strasse(p, 0.6) and flaeche(p, "", 1.2) == "" and flaeche_frei(p) < 0 and not deko_nah(p, 0.4)


func deko_nah(p: Vector3, r: float) -> bool:
	for d in deko:
		if Vector2(p.x - d[0].x, p.z - d[0].z).length() < float(d[1]) + r:
			return true
	return kreis_nah(p, 2.0 + r)


## Abgabe-Kreise (kreise.gd) vor ihren Orten bleiben frei: kein Gras, keine Laterne auf der Schrift
static func kreis_nah(p: Vector3, r: float) -> bool:
	for m in kreis_mitten():
		if m.distance_to(Vector2(p.x, p.z)) < r:
			return true
	return false


static func kreis_mitten() -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in ["muehle", "Holzhof", "truhe", "auktion", "hafen"]:
		var tief := float(PLAN[k][4]) * 0.5 + 2.2 + (1.3 if k in ["truhe", "auktion"] else 0.0)
		var m := ort(k) + Basis(Vector3.UP, dreh(k)) * Vector3(0, 0, -tief)
		out.append(Vector2(m.x, m.z))
	return out


## Steht p vor einem Ort, also zwischen ihm und dem, der von der Straße draufschaut? Dort verdeckt eine Laterne Tür, Tafel oder Schild.
static func davor(p: Vector3) -> bool:
	for e in PLAN.values() + BAU.values() + SCHMUCK.values():
		var l := Vector2(p.x - float(e[0]), p.z - float(e[1])).rotated(deg_to_rad(float(e[2])))
		var vorn := -float(e[4]) * 0.5 - l.y
		if absf(l.x) < float(e[3]) * 0.5 + 0.3 and vorn > -0.3 and vorn < maxf(5.0, tuerweg(e)):
			return true
	return false


## Vor einem freien Bauplatz? Dort steht später ein Gebäude, es soll keine Laterne vor der Nase haben
static func vor_freiem(p: Vector3) -> bool:
	for e in FREI:
		var l := Vector2(p.x - float(e[0]), p.z - float(e[1])).rotated(deg_to_rad(float(e[2])))
		var vorn := -float(e[4]) * 0.5 - l.y
		if absf(l.x) < float(e[3]) * 0.5 + 0.3 and vorn > -0.3 and vorn < 5.0:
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
	return false


## Fußweg vom Südtor zu einem Ort im Camp, immer auf der Straße: Südstraße, dann die Gasse oder Ost-/Weststraße, die am nächsten liegt
static func strassenweg(ziel: Vector3) -> Array:
	var x := ziel.x - MITTE.x
	var z := ziel.z - MITTE.z
	var out := [MITTE + Vector3(0, 0, TOR_R - 2.0)]
	if absf(x) < 11.0 and z > PLATZ_R:  # liegt an der Südstraße
		out.append(MITTE + Vector3(0, 0, z))
		return out
	var quer := 0.0
	for g in [GASSE_Z, -GASSE_Z]:
		if absf(z - g) < absf(z - quer):
			quer = g
	var seite := 1.0 if x >= 0.0 else -1.0
	if quer <= 0.0:  # am Lagerfeuer vorbei, vor den Tafel-Gruppen entlang (Osten: zwischen Ritz-Tafel und Radio hindurch)
		out.append(MITTE + Vector3(0, 0, PLATZ_R))
		for q in ([Vector3(1.6, 0, 9.6), Vector3(7.7, 0, 6.7), Vector3(11.8, 0, 6.0), Vector3(13.4, 0, 4.5)] if seite > 0.0 else [Vector3(-3.4, 0, 8.8), Vector3(-7.4, 0, 5.6)]):
			out.append(MITTE + q)
		out.append(MITTE + Vector3(seite * PLATZ_R, 0, 0))
	if quer < 0.0:
		for q in ([Vector3(9.8, 0, -6.3), Vector3(3.5, 0, -9.8)] if seite > 0.0 else [Vector3(-7.4, 0, -5.6), Vector3(-3.4, 0, -8.8)]):
			out.append(MITTE + q)
		out.append(MITTE + Vector3(0, 0, -PLATZ_R))
	if quer != 0.0:
		out.append(MITTE + Vector3(0, 0, quer))
	out.append(MITTE + Vector3(x, 0, quer))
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
	for z in [-GASSE_Z, GASSE_Z]:
		var x := sqrt(RUND_R * RUND_R - GASSE_Z * GASSE_Z)
		out.append([MITTE + Vector3(-x, 0, z), MITTE + Vector3(0, 0, z), GASSE_B])
		out.append([MITTE + Vector3(0, 0, z), MITTE + Vector3(x, 0, z), GASSE_B])
	var alt := Vector3.INF
	for k in 49:
		var a := k * TAU / 48.0
		var p: Vector3 = MITTE + Vector3(cos(a), 0, sin(a)) * RUND_R
		if alt != Vector3.INF:
			out.append([alt, p, RUND_B])
		alt = p
	return out


## Boden-Maske für den GROUND_SHADER, zwei Pixel je Meter: R = Straße, G = Hausboden und Türweg (beide als weiches Abstandsfeld:
## 0.5 = Kante, +-RAMPE Meter), B = Belag (Viertel), A = festgetretenes Gras rund ums Haus.
const MASKE_M := 168.0
const MASKE_N := 336
const RAMPE := 1.6
const TUERWEG_B := 1.1     # halbe Breite des Trampelwegs von der Haustür zur Straße
const TUERWEG_MAX := 11.0
## static var statt const, was Hintergrund-Aufgaben lesen: feste Listen sind in Godot 4.4 nicht fadensicher (falsche Werte, Absturz)
static var BELAG := {"handwerk": 0.9, "helfer": 0.5, "handel": 0.5, "wohnen": 0.1, "spass": 0.1, "abenteuer": 0.1}  # 0.9 Sägespäne, 0.5 Kies, 0.1 Erde


## Abstand zur nächsten Straßenkante in Metern, innen negativ
static func strasse_abst(p: Vector3) -> float:
	var x := p.x - MITTE.x
	var z := p.z - MITTE.z
	var r := Vector2(x, z).length()
	var d := r - PLATZ_R
	d = minf(d, maxf(minf(absf(x), absf(z)) - STR_B * 0.5, r - AUSSEN_R))
	d = minf(d, absf(r - RUND_R) - RUND_B * 0.5)
	return minf(d, maxf(absf(absf(z) - GASSE_Z) - GASSE_B * 0.5, r - RUND_R))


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
	return ImageTexture.create_from_image(maske_bild([]))


## ohne: Plätze, die es noch nicht gibt (dort bleibt Wiese, baustellen.gd)
## plan: im Hintergrund eine Kopie mitgeben, feste Listen sind in Godot 4.4 nicht fadensicher (Absturz)
static func maske_bild(ohne: Array, plan: Dictionary = PLAN) -> Image:
	var img := Image.create(MASKE_N, MASKE_N, false, Image.FORMAT_RGBA8)
	var s := MASKE_N / MASKE_M
	for px in MASKE_N:
		for pz in MASKE_N:
			var w := MITTE + Vector3((px + 0.5) / s - MASKE_M * 0.5, 0, (pz + 0.5) / s - MASKE_M * 0.5)
			img.set_pixel(px, pz, Color(clampf(0.5 - strasse_abst(w) / (2.0 * RAMPE), 0.0, 1.0), 0, 0.1, 0))
	for k in plan:
		var e: Array = plan[k]
		if e[6] == "mitte" or k in ohne or k == "GastHuette":  # steht auf der Wiese, ohne festgetretene Erde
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
	return img


# ---------------------------------------------------------------- Laufen: Affen und Störenfriede gehen um Wände herum

const FUEHLER := 1.3
const UM_WINKEL := [0.0, 0.6, 1.2, 1.85, 2.5]
const UM_MAX := 5.0       # so lange (s) sucht einer den Weg außen herum, dann nimmt er ein anderes Ziel


## Ein Schritt Richtung ziel. Steht dort etwas Festes (Haus, Zaun, Stamm), geht es an der Wand entlang.
## d merkt sich die Seite ("um": 1/-1/0), wie lange schon ("um_t") und ob es keinen Weg gibt ("fest").
## Kosten: drei Strahlen je Schritt, solange der Weg frei ist, kein Suchen über alle Gebäude.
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


## Gemeinsame Regel für alles, was im Camp und im Wald umherläuft (Update 222). Weit weg von allen Spielern geht es einfach geradeaus
## (dort sieht es keiner, und Kollisionen von Bäumen gibt es nur in Spielernähe).
## muss: das Ziel liegt an oder in etwas Festem (Baum, Trichter, Haus) und er muss wirklich ankommen. Findet er keinen Weg, geht er kurz hindurch.
## Sonst: d.fest = true, bitte umdrehen und ein anderes Ziel nehmen.
func geh(d: Dictionary, von: Vector3, ziel: Vector3, weit: float, dt: float, muss := false) -> Vector3:
	d["nah_t"] = float(d.get("nah_t", 0.0)) - dt
	if float(d.nah_t) <= 0.0:
		d["nah_t"] = 1.0
		d["nah"] = main.players_node.get_children().any(func(pl): return main._flat(pl.global_position).distance_to(main._flat(von)) < 100.0)
	d["durch_t"] = maxf(0.0, float(d.get("durch_t", 0.0)) - dt)
	d["fest"] = false
	if muss and float(d.durch_t) > 0.0 and ziel.distance_to(d.get("durch_z", ziel)) > 3.0:   # schon wieder woandershin unterwegs
		d["durch_t"] = 0.0
	if not d.nah or muss and float(d.durch_t) > 0.0:
		return von + (ziel - von).limit_length(weit)
	if main.wegnetz.gilt(von, ziel):
		return _netz(d, von, ziel, weit, dt, muss)
	if muss and von.distance_to(ziel) < 2.0 and _steckt(ziel):
		return von + (ziel - von).limit_length(weit)
	var p := schritt(d, von, ziel, weit, dt)
	if muss and d.fest:
		d["durch_t"] = 2.5
	return p


## Im Lager: geradeaus, solange nichts im Weg steht, sonst einmal wegnetz.gd fragen und den Punkten folgen.
## d.netz = {weg, zelle: Ziel beim Fragen, alt: Sekunden seit dem Fragen, sicht: bis zum nächsten Nachsehen}
func _netz(d: Dictionary, von: Vector3, ziel: Vector3, weit: float, dt: float, muss: bool) -> Vector3:
	var o: Vector3 = main._flat(von)
	var z: Vector3 = main._flat(ziel)
	var l := o.distance_to(z)
	if l < 0.05:
		return von
	var n: Dictionary = d.get_or_add("netz", {"weg": [], "zelle": Vector2i.ZERO, "alt": 9.0, "sicht": 0.0})
	n.alt += dt
	n.sicht -= dt
	if n.has("auftrag") and n.auftrag.fertig:
		if not _annehmen(d, n, o, ziel, muss):
			return von
	if n.weg.is_empty():
		if not _wand(o, (z - o) / l, minf(FUEHLER, l)):
			return von + (z - o).limit_length(weit)
		return _fragen(d, n, von, ziel, weit, dt)
	if n.sicht <= 0.0:
		n.sicht = 0.25
		if frei_bis(o, z):
			n.weg = []
			return von + (z - o).limit_length(weit)
		if n.alt > 0.7 and main.wegnetz.zelle(ziel) != n.zelle:
			_bestelle(n, von, ziel)      # bis der neue Weg da ist, geht es auf dem alten weiter
		var v: Vector3 = n.weg[0] - o
		if n.alt > 0.7 and v.length() > 0.1 and _wand(o, v.normalized(), minf(FUEHLER, v.length())):   # hier steht etwas Neues
			main.wegnetz.neu_bei(o + v.limit_length(0.8))
			n.weg = []
			n.erase("auftrag")           # falls schon einer unterwegs ist: der kennt das Neue noch nicht
			return _fragen(d, n, von, ziel, weit, dt)
	var hin: Vector3 = n.weg[0] - o
	if hin.length() <= weit + 0.02:
		n.weg.pop_front()
		if n.weg.is_empty() and l > weit + 0.05 and not frei_bis(o, z):   # weiter geht es nur hinein
			_hinein(d, ziel, muss)
	return von + hin.limit_length(weit)


## Auf den bestellten Weg warten, so lange tastet er sich an der Wand entlang
func _fragen(d: Dictionary, n: Dictionary, von: Vector3, ziel: Vector3, weit: float, dt: float) -> Vector3:
	_bestelle(n, von, ziel)
	n.auftrag.warte += dt
	if n.auftrag.warte > 3.0:        # kommt im Spiel nicht vor, nur wenn eine Prüfung Minuten in einem einzigen Bild rechnet
		main.wegnetz.sofort()
	var p := schritt(d, von, ziel, weit, dt)
	d["fest"] = false
	return p


func _bestelle(n: Dictionary, von: Vector3, ziel: Vector3) -> void:
	if not n.has("auftrag"):
		n.auftrag = main.wegnetz.bestelle(von, ziel)


## Der bestellte Weg ist da. false: er steht schon so nah, wie es geht
func _annehmen(d: Dictionary, n: Dictionary, o: Vector3, ziel: Vector3, muss: bool) -> bool:
	var a: Dictionary = n.auftrag
	n.erase("auftrag")
	n.weg = a.weg
	n.zelle = main.wegnetz.zelle(a.b)
	n.alt = 0.0
	n.sicht = 0.25
	if n.weg.is_empty() or n.weg.size() < 3 and o.distance_to(n.weg[-1]) < 0.4:
		n.weg = []
		if main._flat(a.b).distance_to(main._flat(ziel)) > 1.0:   # das galt für ein anderes Ziel
			return true
		_hinein(d, ziel, muss)
		return false
	if n.weg.size() > 1 and frei_bis(o, n.weg[1]):   # beim Warten schon weitergegangen: nicht zum Anfang zurück
		n.weg.pop_front()
	return true


## Das Ziel liegt in etwas Festem: wer ankommen muss, geht das letzte Stück gerade hinein, die anderen drehen um
func _hinein(d: Dictionary, ziel: Vector3, muss: bool) -> void:
	if muss:
		d["durch_t"] = 2.5
		d["durch_z"] = ziel
	else:
		d["fest"] = true


func affe(m: Dictionary, weit: float, dt: float) -> Vector3:
	var p := geh(m, m.pos, m.target, weit, dt)
	if m.fest:  # kommt nicht hin: anderes Ziel, Verfolgung aufgeben
		m.timer = 0.0
		if m.state == "chase":
			m.state = "wander"
			m.cd = 6.0
	return p


## Steht zwischen zwei Orten nichts Festes? (für Tiere, die ein gerades Stück am Stück laufen)
func frei_bis(a: Vector3, b: Vector3) -> bool:
	var d: Vector3 = main._flat(b) - main._flat(a)
	return not _wand(a, d.normalized(), d.length())


## Liegt der Ort selbst an oder in etwas Festem? Dann geht es auf den letzten Metern gerade hinein
func _steckt(ort: Vector3) -> bool:
	var o := ort + Vector3(0, 0.6, 0)
	for v in [Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
		var q := PhysicsRayQueryParameters3D.create(o, o + v, 1)
		q.hit_from_inside = true
		var h: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty() and h.collider is StaticBody3D:
			return true
	return false


## Drei Strahlen über eine Tierbreite: sonst streift die Schulter durch den Stamm, oder ein Pfosten steht zwischen den Strahlen
func _wand(von: Vector3, dir: Vector3, weit: float) -> bool:
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var quer := dir.cross(Vector3.UP) * 0.28
	var mitte := von + Vector3(0, 0.6, 0)
	for o in [mitte, mitte + quer, mitte - quer]:
		var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * weit, 1))
		if not h.is_empty() and h.collider is StaticBody3D:
			return true
	return false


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
	p.erase("trampel")  # die braunen Flecken sind weg (Update 179)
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
		if main.pieces[id].has("ding"):  # aus dem Rucksack aufgestellt: der Wert kommt als Geld zurück
			main.money += main.item_value(main.pieces[id].ding)
		else:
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
	main.notify_local("Das Camp ist umgeräumt! Alles steht jetzt näher am Lagerfeuer.%s" % (" %d Bauteile standen im Weg: Holz und Geld sind zurück." % n if n > 0 else ""))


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
	var alt := {"stations": {"rad": [-9, 256, 0.0]}, "prog": {"fk_platz": {"Museum": [1, 2, 0.0, 113]}}}
	if not umbau(alt) or alt.has("stations") or alt.prog.has("fk_platz"):
		f.append("umbau %s" % str(alt))
	if umbau({"stations": {}, "prog": {"lager_v": float(VERSION)}}) or umbau({}):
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
