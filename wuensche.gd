extends Node
## vv-mitte: Wünsche für viel Geld. Ab Zone 7 ist alles Nützliche bezahlt, hier kauft man Sachen nur zum Spaß: man sieht sie in der Welt
## und benutzt sie zusammen. Nichts davon macht stärker oder reicher. Neben jedem Ding steht ein Holzbrett mit dem nächsten Wunsch.
## Ab Zone 15 stehen die großen Dinge draußen im Wald (waldwunsch.gd).
## Die großen Stücke im Camp (Wippe, Klausi, Karussell, Elefant) sind Bauplätze in baustellen.gd, hier stehen ihre Zugaben.
## Der Host nimmt das Geld, alle sehen es sofort. Stand: prog.wuensche {id: true}

const LP := preload("res://lagerplan.gd")
const GLB := "res://models/schiffsding.glb"
const NAH := 90.0
const REICH := 6.5
## id: [Name, ab Zone, Preis (Teil vom Zonen-Preis), wo, wozu, Bild]
const LISTE := {
	"ziel1": ["Blütenkissen", 7, 4.0, "schiff", "Ein neues Ziel für die Kanone", "sz_21"],
	"ziel2": ["Planschfass", 8, 3.6, "schiff", "Ein nasses Ziel für die Kanone", "ein_zuber"],
	"ziel3": ["Riesen-Trommel", 8, 2.6, "schiff", "Von hier hüpft ihr noch einmal hoch", "ww_trommel"],
	"tier_tukan": ["Holz-Tukan", 9, 3.0, "karussell", "Noch ein Tier fürs Karussell", "wd_tier2"],
	"tier_krokodil": ["Holz-Krokodil", 9, 3.4, "karussell", "Noch ein Tier fürs Karussell", "wd_tier3"],
	"tier_affe": ["Holz-Affe", 10, 3.0, "karussell", "Noch ein Tier fürs Karussell", "wd_tier4"],
	"tier_schildkroete": ["Holz-Schildkröte", 11, 1.9, "karussell", "Noch ein Tier fürs Karussell", "wd_tier5"],
	"seifenblasen": ["Seifenblasen", 11, 2.0, "elefant", "Der Elefant pustet Seifenblasen", "wd_elefant"],
	"regenbogen": ["Regenbogen", 12, 1.4, "elefant", "Leuchtet hinter dem Elefanten, wenn er spritzt", "ww_regenbogen"],
	"klopsine": ["Klopsine", 12, 1.6, "wippe", "Noch ein dickes Kapi für die Wippe", "wd_klops"],
	"krabbe": ["Krabbe Berta", 15, 0.45, "krabbe", "Sie trägt euch seitwärts im Kreis herum", "ww_krabbe"],
	"krabben_kinder": ["Bertas Kinder", 15, 0.4, "krabbe", "Drei kleine Krabben laufen hinterher", "ww_krabbe"],
	"krabben_hut": ["Feiner Zylinder", 16, 0.35, "krabbe", "Damit sieht Berta richtig vornehm aus", "ww_krabbe"],
	"blechdrache": ["Blechdrache Funki", 16, 0.4, "blechdrache", "Schlagt mit den Flügeln, dann hebt er ab", "ww_drache"],
	"drachen_baby": ["Drachen-Kind", 17, 0.3, "blechdrache", "Es flattert neben Funki her", "ww_drache"],
	"drachen_feuer": ["Regenbogen-Feuer", 20, 0.2, "blechdrache", "Funki spuckt in allen Farben", "ww_drache"],
	"schaukelstuhl": ["Riesen-Schaukelstuhl", 17, 0.35, "schaukelstuhl", "Fünf Freunde passen nebeneinander", "ww_stuhl"],
	"riesen_katze": ["Riesen-Katze", 18, 0.3, "schaukelstuhl", "Sie schläft neben dem Stuhl und schnurrt", "ww_stuhl"],
	"riesen_lampe": ["Riesen-Stehlampe", 18, 0.25, "schaukelstuhl", "So hoch wie ein Haus, zum Anknipsen", "ww_stuhl"],
	"kettenflieger": ["Pilz-Kettenflieger", 19, 0.3, "kettenflieger", "Acht Sitze fliegen um einen Riesen-Pilz", "ww_flieger"],
	"gluehglas": ["Glühwürmchen-Gläser", 19, 0.25, "kettenflieger", "Vier Gläser leuchten rund um den Pilz", "ww_flieger"],
	"pilz_kapelle": ["Pilz-Kapelle", 20, 0.2, "kettenflieger", "Drei kleine Pilze trommeln im Takt", "ww_flieger"],
	"sumo": ["Kapi-Sumo", 21, 0.2, "sumo", "Zwei riesige Kapis schieben sich aus dem Ring", "ww_sumo"],
	"sumo_huhn": ["Schiedsrichter-Huhn", 21, 0.15, "sumo", "Es zählt an und zeigt, wer gewonnen hat", "ww_sumo"],
	"blueten_kanone": ["Blüten-Kanonen", 22, 0.15, "sumo", "Beim Sieg regnet es Blüten", "ww_sumo"],
	"riesenrad": ["Goldenes Riesenrad", 22, 0.2, "riesenrad", "Von oben seht ihr über den ganzen Wald", "ww_rad"],
	"rad_lichter": ["Bunte Lampen", 22, 0.15, "riesenrad", "Nachts läuft das Licht im Kreis", "ww_rad"],
	"rad_musik": ["Leierkasten mit Affe", 23, 0.12, "riesenrad", "Kurbelt mit, dann dreht sich das Rad schneller", "ww_rad"],
	"sternrakete": ["Rakete Sternschnuppe", 23, 0.2, "sternrakete", "Hoch zum Feuerwerk und am Fallschirm zurück", "ww_rakete"],
	"feuer_stern": ["Stern-Feuerwerk", 23, 0.15, "sternrakete", "Ein großer Stern steht am Himmel", "ww_rakete"],
	"feuer_kapi": ["Kapi-Feuerwerk", 24, 0.15, "sternrakete", "Ein Kapi aus lauter Funken", "ww_rakete"],
	"holzriese": ["Holzriese Hugo", 25, 0.2, "holzriese", "Er trägt euch auf Händen und tanzt mit euch", "ww_riese"],
	"riese_hut": ["Hugos Zylinder", 25, 0.12, "holzriese", "Beim Tanzen lüftet er den Hut", "ww_riese"],
	"riese_herz": ["Hugos Herz", 25, 0.13, "holzriese", "Es leuchtet und klopft", "ww_riese"],
}
## Kommt erst mitten in der Zone, wenn bis zur nächsten nur noch so viele Level fehlen. Sonst kauft man am Zonen-Anfang alles auf einmal und wartet danach lange.
const MITTEN := {"regenbogen": 1, "klopsine": 0, "krabben_kinder": 0, "krabben_hut": 1, "drachen_baby": 1, "riesen_katze": 1, "riesen_lampe": 0, "gluehglas": 1, "pilz_kapelle": 1,
	"sumo_huhn": 1, "blueten_kanone": 1, "rad_lichter": 0, "rad_musik": 0, "feuer_stern": 1, "feuer_kapi": 1, "riese_hut": 1, "riese_herz": 1}
const ORT := {"schiff": "Schiff im Baum", "karussell": "Tier-Karussell", "elefant": "Riesen-Elefant", "wippe": "Kapi-Wippe"}
const WALD := preload("res://waldwunsch.gd").PLAETZE  # vv-kauf: diese Dinge stehen draußen neben einem Waldweg, vor dem Kauf liegt eine Plane darüber

## Wo das Brett im Camp steht: [Platz neben dem Ding (lokal), Drehung]
const CAMP := {"karussell": [Vector3(5.0, 0, -5.4), 0.0], "elefant": [Vector3(2.9, 0, -3.6), 0.0], "wippe": [Vector3(-5.2, 0, -4.4), 0.0]}

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var bretter := {}            # wo -> {n, id, name, wozu, preis}
var takt := 0.0


func bauen() -> void:
	pass


func hat(id: String) -> bool:
	return main.prog.get("wuensche", {}).has(id)


func preis(id: String) -> float:
	return maxf(100.0, snappedf(main.zone_preis_fest(LISTE[id][1]) * float(LISTE[id][2]), 100.0))


## Steht das große Stück schon, zu dem die Wünsche gehören?
func steht(wo: String) -> bool:
	if WALD.has(wo):
		return main.draussen.spaet.wald_orte().has(wo)
	return main.draussen.spaet.entdeckt(6) if wo == "schiff" else main.baustellen.steht(wo) and fk.get(wo).node != null


## der nächste Wunsch an diesem Ort, "" = gerade keiner
func naechster(wo: String) -> String:
	if not steht(wo):
		return ""
	for id in LISTE:
		if LISTE[id][3] == wo and not hat(id):
			return id if _dran(id) else ""
	return ""


func _dran(id: String) -> bool:
	var ab := int(LISTE[id][1])
	return main.unlocked_zone > ab or (main.unlocked_zone == ab and (not MITTEN.has(id) or main.lvl_fehlt(ab + 1) <= MITTEN[id]))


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
	return WALD.keys().filter(func(wo): return int(main.unlocked_zone) >= int(WALD[wo][0]) and steht(wo)).map(func(wo): return [fk.get(wo).ort().p, LISTE[wo][0], LISTE[wo][5], hat(wo)])


## Alles, was man gerade kaufen kann: [id, ...] (raten.gd, simbot.gd)
func offen() -> Array:
	return orte().map(naechster).filter(func(id): return id != "")


func _process(delta: float) -> void:
	takt -= delta
	if takt > 0.0 or main == null or not main.in_game or main.local_player == null or main.draussen == null:
		return
	takt = 0.5
	for wo in orte():
		var id := naechster(wo)
		var da: bool = id != "" and main._flat(main.local_player.global_position).distance_to(main._flat(ort(wo).origin)) < NAH
		if bretter.has(wo) and (not da or bretter[wo].id != id):
			bretter[wo].n.queue_free()
			bretter.erase(wo)
		if da and not bretter.has(wo):
			_brett(wo, id)
		if da and bretter[wo].has("preis"):
			bretter[wo].preis.modulate = Color(0.78, 1.0, 0.5) if main.money >= preis(id) else Color(1.0, 0.74, 0.45)


func _brett(wo: String, id: String) -> void:
	var n := Node3D.new()
	n.name = "Wunsch_" + wo
	main.add_child(n)
	n.global_transform = ort(wo)
	bretter[wo] = {"n": n, "id": id}
	var e: Array = LISTE[id]
	main.baustellen._klotz(n, Vector3(1.9, 2.2, 0.35), Vector3(0, 1.1, 0))
	if WALD.has(wo) and id == wo:
		_plane(wo, n)
	if headless:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, "Wunschbrett")
	mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = 120.0
	n.add_child(mi)
	main.baustellen._schrift(n, e[0], Vector3(0, 1.7, -0.115), 1.5, 0.28, Color(1.0, 0.95, 0.8))
	main.baustellen._schrift(n, e[4], Vector3(0, 1.4, -0.115), 1.5, 0.19, Color(1.0, 0.95, 0.8))
	bretter[wo]["preis"] = main.baustellen._schrift(n, main.fmt(preis(id)) + " " + tr("Geld"), Vector3(0, 1.08, -0.115), 1.5, 0.28)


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


# ---------------------------------------------------------------- Kaufen

@rpc("any_peer", "call_local", "reliable")
func req_kaufen(id: String) -> void:
	if not multiplayer.is_server() or not LISTE.has(id) or naechster(LISTE[id][3]) != id:
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main._flat(ort(LISTE[id][3]).origin)) > REICH:
		return
	if main.money < preis(id):
		main._tell(s, "Zu wenig Geld: %s gebraucht." % main.fmt(preis(id)))
		return
	kaufen(id, main._pname(s))


## Host: bezahlen und hinstellen
func kaufen(id: String, wer: String) -> void:
	main.money -= preis(id)
	main.prog.get_or_add("wuensche", {})[id] = true
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat etwas für alle gekauft: %s!" % [wer, tr(LISTE[id][0])])
	da.rpc(id)


@rpc("authority", "call_local", "reliable")
func da(id: String) -> void:
	main.prog.get_or_add("wuensche", {})[id] = true
	takt = 0.0
	if headless:
		return
	var o := ort(LISTE[id][3]).origin
	main.play_sfx("kasse", o)
	main.play_sfx("fanfare", o, -6.0)
	main.confetti_at(o + Vector3(0, 2.4, 0))


func target(_p: Vector3) -> Array:
	var da_: Array = bretter.keys()
	var i: int = main.interact.bester(da_.map(func(wo): return [ort(wo) * Vector3(0, 1.3, 0), 3.4, 0.7]), self)
	return [] if i < 0 else [bretter[da_[i]].id]


func prompt(t: Array) -> String:
	return "[E] %s kaufen: %s Geld" % [tr(LISTE[t[0]][0]), main.fmt(preis(t[0]))]


func use(t: Array) -> void:
	req_kaufen.rpc_id(1, t[0])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var merk := [lp.global_position, main.money, main.prog.get("wuensche"), main.unlocked_zone, main.prog.get("spaet", {}).duplicate(true), main.prog.get("lvl", 0)]
	main.prog.erase("wuensche")
	main.prog.get_or_add("spaet", {}).get_or_add("e", {})["6"] = 1
	for id in LISTE:
		if main.icon_tex(LISTE[id][5]) == null or not LISTE[id][3] in orte():
			f.append("wunsch %s Bild oder Ort" % id)
	main.unlocked_zone = 6
	if not offen().is_empty():
		f.append("wunsch zu früh %s" % [offen()])
	main.unlocked_zone = int(LISTE.regenbogen[1])
	main.prog.lvl = 0
	var frueh := _dran("regenbogen")
	main.prog.lvl = main.lvl_fuer_zone(main.unlocked_zone + 1) - 2  # noch ein Level fehlt
	if frueh or not _dran("regenbogen") or _dran("klopsine"):
		f.append("wunsch mitten in der Zone kommt falsch")
	main.prog.lvl = 999
	main.unlocked_zone = main.MAX_ZONE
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
		main.money = preis(id) + 5.0
		req_kaufen(id)
		req_kaufen(id)
		if not hat(id) or absf(main.money - 5.0) > 0.01:
			f.append("wunsch %s kauft falsch, übrig %.1f" % [id, main.money])
	print("WUENSCHE ", LISTE.keys().map(func(id): return "%s %s" % [id, main.fmt(preis(id))]), " Zonen-Preise ", range(6, 26).map(func(q): return main.fmt(main.zone_preis_fest(q))))
	if not offen().is_empty():
		f.append("wunsch bleibt offen %s" % [offen()])
	lp.global_position = merk[0]
	main.money = merk[1]
	main.prog.erase("wuensche")
	if merk[2] != null:
		main.prog["wuensche"] = merk[2]
	main.unlocked_zone = merk[3]
	main.prog["spaet"] = merk[4]
	main.prog.lvl = merk[5]
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	pass
