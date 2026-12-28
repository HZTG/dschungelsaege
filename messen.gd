extends Node
## Stamm messen (ab Zone 2): nach dem Fällen bleibt ab und zu ein Stück Stamm neben der Fall-Linie liegen.
## - [E] an einem Ende hakt das Maßband ein. Beim Laufen rollt es sich sichtbar ab und ratscht.
## - [E] am anderen Ende liest ab: Länge, dann wickelt es sich einmal herum für den Umfang.
## - Läuft man zu weit weg oder lässt sich zu viel Zeit, saust das Band zurück (Zzzip!).
## - Rekorde je Holzart hängen an der Mess-Tafel im Camp, der rote Pfeil an der Mess-Latte zeigt den längsten Stamm.
## Der Host legt den Stamm hin und prüft jede Messung. Daten: main.prog.messen {z: [Länge cm, Name, Umfang cm, Name]}

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const AB_ZONE := 2
const PLATZ := AABB(Vector3(-1.3, 0.1, -1.6), Vector3(2.6, 3.1, 2.1))
const RINGE := [20.0, 24.0, 28.0, 32.0, 37.0, 42.0, 48.0, 54.0]
const GLB := "spass"
const LIEGT_S := 80.0           # so lange liegt ein Mess-Stamm
const WARTE_S := 60.0           # frühestens dann der nächste (je Spieler)
const BAND_S := 45.0            # so lange darf eine Messung dauern
const PREIS_MAX := 4
const GRIFF := 2.4              # so nah muss man am Ende stehen
const KLICK := 0.3              # Meter Band je Ratsch-Klick

var node: Node3D
var marke: Node3D
var zeilen: Array = []
var logs := {}                  # id -> {p, yaw, len, r, z, t, messer, seite, mt, node, roll, band, haken, rolle, klick}
var naechster := 1
var zuletzt := {}               # Host: Spieler -> letzter Mess-Stamm (Sekunden)
var acc := 0.0
var band_tex: ImageTexture


func daten() -> Dictionary:
	return main.prog.get("messen", {})


static func meter(cm: int) -> String:
	return preload("res://sprache.gd").komma("%.2f m" % (cm / 100.0))


## Bester Eintrag über alle Holzarten: i = 0 Länge, 2 Umfang -> [cm, Name, Zone]
func bester(i: int) -> Array:
	var b := [0, "", 0]
	for z in daten():
		var e: Array = daten()[z]
		if int(e[i]) > int(b[0]):
			b = [int(e[i]), str(e[i + 1]), int(z)]
	return b


# ---------------------------------------------------------------- Host

## Aus main._after_fall: neben der Fall-Linie ein Stück Stamm hinlegen, wenn dort Platz ist
func nach_fall(idx: int, dir: Vector3, chopper: int) -> void:
	var z: int = main.t_zone[idx]
	var jetzt := Time.get_ticks_msec() / 1000.0
	if main.unlocked_zone < AB_ZONE or z < 1 or z > main.MAX_ZONE or main._player(chopper) == null or jetzt - float(zuletzt.get(chopper, -999.0)) < WARTE_S:
		return
	var lang: float = snappedf(clampf(main.tree_h(idx) * randf_range(0.42, 0.58), 5.0, 18.0), 0.01)
	var r: float = snappedf(clampf(main.tree_r(idx) * randf_range(0.85, 1.05), 0.16, 1.1), 0.005)
	var o := _platz(main.tree_pos(idx), main._flat(dir).normalized(), lang, r)
	if o.is_empty():
		return
	zuletzt[chopper] = jetzt
	neu_fx.rpc(naechster, o[0], o[1], o[2], lang, r, z)
	naechster += 1
	if int(fk.heute_n(chopper, "messtipp")) == 0:
		fk.heute_plus(chopper, "messtipp")
		main._tell(chopper, "Da liegt ein schöner Stamm! Hak an einem Ende mit [E] das Maßband ein.")


## Freier Streifen neben der Fall-Linie -> [Mitte, Drehung, Start (von wo er anrollt)]
func _platz(tp: Vector3, dir: Vector3, lang: float, r: float) -> Array:
	var quer := Vector3(-dir.z, 0, dir.x)
	for off in [r + 1.7, r + 2.6, r + 3.8, r + 5.2]:
		for vor in [1.5, 3.5, 6.0]:
			for s in [1.0, -1.0]:
				var m: Vector3 = tp + dir * (float(vor) + lang * 0.5) + quer * float(off) * float(s)
				var yaw := atan2(-dir.z, dir.x)
				if _frei(m, dir, lang, r, yaw):
					return [m, yaw, m - quer * (float(off) - r * 0.5) * float(s)]
	return []


func _frei(m: Vector3, dir: Vector3, lang: float, r: float, yaw: float) -> bool:
	var n := int(ceil(lang / 1.2))
	for i in n + 1:
		var p := m + dir * lang * (float(i) / n - 0.5)
		if main._tree_near(p, r + 0.45) or main._dist_c(p) < main.ZR[0] + 3.0:
			return false
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(lang + 0.8, 1.4, r * 2.0 + 0.8)
	q.shape = bs
	q.transform = Transform3D(Basis(Vector3.UP, yaw), m + Vector3(0, 1.0, 0))
	return main.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Weltpunkt eines Stamm-Endes (seite -1 oder 1), auf Höhe der Stamm-Mitte
func ende(l: Dictionary, seite: int) -> Vector3:
	return (l.p as Vector3) + Basis(Vector3.UP, float(l.yaw)) * Vector3(float(l.len) * 0.5 * seite, 0, 0) + Vector3(0, float(l.r), 0)


func _am_ende(peer: int, l: Dictionary, seite: int) -> bool:
	var p = main._player(peer)
	return p != null and main._flat(p.global_position).distance_to(main._flat(ende(l, seite))) < GRIFF + float(l.r) + 0.6


@rpc("any_peer", "call_local", "reliable")
func req_haken(id: int, seite: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not logs.has(id) or absi(seite) != 1:
		return
	var l: Dictionary = logs[id]
	if int(l.messer) == 0 and _am_ende(s, l, seite):
		haken_fx.rpc(id, s, seite)


@rpc("any_peer", "call_local", "reliable")
func req_ablesen(id: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and logs.has(id) and int(logs[id].messer) == s and _am_ende(s, logs[id], -int(logs[id].seite)):
		var l: Dictionary = logs[id]
		var e := eintragen(s, int(l.z), roundi(float(l.len) * 100.0), roundi(TAU * float(l.r) * 100.0))
		main._send_team(0, "")
		fertig_fx.rpc(id, e[0], e[1], e[2])


@rpc("any_peer", "call_local", "reliable")
func req_los(id: int) -> void:
	if multiplayer.is_server() and logs.has(id) and int(logs[id].messer) == main._sender():
		haken_fx.rpc(id, 0, 0)


## Host: Messung werten -> [Länge cm, Umfang cm, neuer Rekord]
func eintragen(s: int, z: int, lang: int, umfang: int) -> Array:
	var d := daten().duplicate(true)
	var e: Array = d.get(str(z), [0, "", 0, ""])
	var rekord := false
	if lang > int(e[0]):
		e[0] = lang
		e[1] = main._pname(s)
		rekord = true
	if umfang > int(e[2]):
		e[2] = umfang
		e[3] = main._pname(s)
		rekord = true
	d[str(z)] = e
	main.prog["messen"] = d
	var txt := "%s: %s lang, %s Umfang." % [main.ZONES[z].wood, meter(lang), meter(umfang)]
	if rekord:
		txt += " Neuer Rekord!"
	if fk.heute_frei(s, "messen", PREIS_MAX):
		fk.heute_plus(s, "messen")
		var g: float = fk.preis(2.0)
		main.money += g
		txt += " +%s" % main.fmt(g)
		if rekord:
			main._give(s, "kokos", 1)
	main._tell(s, txt)
	return [lang, umfang, rekord]


## Host: wer dazukommt, sieht die Mess-Stämme mit ihren roten Bändern. Schon gemessene sind gleich weg.
func fuer_neue(id: int) -> void:
	for i in logs:
		var l: Dictionary = logs[i]
		if float(l.mt) < 0.0:
			continue
		neu_fx.rpc_id(id, i, l.p, l.yaw, l.p, l.len, l.r, l.z)
		if int(l.messer) != 0:
			haken_fx.rpc_id(id, i, int(l.messer), int(l.seite))


func _host_tick() -> void:
	for id in logs.keys():
		var l: Dictionary = logs[id]
		if int(l.messer) != 0:
			var p = main._player(int(l.messer))
			if p == null or float(l.mt) > BAND_S or main._flat(p.global_position).distance_to(main._flat(ende(l, int(l.seite)))) > float(l.len) + 6.0:
				haken_fx.rpc(id, 0, 0)
		elif float(l.t) > LIEGT_S or _baum_drin(l):
			weg_fx.rpc(id)


## Wächst gerade ein Baum in den Stamm hinein? Dann macht der Stamm Platz
func _baum_drin(l: Dictionary) -> bool:
	for i in 9:
		if main._tree_near(main._flat((l.p as Vector3).lerp(ende(l, 1), i / 4.0 - 1.0)), float(l.r)):
			return true
	return false


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func neu_fx(id: int, p: Vector3, yaw: float, von: Vector3, lang: float, r: float, z: int) -> void:
	var l := {"p": p, "yaw": yaw, "len": lang, "r": r, "z": z, "t": 0.0, "messer": 0, "seite": 1, "mt": 0.0, "klick": 0,
		"node": null, "roll": null, "band": null, "haken": null, "rolle": null}
	logs[id] = l
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	main.add_child(n)
	l.node = n
	var roll := Node3D.new()
	roll.position.y = r
	n.add_child(roll)
	l.roll = roll
	if not headless:
		var mi := MeshInstance3D.new()
		mi.mesh = main.log_mesh
		mi.material_override = main.log_mat_z(z)
		mi.rotation.z = PI / 2
		mi.scale = Vector3(r / 0.25, lang / 1.6, r / 0.25)
		roll.add_child(mi)
		for s in [-1.0, 1.0]:  # rotes Fähnchen-Band an beiden Enden: hier wird gemessen
			var b := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = r + 0.012
			cm.bottom_radius = r + 0.012
			cm.height = 0.14
			cm.radial_segments = 10
			cm.rings = 1
			cm.cap_top = false
			cm.cap_bottom = false
			b.mesh = cm
			b.material_override = fk.mat(Color(0.86, 0.22, 0.16))
			b.rotation.z = PI / 2
			b.position.x = s * (lang * 0.5 - 0.25)
			roll.add_child(b)
	# rollt aus der Fall-Linie zur Seite; erst danach wird er fest
	var weg: Vector3 = Basis(Vector3.UP, -yaw) * (p - von)
	n.position = von
	var tw := n.create_tween()
	tw.tween_property(n, "position", p, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(roll, "rotation:x", weg.z / r, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): fk.kollision(n, [[Vector3(lang, r * 1.8, r * 1.7), Vector3(0, r * 0.9, 0)]]))
	if not headless:
		main.play_sfx("kiste", p, -15.0, 0.8)


@rpc("authority", "call_local", "reliable")
func haken_fx(id: int, peer: int, seite: int) -> void:
	if not logs.has(id):
		return
	var l: Dictionary = logs[id]
	var war: int = l.messer
	l.messer = peer
	l.mt = 0.0
	l.klick = 0
	if peer != 0:
		l.seite = seite
	if headless:
		return
	if peer == 0:
		_band_weg(l)
		if war != 0:  # Band saust zurück
			var p = main._player(war)
			var hp: Vector3 = (p.global_position if p else l.p) + Vector3(0, 1.5, 0)
			main.play_sfx("wusch", hp, -4.0, 1.5)
			main.play_sfx("boing", hp, -8.0, 1.3)
			main.float_text(hp, "Zzzip!", Color(1, 0.9, 0.4), 60)
		return
	_band_da(l)
	main.play_sfx("klack", ende(l, seite), -4.0, 1.2)


func _band_da(l: Dictionary) -> void:
	_band_weg(l)
	var n: Node3D = l.node
	l.haken = fk.teil(n, GLB, "MessHaken", Vector3((float(l.len) * 0.5 + 0.02) * int(l.seite), float(l.r) * 1.7, 0), PI / 2 * int(l.seite), 1.4)
	l.rolle = fk.teil(main, GLB, "MessRolle", Vector3.ZERO)
	var b := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.11, 1.0)
	b.mesh = pm
	b.material_override = _band_mat()
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(b)
	l.band = b


func _band_weg(l: Dictionary) -> void:
	for k in ["haken", "rolle", "band"]:
		if l[k] != null and is_instance_valid(l[k]):
			(l[k] as Node3D).queue_free()
		l[k] = null


## Gelbes Band mit schwarzen Strichen: 1 Meter Bild, wird je nach Länge oft genug wiederholt
func _band_mat() -> StandardMaterial3D:
	if band_tex == null:
		var img := Image.create(8, 40, true, Image.FORMAT_RGB8)
		for y in 40:
			for x in 8:
				var strich: bool = (y % 4 == 0 and x < (8 if y == 0 else (5 if y == 20 else 3)))
				img.set_pixel(x, y, Color(0.86, 0.2, 0.15) if y == 0 else (Color(0.12, 0.1, 0.08) if strich else Color(1.0, 0.84, 0.22)))
		img.generate_mipmaps()
		band_tex = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = band_tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	return m


@rpc("authority", "call_local", "reliable")
func fertig_fx(id: int, lang: int, umfang: int, rekord: bool) -> void:
	if not logs.has(id):
		return
	var l: Dictionary = logs[id]
	l.messer = 0
	l.mt = -1.0                    # schon gemessen
	l.t = LIEGT_S - 12.0           # noch 12 Sekunden liegen lassen
	if headless:
		return
	var e := ende(l, -int(l.seite))
	_band_weg(l)
	main.play_sfx("klack", e, -2.0, 1.5)
	main.float_text(e + Vector3(0, 0.9, 0), meter(lang), Color(1, 0.9, 0.35), 84)
	# das Band legt sich einmal herum: Umfang
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = float(l.r) + 0.03
	cm.bottom_radius = float(l.r) + 0.03
	cm.height = 0.11
	cm.radial_segments = 14
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	ring.mesh = cm
	ring.material_override = fk.mat(Color(1.0, 0.84, 0.22))
	ring.rotation.z = PI / 2
	ring.position = Vector3((float(l.len) * 0.5 - 0.6) * -int(l.seite), float(l.r), 0)
	(l.node as Node3D).add_child(ring)
	ring.scale = Vector3(1.7, 1, 1.7)
	var tw := ring.create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(ring, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		main.play_sfx("klack", e, -2.0, 1.1)
		main.float_text(e + Vector3(0, 0.9, 0), "Umfang %s" % meter(umfang), Color(1, 0.9, 0.35), 70)
		if rekord:
			main.confetti_at(e + Vector3(0, 1.2, 0))
			main.play_sfx("fanfare", e, -4.0))


@rpc("authority", "call_local", "reliable")
func weg_fx(id: int) -> void:
	if not logs.has(id):
		return
	var l: Dictionary = logs[id]
	logs.erase(id)
	_band_weg(l)
	var n: Node3D = l.node
	if n == null or not is_instance_valid(n):
		return
	if headless:
		n.queue_free()
		return
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", -float(l.r) * 2.2, 1.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


# ---------------------------------------------------------------- Bauen: Mess-Tafel

func bauen() -> void:
	node = Node3D.new()
	node.name = "MessTafel"
	main.add_child(node)
	fk.teil(node, GLB, "MessTafel", Vector3.ZERO)
	marke = fk.teil(node, GLB, "MessMarke", Vector3(-0.93, 0.2, 0))
	var y := [1.968, 1.706, 1.444, 1.182, 0.92]
	for i in 5:
		zeilen.append(fk.schild(node, "STAMM-REKORDE" if i == 0 else "", Vector3(0.24, y[i], -0.04), 30 if i in [0] else (24 if i in [1, 3] else 28), Color(0.98, 0.9, 0.72) if i % 2 == 0 else Color(0.28, 0.15, 0.06)))
	for i in 5:  # 10, 20 ... 40 Meter an der Latte
		if i > 0:
			fk.schild(node, str(i * 10), Vector3(-0.6, 0.15 + i * 0.75 - 0.09, -0.045), 26, Color(0.12, 0.08, 0.04))
	fk.kollision(node, [[Vector3(2.2, 2.4, 0.35), Vector3(0, 1.2, 0)]])
	fk.verstecken(self)


func _tafel() -> void:
	var a := bester(0)
	var b := bester(2)
	var t := ["STAMM-REKORDE", "Längster Stamm:", "%s  %s" % [meter(a[0]), a[1]] if a[0] > 0 else "noch keiner", "Dickster Stamm:", "%s  %s" % [meter(b[0]), b[1]] if b[0] > 0 else "noch keiner"]
	for i in 5:
		var l: Label3D = zeilen[i]
		if l.text != t[i]:
			l.text = t[i]
			l.scale = Vector3.ONE * minf(1.0, 17.0 / maxf(1.0, t[i].length()))
	marke.position.y = lerpf(marke.position.y, clampf(0.15 + int(a[0]) / 100.0 * 0.075, 0.2, 3.0), 0.2)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	fk.setzen(self, 15.9)
	for id in logs:
		var l: Dictionary = logs[id]
		l.t = float(l.t) + delta
		if int(l.messer) != 0:
			l.mt = float(l.mt) + delta
			if not headless:
				_band_bild(l)
	acc += delta
	if acc > 0.4:
		acc = 0.0
		if multiplayer.is_server():
			_host_tick()
		if not headless and fk.nah(node, 45.0):
			_tafel()


func _hand(peer: int) -> Vector3:
	var p = main._player(peer)
	if p == null:
		return Vector3.INF
	if peer == main._my_id() and p.first_person and p.cam:
		return p.cam.global_transform * Vector3(0.26, -0.24, -0.62)
	return p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(0.36, 0.95, -0.38)


## Band vom Haken bis zur Rolle in der Hand, dazu alle KLICK Meter ein Ratschen
func _band_bild(l: Dictionary) -> void:
	var h := _hand(int(l.messer))
	if h == Vector3.INF or l.band == null:
		return
	var a := ende(l, int(l.seite)) + Vector3(0, float(l.r) * 0.75, 0)
	var weg := h - a
	var lang := weg.length()
	if lang < 0.05:
		return
	var b: MeshInstance3D = l.band
	var z := weg / lang
	var x := Vector3.UP.cross(z).normalized() if absf(z.y) < 0.99 else Vector3.RIGHT
	b.global_transform = Transform3D(Basis(x, z.cross(x), z * lang), a + weg * 0.5)
	(b.material_override as StandardMaterial3D).uv1_scale = Vector3(1, lang, 1)
	var ro: Node3D = l.rolle
	ro.global_position = h
	ro.global_rotation = Vector3(-lang * 4.0, atan2(z.x, z.z), 0)
	var ich: bool = int(l.messer) == main._my_id() and main.local_player and main.local_player.first_person
	ro.scale = Vector3.ONE * (0.5 if ich else 1.0)  # direkt vor den Augen kleiner
	var k := int(lang / KLICK)
	if k != int(l.klick):
		if k > int(l.klick):
			main.play_sfx("ratter", h, -20.0, 1.2)
		l.klick = k


# ---------------------------------------------------------------- Ziel, Fenster

func target(_pos: Vector3) -> Array:
	for id in logs:
		var l: Dictionary = logs[id]
		if float(l.mt) < 0.0:
			continue
		if int(l.messer) == main._my_id():
			for s in [1, -1]:
				if fk.schaut(ende(l, s), GRIFF + float(l.r), 0.86):
					return ["ab" if s != int(l.seite) else "los", id, s]
			if fk.schaut(l.p, float(l.len) * 0.5, 0.8):
				return ["weiter", id, 0]
		elif int(l.messer) == 0 and float(l.t) > 1.4:
			for s in [1, -1]:
				if fk.schaut(ende(l, s), GRIFF + float(l.r), 0.86):
					return ["an", id, s]
	if node and node.visible and fk.schaut(node.global_transform * Vector3(0.1, 1.5, 0), 4.4, 0.88):
		return ["tafel"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"an":
			return "[E] Maßband einhaken"
		"ab":
			return "[E] Ablesen"
		"los":
			return "Lauf zum anderen Ende!   [E] Band loslassen"
		"weiter":
			return "Weiter bis zum anderen Ende!"
	return "[E] Stamm-Rekorde" if main.unlocked_zone >= AB_ZONE else "Stamm-Rekorde: ab Zone %d" % AB_ZONE


func use(t: Array) -> void:
	match t[0]:
		"an":
			req_haken.rpc_id(1, t[1], t[2])
		"ab":
			req_ablesen.rpc_id(1, t[1])
		"los":
			req_los.rpc_id(1, t[1])
		"tafel":
			if main.unlocked_zone >= AB_ZONE:
				fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "STAMM-REKORDE"
	g.kachel(body, "f_messen", main.guistil.GOLD, "So geht's", "1. Such einen Stamm mit roten Bändern.\n2. Drück [E] an einem Ende.\n3. Lauf hinüber und drück [E] am anderen Ende.\nHeute gibt es noch [b]%d-mal[/b] Geld." % maxi(0, PREIS_MAX - fk.heute_n(main._my_id(), "messen")), [], "card_max")
	var ra: GridContainer = g.raster(body)
	for z in range(1, mini(main.unlocked_zone, main.MAX_ZONE) + 1):
		var e: Array = daten().get(str(z), [])
		g.kachel(ra, "", main.guistil.GOLD, main.ZONES[z].wood, "Noch nicht gemessen" if e.is_empty() else "Lang: [b]%s[/b] (%s)\nUmfang: [b]%s[/b] (%s)" % [meter(int(e[0])), g.roh(str(e[1])), meter(int(e[2])), g.roh(str(e[3]))], [], "card_off" if e.is_empty() else "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("messen")
	var alt_l = main.prog.get("tag_limit")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("messen")
	main.prog.erase("tag_limit")
	if not eintragen(1, 2, 612, 110)[2] or eintragen(1, 2, 500, 90)[2] or not eintragen(1, 3, 400, 150)[2]:
		f.append("messen rekord")
	if bester(0)[0] != 612 or bester(2)[0] != 150 or bester(2)[2] != 3 or meter(612) != preload("res://sprache.gd").komma("6.12 m"):
		f.append("messen bester %s %s" % [bester(0), bester(2)])
	for i in 5:
		eintragen(1, 2, 10, 10)
	var g: float = main.money
	eintragen(1, 2, 10, 10)
	if main.money != g or main.money - geld > fk.preis(2.0) * PREIS_MAX * 1.01:
		f.append("messen Tageslimit")
	# ganzer Ablauf an einem echten Baum: Stamm liegt frei, falsches Ende zählt nicht, richtiges schon
	var p = main._player(1)
	var uz: int = main.unlocked_zone
	main.unlocked_zone = maxi(uz, 3)
	main.prog.erase("messen")
	main.prog.erase("tag_limit")
	var war: Vector3 = p.global_position if p else Vector3.ZERO
	var id := -1
	var probiert := 0
	for i in range(0, main.t_pos.size(), 97):
		if main.t_zone[i] == 3 and main.t_state[i] == 0 and probiert < 25:
			probiert += 1
			zuletzt.clear()
			nach_fall(i, Vector3(1, 0, 0), 1)
			if not logs.is_empty():
				id = logs.keys()[-1]
				break
	if p == null or id < 0:
		f.append("messen kein Platz nach %d Bäumen" % probiert)
	else:
		var l: Dictionary = logs[id]
		p.global_position = ende(l, 1)
		req_haken(id, 1)
		req_ablesen(id)
		if int(l.messer) != 1 or not daten().is_empty():
			f.append("messen falsches Ende")
		p.global_position = ende(l, -1)
		req_ablesen(id)
		if daten().is_empty() or int(daten()["3"][0]) != roundi(float(l.len) * 100.0):
			f.append("messen ablesen %s" % str(daten()))
		weg_fx(id)
		p.global_position = war
	print("MESSEN Platz nach %d Bäumen" % probiert)
	zuletzt.clear()
	main.unlocked_zone = uz
	main.money = geld
	main.inv[1] = inv
	for e in [["messen", alt], ["tag_limit", alt_l]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["mess_tafel", func():
		ma.day_time = 0.5
		ma.prog["messen"] = {"2": [812, "Adrian", 142, "Adrian"], "3": [1240, "Adrian", 156, "Jonas"]}
		ma._pose(n.global_transform * Vector3(0.3, 0.2, -3.4), n.global_transform * Vector3(0, 1.5, 0), 0.02)
		await get_tree().create_timer(3.0).timeout])
	ma.shot_posen.append(["mess_fenster", func(): fk.zeig_fenster(self)])
	ma.shot_posen.append(["mess_stamm", func():
		ma.unlocked_zone = maxi(ma.unlocked_zone, 3)
		for i in range(0, ma.t_pos.size(), 41):
			if ma.t_zone[i] == 3 and ma.t_state[i] == 0:
				zuletzt.clear()
				nach_fall(i, Vector3(1, 0, 0), 1)
				if not logs.is_empty():
					break
		var l: Dictionary = logs.values()[-1]
		await get_tree().create_timer(1.6).timeout
		haken_fx(logs.keys()[-1], 1, 1)
		var b := Basis(Vector3.UP, float(l.yaw))
		ma._pose((l.p as Vector3) + b * Vector3(-float(l.len) * 0.5 - 0.6, 0.1, 1.9 + float(l.r)), ende(l, 1), -0.25)
		await get_tree().create_timer(0.6).timeout])
	ma.shot_posen.append(["mess_ergebnis", func():
		var id: int = logs.keys()[-1]
		var l: Dictionary = logs[id]
		fertig_fx(id, roundi(float(l.len) * 100.0), roundi(TAU * float(l.r) * 100.0), true)
		ma._pose((l.p as Vector3) + Basis(Vector3.UP, float(l.yaw)) * Vector3(-float(l.len) * 0.5 - 1.6, 0.1, 2.4 + float(l.r)), ende(l, -1), -0.15)
		await get_tree().create_timer(1.35).timeout])
