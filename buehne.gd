extends "res://spassort.gd"
## Update 198: Die Bühne wächst mit den Band-Sternen. Gezählt wird von jedem Lied das beste Spiel (Tafel in bandheld.gd) und jedes Konzert
## (konzert.gd). Fritz baut jedes Mal ein Stück an, höchstens eins alle zehn Minuten Spielzeit: Lichterketten, Scheinwerfer, Vorhang,
## goldene Trommeln, Nebelkisten, Funkentöpfe mit dem großen Stern. Alles hängt am Konzert-Bogen (dorf.gd) und bewegt sich im Takt mit.
## Daten: main.prog.buehne {st: gebaute Teile, t: Spielzeit seit dem letzten}

const GLBB := "buehne198"
## [Sterne, Name, Satz]
const TEILE := [
	[8, "Lichterketten", "Fritz hat bunte Lichterketten an den Bogen gehängt. Sie blinken im Takt!"],
	[20, "Scheinwerfer", "Oben am Bogen hängen jetzt zwei Scheinwerfer. Die Band kneift die Augen zu und strahlt."],
	[35, "Samt-Vorhang", "Die Bühne hat einen roten Vorhang bekommen. Beim Konzert geht er auf!"],
	[55, "Goldene Trommeln", "Bongo hat goldene Trommeln. Er putzt sie dreimal am Tag."],
	[80, "Nebelkisten", "Zwei Nebelkisten stehen am Bogen. Fritz sagt, das ist alles nur Dampf vom Kochtopf."],
	[110, "Der große Stern", "Über der Bühne dreht sich der große Stern. Mehr geht nicht: Das ist die schönste Bühne im ganzen Wald!"]]
const PAUSE_BAU := 600.0
const GOLD := Color(1.0, 0.78, 0.25)

var b: Node3D                 # Konzert-Bogen
var da_n := 0                 # so viele Teile hängen schon
var ketten: Array = []
var toepfe: Array = []
var kegel: Array = []
var haelften: Array = []
var baender: Array = []
var nebel: Array = []
var funken: Array = []
var stern: Node3D
var zu := 0.25                # wie weit der Vorhang zu ist
var acc := 0.0
var schlag := -1
var war_da := false           # beim ersten Bauen nach dem Laden wird nicht gefeiert
var lief := false


func offen() -> bool:
	return alle or "buehne" in main.prog.get("spass169", {}).get("da", [])


func bereit() -> bool:
	return sterne() >= int(TEILE[0][0])


## Alle Band-Sterne: je Lied das beste Spiel, dazu alle Konzerte, auch aus früheren Runden
func sterne() -> int:
	var n := 0
	for l in main.prog.get("bandheld", {}).values():
		n += (l as Array).reduce(func(m, e): return maxi(m, int(e[1])), 0)
	var k: Dictionary = main.prog.get("konzert", {})
	for x in k.get("s", {}).values():
		n += int(x[0])
	for x in k.get("alt", {}).values():
		n += int(x)
	return n


func stufe() -> int:
	return TEILE.size() if alle else int(main.prog.get("buehne", {}).get("st", 0))


## Was unter dem Lied-Fenster und auf der Tafel steht
func satz() -> String:
	var st := stufe()
	if st >= TEILE.size():
		return tr("Eure Bühne ist fertig: %d Band-Sterne!") % sterne()
	return tr("Eure Band hat %d Sterne. Bei %d baut Fritz an der Bühne weiter.") % [sterne(), maxi(int(TEILE[st][0]), sterne())] + (" " + fk.waldlieder.vorschau() if fk.waldlieder.vorschau() != "" else "")


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	var d: Dictionary = main.prog.get_or_add("buehne", {"st": 0, "t": PAUSE_BAU})
	d["t"] = float(d.get("t", 0.0)) + delta
	var st := int(d.get("st", 0))
	if st >= TEILE.size() or float(d.t) < PAUSE_BAU or sterne() < int(TEILE[st][0]) or fk.konzert.phase != "":
		return
	d["st"] = st + 1
	d["t"] = 0.0
	main._send_team(0, TEILE[st][2])
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Alle Rechner

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.juke == null or not offen():
		return
	acc += delta
	if acc >= 1.0:
		if multiplayer.is_server():
			_host(acc)
		acc = 0.0
		if not headless:
			_bauen()
	if headless or b == null or main.local_player == null or main.local_player.global_position.distance_to(b.global_position) > 70.0:
		return
	_bewegen(delta)


func _bauen() -> void:
	if b == null or not is_instance_valid(b):
		b = fk.konzert.bogen_knoten()
		if b == null:
			return
	while da_n < stufe():
		_teil(da_n)
		da_n += 1
		if war_da:
			main.confetti_at(b.global_position + Vector3(0, 3.0, 0))
			main.play_sfx("fanfare", b.global_position, -4.0)
	war_da = true


func _teil(i: int) -> void:
	match i:
		0:
			fk.teil(b, GLBB, "KettenSeil", Vector3.ZERO)
			for nm in ["KettenRot", "KettenGelb", "KettenBlau"]:
				ketten.append(fk.teil(b, GLBB, nm, Vector3.ZERO))
		1:
			for x in [-2.9, 2.9]:
				fk.teil(b, GLBB, "LampeBuegel", Vector3(x, 2.62, -0.2))
				var t: Node3D = fk.teil(b, GLBB, "LampeTopf", Vector3(x, 2.68, -0.2))
				toepfe.append(t)
				kegel.append(_lichtkegel(t))
		2:
			fk.teil(b, GLBB, "VorhangStange", Vector3.ZERO)
			for q in [-1.0, 1.0]:
				var h: Node3D = fk.teil(b, GLBB, "VorhangHaelfte", Vector3(q * 3.48, 0, 0))
				h.scale.x = -q
				haelften.append(h)
				var ba: Node3D = fk.teil(b, GLBB, "VorhangBand", Vector3(q * 3.48, 0, 0.0))
				ba.scale.x = -q
				baender.append(ba)
		3:
			var tr_: MeshInstance3D = main.band.drum.get_child(0) if main.band.has("drum") else null
			if tr_:
				var g := StandardMaterial3D.new()
				g.albedo_color = GOLD
				g.metallic = 0.45
				g.roughness = 0.35
				g.emission_enabled = true
				g.emission = Color(0.8, 0.45, 0.08)
				g.emission_energy_multiplier = 0.2
				for k in tr_.mesh.get_surface_count():
					var m: Material = tr_.mesh.surface_get_material(k)
					if m and m.resource_name in ["Wood", "WoodRing"]:
						tr_.set_surface_override_material(k, g)
		4:
			for x in [-3.0, 3.0]:
				var n := fk.teil(b, GLBB, "NebelKiste", Vector3(x, 0.03, 0.75)) as Node3D
				nebel.append(_wolke(n))
		5:
			fk.rolle(b, 0.05, 2.7, Vector3(0, 5.5, 0.16), Color(0.3, 0.28, 0.3))
			stern = fk.teil(b, GLBB, "BandStern", Vector3(0, 7.4, 0.16))
			for x in [-3.3, 3.3]:
				var n := fk.teil(b, GLBB, "FunkenTopf", Vector3(x, 3.98, 0.0)) as Node3D
				funken.append(_fontaene(n))


## Weicher Lichtkegel, nur ein durchsichtiges Bild und kein echtes Licht: kostet auf dem Handy fast nichts
func _lichtkegel(t: Node3D) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.14
	c.bottom_radius = 0.75
	c.height = 3.6
	c.radial_segments = 14
	c.cap_top = false
	c.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.85, 0.5, 0.1)
	c.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position = Vector3(0, -2.0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 60.0
	mi.set_meta("darf_rein", true)  # Licht, kein Ding (--u109check)
	t.add_child(mi)
	return mi


func _wolke(n: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := SphereMesh.new()
	q.radius = 0.35
	q.height = 0.5
	q.radial_segments = 8
	q.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.94, 1.0, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	p.mesh = q
	p.amount = 8 if main.mobile else 18
	p.lifetime = 4.5
	p.direction = Vector3(0, 0.12, -1)
	p.spread = 24.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.3
	p.gravity = Vector3(0, 0.03, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.9
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = g
	p.position = Vector3(0, 0.26, -0.4)
	p.emitting = false
	p.visibility_range_end = 45.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(p)
	return p


func _fontaene(n: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(0.07, 0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.4)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	p.mesh = q
	p.amount = 40
	p.lifetime = 1.3
	p.one_shot = true
	p.explosiveness = 0.35
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 7.5
	p.gravity = Vector3(0, -9.0, 0)
	p.position = Vector3(0, 0.3, 0)
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(p)
	return p


func _bewegen(delta: float) -> void:
	var laeuft: bool = main.juke.playing and not main.juke.auto and not main.band_pause()
	var p: float = main.juke.puls()
	var s := int(p)
	var ph: String = fk.konzert.phase
	for i in ketten.size():
		ketten[i].visible = not laeuft or s % 3 == i or p - s < 0.18
	var t := Time.get_ticks_msec() * 0.001
	for i in toepfe.size():
		var q := -1.0 if i == 0 else 1.0
		var w := p * PI * 0.25 if laeuft else t * 0.2
		toepfe[i].rotation = Vector3(0.95 + 0.12 * sin(w * 1.7 + i), 0, q * -0.35 + 0.3 * sin(w + i * PI))
		kegel[i].visible = laeuft or main.is_night()
		(kegel[i].mesh as CylinderMesh).material.albedo_color = Color.from_hsv(fposmod(float(s) * 0.13 + i * 0.4, 1.0), 0.5, 1.0, lerpf(0.13, 0.05, main.licht_hell)) if laeuft else Color(1.0, 0.85, 0.5, 0.06)
	if not haelften.is_empty():
		var soll := 1.0 if ph in ["einlass", "vorband"] else 0.0
		zu = move_toward(zu, soll, delta * 0.3)
		var u := smoothstep(0.0, 1.0, zu)
		for i in 2:
			var q := 1.0 if i == 0 else -1.0
			haelften[i].scale.x = q * (lerpf(0.82, 3.4, u) + 0.015 * sin(t * 1.3 + i))
			baender[i].visible = u < 0.05
	for n in nebel:
		n.emitting = laeuft
	if stern:
		stern.rotation.y += delta * (1.4 if laeuft else 0.35)
		stern.scale = Vector3.ONE * (1.0 + (0.1 * exp(-(p - s) * 4.0) if laeuft else 0.0))
	if laeuft != lief:  # Anfang und Ende von jedem Lied
		lief = laeuft
		for n in funken:
			n.restart()
			n.emitting = true
		if not funken.is_empty():
			main.play_sfx("zisch", b.global_position + Vector3(0, 4, 0), -8.0, 1.5)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("bandheld"), main.prog.get("konzert"), main.prog.get("buehne")]
	main.prog["bandheld"] = {"A": [["Mia", 5, 100, 0], ["Ben", 3, 50, 0]], "B": [["Ben", 2, 90, 0], ["Mia", 4, 80, 0]]}
	main.prog["konzert"] = {"s": {"0": [4, "A"]}, "alt": {"1": 9}, "hin": 0, "r": int(main.season)}
	main.prog.erase("buehne")
	if sterne() != 22:
		f.append("buehne Sterne %d" % sterne())
	var ph: String = fk.konzert.phase
	fk.konzert.phase = ""
	_host(1.0)
	_host(1.0)
	if int(main.prog.buehne.st) != 1:
		f.append("buehne baut zwei Teile zugleich")
	_host(PAUSE_BAU)
	_host(PAUSE_BAU)
	if int(main.prog.buehne.st) != 2:
		f.append("buehne Teil 3 zu früh %s" % str(main.prog.buehne))
	fk.konzert.phase = ph
	for i in range(1, TEILE.size()):
		if TEILE[i][0] <= TEILE[i - 1][0]:
			f.append("buehne Reihenfolge")
	for a in [["bandheld", alt[0]], ["konzert", alt[1]], ["buehne", alt[2]]]:
		if a[1] == null:
			main.prog.erase(a[0])
		else:
			main.prog[a[0]] = a[1]
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["buehne_spielt", func():
		ma.day_time = 0.84
		ma.prog["buehne"] = {"st": 6, "t": 0.0}
		ma.prog["spass169"] = {"da": ["buehne", "konzert", "bandsuche"], "t": 0.0}
		ma.prog["bandsuche"] = {"da": [0, 1, 2]}
		_bauen()
		var f: Vector3 = fk.konzert.feuer()
		fk.konzert._kamera(f + Vector3(-7.5, 3.0, 0.6), f + Vector3(6.0, 2.9, 0))
		fk.bandheld._spiel_lied(2)
		await get_tree().create_timer(9.0).timeout])
	ma.shot_posen.append(["buehne_tag", func():
		ma.day_time = 0.45
		ma.stop_song()
		var f: Vector3 = fk.konzert.feuer()
		fk.konzert._kamera(f + Vector3(-1.0, 2.6, 5.5), f + Vector3(8.0, 2.6, 0))
		await get_tree().create_timer(1.5).timeout])
	ma.shot_posen.append(["buehne_oben", func():
		var f: Vector3 = fk.konzert.feuer()
		fk.konzert._kamera(f + Vector3(2.0, 21.0, 0.01), f + Vector3(2.0, 0, 0))
		await get_tree().create_timer(1.0).timeout])
