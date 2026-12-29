extends "res://grosstier.gd"
## Runde 215: der Wummbo. So groß wie ein Haus, so sanft wie ein Kissen. Er zieht durch den Wald, auf dem Rücken wachsen Bäume, in den Fußspuren blühen Blumen.
## Man klettert hinauf und reist mit, vier Leute haben Platz. Am Ende der Strecke legt er sich hin: Dann kraulen ihn alle hinterm Ohr, bis sein Hinterbein
## zuckt und die Früchte von seinen Bäumen purzeln. Jeden Camp-Tag nimmt er einen anderen Weg.
## Der Host zählt. Daten: main.prog.wummbo {n: wie oft gekrault}

const PLATZ := AABB(Vector3(-3.0, 0, -7.0), Vector3(6.0, 8.6, 13.0))
const TIEF := 2.0             # so weit sinkt er beim Hinlegen
const KRAUL := 12
const SPUREN := 20
const HALLO := ["Wummmm.", "Wummmbo?", "Wumm. Wumm. Wummm.", "Wuuummmmbooo."]
const MAG := ["Wummmmmm ...", "Wumm! Wumm! Da! Genau da!", "Wuuuuuhhhmmmm ...", "Schnurrwummmm ..."]

var kopf: Node3D
var lid: Node3D
var schwanz: Node3D
var leib: Node3D
var beine: Array = []
var spuren: MultiMesh
var spur_n := 0
var spur_da: Array = []       # [Ort, uhr]
var fuss := 0
var liegt := 0.0              # 0 steht, 1 liegt
var kratz := 0                # Host und Bild
var wohl := 0.0
var gruss := false
var kopf_s: CollisionShape3D


func _init() -> void:
	ab = 5
	bis_zone = 9
	frei = 5.0
	tempo = 0.9
	rast = 55.0
	vorn = 6.2
	box = AABB(Vector3(-1.45, 5.7, -1.7), Vector3(2.9, 3.4, 4.0))


func aufbau() -> void:
	gt("WuLeib")
	kopf = gelenk(Vector3(0, 4.5, -3.7))
	gt("WuKopf", Vector3.ZERO, kopf)
	lid = gt("WuLid", Vector3.ZERO, kopf)
	schwanz = gt("WuSchwanz", Vector3(0, 4.4, 4.0))
	beine = []
	for x in [-1.45, 1.45]:
		for z in [-2.2, 2.3]:
			beine.append(gt("WuBein", Vector3(x, 3.0, z)))
	fk.kollision(drin, [[Vector3(4.1, 2.6, 7.0), Vector3(0, 4.45, 0)], [Vector3(2.7, 0.14, 3.6), Vector3(0, 6.02, 0.3)], [Vector3(0.08, 0.9, 3.5), Vector3(1.36, 6.4, 0.3)], [Vector3(0.08, 0.9, 3.5), Vector3(-1.36, 6.4, 0.3)]])
	for b in beine:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.6
		c.height = 3.0
		cs.shape = c
		cs.position = Vector3(0, -1.5, 0)
		sb.add_child(cs)
		b.add_child(sb)
	spuren = MultiMesh.new()
	spuren.transform_format = MultiMesh.TRANSFORM_3D
	spuren.mesh = main.glb_mesh(TGLB, "WuBlume")
	spuren.instance_count = SPUREN
	for i in SPUREN:
		spuren.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
	spur_da = []
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = spuren
	mi.material_override = main.zonen.blick_stoff
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	drin.add_child(mi)
	mi.global_transform = Transform3D(Basis.IDENTITY, bei_m(s))
	spuren.set_meta("mitte", bei_m(s))
	kratz = 0


func hoehe() -> float:
	return -TIEF * liegt + absf(sin(schritt * 0.7)) * 0.12 * (1.0 - liegt)


func ruht() -> bool:
	return pause > 5.0


func _lauf(delta: float) -> void:
	liegt = move_toward(liegt, 1.0 if ruht() else 0.0, delta * 0.4)
	if liegt > 0.02 and not ruht():   # erst ganz aufstehen, dann losgehen
		pause = maxf(pause, 0.3)
	super(delta)
	# wer darunter steht, wenn er sich hinlegt, wird sanft zur Seite geschoben
	if drin and liegt > 0.02 and liegt < 1.0 and main.local_player.ride_t < 0.0:
		var l: Vector3 = node.global_transform.affine_inverse() * main.local_player.global_position
		if absf(l.x) < 2.7 and absf(l.z) < 4.3 and main.local_player.global_position.y < 2.0:
			main.local_player.push = node.global_basis * Vector3(signf(l.x + 0.01) * 5.0, 0, 0)


func bild(delta: float) -> void:
	if not fk.nah(node, 60.0):
		return
	wohl = maxf(0.0, wohl - delta)
	if not gruss and fk.nah(node, 16.0):
		gruss = true
		sagen(HALLO[randi() % HALLO.size()], Vector3(0, 8.0, -5.4), 4.0)
		main.play_sfx("sz_wal", node.global_position, -2.0, 0.6)
	elif gruss and not fk.nah(node, 45.0):
		gruss = false
	var geht := not steht
	for i in 4:
		var ph := schritt * 0.7 * 2.0 + (PI if i in [1, 2] else 0.0)
		var lauf_: float = sin(ph) * 0.3 if geht else 0.0
		# beim Liegen strecken sich die Vorderbeine nach vorn, die Hinterbeine nach hinten
		var leg: float = 1.25 if i % 2 == 0 else -1.25
		if i == 3 and wohl > 0.0 and liegt > 0.8:
			leg += 0.3 * sin(uhr * 24.0)
		beine[i].rotation.x = lerpf(lauf_, leg, liegt)
		beine[i].position.y = 3.0 + (maxf(0.0, cos(ph)) * 0.22 if geht else 0.0)
	var an: bool = wohl > 0.0
	kopf.position.y = 4.5 - 0.35 * liegt
	kopf.rotation.x = lerpf(kopf.rotation.x, (-0.18 if liegt > 0.5 else 0.05 * sin(schritt * 0.7)) + (0.06 * sin(uhr * 3.0) if an else 0.0), minf(1.0, delta * 3.0))
	kopf.rotation.z = lerpf(kopf.rotation.z, 0.22 if an else 0.03 * sin(uhr * 0.6), minf(1.0, delta * 3.0))
	kopf.rotation.y = 0.12 * sin(uhr * 0.35) * (1.0 - liegt)
	lid.visible = an or fmod(uhr, 5.2) < 0.2 or (liegt > 0.9 and kratz == 0 and fmod(uhr, 9.0) < 5.0)
	schwanz.rotation.y = (0.5 * sin(uhr * 7.0) if an else 0.25 * sin(uhr * 1.1))
	if geht and int(schritt * 1.4 / PI) != fuss:
		fuss = int(schritt * 1.4 / PI)
		_stapf()
	_blumen()


## Ein Schritt: dumpf, die Erde bebt ein kleines bisschen, und im Abdruck wachsen Blumen
func _stapf() -> void:
	var x: float = -1.45 if fuss % 2 else 1.45
	var w: Vector3 = node.global_transform * Vector3(x, 0, 2.3)
	w.y = 0.02
	main.play_sfx("bumm", w, -9.0, 0.6)
	if not main.mobile:
		main.chips(w + Vector3(0, 0.1, 0), Color(0.45, 0.55, 0.28), 6)
	if main.local_player.is_on_floor() and main.local_player.global_position.distance_to(w) < 11.0:
		main.local_player.shake(0.05)
	if spur_da.size() < SPUREN:
		spur_da.append([w, uhr])
	else:
		spur_da[spur_n % SPUREN] = [w, uhr]
	spur_n += 1


func _blumen() -> void:
	var m: Vector3 = spuren.get_meta("mitte")
	for i in spur_da.size():
		var alt: float = uhr - spur_da[i][1]
		if alt > 3.0 and alt < 40.0 or alt > 45.0:   # steht still oder ist längst verblüht
			continue
		var g := smoothstep(0.6, 2.8, alt) * (1.0 - smoothstep(40.0, 44.0, alt))
		spuren.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * maxf(0.001, g)), spur_da[i][0] - m))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_kraul() -> void:
	var id: int = main._sender()
	if darf(id, 13.0) and ruht():
		kraulen(id)


func kraulen(id: int) -> void:
	kratz += 1
	var fertig := kratz >= KRAUL
	kraul_fx.rpc(kratz, randi() % MAG.size())
	if not fertig:
		return
	kratz = 0
	pause = 5.5   # frisch gekrault steht er auf und zieht weiter
	var d: Dictionary = main.prog.get("wummbo", {}).duplicate()
	d["n"] = int(d.get("n", 0)) + 1
	main.prog["wummbo"] = d
	main.sync_prog.rpc(main.prog)
	_senden()
	for p in main.players_node.get_children():
		if p.global_position.distance_to(bei_m(s)) < 16.0 and fk.heute_frei(p.peer_id, "wummbo", 1):
			fk.heute_plus(p.peer_id, "wummbo")
			var g: float = fk.preis(5.0)
			main.money += g
			main._give(p.peer_id, "banane", 3)
			main._give(p.peer_id, "kokos", 1)
			main._tell(p.peer_id, "Vom Rücken des Wummbo ist Obst für dich gepurzelt. +%s Geld, 3 Bananen, 1 Kokosnuss" % main.fmt(g))
	if int(d.n) in [1, 10]:
		main._send_team(0, "%s hat den Wummbo gekrault, bis sein Bein gezuckt hat." % main._pname(id) if int(d.n) == 1 else "Zehnmal gekrault! Der Wummbo kennt euch jetzt am Schritt.")


@rpc("authority", "call_local", "reliable")
func kraul_fx(n: int, satz: int) -> void:
	kratz = n
	wohl = 2.2
	if drin == null:
		return
	var k: Vector3 = kopf.global_transform * Vector3(0, 1.4, -1.0)
	main.play_sfx("schnurr", k, 1.0, 0.45)
	main.chips(k, Color(1.0, 0.5, 0.62), 8)
	if n < KRAUL:
		if n % 3 == 1:
			sagen(MAG[satz], Vector3(0, 7.6, -5.4), 2.5)
		return
	kratz = 0
	wohl = 5.0
	sagen("WUMMBOOOOO!", Vector3(0, 7.6, -5.4), 4.0)
	main.play_sfx("sz_wal", k, 3.0, 0.8)
	main.play_sfx("fanfare", k, -4.0)
	main.confetti_at(k + Vector3(0, 2, 0))
	for i in 5 if main.mobile else 10:
		var tx := Sprite3D.new()
		tx.texture = main.icon_tex("item_banane" if i % 2 else "item_kokos")
		tx.pixel_size = 0.5 / maxf(tx.texture.get_width(), 1.0)
		tx.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		main.add_child(tx)
		var von: Vector3 = node.global_transform * Vector3(randf_range(-1.2, 1.2), 7.4, randf_range(-1.0, 3.2))
		var w := TAU * i / 10.0
		bogen(tx, von, main._flat(von) + Vector3(cos(w) * 3.6, 0.25, sin(w) * 3.6), 2.0 + 0.2 * i, 1.0 + 0.06 * i)
		wegwerfen(tx, 4.0)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if drin == null or main.local_player == null or main.local_player.ride_t >= 0.0 or not fk.nah(node, 12.0) or ist_oben(main.local_player.global_position):
		return []
	if ruht() and liegt > 0.8 and fk.schaut(kopf.global_transform * Vector3(0, 0.4, -1.4), 5.0, 0.6):
		return ["kraul"]
	var l: Vector3 = node.global_transform.affine_inverse() * main.local_player.global_position
	return ["auf"] if absf(l.x) < 5.0 and absf(l.z) < 4.6 and fk.schaut(node.global_transform * Vector3(0, 4.0 if liegt < 0.5 else 3.6, clampf(l.z, -2.5, 2.5)), 5.4, 0.55) else []


func prompt(t: Array) -> String:
	return "[E] Den Wummbo hinterm Ohr kraulen (%d von %d)" % [kratz, KRAUL] if t[0] == "kraul" else "[E] Auf den Wummbo klettern"


func use(t: Array) -> void:
	if t[0] == "auf":
		hoch(Vector3(0, 6.25, 0.4))
	else:
		req_kraul.rpc_id(1)


func tier_liste() -> Array:
	return [["wummbo", drin, 7.0, "riese", "Der Wummbo", kopf]] if drin else []


func tier_von(t: Array) -> String:
	return "wummbo" if t[0] == "kraul" else ""


func selbsttest() -> Array:
	var f := probe_pfad()
	var alt := probe_weg()
	var merk := [main.money, main.prog.get("wummbo", {}).duplicate(), main.inv.duplicate(true), main.prog.get("tag_limit"), main.local_player.global_position]
	main.local_player.global_position = hier_x() * Vector3(0, 6.2, 0.4)
	for i in 100:
		_physics_process(0.1)
		bild(0.1)
	if s < 6.0:
		f.append("wummbo läuft nicht: %.1f m" % s)
	if main.local_player.global_position.distance_to(hier_x() * Vector3(0, 6.2, 0.4)) > 0.6:
		f.append("wummbo nimmt niemanden mit")
	s = ende()
	pause = rast
	for i in 40:
		_physics_process(0.1)
		bild(0.1)
	if liegt < 0.99:
		f.append("wummbo legt sich nicht hin")
	main.prog.erase("tag_limit")
	main.local_player.global_position = bei_m(s)
	for i in KRAUL:
		kraulen(1)
	if fk.heute_n(1, "wummbo") != 1 or kratz != 0 or ruht() and pause > 6.0:
		f.append("wummbo: kraulen zählt nicht")
	for i in 80:
		_physics_process(0.1)
	if liegt > 0.0:
		f.append("wummbo steht nicht auf")
	main.money = merk[0]
	main.prog["wummbo"] = merk[1]
	main.inv = merk[2]
	main.prog.erase("tag_limit")
	if merk[3] != null:
		main.prog["tag_limit"] = merk[3]
	main.local_player.global_position = merk[4]
	probe_ende(alt)
	return f


func posen() -> void:
	foto_da("wummbo", Vector3(8.5, 0.0, -13.0), Vector3(0, 0, -1.0), 0.45, Callable(), 0.12)
	foto_da("wummbo_oben", Vector3(0, 6.2, 1.8), Vector3(0, 6.2, -8.0), 0.45, func(): main.local_player.global_position = hier_x() * Vector3(0, 6.2, 1.6))
	foto_da("wummbo_liegt", Vector3(4.6, 0.0, -9.6), Vector3(0, 0, -3.5), 0.45, func():
		pause = 40.0
		await get_tree().create_timer(3.5).timeout
		kraul_fx(4, 1)
		await get_tree().create_timer(0.7).timeout, 0.08)
