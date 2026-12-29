extends RefCounted
## Die EINE Stelle für Steam-Erfolge. Heute gibt es kein Steam-Konto, darum meldet diese Datei noch nichts nach außen.
## Das Spiel vergibt seine Erfolge wie immer (main.ERFOLGE, lustig.LISTE, abenteuer.LISTE). main._erf_tick ruft abgleichen() alle 3 Sekunden
## auf JEDEM Rechner auf, auch bei Gästen und auch für Erfolge aus alten Spielständen. Jeder Name wird je Spielstart einmal gemeldet.
## Steam anschließen: in melden() die zwei Aufrufe von GodotSteam eintragen, mehr nicht:
##   Steam.setAchievement(api_name(id)); Steam.storeStats()
## Die Liste für Steamworks (API-Name, Name und Text in beiden Sprachen) druckt "--erfolgsliste" beim Selbsttest.

static var gemeldet := {}


## Fassung für Steam (Export-Merkmal "steam", Vorlage "Windows Steam", oder --steam zum Testen): Updates macht nur Steam.
## boot.gd fragt dasselbe selbst, weil es vor dem Update läuft.
static func steam() -> bool:
	return OS.has_feature("steam") or "--steam" in OS.get_cmdline_user_args()


## DIE EINE Stelle, die entscheidet, was dieser Spieler sieht (Adrian, 24.12.2026: "Nur für Steam austauschen"):
## auf Steam Kaugummi statt Rauchzeug und Geschicklichkeit statt Automaten, Rad und Würfeln. Die Fassung der Freunde bleibt, wie sie ist.
## Texte tauscht sprache.gd (uebersetzung/harmlos.json), Modelle main.glb_mesh, Bilder main.icon_tex. Ob es Einsätze gibt: halle.gratis().
static var harmlos_an := steam()

static func harmlos() -> bool:
	return harmlos_an


## Ersatz-Modelle (art/harmlos.py): gleicher Name, gleiche Größe, andere Datei
const ERSATZ := {
	"res://models/geheim.glb": ["Huette", "Tabak1", "Tabak2", "Tabak3", "Gras1", "Gras2", "Gras3"],
	"res://models/halle.glb": ["Halle", "Spieltisch", "Spielkarte", "KartenStapel", "GewinnTafel"],
	"res://models/items.glb": ["tabak", "gras", "zigarette", "joint", "zigarre", "tabakpflanze", "graspflanze"],
}

## Teile, die auf Steam niemand braucht und die keinen Ersatz haben. Die Steam-Vorlagen lassen sie mit den alten Teilen aus ERSATZ
## weg (addons/steam_paket), im Paket der Freunde ist alles wie immer
const WEG := {
	"res://models/halle.glb": ["Automat0", "Automat1", "Automat2", "Automat3", "Hebel", "Knopf0", "Knopf1", "Knopf2", "Chips0", "Chips1", "Chips2", "Fliege"],
	"res://models/spiel.glb": ["RadScheibe", "RadZeiger", "WuerfelTisch", "Wuerfel", "Becher"],
	"res://models/spassviertel.glb": ["RadGestell"],
	"res://models/drehtisch.glb": ["Aschenbecher", "Blatt", "Deckel", "Feuerzeug", "Filter", "FilterKarte", "FilterRolle", "Glas", "Joint", "Lampe", "Papes", "Papier", "Pflanze", "Schale", "Tablett", "Tisch", "Wand", "Zigarette", "Zigarre"],
	"res://models/rauchzeug.glb": ["Asche", "Glut", "JointEnde", "JointRumpf", "JointZipfel", "Rauchring", "ZigarreEnde", "ZigarreRumpf", "ZigEnde", "ZigRumpf"],
}

static func modell(pfad: String, name: String) -> String:
	if harmlos_an and name in WEG.get(pfad, []):
		push_error("Dieses Teil fehlt im Steam-Paket (plattform.gd WEG): %s %s" % [pfad, name])
	return "res://models/harmlos_" + pfad.get_file() if harmlos_an and name in ERSATZ.get(pfad, []) else pfad


## Himbeer-Limo statt Schaum-Krug: dieselben Krüge in der Taverne (art/spassviertel.py), andere Farbe
const LIMO := {"BierLicht": Color(0.95, 0.16, 0.3), "BierLichtHell": Color(1.0, 0.36, 0.46), "PutzSchaum": Color(1.0, 0.5, 0.58)}
## Diese Figuren haben auf Steam keine Pfeife im Mund: Datei/Teil -> Stoffe, aus denen in genau diesem Teil nur die Pfeife ist
const PFEIFE := {"geschichten.glb/Opa": ["Pfeife", "Glut"], "anfang.glb/OpaKopf": ["Pfeife", "Glut"], "kunden.glb/Kunde1": ["LederBraun"], "welt149.glb/Boss0": ["Rinde2", "GlutFeuer"]}

## Aus main.glb_mesh, einmal je Fläche einer geladenen Datei
static func stoff(me: Mesh, si: int, wo: String) -> void:
	var m := me.surface_get_material(si) as StandardMaterial3D
	if not harmlos_an or m == null:
		return
	if LIMO.has(m.resource_name):
		m.albedo_color = LIMO[m.resource_name]
		if m.emission_enabled:
			m.emission = m.albedo_color * 0.45
	elif m.resource_name in PFEIFE.get(wo, []):
		var weg := StandardMaterial3D.new()   # eigenes Material: Taschen und Äste nebenan behalten ihres
		weg.albedo_color = Color(0, 0, 0, 0)
		weg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR   # unsichtbar, wirft auch keinen Schatten
		me.surface_set_material(si, weg)


static func bild(name: String) -> String:
	var neu := "res://icons/harmlos/%s.png" % name
	return neu if harmlos_an and ResourceLoader.exists(neu) else "res://icons/%s.png" % name


## baum100 -> ERF_BAUM100
static func api_name(id: String) -> String:
	return "ERF_" + id.to_upper()


static func abgleichen(erfolge: Array) -> void:
	for id in erfolge:
		if not gemeldet.has(id):
			gemeldet[id] = true
			melden(str(id))


static func melden(_id: String) -> void:
	pass


## Alle Erfolge, die Steam kennen muss: [Kennung, Name, Text]
static func liste(main: Node) -> Array:
	return main.ERFOLGE + main.funktionen.lustig.LISTE + main.funktionen.abenteuer.LISTE


static func selbsttest(main: Node) -> Array:
	var f := []
	var namen := {}
	var re := RegEx.create_from_string("^[A-Z0-9_]{1,100}$")  # was Steamworks als API-Namen nimmt
	for e in liste(main):
		var n := api_name(e[0])
		if namen.has(n) or re.search(n) == null:
			f.append("plattform-name " + n)
		namen[n] = true
	if namen.size() > 100:  # neue Spiele dürfen auf Steam anfangs höchstens 100 haben
		f.append("plattform: %d Erfolge" % namen.size())
	var alt := gemeldet
	gemeldet = {}
	abgleichen(["baum1", "baum1"])
	if gemeldet.size() != 1:
		f.append("plattform-einmal")
	gemeldet = alt
	if "--erfolgsliste" in OS.get_cmdline_user_args():
		for e in liste(main):
			print("ERFOLG %s | %s | %s" % [api_name(e[0]), e[1], e[2]])
	return f
