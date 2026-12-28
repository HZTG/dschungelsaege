extends "res://tier216.gd"
## Update 216 Schneckenrennen: vier Schnecken, eine Minute, sehr viel Spannung. [E] sucht die eigene Schnecke aus, im Rennen feuert [E] sie an.
## Anfeuern hilft im ruhigen Takt. Ruft man zu schnell, erschrickt sie und verschwindet kurz im Haus. Es geht um nichts als die Ehre (und Salat).
## Der Host lässt sie kriechen (s) und schickt dreimal je Sekunde, wo sie sind. Daten: prog.schnecken {Name: Siege}

const PLATZ := AABB(Vector3(-4.1, 0, -2.4), Vector3(8.2, 2.4, 4.8))
const RINGE := [58.0]
const BAHN_Z := -0.95
const LANG := 5.5                  # von Start bis Ziel (Modell: x -2.75 bis 2.75)
const OBEN := 0.19
const WAHL_S := 12.0
const RENN_S := 62.0               # so lange braucht eine Schnecke ohne Hilfe
const RUHE_S := 0.75               # schneller hintereinander rufen erschreckt sie
const PREIS_MAX := 3
const NAMEN := ["Rasende Rosi", "Turbo-Theo", "Blitz-Berta", "Schleich-Schorsch"]
const SPRUCH := [
	"%s liegt vorn! Um fast eine Fühlerlänge!", "%s führt. Die Menge hält den Atem an.", "%s an der Spitze. Das ist der reine Wahnsinn!",
	"%s vorn! So schnell war hier noch niemand, seit gestern.", "%s führt und schaut sich in Ruhe die Gegend an.",
]

var phase := ""                    # "", "wahl", "lauf", "ziel"
var uhr := 0.0
var wahl := {}                     # Spieler -> Schnecke
var weg_ := PackedFloat32Array([0, 0, 0, 0])
var zu := PackedByteArray([0, 0, 0, 0])   # 1 = im Haus, 2 = frisst Salat, 3 = schläft
var sieger := -1
# Host
var s: Array = []                  # je Schnecke {mut, laune, lt, zu_t, ruf, salat}
var senden := 0.0
var satz_t := 0.0
# Bild
var bild: Array = []               # je Schnecke {n, k, augen, haus, x}
var salat: MeshInstance3D
var gaeste: Array = []
var tafel: Label3D
var satz := ""
var ruf_t := 9.0


func _init() -> void:
	_init_216("schnecken")
	titel = "Schneckenrennen"


func bauen() -> void:
	node = Node3D.new()
	node.name = "SchneckenRennen"
	main.add_child(node)
	fk.verstecken(self)
	neu("SchneckenBahn", Vector3(0, 0, BAHN_Z))
	neu("SchneckenTor", Vector3(2.8, 0, BAHN_Z))
	neu("SchneckenTribuene", Vector3(-0.2, 0, 1.15))
	fk.kollision(node, [[Vector3(7.4, 0.17, 2.7), Vector3(0, 0.085, BAHN_Z)], [Vector3(3.6, 0.5, 1.2), Vector3(-0.2, 0.25, 1.5)]])
	fk.rolle(node, 0.07, 1.9, Vector3(-3.7, 0.95, 0.75), Color(0.36, 0.2, 0.11))
	fk.kiste(node, Vector3(1.5, 0.95, 0.07), Vector3(-3.1, 1.5, 0.75), Color(0.2, 0.15, 0.12))
	fk.rolle(node, 0.07, 1.9, Vector3(-2.5, 0.95, 0.75), Color(0.36, 0.2, 0.11))
	fk.schild(node, "SCHNECKENRENNEN", Vector3(-3.1, 1.83, 0.705), 32, Color(1, 0.83, 0.35))
	tafel = fk.schild(node, "", Vector3(-3.1, 1.45, 0.705), 26, Color(0.97, 0.94, 0.85))
	if headless:
		return
	for i in 4:
		var n := Node3D.new()
		node.add_child(n)
		n.rotation.y = -PI / 2
		n.scale = Vector3.ONE * 1.15
		var k := neu("SchneckeK", Vector3.ZERO, n)
		bild.append({"n": n, "k": k, "augen": neu("SchneckeAugen", Vector3(0, 0.26, -0.27), k), "haus": neu("SchneckenHaus%d" % i, Vector3.ZERO, n), "x": 0.0})
	salat = neu("SalatBlatt", Vector3.ZERO)
	salat.visible = false
	schreiben()


func spur(i: int, x: float) -> Vector3:
	return Vector3(-2.95 + x * LANG, OBEN, BAHN_Z + 0.93 - i * 0.62)


func schreiben() -> void:
	var d: Dictionary = main.prog.get("schnecken", {})
	var l := d.keys()
	l.sort_custom(func(a, b): return int(d[a]) > int(d[b]))
	var z := [tr("Meiste Siege:")]
	for n in l.slice(0, 3):
		z.append("%s  %d" % [main.SPRACHE.verdecken(str(n)), int(d[n])])
	tafel.text = "\n".join(z) if l.size() > 0 else tr("Welche Schnecke\nist die schnellste?")


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_ran() -> void:
	var id: int = main._sender()
	if not multiplayer.is_server() or not offen() or not spieler_nah(id, 9.0) or not phase in ["", "wahl"]:
		return
	var alt: int = wahl.get(id, -1)
	var nimm := (alt + 1) % 4 if alt >= 0 else randi() % 4
	for v in 4:  # lieber eine, die noch keiner hat
		if not nimm in wahl.values():
			break
		nimm = (nimm + 1) % 4
	wahl[id] = nimm
	stand_fx.rpc("wahl", wahl, uhr if phase == "wahl" else 0.0)


@rpc("any_peer", "call_local", "reliable")
func req_ruf() -> void:
	var id: int = main._sender()
	if multiplayer.is_server() and phase == "lauf" and wahl.has(id) and spieler_nah(id, 14.0):
		if _ruf(int(wahl[id])):
			ruf_fx.rpc(int(wahl[id]), id)


## Anfeuern. false = sie ist gerade beschäftigt
func _ruf(i: int) -> bool:
	var q: Dictionary = s[i]
	if zu[i] != 0 and zu[i] != 3:
		return false
	if zu[i] == 3:  # Aufwachen!
		zu[i] = 0
		q.zu_t = 0.0
	if uhr - float(q.ruf) < RUHE_S:
		q.zu_t = 3.0
		zu[i] = 1
		q.mut = 0.0
	else:
		q.mut = minf(1.0, float(q.mut) + 0.3)
	q.ruf = uhr
	return true


func _los() -> void:
	s.clear()
	for i in 4:
		s.append({"mut": 0.0, "laune": randf(), "lt": randf_range(1.0, 4.0), "zu_t": 0.0, "ruf": -9.0, "salat": randf_range(0.3, 0.8) if randf() < 0.6 else 9.0})
	weg_ = PackedFloat32Array([0, 0, 0, 0])
	zu = PackedByteArray([0, 0, 0, 0])
	satz_t = 5.0
	stand_fx.rpc("lauf", wahl, 0.0)


func _kriech(delta: float) -> void:
	for i in 4:
		var q: Dictionary = s[i]
		q.mut = maxf(0.0, float(q.mut) - delta * 0.16)
		q.zu_t = float(q.zu_t) - delta
		if zu[i] != 0:
			if float(q.zu_t) > 0.0:
				continue
			zu[i] = 0
		q.lt = float(q.lt) - delta
		if float(q.lt) <= 0.0:
			q.lt = randf_range(3.0, 7.0)
			q.laune = randf()
			if randf() < 0.07:
				zu[i] = 3
				q.zu_t = 4.0
		if weg_[i] > float(q.salat):
			q.salat = 9.0
			zu[i] = 2
			q.zu_t = 2.5
			q.mut = 1.0  # Salat gibt Kraft
		weg_[i] += delta / RENN_S * (0.75 + 0.5 * float(q.laune) + 0.75 * float(q.mut))
		if weg_[i] >= 1.0 and sieger < 0:
			sieger = i


func _host(delta: float) -> void:
	for id in wahl.keys():
		if main._player(id) == null or not spieler_nah(id, 22.0):
			wahl.erase(id)
	if phase != "" and phase != "ziel" and wahl.is_empty():
		stand_fx.rpc("", {}, 0.0)
		return
	match phase:
		"wahl":
			if uhr > WAHL_S:
				_los()
		"lauf":
			sieger = -1
			_kriech(delta)
			senden += delta
			if senden > 0.33 or sieger >= 0:
				senden = 0.0
				weg_fx.rpc(weg_, zu)
			satz_t -= delta
			if satz_t <= 0.0:
				satz_t = randf_range(8.0, 12.0)
				satz_fx.rpc(randi() % SPRUCH.size(), _vorn())
			if sieger >= 0:
				_gewonnen()
		"ziel":
			if uhr > 9.0:
				wahl.clear()
				stand_fx.rpc("", {}, 0.0)


func _vorn() -> int:
	var b := 0
	for i in 4:
		if weg_[i] > weg_[b]:
			b = i
	return b


func _gewonnen() -> void:
	ziel_fx.rpc(sieger)
	var l := wahl.keys().filter(func(id): return int(wahl[id]) == sieger)
	for id in l:
		var d: Dictionary = main.prog.get_or_add("schnecken", {})
		d[main._pname(id)] = int(d.get(main._pname(id), 0)) + 1
		if fk.heute_frei(id, "schnecken", PREIS_MAX):
			fk.heute_plus(id, "schnecken")
			var g: float = fk.preis(1.0)
			main.money += g
			main._tell(id, "Deine Schnecke hat gewonnen! Sie teilt ihren Salat mit dir: +%s Geld" % main.fmt(g))
	if not l.is_empty():
		main.sync_prog.rpc(main.prog)


func fuer_neue(id: int) -> void:
	if phase != "":
		stand_fx.rpc_id(id, phase, wahl, uhr)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func stand_fx(ph: String, w: Dictionary, t: float) -> void:
	if ph == "lauf" and phase != "lauf":
		ton("trillerpfeife", node.global_position, 0.0)
		weg_ = PackedFloat32Array([0, 0, 0, 0])
	phase = ph
	wahl = w.duplicate()
	uhr = t
	satz = ""
	if ph == "wahl":
		weg_ = PackedFloat32Array([0, 0, 0, 0])
		zu = PackedByteArray([0, 0, 0, 0])
	if headless:
		return
	schreiben()
	if ph == "" and not gaeste.is_empty():
		weg(gaeste)
	elif ph != "" and gaeste.is_empty():  # Zuschauer auf der Tribüne
		for g in [["affe", -1.4, 1], ["mensch", -0.5, 2], ["affe", 0.4, 0], ["mensch", 1.1, 1]]:
			gaeste.append(FIG.bauen(main, node, g[0], Vector3(g[1], 0.34 + g[2] * 0.26, 1.15 + g[2] * 0.42), 0.0, 3 + gaeste.size()))


@rpc("authority", "call_local", "unreliable_ordered")
func weg_fx(w: PackedFloat32Array, z: PackedByteArray) -> void:
	if w.size() == 4 and z.size() == 4:
		weg_ = w
		zu = z


@rpc("authority", "call_local", "reliable")
func satz_fx(i: int, wer: int) -> void:
	satz = tr(SPRUCH[clampi(i, 0, SPRUCH.size() - 1)]) % tr(NAMEN[clampi(wer, 0, 3)])


@rpc("authority", "call_local", "reliable")
func ruf_fx(i: int, id: int) -> void:
	pose_an(id, 0.6, func(p: Node3D, t: float):
		p.arm_l.rotation = Vector3(2.7 + sin(t * 20.0) * 0.3, 0, 0.3)
		p.arm_r.rotation = Vector3(2.7 - sin(t * 20.0) * 0.3, 0, -0.3))
	if hier(25.0):
		main.play_sfx("huhu" if randf() < 0.5 else "kicher", wo(spur(i, weg_[i])), -8.0, randf_range(0.9, 1.3))
		main.chips(wo(spur(i, weg_[i]) + Vector3(0, 0.6, 0)), Color(1, 0.8, 0.3), 4)


@rpc("authority", "call_local", "reliable")
func ziel_fx(i: int) -> void:
	phase = "ziel"
	uhr = 0.0
	sieger = i
	satz = tr("%s gewinnt! Mit einem Wimpernschlag Vorsprung!") % tr(NAMEN[i])
	if headless:
		return
	ton("applaus", node.global_position, 0.0)
	main.confetti_at(wo(spur(i, 1.0) + Vector3(0, 0.8, 0)))
	schreiben()


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if not ort_da():
		return
	uhr += delta
	ruf_t += delta
	if multiplayer.is_server():
		_host(delta)
	if headless:
		return
	schau_zeigen(phase != "" and wahl.has(ich_id()) and hier(16.0), 780.0, 128.0)
	if not hier(38.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in 4:
		var b: Dictionary = bild[i]
		b.x = lerpf(b.x, weg_[i], minf(1.0, delta * 4.0))
		var zz: int = zu[i] if phase == "lauf" else 0
		var kriecht := sin(t * 5.0 + i * 1.7) if phase == "lauf" and zz == 0 else 0.0
		b.n.position = spur(i, b.x)
		var drin := zz == 1
		b.k.scale = (b.k.scale as Vector3).lerp(Vector3(0.6, 0.6, 0.25) if drin else Vector3(1.0 - kriecht * 0.03, 1.0 - kriecht * 0.04, 1.0 + kriecht * 0.09), minf(1.0, delta * 10.0))
		b.augen.rotation = Vector3(-0.9 if zz == 3 else (sin(t * 9.0) * 0.25 if zz == 2 else 0.0), sin(t * 0.8 + i * 2.0) * 0.35, sin(t * 1.7 + i) * 0.1)
		b.haus.rotation.z = sin(t * 5.0 + i) * 0.04 + (sin(t * 30.0) * 0.08 if drin else 0.0)
		b.n.position.y += absf(sin(t * 8.0)) * 0.2 if phase == "ziel" and i == sieger else 0.0
		if zz == 2:
			salat.position = b.n.position + Vector3(0.52, 0.04, 0)
	salat.visible = phase == "lauf" and 2 in zu
	for k in gaeste.size():
		var f: Dictionary = gaeste[k]
		var auf := phase == "ziel" or fmod(t + k * 1.3, 6.0) < 1.0
		if f.has("bein_l"):  # sitzt auf der Bank
			f.bein_l.rotation.x = 1.4 if not auf else 0.0
			f.bein_r.rotation.x = f.bein_l.rotation.x
		f.k.position.y = (absf(sin(t * 8.0 + k)) * 0.14 if auf else (-0.12 if f.art == "affe" else -0.42))
		f.arm_l.rotation = Vector3(2.7 + sin(t * 14.0 + k) * 0.3 if auf else 0.7, 0, 0.15)
		f.arm_r.rotation = Vector3(2.7 - sin(t * 14.0 + k) * 0.3 if auf else 0.7, 0, -0.15)
		f.kopf.rotation.y = lerpf(0.5, -0.5, weg_[_vorn()])


func taste() -> String:
	return "Hopp!" if phase == "lauf" and wahl.has(ich_id()) and hier(9.0) else ""


func druck(an: bool) -> void:
	if an and phase == "lauf":
		ruf_t = 0.0
		req_ruf.rpc_id(1)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var m := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	var meine := tr(NAMEN[int(wahl[ich_id()])])
	if phase == "wahl":
		schrift(c, tr("Deine Schnecke: %s") % meine, Vector2(0, 44), 26, gold, g.x, m)
		schrift(c, tr("Noch einmal tippen: andere Schnecke. Start in %d Sekunden.") % maxi(0, ceili(WAHL_S - uhr)) if main.mobile else tr("Noch einmal [E]: andere Schnecke. Start in %d Sekunden.") % maxi(0, ceili(WAHL_S - uhr)), Vector2(0, 88), 19, creme, g.x, m)
		return
	schrift(c, satz if satz != "" else tr("Feuere %s an!") % meine, Vector2(0, 38), 21, gold, g.x, m)
	if phase == "ziel":
		schrift(c, tr("Das war deine! Was für ein Rennen!") if int(wahl[ich_id()]) == sieger else tr("Deine Schnecke ist noch unterwegs. Sie freut sich trotzdem."), Vector2(0, 84), 19, creme, g.x, m)
		return
	var voll := clampf(ruf_t / 1.4, 0.0, 1.0)  # Balken voll = der beste Moment zum Rufen
	var r := Rect2(150, 58, g.x - 300, 22)
	c.draw_rect(r, Color(0.25, 0.17, 0.1))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * voll, r.size.y)), Color(0.45, 0.8, 0.38) if voll >= 1.0 else Color(0.92, 0.6, 0.25))
	var i := int(wahl[ich_id()])
	schrift(c, tr(["Ruf, wenn der Balken voll ist. Nicht zu schnell!", "Erschrocken! Sie sitzt im Haus.", "Kurze Pause: Salat!", "Sie ist eingenickt. Weck sie!"][zu[i]]), Vector2(0, 110), 18, creme, g.x, m)


func target(_p: Vector3) -> Array:
	return ["schnecke"] if node and node.visible and phase in ["", "wahl"] and (fk.schaut(wo(Vector3(-2.6, 0.4, BAHN_Z)), 4.5, 0.75) or fk.schaut(wo(Vector3(0, 0.4, BAHN_Z)), 4.5, 0.75)) else []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	return "[E] Andere Schnecke nehmen" if wahl.has(ich_id()) else "[E] Schnecke aussuchen und mitrennen"


func use(_t: Array) -> void:
	req_ran.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	probe = true
	var alt = main.prog.get("schnecken")
	var geld: float = main.money
	var plaetze := []
	for wie in [1.6, 0.4]:  # im Takt gerufen, dann viel zu schnell
		var siege := 0
		for n in 12:
			wahl = {ich_id(): 2}
			_los()
			phase = "lauf"
			sieger = -1
			var t := 0.0
			var ruf := 0.0
			while sieger < 0 and t < 200.0:
				t += 0.1
				uhr = t
				ruf -= 0.1
				if ruf <= 0.0:
					ruf = wie
					_ruf(2)
				_kriech(0.1)
			if t < 25.0 or t > 110.0:
				f.append("schnecken: Rennen dauert %d s" % int(t))
			siege += int(sieger == 2)
		plaetze.append(siege)
	if plaetze[0] < 9 or plaetze[1] > 3:
		f.append("schnecken: Anfeuern wirkt nicht richtig %s" % [plaetze])
	main.prog.erase("schnecken")
	sieger = 2
	_gewonnen()
	if int(main.prog.get("schnecken", {}).get(main._pname(ich_id()), 0)) != 1:
		f.append("schnecken: Sieg nicht gezählt")
	main.prog.erase("schnecken")
	if alt != null:
		main.prog["schnecken"] = alt
	main.money = geld
	wahl = {}
	stand_fx("", {}, 0.0)
	probe = false
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	main.shot_posen.append(["schnecken", func():
		main.day_time = 0.45
		main._pose(wo(Vector3(0.4, 0.3, -5.6)), wo(Vector3(0, 0.3, 0)), -0.08)
		wahl = {ich_id(): 0}
		_los()
		weg_ = PackedFloat32Array([0.45, 0.62, 0.38, 0.55])
		for b in bild:
			b.x = 0.4
		await get_tree().create_timer(1.6).timeout])
	main.shot_posen.append(["schnecken_nah", func():
		main._pose(wo(Vector3(1.4, 0.3, -3.6)), wo(Vector3(0.2, 0.3, -0.9)), -0.3)
		zu = PackedByteArray([0, 2, 1, 0])
		s[1].zu_t = 9.0
		s[2].zu_t = 9.0
		await get_tree().create_timer(0.6).timeout])
	main.shot_posen.append(["schnecken_ziel", func():
		main._pose(wo(Vector3(4.2, 0.3, -4.0)), wo(Vector3(1.0, 0.3, 0)), -0.1)
		weg_[1] = 1.0
		bild[1].x = 1.0
		ziel_fx(1)
		await get_tree().create_timer(0.6).timeout])
