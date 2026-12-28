extends "res://spaet_ding.gd"
## Runde 204, Zone 18: der Flattervogel Flori. Ein Holzvogel mit vierzehn Metern Spannweite sitzt auf einem Mast. Wer im Laufrad rennt, lässt ihn
## mit den Flügeln schlagen, zu mehreren geht es schneller. Der Wind faucht drüben aus dem Windkessel und hebt jeden hoch, der darauf steht.
## Ist genug Schwung da, steigt er am Mast hinauf, dreht sich im Kreis und lässt Federn regnen. Jeder Rechner meldet dem Host, wie schnell
## der eigene Spieler im Rad läuft, der Host verteilt die Summe, Tempo und Schwung rechnen alle gleich.

const G204 := "res://models/spaet204.glb"
const TURM := Vector3(0, 0, 3.2)
const SITZ := Vector3(0, 10.2, 3.2)
const RAD := Vector3(-4.7, 3.2, -1.8)
const RR := 2.83
const KESSEL := Vector3(4.9, 0, -2.4)
const WIND_R := 2.35
const SCHNELL := 5.0                   # so schnell läuft man, wenn man nicht rennt (m/s)
const VOLL := 15.0                     # so viele Sekunden braucht einer allein
const LEER := 28.0
const FLUG := 22.0
const STEIGT := 4.6

var laeufer := {}                      # Host: Spieler -> [Tempo m/s, wann ms]
var soll := 0.0                        # Tempo der Lauffläche, das alle zusammen wollen
var kraft := 0.0                       # Summe aller, 1 = einer läuft
var tempo := 0.0
var schwung := 0.0                     # 0..1
var t := -1.0                          # Flug
var belohnt := false
var dreh := 0.0
var schlag := 0.0
var alt_schlag := 0
var meld_t := 0.0
var gemeldet := 0.0
var halt := false                      # nur für Bilder
var rad: Node3D
var vogel: Node3D
var fluegel: Array = []
var aussen: Array = []
var schnabel: Array = []
var blasen: CPUParticles3D
var federn: CPUParticles3D


func _ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(G204, mesh, pos, ry, eltern)


func bauen() -> void:
	_ding("VogelTurm", TURM).visibility_range_end = 420.0
	vogel = Node3D.new()
	vogel.position = SITZ
	node.add_child(vogel)
	_ding("VogelStange", Vector3.ZERO, 0.0, vogel)
	_ding("VogelKoerper", Vector3.ZERO, 0.0, vogel).visibility_range_end = 420.0
	schnabel = [_ding("SchnabelOben", Vector3(0, 3.0, -3.35), 0.0, vogel), _ding("SchnabelUnten", Vector3(0, 2.85, -3.35), 0.0, vogel)]
	fluegel = []
	aussen = []
	for s in [1.0, -1.0]:
		var g := Node3D.new()
		g.scale.x = s
		vogel.add_child(g)
		var innen := _ding("FluegelInnen", Vector3(0.95, 1.75, -0.5), 0.0, g)
		innen.visibility_range_end = 420.0
		fluegel.append(innen)
		var a := _ding("FluegelAussen", Vector3(3.35, 0, 0), 0.0, innen)
		a.visibility_range_end = 420.0
		aussen.append(a)
	_ding("RadGestell", Vector3(RAD.x, 0, RAD.z))
	rad = _ding("Laufrad", RAD)
	_ding("Windkessel", KESSEL)
	blasen = staub(KESSEL + Vector3(0, 0.4, 0), Color(0.72, 0.85, 0.5), 26, 1.5, Vector3(0, 6.5, 0), 1.6, 0.16)
	federn = staub(SITZ + Vector3(0, STEIGT + 1.0, 0), Color(1.0, 0.75, 0.3), 46, 5.0, Vector3(0, -1.0, 0), 6.0, 0.34, 0.5)
	blasen.emitting = false
	federn.emitting = false
	# Boden im Rad: unten flach, zu beiden Seiten hinauf
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in 15:
		var w := deg_to_rad(-70.0 + 10.0 * i)
		var p := RAD + Vector3(0, -cos(w) * RR, sin(w) * RR)
		a.append(p + Vector3(-1.62, 0, 0))
		b.append(p + Vector3(1.62, 0, 0))
	band(a, b)
	for s in [-1.0, 1.0]:  # Stufe zum Hineinsteigen, hinten und vorn die Pfosten
		kiste(Vector3(0.6, 0.27, 5.0), Vector3(RAD.x + s * 1.85, 0.135, RAD.z))
		for q in [-1.0, 1.0]:
			rohr(0.24, 3.8, Vector3(RAD.x + s * 1.55, 0, RAD.z + q * 3.7))
	rohr(1.8, 0.8, TURM)
	rohr(0.9, 9.0, TURM)
	rohr(2.7, 0.33, KESSEL)
	licht(Vector3(0, 9.0, -4.5), Color(1.0, 0.84, 0.55), 14.0, 2.2)
	licht(Vector3(RAD.x, 5.6, -7.0), Color(1.0, 0.84, 0.55), 9.0, 1.6)
	_stellen(0.0)


## so stark bläst es aus dem Kessel
func wind() -> float:
	return 1.0 if t >= 0.0 and t < FLUG - 2.0 else smoothstep(0.12, 0.85, schwung)


func _stellen(delta: float) -> void:
	var hoch := smoothstep(0.5, 4.0, t) * (1.0 - smoothstep(FLUG - 4.5, FLUG - 0.5, t)) if t >= 0.0 else 0.0
	var wild := maxf(schwung, hoch)
	schlag += delta * lerpf(1.2, 6.2, wild)
	var auf := sin(schlag) * lerpf(0.05, 0.75, wild) + lerpf(-0.15, 0.12, wild)
	for i in 2:
		fluegel[i].rotation.z = auf
		aussen[i].rotation.z = lerpf(-0.35, 0.0, wild) + sin(schlag - 0.9) * lerpf(0.04, 0.6, wild)
	vogel.position = SITZ + Vector3(0, STEIGT * hoch - 0.25 * wild * sin(schlag), 0)
	vogel.rotation = Vector3(-0.1 * hoch, smoothstep(2.0, FLUG - 5.0, t) * TAU * 2.0 if t >= 0.0 else 0.0, 0.05 * sin(uhr * 0.8))
	var ruft := absf(sin(t * 5.0)) if t >= 1.0 and fmod(t, 6.0) < 2.2 else 0.12 * wild
	schnabel[0].rotation.x = 0.3 * ruft
	schnabel[1].rotation.x = -0.5 * ruft
	rad.rotation.x = dreh


func lauf(delta: float) -> void:
	if halt:
		return
	if multiplayer.is_server():
		_host(Time.get_ticks_msec())
	tempo = move_toward(tempo, soll, delta * (9.0 if absf(soll) > absf(tempo) else 3.5))
	dreh = fposmod(dreh + tempo / RR * delta, TAU)
	if t < 0.0:
		schwung = clampf(schwung + delta * (kraft / VOLL if kraft > 0.05 else -1.0 / LEER), 0.0, 1.0)
		if schwung >= 1.0 and multiplayer.is_server():
			sp.fx.rpc(z, "flug", [])
		return
	t += delta
	schwung = maxf(0.0, schwung - delta / FLUG)
	if t > 7.0 and not belohnt:
		belohnt = true
		if multiplayer.is_server():
			for p in main.players_node.get_children():
				if bei(p.peer_id, mitte(), 16.0) and not sp.lohn(p.peer_id, z, 8.0, "harz", 2, 1, "Flori kreischt vor Freude und lässt etwas fallen."):
					main._tell(p.peer_id, "Flori fliegt eine Ehrenrunde. Eine Belohnung gibt es nach der Nacht im Camp wieder.")
	if t > FLUG:
		t = -1.0
		schwung = 0.0


## Host: wer sich eine Weile nicht meldet, läuft nicht mehr. Laufen zwei gegeneinander, steht das Rad still
func _host(ms: int) -> void:
	var s := 0.0
	var k := 0.0
	for p in laeufer.keys():
		if ms - int(laeufer[p][1]) > 1500:
			laeufer.erase(p)
			continue
		s += float(laeufer[p][0])
		k += clampf(absf(float(laeufer[p][0])) / SCHNELL, 0.0, 1.4)
	var neu := clampf(s / maxi(1, laeufer.size()), -9.0, 9.0)
	k *= clampf(absf(neu) / 2.0, 0.0, 1.0)
	if absf(neu - soll) > 0.3 or absf(k - kraft) > 0.1 or k == 0.0 and kraft != 0.0:
		sp.fx.rpc(z, "tempo", [neu, k])


func bitte(p: int, was: String, i: int) -> void:
	if was == "lauf" and bei(p, welt(RAD - Vector3(0, 2.0, 0)), 5.0):
		laeufer[p] = [clampf(i / 10.0, -9.0, 9.0), Time.get_ticks_msec()]


func fx(was: String, d: Array) -> void:
	match was:
		"tempo":
			soll = float(d[0])
			kraft = float(d[1])
		"flug":
			t = 0.0
			belohnt = false
			ton("bird", welt(SITZ), 10.0, 0.45)
			ton("schwung", welt(SITZ), 6.0, 0.6)
			if not headless and main.local_player and main.local_player.global_position.distance_to(mitte()) < 40.0:
				main.notify_local("Flori hebt ab! Schnell auf den Windkessel, da geht es hoch hinaus.")


func im_rad(l: Vector3) -> bool:
	return absf(l.x - RAD.x) < 1.6 and absf(l.z - RAD.z) < 2.6 and l.y > 0.2 and l.y < 2.6


func physik(delta: float) -> void:
	var lp = main.local_player
	if lp == null or halt or lp.ride_t >= 0.0:
		return
	var l := hier(lp.global_position)
	if im_rad(l):
		var v: float = -(xf().basis.inverse() * lp.velocity).z   # nach vorn laufen = der Boden läuft nach hinten
		var weit := l.z - RAD.z
		var schub := tempo * delta
		if signf(schub) != signf(weit) or absf(weit) < 1.5:  # wer stehen bleibt, wird nur ein Stück mitgenommen
			lp.global_position += xf().basis * Vector3(0, 0, schub)
		meld_t -= delta
		if meld_t <= 0.0 or absf(v - gemeldet) > 1.5 and meld_t < 0.35:
			meld_t = 0.5
			gemeldet = v
			sp.req.rpc_id(1, z, "lauf", int(v * 10.0))
	elif gemeldet != 0.0:
		gemeldet = 0.0
		meld_t = 0.0
		sp.req.rpc_id(1, z, "lauf", 0)
	var w := wind()
	if w > 0.03 and l.y < 9.0 and Vector2(l.x - KESSEL.x, l.z - KESSEL.z).length() < WIND_R:
		var h := 0.5 + 5.0 * w + 0.35 * sin(uhr * 2.0)
		lp.velocity.y = maxf(lp.velocity.y, clampf((h - l.y) * 2.6, -3.0, 6.0))


func nah(delta: float) -> void:
	_stellen(delta)
	an(blasen, wind() > 0.08)
	blasen.speed_scale = 0.5 + 0.8 * wind()
	an(federn, t > 3.0 and t < FLUG - 5.0)
	var n := int(schlag / TAU)
	if n != alt_schlag:
		alt_schlag = n
		if maxf(schwung, 0.0 if t < 0.0 else 1.0) > 0.1:
			ton("wusch", welt(SITZ), 2.0 + 6.0 * schwung, 0.55)
	if absf(tempo) > 0.5 and int(dreh * 6.0) != int((dreh - tempo / RR * delta) * 6.0):
		ton("ratter", welt(RAD), -10.0, 0.8 + 0.05 * absf(tempo))


func stand() -> Array:
	return [schwung, t, tempo, soll, kraft] if schwung > 0.0 or t >= 0.0 or absf(tempo) > 0.1 else []


func setze(d: Array) -> void:
	if absf(schwung - float(d[0])) > 0.05:
		schwung = float(d[0])
	if absf(t - float(d[1])) > 0.6:
		t = float(d[1])
		belohnt = true
	soll = float(d[3])
	kraft = float(d[4])


func selbsttest() -> Array:
	var f := []
	laeufer = {}
	bitte(1, "lauf", 50)
	if not laeufer.is_empty():
		f.append("vogel läuft von weit weg")
	var ms := Time.get_ticks_msec()
	var voll := func(l: Dictionary) -> float:
		schwung = 0.0
		t = -1.0
		laeufer = l
		var s := 0.0
		while t < 0.0 and s < 60.0:
			for p in laeufer:
				laeufer[p][1] = Time.get_ticks_msec()
			lauf(0.1)
			s += 0.1
		return s
	var einer: float = voll.call({1: [5.0, ms]})
	var fuenf: float = voll.call({1: [5.0, ms], 2: [5.0, ms], 3: [5.0, ms], 4: [5.0, ms], 5: [5.0, ms]})
	if einer > 25.0 or fuenf > einer * 0.5 or t < 0.0:
		f.append("vogel hebt nicht ab (allein %.1f s, zu fünft %.1f s)" % [einer, fuenf])
	belohnt = true
	if wind() < 0.9:
		f.append("vogel kein Wind im Flug")
	if voll.call({1: [5.0, ms], 2: [-5.0, ms]}) < 50.0:
		f.append("vogel dreht gegeneinander")
	laeufer = {}
	t = 0.0
	belohnt = true
	for i in 700:
		lauf(0.1)
		if node:
			nah(0.1)
	if t >= 0.0 or schwung > 0.0 or absf(tempo) > 0.01 or wind() > 0.01:
		f.append("vogel hört nicht auf (%.1f, %.2f, %.2f)" % [t, schwung, tempo])
	if not im_rad(RAD + Vector3(0, -2.5, 0)) or im_rad(KESSEL + Vector3(0, 0.5, 0)):
		f.append("vogel Rad verfehlt")
	return f


func bilder() -> Array:
	var so := func(s: float, e: float, sch: float):
		halt = true
		t = s
		schwung = e
		schlag = sch
	return [
		["", 0.42, P(-16, 18.0, 1.0), Vector3(0, 6.8, 0), 0.3, so.bind(-1.0, 0.0, 0.0)],
		["_rad", 0.42, P(-62, 11.0, 1.6), Vector3(-3.0, 3.6, 0), 0.12, so.bind(-1.0, 0.7, 0.9)],
		["_flug", 0.42, P(14, 20.5, 1.0), Vector3(0, 8.6, 0), 0.4, so.bind(5.4, 1.0, 1.2)],
		["_n", 0.0, P(-20, 18.0, 1.0), Vector3(0, 7.0, 0), 0.32, so.bind(-1.0, 0.8, 5.2)],
	]
