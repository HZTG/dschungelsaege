extends "res://nacht217.gd"
## Runde 217 (i9) Der Mond braucht Hilfe: seine Birne ist durchgebrannt, und der Hausmeister vom Mond (ein Pinguin mit Bauhelm) kommt nicht dran.
## Ihr baut die längste Leiter der Welt: Sprossen annageln, Stämme bringen, festhalten, wenn sie wackelt (sonst fallen oben Sprossen herunter).
## Was in einer Nacht nicht fertig wird, steht in der nächsten noch da (prog.wald216.nacht.leiter, in Prozent). Dann fahren alle im Korb hinauf,
## drehen die alte Birne heraus und die neue hinein. Beim nächsten Mal hat der Hausmeister eine andere Farbe dabei.
## Der Mond hat hier kein Gesicht und sagt nichts, das gehört mond.gd. Am Nachthimmel ändert sich nur die Scheibe, nie die Helligkeit der Nacht.
## Gefahren wird wie auf dem Karussell über spaetzonen.gd (gaeste_dinge, Nummer Z).
## st: o, ph (da, bau, bereit, hoch, oben, runter, fertig), n (Sprossen-Stücke), wa (Wackeln), h (Höhe Korb), korb [Spieler], s (Drehungen), mal

const Z := -77
const STUECKE := 38
const FUSS_H := 2.35
const HOCH := 76.0            # so weit fährt der Korb
const KORB := Vector3(0, 0, 1.95)
const SOCKEL := Vector3(0, HOCH + 4.1, 4.9)       # Fassung unten am Mond
const SITZ := [Vector3(-0.28, 0.12, 0.25), Vector3(0.28, 0.12, 0.25), Vector3(-0.28, 0.12, -0.25), Vector3(0.28, 0.12, -0.25)]
const HAUER := 52.0           # so viele Schläge braucht einer allein ohne ein einziges Stück Holz
const DREH := 8               # Drehungen je Birne
const FARBEN := [Color(1.0, 0.97, 0.86), Color(1.0, 0.62, 0.85), Color(0.55, 1.0, 0.9), Color(1.0, 0.8, 0.4)]
const BIRNEN := ["Standard-Birne, vier Milliarden Jahre Garantie", "Birne in Rosa, war im Angebot", "Birne in Türkis, passt zu den Fröschen", "Birne in Gold, die gute für Besuch"]
const HALLO := ["HALLO! Die Birne vom Mond ist durch!", "Ersatz habe ich. Aber keine Leiter. Und sehr kurze Beine."]
## ab so viel Prozent sagt der Hausmeister das einmal
const HOEHE := [[12, "Schon höher als der Bär! Also, als der sitzende Bär."], [28, "Die Vögel haben sich beschwert. Sie wollen Fenster in der Leiter."], [45, "Wir haben gerade eine Wolke durchbohrt. Sie ist beleidigt."],
	[60, "Eine Eule fragt, ob das Zimmer im 14. Stock noch frei ist."], [78, "Da oben ist es so kalt, dass meine Nase niest. Ohne mich."], [92, "Ich kann den Mond schon riechen! Kein Käse. Staub. Da hat 4000 Jahre keiner gewischt."]]
const FERTIG := "FERTIG! Die längste Leiter der Welt! Bitte alle in den Korb. Und keiner schaut nach unten. Da unten ist nämlich unten."
const WACKEL := ["Sie WACKELT! Festhalten! Nicht MICH, die Leiter!", "Achtung, von oben kommt gleich Holz! Viel Holz!"]
const PLUMPS := ["Drei Sprossen weg. Macht nichts, die waren sowieso für Anfänger.", "Aua. Mein Helm. Mein schöner Helm."]
const DREHT := ["Linksrum! LINKS! Das andere Links!", "Vorsicht, die ist noch heiß! Ach nein, sie ist ja kaputt.", "Nicht runterfallen lassen! Da unten stehe ICH!"]
const RAUS := "Da steht: Vier Milliarden Jahre Garantie. Abgelaufen: gestern. TYPISCH!"
const DANK := ["Der Mond scheint wieder! Rechnung geht aufs Haus. Welches Haus? Na, eures.", "Gute Arbeit! Falls einer fragt: Ich war das. Allein. Mit links.", "Nächste Woche ist die Sonne dran. Da nehmen wir aber Topflappen mit."]
const KUGEL := "shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec3 farbe : source_color = vec3(1.0);
uniform float hell = 0.0;
void fragment() { ALBEDO = COLOR.rgb * mix(vec3(0.30, 0.32, 0.42), farbe * 1.35, hell); }"

var hilf := {}                # Host: wer mitgeholfen hat
var halt_t := 0.0             # Host: jemand hält fest
var zug := 0.0                # Host: Schwung am Seil
var send_t := 0.0
var ab_t := -1.0              # Host: Abfahrt
var gesagt_h := 0             # Host: letzter Satz zur Höhe
var gaeste := {}              # für spaetzonen.gd: Spieler -> Platz
var boden := Vector3.ZERO     # hier steigt man aus
var himmel_neu := true


func _init() -> void:
	titel_n = "Der Mond ist kaputt!"
	satz_n = "Seine Birne ist durchgebrannt. Im Wald ruft jemand um Hilfe, der eine neue dabei hat."
	farbe = Color(1.0, 0.9, 0.55)
	ruf = ["hammer", 0.9]
	radius_n = 4.8
	kleinster = 3.4


func anfang(o: Vector3) -> Dictionary:
	hilf.clear()
	var best := o             # die Leiter geht gerade nach oben: möglichst weit weg von den Kronen
	var frei := _luft(o)
	for v in 24:
		var q := o + Vector3(randf_range(-14.0, 14.0), 0, randf_range(-14.0, 14.0))
		if _luft(q) > frei and passt(q, platz_r):
			frei = _luft(q)
			best = q
	var alt := int(stand("nacht").get("leiter", 0))
	gesagt_h = 0
	while gesagt_h < HOEHE.size() and HOEHE[gesagt_h][0] <= alt:
		gesagt_h += 1
	halt_t = 0.0
	zug = 0.0
	ab_t = -1.0
	return {"o": best, "ph": "da", "n": maxf(2.0, alt * STUECKE / 100.0), "wa": 0.0, "h": 0.0, "korb": [], "s": 0, "mal": int(stand("nacht").get("mondleiter", 0))}


func kahl() -> Array:
	return [[o_(), 3.2]]


## Abstand zur nächsten Krone
func _luft(o: Vector3) -> float:
	var d := 14.0
	for i in main._trees_near(o, 14.0):
		d = minf(d, main.tree_pos(i).distance_to(main._flat(o)) - minf(5.0, main.tree_h(i) * 0.3))
	return d


# ---------------------------------------------------------------- Host

func host_takt(delta: float) -> void:
	for s in st.korb.duplicate():
		if main._player(s) == null:
			_korb(st.korb.filter(func(x): return x != s))
	halt_t = maxf(0.0, halt_t - delta)
	zug = maxf(0.0, zug - delta)
	send_t -= delta
	match str(st.ph):
		"bau":
			var wa := maxf(0.0, float(st.wa) - delta * (0.55 if halt_t > 0.0 else 0.02))
			if not leute(o_(), 25.0).is_empty():
				_weiter(delta * 0.07)         # der Hausmeister hämmert auch ein bisschen
			st.wa = wa
			if st.ph == "bau" and send_t <= 0.0:
				send_t = 0.2
				_werte.rpc(float(st.n), wa, 0.0)
		"bereit":
			if ab_t >= 0.0:
				ab_t -= delta
				var nah := leute(o_(), 14.0).size()
				if st.korb.is_empty():
					ab_t = -1.0
				elif ab_t < 0.0 or st.korb.size() >= mini(SITZ.size(), nah) and ab_t < 9.0:
					ab_t = -1.0
					setze({"ph": "hoch"})
					fx.rpc("los", [])
		"hoch":
			_fahr(delta * (4.4 + minf(5.0, zug * 1.6)))
			if st.h >= HOCH:
				setze({"ph": "oben", "s": 0, "h": HOCH})
				fx.rpc("oben", [])
		"runter":
			_fahr(-delta * clampf(float(st.h) * 0.6, 2.0, 13.0))
			if st.h <= 0.0:
				var wer := hilf.keys()
				setze({"ph": "fertig", "h": 0.0, "korb": []})
				merke("nacht", "leiter", 0)
				geschafft(wer, 25.0, "bernstein", 1, "Der Mond scheint wieder! Der Hausmeister drückt dir etwas in die Hand.")
				fx.rpc("dank", [int(st.mal) % DANK.size()])
		"oben":
			if st.korb.is_empty():
				setze({"ph": "bereit", "h": 0.0})
	if not main.is_night() and st.ph in ["da", "bau", "bereit", "fertig"]:
		schluss()


@rpc("authority", "call_remote", "unreliable_ordered")
func _werte(n: float, wa: float, h: float) -> void:
	if laeuft():
		st["n"] = n
		st["wa"] = wa
		st["h"] = h


func _fahr(weg: float) -> void:
	st.h = clampf(float(st.h) + weg, 0.0, HOCH)
	if send_t <= 0.0:
		send_t = 0.1
		_werte.rpc(float(st.n), 0.0, float(st.h))


func _korb(l: Array) -> void:
	setze({"korb": l})


func _weiter(um: float) -> void:
	var alt := int(st.n)
	st.n = minf(STUECKE, float(st.n) + um)
	var pro := int(st.n * 100.0 / STUECKE)
	if int(st.n) != alt and int(st.n) % 4 == 0:
		merke("nacht", "leiter", clampi(pro, 1, 99))
	if gesagt_h < HOEHE.size() and pro >= int(HOEHE[gesagt_h][0]):
		fx.rpc("hoehe", [gesagt_h])
		gesagt_h += 1
	if st.n >= STUECKE:
		merke("nacht", "leiter", 99)
		setze({"ph": "bereit", "n": float(STUECKE), "wa": 0.0})
		fx.rpc("fertig", [])


func wunsch(s: int, was: String, _i: int) -> void:
	var p: Node = main._player(s)
	var d: float = main._flat(p.global_position).distance_to(o_())
	match was:
		"hallo":
			if st.ph == "da" and d < 7.0:
				hilf[s] = true
				setze({"ph": "bau"})
				fx.rpc("sagt", ["Eine Sprosse nach der anderen. Holz ist immer gut. Und wenn sie wackelt: festhalten!"])
		"hau":
			if st.ph == "bau" and darf(s, o_(), 5.0, 420):
				hilf[s] = true
				var wa := float(st.wa) + (0.0 if halt_t > 0.0 else 0.075)
				fx.rpc("hau", [s])
				if float(st.wa) < 0.65 and wa >= 0.65:
					fx.rpc("wackelt", [randi() % WACKEL.size()])
				if wa >= 1.0:
					st.n = maxf(1.0, float(st.n) - 3.0)
					setze({"n": st.n, "wa": 0.25})
					fx.rpc("faellt", [randi() % PLUMPS.size()])
					return
				st.wa = wa
				_weiter(STUECKE / HAUER / (1.0 + 0.3 * (leute(o_(), 14.0).size() - 1)))
		"halt":
			if st.ph == "bau" and darf(s, o_(), 5.0, 300):
				hilf[s] = true
				halt_t = 2.6
				fx.rpc("halt", [s])
		"holz":
			var l: Array = main.carry_list.get(s, [])
			if st.ph == "bau" and d < 5.0 and not l.is_empty():
				hilf[s] = true
				main._set_carry_list(s, [])
				fx.rpc("holz", [s, l.size()])
				_weiter(minf(18.0, l.size() * 2.4))
		"rein":
			if st.ph == "bereit" and d < 6.0 and not s in st.korb and st.korb.size() < SITZ.size():
				hilf[s] = true
				if ab_t < 0.0:
					ab_t = 11.0
				_korb(st.korb + [s])
		"raus":
			if st.ph == "bereit" and s in st.korb:
				_korb(st.korb.filter(func(x): return x != s))
		"zieh":
			if st.ph == "hoch" and d < 6.0 and not s in st.korb:
				hilf[s] = true
				zug = minf(3.2, zug + 0.35)
				fx.rpc("zieh", [s])
		"dreh":
			if st.ph == "oben" and s in st.korb and t_ > 1.0 and Time.get_ticks_msec() - int(ms.get(s, -9999)) >= 380:
				ms[s] = Time.get_ticks_msec()
				var n := int(st.s) + 1
				if n >= DREH * 2:
					setze({"s": n, "ph": "runter"})
					t_ = 0.0
					fx.rpc("licht", [])
				else:
					setze({"s": n})
					fx.rpc("dreh", [n])


func morgen() -> void:
	if st.ph in ["da", "bau", "bereit", "fertig"]:
		schluss()


# ---------------------------------------------------------------- Alle

func neuer_stand(d: Dictionary) -> void:
	strahl_an = st.get("ph", "") in ["da", "bau", "bereit"]
	boden = o_() + _richt() * (KORB + Vector3(0, 0.3, 1.5))
	if d.has("korb"):
		gaeste = {}
		for i in st.korb.size():
			gaeste[int(st.korb[i])] = i
		var ich: bool = gaeste.has(ich_id())
		var sp: Node = main.draussen.spaet
		if ich and sp.fahrt_z == 0 and main.local_player.ride_t < 0.0:
			sp.gaeste_dinge[Z] = self
			main.local_player.yaw = _richt().get_euler().y + PI
			sp.losfahren(Z, 1800.0)
		elif not ich:
			_frei()


func _frei() -> void:
	if main.draussen.spaet.fahrt_z == Z:
		main.local_player.ride_t = 1.0


func aus() -> void:
	_frei()
	gaeste = {}
	super()


## Die Leiter steht mit dem Korb zum Camp hin
func _richt() -> Basis:
	var ri: Vector3 = main.CENTER - o_()
	return Basis(Vector3.UP, atan2(ri.x, ri.z))


## spaetzonen.gd fragt, wo ich gerade bin
func fahrt(_t: float) -> Vector3:
	return o_() + _richt() * (KORB + SITZ[clampi(int(gaeste.get(ich_id(), 0)), 0, 3)]) + Vector3(0, float(bau.get("h", st.get("h", 0.0))), 0)


func fahrt_ende() -> void:
	main.local_player.global_position = boden
	main.local_player.velocity = Vector3.ZERO


func fahrt_target() -> Array:
	return ["dreh", 0] if st.get("ph", "") == "oben" else []


func aufbau() -> void:
	var n: Node3D = bau.n
	n.basis = _richt()
	teil("LeiterFuss", n)
	fk.kollision(n, [[Vector3(1.5, 2.4, 0.5), Vector3(0, 1.2, 0)]])
	var l := Node3D.new()
	n.add_child(l)
	l.position.y = FUSS_H
	bau["leiter"] = l
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh(N17, "LeiterStueck")
	mm.instance_count = STUECKE
	for i in STUECKE:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * (i % 2)), Vector3(0, i * 2.0, 0)))
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, HOCH + 4.0, 4))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = main.zonen.blick_stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(mi)
	bau["mm"] = mm
	var k := teil("LeiterKorb", n, KORB)
	k.visibility_range_end = 0.0
	bau["korb"] = k
	bau["h"] = float(st.h)
	teil("WerkzeugKiste", n, Vector3(-2.7, 0, 0.9), 0.4)
	var hm := Node3D.new()
	n.add_child(hm)
	hm.position = Vector3(-1.7, 0, 2.1)
	bau["hm"] = hm
	bau["hf"] = preload("res://tierfigur.gd").neu(main, "pingu", hm)
	var bb: AABB = (bau.hf.kopf as MeshInstance3D).mesh.get_aabb()
	teil("BauHelm", bau.hf.kopf, Vector3(0, bb.end.y - 0.1, bb.get_center().z * 0.4), 0.0, 0.85)
	var neu := teil("MondBirne", n, Vector3(-3.0, 0, 1.9), 0.0, 0.7)
	neu.material_override = _stoff()
	bau["ersatz"] = neu
	var b := Node3D.new()               # der Bär zieht am Seil
	n.add_child(b)
	b.position = Vector3(2.9, 0, 0.6)
	b.rotation.y = PI * 0.5
	ding("TanzBaer", b, Vector3.ZERO, 0.75)
	fk.kollision(b, [[Vector3(1.0, 1.6, 0.9), Vector3(0, 0.8, 0)]])
	bau["baer"] = b
	bau["oben"] = null
	bau["mond_h"] = 1.0 if st.ph in ["runter", "fertig"] else 0.0
	bau["fall"] = []
	bau["hk"] = 0


func _stoff() -> ShaderMaterial:
	if not bau.has("stoff"):
		var s := ShaderMaterial.new()
		s.shader = Shader.new()
		s.shader.code = KUGEL
		s.set_shader_parameter("farbe", _farbe())
		s.set_shader_parameter("hell", 1.0)
		bau["stoff"] = s
	return bau.stoff


func _farbe() -> Color:
	return FARBEN[int(st.get("mal", 0)) % FARBEN.size()]


## Was es nur oben gibt: der Mond aus der Nähe, Birnen, Eule, Wolke, Affe. Erst gebaut, wenn jemand hochfährt
func _oben_bauen() -> void:
	var o := Node3D.new()
	bau.n.add_child(o)
	bau["oben"] = o
	var m := teil("MondNah", o, SOCKEL + Vector3(0, 5.3, 0))
	m.visibility_range_end = 0.0
	var s := ShaderMaterial.new()
	s.shader = _stoff().shader
	s.set_shader_parameter("farbe", _farbe())
	s.set_shader_parameter("hell", bau.mond_h)
	m.material_override = s
	bau["mond"] = s
	bau["alt"] = teil("MondBirneAlt", o, SOCKEL)
	bau["neu"] = teil("MondBirne", o, SOCKEL)
	for x in [bau.alt, bau.neu]:
		x.rotation.x = PI
	var grau := ShaderMaterial.new()          # die alte Birne: rußig, aber gut zu sehen
	grau.shader = Shader.new()
	grau.shader.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, shadows_disabled;\nvoid fragment() { ALBEDO = pow(COLOR.rgb, vec3(0.6)) * (0.75 + 0.35 * dot(normalize(NORMAL), vec3(0.3, 0.6, 0.74))); }"
	bau.alt.material_override = grau
	bau.neu.material_override = _stoff()
	var eule := Node3D.new()
	o.add_child(eule)
	eule.position = Vector3(1.0, 20.0, 0.35)
	eule.rotation.y = PI
	fk.teil(eule, "tiere", "Eule", Vector3.ZERO, 0.0, 1.0)
	var brett_ := teil("LeiterPodest", o, Vector3(1.0, 19.95, 0.2), 0.0, 0.42)
	brett_.visibility_range_end = 0.0
	var wolke := Node3D.new()
	o.add_child(wolke)
	wolke.position = Vector3(0, 41.0, 0)
	var weiss := StandardMaterial3D.new()
	weiss.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	weiss.albedo_color = Color(0.62, 0.68, 0.86)
	for i in 7:
		var ku := SphereMesh.new()
		ku.radius = 1.5 + 0.35 * (i % 3)
		ku.height = ku.radius * 1.3
		ku.radial_segments = 10
		ku.rings = 5
		var mi := MeshInstance3D.new()
		mi.mesh = ku
		mi.material_override = weiss
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(-6.0 + i * 1.75, 0.35 * (i % 2), -2.6 - 0.5 * (i % 3))
		wolke.add_child(mi)
	var a := Node3D.new()
	o.add_child(a)
	a.position = Vector3(-1.05, 58.0, 0.3)
	a.rotation.y = PI
	bau["affe"] = main.FIGUREN.bauen(main, a, "affe")
	var b2 := teil("LeiterPodest", o, Vector3(-1.05, 57.9, 0.2), 0.0, 0.42)
	b2.visibility_range_end = 0.0
	bau["wer"] = [[14.0, eule, 1.1, "Huhu! Schon wieder Durchgangsverkehr. Ich habe hier SCHLAFENSZEIT. Also, tagsüber."], [35.0, wolke, 1.6, "Aua! Klopft man nicht an, bevor man durch eine Wolke fährt?"],
		[52.0, a, 1.7, "Ist das die Schlange für den Mond? Ich stehe hier seit Dienstag!"]]


func _himmel(delta: float) -> void:
	var m: ShaderMaterial = main.welt2.mond_mat if main.welt2 else null
	if m == null:
		return
	var f := Color.WHITE
	if laeuft() and fk.mond.t < 0.0:
		if st.ph in ["runter", "fertig"]:
			f = _farbe()
		else:
			var z := fposmod(uhr, 5.5)              # die alte Birne zuckt noch
			f = Color.WHITE * (0.75 if z < 0.09 or z > 0.2 and z < 0.27 else 0.2)
		f.a = 0.0 if float(bau.get("h", 0.0)) > 30.0 and gaeste.has(ich_id()) else 1.0
	himmel_neu = laeuft()
	m.set_shader_parameter("birne", Vector4(f.r, f.g, f.b, f.a))


func _process(delta: float) -> void:
	super(delta)
	if headless or main == null or not main.in_game or main.local_player == null or not laeuft() and not himmel_neu:
		return
	_himmel(delta)


func bewegen(delta: float) -> void:
	var n: Node3D = bau.n
	var ich: bool = gaeste.has(ich_id())
	var wa := float(st.wa)
	bau.mm.visible_instance_count = clampi(int(st.n), 0, STUECKE)
	bau.leiter.rotation = Vector3(sin(uhr * 2.3) * 0.012, 0, sin(uhr * 3.1) * (0.004 + 0.03 * wa * wa)) if st.ph == "bau" else Vector3.ZERO
	bau.h = move_toward(lerpf(bau.h, float(st.h), minf(1.0, delta * 7.0)), float(st.h), delta * 0.5)
	var h: float = bau.h
	bau.korb.position = KORB + Vector3(0, h, 0)
	bau.korb.visible = st.ph in ["bereit", "hoch", "oben", "runter", "fertig"]
	bau.ersatz.visible = st.ph in ["da", "bau", "bereit"]
	var hf: Node3D = bau.hf
	hf.bewegen(delta, 0.0, "freude" if st.ph in ["runter", "fertig"] or wa > 0.65 and st.ph == "bau" else "")
	schau_zu(bau.hm, main.local_player.global_position if ich_ab(o_()) < 20.0 and h < 5.0 else o_() + Vector3(0, 0, 0.01), delta)
	bau["ruf_t"] = float(bau.get("ruf_t", 0.5)) - delta
	if st.ph == "da" and bau.ruf_t <= 0.0 and ich_ab(o_()) < 16.0:
		bau["satz"] = 1 - int(bau.get("satz", 1))
		bau.ruf_t = 4.5 if bau.satz == 0 else 9.0
		ton("kueken", bau.hm.global_position, 0.0, 0.7)
		spricht("hm", bau.hm, 1.75, HALLO[bau.satz], 4.2)
	var zieht: bool = st.ph in ["hoch", "runter"]
	bau.baer.position.x = 2.9 + (0.25 * sin(uhr * 6.0) if zieht else 0.0)
	bau.baer.rotation.z = 0.12 * sin(uhr * 6.0) if zieht else 0.03 * sin(uhr * 1.5)
	if st.ph in ["hoch", "oben", "runter"] and bau.oben == null:
		_oben_bauen()
	if bau.oben:
		bau.oben.visible = h > 1.0 and (ich or h > 30.0)
		var s := int(st.s)
		bau.alt.visible = s < DREH
		bau.neu.visible = s >= DREH
		bau["dr"] = lerpf(bau.get("dr", 0.0), float(s), minf(1.0, delta * 9.0))
		var u: float = bau.dr
		var x: float = u if s < DREH else maxf(0.0, DREH * 2.0 - u)
		for b in [bau.alt, bau.neu]:
			b.position = SOCKEL - Vector3(0, 0.045 * x - 0.3, 0)
			b.rotation = Vector3(PI, u * 1.3, 0)
		bau.mond_h = move_toward(bau.mond_h, 1.0 if s >= DREH * 2 else 0.0, delta * 1.4)
		bau.mond.set_shader_parameter("hell", bau.mond_h)
		(bau.affe.arm_l as Node3D).rotation.x = 2.4 + sin(uhr * 7.0) * 0.4
		if st.ph == "hoch" and int(bau.hk) < bau.wer.size() and h > float(bau.wer[int(bau.hk)][0]):
			var w: Array = bau.wer[int(bau.hk)]
			bau.hk = int(bau.hk) + 1
			spricht("w%d" % int(bau.hk), w[1], w[2], w[3], 5.0)
			ton(["huhu", "z_wind", "schnatter"][int(bau.hk) - 1], w[1].global_position, 0.0)
	for f in bau.fall.duplicate():
		f.t += delta
		f.n.position += Vector3(f.x, 0, f.z) * delta
		f.n.position.y = maxf(0.1, f.y - 9.0 * f.t * f.t)
		f.n.rotation += Vector3(3.0, 1.0, 5.0) * delta * (1.0 if f.n.position.y > 0.1 else 0.0)
		if f.t > 4.5:
			f.n.queue_free()
			bau.fall.erase(f)
	if ich and st.ph == "bereit" and main.overlay_kind == "" and Input.is_action_just_pressed("jump"):
		req.rpc_id(1, "raus", 0)
	schau_zeigen(st.ph == "bau" and ich_ab(o_()) < 13.0 or st.ph in ["hoch", "oben"] and ich, 460.0, 84.0)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	if st.is_empty():
		return
	var u := 0.0
	var text := ""
	var f := Color(1.0, 0.88, 0.45)
	match str(st.ph):
		"hoch":
			u = float(bau.get("h", 0.0)) / HOCH
			text = main.tr("Noch %d Meter bis zum Mond") % int(HOCH - float(bau.get("h", 0.0)))
		"oben":
			var s := int(st.s)
			u = (s % DREH) / float(DREH)
			text = main.tr("Alte Birne herausdrehen" if s < DREH else "Neue Birne hineindrehen")
		_:
			u = float(st.n) / STUECKE
			text = main.tr("Die Leiter ist %d Meter hoch") % int(FUSS_H + float(st.n) * 2.0)
			if float(st.wa) > 0.65:
				text = main.tr("Sie wackelt! Festhalten!")
				f = Color(1.0, 0.4, 0.25)
	schrift(c, text, Vector2(14, 34), 25, f, g.x - 28.0, HORIZONTAL_ALIGNMENT_CENTER)
	c.draw_rect(Rect2(20, 50, g.x - 40.0, 18), Color(0.05, 0.03, 0.02, 0.8))
	c.draw_rect(Rect2(20, 50, (g.x - 40.0) * clampf(u, 0.0, 1.0), 18), Color(1.0, 0.85, 0.4))
	if st.ph == "bau":
		c.draw_rect(Rect2(20, 71, (g.x - 40.0) * float(st.wa), 5), Color(0.5, 0.9, 0.5).lerp(Color(1.0, 0.3, 0.2), float(st.wa)))


func _spitze() -> Vector3:
	return o_() + Vector3(0, FUSS_H + minf(7.0, int(st.n) * 2.0), 0)


func passiert(was: String, d: Array) -> void:
	if headless or bau.is_empty():
		return
	var o := o_()
	var hm: Node3D = bau.hm
	var ich: bool = gaeste.has(ich_id())
	match was:
		"sagt":
			ton("kueken", hm.global_position, -2.0, 0.7)
			spricht("hm", hm, 1.75, str(d[0]), 5.0)
			main.notify_local(main.tr("Stellt euch an die Leiter: Sprossen annageln oder Baumstämme mitbringen, das geht am schnellsten."))
		"hoehe":
			ton("kueken", hm.global_position, -2.0, 0.7)
			spricht("hm", hm, 1.75, HOEHE[int(d[0])][1], 5.0)
		"hau":
			ton("hammer", o, 0.0, randf_range(0.9, 1.15))
			main.chips(o + Vector3(0, 1.5, 0), Color(0.8, 0.6, 0.35), 6)
		"halt":
			ton("klatsch", o, -2.0)
			main.chips(o + Vector3(0, 1.2, 0), Color(0.5, 1.0, 0.6), 8)
		"holz":
			for i in mini(6, int(d[1])):
				in_sek(i * 0.12, func(): ton("klopf", o, 2.0, 0.8 + 0.08 * i))
			main.chips(o + Vector3(0, 1.8, 0), Color(0.8, 0.6, 0.35), 20)
		"wackelt":
			ton("knack", o, 3.0, 0.8)
			spricht("hm", hm, 1.75, WACKEL[int(d[0])], 2.6)
		"faellt":
			ton("scheppern", o, 4.0)
			main._shake_near(o, 0.35, 16.0)
			spricht("hm", hm, 1.75, PLUMPS[int(d[0])], 3.6)
			for i in 3:
				var f := teil("LeiterStueck", bau.n, Vector3(0, minf(18.0, FUSS_H + float(st.n) * 2.0) + i * 2.0, 0))
				bau.fall.append({"n": f, "t": 0.0, "y": f.position.y, "x": randf_range(-2.4, 2.4), "z": randf_range(-3.0, -1.2)})
		"fertig":
			ton("fanfare", o, 0.0)
			main.confetti_at(o + Vector3(0, 3.0, 0))
			spricht("hm", hm, 1.75, FERTIG, 6.0)
			if ich_ab(o) < 40.0:
				main.show_banner(main.tr("Die längste Leiter der Welt!"), main.tr("Steigt in den Korb und wechselt die Birne."))
		"los":
			ton("kette", o, 0.0)
			ton("grunz", bau.baer.global_position, 0.0)
			spricht("hm", hm, 1.75, "Bär, ZIEH! Und wer noch unten steht: mitziehen, der Bär hatte nur zwei Frühstücke!", 4.0)
		"zieh":
			ton("ratter", o, -4.0, 1.2)
			main.chips(bau.baer.global_position + Vector3(0, 1.0, 0), Color(0.8, 0.7, 0.5), 5)
		"oben":
			if ich:
				main.play_sfx("sz_stern", null, 0.0, 0.7)
				main.show_banner(main.tr("Der Mond, aus der Nähe"), main.tr("Schaut nach oben und dreht die alte Birne heraus."))
				main.local_player.yaw = _richt().get_euler().y + PI
				main.local_player.pitch = 0.45
		"dreh":
			var n := int(d[0])
			if ich:
				main.play_sfx("ritsch", null, -3.0, 0.8 + 0.05 * (n % DREH))
				if n == DREH:
					main.play_sfx("scheppern", null, -8.0, 0.7)
					spricht("bi", bau.korb, 2.9, RAUS, 4.5)
				elif n % 3 == 2:
					spricht("bi", bau.korb, 2.9, DREHT[(n / 3) % DREHT.size()], 3.0)
		"licht":
			_strahlen(ich)
		"dank":
			ton("applaus", o, 0.0)
			ton("plumps", o, 2.0)
			for i in 4:
				in_sek(i * 0.5, func(): main.confetti_at(o_() + Vector3(randf_range(-3, 3), 3.0, randf_range(-3, 3))))
			spricht("hm", hm, 1.75, DANK[int(d[0])], 8.0)


## Der große Moment: klick, es wird hell, und durch den ganzen Wald läuft eine Welle
func _strahlen(ich: bool) -> void:
	main.play_sfx("klack", null, 2.0)
	in_sek(0.35, func():
		main.play_sfx("fanfare", null, 0.0)
		main.play_sfx("sz_stern", null, 2.0)
		if laeuft():
			main.show_banner(main.tr("Der Mond scheint wieder!"), main.tr(BIRNEN[int(st.mal) % BIRNEN.size()]))
			for i in 3:
				in_sek(i * 0.7, func(): fk.nachtglut.welle(main.local_player.global_position, 2.0))
			for i in 4:
				if ich:
					main.confetti_at(main.local_player.global_position + Vector3(randf_range(-2, 2), 2.0, randf_range(-2, 2))))
	if ich:
		in_sek(1.6, func(): main.play_sfx("huiii", null, 2.0, 1.1))


func target(_p: Vector3) -> Array:
	if bau.is_empty() or st.is_empty() or gaeste.has(ich_id()):
		return []
	var o := o_()
	match str(st.ph):
		"da":
			if fk.schaut(bau.hm.global_position + Vector3(0, 0.7, 0), 5.0, 0.55):
				return ["hallo", 0]
		"bau":
			if fk.schaut(o + Vector3(0, 1.3, 0), 4.4, 0.45):
				return ["halt" if float(st.wa) > 0.55 else "holz" if int(main.carry.get(ich_id(), 0)) > 0 else "hau", 0]
		"bereit":
			if st.korb.size() < SITZ.size() and fk.schaut(o + _richt() * KORB + Vector3(0, 1.0, 0), 5.0, 0.45):
				return ["rein", 0]
		"hoch":
			if fk.schaut(o + Vector3(0, 1.3, 0), 5.0, 0.35):
				return ["zieh", 0]
	return []


func prompt(t: Array) -> String:
	return main.tr({"hallo": "[E] Was ist denn los?", "halt": "[E] Festhalten!", "holz": "[E] Stämme in die Leiter bauen", "rein": "[E] In den Korb steigen", "zieh": "[E] Am Seil ziehen", "dreh": "[E] Drehen!"}.get(str(t[0]), "[E] Sprosse annageln"))


func use(t: Array) -> void:
	req.rpc_id(1, str(t[0]), 0)


# ---------------------------------------------------------------- Prüfen

func spielprobe() -> Array:
	var f := []
	var lp = main.local_player
	main.day_time = 0.9
	lp.global_position = o_() + Vector3(2.5, 0.2, 0)
	wunsch(1, "hallo", 0)
	if st.ph != "bau":
		return ["mondleiter: baut nicht"]
	var war := float(st.n)
	for i in 14:
		ms.clear()
		wunsch(1, "hau", 0)
	if float(st.wa) > 0.3 or float(st.n) > war + 9.0:
		f.append("mondleiter: wackelt nicht um %.2f %.1f" % [st.wa, st.n])
	main._set_carry_list(1, [[0, 10.0], [0, 10.0]])
	war = st.n
	wunsch(1, "holz", 0)
	if int(main.carry.get(1, 0)) != 0 or st.n < war + 4.0:
		f.append("mondleiter: nimmt kein Holz")
	for i in 200:
		if st.ph != "bau":
			break
		ms.clear()
		wunsch(1, "halt" if float(st.wa) > 0.6 else "hau", 0)
		host_takt(0.4)
	if st.ph != "bereit" or int(stand("nacht").leiter) != 99:
		return f + ["mondleiter: wird nicht fertig %s" % [st]]
	wunsch(1, "rein", 0)
	if not 1 in st.korb or main.draussen.spaet.fahrt_z != Z:
		return f + ["mondleiter: steigt nicht ein"]
	for i in 100:
		host_takt(0.5)
		if st.ph == "oben":
			break
	if st.ph != "oben" or lp.global_position.y > 200.0:
		return f + ["mondleiter: kommt nicht oben an %s" % [st]]
	for i in DREH * 2:
		ms.clear()
		t_ = 5.0
		wunsch(1, "dreh", 0)
	for i in 200:
		host_takt(0.2)
	if st.ph != "fertig" or int(stand("nacht").mondleiter) != 2 or int(stand("nacht").leiter) != 0:
		f.append("mondleiter: Ende %s %s" % [st, stand("nacht")])
	if lp.ride_t < 1.0:
		f.append("mondleiter: lässt den Spieler nicht los")
	lp.ride_t = -1.0
	main.ride_done()
	if main.draussen.spaet.fahrt_z != 0 or lp.global_position.distance_to(boden) > 0.5:
		f.append("mondleiter: Fahrt hängt")
	return f


func posen() -> void:
	var vorn := func(d: float, x: float, h: float):
		var b := _richt()
		main._pose(o_() + b * Vector3(x, 0, d), o_(), h)
	bild_vor("mond_1", func():
		vorn.call(6.0, -0.6, 0.0)
		await get_tree().create_timer(1.0).timeout
		if not bau.is_empty():
			spricht("hm", bau.hm, 1.75, HALLO[0], 6.0)
		await get_tree().create_timer(0.8).timeout, 3)
	bild_vor("mond_2", func():
		setze({"ph": "bau", "n": 20.0, "wa": 0.8})
		vorn.call(9.0, 2.0, 0.35)
		await get_tree().create_timer(1.0).timeout, 3)
	bild_vor("mond_3", func():
		setze({"ph": "bereit", "n": 38.0, "wa": 0.0})
		setze({"korb": [1]})
		setze({"ph": "hoch"})
		st.h = 34.0
		await get_tree().create_timer(2.5).timeout
		main.local_player.yaw = _richt().get_euler().y
		main.local_player.pitch = 0.1, 3)
	bild_vor("mond_4", func():
		if not 1 in st.korb:
			setze({"ph": "bereit", "n": 38.0})
			setze({"korb": [1]})
		setze({"ph": "oben", "h": HOCH, "s": 3})
		await get_tree().create_timer(2.5).timeout
		main.local_player.yaw = _richt().get_euler().y + PI
		main.local_player.pitch = 0.5
		await get_tree().create_timer(0.6).timeout, 3)
	bild_vor("mond_5", func():
		setze({"ph": "oben", "s": DREH * 2})
		main.local_player.pitch = 0.35
		await get_tree().create_timer(1.6).timeout, 3)
	bild_vor("mond_6", func():
		setze({"ph": "oben", "s": 0})
		main.local_player.pitch = -0.6
		main.local_player.yaw = _richt().get_euler().y + PI
		await get_tree().create_timer(1.0).timeout, 3)
	bild_vor("mond_7", func():
		setze({"ph": "fertig", "h": 0.0, "korb": [], "s": 16})
		await get_tree().create_timer(1.0).timeout
		vorn.call(7.0, 1.0, 0.08)
		passiert("dank", [0])
		await get_tree().create_timer(1.2).timeout, 3)
