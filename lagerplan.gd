extends RefCounted
## Runde 224 Lagerplan (Adrian: Karte B, "ganz neu, große Mitte"). EINE Tabelle für alles, was im Dorf steht: in der Mitte der große
## Platz mit dem Lagerfeuer, darum der Ringweg und außen der Rundweg, dazu vier Hauptstraßen zu vier Toren.
## Was man ständig braucht, steht am Platz, die Werkstatt gleich dahinter. Danach kommen die Viertel: Handwerk im Südosten, Läden im
## Südwesten, Ruhe im Westen, Wohnen im Nordwesten, Abenteuer im Norden, Spaß im Nordosten, die Spielwiese im Süden.
## Jedes Haus schaut auf seine Straße. Kleine Stationen teilen sich große Hallen (HALLEN, hallen.gd).
## - Module mit festem Platz: const LP := preload("res://lagerplan.gd"), dann LP.PLAN.<Name>.
## - Module mit Platzsuche: main.lager_platz(node, PLATZ) (Knoten-Name = Name im Plan). Kennt der Plan den Namen nicht, läuft die alte Suche.
## - Neue Gebäude über main.lager_suche / funktionen.platz bekommen zuerst einen freien Bauplatz aus FREI.
## Vorderseite ist immer lokal -Z. Winkel in Grad. Breite/Tiefe = Grundfläche samt Ausbau-Deko.

const MITTE := Vector3(0, 0, 270)
const PLATZ_R := 26.0     # Pflasterplatz ums Lagerfeuer
const STR_B := 6.0        # Hauptstraßen
const RING_R := 54.0      # Ringweg, ein voller Kreis um den Platz
const RING_B := 5.0
const TOR_R := 78.0       # Nord- und Südtor; gleich main.ZR[0]
const TOR_X := 66.0       # Ost- und Westtor (dort ist der Rundweg gerade, draußen stehen Fabrik und Ewiger Hain)
const RUND_R := 81.0      # Rundweg außen ums Dorf, verbindet die Tore mit den Trampelpfaden
const RUND_X := 75.0      # weiter nach Osten und Westen geht er nicht
const RUND_B := 4.0
const AUSSEN_R := 88.0    # so weit laufen Nord- und Südstraße vor dem Tor weiter
const AUSSEN_X := 80.0    # Ost- und Weststraße
const VERSION := 5        # prog.lager_v: Spielstände mit altem Camp werden einmal umgebaut (Runde 224: das neue Dorf)

## [Name, Farbe, Winkel und Abstand vom Namen auf der Karte]
const VIERTEL := {
	"handwerk": ["HANDWERK", Color(0.95, 0.6, 0.25), 30.0],
	"handel": ["HANDEL", Color(0.35, 0.62, 0.95), 138.0],
	"ruhe": ["RUHIGE ECKE", Color(0.55, 0.8, 0.9), 172.0],
	"wohnen": ["WOHNEN", Color(0.92, 0.42, 0.35), -142.0],
	"spass": ["SPASS & FEIERABEND", Color(0.7, 0.48, 0.92), -38.0],
	"wiese": ["SPIELWIESE", Color(0.95, 0.8, 0.3), 100.0],
	"helfer": ["HELFERHOF", Color(0.45, 0.85, 0.42), 74.0],
	"abenteuer": ["ABENTEUER", Color(0.3, 0.8, 0.7), -90.0],
	"mitte": ["DORFPLATZ", Color(0.95, 0.85, 0.55), 0.0],
}
## Wo welches Viertel liegt: [Viertel, von, bis (Grad, 0 = Osten, 90 = Süden), innen, außen]. Der erste Treffer gilt.
const SEKTOR := [
	["handwerk", 0.0, 90.0, 0.0, RING_R], ["handel", 90.0, 180.0, 0.0, RING_R], ["wohnen", 180.0, 270.0, 0.0, RING_R], ["spass", 270.0, 360.0, 0.0, RING_R],
	["handwerk", 0.0, 62.0, RING_R, 999.0], ["wiese", 62.0, 112.0, RING_R, 999.0], ["handel", 112.0, 152.0, RING_R, 999.0], ["ruhe", 152.0, 195.0, RING_R, 999.0],
	["wohnen", 195.0, 250.0, RING_R, 999.0], ["abenteuer", 250.0, 282.0, RING_R, 999.0], ["spass", 282.0, 360.0, RING_R, 999.0],
]

## Name: [x, z, Drehung, Breite, Tiefe, Schild, Viertel]
const PLAN := {
	# Lagerfeuer-Platz
	"RitzTafel": [-68.67, 250.04, 110.4, 4.0, 1.2, "Ritztafel", "ruhe"],
	"Schaukasten": [-67.9, 255.73, 85.1, 1.9, 1.0, "Falterkasten", "ruhe"],
	"TippsPult": [-13.6, 246.75, -163.3, 1.5, 2.4, "Tipps", "mitte"],
	"Aufgaben": [-16.6, 247.7, -148.7, 3.0, 2.4, "Aufgaben", "mitte"],
	"RundenChor": [-66.0, 264.52, -180.0, 4.9, 1.8, "Chor", "ruhe"],
	"TeamBrett": [-16.58, 292.9, -31.4, 3.9, 1.0, "Teambrett", "mitte"],
	"Kartentisch": [-18.79, 250.85, -130.9, 2.9, 2.9, "Karte", "mitte"],
	"Lesepult": [-68.48, 257.47, 77.7, 1.0, 1.0, "Tagebuch", "ruhe"],
	"Post": [16.51, 292.71, 38.8, 2.0, 1.5, "Post", "mitte"],
	"Kreidetafel": [-13.74, 293.88, -17.8, 1.6, 1.1, "Feierabend", "mitte"],
	"Erinnerungstruhe": [-70.27, 256.58, 79.5, 1.4, 1.0, "Truhe", "ruhe"],
	"Radio": [-5.7, 239.0, -90.0, 2.2, 2.2, "Radio", "spass"],
	"Ente": [-64.52, 311.89, 123.0, 1.5, 1.5, "Ente", "ruhe"],
	"Karaoke": [-6.05, 235.0, -90.0, 1.7, 1.7, "Karaoke", "spass"],  # Update 169: spassort.gd, stehen erst nach und nach
	"GeheimKasten": [-70.72, 246.71, 90.0, 1.4, 1.4, "Geheime Aufträge", "ruhe"],
	"Bowling": [39.27, 216.93, 143.5, 6.4, 17.4, "Bowling", "spass"],
	"TeamTag": [11.83, 195.26, -9.0, 11.0, 4.0, "Blau gegen Rot", "abenteuer"],
	"Klangwerkstatt": [26.18, 198.06, -20.0, 3.2, 2.2, "Klangwerkstatt", "spass"],  # Update 170: aus Holz wird Musik
	"Bandwagen": [-35.4, 338.05, 152.5, 6.6, 1.9, "Bandwagen", "handel"],
	"Tauziehen": [70.2, 243.3, -90.0, 5.0, 2.4, "Tauziehen", "spass"],
	"KuerbisPlatz": [28.39, 234.94, -39.0, 14.0, 9.6, "Kürbisfußball", "spass"],
	"BlattLaube": [6.99, 223.23, -8.5, 5.2, 5.2, "Blattlaube", "abenteuer"],  # megawelt186: Riesenblätter vom Mega-Baum
	"FotoTor": [5.85, 230.0, 90.0, 4.8, 1.3, "Bild der Woche", "spass"],  # Update 168
	# Handwerk
	"schmiede": [45.06, 280.82, -103.5, 11.8, 7.2, "Schmiede", "handwerk"],
	"WerkzeugWand": [8.23, 317.59, -158.0, 3.0, 1.0, "Werkzeugwand", "handwerk"],
	"werkbank": [25.03, 310.05, -158.0, 7.0, 2.4, "Werkbank", "handwerk"],
	"SaegeBank": [15.66, 313.83, -158.0, 3.2, 2.4, "Kettensägenbank", "handwerk"],
	"truhe": [28.61, 278.19, 62.0, 4.4, 2.4, "Holzlager", "handwerk"],
	"RohstoffRegal": [25.49, 283.21, 62.0, 4.7, 1.5, "Rohstoffe", "handwerk"],
	"ErzBank": [11.84, 315.59, -158.0, 2.8, 2.0, "Erzbank", "handwerk"],
	"AxtStaender": [19.69, 312.85, -158.0, 2.6, 1.2, "Axtständer", "handwerk"],
	"schreinerei": [41.61, 292.59, -118.5, 6.8, 5.2, "Schreinerei", "handwerk"],
	"muehle": [60.63, 288.54, 73.0, 26.2, 12.4, "Sägemühle", "handwerk"],
	"Windrad": [66.5, 275.08, 0.0, 1.8, 1.8, "Windrad", "handwerk"],
	"garage": [33.47, 300.14, -132.0, 11.8, 9.8, "Garage", "handwerk"],
	"erfinder": [67.0, 303.3, -116.5, 5.4, 4.4, "Baumeister", "handwerk"],
	"Koehlerplatz": [44.05, 312.54, 46.0, 9.2, 6.4, "Köhlerei", "handwerk"],
	"Kohlenmeiler": [48.14, 328.44, -140.5, 5.6, 4.0, "Kohlenmeiler", "handwerk"],
	"HolzTurm": [62.5, 264.16, -180.0, 2.6, 2.6, "Holzturm", "handwerk"],
	"Uebungsstamm": [34.0, 274.8, 0.0, 3.5, 1.4, "Übungsstamm", "handwerk"],
	"KarrenStand": [22.98, 288.79, 62.0, 5.2, 2.4, "Schubkarren", "handwerk"],
	# Helfer-Hof
	"huette": [-7.64, 297.53, -15.5, 6.2, 2.0, "Helfermarkt", "helfer"],
	"HelferWerkplatz": [21.67, 343.05, -163.5, 4.9, 3.0, "Helferwerkplatz", "helfer"],
	"Baumschule": [15.18, 344.48, -168.5, 5.2, 3.4, "Baumschule", "helfer"],
	"BerufsTafel": [28.14, 341.39, -158.5, 5.4, 2.0, "Berufe", "helfer"],
	"ZunftTafel": [-29.32, 340.86, 157.5, 3.2, 1.9, "Zünfte", "helfer"],
	"Vogelscheuche": [-6.1, 231.0, -90.0, 1.8, 1.8, "Vogelscheuche", "wohnen"],  # Update 213
	"Schattentheater": [55.15, 236.87, 121.0, 8.6, 12.6, "Schattentheater", "spass"],
	"Fundbuero": [-57.07, 317.85, 130.0, 7.0, 6.4, "Fundbüro", "helfer"],
	# Handel
	"Holzhof": [9.67, 299.77, 18.0, 8.8, 7.0, "Holzhof", "handel"],
	"rucksack": [-27.81, 279.85, -70.5, 10.2, 5.8, "Rucksackladen", "handel"],
	"auktion": [-17.7, 313.05, 159.5, 5.0, 3.0, "Holzauktion", "handel"],
	"Karawane": [-40.44, 287.75, 113.7, 14.0, 11.5, "Karawanenmarkt", "handel"],
	"Brot": [-8.13, 317.16, 159.5, 3.0, 2.0, "Bertas Brot", "handel"],
	"HolzKurs": [-23.77, 311.31, 159.5, 5.2, 2.0, "Tagesangebot", "handel"],
	"AffenStand": [-12.25, 314.76, 159.5, 4.0, 3.6, "Affenstand", "handel"],
	"Laster": [-48.55, 277.95, 9.0, 3.4, 8.8, "Holzlaster", "handel"],
	"hafen": [-44.64, 312.36, -46.5, 7.0, 7.0, "Luftschiff", "handel"],
	"Waschbach": [-67.15, 305.69, 118.0, 9.6, 3.3, "Waschbach", "ruhe"],
	# Wohnen
	"Grundstueck0": [-41.08, 251.27, 70.5, 12.0, 9.4, "Haus 1", "wohnen"],
	"MeinBaum0": [-46.09, 260.63, 70.5, 6.8, 6.2, "Mein Baum 1", "wohnen"],
	"Grundstueck1": [-26.84, 233.69, 41.5, 12.0, 9.4, "Haus 2", "wohnen"],
	"MeinBaum1": [-35.77, 239.45, 41.5, 6.8, 6.2, "Mein Baum 2", "wohnen"],
	"Grundstueck2": [-43.98, 225.08, -132.0, 12.0, 9.4, "Haus 3", "wohnen"],
	"MeinBaum2": [-49.81, 233.96, -132.0, 6.8, 6.2, "Mein Baum 3", "wohnen"],
	"Grundstueck3": [-56.92, 243.32, -111.5, 12.0, 9.4, "Haus 4", "wohnen"],
	"MeinBaum3": [-59.28, 253.68, -111.5, 6.8, 6.2, "Mein Baum 4", "wohnen"],
	"Gaertnerei": [-13.33, 226.38, 17.0, 13.2, 9.2, "Gärtnerei", "wohnen"],
	"KapiStall": [-29.29, 260.48, -108.0, 8.8, 8.4, "Kapistall", "wohnen"],
	"Kleiderschrank": [-33.5, 265.7, -180.0, 2.3, 1.2, "Kleiderschrank", "wohnen"],
	"Tierhaus": [-68.9, 242.63, 90.0, 5.0, 5.0, "Tierhaus", "wohnen"],
	"GeschenkeBaum": [-32.53, 201.83, 25.5, 4.4, 4.4, "Geschenkebaum", "wohnen"],
	# Spaß & Feierabend
	"rad": [40.0, 264.46, -180.0, 3.0, 2.0, "Glücksrad", "spass"],
	"Rangtafel": [62.32, 225.54, -54.5, 9.9, 2.3, "Rangliste", "spass"],
	"trophaeen": [49.12, 211.43, -40.0, 9.0, 2.6, "Trophäen", "spass"],
	"SkulpturenPark": [39.78, 246.57, -59.5, 13.8, 8.0, "Skulpturenpark", "spass"],
	"WochenWettbewerb": [57.94, 258.22, 101.5, 11.2, 3.6, "Wettbewerb", "spass"],
	"teich": [28.8, 214.66, 152.5, 9.4, 9.4, "Angelteich", "spass"],
	"Halle": [30.15, 254.64, 117.0, 17.6, 14.0, "Glückshalle", "spass"],
	"Taverne": [12.0, 237.02, 160.0, 10.4, 17.0, "Taverne", "spass"],
	"FotoWand": [36.24, 203.24, -28.5, 5.2, 3.4, "Fotowand", "spass"],
	"Museum": [46.9, 226.26, 133.0, 12.6, 12.2, "Museum", "spass"],
	# Abenteuer
	"portal": [-7.02, 242.86, -165.5, 5.2, 2.4, "Teleporter", "abenteuer"],
	"altar": [-9.27, 207.95, -171.5, 9.0, 9.4, "Steinaltar", "abenteuer"],
	"Abschiedstafel": [-5.7, 221.5, -90.0, 3.6, 1.0, "Abschiedstafel", "abenteuer"],
	"ExpeditionsTor": [0.0, 193.4, -180.0, 9.4, 11.8, "Erkundungstor", "abenteuer"],
	"Waechter": [-32.0, 184.0, -180.0, 12.0, 9.0, "Nebeltor", "abenteuer"],
	"Sternwarte": [-17.5, 183.4, -180.0, 4.0, 4.0, "Sternwarte", "abenteuer"],
	"Denkmal": [-8.6, 182.6, -180.0, 4.0, 4.0, "Denkmal", "abenteuer"],
	"AussichtsTurm": [26.5, 179.6, -180.0, 17.6, 13.2, "Aussichtsturm", "abenteuer"],
	# Update 134: Natur und Spaß
	"NaturEcke": [-62.92, 227.57, 56.0, 10.2, 3.6, "Naturecke", "wohnen"],
	"DuellPlatz": [54.89, 218.79, -47.0, 7.2, 5.2, "Holzfällerduell", "spass"],
	"Flohmarkt": [-46.97, 329.03, 141.5, 6.3, 4.6, "Affenflohmarkt", "handel"],
	"RuheBank": [32.3, 207.9, 152.5, 3.6, 1.8, "Ruhebank", "spass"],  # Update 168
	"WetterWette": [42.4, 205.91, -33.5, 5.4, 3.4, "Wetterwette", "spass"],
	"Wunschbrunnen": [68.45, 238.07, -65.0, 3.4, 4.2, "Wunschbrunnen", "spass"],
	"MessTafel": [40.0, 275.63, 0.0, 2.6, 2.1, "Messtafel", "handwerk"],
	# neue Orte (ort7.gd), stehen erst ab ihrer Zone
	"Ruhmeshalle": [16.63, 225.51, -20.5, 9.2, 5.9, "Ruhmeshalle", "spass"],
	"Papiermuehle": [54.02, 322.22, -134.0, 8.7, 5.0, "Papiermühle", "handwerk"],
	"Wetterstation": [-19.08, 196.27, 14.5, 6.9, 3.0, "Wetterstation", "abenteuer"],
	"AbreissKalender": [-34.5, 276.0, 0.0, 2.6, 1.6, "Kalender", "handel"],  # Runde 217: ab dem ersten verrückten Tag (tagwahl.gd)
	"SchlafBaum": [-67.95, 296.7, 90.0, 5.7, 5.7, "Schlafbaum", "ruhe"],  # Runde 217: Hängematten für vier (schlafplatz.gd)
	"Zeitung": [-41.12, 333.38, 147.0, 5.6, 4.3, "Zeitung", "handel"],
	"Badehaus": [-69.06, 280.7, 90.0, 5.8, 4.8, "Badehaus", "ruhe"],
	"Harzkueche": [59.96, 316.05, -127.5, 5.4, 4.2, "Harzküche", "handwerk"],
	"WunderGarten": [-60.82, 278.55, -82.0, 8.0, 7.0, "Wundergarten", "ruhe"],
	"Leuchtturm": [-23.78, 341.13, 161.5, 4.6, 5.5, "Leuchtturm", "handel"],
	# Update 159: neue Orte
	"FreundeHuetten": [-56.98, 291.87, -69.0, 16.0, 6.0, "Hütten für Freunde", "ruhe"],
	"OpasGarten": [-10.36, 196.09, 8.0, 8.0, 6.0, "Opas Garten", "abenteuer"],
	"GastHuette": [-68.42, 290.53, 90.0, 5.0, 6.0, "Gästehütte", "ruhe"],
	"ZettelBrett": [-19.32, 290.66, -47.3, 2.6, 1.2, "Schwarzes Brett", "mitte"],
	"BilderWand": [-21.55, 287.42, -65.0, 4.7, 1.1, "Unsere Gesichter", "mitte"],
	"GastPlatz": [-70.1, 286.35, 90.0, 1.6, 1.4, "Platz für den Gast", "ruhe"],
	"VorherHeute": [-67.86, 253.35, 95.5, 2.4, 1.0, "Vorher und heute", "ruhe"],
	"SuchPfahl": [17.82, 291.19, 48.1, 1.2, 1.2, "Wo ist was?", "mitte"],
	"Farbtoepfe": [14.23, 294.17, 26.3, 2.6, 1.2, "Campfarben", "mitte"],
	# Update 170
	"Tierweide": [-33.15, 216.97, -148.0, 10.4, 9.0, "Tierweide", "wohnen"],
	"TierKarre": [-24.06, 217.94, -65.2, 1.4, 3.6, "Struppis Karre", "wohnen"],  # Update 181
	"Bienenwiese": [-50.47, 304.69, -55.5, 9.0, 6.4, "Bienenwiese", "ruhe"],
	"Riesenkunst": [45.59, 259.47, -77.0, 11.0, 6.4, "Riesenskulpturen", "spass"],
	"KleinerLaden": [-52.26, 324.08, 136.0, 6.0, 5.0, "Kleiner Laden", "handel"],
	"Festwiese": [-29.84, 299.42, 134.6, 14.0, 16.0, "Festwiese", "wiese"],
	"KasiTafel": [70.1, 253.65, -90.0, 4.4, 2.6, "Kasimirs Tafel", "spass"],  # Update 179
	"Rivale": [69.9, 248.78, -90.0, 3.0, 3.0, "Kasimir von Span", "spass"],
	"Biber": [-11.9, 334.23, -10.5, 13.0, 16.0, "Bibersee", "wiese"],
	"FischRegal": [31.21, 199.88, -24.0, 5.4, 1.8, "Fischregal", "spass"],
	"RathausBaum": [9.14, 208.86, 171.5, 9.0, 9.0, "Rathaus", "spass"],
	"Zuchtgarten": [-55.32, 220.17, 48.0, 7.8, 6.4, "Zuchtgarten", "wohnen"],
	# vv-mitte: große Wünsche nur zum Spaß
	# Update 216
	"AffenWurf": [7.92, 345.16, -174.0, 7.0, 4.2, "Affenweitwurf", "wiese"],
	"WackelTurm": [65.91, 233.5, -61.0, 4.6, 4.6, "Wackelturm", "spass"],
	"SchneckenRennen": [35.58, 318.98, 36.0, 8.4, 5.0, "Schneckenrennen", "wiese"],
	"TukanPost": [4.3, 303.0, 90.0, 2.0, 1.2, "Tukanpost", "handel"],
	"FotoRaetsel": [23.55, 226.63, -28.5, 2.0, 1.2, "Fotorätsel", "spass"],
	"ErfinderBuehne": [-49.83, 213.68, 41.5, 6.0, 5.0, "Erfinderbühne", "wohnen"],  # Runde 215
	"EichelHaus": [-39.5, 265.75, -180.0, 2.0, 2.0, "Pumpels Eichel", "wohnen"],  # Runde 215: erst nach dem Nussfest
	"Eisdiele": [6.2, 308.0, 90.0, 2.8, 2.0, "Eisdiele", "handel"],  # Runde 215
	"Traubogen": [-44.27, 209.1, 36.0, 6.0, 4.8, "Traubogen", "wohnen"],  # Runde 215
	"Detektei": [-67.07, 235.78, 63.0, 6.0, 4.8, "Detektei", "wohnen"],  # Runde 215
	"RonnysBude": [-38.38, 204.85, 30.5, 6.4, 4.2, "Ronnys Bude", "wohnen"],  # Runde 217
	"KapiKarren": [-36.5, 263.52, -180.0, 1.8, 3.8, "Kapikarren", "wohnen"],
	"KapiWippe": [-26.14, 327.36, -24.5, 13.0, 10.0, "Kapiwippe", "wiese"],
	"Karussell": [18.05, 330.93, 16.5, 11.0, 11.0, "Tierkarussell", "wiese"],
	"ErinnerungsEcke": [-26.26, 197.85, 20.0, 5.6, 1.9, "Globus und Opas Fotos", "abenteuer"],  # Update 196: am Weg zur Expedition
	"EntdeckerWand": [-69.0, 275.95, 0.0, 6.4, 1.5, "Entdeckerwand", "ruhe"],  # Runde 196
	"Klausi": [34.0, 265.38, -180.0, 3.8, 1.6, "Klausi", "spass"],
	"RiesenElefant": [28.16, 325.28, 27.0, 7.4, 8.0, "Riesenelefant", "wiese"],
	# Update 199: Gebäude für die späten Zonen (spaetbau.gd)
	"Kugelbahn": [19.11, 211.19, 162.0, 7.2, 7.6, "Kugelbahn", "spass"],
	"WolkenMaschine": [49.84, 304.89, 55.0, 6.2, 5.6, "Wolkenmaschine", "handwerk"],
	"Nussknacker": [-59.56, 261.63, -98.0, 5.6, 5.4, "Nussknacker", "wohnen"],
	"SeifenWanne": [-20.12, 211.59, -161.0, 7.4, 7.4, "Seifenwanne", "wohnen"],
	"SpiegelHaus": [-11.9, 345.17, 171.0, 10.4, 4.6, "Spiegelhaus", "wiese"],
	"MiniCamp": [-36.34, 320.03, -36.0, 7.6, 7.6, "Camp im Kleinen", "wiese"],
	"Spieluhr": [57.52, 246.76, 112.0, 7.4, 8.0, "Riesenspieluhr", "spass"],
	"Ableger": [20.34, 196.74, -15.5, 3.4, 3.4, "Ableger vom Mega-Baum", "abenteuer"],
	"FreundesPlatz": [-7.9, 304.6, -90.0, 7.4, 6.8, "Treffpunkt für Freunde", "handel"],
	"KapitelPlatz": [31.4, 334.2, -154.0, 7.0, 6.1, "Totempfahl", "wiese"],
	"WaldRadio": [64.2, 257.3, -90.0, 3.5, 1.9, "Waldradio", "spass"],
	"Zeitkapsel": [69.4, 294.6, -90.0, 4.0, 2.9, "Zeitkapsel", "handwerk"],
	"Packtisch": [8.6, 306.2, 90.0, 1.8, 1.6, "Packtisch", "handwerk"],
}
## Update 194: die Tafeln am Lagerfeuer stehen in vier Gruppen, jede mit Namensschild und Wimpeln (campmitte.gd, art/tafeln.py).
## Modell: [Name, Winkel, Höhe und Abstand vom Schild, was dort steht]. Winkel und Abstand wie in art/tafeln.py,
## dann die Pfosten an den Enden der Wimpel [Abstand, Winkel], zuletzt wohin das Modell geschoben ist [x, z, Drehung]
const GRUPPEN := {
	"TafelTeam": ["Teamwand", 129.6, 4.45, 13.62, ["BilderWand", "ZettelBrett", "TeamBrett", "Kreidetafel"], [[13.1, 102.9], [12.75, 167.4]], [-9.94, 282.02, -0.0]],
	"TafelAufgaben": ["Aufgabenwand", -132.3, 4.15, 13.3, ["Aufgaben", "TippsPult", "Kartentisch"], [[12.9, -103.2], [12.6, -154.0]], [-10.1, 258.38, -1.3]],
	"TafelErinnerung": ["Erinnerungsecke", 61.7, 3.95, 13.72, ["RitzTafel", "VorherHeute", "Schaukasten", "Lesepult", "Erinnerungstruhe"], [[13.4, 77.9], [13.3, 31.0]], [-80.9, 254.6, 61.7]],
	"TafelPost": ["Postecke", -58.4, 3.5, 12.95, ["Post", "SuchPfahl", "Farbtoepfe"], [[12.95, -68.2], [12.7, -43.2]], [8.68, 282.96, -114.6]],
}


## Wo die Pfosten der Tafel-Gruppen im Boden stecken (Laternen und Tafeln halten Abstand)
static func gruppen_pfosten(nur := "") -> Array:
	var out := []
	for k in GRUPPEN:
		if nur != "" and k != nur:
			continue
		var g: Array = GRUPPEN[k]
		for p in [[g[3], g[1]]] + g[5]:
			out.append(gruppe_xf(k) * (Vector3.RIGHT.rotated(Vector3.DOWN, deg_to_rad(p[1])) * float(p[0])))
	return out


## Lage vom Modell einer Tafel-Gruppe (die Modelle sind um das alte Lagerfeuer herum gebaut)
static func gruppe_xf(k: String) -> Transform3D:
	var v: Array = GRUPPEN[k][6]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(v[2]))), Vector3(v[0], 0, v[1]))


## Große Hallen (hallen.gd): die Stationen darin stehen in PLAN, jede hat ihre eigene Bucht. [x, z, Drehung, Breite, Tiefe, Schild, Viertel]
const HALLEN := {
	"Werkstatthalle": [17.16, 312.47, -158.0, 25.4, 6.4, "WERKSTATT", "handwerk"],
	"Lagerhalle": [26.14, 283.9, 62.0, 18.7, 6.0, "HOLZLAGER", "handwerk"],
	"Markthalle": [-16.15, 313.2, 159.5, 22.8, 6.4, "MARKTHALLE", "handel"],
}
## Update 179: feste Bauplätze für Sachen aus Brettern (bretter.gd): [x, z, Drehung, Breite, Tiefe]. Kein Gebäude, darum nicht in PLAN.
const BAU := {
	"BauHochsitz": [39.84, 333.75, -148.0, 3.0, 5.0],
	"BauGasseNord": [4.65, 235.0, 90.0, 3.2, 1.9],
	"BauSuedOst": [6.15, 336.0, 90.0, 3.2, 1.9],
	"BauSuedWest": [-5.13, 346.0, -90.0, 3.2, 1.9],
	"BauOst": [67.0, 264.51, -180.0, 3.2, 1.9],
	"AxtMalplatz": [44.41, 332.25, -144.5, 2.6, 2.4, "Axtmalplatz", "handwerk"],  # Runde 217
	"BauGasse": [-70.47, 264.28, 90.0, 3.2, 1.9],
}
## Runde 215: acht runde Steinplätze für eigene Sachen (schmuckplatz.gd), gut zu sehen vom Weg aus: [x, z, Drehung, Breite, Tiefe]
const SCHMUCK := {
	"SchmuckFeuerNord": [17.16, 246.81, 143.5, 2.7, 2.5],
	"SchmuckNordtor": [6.45, 201.5, 90.0, 2.7, 2.5],
	"SchmuckSued": [5.85, 341.0, 90.0, 2.7, 2.5],
	"SchmuckSpass": [70.15, 260.01, -90.0, 2.7, 2.5],
	"SchmuckWohnen": [-23.21, 251.87, -128.0, 2.7, 2.5],
	"SchmuckHandwerk": [37.05, 336.84, -151.0, 2.7, 2.5],
	"SchmuckHandel": [-39.0, 275.31, 0.0, 2.7, 2.5],
	"SchmuckOsttor": [70.41, 264.28, -90.0, 2.7, 2.5],
}
## freie Bauplätze für neue Gebäude: [x, z, Drehung, Breite, Tiefe]
const FREI := [
	[7.64, 329.99, 7.0, 6.0, 5.0],
]
## Holzschild je Gebäude: [x, z, Drehung], aus demselben Werkzeug (frei von Gebäuden und Straßen)
const SCHILDER := {
	"garage": [34.1, 307.4, -132.0],
	"Denkmal": [-11.6, 184.6, -180.0],
	"schreinerei": [43.1, 296.2, -118.5],
	"HelferWerkplatz": [20.1, 345.6, -163.5],
	"Baumschule": [13.6, 347.0, -168.5],
	"Karawane": [-48.6, 284.7, 113.7],
	"Laster": [-45.7, 273.7, 9.0],  # Runde 225: von Hand 80 cm weiter, der Laster blieb beim Einparken daran hängen
	"hafen": [-40.0, 311.5, -46.5],
	"Waschbach": [-70.8, 303.2, 118.0],
	"Kleiderschrank": [-31.4, 266.3, -180.0],
	"Tierhaus": [-71.4, 239.1, 90.0],
	"GeschenkeBaum": [-30.6, 198.5, 25.5],
	"rad": [37.5, 265.5, -180.0],
	"teich": [23.1, 217.5, 152.5],
	"portal": [-10.2, 244.9, -165.5],
	"altar": [-12.1, 213.6, -171.5],
	"Waechter": [-37.1, 188.9, -180.0],
	"Sternwarte": [-20.5, 185.4, -180.0],
	"NaturEcke": [-62.4, 222.8, 56.0],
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
			return TranslationServer.translate("Am Dorfplatz: %s.") % TranslationServer.translate(gruppe(name))
		return TranslationServer.translate("Am Dorfplatz.")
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
	return strasse_abst(p) < rand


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


## Punkt auf einem Kreis ums Lagerfeuer: 0 Grad = Osten, 90 = Süden
static func bei(grad: float, r: float) -> Vector3:
	return MITTE + Vector3(cos(deg_to_rad(grad)), 0, sin(deg_to_rad(grad))) * r


## Fußweg vom Südtor zu einem Ort im Dorf, immer auf der Straße
static func strassenweg(ziel: Vector3) -> Array:
	return Array(weg(MITTE + Vector3(0, 0, TOR_R - 2.0), ziel))


const PLATZ_LAUF := 21.0   # so weit ums Feuer geht man über den Platz: außen an Bühne und Sitzen vorbei, innen an den Tafeln
static var _netz: AStar3D
static var _netz_sperre := Mutex.new()

## Kürzester Weg über die Straßen: vom Straßenpunkt neben von bis zum Straßenpunkt neben nach
static func weg(von: Vector3, nach: Vector3) -> PackedVector3Array:
	_netz_sperre.lock()
	if _netz == null:
		_netz = _netz_bauen()
	var a := _netz.get_closest_point(_flach(von))
	var b := _netz.get_closest_point(_flach(nach))
	var roh := _netz.get_point_path(a, b)
	var enden := [_netz.get_closest_position_in_segment(_flach(von)), _netz.get_closest_position_in_segment(_flach(nach))]
	_netz_sperre.unlock()
	if roh.size() < 3:
		return PackedVector3Array(enden)
	roh[0] = enden[0]
	roh[-1] = enden[1]
	var out := PackedVector3Array()
	for i in roh.size():  # gerade Stücke brauchen nur ihre Enden
		if i == 0 or i == roh.size() - 1 or (roh[i] - roh[i - 1]).normalized().dot((roh[i + 1] - roh[i]).normalized()) < 0.9999:
			out.append(roh[i])
	return out


## Derselbe Weg, seite Meter nach rechts versetzt (zwei, die sich begegnen, laufen aneinander vorbei)
static func versetzt(w: PackedVector3Array, seite: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in w.size():
		var dir := w[mini(i + 1, w.size() - 1)] - w[maxi(i - 1, 0)]
		out.append(w[i] + Vector3(-dir.z, 0, dir.x).normalized() * seite)
	return out


## Wohin man von p aus als Nächstes geht, um nach z zu kommen: über die Straßen statt durch Häuser
static func ecke(p: Vector3, z: Vector3) -> Vector3:
	var a := p - MITTE
	var b := z - MITTE
	if a.distance_to(b) < 9.0 or (a.length() < PLATZ_R and b.length() < PLATZ_R):
		return z
	var w := weg(p, z)
	var i := 0
	while i < w.size() - 1 and (w[i].distance_to(p) < 6.0 or a.length() < PLATZ_R and w[i + 1].distance_to(MITTE) < PLATZ_LAUF + 1.0):
		i += 1
	return z if w[i].distance_to(p) < 4.0 else w[i]


## Punkt auf der Straße vor der Vorderseite, einen guten Meter vom Rand. Auch für die Hallen
static func strassenpunkt(k: String) -> Vector3:
	var e: Array = HALLEN[k] if HALLEN.has(k) else PLAN[k]
	var vorn := Basis(Vector3.UP, deg_to_rad(float(e[2]))) * Vector3.FORWARD
	return Vector3(e[0], 0, e[1]) + vorn * (float(e[4]) * 0.5 + tuerweg(e) + 1.2)


## Runde über die Straßen für alle, die im Dorf ihre Wege gehen. halte: [[Ort neben der Mitte oder Name, Sekunden, Texte], ...]
## Zurück kommt dieselbe Liste mit Orten in der Welt und allen Ecken dazwischen [Ort, 0.0, []]. zu = am Ende wieder am Anfang
static func rundgang(halte: Array, zu := false) -> Array:
	var orte := halte.map(func(h): return MITTE + h[0] if h[0] is Vector3 else strassenpunkt(h[0]))
	var out := []
	for i in halte.size() + int(zu):
		var n := i % halte.size()
		if i > 0:
			for p in weg(orte[i - 1], orte[n]):
				if p.distance_to(out[-1][0]) > 1.0 and p.distance_to(orte[n]) > 1.0:
					out.append([p, 0.0, []])
		out.append([orte[n], halte[n][1] if i < halte.size() else 0.0, halte[n][2]])
	return out


static func _flach(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


## Punkt auf dem Rundweg in Richtung w (Bogenmaß); im Osten und Westen ist er gerade abgeschnitten
static func rund_punkt(w: float, r := RUND_R, x := RUND_X) -> Vector3:
	var d := Vector3(cos(w), 0, sin(w))
	return MITTE + d * minf(r, x / maxf(0.001, absf(d.x)))


static func _netz_bauen() -> AStar3D:
	var a := AStar3D.new()
	var kreis := func(n: int, punkt: Callable) -> void:
		var ab := a.get_point_count()
		for i in n:
			a.add_point(ab + i, punkt.call(i * TAU / n))
		for i in n:
			a.connect_points(ab + i, ab + (i + 1) % n)
	kreis.call(32, func(w): return MITTE + Vector3(cos(w), 0, sin(w)) * PLATZ_LAUF)
	kreis.call(88, func(w): return MITTE + Vector3(cos(w), 0, sin(w)) * RING_R)
	kreis.call(132, func(w): return rund_punkt(w))
	for g in 4:
		var d := Vector3(roundf(cos(g * PI / 2)), 0, roundf(sin(g * PI / 2)))
		var rand_r := RUND_X if g % 2 == 0 else RUND_R
		var davor := g * 8  # die Kreise haben in jeder Hauptrichtung einen Punkt
		for stueck in [[PLATZ_LAUF, RING_R, 32 + g * 22], [RING_R, rand_r, 120 + g * 33], [rand_r, AUSSEN_X if g % 2 == 0 else AUSSEN_R, -1]]:
			var n := maxi(1, roundi((float(stueck[1]) - float(stueck[0])) / 4.0))
			for i in range(1, n + 1):
				var id: int = stueck[2]
				if i < n or id < 0:
					id = a.get_available_point_id()
					a.add_point(id, MITTE + d * lerpf(stueck[0], stueck[1], float(i) / n))
				a.connect_points(davor, id)
				davor = id
	return a


## Viertel eines Punkts im Camp (nach Richtung)
static func viertel_bei(p: Vector3) -> String:
	var w := fposmod(rad_to_deg(atan2(p.z - MITTE.z, p.x - MITTE.x)), 360.0)
	var r := Vector2(p.x - MITTE.x, p.z - MITTE.z).length()
	for s in SEKTOR:
		if w >= float(s[1]) and w <= float(s[2]) and r <= float(s[4]):
			return s[0]
	return "spass"


## Straßen als Linien [von, bis, Breite] (Karte, Minikarte, Laternen)
static func linien() -> Array:
	var out := []
	for g in 4:
		var d := Vector3(roundf(cos(g * PI / 2)), 0, roundf(sin(g * PI / 2)))
		out.append([MITTE + d * PLATZ_R, MITTE + d * (AUSSEN_X if g % 2 == 0 else AUSSEN_R), STR_B])
	for k in 48:
		var a := k * TAU / 48.0
		var b := (k + 1) * TAU / 48.0
		out.append([MITTE + Vector3(cos(a), 0, sin(a)) * RING_R, MITTE + Vector3(cos(b), 0, sin(b)) * RING_R, RING_B])
	for k in 72:
		out.append([rund_punkt(k * TAU / 72.0), rund_punkt((k + 1) * TAU / 72.0), RUND_B])
	return out


## Boden-Maske für den GROUND_SHADER, zwei Pixel je Meter: R = Straße, G = Hausboden und Türweg (beide als weiches Abstandsfeld:
## 0.5 = Kante, +-RAMPE Meter), B = Belag (Viertel), A = festgetretenes Gras rund ums Haus.
const MASKE_M := 184.0
const MASKE_N := 368
const RAMPE := 1.6
const TUERWEG_B := 1.1     # halbe Breite des Trampelwegs von der Haustür zur Straße
const TUERWEG_MAX := 11.0
## static var statt const, was Hintergrund-Aufgaben lesen: feste Listen sind in Godot 4.4 nicht fadensicher (falsche Werte, Absturz)
static var BELAG := {"handwerk": 0.9, "helfer": 0.5, "handel": 0.5, "ruhe": 0.1, "wiese": 0.1, "wohnen": 0.1, "spass": 0.1, "abenteuer": 0.1}  # 0.9 Sägespäne, 0.5 Kies, 0.1 Erde


## Abstand zur nächsten Straßenkante in Metern, innen negativ
static func strasse_abst(p: Vector3) -> float:
	var x := p.x - MITTE.x
	var z := p.z - MITTE.z
	var r := Vector2(x, z).length()
	var d := r - PLATZ_R
	d = minf(d, maxf(minf(absf(x), absf(z)) - STR_B * 0.5, maxf(r - AUSSEN_R, absf(x) - AUSSEN_X)))
	d = minf(d, absf(r - RING_R) - RING_B * 0.5)
	return minf(d, absf(maxf(r - RUND_R, absf(x) - RUND_X)) - RUND_B * 0.5)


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
		return _netz_weg(d, von, ziel, weit, dt, muss)
	if muss and von.distance_to(ziel) < 2.0 and _steckt(ziel):
		return von + (ziel - von).limit_length(weit)
	var p := schritt(d, von, ziel, weit, dt)
	if muss and d.fest:
		d["durch_t"] = 2.5
	return p


## Im Lager: geradeaus, solange nichts im Weg steht, sonst einmal wegnetz.gd fragen und den Punkten folgen.
## d.netz = {weg, zelle: Ziel beim Fragen, alt: Sekunden seit dem Fragen, sicht: bis zum nächsten Nachsehen}
func _netz_weg(d: Dictionary, von: Vector3, ziel: Vector3, weit: float, dt: float, muss: bool) -> Vector3:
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
	main.notify_local("Euer Dorf ist neu gebaut! Der Platz am Feuer ist jetzt viel größer.%s" % (" %d Bauteile standen im Weg: Holz und Geld sind zurück." % n if n > 0 else ""))


# ---------------------------------------------------------------- Prüfen (--selftest)

## Runde 224: führt vom Südtor ein freier Weg über die Straßen bis vor die Vorderseite?
func _erreichbar(k: String) -> Array:
	var f := []
	if k in ["RuheBank", "TierKarre"]:  # die Bank schaut auf den Teich, die Karre steht längs am Weg
		return f
	var e: Array = PLAN[k]
	var b := Basis(Vector3.UP, dreh(k))
	var l := 0.3
	while l < TUERWEG_MAX + 1.0:
		var p := ort(k) + b * Vector3(0, 0, -float(e[4]) * 0.5 - l)
		if flaeche(p, k) != "" and (gruppe(k) == "" or gruppe(flaeche(p, k)) != gruppe(k)):
			f.append("vor %s steht %s" % [k, flaeche(p, k)])
			break
		if strasse_abst(p) < 0.0:
			break
		l += 0.3
	if l > TUERWEG_MAX:
		f.append("plan %s ohne weg zur straße" % k)
	var vorn := ort(k) + b * Vector3(0, 0, -float(e[4]) * 0.5 - l)
	var w := weg(MITTE + Vector3(0, 0, TOR_R), vorn)
	if w.size() < 2 and k != "AffenWurf" or w[-1].distance_to(vorn) > 6.0:
		f.append("kein weg nach %s (%d punkte)" % [k, w.size()])
	for i in w.size() - 1:
		for t in [0.0, 0.5, 1.0]:
			var q := w[i].lerp(w[i + 1], t)
			if flaeche(q) not in ["", "ExpeditionsTor"] or strasse_abst(q) > 0.2:
				f.append("weg nach %s durch %s bei %s" % [k, flaeche(q), str(q)])
				return f
	return f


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
		f.append_array(_erreichbar(a))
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
