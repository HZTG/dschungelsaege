extends "res://waldding.gd"
## Update 168 "Leuchtende Spur": in manchen Nächten wachsen kleine leuchtende Pilze in einer langen Reihe durch den Wald, Lichtwellen
## laufen zu ihrem Ende. Dort steht eine Mondblume, die sich öffnet, wenn jemand kommt. Am Morgen ist alles weg.
## Der Host legt die Punkte (prog.wn.spur.pts), jeder Rechner baut daraus dasselbe Bild.
## Stand: {"pts": [x, z, ...], "zu": 1 bis gepflückt, "warte": Nächte bis zur nächsten, "z": Zone}

const SCHRITT := 3.5
const SCHRITTE := 36
const DICHT := 0.75
const PAUSE_N := 3           # jede dritte Nacht
const LOHN := 12.0
const HARZ := 3
const STOFF := "shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
varying float s;
uniform float kommt = 0.0;
uniform float weg = 0.0;
void vertex() {
	s = INSTANCE_CUSTOM.x * 160.0;
	float da = smoothstep(0.0, 6.0, kommt - s) * (1.0 - weg);
	VERTEX *= da * (1.0 + 0.12 * sin(TIME * 2.0 + INSTANCE_CUSTOM.y * 40.0));
}
void fragment() {
	float welle = pow(0.5 + 0.5 * sin(s * 0.32 - TIME * 2.6), 6.0);
	ALBEDO = mix(COLOR.rgb * 1.7, vec3(0.85, 1.0, 0.92), welle * 0.85) * (1.0 + 1.0 * welle);
}"
const HOF := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
varying float s;
uniform float kommt = 0.0;
uniform float weg = 0.0;
void vertex() { s = INSTANCE_CUSTOM.x * 160.0; }
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float welle = pow(0.5 + 0.5 * sin(s * 0.32 - TIME * 2.6), 6.0);
	ALBEDO = vec3(0.16, 0.85, 0.72);
	ALPHA = pow(max(0.0, 1.0 - r), 2.0) * (0.6 + 0.4 * welle) * smoothstep(0.0, 6.0, kommt - s) * (1.0 - weg);
}"

var war_nacht := false
var suchen := false          # Host: heute Nacht fehlt noch der Platz
var warte_t := 0.0
var spur: Node3D
var gebaut := ""             # Prüfzeichen der gebauten Punkte
var punkte := PackedVector3Array()
var stoffe: Array = []
var blume: Node3D
var blatt: Array = []
var blume_licht: OmniLight3D
var auf := 0.0
var kommt := 0.0
var weg := 0.0
var weit_vorn := 0
var gesehen := false


func _s() -> Dictionary:
	return main.prog.get("wn", {}).get(id, {})


func ende() -> Vector3:
	var p: Array = _s().get("pts", [])
	return Vector3(p[-2], 0, p[-1]) if p.size() >= 4 else Vector3.INF


func takt(an: bool) -> void:
	var nacht: bool = main.is_night() and main.world_event != "finsternis"
	if multiplayer.is_server():
		if nacht != war_nacht:
			war_nacht = nacht
			if nacht and an and not main.prog.get("wn", {}).get("freund", {}).is_empty():
				fach()["warte"] = int(fach().get("warte", 1)) - 1
				suchen = int(fach().warte) <= 0
				warte_t = 8.0
			elif not nacht:
				suchen = false
				if _s().has("pts"):
					fach().erase("pts")
					fach()["warte"] = PAUSE_N
					n.melden()
		if suchen:
			warte_t -= 0.5
			if warte_t <= 0.0:
				warte_t = 6.0
				_anlegen()
	if headless:
		return
	var sig := str(_s().get("pts", []))
	if sig == gebaut:
		return
	gebaut = sig
	if _s().get("pts", []).is_empty():
		if spur:  # der Morgen kommt: alles verblasst
			var alt := spur
			var t := create_tween()
			t.tween_method(func(v: float): _werte(kommt, v), 0.0, 1.0, 5.0)
			t.tween_callback(alt.queue_free)
			spur = null
			blume = null
	else:
		_zeigen()


## Host: vor einem Spieler im Wald loslaufen, immer dorthin, wo Platz ist
func _anlegen() -> void:
	var pl: Array = main.players_node.get_children().filter(func(p):
		var z: int = main.zone_at(p.global_position)
		return main._dist_c(p.global_position) > main.ZR[0] + 8.0 and main.cave_of(p.global_position) < 0 and z <= int(main.unlocked_zone) and main._dist_c(p.global_position) < main.ZR[z])
	if pl.is_empty():
		return
	var weg_ := _suche(main._flat(pl[randi() % pl.size()].global_position))
	if weg_.is_empty():
		return
	suchen = false
	fach()["pts"] = weg_
	fach()["zu"] = 1
	n.melden()


func _suche(start: Vector3) -> Array:
	var z: int = main.zone_at(start)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for versuch in 6:
		var r := rng.randf() * TAU
		var p := start + Vector3(cos(r), 0, sin(r)) * 9.0
		var pts := []
		for i in SCHRITTE:
			var best := -9.0
			var br := r
			for dr in [0.0, -0.45, 0.45, -0.95, 0.95]:
				var q := p + Vector3(cos(r + dr), 0, sin(r + dr)) * SCHRITT
				var c: float = main._dist_c(q)
				if c < main.ZR[z - 1] + 9.0 or c > main.ZR[z] - 9.0 or n.d.frei_halten(q):
					continue
				var luft := _baum_luft(q)
				if luft < 0.0:  # nie durch einen Stamm
					continue
				var note := minf(luft, 1.4) - absf(dr) * 0.25 + rng.randf() * 0.5
				if note > best:
					best = note
					br = r + dr
			if best < 0.1:
				break
			r = br
			p += Vector3(cos(r), 0, sin(r)) * SCHRITT
			pts.append_array([snappedf(p.x, 0.1), snappedf(p.z, 0.1)])
		while pts.size() >= SCHRITTE and (_baum_luft(Vector3(pts[-2], 0, pts[-1])) < 1.7 or main._on_trail(Vector3(pts[-2], 0, pts[-1]), 4.0)):  # die Blume braucht Platz und steht nie auf einem Weg
			pts.resize(pts.size() - 2)
		if pts.size() >= SCHRITTE:
			return pts
	return []


func _baum_luft(p: Vector3) -> float:
	var luft := 9.0
	var v := Vector2(p.x, p.z)
	for dx in [-2.5, 2.5]:
		for dz in [-2.5, 2.5]:
			for i in main.chunk_trees.get(Vector2i(floori((p.x + dx) / main.CHUNK), floori((p.z + dz) / main.CHUNK)), []):
				luft = minf(luft, main.t_pos[i].distance_to(v) - main._base_r(main.t_zone[i]) * main.SIZE_R[main.t_size[i]])
	return luft


# ---------------------------------------------------------------- Bild

func _zeigen() -> void:
	if spur:
		spur.queue_free()
	var p: Array = _s().pts
	var kurve := Curve3D.new()
	for i in range(0, p.size(), 2):
		var m := Vector3(p[i], 0, p[i + 1])
		var tang := Vector3.ZERO if i == 0 or i + 2 >= p.size() else (Vector3(p[i + 2], 0, p[i + 3]) - Vector3(p[i - 2], 0, p[i - 1])) / 6.0
		kurve.add_point(m, -tang, tang)
	var lang := kurve.get_baked_length() - 1.4
	spur = Node3D.new()
	main.add_child(spur)
	spur.global_position = kurve.get_point_position(0)
	stoffe = []
	punkte = PackedVector3Array()
	for art in 2:
		var ab := DICHT if art == 0 else 1.7
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true  # ohne eigene Farbe wären die Pilze schwarz
		mm.use_custom_data = true
		if art == 0:
			mm.mesh = main.glb_mesh(GLB, "SpurPilz")
		else:
			var q := PlaneMesh.new()
			q.size = Vector2.ONE * 4.4
			mm.mesh = q
		mm.instance_count = int(lang / ab)
		for i in mm.instance_count:
			var s := i * ab
			var o := kurve.sample_baked(s)
			var h := float((i * 7919 + 31) % 1000) / 1000.0
			var quer := (kurve.sample_baked(minf(s + 0.5, lang)) - o).normalized().cross(Vector3.UP)
			if art == 0:
				o += quer * (h - 0.5) * 1.1
			o.y = 0.0 if art == 0 else 0.07
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, h * TAU).scaled(Vector3.ONE * (lerpf(0.8, 1.5, h) if art == 0 else 1.0)), o - spur.position))
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(s / 160.0, h, 0, 0))
			if art == 1:
				punkte.append(o)
		var sh := Shader.new()
		sh.code = STOFF if art == 0 else HOF
		var mat := ShaderMaterial.new()
		mat.shader = sh
		stoffe.append(mat)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spur.add_child(mi)
	blume = Node3D.new()
	spur.add_child(blume)
	blume.global_position = ende()
	teil("MondHerz", blume)
	blatt = []
	for ring in 2:
		for i in 6:
			var dreh := Node3D.new()
			dreh.position = Vector3(0, 0.98 - ring * 0.06, 0)
			dreh.rotation.y = (i + ring * 0.5) * TAU / 6.0
			blume.add_child(dreh)
			var b := teil("MondBlatt", dreh, Vector3(0, 0, -0.1))
			b.scale = Vector3.ONE * (0.8 if ring == 0 else 1.1)
			blatt.append([b, ring])
	blume_licht = licht(blume, Vector3(0, 1.8, 0), Color(0.75, 0.68, 1.0), 9.0, 1.2)
	auf = 0.0
	kommt = 0.0
	weit_vorn = 0
	_werte(0.0, 0.0)


func _werte(k: float, w: float) -> void:
	for m in stoffe:
		m.set_shader_parameter("kommt", k)
		m.set_shader_parameter("weg", w)
	if w > 0.0 and blume and is_instance_valid(blume):
		blume.scale = Vector3.ONE * maxf(1.0 - w, 0.01)


func bild(delta: float) -> void:
	if spur == null or blume == null:
		return
	if kommt < 170.0:
		kommt += delta * 9.0
		_werte(kommt, 0.0)
	var p: Vector3 = main._flat(ich())
	var nah := p.distance_to(ende()) < 7.5
	var soll := 1.0 if nah or int(_s().get("zu", 1)) == 0 else 0.0
	if auf != soll:
		if auf == 0.0 and nah:
			ton("funkeln", ende(), 0.0, 0.8)
		auf = move_toward(auf, soll, delta * 0.6)
	var u := smoothstep(0.0, 1.0, auf)
	for b in blatt:
		b[0].rotation.x = lerpf(1.25, 0.28 if b[1] == 0 else -0.05, u) + sin(kommt * 0.2 + b[1]) * 0.02
	blume_licht.light_energy = 1.0 + 3.0 * u
	if weit_vorn < punkte.size() and p.distance_to(punkte[weit_vorn]) > 40.0 and gesehen:
		return
	for i in range(weit_vorn, mini(weit_vorn + 4, punkte.size())):  # Schritt für Schritt klingt es höher
		if p.distance_to(punkte[i]) < 2.6:
			weit_vorn = i + 1
			gesehen = true
			if i % 3 == 0:
				ton("spieluhr", punkte[i], -10.0, 0.7 + 0.9 * i / punkte.size())
			break
	if not gesehen and p.distance_to(punkte[0]) < 16.0 and kommt > 40.0:
		gesehen = true
		main.notify_local("Da leuchtet eine Spur im Wald. Sie ist nur bis zum Morgen da.")


func spuerbar() -> Array:
	return [ende()] if ende() != Vector3.INF and int(_s().get("zu", 1)) == 1 else []


func target() -> Array:
	return [0] if blume and auf > 0.5 and int(_s().get("zu", 1)) == 1 and n.d.schaut(ende() + Vector3(0, 1.1, 0), 3.6, 0.75) else []


func prompt(_t: Array) -> String:
	return "[E] Mondstaub aus der Blüte nehmen"


func use(_t: Array) -> void:
	will("staub")


func bitte(s: int, _was: String, _i: int) -> void:
	if ende() == Vector3.INF or int(_s().get("zu", 1)) == 0 or not bei(s, ende(), 6.0):
		return
	fach()["zu"] = 0
	main._give(s, "harz", HARZ)
	main.notify.rpc("%s hat die Mondblume gefunden! +%s Geld und %d Harz" % [main._pname(s), main.fmt(n.lohn(LOHN)), HARZ])
	n.melden()
	alle("staub")


func fx(was: String, _dat: Array) -> void:
	if was != "staub" or headless or blume == null:
		return
	ton("perfekt", ende(), 2.0, 0.8)
	var g := CPUParticles3D.new()
	var k := SphereMesh.new()
	k.radius = 0.05
	k.height = 0.1
	k.radial_segments = 6
	k.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.94, 0.65)
	k.material = m
	g.mesh = k
	g.amount = 70
	g.lifetime = 4.5
	g.one_shot = true
	g.explosiveness = 0.55
	g.spread = 40.0
	g.gravity = Vector3(0, 0.5, 0)
	g.initial_velocity_min = 0.8
	g.initial_velocity_max = 2.6
	g.position = Vector3(0, 1.4, 0)
	blume.add_child(g)
	g.emitting = true


func selbsttest() -> Array:
	var f := []
	var ok := 0
	for z in [2, 6, 12]:
		var start: Vector3 = main._at_q(main.trail_angle(1, 0.5 * (main.ZR[z - 1] + main.ZR[z])), 0.5 * (main.ZR[z - 1] + main.ZR[z]))
		var pts := []
		for k in 5:  # der Host sucht auch alle 6 s neu
			pts = _suche(start)
			if not pts.is_empty():
				break
		if pts.is_empty():
			continue
		ok += 1
		for i in range(0, pts.size(), 2):
			if main.zone_at(Vector3(pts[i], 0, pts[i + 1])) != z or _baum_luft(Vector3(pts[i], 0, pts[i + 1])) < -0.1:
				f.append("spur läuft falsch z%d" % z)
				break
		if main._on_trail(Vector3(pts[-2], 0, pts[-1]), 3.0):
			f.append("spur Blume auf dem Weg z%d" % z)
		if z == 6 or ok == 1:
			fach()["pts"] = pts
	if ok < 2:
		f.append("spur findet keinen Weg (%d)" % ok)
		return f
	var alt: Vector3 = ich()
	fach()["zu"] = 1
	main.local_player.global_position = ende()
	var g0: float = main.money
	bitte(1, "staub", 0)
	var g1: float = main.money
	bitte(1, "staub", 0)
	if g1 <= g0 or main.money != g1:
		f.append("spur lohn")
	var zeit: float = main.day_time
	main.day_time = 0.5  # Morgen: sie ist weg
	war_nacht = true
	takt(true)
	if _s().has("pts") or int(_s().get("warte", 0)) != PAUSE_N:
		f.append("spur bleibt am Tag")
	main.day_time = zeit
	main.local_player.global_position = alt
	return f


func bilder() -> Array:
	var los := func() -> void:
		main.day_time = 0.93
		war_nacht = true
		if ende() == Vector3.INF:
			var q: float = lerpf(main.ZR[3], main.ZR[4], 0.5)
			fach()["pts"] = _suche(main._at_q(main.trail_angle(1, q), q))
			fach()["zu"] = 1
	return [["spur", func():
		await los.call()
		var p: Array = _s().pts
		var a := Vector3(p[0], 0, p[1])
		main._pose(a - (Vector3(p[8], 0, p[9]) - a).normalized() * 2.5, Vector3(p[8], 0, p[9]), -0.12)
		await get_tree().create_timer(14.0).timeout],
	["blume", func():
		await los.call()
		var p: Array = _s().pts
		var v := Vector3(p[-6], 0, p[-5])
		main._pose(ende() + (v - ende()).normalized() * 3.6, ende(), -0.1)
		await get_tree().create_timer(5.0).timeout]]
