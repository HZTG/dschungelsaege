extends "res://fernort.gd"
## Zone 12: das Mammutkind Momo steckt in einem Eisblock. Jeder Hieb zählt, nach je drei fällt ein Stück ab, am Ende schüttelt es sich frei.
## Danach: am Rüssel kraulen, dann pustet es alle, die davor stehen, hoch in die Luft. Seine Mama ist die Mammut-Dame auf dem Winterberg (schneeberg.gd).
## Stand: prog.fern.momo {n: Hiebe}

const PLATZ := AABB(Vector3(-5.0, 0, -5.5), Vector3(10.0, 6.0, 10.5))
const JE := 3
const STUECKE := 6
const GR := 1.15
const AXT_S := 0.5              # so schnell schlägt die Axt aufs Eis
const NACKEN := Vector3(0, 2.45, -1.15)
const PUST_WO := Vector3(0, 0, -5.0)
const PUST_R := 2.8
const PUST_S := 1.5
const REIHE_AB := [4, 3, 5, 1, 0, 2]        # in dieser Reihe fallen sie: oben zuerst
const SAGT := ["Tröööt! Das kitzelt!", "Noch mal! Noch mal!", "Meine Mama ist groß und schläft auf einem Berg aus Schnee.", "Achtung, ich hab Schnupfen!", "Du riechst nach Harz. Ich mag Harz."]

var eis: Array = []
var kopf: Node3D
var ohren: Array = []
var ruessel: Array = []
var leib: Node3D
var axt_t := 0.0
var los_n := 0                 # so viele Stücke sind hier schon ab
var pust := -1.0
var schuettel := 0.0
var frei_ab := 0.0           # Host


func _init() -> void:
	_fern("momo", 12, 5.0, "Momo im Eis", "Lumi: Brrr, da vorne ist es auf einmal eiskalt! Und in dem Eis bewegt sich etwas.")


func frei() -> bool:
	return x("n") >= JE * STUECKE


func aufbau() -> void:
	fern("MomoBoden")
	leib = gelenk(Vector3.ZERO)
	leib.scale = Vector3.ONE * GR
	fern("MomoLeib", Vector3.ZERO, leib)
	kopf = gelenk(NACKEN, leib)
	fern("MomoKopf", Vector3.ZERO, kopf)
	ohren = []
	for s in [1.0, -1.0]:
		var o := gelenk(Vector3(0.75 * s, 0.4, -0.25), kopf)
		fern("MomoOhr", Vector3.ZERO, o).rotation.y = 0.0 if s > 0.0 else PI
		ohren.append(o)
	ruessel = []
	var an: Node3D = kopf
	for i in 3:
		an = gelenk(Vector3(0, -0.1, -1.4) if i == 0 else Vector3(0, -0.6, 0), an)
		fern("MomoRuessel%d" % i, Vector3.ZERO, an)
		ruessel.append(an)
	eis = []
	var st := StandardMaterial3D.new()
	st.albedo_color = Color(0.72, 0.93, 1.0, 0.42)
	st.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st.roughness = 0.15
	st.rim_enabled = true
	for i in STUECKE:
		var e := fern("MomoEis%d" % i, Vector3.ZERO, null, GR)
		e.material_override = st
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eis.append(e)
	saeule(1.7, 3.6, Vector3(0, 0, 0.3))
	los_n = mini(x("n") / JE, STUECKE)
	for k in los_n:
		eis[REIHE_AB[k]].visible = false


func bild(delta: float) -> void:
	while los_n < mini(x("n") / JE, STUECKE):
		_faellt(REIHE_AB[los_n])
		los_n += 1
		if los_n == STUECKE:
			_erwacht()
	if x("n") == 0 and los_n > 0:   # neue Runde: wieder ganz im Eis
		los_n = 0
		for e in eis:
			e.visible = true
			e.transform = Transform3D(Basis().scaled(Vector3.ONE * GR), Vector3.ZERO)
	var wach := frei()
	axt_t = maxf(0.0, axt_t - delta)
	if not wach and axt_t <= 0.0 and main.local_player.chopping and not target(Vector3.ZERO).is_empty():   # die Axt geht auch, nicht nur [E]
		axt_t = AXT_S
		will()
	var hin := naechster()
	if hin != Vector3.INF:
		var w := clampf(atan2(-hin.x, -(hin.z - NACKEN.z)), -0.7, 0.7)
		kopf.rotation.y = lerp_angle(kopf.rotation.y, w * (1.0 if wach else 0.12), minf(1.0, delta * 3.0))
	schuettel = maxf(0.0, schuettel - delta)
	leib.rotation.z = sin(uhr * 34.0) * 0.09 * minf(1.0, schuettel) + (sin(uhr * 1.4) * 0.015 if wach else 0.0)
	var wackel := 0.35 if wach else 0.04
	for i in 2:
		ohren[i].rotation.y = (1.0 - 2.0 * i) * (sin(uhr * (2.2 if wach else 5.0)) * wackel - 0.1)
	var hoch := 0.0
	if pust >= 0.0:
		pust += delta
		hoch = -0.7 * smoothstep(0.0, 0.7, pust) if pust < 1.0 else lerpf(-0.7, 1.5, smoothstep(1.0, 1.35, pust)) * (1.0 - smoothstep(2.6, 3.4, pust))
		if pust > 3.5:
			pust = -1.0
	for i in 3:
		ruessel[i].rotation.x = (0.35 if i == 0 else 0.22) + sin(uhr * 1.3 + i * 0.7) * 0.12 * (1.0 if wach else 0.2) + hoch * (0.9 if i == 0 else 0.55)
		ruessel[i].rotation.z = sin(uhr * 0.9 + i) * 0.1 * (1.0 if wach else 0.0)


func _faellt(i: int) -> void:
	var e: Node3D = eis[i]
	var seite := Vector3(2.6 if i % 2 else -2.6, -2.2, (i % 3 - 1) * -1.6)
	var tw := e.create_tween().set_parallel()
	tw.tween_property(e, "position", seite, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(e, "rotation", Vector3(0.6, 0.3, -0.9 * signf(seite.x)), 0.7)
	tw.chain().tween_callback(e.hide)
	ton("z_kling", Vector3(0, 2, 0), 2.0, 0.7)
	main.chips(wo(Vector3(seite.x * 0.6, 1.5, seite.z)), Color(0.75, 0.93, 1.0), 26)


func _erwacht() -> void:
	schuettel = 1.8
	pust = -1.0
	ton("sz_horn", Vector3(0, 3, 0), 4.0, 1.5)
	for k in 6:
		main.chips(wo(Vector3(randf_range(-2, 2), 2.0, randf_range(-2, 2))), Color(0.85, 0.96, 1.0), 14)
	spaeter(1.6, func(): sagen("Tröööt! Endlich! Mir war so kalt!", Vector3(0, 5.2, -2.0), 5.0))


func fx(was: String, d: Array) -> void:
	match was:
		"hieb":
			ton("erz", Vector3(0, 2, -2), 0.0, randf_range(1.2, 1.5))
			main.chips(wo(Vector3(randf_range(-1.4, 1.4), randf_range(1.0, 3.0), -2.9)), Color(0.75, 0.93, 1.0), 9)
			for e in eis:
				if e.visible and e.position == Vector3.ZERO:
					pop(e, 0.02, 0.2)
		"pust":
			pust = 0.0
			ton("ziehen", Vector3(0, 1, -3.5), 2.0, 0.6)
			sagen(SAGT[int(d[0]) % SAGT.size()], Vector3(0, 5.2, -2.0), 3.5)
			spaeter(PUST_S - 0.3, func():
				ton("sz_horn", Vector3(0, 2, -3), 3.0, 1.7)
				ton("pusten", Vector3(0, 1, -4), 4.0, 0.8)
				for k in 5:
					main.chips(wo(PUST_WO + Vector3(randf_range(-1.5, 1.5), 0.6 + k * 0.7, randf_range(-1, 1))), Color(0.9, 0.97, 1.0), 10)
				if ich_hier().distance_to(PUST_WO) < PUST_R + 0.6:
					hopp(17.0))


func tat(s: int, _i: int) -> void:
	if not frei():
		merke("n", x("n") + 1)
		melde("hieb")
		if frei():
			frei_ab = uhr + 3.0   # hacken mehrere, kommt gleich noch ein Hieb: Momo soll sich erst freischütteln
			main._send_team(0, "Momo ist frei! Das Mammutkind war sehr lange im Eis. Kraul es am Rüssel, dann pustet es dich hoch.")
			lohn(leute(12.0), "splitter", 4, "Momo bedankt sich mit einem nassen Rüsselkuss.")
		return
	if uhr < frei_ab:
		return
	frei_ab = uhr + 4.0
	melde("pust", [randi() % SAGT.size()])
	lohn([main._player(s)], "splitter", 3, "Momo hat im geschmolzenen Eis etwas für dich gefunden.")


func target(_p: Vector3) -> Array:
	if drin == null or (frei() and pust >= 0.0):
		return []
	return ["momo"] if fk.schaut(wo(Vector3(0, 1.7, -2.6 if frei() else 0.0)), 6.2, 0.7) else []


func prompt(_t: Array) -> String:
	return "[E] Momo am Rüssel kraulen" if frei() else tr("[E] Das Eis weghacken (noch %d)") % (JE * STUECKE - x("n"))


func use(_t: Array) -> void:
	will()


func probe() -> Array:
	for k in JE * STUECKE:
		tat(1, 0)
	bild(0.1)
	if not frei() or los_n != STUECKE:
		return ["momo bleibt im Eis"]
	frei_ab = 0.0
	return []


func bilder() -> Array:
	return [["momo_eis", Vector3(-3.4, 0.2, -8.2), Vector3(0, 2.0, 0), 0.45, Callable()], ["momo_halb", Vector3(3.6, 0.2, -7.6), Vector3(0, 1.9, 0), 0.45, func():
			merke("n", 10)
			await get_tree().create_timer(1.6).timeout],
		["momo_frei", Vector3(-2.6, 0.2, -7.4), Vector3(0, 2.0, -0.6), 0.45, func():
			merke("n", JE * STUECKE)
			await get_tree().create_timer(3.4).timeout],
		["momo_pust", Vector3(5.6, 0.2, -6.4), Vector3(0, 2.2, -1.6), 0.45, func():
			fx("pust", [0])
			await get_tree().create_timer(1.5).timeout]]
