extends Node
## vv-mitte: Wünsche für viel Geld. Ab Zone 7 ist alles Nützliche bezahlt, hier kauft man Sachen nur zum Spaß: man sieht sie in der Welt
## und benutzt sie zusammen. Nichts davon macht stärker oder reicher. Neben jedem Ding steht ein Holzbrett mit dem nächsten Wunsch.
## Ab Zone 15 stehen die großen Dinge draußen im Wald (waldwunsch.gd). Man bezahlt in fünf bis zehn Teilen: Nach jedem Teil hämmern die
## Bau-Kapis acht Minuten, erst dann kommt das nächste. So hat man immer etwas Nahes zum Sparen und sieht es wachsen. Wer mithämmert, macht es schneller.
## Update 197: jedes Brett hat seine eigene Uhr. Stand: prog.wubau {teil: {id: n}, uhr: {wo: Rest in s}}
## Die großen Stücke im Camp (Wippe, Klausi, Karussell, Elefant) sind Bauplätze in baustellen.gd, hier stehen ihre Zugaben.
## Der Host nimmt das Geld, alle sehen es sofort. Stand: prog.wuensche {id: true}

const LP := preload("res://lagerplan.gd")
const GLB := "res://models/schiffsding.glb"
const NAH := 90.0
const REICH := 6.5
## id: [Name, ab Zone, Preis (Teil vom Zonen-Preis), wo, wozu, Bild]
const LISTE := {
	"ziel1": ["Blütenkissen", 7, 1.8, "schiff", "Ein neues Ziel für die Kanone", "sz_21"],
	"ziel2": ["Planschfass", 8, 1.5, "schiff", "Ein nasses Ziel für die Kanone", "ein_zuber"],
	"ziel3": ["Riesentrommel", 8, 1.2, "schiff", "Von hier hüpft ihr noch einmal hoch", "ww_trommel"],
	"tanzboden": ["Bunter Tanzboden", 7, 0.5, "tanzboden", "Er leuchtet im Takt vor der Bühne", "mu_banjo"],
	"glitzerkugel": ["Glitzerkugel", 8, 0.45, "tanzboden", "Sie dreht sich über dem Tanzboden", "mu_banjo"],
	"tier_tukan": ["Holztukan", 9, 1.3, "karussell", "Noch ein Tier fürs Karussell", "wd_tier2"],
	"tier_krokodil": ["Holzkrokodil", 9, 1.1, "karussell", "Noch ein Tier fürs Karussell", "wd_tier3"],
	"tier_affe": ["Holzaffe", 10, 1.0, "karussell", "Noch ein Tier fürs Karussell", "wd_tier4"],
	"tier_schildkroete": ["Holzschildkröte", 12, 0.6, "karussell", "Noch ein Tier fürs Karussell", "wd_tier5"],
	"seifenblasen": ["Seifenblasen", 11, 0.8, "elefant", "Der Elefant pustet Seifenblasen", "wd_elefant"],
	"regenbogen": ["Regenbogen", 14, 0.25, "elefant", "Leuchtet hinter dem Elefanten, wenn er spritzt", "ww_regenbogen"],
	"klopsine": ["Klopsine", 13, 0.4, "wippe", "Noch ein dickes Kapi für die Wippe", "wd_klops"],
	"krabbe": ["Krabbe Ottilie", 15, 0.16, "krabbe", "Sie trägt euch seitwärts im Kreis herum", "ww_krabbe"],
	"krabben_kinder": ["Ottilies Kinder", 15, 0.13, "krabbe", "Drei kleine Krabben laufen hinterher", "ww_krabbe"],
	"krabben_hut": ["Feiner Zylinder", 16, 0.12, "krabbe", "Damit sieht Ottilie richtig vornehm aus", "ww_krabbe"],
	"blechdrache": ["Blechdrache Funki", 16, 0.14, "blechdrache", "Schlagt mit den Flügeln, dann hebt er ab", "ww_drache"],
	"drachen_baby": ["Drachenkind", 17, 0.11, "blechdrache", "Es flattert neben Funki her", "ww_drache"],
	"drachen_feuer": ["Regenbogenfeuer", 19, 0.075, "blechdrache", "Funki spuckt in allen Farben", "ww_drache"],
	"schaukelstuhl": ["Riesenschaukelstuhl", 17, 0.12, "schaukelstuhl", "Fünf Freunde passen nebeneinander", "ww_stuhl"],
	"riesen_katze": ["Riesenkatze", 17, 0.13, "schaukelstuhl", "Sie schläft neben dem Stuhl und schnurrt", "ww_stuhl"],
	"riesen_lampe": ["Riesenstehlampe", 18, 0.1, "schaukelstuhl", "So hoch wie ein Haus, zum Anknipsen", "ww_stuhl"],
	"kettenflieger": ["Pilzkettenflieger", 19, 0.1, "kettenflieger", "Acht Sitze fliegen um einen Riesenpilz", "ww_flieger"],
	"gluehglas": ["Glühwürmchengläser", 19, 0.09, "kettenflieger", "Vier Gläser leuchten rund um den Pilz", "ww_flieger"],
	"pilz_kapelle": ["Pilzkapelle", 20, 0.075, "kettenflieger", "Drei kleine Pilze trommeln im Takt", "ww_flieger"],
	"sumo": ["Kapisumo", 21, 0.07, "sumo", "Zwei riesige Kapis schieben sich aus dem Ring", "ww_sumo"],
	"sumo_huhn": ["Schiedsrichterhuhn", 21, 0.06, "sumo", "Es zählt an und zeigt, wer gewonnen hat", "ww_sumo"],
	"blueten_kanone": ["Blütenkanonen", 22, 0.05, "sumo", "Beim Sieg regnet es Blüten", "ww_sumo"],
	"riesenrad": ["Goldenes Riesenrad", 22, 0.07, "riesenrad", "Von oben seht ihr über den ganzen Wald", "ww_rad"],
	"rad_lichter": ["Bunte Lampen", 22, 0.05, "riesenrad", "Nachts läuft das Licht im Kreis", "ww_rad"],
	"rad_musik": ["Leierkasten mit Affe", 23, 0.045, "riesenrad", "Kurbelt mit, dann dreht sich das Rad schneller", "ww_rad"],
	"sternrakete": ["Rakete Sternschnuppe", 23, 0.065, "sternrakete", "Hoch zum Feuerwerk und am Fallschirm zurück", "ww_rakete"],
	"feuer_stern": ["Sternfeuerwerk", 23, 0.05, "sternrakete", "Ein großer Stern steht am Himmel", "ww_rakete"],
	"feuer_kapi": ["Kapifeuerwerk", 24, 0.05, "sternrakete", "Ein Kapi aus lauter Funken", "ww_rakete"],
	"holzriese": ["Holzriese Hugo", 25, 0.065, "holzriese", "Er trägt euch auf Händen und tanzt mit euch", "ww_riese"],
	"riese_hut": ["Hugos Zylinder", 25, 0.04, "holzriese", "Beim Tanzen lüftet er den Hut", "ww_riese"],
	"riese_herz": ["Hugos Herz", 25, 0.04, "holzriese", "Es leuchtet und klopft", "ww_riese"],
	# Runde 204: das große Sparziel ab Runde 2 (burg.gd). Ein Abschnitt nach dem anderen, von Zone 5 bis 20
	# Preise nach dem Prüf-Spieler: Runde 2 bringt rund 144 Mio, in Zone 9 bis 15 liegen 14 bis 32 Mio herum, am Ende bleiben 11 Mio. Die Burg nimmt etwa 18 Mio
	"burg": ["Holzburg", 5, 200.0, "burg", "Zuerst das Tor und die Palisaden", "ww_burg"],
	"burg_turm": ["Zwei Wachtürme", 8, 400.0, "burg", "Mit Dach und Fahne, links und rechts vom Tor", "ww_burg"],
	"burg_gang": ["Wehrgang", 10, 300.0, "burg", "Eine Treppe führt hinauf auf die Mauer", "ww_burg"],
	"burg_saal": ["Rittersaal", 13, 100.0, "burg", "Mit zwei Thronen für euch", "ww_burg"],
	"burg_schleuder": ["Riesenschleudern", 17, 12.0, "burg", "Vier Stück, sie schießen Zapfen", "ww_burg"],
	"burg_drache": ["Holzdrache Fauchi", 20, 8.6, "burg", "Er hilft euch bei der Zapfenschlacht", "ww_burg"],
}
const TEILE := {7: 7, 10: 7, 11: 8, 12: 9, 13: 7, 14: 8, 16: 7, 17: 7, 20: 10, 21: 7, 24: 10}  # Zone -> Teile, damit es bis zur nächsten Zone reicht
const BURG_AB := 2           # Runde, ab der es die Holzburg gibt
## Update 195: ab Runde 2 ist alles schon gekauft. Dann bemalen die Bau-Kapis die großen Dinge, von unten nach oben, Teil für Teil.
## Jede Runde hat eine eigene Farbe. Wo: [Name, ab Zone, Preis, wo, wozu, Bild], die Nummer ist "glanz_" + wo. Stand: prog.wuglanz {wo: Runde}
const GLANZ := {
	"wippe": ["Glanz für die Wippe", 12, 0.65, "wippe", "Jede Runde bekommt sie eine neue Farbe", "wd_klops"],
	"karussell": ["Glanz fürs Karussell", 13, 0.4, "karussell", "Jede Runde bekommt es eine neue Farbe", "wd_tier2"],
	"elefant": ["Glanz für den Elefanten", 14, 0.25, "elefant", "Jede Runde bekommt er eine neue Farbe", "wd_elefant"],
	"krabbe": ["Glanz für Ottilie", 15, 0.16, "krabbe", "Jede Runde bekommt sie eine neue Farbe", "ww_krabbe"],
	"blechdrache": ["Glanz für Funki", 16, 0.14, "blechdrache", "Jede Runde bekommt er eine neue Farbe", "ww_drache"],
	"schaukelstuhl": ["Glanz für den Riesenstuhl", 18, 0.1, "schaukelstuhl", "Jede Runde bekommt er eine neue Farbe", "ww_stuhl"],
	"kettenflieger": ["Glanz für den Kettenflieger", 19, 0.1, "kettenflieger", "Jede Runde bekommt er eine neue Farbe", "ww_flieger"],
	"sumo": ["Glanz für die Sumokapis", 21, 0.07, "sumo", "Jede Runde bekommen sie eine neue Farbe", "ww_sumo"],
	"riesenrad": ["Glanz fürs Riesenrad", 22, 0.07, "riesenrad", "Jede Runde bekommt es eine neue Farbe", "ww_rad"],
	"sternrakete": ["Glanz für die Rakete", 23, 0.065, "sternrakete", "Jede Runde bekommt sie eine neue Farbe", "ww_rakete"],
	"holzriese": ["Glanz für Hugo", 25, 0.065, "holzriese", "Jede Runde bekommt er eine neue Farbe", "ww_riese"],
}
const GLANZ_BUNT := [Color(0.95, 0.25, 0.12), Color(0.62, 0.3, 0.9), Color(0.95, 0.93, 0.85)]  # dazu fürs Karussell: Rot, Lila, Creme
const GLANZ_TEILE := 6
const GLANZ_FARBEN := [Color(1.0, 0.62, 0.05), Color(0.2, 0.7, 0.95), Color(1.0, 0.3, 0.5), Color(0.3, 0.8, 0.25)]  # Runde 2 Gold, dann Eisblau, Rosa, Grün, wieder Gold
const BAUZEIT := 480.0         # Update 224: 8 statt 12 Minuten und dafür mehr, kleinere Teile. Vorher gab es ab Zone 8 oft 12 bis 18 Minuten nichts zu kaufen
const SCHLAG := 2.0          # Sekunden, die ein Hammerschlag spart: allein ist ein Teil nach gut einer Minute fertig, zu zweit in der Hälfte
const SCHLAG_MS := 200
const ORT := {"schiff": "Schiff im Baum", "karussell": "Tierkarussell", "elefant": "Riesenelefant", "wippe": "Kapiwippe", "tanzboden": "Tanzplatz vor der Bühne"}
const WALD := preload("res://waldwunsch.gd").PLAETZE  # vv-kauf: diese Dinge stehen draußen neben einem Waldweg, vor dem Kauf liegt eine Plane darüber

## Wo das Brett im Camp steht: [Platz neben dem Ding (lokal), Drehung]
const CAMP := {"karussell": [Vector3(5.0, 0, -5.4), 0.0], "elefant": [Vector3(2.9, 0, -3.6), 0.0], "wippe": [Vector3(-5.2, 0, -4.4), 0.0], "tanzboden": [Vector3(-3.9, 0, 0), -PI / 2]}

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var bretter := {}            # wo -> {n, id, name, wozu, preis}
var takt := 0.0
var hieb := 0.0
var schlag_ms := {}          # Host: Spieler -> letzter Schlag, "ich" beim Spieler selbst
var glanz_stoffe := {}       # wo (beim Karussell auch "karussell TierAffe" und so weiter) -> Material für die Farbe obendrauf


func bauen() -> void:
	pass


## Zeile aus LISTE oder GLANZ
static func eintrag(id: String) -> Array:
	return GLANZ[id.trim_prefix("glanz_")] if id.begins_with("glanz_") else LISTE[id]


static func gibt_es(id: String) -> bool:
	return LISTE.has(id) or id.begins_with("glanz_") and GLANZ.has(id.trim_prefix("glanz_"))


## In dieser Runde schon fertig bemalt?
func glanz_fertig(wo: String) -> bool:
	return int(main.prog.get("wuglanz", {}).get(wo, 1)) >= main.season


func hat(id: String) -> bool:
	if id.begins_with("glanz_"):
		return glanz_fertig(id.trim_prefix("glanz_"))
	return main.prog.get("wuensche", {}).has(id)


## Was man jetzt bezahlt: ein Teil vom ganzen Ding
func preis(id: String) -> float:
	return maxf(100.0, snappedf(main.zone_preis_fest(eintrag(id)[1]) * float(eintrag(id)[2]) / alle_teile(id), 100.0))


## Steht das große Stück schon, zu dem die Wünsche gehören?
func steht(wo: String) -> bool:
	if WALD.has(wo):
		return main.draussen.spaet.wald_orte().has(wo)
	if wo == "tanzboden":  # die Tanzfläche war schon immer da
		return fk.tanzboden.node != null
	return main.draussen.spaet.entdeckt(6) if wo == "schiff" else main.baustellen.steht(wo) and fk.get(wo).node != null


## der nächste Wunsch an diesem Ort, "" = gerade keiner
func naechster(wo: String) -> String:
	if not steht(wo):
		return ""
	for id in LISTE:
		if LISTE[id][3] == wo and not hat(id):
			return id if _dran(id) else ""
	var g := "glanz_" + wo
	return g if GLANZ.has(wo) and main.season >= 2 and not glanz_fertig(wo) and _dran(g) else ""


func _dran(id: String) -> bool:
	return main.unlocked_zone >= int(eintrag(id)[1]) and (main.season >= BURG_AB or eintrag(id)[3] != "burg")


## In so viele Teile ist das Ding geteilt: Je länger man in der Zone bleibt, desto mehr. So reichen die Wünsche bis zur nächsten Zone.
func alle_teile(id: String) -> int:
	if id.begins_with("glanz_"):
		return GLANZ_TEILE
	var z := int(LISTE[id][1])
	return int(TEILE.get(z, 5 if z < 15 or z > 21 else 6))


## So viele Teile sind schon bezahlt
func teile(id: String) -> int:
	return int(main.prog.get("wubau", {}).get("teil", {}).get(id, 0))


## Sekunden, bis die Bau-Kapis an diesem Ort das nächste Teil annehmen, 0 = jetzt
func rest(wo: String) -> float:
	return float(main.prog.get("wubau", {}).get("uhr", {}).get(wo, 0.0))


func bau_min(wo: String) -> int:
	return ceili(rest(wo) / 60.0)


## Ein Teil ist in Arbeit, hier kann man mithämmern
func hilfe(id: String) -> bool:
	return teile(id) > 0 and rest(eintrag(id)[3]) > 0.0


## Hier steht das Brett, vorne ist -Z
func ort(wo: String) -> Transform3D:
	if WALD.has(wo):
		var r: float = WALD[wo][1]
		return fk.get(wo).xf() * Transform3D(Basis(), Vector3(-r * 0.42, 0, 0.6 - r))
	if CAMP.has(wo):
		return fk.get(wo).node.global_transform * Transform3D(Basis(Vector3.UP, CAMP[wo][1]), CAMP[wo][0])
	return main.draussen.spaet.dinge[6].xf() * Transform3D(Basis(), Vector3(-6.4, 0, -8.6))


func orte() -> Array:
	return ORT.keys() + WALD.keys()


## So heißt der Ort auf Karte und Holztafel
func ortsname(wo: String) -> String:
	return "Zone %d, neben dem Waldweg" % WALD[wo][0] if WALD.has(wo) else ORT[wo]


## Für die Weltkarte: [Ort, Name, Bild, gekauft]
func karte() -> Array:
	var ei: Node = fk.riesenei   # Runde 216: gehört nicht zu den Holzbrettern, steht aber am selben Platz
	var da: Array = [[ei.ort().p, ei.titel, ei.icon, true]] if ei and ei.gekauft() and not ei.ort().is_empty() else []
	return da + WALD.keys().filter(func(wo): return LISTE.has(wo) and int(main.unlocked_zone) >= int(WALD[wo][0]) and steht(wo) and (main.season >= BURG_AB or wo != "burg")).map(func(wo): return [fk.get(wo).ort().p, LISTE[wo][0], LISTE[wo][5], hat(wo)])


## Alles, was man gerade kaufen kann: [id, ...] (raten.gd, simbot.gd)
func offen() -> Array:
	return orte().filter(func(wo): return rest(wo) <= 0.0).map(naechster).filter(func(id): return id != "")


func _process(delta: float) -> void:
	takt -= delta
	if main and main.in_game and not main.prog.get("wubau", {}).get("uhr", {}).is_empty():
		_bauen(delta)
	if takt > 0.0 or main == null or not main.in_game or main.local_player == null or main.draussen == null:
		return
	takt = 0.5
	if not headless:
		_bemalen()
	for wo in orte():
		var id := naechster(wo)
		var da: bool = id != "" and main._flat(main.local_player.global_position).distance_to(main._flat(ort(wo).origin)) < NAH
		if bretter.has(wo) and (not da or bretter[wo].id != id or bretter[wo].teile != teile(id)):
			bretter[wo].n.queue_free()
			bretter.erase(wo)
		if da and not bretter.has(wo):
			_brett(wo, id)
		if da and bretter[wo].has("preis"):
			var warten := bau_min(wo)
			bretter[wo].preis.modulate = Color(1.0, 0.95, 0.8) if warten > 0 else Color(0.78, 1.0, 0.5) if main.money >= preis(id) else Color(1.0, 0.74, 0.45)
			main.baustellen._text(bretter[wo].preis, _preis_text(id, warten), 1.5, 0.36)
			if bretter[wo].has("kapi"):
				bretter[wo].kapi.visible = warten > 0


func _preis_text(id: String, warten: int) -> String:
	if warten > 0:
		return tr("Fertig in %d Min") % warten if teile(id) > 0 else tr("Weiter in %d Min") % warten
	return tr("Teil %d von %d\n%s") % [teile(id) + 1, alle_teile(id), main.fmt(preis(id)) + " " + tr("Geld")]


## Die Bau-Kapis arbeiten: Zeit läuft, der Hammer schlägt. Beim Host ruft am Ende jemand, dass es weitergeht.
func _bauen(delta: float) -> void:
	var uhr: Dictionary = main.prog.wubau.uhr
	var fertig := []
	for wo in uhr.keys():
		uhr[wo] = float(uhr[wo]) - delta
		if uhr[wo] <= 0.0:
			uhr.erase(wo)
			fertig.append(naechster(wo))
	if not fertig.is_empty() and multiplayer.is_server():
		main.sync_prog.rpc(main.prog)
		for id in fertig:
			if id != "" and teile(id) > 0:
				main._send_team(0, "Die Baukapis sind bereit: %s, Teil %d von %d." % [eintrag(id)[0], teile(id) + 1, alle_teile(id)])
	hieb += delta
	for wo in bretter:
		if rest(wo) <= 0.0 or not bretter[wo].has("kapi") or not is_instance_valid(bretter[wo].kapi) or headless:
			continue
		var k: Node3D = bretter[wo].kapi
		var x := fmod(hieb, 0.9) / 0.9
		var hoch := sin(x * PI)
		k.position.y = 0.1 * hoch
		(k.get_node("Hammer") as Node3D).rotation.x = lerpf(-1.5, 0.5, hoch)
		if x < delta / 0.9 and k.is_visible_in_tree():
			main.play_sfx("hammer", k.global_position, -12.0, randf_range(0.85, 1.1))


func _brett(wo: String, id: String) -> void:
	var n := Node3D.new()
	n.name = "Wunsch_" + wo
	main.add_child(n)
	n.global_transform = ort(wo)
	bretter[wo] = {"n": n, "id": id, "teile": teile(id)}
	var e: Array = eintrag(id)
	main.baustellen._klotz(n, Vector3(1.9, 2.2, 0.35), Vector3(0, 1.1, 0))
	if WALD.has(wo) and id == wo:
		_plane(wo, n)
		main.unterholz.platz_da(fk.get(wo).ort().p, float(WALD[wo][1]) + 0.5)
	if headless:
		return
	if teile(id) > 0:
		_baustelle(wo, n, id == wo)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, "Wunschbrett")
	mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = 120.0
	n.add_child(mi)
	fk.kiste(n, Vector3(1.36, 0.92, 0.02), Vector3(0, 1.37, 0.0), Color(0.33, 0.2, 0.1))  # Update 195: Rückwand, sonst laufen helle Lücken durch die Schrift
	main.baustellen._schrift(n, e[0], Vector3(0, 1.7, -0.115), 1.5, 0.28, Color(1.0, 0.95, 0.8))
	main.baustellen._schrift(n, _zwei_zeilen(tr(e[4])), Vector3(0, 1.4, -0.115), 1.5, 0.27, Color(1.0, 0.95, 0.8))
	bretter[wo]["preis"] = main.baustellen._schrift(n, _preis_text(id, bau_min(wo)), Vector3(0, 1.06, -0.115), 1.5, 0.36)


## In der Mitte umbrechen, damit die Schrift auf dem Brett groß genug bleibt
static func _zwei_zeilen(t: String) -> String:
	var mitte := t.find(" ", int(t.length() * 0.42))
	return t if mitte < 0 else t.substr(0, mitte) + "\n" + t.substr(mitte + 1)


## Noch nicht gekauft: eine blaue Plane liegt darüber, je größer das Ding, desto größer die Plane
func _plane(wo: String, n: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/waldwunsch.glb", "Plane")
	mi.material_override = main.zonen.blick_stoff
	n.add_child(mi)
	var gr: float = WALD[wo][1] / 5.6
	mi.global_transform = fk.get(wo).xf().scaled_local(Vector3.ONE * gr)
	var k := CylinderShape3D.new()
	k.radius = 2.4 * gr
	k.height = 2.6 * gr
	var b: StaticBody3D = fk.kollision(n, [[Vector3.ONE, Vector3(0, 1.3 * gr, 0)]])
	b.global_transform = fk.get(wo).xf()
	(b.get_child(0) as CollisionShape3D).shape = k


## Ein Teil ist bezahlt: Holz liegt bereit, ein Bau-Kapi mit Helm hämmert, und neben der Plane wächst ein Gerüst
func _baustelle(wo: String, n: Node3D, gross: bool) -> void:
	if WALD.has(wo):  # im Camp ist neben dem Brett kein Platz dafür
		_stueck(n, "res://models/baustelle.glb", "Baumaterial").position = Vector3(3.4, -0.1, 0)
	var k := Node3D.new()
	k.position = Vector3(1.75, 0, 0)
	k.scale = Vector3.ONE * 0.36
	n.add_child(k)
	_stueck(k, "res://models/waldwunsch.glb", "SumoKapi")
	var helm := _stueck(k, "res://models/baustelle.glb", "Bauhelm")
	helm.position = Vector3(0, 4.25, -0.45)
	helm.scale = Vector3.ONE * 3.0
	var h := _stueck(k, "res://models/baustelle.glb", "Hammer")
	h.name = "Hammer"
	h.position = Vector3(1.5, 2.1, -1.7)
	h.scale = Vector3.ONE * 3.4
	bretter[wo]["kapi"] = k
	for i in mini(teile(wo), 3) if gross else 0:
		var g := _stueck(n, "res://models/baustelle.glb", "Geruest")
		var gr: float = WALD[wo][1] / 5.6
		g.global_transform = fk.get(wo).xf() * Transform3D(Basis(Vector3.UP, [0.0, PI, -PI / 2][i])) * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(3.1 * gr + 0.4, 0, 0))


func _stueck(eltern: Node3D, glb: String, mesh: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, mesh)
	if "waldwunsch" in glb:
		mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = 120.0
	eltern.add_child(mi)
	return mi


# ---------------------------------------------------------------- Kaufen

@rpc("any_peer", "call_local", "reliable")
func req_kaufen(id: String) -> void:
	if not multiplayer.is_server() or not gibt_es(id) or naechster(eintrag(id)[3]) != id:
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main._flat(ort(eintrag(id)[3]).origin)) > REICH:
		return
	var warten := bau_min(eintrag(id)[3])
	if warten > 0:
		main._tell(s, "Die Baukapis arbeiten noch %d Minuten." % warten)
		return
	if main.money < preis(id):
		main._tell(s, main.geld_fehlt(preis(id)))
		return
	kaufen(id, main._pname(s))


## Host: bezahlen und hinstellen
func kaufen(id: String, wer: String) -> void:
	main.money -= preis(id)
	var w: Dictionary = main.prog.get_or_add("wubau", {})
	w.erase("t")  # bis Update 196 gab es nur eine Uhr für alle
	w.get_or_add("uhr", {})[eintrag(id)[3]] = BAUZEIT
	var n := teile(id) + 1
	w.get_or_add("teil", {})[id] = n
	if n < alle_teile(id):
		main.sync_prog.rpc(main.prog)
		main._send_team(0, "%s hat Teil %d von %d bezahlt: %s. Die Baukapis legen los!" % [wer, n, alle_teile(id), eintrag(id)[0]])
		los.rpc(id)
		return
	w.teil.erase(id)
	_merken(id)
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat etwas für alle gekauft: %s!" % [wer, eintrag(id)[0]])
	da.rpc(id)


func _merken(id: String) -> void:
	if id.begins_with("glanz_"):
		main.prog.get_or_add("wuglanz", {})[id.trim_prefix("glanz_")] = main.season
	else:
		main.prog.get_or_add("wuensche", {})[id] = true


## Die Farbe obendrauf: unten schon die Farbe dieser Runde, darüber noch die der letzten Bemalung
func _bemalen() -> void:
	for wo in GLANZ:
		var alt := int(main.prog.get("wuglanz", {}).get(wo, 1))
		var n := teile("glanz_" + wo)
		if alt < 2 and n == 0:
			continue
		var node = fk.get(wo).node
		if node == null or not is_instance_valid(node):
			continue
		var hoch := 0.0
		var stoffe := {}         # Material -> die wievielte Farbe
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			if not mi.visible or mi.mesh == null or mi.material_overlay != null and not mi.material_overlay in glanz_stoffe.values():
				continue
			var tier: int = fk.karussell.tiere.values().find(mi) if wo == "karussell" else -1  # jedes Tier hat seine eigene Farbe
			var st := _glanz_stoff(wo if tier < 0 else "%s %d" % [wo, tier])
			stoffe[st] = tier + 1
			mi.material_overlay = st
			hoch = maxf(hoch, (mi.global_transform * mi.get_aabb()).end.y - node.global_position.y)
		for st: ShaderMaterial in stoffe:
			st.set_shader_parameter("neu", glanz_farbe(main.season if n > 0 else alt, stoffe[st]))
			st.set_shader_parameter("alt", glanz_farbe(alt, stoffe[st]) if alt >= 2 else Color(0, 0, 0, 0))
			st.set_shader_parameter("grenze", node.global_position.y + (hoch * n / GLANZ_TEILE if n > 0 else 999.0))
			if wo == "karussell" and stoffe[st] == 0:  # Dach und Boden: jedes zweite Stück in der Farbe der Runde
				st.set_shader_parameter("felder", 12.0)
				st.set_shader_parameter("feld1", glanz_farbe(alt, 1))
				st.set_shader_parameter("feld2", glanz_farbe(alt, 2))


func _glanz_stoff(wie: String) -> ShaderMaterial:
	if not glanz_stoffe.has(wie):
		glanz_stoffe[wie] = ShaderMaterial.new()
		glanz_stoffe[wie].shader = preload("res://shaders/glanz.gdshader")
	return glanz_stoffe[wie]


## nr 0 = die Farbe der Runde, sonst eine andere aus der bunten Reihe (Tiere und Dach vom Karussell)
static func glanz_farbe(runde: int, nr := 0) -> Color:
	var i := maxi(0, runde - 2) % GLANZ_FARBEN.size()
	if nr == 0:
		return GLANZ_FARBEN[i]
	var bunt := GLANZ_FARBEN + GLANZ_BUNT
	return bunt[(i + nr) % bunt.size()]


@rpc("authority", "call_local", "reliable")
func los(id: String) -> void:
	takt = 0.0
	if headless:
		return
	var o := ort(eintrag(id)[3]).origin
	main.play_sfx("kasse", o)
	main.confetti_at(o + Vector3(0, 2.4, 0))


@rpc("authority", "call_local", "reliable")
func da(id: String) -> void:
	_merken(id)
	takt = 0.0
	if headless:
		return
	var o := ort(eintrag(id)[3]).origin
	main.play_sfx("kasse", o)
	main.play_sfx("fanfare", o, -6.0)
	main.confetti_at(o + Vector3(0, 2.4, 0))


func target(_p: Vector3) -> Array:
	var da_: Array = bretter.keys()
	var i: int = main.interact.bester(da_.map(func(wo): return [ort(wo) * Vector3(0, 1.3, 0), 3.4, 0.7]), self)
	return [] if i < 0 else [bretter[da_[i]].id]


func prompt(t: Array) -> String:
	var warten := bau_min(eintrag(t[0])[3])
	if hilfe(t[0]):
		return "[E] Mithämmern   (%s: noch %d Min)" % [tr(eintrag(t[0])[0]), warten]
	if warten > 0:
		return "Die Baukapis arbeiten noch %d Minuten." % warten
	return "[E] %s, Teil %d von %d bezahlen: %s Geld" % [tr(eintrag(t[0])[0]), teile(t[0]) + 1, alle_teile(t[0]), main.fmt(preis(t[0]))]


func use(t: Array) -> void:
	if not hilfe(t[0]):
		req_kaufen.rpc_id(1, t[0])
		return
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(schlag_ms.get("ich", 0)) < SCHLAG_MS:
		return
	schlag_ms["ich"] = jetzt
	req_hau.rpc_id(1, t[0])
	main.local_player.hammer_t = 0.35
	var o: Vector3 = ort(eintrag(t[0])[3]) * Vector3(0, 1.3, -0.2)
	main.play_sfx("hammer", o, -9.0, randf_range(0.9, 1.2))
	main.chips(o, Color(0.85, 0.68, 0.42), 6)


## Ein Hammerschlag am Brett, auch von mehreren zugleich
@rpc("any_peer", "call_local", "unreliable")
func req_hau(id: String) -> void:
	if not multiplayer.is_server() or not gibt_es(id) or not hilfe(id):
		return
	var wo: String = eintrag(id)[3]
	var s: int = main._sender()
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	if p == null or jetzt - int(schlag_ms.get(s, 0)) < SCHLAG_MS or main._flat(p.global_position).distance_to(main._flat(ort(wo).origin)) > REICH:
		return
	schlag_ms[s] = jetzt
	main.prog.wubau.uhr[wo] = maxf(0.01, rest(wo) - SCHLAG)  # fertig macht es _bauen
	stand.rpc(wo, rest(wo))


@rpc("authority", "call_remote", "unreliable")
func stand(wo: String, r: float) -> void:
	if rest(wo) > 0.0:
		main.prog.wubau.uhr[wo] = r


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var merk := [lp.global_position, main.money, main.prog.get("wuensche"), main.unlocked_zone, main.prog.get("spaet", {}).duplicate(true), main.prog.get("wubau"), main.prog.get("wuglanz")]
	main.prog.erase("wubau")
	main.prog.erase("wuensche")
	main.prog.get_or_add("spaet", {}).get_or_add("e", {})["6"] = 1
	for id in LISTE:
		if main.icon_tex(LISTE[id][5]) == null or not LISTE[id][3] in orte():
			f.append("wunsch %s Bild oder Ort" % id)
	main.unlocked_zone = 6
	if not offen().is_empty():
		f.append("wunsch zu früh %s" % [offen()])
	main.unlocked_zone = main.MAX_ZONE
	var runde: int = main.season
	main.season = 1
	if "burg" in offen():
		f.append("wunsch: Holzburg schon in Runde 1")
	main.season = 2
	for id in LISTE:
		var wo: String = LISTE[id][3]
		if naechster(wo) != id:
			f.append("wunsch %s ist nicht dran" % id)
			continue
		main.money = preis(id) + 5.0
		lp.global_position = ort(wo).origin + Vector3(0, 0, 60)
		req_kaufen(id)
		if hat(id):
			f.append("wunsch %s von weitem" % id)
		lp.global_position = ort(wo) * Vector3(0, 0.1, -1.5)
		main.money = preis(id) - 1.0
		req_kaufen(id)
		if hat(id):
			f.append("wunsch %s ohne Geld" % id)
		for n in alle_teile(id) - 1:
			main.money = preis(id) + 5.0
			req_kaufen(id)
			main.money += preis(id)
			req_kaufen(id)  # die Bau-Kapis arbeiten noch
			if hat(id) or teile(id) != n + 1 or absf(main.money - preis(id) - 5.0) > 0.01 or id in offen() or bau_min(wo) != roundi(BAUZEIT / 60.0):
				f.append("wunsch %s Teil %d" % [id, n + 1])
			_bauen(BAUZEIT)
			if bau_min(wo) > 0 or not id in offen():
				f.append("wunsch %s baut nicht weiter" % id)
		main.money = preis(id) + 5.0
		req_kaufen(id)
		main.prog.get("wubau", {}).get("uhr", {}).clear()
		req_kaufen(id)
		if not hat(id) or absf(main.money - 5.0) > 0.01:
			f.append("wunsch %s kauft falsch, übrig %.1f" % [id, main.money])
	# Zwei Bretter zugleich, und mithämmern spart Zeit nur an dem einen
	main.prog.erase("wubau")
	main.prog.erase("wuensche")
	main.money = 1.0e30
	kaufen("krabbe", "Test")
	if "krabbe" in offen() or not "sumo" in offen():
		f.append("wunsch: ein Brett hält die anderen auf")
	kaufen("sumo", "Test")
	lp.global_position = ort("krabbe") * Vector3(0, 0.1, -1.5)
	schlag_ms = {}
	req_hau("krabbe")
	req_hau("krabbe")  # zu schnell
	req_hau("sumo")    # zu weit weg
	if absf(rest("krabbe") - (BAUZEIT - SCHLAG)) > 0.01 or rest("sumo") != BAUZEIT or not prompt(["krabbe"]).begins_with("[E] Mit"):
		f.append("wunsch: Hammer %s" % [main.prog.wubau])
	_bauen(BAUZEIT - SCHLAG)
	if rest("krabbe") > 0.0 or absf(rest("sumo") - SCHLAG) > 0.01:
		f.append("wunsch: Uhren laufen falsch %s" % [main.prog.wubau])
	main.prog.erase("wubau")
	main.prog.erase("wuensche")
	for id in LISTE:
		_merken(id)
	print("WUENSCHE ", LISTE.keys().map(func(id): return "%s %s" % [id, main.fmt(preis(id))]), " Zonen-Preise ", range(6, 26).map(func(q): return main.fmt(main.zone_preis_fest(q))))
	main.season = 1
	if not offen().is_empty():
		f.append("wunsch bleibt offen %s" % [offen()])
	main.season = 2
	main.prog.erase("wuglanz")
	for wo in GLANZ:
		var id: String = "glanz_" + wo
		if naechster(wo) != id or main.icon_tex(eintrag(id)[5]) == null:
			f.append("glanz %s ist nicht dran" % wo)
		lp.global_position = ort(wo) * Vector3(0, 0.1, -1.5)
		for n in GLANZ_TEILE:
			main.money = preis(id) + 5.0
			req_kaufen(id)
			_bauen(BAUZEIT)
		if not glanz_fertig(wo) or naechster(wo) != "" or absf(main.money - 5.0) > 0.01:
			f.append("glanz %s wird nicht fertig" % wo)
	main.season = 3
	if naechster("krabbe") != "glanz_krabbe" or glanz_farbe(3) == glanz_farbe(2):
		f.append("glanz: Runde 3 malt nicht neu")
	if range(7).map(func(i): return glanz_farbe(2, i)).reduce(func(s, c): return s if c in s else s + [c], []).size() != 7:
		f.append("glanz: Karussell-Tiere nicht bunt")
	main.season = runde
	if merk[6] == null:
		main.prog.erase("wuglanz")
	else:
		main.prog["wuglanz"] = merk[6]
	lp.global_position = merk[0]
	main.money = merk[1]
	main.prog.erase("wuensche")
	if merk[2] != null:
		main.prog["wuensche"] = merk[2]
	main.unlocked_zone = merk[3]
	main.prog["spaet"] = merk[4]
	main.prog.erase("wubau")
	if merk[5] != null:
		main.prog["wubau"] = merk[5]
	return f


func innen_check() -> Array:
	return []


## Kontrollbilder: am Brett im Camp hämmert der Bau-Kapi
func posen() -> void:
	for wo in ORT:
		main.shot_posen.append(["brett_" + wo, func():
			main.unlocked_zone = main.MAX_ZONE
			main.day_time = 0.42
			main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}
			main.prog.get_or_add("spaet", {}).get_or_add("e", {})["6"] = 1
			main.prog["wuensche"] = {}
			main.prog["wubau"] = {"teil": {naechster(wo): 1}, "uhr": {wo: 480.0}}
			for i in 2:
				main._pose(ort(wo) * Vector3(1.0, 0.2, -4.5), ort(wo) * Vector3(1.0, 1.2, 0), 0.05)
				main.zonen.sofort(ort(wo).origin)
				await get_tree().create_timer(1.5).timeout
			if bretter.has(wo):
				for t in main.stationen._treffer(bretter[wo].n, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(1.1, 0.2, -0.7), Vector3(1.4, 1.6, 1.3))):
					print("BRETTCHECK %s %s" % [wo, t.get_path()])])
	main.shot_posen.append(["hecke", func():  # Update 195: zwei von drei Stücken der ersten Hecke
		main.unlocked_zone = 1
		main.day_time = 0.42
		main.prog["lvl"] = 3
		main.prog["waechter"] = main.MAX_ZONE
		main.prog["hecke"] = 2
		main.money = 5000.0
		var t: Transform3D = main.draussen.wald.tor.ort(2, 0)
		for i in 3:
			main._pose(t * Vector3(0.6, 0.4, 4.6), t * Vector3(0, 1.8, 0), 0.1)
			main.zonen.sofort(t.origin)
			await get_tree().create_timer(1.5).timeout])
	for wo in GLANZ:  # Update 195: zur Hälfte bemalt
		main.shot_posen.append(["glanz_" + wo, func():
			main.unlocked_zone = main.MAX_ZONE
			main.day_time = 0.42
			main.season = 3 if wo == "riesenrad" else 2
			main.prog["wuensche"] = {}
			for id in LISTE:
				main.prog.wuensche[id] = true
			main.prog["wuglanz"] = {"riesenrad": 2, "elefant": 2, "karussell": 2}
			main.prog["wubau"] = {"teil": {} if wo in ["elefant", "karussell"] else {"glanz_" + wo: 2}}
			if CAMP.has(wo) and fk.get(wo).node == null:  # nie der Tanzboden, der steht immer
				fk.get(wo).errichten(false)
			var o := ort(wo)
			var r: float = WALD[wo][1] if WALD.has(wo) else 5.0
			for i in 3:
				if CAMP.has(wo):
					var nx: Transform3D = fk.get(wo).node.global_transform
					main._pose(nx * (Vector3(6.5, 0.5, -9.0) if wo != "wippe" else Vector3(-1.0, 0.5, -12.5)), nx * Vector3(0, 2.5 if wo != "wippe" else 1.0, 0), 0.12)
				else:
					main._pose(o * Vector3(1.0, 0.4, -r * 1.3), o * Vector3(r * 0.42, r * 0.4, r * 0.5), 0.05)
				main.zonen.sofort(o.origin)
				await get_tree().create_timer(1.5).timeout])
