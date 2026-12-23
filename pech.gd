extends "res://einfallort.gd"
## Update 168 (w_20) Verlieren mit Lachen: wer am Glücksrad, am Holz-Bandit, im Duell, beim Bowling oder beim Tauziehen verliert, dem passiert
## manchmal etwas Dummes: Torte ins Gesicht, ein Fisch von oben, eine Bananenschale, oder die Affen vergeben null Punkte.
## Der Host ruft reinfall(peer) an den Stellen auf, wo verloren wird. Alle in der Nähe sehen und hören es. Nie zweimal kurz nacheinander.

const PLATZ := AABB()
const CHANCE := 0.4
const PAUSE := 240.0
const ARTEN := ["torte", "fisch", "schale", "affen"]
const TEXT := {
	"torte": "%s bekommt eine Torte ins Gesicht. Die war eigentlich für den Gewinner.",
	"fisch": "Ein nasser Fisch fällt %s auf den Kopf. Der Fisch hat auch verloren.",
	"schale": "%s rutscht auf einer Bananenschale aus. Sehr elegant.",
	"affen": "Die Affen haben die Vorstellung von %s bewertet. Null, null und null.",
}

var frei := {}                   # peer -> ms, ab wann wieder
var zuletzt := ""
var rutscht := {}                # peer -> Sekunden
var klecks: Control
var klecks_t := 0.0


func offen() -> bool:
	return true


## Host: dieser Spieler hat gerade verloren
func reinfall(peer: int) -> void:
	var p = main._player(peer) if peer > 0 else null
	if p == null or main.unlocked_zone < 2 or Time.get_ticks_msec() < int(frei.get(peer, 0)) or randf() > CHANCE:
		return
	frei[peer] = Time.get_ticks_msec() + int(PAUSE * 1000.0)
	var art: String = ARTEN.filter(func(a): return a != zuletzt).pick_random()
	zuletzt = art
	pech_fx.rpc(peer, art)
	await get_tree().create_timer(1.4).timeout
	if main.in_game and main._player(peer):
		main._send_team(0, TEXT[art] % main._pname(peer))
		if fk.heute_frei(peer, "pech", 2):
			fk.heute_plus(peer, "pech")
			main._give(peer, "banane", 1)


@rpc("authority", "call_local", "reliable")
func pech_fx(peer: int, art: String) -> void:
	var p = main._player(peer)
	if headless or p == null or main.local_player == null or main.local_player.global_position.distance_to(p.global_position) > 45.0:
		return
	var ich: bool = p == main.local_player
	var o: Vector3 = p.global_position
	var vor := Vector3(-sin(p.model.rotation.y), 0, -cos(p.model.rotation.y))
	var kopf: Vector3 = o + Vector3(0, 1.65, 0)
	match art:
		"torte":
			var t := modell("Torte", Vector3.ZERO, main, 1.3)
			t.rotation.x = -1.3
			main.play_sfx("huiii", o + vor * 4.0, -8.0, 1.4)
			bogen(t, o + vor * 5.0 + Vector3(0, 1.0, 0), kopf + vor * 0.25, 0.9, 0.7, func():
				t.queue_free()
				_ton(o)
				main.play_sfx("platsch", kopf, 0.0, 0.8)
				main.chips(kopf, Color(1, 0.96, 0.88), 22)
				if is_instance_valid(p) and p.head:
					var k := modell("TortenKlecks", Vector3(0, 0.06, -0.3), p.head)
					wegwerfen(k, 6.0)
				if ich:
					p.shake(0.35)
					_klecks())
		"fisch":
			var f := modell("PechFisch", Vector3.ZERO, main, 1.3)
			bogen(f, o + Vector3(0.3, 9.0, 0), kopf + Vector3(0, 0.35, 0), 0.0, 0.7, func():
				_ton(o)
				main.play_sfx("slap", kopf, 3.0, 0.7)
				main.chips(kopf, Color(0.6, 0.85, 0.95), 14)
				if ich:
					p.shake(0.4)
				var auf: Vector3 = o + vor * 1.2 + vor.cross(Vector3.UP) * 1.1 + Vector3(0, 0.12, 0)  # seitlich, sonst verdeckt ihn der eigene Rücken
				bogen(f, kopf, auf, 0.9, 0.5, func():
					f.rotation.z = PI / 2
					var tw := f.create_tween().set_loops(6)
					tw.tween_property(f, "position:y", auf.y + 0.35, 0.13)
					tw.tween_property(f, "position:y", auf.y, 0.13)
					tw.tween_interval(0.25)
					wegwerfen(f, 3.4)))
		"schale":
			var b := modell("BananenSchale", o + Vector3(0, 0.03, 0), main, 1.3)
			rutscht[peer] = 1.9
			main.play_sfx("huiii", o, -4.0, 1.2)
			bogen(b, b.position, o + vor * 3.0 + Vector3(0, 0.05, 0), 1.8, 0.8)
			wegwerfen(b, 6.0)
			get_tree().create_timer(0.45).timeout.connect(func():
				_ton(o)
				main.play_sfx("plumps", o, 0.0, 0.8)
				main.chips(o + Vector3(0, 0.2, 0), Color(0.7, 0.6, 0.4), 12)
				if ich:
					p.shake(0.5))
		"affen":
			var quer := vor.cross(Vector3.UP)
			var fs := []
			for i in 3:
				var q: Vector3 = o + vor * 2.6 + quer * (i - 1) * 1.1
				var a := FIG.bauen(main, main, "affe", q, atan2(vor.x, vor.z))
				var ta: MeshInstance3D = fk.kiste(a.k, Vector3(0.6, 0.5, 0.05), Vector3(0, 1.55, -0.1), Color(0.95, 0.9, 0.76))
				fk.schild(ta, "0", Vector3(0, 0, -0.04), 90, Color(0.75, 0.15, 0.1))
				a.arm_l.rotation = Vector3(PI, 0, 0.2)
				a.arm_r.rotation = Vector3(PI, 0, -0.2)
				a.k.scale = Vector3.ZERO
				var tw: Tween = a.n.create_tween()
				tw.tween_interval(0.35 * i)
				tw.tween_property(a.k, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_callback(func(): main.play_sfx("klopf", q, 0.0, 0.8 + i * 0.1))
				tw.tween_property(a.k, "rotation:z", 0.1, 0.4)
				tw.tween_property(a.k, "rotation:z", -0.1, 0.5)
				tw.tween_property(a.k, "rotation:z", 0.0, 0.4)
				fs.append(a)
			get_tree().create_timer(1.2).timeout.connect(func(): _ton(o))
			get_tree().create_timer(4.6).timeout.connect(func():
				main.play_sfx("kicher", o, 0.0)
				weg(fs))


func _ton(o: Vector3) -> void:
	main.play_sfx("ei_wehwah", o + Vector3(0, 1, 0), 0.0)


## Sahne auf dem Bildschirm, rutscht langsam herunter
func _klecks() -> void:
	klecks_t = 3.6
	if klecks == null:
		klecks = Control.new()
		klecks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		klecks.set_anchors_preset(Control.PRESET_FULL_RECT)
		klecks.draw.connect(_sahne)
		main.ui_root.add_child(klecks)
	klecks.visible = true


func _sahne() -> void:
	var g := klecks.size
	var a := clampf(klecks_t / 1.2, 0.0, 1.0)
	var ab := (3.6 - klecks_t) * 26.0
	for i in 15:
		var w := i * 2.399
		var r := (0.10 + 0.05 * sin(i * 5.1)) * g.y
		var q := g * 0.5 + Vector2(cos(w) * g.x * (0.2 + 0.018 * i), sin(w) * g.y * (0.16 + 0.018 * i)) + Vector2(0, ab * (1.0 + 0.6 * sin(i * 3.3)))
		klecks.draw_circle(q + Vector2(4, 8), r, Color(0.85, 0.72, 0.6, a * 0.7))
		klecks.draw_circle(q, r, Color(1, 0.97, 0.9, a))
		if i % 4 == 0:
			klecks.draw_circle(q + Vector2(r * 0.3, -r * 0.2), r * 0.3, Color(0.85, 0.15, 0.2, a))


func _process(delta: float) -> void:
	if klecks_t > 0.0:
		klecks_t -= delta
		klecks.queue_redraw()
		if klecks_t <= 0.0:
			klecks.visible = false
	for id in rutscht.keys():
		var p = main._player(id)
		rutscht[id] -= delta
		if p == null or rutscht[id] <= 0.0:
			rutscht.erase(id)
			if p:
				p.model.rotation.x = 0.0
				p.model.position.y = 0.0
			continue
		var t: float = 1.9 - rutscht[id]
		var k := smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(1.3, 1.9, t))
		p.model.rotation.x = k * 1.45  # auf den Rücken, Beine nach vorn
		p.model.position.y = sin(minf(1.0, t / 0.45) * PI) * 0.6 + 0.36 * k
		p.arm_l.rotation.x = 2.8 * k
		p.arm_r.rotation.x = 2.8 * k


func posen() -> void:
	for a in ARTEN:
		main.shot_posen.append(["pech_" + a, func():
			main.day_time = 0.45
			var p = main.local_player
			var o: Vector3 = main._flat(main.CENTER) + Vector3(0, 0, 14)
			main._pose(o, o + Vector3(0, 0, -5), -0.1)
			p.toggle_view()
			p.yaw = PI * 0.75  # von vorn und etwas seitlich
			p.pitch = -0.15
			await get_tree().create_timer(0.8).timeout
			rutscht.clear()
			klecks_t = minf(klecks_t, 0.01)
			pech_fx(p.peer_id, a)
			await get_tree().create_timer({"torte": 0.5, "fisch": 1.6, "schale": 0.5}.get(a, 2.2)).timeout
			Engine.time_scale = 1.0 if a == "affen" else 0.12  # langsam, sonst ist beim Knipsen alles vorbei
			get_tree().create_timer(3.0, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)])
