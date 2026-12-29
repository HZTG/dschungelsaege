extends "res://weg219.gd"
## Runde 219, Zone 7: die Trockenfahrt. Kapitän Otter schippert mit einem Boot durch den Nebel. Ohne Wasser: unten schauen vier Füße heraus.
## Einsteigen und mitfahren (bis zu vier), und unterwegs rufen. Wer genug Lärm macht, weckt den Nebel-Neck: Er kommt mit Schlafmütze aus der Pfütze und will Ruhe.
## Das Boot fährt nach der gemeinsamen Uhr. Stand: prog.fern.kahn {n: Mal geweckt}

const PLATZ := AABB(Vector3(-3.4, 0, -2.6), Vector3(6.8, 2.6, 5.0))
const WEIT := 11.0
const FAHRT := 17.0
const PAUSE := 5.0
const LAUT := 6                # so viele Rufe, dann ist er wach
const NECK := Vector3(1.2, 0, -0.6)
const SITZ := [Vector3(-0.45, 0.94, -0.75), Vector3(0.45, 0.94, -0.75), Vector3(-0.45, 0.94, 0.35), Vector3(0.45, 0.94, 0.35)]
const AHOI := ["Ahoi! Seit drei Jahren kein Wasser gesehen. Kurs halten!", "Land in Sicht! Schon wieder! Überall Land!", "Wir sinken nicht! Das ist mein bestes Boot!", "Rechts ein Eisberg! Nein. Ein Stein. Trotzdem ausweichen!",
	"Alle Mann an Bord? Ich zähle: einer. Das bin ich.", "Vorsicht, hier ist das Meer besonders trocken!"]
const RUF := ["AHOOOI!", "MANN ÜBER BORD!", "WANN SIND WIR DA?", "LAUTER! DIE FISCHE SCHLAFEN NOCH!", "ICH SEHE NEBEL!", "HUUUP! HUUUP!"]
const NECKT := ["RUHE! Ich schlafe seit 400 Jahren und jetzt DAS!", "Schon wieder ihr! Ich habe morgen früh nichts vor!", "Wisst ihr, wie spät es ist? Ich auch nicht! RUHE!"]

var boot: Node3D
var fuesse: Array = []
var ruder: Array = []
var kapitaen: Dictionary
var neck: Node3D
var tafel: Label3D
var reit := -1
var h_laut := 0
var plauder := 3.0


func _init() -> void:
	_auftritt("kahn", 7, 3.6, "Trockenfahrt", "Lumi: Da fährt ein Boot durch den Nebel. Mitten im Wald. Ich sehe kein Wasser. Aber ich sehe Füße!")


func stellen() -> void:
	mod("ka_pfuetze", NECK)
	neck = mod("ka_nessie", NECK + Vector3(0, -4.6, 0))
	neck.visible = false
	mod("ka_tafel", Vector3(-2.0, 0, -0.6), null, 1.0, 0.3)
	saeule(0.85, 1.9, Vector3(-2.0, 0, -0.6))
	tafel = fk.schild(drin, "", Vector3(-2.0, 1.4, -0.6) + Vector3(0, 0, -0.1).rotated(Vector3.UP, 0.3), 34, Color(0.1, 0.22, 0.36), PI + 0.3)
	_tafel()
	boot = gelenk(pfad(0))
	mod("ka_boot", Vector3.ZERO, boot)
	fuesse = []
	ruder = []
	for i in 4:
		fuesse.append(mod("ka_fuss", Vector3(-0.4 if i % 2 == 0 else 0.4, 0.5, -0.8 if i < 2 else 0.8), boot, 1.0))
	for s in [-1.0, 1.0]:
		ruder.append(mod("ka_ruder", Vector3(1.15 * s, 1.15, 0.9), boot))
	kapitaen = tier("otter", Vector3.ZERO, 0.0, 1.5, "hut_kapitaen")
	kapitaen["starr"] = true


func _tafel() -> void:
	tafel.text = tr("TROCKENFAHRT\nBitte leise!\nNeck geweckt: %d-mal") % x("n")


## [x auf dem Weg, Fahrtrichtung, fährt gerade]
func plan() -> Array:
	var t := takt(2.0 * (FAHRT + PAUSE))
	var hin := t < FAHRT + PAUSE
	var u := clampf(fposmod(t, FAHRT + PAUSE) / FAHRT, 0.0, 1.0)
	u = u - sin(TAU * u) / TAU * 0.5
	return [lerpf(-WEIT, WEIT, u if hin else 1.0 - u), 1.0 if hin else -1.0, u > 0.01 and u < 0.99]


func lauf(delta: float) -> void:
	var p := plan()
	var v: Vector3 = (pfad(p[0] + 0.5) - pfad(p[0] - 0.5)) * float(p[1])
	boot.position = pfad(p[0]) + Vector3(0, 0.06 * absf(sin(uhr * 6.0)) if p[2] else 0.0, 0)
	boot.rotation = Vector3(0.03 * sin(uhr * 2.2), lerp_angle(boot.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 1.6)), 0.05 * sin(uhr * 3.0) if p[2] else 0.0)
	for i in 4:
		fuesse[i].rotation.x = 0.7 * sin(uhr * 9.0 + (PI if i in [1, 2] else 0.0)) if p[2] else 0.0
	for i in 2:
		ruder[i].rotation = Vector3(0.7 * sin(uhr * 2.6), 0, (0.6 + 0.25 * cos(uhr * 2.6)) * (1.0 if i == 0 else -1.0) * -1.0) if p[2] else Vector3(0, 0, -0.9 if i == 0 else 0.9)
	kapitaen.n.position = boot.transform * Vector3(0, 0.64, 1.15)
	kapitaen.n.rotation.y = boot.rotation.y
	plauder -= delta
	if plauder < 0.0 and akt == "" and naechster(18.0) != Vector3.INF:
		plauder = randf_range(9.0, 13.0)
		sag(kapitaen, AHOI[randi() % AHOI.size()], 3.6, "br_mann", 1.3)
	if akt == "wach":
		_neck()
	if reit >= 0:
		var lp = main.local_player
		if Input.is_action_just_pressed("jump") and lp._playing():
			_aussteigen()
		else:
			lp.velocity = Vector3.ZERO
			lp.global_position = boot.global_transform * SITZ[reit]


func _aussteigen() -> void:
	main.local_player.global_position = boot.global_transform * Vector3(-1.9 if reit % 2 == 0 else 1.9, 0.5, 0)
	reit = -1
	hopp(3.0)


func _neck() -> void:
	neck.visible = at > 0.6 and at < 8.6
	var hoch := smoothstep(0.6, 1.5, at) * (1.0 - smoothstep(7.6, 8.6, at))
	neck.position = NECK + Vector3(0, -4.6 + 4.6 * hoch, 0)
	var zu := boot.position - NECK
	neck.rotation = Vector3(0.05 * sin(uhr * 1.7), atan2(-zu.x, -zu.z), 0.06 * sin(uhr * 1.2))
	if beim(0.6):
		ton("blubber", NECK, 4.0, 0.6)
		ton("plumps", NECK, 4.0, 0.6)
		spritz(NECK + Vector3(0, 0.6, 0), Color(0.45, 0.68, 0.66), 26)
		if main._flat(main.local_player.global_position).distance_to(node.position) < 16.0:
			main.local_player.shake(0.3)
	if beim(1.7):
		sagen(NECKT[(int(dat[0]) - 1) % NECKT.size()], NECK + Vector3(0, 4.9, 0), 3.8)
		ton("br_mann", NECK, 4.0, 0.55)
	if beim(5.2):
		kapitaen.tun = ""
		sag(kapitaen, ["Das war der Wind. Ein sehr müder Wind.", "Weiterfahren! Ganz leise! AHOOOI! Ups.", "Der wohnt hier zur Miete."][int(dat[0]) % 3], 3.0, "br_mann", 1.3)
		_tafel()
	if beim(7.6):
		ton("blubber", NECK, 2.0, 0.7)
	if at > 9.0:
		akt = ""


func beginn() -> void:
	if akt == "ruf":
		var p = main._player(int(dat[0]))
		if p:
			sagen(RUF[int(dat[1]) % RUF.size()], node.global_transform.affine_inverse() * p.global_position + Vector3(0, 2.6, 0), 1.6)
		ton("sz_horn" if int(dat[1]) % 6 == 5 else "huhu", boot.position, 2.0, 0.9)
		pop(boot, 0.06, 0.3)
		akt = ""


func host(delta: float) -> void:
	super(delta)
	if h_laut > 0 and leute(20.0).is_empty():
		h_laut = 0


func tat(s: int, _i: int) -> void:
	if ruhe > 0.0:
		return
	h_laut += 1
	melde("ruf", [s, h_laut - 1])
	if h_laut >= LAUT:
		h_laut = 0
		merke("n", x("n") + 1)
		los("wach", [x("n")], 11.0)
		lohn(leute(16.0), "kokos", 2, "Der Neck wirft 2 Kokosnüsse nach dir. Er hat gut geworfen, du hast gut gefangen.")


func target(p: Vector3) -> Array:
	if drin == null:
		return []
	if reit >= 0:
		return ["kahn", 1] if akt == "" else []
	return ["kahn", 0] if main._flat(p).distance_to(boot.global_position) < 4.2 and fk.schaut(boot.global_position + Vector3(0, 1.0, 0), 5.5, 0.6) else []


func prompt(t: Array) -> String:
	return "[E] Laut rufen" if t[1] == 1 else "[E] Einsteigen"


func use(t: Array) -> void:
	if t[1] == 1:
		will(0)
		return
	for i in SITZ.size():
		if main.players_node.get_children().all(func(p): return p == main.local_player or p.global_position.distance_to(boot.global_transform * SITZ[i]) > 0.5):
			reit = i
			main.notify_local("Spring, dann steigst du wieder aus.")
			main.play_sfx("huiii", null, -5.0)
			return


func _abbau() -> void:
	reit = -1
	super()


func probe() -> Array:
	var f := []
	use(["kahn", 0])
	bild(0.1)
	if reit < 0 or main.local_player.global_position.distance_to(boot.global_transform * SITZ[reit]) > 1.0:
		f.append("kahn: man sitzt nicht im Boot")
	_aussteigen()
	for i in LAUT:
		tat(1, 0)
	if x("n") != 1:
		f.append("kahn: der Neck wacht nicht auf")
	tat(1, 0)
	if h_laut != 0:
		f.append("kahn: Rufen zählt, obwohl er schon wach ist")
	durch("wach", [1], 11.0)
	if akt != "" or neck.visible:
		f.append("kahn: der Neck geht nicht wieder schlafen")
	return f


func bilder() -> Array:
	var b := ["kahn", Vector3(0, 0, -11.0), Vector3(0, 1, -5.0), 0.45, Callable(), 0.0]
	b[4] = func():
		while plan()[2] or absf(plan()[0]) < 5.0:   # am Ende vom Weg steht es kurz
			await get_tree().process_frame
		b[1] = pfad(plan()[0] - 6.0 * signf(plan()[0])) + Vector3(0, 0, -1.0)
		b[2] = pfad(plan()[0]) + Vector3(0, 1.0, 0)
	return [b, ["kahn_neck", Vector3(-1.0, 0, -8.6), Vector3(0.6, 2.2, 0), 0.45, foto("wach", [1], 2.6), 0.12]]
