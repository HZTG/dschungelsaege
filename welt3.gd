extends Node
## Update 91 "Kleine Welt-Sachen" (Funktions-Check, Adrian 16:07: kleine Sachen zuerst):
## - Wetterfahne am Lagerplatz zeigt den Wind, dreht bei Boeen wild
## - Windboeen: alle 1-2 Minuten fegt Wind durch, Laub fliegt, Kronen schwanken, man wird leicht geschoben
## - Laubhaufen im Wald: durchlaufen = Blaetter spritzen, manchmal liegt etwas darin
## - Schlammloecher: man wird langsamer, es platscht (nie gefaehrlich)
## - Baumkisten: man sieht die Kiste in der Krone haengen, beim Faellen faellt sie runter
## - Wurzelstoecke sprengen: [E] am Stumpf, Pulverfass, Bumm, Wurzelholz-Geld, dort waechst ein neuer Baum
## Welt-Positionen entstehen aus Hashes (wie leben.gd Pilze): alle Spieler sehen dasselbe ohne Speichern.

var main: Node
var headless := false
const GLB := "res://models/welt3.glb"  # art/welt3.py
const LAUB_CELL := 22.0
const MATSCH_CELL := 46.0
const KISTE_MOD := 211  # Adrian 18:18: Truhen im Baum seltener (war 67)
const SPRENG_SEK := 2.6
const NACHWUCHS := 45.0

var fahne: Node3D
var pfeil: MeshInstance3D
var wind_dir := 0.0
var boe := 0.0          # 0..1, wird in main zum Kronen-Wind addiert
var boe_dir := Vector3.RIGHT
var boe_next := 70.0
var boe_fx: CPUParticles3D
var laub := {}          # Vector2i -> {n, p, t (Wieder-Aufhaeufen), v}
var matsch := {}        # Vector2i -> Node3D
var kisten := {}        # Baum-Index -> Node3D
var acc := 0.0
var t0 := 0.0
var im_matsch := false
var platsch_acc := 0.0
var laub_cd := {}       # Host: Haufen -> Zeit der letzten Fundsache
var spreng := {}        # Host: Baum-Index -> true (laeuft gerade)


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func bauen() -> void:
	if headless:
		return
	fahne = Node3D.new()
	fahne.position = main.FIRE_POS + Vector3(-5.0, 0, 16.5)
	main.add_child(fahne)
	var pf := MeshInstance3D.new()  # hoher Holzpfahl, oben Mast mit Pfeil
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.13
	cm.height = 4.6
	pf.mesh = cm
	pf.material_override = main._mat(Color(0.45, 0.3, 0.16))
	pf.position.y = 2.3
	fahne.add_child(pf)
	var mast := MeshInstance3D.new()
	mast.mesh = main.glb_mesh(GLB, "FahneMast")
	mast.position.y = 4.55
	mast.scale = Vector3.ONE * 1.6
	fahne.add_child(mast)
	pfeil = MeshInstance3D.new()
	pfeil.mesh = main.glb_mesh(GLB, "FahnePfeil")
	pfeil.position.y = 4.55 + 1.5 * 1.6
	pfeil.scale = Vector3.ONE * 1.6
	fahne.add_child(pfeil)
	boe_fx = CPUParticles3D.new()
	boe_fx.emitting = false
	boe_fx.amount = 70
	boe_fx.lifetime = 2.2
	boe_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	boe_fx.emission_box_extents = Vector3(14, 3, 14)
	boe_fx.gravity = Vector3(0, -0.4, 0)
	boe_fx.initial_velocity_min = 7.0
	boe_fx.initial_velocity_max = 11.0
	boe_fx.angular_velocity_min = -400.0
	boe_fx.angular_velocity_max = 400.0
	boe_fx.scale_amount_min = 0.6
	boe_fx.scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.16, 0.1)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.85, 0.55, 0.2)
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.vertex_color_use_as_albedo = true
	qm.material = lm
	boe_fx.mesh = qm
	var gr := Gradient.new()
	gr.set_color(0, Color(0.95, 0.6, 0.2))
	gr.set_color(1, Color(0.55, 0.75, 0.25))
	boe_fx.color_initial_ramp = gr
	main.add_child(boe_fx)


func klaenge(rate: int) -> void:
	# Wusch: gefiltertes Rauschen, das an- und abschwillt
	var n := int(rate * 2.4)
	var b := PackedFloat32Array()
	b.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.06)
		b[i] = lp * sin(t * PI) * 0.9
	main.sfx["wusch"] = main._wav(b, rate)
	# Raschel: kurze Knister-Haeufchen
	n = int(rate * 0.5)
	b = PackedFloat32Array()
	b.resize(n)
	for i in n:
		var t := float(i) / n
		b[i] = (randf_range(-1.0, 1.0) if randf() < 0.35 else 0.0) * (1.0 - t) * 0.6
	main.sfx["raschel"] = main._wav(b, rate)
	# Platsch: tiefer Blubb
	n = int(rate * 0.35)
	b = PackedFloat32Array()
	b.resize(n)
	for i in n:
		var t := float(i) / n
		b[i] = sin(TAU * (160.0 - 90.0 * t) * float(i) / rate) * exp(-t * 7.0) * 0.8 + randf_range(-0.15, 0.15) * (1.0 - t)
	main.sfx["platsch"] = main._wav(b, rate)
	# Bumm: Sprengung, dumpf und rund
	n = int(rate * 0.9)
	b = PackedFloat32Array()
	b.resize(n)
	lp = 0.0
	for i in n:
		var t := float(i) / n
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.18)
		b[i] = (lp * 1.4 + sin(TAU * (70.0 - 40.0 * t) * float(i) / rate) * 0.6) * exp(-t * 4.5)
	main.sfx["bumm"] = main._wav(b, rate)


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game:
		return
	t0 += delta
	_wind(delta)
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var pp: Vector3 = lp.global_position
	acc += delta
	if acc > 0.7:
		acc = 0.0
		_stream(pp)
	_laub_tick(pp, delta)
	_matsch_tick(pp, delta)


# ---------------------------------------------------------------- Wind, Boeen, Wetterfahne

func _wind(delta: float) -> void:
	wind_dir += sin(t0 * 0.05) * delta * 0.08  # dreht ganz langsam
	boe_next -= delta
	if boe_next <= 0.0 and boe <= 0.0:
		boe_next = randf_range(60.0, 140.0)
		if multiplayer.is_server():  # Update 115: der Host macht die Böe für alle (sie hat jetzt Folgen)
			boe_start.rpc(wind_dir)
	if boe > 0.0:
		boe = maxf(0.0, boe - delta / 4.5)
		var lp2 = main.local_player
		if lp2 and is_instance_valid(lp2):
			if boe_fx:
				boe_fx.global_position = lp2.global_position + Vector3(0, 2.5, 0) - boe_dir * 10.0
				boe_fx.direction = boe_dir
				boe_fx.spread = 12.0
				boe_fx.emitting = boe > 0.2
			if boe > 0.3 and lp2.is_on_floor():
				lp2.push += boe_dir * delta * 6.0 * boe  # sanftes Schieben, nie gefaehrlich
	elif boe_fx:
		boe_fx.emitting = false
	if pfeil:
		var ziel := -wind_dir + (sin(t0 * 7.0) * 0.6 * boe)
		pfeil.rotation.y = lerp_angle(pfeil.rotation.y, ziel, minf(1.0, delta * (2.0 + 6.0 * boe)))
		pfeil.rotation.z = sin(t0 * 3.0) * 0.03 * (1.0 + boe * 3.0)


@rpc("authority", "call_local", "reliable")
func boe_start(dir: float) -> void:
	wind_dir = dir
	boe = 1.0
	boe_next = randf_range(60.0, 140.0)
	boe_dir = Vector3(cos(wind_dir), 0, sin(wind_dir))
	if headless:
		return
	var lp = main.local_player
	if lp and is_instance_valid(lp) and main.zone_at(lp.global_position) > 0:
		main.play_sfx("wusch", null, -6.0, randf_range(0.85, 1.1))
	if main.welt6:
		main.welt6.spiel.boe_los()


## Zusatz-Wind fuer die Kronen (main liest das)
func boe_wind() -> float:
	return boe * 1.4


# ---------------------------------------------------------------- Streamen

func _wald(p: Vector3) -> bool:
<<<<<<< HEAD
	return main.zone_at(p) > 0 and not (main.draussen and main.draussen.spaet.frei_halten(p, 2.5)) and not main._meadow(p) and not main._on_trail(p, 3.0) and main._flat(p).distance_to(main._flat(main.FIRE_POS)) > 40.0
=======
	return main.zone_at(p) > 0 and not main.im_meer(p) and p.x < main.CAVE_X - 200.0 and not main._meadow(p) and not main._on_trail(p, 3.0) and main._flat(p).distance_to(main._flat(main.FIRE_POS)) > 40.0
>>>>>>> ue-fein


func _laub_at(key: Vector2i) -> Vector3:
	var h := hash(key * 13 + Vector2i(7, 91))
	if h % 3 != 0:
		return Vector3.INF
	var p := Vector3((key.x + 0.15 + 0.7 * float(h % 83) / 83.0) * LAUB_CELL, 0, (key.y + 0.15 + 0.7 * float(h % 71) / 71.0) * LAUB_CELL)
	return p if _wald(p) else Vector3.INF


func _matsch_at(key: Vector2i) -> Vector3:
	var h := hash(key * 5 + Vector2i(33, 17))
	if h % 4 != 0:
		return Vector3.INF
	var p := Vector3((key.x + 0.2 + 0.6 * float(h % 61) / 61.0) * MATSCH_CELL, 0, (key.y + 0.2 + 0.6 * float(h % 53) / 53.0) * MATSCH_CELL)
<<<<<<< HEAD
	if main.zone_at(p) < 2 or main._flat(p).distance_to(main._flat(main.FIRE_POS)) < 50.0 or (main.draussen and main.draussen.spaet.frei_halten(p, 2.8)):
=======
	if main.zone_at(p) < 2 or main.im_meer(p) or p.x > main.CAVE_X - 200.0 or main._flat(p).distance_to(main._flat(main.FIRE_POS)) < 50.0:
>>>>>>> ue-fein
		return Vector3.INF
	return p


func _stream(pp: Vector3) -> void:
	var want := {}
	var k0 := Vector2i(floori(pp.x / LAUB_CELL), floori(pp.z / LAUB_CELL))
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			want[k0 + Vector2i(dx, dz)] = true
	for k in laub.keys():
		if not want.has(k):
			laub[k].n.queue_free()
			laub.erase(k)
	for k in want:
		if laub.has(k):
			continue
		var p := _laub_at(k)
		if p == Vector3.INF:
			continue
		var v: int = abs(hash(k)) % 3
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, "Laub%d" % v)
		mi.position = p
		mi.rotation.y = float(abs(hash(k)) % 628) / 100.0
		main.add_child(mi)
		laub[k] = {"n": mi, "p": p, "t": 0.0, "v": v, "r": 0.7 + 0.3 * v}
	# Schlamm
	want = {}
	k0 = Vector2i(floori(pp.x / MATSCH_CELL), floori(pp.z / MATSCH_CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			want[k0 + Vector2i(dx, dz)] = true
	for k in matsch.keys():
		if not want.has(k):
			matsch[k].queue_free()
			matsch.erase(k)
	for k in want:
		if matsch.has(k):
			continue
		var p := _matsch_at(k)
		if p == Vector3.INF:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, "Schlamm")
		mi.position = p + Vector3(0, 0.02, 0)
		mi.scale = Vector3(1.4, 1, 1.4)
		mi.rotation.y = float(abs(hash(k)) % 628) / 100.0
		main.add_child(mi)
		matsch[k] = mi
	_kisten_stream(pp)


## Baumkisten: jeder KISTE_MOD-te Baum ab Zone 1 traegt eine Kiste (Host laesst sie beim Faellen fallen)
func kiste_baum(i: int) -> bool:
	return i % KISTE_MOD == 11 and int(main.t_zone[i]) > 0 and int(main.t_zone[i]) <= main.MAX_ZONE


func _kisten_stream(pp: Vector3) -> void:
	var ck := Vector2i(floori(pp.x / main.CHUNK), floori(pp.z / main.CHUNK))
	var da := {}
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var ids: PackedInt32Array = main.chunk_trees.get(ck + Vector2i(dx, dz), PackedInt32Array())
			for i in ids:
				if kiste_baum(i) and main.t_state[i] == 0:
					da[i] = true
	for i in kisten.keys():
		if not da.has(i):
			kisten[i].queue_free()
			kisten.erase(i)
	for i in da:
		if kisten.has(i):
			continue
		var n := MeshInstance3D.new()
		n.mesh = main.glb_mesh(GLB, "Baumkiste")
		var a := float(i % 360) * 0.0174
		n.position = kiste_pos(i)
		n.rotation.y = -a
		n.scale = Vector3.ONE * 1.8
		if main.welt6:  # Update 115: Seltenheit (Farbe) und Schloss sieht man schon in der Krone
			main.welt6.kisten.schmuecken(n, i)
		main.add_child(n)
		kisten[i] = n


## Wo die Kiste in der Krone hängt (Update 115: auch der Landeplatz am Boden)
func kiste_pos(i: int) -> Vector3:
	var r: float = main.tree_r(i)
	var a := float(i % 360) * 0.0174
	return main.tree_pos(i) + Vector3(cos(a) * (r + 0.35), main.tree_h(i) * 0.62, sin(a) * (r + 0.35))


## Wird bei jedem Client aufgerufen, wenn ein Baum faellt (main.fell_fx-Pfad): Kiste faellt runter
func baum_faellt(i: int) -> void:
	if not kisten.has(i):
		return
	var n: Node3D = kisten[i]
	kisten.erase(i)
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", 0.0 if main.welt6 else 0.9, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		main.chips(n.global_position, Color(0.76, 0.54, 0.32), 16)
		main.play_sfx("pop", n.global_position, 0.0, 0.7))
	if not main.welt6:
		tw.tween_property(n, "scale", Vector3(1.3, 0.2, 1.3), 0.12)
	tw.tween_callback(n.queue_free)  # Update 115: welt6.kisten legt die echte Kiste an dieselbe Stelle


# ---------------------------------------------------------------- Laub und Schlamm beim Spieler

func _laub_tick(pp: Vector3, delta: float) -> void:
	for k in laub:
		var l: Dictionary = laub[k]
		var mi: MeshInstance3D = l.n
		if l.t > 0.0:  # wieder anhaeufen
			l.t -= delta
			var s: float = clampf(1.0 - l.t / 20.0, 0.25, 1.0)
			mi.scale = Vector3(1.0, s, 1.0)
			continue
		if main._flat(pp).distance_to(main._flat(l.p)) < l.r:
			if main.welt6 and not main.local_player.is_on_floor():
				continue  # Update 115: im Sprung erst bei der Landung (dann fliegen die Blätter richtig)
			l.t = 20.0
			mi.scale = Vector3(1.0, 0.25, 1.0)
			for c in [Color(0.9, 0.5, 0.15), Color(0.8, 0.3, 0.12), Color(0.95, 0.75, 0.2)]:
				main.chips(l.p + Vector3(0, 0.5, 0), c, 10)
			main.play_sfx("raschel", l.p, -2.0, randf_range(0.9, 1.2))
			if main.welt6:
				main.welt6.spiel.laub_rein(l.p)
			req_laub.rpc_id(1, k)


@rpc("any_peer", "call_local", "reliable")
func req_laub(k: Vector2i) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p := _laub_at(k)
	if p == Vector3.INF or float(Time.get_ticks_msec()) / 1000.0 - float(laub_cd.get(k, -999.0)) < 300.0:
		return
	var pl = main._player(s)
	if pl == null or main._flat(pl.global_position).distance_to(main._flat(p)) > 4.0:
		return
	laub_cd[k] = float(Time.get_ticks_msec()) / 1000.0
	if abs(hash(k + Vector2i(int(laub_cd[k]) / 300, 0))) % 4 != 0:  # jeder vierte Haufen hat was drin
		return
	var r := randf()
	if main.welt6 and randf() < 0.12:  # Update 115: Schlüssel für verschlossene Baumkisten
		main.welt6.kisten.schluessel_geben(s, 1, p)
		return
	if r < 0.45:
		var geld: float = main.zone_value(main.zone_at(p)) * 4.0
		main.money += geld
		main._tell(s, "Im Laub lag ein verlorener Geldbeutel: +%s!" % main.fmt(geld))
	elif r < 0.8:
		main._give(s, "kokos", 1)
		main._tell(s, "Im Laub lag eine Kokosnuss!")
	elif r < 0.97:
		main._give(s, "melone", 1)
		main._tell(s, "Im Laub lag eine Melone!")
	else:
		main._give(s, "gold", 1)
		main._tell(s, "Eine Goldene Frucht im Laubhaufen!")
	main._send_team(0, "")


func _matsch_tick(pp: Vector3, delta: float) -> void:
	var drin := false
	for k in matsch:
		if main._flat(pp).distance_to(main._flat(matsch[k].position)) < 2.1:
			drin = true
			break
	if drin and not im_matsch:
		main.play_sfx("platsch", pp, -2.0, randf_range(0.9, 1.1))
		if main.welt6:
			main.welt6.spiel.matsch_rein(pp)  # Update 115: mit Anlauf: Schlammrutschen
	im_matsch = drin
	if drin and main.welt6:
		main.welt6.spiel.matsch_drin(delta)
	if drin:
		platsch_acc += delta
		if platsch_acc > 0.35 and main.local_player.velocity.length() > 1.0:
			platsch_acc = 0.0
			main.chips(pp + Vector3(0, 0.15, 0), Color(0.35, 0.24, 0.13), 5)
			main.play_sfx("platsch", pp, -10.0, randf_range(1.1, 1.4))


## Schlamm bremst (player.gd fragt das ab)
func speed_mult() -> float:
	if main.welt6:
		return main.welt6.spiel.matsch_mult(im_matsch)  # Update 115: Rutschen ist schnell
	return 0.65 if im_matsch else 1.0


# ---------------------------------------------------------------- Wurzelstoecke sprengen

func target(pos: Vector3) -> Array:
	var best := -1
	var bd := 99.0
	for cx in range(floori((pos.x - 5.0) / main.CHUNK), floori((pos.x + 5.0) / main.CHUNK) + 1):  # nur Kacheln, die 5 m weit reichen
		for cz in range(floori((pos.z - 5.0) / main.CHUNK), floori((pos.z + 5.0) / main.CHUNK) + 1):
			var ids: PackedInt32Array = main.chunk_trees.get(Vector2i(cx, cz), PackedInt32Array())
			for i in ids:
				if main.t_state[i] != 1 or int(main.t_zone[i]) <= 0 or int(main.t_zone[i]) > main.MAX_ZONE:
					continue
				var d: float = main._flat(pos).distance_to(main.tree_pos(i)) - main.tree_r(i)
				if d < 1.4 and d < bd:
					bd = d
					best = i
	return [] if best < 0 else ["stumpf", best]


func prompt(_t: Array) -> String:
	return "[E] Wurzelstock sprengen (Wurzelholz + ein neuer Baum wächst)"


func use(t: Array) -> void:
	req_spreng.rpc_id(1, int(t[1]))


@rpc("any_peer", "call_local", "reliable")
func req_spreng(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= main.t_pos.size() or spreng.has(i) or main.t_state[i] != 1:
		return
	var s: int = main._sender()
	var pl = main._player(s)
	if pl == null or main._flat(pl.global_position).distance_to(main.tree_pos(i)) > main.tree_r(i) + 3.0:
		return
	spreng[i] = true
	spreng_fx.rpc(i)
	await get_tree().create_timer(SPRENG_SEK).timeout
	if not main.in_game:
		return
	main.t_state[i] = 2
	weg_fx.rpc(i)
	var geld: float = main.tree_value(i) * 1.5
	main.money += geld
	if randf() < 0.12:
		main._give(s, "bernstein", 1)
		main._tell(s, "Wurzelholz: +%s und ein Stück Bernstein in den Wurzeln!" % main.fmt(geld))
	else:
		main._tell(s, "Wurzelholz: +%s. Hier wächst bald ein neuer Baum." % main.fmt(geld))
	main._send_team(0, "")
	await get_tree().create_timer(NACHWUCHS).timeout
	spreng.erase(i)
	if main.in_game and main.t_state[i] == 2:
		main.t_state[i] = 0
		main.t_hp[i] = main.tree_max_hp(i)
		main.regrow.rpc(i)


@rpc("authority", "call_local", "reliable")
func spreng_fx(i: int) -> void:
	if headless:
		return
	var p: Vector3 = main.tree_pos(i)
	var fass := MeshInstance3D.new()
	fass.mesh = main.glb_mesh(GLB, "Pulverfass")
	fass.position = p + Vector3(main.tree_r(i) * 0.4, 0, main.tree_r(i) * 0.4)
	fass.scale = Vector3.ONE * 1.5
	main.add_child(fass)
	var funke := CPUParticles3D.new()
	funke.amount = 24
	funke.lifetime = 0.4
	funke.initial_velocity_min = 1.0
	funke.initial_velocity_max = 2.5
	funke.gravity = Vector3(0, -3, 0)
	funke.scale_amount_min = 0.05
	funke.scale_amount_max = 0.1
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1, 0.8, 0.3)
	fm.emission_enabled = true
	fm.emission = Color(1, 0.6, 0.1)
	fm.emission_energy_multiplier = 3.0
	sm.material = fm
	funke.mesh = sm
	funke.position = Vector3(0.05, 0.62, 0)
	fass.add_child(funke)
	main.play_sfx("ratter", fass.position, -6.0, 1.4)
	var tw := fass.create_tween()
	tw.tween_property(funke, "position:y", 0.38, SPRENG_SEK)
	tw.tween_callback(fass.queue_free)


@rpc("authority", "call_local", "reliable")
func weg_fx(i: int) -> void:
	main.t_state[i] = 2
	if headless:
		return
	main._set_tree_visual(i)
	var p: Vector3 = main.tree_pos(i)
	main.play_sfx("bumm", p, 2.0, randf_range(0.9, 1.05))
	for c in [Color(0.55, 0.4, 0.25), Color(0.45, 0.32, 0.2), Color(0.8, 0.75, 0.65), Color(1, 0.85, 0.3)]:
		main.chips(p + Vector3(0, 0.6, 0), c, 18)
	var lp = main.local_player
	if lp and is_instance_valid(lp) and main._flat(lp.global_position).distance_to(p) < 14.0 and lp.has_method("shake"):
		lp.shake(0.25)
