extends "res://spaet_ding.gd"
## Update 149, Zone 17: der Flüster-Baum. Grau und stumm. Dreimal anklopfen: er macht die Augen auf, seine Krone wird grün, und der Mund
## geht auf wie eine Tür. Innen führt eine Treppe nach oben zum Blattherz, vom Balkon segelt man mit einem Blatt hinunter.
## Stand: prog.spaet.baum = 1 (bleibt wach).

const OBEN := 8.0
const SEGEL := 6.0
const WORTE := ["Der Baum flüstert: \"Wer ... klopft ... da?\"", "Der Baum flüstert: \"Noch einmal ... ich werde wach ...\"", "Der Baum flüstert: \"Kommt herein. Innen bin ich noch jung.\""]

var klopf := 0
var auf := 0.0             # 0 zu .. 1 offen
var unten: Node3D
var oberl: Node3D
var augen: Array = []
var deckel: Array = []
var herz: Node3D
var krone: Node3D
var keime: MultiMeshInstance3D
var tuer: CollisionShape3D
var segler := {}           # peer -> {n, t}
var blaetter: CPUParticles3D
var lampe: OmniLight3D


func wach() -> bool:
	return int(main.prog.get("spaet", {}).get("baum", 0)) > 0


func bauen() -> void:
	teil("Fluester")
	unten = teil("FluesterUnten")
	oberl = teil("FluesterOben")
	krone = teil("FluesterKrone")
	herz = teil("FluesterHerz", Vector3(0, 9.3, 0))
	augen = []
	deckel = []
	for w in [-17.0, 17.0]:
		augen.append(teil("FluesterAuge", P(w, 4.45, 5.55)))
		deckel.append(teil("FluesterLid", P(w, 4.45, 5.55)))
	form(main.glb_mesh(GLB, "FluesterStoss").create_trimesh_shape()).shape.backface_collision = true
	wendel(1.95, 3.45, OBEN, 40.0, 320.0)
	tuer = kiste(Vector3(2.4, 2.9, 0.8), Vector3(0, 1.45, -3.9))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh(GLB, "FluesterKeim")
	mm.instance_count = 90
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 90:
		var r := rng.randf_range(4.9, 9.2)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5)), P(rng.randf_range(20.0, 340.0), r)))
	keime = MultiMeshInstance3D.new()
	keime.multimesh = mm
	keime.material_override = main.zonen.blick_stoff
	keime.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	keime.visibility_range_end = 90.0
	node.add_child(keime)
	blaetter = staub(Vector3(0, 13.0, 0), Color(0.55, 0.9, 0.3), 26, 7.0, Vector3(0.6, -1.4, 0.3), 5.5, 0.16, 0.02)
	lampe = licht(Vector3(0, 9.6, 0), Color(0.6, 1.0, 0.6), 9.0, 2.2, true)
	licht(Vector3(0, 2.6, 0), Color(0.5, 1.0, 0.75), 6.0, 1.8, true)
	licht(P(0, 7.0, 3.0), Color(0.55, 1.0, 0.7), 9.0, 1.8)
	auf = 1.0 if wach() else 0.0
	_lippen()


func zeigen() -> void:
	krone.visible = wach()
	keime.visible = wach()
	herz.visible = wach()
	tuer.disabled = wach()
	an(blaetter, wach())


func _lippen() -> void:
	var k := smoothstep(0.0, 1.0, auf)
	unten.position = Vector3(0, -1.25 * k, 0)
	oberl.position = Vector3(0, 1.15 * k, -0.25 * k)
	for i in 2:
		deckel[i].rotation.x = 1.5 * k
		deckel[i].scale = Vector3.ONE * (1.0 - 0.06 * k)


func lauf(delta: float) -> void:
	for s in segler.keys():
		var b: Dictionary = segler[s]
		b.t += delta / SEGEL
		if b.t >= 1.0 or main._player(s) == null:
			if b.n:
				b.n.queue_free()
			segler.erase(s)


func nah(delta: float) -> void:
	var alt := auf
	auf = move_toward(auf, 1.0 if wach() else 0.0, delta * 0.35)
	if auf != alt or wach():
		_lippen()
		if auf >= 1.0 and fmod(uhr, 5.1) < 0.18:  # blinzeln
			for d in deckel:
				d.rotation.x = 0.3
	for a in augen:  # schaut dem Spieler nach
		var l: Vector3 = hier(main.local_player.global_position + Vector3(0, 1.4, 0)) - a.position
		if l.z < -1.0 and l.length() < 40.0:
			a.rotation.y = lerp_angle(a.rotation.y, clampf(atan2(-l.x, -l.z), -0.6, 0.6), minf(1.0, delta * 3.0))
			a.rotation.x = lerpf(a.rotation.x, clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.45, 0.2), minf(1.0, delta * 3.0))
	if wach():
		var pu := 1.0 + 0.09 * pow(maxf(0.0, sin(uhr * 3.2)), 6.0)
		herz.scale = Vector3.ONE * pu
		herz.rotation.y = uhr * 0.5
		lampe.light_energy = 1.8 + (pu - 1.0) * 14.0
	elif fmod(uhr, 9.0) < delta:
		ton("z_wind", welt(Vector3(0, 4, 0)), -6.0, 1.5)
	for s in segler:
		var b: Dictionary = segler[s]
		var p: Node3D = main._player(s)
		if b.n == null:
			b.n = teil("InselBlatt")
			b.n.scale = Vector3.ONE * 1.35
		if p:
			b.n.global_position = p.global_position + Vector3(0, 2.0, 0)
			b.n.rotation = Vector3(sin(uhr * 2.0) * 0.14, uhr * 0.8, cos(uhr * 1.7) * 0.14)
			p.arm_l.rotation.x = PI
			p.arm_r.rotation.x = PI


## vom Balkon in einem Bogen nach vorn vor den Mund
func fahrt(t: float) -> Vector3:
	var k := t * t * (3.0 - 2.0 * t)
	return welt(P(lerpf(97.0, 0.0, k), 5.7 + 2.6 * sin(PI * k) * 0.6 + 1.8 * k, lerpf(OBEN + 0.3, 0.15, k) + 0.7 * sin(PI * minf(1.0, t * 3.0)) + 0.25 * sin(t * 14.0) * (1.0 - t)))


func fahrt_ende() -> void:
	ton("pop", main.local_player.global_position, -4.0, 0.8)


func bitte(p: int, was: String, _i: int) -> void:
	if was == "klopf" and not wach() and bei(p, welt(Vector3(0, 1, -4.6)), 6.0):
		klopf += 1
		if klopf >= 3:
			daten()["baum"] = 1
			main.sync_prog.rpc(main.prog)
			main._send_team(0, "%s hat den Flüster-Baum geweckt. Alles wird grün!" % main._pname(p))
		sp.fx.rpc(z, "klopf", [klopf])
	elif was == "herz" and wach() and bei(p, welt(Vector3(0, 8.5, 0)), 4.5):
		sp.fx.rpc(z, "herz", [])
		if not sp.lohn(p, z, 8.0, "sporen", 1, 1, "Das Blattherz schlägt für dich."):
			main._tell(p, "Das Blattherz klopft warm in deiner Hand. Nach der Nacht im Camp schenkt es dir wieder etwas.")
	elif was == "segel" and wach() and bei(p, welt(P(97, 5.4, OBEN)), 4.0):
		sp.fx.rpc(z, "segel", [p])


func fx(was: String, d: Array) -> void:
	match was:
		"klopf":
			var p := welt(Vector3(0, 1.6, -4.6))
			ton("klopf", p, 4.0, 0.6)
			if d[0] >= 3:
				ton("creak", p, 5.0, 0.5)
				ton("sz_stern", p, -2.0, 0.7)
				if not headless:
					for i in 8:
						main.chips(welt(P(i * 45.0, 5.0, 12.0)), Color(0.45, 0.85, 0.3), 26)
					main._shake_near(p, 0.35, 30.0)
			if not headless and main.local_player.global_position.distance_to(p) < 25.0:
				main.notify_local(WORTE[clampi(int(d[0]) - 1, 0, 2)])
		"herz":
			ton("sz_stern", welt(Vector3(0, 9.3, 0)), 0.0, 1.0)
			if not headless:
				for i in 3:
					main.chips(welt(Vector3(0, 9.3, 0)), Color(0.5, 1.0, 0.55), 20)
		"segel":
			segler[d[0]] = {"n": null, "t": 0.0}
			ton("raschel", welt(P(97, 5.4, OBEN)), 2.0)
			if d[0] == main._my_id() and node:
				sp.losfahren(z, SEGEL)


func target() -> Array:
	if not wach():
		return ["klopf"] if schaut(welt(Vector3(0, 1.6, -4.3)), 3.6, 0.7) else []
	if main.local_player.global_position.y < 6.5:
		return []
	if schaut(welt(Vector3(0, 9.3, 0)), 2.6, 0.75):
		return ["herz"]
	var l := hier(main.local_player.global_position)
	if Vector2(l.x, l.z).length() > 4.4:
		return ["segel"]
	return []


func prompt(t: Array) -> String:
	return {"klopf": "[E] Anklopfen", "herz": "[E] Das Blattherz berühren", "segel": "[E] Mit einem Blatt hinuntersegeln"}[t[0]]


func use(t: Array) -> void:
	sp.req.rpc_id(1, z, t[0], 0)


func selbsttest() -> Array:
	var f := []
	var ab := fahrt(0.0)
	var an_ := fahrt(1.0)
	if hier(ab).y < OBEN or absf(hier(an_).y) > 0.4 or hier(an_).z > -6.0:
		f.append("spaet baum segeln %s %s" % [hier(ab), hier(an_)])
	for i in 40:
		var l := hier(fahrt(i / 40.0))
		if Vector2(l.x, l.z).length() < 4.6:
			f.append("spaet baum segeln durch den Stamm bei %d" % i)
			break
	bitte(1, "herz", 0)
	if klopf != 0 or wach():
		f.append("spaet baum schläft nicht")
	return f


func bilder() -> Array:
	return [
		["", 0.45, P(-8, 15.0, 0.2), Vector3(0, 5.5, 0), 0.2],
		["_fern", 0.45, P(-20, 24.0, 0.2), Vector3(0, 5.5, 0), 0.1],
		["_wach", 0.45, P(-8, 15.0, 0.2), Vector3(0, 5.5, 0), 0.2, _weck],
		["_innen", 0.45, P(-60, 1.2, 0.3), P(90, 3.0, 2.5), 0.35, sp.treppe.bind(z, 2.7, OBEN, 40.0, 320.0)],
		["_herz", 0.45, P(170, 3.0, 8.1), Vector3(0, 9.3, 0), -0.1],
		["_balkon", 0.5, P(97, 5.0, 8.1), P(20, 14.0, 2.0), -0.25],
		["_n", 0.0, P(-8, 13.0, 0.2), Vector3(0, 5.0, 0), 0.2],
	]


func _weck() -> void:
	daten()["baum"] = 1
	auf = 1.0
	_lippen()
	zeigen()
