extends "res://wald216.gd"
## Update 216: jeden Camp-Tag steht irgendwo im Wald ein besonderer Baum. Heute hängen Socken daran, morgen Glocken, die beim Hacken ein Lied
## spielen. Er ist ein ganz normaler dicker Baum (gleich viel Leben, gleich viel Holz), nur geschmückt, und jeder Hieb macht etwas Lustiges.
## Fällt er, fällt der ganze Schmuck herunter und jeder in der Nähe bekommt etwas. Stand: prog.wald216.tagbaum {tag, i, art, n: Hiebe, ab: gefällt, z}

const ARTEN := [
	["socken", "Socken-Baum", "Socke", "An einem Baum hängen heute lauter Socken. Keine zwei passen zusammen."],
	["glocken", "Glocken-Baum", "BaumGlocke", "Ein Baum hängt heute voller Glocken. Hau darauf, dann spielt er ein Lied."],
	["laternen", "Laternen-Baum", "BaumLampion", "Jemand hat einen Baum mit Lampions geschmückt. Sie gehen erst an, wenn man hackt."],
	["popcorn", "Popcorn-Baum", "BaumPopcorn", "Einem Baum war gestern zu heiß. Jetzt wächst Popcorn daran."],
	["schirme", "Regenschirm-Baum", "BaumSchirm", "Ein Baum hat Angst vor Regen. Er hat heute zwölf Regenschirme dabei."],
	["herzen", "Verliebter Baum", "BaumHerz", "Ein Baum ist verliebt. Er sagt nicht, in wen. Aber er wird ganz rot."],
	["brillen", "Baum mit Brillen", "Brille", "Ein Baum sieht schlecht. Darum trägt er heute alle Brillen auf einmal."]]
const LIED := [1.0, 1.125, 1.26, 1.0, 1.0, 1.125, 1.26, 1.0, 1.26, 1.335, 1.5, 1.26, 1.335, 1.5, 1.5, 1.682, 1.5, 1.335, 1.26, 1.0]
const SAGT := {"socken": ["Eine linke!", "Noch eine linke!", "Die riecht nach Käse.", "Hat jemand eine rechte gesehen?"], "popcorn": ["Plopp!", "Süß!", "Salzig!", "Noch heiß!"],
	"schirme": ["Und einer fliegt!", "Hui!", "Regnet es?", "Der war geliehen!"], "herzen": ["Oh!", "Er mag dich!", "Hihi, das kitzelt!", "Sag es keinem!"],
	"brillen": ["Jetzt sehe ich dich doppelt!", "Oh. Eine Axt.", "Ist das ein Specht?", "Ohne Brille warst du hübscher!"], "laternen": ["Klick!", "Noch heller!", "Gemütlich!", "Licht an!"]}
const N := 13
const SICHT := 110.0

var hier := []                 # [Baum, Art], so wie es gerade gebaut ist
var deko: Array = []           # [Knoten, Ruhe-Ort, hängt noch]
var acc := 0.0
var melde_t := 25.0


func bauen() -> void:
	radius = 1.5
	node = Node3D.new()
	node.name = "TagesBaum"
	main.add_child(node)
	node.visible = false


func st() -> Dictionary:
	return stand("tagbaum")


func baum() -> int:
	return int(st().get("i", -1)) if int(st().get("tag", -1)) == tag() and int(st().get("ab", 0)) == 0 else -1


func art() -> int:
	return posmod(int(st().get("art", 0)), ARTEN.size())


# ---------------------------------------------------------------- Host

func waehlen() -> int:
	var z: int = randi_range(maxi(1, int(main.unlocked_zone) - 2), mini(int(main.unlocked_zone), int(main.MAX_ZONE)))
	for v in 40:
		var q: float = lerpf(main.ZR[z - 1], main.ZR[z], randf_range(0.25, 0.8))
		var k: int = randi() % int(main.TRAILS)
		var o: Vector3 = main._at_q(main.trail_angle(k, q), q)
		for i in main._trees_near(o, 13.0):
			if main.t_zone[i] == z and main.t_size[i] == 2 and i != main.stur.baum and i != main.draussen.spaet.nest.stumpf() and main.tree_pos(i).distance_to(o) > 5.0 and not main.welt3.kiste_baum(i):
				return i
	return -1


func _host() -> void:
	if int(st().get("tag", -1)) == tag() or main.anfangs_ruhe() or not main.tutor.fertig() or main.ereignisse.ruht():
		return
	var i := waehlen()
	if i < 0 or not main.ereignisse.darf("tagesbaum"):
		return
	var vor := int(st().get("art", -1))
	var a := posmod(vor + randi_range(1, ARTEN.size() - 2), ARTEN.size()) if vor >= 0 else randi() % ARTEN.size()
	var d := {"tag": tag(), "i": i, "art": a, "n": 0, "ab": 0, "z": int(main.t_zone[i]), "alle": int(st().get("alle", 0))}
	main.prog.get_or_add("wald216", {})["tagbaum"] = d
	gemerkt.rpc("tagbaum", d)
	main._send_team(0, main.tr("Heute in Zone %d:") % d.z + " " + main.tr(ARTEN[a][3]))


## Host, aus main.req_chop: Spieler s hat Baum i getroffen
func schlag(s: int, i: int) -> void:
	if i != baum():
		return
	var d := st()
	d["n"] = int(d.get("n", 0)) + 1
	schlag_fx.rpc(int(d.n), s, main.t_state[i] != 0)
	if main.t_state[i] == 0:
		return
	d["ab"] = 1
	d["alle"] = int(d.get("alle", 0)) + 1
	gemerkt.rpc("tagbaum", d)
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(main.tree_pos(i)) < 30.0:
			_geschenk(p.peer_id)
	main._send_team(0, main.tr("%s hat den Baum des Tages gefällt.") % main._pname(s) + " " + main.tr("Das war Nummer %d.") % int(d.alle))


func _geschenk(s: int) -> void:
	var g: Array = {"socken": ["sandale", 1, "Eine rechte Socke war nicht dabei. Dafür ein Paar Sandalen."], "glocken": ["honig", 1, "Von dem Lied kamen die Bienen. Sie haben Honig dagelassen."],
		"laternen": ["glaterne", 1, "Eine Laterne ist heil geblieben. Sie gehört jetzt dir."], "popcorn": ["melone", 2, "Unter dem Popcorn lagen zwei Melonen."],
		"schirme": ["kokos", 3, "In den Schirmen lagen drei Kokosnüsse. Darum waren sie so schwer."], "herzen": ["honig", 1, "Ein Glas Honig, mit Schleife. Der Baum war wohl in dich verliebt."],
		"brillen": ["karte", 1, "Mit einer der Brillen konntest du eine Schatzkarte lesen. Sie gehört dir."]}[ARTEN[art()][0]]
	lohn(s, "tagbaum", 1, 6.0, g[0], g[1], g[2])


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		if multiplayer.is_server():
			_host()
		_abgleich()
	if headless or deko.is_empty():
		return
	var wach := ich_ab(node.position) < 60.0
	if not wach:
		return
	for k in deko.size():
		var d: Array = deko[k]
		if d[2]:
			d[0].rotation.x = 0.16 * sin(uhr * 1.9 + k)
			d[0].rotation.z = 0.12 * sin(uhr * 1.4 + k * 2.0)


func _abgleich() -> void:
	var i := baum()
	wild = 0
	if i >= 0 and i < main.t_state.size() and main.t_state[i] == 0:
		node.position = main.tree_pos(i)
		node.visible = true
		wild = int(main.t_zone[i])
		titel = ARTEN[art()][1]
	else:
		node.visible = false
	if headless:
		return
	var soll := [i, art()] if node.visible and ich_ab(node.position) < SICHT else []
	if soll != hier:
		if not deko.is_empty() and soll.is_empty():
			for d in deko:
				if d[2]:
					d[0].queue_free()
			deko.clear()
		hier = soll
		if not soll.is_empty():
			_schmuecken(i)


func _schmuecken(i: int) -> void:
	for d in deko:
		if d[2] and is_instance_valid(d[0]):
			d[0].queue_free()
	deko.clear()
	var r: float = main.tree_r(i)
	var h: float = main.tree_h(i)
	var mesh: String = ARTEN[art()][2]
	var n := N if not main.mobile else 9
	var rng := RandomNumberGenerator.new()
	rng.seed = i
	for k in n:
		var unten := k < n / 2 + 1 or art() == 6
		var w := k * 2.4 + rng.randf() * 0.4
		var aus := Vector3(cos(w), 0, sin(w))
		var y := (2.0 + 0.5 * (k % 4)) if unten else h * rng.randf_range(0.62, 0.74)
		var ab_ := (r * (1.0 - 0.22 * y / h) + 0.24) if unten else (r * 3.2 + 1.2) * 0.72
		var p := Node3D.new()
		node.add_child(p)
		p.position = aus * ab_ + Vector3(0, y, 0)
		p.rotation.y = atan2(-aus.x, -aus.z)
		var gr: float = (1.0 if unten else 1.7) * (3.0 if art() == 6 else 1.1)
		var mi := ding(mesh, p, Vector3(0, 0, 0.12 if art() == 6 else 0.0), gr)
		mi.visibility_range_end = 110.0
		if unten and art() != 6:
			fk.rolle(p, 0.03, 0.3, Vector3(0, 0.04, 0.12), Color(0.38, 0.25, 0.15), 5, Vector3(PI / 2, 0, 0))
		deko.append([p, p.position, true])
	if art() == 6:  # der hat natürlich auch Augen
		var zu: Vector3 = (main._flat(main.local_player.global_position) - node.position).normalized()
		var g := Node3D.new()
		node.add_child(g)
		g.position = zu * r * 0.86 + Vector3(0, 2.3, 0)
		g.rotation.y = atan2(-zu.x, -zu.z)
		for x in [-0.4, 0.4]:
			ding("StrAuge", g, Vector3(x, 0, 0), 1.0, GO)
			ding("StrPupille", g, Vector3(x, 0, 0), 1.0, GO)
		ding("Brille", g, Vector3(0, 0, -0.34), 3.1)
		deko.append([g, g.position, true])


@rpc("authority", "call_local", "reliable")
func schlag_fx(n: int, s: int, faellt: bool) -> void:
	if headless or hier.is_empty() or deko.is_empty():
		return
	var a: String = ARTEN[hier[1]][0]
	var o := node.position + Vector3(0, 2.2, 0)
	for d in deko:
		if d[2]:
			d[0].rotation.z += randf_range(-0.6, 0.6)
	match a:
		"glocken":
			main.play_sfx("glocke", o, -2.0, 1.4 * LIED[(n - 1) % LIED.size()])
		"laternen":
			main.play_sfx("klack", o, 0.0)
			main.play_sfx("funkeln", o, -8.0, 1.0 + 0.05 * (n % 10))
			var l: Array = deko[n % deko.size()]
			if l[2]:
				var licht: Node3D = l[0]
				_hops(licht)
				main.chips(licht.global_position, Color(1, 0.75, 0.3), 8)
		"popcorn":
			main.play_sfx("pop", o, 0.0, randf_range(0.8, 1.6))
			for k in 2 if main.mobile else 4:
				_wegfliegen(ding("BaumPopcorn", main, o, 0.8), randf_range(1.6, 3.4), 0.7)
		"herzen":
			main.play_sfx("pling", o, 0.0, 1.0 + 0.1 * (n % 6))
			var he := ding("BaumHerz", main, o, 0.9)
			var tw := he.create_tween()
			he.global_position = o + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
			tw.tween_property(he, "global_position:y", 6.5, 2.4)
			tw.parallel().tween_property(he, "rotation:y", 5.0, 2.4)
			tw.tween_callback(he.queue_free)
		"brillen":
			main.play_sfx("quiek", o, -4.0, 0.7)
		_:
			main.play_sfx("stoff" if a == "socken" else "wusch", o, 0.0)
	if a in ["socken", "schirme"] and n % 2 == 0:
		_eins_faellt(a)
	if SAGT.has(a) and n % 4 == 1 and s == main._my_id():
		main.float_text(o + Vector3(0, 0.9, 0), SAGT[a][(n / 4) % SAGT[a].size()], Color(1, 0.95, 0.75), 46)
	if faellt:
		_alles_faellt(a)


func _hops(n: Node3D) -> void:
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 1.5, 0.1)
	tw.tween_property(n, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _eins_faellt(a: String) -> void:
	for d in deko:
		if d[2]:
			d[2] = false
			_fallen(d[0], a == "schirme")
			return


## Schirme segeln, alles andere plumpst
func _fallen(n: Node3D, segelt: bool) -> void:
	var von := n.position
	var aus := Vector3(von.x, 0, von.z).normalized()
	var hin := Vector3(von.x, 0.12, von.z) + aus * (2.4 if segelt else 0.9)
	var dauer := 3.2 if segelt else 0.5 + von.y * 0.05
	var tw := n.create_tween()
	tw.tween_method(func(t: float):
		n.position = von.lerp(hin, t if segelt else t * t) + (Vector3(sin(t * 9.0) * 0.5, 0, 0) if segelt else Vector3.ZERO)
		n.rotation.z = sin(t * 9.0) * 0.4, 0.0, 1.0, dauer)
	tw.tween_interval(6.0)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(n.queue_free)


func _wegfliegen(n: Node3D, weit: float, sek: float) -> void:
	var w := randf() * TAU
	var o := n.global_position
	bogen(n, o, main._flat(o) + Vector3(cos(w) * weit, 0.1, sin(w) * weit), randf_range(1.0, 2.2), sek)
	fort(n, 3.5)


func _alles_faellt(a: String) -> void:
	var o := node.position
	for d in deko:
		if d[2]:
			d[2] = false
			_fallen(d[0], a == "schirme")
	deko.clear()
	hier = [-2, 0]
	main.confetti_at(o + Vector3(0, 3.0, 0))
	main.play_sfx("fanfare", o, 0.0)
	if a == "glocken":
		for k in 8:
			in_sek(0.12 * k, func(): main.play_sfx("glocke", o + Vector3(0, 1, 0), 0.0, [1.0, 1.26, 1.5, 2.0][k % 4]))


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("wald216", {}).duplicate(true), main.money, main.inv.duplicate(true), main.prog.get("tag_limit"), main.local_player.global_position]
	main.prog.get_or_add("wald216", {}).erase("tagbaum")
	var i := waehlen()
	if i < 0 or main.t_size[i] != 2:
		f.append("tagesbaum: kein Baum gefunden")
		return f
	for a in ARTEN.size():
		main.prog.wald216["tagbaum"] = {"tag": tag(), "i": i, "art": a, "n": 0, "ab": 0, "z": int(main.t_zone[i])}
		main.prog.erase("tag_limit")
		main.local_player.global_position = main.tree_pos(i) + Vector3(5, 0.2, 0)
		_abgleich()
		if not node.visible or wild != int(main.t_zone[i]):
			f.append("tagesbaum %s steht nicht" % ARTEN[a][0])
		_schmuecken(i)
		hier = [i, a]
		if deko.size() < 9:
			f.append("tagesbaum %s ohne Schmuck" % ARTEN[a][0])
		schlag(1, i)
		main.t_state[i] = 1
		var geld: float = main.money
		schlag(1, i)
		main.t_state[i] = 0
		if int(st().n) != 2 or int(st().ab) != 1 or main.money <= geld:
			f.append("tagesbaum %s: %s, Geld %s" % [ARTEN[a][0], st(), main.money - geld])
		for d in deko:
			d[0].queue_free()
		deko.clear()
	hier = []
	main.prog["wald216"] = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.prog.erase("tag_limit")
	if alt[3] != null:
		main.prog["tag_limit"] = alt[3]
	main.local_player.global_position = alt[4]
	_abgleich()
	return f


func posen() -> void:
	for a in ARTEN.size():
		main.shot_posen.append(["tagbaum_" + ARTEN[a][0], func():
			main.unlocked_zone = maxi(main.unlocked_zone, 2)
			main.day_time = 0.45
			main.draussen.klima.force = "trocken"
			var i := waehlen()
			main.prog.get_or_add("wald216", {})["tagbaum"] = {"tag": tag(), "i": i, "art": a, "n": 0, "ab": 0, "z": int(main.t_zone[i])}
			var o: Vector3 = main.tree_pos(i)
			var von := o + Vector3(7, 0, 0)
			for w in 24:
				var d := Vector3(cos(w * TAU / 24.0), 0, sin(w * TAU / 24.0)) * 7.5
				if [0.5, 0.75, 1.0].all(func(u): return main._trees_near(o + d * u, 1.2).filter(func(j): return j != i).is_empty()):
					von = o + d
					break
			main._pose(von, o, 0.22)
			await get_tree().create_timer(1.6).timeout
			schlag_fx(2, main._my_id(), false)
			await get_tree().create_timer(0.35).timeout])
