extends "res://winterspiel.gd"
## Runde 217 (Idee i15): Eisloch-Angeln im Wintertal. Rute, Schnur und das rote ! sind die vom Angelteich (main.gd fish_start), nur hängt am Haken
## fast nie ein Fisch. Jedes Ding beschwert sich, und Pinguin Pinkus am Nachbarloch weiß alles besser. Was man hatte, steht im Regal.
## Sind alle zehn da, kommt beim nächsten Zug der Stöpsel vom See hoch: Enten-Fontäne, das Regal ist leer, und es geht von vorn los.
## Host würfelt. Stand: prog.winter.fang {Nummer: wie oft}, prog.winter.stoepsel = so oft gezogen

## [Name, was es sagt, was Pinkus dazu sagt]
const FAENGE := [
	["ein Wecker", "RIIING! Es ist zu früh! Es ist immer zu früh!", "Sechs Jahre habe ich verschlafen. Danke."],
	["eine Teekanne", "Vorsicht, der Tee ist seit 1974 kalt.", "Mit Fisch-Geschmack. Gibt es nirgends sonst."],
	["ein Rollschuh", "Hast du meinen Bruder gesehen? Er ist links.", "Der taugt hier nichts. Ich habe es probiert. Zweimal."],
	["ein Brief vom Fisch", "Lieber Angler, wir ziehen um. Gruß, der Fisch.", "Sie schreiben mir auch. Nie etwas Nettes."],
	["ein Telefon", "Hallo? Es ist für dich. Der Fisch ist dran.", "Leg auf. Er will nur wissen, ob du aufgegeben hast."],
	["eine Unterhose", "Guck nicht so. Ich war auch mal neu.", "Die suche ich seit Dienstag! Ich meine: Die kenne ich nicht."],
	["ein Klodeckel", "Endlich frische Luft!", "Glückwunsch. Jetzt fehlt nur noch der Rest vom Bad."],
	["eine Quietsche-Ente", "QUAAAK! Ich habe da unten gewohnt!", "Setz sie zurück. Sie zahlt Miete."],
	["ein Fahrradlenker", "Klingeling! Der Rest vom Rad kommt später.", "Ein Hai hat das Rad. Er kann nicht lenken."],
	["ein echter Fisch", "Haben Sie einen Termin?", "Ein FISCH?! Wie peinlich. Wirf ihn weg, bevor es jemand sieht."],
]
const LOECHER := [Vector3(0, 0, 0), Vector3(1.4, 0, -5.4), Vector3(1.4, 0, 5.4), Vector3(3.2, 0, -2.4)]
const PINKUS := Vector3(-2.6, 0, 1.6)
const REGAL := Vector3(-8.6, 0, 0)
const FISCH := 9
const STOEPSEL := 10
const SPRUECHE := ["Ich angle hier seit elf Jahren. Gefangen: Schnupfen.", "Psst! Du verscheuchst die Unterhosen.", "Köder? Ich nehme Witze. Es beißt keiner an.", "Mein Loch ist tiefer als deins.", "Der Trick ist, nichts zu erwarten."]

var pinkus: Node3D
var regal: Node3D
var schild_: Label3D
var regal_stand := ""
var mein_loch := 0
var letzte := {}               # Host: Spieler -> ms
var spruch_t := 6.0
var fontaene := 0.0            # Sekunden, die noch Enten fliegen
var enten: Array = []          # [Knoten, Tempo]


func _init() -> void:
	super()
	ort = Vector3(-14, 0, -6)
	weit = 12.0
	titel = "Eisloch-Angeln"


func fang() -> Dictionary:
	return weiss("fang", {})


## Host: was hängt dran? Was noch fehlt, kommt öfter. zufall: zwei Zahlen 0 bis 1
static func was(da_: Dictionary, z1: float, z2: float) -> int:
	var fehlt := range(FAENGE.size()).filter(func(i): return int(da_.get(str(i), 0)) == 0)
	if fehlt.is_empty():
		return STOEPSEL
	if z1 < 0.62:
		if fehlt.size() > 1:
			fehlt.erase(FISCH)   # der Fisch kommt meistens zuletzt
		return fehlt[mini(int(z2 * fehlt.size()), fehlt.size() - 1)]
	return mini(int(z2 * 9.0), 8) if z1 < 0.93 else FISCH


func aufbau() -> void:
	regal_stand = ""
	enten = []
	regal = gelenk(REGAL)
	regal.rotation.y = -PI * 0.5
	modell("w_regal", Vector3.ZERO, regal)
	fk.kollision(regal, [[Vector3(4.8, 3.0, 0.8), Vector3(0, 1.5, 0)]])
	schild_ = fk.schild(regal, "", Vector3(0, 2.95, -0.09), 58, Color(1, 0.97, 0.88))
	if headless:
		return
	for l in LOECHER:
		modell("w_loch", l)
		modell("w_hocker", l + Vector3(-1.25, 0, 0.5), node, 0.8, 1.3)
	modell("w_loch", PINKUS + Vector3(1.3, 0, 0), node, 0.85)
	modell("w_hocker", PINKUS + Vector3(-0.05, 0, 0), node, 0.62, -PI * 0.5)
	pinkus = pingu(node, PINKUS + Vector3(0, 0.42, 0), 1.0, -PI * 0.5)
	modell("w_angel", Vector3(0.28, 0.4, -0.25), pinkus, 1.0)


func _regal() -> void:
	var neu_ := str(fang()) + str(weiss("stoepsel", 0))
	if neu_ == regal_stand or regal == null:
		return
	regal_stand = neu_
	for c in regal.get_children():
		if c.has_meta("ding"):
			c.queue_free()
	var da_ := fang()
	schild_.text = tr("WAS HIER SO BEISST  %d/10") % da_.size()
	for i in FAENGE.size():
		var m := modell("w_fund_%d" % i, Vector3(1.8 - 1.2 * (i % 4), [1.21, 0.41, 2.01][i / 4], 0), regal, 0.85)
		m.set_meta("ding", true)
		if int(da_.get(str(i), 0)) == 0:
			m.material_override = fk.umriss()
	if int(weiss("stoepsel", 0)) > 0:
		var m := modell("w_stoepsel", Vector3(-1.6, 2.01, 0), regal, 0.7)
		m.set_meta("ding", true)
		var l: Label3D = fk.schild(regal, "x%d" % int(weiss("stoepsel", 0)), Vector3(-1.6, 1.92, -0.42), 40, Color(1, 0.9, 0.5))
		l.set_meta("ding", true)


# ---------------------------------------------------------------- Host

func gezogen(_p: Vector3) -> void:
	req_fang.rpc_id(1, mein_loch)


@rpc("any_peer", "call_local", "reliable")
func req_fang(l: int) -> void:
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec()
	if not multiplayer.is_server() or l < 0 or l >= LOECHER.size() or not da(s) or jetzt - int(letzte.get(s, -9999)) < 1500:
		return
	letzte[s] = jetzt
	var i := was(fang(), randf(), randf())
	if i == STOEPSEL:
		merken("fang", {})
		plus("stoepsel")
		main._send_team(0, "%s hat den Stöpsel vom See gezogen! Das war NICHT der Plan!" % main._pname(s))
		for p in leute_im_tal():
			lohn(p.peer_id, "stoepsel", 8.0, "Für den Stöpsel gibt es Finderlohn.", 1)
	else:
		var da_: Dictionary = fang().duplicate()
		da_[str(i)] = int(da_.get(str(i), 0)) + 1
		merken("fang", da_)
		if i == FISCH:
			main._give(s, "fisch", 1)
			fk.erfahrung.geben(s, "fisch")
			lohn(s, "eisfisch", 3.0, "Ein echter Fisch! Selten hier.")
		else:
			lohn(s, "eisangel", 0.8, "Das Ding war Finderlohn wert.", 6)
	fang_fx.rpc(s, l, i, multiplayer.is_server() and int(fang().get(str(i), 0)) == 1)


@rpc("authority", "call_local", "reliable")
func fang_fx(s: int, l: int, i: int, neu_: bool) -> void:
	if headless or node == null:
		return
	var o: Vector3 = LOECHER[l]
	ton("platsch", o, 0.0, 1.1)
	main.chips(welt(o) + Vector3(0, 0.4, 0), Color(0.6, 0.85, 1.0), 20)
	if i == STOEPSEL:
		_stoepsel(o)
		return
	var n := gelenk(o)
	modell("w_fund_%d" % i, Vector3.ZERO, n, 1.25)
	var p = main._player(s)
	var ziel: Vector3 = o + Vector3(-0.6, 0.02, 1.7)
	if p:
		var hin: Vector3 = node.to_local(p.global_position) - o
		hin.y = 0.0
		ziel = o + hin.limit_length(2.2) + hin.normalized().cross(Vector3.UP) * 1.1 + Vector3(0, 0.02, 0)
		n.rotation.y = atan2(-(hin.x), -(hin.z))
	var tw := n.create_tween()
	tw.tween_method(func(v: float):
		n.position = o.lerp(ziel, v) + Vector3(0, sin(v * PI) * 3.4, 0)
		n.rotation.z = v * TAU * 2.0, 0.0, 1.0, 0.9)
	tw.tween_callback(func():
		ton("plumps", n.position, -4.0, 1.2)
		pop(n)
		rede(n, 1.25, FAENGE[i][1], 4.5)
		if i == 0:
			ton("klingel", n.position, 2.0, 1.3)
		elif i in [4, 8]:
			ton("bell", n.position, 0.0, 1.4)
		elif i == 7:
			ton("ente", n.position))
	tw.tween_interval(2.2)
	tw.tween_callback(func(): rede(pinkus, 1.35, FAENGE[i][2], 4.0))
	tw.tween_interval(4.6)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(n.queue_free)
	if s == ich_id():
		main.notify_local(("Neu im Regal: %s!" if neu_ else "Schon wieder: %s.") % tr(FAENGE[i][0]))
		if neu_:
			main.play_sfx("pling", null, -4.0)
	_regal.call_deferred()


func pop(n: Node3D) -> void:
	var g := n.scale
	n.scale = g * Vector3(1.3, 0.7, 1.3)
	n.create_tween().tween_property(n, "scale", g, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _stoepsel(o: Vector3) -> void:
	var n := gelenk(o)
	modell("w_stoepsel", Vector3.ZERO, n, 1.6)
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", 2.6, 0.5)
	tw.tween_interval(1.2)
	tw.tween_property(n, "position:y", -0.4, 0.4).set_delay(7.0)
	tw.tween_callback(func():
		n.queue_free()
		ton("plumps", o, 2.0, 0.6)
		rede(pinkus, 1.35, "So. Wieder zu. Das ziehen wir euch vom Taschengeld ab.", 5.0))
	fontaene = 6.5
	ton("blubber", o, 4.0, 0.5)
	main._shake_near(welt(o), 0.4, 30.0)
	rede(pinkus, 1.35, "WER HAT DEN STÖPSEL GEZOGEN?!", 3.5)
	main.show_banner("DER STÖPSEL!", "Der See läuft aus. Und unten wohnten Enten.")


# ---------------------------------------------------------------- Alle

func bild(delta: float) -> void:
	_regal()
	var t := Time.get_ticks_msec() * 0.001
	if nah(40.0):
		pinkus.bewegen(delta, 0.0, "freude" if fontaene > 0.0 else "")
	spruch_t -= delta
	if spruch_t < 0.0:
		spruch_t = randf_range(13.0, 22.0)
		if nah(11.0) and fontaene <= 0.0:
			rede(pinkus, 1.35, SPRUECHE.pick_random(), 4.0)
	if fontaene > 0.0:
		fontaene -= delta
		if enten.size() < 22 and fmod(t, 0.28) < delta:
			var l: Vector3 = LOECHER[randi() % LOECHER.size()]
			var e := modell("w_ente", l, node, randf_range(0.9, 1.7), randf() * TAU)
			enten.append([e, Vector3(randf_range(-3, 3), randf_range(8, 12), randf_range(-3, 3)), 9.0])
			ton("ente", l, -4.0, randf_range(0.8, 1.6))
			main.chips(welt(l) + Vector3(0, 1, 0), Color(0.6, 0.85, 1.0), 14)
	for e in enten.duplicate():
		e[2] -= delta
		e[1].y -= 13.0 * delta
		var n: Node3D = e[0]
		n.position += e[1] * delta
		n.rotation.y += delta * 6.0 * float(n.position.y > 0.05)
		if n.position.y < 0.02:
			n.position.y = 0.02
			e[1] = Vector3(e[1].x * 0.96, maxf(0.0, -e[1].y * 0.35), e[1].z * 0.96)
		if e[2] < 0.0:
			n.queue_free()
			enten.erase(e)


func target(_p: Vector3) -> Array:
	if node == null or main.fish_state != "":
		return []
	for i in LOECHER.size():
		if fk.schaut(welt(LOECHER[i]) + Vector3(0, 0.2, 0), 3.4, 0.7):
			return ["loch", i]
	return []


func prompt(_t: Array) -> String:
	return "[E] Ins Eisloch angeln"


func use(t: Array) -> void:
	mein_loch = int(t[1])
	main.fish_start(welt(LOECHER[mein_loch]) + Vector3(0, 0.1, 0), self)


func selbsttest() -> Array:
	var f := []
	var da_ := {}
	var zuege := 0
	seed(5)
	while was(da_, randf(), randf()) != STOEPSEL and zuege < 200:
		var i := was(da_, randf(), randf())
		if i == STOEPSEL:
			break
		da_[str(i)] = int(da_.get(str(i), 0)) + 1
		zuege += 1
	randomize()
	if da_.size() != FAENGE.size() or zuege > 80:
		f.append("eisangeln: nach %d Zügen %d Sachen" % [zuege, da_.size()])
	for l in LOECHER:
		if (ort + l).distance_to(fk.wintertal.SEE) > fk.wintertal.SEE_R - 1.0:
			f.append("eisangeln: Loch %s liegt an Land" % l)
	print("EISANGELN alle zehn nach %d Zügen" % zuege)
	return f


func posen() -> void:
	bild_pose("eisangeln_fang", Vector3(3.2, 0, 3.4), Vector3(-2.0, 0, -0.6), 0.0, func():
		main.prog["winter"] = {"fang": {"0": 1, "2": 3, "5": 1, "7": 1}, "stoepsel": 1}
		fang_fx(1, 0, 5, true), 1.9)
	bild_pose("eisangeln_regal", Vector3(-4.6, 0, 1.0), REGAL, 0.05, func():
		main.prog["winter"] = {"fang": {"0": 1, "2": 3, "5": 1, "7": 1, "9": 1, "4": 1}, "stoepsel": 1})
	bild_pose("eisangeln_stoepsel", Vector3(6.0, 0, 7.0), Vector3(0, 0, 0), 0.1, func(): fang_fx(1, 0, STOEPSEL, true), 3.0)
