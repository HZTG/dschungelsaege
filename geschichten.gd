extends Node3D
## Update 64 Geschichten & Geheimnisse: Opa Ewald am Lagerfeuer (Kapitel der Dschungel-Sage, Zonen-Auftraege, nachts
## Lagerfeuer-Geschichten, Abzeichen), 8 Hoehlenmalereien mit Schatz-Hinweisen und vergrabenen Schaetzen,
## Sternwarte mit Sternbildern zum Nachzeichnen. main.gd legt den Knoten als "Geschichten" auf jedem Rechner an.

var main: Node
var headless := false

const GLB := "res://models/geschichten.glb"  # art/geschichten.py
const LP := preload("res://lagerplan.gd")
const WARTE_POS := Vector3(LP.PLAN.Sternwarte[0], 0, LP.PLAN.Sternwarte[1])
const BILD_ZONES := [2, 3, 4, 5, 6, 7, 8, 9]
const BILD_ICON := ["tool0", "affe", "affenkoenig", "ent", "fee", "item_kokos", "x_altar", "st_kapi"]
const BILD_TEXT := [
	"Ein Mensch mit Axt vor riesigen Bäumen. Daneben Striche: viele, viele Bäume.",
	"Affen, die Holz klauen. Einer trägt eine Banane wie eine Krone.",
	"Ein Affe mit echter Krone auf einem Berg aus Bananen. Alle verbeugen sich.",
	"Ein Baum mit Gesicht, der läuft! Die Menschen rennen weg und lachen.",
	"Ein kleines Licht mit Flügeln zeigt den Weg durch den dunklen Wald.",
	"Kokosnüsse fallen von oben. Ein Mensch liegt platt, die anderen helfen ihm hoch.",
	"Ein Steinkreis. In der Mitte schwebt ein goldenes Blatt über allem.",
	"Ein dickes, gemütliches Tier trägt die Menschen nach Hause. Alle schlafen.",
]
const DIRS := [[Vector3(0, 0, -1), "Norden"], [Vector3(1, 0, 0), "Osten"], [Vector3(0, 0, 1), "Sueden"], [Vector3(-1, 0, 0), "Westen"]]
const SCHATZ_M := 18.0
const KAPITEL := [
	[1, "Kapitel 1: Die erste Axt", "Vor langer Zeit kam ein Holzfäller in den Dschungel. Er hatte nur eine stumpfe Axt und einen riesigen Bart. Die Affen lachten ihn aus. Aber er fällte Baum um Baum, baute ein Feuer und dann ein Lager. So fing alles an: genau hier, wo wir jetzt sitzen."],
	[5, "Kapitel 2: Der Affen-König", "Je tiefer er kam, desto frecher wurden die Affen. Sie hatten einen König, der auf einem Berg aus Bananen sass. Der Holzfäller brachte ihm Geschenke, und der König lachte so laut, dass Kokosnüsse von den Palmen fielen. Seitdem sind sie Freunde. Meistens."],
	[10, "Kapitel 3: Der wandernde Baum", "Eines Nachts hörte er Schritte. Ein Baum lief durch den Wald! Der alte Ent bewacht die Mitte des Dschungels. Er ist nicht böse, nur sehr, sehr müde. Wer ihn fällt, bekommt seinen Segen, sagt man."],
	[15, "Kapitel 4: Das goldene Blatt", "Hinter dem Vulkan fand er Ruinen und einen Altar aus Stein. Darüber schwebte ein goldenes Blatt. Wer den Dschungel einmal ganz fällt, darf es berühren, und alles fängt von vorne an. Nur stärker. Das nennen wir eine neue Saison."],
	[20, "Kapitel 5: Der Mega-Baum", "Ganz im Norden steht der Mega-Baum. Seine Krone kratzt am Himmel. Er wehrt sich mit Wurzeln und Nüssen, aber er ist nicht gemein: Er will nur sehen, ob ihr zusammenhaltet. Ich hab ihn nie geschafft. Vielleicht schafft ihr es. Dann steht euer Name auf dem Denkmal."],
]
const TALES := [
	"Einmal hat Bongo so laut getrommelt, dass alle Kokosnüsse im Camp gleichzeitig runterfielen. Fritz hat drei Tage lang nur Kokos gegessen.",
	"Weisst du, warum Gnom Gustav kichert? Er hat mal einem Affen die Banane geklaut. Seitdem jagen sie sich. Seit 40 Jahren.",
	"Die Gummi-Enten sind nicht von hier. Die kamen mit einem Sturm. Wer alle findet, hört sie nachts singen. Behauptet Fritz.",
	"Mein erster Baum hat drei Tage gebraucht. Mit einer Löffel-Axt! Heute macht ihr das mit einem Schlag. Pah.",
	"Die Glühwürmchen erzählen sich Geschichten durch Blinken. Wenn du lange genug hinschaust, verstehst du eine.",
	"Im Vulkan wohnen keine Drachen. Glaub ich. Aber warum ist der Stein dann immer so warm?",
	"Der Pfau war früher grau. Dann hat er einmal ganz lange in den Sonnenuntergang geschaut.",
	"Wenn ein Baum fällt und keiner zuschaut, macht er trotzdem Holz. Das ist das Geheimnis vom Sägewerk.",
	"Ich hatte auch mal eine Katze. Sie hat jeden Abend eine Maus gebracht. Und einmal einen Goldbarren. Keine Ahnung, woher.",
	"Die Sterne da oben sind Funken von Lagerfeuern, die vor langer Zeit gebrannt haben. Jeder Holzfäller bekommt einen.",
]
## Sternbilder: Punkte in 0..1 und Linien in Klick-Reihenfolge
const STERNBILDER := [
	{"name": "Die Axt", "p": [[0.3, 0.85], [0.45, 0.6], [0.6, 0.35], [0.7, 0.2], [0.8, 0.3], [0.62, 0.5]]},
	{"name": "Der Affe", "p": [[0.5, 0.2], [0.4, 0.35], [0.5, 0.55], [0.35, 0.8], [0.65, 0.8], [0.7, 0.4]]},
	{"name": "Die Krone", "p": [[0.2, 0.7], [0.25, 0.35], [0.4, 0.55], [0.5, 0.25], [0.6, 0.55], [0.75, 0.35], [0.8, 0.7]]},
	{"name": "Das Kapi", "p": [[0.2, 0.55], [0.3, 0.4], [0.55, 0.38], [0.78, 0.45], [0.8, 0.62], [0.3, 0.65]]},
	{"name": "Die Eule", "p": [[0.4, 0.3], [0.6, 0.3], [0.68, 0.55], [0.5, 0.8], [0.32, 0.55]]},
	{"name": "Der Mega-Baum", "p": [[0.5, 0.9], [0.5, 0.6], [0.3, 0.45], [0.5, 0.15], [0.7, 0.45], [0.5, 0.6]]},
]
const QUEST_BASE := 20
const BADGES := [["anfang", "Erste Schritte", "Zone 2 erreicht"], ["kapitel", "Geschichten-Hoerer", "Alle 5 Kapitel gehört"],
	["bilder", "Hoehlenforscher", "Alle 8 Höhlenmalereien gefunden"], ["schatz", "Schatzjaeger", "Alle 8 Schätze ausgegraben"],
	["sterne", "Sternkundler", "Alle 6 Sternbilder nachgezeichnet"], ["quest", "Auftrags-Held", "10 Aufträge von Opa geschafft"],
	["puzzle", "Raetsel-Meister", "Alle 8 Puzzle-Truhen geöffnet"], ["aexte", "Axt-Sammler", "10 Sammler-Äxte"],
	["tier", "Tierfreund", "Alle Tiere begrüsst"], ["mega", "Mega-Faeller", "Den Mega-Baum gefällt"]]

var opa: Node3D
var opa_lbl: Label3D
var marks := {}       # Schatz-X Knoten je k
var bild_tex := {}
var fern: MeshInstance3D
var opa_tab := 0
var tale_i := 0
var star_sel: Array = []  # lokal: geklickte Punkte im aktuellen Sternbild
var star_bg: Array = []


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	_collision()
	if headless:
		return
	opa = Node3D.new()
	opa.position = opa_pos()
	var to_fire: Vector3 = (main.FIRE_POS - opa.position)
	to_fire.y = 0.0
	opa.rotation.y = atan2(-to_fire.x, -to_fire.z)  # Blender-Front = lokal -Z: Gesicht zum Feuer
	add_child(opa)
	var om := MeshInstance3D.new()
	om.mesh = main.glb_mesh(GLB, "Opa")
	opa.add_child(om)
	opa_lbl = main._label("Opa Ewald\n[E] Geschichten", Vector3(0, 2.5, 0), opa, 38)
	opa_lbl.modulate = Color(1, 0.9, 0.6)
	var w := MeshInstance3D.new()
	w.mesh = main.glb_mesh(GLB, "Sternwarte")
	w.position = WARTE_POS
	w.rotation.y = LP.dreh("Sternwarte")
	add_child(w)
	fern = MeshInstance3D.new()
	fern.mesh = main.glb_mesh(GLB, "Fernrohr")
	fern.position = Vector3(0, 2.7, 0.3)
	w.add_child(fern)
	var wl: Label3D = main._label("STERNWARTE\n[E] nachts Sterne gucken", Vector3(0, 5.2, 0), w, 64)
	wl.modulate = Color(0.7, 0.8, 1.0)
	for k in BILD_ZONES.size():
		_build_bild(k)
		var x := MeshInstance3D.new()
		x.mesh = main.glb_mesh(GLB, "SchatzX")
		x.position = schatz_pos(k)
		add_child(x)
		marks[k] = x
	refresh()


func _face_camp(p: Vector3) -> float:
	var d: Vector3 = (main.CENTER - p).normalized()
	return atan2(-d.x, -d.z)


func opa_pos() -> Vector3:
	return main._flat(main.FIRE_POS) + Vector3(-2.9, 0, -2.4)


func bild_pos(k: int) -> Vector3:
	var z: int = BILD_ZONES[k]
	var a := 2.1 * z + PI
	return main._flat(main.lichtung_pos(z)) + Vector3(sin(a), 0, cos(a)) * 7.5


func schatz_pos(k: int) -> Vector3:
	return bild_pos(k) + DIRS[k % 4][0] * SCHATZ_M


func clear_spots() -> Array:
	var a := [[WARTE_POS, 4.5], [opa_pos(), 1.5]]
	for k in BILD_ZONES.size():
		a.append([bild_pos(k), 2.8])
		a.append([schatz_pos(k), 1.8])
	return a


func _collision() -> void:
	var sb := StaticBody3D.new()
	add_child(sb)
	for pos in [WARTE_POS]:
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(0.3, 2.6, 0.3)
				cs.shape = bs
				cs.position = pos + Vector3(sx * 1.45, 1.3, sz * 1.45)
				sb.add_child(cs)
	var top := CollisionShape3D.new()
	var tb := BoxShape3D.new()
	tb.size = Vector3(3.2, 0.2, 3.2)
	top.shape = tb
	top.position = WARTE_POS + Vector3(0, 2.6, 0)
	sb.add_child(top)
	for k in BILD_ZONES.size():
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 1.1
		cs.shape = sp
		cs.position = bild_pos(k) + Vector3(0, 0.9, 0)
		sb.add_child(cs)


func _build_bild(k: int) -> void:
	var r := Node3D.new()
	r.position = bild_pos(k)
	var to_l: Vector3 = main._flat(main.lichtung_pos(BILD_ZONES[k])) - r.position
	r.rotation.y = atan2(-to_l.x, -to_l.z)  # Bildflaeche (lokal -Z) zur Lichtung
	add_child(r)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, "Malfels")
	r.add_child(m)
	var sp := Sprite3D.new()
	sp.texture = _ocker(BILD_ICON[k])
	sp.pixel_size = 0.0085
	sp.position = Vector3(0, 1.0, -0.68)
	sp.rotation.y = PI
	sp.shaded = true
	r.add_child(sp)


## Icon als roetliche Felsmalerei (nur die Form, Ocker-Farbe)
func _ocker(icon: String) -> Texture2D:
	var t: Texture2D = main.icon_tex(icon)
	if t == null:
		return null
	var img: Image = t.get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var l := (c.r + c.g + c.b) / 3.0
			img.set_pixel(x, y, Color(0.62 - l * 0.15, 0.26 - l * 0.05, 0.14, c.a * 0.85))
	return ImageTexture.create_from_image(img)


## sync_prog ruft das auf
func refresh() -> void:
	if headless:
		return
	var dug: Array = main.prog.get("schaetze", [])
	for k in marks:
		marks[k].visible = not k in dug


# ---------------------------------------------------------------- Werte

func _list(key: String, name: String) -> Array:
	return main.prog.get(key, {}).get(name, [])


func quest() -> Dictionary:
	var q: Dictionary = main.prog.get("quest", {})
	if q.is_empty():
		q = {"z": 1, "n": 0}
	return q


func quest_need(z: int) -> int:
	return QUEST_BASE + 2 * z


func badge_has(id: String, name: String) -> bool:
	match id:
		"anfang":
			return main.unlocked_zone >= 2
		"kapitel":
			return _list("kapitel", name).size() >= KAPITEL.size()
		"bilder":
			return main.prog.get("bilder", []).size() >= BILD_ZONES.size()
		"schatz":
			return main.prog.get("schaetze", []).size() >= BILD_ZONES.size()
		"sterne":
			return main.prog.get("sternbilder", []).size() >= STERNBILDER.size()
		"quest":
			return int(main.prog.get("quests_done", 0)) >= 10
		"puzzle":
			return main.prog.get("puzzle", []).size() >= main.werkstatt.PUZ_ZONES.size()
		"aexte":
			return main.aexte.owned().size() >= 10
		"tier":
			return main.tiere._is_tierfreund(name)
		"mega":
			return not main.prog.get("denkmal", []).is_empty()
	return false


func dmg_mult(peer: int) -> float:
	return 1.05 if main._srv_buff(peer, "geschichte") else 1.0


# ---------------------------------------------------------------- Host

## main: jeder gefaellte Baum (Zone) zaehlt fuer Opas Auftrag
func on_fell(zone: int) -> void:
	if not multiplayer.is_server() or main.prog.is_empty():
		return
	var q := quest()
	if zone != int(q.z):
		return
	q.n = int(q.n) + 1
	main.prog["quest"] = q
	if int(q.n) >= quest_need(int(q.z)):
		var z := int(q.z)
		var m: float = main.zone_value(z) * 60.0 * main.mill_mult()
		main.money += m
		main.prog["quests_done"] = int(main.prog.get("quests_done", 0)) + 1
		main.prog["quest"] = {"z": mini(z + 1, main.unlocked_zone), "n": 0}
		main._send_team(0, "Opas Auftrag geschafft: %d Bäume in Zone %d! +%s Geld. Opa hat einen neuen Auftrag." % [quest_need(z), z, main.fmt(m)])
		main.sync_prog.rpc(main.prog)
	elif int(q.n) % 5 == 0:
		main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_kapitel(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= KAPITEL.size() or main.unlocked_zone < int(KAPITEL[i][0]):
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	var kd: Dictionary = main.prog.get("kapitel", {})
	var l: Array = kd.get(who, [])
	if i in l:
		return
	l.append(i)
	kd[who] = l
	main.prog["kapitel"] = kd
	main._give(s, "harz", 1)
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_tale() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not main.is_night() or main._srv_buff(s, "geschichte"):
		return
	if not main.buffs.has(s):
		main.buffs[s] = {}
	main.buffs[s]["geschichte"] = Time.get_ticks_msec() / 1000.0 + 300.0
	main._send_inv(s)
	main._tell(s, "Die Geschichte macht Mut: +5 % Schaden für 5 Minuten.")


@rpc("any_peer", "call_local", "reliable")
func req_bild(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= BILD_ZONES.size():
		return
	var s: int = main._sender()
	var l: Array = main.prog.get("bilder", [])
	if k in l:
		return
	l.append(k)
	main.prog["bilder"] = l
	var m: float = main.zone_value(maxi(BILD_ZONES[k], main.unlocked_zone)) * 20.0 * main.mill_mult()
	main.money += m
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat eine Höhlenmalerei entdeckt (%d/%d)! +%s Geld. Sie verrät ein Schatz-Versteck..." % [main._pname(s), l.size(), BILD_ZONES.size(), main.fmt(m)])


@rpc("any_peer", "call_local", "reliable")
func req_schatz(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= BILD_ZONES.size():
		return
	var s: int = main._sender()
	if not k in main.prog.get("bilder", []):
		main._tell(s, "Hier ist ein X im Boden... aber wo genau graben? Such zuerst die Höhlenmalerei in der Nähe.")
		return
	var l: Array = main.prog.get("schaetze", [])
	if k in l:
		return
	l.append(k)
	main.prog["schaetze"] = l
	var m: float = main.zone_value(maxi(BILD_ZONES[k], main.unlocked_zone)) * 100.0 * main.mill_mult()
	main.money += m
	main._give(s, "juwel", 2)
	main._give(s, "gold", 1)
	main.sync_prog.rpc(main.prog)
	schatz_fx.rpc(k)
	main._send_team(0, "SCHATZ! %s hat ausgegraben: %s Geld, 2 Juwelen, 1 Gold (%d/%d)." % [main._pname(s), main.fmt(m), l.size(), BILD_ZONES.size()])


@rpc("authority", "call_local", "reliable")
func schatz_fx(k: int) -> void:
	if headless:
		return
	var p := schatz_pos(k)
	main.chips(p + Vector3(0, 0.5, 0), Color(0.45, 0.3, 0.18), 30)
	main.chips(p + Vector3(0, 1.0, 0), Color(1, 0.85, 0.3), 30)
	main.play_sfx("klingel", p, 0.0)
	main.leben.coin_rain(p, 40.0)


@rpc("any_peer", "call_local", "reliable")
func req_stern(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= STERNBILDER.size():
		return
	var s: int = main._sender()
	if not main.is_night():
		return
	var l: Array = main.prog.get("sternbilder", [])
	if i in l:
		return
	l.append(i)
	main.prog["sternbilder"] = l
	var m: float = main.zone_value(main.unlocked_zone) * 30.0 * main.mill_mult()
	main.money += m
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat ein Sternbild entdeckt: %s (%d/%d)! +%s Geld." % [main._pname(s), STERNBILDER[i].name, l.size(), STERNBILDER.size(), main.fmt(m)])


# ---------------------------------------------------------------- Ablauf

func _process(_delta: float) -> void:
	if headless or not main.in_game:
		return
	var t := Time.get_ticks_msec() * 0.001
	if fern:
		fern.rotation.y = sin(t * 0.2) * 0.8
	if opa and opa.get_child_count() > 0:
		opa.get_child(0).rotation.x = sin(t * 0.9) * 0.02  # atmet / wippt


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var pp := Vector2(pos.x, pos.z)
	var op := opa_pos()
	if pp.distance_to(Vector2(op.x, op.z)) < 2.4:
		return ["gesch", "opa"]
	if pp.distance_to(Vector2(WARTE_POS.x, WARTE_POS.z)) < 3.0 or (pos.y > 2.0 and pp.distance_to(Vector2(WARTE_POS.x, WARTE_POS.z)) < 2.0):
		return ["gesch", "warte"]
	for k in BILD_ZONES.size():
		if BILD_ZONES[k] > main.unlocked_zone:
			continue
		var b := bild_pos(k)
		if pp.distance_to(Vector2(b.x, b.z)) < 2.8:
			return ["gesch", "bild", k]
		var x := schatz_pos(k)
		if pp.distance_to(Vector2(x.x, x.z)) < 1.8 and not k in main.prog.get("schaetze", []):
			return ["gesch", "schatz", k]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"opa":
			return "[E] Opa Ewald zuhören" + ("  (Lagerfeuer-Geschichte!)" if main.is_night() else "")
		"warte":
			return "[E] Durchs Fernrohr schauen" if main.is_night() else "Sternwarte: nachts kommen die Sterne raus"
		"bild":
			return "[E] Höhlenmalerei anschauen"
		"schatz":
			return "[E] Hier graben!" if int(t[2]) in main.prog.get("bilder", []) else "Ein X im Boden... (Höhlenmalerei in der Nähe zuerst finden)"
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"opa":
			opa_tab = 3 if main.is_night() else 0
			tale_i = randi() % TALES.size()
			main.open_overlay("opa")
		"warte":
			if main.is_night():
				star_sel.clear()
				star_bg.clear()
				main.open_overlay("sterne")
			else:
				main.notify_local("Am Tag sieht man keine Sterne. Komm nachts wieder!")
		"bild":
			var k := int(t[2])
			req_bild.rpc_id(1, k)
			main.open_overlay("bild")
			main.set_meta("bild_k", k)
		"schatz":
			req_schatz.rpc_id(1, int(t[2]))


# ---------------------------------------------------------------- Fenster

func fill_opa() -> void:
	main.overlay_title.text = "OPA EWALD"
	var body: VBoxContainer = main.overlay_body
	var me: String = main.local_player.player_name if main.local_player else ""
	var tabs := ["Kapitel", "Auftrag", "Abzeichen", "Lagerfeuer"]
	var r: HBoxContainer = main._row(body)
	for i in tabs.size():
		var tb: Button = main._btn(r, tabs[i], true, func():
			opa_tab = i
			main._fill_overlay())
		tb.theme_type_variation = "TabButton"
		tb.toggle_mode = true
		tb.button_pressed = i == opa_tab
		tb.custom_minimum_size.y = 44
	match opa_tab:
		0:
			var read: Array = _list("kapitel", me)
			for i in KAPITEL.size():
				var c: PanelContainer = main._card(body)
				var v := VBoxContainer.new()
				c.add_child(v)
				var open: bool = main.unlocked_zone >= int(KAPITEL[i][0])
				main._lbl(v, 20, Color(0.35, 0.2, 0.08) if open else Color(0.5, 0.45, 0.4)).text = KAPITEL[i][1] + ("  ✓" if i in read else "")
				var tl: Label = main._lbl(v, 16, Color(0.25, 0.15, 0.08))
				tl.text = KAPITEL[i][2] if open else "Opa: \"Das erzähl ich dir, wenn ihr Zone %d erreicht habt.\"" % int(KAPITEL[i][0])
				tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				tl.custom_minimum_size = Vector2(760, 0)
				if open and not i in read:
					req_kapitel.rpc_id(1, i)
		1:
			var q := quest()
			var z := int(q.z)
			main._lbl(body, 20, Color(1, 0.85, 0.4)).text = "Opas Auftrag: Fällt %d Bäume in Zone %d (%s)" % [quest_need(z), z, main.ZONES[z].name if z < main.ZONES.size() else ""]
			var pb := ProgressBar.new()
			pb.max_value = quest_need(z)
			pb.value = int(q.n)
			pb.custom_minimum_size = Vector2(600, 22)
			body.add_child(pb)
			main._lbl(body, 17).text = "%d / %d gefällt. Belohnung: %s Geld.  Geschafft bisher: %d Aufträge." % [int(q.n), quest_need(z), main.fmt(main.zone_value(z) * 60.0 * main.mill_mult()), int(main.prog.get("quests_done", 0))]
			main._lbl(body, 15, Color(0.85, 0.85, 0.85)).text = "Alle Bäume vom ganzen Team zählen. Danach gibt Opa einen Auftrag für die nächste Zone."
		2:
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 30)
			body.add_child(g)
			var n := 0
			for b in BADGES:
				var has := badge_has(b[0], me)
				n += 1 if has else 0
				var l: Label = main._lbl(g, 17, Color(1, 0.85, 0.3) if has else Color(0.6, 0.55, 0.5))
				l.text = ("★ " if has else "☆ ") + "%s  -  %s" % [b[1], b[2]]
			main._lbl(body, 17, Color(0.8, 1, 0.7)).text = "%d von %d Abzeichen" % [n, BADGES.size()]
			main._lbl(body, 15, Color(0.85, 0.85, 0.85)).text = "Höhlenmalereien %d/8  ·  Schätze %d/8  ·  Sternbilder %d/6" % [main.prog.get("bilder", []).size(), main.prog.get("schaetze", []).size(), main.prog.get("sternbilder", []).size()]
		3:
			if not main.is_night():
				main._lbl(body, 18).text = "Opa: \"Geschichten gibt's erst, wenn es dunkel ist und das Feuer knistert.\""
				return
			var tl2: Label = main._lbl(body, 20, Color(1, 0.9, 0.6))
			tl2.text = "\"" + TALES[tale_i] + "\""
			tl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tl2.custom_minimum_size = Vector2(760, 0)
			var r2: HBoxContainer = main._row(body)
			main._btn(r2, "Danke, Opa! (+5 % Schaden, 5 Min)", not main.has_buff("geschichte"), func():
				req_tale.rpc_id(1)
				main.open_overlay(""))
			main._btn(r2, "Noch eine!", true, func():
				tale_i = (tale_i + 1) % TALES.size()
				main._fill_overlay())


func fill_bild() -> void:
	var k: int = int(main.get_meta("bild_k", 0))
	main.overlay_title.text = "HOEHLENMALEREI %d/8" % (k + 1)
	var body: VBoxContainer = main.overlay_body
	var tr := TextureRect.new()
	tr.texture = _ocker(BILD_ICON[k])
	tr.custom_minimum_size = Vector2(180, 180)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.add_child(tr)
	var l: Label = main._lbl(body, 19, Color(1, 0.9, 0.6))
	l.text = BILD_TEXT[k]
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(700, 0)
	var dug: bool = k in main.prog.get("schaetze", [])
	main._lbl(body, 18, Color(0.8, 1, 0.7)).text = "Darunter eingeritzt: \"%d Schritte nach %s. Grab beim X.\"%s" % [int(SCHATZ_M), DIRS[k % 4][1], "  (schon ausgegraben)" if dug else ""]


func fill_sterne() -> void:
	main.overlay_title.text = "STERNWARTE"
	var body: VBoxContainer = main.overlay_body
	var found: Array = main.prog.get("sternbilder", [])
	var i := -1
	for k in STERNBILDER.size():
		if not k in found:
			i = k
			break
	if i < 0:
		main._lbl(body, 20, Color(1, 0.9, 0.5)).text = "Alle 6 Sternbilder gefunden! Du bist ein echter Sternkundler."
		return
	var sb: Dictionary = STERNBILDER[i]
	main._lbl(body, 18).text = "Verbinde die hellen Sterne der Reihe nach: \"%s\"  (%d/%d gefunden)" % [sb.name, found.size(), STERNBILDER.size()]
	var sky := Control.new()
	sky.custom_minimum_size = Vector2(620, 340)
	body.add_child(sky)
	if star_bg.is_empty():
		for k in 70:
			star_bg.append(Vector3(randf(), randf(), randf_range(0.6, 1.8)))
	var pts: Array = sb.p
	sky.draw.connect(func():
		sky.draw_rect(Rect2(Vector2.ZERO, sky.size), Color(0.04, 0.05, 0.15))
		for s in star_bg:
			sky.draw_circle(Vector2(s.x * sky.size.x, s.y * sky.size.y), s.z, Color(1, 1, 1, 0.5))
		for k in range(1, star_sel.size()):
			var a: Array = pts[star_sel[k - 1]]
			var b: Array = pts[star_sel[k]]
			sky.draw_line(Vector2(a[0], a[1]) * sky.size, Vector2(b[0], b[1]) * sky.size, Color(1, 0.85, 0.4), 3.0))
	for k in pts.size():
		var b := Button.new()
		b.text = "★%d" % (k + 1)
		b.flat = true
		b.add_theme_font_size_override("font_size", 28)
		var done: bool = k < star_sel.size()
		b.add_theme_color_override("font_color", Color(1, 0.85, 0.3) if done else Color(0.9, 0.95, 1.0))
		b.position = Vector2(pts[k][0] * 620 - 18, pts[k][1] * 340 - 22)
		b.size = Vector2(36, 44)
		var kk := k
		b.pressed.connect(func():
			if kk == star_sel.size():
				star_sel.append(kk)
				main.play_sfx("ping", null, -6.0, 0.8 + 0.1 * kk)
				if star_sel.size() >= pts.size():
					req_stern.rpc_id(1, i)
					star_sel.clear()
			elif kk != star_sel.size() - 1:
				star_sel.clear()
				main.play_sfx("klack", null, -6.0)
			main._fill_overlay())
		sky.add_child(b)
	main._lbl(body, 15, Color(0.8, 0.8, 0.9)).text = "Tipp: Fang bei dem Stern an, wo das Bild beginnt. Falscher Stern = nochmal von vorn."
