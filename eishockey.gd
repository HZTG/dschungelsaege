extends "res://winterspiel.gd"
## Runde 217 (Idee i12): Eishockey gegen Pinguine, allein bis zu viert. Sie sind klein, schnell und richtig schlechte Verlierer: Liegen sie hinten,
## schieben sie ihr Tor weg oder setzen sich auf den Puck, und nach jeder Niederlage wird geschmollt, getobt und der Schläger geworfen.
## Ihr schießt nach +X. Im eigenen Tor steht ein Schneemann, der sich nicht sehr bewegt. Wer zuerst drei Tore hat, gewinnt.
## Der Host rechnet Puck und Pinguine (15-mal je Sekunde an alle). Stand: prog.winter.hockey {n: Siege, v: Niederlagen, r: höchster Sieg}

const LANG := 12.0
const BREIT := 6.5
const TOR := 1.45              # halbe Öffnung
const RAND_ := 0.35
const BIS_TORE := 3
const ZEIT := 150.0
const NAMEN := ["Kufe", "Flosse", "Brutus", "Heidi", "Knuffel"]
const TOR_IHR := ["Zählt nicht! Meine Mutter hat gerade nicht hingeschaut!", "Der Puck war im Aus. Und rund. Rund ist verboten!", "Ich war gerade gar nicht da!", "Das Tor war offen! Das ist unfair!", "Schiri! Welcher Schiri? Eben!"]
const TOR_WIR := ["HA! Und das mit so kurzen Beinen!", "Habt ihr das gesehen? Noch mal? Gern!", "Zu einfach! Mach ich mit dem Schnabel!", "Pinguine 1, Bärte 0!"]
const VERLOREN := ["Ich spiele NIE WIEDER! Revanche? Sofort!", "Das Eis war zu glatt!", "Ihr habt größere Füße! Betrug!", "Ich wollte sowieso Schach spielen!", "Ich sag es meiner Oma. Sie ist ein See-Elefant."]
const GEWONNEN := ["Wir sind die Größten! Also, innerlich!", "Übt noch mal. So zehn Jahre.", "Nicht weinen. Friert nur an."]

var pings: Array = []          # Host und Gäste: {p, v, tor, cd, sitz}
var figs: Array = []           # Bild: {n, stock}
var puck := Vector2.ZERO
var pv := Vector2.ZERO
var tore := [0, 0]
var spielzeit := 0.0
var tor_weg := 0.0             # Host: so lange noch, Tor der Pinguine wandert
var tor_z := 0.0
var trick_t := 12.0
var sitzt := -1                # dieser Pinguin sitzt auf dem Puck
var sitz_t := 0.0
var send_t := 0.0
var schuss_t := {}
var vorher := {}
var puck_n: Node3D
var tor_n: Node3D
var goalie: Node3D
var goalie_z := 0.0
var tafel_: Label3D
var schlaeger := {}
var satz_t := 5.0


func _init() -> void:
	super()
	ort = Vector3(4, 0, -6)
	weit = 16.0
	titel = "Eishockey gegen Pinguine"


func aufbau() -> void:
	modell("w_rink")
	var bande := []
	for z in [-BREIT, BREIT]:
		bande.append([Vector3(24.2, 0.7, 0.2), Vector3(0, 0.35, z)])
	for x in [-LANG, LANG]:
		for z in [-4.25, 4.25]:
			bande.append([Vector3(0.2, 0.7, 4.5), Vector3(x, 0.35, z)])
	fk.kollision(node, bande)
	tor_n = modell("w_tor", Vector3(LANG, 0, 0), node, 1.0, PI * 0.5)
	modell("w_tor", Vector3(-LANG, 0, 0), node, 1.0, -PI * 0.5)
	var ta := modell("w_tafel", Vector3(0, 0, -BREIT - 0.9), node, 1.0, PI)
	tafel_ = fk.schild(ta, "", Vector3(0, 2.7, -0.1), 74, Color(1, 0.85, 0.4))
	_tafel()
	figs = []
	schlaeger = {}
	if headless:
		return
	puck_n = modell("w_puck", Vector3(0, 0.03, 0))
	goalie = modell("w_kegel", Vector3(-LANG + 0.8, 0, 0), node, 1.25, -PI * 0.5)
	_figuren(2)
	_ruhe()


func _tafel() -> void:
	if tafel_ == null:
		return
	var h: Dictionary = weiss("hockey", {})
	tafel_.text = tr("IHR  %d : %d  PINGUINE") % [tore[0], tore[1]] if phase != "" else tr("EISHOCKEY\nIhr: %d   Pinguine: %d") % [int(h.get("n", 0)), int(h.get("v", 0))]


func _figuren(n: int) -> void:
	while figs.size() > n:
		figs.pop_back().n.queue_free()
	while figs.size() < n:
		var i := figs.size()
		var p := pingu(node, Vector3.ZERO, 1.15 if i == 0 else 0.92 + 0.08 * (i % 3))
		var st := modell("w_schlaeger", Vector3(0.3, 0.75, -0.1), p, 0.8)
		var l: Label3D = fk.schild(p, NAMEN[i % NAMEN.size()], Vector3(0, 0.36, 0.42), 22, Color(1, 1, 1), 0.0)
		l.pixel_size = 0.006
		figs.append({"n": p, "stock": st, "alt": Vector2.ZERO})


func _ruhe() -> void:   # wenn niemand spielt, stehen sie am Rand herum
	pings = []
	for i in figs.size():
		pings.append({"p": Vector2(3.0 + 2.0 * i, -1.0 + 2.0 * (i % 2)), "v": Vector2.ZERO, "tor": i == 0, "cd": 0.0})


# ---------------------------------------------------------------- Rechnen (Host)

## Ein Schritt vom Puck. 0 = Tor für euch, 1 = Tor für die Pinguine, -1 = nichts
func puck_schritt(dt: float) -> int:
	puck += pv * dt
	pv *= maxf(0.0, 1.0 - 0.42 * dt)
	if absf(puck.y) > BREIT - RAND_:
		puck.y = signf(puck.y) * (BREIT - RAND_)
		pv.y *= -0.82
	if absf(puck.x) > LANG - RAND_:
		var mitte := tor_z if puck.x > 0.0 else 0.0
		if absf(puck.y - mitte) < TOR - 0.15:
			return 0 if puck.x > 0.0 else 1
		puck.x = signf(puck.x) * (LANG - RAND_)
		pv.x *= -0.82
	return -1


## Jemand bei p mit Tempo t schiebt den Puck vor sich her
func schieben(p: Vector2, t: Vector2, nah_ := 0.95) -> bool:
	var ab_ := puck - p
	if ab_.length() > nah_:
		return false
	var ri := ab_.normalized() if ab_.length() > 0.05 else Vector2(1, 0)
	var stoss := maxf(0.0, (t - pv).dot(ri))
	pv += ri * (stoss * 1.1 + 0.3)
	puck = p + ri * (nah_ + 0.01)
	return true


func _ping_schritt(a: Dictionary, dt: float, i: int) -> void:
	a.cd -= dt
	var ziel: Vector2
	var tempo := 5.2 + 0.25 * i
	if i == sitzt:   # sitzt auf dem Puck und rutscht damit zum Tor. Das ist nicht erlaubt. Es ist ihm egal
		ziel = Vector2(-LANG + 3.2, 0)
		tempo = 2.4
	elif a.tor:
		ziel = Vector2(LANG - 0.9, tor_z + clampf(puck.y - tor_z, -1.0, 1.0))
		tempo = 3.6
		if puck.x > LANG - 3.5 and pv.length() < 6.0:
			ziel = puck
	else:
		ziel = puck + Vector2(0.75, 0) if a.p.x > puck.x else puck + Vector2(1.4, 1.5 * (1.0 if a.p.y > puck.y else -1.0))
		if i > 1 and i % 2 == 0:   # der zweite Feldspieler hält sich zurück
			ziel = ziel.lerp(Vector2(4.0, -puck.y * 0.6), 0.55)
	a.v = (a.v as Vector2).move_toward((ziel - a.p).limit_length(1.0) * tempo, dt * (11.0 if i != sitzt else 5.0))
	a.p = (a.p + a.v * dt).clamp(Vector2(-LANG + 0.6, -BREIT + 0.5), Vector2(LANG - 0.5, BREIT - 0.5))
	if i == sitzt:
		puck = a.p
		pv = a.v
		return
	if a.p.distance_to(puck) < 0.95:
		if a.cd <= 0.0:
			a.cd = randf_range(0.9, 1.5)
			var auf := Vector2(-LANG, randf_range(-2.0, 2.0)) - puck
			if a.tor:
				auf = Vector2(-1.0, randf_range(-1.0, 1.0))
			pv = auf.normalized() * (randf_range(6.0, 9.5) if a.p.x < 2.0 or a.tor else randf_range(4.0, 6.0))
		else:
			schieben(a.p, a.v)


func _aufstellen() -> void:
	puck = Vector2.ZERO
	pv = Vector2(randf_range(-0.5, 0.5), randf_range(-1.5, 1.5))
	sitzt = -1
	tor_weg = 0.0
	vorher = {}
	for i in pings.size():
		pings[i].p = Vector2(LANG - 0.9, 0) if i == 0 else Vector2(3.0 + 1.2 * i, 2.2 * (1.0 if i % 2 else -1.0))
		pings[i].v = Vector2.ZERO


func los() -> void:
	tore = [0, 0]
	spielzeit = 0.0
	trick_t = 14.0
	pings = []
	for i in clampi(spieler.size() + 1, 2, 4):
		pings.append({"p": Vector2.ZERO, "v": Vector2.ZERO, "tor": i == 0, "cd": 0.0})
	_aufstellen()
	setze("bully", spieler, [0, 0, pings.size(), -1])


## Ein Tor ist gefallen. wer: 0 ihr, 1 sie
func _tor(wer: int) -> void:
	tore[wer] += 1
	if tore[wer] >= BIS_TORE:
		_schluss()
	else:
		setze("tor", spieler, [tore[0], tore[1], pings.size(), wer])


func _schluss() -> void:
	var h: Dictionary = weiss("hockey", {}).duplicate()
	var sieg: bool = tore[0] > tore[1]
	h["n" if sieg else "v"] = int(h.get("n" if sieg else "v", 0)) + 1
	if sieg:
		h["r"] = maxi(int(h.get("r", 0)), tore[0] - tore[1])
	merken("hockey", h)
	for s in spieler:
		lohn(s, "hockey", 5.0 if sieg else 2.0, "Gewonnen! Die Pinguine reden nie wieder mit euch. Bis morgen." if sieg else "Verloren. Gegen Vögel, die nicht fliegen können.")
	setze("ende", spieler, [tore[0], tore[1], pings.size(), 0 if sieg else 1])


func host(delta: float) -> void:
	match phase:
		"bully":
			if uhr > 2.6:
				setze("lauf", spieler, [tore[0], tore[1], pings.size(), -1])
		"tor":
			if uhr > 3.2:
				_aufstellen()
				setze("bully", spieler, [tore[0], tore[1], pings.size(), -1])
		"ende":
			if uhr > 10.0:
				setze("", [], [])
		"lauf":
			_lauf(delta)
	if phase in ["bully", "lauf"]:
		send_t -= delta
		if send_t <= 0.0:
			send_t = 0.066
			var a := PackedFloat32Array([puck.x, puck.y, pv.x, pv.y, tor_z, sitzt])
			for x in pings:
				a.append_array(PackedFloat32Array([x.p.x, x.p.y, x.v.x, x.v.y]))
			eis_fx.rpc(a)


func _lauf(delta: float) -> void:
	spielzeit += delta
	if spielzeit > ZEIT and tore[0] != tore[1]:   # Gleichstand: das nächste Tor entscheidet
		_schluss()
		return
	trick_t -= delta
	if trick_t <= 0.0:
		trick_t = randf_range(13.0, 20.0)
		_trick(0 if tore[0] > tore[1] else 1)
	tor_weg = maxf(0.0, tor_weg - delta)
	tor_z = move_toward(tor_z, 3.0 if tor_weg > 0.0 else 0.0, delta * 3.0)
	if sitzt >= 0:
		sitz_t -= delta
		if sitz_t <= 0.0:
			_aufstehen()
	for s in spieler:
		var p = main._player(s)
		if p == null:
			continue
		var l: Vector3 = node_ort(p.global_position)
		var o := Vector2(l.x, l.z)
		var t: Vector2 = (o - vorher.get(s, o)) / maxf(delta, 0.001)
		vorher[s] = o
		if t.length() > 16.0:
			t = Vector2.ZERO
		if sitzt >= 0:
			if o.distance_to(pings[sitzt].p) < 1.15 and t.length() > 2.0:   # anrempeln hilft
				pings[sitzt].v = t.normalized() * 7.0
				_aufstehen()
			continue
		schieben(o, t)
		for a in pings:   # Pinguine lassen sich wegschubsen
			if a.p.distance_to(o) < 0.8:
				a.p += (a.p - o).normalized() * 3.0 * delta
	var rest := delta
	while rest > 0.0:
		var dt := minf(rest, 0.02)
		rest -= dt
		for i in pings.size():
			_ping_schritt(pings[i], dt, i)
		# der Schneemann im eigenen Tor
		goalie_z = move_toward(goalie_z, clampf(puck.y, -0.8, 0.8), dt * 0.9)
		if puck.x < -LANG + 1.5 and absf(puck.y - goalie_z) < 0.62 and pv.x < 0.0:
			pv.x *= -0.7
			puck.x = -LANG + 1.5
		var t := puck_schritt(dt)
		if t >= 0:
			_tor(t)
			return


## Ort im Spielfeld, auch wenn es beim Host nicht gebaut ist
func node_ort(p: Vector3) -> Vector3:
	return p - welt()


func _trick(art: int) -> void:
	if art == 0 and randf() < 0.6:
		tor_weg = 6.0
		trick_fx.rpc("tor", 0)
	elif pings.size() > 1 and sitzt < 0:
		sitzt = 1
		sitz_t = 6.0
		pings[1].p = puck.clamp(Vector2(-LANG + 1, -BREIT + 1), Vector2(LANG - 1, BREIT - 1))
		trick_fx.rpc("sitz", 1)


func _aufstehen() -> void:
	if sitzt < 0:
		return
	pv = Vector2(randf_range(-3, 5), randf_range(-3, 3))
	puck = (pings[sitzt].p + pv.normalized() * 1.0).clamp(Vector2(-LANG + 1, -BREIT + 1), Vector2(LANG - 1, BREIT - 1))
	trick_fx.rpc("auf", sitzt)
	sitzt = -1


@rpc("any_peer", "call_local", "reliable")
func req_schuss(yaw: float) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or phase != "lauf" or not s in spieler or p == null or not is_finite(yaw) or sitzt >= 0:
		return
	var jetzt := Time.get_ticks_msec()
	var l := node_ort(p.global_position)
	if jetzt - int(schuss_t.get(s, 0)) < 400 or Vector2(l.x, l.z).distance_to(puck) > 2.1:
		return
	schuss_t[s] = jetzt
	var ri := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	pv = Vector2(ri.x, ri.z).normalized() * 13.5
	trick_fx.rpc("schuss", s)


@rpc("authority", "call_remote", "unreliable_ordered")
func eis_fx(a: PackedFloat32Array) -> void:
	if a.size() < 6 or (a.size() - 6) % 4 != 0 or not Array(a).all(func(x): return is_finite(x)):
		return
	var o := Vector2(a[0], a[1])
	puck = o if o.distance_to(puck) > 3.0 else puck.lerp(o, 0.5)
	pv = Vector2(a[2], a[3])
	tor_z = a[4]
	sitzt = int(a[5])
	var n: int = (a.size() - 6) / 4
	while pings.size() < n:
		pings.append({"p": Vector2.ZERO, "v": Vector2.ZERO, "tor": pings.is_empty(), "cd": 0.0})
	for i in n:
		var q := Vector2(a[6 + i * 4], a[7 + i * 4])
		pings[i].p = q if q.distance_to(pings[i].p) > 2.5 else (pings[i].p as Vector2).lerp(q, 0.5)
		pings[i].v = Vector2(a[8 + i * 4], a[9 + i * 4])


@rpc("authority", "call_local", "reliable")
func trick_fx(was: String, i: int) -> void:
	if headless or node == null:
		return
	match was:
		"schuss":
			ton("klack", Vector3(puck.x, 0.3, puck.y), 2.0, 0.8)
			main.chips(welt(Vector3(puck.x, 0.2, puck.y)), Color(0.9, 0.97, 1.0), 10)
		"tor":
			ton("quiek", Vector3(LANG, 1, 0), 2.0, 0.7)
			rede(figs[0].n, 1.6, "Welches Tor? Das stand IMMER hier!", 4.0)
		"sitz":
			ton("st_kicher", Vector3(puck.x, 1, puck.y), 2.0, 1.4)
			if i < figs.size():
				rede(figs[i].n, 1.5, "Puck? Welcher Puck? Ich sitze hier nur.", 4.0)
		"auf":
			if i < figs.size():
				ton("quiek", figs[i].n.position, 2.0, 1.3)
				rede(figs[i].n, 1.5, "FOUL! Man stört keinen sitzenden Pinguin!", 3.5)


# ---------------------------------------------------------------- Alle

func neu(war: String) -> void:
	if d.size() == 4:
		tore = [int(d[0]), int(d[1])]
	_tafel()
	if node == null or headless:
		return
	if phase == "":
		_schlaeger_weg()
		_figuren(2)
		_ruhe()
		tor_z = 0.0
		sitzt = -1
		return
	if d.size() == 4:
		_figuren(int(d[2]))
	if phase == "bully":
		sitzt = -1
		tor_z = 0.0
		if bin_dabei():
			var i := spieler.find(ich_id())
			hinstellen(Vector3(-2.4 - 1.4 * (i / 2), 0.05, [0.0, -2.0, 2.0, 0.0][i % 4]), Vector3(LANG, 0, 0))
			if war == "warte":
				main.notify_local("Schieb den Puck vor dir her und schieß ins rechte Tor, da wo die Pinguine stehen!")
		ton("trillerpfeife", Vector3.ZERO, -4.0)
	elif phase == "tor":
		var wir: bool = int(d[3]) == 0
		main.confetti_at(welt(Vector3(LANG if wir else -LANG, 2.0, 0)))
		ton("applaus" if wir else "hupe", Vector3.ZERO, 0.0)
		main.float_text(welt(Vector3(0, 3.4, 0)), tr("TOOOR!") if wir else tr("Tor für die Pinguine!"), Color(1, 0.85, 0.35) if wir else Color(1, 0.6, 0.5), 110)
		rede(figs[randi() % figs.size()].n, 1.6, (TOR_IHR if wir else TOR_WIR).pick_random(), 3.6)
	elif phase == "ende":
		_schlaeger_weg()
		var sieg: bool = int(d[3]) == 0
		if sieg:
			main.play_fanfare()
		var l := (VERLOREN if sieg else GEWONNEN).duplicate()
		l.shuffle()
		for i in mini(figs.size(), l.size()):
			var fig: Node3D = figs[i].n
			var t: String = l[i]
			get_tree().create_timer(0.6 + 2.2 * i).timeout.connect(func():
				if is_instance_valid(fig):
					rede(fig, 1.6, t, 3.6))


func _schlaeger_weg() -> void:
	for s in schlaeger:
		if is_instance_valid(schlaeger[s]):
			schlaeger[s].queue_free()
	schlaeger = {}


func bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if not multiplayer.is_server() and phase == "lauf":
		puck_schritt(delta)
		for a in pings:
			a.p += a.v * delta
	if phase == "" and not nah(45.0):
		return
	tor_n.position.z = tor_z
	goalie_z = goalie_z if multiplayer.is_server() else move_toward(goalie_z, clampf(puck.y, -0.8, 0.8), delta * 0.9)
	goalie.position.z = goalie_z if phase != "" else 0.0
	goalie.rotation.z = 0.1 * sin(t * 2.0)
	puck_n.position = Vector3(puck.x, 0.03, puck.y) if phase != "" else Vector3(0, 0.03, 0)
	puck_n.visible = sitzt < 0
	for i in mini(figs.size(), pings.size()):
		_fig(figs[i], pings[i], i, delta, t)
	if phase in ["bully", "lauf", "tor"]:
		for s in spieler:
			var p = main._player(s)
			if p == null:
				continue
			if not schlaeger.has(s) or not is_instance_valid(schlaeger[s]):
				schlaeger[s] = modell("w_schlaeger", Vector3(0, -0.45, -0.05), p.arm_r, 1.25)
			var haut: float = clampf(1.0 - (Time.get_ticks_msec() - int(schuss_t.get(s, -9999))) / 300.0, 0.0, 1.0)
			p.arm_r.rotation = Vector3(0.55 + 1.1 * haut, 0, 0.1)
			p.arm_l.rotation = Vector3(0.5 + 0.9 * haut, 0, -0.2)
		if bin_dabei():
			_in_der_bande()
	satz_t -= delta
	if phase == "" and satz_t < 0.0:
		satz_t = randf_range(12.0, 20.0)
		if nah(13.0):
			rede(figs[1].n, 1.5, ["Na, Großer? Angst vor kurzen Beinen?", "Wir haben noch nie verloren. Außer die Male.", "Trau dich! Wir schummeln heute fast gar nicht!"].pick_random(), 4.0)
	tafel(bin_dabei() and phase != "", 560.0, 100.0)


func frei() -> bool:
	return true


## Während des Spiels bleibt man in der Bande
func _in_der_bande() -> void:
	var lp = main.local_player
	var l := node_ort(lp.global_position)
	var x := clampf(l.x, -LANG + 0.5, LANG - 0.5)
	var z := clampf(l.z, -BREIT + 0.45, BREIT - 0.45)
	if x != l.x or z != l.z:
		lp.global_position += Vector3(x - l.x, 0, z - l.z)
	lp.global_position.y = minf(lp.global_position.y, 4.0)


func _fig(f: Dictionary, a: Dictionary, i: int, delta: float, t: float) -> void:
	var n: Node3D = f.n
	var o := Vector3(a.p.x, 0.03, a.p.y)
	var was := ""
	var sieg: bool = phase == "ende" and int(d[3]) == 0
	var tempo: float = a.v.length() if phase == "lauf" else 0.0
	f.stock.visible = true
	if phase == "ende":
		if sieg:   # jeder schmollt anders
			match i % 3:
				0:   # wirft den Schläger und tobt im Kreis
					f.stock.visible = uhr < 1.0
					if uhr > 1.0 and not f.has("wurf"):
						f["wurf"] = true
						_stock_fliegt(n)
					o += Vector3(cos(t * 5.0), 0, sin(t * 5.0)) * 0.9
					tempo = 5.0
				1:   # wirft sich auf den Bauch und trommelt
					was = "faul"
					o.y += 0.04 * absf(sin(t * 16.0))
				2:   # steht in der Ecke und dreht sich weg
					o = o.lerp(Vector3(LANG - 1.0, 0.03, BREIT - 1.0), smoothstep(0.0, 2.0, uhr))
					n.rotation.y = lerp_angle(n.rotation.y, -PI * 0.75, minf(1.0, delta * 4.0))
		else:
			was = "freude"
	elif phase == "tor":
		was = "freude" if int(d[3]) == 1 else ""
	if phase != "ende":
		f.erase("wurf")
	if i == sitzt:
		was = "freude"
	n.position = n.position.lerp(o, minf(1.0, delta * 18.0))
	var ri: Vector2 = a.v if a.v.length() > 0.6 else puck - a.p
	if not (sieg and i % 3 == 2) and phase != "":
		if sieg and i % 3 == 0:
			ri = Vector2(-sin(t * 5.0), cos(t * 5.0))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-ri.x, -ri.y), minf(1.0, delta * 9.0))
	n.bewegen(delta, tempo, was)
	f.stock.rotation.x = 0.8 * maxf(0.0, sin(clampf(a.cd, 0.0, 1.0) * PI)) if phase == "lauf" else 0.0


func _stock_fliegt(n: Node3D) -> void:
	var st := modell("w_schlaeger", n.position + Vector3(0, 1, 0), node, 0.9)
	var von := st.position
	var bis := Vector3(randf_range(-6, 2), 0.1, randf_range(-5, 5))
	var tw := st.create_tween()
	tw.tween_method(func(v: float):
		st.position = von.lerp(bis, v) + Vector3(0, sin(v * PI) * 4.0, 0)
		st.rotation = Vector3(v * 14.0, v * 9.0, 0), 0.0, 1.0, 1.1)
	tw.tween_callback(func(): ton("klack", bis, 2.0, 0.7))
	tw.tween_interval(5.0)
	tw.tween_callback(st.queue_free)
	ton("st_hng", n.position, 0.0, 1.5)


# ---------------------------------------------------------------- Taste

func taste() -> String:
	return "Schuss!" if phase == "lauf" and bin_dabei() and node else ""


func druck(an: bool) -> void:
	if an:
		schuss_t[ich_id()] = Time.get_ticks_msec() if not multiplayer.is_server() else schuss_t.get(ich_id(), 0)
		req_schuss.rpc_id(1, main.local_player.yaw)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	if phase == "warte":
		schrift(c, tr("Eishockey: %d von 4 dabei") % spieler.size(), Vector2(0, 46), 27, gold, g.x, mitte)
		schrift(c, tr("Die Pinguine üben schon das Schimpfen."), Vector2(0, 82), 20, creme, g.x, mitte)
		return
	schrift(c, tr("IHR  %d : %d  PINGUINE") % [tore[0], tore[1]], Vector2(0, 48), 34, gold, g.x, mitte)
	var unten := tr("Wer zuerst drei Tore hat")
	if phase == "bully":
		unten = tr("Gleich ist Anpfiff ...")
	elif phase == "ende":
		unten = tr("Gewonnen! Hört ihr sie schmollen?") if int(d[3]) == 0 else tr("Verloren. Sie werden es nie vergessen.")
	elif sitzt >= 0:
		unten = tr("Er sitzt auf dem Puck! Rempel ihn an!")
	elif absf(tor_z) > 0.5:
		unten = tr("Sie haben ihr Tor verschoben!")
	if not main.mobile and phase in ["bully", "lauf"]:
		unten += "  ·  " + tr("Esc: Aufhören")
	schrift(c, unten, Vector2(0, 84), 20, creme, g.x, mitte)


func target(_p: Vector3) -> Array:
	if node == null or not phase in ["", "warte"] or bin_dabei() or main.fish_state != "" or not fk.eisangeln.target(_p).is_empty():
		return []
	return ["spiel"] if fk.schaut(welt(Vector3(0, 1.0, 0)), 9.0, 0.55) or fk.schaut(welt(Vector3(0, 2.0, -BREIT - 0.9)), 6.0, 0.6) or fk.schaut(welt(Vector3(-LANG, 1.0, 0)), 5.0, 0.6) or fk.schaut(welt(Vector3(0, 0.8, BREIT)), 6.0, 0.6) else []


func prompt(_t: Array) -> String:
	return "[E] Eishockey gegen Pinguine" if phase == "" else "[E] Mitspielen: Eishockey"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var alt := [puck, pv, pings, tore, sitzt, tor_z, goalie_z]
	sitzt = -1
	tor_z = 0.0
	puck = Vector2.ZERO
	pv = Vector2(12, 0)
	var t := -1
	for i in 200:
		t = puck_schritt(0.02)
		if t >= 0:
			break
	if t != 0:
		f.append("eishockey: gerader Schuss geht nicht ins Tor (%d)" % t)
	puck = Vector2.ZERO
	pv = Vector2(9, 11)
	for i in 400:
		if puck_schritt(0.02) >= 0:   # über die Bande ins Tor, auch schön
			break
		if absf(puck.x) > LANG or absf(puck.y) > BREIT:
			f.append("eishockey: der Puck verlässt das Feld")
			break
	# ohne Gegenwehr treffen die Pinguine irgendwann, aber nicht sofort
	seed(3)
	pings = [{"p": Vector2.ZERO, "v": Vector2.ZERO, "tor": true, "cd": 0.0}, {"p": Vector2.ZERO, "v": Vector2.ZERO, "tor": false, "cd": 0.0}]
	_aufstellen()
	var zeit := 0.0
	t = -1
	while t < 0 and zeit < 120.0:
		for i in 2:
			_ping_schritt(pings[i], 0.02, i)
		goalie_z = move_toward(goalie_z, clampf(puck.y, -0.8, 0.8), 0.018)
		if puck.x < -LANG + 1.5 and absf(puck.y - goalie_z) < 0.62 and pv.x < 0.0:
			pv.x *= -0.7
			puck.x = -LANG + 1.5
		t = puck_schritt(0.02)
		zeit += 0.02
	randomize()
	print("EISHOCKEY Pinguine allein: Tor %d nach %.0f s" % [t, zeit])
	if t != 1 or zeit < 1.5:
		f.append("eishockey: Pinguine spielen falsch (%d nach %.1f s)" % [t, zeit])
	for e in [Vector2(LANG, BREIT), Vector2(-LANG, BREIT), Vector2(LANG, -BREIT), Vector2(-LANG, -BREIT)]:
		if (ort + Vector3(e.x, 0, e.y)).distance_to(fk.wintertal.SEE) > fk.wintertal.SEE_R - 0.5:
			f.append("eishockey: das Feld ragt aus dem See")
	puck = alt[0]
	pv = alt[1]
	pings = alt[2]
	tore = alt[3]
	sitzt = alt[4]
	tor_z = alt[5]
	goalie_z = alt[6]
	return f


func posen() -> void:
	var spiel := func(ph: String, dd: Array):
		main.ui_root.visible = true
		tore = [dd[0], dd[1]]
		stand("bully", [1], [dd[0], dd[1], 2, -1], 0.0)
		pings = [{"p": Vector2(LANG - 0.9, 0), "v": Vector2.ZERO, "tor": true, "cd": 0.0}, {"p": Vector2(2.6, 1.0), "v": Vector2(-3, 0), "tor": false, "cd": 0.0}]
		puck = Vector2(0.6, 0.4)
		stand(ph, [1], dd, 0.0)
	bild_pose("hockey_spiel", Vector3(-4.5, 0.05, -1.5), Vector3(4, 0, 0.6), 0.0, func():
		spiel.call("lauf", [1, 0, 2, -1])
		main._pose(welt(Vector3(-2.2, 0.05, 0.2)), welt(Vector3(6, 0, 0.4)), 0.0), 0.5)
	bild_pose("hockey_sieg", Vector3(-1.5, 0.05, 1.5), Vector3(6, 0, 0.6), 0.0, func():
		spiel.call("ende", [3, 1, 2, 0]), 2.4)
	bild_pose("hockey_ruhe", Vector3(-2.0, 0.05, BREIT + 3.4), Vector3(1, 0, 0), 0.03)
