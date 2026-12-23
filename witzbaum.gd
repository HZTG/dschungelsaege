extends "res://einfallort.gd"
## Update 168 (w_39) Der Baum, der Witze erzählt: dick, rot-gepunktete Fliege, sehr schlechte Witze. Steht in Zone 2 neben einem Waldweg.
## [E] = noch einer. Erst die Frage, dann Pause, dann die Pointe, dann lacht er selbst am lautesten. Alle in der Nähe hören mit.
## Kein Witz kommt zweimal, bevor alle dran waren. Nach jedem zehnten lacht er so sehr, dass etwas aus seiner Krone fällt, erst auf die eigene Nase.
## Englisch hat eigene Witze (uebersetzung/en.json), Wortspiele kann man nicht übersetzen. Daten: prog.witz {n erzählt, s Mischung}

const PLATZ := AABB(Vector3(-2.4, 0, -2.4), Vector3(4.8, 8.5, 4.8))
const ZONE := 2
const FRAGE_S := 2.9        # so lange wartet man auf die Pointe
const LACH_S := 3.2
const DAUER := 7.4
const GABEN_TAG := 3
const GABEN := [["kokos", 3], ["melone", 2], ["banane", 5], ["splitter", 4], ["gold", 1]]
const WITZE := [
	["Was ist ein Keks unter einem Baum?", "Ein schattiges Plätzchen!"],
	["Warum können Bäume so schlecht Witze erzählen?", "Weil die Pointe immer erst im Herbst fällt."],
	["Fragt der kleine Baum: Papa, wann bin ich endlich groß?", "Psst! Frag nicht so laut. Da vorne steht einer mit Axt."],
	["Wie nennt man einen Bumerang, der nicht zurückkommt?", "Stock."],
	["Treffen sich zwei Holzwürmer. Sagt der eine: Was macht eigentlich dein Sohn?", "Der arbeitet jetzt in der Bank."],
	["Was ist das Lieblingsfach von Bäumen?", "Stammkunde!"],
	["Wie viele Affen braucht man, um eine Laterne anzumachen?", "Fünf. Einer macht sie an, und vier klauen sie."],
	["Eine Schnecke wird von einer Schildkröte überfahren. Fragt der Arzt: Wie ist das passiert?", "Keine Ahnung. Es ging alles so schnell!"],
	["Was liegt am Strand und redet undeutlich?", "Eine Nuschel."],
	["Kommt ein Faultier zur Arbeit. Sagt der Chef: Du bist drei Tage zu spät!", "Sagt das Faultier: Aber ich bin gerannt!"],
	["Ein Specht klopft zehn Stunden lang am selben Baum. Was hat er danach?", "Kopfweh. Und ich auch."],
	["Warum verliere ich beim Kartenspielen?", "Ich habe tausend Blätter auf der Hand, und im Herbst sieht sie jeder."],
	["Ich war mal mit einer Buche verabredet.", "Es hat nicht geklappt. Sie war ausgebucht."],
	["Was macht eine Wolke, wenn es sie juckt?", "Sie fliegt zum Wolkenkratzer."],
	["Was hat vier Beine und kann fliegen?", "Zwei Vögel."],
	["Geht ein Holzfäller zum Arzt: Ich höre ständig Bäume reden!", "Sagt der Arzt: Und was sagen die? Sagt der Holzfäller: Dass Sie eine Birke sind."],
	["Warum summen Bienen?", "Sie haben den Text vergessen."],
	["Was ist schwerer, ein Kilo Federn oder ein Kilo Holz?", "Das Holz. Das musst du nämlich selbst ins Camp tragen."],
	["Warum tragen Affen keine Schuhe?", "Versuch mal, vier gleiche in einem Karton zu bekommen."],
	["Was ist grün und klopft an die Tür?", "Ein Klopfsalat."],
	["Kennst du den Witz von dem Baum, der umfällt, und keiner ist da?", "Siehst du. Es war ja auch keiner da."],
	["Was sagt ein großer Stift zu einem kleinen Stift?", "Wachs mal, Stift!"],
	["Was machen zwei Bäume bei ihrem ersten Treffen?", "Sie stehen nur so rum. Nach zwanzig Jahren berühren sich zum ersten Mal die Wurzeln."],
	["Was ist unsichtbar und riecht nach Banane?", "Ein Affenpups."],
	["Was ist orange und läuft den Berg hinauf?", "Eine Wanderine."],
	["Warum hat der Förster immer eine Leiter dabei?", "Er will endlich mal auf einen grünen Zweig kommen."],
	["Sagt der Holzfäller zum Baum: Das tut jetzt gar nicht weh.", "Sagt der Baum: Dir vielleicht nicht!"],
	["Was wünscht sich ein Baum zum Geburtstag?", "Dass keiner nachzählt. Unsere Ringe gehen niemanden etwas an."],
	["Was sagt Opa, wenn er sich bückt?", "Wenn ich schon mal hier unten bin: Was kann ich sonst noch erledigen?"],
	["Was ist der Unterschied zwischen dir und einem Eichhörnchen?", "Das Eichhörnchen vergisst auch alles. Aber es fragt nicht dreimal nach dem Weg."],
	["Was sitzt auf dem Ast und winkt?", "Ein Huhu."],
	["Ich kenne einen Witz über meine Rinde.", "Aber der ist so flach, der passt noch drunter."],
	["Sagt eine Axt zur anderen: Heute war ich richtig gut.", "Sagt die andere: Ach komm. Du warst doch wieder total stumpf."],
	["Warum steht der Pilz im Wald?", "Weil die Tannen zapfen!"],
	["Was macht ein Holzfäller im Winter?", "Dasselbe wie im Sommer. Nur mit Zähneklappern im Takt."],
	["Wie lange dauert es, bis ein Baum lacht?", "Bei deinem Gesicht? Gar nicht lange!"],
]
const NACH := ["HAHAHA! Der ist so schlecht!", "HOHOHO! Verstehst du? VERSTEHST DU?", "HIHIHI! Den habe ich von einer Eiche!", "HAHA! Ich kann nicht mehr!", "HOHO! Meine Rinde platzt!"]
const ZEHN := "HAHAHA! AUA! Was war das denn?"

var krone: Node3D
var stamm: Node3D
var augen: Array = []
var brauen: Array = []
var lider: Array = []
var arme: Array = []
var auf: Node3D
var zu: Node3D
var fliege: Node3D
var blase: Label3D
var t := -1.0               # laufender Witz
var witz := 0
var zehnter := false
var pointe := false
var frei_ab := 0.0          # Host


func _init() -> void:
	_init_name("witzbaum")
	wild = ZONE
	radius = 2.6
	titel = "Witze-Baum"


func bauen() -> void:
	node = Node3D.new()
	node.name = "WitzBaum"
	main.add_child(node)
	stamm = Node3D.new()
	node.add_child(stamm)
	modell("WitzStamm", Vector3.ZERO, stamm)
	krone = modell("WitzKrone", Vector3.ZERO, stamm)
	for s in [-1.0, 1.0]:
		augen.append(modell("WitzAuge", Vector3(0.46 * s, 3.05, -1.1), stamm, 1.15))
		lider.append(modell("WitzLid", Vector3(0.46 * s, 3.05, -1.06), stamm, 1.02))
		brauen.append(modell("WitzBraue", Vector3(0.48 * s, 3.62, -1.22), stamm))
		if s > 0.0:
			brauen[1].scale.x = -1.0
		var a := modell("WitzArm", Vector3(1.32 * s, 2.0, -0.25), stamm)
		a.rotation.y = -0.5 * s
		arme.append(a)
	auf = modell("WitzMundAuf", Vector3(0, 1.62, -1.38), stamm)
	zu = modell("WitzMundZu", Vector3(0, 1.72, -1.36), stamm)
	fliege = modell("WitzFliege", Vector3(0, 0.92, -1.4), stamm, 0.95)
	blase = fk.blase(node, 0.0)
	blase.position = Vector3(0, 4.55, -1.9)
	blase.font_size = 34
	blase.width = 620
	blase.visibility_range_end = 32.0
	fk.kollision(node, [[Vector3(2.5, 5.0, 2.3), Vector3(0, 2.5, 0)]])
	fk.verstecken(self)


static func reihenfolge(saat: int) -> Array:
	var l := range(WITZE.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = saat
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x = l[i]
		l[i] = l[j]
		l[j] = x
	return l


## Host: der nächste Witz [Nummer, ist es der zehnte?]
func naechster() -> Array:
	var d: Dictionary = main.prog.get_or_add("witz", {"n": 0, "s": randi() % 100000})
	var i := int(d.n) % WITZE.size()
	if i == 0 and int(d.n) > 0:
		d.s = randi() % 100000
	d.n = int(d.n) + 1
	return [reihenfolge(int(d.s))[i], int(d.n) % 10 == 0]


@rpc("any_peer", "call_local", "reliable")
func req_witz() -> void:
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec() / 1000.0
	if not multiplayer.is_server() or not offen() or jetzt < frei_ab or not spieler_nah(s, 8.0):
		return
	frei_ab = jetzt + DAUER
	var w := naechster()
	witz_fx.rpc(w[0], w[1])
	if not w[1]:
		return
	await get_tree().create_timer(FRAGE_S + 2.4).timeout
	if not main.in_game or main._player(s) == null:
		return
	if fk.heute_frei(s, "witz", GABEN_TAG):
		fk.heute_plus(s, "witz")
		var g: Array = GABEN[4 if randf() < 0.08 else randi() % 4]
		main._give(s, g[0], g[1])
		main._send_team(0, "%s hat zehn Witze ausgehalten. Vor Lachen fällt dem Baum etwas herunter: %d x %s." % [main._pname(s), g[1], main.ITEMS[g[0]].name])
	else:
		main._tell(s, "Heute hängt nichts mehr in der Krone. Die Witze sind trotzdem schlecht.")


@rpc("authority", "call_local", "reliable")
func witz_fx(i: int, z: bool) -> void:
	if headless or i < 0 or i >= WITZE.size():
		return
	witz = i
	zehnter = z
	t = 0.0
	pointe = false
	blase.text = WITZE[i][0]
	blase.visible = true
	main.play_sfx("st_hng", node.global_position + Vector3(0, 2, 0), -8.0, 1.25)


func _process(delta: float) -> void:
	if not ort_da() or headless or main.local_player == null:
		return
	var l: Vector3 = node.to_local(main.local_player.global_position)
	if l.length() > 55.0:
		return
	var u := Time.get_ticks_msec() * 0.001
	var lacht := 0.0
	var redet := false
	if t >= 0.0:
		t += delta
		redet = t < FRAGE_S * 0.62 or pointe and t < FRAGE_S + 1.3
		if t > FRAGE_S and not pointe:
			pointe = true
			blase.text = WITZE[witz][1]
			main.play_sfx("holzblock", node.global_position + Vector3(0, 2, 0), -4.0, 0.8)
		if t > FRAGE_S + 1.3:
			lacht = clampf((t - FRAGE_S - 1.3) * 3.0, 0.0, 1.0) * clampf((DAUER - t) * 2.0, 0.0, 1.0)
			if t - delta <= FRAGE_S + 1.3:
				main.play_sfx("st_kicher", node.global_position + Vector3(0, 2, 0), 1.0, 0.8 if zehnter else 1.0)
				main.chips(krone.global_position + Vector3(0, 6.0, 0), Color(0.4, 0.68, 0.28), 26)
				if zehnter:
					_faellt()
			if t - delta <= FRAGE_S + 2.9 and t > FRAGE_S + 2.9:
				blase.text = ZEHN if zehnter else NACH[witz % NACH.size()]
		if t > DAUER:
			t = -1.0
			blase.visible = false
	stamm.rotation.z = sin(u * 13.0) * 0.022 * lacht
	stamm.scale = Vector3(1.0 + 0.03 * lacht * sin(u * 13.0), 1.0 - 0.03 * lacht * sin(u * 13.0), 1.0 + 0.03 * lacht * sin(u * 13.0))
	krone.rotation = Vector3(sin(u * 0.7) * 0.01, 0, sin(u * 0.9) * 0.012 + sin(u * 11.0) * 0.05 * lacht)
	fliege.rotation.z = sin(u * 13.0) * 0.25 * lacht
	auf.visible = lacht > 0.1 or redet and fmod(t, 0.3) > 0.14
	zu.visible = not auf.visible
	auf.scale = Vector3.ONE * (1.0 + 0.16 * lacht * sin(u * 13.0)) if lacht > 0.1 else Vector3(0.7, 0.6, 1.0)
	var blinzelt := fmod(u, 4.7) < 0.14
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var a: Vector3 = l + Vector3(0, 1.5, 0) - augen[i].position
		if a.z < 0.0:
			augen[i].rotation.y = lerp_angle(augen[i].rotation.y, clampf(atan2(-a.x, -a.z), -0.7, 0.7), minf(1.0, delta * 5.0))
			augen[i].rotation.x = clampf(atan2(a.y, Vector2(a.x, a.z).length()), -0.5, 0.3)
		lider[i].visible = blinzelt or lacht > 0.4
		brauen[i].position.y = 3.62 + (0.2 if t >= 0.0 and not pointe else 0.0) + 0.05 * sin(u * 1.4)
		brauen[i].rotation.z = s * (-0.22 if t >= 0.0 and not pointe else 0.08)
		arme[i].rotation.y = -s * lerpf(0.5, -0.75, lacht)
		arme[i].rotation.x = sin(u * 1.1 + i) * 0.06 + lacht * 0.1 * sin(u * 13.0)
	if fmod(u, 60.0) < delta and t < 0.0 and l.length() < 12.0:
		sagt({"n": node, "blase": blase}, 4.5, "Na? Lust auf einen Witz? Er ist auch ganz schlecht!", 3.5)


## Der zehnte: etwas rutscht aus der Krone, prallt von der eigenen Nase ab und landet vor den Füßen
func _faellt() -> void:
	await get_tree().create_timer(0.8).timeout
	var n: MeshInstance3D = fk.teil(main, "fruechte", "Kokos", wo(Vector3(0, 6.0, -1.7)), 0.0, 1.1)
	var nase := wo(Vector3(0, 2.9, -1.9))
	bogen(n, n.global_position, nase, 0.0, 0.45, func():
		main.play_sfx("klopf", nase, 3.0, 0.8)
		main.play_sfx("st_hmpf", nase, 0.0)
		main.chips(nase, Color(0.6, 0.42, 0.25), 12)
		bogen(n, nase, wo(Vector3(0.3, 0.2, -3.6)), 1.2, 0.6, func():
			main.play_sfx("plumps", n.global_position, -4.0)
			main.confetti_at(n.global_position + Vector3(0, 0.6, 0))
			wegwerfen(n, 3.0)))


func target(_p: Vector3) -> Array:
	return ["witz"] if node and node.visible and fk.schaut(wo(Vector3(0, 2.0, -1.0)), 5.5, 0.72) else []


func prompt(_t: Array) -> String:
	if t >= 0.0:
		return ""
	return "[E] Einen Witz hören" if int(main.prog.get("witz", {}).get("n", 0)) == 0 else "[E] Noch einen!"


func use(_t: Array) -> void:
	if t < 0.0:
		req_witz.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	if WITZE.size() < 25:
		f.append("witzbaum zu wenige Witze")
	var alt = main.prog.get("witz")
	main.prog["witz"] = {"n": 0, "s": 7}
	var da := {}
	var zehn := 0
	for i in WITZE.size():
		var w := naechster()
		da[w[0]] = true
		zehn += int(w[1])
	if da.size() != WITZE.size() or zehn != WITZE.size() / 10:
		f.append("witzbaum Reihe %d von %d, Zehner %d" % [da.size(), WITZE.size(), zehn])
	if alt == null:
		main.prog.erase("witz")
	else:
		main.prog["witz"] = alt
	for g in GABEN:
		if not main.ITEMS.has(g[0]) and g[0] != "splitter":
			f.append("witzbaum Gabe " + g[0])
	for m in fk.module:  # alle wilden Orte finden einen Platz, der auf keinem Weg liegt
		if m.get("wild"):
			var o: Dictionary = m.suche(m.wild, m.radius)
			if o.is_empty():
				f.append("%s findet keinen Platz" % m.name)
			else:
				print("EINFALL Platz ", m.name, " ", o.p, " Bäume ", o.baeume)
	return f


func posen() -> void:
	main.shot_posen.append(["witz", func():
		main.day_time = 0.45
		main._pose(wo(Vector3(1.4, 0, -7.2)), wo(Vector3(0, 2.9, 0)), 0.02)
		await get_tree().create_timer(1.0).timeout
		witz_fx(0, false)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["witz_lacht", func():
		witz_fx(1, true)
		await get_tree().create_timer(5.35).timeout])
