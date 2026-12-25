extends "res://spaetbau.gd"
## Update 199, ab Zone 17: der Riesen-Nussknacker. Einer legt ihm eine Riesennuss ins Maul, einer zieht am Hebel. Dreimal beißt er zu, dann
## springt die Schale auf, und aus der Nuss kommt jedes Mal etwas anderes. Acht Überraschungen gibt es. Daten: prog.nuesse [Nummern].

const MAUL := Vector3(0, 4.0, -0.95)
const KORB := Vector3(1.9, 0.06, -1.6)
const HEBEL := Vector3(-1.7, 0.4, -0.6)
const T_FLUG := 0.9
const T_KNACK := 1.7
const T_RAUS := 2.5
const T_ENDE := 11.0
## [Modell, Größe, Satz, wie es sich bewegt]
const DRIN := [["UeMaus", 1.5, "Eine Maus! Sie hatte es sich gerade gemütlich gemacht.", "rund"], ["UeKueken", 1.4, "Ein Küken! Es wollte wohl kein Ei sein.", "huepft"],
	["UeBlume", 1.8, "Eine Blume! Die wächst einfach überall.", "waechst"], ["UeFrosch", 1.6, "Ein Frosch! Er hat es sehr eilig.", "weg"],
	["UeSchnecke", 1.6, "Eine Schnecke! Sie war schon seit letztem Jahr unterwegs.", "kriecht"], ["UeGoldnuss", 1.5, "Eine goldene Nuss! Leider zu hart für ihn.", "dreht"],
	["UhrFigur0", 0.7, "Ein winziger Holzfäller! Er sucht den Ausgang.", "rund"], ["Riesennuss", 0.6, "Noch eine Nuss! Da hat jemand sehr gut eingepackt.", "huepft"]]
const HUNGER := ["Hunger!", "Nuss, bitte!", "Ich beiße nur Nüsse.", "Klack, klack!", "Kein Brokkoli!"]

var voll_ := false            # eine Nuss steckt im Maul
var nuss_t := 9.0
var knack_t := -1.0
var was_drin := 0
var gebissen := 0
var kiefer: MeshInstance3D
var hebel: MeshInstance3D
var nuss: MeshInstance3D
var haelften: Array = []
var ding_n: MeshInstance3D
var blase_n: Label3D
var krumen: CPUParticles3D
var ruft_t := 6.0


func _init() -> void:
	z = -32
	ab = 17
	plaetze = 0
	titel = "Nussknacker"
	neu_text = "Gebt ihm eine Riesennuss und zieht am Hebel!"
	icon = "sb_nuss"
	PLATZ = AABB(Vector3(-2.7, 0.1, -2.4), Vector3(5.4, 6, 4.8))


func _ort() -> void:
	ding("NkLeib")
	kiefer = ding("NkKiefer", Vector3(0, 3.95, -0.55))
	hebel = ding("NkHebel", HEBEL)
	ding("NussKorb", KORB)
	nuss = ding("Riesennuss")
	haelften = [ding("NussHaelfte"), ding("NussHaelfte")]
	ding_n = MeshInstance3D.new()
	ding_n.material_override = main.zonen.blick_stoff
	node.add_child(ding_n)
	blase_n = fk.blase(node, 6.6)
	blase_n.visible = false
	krumen = partikel(MAUL, Color(0.65, 0.45, 0.27), 30, 0.9, Vector3(0, 3.5, -2.0), 0.3, 0.12, 9.0)
	krumen.one_shot = true
	krumen.explosiveness = 0.9
	krumen.spread = 60.0
	kiste(Vector3(3.0, 5.6, 2.2), Vector3(0, 2.8, 0))
	kiste(Vector3(1.5, 0.9, 1.5), KORB + Vector3(0, 0.4, 0))
	_stellen()


func hatten() -> Array:
	return main.prog.get("nuesse", [])


func lauf(delta: float) -> void:
	nuss_t += delta
	if knack_t < 0.0:
		return
	knack_t += delta
	while gebissen < 3 and knack_t >= T_KNACK * (gebissen + 1) / 3.0:
		gebissen += 1
		ton("knack" if gebissen == 3 else "klack", MAUL, 3.0 if gebissen == 3 else 0.0, 0.7)
		if gebissen == 3:
			voll_ = false
			if krumen:
				krumen.restart()
				krumen.emitting = true
	if knack_t >= T_RAUS and gebissen == 3:
		gebissen = 4
		ton("boing", MAUL, -2.0, 1.2)
		if blase_n:
			blase_n.text = tr(DRIN[was_drin][2])
			blase_n.visible = true
	if knack_t >= T_ENDE:
		knack_t = -1.0
		if blase_n:
			blase_n.visible = false


func _nah(delta: float) -> void:
	_stellen()
	ruft_t -= delta
	if ruft_t <= 0.0 and knack_t < 0.0:
		blase_n.visible = not blase_n.visible and not voll_ and in_der_naehe(16.0)
		if blase_n.visible:
			blase_n.text = tr(HUNGER.pick_random())
			ton("klack", MAUL, -4.0, 0.8)
		ruft_t = 2.5 if blase_n.visible else randf_range(8.0, 15.0)


func _stellen() -> void:
	var offen_ := 0.0
	if knack_t >= 0.0 and knack_t < T_KNACK:
		var x := knack_t / T_KNACK * 3.0  # bei 1, 2 und 3 ist das Maul zu
		offen_ = 0.5 * (cos(x * PI * 0.5) if x < 1.0 else absf(sin(x * PI)))
	elif voll_:
		offen_ = 0.5
	elif blase_n and blase_n.visible and knack_t < 0.0:
		offen_ = 0.25 * absf(sin(uhr * 9.0))
	kiefer.rotation.x = -offen_
	hebel.rotation.z = -0.4 + (0.9 * sin(clampf(knack_t / 0.7, 0.0, 1.0) * PI) if knack_t >= 0.0 else 0.0)
	nuss.visible = voll_
	if voll_:
		var u := clampf(nuss_t / T_FLUG, 0.0, 1.0)
		nuss.position = (KORB + Vector3(0, 1.0, 0)).lerp(MAUL, u) + Vector3(0, 7.0 * u * (1.0 - u), 0)
		nuss.rotation.x = u * 9.0
	var seit := knack_t - T_KNACK
	for i in 2:
		haelften[i].visible = seit >= 0.0 and seit < 3.0
		if haelften[i].visible:
			var q := -1.0 if i == 0 else 1.0
			haelften[i].position = Vector3(q * minf(2.3, seit * 2.6), maxf(0.45, MAUL.y + 3.0 * seit - 8.0 * seit * seit), MAUL.z - minf(1.1, seit * 1.4))
			haelften[i].rotation = Vector3(minf(seit, 1.0) * 7.0, 0, q * 0.3)
	ding_n.visible = knack_t >= T_RAUS
	if not ding_n.visible:
		return
	var d: Array = DRIN[was_drin]
	ding_n.mesh = main.glb_mesh(SB, d[0])
	var s := knack_t - T_RAUS
	var gr: float = float(d[1]) * (1.0 - smoothstep(T_ENDE - 0.7, T_ENDE, knack_t))
	var platz := Vector3(0, 0.04, -3.4)
	if s < 0.8:  # hüpft aus dem Maul auf den Boden
		var u := s / 0.8
		ding_n.position = MAUL.lerp(platz, u) + Vector3(0, 3.0 * u * (1.0 - u), 0)
		ding_n.rotation = Vector3(0, 0, 0)
	else:
		s -= 0.8
		var dreh := 0.0
		match d[3]:
			"rund":
				platz = Vector3(sin(s * 2.0) * 1.7, 0.04 + 0.12 * absf(sin(s * 12.0)), -3.4 - 0.8 + cos(s * 2.0) * 0.8)
				dreh = -s * 2.0 + PI * 0.5
			"huepft":
				platz.y += 1.1 * absf(sin(s * 4.0))
				dreh = s
			"waechst":
				gr *= 1.0 + minf(1.6, s * 0.5)
				dreh = sin(s) * 0.4
			"weg":
				platz += Vector3(0.5 * sin(s), 1.2 * absf(sin(s * 3.5)), -0.75 * s)
			"kriecht":
				platz.x += -0.1 * s
				dreh = PI * 0.5
			"dreht":
				platz.y += 0.6 + 0.2 * sin(s * 2.0)
				dreh = s * 3.0
		ding_n.position = platz
		ding_n.rotation = Vector3(0, dreh, 0)
	ding_n.scale = Vector3.ONE * maxf(0.01, gr)


# ---------------------------------------------------------------- Host

func wunsch(_s: int, was: String, _i: int) -> void:
	if knack_t >= 0.0:
		return
	if was == "nuss" and not voll_:
		fx.rpc("nuss", [])
	elif was == "hebel" and voll_ and nuss_t >= T_FLUG:
		var neue: Array = range(DRIN.size()).filter(func(i): return not i in hatten())
		var k: int = (neue if not neue.is_empty() else range(DRIN.size())).pick_random()
		if not neue.is_empty():
			main.prog["nuesse"] = hatten() + [k]
			main.sync_prog.rpc(main.prog)
			if neue.size() == 1:
				main._send_team(0, "Der Nussknacker hat euch jetzt alle acht Überraschungen gezeigt!")
		fx.rpc("knack", [k])


func passiert(was: String, d: Array) -> void:
	if was == "nuss":
		voll_ = true
		nuss_t = 0.0
		if blase_n:
			blase_n.visible = false
		ton("schwung", KORB, 0.0, 0.8)
	elif was == "knack":
		was_drin = int(d[0])
		knack_t = 0.0
		gebissen = 0
		ton("creak", HEBEL, 0.0, 1.3)


func stand() -> Array:
	return [voll_, knack_t, was_drin]


func setze(d: Array) -> void:
	voll_ = bool(d[0])
	was_drin = int(d[2])
	if absf(knack_t - float(d[1])) > 0.6:
		knack_t = float(d[1])
		gebissen = 0 if knack_t < T_KNACK / 3.0 else (4 if knack_t >= T_RAUS else 3)


func target(_p: Vector3) -> Array:
	if not steht() or knack_t >= 0.0:
		return []
	var k := im_blick([[KORB + Vector3(0, 0.8, 0), 4.0, 0.65], [HEBEL + Vector3(-0.3, 1.2, 0), 4.0, 0.65], [Vector3(0, 2.5, -1.2), 5.0, 0.7]])
	if k < 0:
		return []
	return ["hebel"] if voll_ else ["nuss"]


func prompt(p: Array) -> String:
	return "[E] Am Hebel ziehen" if p[0] == "hebel" else "[E] Dem Nussknacker eine Nuss geben (%d von %d Überraschungen)" % [hatten().size(), DRIN.size()]


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("nuesse")
	main.prog.erase("nuesse")
	_davor(func():
		req("hebel", 0)
		if knack_t >= 0.0:
			f.append("nussknacker knackt ohne Nuss")
		for i in DRIN.size():
			req("nuss", 0)
			lauf(1.0)
			req("hebel", 0)
			for j in 60:
				lauf(0.2)
				_stellen())
	if hatten().size() != DRIN.size() or knack_t >= 0.0 or voll_:
		f.append("nussknacker %s" % [hatten()])
	main.prog.erase("nuesse")
	if alt != null:
		main.prog["nuesse"] = alt
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("sb_nuss", Vector3(-1.2, 0.5, -9.5), Vector3(0, 3.0, 0), 0.1, func():
		set_process(false)
		voll_ = true
		nuss_t = 2.0
		_stellen())
	pose("sb_nuss_auf", Vector3(1.5, 0.5, -10.0), Vector3(0, 2.6, -1), 0.06, func():
		voll_ = false
		was_drin = 0
		knack_t = T_RAUS + 1.6
		_stellen())
