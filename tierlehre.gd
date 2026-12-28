extends "res://spassort.gd"
## Update 170 Nicht nur der Waschbär lernt dazu: jeder Begleiter (tiere.gd) lernt eine eigene Sache, indem er sie tut.
## - Katze: fischt am Angelteich. - Kapi: schnüffelt im Wald Futter auf. - Eule: fliegt nachts zum nächsten Riesenbaum voraus.
## - Äffchen (neu): macht dir das Hacken nach und legt Holz ins Lager. - Papagei Paco: hört beim Fällen zu und lernt neue Sätze.
## Der Host zählt die Übung in main.prog.begl[Name].ue.eigen und in main.prog.paco {n: Bäume, s: Sätze}.

const FIG2 := preload("res://figuren.gd")
const LEHRE := {
	"katze": {"was": "Fischen", "stufen": ["", "bekommt nur nasse Pfoten", "erwischt ab und zu einen Fisch", "wartet geduldig wie ein Stein", "die Fische kennen sie", "Königin vom Angelteich"]},
	"kapi": {"was": "Schnüffeln", "stufen": ["", "riecht vor allem sich selbst", "findet manchmal etwas", "gute Nase", "sehr gute Nase", "riecht Melonen durch Stein"]},
	"eule": {"was": "Riesen finden", "stufen": ["", "sieht Riesen gleich nebenan", "sieht schon etwas weiter", "sieht weit", "sieht sehr weit", "kennt jeden Riesen mit Namen"]},
	"affe": {"was": "Nachmachen", "stufen": ["", "haut meistens daneben", "trifft jeden dritten Schlag", "ein guter Lehrling", "hackt fast wie du", "tut so, als hätte er es dir beigebracht"]},
}
const SCHRITTE := [0, 3, 9, 18, 30]
const TAG_MAX := 20
const WEIT := [0.0, 50.0, 80.0, 120.0, 170.0, 230.0]
const PATZER := {"katze": ["Nass.", "Der Fisch war schneller.", "Ein Stiefel. Pfui."], "kapi": ["Ein Stein. Ein schöner.", "Nur eine Pfütze.", "Hatschi!"],
	"eule": ["Huhu? Hier ist keiner groß."], "affe": ["Daneben!", "Aua, mein Daumen!", "Uh? Wo ist der Baum?"]}
const PACO_JE := 30
const PACO := ["Paco hat das gesagt!", "Wer sägt, der bleibt!", "Achtung! Kraaa! Zu spät.", "Paco kann rechnen! Zwei plus Keks!", "Psst! Der Baum hört mit!", "Kraaa! Mein Holz! Na gut, unser Holz.",
	"Früher war mehr Ast!", "Paco ist kein Huhn! Merk dir das!", "Linksrum! Nein! Anders links!", "Baum fällt! Paco nicht!"]

var cd := {}        # Host: Name -> Sekunden
var tour := {}      # alle: Name -> {t, ort, item, satz}
var teich := Vector3.ZERO


func _ready() -> void:
	teich = LP.ort("teich")
	teich.y = 0.0


func eintrag(wer: String) -> Dictionary:
	var e: Dictionary = main.prog.get("begl", {}).get(wer, {})
	return e if LEHRE.has(str(e.get("a", ""))) else {}


## Können 1 bis 5, 0 = hat keinen Begleiter, der hier lernt
func kann(wer: String) -> int:
	var e := eintrag(wer)
	if e.is_empty():
		return 0
	var n := int(e.get("ue", {}).get("eigen", 0))
	return SCHRITTE.filter(func(s): return n >= s).size()


func effekt(wer: String) -> String:
	var e := eintrag(wer)
	if e.is_empty():
		return ""
	var a: Dictionary = LEHRE[str(e.a)]
	return "%s: %s" % [tr(a.was), tr(a.stufen[kann(wer)])]


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty():
		return
	for n in tour.keys():
		tour[n].t = float(tour[n].t) + delta
		if tour[n].t > 8.0:
			tour.erase(n)
	if multiplayer.is_server() and not main.prog.get("begl", {}).is_empty():
		for p in main.players_node.get_children():
			var wer: String = p.player_name
			if eintrag(wer).is_empty() or not passt(p):
				continue
			cd[wer] = float(cd.get(wer, 25.0)) - delta
			if float(cd[wer]) <= 0.0:
				cd[wer] = randf_range(80.0, 120.0) - 7.0 * kann(wer)
				los(p)


## Ist der Begleiter gerade dort, wo er üben kann?
func passt(p: Node3D) -> bool:
	match str(eintrag(p.player_name).get("a", "")):
		"katze":
			return main._flat(p.global_position).distance_to(teich) < 14.0
		"kapi":
			return main._flat(p.global_position).distance_to(main.CENTER) > 85.0
		"eule":
			return main.is_night() and main._flat(p.global_position).distance_to(main.CENTER) > 85.0
		"affe":
			return Time.get_ticks_msec() - int(main.last_hit.get(p.peer_id, -99999)) < 6000
	return false


func los(p: Node3D) -> String:
	var wer: String = p.player_name
	var a := str(eintrag(wer).a)
	var k := kann(wer)
	var hier: Vector3 = main._flat(p.global_position)
	var ort := hier + Vector3(randf_range(-4.0, 4.0), 0, randf_range(-4.0, 4.0))
	var item := ""
	var satz := ""
	var klappt: bool = randf() < 0.2 + 0.15 * k and fk.heute_frei(p.peer_id, "lehre", TAG_MAX)
	match a:
		"katze":
			ort = teich + (hier - teich).normalized() * 4.2
			item = "fisch" if klappt else ""
		"kapi":
			item = ["banane", "kokos", "melone", "harz"].pick_random() if klappt else ""
		"eule":
			var r := riese(hier, WEIT[k])
			klappt = r != Vector3.INF
			if klappt:
				ort = hier + (r - hier).normalized() * minf(9.0, hier.distance_to(r))
				satz = "Huhu! Da drüben steht ein Riese. Noch %d Meter." % int(hier.distance_to(r))
		"affe":
			ort = hier + Vector3(randf_range(-2.0, 2.0), 0, randf_range(-2.0, 2.0))
			if klappt:
				var n := 1 + k / 3
				main.wood_store += n
				main._fill_racks()
				satz = "Uh uh! %d Holz fürs Lager!" % n
	if not klappt:
		satz = PATZER[a].pick_random()
	if klappt and a != "eule":
		fk.heute_plus(p.peer_id, "lehre")
	tour_fx.rpc(wer, ort, item, satz)
	if item != "":
		var peer: int = p.peer_id
		get_tree().create_timer(5.5).timeout.connect(func():
			if main._player(peer):
				main._give(peer, item, 1))
	ueben(wer)
	return item if item != "" else satz


func riese(von: Vector3, weit: float) -> Vector3:
	var best := Vector3.INF
	for i in main.gross_f:
		if main.t_state[i] == 0 and main.t_zone[i] <= main.unlocked_zone:
			var o: Vector3 = main._flat(main.tree_pos(i))
			if o.distance_to(von) < weit:
				weit = o.distance_to(von)
				best = o
	return best


func ueben(wer: String) -> void:
	var vor := kann(wer)
	var e: Dictionary = main.prog.begl[wer]
	var u: Dictionary = e.get("ue", {})
	u["eigen"] = mini(int(u.get("eigen", 0)) + 1, 99)
	e["ue"] = u
	if kann(wer) > vor:
		main._send_team(0, "%s hat geübt! %s: %s." % [str(e.get("n", "")), LEHRE[str(e.a)].was, LEHRE[str(e.a)].stufen[kann(wer)]])
		main.sync_prog.rpc(main.prog)


## Aus funktionen.on_fell: Paco hört zu und lernt alle dreißig Bäume einen Satz
func on_fell(_s: int, _i: int) -> void:
	if main.papagei_lvl() <= 0:
		return
	var d: Dictionary = main.prog.get_or_add("paco", {"n": 0, "s": 0})
	if int(d.s) >= PACO.size():
		return
	d.n = int(d.n) + 1
	if int(d.n) >= PACO_JE:
		d.n = 0
		d.s = int(d.s) + 1
		main._send_team(0, "Papagei Paco hat einen neuen Satz gelernt: %s" % PACO[int(d.s) - 1])
		main.sync_prog.rpc(main.prog)


## main._parrot_visuals: was Paco gerade sagt. Neu Gelerntes sagt er am liebsten
func paco_satz() -> String:
	var n := int(main.prog.get("paco", {}).get("s", 0))
	return PACO[randi() % n] if n > 0 and randf() < 0.65 else main.PARROT_TALK.pick_random()


# ---------------------------------------------------------------- Zu sehen bei allen (tiere._comp_tick)

@rpc("authority", "call_local", "reliable")
func tour_fx(wer: String, ort: Vector3, item: String, satz: String) -> void:
	tour[wer] = {"t": 0.0, "ort": ort, "item": item, "satz": satz, "da": false}


## Wohin der Begleiter gerade will (Vector3.INF = wie immer neben seinen Freund)
func ziel(wer: String, c: Dictionary, delta: float) -> Vector3:
	var u: Dictionary = tour.get(wer, {})
	if u.is_empty() or float(u.t) > 5.0:
		return Vector3.INF
	var n: Node3D = c.node
	if main._flat(n.global_position).distance_to(main._flat(u.ort)) < 0.9 and c.art != "eule":
		c.t = maxf(float(c.t), 0.2)
		c.mesh.rotation.z = sin(Time.get_ticks_msec() * 0.02) * 0.14   # buddelt, tatzt, hackt
		if fmod(float(u.t), 0.4) < delta:
			main.chips(n.global_position + Vector3(0, 0.25, 0), {"katze": Color(0.6, 0.85, 1.0), "kapi": Color(0.45, 0.33, 0.2)}.get(c.art, Color(0.9, 0.72, 0.45)), 7)
			main.play_sfx({"katze": "spritz", "kapi": "raschel"}.get(c.art, "chop"), n.global_position, -9.0, 1.4)
	else:
		c.mesh.rotation.z = 0.0
	if not u.da and float(u.t) > 4.3:
		u.da = true
		c.mesh.rotation.z = 0.0
		main.float_text(n.global_position + Vector3(0, 1.4, 0), (tr(main.ITEMS[u.item].name) + "!") if u.item != "" else str(u.satz), Color(1, 0.92, 0.7), 60)
		main.play_sfx({"katze": "schnurr", "eule": "huhu"}.get(c.art, "pop"), n.global_position, -5.0)
	return u.ort + Vector3(0, n.global_position.y - float(u.ort.y), 0)


## Das Äffchen: gleiche Figur wie die Affen im Camp, nur klein, mit eigener kleiner Axt
func bauen_figur(root: Node3D) -> Node3D:
	var f: Dictionary = FIG2.bauen(main, root, "affe", Vector3.ZERO, 0.0, 0, "Hut_faeller")
	var ax: Node3D = fk.teil(null_knoten(f), "werkzeug", "Tool0", Vector3.ZERO, 0.0, 0.7)
	ax.rotation.x = PI / 2
	f.n.set_meta("f", f)
	return f.n


func null_knoten(f: Dictionary) -> Node3D:
	var h := Node3D.new()
	h.position = f.hand
	f.arm_r.add_child(h)
	return h


func affe_tick(c: Dictionary, moved: float) -> void:
	var f: Dictionary = c.mesh.get_meta("f")
	var t := Time.get_ticks_msec() * 0.001
	var arbeitet: bool = float(c.t) > 0.0
	f.arm_r.rotation.x = 1.4 + sin(t * 14.0) * 1.0 if arbeitet else (sin(t * 11.0) * 0.6 if moved > 0.005 else 0.15)
	f.arm_l.rotation.x = -sin(t * 11.0) * 0.6 if moved > 0.005 else 0.1
	f.kopf.rotation.y = sin(t * 0.9) * 0.4
	f.bein_l.rotation.x = sin(t * 11.0) * 0.7 if moved > 0.005 else 0.0
	f.bein_r.rotation.x = -f.bein_l.rotation.x


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var e: Array = FIG2.pruefen(main)
	var alt = main.prog.get("begl")
	var paco = main.prog.get("paco")
	var war := [main.prog.get("papagei"), main.wood_store, main.prog.get("tag_limit")]
	var p = main._player(1)
	var wer: String = main._pname(1)
	for a in LEHRE:
		if not main.tiere.ARTEN.has(a) or LEHRE[a].stufen.size() != 6:
			e.append("tierlehre %s" % a)
		main.prog["begl"] = {wer: {"a": a, "g": 80.0, "f": 0, "n": "Test"}}
		if kann(wer) != 1:
			e.append("tierlehre Anfang %s" % a)
		for i in 30:
			ueben(wer)
		if kann(wer) != 5 or effekt(wer) == "":
			e.append("tierlehre üben %s %d" % [a, kann(wer)])
		main.prog.erase("tag_limit")
		if los(p) == "" or not tour.has(wer):
			e.append("tierlehre Ausflug %s" % a)
		tour.clear()
	main.prog["papagei"] = 1
	main.prog.erase("paco")
	for i in PACO_JE * 2 + 1:
		on_fell(1, 0)
	if int(main.prog.paco.s) != 2 or int(main.prog.paco.n) != 1:
		e.append("tierlehre Paco %s" % str(main.prog.paco))
	main.wood_store = war[1]
	for x in [["begl", alt], ["paco", paco], ["papagei", war[0]], ["tag_limit", war[2]]]:
		if x[1] == null:
			main.prog.erase(x[0])
		else:
			main.prog[x[0]] = x[1]
	return e


func posen() -> void:
	for a in ["katze", "affe"]:
		main.shot_posen.append(["t170_lehre_" + a, func():
			var wer: String = main.local_player.player_name
			main.prog["begl"] = {wer: {"a": a, "g": 90.0, "f": 9, "n": "Mieze" if a == "katze" else "Zacki", "ue": {"eigen": 12}}}
			var o: Vector3 = teich + Vector3(-3.2, 0, 7.5) if a == "katze" else main.FIRE_POS + Vector3(6.5, 0, 6.5)
			main._pose(o, teich if a == "katze" else main.FIRE_POS, -0.35)
			await get_tree().create_timer(1.2).timeout
			tour_fx(wer, teich + (o - teich).normalized() * 4.2 if a == "katze" else o + (main.FIRE_POS - o).normalized() * 2.6, "", "Uh uh! 2 Holz fürs Lager!" if a == "affe" else "Der Fisch war schneller.")
			await get_tree().create_timer(2.4).timeout])
