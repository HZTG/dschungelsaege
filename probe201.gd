extends Node
var main: Node
var t := 0.0
var alt := ""
var z := false
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_process("--probe201" in OS.get_cmdline_user_args())
func log_(s: String) -> void:
	print("P201 %03d %s" % [int(t), s])
var schritt := 0
var alt_e := ""
var alt_r := ""
func _process(d: float) -> void:
	if main == null:
		var c = get_tree().current_scene
		if c and "in_game" in c and c.in_game and c.local_player: main = c
		return
	if main.anfang.phase == "figur": main.anfang._figur_zu()
	if main.anfang.aktiv(): return
	t += d
	Engine.time_scale = 4.0
	if main.overlay_kind == "karten" and int(t) % 4 == 0: main.open_overlay("")
	var j: Dictionary = main.meld.jetzt
	var m: String = "" if j.is_empty() else str(j.titel) + "|" + str(j.text)
	if m != alt:
		alt = m
		if m != "": log_("MELDUNG " + m)
	if t < 40:
		var i: int = main.anfang.baum
		var lp = main.local_player
		if i >= 0:
			var tp: Vector3 = main.tree_pos(i)
			var a := randf() if false else 0.0
			lp.global_position = Vector3(tp.x + main.tree_r(i) + 0.9, lp.global_position.y, tp.z)
			lp.yaw = PI / 2
		if t > 20 and int(main.cfg.tut) < 90: main.tutor.setze(999)
	var e: String = str(main.interact.ziel)
	if e != alt_e and t < 40:
		alt_e = e
		log_("ZIEL %s lernt %s" % [e, main.meld._lernt()])
	if main.hud2.rate_lbl.text != alt_r and t < 60:
		alt_r = main.hud2.rate_lbl.text
		log_("RATE '%s' Geld %s" % [alt_r, main.money])
	if t > 45 and not z:
		z = true
		log_("ZONE 2, spielzeit %s gold %s affen %s" % [main.prog.get("spielzeit"), main.gold_acc, main.anfangs_ruhe()])
		main.money = 100000.0
		main.prog["lvl"] = 5
		for k in 3: main.req_buy("zone")
		log_("offen %d" % main.unlocked_zone)
	if t > 60:
		main.local_player.global_position = main._polar(2 if fmod(t, 60.0) > 20.0 else 1, 1.0, 0.5) + Vector3(0, 1, 0)
	if t > 520: get_tree().quit()
