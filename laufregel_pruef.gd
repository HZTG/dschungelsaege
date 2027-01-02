extends Node
## Update 222: Prüfung zu laufregel.gd und lagerplan.geh, nur in Prüfläufen geladen. Braucht ein Bild (kopflos ruht laufregel.gd).
## --shot --regel222: Bilder, Abstände, Kosten. --shot --regelprobe: Einklemmen, [E] an Tieren, in den Spieler laufen, um Häuser laufen, Kundenbesuch.

var main: Node
var regel: Node


func _init(m: Node) -> void:
	main = m
	regel = m.laufregel


# ---------------------------------------------------------------- Bilder und Messung (--regel222)

## Schaut sek lang zu und meldet: kleinster Abstand je Tier, wer in etwas Festem steckt, Kosten. bild: sobald eines so nah ist, reicht es
func _zusehen(name_: String, sek: float, bild := 0.0) -> void:
	var lp: Node3D = main.local_player
	var min_ := {}
	var drin := {}
	var drin_basis := {}
	var bilder := 0
	var ende := Time.get_ticks_msec() + int(sek * 1000.0)
	while Time.get_ticks_msec() < ende:
		await get_tree().process_frame
		bilder += 1
		var naechstes := INF
		for e in regel.nah:
			if not is_instance_valid(e.n) or e.zuletzt == Vector3.INF:
				continue
			var s := "%s %s" % [(e.n.get_script().resource_path.get_file() if e.n.get_script() else String(e.n.name)), e.n.get_instance_id() % 1000]
			var l: float = main._flat(e.n.global_position - lp.global_position).length()
			naechstes = minf(naechstes, l)
			if l < min_.get(s, [INF])[0]:
				min_[s] = [l, e.r]
			for was in [[drin, e.n.global_position], [drin_basis, e.basis]]:
				var q := PhysicsPointQueryParameters3D.new()
				q.position = was[1] + Vector3(0, 0.6, 0)
				q.collision_mask = 1
				for h in main.get_world_3d().direct_space_state.intersect_point(q, 4):
					if h.collider is StaticBody3D:
						was[0][s] = int(was[0].get(s, 0)) + 1
		if naechstes < bild:
			break
	print("REGEL %s: %d Bilder, %d nah, Abstand %s, in Festem %s (ohne Schieben %s)" % [name_, bilder, regel.nah.size(),
		", ".join(min_.keys().map(func(k): return "%s %.2f/%.1f" % [k, min_[k][0], min_[k][1]])), drin, drin_basis])
	var t0 := Time.get_ticks_usec()
	for i in 200:
		regel._process(0.0001)
	var t1 := Time.get_ticks_usec()
	for i in 1000:
		main.lplan._wand(lp.global_position, Vector3(sin(i), 0, cos(i)), 1.2)
	print("REGEL Kosten: %.3f ms je Bild bei %d nahen, ein Schritt %.4f ms" % [(t1 - t0) / 200000.0, regel.nah.size(), (Time.get_ticks_usec() - t1) / 1.0e6])


func posen() -> void:
	var ct: Node = main.funktionen.camptiere
	main.shot_posen.append(["r_moosi", func():
		main.day_time = 0.4
		main.prog["moosi"] = {"n": 9}
		var la: Array = ct.moosi_lage(0.4)
		main._pose(la[0] + la[1] * 6.0 + Vector3(0, 0.2, 0), la[0] + Vector3(0, 0.7, 0), -0.1)
		await _zusehen("Moosi geht auf mich zu", 40.0, 2.35)])
	main.shot_posen.append(["r_moosi_vorbei", func(): await _zusehen("Moosi geht an mir vorbei", 45.0)])
	main.shot_posen.append(["r_gans", func():
		main.day_time = 0.4
		main._pose(ct.gans_ort(0.4 * ct.TAG_S + 4.0) + Vector3(0, 0.2, 0), ct.gans_ort(0.4 * ct.TAG_S), -0.2)
		await _zusehen("Gerda", 20.0)])
	main.shot_posen.append(["r_mitte", func():
		main.day_time = 0.4
		main._pose(main.CENTER + Vector3(0, 0.3, 6), main.CENTER, -0.1)
		await _zusehen("Lagermitte", 40.0)])
	main.shot_posen.append(["r_kapi", func():
		main.prog["kapi"] = 3
		main.prog["kapistall"] = {"stufe": 4}
		var n: Node3D = main.funktionen.kapistall.node
		main._pose(n.global_transform * Vector3(0, 0.4, -1.5), n.global_transform * Vector3(0, 0.8, 1.5), -0.2)
		await _zusehen("Kapistall", 40.0)])
	main.shot_posen.append(["r_hof", func():
		var th: Node = main.funktionen.tierhof
		main.funktionen.orte_alle = true
		var d := {}
		for a in th.TIER:
			d[a] = th.jetzt() - 9999.0
		main.prog["eier"] = {"da": d, "von": {}}
		await get_tree().create_timer(4.0).timeout
		main._pose(th.node.global_transform * Vector3(0, 0.4, -1.5), th.node.global_transform * Vector3(0, 0.5, 2.0), -0.2)
		await _zusehen("Tierhof", 40.0)])
	main.shot_posen.append(["r_affen", func():
		var m: Dictionary = main.monkeys[0]
		main._pose(m.pos + Vector3(3, 0.3, 0), m.pos, -0.2)
		await _zusehen("Affen", 40.0)])
	main.shot_posen.append(["r_helfer", func():
		main._hw_ensure(4)
		await get_tree().create_timer(6.0).timeout
		var w: Dictionary = main.workers[0]
		main._pose(w.pos + Vector3(2.5, 0.3, 0), w.pos, -0.2)
		await _zusehen("Helfer", 40.0)])


# ---------------------------------------------------------------- Probe (--regelprobe)

func probe() -> void:
	get_viewport().disable_3d = true      # nur rechnen, sonst schafft der Prüfrechner 3 Bilder je Sekunde
	main.day_time = 0.4
	main.local_player.set_meta("reel", true)   # läuft auch ohne gefangene Maus
	main.unlocked_zone = 9
	main.funktionen.orte_alle = true
	await _warte(8.0)
	await _kunden()
	await _klemmen()
	await _tasten()
	await _hinein()
	await _umwege()
	await wer_steckt()
	print("PROBE fertig")


## Update 224: wer läuft im Lager durch Festes? Je Tageszeit 90 s zusehen, fünfmal je Sekunde jeden angemeldeten Läufer auf Bauchhöhe prüfen
func wer_steckt() -> void:
	main.local_player.global_position = _boden(main.CENTER + Vector3(0, 0, 8))
	for uhr in [["morgens", 0.28, ""], ["mittags", 0.5, ""], ["Regen", 0.55, "regen"], ["abends", 0.76, ""], ["nachts", 0.92, ""]]:
		main.day_time = uhr[1]
		main.world_event = uhr[2]
		main.event_left = 200.0
		await _warte(6.0)
		var je := {}
		var gesehen := {}
		for i in 450:
			await _warte(0.2)
			for e in regel.liste:
				if not is_instance_valid(e.n) or not e.n.is_visible_in_tree() or main._flat(e.n.global_position).distance_to(main._flat(main.CENTER)) > 76.0:
					continue
				var n: Node3D = e.n
				var k: String = n.get_script().resource_path.get_file() if n.get_script() else String(n.name).rstrip("0123456789@")
				var vor: Vector3 = gesehen.get(n, Vector3.INF)
				gesehen[n] = n.global_position
				if vor == Vector3.INF or vor.distance_to(n.global_position) < 0.03:
					continue                 # sitzt oder steht: dort gehört er hin
				var x: Dictionary = je.get_or_add(k, {"n": 0, "drin": 0, "wo": {}})
				x.n += 1
				var q := PhysicsPointQueryParameters3D.new()
				q.position = n.global_position + Vector3(0, 0.7, 0)
				q.collision_mask = 1
				for h in main.get_world_3d().direct_space_state.intersect_point(q, 4):
					if h.collider is StaticBody3D and not n.is_ancestor_of(h.collider):
						x.drin += 1
						var wo := "%s/%s %.0f,%.0f" % [h.collider.get_parent().name, h.collider.name, q.position.x - main.CENTER.x, q.position.z - main.CENTER.z]
						x.wo[wo] = int(x.wo.get(wo, 0)) + 1
						break
		for k in je:
			var l: Array = je[k].wo.keys()
			l.sort_custom(func(a, b): return je[k].wo[a] > je[k].wo[b])
			print("STECKT %s %s: %d von %d Blicken in Festem %s" % [uhr[0], k, je[k].drin, je[k].n, l.slice(0, 4).map(func(w): return "%s x%d" % [w, je[k].wo[w]])])


func _warte(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _boden(p: Vector3) -> Vector3:
	return Vector3(p.x, main._ground_y(p, 0.0) + 0.1, p.z)


## Hinstellen, hinsehen, [E] drücken wie ein Spieler. [Ziel, Hinweis, Abstand]
func _druck(ort: Callable, ab := 2.0, warte := 1.2, was := "", seite := Vector3.FORWARD) -> Array:
	main.funktionen.tierstimme.angebot = {}      # sonst fragt [E] nach dem Streicheln erst nach einem Namen
	var lp = main.local_player
	if not lp.first_person:
		lp.toggle_view()
	var z: Vector3 = ort.call()
	var los := 0
	for versuch in 8:   # wie ein Spieler: steht etwas davor, geht er auf eine andere Seite
		var dir := seite
		for w in 12:
			var v := seite.rotated(Vector3.UP, (w + los) * TAU / 12.0)
			if not main.lplan._wand(main._flat(ort.call()), v, ab + 0.5):
				dir = v
				los += w + 2
				break
		lp.velocity = Vector3.ZERO
		lp.global_position = _boden(main._flat(ort.call()) + dir * ab)
		var ende := Time.get_ticks_msec() + int(warte * 1000.0)
		while Time.get_ticks_msec() < ende:
			await get_tree().process_frame
			z = ort.call()
			var v: Vector3 = z - main.interact.auge()
			lp.yaw = atan2(-v.x, -v.z)
			lp.pitch = atan2(v.y, Vector2(v.x, v.z).length())
		main.interact.hinweis()
		if was == "" or was in str(main.interact.ziel):
			break
	var her := [main.interact.ziel.duplicate(), str(main.interact.text), main._flat(z - lp.global_position).length()]
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	main._unhandled_input(ev)
	await _warte(0.15)
	return her


## Zum Vergleich ohne Wegschieben
func _regel_an(an: bool) -> void:
	regel.set_process(an)
	for e in regel.liste:
		if is_instance_valid(e.n):
			regel._los(e)


func _meld(name_: String, gut: bool, mehr: String) -> void:
	print("PROBE %s: %s  %s" % [name_, "OK" if gut else "FEHLER", mehr])


# 2) zwischen Wand und großem Tier

func _mauer(o: Vector3, gr: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = gr
	c.shape = f
	b.add_child(c)
	main.add_child(b)
	b.global_position = o
	return b


func _klemmen() -> void:
	var lp = main.local_player
	var ct: Node = main.funktionen.camptiere
	main.day_time = 0.4
	var la: Array = ct.moosi_lage(0.4)
	var vor: Vector3 = la[1]
	for fall in ["Moosi läuft in die Sackgasse", "Tier kann selbst nicht weg und füllt den ganzen Gang"]:
		var echt: bool = fall.begins_with("Moosi")
		main.day_time = 0.4 if echt else 0.5      # beim zweiten Mal ist Moosi woanders
		var o: Vector3 = main._flat(la[0]) + vor * 7.0
		var quer := vor.cross(Vector3.UP)
		var mauern := []
		var g := Basis(quer, Vector3.UP, quer.cross(Vector3.UP))
		mauern.append(_mauer(o + vor * 0.75 + Vector3(0, 1.5, 0), Vector3(3, 3, 0.4)))
		for s in [-1.0, 1.0]:
			mauern.append(_mauer(o - vor * 2.0 + quer * s * 1.2 + Vector3(0, 1.5, 0), Vector3(0.4, 3, 5.0)))
		var raus := 5.0
		if not echt:             # hinten auch zu: das Tier steht zwischen Spieler und Rückwand und kommt nicht weg
			mauern.append(_mauer(o - vor * 3.4 + Vector3(0, 1.5, 0), Vector3(3, 3, 0.4)))
			raus = 2.3           # hinter dem Tier angekommen
		for m in mauern:
			m.global_basis = g
		lp.velocity = Vector3.ZERO
		lp.global_position = _boden(o)
		lp.yaw = atan2(vor.x, vor.z)      # schaut dem Tier entgegen
		var n: Node3D
		if echt:
			await _warte(0.5)
			n = ct.moosi.n
			var bis := Time.get_ticks_msec() + 40000
			while Time.get_ticks_msec() < bis and main._flat(n.global_position - o).length() > 2.35:
				await get_tree().process_frame
		else:
			n = Node3D.new()
			main.add_child(n)
			n.global_position = o - vor * 1.45
			regel.dazu(n, 1.7, {"koerper": 0.95, "fest": true})
			await _warte(0.6)
		var start: float = main._flat(n.global_position - lp.global_position).length()
		Input.action_press("move_forward")
		var t := 0.0
		var stand := 0.0
		var alt: Vector3 = lp.global_position
		var weg := []
		while t < 12.0 and (lp.global_position - o).dot(-vor) < raus:
			await get_tree().process_frame
			var d := get_process_delta_time()
			t += d
			if main._flat(lp.global_position - alt).length() < 0.5 * d:
				stand += d
			alt = lp.global_position
			if weg.size() < int(t * 2.0):
				weg.append("%.1f/%.1f" % [(lp.global_position - o).dot(-vor), (n.global_position - o).dot(-vor)])
		Input.action_release("move_forward")
		_meld("Klemmen, " + fall, t < 12.0, "Tier zu Beginn %.2f m, frei nach %.1f s, davon festgesteckt %.1f s, Spieler/Tier alle 0,5 s: %s" % [start, t, stand, weg])
		for m in mauern:
			m.queue_free()
		if not echt:
			n.queue_free()
		await _warte(0.5)

	# Update 225: auf den Kanten eines engen Schachts hängen, kein Boden und kein Sprung
	var lo: Vector3 = main._flat(la[0]) + vor * 7.0
	var schacht := []
	for w in 4:
		var dr := Basis(Vector3.UP, w * PI / 2.0)
		schacht.append(_mauer(lo + dr * Vector3(0.3, 0.5, 0.65), Vector3(1.3, 1.0, 0.6) if w % 2 == 0 else Vector3(0.6, 1.0, 1.3)))
	lp.velocity = Vector3.ZERO
	lp.global_position = lo + Vector3(0, 0.95, 0)
	var tief := 0.0
	Input.action_press("move_forward")
	var zeit := 0.0
	while zeit < 7.0 and main._flat(lp.global_position - lo).length() < 0.9:
		await get_tree().process_frame
		zeit += get_process_delta_time()
		tief = minf(tief, lp.velocity.y)
	Input.action_release("move_forward")
	_meld("Klemmen, im Schacht hängen", zeit < 7.0, "frei nach %.1f s, Fall %.0f" % [zeit, tief])
	for m in schacht:
		m.queue_free()


# 3) füttern und streicheln

func _tasten() -> void:
	var fk: Node = main.funktionen
	var ct: Node = fk.camptiere
	main.day_time = 0.4
	main.prog["moosi"] = {"n": 3}
	main.prog["tapir"] = {"frei": true, "n": 3}
	main.prog["kapi"] = main.KAPI_MAX
	main.prog["kapistall"] = {"stufe": 1}
	var d := {}
	for a in fk.tierhof.TIER:
		d[a] = fk.tierhof.jetzt() - 60.0          # Babys: die streichelt man, Große reitet man
	main.prog["eier"] = {"da": d, "von": {}}
	main.local_player.reittier = "kapi"
	for it in ["banane", "kokos", "melone", "pilz", "harz"]:
		main._give(1, it, 9)
	main.local_player.global_position = _boden(ct.gans_ort(0.0))
	await _warte(3.0)
	var r := await _druck(func(): return ct.gans.n.global_position + Vector3(0, 0.9, 0))
	_meld("[E] Gerda", ct.gans_honk > 2.5, str(r))
	main.local_player.global_position = _boden(ct.moosi_lage(main.day_time)[0] + Vector3(4, 0, 0))
	await _warte(1.0)
	r = await _druck(func(): return ct.moosi.n.global_position + Vector3(0, 0.9, 0), 2.4, 1.2, "moosi")
	_meld("[E] Moosi gießen", int(main.prog.moosi.n) == 4, str(r))
	await _warte(5.0)
	ct.moosi.blase.visible = false
	r = await _druck(func(): return ct.moosi.n.global_position + Vector3(0, 0.9, 0), 2.4, 1.2, "moosi")
	_meld("[E] Moosi streicheln", ct.moosi.blase.visible and int(main.prog.moosi.n) == 4, str(r))
	main.local_player.global_position = _boden(ct.tapir_heim(Vector3(-1.5, 0, -4.2)))
	await _warte(9.0)
	if ct.tapir.is_empty():
		_meld("[E] Tupfi", false, "nicht da")
	else:
		r = await _druck(func(): return ct.tapir.n.global_position + Vector3(0, 0.5, 0), 1.8, 1.2, "tapir")
		_meld("[E] Tupfi streicheln", ct.tapir.blase.text in ["Quiek!", "Schnüff, schnüff.", "Mampf. Das war kein Baum von Opa. Ehrlich!"], str(r))
	var kq: Node = fk.campkatze
	main.local_player.global_position = _boden(kq.pos + Vector3(2, 0, 0))
	await _warte(6.0)
	r = await _druck(func(): return kq.w.n.global_position + Vector3(0, 0.25, 0), 1.7, 2.5)
	_meld("[E] Fräulein Quer", kq.schnurrt > 2.0, str(r))
	if not main.cats.is_empty():
		var c: Dictionary = main.cats[0]
		main.local_player.global_position = _boden(c.node.global_position + Vector3(2, 0, 0))
		await _warte(1.0)
		r = await _druck(func(): return c.node.global_position + Vector3(0, 0.3, 0), 1.7)
		_meld("[E] Lagerkatze", c.pet > 1.0, str(r))
	var ks: Node = fk.kapistall
	main.local_player.global_position = _boden(ks.node.global_transform * Vector3(0, 0, -5))
	await _warte(3.0)
	for kp in ks.kapis:
		kp.warte = 1.0
	r = await _druck(func(): return ks.kapis[0].n.global_position + Vector3(0, 0.6, 0), 2.0, 1.2, "kapi")
	_meld("[E] Kapi streicheln", ks.kapis.any(func(k): return k.ziel == k.n.position or k.warte > 3.0), str(r))
	var ban: int = main.hat(1, "banane")
	r = await _druck(func(): return ks.node.global_transform * (ks.TROG + Vector3(0, 0.4, 0)), 1.8)
	_meld("[E] Kapi füttern", main.hat(1, "banane") == ban - 1, str(r))
	var th: Node = fk.tierhof
	main.local_player.global_position = _boden(th.node.global_transform * Vector3(0, 0, -5))
	await _warte(5.0)
	for an in [true, false]:
		_regel_an(an)
		for art in th.TIER:
			var f: Dictionary = th.figuren[art]
			f.freude = 0.0
			for a2 in th.figuren:      # die anderen stehen gerade in der Ecke, sonst liegt der große Strauß vorn im Blick
				if a2 != art:
					th.figuren[a2].n.position = Vector3(-th.FELD.x if f.n.position.x > 0.0 else th.FELD.x, 0, -th.FELD.y)
					th.figuren[a2].ziel = th.figuren[a2].n.position
			r = await _druck(func(): return f.n.global_position + Vector3(0, 0.6 * f.n.scale.y, 0), 1.9, 1.2, '"tier", "%s"' % art)
			_meld("[E] Tierhof %s streicheln%s" % [art, "" if an else " (Vergleich ohne Schieben)"], float(f.freude) > 0.5, str(r))
	_regel_an(true)
	var tf: Node = fk.tierfutter
	for art in tf.FUTTER:
		r = await _druck(func(): return tf.napf[art].n.global_position + Vector3(0, 0.25, 0), 1.2, 1.2, '"napf", "%s"' % art, -th.node.global_basis.z)
		await _warte(0.5)
		_meld("[E] Tierhof %s füttern" % art, tf.satt(art), str(r))
		if not tf.satt(art):
			_regel_an(false)
			r = await _druck(func(): return tf.napf[art].n.global_position + Vector3(0, 0.25, 0), 1.2, 1.2, '"napf", "%s"' % art, -th.node.global_basis.z)
			await _warte(0.5)
			_meld("[E] Tierhof %s füttern (Vergleich ohne Schieben)" % art, tf.satt(art), str(r))
			_regel_an(true)


# 4) Affe und Helfer laufen in den Spieler, der im Weg steht

## Schaut einem Läufer zu, bis er da ist: [Zeit, kleinster Abstand, wie oft durch Festes, größter Umweg]
func _folge(n: Node3D, a: Vector3, b: Vector3, sek: float, da: Callable) -> Array:
	var lp: Node3D = main.local_player
	var t := 0.0
	var eng := INF
	var durch := 0
	var weit := 0.0
	var alt := n.global_position
	var quer: Vector3 = main._flat(b - a).normalized().cross(Vector3.UP)
	while t < sek and is_instance_valid(n) and not da.call():
		main.monkeys[0]["acht"] = -1.0       # sonst bemerkt er den Spieler und erschrickt (eigene Szene in schleichen.gd)
		await get_tree().process_frame
		if not is_instance_valid(n):
			break
		t += get_process_delta_time()
		var p := n.global_position
		eng = minf(eng, main._flat(p - lp.global_position).length())
		weit = maxf(weit, absf((p - a).dot(quer)))
		durch += int(not _treffer(alt, p).is_empty())
		alt = p
	return [t, eng, durch, weit]


## Was liegt zwischen zwei Orten? (Namen der festen Dinge auf Kniehöhe)
func _treffer(a: Vector3, b: Vector3) -> Array:
	var o := []
	var ausser: Array[RID] = []
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(main._flat(a) + Vector3(0, 0.6, 0), main._flat(b) + Vector3(0, 0.6, 0), 1, ausser)
		var h: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			break
		ausser.append(h.rid)
		if h.collider is StaticBody3D:
			o.append(String(h.collider.name))
	return o


func _was(a: Vector3, b: Vector3) -> Array:
	return _treffer(a, b).map(func(n): return "%s bei %.1f/%.1f" % [n, a.x, a.z])


## Freie gerade Strecke bei o
func _bahn(o: Vector3, lang: float) -> Array:
	for r in [0.0, 5.0, 10.0, 16.0]:
		for w in 16:
			var a: Vector3 = main._flat(o) + Vector3(r, 0, 0).rotated(Vector3.UP, w * 0.7)
			var v := Vector3.FORWARD.rotated(Vector3.UP, w * TAU / 16.0)
			if not main.lplan._wand(a, v, lang):
				return [a, a + v * lang]
	return []


func _affe_los(m: Dictionary, a: Vector3, b: Vector3) -> void:
	m.state = "wander"
	m.hold = false
	m["rast"] = false
	m.cd = 999.0
	m.pos = a
	m.target = b
	m.timer = 60.0
	m["fern"] = false
	m["heim"] = 0.0
	for k in ["um", "um_t"]:
		m[k] = 0.0
	m.node.global_position = a


func _hinein() -> void:
	var lp: Node3D = main.local_player
	main.day_time = 0.4
	var m: Dictionary = main.monkeys[0]
	lp.global_position = _boden(m.pos + Vector3(5, 0, 0))
	await _warte(3.0)
	var ba := _bahn(m.pos, 12.0)
	if ba.is_empty():
		_meld("Affe in den Spieler", false, "keine freie Strecke")
	else:
		lp.global_position = _boden((ba[0] as Vector3).lerp(ba[1], 0.5))
		lp.velocity = Vector3.ZERO
		_affe_los(m, ba[0], ba[1])
		await _warte(0.1)
		var r := await _folge(m.node, ba[0], ba[1], 20.0, func(): return m.pos.distance_to(ba[1]) < 1.1 or m.state != "wander")
		_meld("Affe in den Spieler", r[1] > 1.1 and r[0] < 20.0, "nächster Abstand %.2f m (soll 1.3), zur Seite %.2f m, da nach %.1f s, Zustand %s" % [r[1], r[3], r[0], m.state])
	main._hw_ensure(4)
	lp.global_position = _boden(main.CENTER + Vector3(0, 0, 8))
	await _warte(4.0)
	if main.workers.is_empty():
		_meld("Helfer in den Spieler", false, "keine Helfer")
		return
	var w: Dictionary = main.workers[0]
	var sitz: Vector3 = main._hw_seat(0)
	for i in 24:
		var v := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 24.0)
		var a := sitz + v * 11.0
		if main.lplan._wand(sitz + v * 0.6, v, 10.5):
			continue
		lp.global_position = _boden(sitz + v * 6.0)
		lp.velocity = Vector3.ZERO
		w.pos = a
		w.state = 5
		await _warte(1.0)
		var kn: Node3D = main.worker_vis[0].node
		w.pos = a
		w.state = 5
		kn.global_position = a
		var r := await _folge(kn, a, sitz, 20.0, func(): return w.state != 5)
		_meld("Helfer in den Spieler", r[1] > 1.1 and r[0] < 20.0, "nächster Abstand %.2f m (soll 1.3), zur Seite %.2f m, sitzt nach %.1f s, Zustand %s" % [r[1], r[3], r[0], w.state])
		return
	_meld("Helfer in den Spieler", false, "keine freie Strecke")


# 4b) gerader Weg führt durch Haus oder Baum

## Zwei freie Orte, zwischen denen etwas Festes steht
func _quer(c: Vector3, r: float) -> Array:
	for w in 24:
		var v := Vector3.FORWARD.rotated(Vector3.UP, w * TAU / 24.0)
		var a: Vector3 = main._flat(c) + v * r
		var b: Vector3 = main._flat(c) - v * r
		var eng := false
		for k in 8:
			var s := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0)
			eng = eng or main.lplan._steckt(a) or main.lplan._steckt(b) or main.lplan._wand(a, s, 1.2) or main.lplan._wand(b, s, 1.2)
		if not eng and not _treffer(a, b).is_empty():
			return [a, b]
	return []


func _umweg(name_: String, n: Node3D, ab: Array, sek: float, da: Callable) -> void:
	var ohne := _treffer(ab[0], ab[1])
	var r := await _folge(n, ab[0], ab[1], sek, da)
	_meld("Umweg " + name_, r[2] == 0 and r[0] < sek, "gerade ginge es durch %s; mit Regel %d-mal durch Festes, bis %.1f m daneben, da nach %.1f s (gerade Strecke %.1f m)" % [ohne, r[2], r[3], r[0], ab[0].distance_to(ab[1])])


## Spieler daneben, nicht im Weg
func _daneben(ab: Array) -> void:
	var quer: Vector3 = main._flat(ab[1] - ab[0]).normalized().cross(Vector3.UP)
	main.local_player.global_position = _boden((ab[0] as Vector3).lerp(ab[1], 0.5) + quer * 13.0)
	main.local_player.velocity = Vector3.ZERO
	await _warte(1.5)


func _umwege() -> void:
	main.day_time = 0.4
	# Affe um einen Baum
	var m: Dictionary = main.monkeys[0]
	main.local_player.global_position = _boden(m.pos + Vector3(4, 0, 0))
	await _warte(2.0)
	var ab := []
	for i in main._trees_near(m.pos, 25.0):
		ab = _quer(main.tree_pos(i), 4.0)
		if not ab.is_empty():
			break
	if ab.is_empty():
		_meld("Umweg Affe", false, "kein Baum gefunden")
	else:
		await _daneben(ab)
		_affe_los(m, ab[0], ab[1])
		await _warte(0.1)
		await _umweg("Affe um einen Baum", m.node, ab, 25.0, func(): return m.pos.distance_to(ab[1]) < 1.1 or m.state != "wander")
	# Kunde, Stammgast-Regel und Henne um Häuser
	var st: Vector3 = main.campschmuck.stall        # Hennen laufen nur, wenn man in der Nähe ihres Stalls ist
	var huhn: Array = main.station_pos.keys().filter(func(k): return not k in ["schreinerei", "schmiede"])
	huhn.sort_custom(func(x, y): return main.station_pos[x].distance_to(st) < main.station_pos[y].distance_to(st))
	var hennen := 0
	for h in ["schreinerei", "schmiede"] + huhn:
		if hennen == 2:
			break
		var c: Vector3 = main.station_pos.get(h, main.LP.station(h))
		main.local_player.global_position = _boden(c + Vector3(0, 0, 12))
		await _warte(2.0)
		ab = []
		for r in [5.0, 6.0, 7.0, 8.0, 9.0]:
			ab = _quer(c, r)
			if not ab.is_empty():
				break
		if ab.is_empty():
			if not h in huhn:   # für die Hennen gibt es genug andere Häuser
				_meld("Umweg bei " + h, false, "keine Strecke")
			continue
		hennen += int(h in huhn)
		await _daneben(ab)
		var ziel: Vector3 = ab[1]
		if h == "schreinerei" and not main.kunden.figs.is_empty():
			var f: Dictionary = main.kunden.figs.values()[0]
			f.n.global_position = ab[0]
			f.zustand = "kommt"
			f.weg = [ziel]
			await _warte(0.1)
			await _umweg("Kunde um " + h, f.n, ab, 45.0, func(): return f.weg.is_empty())
		elif h == "schmiede" and not main.workers.is_empty():
			var w := {"pos": ab[0], "yaw": 0.0}      # eigener Eintrag: den echten Helfer schickt sein Beruf woandershin
			var kn: Node3D = main._make_helper(0)
			main.add_child(kn)
			kn.global_position = ab[0]
			var fertig := [false]
			var geh := func():
				fertig[0] = fertig[0] or main._worker_walk(w, ziel, get_process_delta_time())
				kn.global_position = w.pos
			get_tree().process_frame.connect(geh)
			await _umweg("Helfer um " + h, kn, ab, 45.0, func(): return fertig[0])
			get_tree().process_frame.disconnect(geh)
			kn.queue_free()
		else:
			var hu: Dictionary = main.campschmuck.huehner[0] if not main.campschmuck.huehner.is_empty() else {}
			if hu.is_empty():
				_meld("Umweg Henne", false, "keine Henne")
				continue
			hu.n.global_position = ab[0]
			hu.ziel = ziel
			hu.t = 99.0
			await _warte(0.1)
			await _umweg("Henne um " + h, hu.n, ab, 90.0, func(): return main._flat(hu.n.global_position - ziel).length() < 0.4 or hu.ziel != ziel)
			if hu.ziel != ziel:
				print("PROBE Henne hat umgedreht und ein anderes Ziel genommen")
	await _alle_haeuser()


## Derselbe Laufschritt um jedes Haus im Lager, aus acht Richtungen, gerechnet mit 60 Schritten je Sekunde
func _alle_haeuser() -> void:
	main.local_player.global_position = _boden(main.CENTER + Vector3(0, 0, 6))
	await _warte(2.0)
	main.wegnetz.weg_us = 0
	var bilder := 0
	var fragen := 200
	var b0 := Engine.get_process_frames()
	for i in fragen:                      # immer vier auf einmal, mitten im laufenden Spiel
		var w1 := Vector3.FORWARD.rotated(Vector3.UP, i * 0.7) * (20.0 + i % 45)
		var auf: Dictionary = main.wegnetz.bestelle(main.CENTER + w1, main.CENTER - w1)
		if i % 4 == 3:
			while not auf.fertig:
				await get_tree().process_frame
	bilder = Engine.get_process_frames() - b0
	var laengste: int = main.wegnetz.weg_us
	var t1 := Time.get_ticks_usec()
	for i in 100:
		main.wegnetz._process(0.01)
	print("PROBE Wegenetz: fertig %s, beim Füllen höchstens %.2f ms je Bild, danach %.3f ms je Bild, %d Fragen quer durchs Lager in %d Bildern, längstes Bild %.2f ms" % [main.wegnetz.fertig, main.wegnetz.maximal_us / 1000.0, (Time.get_ticks_usec() - t1) / 100000.0, fragen, bilder, laengste / 1000.0])
	for muss in [true, false]:
		var wege := 0
		var da := 0
		var gerade_durch := 0
		var regel_durch := 0
		var aufgegeben := 0
		var zeit := 0.0
		var strecke := 0.0
		var schlimm := []
		for h in main.station_pos:
			var c: Vector3 = main.station_pos[h]
			if main._flat(c).distance_to(main._flat(main.CENTER)) > 80.0:
				continue
			for w in 8:
				var v := Vector3.FORWARD.rotated(Vector3.UP, w * TAU / 8.0)
				var a: Vector3 = main._flat(c) + v * 8.0
				var b: Vector3 = main._flat(c) - v * 8.0
				for r in [8.0, 10.0, 12.0, 6.0]:     # Anfang und Ziel müssen im Freien liegen, nicht im Block des Nachbarhauses
					a = main._flat(c) + v * r
					b = main._flat(c) - v * r
					if not main.lplan._steckt(a) and not main.lplan._steckt(b):
						break
				if main.lplan._steckt(a) or main.lplan._steckt(b):
					continue
				if range(8).any(func(k): return main.lplan._wand(a, Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0), 1.0) or main.lplan._wand(b, Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0), 1.0)):
					continue
				if _treffer(a, b).is_empty():
					continue
				wege += 1
				gerade_durch += 1
				var d := {}
				var p := a
				var t := 0.0
				var durch := 0
				while t < 60.0 and p.distance_to(b) > 0.2:
					main.wegnetz.sofort()              # hier laufen alle Schritte in einem Bild
					var q: Vector3 = main.lplan.geh(d, p, b, 2.2 / 60.0, 1.0 / 60.0, muss)
					durch += int(not _treffer(p, q).is_empty())
					p = q
					t += 1.0 / 60.0
					if d.fest and not muss:
						aufgegeben += 1
						break
				if p.distance_to(b) <= 0.2:
					da += 1
					zeit += t
					strecke += a.distance_to(b) / 2.2
				regel_durch += int(durch > 0)
				if durch > 0 or t >= 60.0:
					schlimm.append("%s/%d %.0fs %d" % [h, w, t, durch])
			await get_tree().process_frame
		_meld("Alle Häuser, %s" % ("muss ankommen" if muss else "darf umdrehen"), da + aufgegeben == wege and (muss or regel_durch == 0), "%d Wege, gerade durch Festes %d, mit Regel durch Festes %d, angekommen %d, umgedreht %d, Zeit %.0f s statt %.0f s gerade. %s" % [wege, gerade_durch, regel_durch, da, aufgegeben, zeit, strecke, schlimm])


# 5) Kundenbesuch: Ankunft bis Übergabe. Nebenher läuft der alte gerade Schritt (Stand vor 222) mit denselben Bildzeiten mit

func _kunden() -> void:
	var ku: Node = main.kunden
	var lp: Node3D = main.local_player
	main._ensure_orders()
	var sp: Vector3 = main.station_pos.get("schreinerei", main.LP.station("schreinerei"))
	lp.global_position = _boden(sp + (ku._platz(1, false) - sp) * 2.4)
	await _warte(2.0)
	for k in ku.figs:
		ku.figs[k].n.queue_free()
	ku.figs.clear()
	ku._abgleich()
	var alt := {}
	var neu := {}
	for k in ku.figs:
		var f: Dictionary = ku.figs[k]
		alt[k] = {"p": f.n.position, "weg": f.weg.duplicate(), "ziel": f.ziel, "t": -1.0, "durch": []}
		neu[k] = {"t": -1.0, "durch": [], "alt": f.n.position}
	var t := 0.0
	while t < 120.0 and (alt.values() + neu.values()).any(func(x): return x.t < 0.0):
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		for k in alt:
			var x: Dictionary = alt[k]
			if x.t >= 0.0:
				continue
			var z: Vector3 = x.weg[0] if not x.weg.is_empty() else x.ziel
			var v: Vector3 = main._flat(z - x.p)
			if v.length() >= 0.15:
				var vorher: Vector3 = x.p
				x.p = main._flat(x.p + v.normalized() * minf(v.length(), ku.SPEED * d))
				x.durch.append_array(_was(vorher, x.p))
			elif not x.weg.is_empty():
				x.weg.pop_front()
			else:
				x.t = t
		for k in neu:
			if neu[k].t < 0.0 and ku.figs.has(k):
				var p: Vector3 = ku.figs[k].n.position
				neu[k].durch.append_array(_was(neu[k].alt, p))
				neu[k].alt = p
				if ku.figs[k].zustand == "wartet":
					neu[k].t = t
	for k in neu:
		_meld("Kunde %s kommt an" % k, neu[k].t > 0.0 and neu[k].t < alt[k].t * 1.25 + 1.0, "nach %.1f s, alter Schritt %.1f s, durch Festes %s, alter Schritt %s" % [neu[k].t, alt[k].t, neu[k].durch, alt[k].durch])
	for k in ku.figs.keys():
		var f: Dictionary = ku.figs[k]
		if f.big:
			continue
		main._give(1, f.i, int(f.n_soll))
		var vor := Time.get_ticks_msec()
		var zahl := int(main.prog.get("kunden", {}).get(str(f.k), 0))
		var r := await _druck(func(): return f.n.global_position + Vector3(0, 1.2, 0), 1.8)
		await _warte(1.0)
		_meld("Kunde %s bekommt die Ware" % k, int(main.prog.get("kunden", {}).get(str(f.k), 0)) == zahl + 1, "%s, %.1f s nach dem Hingehen" % [r, (Time.get_ticks_msec() - vor) / 1000.0])
		break
