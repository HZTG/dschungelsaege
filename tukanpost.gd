extends "res://tier216.gd"
## Update 216 Tukan-Post: Paule bringt fertige Nachrichten zu Freunden und vertauscht dabei immer genau ein Wort.
## Verschickt werden nur Nummern (Satz und falsches Wort), so liest jeder die Nachricht in seiner Sprache, und niemand kann Unsinn hineinschreiben.
## Ist kein Freund da, fliegt Paule zu jemandem aus dem Camp und kommt mit einer verdutzten Antwort zurück.

const PLATZ := AABB(Vector3(-0.7, 0, -0.6), Vector3(1.4, 2.8, 1.2))
const RINGE := [27.0]
const STANGE := Vector3(0, 1.4, -0.2)
const BLEIBT_S := 9.0
## [Satz, richtiges Wort, falsche Wörter]
const POST := [
	["Komm schnell zum %s!", "Lagerfeuer", ["Gürteltier", "Käsekuchen", "Kühlschrank"]],
	["Hilf mir bitte mit dem %s!", "Riesenbaum", ["Nudelsalat", "Schnurrbart", "Kartoffelsack"]],
	["Vorsicht, hinter dir ist ein %s!", "Affe", ["Briefkasten", "Pfannkuchen", "Opernsänger"]],
	["Ich habe einen %s gefunden!", "Schatz", ["Schnupfen", "Waschlappen", "Gartenzwerg"]],
	["Du bist der beste %s der Welt!", "Freund", ["Kochlöffel", "Regenwurm", "Teppich"]],
	["Bring bitte eine %s mit!", "Banane", ["Badewanne", "Blaskapelle", "Schubkarre"]],
	["Treffen wir uns an der %s?", "Sägemühle", ["Käsetheke", "Zahnbürste", "Waschmaschine"]],
	["Vielen Dank für deine %s!", "Hilfe", ["Socken", "Gurke", "Frisur"]],
	["Ich kaufe uns eine neue %s!", "Säge", ["Bratwurst", "Dachrinne", "Brille"]],
	["Heute Abend spielt die %s!", "Band", ["Suppe", "Zahnfee", "Bratpfanne"]],
	["Wir brauchen mehr %s!", "Holz", ["Pudding", "Glitzer", "Unterhosen"]],
	["Gute Nacht und schlaf gut im %s!", "Bett", ["Gebüsch", "Backofen", "Briefkasten"]],
]
const LEUTE := ["Opa Ewald", "Bäckerin Berta", "Fischer Fiete"]
const ANTWORT := ["%s fragt: Meinst du das ernst?", "%s sagt: Ich habe extra die gute Hose angezogen!", "%s sagt: Damit kenne ich mich leider gar nicht aus.", "%s lacht immer noch."]

var phase := ""                    # "", "hin", "da", "rueck"
var uhr := 0.0
var dauer := 1.0
var von_id := 0
var an_id := 0                     # Nummer des Freundes oder -1, -2, -3 = LEUTE
var satz := 0
var wort := 0
var start := Vector3.ZERO
var paule := {}
var brief: Node3D
# Fenster
var an_i := 0
var satz_i := 0
var antwort_an := 0                # Antwort direkt bei Paule: geht an diesen Freund


func _init() -> void:
	_init_216("tukanpost")
	titel = "Tukan-Post"


func bauen() -> void:
	node = Node3D.new()
	node.name = "TukanPost"
	main.add_child(node)
	fk.verstecken(self)
	neu("TukanPost")
	fk.kollision(node, [[Vector3(0.75, 1.0, 0.9), Vector3(0, 0.5, 0.15)]])
	fk.schild(node, "TUKAN-POST", Vector3(0, 0.92, -0.145), 30, Color(1, 0.83, 0.35))
	if headless:
		return
	paule = figur("tukan", node, STANGE)
	neu("TukanMuetze", Vector3.ZERO, paule.kopf)
	neu("TukanTasche", Vector3.ZERO, paule.k)
	brief = neu("TukanBrief", Vector3(0, 0.02, -0.62), paule.kopf)
	brief.visible = false


## Freunde, die gerade mitspielen. Alleine: die Leute aus dem Camp. [[Nummer, Name]]
func empfaenger() -> Array:
	var l: Array = main.players_node.get_children().filter(func(p): return p.peer_id != ich_id()).map(func(p): return [p.peer_id, p.player_name])
	return l if not l.is_empty() else range(LEUTE.size()).map(func(i): return [-1 - i, LEUTE[i]])


static func text(s: int, w: int) -> String:
	var p: Array = POST[clampi(s, 0, POST.size() - 1)]
	var wo_: String = p[1] if w < 0 else p[2][clampi(w, 0, p[2].size() - 1)]
	return TranslationServer.translate(p[0]) % TranslationServer.translate(wo_)


func name_von(id: int) -> String:
	return LEUTE[clampi(-id - 1, 0, LEUTE.size() - 1)] if id < 0 else main._pname(id)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_post(an: int, s: int) -> void:
	var wer: int = main._sender()
	if not multiplayer.is_server() or not offen() or s < 0 or s >= POST.size() or an == wer:
		return
	var antwort: bool = phase == "da" and wer == an_id
	if not antwort and (phase != "" or not spieler_nah(wer, 7.0)) or (an < -LEUTE.size() or an == 0 if an <= 0 else main._player(an) == null):
		return
	los_fx.rpc(wer, an, s, randi() % (POST[s][2] as Array).size())


func _host() -> void:
	match phase:
		"hin":
			if uhr >= dauer:
				da_fx.rpc(randi() % ANTWORT.size())
		"da":
			if uhr >= BLEIBT_S:
				rueck_fx.rpc()
		"rueck":
			if uhr >= dauer + 0.3:
				ruhe_fx.rpc()


# ---------------------------------------------------------------- Alle

func _ort() -> Vector3:
	return paule.n.global_position if not paule.is_empty() else wo(STANGE)


## Wo er beim Empfänger landet: schräg vor ihm
func _ziel() -> Vector3:
	var p = main._player(an_id) if an_id > 0 else null
	if an_id > 0 and p:
		return p.global_position + Vector3(-sin(p.yaw), 0, -cos(p.yaw)) * 1.7
	return node.global_position + Vector3(0, 26, 0) + node.global_basis.x * 40.0


@rpc("authority", "call_local", "reliable")
func los_fx(s: int, an: int, nr_: int, w: int) -> void:
	von_id = s
	an_id = an
	satz = nr_
	wort = w
	phase = "hin"
	uhr = 0.0
	start = _ort()
	dauer = clampf(start.distance_to(_ziel()) / 15.0, 2.0, 12.0)
	if headless:
		return
	brief.visible = true
	sagt(paule, 1.2, "Krah! Habe ich mir gemerkt!", 1.8)
	ton("bird", start, 0.0, 0.7)
	if s == ich_id():
		main.notify_local(tr("Paule fliegt los zu %s.") % name_von(an))


@rpc("authority", "call_local", "reliable")
func da_fx(a: int) -> void:
	phase = "da"
	uhr = 0.0
	if headless:
		return
	if an_id < 0:  # aus dem Camp kommt nur die Antwort zurück
		start = _ort()
		if von_id == ich_id():
			main.notify_local(tr("Paule hat ausgerichtet: %s") % text(satz, wort))
			main.notify_local(tr(ANTWORT[a]) % name_von(an_id))
		uhr = BLEIBT_S - 2.0
		return
	brief.visible = false
	var t := text(satz, wort)
	sagt(paule, 1.2, t, BLEIBT_S - 1.0)
	ton("bird", _ort(), 2.0, 0.75)
	main.chips(_ort() + Vector3(0, 0.6, 0), Color(1, 0.95, 0.8), 10)
	if an_id == ich_id():
		main.notify_local(tr("Post von %s: %s") % [main._pname(von_id), t])
	elif von_id == ich_id():
		main.notify_local(tr("Paule hat ausgerichtet: %s") % t)


@rpc("authority", "call_local", "reliable")
func rueck_fx() -> void:
	phase = "rueck"
	uhr = 0.0
	start = _ort()
	dauer = clampf(start.distance_to(wo(STANGE)) / 15.0, 1.5, 12.0)


@rpc("authority", "call_local", "reliable")
func ruhe_fx() -> void:
	phase = ""
	if not paule.is_empty():
		brief.visible = false


func _process(delta: float) -> void:
	if not ort_da():
		return
	uhr += delta
	if multiplayer.is_server():
		_host()
	if headless or paule.is_empty() or phase == "" and not hier(40.0):
		return
	var n: Node3D = paule.n
	if phase in ["hin", "rueck"]:
		var u := clampf(uhr / dauer, 0.0, 1.0)
		var alt := n.global_position
		n.global_position = start.lerp(_ziel() if phase == "hin" else wo(STANGE), smoothstep(0.0, 1.0, u)) + Vector3(0, sin(u * PI) * minf(16.0, 2.0 + dauer * 2.0), 0)
		n.global_position = main.laufregel.gesicht(n.global_position)
		dreht(paule, n.global_position - alt, delta)
		bewegen(paule, delta, 0.0, "flug")
		return
	if phase == "da":
		var p = main._player(an_id) if an_id > 0 else null
		if p:
			var zu: Vector3 = p.global_position - n.global_position
			n.global_rotation.y = lerp_angle(n.global_rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 6.0))
			n.global_position.y = lerpf(n.global_position.y, p.global_position.y, minf(1.0, delta * 8.0))
		bewegen(paule, delta, 0.0, "redet" if uhr < 5.0 else "")
		return
	n.position = STANGE
	n.rotation.y = lerp_angle(n.rotation.y, 0.0, minf(1.0, delta * 5.0))
	bewegen(paule, delta, 0.0, "schlaf" if main.day_time > 0.85 or main.day_time < 0.18 else "")


# ---------------------------------------------------------------- [E] und Fenster

func target(_p: Vector3) -> Array:
	if node == null or not node.visible or headless:
		return []
	if phase == "da" and an_id == ich_id() and fk.schaut(_ort() + Vector3(0, 0.5, 0), 4.0, 0.7):
		return ["antwort"]
	return ["post"] if phase == "" and fk.schaut(wo(Vector3(0, 1.1, 0)), 4.0, 0.8) else []


func prompt(t: Array) -> String:
	return "[E] Paule eine Antwort mitgeben" if t[0] == "antwort" else "[E] Paule eine Nachricht mitgeben"


func use(t: Array) -> void:
	antwort_an = von_id if t[0] == "antwort" else 0
	fk.oeffnen(self, _ort())


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	fk.pakete.kopf("TUKAN-POST", "Paule merkt sich jede Nachricht. Fast jedes Wort jedenfalls.")
	var l := empfaenger()
	if antwort_an != 0 and main._player(antwort_an):
		l = [[antwort_an, main._pname(antwort_an)]]
	an_i = wrapi(an_i, 0, l.size())
	satz_i = wrapi(satz_i, 0, POST.size())
	var v: VBoxContainer = g.blatt(body)
	fk.pakete.wahl(v, "Für:", tr(str(l[an_i][1])) if int(l[an_i][0]) < 0 else main.SPRACHE.verdecken(str(l[an_i][1])), func(d: int): an_i += d)
	fk.pakete.wahl(v, "Nachricht:", text(satz_i, -1), func(d: int): satz_i += d)
	g.knopf(v, "Abschicken", true, func():
		req_post.rpc_id(1, int(l[an_i][0]), satz_i)
		main.open_overlay(""))


func selbsttest() -> Array:
	var f := []
	probe = true
	for s in POST.size():
		for w in 3:
			if text(s, w) == text(s, -1) or "%" in text(s, w):
				f.append("tukanpost: Satz %d stimmt nicht" % s)
	if empfaenger().is_empty():
		f.append("tukanpost: niemand da")
	var alt := [node.visible, main.local_player.global_position]
	node.visible = true
	main.local_player.global_position = node.global_position + Vector3(0, 0.2, 1.5)
	for x in [[-9, 0], [ich_id(), 0], [-1, 99], [0, 0]]:
		req_post(x[0], x[1])
	if phase != "":
		f.append("tukanpost nimmt falsche Post an")
	req_post(-1, 3)
	for k in 4:
		uhr = 99.0
		_host()
	if phase != "" or satz != 3:
		f.append("tukanpost: Paule kommt nicht zurück (%s)" % phase)
	node.visible = alt[0]
	main.local_player.global_position = alt[1]
	probe = false
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	main.shot_posen.append(["tukanpost", func():
		main.day_time = 0.45
		main._pose(wo(Vector3(0.5, 0.3, -3.0)), wo(Vector3(0, 1.0, 0)), 0.0)
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["tukanpost_fenster", func(): await fk.zeig_fenster(self)])
	main.shot_posen.append(["tukanpost_bote", func():
		main.open_overlay("")
		main._pose(wo(Vector3(0.5, 0.3, -6.0)), wo(Vector3(0, 0.3, -12.0)), -0.05)
		los_fx(ich_id(), ich_id(), 2, 1)
		start = _ziel()
		da_fx(0)
		paule.n.global_position = _ziel()
		uhr = 0.0
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["tukanpost_flug", func():
		main._pose(wo(Vector3(0.5, 0.3, -5.0)), wo(Vector3(0, 0.3, 0)), 0.25)
		rueck_fx()
		start = wo(Vector3(-5, 2.0, -3.0))
		dauer = 2.0
		await get_tree().create_timer(0.9).timeout])
