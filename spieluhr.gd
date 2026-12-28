extends "res://spaetbau.gd"
## Update 199, ab Zone 24: die Riesen-Spieluhr. Viermal kurbeln, dann klappt der Deckel auf, die Scheibe dreht sich zu "Alle Vögel sind schon da",
## und kleine Holzfiguren mit den Namen von allen, die je hier Holz gehackt haben, tanzen im Kreis. Vier Freunde können mitfahren.

const KURBELN := 4
const KURBEL := Vector3(3.3, 0.55, 0)
const ACHTEL := 0.36
const LIED := [0, 2, 4, 7, 5, 7, 5, 4, 3, 4, 2, 0, 1, 1, 0, -1, 4, 4, 3, 3, 2, 4, 2, 1, 4, 4, 3, 3, 2, 4, 2, 1, 0, 2, 4, 7, 5, 7, 5, 4, 3, 4, 2, 0, 1, 1, 0, -1]
const RUNDEN := 3
const T_AUF := 2.0
const NAMEN := ["Opa", "Lumi", "Rosi", "Bobo", "Fritz"]

var kurbeln := 0                 # so oft gekurbelt
var lz := -1.0
var winkel := 0.0
var kurbel_t := 9.0
var gespielt := 0
var scheibe: Node3D
var deckel: MeshInstance3D
var kurbel: MeshInstance3D
var figuren: Array = []
var licht: OmniLight3D


func _init() -> void:
	z = -36
	ab = 24
	plaetze = 4
	titel = "Riesen-Spieluhr"
	neu_text = "Dreht an der Kurbel und fahrt mit euren Figuren im Kreis!"
	icon = "sb_uhr"
	PLATZ = AABB(Vector3(-3.6, 0.1, -3.8), Vector3(7.2, 6, 7.4))


func _ort() -> void:
	ding("UhrKasten")
	scheibe = Node3D.new()
	scheibe.position.y = 0.72
	node.add_child(scheibe)
	ding("UhrScheibe", Vector3.ZERO, 0.0, scheibe)
	deckel = ding("UhrDeckel", Vector3(0, 0.92, 3.0))
	kurbel = ding("UhrKurbel", KURBEL)
	for i in 5:
		var m := ding("UhrFigur%d" % i, rund(i * 72.0, 1.75, 0.1), -deg_to_rad(i * 72.0), scheibe)
		var l: Label3D = fk.schild(m, "", Vector3(0, 1.95, 0), 40, Color(1, 0.96, 0.85))
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 10
		l.visibility_range_end = 25.0
		figuren.append([m, l])
	licht = OmniLight3D.new()
	licht.light_color = Color(1, 0.85, 0.6)
	licht.light_energy = 0.0
	licht.omni_range = 9.0
	licht.position = Vector3(0, 3.2, 0)
	node.add_child(licht)
	kiste(Vector3(5.0, 0.9, 5.0), Vector3(0, 0.45, 0))
	kiste(Vector3(6.4, 0.9, 2.4), Vector3(0, 0.45, 0))
	kiste(Vector3(2.4, 0.9, 6.4), Vector3(0, 0.45, 0))
	schild("SPIELUHR", Vector3(0, 0.42, -3.81), 40, Color(0.28, 0.16, 0.07))
	_stellen()


static func dauer() -> float:
	return T_AUF + LIED.size() * ACHTEL * RUNDEN + 2.0


## Wer je hier war, dann die Leute aus dem Camp
func wer_tanzt() -> Array:
	var n: Array = main.stats.keys().filter(func(k): return not str(k).begins_with("_"))
	n.sort_custom(func(a, b): return float(main.stats[a].get("baeume", 0)) > float(main.stats[b].get("baeume", 0)))
	return (n + NAMEN).slice(0, 5)


func lauf(delta: float) -> void:
	kurbel_t += delta
	if lz < 0.0:
		return
	lz += delta
	var tempo := smoothstep(T_AUF * 0.5, T_AUF + 1.0, lz) * (1.0 - smoothstep(dauer() - 2.5, dauer() - 0.5, lz))
	winkel += delta * 0.7 * tempo
	while gespielt < LIED.size() * RUNDEN and lz >= T_AUF + gespielt * ACHTEL:
		var n: int = LIED[gespielt % LIED.size()]
		note(n, Vector3(0, 1.6, 0), -2.0)
		if gespielt % 4 == 0:
			note(maxi(0, n - 2) if n >= 0 else -1, Vector3(0, 1.2, 0), -9.0)
		gespielt += 1
	if lz >= dauer():
		lz = -1.0
		if multiplayer.is_server():
			for s in gaeste.keys():
				fx.rpc("raus", [s])


func offen_() -> float:
	return 0.0 if lz < 0.0 else smoothstep(0.0, T_AUF, lz) * (1.0 - smoothstep(dauer() - 1.2, dauer(), lz))


func _nah(_delta: float) -> void:
	_stellen()


func _stellen() -> void:
	var o := offen_()
	scheibe.rotation.y = winkel
	deckel.rotation.x = -deg_to_rad(82.0) if lz < 0.0 else -deg_to_rad(82.0 + 8.0 * o)
	kurbel.rotation.x = kurbeln * PI * 0.5 + smoothstep(0.0, 0.5, kurbel_t) * PI * 2.0 + (winkel * 3.0 if lz >= 0.0 else 0.0)
	licht.light_energy = 1.6 * o
	var takt := maxf(0.0, lz - T_AUF) / (ACHTEL * 2.0)
	var namen: Array = wer_tanzt()
	for i in figuren.size():
		var m: Node3D = figuren[i][0]
		m.position.y = 0.1 + 0.22 * absf(sin((takt + i * 0.5) * PI)) * o
		m.rotation.y = -deg_to_rad(i * 72.0) + sin(takt * PI * 0.5 + i) * 0.7 * o
		(figuren[i][1] as Label3D).text = str(namen[i])


func sitz(i: int) -> Vector3:
	return rund(36.0 + 72.0 * i - rad_to_deg(winkel), 2.45, 0.92)


func sitz_dreh(i: int) -> Basis:
	return Basis(Vector3.UP, winkel - deg_to_rad(36.0 + 72.0 * i))


func ausstieg(i: int) -> Vector3:
	return Vector3(-1.5 + i, 0.4, -4.4)


# ---------------------------------------------------------------- Host

func wunsch(_s: int, was: String, _i: int) -> void:
	if was == "kurbeln" and lz < 0.0 and kurbel_t > 0.4:
		fx.rpc("kurbeln", [kurbeln + 1])


func passiert(was: String, d: Array) -> void:
	if was != "kurbeln":
		return
	kurbeln = int(d[0])
	kurbel_t = 0.0
	ton("zahnrad" if main.sfx.has("zahnrad") else "klack", KURBEL, 0.0, 0.8 + 0.1 * kurbeln)
	if kurbeln >= KURBELN:
		kurbeln = 0
		lz = 0.0
		gespielt = 0
		ton("creak", Vector3(0, 1, 3), 0.0, 0.9)


func stand() -> Array:
	return [kurbeln, lz, winkel]


func setze(d: Array) -> void:
	kurbeln = int(d[0])
	if absf(lz - float(d[1])) > 0.5:
		lz = float(d[1])
		gespielt = clampi(ceili((lz - T_AUF) / ACHTEL), 0, LIED.size() * RUNDEN)
	if absf(winkel - float(d[2])) > 0.15:
		winkel = float(d[2])


func target(_p: Vector3) -> Array:
	if not steht():
		return []
	if lz < 0.0 and im_blick([[KURBEL + Vector3(0.6, 0.5, 0), 3.6, 0.6]]) >= 0:
		return ["kurbeln"]
	var i := _platz_im_blick(4.2, 0.7)
	return ["rein", i] if i >= 0 else []


func fahrt_target() -> Array:
	return ["kurbeln"] if lz < 0.0 else []


func prompt(p: Array) -> String:
	if p[0] == "rein":
		return "[E] Auf die Spieluhr setzen"
	return "[E] An der Kurbel drehen (%d von %d)" % [kurbeln, KURBELN]


func selbsttest() -> Array:
	var f := _sitz_test("spieluhr")
	_davor(func():
		for i in KURBELN:
			lauf(0.5)
			req("kurbeln", 0)
			req("kurbeln", 0))
	if lz < 0.0:
		f.append("spieluhr geht nicht an")
	lauf(T_AUF + 5.0)
	if gespielt < 10 or winkel <= 0.0 or offen_() < 0.9:
		f.append("spieluhr spielt nicht %d" % gespielt)
	for i in 700:
		lauf(0.1)
	if lz >= 0.0 or gespielt != LIED.size() * RUNDEN:
		f.append("spieluhr hört nicht auf")
	if wer_tanzt().size() != 5:
		f.append("spieluhr Figuren")
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("sb_uhr", Vector3(1.8, 0.5, -10.0), Vector3(0, 2.4, 0), 0.05, func():
		set_process(false)
		lz = 12.0
		winkel = 0.5
		_stellen())
