extends Node
## Update 161: Freundes-Platz im Camp. Ein Ort für alles, was man zusammen macht:
## Zettel (Aufgaben und Nachrichten, sie hängen am Zettel-Brett am Lagerfeuer, campleute.gd), Wippe für zwei, Überraschungs-Kiste, Barbier, Schnitzbank für Axtgriffe,
## Kamera auf dem Stativ (Gruppenfoto) und das Erinnerungsbuch.
## Kinder: quatsch.gd (Streiche, Handschlag, Pfeife), rueckblick.gd (Titel, Zeitraffer, Buch), helferherz.gd (Rufe, Wünsche).
## Der Host prüft jede Anfrage (Abstand, Zahl, wem es gehört). Daten: prog.zettel, .kiste, .bart_stil, .griff

const TIPPS := [
	"Tipp: Stell dich neben einen Freund und drück [E]. Dann könnt ihr euch tragen, euch die Hand geben oder ihm den Hut klauen.",
	"Tipp: Du magst keine Streiche? Im Teamfenster schaltest du sie für dich aus.",
	"Tipp: Stell dich neben einen Freund und drück [E]. So kannst du ihm alles aus deinem Rucksack schenken.",
	"Tipp: Hat dir jemand einen Streich gespielt? Spring zweimal schnell hintereinander, dann ist er weg.",
	"Tipp: Am Treffpunkt im Camp stehen eine Wippe, eine Überraschungskiste und ein Barbier.",
	"Tipp: Bleibt beim Hacken zusammen. Dann schlagt ihr etwas fester und findet öfter einen Stamm mehr.",
	"Tipp: Auf der Holztafel rufst du deine Helfer. Sie kommen mit, warten oder gehen heim. Nachts haben sie frei.",
	"Tipp: Helfer mit eigenem Bett, Lieblingshut und vollem Bauch arbeiten ein bisschen schneller. Auf der Holztafel siehst du ihre Wünsche."]
const PLATZ := AABB(Vector3(-3.69, 0.1, -3.39), Vector3(7.38, 3.2, 6.78))
const RINGE := [24.0, 30.0, 36.0, 42.0, 48.0, 54.0]
const SCHILD := Vector3(0, 0, 2.7)
const BUCH := Vector3(2.35, 0, 2.55)
const STUHL := Vector3(-2.75, 0, 1.05)
const SPIEGEL := Vector3(-2.75, 0, 2.6)
const KISTE := Vector3(3.15, 0, 0.75)
const BANK := Vector3(-3.0, 0, -1.0)
const WIPPE := Vector3(0.15, 0, -1.75)
const ACHSE := 0.76
const STATIV := Vector3(3.3, 0, -1.2)
const GLB := "team"
const ZETTEL_MAX := 8
const TEXT_MAX := 80
const AUSLOESER := 10.0
const FOTO_NAH := 15.0
## [Zahl, Text, Mengen]
const AUFGABEN := [["baeume", "Fällt %d Bäume", [10, 25, 60]], ["holz", "Verkauft %d Stämme", [15, 40, 100]], ["laufen", "Lauft %d Meter", [400, 1500, 4000]],
	["boss", "Trefft Bossbäume %d-mal", [10, 40, 120]], ["spezial", "Fällt %d besondere Bäume", [2, 3, 5]], ["beutel", "Holt %d Beutel vom hohen Pfahl", [1, 2, 3]],
	["wuensche", "Erfüllt %d Wünsche der Helfer", [2, 3, 5]], ["gruppenfoto", "Macht %d Gruppenfotos", [2, 3, 4]]]
## [Kennung, Name, Erklärung, Bild, Streich?]
const INHALT := [["affe", "Der Kasperaffe", "Er springt mit lautem Boing heraus.", "affe", true], ["torte", "Sahnetorte", "Sie fliegt genau ins Gesicht.", "torte", true],
	["konfetti", "Konfetti", "Ein bunter Regen mit Fanfare.", "item_feuerwerk", false], ["frucht", "Drei Früchte", "Ein echtes Geschenk. Kostet dich drei gleiche Früchte.", "item_kokos", false]]
const FORMEN := [["Natur", Vector3(1, 1, 1)], ["Spitz", Vector3(0.72, 1.18, 0.9)], ["Breit", Vector3(1.32, 0.86, 1.12)], ["Zauberer", Vector3(0.88, 1.45, 0.95)], ["Kugel", Vector3(1.2, 0.72, 1.35)]]
const LAENGEN := ["Ganz kurz", "Kurz", "Mittel", "Voll"]
const GRIFFE := ["Rote Ringe", "Gelbe Spirale", "Blaue Perlenkette", "Zickzack", "Federn am Stiel", "Affengesicht"]

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D
var quatsch: Node
var schenken: Node
var rueck: Node
var helfer: Node
var ansicht := "zettel"
var freund := 0
var neu_art := 0               # Zettel schreiben: Auswahl
var neu_menge := 0
var neu_fuer := ""
var neu_text := ""
var balken: Node3D             # der Stamm der Wippe
var deckel: Node3D
var kurbel: Node3D
var kasper: Node3D
var stativ: Node3D
var lampe: MeshInstance3D
var wippe := [0, 0]            # alle: wer sitzt links und rechts
var w_soll := 0.28             # wohin sie kippt (Winkel um z, plus = rechts oben)
var w_ist := 0.28
var w_v := 0.0
var w_serie := 0
var stuhl := 0                 # alle: wer beim Barbier sitzt
var st := {"trag": 0, "frei": false, "p": Vector3.ZERO, "y": 0.0}  # Stativ
var los_t := -1.0              # Selbstauslöser läuft
var los_wer := 0
var foto_t := 0.0              # > 0: alle posieren
var letzte := {}
var takt := 0.0
var zettel_takt := 0
var auf_t := 0.0               # Kiste geht gerade auf


func _ready() -> void:
	for d in [["quatsch", "res://quatsch.gd", "Quatsch"], ["rueck", "res://rueckblick.gd", "Rueckblick"], ["helfer", "res://helferherz.gd", "HelferHerz"], ["schenken", "res://schenken.gd", "Schenken"]]:
		var n: Node = load(d[1]).new()
		n.name = d[2]
		n.main = main
		n.fk = fk
		n.team = self
		add_child(n)
		set(d[0], n)


func bauen() -> void:
	node = Node3D.new()
	node.name = "FreundesPlatz"
	main.add_child(node)
	fk.teil(node, "tafeln", "FreundeSchild", SCHILD)
	fk.schild(node, "TREFFPUNKT", SCHILD + Vector3(0, 2.05, -0.14), 62, Color(0.3, 0.15, 0.05))
	fk.teil(node, GLB, "BuchPult", BUCH)
	fk.teil(node, GLB, "BarbierStuhl", STUHL, PI)
	fk.teil(node, GLB, "BarbierSpiegel", SPIEGEL)
	fk.teil(node, GLB, "Schnitzbank", BANK, PI / 2.0)
	fk.teil(node, GLB, "Kiste", KISTE, PI / 2.0)
	deckel = Node3D.new()
	deckel.position = KISTE + Basis(Vector3.UP, PI / 2.0) * Vector3(0, 0.7, 0.44)
	deckel.rotation.y = PI / 2.0
	node.add_child(deckel)
	fk.teil(deckel, GLB, "KisteDeckel", Vector3.ZERO)
	kurbel = fk.teil(node, GLB, "KisteKurbel", KISTE + Basis(Vector3.UP, PI / 2.0) * Vector3(0.56, 0.4, 0), PI / 2.0)
	kasper = fk.teil(node, GLB, "KisteAffe", KISTE + Vector3(0, 0.25, 0), PI / 2.0)
	kasper.visible = false
	fk.teil(node, GLB, "WippeBock", WIPPE)
	balken = Node3D.new()
	balken.position = WIPPE + Vector3(0, ACHSE, 0)
	node.add_child(balken)
	fk.teil(balken, GLB, "Wippe", Vector3.ZERO)
	stativ = Node3D.new()
	main.add_child(stativ)
	fk.teil(stativ, GLB, "Stativ", Vector3.ZERO)
	lampe = fk.teil(stativ, GLB, "StativLampe", Vector3(0.16, 1.76, 0.02))
	lampe.visible = false
	stativ.visible = false
	fk.kollision(node, [[Vector3(0.3, 2.3, 0.3), SCHILD + Vector3(1.33, 1.15, 0)], [Vector3(0.3, 2.3, 0.3), SCHILD + Vector3(-1.33, 1.15, 0)], [Vector3(0.8, 1.2, 0.6), BUCH + Vector3(0, 0.6, 0)], [Vector3(0.9, 1.0, 1.0), STUHL + Vector3(0, 0.5, 0)],
		[Vector3(1.4, 2.0, 0.3), SPIEGEL + Vector3(0, 1.0, 0)], [Vector3(0.9, 0.75, 1.1), KISTE + Vector3(0, 0.37, 0)], [Vector3(0.6, 0.9, 1.5), BANK + Vector3(0, 0.45, 0)], [Vector3(0.8, 0.8, 0.8), WIPPE + Vector3(0, 0.4, 0)]])
	fk.verstecken(self)


func welt(p: Vector3) -> Vector3:
	return node.global_transform * p


# ================================================================ Ziel, Hinweis, Benutzen

func target(_pos: Vector3) -> Array:
	var lp = main.local_player
	if lp == null or quatsch.traegt.has(lp.peer_id) and quatsch.pfaehle.is_empty():
		return []
	if lp.peer_id in wippe:
		return ["ab"]
	if int(st.trag) == lp.peer_id:
		return ["stellen"]
	var k: String = quatsch.beutel_ziel()
	if k != "":
		return ["beutel", k]
	if node == null or not node.visible:
		return []
	if int(st.trag) == 0 and los_t < 0.0 and fk.schaut(stativ.global_position + Vector3(0, 1.3, 0), 2.8, 0.86):
		return ["stativ"]
	if not fk.nah(node, 9.0):
		return []
	for z in [["buch", BUCH + Vector3(0, 1.1, 0), 2.6, 0.86], ["barbier", STUHL + Vector3(0, 0.9, 0), 2.6, 0.84],
			["kiste", KISTE + Vector3(0, 0.6, 0), 2.8, 0.84], ["griff", BANK + Vector3(0, 0.9, 0), 2.7, 0.84]]:
		if fk.schaut(welt(z[1]), z[2], z[3]):
			return [z[0]]
	for s in [-1, 1]:
		if int(wippe[int(s > 0)]) == 0 and fk.schaut(sitz(s), 2.5, 0.8):
			return ["wippe", s]
	return []


func prompt(t: Array) -> String:
	match str(t[0]):
		"ab":
			return "[E] Absteigen   [Leertaste] Kräftig abstoßen"
		"stellen":
			return "[E] Kamera hier aufstellen"
		"beutel":
			return "[E] Beutel herunterholen" if quatsch.traegt.has(main._my_id()) else "[E] Beutel: nur auf den Schultern eines Freundes zu erreichen"
		"stativ":
			return "[E] Kamera auf dem Stativ"
		"buch":
			return "[E] Erinnerungsbuch aufschlagen"
		"barbier":
			return "[E] Beim Barbier Platz nehmen" if stuhl == 0 else "Der Barbierstuhl ist gerade besetzt"
		"kiste":
			return "[E] An der Kurbel drehen" if kiste_voll() else "[E] Überraschungskiste"
		"griff":
			return "[E] Axtgriff schnitzen"
		"wippe":
			return "[E] Auf die Wippe setzen"
	return ""


func use(t: Array) -> void:
	match str(t[0]):
		"ab":
			req_wippe.rpc_id(1, 0)
		"stellen":
			req_stativ.rpc_id(1, "stellen")
		"beutel":
			quatsch.req_beutel.rpc_id(1, str(t[1]))
		"stativ":
			zeig("foto", stativ.global_position)
		"buch":
			rueck.buch_auf()
		"barbier":
			if stuhl == 0:
				req_stuhl.rpc_id(1, true)
				zeig("barbier", welt(STUHL))
		"kiste":
			if kiste_voll():
				req_kiste_auf.rpc_id(1)
			else:
				zeig("kiste", welt(KISTE))
		"griff":
			zeig("griff", welt(BANK))
		"wippe":
			req_wippe.rpc_id(1, int(t[1]))


## Fenster mit dem gewünschten Inhalt öffnen
func zeig(was: String, wo := Vector3.INF) -> void:
	ansicht = was
	var lp = main.local_player
	fk.oeffnen(self, wo if wo != Vector3.INF else (lp.global_position if lp else Vector3.ZERO))


## freunde.gd: [E] auf einen Freund
func auf_freund(pid: int) -> void:
	freund = pid
	var p = main._player(pid)
	if p:
		zeig("freund", p.global_position)


func fill() -> void:
	match ansicht:
		"freund":
			quatsch.fuellen_freund(freund)
		"streich":
			quatsch.fuellen_streich(freund)
		"schenken":
			schenken.fuellen()
		"ende":
			rueck.fuellen()
		"zettel":
			_fill_zettel()
		"kiste":
			_fill_kiste()
		"barbier":
			_fill_barbier()
		"griff":
			_fill_griff()
		"foto":
			_fill_foto()


## Host: steht s nah genug an diesem Ding?
func _bei(s: int, p: Vector3, r := 5.0) -> bool:
	var pl = main._player(s)
	return pl != null and node != null and main._flat(pl.global_position).distance_to(main._flat(welt(p))) < r


func _am_brett(s: int) -> bool:
	var pl = main._player(s)
	var kb: Node3D = fk.campleute.node
	return pl != null and kb != null and main._flat(pl.global_position).distance_to(main._flat(kb.global_position)) < 7.0


func _zu_schnell(s: int, was: String, ms: int) -> bool:
	var jetzt := Time.get_ticks_msec()
	var k := "%d%s" % [s, was]
	if jetzt - int(letzte.get(k, -99999)) < ms:
		return true
	letzte[k] = jetzt
	return false


# ================================================================ Wippe

## Sitzplatz auf dem Stamm, s = -1 links, 1 rechts
func sitz(s: int) -> Vector3:
	return welt(WIPPE + Vector3(s * 1.95 * cos(w_ist), ACHSE + 0.2 + s * 1.95 * sin(w_ist), 0))


@rpc("any_peer", "call_local", "reliable")
func req_wippe(s: int) -> void:
	if multiplayer.is_server():
		setz_dich(main._sender(), s)


func setz_dich(wer: int, s: int) -> void:
	var w := wippe.duplicate()
	if s == 0:
		if not wer in w:
			return
		w[w.find(wer)] = 0
	else:
		if absi(s) != 1 or wer in w or int(w[int(s > 0)]) != 0 or not _bei(wer, WIPPE) or quatsch.traegt.has(wer) or quatsch.ist_traeger(wer) or main._player(wer).riding:
			return
		w[int(s > 0)] = wer
	wippe_fx.rpc(int(w[0]), int(w[1]))


@rpc("authority", "call_local", "reliable")
func wippe_fx(l: int, r: int) -> void:
	var war := wippe.duplicate()
	wippe = [l, r]
	w_serie = 0
	if l != 0 or r != 0:
		w_soll = 0.28 if r == 0 else (-0.28 if l == 0 else w_soll)
	for wer in war:
		if wer != 0 and not wer in wippe:
			var p = main._player(wer)
			if p and p.is_local():
				p.global_position = p.global_position + Basis(Vector3.UP, node.rotation.y) * Vector3(0, 0.5, -1.0)
				p.velocity = Vector3(0, 2.5, 0)
	for wer in wippe:
		if wer != 0 and not wer in war and wer == main._my_id():
			main.notify_local("Du sitzt! Mit [Leertaste] stößt du dich ab, wenn du unten bist." if l != 0 and r != 0 else "Allein wippt es sich schlecht. Hol einen Freund auf die andere Seite!")


@rpc("any_peer", "call_local", "reliable")
func req_stoss() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and s in wippe and int(wippe[0]) != 0 and int(wippe[1]) != 0 and not _zu_schnell(s, "stoss", 350):
		var seite := 1 if int(wippe[1]) == s else -1
		main._stat(s, "wippe", 1)
		stoss_fx.rpc(seite)


## Wer unten ist, stößt sich ab: seine Seite geht hoch
@rpc("authority", "call_local", "reliable")
func stoss_fx(seite: int) -> void:
	if signf(w_ist) == float(seite):  # war schon oben: der Stoß geht ins Leere
		w_serie = 0
		return
	w_soll = 0.3 * seite
	w_v += 2.6 * seite
	w_serie += 1
	if headless:
		return
	main.play_sfx("boing", welt(WIPPE), -4.0, 0.9 + 0.03 * mini(w_serie, 20))
	main.chips(sitz(seite), Color(0.6, 0.45, 0.28), 8)
	if w_serie > 0 and w_serie % 10 == 0:
		main.float_text(welt(WIPPE + Vector3(0, 2.4, 0)), "%d-mal am Stück!" % w_serie, Color(1, 0.85, 0.3), 74)
		main.play_sfx("perfekt", welt(WIPPE), 0.0)


func _wippe_tick(delta: float) -> void:
	w_v += ((w_soll - w_ist) * 26.0 - w_v * 3.4) * delta
	w_ist = clampf(w_ist + w_v * delta, -0.31, 0.31)
	if absf(w_ist) >= 0.31:
		w_v *= -0.3
	balken.rotation.z = w_ist
	for i in 2:
		var p = main._player(int(wippe[i])) if int(wippe[i]) != 0 else null
		if p:
			p.global_position = sitz(-1 if i == 0 else 1) - Vector3(0, 0.5, 0)
			p.target_pos = p.position
			p.last_pos = p.position


func _physics_process(delta: float) -> void:
	if node and node.visible and (int(wippe[0]) != 0 or int(wippe[1]) != 0 or absf(w_v) > 0.01 or absf(w_soll - w_ist) > 0.01):
		_wippe_tick(minf(delta, 0.05))


## player._local_move: true = ich sitze, werde getragen oder fliege gerade
func haelt(p: CharacterBody3D, delta: float) -> bool:
	if quatsch.haelt(p, delta):
		return true
	if p.peer_id in wippe:
		p.velocity = Vector3.ZERO
		quatsch._blick(p)
		if Input.is_action_just_pressed("jump") and p._playing():
			req_stoss.rpc_id(1)
		return true
	if stuhl == p.peer_id:
		p.global_position = welt(STUHL + Vector3(0, 0.05, 0.05))
		p.velocity = Vector3.ZERO
		quatsch._blick(p)
		return true
	return false


## player._update_visuals ruft das ganz zum Schluss
func pose(p: Node3D) -> void:
	quatsch.pose(p)
	var id: int = p.peer_id
	if id in wippe:
		p.model.rotation.y = node.rotation.y + (-PI / 2.0 if id == int(wippe[0]) else PI / 2.0)
		quatsch.sitzen(p)
		p.arm_l.rotation = Vector3(0.95, 0, 0.2)
		p.arm_r.rotation = Vector3(0.95, 0, -0.2)
		p.model.rotation.x = -0.06 - w_v * 0.03
	elif id == stuhl:
		p.model.rotation.y = node.rotation.y + PI
		quatsch.sitzen(p)
		p.arm_l.rotation = Vector3(1.1, 0, -0.1)
		p.arm_r.rotation = Vector3(1.1, 0, 0.1)
	elif foto_t > 0.0 and stativ and main._flat(p.global_position).distance_to(main._flat(stativ.global_position)) < FOTO_NAH and id != int(st.trag):
		var zu: float = main._yaw_to(p.global_position, stativ.global_position)
		p.model.rotation.y = zu
		match id % 4:
			0:
				p.arm_l.rotation = Vector3(2.8, 0, -0.45)
				p.arm_r.rotation = Vector3(2.8, 0, 0.45)
			1:
				p.arm_r.rotation = Vector3(2.7 + sin(foto_t * 12.0) * 0.2, 0, 0.35)
			2:
				p.arm_l.rotation = Vector3(1.35, 0, -1.2)
				p.arm_r.rotation = Vector3(1.35, 0, 1.2)
			3:
				p.arm_l.rotation = Vector3(0.35, 0, -0.75)
				p.arm_r.rotation = Vector3(2.9, 0, 0.1)


# ================================================================ Überraschungs-Kiste

## Hat jemand anderes etwas für mich hineingelegt?
func kiste_voll() -> bool:
	var k: Dictionary = main.prog.get("kiste", {})
	return not k.is_empty() and str(k.von) != fk.ich()


@rpc("any_peer", "call_local", "reliable")
func req_kiste_rein(art: String) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and _bei(s, KISTE):
		kiste_rein(s, art)


func kiste_rein(s: int, art: String) -> bool:
	if not main.prog.get("kiste", {}).is_empty() or not INHALT.any(func(e): return e[0] == art):
		main._tell(s, "In der Kiste steckt schon etwas.")
		return false
	var k := {"von": main._pname(s), "art": art}
	if art == "frucht":
		var iv: Dictionary = main.inv.get(s, {})
		var f := ""
		for x in quatsch.FRUECHTE:
			if int(iv.get(x, 0)) >= 3:
				f = x
				break
		if f == "":
			main._tell(s, "Dafür brauchst du drei gleiche Früchte im Rucksack.")
			return false
		iv[f] = int(iv[f]) - 3
		main._send_inv(s)
		k.item = f
	main.prog["kiste"] = k
	main._stat(s, "kisten", 1)
	main._send_team(0, "%s hat etwas in die Überraschungskiste gesteckt. Wer traut sich an die Kurbel?" % main._pname(s))
	return true


@rpc("any_peer", "call_local", "reliable")
func req_kiste_auf() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and _bei(s, KISTE):
		kiste_auf(s)


func kiste_auf(s: int) -> String:
	var k: Dictionary = main.prog.get("kiste", {})
	if k.is_empty() or auf_t > 0.0:
		return ""
	var art: String = str(k.art)
	if art in ["affe", "torte"] and quatsch.aus(main._pname(s)):
		art = "konfetti"  # wer keine Streiche mag, bekommt nur Konfetti
	main.prog["kiste"] = {}
	if art == "frucht":
		main._give(s, str(k.get("item", "banane")), 3)
	main.sync_prog.rpc(main.prog)
	auf_fx.rpc(s, art, str(k.von))
	return art


@rpc("authority", "call_local", "reliable")
func auf_fx(s: int, art: String, von: String) -> void:
	auf_t = 4.4
	if s == main._my_id():
		main.open_overlay("")
	if headless or node == null:
		return
	var ort := welt(KISTE + Vector3(0, 0.9, 0))
	var tw := kurbel.create_tween()
	tw.tween_property(kurbel, "rotation:x", kurbel.rotation.x + TAU * 2.0, 1.3)
	for i in 6:  # die Melodie der Spieluhr, der letzte Ton fehlt ... noch
		get_tree().create_timer(0.2 * i).timeout.connect(func(): main.play_sfx("pluck", ort, -2.0, [1.0, 1.0, 1.26, 1.5, 1.26, 1.5][i]))
	tw.tween_callback(func():
		main.play_sfx("boing", ort, 4.0, 0.8)
		main.confetti_at(ort)
		var dt := deckel.create_tween()
		dt.tween_property(deckel, "rotation:x", 1.9, 0.12)
		dt.tween_interval(2.3)
		dt.tween_property(deckel, "rotation:x", 0.0, 0.4)
		var p = main._player(s)
		match art:
			"affe":
				kasper.visible = true
				kasper.scale = Vector3(1, 0.1, 1)
				var kt := kasper.create_tween()
				kt.tween_property(kasper, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				kt.tween_interval(1.2)
				kt.tween_property(kasper, "scale", Vector3(1, 0.05, 1), 0.3)
				kt.tween_callback(func(): kasper.visible = false)
				main.play_sfx("kicher", ort, 4.0)
				main.float_text(ort + Vector3(0, 1.6, 0), "BUH!", Color(1, 0.4, 0.3), 110)
				if p:
					quatsch.tun[s] = {"art": "zappeln", "t": 0.0, "dauer": 0.8}
					if p.is_local():
						p.push = (main._flat(p.global_position) - main._flat(ort)).normalized() * 5.0
						p.velocity.y = 4.0
						p.stoss(1.5)
			"torte":
				if p:
					quatsch._klecks(p, Color(1, 0.95, 0.88))
			"frucht":
				main.float_text(ort + Vector3(0, 1.0, 0), "Ein Geschenk von %s!" % von, Color(1, 0.9, 0.4), 70)
				main.play_sfx("klingel" if main.sfx.has("klingel") else "perfekt", ort)
			_:
				main.confetti_at(ort + Vector3(0, 1.0, 0))
				main.play_sfx("perfekt", ort)
		if s == main._my_id():
			main.notify_local("Die Überraschung war von %s!" % von))


func _fill_kiste() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "ÜBERRASCHUNGSKISTE"
	var k: Dictionary = main.prog.get("kiste", {})
	if not k.is_empty():
		g.kachel(body, "item_kiste", g.GOLD, "Deine Überraschung wartet", "Sobald ein Freund an der Kurbel dreht, geht es los. Mit %d Leuten im Spiel dauert das nicht lange." % main.players_node.get_child_count(), [["Selbst drehen", true, func(): req_kiste_auf.rpc_id(1)]], "card_max", -1, true)
		return
	g.hinweis(body, "Steck etwas hinein. Der Nächste, der an der Kurbel dreht, bekommt es ab.")
	var ra: GridContainer = g.raster(body)
	for e in INHALT:
		g.kachel(ra, e[3], g.GOLD, e[1], e[2], [["Hineinstecken", true, func():
			req_kiste_rein.rpc_id(1, e[0])
			main.open_overlay("")]])


# ================================================================ Barbier

@rpc("any_peer", "call_local", "reliable")
func req_stuhl(an: bool) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server():
		return
	if an and stuhl == 0 and _bei(s, STUHL):
		stuhl_fx.rpc(s)
	elif not an and stuhl == s:
		stuhl_fx.rpc(0)


@rpc("authority", "call_local", "reliable")
func stuhl_fx(s: int) -> void:
	var war = main._player(stuhl) if stuhl != 0 else null
	stuhl = s
	if s == 0 and war and war.is_local():
		war.global_position = welt(STUHL + Vector3(1.1, 0.3, -0.6))


## Aus look._apply: so lang ist der Bart wirklich (der Barbier kann ihn kürzer halten), und welche Form er hat
func bart(name: String, gewachsen: int) -> Array:
	var b: Array = main.prog.get("bart_stil", {}).get(name, [3, 0])
	return [mini(gewachsen, int(b[0])), FORMEN[clampi(int(b[1]), 0, FORMEN.size() - 1)][1]]


@rpc("any_peer", "call_local", "reliable")
func req_bart(lang: int, form: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or stuhl != s or lang < 0 or lang > 3 or form < 0 or form >= FORMEN.size() or _zu_schnell(s, "bart", 600):
		return
	var d: Dictionary = main.prog.get("bart_stil", {}).duplicate()
	d[main._pname(s)] = [lang, form]
	main.prog["bart_stil"] = d
	main._stat(s, "friseur", 1)
	main.sync_prog.rpc(main.prog)
	schnipp_fx.rpc(s)


@rpc("authority", "call_local", "reliable")
func schnipp_fx(s: int) -> void:
	var p = main._player(s)
	if headless or p == null:
		return
	for i in 5:
		get_tree().create_timer(0.13 * i).timeout.connect(func():
			if is_instance_valid(p):
				main.play_sfx("schere", p.global_position + Vector3(0, 1.4, 0), -4.0, 1.0)
				main.chips(p.global_position + Vector3(0, 1.35, 0) + Basis(Vector3.UP, p.model.rotation.y) * Vector3(randf_range(-0.2, 0.2), 0, -0.4), p.BAU.haarfarbe(p.aussehen), 6))


func _fill_barbier() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "BARBIER"
	var ich: String = fk.ich()
	var da: int = main.look.bart_stufe(ich)
	var b: Array = main.prog.get("bart_stil", {}).get(ich, [3, 0])
	if main.menues:
		var teile: Array = g.zwei_spalten(body, 290.0)
		main.menues.figur(g.blatt(teile[0]), 2.0, 1.5, Vector2(260, 112) if teile[0] == body else Vector2(260, 330))  # nah am Bart, so flach, dass alle Knöpfe ohne Rollen zu sehen sind
		body = teile[1]
	g.kachel(body, "opa", g.GOLD, "Dein Bart: %s" % tr(["Noch kurz", "Stufe 1 von 3", "Stufe 2 von 3", "Voll ausgewachsen"][da]), "Er wächst beim Spielen von allein weiter. Der Barbier hält ihn so lang, wie du magst." if da > 0 else "Er wächst beim Spielen von allein. Nach einer Stunde ist er ein gutes Stück länger.", [])
	g.leiste(body, "Wie lang?")
	var r: GridContainer = g.raster(body, 4)
	for i in 4:
		var an := mini(int(b[0]), 3) == i
		g.knopf(r, ("✓ " if an else "") + tr(LAENGEN[i]), i <= da or i == 3, func(): req_bart.rpc_id(1, i, int(b[1]))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.leiste(body, "Welche Form?")
	var r2: GridContainer = g.raster(body, 5)
	for i in FORMEN.size():
		g.knopf(r2, ("✓ " if int(b[1]) == i else "") + tr(FORMEN[i][0]), da > 0, func(): req_bart.rpc_id(1, int(b[0]), i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL


# ================================================================ Schnitzbank: Muster für den Axtgriff

@rpc("any_peer", "call_local", "reliable")
func req_griff(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or i < -1 or i >= GRIFFE.size() or not _bei(s, BANK) or _zu_schnell(s, "griff", 1500):
		return
	schnitz_fx.rpc(s)
	await get_tree().create_timer(2.2).timeout
	if main._player(s) == null:
		return
	var d: Dictionary = main.prog.get("griff", {}).duplicate()
	d[main._pname(s)] = i
	main.prog["griff"] = d
	main._stat(s, "schnitzer", 1)
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Fertig! Schau dir deinen neuen Axtgriff an." if i >= 0 else "Der Griff ist wieder glatt.")


@rpc("authority", "call_local", "reliable")
func schnitz_fx(s: int) -> void:
	var p = main._player(s)
	if p == null:
		return
	if p.is_local():
		main.open_overlay("")
	quatsch.tun[s] = {"art": "schnitzen", "t": 0.0, "dauer": 2.2}
	if headless:
		return
	var ort := welt(BANK + Vector3(0, 1.05, 0))
	for i in 7:
		get_tree().create_timer(0.3 * i).timeout.connect(func():
			main.play_sfx("schere", ort, -12.0, 0.9)
			main.chips(ort, Color(0.93, 0.76, 0.5), 9))


## Alle: Muster an der Axt in der Hand (und in der Ich-Sicht). Sägen bleiben, wie sie sind.
func _griffe_zeigen() -> void:
	for p in main.players_node.get_children():
		if p.tool_pivot == null:
			continue
		var i := int(main.prog.get("griff", {}).get(p.player_name, -1))
		var an: bool = i >= 0 and not p.hammer.visible and (p.shown_sammel >= 0 or p.shown_tier >= 0 and not main.TOOL_TIERS[p.shown_tier].get("saw", false))
		for h in [p.tool_pivot, p.vtool]:
			if h == null:
				continue
			var m: MeshInstance3D = h.get_node_or_null("Griffmuster")
			if m == null:
				if i < 0:
					continue
				m = MeshInstance3D.new()
				m.name = "Griffmuster"
				h.add_child(m)
			m.visible = an
			if an and int(m.get_meta("i", -1)) != i:
				m.set_meta("i", i)
				m.mesh = main.glb_mesh("res://models/team.glb", "Griff%d" % clampi(i, 0, GRIFFE.size() - 1))


func _fill_griff() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "AXTGRIFF SCHNITZEN"
	var jetzt := int(main.prog.get("griff", {}).get(fk.ich(), -1))
	g.hinweis(body, "Such dir ein Muster aus. Alle sehen es an deiner Axt.")
	var ra: GridContainer = g.raster(body, 2)
	for i in GRIFFE.size():
		var k: PanelContainer = g.kachel(ra, "", g.GOLD, GRIFFE[i], "", [["✓ Hast du" if jetzt == i else "Schnitzen", jetzt != i, func(): req_griff.rpc_id(1, i)]], "card_max" if jetzt == i else "card")
		if not headless:
			_griff_bild(k, i)
	g.knopf(body, "Wieder glatt schleifen", jetzt >= 0, func(): req_griff.rpc_id(1, -1))


## Das Muster als echtes Modell in der Kachel
func _griff_bild(k: PanelContainer, i: int) -> void:
	var c := SubViewportContainer.new()
	c.stretch = true
	c.custom_minimum_size = Vector2(0, 74)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	c.add_child(vp)
	var ding := Node3D.new()
	vp.add_child(ding)
	fk.rolle(ding, 0.034, 0.7, Vector3(0, 0.3, 0), Color(0.72, 0.5, 0.3), 9)
	fk.teil(ding, GLB, "Griff%d" % i, Vector3.ZERO)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.2
	cam.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)), Vector3(0, 0.3, 2)) * Transform3D.IDENTITY
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.7
	cam.environment = env
	vp.add_child(cam)
	var li := DirectionalLight3D.new()
	li.rotation = Vector3(-0.7, 0.6, 0)
	vp.add_child(li)
	var v: VBoxContainer = main.guistil.spalte(k)
	v.add_child(c)
	v.move_child(c, 1)


# ================================================================ Stativ und Gruppenfoto

@rpc("any_peer", "call_local", "reliable")
func req_stativ(was: String) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or node == null:
		return
	match was:
		"nehmen":
			if int(st.trag) == 0 and los_t < 0.0 and main._flat(p.global_position).distance_to(main._flat(stativ.global_position)) < 5.0:
				stativ_fx.rpc(s, true, Vector3.ZERO, 0.0)
		"stellen":
			if int(st.trag) == s:
				var vorn: Vector3 = p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(0, 0, -3.6)
				var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 1.0, 0), vorn + Vector3(0, 1.0, 0), 1)
				q.exclude = [p.get_rid()]
				var h: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(q)
				if not h.is_empty():
					vorn = (h.position as Vector3).move_toward(p.global_position, 0.6)
				q = PhysicsRayQueryParameters3D.create(vorn + Vector3(0, 1.5, 0), vorn - Vector3(0, 6, 0), 1)
				h = p.get_world_3d().direct_space_state.intersect_ray(q)
				vorn.y = h.position.y if not h.is_empty() else p.global_position.y
				stativ_fx.rpc(0, true, vorn, main._yaw_to(vorn, p.global_position))
		"heim":
			if int(st.trag) in [0, s] and los_t < 0.0:
				stativ_fx.rpc(0, false, Vector3.ZERO, 0.0)
		"los":
			if int(st.trag) == 0 and los_t < 0.0 and main._flat(p.global_position).distance_to(main._flat(stativ.global_position)) < 6.0 and not _zu_schnell(s, "foto", 5000):
				los_fx.rpc(s)


@rpc("authority", "call_local", "reliable")
func stativ_fx(trag: int, frei: bool, p: Vector3, y: float) -> void:
	st = {"trag": trag, "frei": frei, "p": p, "y": y}
	_stativ_ort()
	if trag == main._my_id():
		main.open_overlay("")
		main.notify_local("Du trägst die Kamera. Such eine schöne Stelle und stell sie mit [E] auf.")
	if not headless and stativ:
		main.play_sfx("holzblock", stativ.global_position, -2.0, 0.8)


func _stativ_ort() -> void:
	if stativ == null or node == null:
		return
	stativ.visible = node.visible
	var p = main._player(int(st.trag)) if int(st.trag) != 0 else null
	if p:
		stativ.global_transform = Transform3D(Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, 1.2), p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(0.36, 1.55, 0.55))
	elif st.frei:
		stativ.global_transform = Transform3D(Basis(Vector3.UP, float(st.y)), st.p)
	else:
		stativ.global_transform = node.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), STATIV)


@rpc("authority", "call_local", "reliable")
func los_fx(s: int) -> void:
	los_t = AUSLOESER
	los_wer = s
	if s == main._my_id():
		main.open_overlay("")
	if fk.nah(stativ, 40.0):
		main.notify_local("Der Selbstauslöser läuft! In 10 Sekunden wird geknipst. Alle vor die Kamera!")


func _foto_tick(delta: float) -> void:
	foto_t = maxf(0.0, foto_t - delta)
	if los_t < 0.0:
		return
	var war := los_t
	los_t -= delta
	if los_t < 2.0:
		foto_t = maxf(foto_t, 2.2)
	if not headless:
		var takte := 1.0 if los_t > 3.0 else 4.0
		lampe.visible = fmod(los_t * takte, 1.0) > 0.5
		if int(war * takte) != int(los_t * takte) and los_t > 0.0:
			main.play_sfx("ticktack", stativ.global_position + Vector3(0, 1.4, 0), 0.0, 1.0)
			if los_t < 3.0 or int(los_t) % 5 == 4:
				main.float_text(stativ.global_position + Vector3(0, 2.2, 0), str(int(ceilf(los_t))), Color(1, 0.6, 0.4), 90)
	if los_t <= 0.0:
		los_t = -1.0
		lampe.visible = false
		if los_wer == main._my_id():
			_klick()


## Nur der, der ausgelöst hat: ein Bild durch die Linse vom Stativ. Der Host prüft es wie jedes Foto und klebt es ins Erinnerungsbuch.
func _klick() -> void:
	if headless:
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.world_3d = main.get_viewport().find_world_3d()
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 250.0
	cam.set_cull_mask_value(20, false)  # ohne die Namen über den Köpfen (player.gd)
	vp.add_child(cam)
	cam.global_transform = stativ.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.02), Vector3(0, 1.45, -0.45))
	cam.make_current()
	stativ.visible = false
	var lp = main.local_player
	var ich_weg: bool = lp != null and lp.first_person
	if ich_weg:
		lp.model.visible = true  # in der Ich-Sicht ist die eigene Figur sonst unsichtbar
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	stativ.visible = true
	if ich_weg:
		lp.model.visible = false
	if img == null or img.is_empty():
		return
	img.resize(fk.fotos.BREITE, fk.fotos.HOEHE, Image.INTERPOLATE_BILINEAR)
	fk.fotos.req_foto.rpc_id(1, img.save_jpg_to_buffer(0.85), "gruppe")
	fk.fotos.blitz.rpc(stativ.global_position + Vector3(0, 1.6, 0))
	main.notify_local("Klick! Das Gruppenfoto hängt an der Fotowand und klebt im Erinnerungsbuch.")


## Host, aus fotos.req_foto: wer ist drauf?
func foto_fertig(s: int, id: int) -> void:
	var wer := []
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(main._flat(stativ.global_position)) < FOTO_NAH:
			wer.append(p.player_name)
			main._stat(p.peer_id, "gruppenfoto", 1)
	if wer.is_empty():
		wer.append(main._pname(s))
	rueck.foto_da(id, wer)


func _fill_foto() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "GRUPPENFOTO"
	g.kachel(body, "ht_foto", g.GOLD, "Foto machen", "Nach 10 Sekunden wird geknipst. Stellt euch vor die Kamera, eure Figuren winken von allein.", [["Selbstauslöser", true, func(): req_stativ.rpc_id(1, "los")]], "card_max", -1, true)
	g.kachel(body, "st_rucksack", g.GOLD, "Mitnehmen", "Trag die Kamera auf dem Rücken und stell sie auf, wo es schön ist.", [["Mitnehmen", true, func(): req_stativ.rpc_id(1, "nehmen")]], "card", -1, true)
	if st.frei:
		g.kachel(body, "ht_heim", g.GOLD, "Zurückbringen", "Die Kamera steht dann wieder am Treffpunkt.", [["Zurückbringen", true, func():
			req_stativ.rpc_id(1, "heim")
			main.open_overlay("")]], "card", -1, true)


# ================================================================ Zettel: Aufgaben verteilen und Nachrichten hinterlassen

func zettel() -> Array:
	return main.prog.get("zettel", [])


## Summe einer Zahl: für einen Spieler oder für alle ("")
func _summe(fuer: String, key: String) -> float:
	if fuer != "":
		return float(main.stats.get(fuer, {}).get(key, 0.0))
	var s := 0.0
	for n in main.stats:
		s += float(main.stats[n].get(key, 0.0))
	return s


func stand_von(z: Dictionary) -> int:
	return clampi(int(_summe(str(z.fuer), str(z.key)) - float(z.start)), 0, int(z.soll))


func zettel_text(z: Dictionary) -> String:
	if str(z.key) == "":
		return str(z.text)
	for a in AUFGABEN:
		if a[0] == z.key:
			return tr(a[1] % int(z.soll))
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_zettel(art: int, menge: int, fuer: String, text: String) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and _am_brett(s) and not _zu_schnell(s, "zettel", 500):
		aufhaengen(s, art, menge, fuer, text)


## art -1 = Nachricht, sonst Nummer aus AUFGABEN
func aufhaengen(s: int, art: int, menge: int, fuer: String, text: String) -> bool:
	if fuer != "" and not main.stats.has(fuer) and not main.players_node.get_children().any(func(p): return p.player_name == fuer):
		return false
	var z := {"id": int(Time.get_unix_time_from_system() * 100.0) % 2000000000 + zettel().size(), "von": main._pname(s), "fuer": fuer, "key": "", "soll": 0, "start": 0.0, "text": "", "da": false}
	if art < 0:
		var t := text.strip_edges().strip_escapes().left(TEXT_MAX)
		if t == "":
			main._tell(s, "Schreib zuerst etwas auf den Zettel.")
			return false
		z.text = t
	else:
		if art >= AUFGABEN.size() or menge < 0 or menge > 2:
			return false
		z.key = AUFGABEN[art][0]
		z.soll = AUFGABEN[art][2][menge]
		z.start = _summe(fuer, z.key)
	if zettel().size() >= ZETTEL_MAX:
		main._tell(s, "Das Brett ist voll. Nimm zuerst einen Zettel ab.")
		return false
	main.prog["zettel"] = zettel() + [z]
	main._send_team(0, "%s hat einen Zettel für %s aufgehängt." % [z.von, fuer if fuer != "" else "alle"])
	return true


@rpc("any_peer", "call_local", "reliable")
func req_abnehmen(id: int) -> void:
	if multiplayer.is_server() and _am_brett(main._sender()):
		main.prog["zettel"] = zettel().filter(func(z): return int(z.id) != id)
		main.sync_prog.rpc(main.prog)


## Host, alle 2 Sekunden: fertige Aufgaben abhaken, kleine Belohnung
func _zettel_tick() -> void:
	for z in zettel():
		if z.da or str(z.key) == "" or stand_von(z) < int(z.soll):
			continue
		z.da = true
		var geld: float = fk.preis(6.0)
		var wer := []
		for p in main.players_node.get_children():
			if (str(z.fuer) == "" or p.player_name == z.fuer) and fk.heute_frei(p.peer_id, "zettel", 6):
				fk.heute_plus(p.peer_id, "zettel")
				main._stat(p.peer_id, "zettel", 1)
				main._give(p.peer_id, quatsch.FRUECHTE[randi() % 3], 2)
				wer.append(p.player_name)
		if not wer.is_empty():
			main.money += geld
		main._send_team(0, "Zettel erledigt: %s! +%s Geld" % [zettel_text(z), main.fmt(geld if not wer.is_empty() else 0.0)])
		main.play_fanfare.rpc()
		return


## Zettel und Klatsch hängen am selben Brett
func brett_reiter(offen: int) -> void:
	main.guistil.reiter(main.overlay_body, ["Zettel", "Klatsch"], offen, func(i: int):
		if i == 0:
			zeig("zettel")
		else:
			fk.campleute.fenster = "brett"
			fk.oeffnen(fk.campleute, main.local_player.global_position))


func _fill_zettel() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "SCHWARZES BRETT"
	brett_reiter(0)
	var l := zettel()
	if not l.is_empty():
		var ra: GridContainer = g.raster(body)
		for z in l:
			var id := int(z.id)
			var wer := tr("Von %s für %s") % [g.roh(str(z.von)), g.roh(str(z.fuer)) if str(z.fuer) != "" else tr("alle")]
			var k: PanelContainer = g.kachel(ra, "f_brief" if str(z.key) == "" else "auftrag", g.GOLD, ("✓ " if z.da else "") + g.roh(zettel_text(z)), wer, [["Abnehmen", true, func(): req_abnehmen.rpc_id(1, id)]], "card_max" if z.da else "card")
			if str(z.key) != "":
				g.balken(g.spalte(k), stand_von(z), int(z.soll), "%d / %d" % [stand_von(z), int(z.soll)])
	if l.size() >= ZETTEL_MAX:
		g.hinweis(body, "Das Brett ist voll. Nimm zuerst einen Zettel ab.")
		return
	g.leiste(body, "Neuer Zettel")
	var v: VBoxContainer = g.blatt(body)
	var namen := [""]
	for p in main.players_node.get_children():
		namen.append(p.player_name)
	for n in main.stats:
		if not n in namen and namen.size() < 8:
			namen.append(n)
	if not neu_fuer in namen:
		neu_fuer = ""
	var a: Array = AUFGABEN[neu_art]
	main.freunde._pick_row(v, "Aufgabe:", tr(a[1] % int(a[2][neu_menge])), func(d: int): neu_art = wrapi(neu_art + d, 0, AUFGABEN.size()), func(d: int): neu_menge = clampi(neu_menge + d, 0, 2))
	main.freunde._pick_row(v, "Für:", neu_fuer if neu_fuer != "" else tr("Alle"), func(d: int): neu_fuer = namen[wrapi(namen.find(neu_fuer) + d, 0, namen.size())], Callable())
	g.knopf(v, "Aufgabe aufhängen", true, func(): req_zettel.rpc_id(1, neu_art, neu_menge, neu_fuer, ""))
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	v.add_child(r)
	var le := LineEdit.new()
	le.placeholder_text = "Nachricht schreiben ..."
	le.max_length = TEXT_MAX
	le.text = neu_text
	le.custom_minimum_size = Vector2(320, 48)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.text_changed.connect(func(t: String): neu_text = t)
	r.add_child(le)
	var ab := func():
		req_zettel.rpc_id(1, -1, 0, neu_fuer, neu_text)
		neu_text = ""
	le.text_submitted.connect(func(_t): ab.call())
	g.knopf(r, "Anheften", true, ab)


# ================================================================ Floß: zusammen paddeln

var schlag_ms := 0


## main._ride_start("floss")
func floss_los() -> void:
	quatsch.tun[main._my_id()] = {"art": "paddel", "t": 0.0, "dauer": 6.0}
	main.notify_local("Drück [Leertaste] im Takt, dann paddelt ihr. Jeder Schlag schiebt alle Flöße an!")


## player._local_move, solange das Floß fährt
func paddeln() -> void:
	if main.ride_kind == "floss" and Input.is_action_just_pressed("jump"):
		req_paddel.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_paddel() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and main._player(s) and not _zu_schnell(s, "paddel", 300):
		paddel_fx.rpc(s)


@rpc("authority", "call_local", "reliable")
func paddel_fx(s: int) -> void:
	quatsch.tun[s] = {"art": "paddel", "t": 0.0, "dauer": 6.0}
	var lp = main.local_player
	if lp and main.ride_kind == "floss" and lp.ride_t >= 0.0:
		lp.ride_t = minf(0.99, lp.ride_t + 0.035)
	if not headless and main._player(s):
		var o: Vector3 = main._player(s).global_position
		main.play_sfx("platsch" if main.sfx.has("platsch") else "pop", o, -8.0, 1.4)
		main.chips(o + Vector3(0.8, 0, 0), Color(0.6, 0.85, 1.0), 10)


# ================================================================ Takt

func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	var war := node.visible
	fk.setzen(self, 16.3)
	if node.visible and not war:
		_stativ_ort()
	auf_t = maxf(0.0, auf_t - delta)
	_foto_tick(delta)
	if int(st.trag) != 0:
		_stativ_ort()
	if stuhl == main._my_id() and not (main.overlay_kind == "fk_" + str(name) and ansicht == "barbier"):
		req_stuhl.rpc_id(1, false)
	takt += delta
	if takt < 0.5:
		return
	takt = 0.0
	if multiplayer.is_server():
		zettel_takt += 1
		if zettel_takt % 4 == 0:
			_zettel_tick()
		for i in 2:
			if int(wippe[i]) != 0 and not _bei(int(wippe[i]), WIPPE, 5.0):
				setz_dich(int(wippe[i]), 0)
		if stuhl != 0 and main._player(stuhl) == null:
			stuhl_fx.rpc(0)
		if int(st.trag) != 0 and main._player(int(st.trag)) == null:
			stativ_fx.rpc(0, false, Vector3.ZERO, 0.0)
	if headless:
		return
	_griffe_zeigen()
	if not int(st.trag) and stativ.visible != node.visible:
		_stativ_ort()


## Host: main ruft das, wenn jemand dazukommt
func an_neuen(id: int) -> void:
	quatsch.an_neuen(id)
	wippe_fx.rpc_id(id, int(wippe[0]), int(wippe[1]))
	stuhl_fx.rpc_id(id, stuhl)
	stativ_fx.rpc_id(id, int(st.trag), bool(st.frei), st.p, float(st.y))
	get_tree().create_timer(9.0).timeout.connect(func():
		if main._player(id) == null:
			return
		var n: int = zettel().filter(func(z): return not z.da and str(z.fuer) in ["", main._pname(id)] and str(z.von) != main._pname(id)).size()
		if n > 0:
			main._tell(id, "Am Schwarzen Brett hängt 1 Zettel für dich." if n == 1 else "Am Schwarzen Brett hängen %d Zettel für dich." % n))


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f: Array = quatsch.selbsttest() + rueck.selbsttest() + helfer.selbsttest()
	var lp: Node3D = main.local_player
	var ort := lp.global_position
	var alt: Dictionary = main.prog.duplicate(true)
	var stats0: Dictionary = main.stats.duplicate(true)
	var geld: float = main.money
	var inv0: Dictionary = main.inv.get(1, {}).duplicate()
	var ich: String = main._pname(1)
	# Zettel: prüfen, zählen, abhaken, volles Brett
	main.prog["zettel"] = []
	main.stats[ich]["baeume"] = 100
	if aufhaengen(1, 0, 9, "", "") or aufhaengen(1, 99, 0, "", "") or aufhaengen(1, -1, 0, "", "  \n ") or aufhaengen(1, 0, 0, "Gibtsnicht", ""):
		f.append("team: falscher Zettel hängt")
	if not aufhaengen(1, 0, 0, ich, "") or not aufhaengen(1, -1, 0, "", "x".repeat(300)) or zettel()[1].text.length() != TEXT_MAX:
		f.append("team: Zettel aufhängen")
	main.stats[ich]["baeume"] = 105
	_zettel_tick()
	if stand_von(zettel()[0]) != 5 or zettel()[0].da:
		f.append("team: Zettel zählt falsch %d" % stand_von(zettel()[0]))
	main.stats[ich]["baeume"] = 112
	_zettel_tick()
	if not zettel()[0].da or main.money <= geld:
		f.append("team: Zettel nicht abgehakt")
	var g1: float = main.money
	_zettel_tick()
	if main.money != g1:
		f.append("team: Zettel zahlt zweimal")
	for i in 12:
		aufhaengen(1, 1, 0, "", "")
	if zettel().size() != ZETTEL_MAX:
		f.append("team: Brett nimmt %d Zettel" % zettel().size())
	# Kiste
	main.prog["kiste"] = {}
	main.inv[1] = {"kokos": 3}
	if kiste_rein(1, "bombe") or not kiste_rein(1, "frucht") or int(main.inv[1].kokos) != 0 or kiste_rein(1, "affe"):
		f.append("team: Kiste füllen")
	if kiste_auf(1) != "frucht" or int(main.inv[1].kokos) != 3 or kiste_auf(1) != "":
		f.append("team: Kiste öffnen")
	auf_t = 0.0
	main.prog["streich_aus"] = {ich: true}
	kiste_rein(1, "torte")
	if kiste_auf(1) != "konfetti":
		f.append("team: Torte trotz Schalter")
	auf_t = 0.0
	# Bart: nie länger als gewachsen
	main.prog["bart_stil"] = {ich: [1, 2]}
	if bart(ich, 3)[0] != 1 or bart(ich, 0)[0] != 0 or bart("Neu", 2)[0] != 2 or bart(ich, 3)[1] != FORMEN[2][1]:
		f.append("team: Bartlänge")
	# Wippe: beide sitzen, der Untere stößt sich ab und kommt hoch
	if node:
		lp.global_position = welt(WIPPE + Vector3(1.9, 0.2, -1.0))
		setz_dich(1, 1)
		if int(wippe[1]) != 1:
			f.append("team: Wippe hinsetzen")
		for i in 60:
			_wippe_tick(0.03)
		var tief := sitz(1).y
		wippe = [77, 1]
		stoss_fx(1)
		for i in 60:
			_wippe_tick(0.03)
		if sitz(1).y < tief + 0.6 or lp.global_position.distance_to(sitz(1)) > 0.8:
			f.append("team: Wippe kippt nicht %.2f %.2f" % [tief, sitz(1).y])
		wippe = [0, 1]
		setz_dich(1, 0)
		if 1 in wippe:
			f.append("team: Wippe absteigen")
		if not fk.innen(node).is_empty():
			f.append("team: Teile stecken ineinander %s" % str(fk.innen(node)))
	else:
		f.append("team: Treffpunkt fehlt")
	letzte.clear()
	main.prog = alt
	main.stats = stats0
	main.money = geld
	main.inv[1] = inv0
	lp.global_position = ort
	lp.velocity = Vector3.ZERO
	return f


func innen_check() -> Array:
	return fk.innen(node)


## --u161: Kontrollbilder (mit drei Freunden aus Holz: nur Figuren, keine echten Spieler)
func posen() -> void:
	var l: Array = main.shot_posen
	main.unlocked_zone = maxi(main.unlocked_zone, 3)
	main.day_time = 0.45
	main.stats[fk.ich()] = {"baeume": 146.0, "holz": 210.0, "laufen": 3300.0, "teich": 2.0}
	var leute := []
	for i in 3:
		var p: Node3D = main._spawn_player(71 + i)
		p.player_name = ["Mara", "Jonas", "Ole"][i]
		p._apply_skin(1 + i * 2)
		leute.append(p)
	main.prog["look"] = {"Mara": {"hut": 1}, "Jonas": {"hut": 4}}
	main.prog["bart"] = {"Mara": 70, "Jonas": 400, "Ole": 200}
	var hin := func(p: Node3D, wo: Vector3, zu: Vector3) -> void:
		p.position = wo
		p.target_pos = wo
		p.yaw = main._yaw_to(wo, zu)
		p.target_yaw = p.yaw
	var weg := func() -> void:
		main.open_overlay("")
		quatsch.traegt.clear()
		quatsch.geklaut.clear()
		quatsch.tun.clear()
		wippe = [0, 0]
		main.overlay_layer.visible = false
		for i in 3:
			hin.call(leute[i], welt(Vector3(-30, 0, -20 - i)), welt(Vector3.ZERO))
	var bild := func(n: String, cb: Callable, warten := 1.2) -> void:
		l.append(["u161_" + n, func():
			weg.call()
			await cb.call()
			await get_tree().create_timer(warten).timeout])
	bild.call("platz", func():
		main.prog["zettel"] = []
		aufhaengen(1, 0, 1, "Mara", "")
		aufhaengen(1, 2, 0, "", "")
		aufhaengen(1, -1, 0, "Jonas", "Bin gleich zurück, lass mir den dicken Baum!")
		aufhaengen(1, 5, 0, "", "")
		main.prog.zettel[1].da = true
		main._pose(welt(Vector3(0.6, 0.4, -7.4)), welt(Vector3(0, 1.0, 0)), -0.12))
	bild.call("brett", func(): main._pose(fk.campleute.node.global_transform * Vector3(0.2, 0.2, -2.7), fk.campleute.node.global_position, 0.02))
	bild.call("wippe", func():
		wippe = [71, 72]
		w_soll = 0.28
		main._pose(welt(WIPPE + Vector3(0.5, 0.2, -4.6)), welt(WIPPE), -0.08))
	bild.call("barbier", func():
		stuhl = 72
		hin.call(leute[1], welt(STUHL + Vector3(0, 0.05, 0.05)), welt(SPIEGEL))
		main._pose(welt(STUHL + Vector3(2.8, 0.2, 1.4)), welt(STUHL + Vector3(0, 0, 0.6)), -0.1))
	bild.call("kiste", func():
		stuhl = 0
		hin.call(leute[2], welt(KISTE + Vector3(-1.4, 0, 0.2)), welt(KISTE))
		main.prog["kiste"] = {"von": "Mara", "art": "affe"}
		auf_t = 0.0
		kiste_auf(73)
		main._pose(welt(KISTE + Vector3(-2.6, 0.2, -2.6)), welt(KISTE), -0.1), 2.0)
	bild.call("huckepack", func():
		hin.call(leute[0], welt(Vector3(-1.2, 0, -7)), welt(Vector3(-1.5, 0, -12)))
		hin.call(leute[2], welt(Vector3(1.4, 0, -7)), welt(Vector3(1.8, 0, -12)))
		quatsch.traegt = {72: [71, "huckepack"]}
		main._pose(welt(Vector3(0.6, 0.2, -10.6)), welt(Vector3(-0.4, 0, -7)), -0.03))
	bild.call("schultern", func():
		var hk: String = main.prog.hoch.keys()[0]
		main._pose(Vector3(main.prog.hoch[hk][0], 0.2, float(main.prog.hoch[hk][1]) + 6.0), main.CENTER, 0.0)
		quatsch._pfaehle_zeigen()
		main.day_time = 0.45
		var pf: Node3D = quatsch.pfaehle[hk].n
		hin.call(leute[0], pf.global_transform * Vector3(0, 0, -1.5), pf.global_position)
		quatsch.traegt = {73: [71, "schultern"]}
		quatsch.tun = {73: {"art": "greif", "t": 0.0, "dauer": 99.0}}
		main._pose(pf.global_transform * Vector3(2.6, 0.2, -4.4), pf.global_position + Vector3(0, 0, 0), 0.22))
	bild.call("hut", func():
		hin.call(leute[0], welt(Vector3(-0.9, 0, -7)), welt(Vector3(-0.5, 0, -12)))
		hin.call(leute[1], welt(Vector3(0.6, 0, -7)), welt(Vector3(0.4, 0, -12)))
		hin.call(leute[2], welt(Vector3(1.9, 0, -7)), welt(Vector3(0.8, 0, -12)))
		quatsch.geklaut = {71: 72, 73: 72}
		for i in [71, 72, 73]:
			quatsch.staub_fx(i, i - 70)
		main._pose(welt(Vector3(0.5, 0.2, -10.2)), welt(Vector3(0.5, 0, -7)), 0.0))
	bild.call("handschlag", func():
		hin.call(leute[0], welt(Vector3(-0.7, 0, -7)), welt(Vector3(0.7, 0, -7)))
		hin.call(leute[1], welt(Vector3(0.7, 0, -7)), welt(Vector3(-0.7, 0, -7)))
		quatsch.hand_fx(71, 72, [0, 4, 6])
		main._pose(welt(Vector3(0, 0.2, -10.4)), welt(Vector3(0, 0, -7)), 0.0), 0.42)
	bild.call("freude", func():
		for i in 3:
			hin.call(leute[i], welt(Vector3(-1.7 + 1.7 * i, 0, -7)), welt(Vector3(0, 0, -12)))
		quatsch.freude(leute[0].position)
		main._pose(welt(Vector3(0, 0.2, -11.2)), welt(Vector3(0, 0, -7)), 0.0), 5.2)
	bild.call("zeigen", func():
		hin.call(leute[0], welt(Vector3(-0.8, 0, -8)), welt(Vector3(0, 0, -12)))
		hin.call(leute[2], welt(Vector3(1.2, 0, -8)), welt(Vector3(0, 0, -12)))
		main.ping_fx(71, welt(SCHILD + Vector3(0, 2.6, 0)), "Schau mal da!")
		quatsch.pfiff_fx(73, leute[2].position)
		main._pose(welt(Vector3(0.2, 0.2, -11.4)), welt(Vector3(0, 0, -7)), 0.12), 0.7)
	bild.call("griff", func():
		main.prog["griff"] = {"Mara": 0, "Jonas": 2, "Ole": 5, fk.ich(): 1}
		for i in 3:
			hin.call(leute[i], welt(Vector3(-1.2 + 1.2 * i, 0, -8.4)), welt(Vector3(-3 + i, 0, -14)))
		main._pose(welt(Vector3(0, 0.2, -10.8)), welt(Vector3(0, 0, -7)), -0.1))
	bild.call("fenster_freund", func():
		hin.call(leute[0], main.local_player.position + Vector3(1.5, 0, 0), main.local_player.position)
		main.my_inv = {"banane": 3}
		auf_freund(71)
		main.overlay_layer.visible = true)
	bild.call("fenster_zettel", func():
		zeig("zettel", fk.campleute.node.global_position)
		main.overlay_layer.visible = true)
	bild.call("fenster_griff", func():
		zeig("griff", welt(BANK))
		main.overlay_layer.visible = true)
	bild.call("fenster_barbier", func():
		stuhl = main._my_id()
		zeig("barbier", welt(STUHL))
		main.overlay_layer.visible = true)
	bild.call("fenster_ende", func():
		stuhl = 0
		for i in 3:
			await rueck._knipsen()
		var z := {fk.ich(): {"baeume": 146.0, "holz": 210.0, "laufen": 3300.0, "teich": 2.0}, "Mara": {"baeume": 61.0, "holz": 33.0, "getroffen": 7.0, "handschlag": 7.0, "laufen": 2100.0}, "Jonas": {"boss": 77.0, "huete": 5.0, "getragen": 5.0, "baeume": 12.0}}
		var t: Dictionary = rueck.titel(z)
		rueck.zeigen({"min": 84, "geld": 48200.0, "zone": 5, "leute": z.keys().map(func(n): return {"n": n, "t": t[n], "z": z[n]})})
		main.prog["erinnerung"] = [{"s": 1790000000, "min": 84, "zone": 5, "leute": rueck.stand.leute, "foto": 0, "wer": []}]
		main.overlay_layer.visible = true)
	bild.call("buch", func(): rueck.buch_auf(), 1.0)
	bild.call("gruppenfoto", func():
		for i in 3:
			hin.call(leute[i], welt(Vector3(-1.4 + 1.4 * i, 0, -9)), welt(Vector3(0, 0, -14)))
		stativ_fx(0, true, welt(Vector3(0, 0, -13)), main._yaw_to(welt(Vector3(0, 0, -13)), welt(Vector3(0, 0, -9))))
		main._pose(welt(Vector3(4.4, 0.4, -14.5)), welt(Vector3(0, 0, -10.5)), -0.05)
		foto_t = 3.0
		los_wer = main._my_id()
		await _klick()
		foto_t = 4.0, 1.2)
	bild.call("fotowand", func():
		rueck.buch_auf()
		fk.natur.buch.blaettern(0), 1.2)
	bild.call("helfer_nacht", func():
		main.day_time = 0.9
		main.prog.hw = []
		for i in 5:
			main.prog.hw.append({"n": ["Horst", "Uschi", "Kalle", "Berta", "Fiete"][i], "xp": 9.0, "mood": 90.0, "task": "faellen", "tr": "flink", "k": i % 4, "bett": i < 4, "hut": [1, 6, 9, 8, -1][i], "satt": 100.0})
		main.workers.clear()
		var ma: Vector3 = helfer.matten_ort(1)
		main._pose(ma + (ma - main._flat(main.FIRE_POS)).normalized() * 3.6 + Vector3(0, 1.0, 0), ma, -0.42), 9.0)
	bild.call("tafel_helfer", func():
		main.day_time = 0.45
		main.holztafel.umschalten()
		main.holztafel.gehe("helfer"), 1.2)
	bild.call("tafel_wunsch", func():
		main.day_time = 0.45
		main.holztafel.umschalten()
		main.holztafel.gehe("helfer")
		main.holztafel.wer = "Fiete"
		main.holztafel.fuellen(), 1.2)
	var hier := func(x: float, z: float) -> Vector3: return main._flat(main.CENTER) + Vector3(6.0 + x, 0.2, 8.0 + z)   # Update 214: offener Platz im Camp
	bild.call("streiche", func():
		for i in 3:
			hin.call(leute[i], hier.call(0.1 + 1.4 * i, 0.0), hier.call(0.6 + i, 5.0))
			quatsch.streiche.streich_fx(71 + i, ["ballon", "wolke", "enten"][i], 50.0, 0)
		main._pose(hier.call(1.0, 2.9), hier.call(1.4, 0.0), 0.0), 2.5)
	bild.call("streich_zettel", func():
		hin.call(leute[1], hier.call(0.0, 0.0), hier.call(0.0, -5.0))
		quatsch.streiche.streich_fx(72, "zettel", 60.0, 2)
		main._pose(hier.call(0.5, 2.6), hier.call(0.0, 0.0), 0.0))
	bild.call("streich_enten", func():
		hin.call(leute[2], hier.call(1.2, -2.0), hier.call(1.2, -9.0))
		quatsch.streiche.streich_fx(73, "enten", 50.0, 0)
		hin.call(leute[1], hier.call(-0.4, -2.0), hier.call(1.2, 3.0))
		quatsch.streiche.streich_fx(72, "wolke", 50.0, 0)
		main._pose(hier.call(1.0, 2.9), hier.call(0.6, -2.0), -0.02), 2.5)
	bild.call("streich_blumen", func():
		quatsch.streiche.streich_fx(71, "blumen", 40.0, 0)
		main._pose(hier.call(1.0, 2.9), hier.call(1.4, 0.0), -0.3)
		for i in 10:
			hin.call(leute[0], hier.call(-0.4 + 0.35 * i, 0.0), hier.call(9.0, 0.0))
			await get_tree().create_timer(0.08).timeout
		for b in quatsch.streiche.blumen:   # der Testrechner ist langsam, sonst sind sie vor dem Bild schon verblüht
			b.t += 60000)
	bild.call("fenster_streich", func():
		hin.call(leute[0], main.local_player.position + Vector3(1.5, 0, 0), main.local_player.position)
		main.my_inv = {"banane": 3}
		auf_freund(71)
		zeig("streich", main.local_player.position)
		main.overlay_layer.visible = true)
	bild.call("fenster_schenken", func():
		hin.call(leute[0], main.local_player.position + Vector3(1.5, 0, 0), main.local_player.position)
		main.my_inv = {"banane": 3, "stuhl": 2, "harz": 14, "kokos": 5, "leiter": 1}
		main.carry[main._my_id()] = 3
		schenken.auf(71)
		main.overlay_layer.visible = true)
	bild.call("fenster_rueckkehr", func():
		fk.rueckkehr.gruss = {"weg": 26 * 3600, "a": {"b": 100, "z": 5, "l": 9}, "e": {"b": 312, "z": 6, "l": 11, "w": 4}, "jetzt": {"b": 312, "z": 7, "l": 12, "w": 5}, "ohne": [["Mara", 214], ["Jonas", 61]], "anteil": 6, "punkte": 1}
		main.open_overlay("fk_Rueckkehr")
		main.overlay_layer.visible = true)
	for a in OS.get_cmdline_user_args():  # --nur=griff,huckepack
		if a.begins_with("--nur="):
			var nur := a.substr(6).split(",")
			main.shot_posen = l.filter(func(x): return not str(x[0]).begins_with("u161_") or str(x[0]).substr(5) in nur)
