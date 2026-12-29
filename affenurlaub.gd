extends "res://spassort.gd"
## Runde 215: Affen machen Urlaub im Camp. Zwei Liegen, ein Schirm, ein Koffer voller Aufkleber. An zwei von drei Camp-Tagen sind Gäste da und haben Wünsche:
## Bananen, Sonnencreme, Fächeln, ein Urlaubsfoto. Jeder erfüllte Wunsch ist ein Stern, fünf Sterne sind eine Postkarte für eure Tafel.
## Am freien Tag liegt nur ein Handtuch da. Reserviert! Der Host denkt sich die Wünsche aus. Daten: main.prog.affenurlaub {s: Sterne, k: Karten}

const PLATZ := AABB(Vector3(-2.8, 0, -2.2), Vector3(5.6, 3.0, 4.4))
const RINGE := [44.0, 50.0, 56.0, 62.0]
const TG := "tiere215"
const GAST := [["Onkel Ananas", Vector3(-1.75, 0, 0.35), 0.0], ["Tante Mango", Vector3(0.05, 0, 0.35), 0.0], ["Neffe Knips", Vector3(1.9, 0, -0.9), 0.5]]
const TAFEL := Vector3(1.75, 0, 1.6)
## [Satz, Sache aus der Tasche oder "", Prompt, so oft drücken, Dank]
const WUNSCH := [
	["Kellner! Eine Banane, bitte. Gerührt, nicht geschüttelt!", "banane", "Eine Banane servieren", 1, "Mmmh! Sie schmeckt nach Urlaub!"],
	["Mein Rücken brennt! Sonnencreme, bitte! Ich habe nur keinen Rücken ohne Fell.", "", "Sonnencreme auftragen", 6, "Aaah! Jetzt rieche ich wie ein Kokos-Kuchen."],
	["Es ist sooo heiß. Könnte mich jemand fächeln? Bitte? Danke!", "", "Luft zufächeln", 6, "Herrlich! Wie zu Hause auf dem Ast."],
	["Ein Kokosnuss-Getränk! Mit Schirmchen! Und Schirmchen!", "kokos", "Eine Kokosnuss bringen", 1, "Das Schirmchen esse ich zuerst!"],
	["Das Meer ist zu weit weg. Könnten Sie es näher stellen?", "", "Meeresrauschen machen", 4, "Schhhh ... schhhh ... Ja! Jetzt höre ich es!"],
	["Mein Kopfkissen ist zu laut. Bitte ausschütteln!", "", "Das Kissen ausschütteln", 5, "Viel besser. Jetzt flüstert es nur noch."],
	["Animation! Ich will Animation! Tanzen Sie mal!", "", "Einen Tanz vorführen", 5, "Bravo! Peinlich, aber bravo!"],
]
const KARTEN := ["Liebe Mama, das Camp ist toll. Die Leute hacken den ganzen Tag. Keiner weiß, warum.", "Liebe Mama, das Essen ist gut. Wir haben es selbst mitgebracht. Aus ihrem Lager.", "Liebe Mama, das Wetter ist schön. Das Meer ist aus Holz.", "Liebe Mama, hier gibt es fünf Sterne. Ich habe einen davon gegessen.", "Liebe Mama, wir bleiben für immer. Sag es noch keinem."]
const WARTE_WUNSCH := 14.0

var gaeste: Array = []
var blase: Label3D
var tafel: Label3D
var foto_t := 6.0
var kamera: Node3D
var da := false
var uhr := 0.0
var danke_t := 0.0
var wedel := 0.0
# Stand vom Host: [Gast, Wunsch, gedrückt], leer = gerade keiner
var wunsch: Array = []
var neu_t := 5.0              # Host
var letzte := -1


func offen() -> bool:
	return alle or int(main.unlocked_zone) >= 4


func besuch() -> bool:
	return int(main.draussen.klima.tage()) % 3 != 2


func dd() -> Dictionary:
	return main.prog.get("affenurlaub", {})


func bauen() -> void:
	node = Node3D.new()
	node.name = "AffenUrlaub"
	main.add_child(node)
	for x in [-1.75, 0.05]:
		_t("UrLiege", Vector3(x, 0, 0.35)).rotation.y = 0.0
	_t("UrSchirm", Vector3(-0.85, 0, 1.0))
	_t("UrTuch", Vector3(1.75, 0, 0.25))
	_t("UrKoffer", Vector3(-2.35, 0, -1.2)).rotation.y = 0.5
	var t := _t("FuTafel", TAFEL)
	t.scale = Vector3(0.95, 0.95, 0.95)
	# die Kreide-Taktik der Fußballer verschwindet unter einem Blatt Papier
	var blatt := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(1.56, 1.04, 0.02)
	blatt.mesh = q
	blatt.material_override = fk.mat(Color(0.96, 0.92, 0.8))
	blatt.position = TAFEL + Vector3(0, 1.38, -0.09)
	node.add_child(blatt)
	tafel = fk.schild(node, "", TAFEL + Vector3(0, 1.38, -0.11), 30, Color(0.3, 0.18, 0.1))
	tafel.width = 320.0
	tafel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fk.kollision(node, [[Vector3(0.7, 0.45, 1.4), Vector3(-1.75, 0.22, 0.35)], [Vector3(0.7, 0.45, 1.4), Vector3(0.05, 0.22, 0.35)], [Vector3(1.7, 2.0, 0.12), TAFEL + Vector3(0, 1.0, 0)], [Vector3(0.85, 0.6, 0.3), Vector3(-2.35, 0.3, -1.2)]])
	fk.verstecken(self)


func _t(nm: String, pos: Vector3, eltern: Node3D = null) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(eltern if eltern else node, TG, nm, pos)
	mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = 80.0
	return mi


func _gaeste(an: bool) -> void:
	da = an
	for f in gaeste:
		f.n.queue_free()
	gaeste = []
	if blase:
		blase.queue_free()
		blase = null
	if not an:
		return
	for i in GAST.size():
		var f: Dictionary = FIG.bauen(main, node, "affe", GAST[i][1], GAST[i][2])
		f.n.set_meta("darf_rein", true)
		_t("UrBrille", Vector3(0, 0.2, -0.33), f.kopf)
		if i < 2:   # liegt auf der Liege, Kopf auf dem hohen Ende
			f.n.position += Vector3(0, 0.42, -0.35)
			f.k.rotation.x = 1.15
		gaeste.append(f)
	kamera = _t("UrKamera", Vector3(0, -0.62, -0.05), gaeste[2].arm_r)
	blase = fk.blase(node, 0.0)
	blase.visible = false


func _tafel() -> void:
	var s := int(dd().get("s", 0))
	var k := int(dd().get("k", 0))
	tafel.text = tr("CAMP AM FEUER\n%s\nPostkarten: %d") % ["★".repeat(s) + "☆".repeat(5 - s), k] if besuch() else tr("Heute Ruhetag. Das Handtuch ist RESERVIERT!")


func _process(delta: float) -> void:
	if not ort_da() or main.local_player == null:
		return
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	if headless:
		return
	var nah_: bool = fk.nah(node, 32.0) and besuch()
	if nah_ != da:
		_gaeste(nah_)
		_tafel()
	if not da:
		if fmod(uhr, 1.0) < delta:
			_tafel()
		return
	danke_t = maxf(0.0, danke_t - delta)
	wedel = maxf(0.0, wedel - delta)
	for i in gaeste.size():
		var f: Dictionary = gaeste[i]
		var will_: bool = not wunsch.is_empty() and int(wunsch[0]) == i
		f.kopf.rotation.y = 0.25 * sin(uhr * 0.6 + i * 2.0)
		if i < 2:
			f.arm_r.rotation.x = 2.7 + 0.35 * sin(uhr * 7.0) if will_ else 0.25
			f.arm_l.rotation.x = 0.25 + (0.4 * sin(uhr * 11.0) if danke_t > 0.0 else 0.0)
			f.bein_l.rotation.x = 0.12 * sin(uhr * 1.7 + i)
		else:
			var zu: Vector3 = node.to_local(main.local_player.global_position) - f.n.position
			f.n.rotation.y = lerp_angle(f.n.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 3.0))
			f.arm_r.rotation.x = 1.7 + (0.3 * sin(uhr * 7.0) if will_ else 0.0)
			f.arm_l.rotation.x = 1.5
			f.k.position.y = 0.08 * absf(sin(uhr * 3.0))
	foto_t -= delta
	if foto_t <= 0.0:
		foto_t = randf_range(14.0, 24.0)
		if fk.nah(node, 9.0):
			main.play_sfx("kamera", kamera.global_position)
			main.chips(kamera.global_position + Vector3(0, 0.3, 0), Color(1, 1, 0.9), 14)
			if wunsch.is_empty() and danke_t <= 0.0:
				_sagt(2, ["Bitte lächeln! Sagt mal: Banaaane!", "Noch eins! Diesmal mit weniger Gesicht!", "Das wird das neue Titelbild vom Affen-Blatt!"][randi() % 3], 3.5)
	if blase.visible and wunsch.is_empty() and danke_t <= 0.0:
		blase.visible = false


func _sagt(i: int, text: String, sek: float) -> void:
	if blase == null:
		return
	blase.text = text
	blase.position = GAST[i][1] + Vector3(0, 2.3 if i == 2 else 1.7, 0)
	blase.visible = true
	danke_t = sek


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	if not wunsch.is_empty():
		if not besuch() or not main.players_node.get_children().any(func(p): return p.global_position.distance_to(node.global_position) < 30.0):
			neu_t = WARTE_WUNSCH
			wunsch_fx.rpc([])
		return
	neu_t -= delta
	if neu_t > 0.0 or not besuch() or not main.players_node.get_children().any(func(p): return p.global_position.distance_to(node.global_position) < 14.0):
		return
	letzte = (letzte + 1 + randi() % (WUNSCH.size() - 1)) % WUNSCH.size()
	wunsch_fx.rpc([randi() % 2, letzte, 0])


@rpc("any_peer", "call_local", "reliable")
func req_dienst() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and not wunsch.is_empty() and spieler_nah(s, 7.0) and not Time.get_ticks_msec() - int(griff.get(s, -999)) < 200:
		griff[s] = Time.get_ticks_msec()
		dienst(s)


var griff := {}


func dienst(s: int) -> void:
	var w: Array = WUNSCH[wunsch[1]]
	if w[1] != "":
		if main.hat(s, w[1]) < 1:
			main._tell(s, "Dafür brauchst du: %s." % main.ITEMS[w[1]].name)
			return
		main.nimm(s, w[1], 1)
		main._send_inv(s)
	var n: int = wunsch[2] + 1
	if n < int(w[3]):
		wunsch_fx.rpc([wunsch[0], wunsch[1], n])
		return
	var e := dd().duplicate()
	e["s"] = int(e.get("s", 0)) + 1
	var karte_ := int(e.s) >= 5
	if karte_:
		e["s"] = 0
		e["k"] = int(e.get("k", 0)) + 1
	main.prog["affenurlaub"] = e
	main.sync_prog.rpc(main.prog)
	neu_t = WARTE_WUNSCH
	if fk.heute_frei(s, "affenurlaub", 5):
		fk.heute_plus(s, "affenurlaub")
		var g: float = fk.preis(1.5)
		main.money += g
		main._tell(s, "Trinkgeld von den Affen: %s" % main.fmt(g))
	dank_fx.rpc(wunsch[0], wunsch[1], int(e.get("k", 0)) if karte_ else 0)


func fuer_neue(id: int) -> void:
	if not wunsch.is_empty():
		wunsch_fx.rpc_id(id, wunsch)


@rpc("authority", "call_local", "reliable")
func wunsch_fx(w: Array) -> void:
	var neu: bool = wunsch.is_empty() or w.is_empty() or w[2] == 0
	wunsch = w
	if w.is_empty() or not da:
		return
	if neu:
		_sagt(w[0], WUNSCH[w[1]][0], 0.0)
		main.play_sfx("klingel", node.global_position, -4.0, 1.2)
	else:
		main.play_sfx(["wusch", "slap", "raschel"][w[1] % 3], node.global_position, -4.0, 1.1)
		main.chips(node.to_global(GAST[w[0]][1] + Vector3(0, 0.9, 0)), Color(0.95, 0.95, 0.9), 6)


@rpc("authority", "call_local", "reliable")
func dank_fx(i: int, w: int, karte_: int) -> void:
	wunsch = []
	if not da:
		return
	_tafel()
	_sagt(i, KARTEN[karte_ % KARTEN.size()] if karte_ > 0 else WUNSCH[w][4], 7.0 if karte_ > 0 else 4.0)
	main.play_sfx("fanfare" if karte_ > 0 else "perfekt", node.global_position, -3.0)
	main.chips(node.to_global(GAST[i][1] + Vector3(0, 1.4, 0)), Color(1.0, 0.85, 0.3), 18)
	if karte_ > 0:
		main.confetti_at(node.to_global(Vector3(0, 2.5, 0)))


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if node == null or not node.visible or not fk.nah(node, 8.0):
		return []
	if da:
		for i in GAST.size():
			if (wunsch.is_empty() and i == 2 or not wunsch.is_empty() and wunsch[0] == i) and fk.schaut(node.to_global(GAST[i][1] + Vector3(0, 0.8, 0)), 3.8, 0.78):
				return ["gast", i]
	return ["tuch"] if not da and fk.schaut(node.to_global(Vector3(0, 0.4, 0.3)), 3.6, 0.78) else []


func prompt(t: Array) -> String:
	if t[0] == "tuch":
		return "Auf dem Handtuch steht: Reserviert. Die Affen kommen morgen wieder."
	if wunsch.is_empty():
		return "[E] Für das Urlaubsfoto posieren"
	var w: Array = WUNSCH[wunsch[1]]
	return "[E] " + tr(w[2]) + (" (%d/%d)" % [wunsch[2], w[3]] if w[3] > 1 else "")


func use(t: Array) -> void:
	if t[0] != "gast":
		return
	if wunsch.is_empty():
		foto_t = 0.0
	else:
		req_dienst.rpc_id(1)


func tier_liste() -> Array:
	var l := []
	for i in gaeste.size():
		l.append(["urlaub%d" % i, gaeste[i].n, 1.3 if i < 2 else 1.75, "affe", GAST[i][0], gaeste[i].kopf])
	return l


func tier_von(t: Array) -> String:
	return "urlaub%d" % t[1] if t[0] == "gast" and wunsch.is_empty() else ""


func selbsttest() -> Array:
	var f := []
	var merk := [dd().duplicate(), main.inv.duplicate(true), main.money, main.prog.get("tag_limit"), wunsch]
	main.prog["affenurlaub"] = {"s": 4, "k": 0}
	wunsch = [0, 1, 0]
	for i in int(WUNSCH[1][3]):
		dienst(1)
	if int(dd().k) != 1 or int(dd().s) != 0 or not wunsch.is_empty():
		f.append("affenurlaub: keine Postkarte %s" % dd())
	main.inv[1] = {}
	var regal: Variant = main.prog.get("regal")
	main.prog.erase("regal")
	wunsch = [0, 0, 0]
	dienst(1)
	if int(dd().s) != 0:
		f.append("affenurlaub: Banane aus dem Nichts")
	if regal != null:
		main.prog["regal"] = regal
	for w in WUNSCH:
		if w[1] != "" and not main.ITEMS.has(w[1]):
			f.append("affenurlaub: %s gibt es nicht" % w[1])
	main.prog["affenurlaub"] = merk[0]
	main.inv = merk[1]
	main.money = merk[2]
	main.prog.erase("tag_limit")
	if merk[3] != null:
		main.prog["tag_limit"] = merk[3]
	wunsch = merk[4]
	return f


func posen() -> void:
	main.shot_posen.append(["affenurlaub", func():
		main.day_time = 0.45
		for i in 600:
			if node.visible:
				break
			await get_tree().process_frame
		main.prog["affenurlaub"] = {"s": 3, "k": 2}
		main._pose(node.to_global(Vector3(1.0, 0, -4.4)), node.to_global(Vector3(-0.2, 0, 0.3)), -0.1)
		await get_tree().create_timer(2.0).timeout
		wunsch_fx([0, 1, 0])
		await get_tree().create_timer(0.8).timeout])
