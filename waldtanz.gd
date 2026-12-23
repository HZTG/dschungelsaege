extends "res://spassort.gd"
## Update 170 "Der Wald tanzt": Spielt jemand richtig gut mit der Band (Kombo ab 10, gutes Karaoke, Konzert, großes Fest), wippen alle Bäume
## rund um die Bühne im Takt mit, Stamm und Krone zusammen (shaders/tanz.gdshaderinc). Je besser, desto weiter biegen sie sich.
## Der Host misst, alle sehen dasselbe. Kein eigener Ort im Camp.

const AB_KOMBO := 10
const VOLL_KOMBO := 24
const PLATZ := AABB(Vector3.ZERO, Vector3.ZERO)

var soll := 0.0            # vom Host: so stark tanzt der Wald
var ist := 0.0
var acc := 0.0
var gemeldet_ := false      # heute schon gesagt
var probe := -1.0          # nur für Bilder
var probe_takt := -1.0


func offen() -> bool:
	return true


## Host: 0 bis 1
func guete() -> float:
	if main.juke == null or not main.juke.playing or main.band_pause():
		return 0.0
	var k := 0
	for p in fk.campmusik.kombo:
		k = maxi(k, int(fk.campmusik.kombo[p][0]))
	var g := clampf(0.45 + 0.55 * (k - AB_KOMBO) / float(VOLL_KOMBO - AB_KOMBO), 0.45, 1.0) if k >= AB_KOMBO else 0.0
	if fk.campfest.laeuft() and fk.campfest.gross:
		g = maxf(g, 0.6)
	if fk.get("konzert"):
		g = maxf(g, fk.konzert.wald())
	return g


@rpc("authority", "call_local", "reliable")
func wippen(g: float) -> void:
	soll = clampf(g, 0.0, 1.0)
	if soll > 0.0 and not gemeldet_ and main.in_game and not headless and main.local_player and main.local_player.global_position.distance_to(mitte()) < 60.0:
		gemeldet_ = true
		main.notify_local("Schau mal hoch: Der Wald tanzt mit!")


func mitte() -> Vector3:
	return main._flat(main.dorf.anker_xf().origin) if main.dorf else main._flat(main.FIRE_POS)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.juke == null:
		return
	if multiplayer.is_server():
		acc += delta
		if acc > 1.0:
			acc = 0.0
			var g := guete() if probe < 0.0 else probe
			if absf(g - soll) > 0.04 or (g == 0.0 and soll > 0.0):
				wippen.rpc(g)
	if headless or main.leaf_shader == null or ist == 0.0 and soll == 0.0:
		return
	ist = move_toward(ist, soll, delta * 0.4)  # der Wald kommt langsam in Schwung
	var m := mitte()
	for s in [main.leaf_shader, main.bark_shader]:
		s.set_shader_parameter("tanz", ist)
		s.set_shader_parameter("takt", fposmod(main.juke.puls(), 2048.0) if probe_takt < 0.0 else probe_takt)
		s.set_shader_parameter("tanz_mitte", Vector2(m.x, m.z))


func an_neuen(id: int) -> void:
	if soll > 0.0:
		wippen.rpc_id(id, soll)


func selbsttest() -> Array:
	var f := []
	if guete() != 0.0 and not main.juke.playing:
		f.append("waldtanz tanzt ohne Musik")
	var war: Dictionary = fk.campmusik.kombo.duplicate()
	var lief: bool = main.juke.playing
	var pause = main.prog.get("bandpause", false)
	main.prog["bandpause"] = false
	main.juke.playing = true
	fk.campmusik.kombo = {1: [AB_KOMBO - 1, 0]}
	var a := guete()
	fk.campmusik.kombo = {1: [AB_KOMBO, 0]}
	var b := guete()
	fk.campmusik.kombo = {1: [40, 0]}
	var c := guete()
	main.juke.playing = lief
	main.prog["bandpause"] = pause
	fk.campmusik.kombo = war
	if a != 0.0 or b < 0.4 or c != 1.0:
		f.append("waldtanz Güte %.2f %.2f %.2f" % [a, b, c])
	return f


func posen() -> void:
	var ma = main
	for k in 2:
		ma.shot_posen.append(["wt_%d" % k, func():
			ma.day_time = 0.5
			if k == 0:
				var l: Dictionary = ma.juke.SONGS[2]
				ma.play_song_z.rpc(l.t, ma.juke.SATZ.packen(ma.juke.text_notes(l.n, l.bpm)), "Adrian", 0)
			probe = 1.0
			var c: Camera3D = ma.get_node_or_null("WtKamera")
			if c == null:
				c = Camera3D.new()
				c.name = "WtKamera"
				ma.add_child(c)
			c.global_position = mitte() + Vector3(-52, 7.0, -40)
			c.look_at(mitte() + Vector3(-92, 6.0, -72))
			c.make_current()
			probe_takt = 0.5 + k
			await get_tree().create_timer(4.0 if k == 0 else 0.3).timeout
			if k == 1:
				probe = -1.0
				probe_takt = -1.0])
