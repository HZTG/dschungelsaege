extends "res://wald216.gd"
## Runde 217: nachts wachsen im Wald leuchtende Pflanzen, jede Zone hat ihre eigenen (art/nacht217.py, Gn...). Kommt jemand nah, biegen sie sich
## zur Seite, werden groß und hell, und ein Lichtring läuft durch alle anderen. Jede Pflanze klingt, zwölf in einer Nacht ergeben ein Schlaflied.
## Kein einziges echtes Licht: selbst leuchtendes Material, je Form ein Zeichen-Aufruf, dazu einer für den Schein am Boden.
## Tags und mitten im Camp ist nichts da und nichts rechnet. Alles hängt nur vom Feld ab, darum sehen alle dasselbe.

const N17 := "res://models/nacht217.glb"
const TON := [1.0, 0.75, 0.84, 1.0, 1.12, 0.84, 1.0, 1.26, 1.5, 1.26, 1.12, 1.0]
const RUHE_S := 6.0          # so lange klingt dieselbe Pflanze nicht noch einmal
const NAH := 1.5
## je Zone: [Form, Farbe, zweite Form, Farbe]
const ZONE := [[],
	["GnGlocke", Color(1.0, 0.78, 0.28), "GnKelch", Color(0.6, 1.0, 0.45)], ["GnPilz", Color(0.45, 1.0, 0.85), "GnFarn", Color(0.6, 0.95, 0.4)],
	["GnFarn", Color(0.3, 1.0, 0.6), "GnRanke", Color(0.95, 0.6, 1.0)], ["GnKelch", Color(1.0, 0.6, 0.35), "GnRanke", Color(0.5, 0.95, 1.0)],
	["GnRanke", Color(0.75, 1.0, 0.3), "GnGlocke", Color(1.0, 0.55, 0.75)], ["GnPuste", Color(1.0, 0.72, 0.3), "GnGlocke", Color(1.0, 0.45, 0.3)],
	["GnGlocke", Color(0.6, 0.7, 1.0), "GnFarn", Color(0.7, 1.0, 0.95)], ["GnKelch", Color(1.0, 0.45, 0.85), "GnRanke", Color(0.7, 0.55, 1.0)],
	["GnPilz", Color(1.0, 0.6, 0.3), "GnKoralle", Color(1.0, 0.35, 0.5)], ["GnPuste", Color(0.55, 1.0, 0.75), "GnKelch", Color(1.0, 0.6, 0.85)],
	["GnRanke", Color(0.4, 1.0, 0.5), "GnFarn", Color(0.3, 0.85, 1.0)], ["GnKristall", Color(0.75, 0.55, 1.0), "GnPuste", Color(0.95, 0.9, 1.0)],
	["GnGlocke", Color(0.5, 1.0, 0.6), "GnKristall", Color(0.45, 0.8, 1.0)], ["GnPilz", Color(1.0, 0.5, 0.2), "GnPuste", Color(1.0, 0.8, 0.35)],
	["GnKoralle", Color(0.35, 1.0, 0.9), "GnKelch", Color(1.0, 0.5, 0.45)], ["GnKristall", Color(1.0, 0.45, 0.15), "GnKoralle", Color(1.0, 0.7, 0.25)],
	["GnPuste", Color(0.9, 0.95, 1.0), "GnGlocke", Color(1.0, 0.4, 0.35)], ["GnKristall", Color(0.45, 0.9, 1.0), "GnKoralle", Color(0.75, 0.7, 1.0)],
	["GnPilz", Color(0.6, 0.5, 1.0), "GnPuste", Color(0.4, 0.9, 1.0)], ["GnPuste", Color(0.85, 1.0, 0.9), "GnFarn", Color(0.6, 1.0, 0.75)],
	["GnKelch", Color(1.0, 0.7, 0.85), "GnGlocke", Color(1.0, 0.85, 0.95)], ["GnGlocke", Color(1.0, 0.82, 0.25), "GnRanke", Color(1.0, 0.95, 0.55)],
	["GnPuste", Color(0.7, 0.8, 1.0), "GnKristall", Color(0.6, 0.7, 1.0)], ["GnKristall", Color(1.0, 0.65, 0.9), "GnKelch", Color(0.6, 0.95, 1.0)],
	["GnKoralle", Color(0.8, 0.45, 1.0), "GnPilz", Color(0.4, 1.0, 0.8)]]
const REAGIERT := "uniform float da = 0.0;
uniform vec4 leute[4];
uniform vec4 welle[3];
varying vec3 glut;
float hell(vec2 o, float ph, out vec2 weg) {
	float n = 0.0;
	weg = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		float d = distance(o, leute[i].xy);
		float k = (1.0 - smoothstep(1.0, 6.5, d)) * leute[i].w;
		n = max(n, k);
		weg += normalize(o - leute[i].xy + vec2(0.001)) * (1.0 - smoothstep(0.3, 1.9, d)) * leute[i].w;
	}
	float w = 0.0;
	for (int i = 0; i < 3; i++) {
		float d = distance(o, welle[i].xy) - welle[i].z * 13.0;
		w += exp(-d * d * 0.16) * welle[i].w * max(0.0, 1.0 - welle[i].z * 0.28);
	}
	return 0.62 + 0.16 * sin(TIME * 1.3 + ph * 6.283) + 0.75 * n + 1.5 * w;
}
"
const STOFF := "shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
" + REAGIERT + "
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 weg;
	float h = hell(o.xz, INSTANCE_CUSTOM.a, weg);
	float auf = da * (0.8 + 0.3 * clamp(h - 0.6, 0.0, 1.4));
	vec3 zug = vec3(weg.x, 0.0, weg.y) * VERTEX.y * 0.55 + vec3(sin(TIME * 1.4 + o.x), 0.0, cos(TIME * 1.1 + o.z)) * 0.05 * VERTEX.y;
	VERTEX = VERTEX * auf + (vec4(zug, 0.0) * MODEL_MATRIX).xyz / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	glut = COLOR.a < 0.5 ? mix(INSTANCE_CUSTOM.rgb, vec3(1.0, 0.97, 0.88), clamp(h - 1.0, 0.0, 0.3)) * mix(COLOR.rgb, vec3(1.0), 0.35) * (0.75 + 0.75 * h) : COLOR.rgb * (0.25 + 0.25 * h) + INSTANCE_CUSTOM.rgb * 0.24 * h;
}
void fragment() { ALBEDO = glut; }"
const SCHEIN := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
" + REAGIERT + "
void vertex() {
	vec2 weg;
	glut = INSTANCE_CUSTOM.rgb * hell(MODEL_MATRIX[3].xz, INSTANCE_CUSTOM.a, weg) * da * 0.5;
}
void fragment() {
	float r = 1.0 - length(UV * 2.0 - 1.0);
	ALBEDO = glut;
	ALPHA = r > 0.0 ? r * r : 0.0;
}"

var da_ := 0.0
var mitte := Vector2i(99999, 0)
var felder := {}              # Feld -> [[Form, Transform, Farbe, Phase]]
var fehlt: Array = []         # Felder, die noch gesucht werden (eins je Bild)
var netze := {}               # Form -> MultiMeshInstance3D
var schein: MultiMeshInstance3D
var stoffe: Array = []
var pflanzen: Array = []      # was gerade steht: [Ort, Zeit des letzten Klangs]
var wellen: Array = []        # [x, z, Alter, Stärke]
var takt := 0.0
var neu := []                # das Feld, das gerade entsteht, und wie weit es ist
var schritt := 0
var los := ""                # für dieses Abenteuer ist schon Platz gemacht
var gehoert := {}             # diese Nacht schon berührt (nur ich)
var ton_nr := 0


func feld_gr() -> float:
	return 17.0 if main.mobile else 21.0


func bauen() -> void:
	node = Node3D.new()
	node.name = "NachtGlut"
	node.visible = false
	main.add_child(node)


func ist_da() -> bool:
	return main.is_night() and int(main.cfg.tut) >= int(main.tutor.basis) and ich_ab(main.CENTER) > main.ZR[0] - 30.0 and main.local_player.global_position.y > -20.0 and main.cave_of(main.local_player.global_position) < 0 and main.zone_at(main.local_player.global_position) <= main.MAX_ZONE


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null or headless:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.1 if node.visible else 1.0
		_takt()
	if not node.visible:
		return
	da_ = move_toward(da_, 1.0 if ist_da() else 0.0, delta / 3.0)
	if da_ <= 0.0:
		_leeren()
		return
	for w in wellen:
		w[2] += delta
	wellen = wellen.filter(func(w): return w[2] < 3.6)
	_werte()
	if not fehlt.is_empty():
		# jedes Bild nur ein Grüppchen, sonst ruckelt es am Handy
		neu.append_array(_gruppe(fehlt[0], schritt))
		schritt += 1
		if schritt < gruppen():
			return
		felder[fehlt.pop_front()] = neu
		neu = []
		schritt = 0
		if fehlt.is_empty():
			_zusammen()


func _takt() -> void:
	uhr = Time.get_ticks_msec() * 0.001
	var an := ist_da()
	if not an and not node.visible:
		if not main.is_night():
			gehoert.clear()
		return
	if an:
		node.visible = true
		var g := feld_gr()
		var p: Vector3 = main.local_player.global_position
		var m := Vector2i(floori(p.x / g), floori(p.z / g))
		if m != mitte:
			mitte = m
			_vergiss()
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					if not felder.has(m + Vector2i(dx, dz)):
						fehlt.append(m + Vector2i(dx, dz))
			if fehlt.is_empty():
				_zusammen()
		elif los != fk.nachtregie.dran and fehlt.is_empty():       # ein Abenteuer beginnt oder endet: Platz machen
			_zusammen()
	for pl in main.players_node.get_children():
		if pl.global_position.distance_to(main.local_player.global_position) < 40.0 and pl.global_position.y < 3.0:
			_beruehrt(pl)


func _beruehrt(pl: Node3D) -> void:
	var q: Vector3 = main._flat(pl.global_position)
	for e in pflanzen:
		if q.distance_squared_to(e[0]) > NAH * NAH or uhr - float(e[1]) < RUHE_S:
			continue
		e[1] = uhr
		welle(e[0])
		main.play_sfx("z_kling", e[0], -5.0 if pl == main.local_player else -11.0, TON[ton_nr % TON.size()])
		ton_nr += 1
		main.chips(e[0] + Vector3(0, 0.7, 0), e[2], 5)
		if pl == main.local_player and not gehoert.has(e[0]):
			gehoert[e[0]] = true
			if gehoert.size() == TON.size():
				req_lied.rpc_id(1)
		return


func welle(o: Vector3, stark := 1.0) -> void:
	wellen.append([o.x, o.z, 0.0, stark])
	if wellen.size() > 3:
		wellen.pop_front()


## Zwölf Pflanzen: das Schlaflied ist fertig
@rpc("any_peer", "call_local", "reliable")
func req_lied() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not main.is_night() or not darf(s, p.global_position, 5.0, 5000):
		return
	lied_fx.rpc(main._flat(p.global_position))
	lohn(s, "nachtglut", 1, 4.0, "honig", 1, "Du hast den Pflanzen ihr ganzes Schlaflied vorgespielt. Sie schnarchen jetzt in Grün.")


@rpc("authority", "call_local", "reliable")
func lied_fx(o: Vector3) -> void:
	if headless or ich_ab(o) > 60.0:
		return
	for k in 3:
		in_sek(0.45 * k, func():
			welle(o, 1.6)
			main.play_sfx("z_kling", o, 0.0, [0.75, 1.0, 1.5][k]))
	main.play_sfx("spieluhr", o, -4.0)
	main.confetti_at(o + Vector3(0, 2.0, 0))


# ---------------------------------------------------------------- Wo sie wachsen

func gruppen() -> int:
	return 5 if main.mobile else 7


func _vergiss() -> void:
	fehlt.clear()
	neu = []
	schritt = 0


func _feld(f: Vector2i) -> Array:
	var out := []
	for h in gruppen():
		out.append_array(_gruppe(f, h))
	return out


## Grüppchen aus zwei bis drei Pflanzen
func _gruppe(f: Vector2i, h: int) -> Array:
	var g := feld_gr()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(f.x, f.y, h)) + 217
	var out := []
	var m := Vector3((f.x + rng.randf()) * g, 0, (f.y + rng.randf()) * g)
	var art := rng.randi() % 4 == 0
	for k in 2 if main.mobile else 3:
		var o := m + Vector3(rng.randf_range(-1.7, 1.7), 0, rng.randf_range(-1.7, 1.7))
		var gr := rng.randf_range(0.75, 1.35) * (1.25 if k == 0 else 0.85)
		var dreh := rng.randf() * TAU
		var ph := rng.randf()
		var z: int = main.zone_at(o)
		if z < 1 or z >= ZONE.size() or main._dist_c(o) < main.ZR[0] + 1.0 or main._on_trail(o, 1.9) or main._blocked(o, z, true) or not main._trees_near(o, 0.75).is_empty() or main.draussen.frei_halten(o) or fk.frei_halten(o):
			continue
		out.append([ZONE[z][2 if art else 0], Transform3D(Basis(Vector3.UP, dreh).scaled(Vector3.ONE * gr), o), ZONE[z][3 if art else 1], ph])
	return out


func _stoffe_bauen() -> void:
	for c in [STOFF, SCHEIN]:
		var s := ShaderMaterial.new()
		s.shader = Shader.new()
		s.shader.code = c
		stoffe.append(s)
	stoffe[1].render_priority = 1


func _zusammen() -> void:
	los = fk.nachtregie.dran
	if stoffe.is_empty():
		_stoffe_bauen()
	var je := {}
	var alles := []
	var alt := {}
	for e in pflanzen:
		alt[e[0]] = e[1]
	pflanzen = []
	for f in felder.keys():
		if absi(f.x - mitte.x) > 2 or absi(f.y - mitte.y) > 2:
			if absi(f.x - mitte.x) > 5 or absi(f.y - mitte.y) > 5:
				felder.erase(f)
			continue
		for e in felder[f]:
			if fk.nachtregie.kahl(e[1].origin):
				continue
			je.get_or_add(e[0], []).append(e)
			alles.append(e)
			pflanzen.append([e[1].origin, alt.get(e[1].origin, -99.0), e[2]])
	for form in netze:
		netze[form].visible = je.has(form)
	for form in je:
		if not netze.has(form):
			netze[form] = _netz(main.glb_mesh(N17, form), stoffe[0])
		_fuellen(netze[form].multimesh, je[form], 0.0)
	if schein == null:
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * 4.2
		schein = _netz(q, stoffe[1])
	_fuellen(schein.multimesh, alles, 0.05)


func _netz(m: Mesh, s: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = s
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	return mi


func _fuellen(mm: MultiMesh, l: Array, hoch: float) -> void:
	if mm.instance_count < l.size():
		mm.instance_count = l.size() + 16
	mm.visible_instance_count = l.size()
	for i in l.size():
		var t: Transform3D = l[i][1]
		t.origin.y += hoch
		mm.set_instance_transform(i, t)
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(l[i][2], l[i][3]))


func _werte() -> void:
	if stoffe.is_empty():
		return
	var l := []
	for p in main.players_node.get_children():
		if l.size() < 4 and p.global_position.y < 6.0:
			l.append(Vector4(p.global_position.x, p.global_position.z, 0.0, 1.0))
	while l.size() < 4:
		l.append(Vector4.ZERO)
	var w := wellen.map(func(x): return Vector4(x[0], x[1], x[2], x[3]))
	while w.size() < 3:
		w.append(Vector4.ZERO)
	for s in stoffe:
		s.set_shader_parameter("da", smoothstep(0.0, 1.0, da_))
		s.set_shader_parameter("leute", l)
		s.set_shader_parameter("welle", w)


func _leeren() -> void:
	node.visible = false
	mitte = Vector2i(99999, 0)
	felder.clear()
	pflanzen.clear()
	_vergiss()
	wellen.clear()


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if ZONE.size() != main.MAX_ZONE + 1:
		f.append("nachtglut: %d Zonen" % ZONE.size())
	for z in range(1, ZONE.size()):
		for k in [0, 2]:
			if main.glb_mesh(N17, ZONE[z][k]) == null:
				f.append("nachtglut: %s fehlt" % ZONE[z][k])
	var n := 0
	var o := wegstelle(1)
	var t0 := Time.get_ticks_usec()
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			n += _feld(Vector2i(floori(o.x / feld_gr()) + dx, floori(o.z / feld_gr()) + dz)).size()
	print("NACHTGLUT %d Pflanzen, 25 Felder in %.1f ms" % [n, (Time.get_ticks_usec() - t0) / 1000.0])
	if n < 20:
		f.append("nachtglut: nur %d Pflanzen in Zone 1" % n)
	return f


func posen() -> void:
	for z in [1, 2, 3]:
		main.shot_posen.append(["nachtglut_z%d" % z, func():
			if z > main.unlocked_zone:
				main.unlocked_zone = z
				await get_tree().create_timer(16.0 if z > 3 else 0.1).timeout      # ein neues Kapitel holt sonst alle ins Camp
			main.day_time = 0.95
			main.cfg.tut = 99
			main.draussen.klima.force = "trocken"
			var o := wegstelle(z)
			main._pose(o, o + (main.CENTER - o).normalized() * -8.0, -0.12)
			await get_tree().create_timer(5.0).timeout
			var best := pflanzen.filter(func(e): return ich_ab(e[0]) < 30.0)
			best.sort_custom(func(a, b): return ich_ab(a[0]) < ich_ab(b[0]))
			if not best.is_empty():
				var ri: Vector3 = main._flat(main.local_player.global_position - best[0][0]).normalized()
				main._pose(best[0][0] + ri * 3.4, best[0][0], -0.14)
			await get_tree().create_timer(4.0).timeout])
