extends Node
## TEMPORÄR: Erreichbarkeit im Wald (--waldpruef=seeds,runden)
var main: Node
const ZELL := 0.5
var form_ := CapsuleShape3D.new()
var raum: PhysicsDirectSpaceState3D
var aus: Array[RID] = []
var bau_ := Callable()

func _ready() -> void:
	form_.radius = 0.36
	form_.height = 1.7
	lauf()

func warte(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func boden(x: float, z: float, y: float, hoch: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + hoch, z), Vector3(x, y - 30.0, z), 0xffffffff, aus)
	var h := raum.intersect_ray(q)
	return h.position.y if not h.is_empty() else -99.0

func passt(x: float, y: float, z: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = form_
	q.exclude = aus
	q.collision_mask = main.local_player.collision_mask
	for d in [0.12, 0.35, 0.6]:
		q.transform = Transform3D(Basis(), Vector3(x, y + d + 0.85, z))
		if raum.intersect_shape(q, 1).is_empty():
			return true
	return false

## gibt {erreicht: {Vector3i: Vector3}, falle: [Vector3]}
func flut(m: Vector3, weit: float, von: Array) -> Dictionary:
	var vor := {}
	var kanten := {}
	var offen := []
	for s in von:
		var y := boden(s.x, s.z, 1.0, 1.0)
		if y > -90.0 and passt(s.x, y, s.z):
			var k := Vector3i(roundi((s.x - m.x) / ZELL), roundi(y), roundi((s.z - m.z) / ZELL))
			if not vor.has(k):
				vor[k] = Vector3(m.x + k.x * ZELL, y, m.z + k.z * ZELL)
				offen.append(k)
	var saat := offen.duplicate()
	var loch := []
	while not offen.is_empty():
		var k: Vector3i = offen.pop_back()
		var p: Vector3 = vor[k]
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var x: float = m.x + (k.x + d.x) * ZELL
			var z: float = m.z + (k.z + d.y) * ZELL
			if Vector2(x - m.x, z - m.z).length() > weit:
				continue
			var y := boden(x, z, p.y, 1.0)
			if y < -90.0:
				loch.append(Vector3(x, p.y, z))
				continue
			if y - p.y > 0.9 or not passt(x, y, z):
				continue
			var k2 := Vector3i(k.x + d.x, roundi(y), k.z + d.y)
			if not vor.has(k2):
				vor[k2] = Vector3(x, y, z)
				offen.append(k2)
			kanten.get_or_add(k2, []).append(k)
	var zur := {}
	offen = saat.duplicate()
	for k in saat:
		zur[k] = 1
	while not offen.is_empty():
		var k = offen.pop_back()
		for v in kanten.get(k, []):
			if not zur.has(v):
				zur[v] = 1
				offen.append(v)
	var falle := []
	for k in vor:
		if not zur.has(k):
			falle.append(vor[k])
			for v in kanten.get(k, []):
				if zur.has(v):
					var o: float = maxf(vor[k].y, vor[v].y) + 1.0
					var strahl := PhysicsRayQueryParameters3D.create(Vector3(vor[v].x, o, vor[v].z), Vector3(vor[k].x, o, vor[k].z))
					var runter := PhysicsRayQueryParameters3D.create(Vector3(vor[k].x, o, vor[k].z), vor[k] + Vector3(0, 0.2, 0))
					print("WP kante ", vor[v] - m, " nach ", vor[k] - m, " wand ", not raum.intersect_ray(strahl).is_empty(), " drunter ", not raum.intersect_ray(runter).is_empty())
	# echter Körper: kommt er mit Laufen und Springen aus jeder Falle heraus?
	var k3 := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.4
	kap.height = 1.8
	cs.shape = kap
	cs.position.y = 0.9
	k3.add_child(cs)
	k3.collision_mask = main.local_player.collision_mask
	k3.collision_layer = 0
	k3.floor_max_angle = main.local_player.floor_max_angle
	k3.floor_snap_length = main.local_player.floor_snap_length
	main.add_child(k3)
	var fest_ := 0
	var probe := 0
	for i in range(0, falle.size(), maxi(1, falle.size() / 40)):
		var f0: Vector3 = falle[i]
		var weit_ := 0.0
		for r8 in 8:
			k3.global_position = f0 + Vector3(0, 0.1, 0)
			k3.velocity = Vector3.ZERO
			for t in 90:
				await get_tree().physics_frame
				var dl := 1.0 / Engine.physics_ticks_per_second
				var rr := Vector3(sin(r8 * TAU / 8), 0, cos(r8 * TAU / 8)) * 6.0
				k3.velocity = Vector3(rr.x, k3.velocity.y - 20.0 * dl, rr.z)
				if k3.is_on_floor():
					k3.velocity.y = 6.2
				k3.move_and_slide()
			weit_ = maxf(weit_, Vector2(k3.global_position.x - f0.x, k3.global_position.z - f0.z).length())
			if weit_ > 3.0:
				break
		probe += 1
		if weit_ <= 3.0:
			fest_ += 1
			print("WP sitzt fest ", (f0 - m).snapped(Vector3.ONE * 0.1), " kommt nur %.1f m" % weit_)
	k3.queue_free()
	if probe:
		print("WP koerper geprueft ", probe, " fest ", fest_)
	return {"da": vor.values(), "falle": falle, "loch": loch}

func hin(p: Vector3) -> void:
	main.local_player.global_position = p + Vector3(0, 0.1, 0)
	main.local_player.velocity = Vector3.ZERO

## r = Radius des Platzes, von = sichere Punkte
func platz(name_: String, p: Vector3, r: float, von: Array, ziel := true) -> void:
	hin(von[0])
	main.build_all_near(p)
	if bau_.is_valid():
		bau_.call()
	await get_tree().create_timer(2.2).timeout
	main.body_acc = 0.0
	hin(von[0])
	await warte(3)
	raum = main.local_player.get_world_3d().direct_space_state
	aus = [main.local_player.get_rid()]
	for i in main.tree_bodies:
		aus.append(main.tree_bodies[i].get_rid())
	var e := await flut(p, r + 12.0, von)
	var nah := 1e9
	var keys := {}
	var probe: Array = e.da.filter(func(q): return main._flat(q).distance_to(main._flat(p)) < maxf(r, 3.0) + 1.5)
	for q in e.da:
		nah = minf(nah, main._flat(q).distance_to(main._flat(p)))
	if ziel:
		probe.shuffle()
		var lp = main.local_player
		lp.first_person = true
		for q in probe.slice(0, 90):
			for wohin in [p, q + (q - p)]:
				var v: Vector3 = wohin - q
				lp.global_position = q
				lp.yaw = atan2(-v.x, -v.z)
				lp.pitch = -0.15
				lp.pivot.rotation = Vector3(lp.pitch, lp.yaw, 0)
				lp.pivot.position.y = 1.65
				main.interact.ziel = []
				for kk in main.interact._kandidaten(q):
					keys[str(kk.key).left(60)] = int(keys.get(str(kk.key).left(60), 0)) + 1
		hin(von[0])
	var f: Array = e.falle
	print("WP ", name_, " ", p.snapped(Vector3.ONE * 0.1), " zellen=", e.da.size(), " innen=", probe.size(), " nah=%.1f" % nah, " falle=", f.size(), " ", f.slice(0, 2).map(func(x): return (x - p).snapped(Vector3.ONE * 0.1)), " loch=", e.loch.size(), " ziele=", keys)

func ring(p: Vector3, r: float) -> Array:
	var o := []
	for i in 16:
		o.append(p + Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)) * r)
	return o

func lauf() -> void:
	await get_tree().create_timer(18.0).timeout
	var teile := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--waldpruef="):
			teile = a.substr(12).split(",")
	main.unlocked_zone = 25
	get_viewport().disable_3d = true
	main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}
	main.draussen.set_process(true)
	var dr: Node = main.draussen
	await warte(60)
	print("WP START ", teile, " season ", main.season)
	if "kand" in teile:
		var alt: Vector3 = main.waechter.waechter_pos(5)
		var tab: Array = (main.draussen.spaet._meiden(4) + main.draussen.spaet._meiden(5) + main.draussen.ecken.kreise() + main.draussen.wald.kreise()).filter(func(m): return main._flat(m[0]).distance_to(main._flat(alt)) > 0.1)
		tab.append([main.funktionen.zonenleute.ort(4).p, 3.0])
		for dx in range(-40, 41, 5):
			for dz in [0, 6]:
				var kp: Vector3 = alt + Vector3(10 + dx, 0, dz)
				var lf := 1e9
				var lw := []
				for m in tab:
					var fr: float = main._flat(m[0]).distance_to(main._flat(kp)) - float(m[1])
					if fr < lf:
						lf = fr
						lw = [m[0] - kp, m[1]]
				print("WP kand ", dx, " ", dz, " luft %.1f " % lf, lw, " weg2 ", main._on_trail(kp, 4.0), " weg6 ", main._on_trail(kp, 8.0), " zone ", main.zone_at(kp), " frei_halten ", main.draussen.frei_halten(kp))
	if "geo" in teile:
		for z in range(3, 26):
			var w: Vector3 = main.waechter.waechter_pos(z)
			var weit := 1e9
			var wer := Vector3.ZERO
			for zz in [z - 1, z]:
				for tp in main._truck_spots(zz):
					if main._flat(tp).distance_to(main._flat(w)) < weit:
						weit = main._flat(tp).distance_to(main._flat(w))
						wer = tp - w
			print("WP waechter vor ", z, " laster %.1f m " % weit, wer)
		for uz in [3, 6, 11, 18, 25]:
			main.unlocked_zone = uz
			for luft in [4.0, 10.2]:
				var schlecht := [0, 0]
				var warum := {}
				var t0 := Time.get_ticks_msec()
				for art in 2:
					for i in 400:
						var q: Vector3
						if art == 0:
							var z0 := randi_range(maxi(1, uz - 2), uz)
							q = main.zonen.weg_vom_ort(main._polar(z0, randf() * TAU, randf_range(0.25, 0.75)), luft)
						else:
							q = main._besonderer_platz(maxi(1, uz - 2), luft)
						var zz: int = main.zone_at(q)
						var g := ""
						if zz > uz:
							g = "hinter der Hecke"
						for tp in main._truck_spots(maxi(2, zz)):
							if main._flat(tp).distance_to(q) < luft + 1.0:
								g = "Laster"
						for tp in main.TEMPLES:
							if main._flat(tp).distance_to(q) < luft + 6.0:
								g = "Tempel"
						if main._flat(main.draussen.posten.spot(zz).pos).distance_to(q) < luft + 6.0:
							g = "Posten"
						if main.zonen.weg_vom_ort(q, 1.0).distance_to(q) > 0.01:
							g = "Ort"
						if q.distance_to(main.funktionen.zonenleute.ort(zz).p) < luft:
							g = "Leute"
						if g != "":
							schlecht[art] += 1
							if art == 0:
								warum[g] = int(warum.get(g, 0)) + 1
							else:
								warum["NEU " + g] = int(warum.get("NEU " + g, 0)) + 1
				print("WP besondere zone ", uz, " luft ", luft, " vorher ", schlecht[0], " von 400, jetzt ", schlecht[1], " ", warum, " ms ", Time.get_ticks_msec() - t0)
		main.unlocked_zone = 25
	if "fest" in teile:
		for z in range(1, 26):
			var o: Dictionary = main.funktionen.zonenleute.ort(z)
			await platz("leute%d" % z, o.p, 1.5, ring(o.p, 9.0))
			for d in o.d.size():
				await platz("leuteding%d_%d" % [z, d], o.d[d], 1.0, ring(o.d[d], 9.0), false)
			await platz("fahne%d" % z, o.z, 1.0, ring(o.z, 9.0), false)
			if z > 2:
				var w: Vector3 = main.waechter.waechter_pos(z)
				await platz("waechter%d" % z, w, 4.0, ring(w, 15.0), false)
			if z > 1:
				for tp in main._truck_spots(z):
					await platz("laster%d" % z, main._flat(tp), 3.5, ring(main._flat(tp), 9.0))
				await platz("lichtung%d" % z, main._flat(main.lichtung_pos(z)), 5.0, ring(main._flat(main.lichtung_pos(z)), 13.0))
	if "spaet" in teile:
		for z in ([25] if "kurz" in teile else dr.spaet.DINGE):
			var o: Dictionary = dr.spaet.ort(z)
			bau_ = func(): if dr.spaet.dinge[z].node == null: dr.spaet.errichten(z)
			await platz("spaet%d_%s" % [z, dr.spaet.DINGE[z][1]], o.p, dr.spaet.DINGE[z][2], [o.weg])
		bau_ = Callable()
		var wo: Dictionary = dr.spaet.wald_orte()
		for k in ([] if "kurz" in teile else wo):
			await platz("wunsch_%s" % k, wo[k].p, float(dr.spaet.WALDWUNSCH[k][1]), [wo[k].weg])
		for i in ([6, 12] if "kurz" in teile else range(dr.verborgen.ORTE.size())):
			var o: Dictionary = dr.verborgen.ort(i)
			bau_ = func(): if dr.verborgen.dinge[i].node == null: dr.verborgen.errichten(i)
			await platz("verb%d_%s" % [i, dr.verborgen.ORTE[i][4]], o.p, dr.verborgen.ORTE[i][3], [o.get("weg", o.p)])
	bau_ = Callable()
	if "module" in teile:
		for m in main.funktionen.module:
			if m.get("wild") and m.get("node") and m.node is Node3D and m.wild is int and m.wild > 0:
				if m.has_method("ort_da"):
					m.ort_da()
				await platz("wild_%s_z%d" % [m.node.name, m.wild], m.node.global_position, float(m.get("radius") if m.get("radius") else 3.0), ring(m.node.global_position, float(m.get("radius") if m.get("radius") else 3.0) + 7.0))
	for t in teile:
		if not str(t).begins_with("ecken"):
			continue
		var sr := str(t).substr(5).split(":")   # ecken1:3 = Saat 1, Runde 3
		await get_tree().create_timer(1.0).timeout
		main.season = int(sr[1])
		dr.ecken.daten()["s"] = int(sr[0]) * 7919
		dr.ecken.daten().erase("n")
		await get_tree().create_timer(3.0).timeout
		for i in dr.ecken.dinge.size():
			var o: Dictionary = dr.ecken.ort(i)
			bau_ = func(): if dr.ecken.dinge[i].node == null: dr.ecken.errichten(i)
			await platz("ecke%d_z%d_%s_s%s" % [i, o.z, dr.ecken.dinge[i].art, str(t)], o.p, 7.6, [o.weg])
	print("WP ENDE")
	get_tree().quit()
