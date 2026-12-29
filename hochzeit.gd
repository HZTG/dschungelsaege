extends "res://zielmodul.gd"
## Runde 215 (Notiz des Besitzers: "Spieler sollen heiraten können"): der Traubogen im Camp.
## - Zwei Spieler: am Bogen um die Hand anhalten, der andere bekommt eine Frage mit Ja und Nein (frage.gd). Beide sagen am Bogen noch einmal selbst
##   "Ja, ich will!". Sagt einer nichts, geht alles ohne Streit wieder auseinander. Trennen kann sich jeder jederzeit, freundlich.
## - Zwei Leute aus dem Camp wollen auch heiraten, aber es fehlt alles: Blumen, Bananentorte, Ringe, Gäste. Alle helfen mit, das geht auch allein.
## - Die Feier: Waschbär Rudi traut (und klaut die Ringe), eine kleine Band, Gäste, Torte zum Mitessen, ein fliegender Brautstrauß, ein Foto für die
##   Foto-Wand und als Bild fürs Haus. Danach: zusammen etwas schneller, Herzen schicken, alle sieben Camp-Tage Hochzeitstag.
## Der Host führt die Feier (feier), alle Rechner spielen sie nach. Spielstand: main.prog.hochzeit {paare: [{a, b, tag, fest}], camp: {i, ba, bl, ga, ho, tag, n}}

const FIGUREN := preload("res://figuren.gd")
const KOEPFE := preload("res://campstreit.gd").KOEPFE
const GLB := "fest215"
const TAG_S := 720.0
const RINGE := [30.0, 34.0, 38.0, 43.0, 48.0, 54.0, 60.0, 66.0]
const SICHT := 55.0
const NAH := 9.0
const RUDI := Vector3(0, 0, 1.45)
const VORN := [Vector3(-0.62, 0, 0.35), Vector3(0.62, 0, 0.35)]
const TORTE := Vector3(2.35, 0, 0.6)
const GAST := [Vector3(-2.05, 0, -1.62), Vector3(-1.45, 0, -1.62), Vector3(1.45, 0, -1.62), Vector3(2.05, 0, -1.62)]
const JA_S := 40.0                    # so lange wartet Rudi auf ein Ja
const TORTE_S := 240.0
const WOCHE := 7                      # Hochzeitstag alle so viele Camp-Tage
const HERZ_MS := 20000
const BANANEN := 5
const BAEUME := 8
const BLUMEN := 6
## Paare aus dem Camp (Nummern in campstreit.KOEPFE) und was sie sagen, solange noch etwas fehlt
const PAARE := [[0, 1, ["Wir wollen heiraten! Uns fehlt nur noch alles.", "Ole hat mir einen Antrag gemacht. Beim Zanken um eine Ente.", "Ich habe Ja gesagt, damit er die Ente loslässt.", "Und jetzt haben wir uns lieb. Und eine Ente."]],
	[4, 3, ["Pit hat gefragt, ob ich ihn heirate. Ich war gerade in einem Baum.", "Sie hat Ja gerufen. Es kann auch Aua gewesen sein.", "Es war beides!", "Helft ihr uns? Pit hat die Einladungen gegessen."]],
	[2, 5, ["Jupp und ich kennen uns seit vierzig Jahren.", "Heute habe ich sie zum ersten Mal ohne Hut gesehen. Da war es passiert.", "Ich hatte da Kartoffeln drunter.", "Eine Frau mit Vorräten! Ich heirate sie sofort."]]]
## Wen man einladen muss: [Modul, wie es dort heißt, Antwort]
const EINLADUNG := [["schattentheater", "Direktor Pino", "Ich komme! Mit Hut! Und mit einem Gedicht, das niemand hören will!"], ["fotos", "die Leute an der Foto-Wand", "Wir kommen alle! Auch die, die auf dem Foto die Augen zu haben."],
	["karaoke", "die Sänger am Karaoke-Stand", "Wir singen für euch! Das ist kein Angebot, das ist eine Warnung."]]
## Ablauf: [Name, Sekunden]
const ABLAUF := [["einzug", 9.0], ["rede", 6.0], ["rede2", 7.0], ["ringe", 7.5], ["ja_a", 6.0], ["ja_b", 6.0], ["tausch", 6.0], ["paar", 7.0], ["wurf", 7.0], ["foto", 5.0], ["torte", 8.0]]
const REDE := {"einzug": ["Liebe Leute, liebe Affen, liebes Huhn! Setzt euch. Nicht auf das Huhn!", "Ruhe bitte! Wer jetzt noch sägt, sägt allein!"],
	"rede": ["Zwei haben sich gefunden. Im Gebüsch, glaube ich.", "Wir feiern heute die Liebe. Und danach die Torte. Vor allem die Torte."],
	"rede2": ["Wer etwas dagegen hat, sagt es jetzt! ... Nein, Huhn, du nicht.", "Ich habe eine Rede geschrieben. Ein Affe hat sie gegessen. Sie war wohl gut."],
	"ringe": ["Und wo sind die Ringe? ... Oh. In meiner Tasche. Reine Gewohnheit!", "Wer hat die Ringe geklaut? ... Ach so. Das war ich. Hier, bitte!"],
	"tausch": ["Steckt euch die Ringe an! Es ist gute Eiche, die rostet nicht.", "Ringe an die Finger! Nicht in den Mund, Affe!"],
	"paar": ["Dann seid ihr jetzt verheiratet! Ihr dürft euch die Hand geben. Oder tanzen. Oder beides!"],
	"wurf": ["Und jetzt fliegt der Strauß! Köpfe hoch! Hände auch!"], "foto": ["Alle zusammenrücken! Bauch rein, Bart raus! Drei, zwei, eins ..."], "torte": ["Die Torte ist offen! Ich hatte schon ein Stück. Oder drei."]}
const FANG := ["Ich habe ihn! Ich habe ihn! Und jetzt?", "Gefangen! Ich heirate die Torte!", "Der Strauß hat mich erwischt! Mitten auf die Nase!"]
const MARSCH := [[0.0, 0], [0.5, 5], [0.88, 5], [1.0, 5], [2.0, 0], [2.5, 7], [2.88, 4], [3.0, 5], [4.0, 0], [4.5, 5], [4.88, 10], [5.0, 10], [5.5, 9], [5.88, 7], [6.0, 5], [6.5, 4], [6.88, 5], [7.0, 7]]   # Treulich geführt: [Sekunde, Halbton]

var feier := {"s": -1, "art": "", "a": "", "b": ""}   # s = Nummer in ABLAUF
var feier_t := 0.0
var warte_t := 0.0                    # Host: Zeit im Schritt
var torte_t := 0.0
var gegessen := {}                    # Host: wer von dieser Torte schon ein Stück hatte
var rudi: Node3D
var rudi_blase: Label3D
var rudi_t := 0.0
var brautleute: Array = []            # die zwei aus dem Camp
var gaeste: Array = []
var band: Array = []
var buehne: Node3D
var torte: MeshInstance3D
var schild_: Label3D
var blumen: Array = []
var nimmt := -1                       # MARSCH: nächster Ton
var satz_i := 0
var sag_t := 0.0
var takt_t := 0.0
var strauss: Node3D
var sig := ""
var reiter_ := 0
var sicher := false                   # Trennen: erst fragen
var herz_ms := {}
var verlobt: Array = []               # Host: [Name, Name], beide haben Ja gesagt


func _init() -> void:
	PLATZ = AABB(Vector3(-3.0, 0.02, -2.4), Vector3(6.0, 3.2, 4.8))


func offen() -> bool:
	return node != null and node.visible


func tag() -> int:
	return int(main.draussen.klima.tage())


func stand_() -> Dictionary:
	return main.prog.get("hochzeit", {})


func camp() -> Dictionary:
	var c: Dictionary = {"i": 0, "ba": 0, "bl": 0, "ga": 0, "ho": 0, "tag": 0, "n": 0}
	c.merge(stand_().get("camp", {}), true)
	return c


## Das Paar, zu dem dieser Spieler gehört ({} = keins)
func paar(nm: String) -> Dictionary:
	for p in stand_().get("paare", []):
		if nm in [str(p.a), str(p.b)]:
			return p
	return {}


func partner(nm: String) -> String:
	var p := paar(nm)
	return "" if p.is_empty() else str(p.b if p.a == nm else p.a)


func _peer(nm: String) -> int:
	for p in main.players_node.get_children():
		if str(p.player_name) == nm:
			return int(p.peer_id)
	return 0


func laeuft() -> bool:
	return int(feier.s) >= 0


func schritt() -> String:
	return ABLAUF[int(feier.s)][0] if laeuft() else ""


## Fehlt den Leuten aus dem Camp noch etwas?
func alles_da(c: Dictionary) -> bool:
	return int(c.ba) >= BANANEN and int(c.ho) >= BAEUME and int(c.bl) == (1 << BLUMEN) - 1 and int(c.ga) == (1 << EINLADUNG.size()) - 1


func camp_da() -> bool:
	return tag() >= int(camp().tag) and not laeuft()


func bitz(m: int) -> int:
	return range(8).filter(func(i): return m >> i & 1).size()


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "Traubogen"
	main.add_child(node)
	fk.teil(node, GLB, "HzBogen", Vector3(0, 0, 0.75))
	for x in [-1.75, 1.75]:
		fk.teil(node, GLB, "HzBank", Vector3(x, 0, -1.7), PI)
	schild_ = fk.schild(node, "TRAUBOGEN", Vector3(0, 2.78, 0.6), 40, Color(0.45, 0.16, 0.24))
	fk.kollision(node, [[Vector3(0.2, 2.4, 0.3), Vector3(-1.25, 1.2, 0.75)], [Vector3(0.2, 2.4, 0.3), Vector3(1.25, 1.2, 0.75)], [Vector3(1.3, 0.47, 0.4), Vector3(-1.75, 0.23, -1.7)], [Vector3(1.3, 0.47, 0.4), Vector3(1.75, 0.23, -1.7)]])
	fk.verstecken(self)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	fk.setzen(self, 17.4)
	if not node.visible:
		return
	if host():
		_host(delta)
	if laeuft():
		feier_t += delta
	torte_t = maxf(0.0, torte_t - delta)
	if headless or main.local_player == null:
		return
	if not fk.nah(node, SICHT):
		_weg()
		return
	_bild(delta)


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	takt_t -= delta
	if takt_t <= 0.0:
		takt_t = 6.0
		_vorteile()
	if not laeuft():
		if verlobt.size() == 2 and fk.steht_bei(_peer(verlobt[0]), node, NAH) and fk.steht_bei(_peer(verlobt[1]), node, NAH):
			_los("spieler", verlobt[0], verlobt[1])
		return
	warte_t += delta
	var sch := schritt()
	if feier.art == "spieler" and sch in ["ja_a", "ja_b"]:
		if warte_t > JA_S or _peer(feier.a) == 0 or _peer(feier.b) == 0:
			_ende(false)
		return
	if warte_t >= float(ABLAUF[int(feier.s)][1]):
		_weiter()


## Verheiratet und nah beieinander: alles geht etwas leichter
func _vorteile() -> void:
	for p in stand_().get("paare", []):
		var a: Node3D = main._player(_peer(p.a))
		var b: Node3D = main._player(_peer(p.b))
		if a and b and a.global_position.distance_to(b.global_position) < 30.0:
			for q in [a, b]:
				fk.buff(int(q.peer_id), "ehe", 14.0)


func _los(art: String, a: String, b: String) -> void:
	verlobt = []
	warte_t = 0.0
	gegessen = {}
	fuer_alle.rpc({"s": 0, "art": art, "a": a, "b": b})


func _weiter() -> void:
	warte_t = 0.0
	var s := int(feier.s) + 1
	if ABLAUF[int(feier.s)][0] == "tausch":
		_verheiraten()
	if s >= ABLAUF.size():
		_ende(true)
		return
	fuer_alle.rpc(feier.merged({"s": s}, true))


func _verheiraten() -> void:
	var d := daten("hochzeit")
	if feier.art == "spieler":
		var l: Array = d.get_or_add("paare", [])
		l.append({"a": feier.a, "b": feier.b, "tag": tag(), "fest": 0})
	else:
		var c := camp()
		d["camp"] = {"i": (int(c.i) + 1) % PAARE.size(), "ba": 0, "bl": 0, "ga": 0, "ho": 0, "tag": tag() + 2, "n": int(c.n) + 1}
	for p in main.players_node.get_children():
		if fk.steht_bei(int(p.peer_id), node, 25.0) and (feier.art != "spieler" or str(p.player_name) in [feier.a, feier.b]):
			fk.stubenwerk.schenken(str(p.player_name), "hochzeitsbild")
	main.sync_prog.rpc(main.prog)


func _ende(gut: bool) -> void:
	if gut:
		fk.campfest.feiern(tr("%s und %s haben geheiratet!") % [feier.a, feier.b], true)
		if feier.art == "camp":
			var geld: float = main.zone_value(main.unlocked_zone) * 12.0
			main.money += geld
			main._send_team(0, "")
			for p in main.players_node.get_children():
				main._tell(int(p.peer_id), tr("Das Brautpaar bedankt sich bei allen Helfern: %s Geld.") % main.fmt(geld))
	else:
		for nm in [feier.a, feier.b]:
			if _peer(nm) != 0:
				main._tell(_peer(nm), "Überlegt es euch in Ruhe. Der Traubogen läuft nicht weg.")
	fuer_alle.rpc({"s": -1, "art": "", "a": "", "b": ""})


## funktionen.gd: Host, ein Baum ist gefällt. Aus dem Holz werden die Ringe
func on_fell(_s: int) -> void:
	if not offen() or tag() < int(camp().tag) or laeuft() or int(camp().ho) >= BAEUME:
		return
	var d := daten("hochzeit")
	var c := camp()
	c.ho = int(c.ho) + 1
	d["camp"] = c
	if int(c.ho) == BAEUME:
		main._send_team(0, "Das Holz für die Hochzeits-Ringe reicht! Schaut am Traubogen vorbei.")
	main.sync_prog.rpc(main.prog)


## Eine Kleinigkeit für die Hochzeit im Camp: art "ba" Bananen, "bl" Blume i, "ga" Einladung i
@rpc("any_peer", "call_local", "reliable")
func req_hilfe(art: String, i: int) -> void:
	var s: int = main._sender()
	if not host() or main._player(s) == null or not camp_da():
		return
	var c := camp()
	match art:
		"ba":
			if int(c.ba) >= BANANEN or not fk.steht_bei(s, node, NAH):
				return
			var n := 0
			while int(c.ba) < BANANEN and nehmen(s, "banane"):
				c.ba = int(c.ba) + 1
				n += 1
			if n == 0:
				main._tell(s, "Du hast keine Banane dabei. Affen werfen gern welche, und im Wald liegen auch manchmal welche.")
				return
		"bl":
			if i < 0 or i >= BLUMEN or int(c.bl) >> i & 1 or main._player(s).global_position.distance_to(blume_ort(i)) > 5.0:
				return
			c.bl = int(c.bl) | 1 << i
		"ga":
			if i < 0 or i >= EINLADUNG.size() or int(c.ga) >> i & 1 or not fk.steht_bei(s, fk.get(EINLADUNG[i][0]).node, 9.0):
				return
			c.ga = int(c.ga) | 1 << i
		_:
			return
	daten("hochzeit")["camp"] = c
	main.sync_prog.rpc(main.prog)
	hilfe_fx.rpc(art, i, main._pname(s), alles_da(c))


@rpc("authority", "call_local", "reliable")
func hilfe_fx(art: String, i: int, _wer: String, fertig: bool) -> void:
	if headless:
		return
	main.overlay_auffrischen()
	match art:
		"bl":
			main.play_sfx("pop", blume_ort(i), -4.0, 1.4)
			main.notify_local("Eine Blume für den Brautstrauß! %d von %d." % [bitz(int(camp().bl)), BLUMEN])
		"ga":
			main.play_sfx("ping", null, -6.0)
			main.notify_local(tr(EINLADUNG[i][2]))
		"ba":
			main.play_sfx("biss", node.global_position, -4.0)
			main.notify_local("Die Bananen sind in der Torte. Die Schalen leider auch.")
	if fertig:
		main.show_banner(tr("Alles ist bereit!"), tr("Kommt zum Traubogen, dann wird geheiratet."))


@rpc("any_peer", "call_local", "reliable")
func req_feiern() -> void:
	if host() and camp_da() and alles_da(camp()) and fk.steht_bei(main._sender(), node, NAH):
		var p: Array = PAARE[int(camp().i) % PAARE.size()]
		_los("camp", KOEPFE[p[0]][0], KOEPFE[p[1]][0])


# ---------------------------------------------------------------- Zwei Spieler

## Um die Hand anhalten. Der andere entscheidet in Ruhe
@rpc("any_peer", "call_local", "reliable")
func req_antrag(peer: int) -> void:
	var s: int = main._sender()
	if not host() or peer == s or main._player(peer) == null or main._player(s) == null or not fk.steht_bei(s, node, NAH) or laeuft():
		return
	var a: String = main._pname(s)
	var b: String = main._pname(peer)
	if not paar(a).is_empty() or not paar(b).is_empty():
		main._tell(s, "Einer von euch beiden ist schon verheiratet.")
		return
	if Time.get_ticks_msec() < int(herz_ms.get("antrag%d" % s, 0)):
		main._tell(s, "Gib dem anderen einen Moment. Gute Antworten brauchen Zeit.")
		return
	herz_ms["antrag%d" % s] = Time.get_ticks_msec() + 60000
	antraege[peer] = s
	main.frage.stellen.rpc_id(peer, "hochzeit", a, "")
	main._tell(s, tr("Du hältst um die Hand von %s an. Jetzt heißt es warten und nett gucken.") % b)


var antraege := {}                    # Host: gefragt -> wer fragt


## frage.gd: die Antwort
@rpc("any_peer", "call_local", "reliable")
func req_antwort(ja: bool) -> void:
	var s: int = main._sender()
	if not host() or not antraege.has(s):
		return
	var von: int = antraege[s]
	antraege.erase(s)
	if main._player(von) == null:
		return
	if not ja:
		main._tell(von, tr("%s möchte lieber befreundet bleiben. Das ist auch schön.") % main._pname(s))
		return
	verlobt = [main._pname(von), main._pname(s)]
	ja_fx.rpc(verlobt[0], verlobt[1])


@rpc("authority", "call_local", "reliable")
func ja_fx(a: String, b: String) -> void:
	if headless:
		return
	main.show_banner(tr("%s und %s wollen heiraten!") % [a, b], tr("Kommt alle zum Traubogen. Es geht los, sobald beide da sind."))
	main.play_sfx("fanfare", null, -4.0)
	for nm in [a, b]:
		var p: Node3D = main._player(_peer(nm))
		if p:
			_herzen(p.global_position + Vector3(0, 1.9, 0))


## "Ja, ich will!" am Bogen: jeder für sich, erst der eine, dann der andere
@rpc("any_peer", "call_local", "reliable")
func req_ja() -> void:
	if host() and feier.art == "spieler" and _dran() == main._pname(main._sender()):
		wort_fx.rpc(_dran())
		_weiter()


func _dran() -> String:
	return str(feier.a) if schritt() == "ja_a" else str(feier.b) if schritt() == "ja_b" else ""


@rpc("authority", "call_local", "reliable")
func wort_fx(nm: String) -> void:
	if headless:
		return
	main.notify_local(tr("%s sagt: Ja, ich will!") % nm)
	var p: Node3D = main._player(_peer(nm))
	if p:
		_herzen(p.global_position + Vector3(0, 1.9, 0))


@rpc("any_peer", "call_local", "reliable")
func req_trennen() -> void:
	var nm: String = main._pname(main._sender())
	var p := paar(nm)
	if not host() or p.is_empty():
		return
	(daten("hochzeit").paare as Array).erase(p)
	main.sync_prog.rpc(main.prog)
	main._send_team(0, tr("%s und %s gehen wieder ihre eigenen Wege und bleiben Freunde. Beide behalten ihre Hälfte vom Kuchen.") % [p.a, p.b])


@rpc("any_peer", "call_local", "reliable")
func req_herz() -> void:
	var s: int = main._sender()
	if not host():
		return
	var zu := _peer(partner(main._pname(s)))
	if zu == 0 or Time.get_ticks_msec() < int(herz_ms.get(s, 0)):
		return
	herz_ms[s] = Time.get_ticks_msec() + HERZ_MS
	herz_fx.rpc_id(zu, main._pname(s))
	main._tell(s, "Dein Herz ist unterwegs. Es hat Porto bezahlt.")


@rpc("authority", "call_local", "reliable")
func herz_fx(von: String) -> void:
	if headless or main.local_player == null:
		return
	main.notify_local(tr("%s schickt dir ein Herz.") % von)
	_herzen(main.local_player.global_position + Vector3(0, 1.7, 0) - main.local_player.global_basis.z * 1.6)


## Hochzeitstag: alle WOCHE Camp-Tage einmal feiern
func jahrestag(p: Dictionary) -> int:
	var n := (tag() - int(p.get("tag", tag()))) / WOCHE
	return n if n > int(p.get("fest", 0)) else 0


@rpc("any_peer", "call_local", "reliable")
func req_jahrestag() -> void:
	var s: int = main._sender()
	var p := paar(main._pname(s))
	if not host() or p.is_empty() or laeuft() or jahrestag(p) <= 0 or not fk.steht_bei(s, node, NAH):
		return
	p["fest"] = jahrestag(p)
	var geld: float = main.zone_value(main.unlocked_zone) * 8.0
	main.money += geld
	gegessen = {}
	main.sync_prog.rpc(main.prog)
	main._send_team(0, tr("%s und %s feiern Hochzeitstag! Am Traubogen steht frische Torte. Geschenke von allen: %s Geld.") % [p.a, p.b, main.fmt(geld)])
	fk.campfest.feiern(tr("Hochzeitstag von %s und %s") % [p.a, p.b], false)
	torte_fx.rpc()


@rpc("authority", "call_local", "reliable")
func torte_fx() -> void:
	torte_t = TORTE_S


@rpc("any_peer", "call_local", "reliable")
func req_torte() -> void:
	var s: int = main._sender()
	if not host() or torte_t <= 0.0 or gegessen.has(s) or not fk.steht_bei(s, node, NAH):
		return
	gegessen[s] = 1
	fk.buff(s, "torte215", 180.0)
	main._tell(s, ["Mmh! Banane mit Schale. Jetzt hast du Torte im Bart und viel Schwung.", "Du beißt auf etwas Hartes. Es ist ein Ring. Du gibst ihn Rudi zurück.", "Drei Schichten! Eine davon ist Torte. Schmeckt trotzdem!"].pick_random())


# ---------------------------------------------------------------- An alle

@rpc("authority", "call_local", "reliable")
func fuer_alle(neu: Dictionary) -> void:
	var war := laeuft()
	feier = neu
	feier_t = 0.0
	if not laeuft():
		if war:
			torte_t = TORTE_S
		return
	if schritt() == "torte":
		torte_t = TORTE_S
	if headless or not node.visible:
		return
	if schritt() == "einzug":
		nimmt = 0
		if fk.nah(node, 120.0):
			main.notify_local(tr("Am Traubogen beginnt die Hochzeit von %s und %s!") % [feier.a, feier.b])
	if fk.nah(node, SICHT):
		_auftritt()


func fuer_neue(id: int) -> void:
	fuer_alle.rpc_id(id, feier)


## Was in diesem Schritt einmal passiert
func _auftritt() -> void:
	_bauen_leute()
	var sch := schritt()
	var wo: Vector3 = node.global_position + Vector3(0, 1.8, 0)
	if sch in ["ja_a", "ja_b"]:
		var a: String = feier.a if sch == "ja_a" else feier.b
		_rudi_sagt(tr("%s, möchtest du mit %s Bäume fällen, bis die Säge stumpf ist?") % [a, feier.b if sch == "ja_a" else feier.a], JA_S)
	elif REDE.has(sch):
		_rudi_sagt(tr((REDE[sch] as Array)[(feier.a as String).length() % REDE[sch].size()]), float(ABLAUF[int(feier.s)][1]) - 0.4)
	match sch:
		"ringe":
			main.play_sfx("rassel", wo, -4.0, 1.3)
		"paar":
			main.play_sfx("glocke", wo, 0.0, 1.0)
			main.play_sfx("applaus", wo, 0.0)
			_herzen(node.global_transform * Vector3(0, 1.8, 0.2))
			for x in [-1.6, 0.0, 1.6]:
				main.confetti_at(node.global_transform * Vector3(x, 2.4, 0.2))
			nimmt = 0
		"wurf":
			main.play_sfx("wusch", wo, -2.0, 1.2)
			strauss = fk.teil(node, GLB, "HzStrauss", VORN[0] + Vector3(0, 1.6, 0))
			strauss.set_meta("zu", (feier.a as String).length() % GAST.size())
		"foto":
			_foto()
		"torte":
			main.play_sfx("tusch" if main.sfx.has("tusch") else "fanfare", wo, -6.0)


## Das Hochzeitsfoto macht ein Rechner: der erste vom Brautpaar, bei den Leuten aus dem Camp der Gastgeber
func _foto() -> void:
	var ich: bool = main._my_id() == (_peer(feier.a) if feier.art == "spieler" else 1)
	await get_tree().create_timer(3.0).timeout
	if not is_instance_valid(node):
		return
	main.play_sfx("kamera", node.global_position, 0.0)
	fk.fotos.blitz(node.global_position + Vector3(0, 1.6, -3.0))
	if not ich:
		return
	var sv := SubViewport.new()
	sv.size = Vector2i(fk.fotos.BREITE, fk.fotos.HOEHE)
	sv.world_3d = main.get_viewport().world_3d
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Camera3D.new()
	c.fov = 46.0
	sv.add_child(c)
	add_child(sv)
	c.global_position = node.global_transform * Vector3(0.4, 1.75, -4.4)
	c.look_at(node.global_transform * Vector3(0, 1.25, 0.5))
	c.make_current()
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	sv.queue_free()
	if img and not img.is_empty():
		img.convert(Image.FORMAT_RGB8)
		fk.fotos.req_foto.rpc_id(1, img.save_jpg_to_buffer(0.82), "hochzeit")


func _herzen(p: Vector3) -> void:
	fk.campstreit._herzen(p)


# ---------------------------------------------------------------- Zu sehen

func _rudi_sagt(t: String, sek: float) -> void:
	if rudi:
		rudi_blase.text = t
		rudi_blase.visible = true
		rudi_t = sek
		main.play_sfx("br_brummig" if main.sfx.has("br_brummig") else "schnatter", rudi.global_position, -8.0)


func _mensch(i: int, p: Vector3, ry: float) -> Dictionary:
	var e: Array = KOEPFE[i]
	var f: Dictionary = FIGUREN.bauen(main, buehne, "holz", p, ry, e[1], e[2])
	f.k.scale = e[3]
	f["blase"] = fk.blase(f.n, 2.6)
	return f


## Die Hochzeitsgesellschaft. Außerhalb der Feier stehen nur die zwei aus dem Camp da
func _bauen_leute() -> void:
	var soll := "%s%s%d" % [feier.art, feier.a, int(camp().i)] if laeuft() else ("camp%d" % int(camp().i) if camp_da() else "")
	if soll == sig:
		return
	_weg()
	sig = soll
	if soll == "":
		return
	buehne = Node3D.new()
	node.add_child(buehne)
	var p: Array = PAARE[int(camp().i) % PAARE.size()]
	if laeuft() and feier.art == "camp":   # der Spielstand ist nach dem Ja schon beim nächsten Paar
		p = PAARE.filter(func(q): return KOEPFE[q[0]][0] == feier.a)[0]
	if not laeuft() or feier.art == "camp":
		brautleute = [_mensch(p[0], VORN[0], -PI * 0.5 - 0.5), _mensch(p[1], VORN[1], PI * 0.5 + 0.5)]
	if not laeuft():
		return
	if feier.art == "camp":
		var sl: MeshInstance3D = fk.teil(brautleute[0].kopf, GLB, "HzSchleier", Vector3(0, 0.36, 0.05))
		sl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rudi = fk.teil(buehne, "dorf", "Waschbaer", RUDI)
	rudi_blase = fk.blase(rudi, 2.45)
	var rest := range(KOEPFE.size()).filter(func(i): return feier.art != "camp" or not i in p.slice(0, 2))
	for i in GAST.size():
		var g := _mensch(rest[i], GAST[i], PI)
		gaeste.append(g)
	# Die Band: Affe an der Marimba, Tukan am Bass
	fk.teil(buehne, "dorf", "Marimba", Vector3(-2.45, 0, 0.2), 0.7)
	band.append(FIGUREN.bauen(main, buehne, "affe", Vector3(-2.75, 0, 0.72), 0.7, 0, "Hut_traeger"))
	fk.teil(buehne, "dorf", "Kontrabass", Vector3(-2.3, 0, 1.72), 0.4, 0.8)
	band.append(FIGUREN.bauen(main, buehne, "tukan", Vector3(-2.55, 0, 2.1), 0.4, 0, "Hut_koehler"))


func _weg() -> void:
	if buehne:
		buehne.queue_free()
	buehne = null
	if is_instance_valid(strauss):
		strauss.queue_free()
	strauss = null
	rudi = null
	brautleute = []
	gaeste = []
	band = []
	sig = ""


func _bild(delta: float) -> void:
	_bauen_leute()
	_schild()
	_blumen()
	if torte_t > 0.0 and torte == null:
		torte = fk.teil(node, GLB, "HzTorte", TORTE, 0.0, 0.1)
	elif torte_t <= 0.0 and torte:
		torte.queue_free()
		torte = null
	if torte:
		torte.scale = Vector3.ONE * lerpf(torte.scale.x, 0.72, minf(1.0, delta * 4.0))
	var t := Time.get_ticks_msec() * 0.001
	if rudi:
		rudi.position.y = absf(sin(t * 5.0)) * 0.05 if rudi_t > 0.0 else 0.0
		rudi.rotation.y = sin(t * 0.8) * 0.12
		if schritt() == "ringe":   # wühlt in seinen Taschen
			rudi.rotation.z = sin(t * 16.0) * 0.07
		rudi_t -= delta
		if rudi_t <= 0.0:
			rudi_blase.visible = false
	for i in gaeste.size():
		_gast(gaeste[i], i, t)
	for i in band.size():
		var b: Dictionary = band[i]
		var an := nimmt >= 0
		b.k.position.y = absf(sin(t * 6.3 + i)) * (0.07 if an else 0.0)
		if b.arm_l:
			b.arm_l.rotation.x = 0.8 + (sin(t * 12.6 + i) * 0.5 if an else 0.0)
			b.arm_r.rotation.x = 0.8 - (sin(t * 12.6 + i) * 0.5 if an else 0.0)
	if brautleute.size() == 2:
		_paar_bild(t, delta)
	if nimmt >= 0 and laeuft():
		while nimmt < MARSCH.size() and feier_t >= float(MARSCH[nimmt][0]) + 0.4:
			main.play_sfx("pling", node.global_transform * Vector3(-2.4, 1, 0.2), -5.0, 0.75 * pow(2.0, int(MARSCH[nimmt][1]) / 12.0))
			nimmt += 1
		if nimmt >= MARSCH.size():
			nimmt = -1
	if is_instance_valid(strauss):
		var u := clampf(feier_t / 1.7, 0.0, 1.0)
		var zu: int = strauss.get_meta("zu")
		strauss.position = (VORN[0] + Vector3(0, 1.6, 0)).lerp(GAST[zu] + Vector3(0, 1.75, 0.2), u) + Vector3(0, sin(u * PI) * 1.6, 0)
		strauss.rotation.x = u * 9.0
		if u >= 1.0 and not strauss.has_meta("da") and zu < gaeste.size():
			strauss.set_meta("da", true)
			strauss.rotation.x = 0.0
			_blase_kurz(gaeste[zu], tr(FANG[zu % FANG.size()]), 4.0)
			main.play_sfx("applaus", node.global_position, -6.0, 1.1)


func _blase_kurz(f: Dictionary, text: String, sek: float) -> void:
	f.blase.text = text
	f.blase.visible = true
	get_tree().create_timer(sek).timeout.connect(func():
		if is_instance_valid(f.n):
			f.blase.visible = false)


## Gäste hüpfen herein, sitzen, klatschen und winken
func _gast(f: Dictionary, i: int, t: float) -> void:
	var sch := schritt()
	var u := clampf(feier_t / 3.0 - i * 0.35, 0.0, 1.0) if sch == "einzug" else 1.0
	f.n.visible = u > 0.0
	var ziel: Vector3 = GAST[i]
	f.n.position = Vector3(ziel.x * 1.35, 0, -4.6).lerp(ziel, u)
	var froh: bool = sch in ["paar", "wurf", "torte"]
	var sitzt: bool = u >= 1.0 and not froh and sch != "foto"
	if u < 1.0:
		FIGUREN.schritt([f.bein_l, f.bein_r], t * 9.0, 0.5)
	else:
		f.bein_l.rotation.x = 1.45 if sitzt else 0.0
		f.bein_r.rotation.x = 1.45 if sitzt else 0.0
	f.n.position.y = 0.47 - float((f.bein_l as Node3D).position.y) * f.k.scale.y + 0.08 if sitzt else (absf(sin(t * 7.0 + i)) * 0.18 if froh else 0.0)
	var arm := 2.6 + sin(t * 11.0 + i) * 0.35 if froh else (0.5 if sitzt else 0.0)
	f.arm_l.rotation.x = arm
	f.arm_r.rotation.x = arm
	f.kopf.rotation.y = sin(t * 0.7 + i * 2.0) * 0.25
	if sch == "foto" and u >= 1.0:   # fürs Foto stellen sich alle um das Paar und schauen nach vorn
		f.n.position = f.n.position.lerp([Vector3(-1.75, 0, 0.55), Vector3(-1.2, 0, 1.15), Vector3(1.2, 0, 1.15), Vector3(1.75, 0, 0.55)][i], clampf(feier_t * 0.8, 0.0, 1.0))
	f.n.rotation.y = PI if sch != "foto" else 0.0


func _paar_bild(t: float, delta: float) -> void:
	for i in 2:
		var f: Dictionary = brautleute[i]
		var sch := schritt()
		var froh: bool = sch in ["paar", "torte", "wurf"]
		f.k.position.y = absf(sin(t * (7.0 if froh else 1.7) + i)) * (0.16 if froh else 0.03)
		f.arm_l.rotation.x = 2.7 if froh else (0.9 if sch == "tausch" else sin(t * 1.3 + i) * 0.12)
		f.arm_r.rotation.x = 2.7 if froh else (0.9 if sch == "tausch" else -sin(t * 1.3 + i) * 0.12)
		var ry := 0.0 if sch in ["foto", "wurf"] else (PI + (0.5 if i == 0 else -0.5) if laeuft() and not froh else (-PI * 0.5 - 0.5 if i == 0 else PI * 0.5 + 0.5))
		if froh and sch != "wurf":
			ry = -0.9 if i == 0 else 0.9
		f.n.rotation.y = lerp_angle(f.n.rotation.y, ry, minf(1.0, delta * 5.0))
	if laeuft():
		if schritt() in ["ja_a", "ja_b"] and feier_t > 3.6:
			var f: Dictionary = brautleute[0 if schritt() == "ja_a" else 1]
			if not f.blase.visible:
				_blase_kurz(f, tr("Ja, ich will! Aber die Ente kommt mit." if schritt() == "ja_a" else "Ja! Ja! Ja! Kann ich jetzt Torte haben?"), 2.2)
				_herzen(f.n.global_position + Vector3(0, 2.0, 0))
		return
	sag_t -= delta
	if sag_t <= 0.0 and fk.nah(node, 11.0):
		var reden: Array = PAARE[int(camp().i) % PAARE.size()][2]
		sag_t = 6.5
		var fertig := alles_da(camp())
		_blase_kurz(brautleute[satz_i % 2], tr("Alles ist da! Traut uns, schnell, bevor Ole die Torte findet!") if fertig else tr(reden[satz_i % reden.size()]), 5.6)
		satz_i += 1


func _schild() -> void:
	var l: Array = stand_().get("paare", [])
	var t := tr("TRAUBOGEN")
	if not l.is_empty():
		var p: Dictionary = l[(tag() + l.size()) % l.size()]
		t += "\n%s & %s" % [p.a, p.b]
	if schild_.text != t:
		schild_.text = t


## Blumen für den Strauß wachsen auf der Wiese rund um den Bogen
func blume_ort(i: int) -> Vector3:
	var w := i * TAU / BLUMEN + int(camp().n) * 0.7 + 0.4
	var p: Vector3 = main._flat(node.global_position)
	for r in [8.0, 10.0, 6.5, 12.0, 14.0, 16.0]:
		var q: Vector3 = p + Vector3(cos(w), 0, sin(w)) * r
		if main.lplan.gruen(q):
			return q
	return p + Vector3(cos(w), 0, sin(w)) * 5.0


func _blumen() -> void:
	var an := camp_da()
	if an and blumen.is_empty():
		for i in BLUMEN:
			var b: MeshInstance3D = fk.teil(main, GLB, "HzStrauss", blume_ort(i) + Vector3(0, 0.24, 0), i * 1.3, 1.25)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.visibility_range_end = 45.0
			blumen.append(b)
	elif not an and not blumen.is_empty():
		for b in blumen:
			b.queue_free()
		blumen = []
	for i in blumen.size():
		blumen[i].visible = int(camp().bl) >> i & 1 == 0


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if not offen():
		return []
	if laeuft():
		if feier.art == "spieler" and _dran() == fk.ich() and _dran() != "" and fk.nah(node, NAH):
			return ["ja"]
		return []
	if camp_da():
		for i in blumen.size():
			if blumen[i].visible and fk.schaut(blumen[i].global_position, 3.4, 0.86):
				return ["bl", i]
		for i in EINLADUNG.size():
			var o: Node3D = fk.get(EINLADUNG[i][0]).node
			if o and int(camp().ga) >> i & 1 == 0 and fk.schaut(o.global_position + Vector3(0, 1.4, 0), 6.0, 0.93):
				return ["ga", i]
	if not fk.nah(node, 9.0):
		return []
	if torte and fk.schaut(torte.global_position + Vector3(0, 0.7, 0), 3.2, 0.9):
		return ["torte"]
	for q: Vector3 in [Vector3(0, 1.2, 0.75), Vector3(-0.6, 1.3, 0.35), Vector3(0.6, 1.3, 0.35)]:
		if fk.schaut(node.global_transform * q, 5.0, 0.84):
			return ["bogen"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"ja":
			return "[E] Ja, ich will!"
		"bl":
			return "[E] Blume für den Brautstrauß pflücken"
		"ga":
			return tr("[E] Zur Hochzeit einladen: %s") % tr(EINLADUNG[int(t[1])][1])
		"torte":
			return "[E] Ein Stück Hochzeitstorte essen"
	return "[E] Traubogen: heiraten und beim Heiraten helfen"


func use(t: Array) -> void:
	match t[0]:
		"ja":
			req_ja.rpc_id(1)
		"bl", "ga":
			req_hilfe.rpc_id(1, t[0], int(t[1]))
		"torte":
			req_torte.rpc_id(1)
		_:
			sicher = false
			reiter_ = 1 if not paar(fk.ich()).is_empty() or main.players_node.get_child_count() > 1 else 0
			fk.oeffnen(self)


# ---------------------------------------------------------------- Fenster

func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	kopf("TRAUBOGEN", "Hier wird geheiratet. Mit Ringen aus Holz und einer Torte aus Bananen.")
	main.overlay_icon.texture = main.icon_tex("torte")
	main.overlay_icon.visible = true
	g.reiter(body, ["Brautpaar im Camp", "Wir beide"], reiter_, func(i):
		reiter_ = i
		main._fill_overlay())
	if reiter_ == 0:
		_fill_camp(g, body)
	else:
		_fill_wir(g, body)


func _fill_camp(g: Node, body: Node) -> void:
	var c := camp()
	if tag() < int(c.tag):
		g.hinweis(body, "Das letzte Brautpaar ist auf Hochzeitsreise, einmal um das Camp. In ein paar Tagen wollen die Nächsten heiraten.")
		return
	var p: Array = PAARE[int(c.i) % PAARE.size()]
	g.hinweis(body, tr("%s und %s möchten heiraten. Helft alle zusammen, dann gibt es ein großes Fest!") % [KOEPFE[p[0]][0], KOEPFE[p[1]][0]])
	var r: GridContainer = g.raster(body)
	var hab: int = int(main.my_inv.get("banane", 0))
	g.kachel(r, "item_banane", g.GOLD, "Bananentorte", tr("%d von %d Bananen sind im Teig.") % [int(c.ba), BANANEN], [["Bananen geben", int(c.ba) < BANANEN and hab > 0, func(): req_hilfe.rpc_id(1, "ba", 0)]] if int(c.ba) < BANANEN else [], "card" if int(c.ba) < BANANEN else "card_max")
	g.kachel(r, "st_schreinerei", g.GOLD, "Ringe aus Holz", tr("%d von %d Bäumen. Fällt einfach irgendwo Bäume, das beste Stück wird ein Ring.") % [int(c.ho), BAEUME], [], "card" if int(c.ho) < BAEUME else "card_max")
	g.kachel(r, "ein_blumen", g.GOLD, "Brautstrauß", tr("%d von %d Blumen. Sie wachsen auf der Wiese rund um den Traubogen.") % [bitz(int(c.bl)), BLUMEN], [], "card" if bitz(int(c.bl)) < BLUMEN else "card_max")
	var fehlt := range(EINLADUNG.size()).filter(func(i): return int(c.ga) >> i & 1 == 0).map(func(i): return tr(EINLADUNG[i][1]))
	g.kachel(r, "f_brief", g.GOLD, "Einladungen", tr("Geht hin und ladet ein: %s.") % ", ".join(fehlt) if not fehlt.is_empty() else tr("Alle kommen! Einer kommt sogar mit Hut."), [], "card" if not fehlt.is_empty() else "card_max")
	g.knopf(body, "Die Hochzeit beginnt!", alles_da(c), func():
		main.open_overlay("")
		req_feiern.rpc_id(1))


func _fill_wir(g: Node, body: Node) -> void:
	var ich: String = fk.ich()
	var p := paar(ich)
	if not p.is_empty():
		var er := partner(ich)
		var da := _peer(er) != 0
		g.hinweis(body, tr("Du bist mit %s verheiratet, seit %d Camp-Tagen. Seid ihr nah beieinander, lauft ihr beide etwas schneller.") % [er, tag() - int(p.tag)])
		var r: GridContainer = g.raster(body)
		g.kachel(r, "f_brief", g.GOLD, "Ein Herz schicken", tr("Kommt an, egal wo %s gerade sägt.") % er, [["Abschicken", da, func(): req_herz.rpc_id(1)]], "card")
		var j := jahrestag(p)
		g.kachel(r, "f_pokal", g.GOLD, "Hochzeitstag", tr("Heute! Zeit für Torte.") if j > 0 else tr("In %d Camp-Tagen gibt es wieder Torte und Geschenke.") % (WOCHE - posmod(tag() - int(p.tag), WOCHE)), [["Feiern", j > 0, func():
			main.open_overlay("")
			req_jahrestag.rpc_id(1)]], "card_max" if j > 0 else "card")
		g.leiste(body, "Freundlich auseinandergehen")
		if not sicher:
			g.knopf(body, "Wir wollen lieber nur Freunde sein", true, func():
				sicher = true
				main._fill_overlay())
		else:
			g.hinweis(body, "Wirklich? Das Foto und alles, was euch gehört, behaltet ihr. Ihr könnt jederzeit wieder heiraten.")
			g.knopf(body, "Ja, wir bleiben Freunde", true, func():
				sicher = false
				req_trennen.rpc_id(1))
		return
	var andere: Array = main.players_node.get_children().filter(func(q): return int(q.peer_id) != main._my_id())
	if andere.is_empty():
		g.hinweis(body, "Gerade ist kein Freund da. Sobald jemand mitspielt, kannst du hier um seine Hand anhalten. Bis dahin freut sich das Brautpaar im Camp über Hilfe.")
		return
	g.hinweis(body, "Such dir jemanden aus. Er bekommt eine Frage und kann Ja oder Nein sagen.")
	var r: GridContainer = g.raster(body)
	for q in andere:
		var frei := paar(str(q.player_name)).is_empty()
		g.kachel(r, "helfer0", g.GOLD, str(q.player_name), tr("Noch zu haben.") if frei else tr("Schon verheiratet mit %s.") % partner(str(q.player_name)), [["Antrag machen", frei and not laeuft(), func():
			main.open_overlay("")
			req_antrag.rpc_id(1, int(q.peer_id))]], "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("hochzeit", {}).duplicate(true), main.money, feier.duplicate(), main.local_player.global_position, main.inv.get(1, {}).duplicate(), main.prog.get("haus", {}).duplicate(true)]
	if not node.visible:
		return ["hochzeit: der Traubogen steht nicht"]
	main.prog["hochzeit"] = {}
	main.local_player.global_position = node.global_transform * Vector3(0, 0.2, -1.0)
	# Camp-Paar: alles zusammentragen
	for e in EINLADUNG:
		if fk.get(e[0]) == null or fk.get(e[0]).node == null:
			f.append("hochzeit: %s fehlt" % e[0])
	main.inv[1] = main.inv.get(1, {})
	main.inv[1]["banane"] = 3
	req_hilfe("ba", 0)
	if int(camp().ba) != 3 or int(main.inv[1].banane) != 0:
		f.append("hochzeit: Bananen %s" % camp())
	main.inv[1]["banane"] = 9
	req_hilfe("ba", 0)
	if int(camp().ba) != BANANEN or int(main.inv[1].banane) != 7:
		f.append("hochzeit: Bananen zwei %s" % camp())
	for i in BAEUME + 2:
		on_fell(1)
	req_hilfe("bl", 0)
	for i in BLUMEN:
		main.local_player.global_position = blume_ort(i) + Vector3(0, 0.2, 0)
		req_hilfe("bl", i)
		req_hilfe("bl", i)
	for i in EINLADUNG.size():
		main.local_player.global_position = fk.get(EINLADUNG[i][0]).node.global_position + Vector3(0, 0.2, 0)
		req_hilfe("ga", i)
	if not alles_da(camp()):
		f.append("hochzeit: es fehlt etwas %s" % camp())
	main.local_player.global_position = node.global_transform * Vector3(0, 0.2, -1.0)
	req_feiern()
	for i in ABLAUF.size():
		if int(feier.s) != i:
			f.append("hochzeit: Schritt %d %s" % [i, feier])
			break
		_weiter()
	if laeuft() or int(camp().n) != 1 or int(camp().i) != 1 or torte_t <= 0.0 or camp_da():
		f.append("hochzeit: Ende %s %s" % [feier, camp()])
	req_torte()
	if not gegessen.has(1):
		f.append("hochzeit: Torte")
	# Zwei Spieler
	var gast: Node3D = main._spawn_player(77)
	gast.set_meta("drin", true)
	gast.roh_name = "Lina"
	gast.player_name = "Lina"
	antraege[1] = 77   # Lina fragt den Host
	req_antwort(false)
	if not verlobt.is_empty():
		f.append("hochzeit: Nein heißt Nein")
	antraege[1] = 77
	req_antwort(true)
	gast.global_position = node.global_transform * Vector3(0.8, 0.2, -1.0)
	_host(0.1)
	if feier.art != "spieler":
		f.append("hochzeit: keine Feier %s %s" % [feier, verlobt])
	for i in 4:
		_weiter()
	_host(20.0)
	if schritt() != "ja_a":
		f.append("hochzeit: wartet nicht auf das Ja %s" % schritt())
	req_ja()   # noch nicht dran
	if schritt() != "ja_a":
		f.append("hochzeit: falscher sagt Ja")
	_weiter()
	req_ja()
	if schritt() != "tausch":
		f.append("hochzeit: Ja zählt nicht %s" % schritt())
	while laeuft():
		_weiter()
	if partner("Lina") != fk.ich() or partner(fk.ich()) != "Lina":
		f.append("hochzeit: Paar %s" % [stand_()])
	else:
		paar("Lina")["tag"] = tag() - WOCHE
		req_jahrestag()
		if int(paar("Lina").fest) != 1 or jahrestag(paar("Lina")) != 0:
			f.append("hochzeit: Hochzeitstag %s" % paar("Lina"))
	req_trennen()
	if not paar("Lina").is_empty():
		f.append("hochzeit: Trennung")
	gast.free()
	main.prog["hochzeit"] = alt[0]
	if alt[0].is_empty():
		main.prog.erase("hochzeit")
	main.money = alt[1]
	main.prog["haus"] = alt[5]
	main.inv[1] = alt[4]
	main.local_player.global_position = alt[3]
	torte_t = 0.0
	return f


func posen() -> void:
	var ma = main
	var hin := func(von: Vector3, zu: Vector3, nick := -0.08): ma._pose(node.global_transform * von, node.global_transform * zu, nick)
	main.shot_posen.append(["hochzeit_warten", func():
		ma.day_time = 0.45
		while not node.visible:
			await get_tree().create_timer(0.5).timeout
		ma.prog["hochzeit"] = {}
		hin.call(Vector3(1.2, 0.1, -4.8), Vector3(0, 1.3, 0.6))
		await get_tree().create_timer(2.5).timeout])
	main.shot_posen.append(["hochzeit_fenster", func():
		ma.prog["hochzeit"] = {"camp": {"i": 0, "ba": 5, "bl": 5, "ga": 2, "ho": 3, "tag": 0, "n": 0}}
		reiter_ = 0
		fk.oeffnen(self)
		await get_tree().create_timer(0.8).timeout])
	for s in [0, 3, 7, 8, 9, 10]:
		main.shot_posen.append(["hochzeit_%s" % ABLAUF[s][0], func():
			ma.open_overlay("")
			set_process(false)
			set_process(true)
			hin.call(Vector3(0.7, 0.1, -4.6), Vector3(0, 1.4, 0.4))
			fuer_alle({"s": s, "art": "camp", "a": "Tilda", "b": "Ole"})
			warte_t = -60.0
			await get_tree().create_timer(4.0 if s in [0, 9] else 1.6).timeout])
	main.shot_posen.append(["hochzeit_spieler", func():
		var gast: Node3D = ma._spawn_player(77)
		gast.set_meta("drin", true)
		gast.roh_name = "Lina"
		gast.player_name = "Lina"
		gast.global_position = node.global_transform * Vector3(0.62, 0.1, 0.35)
		fuer_alle({"s": 4, "art": "spieler", "a": fk.ich(), "b": "Lina"})
		warte_t = -60.0
		hin.call(Vector3(-0.9, 0.1, -2.6), Vector3(0.3, 1.4, 0.6))
		await get_tree().create_timer(1.8).timeout])
