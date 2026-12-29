extends "res://freunde217.gd"
## Runde 217: der Abreißkalender neben dem Schlafbaum. Oben sitzt Affe Zettel. Wer im Fenster einen verrückten Tag aussucht, sieht ihn das Blatt abreißen,
## knüllen und über die Schulter werfen. Gilt für alle, der Host prüft. Von selbst kommen die verrückten Tage weiter so selten wie vorher:
## "vor" (letzter gewürfelter Tag) bleibt unberührt. Daten: prog.sondertag {art, wahl: 1 = ausgesucht, morgen: Art für den nächsten Camp-Tag}

const PLATZ := AABB(Vector3(-1.3, 0.1, -0.8), Vector3(2.6, 3.2, 1.5))
const RINGE := []
const TAGE := {
	"kopf": ["Riesenkopf-Tag", "ks_kopf", "Alle haben viel zu große Köpfe. Türen werden schwierig."],
	"stumm": ["Stummfilm-Tag", "ht_foto", "Alles ist schwarz-weiß, und ein Klavier spielt dazu."],
	"musical": ["Musical-Tag", "mu_akkordeon", "Alle singen, statt zu reden. Auch die, die es nicht können."],
	"redet": ["Alles-redet-Tag", "f_sprechen", "Kisten, Türen und Bäume reden. Deine Axt auch, und sie ist nicht zufrieden."],
	"luege": ["Erzähler-Tag", "f_buch", "Eine Schrift erzählt alles, was du tust. Und sie lügt."],
	"gross": ["Verkehrter Tag", "rh_huhn", "Das Huhn ist riesig, und der Riesenbaum passt in deine Hand."],
	"mond": ["Mondtag", "sm_mond", "Du springst dreimal so hoch, und die Stämme schweben."],
	"rueck": ["Rückwärtstag", "kn_zurueck", "Alle laufen rückwärts und sagen zur Begrüßung Tschüss."],
	"kerbe": ["Kerbentag", "item_keil", "Triff die weiche Stelle unten und dann oben, dann fliegt ein Keil heraus."],
}
const REDE := ["Dienstag? Den mochte ich noch nie.", "Weg damit! Der Tag war sowieso schon gebraucht.", "Ich reiße nur ab. Aufheben muss ein anderer.", "Und zack! Schon ist ein anderer Tag."]
const DANEBEN := ["Daneben. Wie immer.", "Wer stellt auch keinen Korb hin?", "Getroffen! Den Boden."]
const LANGWEILE := ["Morgen ist auch noch ein Tag. Ich habe nachgesehen.", "Ich habe mal den ganzen Februar gegessen. War kurz.", "Willst du einen anderen Tag? Ich habe noch welche da."]

var affe := {}
var blatt_nr: Label3D
var blatt_tag: Label3D
var stand_ := ""
var reisst := 0.0
var rede_s := 8.0
var muell: Array = []


func _init() -> void:
	titel = "Abreißkalender"


func offen() -> bool:
	return alle or fk.sondertag.offen()


func bauen() -> void:
	node = Node3D.new()
	node.name = "AbreissKalender"
	main.add_child(node)
	ding("KalBrett", node)
	fk.kollision(node, [[Vector3(2.2, 2.1, 0.5), Vector3(0, 1.05, 0)]])
	fk.schild(node, "HEUTE IST", Vector3(0, 1.7, -0.175), 17, Color(1, 0.96, 0.86))
	blatt_nr = fk.schild(node, "", Vector3(0, 1.36, -0.15), 90, Color(0.75, 0.16, 0.12))
	blatt_tag = fk.schild(node, "", Vector3(0, 0.95, -0.15), 32, Color(0.24, 0.14, 0.07))
	blatt_tag.width = 210.0
	blatt_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	affe = FIG.bauen(main, node, "affe", Vector3(0.55, 2.14, 0.0), 0.0, 0, "")
	affe.n.scale = Vector3.ONE * 0.62
	affe.n.set_meta("darf_rein", true)
	fk.verstecken(self)


func _process(delta: float) -> void:
	if not laeuft() or not ort_da():
		return
	var s := "%d|%s" % [tag(), fk.sondertag.an]
	if s != stand_:
		stand_ = s
		blatt_nr.text = str(tag())
		blatt_tag.text = tr(TAGE[fk.sondertag.an][0] if TAGE.has(fk.sondertag.an) else "Ganz normaler Tag")
	if not hier(30.0):
		return
	uhr += delta
	reisst = maxf(0.0, reisst - delta)
	var zieht := reisst > 1.5
	affe.k.position.y = 0.03 * absf(sin(uhr * 2.0)) + (0.12 * absf(sin(uhr * 14.0)) if reisst > 0.0 else 0.0)
	affe.k.rotation.x = lerpf(affe.k.rotation.x, -0.7 if zieht else 0.0, minf(1.0, delta * 8.0))
	affe.arm_r.rotation.x = lerpf(affe.arm_r.rotation.x, 0.4 if zieht else (2.9 if reisst > 0.7 else 0.3 + 0.2 * sin(uhr * 1.7)), minf(1.0, delta * 12.0))
	affe.arm_l.rotation.x = lerpf(affe.arm_l.rotation.x, 0.6 if zieht else 0.2, minf(1.0, delta * 9.0))
	affe.kopf.rotation.y = 0.35 * sin(uhr * 0.8)
	rede_s -= delta
	if rede_s < 0.0:
		rede_s = randf_range(16.0, 30.0)
		if fk.nah(node, 9.0) and reisst <= 0.0 and main.overlay_kind == "":
			sagt(affe, 1.9, tr(LANGWEILE.pick_random()), 4.0)


func target(p: Vector3) -> Array:
	if not node.visible or main._flat(p).distance_to(main._flat(node.global_position)) > 4.0 or not fk.schaut(wo(Vector3(0, 1.4, 0)), 4.0, 0.72):
		return []
	return ["auf"]


func prompt(_t: Array) -> String:
	return "[E] Einen verrückten Tag aussuchen"


func use(_t: Array) -> void:
	fk.oeffnen(self)


func fill() -> void:
	var st: Dictionary = fk.sondertag.st()
	var heute: String = fk.sondertag.an
	var morgen := str(st.get("morgen", ""))
	kopf_("Abreißkalender", "Der Tag gilt für alle im Camp. Affe Zettel reißt das Blatt für euch ab.")
	var body: Node = main.overlay_body
	if not main.cfg.tage:
		main.guistil.hinweis(body, "Verrückte Tage sind bei dir abgeschaltet. Einschalten: Einstellungen, dann Komfort.")
		return
	var satz := tr("Heute: %s") % tr(TAGE[heute][0] if TAGE.has(heute) else "Ganz normaler Tag")
	if TAGE.has(morgen):
		satz += "\n" + tr("Morgen: %s") % tr(TAGE[morgen][0])
	var kn := []
	if heute != "":
		kn.append(["Heute wieder normal", true, func(): waehlen("heute", "")])
	if morgen != "":
		kn.append(["Morgen abbestellen", true, func(): waehlen("morgen", "")])
	main.guistil.kachel(body, "u_zeit", Color(0.85, 0.3, 0.2), "Was gilt gerade?", satz, kn, "card_max")
	for a in TAGE:
		main.guistil.kachel(body, TAGE[a][1], Color(0.95, 0.75, 0.3), TAGE[a][0], TAGE[a][2], [["Heute", heute != a, func(): waehlen("heute", a)], ["Morgen", morgen != a, func(): waehlen("morgen", a)]])


func kopf_(text: String, satz: String) -> void:
	main.overlay_title.text = text
	main.overlay_help.text = satz


func waehlen(wann: String, art: String) -> void:
	main.open_overlay("")
	req_tag.rpc_id(1, wann, art)


## Host
@rpc("any_peer", "call_local", "reliable")
func req_tag(wann: String, art: String) -> void:
	var s: int = main._sender()
	if not wann in ["heute", "morgen"] or not (art == "" or TAGE.has(art)) or not offen() or not node.visible or not darf(s, node.global_position, 7.0, 1200):
		return
	if not main.cfg.tage:
		main._tell(s, "Der Gastgeber hat die verrückten Tage abgeschaltet.")
		return
	fk.sondertag.setzen(wann, art)
	main.sync_prog.rpc(main.prog)
	reiss_fx.rpc(randi() % REDE.size(), randi() % DANEBEN.size())
	if art == "":
		main._send_team(0, "%s hat den verrückten Tag abgesagt. Alles ist wieder normal. Also fast." % main._pname(s) if wann == "heute" else "%s hat morgen abbestellt. Was kommt, das kommt." % main._pname(s))
	elif wann == "heute":
		main._send_team(0, "%s hat am Kalender gedreht!" % main._pname(s))
		main._send_team(0, fk.sondertag.ANSAGE[art])
	else:
		main._send_team(0, "%s hat für morgen etwas bestellt: %s!" % [main._pname(s), TAGE[art][0]])


## Alle: der Affe reißt das Blatt ab, knüllt es und wirft es über die Schulter
@rpc("authority", "call_local", "reliable")
func reiss_fx(r: int, d: int) -> void:
	if headless or not node.visible or ich_ab(node.global_position) > 45.0:
		return
	reisst = 2.6
	var bl := ding("KalBlatt", node, Vector3(0, 1.68, -0.17))
	ton("papier", wo(Vector3(0, 1.5, 0)), 0.0, 0.9)
	var tw := bl.create_tween()
	tw.tween_property(bl, "rotation:x", 0.5, 0.35)
	tw.tween_callback(func(): ton("ritsch", wo(Vector3(0, 1.5, 0)), 2.0))
	tw.tween_property(bl, "rotation:x", 2.2, 0.3).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(bl, "position", Vector3(0.4, 2.7, -0.25), 0.4)
	tw.tween_property(bl, "scale", Vector3.ONE * 0.1, 0.3)
	tw.tween_callback(func():
		bl.queue_free()
		_wurf())
	sagt(affe, 1.9, tr(REDE[r % REDE.size()]), 2.4)
	in_sek(3.0, func(): sagt(affe, 1.9, tr(DANEBEN[d % DANEBEN.size()]), 2.4))


func _wurf() -> void:
	var k := ding("KalKnuell", node)
	var ziel := Vector3(randf_range(-1.6, 1.6), 0.12, randf_range(1.2, 2.2))
	ton("papier", wo(Vector3(0, 2.6, 0)), 0.0, 1.4)
	bogen(k, wo(Vector3(0.4, 2.8, 0)), wo(ziel), 1.3, 0.8, func(): ton("pluck", wo(ziel), -4.0, 1.5))
	muell.append(k)
	if muell.size() > 6:
		var alt: Node3D = muell.pop_front()
		fort(alt)


func selbsttest() -> Array:
	var f := []
	var so: Node = fk.sondertag
	var alt = main.prog.get("sondertag")
	var war := [so.an, main.cfg.tage, main.local_player.global_position, node.visible, main.unlocked_zone, main.prog.klima.duplicate(), so.acc]
	main.cfg.tage = true
	main.unlocked_zone = 25
	main.prog.klima["tage"] = 40
	node.visible = true
	main.local_player.global_position = node.global_position + Vector3(0, 0, 1)
	main.prog["sondertag"] = {"tag": 40, "art": "", "vor": 38, "n": 7, "wer": {"A": 7}}
	req_tag("heute", "kopf")
	so.acc = 0.0
	so._process(0.01)
	var st: Dictionary = so.st()
	if so.an != "kopf" or int(st.get("vor", 0)) != 38 or int(st.get("n", 0)) != 7 or not blatt_tag:
		f.append("tagwahl heute %s %s" % [so.an, st])
	ms.clear()
	req_tag("heute", "quatsch")
	req_tag("morgen", "mond")
	if so.st().art != "kopf" or str(so.st().get("morgen", "")) != "mond":
		f.append("tagwahl morgen %s" % [so.st()])
	main.prog.klima["tage"] = 41
	so._host()
	if so.st().art != "mond" or int(so.st().vor) != 38 or so.st().has("morgen"):
		f.append("tagwahl bestellter Tag kommt nicht %s" % [so.st()])
	ms.clear()
	req_tag("heute", "")
	if so.st().art != "":
		f.append("tagwahl lässt sich nicht abschalten")
	ms.clear()
	main.local_player.global_position = node.global_position + Vector3(0, 0, 30)
	req_tag("heute", "stumm")
	if so.st().art != "":
		f.append("tagwahl geht von weit weg")
	main.prog["sondertag"] = alt
	if alt == null:
		main.prog.erase("sondertag")
	main.cfg.tage = war[1]
	main.local_player.global_position = war[2]
	node.visible = war[3]
	main.unlocked_zone = war[4]
	main.prog.klima = war[5]
	so.acc = 0.0
	so._process(0.01)
	so.an = war[0]
	return f


func posen() -> void:
	main.shot_posen.append(["tagwahl_kalender", func():
		main.day_time = 0.45
		main.prog["sondertag"] = {"tag": tag(), "art": "kopf", "vor": 0}
		fk.sondertag.acc = 0.0
		await get_tree().create_timer(3.5).timeout
		main._pose(wo(Vector3(-0.6, 0.1, -3.4)), wo(Vector3(0.1, 1.7, 0)), 0.02)
		reiss_fx(1, 0)
		await get_tree().create_timer(0.75).timeout])
	main.shot_posen.append(["tagwahl_fenster", func():
		main._pose(wo(Vector3(-0.6, 0.1, -3.4)), wo(Vector3(0.1, 1.7, 0)), 0.02)
		await fk.zeig_fenster(self)])
