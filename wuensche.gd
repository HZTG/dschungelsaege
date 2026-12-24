extends Node
## vv-mitte: Wünsche für viel Geld. Ab Zone 7 ist alles Nützliche bezahlt, hier kauft man Sachen nur zum Spaß: man sieht sie in der Welt
## und benutzt sie zusammen. Nichts davon macht stärker oder reicher. Neben jedem Ding steht ein Holzbrett mit dem nächsten Wunsch.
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
	"ziel3": ["Riesen-Trommel", 8, 3.2, "schiff", "Von hier hüpft ihr noch einmal hoch", "ww_trommel"],
	"tier_tukan": ["Holz-Tukan", 9, 3.0, "karussell", "Noch ein Tier fürs Karussell", "wd_tier2"],
	"tier_krokodil": ["Holz-Krokodil", 9, 3.4, "karussell", "Noch ein Tier fürs Karussell", "wd_tier3"],
	"tier_affe": ["Holz-Affe", 10, 3.0, "karussell", "Noch ein Tier fürs Karussell", "wd_tier4"],
	"tier_schildkroete": ["Holz-Schildkröte", 11, 2.6, "karussell", "Noch ein Tier fürs Karussell", "wd_tier5"],
	"seifenblasen": ["Seifenblasen", 11, 2.9, "elefant", "Der Elefant pustet Seifenblasen", "wd_elefant"],
	"regenbogen": ["Regenbogen", 12, 2.6, "elefant", "Leuchtet hinter dem Elefanten, wenn er spritzt", "ww_regenbogen"],
	"klopsine": ["Klopsine", 12, 2.4, "wippe", "Noch ein dickes Kapi für die Wippe", "wd_klops"],
}
const ORT := {"schiff": "Schiff im Baum", "karussell": "Tier-Karussell", "elefant": "Riesen-Elefant", "wippe": "Kapi-Wippe"}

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
	return main.draussen.spaet.entdeckt(6) if wo == "schiff" else main.baustellen.steht(wo) and fk.get(wo).node != null


## der nächste Wunsch an diesem Ort, "" = gerade keiner
func naechster(wo: String) -> String:
	if not steht(wo):
		return ""
	for id in LISTE:
		if LISTE[id][3] == wo and not hat(id):
			return id if int(main.unlocked_zone) >= int(LISTE[id][1]) else ""
	return ""


## Hier steht das Brett, vorne ist -Z
func ort(wo: String) -> Transform3D:
	if CAMP.has(wo):
		return fk.get(wo).node.global_transform * Transform3D(Basis(Vector3.UP, CAMP[wo][1]), CAMP[wo][0])
	return main.draussen.spaet.dinge[6].xf() * Transform3D(Basis(), Vector3(-6.4, 0, -8.6))


## Alles, was man gerade kaufen kann: [id, ...] (raten.gd, simbot.gd)
func offen() -> Array:
	return ORT.keys().map(naechster).filter(func(id): return id != "")


func _process(delta: float) -> void:
	takt -= delta
	if takt > 0.0 or main == null or not main.in_game or main.local_player == null or main.draussen == null:
		return
	takt = 0.5
	for wo in ORT:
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
	var orte := bretter.keys()
	var i: int = main.interact.bester(orte.map(func(wo): return [ort(wo) * Vector3(0, 1.3, 0), 3.4, 0.7]), self)
	return [] if i < 0 else [bretter[orte[i]].id]


func prompt(t: Array) -> String:
	return "[E] %s kaufen: %s Geld" % [tr(LISTE[t[0]][0]), main.fmt(preis(t[0]))]


func use(t: Array) -> void:
	req_kaufen.rpc_id(1, t[0])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var merk := [lp.global_position, main.money, main.prog.get("wuensche"), main.unlocked_zone, main.prog.get("spaet", {}).duplicate(true)]
	main.prog.erase("wuensche")
	main.prog.get_or_add("spaet", {}).get_or_add("e", {})["6"] = 1
	for id in LISTE:
		if main.icon_tex(LISTE[id][5]) == null or not ORT.has(LISTE[id][3]):
			f.append("wunsch %s Bild oder Ort" % id)
	main.unlocked_zone = 6
	if not offen().is_empty():
		f.append("wunsch zu früh %s" % [offen()])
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
	print("WUENSCHE ", LISTE.keys().map(func(id): return "%s %s" % [id, main.fmt(preis(id))]), " Zonen-Preise ", range(6, 14).map(func(q): return main.fmt(main.zone_preis_fest(q))))
	if not offen().is_empty():
		f.append("wunsch bleibt offen %s" % [offen()])
	lp.global_position = merk[0]
	main.money = merk[1]
	main.prog.erase("wuensche")
	if merk[2] != null:
		main.prog["wuensche"] = merk[2]
	main.unlocked_zone = merk[3]
	main.prog["spaet"] = merk[4]
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	pass
