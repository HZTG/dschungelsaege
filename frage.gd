extends Node
## Update 197: Fragen an die Mitspieler. Neue Runde (alle müssen Ja sagen), Nebeltal (wer nicht will, bleibt im Camp) und beim Gastgeber:
## Ist das der Tom von früher, nur mit einem neuen Gerät? Das Fenster geht erst auf, wenn man nichts anderes macht, und nie in einem Lied.

const FRIST := 60.0          # neue Runde: So lange dürfen alle überlegen, dann entscheidet der Gastgeber
const FRIST_WIRT := 60.0     # antwortet auch er nicht, bleibt alles, wie es ist
const ERINNERN := 30.0
const WIEDER := 15.0         # weggedrückt statt beantwortet: Nach der neuen Runde wird noch einmal gefragt
const PAUSE_MS := 20000      # nach einem Nein nicht gleich wieder fragen

var main: Node
var headless := DisplayServer.get_name() == "headless"
var fragen: Array = []       # was mich noch jemand fragt: [Art, Name, Name von früher oder Zahl]
var war_offen := false
var warte := 0.0
# Host
var runde := {}              # {von, ja: [Nummern], gefragt: [Nummern], t, erinnert, wirt}
var pause_bis := 0


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if not runde.is_empty() and multiplayer.is_server():
		_runde_takt(delta)
	if headless or fragen.is_empty():
		return
	warte -= delta
	if main.overlay_kind == "frage":
		war_offen = true
	elif war_offen:
		war_offen = false
		if fragen[0][0] in ["runde", "wirt"]:
			warte = WIEDER
		else:
			fragen.pop_front()
	elif main.overlay_kind == "" and warte <= 0.0 and not main.film.an and not main.anfang.aktiv() and not main.build_mode and not main.funktionen.im_lied():
		main.open_overlay("frage")


## Jemand fragt mich etwas
@rpc("authority", "call_local", "reliable")
func stellen(art: String, wer: String, dazu: String) -> void:
	fragen = fragen.filter(func(f): return f[0] != art or art == "geraet") + [[art, wer, dazu]]
	warte = 0.0
	if not headless and (main.overlay_kind != "" or main.funktionen.im_lied()):
		main.notify_local("%s möchte dich etwas fragen. Das Fenster kommt, sobald du fertig bist." % wer if art != "wirt" else "Wegen der neuen Runde brauchen wir gleich deine Entscheidung.")


@rpc("authority", "call_local", "reliable")
func weg(art: String) -> void:
	var war: bool = not fragen.is_empty() and fragen[0][0] == art
	fragen = fragen.filter(func(f): return f[0] != art)
	if war and main.overlay_kind == "frage":
		war_offen = false
		main.open_overlay("")


func antworten(ja: bool) -> void:
	if fragen.is_empty():
		return
	var f: Array = fragen.pop_front()
	war_offen = false
	main.open_overlay("")
	match f[0]:
		"runde", "wirt":
			req_antwort.rpc_id(1, ja, f[0] == "wirt")
		"nebel":
			if ja:
				main.waechter.req_rein.rpc_id(1)
		"konzert":
			if ja:
				main.holztafel.ans_feuer()
		"hochzeit":
			main.funktionen.hochzeit.req_antwort.rpc_id(1, ja)
		"geraet":
			for p in main.players_node.get_children():
				if ja and p.player_name == f[1]:
					main.netzwelt.selber(p.peer_id, f[1], f[2])
					break


# ---------------------------------------------------------------- Neue Runde (Host)

func da() -> Array:
	return main.players_node.get_children().map(func(p): return int(p.peer_id))


## Aus main.req_prestige: s möchte die neue Runde. Allein geht es sofort los
func neue_runde(s: int) -> void:
	if not runde.is_empty():
		_antwort(s, true)
		return
	if Time.get_ticks_msec() < pause_bis:
		main._tell(s, "Gerade hat noch jemand Nein gesagt. Fragt gleich noch einmal.")
		return
	runde = {"von": s, "ja": [s], "gefragt": [s], "t": 0.0, "erinnert": false, "wirt": false}
	_runde_takt(0.0)
	if not runde.is_empty():
		main._tell(s, "Deine Freunde werden gefragt. Die neue Runde beginnt, sobald alle Ja sagen.")


@rpc("any_peer", "call_local", "reliable")
func req_antwort(ja: bool, wirt: bool) -> void:
	if multiplayer.is_server():
		_antwort(main._sender(), ja, wirt)


## wirt: der Gastgeber beantwortet, ob es auch ohne die anderen losgeht
func _antwort(s: int, ja: bool, wirt := false) -> void:
	if runde.is_empty() or not s in da():
		return
	if not ja:
		_absagen("%s möchte noch hier bleiben. Die neue Runde wartet." % main._pname(s))
	elif wirt and runde.wirt and s == 1:
		_los()
	else:
		if not s in runde.ja:
			runde.ja.append(s)
		_runde_takt(0.0)


func _runde_takt(delta: float) -> void:
	var alle := da()
	var fehlt := alle.filter(func(p): return not p in runde.ja)
	if not main.won or not runde.von in alle:
		_absagen("")
		return
	if fehlt.is_empty():
		_los()
		return
	runde.t += delta
	for p in fehlt:
		if not p in runde.gefragt and main._player(p).bekannt():   # auch, wer erst jetzt dazukommt
			runde.gefragt.append(p)
			stellen.rpc_id(p, "runde", main._pname(runde.von), "")
	if runde.t >= ERINNERN and not runde.erinnert:
		runde.erinnert = true
		for p in fehlt:
			main._tell(p, "Deine Freunde warten auf deine Antwort. Soll die neue Runde anfangen?")
	if runde.t >= FRIST and not runde.wirt:
		runde.wirt = true
		var andere := fehlt.filter(func(p): return p != 1)
		if not andere.is_empty():   # fehlt nur er selbst, steht seine Frage noch offen
			weg.rpc_id(1, "runde")
			stellen.rpc_id(1, "wirt", ", ".join(andere.map(func(p): return main._pname(p))), "")
	elif runde.t >= FRIST + FRIST_WIRT:
		_absagen("Nicht alle haben geantwortet. Die neue Runde wartet noch.")


func _absagen(satz: String) -> void:
	runde = {}
	pause_bis = Time.get_ticks_msec() + PAUSE_MS
	_alle_weg()
	if satz != "":
		main._send_team(0, satz)


func _los() -> void:
	runde = {}
	_alle_weg()
	main.neue_runde_los()


func _alle_weg() -> void:
	weg.rpc("runde")
	weg.rpc_id(1, "wirt")


# ---------------------------------------------------------------- Fenster

## Host, netzwelt.gast_da: gleicher Name wie früher, aber ein anderes Gerät. Nur der Gastgeber weiß, wer da vor dem Bildschirm sitzt
func geraet(_id: int, neu: String, alt: String) -> void:
	stellen("geraet", neu, alt)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "FRAGE"
	if fragen.is_empty():
		return
	var f: Array = fragen[0]
	var wer: String = g.roh(f[1])
	var texte: Array = {
		"runde": ["ur_blatt", "Neue Runde?", "%s möchte die neue Runde starten. Camp, Truhe, Trophäen, Talente und goldene Blätter bleiben. Geld, Werkzeug, Zonen, Helfer und Maschinen fangen neu an. Es geht erst los, wenn alle Ja sagen." % wer, "Ja, neue Runde", "Nein, noch bleiben"],
		"wirt": ["ur_blatt", "Neue Runde trotzdem starten?", "Es fehlt noch die Antwort von: %s. Du bist der Gastgeber und darfst entscheiden." % wer, "Trotzdem starten", "Lieber warten"],
		"nebel": ["x_waechter", "Kommst du mit ins Nebeltal?", "%s ist im Nebeltal. Du kannst mitkommen oder in Ruhe weiterspielen. Durch das Nebel-Tor im Camp kommst du auch später noch dazu." % wer, "Ja, ich komme mit", "Nein, ich bleibe hier"],
		"konzert": ["mu_banjo", "Kommst du mit zum Konzert?", "%s hat alle zum großen Konzert eingeladen. In einer Minute spielt ihr. Sagst du Ja, stehst du gleich am Lagerfeuer." % wer, "Ja, ich komme mit", "Nein, ich bleibe hier"],
		"geraet": ["helfer0", "Kennst du diesen Freund?", "%s ist mit einem neuen Gerät da. Ist das %s von früher? Dann bekommt er seine Sachen zurück. Sag nur Ja, wenn du sicher bist." % [wer, g.roh(f[2])], "Ja, das ist er", "Nein, jemand anderes"],
		"hochzeit": ["f_brief", "Ein Heiratsantrag!", "%s kniet vor dir im Moos und fragt: Willst du mich heiraten? Die Ringe sind aus Holz, die Torte ist aus Bananen. Sagst du Nein, bleibt ihr gute Freunde." % wer, "Ja, sehr gern!", "Nein, lieber Freunde"]}[f[0]]
	g.kachel(body, texte[0], g.GOLD, texte[1], texte[2], [[texte[3], true, antworten.bind(true)], [texte[4], true, antworten.bind(false)]], "card_max", -1, true)


# ---------------------------------------------------------------- Prüfen

## Kontrollbilder (--shot --posen=frage)
func posen() -> void:
	for f in [["runde", "Lina", ""], ["wirt", "Lina, Ole", ""], ["nebel", "Lina", ""], ["konzert", "Lina", ""], ["geraet", "Lina 2", "Lina"]]:
		main.shot_posen.append(["frage_" + f[0], func():
			fragen = [f]
			main.open_overlay("frage")])
	main.shot_posen.append(["frage_kapitel", func():
		fragen = []
		var k: Node = main.funktionen.kapitel
		main._spawn_player(77)
		main.won = true
		k.daten("kap")["n"] = k.rechnen()
		k.daten("kap").get_or_add("wahl", {})["0"] = 1
		k.stimmen[0] = {77: 0}
		main.open_overlay("fk_Kapitel")])
	main.shot_posen.append(["frage_denkmal", func():
		main.prog["denkmal"] = [{"s": 1, "w": "Lina", "n": "Adrian, Lina, Hannes, Ole, Mia, Jonas", "st": 3, "h": 4.5, "e": "gefallen"}]
		main.open_overlay("denkmal")])



func selbsttest() -> Array:
	var f := []
	var war := [main.won, main.season]
	main.won = true
	var gast: Node3D = main._spawn_player(77)
	gast.set_meta("drin", true)
	gast.roh_name = "Lina"
	gast.player_name = "Lina"
	neue_runde(77)   # der Gast fragt, der Host hat noch nicht geantwortet
	if runde.is_empty() or runde.ja != [77] or fragen.filter(func(x): return x[0] == "runde").size() != 1 or main.season != war[1]:
		f.append("frage gast %s %s" % [runde, fragen])
	_antwort(1, false)
	if not runde.is_empty() or not fragen.is_empty():
		f.append("frage nein")
	neue_runde(77)
	if not runde.is_empty():
		f.append("frage gleich noch einmal")
	pause_bis = 0
	neue_runde(1)
	_runde_takt(FRIST + 1.0)
	if runde.is_empty() or not runde.wirt or fragen.is_empty() or fragen[0].slice(0, 2) != ["wirt", "Lina"] or main.season != war[1]:
		f.append("frage frist %s %s" % [runde, fragen])
	_runde_takt(FRIST_WIRT + 1.0)
	if not runde.is_empty() or main.season != war[1]:
		f.append("frage niemand antwortet")
	pause_bis = 0
	fragen = []
	stellen("nebel", "Lina", "")
	stellen("nebel", "Ole", "")
	if fragen != [["nebel", "Ole", ""]]:
		f.append("frage doppelt %s" % [fragen])
	fragen = []
	gast.free()
	main.won = war[0]
	return f
