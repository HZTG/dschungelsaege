extends "res://nacht217.gd"
## Runde 217 (i8) Leuchtpilz-Disco und geheime Party der Tiere, ein gemeinsames Ereignis: mitten im Wald feiern sie heimlich, man hört es von weitem.
## Wer angerannt kommt, macht ihnen Angst: Licht aus, alle hinter ihre Büsche, "hier ist nichts, nur Wald". Wer leise kommt, wird vom Igel an der
## Tür hereingelassen. Dann ruft der Maulwurf am Pult Tanzschritte aus, der Host schaut bei jedem Spieler wirklich nach. Acht Runden, dann das
## Finale mit Geschenken, danach geht es bis zum Morgen weiter. Sechs Mottos, jedes Mal das nächste (prog.wald216.nacht.nachtparty zählt mit).
## st: o, r (Platz), mo (Motto), ph (heimlich, dunkel, party, finale, weiter, heim), tuer (Igel), n (Runde), was (Schritt), gut (Bits je Spieler-Nummer), laune 0..1, schreck

const WM := preload("res://waldmusik.gd")
const RENNT := 7.2
const HOERT := 21.0           # so weit hören die Tiere Trampeln
const RUNDEN := 8
const ANSAGE_S := 1.9
const RUNDE_S := 6.6
const TAKT := 180.0 / 144.0 / 3.0
## Schritt: [Ruf vom Pult, kurze Anzeige]
const SCHRITTE := {
	"spring": ["Und jetzt HÜPFEN! Bis die Pilze wackeln!", "Hüpfen!"],
	"dreh": ["Dreht euch! Schneller als mein Opa im Fass!", "Dreh dich im Kreis!"],
	"schleich": ["Runter mit dem Popo! Ganz tief ducken!", "Ducken!"],
	"frier": ["STOPP! Wer sich bewegt, ist ein Baum! Und ihr wisst, was ihr mit Bäumen macht ...", "Nicht bewegen!"],
	"lauf": ["POLONAISE! Alle im Kreis um die Tanzfläche!", "Lauf im Kreis!"],
	"tanz": ["Freies Tanzen! Zeigt, was ihr könnt! Oder eben nicht!", "Tanzen!"]}
## [Name, Satz vom Pult, was der Igel sagt]
const MOTTOS := [
	["Hüte-Party", "Motto heute: HÜTE! Wer keinen Hut hat, ist selbst schuld. Oder ein Pilz. Pilze sind immer angezogen.", "Kein Hut? Na, die Frisur geht auch als Hut durch."],
	["Pyjama-Party", "Motto heute: PYJAMA! Das ist die einzige Party, bei der Einschlafen als Tanzen zählt.", "Wo ist dein Schlafanzug? Ach, das IST einer? Mutig."],
	["Alle kommen als Holzfäller", "Motto heute: HOLZFÄLLER! Heute sind wir alle IHR! Uga, uga, wo ist der Baum, wo ist mein Butterbrot?", "Oh! Das beste Kostüm des Abends! Wie echt! Sogar der Geruch!"],
	["Stille Disco", "Motto heute: STILLE DISCO! Ohne Kopfhörer sieht das von außen sehr, sehr komisch aus.", "Schrei nicht so! Ach nee, das bin ich. Ich habe Kopfhörer auf."],
	["Unterwasser-Party", "Motto heute: UNTERWASSER! Alle blubbern! Wer trocken bleibt, muss abwaschen.", "Hast du deine Badehose dabei? Nicht? Dann schwimm eben so."],
	["Kopfüber-Party", "Motto heute: KOPFÜBER! Oben ist unten, und mir ist jetzt schon schlecht!", "Du stehst ja falsch herum. Egal, komm rein. Oder raus. Ich weiß es heute auch nicht."]]
const PSST := ["PSST! Da kommt einer! LICHT AUS!", "Alle Mann hinter die Büsche! Und nicht kichern!", "Huch! Schnell, wir sind Büsche!"]
const NUR_WALD := ["Hier ist nichts. Nur Wald.", "Ich bin ein Busch. Büsche können nicht reden. Mist.", "Rauschel, rauschel, ich bin Laub.", "Hat jemand mein Glitzerhemd gesehen? Äh. Ich meine: Muh."]
const TUER := ["Pssst! Wie heißt das Passwort? Es ist ... Moment, ich habe es vergessen. Na gut, rein mit euch!", "Ihr seid leise wie Mäuse. Die Mäuse sind übrigens die Lautesten hier. Herein!", "Eintritt: einmal leise kichern. Danke, das reicht."]
const GIBT_AUF := "Ach, was soll's. Ihr trampelt wie die Elefanten, aber ihr seid wenigstens da. Kommt rein!"
const LOB := ["JA! Genau so! Der Wald bebt!", "Wahnsinn! Wer hat euch das beigebracht? Keiner? Man sieht es!", "Ich habe schon Baumstämme besser tanzen sehen. Aber nicht viele!", "Mehr Popo! MEHR POPO! Ja, so!"]
const MAU := ["Das war ... ein Schritt. Irgendein Schritt.", "Macht nichts. Der Bär kann es auch nicht."]
const HEIM := ["Oh nein! Die Sonne! Alle ins Bett, und keiner hat was gesehen!", "Schnell weg! Morgen sind wir wieder ganz normale Tiere. Muh. Oder so."]

var tempo_t := {}             # Host: Spieler -> [Ort, Tempo]
var maß := {}                 # Host: Spieler -> Messung dieser Runde
var treffer := {}             # Host: Spieler -> geschaffte Runden
var reihe: Array = []
var pl: AudioStreamPlayer
var db := [-60.0, -60.0, -60.0, -60.0, -60.0]
var laedt := false
var rede_t := 4.0


func _init() -> void:
	titel_n = "Hört ihr das? Musik im Wald!"
	satz_n = "Irgendwo feiern die Tiere heimlich. Schleicht euch leise an, dann dürft ihr vielleicht mitfeiern!"
	farbe = Color(1.0, 0.45, 0.9)
	ruf = ["bongo", 0.8]
	radius_n = 5.4
	kleinster = 3.8


func anfang(o: Vector3) -> Dictionary:
	treffer.clear()
	tempo_t.clear()
	reihe.clear()
	return {"o": o, "r": platz_r, "mo": int(stand("nacht").get("nachtparty", 0)) % MOTTOS.size(), "ph": "heimlich", "tuer": o + (main.CENTER - o).normalized() * (platz_r - 0.4), "n": 0, "was": "", "laune": 0.0, "schreck": 0}


func kahl() -> Array:
	return [[o_(), float(st.r) + 0.3], [st.tuer, 1.0]]


func boden_r() -> float:
	return float(st.get("r", 5.0)) - 1.7


# ---------------------------------------------------------------- Host

func _laut() -> bool:
	for p in leute(o_(), HOERT):
		if float(tempo_t.get(p.peer_id, [0, 0.0])[1]) > RENNT or p.chopping:
			return true
	return false


func host_takt(delta: float) -> void:
	for p in main.players_node.get_children():
		var a: Array = tempo_t.get_or_add(p.peer_id, [p.global_position, 0.0])
		a[1] = lerpf(a[1], main._flat(p.global_position).distance_to(main._flat(a[0])) / maxf(delta, 0.001), minf(1.0, delta * 5.0))
		a[0] = p.global_position
	match str(st.ph):
		"heimlich":
			if t_ > 1.5 and _laut():
				setze({"ph": "dunkel", "schreck": int(st.schreck) + 1})
				fx.rpc("psst", [randi() % PSST.size()])
				return
			_igel(delta)
		"dunkel":
			if _laut():
				t_ = 0.0
			elif t_ > 4.0:
				if int(st.schreck) >= 3 and not leute(o_(), HOERT).is_empty():      # dreimal gescheitert: dann lässt der Igel sie so herein
					fx.rpc("igel", [GIBT_AUF])
					_einlass()
				else:
					setze({"ph": "heimlich"})
		"party":
			_runde(delta)
		"finale":
			if t_ > 11.0:
				setze({"ph": "weiter", "was": "tanz"})
		"weiter":
			if t_ > 20.0 and leute(o_(), 60.0).is_empty():
				schluss()
		"heim":
			if t_ > 6.0:
				schluss()


## Der Igel geht am Rand entlang dem entgegen, der leise kommt
func _igel(delta: float) -> void:
	var l := leute(o_(), 15.0)
	if l.is_empty():
		return
	l.sort_custom(func(a, b): return a.global_position.distance_to(o_()) < b.global_position.distance_to(o_()))
	var zu: Vector3 = main._flat(l[0].global_position) - o_()
	var v: Vector3 = main._flat(st.tuer) - o_()
	var w := atan2(v.z, v.x)
	w += clampf(wrapf(atan2(zu.z, zu.x) - w, -PI, PI), -delta * 0.7, delta * 0.7)
	var neu := o_() + Vector3(cos(w), 0, sin(w)) * (float(st.r) - 0.4)
	if neu.distance_to(st.tuer) > 0.004:
		st.tuer = neu
		if Engine.get_process_frames() % 6 == 0:
			_tuer.rpc(neu)


@rpc("authority", "call_remote", "unreliable_ordered")
func _tuer(p: Vector3) -> void:
	if laeuft():
		st["tuer"] = p


func _einlass() -> void:
	reihe.clear()
	setze({"ph": "party", "n": 0, "was": "", "laune": 0.15})
	t_ = -5.5


func _runde(delta: float) -> void:
	if t_ < 0.0:
		return
	if str(st.was) == "":
		if reihe.is_empty():
			reihe = SCHRITTE.keys()
			reihe.shuffle()
		maß.clear()
		st.was = reihe.pop_back()
		setze({"was": st.was, "n": int(st.n) + 1})
		t_ = 0.0
		return
	if t_ < ANSAGE_S:
		return
	for p in leute(o_(), float(st.r) + 1.5):
		var m: Dictionary = maß.get_or_add(p.peer_id, {"o": p.global_position, "y": p.global_position.y, "w": p.yaw, "z": 0.0, "ok": false, "raus": false})
		m.y = minf(m.y, p.global_position.y)
		var weg: float = main._flat(p.global_position).distance_to(main._flat(m.o))
		match str(st.was):
			"spring":
				if p.global_position.y > m.y + 0.45:
					m.ok = true
			"dreh":
				m.z += absf(wrapf(p.yaw - m.w, -PI, PI))
				m.w = p.yaw
				m.ok = m.ok or m.z > 6.0
			"schleich":
				m.z += delta if p.schleicht else 0.0
				m.ok = m.ok or m.z > 0.7
			"frier":        # eine halbe Sekunde zum Anhalten
				if t_ < ANSAGE_S + 0.5:
					m.o = p.global_position
				elif weg > 0.35:
					m.raus = true
				m.ok = not m.raus and t_ > RUNDE_S - 0.4
			"lauf":
				m.z += weg
				m.o = p.global_position
				m.ok = m.ok or m.z > 7.0
			"tanz":
				m.ok = m.ok or p.emote_t > 0.0 and p.emote_kind in main.DANCES
		if m.ok and not m.has("da"):
			m["da"] = true
			treffer[p.peer_id] = int(treffer.get(p.peer_id, 0)) + 1
			fx.rpc("gut", [p.peer_id])
	if t_ > RUNDE_S:
		var gut := maß.values().filter(func(m): return m.ok).size()
		var laune := clampf(float(st.laune) + (0.16 if gut > 0 else -0.05) + 0.02 * maxi(0, gut - 1), 0.05, 1.0)
		fx.rpc("wertung", [gut, randi() % (LOB.size() if gut > 0 else MAU.size())])
		if int(st.n) >= RUNDEN:
			_finale(laune)
		else:
			setze({"was": "", "laune": laune})
			t_ = -1.6


func _finale(laune: float) -> void:
	setze({"ph": "finale", "was": "", "laune": laune})
	var wer := treffer.keys().filter(func(p): return treffer[p] >= 2)
	var neu: bool = int(stand("nacht").get("nachtparty", 0)) < MOTTOS.size()
	geschafft(wer, 9.0, "kokos", 2, "Danke fürs Mitfeiern! Hier, vom Buffet ist noch etwas übrig.")
	var n: int = mini(MOTTOS.size(), int(stand("nacht").nachtparty))
	fx.rpc("finale", [n, neu])
	if neu and n == MOTTOS.size():
		for p in wer:
			lohn(int(p), "nacht_gast", 1, 25.0, "goldpilz", 1, "Ihr wart auf allen sechs Partys! Ab jetzt seid ihr Ehrengäste.")


func wunsch(s: int, was: String, i: int) -> void:
	var p: Node = main._player(s)
	match was:
		"rein":
			if st.ph == "heimlich" and main._flat(p.global_position).distance_to(st.tuer) < 5.0:
				fx.rpc("igel", [MOTTOS[int(st.mo)][2] if randf() < 0.5 else TUER[i % TUER.size()] if int(stand("nacht").get("nachtparty", 0)) < MOTTOS.size() else "Unsere Ehrengäste! Der Bär hat extra seinen Bauch gekämmt. Hereinspaziert!"])
				_einlass()
		"tanz":
			if st.ph in ["party", "finale", "weiter"] and main._flat(p.global_position).distance_to(o_()) < float(st.r) + 1.0 and p.emote_t < 4.0:
				main.emote_fx.rpc(s, [6, 7, 8][randi() % 3])


func morgen() -> void:
	if st.ph == "heim":
		return
	if leute(o_(), 70.0).is_empty():
		schluss()
		return
	setze({"ph": "heim", "was": ""})
	fx.rpc("heim", [randi() % HEIM.size()])


# ---------------------------------------------------------------- Alle

func neuer_stand(d: Dictionary) -> void:
	strahl_an = st.get("ph", "") in ["heimlich", "dunkel"]
	if d.has("was") and str(d.was) != "" and st.ph == "party" and not bau.is_empty():
		spricht("dj", bau.dj, 1.6, SCHRITTE[d.was][0], 3.6)
		ton("trillerpfeife" if d.was == "frier" else "pling", o_(), -2.0)
		bau["runde_t"] = 0.0
		bau["ich_gut"] = false
	if d.has("ph") and d.ph == "party" and not bau.is_empty():
		in_sek(2.6, func(): spricht("dj", bau.get("dj"), 1.6, MOTTOS[int(st.get("mo", 0))][1], 4.6) if laeuft() and not bau.is_empty() else null)


## Musik zu hören: Klang-Teppich, Waldmusik und Zonen-Lied schweigen (hackton.gd)
func zu_hoeren() -> bool:
	return pl != null and pl.playing and pl.volume_db > -34.0


func an_() -> bool:
	return st.get("ph", "") in ["heimlich", "party", "finale", "weiter"] and not (st.ph == "party" and st.was == "frier" and float(bau.get("runde_t", 0.0)) > ANSAGE_S)


func _process(delta: float) -> void:
	super(delta)
	if headless or main == null or not main.in_game or main.local_player == null or pl == null and not laeuft():
		return
	_musik(delta)


## Von weitem nur Trommel und Bass durch die Bäume, auf der Tanzfläche alles. Stille Disco: draußen hört man nichts
func _musik(delta: float) -> void:
	if pl == null:
		laedt = true
		for k in WM.SCHICHT:
			ResourceLoader.load_threaded_request(WM.pfad("fest", k))
		pl = AudioStreamPlayer.new()
		pl.bus = preload("res://jukebox.gd").band_bus()
		pl.volume_db = -60.0
		add_child(pl)
	if laedt:
		for k in WM.SCHICHT:
			if ResourceLoader.load_threaded_get_status(WM.pfad("fest", k)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
		var _halten := WM.SCHICHT.map(func(k): return ResourceLoader.load_threaded_get(WM.pfad("fest", k)))
		pl.stream = WM.buendel("fest")
		laedt = false
	var d: float = ich_ab(o_()) if laeuft() else 999.0
	var still: bool = int(st.get("mo", 0)) == 3
	var hin: bool = d < (float(st.get("r", 5.0)) + 0.6 if still else 120.0) and an_() and main.cave_of(main.local_player.global_position) < 0 and not fk.im_lied() and float(main.cfg.musik) > 0.0
	var urteil: float = main.KLANGLISTE.db(main, "waldmusik")
	var ziel: float = -3.0 + maxf(urteil, main.KLANGLISTE.LEISER) - 24.0 * smoothstep(8.0, 95.0, d) if hin and urteil > main.KLANGLISTE.STUMM else -60.0
	pl.volume_db = move_toward(pl.volume_db, ziel, delta * (150.0 if ziel < pl.volume_db else 40.0))
	if pl.volume_db <= -59.0:
		if pl.playing:
			pl.stop()
		if not laeuft():
			pl.queue_free()
			pl = null
		return
	if not pl.playing:
		pl.play()
	pl.pitch_scale = move_toward(pl.pitch_scale, 0.86 if int(st.get("mo", 0)) == 4 else 1.0, delta)
	for k in 5:
		var an: bool = k in [1, 2] or d < [22.0, 0.0, 0.0, 30.0, 14.0][k] and (k < 4 or float(st.get("laune", 0.0)) > 0.35)
		db[k] = move_toward(db[k], 0.0 if an else -60.0, delta * 45.0)
		(pl.stream as AudioStreamSynchronized).set_sync_stream_volume(k, db[k])


## laufender Schlag
func puls() -> float:
	return pl.get_playback_position() / TAKT if pl and pl.playing else uhr / TAKT


func _flaeche() -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = boden_r()
	c.bottom_radius = boden_r()
	c.height = 0.05
	c.radial_segments = 16
	c.rings = 1
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/tanzboden.gdshader")
	s.set_shader_parameter("kugel", 1.0)
	c.material = s
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position.y = 0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau.n.add_child(mi)
	bau["boden"] = s
	return mi


func aufbau() -> void:
	var n: Node3D = bau.n
	var ri: Vector3 = (st.tuer - o_()).normalized()
	n.rotation.y = atan2(ri.x, ri.z)        # +Z zeigt zur Tür, das Pult steht gegenüber
	_flaeche()
	var br := boden_r()
	var hinten := float(st.r) - 0.75
	teil("DjPult", n, Vector3(0, 0, -hinten), PI)
	bau["scheiben"] = [teil("DjScheibe", n, Vector3(-0.55, 1.06, -hinten)), teil("DjScheibe", n, Vector3(0.55, 1.06, -hinten))]
	fk.kollision(n, [[Vector3(2.2, 1.1, 0.9), Vector3(0, 0.55, -hinten)]])
	bau["box"] = []
	for s in [-1.0, 1.0]:
		var w: float = s * 0.62
		bau.box.append(teil("DjBox", n, Vector3(sin(w), 0, -cos(w)) * hinten, PI - w))
	var dj := Node3D.new()
	n.add_child(dj)
	dj.position = Vector3(0, 0.32, -hinten - 0.72)
	dj.rotation.y = PI
	ding("Maulwurf", dj)
	teil("Kopfhoerer", dj, Vector3(0, 0.78, -0.12), 0.0, 1.25)
	bau["dj"] = dj
	var k := Node3D.new()
	n.add_child(k)
	k.position = Vector3(1.75, 2.9, -hinten)          # auf einem Mast neben dem Pult, nicht über den Tänzern
	fk.rolle(n, 0.06, 1.7, Vector3(1.75, 0.85, -hinten), Color(0.2, 0.18, 0.25), 6)
	var ku := ding("Glitzerkugel", k, Vector3.ZERO, 1.1)
	ku.rotation.z = PI
	ku.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau["kugel"] = k
	var pilze := []
	for i in 14:             # leuchtende Pilze am Rand wippen im Takt
		var w := i * TAU / 14.0 + 0.2
		if absf(wrapf(w - PI * 1.5, -PI, PI)) < 0.85 or absf(wrapf(w - PI * 0.5, -PI, PI)) < 0.3:
			continue
		var p := teil("GnPilz", n, Vector3(cos(w), 0, sin(w)) * (br + 0.45), i * 1.3, 0.8 + 0.25 * (i % 3))
		p.material_override = _pilz_stoff(i % 3)
		pilze.append(p)
	bau["pilze"] = pilze
	var tuer := Node3D.new()
	main.add_child(tuer)
	tuer.position = st.tuer
	fk.teil(tuer, "ecken", "Igel", Vector3.ZERO, 0.0, 0.8).material_override = main.zonen.blick_stoff
	bau["tuer"] = tuer
	_gaeste()
	bau["strahlen"] = _strahlen(n, k.position)
	bau["runde_t"] = 0.0
	bau["dunkel"] = 0.0
	bau["ich_gut"] = false


func abbau() -> void:
	if bau.has("tuer") and is_instance_valid(bau.tuer):
		bau.tuer.queue_free()
	schau_zeigen(false)
	super()


var _pilze := []
func _pilz_stoff(i: int) -> Material:
	if _pilze.is_empty():
		for c in [Color(1.0, 0.35, 0.8), Color(0.35, 0.95, 1.0), Color(1.0, 0.85, 0.3)]:
			var m := ShaderMaterial.new()
			m.shader = Shader.new()
			m.shader.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled, cull_disabled;\nuniform vec3 farbe : source_color;\nuniform float hell = 1.0;\nvoid fragment() { ALBEDO = mix(COLOR.rgb, vec3(1.0), 0.6) * mix(farbe * hell * 0.45 + 0.1, farbe * hell * 1.2, step(COLOR.a, 0.5)); }"
			m.set_shader_parameter("farbe", c)
			_pilze.append(m)
	return _pilze[i]


## bunte Lichtbahnen von der Kugel zum Boden: ein Netz, additiv, kein Licht
func _strahlen(n: Node3D, von: Vector3) -> MeshInstance3D:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var w := i * TAU / 6.0
		var ziel := Vector3(cos(w), 0, sin(w)) * boden_r() * 0.75 + Vector3(0, 0.1, 0) - von
		var q := Vector3(-sin(w), 0, cos(w)) * 0.55
		var c := Color.from_hsv(i / 6.0, 0.7, 1.0)
		for e in [[Vector3.ZERO, 0.75], [ziel - q, 0.0], [ziel + q, 0.0]]:
			sf.set_color(Color(c, e[1]))
			sf.add_vertex(e[0])
	var mi := MeshInstance3D.new()
	mi.mesh = sf.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1, 1, 1, 0.3)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	mi.position = von
	return mi


## Sieben Gäste am Rand der Tanzfläche. e.f = was sich bewegt, e.art = womit
func _gaeste() -> void:
	bau["gaeste"] = []
	var arten := ["affe", "baer", "kapi", "otter", "affe", "kueken", "pingu"] if float(st.r) > 4.6 else ["affe", "kapi", "otter", "kueken", "pingu"]
	for i in arten.size():
		var w := (i + 0.5) * TAU / arten.size() + PI * 0.5
		var h := Node3D.new()                  # steht fest am Platz, b darin tanzt
		bau.n.add_child(h)
		h.position = Vector3(cos(w), 0, sin(w)) * (boden_r() - 0.55) + Vector3(0, 0.075, 0)
		h.rotation.y = atan2(h.position.x, h.position.z)
		var b := Node3D.new()
		h.add_child(b)
		var e := {"n": h, "b": b, "art": arten[i], "i": i, "hoch": 1.4}
		match arten[i]:
			"affe":
				e["f"] = main.FIGUREN.bauen(main, b, "affe")
				e.hoch = 1.85
				_anzug(e.f.kopf, i)
			"baer":
				ding("TanzBaer", b, Vector3.ZERO, 0.8)
				e.hoch = 1.95
				_anzug(b, i, Vector3(0, 1.84, 0), Vector3(0, 1.36, -0.62), 1.3)
			"kapi", "kueken", "pingu":
				e["f"] = preload("res://tierfigur.gd").neu(main, arten[i], b)
				e.hoch = {"kapi": 1.35, "kueken": 1.5, "pingu": 1.2}[arten[i]]
				_anzug(e.f.kopf, i)
			"otter":
				e["f"] = fk.wildtiere.figur("otter", b, Vector3(0, 0.0, 0), 0.0, 1.15)
				e.hoch = 1.1
				_anzug(e.f.kopf, i)
		var bu := teil("TarnBusch", h, Vector3(0, 0, -0.75), i * 1.1, 1.0)     # hinter den ducken sie sich
		bu.visible = false
		e["busch"] = bu
		bau.gaeste.append(e)


## Motto-Kleidung auf den Kopf. Bei Köpfen aus einem Netz zeigt der Kasten um das Netz, wo oben und vorne ist
func _anzug(kopf: Node3D, i: int, oben := Vector3.INF, vorn := Vector3.INF, gr := 1.0) -> void:
	if oben == Vector3.INF:
		var bb: AABB = (kopf as MeshInstance3D).mesh.get_aabb()
		oben = Vector3(0, bb.end.y - 0.07, bb.get_center().z * 0.5)
		vorn = Vector3(0, bb.get_center().y - 0.05, bb.position.z - 0.01)
		gr = clampf(bb.size.x * 1.9, 0.6, 1.3)
	match int(st.mo):
		0, 5:
			teil("PartyHut", kopf, oben, i * 1.0, gr)
		1:
			teil("Zipfel", kopf, oben + Vector3(0, 0.02, 0), i * 0.8, gr * 0.8)
		2:
			teil("BauHelm", kopf, oben - Vector3(0, 0.03, 0), 0.0, gr * 0.75)
			ding("SchnurrBart", kopf, vorn, gr * 1.1, "res://models/tiere216.glb")
		3:
			teil("Kopfhoerer", kopf, oben - Vector3(0, 0.17 * gr, 0), 0.0, gr * 0.7)


func bewegen(delta: float) -> void:
	var dunkel: bool = st.ph == "dunkel"
	bau.dunkel = move_toward(bau.dunkel, 1.0 if dunkel or st.ph == "heim" else 0.0, delta * 3.0)
	var hell: float = 1.0 - bau.dunkel
	var pu := puls()
	var schlag := exp(-fposmod(pu, 1.0) * 3.0) * (1.0 if an_() else 0.0)
	bau.runde_t += delta
	bau.boden.set_shader_parameter("schlag", pu)
	bau.boden.set_shader_parameter("laut", hell * (0.75 if an_() else 0.25))
	var fuss := PackedVector2Array()
	for p in leute(o_(), 6.0):
		if fuss.size() < 5:
			var q: Vector3 = (bau.n as Node3D).to_local(p.global_position)
			fuss.append(Vector2(q.x, q.z))
	while fuss.size() < 5:
		fuss.append(Vector2(99, 99))
	bau.boden.set_shader_parameter("fuss", fuss)
	bau.kugel.rotation.y += delta * 0.9 * hell
	bau.kugel.scale = Vector3.ONE * maxf(0.01, hell)
	bau.strahlen.visible = hell > 0.5
	bau.strahlen.rotation.y = sin(uhr * 1.7) * 0.14
	for m in _pilze:
		m.set_shader_parameter("hell", (0.35 + 0.5 * hell) * (1.0 + 0.6 * schlag))
	for i in bau.pilze.size():
		bau.pilze[i].rotation.z = sin(pu * PI + i) * 0.16 * hell
	for b in bau.box:
		b.scale = Vector3.ONE * (1.0 + 0.05 * schlag)
	for s in bau.scheiben:
		s.rotation.y -= delta * 3.4 * hell
	bau.dj.position.y = 0.32 + 0.12 * schlag - 1.05 * bau.dunkel
	bau.dj.rotation.z = sin(pu * PI) * 0.07 * hell
	for e in bau.gaeste:
		_tanzt(e, delta, pu)
	var t: Node3D = bau.tuer
	t.position = t.position.lerp(st.tuer, minf(1.0, delta * 5.0))
	t.position.y = 0.05 * absf(sin(uhr * 5.0))
	t.visible = st.ph in ["heimlich", "party", "finale", "weiter"]
	schau_zu(t, main.local_player.global_position if ich_ab(t.position) < 16.0 else t.position * 2.0 - o_(), delta)
	if int(st.mo) == 4 and hell > 0.5 and randf() < delta * 5.0:      # Blubberblasen
		main.chips(o_() + Vector3(randf_range(-3, 3), 0.4, randf_range(-3, 3)), Color(0.6, 0.9, 1.0), 3)
	schau_zeigen(st.ph == "party" and ich_ab(o_()) < float(st.r) + 5.0, 460.0, 84.0)
	rede_t -= delta
	if rede_t <= 0.0 and ich_ab(o_()) < 30.0:
		rede_t = randf_range(5.0, 8.0)
		var e: Dictionary = bau.gaeste.pick_random()
		if dunkel:
			spricht("g%d" % e.i, e.n, 1.7, NUR_WALD.pick_random(), 3.0)
		elif st.ph in ["heimlich", "weiter"]:
			spricht("g%d" % e.i, e.n, float(e.hoch) + 0.5, ["Das ist MEIN Lied!", "Pass auf meinen Schwanz auf!", "Ich tanze nur, weil mir kalt ist.", "Wer hat hier gepupst? Ich war's. Aber wer noch?", "Noch eine Runde Beerensaft!"].pick_random(), 2.6)


## Ein Gast: tanzt, macht den ausgerufenen Schritt vor, friert ein oder hockt hinter seinem Busch
func _tanzt(e: Dictionary, delta: float, pu: float) -> void:
	var b: Node3D = e.b
	var weg: float = bau.dunkel
	var was := str(st.was) if st.ph == "party" and bau.runde_t > 0.6 else "tanz"
	var i: int = e.i
	var s := sin(pu * PI + i * PI)
	var pos := Vector3(0, absf(s) * 0.12, 0)
	var dreh := Vector3(0, sin(pu * PI * 0.25 + i) * 0.5, s * 0.1)
	var gr := Vector3(1.0, 1.0 + 0.05 * absf(s), 1.0)
	var freut := "freude" if i % 2 == int(pu / 8.0) % 2 else ""
	match was:
		"spring":
			pos.y = absf(sin(pu * PI)) * 0.75
		"dreh":
			dreh = Vector3(0, uhr * 8.0 * (1.0 if i % 2 == 0 else -1.0), 0.12)
		"schleich":
			gr = Vector3(1.12, 0.6 + 0.06 * s, 1.12)
			pos.y = 0.0
		"frier":
			if bau.runde_t > ANSAGE_S:
				pos = Vector3.ZERO
				dreh = Vector3(0, i * 0.4, 0.22 if i % 2 == 0 else -0.22)
				gr = Vector3.ONE
				freut = "still"
	if st.ph == "finale":
		pos.y = absf(sin(pu * PI + i)) * 0.6
		freut = "freude"
	if weg > 0.0:           # hinter den Busch, nur das Kapi kann kurz nicht aufhören
		var halb := 0.4 if e.art == "kapi" and st.ph == "dunkel" and t_dunkel() < 1.8 else 1.0
		pos = pos.lerp(Vector3(0, -0.1, 0.25), weg * halb)
		gr = gr.lerp(Vector3(1.0, 0.5, 1.0), weg * halb)
		dreh = dreh.lerp(Vector3.ZERO, weg * halb)
	if int(st.mo) == 5 and weg < 0.5 and e.art != "baer":      # Kopfstand
		dreh.z += PI
		pos.y += float(e.hoch) * gr.y + 0.15
	elif int(st.mo) == 4 and weg < 0.5:       # schwimmt
		dreh.x = -0.5 + 0.15 * sin(uhr * 2.0 + i)
		pos.y += 0.35 + 0.15 * sin(uhr * 1.7 + i)
	b.position = b.position.lerp(pos, minf(1.0, delta * 16.0))
	b.rotation = dreh
	b.scale = gr
	(e.busch as Node3D).visible = weg > 0.05
	(e.busch as Node3D).scale = Vector3.ONE * maxf(0.01, weg) * (1.0 + 0.03 * sin(uhr * 9.0 + i))
	if st.ph == "heim":
		e.n.position += (e.n.position * Vector3(1, 0, 1)).normalized() * delta * 5.0
		e.busch.visible = false
	if not e.has("f") or freut == "still":
		return
	match str(e.art):
		"affe":
			var hoch := 2.5 if freut == "freude" else 1.2
			e.f.arm_l.rotation = Vector3(hoch + sin(uhr * 9.0 + i) * 0.5, 0, 0.25)
			e.f.arm_r.rotation = Vector3(hoch - sin(uhr * 9.0 + i) * 0.5, 0, -0.25)
			e.f.kopf.rotation.z = s * 0.2
		"otter":
			fk.wildtiere.bewegen(e.f, delta, 0.0, "jubel" if freut == "freude" else "redet")
		_:
			e.f.bewegen(delta, 0.0, freut if weg < 0.5 else "")


func t_dunkel() -> float:
	return uhr - float(bau.get("psst_t", -9.0))


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var was := str(st.get("was", ""))
	var text: String = main.tr(SCHRITTE[was][1]) if was != "" else main.tr("Gleich kommt der nächste Schritt ...")
	if bau.get("ich_gut", false):
		text = main.tr("Super getanzt!")
	schrift(c, "%s   %d/%d" % [text, clampi(int(st.get("n", 0)), 1, RUNDEN), RUNDEN], Vector2(14, 34), 25, Color(0.6, 1.0, 0.5) if bau.get("ich_gut", false) else Color(1, 0.93, 0.75), g.x - 28.0, HORIZONTAL_ALIGNMENT_CENTER)
	var l := float(st.get("laune", 0.0))
	c.draw_rect(Rect2(20, 50, g.x - 40.0, 18), Color(0.05, 0.03, 0.02, 0.8))
	c.draw_rect(Rect2(20, 50, (g.x - 40.0) * l, 18), Color.from_hsv(fposmod(uhr * 0.2, 1.0), 0.65, 1.0))
	if was != "":        # was von der Runde noch übrig ist
		c.draw_rect(Rect2(20, 72, (g.x - 40.0) * clampf(1.0 - (float(bau.get("runde_t", 0.0)) - ANSAGE_S) / (RUNDE_S - ANSAGE_S), 0.0, 1.0), 4), Color(1, 0.9, 0.6))


func passiert(was: String, d: Array) -> void:
	if headless or bau.is_empty():
		return
	match was:
		"psst":
			bau["psst_t"] = uhr
			ton("knack", o_(), 2.0, 0.7)
			ton("quiek", o_(), 0.0, 1.2)
			spricht("dj", bau.dj, 2.4, PSST[int(d[0])], 2.6)
			for e in bau.gaeste:
				ton("raschel", e.n.global_position, -4.0, randf_range(0.8, 1.3))
				if e.art == "kapi":
					in_sek(1.4, func(): spricht("dj", bau.get("dj"), 2.4, "KAPI! AUFHÖREN! LICHT AUS HEISST TANZEN AUS!", 2.4) if not bau.is_empty() else null)
			if ich_ab(o_()) < 45.0:
				main.notify_local(main.tr("Sie haben euch gehört! Bleibt kurz still, dann feiern sie weiter. Geht langsam oder schleicht."))
		"igel":
			ton("br_verschlafen", bau.tuer.position, -2.0, 1.4)
			spricht("ig", bau.tuer, 1.4, str(d[0]), 5.0)
			main.show_banner(main.tr("Ihr dürft mitfeiern!"), main.tr(MOTTOS[int(st.mo)][0]))
		"gut":
			var p = main._player(int(d[0]))
			if p:
				main.chips(p.global_position + Vector3(0, 0.2, 0), Color(1.0, 0.85, 0.3), 12)
				ton("perfekt", p.global_position, -5.0)
				if p == main.local_player:
					bau["ich_gut"] = true
		"wertung":
			spricht("dj", bau.dj, 1.6, LOB[int(d[1])] if int(d[0]) > 0 else MAU[int(d[1])], 2.4)
			if int(d[0]) > 0:
				ton("applaus", o_(), -8.0)
				fk.nachtglut.welle(o_(), 0.8)
			else:
				ton("ei_wehwah", o_(), -8.0)
		"finale":
			ton("fanfare", o_(), 0.0)
			ton("applaus", o_(), 0.0)
			for i in 5:
				in_sek(i * 0.6, func(): main.confetti_at(o_() + Vector3(randf_range(-3, 3), 3.2, randf_range(-3, 3))))
			in_sek(1.0, func(): ton("feuerwerk", o_() + Vector3(0, 12, 0), 2.0))
			fk.nachtglut.welle(o_(), 2.0)
			spricht("dj", bau.dj, 1.6, "IHR SEID DIE BESTEN! Kein Wort zu den anderen Holzfällern! Und jetzt: weitertanzen bis die Sonne schimpft!", 6.5)
			if ich_ab(o_()) < 40.0:
				main.show_banner(main.tr("Was für eine Party!"), main.tr("Party %d von %d. Beim nächsten Mal gibt es ein neues Motto.") % [int(d[0]), MOTTOS.size()] if int(d[0]) < MOTTOS.size() else main.tr("Ihr kennt alle Mottos. Ihr seid Ehrengäste!"))
		"heim":
			ton("huhn", o_(), 0.0)
			spricht("dj", bau.dj, 1.6, HEIM[int(d[0])], 4.0)


func target(p: Vector3) -> Array:
	if bau.is_empty() or st.is_empty():
		return []
	if st.ph == "heimlich" and fk.schaut(st.tuer + Vector3(0, 0.6, 0), 4.6, 0.55):
		return ["rein", int(uhr) % 3]
	if st.ph in ["party", "finale", "weiter"] and p.y < 1.2 and main._flat(p).distance_to(o_()) < boden_r() + 0.8 and main.local_player.emote_t < 0.6:
		return ["tanz", 0]
	return []


func prompt(t: Array) -> String:
	return main.tr("[E] Flüstern: Dürfen wir mitfeiern?" if t[0] == "rein" else "[E] Tanzen")


func use(t: Array) -> void:
	req.rpc_id(1, str(t[0]), int(t[1]))


# ---------------------------------------------------------------- Prüfen

func spielprobe() -> Array:
	var f := []
	var lp = main.local_player
	tempo_t.clear()
	t_ = 5.0
	lp.global_position = o_() + Vector3(19, 0.2, 0)
	for i in 12:
		lp.global_position.x -= 0.6
		host_takt(0.05)
	if st.ph != "dunkel":
		f.append("nachtparty: Trampeln stört niemanden")
	tempo_t.clear()
	lp.global_position = o_() + Vector3(8, 0.2, 0)
	host_takt(0.05)
	t_ = 9.0
	host_takt(0.05)
	if st.ph != "heimlich":
		return f + ["nachtparty: geht nicht weiter"]
	lp.global_position = st.tuer + Vector3(0.5, 0.2, 0)
	wunsch(1, "rein", 0)
	if st.ph != "party":
		return f + ["nachtparty: Igel lässt keinen herein"]
	lp.global_position = o_() + Vector3(1.0, 0.2, 0)
	for runde in RUNDEN:
		st.was = ""
		reihe = [SCHRITTE.keys()[runde % 6]]
		t_ = 0.0
		host_takt(0.01)
		for i in 26:
			t_ = ANSAGE_S + 0.05 + i * 0.18
			match str(st.was):
				"spring": lp.global_position.y = 0.2 + (0.8 if i % 6 == 2 else 0.0)
				"dreh": lp.yaw += 0.5
				"schleich": lp.schleicht = true
				"lauf": lp.global_position = o_() + Vector3(cos(i * 0.3), 0, sin(i * 0.3)) * 2.0
				"tanz":
					lp.emote_t = 2.0
					lp.emote_kind = "tanz"
			host_takt(0.18)
		lp.schleicht = false
		lp.emote_t = 0.0
		if int(treffer.get(1, 0)) != runde + 1:
			f.append("nachtparty: %s zählt nicht" % reihe_name(runde))
			treffer[1] = runde + 1
		t_ = RUNDE_S + 0.1
		host_takt(0.01)
	if st.ph != "finale" or int(stand("nacht").nachtparty) != 2 or float(st.laune) < 0.9:
		f.append("nachtparty: Finale %s" % [st])
	morgen()
	if st.ph != "heim":
		f.append("nachtparty: geht nicht heim")
	return f


func reihe_name(i: int) -> String:
	return SCHRITTE.keys()[i % 6]


func posen() -> void:
	var vorn := func(d: float, h: float, x := 0.0):
		var ri: Vector3 = (st.tuer - o_()).normalized()
		main._pose(o_() + ri * d + ri.rotated(Vector3.UP, 1.57) * x, o_(), h) if d < 7.0 else blick(o_(), d, h, ri)
	bild_vor("party_1", func():
		vorn.call(9.5, 0.0)
		await get_tree().create_timer(2.0).timeout, 3)
	bild_vor("party_dunkel", func():
		setze({"ph": "dunkel", "schreck": 0})
		passiert("psst", [0])
		vorn.call(8.0, -0.03)
		for i in 8:
			t_ = 0.0
			await get_tree().create_timer(0.3).timeout, 3)
	for i in 6:
		bild_vor("party_m%d" % i, func():
			st.mo = i
			st.ph = "party"
			st.was = SCHRITTE.keys()[i]
			st.n = i + 1
			st.laune = 0.6
			t_ = -60.0
			abbau()
			vorn.call(5.6, -0.06, 1.0)
			await get_tree().create_timer(0.8).timeout
			neuer_stand({"was": st.was})
			await get_tree().create_timer(2.4).timeout, 3)
	bild_vor("party_finale", func():
		st.mo = 0
		st.ph = "finale"
		st.was = ""
		t_ = -60.0
		vorn.call(6.0, -0.02)
		await get_tree().create_timer(0.6).timeout
		passiert("finale", [1, true])
		await get_tree().create_timer(1.6).timeout, 3)
