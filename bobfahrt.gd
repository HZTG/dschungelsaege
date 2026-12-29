extends "res://winterspiel.gd"
## Runde 217 (Idee i40): bis zu vier Leute sitzen in einem hohlen Stamm und rasen eine Eisbahn hinunter. Erst schieben alle an (schnell drücken),
## dann lehnen sich alle: Der Stamm fährt dorthin, wohin die meisten wollen. Wer sich in der Kurve nicht einig ist, fährt ein Stück kopfüber.
## Unterwegs steigt Pinguin Paul zu, und Schneemänner stehen im Weg. Am Ende steckt der ganze Trupp im Schneehaufen, nur die Beine schauen heraus.
## Der Host rechnet den einen Bob (schritt), alle anderen rollen ihm nach. Strecke: bobbahn.gd. Stand: prog.winter.bob = [Sekunden, Namen]

const BOB := preload("res://bobbahn.gd")
const KIPP := 1.18             # so weit die Wand hinauf, dann fällt er um
const SCHIEB_S := 3.4
const PAUL := [0.30, 0.66]     # da steigt er zu und wieder aus (Anteil der Strecke)
const MAENNER := [[0.14, 0.0], [0.24, 0.35], [0.38, -0.3], [0.47, 0.25], [0.57, 0.0], [0.7, -0.35], [0.8, 0.3]]
const RUFE := ["LINKS! Nein, das andere Links!", "Wer hat gebremst? Wir haben gar keine Bremse!", "Ich hab die Augen zu! Ist das schlimm?", "Mein Po ist schon im Ziel!", "Lehnt euch! LEHNT EUCH!", "Ich will aussteigen! Jetzt! Bitte! Hallo?"]

var bob: Node3D
var paul: Node3D
var maenner: Array = []
var haufen: Node3D
var zeig_bob: Node3D
var tafel_: Label3D
# Host rechnet das, die anderen bekommen es
var s := 0.0
var v := 0.0
var w := 0.0                   # Winkel in der Rinne
var vw := 0.0
var kipp := 0.0                # Sekunden kopfüber
var getroffen := 0             # Bits: Schneemänner
var lenker := {}               # Host: Spieler -> -1..1
var druecker := {}             # Host: Spieler -> wie oft angeschoben
var send_t := 0.0
var mein := 0.0
var mein_alt := 9.0
var ruf_t := 3.0
var kam_da := false
var gekippt := 0


func _init() -> void:
	super()
	ort = Vector3(27.5, 0, 17)
	ort_ry = -0.75 + PI
	weit = 8.0
	titel = "Bob im hohlen Stamm"


func aufbau() -> void:
	zeig_bob = gelenk(Vector3(0, 0, 0.4))
	modell("w_bob", Vector3.ZERO, zeig_bob, 1.1, 1.2)
	var sch := modell("w_schild", Vector3(-3.6, 0, -0.6), node, 1.0, -0.3)
	tafel_ = fk.schild(sch, "", Vector3(0, 1.55, -0.13), 44, Color(0.3, 0.16, 0.06))
	_schild()
	fk.kollision(node, [[Vector3(4.2, 1.3, 2.6), Vector3(0, 0.6, 0.4)]])
	var ende: Transform3D = BOB.lage(BOB.lang())
	if headless:
		return
	haufen = Node3D.new()
	talort().tal.add_child(haufen)
	haufen.position = _haufen_ort()
	modell("w_haufen", Vector3.ZERO, haufen)
	var oben: Transform3D = BOB.lage(2.0)
	var r := modell("w_rampe", Vector3.ZERO, talort().tal)
	r.position = oben.origin + Vector3(0, -1.3, 1.5)
	r.rotation.y = Basis.looking_at(Vector3(-oben.basis.z.x, 0, -oben.basis.z.z), Vector3.UP).get_euler().y
	fk.schild(r, tr("BOBBAHN\nEs geht nur abwärts"), Vector3(0, 4.6, -2.7), 60, Color(1, 1, 1), 0.0)
	maenner = []
	for m in MAENNER:
		var k := modell("w_kegel", Vector3.ZERO, talort().tal, 1.15)
		k.transform = BOB.lage(m[0] * BOB.lang(), m[1]).scaled_local(Vector3.ONE * 1.15)
		k.rotate_object_local(Vector3.UP, PI)
		maenner.append(k)
	bob = Node3D.new()
	talort().tal.add_child(bob)
	modell("w_bob", Vector3.ZERO, bob)
	bob.visible = false
	paul = pingu(bob, Vector3(0, 1.0, -1.9), 0.75)
	paul.visible = false
	if ende.origin.y > 1.0:
		push_warning("bobfahrt: das Ziel liegt in der Luft")


func _haufen_ort() -> Vector3:
	var e: Transform3D = BOB.lage(BOB.lang())
	return Vector3(e.origin.x, 0, e.origin.z) - e.basis.z * 2.2


func _schild() -> void:
	if tafel_:
		var r: Array = weiss("bob", [])
		tafel_.text = tr("BOB IM STAMM\nRekord %s s\n%s") % ["%.1f" % float(r[0]), str(r[1])] if r.size() == 2 else tr("BOB IM STAMM\nBis zu vier Leute.\nBremse: keine.")


# ---------------------------------------------------------------- Rechnen

## Ein Bild weiter. l = wohin sich alle zusammen lehnen (-1 bis 1). Gibt zurück, was passiert ist
func schritt(delta: float, l: float) -> Array:
	var p := []
	var rest: float = BOB.lang() - s
	kipp = maxf(0.0, kipp - delta)
	v += (9.8 * BOB.steil(s) * 1.15 - 0.0044 * v * v - (2.2 if kipp > 0.0 else 0.0)) * delta
	v = maxf(v, 4.0 if rest > 2.0 else 0.0)
	if rest < BOB.AUSLAUF:
		v = minf(v, maxf(6.0, sqrt(rest * 14.0)))
	vw += (BOB.kurve(s) * v * v / BOB.R * 0.95 - 3.4 * sin(w) + l * 6.2 * clampf(v / 9.0, 0.2, 1.0) * float(kipp <= 0.0) - vw * 1.7) * delta
	w += vw * delta
	if absf(w) > KIPP:
		w = signf(w) * KIPP
		vw = -signf(w) * 0.6
		if kipp <= 0.0:
			kipp = 1.7
			v *= 0.72
			p.append("kipp")
	var war := s
	s = minf(s + v * delta, BOB.lang())
	for i in MAENNER.size():
		var ms: float = MAENNER[i][0] * BOB.lang()
		if war < ms and s >= ms and absf(w - MAENNER[i][1]) < 0.34 and getroffen >> i & 1 == 0:
			getroffen |= 1 << i
			v *= 0.93
			p.append("mann")
	return p


## Alle lehnen sich: die Mehrheit gewinnt, zu mehreren zieht es etwas stärker
static func summe(l: Dictionary) -> float:
	if l.is_empty():
		return 0.0
	var x := 0.0
	for k in l:
		x += l[k]
	return clampf(x / l.size() * (1.0 + 0.1 * (l.size() - 1)), -1.2, 1.2)


# ---------------------------------------------------------------- Host

func los() -> void:
	s = 2.0
	v = 0.0
	w = 0.0
	vw = 0.0
	kipp = 0.0
	getroffen = 0
	gekippt = 0
	lenker = {}
	druecker = {}
	setze("schieb", spieler, [])


func host(delta: float) -> void:
	match phase:
		"schieb":
			if uhr > SCHIEB_S:
				var n := 0
				for k in druecker:
					n += int(druecker[k])
				v = 4.0 + 8.0 * clampf(float(n) / (14.0 * spieler.size()), 0.0, 1.0)
				setze("fahrt", spieler, [snappedf(v, 0.1)])
		"fahrt":
			var rest_ := delta
			while rest_ > 0.0:   # auch bei wenigen Bildern dieselbe Fahrt
				for e in schritt(minf(rest_, 0.02), summe(lenker)):
					if e == "kipp":
						gekippt += 1
					knall_fx.rpc(e)
				rest_ -= 0.02
			send_t -= delta
			if send_t <= 0.0:
				send_t = 0.066
				bob_fx.rpc(PackedFloat32Array([s, v, w, vw, kipp, getroffen]))
			if s >= BOB.lang() - 0.3 or uhr > 120.0:
				var zeit := snappedf(uhr, 0.1)
				var r: Array = weiss("bob", [])
				var rekord: bool = r.size() != 2 or zeit < float(r[0])
				if rekord:
					merken("bob", [zeit, namen(spieler)])
				for p in spieler:
					lohn(p, "bob", 3.0 + (1.5 if rekord else 0.0), "Unten angekommen. Ungefähr in einem Stück.")
				setze("ende", spieler, [zeit, rekord, gekippt])
		"ende":
			if uhr > 8.0:
				setze("", [], [])


@rpc("any_peer", "call_local", "unreliable_ordered")
func req_lenk(l: float) -> void:
	var p: int = main._sender()
	if multiplayer.is_server() and p in spieler and is_finite(l):
		lenker[p] = clampf(l, -1.0, 1.0)


@rpc("any_peer", "call_local", "reliable")
func req_schieb() -> void:
	var p: int = main._sender()
	if multiplayer.is_server() and phase == "schieb" and p in spieler:
		druecker[p] = mini(int(druecker.get(p, 0)) + 1, 20)


func gegangen(p: int) -> void:
	lenker.erase(p)


@rpc("authority", "call_remote", "unreliable_ordered")
func bob_fx(a: PackedFloat32Array) -> void:
	if a.size() != 6 or not Array(a).all(func(x): return is_finite(x)):
		return
	v = a[1] + clampf((a[0] - s) * 2.0, -6.0, 6.0) if absf(a[0] - s) < 15.0 else a[1]
	if absf(a[0] - s) >= 15.0:
		s = a[0]
	vw = a[3] + (a[2] - w) * 5.0
	kipp = a[4]
	getroffen = int(a[5])


@rpc("authority", "call_local", "reliable")
func knall_fx(was: String) -> void:
	if headless or node == null:
		return
	var o := bob.global_position
	if was == "kipp":
		main.play_sfx("hk_rumms", o, 2.0)
		main.play_sfx("quiek", o, 0.0, 0.8)
		main.chips(o, Color(0.9, 0.96, 1.0), 40)
		main.float_text(o + Vector3(0, 2.6, 0), tr(["KOPFÜBER!", "Oben ist unten!", "Der Helm war teuer!"].pick_random()), Color(1, 0.6, 0.45), 80)
		if bin_dabei():
			main.local_player.shake(0.6)
	else:
		main.play_sfx("schnee", o, 5.0, 0.8)
		main.play_sfx("plumps", o, 0.0, 1.4)
		main.chips(o + Vector3(0, 0.8, 0), Color(1, 1, 1), 40)
		main.float_text(o + Vector3(0, 2.4, 0), tr(["Tschuldigung!", "Der war aus Schnee!", "Ich glaube, das war Onkel Frost."].pick_random()), Color(0.85, 0.96, 1.0), 52)


# ---------------------------------------------------------------- Alle

func neu(war: String) -> void:
	_schild()
	if phase == "schieb":
		s = 2.0
		v = 0.0
		w = 0.0
		vw = 0.0
		kipp = 0.0
		getroffen = 0
		mein = 0.0
		mein_alt = 9.0
		ruf_t = 3.0
		kam_da = false
		if node and not headless:
			for m in maenner:
				m.visible = true
		if bin_dabei():
			fk.feld.nimm(self, true)
			main.notify_local("Anschieben! Drück so schnell du kannst!")
	elif phase == "fahrt":
		v = float(d[0])
		ton_bei("huiii", 0.0)
	elif phase == "ende" and node and not headless:
		main.play_sfx("bumm", welt_tal(_haufen_ort()), 4.0, 0.7)
		main.play_sfx("schnee", welt_tal(_haufen_ort()), 6.0, 0.6)
		for i in 5:
			main.chips(welt_tal(_haufen_ort()) + Vector3(randf_range(-2, 2), 1.5, randf_range(-1, 1)), Color(1, 1, 1), 40)
		if bin_dabei():
			main.local_player.shake(0.7)
	if phase == "" and war != "":
		for p in main.players_node.get_children():
			if p.model.rotation.x != 0.0:
				p.model.rotation.x = 0.0
		if war != "warte" and is_instance_valid(main.local_player) and fk.wintertal.innen(main.local_player.global_position) and main.local_player.global_position.y > 3.0:
			main.local_player.global_position = welt(Vector3(0, 0.2, -4))


func welt_tal(p: Vector3) -> Vector3:
	return talort().mitte() + p


func ton_bei(nm: String, laut: float) -> void:
	if not headless and bob and is_instance_valid(bob) and node:
		main.play_sfx(nm, bob.global_position, laut)


func raus() -> void:
	if bin_dabei() and phase in ["schieb", "fahrt"]:
		main.local_player.global_position = welt(Vector3(0, 0.2, -4))
	super()


## Gast: zwischen zwei Meldungen vom Host fährt der Bob weiter
func vorher_sagen(delta: float) -> void:
	s = minf(s + v * delta, BOB.lang())
	w = clampf(w + vw * delta, -KIPP, KIPP)
	kipp = maxf(0.0, kipp - delta)


func bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var faehrt := phase in ["schieb", "fahrt"]
	bob.visible = faehrt
	zeig_bob.visible = not faehrt
	zeig_bob.rotation.y += delta * 0.15
	if faehrt:
		if phase == "fahrt":
			if not multiplayer.is_server():
				vorher_sagen(delta)
			_steuern()
		_bob_bild(delta, t)
	elif phase == "ende":
		_stecken(t)
	if fk.feld.wer == self and fk.feld.kam:
		_kamera(delta)
	tafel(bin_dabei() and phase != "", 620.0, 112.0)


func _steuern() -> void:
	if not bin_dabei() or fk.feld.wer != self:
		return
	mein = Input.get_axis("move_left", "move_right") if main.overlay_kind == "" else 0.0
	if absf(mein - mein_alt) > 0.04:
		mein_alt = mein
		req_lenk.rpc_id(1, mein)


func _bob_bild(delta: float, t: float) -> void:
	var l: Transform3D = BOB.lage(s, w)
	var ueber := smoothstep(0.0, 0.25, kipp) * PI   # kopfüber: um die eigene Achse gedreht
	bob.transform = l * Transform3D(Basis(Vector3.BACK, ueber), Vector3(0, 1.35 if ueber > 1.5 else 0.05 + 0.03 * sin(t * 40.0) * minf(v / 10.0, 1.0), 0))
	for i in maenner.size():
		if getroffen >> i & 1 == 1:
			maenner[i].visible = false
	var wo_ := s / BOB.lang()
	var mit: bool = wo_ > PAUL[0] and wo_ < PAUL[1]
	if mit != paul.visible:
		paul.visible = mit
		rede(paul, 1.3, "Nur bis zur nächsten Haltestelle, bitte!" if mit else "", 4.0)
		ton_bei("quiek" if mit else "pop", 0.0)
		if not mit:
			main.float_text(bob.global_position + Vector3(0, 2.4, 0), tr("Paul: Hier muss ich raus! Fahrt ihr öfter?"), Color(0.8, 0.95, 1.0), 46)
	if mit:
		paul.bewegen(delta, 0.0, "freude")
	if phase == "fahrt" and fmod(t, 0.07) < delta and v > 6.0:
		main.chips(bob.global_transform * Vector3(0, 0.1, 2.0), Color(0.93, 0.98, 1.0), 4)
	if phase == "fahrt" and fmod(t, 0.42) < delta:
		main.play_sfx("st_wusch", bob.global_position, -10.0 + minf(v * 0.4, 8.0), 0.7 + v * 0.03)
	ruf_t -= delta
	if ruf_t < 0.0 and phase == "fahrt":
		ruf_t = randf_range(4.0, 6.5)
		main.float_text(bob.global_position + Vector3(0, 2.5, 0), tr(RUFE.pick_random()), Color(1, 0.93, 0.7), 50)
	var lehn := lerpf(0.0, 0.45, absf(summe(lenker))) if multiplayer.is_server() else 0.3
	for i in spieler.size():
		var p = main._player(spieler[i])
		if p == null:
			continue
		if phase == "schieb":   # alle rennen nebenher und schieben
			var seite := 1.0 if i % 2 else -1.0
			p.global_position = bob.global_transform * Vector3(1.15 * seite, 0.15, 0.4 + 1.1 * int(i / 2.0))
			p.model.rotation = bob.global_rotation + Vector3(-0.45, 0, 0)
			p.leg_l.rotation.x = 0.9 * sin(t * 22.0 + i)
			p.leg_r.rotation.x = -p.leg_l.rotation.x
			p.arm_l.rotation = Vector3(1.5, 0, 0)
			p.arm_r.rotation = Vector3(1.5, 0, 0)
		else:
			p.global_position = bob.global_transform * Vector3(0, 0.22, -1.2 + 0.88 * i)
			var eigen: float = lenker.get(spieler[i], 0.0) if multiplayer.is_server() else (mein if p == main.local_player else signf(-w) * 0.6)
			p.model.global_basis = (bob.global_basis * Basis(Vector3.BACK, -eigen * maxf(lehn, 0.3))).orthonormalized().scaled(p.model.scale)
			p.leg_l.rotation.x = 1.45
			p.leg_r.rotation.x = 1.45
			var arm := Vector3(2.8 + 0.25 * sin(t * 24.0 + i), 0, 0) if kipp > 0.0 or v > 17.0 else Vector3(1.0, 0, 0)
			p.arm_l.rotation = arm
			p.arm_r.rotation = arm
		if p == main.local_player:
			p.velocity = Vector3.ZERO
			p.yaw = bob.global_rotation.y


## Alle stecken kopfüber im Schnee und strampeln, dann stehen sie daneben
func _stecken(t: float) -> void:
	for i in spieler.size():
		var p = main._player(spieler[i])
		if p == null:
			continue
		var o: Vector3 = welt_tal(_haufen_ort()) + Vector3(-1.5 + 1.0 * i, 0, 0.7 * (i % 2) - 0.2)
		if uhr < 4.2:
			p.global_position = o + Vector3(0, 3.1 + 0.05 * sin(t * 9.0 + i), 0)
			p.model.rotation = Vector3(PI, 0, 0.12 * sin(t * 8.0 + i))
			p.leg_l.rotation.x = 0.9 * sin(t * 15.0 + i)
			p.leg_r.rotation.x = 0.9 * sin(t * 15.0 + i + 2.2)
			if p == main.local_player:
				p.velocity = Vector3.ZERO
		elif not p.has_meta("bob_raus") and p == main.local_player:
			p.set_meta("bob_raus", true)
			p.model.rotation = Vector3.ZERO
			p.global_position = welt_tal(_haufen_ort()) + Vector3(-3.4, 0.2, -1.2 + 0.9 * i)
			p.velocity = Vector3.ZERO
			main.play_sfx("plumps", p.global_position, 0.0, 1.2)
			fk.feld.lass(self)
	if uhr < 1.0 and main.local_player.has_meta("bob_raus"):
		main.local_player.remove_meta("bob_raus")


func _kamera(delta: float) -> void:
	var k: Camera3D = fk.feld.kam
	var ziel: Transform3D
	if phase == "ende":
		var o := welt_tal(_haufen_ort()) + Vector3(0, 2.2, 0)
		ziel = Transform3D(Basis(), o + Vector3(-5.2 + uhr * 0.3, 1.2, -6.4)).looking_at(o, Vector3.UP)
	else:
		var l: Transform3D = BOB.lage(s, w * 0.55)
		var vor: Vector3 = BOB.BAHN.richtung_auf(BOB.linie, minf(s + 5.0, BOB.lang()))
		var flach := Vector3(vor.x, 0, vor.z).normalized()
		var o := welt_tal(l.origin)
		if phase == "schieb":
			flach = flach.rotated(Vector3.UP, maxf(0.0, SCHIEB_S - 0.8 - uhr) * 0.8)
		ziel = Transform3D(Basis(), o - flach * (5.6 + v * 0.06) + Vector3(0, 2.9, 0)).looking_at(o + flach * 5.5 + Vector3(0, 0.4 - 5.5 * BOB.steil(s), 0), Vector3.UP.rotated(flach, w * 0.25))
	k.global_transform = ziel if not kam_da or phase == "ende" and uhr < 0.1 else k.global_transform.interpolate_with(ziel, 1.0 - exp(-delta * 9.0))
	kam_da = true
	k.fov = lerpf(k.fov, 62.0 + clampf(v - 9.0, 0.0, 16.0) * 1.4, minf(delta * 4.0, 1.0))


func schieben() -> void:
	if phase == "schieb":
		req_schieb.rpc_id(1)
		main.play_sfx("step_schnee", null, -8.0, randf_range(0.9, 1.4))


func knopf(c: int, an: bool) -> bool:
	if c in [KEY_E, KEY_SPACE]:
		if an:
			schieben()
		return true
	return false


func finger(t: Control) -> Array:
	if phase == "schieb":
		return [t._k("schieb", "ru", Vector2(-160, -150), 122, "Schieben!", "", {"tu": schieben, "hell": true})]
	if phase != "fahrt":
		return []
	var gr := Vector2(minf(280.0, t.size.x * 0.22), 180)
	return [t._k("lenk_l", "lu", Vector2(gr.x * 0.5 + 18, -gr.y * 0.5 - 18), 100, "Links", "", {"act": "move_left", "kachel": gr}),
		t._k("lenk_r", "ru", Vector2(-gr.x * 0.5 - 18, -gr.y * 0.5 - 18), 100, "Rechts", "", {"act": "move_right", "kachel": gr})]


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	match phase:
		"warte":
			schrift(c, tr("Bob: %d von 4 dabei") % spieler.size(), Vector2(0, 50), 28, gold, g.x, mitte)
			schrift(c, tr("Der Stamm hat innen Platz und außen Eis."), Vector2(0, 88), 21, creme, g.x, mitte)
		"schieb":
			schrift(c, tr("ANSCHIEBEN!"), Vector2(0, 52), 36, gold, g.x, mitte)
			schrift(c, tr("Ganz schnell drücken! Noch %.1f") % maxf(0.0, SCHIEB_S - uhr), Vector2(0, 90), 21, creme, g.x, mitte)
		"fahrt":
			schrift(c, "%.1f s" % uhr, Vector2(24, 48), 30, gold)
			schrift(c, "%d km/h" % int(v * 5.4), Vector2(0, 48), 30, creme, g.x - 24, HORIZONTAL_ALIGNMENT_RIGHT)
			var x0 := g.x * 0.5
			c.draw_line(Vector2(x0 - 150, 78), Vector2(x0 + 150, 78), Color(0.9, 0.95, 1.0, 0.6), 6.0)
			for x in [-1.0, 1.0]:
				c.draw_line(Vector2(x0 + 150 * x, 64), Vector2(x0 + 150 * x, 92), Color(1, 0.4, 0.3), 6.0)
			c.draw_circle(Vector2(x0 + 150.0 * w / KIPP, 78), 13.0, Color(1, 0.4, 0.3) if absf(w) > 0.8 else gold)
			schrift(c, tr("KOPFÜBER!") if kipp > 0.0 else (tr("Lehn dich nach links!") if w > 0.55 else (tr("Lehn dich nach rechts!") if w < -0.55 else "")), Vector2(0, 106), 19, creme, g.x, mitte)
		"ende":
			schrift(c, tr("%.1f Sekunden") % float(d[0]) + ("  " + tr("REKORD!") if d[1] else ""), Vector2(0, 52), 32, gold, g.x, mitte)
			schrift(c, tr("Ohne Umkippen! Wer seid ihr?!") if int(d[2]) == 0 else tr("%d mal kopfüber. Stilpunkte gibt es keine.") % int(d[2]), Vector2(0, 90), 21, creme, g.x, mitte)


func target(_p: Vector3) -> Array:
	return ["bob"] if node and phase in ["", "warte"] and not bin_dabei() and (fk.schaut(welt(Vector3(0, 0.9, 0.4)), 5.5, 0.6) or fk.schaut(welt(Vector3(-3.6, 1.5, -0.6)), 4.5, 0.7)) else []


func prompt(_t: Array) -> String:
	return "[E] Bob fahren" if phase == "" else "[E] Mit in den Bob steigen"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


## Lenkt wie jemand, der hinschaut
func guter_lenker() -> float:
	return clampf(-w * 2.2 - vw * 0.9 - BOB.kurve(minf(s + v * 0.35, BOB.lang())) * v * v * 0.05, -1.0, 1.0)


func selbsttest() -> Array:
	var f := []
	var alt := [s, v, w, vw, kipp, getroffen]
	var erg := []
	for gut in [false, true]:
		s = 2.0
		v = 9.0
		w = 0.0
		vw = 0.0
		kipp = 0.0
		getroffen = 0
		var t := 0.0
		var um := 0
		var schnell := 0.0
		while s < BOB.lang() - 0.3 and t < 120.0:
			um += schritt(0.02, guter_lenker() if gut else 0.0).count("kipp")
			t += 0.02
			schnell = maxf(schnell, v)
		erg.append([snappedf(t, 0.1), um, snappedf(schnell, 0.1)])
	if erg[0][1] < 2 or erg[1][1] > 0 or erg[1][0] > 50.0 or erg[1][0] < 18.0 or erg[1][0] >= erg[0][0]:
		f.append("bobfahrt: Fahrt passt nicht %s" % [erg])
	if absf(summe({1: 1.0, 2: -1.0})) > 0.01 or summe({1: 1.0, 2: 1.0, 3: 0.0}) < 0.6:
		f.append("bobfahrt: die Mehrheit lenkt nicht")
	print("BOBFAHRT %.0f m, ohne Lenken %s, gut gelenkt %s [Sekunden, umgekippt, m/s]" % [BOB.lang(), erg[0], erg[1]])
	s = alt[0]
	v = alt[1]
	w = alt[2]
	vw = alt[3]
	kipp = alt[4]
	getroffen = alt[5]
	return f


func posen() -> void:
	bild_pose("bob_start", Vector3(-1.5, 0, -7.0), Vector3(-0.8, 0, 0), 0.02)
	var fahr := func(wo_: float, wi: float, ki: float):
		main.ui_root.visible = true
		stand("schieb", [1], [], 0.0)
		stand("fahrt", [1], [18.0], 9.3)
		s = wo_ * BOB.lang() - 18.0
		v = 18.0
		w = wi
		lenker = {1: -0.6}
		await get_tree().create_timer(0.5).timeout
		w = wi
		kipp = ki
		await get_tree().create_timer(0.35).timeout
	bild_pose("bob_fahrt", Vector3(0, 0, -7.0), Vector3.ZERO, 0.0, fahr.bind(0.42, 0.6, 0.0), 0.05)
	bild_pose("bob_kopf", Vector3(0, 0, -7.0), Vector3.ZERO, 0.0, fahr.bind(0.62, -1.0, 1.6), 0.05)
	bild_pose("bob_ziel", Vector3(0, 0, -7.0), Vector3.ZERO, 0.0, func():
		main.ui_root.visible = true
		stand("schieb", [1], [], 0.0)
		stand("ende", [1], [31.4, true, 2], 0.0), 1.6)
