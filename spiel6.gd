extends Node
## Update 115 Wind, Laub und Schlamm zum Spielen (welt3.gd hat die Böen, Laubhaufen und Schlammlöcher):
## - Böen haben Folgen: Bäume fallen 30 % schneller, Holzspäne und Laub fliegen mit dem Wind,
##   das Windrad an der Sägemühle dreht hoch und gibt beim Verkaufen +25 %. Die Wetterfahne zeigt es. Nie gefährlich.
## - In Laub springen: von oben in einen Haufen = Blätter-Explosion. Mit Anlauf in den Schlamm: Schlammrutschen.
## - Wer im Matsch war, hinterlässt Fußspuren und hat Matsch-Flecken an Hose und Hemd (alle sehen es).
##   Am Waschbach (oder Angelteich) wäscht man ihn ab: frisch gewaschen läuft man 60 s schneller.

var main: Node
var w: Node
var headless := DisplayServer.get_name() == "headless"
const BOE_DMG := 0.3
const WINDRAD_BONUS := 0.25
const SPUR_N := 40
const SPUR_ZEIT := 25.0
const RUTSCH_SEK := 1.3
const FLECKEN := 8
const WASCH_CD := 180.0
const BACH_PLATZ := AABB(Vector3(-4.6, 0.0, -1.5), Vector3(9.2, 1.2, 3.0))
const RAD_PLATZ := AABB(Vector3(-0.9, 0.1, -0.9), Vector3(1.8, 7.2, 1.8))

var windrad: Node3D
var rotor: Node3D
var bach: Node3D
var platz_t := 0.0
var platziert := 0
var rad_dreh := 0.0
# lokaler Spieler
var luft_t := 0.0
var fall_v := 0.0
var gelandet_t := 9.0
var rutsch_t := 0.0
var rutsch_dir := Vector3.ZERO
var dreck := 0.0
var dreck_gesendet := 0.0
var spur_rest := 0
var wasch_fx_t := 0.0
# alle Spieler
var flecken := {}           # peer -> [MeshInstance3D]
var dreck_von := {}         # peer -> 0..1
var spuren: Array = []      # Pool [MeshInstance3D, Zeit]
var spur_i := 0
var spur_last := {}         # peer -> [Position, links?]
var spur_acc := 0.0
var wasch_cd := {}          # Host: peer -> Zeit


func boe() -> float:
	return float(main.welt3.boe) if main.welt3 else 0.0


func wind_dmg() -> float:
	return 1.0 + BOE_DMG * clampf(boe() * 1.4, 0.0, 1.0)


## Host: Verkauf im Holzhof bei Wind (aus holzhof.ankunft)
func windrad_mult() -> float:
	var b := boe()
	if b <= 0.15:
		return 1.0
	windrad_fx.rpc()
	return 1.0 + WINDRAD_BONUS


@rpc("authority", "call_local", "unreliable")
func windrad_fx() -> void:
	if headless or windrad == null:
		return
	main.float_text(windrad.global_position + Vector3(0, 7.5, 0), "Windrad +25 %", Color(0.7, 0.95, 1.0), 60)


func bauen() -> void:
	windrad = Node3D.new()
	windrad.name = "Windrad"
	main.add_child(windrad)
	w.modell("Windrad", windrad, Vector3.ZERO, AABB(Vector3(-0.7, 0, -0.7), Vector3(1.4, 6.6, 1.4)))
	rotor = w.modell("WindradRotor", windrad, Vector3(0, 6.7, -0.75))
	windrad.get_child(0).mesh = main.glb_mesh("res://models/werkviertel.glb", "Windrad")  # Update 149: art/werkviertel.py
	rotor.mesh = main.glb_mesh("res://models/werkviertel.glb", "WindradRotor")
	bach = Node3D.new()
	bach.name = "Waschbach"
	main.add_child(bach)
	w.modell("Waschbach", bach, Vector3.ZERO, AABB(), "res://models/handel.glb")
	_platz()
	for i in SPUR_N:
		var m := MeshInstance3D.new()
		m.mesh = main.glb_mesh(w.GLB, "Fussspur")
		m.visible = false
		main.add_child(m)
		spuren.append([m, -99.0])


func _platz() -> void:
	if windrad == null:
		return
	var mu: Vector3 = main.station_pos.get("muehle", main.CENTER)
	w.platz(windrad, RAD_PLATZ, mu, [7.5, 9.0, 11.0, 13.0], main.CENTER)
	w.platz(bach, BACH_PLATZ, main.CENTER + Vector3(0, 0, -6), [30.0, 34.0, 38.0, 42.0], main.CENTER)


func plaetze() -> Array:
	return [] if windrad == null else [[windrad, RAD_PLATZ], [bach, BACH_PLATZ]]


# ================================================================ pro Frame

func _process(delta: float) -> void:
	if main == null or not main.in_game or windrad == null:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 6.0) or (platziert == 1 and platz_t > 11.0):
		platziert += 1
		_platz()
	if headless:
		return
	var b := boe()
	rad_dreh = lerpf(rad_dreh, 0.6 + 7.0 * b, minf(1.0, delta * 1.5))
	rotor.rotation.z += rad_dreh * delta
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	_sprung(lp, delta)
	_rutschen(lp, delta)
	_waschen(lp, delta)
	spur_acc += delta
	if spur_acc > 0.1:
		_spuren(spur_acc)
		spur_acc = 0.0
	if absf(dreck - dreck_gesendet) > 0.12 or (dreck == 0.0 and dreck_gesendet > 0.0):
		dreck_gesendet = dreck
		set_dreck.rpc(main._my_id(), dreck)
	if b > 0.3 and fmod(Time.get_ticks_msec() * 0.001, 0.6) < delta and main.welt3:
		for k in main.welt3.laub:  # Laub weht von den Haufen
			var l: Dictionary = main.welt3.laub[k]
			if main._flat(l.p).distance_to(main._flat(lp.global_position)) < 30.0 and randf() < 0.35:
				blaetter(l.p + Vector3(0, 0.4, 0), main.welt3.boe_dir * 5.0 + Vector3(0, 2.0, 0), 8, 1.6)


## Böe geht los (alle Clients): Laub aus den Kronen über dem Spieler
func boe_los() -> void:
	var lp = main.local_player
	if headless or lp == null or not is_instance_valid(lp) or main.zone_at(lp.global_position) <= 0:
		return
	for i in 4:
		blaetter(lp.global_position + Vector3(randf_range(-8, 8), 7.0, randf_range(-8, 8)), main.welt3.boe_dir * 6.0, 14, 2.5)


## Holzspäne fliegen mit dem Wind (aus main.set_tree_hp, alle Clients)
func treffer(idx: int) -> void:
	if headless or boe() < 0.2 or main.local_player == null:
		return
	var p: Vector3 = main.tree_pos(idx) + Vector3(0, 1.0, 0)
	if main.local_player.global_position.distance_to(p) > 30.0:
		return
	blaetter(p, main.welt3.boe_dir * 7.0 + Vector3(0, 1.5, 0), 12, 1.4, Color(0.92, 0.78, 0.52))


## Blätter oder Späne, die in eine Richtung fliegen
func blaetter(pos: Vector3, vel: Vector3, n: int, dauer: float, farbe := Color(0, 0, 0, 0)) -> void:
	if headless:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = n
	p.lifetime = dauer
	p.explosiveness = 0.85
	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.11)
	var lm := StandardMaterial3D.new()
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.vertex_color_use_as_albedo = true
	qm.material = lm
	p.mesh = qm
	if farbe.a > 0.0:
		p.color = farbe
	else:
		var gr := Gradient.new()
		gr.set_color(0, Color(0.95, 0.6, 0.2))
		gr.set_color(1, Color(0.55, 0.75, 0.25))
		p.color_initial_ramp = gr
	p.direction = vel.normalized() if vel.length() > 0.1 else Vector3.UP
	p.spread = 30.0
	p.initial_velocity_min = vel.length() * 0.6
	p.initial_velocity_max = vel.length() * 1.1
	p.gravity = Vector3(0, -1.5, 0)
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.6
	main.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(dauer + 0.5).timeout.connect(p.queue_free)


# ================================================================ Laub-Sprung

func _sprung(lp: Node3D, delta: float) -> void:
	gelandet_t += delta
	if not lp.is_on_floor():
		luft_t += delta
		fall_v = minf(fall_v, lp.velocity.y)
	else:
		if luft_t > 0.25:
			gelandet_t = 0.0
		luft_t = 0.0
		if gelandet_t > 0.4:
			fall_v = 0.0


## welt3: man ist in einen Laubhaufen gekommen
func laub_rein(p: Vector3) -> void:
	if gelandet_t < 0.35 and fall_v < -3.0:  # von oben reingesprungen
		blaetter(p + Vector3(0, 0.3, 0), Vector3(0, 7.5, 0), 60, 2.6)
		blaetter(p + Vector3(0, 0.3, 0), Vector3(0, 4.0, 0), 30, 2.0, Color(0.85, 0.35, 0.12))
		main.play_sfx("raschel", p, 2.0, 0.8)
		main.float_text(p + Vector3(0, 1.8, 0), "RASCHEL!", Color(1, 0.75, 0.3), 70)
		fall_v = 0.0
	else:
		blaetter(p + Vector3(0, 0.3, 0), Vector3(0, 3.0, 0), 16, 1.6)


# ================================================================ Schlammrutschen, Dreck, Spuren

## welt3: man kommt in ein Schlammloch
func matsch_rein(pp: Vector3) -> void:
	var lp = main.local_player
	var v: Vector3 = lp.velocity
	v.y = 0.0
	if v.length() > 5.0 and lp.is_on_floor():
		rutsch_t = RUTSCH_SEK
		rutsch_dir = v.normalized()
		main.float_text(pp + Vector3(0, 2.0, 0), "RUUUTSCH!", Color(0.75, 0.55, 0.3), 70)
		main.play_sfx("platsch", pp, 2.0, 0.7)
		_matsch_spritzer(pp, 24)
	dreck = minf(1.0, dreck + 0.15)
	spur_rest = 26


func matsch_drin(delta: float) -> void:
	dreck = minf(1.0, dreck + delta * 0.12)
	spur_rest = 26


func matsch_mult(im: bool) -> float:
	if rutsch_t > 0.0:
		return 1.35
	return 0.65 if im else 1.0


func _rutschen(lp: Node3D, delta: float) -> void:
	if rutsch_t <= 0.0:
		return
	rutsch_t -= delta
	lp.push += rutsch_dir * delta * 9.0 * (rutsch_t / RUTSCH_SEK)
	if fmod(rutsch_t, 0.12) < delta:
		_matsch_spritzer(lp.global_position, 6)
	if lp.model:
		lp.model.rotation.x = -0.35 * (rutsch_t / RUTSCH_SEK)  # leicht nach hinten gelehnt, wie auf einer Rutsche
		if rutsch_t <= 0.0:
			lp.model.rotation.x = 0.0


func _matsch_spritzer(p: Vector3, n: int) -> void:
	main.chips(p + Vector3(0, 0.2, 0), Color(0.36, 0.25, 0.14), n)


@rpc("any_peer", "call_local", "unreliable_ordered")
func set_dreck(peer: int, wert: float) -> void:
	if multiplayer.get_remote_sender_id() != 0 and multiplayer.get_remote_sender_id() != peer or not is_finite(wert):
		return
	dreck_von[peer] = clampf(wert, 0.0, 1.0)
	if headless:
		return
	var pl = main._player(peer)
	if pl == null:
		return
	var fl: Array = flecken.get(peer, [])
	if fl.is_empty() or not is_instance_valid(fl[0]):
		fl = []
		var teile: Array = [pl.leg_l, pl.leg_r, pl.leg_l, pl.leg_r, pl.model, pl.model, pl.leg_l, pl.model]
		var orte: Array = [Vector3(0.05, -0.35, -0.12), Vector3(-0.04, -0.42, -0.12), Vector3(-0.06, -0.15, 0.11), Vector3(0.05, -0.2, 0.11),
			Vector3(0.12, 0.85, -0.2), Vector3(-0.15, 0.7, 0.2), Vector3(0.0, -0.5, 0.0), Vector3(0.2, 1.05, -0.18)]
		for i in FLECKEN:
			var m := MeshInstance3D.new()
			m.mesh = main.glb_mesh(w.GLB, "Matschfleck")
			m.position = orte[i]
			m.rotation = Vector3(PI / 2, float(i) * 1.3, 0)
			m.visible = false
			(teile[i] as Node3D).add_child(m)
			fl.append(m)
		flecken[peer] = fl
	var n := int(round(dreck_von[peer] * FLECKEN))
	for i in fl.size():
		(fl[i] as Node3D).visible = i < n


## Fußspuren aller Spieler, die Matsch an den Stiefeln haben
func _spuren(dt: float) -> void:
	if main.players_node == null:
		return
	var jetzt := Time.get_ticks_msec() * 0.001
	for pl in main.players_node.get_children():
		var peer: int = pl.peer_id
		var mein: bool = peer == main._my_id()
		if (mein and spur_rest <= 0) or (not mein and float(dreck_von.get(peer, 0.0)) < 0.2):
			spur_last.erase(peer)
			continue
		if not pl.is_on_floor() and mein:
			continue
		var p: Vector3 = main._flat(pl.global_position)
		var last: Array = spur_last.get(peer, [p, false])
		if p.distance_to(last[0]) < 0.55:
			spur_last[peer] = last
			continue
		var dir: Vector3 = (p - last[0]).normalized()
		var links: bool = not bool(last[1])
		spur_last[peer] = [p, links]
		var sp: Array = spuren[spur_i]
		spur_i = (spur_i + 1) % spuren.size()
		var m: MeshInstance3D = sp[0]
		m.visible = true
		m.global_position = pl.global_position + dir.cross(Vector3.UP) * (0.13 if links else -0.13) + Vector3(0, 0.02, 0)
		m.global_position.y = pl.global_position.y + 0.02
		m.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
		m.scale = Vector3.ONE
		sp[1] = jetzt
		if mein:
			spur_rest -= 1
	for sp in spuren:  # alte Spuren verblassen (werden flacher und kleiner)
		var m: MeshInstance3D = sp[0]
		if m.visible:
			var alt: float = jetzt - float(sp[1])
			if alt > SPUR_ZEIT:
				m.visible = false
			elif alt > SPUR_ZEIT - 4.0:
				m.scale = Vector3.ONE * clampf((SPUR_ZEIT - alt) / 4.0, 0.05, 1.0)


# ================================================================ Waschen

func im_wasser(p: Vector3) -> bool:
	if bach and bach.is_inside_tree():
		var l: Vector3 = bach.global_transform.affine_inverse() * p
		if absf(l.x) < 4.4 and absf(l.z) < 1.5 and l.y < 1.2:
			return true
	var t = main.station_pos.get("teich")
	return t != null and main._flat(p).distance_to(main._flat(t)) < 4.5


func _waschen(lp: Node3D, delta: float) -> void:
	if dreck <= 0.0 or not im_wasser(lp.global_position):
		return
	var vorher := dreck
	dreck = maxf(0.0, dreck - delta * 0.5)
	spur_rest = 0
	wasch_fx_t -= delta
	if wasch_fx_t <= 0.0:
		wasch_fx_t = 0.25
		main.chips(lp.global_position + Vector3(0, 0.6, 0), Color(0.7, 0.88, 1.0), 6)
		main.play_sfx("platsch", lp.global_position, -12.0, randf_range(1.3, 1.6))
	if dreck <= 0.0 and vorher > 0.0:
		main.float_text(lp.global_position + Vector3(0, 2.2, 0), "Blitzsauber!", Color(0.7, 0.95, 1.0), 70)
		req_sauber.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_sauber() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec() * 0.001
	if jetzt < float(wasch_cd.get(s, -999.0)):
		return
	wasch_cd[s] = jetzt + WASCH_CD
	if not main.buffs.has(s):
		main.buffs[s] = {}
	main.buffs[s]["speed"] = maxf(float(main.buffs[s].get("speed", 0.0)), jetzt + 60.0)
	main._send_inv(s)
	main._tell(s, "Frisch gewaschen: 60 Sekunden schneller laufen!")


# ================================================================ Karte

func blick() -> Array:
	if windrad == null:
		return []
	var b := boe()
	var rp: Vector3 = windrad.global_position + Vector3(0, 5.0, 0)
	if w.schaut(rp, 16.0, 0.93):
		var s := "[b]Windrad an der Sägemühle[/b]\nBei Böen dreht es schnell: Holz verkaufen [b]+25 %[/b]."
		s += "\nGerade: " + ("[b][color=#2f7a1f]BÖE! Bonus an[/color][/b]" if b > 0.15 else "[color=#6b4a1e]ruhiger Wind[/color]")
		return [rp + Vector3(1.2, 0, 0), main.icon_tex("st_muehle"), s]
	if main.welt3 and main.welt3.fahne and w.schaut(main.welt3.fahne.global_position + Vector3(0, 4.0, 0), 14.0, 0.93):
		var s2 := "[b]Wetterfahne[/b]\n" + ("[b][color=#2f7a1f]Böe![/color][/b] Bäume fallen 30 % schneller, Späne und Laub fliegen, das Windrad gibt +25 %." if b > 0.15 else "Ruhiger Wind. Alle 1 bis 2 Minuten kommt eine Böe:\nBäume fallen dann schneller, das Windrad gibt +25 %.")
		return [main.welt3.fahne.global_position + Vector3(1.0, 4.0, 0), main.icon_tex("st_muehle"), s2]
	if bach and w.schaut(bach.global_position + Vector3(0, 0.4, 0), 9.0, 0.8):
		var s3 := "[b]Waschbach[/b]\nMatsch vom Schlammrutschen hier abwaschen.\nFrisch gewaschen: [b]60 s schneller laufen[/b]."
		s3 += "\nDein Outfit: " + ("[color=#2f7a1f]sauber[/color]" if dreck <= 0.0 else "[b][color=#7a4a1e]%d %% Matsch[/color][/b]" % int(dreck * 100.0))
		return [bach.global_position + Vector3(0, 1.4, 0), main.icon_tex("st_teich"), s3]
	return []


func sync_neu(id: int) -> void:
	for p in dreck_von:
		set_dreck.rpc_id(id, p, float(dreck_von[p]))


func selbsttest(fails: Array) -> void:
	if absf(wind_dmg() - (1.0 + BOE_DMG * clampf(boe() * 1.4, 0.0, 1.0))) > 0.001:
		fails.append("wind-dmg")
	if matsch_mult(true) != 0.65 and rutsch_t <= 0.0:
		fails.append("matsch-mult")
	var vor: float = float(main.buffs.get(1, {}).get("speed", 0.0))
	wasch_cd.erase(1)
	req_sauber()
	if float(main.buffs.get(1, {}).get("speed", 0.0)) <= vor:
		fails.append("waschen-buff")
