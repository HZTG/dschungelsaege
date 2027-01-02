extends "res://freunde217.gd"
## Runde 217: das Wochenend-Fest auf der Fest-Wiese im Wald (Zone 1). Am Samstag und Sonntag nach der echten Uhr des Gastgebers, jeden Tag etwas anderes:
## - "kapi":   Baronin Blubb, ein riesiges Kapi, ist voller Schlamm und will geschrubbt werden. Sie schüttelt sich zwischendurch.
## - "tafel":  Sechs hungrige Affen sitzen am langen Tisch und rufen, was sie wollen. Falsches Essen fliegt zurück.
## - "huhn":   Die Hühner sind ausgebüxt. Fangen und auf dem Arm zum Hühnerhaus tragen.
## Der Host zählt, prüft und schickt den Stand (lage). Ziel wächst mit den Mitspielern, allein geht es auch. Lohn einmal am Tag je Spieler.
## Wochentags schläft auf der Wiese ein Affe, und die Tafel zählt die Tage. Daten: prog.fest217 {tag: echter Tag, bis: Tage bis Samstag, art, wer: {Name: Tag vom letzten Lohn}}

const PLATZ := AABB(Vector3(-6.5, 0.1, -4.5), Vector3(13.0, 3.0, 9.0))
const ARTEN := ["kapi", "tafel", "huhn"]
const NAMEN := {"kapi": "Kapiwaschtag", "tafel": "Affenfestessen", "huhn": "Hühneralarm"}
const WAS := {"kapi": "Baronin Blubb ist voller Schlamm. Schrubbt sie blitzblank!", "tafel": "Die Affen haben Hunger. Bringt jedem genau das, was er ruft!", "huhn": "Alle Hühner sind ausgebüxt. Fangt sie und tragt sie nach Hause!"}
const DAUER := {"kapi": 95.0, "tafel": 105.0, "huhn": 110.0}
const TAFEL := Vector3(0, 0, 3.6)
const WEIT := 32.0
const ESSEN := ["banane", "kokos", "melone"]
const ESSEN_NAME := {"banane": "Banane!", "kokos": "Kokosnuss!", "melone": "Melone!"}
const KORB_X := [-2.4, 0.0, 2.4]
const KAPI_GR := 2.6
## Schlammflecken auf der Baronin: [Ort, Richtung nach außen], in ihren eigenen Maßen (KapiGanz)
const FLECK := [[Vector3(0.62, 0.8, 0.1), Vector3.RIGHT], [Vector3(-0.62, 0.8, 0.1), Vector3.LEFT], [Vector3(0.62, 0.95, 0.62), Vector3.RIGHT], [Vector3(-0.62, 0.95, 0.62), Vector3.LEFT], [Vector3(0.6, 0.95, -0.42), Vector3.RIGHT], [Vector3(-0.6, 0.95, -0.42), Vector3.LEFT],
	[Vector3(0, 0.85, 0.98), Vector3.BACK], [Vector3(0.6, 0.55, 0.4), Vector3.RIGHT], [Vector3(-0.6, 0.55, 0.4), Vector3.LEFT], [Vector3(0.33, 1.05, -1.0), Vector3.RIGHT], [Vector3(-0.33, 1.05, -1.0), Vector3.LEFT], [Vector3(0.6, 0.6, -0.3), Vector3.RIGHT], [Vector3(-0.6, 0.6, -0.3), Vector3.LEFT], [Vector3(0.28, 0.75, 0.98), Vector3.BACK]]
const REIBEN := 3             # so oft schrubben, bis ein Fleck weg ist
const BLUBB := ["Links! Noch weiter links! Aaaah.", "Hinter den Ohren bitte auch, Personal!", "Ist das Seife? Ich dachte, das ist Nachtisch.", "Hihi! Da bin ich kitzlig!", "Nicht so fest! Ich bin von Adel!"]
const SCHUETTEL := "Achtung, ich schüttle mich. Schon passiert."
const FALSCH := ["Das ist kein %s! Das ist eine Beleidigung!", "Ich rief %s! Bist du ein Kellner oder ein Baum?"]
const LECKER := ["Mampf!", "Fünf Sterne!", "Mehr! Nein. Doch!", "Der Koch darf leben!"]
const HUHN_SAGT := ["Ich bin gar kein Huhn!", "Freiheit! Gack!", "Du kriegst mich nie! Oh.", "Ich habe einen Termin!"]
const SCHLAF := ["Weck mich am Samstag.", "Ist schon Wochenende? Nein? Dann gute Nacht.", "Fünf Tage arbeiten? Wer denkt sich so etwas aus?"]

var ph := ""                  # "" wartet, "los" läuft, "ende" Jubel
var art := ""
var rest := 0.0
var ziel := 0
var punkte := 0
var zustand: Array = []       # kapi: wie oft noch schrubben je Fleck, tafel: Wunsch je Affe, huhn: 0 läuft, 1 im Haus, sonst Spieler-Nummer
var traegt := {}              # Spieler -> "banane" / "kokos" / "melone" / "h3"
var saat := 0
var start_uhr := 0.0          # Hühner laufen auf jedem Rechner denselben Weg
var gebaut := ""
var bau_: Node3D
var d := {}                   # Figuren der heutigen Sache
var last := {}                # Spieler -> [Nodes], was er gerade trägt
var tafel_text: Label3D
var acc := 0.0
var schuettel_t := 20.0
var kipp := 0.0
var rede_s := 5.0
var probe_tag := -1           # nur Prüfung und Bilder: Wochentag (0 = Sonntag)
var gemeldet := false


func _init() -> void:
	wild = 1
	radius = 6.0
	nr = 9
	titel = "Festwiese"


func offen() -> bool:
	return alle or int(main.unlocked_zone) >= 2


# ---------------------------------------------------------------- Kalender (Host)

func wochentag() -> int:
	return probe_tag if probe_tag >= 0 else int(Time.get_datetime_dict_from_system().weekday)


static func fest_an(wt: int) -> bool:
	return wt == 0 or wt == 6


## Samstag und Sonntag etwas Verschiedenes, und nächste Woche wieder: drei Sachen, zwei Tage, also wandert es
static func art_von(etag: int) -> String:
	var woche := floori((etag + 5) / 7.0)          # Tag 0 der Uhr war ein Donnerstag, hier fängt die Woche am Samstag an
	return ARTEN[posmod(woche * 2 + (1 if posmod(etag + 4, 7) == 0 else 0), ARTEN.size())]


func st() -> Dictionary:
	var x = main.prog.get("fest217", {})
	return x if x is Dictionary else {}


## Wie viele Tage bis Samstag (0 = heute ist Fest), so wie der Host es sagt
func tage_bis() -> int:
	return int(st().get("bis", 3))


func fest() -> bool:
	return tage_bis() == 0


func _kalender() -> void:
	var __a := Time.get_ticks_usec()
	_x__kalender()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  wochenende._kalender"] = int(main.mt_log.get("  wochenende._kalender", 0)) + __k


func _x__kalender() -> void:
	var wt := wochentag()
	var bis := 0 if fest_an(wt) else 6 - wt
	var et: int = main.echter_tag()
	if int(st().get("bis", -1)) == bis and int(st().get("tag", -1)) == et:
		return
	var alt := st()
	main.prog["fest217"] = {"tag": et, "bis": bis, "art": art_von(et), "wer": alt.get("wer", {})}
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "FestWiese217"
	node.visible = false
	main.add_child(node)
	ding("WoTafel", node, TAFEL)
	fk.kollision(node, [[Vector3(2.9, 2.7, 0.3), TAFEL + Vector3(0, 1.35, 0)]])
	fk.schild(node, "FESTWIESE", TAFEL + Vector3(0, 2.24, -0.115), 34, Color(0.75, 0.2, 0.15))
	tafel_text = fk.schild(node, "", TAFEL + Vector3(0, 1.6, -0.115), 36, Color(0.25, 0.15, 0.08))
	tafel_text.width = 560.0
	tafel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Was heute auf der Wiese steht, gebaut wird es nur in der Nähe
func _aufbau() -> void:
	var __a := Time.get_ticks_usec()
	_x__aufbau()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  wochenende._aufbau"] = int(main.mt_log.get("  wochenende._aufbau", 0)) + __k


func _x__aufbau() -> void:
	var soll := ""
	if node.visible and ich_ab(node.global_position) < 90.0:
		soll = str(st().get("art", "kapi")) if fest() else "ruhe"
	if soll == gebaut:
		return
	gebaut = soll
	if bau_:
		bau_.queue_free()
		bau_ = null
	d = {}
	if soll == "":
		return
	bau_ = Node3D.new()
	node.add_child(bau_)
	match soll:
		"ruhe":
			d["schlaf"] = FIG.bauen(main, bau_, "affe", Vector3(1.9, 0.28, 2.5), 0.6)
			d.schlaf.n.rotation.x = -1.35
			d.schlaf.n.scale = Vector3.ONE * 0.9
		"kapi":
			d["kapi"] = Node3D.new()
			bau_.add_child(d.kapi)
			d.kapi.rotation.y = PI / 2
			fk.teil(d.kapi, "tierhof", "KapiGanz", Vector3.ZERO, 0.0, KAPI_GR)
			d["fleck"] = []
			for e in FLECK:
				var m := ding("WoSchlamm", d.kapi, e[0] * KAPI_GR, 1.15)
				var hin: Vector3 = e[1]
				m.rotation.y = atan2(-hin.x, -hin.z)
				d.fleck.append(m)
			fk.kollision(bau_, [[Vector3(5.6, 3.6, 3.1), Vector3(0, 1.8, 0)]])
			ding("WoKorb", bau_, Vector3(4.6, 0, 2.6))
			for k in 3:
				ding("WoSchaum", bau_, Vector3(4.6 + 0.2 * k, 0.62 + 0.1 * k, 2.5 + 0.15 * k), 0.8)
			d["buerste"] = ding("WoBuerste", bau_, Vector3(4.2, 0.9, 2.6))
			d.buerste.rotation.z = 0.35
		"tafel":
			ding("WoTisch", bau_, Vector3(0, 0, -1.6)).rotation.y = PI
			fk.kollision(bau_, [[Vector3(6.4, 1.0, 1.1), Vector3(0, 0.5, -1.6)]])
			d["affen"] = []
			for i in 6:
				var a: Dictionary = FIG.bauen(main, bau_, "affe", Vector3(_sitz(i), 0.5, -2.55), PI)
				a.n.scale = Vector3.ONE * 0.95
				a["froh"] = 0.0
				d.affen.append(a)
			for k in 3:
				var x: float = KORB_X[k]
				ding("WoKorb", bau_, Vector3(x, 0, 1.6)).rotation.y = PI
				for j in 4:
					var fr: MeshInstance3D = fk.teil(bau_, "items", ESSEN[k], Vector3(x + 0.2 * cos(j * 1.6), 0.55, 1.6 + 0.2 * sin(j * 1.6)), j * 1.3, 0.34)
					fr.visibility_range_end = 60.0
				fk.kollision(bau_, [[Vector3(1.1, 0.7, 1.1), Vector3(x, 0.35, 1.6)]])
		"huhn":
			ding("WoHuehnerhaus", bau_, Vector3(-4.6, 0, 0.6)).rotation.y = -PI / 2
			fk.kollision(bau_, [[Vector3(1.6, 2.2, 2.0), Vector3(-4.6, 1.1, 0.6)]])
			d["huehner"] = []
			for i in 14:
				var h := Node3D.new()
				h.visible = false
				bau_.add_child(h)
				var weiss := "Weiss" if i % 2 else ""
				fk.teil(h, "campdeko", "Huhn" + weiss, Vector3.ZERO)
				fk.teil(h, "campdeko", "Huhn%sKopf" % weiss, main.glb_pos("res://models/campdeko.glb", "HuhnKopf"))
				h.scale = Vector3.ONE * 1.25
				d.huehner.append(h)
	_zeigen()


func _sitz(i: int) -> float:
	return 2.65 - i * 1.06


## Den Stand (zustand) in die Bilder übertragen
func _zeigen() -> void:
	if bau_ == null or headless:
		return
	match gebaut:
		"kapi":
			for i in FLECK.size():
				var r: int = zustand[i] if ph == "los" and i < zustand.size() else (0 if ph == "ende" else REIBEN)
				d.fleck[i].visible = r > 0
				d.fleck[i].scale = Vector3.ONE * 1.15 * (0.5 + 0.5 * r / REIBEN)
		"huhn":
			for i in d.huehner.size():
				d.huehner[i].visible = ph != "los" and i < 5 or ph == "los" and i < zustand.size() and int(zustand[i]) == 0
	for i in last.keys():
		if not traegt.has(i) or last[i][0] != traegt[i]:
			for n in last[i][1]:
				if is_instance_valid(n):
					n.queue_free()
			last.erase(i)
			if fk.team.quatsch.tun.get(i, {}).get("dauer", 0.0) == 1e8 and not traegt.has(i):
				fk.team.quatsch.tun.erase(i)
	for i in traegt:
		var p = main._player(i)
		if last.has(i) or p == null:
			continue
		var was: String = traegt[i]
		var ns := []
		for eltern in [p.model] + ([p.cam] if i == ich_id() and p.first_person else []):
			var n := Node3D.new()
			eltern.add_child(n)
			n.position = Vector3(0, 0.95 if was.begins_with("h") else 1.0, -0.5) if eltern == p.model else Vector3(0.42, -0.42, -0.95)
			if was.begins_with("h"):
				var weiss := "Weiss" if int(was.substr(1)) % 2 else ""
				fk.teil(n, "campdeko", "Huhn" + weiss, Vector3.ZERO)
				fk.teil(n, "campdeko", "Huhn%sKopf" % weiss, main.glb_pos("res://models/campdeko.glb", "HuhnKopf"))
				n.scale = Vector3.ONE * (1.1 if eltern == p.model else 0.6)
			else:
				fk.teil(n, "items", was, Vector3.ZERO, 0.0, 0.5 if eltern == p.model else 0.26)
			ns.append(n)
		last[i] = [was, ns]
		pose_an(i, 1e8, _haelt_fest)


## Vor der Brust, mit beiden Armen
func _haelt_fest(p: Node3D, _t: float) -> void:
	p.arm_l.rotation = Vector3(1.25, 0, 0.25)
	p.arm_r.rotation = Vector3(1.25, 0, -0.25)


## Ort eines Huhns: läuft in Schleifen über die Wiese, immer weg vom Haus. Auf jedem Rechner gleich
func huhn_ort(i: int, t: float) -> Vector3:
	var a := (saat % 97) * 0.13 + i * 2.4
	var v := 0.55 + 0.06 * (i % 4)
	return Vector3(1.2 + 4.6 * sin(t * v + a), 0, -0.6 + 3.2 * sin(t * v * 1.37 + a * 1.7))


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if not laeuft() or not ort_da():
		return
	uhr += delta
	acc -= delta
	if acc < 0.0:
		acc = 1.0
		if multiplayer.is_server():
			_kalender()
			if fest() and not gemeldet and not main.anfangs_ruhe():
				gemeldet = true
				main._send_team(0, "Heute ist Fest auf der Festwiese: %s! Auf der Karte seht ihr, wo." % NAMEN[st().art])
		_aufbau()
		_tafel()
	if ph == "los":
		rest = maxf(0.0, rest - delta)
		if multiplayer.is_server():
			_host(delta)
	if headless or bau_ == null or not hier(70.0):
		return
	_leben(delta)
	schau_zeigen(ph == "los" and hier(WEIT), 640.0, 112.0)


func _tafel() -> void:
	if not fest():
		var n := tage_bis()
		tafel_text.text = tr("Morgen geht es los! Der Affe übt schon.") if n == 1 else tr("Noch %d Tage bis zum Fest. Der Affe wartet im Liegen.") % n
	elif ph == "los":
		tafel_text.text = "%d / %d" % [punkte, ziel]
	else:
		tafel_text.text = tr(NAMEN[st().get("art", "kapi")]) + "\n" + tr(WAS[st().get("art", "kapi")])


func _host(delta: float) -> void:
	for i in traegt.keys():
		if main._player(i) == null:
			_fallen(i)
	if art == "kapi":
		schuettel_t -= delta
		if schuettel_t < 0.0:
			schuettel_t = randf_range(17.0, 24.0)
			var sauber := range(ziel).filter(func(i): return zustand[i] == 0)
			if sauber.size() >= 2 and sauber.size() < ziel - 1:      # schüttelt sich, ein Fleck kommt wieder
				var i: int = sauber.pick_random()
				zustand[i] = 1
				punkte -= 1
				gag_fx.rpc("schuettel", i, 0)
				_senden()
	if punkte >= ziel:
		_schluss(true)
	elif rest <= 0.0:
		_schluss(false)


## Trägt jemand ein Huhn und ist plötzlich weg, läuft es weiter
func _fallen(i: int) -> void:
	var was := str(traegt.get(i, ""))
	traegt.erase(i)
	if was.begins_with("h"):
		zustand[int(was.substr(1))] = 0
	_senden()


func _senden() -> void:
	lage.rpc(ph, art, rest, ziel, punkte, zustand, traegt, saat)


func fuer_neue(id: int) -> void:
	if ph != "":
		lage.rpc_id(id, ph, art, rest, ziel, punkte, zustand, traegt, saat)


@rpc("authority", "call_local", "reliable")
func lage(p_: String, a_: String, r_: float, z_: int, n_: int, zu_: Array, tr_: Dictionary, s_: int) -> void:
	if p_ == "los" and ph != "los":
		start_uhr = uhr - (float(DAUER[a_]) - r_)
	ph = p_
	art = a_
	rest = r_
	ziel = z_
	punkte = n_
	zustand = zu_.duplicate()
	traegt = tr_.duplicate()
	saat = s_
	if ph != "los":
		schau_zeigen(false)
	if tafel_text:
		_tafel()
	_zeigen()


func _wer_da() -> Array:
	return leute(WEIT)


## Host: es geht los
func _start(s: int) -> void:
	art = str(st().get("art", "kapi"))
	var n := clampi(_wer_da().size(), 1, 4)
	ph = ""                    # lage() stellt die Hühner-Uhr
	punkte = 0
	traegt = {}
	zustand = []
	schuettel_t = 20.0
	match art:
		"kapi":
			ziel = mini(FLECK.size(), 6 + 2 * n)
			for i in FLECK.size():
				zustand.append(REIBEN if i < ziel else 0)
		"tafel":
			ziel = 5 + 4 * n
			for i in 6:
				zustand.append(randi() % 3)
		"huhn":
			ziel = 3 + 3 * n if n > 1 else 5
			ziel = mini(ziel, 14)
			for i in ziel:
				zustand.append(0)
	lage.rpc("los", art, float(DAUER[art]), ziel, 0, zustand, {}, randi() % 10000)
	gag_fx.rpc("start", 0, s)
	main._send_team(0, "%s hat das Fest eröffnet: %s!" % [main._pname(s), NAMEN[art]])


func _schluss(gut: bool) -> void:
	var wer: Dictionary = st().get_or_add("wer", {})
	if gut:
		for p in _wer_da():
			var nm: String = main._pname(p.peer_id)
			if int(wer.get(nm, -1)) == int(st().tag):
				main._tell(p.peer_id, "Noch einmal geschafft! Den Lohn gibt es einmal am Tag, den Applaus immer.")
				continue
			wer[nm] = int(st().tag)
			var g: float = fk.preis(14.0)
			main.money += g
			var sache: String = {"kapi": "honig", "tafel": "banane", "huhn": "kokos"}[art]
			main._give(p.peer_id, sache, 3)
			main._tell(p.peer_id, "Fest geschafft! +%s Geld, %d %s" % [main.fmt(g), 3, main.sache(sache, 3)])
		main._send_team(0, "")   # erst jetzt ist aller Lohn in der Kasse
	lage.rpc("ende", art, 0.0, ziel, punkte, zustand, {}, saat)
	gag_fx.rpc("gut" if gut else "knapp", punkte, 0)
	in_sek(9.0, func():
		if ph == "ende":
			lage.rpc("", art, 0.0, 0, 0, [], {}, saat))


# ---------------------------------------------------------------- [E]

func _nah_dran(p: Vector3, l: Vector3, r: float) -> bool:
	return main._flat(p).distance_to(main._flat(wo(l))) < r


func _fleck_ort(i: int) -> Vector3:
	return Basis(Vector3.UP, PI / 2) * (FLECK[i][0] * KAPI_GR)


func target(p: Vector3) -> Array:
	if not node.visible or bau_ == null or not hier(14.0):
		return []
	if ph == "los":
		var me := ich_id()
		var hat := str(traegt.get(me, ""))
		match art:
			"kapi":
				var best := -1
				var bl := 0.6
				for i in ziel:
					if zustand[i] > 0 and _nah_dran(p, _fleck_ort(i), 3.0):
						var b: float = main.interact.blick(wo(_fleck_ort(i)), self)
						if b > bl:
							bl = b
							best = i
				if best >= 0:
					return ["wisch", best]
			"tafel":
				if hat != "":
					for i in 6:
						if _nah_dran(p, Vector3(_sitz(i), 0, -1.6), 1.7) and fk.schaut(wo(Vector3(_sitz(i), 1.2, -2.4)), 3.4, 0.86):
							return ["gib", i]
				for k in 3:
					if hat != ESSEN[k] and _nah_dran(p, Vector3(KORB_X[k], 0, 1.6), 1.9) and fk.schaut(wo(Vector3(KORB_X[k], 0.7, 1.6)), 2.2, 0.72):
						return ["korb", k]
			"huhn":
				if hat.begins_with("h"):
					return ["haus", 0] if _nah_dran(p, Vector3(-3.2, 0, 0.6), 2.2) else []
				for i in zustand.size():
					if int(zustand[i]) == 0 and _nah_dran(p, huhn_ort(i, uhr - start_uhr), 1.9):
						return ["fang", i]
		return []
	if ph == "" and fk.schaut(wo(TAFEL + Vector3(0, 1.6, 0)), 4.6, 0.7) and node.to_local(p).z < TAFEL.z:
		return ["start" if fest() else "warte"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"start": return "[E] Das Fest eröffnen"
		"warte": return "[E] Den Affen fragen, wann es losgeht"
		"wisch": return "[E] Schrubben!"
		"gib": return "[E] Dem Affen geben"
		"korb": return "[E] %s nehmen" % tr(["Banane", "Kokosnuss", "Melone"][t[1]])
		"fang": return "[E] Huhn fangen"
		"haus": return "[E] Ab ins Hühnerhaus!"
	return ""


func use(t: Array) -> void:
	if t[0] == "warte":
		if d.has("schlaf"):
			sagt(d.schlaf, 1.5, tr(SCHLAF.pick_random()), 3.4)
			ton("schnatter", node.global_position, -6.0, 0.7)
		return
	req_fest.rpc_id(1, t[0], int(t[1]) if t.size() > 1 else 0)


## Host: prüft Nähe, Tempo und ob es überhaupt gerade geht
@rpc("any_peer", "call_local", "reliable")
func req_fest(was: String, i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not node.visible or not fest() or not darf(s, node.global_position, 16.0, 260):
		return
	var o: Vector3 = main._player(s).global_position
	var hat := str(traegt.get(s, ""))
	if was == "start":
		if ph == "":
			_start(s)
		return
	if ph != "los":
		return
	match [art, was]:
		["kapi", "wisch"]:
			if i < 0 or i >= ziel or zustand[i] <= 0 or not _nah_dran(o, _fleck_ort(i), 4.5):
				return
			zustand[i] -= 1
			punkte += int(zustand[i] == 0)
			gag_fx.rpc("wisch", i, s)
		["tafel", "korb"]:
			if i < 0 or i > 2 or not _nah_dran(o, Vector3(KORB_X[i], 0, 1.6), 3.2):
				return
			traegt[s] = ESSEN[i]
			gag_fx.rpc("korb", i, s)
		["tafel", "gib"]:
			if i < 0 or i > 5 or hat == "" or not _nah_dran(o, Vector3(_sitz(i), 0, -1.6), 3.4):
				return
			traegt.erase(s)
			if hat == ESSEN[zustand[i]]:
				punkte += 1
				zustand[i] = posmod(int(zustand[i]) + randi_range(1, 2), 3)
				gag_fx.rpc("lecker", i, s)
			else:
				gag_fx.rpc("falsch", i, s)
		["huhn", "fang"]:
			if i < 0 or i >= zustand.size() or int(zustand[i]) != 0 or hat != "" or not _nah_dran(o, huhn_ort(i, uhr - start_uhr), 4.0):
				return
			zustand[i] = s
			traegt[s] = "h%d" % i
			gag_fx.rpc("fang", i, s)
		["huhn", "haus"]:
			if not hat.begins_with("h") or not _nah_dran(o, Vector3(-3.2, 0, 0.6), 3.6):
				return
			traegt.erase(s)
			zustand[int(hat.substr(1))] = -1
			punkte += 1
			gag_fx.rpc("haus", int(hat.substr(1)), s)
		_:
			return
	_senden()


# ---------------------------------------------------------------- Bild und Ton

@rpc("authority", "call_local", "reliable")
func gag_fx(was: String, i: int, s: int) -> void:
	if headless or bau_ == null or not hier(70.0):
		return
	var p = main._player(s)
	var o: Vector3 = p.global_position if p else node.global_position
	match was:
		"start":
			ton("fanfare", node.global_position, -2.0)
			main.show_banner(tr(NAMEN[art]).to_upper(), WAS[art])
			main.confetti_at(wo(Vector3(0, 3.0, 0)))
		"wisch":
			var so := wo(_fleck_ort(i))
			var m := ding("WoSchaum", bau_, node.to_local(so), 1.0)
			plopp(m, randf_range(0.8, 1.3), 0.25)
			fort(m, 1.2)
			ton("blubber", so, -2.0, randf_range(1.0, 1.5))
			main.chips(so, Color(0.9, 0.97, 1.0), 8)
			kipp = 0.35
			if p:
				pose_an(s, 0.5, func(q: Node3D, t: float):
					q.arm_r.rotation = Vector3(1.7 + 0.5 * sin(t * 30.0), 0, 0.2)
					q.arm_l.rotation = Vector3(1.7 - 0.5 * sin(t * 30.0), 0, -0.2))
			if zustand.size() > i and punkte % 3 == 1:
				_kapi_sagt(BLUBB[(i + punkte) % BLUBB.size()])
		"schuettel":
			kipp = 1.4
			_kapi_sagt(SCHUETTEL)
			ton("kapi", node.global_position, 2.0, 0.7)
			ton("platsch", node.global_position, 0.0, 0.8)
			for k in 5:
				main.chips(wo(Vector3(randf_range(-3, 3), 2.0, randf_range(-2, 2))), Color(0.36, 0.24, 0.14), 14)
		"korb":
			ton("pop", o, -4.0, 1.1)
		"lecker", "falsch":
			if d.has("affen"):
				var a: Dictionary = d.affen[i % 6]
				a.froh = 1.4 if was == "lecker" else 0.0
				if was == "lecker":
					sagt(a, 1.45, tr(LECKER.pick_random()), 1.3)
					ton("kicher", a.n.global_position, -3.0, 1.2)
					main.chips(a.n.global_position + Vector3(0, 0.9, 0), Color(1, 0.85, 0.35), 10)
				else:
					sagt(a, 1.45, tr(FALSCH.pick_random()) % tr(ESSEN_NAME[ESSEN[zustand[i % 6]]]).trim_suffix("!"), 2.2)
					ton("schnatter", a.n.global_position, 0.0, 0.8)
					var w := Node3D.new()      # und schon fliegt es zurück an den Kopf
					main.add_child(w)
					fk.teil(w, "items", ESSEN[(zustand[i % 6] + 1) % 3], Vector3.ZERO, 0.0, 0.4)
					bogen(w, a.n.global_position + Vector3(0, 0.9, 0), o + Vector3(0, 1.8, 0), 0.8, 0.5, func():
						main.chips(w.global_position, Color(1, 0.85, 0.4), 16)
						ton("platsch", w.global_position, -2.0, 1.2)
						w.queue_free())
		"fang":
			ton("huhn", o, 0.0, 1.3)
			main.float_text(o + Vector3(0, 1.3, 0) + (-main._flat(p.model.global_basis.z).normalized() if p else Vector3.ZERO), tr(HUHN_SAGT[i % HUHN_SAGT.size()]), Color(1, 0.95, 0.7), 46)
			main.chips(o + Vector3(0, 1.4, 0), Color(0.98, 0.96, 0.9), 14)
		"haus":
			ton("klopf", wo(Vector3(-4, 1, 0.6)), 0.0, 0.8)
			ton("huhn", wo(Vector3(-4, 1, 0.6)), -4.0, 0.8)
			main.chips(wo(Vector3(-3.8, 1.4, 0.6)), Color(0.98, 0.96, 0.9), 18)
		"gut":
			main.show_banner("FEST GESCHAFFT!", {"kapi": "Baronin Blubb glänzt. Sie sucht schon die nächste Pfütze.", "tafel": "Alle Affen sind satt. Bis in vier Minuten.", "huhn": "Alle Hühner sind zu Hause. Jemand hat die Tür offen gelassen."}[art])
			ton("applaus", node.global_position, 0.0)
			ton("fanfare", node.global_position, -2.0, 1.1)
			for k in 3:
				main.confetti_at(wo(Vector3(k * 3 - 3, 3.0, 0)))
		"knapp":
			main.show_banner("KNAPP DANEBEN!", "Das war so gut wie geschafft. Klopft an die Tafel und versucht es gleich noch einmal!")
			ton("kicher", node.global_position, 0.0, 0.8)


func _kapi_sagt(t: String) -> void:
	if d.has("kapi"):
		sagt({"n": d.kapi, "blase": d.get_or_add("kbl", fk.blase(d.kapi, 4.6))}, 4.6, tr(t), 3.0)


func _leben(delta: float) -> void:
	match gebaut:
		"ruhe":
			d.schlaf.k.scale = Vector3.ONE * (1.0 + 0.03 * sin(uhr * 1.7))
			d.schlaf.arm_l.rotation.x = 2.8
			rede_s -= delta
			if rede_s < 0.0:
				rede_s = randf_range(5.0, 8.0)
				if hier(12.0):
					ton("sz_schnarch", d.schlaf.n.global_position, -10.0, 1.4)
		"kapi":
			kipp = maxf(0.0, kipp - delta)
			d.kapi.rotation.z = 0.05 * sin(uhr * 34.0) * minf(1.0, kipp * 2.0)
			d.kapi.scale.y = 1.0 + 0.012 * sin(uhr * 1.6)
			d.kapi.position.y = (0.25 * absf(sin(uhr * 7.0))) if ph == "ende" else 0.0
		"tafel":
			for i in 6:
				var a: Dictionary = d.affen[i]
				a.froh = maxf(0.0, a.froh - delta)
				var wild_: bool = ph == "ende" or a.froh > 0.0
				a.k.position.y = (0.2 if wild_ else 0.05) * absf(sin(uhr * (9.0 if wild_ else 3.0) + i))
				a.arm_l.rotation.x = 2.7 if wild_ else 1.1 + 0.4 * maxf(0.0, sin(uhr * 7.0 + i * 1.3))
				a.arm_r.rotation.x = 2.7 if wild_ else 1.1 + 0.4 * maxf(0.0, -sin(uhr * 7.0 + i * 1.3))
				a.kopf.rotation.y = 0.3 * sin(uhr * 1.1 + i)
				if ph == "los" and a.froh <= 0.0 and i < zustand.size():
					if not a.has("wunsch") or not is_instance_valid(a.wunsch):
						a["wunsch"] = fk.blase(a.n, 1.45)
					var b: Label3D = a.wunsch
					b.text = tr(ESSEN_NAME[ESSEN[zustand[i]]])
					b.visible = not (a.has("blase") and a.blase.visible)
				elif a.has("wunsch") and is_instance_valid(a.wunsch):
					a.wunsch.visible = false
		"huhn":
			var t := uhr - start_uhr
			for i in d.huehner.size():
				var h: Node3D = d.huehner[i]
				if not h.visible:
					continue
				var o := huhn_ort(i, t)
				var ri := huhn_ort(i, t + 0.1) - o
				h.position = o + Vector3(0, 0.12 * absf(sin(uhr * 13.0 + i)), 0)
				h.rotation = Vector3(0, atan2(-ri.x, -ri.z), 0.12 * sin(uhr * 13.0 + i))
			rede_s -= delta
			if rede_s < 0.0 and ph == "los":
				rede_s = randf_range(1.5, 3.0)
				ton("huhn", wo(huhn_ort(randi() % 5, t)), -9.0, randf_range(1.0, 1.4))


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	schrift(c, tr(NAMEN.get(art, "")), Vector2(18, 38), 24, Color(1, 0.86, 0.4))
	schrift(c, "%d s" % ceili(rest), Vector2(18, 38), 24, Color(1, 0.5, 0.35) if rest < 15.0 else Color(1, 0.95, 0.82), g.x - 36.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var r := Rect2(18, 54, g.x - 36.0, 18)
	c.draw_rect(r, Color(0.08, 0.05, 0.03))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * punkte / maxf(1.0, ziel), r.size.y)), Color(0.45, 0.8, 0.3))
	var hat := str(traegt.get(ich_id(), ""))
	var satz: String = {"kapi": "Such die Schlammflecken rund um die Baronin.", "tafel": "Hol etwas aus einem Korb und bring es dem Affen, der es ruft.", "huhn": "Lauf einem Huhn hinterher und greif zu."}.get(art, "")
	if hat.begins_with("h"):
		satz = "Du trägst ein Huhn. Bring es zum roten Hühnerhaus!"
	elif hat != "":
		satz = "Du trägst etwas zu essen. Wer hat danach gerufen?"
	schrift(c, "%d / %d   %s" % [punkte, ziel, tr(satz)], Vector2(18, 98), 17, Color(1, 0.95, 0.82), g.x - 36.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var vor := {}
	for t in range(20000, 20070):
		var wt := posmod(t + 4, 7)
		if fest_an(wt):
			vor[t] = art_von(t)
			if wt == 0 and vor.get(t - 1, "") == art_von(t):
				f.append("wochenende: Samstag und Sonntag gleich")
	for a in ARTEN:
		if not a in vor.values():
			f.append("wochenende: %s kommt nie" % a)
	var alt := [node.visible, node.position, main.local_player.global_position, main.unlocked_zone, main.prog.get("fest217"), main.money, main.inv.duplicate(true), node.rotation]
	main.unlocked_zone = maxi(2, alt[3])
	if suche(1, radius).is_empty():
		f.append("wochenende: kein Platz in Zone 1")
	node.visible = true
	main.local_player.global_position = node.global_position + Vector3(0, 0.2, 0)
	var me := ich_id()
	for a in ARTEN:
		main.prog["fest217"] = {"tag": 100, "bis": 0, "art": a, "wer": {}}
		ph = ""
		ms.clear()
		req_fest("start", 0)
		if ph != "los" or ziel < 5:
			f.append("wochenende %s startet nicht" % a)
			continue
		var geld: float = main.money
		var n := 0
		while punkte < ziel and n < 200:
			n += 1
			ms.clear()
			match a:
				"kapi":
					var i := range(ziel).filter(func(k): return zustand[k] > 0)[0] as int
					main.local_player.global_position = wo(_fleck_ort(i) * Vector3(1.2, 0, 1.2))
					req_fest("wisch", i)
				"tafel":
					var i := n % 6
					main.local_player.global_position = wo(Vector3(KORB_X[zustand[i]], 0, 0.8))
					req_fest("korb", zustand[i])
					ms.clear()
					main.local_player.global_position = wo(Vector3(_sitz(i), 0, -0.6))
					req_fest("gib", i)
				"huhn":
					var i := zustand.find(0)
					main.local_player.global_position = wo(huhn_ort(i, uhr - start_uhr))
					req_fest("fang", i)
					ms.clear()
					main.local_player.global_position = wo(Vector3(-3.0, 0, 0.6))
					req_fest("haus", 0)
		_host(0.0)
		if ph != "ende" or main.money <= geld or not traegt.is_empty():
			f.append("wochenende %s endet nicht (%d von %d)" % [a, punkte, ziel])
		geld = main.money
		ph = ""
		ms.clear()
		req_fest("start", 0)
		punkte = ziel
		_host(0.0)
		if main.money != geld:
			f.append("wochenende %s zahlt zweimal" % a)
	main.prog.fest217["bis"] = 2
	ph = ""
	ms.clear()
	req_fest("start", 0)
	if ph != "":
		f.append("wochenende läuft auch am Mittwoch")
	lage("", "", 0.0, 0, 0, [], {}, 0)
	node.visible = alt[0]
	node.position = alt[1]
	node.rotation = alt[7]
	main.local_player.global_position = alt[2]
	main.unlocked_zone = alt[3]
	main.prog["fest217"] = alt[4]
	if alt[4] == null:
		main.prog.erase("fest217")
	main.money = alt[5]
	main.inv = alt[6]
	return f


func posen() -> void:
	for a in ["ruhe", "kapi", "tafel", "huhn"]:
		main.shot_posen.append(["fest_" + a, func():
			main.unlocked_zone = maxi(3, main.unlocked_zone)
			main.day_time = 0.45
			probe_tag = 3 if a == "ruhe" else 6
			lage("", "", 0.0, 0, 0, [], {}, 0)
			await get_tree().create_timer(2.0).timeout
			main.prog["fest217"] = {"tag": main.echter_tag(), "bis": 3 if a == "ruhe" else 0, "art": a if a != "ruhe" else "kapi", "wer": {}}
			if a == "ruhe":
				main._pose(wo(Vector3(1.6, 0.1, -1.6)), wo(TAFEL + Vector3(0.4, 1.3, 0)), 0.0)
			else:
				main._pose(wo(Vector3(4.6, 0.1, 6.8) if a != "tafel" else Vector3(2.5, 0.1, 3.2)), wo(Vector3(-0.5, 1.4, -0.5)), 0.0)
			await get_tree().create_timer(1.6).timeout
			if a == "ruhe":
				return
			ms.clear()
			_start(ich_id())
			if a == "tafel":
				traegt[ich_id()] = "melone"
			elif a == "huhn":
				traegt[ich_id()] = "h1"
				zustand[1] = ich_id()
			_senden()
			main.show_banner("", "")
			await get_tree().create_timer(3.0).timeout
			if a == "kapi":
				gag_fx("wisch", 0, ich_id())
				gag_fx("wisch", 2, ich_id())
				await get_tree().create_timer(0.3).timeout])
