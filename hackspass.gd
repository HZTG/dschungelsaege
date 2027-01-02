extends Node
## Update 158 Hacken: was der Baum dabei mitmacht.
## - weiche Stelle: dicke Bäume behalten ihre Stelle, der dritte Treffer darauf sprengt die Rinde (WEICH_MULT)
## - dicke Bäume unterwegs: bei 2/3 platzt Rinde ab, bei der Hälfte fliegen Vögel auf; Riesen haben acht Stufen und neigen sich
## - ein dicker Baum nimmt höchstens MIT_MAX junge mit, die danach nichts mehr umwerfen
## - Fund im Stamm: jeder 45. Baum hat etwas in der Rinde stecken (für alle gleich, aus der Baum-Nummer)
## - Meisterschlag: einmal am Tag und Spieler, das Camp redet darüber (begegnung.gd, zeitung.gd)
## Host rechnet, alle zeigen.

const GLB := "res://models/sturbaum.glb"
const WEICH_N := 3
const WEICH_MULT := 1.3
const MIT_MAX := 2
const FUND_JEDER := 45
## [Modell, Sache, Anzahl, ab Zone]
const FUNDE := [["FundAxt", "splitter", 2, 1], ["FundStiefel", "stiefel", 1, 1], ["FundHufeisen", "glueck", 1, 1], ["FundFlasche", "karte", 1, 2], ["FundBernstein", "bernstein", 1, 6]]
const FUND_N := 6
const RIESE_STUFEN := 8

var main: Node
var headless := DisplayServer.get_name() == "headless"
var weich := {}              # Host: Baum -> Treffer auf die weiche Stelle
var fund_block := {}         # Block -> [Baum, ...]
var fund_weg := {}           # Baum -> true: schon rausgefallen. shortcut: vergisst es beim Neustart, stört erst wenn ein Totem denselben Baum oft nachwachsen lässt
var fund_node: Array = []    # Vorrat [MeshInstance3D, Baum]
var acc := 0.0
var ms: Node                 # Update 222: meisterschlag.gd, die Szene dazu


func _ready() -> void:
	ms = preload("res://meisterschlag.gd").new()
	ms.main = main
	ms.name = "Meister"
	add_child(ms)


func _process(delta: float) -> void:
	acc -= delta
	if acc > 0.0 or headless or not main.in_game or main.local_player == null:
		return
	acc = 0.7
	_funde_zeigen(main.local_player.global_position)


# ================================================================ Weiche Stelle, Meisterschlag (Host, aus main.req_chop)

func schlag(sender: int, idx: int, dmg: float, crit: bool, perfect: bool, combo: int) -> float:
	if ms.host.values().any(func(h): return h[0] == idx):
		return 0.0  # gleich kommt der große Hieb: auch ein Freund fällt ihm den Baum nicht weg
	if not crit or main.t_size[idx] != 2:
		return dmg
	if ms.host.has(sender):
		return 0.0
	var von: Vector3 = main._player(sender).global_position
	if (perfect or combo >= 15) and main.t_hp[idx] > main.tree_max_hp(idx) * 0.35 and idx != main.stur.baum and main.funktionen and main.funktionen.heute_frei(sender, "meister", 1):
		main.funktionen.heute_plus(sender, "meister")
		main.stur.frei_baum = idx
		ms.beginnt(sender, idx)
		return 0.0
	weich[idx] = int(weich.get(idx, 0)) + 1
	if weich.size() > 200:
		weich.clear()
	if int(weich.get(idx, 0)) % WEICH_N != 0:
		return dmg
	weich_fx.rpc(idx, von)
	return dmg * WEICH_MULT


## Host, aus meisterschlag.gd: jetzt sitzt die Axt im Holz. Er kippt schräg nach hinten, dann sieht man ihn hinter der Figur fallen
func meister(peer: int, idx: int) -> void:
	main.prog["meister"] = {"tag": main.funktionen.heute(), "von": main._pname(peer), "holz": main.tree_name(idx)}
	meister_fx.rpc(peer, idx)
	main._send_team(0, "MEISTERSCHLAG! %s hat einen dicken Baum mit einem Hieb gefällt. Das ganze Camp redet darüber!" % main._pname(peer))
	var tp: Vector3 = main.tree_pos(idx)
	main.stur.frei_baum = idx
	main._damage_tree(peer, idx, main.t_hp[idx], tp + (main._flat(main._player(peer).global_position) - tp).rotated(Vector3.UP, 0.6))


@rpc("authority", "call_local", "reliable")
func weich_fx(idx: int, von: Vector3) -> void:
	if headless or idx < 0 or idx >= main.t_pos.size() or not _nah(main.tree_pos(idx), 32.0):
		return
	rinde_platzt(idx, main._flat(von) - main.tree_pos(idx))
	main.hg.ton.spiel("hk_krach_0", main.tree_pos(idx) + Vector3(0, 1.5, 0), 0.0, 1.1)


@rpc("authority", "call_local", "reliable")
func meister_fx(peer: int, idx: int) -> void:
	if idx < 0 or idx >= main.t_pos.size():
		return
	ms.treffer(peer, idx)
	if headless:
		return
	var tp: Vector3 = main.tree_pos(idx)
	if not _nah(tp, 70.0):
		return
	var p = main._player(peer)
	var aus: Vector3 = (main._flat(p.global_position) - tp).normalized() if p else Vector3.BACK
	var ort: Vector3 = tp + aus * main.tree_r(idx) + Vector3(0, 1.3, 0)
	for k in 3:
		if not main.film.an:  # die Kamera steht dicht daneben
			main.hg.ring(ort + aus * 0.1 * k, aus, main.hg.KOMBO_FARBE[0], 2.6 + 1.5 * k)
		main.hg._puste("span_gross", ort, Color(1.0, 0.85, 0.4), (aus + Vector3(0, 0.5 + 0.4 * k, 0)).normalized())
	main.hg.ton.spiel("hk_kern", ort, 4.0, 0.6)
	main.hg.ton.spiel("hk_rumms_2", ort, 0.0, 1.3)
	main.play_sfx("perfekt", ort, 0.0, 0.75)
	main._shake_near(tp, 0.55, 40.0)
	main._birds_fly(idx)
	var n := 0
	for j in main._trees_near(tp, 14.0):  # der ganze Wald ringsum zuckt zusammen
		if j != idx and n < 12:
			n += 1
			main.hg.federn(j)
			if n < 5:
				main.hg.laub(main.tree_pos(j) + Vector3(0, main.tree_h(j), 0), main._tree_colors(j)[1], main.tree_r(j) * 2.5)
	if not main.film.an:
		main.float_text(tp + Vector3(0, minf(main.tree_h(idx) * 0.5, 4.0), 0), "MEISTERSCHLAG!", main.hg.KOMBO_FARBE[0], 90)
	if p and not ms.laeufe.has(peer):
		p.cheer()


## Rede im Camp: Sätze zum Meisterschlag von heute (begegnung.gd)
func gerede(kind: String) -> Array:
	var m: Dictionary = main.prog.get("meister", {})
	if m.is_empty() or main.funktionen == null or str(m.tag) != main.funktionen.heute():
		return []
	var w: String = str(m.von)
	match kind:
		"helfer":
			return ["Ein Hieb! EIN Hieb! Hast du das von %s gehört?" % w, "%s fällt Bäume jetzt mit einem Schlag. Ich brauche zwanzig." % w, "Der Baum von %s hat noch Tschüss gesagt. Schwöre ich." % w]
		"affe":
			return ["Uh uh! %s macht BUMM, Baum macht PLUMPS!" % w, "Vor %s klauen wir heute lieber nichts." % w]
		"fritz":
			return ["%s... ein Hieb... und ich hatte... gerade geblinzelt." % w]
		"band":
			return ["Wir schreiben ein Lied über den Schlag von %s!" % w]
	return []


# ================================================================ Unterwegs passiert etwas

## aus hackgefuehl.baum_treffer (alle): dicke Bäume
func stufe(i: int, vorher: float, jetzt: float, mx: float) -> void:
	if main.t_size[i] != 2 or i == main.stur.baum:
		return
	if vorher > mx * 0.66 and jetzt <= mx * 0.66:
		var wer: Node3D = main.hg._hacker(i)
		rinde_platzt(i, main._flat(wer.global_position) - main.tree_pos(i) if wer else Vector3.BACK)
	if vorher > mx * 0.5 and jetzt <= mx * 0.5 and jetzt > 0.0 and i % 3 == 0:
		main._birds_fly(i)


func rinde_platzt(i: int, aus: Vector3) -> void:
	aus = aus.normalized() if aus.length() > 0.05 else Vector3.BACK
	var c: Color = main._tree_colors(i)[0]
	var o: Vector3 = main.tree_pos(i) + aus * main.tree_r(i) + Vector3(0, 1.4, 0)
	var quer := aus.cross(Vector3.UP)
	for k in 2:
		main.hg._puste("rinde_gross", o + quer * (k - 0.5) * 0.5 + Vector3(0, k * 0.5, 0), c.lightened(0.05), (aus + quer * (k - 0.5) + Vector3(0, 0.5, 0)).normalized())
	main.hg._puste("span_gross", o, main.hg._innen(i, c), (aus + Vector3(0, 0.7, 0)).normalized())


## aus main.set_special_hp (alle): Boss, Mega-Baum, Goldbaum. Der dickste darf dauern, aber es passiert etwas.
func riese(id: int, vorher: float, jetzt: float) -> void:
	var s: Dictionary = main.specials[id]
	var a := int(vorher / s.max * RIESE_STUFEN)
	var b := int(jetzt / s.max * RIESE_STUFEN)
	if headless or b >= a or jetzt <= 0.0 or not _nah(s.pos, 60.0):
		return
	var r: float = s.r
	var h: float = s.h
	var oben: Vector3 = s.pos + Vector3(0, h * 0.75, 0)
	var n := RIESE_STUFEN - 1 - b
	main._shake_near(s.pos, 0.18 + 0.05 * n, 40.0)
	main.hg.ton.spiel("hk_aechz_%d" % (n % 2), s.pos + Vector3(0, 4, 0), 2.0, 0.75 - 0.03 * n)
	match n % 3:
		0:  # die Rinde platzt rundum ab
			for k in 3:
				var d := Vector3.BACK.rotated(Vector3.UP, k * TAU / 3.0 + n)
				main.hg._puste("rinde_gross", s.pos + d * r + Vector3(0, 1.8 + k * 0.6, 0), s.color, (d + Vector3(0, 0.6, 0)).normalized())
				main.hg._puste("span_gross", s.pos + d * r + Vector3(0, 1.5, 0), Color(0.94, 0.77, 0.52), (d + Vector3(0, 0.8, 0)).normalized())
			main.hg.ton.spiel("hk_krach_1", s.pos + Vector3(0, 2, 0), 2.0, 0.7)
		1:  # Vögel fliegen auf
			main.vogel_weg(oben)
		2:  # Laub regnet
			for k in 3:
				main.hg.laub(oben + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), Color(0.4, 0.62, 0.28), r * 2.0)
	if not s.type in ["ent", "mega"] and is_instance_valid(s.pivot):  # und er neigt sich jedes Mal ein Stück
		s.pivot.create_tween().tween_property(s.pivot, "rotation:x", deg_to_rad(0.45) * (n + 1), 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# ================================================================ Dicke nehmen junge mit

## Host, aus main._domino: Bäume auf der Fall-Linie, höchstens MIT_MAX junge
func mitreissen(idx: int, dir: Vector3) -> Array:
	var weg := []
	if main.t_size[idx] != 2:
		return weg
	var tp: Vector3 = main.tree_pos(idx)
	var a: Vector3 = tp + dir * (main.tree_r(idx) + 0.5)
	var b: Vector3 = tp + dir * main.tree_h(idx) * 0.85
	for j in main._trees_near(tp + dir * main.tree_h(idx) * 0.45, main.tree_h(idx) * 0.5):
		if weg.size() >= MIT_MAX:
			break
		if j == idx or main.t_state[j] != 0 or main.t_size[j] != 0 or main.t_zone[j] != main.t_zone[idx] or main._tz_locked(j) or (main.holz2 and main.holz2.ritz.has(j)):
			continue
		var q: Vector3 = main.tree_pos(j)
		if q.distance_to(Geometry3D.get_closest_point_to_segment(q, a, b)) < (main.tree_r(j) + main.tree_r(idx) * 0.5) * 0.4:  # schmal: nur etwa jeder vierte nimmt einen mit (Prüf-Spieler war sonst zu schnell)
			weg.append(j)
	return weg


# ================================================================ Fund im Stamm

## was in diesem Baum steckt (Zeile in FUNDE), -1 = nichts. Aus der Baum-Nummer: alle sehen dasselbe, ohne Senden.
func fund(i: int) -> int:
	if main.t_size[i] == 0 or main.t_zone[i] < 1 or main.t_zone[i] > main.MAX_ZONE:
		return -1
	var h := absi(hash(i * 7919 + 158))
	if h % FUND_JEDER != 0:
		return -1
	var f := (h / FUND_JEDER) % FUNDE.size()
	return f if main.t_zone[i] >= FUNDE[f][3] else 0


func _fund_lage(i: int) -> Transform3D:
	var a := float(hash(i * 31 + 5) % 628) / 100.0
	var aus := Vector3(cos(a), 0, sin(a))
	var h: float = 1.7 + 0.25 * main.tree_r(i)
	return Transform3D(Basis.looking_at(aus, Vector3.UP), main.tree_pos(i) + aus * main.tree_r(i) * 0.93 + Vector3(0, h, 0))


func _funde_zeigen(pp: Vector3) -> void:
	var nah: Array = []
	var c := Vector2i(floori(pp.x / main.CHUNK), floori(pp.z / main.CHUNK))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var k := c + Vector2i(dx, dz)
			if not fund_block.has(k):  # je Block einmal nachsehen
				fund_block[k] = Array(main.chunk_trees.get(k, PackedInt32Array())).filter(func(i): return fund(i) >= 0)
			for i in fund_block[k]:
				if main.t_state[i] == 0 and not fund_weg.has(i) and main.tree_pos(i).distance_to(pp) < 50.0:
					nah.append(i)
	nah.sort_custom(func(a, b): return main.tree_pos(a).distance_squared_to(pp) < main.tree_pos(b).distance_squared_to(pp))
	nah.resize(mini(nah.size(), FUND_N))  # nur die nächsten
	for e in fund_node:
		if e[1] >= 0 and not e[1] in nah:
			e[0].visible = false
			e[1] = -1
	for i in nah:
		_fund_an(i)


func _fund_an(i: int) -> void:
	var frei: Array = []
	for e in fund_node:
		if e[1] == i:
			return
		if e[1] < 0:
			frei = e
	if frei.is_empty():
		if fund_node.size() >= FUND_N:
			return
		var mi := MeshInstance3D.new()
		mi.visibility_range_end = 60.0
		mi.set_meta("umriss", true)  # interact.gd: kein goldener Umriss
		main.add_child(mi)
		frei = [mi, -1]
		fund_node.append(frei)
	frei[1] = i
	frei[0].mesh = main.glb_mesh(GLB, FUNDE[fund(i)][0])
	frei[0].global_transform = _fund_lage(i)
	frei[0].scale = Vector3.ONE * 1.25
	frei[0].visible = true


func _fund_ort(i: int, dir: Vector3) -> Vector3:
	return main.tree_pos(i) + dir.cross(Vector3.UP) * (main.tree_r(i) + 1.5)


## aus main.fell_tree (alle): es fliegt im Bogen aus dem Stamm, der Host legt es dort hin
func baum_faellt(i: int, dir: Vector3) -> void:
	ms.baum_weg(i)
	var f := fund(i)
	if f < 0 or fund_weg.has(i):
		return
	fund_weg[i] = true
	var ort := _fund_ort(i, dir)
	if multiplayer.is_server() and main.in_game:
		get_tree().create_timer(0.75).timeout.connect(func():
			if main.in_game:
				for k in int(FUNDE[f][2]):
					main._server_spawn_drop(ort + Vector3(0.4 * k, 0, 0), FUNDE[f][1], 0))
	for e in fund_node:
		if e[1] == i:
			e[1] = -2  # bis er unten ist
			var mi: MeshInstance3D = e[0]
			var von := mi.global_position
			var tw := mi.create_tween()
			tw.tween_method(func(v: float):
				mi.global_position = von.lerp(ort + Vector3(0, 0.2, 0), v) + Vector3(0, sin(v * PI) * 1.6, 0)
				mi.rotation.x = v * TAU * 1.5, 0.0, 1.0, 0.75)
			tw.tween_callback(func():
				mi.visible = false
				e[1] = -1
				main.play_sfx("pop", ort, -3.0, 0.8))
			return


func _nah(p: Vector3, d: float) -> bool:
	return main.local_player != null and main.local_player.global_position.distance_to(p) < d


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var n := 0
	var dick := -1
	for i in main.t_pos.size():
		n += 1 if fund(i) >= 0 else 0
		if dick < 0 and main.t_size[i] == 2 and main.t_zone[i] == 1 and main.t_state[i] == 0:
			dick = i
	if n < 20 or n > main.t_pos.size() / 25:
		f.append("funde %d" % n)
	for e in FUNDE:
		if not main.ITEMS.has(e[1]):
			f.append("fund " + e[1])
	# weiche Stelle: nur der dritte Treffer zählt extra
	var tl = main.prog.get("tag_limit", {}).duplicate(true)
	weich.erase(dick)
	var hp0: float = main.t_hp[dick]
	main.t_hp[dick] = main.tree_max_hp(dick) * 0.3
	var w := [schlag(1, dick, 10.0, true, false, 0), schlag(1, dick, 10.0, true, false, 0), schlag(1, dick, 10.0, true, false, 0), schlag(1, dick, 10.0, false, true, 0)]
	if w != [10.0, 10.0, 10.0 * WEICH_MULT, 10.0]:
		f.append("weich %s" % str(w))
	# Meisterschlag: einmal am Tag
	main.t_hp[dick] = main.tree_max_hp(dick)
	main.prog["tag_limit"] = {}
	var a := schlag(1, dick, 1.0, true, true, 0)
	var b := schlag(1, dick, 1.0, true, true, 0)
	var c := schlag(77, dick, 1.0, false, false, 0)   # ein Freund haut mit, kurz bevor der große Hieb kommt
	if a != 0.0 or b != 0.0 or c != 0.0 or not ms.host.has(1):
		f.append("meister %.0f %.0f, Freund %.0f" % [a, b, c])
	ms.host.clear()
	b = schlag(1, dick, 1.0, true, true, 0)
	main.prog["meister"] = {"tag": main.funktionen.heute(), "von": "Rolf", "holz": ""}
	if b > 2.0 or ms.host.has(1) or gerede("helfer").is_empty():
		f.append("meister zweimal %.0f" % b)
	f += ms.selbsttest()
	main.prog["tag_limit"] = tl
	main.prog.erase("meister")
	main.t_hp[dick] = hp0
	weich.erase(dick)
	main.stur.frei_baum = -1
	# mitreißen: nur junge, nie mehr als MIT_MAX. Dazu die Rechnung für die Balance.
	var summe := 0
	var dicke := 0
	for i in main.t_pos.size():
		if main.t_size[i] == 2 and main.t_zone[i] >= 1 and main.t_zone[i] <= main.unlocked_zone and main.t_state[i] == 0:
			var l := mitreissen(i, Vector3.FORWARD)
			dicke += 1
			summe += l.size()
			for j in l:
				if main.t_size[j] != 0:
					f.append("mitreißen %d" % j)
			if l.size() > MIT_MAX:
				f.append("mitreißen zu viele")
	print("HACKSPASS dicke %d reißen im Schnitt %.2f junge mit, Funde %d von %d Bäumen" % [dicke, float(summe) / maxi(1, dicke), n, main.t_pos.size()])
	return f
