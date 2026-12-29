extends "res://leute215.gd"
## Zita und Zora: Zwei Fledermäuse, die bei Regen mit einem großen Blatt angeflogen kommen, es als Schirm über dich halten
## und dabei über alle im Camp tratschen (über Bäume, das Huhn, den Flohzirkus, das Eichhörnchen und deine Freunde).
## [E] nach oben = ein Gerücht weitererzählen. Jeder, der es weitererzählt, macht es größer, bis es platzt. Dann beginnt ein neues.
## Jeder Rechner zeigt sie über dem eigenen Spieler und über Freunden in der Nähe; nur das Gerücht kommt vom Host.

const FERN := 22.0
const HOCH := 2.95
## Ein Gerücht wächst mit jedem Weitererzählen. %s = Name
const GERUECHTE := [
	["%s redet mit Bäumen.", "%s hat einen Baum zum Geburtstag eingeladen.", "%s sucht schon Ringe aus. Jahresringe!", "%s heiratet am Samstag eine Eiche!", "Die Eiche sagt, sie kennt %s überhaupt nicht."],
	["%s hat gestern geniest.", "%s hat so laut geniest, dass ein Ast abfiel.", "%s hat einen ganzen Wald umgeniest!", "%s fällt Bäume nur noch mit der Nase!", "Es war gar nicht %s. Es war das Kapi."],
	["%s hat nur eine Socke an.", "%s teilt sich die andere Socke mit einem Affen.", "%s und der Affe haben eine Socken-Bande gegründet!", "%s regiert die ganze Unterwelt der Socken!", "%s hat die Socke gefunden. Sie war im Stiefel."],
	["%s hat das Huhn schief angeschaut.", "%s hat dem Huhn den Helm verstellt.", "%s will selbst Vorarbeiter werden!", "%s legt heimlich schon Eier!", "Das Huhn sagt, das Ei war von ihm. Der Rest stimmt."],
	["%s kann schnarchen.", "%s schnarcht im Takt.", "%s schnarcht zweistimmig!", "%s geht mit dem Schnarchen auf große Fahrt!", "Das Konzert ist abgesagt. %s ist aufgewacht."],
]
const LEUTE := ["Berta", "Kasimir", "Alwin", "Direktor Zick"]
const PLAUDERN := [
	["Hast du das gesehen?", "Nein, ich hänge kopfüber."], ["Halt das Blatt gerade, Zora!", "Es ist gerade. Du bist schief!"], ["Mir ist ganz schwindlig.", "Dann dreh dich doch mal richtig herum."],
	["Nass von unten, trocken von oben.", "So lebt man, Schatz. So lebt man."], ["Wir nehmen übrigens kein Geld dafür.", "Wir nehmen Geschichten!"], ["Der da unten hört uns zu.", "Dann red deutlicher, Zita!"],
	["Früher war mehr Regen.", "Früher war auch mehr Blatt."], ["Sag nichts Schlechtes über Bäume.", "Warum? Die hören doch nur Rinde."],
]

static var blatt: StandardMaterial3D
static var fell: Material
var paare := {}              # Spieler-Nummer -> {n, b: [Fledermäuse], da: 0..1, dach, t}
var acc := 0.0
var rede_s := 6.0
var folge: Array = []        # [[wer 0/1, Satz], ...]
var blasen: Array = []
var geruecht := {}           # Host: {i, k: Stufe, ueber}
var erzaehlt_ms := {}
var probe := false           # Bild und Test: es regnet einfach


func bauen() -> void:
	pass


func offen() -> bool:
	return int(main.unlocked_zone) >= 1


func _regen() -> bool:
	return probe or main.unwetter.regen > 0.2 and int(main.cfg.get("tut", 0)) >= main.tutor.basis  # was man wirklich sieht, und nicht mitten in Lumis ersten Schritten


## Wer steht gerade im Regen? Unter einem Dach, im Kullertal, in der Höhle und beim Fahren warten sie draußen
func _nass(p: Node3D) -> bool:
	if not _regen() or p.global_position.x < -3500.0 or main.cave_of(p.global_position) >= 0 or p.global_position.y > 40.0 or main.draussen.spaet.dinge[25].drinnen():
		return false
	var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 2.1, 0), p.global_position + Vector3(0, 8.0, 0), 1)
	q.exclude = [p.get_rid()] if p is CollisionObject3D else []
	return main.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _process(delta: float) -> void:
	if headless or not bereit():
		return
	acc += delta
	if acc > 0.6:
		acc = 0.0
		_schauen()
	for id in paare.keys():
		_paar(id, delta)
	if paare.has(main._my_id()) and paare[main._my_id()].da > 0.95:
		_tratschen(delta)
	elif not blasen.is_empty():
		for b in blasen:
			if is_instance_valid(b):
				b.visible = false


func _schauen() -> void:
	if paare.is_empty() and not _regen():
		return
	var lp: Node3D = main.local_player
	for p in main.players_node.get_children():
		var id: int = p.peer_id
		var will: bool = p.visible and (p == lp or p.global_position.distance_to(lp.global_position) < FERN) and _nass(p)
		if will and not paare.has(id):
			_kommen(p, id)
		if paare.has(id):
			paare[id].will = will


## Man sieht das Blatt fast nur von unten: die Sonne scheint durch, sonst wäre es dort schwarz
static func _blatt() -> StandardMaterial3D:
	if blatt == null:
		blatt = StandardMaterial3D.new()
		blatt.vertex_color_use_as_albedo = true
		blatt.roughness = 0.9
		blatt.backlight_enabled = true
		blatt.backlight = Color(0.55, 0.75, 0.35)
		blatt.emission_enabled = true
		blatt.emission = Color(0.1, 0.19, 0.05)
	return blatt


## Kopfüber unter dem Blatt sähe man von den beiden sonst nur einen schwarzen Umriss
static func _fell(m: MeshInstance3D) -> Material:
	if fell == null:
		fell = m.get_active_material(0).duplicate()
		if fell is BaseMaterial3D:
			fell.emission_enabled = true
			fell.emission = Color(0.13, 0.09, 0.15)
	return fell


func _kommen(p: Node3D, id: int) -> void:
	var n := Node3D.new()
	n.name = "Regenschirm%d" % id
	n.position = p.global_position + Vector3(0, HOCH, 0)
	main.add_child(n)
	var dach := ding("Schirm", n, Vector3(0, 0.12, 0))
	dach.material_override = _blatt()
	leiser(dach)
	var b := []
	for i in 2:
		var f := Node3D.new()
		f.position = Vector3(-0.4 if i == 0 else 0.4, -0.02, 0.0)
		f.rotation = Vector3(PI, 0.0, 0.0)      # kopfüber
		f.scale = Vector3.ONE * (1.5 if i == 0 else 1.25)
		n.add_child(f)
		var fl := [fk.teil(f, "minen", "FlugL", Vector3.ZERO), fk.teil(f, "minen", "FlugR", Vector3.ZERO)]
		for m in fl + [fk.teil(f, "minen", "Fledermaus", Vector3.ZERO)]:
			leiser(m)
			m.material_override = _fell(m)
		b.append([f, fl])
	paare[id] = {"n": n, "b": b, "da": 0.0, "will": true, "seite": Vector3(7, 5, 0).rotated(Vector3.UP, randf() * TAU)}
	if id == main._my_id():
		blasen = [fk.blase(b[0][0], -1.15), fk.blase(b[1][0], -0.95)]
		for l in blasen:
			l.scale = Vector3.ONE * 0.55
		folge = [[0, tr("Huhu! Bleib stehen, du wirst ja ganz nass!")], [1, tr("Schirm auf! Und jetzt erzähl.")]]
		rede_s = 0.4
		main.play_sfx("fledermaus", n.position, -10.0, 1.3)


func _paar(id: int, delta: float) -> void:
	var e: Dictionary = paare[id]
	var p: Node3D = main._player(id)
	if p == null or not is_instance_valid(p):
		e.n.queue_free()
		paare.erase(id)
		return
	e.da = move_toward(float(e.da), 1.0 if e.will else 0.0, delta * 0.75)
	if e.da <= 0.0 and not e.will:
		e.n.queue_free()
		paare.erase(id)
		return
	var ich_vorn: bool = p == main.local_player and p.first_person
	var ziel: Vector3 = p.global_position + Vector3(0, HOCH + (float(p.bau.g) - 1.0) * 1.6 if "bau" in p else HOCH, 0)
	if ich_vorn:   # aus den eigenen Augen: ein Stück voraus, am oberen Bildrand
		ziel += -main._flat(p.blick().basis.z).normalized() * 0.75
	var t := Time.get_ticks_msec() * 0.001
	var weich := smoothstep(0.0, 1.0, float(e.da))
	ziel += (e.seite as Vector3) * (1.0 - weich) + Vector3(0, sin(t * 2.6 + id) * 0.05, 0)
	var n: Node3D = e.n
	n.position = ziel if n.position.distance_to(ziel) > 9.0 else n.position.lerp(ziel, minf(1.0, delta * 9.0))
	n.rotation.y = lerp_angle(n.rotation.y, p.yaw if ich_vorn else (p.model.global_rotation.y if p.model else 0.0), minf(1.0, delta * 5.0))
	n.rotation.z = sin(t * 1.7 + id) * 0.05
	for i in 2:
		var tempo := 9.0 if weich > 0.98 else 24.0
		var s := sin(t * tempo + i * 2.0) * (0.22 if weich > 0.98 else 0.8)
		e.b[i][1][0].rotation.z = s
		e.b[i][1][1].rotation.z = -s
		e.b[i][0].rotation.y = sin(t * 0.7 + i) * 0.3 + (0.5 if i == 0 else -0.5)


# ---------------------------------------------------------------- Tratsch

func _tratschen(delta: float) -> void:
	rede_s -= delta
	if rede_s > 0.0:
		return
	for b in blasen:
		b.visible = false
	if folge.is_empty():
		if rede_s > -3.5:
			return
		folge = _neues()
	var s: Array = folge.pop_front()
	blasen[s[0]].text = s[1]
	blasen[s[0]].visible = true
	rede_s = 2.2 + str(s[1]).length() * 0.045


## Ein kleines Gespräch: Hälfte Neuigkeiten, die stimmen, Hälfte Geplauder
func _neues() -> Array:
	if randf() < 0.45:
		var p: Array = PLAUDERN.pick_random()
		return [[0, tr(p[0])], [1, tr(p[1])]]
	return neuigkeiten().pick_random()


func neuigkeiten() -> Array:
	var l := []
	for p in main.players_node.get_children():
		var nm: String = p.player_name
		var b := int(main.stats.get(nm, {}).get("baeume", 0))
		if b > 0:
			l.append([[0, tr("%s hat schon %d Bäume gefällt!") % [nm, b]], [1, tr("Und keiner davon hat zurückgewinkt.")]])
	var z: Node = fk.flohzirkus
	if z.offen():
		l.append([[1, tr("Im Flohzirkus gab es heute eine neue Nummer!")], [0, tr("Ich habe nichts gesehen. Es war wunderbar.")]])
	if fk.huhnchef.offen():
		l.append([[0, tr("Das Huhn mit dem Helm hat heute drei Noten verteilt.")], [1, tr("Und eine davon an einen Stein.")]])
	var ch: Node = fk.get("chamaeleon")
	if ch:
		var wo: String = ch.wo()
		if wo != "":
			l.append([[1, tr("Irgendwo steht heute ein Chamäleon herum.")], [0, tr("Ganz in der Nähe von: %s. Aber von uns hast du das nicht!") % tr(wo)]])
	var ru: Node = fk.get("rudi")
	if ru and ru.tratsch() != "":
		l.append([[0, tr("Hast du von dem Eichhörnchen gehört?")], [1, tr(ru.tratsch())]])
	l.append([[1, tr("Morgen scheint bestimmt die Sonne.")], [0, tr("Furchtbar. Worüber sollen wir dann reden?")]])
	return l


func target(_pos: Vector3) -> Array:
	var id: int = main._my_id()
	if not paare.has(id) or paare[id].da < 0.95:
		return []
	return ["tratsch"] if fk.schaut(paare[id].n.global_position, 5.0, 0.9) else []


func prompt(_t: Array) -> String:
	return "[E] Mittratschen"


func use(_t: Array) -> void:
	req_tratsch.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_tratsch() -> void:
	var id: int = main._sender()
	if not host() or not _regen() or main._player(id) == null or Time.get_ticks_msec() - int(erzaehlt_ms.get(id, -9999)) < 3500:
		return
	erzaehlt_ms[id] = Time.get_ticks_msec()
	var wer: String = main._pname(id)
	if geruecht.is_empty() or int(geruecht.k) >= 4:
		var namen: Array = main.players_node.get_children().map(func(p): return p.player_name).filter(func(n): return n != wer)
		geruecht = {"i": (int(geruecht.get("i", randi() % GERUECHTE.size())) + 1) % GERUECHTE.size(), "k": 0, "ueber": namen.pick_random() if not namen.is_empty() and randf() < 0.75 else LEUTE.pick_random()}
	else:
		geruecht.k = int(geruecht.k) + 1
	tratsch_fx.rpc(int(geruecht.i), int(geruecht.k), str(geruecht.ueber), wer)


@rpc("authority", "call_local", "reliable")
func tratsch_fx(i: int, k: int, ueber: String, von: String) -> void:
	if headless or not paare.has(main._my_id()) or not i in range(GERUECHTE.size()) or not k in range(5):
		return
	var s: String = tr(GERUECHTE[i][k]) % tr(ueber)
	var ich_wars: bool = von == fk.ich()
	folge = [[0, s if ich_wars else tr("%s hat uns erzählt:") % von + " " + s], [1, tr(["Nein! Wirklich?", "Das wird ja immer besser!", "Ich falle gleich vom Blatt!", "Das muss sofort jeder wissen!", "Ach. Schade. Hast du noch etwas anderes?"][k])]]
	rede_s = 0.0
	for b in blasen:
		b.visible = false
	main.play_sfx("kicher", paare[main._my_id()].n.position, -12.0, 1.5)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for g in GERUECHTE:
		if (g as Array).size() != 5 or g.any(func(s): return s.count("%s") > 1):
			f.append("regenbats gerücht %s" % [g[0]])
	if neuigkeiten().any(func(n): return n.size() != 2 or "%" in str(n[0][1]) + str(n[1][1])):
		f.append("regenbats neuigkeiten")
	probe = true
	geruecht = {}
	var stufen := []
	for i in 6:
		erzaehlt_ms.clear()
		req_tratsch()
		stufen.append(int(geruecht.k))
	if stufen != [0, 1, 2, 3, 4, 0]:
		f.append("regenbats stufen %s" % [stufen])
	probe = false
	geruecht = {}
	return f


func posen() -> void:
	for i in 2:
		main.shot_posen.append(["regenbats_%d" % i, func():
			main.day_time = 0.45
			probe = true
			main._pose(LP.MITTE + Vector3(-2.0, 0.1, 24.0), LP.MITTE + Vector3(-2.0, 1.5, 10.0), 0.12 if i == 0 else 0.3)
			await get_tree().create_timer(2.6).timeout
			if i == 1:
				erzaehlt_ms.clear()
				req_tratsch()
				await get_tree().create_timer(0.6).timeout])
