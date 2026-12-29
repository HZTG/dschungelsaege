extends "res://wald216.gd"
## Runde 217: jede Nacht passiert genau ein Abenteuer im Wald. Der Host sucht eins aus (erst alle nacheinander, das kleinste zuerst, danach
## gemischt) und stellt es 35 bis 80 Meter neben jemanden, der im Wald ist, sonst an den Waldrand beim Camp. Damit niemand sucht: Banner, ein
## Lichtstrahl über den Bäumen, Geräusche aus der Richtung, der bunte Vogel, ein Zeichen auf Kompass und kleiner Karte.
## Stand: prog.wald216.nacht {Abenteuer: wie oft geschafft, zuletzt: Nummer, mond...}. Schlafen und Zeit gehören anderen Dateien, hier wird nur gelesen.

const REIHE_N := ["schlafwandler", "gespenst", "polarlicht", "nachtparty", "mondleiter"]
const AB_ZONE := {"schlafwandler": 1, "gespenst": 1, "polarlicht": 1, "nachtparty": 1, "mondleiter": 2}
const GEWICHT := {"schlafwandler": 3, "gespenst": 2, "polarlicht": 2, "nachtparty": 4, "mondleiter": 1}
const RUF_S := 9.0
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
var takt := 0.0
var ruf_t := 3.0
var strahl: MeshInstance3D
var strahl_da := 0.0


func bauen() -> void:
	pass


func modul_(nm := dran) -> Node:
	return fk.get(nm) if nm in REIHE_N else null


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
	starte(aussuchen())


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


## Host: ein freier Platz, 35 bis 80 Meter neben jemandem
func platz(r: float) -> Vector3:
	var WF := preload("res://wegfrei.gd")
	var l := im_wald()
	var p: Node = l.pick_random() if not l.is_empty() else main.players_node.get_children().pick_random()
	var pp: Vector3 = main._flat(p.global_position)
	if main.cave_of(p.global_position) >= 0 or absf(pp.x) > 1500.0 or absf(pp.z) > 1500.0:
		pp = main.CENTER + Vector3(0, 0, main.ZR[0])
	if l.is_empty():                 # alle im Camp: am Waldrand, wo es jeder sieht
		var ri: Vector3 = (pp - main.CENTER).normalized() if pp.distance_to(main.CENTER) > 1.0 else Vector3.FORWARD
		pp = main.CENTER + ri * (main.ZR[0] + 2.0)
	for weit in [[35.0, 60.0], [30.0, 80.0], [20.0, 110.0]]:
		for v in 6:
			var w := randf() * TAU
			var q: Vector3 = pp + Vector3(cos(w), 0, sin(w)) * randf_range(weit[0], weit[1])
			var z: int = main.zone_at(q)
			if z < 1 or z > int(main.unlocked_zone):
				continue
			if v % 2 == 0:               # die Hälfte gleich neben einem Weg, da kommt man gut hin
				q = WF.auf_pfad(main, randi() % main.TRAILS, main._dist_c(q))
				if pp.distance_to(q) > weit[1] * 1.3 or pp.distance_to(q) < weit[0] * 0.7:
					continue
			var o := buehne(q, 0.0, 22.0, r)
			if o != Vector3.INF and not main._on_trail(o, r * 0.7):
				return o
	return Vector3.INF


func starte(nm: String, o := Vector3.INF) -> bool:
	var m := modul_(nm)
	if o != Vector3.INF:
		o = buehne(o, 0.0, 26.0, m.radius_n)
	m.platz_r = m.radius_n
	if o == Vector3.INF:
		o = platz(m.radius_n)
	while o == Vector3.INF and m.platz_r - 0.7 >= m.kleinster:      # im dichten Wald lieber etwas enger als gar nicht
		m.platz_r -= 0.7
		o = platz(m.platz_r)
	if o == Vector3.INF:
		return false
	var d: Dictionary = m.anfang(o)
	if d.is_empty():
		return false
	gewesen = true
	merke("nacht", "zuletzt", REIHE_N.find(nm))
	merke("nacht", "weg_" + nm, int(stand("nacht").get("weg_" + nm, 0)) + 1)
	an_fx.rpc(nm, d, true)
	return true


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
	for i in 10:
		main.local_player.global_position = (wegstelle(1 + i % 3) if i < 8 else main.CENTER) + Vector3(0, 0.3, 0)
		if platz(3.6) != Vector3.INF:
			n += 1
	print("NACHTREGIE Platz gefunden: %d von 10" % n)
	if n < 7:
		f.append("nachtregie findet nur %d von 10 Plätzen" % n)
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
