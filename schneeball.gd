extends "res://spassort.gd"
## Update 168 Schneeballschlacht (v_37): zwei Schneeburgen im Westen der Winterinsel, Blau gegen Rot, die Pinguine machen mit.
## - Die Burgen stehen da, sobald jemand vor den Pinguinen getanzt hat. [E] an einer Burg: für diese Seite kämpfen, höchstens drei.
## - Erst bauen: [E] rollt Schneeblöcke auf die eigene Mauer (20 Sekunden). Dann werfen: [E] oder Linksklick wirft dahin, wohin man schaut.
## - Jeder Treffer zählt einen Punkt. Bälle schlagen Blöcke aus der Mauer. Wer getroffen ist, hat kurz Schnee im Gesicht.
## - Pinguine füllen jede Seite auf drei auf. Sie ducken sich hinter der Mauer, gucken heraus und werfen.
## Der Host rechnet jeden Wurf. Alles im Raum vom Kampfplatz (ORT, x zeigt von Blau nach Rot). Daten: main.prog.schneeball {w, l, neu}

const PLATZ := AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
const RINGE := [58.0]
const GLB5 := "spass5"
const ORT := Vector3(-12, 0, 4)         # auf der Insel (insel_ort.M)
const BURG_X := 7.0
const MAUER_X := 5.4
const SPALTEN := 5
const REIHEN := 3
const BLOCK_H := 0.5
const JE_SEITE := 3
const WARTE_S := 12.0
const BAU_S := 20.0
const KAMPF_S := 75.0
const PREIS_MAX := 3
const WURF := 15.0
const FALLEN := 9.0
const TEAM := [Color(0.35, 0.6, 1.0), Color(0.97, 0.4, 0.33)]

var insel: Node
var phase := ""                 # "", "warte", "bau", "kampf", "ende"
var leute: Array = []           # [[Nummer, Seite], ...]
var punkte_ := [0, 0]
var mauer := [[1, 1, 1, 1, 1], [1, 1, 1, 1, 1]]
var uhr := 0.0
var liegt := {}                 # Name (p<Nummer> oder k<Seite><i>) -> uhr, bis er wieder aufsteht
# Host
var warte := 0.0
var baelle: Array = []          # [{p, v, seite, t, id}]
var ball_nr := 0
var wurf_t := {}
var ping_t := {}
var bau_t := [2.0, 2.5]
# Bild
var bloecke := [[], []]         # je Seite je Spalte die Blöcke von unten nach oben
var koerper := [[], []]
var pings: Array = []           # [{n, seite, i}]
var fliegt := {}                # Ball-Nummer -> {n, v}
var ruhend: Array = []


func _init() -> void:
	nr = -1


func _ready() -> void:
	process_priority = 6


func offen() -> bool:
	return insel != null and insel.offen() and getanzt()


func getanzt() -> bool:
	return alle or int(insel.st("tanz")) == 1


static func frei() -> Array:
	return [[ORT, 9.4]]


func seite(id: int) -> int:
	for l in leute:
		if int(l[0]) == id:
			return int(l[1])
	return -1


func im_ort(p: Vector3) -> Vector3:
	return p - insel.ort.M - ORT


static func richt(s: int) -> float:
	return 1.0 if s == 0 else -1.0


## Wo ein Pinguin gerade steht: auf jedem Rechner gleich, nur aus der Uhr. y > 0,4 = guckt über die Mauer
func ping_ort(s: int, i: int, t: float) -> Vector3:
	var hoch := smoothstep(-0.25, 0.15, sin(t * 1.15 + i * 2.1 + s * 1.3))
	return Vector3(-richt(s) * (MAUER_X + 1.25), 0.1 + 0.75 * hoch, -2.3 + 2.3 * i + sin(t * 0.8 + i * 1.7 + s) * 0.8)


func ping_zahl(s: int) -> int:
	return JE_SEITE - leute.filter(func(l): return int(l[1]) == s).size()


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_dazu(s_: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or not offen() or not phase in ["", "warte"] or not s_ in [0, 1] or p == null or not insel.fahrt.is_empty() or im_ort(p.global_position).length() > 15.0:
		return
	var l := leute.filter(func(x): return int(x[0]) != s)
	if l.filter(func(x): return int(x[1]) == s_).size() >= JE_SEITE:
		main._tell(s, "Diese Burg ist schon voll.")
		return
	if phase == "":
		warte = WARTE_S if main.players_node.get_child_count() > 1 else 0.0
		if warte > 0.0:
			main._send_team(0, "%s will eine Schneeballschlacht! Kommt zu den Schneeburgen." % main._pname(s))
	stand.rpc("warte", l + [[s, s_]], [0, 0])


## Werfen oder in der Bauzeit einen Block setzen
@rpc("any_peer", "call_local", "reliable")
func req_tat(yaw: float, pitch: float, helfen: bool) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	var se := seite(s)
	if not multiplayer.is_server() or se < 0 or p == null or not is_finite(yaw) or not is_finite(pitch):
		return
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(wurf_t.get(s, 0)) < (500 if phase == "kampf" else 650) or float(liegt.get("p%d" % s, -9.0)) > uhr:
		return
	var o := im_ort(p.global_position)
	if o.length() > 16.0:
		return
	if phase == "bau":
		if absf(o.x + richt(se) * MAUER_X) > 4.5:
			main._tell(s, "Stell dich hinter deine Mauer, dann kannst du bauen.")
			wurf_t[s] = jetzt
			return
		wurf_t[s] = jetzt
		_bauen(se, clampi(roundi((o.z + 2.4) / 1.2), 0, SPALTEN - 1))
	elif phase == "kampf":
		wurf_t[s] = jetzt
		var ab := o + Vector3(0, 1.45, 0)
		var ri := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(pitch, -1.2, 1.2)) * Vector3(0, 0, -1)
		_werfen(ab + ri * 0.5, _zielen(ab, ri, se, helfen), se)


## Fast getroffen gilt: steht ein Gegner beinahe in der Wurfrichtung, fliegt der Ball genau hin. Am Handy ist der Winkel größer
func _zielen(ab: Vector3, ri: Vector3, se: int, helfen: bool) -> Vector3:
	var best := cos(0.5 if helfen else 0.13)
	var v := (ri + Vector3(0, 0.12, 0)).normalized() * WURF
	for z in _ziele(1 - se):
		var d: Vector3 = z[1] - ab
		var d2 := d * Vector3(1, 0, 1) if helfen else d
		var r2 := ri * Vector3(1, 0, 1) if helfen else ri
		var c := d2.normalized().dot(r2.normalized())
		if c > best and d.length() < 22.0:
			best = c
			v = bogen(d)
	return v


## Wurf, der nach d trifft
static func bogen(d: Vector3) -> Vector3:
	var t := maxf(0.15, Vector2(d.x, d.z).length() / WURF)
	return Vector3(d.x / t, d.y / t + FALLEN * t * 0.5, d.z / t)


## Wer auf dieser Seite getroffen werden kann: [Name, Mitte]
func _ziele(se: int) -> Array:
	var l := []
	for e in leute:
		var p = main._player(e[0])
		if int(e[1]) == se and p:
			l.append(["p%d" % int(e[0]), im_ort(p.global_position) + Vector3(0, 1.0, 0)])
	for i in ping_zahl(se):
		var o := ping_ort(se, i, uhr)
		if o.y > 0.45:
			l.append(["k%d%d" % [se, i], o + Vector3(0, 0.45, 0)])
	return l.filter(func(z): return float(liegt.get(z[0], -9.0)) < uhr)


func _werfen(p: Vector3, v: Vector3, se: int) -> void:
	ball_nr += 1
	baelle.append({"p": p, "v": v, "seite": se, "t": 0.0, "id": ball_nr})
	ball_fx.rpc(ball_nr, p, v)


func _bauen(se: int, sp: int) -> void:
	for k in SPALTEN:  # dort, wo man steht, sonst daneben
		for q in [sp + k, sp - k]:
			if q >= 0 and q < SPALTEN and int(mauer[se][q]) < REIHEN:
				mauer[se][q] = int(mauer[se][q]) + 1
				mauer_fx.rpc(se, q, mauer[se][q], true)
				return


## Ein Schritt für alle Bälle
func _baelle(d: float) -> void:
	for i in range(baelle.size() - 1, -1, -1):
		var b: Dictionary = baelle[i]
		var alt: Vector3 = b.p
		b.v.y -= FALLEN * d
		b.p += b.v * d
		b.t += d
		var weg_ := false
		for se in 2:  # Mauer: der oberste Block der Spalte fällt
			var x := -richt(se) * MAUER_X
			if (alt.x - x) * (b.p.x - x) <= 0.0 and absf(b.p.z) < 3.0:
				var sp := clampi(int((b.p.z + 3.0) / 1.2), 0, SPALTEN - 1)
				if b.p.y < int(mauer[se][sp]) * BLOCK_H and b.seite != se:  # über die eigene Mauer hinweg fliegt er immer
					mauer[se][sp] = int(mauer[se][sp]) - 1
					mauer_fx.rpc(se, sp, mauer[se][sp], false)
					weg_ = true
		if not weg_:
			for z in _ziele(1 - int(b.seite)):
				if Geometry3D.get_closest_point_to_segment(z[1], alt, b.p).distance_to(z[1]) < (0.62 if str(z[0])[0] == "p" else 0.52):
					punkte_[b.seite] += 1
					treffer_fx.rpc(z[0], punkte_)
					weg_ = true
					break
		if weg_ or b.p.y < 0.0 or b.t > 3.0:
			platz_fx.rpc(b.id, b.p)
			baelle.remove_at(i)


func _pinguine_host(d: float) -> void:
	for se in 2:
		for i in ping_zahl(se):
			var nm := "k%d%d" % [se, i]
			ping_t[nm] = float(ping_t.get(nm, randf_range(1.0, 3.0))) - d
			var o := ping_ort(se, i, uhr)
			if ping_t[nm] > 0.0 or o.y < 0.7 or float(liegt.get(nm, -9.0)) > uhr:
				continue
			var z := _ziele(1 - se)
			if z.is_empty():
				continue
			ping_t[nm] = randf_range(2.4, 4.0)
			var ab := o + Vector3(0, 0.75, 0)
			var hin: Vector3 = z.pick_random()[1] - ab + Vector3(0, randf_range(-0.5, 0.9), randf_range(-1.2, 1.2))
			_werfen(ab, bogen(hin), se)


func _host(delta: float) -> void:
	var vorher := leute.size()
	leute = leute.filter(func(l): return main._player(l[0]) != null and im_ort(main._player(l[0]).global_position).length() < 24.0)
	if leute.is_empty() or not insel.fahrt.is_empty():
		stand.rpc("", [], [0, 0])
		return
	if leute.size() != vorher:
		leute_fx.rpc(leute)
	match phase:
		"warte":
			if uhr > warte:
				mauer = [[1, 1, 1, 1, 1], [1, 1, 1, 1, 1]]
				bau_t = [2.0, 2.5]
				stand.rpc("bau", leute, [0, 0])
		"bau":
			for se in 2:
				bau_t[se] -= delta
				if bau_t[se] < 0.0 and ping_zahl(se) > 0:
					bau_t[se] = 6.0 / ping_zahl(se)
					_bauen(se, randi() % SPALTEN)
			if uhr > BAU_S:
				baelle = []
				ping_t = {}
				stand.rpc("kampf", leute, [0, 0])
		"kampf":
			_pinguine_host(delta)
			_baelle(delta)
			if uhr > KAMPF_S:
				_ende()
		"ende":
			if uhr > 7.0:
				stand.rpc("", [], [0, 0])


func _ende() -> void:
	var sieger := -1 if punkte_[0] == punkte_[1] else int(punkte_[1] > punkte_[0])
	var d: Dictionary = main.prog.get("schneeball", {}).duplicate()
	var k := "w" if leute.any(func(l): return int(l[1]) == sieger) else "l"
	d[k] = int(d.get(k, 0)) + 1
	main.prog["schneeball"] = d
	for l in leute:
		if fk.heute_frei(l[0], "schneeball", PREIS_MAX):
			fk.heute_plus(l[0], "schneeball")
			var g: float = fk.preis(4.0 if int(l[1]) == sieger else 2.0)
			print("MP schneeball.gd:281 ", main.money)
			main.money += g
			main._tell(l[0], "Die Pinguine schenken dir %s." % main.fmt(g))
	stand.rpc("ende", leute, punkte_)
	main._send_team(0, "Schneeballschlacht unentschieden, %d zu %d!" % punkte_ if sieger < 0 else "%s gewinnt die Schneeballschlacht %d zu %d!" % [["Blau", "Rot"][sieger], punkte_[sieger], punkte_[1 - sieger]])


# ---------------------------------------------------------------- Alle Rechner

## Host: jemand kommt mitten im Spiel dazu
func fuer_neue(id: int) -> void:
	if not phase in ["", "ende"]:
		stand.rpc_id(id, phase, leute, punkte_, mauer)



## Jemand ist gegangen: ein Pinguin springt ein, bei allen
@rpc("authority", "call_local", "reliable")
func leute_fx(wer: Array) -> void:
	leute = wer
	if not headless and node != null and phase in ["bau", "kampf"]:
		_pings_neu()


@rpc("authority", "call_local", "reliable")
func stand(ph: String, wer: Array, pu: Array, ma := []) -> void:
	phase = ph
	leute = wer
	punkte_ = pu.duplicate()
	uhr = 0.0
	liegt = {}
	if ph == "bau" or ph == "":
		mauer = [[1, 1, 1, 1, 1], [1, 1, 1, 1, 1]]
	if not ma.is_empty():
		mauer = ma.duplicate(true)
	if headless or node == null:
		return
	_mauer_zeigen()
	var m: Vector3 = insel.ort.M + ORT
	match ph:
		"bau":
			_pings_neu()
			_hinstellen()
			main.play_sfx("glocke", m, 0.0)
		"kampf":
			main.play_sfx("pfiff", m, 0.0)
		"ende":
			main.play_sfx("fanfare", m, -2.0)
			if pu[0] != pu[1]:
				main.confetti_at(m + Vector3((-1.0 if pu[0] > pu[1] else 1.0) * BURG_X, 2.5, 0))
			for l in wer:
				var se := int(l[1])
				var p = main._player(l[0])
				if p and pu[se] >= pu[1 - se]:
					p.cheer()
				elif p:
					_schnee_auf(p, 4.0)
		"":
			schau_zeigen(false)
			_pings_neu()
	for b in fliegt.values():
		_ablegen(b.n)
	fliegt = {}


func _hinstellen() -> void:
	var se := seite(ich_id())
	var lp = main.local_player
	if se < 0 or lp == null:
		return
	var k := 0
	for l in leute:
		if int(l[0]) == ich_id():
			break
		k += int(int(l[1]) == se)
	lp.global_position = insel.ort.M + ORT + Vector3(-richt(se) * (MAUER_X + 1.6), 0.2, 2.2 - 2.2 * k)
	lp.yaw = -richt(se) * PI / 2.0
	lp.velocity = Vector3.ZERO


@rpc("authority", "call_local", "reliable")
func mauer_fx(se: int, sp: int, n: int, neu: bool) -> void:
	mauer[se][sp] = n
	if headless or node == null:
		return
	_mauer_zeigen()
	var o: Vector3 = insel.ort.M + ORT + Vector3(-richt(se) * MAUER_X, n * BLOCK_H, (sp - 2) * 1.2)
	main.play_sfx("plumps" if neu else "knack", o, -4.0, 1.3 if neu else 0.8)
	main.chips(o, Color(0.93, 0.97, 1.0), 8 if neu else 18)
	if neu and n > 0:
		var b: Node3D = bloecke[se][sp][n - 1]
		b.scale = Vector3.ONE * 0.4
		b.create_tween().tween_property(b, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


@rpc("authority", "call_local", "reliable")
func ball_fx(id: int, p: Vector3, v_: Vector3) -> void:
	if headless or node == null:
		return
	var n: Node3D = ruhend.pop_back() if not ruhend.is_empty() else fk.teil(node, GLB5, "Schneeball", Vector3.ZERO)
	n.visible = true
	n.position = p
	fliegt[id] = {"n": n, "v": v_}
	main.play_sfx("wusch", insel.ort.M + ORT + p, -9.0, 1.5)


@rpc("authority", "call_local", "reliable")
func platz_fx(id: int, p: Vector3) -> void:
	if headless or not fliegt.has(id):
		return
	_ablegen(fliegt[id].n)
	fliegt.erase(id)
	var o: Vector3 = insel.ort.M + ORT + p
	main.chips(o, Color(0.95, 0.98, 1.0), 12)
	main.play_sfx("schnee", o, -5.0, 1.3)


func _ablegen(n: Node3D) -> void:
	if is_instance_valid(n):
		n.visible = false
		ruhend.append(n)


@rpc("authority", "call_local", "reliable")
func treffer_fx(wer: String, pu: Array) -> void:
	punkte_ = pu.duplicate()
	var mensch := wer.begins_with("p")
	liegt[wer] = uhr + (1.3 if mensch else 2.6)
	if headless or node == null:
		return
	if mensch:
		var p = main._player(int(wer.substr(1)))
		if p:
			_schnee_auf(p, 1.6)
			main.float_text(p.global_position + Vector3(0, 2.5, 0), tr("Flatsch!"), Color(0.85, 0.95, 1.0), 60)
			if p == main.local_player:
				p.shake(0.3)
				main.play_sfx("plumps", null, 0.0, 0.8)
	else:
		var o := ping_ort(int(wer[1]), int(wer[2]), uhr)
		main.play_sfx("quiek", insel.ort.M + ORT + o, 0.0, randf_range(0.9, 1.2))


## Schnee auf dem Kopf, insel_ort.gd räumt ihn wieder weg
func _schnee_auf(p: Node3D, s: float) -> void:
	if p.head.get_node_or_null("Schneekopf"):
		return
	var h: MeshInstance3D = insel.teil("Wehe1", p.head, Vector3(0, 0.5, 0), 0.0, 0.2, false)
	h.name = "Schneekopf"
	h.scale = Vector3(0.17, 0.42, 0.24)
	insel.ort.muetzen.append([h, s])


func taste() -> String:
	if not phase in ["bau", "kampf"] or seite(ich_id()) < 0:
		return ""
	return "Block bauen" if phase == "bau" else "Werfen"


func druck(an: bool) -> void:
	var lp = main.local_player
	if not an or lp == null:
		return
	req_tat.rpc_id(1, lp.yaw, 0.0 if lp.mob else lp.pitch, main.mobile)
	if phase == "kampf":
		lp.emote_kind = "zeig"
		lp.emote_t = 0.35


# ---------------------------------------------------------------- Bauen und Bild

func errichten() -> void:
	node = Node3D.new()
	node.name = "Schneeschlacht"
	insel.ort.node.add_child(node)
	node.position = ORT
	bloecke = [[], []]
	koerper = [[], []]
	fliegt = {}
	ruhend = []
	pings = []
	for se in 2:
		var x := -richt(se)
		for z in [-3.75, 3.75]:
			fk.teil(node, GLB5, ["BurgBlau", "BurgRot"][se], Vector3(x * (MAUER_X + 0.2), 0, z), PI / 2.0 if se == 0 else -PI / 2.0)
			insel.rohr(0.72, 1.7, Vector3(x * (MAUER_X + 0.2), 0, z), node)
		fk.teil(node, GLB5, "SchneeballHaufen", Vector3(x * (MAUER_X + 2.3), 0, -3.0))
		fk.teil(node, GLB5, "SchneeballHaufen", Vector3(x * (MAUER_X + 2.5), 0, 3.0), 1.0)
		for sp in SPALTEN:
			var l := []
			for r in REIHEN:
				l.append(fk.teil(node, GLB5, "SchneeBlock", Vector3(x * MAUER_X, r * BLOCK_H - 0.02, (sp - 2) * 1.2 + (0.05 if r % 2 else -0.05)), PI / 2.0))
			bloecke[se].append(l)
			koerper[se].append(insel.kiste(Vector3(0.6, REIHEN * BLOCK_H, 1.2), Vector3(x * MAUER_X, 0, (sp - 2) * 1.2), node))
	_mauer_zeigen()
	_pings_neu()


func _mauer_zeigen() -> void:
	for se in 2:
		for sp in bloecke[se].size():
			for r in REIHEN:
				bloecke[se][sp][r].visible = r < int(mauer[se][sp])
			koerper[se][sp].position.y = (int(mauer[se][sp]) - REIHEN * 0.5) * BLOCK_H


func _pings_neu() -> void:
	for p in pings:
		p.n.queue_free()
	pings = []
	for se in 2:
		for i in (ping_zahl(se) if phase != "" else 1):  # sonst hält je einer Wache
			var n: Node3D = insel.ort.pinguin(node, true)
			pings.append({"n": n, "seite": se, "i": i if phase != "" else 1})


func _process(delta: float) -> void:
	if insel == null and main.draussen:
		insel = main.draussen.insel
	if not main.in_game or main.prog.is_empty() or insel == null:
		return
	if insel.ort.node == null:
		node = null
	elif node == null and not headless and getanzt():
		errichten()
	uhr += delta
	if multiplayer.is_server():
		if phase != "":
			_host(delta)
		elif node and int(main.prog.get("schneeball", {}).get("neu", 0)) == 0 and insel.fahrt.is_empty() and uhr > 40.0 and int(main.prog.get("rodeln", {}).get("neu", 0)) == 1:
			var d: Dictionary = main.prog.get("schneeball", {}).duplicate()  # erst nach dem Rodelberg, nie beides auf einmal
			d["neu"] = 1
			main.prog["schneeball"] = d
			main._send_team(0, "Die Pinguine haben zwei Schneeburgen gebaut. Sie warten auf jemanden zum Bewerfen!")
	if headless or node == null or main.local_player == null:
		return
	var nah: bool = im_ort(main.local_player.global_position).length() < 40.0
	schau_zeigen(nah and phase != "", 620.0, 108.0)
	if not nah:
		return
	for id in fliegt:
		var b: Dictionary = fliegt[id]
		b.v.y -= FALLEN * delta
		b.n.position += b.v * delta
		b.n.rotation.x += delta * 9.0
	var t := Time.get_ticks_msec() * 0.001
	for p in pings:
		_ping_bild(p, delta, t)


func _ping_bild(p: Dictionary, delta: float, t: float) -> void:
	var n: Node3D = p.n
	var se: int = p.seite
	var o := ping_ort(se, p.i, uhr if phase != "" else t * 0.6)
	var fl := 0.25 + absf(sin(t * 5.0 + p.i)) * 0.2
	var fall := 0.0
	if phase in ["", "warte", "bau"]:
		o.y = absf(sin(t * 6.0 + p.i * 2.0)) * (0.16 if phase == "bau" else 0.05)
		o.x -= richt(se) * 0.5
	elif phase == "ende":
		o.y = absf(sin(t * 7.0 + p.i)) * 0.5 if punkte_[se] >= punkte_[1 - se] else 0.0
		fl = 1.8 if punkte_[se] >= punkte_[1 - se] else 0.1
	elif float(liegt.get("k%d%d" % [se, p.i], -9.0)) > uhr:
		o.y = 0.25
		fall = 1.35
		fl = 1.2 + sin(t * 16.0) * 0.5
	elif o.y > 0.6:
		fl = 0.9 + sin(t * 8.0 + p.i) * 0.6
	n.position = n.position.lerp(o, minf(1.0, delta * 12.0))
	n.rotation.y = -richt(se) * PI / 2.0
	n.rotation.x = lerpf(n.rotation.x, fall, minf(1.0, delta * 9.0))
	n.get_node("L").rotation.z = -fl
	n.get_node("R").rotation.z = fl


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var ich := seite(ich_id())
	if phase == "warte":
		schrift(c, tr("Gleich geht es los! Wer macht noch mit?"), Vector2(0, 64), 26, gold, g.x, mitte)
		return
	schrift(c, tr("Blau"), Vector2(28, 46), 26, TEAM[0])
	schrift(c, tr("Rot"), Vector2(g.x - 128, 46), 26, TEAM[1], 100, HORIZONTAL_ALIGNMENT_RIGHT)
	schrift(c, "%d : %d" % punkte_, Vector2(0, 50), 40, Color(1, 0.95, 0.84), g.x, mitte)
	var t := ""
	match phase:
		"bau":
			t = tr("Bau deine Mauer! Noch %d Sekunden" % maxi(0, ceili(BAU_S - uhr)))
			if ich >= 0 and not main.mobile:
				t = tr("[E] baut deine Mauer. Noch %d Sekunden" % maxi(0, ceili(BAU_S - uhr)))
		"kampf":
			t = tr("Noch %d Sekunden" % maxi(0, ceili(KAMPF_S - uhr)))
			if ich >= 0 and float(liegt.get("p%d" % ich_id(), -9.0)) > uhr:
				t = tr("Flatsch! Schnee im Gesicht.")
			elif ich >= 0 and uhr < 6.0:
				t = tr("Wirf auf die Pinguine, wenn sie herausgucken!")
		"ende":
			t = tr("Unentschieden!") if punkte_[0] == punkte_[1] else tr("%s gewinnt!" % tr(["Blau", "Rot"][int(punkte_[1] > punkte_[0])]))
	schrift(c, t, Vector2(0, 88), 22, gold, g.x, mitte)


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if node == null or not phase in ["", "warte"] or not insel.fahrt.is_empty():
		return []
	for se in 2:
		for z in [-3.75, 3.75, 0.0]:
			if fk.schaut(insel.ort.M + ORT + Vector3(-richt(se) * MAUER_X, 1.0, z), 4.2, 0.82):
				return ["burg", se]
	return []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	if seite(ich_id()) == int(t[1]):
		return "Gleich geht es los."
	return "[E] Schneeballschlacht: für Blau" if int(t[1]) == 0 else "[E] Schneeballschlacht: für Rot"


func use(t: Array) -> void:
	if t[0] == "burg":
		req_dazu.rpc_id(1, int(t[1]))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var ort_: Vector3 = lp.global_position
	var merk := {}
	for k in ["schneeball", "tag_limit"]:
		merk[k] = main.prog.get(k)
	var geld: float = main.money
	main.prog.erase("tag_limit")
	leute = [[1, 0]]
	phase = "kampf"
	uhr = 0.0
	liegt = {}
	punkte_ = [0, 0]
	mauer = [[1, 1, 1, 1, 1], [3, 3, 3, 3, 3]]
	lp.global_position = insel.ort.M + ORT + Vector3(-BURG_X, 0, 0)
	# gegen die volle Mauer: ein Block weg, kein Punkt
	_werfen(Vector3(-BURG_X, 1.4, 0), bogen(Vector3(BURG_X + MAUER_X, -0.4, 0)), 0)
	for k in 90:
		_baelle(1.0 / 60.0)
	if punkte_[0] != 0 or mauer[1][2] != 2:
		f.append("schneeball Mauer %s %s" % [punkte_, mauer])
	# eine ganze Runde: wer im Takt wirft, soll meistens knapp gewinnen; wer nichts tut, verliert
	var erg := {}
	for art in ["wirft", "nichts"]:
		var s := 0
		for runde in 6:
			punkte_ = [0, 0]
			mauer = [[2, 2, 2, 2, 2], [2, 2, 2, 2, 2]]
			liegt = {}
			ping_t = {}
			baelle = []
			uhr = 0.0
			var mein := 0.0
			while uhr < KAMPF_S:
				uhr += 0.05
				_pinguine_host(0.05)
				mein -= 0.05
				if art == "wirft" and mein < 0.0 and float(liegt.get("p1", -9.0)) < uhr:
					mein = 1.1
					var z := _ziele(1)
					if not z.is_empty():
						var ab := Vector3(-BURG_X, 1.45, 0)
						_werfen(ab, bogen(z.pick_random()[1] - ab + Vector3(0, randf_range(-0.6, 0.6), randf_range(-0.7, 0.7))), 0)
				_baelle(0.05)
			s += punkte_[0] - punkte_[1]
		erg[art] = s / 6.0
	print("SCHNEEBALL Vorsprung im Schnitt: ", erg)
	if erg.wirft < 1.0 or erg.nichts > erg.wirft:
		f.append("schneeball Kräfte %s" % [erg])
	mauer = [[0, 1, 1, 1, 1], [1, 1, 1, 1, 1]]
	_bauen(0, 0)
	if mauer[0][0] != 1:
		f.append("schneeball bauen %s" % [mauer])
	punkte_ = [5, 3]
	_ende()
	if int(main.prog.schneeball.get("w", 0)) < 1 or main.money <= geld or phase != "ende":
		f.append("schneeball Ende")
	stand("", [], [0, 0])
	baelle = []
	lp.global_position = ort_
	print("MP schneeball.gd:671 ", main.money)
	main.money = geld
	for k in merk:
		if merk[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = merk[k]
	return f


func posen() -> void:
	var ma = main
	var o: Node = insel.ort if insel else main.draussen.insel.ort
	ma.shot_posen.append(["sb_burgen", func():
		ma.local_player.cam.make_current()
		await o._pose(ORT + Vector3(-1.0, 1.0, 12.5), ORT + Vector3(0.5, 0, 0), -0.08)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["sb_kampf", func():
		stand("bau", [[1, 0]], [0, 0])
		for k in 8:
			_bauen(0, k % 5)
			_bauen(1, k % 5)
		ma.ui_root.visible = true
		stand("kampf", [[1, 0]], [0, 0])
		await get_tree().create_timer(6.0).timeout
		_schnee_auf(ma.local_player, 8.0)
		var c := Camera3D.new()
		ma.add_child(c)
		c.global_position = o.M + ORT + Vector3(-9.2, 3.0, 1.6)
		c.look_at(o.M + ORT + Vector3(2.0, 0.6, -0.6))
		c.make_current()
		await get_tree().create_timer(1.2).timeout])
