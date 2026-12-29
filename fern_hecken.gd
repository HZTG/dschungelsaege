extends "res://fern216.gd"
## Update 216, Zone 6: Heckentiere. Drei Büsche, eine Schere. Nach vier Schnitten wird aus dem Klotz ein Hase, ein Elefant oder ein Schwan. Sind alle drei
## fertig, laufen sie einmal los und tanzen. Und jede Nacht laufen sie wieder herum, man kann sie streicheln und ein Stück auf ihnen reiten.
## Am nächsten Camp-Tag sind sie wieder zugewachsen. Stand: prog.fern.hecken {t: Tag, c0..c2: Schnitte, a0..a2: Tier, n: fertige Tiere}

const PLATZ := AABB(Vector3(-5.2, 0, -2.6), Vector3(10.4, 2.6, 5.6))
const ORTE := [Vector3(-3.5, 0, 0), Vector3(0, 0, 0.9), Vector3(3.5, 0, 0)]
const TIERE := ["HeckeHase", "HeckeElefant", "HeckeSchwan"]
const NAMEN := ["Hase", "Elefant", "Schwan"]
const SCHNITTE := 4
const TANZ_S := 16.0
const RATE := ["Autsch! Ach nein, kitzelt nur.", "Vorne kürzer, hinten lang, bitte.", "Oh! Ich spüre schon ein Ohr. Oder einen Rüssel?"]
const FERTIG := ["Ein HASE! Ich wollte immer hoppeln!", "Ein ELEFANT! Endlich passt meine Größe!", "Ein SCHWAN! Seht meinen Hals! SEHT IHN!"]
const NACHT := ["Psst! Nachts dürfen wir laufen.", "Nicht dem Gärtner sagen!", "Meine Beine! Ich habe Beine!", "Kitzel mich noch mal mit der Schere!"]

var tier: Array = []          # {n: Gelenk, klotz, form, sagt}
var tanz := 0.0
var lauf := 0.0
var reit := -1


func _init() -> void:
	_neu("hecken", 6, 5.6, "Heckentiere", "Lumi: Drei Büsche brauchen einen Friseur. Und nachts, sagt man, laufen hier Büsche herum.", "hecken")


func c(i: int) -> int:
	return x("c%d" % i) if x("t") == tag() + 1 else 0


func alle_fertig() -> bool:
	return range(3).all(func(i): return c(i) >= SCHNITTE)


func aufbau() -> void:
	tier = []
	for i in 3:
		var g := gelenk(ORTE[i])
		tier.append({"n": g, "klotz": fern("HeckeKlotz", Vector3.ZERO, g), "form": null, "art": -1})
	_zeigen()


func _zeigen() -> void:
	for i in 3:
		var d: Dictionary = tier[i]
		var art_ := x("a%d" % i) if c(i) >= SCHNITTE else -1
		d.klotz.visible = art_ < 0
		d.klotz.scale = Vector3(1.0 - 0.07 * c(i), 1.0 - 0.03 * c(i), 1.0 - 0.07 * c(i))
		if art_ != d.art:
			d.art = art_
			if d.form:
				d.form.queue_free()
				d.form = null
			if art_ >= 0:
				d.form = fern(TIERE[art_ % 3], Vector3.ZERO, d.n)


func tat(s: int, i: int) -> void:
	if i >= 10:               # streicheln
		if bei(s, Vector3.ZERO, 12.0):
			melde("lieb", [i % 10 % 3, randi() % NACHT.size()])
		return
	if i < 0 or i > 2 or c(i) >= SCHNITTE or not bei(s, ORTE[i], 4.0):
		return
	if x("t") != tag() + 1:
		for k in 3:
			merke("c%d" % k, 0)
		merke("t", tag() + 1)
	merke("c%d" % i, c(i) + 1)
	if c(i) >= SCHNITTE:
		var frei := range(3).filter(func(a): return not range(3).any(func(k): return k != i and c(k) >= SCHNITTE and x("a%d" % k) == a))
		merke("a%d" % i, frei.pick_random())
		merke("n", x("n") + 1)
	melde("schnitt", [i, c(i), x("a%d" % i)])
	if alle_fertig():
		melde("tanz")
		lohn(leute(14.0), "honig", 1, "Die Heckentiere bedanken sich für die neue Frisur.")


func bild(delta: float) -> void:
	tanz = maxf(0.0, tanz - delta)
	var los_: bool = tanz > 0.0 or main.is_night()
	lauf = move_toward(lauf, 1.0 if los_ else 0.0, delta * 0.7)
	if fposmod(uhr, 1.0) < delta:
		_zeigen()             # neuer Tag: wieder zugewachsen
	for i in 3:
		var d: Dictionary = tier[i]
		var g: Node3D = d.n
		if d.art < 0:
			g.position = g.position.move_toward(ORTE[i], delta * 3.0)
			g.rotation = Vector3(0, 0, 0.02 * sin(uhr * 2.0 + i))
			continue
		var w := uhr * 0.42 + i * TAU / 3.0
		var kreis := Vector3(cos(w) * 4.3, 0, sin(w) * 2.4 + 0.3)
		var alt := g.position
		g.position = ORTE[i].lerp(kreis, smoothstep(0.0, 1.0, lauf))
		var hops: float = [1.0, 0.25, 0.4][d.art] * absf(sin(uhr * [5.0, 3.0, 4.0][d.art])) * lauf
		g.position.y = hops * 0.6
		g.rotation.z = 0.09 * sin(uhr * 5.0 + i) * lauf
		var v := g.position - alt
		if lauf > 0.3 and Vector2(v.x, v.z).length() > 0.001:
			g.rotation.y = lerp_angle(g.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 6.0))
		elif lauf <= 0.3:
			g.rotation.y = lerp_angle(g.rotation.y, 0.0, minf(1.0, delta * 3.0))
		d.form.scale = Vector3(1, 1.0 + 0.03 * sin(uhr * 2.3 + i), 1)
	if reit >= 0:
		var lp = main.local_player
		var g2: Node3D = tier[reit].n
		if tier[reit].art < 0 or lauf < 0.2 or Input.is_action_just_pressed("jump") and lp._playing():
			reit = -1
			hopp(5.0)
		else:
			lp.velocity = Vector3.ZERO
			lp.global_position = g2.global_position + Vector3(0, [1.25, 1.5, 1.1][tier[reit].art], 0)


func fx(was: String, d: Array) -> void:
	match was:
		"schnitt":
			var i := clampi(int(d[0]), 0, 2)
			var o: Vector3 = tier[i].n.position
			ton("klack", o + Vector3(0, 1, 0), 2.0, 1.6)
			spaeter(0.15, func(): ton("raschel", o, 0.0, 1.2))
			spritz(o + Vector3(0, 1.2, -0.6), Color(0.35, 0.66, 0.3), 16)
			var sch := fern("HeckenSchere", o + Vector3(0.7, 1.3, -1.1), null, 1.2)
			var tw := sch.create_tween()
			for k in 3:
				tw.tween_property(sch, "rotation:y", 0.5, 0.07)
				tw.tween_property(sch, "rotation:y", -0.2, 0.07)
			tw.tween_callback(sch.queue_free)
			if int(d[1]) < SCHNITTE:
				_zeigen()
				pop(tier[i].n, 0.12)
				sagen(RATE[(int(d[1]) - 1) % RATE.size()], o + Vector3(0, 2.6, 0), 2.2)
			else:
				_zeigen()
				pop(tier[i].n, 0.4, 0.8)
				ton("funkeln", o, 0.0)
				spritz(o + Vector3(0, 1.4, 0), Color(0.4, 0.75, 0.35), 30)
				sagen(FERTIG[int(d[2]) % 3], o + Vector3(0, 3.0, 0), 3.0)
		"tanz":
			spaeter(2.4, func():
				tanz = TANZ_S
				ton("fanfare", Vector3.ZERO, -2.0, 1.1)
				main.confetti_at(wo(Vector3(0, 3.0, 0)))
				sagen("Und jetzt alle! Wir haben BEINE!", Vector3(0, 3.6, 0), 3.0))
		"lieb":
			var j := clampi(int(d[0]), 0, 2)
			pop(tier[j].n, 0.15)
			ton("raschel", tier[j].n.position, 0.0, 1.3)
			sagen(NACHT[int(d[1]) % NACHT.size()], tier[j].n.position + Vector3(0, 3.0, 0), 2.6)


func target(p: Vector3) -> Array:
	if drin == null or reit >= 0 or main._flat(p).distance_to(node.position) > 9.0:
		return []
	for i in 3:
		if fk.schaut(tier[i].n.global_position + Vector3(0, 1.0, 0), 3.6, 0.75):
			if tier[i].art < 0:
				return ["hecke", i]
			return ["hecke", 20 + i] if lauf > 0.5 else ["hecke", 10 + i]
	return []


func prompt(t: Array) -> String:
	if t[1] < 10:
		return "[E] Die Hecke schneiden"
	return "[E] Aufsteigen" if t[1] >= 20 else tr("[E] %s aus Blättern streicheln") % tr(NAMEN[tier[t[1] % 10].art])


func use(t: Array) -> void:
	if t[1] >= 20:
		reit = t[1] % 10
		main.notify_local("Spring, dann steigst du wieder ab.")
		main.play_sfx("huiii", null, -4.0)
	will(int(t[1]) if t[1] < 20 else t[1] - 10)


func _abbau() -> void:
	reit = -1
	super()


func probe() -> Array:
	var f := []
	for i in 3:
		main.local_player.global_position = wo(ORTE[i] + Vector3(0, 0.2, -1.8))
		for k in SCHNITTE + 1:
			tat(1, i)
			bild(0.1)
	if not alle_fertig() or x("n") != 3 or [x("a0"), x("a1"), x("a2")].any(func(a): return [x("a0"), x("a1"), x("a2")].count(a) != 1):
		f.append("hecken: %s" % [main.prog.fern.hecken])
	_zeigen()
	tanz = 5.0
	for i in 20:
		bild(0.1)
	if tier[0].n.position.distance_to(ORTE[0]) < 0.5:
		f.append("hecken: sie laufen nicht los")
	return f


func bilder() -> Array:
	var fertig_ := func():
		var h := {"r": int(main.season), "e": 1, "t": tag() + 1}
		for i in 3:
			h["c%d" % i] = SCHNITTE
			h["a%d" % i] = i
		main.prog.get_or_add("fern", {})["hecken"] = h
		_zeigen()
	return [["hecken_vorher", Vector3(0, 0, -7.6), Vector3(0, 0, 0), 0.45, func():
			main.local_player.global_position = wo(ORTE[1] + Vector3(-1.0, 0.2, -2.2))
			fx("schnitt", [1, 2, 0])
			await get_tree().create_timer(0.3).timeout, 0.0],
		["hecken_fertig", Vector3(0, 0, -7.6), Vector3(0, 0, 0), 0.45, fertig_, 0.0],
		["hecken_nacht", Vector3(0, 0, -8.6), Vector3(0, 0, 0), 0.92, func():
			fertig_.call()
			tanz = 30.0
			await get_tree().create_timer(3.0).timeout, 0.0]]
