extends "res://spassort.gd"
## Update 168 Fußball mit einem Kürbis (w_33): zwei Tore, vier Spieler, ein sehr schlechter Affe als Schiedsrichter.
## - [E] an einem Tor: für Blau (links) oder Rot spielen, höchstens zwei je Seite. Freie Plätze füllen Affen.
## - Gegen den Kürbis laufen schiebt ihn. [E] oder Linksklick schießt fest dahin, wohin man schaut.
## - Wer zuerst drei Tore hat, gewinnt. Nach zwei Minuten zählt das nächste Tor.
## - Schiri Pfeifer schläft ein, zeigt dem Kürbis Gelb und verwechselt die Tore. Den Punktestand rechnet trotzdem der Host.
## Alles im Raum vom Platz: x -5,9 (Blau) bis 5,9 (Rot), z -3,6 bis 3,6. Der Host rechnet Ball und Affen, 15-mal je Sekunde geht es an alle.
## Daten: main.prog.kuerbisball {sp: gespielt, w: gewonnen gegen die Affen}

const PLATZ := AABB(Vector3(-7.0, 0, -4.8), Vector3(14.0, 2.5, 9.6))
const RINGE := [58.0]
const GLB5 := "spass5"
const LANG := 5.9
const BREIT := 3.7
const TOR_B := 1.32                     # halbe Torbreite innen
const TOR_H := 1.7
const R := 0.42
const TORE_ZIEL := 3
const ZEIT := 120.0
const ZEIT_MAX := 180.0
const WARTE_S := 12.0
const PREIS_MAX := 3
const TEAM := [Color(0.25, 0.5, 0.95), Color(0.93, 0.28, 0.2)]
const KARTEN := ["Gelbe Karte für den Kürbis! Er hat geguckt.", "Gelbe Karte für das linke Tor! Es steht im Weg.", "Gelbe Karte für eine Wolke! Zu langsam.", "Gelbe Karte für mich selbst! Ich habe Hunger."]
const PFIFFE := ["Anstoß! Ich wollte nur mal pfeifen.", "Einwurf! Aber ich weiß nicht, für wen.", "Abseits! Was ist das eigentlich?", "Pause! Nein, doch nicht."]

var phase := ""                 # "", "warte", "lauf", "tor", "ende"
var leute: Array = []           # [[Nummer, Seite 0 oder 1], ...]
var tore_n := [0, 0]
var uhr := 0.0
var spielzeit := 0.0
var ball := Vector3(0, R, 0)
var tempo := Vector3.ZERO
var aff: Array = []             # Host: {p, v (Vector2), seite, tor (Torwart), iss (Pause), cd}
var aff_ort := PackedVector2Array()
# Host
var warte := 0.0
var wertung := false            # zählt dieses Spiel gegen Kasimir?
var send := 0.0
var schiri_t := 12.0
var vorher := {}                # Nummer -> [Ort, Tempo]
var schuss_t := {}
# Bild
var ball_n: MeshInstance3D
var tafel: Label3D
var affen: Array = []           # Figuren, wie aff
var schiri: Dictionary = {}
var schiri_was := ""
var schiri_uhr := 0.0
var karte_n: MeshInstance3D
var ringe := {}                 # Nummer -> Ring am Boden
var irrtum := 0.0               # so lange zeigt die Tafel den falschen Stand
var satz := ""


func _init() -> void:
	_init_ort(7)


func _ready() -> void:
	process_priority = 6


func seite(id: int) -> int:
	for l in leute:
		if int(l[0]) == id:
			return int(l[1])
	return -1


func im_platz(p: Vector3) -> Vector2:
	var l: Vector3 = node.global_transform.affine_inverse() * p
	return Vector2(l.x, l.z)


# ---------------------------------------------------------------- Der Kürbis

## Ein Schritt vom Ball. Gibt 0 oder 1 zurück, wenn diese Seite ein Tor geschossen hat, sonst -1
func ball_schritt(d: float) -> int:
	var b := ball + tempo * d
	if b.y > R or tempo.y > 0.0:
		tempo.y -= 14.0 * d
	if b.y < R:
		b.y = R
		tempo.y = -tempo.y * 0.45 if tempo.y < -1.6 else 0.0
	if b.y <= R + 0.02:
		var bremse := maxf(0.0, 1.0 - 1.05 * d)
		tempo.x *= bremse
		tempo.z *= bremse
	if absf(b.z) > BREIT - R:
		b.z = signf(b.z) * (BREIT - R)
		tempo.z *= -0.6
	if absf(b.x) > LANG - R * 0.5:
		if absf(b.z) < TOR_B - R * 0.4 and b.y < TOR_H - R * 0.5:
			ball = b
			if absf(b.x) > LANG + 0.3:
				tempo = Vector3.ZERO
				return 0 if b.x > 0.0 else 1
			return -1
		b.x = signf(b.x) * (LANG - R * 0.5)
		tempo.x *= -0.65
	ball = b
	return -1


## Jemand am Ort p mit Tempo v berührt den Kürbis und schiebt ihn vor sich her
func schieben(p: Vector2, v: Vector2) -> void:
	var ab := Vector2(ball.x, ball.z) - p
	if ab.length() > 0.82 or ball.y > 1.5:
		return
	var weg_ := ab.normalized() if ab.length() > 0.05 else Vector2(1, 0)
	var t2 := Vector2(tempo.x, tempo.z)
	var stoss := maxf(0.0, (v - t2).dot(weg_))
	if stoss > 0.0:
		t2 += weg_ * (stoss * 1.15 + 0.4)
		tempo.x = t2.x
		tempo.z = t2.y
	ball.x = p.x + weg_.x * 0.83
	ball.z = p.y + weg_.y * 0.83


func schiessen(ri: Vector2, kraft: float) -> void:
	ri = ri.normalized()
	tempo = Vector3(ri.x * kraft, 1.2 + kraft * 0.22, ri.y * kraft)


# ---------------------------------------------------------------- Affen

## So viele Plätze einer Seite sind ohne Mitspieler. Gegen Kasimir sind beide Seiten gleich groß, auch zu viert
func frei(s: int) -> int:
	return maxi(0, (maxi(2, leute.size()) if kasi_da() else 2) - leute.filter(func(l): return int(l[1]) == s).size())


func kasi_da() -> bool:
	return fk.kasduell.art == "kuerbisball" and fk.kasduell.phase in ["lauf", "ende"]


func _affen_neu() -> void:
	aff = []
	for s in 2:
		for k in frei(s):
			aff.append({"p": Vector2.ZERO, "v": Vector2.ZERO, "seite": s, "tor": k == 0, "iss": randf_range(5.0, 11.0), "cd": 0.0})


func _affe_schritt(a: Dictionary, d: float) -> void:
	var vor := 1.0 if a.seite == 0 else -1.0  # dorthin schießt er
	var b := Vector2(ball.x, ball.z)
	var ziel: Vector2
	var schnell := 2.7
	a.cd -= d
	if a.tor:
		ziel = Vector2(-vor * (LANG - 0.55), clampf(b.y, -1.0, 1.0))
		if b.x * -vor > LANG - 2.0:  # Kürbis im Strafraum: raus und weg damit
			ziel = b - Vector2(vor * 0.3, 0)
		schnell = 2.1
	else:
		a.iss -= d
		if a.iss < 0.0:  # Bananen-Pause
			if a.iss < -2.6:
				a.iss = randf_range(6.0, 12.0)
			a.v = Vector2.ZERO
			return
		ziel = b - Vector2(vor * 0.55, 0)
		if (b.x - a.p.x) * vor < 0.2:  # steht falsch herum: erst um den Kürbis herum
			ziel += Vector2(-vor * 0.6, 1.0 if a.p.y > b.y else -1.0)
	if a.seite == 1 and kasi_da():
		schnell *= lerpf(0.8, 1.25, fk.kasduell.staerke())
	elif fk.affenteam.gegner(a.seite):  # Runde 215
		schnell *= fk.affenteam.staerke()
	var hin: Vector2 = ziel - a.p
	a.v = (a.v as Vector2).lerp(hin.limit_length(1.0) * schnell, minf(1.0, d * 5.0))
	a.p = (a.p + a.v * d).clamp(Vector2(-LANG, -BREIT), Vector2(LANG, BREIT))
	if a.p.distance_to(b) < 0.95 and a.cd <= 0.0 and ball.y < 1.2:
		a.cd = 1.3
		var zu := Vector2(vor * LANG, randf_range(-1.9, 1.9)) - b
		schiessen(zu, randf_range(5.0, 7.0) if a.tor else randf_range(4.5, 7.5))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_dazu(s_: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not phase in ["", "warte"] or not s_ in [0, 1] or not spieler_nah(s, 12.0):
		return
	var kasi: bool = fk.kasduell.im("kuerbisball")   # Update 179: ihr alle seid Blau, Kasimir ist Rot
	if kasi:
		s_ = 0
	var l := leute.filter(func(x): return int(x[0]) != s)
	if l.filter(func(x): return int(x[1]) == s_).size() >= (4 if kasi else 2):
		main._tell(s, "Diese Seite ist schon voll.")
		return
	if phase == "":
		warte = WARTE_S if main.players_node.get_child_count() > 1 else 0.0
		if warte > 0.0:
			main._send_team(0, "%s will mit dem Kürbis Fußball spielen! Folge den Pfeilen am Boden!" % main._pname(s))
			fk.wegvogel.zu_ort.rpc("kuerbisball")
	stand.rpc("warte", l + [[s, s_]], [0, 0], -1)


@rpc("any_peer", "call_local", "reliable")
func req_schuss(yaw: float) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or phase != "lauf" or seite(s) < 0 or p == null or not is_finite(yaw):
		return
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(schuss_t.get(s, 0)) < 450 or im_platz(p.global_position).distance_to(Vector2(ball.x, ball.z)) > 1.9 or ball.y > 1.9:
		return
	schuss_t[s] = jetzt
	var ri: Vector3 = node.global_basis.inverse() * (Basis(Vector3.UP, yaw) * Vector3(0, 0, -1))
	schiessen(Vector2(ri.x, ri.z), 10.5)
	schuss_fx.rpc(s)


func _anstoss(ph: String, wer: int) -> void:
	ball = Vector3(0, 2.4, 0)  # der Kürbis fällt vom Himmel
	tempo = Vector3.ZERO
	vorher = {}
	for a in aff:
		a.p = Vector2((-1.0 if a.seite == 0 else 1.0) * (LANG - 0.6 if a.tor else 2.2), 0.0 if a.tor else 0.8)
		a.v = Vector2.ZERO
	stand.rpc(ph, leute, tore_n, wer)


func _host(delta: float) -> void:
	match phase:
		"warte":
			warte -= delta
			if warte <= 0.0 or leute.size() >= 4:
				spielzeit = 0.0
				tore_n = [0, 0]
				wertung = fk.kasduell.im("kuerbisball")
				_affen_neu()
				schiri_t = 9.0
				_anstoss("lauf", -1)
			return
		"tor":
			if uhr > 3.2:
				_anstoss("lauf", -1)
			return
		"ende":
			if uhr > 7.0:
				stand.rpc("", [], [0, 0], -1)
			return
	if uhr < 0.0:
		return
	var da := leute.filter(func(l): return main._player(l[0]) != null and fk.steht_bei(l[0], node, 15.0))
	if da.size() != leute.size():
		leute = da
		if da.is_empty():
			stand.rpc("", [], [0, 0], -1)
			return
		_affen_neu()
		_anstoss("lauf", -1)
		return
	spielzeit += delta
	for l in leute:
		var o := im_platz(main._player(l[0]).global_position)
		var v0: Array = vorher.get(l[0], [o, Vector2.ZERO])
		var v: Vector2 = (v0[1] as Vector2).lerp((o - v0[0]) / maxf(delta, 0.001), minf(1.0, delta * 12.0))
		vorher[l[0]] = [o, v.limit_length(9.0)]
		schieben(o, v.limit_length(9.0))
	for a in aff:
		_affe_schritt(a, delta)
	var t := ball_schritt(delta)
	send += delta
	if send > 0.066:
		send = 0.0
		ball_fx.rpc(ball, tempo, PackedVector2Array(aff.map(func(a): return a.p)), aff.map(func(a): return a.iss < 0.0), spielzeit)
	if t >= 0:
		tore_n[t] += 1
		if tore_n[t] >= TORE_ZIEL or spielzeit > ZEIT:
			_ende(t)
		else:
			stand.rpc("tor", leute, tore_n, t)
			if randf() < 0.45:
				schiri_fx.rpc("irrt", 1 - t, "")
		return
	if spielzeit > ZEIT_MAX or spielzeit > ZEIT and tore_n[0] != tore_n[1]:
		_ende(-1 if tore_n[0] == tore_n[1] else int(tore_n[1] > tore_n[0]))
		return
	schiri_t -= delta
	if schiri_t < 0.0:
		schiri_t = randf_range(13.0, 20.0)
		match randi() % 5:
			0, 1:
				schiri_fx.rpc("karte", randi() % KARTEN.size(), "")
			2:
				schiri_fx.rpc("schlaf", 0, "")
			3:
				schiri_fx.rpc("tor", 0, "")
			4:
				schiri_fx.rpc("pfiff", randi() % PFIFFE.size(), "")
				tempo = Vector3(randf_range(-2, 2), 5.5, randf_range(-2, 2))


func _ende(sieger: int) -> void:
	var d: Dictionary = main.prog.get("kuerbisball", {"sp": 0, "w": 0}).duplicate()
	d.sp = int(d.get("sp", 0)) + 1
	d.w = int(d.get("w", 0)) + int(leute.any(func(l): return int(l[1]) == sieger))
	main.prog["kuerbisball"] = d
	for l in leute:
		if main._player(l[0]) == null or not fk.heute_frei(l[0], "kuerbisball", PREIS_MAX):
			continue
		fk.heute_plus(l[0], "kuerbisball")
		var g: float = fk.preis(3.0 if int(l[1]) == sieger else 1.5)
		main.money += g
		main._give(l[0], "banane", 2 if int(l[1]) == sieger else 1)
		main._tell(l[0], "Für dich: %s und Bananen." % main.fmt(g))
	fk.affenteam.gespielt(sieger)
	stand.rpc("ende", leute, tore_n, sieger)
	if wertung:
		fk.kasduell.gewertet("kuerbisball", tore_n[0], tore_n[1])
	main._send_team(0, "Der Kürbis ist geplatzt! Es steht %d zu %d, niemand gewinnt." % tore_n if sieger < 0 else "Der Kürbis ist geplatzt! %s gewinnt %d zu %d." % [["Blau", "Rot"][sieger], tore_n[sieger], tore_n[1 - sieger]])


# ---------------------------------------------------------------- Alle Rechner

## Host: jemand kommt mitten im Spiel dazu
func fuer_neue(id: int) -> void:
	if not phase in ["", "ende"]:
		stand.rpc_id(id, "lauf" if phase == "tor" else phase, leute, tore_n, -1)



@rpc("authority", "call_local", "reliable")
func stand(ph: String, wer: Array, t: Array, tor: int) -> void:
	var neu := ph == "lauf" and phase == "warte"
	phase = ph
	leute = wer
	tore_n = t.duplicate()
	uhr = -1.6 if ph == "lauf" else 0.0
	satz = ""
	if ph == "lauf":
		ball = Vector3(0, 2.4, 0)
		tempo = Vector3.ZERO
		_hinstellen()
	if headless or ball_n == null:
		return
	ball_n.visible = ph in ["lauf", "tor"]
	_tafel()
	if neu:
		weg(affen)
		_ringe_weg()
	match ph:
		"lauf":
			main.play_sfx("trillerpfeife", wo(Vector3(0, 1, 0)), -2.0)
		"tor":
			satz = tr("Tor für %s!" % tr(["Blau", "Rot"][tor]))
			main.play_sfx("fanfare", wo(Vector3(0, 1, 0)), 0.0)
			main.confetti_at(wo(Vector3(LANG if tor == 0 else -LANG, 2.0, 0)))
			for l in leute:
				if int(l[1]) == tor and main._player(l[0]):
					main._player(l[0]).cheer()
		"ende":
			var b := wo(ball)
			main.play_sfx("bumm", b, 4.0, 1.3)
			main.play_sfx("kicher", b, 0.0)
			for k in 3:
				main.chips(b + Vector3(0, 0.3 + 0.3 * k, 0), [Color(0.95, 0.5, 0.12), Color(1.0, 0.75, 0.3), Color(0.9, 0.85, 0.6)][k], 26)
			satz = tr("Unentschieden!") if tor < 0 else tr("%s gewinnt!" % tr(["Blau", "Rot"][tor]))
			schiri_was = ""
		"":
			schau_zeigen(false)
			weg(affen)
			_ringe_weg()
			if not schiri.is_empty():
				weg([schiri])
				schiri = {}


func _ringe_weg() -> void:
	for r in ringe.values():
		if is_instance_valid(r):
			r.queue_free()
	ringe = {}


func _hinstellen() -> void:
	var s := seite(ich_id())
	var lp = main.local_player
	if s < 0 or lp == null or node == null:
		return
	var nr_ := 0
	for l in leute:
		if int(l[0]) == ich_id():
			break
		nr_ += int(int(l[1]) == s)
	lp.global_position = wo(Vector3((-1.0 if s == 0 else 1.0) * 2.4, 0.15, [-0.8, 1.4, -2.6, 2.9][mini(nr_, 3)]))
	var zu: Vector3 = node.global_basis * Vector3(1.0 if s == 0 else -1.0, 0, 0)
	lp.yaw = atan2(-zu.x, -zu.z)
	lp.velocity = Vector3.ZERO


@rpc("authority", "call_local", "unreliable_ordered")
func ball_fx(b: Vector3, t: Vector3, o: PackedVector2Array, isst: Array, zeit_: float) -> void:
	aff_ort = o
	spielzeit = zeit_
	for i in mini(affen.size(), isst.size()):
		affen[i]["isst"] = isst[i]
	if not multiplayer.is_server():
		ball = b
		tempo = t


@rpc("authority", "call_local", "reliable")
func schuss_fx(wer: int) -> void:
	if headless or node == null:
		return
	main.play_sfx("holzblock", wo(ball), 0.0, 0.7)
	main.chips(wo(ball), Color(0.95, 0.55, 0.15), 6)
	var p = main._player(wer)
	if p:
		p.leg_r.rotation.x = 1.3


@rpc("authority", "call_local", "reliable")
func schiri_fx(was: String, i: int, _x: String) -> void:
	if headless or schiri.is_empty():
		return
	schiri_was = was
	schiri_uhr = 0.0
	var o: Vector3 = schiri.n.global_position + Vector3(0, 1, 0)
	match was:
		"karte":
			main.play_sfx("trillerpfeife", o, -2.0, 1.2)
			sagt(schiri, 2.1, KARTEN[i], 3.6)
		"pfiff":
			main.play_sfx("trillerpfeife", o, 0.0, 0.9)
			sagt(schiri, 2.1, PFIFFE[i], 3.0)
		"schlaf":
			main.play_sfx("sz_schnarch", o, 0.0)
			sagt(schiri, 1.4, "Chrrr ...", 4.5)
		"tor":
			main.play_sfx("trillerpfeife", o, 0.0, 1.4)
			sagt(schiri, 2.1, "Tooor! Ach nein. Das war ein Schmetterling.", 3.4)
		"irrt":
			irrtum = 2.4
			sagt(schiri, 2.1, tr("Tor für %s! Glaube ich." % tr(["Blau", "Rot"][i])), 2.4)
			_tafel()


func _tafel() -> void:
	var a := tore_n.duplicate()
	if irrtum > 0.0:
		a.reverse()
	tafel.text = tr("Blau %d : %d Rot" % a) if phase != "" else tr("Kürbis-Fußball")


func taste() -> String:
	return "Schießen" if phase == "lauf" and seite(ich_id()) >= 0 else ""


func druck(an: bool) -> void:
	if an and uhr > 0.0:
		req_schuss.rpc_id(1, main.local_player.yaw)


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	node = Node3D.new()
	node.name = "KuerbisPlatz"
	main.add_child(node)
	fk.teil(node, GLB5, "KuerbisPlatz", Vector3.ZERO)
	fk.teil(node, GLB5, "KuerbisTor", Vector3(-LANG - 0.02, 0, 0), -PI / 2.0)
	fk.teil(node, GLB5, "KuerbisTor", Vector3(LANG + 0.02, 0, 0), PI / 2.0)
	fk.teil(node, GLB5, "KuerbisTafel", Vector3(0, 0, 4.4))
	tafel = fk.schild(node, "Kürbis-Fußball", Vector3(0, 1.55, 4.34), 30, Color(1, 0.95, 0.8))
	ball_n = fk.teil(node, GLB5, "KuerbisBall", Vector3(0, R, 0))
	ball_n.visible = false
	var deko: Node3D = fk.teil(node, GLB5, "KuerbisBall", Vector3(1.6, R - 0.04, 4.35), 0.4)  # Ersatz-Kürbis neben der Tafel
	deko.scale = Vector3.ONE * 0.95
	var k := []
	for q in [-1.0, 1.0]:
		k.append([Vector3(0.12, 1.2, 2.9), Vector3(q * (LANG + 0.95), 0.6, 0)])
		for z in [-1.4, 1.4]:
			k.append([Vector3(1.0, 1.2, 0.12), Vector3(q * (LANG + 0.48), 0.6, z)])
	k.append([Vector3(2.1, 2.2, 0.2), Vector3(0, 1.1, 4.4)])
	fk.kollision(node, k)
	fk.verstecken(self)


func _process(delta: float) -> void:
	if not ort_da() or phase == "":
		return
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	elif phase == "lauf" and uhr > 0.0:
		ball_schritt(delta)  # bis zur nächsten Meldung vom Host weiterrollen
	if headless or main.local_player == null or phase == "":
		return
	var nah: bool = main.local_player.global_position.distance_to(node.global_position) < 45.0
	schau_zeigen(nah and (seite(ich_id()) >= 0 or phase != "warte"), 620.0, 104.0)
	if nah and phase != "warte":
		_bild(delta)


func _bild(delta: float) -> void:
	if irrtum > 0.0:
		irrtum -= delta
		if irrtum <= 0.0:
			sagt(schiri, 2.1, "Moment. Andersherum!", 2.0)
			_tafel()
	var t := Time.get_ticks_msec() * 0.001
	var hell := minf(1.0, delta * 14.0)
	ball_n.position = ball_n.position.lerp(ball, 1.0 if ball_n.position.distance_to(ball) > 3.0 else hell)
	var rollt := Vector3(tempo.z, 0, -tempo.x)
	if rollt.length() > 0.2:
		ball_n.global_rotate((node.global_basis * rollt).normalized(), rollt.length() * delta / R)
	if affen.is_empty() and not aff_ort.is_empty():
		var liste := []
		for s in 2:
			for k in frei(s):
				liste.append([s, k])
		for e in liste:
			var f: Dictionary
			if e[0] == 1 and kasi_da():
				f = fk.rivale.figur_bauen(node, Vector3.ZERO, 0.0) if e[1] == 0 else FIG.bauen(main, node, "holz", Vector3.ZERO, 0.0, 2 + e[1], "Hut_koehler")
			else:
				f = FIG.bauen(main, node, "affe", Vector3.ZERO, 0.0, 0, "Hut_spaeher" if e[1] == 0 else "")
			f["seite"] = e[0]
			f["isst"] = false
			_ring(f.n, e[0])
			affen.append(f)
	if schiri.is_empty():
		schiri = FIG.bauen(main, node, "affe", Vector3(0, 0, 3.1), 0.0, 0, "Hut_faeller")
		karte_n = fk.teil(schiri.arm_r, GLB5, "KarteGelb", schiri.hand)
		for f in affen + [schiri]:
			f.n.set_meta("darf_rein", true)
	for i in mini(affen.size(), aff_ort.size()):
		_affe_bild(affen[i], aff_ort[i], delta, t + i)
	for l in leute:
		if not ringe.has(l[0]) and main._player(l[0]):
			ringe[l[0]] = _ring(main._player(l[0]).model, int(l[1]))
	_schiri_bild(delta, t)


func _ring(an: Node3D, s: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.54
	tm.rings = 14
	tm.ring_segments = 4
	mi.mesh = tm
	mi.scale.y = 0.25
	mi.position.y = 0.06
	mi.material_override = fk.mat(TEAM[s])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	an.add_child(mi)
	return mi


func _affe_bild(f: Dictionary, o: Vector2, delta: float, t: float) -> void:
	var alt: Vector3 = f.n.position
	var soll := Vector3(o.x, 0.03, o.y)
	f.n.position = alt.lerp(soll, 1.0 if alt.distance_to(soll) > 3.0 else minf(1.0, delta * 10.0))
	var v: Vector3 = (f.n.position - alt) / maxf(delta, 0.001)
	var zu: Vector3 = v if v.length() > 0.5 else ball - f.n.position
	f.n.rotation.y = lerp_angle(f.n.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 9.0))
	var lauf := clampf(v.length() / 2.5, 0.0, 1.0)
	f.k.position.y = absf(sin(t * 11.0)) * 0.13 * lauf - (0.18 if f.isst else 0.0)
	if f.has("bein_l"):
		FIG.schritt([f.bein_l, f.bein_r], t * 11.0, -0.8 * lauf)
	if f.isst:  # Bananen-Pause
		f.arm_r.rotation.x = 2.1 + sin(t * 9.0) * 0.25
		f.arm_l.rotation.x = 0.5
	elif phase in ["tor", "ende"]:
		f.arm_l.rotation.x = 2.8 + sin(t * 9.0) * 0.3
		f.arm_r.rotation.x = 2.8 - sin(t * 9.0) * 0.3
	else:
		f.arm_l.rotation.x = sin(t * 11.0) * 0.9 * lauf
		f.arm_r.rotation.x = -sin(t * 11.0) * 0.9 * lauf


## Der Schiri rennt am Rand mit, meistens zu spät und oft in die falsche Richtung
func _schiri_bild(delta: float, t: float) -> void:
	schiri_uhr += delta
	var f := schiri
	var schlaf := schiri_was == "schlaf" and schiri_uhr < 4.6
	karte_n.visible = schiri_was == "karte" and schiri_uhr < 3.6
	var ziel := Vector3(clampf(ball.x * (0.75 if sin(t * 0.31) > -0.6 else -0.5), -4.5, 4.5), 0.03, 3.15)
	var alt: Vector3 = f.n.position
	if not schlaf and schiri_uhr > 1.0 or schiri_was == "":
		f.n.position = alt.move_toward(ziel, delta * 2.3)
	var v: float = alt.distance_to(f.n.position) / maxf(delta, 0.001)
	var zu: Vector3 = ball - alt if v < 0.3 else ziel - alt
	f.n.rotation.y = lerp_angle(f.n.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 6.0))
	FIG.schritt([f.bein_l, f.bein_r], t * 10.0, 0.7 * minf(1.0, v))
	f.k.rotation.x = lerpf(f.k.rotation.x, -1.45 if schlaf else 0.0, minf(1.0, delta * 5.0))
	f.k.position.y = 0.25 + sin(t * 2.0) * 0.02 if schlaf else absf(sin(t * 10.0)) * 0.11 * minf(1.0, v)
	f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, 2.9 if karte_n.visible else (1.9 if schiri_was in ["pfiff", "tor"] and schiri_uhr < 1.2 else sin(t * 10.0) * 0.5 * minf(1.0, v)), minf(1.0, delta * 10.0))
	f.arm_l.rotation.x = 2.7 if schiri_was in ["tor", "irrt"] and schiri_uhr < 2.0 else -sin(t * 10.0) * 0.5 * minf(1.0, v)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	if phase == "warte":
		schrift(c, tr("Gleich geht es los! Wer spielt noch mit?"), Vector2(0, 62), 26, gold, g.x, mitte)
		return
	schrift(c, tr("Blau"), Vector2(28, 46), 26, TEAM[0].lightened(0.3))
	schrift(c, tr("Rot"), Vector2(g.x - 128, 46), 26, TEAM[1].lightened(0.25), 100, HORIZONTAL_ALIGNMENT_RIGHT)
	schrift(c, "%d : %d" % tore_n, Vector2(0, 50), 40, Color(1, 0.95, 0.84), g.x, mitte)
	var rest := ceili(ZEIT - spielzeit)
	var t := satz
	if t == "":
		t = tr("Noch %d Sekunden" % rest) if rest > 0 else tr("Das nächste Tor gewinnt!")
		if spielzeit < 9.0 and seite(ich_id()) >= 0:
			t = tr("Schieß mit [E] ins rote Tor!") if seite(ich_id()) == 0 else tr("Schieß mit [E] ins blaue Tor!")
			if main.mobile:
				t = tr("Schieß ins rote Tor!") if seite(ich_id()) == 0 else tr("Schieß ins blaue Tor!")
	schrift(c, t, Vector2(0, 86), 21, gold, g.x, mitte)


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	for s in 2:
		if fk.schaut(wo(Vector3((-1.0 if s == 0 else 1.0) * LANG, 0.9, 0)), 4.6, 0.8):
			return ["tor", s]
	if fk.schaut(wo(Vector3(0, 1.5, 4.3)), 5.0, 0.86):
		return ["tafel"]
	return []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	if t[0] == "tafel":
		return "Fußball mit einem Kürbis. Stell dich an ein Tor, wenn du mitspielen willst."
	if not phase in ["", "warte"]:
		return "Hier wird gerade gespielt. Pass auf den Kürbis auf!"
	if fk.kasduell.im("kuerbisball"):
		return "[E] Gegen Kasimir spielen"
	return "[E] Für Blau spielen" if int(t[1]) == 0 else "[E] Für Rot spielen"


func use(t: Array) -> void:
	if t[0] == "tor":
		req_dazu.rpc_id(1, int(t[1]))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	ball = Vector3(3.0, R, 0.2)
	schiessen(Vector2(1, 0), 10.5)
	var t := -1
	for k in 60:
		t = maxi(t, ball_schritt(1.0 / 60.0))
	if t != 0:
		f.append("kuerbisball trifft das Tor nicht %s" % ball)
	ball = Vector3(3.0, R, 3.0)
	schiessen(Vector2(1, 0.4), 10.5)
	for k in 240:
		if ball_schritt(1.0 / 60.0) >= 0 or absf(ball.x) > LANG or absf(ball.z) > BREIT:
			f.append("kuerbisball rollt aus dem Platz %s" % ball)
			break
	# Affen gegen Affen: es fallen Tore, und beide Seiten können gewinnen
	leute = []
	_affen_neu()
	var g := [0, 0]
	for spiel_ in 8:
		ball = Vector3(0, R, 0.3 * (spiel_ - 4))
		tempo = Vector3.ZERO
		for a in aff:
			a.p = Vector2((-1.0 if a.seite == 0 else 1.0) * (LANG - 0.6 if a.tor else 2.2), 0.0 if a.tor else 0.8)
		for k in 60 * 60:
			for a in aff:
				_affe_schritt(a, 1.0 / 60.0)
			var tr_ := ball_schritt(1.0 / 60.0)
			if tr_ >= 0:
				g[tr_] += 1
				break
	print("KUERBISBALL Affen gegen Affen, Tore in 8 Minuten: ", g)
	if g[0] + g[1] < 1:
		f.append("kuerbisball niemand trifft")
	var merk := {}
	for k in ["kuerbisball", "tag_limit"]:
		merk[k] = main.prog.get(k)
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("tag_limit")
	leute = [[1, 0]]
	tore_n = [3, 1]
	_ende(0)
	if int(main.prog.kuerbisball.w) < 1 or main.money <= geld or phase != "ende":
		f.append("kuerbisball Ende")
	stand("", [], [0, 0], -1)
	aff = []
	main.money = geld
	main.inv[1] = inv
	for k in merk:
		if merk[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = merk[k]
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["kb_platz", func():
		ma.day_time = 0.45
		ma._pose(wo(Vector3(-3.5, 1.6, -10.0)), wo(Vector3(0.5, 0.3, 0)), -0.12)
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["kb_spiel", func():
		leute = [[1, 0]]
		phase = "warte"
		warte = 0.0
		ma.ui_root.visible = true
		if ma.local_player.first_person:
			ma.local_player.toggle_view()
		await get_tree().create_timer(3.4).timeout
		var c := Camera3D.new()
		ma.add_child(c)
		c.global_position = wo(Vector3(-4.5, 3.4, -7.5))
		c.look_at(wo(Vector3(0.6, 0.4, 0.6)))
		c.make_current()
		schiri_fx("karte", 0, "")
		await get_tree().create_timer(1.2).timeout])
