extends "res://mitfahrt.gd"
## vv-mitte, ab Zone 10: der Riesen-Elefant aus Holz. Über die Leiter klettern bis zu fünf Freunde hinauf. Wer vorne auf dem Kopf sitzt,
## lenkt den Rüssel mit dem Blick und spritzt mit [E] Wasser genau dorthin, wo er hinschaut. Wer getroffen wird, tropft und wird ausgelacht.
## Die anderen lassen ihn tröten. Allein stellt man sich ans Wasserfass und lässt sich selbst nass spritzen.
## Mit dem Wunsch "Regenbogen" (vv-kauf) steht nach jedem Spritzen ein Regenbogen hinter ihm.
## Mit dem Wunsch "Seifenblasen" kommt bei jedem zweiten Mal ein ganzer Schwarm Blasen aus dem Rüssel.

const OFF := Vector3(0, 0, 0.9)
const NACKEN := OFF + Vector3(0, 3.5, -1.45)       # wie art/wunschdinge.py
const RUESSEL := Vector3(0, -0.15, -1.3)           # am Kopf
const SPITZE := Vector3(0, 0.55, -1.75)            # am Rüssel
const SPITZE_WINKEL := 52.0
const FASS := OFF + Vector3(-2.3, 0, -2.6)
const LEITER := OFF + Vector3(1.62, 0, 0.45)
const G := 9.8
const DAUER := 1.1
const PAUSE := 1.7
const WEIT := 17.0
const NAHE := 3.0
const TREFFER := 1.9
const BOGEN := 9.0

var kopf_n: Node3D
var ruessel: Node3D
var ziel := OFF + Vector3(0, 0, -11)               # dorthin zeigt der Rüssel (lokal, am Boden)
var ziel_weich := ziel
var strahl_t := -1.0
var strahl_ziel := Vector3.ZERO
var blasen := false
var zaehler := 0
var platsch_da := false
var sende_t := 0.0
var troet := 9.0
var wasser: CPUParticles3D
var spritzer: CPUParticles3D
var schaum: CPUParticles3D
var bogen: MeshInstance3D
var bogen_t := -1.0              # so lange steht der Regenbogen noch


func _init() -> void:
	z = -12
	ab = 10
	plaetze = 5
	titel = "Riesen-Elefant"
	neu_text = "Klettert hinauf und spritzt eure Freunde nass!"
	icon = "wd_elefant"
	PLATZ = AABB(Vector3(-3.4, 0.1, -3.9), Vector3(6.8, 7, 7.8))


func _ort() -> void:
	ding("ElefantLeib", OFF)
	kopf_n = ding("ElefantKopf", NACKEN)
	ruessel = ding("ElefantRuessel", RUESSEL, 0.0, kopf_n)
	ding("Wasserfass", FASS)
	for x in [-0.82, 0.82]:
		for v in [-0.75, 1.45]:
			kiste(Vector3(1.05, 2.4, 1.05), OFF + Vector3(x, 1.2, v))
	kiste(Vector3(2.7, 2.9, 4.0), OFF + Vector3(0, 2.9, 0.4))
	kiste(Vector3(1.6, 1.0, 1.6), FASS + Vector3(0, 0.45, 0))
	wasser = _wurf(Color(0.62, 0.86, 1.0, 0.85), 90, 0.13)
	schaum = _wurf(Color(0.9, 0.95, 1.0, 0.55), 40, 0.3)
	var km := SphereMesh.new()
	km.radius = 0.17
	km.height = 0.34
	km.radial_segments = 8
	km.rings = 4
	schaum.mesh = km
	spritzer = partikel(Vector3.ZERO, Color(0.62, 0.86, 1.0, 0.85), 40, 0.7, Vector3(0, 4.0, 0), 0.5, 0.1, 9.0)
	spritzer.spread = 55.0


func _wurf(c: Color, menge: int, gr: float) -> CPUParticles3D:
	var p := partikel(Vector3.ZERO, c, menge, 1.0, Vector3(0, 1, 0), 0.08, gr, G)
	p.spread = 2.5
	return p


## Abwurf-Geschwindigkeit, damit das Wasser nach zeit Sekunden bei nach ankommt
static func flugzeit(von: Vector3, nach: Vector3) -> float:
	return 0.55 + 0.05 * Vector2(von.x - nach.x, von.z - nach.z).length()


static func wurf(von: Vector3, nach: Vector3, zeit: float) -> Vector3:
	return (nach - von) / zeit + Vector3(0, 0.5 * G * zeit, 0)


func spitze() -> Vector3:
	return kopf_n.transform * (ruessel.transform * SPITZE)


## Wohin schaut der eigene Spieler vom Kopf aus? (lokal, am Boden)
func _blick_ziel() -> Vector3:
	var lp = main.local_player
	var auge: Vector3 = NACKEN + Vector3(0, 2.2, 0)
	var w := wrapf(float(lp.yaw) - node.global_rotation.y, -PI, PI)
	var weite := clampf(auge.y / maxf(0.05, tan(-float(lp.pitch))) if lp.pitch < -0.05 else WEIT, NAHE, WEIT) if not lp.mob else 10.0
	w = clampf(w, -1.9, 1.9)
	return OFF * Vector3(1, 0, 1) + Vector3(-sin(w), 0, -cos(w)) * (weite + 1.5)


func sitz(i: int) -> Vector3:
	if i == 0:
		var k: Transform3D = kopf_n.transform if kopf_n else Transform3D(Basis(), NACKEN)
		return k * Vector3(0, 0.88, -0.05)
	return OFF + Vector3(-0.32 if i % 2 == 1 else 0.32, 4.18, 0.0 if i <= 2 else 0.9)


func sitz_dreh(i: int) -> Basis:
	return kopf_n.basis if i == 0 and kopf_n else Basis()


func ausstieg(i: int) -> Vector3:
	return OFF + Vector3(2.7, 0.3, 1.4 - i * 0.6)


func lauf(delta: float) -> void:
	troet += delta
	if strahl_t < 0.0:
		return
	var zeit := flugzeit(spitze(), strahl_ziel)
	var alt := strahl_t
	strahl_t += delta
	if alt < zeit and strahl_t >= zeit:
		ton("platsch" if not blasen else "blubber", strahl_ziel, -2.0)
		if multiplayer.is_server() and not blasen:
			var nass := []
			for p in main.players_node.get_children():
				if not gaeste.has(p.peer_id) and main._flat(p.global_position).distance_to(main._flat(welt(strahl_ziel))) < TREFFER:
					nass.append(p.peer_id)
			if not nass.is_empty():
				fx.rpc("nass", [nass])
	if strahl_t >= zeit + DAUER:
		strahl_t = -1.0


func _nah(delta: float) -> void:
	if sp().fahrt_z == z and gaeste.get(main._my_id(), -1) == 0:
		ziel = _blick_ziel()
		sende_t -= delta
		if sende_t <= 0.0:
			sende_t = 0.12
			zeig.rpc(ziel)
	elif not 0 in gaeste.values() and strahl_t < 0.0:
		ziel = OFF * Vector3(1, 0, 1) + Vector3(5.0 * sin(uhr * 0.35), 0, -11)
	ziel_weich = ziel_weich.lerp(strahl_ziel if strahl_t >= 0.0 and not 0 in gaeste.values() else ziel, minf(1.0, delta * 7.0))
	var hin := ziel_weich - NACKEN
	kopf_n.rotation = Vector3(0.03 * sin(uhr * 1.1), clampf(atan2(-hin.x, -hin.z), -1.0, 1.0), 0)
	var von := spitze()
	var v := wurf(von, ziel_weich, flugzeit(von, ziel_weich))
	var steil := atan2(v.y, Vector2(v.x, v.z).length())
	ruessel.rotation = Vector3(clampf(steil - deg_to_rad(SPITZE_WINKEL), -0.9, 0.5) + 0.5 * exp(-troet * 1.5) * absf(sin(troet * 9.0)), clampf(wrapf(atan2(-hin.x, -hin.z) - kopf_n.rotation.y, -PI, PI), -0.7, 0.7), 0)
	var spritzt := strahl_t >= 0.0 and strahl_t < DAUER
	for p in [wasser, schaum]:
		an(p, spritzt and (p == schaum) == blasen)
	if spritzt:
		var zeit := flugzeit(von, strahl_ziel)
		var w := wurf(von, strahl_ziel, zeit)
		var q := schaum if blasen else wasser
		q.position = von
		if blasen:  # Blasen schweben davon
			w = w * 0.55
			q.gravity = Vector3(0, 0.6, 0)
			q.spread = 18.0
			zeit = 3.2
		q.lifetime = zeit
		q.direction = w.normalized()
		q.initial_velocity_min = w.length() * (0.97 if not blasen else 0.5)
		q.initial_velocity_max = w.length() * (1.03 if not blasen else 0.9)
	var landet := strahl_t >= 0.0 and not blasen and strahl_t > flugzeit(von, strahl_ziel)
	_bogen(delta)
	spritzer.position = strahl_ziel + Vector3(0, 0.1, 0)
	an(spritzer, landet)


func _bogen(delta: float) -> void:
	if bogen_t < 0.0:
		return
	if bogen == null:
		bogen = teil("Regenbogen", Vector3(0, 0, 3.7), 0.0, null, "res://models/waldwunsch.glb")
		bogen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bogen_t -= delta
	var g := smoothstep(0.0, 1.0, minf(BOGEN - bogen_t, bogen_t))
	bogen.visible = g > 0.01
	bogen.scale = Vector3(0.58, maxf(0.01, 1.32 * g), 0.58)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func zeig(p: Vector3) -> void:
	if gaeste.get(multiplayer.get_remote_sender_id(), -1) == 0 and p.is_finite():
		ziel = p.limit_length(WEIT + 4.0)


# ---------------------------------------------------------------- Host

func wunsch(s: int, was: String, _i: int) -> void:
	if was == "troet" and troet > 1.6:
		fx.rpc("troet", [])
	elif was == "spritz" and strahl_t < 0.0:
		var auf := ziel
		if gaeste.get(s, -1) != 0:  # vom Fass aus: der Elefant trifft den, der drückt
			if gaeste.has(s) or 0 in gaeste.values():
				return
			auf = node.global_transform.affine_inverse() * main._player(s).global_position
		auf.y = 0.0
		zaehler += 1
		fx.rpc("strahl", [auf, zaehler % 2 == 0 and fk.wuensche.hat("seifenblasen")])


func passiert(was: String, d: Array) -> void:
	match was:
		"strahl":
			strahl_t = 0.0
			strahl_ziel = d[0]
			blasen = d[1]
			ton("spritz", spitze(), 0.0, 0.8)
			troet = 0.6
			if fk.wuensche.hat("regenbogen"):
				bogen_t = BOGEN if bogen_t < 0.0 else maxf(bogen_t, BOGEN - 1.0)
				ton("z_kling", Vector3(0, 5, 3.7), -3.0)
		"troet":
			troet = 0.0
			ton("sz_horn", NACKEN + Vector3(0, 0, -2), 0.0, 1.35)
		"nass":
			for s in d[0]:
				_nass(int(s))


## Der Getroffene tropft ein paar Sekunden
func _nass(s: int) -> void:
	var p: Node3D = main._player(s)
	if p == null or headless:
		return
	main.play_sfx("kicher", p.global_position, -2.0)
	main.float_text(p.global_position + Vector3(0, 2.7, 0), "Klatschnass!", Color(0.65, 0.88, 1.0), 44)
	var q := partikel(Vector3.ZERO, Color(0.62, 0.86, 1.0, 0.85), 22, 0.6, Vector3(0, -0.6, 0), 0.32, 0.07, 9.0)
	q.reparent(p, false)
	q.position = Vector3(0, 1.3, 0)
	q.emitting = true
	var tw := q.create_tween()
	tw.tween_interval(5.0)
	tw.tween_callback(func(): q.emitting = false)
	tw.tween_interval(1.0)
	tw.tween_callback(q.queue_free)


func stand() -> Array:
	return [ziel]


func setze(d: Array) -> void:
	if gaeste.get(main._my_id(), -1) != 0:
		ziel = d[0]


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if not steht() or gaeste.has(main._my_id()):
		return []
	var frei := range(plaetze).filter(func(i): return not i in gaeste.values())
	var k: int = main.interact.bester([[welt(LEITER + Vector3(0.2, 1.5, 0)), 3.6, 0.65], [welt(FASS + Vector3(0, 0.9, 0)), 3.6, 0.72]], self)
	if k == 0 and not frei.is_empty():
		return ["rein", frei[0]]
	return ["spritz"] if k == 1 and strahl_t < 0.0 and not 0 in gaeste.values() else []


func fahrt_target() -> Array:
	return ["spritz"] if gaeste.get(main._my_id(), -1) == 0 else ["troet"]


func prompt(p: Array) -> String:
	match p[0]:
		"rein":
			return "[E] Auf den Elefanten klettern"
		"spritz":
			return "[E] Wasser spritzen. Springen: absteigen" if gaeste.has(main._my_id()) else "[E] Nass spritzen lassen"
	return "[E] Tröten. Springen: absteigen"


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := _sitz_test("elefant")
	for d in [NAHE, 8.0, WEIT]:
		var von := NACKEN + Vector3(0, 0.4, -3)
		var nach := von * Vector3(1, 0, 1) + Vector3(0, 0, -d)
		var zeit := flugzeit(von, nach)
		if (von + wurf(von, nach, zeit) * zeit - Vector3(0, 0.5 * G * zeit * zeit, 0)).distance_to(nach) > 0.01:
			f.append("elefant Wasser verfehlt %.0f" % d)
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	lp.global_position = welt(FASS + Vector3(-1.6, 0.2, -0.8))
	req("spritz", 0)
	if strahl_t < 0.0 or strahl_ziel.distance_to(FASS + Vector3(-1.6, 0, -0.8)) > 0.4:
		f.append("elefant spritzt nicht %s" % strahl_ziel)
	req("spritz", 0)
	for i in 100:
		lauf(0.05)
	if strahl_t >= 0.0:
		f.append("elefant hört nicht auf")
	lp.global_position = o
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("elefant", Vector3(6.5, 0.5, -9.0), Vector3(0, 3.0, 0), 0.12)
	pose("elefant_leiter", Vector3(8.5, 0.5, -5.5), Vector3(0, 2.8, 0), 0.12)
	main.shot_posen.append(["elefant_drin", func():
		gaeste = {main._my_id(): 0}
		mein = 0
		sp().gaeste_dinge[z] = self
		sp().losfahren(z, LANGE)
		main.local_player.yaw = node.global_rotation.y + 0.25
		main.local_player.pitch = -0.38
		ziel = _blick_ziel()
		ziel_weich = ziel
		await get_tree().create_timer(0.5).timeout
		req("spritz", 0)])
	pose("elefant_strahl", Vector3(10.0, 0.5, -6.5), Vector3(0.0, 3.0, -4.0), 0.12, func():
		main.local_player.ride_t = -1.0
		sp().fahrt_z = 0
		gaeste = {}
		strahl_t = -1.0
		fx("strahl", [OFF + Vector3(-1.0, 0, -11), false]))
	pose("elefant_regenbogen", Vector3(8.0, 0.5, -10.0), Vector3(0.0, 3.6, 0), 0.12, func():
		main.prog.get_or_add("wuensche", {})["regenbogen"] = true
		fx("strahl", [OFF + Vector3(-1.0, 0, -11), false])
		bogen_t = BOGEN - 1.5)
	main.shot_posen.append(["elefant_nass", func():
		gaeste = {}
		bogen_t = 0.1
		strahl_t = -1.0
		main.day_time = 0.42
		main._pose(welt(Vector3(5.2, 0.5, -8.0)), welt(Vector3(1.2, 1.9, -4.6)), 0.0)
		var p: Node3D = freunde([-1])[0]
		p.global_position = welt(Vector3(1.5, 0.1, -5.0))
		p.target_pos = p.global_position
		p.target_yaw = main._yaw_to(p.global_position, main.local_player.global_position)
		fx("strahl", [Vector3(1.5, 0, -5.0), false])
		await get_tree().create_timer(0.9).timeout
		get_tree().create_timer(0.85).timeout.connect(fx.bind("nass", [[2]]))])
