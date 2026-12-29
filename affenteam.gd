extends "res://zielmodul.gd"
## Runde 215: der FC Bananenflanke. Die Affen haben am Kürbis-Fußballplatz eine Mannschaft gegründet: mit Trainer, Taktik-Tafel und sehr viel Dehnen.
## Fordert sie heraus (ihr alle seid Blau). Nach jedem Sieg trainieren sie härter und werden schneller. Wer sie sechsmal schlägt, holt den Dschungelpokal,
## dann beginnt die nächste Saison. Wer verliert, bekommt trotzdem ein Lob vom Trainer. Gespielt wird mit den Regeln von kuerbisball.gd.
## Daten: main.prog.affenteam {l: Siege in dieser Saison 0..5, p: Pokale}

const FIG := preload("res://figuren.gd")
const GLB := "tiere215"
const SPIELE := 6
const STARK := [0.82, 0.92, 1.0, 1.08, 1.16, 1.24]
const TRAINER := Vector3(-3.6, 0, 4.15)
const TAFEL := Vector3(-2.2, 0, 4.3)
const POKAL := Vector3(3.0, 0, 4.3)
const SPRUCH := ["Trainer Tunke: Der Ball ist rund. Und orange. Und eigentlich Gemüse.", "Trainer Tunke: Unsere Taktik heißt: alle hinterher!", "Trainer Tunke: Abseits ist, wenn einer Bananen holt.", "Trainer Tunke: Wir haben drei Stürmer, null Verteidiger und einen, der schläft.", "Trainer Tunke: Nach dem Spiel ist vor dem Mittagessen!", "Trainer Tunke: Kopfball üben wir heute mit Kokosnüssen. Nein, doch nicht."]
const RUFE := ["Und eins! Und zwei! Und ... wie geht es weiter?", "Schneller! Meine Tante ist schneller! Und die ist ein Faultier!", "Dehnen! Dehnen! Nicht umfallen!", "Wer Hunger hat, läuft eine Runde! Alle? Na gut, alle."]
const GEWONNEN := ["Trainer Tunke: Gut gespielt! Morgen trainieren wir doppelt. Oder übermorgen.", "Trainer Tunke: Das war Pech! Und ihr wart besser. Aber vor allem Pech!"]
const VERLOREN := "Trainer Tunke: Hihi! Bananenflanke gewinnt! Aber ihr habt schön ausgesehen."

var trainer: Dictionary = {}
var spieler: Array = []
var pokale: Array = []
var blase: Label3D
var ball: Node3D
var uhr := 0.0
var ruf_t := 3.0
var ruf_n := 0
var da := false


func _platz() -> Node3D:
	var k: Node = fk.kuerbisball
	return k.node if k and k.node and k.node.visible else null


func offen() -> bool:
	return _platz() != null


func d() -> Dictionary:
	return main.prog.get("affenteam", {})


## kuerbisball.gd: spielt auf dieser Seite gerade der FC Bananenflanke? (nur Affen drüben, kein Kasimir)
func gegner(seite: int) -> bool:
	var k: Node = fk.kuerbisball
	return seite == 1 and not k.kasi_da() and not k.leute.is_empty() and k.leute.all(func(l): return int(l[1]) == 0)


func staerke() -> float:
	return STARK[clampi(int(d().get("l", 0)), 0, SPIELE - 1)]


## Host, aus kuerbisball._ende: 0 = Blau hat gewonnen, 1 = die Affen, -1 = niemand
func gespielt(sieger: int) -> void:
	if not gegner(1):
		return
	var e := d().duplicate()
	var pokal := false
	if sieger == 0:
		e["l"] = int(e.get("l", 0)) + 1
		if int(e.l) >= SPIELE:
			e["l"] = 0
			e["p"] = int(e.get("p", 0)) + 1
			pokal = true
		main.prog["affenteam"] = e
		main.sync_prog.rpc(main.prog)
	if pokal:
		main._send_team(0, "Sechs Siege! Der Dschungelpokal gehört euch! Der FC Bananenflanke verlangt sofort eine neue Saison.")
		for l in fk.kuerbisball.leute:
			main._give(l[0], "banane", 10)
	ende_fx.rpc(sieger, pokal, randi() % GEWONNEN.size())


@rpc("authority", "call_local", "reliable")
func ende_fx(sieger: int, pokal: bool, i: int) -> void:
	var n := _platz()
	if n == null or headless or main.local_player.global_position.distance_to(n.global_position) > 40.0:
		return
	if pokal:
		main.show_banner(tr("DSCHUNGELPOKAL!"), "Ihr habt den FC Bananenflanke sechsmal geschlagen.")
		main.play_fanfare()
		main.confetti_at(n.global_transform * (POKAL + Vector3(0, 2, 0)))
	elif sieger >= 0:
		main.notify_local(GEWONNEN[i] if sieger == 0 else VERLOREN)
	_pokale()


# ---------------------------------------------------------------- Bild

func _bauen() -> void:
	node = Node3D.new()
	node.name = "Bananenflanke"
	_platz().add_child(node)
	trainer = FIG.bauen(main, node, "affe", TRAINER, 0.4, 0, "Hut_koehler")
	trainer.n.set_meta("darf_rein", true)
	var t: Node3D = fk.teil(node, GLB, "FuTafel", TAFEL)
	t.material_override = main.zonen.blick_stoff
	blase = fk.blase(node, 0.0)
	blase.position = TRAINER + Vector3(0, 2.6, 0)
	blase.visible = false
	spieler = []
	for i in 3:
		var f: Dictionary = FIG.bauen(main, node, "affe", Vector3(-1.6 + 1.6 * i, 0.03, 1.2), 0.0)
		f.n.set_meta("darf_rein", true)
		spieler.append(f)
	ball = fk.teil(node, "spass5", "KuerbisBall", Vector3(0, 0.42, 0), 0.0, 0.8)
	pokale = []
	for i in 3:
		var p: Node3D = fk.teil(node, GLB, "FuPokal", POKAL + Vector3(0.62 * i, 0, 0), 0.0, 1.0 - 0.1 * i)
		p.material_override = main.zonen.blick_stoff
		pokale.append(p)
	_pokale()


func _pokale() -> void:
	for i in pokale.size():
		if is_instance_valid(pokale[i]):
			pokale[i].visible = int(d().get("p", 0)) > i


func _process(delta: float) -> void:
	if headless or main.local_player == null:
		return
	var n := _platz()
	var nah_: bool = n != null and main.local_player.global_position.distance_to(n.global_position) < 45.0
	if not nah_:
		if da:
			node.queue_free()
			node = null
			da = false
		return
	if not da:
		da = true
		_bauen()
	uhr += delta
	var frei_ := str(fk.kuerbisball.phase) == ""
	ball.visible = frei_
	for f in spieler:
		f.n.visible = frei_
	trainer.arm_r.rotation.x = 2.4 + 0.5 * sin(uhr * 5.0) if blase.visible else 0.3 + 0.1 * sin(uhr * 1.6)
	trainer.arm_l.rotation.x = 0.2 * sin(uhr * 1.9)
	trainer.k.position.y = absf(sin(uhr * 6.0)) * (0.1 if blase.visible else 0.0)
	ruf_t -= delta
	if ruf_t <= 0.0:
		blase.visible = not blase.visible
		ruf_t = 3.6 if blase.visible else 9.0
		if blase.visible:
			ruf_n += 1
			blase.text = RUFE[ruf_n % RUFE.size()]
			main.play_sfx("trillerpfeife", node.to_global(TRAINER), -14.0, 1.2)
	if frei_:
		_training(delta)


## Vier Übungen im Wechsel: Hampelmann, Passen, Runden laufen, Dehnen (dabei fällt immer einer um)
func _training(_delta: float) -> void:
	var teil_ := int(uhr / 9.0) % 4
	var t := fmod(uhr, 9.0)
	for i in 3:
		var f: Dictionary = spieler[i]
		var p := Vector3(-1.6 + 1.6 * i, 0.03, 1.2)
		var ry := 0.0
		var hoch := 0.0
		var kipp := 0.0
		var arm := 0.0
		match teil_:
			0:
				hoch = absf(sin(t * 5.0 + (0.0 if i < 2 else 0.9))) * 0.3
				arm = 1.4 + 1.4 * sin(t * 10.0 + (0.0 if i < 2 else 1.8))
			1:
				p = Vector3([-2.2, 0.0, 2.2][i], 0.03, [0.8, -1.2, 0.8][i])
				var zu: Vector3 = ball.position - p
				ry = atan2(-zu.x, -zu.z)
				hoch = 0.12 * maxf(0.0, 1.0 - zu.length())
			2:
				var w := t * 1.1 - i * 0.55
				p = Vector3(cos(w) * 3.4, 0.03, sin(w) * 2.0)
				ry = atan2(sin(w) * 3.4, -cos(w) * 2.0)
				arm = 0.0
				hoch = absf(sin(t * 9.0 + i)) * 0.1
				FIG.schritt([f.bein_l, f.bein_r], t * 11.0 + i, 0.8)
			3:
				kipp = 0.45 * sin(t * 1.4)
				arm = 2.9
				if i == 1 and t > 5.0:
					kipp = lerpf(0.0, 1.5, minf(1.0, (t - 5.0) * 3.0))
					p.y += 0.2 * minf(1.0, (t - 5.0) * 3.0)
		f.n.position = f.n.position.lerp(p, minf(1.0, _delta * 5.0))
		f.n.rotation.y = lerp_angle(f.n.rotation.y, ry, minf(1.0, _delta * 8.0))
		f.k.position.y = hoch
		f.k.rotation.z = kipp
		f.arm_l.rotation.x = arm if teil_ != 2 else sin(t * 11.0 + i) * 0.8
		f.arm_r.rotation.x = arm if teil_ != 2 else -sin(t * 11.0 + i) * 0.8
	if teil_ == 1:
		var orte := [Vector3(-2.2, 0.35, 0.3), Vector3(0, 0.35, -0.7), Vector3(2.2, 0.35, 0.3)]
		var k := int(t / 1.1)
		var a: Vector3 = orte[k % 3]
		var b: Vector3 = orte[(k + 1) % 3]
		var q := fmod(t, 1.1) / 1.1
		ball.position = a.lerp(b, q) + Vector3(0, sin(q * PI) * 0.7, 0)
		ball.rotation.z = -t * 5.0
	else:
		ball.position = ball.position.lerp(Vector3(0, 0.35, -0.4), minf(1.0, _delta * 3.0))


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if not da or node == null or str(fk.kuerbisball.phase) != "":
		return []
	if fk.schaut(node.to_global(TAFEL + Vector3(0, 1.4, 0)), 4.0, 0.84):
		return ["fordern"]
	return ["trainer"] if fk.schaut(node.to_global(TRAINER + Vector3(0, 1.1, 0)), 4.0, 0.84) else []


func prompt(t: Array) -> String:
	if t[0] == "trainer":
		return "[E] Trainer Tunke nach der Taktik fragen"
	return "[E] FC Bananenflanke herausfordern (Spiel %d von %d)" % [int(d().get("l", 0)) + 1, SPIELE]


func use(t: Array) -> void:
	if t[0] == "trainer":
		ruf_n += 1
		main.notify_local(SPRUCH[ruf_n % SPRUCH.size()])
		main.play_sfx("schnatter", node.to_global(TRAINER))
	else:
		fk.kuerbisball.req_dazu.rpc_id(1, 0)


func tier_liste() -> Array:
	return [["tunke", trainer.n, 1.75, "affe", "Trainer Tunke", trainer.kopf]] if da and node else []


func tier_von(t: Array) -> String:
	return "tunke" if t[0] == "trainer" else ""


func selbsttest() -> Array:
	var f := []
	var k: Node = fk.kuerbisball
	var merk := [k.leute, d().duplicate(), main.inv.duplicate(true)]
	k.leute = [[1, 0]]
	main.prog["affenteam"] = {"l": 0, "p": 0}
	if not gegner(1) or gegner(0) or staerke() != STARK[0]:
		f.append("affenteam spielt nicht mit")
	gespielt(1)
	if int(d().get("l", 0)) != 0:
		f.append("affenteam: Niederlage zählt")
	for i in SPIELE:
		gespielt(0)
	if int(d().p) != 1 or int(d().l) != 0:
		f.append("affenteam: kein Pokal %s" % d())
	k.leute = [[1, 0], [2, 1]]
	if gegner(1):
		f.append("affenteam spielt gegen Freunde")
	k.leute = merk[0]
	main.prog["affenteam"] = merk[1]
	main.inv = merk[2]
	return f


func posen() -> void:
	main.shot_posen.append(["affenteam", func():
		main.unlocked_zone = main.MAX_ZONE
		main.day_time = 0.45
		for i in 600:
			if _platz():
				break
			await get_tree().process_frame
		main.prog["affenteam"] = {"l": 2, "p": 2}
		var n: Node3D = _platz()
		main._pose(n.to_global(Vector3(-4.6, 0, -3.2)), n.to_global(Vector3(-0.8, 0, 3.0)), 0.0)
		await get_tree().create_timer(2.0).timeout
		uhr = 12.4
		ruf_t = 0.0
		await get_tree().create_timer(1.0).timeout])
