extends Node
## Update 149 "Das Camp wächst" (Adrian: "mit fast nichts anfangen, das Camp Schritt für Schritt selbst bauen", "keine endlosen Wartezeiten").
## Am Anfang stehen nur das Lagerfeuer und ein Sägebock zum Verkaufen. Jedes Gebäude hat seinen festen, abgesteckten Platz (lagerplan.gd).
## [E] an der Bautafel bezahlt, dann steht ein Gerüst da und der Baumeister hämmert 1 bis 3 Minuten: das echte Gebäude wächst
## Stück für Stück von unten nach oben. Mithämmern ([E]) macht es schneller. Zum Schluss kommt eine kurze Filmszene (film.gd).
## Update 159: auf der Bautafel dreht sich ein kleines Holzmodell genau von dem, was bestellt ist; ein Handwerker sägt die Balken zu,
## einer trägt Bretter ans Gerüst, die anderen hämmern.
## Ausbauten der Stationen (stationen.req_ausbau) laufen genauso, danach ist die Station sichtbar größer (Anbauten: art/baustelle.py).
## Die Gebäude selbst gibt es immer (Module bleiben, wie sie sind); solange nicht gebaut ist, sind sie unsichtbar, ohne Kollision und ohne [E].
## Daten: prog.gebaut {Schlüssel: true}, prog.baustelle {Schlüssel: [Rest-Sekunden, Dauer, Bezahler]}. Der Gastgeber rechnet, rpc stand hält alle gleich.

const LP := preload("res://lagerplan.gd")
const Figuren := preload("res://figuren.gd")
const GLB := "res://models/baustelle.glb"
## Update 178: Reihenfolge = in dieser Reihenfolge kommen die Bautafeln (das Nützliche zuerst).
## Schlüssel: [Name, ab Zone, Preis (Teil vom Zonen-Preis), Plätze im Lagerplan (der erste ist die Baustelle), wozu]
const BAU := {
	"schmiede": ["Schmiede", 1, 0.08, ["schmiede"], "Macht deine Axt stärker"],
	"lager": ["Holzlager", 1, 0.15, ["Lagerhalle"], "Holz lagern, Schubkarre holen"],
	"rucksack": ["Rucksackladen", 1, 0.25, ["rucksack"], "Mehr Holz auf einmal tragen"],
	"muehle": ["Sägemühle", 1, 0.35, ["muehle", "HolzTurm", "Windrad", "MessTafel"], "Dein Holz wird mehr wert"],
	"erfinder": ["Baumeisterbude", 1, 0.45, ["erfinder"], "Hier wohnt er und macht Stationen größer"],
	"werkstatt": ["Werkstatt", 1, 0.55, ["Werkstatthalle"], "Basteln, Äxte, Werkzeuge"],
	"holzhof": ["Holzhof", 2, 0.15, ["Holzhof", "Laster"], "Alles Holz kommt hier an"],
	"huette": ["Helfermarkt", 2, 0.45, ["huette", "HelferWerkplatz"], "Helfer einstellen und absetzen"],
	"platz": ["Tafeln am Dorfplatz", 2, 0.3, ["TeamBrett", "RitzTafel", "Schaukasten", "Lesepult", "Kreidetafel", "Erinnerungstruhe", "Ente", "BilderWand"], "Teamziele, Tagebuch und mehr"],
	"badehaus": ["Badehaus", 2, 0.7, ["Badehaus"], "Sauber und flink"],
	"schrank": ["Kleiderschrank", 2, 0.5, ["Kleiderschrank"], "Gesicht, Körper und Kleidung"],
	"fotowand": ["Fotowand", 2, 0.6, ["FotoWand"], "Deine Bilder für alle"],
	"freunde": ["Hütten für Freunde", 2, 0.4, ["FreundeHuetten"], "Eine Hütte für jeden Freund"],
	"teich": ["Angelteich", 3, 0.2, ["teich"], "Fische angeln"],
	"garage": ["Garage", 3, 0.6, ["garage"], "Magnet und Papagei"],
	"tierhaus": ["Tierhaus", 3, 0.35, ["Tierhaus"], "Ein Zuhause für Tiere"],
	"taverne": ["Taverne", 3, 0.6, ["Taverne"], "Feierabend mit Freunden"],
	"wetter": ["Wetterstation", 3, 0.35, ["Wetterstation"], "Sagt Regen und Ereignisse voraus"],
	"markthalle": ["Markthalle", 3, 0.6, ["Markthalle"], "Auktion, Preise und Brot"],
	"gaertnerei": ["Gärtnerei", 3, 0.45, ["Gaertnerei"], "Pflanzen und Früchte"],
	"wette": ["Wetterwette", 3, 0.35, ["WetterWette"], "Tipp aufs Wetter von morgen"],
	"duell": ["Holzfällerduell", 3, 0.19, ["DuellPlatz"], "Um die Wette sägen"],  # Update 197: aus Zone 4 hierher, dort war es zu viel auf einmal
	"natur": ["Naturecke", 3, 0.32, ["NaturEcke"], "Bonsai und Blätteralbum"],
	"rad": ["Glücksrad", 4, 0.2, ["rad"], "Drehen und gewinnen"],
	"halle": ["Glückshalle", 4, 0.45, ["Halle"], "Automaten und Hüte"],
	"schreinerei": ["Schreinerei", 4, 0.55, ["schreinerei"], "Möbel für Kunden bauen"],
	"trophaeen": ["Trophäen", 4, 0.5, ["trophaeen", "Rangtafel"], "Pokale und Rangliste"],
	"waschbach": ["Waschbach", 4, 0.3, ["Waschbach"], "Goldstaub waschen"],
	"schule": ["Helferschule", 4, 0.6, ["Baumschule", "BerufsTafel", "ZunftTafel"], "Berufe und Zünfte"],
	"hafen": ["Luftschiffhafen", 5, 0.25, ["hafen"], "Große Aufträge aus der Luft"],
	"koehler": ["Köhlerei", 5, 0.2, ["Koehlerplatz", "Kohlenmeiler"], "Aus Holz wird Kohle"],
	"portal": ["Teleporter", 5, 0.25, ["portal"], "Schnell in jede Zone"],
	"sternwarte": ["Sternwarte", 13, 0.18, ["Sternwarte"], "Sterne und Bilder am Himmel"],
	"karawane": ["Karawanenmarkt", 5, 0.12, ["Karawane"], "Händler mit seltenen Sachen"],
	"papier": ["Papiermühle", 5, 0.15, ["Papiermuehle"], "Aus Holz wird Papier"],
	"museum": ["Museum", 6, 0.25, ["Museum"], "Deine Funde zum Anschauen"],
	"wettbewerb": ["Wettbewerb", 12, 0.12, ["WochenWettbewerb"], "Jede Woche ein Wettkampf"],
	"zeitung": ["Zeitung", 15, 0.12, ["Zeitung"], "Neues aus dem Camp"],
	"flohmarkt": ["Affenflohmarkt", 6, 0.08, ["Flohmarkt"], "Jeden Tag neuer Kram"],
	"expedition": ["Erkundungstor", 6, 0.25, ["ExpeditionsTor"], "Helfer auf Reise schicken"],
	"skulptur": ["Skulpturenpark", 10, 0.2, ["SkulpturenPark"], "Figuren aus Holz schnitzen"],
	"harz": ["Harzküche", 7, 0.15, ["Harzkueche"], "Fackeln, Seife und Leim"],
	"brunnen": ["Wunschbrunnen", 8, 0.1, ["Wunschbrunnen"], "Eine Münze, ein Wunsch"],
	"leuchtturm": ["Leuchtturm", 9, 0.2, ["Leuchtturm"], "Zeigt nachts den Heimweg"],
	"ruhm": ["Ruhmeshalle", 11, 0.2, ["Ruhmeshalle"], "Eure Rekorde als Figuren"],
	"wippe": ["Kapiwippe", 7, 2.5, ["KapiWippe"], "Ein dickes Kapi schießt euch in die Luft"],
	"karussell": ["Tierkarussell", 8, 2.2, ["Karussell"], "Aufsitzen, anschieben, im Kreis drehen"],
	"klausi": ["Klausi", 9, 1.8, ["Klausi"], "Ein kleines Gerippe klappert mit der Band"],
	"elefant": ["Riesenelefant", 10, 1.4, ["RiesenElefant"], "Hinaufklettern und Freunde nass spritzen"],
	"altar": ["Steinaltar", 16, 0.2, ["altar", "Abschiedstafel"], "Neue Runde und Talente"],  # Update 178: Punkte gibt es erst nach dem Mega-Baum, in Zone 2 konnte man hier nichts tun
	"wunder": ["Wundergarten", 14, 0.2, ["WunderGarten"], "Hier leuchten die Wunder"],
	# Update 199: auch spät wächst das Camp noch (spaetbau.gd)
	"kugelbahn": ["Kugelbahn", 12, 0.3, ["Kugelbahn"], "Vier Kugeln spielen zusammen ein Lied"],
	"wolken": ["Wolkenmaschine", 15, 0.3, ["WolkenMaschine"], "Pumpt lustige Wolken übers Camp"],
	"nussknacker": ["Nussknacker", 17, 0.3, ["Nussknacker"], "Er knackt Riesennüsse, in jeder steckt etwas anderes"],
	"seifenblasen": ["Seifenwanne", 18, 0.3, ["SeifenWanne"], "In einer Riesenseifenblase durchs Camp hüpfen"],
	"spiegelhaus": ["Spiegelhaus", 20, 0.3, ["SpiegelHaus"], "Lang, dick, winzig oder platt"],
	"minicamp": ["Camp im Kleinen", 22, 0.3, ["MiniCamp"], "Euer Camp auf einem Tisch, mit euch darin"],
	"spieluhr": ["Riesenspieluhr", 24, 0.3, ["Spieluhr"], "Sie tanzt mit allen, die hier Holz gehackt haben"],
}
## vv-mitte: nur zum Spaß, für viel Geld. raten.gd und die Ziel-Karte stellen sie hinter alles Nützliche
const SPASS := ["wippe", "karussell", "klausi", "elefant"]
const KREIS := {"hof": "Holzhof", "truhe": "Lagerhalle", "auktion": "Markthalle", "hafen": "hafen"}  # Kreis (kreise.gd) -> Platz
## Ziel im Tutorial -> Baustelle
const TUT := {"schmiede": "schmiede", "truhe": "lager", "lagerhaus": "lager", "karre": "lager", "holzhof": "holzhof", "hebel": "holzhof", "erfinder": "erfinder",
	"werkbank": "werkstatt", "bank": "huette", "werkplatz": "huette", "talent": "altar"}
const TAFELN := 3          # Update 178: so viele Bautafeln und Baustellen stehen höchstens gleichzeitig da, die nächste kommt, wenn ein Gebäude steht
const STAFFEL := [3, 4]
const WAFFE_AB := 0.25      # Update 197: erst Mine, Fabrik und zwei Bauplätze, dann die erste Waffe
const BAENDER := 14        # in so vielen Stücken wächst ein Gebäude
const SCHLAG := 1.0        # Sekunden, die ein Hammerschlag spart
const SCHLAG_MS := 200
const FILM_NAH := 60.0
const NAH := 90.0

var main: Node
var headless := DisplayServer.get_name() == "headless"
var schau := {}            # Update 225: im Hauptmenü das Gebaute aus deiner letzten Welt (menuebuehne.gd), im Spiel leer
var alle := false          # Prüfungen und Bilder: alles steht schon
var stellen := {}          # Schlüssel -> {n, art, ...}: Tafel oder Baustelle in der Welt
var name_zu := {}          # Name im Lagerplan -> Schlüssel in BAU
var zu_flaechen: Array = []  # [Fläche, Schlüssel]: noch nicht gebaut
var versteckt := {}        # Schlüssel -> {Knoten: war sichtbar}
var kollision := {}        # Schlüssel -> {Körper: Ebene}
var orte := {}             # Knoten -> letzter Ort (was läuft, wird nie versteckt)
var film_k := ""           # Runde 224: dieses Gebäude wird gerade im Film gezeigt
var filme: Array = []      # [Schlüssel, Stufe]: noch nicht gezeigt, weil man weit weg war
var bock: Node3D
var acc := 0.0
var suche_in := 0.0
var suche_nr := 0
var stand_t := 0.0
var schlag_ms := {}
var letzte_zone := -1
var wiese_neu := false     # ein Ort kam dazu: Boden neu malen (gesammelt, beim Laden kommen viele auf einmal)


func _init() -> void:
	for k in BAU:
		for nm in BAU[k][3]:
			name_zu[nm] = k
			if LP.HALLEN.has(nm):
				for p in LP.PLAN:
					if LP._drin(LP.HALLEN[nm], LP.ort(p), 0.0):
						name_zu[p] = k
	var a := OS.get_cmdline_user_args()
	if not "--camp0" in a:
		for x in a:
			alle = alle or x in ["--selftest", "--shot"] or (x.begins_with("--simbot") and not "--echt" in a)


# ---------------------------------------------------------------- Stand

func _gebaut() -> Dictionary:
	return schau if main.menue_camp and not main.in_game else main.prog.get("gebaut", {})


## Hauptmenü: dein Camp, wie es im Spielstand steht. d = Spielstand
func im_menue(d: Dictionary) -> void:
	var p: Dictionary = d.get("prog") if d.get("prog") is Dictionary else {}
	schau = {}
	if p.get("gebaut") is Dictionary:
		schau = p.gebaut.duplicate()
	else:  # Welt von vor Update 149, wie _migrieren
		for k in BAU:
			if int(BAU[k][1]) < int(d.get("zone", 1)):
				schau[k] = true
	main.menue_camp = true
	_flaechen()
	_verstecken()
	_gang(1000000000)
	_bock()
	main.schilder.setzen()
	var stufen: Dictionary = p.get("st_lvl") if p.get("st_lvl") is Dictionary else {}
	for st in main.stationen.tische:
		main.stationen._deko(st, clampi(int(stufen.get(st, 1)), 1, main.stationen.MAX_STUFE))


## Jetzt gilt die echte Welt. Was zu viel versteckt war, deckt _abgleich auf
func _menue_ende() -> void:
	main.menue_camp = false
	schau = {}
	zu_flaechen = []
	letzte_zone = -1
	suche_nr = 0
	suche_in = 0.0
	main.stationen.auffrischen()


func offen() -> Dictionary:
	return main.prog.get("baustelle", {})


func steht(k: String) -> bool:
	return alle or not BAU.has(k) or _gebaut().has(k)


## Platz aus dem Lagerplan (oder Kreis): noch nicht gebaut?
func zu(nm: String) -> bool:
	return name_zu.has(nm) and not steht(name_zu[nm])


func kreis_zu(id: String) -> bool:
	return KREIS.has(id) and zu(KREIS[id])


## Liegt p auf einem Platz, der noch leer ist?
func zu_bei(p: Vector3, rand := 0.3) -> bool:
	return zu_flaechen.any(func(f): return LP._drin(f[0], p, rand))


func preis(k: String) -> float:
	if main.tutor and main.tutor.opa_zahlt(k):
		return 0.0
	return maxf(20.0, snappedf(main.zone_preis_fest(BAU[k][1]) * float(BAU[k][2]), 10.0))


func dauer(k: String) -> float:
	return 20.0 if k == "schmiede" or main.tutor and main.tutor.opa_zahlt(k) else minf(60.0 + 12.0 * int(BAU[k][1]), 180.0)


## Ausbau einer Station auf Stufe n
func dauer_ausbau(n: int) -> float:
	return 30.0 * n + 30.0


func _flaeche(nm: String) -> Array:
	return LP.HALLEN[nm] if LP.HALLEN.has(nm) else LP.PLAN[nm]


## Grundfläche der Baustelle: [Transform (Mitte, vorn -Z), Breite, Tiefe]
func _grund(k: String) -> Array:
	if k.begins_with("st:"):
		var d: Node3D = main.stationen.tische[k.substr(3)].deko
		return [d.global_transform.orthonormalized() * Transform3D(Basis(), Vector3(-0.6, 0, -0.1)), 5.9, 2.9]
	var e := _flaeche(BAU[k][3][0])
	return [Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), Vector3(e[0], 0, e[1])), float(e[3]), float(e[4])]


func titel(k: String) -> String:
	return str(main.BUILDINGS[k.substr(3)].name) if k.begins_with("st:") else str(BAU[k][0])


## Ziel des Tutorials: Baustelle, die dafür erst fertig werden muss ("" = steht)
func fehlt(zielname: String) -> String:
	var k: String = TUT.get(zielname, "")
	return k if k != "" and not steht(k) else ""


func tut_satz(k: String) -> String:
	if offen().has(k):
		return "Der Baumeister baut: %s. Hämmer mit [E] mit, dann geht es schneller!" % tr(titel(k))
	if int(BAU[k][1]) > main.probe.grenze():
		return "Das gibt es im ganzen Spiel: %s." % tr(titel(k))
	if main.unlocked_zone < int(BAU[k][1]):
		return "Hier kommt später etwas hin: %s. Hack weiter bis Zone %d!" % [tr(titel(k)), BAU[k][1]]
	if main.money < preis(k):
		return "Als Nächstes bauen wir: %s. Hack und verkauf Holz, bis du %s Geld hast." % [tr(titel(k)), main.fmt(preis(k))]
	return "Das Geld reicht! Drück [E] an der Bautafel, dann entsteht hier: %s." % tr(titel(k))


func tafel_ort(k: String) -> Vector3:
	var g := _grund(k)
	return (g[0] as Transform3D) * _tafel_lokal(g)


func _tafel_lokal(g: Array) -> Vector3:
	return Vector3(clampf(-g[1] * 0.5 + 2.0, -9.0, 0.0), 0, -g[2] * 0.5 - 0.1)


# ---------------------------------------------------------------- Host

## Neue Welt: alles leer. Welt von vor Update 149: was zu den schon geschafften Zonen gehört, steht.
func _migrieren() -> void:
	if main.prog.has("gebaut"):
		return
	var d := {}
	for k in BAU:
		if int(BAU[k][1]) < main.unlocked_zone:
			d[k] = true
	main.prog["gebaut"] = d
	main.prog["baustelle"] = {}


@rpc("any_peer", "call_local", "reliable")
func req_bauen(k: String, beim_chef := false) -> void:
	if not multiplayer.is_server() or not BAU.has(k) or steht(k) or offen().has(k) or main.unlocked_zone < int(BAU[k][1]):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not beim_chef and main._flat(p.global_position).distance_to(main._flat(tafel_ort(k))) > 12.0 \
			or beim_chef and (not k in dran() or main._flat(p.global_position).distance_to(LP.MITTE) > LP.AUSSEN_R + 20.0):  # Runde 224: bestellt beim Baumeister, überall im Camp
		return
	if main.money < preis(k):
		main._tell(s, main.geld_fehlt(preis(k)))
		return
	main.money -= preis(k)
	beginnen(k, dauer(k), main._pname(s))


## Host: Baustelle einrichten (Geld ist schon weg)
func beginnen(k: String, sek: float, wer: String) -> void:
	if not main.prog.has("baustelle"):
		main.prog["baustelle"] = {}
	main.prog.baustelle[k] = [sek, sek, wer]
	main._send_team(0, "%s lässt bauen: %s" % [wer, titel(k)])
	los_fx.rpc(k)


@rpc("any_peer", "call_local", "unreliable")
func req_hau(k: String) -> void:
	if not multiplayer.is_server() or not offen().has(k):
		return
	var s: int = main._sender()
	var p = main._player(s)
	var g := _grund(k)
	var jetzt := Time.get_ticks_msec()
	if p == null or jetzt - int(schlag_ms.get(s, 0)) < SCHLAG_MS or main._flat(p.global_position).distance_to(main._flat(g[0].origin)) > maxf(g[1], g[2]) * 0.5 + 6.0:
		return
	schlag_ms[s] = jetzt
	offen()[k][0] = float(offen()[k][0]) - SCHLAG
	stand.rpc(k, offen()[k][0])


@rpc("authority", "call_remote", "unreliable")
func stand(k: String, rest: float) -> void:
	if offen().has(k):
		offen()[k][0] = rest


func _host(delta: float) -> void:
	_migrieren()
	if main.unlocked_zone == main.FAB_ZONE and main.weapon_level == 0 and not main.prog.has("waffe_da") and zonen_teil(main.FAB_ZONE) >= WAFFE_AB:
		main.prog["waffe_da"] = 1
		main.notify.rpc("NEU: In der Schmiede gibt es jetzt die erste Waffe gegen freche Affen!")
	for k in offen().keys():
		var b: Array = offen()[k]
		b[0] = float(b[0]) - delta
		if b[0] <= 0.0:
			_fertigstellen(k)
	stand_t -= delta
	if stand_t <= 0.0:
		stand_t = 3.0
		if multiplayer.get_peers().size() > 0:
			for k in offen():
				stand.rpc(k, offen()[k][0])


func _fertigstellen(k: String) -> void:
	main.prog.baustelle.erase(k)
	var n := 0
	if k.begins_with("st:"):
		var st := k.substr(3)
		if not main.stationen.KAT_ST.has(st):
			return
		n = mini(main.stationen.stufe(st) + 1, main.stationen.MAX_STUFE)
		main.stationen.migrieren()
		main.prog.st_lvl[st] = n
		main._fill_racks()
		main._send_team(0, "%s ist jetzt Stufe %d!" % [titel(k), n])
	else:
		main.prog.gebaut[k] = true
		main._send_team(0, "Fertig gebaut: %s!" % titel(k))
	fertig_fx.rpc(k, n)


## Kreativ-Modus: alles steht sofort
func alles_bauen() -> void:
	for k in BAU:
		if not steht(k):
			main.prog.gebaut[k] = true
			main.prog.baustelle.erase(k)
			_aufdecken(k)
	for k in offen():
		offen()[k][0] = 0.0
	_flaechen()
	main.schilder.setzen()
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Bei allen

@rpc("authority", "call_local", "reliable")
func los_fx(k: String) -> void:
	acc = 0.0
	if not headless:
		var o := tafel_ort(k)
		main.play_sfx("kasse", o)
		main.play_sfx("schwung", o, -7.0, 0.8)


@rpc("authority", "call_local", "reliable")
func fertig_fx(k: String, n: int) -> void:
	if offen().has(k):
		main.prog.baustelle.erase(k)
	if n == 0:
		if not main.prog.has("gebaut"):
			main.prog["gebaut"] = {}
		main.prog.gebaut[k] = true
		main.funktionen.richtfest.fertig(k)
		main.funktionen.bauamt.fertig(k)
	else:
		if not main.prog.has("st_lvl"):
			main.prog["st_lvl"] = {}
		main.prog.st_lvl[k.substr(3)] = n
		main.stationen.auffrischen()
	_flaechen()
	main.schilder.setzen()
	_weg(k)
	if headless:
		_aufdecken(k)
		return
	filme.append([k, n])
	if filme.size() > 4:
		_aufdecken(filme.pop_front()[0])
	var g := _grund(k)
	var o: Vector3 = g[0].origin
	var lp = main.local_player
	if lp and is_instance_valid(lp) and lp.global_position.distance_to(o) > FILM_NAH:
		_aufdecken(k)  # weit weg: steht schon, die Szene kommt, wenn man wieder vorbeischaut. "Fertig gebaut" hat der Host schon allen gesagt


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	if main.menue_camp:
		_menue_ende()
	if multiplayer.is_server():
		_host(delta)
	else:
		for k in offen():
			offen()[k][0] = maxf(0.0, float(offen()[k][0]) - delta)
	if alle and offen().is_empty() and stellen.is_empty() and filme.is_empty():
		return
	acc -= delta
	if acc <= 0.0:
		acc = 0.4
		_abgleich()
	if not stapel.is_empty():
		_gang(GANG_US)
	else:
		suche_in -= delta
		if suche_in <= 0.0:
			suche_nr += 1
			suche_in = 1.0 if suche_nr < 12 else 10.0  # am Anfang entsteht das Camp noch, später kommen nur selten Orte dazu
			_verstecken()
	if headless:
		return
	for k in stellen:
		if stellen[k].art == "bau":
			_bau_bild(k, stellen[k], delta)
	if not filme.is_empty():
		_film_versuch()


func _flaechen() -> void:
	flaechen_nr += 1
	zu_flaechen = []
	for k in BAU:
		if not steht(k):
			for nm in BAU[k][3]:
				zu_flaechen.append([_flaeche(nm), k])


## Plätze, die erst in späteren Zonen dazukommen, sind bis dahin Wiese statt Kies (im Hintergrund gemalt, damit nichts ruckelt)
func _wiese() -> void:
	if headless or alle:
		return
	var ohne: Array = name_zu.keys().filter(func(nm): return not steht(name_zu[nm]) and main.unlocked_zone < int(BAU[name_zu[nm]][1]))
	ohne.append_array(main.funktionen.spass_zu() if main.funktionen else [])  # Update 169
	if main.draussen == null or main.draussen.megawelt.laube == null:
		ohne.append("BlattLaube")
	var plan: Dictionary = LP.PLAN.duplicate(true)
	wiese_aufgaben = wiese_aufgaben.filter(func(a): return not WorkerThreadPool.is_task_completed(a) or WorkerThreadPool.wait_for_task_completion(a) != OK)  # Fertige abholen
	wiese_aufgaben.append(WorkerThreadPool.add_task(func():
		var bild: Image = LP.maske_bild(ohne, plan)
		(func(): main.boden_mat.set_shader_parameter("lager", ImageTexture.create_from_image(bild))).call_deferred()))


## Nicht abgeholte Aufgaben lassen Godot beim Beenden abstürzen (die Funktion darin lebt länger als die Skript-Sprache)
var wiese_aufgaben: Array[int] = []
func _exit_tree() -> void:
	for a in wiese_aufgaben:
		WorkerThreadPool.wait_for_task_completion(a)
	wiese_aufgaben.clear()


## Freie Bauplätze, die gerade eine Tafel haben: die nächsten aus BAU. Worauf Lumi gerade wartet, ist immer dabei.
func dran() -> Array:
	var frei: Array = BAU.keys().filter(func(k): return not steht(k) and not offen().has(k) and main.unlocked_zone >= int(BAU[k][1]) and not (k == "freunde" and allein()) and not _spaeter(k))
	frei.sort_custom(func(a, b): return int(BAU[a][1]) * 100 + BAU.keys().find(a) < int(BAU[b][1]) * 100 + BAU.keys().find(b))
	var lumi: String = main.tutor.bau_k if main.tutor else ""
	if lumi in frei:
		frei.erase(lumi)
		frei.push_front(lumi)
	var spass := frei.filter(func(k): return k in SPASS)  # vv-mitte: eine Tafel extra, damit das Nützliche nie warten muss
	var ernst := offen().keys().filter(func(k): return not k in SPASS).size()
	return frei.filter(func(k): return not k in SPASS).slice(0, maxi(0, TAFELN - ernst)) + spass.slice(0, 1 if offen().size() == ernst else 0)


## So weit ist man in Zone z auf dem Weg zur nächsten: 0 = gerade geöffnet, 1 = das Level reicht (ab Runde 2 stehen die Gebäude schon)
func zonen_teil(z: int, echt := false) -> float:  # echt = auch wenn für eine Prüfung alles steht
	if alle and not echt or main.season >= 2 or main.unlocked_zone > z:
		return 1.0
	if main.unlocked_zone < z:
		return 0.0
	var lv: int = int(main.prog.get("lvl", 0))
	var ab: int = main.lvl_fuer_zone(z)
	return (lv + 1 - ab + float(main.prog.get("xp", 0.0)) / main.xp_need(lv)) / (main.lvl_fuer_zone(z + 1) - ab)


## Update 178: In Zone 4 wartet man lange auf das Level. Darum kommt mit jedem Stück Erfahrung ein weiterer Bauplatz. Update 197: in Zone 3 auch
func _spaeter(k: String) -> bool:
	var z := int(BAU[k][1])
	if main.unlocked_zone != z or not z in STAFFEL:
		return false
	var alle_hier: Array = BAU.keys().filter(func(x): return int(BAU[x][1]) == z)
	return zonen_teil(z) < float(alle_hier.find(k) - 1) / (alle_hier.size() - 1)  # die ersten zwei sofort


## Freunde-Hütten kommen, sobald ein Freund da war (spätestens in Zone 4)
func allein() -> bool:
	return main.unlocked_zone < 4 and main.stats.size() < 2 and main.players_node.get_child_count() < 2


## Was man in einer frisch geöffneten Zone als Nächstes bauen kann
func neu_satz(z: int) -> String:
	var n: Array = BAU.keys().filter(func(k): return int(BAU[k][1]) == z).slice(0, 2).map(func(k): return BAU[k][0])
	return "Neue Bauplätze im Camp: %s und %s. Danach kommt mehr." % n if n.size() == 2 else ("Neuer Bauplatz im Camp: %s." % n[0] if n.size() == 1 else "")


## Welche Tafeln und Baustellen stehen gerade in der Welt?
func _abgleich() -> void:
	if zu_flaechen.is_empty() or letzte_zone != main.unlocked_zone:
		wiese_neu = wiese_neu or letzte_zone != main.unlocked_zone
		letzte_zone = main.unlocked_zone
		_flaechen()
		main.schilder.setzen()
	if wiese_neu:
		wiese_neu = false
		_wiese()
	var soll := {}
	for k in offen():
		soll[k] = "bau"
	for k in dran():
		soll[k] = "leer"
	for k in stellen.keys():
		if soll.get(k, "") != stellen[k].art:
			_weg(k)
	for k in soll:
		if not stellen.has(k):
			stellen[k] = _neu(k, soll[k])
		if stellen[k].has("preis"):  # Opa zahlt nur, so lange man übt
			var was: String = main.fmt(preis(k)) + " " + tr("Geld") if preis(k) > 0.0 else tr("Opa zahlt!")
			if stellen[k].preis.text != was:
				_text(stellen[k].preis, was, 2.0, 0.38)
	if not main.film.an:  # steht schon, aber ohne eigenes fertig_fx (Kreativ-Modus beim Mitspieler): aufdecken
		for k in versteckt.keys():
			if steht(k) and not filme.any(func(e): return e[0] == k):
				_flaechen()
				_aufdecken(k)
				main.schilder.setzen()
	_bock()


## Sägebock mit Kasse: hier verkauft man, bis die Sägemühle steht
func _bock() -> void:
	var da := not steht("muehle")
	if da and bock == null:
		for kr in main.kreise.liste:
			if kr.id == "muehle":
				bock = Node3D.new()
				bock.name = "Saegebock"
				bock.set_meta("baustelle", true)  # steht auf dem leeren Platz der Sägemühle
				main.add_child(bock)
				bock.global_transform = Transform3D(Basis(Vector3.UP, kr.ry), kr.pos) * Transform3D(Basis(), Vector3(-0.8, 0, main.kreise.R + 1.4))
				_teil(bock, "Saegebock")
				_klotz(bock, Vector3(5.6, 1.4, 1.6), Vector3(0.9, 0.7, 0))
	elif not da and bock:
		bock.queue_free()
		bock = null


# ---------------------------------------------------------------- Verstecken und Aufdecken

## Alles, was auf einem leeren Platz steht, ist unsichtbar, ohne Kollision und still.
## Update 158: der Gang durch alle Knoten lief in einem Bild (200 bis 350 ms, alle 10 s ein Ruckler). Jetzt GANG_US je Bild.
const GANG_US := 700
var stapel: Array = []      # [Knoten, Tiefe], die in diesem Gang noch dran sind
var orte_neu := {}
var feste_orte := {}        # Stationen: haben ihren eigenen Platz
var zu_rand := Rect2()      # Rechteck um alle leeren Plätze: was weiter weg steht, braucht keine Prüfung
var flaechen_nr := 0


func _verstecken() -> void:
	if zu_flaechen.is_empty():
		return
	feste_orte = {}
	for n in main.station_nodes.values():
		feste_orte[n] = true
	zu_rand = Rect2(Vector2(zu_flaechen[0][0][0], zu_flaechen[0][0][1]), Vector2.ZERO)
	for f in zu_flaechen:
		var r: float = Vector2(f[0][3], f[0][4]).length() + 1.0
		zu_rand = zu_rand.merge(Rect2(f[0][0] - r, f[0][1] - r, r * 2.0, r * 2.0))
	orte_neu = {}
	stapel = []
	for c in main.get_children():
		stapel.append([c, 0])
	if suche_nr <= 1:
		_gang(1000000000)  # beim Laden ganz, da sieht man es noch nicht


func _gang(us: int) -> void:
	var ende := Time.get_ticks_usec() + us
	while not stapel.is_empty() and Time.get_ticks_usec() < ende:
		var e: Array = stapel.pop_back()
		if is_instance_valid(e[0]) and _pruefen(e[0]) and int(e[1]) < 4:
			for c in (e[0] as Node).get_children():
				stapel.append([c, int(e[1]) + 1])
	if not stapel.is_empty():
		return
	orte = orte_neu
	for c in main.get_children():
		if c is MultiMeshInstance3D and c.has_meta("camp_mm") and c.multimesh and int(c.get_meta("kurz_nr", -1)) != flaechen_nr:
			c.set_meta("kurz_nr", flaechen_nr)
			_deko_kuerzen(c)


## Einen Knoten prüfen. true = die Kinder sind auch noch dran
func _pruefen(c: Node) -> bool:
	if c == main.players_node or c == self or c is CanvasLayer or c is Control or c is Camera3D or c is MultiMeshInstance3D or c == main.sun or c.has_meta("baustelle"):
		return false
	if c is Node3D:
		var p: Vector3 = c.global_position
		var lief: bool = orte.has(c) and (orte[c] as Vector3).distance_to(p) > 0.05
		orte_neu[c] = p
		var k := _platz_von(p) if p != Vector3.ZERO and zu_rand.has_point(Vector2(p.x, p.z)) else ""
		if k != "":
			if lief:
				_zeigen_wieder(k, c)
			else:
				_weg_damit(k, c)
			return false
		if feste_orte.has(c) or (p != Vector3.ZERO and name_zu.has(str(c.name))):
			return false
	return true


func _platz_von(p: Vector3) -> String:
	for f in zu_flaechen:
		if LP._drin(f[0], p, 0.4):
			return f[1]
	return ""


func _weg_damit(k: String, n: Node3D) -> void:
	if not versteckt.has(k):
		versteckt[k] = {}
		kollision[k] = {}
	if n.visible:
		versteckt[k][n] = true
		n.visible = false
	var kinder: Array = n.find_children("*", "CollisionObject3D", true, false)
	if n is CollisionObject3D:
		kinder.append(n)
	for c in kinder:
		if c.collision_layer != 0:
			kollision[k][c] = c.collision_layer
			c.collision_layer = 0
	for a in n.find_children("*", "AudioStreamPlayer3D", true, false):
		a.stream_paused = true


func _zeigen_wieder(k: String, n: Node3D) -> void:
	if versteckt.get(k, {}).has(n):
		n.visible = true
		versteckt[k].erase(n)


## Zaun, Kisten und Laternen des Viertels: Stücke auf leeren Plätzen auf null schrumpfen (xfs = echte Plätze)
func _deko_kuerzen(c: MultiMeshInstance3D) -> void:
	var xfs: Array = c.get_meta("xfs", [])
	for i in mini(xfs.size(), c.multimesh.instance_count):
		var xf: Transform3D = xfs[i]
		if zu_bei(c.global_transform * xf.origin, 0.1):
			xf = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin)
		c.multimesh.set_instance_transform(i, xf)


## Fertig: alles wieder da, wie es gehört
func _aufdecken(k: String) -> void:
	for n in versteckt.get(k, {}):
		if is_instance_valid(n):
			n.visible = true
			for a in n.find_children("*", "AudioStreamPlayer3D", true, false):
				a.stream_paused = false
	for c in kollision.get(k, {}):
		if is_instance_valid(c):
			c.collision_layer = kollision[k][c]
	versteckt.erase(k)
	kollision.erase(k)
	for c in main.get_children():
		if c is MultiMeshInstance3D and c.has_meta("camp_mm") and c.multimesh:
			_deko_kuerzen(c)
	var lp = main.local_player
	if lp and is_instance_valid(lp) and BAU.has(k) and LP._drin(_flaeche(BAU[k][3][0]), lp.global_position, 0.3):
		lp.global_position = _grund(k)[0] * Vector3(0, 0.3, -float(_grund(k)[2]) * 0.5 - 2.0)  # nicht in der neuen Wand stecken


# ---------------------------------------------------------------- Aussehen

func _teil(n: Node3D, mesh: String, pos := Vector3.ZERO, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.position = pos
	mi.rotation.y = ry
	n.add_child(mi)
	return mi


func _klotz(n: Node3D, groesse: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = groesse
	cs.shape = bs
	b.add_child(cs)
	b.position = pos
	n.add_child(b)


func _schrift(n: Node3D, text: String, pos: Vector3, breit: float, hoch: float, farbe := Color(0.22, 0.11, 0.03)) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.set_meta("schrift_frei", true)
	l.font_size = 72
	l.outline_size = 0
	l.modulate = farbe
	l.line_spacing = -6.0
	l.position = pos
	l.rotation.y = PI
	l.visibility_range_end = 45.0
	n.add_child(l)
	_text(l, text, breit, hoch)
	return l


func _text(l: Label3D, text: String, breit: float, hoch: float) -> void:
	l.text = text
	if main.font_bold == null:
		return
	var w := 1.0
	var zeilen := tr(text).split("\n")
	for z in zeilen:
		w = maxf(w, main.font_bold.get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x)
	l.pixel_size = minf(breit / w, hoch / (zeilen.size() * 84.0))


func _neu(k: String, art: String) -> Dictionary:
	var g := _grund(k)
	var n := Node3D.new()
	n.name = "Baustelle_" + k.replace(":", "_")
	n.set_meta("baustelle", true)
	main.add_child(n)
	n.global_transform = g[0]
	var s := {"n": n, "art": art, "g": g, "anzeige": 0.0, "schlag": 0.0}
	var b: float = g[1]
	var t: float = g[2]
	var tl := _tafel_lokal(g)
	var tafel := Node3D.new()
	tafel.position = tl
	n.add_child(tafel)
	s["tafel"] = tafel
	_klotz(tafel, Vector3(2.7, 2.6, 0.3), Vector3(0, 1.3, 0))
	if art == "leer":
		main.interact.add(tafel, ["bst", k], {"prio": 1, "r": 4.5, "gr": Vector3(2.8, 2.9, 0.6)})
	else:
		main.interact.add(n, ["bst", k], {"prio": 1, "r": maxf(b, t) * 0.5 + 4.0, "gr": Vector3(b, 3.4, t), "drin": BAU.has(k)})  # Update 201: auch wer drinnen steht, kann mithämmern
	if headless:
		return s
	_teil(tafel, "Bautafel")
	_schrift(tafel, titel(k), Vector3(0, 1.98, -0.112), 2.0, 0.36)
	if art == "leer":
		_schrift(tafel, str(BAU[k][4]), Vector3(0, 1.64, -0.112), 2.0, 0.22, Color(0.35, 0.22, 0.1))
		s["preis"] = _schrift(tafel, "", Vector3(0, 1.26, -0.112), 2.0, 0.38, Color(0.12, 0.42, 0.1))
		_absperrung(n, b, t, tl)
		var xb := []  # Update 159: Balken zeigen, wie groß das Haus wird
		for r in [[b - 1.6, t * 0.5 - 0.8, 0.0], [t - 1.6, b * 0.5 - 0.8, PI / 2]]:
			for i in int(r[0]):
				for q in [-1.0, 1.0]:
					xb.append(Transform3D(Basis(Vector3.UP, r[2]), Vector3.ZERO) * Transform3D(Basis(), Vector3((i + 0.5) * float(r[0]) / int(r[0]) - float(r[0]) * 0.5, 0, float(r[1]) * q)))
		if b > 4.0 and t > 3.0:
			_viele(n, "Grundbalken", xb)
		if b > 6.0 and t > 5.0:
			_teil(n, "BauEcke", Vector3(b * 0.5 - 2.9, 0, t * 0.5 - 2.3), 0.3)
		return s
	s["prozent"] = _schrift(tafel, "0 %", Vector3(0, 1.3, -0.112), 2.0, 0.4, Color(0.75, 0.3, 0.05))
	var leer := _balken(tafel, Vector3(2.0, 0.17, 0.02), Vector3(0, 1.62, -0.11), Color(0.35, 0.26, 0.17))
	leer.name = "Leer"
	s["balken"] = _balken(tafel, Vector3(1.0, 0.13, 0.02), Vector3(0, 1.62, -0.125), Color(1.0, 0.6, 0.12))
	s["puppe"] = _puppe(k)
	_geruest(s, b, t)
	_teil(n, "Baumaterial", Vector3(clampf(tl.x + 3.4, -b * 0.5 + 4.4, b * 0.5 - 1.2), 0, -t * 0.5 - 0.9), 0.15) if b > 5.0 else null
	s["leute"] = []
	_arbeiter(s, "affe", Vector3(s.vorn.x + s.breit * 0.5 + 0.15, 0, 0.0), PI / 2, 0)
	if b > 9.0:
		_saeger(s, Vector3(b * 0.5 - 1.7, 0, -t * 0.5 - 1.35))
	if b > 7.0:
		_traeger(s, tl.x + 4.4, b * 0.5 - (3.6 if b > 9.0 else 0.6), -t * 0.5 - 0.35)
	_modell(s, tafel)
	return s


func _balken(n: Node3D, groesse: Vector3, pos: Vector3, farbe: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = groesse
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = farbe
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return mi


## Leerer Bauplatz: Pflöcke mit Wimpel-Seil rundherum, vorn an der Tafel offen
func _absperrung(n: Node3D, b: float, t: float, tl: Vector3) -> void:
	var ecken := [Vector3(tl.x + 1.5, 0, -t * 0.5), Vector3(b * 0.5, 0, -t * 0.5), Vector3(b * 0.5, 0, t * 0.5), Vector3(-b * 0.5, 0, t * 0.5), Vector3(-b * 0.5, 0, -t * 0.5)]
	var xs := []
	var xp := [Transform3D(Basis(), ecken[0])]
	for i in 4:
		var von: Vector3 = ecken[i]
		var weg: Vector3 = ecken[i + 1] - von
		var m := maxi(1, roundi(weg.length() / 2.6))
		for j in m:
			var a := von + weg * (float(j) / m)
			var e := von + weg * (float(j + 1) / m)
			xp.append(Transform3D(Basis(), e))
			for h in 2:  # hängt in der Mitte durch
				var c := (a + e) * 0.5 + Vector3(0, -0.12, 0)
				var p0 := a if h == 0 else c
				var p1 := c if h == 0 else e
				var d := p1 - p0
				xs.append(Transform3D(Basis(d.normalized() * d.length(), Vector3.UP, d.normalized().cross(Vector3.UP)), (p0 + p1) * 0.5 + Vector3(0, 0.78, 0)))
	_viele(n, "Pflock", xp)
	_viele(n, "Seil", xs)


func _viele(n: Node3D, mesh: String, xfs: Array) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh(GLB, mesh)
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	mi.multimesh = mm
	mi.visibility_range_end = NAH
	n.add_child(mi)
	return mi


## Gerüst rundherum, Stockwerk für Stockwerk (die Vorderseite unten bleibt offen)
func _geruest(s: Dictionary, b: float, t: float) -> void:
	var stock := clampi(ceili(float(s.puppe.hoch) / 2.1), 1, 4)
	s["stock"] = []
	var mitte := Vector3.ZERO
	var mass: AABB = s.puppe.mass
	if mass.size != Vector3.ZERO:   # kleiner Stand, kleines Gerüst
		b = clampf(mass.size.x + 1.4, 2.0, b)
		t = clampf(mass.size.z + 1.4, 2.0, t)
		mitte = Vector3(mass.get_center().x, 0, mass.get_center().z)
	s["vorn"] = mitte + Vector3(0, 0, -t * 0.5 - 0.3)   # hier hämmern sie
	s["breit"] = b
	for l in stock:
		var xf := []
		for seite in 4:
			var laengs: bool = seite % 2 == 0
			var lang := b if laengs else t - 1.0
			var m := maxi(1, roundi(lang / 2.5))
			for i in m:
				if seite == 0 and l == 0 and m > 1:
					continue
				var x := (float(i) + 0.5) / m * lang - lang * 0.5
				var pos: Vector3 = [Vector3(x, 0, -t * 0.5 + 0.1), Vector3(b * 0.5 - 0.1, 0, x), Vector3(x, 0, t * 0.5 - 0.1), Vector3(-b * 0.5 + 0.1, 0, x)][seite]
				xf.append(Transform3D(Basis(Vector3.UP, [0.0, -PI / 2, PI, PI / 2][seite]) * Basis.from_scale(Vector3(lang / m / 2.4, 1, 0.75)), mitte + pos + Vector3(0, l * 2.1, 0)))
		var st := Node3D.new()
		s.n.add_child(st)
		_viele(st, "Geruest", xf)
		st.visible = false
		s.stock.append(st)
	s["leiter"] = _teil(s.n, "Leiter", mitte + Vector3(b * 0.5 + 0.35, 0, t * 0.2), PI / 2)
	s.leiter.rotation.z = 0.12


## Handwerker am Sägebock: die Säge geht durch den Stamm, der für das Bestellte gebraucht wird
func _saeger(s: Dictionary, pos: Vector3) -> void:
	var o := Node3D.new()
	o.position = pos
	s.n.add_child(o)
	for e in ["Saegeplatz", "Saege"]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh("res://models/funde.glb", e)
		mi.visibility_range_end = NAH
		o.add_child(mi)
	var blatt: Node3D = o.get_child(1)
	blatt.position = Vector3(0.12, 0.86, 0)
	blatt.rotation.y = -PI / 2
	_arbeiter(s, "holz", pos + Vector3(0.05, 0, 0.95), 0.0, 5)
	var f: Dictionary = s.leute[-1]
	f["rolle"] = "saege"
	f["blatt"] = blatt
	(f.arm_r as Node3D).get_child((f.arm_r as Node3D).get_child_count() - 1).visible = false  # hat die Säge in der Hand


## Einer trägt Bretter vom Stapel zum Gerüst und geht leer zurück
func _traeger(s: Dictionary, von: float, bis: float, z: float) -> void:
	if bis - von < 2.0:
		return
	_arbeiter(s, "holz", Vector3(von, 0, z - 0.9), -PI / 2, 7)
	var f: Dictionary = s.leute[-1]
	f["rolle"] = "trag"
	f["von"] = von
	f["bis"] = bis
	var last := MeshInstance3D.new()
	last.mesh = main.glb_mesh("res://models/funde.glb", "Brettlast")
	last.position = Vector3(-0.32, 1.22, 0.0)
	(f.k as Node3D).add_child(last)
	f["last"] = last
	(f.arm_r as Node3D).get_child((f.arm_r as Node3D).get_child_count() - 1).visible = false


## Kleines Holzmodell vom Bestellten auf der Bautafel (ein Netz, ein Material)
const MODELL_GR := 1.5
static var modell_stoff: StandardMaterial3D
func _modell(s: Dictionary, tafel: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inv: Transform3D = (s.puppe.n as Node3D).global_transform.affine_inverse()
	for band in s.puppe.baender:
		for mi in band.get_children():
			for i in mi.mesh.get_surface_count():
				st.append_from(mi.mesh, i, inv * mi.global_transform)
	var netz: ArrayMesh = st.commit()
	if netz == null or netz.get_surface_count() == 0:
		return
	if modell_stoff == null:
		modell_stoff = StandardMaterial3D.new()
		modell_stoff.albedo_color = Color(0.98, 0.76, 0.46)
		modell_stoff.albedo_texture = load("res://textures/mix_holz_glatt.png")
		modell_stoff.uv1_triplanar = true
		modell_stoff.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		modell_stoff.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		modell_stoff.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var b := netz.get_aabb()
	var g := MODELL_GR / maxf(b.size.x, maxf(b.size.y, b.size.z))
	var dreh := Node3D.new()
	dreh.position = Vector3(0, 3.5, 0)  # über dem Dach der Tafel
	tafel.add_child(dreh)
	main.funktionen.rolle(dreh, 0.85, 0.08, Vector3(0, -0.04, 0), Color(0.5, 0.3, 0.17), 14)
	main.funktionen.rolle(dreh, 0.1, 0.8, Vector3(0, -0.48, 0), Color(0.4, 0.24, 0.13), 6)
	var mi := MeshInstance3D.new()
	mi.mesh = netz
	mi.material_override = modell_stoff
	mi.scale = Vector3.ONE * g
	mi.position = -Vector3(b.get_center().x, b.position.y, b.get_center().z) * g
	mi.visibility_range_end = 60.0
	dreh.add_child(mi)
	s["modell"] = dreh


## Sägen und Tragen, statt nur zu hämmern. true = erledigt
func _handwerk(fg: Dictionary, delta: float, weit: float) -> bool:
	var vor: float = fg.phase
	match fg.get("rolle", ""):
		"saege":
			fg.phase = vor + delta * 5.0
			var zug := sin(fg.phase)
			(fg.blatt as Node3D).position.z = 0.1 + zug * 0.22
			(fg.arm_r as Node3D).rotation.x = 1.05 - zug * 0.35
			(fg.arm_l as Node3D).rotation.x = 0.9
			(fg.k as Node3D).rotation.x = -0.12 - zug * 0.06
			if int(vor / TAU) != int(fg.phase / TAU) and weit < 24.0:
				var p: Vector3 = (fg.blatt as Node3D).global_position
				main.chips(p, Color(0.95, 0.8, 0.5), 3)
				main.play_sfx("klack", p, -16.0, 0.6)
			return true
		"trag":
			var weg: float = fg.bis - fg.von
			fg.phase = vor + delta * 1.1
			var t := fmod(fg.phase, weg * 2.0)
			var hin := t < weg
			(fg.n as Node3D).position.x = fg.von + (t if hin else weg * 2.0 - t)
			(fg.n as Node3D).rotation.y = -PI / 2 if hin else PI / 2
			(fg.last as Node3D).visible = hin
			var s := sin(fg.phase * 7.0)
			(fg.arm_l as Node3D).rotation.x = 2.5 if hin else -s * 0.5
			(fg.arm_r as Node3D).rotation.x = s * 0.5
			(fg.k as Node3D).position.y = absf(s) * 0.04
			if fg.has("bein_l"):
				(fg.bein_l as Node3D).rotation.x = s * 0.55
				(fg.bein_r as Node3D).rotation.x = -s * 0.55
			return true
	return false


func _arbeiter(s: Dictionary, art: String, pos: Vector3, ry: float, skin: int) -> void:
	var f := Figuren.bauen(main, s.n, art, pos + Vector3(0, float({"affe": 0.0}.get(art, 0.0)), 0), ry, skin)
	var helm := MeshInstance3D.new()
	helm.mesh = main.glb_mesh(GLB, "Bauhelm")
	helm.position = Vector3(0, 0.36, 0) if art == "affe" else Vector3(0, 0.27, 0)
	helm.scale = Vector3.ONE * (0.8 if art == "affe" else 0.95)
	(f.kopf as Node3D).add_child(helm)
	var h := MeshInstance3D.new()
	h.mesh = main.glb_mesh(GLB, "Hammer")
	Figuren.in_hand(f, "arm_r", h, Vector3(0, 0, -0.05), Vector3(-1.45, 0, 0))
	f["phase"] = randf() * TAU
	f["y"] = pos.y
	s.leute.append(f)


# ---------------------------------------------------------------- Das Gebäude wächst (Bänder von unten nach oben)

## Modelle, die auf der Baustelle entstehen: [Mesh, Weltlage, Vorbild]
func _vorbilder(k: String, stufe := 0) -> Array:
	var out := []
	if k.begins_with("st:"):
		var st := k.substr(3)
		var n: int = stufe if stufe > 0 else main.stationen.stufe(st) + 1
		var d: Transform3D = (main.stationen.tische[st].deko as Node3D).global_transform.orthonormalized()   # auf Stufe 1 ist die Wand klein
		if n >= 2 and n <= 5:
			out.append([main.glb_mesh(GLB, "An_%s%d" % [st, n]), d, null])
			out.append([main.glb_mesh(main.ausbau.GLB, main.ausbau.TEILE[st][n - 2][0]), d * Transform3D(Basis(), Vector3(main.ausbau.PLATZ_X[n - 2], 0, 0)), null])
		return out
	var haupt := _flaeche(BAU[k][3][0])
	var wurzeln: Array = versteckt.get(k, {}).keys()
	if stufe > 0:  # schon aufgedeckt (Film kommt später)
		wurzeln = s_wurzeln.get(k, wurzeln)
	else:
		s_wurzeln[k] = wurzeln
	for w in wurzeln:
		if not is_instance_valid(w) or not LP._drin(haupt, w.global_position, 0.5):
			continue
		var mis: Array = w.find_children("*", "MeshInstance3D", true, false)
		if w is MeshInstance3D:
			mis.append(w)
		for mi in mis:
			if mi.mesh == null or not _an(mi, w) or mi.get_aabb().size.length() < 0.25:
				continue
			out.append([mi.mesh, mi.global_transform, mi])
	return out


var s_wurzeln := {}        # Schlüssel -> versteckte Knoten beim Baubeginn


func _an(mi: Node3D, wurzel: Node3D) -> bool:
	if mi is VisualInstance3D and mi.layers == 0:
		return false   # Stufe 1: das große Haus gibt es noch nicht (stationswuchs.gd)
	var p: Node = mi
	while p != wurzel:
		if p is Node3D and not p.visible:
			return false
		p = p.get_parent()
	return true


## Der kleine Stand, solange von der Station noch nicht mehr dasteht (stationswuchs.gd), sonst null
func klein_stand(k: String) -> Node3D:
	var w: Node = main.funktionen.stationswuchs if main.funktionen else null
	return w.stand[k] if w and w.stand.has(k) and w.da.get(k, 0) == 1 else null


## Zerlegt die Vorbilder in Bänder: jedes Dreieck kommt nach seiner Höhe dran, so wachsen Wände vor dem Dach
func _puppe(k: String, stufe := 0) -> Dictionary:
	var wurzel := Node3D.new()
	wurzel.name = "Rohbau_" + k.replace(":", "_")
	wurzel.set_meta("baustelle", true)
	main.add_child(wurzel)
	var vor := _vorbilder(k, stufe)
	var box := AABB()
	var stand := klein_stand(k) if stufe <= 1 else null
	for v in vor:
		if stand and v[2] != null and not stand.is_ancestor_of(v[2]):
			continue   # Bretterstapel und Preistafel am Rand zählen nicht, sonst wird es wieder riesig
		var b: AABB = v[1] * (v[0] as Mesh).get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	var g := _grund(k)
	if box.size != Vector3.ZERO and not k.begins_with("st:"):   # was weit über den Bauplatz ragt, schickt die Filmkamera nicht in den Wald
		var feld: AABB = g[0] * AABB(Vector3(-g[1] * 0.5 - 1.5, -1.0, -g[2] * 0.5 - 1.5), Vector3(g[1] + 3.0, 40.0, g[2] + 3.0))
		box = box.intersection(feld) if box.intersects(feld) else box
	if box.size == Vector3.ZERO:
		box = AABB(g[0].origin - Vector3(g[1], 0, g[2]) * 0.4, Vector3(g[1] * 0.8, 3.0, g[2] * 0.8))
	var y0 := maxf(box.position.y, 0.0)
	var h := maxf(box.end.y - y0, 0.5)
	var baender := []
	for i in BAENDER:
		var n := Node3D.new()
		n.visible = false
		wurzel.add_child(n)
		baender.append(n)
	for v in vor:
		var netze := []
		netze.resize(BAENDER)
		var mesh: Mesh = v[0]
		for si in mesh.get_surface_count():
			var arr := preload("res://flaechen.gd").lies(mesh, si)
			if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
				continue
			var punkte: PackedVector3Array = (v[1] as Transform3D) * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var idx := PackedInt32Array()
			if arr[Mesh.ARRAY_INDEX] != null:
				idx = arr[Mesh.ARRAY_INDEX]
			else:
				idx.resize(punkte.size())
				for i in idx.size():
					idx[i] = i
			var teile := []
			for i in BAENDER:
				teile.append(PackedInt32Array())
			for i in range(0, idx.size() - 2, 3):
				var a := punkte[idx[i]].y
				var b2 := punkte[idx[i + 1]].y
				var c := punkte[idx[i + 2]].y
				var hoehe := (minf(a, minf(b2, c)) * 0.7 + maxf(a, maxf(b2, c)) * 0.3 - y0) / h
				var bi := clampi(int(hoehe * 1.25 * BAENDER), 0, BAENDER - 1)
				teile[bi].append(idx[i])
				teile[bi].append(idx[i + 1])
				teile[bi].append(idx[i + 2])
			var stoff: Material = (v[2] as MeshInstance3D).get_active_material(si) if v[2] != null else mesh.surface_get_material(si)
			for i in BAENDER:
				if teile[i].is_empty():
					continue
				if netze[i] == null:
					netze[i] = ArrayMesh.new()
				var a2 := arr.duplicate()
				a2[Mesh.ARRAY_INDEX] = teile[i]
				netze[i].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
				netze[i].surface_set_material(netze[i].get_surface_count() - 1, stoff)
		for i in BAENDER:
			if netze[i] != null:
				var mi := MeshInstance3D.new()
				mi.mesh = netze[i]
				baender[i].add_child(mi)
				mi.global_transform = v[1]
	# Update 225: so groß ist das Gebäude von seinem Platz aus gesehen, danach richtet sich das Gerüst
	var mass := AABB()
	for v in vor:
		if stand and v[2] != null and not stand.is_ancestor_of(v[2]):
			continue
		var m: AABB = (g[0] as Transform3D).affine_inverse() * v[1] * (v[0] as Mesh).get_aabb()
		mass = m if mass.size == Vector3.ZERO else mass.merge(m)
	return {"n": wurzel, "baender": baender, "box": box, "hoch": h, "an": 0, "mass": mass}


## f = 0..1: so viel vom Gebäude steht. Neue Stücke fallen von oben an ihren Platz.
func _puppe_stand(p: Dictionary, f: float, laut: bool) -> void:
	var soll := clampi(ceili(f * BAENDER), 0, BAENDER)
	for i in BAENDER:
		var b: Node3D = p.baender[i]
		if i < soll and not b.visible:
			b.visible = true
			if b.get_child_count() == 0:
				continue
			b.position.y = 0.9
			var tw := b.create_tween()
			tw.tween_property(b, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			if laut:
				var bx: AABB = p.box
				var o := Vector3(randf_range(bx.position.x, bx.end.x), bx.position.y + bx.size.y * float(i) / BAENDER, randf_range(bx.position.z, bx.end.z))
				tw.tween_callback(func():
					main.play_sfx("hammer", o, -10.0, randf_range(0.8, 1.1))
					main.chips(o, Color(0.8, 0.62, 0.4), 8))
		elif i >= soll:
			b.visible = false


func _bau_bild(k: String, s: Dictionary, delta: float, f := -1.0) -> void:
	var o: Vector3 = s.n.global_position
	var cam := get_viewport().get_camera_3d()
	var weit := cam.global_position.distance_to(o) if cam else 0.0
	if f < 0.0:
		var b: Array = offen().get(k, [0.0, 1.0])
		f = clampf(1.0 - float(b[0]) / maxf(float(b[1]), 1.0), 0.0, 1.0)
		if weit > NAH:
			return
		var pz := "%d %%" % int(f * 100.0)
		if s.prozent.text != pz:
			s.prozent.text = pz
		s.balken.scale.x = maxf(f, 0.01) * 1.96
		s.balken.position.x = 0.98 - f * 0.98
	_puppe_stand(s.puppe, f * 0.97, weit < 40.0)
	for i in s.stock.size():
		var da: bool = f * 1.5 >= float(i) / s.stock.size() and film_k in ["", k]   # Update 225: im Film steht kein Gerüst vom Nachbarn vor der Kamera
		if film_k != "" and not da:
			s.stock[i].visible = false
		if da and not s.stock[i].visible:
			s.stock[i].visible = true
			s.stock[i].scale.y = 0.05
			s.stock[i].create_tween().tween_property(s.stock[i], "scale:y", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if s.has("modell"):
		s.modell.rotation.y += delta * 0.5
	for fg in s.leute:
		if _handwerk(fg, delta, weit):
			continue
		var vor: float = fg.phase
		fg.phase = vor + delta * 7.5
		var schwung := sin(fg.phase)
		(fg.arm_r as Node3D).rotation.x = 1.35 + schwung * 0.85
		(fg.arm_l as Node3D).rotation.x = 0.7
		(fg.k as Node3D).rotation.x = -0.06 + schwung * 0.05
		if int(vor / TAU) != int(fg.phase / TAU) and weit < 32.0:
			var hp: Vector3 = (fg.n as Node3D).global_transform * Vector3(0.2, 1.1, -0.7)
			main.play_sfx("hammer", hp, -18.0, randf_range(0.9, 1.25))
			if weit < 20.0:
				main.chips(hp, Color(0.85, 0.68, 0.42), 3)


func _weg(k: String) -> void:
	if not stellen.has(k):
		return
	var s: Dictionary = stellen[k]
	stellen.erase(k)
	if s.has("puppe"):
		s.puppe.n.queue_free()
	s.n.queue_free()


# ---------------------------------------------------------------- [E]

func prompt(t: Array) -> String:
	var k: String = t[1]
	if offen().has(k):
		var b: Array = offen()[k]
		return "[E] Mithämmern   (%s: noch %d s)" % [tr(titel(k)), ceili(maxf(float(b[0]), 0.0))]
	if not BAU.has(k) or steht(k):
		return ""
	if main.money < preis(k):
		return "%s: es fehlen noch %s Geld" % [tr(titel(k)), main.fmt(preis(k) - main.money)]
	if preis(k) <= 0.0:
		return "[E] %s bauen lassen (Opa zahlt)" % tr(titel(k))
	return "[E] %s bauen lassen für %s" % [tr(titel(k)), main.fmt(preis(k))]


func use(t: Array) -> void:
	var k: String = t[1]
	if not offen().has(k):
		req_bauen.rpc_id(1, k)
		return
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(schlag_ms.get("ich", 0)) < SCHLAG_MS:
		return
	schlag_ms["ich"] = jetzt
	req_hau.rpc_id(1, k)
	main.local_player.hammer_t = 0.35
	var a: Vector3 = main.interact.anker
	var o: Vector3 = a if a != Vector3.INF else tafel_ort(k) + Vector3(0, 1.2, 0)
	main.play_sfx("hammer", o, -9.0, randf_range(0.9, 1.2))
	main.chips(o, Color(0.85, 0.68, 0.42), 6)


# ---------------------------------------------------------------- Filmszene

func _film_versuch() -> void:
	var lp = main.local_player
	if main.film.an or lp == null or not is_instance_valid(lp):
		return
	var k: String = filme[0][0]
	var g := _grund(k)
	if lp.global_position.distance_to(g[0].origin) > FILM_NAH:
		filme.append(filme.pop_front())
		return
	if not bool(main.cfg.get("filme", true)):
		filme.pop_front()
		_aufdecken(k)
		main.confetti_at(g[0].origin + Vector3(0, 4, 0))
		main.show_banner("FERTIG: " + tr(titel(k)).to_upper(), str(BAU[k][4]) if BAU.has(k) else "")
		return
	if not main.film.kann():
		return
	filme.pop_front()
	zeigen(k, g)


## Zeitraffer: das Gebäude wächst noch einmal in 3 Sekunden, das Gerüst fällt, Konfetti, Schild
func zeigen(k: String, g: Array) -> void:
	var stufe: int = main.stationen.stufe(k.substr(3)) if k.begins_with("st:") else 1
	if not versteckt.has(k):
		for w in s_wurzeln.get(k, []):
			if is_instance_valid(w):
				_weg_damit(k, w)
	var echte := []
	if k.begins_with("st:"):
		for nm in ["Teil%d" % stufe, "Anbau%d" % stufe]:
			var e: Node3D = (main.stationen.tische[k.substr(3)].deko as Node3D).get_node_or_null(nm)
			if e:
				e.visible = false
				echte.append(e)
	var s := {"n": Node3D.new(), "leute": [], "puppe": _puppe(k, stufe)}
	s.n.set_meta("baustelle", true)
	main.add_child(s.n)
	s.n.global_transform = g[0]
	_geruest(s, g[1], g[2])
	s.leute.append(main.funktionen.bauchef.figur(s.n, s.vorn - Vector3(s.breit * 0.25, 0, 0), PI))
	film_k = k
	_arbeiter(s, "affe", s.vorn + Vector3(s.breit * 0.2, 0, 0), PI, 0)
	var merk := {"zu": 0.0, "fertig": false}
	var tick := func(t: float) -> void:
		var d: float = t - merk.zu
		merk.zu = t
		_bau_bild(k, s, d * 1.5, clampf(0.12 + t / 3.2, 0.0, 1.0) if t < 3.2 else 1.04)
		if t > 3.3 and not merk.fertig:
			merk.fertig = true
			_geruest_faellt(s)
			var bx: AABB = s.puppe.box
			main.ausbau._wumms(Vector3(bx.get_center().x, 0.1, bx.get_center().z), maxf(bx.size.x, bx.size.z))
			main.confetti_at(bx.get_center() + Vector3(0, bx.size.y * 0.5 + 1.0, 0))
			main.play_sfx("fanfare", null, -4.0)
			for fg in s.leute:
				(fg.k as Node3D).create_tween().set_loops(4).tween_property(fg.k, "position:y", 0.35, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var ende := func() -> void:
		film_k = ""
		s.puppe.n.queue_free()
		s.n.queue_free()
		for e in echte:
			if is_instance_valid(e):
				e.visible = true
		_aufdecken(k)
	var unter := "★".repeat(stufe) + "☆".repeat(5 - stufe) if k.begins_with("st:") else str(BAU[k][4])
	main.film.starten(s.puppe.box, -(g[0] as Transform3D).basis.z, titel(k), unter, tick, ende)


func _geruest_faellt(s: Dictionary) -> void:
	for i in s.stock.size():
		var st: Node3D = s.stock[i]
		var tw := st.create_tween()
		tw.tween_interval(0.08 * (s.stock.size() - i))
		tw.tween_property(st, "scale:y", 0.02, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): st.visible = false)
	s.leiter.visible = false
	s.stock = []  # sonst stellt _bau_bild es gleich wieder auf


# ---------------------------------------------------------------- Prüfung

## Update 178 (alle = false, nichts gebaut): nichts kommt, bevor man es benutzen kann, und nie zu viele Tafeln auf einmal
func _test_178() -> Array:
	var f := []
	main.unlocked_zone = 6
	if dran().size() != TAFELN or dran()[0] != "schmiede":
		f.append("178 Bautafeln %s" % [dran()])
	main.prog["baustelle"] = {"schmiede": [5.0, 5.0, "Test"]}
	if dran().size() != TAFELN - 1:
		f.append("178 Tafeln neben einer Baustelle %s" % [dran()])
	main.prog["baustelle"] = {}
	for z in range(2, 6):
		main.unlocked_zone = z
		main.prog["gebaut"] = {}
		for k in BAU:
			if int(BAU[k][1]) < z:
				main.prog.gebaut[k] = true
		for k in dran():
			if int(BAU[k][1]) != z:
				f.append("178 Zone %d zeigt %s" % [z, k])
			elif not neu_satz(z).contains(str(BAU[k][0])) and dran().find(k) < 2:
				f.append("178 Satz zu Zone %d nennt %s nicht" % [z, k])
	main.prog["gebaut"] = {}
	var xp178 := [main.prog.get("lvl", 0), main.prog.get("xp", 0.0)]
	main.unlocked_zone = 4
	main.prog.xp = 0.0
	var spaet178 := []
	for lv in [5, 6, 7]:
		main.prog.lvl = lv
		spaet178.append(BAU.keys().filter(_spaeter).size())
	main.unlocked_zone = 3
	for lv in [3, 4, 5]:
		main.prog.lvl = lv
		spaet178.append(BAU.keys().filter(_spaeter).size())
	if spaet178 != [4, 2, 0, 8, 4, 0]:
		f.append("178 Zone 3 und 4 verteilen die Bauplätze nicht %s" % [spaet178])
	main.unlocked_zone = 4
	main.prog.lvl = 5
	var w178: int = main.weapon_level
	main.weapon_level = 0
	var zu178: String = main.schmiede2.sperre("weapon")
	main.prog.lvl = 6
	if zu178 == "" or main.schmiede2.sperre("weapon") != "":
		f.append("197 Waffe kommt zur falschen Zeit")
	main.weapon_level = w178
	main.prog.lvl = xp178[0]
	main.prog.xp = xp178[1]
	if main.FAB_ZONE != 4 or int(main.WEAPONS[0].zone) != 4:
		f.append("178 Satz zu Zone 4 stimmt nicht mehr (Fabrik, Waffe)")
	var schiff := [main.ship, main.ship_acc, main.draussen.karawane.zeit_force]
	main.ship = {}
	main.ship_acc = 0.0
	main._ship_tick(0.01)
	if not main.ship.is_empty():
		f.append("178 Luftschiff ohne Hafen")
	main.ship = schiff[0]
	main.ship_acc = schiff[1]
	main.draussen.karawane.zeit_force = 0.5
	if main.draussen.karawane.phase() != "":
		f.append("178 Karawane ohne Markt")
	main.draussen.karawane.zeit_force = schiff[2]
	if main.upg_lock("angel") == "":
		f.append("178 Angelruhe ohne Teich")
	return f


func selbsttest() -> Array:
	var f := []
	for k in BAU:
		for nm in BAU[k][3]:
			if not LP.PLAN.has(nm) and not LP.HALLEN.has(nm):
				f.append("baustelle: kein Platz " + str(nm))
	for z in TUT.values():
		if not BAU.has(z):
			f.append("baustelle: tutorial " + z)
	var riv: Node3D = main.funktionen.rivale.node  # vor seiner Zeit bleibt sein Platz Wiese, danach nicht mehr
	main.funktionen.rivale.node = null
	if not "Rivale" in main.funktionen.spass_zu() or main.funktionen.spass_zu().any(func(nm): return not LP.PLAN.has(nm) or name_zu.has(nm)):
		f.append("baustelle: kahle Erde ohne Ort %s" % [main.funktionen.spass_zu()])
	main.funktionen.rivale.node = riv
	for st in main.stationen.KAT_ST:
		for n in range(2, 6):
			if main.glb_mesh(GLB, "An_%s%d" % [st, n]) == null:
				f.append("baustelle: anbau %s %d" % [st, n])
	var war := [alle, main.prog.get("gebaut"), main.prog.get("baustelle"), main.money, main.unlocked_zone, main.prog.get("st_lvl", {}).duplicate(), main.wood_store]
	alle = false
	main.prog["gebaut"] = {}
	main.prog["baustelle"] = {}
	main.unlocked_zone = 1
	_flaechen()
	_verstecken()
	_gang(1000000000)
	_abgleich()
	f.append_array(_test_178())
	main.unlocked_zone = 1
	var sn: Node3D = main.station_nodes.schmiede
	if sn.visible or not zu("schmiede") or not zu("werkbank") or not kreis_zu("truhe") or stellen.size() != TAFELN:
		f.append("baustelle: am Anfang steht zu viel (%s, %d Tafeln)" % [sn.visible, stellen.size()])
	var fest: Array = sn.find_children("*", "CollisionObject3D", true, false).filter(func(c): return c.collision_layer != 0)
	if not fest.is_empty():
		f.append("baustelle: unsichtbare Wand")
	var lp = main.local_player
	var wo: Vector3 = lp.global_position
	lp.global_position = tafel_ort("schmiede") + Vector3(0, 0.5, -1.0)
	main.money = preis("schmiede") - 1.0
	req_bauen("schmiede")
	if offen().has("schmiede"):
		f.append("baustelle: ohne Geld")
	main.money = preis("schmiede")
	req_bauen("schmiede")
	if not offen().has("schmiede") or main.money > 0.5:
		f.append("baustelle: bezahlen")
	else:
		var r: float = offen().schmiede[0]
		_abgleich()
		if not main.interact.im_bau(["bst", "schmiede"], _grund("schmiede")[0].origin):  # Update 201: drinnen bot [E] die Musik nebenan an
			f.append("baustelle: wer drinnen steht, kann nicht mithämmern")
		schlag_ms.clear()
		req_hau("schmiede")
		req_hau("schmiede")  # zu schnell: zählt nicht
		if absf(offen().schmiede[0] - (r - SCHLAG)) > 0.01:
			f.append("baustelle: mithämmern %s → %s" % [r, offen().schmiede[0]])
		_host(500.0)
		if not steht("schmiede") or zu("schmiede") or not sn.visible or not offen().is_empty() \
				or sn.find_children("*", "CollisionObject3D", true, false).filter(func(c): return c.collision_layer != 0).is_empty():
			f.append("baustelle: nicht fertig geworden")
	beginnen("st:muehle", 5.0, "Test")
	var lv: int = main.stationen.stufe("muehle")
	_host(6.0)
	if main.stationen.stufe("muehle") != mini(lv + 1, 5):
		f.append("baustelle: Ausbau")
	alle = war[0]
	for i in [[1, "gebaut"], [2, "baustelle"]]:
		if war[i[0]] == null:
			main.prog.erase(i[1])
		else:
			main.prog[i[1]] = war[i[0]]
	main.money = war[3]
	main.unlocked_zone = war[4]
	main.prog["st_lvl"] = war[5]
	main.wood_store = war[6]
	main.stationen.auffrischen()
	lp.global_position = wo
	_flaechen()
	for k in versteckt.keys():
		_aufdecken(k)
	for k in stellen.keys():
		_weg(k)
	_bock()
	main.schilder.setzen()
	for k in main.station_nodes:
		if not main.station_nodes[k].visible:
			f.append("baustelle: %s blieb unsichtbar" % k)
	return f


## Kontrollbilder (--camp0 --posen=bau_...)
func posen(sp: Array) -> void:
	var flug := Camera3D.new()
	flug.fov = 60.0
	flug.far = 400.0
	main.add_child(flug)
	var c: Vector3 = main._flat(main.CENTER)
	var schau := func(p: Vector3, z: Vector3) -> void:
		main.local_player.position = Vector3(z.x, 0.5, z.z) if p.y > 15.0 else c + Vector3(0, 0.5, 4)
		flug.look_at_from_position(p, z)
		flug.current = true
	var warte := func(t: float) -> void: await get_tree().create_timer(t).timeout
	sp.append(["bau_oben", func():
		await warte.call(6.0)
		schau.call(c + Vector3(0, 62, 52), c + Vector3(0, 0, 6))])
	sp.append(["bau_strasse", func(): schau.call(c + Vector3(20, 5, 0), c + Vector3(52, 0, 6))])
	sp.append(["bau_tafel", func(): schau.call(tafel_ort("schmiede") + Vector3(-1.5, 2.2, -5.5), tafel_ort("schmiede") + Vector3(1.5, 1.2, 0))])
	sp.append(["bau_bock", func(): schau.call(bock.global_transform * Vector3(-3, 3.5, -8), bock.global_position + Vector3(0, 1, 0))])
	for e in [["schmiede", 0.55], ["lager", 0.8], ["muehle", 0.35]]:
		sp.append(["bau_leute_" + e[0], func():  # Update 159: Säger, Träger, Holzmodell
			main.prog.baustelle[e[0]] = [100.0 * (1.0 - e[1]), 100.0, "Adrian"]
			await warte.call(2.5)
			var g := _grund(e[0])
			schau.call(g[0] * Vector3(g[1] * 0.5 - 4.5, 2.4, -g[2] * 0.5 - 6.5), g[0] * Vector3(g[1] * 0.5 - 2.5, 1.0, -g[2] * 0.5))])
		sp.append(["bau_an_" + e[0], func():
			main.prog.baustelle[e[0]] = [100.0 * (1.0 - e[1]), 100.0, "Adrian"]
			await warte.call(2.5)
			var g := _grund(e[0])
			schau.call(g[0] * Vector3(-g[1] * 0.35, 4.5, -g[2] * 0.5 - g[1] * 0.45 - 5.0), g[0] * Vector3(0, 2.0, 0))])
	for zt in [1.2, 2.6, 3.7, 5.2]:
		sp.append(["bau_film_%d" % int(zt * 10), func():
			main.local_player.cam.current = true
			main.local_player.position = tafel_ort("schmiede") + Vector3(0, 0.5, -4)
			main.film.set_process(true)
			if main.film.an:
				main.film.beenden()
			await warte.call(0.3)
			main.prog.gebaut["schmiede"] = true
			main.prog.baustelle.erase("schmiede")
			_weg("schmiede")
			zeigen("schmiede", _grund("schmiede"))
			while main.film.an and main.film.t < zt:
				await get_tree().process_frame
			main.film.set_process(false)])
	for k in BAU.keys().slice(0, 12):   # Update 225: bei keinem Haus steckt die Filmkamera in einem Dach
		sp.append(["bau_kino_" + k, func():
			main.film.set_process(true)
			if main.film.an:
				main.film.beenden()
			main.local_player.position = tafel_ort(k) + Vector3(0, 0.5, -4)
			await warte.call(0.3)
			main.prog.baustelle.clear()
			for alt in stellen.keys():
				_weg(alt)
			main.prog.gebaut[k] = true
			zeigen(k, _grund(k))
			while main.film.an and main.film.t < 3.4:
				await get_tree().process_frame
			main.film.set_process(false)])
	sp.append(["bau_ausbau", func():
		main.film.set_process(true)
		if main.film.an:
			main.film.beenden()
		alle = true
		_flaechen()
		for k in versteckt.keys():
			_aufdecken(k)
		main.ausbau.voll()
		await warte.call(2.0)
		schau.call(c + Vector3(20, 9, 2), c + Vector3(45, 3, 8))])
	for st in main.stationen.KAT_ST:
		sp.append(["bau_voll_" + st, func():
			var g := _grund("st:" + st)
			schau.call(g[0] * Vector3(-7, 6, -15), g[0] * Vector3(0, 4.0, 0))])
