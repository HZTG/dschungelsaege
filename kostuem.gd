extends "res://talspiel.gd"
## Runde 215 (Idee 44): Kuh Knut, das Riesen-Kostüm für zwei. Einer steckt vorne drin, einer hinten. Beide drücken links, rechts, links, rechts, und zwar
## zusammen, dann läuft Knut. Wer aus dem Tritt kommt, lässt ihn stolpern, und beim dritten Mal liegt er auf dem Rücken. Der Weg führt an fünf Blumen vorbei bis zu
## Affe Mango, der Knut melken will. Allein steckt Affe Bobo hinten drin.
## Der Host zählt die Tritte, alle zeigen Knut nach schritt(). Stand: prog.kuller.kuh = [Sekunden, Namen, längste Reihe]

const WEG := [Vector2(-9, 27), Vector2(1, 24), Vector2(11, 20), Vector2(14, 8), Vector2(8, -2), Vector2(2, 6), Vector2(4, 17), Vector2(-7, 23)]   # im Tal
const BLUMEN := [0.14, 0.31, 0.48, 0.65, 0.82]
const ZUSAMMEN_S := 0.5
const LANG := 2.6              # von vorn bis hinten

var fuss := 0                  # der nächste gemeinsame Tritt: 0 links, 1 rechts
var s_ := 0.0                  # Meter
var s_bild := 0.0
var reihe := 0
var best := 0
var stolper := 0
var gedrueckt := {}            # Host: Spieler -> Zeit
var pause := 0.0
var affe_t := -1.0
var liegt := 0.0               # Bild
var wackel := 0.0
var schritt_t := 0.0
var mein_tritt := -1.0
var kuh: Node3D
var teile := {}
var bobo := {}
var mango := {}
var truhe: Node3D
var strecke := PackedVector2Array()
var tafel_l: Label3D
var vorher: Array = []


func _init() -> void:
	ort = Vector3(-14, 0, 31)
	ort_ry = -2.2
	weit = 8.0
	platz = 2
	titel = "Kuh Knut, das Kostüm für zwei"
	process_priority = 6
	var c := Curve2D.new()
	for i in WEG.size():
		var t: Vector2 = (WEG[mini(i + 1, WEG.size() - 1)] - WEG[maxi(i - 1, 0)]) / 6.0
		c.add_point(WEG[i], -t, t)
	for k in int(c.get_baked_length()) + 1:
		strecke.append(c.sample_baked(k))


func lang() -> float:
	return strecke.size() - 1.0


## im Tal, vorne = -Z
func lage(s: float) -> Transform3D:
	var i := clampi(int(s), 0, strecke.size() - 2)
	var p := strecke[i].lerp(strecke[i + 1], clampf(s - i, -9.0, 1.0))
	var r := strecke[mini(i + 3, strecke.size() - 1)] - strecke[maxi(i - 1, 0)]
	return Transform3D(Basis.looking_at(Vector3(r.x, 0, r.y), Vector3.UP), Vector3(p.x, 0, p.y))


func aufbau() -> void:
	vorher = []
	truhe = modell("KoTruhe")
	fk.kollision(node, [[Vector3(2.2, 1.2, 1.4), Vector3(0, 0.6, 0)]])
	var t := modell("PoSchild", Vector3(3.0, 0, 0.6), node, 1.0, 0.25)
	tafel_l = fk.schild(t, "", Vector3(0, 1.5, -0.08), 34, Color(0.24, 0.13, 0.05))
	tafel_l.width = 520.0
	tafel_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fk.kollision(node, [[Vector3(2.6, 2.2, 0.4), Vector3(3.0, 1.1, 0.6)]])
	_tafel()
	var tal: Node3D = node.get_parent()
	kuh = Node3D.new()
	kuh.visible = false
	tal.add_child(kuh)
	teile = {}
	for n in ["KoVorn", "KoMitte", "KoHinten"]:
		teile[n] = modell(n, Vector3.ZERO, kuh)
	teile.kopf = gelenk(Vector3(0, 2.95, -1.05), kuh)
	modell("KoKopf", Vector3.ZERO, teile.kopf)
	teile.schwanz = gelenk(Vector3(0, 2.1, 0), kuh)
	modell("KoSchwanz", Vector3.ZERO, teile.schwanz)
	for b in BLUMEN:
		var l := lage(b * lang())
		for k in 3:
			var p: Vector3 = l * Vector3(-2.4 + 0.45 * k, 0, 0.35 * sin(k * 2.0))
			fk.kiste(tal, Vector3(0.07, 0.8, 0.07), p + Vector3(0, 0.4, 0), Color(0.36, 0.6, 0.25))
			fk.kiste(tal, Vector3(0.4, 0.12, 0.4), p + Vector3(0, 0.82, 0), [Color(1, 0.75, 0.2), Color(0.95, 0.45, 0.6), Color(0.95, 0.95, 0.9)][k])
	if headless:
		return
	bobo = FIG.bauen(main, tal, "affe", Vector3.ZERO, 0.0)
	bobo.n.visible = false
	mango = FIG.bauen(main, tal, "affe", lage(lang()) * Vector3(-0.6, 0, -2.2), 0.0)
	mango.n.rotation.y = main._yaw_to(mango.n.position, lage(lang()).origin)
	modell("MaEimer", lage(lang()) * Vector3(0.4, 0, -2.0), tal)


func _tafel() -> void:
	var r: Array = weiss("kuh", [])
	if tafel_l:
		tafel_l.text = tr("KUH KNUT\nBestzeit: %s s\n%s") % [str(snappedf(float(r[0]), 0.1)), str(r[1])] if r.size() == 3 else tr("KUH KNUT\nEin Kostüm für zwei.\nImmer im gleichen Schritt!")


# ---------------------------------------------------------------- Host

func hinten() -> int:
	return spieler[1] if spieler.size() > 1 else -1


func los() -> void:
	fuss = 0
	reihe = 0
	best = 0
	stolper = 0
	gedrueckt = {}
	affe_t = -1.0
	pause = 3.5
	setze("lauf", spieler, [spieler.size()])
	schritt.rpc(0.0, 0, 0, 0)


func gegangen(_s: int) -> void:
	gedrueckt = {}   # dann springt Bobo ein


func host(delta: float) -> void:
	if phase == "ende":
		if uhr > 9.0:
			setze("", [], [])
		return
	if phase != "lauf":
		return
	pause -= delta
	if affe_t > 0.0:
		affe_t -= delta
		if affe_t <= 0.0:
			_tritt(-1, fuss if randf() > 0.04 else 1 - fuss)
	if gedrueckt.size() == 1 and uhr - float(gedrueckt.values()[0]) > ZUSAMMEN_S:
		_stolpern()


@rpc("any_peer", "call_local", "reliable")
func req_tritt(f: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "lauf" and s in spieler and f in [0, 1]:
		_tritt(s, f)


func _tritt(s: int, f: int) -> void:
	if pause > 0.0 or gedrueckt.has(s):
		return
	if f != fuss:
		_stolpern()
		return
	gedrueckt[s] = uhr
	if gedrueckt.size() < 2:
		tritt_fx.rpc(s)
		if spieler.size() == 1 and s > 0:
			affe_t = randf_range(0.05, 0.2)
		return
	gedrueckt = {}
	affe_t = -1.0
	fuss = 1 - fuss
	reihe += 1
	best = maxi(best, reihe)
	stolper = 0
	var neu_s := minf(s_ + 0.8 + 0.05 * mini(reihe, 16), lang())
	schritt.rpc(neu_s, fuss, reihe, 0)
	if neu_s >= lang():
		_ziel()


func _stolpern() -> void:
	gedrueckt = {}
	affe_t = -1.0
	reihe = 0
	stolper += 1
	pause = 0.7 if stolper < 3 else 2.4
	schritt.rpc(s_, fuss, 0, stolper)
	if stolper >= 3:
		stolper = 0


func _ziel() -> void:
	var zeit := uhr - 3.5
	var wer := namen(spieler) + (" + Bobo" if spieler.size() == 1 else "")
	var r: Array = weiss("kuh", [])
	var neu_r: bool = r.size() != 3 or zeit < float(r[0])
	if neu_r:
		merken("kuh", [snappedf(zeit, 0.1), wer, maxi(best, int(r[2]) if r.size() == 3 else 0)])
	for s in spieler:
		lohn(s, "kostuem", 3.0 if spieler.size() > 1 else 2.0, "Knut ist am Ziel! So läuft eine Kuh mit vier Schuhen.")
	setze("ende", spieler, [zeit, best, neu_r])


@rpc("authority", "call_local", "reliable")
func tritt_fx(s: int) -> void:
	if s == ich_id():
		mein_tritt = uhr
	ton("holzblock", Vector3.ZERO, -8.0, 0.9 if s == spieler[0] else 1.2)


## s = so weit, st = 0 guter Schritt, 1 bis 2 gestolpert, 3 = umgefallen
@rpc("authority", "call_local", "reliable")
func schritt(s: float, f: int, r: int, st: int) -> void:
	s_ = s
	fuss = f
	reihe = r
	mein_tritt = -1.0
	schritt_t = uhr
	if kuh == null or node == null or headless:
		return
	var o: Vector3 = kuh.global_position + Vector3(0, 3.6, 0)
	if st == 0:
		if s > 0.0:
			main.play_sfx("klopf", o, -6.0, 0.8 + 0.2 * f)
			if r > 0 and r % 10 == 0:
				main.play_sfx("glocke", o, -4.0, 1.2)
				main.float_text(o, tr("%d Schritte im Takt!") % r, Color(1, 0.86, 0.35), 70)
	elif st < 3:
		wackel = 1.0
		main.play_sfx("ei_wehwah", o, -4.0, 0.7)
		main.float_text(o, tr(["Links war das andere!", "Autsch, mein Fuß!", "Wer ist hier vorne?", "Nicht so schnell!"].pick_random()), Color(1, 0.7, 0.5), 60)
	else:
		liegt = 2.2
		main.play_sfx("bumm", o, -2.0)
		main.float_text(o, tr("MUUUH!"), Color(1, 0.7, 0.5), 90)
		main.chips(kuh.global_position, Color(0.8, 0.65, 0.42), 16)


# ---------------------------------------------------------------- Alle

func fuer_neue(id: int) -> void:
	super(id)
	if phase == "lauf":
		schritt.rpc_id(id, s_, fuss, reihe, 0)


func neu(war: String) -> void:
	if phase == "lauf" and war != "lauf":
		s_ = 0.0
		s_bild = 0.0
		liegt = 0.0
		if node and bin_dabei():
			fk.feld.nimm(self, true)
			main.play_sfx("tapir", null, -4.0, 0.7)
	if phase == "ende" and node and not headless:
		fk.feld.lass(self)
		main.confetti_at(kuh.global_position + Vector3(0, 2.5, 0))
		main.play_sfx("fanfare", kuh.global_position, -4.0)
		sagt(mango, 1.7, tr("Moment mal ... diese Kuh trägt Schuhe!"), 5.0)
	if phase == "":
		_tafel()
	if node and kuh and not phase in ["lauf", "ende"]:
		_ausziehen()


func _ausziehen() -> void:
	kuh.visible = false
	if not bobo.is_empty():
		bobo.n.visible = false
	for s in vorher:
		var p = main._player(s)
		if p:
			p.model.position.y = 0.0
	vorher = []


func treten(f: int) -> void:
	if phase == "lauf":
		req_tritt.rpc_id(1, f)


func knopf(c: int, an: bool) -> bool:
	if c in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
		if an:
			treten(0 if c in [KEY_A, KEY_LEFT] else 1)
		return true
	return false


func finger(t: Control) -> Array:
	if phase != "lauf":
		return []
	var gr := Vector2(minf(360.0, t.size.x * 0.27), 250)
	return [t._k("links", "lu", Vector2(gr.x * 0.5 + 18, -gr.y * 0.5 - 18), 100, "LINKS", "", {"tu": treten.bind(0), "kachel": gr, "hell": fuss == 0}),
		t._k("rechts", "ru", Vector2(-gr.x * 0.5 - 18, -gr.y * 0.5 - 18), 100, "RECHTS", "", {"tu": treten.bind(1), "kachel": gr, "hell": fuss == 1})]


func bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	truhe.rotation.z = 0.02 * sin(t * 3.0)
	mango.arm_r.rotation.x = 2.5 + 0.4 * sin(t * 7.0) if phase == "ende" else 0.3
	mango.k.position.y = 0.05 * absf(sin(t * 5.0)) if phase == "lauf" else 0.0
	tafel(bin_dabei() and phase != "", 640.0, 62.0 if phase == "warte" else 132.0)
	if not phase in ["lauf", "ende"] or spieler.is_empty():
		return
	var fertig := phase == "ende"
	kuh.visible = not fertig or uhr < 1.6
	s_bild = lerpf(s_bild, s_, minf(delta * 7.0, 1.0))
	wackel = move_toward(wackel, 0.0, delta * 1.6)
	liegt = maxf(liegt - delta, 0.0)
	var v := lage(s_bild + 0.0)
	var h := lage(s_bild - LANG) if s_bild > LANG else Transform3D(v.basis, v.origin + v.basis.z * LANG)
	var auf := absf(sin(clampf((uhr - schritt_t) / 0.35, 0.0, 1.0) * PI))
	var um := smoothstep(0.0, 0.35, liegt) * smoothstep(0.0, 0.25, 2.2 - liegt)
	kuh.transform = Transform3D(v.basis, v.origin)
	kuh.scale = Vector3.ONE * (1.0 if not fertig else maxf(0.02, 1.0 - uhr / 1.6))
	kuh.rotation.z = 2.8 * um + 0.16 * wackel * sin(t * 17.0)
	kuh.position.y = 1.2 * um + 0.09 * auf
	var weit_ := (v.origin - h.origin).length()
	var hr := kuh.transform.affine_inverse() * Transform3D(h.basis, h.origin + Vector3(0, kuh.position.y, 0))
	teile.KoVorn.position = Vector3(0, 0, 0)
	teile.KoHinten.position = Vector3(0, 0.05 * sin(t * 9.0) * auf, weit_) if um > 0.01 or fertig else hr.origin
	teile.KoHinten.rotation = Vector3.ZERO if um > 0.01 or fertig else Vector3(0, hr.basis.get_euler().y, 0)
	var a := Vector3(0, 0, 0.6)
	var b: Vector3 = teile.KoHinten.position + Vector3(0, 0, -0.6)
	teile.KoMitte.position = b
	teile.KoMitte.basis = Basis.looking_at((a - b).normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, a.distance_to(b)))
	teile.schwanz.position = teile.KoHinten.position + Vector3(0, 2.1, 0.7)
	teile.schwanz.rotation = Vector3(-0.5 + 0.2 * sin(t * 5.0), 0.7 * sin(t * 3.3), 0)
	teile.kopf.rotation = Vector3(0.12 * sin(t * 2.4) + 0.3 * wackel, 0.25 * sin(t * 0.9), 0.1 * sin(t * 3.1))
	# die Leute stecken darin, unten schauen nur ihre Beine heraus
	var im := [[spieler[0], v], [hinten(), h]]
	vorher = spieler.duplicate()
	for i in 2:
		var x: Transform3D = im[i][1]
		var bein := 0.75 * auf * (1.0 if fuss == 0 else -1.0)
		var raus_ := Vector3(1.6 * smoothstep(0.0, 1.0, uhr) if fertig else 0.0, 0.0, 0.0)
		if im[i][0] < 0:
			bobo.n.visible = true
			bobo.n.transform = Transform3D(x.basis * Basis(Vector3.UP, PI), x * raus_ + Vector3(0, 0.55 if not fertig else 0.0, 0) + Vector3(0, 1.3 * um, 0))
			bobo.bein_l.rotation.x = bein
			bobo.bein_r.rotation.x = -bein
			continue
		var p = main._player(im[i][0])
		if p == null:
			continue
		if p == main.local_player and (not fertig or uhr < 1.0):
			p.global_position = fk.kullertal.M + x * raus_ + Vector3(0, 0.1, 0)
			p.velocity = Vector3.ZERO
			p.yaw = x.basis.get_euler().y
		p.model.position.y = 1.0 * um
		if not fertig:
			p.leg_l.rotation.x = bein if um < 0.1 else sin(t * 20.0)
			p.leg_r.rotation.x = -bein if um < 0.1 else -sin(t * 20.0)
	if fk.feld.wer == self and fk.feld.kam:
		var k: Camera3D = fk.feld.kam
		var m: Vector3 = fk.kullertal.M + v.origin + v.basis.z * 1.0
		var von := m + v.basis * Vector3(5.6, 2.5, -4.4)
		k.fov = 55.0
		k.global_transform = k.global_transform.interpolate_with(Transform3D(Basis(), von).looking_at(m + Vector3(0, 1.3 if main.mobile else 1.0, 0), Vector3.UP), minf(delta * 3.0, 1.0))


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var m := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	match phase:
		"warte":
			schrift(c, tr("Kopf oder Po? Es fehlt noch jemand ...") if spieler.size() < 2 else tr("Reingeschlüpft!"), Vector2(0, 42), 25, gold, g.x, m)
		"lauf":
			if uhr < 3.5:
				schrift(c, tr("Du bist vorne und hast die Hörner!") if ich_id() == spieler[0] else tr("Du bist hinten. Tut uns leid."), Vector2(0, 48), 26, gold, g.x, m)
				schrift(c, tr("Drückt beide gleichzeitig: links, rechts, links ..."), Vector2(0, 92), 21, creme, g.x, m)
				return
			var an := mein_tritt > 0.0
			for f in 2:
				var r := Rect2(g.x * 0.5 - 214 + f * 218, 14, 210, 62)
				var hell_ := f == fuss
				c.draw_rect(r, (Color(0.45, 0.8, 0.3) if an else gold) if hell_ else Color(0, 0, 0, 0.35))
				c.draw_string(main.font_bold, r.position + Vector2(0, 42), (tr("LINKS") if f == 0 else tr("RECHTS")) + ("" if main.mobile else "  [%s]" % ("A" if f == 0 else "D")), m, r.size.x, 27, Color(0.18, 0.1, 0.04) if hell_ else Color(1, 1, 1, 0.4))
			schrift(c, tr("%d im Takt") % reihe + "      %.0f s" % (uhr - 3.5), Vector2(0, 112), 22, creme, g.x, m)
		"ende":
			schrift(c, tr("Knut ist da! %.1f Sekunden") % float(d[0]), Vector2(0, 50), 29, gold, g.x, m)
			schrift(c, tr("Neue Bestzeit!") if d[2] else tr("Längste Reihe im Takt: %d") % int(d[1]), Vector2(0, 94), 22, creme, g.x, m)


# ---------------------------------------------------------------- Benutzen und Prüfen

func target(_p: Vector3) -> Array:
	return ["kuh"] if node and phase in ["", "warte"] and not bin_dabei() and spieler.size() < 2 and fk.schaut(node.to_global(Vector3(0, 0.8, 0)), 4.5, 0.7) else []


func prompt(_t: Array) -> String:
	return "[E] In das Kuh-Kostüm schlüpfen" if phase == "" else "[E] Hinten in die Kuh schlüpfen"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	if lang() < 45.0 or Array(strecke).any(func(p): return p.length() > 38.0):
		f.append("kostuem: Weg passt nicht (%.0f m)" % lang())
	# im Takt laufen, dann aus dem Tritt kommen
	var alt := [spieler, phase, s_, uhr]
	spieler = [1, 2]
	s_ = 0.0
	fuss = 0
	reihe = 0
	pause = 0.0
	gedrueckt = {}
	for k in 4:
		_tritt(1, k % 2)
		_tritt(2, k % 2)
	if reihe != 4 or s_ < 3.0:
		f.append("kostuem: vier Schritte zählen nicht %s" % [[reihe, s_]])
	_tritt(1, 1)
	if reihe != 0 or pause <= 0.0:
		f.append("kostuem: falscher Fuß stolpert nicht")
	stolper = 0
	pause = 0.0
	gedrueckt = {}
	spieler = alt[0]
	phase = alt[1]
	s_ = alt[2]
	return f


func posen() -> void:
	bild_pose("knut_truhe", Vector3(1.4, 0, -5.5), Vector3(1.0, 0, 0), 0.0)
	bild_pose("knut_lauf", Vector3(-10, 0, 10), Vector3(0, 0, 0), 0.0, func():
		main.ui_root.visible = true
		stand("lauf", [1], [1], 8.0)
		schritt(24.0, 0, 6, 0)
		s_bild = 23.0, 2.5)
