extends Node
## Update 222: der Meisterschlag als kurze Filmszene (Adrian: "rauszoomst und die Axt in Zeitlupe reingeschlagen wird ... so richtig episch").
## Der Host sagt an (los), nach TREFF Sekunden fällt der Baum (hackspass.meister_fx). Wer schlägt, sieht die Szene mit eigener Kamera (film.gd),
## alle anderen sehen dieselbe Haltung an seiner Figur, den Schlag, die Welle und die Schrift und spielen normal weiter.
## Die Zeitlupe steckt nur in den Bewegungen hier, die Spieluhr (Engine.time_scale) bleibt unberührt.

const TREFF := 3.0          # Sekunden bis zum Einschlag
const DAUER := 5.9
const FALL := 2.5           # so lange kippt sein Baum, bei allen gleich
const GEDULD := 0.8         # so lange steht das Bild beim Einschlag und wartet auf den Host
const RISSE := 7
const SPUR := 16
const GOLD := Color(1.0, 0.78, 0.3)
## Die ganze Bewegung: Zeit, Arm rechts (vor, seitlich, Ellbogen), Arm links (vor, seitlich, Ellbogen), Drehung, Rumpf, Handgelenk,
## Knie links, rechts, Bein links, rechts, Kopf, umgedreht (0..1)
const BILDER := [
	[0.0, 0.5, 0.1, 0.5, 0.3, -0.1, 0.3, 0.0, 0.0, -0.5, -0.1, -0.1, 0.05, -0.05, 0.0, 0.0],
	[0.9, 0.95, -0.15, 1.1, 0.95, 0.5, 1.15, 0.0, -0.05, -0.1, -0.25, -0.2, 0.28, -0.28, -0.15, 0.0],
	[1.3, 0.9, -0.15, 1.0, 0.9, 0.5, 1.05, 0.05, 0.05, -0.15, -0.15, -0.12, 0.25, -0.25, -0.05, 0.0],
	[2.0, 2.5, 0.05, 0.75, 2.4, 0.3, 0.85, 0.42, 0.16, -0.35, -0.12, -0.5, 0.2, -0.4, 0.05, 0.0],
	[2.2, 2.65, 0.05, 0.85, 2.55, 0.3, 0.95, 0.5, 0.2, -0.25, -0.12, -0.55, 0.18, -0.42, 0.05, 0.0],
	[3.0, 1.3, -0.12, 0.1, 1.25, 0.45, 0.15, -0.3, -0.22, -1.1, -0.85, -0.3, 0.62, -0.38, -0.05, 0.0],
	[3.55, 1.27, -0.12, 0.1, 1.22, 0.45, 0.15, -0.32, -0.24, -1.1, -0.9, -0.3, 0.64, -0.38, -0.05, 0.0],
	[4.15, 0.25, 0.14, 0.15, -0.25, -0.45, 1.25, 0.0, 0.03, -1.03, -0.12, -0.02, 0.12, -0.12, 0.0, 0.86],
	[5.9, 0.25, 0.14, 0.15, -0.25, -0.45, 1.25, 0.0, 0.05, -1.03, -0.12, -0.02, 0.12, -0.12, 0.08, 0.86]]
const PRUEF := [0.5, 0.8, 1.4, 1.95, 2.05, 2.5, 2.95, 3.15, 3.5, 3.7, 4.5, 5.3]  # an diesen Stellen muss die Kamera frei stehen

var main: Node
var headless := DisplayServer.get_name() == "headless"
var host := {}               # Host: Spieler -> [Baum, Sekunden]
var laeufe := {}             # alle: Spieler -> Szene
var lang := {}               # Baum -> Zeit des Schlags: der kippt langsamer (main.fall_time)
var busch: Array = []        # weggestellte Büsche [MultiMesh, Nummer, Lage]


func _ready() -> void:
	process_priority = 5  # nach Figur, Film und Wetter


# ================================================================ Host

func beginnt(peer: int, idx: int) -> void:
	host[peer] = [idx, 0.0]
	los.rpc(peer, idx)


## Ohne Szene (abgeschaltet, reitet gerade) oder übersprungen: der Schlag kommt sofort
@rpc("any_peer", "call_local", "reliable")
func req_jetzt() -> void:
	if multiplayer.is_server() and host.has(main._sender()):
		host[main._sender()][1] = TREFF


func _host(delta: float) -> void:
	for peer in host.keys():
		var h: Array = host[peer]
		h[1] += delta
		if h[1] < TREFF:
			continue
		host.erase(peer)
		if main.t_state[h[0]] == 0 and main._player(peer) != null:
			main.hs.meister(peer, h[0])


# ================================================================ Alle

@rpc("authority", "call_local", "reliable")
func los(peer: int, idx: int) -> void:
	if headless or idx < 0 or idx >= main.t_pos.size() or main.local_player == null:
		return
	var p = main._player(peer)
	var ich: bool = peer == main._my_id()
	if p == null or laeufe.has(peer) or not ich and main.local_player.global_position.distance_to(main.tree_pos(idx)) > 60.0:
		return
	if ich and not (main.film.kann() and p.is_on_floor() and not p.riding and not p.kopf and p.squash_t <= 0.0 and p.ride_t < 0.0):
		req_jetzt.rpc_id(1)
		return
	var zu: Vector3 = main.tree_pos(idx) - main._flat(p.global_position)
	var l := {"p": p, "idx": idx, "t": 0.0, "ab": -1.0, "ich": ich, "d": zu.normalized() if zu.length() > 0.05 else Vector3.FORWARD, "r": main.tree_r(idx),
			"g": clampf(p.model.scale.y, 0.25, 1.3), "s": 1.0, "k": 1.0, "ton": 0, "spur": []}
	laeufe[peer] = l
	_bauen(l)
	if ich:
		_film(l)


## Der Host hat zugeschlagen, oder der Baum ist schon vorher umgefallen
func treffer(peer: int, idx: int) -> void:
	lang[idx] = Time.get_ticks_msec()
	if laeufe.has(peer):
		_einschlag(laeufe[peer])


func baum_weg(idx: int) -> void:
	for l in laeufe.values():
		if l.idx == idx:
			_einschlag(l)


func faellt_langsam(idx: int) -> bool:
	return Time.get_ticks_msec() - int(lang.get(idx, -99999)) < 2000


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		host.clear()
		for peer in laeufe.keys():
			_weg(peer)
		return
	if multiplayer.is_server():
		_host(delta)
	for peer in laeufe.keys():
		var l: Dictionary = laeufe[peer]
		if not is_instance_valid(l.p) or l.t >= DAUER or l.ich and not main.film.an:
			_weg(peer)
			continue
		if not l.ich:
			l.t = l.t + delta if l.ab >= 0.0 else minf(l.t + delta, TREFF + GEDULD)
			if l.ab < 0.0 and l.t >= TREFF + GEDULD:
				_weg(peer)
				continue
		_zeigen(l, delta)


func _weg(peer: int) -> void:
	var l: Dictionary = laeufe[peer]
	laeufe.erase(peer)
	if is_instance_valid(l.n):
		l.n.queue_free()
	if is_instance_valid(l.axt):
		l.axt.queue_free()
	if is_instance_valid(l.p):  # das richtige Werkzeug kommt zurück in die Hand
		l.p.shown_sammel = -2
		l.p.shown_tier = -1
	if l.ich and main.film.an:
		main.film.beenden()


# ================================================================ Haltung (player._update_visuals, vor bew.merken)

static func bild(t: float) -> Array:
	var i := 0
	while i < BILDER.size() - 2 and t > BILDER[i + 1][0]:
		i += 1
	var a: Array = BILDER[i]
	var b: Array = BILDER[i + 1]
	var u := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	u = pow(u, 1.9) if b[0] == TREFF else u * u * (3.0 - 2.0 * u)
	var out := []
	for k in range(1, a.size()):
		out.append(lerpf(a[k], b[k], u))
	return out


func haltung(p: Node3D) -> void:
	var l: Dictionary = laeufe.get(p.peer_id, {})
	if l.is_empty() or l.p != p:
		return
	var w: float = smoothstep(0.0, 0.35, l.t) * (1.0 - smoothstep(DAUER - 0.4, DAUER, l.t))
	var b := bild(l.t)
	p.bew._arm_r(b[0], b[1], b[2], w)
	p.bew._arm_l(b[3], b[4], b[5], w)
	p.model.rotation.y = lerp_angle(p.model.rotation.y, atan2(-l.d.x, -l.d.z) + b[6] + b[14] * PI, w)
	p.model.rotation.x = lerpf(p.model.rotation.x, b[7], w)
	p.model.rotation.z = lerpf(p.model.rotation.z, 0.0, w)
	p.bew.knie = p.bew.knie.lerp(Vector2(b[9], b[10]), w)
	p.leg_l.rotation = p.leg_l.rotation.lerp(Vector3(b[11], 0, 0), w)
	p.leg_r.rotation = p.leg_r.rotation.lerp(Vector3(b[12], 0, 0), w)
	p.head.rotation = p.head.rotation.lerp(Vector3(b[13], -b[6] * 0.7, 0), w)
	var hh: float = p.bew.HUEFTE + float(p.bau.l)
	p.model.position.y = lerpf(p.model.position.y, p.grund_y() - p.sink + (maxf(p.bew._reicht(hh, b[11], -b[9]), p.bew._reicht(hh, b[12], -b[10])) - hh) * float(p.bau.g), w)
	if l.t > 0.95 and l.t < 1.35:
		p.bew.mund = 0.7  # atmet aus
	p.weht = maxf(p.weht, 0.75 * smoothstep(1.3, 2.2, l.t) * (1.0 - smoothstep(4.2, 5.0, l.t)))  # der Umhang weht im Schwung
	p.bew.bart_v += Vector2(0.02 * sin(l.t * 9.0), 0.012 * sin(l.t * 7.0))


# ================================================================ Kamera

func _film(l: Dictionary) -> void:
	var lp = l.p
	l.auge = lp.cam.global_position
	l.blick = l.auge - lp.cam.global_basis.z * 3.0
	l.start = lp.global_position
	l.ziel = main.tree_pos(l.idx) - l.d * (l.r + _reichweite(l))
	l.ziel.y = lp.global_position.y
	_seite(l)
	lp.yaw = atan2(-l.d.x, -l.d.z)
	lp.pitch = 0.0
	main.leaf_shader.set_shader_parameter("mob_fade", 3)
	_busch_weg(l.ziel, 3.4 * l.g + 0.6)
	main.film.szene(DAUER, _kamera.bind(l), tr("MEISTERSCHLAG"), tr("%s fällt mit einem Hieb") % tr(main.tree_name(l.idx)), 4.1, _takt.bind(l), _ende.bind(l))


func _takt(t: float, l: Dictionary) -> void:
	var lp = l.p
	if l.ab < 0.0 and t > TREFF:  # das Bild steht, bis der Host zuschlägt
		l.wartet = l.get("wartet", 0.0) + t - TREFF
		main.film.t = TREFF
		if l.wartet > GEDULD:
			main.film.t = DAUER
	l.t = main.film.t
	if l.t < 0.75:  # ein, zwei Schritte bis an den Stamm
		var hin: Vector3 = l.start.lerp(l.ziel, smoothstep(0.0, 0.7, l.t)) - lp.global_position
		lp.move_and_collide(Vector3(hin.x, 0, hin.z))
	elif lp.global_position.distance_to(l.ziel) > 6.0:  # weggezaubert
		main.film.t = DAUER
	if l.ab < 0.0:
		main.hg.ton.stille_t = 0.3
	lp.model.visible = _ort(t, l)[0].distance_to(_kopf(l)) > 0.75 * l.g


func _ende(l: Dictionary) -> void:
	main.film.kam.fov = 52.0
	for b in busch:
		if is_instance_valid(b[0]) and b[1] < b[0].instance_count:
			b[0].set_instance_transform(b[1], b[2])
	busch.clear()
	var lp = l.p
	if not is_instance_valid(lp):
		return
	lp.model.visible = not lp.first_person
	main.leaf_shader.set_shader_parameter("mob_fade", lp.laub_fade())
	if l.ab < 0.0 and main._my_id() != 0:  # übersprungen, bevor die Axt saß
		req_jetzt.rpc_id(1)


func _kopf(l: Dictionary) -> Vector3:
	return l.p.global_position + Vector3(0, 1.45 * l.g, 0)


## Winkel ab der Richtung zum Baum, Abstand, Höhe -> Punkt neben der Figur
func _um(l: Dictionary, winkel: float, weit: float, hoch: float) -> Vector3:
	return l.p.global_position + (l.d as Vector3).rotated(Vector3.UP, winkel * l.s) * weit * l.g * l.k + Vector3(0, hoch * l.g, 0)


## [Ort, Blickpunkt, Bildwinkel]
func _ort(t: float, l: Dictionary) -> Array:
	var kopf := _kopf(l)
	var quer: Vector3 = (l.d as Vector3).rotated(Vector3.UP, PI / 2 * l.s)
	var hieb: Vector3 = main.tree_pos(l.idx) - l.d * l.r + Vector3(0, l.p.global_position.y + 1.25 * l.g, 0)
	if t < 0.8:  # aus den Augen heraus, hinten herum nach vorn
		var u := smoothstep(0.0, 0.8, t)
		var o := _um(l, lerpf(PI * 0.95, 1.05, u), 2.3 * sin(minf(1.0, u * 1.6) * PI / 2), lerpf(1.7, 1.45, u))
		return [(l.auge as Vector3).lerp(o, smoothstep(0.0, 0.25, t)), (l.blick as Vector3).lerp(kopf - Vector3(0, 0.15, 0) * l.g, smoothstep(0.0, 0.3, t)), lerpf(70.0, 44.0, u)]
	if t < 2.0:  # nah von vorn
		var u := (t - 0.8) / 1.2
		return [_um(l, lerpf(1.05, 0.8, u), lerpf(2.3, 2.15, u), lerpf(1.45, 1.05, u)), kopf + Vector3(0, lerpf(-0.15, 0.22, u * u), 0) * l.g, lerpf(44.0, 60.0, u * u)]
	if t < TREFF + 0.1:  # neben der Kerbe: die Klinge kommt auf das Bild zu
		var u := clampf((t - 2.0) / 1.0, 0.0, 1.0)
		return [hieb + quer * lerpf(1.75, 1.35, u) * l.g * l.k - l.d * 0.1 * l.g + Vector3(0, lerpf(-0.1, 0.2, u) * l.g, 0), (kopf + Vector3(0, 0.45 * l.g, 0)).lerp(hieb - l.d * 0.55 * l.g, u * u), 66.0]
	if t < 3.6:  # Einschlag von der Seite, etwas weiter weg
		var u := (t - TREFF) / 0.6
		return [_um(l, 1.55, 3.0 + 0.3 * u, 1.0), hieb - l.d * 0.35 * l.g + Vector3(0, 0.5 * u, 0), 56.0]
	var u := (t - 3.6) / (DAUER - 0.45 - 3.6)  # tief von vorn, hinter ihm fällt der Baum
	var o := _um(l, PI - 0.38, 2.9 + 0.35 * u, 0.5 + 0.12 * u)
	var b: Vector3 = kopf + (l.d as Vector3) * 0.6 * l.g - Vector3(0, 0.12, 0) * l.g
	var heim := smoothstep(DAUER - 0.45, DAUER, t)
	var auge: Vector3 = l.p.global_position + Vector3(0, l.auge.y - l.start.y, 0)
	return [o.lerp(auge, heim), b.lerp(auge + l.d * 3.0, heim), lerpf(60.0, 70.0, heim)]


func _kamera(t: float, l: Dictionary) -> Array:
	var o := _ort(minf(t, DAUER), l)
	main.film.kam.fov = o[2]
	if t > 0.45 and t < DAUER - 0.45:  # steht doch etwas dazwischen, kommt sie davor
		var q := PhysicsRayQueryParameters3D.create(_kopf(l), o[0], 1, [l.p.get_rid()])
		var h: Dictionary = main.get_viewport().world_3d.direct_space_state.intersect_ray(q)
		if not h.is_empty():
			o[0] = h.position + (_kopf(l) - h.position).normalized() * 0.3
	if l.ab >= 0.0 and main.cfg.shake:
		var k := 0.085 * exp(-(t - TREFF) * 3.2) + 0.05 * exp(-absf(t - TREFF - FALL) * 9.0)
		o[1] += Vector3(sin(t * 71.0), sin(t * 83.0 + 1.0), sin(t * 67.0 + 2.0)) * k * 2.0
		o[0] += Vector3(sin(t * 59.0), sin(t * 77.0), 0) * k * 0.4
	return o


## Die Seite und den Abstand nehmen, bei denen die ganze Fahrt über weder Stamm noch Fels im Weg ist
func _seite(l: Dictionary) -> void:
	var raum: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
	var steht: Vector3 = l.p.global_position
	l.p.global_position = l.ziel  # gerechnet wird von dort, wo er gleich steht
	var best := 999
	var wahl := [1.0, 1.0]
	for k in [1.0, 0.8, 0.62]:
		for s in [1.0, -1.0]:
			l.s = s
			l.k = k
			var n := 0
			for t in PRUEF:
				var o: Vector3 = _ort(t, l)[0]
				if main._tree_near(o, 0.35) or not raum.intersect_ray(PhysicsRayQueryParameters3D.create(_kopf(l), o, 1, [l.p.get_rid()])).is_empty():
					n += 1
			if n < best:
				best = n
				wahl = [s, k]
	l.s = wahl[0]
	l.k = wahl[1]
	l.belegt = best
	l.p.global_position = steht


## Büsche rund um die Szene kurz wegstellen, danach stehen sie wieder da
func _busch_weg(p: Vector3, r: float) -> void:
	for mi in main.plants_root.get_children():
		if not mi is MultiMeshInstance3D or mi.multimesh == null or mi.multimesh.instance_count == 0 or not (mi.global_transform * mi.get_aabb()).grow(r).has_point(Vector3(p.x, 0.5, p.z)):
			continue
		for i in mi.multimesh.instance_count:
			var t: Transform3D = mi.multimesh.get_instance_transform(i)
			if main._flat(mi.global_transform * t.origin).distance_to(main._flat(p)) < r:
				busch.append([mi.multimesh, i, t])
				mi.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin))


# ================================================================ Axt, Glut, Späne, Riss, Welle

func _reichweite(l: Dictionary) -> float:
	return (0.42 + l.laenge * 0.9) * l.g


func _bauen(l: Dictionary) -> void:
	var p = l.p
	var n := Node3D.new()
	main.add_child(n)
	l.n = n
	# seine Axt noch einmal: sie dreht sich im Handgelenk und glüht. Wer eine Säge hat, nimmt dafür die beste Axt des Teams
	var echt: MeshInstance3D = p.sammel if p.shown_sammel >= 0 else p.tools[main.tool_tier()]
	var axt: MeshInstance3D = echt.duplicate()
	if main.saege_hand(p.player_name):
		var i: int = main.tool_tier()
		while i > 0 and main.TOOL_TIERS[i].get("saw", false):
			i -= 1
		axt.mesh = main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % main.tool_m(i))
	axt.visible = true
	axt.transform = Transform3D.IDENTITY
	p.tool_pivot.add_child(axt)
	l.axt = axt
	var box := axt.mesh.get_aabb()
	l.laenge = clampf(box.end.y, 0.5, 1.4)
	var glut := ShaderMaterial.new()
	glut.shader = preload("res://shaders/klingenglut.gdshader")
	glut.set_shader_parameter("ab", l.laenge * 0.62)
	axt.material_overlay = glut
	l.glut = glut
	var licht := OmniLight3D.new()
	licht.light_color = GOLD
	licht.omni_range = 5.0
	licht.light_energy = 0.0
	n.add_child(licht)
	l.licht = licht
	var band := MeshInstance3D.new()  # der helle Bogen hinter der Klinge
	band.mesh = ImmediateMesh.new()
	band.material_override = _leucht()
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(band)
	l.band = band
	var spaene := MultiMeshInstance3D.new()  # einzelne Späne in Zeitlupe
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = main.hg.spaene.mesh
	mm.instance_count = 10 if main.mobile else 34
	spaene.multimesh = mm
	spaene.material_override = main.hg.spaene_mi.material_override
	spaene.custom_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0)
	spaene.visible = false
	n.add_child(spaene)
	l.spaene = spaene
	l.flug = []
	var welle := MeshInstance3D.new()  # Druckwelle am Boden
	var ring := TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 1.0
	ring.rings = 40
	ring.ring_segments = 4
	welle.mesh = ring
	welle.material_override = _leucht()
	welle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	welle.visible = false
	n.add_child(welle)
	l.welle = welle


func _leucht() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	return m


## Zickzack mit Seitenästen, in RISSE Stücken übereinander: so läuft er den Stamm hinauf
static var _riss_bilder: Array = []
static func riss_bilder() -> Array:
	if not _riss_bilder.is_empty():
		return _riss_bilder
	var rng := RandomNumberGenerator.new()
	rng.seed = 222
	var hoch := 48 * RISSE
	var farbe := Image.create(48, hoch, false, Image.FORMAT_RGBA8)
	var glut := Image.create(48, hoch, false, Image.FORMAT_RGBA8)
	glut.fill(Color.BLACK)
	var aeste := [[24.0, hoch - 1.0, -1.0, 5.0, hoch]]   # x, y, Richtung, Breite, Länge
	for i in 9:
		aeste.append([-1.0, hoch * (0.1 + 0.09 * i), -1.0, 2.0, rng.randf_range(16.0, 30.0)])
	var spur := {}
	for a in aeste:
		var x: float = a[0] if a[0] >= 0.0 else spur.get(int(a[1]), 24.0)
		var y: float = a[1]
		var zug := rng.randf_range(-1.0, 1.0)
		for k in int(a[4]):
			if k % 7 == 0:
				zug = rng.randf_range(-1.3, 1.3) if a[0] >= 0.0 else signf(zug) * rng.randf_range(0.5, 1.4)
			x += zug + ((24.0 - x) * 0.04 if a[0] >= 0.0 else 0.0)
			if a[0] >= 0.0:
				spur[int(y)] = x
			var breit: float = a[3] * (1.0 - 0.75 * k / a[4])
			for q in range(-4, 5):
				var px := int(x) + q
				if px < 0 or px > 47 or y < 0.0 or absf(q) > breit * 0.5 + 0.6:
					continue
				farbe.set_pixel(px, int(y), Color(0.07, 0.03, 0.01, 1.0))
				if absf(q) < breit * 0.3:
					glut.set_pixel(px, int(y), Color(1.0, 0.55, 0.12))
			y -= 1.0
	for i in RISSE:
		var teil := Rect2i(0, hoch - 48 * (i + 1), 48, 48)
		_riss_bilder.append([ImageTexture.create_from_image(farbe.get_region(teil)), ImageTexture.create_from_image(glut.get_region(teil))])
	return _riss_bilder


func _einschlag(l: Dictionary) -> void:
	if l.ab >= 0.0:
		return
	l.ab = 0.0
	l.t = TREFF
	if l.ich:
		main.film.t = TREFF
	var hieb: Vector3 = main.tree_pos(l.idx) - l.d * l.r + Vector3(0, l.p.global_position.y + 1.2 * l.g, 0)
	l.hieb = hieb
	var c: Color = main._tree_colors(l.idx)[0]
	var mm: MultiMesh = l.spaene.multimesh
	l.spaene.position = hieb
	l.spaene.visible = true
	for i in mm.instance_count:
		var v: Vector3 = (-l.d as Vector3).rotated(Vector3.UP, randf_range(-1.3, 1.3)) * randf_range(1.0, 3.6) + Vector3(0, randf_range(0.6, 3.4), 0)
		l.flug.append([v, Vector3(randf(), randf(), randf()).normalized(), randf_range(-9.0, 9.0), randf_range(0.6, 1.7)])
		mm.set_instance_color(i, main.hg._innen(l.idx, c) if i % 3 else c.darkened(0.1))
	l.welle.position = main._flat(hieb) + Vector3(0, l.p.global_position.y + 0.12, 0)
	l.welle.visible = true
	# der Riss
	var hoch: float = minf(main.tree_h(l.idx) * 0.5, 6.5) / RISSE
	var aus := (-l.d as Vector3).rotated(Vector3.UP, -0.7 * l.s)  # zur Kamera hin gedreht
	l.risse = []
	for i in RISSE:
		var b: Array = riss_bilder()[i]
		var d := Decal.new()
		d.texture_albedo = b[0]
		d.texture_emission = b[1]
		d.emission_energy = 5.0
		d.size = Vector3(minf(1.0, l.r * 1.1), l.r * 1.1, hoch)
		d.basis = Basis(aus.cross(Vector3.DOWN), aus, Vector3.DOWN)
		d.position = main.tree_pos(l.idx) + aus * l.r + Vector3(0, hieb.y + hoch * (i + 0.42), 0)
		d.visible = false
		l.n.add_child(d)
		l.risse.append(d)


func _zeigen(l: Dictionary, delta: float) -> void:
	var t: float = l.t
	var p = l.p
	var axt: MeshInstance3D = l.axt
	for m in [p.sammel] + p.tools:
		m.visible = false
	axt.rotation.x = bild(t)[8] * smoothstep(0.0, 0.35, t)
	axt.visible = not p.hammer.visible
	var glueht := smoothstep(1.4, 2.1, t) * (1.0 - smoothstep(3.6, 4.8, t))
	l.glut.set_shader_parameter("kraft", glueht)
	var spitze: Vector3 = axt.global_transform * Vector3(0, l.laenge * 0.85, 0)
	l.licht.global_position = spitze
	l.licht.light_energy = glueht * 1.6 + (6.0 * exp(-(t - TREFF) * 7.0) if l.ab >= 0.0 else 0.0)
	_band(l, axt, t)
	# Töne: der Wald ist still, das Herz schlägt, die Axt saust
	for e in [[0.15, "herz", 2.0, 0.8], [0.95, "herz", 3.0, 0.75], [1.35, "creak", -14.0, 0.7], [1.7, "herz", 4.0, 0.7], [2.45, "wusch", 0.0, 0.55], [2.75, "schwung", 0.0, 0.6]].slice(l.ton):
		if t < e[0]:
			break
		l.ton += 1
		main.play_sfx(e[1], p.global_position + Vector3(0, 1, 0), e[2], e[3])
	if l.ab < 0.0:
		return
	var nach: float = t - TREFF
	var lahm := nach * 0.42  # Späne in Zeitlupe
	for i in l.flug.size():
		var f: Array = l.flug[i]
		var o: Vector3 = f[0] * lahm + Vector3(0, -4.9 * lahm * lahm, 0)
		o.y = maxf(o.y, 0.03 - l.hieb.y + p.global_position.y)
		l.spaene.multimesh.set_instance_transform(i, Transform3D(Basis(f[1], f[2] * lahm).scaled(Vector3.ONE * f[3]), o))
	var u := clampf(nach / 0.9, 0.0, 1.0)
	l.welle.scale = Vector3(1, 0.25, 1) * lerpf(0.6, 11.0, 1.0 - pow(1.0 - u, 2.2))
	l.welle.material_override.albedo_color = Color(1.0, 0.9, 0.65, 0.45 * (1.0 - u))
	if u < 1.0 and main.unwetter:  # Gras, Stämme und Kronen legen sich in die Welle
		for m: ShaderMaterial in [main.leaf_shader, main.bark_shader, main.unterholz.stoff]:
			m.set_shader_parameter("sturm", Vector4(l.d.x, l.d.z, maxf(main.unwetter.wind, 1.1 * sin(u * PI)), 0.0))
	var faellt: Dictionary = main.hg.fall_von(l.idx)
	for i in l.risse.size():
		var d: Decal = l.risse[i]
		if faellt.is_empty() and nach > 0.3:
			d.visible = false
			continue
		d.visible = nach > 0.05 + 0.055 * i
		d.emission_energy = 5.0 * (1.0 - smoothstep(0.8, 1.8, nach))
		if not faellt.is_empty() and d.get_parent() != faellt.n:  # er hängt am Stamm und fällt mit
			d.reparent(faellt.n)


## Der Bogen: die letzten Orte der Klinge als leuchtendes Band
func _band(l: Dictionary, axt: Node3D, t: float) -> void:
	var im: ImmediateMesh = l.band.mesh
	im.clear_surfaces()
	if t < 2.0 or t > TREFF + 0.35:
		return
	l.spur.push_front([axt.global_transform * Vector3(0, l.laenge * 0.98, 0), axt.global_transform * Vector3(0, l.laenge * 0.68, 0), t])
	while l.spur.size() > 60 or t - l.spur[-1][2] > 0.32:
		l.spur.pop_back()
	if l.spur.size() < 3:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for e in l.spur:
		var a: float = (1.0 - (t - e[2]) / 0.33) * smoothstep(2.2, 2.6, t) * (1.0 - smoothstep(TREFF, TREFF + 0.35, t))
		im.surface_set_color(Color(1.0, 0.8, 0.35, 0.6 * a))
		im.surface_add_vertex(e[0])
		im.surface_set_color(Color(1.0, 0.45, 0.1, 0.0))
		im.surface_add_vertex(e[1])
	im.surface_end()


# ================================================================ Prüfen, Bilder

func selbsttest() -> Array:
	var f := []
	for i in range(1, BILDER.size()):
		if BILDER[i][0] <= BILDER[i - 1][0] or BILDER[i].size() != 16:
			f.append("meisterschlag Bild %d" % i)
	if absf(bild(TREFF)[0] - 1.3) > 0.01 or bild(DAUER)[14] < 0.8 or bild(0.0)[14] != 0.0:
		f.append("meisterschlag Haltung")
	if riss_bilder().size() != RISSE:
		f.append("meisterschlag Riss")
	return f


## --meister: die wichtigsten Augenblicke. Läuft über den echten Weg (Host, Film, Treffer)
func posen(args: PackedStringArray) -> void:
	for a in args:
		if a.begins_with("--meister="):
			for z in a.substr(10).split(","):
				for t in [0.25, 0.55, 1.2, 1.95, 2.55, 2.85, 3.02, 3.3, 3.9, 4.6, 5.2, 5.75, 7.0]:
					main.shot_posen.append(["meister%s_%03d" % [z, int(t * 100)], _pose.bind(int(z), t)])


func _pose(z: int, bis: float) -> void:
	if bis < 0.3:
		main.unlocked_zone = maxi(main.unlocked_zone, z)
		main.day_time = 0.42
		main.prog["tag_limit"] = {}
		var i := 0
		while main.t_zone[i] != z or main.t_size[i] != 2 or main.t_state[i] != 0 or main.is_giant(i) or main._edge_kind(i) > 0:
			i += 1
		var o: Vector3 = main.tree_pos(i)
		for k in 16:
			var q: Vector3 = o + Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0)) * (main.tree_r(i) + 2.2)
			if not main._tree_near(q, 0.6):
				main._pose(q + Vector3(0, 0.3, 0), o, 0.0)
				break
		await get_tree().create_timer(3.0).timeout
		main.hs.schlag(1, i, 1.0, true, true, 0)
		print("MEISTER z%d Baum %d Radius %.2f belegt %s Seite %s k %s" % [z, i, main.tree_r(i), laeufe.get(1, {}).get("belegt"), laeufe.get(1, {}).get("s"), laeufe.get(1, {}).get("k")])
	# in kleinen Schritten hin, dann steht das Bild
	var ms := Time.get_ticks_msec()
	for n in [self, main.film, main.hg]:
		n.set_process(false)
	while main.film.an and main.film.t < bis and Time.get_ticks_msec() - ms < 60000:
		for n in [main.film, main.hg, self]:
			n._process(1.0 / 30.0)
		main.local_player._update_visuals(1.0 / 30.0)
		await get_tree().process_frame
	if bis > DAUER:
		for n in [self, main.film, main.hg]:
			n.set_process(true)
