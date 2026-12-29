extends "res://wald216.gd"
## Runde 217: jede Nacht passiert genau ein Abenteuer im Wald. Der Host sucht eins aus (erst alle nacheinander, das kleinste zuerst, danach
## gemischt) und stellt es 35 bis 80 Meter neben jemanden, der im Wald ist, sonst an den Waldrand beim Camp. Damit niemand sucht: Banner, ein
## Lichtstrahl über den Bäumen, Geräusche aus der Richtung, der bunte Vogel, ein Zeichen auf Kompass und kleiner Karte.
## Stand: prog.wald216.nacht {Abenteuer: wie oft geschafft, zuletzt: Nummer, mond...}. Schlafen und Zeit gehören anderen Dateien, hier wird nur gelesen.

const REIHE_N := ["schlafwandler", "gespenst", "polarlicht", "nachtparty", "mondleiter"]
const AB_ZONE := {"schlafwandler": 1, "gespenst": 1, "polarlicht": 1, "nachtparty": 1, "mondleiter": 2}
const GEWICHT := {"schlafwandler": 3, "gespenst": 2, "polarlicht": 2, "nachtparty": 4, "mondleiter": 1}
const RUF_S := 9.0
const VERSUCHE := 1200        # Punkte je Größe, bevor es enger werden darf
const STRAHL := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 farbe : source_color = vec3(1.0);
uniform float da = 0.0;
void fragment() {
	float quer = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float v = clamp(UV.y * 2.0, 0.0, 1.0);        // oben 0, unten 1
	float hoch = pow(v, 1.4);
	float lauf = 0.75 + 0.25 * sin(v * 26.0 + TIME * 2.4);
	ALBEDO = farbe * (0.6 + 0.4 * quer);
	ALPHA = quer * quer * hoch * lauf * da * 0.85;
}"

var war_nacht := false
var warte := 14.0             # Host: so lange nach Einbruch der Nacht
var dran := ""                # alle: das läuft gerade
var gewesen := false          # Host: heute war schon etwas
var such := {}                # Host: Suche nach einem Platz, siehe _suchen
var takt := 0.0
var ruf_t := 3.0
var strahl: MeshInstance3D
var strahl_da := 0.0


func bauen() -> void:
	genau = true


func modul_(nm := dran) -> Node:
	return fk.get(nm) if nm in REIHE_N else null


## Steht hier gerade ein Abenteuer? Dann stellt sich kein Wanderer hinein (wald216.buehne)
func hier(p: Vector3, r: float) -> bool:
	var m := modul_()
	return m != null and m.laeuft() and m.o_().distance_to(p) < m.radius_n + r


## Leuchtpflanzen: steht hier gerade ein Bett, eine Leiter oder eine Tanzfläche?
func kahl(p: Vector3) -> bool:
	var m := modul_()
	return m != null and m.laeuft() and m.kahl().any(func(k): return p.distance_to(main._flat(k[0])) < k[1] + 0.3)


## Kompass, kleine Karte und Weltkarte: [Ort, Name, Farbe] oder leer
func zeichen() -> Array:
	var m := modul_()
	return [m.zeig_ort(), m.titel_n, m.farbe] if m and m.laeuft() and m.strahl_an else []


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	if multiplayer.is_server():
		takt -= delta
		if takt <= 0.0:
			takt = 0.5
			_host()
		if not such.is_empty():
			_weitersuchen()
	if not headless and (dran != "" or strahl_da > 0.0):
		_zeigen(delta)


func _host() -> void:
	var nacht: bool = main.is_night() and main.world_event != "finsternis"
	if nacht != war_nacht:
		war_nacht = nacht
		if nacht:
			warte = 14.0
			gewesen = false
		elif dran != "":
			modul_().morgen()
	if not nacht or gewesen or dran != "" or main.players_node.get_child_count() == 0:
		return
	warte -= 0.5
	if warte > 0.0:
		return
	warte = 8.0
	if main.day_time > 0.1 and main.day_time < 0.8 or stoert():   # so kurz vor dem Morgen fängt nichts mehr an
		return
	if such.is_empty():
		var nm := aussuchen()
		such = {"nm": nm, "r": modul_(nm).radius_n, "v": 0}


func stoert() -> bool:
	return main.anfangs_ruhe() or int(main.cfg.tut) < int(main.tutor.basis) or main.world_event != "" or fk.mond.t >= 0.0 or main.grossmomente and main.grossmomente.belegt() or fk.ringnacht.an() or fk.im_lied()


func aussuchen() -> String:
	var d := stand("nacht")
	var l := REIHE_N.filter(func(a): return int(main.unlocked_zone) >= int(AB_ZONE[a]))
	if int(d.get("leiter", 0)) > 0 and randf() < 0.5:       # die angefangene Leiter wartet
		return "mondleiter"
	for a in l:
		if int(d.get(a, 0)) == 0 and int(d.get("weg_" + a, 0)) < 2:   # zweimal ist keiner hingegangen: dann kommt erst etwas anderes
			return a
	var topf := []
	for a in l:
		if REIHE_N.find(a) != int(d.get("zuletzt", -1)):
			for k in int(GEWICHT[a]):
				topf.append(a)
	return topf.pick_random() if not topf.is_empty() else l[0]


## Host: sucht einen freien Platz 35 bis 80 Meter neben jemandem, jedes Bild nur ein paar Punkte, sonst ruckelt es. Im dichten Wald lieber etwas
## enger als gar nicht. such = {nm, r, v (Versuche)}
func _suchen(ms_je_bild := 1.5) -> Vector3:
	var WF := preload("res://wegfrei.gd")
	var ende := Time.get_ticks_usec() + int(ms_je_bild * 1000.0)
	var m := modul_(such.nm)
	while Time.get_ticks_usec() < ende:
		such.v += 1
		if such.v > VERSUCHE:
			such.v = 0
			such.r -= 0.7
			if such.r < m.kleinster:
				such = {}
				return Vector3.INF
		if such.v % 30 == 1 or not such.has("p"):
			such["p"] = _von_wo()
		var weit: Array = [[35.0, 60.0], [30.0, 80.0], [20.0, 160.0]][such.v * 3 / (VERSUCHE + 1)]
		var w := randf() * TAU
		var q: Vector3 = such.p + Vector3(cos(w), 0, sin(w)) * randf_range(weit[0], weit[1])
		if such.v % 2 == 0:               # die Hälfte gleich neben einem Weg, da kommt man gut hin
			q = WF.auf_pfad(main, randi() % main.TRAILS, main._dist_c(q)) + Vector3(cos(w), 0, sin(w)) * randf_range(such.r, 16.0)
			if such.p.distance_to(q) > weit[1] * 1.3 or such.p.distance_to(q) < weit[0] * 0.7:
				continue
		if passt(q, such.r) and not main._on_trail(q, such.r * 0.7):
			return q
	return Vector3.INF


func _von_wo() -> Vector3:
	var l := im_wald()
	var p: Node = l.pick_random() if not l.is_empty() else main.players_node.get_children().pick_random()
	var pp: Vector3 = main._flat(p.global_position)
	if main.cave_of(p.global_position) >= 0 or absf(pp.x) > 1500.0 or absf(pp.z) > 1500.0:
		pp = main.CENTER + Vector3(0, 0, main.ZR[0])
	if l.is_empty():                 # alle im Camp: am Waldrand, wo es jeder sieht
		var ri: Vector3 = (pp - main.CENTER).normalized() if pp.distance_to(main.CENTER) > 1.0 else Vector3.FORWARD
		pp = main.CENTER + ri * (main.ZR[0] + 2.0)
	return pp


## Host. o = nur für Prüfung und Bilder: hier in der Nähe, sofort
func starte(nm: String, o := Vector3.INF) -> bool:
	var m := modul_(nm)
	if o != Vector3.INF:
		such = {"nm": nm, "r": m.radius_n, "v": 0}
		o = buehne(o, 0.0, 26.0, m.radius_n)
		for mal in 5:
			if such.is_empty():
				such = {"nm": nm, "r": m.radius_n, "v": 0}
			while o == Vector3.INF and not such.is_empty():
				o = _suchen(50.0)
	if o == Vector3.INF:
		return false
	m.platz_r = float(such.get("r", m.radius_n))
	such = {}
	return _beginn(nm, o)


func _beginn(nm: String, o: Vector3) -> bool:
	var d: Dictionary = modul_(nm).anfang(o)
	if d.is_empty():
		return false
	gewesen = true
	merke("nacht", "zuletzt", REIHE_N.find(nm))
	merke("nacht", "weg_" + nm, int(stand("nacht").get("weg_" + nm, 0)) + 1)
	an_fx.rpc(nm, d, true)
	return true


## Host, jedes Bild solange gesucht wird
func _weitersuchen() -> void:
	var nm: String = such.nm
	var o := _suchen()
	if o == Vector3.INF:
		return
	var m := modul_(nm)
	m.platz_r = such.r
	such = {}
	if gewesen or dran != "" or not main.is_night() or stoert():
		return
	_beginn(nm, o)


func vorbei(nm: String) -> void:
	if multiplayer.is_server() and dran == nm:
		aus_fx.rpc()


func beenden() -> void:
	if dran != "":
		aus_fx.rpc()


func fuer_neue(id: int) -> void:
	if dran != "":
		an_fx.rpc_id(id, dran, modul_().st, true)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func an_fx(nm: String, d: Dictionary, laut: bool) -> void:
	var m := modul_(nm)
	if m == null:
		return
	if dran != "":
		modul_().aus()
	dran = nm
	m.los(d)
	ruf_t = 2.0
	if headless or not laut or int(main.cfg.tut) < int(main.tutor.basis):
		return
	main.show_banner(main.tr(m.titel_n), main.tr(m.satz_n))
	main.play_sfx("sz_stern", null, -5.0, 0.8)
	if m.strahl_an and fk.wegvogel.ziel == Vector3.INF and not fk.im_lied():
		fk.wegvogel.zeig(m.zeig_ort())


@rpc("authority", "call_local", "reliable")
func aus_fx() -> void:
	if dran == "":
		return
	var m := modul_()
	if not headless and fk.wegvogel.ziel.is_equal_approx(m.zeig_ort()):
		fk.wegvogel.aus()
	dran = ""
	m.aus()


func _zeigen(delta: float) -> void:
	var z := zeichen()
	strahl_da = move_toward(strahl_da, 0.0 if z.is_empty() or modul_().eigen_strahl else smoothstep(9.0, 30.0, ich_ab(z[0])), delta * 0.8)
	if strahl == null:
		if z.is_empty():
			return
		var c := CylinderMesh.new()
		c.top_radius = 3.6
		c.bottom_radius = 1.5
		c.height = 70.0
		c.radial_segments = 7
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		var s := ShaderMaterial.new()
		s.shader = Shader.new()
		s.shader.code = STRAHL
		strahl = MeshInstance3D.new()
		strahl.mesh = c
		strahl.material_override = s
		strahl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(strahl)
	strahl.visible = strahl_da > 0.01
	if z.is_empty():
		return
	strahl.position = z[0] + Vector3(0, 35.0, 0)
	strahl.material_override.set_shader_parameter("farbe", z[2])
	strahl.material_override.set_shader_parameter("da", strahl_da)
	ruf_t -= delta
	if ruf_t <= 0.0:
		ruf_t = RUF_S
		var d := ich_ab(z[0])
		if d > 12.0 and d < 160.0 and main.cave_of(main.local_player.global_position) < 0:      # aus der Richtung, aber nie zu leise
			var p: Vector3 = main.local_player.global_position
			main.play_sfx(modul_().ruf[0], p + (z[0] - main._flat(p)).normalized() * minf(d, 16.0) + Vector3(0, 1.5, 0), -3.0 - d * 0.07, modul_().ruf[1])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("wald216", {}).duplicate(true), main.money, main.inv.duplicate(true), main.local_player.global_position, main.unlocked_zone, main.prog.get("tag_limit"), main.day_time]
	main.prog["wald216"] = {}
	main.unlocked_zone = 5
	main.day_time = 0.9
	var n := 0
	var bilder := 0
	for i in 12:
		main.local_player.global_position = (wegstelle(1 + i % 4) if i < 9 else main.CENTER) + Vector3(0, 0.3, 0)
		such = {"nm": ["nachtparty", "mondleiter", "gespenst"][i % 3], "r": modul_(["nachtparty", "mondleiter", "gespenst"][i % 3]).radius_n, "v": 0}
		var o := Vector3.INF
		while o == Vector3.INF and not such.is_empty():
			o = _suchen()
			bilder += 1
		if o != Vector3.INF:
			n += 1
			var t0 := Time.get_ticks_usec()
			modul_(such.nm).platz_r = such.r
			modul_(such.nm).anfang(o)
			print("NACHTREGIE %s Radius %.1f, Aufbau %.1f ms" % [such.nm, such.r, (Time.get_ticks_usec() - t0) / 1000.0])
		such = {}
	print("NACHTREGIE Platz gefunden: %d von 12, im Schnitt %d Bilder zu 1,5 ms" % [n, bilder / 12])
	if n < 10:
		f.append("nachtregie findet nur %d von 12 Plätzen" % n)
	for a in REIHE_N:
		if aussuchen() != a:
			f.append("nachtregie: %s statt %s" % [aussuchen(), a])
		merke("nacht", a, 1)
	for a in REIHE_N:
		if not starte(a, wegstelle(2)):
			f.append("nachtregie: %s geht nicht los" % a)
			continue
		f.append_array(modul_(a).spielprobe())
		if modul_(a).laeuft():
			vorbei(a)
		if dran != "" or modul_(a).laeuft():
			f.append("nachtregie: %s hört nicht auf" % a)
	main.prog["wald216"] = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.local_player.global_position = alt[3]
	main.unlocked_zone = alt[4]
	main.prog.erase("tag_limit")
	if alt[5] != null:
		main.prog["tag_limit"] = alt[5]
	main.day_time = alt[6]
	return f


func posen() -> void:
	main.shot_posen.append(["nacht_richtung", func():
		main.day_time = 0.95
		main.cfg.tut = 99
		main.draussen.klima.force = "trocken"
		beenden()
		fk.gespenst.probe_los(2)
		main._pose(fk.gespenst.o_() + (main.CENTER - fk.gespenst.o_()).normalized() * -42.0, fk.gespenst.o_(), 0.12)
		await get_tree().create_timer(5.0).timeout])
