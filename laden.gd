extends "res://neuort.gd"
const FIGUREN := preload("res://figuren.gd")
## Update 170 Kleiner Laden: Selbstgebautes kommt ins Schaufenster (drei Plätze). Bald bleibt jemand davor stehen und macht ein Angebot.
## Im Fenster handelt man: mehr verlangen (bis die Geduld weg ist), einen Witz erzählen oder zuschlagen. Wer zu gierig ist, verliert den Kunden.
## Das Geld geht an alle. Nur ein Kunde auf einmal, und nur solange jemand im Camp ist.
## Daten: main.prog.laden {w: [Ding oder "", x3], n: verkauft, best: [Name, Ding, Vielfaches]}. Der Kunde selbst steht nur in k (Host schickt ihn).

const LGLB := "laden"
const DINGE := ["stuhl", "tisch", "holzkiste", "leiter", "fass", "glaterne", "haengematte", "schrank", "pferd", "boot", "thron", "honig"]
const TELLER := [Vector3(0.1, 0.73, 0), Vector3(-0.75, 0.73, 0), Vector3(-1.6, 0.73, 0)]
const STEHT := Vector3(-0.75, 0, -2.0)
const WEG := [Vector3(3.4, 0, 2.0), Vector3(3.4, 0, -2.1), STEHT]
const KUNDE := ["Frau Moos", "Kapitän Kork", "Baron von Ast", "Lehrerin Linde", "Direktor Zampano", "Schmied Rußig"]
const HALLO := ["Ach, wie hübsch! Das passt genau neben meinen Kater. Ich gebe dir %s.", "Ahoi! Das hält bestimmt auch bei Sturm. %s auf die Hand!",
	"Nun ja. Mein Schloss hat schönere, aber keins riecht so gut. %s.", "Sauber gearbeitet! Ich gebe eine Zwei plus und %s.",
	"Sensationell! Darauf balanciert morgen mein Affe. %s, Applaus!", "Hm. Stabil. Klopf, klopf. Ja. %s."]
const MEHR_JA := ["Du bist mir einer! Na gut: %s.", "Aua, mein Geldbeutel! Also %s.", "Hihi, das kitzelt im Portemonnaie. %s!", "Meine Schwester darf das nie erfahren. %s."]
const LETZT := ["Mehr als %s hab ich nicht. Da ist nur noch ein Knopf drin.", "%s! Und dann esse ich heute Suppe ohne Suppe.", "%s, sonst gehe ich. Ich kann sehr gut gehen."]
const WEG_SATZ := ["Also nein! Dann sitze ich eben auf dem Boden.", "Pah! Ich baue mir selbst eins. Aus Kartoffeln.", "Da lachen ja die Hühner! Und die lachen nie."]
const WITZE := ["Was macht ein Baum im Büro? Er blättert.", "Warum sind Bäume so ruhig? Sie haben tiefe Wurzeln und keine Termine.", "Was ist braun und klebt? Ein Klebeholz.", "Treffen sich zwei Äste. Knick, knack, fertig."]
const WITZ_GUT := ["Hahaha! Ich kann nicht mehr! Nimm %s!", "Pruuust! Den erzähle ich morgen allen. %s!"]
const WITZ_NAJA := ["Den kannte schon mein Uropa. %s bleibt es.", "Ich lache dann später. Weiter %s."]
const KAUF := ["Gekauft! Das kriegt den besten Platz.", "Abgemacht! Ich trage es ganz vorsichtig.", "Meins! Meins! Ich meine: vielen Dank."]
const START := 0.75
const DECKEL := 1.8
const WARTET_S := 150.0

var k := {}                   # {t: Kundenart, w: Platz im Fenster, f: Vielfaches, ged: Geduld, letzt, witz, satz, seit}; ged kennt nur der Host
var pause := 25.0             # Host: bis zum nächsten Kunden
var waren: Array = []
var kn: Node3D                # der Kunde
var km: MeshInstance3D
var km_beine: Array = []
var kb: Label3D
var geht := -1.0
var weg_i := 0
var traegt: MeshInstance3D
var gebaut := ""
var fig_t := -1


func _init() -> void:
	_init_ort(4)
	titel = "Kleiner Laden"
	neu_text = "Stell Selbstgebautes ins Fenster und handle mit den Kunden."
	icon = "item_stuhl"
	PLATZ = AABB(Vector3(-3.0, 0.1, -2.5), Vector3(6.0, 4.5, 5.0))


func stand() -> Dictionary:
	var d: Dictionary = main.prog.get("laden", {})
	return d if d.has("w") else {"w": ["", "", ""], "n": 0}


func wert(it: String, f: float) -> float:
	return main.item_value(it) * f


func gebot() -> String:
	return main.fmt(wert(stand().w[k.w], k.f))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_stellen(it: String) -> void:
	if multiplayer.is_server() and it in DINGE and da(main._sender(), 9.0):
		stellen(main._sender(), it)


func stellen(s: int, it: String) -> bool:
	var d := stand().duplicate(true)
	var i: int = d.w.find("")
	if i < 0 or main.hat(s, it) < 1:
		return false
	main.nimm(s, it, 1)
	main._send_inv(s)
	d.w[i] = it
	_merken(d)
	pause = minf(pause, randf_range(12.0, 30.0))
	return true


@rpc("any_peer", "call_local", "reliable")
func req_zurueck(i: int) -> void:
	if multiplayer.is_server() and i >= 0 and i < 3 and da(main._sender(), 9.0):
		zurueck(main._sender(), i)


func zurueck(s: int, i: int) -> void:
	var d := stand().duplicate(true)
	if d.w[i] == "" or (not k.is_empty() and int(k.w) == i):
		return
	main._give(s, d.w[i], 1)
	d.w[i] = ""
	_merken(d)


func _merken(d: Dictionary) -> void:
	main.prog["laden"] = d
	main.sync_prog.rpc(main.prog)


func _host(delta: float) -> void:
	if not k.is_empty():
		k.seit = float(k.seit) + delta
		if k.seit > WARTET_S:
			_ende("weg", WEG_SATZ.pick_random())
		return
	var voll: Array = range(3).filter(func(i): return stand().w[i] != "")
	if voll.is_empty():
		return
	pause -= delta
	if pause <= 0.0 and main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(main._flat(node.global_position)) < 55.0):
		kommen(randi() % KUNDE.size(), voll.pick_random())


func kommen(art: int, platz: int) -> void:
	k = {"t": art, "w": platz, "f": START * randf_range(0.9, 1.15), "ged": randi_range(1, 4), "letzt": false, "witz": false, "satz": "", "seit": 0.0}
	k.satz = HALLO[art] % gebot()
	_zeigen("")


func _zeigen(ton: String) -> void:
	var o := k.duplicate()
	o.erase("ged")
	kunde_fx.rpc(o, ton)


@rpc("any_peer", "call_local", "reliable")
func req_handeln(was: String) -> void:
	if multiplayer.is_server() and not k.is_empty() and da(main._sender(), 9.0):
		handeln(main._sender(), was)


func handeln(s: int, was: String) -> void:
	match was:
		"ja":
			var it: String = stand().w[k.w]
			var m := roundf(wert(it, k.f))
			var d := stand().duplicate(true)
			d.w[k.w] = ""
			d.n = int(d.n) + 1
			if float(k.f) > float(d.get("best", ["", "", 0.0])[2]):
				d["best"] = [main._pname(s), it, k.f]
			main.money += m
			main._send_team(0, "%s verkauft im Laden: %s für %s!" % [main._pname(s), main.ITEMS[it].name, main.fmt(m)])
			_ende("ja", KAUF.pick_random())
			_merken(d)
		"nein":
			_ende("weg", WEG_SATZ.pick_random())
		"mehr":
			if k.letzt:
				_ende("weg", WEG_SATZ.pick_random())
				return
			k.ged = int(k.ged) - 1
			if k.ged <= 0:
				k.letzt = true
				k.satz = LETZT.pick_random() % gebot()
			else:
				k.f = minf(DECKEL, float(k.f) * randf_range(1.12, 1.26))
				k.satz = MEHR_JA.pick_random() % gebot()
			_zeigen("coin")
		"witz":
			if k.witz:
				return
			k.witz = true
			var gut := randf() < 0.6
			if gut:
				k.ged = int(k.ged) + 1
				k.letzt = false
				k.f = minf(DECKEL, float(k.f) * 1.12)
			k.satz = "%s\n%s" % [WITZE.pick_random(), (WITZ_GUT if gut else WITZ_NAJA).pick_random() % gebot()]
			_zeigen("kicher" if gut else "plumps")


func _ende(wie: String, satz: String) -> void:
	weg_fx.rpc(wie, satz, stand().w[k.w] if wie == "ja" else "")
	k = {}
	pause = randf_range(45.0, 100.0)


# ---------------------------------------------------------------- Zu sehen bei allen

@rpc("authority", "call_local", "reliable")
func kunde_fx(o: Dictionary, ton: String) -> void:
	if not multiplayer.is_server():
		k = o
	if headless or node == null:
		return
	if ton != "":
		main.play_sfx(ton, welt(STEHT + Vector3(0, 1.5, 0)))
	else:
		main.play_sfx("klingel", welt(Vector3(1.55, 2.0, -0.5)), -4.0)
	if fk.ort_auf == self and main.overlay_kind == "ort7":
		main.open_overlay("ort7")


## Wer dazukommt, sieht den Kunden auch, der gerade handelt
func fuer_neue(id: int) -> void:
	if not k.is_empty():
		kunde_fx.rpc_id(id, k, "")


@rpc("authority", "call_local", "reliable")
func weg_fx(wie: String, satz: String, it: String) -> void:
	if not multiplayer.is_server():
		k = {}
	if headless or node == null:
		return
	if kn:
		kb.text = satz
		kb.visible = true
		geht = 0.0
		weg_i = 1
		if it != "":
			main.item_modell(traegt, it, 0.7)
			traegt.visible = true
			main.chips(kn.global_position + Vector3(0, 1.4, 0), Color(1, 0.85, 0.3), 16)
	main.play_sfx("kasse" if wie == "ja" else "wusch", welt(STEHT))
	if fk.ort_auf == self and main.overlay_kind == "ort7":
		main.open_overlay("")


# ---------------------------------------------------------------- Bauen

func _ort() -> void:
	fk.teil(node, LGLB, "LadenHaus", Vector3.ZERO)
	fk.teil(node, LGLB, "LadenMarkise", Vector3.ZERO)
	schild("KLEINER LADEN", Vector3(0, 3.0, -0.885), 62)
	for i in 3:
		fk.teil(node, LGLB, "LadenTeller", TELLER[i], 0.0, 0.9)
		var pr: Node3D = fk.teil(node, LGLB, "LadenPreis", TELLER[i] + Vector3(0, 0, -0.38))
		var l: Label3D = fk.schild(pr, "", Vector3(0, 0.1, -0.018), 20, Color(0.28, 0.16, 0.07))
		l.visibility_range_end = 14.0
		var mi := MeshInstance3D.new()
		mi.position = TELLER[i] + Vector3(0, 0.09, 0.08)
		mi.rotation.y = 0.35
		node.add_child(mi)
		waren.append([mi, l, pr])
	fk.kollision(node, [[Vector3(5.0, 3.6, 2.7), Vector3(0, 1.8, 0.8)], [Vector3(2.8, 0.75, 0.4), Vector3(-0.75, 0.4, -0.7)]])
	laterne(Vector3(0.95, 2.35, -0.75), 5.0)


func _takt(delta: float) -> void:
	if headless:
		return
	var w: Array = stand().w
	if str(w) != gebaut:
		gebaut = str(w)
		for i in 3:
			waren[i][0].visible = w[i] != ""
			waren[i][2].visible = w[i] != ""
			if w[i] != "":
				main.item_modell(waren[i][0], w[i], 0.85)
				waren[i][1].text = main.fmt(wert(w[i], 1.0))
	_kunde(delta)


## Der Kunde kommt hinter dem Haus hervor, bleibt vor dem Fenster stehen und geht denselben Weg zurück
func _kunde(delta: float) -> void:
	if kn == null:
		if k.is_empty():
			return
		kn = Node3D.new()
		node.add_child(kn)
		main.laufregel.dazu(kn, 1.4)
		km = fk.teil(kn, "kunden", "Kunde%d" % int(k.t), Vector3.ZERO)
		km_beine = FIGUREN.mit_beinen(km, "Kunde%d" % int(k.t))
		kb = fk.blase(kn, 2.75)
		traegt = MeshInstance3D.new()
		traegt.position = Vector3(0, 0.85, -0.55)
		traegt.visible = false
		kn.add_child(traegt)
		kn.position = WEG[0]
		weg_i = 1
		geht = -1.0
	var ziel: Vector3 = WEG[weg_i]
	var v := ziel - kn.position
	if v.length() > 0.06:
		kn.position += v.normalized() * minf(v.length(), delta * 1.9)
		kn.rotation.y = lerp_angle(kn.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 8.0))
		km.position.y = absf(sin(t() * 8.0)) * 0.05
		km.rotation.z = sin(t() * 8.0) * 0.04
		FIGUREN.schritt(km_beine, t() * 8.0, 0.65)
		return
	FIGUREN.schritt(km_beine, 0.0, 0.0)
	if geht < 0.0:
		if weg_i < 2:
			weg_i += 1
			return
		var lp = main.local_player
		var nah_: bool = lp and lp.global_position.distance_to(kn.global_position) < 4.0
		var y: float = main._yaw_to(kn.global_position, lp.global_position) - node.global_rotation.y if nah_ else PI
		kn.rotation.y = lerp_angle(kn.rotation.y, y, minf(1.0, delta * 5.0))
		km.position.y = 0.0
		km.rotation.z = sin(t() * 1.4) * 0.02
		kb.visible = nah_ and main.overlay_kind == ""
		if nah_ and not k.is_empty():
			kb.text = str(k.satz)
	elif weg_i > 0:
		weg_i -= 1
	else:
		kn.queue_free()
		kn = null


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	if headless or node == null or not fk.nah(node, 7.0):
		return []
	if kn and geht < 0.0 and not k.is_empty() and weg_i == 2 and fk.schaut(kn.global_position + Vector3(0, 1.3, 0), 3.6, 0.86):
		return ["kunde", 0]
	if fk.schaut(welt(Vector3(-0.75, 1.3, -0.4)), 4.0, 0.8):
		return ["fenster", 0]
	return []


func prompt(z: Array) -> String:
	if z[0] == "kunde":
		return "[E] Mit %s handeln" % KUNDE[int(k.t)]
	return "[E] Etwas Selbstgebautes ins Fenster stellen" if "" in stand().w else "[E] Ins Schaufenster schauen"


func use(_z: Array) -> void:
	auf()


func fuellen() -> void:
	if not k.is_empty():
		var it: String = stand().w[k.w]
		kopf(tr(KUNDE[int(k.t)]).to_upper(), "item_" + it, "Handeln, aber freundlich.")
		absatz("[center]%s[/center]" % str(k.satz), 24)
		var info: String = "Das ist das letzte Angebot." if k.letzt else "Hier geht noch etwas. Vielleicht."
		main.guistil.kachel(main.overlay_body, "item_" + it, main.guistil.GOLD, "%s: %s" % [tr(main.ITEMS[it].name), gebot()], info,
			[["Abgemacht!", true, func(): req_handeln.rpc_id(1, "ja")], ["Mehr verlangen", true, func(): req_handeln.rpc_id(1, "mehr")],
			["Einen Witz erzählen", not k.witz, func(): req_handeln.rpc_id(1, "witz")], ["Lieber behalten", true, func(): req_handeln.rpc_id(1, "nein")]], "card_max")
		return
	kopf("KLEINER LADEN", "item_stuhl", "Stell etwas ins Fenster. Bald bleibt jemand stehen und macht ein Angebot.")
	var w: Array = stand().w
	var ra: GridContainer = main.guistil.raster(main.overlay_body)
	for i in 3:
		if w[i] != "":
			main.guistil.kachel(ra, "item_" + w[i], main.guistil.GOLD, main.ITEMS[w[i]].name, "Steht im Fenster.", [["Zurücknehmen", true, func(): _dann(func(): req_zurueck.rpc_id(1, i))]])
	var platz := "" in w
	var da_ := 0
	for it in DINGE:
		var n: int = main.hat(main._my_id(), it)
		if n > 0:
			da_ += 1
			main.guistil.kachel(ra, "item_" + it, Color(0.95, 0.75, 0.45), main.ITEMS[it].name, "Davon hast du %d." % n, [["Ins Fenster stellen", platz, func(): _dann(func(): req_stellen.rpc_id(1, it))]])
	if da_ == 0:
		absatz("Du hast gerade nichts Selbstgebautes dabei. In der Schreinerei baust du Stühle, Tische und vieles mehr.", 20)
	var b: Array = stand().get("best", [])
	if b.size() == 3:
		absatz(tr("Bester Handel: %s mit %s, %d %% vom normalen Preis.") % [b[0], tr(main.ITEMS[b[1]].name), int(float(b[2]) * 100.0)])


func _dann(tun: Callable) -> void:
	tun.call()
	await get_tree().create_timer(0.25).timeout
	if fk.ort_auf == self and main.overlay_kind == "ort7":
		main.open_overlay("ort7")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("laden")
	var war := [main.money, main.inv.get(1, {}).duplicate(), pause]
	main.prog.erase("laden")
	main.inv[1] = {"stuhl": 2, "holzkiste": 1, "fass": 1}
	if not stellen(1, "stuhl") or not stellen(1, "stuhl") or stellen(1, "stuhl") or not stellen(1, "fass") or stellen(1, "holzkiste") or stand().w != ["stuhl", "stuhl", "fass"]:
		f.append("laden Fenster %s" % str(stand().w))
	zurueck(1, 2)
	if main.hat(1, "fass") != 1 or stand().w[2] != "":
		f.append("laden zurücknehmen")
	main.money = 0.0
	kommen(0, 0)
	k.ged = 2
	var vor := float(k.f)
	handeln(1, "mehr")
	var nach := float(k.f)
	handeln(1, "mehr")
	if nach <= vor or not k.letzt or float(k.f) != nach:
		f.append("laden handeln %.2f %.2f" % [vor, nach])
	zurueck(1, 0)
	if stand().w[0] != "stuhl":
		f.append("laden Ware weg, während der Kunde da ist")
	handeln(1, "ja")
	if not k.is_empty() or main.money < 1.0 or stand().w[0] != "" or int(stand().n) != 1:
		f.append("laden verkaufen %.1f" % main.money)
	kommen(3, 1)
	k.letzt = true
	handeln(1, "mehr")
	if not k.is_empty() or stand().w[1] != "stuhl":
		f.append("laden zu gierig")
	kommen(3, 1)
	for i in 40:
		k.witz = false
		handeln(1, "witz")
	if float(k.f) > DECKEL + 0.001:
		f.append("laden Deckel %.2f" % float(k.f))
	k = {}
	if kn:
		kn.queue_free()
		kn = null
	main.money = war[0]
	main.inv[1] = war[1]
	pause = war[2]
	if alt == null:
		main.prog.erase("laden")
	else:
		main.prog["laden"] = alt
	return f


func posen() -> void:
	var voll := func():
		main.prog["laden"] = {"w": ["pferd", "stuhl", "glaterne"], "n": 3}
		pause = 9999.0
		if k.is_empty():
			kommen(2, 0)
			await get_tree().create_timer(6.0).timeout
	foto("t170_laden", Vector3(2.4, 0.4, -6.6), Vector3(-0.1, 1.6, 0.0), voll, -0.02)
	foto("t170_laden_handeln", Vector3(1.2, 0.0, -3.4), Vector3(-0.7, 1.3, -1.2), func():
		await voll.call()
		auf(), -0.05)
