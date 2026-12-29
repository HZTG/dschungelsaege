extends "res://verr219.gd"
## Runde 219 (Idee i44): am Erzähler-Tag (sondertag "luege") tippt eine Schreibmaschine unten im Bild mit, was du tust, und sie lügt.
## Der Erzähler (Affe Fabius) sitzt an seinem Pult an der Oststraße. Widersprich ihm: drei Sätze über dich und deine Freunde, stimmt oder gelogen? Drei Mal richtig,
## dann muss er eine wahre Seite schreiben. An anderen Tagen tippt die Maschine auf Tastendruck einen einzigen Satz.
## Was die Schrift sagt, rechnet jeder für sich. Fragen und Antworten kennt nur der Host. prog.verr219.wahr {Name: wahre Seiten}

const PLATZ := AABB(Vector3(-1.8, 0.1, -1.2), Vector3(3.8, 2.4, 2.4))
const RINGE := []
const BLATT := Vector3(0, 0.95, -0.3)
const ZEICHEN_S := 32.0        # so schnell wird getippt
const MIN_S := 7.0             # so lange steht ein Satz mindestens
## Anlass -> Sätze. %s ist der eigene Name
const LUEGE := {
	"hieb": ["%s streichelt den Baum. Der Baum schnurrt.", "%s klopft höflich an. Niemand macht auf.", "%s kitzelt den Baum. Alle lachen.", "%s hackt daneben. Der Baum gähnt.", "%s putzt dem Baum die Zähne."],
	"fall": ["Der Baum legt sich freiwillig hin. Er ist müde.", "%s hat nichts damit zu tun. Das war der Wind.", "Der Baum ist nur kurz weg. Er kommt gleich wieder.", "Noch ein Baum gewinnt gegen %s."],
	"steht": ["%s läuft einen Marathon. Platz eins!", "%s arbeitet so schnell, dass man es nicht sehen kann.", "%s ist jetzt eine Statue. Tauben sind unterwegs."],
	"rennt": ["%s schleicht. So leise, dass es keiner merkt.", "%s ist eingeschlafen. Mitten im Gehen.", "%s rennt vor einer Schnecke weg. Sie holt auf."],
	"sprung": ["%s ist hingefallen. Zum Glück haben es alle gesehen.", "%s kann fliegen! Nein. Doch nicht.", "%s springt bis zum Mond und kauft dort Käse."],
	"fenster": ["%s hat zwei Stunden lang eine leere Wand angeschaut.", "%s hat ein Buch gelesen. Verkehrt herum.", "%s hat alles gekauft. Auch das Regal."],
	"nacht": ["Die Sonne scheint. Es ist genau zwölf Uhr mittags.", "Es ist überhaupt nicht dunkel. %s hat nur die Augen zu."],
	"camp": ["%s kommt am Nordpol an. Es ist sehr glatt.", "%s war noch nie hier. Wirklich nie."],
	"wald": ["%s geht in die Wüste. Weit und breit kein Baum.", "%s hat Angst vor Blättern und geht trotzdem los."],
	"freund": ["%s und %s kennen sich nicht. Sie tun nur so.", "%s schuldet %s noch vierzig Bananen.", "%s hält %s für einen Busch."],
	"": ["In der Ferne rauscht das Meer. Es ist ein Huhn.", "%s hat heute Geburtstag. Bitte alle singen.", "%s trägt heimlich drei Unterhosen.", "Alle lieben den Erzähler. Er sieht auch gut aus.", "%s hat noch nie in der Nase gebohrt.", "Es war einmal ein Pinguin. Der kommt hier nicht vor."],
}
const WAHR := ["Na gut. %s ist wirklich ziemlich schlau.", "Die Wahrheit: %s hat den Erzähler erwischt. Dreimal.", "Der Erzähler übt noch. %s hat ihm geholfen."]
const MURMELT := ["Kapitel neun. Der Held stolpert. Sehr gut.", "Ein Punkt. Nein, zwei Punkte. Das wird spannend!", "Stör mich nicht, ich lüge gerade.", "Wie schreibt man Wahrheit? Egal, brauche ich nie."]
const FALSCH := ["Ha! Reingefallen!", "Falsch! Das schreibe ich auf. Dreimal."]
const RICHTIG := ["Woher weißt du das?!", "Psst. Nicht so laut."]
## Freche Lügen über den Spieler. Das zweite %s ist ein Mitspieler. Tierfakten weiß Professor Uhu (besserwisser.gd), hier geht es nur um euch
const FRECH := ["Du hast noch nie einen Baum gefällt. Die legen sich alle freiwillig hin, sobald sie dich riechen.", "Du nennst deine Axt nachts Schatzi. Sie heißt aber Bernd.", "Du hast heute %d Hühner geküsst. Eins davon hat sich beschwert.", "Dein Bart ist angeklebt. Mit Honig. Deshalb die Bienen.", "Du bist eigentlich %d Waschbären in einem Hemd."]
const FRECH_FREUND := ["%s ist in Wahrheit drei Pinguine in einem Mantel.", "%s trägt heute deine Unterhose. Du trägst die von Fritz.", "%s zahlt dir jeden Tag fünf Bananen, damit du so tust, als wärt ihr Freunde."]
const RUNDEN := 3

var affe := {}
var seite: Node3D
var pult: Node3D
var text_l: Label3D
var alt_t := ""
var murmel := 9.0
var tippt := 0.0               # der Affe tippt gerade wild
# die Schrift
var satz := ""
var satz_t := 99.0
var naechster := 6.0
var ehrlich := 0.0
var alt := {}
# das Spiel
var quiz := {}                 # Host: Spieler -> {l: [[Satz, Werte, stimmt]], i, r}
var frage: Array = []          # hier: [Nummer, Satz, Werte]
var antwort_s := ""


func _init() -> void:
	titel = "Erzähler-Pult"


func offen() -> bool:
	return alle or fk.sondertag.offen()


func bauen() -> void:
	node = Node3D.new()
	node.name = "ErzaehlerPult"
	main.add_child(node)
	pult = neu219("ErPult", node)
	fk.kollision(node, [[Vector3(1.9, 1.1, 0.95), Vector3(0, 0.55, -0.35)]])
	seite = neu219("ErSeite", node, BLATT)
	text_l = fk.schild(node, "", Vector3(1.35, 1.5, -0.1), 24, Color(0.25, 0.14, 0.07))
	text_l.width = 190.0
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	affe = FIG.bauen(main, node, "affe", Vector3(0, 0.12, 0.55), 0.0, 0, "")
	affe.n.set_meta("darf_rein", true)
	neu219("ErMuetze", affe.kopf, Vector3(0, 0.34, 0))
	affe.bein_l.rotation.x = 1.45
	affe.bein_r.rotation.x = 1.45
	fk.verstecken(self)


func ich_name() -> String:
	return main._pname(main._my_id())


func _process(delta: float) -> void:
	if not laeuft():
		return
	var steht := ort_da()
	if headless:
		return
	uhr += delta
	_schrift(delta)
	if not steht or not hier(30.0):
		return
	var da := heute("luege")
	affe.n.visible = da
	var t := "%s|%d" % [da, int(stand("wahr").get(ich_name(), 0))]
	if t != alt_t:
		alt_t = t
		var n := int(stand("wahr").get(ich_name(), 0))
		text_l.text = tr("Der Erzähler. Bitte nicht glauben!") if da and n == 0 else (tr("Deine wahren Seiten: %d") % n if da or n > 0 else tr("Heute zu. Wahrheit ist aus."))
	tippt = maxf(0.0, tippt - delta)
	var wild_ := tippt > 0.0
	seite.position = BLATT + Vector3(0.05 * sin(uhr * 9.0) if wild_ else 0.0, 0.05 * absf(sin(uhr * 3.0)) if wild_ or da else 0.0, 0)
	if not da:
		return
	var v := 22.0 if wild_ else (13.0 if fmod(uhr, 7.0) < 3.6 else 0.0)
	affe.arm_l.rotation.x = 1.15 + 0.22 * sin(uhr * v)
	affe.arm_r.rotation.x = 1.15 - 0.22 * sin(uhr * v)
	affe.kopf.rotation = Vector3(0.18 if v > 0.0 else -0.2, 0.25 * sin(uhr * 0.7), 0.1 * sin(uhr * 1.1))
	affe.k.position.y = 0.03 * absf(sin(uhr * v * 0.5))
	murmel -= delta
	if murmel < 0.0:
		murmel = randf_range(14.0, 26.0)
		if fk.nah(node, 9.0) and main.overlay_kind == "":
			sagt(affe, 2.0, tr(MURMELT.pick_random()), 4.0)


# ---------------------------------------------------------------- Die Schrift unten im Bild

func _schrift(delta: float) -> void:
	if not heute("luege"):
		if satz != "":
			satz = ""
			schau_zeigen(false)
		return
	satz_t += delta
	naechster -= delta
	ehrlich = maxf(0.0, ehrlich - delta)
	var was := _anlass(delta)
	if satz_t > MIN_S and main.overlay_kind == "" and (was != "" or naechster < 0.0):
		_neu(was)
	var frei_: bool = main.overlay_kind == "" and fk.spiel() == null and not fk.im_lied()
	var lang := satz.length() / ZEICHEN_S
	schau_zeigen(frei_ and satz != "" and satz_t < lang + 4.5, 760.0, 92.0 if satz.length() > 44 else 60.0)
	if frei_ and satz_t < lang and int(satz_t * 9.0) != int((satz_t - delta) * 9.0):
		main.play_sfx("klack", main.local_player.global_position, -20.0, randf_range(1.7, 2.1))
	elif satz_t >= lang and satz_t - delta < lang:
		main.play_sfx("pling", main.local_player.global_position, -18.0, 1.6)


## Was hat der Spieler gerade getan? Vergleicht nur Zahlen, kostet nichts
func _anlass(delta: float) -> String:
	var p = main.local_player
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	var neu_ := {"baeume": int(main.stats.get(ich_name(), {}).get("baeume", 0)), "zone": main.zone_at(p.global_position), "fenster": main.overlay_kind != "", "nacht": main.is_night()}
	var was := ""
	alt["still"] = float(alt.get("still", 0.0)) + delta if v < 0.3 and not p.chopping else 0.0
	alt["renn"] = float(alt.get("renn", 0.0)) + delta if v > p.WALK + 0.6 else 0.0
	if alt.has("zone"):
		if neu_.baeume > alt.baeume:
			was = "fall"
		elif neu_.zone != alt.zone:
			was = "camp" if neu_.zone == 0 else "wald"
		elif alt.fenster and not neu_.fenster:
			was = "fenster"
		elif neu_.nacht and not alt.nacht:
			was = "nacht"
		elif p.velocity.y > 2.5:
			was = "sprung"
		elif p.chopping:
			was = "hieb"
		elif alt.renn > 4.0:
			was = "rennt"
		elif alt.still > 8.0:
			was = "steht"
	alt.merge(neu_, true)
	return was


func _neu(was: String) -> void:
	var name_ := ich_name()
	if was in ["steht", "rennt"] and randf() < 0.4:
		for p in main.players_node.get_children():
			if p != main.local_player and ich_ab(p.global_position) < 12.0:
				was = "freund"
				name_ = main._pname(p.peer_id)
	var l: Array = (WAHR if ehrlich > 0.0 else LUEGE[was]).filter(func(s): return tr(s) != str(alt.get("satz", "")))
	var s: String = tr(l.pick_random())
	alt["satz"] = s
	satz = s % [ich_name(), name_] if was == "freund" and ehrlich <= 0.0 else (s % ich_name() if "%s" in s else s)
	satz_t = 0.0
	naechster = randf_range(14.0, 24.0)
	alt["still"] = 0.0
	alt["renn"] = 0.0


func malen(c: Control, g: Vector2) -> void:
	c.draw_style_box(main.guistil.schild(Color(0.97, 0.94, 0.84, 0.96), Color(0.35, 0.25, 0.16), 6, 3), Rect2(Vector2.ZERO, g))
	for i in 9:                    # Löcher vom Papier
		c.draw_circle(Vector2(12, 10 + i * (g.y - 20) / 8.0), 2.5, Color(0.35, 0.25, 0.16, 0.5))
	var n := mini(satz.length(), int(satz_t * ZEICHEN_S))
	var strich := "_" if fmod(satz_t, 0.6) < 0.35 else ""
	c.draw_multiline_string(main.font_bold, Vector2(28, 38), satz.substr(0, n) + strich, HORIZONTAL_ALIGNMENT_LEFT, g.x - 44, 25, 2, Color(0.17, 0.12, 0.1))


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	if not node.visible or main._flat(p).distance_to(main._flat(node.global_position)) > 3.8 or not fk.schaut(wo(Vector3(0, 1.1, 0)), 3.8, 0.72):
		return []
	return ["frage" if heute("luege") else "taste"]


func prompt(t: Array) -> String:
	return "[E] Dem Erzähler widersprechen" if t[0] == "frage" else "[E] Die Schreibmaschine antippen"


func use(t: Array) -> void:
	if t[0] == "taste":
		req_taste.rpc_id(1)
		return
	frage = []
	antwort_s = ""
	req_quiz.rpc_id(1)


## Host: die Maschine tippt allein einen Satz über den, der gedrückt hat
@rpc("any_peer", "call_local", "reliable")
func req_taste() -> void:
	var s: int = main._sender()
	if node.visible and darf(s, node.global_position, 6.0, 1500):
		taste_fx.rpc(s, randi() % LUEGE[""].size())


@rpc("authority", "call_local", "reliable")
func taste_fx(s: int, z: int) -> void:
	if headless or not node.visible or ich_ab(node.global_position) > 30.0:
		return
	tippt = 1.6
	for i in 8:
		in_sek(i * 0.17, func(): ton("klack", wo(BLATT), -6.0, randf_range(1.5, 2.0)))
	in_sek(1.5, func():
		ton("pling", wo(BLATT), -4.0, 1.5)
		var t := tr(LUEGE[""][z % LUEGE[""].size()])
		rede(pult, 2.0, t % main._pname(s) if "%s" in t else t, 4.5))


## Host: drei Sätze über dich und deine Freunde ziehen, einer davon darf eine freche Lüge sein
@rpc("any_peer", "call_local", "reliable")
func req_quiz() -> void:
	var s: int = main._sender()
	if not node.visible or str(fk.sondertag.st().get("art", "")) != "luege" or not darf(s, node.global_position, 6.0, 400):
		return
	var l := _saetze(s)
	l.shuffle()
	l = l.slice(0, RUNDEN)
	if randf() < 0.6:
		l[randi() % RUNDEN] = _frech(s)
	quiz[s] = {"l": l, "i": 0, "r": 0}
	frage_fx.rpc_id(s, 0, l[0][0], l[0][1], -1)


func _freund(s: int) -> String:
	var l: Array = main.players_node.get_children().filter(func(p): return p.peer_id != s)
	return "" if l.is_empty() else main._pname(l.pick_random().peer_id)


func _frech(s: int) -> Array:
	var fr := _freund(s)
	var solo: Array = FRECH.slice(int(int(main.stats.get(main._pname(s), {}).get("baeume", 0)) == 0))   # wer noch keinen Baum hat, für den wäre der erste Satz wahr
	var t: String = (solo if fr == "" or randf() < 0.5 else FRECH_FREUND).pick_random()
	return [t, [fr] if "%s" in t else ([randi_range(3, 9)] if "%d" in t else []), false]


## Sätze über dich mit echten Zahlen, jeder zufällig wahr oder gelogen: [Satz, Werte, stimmt er]
func _saetze(s: int) -> Array:
	var ich_: String = main._pname(s)
	var alles: Dictionary = main.stats.get(ich_, {})
	var tag_: Dictionary = fk.team.rueck.seither(ich_)
	var l := []
	for e in [["Du hast heute %d Bäume gefällt.", int(tag_.get("baeume", 0)), 9], ["Du bist heute %d Meter gelaufen. Ohne Pause! Fast.", int(tag_.get("laufen", 0)), 700],
			["Du hast insgesamt schon %d Bäume auf dem Gewissen.", int(alles.get("baeume", 0)), 40], ["Die Affen haben dir schon %d Mützen vom Kopf geklaut.", int(alles.get("hutklau", 0)), 4],
			["Du hast schon %d Mal jemanden geschubst. Aus Liebe, sagst du.", int(alles.get("schubser", 0)), 5], ["Ihr habt gerade %d Geld. Und trotzdem hast du dieselbe Hose an.", int(main.money), 500]]:
		var wahr := randf() < 0.5
		l.append([e[0], [e[1] if wahr else e[1] * randi_range(3, 5) + int(e[2])], wahr])   # die Lüge ist weit daneben, sonst müsste man mitzählen
	var fr := _freund(s)
	if fr != "":
		var mehr: bool = int(fk.team.rueck.seither(fr).get("baeume", 0)) > int(tag_.get("baeume", 0))
		l.append(["%s hat heute mehr Bäume gefällt als du. Peinlich.", [fr], mehr])
	return l


## stand: -1 = Anfang, 0 = die letzte Antwort war falsch, 1 = richtig
@rpc("authority", "call_local", "reliable")
func frage_fx(nr_: int, text: String, werte: Array, stand_: int) -> void:
	antwort_s = "" if stand_ < 0 else tr((RICHTIG if stand_ == 1 else FALSCH).pick_random())
	if text == "":                 # vorbei
		frage = []
		if main.overlay_kind == "fk_" + str(name):
			main.open_overlay("")
		return
	frage = [nr_, text, werte]
	fk.oeffnen(self)


func fill() -> void:
	main.overlay_title.text = "Stimmt das?"
	main.overlay_help.text = "Der Erzähler sagt drei Sätze über dich. Erwisch ihn beim Lügen! Drei richtige Antworten, dann muss er die Wahrheit schreiben."
	var body: Node = main.overlay_body
	if frage.is_empty():
		main.guistil.hinweis(body, "Der Erzähler spannt noch Papier ein.")
		return
	if antwort_s != "":
		main.guistil.hinweis(body, antwort_s)
	var t := tr(str(frage[1]))
	main.guistil.kachel(body, "f_buch", Color(0.95, 0.85, 0.55), tr("Satz %d von %d") % [int(frage[0]) + 1, RUNDEN], t % frage[2] if not (frage[2] as Array).is_empty() else t,
		[["Stimmt", true, func(): _sag_an(true)], ["Gelogen", true, func(): _sag_an(false)]], "card_max")


func _sag_an(ja: bool) -> void:
	var i := int(frage[0])
	frage = []
	req_antwort.rpc_id(1, i, ja)


## Host
@rpc("any_peer", "call_local", "reliable")
func req_antwort(i: int, ja: bool) -> void:
	var s: int = main._sender()
	if not quiz.has(s) or int(quiz[s].i) != i or not darf(s, node.global_position, 9.0, 0):
		return
	var q: Dictionary = quiz[s]
	var gut: bool = ja == bool(q.l[i][2])
	q.i = i + 1
	q.r = int(q.r) + int(gut)
	reaktion_fx.rpc(gut, randi() % 100)
	if q.i < q.l.size():
		frage_fx.rpc_id(s, q.i, q.l[q.i][0], q.l[q.i][1], int(gut))
		return
	quiz.erase(s)
	frage_fx.rpc_id(s, 0, "", [], int(gut))
	if int(q.r) < RUNDEN:
		main._tell(s, "%d von %d richtig. Der Erzähler grinst. Versuch es gleich noch einmal!" % [q.r, RUNDEN])
		return
	merke("wahr", main._pname(s), int(stand("wahr").get(main._pname(s), 0)) + int(fk.heute_frei(s, "wahr219", 1)))
	lohn(s, "wahr219", 5.0, "Alles richtig! Der Erzähler muss eine wahre Seite schreiben.")
	wahr_fx.rpc(s)


@rpc("authority", "call_local", "reliable")
func reaktion_fx(gut: bool, z: int) -> void:
	if headless or not node.visible or ich_ab(node.global_position) > 30.0:
		return
	tippt = 1.4
	huepf(affe.k, 0.25 if gut else 0.1)
	ton("st_hmpf" if gut else "st_kicher", affe.n.global_position, 0.0, 1.2)
	sagt(affe, 2.0, tr((RICHTIG if gut else FALSCH)[z % 2]), 2.4)


## Die wahre Seite: reißt sie aus der Maschine, sie segelt zum Spieler, und die Schrift muss eine Weile ehrlich sein
@rpc("authority", "call_local", "reliable")
func wahr_fx(s: int) -> void:
	if s == main._my_id():
		ehrlich = 45.0
		satz_t = 99.0
		naechster = 3.0
	if headless or not node.visible or main._player(s) == null or ich_ab(node.global_position) > 40.0:
		return
	tippt = 2.2
	for i in 12:
		in_sek(i * 0.15, func(): ton("klack", wo(BLATT), -4.0, randf_range(1.5, 2.0)))
	in_sek(2.2, func():
		ton("ritsch", wo(BLATT), 2.0)
		sagt(affe, 2.0, tr("Da! Die Wahrheit! Mir ist ganz schlecht."), 4.0)
		var b := neu219("ErSeite", node, BLATT, 1.5)
		var p = main._player(s)
		var nach: Vector3 = node.to_local(p.global_position + Vector3(0, 1.0, 0)) if p else Vector3(0, 1, -2)
		var tw := b.create_tween()
		tw.tween_method(func(t: float):
			b.position = BLATT.lerp(nach, t) + Vector3(sin(t * 9.0) * 0.35, sin(t * PI) * 1.1, 0)
			b.rotation = Vector3(sin(t * 8.0) * 0.6, t * 4.0, sin(t * 11.0) * 0.5), 0.0, 1.0, 1.9)
		tw.tween_callback(func():
			b.queue_free()
			if p and is_instance_valid(p):
				main.confetti_at(p.global_position + Vector3(0, 1.8, 0))
			ton("papier", wo(BLATT), 2.0)))


func selbsttest() -> Array:
	var f := []
	for k in LUEGE:
		for t in LUEGE[k]:
			if t.count("%s") > (2 if k == "freund" else 1) or k == "freund" and t.count("%s") != 2:
				f.append("erzaehler: Satz %s" % t)
	var merk := [main.prog.get("verr219"), main.prog.get("sondertag"), main.prog.get("tag_limit"), main.money, node.visible, main.local_player.global_position]
	node.visible = true
	main.local_player.global_position = node.global_position + node.global_basis * Vector3(0, 0, -2)
	main.prog["sondertag"] = {"tag": tag(), "art": "luege", "vor": 0}
	main.prog["tag_limit"] = {}
	for gut in [true, false]:
		ms.clear()
		req_quiz()
		if not quiz.has(1) or quiz[1].l.size() != RUNDEN:
			f.append("erzaehler: keine Fragen %s" % quiz)
			break
		for i in RUNDEN:
			req_antwort(i, bool(quiz[1].l[i][2]) == (gut or i > 0))
			if quiz.has(1):
				req_antwort(i, true)      # dieselbe Frage zählt nur einmal
	if int(stand("wahr").get(main._pname(1), 0)) != int((merk[0] if merk[0] else {}).get("wahr", {}).get(main._pname(1), 0)) + 1:
		f.append("erzaehler: wahre Seiten %s" % stand("wahr"))
	for w in _saetze(1) + FRECH.map(func(t): return [t, [3] if "%d" in t else []]) + FRECH_FREUND.map(func(t): return [t, ["Ole"]]):
		if tr(w[0]).count("%") != w[1].size() or w[0].count("%") != w[1].size():
			f.append("erzaehler: Werte %s" % str(w))
	alt.clear()
	_anlass(0.1)
	alt["baeume"] = -1
	if _anlass(0.1) != "fall":
		f.append("erzaehler: merkt keinen gefällten Baum")
	for i in 3:
		var k: String = ["verr219", "sondertag", "tag_limit"][i]
		if merk[i] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = merk[i]
	main.money = merk[3]
	node.visible = merk[4]
	main.local_player.global_position = merk[5]
	frage = []
	if main.overlay_kind != "":
		main.open_overlay("")
	return f


func posen() -> void:
	for w in ["pult", "schrift", "fenster"]:
		main.shot_posen.append(["erzaehler_" + w, func():
			main.prog["sondertag"] = {"tag": tag(), "art": "luege", "vor": 0}
			alle = true
			fk.sondertag.acc = 0.0
			main.day_time = 0.45
			for i in 30:
				if node.visible:
					break
				await get_tree().create_timer(0.25).timeout
			main._pose(wo(Vector3(-0.9, 0.1, -3.6)), wo(Vector3(0.1, 1.0, 0)), 0.0)
			await get_tree().create_timer(2.2).timeout
			if w == "schrift":
				_neu("hieb")
				await get_tree().create_timer(2.4).timeout
			elif w == "fenster":
				frage_fx(1, "Du hast heute %d Bäume gefällt.", [12], 1)
				await get_tree().create_timer(0.6).timeout
			else:
				taste_fx(1, 2)
				await get_tree().create_timer(2.2).timeout])
	main.shot_posen.append(["erzaehler_zu", func():
		main.open_overlay("")
		await get_tree().create_timer(0.2).timeout])
