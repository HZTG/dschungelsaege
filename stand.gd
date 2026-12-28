extends RefCounted
## Zwei Geschicklichkeits-Spiele, die auf Steam (plattform.harmlos) dort stehen, wo die Freunde Glücksrad und Würfeltisch haben:
## - DOSEN (Platz vom Glücksrad): sechs Dosen fahren auf einem Wagen hin und her, drei Kokosnüsse. Geworfen wird dorthin, wo die Kamera hinschaut.
## - TURM (Tisch in der Glücks-Halle): ein Balken schwingt am Kran, [E] lässt ihn los. Was übersteht, wird abgesägt. Acht Balken sind der ganze Turm.
## Kein Einsatz, kein Zufall. Die erste Runde am Tag hat einen Preis (spiel.gratis wie bei Rad und Würfeln), danach geht es um den Spaß.
## Netz: der Spieler schickt nur, WO er getroffen hat (sein Bild zählt), der Host rechnet und sagt es allen. Der Host kann das in beiden Fassungen.

const GLB := "res://models/harmlos_stand.glb"   # art/harmlos_stand.py
enum {DOSEN, TURM}
const KEY := ["rad", "wuerfel"]     # Tagesgrenze: dieselbe wie bei Rad und Würfeltisch
const PAUSE := 20.0                 # so lange darf ein Zug dauern, dann ist der Platz wieder frei

const WUERFE := 3
const DOSE := [Vector2(-0.28, 0.14), Vector2(0, 0.14), Vector2(0.28, 0.14), Vector2(-0.14, 0.42), Vector2(0.14, 0.42), Vector2(0, 0.7)]
const STEHT_AUF := {3: [0, 1], 4: [1, 2], 5: [3, 4]}
const TREFF := Vector2(0.22, 0.23)  # halbe Dose plus halbe Kokosnuss
const WAGEN := Vector3(0, 1.2, 0.35)
const FAHRT := 0.72
const FLUG := 0.45

const ZIEL_N := 8
const WILLI_N := 5                  # so hoch baut Willi
const BREIT := 0.9
const GENAU := 0.045
const HOCH := 0.12
const PLATTE := 0.92
const SCHWUNG := 0.62

var main: Node
var sp: Node                        # spiel.gd
var da := false                     # nur auf Steam aufgebaut
var host_st := [{}, {}]             # Host: laufende Runde je Spiel
var lauf := [{}, {}]                # jeder Rechner: was er zeigt {peer, t, n, ...}
var warten := [[], []]              # Host: wer hat sich angestellt
var gestellt := [false, false]      # ich habe mich angestellt
var leer_ab := [0.0, 0.0]           # nach der Runde aufräumen
# Dosen
var bude: Node3D
var wagen: Node3D
var dosen: Array = []
var ring: MeshInstance3D
var nuss: MeshInstance3D
# Turm
var balken: Array = []              # 0..7 liegen, 8 schwingt, 9 ist das abgesägte Stück
var kran: Node3D
var seil: Node3D


# ---------------------------------------------------------------- Regeln (ohne Welt)

## Welche Dosen stehen nach dem Treffer bei p noch (Bit je Dose)
static func umwerfen(stehen: int, p: Vector2) -> int:
	for i in DOSE.size():
		var d: Vector2 = (p - DOSE[i]).abs()
		if d.x < TREFF.x and d.y < TREFF.y:
			stehen &= ~(1 << i)
	for i in STEHT_AUF:   # von unten nach oben: ohne Halt fällt auch die darüber
		for u in STEHT_AUF[i]:
			if stehen & (1 << u) == 0:
				stehen &= ~(1 << i)
	return stehen


static func gefallen(stehen: int) -> int:
	var n := 0
	for i in DOSE.size():
		n += 1 - (stehen >> i & 1)
	return n


## Balken der Breite b fällt bei x auf einen mit Mitte m: [neue Mitte, neue Breite], Breite 0 = daneben
static func auflegen(m: float, b: float, x: float) -> Array:
	var d := x - m
	if absf(d) < GENAU:
		return [m, b]
	var rest := b - absf(d)
	return [m + d * 0.5, rest] if rest > 0.05 else [x, 0.0]


static func wagen_x(t: float) -> float:
	return FAHRT * sin(t * 1.5)


static func schwung_x(n: int, t: float) -> float:
	return -cos(maxf(t, 0.0) * (1.9 + 0.15 * n)) * SCHWUNG * (1.0 if n % 2 == 0 else -1.0)


# ---------------------------------------------------------------- Host

func _dabei(k: int, peer: int) -> bool:
	if k == TURM:
		return sp._nah(peer)
	var p = main._player(peer)
	return p != null and main._flat(p.global_position).distance_to(main._flat(main.station_pos.rad)) < 9.0


## Ein Druck auf [E]: startet die Runde oder ist der nächste Zug. wert: Treffpunkt am Wagen oder Balken-Mitte (x)
func zug(k: int, peer: int, wert: Vector2) -> void:
	if k < 0 or k > 1 or not wert.is_finite() or not _dabei(k, peer) or (k == DOSEN and main.unlocked_zone < 2):
		return
	aufpassen()
	var r: Dictionary = host_st[k]
	if r.is_empty():
		r = {"peer": peer, "preis": sp.gratis(peer, KEY[k]), "bis": 0.0, "stehen": 63, "n": 0, "m": 0.0, "b": BREIT}
		host_st[k] = r
		if r.preis:
			sp.gratis_weg(peer, KEY[k])
		_senden(k, 0, [])
	elif r.peer != peer:
		if not peer in warten[k]:
			warten[k].append(peer)
		main._tell(peer, "Gleich bist du dran. %s spielt noch." % main._pname(r.peer))
		return
	elif k == DOSEN:
		r.stehen = umwerfen(r.stehen, wert.clamp(Vector2(-3, -1.5), Vector2(3, 3)))
		r.n += 1
		_senden(k, 1, [clampf(wert.x, -3, 3), clampf(wert.y, -1.5, 3), r.stehen, r.n])
		if r.stehen == 0 or r.n >= WUERFE:
			_ende(k)
	else:
		var x := clampf(wert.x, -SCHWUNG, SCHWUNG)
		var neu := auflegen(r.m, r.b, x) if r.n > 0 else [x, BREIT]
		_senden(k, 1, [x, neu[0], neu[1], r.n])
		if neu[1] > 0.0:
			r.m = neu[0]
			r.b = neu[1]
			r.n += 1
		if neu[1] == 0.0 or r.n >= ZIEL_N:
			_ende(k)
	r.bis = Time.get_ticks_msec() / 1000.0 + PAUSE


func _senden(k: int, art: int, d: Array) -> void:
	sp.stand_fx.rpc(k, host_st[k].peer, art, PackedFloat32Array(d), "")


## Host: wer weggeht oder einschläft, macht den Platz frei. Was er geschafft hat, zählt.
func aufpassen() -> void:
	for k in 2:
		var r: Dictionary = host_st[k]
		if not r.is_empty() and r.bis > 0.0 and (Time.get_ticks_msec() / 1000.0 > r.bis or not _dabei(k, r.peer)):
			_ende(k)


func _ende(k: int) -> void:
	var r: Dictionary = host_st[k]
	var txt := ""
	if main._player(r.peer) != null:
		txt = _dosen_preis(r) if k == DOSEN else _turm_preis(r)
	sp.stand_fx.rpc(k, r.peer, 2, PackedFloat32Array(), txt)
	host_st[k] = {}
	while not warten[k].is_empty():
		var s: int = warten[k].pop_front()
		if s != r.peer and _dabei(k, s):
			main._tell(s, "Du bist als Nächster dran. Gleich geht es los!")
			break
	main._send_team(0, "Dosenwerfen (%s): %s" % [main._pname(r.peer), txt] if k == DOSEN and r.preis and txt != "" else "")


func _dosen_preis(r: Dictionary) -> String:
	var n := gefallen(r.stehen)
	if not r.preis:
		return "Alle sechs Dosen! Volltreffer!" if n == 6 else "%d von 6 Dosen. Noch eine Runde?" % n
	if n == 6:
		main._give(r.peer, "gold", 1)
		return "Alle sechs Dosen! Eine Goldene Frucht!"
	if n >= 4:
		main._give(r.peer, "kokos", 2)
		main._give(r.peer, "melone", 2)
		return "%d Dosen: 2 Kokosnüsse und 2 Melonen!" % n
	if n > 0:
		var g: float = main.spin_cost()
		main.money += g
		return "Dosen getroffen: %d. Du bekommst %s Geld!" % [n, main.fmt(g)]
	main.funktionen.pech.reinfall(r.peer)
	return "Keine Dose getroffen. Morgen gibt es wieder einen Preis!"


func _turm_preis(r: Dictionary) -> String:
	var n: int = r.n
	if not r.preis:
		return "Der ganze Turm steht! Willi staunt!" if n >= ZIEL_N else "Dein Turm hat %d Balken. Noch eine Runde?" % n
	if n >= WILLI_N:
		main._give(r.peer, "gold", 2 if n >= ZIEL_N else 1)
		return "Der ganze Turm steht: 2 Goldfrüchte!" if n >= ZIEL_N else "%d Balken, höher als Willi: eine Goldfrucht!" % n
	main._give(r.peer, "banane", 1)
	return "Dein Turm hat %d Balken. Zum Trost eine Banane." % n


# ---------------------------------------------------------------- Bauen (nur Steam)

func _mi(teil: String, parent: Node3D, p := Vector3.ZERO) -> MeshInstance3D:
	return sp._mi(teil, parent, p, GLB)


func _fest(parent: Node3D, gr: Vector3, p: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = gr
	cs.shape = bx
	cs.position = p
	sb.add_child(cs)
	parent.add_child(sb)


func bude_bauen(st: Node3D) -> void:
	da = true
	bude = st
	_fest(st, Vector3(2.8, 1.1, 1.8), Vector3(0, 0.55, 0))
	if sp.headless:
		return
	main._hide_meshes(st, [])
	_mi("Bude", st)
	wagen = _mi("Wagen", st, WAGEN)
	for i in DOSE.size():
		dosen.append(_mi("Dose%d" % (i % 2), wagen))
	ring = _mi("Ziel", st)
	nuss = _mi("Kokosnuss", st)
	sp._schrift("DOSENWERFEN", st, Vector3(0, 3.02, -1.08), 46, Color(1, 0.96, 0.85))
	_aufraeumen(DOSEN)


func turm_bauen(tisch: Node3D) -> void:
	for s in [-1, 1]:
		_fest(tisch, Vector3(0.16, 2.4, 0.16), Vector3(s * 1.12, 1.2, 0))
	if sp.headless:
		return
	_mi("TurmTisch", tisch)
	sp._mi("Hocker", tisch, Vector3(0, 0, -1.25))
	kran = _mi("KranHaken", tisch, Vector3(0, 2.3, 0))
	seil = _mi("Seil", tisch)
	for i in ZIEL_N + 2:
		balken.append(_mi("Balken%d" % (i % 2), tisch))
	_aufraeumen(TURM)


func _aufraeumen(k: int) -> void:
	lauf[k] = {}
	leer_ab[k] = 0.0
	gestellt[k] = false
	if k == DOSEN and wagen:
		ring.visible = false
		nuss.visible = false
		for i in dosen.size():
			_stopp(dosen[i])
			dosen[i].visible = true
			dosen[i].transform = Transform3D(Basis(), Vector3(DOSE[i].x, DOSE[i].y - 0.14, 0))
	elif k == TURM and kran:
		for b in balken:
			_stopp(b)
			b.visible = false
		kran.position.x = 0.0
		_seil(0.0, 1.9)


func _stopp(n: Node3D) -> void:
	if n.has_meta("tw") and n.get_meta("tw").is_valid():
		n.get_meta("tw").kill()


func _tw(n: Node3D) -> Tween:
	_stopp(n)
	var tw := n.create_tween()
	n.set_meta("tw", tw)
	return tw


func _seil(x: float, unten: float) -> void:
	seil.position = Vector3(x, unten, 0)
	seil.scale.y = maxf(2.24 - unten, 0.05)


# ---------------------------------------------------------------- Spieler

func meins(k: int) -> bool:
	return int(lauf[k].get("peer", 0)) == main._my_id()


## Wohin zeigt die Kamera auf der Fläche der Dosen (in der Bude gemessen)? INF = woanders hin
func ziel() -> Vector2:
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null or bude == null:
		return Vector2.INF
	var inv := bude.global_transform.affine_inverse()
	var o: Vector3 = inv * cam.global_position
	var r: Vector3 = inv.basis * -cam.global_basis.z
	if r.z < 0.2 or o.z > -1.0:   # nur von vorn
		return Vector2.INF
	var p := o + r * ((WAGEN.z - o.z) / r.z)
	return Vector2(p.x, p.y) if absf(p.x) < 1.7 and p.y > 0.7 and p.y < 2.9 else Vector2.INF


func prompt(k: int) -> String:
	var l: Dictionary = lauf[k]
	if not l.is_empty():
		if leer_ab[k] > 0.0 or l.get("wart", 0.0) > 0.0:
			return "Gleich geht es weiter"
		if not meins(k):
			return "Gleich bist du dran. %s spielt noch." % main._pname(l.peer) if gestellt[k] else "[E] Anstellen, %s ist gerade dran" % main._pname(l.peer)
		if k == TURM:
			return "[E] Loslassen, wenn der Balken genau darüber hängt!"
		if ziel() == Vector2.INF:
			return "Stell dich vor die Bude und schau zu den Dosen"
		return "[E] Werfen! Noch %d Kokosnüsse" % (WUERFE - l.n) if l.n < WUERFE - 1 else "[E] Werfen! Die letzte Kokosnuss"
	var preis: bool = sp.gratis(main._my_id(), KEY[k])
	if k == DOSEN:
		return "[E] Dosenwerfen: heute mit Preis!" if preis else "[E] Dosenwerfen, nur zum Spaß"
	return "[E] Balken-Turm bauen: heute mit Preis!" if preis else "[E] Balken-Turm bauen, um die Ehre"


func druecken(k: int) -> void:
	if not prompt(k).begins_with("[E]"):
		return
	var l: Dictionary = lauf[k]
	var w := Vector2.ZERO
	if not l.is_empty() and not meins(k):
		gestellt[k] = true
	elif not l.is_empty():
		l.wart = 1.0   # bis der Host antwortet
		if k == DOSEN:
			w = ziel() - Vector2(wagen_x(l.t + FLUG), WAGEN.y)
		else:
			w.x = schwung_x(l.n, l.t)
	sp.req_stand.rpc_id(1, k, w)


# ---------------------------------------------------------------- Bild und Klang (alle)

func fx(k: int, peer: int, art: int, d: PackedFloat32Array, txt: String) -> void:
	if sp.headless:
		return
	var ort: Node3D = main.station_nodes.rad if k == DOSEN else sp.tisch
	var oben: Vector3 = ort.global_position + Vector3(0, 2.5, 0)
	var ich: bool = peer == main._my_id()
	if art == 2:
		if txt != "":
			ort.create_tween().tween_callback(_schluss.bind(k, oben, txt, ich)).set_delay(FLUG + 0.4)
		if da:
			leer_ab[k] = 3.5
		return
	if not da:   # Freunde haben hier Rad und Würfel und sehen nur das Ergebnis
		return
	if art == 0:
		_aufraeumen(k)
		lauf[k] = {"peer": peer, "t": -0.3, "n": 0, "wart": 0.0, "m": 0.0, "b": BREIT}
		main.play_sfx("glocke", oben, -4.0, 1.2)
		if k == TURM and main.kurs and not sp.willi.is_empty():
			main.kurs.rufen(sp.willi, "Ich schaffe %d Balken. Und du?" % (WILLI_N - 1))
		if ich:
			main.notify_local("Drei Kokosnüsse! Ziele mit der Kamera und wirf ein Stück voraus, denn der Wagen fährt." if k == DOSEN else "Lass den Balken los, wenn er genau über dem Turm hängt. Was übersteht, wird abgesägt!")
		return
	if lauf[k].is_empty() or d.size() < 4:
		return
	if k == DOSEN:
		_wurf(peer, Vector2(d[0], d[1]), int(d[2]), int(d[3]))
	else:
		_balken(d[0], d[1], d[2], int(d[3]))


func _schluss(k: int, oben: Vector3, txt: String, ich: bool) -> void:
	var gut: bool = "sechs" in txt or "ganze" in txt or "Goldfrucht" in txt
	main.float_text(oben, txt, Color(1, 0.85, 0.3) if gut else Color(0.95, 0.95, 0.95), 48)
	if gut:
		main.confetti_at(oben)
		main.play_sfx("coin", oben, 0.0, 1.0)
	if da and k == TURM and main.kurs and not sp.willi.is_empty():
		main.kurs.rufen(sp.willi, "Donnerwetter, ist der hoch!" if gut else "Hehe! Meiner war höher.")
	if ich:
		main.notify_local(txt)


func _wurf(peer: int, p: Vector2, stehen: int, n: int) -> void:
	var l: Dictionary = lauf[DOSEN]
	l.n = n
	l.wart = FLUG + 0.25
	var ende := Vector3(p.x + wagen_x(l.t + FLUG), p.y + WAGEN.y, WAGEN.z - 0.1)
	var wer = main._player(peer)
	var start: Vector3 = bude.to_local(wer.global_position + Vector3(0, 1.6, 0)) if wer else Vector3(0, 1.6, -3)
	nuss.visible = true
	var tw := _tw(nuss)
	tw.tween_method(func(t: float):
		nuss.position = start.lerp(ende, t) + Vector3(0, sin(t * PI) * 0.35, 0)
		nuss.rotation.x = t * 9.0, 0.0, 1.0, FLUG)
	tw.tween_callback(_einschlag.bind(ende, stehen))
	tw.tween_property(nuss, "position", ende + Vector3(0, -0.5, -0.35), 0.25).set_ease(Tween.EASE_IN)
	tw.tween_callback(nuss.hide)
	main.play_sfx("wusch", bude.to_global(start), -4.0, 1.0)


func _einschlag(ende: Vector3, stehen: int) -> void:
	var getroffen := 0
	for i in dosen.size():
		var o: MeshInstance3D = dosen[i]
		if stehen & (1 << i) or not o.visible or o.has_meta("weg"):
			continue
		getroffen += 1
		var von := o.position
		var hin := Vector3(von.x * 1.6 + randf_range(-0.2, 0.2), -1.0, 0.42)
		o.set_meta("weg", true)
		var tw := _tw(o)
		tw.tween_method(func(t: float):
			o.position = Vector3(lerpf(von.x, hin.x, t), von.y + 0.5 * t - (von.y + 1.5) * t * t, lerpf(von.z, hin.z, minf(t * 2.0, 1.0)))
			o.rotation = Vector3(t * 6.0, 0, t * (5.0 if i % 2 else -5.0)), 0.0, 1.0, 0.6 + i * 0.03)
		tw.tween_callback(func():
			o.visible = false
			o.remove_meta("weg"))
	var p := bude.to_global(ende)
	if getroffen > 0:
		main.play_sfx("klack", p, 2.0, 0.7)
		main.play_sfx("klingel", p, -4.0, 0.7 + 0.1 * getroffen)
		main.float_text(p + Vector3(0, 0.7, 0), "%d Dosen!" % getroffen if getroffen > 1 else "Eine Dose!", Color(1, 0.9, 0.4), 44)
	else:
		main.play_sfx("holzblock", p, -6.0, 0.8)


func _balken(x: float, m: float, b: float, n: int) -> void:
	var l: Dictionary = lauf[TURM]
	var y := PLATTE + HOCH * n
	var o: Node3D = balken[n]
	var ganz: float = l.b
	l.wart = 0.0
	l.t = -0.35
	balken[8].visible = false
	o.visible = true
	o.transform = Transform3D(Basis().scaled(Vector3(ganz, 1, 1)), Vector3(x, y + 0.2, 0))
	var tw := _tw(o)
	var hier: Vector3 = sp.tisch.to_global(Vector3(m, y, 0))
	if b <= 0.0:
		var seite := signf(x - l.m)
		tw.tween_method(_kippen.bind(o, Vector3(x, y + 0.2, 0), seite, ganz), 0.0, 1.0, 0.6)
		tw.tween_callback(o.hide)
		main.play_sfx("plumps", hier, 0.0, 0.9)
		return
	tw.tween_property(o, "position:y", y, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		o.position.x = m
		o.scale.x = b
		main.play_sfx("holzblock", hier, 0.0, 0.8 + 0.06 * n)
		if n > 0 and is_equal_approx(b, ganz):
			main.float_text(hier + Vector3(0, 0.5, 0), "Genau!", Color(0.6, 1, 0.5), 48)
			main.play_sfx("klingel", hier, -4.0, 1.0 + 0.05 * n)
		elif n > 0:   # das Überstehende fällt ab
			var st: Node3D = balken[9]
			var s := signf(x - m)
			st.visible = true
			var tw2 := _tw(st)
			tw2.tween_method(_kippen.bind(st, Vector3(m + s * ganz * 0.5, y, 0), s, ganz - b), 0.0, 1.0, 0.55)
			tw2.tween_callback(st.hide)
			main.chips(hier + Vector3(s * b * 0.5, 0.06, 0), Color(0.9, 0.7, 0.4), 6))
	l.m = m
	l.b = b
	l.n = n + 1


func _kippen(t: float, o: Node3D, von: Vector3, seite: float, breit: float) -> void:
	o.transform = Transform3D(Basis(Vector3(0, 0, 1), -seite * t * 2.2) * Basis.from_scale(Vector3(breit, 1, 1)), von + Vector3(seite * t * 0.5, -1.4 * t * t, -0.3 * t))


func tick(delta: float) -> void:
	if main.multiplayer.is_server():
		aufpassen()
	if not da:
		return
	for k in 2:
		var l: Dictionary = lauf[k]
		if l.is_empty():
			continue
		l.t += delta
		l.wart = maxf(l.wart - delta, 0.0)
		if leer_ab[k] > 0.0:
			leer_ab[k] -= delta
			if leer_ab[k] <= 0.0:
				_aufraeumen(k)
				continue
		elif l.t > PAUSE + 10.0 and l.wart == 0.0 and k == TURM:   # Host weg oder Nachricht verloren
			_aufraeumen(k)
			continue
		if k == DOSEN:
			wagen.position.x = wagen_x(maxf(l.t, 0.0)) if leer_ab[k] <= 0.0 or l.wart > 0.0 else move_toward(wagen.position.x, 0.0, delta * 0.6)
			var z := ziel() if meins(k) and leer_ab[k] <= 0.0 else Vector2.INF
			ring.visible = z != Vector2.INF
			if ring.visible:
				ring.position = Vector3(z.x, z.y, WAGEN.z - 0.2)
		elif l.n < ZIEL_N and leer_ab[k] <= 0.0:
			var y: float = PLATTE + HOCH * l.n + 0.2
			var s: Node3D = balken[8]
			if l.wart <= 0.0:
				kran.position.x = schwung_x(l.n, l.t)
			s.visible = l.t > -0.15
			s.transform = Transform3D(Basis().scaled(Vector3(l.b, 1, 1)), Vector3(kran.position.x, y, 0))
			_seil(kran.position.x, y + HOCH)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if umwerfen(63, Vector2(0, 0.14)) != 5 or umwerfen(63, Vector2(-0.14, 0.14)) != 4 or umwerfen(63, Vector2(2, 0)) != 63 or umwerfen(63, Vector2(0, 0.75)) != 31:
		f.append("stand dosen fallen")
	if gefallen(63) != 0 or gefallen(5) != 4 or gefallen(0) != 6:
		f.append("stand dosen zählen")
	if auflegen(0.0, 0.9, 0.03) != [0.0, 0.9] or auflegen(0.0, 0.9, 0.95)[1] != 0.0 or absf(auflegen(0.1, 0.5, 0.3)[1] - 0.3) > 0.001 or absf(auflegen(0.1, 0.5, 0.3)[0] - 0.2) > 0.001:
		f.append("stand balken")
	var p = main._player(1)
	if p == null:
		return f
	var alt := [p.global_position, main.prog.get("gratis"), main.money, main.inv.get(1, {}).duplicate(), main.unlocked_zone]
	main.unlocked_zone = maxi(2, main.unlocked_zone)
	main.prog.erase("gratis")
	main.inv[1] = {}
	p.global_position = main.station_pos.rad + Vector3(0, 0.1, -3)
	# Alle sechs mit zwei Würfen (links, rechts): Goldfrucht. Die zweite Runde am Tag gibt nichts mehr.
	for runde in 2:
		zug(DOSEN, 1, Vector2.ZERO)
		zug(DOSEN, 1, Vector2(-0.14, 0.14))
		zug(DOSEN, 1, Vector2(0.28, 0.14))
		if not host_st[DOSEN].is_empty() or int(main.inv[1].get("gold", 0)) != 1 or sp.gratis(1, "rad"):
			f.append("stand dosen preis %d %s" % [runde, main.inv[1]])
	main.prog.erase("gratis")
	zug(DOSEN, 1, Vector2.ZERO)
	zug(DOSEN, 99, Vector2.ZERO)   # Fremder stört nicht
	zug(DOSEN, 1, Vector2(NAN, 0))
	if int(host_st[DOSEN].get("n", -1)) != 0:
		f.append("stand dosen fremder zug")
	var geld: float = main.money
	for i in WUERFE:
		zug(DOSEN, 1, Vector2(9, 9))
	if not host_st[DOSEN].is_empty() or main.money != geld:
		f.append("stand dosen daneben")
	# Turm: acht genaue Balken sind zwei Goldfrüchte, ein Fehlgriff beendet die Runde
	if sp.tisch and sp.tisch.is_inside_tree():
		p.global_position = sp.tisch.global_position + Vector3(0, 0.1, -1.5)
		main.inv[1] = {}
		for i in ZIEL_N + 1:
			zug(TURM, 1, Vector2.ZERO)
		if not host_st[TURM].is_empty() or int(main.inv[1].get("gold", 0)) != 2:
			f.append("stand turm preis %s" % main.inv[1])
		zug(TURM, 1, Vector2.ZERO)
		zug(TURM, 1, Vector2(-0.5, 0))
		zug(TURM, 1, Vector2(0.5, 0))
		if not host_st[TURM].is_empty() or int(main.inv[1].get("gold", 0)) != 2:
			f.append("stand turm daneben")
		zug(TURM, 1, Vector2.ZERO)   # weggehen macht den Platz frei
		p.global_position.x += 20.0
		aufpassen()
		if not host_st[TURM].is_empty():
			f.append("stand turm weggehen")
	p.global_position = alt[0]
	if alt[1] == null:
		main.prog.erase("gratis")
	else:
		main.prog["gratis"] = alt[1]
	main.money = alt[2]
	main.inv[1] = alt[3]
	main.unlocked_zone = alt[4]
	return f


func posen(ma: Node) -> void:
	ma.shot_posen.append(["n_dosen", func():
		if not da: return
		ma._pose(bude.global_transform * Vector3(-0.5, 0.2, -5.2), bude.global_transform * Vector3(0.1, 1.5, 0), 0.0)
		fx(DOSEN, ma._my_id(), 0, PackedFloat32Array(), "")
		await ma.get_tree().create_timer(1.0).timeout
		fx(DOSEN, ma._my_id(), 1, PackedFloat32Array([0.28, 0.2, umwerfen(63, Vector2(0.28, 0.2)), 1]), "")
		await ma.get_tree().create_timer(0.62).timeout])
	ma.shot_posen.append(["n_turm", func():
		if not da: return
		ma._pose(sp.tisch.global_transform * Vector3(-0.3, 0.1, -3.0), sp.tisch.global_transform * Vector3(0, 1.4, 0), 0.0)
		fx(TURM, ma._my_id(), 0, PackedFloat32Array(), "")
		var m := 0.0
		var b := BREIT
		for i in 5:
			var x: float = [0.0, 0.08, 0.1, -0.02, 0.0][i]
			var neu := auflegen(m, b, x) if i > 0 else [0.0, BREIT]
			fx(TURM, ma._my_id(), 1, PackedFloat32Array([x, neu[0], neu[1], i]), "")
			m = neu[0]
			b = neu[1]
			await ma.get_tree().create_timer(0.7).timeout])
