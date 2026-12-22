extends Node
## Update 132 Morgenrot-Bäume: jeden Spieltag sind ein paar andere Bäume im Wald besonders. Man sieht es nur bei Sonnenaufgang:
## dann glühen Krone und Stamm, Funken steigen auf, der Boden schimmert. Wer ihn jetzt fällt, bekommt zwei Morgenrot-Hölzer
## und ein rotes Blatt fürs Album. Nach dem Sonnenaufgang ist es wieder ein normaler Baum.
## Welche Bäume das sind, rechnet jeder aus Baum-Nummer und Spieltag (kein Netz-Verkehr, keine Daten im Spielstand).

var main: Node
var fk: Node
var natur: Node
var headless := DisplayServer.get_name() == "headless"

const VON := 0.17            # Sonnenaufgang im Spiel ist 0.25
const BIS := 0.34
const EINER_VON := 900       # Bäume, damit auf jeder Wanderung einer zu finden ist
const AB_ZONE := 2
const HOLZ := 2
const SICHT := 130.0
const MAX_SICHTBAR := 4
const ROT := Color(1.0, 0.42, 0.3)

var glut: StandardMaterial3D
var nah := {}                # Baum-Nummer -> Node3D
var tick := 0.0
var suche := {}              # Block -> Baum-Nummern (nur für den Tag suche_tag)
var suche_tag := -1
var gemeldet := -1


## 0..1: wie stark glüht es gerade
func kraft() -> float:
	return smoothstep(VON, VON + 0.03, main.day_time) * (1.0 - smoothstep(BIS - 0.03, BIS, main.day_time))


func ist(idx: int, tag: int) -> bool:
	return main.t_zone[idx] >= AB_ZONE and main.t_zone[idx] <= main.MAX_ZONE and posmod(hash(Vector2i(idx, tag)), EINER_VON) == 0


func glueht(idx: int) -> bool:
	return main.day_time > VON and main.day_time < BIS and ist(idx, main.draussen.klima.tage())


## Host: gefällt. true = es war ein glühender
func on_fell(s: int, idx: int) -> bool:
	if not glueht(idx):
		return false
	main._give(s, "morgenholz", HOLZ)
	main._send_team(0, "%s hat einen Morgenrot-Baum gefällt: %d Morgenrot-Holz!" % [main._pname(s), HOLZ])
	fk.ereignis(s, "morgenrot")
	fx.rpc(main.tree_pos(idx), main.tree_h(idx))
	return true


@rpc("authority", "call_local", "reliable")
func fx(p: Vector3, h: float) -> void:
	if headless:
		return
	for k in 3:
		main.chips(p + Vector3(0, h * (0.3 + 0.3 * k), 0), ROT, 16)
	main.play_sfx("klingel", p, 0.0, 0.8)


func _process(delta: float) -> void:
	if headless or natur.node == null or not main.in_game or main.local_player == null:
		return
	var k := kraft()
	if k <= 0.0:
		if not nah.is_empty():
			_leeren()
		return
	if glut == null:
		_material()
	glut.albedo_color = Color(ROT.r, ROT.g, ROT.b) * k * (0.62 + 0.14 * sin(Time.get_ticks_msec() * 0.0022))
	tick -= delta
	if tick > 0.0:
		return
	tick = 1.0
	_suchen(k)


func _material() -> void:
	glut = StandardMaterial3D.new()
	glut.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glut.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glut.cull_mode = BaseMaterial3D.CULL_BACK


func _leeren() -> void:
	for i in nah:
		nah[i].queue_free()
	nah.clear()


func _suchen(k: float) -> void:
	var tag: int = main.draussen.klima.tage()
	if tag != suche_tag:
		suche_tag = tag
		suche.clear()
		_leeren()
	var pp: Vector3 = main._flat(main.local_player.global_position)
	var ch: float = main.CHUNK
	var c := Vector2i(floori(pp.x / ch), floori(pp.z / ch))
	var funde := []
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var key := c + Vector2i(dx, dz)
			if not suche.has(key):
				var l := []
				for i in main.chunk_trees.get(key, PackedInt32Array()):
					if ist(i, tag):
						l.append(i)
				suche[key] = l
			for i in suche[key]:
				var d: float = pp.distance_to(main.tree_pos(i))
				if main.t_state[i] == 0 and d < SICHT:
					funde.append([d, i])
	funde.sort_custom(func(a, b): return a[0] < b[0])
	var da := {}
	for f in funde.slice(0, MAX_SICHTBAR):
		da[f[1]] = true
		if not nah.has(f[1]):
			_bauen(f[1])
	for i in nah.keys():
		if not da.has(i):
			nah[i].queue_free()
			nah.erase(i)
		else:
			(nah[i].get_meta("licht") as OmniLight3D).light_energy = 2.2 * k
	if not da.is_empty() and gemeldet != tag and funde[0][0] < 70.0 and main.t_zone[funde[0][1]] <= main.unlocked_zone:
		gemeldet = tag
		main.notify_local("Dort drüben glüht ein Baum im Morgenrot! Fäll ihn, bevor die Sonne hoch steht.")


## Glüh-Hülle um einen Baum: dieselben Formen wie der Baum, eine Spur größer
func _bauen(i: int) -> void:
	var key: Vector2i = main._chunk_of(i)
	if not main.chunk_vis.has(key):
		return
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = main.tree_pos(i)
	for m in 3:
		var x: Transform3D = (main.chunk_vis[key][m] as MultiMesh).get_instance_transform(main.t_slot[i])
		if x.basis.get_scale().x < 0.01:
			continue  # diese Kronen-Form hat der Baum nicht
		var mi := MeshInstance3D.new()
		mi.mesh = [main.trunk_mesh, main.ball_mesh, main.cone_mesh][m]
		mi.material_override = glut
		mi.set_meta("eigen", true)  # Update 129: nicht mit Zwillingen teilen (das Material pulsiert)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		mi.global_transform = Transform3D(x.basis * Basis.from_scale(Vector3(1.05, 1.02, 1.05)), x.origin)
	var h: float = main.tree_h(i)
	var li := OmniLight3D.new()
	li.light_color = ROT
	li.omni_range = 11.0 + h * 0.3
	li.light_energy = 0.0
	li.position = Vector3(0, minf(4.0, h * 0.5), 0) + main._flat(main.local_player.global_position - n.global_position).normalized() * (main.tree_r(i) + 1.0)
	n.add_child(li)
	var e: CPUParticles3D = main._fire_emitter(Color(1.0, 0.7, 0.45), 18, 3.2, 0.09, 0.35, 40.0)
	e.emission_sphere_radius = main.tree_r(i) + 1.6
	e.position.y = 1.2
	n.add_child(e)
	n.set_meta("licht", li)
	nah[i] = n


func selbsttest() -> Array:
	var f := []
	var n := 0
	var je := {}
	for i in main.t_pos.size():
		if ist(i, 3):
			n += 1
			je[main.t_zone[i]] = int(je.get(main.t_zone[i], 0)) + 1
	print("MORGENROT %d von %d Bäumen an Tag 3, in %d Zonen" % [n, main.t_pos.size(), je.size()])
	if n < 5 or n * 300 > main.t_pos.size():
		f.append("morgenrot anzahl %d" % n)
	var t0: float = main.day_time
	var idx := -1
	for i in main.t_pos.size():
		if ist(i, main.draussen.klima.tage()):
			idx = i
			break
	if idx >= 0:
		var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
		main.inv[1] = {}
		main.day_time = 0.5
		var mittag := on_fell(1, idx)
		main.day_time = 0.25
		var frueh := on_fell(1, idx)
		if mittag or not frueh or main.hat(1, "morgenholz") != HOLZ:
			f.append("morgenrot fällen")
		main.inv[1] = inv_alt
	main.day_time = t0
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["morgenrot", func():
		ma.unlocked_zone = 25
		ma.day_time = 0.24
		var best := -1
		var tag: int = ma.draussen.klima.tage()
		for i in ma.t_pos.size():  # einer mit freiem Blick, also an einem Pfad
			if ist(i, tag) and ma.t_zone[i] <= 9 and (best < 0 or ma._on_trail(ma.tree_pos(i), 9.0)):
				best = i
		var p: Vector3 = ma.tree_pos(best)
		var v: Vector3 = p + Vector3(9, 0, 9)
		for k in 16:
			var q := p + Vector3(cos(k * 0.39), 0, sin(k * 0.39)) * 13.0
			if not ma._tree_near(q, 2.5) and not ma._tree_near(q.lerp(p, 0.4), 1.5):
				v = q
		ma._pose(v + Vector3(0, 0.3, 0), p, 0.42)
		ma.build_all_near(v)
		await get_tree().create_timer(3.0).timeout])
	ma.shot_posen.append(["morgenrot_weg", func(): ma.day_time = 0.45])
