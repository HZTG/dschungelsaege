extends "res://bauwesen.gd"
## Runde 224: Das Dorf wächst sichtbar mit. Erst stehen Zelte auf den leeren Bauplätzen, dann kommt Pflaster (vom Lagerfeuer nach außen),
## dann Fahnen, Lichterketten und immer mehr Leute. Am Südtor steht das Ortsschild mit Namen und Einwohnern.
## Gerechnet wird nur aus dem Spielstand (Gebäude und Stufen), darum sieht es bei allen gleich aus und nichts wird extra gespeichert.

const AB := [0, 5, 12, 22, 34, 50]                 # Punkte (Gebäude + Stufen der Stationen), ab denen die Stufe gilt
const NAMEN := ["ZELTPLATZ", "WALDLAGER", "DÖRFCHEN", "HOLZDORF", "HOLZSTADT", "HOLZFÄLLERSTADT"]
const ZELTE := [3, 4, 3, 2, 1, 0]
const STEINE := [0.0, 13.0, 30.0, 46.0, 62.0, 999.0]  # bis hier (Meter vom Feuer) ist gepflastert
const RANDSTEINE := 2
const FAHNEN := 2
const KETTEN := 3
const LEUTE := [1, 2, 3, 4, 5, 6]
const TEMPO := 1.35
const HALT := 46.0                                 # Sekunden, dann geht jeder woanders hin
const SAETZE := [
	["Meine Blumen! Wer hat da draufgeparkt?", "Früher war hier nur Matsch. Schöner Matsch.", "Ich gieße auch das Pflaster. Man weiß ja nie."],
	["Frische Brötchen! Ach nein, das sind Steine.", "Ich bin wegen der Ruhe hergezogen. Ha!", "Noch ein Haus? Dann brauche ich mehr Mehl!"],
	["Ich war schon zehnmal am Tor! Heute!", "Wenn ich groß bin, werde ich Baum.", "Fang mich! Oder warte, ich muss mal."],
	["Ein gutes Dorf erkennt man am Geruch. Hm. Biber.", "Ich suche nur meinen Hut. Ach, da ist er.", "Kann man hier irgendwo in Ruhe nichts tun?"],
	["Zu meiner Zeit war das alles ein Zelt.", "Nicht so schnell, junger Hüpfer!", "Ich wohne hier, seit es Dienstag gibt."],
	["Ich streiche das morgen. Alles. In Lila.", "Dieses Dorf wird noch berühmt. Wart's ab!", "Wer so gut hackt, darf auch mal Pause machen."],
]

var leute := []          # {n, k, kopf, arm_l, arm_r, beine, blase, rede, ...}
var zelte := {}          # Bauplatz -> Knoten
var tafel: Node3D
var tafel_name: Label3D
var tafel_zahl: Label3D
var steht_auf := -1      # Stufe, die man gerade sieht
var acc := 0.0
var t := 0.0
var zwang := -1          # Bilder: diese Stufe zeigen


func bauen() -> void:
	node = Node3D.new()
	node.name = "DorfWuchs"
	node.set_meta("baustelle", true)    # baustellen.gd versteckt nichts davon
	main.add_child(node)


func punkte() -> int:
	var b: Node = main.baustellen
	var n: int = b.BAU.keys().filter(func(k): return not k in b.SPASS and b.steht(k)).size()
	for st in main.stationen.KAT_ST:
		n += main.stationen.stufe(st) - 1
	return n


func stufe() -> int:
	if zwang >= 0:
		return zwang
	if main.baustellen.alle:
		return 5
	return stufe_bei(punkte())


static func stufe_bei(p: int) -> int:
	var s := 0
	while s < 5 and p >= AB[s + 1]:
		s += 1
	return s


func einwohner() -> int:
	return 2 + punkte() * 2 + LEUTE[stufe()]


# ---------------------------------------------------------------- Abgleich: was soll gerade dastehen?

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	t += delta
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		_abgleich()
	for f in leute:
		_einer(f, delta)


func _abgleich() -> void:
	var s := stufe()
	_zelte(s)
	if tafel == null and t > 2.0:
		_tafel_bauen()
	if tafel:
		tafel_name.text = NAMEN[s]
		tafel_zahl.text = tr("%d Einwohner") % einwohner()
	while leute.size() < LEUTE[s]:
		leute.append(_mensch(leute.size()))
	while leute.size() > LEUTE[s]:
		leute.pop_back().n.queue_free()
	if s == steht_auf:
		return
	var vor := steht_auf
	steht_auf = s
	if main.boden_mat:
		main.boden_mat.set_shader_parameter("dorf_pflaster", STEINE[s])
		main.boden_mat.set_shader_parameter("dorf_rand", float(s >= RANDSTEINE))
	if main.campschmuck and main.campschmuck.fahnen:
		main.campschmuck.fahnen.visible = s >= FAHNEN
	var ketten: Node3D = main.get_node_or_null("Lichterketten")
	if ketten:
		ketten.visible = s >= KETTEN
	if vor >= 0 and s > vor and zwang < 0:
		_feiern(s)


func _feiern(s: int) -> void:
	main.notify_local(tr("Das Dorf ist gewachsen: %s!") % tr(NAMEN[s]))
	if headless:
		return
	main.play_sfx("fanfare", main.FIRE_POS, -6.0)
	main.confetti_at(main._flat(main.FIRE_POS) + Vector3(0, 2.5, 0))
	if tafel:
		main.confetti_at(tafel.position + Vector3(0, 2.6, 0))
		var tw := create_tween()
		tw.tween_property(tafel, "scale", Vector3.ONE * 1.25, 0.15)
		tw.tween_property(tafel, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for f in leute:
		f["jubel"] = 5.0


# ---------------------------------------------------------------- Zelte

## Die freien Plätze am nächsten beim Feuer, auf denen gerade nichts gebaut wird und keine Bautafel steht
func _plaetze(s: int) -> Array:
	var b: Node = main.baustellen
	if b.alle and zwang < 0:
		return []
	var l: Array = b.BAU.keys().filter(func(k): return (not b.steht(k) or zwang >= 0) and not b.offen().has(k) and not k in b.dran() and not b.stellen.has(k))
	l = l.filter(func(k):
		var g: Array = b._grund(k)
		return g[1] > 5.0 and g[2] > 4.5)
	l.sort_custom(func(x, y): return _weit(x) < _weit(y))
	return l.slice(0, ZELTE[s])


func _weit(k: String) -> float:
	return main._flat(main.baustellen._grund(k)[0].origin).distance_to(main._flat(main.FIRE_POS))


func _zelte(s: int) -> void:
	var soll := _plaetze(s)
	for k in zelte.keys():
		if not k in soll:
			_zelt_weg(zelte[k])
			zelte.erase(k)
	for k in soll:
		if not zelte.has(k):
			zelte[k] = _zelt(k, main.baustellen.BAU.keys().find(k))


func _zelt(k: String, nr: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Zelt_" + k
	n.set_meta("darf_rein", true)
	node.add_child(n)
	n.transform = main.baustellen._grund(k)[0]
	fk.teil(n, BAU224, "Zelt%d" % (1 + nr % 3), Vector3.ZERO)
	fk.teil(n, BAU224, "ZeltFeuer", Vector3(2.1, 0, -1.9))
	if nr % 2 == 0:
		fk.teil(n, BAU224, "ZeltLeine", Vector3(-2.4, 0, 0.4), PI / 2)
	fk.kollision(n, [[Vector3(2.0, 1.4, 2.4), Vector3(0, 0.7, 0)]])
	if t > 3.0 and not headless:
		n.scale = Vector3.ONE * 0.05
		create_tween().tween_property(n, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n


## Hier wird jetzt gebaut: das Zelt klappt zusammen
func _zelt_weg(n: Node3D) -> void:
	if headless or not fk.nah(n, 60.0):
		n.queue_free()
		return
	main.play_sfx("schwung", n.position, -6.0, 0.8)
	main.chips(n.position + Vector3(0, 0.8, 0), Color(0.9, 0.84, 0.68), 14)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.2, 0.05, 1.2), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


# ---------------------------------------------------------------- Ortsschild

func _tafel_bauen() -> void:
	var halb: float = LP.STR_B * 0.5
	var best := Vector3.INF
	for z in [LP.TOR_R + 3.5, LP.TOR_R + 6.0, LP.TOR_R - 4.0]:
		for x in [halb + 2.6, -halb - 2.6, halb + 3.8, -halb - 3.8]:
			var p: Vector3 = LP.MITTE + Vector3(x, 0, z)
			if best == Vector3.INF and not main._tree_near(p, 1.4) and main.lplan.flaeche(p, "", 1.5) == "" and not main.lplan.deko.any(func(d): return main._flat(d[0]).distance_to(p) < float(d[1]) + 1.5):
				best = p
	if best == Vector3.INF:
		return
	tafel = Node3D.new()
	tafel.name = "OrtsSchild"
	node.add_child(tafel)
	tafel.position = best
	tafel.rotation.y = PI + (0.25 if best.x > LP.MITTE.x else -0.25)   # zu denen, die aus dem Wald heimkommen
	fk.teil(tafel, BAU224, "OrtsSchild", Vector3.ZERO)
	fk.kollision(tafel, [[Vector3(3.1, 2.3, 0.35), Vector3(0, 1.15, 0)]])
	tafel_name = fk.schild(tafel, "", Vector3(0, 1.82, -0.13), 70, Color(0.3, 0.16, 0.06))
	tafel_name.width = 640
	tafel_zahl = fk.schild(tafel, "", Vector3(0, 1.16, -0.12), 46, Color(0.3, 0.16, 0.06))


# ---------------------------------------------------------------- Leute

func _mensch(i: int) -> Dictionary:
	var nm := "Dorf%d" % (i + 1)
	var n := Node3D.new()
	n.name = "DorfMensch%d" % (i + 1)
	n.set_meta("darf_rein", true)
	n.set_meta("baustelle", true)
	node.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	stueck(nm, k)
	var f := {"i": i, "n": n, "k": k, "kopf": stueck(nm + "Kopf", k), "arm_l": stueck(nm + "ArmL", k), "arm_r": stueck(nm + "ArmR", k), "beine": [stueck(nm + "BeinL", k), stueck(nm + "BeinR", k)],
		"blase": fk.blase(n, 2.0 if i == 2 else 2.5), "rede": 0.0, "spruch": 6.0 + i * 5.0, "da": false, "jubel": 0.0, "schritt": 0.0}
	n.position = _wohin(f)
	main.laufregel.dazu(n, 1.3, {"aus": func(): return f.da})
	return f


## Wohin er gerade will. Hängt nur an der Uhr, darum gehen alle bei allen gleich: tagsüber vor ein Haus oder ans Feuer, nachts ans Feuer
func _wohin(f: Dictionary) -> Vector3:
	if f.has("gast"):
		return f.gast
	var feuer: Vector3 = main._flat(main.FIRE_POS) + Vector3.FORWARD.rotated(Vector3.UP, 0.4 + f.i * 1.05) * 5.6
	if main.day_time > 0.82 or main.day_time < 0.22:
		return feuer
	var b: Node = main.baustellen
	var l: Array = b.BAU.keys().filter(func(k): return b.steht(k) and not k in b.SPASS)
	var nr := int((main.day_time * TAG_S + f.i * 13.0) / HALT)
	var h := absi(hash([tag(), nr, f.i]))
	if l.is_empty() or h % 5 == 0:
		return feuer
	var g: Array = b._grund(l[h % l.size()])
	return main._flat(g[0] * Vector3((float(f.i) - 2.5) * 0.9, 0, -g[2] * 0.5 - 1.3))


func _einer(f: Dictionary, delta: float) -> void:
	var n: Node3D = f.n
	var ziel := _wohin(f)
	var eilt: bool = f.has("gast") or f.i == 2
	f.da = gehen(f, ziel, TEMPO * (2.6 if eilt else 1.0), delta)
	n.visible = fk.nah(n, 70.0)
	if not n.visible:
		return
	var nahe: bool = fk.nah(n, 6.0)
	f.jubel = maxf(0.0, f.jubel - delta)
	f.kopf.rotation = Vector3.ZERO
	f.k.position.y = 0.0
	if not f.da:
		FIGUREN.schritt(f.beine, f.schritt, 0.85 if eilt else 0.5)
		f.arm_l.rotation.x = -sin(f.schritt) * 0.55
		f.arm_r.rotation.x = sin(f.schritt) * 0.55
		f.k.position.y = absf(sin(f.schritt)) * 0.05
	else:
		FIGUREN.schritt(f.beine, 0.0, 0.0)
		f.arm_l.rotation.x = 0.06 * sin(t * 1.3 + f.i)
		f.arm_r.rotation.x = 0.08 * sin(t * 1.1 + f.i)
		f.kopf.rotation.y = sin(t * 0.6 + f.i * 2.0) * 0.5
		if f.jubel > 0.0:
			f.arm_l.rotation.x = 2.7 + sin(t * 12.0 + f.i) * 0.3
			f.arm_r.rotation.x = 2.7 - sin(t * 12.0 + f.i) * 0.3
			f.k.position.y = absf(sin(t * 7.0 + f.i)) * 0.28
			if f.has("gast"):   # Tanz beim Richtfest
				n.rotation.y += delta * (2.4 if f.i % 2 == 0 else -2.4)
		elif f.has("arm"):   # Richtfest: Krug in der Hand (richtfest.gd)
			f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, f.arm, 0.9)
			n.rotation.y = lerp_angle(n.rotation.y, f.blick, minf(1.0, delta * 4.0))
		elif nahe:  # dreht sich zu dir und winkt
			var d: Vector3 = main.local_player.global_position - n.position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 3.0))
			f.kopf.rotation.y = 0.0
			if fmod(t + f.i * 1.7, 9.0) < 1.8:
				f.arm_r.rotation.x = 2.6
				f.arm_r.rotation.z = sin(t * 11.0) * 0.35
			else:
				f.arm_r.rotation.z = 0.0
	_spricht(f, delta, nahe)


func _spricht(f: Dictionary, delta: float, nahe: bool) -> void:
	if f.rede > 0.0:
		f.rede -= delta
		if f.rede <= 0.0:
			f.blase.visible = false
		return
	if not nahe or main.overlay_kind != "" or not main.tutor.fertig() or f.has("gast"):
		return
	f.spruch -= delta
	if f.spruch <= 0.0:
		f.spruch = randf_range(35.0, 70.0)
		sagt(f, tr(SAETZE[f.i].pick_random()))


func sagt(f: Dictionary, text: String, sek := 0.0) -> void:
	f.blase.text = text
	f.blase.visible = true
	f.rede = sek if sek > 0.0 else 2.6 + text.length() * 0.05


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if stufe_bei(0) != 0 or stufe_bei(AB[3]) != 3 or stufe_bei(999) != 5:
		f.append("dorf Stufen")
	var war := [main.baustellen.alle, main.prog.get("gebaut"), main.prog.get("baustelle")]
	main.baustellen.alle = false
	main.prog["gebaut"] = {}
	main.prog["baustelle"] = {}
	for s in 6:
		zwang = s
		var l := _plaetze(s)
		if l.size() != ZELTE[s] or l.any(func(k): return k in main.baustellen.dran()):
			f.append("dorf Zelte %d %s" % [s, l])
	zwang = -1
	acc = 0.0
	_abgleich()
	if zelte.size() != 3 or leute.size() != 1 or steht_auf != 0:
		f.append("dorf am Anfang: %d Zelte, %d Leute" % [zelte.size(), leute.size()])
	main.baustellen.alle = war[0]
	for i in [1, 2]:
		if war[i] == null:
			main.prog.erase(["", "gebaut", "baustelle"][i])
		else:
			main.prog[["", "gebaut", "baustelle"][i]] = war[i]
	steht_auf = -1
	_abgleich()
	if not zelte.is_empty() or leute.size() != 6:
		f.append("dorf fertig: %d Zelte, %d Leute" % [zelte.size(), leute.size()])
	return f


var kamera: Camera3D
func _von_oben(von: Vector3, zu: Vector3) -> void:
	if kamera == null:
		kamera = Camera3D.new()
		kamera.fov = 60.0
		main.add_child(kamera)
	kamera.look_at_from_position(von, zu)
	kamera.current = true


func posen() -> void:
	for s in [0, 1, 3, 5]:
		main.shot_posen.append(["do_platz%d" % s, func():
			zwang = s
			main.day_time = 0.4
			acc = 0.0
			main._pose(LP.MITTE + Vector3(4.0, 0.1, 24.0), LP.MITTE + Vector3(0, 0.5, 2.0), 0.0)
			_von_oben(LP.MITTE + Vector3(10.0, 34.0, 52.0), LP.MITTE + Vector3(0, 0, 6.0))
			await get_tree().create_timer(1.5).timeout])
		main.shot_posen.append(["do_strasse%d" % s, func():
			main._pose(LP.MITTE + Vector3(1.5, 0.1, LP.PLATZ_R + 22.0), LP.MITTE + Vector3(0, 1.5, 0), 0.0)
			_von_oben(LP.MITTE + Vector3(1.0, 5.5, LP.PLATZ_R + 30.0), LP.MITTE + Vector3(0, 1.0, LP.PLATZ_R))
			await get_tree().create_timer(1.0).timeout])
		main.shot_posen.append(["do_schild%d" % s, func():
			kamera.current = false
			main.local_player.cam.make_current()
			main._pose(tafel.global_transform * Vector3(0.8, 0.1, -4.6), tafel.global_transform * Vector3(0, 1.5, 0), 0.0)
			await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["do_zelt", func():
		zwang = 1
		acc = 0.0
		await get_tree().create_timer(1.6).timeout
		var n: Node3D = zelte.values()[0]
		main._pose(n.global_transform * Vector3(1.0, 0.1, -6.5), n.global_transform * Vector3(0, 0.8, 0), 0.0)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["do_leute", func():
		zwang = 5
		acc = 0.0
		await get_tree().create_timer(1.3).timeout
		for f in leute:
			f["gast"] = LP.MITTE + Vector3(-2.5 + f.i, 0, 36.0)
			f.n.position = f.gast
			f.n.rotation.y = PI
		main._pose(LP.MITTE + Vector3(0, 0.1, 41.5), LP.MITTE + Vector3(0, 1.1, 36.0), 0.0)
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["do_jubel", func():
		for f in leute:
			f.jubel = 9.0
		await get_tree().create_timer(0.6).timeout])
