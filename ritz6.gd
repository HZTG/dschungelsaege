extends Node
## Update 115 Namen ritzen mit Sinn (holz2.gd ritzt, hier steht, was es bedeutet):
## - Freunde ritzen ihren Namen dazu: ab zwei Namen wird es eine Herz-Ritzung. Mehr Namen = mehr Holzgeld
##   (1 Name x2, 2 Namen x2,75, 3 x3,25, 4 x3,5). Fällt ein Herz-Baum, bekommen alle Namen Herz-Kraft (2 min stärker hacken).
## - Geritzte Bäume bleiben als Erinnerung: der Stumpf behält die Ritzung (mit Datum).
## - Ritz-Sammlung: eine Tafel im Camp zeigt die letzten 12 Erinnerungsbäume als Rinden-Plaketten.
##   Meilensteine (5, 15, 30, 60, 100 Bäume) geben dem Team einen Geld-Bonus.
## Daten: prog.ritz {idx: [name, yaw, name2, ...]} (holz2), prog.w6.sammlung [[namen, zone, datum]], prog.w6.ritz_n,
## prog.w6.stuempfe {idx: [namen, datum]}.

var main: Node
var w: Node
var headless := DisplayServer.get_name() == "headless"
const MULT := [1.0, 2.0, 2.75, 3.25, 3.5]
const MAX_NAMEN := 4
const MEILEN := [5, 15, 30, 60, 100]
const PLAKETTEN := 12
const MAX_STUEMPFE := 80
const TAFEL_PLATZ := AABB(Vector3(-2.2, 0.1, -0.8), Vector3(4.4, 3.4, 1.6))

var tafel: Node3D
var plaketten: Array = []   # [Node3D, Label3D, Herz]
var kopf: Label3D
var sig := ""
var stumpf_lbl := {}        # idx -> Node3D
var acc := 0.0
var platz_t := 0.0
var platziert := 0


func namen(e: Array) -> Array:
	var n := [str(e[0])]
	for i in range(2, e.size()):
		n.append(str(e[i]))
	return n


func mult(idx: int) -> float:
	var e = main.prog.get("ritz", {}).get(str(idx))
	if e == null:
		return 1.0
	return MULT[clampi(namen(e).size(), 0, MAX_NAMEN)]


func darf_dazu(idx: int) -> bool:
	var e = main.holz2.ritz.get(idx) if main.holz2 else null
	if e == null:
		return true
	var nm := namen(e)
	return nm.size() < MAX_NAMEN and not nm.has(str(main.local_player.player_name))


func prompt_text(idx: int) -> String:
	var e = main.holz2.ritz.get(idx) if main.holz2 else null
	if e == null:
		return "[E] Deinen Namen in die Rinde ritzen (Holzgeld x2)"
	var n := namen(e).size()
	return "[E] Deinen Namen zu %s dazuritzen: Herz-Ritzung, Holzgeld x%s" % [" & ".join(namen(e)), main.SPRACHE.komma(str(MULT[mini(n + 1, MAX_NAMEN)]))]


## Ritzung an Baum oder Stumpf: Name(n), ab zwei Namen in einem Herz
func ritzung(e: Array, datum := "") -> Node3D:
	var nm := namen(e)
	var n := Node3D.new()
	var l := Label3D.new()
	l.text = ("%s\nwar hier" % nm[0]) if nm.size() == 1 else "\n+ ".join(nm)
	if datum != "":
		l.text += "\n" + datum
	l.font_size = 34 if nm.size() <= 2 else 26
	l.pixel_size = 0.0022
	l.modulate = Color(0.22, 0.12, 0.05)
	l.outline_modulate = Color(0.8, 0.6, 0.38)
	l.outline_size = 5
	l.double_sided = false
	n.add_child(l)
	if nm.size() >= 2:
		var h := MeshInstance3D.new()
		h.mesh = main.glb_mesh(w.GLB, "Herz")
		h.position = Vector3(0, -0.02, -0.01)
		h.rotation.y = PI
		h.scale = Vector3.ONE * (0.75 + 0.12 * nm.size())
		n.add_child(h)
	return n


# ================================================================ Host

## holz2.req_ritzen: es gibt schon eine Ritzung -> Namen dazu. Gibt den neuen Eintrag zurück ([] = geht nicht)
func dazu(s: int, idx: int) -> Array:
	var rz: Dictionary = main.prog.get("ritz", {})
	var e: Array = rz.get(str(idx), [])
	var wer: String = main._pname(s)
	if e.is_empty() or namen(e).has(wer) or namen(e).size() >= MAX_NAMEN:
		return []
	e.append(wer)
	rz[str(idx)] = e
	main._send_team(0, "%s hat sich zu %s in die Rinde geritzt: Herz-Baum, Holzgeld x%s!" % [wer, " & ".join(namen(e).slice(0, -1)), main.SPRACHE.komma(str(MULT[namen(e).size()]))])
	return e


## holz2.ritz_gefaellt: ein Namensbaum ist gefallen -> Erinnerung, Sammlung, Herz-Kraft, Meilenstein
func gefaellt(idx: int, chopper: int, e: Array) -> void:
	var nm := namen(e)
	var datum := Time.get_date_string_from_system()
	var dd = w.d()
	var sa: Array = dd.get("sammlung", [])
	sa.append([nm, int(main.tree_zone(idx)), datum])
	if sa.size() > 40:
		sa.pop_front()
	dd["sammlung"] = sa
	dd["ritz_n"] = int(dd.get("ritz_n", 0)) + 1
	var stp: Dictionary = dd.get("stuempfe", {})
	stp[str(idx)] = [nm, datum]
	if stp.size() > MAX_STUEMPFE:
		stp.erase(stp.keys()[0])
	dd["stuempfe"] = stp
	if nm.size() >= 2:  # Herz-Baum: alle mit Namen drauf bekommen Herz-Kraft
		var jetzt := Time.get_ticks_msec() * 0.001
		for pl in main.players_node.get_children():
			if nm.has(str(pl.player_name)):
				var pid: int = pl.peer_id
				if not main.buffs.has(pid):
					main.buffs[pid] = {}
				main.buffs[pid]["power"] = maxf(float(main.buffs[pid].get("power", 0.0)), jetzt + 120.0)
				main._send_inv(pid)
		herz_fx.rpc(main.tree_pos(idx))
		main._send_team(0, "Herz-Baum gefällt! %s: 2 Minuten Herz-Kraft (doppelt hacken)." % " & ".join(nm))
	var n := int(dd.ritz_n)
	if n in MEILEN:
		var geld: float = main.zone_value(main.unlocked_zone) * 40.0 * float(MEILEN.find(n) + 1)
		main.money += geld
		main._send_team(0, "Ritz-Sammlung: %d Erinnerungsbäume! Bonus fürs Team: %s" % [n, main.fmt(geld)])
	w.senden()


@rpc("authority", "call_local", "reliable")
func herz_fx(p: Vector3) -> void:
	if headless:
		return
	for i in 7:
		var h := MeshInstance3D.new()
		h.mesh = main.glb_mesh(w.GLB, "Herz")
		h.scale = Vector3.ONE * 2.0
		main.add_child(h)
		h.global_position = p + Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1))
		var tw := h.create_tween().set_parallel()
		tw.tween_property(h, "global_position", h.global_position + Vector3(randf_range(-1.5, 1.5), 4.0 + randf() * 2.0, randf_range(-1.5, 1.5)), 1.8).set_ease(Tween.EASE_OUT)
		tw.tween_property(h, "rotation:y", randf_range(-3, 3), 1.8)
		tw.chain().tween_property(h, "scale", Vector3.ZERO, 0.3)
		tw.chain().tween_callback(h.queue_free)
	main.play_sfx("fanfare", p, -6.0, 1.2)


# ================================================================ Tafel im Camp + Stümpfe

func bauen() -> void:
	tafel = Node3D.new()
	tafel.name = "RitzTafel"
	main.add_child(tafel)
	w.modell("RitzTafel", tafel, Vector3.ZERO, AABB(Vector3(-1.9, 0, -0.2), Vector3(3.8, 3.1, 0.4)), w.PLATZ_GLB)
	kopf = w.schild("RITZ-SAMMLUNG", Vector3(0, 2.72, -0.15), tafel, 30)
	for i in PLAKETTEN:
		var x := -1.32 + (i % 4) * 0.88
		var y := 2.25 - (i / 4) * 0.5
		var pl: MeshInstance3D = w.modell("RitzPlakette", tafel, Vector3(x, y, -0.11))
		pl.rotation.y = 0.0
		var l := Label3D.new()
		l.font_size = 22
		l.pixel_size = 0.0021
		l.modulate = Color(0.22, 0.12, 0.05)
		l.outline_size = 0
		l.position = Vector3(0, 0, -0.065)
		l.rotation.y = PI
		l.double_sided = false
		pl.add_child(l)
		var hz := MeshInstance3D.new()
		hz.mesh = main.glb_mesh(w.GLB, "Herz")
		hz.position = Vector3(0.3, 0.1, -0.06)
		hz.scale = Vector3.ONE * 0.35
		hz.visible = false
		pl.add_child(hz)
		plaketten.append([pl, l, hz])
	_platz()


func _platz() -> void:
	if tafel:
		w.platz(tafel, TAFEL_PLATZ, main.FIRE_POS, [9.0, 11.0, 13.0, 15.0, 18.0], main.FIRE_POS)


func plaetze() -> Array:
	return [] if tafel == null else [[tafel, TAFEL_PLATZ]]


func _process(delta: float) -> void:
	if tafel == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 6.0) or (platziert == 1 and platz_t > 11.0):
		platziert += 1
		_platz()
	if headless:
		return
	acc += delta
	if acc < 0.7:
		return
	acc = 0.0
	var sa: Array = w.d().get("sammlung", [])
	var s := str(sa.size()) + str(w.d().get("ritz_n", 0)) + (str(sa.back()) if not sa.is_empty() else "")
	if s != sig:
		sig = s
		for i in PLAKETTEN:
			var p: Array = plaketten[i]
			var k := sa.size() - 1 - i
			(p[0] as MeshInstance3D).material_override = null if k >= 0 else main.funktionen.umriss()
			(p[1] as Label3D).modulate = Color(0.22, 0.12, 0.05) if k >= 0 else Color(0.85, 0.75, 0.6)
			if k < 0:
				(p[1] as Label3D).text = ["Ritze deinen Namen\nin einen Baum.", "Ritze mit einem Freund\nin denselben Baum.", "Hier ist Platz für\neine Erinnerung."][mini(2, i - sa.size())]
				(p[1] as Label3D).font_size = 44
				(p[1] as Label3D).pixel_size = 0.0021 * minf(0.9, 330.0 / main.font_bold.get_multiline_string_size(tr(p[1].text), HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x)
				(p[2] as Node3D).visible = false
			else:
				(p[1] as Label3D).font_size = 22
				(p[1] as Label3D).pixel_size = 0.0021
				var e: Array = sa[k]
				(p[1] as Label3D).text = "%s\nZone %d · %s" % [" + ".join(e[0]), int(e[1]), str(e[2]).substr(5)]
				(p[2] as Node3D).visible = (e[0] as Array).size() >= 2
	_stumpf_stream()


## Erinnerungs-Stümpfe in der Nähe zeigen
func _stumpf_stream() -> void:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var pp: Vector3 = main._flat(lp.global_position)
	var stp: Dictionary = w.d().get("stuempfe", {})
	for idx in stumpf_lbl.keys():
		if not stp.has(str(idx)) or main.t_state[idx] != 1 or main.tree_pos(idx).distance_to(pp) > 60.0:
			stumpf_lbl[idx].queue_free()
			stumpf_lbl.erase(idx)
	for k in stp:
		var idx := int(k)
		if stumpf_lbl.has(idx) or idx < 0 or idx >= main.t_state.size() or main.t_state[idx] != 1 or main.tree_pos(idx).distance_to(pp) > 50.0:
			continue
		var e: Array = stp[k]
		var yaw := float(abs(hash(idx)) % 628) / 100.0
		var d := Vector3(sin(yaw), 0, cos(yaw))
		var n := ritzung([e[0][0], yaw] + (e[0] as Array).slice(1), str(e[1]))
		main.add_child(n)
		n.global_position = main.tree_pos(idx) + d * (main.tree_r(idx) * 1.02 + 0.04) + Vector3(0, 0.45, 0)
		n.rotation.y = yaw
		n.scale = Vector3.ONE * 0.8
		stumpf_lbl[idx] = n


func blick() -> Array:
	if tafel == null or not w.schaut(tafel.global_position + Vector3(0, 1.8, 0), 9.0, 0.85):
		return []
	var n := int(w.d().get("ritz_n", 0))
	var herz := 0
	for e in w.d().get("sammlung", []):
		if (e[0] as Array).size() >= 2:
			herz += 1
	var naechste := 0
	for m in MEILEN:
		if m > n:
			naechste = m
			break
	var s := "[b]Ritz-Sammlung[/b]  ·  %d Erinnerungsbäume, %d Herz-Bäume" % [n, herz]
	s += "\nSchau einen Baum an, [E]: Namen ritzen (Holzgeld x2)."
	s += "\nFreunde ritzen dazu: Herz-Ritzung, bis x3,5 und Herz-Kraft beim Fällen."
	if naechste > 0:
		s += "\n[color=#6b4a1e]Nächster Team-Bonus bei %d Bäumen[/color]" % naechste
	return [tafel.global_position + Vector3(0, 2.0, 0) + tafel.global_transform.basis.x * 2.4, main.icon_tex("st_huette"), s]


func selbsttest(fails: Array) -> void:
	var alt = main.prog.get("ritz", {}).duplicate(true)
	var alt_w = w.d().duplicate(true)
	var alt_g: float = main.money
	main.prog["ritz"] = {"5": ["Anna", 0.0]}
	if mult(5) != 2.0:
		fails.append("ritz-mult1")
	var e := dazu(1, 5)
	if e.is_empty() or mult(5) != 2.75:
		fails.append("ritz-dazu %s %.2f" % [str(e), mult(5)])
	if not dazu(1, 5).is_empty():
		fails.append("ritz-doppelt")
	gefaellt(5, 1, e)
	if int(w.d().get("ritz_n", 0)) != int(alt_w.get("ritz_n", 0)) + 1 or not w.d().get("stuempfe", {}).has("5"):
		fails.append("ritz-sammlung")
	main.prog["ritz"] = alt
	main.prog["w6"] = alt_w
	main.money = alt_g
