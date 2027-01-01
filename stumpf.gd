extends "res://wald216.gd"
## Update 216: Stümpfe lassen sich ausgraben. Dreimal [E], dann kippt er mit allen Wurzeln heraus, und darunter steckt etwas: eine Wurm-Familie,
## eine einzelne Socke, ein Maulwurf auf der falschen Etage, noch ein Stumpf ... Danach wächst dort ein neuer Baum.
## Auch von allein kommt der Wald zurück: der Host lässt neben den Wegen alte Stümpfe nachwachsen, und man sieht ihnen dabei zu.
## wachs {Baum: seit wann} verkleinert den Baum in main.tree_teile. Bäume auf Plätzen (Zustand 2) bleiben weg.

const HIEBE := 3
const WEIT := 2.6
const RUHE_S := 150.0          # so lange bleibt ein Stumpf mindestens stehen
const TAKT := 9.0              # so oft sucht der Host einen, der nachwächst
const NEU_S := 60.0            # nach dem Ausgraben
const WACHS_S := 34.0          # so lange dauert das Wachsen
const FUNDE := [["wurm", 5], ["socke", 6], ["maulwurf", 4], ["stumpf", 4], ["karte", 3], ["truhe", 4], ["echo", 3], ["kokos", 4]]
const WURM := [["Raus aus unserem Wohnzimmer!", "Aber schau mal, Schatz: ein Dachfenster!"], ["Endlich Sonne! Ich hatte schon fast keine Farbe mehr.", "Du bist ein Wurm, Bernd. Du hattest nie eine."], ["Wer hat das Dach abgemacht?", "Das war der mit dem Bart. Wink mal, Bernd!"]]
const MAULWURF := ["Zweiter Stock? Ich wollte in den Keller!", "Das hier ist kein Kartoffelsalat. Falsch abgebogen.", "Ist hier die Post? Nein? Dann grabe ich weiter."]
const ECHO := [["HALLO?", "Hier ist besetzt!"], ["IST DA JEMAND?", "Nein, wir sind alle weg!"], ["HUHU!", "Leise! Unten schlafen welche!"]]

var wachs := {}                # Baum -> [Startzeit in ms, Dauer in s]
var graben := {}               # Host: Baum -> Hiebe
var tief := {}                 # Host: Baum -> wie viele kleinere Stümpfe schon kamen
var gefallen := {}             # Host: Baum -> ms
var weg_ := {}                 # Host: Baum -> ms, wann er nachwächst
var takt := 5.0
var bild_t := 0.0
var ziel := -1
var ruhe := false              # Selbsttest


# ---------------------------------------------------------------- Wachsen

## So groß ist Baum i gerade (main.tree_teile), 1 = ausgewachsen
func gross(i: int) -> float:
	var w: Array = wachs[i]
	var u := clampf((Time.get_ticks_msec() - int(w[0])) / (float(w[1]) * 1000.0), 0.0, 1.0)
	return lerpf(0.06, 1.0, smoothstep(0.0, 1.0, u) + 0.05 * sin(u * PI * 9.0) * (1.0 - u))


## main.regrow, auf jedem Rechner
func wachse(i: int, sek := WACHS_S) -> void:
	if headless or ich_ab(main.tree_pos(i)) > 90.0:
		return
	wachs[i] = [Time.get_ticks_msec(), sek]
	main._set_tree_visual(i)
	var o: Vector3 = main.tree_pos(i)
	main.play_sfx("pop", o + Vector3(0, 0.5, 0), -4.0, 0.7)
	main.chips(o + Vector3(0, 0.4, 0), Color(0.5, 0.8, 0.3), 14)


func _wachsen(delta: float) -> void:
	bild_t -= delta
	if bild_t > 0.0:
		return
	bild_t = 0.25 if main.mobile else 0.06
	for i in wachs.keys():
		var fertig: bool = main.t_state[i] != 0 or Time.get_ticks_msec() - int(wachs[i][0]) > float(wachs[i][1]) * 1000.0
		if fertig:
			wachs.erase(i)
			if main.t_state[i] == 0 and ich_ab(main.tree_pos(i)) < 45.0:
				main.play_sfx("pop", main.tree_pos(i) + Vector3(0, 3, 0), 0.0, 0.5)
				main.hg.laub(main.tree_pos(i) + Vector3(0, main.tree_h(i), 0), main._tree_colors(i)[1], main.tree_r(i) * 2.0)
		main._set_tree_visual(i)
		if fertig:
			main.hg.federn(i)


## Host: funktionen.on_fell
func gefaellt(_s: int, i: int) -> void:
	gefallen[i] = Time.get_ticks_msec()


func _darf_wachsen(i: int) -> bool:
	return main.t_zone[i] >= 1 and main.t_zone[i] <= mini(int(main.unlocked_zone), int(main.MAX_ZONE)) and i != main.draussen.spaet.nest.stumpf() and i != main.stur.baum \
		and not main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(main.tree_pos(i)) < main.tree_r(i) + 9.0)


func _host(delta: float) -> void:
	takt -= delta
	if takt > 0.0:
		return
	takt = TAKT
	var jetzt := Time.get_ticks_msec()
	for i in weg_.keys():
		if jetzt > int(weg_[i]) and main.t_state[i] == 3 and _darf_wachsen(i):
			weg_.erase(i)
			neu(i)
			return
	for p in im_wald():
		var l := baeume_um(p.global_position, 42.0, 1).filter(func(i): return jetzt - int(gefallen.get(i, -999999)) > RUHE_S * 1000.0 and _darf_wachsen(i))
		if l.size() > 3:  # ein paar Stümpfe bleiben zum Ausgraben
			neu(l.pick_random())
	if gefallen.size() > 600:
		gefallen.clear()


func neu(i: int) -> void:
	main.t_state[i] = 0
	main.t_hp[i] = main.tree_max_hp(i)
	graben.erase(i)
	tief.erase(i)
	main.regrow.rpc(i)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	if multiplayer.is_server() and not ruhe:
		_host(delta)
	if not wachs.is_empty():
		_wachsen(delta)


# ---------------------------------------------------------------- Ausgraben

func target(pos: Vector3) -> Array:
	if main.zone_at(pos) < 1 or main.cave_of(pos) >= 0:
		return []
	var best := -1
	var bd := WEIT
	for i in baeume_um(pos, WEIT + 1.6, 1):
		var ab_: float = main._flat(pos).distance_to(main.tree_pos(i)) - main.tree_r(i)
		if ab_ < bd and _grabbar(i):
			bd = ab_
			best = i
	if best < 0 or not fk.schaut(main.tree_pos(best) + Vector3(0, 0.35, 0), WEIT + main.tree_r(best), 0.9):
		return []
	return ["stumpf", best]


func _grabbar(i: int) -> bool:
	return main.t_state[i] == 1 and main.t_zone[i] >= 1 and main.t_zone[i] <= int(main.unlocked_zone) and i != main.draussen.spaet.nest.stumpf()


func prompt(_t: Array) -> String:
	return "[E] Stumpf ausgraben"


func use(t: Array) -> void:
	req_graben.rpc_id(1, int(t[1]))


@rpc("any_peer", "call_local", "reliable")
func req_graben(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or i < 0 or i >= main.t_state.size() or not _grabbar(i) or not darf(s, main.tree_pos(i), WEIT + main.tree_r(i) + 1.5, 350):
		return
	graben[i] = int(graben.get(i, 0)) + 1
	if int(graben[i]) < HIEBE:
		grab_fx.rpc(i, int(graben[i]), s)
		return
	graben[i] = 0
	var was := wuerfeln(randf())
	if int(tief.get(i, 0)) > 0:  # unter dem Stumpf war noch ein Stumpf
		was = "stumpf" if int(tief[i]) < 2 else "gold"
	if was == "stumpf":
		tief[i] = int(tief.get(i, 0)) + 1
	else:
		main.t_state[i] = 3
		weg_[i] = Time.get_ticks_msec() + int(NEU_S * 1000.0)
	var n := int(stand("stumpf").get("n", 0)) + 1
	merke("stumpf", "n", n)
	fund_fx.rpc(i, was, s, int(tief.get(i, 0)), randi() % 3)
	_geben(s, was)
	if n % 25 == 0:
		main._send_team(0, "Ihr habt schon %d Stümpfe ausgegraben. Die Würmer reden über euch!" % n)


## Host: was der Finder bekommt. Geld nur dreimal am Tag, sonst wäre Graben besser als Hacken
func _geben(s: int, was: String) -> void:
	var g: float = 0.0
	match was:
		"karte":
			main._give(s, "karte", 1)
			main._tell(s, "Unter dem Stumpf lag eine Schatzkarte! Mach sie im Rucksack auf.")
		"socke":
			var n := int(stand("socken").get("n", 0)) + 1
			merke("socken", "n", n)
			main._tell(s, "Das ist Socke Nummer %d. Von der zweiten fehlt jede Spur." % n)
		"kokos":
			main._give(s, "kokos", 2)
			main._tell(s, "Ein Eichhörnchen hat hier zwei Kokosnüsse versteckt. Und dann vergessen, wo.")
		"truhe", "gold":
			g = fk.preis(8.0 if was == "gold" else 4.0) if fk.heute_frei(s, "stumpf", 3) else 0.0
			if g > 0.0:
				fk.heute_plus(s, "stumpf")
				main.money += g
				main._tell(s, main.tr("Unter dem Stumpf lag eine kleine Geldkiste!") + "  +%s Geld" % main.fmt(g))
			else:
				main._give(s, "melone", 1)
				main._tell(s, "Diesmal steckt nur eine Melone darin. Wer vergräbt denn so was?")


static func wuerfeln(z: float) -> String:
	var summe := 0
	for f in FUNDE:
		summe += int(f[1])
	z *= summe
	for f in FUNDE:
		z -= int(f[1])
		if z < 0.0:
			return f[0]
	return FUNDE[0][0]


@rpc("authority", "call_local", "reliable")
func grab_fx(i: int, n: int, s: int) -> void:
	if headless or ich_ab(main.tree_pos(i)) > 60.0:
		return
	var o: Vector3 = main.tree_pos(i)
	main.play_sfx("erde", o, 2.0, 0.9 + 0.12 * n)
	main.chips(o + Vector3(0, 0.3, 0), Color(0.36, 0.24, 0.14), 16)
	_erde_fliegt(o, main.tree_r(i), 5)
	if s == main._my_id():
		main.float_text(o + Vector3(0, 1.4, 0), ["Er wackelt!", "Gleich kommt er!"][clampi(n - 1, 0, 1)], Color(1, 0.9, 0.6), 50)


func _erde_fliegt(o: Vector3, r: float, n: int) -> void:
	for k in n:
		var e := ding("Erdklumpen", main, o, randf_range(0.6, 1.2))
		var w := randf() * TAU
		var hin := o + Vector3(cos(w), 0, sin(w)) * (r + randf_range(0.7, 1.7)) + Vector3(0, 0.05, 0)
		bogen(e, o + Vector3(0, 0.3, 0), hin, randf_range(0.9, 1.6), randf_range(0.45, 0.7))
		fort(e, 3.0 + randf())


@rpc("authority", "call_local", "reliable")
func fund_fx(i: int, was: String, s: int, t: int, spruch: int) -> void:
	if was != "stumpf":
		main.t_state[i] = 3
		main._set_tree_visual(i)
	if headless or ich_ab(main.tree_pos(i)) > 60.0:
		return
	var o: Vector3 = main.tree_pos(i)
	var r: float = clampf(main.tree_r(i), 0.3, 1.4)
	var n := Node3D.new()
	main.add_child(n)
	n.position = o
	var p = main._player(s)
	var zu: Vector3 = (main._flat(p.global_position) if p else o + Vector3(0, 0, 1)) - o
	n.rotation.y = atan2(-zu.x, -zu.z)
	main.play_sfx("plumps", o, 3.0, 0.7)
	main.play_sfx("knack", o, 2.0, 0.7)
	main._shake_near(o, 0.2, 9.0)
	_erde_fliegt(o, r, 6 if main.mobile else 11)
	if was != "stumpf":
		ding("Grube", n, Vector3.ZERO, r * 1.5)
	# der Stumpf fliegt mit allen Wurzeln nach hinten weg
	var st := ding("WurzelStumpf", main, o, r * 1.7 * pow(0.62, maxf(0.0, t - (1 if was == "stumpf" else 0))))
	var hin: Vector3 = o - zu.normalized() * (r * 2.0 + 1.6) + Vector3(0, r * 0.7, 0)
	bogen(st, o + Vector3(0, 0.2, 0), hin, 2.2, 0.8, func(): main.play_sfx("plumps", hin, 0.0, 0.8))
	st.create_tween().tween_property(st, "rotation", Vector3(2.2, 0.4, 1.1), 0.8)
	fort(st, 14.0)
	fort(n, 15.0)
	in_sek(0.75, func():
		if is_instance_valid(n):
			_zeig(n, was, t, spruch, o))


func _zeig(n: Node3D, was: String, t: int, spruch: int, o: Vector3) -> void:
	main.play_sfx("pop", o, 2.0)
	match was:
		"wurm":
			for k in 2:
				var w := ding("WurmPapa" if k == 0 else "WurmMama", n, Vector3(-0.3 + 0.6 * k, 0, 0))
				_auftauchen(w, 0.9)
				_wippen(w, 0.18, 0.9 + 0.2 * k)
				in_sek(0.4 + 2.8 * k, func():
					if is_instance_valid(w):
						sagt({"n": w}, 1.15, WURM[spruch][k], 2.7)
						main.play_sfx("quiek", o, -2.0, 1.4 - 0.5 * k))
		"socke":
			var so := ding("Socke", n, Vector3(0, 0.8, 0), 1.4)
			_auftauchen(so, 1.6)
			_wippen(so, 0.4, 0.5)
			main.play_sfx("huiii", o, -4.0, 1.3)
		"maulwurf":
			var m := ding("Maulwurf", n, Vector3.ZERO, 0.85)
			_auftauchen(m, 0.9)
			in_sek(0.5, func():
				if is_instance_valid(m):
					sagt({"n": m}, 1.5, MAULWURF[spruch], 3.6)
					main.play_sfx("grunz", o, 0.0, 1.4))
			in_sek(6.5, func():
				if is_instance_valid(m):
					main.play_sfx("erde", o, 0.0)
					m.create_tween().tween_property(m, "position:y", -1.6, 0.6))
		"stumpf":
			main.float_text(o + Vector3(0, 1.6, 0), "Darunter ist noch ein Stumpf!" if t < 2 else "Und NOCH einer!", Color(1, 0.9, 0.5), 56)
			main.play_sfx("kicher", o, 0.0)
		"karte":
			var ka := MeshInstance3D.new()
			main.item_modell(ka, "karte", 1.0)
			n.add_child(ka)
			_auftauchen(ka, 1.0)
			_drehen(ka)
			main.play_sfx("papier", o, 2.0)
			main.play_sfx("funkeln", o, 0.0)
		"truhe", "gold":
			var tr_: Node3D = fk.teil(n, "campleben", "Truhe", Vector3.ZERO, 0.0, 0.7 if was == "truhe" else 0.4)
			var g := float(tr_.scale.x)
			plopp(tr_, g)
			main.play_sfx("coin", o, 2.0)
			main.confetti_at(o + Vector3(0, 1.0, 0))
			if was == "gold":
				main.float_text(o + Vector3(0, 1.7, 0), "Der kleinste Stumpf der Welt sitzt auf Geld!", Color(1, 0.85, 0.3), 50)
		"echo":
			main.float_text(o + Vector3(0, 1.8, 0), ECHO[spruch][0], Color(1, 1, 1), 60)
			in_sek(1.5, func():
				main.play_sfx("huhu", o + Vector3(0, -1, 0), 2.0, 0.6)
				main.float_text(o + Vector3(0, 0.7, 0), ECHO[spruch][1], Color(0.7, 0.85, 1.0), 48))
		"kokos":
			for k in 2:
				var c := MeshInstance3D.new()
				main.item_modell(c, "kokos", 1.0)
				n.add_child(c)
				c.position = Vector3(-0.25 + 0.5 * k, 0.2, 0)
				_auftauchen(c, 0.35)


func _auftauchen(m: Node3D, hoch: float) -> void:
	var y := m.position.y
	m.position.y = -hoch
	m.create_tween().tween_property(m, "position:y", y, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _wippen(m: Node3D, weite: float, takt_: float) -> void:
	var tw := m.create_tween().set_loops(10)
	tw.tween_property(m, "rotation:z", weite, takt_ * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "rotation:z", -weite, takt_ * 0.5).set_trans(Tween.TRANS_SINE)


func _drehen(m: Node3D) -> void:
	m.create_tween().set_loops(6).tween_property(m, "rotation:y", TAU, 2.0).from(0.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var kam := {}
	for k in 200:
		kam[wuerfeln(k / 200.0)] = true
	if kam.size() != FUNDE.size():
		f.append("stumpf: nicht jeder Fund kommt vor %s" % [kam.keys()])
	var i := -1
	for k in main.t_state.size():
		if main.t_state[k] == 0 and main.t_zone[k] == 1 and main.t_size[k] == 1:
			i = k
			break
	if i < 0:
		return f
	ruhe = true
	var alt := [main.local_player.global_position, main.money, main.inv.duplicate(true), main.prog.get("wald216", {}).duplicate(true), main.t_hp[i], main.prog.get("tag_limit")]
	main.t_state[i] = 1
	main._set_tree_visual(i)
	main.local_player.global_position = main.tree_pos(i) + Vector3(main.tree_r(i) + 1.0, 0.2, 0)
	tief[i] = 2  # sicher kein Stumpf im Stumpf
	for k in HIEBE:
		ms.clear()
		req_graben(i)
	if main.t_state[i] != 3 or not main.tree_teile(i).is_empty() or not weg_.has(i):
		f.append("stumpf: nach drei Hieben noch da (Zustand %d)" % main.t_state[i])
	main.local_player.global_position += Vector3(30, 0, 0)
	weg_[i] = 0
	takt = 0.0
	_host(0.1)
	if main.t_state[i] != 0 or weg_.has(i):
		f.append("stumpf: nach dem Graben wächst nichts nach")
	wachs[i] = [Time.get_ticks_msec(), 10.0]
	var klein: float = (main.tree_teile(i)[0][1] as Transform3D).basis.y.length()
	wachs[i] = [Time.get_ticks_msec() - 10000, 10.0]
	var ganz: float = (main.tree_teile(i)[0][1] as Transform3D).basis.y.length()
	if klein > ganz * 0.2 or absf(ganz - main.tree_h(i)) > 0.05:
		f.append("stumpf: wächst nicht sichtbar (%.2f bis %.2f von %.2f)" % [klein, ganz, main.tree_h(i)])
	wachs.erase(i)
	main.t_state[i] = 0
	main.t_hp[i] = alt[4]
	main._set_tree_visual(i)
	main.local_player.global_position = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.prog.wald216 = alt[3]
	main.prog.erase("tag_limit")
	if alt[5] != null:
		main.prog["tag_limit"] = alt[5]
	ruhe = false
	return f


func posen() -> void:
	var l := ["wurm", "maulwurf", "socke"]
	for w in l:
		main.shot_posen.append(["stumpf_" + w, func():
			main.day_time = 0.45
			main.draussen.klima.force = "trocken"
			var o: Vector3 = main._at_q(main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.4)), lerpf(main.ZR[1], main.ZR[2], 0.4))
			var b: Array = main._trees_near(o, 25.0).filter(func(i): return main.t_size[i] == 1)
			b.sort_custom(func(a, c): return main.tree_pos(a).distance_squared_to(o) < main.tree_pos(c).distance_squared_to(o))
			var i: int = b[l.find(w)]
			main.set_tree_states(PackedInt32Array([i]), 1)
			main._pose(main.tree_pos(i) + (o - main.tree_pos(i)).normalized() * 3.4, main.tree_pos(i), -0.25)
			fund_fx(i, w, main._my_id(), 0, 0)
			await get_tree().create_timer(2.2).timeout])
	main.shot_posen.append(["stumpf_wachsen", func():
		main.unlocked_zone = maxi(2, main.unlocked_zone)
		var o: Vector3 = main._at_q(main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.4)), lerpf(main.ZR[1], main.ZR[2], 0.4))
		var b: Array = main._trees_near(o, 18.0)
		main._pose(o, main.tree_pos(b[0]), 0.1)
		for k in b.size():
			wachs[b[k]] = [Time.get_ticks_msec() - 60000 * (k % 9), 680.0]
		await get_tree().create_timer(1.0).timeout])
