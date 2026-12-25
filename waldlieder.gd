extends "res://spassort.gd"
## Update 198 Waldlieder: Wer im Wald ein Lied lernt (musikanten.gd), trägt die Noten in einem Köcher am Rücken. Kommt man damit zur Bühne,
## fliegt ein Notenblatt an die Leine über dem Konzert-Bogen, und die Band spielt das Lied zum ersten Mal. Danach gehört es zu ihren Liedern:
## in der Notenbahn, bei Wünschen und beim Konzert (bandheld.lieder()). Immer nur ein Blatt auf einmal, mit Pause dazwischen.
## Host entscheidet. Daten: main.prog.waldlied {g: [Zonen in der Reihenfolge, wie sie kamen]}

const GLBW := "waldlieder"
const MU := preload("res://musikanten.gd")
const BS := preload("res://bandsatz.gd")
const DREIER := [2, 6, 8, 10, 17, 20, 21, 22, 23]    # Dreivierteltakt, wie LIEDER in art/musikanten.py
const NAH := 9.5
const PAUSE := 150.0
const FLUG_S := 2.2
const LEINEN := [[-2.55, 5.72], [2.55, 5.72], [-2.55, 5.02], [2.55, 5.02]]     # Mitte je Leine am Bogen
const JE := 7                  # Blätter je Leine, das letzte Viertel hat nur vier
const VORN := -0.3

var b: Node3D
var blaetter := {}             # Zone -> {n, t, von}
var takt := 0.0
var warte := 8.0               # Host: so lange noch bis zum nächsten Blatt
var kommt := []                # Host: [Zone, Name, Zeit bis zum ersten Ton]


func offen() -> bool:
	return alle or "waldlieder" in main.prog.get("spass169", {}).get("da", [])


func bereit() -> bool:
	return fk.musikanten.lieder().size() >= 2


func gebracht() -> Array:
	return main.prog.get("waldlied", {}).get("g", []).map(func(z): return int(z))


## Gelernt, aber die Band kennt es noch nicht
func unterwegs() -> Array:
	var g := gebracht()
	return fk.musikanten.lieder().map(func(z): return int(z)).filter(func(z): return not z in g and fk.musikanten.LEUTE.has(z))


static func titel(z: int) -> String:
	return str(MU.LEUTE[z][5])


## Die Melodie aus dem Wald in einer Lage, die jedes Instrument spielen kann, dazu der Takt. Bass, Akkorde und Trommeln macht bandsatz.gd
static func noten(z: int) -> PackedInt32Array:
	var roh: Array = MU.NOTEN[z]
	var hoch := []
	for i in roh.size() / 3:
		hoch.append(int(roh[i * 3 + 1]))
	hoch.sort()
	var um := 0
	while hoch[hoch.size() / 2] + um < 65:
		um += 12
	while hoch[hoch.size() / 2] + um > 80:
		um -= 12
	var je := 3 if z in DREIER else 4
	var beat: float = 60000.0 / float(MU.BPM[z])
	var out := PackedInt32Array()
	for k in 8 * je:
		out.append_array([BS.META | int(k % je == 0), int(k * beat), int(beat)])
	for i in roh.size() / 3:
		out.append_array([int(roh[i * 3 + 1]) + um, int(roh[i * 3]), int(roh[i * 3 + 2])])
	return out



# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	if not kommt.is_empty():
		kommt[2] -= delta
		if kommt[2] <= 0.0:
			var k := kommt
			kommt = []
			if frei():
				main.play_song_z.rpc(titel(k[0]), main.juke.SATZ.packen(fk.bandheld.BN.laenger(noten(k[0]))), k[1], 0)
		return
	warte -= delta
	if warte > 0.0 or unterwegs().is_empty() or not frei():
		return
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(main.FIRE_POS) < NAH:
			bringen(p)
			return


## Hat die Band gerade Zeit für ein neues Lied?
func frei() -> bool:
	return not main.band_pause() and not fk.konzert.still() and fk.karaoke.phase == "" and not fk.campfest.laeuft() and fk.bandheld.wer.is_empty() and (main.juke.auto or not main.juke.playing)


func bringen(p: Node3D) -> void:
	var z: int = unterwegs()[0]
	main.prog["waldlied"] = {"g": gebracht() + [z]}
	warte = PAUSE
	kommt = [z, p.player_name, FLUG_S + 0.8]
	main.sync_prog.rpc(main.prog)
	flug.rpc(z, p.global_position + Vector3(0, 1.4, 0))
	main._send_team(0, "%s bringt der Band ein Lied aus dem Wald: \"%s\". Jetzt kann sie es auch!" % [p.player_name, titel(z)])


# ---------------------------------------------------------------- Alle Rechner

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.juke == null or not offen():
		return
	takt += delta
	if takt >= 0.5:
		if multiplayer.is_server():
			_host(takt)
		takt = 0.0
		if not headless:
			_koecher()
			_leine()
	if headless or b == null or main.local_player == null or main.local_player.global_position.distance_to(b.global_position) > 60.0:
		return
	_bewegen(delta)


## Jeder trägt den Köcher, solange die Band noch ein Lied nicht kennt
func _koecher() -> void:
	var an := not unterwegs().is_empty()
	for p in main.players_node.get_children():
		if p.model == null:
			continue
		var k: Node3D = p.model.get_node_or_null("Notenkoecher")
		if k == null and an:
			k = fk.teil(p.model, GLBW, "Notenkoecher", Vector3(0.42, 0.62, 0.5))
			k.name = "Notenkoecher"
			k.rotation = Vector3(0.1, PI, -0.28)
			k.visibility_range_end = 60.0
		elif k and not an:
			p.model.remove_child(k)
			k.queue_free()


static func platz_von(i: int) -> Vector3:
	var l: Array = LEINEN[i / JE]
	var q := (i % JE + 0.5) / JE
	return Vector3(l[0] - 1.5 + 3.0 * q, l[1] - 0.32 * q * (1.0 - q), VORN)


func _leine() -> void:
	var g := gebracht()
	if g.is_empty():
		return
	if b == null or not is_instance_valid(b):
		b = fk.konzert.bogen_knoten()
		if b == null:
			return
		blaetter.clear()
		for x in [-4.05, -1.05, 1.05, 4.05]:
			fk.teil(b, GLBW, "NotenPfosten", Vector3(x, 3.57, VORN + 0.06)).visibility_range_end = 90.0
		for l in LEINEN:
			fk.teil(b, GLBW, "NotenLeine", Vector3(l[0], l[1], VORN)).visibility_range_end = 60.0
	for i in g.size():
		if not blaetter.has(g[i]):
			_blatt(g[i], i)


func _blatt(z: int, i: int) -> void:
	var n := Node3D.new()
	b.add_child(n)
	n.position = platz_von(i)
	fk.teil(n, GLBW, "NotenBlatt", Vector3.ZERO).visibility_range_end = 60.0
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	mi.mesh = q
	var s := StandardMaterial3D.new()
	s.albedo_texture = main.icon_tex("lied_w%d" % z)
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = s
	mi.position = Vector3(0, -0.2, -0.016)
	mi.rotation.y = PI
	mi.visibility_range_end = 45.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	blaetter[z] = {"n": n, "t": 99.0, "von": Vector3.ZERO, "hin": n.position, "i": i, "titel": titel(z)}


## Ein Blatt fliegt vom Rücken an die Leine
@rpc("authority", "call_local", "reliable")
func flug(z: int, von: Vector3) -> void:
	if headless or not MU.LEUTE.has(z):
		return
	if not z in gebracht():
		main.prog["waldlied"] = {"g": gebracht() + [z]}
	if blaetter.has(z):
		return
	_leine()
	if not blaetter.has(z):
		return
	var e: Dictionary = blaetter[z]
	e.t = 0.0
	e.von = b.to_local(von)
	e.n.position = e.von
	main.play_sfx("papier", von, 0.0, 1.0)


func _bewegen(delta: float) -> void:
	var jetzt := Time.get_ticks_msec() / 1000.0
	var spielt: String = main.juke.title if main.juke.playing and main.juke.jetzt() > 0.0 else ""
	for z in blaetter:
		var e: Dictionary = blaetter[z]
		if e.t < FLUG_S:
			e.t += delta
			var t: float = clampf(e.t / FLUG_S, 0.0, 1.0)
			var s := smoothstep(0.0, 1.0, t)
			e.n.position = e.von.lerp(e.hin, s) + Vector3(sin(t * 9.0) * 0.6 * (1.0 - t), sin(t * PI) * 1.8, -sin(t * PI) * 0.8)
			e.n.rotation = Vector3(sin(t * 12.0) * 0.6, t * TAU * 2.0, cos(t * 10.0) * 0.4) * (1.0 if t < 1.0 else 0.0)
			e.n.scale = Vector3.ONE * (1.0 + 0.9 * sin(t * PI))
			if t >= 1.0:
				main.confetti_at(e.n.global_position)
				main.play_sfx("funkeln", e.n.global_position, -2.0)
		else:
			var an: bool = e.titel == spielt
			e.n.rotation.x = 0.13 * sin(jetzt * 1.7 + e.i * 0.8) + (0.25 * sin(jetzt * 9.0) if an else 0.0)
			e.n.scale = Vector3.ONE * (1.25 + 0.1 * sin(jetzt * 9.0) if an else 1.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("waldlied"), main.prog.get("lieder"), warte, kommt, main.local_player.global_position]
	main.prog["lieder"] = [3, 7]
	main.prog.erase("waldlied")
	var vorher: int = fk.bandheld.lieder().size()
	main.local_player.global_position = main.FIRE_POS + Vector3(2, 0.2, 5)
	var war: bool = main.juke.playing
	if war:
		main.juke.stop()
	if frei():
		warte = 0.0
		_host(0.1)
		if gebracht() != [3] or unterwegs() != [7]:
			f.append("waldlieder bringt falsch %s" % str(gebracht()))
		kommt = []
		_host(1.0)
		if gebracht().size() != 1:
			f.append("waldlieder zwei Lieder auf einmal")
		var l: Array = fk.bandheld.lieder()
		if l.size() != vorher + 1 or l[-1] != titel(3) or fk.bandheld._noten(l.size() - 1) != noten(3) or fk.bandheld.lied_bild(l[-1]) != "lied_w3":
			f.append("waldlieder nicht bei der Band")
	else:
		print("WALDLIEDER: Band hatte keine Zeit, Bringen nicht geprüft")
	for z in range(1, 26):
		if main.icon_tex("lied_w%d" % z) == null or platz_von(z - 1).y < 4.6:
			f.append("waldlieder Bild %d" % z)
	for a in [["waldlied", alt[0]], ["lieder", alt[1]]]:
		if a[1] == null:
			main.prog.erase(a[0])
		else:
			main.prog[a[0]] = a[1]
	warte = alt[2]
	kommt = alt[3]
	main.local_player.global_position = alt[4]
	return f


func posen() -> void:
	main.shot_posen.append(["waldlied", func():
		main.day_time = 0.42
		main.prog["lieder"] = range(1, 26)
		main.prog["waldlied"] = {"g": range(1, 20)}
		warte = 999.0
		main._pose(main.FIRE_POS + Vector3(-1.0, 0.2, 3.2), main.FIRE_POS + Vector3(8.3, 3.4, 0), 0.0)
		var p: Node3D = main._spawn_player(2)
		p.player_name = "Mia"
		p.global_position = main.FIRE_POS + Vector3(1.4, 0, 2.6)
		p.target_pos = p.global_position
		p.model.rotation.y = -PI / 2 - 0.3
		takt = 1.0
		await get_tree().create_timer(1.5).timeout
		main.prog["waldlied"] = {"g": range(1, 21)}
		flug(20, p.global_position + Vector3(0, 1.4, 0))
		await get_tree().create_timer(1.0).timeout])
