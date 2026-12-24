extends "res://mitfahrt.gd"
## vv-mitte, ab Zone 8: das Tier-Karussell. Sechs Tiere aus Holz drehen sich im Kreis, zwei sind von Anfang an da, die anderen kauft man
## einzeln am Holzbrett (wuensche.gd). [E] schiebt an, von außen und vom Sattel aus. Je mehr Freunde schieben, desto schneller dreht es sich,
## und die Spieluhr im Dach spielt im selben Tempo mit. Hört das Schieben auf, läuft es langsam aus.

const TIERE := [["TierKapi", ""], ["TierFrosch", ""], ["TierTukan", "tier_tukan"], ["TierKrokodil", "tier_krokodil"], ["TierAffe", "tier_affe"], ["TierSchildkroete", "tier_schildkroete"]]
const SATTEL := [1.13, 1.17, 1.26, 1.1, 1.28, 1.16]    # Höhe der Sitzfläche, wie art/wunschdinge.py
const RADIUS := 3.2
const SCHNELL := 1.5                  # Drehung je Sekunde bei vollem Tempo (Bogenmaß)
const SCHUB := 0.16
const AUS := 26.0                     # Sekunden von voll bis Stillstand
## Eigene kleine Walzer-Melodie: Halbtöne über dem tiefsten Ton, -1 = Pause. Drei Schläge je Takt
const MELODIE := [7, 12, 16, 14, 12, 9, 7, -1, 7, 9, 11, 12, 14, 17, 21, 19, 16, 12, 14, -1, 11, 7, -1, -1, 7, 12, 16, 14, 12, 9, 5, -1, 9, 12, 11, 9, 7, 11, 14, 17, 14, 11, 12, -1, 7, 12, -1, -1]

var winkel := 0.0
var tempo := 0.0                      # 0 bis 1
var spiel_weg := 0.0                  # so weit ist die Spieluhr
var note := -1
var letzter := {}
var rund: Node3D
var tiere := {}                       # Platz -> Node3D


func _init() -> void:
	z = -11
	ab = 8
	plaetze = TIERE.size()
	titel = "Tier-Karussell"
	neu_text = "Setzt euch auf ein Tier und schiebt gemeinsam an!"
	icon = "wd_karussell"
	PLATZ = AABB(Vector3(-5.4, 0.1, -5.4), Vector3(10.8, 7, 10.8))


func _ort() -> void:
	ding("KarussellBoden")
	rund = ding("KarussellRund")
	tiere = {}
	kiste(Vector3(1.3, 5.0, 1.3), Vector3(0, 2.5, 0))
	var c := CylinderShape3D.new()
	c.radius = 4.3
	c.height = 0.3
	var cs := kiste(Vector3.ONE, Vector3(0, 0.15, 0))
	cs.shape = c
	laterne(Vector3(0, 3.9, 0), 9.0)
	_tiere_stellen()


func da_ist(i: int) -> bool:
	return TIERE[i][1] == "" or fk.wuensche.hat(TIERE[i][1])


func platz_da(i: int) -> bool:
	return da_ist(i)


static func tier_ort(i: int, w: float, uhr_: float) -> Vector3:
	var a := deg_to_rad(i * 60.0) - w
	return Vector3(sin(a) * RADIUS, 0.62 + 0.24 * sin(uhr_ * 1.0 + i * 2.1), -cos(a) * RADIUS)


## Blick in Fahrt-Richtung
static func tier_dreh(i: int, w: float) -> float:
	return PI / 2.0 - deg_to_rad(i * 60.0) + w


func _tiere_stellen() -> void:
	for i in TIERE.size():
		if da_ist(i) and not tiere.has(i):
			tiere[i] = ding(TIERE[i][0], Vector3.ZERO, 0.0)
		if tiere.has(i):
			tiere[i].position = tier_ort(i, winkel, spiel_weg * 2.6)
			tiere[i].rotation.y = tier_dreh(i, winkel)


func sitz(i: int) -> Vector3:
	return tier_ort(i, winkel, spiel_weg * 2.6) + Basis(Vector3.UP, tier_dreh(i, winkel)) * Vector3(0, SATTEL[i] - 0.42, 0.26)


func sitz_dreh(i: int) -> Basis:
	return Basis(Vector3.UP, tier_dreh(i, winkel))


func ausstieg(i: int) -> Vector3:
	var o := tier_ort(i, winkel, 0.0) * Vector3(1, 0, 1)
	return o.normalized() * 5.6 + Vector3(0, 0.3, 0)


func lauf(delta: float) -> void:
	tempo = maxf(0.0, tempo - delta / AUS)
	var dreh := SCHNELL * tempo * delta
	winkel = fposmod(winkel + dreh, TAU)
	spiel_weg += dreh
	if sp().fahrt_z == z and main.local_player and not main.local_player.mob:  # der Blick dreht sich mit
		main.local_player.yaw += dreh


func _nah(_delta: float) -> void:
	rund.rotation.y = winkel
	_tiere_stellen()
	var n := int(spiel_weg / 0.21)
	if n != note:
		note = n
		var h: int = MELODIE[n % MELODIE.size()]
		if h >= 0 and tempo > 0.04:
			ton("spieluhr", Vector3(0, 4.4, 0), -5.0, 0.72 * pow(2.0, (h - 7) / 12.0), true)
		if n % 3 == 0 and tempo > 0.04:
			ton("holzblock", Vector3(0, 4.4, 0), -17.0, 0.7, true)
	var lp = main.local_player
	if lp and lp.ride_t < 0.0 and tempo > 0.1:  # wer auf der Scheibe steht, rutscht sanft herunter
		var l: Vector3 = node.global_transform.affine_inverse() * lp.global_position
		if Vector2(l.x, l.z).length() < 4.3 and l.y < 2.5:
			lp.push = node.global_basis * (Vector3(l.x, 0, l.z).normalized() * 6.0)


# ---------------------------------------------------------------- Host

func wunsch(s: int, was: String, _i: int) -> void:
	var ms := Time.get_ticks_msec()
	if was != "schub" or ms - int(letzter.get(s, -9999)) < 450:
		return
	letzter[s] = ms
	fx.rpc("schub", [minf(1.0, tempo + SCHUB)])


func passiert(was: String, d: Array) -> void:
	if was != "schub":
		return
	if tempo < 0.05:
		ton("klingel", Vector3(0, 3, 0), -4.0, 1.1)
	tempo = float(d[0])
	ton("schwung", Vector3(0, 1.2, 0), -8.0, 0.8 + 0.4 * tempo)


func stand() -> Array:
	return [winkel, tempo]


func setze(d: Array) -> void:
	tempo = float(d[1])
	var weg := wrapf(float(d[0]) - winkel, -PI, PI)
	winkel = fposmod(winkel + (weg if absf(weg) > 0.6 else weg * 0.3), TAU)


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if not steht():
		return []
	if tempo < 0.25:
		var i := _platz_im_blick(5.0, 0.8)
		if i >= 0:
			return ["rein", i]
	return ["schub"] if fk.schaut(node.global_position + Vector3(0, 1.4, 0), 7.2, 0.6) else []


func fahrt_target() -> Array:
	return ["schub"]


func prompt(p: Array) -> String:
	if p[0] == "rein":
		return "[E] Auf das Tier setzen"
	return "[E] Schwung geben. Springen: absteigen" if gaeste.has(main._my_id()) else "[E] Karussell anschieben"


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	tempo = 0.0
	f.append_array(_sitz_test("karussell"))
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	var w = main.prog.get("wuensche")
	main.prog.erase("wuensche")
	lp.global_position = welt(ausstieg(2))
	req("rein", 2)
	if not gaeste.is_empty():
		f.append("karussell Tier ist noch nicht gekauft")
	for i in 12:
		letzter.clear()
		req("schub", 0)
	if not is_equal_approx(tempo, 1.0):
		f.append("karussell Tempo %.2f" % tempo)
	req("schub", 0)
	for i in int(AUS * 30.0) + 5:
		var alt := tier_ort(0, winkel, spiel_weg * 2.6)
		lauf(1.0 / 30.0)
		if alt.distance_to(tier_ort(0, winkel, spiel_weg * 2.6)) > 0.25:
			f.append("karussell springt")
			break
	if tempo > 0.0:
		f.append("karussell hält nicht an")
	if w != null:
		main.prog["wuensche"] = w
	lp.global_position = o
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	var alle := func(n: int):
		for i in n:
			if TIERE[i][1] != "":
				main.prog.get_or_add("wuensche", {})[TIERE[i][1]] = true
	pose("karussell", Vector3(2.0, 0.5, -12.0), Vector3(0, 2.4, 0), 0.08)
	pose("karussell_voll", Vector3(-3.0, 0.5, -10.5), Vector3(0, 2.2, 0), 0.08, func():
		alle.call(6)
		winkel = 0.6)
	pose("karussell_nacht", Vector3(1.0, 0.5, -11.0), Vector3(0, 2.4, 0), 0.08, func():
		main.day_time = 0.95)
	main.shot_posen.append(["karussell_drin", func():
		main.day_time = 0.42
		main.prog.wuensche["tier_affe"] = true
		tempo = 0.0
		gaeste = {main._my_id(): 0}
		mein = 0
		sp().gaeste_dinge[z] = self
		sp().losfahren(z, LANGE)
		main.local_player.yaw = (node.global_basis * sitz_dreh(0)).get_euler().y
		main.local_player.pitch = -0.1])
	pose("karussell_freunde", Vector3(-2.0, 0.5, -7.5), Vector3(0, 1.7, 0), 0.0, func():
		alle.call(6)
		main.day_time = 0.42
		winkel = 0.4
		tempo = 0.0
		gaeste = {}
		freunde([0, 1, 5]))
