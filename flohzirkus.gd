extends "res://leute215.gd"
## Der Flohzirkus: Direktor Zick trägt eine winzige Manege vor dem Bauch durchs Camp. Von den Flöhen sieht man nichts, man sieht nur,
## was sie tun: Das Trapez schwingt, die Wippe kippt, die Kanone pafft. Trotzdem klatschen alle begeistert.
## [E] beim Halt = Vorstellung (AKT_S Sekunden, für alle gleich). [E] währenddessen = mitklatschen. Jeden Camp-Tag eine andere Nummer.
## Wer alle Nummern gesehen hat, bekommt Floh Theo in den Schuh: Damit springt er eine Weile höher, bei jeder weiteren Vorstellung wieder.
## Host: prog.flohzirkus = {Name: [Nummern, die er gesehen hat]}

const AB_ZONE := 2
const VON := 0.3
const BIS := 0.8
const TEMPO := 1.1
const HALT := 75.0
const AKT_S := 30.0
const REICH := 9.0
const RUNDE := [
	[Vector3(-1.7, 0, 9.6), HALT], [Vector3(-1.7, 0, 21.5), HALT], [Vector3(-1.2, 0, 44.0), HALT], [Vector3(-0.9, 0, 30.4), 0.0], [Vector3(-15.0, 0, 29.6), 0.0],
	[Vector3(-0.9, 0, 30.4), 0.0], [Vector3(-1.7, 0, 9.6), 0.0]]
## Nummer: [Ansage, was dabei passiert (drei Sätze), Ding, Klang]
const AKTE := [
	["Meine Damen und Herren: Floh Hugo am fliegenden Trapez!", ["Er schwingt! Er schwingt!", "Und jetzt ohne Hände!", "Er hat allerdings auch keine Hände."], "trapez", "wusch"],
	["Jetzt wird es laut: Floh Fanny, die lebende Kanonenkugel!", ["Bitte die Ohren zuhalten. Und die Nase.", "Drei. Zwei. Eins.", "Seht ihr sie? Da oben! Nein, weiter links!"], "kanone", "bumm"],
	["Die Brüder Zack und Zuck auf der Wippe des Schreckens!", ["Zack springt!", "Zuck springt!", "Und nun beide! Ach nein, das war der Wind."], "wippe", "boing"],
	["Floh Berta balanciert auf einem Ball, der achtzigmal so groß ist wie sie!", ["Sie läuft vorwärts!", "Sie läuft rückwärts!", "Sie telefoniert dabei!"], "ball", "ratter"],
	["Der stärkste Floh der Welt: Eisen-Egon hebt ein Staubkorn!", ["Er spuckt in die Hände.", "Ganz still jetzt ...", "Er hat es oben! Mit einer Hand!"], "trapez", "ausruf"],
	["Floh Madame Zuzu sagt die Zukunft voraus!", ["Sie sieht einen Baum. Er fällt um.", "Sie sieht einen Hund. Sie packt schon die Koffer.", "Sie sieht euch. Ihr seht sie nicht. Gemein, oder?"], "ball", "funkeln"],
	["Alle neunundneunzig Flöhe bilden eine Pyramide!", ["Bitte niemand niesen!", "Achtundneunzig stehen. Einer holt noch Limo.", "Hatschi! Oh nein. Oh nein, oh nein."], "wippe", "schelle"],
	["Zum ersten Mal überhaupt: Floh Kuno verschwindet spurlos!", ["Simsalabim!", "Er ist weg! Ihr seht es ja selbst!", "Kuno? Du kannst wieder kommen. Kuno?"], "kanone", "pop"],
]
const SCHLUSS := ["Danke! Danke! Die Flöhe verbeugen sich. Sehr tief.", "Was für ein Publikum! Hugo weint vor Glück. Ihr seht es leider nicht.", "Bitte nicht auf die Künstler treten!"]
const JUBEL := ["Bravo! Ich habe nichts gesehen! Zugabe!", "Das war das Beste, was ich je nicht gesehen habe!", "Der Kleine da links war toll! Oder war das ein Krümel?", "Ich habe einen gesehen! Ach nein, das war eine Wimper."]
const UNTERWEGS := ["Beim nächsten Halt geht es los. Die Flöhe ziehen sich noch um.", "Nicht so nah! Hugo hat Lampenfieber.", "Haustiere? Nein. Das sind Künstler!", "Neunundneunzig Mäuler muss ich füttern. Zum Glück sehr kleine."]

var weg: Array = []
var runde_s := 1.0
var zeig := {}              # {seit: ms, akt, laut: Klatscher}
var stand := {}             # Lage beim Start, damit er bis zum Schluss stehen bleibt
var satz_nr := 0
var gesehen_tag := -1       # nur bei mir: an welchem Tag ich zuletzt zugeschaut habe
var war_halt := -1
var klatsch_ms := {}
var bild_s := -1.0           # nur für Bilder: hier steht die Uhr still


func bauen() -> void:
	for r in RUNDE:
		weg.append([LP.MITTE + r[0], r[1]])
	runde_s = weg_lang(weg) / TEMPO + halte_s(weg)


func offen() -> bool:
	return int(main.unlocked_zone) >= AB_ZONE


func da() -> bool:
	return offen() and main.day_time > VON and main.day_time < BIS


func lage() -> Dictionary:
	return stand if not zeig.is_empty() else auf_weg(weg, TEMPO, fposmod((main.day_time - VON) * TAG_S, runde_s))


func akt_heute() -> int:
	return posmod(tag(), AKTE.size())


func _bauen() -> void:
	person("Flohzirkus", {"hut": 0, "ja": 5, "ja_a": 1, "hl": 2, "bs": 3, "ha": 2, "kb": 78, "kg": 40}, 1, 3.15)
	var l := Node3D.new()
	l.position = Vector3(0, 0.9, -0.66)
	l.rotation.x = -0.26   # vorn etwas tiefer, damit man in die Manege schaut
	w.k.add_child(l)
	w["laden"] = l
	ding("FlohLaden", l)
	w["trapez"] = ding("FlohTrapez", l, Vector3(-0.2, 0.44, 0), 0.0, 1.7)
	w["wippe"] = ding("FlohWippe", l, Vector3(0.02, 0.07, -0.12), 0.0, 1.6)
	w["kanone"] = ding("FlohKanone", l, Vector3(0.27, 0.05, 0.02), 0.6, 1.5)
	w["ball"] = ding("FlohBall", l, Vector3(-0.02, 0.12, 0.12), 0.0, 1.7)
	w.arm_l.rotation = Vector3(0.95, 0, 0.12)
	for t in l.get_children():
		leiser(t)


func _process(delta: float) -> void:
	if not bereit():
		return
	if not zeig.is_empty() and (Time.get_ticks_msec() - int(zeig.seit)) * 0.001 > AKT_S:
		if host():
			_belohnen()
		zeig = {}
	if headless:
		return
	if not da() and zeig.is_empty():
		if not w.is_empty():
			w.n.visible = false
		return
	var l := lage()
	if not in_sicht(l.p, 55.0):
		return
	if w.is_empty():
		_bauen()
	var dir: Vector3 = l.d
	if l.halt >= 0:
		dir = main._flat(main.local_player.global_position) - l.p if fk.nah(w.n, 9.0) else Vector3(-1, 0, 0.2)
	stelle(l.p, dir, delta)
	beine(0.6 if l.halt < 0 else 0.0)
	var t := Time.get_ticks_msec() * 0.001
	w.arm_r.rotation.x = 0.95
	w.arm_r.rotation.z = -0.12
	w.kopf.rotation.x = 0.14 + sin(t * 0.8) * 0.06
	if zeig.is_empty():
		w.trapez.rotation.z = sin(t * 2.0) * 0.1
		if int(l.halt) != war_halt:
			war_halt = l.halt
			if war_halt >= 0:
				sag([tr("Hereinspaziert! Der kleinste Zirkus der Welt!"), tr("Wer nichts sieht, sitzt genau richtig!")])
				main.play_sfx("trillerpfeife", w.n.position, -12.0, 1.4)
	else:
		_vorstellung(bild_s if bild_s >= 0.0 else (Time.get_ticks_msec() - int(zeig.seit)) * 0.001, t)
	rede_tick(delta)


func _vorstellung(s: float, t: float) -> void:
	var a: Array = AKTE[int(zeig.akt)]
	var laeuft := s > 5.0 and s < 20.5
	var k := clampf((s - 5.0) / 3.0, 0.0, 1.0) if laeuft else 0.0
	w.trapez.rotation.z = sin(t * 4.6) * 1.15 * k if a[2] == "trapez" else sin(t * 2.0) * 0.1
	w.wippe.rotation.z = signf(sin(t * 5.0)) * 0.42 * k if a[2] == "wippe" else 0.0
	w.kanone.rotation.x = -0.5 * k if a[2] == "kanone" else 0.0
	var b: MeshInstance3D = w.ball
	b.position = Vector3(cos(t * 2.2) * 0.13, 0.12, sin(t * 2.2) * 0.13) if a[2] == "ball" and laeuft else Vector3(-0.02, 0.12, 0.12)
	b.rotation.z = t * 7.0 * k
	w.arm_r.rotation.x = 2.5 + sin(t * 6.0) * 0.12 if laeuft else 0.95     # zeigt nach oben
	w.k.rotation.x = -0.32 * sin(clampf((s - 21.0) / 2.6, 0.0, 1.0) * PI)      # Verbeugung
	var nr := 0 if s < 5.0 else (1 + int((s - 5.0) / 5.2) if s < 20.5 else (4 if s < 25.5 else 5))
	if nr == satz_nr:
		return
	satz_nr = nr
	var hier: Vector3 = w.laden.global_position + Vector3(0, 0.3, 0)
	match nr:
		1, 2, 3:
			sag(tr(a[1][nr - 1]), 5.0)
			main.play_sfx(a[3], hier, -8.0, 1.5)
			if a[2] == "kanone" and nr == 3:
				main.chips(hier, Color(0.92, 0.92, 0.92), 14)
			elif nr == 3:
				main.chips(hier, Color(1.0, 0.85, 0.35), 8)
		4:
			fk.campstreit.feiern(JUBEL[posmod(int(zeig.akt) + tag(), JUBEL.size())])
			main.confetti_at(w.n.position + Vector3(0, 2.6, 0))
			sag(tr(SCHLUSS[posmod(tag(), SCHLUSS.size())]), 4.6)
		5:
			main.play_sfx("applaus", w.n.position, -6.0, 1.05)
			var n := int(zeig.laut)
			sag(tr("Ich zähle %d klatschende Hände und 594 klatschende Flohbeine!") % (n * 2) if n > 0 else tr("Alle neunundneunzig sind zurück. Glaube ich."), 4.5)


# ---------------------------------------------------------------- Ansehen

func target(_pos: Vector3) -> Array:
	if w.is_empty() or not w.n.visible:
		return []
	if not zeig.is_empty():
		return ["klatsch"] if fk.nah(w.n, REICH) and fk.schaut(w.n.global_position + Vector3(0, 1.4, 0), REICH, 0.8) else []
	if redet() and war_halt < 0 or not fk.nah(w.n, 4.2) or not fk.schaut(w.n.global_position + Vector3(0, 1.3, 0), 4.0, 0.85):
		return []
	return ["los"] if _zeit_genug(lage()) else ["frag"]


func _zeit_genug(l: Dictionary) -> bool:
	return l.halt >= 0 and float(l.u) < HALT - AKT_S - 2.0


func prompt(t: Array) -> String:
	return {"klatsch": "[E] Begeistert klatschen", "los": "[E] Flohzirkus anschauen", "frag": "[E] Nach den Flöhen fragen"}[t[0]]


func use(t: Array) -> void:
	match t[0]:
		"los": req_los.rpc_id(1)
		"klatsch": req_klatsch.rpc_id(1)
		_: sag(tr(UNTERWEGS.pick_random()))


@rpc("any_peer", "call_local", "reliable")
func req_los() -> void:
	if not host() or not zeig.is_empty() or not da():
		return
	var l := lage()
	var p: Node3D = main._player(main._sender())
	if p == null or not _zeit_genug(l) or main._flat(p.global_position).distance_to(l.p) > 7.0:
		return
	los_fx.rpc(akt_heute(), l.p, l.halt)


@rpc("authority", "call_local", "reliable")
func los_fx(akt: int, wo: Vector3, halt: int) -> void:
	zeig = {"seit": Time.get_ticks_msec(), "akt": clampi(akt, 0, AKTE.size() - 1), "laut": 0}
	stand = {"p": wo, "d": Vector3.ZERO, "halt": halt, "u": 0.0}
	satz_nr = 0
	if not headless and not w.is_empty():
		sag(tr(AKTE[zeig.akt][0]), 5.0)
		main.play_sfx("fanfare", w.n.position, -10.0, 1.5)


@rpc("any_peer", "call_local", "reliable")
func req_klatsch() -> void:
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if not host() or zeig.is_empty() or p == null or p.global_position.distance_to(stand.p) > REICH + 2.0 or Time.get_ticks_msec() - int(klatsch_ms.get(id, -9999)) < 700:
		return
	klatsch_ms[id] = Time.get_ticks_msec()
	klatsch_fx.rpc()
	main.emote_fx.rpc(id, 9)


@rpc("authority", "call_local", "reliable")
func klatsch_fx() -> void:
	if zeig.is_empty():
		return
	zeig.laut = int(zeig.laut) + 1
	if not headless:
		main.play_sfx("applaus", stand.p, -14.0, 1.2)


## Host: wer noch dabeisteht, hat die Nummer gesehen
func _belohnen() -> void:
	var d := daten("flohzirkus")
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(stand.p) > REICH + 2.0:
			continue
		var wer: String = main._pname(p.peer_id)
		var l: Array = d.get_or_add(wer, [])
		var neu: bool = not int(zeig.akt) in l
		if neu:
			l.append(int(zeig.akt))
		if l.size() < AKTE.size():
			if neu:
				main._tell(p.peer_id, tr("Flohzirkus: %d von %d Nummern nicht gesehen. Morgen gibt es eine neue!") % [l.size(), AKTE.size()])
		else:
			if neu:
				main._send_team(0, tr("Floh Theo ist aus dem Zirkus ausgebüxt und bei %s in den Schuh gezogen!") % wer)
			else:
				main._tell(p.peer_id, tr("Floh Theo kitzelt dich im Schuh. Du springst eine Weile höher!"))
			fk.buff(p.peer_id, "hopser", 300.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := weg_pruefen(weg)
	if auf_weg(weg, TEMPO, 3.0).halt != 0 or (auf_weg(weg, TEMPO, runde_s - 0.01).p as Vector3).distance_to(weg[0][0]) > 0.2:
		f.append("flohzirkus runde")
	for a in AKTE:
		if (a[1] as Array).size() != 3 or not a[2] in ["trapez", "wippe", "kanone", "ball"]:
			f.append("flohzirkus nummer %s" % [a[0]])
	var vor: Dictionary = main.prog.get("flohzirkus", {}).duplicate(true)
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	los_fx(0, main._flat(wo), 0)
	req_klatsch()
	if int(zeig.laut) != 1:
		f.append("flohzirkus klatschen zählt nicht")
	main.prog["flohzirkus"] = {main._pname(1): range(1, AKTE.size())}
	_belohnen()
	if (main.prog.flohzirkus[main._pname(1)] as Array).size() != AKTE.size() or not main._srv_buff(1, "hopser"):
		f.append("flohzirkus theo fehlt")
	zeig = {}
	main.buffs[1].erase("hopser")
	main.prog["flohzirkus"] = vor
	return f


func posen() -> void:
	for i in [[0, 9.0, "ansage"], [2, 9.0, "nummer"], [1, 22.0, "jubel"]]:
		main.shot_posen.append(["flohzirkus_" + i[2], func():
			main.unlocked_zone = maxi(int(main.unlocked_zone), AB_ZONE)
			main.day_time = VON + 5.0 / TAG_S
			main._pose(weg[0][0] + Vector3(-2.2, 0.0, 1.7), weg[0][0] + Vector3(0, 1.2, 0), -0.08)
			await get_tree().create_timer(1.0).timeout
			los_fx(i[0], weg[0][0], 0)
			bild_s = i[1]
			await get_tree().create_timer(1.6).timeout])
