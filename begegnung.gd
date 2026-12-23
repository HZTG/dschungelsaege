extends Node3D
## Update 55 Begegnungen (Adrian: "npcs sollen vieleicht abundzu cool mit dir interagieren"):
## Ab und zu spricht dich ein Helfer, Affe, Fritz oder eine Katze in der Naehe an: Sprueche, die zur Lage passen,
## High-Five, kleine Geschenke, Schnick-Schnack-Schnuck mit dem Affen, Fritz bietet ein Lied an.
## Belohnungen gibt der Host (mit Abklingzeit). main.gd legt den Knoten als "Begegnung" auf jedem Rechner an.

var main: Node
var headless := false

const RANGE := 16.0
const OFFER_SECS := 7.0
const HOST_CD := 20.0
const GIFTS := ["banane", "banane", "kokos", "melone", "kokos", "gold", "juwel"]
const GIFT_NAME := {"banane": "eine Banane", "kokos": "eine Kokosnuss", "melone": "eine Melone", "gold": "eine Goldene Frucht", "juwel": "ein Juwel"}
const SSS := ["Schere", "Stein", "Papier"]

var next_t := 40.0
var cur := {}        # {node, kind, name, typ, t, lbl, h}
var cd := {}         # Host: peer -> Zeit der letzten Belohnung


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	if headless:
		return
	var rate := 22050
	var s := PackedFloat32Array()  # Klatsch fuer das High-Five
	s.resize(int(rate * 0.18))
	for i in s.size():
		var t := float(i) / rate
		s[i] = (randf() * 2.0 - 1.0) * (exp(-t * 60.0) + 0.5 * exp(-maxf(0.0, t - 0.012) * 45.0)) * 0.6
	main.sfx["klatsch"] = main._wav(s, rate)


func _me() -> Node3D:
	if main.local_player and is_instance_valid(main.local_player):
		return main.local_player
	return null


func _process(delta: float) -> void:
	if headless or not main.in_game:
		return
	var pl := _me()
	if pl == null:
		return
	if not cur.is_empty():
		_tick(delta, pl)
		return
	next_t -= delta
	if next_t > 0.0:
		return
	next_t = randf_range(35.0, 75.0)
	if main.overlay_kind == "" and not main.build_mode:
		_start(pl)


# ---------------------------------------------------------------- Wer ist in der Naehe?

func _candidates(pp: Vector3) -> Array:
	var out := []
	var hw: Array = main.prog.get("hw", [])
	for i in main.worker_vis.size():
		var w: Dictionary = main.worker_vis[i]
		if is_instance_valid(w.node) and w.node.global_position.distance_to(pp) < RANGE:
			var n: String = String(hw[i].n) if i < hw.size() and hw[i] is Dictionary and hw[i].has("n") else main.helfer_name(i * 5 + int(w.kind))
			out.append({"node": w.node, "kind": "helfer", "name": n, "h": 3.2})
	for m in main.monkeys:
		if is_instance_valid(m.node) and m.node.visible and m.node.global_position.distance_to(pp) < RANGE and not bool(m.get("hold", false)) and not main.schleichen.griffe.has(m.node.get_meta("monkey_index")):
			out.append({"node": m.node, "kind": "affe", "name": "Affe", "h": 2.4})
	if main.sloth and is_instance_valid(main.sloth) and main.sloth.global_position.distance_to(pp) < RANGE:
		out.append({"node": main.sloth, "kind": "fritz", "name": "Fritz", "h": 3.0})
	for bm in [["tukan", "Tiki", 2.7], ["frosch", "Quaki", 2.7], ["rosi", "Rosi", 3.3]]:  # die Band am Lagerfeuer
		var bn = main.band.get(bm[0])
		if bn is Node3D and is_instance_valid(bn) and bn.global_position.distance_to(pp) < RANGE:
			out.append({"node": bn, "kind": "band", "name": bm[1], "h": bm[2]})
	for c in main.cats:
		if is_instance_valid(c.node) and c.node.global_position.distance_to(pp) < RANGE:
			out.append({"node": c.node, "kind": "katze", "name": String(c.name), "h": 1.4})
	return out


func _pick_typ(kind: String) -> String:
	var r := randf()
	match kind:
		"helfer":
			return "spruch" if r < 0.45 else ("highfive" if r < 0.75 else "geschenk")
		"affe":
			return "spruch" if r < 0.4 else ("schnick" if r < 0.75 else "highfive")
		"fritz", "band":
			return "spruch" if r < 0.5 else ("lied" if r < 0.8 else "highfive")
	return "spruch" if r < 0.6 else "geschenk"


func _line(kind: String, pl: Node3D) -> String:
	var night: bool = main.is_night()
	var logs := int(main.carry.get(main._my_id(), 0))
	var lines: Array = []
	match kind:
		"helfer":
			lines = ["Chef! Heute schon was gegessen?", "Ich hab einen Baum gesehen, der hat mich angeguckt.", "Wenn ich groß bin, werd ich Kettensäge.",
				"Hast du die Gummi-Enten gefunden? Ich hör sie quaken...", "In der Glücks-Halle soll einer den Jackpot geknackt haben!",
				"Mein Rücken... aber egal, weiter geht's!", "Schöner Bart übrigens."]
			if night:
				lines += ["Hörst du das auch? ...war nur ein Affe.", "Nachts sind die Bäume irgendwie größer."]
			if logs > 0:
				lines += ["Wow, %d Stämme auf einmal! Respekt." % logs, "Bring die zur Sägemühle, bevor ein Affe sie klaut!"]
		"affe":
			lines = ["Uh uh! Ah ah!", "Ich hab nichts geklaut. Ehrlich.", "Banane? ...Nein? Schade.", "Der Affen-König sagt, du bist okay.",
				"Im Glücksspiel bin ich unschlagbar. Uh uh!"]
			if logs > 0:
				lines += ["Schöne Stämme... sehr schöne Stämme...", "Darf ich mal halten? Nur kurz!"]
		"fritz":
			lines = ["Laaaangsam... ist auch schnell.", "Ich hab heute schon zweimal geblinzelt. Anstrengend.", "Musik macht die Bäume froh.",
				"Psst. Die Band übt heimlich ein neues Lied."]
		"band":
			lines = ["Heute Abend wird gerockt!", "Hast du Bongo trommeln gehört? Der Affe hat Rhythmus!", "Wünsch dir ein Lied bei Fritz!",
				"Ich hab Lampenfieber... ach nee, das ist das Lagerfeuer.", "Klatsch mit! Eins, zwei, drei, vier!"]
		_:
			lines = ["Miau.", "Mrrrau?", "*schnurrt laut*", "*starrt dich an*", "Miau! (Das heißt: Streichel mich.)"]
	var neu: Array = main.hs.gerede(kind)  # Update 158: heute gab es einen Meisterschlag, den hat jeder gesehen
	if not neu.is_empty() and randf() < 0.6:
		lines = neu
	return lines[randi() % lines.size()]


func _start(pl: Node3D) -> void:
	var cs := _candidates(pl.global_position)
	if cs.is_empty() or pl.schleicht:  # wer schleicht, wird nicht angesprochen
		next_t = 12.0  # niemand da, bald nochmal schauen
		return
	cur = cs[randi() % cs.size()]
	cur.typ = _pick_typ(cur.kind)
	cur.t = OFFER_SECS if cur.typ != "spruch" else 5.0
	var text := ""
	match cur.typ:
		"spruch":
			text = _line(cur.kind, pl)
		"highfive":
			text = "Hey %s! High Five?\n[E]" % main._pname(main._my_id())
		"geschenk":
			text = "Hier, ich hab was für dich!\n[E] annehmen" if cur.kind != "katze" else "*legt dir etwas vor die Füße*\n[E] nehmen"
		"schnick":
			text = "Schnick, Schnack, Schnuck?\n[E] spielen"
		"lied":
			text = "Soll ich dir was spielen?\n[E] Lied wünschen"
	var l := Label3D.new()
	l.text = "%s:\n%s" % [cur.name, text]
	l.font_size = 52
	l.outline_size = 14
	l.modulate = Color(1, 0.97, 0.85)
	l.outline_modulate = Color(0.12, 0.08, 0.04)
	if main.font_bold:
		l.font = main.font_bold
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.006
	l.no_depth_test = true
	l.scale = Vector3.ONE * 0.2
	add_child(l)
	cur.lbl = l
	l.global_position = cur.node.global_position + Vector3(0, cur.h, 0)
	l.create_tween().tween_property(l, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("pop", cur.node.global_position, -4.0, 1.4 if cur.kind != "helfer" else 1.0)


func _tick(delta: float, pl: Node3D) -> void:
	cur.t -= delta
	if not is_instance_valid(cur.node) or cur.t <= 0.0 or cur.node.global_position.distance_to(pl.global_position) > RANGE + 6.0:
		_end()
		return
	cur.lbl.global_position = cur.node.global_position + Vector3(0, cur.h, 0)


func _end() -> void:
	if cur.has("lbl") and is_instance_valid(cur.lbl):
		var l: Label3D = cur.lbl
		var tw := l.create_tween()
		tw.tween_property(l, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(l.queue_free)
	cur = {}


# ---------------------------------------------------------------- [E] (main._interact_target)

func target(pp: Vector3) -> Array:
	if cur.is_empty() or cur.typ == "spruch" or cur.get("done", false) or not is_instance_valid(cur.node):
		return []
	if cur.node.global_position.distance_to(pp) < 7.0:
		return ["begegnung"]
	return []


func prompt(_t: Array) -> String:
	return {"highfive": "[E] High Five!", "geschenk": "[E] Geschenk von %s annehmen", "schnick": "[E] Schnick-Schnack-Schnuck mit dem Affen", "lied": "[E] Lied wünschen"}.get(cur.get("typ", ""), "").replace("%s", String(cur.get("name", "")))


func use(_t: Array) -> void:
	if cur.is_empty():
		return
	cur.done = true
	var pos: Vector3 = cur.node.global_position + Vector3(0, cur.h * 0.6, 0)
	match cur.typ:
		"highfive":
			main.play_sfx("klatsch", null, 0.0, randf_range(0.9, 1.1))
			main.float_text(pos, "HIGH FIVE!", Color(1, 0.85, 0.3), 80)
			main.chips(pos, Color(1, 0.9, 0.3), 12)
			_say("Jaaa! Das tat gut!", 2.5)
			req_begegnung.rpc_id(1, "highfive", String(cur.name))
		"geschenk":
			main.play_sfx("pop", null, -2.0, 1.2)
			_say("Gern geschehen!", 2.5)
			req_begegnung.rpc_id(1, "geschenk", String(cur.name))
		"schnick":
			_say("Schnick... Schnack... Schnuck!", 3.5)
			req_begegnung.rpc_id(1, "schnick", String(cur.name))
		"lied":
			_say("Gute Wahl!", 2.0)
			main.fritz_tab = 0
			main.open_overlay("fritz")


func _say(text: String, secs: float) -> void:
	if cur.is_empty() or not is_instance_valid(cur.get("lbl")):
		return
	cur.lbl.text = "%s:\n%s" % [cur.name, text]
	cur.t = secs
	var l: Label3D = cur.lbl
	l.scale = Vector3.ONE * 1.25
	l.create_tween().tween_property(l, "scale", Vector3.ONE, 0.25)


@rpc("any_peer", "call_local", "reliable")
func req_begegnung(typ: String, npc: String) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(cd.get(s, -999.0)) < HOST_CD or main._player(s) == null:
		return
	cd[s] = now
	npc = npc.left(30)
	match typ:
		"highfive":
			var m := maxf(25.0, float(main.zone_value(main.unlocked_zone)) * 10.0)
			main.money += m
			main._send_team(0, "")
			main._tell(s, "High Five mit %s: +%s" % [npc, main.fmt(m)])
		"geschenk":
			var g: String = GIFTS[randi() % GIFTS.size()]
			main._give(s, g, 1)
			main._tell(s, "%s schenkt dir %s!" % [npc, GIFT_NAME[g]])
		"schnick":
			var me := randi() % 3
			var affe := randi() % 3
			var res := (me - affe + 3) % 3  # 0 unentschieden, 1 du gewinnst, 2 Affe gewinnt
			var txt := "Du: %s, Affe: %s. " % [SSS[me], SSS[affe]]
			if res == 1:
				main._give(s, "banane", 2)
				txt += "Gewonnen! Der Affe gibt dir 2 Bananen."
			elif res == 2:
				txt += "Der Affe gewinnt und tanzt."
			else:
				txt += "Unentschieden! Nochmal ein andermal."
			if s == main._my_id():
				schnick_res(txt)
			else:
				schnick_res.rpc_id(s, txt)


@rpc("authority", "call_local", "reliable")
func schnick_res(txt: String) -> void:
	if headless:
		return
	_say(txt, 4.0)
	main.notify_local(txt)
