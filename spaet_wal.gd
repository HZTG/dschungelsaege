extends "res://spaet_ding.gd"
## Update 149, Zone 20: der Holzwal. Er kreist singend über dem Nebel. Das Horn auf dem Podest ruft ihn herunter, dann wartet er,
## bis alle sitzen (acht Plätze), und dreht mit euch eine Runde über den Baumkronen. Host führt den Ablauf (stand), die Bahn ist überall gleich.

const KREIS_R := 11.0      # genau über der Lichtung, sonst verdecken ihn die Kronen
const HOCH := 42.0
const KREIS := 60.0       # Sekunden je Runde oben
const KOMMT := 14.0
const WARTET := 20.0
const FLUG := 44.0
const HEIM := 16.0
const DAUER := {"kreis": 1e9, "kommt": KOMMT, "wartet": WARTET, "flug": FLUG, "heim": HEIM}
const HORN := Vector3(-1.1, 1.35, 2.6)
const LANDE := Vector3(0, 2.62, 0)
const PLAETZE := 8

var zust := "kreis"
var t := 0.0
var bahn := 0.0            # Winkel auf dem großen Kreis
var von := Transform3D.IDENTITY   # hier fing das Kommen an
var sitze := {}            # peer -> Platz
var w: Node3D
var fl: Node3D
var fr: Node3D
var schw: Node3D
var gesang := 6.0
var bauch: CollisionShape3D


func _kreis(b: float) -> Vector3:
	return Vector3(cos(b), 0, sin(b)) * KREIS_R + Vector3(0, HOCH + 2.5 * sin(b * 3.0), 0)


func _runde(u: float) -> Vector3:
	if u < 0.2:  # erst steil aus der Lichtung hoch, die Bäume hier sind über 30 m
		var k := smoothstep(0.0, 1.0, u / 0.2)
		return LANDE + Vector3(0, 36.0 * k, -14.0 * pow(k, 4.0))
	if u > 0.8:
		var k2 := smoothstep(0.0, 1.0, (1.0 - u) / 0.2)
		return LANDE + Vector3(0, 36.0 * k2, 14.0 * pow(k2, 4.0))
	var b := (u - 0.2) / 0.6
	var a := smoothstep(0.0, 1.0, b) * TAU * 0.5 + (b - smoothstep(0.0, 1.0, b)) * 0.6
	var r := 14.0 + 48.0 * sin(PI * b)
	return LANDE + Vector3(sin(a) * r * 1.1, 36.0 + 5.0 * sin(b * TAU * 1.5) * sin(PI * b), -cos(a) * r)


## Lage in Platz-Koordinaten zu einem Zustand
func _lage(zu: String, tt: float) -> Transform3D:
	match zu:
		"kommt", "heim":
			var k := smoothstep(0.0, 1.0, clampf(tt / float(DAUER[zu]), 0.0, 1.0))
			var oben := von
			var unten := Transform3D(Basis.IDENTITY, LANDE)
			if zu == "heim":
				k = 1.0 - k
			var p := oben.origin.lerp(unten.origin + Vector3(0, 34.0, 0), minf(1.0, k * 1.6))  # erst über das Podest, dann hinunter
			p = p.lerp(unten.origin, smoothstep(0.5, 1.0, k))
			return Transform3D(Basis(oben.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, k)), p)
		"wartet":
			return Transform3D(Basis.IDENTITY, LANDE + Vector3(0, 0.05 * sin(tt * 1.4), 0))
		"flug":
			var u := clampf(tt / FLUG, 0.0, 1.0)
			var v := _runde(minf(1.0, u + 0.012)) - _runde(maxf(0.0, u - 0.012))
			var f := Vector3(v.x, v.y * 0.25, v.z)
			f = f.normalized().lerp(Vector3.FORWARD, 1.0 - smoothstep(0.02, 0.2, u) * (1.0 - smoothstep(0.8, 0.98, u)))
			return Transform3D(Basis.looking_at(f.normalized() if f.length() > 0.05 else Vector3.FORWARD, Vector3.UP), _runde(u))
	var q := _kreis(bahn)
	return Transform3D(Basis.looking_at((_kreis(bahn + 0.02) - q).normalized(), Vector3.UP), q)


func sitz(i: int) -> Vector3:
	return Vector3(-0.42 if i % 2 == 0 else 0.42, 2.2 - 0.8, -2.45 + 1.1 * (i / 2))


func lauf(delta: float) -> void:
	bahn = fposmod(bahn + delta * TAU / KREIS, TAU)
	t += delta
	if t < float(DAUER[zust]) or not multiplayer.is_server():
		return
	match zust:
		"kommt":
			_neu("wartet")
		"wartet":
			for s in sitze.keys():  # gegangen: sonst fliegt er leer
				if main._player(s) == null:
					sitze.erase(s)
			_neu("flug" if not sitze.is_empty() else "heim")
		"flug":
			for s in sitze:
				if main._player(s) and not sp.lohn(s, z, 12.0, "harz", 2, 2, "Was für ein Flug! Der Wal brummt zum Abschied."):
					main._tell(s, "Der Wal brummt zum Abschied. Belohnungen gibt es nach der Nacht im Camp wieder.")
			_neu("heim")
		"heim":
			_neu("kreis")


## Host: neuer Zustand für alle
func _neu(zu: String) -> void:
	sp.fx.rpc(z, "zust", [zu, bahn])


func stand() -> Array:
	return [zust, t, bahn, sitze]


func setze(d: Array) -> void:
	bahn = d[2]
	if zust != d[0]:  # später dazugekommen
		zust = d[0]
		_von()
		t = d[1]
		sitze = d[3]
	elif absf(t - float(d[1])) > 0.6:
		t = d[1]


func _von() -> void:
	var q := _kreis(bahn + (TAU / KREIS * HEIM if zust == "heim" else 0.0))
	von = Transform3D(Basis.looking_at((_kreis(bahn + 0.02 + (TAU / KREIS * HEIM if zust == "heim" else 0.0)) - q).normalized(), Vector3.UP), q)


func bauen() -> void:
	teil("WalPlatz")
	rohr(4.4, 0.45, Vector3.ZERO)
	rohr(0.5, 1.6, Vector3(HORN.x, 0, HORN.z + 0.5))
	w = Node3D.new()
	node.add_child(w)
	for m in [teil("Wal", Vector3.ZERO, 0.0, w)]:
		m.visibility_range_end = 420.0
	fl = teil("WalFlosseL", Vector3(-2.1, -0.7, -2.2), 0.0, w)
	fr = teil("WalFlosseR", Vector3(2.1, -0.7, -2.2), 0.0, w)
	schw = teil("WalSchwanz", Vector3(0, 0.65, 6.0), 0.0, w)
	for m in [fl, fr, schw]:
		m.visibility_range_end = 420.0
	bauch = kiste(Vector3(4.2, 3.6, 10.5), Vector3(0, -0.2, -0.6), w)
	licht(Vector3(0, 3.4, -5.0), Color(1.0, 0.82, 0.5), 14.0, 2.6, false, w)
	licht(Vector3(0, 0.0, 3.5), Color(0.5, 0.85, 1.0), 12.0, 1.8, false, w)
	licht(Vector3(0, 3.0, 3.4), Color(1.0, 0.78, 0.45), 10.0, 2.2)


func physik(_delta: float) -> void:
	w.transform = _lage(zust, t)
	bauch.disabled = zust != "wartet"
	if zust == "kommt" and t > KOMMT * 0.55:
		platz_da(Vector3.ZERO, 3.2, 7.0)


func nah(delta: float) -> void:
	var v := {"kreis": 0.9, "wartet": 0.5}.get(zust, 1.7) as float
	fl.rotation.z = sin(uhr * v) * 0.32
	fr.rotation.z = -sin(uhr * v) * 0.32
	schw.rotation.x = sin(uhr * v - 0.9) * 0.3
	gesang -= delta
	if gesang <= 0.0:
		gesang = randf_range(14.0, 24.0)
		ton("sz_wal", w.global_position, 8.0, randf_range(0.55, 0.8))
	for s in sitze:
		var p: Node3D = main._player(s)
		if p and zust in ["wartet", "flug"]:
			sp.sitzen(p)
			if s != main._my_id():
				p.global_position = w.to_global(sitz(sitze[s]))


func fahrt(_t: float) -> Vector3:
	return xf() * _lage(zust, t) * sitz(int(sitze.get(main._my_id(), 0)))


## Oben auf dem Wal lichtet sich der Nebel (zonen._lichtung): 1 = voller Nebel
func klar() -> float:
	return 1.0 if sp.fahrt_z != z or zust != "flug" else 0.0


func fahrt_ende() -> void:
	main.local_player.global_position = welt(Vector3(5.6, 0.3, -1.0))


func bitte(p: int, was: String, _i: int) -> void:
	if was == "horn" and zust == "kreis" and bei(p, welt(HORN), 5.0):
		sp.fx.rpc(z, "horn", [])
		_neu("kommt")
	elif was == "auf" and zust == "wartet" and t < WARTET - 0.5 and not sitze.has(p) and bei(p, welt(Vector3.ZERO), 9.0):
		for i in PLAETZE:
			if not i in sitze.values():
				sp.fx.rpc(z, "sitz", [p, i, WARTET - t + FLUG])
				return
		main._tell(p, "Auf dem Wal ist kein Platz mehr frei.")


func fx(was: String, d: Array) -> void:
	match was:
		"zust":
			zust = d[0]
			bahn = d[1]
			t = 0.0
			if zust in ["kommt", "heim"]:
				sitze = {}
				if sp.fahrt_z == z:
					main.local_player.ride_t = 1.0  # Flug vorbei: absteigen, auch wenn die eigene Uhr nachgeht (sonst schleppt er einen mit weg)
				_von()
			if zust in ["wartet", "flug"]:
				ton("sz_wal", welt(LANDE), 6.0, 0.7)
			if zust == "wartet" and not headless and node:
				for i in 4:
					main.chips(welt(P(i * 90.0, 4.0, 0.4)), Color(0.75, 0.68, 0.5), 16)
		"horn":
			ton("sz_horn", welt(HORN), 6.0)
		"sitz":
			sitze[d[0]] = d[1]
			ton("stein", welt(LANDE), -5.0, 0.9)
			if d[0] == main._my_id() and node:
				main.local_player.yaw = node.global_rotation.y
				main.notify_local("Festhalten! Gleich hebt der Wal ab.")
				sp.losfahren(z, float(d[2]))


func target() -> Array:
	if zust == "kreis" and schaut(welt(HORN), 3.2, 0.7):
		return ["horn"]
	if zust == "wartet" and t < WARTET - 0.5 and schaut(welt(Vector3(0, 2.2, -0.8)), 6.5, 0.6):
		return ["auf"]
	return []


func prompt(p: Array) -> String:
	return "[E] In das Horn blasen" if p[0] == "horn" else tr("[E] Auf den Holzwal setzen (fliegt in %d s)") % ceili(WARTET - t)


func use(p: Array) -> void:
	sp.req.rpc_id(1, z, p[0], 0)


func selbsttest() -> Array:
	var f := []
	for folge in [["kommt", "wartet"], ["wartet", "flug"], ["flug", "heim"]]:  # die Übergänge springen nicht
		von = Transform3D(Basis.IDENTITY, _kreis(bahn))
		var a := _lage(folge[0], DAUER[folge[0]]).origin
		var b := _lage(folge[1], 0.0).origin
		if a.distance_to(b) > 0.3:
			f.append("spaet wal sprung %s %s" % [str(folge), a.distance_to(b)])
	var alt := _runde(0.0)
	var tief := 99.0
	var hoch := 0.0
	for i in range(1, 201):
		var p := _runde(i / 200.0)
		if p.distance_to(alt) > 5.0:
			f.append("spaet wal hüpft bei %d" % i)
			break
		if Vector2(p.x, p.z).length() > 15.0:
			tief = minf(tief, p.y)
			hoch = maxf(hoch, Vector2(p.x, p.z).length())
		alt = p
	print("SPAET Wal: tiefster Punkt über dem Wald %.1f m, bis %.0f m weit" % [tief, hoch])
	if tief < 33.0:
		f.append("spaet wal zu tief %.1f" % tief)
	bitte(1, "auf", 0)
	if not sitze.is_empty() or zust != "kreis":
		f.append("spaet wal aufsitzen")
	return f


func bilder() -> Array:
	return [
		["", 0.45, P(20, 11.5, 0.2), Vector3(0, 2.2, 0), 0.05, _stell.bind("wartet", 3.0)],
		["_oben", 0.45, P(-10, 11.0, 0.2), Vector3(0, 1.0, 0), 1.15, _stell.bind("kreis", 1.0)],
		["_flug", 0.45, Vector3.ZERO, Vector3.ZERO, 0.0, _mitflug, 1],
		["_n", 0.0, P(-30, 11.5, 0.2), Vector3(0, 2.2, 0), 0.05, _stell.bind("wartet", 3.0)],
	]


func _stell(zu: String, tt: float) -> void:
	sitze = {}
	main.local_player.ride_t = -1.0
	sp.fahrt_z = 0
	bahn = 4.0
	zust = zu
	_von()
	t = tt


func _mitflug() -> void:
	_stell("flug", FLUG * 0.42)
	sitze = {main._my_id(): 4}
	sp.losfahren(z, 60.0)
	main.local_player.yaw = (xf() * _lage(zust, t + 1.2)).basis.get_euler().y
	main.local_player.pitch = -0.2
	main.zonen.licht_ziel(5.0)   # das Licht folgt sonst über Sekunden
	main.zonen.licht_ziel(5.0)
	main.env_res.fog_density = 0.0062
