extends Node
## Update 147 Abgabe-Kreise (Adrian: "so'n Kreis davor, dass man weiß, wo man reinlaufen muss, dass das abgegeben wird"):
## Überall, wo man Holz verkaufen oder abgeben kann, liegt eine leuchtende Baumscheibe am Boden. Wer etwas dabei hat und
## hineinläuft, gibt es ab, ohne Taste. Grün = Geld, Blau = Lager, Gold = Glück, Orange = Bau und Verarbeitung.
## Ist der Rucksack voll, laufen Pfeile am Boden zum nächsten Verkaufs-Kreis.

const LP := preload("res://lagerplan.gd")
const R := 2.0             # Radius der Scheibe
const SICHT := 70.0
const LKW_VOR := Vector3(0, 0, 5.9)   # so weit liegt der Kreis vor dem Laster
const FARBE := {"geld": Color(0.35, 0.95, 0.35), "lager": Color(0.35, 0.7, 1.0), "gold": Color(1.0, 0.8, 0.25), "bau": Color(1.0, 0.58, 0.22)}
const PFEILE := 9
const PFEIL_AB := 1.9
const WEG_S := 9.0         # so lange zeigen die Pfeile zum großen Ziel
const STEHT_S := 4.0       # so lange herumgestanden: noch einmal zeigen
const FALSCH_M := 10.0     # so weit in die falsche Richtung: noch einmal zeigen
const RING_WEIT := 45.0
const PFEIL_WEG := 7.0     # näher am Kreis braucht man keine Pfeile mehr
const SCHEIBE := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec4 farbe : source_color = vec4(0.4, 0.9, 0.4, 1.0);
uniform float wach = 0.0;
uniform float voll = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = atan(p.y, p.x);
	float zitter = sin(w * 5.0) * 0.012 + sin(w * 11.0 + 1.3) * 0.007;
	float d = r + zitter;
	if (d > 0.99) { discard; }
	float rinde = smoothstep(0.84, 0.86, d);
	float ringe = smoothstep(0.3, 0.5, abs(fract(d * 6.0 - TIME * 0.35 * wach) - 0.5) * 2.0);
	float fuell = step(d, voll * 0.84);
	float puls = 0.75 + 0.25 * sin(TIME * 4.0) * wach;
	vec3 c = mix(farbe.rgb * 0.55, farbe.rgb * 1.15, ringe);
	c = mix(c, vec3(1.0, 1.0, 0.9), fuell * 0.45);
	c = mix(c, farbe.rgb * mix(0.8, 1.5, wach), rinde);
	ALBEDO = c * puls;
	ALPHA = max(rinde * mix(0.65, 0.95, wach), mix(0.16, 0.5, wach) * mix(0.55, 1.0, ringe) + fuell * 0.3);
}"
## Ring um das Ziel: innen leer, damit man sieht, was darin steht
const ZIELRING := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec4 farbe : source_color = vec4(1.0, 0.8, 0.25, 1.0);
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float puls = 0.5 + 0.5 * sin(TIME * 4.0);
	float band = smoothstep(0.70, 0.76, r) * (1.0 - smoothstep(0.94, 0.99, r));
	float welle = smoothstep(0.08, 0.0, abs(r - 0.70 * fract(TIME * 0.6))) * 0.35;
	ALBEDO = farbe.rgb * (1.0 + 0.35 * puls);
	ALPHA = max(band * (0.7 + 0.25 * puls), welle);
}"
const SCHEIN := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec4 farbe : source_color = vec4(0.4, 0.9, 0.4, 1.0);
uniform float wach = 0.0;
void fragment() {
	float h = 1.0 - UV.y;
	ALBEDO = farbe.rgb;
	ALPHA = pow(1.0 - h, 2.2) * 0.34 * wach * (0.8 + 0.2 * sin(TIME * 3.0 + UV.x * 25.0));
}"

var main: Node
var headless := DisplayServer.get_name() == "headless"
var liste: Array = []      # [{id, pos, ry, art, text, halt, kann, tun}]
var knoten := {}           # id -> {n, m, s, wach}
var drin := ""             # Kreis, in dem ich gerade stehe
var drin_t := 0.0
var acc := 0.0
var pfeile: MultiMeshInstance3D
var pf_mat: StandardMaterial3D
var pf_t := 0.0
var weg := {"ziel": Vector3(1e9, 0, 0), "t": 0.0, "nah": 0.0, "ort": Vector3.ZERO, "steht": 0.0}
var ring: Node3D
var ring_ort := Vector3.INF
var hinweis_ab := 0


## Alle Kreise in der Nähe von p. Wird jede halbe Sekunde neu gebaut: Zonen gehen auf.
func orte(p: Vector3) -> Array:
	var out := []
	var hat_holz := func() -> bool: return main.carry.get(main._my_id(), 0) > 0
	var ladung := func() -> bool: return hat_holz.call() or _karre_voll()
	var hof: Node3D = main.holzhof.node if main.holzhof else null
	out.append(_station("muehle", "geld", "VERKAUFEN", 0.35, ladung, _verkaufen))
	if hof:
		var lager := bool(main.prog.get("hof", {}).get("lager", false))
		out.append(_vor("hof", hof.global_transform, 3.5, "lager" if lager else "geld", "EINLAGERN" if lager else "VERKAUFEN", 0.35, ladung, _verkaufen))
	out.append(_station("truhe", "lager", "EINLAGERN", 0.35, func() -> bool: return hat_holz.call() or _karre_staemme(), _einlagern))
	if main.unlocked_zone >= 2:
		out.append(_station("auktion", "gold", "VERSTEIGERN", 1.6, hat_holz, func(): main.req_auction.rpc_id(1)))
	if not main.ship.is_empty():
		out.append(_station("hafen", "geld", "LUFTSCHIFF", 0.35, hat_holz, func(): main.req_ship_deliver.rpc_id(1)))
	if main.fab_open and main.fab_lvl[0] > 0:
		out.append(_kreis("fabrik", main.FAB_POS + Vector3(-11, 0, 0), PI / 2, "bau", "FABRIK", 0.35, hat_holz, func(): main.req_fab_deposit.rpc_id(1)))
	var bw = main.bauwerk
	if bw and bw.node and not bw.fertig():
		out.append(_vor("bauwerk", bw.node.global_transform * Transform3D(Basis(), bw.TAFEL), 0.2, "bau", "BAUSTELLE", 1.0, hat_holz, func(): bw.req_liefern.rpc_id(1)))
	for z in range(2, main.unlocked_zone + 1):
		for i in main._truck_spots(z).size():
			var q: Vector3 = main._truck_spots(z)[i]
			if main._flat(q).distance_to(main._flat(p)) < SICHT + 10.0 or i == 0:
				out.append(_kreis("lkw%d_%d" % [z, i], main._flat(q) + LKW_VOR, PI, "geld", "VERKAUFEN", 0.35, ladung, _verkaufen))
	var kw = main.draussen.karawane if main.draussen else null
	if kw and kw.balken and kw.offen():
		out.append(_vor("karawane", Transform3D(Basis(Vector3.UP, kw.node.global_rotation.y), kw.balken.global_position), 1.8, "geld", "DOPPELT", 0.6, _wunschholz, func(): kw.req_ankauf.rpc_id(1)))
	if main.draussen and main.draussen.posten:
		var po = main.draussen.posten
		for z in po.knoten:
			if po.stufe(z) >= 1:
				out.append(_vor("posten%d" % z, (po.knoten[z].node as Node3D).global_transform * Transform3D(Basis(), po.KISTE), 0.6, "geld", "VERKAUFEN", 0.35, hat_holz, _verkaufen))
	out.append_array(main.funktionen.bretter.kreise())
	return out.filter(func(k): return not main.baustellen.kreis_zu(k.id))


func _kreis(id: String, pos: Vector3, ry: float, art: String, text: String, halt: float, kann: Callable, tun: Callable) -> Dictionary:
	return {"id": id, "pos": main._flat(pos), "ry": ry, "art": art, "text": text, "halt": halt, "kann": kann, "tun": tun}


## Kreis vor der Vorderseite (-Z) eines Dings, das dort `tief` Meter weit reicht
func _vor(id: String, t: Transform3D, tief: float, art: String, text: String, halt: float, kann: Callable, tun: Callable) -> Dictionary:
	return _kreis(id, t * Vector3(0, 0, -tief - R - 0.2), t.basis.get_euler().y, art, text, halt, kann, tun)


func _station(k: String, art: String, text: String, halt: float, kann: Callable, tun: Callable) -> Dictionary:
	var ry: float = main.station_rot.get(k, 0.0)
	var v: Vector2 = LP.VERSATZ.get(k, Vector2.ZERO)
	var tief: float = float(LP.PLAN[k][4]) * 0.5 - v.y
	if LP.HALLEN.values().any(func(e): return LP._drin(e, main.station_pos[k], 0.0)):
		tief += 1.3  # vor der Hallenkante, nicht unter dem Dach
	return _vor(k, Transform3D(Basis(Vector3.UP, ry), main._flat(main.station_pos[k])) * Transform3D(Basis(), Vector3(v.x, 0, 0)), tief, art, text, halt, kann, tun)


func _karre_voll() -> bool:
	return _karre_staemme() or (main.holz2 != null and main.holz2.schiebe_ich() and int(main.holz2.karren.get(main._my_id(), {}).get("riese", -1)) >= 0)


## Ein Riesenstamm zählt hier nicht: den kann man nur verkaufen
func _karre_staemme() -> bool:
	var h = main.holz2
	return h != null and h.schiebe_ich() and not h.karren.get(main._my_id(), {}).get("zs", []).is_empty()


func _einlagern() -> void:
	if _karre_staemme():
		main.holz2.req_karre_lager.rpc_id(1)
	if main.carry.get(main._my_id(), 0) > 0:
		main.req_store.rpc_id(1)


## Karawane kauft nur ihre Wunsch-Sorte (doppelter Preis)
func _wunschholz() -> bool:
	var wz: int = main.draussen.karawane.wunsch_zone()
	return wz in main.carry_z.get(main._my_id(), PackedByteArray())  # carry_list kennt nur der Host, bei einem Gast ging der Kreis nie los


func _verkaufen() -> void:
	if _karre_voll():
		main.holz2.req_karre_verkauf.rpc_id(1)
	if main.carry.get(main._my_id(), 0) > 0:
		main.req_sell.rpc_id(1)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null or not is_instance_valid(main.local_player):
		return
	var p: Vector3 = main._flat(main.local_player.global_position)
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		liste = orte(p)
		if not headless:
			_zeigen(p)
	var jetzt := {}
	for k in liste:
		if (k.pos as Vector3).distance_to(p) < R:
			jetzt = k
			break
	if jetzt.is_empty():
		drin = ""
		drin_t = 0.0
	else:
		_drin(jetzt, delta)
	if headless:
		return
	for k in liste:
		if knoten.has(k.id):
			var kn: Dictionary = knoten[k.id]
			var soll := 1.0 if k.kann.call() else 0.0
			kn.wach = move_toward(kn.wach, soll, delta * 3.0)
			var voll := clampf(drin_t / float(k.halt), 0.0, 1.0) if drin == k.id and soll > 0.0 else 0.0
			if kn.get("war") != [kn.wach, voll]:  # Runde 214: nur bei Änderung an die Grafik
				kn.war = [kn.wach, voll]
				kn.m.set_shader_parameter("wach", kn.wach)
				kn.s.set_shader_parameter("wach", kn.wach)
				kn.m.set_shader_parameter("voll", voll)
	_pfeile(p, delta, jetzt.is_empty())


func _drin(k: Dictionary, delta: float) -> void:
	if drin != k.id:
		drin = k.id
		drin_t = 0.0
		if not k.kann.call() and Time.get_ticks_msec() > hinweis_ab:
			hinweis_ab = Time.get_ticks_msec() + 60000
			main.notify_local("Hier gibst du dein Holz ab. Hack erst ein paar Bäume, dann lauf wieder in den Kreis.")
	if not k.kann.call():
		drin_t = 0.0
		return
	drin_t += delta
	if drin_t >= float(k.halt):
		drin_t = -0.6  # kurze Pause, bis das Geld angekommen ist
		hinweis_ab = 1 << 60  # wer einmal abgegeben hat, braucht den Satz nie mehr
		k.tun.call()


# ---------------------------------------------------------------- Aussehen

func _zeigen(p: Vector3) -> void:
	var da := {}
	for k in liste:
		if (k.pos as Vector3).distance_to(p) > SICHT:
			continue
		da[k.id] = true
		if knoten.has(k.id) and (knoten[k.id].text != k.text or knoten[k.id].pos != k.pos):
			knoten[k.id].n.queue_free()
			knoten.erase(k.id)
		if not knoten.has(k.id):
			knoten[k.id] = _bauen(k)
	for id in knoten.keys():
		if not da.has(id):
			knoten[id].n.queue_free()
			knoten.erase(id)


func _bauen(k: Dictionary) -> Dictionary:
	var n := Node3D.new()
	n.name = "Kreis_" + str(k.id)
	main.add_child(n)
	n.global_position = Vector3(k.pos.x, main._ground_y(k.pos, 0.0) + 0.05, k.pos.z)
	n.rotation.y = k.ry
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * R * 2.0
	var m := _stoff(SCHEIBE, FARBE[k.art])
	_teil(n, pm, m, Vector3.ZERO)
	var cm := CylinderMesh.new()
	cm.top_radius = R * 0.93
	cm.bottom_radius = R * 0.93
	cm.height = 1.5
	cm.cap_top = false
	cm.cap_bottom = false
	var s := _stoff(SCHEIN, FARBE[k.art])
	_teil(n, cm, s, Vector3(0, 0.75, 0))
	var l := Label3D.new()
	l.set_meta("schrift_frei", true)
	l.text = k.text
	l.font = main.font_bold
	l.font_size = 96
	l.outline_size = 28
	l.outline_modulate = Color(0.1, 0.06, 0.03)
	l.modulate = Color(1.0, 0.98, 0.88)
	var w: float = main.font_bold.get_string_size(tr(k.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x if main.font_bold else 500.0
	l.pixel_size = minf(R * 1.62 / maxf(w, 1.0), 0.6 / 96.0)
	l.position = Vector3(0, 0.04, 0)
	l.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI / 2)  # liegt am Boden, zu lesen für den, der davor steht
	l.visibility_range_end = 40.0
	n.add_child(l)
	return {"n": n, "m": m, "s": s, "wach": 0.0, "text": k.text, "pos": k.pos}


func _stoff(code: String, c: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("farbe", c)
	return m


func _teil(n: Node3D, mesh: Mesh, m: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "KreisLaub"  # campcheck.gd: liegt absichtlich auf der Straße
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


## Mitte des nächsten Kreises, der mein Holz jetzt kauft (Pfeile am Boden und Ziel-Karte zeigen auf denselben), INF = keiner
func verkauf(p: Vector3) -> Vector3:
	var best := Vector3.INF
	for k in liste:
		if k.art == "geld" and k.id != "hafen" and (k.id != "karawane" or k.kann.call()) and (k.pos as Vector3).distance_to(p) < best.distance_to(p):
			best = k.pos
	return best


## Kreis zum Einlagern vor dem Holzlager
func lager() -> Vector3:
	for k in liste:
		if k.id == "truhe":
			return k.pos
	return main._flat(main.station_pos.get("truhe", main.FIRE_POS))


## Rucksack voll: Pfeile laufen am Boden zum nächsten Verkaufs-Kreis, oder zum Holzlager, wenn dort nur noch Holz für das Sparziel fehlt.
## Sonst zu dem, was gerade dran ist (raten.weg_ziel). Runde 217: ein leuchtender Ring am Boden zeigt, wo genau
func _pfeile(p: Vector3, delta: float, draussen: bool) -> void:
	var ziel := Vector3.INF
	var frei: bool = draussen and main.overlay_kind == ""
	var wahl: bool = main.funktionen and main.funktionen.campmitte and not main.funktionen.campmitte.wunsch.is_empty()  # selbst gewählt geht vor
	if frei and not wahl and main.carry.get(main._my_id(), 0) >= main.bag_cap():
		ziel = main.raten.holz_weg()
		if ziel == Vector3.INF:
			ziel = verkauf(p)
	var gold: bool = ziel == Vector3.INF and frei
	if gold:  # Update 155: zur empfohlenen Verbesserung, sobald das Geld reicht
		ziel = main.raten.weg_ziel(p)
	var lumi: bool = gold and main.raten.lernt_noch() and main.tutor.ziel != Vector3.INF
	if gold and ziel != Vector3.INF and not lumi and not wahl and not _zeigt_noch(p, ziel, delta):
		ziel = Vector3.INF
	_ring(p, ziel if gold and (lumi or ziel.distance_to(p) < RING_WEIT) else Vector3.INF)
	var an := ziel != Vector3.INF and ziel.distance_to(p) > PFEIL_WEG
	if pfeile == null:
		if not an:
			return
		_pfeile_bauen()
	pfeile.visible = an and not main.funktionen.bandheld.spiele
	if not an:
		return
	pf_mat.albedo_color = Color(1.0, 0.8, 0.25) if gold else Color(0.6, 1.0, 0.45)
	pf_t = fmod(pf_t + delta * 1.6, 1.0)
	if p.distance_to(LP.MITTE) < LP.AUSSEN_R and ziel.distance_to(LP.MITTE) < LP.AUSSEN_R:  # im Camp über die Straßen, nicht durch Häuser
		ziel = main.funktionen.campmitte.ecke(p, ziel)
	var dir := (ziel - p).normalized()
	var weit := ziel.distance_to(p) - R
	var b := Basis.looking_at(dir)
	for i in PFEILE:
		var ab := 1.6 + (i + pf_t) * PFEIL_AB
		var q := p + dir * minf(ab, weit)
		q.y = main._ground_y(q, 0.0) + 0.09
		var gr := clampf(minf(i + pf_t, PFEILE - i - pf_t), 0.0, 1.0) if ab < weit else 0.0
		pfeile.multimesh.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * maxf(gr, 0.001)), q))


## Der Weg zum großen Ziel soll nicht nerven: Er kommt bei einem neuen Ziel, dann wieder, wenn man stehen bleibt oder falsch läuft.
## Wer richtig unterwegs ist, braucht ihn nicht.
func _zeigt_noch(p: Vector3, ziel: Vector3, delta: float) -> bool:
	var ab := ziel.distance_to(p)
	if ziel.distance_to(weg.ziel) > 12.0:
		weg = {"ziel": ziel, "t": WEG_S, "nah": ab, "ort": p, "steht": 0.0}
	weg.nah = minf(weg.nah, ab)
	weg.steht = weg.steht + delta if p.distance_to(weg.ort) < 1.0 and not main.local_player.chopping else 0.0
	if weg.steht == 0.0:
		weg.ort = p
	if weg.steht > STEHT_S or ab > weg.nah + FALSCH_M:
		weg.t = WEG_S
		weg.nah = ab
	weg.t = maxf(0.0, weg.t - delta)
	return weg.t > 0.0


func _ring(p: Vector3, ziel: Vector3) -> void:
	if ziel == Vector3.INF or liste.any(func(k): return ziel.distance_to(k.pos) < R):  # dort leuchtet schon ein Kreis
		if ring:
			ring.visible = false
		return
	if ring == null:
		ring = Node3D.new()
		ring.name = "ZielRing"
		main.add_child(ring)
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * 2.0
		_teil(ring, pm, _stoff(ZIELRING, FARBE.gold), Vector3.ZERO)
	ring.visible = true
	if ring_ort == ziel:
		return
	ring_ort = ziel
	var baum: int = main.tutor.ziel_baum if main.raten.lernt_noch() else -1
	var r: float = main.tree_r(baum) + 1.0 if baum >= 0 and main._flat(main.tree_pos(baum)).distance_to(ziel) < 0.5 else 1.5
	var rand := ziel + (p - ziel).normalized() * r
	ring.scale = Vector3(r, 1, r)
	ring.global_position = Vector3(ziel.x, main._ground_y(rand, 0.0) + 0.07, ziel.z)


func _pfeile_bauen() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lage in [[Color(0.22, 0.1, 0.02), 0.16, 0.0], [Color.WHITE, 0.0, 0.02]]:  # Update 176: brauner Rand, sonst sieht man es auf hellem Stein kaum
		var r: float = lage[1]
		st.set_color(lage[0])
		for s in [-1.0, 1.0]:  # ein Winkel aus zwei schrägen Balken, Spitze nach -Z
			var ecken := [Vector3(0, lage[2], -0.55 - r * 1.4), Vector3(s * (0.62 + r), lage[2], 0.12 - r * 0.4), Vector3(s * (0.62 + r), lage[2], 0.5 + r * 1.2), Vector3(0, lage[2], -0.17 + r)]
			for i in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(ecken[i])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.6, 1.0, 0.45)
	m.vertex_color_use_as_albedo = true
	pf_mat = m
	st.set_material(m)
	pfeile = MultiMeshInstance3D.new()
	pfeile.name = "KreisPfeile"
	pfeile.multimesh = MultiMesh.new()
	pfeile.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pfeile.multimesh.mesh = st.commit()
	pfeile.multimesh.instance_count = PFEILE
	pfeile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pfeile.custom_aabb = AABB(Vector3(-9000, -50, -9000), Vector3(18000, 200, 18000))
	main.add_child(pfeile)


# ---------------------------------------------------------------- Prüfen (--selftest)

## Adrian 29.12.: "Man kann mit der Schubkarre nichts ins Holzlager legen"
func _karre_test(me: int) -> Array:
	var h = main.holz2
	var alt_k = h.karren[me].duplicate() if h.karren.has(me) else null
	var alt_l: Array = h.karre_liste.get(me, []).duplicate()
	var lager: int = main.wood_store
	main.wood_store = main.wood_cap() - 2
	main.local_player.global_position = lager() + Vector3(0, 0.5, 0)
	h.karre_sync(me, lager(), 0.0, true, PackedByteArray([1, 1, 1]), -1)
	h.karre_liste[me] = [[1, 5.0], [1, 5.0], [1, 5.0]]
	h.req_karre_lager()
	var f := []
	if main.wood_store != main.wood_cap() or h.karre_liste[me].size() != 1:
		f.append("Schubkarre am Holzlager: Lager %d von %d, noch %d in der Karre" % [main.wood_store, main.wood_cap(), h.karre_liste[me].size()])
	main.wood_store = lager
	h.karre_liste[me] = alt_l
	if alt_k == null:
		h.karre_weg(me)
	else:
		h.karre_sync(me, alt_k.pos, alt_k.yaw, alt_k.push, alt_k.zs, alt_k.riese)
	return f


func selbsttest() -> Array:
	var f := []
	var me: int = main._my_id()
	var alt: Vector3 = main.local_player.global_position
	var alt_liste: Array = main.carry_list.get(me, []).duplicate()
	var geld: float = main.money
	for id in ["muehle", "hof", "truhe"]:
		var k: Dictionary = {}
		for q in orte(alt):
			if q.id == id:
				k = q
		if k.is_empty():
			f.append("kreis %s fehlt" % id)
			continue
		if main.lplan.flaeche(k.pos, "", 0.0) != "":
			f.append("kreis %s liegt in %s" % [id, main.lplan.flaeche(k.pos, "", 0.0)])
		var h_alt = main.prog.get("hof", {}).get("lager", false)
		if id != "truhe":
			main.prog.get("hof", {})["lager"] = false
		var lager: int = main.wood_store
		main.wood_store = 0
		main._set_carry_list(me, [[1, 5.0], [1, 5.0]])
		var vor: float = main.money
		main.local_player.global_position = k.pos + Vector3(0, 0.5, 0)
		k.tun.call()
		if id == "muehle":
			var alt_l := liste
			liste = [k]
			if main.hud2.abgabe(k.pos + Vector3(1, 0, 1)).distance_to(k.pos) > R:
				f.append("Zielkarte zeigt neben den Kreis zum Verkaufen")
			liste = alt_l
		if main.carry.get(me, 0) != 0 or (id == "truhe" and main.wood_store != 2) or (id != "truhe" and main.money <= vor):
			f.append("kreis %s nimmt nichts: holz %d lager %d geld %.1f" % [id, main.carry.get(me, 0), main.wood_store, main.money - vor])
		main.wood_store = lager
		if main.prog.has("hof"):
			main.prog.hof["lager"] = h_alt
	f.append_array(_karre_test(me))
	main.money = geld
	main._set_carry_list(me, alt_liste)
	main.local_player.global_position = alt
	return f
