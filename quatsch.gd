extends Node
## Update 161 "Zusammen": Quatsch und gute Taten unter Freunden (Kind von team.gd).
## - [E] auf einen Freund: Handschlag, Huckepack, auf die Schultern steigen, Hut klauen, Frucht werfen, schubsen (am Teich: Platsch!).
##   Streiche, die man eine Weile sieht (Entenkinder, Regenwolke ...): streiche.gd. Etwas schenken: schenken.gd.
## - Jeder schaltet Streiche für sich ab (prog.streich_aus {Name: true}). Der Host prüft Schalter, Abstand und Pause.
## - Zusammenbleiben: Buff "zusammen" (+4 % Kraft, 5 % Chance auf einen Stamm mehr), dazu Sprüche. Bossbäume sind zu viert doppelt so zäh.
## - "Schau mal da!" (Mausrad), Pfeife [U], Freudentanz nach einem Riesen, Sägemehl auf den Schultern.
## Gemerkt wird nur Kleinkram in prog; alles andere (wer trägt wen, wer hat welchen Hut) lebt nur, solange gespielt wird.

const NAH := 22.0              # so nah zählt als zusammen
const REICH := {"hand": 3.2, "huckepack": 3.0, "schultern": 3.0, "hut": 3.0, "werfen": 16.0, "schubs": 3.0}
const PAUSE := {"hand": 5.0, "huckepack": 1.5, "schultern": 1.5, "hut": 6.0, "werfen": 1.5, "schubs": 1.0}
const STREICHE := ["huckepack", "schultern", "hut", "werfen", "schubs"]
const FRUECHTE := ["banane", "kokos", "melone"]
const HUT_ZEIT := 60.0
const TEICH_R := 4.7
const ZUG := 0.85              # Sekunden je Griff beim Handschlag
const GRIFFE := ["Abklatschen", "Faust an Faust", "Ellbogen", "Einmal drehen", "Hüfte an Hüfte", "Verbeugen", "Hochspringen"]
const SITZ := {"huckepack": Vector3(0, 0.55, 0.44), "schultern": Vector3(0, 1.3, 0.2)}
const STAUB_BAEUME := [4, 10, 18]   # so viele Bäume bis zur nächsten Schicht Sägemehl
const PFAHL_PAUSE := 1800.0    # nach 30 Minuten hängt wieder ein Beutel oben
const SPRUECHE := ["Zu zweit geht alles leichter!", "Du links, ich rechts!", "Wer zuletzt fällt, kocht heute.", "Mein Rücken ist dein Rücken.", "Ich halte die Axt, du hältst Ausschau.",
	"Riechst du das? Frisches Holz und wir zwei.", "Zusammen sind wir ein halber Biber.", "Ich hab dir extra den dünnen Baum gelassen.", "Wenn du Holz sagst, sag ich hack.",
	"Mit dir ist sogar Schleppen lustig.", "Bleib da, sonst rede ich mit dem Baum.", "Wir sind das beste Team in diesem Busch!", "Der Baum hat Angst. Vor uns beiden.",
	"Pass auf meine Füße auf, ja?", "Einer hackt, einer staunt. Ich staune gern.", "Hast du auch schon Sägemehl im Ohr?", "Zusammen gähnt es sich auch besser.",
	"Ich zähl bis drei. Ach was, hau drauf!", "Heute schaffen wir den ganzen Wald. Oder die Hälfte.", "Wenn wir fertig sind, gibt es Kokosnuss.", "Dein Hut sitzt schief. Meiner auch.",
	"Freunde hacken synchron!", "Hinter dir! Ach nein, nur ein Busch.", "Ohne dich wäre das hier nur Arbeit."]

var main: Node
var team: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var traegt := {}               # alle: Reiter -> [Träger, Art]
var geklaut := {}              # alle: Opfer -> Dieb
var hut_t := {}                # Host: Opfer -> Sekunden
var tun := {}                  # alle: Spieler -> {art, t, dauer, ...} kleine Vorführung (Handschlag, Tanz, Zeigen, Pfeifen, Zuschauen)
var dinge := {}                # alle: Spieler -> [art, Ding in der Hand]
var bad := {}                  # nur ich: Flug in den Teich {t, von, mitte, raus}
var staub := {}                # Host: Spieler -> gefällte Bäume seit dem Abschütteln
var staub_s := {}              # alle: Spieler -> Schicht 0 bis 3
var letzte := {}               # Host: "Spieler was" -> ms
var nahe := {}                 # Host: Spieler -> Sekunden zusammen
var blasen := {}               # Spieler -> Sprechblase
var takt := 0.0
var takt2 := 0.0
var spruch_t := 40.0
var druck_t := -1.0            # Pfeife gehalten
var sprung_ms := -9999
var streiche: Node             # Update 214: streiche.gd
var pfaehle := {}              # Zone -> {n, b} Pfahl und Beutel


func _init() -> void:
	process_physics_priority = 50  # nach den Figuren: der Reiter sitzt genau auf dem Träger


func _ready() -> void:
	streiche = preload("res://streiche.gd").new()
	streiche.name = "Streiche"
	streiche.main = main
	streiche.fk = fk
	streiche.quatsch = self
	add_child(streiche)


# ================================================================ Schalter

func aus(name: String) -> bool:
	return bool(main.prog.get("streich_aus", {}).get(name, false))


@rpc("any_peer", "call_local", "reliable")
func req_schalter(weg: bool) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var d: Dictionary = main.prog.get("streich_aus", {}).duplicate()
	d[main._pname(s)] = weg
	main.prog["streich_aus"] = d
	if weg:
		_absetzen(s)
		streiche.ab(s)
		if geklaut.has(s):
			hut_fx.rpc(s, 0)
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Streiche sind für dich aus. Niemand klaut dir den Hut." if weg else "Streiche sind für dich an. Viel Spaß!")


@rpc("any_peer", "call_local", "reliable")
func req_griff(stelle: int, g: int) -> void:
	if not multiplayer.is_server() or stelle < 0 or stelle > 2 or g < 0 or g >= GRIFFE.size():
		return
	var h: Array = handschlag().duplicate()
	h[stelle] = g
	main.prog["handschlag"] = h
	main.sync_prog.rpc(main.prog)


func handschlag() -> Array:
	var h: Array = main.prog.get("handschlag", [])
	return h if h.size() == 3 else [0, 4, 6]


# ================================================================ Host: alles, was man mit einem Freund macht

@rpc("any_peer", "call_local", "reliable")
func req_quatsch(was: String, to: int) -> void:
	if multiplayer.is_server():
		quatsch(main._sender(), was, to)


func quatsch(s: int, was: String, to: int) -> bool:
	var a: Node3D = main._player(s)
	if a == null:
		return false
	if was == "runter":
		_absetzen(s)
		return true
	var b: Node3D = main._player(to)
	var lang: bool = streiche.ART.has(was)
	if b == null or s == to or not (REICH.has(was) or lang):
		return false
	var jetzt := Time.get_ticks_msec()
	var key := "%d %s" % [s, was]
	if jetzt - int(letzte.get(key, -99999)) < float(PAUSE.get(was, 3.0)) * 1000.0:
		return false
	if a.global_position.distance_to(b.global_position) > float(REICH.get(was, streiche.REICH)):
		main._tell(s, "%s ist zu weit weg." % main._pname(to))
		return false
	if (lang or was in STREICHE) and aus(main._pname(to)):
		main._tell(s, "%s mag gerade keine Streiche." % main._pname(to))
		return false
	var ok := false
	match was:
		"hand":
			ok = true
			hand_fx.rpc(s, to, handschlag())
			main._stat(s, "handschlag", 1)
			main._stat(to, "handschlag", 1)
			for p in [s, to]:
				fk.buff(p, "handschlag", 300.0)
		"huckepack", "schultern":
			ok = _aufsteigen(s, to, was)
		"hut":
			ok = _hut_klauen(s, to)
		"werfen":
			ok = _werfen(s, to)
		"schubs":
			ok = true
			_schubsen(s, to)
		_:
			ok = streiche.los(s, to, was)
	if ok:
		letzte[key] = jetzt
	return ok


func _schubsen(s: int, to: int) -> void:
	main._stat(s, "schubser", 1)
	var a: Vector3 = main._player(s).global_position
	var b: Vector3 = main._player(to).global_position
	var m: Vector3 = main._flat(main.station_pos.teich)
	if main._flat(b).distance_to(m) < TEICH_R + 3.2 and not traegt.has(to) and not main.funktionen.eis.teich_zu():  # am Ufer: ab ins Wasser
		main._stat(s, "teich", 1)
		_absetzen(to)
		platsch_fx.rpc(to, main._flat(b))
		staub[to] = 0
		staub_fx.rpc(to, 0)
		return
	main.freunde.schubs_fx.rpc(to, a)


func _aufsteigen(s: int, to: int, art: String) -> bool:
	var a = main._player(s)
	var b = main._player(to)
	for r in traegt:  # keine Türme zu dritt und keiner trägt zwei
		if r in [s, to] or int(traegt[r][0]) in [s, to]:
			main._tell(s, "Da sitzt schon jemand.")
			return false
	if a.riding or b.riding or a.squash_t > 0.0 or b.squash_t > 0.0 or main.grossmomente.form(s) != "" or main.grossmomente.form(to) != "":
		main._tell(s, "So geht das gerade nicht. Steigt erst ab.")
		return false
	main._stat(s, "huckepack", 1)
	main._stat(to, "getragen", 1)
	reit_fx.rpc(s, to, art)
	return true


## Reiter steigt ab, oder der Träger schüttelt ihn runter
func _absetzen(s: int) -> void:
	for r in traegt.keys():
		if r == s or int(traegt[r][0]) == s:
			reit_fx.rpc(r, 0, "")


func _hut_klauen(s: int, to: int) -> bool:
	if geklaut.get(s, 0) == to:  # das ist mein eigener Hut: her damit
		hut_fx.rpc(s, 0)
		return true
	if geklaut.has(to):
		main._tell(s, "%s hat gerade gar keinen Hut mehr." % main._pname(to))
		return false
	main._stat(s, "huete", 1)
	hut_t[to] = 0.0
	hut_fx.rpc(to, s)
	main._tell(to, "%s hat deinen Hut geklaut! Lauf hinterher und hol ihn dir zurück." % main._pname(s))
	return true


func _werfen(s: int, to: int) -> bool:
	var iv: Dictionary = main.inv.get(s, {})
	for f in FRUECHTE:
		if int(iv.get(f, 0)) > 0:
			iv[f] = int(iv[f]) - 1
			main._send_inv(s)
			main._stat(s, "wuerfe", 1)
			main._stat(to, "getroffen", 1)
			wurf_fx.rpc(s, to, f)
			return true
	main._tell(s, "Du hast keine Frucht zum Werfen. Banane, Kokosnuss oder Melone geht.")
	return false


## Host, alle halbe Sekunde
func _host_tick(delta: float) -> void:
	for r in traegt.keys():
		var c = main._player(int(traegt[r][0]))
		if main._player(r) == null or c == null or c.riding or c.squash_t > 0.0:
			reit_fx.rpc(r, 0, "")
	for o in geklaut.keys():
		hut_t[o] = float(hut_t.get(o, 0.0)) + delta
		var op = main._player(o)
		var di = main._player(int(geklaut[o]))
		if op == null or di == null or float(hut_t[o]) > HUT_ZEIT:
			hut_fx.rpc(o, 0)
		elif float(hut_t[o]) > 3.0 and op.global_position.distance_to(di.global_position) < 1.7:
			main._tell(o, "Erwischt! Der Hut ist wieder deiner.")
			hut_fx.rpc(o, 0)
	_zusammen(delta)
	_beutel_tick()


# ================================================================ Zusammenbleiben lohnt sich

func _zusammen(delta: float) -> void:
	var alle: Array = main.players_node.get_children()
	if alle.size() < 2:
		nahe.clear()
		return
	var paar := []
	for a in alle:
		var bei := false
		for b in alle:
			if a != b and a.global_position.distance_to(b.global_position) < NAH:
				bei = true
				paar = [a.peer_id, b.peer_id]
				break
		var war := float(nahe.get(a.peer_id, 0.0))
		nahe[a.peer_id] = war + delta if bei else 0.0
		if bei:
			main._stat(a.peer_id, "zusammen", delta)
			if war == 0.0 or fmod(war, 15.0) + delta >= 15.0:  # alle 15 Sekunden auffrischen, hält 25
				fk.buff(a.peer_id, "zusammen", 25.0)
	if paar.is_empty():
		return
	spruch_t -= delta
	if spruch_t <= 0.0:
		spruch_t = randf_range(110.0, 200.0)
		spruch_fx.rpc(int(paar[randi() % 2]), randi() % SPRUECHE.size())


## Host, main._after_fall: 5 % Chance auf einen Stamm mehr
func stamm_mehr(peer: int) -> int:
	return 1 if main._srv_buff(peer, "zusammen") and randf() < 0.05 else 0


## Bosse und besondere Bäume werden mit jedem Freund zäher, der gerade dabei ist (main._damage_special teilt den Schaden)
const MEHR := {"boss": 0.5, "nebel": 0.5, "nebelriese": 0.5, "gold": 0.3, "juwel": 0.3, "ent": 0.3, "waechter": 0.5}
const DABEI := 50.0            # so nah muss er dafür sein

func zaeh(typ: String, n: int) -> float:
	var z: float = 1.0 + float(MEHR.get(typ, 0.0)) * (maxi(n, 1) - 1)
	return z * (1.0 + (clampi(n, 1, 4) - 1) / 3.0) if typ in ["boss", "ent", "waechter", "nebelriese"] else z


## Wie viele stehen hier in der Nähe? Mindestens einer
func hier(o: Vector3) -> int:
	return maxi(1, main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(main._flat(o)) < DABEI).size())


@rpc("authority", "call_local", "unreliable")
func spruch_fx(peer: int, i: int) -> void:
	sagen(peer, SPRUECHE[clampi(i, 0, SPRUECHE.size() - 1)])


func sagen(peer: int, text: String, sek := 4.5) -> void:
	var p = main._player(peer)
	if headless or p == null:
		return
	var b = blasen.get(peer)
	if b == null or not is_instance_valid(b):
		b = fk.blase(p, 2.95)
		blasen[peer] = b
	b.text = text
	b.visible = true
	b.set_meta("bis", Time.get_ticks_msec() + int(sek * 1000.0))


func _nur_nahe() -> bool:
	var o: Vector3 = main.local_player.global_position
	var alt := hier(o)
	var gast: Node3D = main._spawn_player(78)
	gast.global_position = o + Vector3(400, 0, 0)
	var weit := hier(o)
	gast.global_position = o + Vector3(10, 0, 0)
	var nah := hier(o)
	gast.free()
	return weit == alt and nah == alt + 1


# ================================================================ Alle: was man sieht

@rpc("authority", "call_local", "reliable")
func reit_fx(r: int, c: int, art: String) -> void:
	var war: Array = traegt.get(r, [])
	var rp = main._player(r)
	if c == 0:
		traegt.erase(r)
	elif SITZ.has(art):
		traegt[r] = [c, art]
	if rp == null:
		return
	var cp = main._player(c if c != 0 else (int(war[0]) if not war.is_empty() else 0))
	if cp:  # die beiden stoßen sich nicht weg, und die Kamera bleibt nicht am Freund hängen
		for z in [[rp, cp], [cp, rp]]:
			if c != 0:
				z[0].add_collision_exception_with(z[1])
			else:
				z[0].remove_collision_exception_with(z[1])
			if z[0].spring:
				if c != 0:
					z[0].arm_ausser(z[1].get_rid(), true)
				else:
					z[0].arm_ausser(z[1].get_rid(), false)
	if c == 0:
		if rp.is_local() and cp:
			rp.global_position = main._flat(cp.global_position) + Vector3(0, cp.global_position.y + 0.2, 0) + Basis(Vector3.UP, cp.yaw) * Vector3(1.0, 0, 0.2)
			rp.velocity = Vector3(0, 3.0, 0)
		return
	if rp.is_local():
		main.open_overlay("")
		main.notify_local("Festhalten! Mit [Leertaste] springst du ab." if art == "huckepack" else "Du stehst auf den Schultern. So kommst du an die Beutel an den hohen Pfählen.")
	elif cp and cp.is_local():
		main.notify_local("%s sitzt auf deinem Rücken. Mit [Strg] schüttelst du ab." % rp.player_name if art == "huckepack" else "%s steht auf deinen Schultern. Mit [Strg] schüttelst du ab." % rp.player_name)
	if not headless:
		main.play_sfx("boing", rp.global_position, -6.0, 1.1)


func sitz(cp: Node3D, art: String) -> Vector3:
	return cp.global_position + Basis(Vector3.UP, cp.yaw) * ((SITZ[art] as Vector3) * Vector3(1.0, cp.bau.g, cp.bau.g)) + Vector3(0, cp.model.position.y * 0.8, 0)


func _physics_process(_delta: float) -> void:
	for r in traegt:
		var rp = main._player(r)
		var cp = main._player(int(traegt[r][0]))
		if rp and cp:
			rp.global_position = sitz(cp, traegt[r][1])
			rp.target_pos = rp.position
			rp.last_pos = rp.position  # sonst läuft die Figur in der Luft


## Trägt mich jemand / trage ich jemanden?
func traeger_von(id: int) -> int:
	return int(traegt[id][0]) if traegt.has(id) else 0


func ist_traeger(id: int) -> bool:
	for r in traegt:
		if int(traegt[r][0]) == id:
			return true
	return false


## funktionen.speed_mult (lokal): mit jemandem auf dem Rücken geht es langsamer
func tempo() -> float:
	return 0.82 if not traegt.is_empty() and ist_traeger(main._my_id()) else 1.0


## player._local_move: true = ich werde gerade bewegt (getragen, Flug in den Teich)
func haelt(p: CharacterBody3D, delta: float) -> bool:
	if traegt.has(p.peer_id):
		p.velocity = Vector3.ZERO
		_blick(p)
		if Input.is_action_just_pressed("jump") and p._playing():
			req_quatsch.rpc_id(1, "runter", 0)
		return true
	if bad.is_empty():
		return false
	bad.t += delta
	var t: float = bad.t
	if t < 0.75:
		var f := t / 0.75
		p.global_position = (bad.von as Vector3).lerp(bad.mitte, f) + Vector3(0, sin(f * PI) * 2.4, 0)
	elif t < 2.1:
		p.global_position = (bad.mitte as Vector3) + Vector3(0, -0.45 + 0.12 * sin(t * 6.0), 0)
	elif t < 2.8:
		var f := (t - 2.1) / 0.7
		p.global_position = (bad.mitte as Vector3).lerp(bad.raus, f) + Vector3(0, sin(f * PI) * 1.8, 0)
	else:
		p.global_position = bad.raus
		bad = {}
	p.velocity = Vector3.ZERO
	_blick(p)
	return true


func _blick(p) -> void:
	p.pivot.rotation = Vector3(p.MOB_PITCH, 0, 0) if p.mob else Vector3(p.pitch, p.yaw, 0)


@rpc("authority", "call_local", "reliable")
func platsch_fx(peer: int, von: Vector3) -> void:
	var p = main._player(peer)
	if p == null:
		return
	var m: Vector3 = main._flat(main.station_pos.teich)
	var weg: Vector3 = (von - m).normalized() if von.distance_to(m) > 0.1 else Vector3.BACK
	if p.is_local():
		main.open_overlay("")
		bad = {"t": 0.0, "von": p.global_position, "mitte": m + weg * 1.6, "raus": m + weg.rotated(Vector3.UP, 0.5) * (TEICH_R + 1.6) + Vector3(0, 0.2, 0)}
	tun[peer] = {"art": "zappeln", "t": 0.0, "dauer": 2.8}
	if headless:
		return
	sagen(peer, ["Aaaah!", "Ich kann doch gar nicht schwimmen!", "Nicht schon wieder!", "Huiii!"][randi() % 4], 1.6)
	for z in [0.75, 2.1]:
		get_tree().create_timer(z).timeout.connect(func():
			main.play_sfx("platsch" if main.sfx.has("platsch") else "pop", m + weg * 1.6, 0.0, 0.6)
			for k in 4:
				main.chips(m + weg * 1.6 + Vector3(randf_range(-0.6, 0.6), 0.2, randf_range(-0.6, 0.6)), Color(0.55, 0.85, 1.0), 18)
			main.float_text(m + weg * 1.6 + Vector3(0, 1.6, 0), "PLATSCH!" if z < 1.0 else "Hopp!", Color(0.6, 0.9, 1.0), 74))


@rpc("authority", "call_local", "reliable")
func wurf_fx(s: int, to: int, item: String) -> void:
	var a = main._player(s)
	var b = main._player(to)
	if headless or a == null or b == null:
		return
	tun[s] = {"art": "wurf", "t": 0.0, "dauer": 0.5}
	var mi := MeshInstance3D.new()
	main.item_modell(mi, item, 0.34)
	main.add_child(mi)
	var von: Vector3 = a.global_position + Vector3(0, 1.7, 0)
	mi.global_position = von
	main.play_sfx("wusch", von, -4.0, 1.2)
	var dauer: float = clampf(von.distance_to(b.global_position) / 14.0, 0.25, 1.0)
	var tw := mi.create_tween()
	tw.tween_method(func(f: float):
		if is_instance_valid(b):
			mi.global_position = von.lerp(b.global_position + Vector3(0, 1.55, 0), f) + Vector3(0, sin(f * PI) * 1.4, 0)
			mi.rotation = Vector3(f * 9.0, f * 5.0, 0), 0.0, 1.0, dauer)
	tw.tween_callback(func():
		mi.queue_free()
		if is_instance_valid(b):
			_klecks(b, main.ITEMS[item].color))


func _klecks(p: Node3D, c: Color) -> void:
	main.play_sfx("biss" if main.sfx.has("biss") else "pop", p.global_position, 0.0, 0.6)
	main.chips(p.global_position + Vector3(0, 1.6, 0), c, 24)
	main.float_text(p.global_position + Vector3(0, 2.5, 0), ["MATSCH!", "Volltreffer!", "Lecker!", "Platsch!"][randi() % 4], c.lightened(0.3), 62)
	var k: MeshInstance3D = fk.teil(p.head, "team", "Klecks", Vector3(0, 0.12, -0.36))
	k.material_override = fk.mat(c)
	k.scale = Vector3.ONE * 0.2
	var tw := k.create_tween()
	tw.tween_property(k, "scale", Vector3.ONE * 1.25, 0.1)
	tw.tween_property(k, "scale", Vector3.ONE, 0.15)
	tw.tween_interval(7.0)
	tw.tween_property(k, "position:y", -0.35, 1.2)
	tw.parallel().tween_property(k, "scale", Vector3.ONE * 0.05, 1.2)
	tw.tween_callback(k.queue_free)
	if p.is_local():
		main.local_player.stoss(1.0)


# ---------------------------------------------------------------- Hüte (look._apply fragt hier nach)

@rpc("authority", "call_local", "reliable")
func hut_fx(opfer: int, dieb: int) -> void:
	var war := int(geklaut.get(opfer, 0))
	if dieb == 0:
		geklaut.erase(opfer)
		hut_t.erase(opfer)
	else:
		geklaut[opfer] = dieb
	if headless:
		return
	var a = main._player(dieb if dieb != 0 else war)
	var b = main._player(opfer)
	if a == null or b == null:
		return
	main.play_sfx("wusch", b.global_position, -4.0, 1.4)
	main.float_text(b.global_position + Vector3(0, 2.6, 0), "Hut weg!" if dieb != 0 else "Hut zurück!", Color(1, 0.85, 0.4), 62)
	if dieb != 0:
		sagen(dieb, ["Steht mir viel besser!", "Danke für den Hut!", "Fang mich doch!"][randi() % 3], 3.0)


func hut_key(id: int) -> String:
	if geklaut.is_empty():
		return ""
	return "|%s|%s" % [geklaut.get(id, 0), geklaut.keys().filter(func(o): return geklaut[o] == id)]


## Geklaute Hüte, die id gerade trägt, als Stapel über dem eigenen
func beute(id: int) -> Array:
	var out := []
	for o in geklaut:
		var op = main._player(o)
		if int(geklaut[o]) != id or op == null:
			continue
		var h := MeshInstance3D.new()
		var nr := int(main.look.data(op.player_name).get("hut", -1))
		var kopf: float = main.look.KOPF
		if nr >= 0:
			h.mesh = main.glb_mesh(main.look.GLB, "Hut%d" % nr)
			h.scale = Vector3.ONE * kopf
			h.position.y = (0.2 + main.look.KOPF_TIEF) * kopf - main.look.KOPF_TIEF + 0.32 * (out.size() + 1)
		else:
			h.mesh = _muetze(op)
			h.position.y = 0.28 * (out.size() + 1)
		h.rotation.z = 0.12
		out.append(h)
	return out


## Die Wollmütze allein, in der Farbe des Besitzers
func _muetze(p) -> ArrayMesh:
	return p.BAU.muetze(main, p.aussehen)


# ---------------------------------------------------------------- Handschlag, Tanz, Zeigen, Pfiff

@rpc("authority", "call_local", "reliable")
func hand_fx(a: int, b: int, h: Array) -> void:
	for z in [[a, b], [b, a]]:
		tun[z[0]] = {"art": "hand", "t": 0.0, "dauer": ZUG * 3.0 + 0.4, "mit": z[1], "h": h, "n": -1}
		var p = main._player(z[0])
		var q = main._player(z[1])
		if p and q and p.is_local():
			main.open_overlay("")
			p.yaw = main._yaw_to(p.global_position, q.global_position)
			main.notify_local("Euer Handschlag! Ihr lauft jetzt 5 Minuten etwas schneller.")


## Alle Rechner, aus main.fell_special: nach einem Riesen tanzt jeder, der in der Nähe steht
func freude(pos: Vector3) -> void:
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(main._flat(pos)) < 45.0:
			tun[p.peer_id] = {"art": "freude", "t": -3.6, "dauer": 6.5, "v": p.peer_id % 3}
			if multiplayer.is_server():
				main._stat(p.peer_id, "tanz", 1)


## Alle Rechner, aus main.ping_fx: die Figur zeigt hin
func zeige(peer: int, pos: Vector3) -> void:
	if main._player(peer):
		tun[peer] = {"art": "zeig", "t": 0.0, "dauer": 2.6, "pos": pos}


## Host: darf dieser Ping raus? (nicht zu schnell, Ort in Sichtweite)
func ping_ok(s: int, pos: Vector3) -> bool:
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	if p == null or not pos.is_finite() or p.global_position.distance_to(pos) > 450.0 or jetzt - int(letzte.get("%d ping" % s, -9999)) < 400:
		return false
	letzte["%d ping" % s] = jetzt
	main._stat(s, "gezeigt", 1)
	return true


@rpc("any_peer", "call_local", "reliable")
func req_pfiff() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	if not multiplayer.is_server() or p == null or jetzt - int(letzte.get("%d pfiff" % s, -9999)) < 1500:
		return
	letzte["%d pfiff" % s] = jetzt
	main._stat(s, "pfiffe", 1)
	pfiff_fx.rpc(s, p.global_position)


@rpc("authority", "call_local", "reliable")
func pfiff_fx(peer: int, pos: Vector3) -> void:
	var p = main._player(peer)
	if p == null:
		return
	tun[peer] = {"art": "pfiff", "t": 0.0, "dauer": 1.3}
	if headless:
		return
	main.play_sfx("pfiff", pos + Vector3(0, 1.6, 0), 8.0)
	var lp = main.local_player
	if lp and lp != p:  # wer weit weg ist, hört es leise und sieht, wo gepfiffen wurde
		if lp.global_position.distance_to(pos) > 100.0:
			main.play_sfx("pfiff", null, -16.0)
		main.marke(pos + Vector3(0, 1.0, 0), "Hier bin ich!", p.player_name)
	_voegel(pos)


## Ein Schwarm schreckt aus den Bäumen auf und fliegt im Bogen davon: den sieht man über dem ganzen Wald
func _voegel(pos: Vector3) -> void:
	for k in 7:
		var b := Node3D.new()
		main.add_child(b)
		b.global_position = pos + Vector3(randf_range(-6, 6), randf_range(4, 8), randf_range(-6, 6))
		fk.teil(b, "team", "Vogel", Vector3.ZERO)
		var fl := [fk.teil(b, "team", "VogelFluegel", Vector3.ZERO), fk.teil(b, "team", "VogelFluegel", Vector3.ZERO)]
		fl[1].scale.x = -1.0
		b.scale = Vector3.ONE * 1.7
		var w := k * TAU / 7.0 + randf()
		var von := b.global_position
		var ph := randf() * TAU
		var tw := b.create_tween()
		tw.tween_method(func(f: float):
			var ort := von + Vector3(cos(w + f * 1.6), 0, sin(w + f * 1.6)) * (f * 34.0) + Vector3(0, f * 24.0, 0)
			if ort.distance_squared_to(b.global_position) > 0.0004:
				b.look_at(ort, Vector3.UP)
			b.global_position = ort
			var s := sin(ph + f * 70.0) * 0.75
			fl[0].rotation.z = s
			fl[1].rotation.z = -s, 0.0, 1.0, 5.0 + randf())
		tw.tween_callback(b.queue_free)


@rpc("any_peer", "call_local", "reliable")
func req_schaue(pid: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and (pid == 0 or (pid != s and main._player(pid))):
		schau_fx.rpc(s, pid)


## Wer zuschaut, setzt sich hin. Der andere erfährt es.
@rpc("authority", "call_local", "reliable")
func schau_fx(peer: int, pid: int) -> void:
	if pid == 0:
		if str(tun.get(peer, {}).get("art", "")) == "schau":
			_fertig(peer)
		return
	tun[peer] = {"art": "schau", "t": 0.0, "dauer": 99999.0}
	if pid == main._my_id():
		main.notify_local("%s setzt sich hin und schaut dir über die Schulter." % main._pname(peer))


## Pfeife oder Paddel weglegen, wenn die Figur jetzt etwas anderes tut (tun wird oft einfach überschrieben)
func _hand_leer(id: int, art: String) -> void:
	if dinge.has(id) and str(dinge[id][0]) != art:
		if is_instance_valid(dinge[id][1]):
			dinge[id][1].queue_free()
		dinge.erase(id)


func _fertig(id: int) -> void:
	tun.erase(id)
	_hand_leer(id, "")


# ---------------------------------------------------------------- Körperhaltung: player._update_visuals ruft team.pose zum Schluss

func pose(p: Node3D) -> void:
	var id: int = p.peer_id
	if not traegt.is_empty():
		if traegt.has(id):
			_reit_pose(p, str(traegt[id][1]))
			return
		for r in traegt:
			if int(traegt[r][0]) == id:
				var hoch: bool = traegt[r][1] == "schultern"
				if not p.chopping:
					p.arm_l.rotation = Vector3(2.75 if hoch else -0.75, 0, 0.1 if hoch else -0.35)
					p.arm_r.rotation = Vector3(2.75 if hoch else -0.75, 0, -0.1 if hoch else 0.35)
				if not hoch:
					p.model.rotation.x = -0.16
	if not tun.has(id):
		return
	var d: Dictionary = tun[id]
	var t: float = d.t
	match str(d.art):
		"hand":
			_hand_pose(p, d, t)
		"fn":  # Update 216: eigene Haltung (tier216.pose_an)
			d.f.call(p, t)
		"freude":
			if t > 0.0:
				_freude_pose(p, int(d.v), t)
		"zeig":
			var zu: Vector3 = d.pos - (p.global_position + Vector3(0, 1.2, 0))
			p.model.rotation.y = atan2(-zu.x, -zu.z)
			p.arm_r.rotation = Vector3(PI / 2.0 + clampf(atan2(zu.y, main._flat(zu).length()), -0.9, 0.9), 0, 0.05)
			p.head.rotation.x = clampf(atan2(zu.y, main._flat(zu).length()), -0.4, 0.4) * 0.7
			p.model.position.y += maxf(0.0, sin(t * 11.0)) * 0.12 if t < 0.9 else 0.0
		"pfiff":
			p.arm_l.rotation = Vector3(2.25, 0, 0.55)
			p.head.rotation.x = 0.16 + sin(t * 26.0) * 0.03
			if not dinge.has(id) and not headless:
				dinge[id] = ["pfiff", fk.teil(p.head, "team", "Pfeife", Vector3(0, 0.02, -0.42))]
		"wurf":
			p.arm_r.rotation.x = 3.0 - 2.4 * smoothstep(0.0, 0.3, t)
		"zappeln":
			p.arm_l.rotation = Vector3(2.6 + sin(t * 21.0) * 0.5, 0, -0.5)
			p.arm_r.rotation = Vector3(2.6 - sin(t * 21.0) * 0.5, 0, 0.5)
			p.leg_l.rotation.x = sin(t * 19.0) * 0.7
			p.leg_r.rotation.x = -sin(t * 19.0) * 0.7
		"schnitzen":
			p.model.rotation.x = -0.18
			p.arm_l.rotation = Vector3(1.0, 0, 0.35)
			p.arm_r.rotation = Vector3(1.05 + sin(t * 21.0) * 0.28, 0, -0.3)
		"paddel":
			var h := sin(minf(1.0, t / 0.5) * PI)
			p.arm_l.rotation = Vector3(1.7 - h * 0.6, 0, 0.45)
			p.arm_r.rotation = Vector3(1.0 + h * 0.5, 0, 0.1)
			p.model.rotation.x = -0.12 - 0.2 * h
			if not dinge.has(id) and not headless:
				dinge[id] = ["paddel", fk.teil(p.model, "team", "Paddel", Vector3(0.42, 0.95, -0.45) + p.vorn)]
			if dinge.has(id):
				dinge[id][1].rotation = Vector3(0.6 - 1.1 * h, 0, 0.22)
		"schau":
			sitzen(p, 0.42)
			p.arm_l.rotation = Vector3(0.75, 0, 0.25)
			p.arm_r.rotation = Vector3(0.75, 0, -0.25)
			p.head.rotation.x = sin(Time.get_ticks_msec() * 0.0011) * 0.08


func sitzen(p: Node3D, tief := 0.0) -> void:
	p.leg_l.rotation.x = 1.4
	p.leg_r.rotation.x = 1.4
	p.model.position.y = p.sitz_y - tief


func _reit_pose(p: Node3D, art: String) -> void:
	var t := Time.get_ticks_msec() * 0.001
	p.model.position.y = p.sitz_y if art == "huckepack" else 0.0
	if art == "huckepack":
		p.leg_l.rotation.x = 1.05
		p.leg_r.rotation.x = 1.05
		if not p.chopping:
			p.arm_l.rotation = Vector3(1.45, 0, 0.3)
			p.arm_r.rotation = Vector3(1.45, 0, -0.3)
		return
	p.leg_l.rotation.x = 0.0
	p.leg_r.rotation.x = 0.0
	p.model.rotation.z = sin(t * 2.3) * 0.07
	if not p.chopping:
		p.arm_l.rotation = Vector3(0.1, 0, -1.35 + sin(t * 2.3) * 0.25)
		p.arm_r.rotation = Vector3(0.1, 0, 1.35 + sin(t * 2.3) * 0.25)
	if tun.has(p.peer_id) and tun[p.peer_id].art == "greif":
		p.arm_r.rotation = Vector3(3.0, 0, 0.1)


func _hand_pose(p: Node3D, d: Dictionary, t: float) -> void:
	var i := int(t / ZUG)
	if i > 2:
		return
	var f := fmod(t, ZUG) / ZUG
	var s := sin(f * PI)
	var q = main._player(int(d.mit))
	if q:
		p.model.rotation.y = main._yaw_to(p.global_position, q.global_position)
	p.arm_r.rotation = Vector3(0.3, 0, 0.1)
	p.arm_l.rotation = Vector3(0.0, 0, -0.15)
	match int(d.h[i]):
		0:
			p.arm_r.rotation.x = 0.4 + 2.0 * s
		1:
			p.arm_r.rotation.x = 1.5 if f > 0.35 and f < 0.75 else 0.7
			p.arm_r.position.z = -0.14 * s
		2:
			p.arm_l.rotation = Vector3(1.7 * s, 0, 0.7 * s)
			p.model.rotation.y -= 0.8 * s
		3:
			p.model.rotation.y += f * TAU
			p.arm_r.rotation.x = 2.8
			p.arm_l.rotation.x = 2.8
		4:
			p.model.rotation.y += PI / 2.0 * s
			p.model.rotation.z = 0.3 * sin(f * PI * 3.0)
		5:
			p.model.rotation.x = -0.75 * s
			p.arm_r.rotation = Vector3(1.0 * s, 0, -0.7 * s)
		6:
			p.model.position.y += 0.75 * s
			p.arm_r.rotation.x = 2.9
	if int(d.h[i]) != 1:
		p.arm_r.position.z = 0.0
	if f > 0.45 and int(d.n) < i:  # der Klatscher
		d.n = i
		if not headless and q and p.peer_id < q.peer_id:
			var mitte: Vector3 = (p.global_position + q.global_position) * 0.5 + Vector3(0, 1.5, 0)
			main.play_sfx("slap" if main.sfx.has("slap") else "klatsch", mitte, 2.0, 1.0 + 0.15 * i)
			main.chips(mitte, Color(1, 0.85, 0.35), 10 + 10 * i)
			if i == 2:
				main.float_text(mitte + Vector3(0, 0.9, 0), "TEAM!", Color(1, 0.9, 0.4), 84)


func _freude_pose(p: Node3D, v: int, t: float) -> void:
	var b := sin(t * 9.0)
	p.arm_l.rotation = Vector3(2.7 + b * 0.35, 0, -0.45)
	p.arm_r.rotation = Vector3(2.7 - b * 0.35, 0, 0.45)
	match v:
		0:  # Hampelmann
			p.model.position.y += absf(b) * 0.42
			p.model.rotation.y += t * 2.2
		1:  # Knie hoch
			p.model.position.y += absf(b) * 0.2
			p.leg_l.rotation.x = maxf(0.0, b) * 1.4
			p.leg_r.rotation.x = maxf(0.0, -b) * 1.4
			p.model.rotation.z = b * 0.16
		2:  # Drehwurm mit Hüpfer
			p.model.rotation.y += t * 7.0 if fmod(t, 2.4) < 0.9 else b * 0.5
			p.model.position.y += absf(sin(t * 6.0)) * 0.34
	if not headless and int(t * 1.1) != int(tun[p.peer_id].get("k", -1)):
		tun[p.peer_id].k = int(t * 1.1)
		main.chips(p.global_position + Vector3(0, 2.2, 0), [Color(1, 0.35, 0.3), Color(1, 0.85, 0.25), Color(0.35, 0.75, 1.0), Color(0.5, 0.9, 0.4)][int(t * 1.1) % 4], 16)


# ================================================================ Sägemehl

## Host, funktionen.on_fell
func baum(s: int, groesse: int) -> void:
	var war := schicht(float(staub.get(s, 0.0)))
	staub[s] = float(staub.get(s, 0.0)) + 1.0 + groesse * 0.7
	var jetzt := schicht(float(staub[s]))
	if jetzt > war:
		staub_fx.rpc(s, jetzt)
		if jetzt == 3:
			main._tell(s, "Du bist ganz voll Sägemehl! Spring zweimal schnell hintereinander, dann schüttelst du es ab.")


func schicht(n: float) -> int:
	var k := 0
	for g in STAUB_BAEUME:
		k += int(n >= g)
	return k


@rpc("any_peer", "call_local", "reliable")
func req_schuetteln() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server():
		return
	streiche.ab(s)
	if int(staub_s.get(s, 0)) > 0:
		staub[s] = 0.0
		main._stat(s, "staub", 1)
		staub_fx.rpc(s, 0)


@rpc("authority", "call_local", "reliable")
func staub_fx(peer: int, n: int) -> void:
	var war := int(staub_s.get(peer, 0))
	staub_s[peer] = n
	var p = main._player(peer)
	if headless or p == null or p.model == null:
		return
	var m: Node3D = p.model.get_node_or_null("Saegemehl")
	if m == null:
		m = Node3D.new()
		m.name = "Saegemehl"
		p.model.add_child(m)
		for x in [-0.32, 0.32]:  # auf jeder Schulter ein Häufchen
			p.am_rumpf(fk.teil(m, "team", "Saegemehl", Vector3.ZERO, x * 4.0), Vector3(x, 1.2, 0))
	m.visible = n > 0
	for h in m.get_children():
		(h as Node3D).scale = Vector3(0.8 + 0.25 * n, 0.5 + 0.5 * n, 0.8 + 0.25 * n)
	if n == 0 and war > 0:
		tun[peer] = {"art": "zappeln", "t": 0.0, "dauer": 0.7}
		main.play_sfx("rassel" if main.sfx.has("rassel") else "pop", p.global_position, -4.0, 0.8)
		for k in 1 + war:
			main.chips(p.global_position + Vector3(randf_range(-0.4, 0.4), 1.3 + 0.2 * k, randf_range(-0.4, 0.4)), Color(0.93, 0.76, 0.47), 22)


# ================================================================ Hohe Pfähle: an den Beutel kommt man nur auf den Schultern eines Freundes

## Host: Plätze einmal suchen und in prog.hoch {Zone: [x, z, leer bis]} merken. Einer je Zone.
func _beutel_tick() -> void:
	var h: Dictionary = main.prog.get("hoch", {})
	for z in range(1, main.unlocked_zone + 1):
		if h.has(str(z)):
			continue
		if pfahl_z != z:
			pfahl_z = z
			pfahl_i = 0
		var ort := _pfahl_ort(z)
		if ort == Vector3.ZERO:
			return  # im nächsten Takt weiter
		h = h.duplicate()
		h[str(z)] = [snappedf(ort.x, 0.1), snappedf(ort.z, 0.1), 0] if ort != Vector3.INF else []
		main.prog["hoch"] = h
		return  # höchstens eine Suche je Takt


var pfahl_z := 0
var pfahl_i := 0             # so viele Stellen sind in pfahl_z schon angeschaut

## INF = nirgends Platz, ZERO = noch nicht fertig gesucht (Update 224: am Stück hielt es das Bild bis 75 ms an, sobald eine Zone aufging)
func _pfahl_ort(z: int) -> Vector3:
	var ende := Time.get_ticks_usec() + 4000
	var r: float = lerpf(main.ZR[z - 1], main.ZR[z], 0.45)
	for i in range(pfahl_i, 48):
		pfahl_i = i
		var p: Vector3 = main._flat(main._at_q(z * 2.4 + i * TAU / 48.0, r + 3.0 * (i % 3)))
		if main.zone_at(p) != z or main._tree_near(p, 2.6):
			continue
		var k0 := Vector2i(floori(p.x / main.zonen.CELL), floori(p.z / main.zonen.CELL))
		for k in 9:
			if not main.zonen.vorrechnen(k0 + Vector2i(k % 3 - 1, k / 3 - 1), ende):
				return Vector3.ZERO
		if main.zonen.weg_vom_ort(p, 3.0).distance_to(p) < 0.1:
			return p
	return Vector3.INF


func _voll(e: Array) -> bool:
	return main.zeit() >= float(e[2])


## Alle: Pfähle in der Nähe aufstellen, weit weg wieder abbauen
func _pfaehle_zeigen() -> void:
	var h: Dictionary = main.prog.get("hoch", {})
	var lp = main.local_player
	if lp == null:
		return
	for k in h:
		var e: Array = h[k]
		if e.size() != 3:
			continue
		var ort := Vector3(float(e[0]), 0, float(e[1]))
		var nah: bool = main._flat(lp.global_position).distance_to(ort) < (120.0 if pfaehle.has(k) else 95.0)
		if nah and not pfaehle.has(k):
			var n := Node3D.new()
			main.add_child(n)
			n.position = ort
			n.rotation.y = main._yaw_to(ort, main.CENTER)
			fk.teil(n, "team", "HochPfahl", Vector3.ZERO)
			fk.kollision(n, [[Vector3(0.4, 4.6, 0.4), Vector3(0, 2.3, 0)]])
			pfaehle[k] = {"n": n, "b": fk.teil(n, "team", "Beutel", Vector3(0, 4.55, -1.0))}
		elif not nah and pfaehle.has(k):
			pfaehle[k].n.queue_free()
			pfaehle.erase(k)
		if pfaehle.has(k):
			pfaehle[k].b.visible = _voll(e)


func beutel_ort(k: String) -> Vector3:
	return (pfaehle[k].n as Node3D).global_transform * Vector3(0, 3.6, -1.0)


func beutel_ziel() -> String:
	for k in pfaehle:
		if pfaehle[k].b.visible and fk.schaut(beutel_ort(k), 3.4, 0.86):
			return k
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_beutel(k: String) -> void:
	var s: int = main._sender()
	var h: Dictionary = main.prog.get("hoch", {})
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not h.has(k) or (h[k] as Array).size() != 3 or not _voll(h[k]):
		return
	var e: Array = h[k]
	if main._flat(p.global_position).distance_to(Vector3(float(e[0]), 0, float(e[1]))) > 4.0:
		return
	if not traegt.has(s) or traegt[s][1] != "schultern":
		main._tell(s, "Der Beutel hängt zu hoch. Stell dich auf die Schultern eines Freundes!")
		return
	h = h.duplicate(true)
	h[k][2] = int(main.zeit() + PFAHL_PAUSE)
	main.prog["hoch"] = h
	var geld: float = main.zone_value(int(main.unlocked_zone)) * 12.0 * main.lohn_mult()
	main.money += geld
	for id in [s, int(traegt[s][0])]:
		main._give(id, FRUECHTE[randi() % 3], 2)
		main._stat(id, "beutel", 1)
	main._send_team(0, "%s und %s haben den Beutel vom hohen Pfahl geholt: +%s Geld und Früchte für beide!" % [main._pname(s), main._pname(int(traegt[s][0])), main.fmt(geld)])
	beutel_fx.rpc(s, k)


@rpc("authority", "call_local", "reliable")
func beutel_fx(s: int, k: String) -> void:
	tun[s] = {"art": "greif", "t": 0.0, "dauer": 0.8}
	if headless or not pfaehle.has(k):
		return
	var o := beutel_ort(k)
	pfaehle[k].b.visible = false
	main.confetti_at(o)
	main.play_sfx("geldregen", o, 4.0, 0.9)
	main.play_sfx("pop", o, 0.0, 0.7)


# ================================================================ Takt

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	for id in tun.keys():
		var d: Dictionary = tun[id]
		d.t += delta
		if d.t > d.dauer or main._player(id) == null:
			_fertig(id)
	for id in dinge.keys():
		_hand_leer(id, str(tun.get(id, {}).get("art", "")))
	for id in blasen.keys():
		var b = blasen[id]
		if not is_instance_valid(b):
			blasen.erase(id)
		elif b.visible and Time.get_ticks_msec() > int(b.get_meta("bis", 0)):
			b.visible = false
	_tasten(delta)
	takt += delta
	if takt >= 0.5:
		if multiplayer.is_server():
			_host_tick(takt)
		takt = 0.0
	if not headless:
		takt2 += delta
		if takt2 >= 1.0:
			takt2 = 0.0
			_pfaehle_zeigen()


func _tasten(delta: float) -> void:
	var lp = main.local_player
	if lp == null or not lp._playing():
		druck_t = -1.0
		return
	if Input.is_action_just_pressed("pfeifen"):
		druck_t = 0.0
	elif druck_t >= 0.0:
		druck_t += delta
		if druck_t > 0.45:  # gehalten: den Helfern pfeifen
			druck_t = -1.0
			team.helfer.naechster_ruf()
		elif not Input.is_action_pressed("pfeifen"):
			druck_t = -1.0
			req_pfiff.rpc_id(1)
	if Input.is_action_just_pressed("jump"):
		var jetzt := Time.get_ticks_msec()
		if jetzt - sprung_ms < 900 and (int(staub_s.get(lp.peer_id, 0)) > 0 or streiche.an.has(lp.peer_id)):
			req_schuetteln.rpc_id(1)
		sprung_ms = jetzt
	if not traegt.is_empty() and Input.is_action_just_pressed("schleichen") and ist_traeger(lp.peer_id):
		req_quatsch.rpc_id(1, "runter", 0)


## Host: wer später dazukommt, sieht alles auch
func an_neuen(id: int) -> void:
	for r in traegt:
		reit_fx.rpc_id(id, r, int(traegt[r][0]), str(traegt[r][1]))
	for o in geklaut:
		hut_fx.rpc_id(id, o, int(geklaut[o]))
	streiche.an_neuen(id)
	for s in staub_s:
		staub_fx.rpc_id(id, s, int(staub_s[s]))
	for s in tun:
		if tun[s].art == "schau":  # wer gerade zuschaut, sitzt auch für den Neuen
			schau_fx.rpc_id(id, s, -1)


# ================================================================ Fenster: was machen wir zusammen?

func fuellen_freund(pid: int) -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var p = main._player(pid)
	if p == null:
		main.overlay_title.text = "ZUSAMMEN"
		g.hinweis(body, "Dein Freund ist gerade nicht da.")
		return
	main.overlay_title.text = g.roh(p.player_name).to_upper()
	var mag: bool = not aus(p.player_name)
	var ra: GridContainer = g.raster(body)
	g.kachel(ra, "st_gbaum", g.GOLD, "Etwas schenken", "Alles aus deinem Rucksack, auch Möbel und Holz.", [["Aussuchen", true, func(): team.schenken.auf(pid)]], "card_max")
	g.kachel(ra, "affe", g.GOLD, "Streich spielen", "Entenkinder, Regenwolke, Hut klauen und mehr. Tut nie weh." if mag else "Dein Freund hat Streiche ausgeschaltet.", [["Aussuchen", mag, func(): team.zeig("streich", p.global_position)]], "card" if mag else "card_off")
	g.kachel(ra, "f_wappen", g.GOLD, "Handschlag", "Euer eigener Gruß. Danach lauft ihr 5 Minuten etwas schneller.", [["Los!", true, _los_knopf(pid, "hand")]])
	g.kachel(ra, "st_kapi", g.GOLD, "Huckepack", "Du wirst getragen und kannst dabei hacken.", [["Aufsteigen", mag, _los_knopf(pid, "huckepack")]], "card" if mag else "card_off")
	g.kachel(ra, "item_leiter", g.GOLD, "Auf die Schultern", "So kommst du an die Beutel an den hohen Pfählen.", [["Hochklettern", mag, _los_knopf(pid, "schultern")]], "card" if mag else "card_off")
	g.kachel(ra, "helfer0", g.GOLD, "Über die Schulter schauen", "Setz dich hin und schau zu.", [["Hinsetzen", true, func(): main.freunde.start_spec(pid)]])
	fuellen_schalter(body)


func _los_knopf(pid: int, was: String) -> Callable:
	return func():
		main.open_overlay("")
		req_quatsch.rpc_id(1, was, pid)


## Update 214: alle Streiche auf einer Seite
func fuellen_streich(pid: int) -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "STREICH SPIELEN"
	var p = main._player(pid)
	if p == null:
		g.hinweis(body, "Dein Freund ist gerade nicht da.")
		return
	var mag: bool = not aus(p.player_name)
	if not mag:
		g.hinweis(body, "%s hat Streiche ausgeschaltet." % p.player_name)
	var ra: GridContainer = g.raster(body)
	streiche.kacheln(ra, mag, func(k): return _los_knopf(pid, k))
	g.kachel(ra, "hut_1", g.GOLD, "Hut klauen", "Er muss dich fangen. Nach einer Minute kommt der Hut zurück.", [["Klauen", mag, _los_knopf(pid, "hut")]], "card" if mag else "card_off")
	var frucht := FRUECHTE.any(func(f): return int(main.my_inv.get(f, 0)) > 0)
	g.kachel(ra, "item_melone", g.GOLD, "Frucht werfen", "Kostet eine Frucht aus deinem Rucksack.", [["Werfen", mag and frucht, _los_knopf(pid, "werfen")]], "card" if mag and frucht else "card_off")
	g.kachel(ra, "st_teich", g.GOLD, "Schubsen", "Am Ufer vom Angelteich macht es Platsch.", [["Schubsen", mag, _los_knopf(pid, "schubs")]], "card" if mag else "card_off")
	g.hinweis(body, "Wer genug hat, springt zweimal schnell. Dann ist der Streich weg.")


## Auch im Team-Fenster [T]
func fuellen_schalter(body: Node) -> void:
	var g: Node = main.guistil
	var weg := aus(fk.ich())
	g.kachel(body, "affe", g.GOLD, "Streiche mit mir", "Aus. Niemand spielt dir einen Streich oder springt dir auf den Rücken." if weg else "An. Freunde dürfen dir harmlose Streiche spielen und auf deinen Rücken klettern.",
		[["Anschalten" if weg else "Ausschalten", true, func(): req_schalter.rpc_id(1, not weg)]], "card", -1, true)
	g.leiste(body, "Euer Handschlag")
	var r: GridContainer = g.raster(body, 3)
	var h := handschlag()
	for i in 3:
		g.knopf(r, "%d. %s" % [i + 1, tr(GRIFFE[int(h[i])])], true, func(): req_griff.rpc_id(1, i, (int(h[i]) + 1) % GRIFFE.size())).size_flags_horizontal = Control.SIZE_EXPAND_FILL


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var lp: Node3D = main.local_player
	var ort := lp.global_position
	var alt: Dictionary = main.prog.duplicate(true)
	var geld: float = main.money
	var alt_inv: Dictionary = main.inv.get(1, {}).duplicate()
	if zaeh("boss", 1) != 1.0 or absf(zaeh("boss", 2) - 2.0) > 0.001 or absf(zaeh("gold", 2) - 1.3) > 0.001 or zaeh("knoten", 4) != 1.0 or not _nur_nahe():
		f.append("team: Boss-Zähigkeit")
	var zu: Array = [1, 2, 3, 4].map(func(n): return n * main.handwerk.RIESE_MULT[n] / main.handwerk.RIESE_MULT[1] / zaeh("waechter", n))  # mit jedem Freund geht der Wächter schneller
	if zu[1] < 2.0 or zu[2] < zu[1] or zu[3] < zu[2] - 0.01:
		f.append("team: Wächter mit Freunden %s" % [zu])
	if schicht(0) != 0 or schicht(4) != 1 or schicht(99) != 3:
		f.append("team: Sägemehl-Schichten")
	var b: Node3D = main._spawn_player(77)  # ein zweiter Spieler nur für die Prüfung
	b.player_name = "Testfreund"
	b.global_position = lp.global_position + Vector3(1.2, 0, 0)
	b.target_pos = b.position
	main.prog["streich_aus"] = {"Testfreund": true}
	if quatsch(1, "hut", 77) or quatsch(1, "huckepack", 77) or quatsch(1, "schubs", 77) or streiche.ART.keys().any(func(k): return quatsch(1, k, 77)):
		f.append("team: Streich trotz Schalter")
	main.prog["streich_aus"] = {}
	if quatsch(1, "hut", 1) or quatsch(1, "quatsch", 77) or quatsch(1, "hut", 99):
		f.append("team: ungültiger Streich geht durch")
	if not quatsch(1, "hut", 77) or int(geklaut.get(77, 0)) != 1 or quatsch(1, "hut", 77):
		f.append("team: Hut klauen %s" % str(geklaut))
	_host_tick(HUT_ZEIT + 1.0)
	if geklaut.has(77):
		f.append("team: Hut kommt nicht zurück")
	if not quatsch(1, "huckepack", 77) or traeger_von(1) != 77 or quatsch(1, "schultern", 77):
		f.append("team: Huckepack")
	_physics_process(0.0)
	if lp.global_position.distance_to(sitz(b, "huckepack")) > 0.05 or not haelt(lp, 0.01):
		f.append("team: Reiter sitzt nicht")
	quatsch(77, "runter", 0)  # der Träger schüttelt ab
	if not traegt.is_empty() or haelt(lp, 0.01):
		f.append("team: Abschütteln")
	main.inv[1] = {"banane": 1}
	b.global_position = lp.global_position + Vector3(6, 0, 0)
	if not quatsch(1, "werfen", 77) or int(main.inv[1].banane) != 0:
		f.append("team: Frucht werfen")
	letzte.clear()
	if quatsch(1, "werfen", 77):
		f.append("team: Wurf ohne Frucht")
	b.global_position = lp.global_position + Vector3(40, 0, 0)
	if quatsch(1, "hand", 77):
		f.append("team: Handschlag aus der Ferne")
	b.global_position = lp.global_position + Vector3(1.5, 0, 0)
	if not quatsch(1, "hand", 77) or not main._srv_buff(1, "handschlag"):
		f.append("team: Handschlag")
	main.buffs.get(1, {}).erase("zusammen")
	nahe.clear()
	_zusammen(0.5)
	if not main._srv_buff(1, "zusammen"):
		f.append("team: zusammen ohne Bonus")
	letzte.clear()
	f.append_array(streiche.selbsttest(b))
	f.append_array(team.schenken.selbsttest(b))
	b.global_position = lp.global_position + Vector3(1.5, 0, 0)
	# Teich: rein und wieder raus
	lp.global_position = main._flat(main.station_pos.teich) + Vector3(TEICH_R + 1.0, 0.2, 0)
	b.global_position = lp.global_position + Vector3(1.0, 0, 0)
	if not quatsch(77, "schubs", 1) or bad.is_empty():
		f.append("team: Teich")
	for i in 40:
		haelt(lp, 0.1)
	if not bad.is_empty() or main._flat(lp.global_position).distance_to(main._flat(main.station_pos.teich)) < TEICH_R:
		f.append("team: kommt nicht aus dem Teich")
	# hoher Beutel: nur auf den Schultern
	main.prog["hoch"] = {"1": [lp.global_position.x, lp.global_position.z, 0]}
	req_beutel("1")
	var frueh: bool = _voll(main.prog.hoch["1"])
	letzte.clear()
	b.global_position = lp.global_position + Vector3(1.0, 0, 0)
	quatsch(1, "schultern", 77)
	req_beutel("1")
	if not frueh or _voll(main.prog.hoch["1"]):
		f.append("team: hoher Beutel")
	_absetzen(1)
	pfahl_i = 0
	while _pfahl_ort(2) == Vector3.ZERO:
		pass
	if _pfahl_ort(2) == Vector3.INF:
		f.append("team: kein Platz für den Pfahl")
	if ping_ok(1, Vector3(NAN, 0, 0)) or ping_ok(1, Vector3(9999, 0, 0)) or not ping_ok(1, lp.global_position) or ping_ok(1, lp.global_position):
		f.append("team: Ping-Prüfung")
	dinge[1] = ["pfiff", Node3D.new()]  # pfeifen und gleich danach zeigen: die Pfeife darf nicht im Gesicht bleiben
	zeige(1, lp.global_position)
	_process(0.0)
	if dinge.has(1):
		f.append("team: Pfeife bleibt hängen")
	b.free()
	for d in [tun, letzte, nahe, hut_t, staub]:
		d.clear()
	main.stats.erase("Testfreund")
	main.buffs.erase(77)
	main.inv[1] = alt_inv
	main.inv.erase(77)
	main.prog = alt
	main.money = geld
	lp.global_position = ort
	return f
