extends "res://winterspiel.gd"
## Runde 217 (Idee i13): Turbo, der Schlittenhund. Er ist ein Dackel. Er zieht sehr motiviert und sehr langsam, die Beine rasen, der Schlitten kriecht.
## Bis zu vier sitzen drauf. Gegner ist eine Schnecke. Über Turbo baumelt eine Wurst am Stock: genau dann drücken, wenn sie vor seiner Nase hängt,
## dann schnappt er zu und flitzt ein Stück. Der Host rechnet beide Strecken. Stand: prog.winter.dackel = [Sekunden, Namen], prog.winter.schnecke = Niederlagen

const MITTE_ := Vector3(0, 0, -6)   # um den See herum
const RADIUS := 23.6
const VON := 1.13                   # Winkel am Start (rad) und am Ziel
const BIS := -0.80
const TEMPO := 0.8
const FLITZ := 2.7
const SCHNECKE := 1.13
const PENDEL := 2.3                 # so schnell schwingt die Wurst
const TREFFER := 0.34
const LOS := ["Turbo ist bereit! Turbo ist IMMER bereit!", "Festhalten! Gleich wird es gemütlich!", "WUFF! Aus dem Weg, hier kommt ein Profi!"]
const UNTERWEGS := ["Spürt ihr den Fahrtwind? Ich auch nicht!", "Ich gebe hundert Prozent! Mehr Beine habe ich nicht!", "War das eben ein Baum? Der stand gestern schon da!", "Meine Beine sind kurz, aber sehr viele!", "Noch jemand ein Buch dabei?"]
const SCHNECK := ["Blinker rechts, Überholen links. So macht man das.", "Ist euer Hund kaputt?", "Ich mache kurz Mittag und gewinne trotzdem.", "Soll ich euch ziehen?"]

var schlitten: Node3D
var hund := {}
var wurst: Node3D
var schnecke: Node3D
var tafel_: Label3D
var weg_ := [0.0, 0.0]         # Meter: Turbo, Schnecke
var soll_ := [0.0, 0.0]
var flitz := 0.0
var sperre := 0.0              # Host
var send_t := 0.0
var satz_t := 4.0
var kam_da := false


func _init() -> void:
	super()
	ort = _ort(VON)
	weit = 9.0
	titel = "Schlittenfahrt mit Turbo"


static func _ort(w: float) -> Vector3:
	return MITTE_ + Vector3(cos(w), 0, sin(w)) * RADIUS


static func lang() -> float:
	return (VON - BIS) * RADIUS


## Ort und Blickrichtung im Tal nach m Metern. bahn: 0 = Turbo, 1 = Schnecke (weiter außen)
static func lage(m: float, bahn := 0) -> Transform3D:
	var w := VON - m / RADIUS
	var p := MITTE_ + Vector3(cos(w), 0, sin(w)) * (RADIUS + 1.9 * bahn)
	return Transform3D(Basis.looking_at(Vector3(sin(w), 0, -cos(w)), Vector3.UP), p)


## Wo die Wurst gerade hängt, -1 bis 1. Um 0 ist sie vor der Nase
static func pendel(t: float) -> float:
	return sin(t * PENDEL)


func im_tal(x: Transform3D) -> Transform3D:
	return Transform3D(Basis(), talort().mitte()) * x


func aufbau() -> void:
	for m in [0.0, lang()]:
		var b := modell("w_bogen")
		b.global_transform = im_tal(lage(m + 1.4) * Transform3D(Basis(), Vector3(0.9, 0, 0)))
		b.scale = Vector3(1.25, 1.05, 1.0)
		for ry in [0.0, PI]:
			fk.schild(b, tr("LANGSAM-START") if m == 0.0 else tr("ZIEL (IRGENDWANN)"), Vector3(0, 3.0, 0.08 * (1.0 if ry == 0.0 else -1.0)), 56, Color(0.75, 0.2, 0.15), ry)
	if headless:
		return
	schlitten = gelenk()
	modell("w_schlitten", Vector3.ZERO, schlitten)
	modell("w_leine", Vector3(0, 0.4, -2.2), schlitten)
	modell("w_rute", Vector3(0.35, 0.45, -1.2), schlitten)
	wurst = gelenk(Vector3(0.35, 1.75, -4.1), schlitten)
	modell("w_wurst", Vector3.ZERO, wurst, 1.25)
	hund = _dackel(schlitten, Vector3(0, 0, -3.6))
	schnecke = gelenk()
	fk.teil(schnecke, "tiere216", "SchneckeK", Vector3.ZERO, 0.0, 2.2)
	fk.teil(schnecke, "tiere216", "SchneckeAugen", Vector3(0, 0.5, -0.75), 0.0, 2.2)
	fk.teil(schnecke, "tiere216", "SchneckenHaus2", Vector3.ZERO, 0.0, 2.2)
	var t := modell("w_schild", Vector3(-2.8, 0, 1.5), node, 1.0, PI + 0.3)
	tafel_ = fk.schild(t, "", Vector3(0, 1.55, -0.13), 44, Color(0.3, 0.16, 0.06))
	_schild()
	_hin(0.0)


func _dackel(eltern: Node3D, p: Vector3) -> Dictionary:
	var n := gelenk(p, eltern)
	n.scale = Vector3.ONE * 1.7
	var k := gelenk(Vector3.ZERO, n)
	var gl: String = fk.dackel.GLB
	fk.teil(k, gl, "DkKoerper", Vector3.ZERO)
	var ko: MeshInstance3D = fk.teil(k, gl, "DkKopf", Vector3(0, 0.45, -0.36))
	var be := []
	for q in [[-0.09, -0.3], [0.09, -0.3], [-0.09, 0.3], [0.09, 0.3]]:
		be.append(fk.teil(k, gl, "DkBein", Vector3(q[0], 0.22, q[1])))
	return {"n": n, "k": k, "kopf": ko, "beine": be, "schwanz": fk.teil(k, gl, "DkSchwanz", Vector3(0, 0.4, 0.38))}


func _schild() -> void:
	if tafel_:
		var r: Array = weiss("dackel", [])
		tafel_.text = tr("TURBO\nBestzeit %s s\n%s") % ["%.1f" % float(r[0]), str(r[1])] if r.size() == 2 else tr("TURBO\nFährt sofort los.\nKommt später an.")


# ---------------------------------------------------------------- Host

func los() -> void:
	weg_ = [0.0, 0.0]
	flitz = 0.0
	sperre = 0.0
	setze("fahrt", spieler, [])


## Ein Stück weiter. Gibt true zurück, wenn Turbo im Ziel ist
func schritt(delta: float) -> bool:
	flitz = maxf(0.0, flitz - delta)
	sperre = maxf(0.0, sperre - delta)
	weg_[0] = minf(weg_[0] + (FLITZ if flitz > 0.0 else TEMPO) * delta, lang())
	var pause: bool = weg_[1] > lang() * 0.55 and weg_[1] < lang() * 0.55 + 0.03   # Mittag
	weg_[1] = minf(weg_[1] + (0.006 if pause else SCHNECKE) * delta, lang() + 1.5)
	return weg_[0] >= lang()


func host(delta: float) -> void:
	if phase == "fahrt":
		var fertig := schritt(delta)
		send_t -= delta
		if send_t <= 0.0:
			send_t = 0.12
			fahrt_fx.rpc(weg_[0], weg_[1], flitz)
		if fertig:
			var vorn: bool = weg_[1] < lang()
			var r: Array = weiss("dackel", [])
			if r.size() != 2 or uhr < float(r[0]):
				merken("dackel", [snappedf(uhr, 0.1), namen(spieler)])
			if not vorn:
				plus("schnecke")
			for s in spieler:
				lohn(s, "turbo", 4.0 if vorn else 2.0, "Schneller als eine Schnecke! Turbo platzt vor Stolz." if vorn else "Zweiter Platz. Von zwei. Turbo findet das super.")
			setze("ende", spieler, [vorn, snappedf(uhr, 0.1)])
	elif phase == "ende" and uhr > 8.0:
		setze("", [], [])


@rpc("authority", "call_remote", "unreliable")
func fahrt_fx(a: float, b: float, fl: float) -> void:
	weg_ = [a, b]
	flitz = fl


@rpc("any_peer", "call_local", "reliable")
func req_wurst() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "fahrt" or not s in spieler or sperre > 0.0:
		return
	sperre = 1.0
	# die Leitung braucht kurz: ein bisschen Nachsicht für Gäste
	var gut := absf(pendel(uhr)) < TREFFER or s != 1 and absf(pendel(uhr - 0.12)) < TREFFER
	if gut:
		flitz = minf(flitz + 1.7, 3.0)
	schnapp_fx.rpc(gut)


@rpc("authority", "call_local", "reliable")
func schnapp_fx(gut: bool) -> void:
	if headless or node == null:
		return
	var o: Vector3 = hund.n.global_position
	if gut:
		main.play_sfx("wuff", o, 2.0, 1.4)
		main.play_sfx("huiii", o, -6.0, 1.3)
		main.float_text(o + Vector3(0, 2.0, 0), tr("SCHNAPP!"), Color(1, 0.85, 0.35), 76)
		main.chips(o + Vector3(0, 0.3, 0.6), Color(0.95, 0.98, 1.0), 26)
	else:
		main.play_sfx("quiek", o, -4.0, 0.9)
		main.float_text(o + Vector3(0, 2.0, 0), tr(["Daneben! Er hat ins Leere gebissen.", "Welche Wurst? Wo?", "Zu früh! Oder zu spät!"].pick_random()), Color(1, 0.7, 0.6), 42)


# ---------------------------------------------------------------- Alle

func neu(war: String) -> void:
	_schild()
	if phase == "fahrt":
		weg_ = [0.0, 0.0]
		satz_t = 5.0
		kam_da = false
		if bin_dabei():
			fk.feld.nimm(self, true)
		if node and not headless:
			_hin(0.0)
			rede(hund.n, 1.2, LOS.pick_random(), 3.5)
			ton("wuff", Vector3.ZERO, 2.0, 1.3)
	elif phase == "ende" and node and not headless:
		ton("fanfare" if d[0] else "hupe", node.to_local(schlitten.global_position), -4.0)
		rede(hund.n, 1.2, "ERSTER! Habt ihr das gesehen? ICH war das!" if d[0] else "Zweiter! Silber! Ich bin ein Star!", 5.0)
		rede(schnecke, 1.6, "Der hatte doch eine Wurst! Das zählt nicht!" if d[0] else "Und jetzt lauft heim. Ihr seid ja schnell.", 5.0)
		if d[0]:
			main.confetti_at(hund.n.global_position + Vector3(0, 2, 0))
	elif phase == "" and war == "ende" and node and not headless:
		_hin(0.0)
	if phase in ["ende", ""] and fk.feld.wer == self:
		fk.feld.lass(self)


func _hin(_x: float) -> void:
	schlitten.global_transform = im_tal(lage(weg_[0]))
	schnecke.global_transform = im_tal(lage(weg_[1], 1))


func bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if phase == "fahrt" and not multiplayer.is_server():   # zwischen zwei Nachrichten weiterrollen
		weg_[0] = minf(weg_[0] + (FLITZ if flitz > 0.0 else TEMPO) * delta, lang())
		weg_[1] += SCHNECKE * delta if weg_[1] < lang() * 0.55 or weg_[1] > lang() * 0.55 + 0.03 else 0.0
		flitz = maxf(0.0, flitz - delta)
	if phase == "":
		weg_ = [0.0, 0.0]
	schlitten.global_transform = schlitten.global_transform.interpolate_with(im_tal(lage(weg_[0])), minf(1.0, delta * 12.0))
	schnecke.global_transform = schnecke.global_transform.interpolate_with(im_tal(lage(weg_[1], 1)), minf(1.0, delta * 12.0))
	if not nah(60.0) and not bin_dabei():
		return
	var laeuft := phase == "fahrt"
	for i in 4:
		hund.beine[i].rotation.x = sin(t * (52.0 if flitz > 0.0 else 34.0) + (PI if i in [1, 2] else 0.0)) * 0.95 if laeuft else 0.0
	hund.k.position.y = 0.05 * absf(sin(t * 34.0)) if laeuft else (0.16 * absf(sin(t * 9.0)) if phase == "ende" else 0.0)
	hund.k.rotation.x = (0.14 if flitz > 0.0 else 0.06) * float(laeuft)
	hund.schwanz.rotation.y = sin(t * 22.0) * 0.8
	hund.kopf.rotation.x = 0.35 * (1.0 - absf(pendel(uhr))) if laeuft else 0.12 * sin(t * 2.0)
	hund.kopf.rotation.y = -0.5 * pendel(uhr) if laeuft else 0.3 * sin(t * 1.1)
	wurst.rotation.z = pendel(uhr) * 0.95 if laeuft else 0.1 * sin(t)
	wurst.scale = Vector3.ONE * (1.25 if laeuft and absf(pendel(uhr)) < TREFFER else 1.0)
	schnecke.scale = Vector3(1, 1, 1.0 + 0.1 * sin(t * 4.0))
	if laeuft:
		if fmod(t, 0.16) < delta:
			main.chips(hund.n.global_position + Vector3(0, 0.1, 0.4), Color(0.95, 0.98, 1.0), 4)
			ton("step_schnee", node.to_local(hund.n.global_position), -12.0, 1.8)
		satz_t -= delta
		if satz_t < 0.0:
			satz_t = randf_range(5.5, 8.5)
			if randf() < 0.55:
				rede(hund.n, 1.2, UNTERWEGS.pick_random(), 4.0)
			else:
				rede(schnecke, 1.6, SCHNECK.pick_random(), 4.0)
	if phase in ["fahrt", "ende"]:
		_sitzen(t)
	if fk.feld.wer == self and fk.feld.kam:
		_kamera(delta)
	tafel(bin_dabei() and phase != "", 620.0, 124.0)


func _sitzen(t: float) -> void:
	if phase == "ende" and uhr > 1.2:
		return
	for i in spieler.size():
		var p = main._player(spieler[i])
		if p == null:
			continue
		p.global_position = schlitten.global_transform * Vector3(0, 0.02, -1.0 + 0.85 * i)
		if p == main.local_player:
			p.velocity = Vector3.ZERO
			p.yaw = schlitten.global_rotation.y
		p.model.rotation = schlitten.global_rotation
		p.leg_l.rotation.x = 1.4
		p.leg_r.rotation.x = 1.4
		p.arm_l.rotation = Vector3(2.6 + 0.2 * sin(t * 18.0 + i), 0, 0) if flitz > 0.0 else Vector3(0.9, 0, 0)
		p.arm_r.rotation = p.arm_l.rotation


func _kamera(delta: float) -> void:
	var k: Camera3D = fk.feld.kam
	var x := schlitten.global_transform
	var o := x * Vector3(0, 0, -2.4)
	var ziel := Transform3D(Basis(), x * Vector3(4.6, 2.3, -0.6)).looking_at(o + Vector3(0, 0.9, 0), Vector3.UP)
	k.global_transform = ziel if not kam_da else k.global_transform.interpolate_with(ziel, 1.0 - exp(-delta * 5.0))
	kam_da = true
	k.fov = 62.0


func druck_wurst() -> void:
	if phase == "fahrt":
		req_wurst.rpc_id(1)


func knopf(c: int, an: bool) -> bool:
	if c in [KEY_E, KEY_SPACE]:
		if an:
			druck_wurst()
		return true
	return false


func maus(_w: Vector2) -> void:
	pass


func finger(t: Control) -> Array:
	return [t._k("wurst", "ru", Vector2(-150, -150), 118, "Wurst!", "", {"tu": druck_wurst, "hell": absf(pendel(uhr)) < TREFFER})]


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	match phase:
		"warte":
			schrift(c, tr("Turbo scharrt schon. %d von 4 sitzen") % spieler.size(), Vector2(0, 52), 27, gold, g.x, mitte)
			schrift(c, tr("Gleich geht es los. Also, bald."), Vector2(0, 92), 21, creme, g.x, mitte)
		"fahrt":
			var x0 := 60.0
			var br := g.x - 120.0
			c.draw_line(Vector2(x0, 40), Vector2(x0 + br, 40), Color(0.9, 0.95, 1.0, 0.8), 6.0)
			c.draw_circle(Vector2(x0 + br * weg_[1] / lang(), 40), 11.0, Color(0.55, 0.8, 0.4))
			c.draw_circle(Vector2(x0 + br * weg_[0] / lang(), 40), 14.0, gold)
			schrift(c, tr("Turbo liegt vorn!") if weg_[0] > weg_[1] else tr("Die Schnecke führt um %.1f m") % (weg_[1] - weg_[0]), Vector2(0, 78), 23, creme, g.x, mitte)
			schrift(c, tr("JETZT!") if absf(pendel(uhr)) < TREFFER else tr("Warte, bis die Wurst vor der Nase hängt"), Vector2(0, 110), 23, gold if absf(pendel(uhr)) < TREFFER else Color(0.8, 0.85, 0.95), g.x, mitte)
		"ende":
			schrift(c, tr("Gewonnen! Gegen eine Schnecke!") if d[0] else tr("Die Schnecke war schneller."), Vector2(0, 56), 30, gold, g.x, mitte)
			schrift(c, tr("%s Sekunden") % ("%.1f" % float(d[1])), Vector2(0, 98), 24, creme, g.x, mitte)


func target(_p: Vector3) -> Array:
	return ["turbo"] if node and phase in ["", "warte"] and not bin_dabei() and (fk.schaut(welt(Vector3(0, 0.9, 0)), 6.0, 0.6) or fk.schaut(im_tal(lage(3.4)).origin + Vector3(0, 0.6, 0), 4.5, 0.6)) else []


func prompt(_t: Array) -> String:
	return "[E] Auf den Schlitten setzen"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var alt := [weg_, flitz, sperre]
	var erg := []
	for gut in [false, true]:   # ohne Wurst verliert er immer, mit guter Wurst gewinnt er
		weg_ = [0.0, 0.0]
		flitz = 0.0
		sperre = 0.0
		var t := 0.0
		while t < 200.0 and not schritt(0.05):
			t += 0.05
			if gut and sperre <= 0.0 and absf(pendel(t)) < TREFFER * 0.7 and int(t) % 3 == 0:
				sperre = 1.0
				flitz = minf(flitz + 1.7, 3.0)
		erg.append([t, weg_[1] < lang()])
	if erg[0][1] or not erg[1][1] or erg[1][0] > 60.0:
		f.append("dackelschlitten: Rennen unfair %s" % [erg])
	print("DACKELSCHLITTEN %.0f m, ohne Wurst %.0f s, mit Wurst %.0f s" % [lang(), erg[0][0], erg[1][0]])
	weg_ = alt[0]
	flitz = alt[1]
	sperre = alt[2]
	for m in [0.0, lang() * 0.5, lang()]:   # bleibt auf dem Platz und auf Schnee
		var p := lage(m, 1).origin
		if p.length() > fk.wintertal.RAND - 2.0 or lage(m).origin.distance_to(fk.wintertal.SEE) < fk.wintertal.SEE_R + 2.0:
			f.append("dackelschlitten: Strecke liegt falsch bei %.0f m" % m)
	return f


func posen() -> void:
	bild_pose("turbo_start", Vector3(-4.0, 0, 5.0), Vector3(1.0, 0, -2.0), 0.0)
	bild_pose("turbo_fahrt", Vector3(-4.0, 0, 5.0), Vector3(1.0, 0, -2.0), 0.0, func():
		main.ui_root.visible = true
		stand("fahrt", [1], [], 0.0)
		weg_ = [14.0, 17.0]
		await get_tree().create_timer(1.3).timeout
		uhr = 1.37
		schnapp_fx(true), 0.35)
