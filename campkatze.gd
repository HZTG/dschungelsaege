extends "res://campwesen.gd"
## Update 213: Fräulein Quer, die Camp-Katze, liegt immer genau dort, wo du gerade hinwillst. Der Host schaut, wer wohin läuft, und schickt sie
## voraus: vor den nächsten Ort in Laufrichtung. Dort legt sie sich quer. Im Weg ist sie nie: sie hat keine Kollision, und kommt man näher,
## steht sie mit einem Seufzer auf und legt sich einen Schritt weiter wieder hin. [E] streicheln geht nur, wenn man sie wirklich ansieht.
## Die Katzen aus dem Katzenkorb (main._cats_tick) bleiben, wie sie sind.

const SICHT := 45.0
const VORAUS := Vector2(5.0, 24.0)      # so weit vor dem Läufer darf das Ziel liegen
const PLATZ_MACHEN := 1.7               # näher kommt ihr keiner, ohne dass sie aufsteht
const WEG_DA := 2.3                     # so weit geht sie zur Seite
const TEMPO := Vector2(2.2, 10.5)
const SEUFZER := ["Mrrrp.", "Miau. Hier war es gerade warm.", "Schnauf.", "Mau! Genau hier wollte ich liegen.", "Prrrt."]

var ziel := Vector3.INF         # vom Host
var pos := Vector3.INF
var geht := {}                  # für lplan.schritt
var acc := 0.0
var laeufer := {}               # Host: peer -> so lange läuft er schon geradeaus [Sekunden, Richtung]
var ruhe := 0.0
var liegt := 0.0                # 0 steht, 1 liegt
var dreh := 0.0
var schnurrt := 0.0
var seufz_t := 0.0
## Update 224: bleibst du stehen, legt sie sich genau vor dich. Bitten hilft nicht, streicheln schon
const DAVOR_M := 1.2                    # so dicht vor dir liegt sie
const ZUFRIEDEN_S := 45.0               # gestreichelt lässt sie euch so lange in Ruhe
const BITTE := ["Rückst du mal ein Stück, bitte?", "Kätzchen? Ich müsste da mal ran.", "Darf ich mal? Nur ganz kurz?"]
const NEIN := ["Nö.", "Mau. Das heißt Nein.", "Hier liegt schon jemand. Ich."]
var zufrieden := 0.0                    # Host
var steht := {}                         # Host: peer -> so lange steht er schon still
var bitte_t := 0.0
var wartet_t := 0.0
var letzt_ms := 0


func da() -> bool:
	return ziel != Vector3.INF


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	acc += delta
	if acc < 0.4:
		return
	acc = 0.0
	ruhe += 0.4
	if ziel == Vector3.INF:
		_schicken(LP.MITTE + Vector3(-3.4, 0, 9.4))
		return
	zufrieden = maxf(0.0, zufrieden - 0.4)
	if ruhe < 1.6 or zufrieden > 0.0:
		return
	for p in main.players_node.get_children():
		var v := Vector3(p.velocity.x, 0, p.velocity.z) if p == main.local_player else _tempo(p)
		var id := int(str(p.name))
		steht[id] = float(steht.get(id, 0.0)) + 0.4 if v.length() < 0.4 else 0.0
		if steht[id] > 1.0 and steht[id] < 20.0:
			var g := genau_davor(main._flat(p.global_position))
			if g != Vector3.INF and g.distance_to(ziel) > 0.9 and ziel.distance_to(p.global_position) < 30.0:
				_schicken(g)
				return
		var alt: Array = laeufer.get(id, [0.0, Vector3.ZERO])
		var d := v.normalized()
		laeufer[id] = [alt[0] + 0.4 if v.length() > 1.5 and d.dot(alt[1]) > 0.9 else 0.0, d]
		if laeufer[id][0] < 0.7:
			continue
		var z := vorhersage(main._flat(p.global_position), d)
		if z != Vector3.INF and z.distance_to(ziel) > 3.0:
			_schicken(z)
			return


## Andere Spieler: Tempo aus dem Weg seit dem letzten Mal
func _tempo(p: Node3D) -> Vector3:
	var alt: Vector3 = p.get_meta("quer_pos", p.global_position)
	p.set_meta("quer_pos", p.global_position)
	return main._flat(p.global_position - alt) / 0.4


## Vor welchen Ort läuft er? INF = kein Ort in dieser Richtung
func vorhersage(p: Vector3, d: Vector3) -> Vector3:
	var best := Vector3.INF
	var bw := INF
	for k in LP.PLAN:
		if main.baustellen.zu(k):
			continue
		var q := vorne(k)
		var hin := q - p
		var l := hin.length()
		if l < VORAUS.x or l > VORAUS.y or hin.dot(d) / l < 0.94:
			continue
		var wert := l * (1.0 + 12.0 * (1.0 - hin.dot(d) / l))
		if wert < bw:
			bw = wert
			best = q
	return best


## Er steht an einem Ort: der Platz zwischen ihm und dem Ding, mit dem er etwas tun will. INF = er steht nur so herum
func genau_davor(p: Vector3) -> Vector3:
	var nah := 2.2
	var wohin := Vector3.INF
	for k in LP.PLAN:
		if main.baustellen.zu(k):
			continue
		var w := vorne(k).distance_to(p)
		if w < nah:
			nah = w
			wohin = LP.ort(k)
	if wohin == Vector3.INF:
		return wohin
	var d := main._flat(wohin - p).normalized() as Vector3
	for m in [DAVOR_M, 0.9, 0.6]:  # steht er dicht davor, quetscht sie sich dazwischen. "-": in einer Halle darf sie liegen
		for dir in [d, d.rotated(Vector3.UP, 0.6), d.rotated(Vector3.UP, -0.6)]:
			if main.lplan.flaeche(p + dir * m, "-", 0.25) == "":
				return p + dir * m
	return Vector3.INF


static func vorne(k: String) -> Vector3:
	return LP.ort(k) + Basis(Vector3.UP, LP.dreh(k)) * Vector3(0, 0, -float(LP.PLAN[k][4]) * 0.5 - 1.3)


func _schicken(z: Vector3) -> void:
	ruhe = 0.0
	hin.rpc(z)


func fuer_neue(id: int) -> void:
	if ziel != Vector3.INF:
		hin.rpc_id(id, ziel)


@rpc("authority", "call_local", "reliable")
func hin(z: Vector3) -> void:
	ziel = z
	geht = {}
	if pos == Vector3.INF:
		pos = z


# ---------------------------------------------------------------- Alle

func _bauen() -> void:
	wesen("FraeuleinQuer", 1.05)
	w["rumpf"] = fk.teil(w.k, GLB, "MiezeRumpf", Vector3(0, 0.38, 0))
	w["kopf"] = fk.teil(w.rumpf, GLB, "MiezeKopf", Vector3(0, 0.13, -0.36))
	w["schwanz"] = fk.teil(w.rumpf, GLB, "MiezeSchwanz", Vector3(0, 0.05, 0.32))
	var b := []
	for x in [Vector3(-0.1, -0.12, -0.2), Vector3(0.1, -0.12, -0.2), Vector3(-0.1, -0.12, 0.2), Vector3(0.1, -0.12, 0.2)]:
		b.append(fk.teil(w.rumpf, GLB, "MiezeBein", x))
	w["beine"] = b
	main.laufregel.dazu(w.n, 0.9, {"fest": true, "huepft": true})   # sie macht selbst Platz (ausweichen), das hier ist nur der Rest


func _process(delta: float) -> void:
	if not bereit():
		return
	if host():
		_host(delta)
	if headless or ziel == Vector3.INF or pos == Vector3.INF:
		return
	if not in_sicht(pos, SICHT):
		pos = ziel
		return
	if w.is_empty():
		_bauen()
	var lp = main.local_player
	var vom: Vector3 = main._flat(pos - lp.global_position)
	seufz_t -= delta
	if vom.length() < PLATZ_MACHEN and pos.distance_to(ziel) < 1.0 and schnurrt <= 0.0 and Vector2(lp.velocity.x, lp.velocity.z).length() > 0.8:
		ziel = ausweichen(pos, main._flat(lp.global_position), main._flat(lp.velocity))
		if seufz_t <= 0.0:
			seufz_t = 9.0
			main.play_sfx("schnurr", pos, -8.0, 1.5)
			sag(tr(SEUFZER.pick_random()), 2.2)
	var rest := pos.distance_to(ziel)
	var laeuft := rest > 0.12
	if laeuft:
		var tempo := clampf(rest * 1.6, TEMPO.x, TEMPO.y)
		var neu: Vector3 = main.lplan.schritt(geht, pos, ziel, tempo * delta, delta)
		var v := neu - pos
		if geht.get("fest", false):
			ziel = pos
		if v.length() > 0.001:
			dreh = lerp_angle(dreh, atan2(-v.x, -v.z) + main.wende, minf(1.0, delta * 10.0))
		schritt_t += v.length() * 7.0
		pos = neu
	elif liegt < 0.4:   # sie legt sich quer vor den, der kommt
		dreh = lerp_angle(dreh, atan2(-vom.x, -vom.z) + PI * 0.5, minf(1.0, delta * 3.0))
	liegt = move_toward(liegt, 0.0 if laeuft else 1.0, delta * (6.0 if laeuft else 1.4))
	_bitten(delta, vom.length())
	_haltung(delta, laeuft)
	rede_tick(delta)


## Du stehst vor ihr und bittest höflich. Sie dreht nur den Kopf weg
func _bitten(delta: float, weit: float) -> void:
	bitte_t -= delta
	var lp = main.local_player
	wartet_t = wartet_t + delta if weit < 2.2 and liegt > 0.9 and schnurrt <= 0.0 and lp.velocity.length() < 0.4 and main.overlay_kind == "" else 0.0
	if wartet_t < 2.2 or bitte_t > 0.0:
		return
	bitte_t = 60.0
	fk.team.quatsch.sagen(main._my_id(), tr(BITTE.pick_random()), 2.4)
	get_tree().create_timer(2.6).timeout.connect(func():
		if not w.is_empty() and schnurrt <= 0.0:
			main.play_sfx("schnurr", pos, -6.0, 1.7)
			sag(tr(NEIN.pick_random()), 2.6))


## Zur Seite, weg von der Laufrichtung des Spielers, und nie in eine Wand oder auf eine fremde Fläche
func ausweichen(von: Vector3, spieler: Vector3, v: Vector3) -> Vector3:
	var quer := v.normalized().cross(Vector3.UP)
	if quer.dot(von - spieler) < 0.0:
		quer = -quer
	for d in [quer, (quer + v.normalized()).normalized(), -quer]:
		var q: Vector3 = von + d * WEG_DA
		if main.lplan.flaeche(q, "", 0.2) == "" and not main.lplan._wand(von, d, WEG_DA):
			return q
	return von + v.normalized() * WEG_DA


func _haltung(delta: float, laeuft: bool) -> void:
	var t := Time.get_ticks_msec() * 0.001
	w.n.position = pos
	w.n.rotation.y = dreh
	var r: Node3D = w.rumpf
	r.position.y = lerpf(0.38 + absf(sin(schritt_t)) * 0.05 * float(laeuft), 0.19 + sin(t * 1.8) * 0.008, liegt)
	r.scale = Vector3(1.0 + 0.12 * liegt, 1.0, 1.0)
	for i in 4:
		var b: Node3D = w.beine[i]
		b.rotation.x = lerpf(sin(schritt_t + (0.0 if i in [0, 3] else PI)) * 0.7 * float(laeuft), (1.45 if i < 2 else -1.45), liegt)
		b.position.y = lerpf(-0.12, -0.1, liegt)
	schnurrt = maxf(0.0, schnurrt - delta)
	var schlaeft := liegt > 0.95 and schnurrt <= 0.0 and rede_t <= 0.0
	w.kopf.rotation = Vector3(0.12 * liegt, 0.0, 0.35 * float(schnurrt > 0.0)) if not schlaeft else Vector3(0.25 + sin(t * 1.8) * 0.02, sin(t * 0.23) * 0.7, 0)
	w.schwanz.rotation = Vector3(lerpf(0.0, -1.1, liegt), sin(t * (7.0 if schnurrt > 0.0 else 1.3)) * 0.5, 0)


# ---------------------------------------------------------------- Streicheln

func target(_pos: Vector3) -> Array:
	if w.is_empty() or not w.n.visible or schnurrt > 0.0 or liegt < 0.6 or not fk.nah(w.n, 2.8) or main.local_player.cam == null:
		return []
	var p: Vector3 = w.n.global_position + Vector3(0, 0.25, 0)
	var v: Vector3 = (p - main.interact.auge()).normalized()   # nur bei genauem Blick: sie liegt ja absichtlich vor den Orten
	return ["quer"] if main.interact.richtung().dot(v) > 0.985 and fk.schaut(p, 2.8, 0.9) else []


func prompt(_t: Array) -> String:
	return "[E] Fräulein Quer streicheln"


func use(_t: Array) -> void:
	req_streicheln.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_streicheln() -> void:
	if not host() or Time.get_ticks_msec() - letzt_ms < 1500:
		return
	letzt_ms = Time.get_ticks_msec()
	schnurren.rpc()
	zufrieden = ZUFRIEDEN_S
	var p = main._player(main._sender())
	if p:  # erst schnurrt sie, dann macht sie Platz
		var weg := main._flat(ziel - p.global_position).normalized() as Vector3
		var ziel_weg := ausweichen(ziel, main._flat(p.global_position), weg if weg != Vector3.ZERO else Vector3.BACK)
		get_tree().create_timer(3.2).timeout.connect(func(): _schicken(ziel_weg))


@rpc("authority", "call_local", "reliable")
func schnurren() -> void:
	schnurrt = 4.0
	if headless or w.is_empty() or not w.n.visible:
		return
	main.play_sfx("schnurr", pos, 2.0, randf_range(0.9, 1.1))
	sag(tr(["Schnurrrr ...", "Prrrrr. Weiter links.", "Schnurr. Du darfst bleiben.", "Mrrrau."].pick_random()), 3.0)


func offen() -> bool:
	return da()


func selbsttest() -> Array:
	var f := []
	var alle := 0
	for k in LP.PLAN:
		var q := vorne(k)
		if main.lplan.flaeche(q, k) != "":
			alle += 1
	if alle > 14:   # vor den Tafel-Gruppen am Feuer stehen die Orte dicht
		f.append("campkatze: %d Liegeplätze liegen in anderen Orten" % alle)
	var war: bool = main.baustellen.alle
	main.baustellen.alle = true
	var z := vorhersage(LP.MITTE + Vector3(26, 0, 0), Vector3.RIGHT)
	if z == Vector3.INF or z.x < 30.0:
		f.append("campkatze vorhersage %s" % z)
	if vorhersage(LP.MITTE + Vector3(26, 0, 3000), Vector3.RIGHT) != Vector3.INF:
		f.append("campkatze sieht Orte, wo keine sind")
	var dav := genau_davor(vorne("werkbank"))  # Update 224: wer davorsteht, hat sie vor den Füßen
	if dav == Vector3.INF or dav.distance_to(vorne("werkbank")) > DAVOR_M + 0.1 or genau_davor(LP.MITTE + Vector3(0, 0, 3000)) != Vector3.INF:
		f.append("campkatze liegt nicht genau davor %s" % dav)
	main.baustellen.alle = war
	var a := ausweichen(LP.MITTE + Vector3(30, 0, 0), LP.MITTE + Vector3(28.6, 0, 0.2), Vector3.RIGHT)
	if absf(a.z - LP.MITTE.z) < 1.5:
		f.append("campkatze weicht nicht aus %s" % a)
	return f


func posen() -> void:
	main.shot_posen.append(["campkatze_davor", func():
		main.day_time = 0.45
		var z := vorne("werkbank")
		hin(genau_davor(z))
		pos = ziel
		ruhe = -60.0
		main._pose(z + main._flat(z - LP.ort("werkbank")).normalized() * 1.6, LP.ort("werkbank"), -0.3)
		await get_tree().create_timer(5.6).timeout])
	for lauf in [false, true]:
		main.shot_posen.append(["campkatze_" + ("laeuft" if lauf else "liegt"), func():
			main.day_time = 0.45
			var z := vorne("schmiede")
			hin(z)
			ruhe = -60.0
			pos = z + Vector3(-7.5 if lauf else 0.0, 0, 0)
			main._pose(z + Vector3(-1.6 if not lauf else -5.0, 0.1, -3.0), z + Vector3(-4.0 if lauf else 0.0, 0.3, 0), -0.22)
			await get_tree().create_timer(0.35 if lauf else 1.6).timeout])
