extends Node
## Update 69: Haende & Look. Huete-Sammlung, Handschuhe, Tattoos, Guertel-Farbe, Gangarten, Jubel-Pose,
## Bart waechst mit der Spielzeit, Essen mit den Haenden, Karte als Papier in der Hand, Muenzen zaehlen.

const BAU := preload("res://figurbau.gd")
const L := preload("res://lookliste.gd")
const FENSTER := preload("res://lookfenster.gd")
const FUND_CHANCE := 60          # im Schnitt hängt in jedem 60. Baum ein Kleidungsstück ...
const FUND_SICHER := 120         # ... und spätestens in diesem

var main: Node
var headless := false
var fenster := FENSTER.new()      # "Mein Look"
var fund_n := {}                  # Host: Name -> Bäume seit dem letzten Fund
var mitbring_t := 4.0             # danach biete ich dem Host mein letztes Aussehen an

const GLB := "res://models/look.glb"  # art/look.py
const EINFALL := "res://models/einfall168.glb"
const KAPITEL := ["Rotes Halstuch", "Affen-Orden", "Moos-Schultern", "Goldenes Blatt", "Rinden-Umhang"]  # Update 168: nach Kapitel 1 bis 5
const KOPF := 1.28  # wie KOPF in art/figur_kit.py: Hüte und Bärte wachsen mit dem Kopf
const KOPF_TIEF := 0.21  # Hals unter dem Kopf-Gelenk (H - KOPF_AN)
const HUETE := ["Zylinder", "Cowboyhut", "Piratenhut", "Kochmütze", "Bananenhut", "Pilzhut", "Wikingerhelm", "Strohhut", "Propellermütze", "Partyhut", "Blumenkranz"]
const HAND := [["Lederhandschuhe", Color(0.55, 0.35, 0.18), 1], ["Arbeitshandschuhe", Color(0.95, 0.8, 0.2), 5], ["Fäustlinge", Color(0.85, 0.2, 0.2), 9], ["Goldhandschuhe", Color(1.0, 0.78, 0.25), 18]]
const GURT := [["Braun", Color(0.38, 0.2, 0.08)], ["Rot", Color(0.75, 0.15, 0.12)], ["Blau", Color(0.2, 0.35, 0.75)], ["Grün", Color(0.2, 0.55, 0.25)], ["Schwarz", Color(0.08, 0.08, 0.1)]]
const GANG := ["Normal", "Stolz", "Hüpfend", "Schleichend", "Watschelnd"]
const BART_MIN := [60, 180, 360]  # Minuten Spielzeit bis Bartstufe 1/2/3
const TATTOOS := {
	"Herz": ["..........", ".XX...XX..", "XXXX.XXXX.", "XXXXXXXXX.", "XXXXXXXXX.", ".XXXXXXX..", "..XXXXX...", "...XXX....", "....X.....", ".........."],
	"Anker": ["....X.....", "...X.X....", "....X.....", "..XXXXX...", "....X.....", "....X.....", "X...X...X.", "XX..X..XX.", ".XXXXXXX..", "...XXX...."],
	"Stern": ["....X.....", "....X.....", "...XXX....", "XXXXXXXXX.", ".XXXXXXX..", "..XXXXX...", "..XX.XX...", ".XX...XX..", ".X.....X..", ".........."],
	"Axt": ["..XXX.....", ".XXXXX....", "XXXXXXX...", ".XXXXXX...", "..XXXX....", "....XX....", ".....XX...", "......XX..", ".......XX.", "........X."],
	"Blatt": [".....XX...", "...XXXX...", "..XXXXXX..", ".XXX.XXX..", ".XX.XXXX..", ".X.XXXXX..", "..XXXXX...", ".XXXXX....", "X.........", ".........."],
}
const TAT_FARBE := {"Herz": Color(0.8, 0.15, 0.2), "Anker": Color(0.15, 0.25, 0.55), "Stern": Color(0.2, 0.2, 0.45), "Axt": Color(0.15, 0.15, 0.2), "Blatt": Color(0.15, 0.45, 0.2)}

var acc := 0.0
var srv_acc := 0.0
var tick_t := 0.0
var last_shown := 0.0
var bite: MeshInstance3D  # Essen vor der Kamera (Ego-Ansicht)
var karte: MeshInstance3D


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	fenster.main = self.main
	fenster.look = self


func data(who: String) -> Dictionary:
	return main.prog.get("look", {}).get(who, {})


func bart_stufe(who: String) -> int:
	var m := int(main.prog.get("bart", {}).get(who, 0))
	var s := 0
	for b in BART_MIN:
		if m >= b:
			s += 1
	return s


## Welche Kapitel-Stücke dieser Spieler gerade trägt. look.kap = Bits der ausgezogenen
func kapitel_teile(who: String) -> Array:
	var aus := int(data(who).get("kap", 0))
	return range(mini(main.funktionen.kapitel.fertig(), KAPITEL.size())).filter(func(i): return not aus & (1 << i))


func hut_frei(i: int) -> bool:
	return main.unlocked_zone >= 1 + 2 * i or main.season >= 2


func hand_frei(i: int) -> bool:
	return main.unlocked_zone >= int(HAND[i][2]) or main.season >= 2


# ---------------------------------------------------------------- Anwenden auf alle Figuren

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		mitbring_t = 4.0
		return
	if multiplayer.is_server():
		srv_acc += delta
		if srv_acc >= 60.0:  # Bart waechst mit jeder Minute Spielzeit
			srv_acc = 0.0
			var b: Dictionary = main.prog.get("bart", {})
			var grew := false
			for p in main.players_node.get_children():
				var who: String = p.player_name
				var before := bart_stufe(who)
				b[who] = int(b.get(who, 0)) + 1
				main.prog["bart"] = b
				if bart_stufe(who) > before:
					grew = true
					main._send_team(0, "%s hat jetzt einen längeren Bart! (Stufe %d)" % [who, bart_stufe(who)])
			if grew:
				main.sync_prog.rpc(main.prog)
	_mitbringen(delta)
	if headless:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		for p in main.players_node.get_children():
			_apply(p)
	_ego(delta)
	_muenzen(delta)


## Was jemand anhat, fertig für figurbau.gd: Spieler, Vorschau, Statue, Vogelscheuche, Plakat, Spiegelteich. skin = Nummer in main.SKINS.
## Auch für Leute, die gerade nicht da sind (dann ohne p)
func aussehen(who: String, skin := 0, p: Node = null, dazu := {}) -> Dictionary:
	var menue: bool = p != null and p.peer_id == -7   # die Figur im Startmenü trägt, was man zuletzt anhatte
	var d: Dictionary = main.cfg.get("look_zuletzt", {}) if menue else data(who)
	if not dazu.is_empty():   # Anprobieren im Fenster
		d = d.merged(dazu, true)
	if p and not menue and main.funktionen and main.funktionen.bandkleid:   # Runde 216: auf der Bühne trägt man Bühnenkleidung
		d = d.merged(main.funktionen.bandkleid.fuer(p), true)
	var a := BAU.mit_skin(main, d, skin)
	a["hut"] = int(d.get("hut", -1))
	a["gurt_f"] = GURT[clampi(int(d.get("gurt", 0)), 0, GURT.size() - 1)][1]
	var hd := int(d.get("hand", -1))
	if hd >= 0 and hd < HAND.size():
		a["hand_f"] = HAND[hd][1]
	else:
		a["hand"] = -1
	var tat := str(d.get("tat", ""))
	a["tat"] = TATTOOS.get(tat, "")
	a["tat_f"] = TAT_FARBE.get(tat, Color.BLACK)
	var ex := []
	var kopf := Transform3D(Basis.from_scale(Vector3.ONE * KOPF), Vector3(0, (0.2 + KOPF_TIEF) * KOPF - KOPF_TIEF, 0))
	if not menue and main.funktionen:
		var tm: Node = main.funktionen.team
		if p and tm.quatsch.geklaut.has(p.peer_id):   # Update 161: den trägt gerade ein Freund
			a.hut = -2
		elif main.funktionen.kasduell.wir_tragen():  # Update 179: gegen Kasimir verloren
			a["narr"] = true
			ex.append({"teil": "Head", "key": "narr", "datei": "res://models/kasduell.glb", "netz": "NarrenHut", "ort": kopf})
		var bl: Array = tm.bart(who, bart_stufe(who))  # Update 161: der Barbier hält ihn kürzer, in Form
		if int(bl[0]) > 0 and L.wert(d, "bs") == 0:   # ab der Bartspitze, reicht höchstens bis zum Knie
			ex.append({"teil": "Head", "key": "bart%s" % [bl], "datei": GLB, "netz": "Bart%d" % bl[0], "ort": Transform3D(Basis.from_scale(Vector3(1.1, 0.62, 1.1) * (bl[1] as Vector3)), Vector3(0, -0.1, -0.03))})
		var rumpf := Transform3D(Basis.IDENTITY, main.glb_pos("res://models/holzfaeller.glb", "Torso"))
		for i in kapitel_teile(who):  # Update 168: das eigene Stück aus jedem Kapitel
			if i == 0 and L.wert(d, "hl") > 0 or i == 4 and L.wert(d, "um") > 0:
				continue   # Halstuch und Umhang gibt es nur einmal
			ex.append({"teil": "Torso", "key": "kap%d" % i, "datei": EINFALL, "netz": "Kapitel%d" % i, "ort": rumpf, "wie": "flach" if L.wert(d, "ja") > 0 else ""})
		if main.prog.get("mond168", {}).has(who):  # der Mond war da (mond.gd): ein kleiner Krümel am Gürtel
			ex.append({"teil": "Torso", "key": "mond", "datei": EINFALL, "netz": "Mond", "ort": Transform3D(Basis.from_scale(Vector3.ONE * 0.075), Vector3(0.24, 0.86, -0.24))})
	if a.hut >= 0 and a.hut < HUETE.size() and not a.has("narr"):
		ex.append({"teil": "Head", "key": "hut%d" % a.hut, "datei": GLB, "netz": "Hut%d" % a.hut, "ort": kopf})
	if not menue and main.funktionen and main.funktionen.bandnieten:   # Runde 219: Ketten, Mähne, Schminke
		ex.append_array(main.funktionen.bandnieten.fuer(who, a.get("dazu", [])))
	a["extra"] = ex
	return a


func _apply(p: Node) -> void:
	if p.model == null or p.head == null:
		return
	var who: String = p.player_name
	var a := aussehen(who, p.skin, p)
	var q: Node = main.funktionen.team.quatsch
	var key: String = str(a) + q.hut_key(p.peer_id)
	if p.has_meta("look_key") and str(p.get_meta("look_key")) == key:
		return
	p.set_meta("look_key", key)
	p.kleiden(a)
	if p.is_local() and main.haende:
		main.haende.faerben(p)
	for n in p.get_meta("look_nodes", []):
		if is_instance_valid(n):
			n.queue_free()
	var nodes: Array = q.beute(p.peer_id)   # geklaute Hüte
	for h in nodes:
		p.head.add_child(h)
	p.set_meta("look_nodes", nodes)


# ---------------------------------------------------------------- Gangarten, Jubel, Essen, Karte (player.gd ruft das nach der Laufanimation)

func gang(p: Node, moved: float, delta: float) -> void:
	var d := data(p.player_name)
	var g := int(d.get("gang", 0))
	var ry: float = p.grund_y()
	var wt: float = p.walk_t
	var lauf: bool = moved > 0.5 and not p.riding
	match g if lauf else 0:
		1:  # stolz: Brust raus, Arm schwingt weit
			p.model.rotation.x = 0.1
			p.arm_l.rotation.x *= 1.5
		2:  # huepfend
			p.model.position.y = ry + absf(sin(wt)) * 0.3
		3:  # schleichend
			p.model.rotation.x = -0.22  # vorgebeugt, minus ist nach vorn
			p.model.position.y = ry - 0.1
			p.leg_l.rotation.x *= 0.6
			p.leg_r.rotation.x *= 0.6
		4:  # watschelnd
			p.model.rotation.z = sin(wt) * 0.16
		_:
			p.model.rotation.x = lerpf(p.model.rotation.x, 0.0, minf(1.0, delta * 10.0))
			p.model.rotation.z = lerpf(p.model.rotation.z, 0.0, minf(1.0, delta * 10.0))
	if p.emote_t > 0.0 and p.emote_kind == "jubel":  # Jubel-Pose: Arme zum V, Sprung mit halber Drehung
		var t: float = p.emote_t
		p.arm_l.rotation = Vector3(PI, 0, -0.5)
		p.arm_r.rotation = Vector3(PI, 0, 0.5)
		p.model.position.y = ry + maxf(0.0, sin(t * 5.0)) * 0.5
		p.model.rotation.y = p.yaw + sin(t * 3.0) * 0.6
	else:
		p.arm_l.rotation.z = -0.15
		p.arm_r.rotation.z = 0.15
	var eat: float = p.get_meta("eat_t", 0.0)
	if eat > 0.0:
		p.set_meta("eat_t", eat - delta)
		p.arm_r.rotation.x = 2.4 + sin(eat * 25.0) * 0.12  # Hand zum Mund, mampf
		p.head.rotation.x = sin(eat * 25.0) * 0.06
	if p.has_meta("karte"):  # Papier-Karte mit beiden Haenden vor der Brust
		p.arm_l.rotation.x = 1.2
		p.arm_r.rotation.x = 1.2
		p.head.rotation.x = -0.35  # schaut auf die Karte


## hotbar.nutzen: lokaler Spieler isst
func essen(item: String) -> void:
	var p: Node = main.local_player
	if p == null or headless:
		return
	p.set_meta("eat_t", 0.9)
	if main.haende and p.first_person:  # Update 106: in Ich-Sicht führt die Hand die Frucht zum Mund (haende.gd)
		main.haende.essen(item)
		return
	main.play_sfx("biss", null, -8.0, 1.3)
	get_tree().create_timer(0.35).timeout.connect(func(): main.play_sfx("biss", null, -10.0, 1.5))
	if p.cam == null:
		return
	if bite == null:
		bite = MeshInstance3D.new()
		bite.mesh = main._sphere(0.07)
		p.cam.add_child(bite)
	bite.material_override = main._mat(main.ITEMS[item].color)
	bite.visible = true
	bite.position = Vector3(0.25, -0.35, -0.5)
	bite.scale = Vector3.ONE
	var tw := bite.create_tween()
	tw.tween_property(bite, "position", Vector3(0.02, -0.12, -0.32), 0.3)
	tw.tween_property(bite, "scale", Vector3.ONE * 0.6, 0.15)
	tw.tween_property(bite, "scale", Vector3.ONE * 0.3, 0.15)
	tw.tween_callback(func(): bite.visible = false)


func _ego(delta: float) -> void:
	var p: Node = main.local_player
	if p == null or not is_instance_valid(p):
		return
	var on: bool = main.overlay_kind == "weltkarte"
	if on != p.has_meta("karte"):
		if on:
			p.set_meta("karte", true)
			if karte == null:
				karte = MeshInstance3D.new()
				karte.mesh = main.glb_mesh(GLB, "Karte")
				karte.position = Vector3(0, 1.15, -0.42)
				karte.rotation.x = -0.9
			if karte.get_parent() == null:
				p.model.add_child(karte)
			karte.visible = true
			main.play_sfx("papier", null, -14.0, 1.0)  # Papier raschelt
		else:
			p.remove_meta("karte")
			if karte:
				karte.visible = false


# ---------------------------------------------------------------- Muenzen zaehlen: feines Klimpern, solange der Zaehler hochrollt

func _muenzen(delta: float) -> void:
	var sm: float = main.shown_money
	tick_t -= delta
	if sm > last_shown + maxf(1.0, absf(main.money) * 0.002) and tick_t <= 0.0 and main.money - sm > 1.0:
		tick_t = 0.07
		var f := clampf((sm - last_shown) / maxf(1.0, main.money), 0.0, 1.0)
		main.play_sfx("coin", null, -22.0, 1.4 + f)
	last_shown = sm


# ---------------------------------------------------------------- Fenster "Mein Look" (lookfenster.gd)

func fill() -> void:
	fenster.fill()


## --spass=mond: Kontrollbild aller fünf Kapitel-Stücke von vorn und hinten
func posen() -> void:
	for d in [["kapitel_vorn", 0.0], ["kapitel_hinten", PI]]:
		main.shot_posen.append([d[0], func():
			main.prog["kap"] = {"n": 5}
			main.day_time = 0.45
			var o: Vector3 = main._flat(main.CENTER) + Vector3(0, 0, 14)
			for alt in main.find_children("KapitelProbe", "Node3D", false, false):
				alt.free()
			var f := BAU.bauen(main, main, aussehen("KapitelProbe"), o + Vector3(0, 0, -2.4), PI + float(d[1]))
			f.n.name = "KapitelProbe"
			main._pose(o, o + Vector3(0, 0, -5), -0.12)
			await main.get_tree().create_timer(0.8).timeout])


# ---------------------------------------------------------------- Woher man die Stücke hat

func gibt_es(k: String, i: int) -> bool:
	return L.STUECKE.has(k) and i >= 0 and i < L.STUECKE[k].size()


## Gehört das Stück diesem Spieler schon?
func stueck_frei(who: String, k: String, i: int) -> bool:
	if not gibt_es(k, i):
		return false
	var w = L.STUECKE[k][i][1]
	if w is Array:
		match w[0]:
			"b":
				return int(main.stats.get(who, {}).get("baeume", 0)) >= w[1]
			"r":
				return int(main.stats.get(who, {}).get("boss", 0)) >= w[1]
			"z":
				return main.unlocked_zone >= w[1] or main.season >= 2
			"k":
				return main.funktionen.kapitel.fertig() >= w[1] or main.season >= 2
	elif int(w) == 0:
		return true
	return L.stueck_id(k, i) in main.prog.get("look_da", {}).get(who, [])


## Preis in Geld, -1 = kann man nicht kaufen. Kleines Geld: ein paar Stämme aus der besten offenen Zone
func stueck_preis(k: String, i: int) -> float:
	var w = L.STUECKE[k][i][1]
	return float(int(w)) * main.zone_value(main.unlocked_zone) if not w is Array and int(w) > 0 else -1.0


func _geben(who: String, id: String) -> void:
	var da: Dictionary = main.prog.get("look_da", {})
	da[who] = da.get(who, []) + [id]
	main.prog["look_da"] = da


@rpc("any_peer", "call_local", "reliable")
func req_kauf(k: String, i: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	if main._player(s) == null or not gibt_es(k, i) or stueck_frei(who, k, i):
		return
	var preis := stueck_preis(k, i)
	if preis < 0.0:
		return
	if main.money < preis:
		main._tell(s, "Dafür fehlt noch etwas Geld.")
		return
	main.money -= preis
	_geben(who, L.stueck_id(k, i))
	_merken(who, {k: i})
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Gekauft und angezogen: %s!" % tr(L.STUECKE[k][i][0]))


## Host, funktionen.on_fell: manchmal hängt ein Kleidungsstück im Baum
func on_fell(s: int) -> void:
	var who: String = main._pname(s)
	if main._player(s) == null:
		return
	fund_n[who] = int(fund_n.get(who, 0)) + 1
	if randi() % FUND_CHANCE != 0 and int(fund_n[who]) < FUND_SICHER:
		return
	var da: Array = main.prog.get("look_da", {}).get(who, [])
	var offen: Array = L.funde().filter(func(id): return not id in da)
	if offen.is_empty():
		return
	fund_n[who] = 0
	var id: String = offen.pick_random()
	_geben(who, id)
	main.sync_prog.rpc(main.prog)
	var st: Array = L.STUECKE[id.left(2)][int(id.substr(2))]
	main._tell(s, "Da hing etwas im Baum: %s! Du findest es bei „Mein Look“." % tr(st[0]))


# ---------------------------------------------------------------- Netz: der Host prüft alles, was vom Client kommt

## Nur erlaubte Schlüssel, Zahlen in ihren Grenzen, Kleidung nur, wenn sie einem gehört
func sauber(who: String, neu: Dictionary) -> Dictionary:
	var out := {}
	for k in neu:
		if not k is String or not _darf(who, k, neu[k]):
			continue
		out[k] = neu[k] if k == "tat" else int(neu[k])
	return out


func _darf(who: String, k: String, v: Variant) -> bool:
	if k == "tat":
		return v is String and (v == "" or TATTOOS.has(v))
	if not (v is int or v is float and is_finite(v) and v == floorf(v)):   # aus einer gespeicherten Datei kommen Kommazahlen
		return false
	var i := int(v)
	match k:
		"hut":
			return i >= -2 and i < HUETE.size() and (i < 0 or hut_frei(i))
		"hand":
			return i >= -1 and i < HAND.size() and (i < 0 or hand_frei(i))
		"gurt":
			return i >= 0 and i < GURT.size()
		"kap":
			return i >= 0 and i < 1 << KAPITEL.size()
		"gang":
			return i >= 0 and i < GANG.size()
	if not L.WERTE.has(k) or i < 0 or i > int(L.WERTE[k][0]):
		return false
	return not L.STUECKE.has(k) or stueck_frei(who, k, i)


## Eintragen. Was wie am Anfang ist, wird nicht gespeichert
func _merken(who: String, neu: Dictionary) -> void:
	var all: Dictionary = main.prog.get("look", {})
	var d: Dictionary = all.get(who, {}).duplicate()
	d.merge(neu, true)
	for k in d.keys():
		if L.WERTE.has(k) and int(d[k]) == int(L.WERTE[k][1]):
			d.erase(k)
	all[who] = d
	main.prog["look"] = all


## Ein einzelner Wert (Hut, Gangart, Rasur ...)
@rpc("any_peer", "call_local", "reliable")
func req_look(k: String, v: Variant) -> void:
	if not multiplayer.is_server():
		return
	if k == "rasur":
		var b: Dictionary = main.prog.get("bart", {})
		b[main._pname(main._sender())] = 0
		main.prog["bart"] = b
		main._tell(main._sender(), "Frisch rasiert! Der Bart wächst wieder nach.")
		main.sync_prog.rpc(main.prog)
		return
	req_aussehen({k: v})


## Mehrere Werte auf einmal (Regler, Farben, Zufall, gespeichertes Aussehen)
@rpc("any_peer", "call_local", "reliable")
func req_aussehen(neu: Dictionary) -> void:
	if not multiplayer.is_server() or neu.size() > 80:
		return
	var s: int = main._sender()
	if main._player(s) == null:
		return
	var who: String = main._pname(s)
	var d := sauber(who, neu)
	if d.is_empty():
		return
	_merken(who, d)
	look_fx.rpc(who, main.prog.look[who])


## Alle: nur das Aussehen dieses einen Spielers, nicht der ganze Spielstand
@rpc("authority", "call_local", "reliable")
func look_fx(who: String, d: Dictionary) -> void:
	var all: Dictionary = main.prog.get("look", {})
	all[who] = d
	main.prog["look"] = all
	acc = 0.0
	if main.overlay_kind == "look" and who == ich():
		fenster.neu()
	elif main.overlay_kind == "fk_Flohmarkt" and who == ich():   # Reiter "Lustige Kleidung"
		main.overlay_auffrischen()
	if who == ich() and main.anfang and main.anfang.phase == "figur":
		main.anfang.look_da()


func ich() -> String:
	return main._pname(multiplayer.get_unique_id())


## Mein Aussehen auf diesem Rechner merken: fürs Startmenü und für die nächste Welt
func zuletzt() -> void:
	main.cfg["look_zuletzt"] = data(ich()).duplicate()
	main._save_settings()


## In einer Welt, in der ich noch nichts gewählt habe, komme ich so, wie ich zuletzt aussah
func _mitbringen(delta: float) -> void:
	if mitbring_t < 0.0 or main.local_player == null:
		return
	mitbring_t -= delta   # ein paar Sekunden warten: bis dahin kennt der Host meinen Namen
	if mitbring_t < 0.0:
		var d: Dictionary = main.cfg.get("look_zuletzt", {})
		if not d.is_empty():
			req_mitbringen.rpc_id(1, d)


@rpc("any_peer", "call_local", "reliable")
func req_mitbringen(d: Dictionary) -> void:
	if multiplayer.is_server() and main._player(main._sender()) != null and not main.prog.get("look", {}).has(main._pname(main._sender())):
		req_aussehen(d)
