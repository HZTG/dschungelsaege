extends Node
## Update 159 Feste im Camp. Groß nur bei Wichtigem (jede fünfte neue Zone, Mega-Baum gefällt): Feuerwerk überm Platz, die Band spielt,
## drei Affen machen Musik mit, alle Tänzer kommen (campmusik.gd) und die Holzfäller am Feuer tanzen auch.
## Sonst klein: ein kurzer Applaus mit drei Raketen. Andere Module: main.funktionen.campfest.feiern("Titel", gross) auf dem Host.

const FIGUREN := preload("res://figuren.gd")
const GROSS_S := 50.0
const KLEIN_S := 14.0
const RAKETE_S := 2.4
const PLATZ := AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
const AFFEN := [[Vector3(-6.0, 0, -4.6), "spass", "Trommel"], [Vector3(-4.4, 0, -5.3), "spass", "IBanjo"], [Vector3(-2.8, 0, -5.9), "spass", "Trommel"]]

var main: Node
var fk: Node
var node: Node3D = null
var headless := DisplayServer.get_name() == "headless"
var gross := false
var rest := 0.0
var rakete := 0.0
var tanz_t := 0.0
var affen: Array = []
var lichter: Array = []
var zone_alt := -1          # Host: höchste Zone, die schon gefeiert ist
var won_alt := false
var warte := 6.0            # erst wenn der Spielstand da ist


func bauen() -> void:
	pass


func laeuft() -> bool:
	return rest > 0.0


## Host: ein Fest ansagen. Läuft schon ein großes, bleibt es dabei
func feiern(titel: String, g: bool) -> void:
	if not multiplayer.is_server() or (laeuft() and gross and not g):
		return
	los.rpc(titel, g)
	if g and not main.band_pause() and (not main.juke.playing or main.juke.auto):
		var lied: Dictionary = main.juke.SONGS[7]  # Alle hüpfen, Baum fällt
		main.play_song_z.rpc(lied.t, main.juke.SATZ.packen(main.juke.text_notes(lied.n, lied.bpm)), "Fritz", 0)


## Wer mitten im Fest dazukommt, feiert den Rest mit
func an_neuen(id: int) -> void:
	if laeuft():
		schon_da.rpc_id(id, gross, rest)


@rpc("authority", "reliable")
func schon_da(g: bool, sek: float) -> void:
	gross = g
	rest = sek


@rpc("authority", "call_local", "reliable")
func los(titel: String, g: bool) -> void:
	gross = g
	rest = GROSS_S if g else KLEIN_S
	rakete = 0.0
	tanz_t = 0.0
	if headless:
		return
	main.notify_local((tr("Großes Fest am Lagerfeuer!") if g else tr("Applaus im Camp!")) + " " + tr(titel))
	main.play_sfx("applaus", main.FIRE_POS + Vector3(0, 1.5, 0), 2.0)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		_host(delta)
	if rest <= 0.0:
		return
	rest -= delta
	if headless:
		return
	var feuer: Vector3 = main._flat(main.FIRE_POS)
	var nah: bool = main.local_player != null and main.local_player.global_position.distance_to(feuer) < 130.0
	if rest <= 0.0:
		_aufraeumen()
		return
	rakete -= delta
	if rakete <= 0.0 and nah:
		rakete = RAKETE_S if gross else KLEIN_S / 3.0
		var a := randf() * TAU
		main._firework_launch(feuer + Vector3(cos(a), 0, sin(a)) * randf_range(16.0, 26.0))
	if not gross or not nah:
		return
	if affen.is_empty():
		_affen_bauen(feuer)
	var p: float = main.juke.puls()
	for k in affen.size():
		var f: Dictionary = affen[k]
		var s := sin(p * PI + k)
		f.k.position.y = absf(s) * 0.14
		f.k.rotation.z = s * 0.1
		f.arm_l.rotation.x = 1.1 + 0.5 * s
		f.arm_r.rotation.x = 1.1 - 0.5 * s
		f.kopf.rotation.z = s * 0.2
	for k in lichter.size():
		(lichter[k] as OmniLight3D).light_color = Color.from_hsv(fposmod(p * 0.125 + k / 3.0, 1.0), 0.65, 1.0)
	tanz_t -= delta
	if tanz_t <= 0.0:  # wer am Feuer steht, tanzt mit (sieht jeder Rechner gleich)
		tanz_t = 6.0
		for pl in main.players_node.get_children():
			if pl.global_position.distance_to(feuer) < 17.0 and pl.emote_t <= 0.0:
				pl.emote_kind = ["tanz", "polka"][absi(int(pl.peer_id)) % 2]
				pl.emote_t = 5.0


func _affen_bauen(feuer: Vector3) -> void:
	for a in AFFEN:
		var o: Vector3 = feuer + a[0]
		var d: Vector3 = feuer + Vector3(-5.0, 0, -0.5) - o
		var f := FIGUREN.bauen(main, main, "affe", o, atan2(-d.x, -d.z), 0, "Hut_spaeher")
		f.n.set_meta("darf_rein", true)
		if a[2] == "Trommel":
			fk.teil(f.n, a[1], a[2], Vector3(0, 0, -0.62), 0.0, 0.7)
		else:
			fk.teil(f.k, a[1], a[2], Vector3(0.08, 0.84, -0.4), 0.0, 0.8).rotation.z = PI - 0.38
		f.n.scale = Vector3.ONE * 0.01
		f.n.create_tween().tween_property(f.n, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		main.chips(o + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 12)
		affen.append(f)
	for k in 3:
		var l := OmniLight3D.new()
		l.position = feuer + Vector3(-8.0, 3.2, -1.0) + Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0)) * 3.0
		l.omni_range = 7.0
		l.light_energy = 1.6
		main.add_child(l)
		lichter.append(l)


func _aufraeumen() -> void:
	for f in affen:
		main.chips(f.n.position + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 10)
		f.n.queue_free()
	for l in lichter:
		l.queue_free()
	affen.clear()
	lichter.clear()


## Neue Zone oder Mega-Baum? Beim Laden wird nur gemerkt, nicht gefeiert
func _host(delta: float) -> void:
	if warte > 0.0:
		warte -= delta
		zone_alt = main.unlocked_zone
		won_alt = main.won
		return
	var z: int = main.unlocked_zone
	if z == zone_alt + 1 and z <= main.MAX_ZONE:
		feiern("Die Zone %s ist offen!" % main.ZONES[z].name, z % 5 == 0)
	zone_alt = z
	if main.won and not won_alt:
		feiern("Der Mega-Baum ist gefallen!", true)
	won_alt = main.won


func target(_p: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func fill() -> void:
	pass


func selbsttest() -> Array:
	var f := []
	var uz: int = main.unlocked_zone
	warte = 0.0
	rest = 0.0
	main.unlocked_zone = 4
	zone_alt = 4
	won_alt = main.won
	_host(0.0)
	if laeuft():
		f.append("campfest ohne Grund")
	main.unlocked_zone = 5
	_host(0.0)
	if not laeuft() or not gross:
		f.append("campfest groß bei Zone 5")
	feiern("klein", false)
	if not gross:
		f.append("campfest: kleines unterbricht großes")
	rest = 0.0
	main.unlocked_zone = 6
	_host(0.0)
	if not laeuft() or gross:
		f.append("campfest klein bei Zone 6")
	rest = 0.0
	main.unlocked_zone = uz
	zone_alt = uz
	main.juke.stop()
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	var feuer: Vector3 = ma._flat(ma.FIRE_POS)
	ma.shot_posen.append(["fest_gross", func():
		ma.day_time = 0.86
		feiern("Der Mega-Baum ist gefallen!", true)
		ma._pose(feuer + Vector3(-1.6, 0.4, 6.8), feuer + Vector3(-6.5, 1.6, -3.0), 0.02)
		await get_tree().create_timer(10.0).timeout])
	for nm in ["tag", "nacht"]:   # Update 200: Raketen über der Band, die Farben müssen zu sehen sein
		ma.shot_posen.append(["fest_rakete_" + nm, func():
			_aufraeumen()
			rest = 0.0
			ma.day_time = 0.45 if nm == "tag" else 0.95
			fk.konzert._kamera(feuer + Vector3(-15.0, 2.2, 0), feuer + Vector3(12.0, 17.0, 0))
			seed(5)
			for i in 3:
				ma._firework_launch(feuer + Vector3(22.0, 0, (i - 1) * 12.0))
			await get_tree().create_timer(2.6).timeout])
