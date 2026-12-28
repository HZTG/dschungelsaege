extends Node
## Update 149: eigene Gitarre. Fritz' zweite Gitarre lehnt neben der Bühne: kaufen oder mit 3 gut mitgespielten Liedern verdienen.
## Danach liegt sie in der Leiste (hotbar.gd). In der Hand: Linksklick öffnet die Lieder-Liste, beim Spielen kann man laufen und springen.
## Der Ton kommt aus der Gitarre des Spielers, Schlaghand und Greifhand machen genau die Töne des Liedes mit (bandsatz.gd).
## Steht man bei der Band, spielt sie dasselbe Lied auf derselben Uhr mit. Zahlen 1 bis 6 (Frei spielen): eigene Akkorde.
## Der Host prüft alles (gehört sie dir, ist sie in der Hand, Größe, Tempo der Anfragen) und sagt das Lied allen an.
## Gemerkt je Spielername: main.prog.gitarre {Name: {"hat": bool, "n": gut mitgespielte Lieder}}

const SATZ := preload("res://bandsatz.gd")
const GLB := "res://models/gitarre.glb"
const ITEM := "gitarre"
const ZIEL := 3                 # so viele Lieder gut mitspielen
const GUT := 60                 # Prozent getroffen (wie dorf.req_lohn)
const BAND_NAH := 22.0          # so nah an der Bühne spielt die Band mit
const DUO_NAH := 25.0           # so nah steigt man bei einem anderen Gitarristen ein
const HOER := 60.0
const PLATZ_W := -1.29          # Stelle auf dem Bühnen-Halbkreis (Winkel, Abstand vom Feuer)
const PLATZ_R := 7.0
const SOLO := 0                 # mit wem: 0 allein, -1 Band, sonst Nummer des anderen Spielers
const BAND := -1
const SITZ := Vector3(0.1, 0.86, -0.45)   # Gitarre vor dem Bauch (Figur-Raum), Hals zur linken Hand
const NEIGUNG := 1.19
const AKKORDE := [["C", 48, 4], ["G", 43, 4], ["Am", 45, 3], ["F", 41, 4], ["Dm", 50, 3], ["Em", 40, 3]]

var main: Node
var fk: Node
var node: Node3D = null         # kein eigener Platz im Camp: gehört zur Bühne
var headless := DisplayServer.get_name() == "headless"
var stand: Node3D
var ausgestellt: MeshInstance3D
var brett: Label3D
var brett_text := ""
var spieler := {}               # Spieler-Nummer -> laufendes Lied {t, z, mit, start, ev, i, r, l, da}
var stimmen := {}               # Spieler-Nummer -> Saiten (jukebox.saiten_bauen)
var letzte := {}                # Spieler-Nummer -> ms der letzten Anfrage (Host)
var gezaehlt := {}              # Name -> start_ms des Liedes, das schon gezählt wurde (Host)
var greif := {}                 # Spieler-Nummer -> Stelle der Greifhand, weich
var frei_hand := {}             # Spieler-Nummer -> SATZ.Hand für freie Akkorde
var frei := false               # Frei spielen: Zahlen sind Akkorde
var acc := 0.0
var faden := {}                 # Aufgabe im Hintergrund -> [Spieler-Nummer, Ergebnis]
var ich: Node3D                 # Gitarre und Hände in der Ich-Sicht
var ich_teile := {}
var ich_an := false


# ---------------------------------------------------------------- Wem gehört sie

func stand_von(nm: String) -> Dictionary:
	return main.prog.get("gitarre", {}).get(nm, {})


func hat(nm: String) -> bool:
	return bool(stand_von(nm).get("hat", false))


func meine() -> bool:
	return main.in_game and hat(fk.ich())


func preis() -> float:
	return main.zone_preis_fest(2) * 0.5


## Host: Gitarre gehört jetzt diesem Spieler
func geben(s: int) -> void:
	var nm: String = main._pname(s)
	if hat(nm):
		return
	_merken(nm, true, int(stand_von(nm).get("n", 0)))
	main.sync_prog.rpc(main.prog)
	geschenk.rpc(s)
	main.book_add("item_" + ITEM)


func _merken(nm: String, da: bool, n: int) -> void:
	var g: Dictionary = main.prog.get("gitarre", {}).duplicate()
	g[nm] = {"hat": da, "n": n}
	main.prog["gitarre"] = g


## Host: jemand hat mit der Band gespielt (dorf.req_lohn). Jedes Lied zählt je Spieler einmal
func verdient(s: int, hits: int, n: int) -> void:
	var nm: String = main._pname(s)
	var lied: int = main.juke.start_ms if main.juke else 0
	if hat(nm) or n < 8 or hits * 100 < n * GUT or gezaehlt.get(nm, -1) == lied:
		return
	gezaehlt[nm] = lied
	var m := int(stand_von(nm).get("n", 0)) + 1
	_merken(nm, false, m)
	if m >= ZIEL:
		geben(s)
		return
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Gut gespielt! Lied %d von %d. Danach schenkt dir Fritz seine zweite Gitarre." % [m, ZIEL])


@rpc("any_peer", "call_local", "reliable")
func req_kaufen() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and main._player(s) and main._flat(main._player(s).global_position).distance_to(ort()) < 9.0:
		kaufen(s)


func kaufen(s: int) -> bool:
	var p := preis()
	if hat(main._pname(s)):
		return false
	if main.money < p:
		main._tell(s, "Es fehlen noch %s Geld. Oder spiel %d Lieder gut mit der Band mit!" % [main.fmt(p - main.money), ZIEL])
		return false
	main.money -= p
	geben(s)
	main._send_team(0, "%s hat jetzt eine eigene Gitarre!" % main._pname(s))
	return true


## Fritz wirft die Gitarre rüber: im Bogen vom Ständer in die Hände, Konfetti, ein Akkord
@rpc("authority", "call_local", "reliable")
func geschenk(peer: int) -> void:
	var p = main._player(peer)
	if p and p.is_local():
		main.hotbar.inventar(main.my_inv, {})
		if main.hotbar.platz_von(ITEM) < 0:  # Leiste voll: das neue Stück kommt auf den letzten Platz
			main.hotbar.legen(ITEM, main.hotbar.FELDER - 1)
		main.notify_local("Fritz schenkt dir seine Gitarre! Nimm sie in der Leiste in die Hand, dann Linksklick: Lied aussuchen.")
	if headless or p == null or stand == null:
		return
	var g := MeshInstance3D.new()
	g.mesh = main.glb_mesh(GLB, "Gitarre")
	main.add_child(g)
	var von: Vector3 = stand.global_transform * Vector3(0, 1.0, -0.3)
	var tw := g.create_tween()
	tw.tween_method(func(f: float):
		if is_instance_valid(p):
			g.position = von.lerp(p.global_position + Vector3(0, 1.0, 0), f) + Vector3(0, 2.2 * sin(f * PI), 0)
			g.rotation = Vector3(0, f * TAU, f * TAU), 0.0, 1.0, 1.1)
	tw.tween_callback(func():
		g.queue_free()
		if is_instance_valid(p):
			main.confetti_at(p.global_position + Vector3(0, 2.0, 0))
			main.play_sfx("applaus", p.global_position, -4.0)
			_akkord_klang(p, 0))


# ---------------------------------------------------------------- Ständer neben der Bühne

func bauen() -> void:
	pass


func ort() -> Vector3:
	return main._flat(main.dorf.anker_xf() * (Vector3(cos(PLATZ_W), 0, sin(PLATZ_W)) * PLATZ_R)) if main.dorf else Vector3.INF


func _stand_bauen() -> void:
	stand = Node3D.new()
	stand.name = "GitarrenStand"
	main.dorf.anker.add_child(stand)  # zieht mit der Bühne um
	stand.position = Vector3(cos(PLATZ_W), 0, sin(PLATZ_W)) * PLATZ_R + Vector3(0, 0.03, 0)
	stand.rotation.y = atan2(stand.position.x, stand.position.z)  # Vorderseite zum Feuer
	fk.teil(stand, "gitarre", "GitarrenStaender", Vector3.ZERO)
	ausgestellt = fk.teil(stand, "gitarre", "Gitarre", Vector3(0, 0.62, -0.02))
	ausgestellt.rotation.x = 0.1
	brett = fk.schild(stand, "", Vector3(0, 1.75, 0.08), 40, Color(0.2, 0.1, 0.04))
	brett.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fk.kollision(stand, [[Vector3(0.62, 1.9, 0.6), Vector3(0, 0.95, 0.02)]])


func _stand_tick() -> void:
	if stand == null or not is_instance_valid(stand):
		if main.dorf == null or main.dorf.anker == null:
			return
		_stand_bauen()
	var da := meine()
	ausgestellt.visible = not da
	var t: String = "Deine Gitarre\nist unterwegs!" if da else "Fritz' Gitarre\n%s Geld\noder %d/%d Lieder" % [main.fmt(preis()), int(stand_von(fk.ich()).get("n", 0)), ZIEL]
	if t != brett_text:
		brett_text = t
		brett.text = t


func target(_pos: Vector3) -> Array:
	if stand == null or not is_instance_valid(stand) or not stand.is_inside_tree():
		return []
	if meine() and main.hotbar.platz_von(ITEM) >= 0:
		return []
	return ["stand"] if fk.schaut(stand.global_position + Vector3(0, 1.0, 0), 4.2, 0.9) else []


func prompt(_t: Array) -> String:
	if meine():
		return "[E] Deine Gitarre wieder in die Leiste legen"
	return "[E] Gitarre kaufen: %s Geld   (oder mit der Band mitspielen: %d/%d Lieder)" % [main.fmt(preis()), int(stand_von(fk.ich()).get("n", 0)), ZIEL]


func use(_t: Array) -> void:
	if meine():
		main.hotbar.legen(ITEM, main.hotbar.FELDER - 1)
	else:
		req_kaufen.rpc_id(1)


# ---------------------------------------------------------------- Lied aussuchen

## Linksklick mit der Gitarre in der Hand (hotbar.nutzen)
func klick() -> void:
	var me: int = main._my_id()
	if frei or not spieler.has(me):
		frei = false
		main.open_overlay("fk_" + str(name))
	else:
		req_stopp.rpc_id(1)


func fill() -> void:
	main.overlay_title.text = "DEINE GITARRE"
	main.guistil.kachel(main.overlay_body, "item_" + ITEM, main.guistil.GOLD, "Frei spielen", "Sechs Knöpfe: C, G, Am, F, Dm, Em." if main.mobile else "Tasten [b]1[/b] bis [b]6[/b]: C, G, Am, F, Dm, Em. Linksklick hört auf.", [["Los!", true, func():
		main.open_overlay("")
		frei = true
		main.notify_local("Frei spielen: Tipp auf die Akkorde." if main.mobile else "Frei spielen: Tasten 1 bis 6 sind Akkorde.")]], "card", -1, true)
	if main.dorf and main.local_player.global_position.distance_to(main.dorf.spot_pos()) < 14.0:  # Update 184
		main.guistil.kachel(main.overlay_body, "band", main.guistil.GOLD, "Mit der Band spielen", "Stell dich an die Notenbahn. Bunte Scheiben zeigen dir jeden Ton.", [["Hin da!", true, fk.bandheld.oeffnen]], "card", -1, true)
	fk.strassenmusik.kachel(main.overlay_body)
	main.lieder_liste("Spielen", spiele)


func spiele(t: String, data: PackedInt32Array) -> void:
	if data.size() < 9:
		main.notify_local("Dieses Lied kann man nicht spielen.")
		return
	main.open_overlay("")
	req_los.rpc_id(1, t, SATZ.packen(data))


## Taste in der Leiste (hotbar.taste). true = war ein Akkord
func taste(event: InputEvent) -> bool:
	if not frei or not in_der_hand(main._my_id()):
		frei = false
		return false
	for i in AKKORDE.size():
		if event.is_action_pressed("item%d" % (i + 1)):
			akkord.rpc(i)
			return true
	return false


@rpc("any_peer", "call_local", "reliable")
func akkord(i: int) -> void:
	var s := multiplayer.get_remote_sender_id()
	if s == 0:
		s = multiplayer.get_unique_id()
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	if i < 0 or i >= AKKORDE.size() or p == null or not hat(p.player_name) or not in_der_hand(s) or spieler.has(s) or jetzt - int(letzte.get(-s, -999)) < 70:
		return
	letzte[-s] = jetzt
	_akkord_klang(p, i)


func _akkord_klang(p: Node, i: int) -> void:
	var h: SATZ.Hand = frei_hand.get(p.peer_id, SATZ.Hand.new())
	frei_hand[p.peer_id] = h
	h.frei = Time.get_ticks_msec()
	greif[p.peer_id] = i / 5.0
	if headless or not _nah(p.global_position):
		return
	var a: Array = AKKORDE[i]
	var s := _saiten(p)
	for n in [0, 7, 12, 12 + a[2], 19]:
		main.juke.zupfe(s, a[1] + n, false, -8.0, 1600)


# ---------------------------------------------------------------- Spielen (Host sagt an, alle rechnen dieselben Töne)

func in_der_hand(peer: int) -> bool:
	return str(main.hotbar.hand.get(peer, "")) == ITEM


func spielt_nah(p: Vector3, r: float) -> bool:
	for id in spieler:
		var pl = main._player(id)
		if pl and pl.global_position.distance_to(p) < r:
			return true
	return false


@rpc("any_peer", "call_local", "reliable")
func req_los(t: String, z: PackedByteArray) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(letzte.get(s, -9999)) < 700:
		return
	letzte[s] = jetzt
	var meldung := loslegen(s, t, z)
	if meldung != "":
		main._tell(s, meldung)


## Host: prüfen und ansagen. Gibt zurück, warum es nicht geht
func loslegen(s: int, t: String, z: PackedByteArray) -> String:
	var p = main._player(s)
	if p == null or t.length() > 60 or not hat(p.player_name) or not in_der_hand(s):
		return "Nimm erst deine Gitarre in die Hand."
	var o: Vector3 = p.global_position
	if main.juke.radio_file != "" and o.distance_to(main.RADIO_POS) < 40.0:
		return "Hier läuft gerade das Radio. Mach es aus oder geh ein Stück weiter weg."
	var by: String = p.player_name
	for id in spieler:  # neben einem anderen Gitarristen: im Duett
		var d: Dictionary = spieler[id]
		var pl = main._player(id)
		if id != s and pl and d.mit == SOLO and pl.global_position.distance_to(o) < DUO_NAH:
			los.rpc(s, d.t, d.z, Time.get_ticks_msec() - int(d.start), id)
			return "%s spielt schon: du steigst bei \"%s\" mit ein." % [pl.player_name, d.t]
	if not main.band_pause() and o.distance_to(main.drum_p) < BAND_NAH:
		if main.juke.playing and not main.juke.auto:
			los.rpc(s, main.juke.title, PackedByteArray(), 0, BAND)
			return "Die Band spielt gerade \"%s\". Du steigst mit ein!" % main.juke.title
		if SATZ.auspacken(z).size() < 9:
			return "Dieses Lied kann man nicht spielen."
		main.play_song_z.rpc(t, z, by, 0)
		los.rpc(s, t, PackedByteArray(), 0, BAND)
		return ""
	if SATZ.auspacken(z).size() < 9:
		return "Dieses Lied kann man nicht spielen."
	los.rpc(s, t, z, 0, SOLO)
	return ""


## ab: so viele ms läuft es schon. mit: SOLO, BAND oder Spieler-Nummer (dessen Uhr gilt)
@rpc("authority", "call_local", "reliable")
func los(peer: int, t: String, z: PackedByteArray, ab: int, mit: int) -> void:
	_schluss(peer)
	var p = main._player(peer)
	var d := {"t": t, "z": z, "mit": mit, "start": Time.get_ticks_msec() - ab, "ev": PackedInt32Array(), "i": 0, "r": SATZ.Hand.new(), "l": SATZ.Hand.new(), "da": false}
	spieler[peer] = d
	if p and p.is_local():
		frei = false
	if mit == BAND:
		d.start = main.juke.start_ms
		return
	if p and main.juke.playing and main.juke.auto and p.global_position.distance_to(main.drum_p) < 45.0:
		main.juke.stop()  # Fritz hört auf zu klimpern und hört zu
	if mit != SOLO and spieler.has(mit):
		d.start = spieler[mit].start
		d.ev = spieler[mit].ev
		if spieler[mit].da:
			_haende(d)
			return
	elif ab == 0:
		d.start += 1200 if z.size() > 3000 else 300  # Vorlauf zum Rechnen, für alle gleich
	var aus := []
	faden[WorkerThreadPool.add_task(func(): aus.append(SATZ.gitarre(SATZ.satz(SATZ.auspacken(z)))))] = [d, aus]


func _haende(d: Dictionary) -> void:
	d.da = true
	var ev: PackedInt32Array = d.ev
	var r: SATZ.Hand = d.r
	for k in ev.size() / SATZ.FELD:
		var t := ev[k * SATZ.FELD]
		if r.t.size() > 0 and t - r.t[-1] < 70:
			continue
		var m := ev[k * SATZ.FELD + 4]
		if m & SATZ.LEAD:  # Melodie: Wechselschlag
			m = (m & ~SATZ.AUF) | (SATZ.AUF if r.w.size() > 0 and r.w[-1] & SATZ.AUF == 0 else 0)
		r.dazu(t, m, ev[k * SATZ.FELD + 3])
		(d.l as SATZ.Hand).dazu(t, ev[k * SATZ.FELD + 2], ev[k * SATZ.FELD + 3])


@rpc("any_peer", "call_local", "reliable")
func req_stopp() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and spieler.has(s):
		stopp.rpc(s)


@rpc("authority", "call_local", "reliable")
func stopp(peer: int) -> void:
	_schluss(peer)


func _schluss(peer: int) -> void:
	spieler.erase(peer)
	if stimmen.has(peer):
		for v in stimmen[peer].v:
			if is_instance_valid(v):
				main.juke.dampfe(v)


## Host: wer später dazukommt, sieht und hört die laufenden Lieder an derselben Stelle
func an_neuen(id: int) -> void:
	haende.rpc_id(id, main.hotbar.hand)
	for s in spieler:
		var d: Dictionary = spieler[s]
		los.rpc_id(id, s, d.t, d.z, maxi(1, Time.get_ticks_msec() - int(d.start)), BAND if d.mit == BAND else SOLO)


@rpc("authority", "reliable")
func haende(d: Dictionary) -> void:
	for k in d:
		if k is int and d[k] is String:
			main.hotbar.hand[k] = d[k]


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.juke == null or main.prog.is_empty():
		return
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		_stand_tick()
		if multiplayer.is_server():
			_host_tick()
	for a in faden.keys():
		if WorkerThreadPool.is_task_completed(a):
			WorkerThreadPool.wait_for_task_completion(a)
			var d: Dictionary = faden[a][0]
			d.ev = faden[a][1][0]
			_haende(d)
			faden.erase(a)
	for id in spieler.keys():
		_spieler_tick(id, spieler[id])
	for id in frei_hand:
		frei_hand[id].lauf(-99999)
	if not headless:
		_ich_bild()


## Host: Gitarre weggesteckt, Spieler weg oder Lied vorbei
func _host_tick() -> void:
	for id in spieler.keys():
		if main._player(id) == null or not in_der_hand(id):
			stopp.rpc(id)


func _spieler_tick(id: int, d: Dictionary) -> void:
	var p = main._player(id)
	if d.mit == BAND:
		if not main.juke.playing or main.juke.title != d.t:
			_schluss(id)
			return
		if not d.da:
			if main.juke.lied.is_empty():
				return
			d.ev = SATZ.gitarre(main.juke.lied)
			d.start = main.juke.start_ms
			_haende(d)
	if p == null or not d.da:
		return
	var now: int = Time.get_ticks_msec() - int(d.start)
	d.r.lauf(now)
	d.l.lauf(now)
	var ev: PackedInt32Array = d.ev
	var hoert := not headless and _nah(p.global_position)
	# neben der Band oder im Duett nur die Melodie, sonst alles
	var nur_melodie: bool = (d.mit == BAND and p.global_position.distance_to(main.drum_p) < 40.0) or (d.mit > 0 and spieler.has(d.mit) and _abstand(p, d.mit) < 40.0)
	while d.i < ev.size() and ev[d.i] <= now:
		var m := ev[d.i + 4]
		if hoert and now - ev[d.i] < 250 and (m & SATZ.LEAD or not nur_melodie):
			main.juke.zupfe(_saiten(p), ev[d.i + 2], m & SATZ.LEAD == 0, main.bandspiel.anschlag(m) + (-4.0 if m & SATZ.LEAD else -9.0), ev[d.i + 3])
		d.i += SATZ.FELD
	if d.i >= ev.size() and (ev.is_empty() or now > ev[-SATZ.FELD] + ev[-2] + 600):
		_schluss(id)


func _abstand(p: Node3D, id: int) -> float:
	var q = main._player(id)
	return q.global_position.distance_to(p.global_position) if q else 999.0


func _nah(o: Vector3) -> bool:
	return main.local_player != null and main.local_player.global_position.distance_to(o) < HOER


func _saiten(p: Node3D) -> Dictionary:
	var id: int = p.peer_id
	if not stimmen.has(id) or not is_instance_valid(stimmen[id].v[0]) or stimmen[id].v[0].get_parent() != p:
		stimmen[id] = main.juke.saiten_bauen(p, 12, 10.0, HOER + 5.0)
	return stimmen[id]


func _exit_tree() -> void:
	for a in faden:
		WorkerThreadPool.wait_for_task_completion(a)
	faden.clear()


# ---------------------------------------------------------------- An der Figur (player._update_visuals)

## Gitarre vor dem Bauch und beide Arme daran, sonst auf dem Rücken
func arme(p: Node) -> void:
	if headless or fk.bandheld.arme(p) or fk.campmusik.arme(p):  # Update 159: ein Instrument vom Ständer geht vor
		return
	var g := p.model.get_node_or_null("EigeneGitarre") as MeshInstance3D
	var da := hat(p.player_name)
	if g == null:
		if not da:
			return
		g = MeshInstance3D.new()
		g.name = "EigeneGitarre"
		g.mesh = main.glb_mesh(GLB, "Gitarre")
		p.model.add_child(g)
	g.visible = da
	if not da:
		return
	var st: int = fk.bandbuch.stuecke(p.player_name).size()  # Runde 207: Schmuck aus dem Band-Buch, am selben Platz wie an Fritz' Gitarre
	if int(g.get_meta("schmuck", 0)) != st:
		g.set_meta("schmuck", st)
		for c in g.get_children():
			c.queue_free()
		var h := Node3D.new()
		h.transform = Transform3D(Basis(Vector3.BACK, NEIGUNG), SITZ).affine_inverse()
		g.add_child(h)
		fk.bandbuch.schmuck(h, 0, p.player_name)
	var vorn: bool = in_der_hand(p.peer_id) and not main.schleichen.haelt(p.peer_id) and not p.gliding and not p.chopping and p.hammer_t <= 0.0 and not (p.is_local() and main.build_mode)
	if vorn != bool(p.get_meta("gitarre_vorn", false)):
		p.set_meta("gitarre_vorn", vorn)
		if not vorn:  # Arme wieder gerade, den Rest macht player.gd
			p.arm_l.rotation = Vector3(p.arm_l.rotation.x, 0, -0.15)
			p.arm_r.rotation = Vector3(p.arm_r.rotation.x, 0, 0.15)
	if not vorn:
		var n := int(main.carry.get(p.peer_id, 0))  # Holz auf dem Rücken: die Gitarre hängt außen drüber
		g.basis = Basis(Vector3.UP, PI) * Basis(Vector3.BACK, -0.5)
		g.position = Vector3(0.1, 0.98, 0.4 if n < 2 else 0.86)
		return
	g.basis = Basis(Vector3.BACK, NEIGUNG)
	g.position = SITZ
	var h := _haltung(p.peer_id)
	var hals := Vector3(-sin(NEIGUNG), cos(NEIGUNG), 0)
	var quer := Vector3(cos(NEIGUNG), sin(NEIGUNG), 0)
	_arm(p.arm_r, SITZ + hals * 0.02 + quer * (0.16 * (float(h[0]) - 0.5)) + Vector3(0, 0, -0.12))
	_arm(p.arm_l, SITZ + hals * (0.58 - 0.26 * float(h[1])) + Vector3(0, 0, -0.03))


## [Schlaghand 0 unten .. 1 oben, Greifhand 0 tief .. 1 hoch, spielt]
func _haltung(id: int) -> Array:
	if spieler.has(id) and spieler[id].da:
		var l: SATZ.Hand = spieler[id].l
		var ziel := clampf(((l.naechster(55) if l.bis < 160 else l.wert(55)) - 40) / 40.0, 0.0, 1.0)
		greif[id] = lerpf(float(greif.get(id, 0.4)), ziel, minf(1.0, get_process_delta_time() * 14.0))
		return [(spieler[id].r as SATZ.Hand).strich(), greif[id], true]
	if frei_hand.has(id):
		return [frei_hand[id].strich(), float(greif.get(id, 0.4)), frei_hand[id].seit < 1500]
	return [0.75, float(greif.get(id, 0.4)), false]


func _arm(a: Node3D, ziel: Vector3) -> void:
	a.quaternion = Quaternion(Vector3.DOWN, (ziel - a.position).normalized())


# ---------------------------------------------------------------- Ich-Sicht

func in_ego() -> bool:
	var lp = main.local_player
	return lp != null and is_instance_valid(lp) and lp.first_person and lp.cam != null and lp.cam.current and meine() and in_der_hand(lp.peer_id) and not main.schleichen.haelt(lp.peer_id) and lp.hammer_t <= 0.0 and not main.build_mode and not lp.gliding


func _ich_bild() -> void:
	var an := in_ego()
	var lp = main.local_player
	if an != ich_an:
		ich_an = an
		if ich and is_instance_valid(ich):
			ich.visible = an
		if lp and lp.view_pivot:
			lp.view_pivot.visible = not an and lp.first_person
	if not an:
		return
	lp.view_pivot.visible = false
	if ich == null or not is_instance_valid(ich) or ich.get_parent() != lp.cam:
		ich = Node3D.new()
		ich.name = "GitarreIch"
		lp.cam.add_child(ich)
		var g := MeshInstance3D.new()
		g.mesh = main.glb_mesh(GLB, "Gitarre")
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ich.add_child(g)
		ich_teile = {"g": g, "r": main.haende.neue_hand(false, ich), "l": main.haende.neue_hand(true, ich)}
		ich_teile.r.visible = true
		ich_teile.l.visible = true
	var h := _haltung(lp.peer_id)
	var bob: float = sin(lp.walk_t) * 0.012
	ich.position = Vector3(0, bob - 0.006 * (1.0 - float(h[0])) * float(h[2]), 0)
	# die Decke ist zum Gesicht gekippt, der Hals geht nach links
	var b := Basis(Vector3.RIGHT, 2.0) * Basis(Vector3.BACK, 1.72)
	var o := Vector3(0.19, -0.31, -0.62)
	ich_teile.g.transform = Transform3D(b.scaled(Vector3.ONE * 0.8), o)
	var hals := b.y * 0.8
	var quer := b.x * 0.8
	var auf := -b.z  # von den Saiten weg
	_ich_hand(ich_teile.r, false, o + hals * 0.03 + quer * (0.05 - 0.13 * (float(h[0]) - 0.5)) + auf * (0.095 + 0.02 * float(h[0])), Vector3(0.6, -0.3, 0.75), auf, -0.38)
	# linke Faust um den Hals, der Arm kommt von unten
	_ich_hand(ich_teile.l, true, o + hals * (0.56 - 0.24 * float(h[1])) + auf * 0.03, Vector3(-0.25, -0.8, 0.45), hals.cross(Vector3(-0.25, -0.8, 0.45)) * -1.0, -0.25)


## Hand mit der Mitte (Handflächen-Mitte liegt mitte * HS vor dem Ursprung) an o. arm: Richtung des Unterarms, ruecken: Handrücken
func _ich_hand(mi: MeshInstance3D, links: bool, o: Vector3, arm: Vector3, ruecken: Vector3, mitte: float) -> void:
	var z := arm.normalized()
	var x := ruecken.cross(z).normalized()
	var b := Basis(x, z.cross(x), z)
	mi.basis = main.haende.hand_basis(b, links)
	mi.position = o - z * mitte * main.haende.HS


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("gitarre")
	var geld: float = main.money
	var buch: Dictionary = main.prog.get("book", {}).duplicate()
	var leiste: Array = main.cfg.leiste
	var pause: bool = main.band_pause()
	var ort0: Vector3 = main.local_player.position
	main.cfg.leiste = ["kokos", "", "", "", "", "", ""]
	main.prog["bandpause"] = false
	main.prog.erase("gitarre")
	gezaehlt.clear()
	main.money = preis() * 0.5
	if kaufen(1) or meine() or main.hotbar.menge(ITEM) != 0:
		f.append("gitarre ohne Geld gekauft")
	var uz: int = main.unlocked_zone
	main.unlocked_zone = 8
	if preis() < 100.0:  # Preis bleibt stehen, auch wenn spätere Zonen offen sind (Zone 8: vorher 1,2 Geld)
		f.append("gitarre fast geschenkt: %s" % preis())
	main.unlocked_zone = uz
	var lied := SATZ.packen(main.juke.text_notes(main.juke.SONGS[0].n, main.juke.SONGS[0].bpm))
	main.hotbar.hand[1] = ITEM
	if loslegen(1, "Test", lied) == "" or not spieler.is_empty():
		f.append("gitarre ohne Besitz gespielt")
	main.money = preis()
	if not kaufen(1) or not meine() or main.money > 0.01 or kaufen(1) or main.hotbar.menge(ITEM) != 1 or main.hotbar.platz_von(ITEM) < 2:
		f.append("gitarre kaufen, Platz %d" % main.hotbar.platz_von(ITEM))
	main.prog.erase("gitarre")
	var start: int = main.juke.start_ms
	for k in 4:  # dasselbe Lied zählt nur einmal, schlecht gespielt gar nicht
		main.juke.start_ms = 1000 + mini(k, 2)
		verdient(1, 5, 20)
		verdient(1, 15, 20)
		verdient(1, 20, 20)
		if int(stand_von(fk.ich()).get("n", 0)) != mini(k + 1, 3) or meine() != (k >= 2):
			f.append("gitarre verdienen %d: %s" % [k, str(stand_von(fk.ich()))])
	main.juke.start_ms = start
	# allein im Wald, dann bei der Band
	main.juke.stop()
	main.local_player.position = main.drum_p + Vector3(60, 0, 0)
	var r := loslegen(1, "Test", lied)
	if r != "" or not spieler.has(1) or spieler[1].mit != SOLO or main.juke.playing:
		f.append("gitarre solo: " + r)
	if loslegen(1, "Test", PackedByteArray([1, 2, 3])) == "":
		f.append("gitarre kaputtes Lied")
	stopp(1)
	main.local_player.position = main.drum_p + Vector3(6, 0, 0)
	r = loslegen(1, "Test", lied)
	if r != "" or not main.juke.playing or main.juke.auto or spieler.get(1, {}).get("mit") != BAND or spieler[1].start != main.juke.start_ms:
		f.append("gitarre mit band: " + r)
	_spieler_tick(1, spieler.get(1, {"mit": 0, "da": false}))
	if spieler.has(1) and (spieler[1].r as SATZ.Hand).t.size() < 20:
		f.append("gitarre Hände")
	main.hotbar.hand[1] = ""
	_host_tick()
	if not spieler.is_empty():
		f.append("gitarre weggesteckt")
	main.juke.stop()
	main.hotbar.hand.erase(1)
	main.local_player.position = ort0
	main.money = geld
	main.prog["book"] = buch
	main.prog["bandpause"] = pause
	main.cfg.leiste = leiste
	main._save_settings()
	if alt == null:
		main.prog.erase("gitarre")
	else:
		main.prog["gitarre"] = alt
	return f


func innen_check() -> Array:
	return []


## --spass=gitarre
func posen() -> void:
	var ma = main
	var lied := func(so: Dictionary): return ma.juke.text_notes(so.n, so.bpm)
	var geben_still := func():
		_merken(fk.ich(), true, 3)
		ma.hotbar.inventar(ma.my_inv, {})
	var feuer: Vector3 = ma.FIRE_POS
	ma.shot_posen.append(["gitarre_stand", func():
		_stand_tick()
		ma.day_time = 0.5
		ma._pose(ort() + (feuer - ort()).normalized() * 2.6, ort(), -0.05)])
	ma.shot_posen.append(["gitarre_buehne", func():
		ma._pose(feuer + Vector3(-4.5, 0, -1.0), feuer + Vector3(5, 0, -1.5), -0.05)])
	for k in 2:
		ma.shot_posen.append(["gitarre_ich%d" % k, func():
			geben_still.call()
			ma._pose(feuer + Vector3(-14, 0, 60), feuer + Vector3(-14, 0, 80), -0.1)
			ma.hotbar.wahl = ma.hotbar.platz_von(ITEM)
			await get_tree().create_timer(0.6).timeout
			if not spieler.has(1):
				loslegen(1, ma.juke.SONGS[0].t, SATZ.packen(lied.call(ma.juke.SONGS[0])))
			await get_tree().create_timer(1.4 + k * 0.37).timeout])
	var aussen := Camera3D.new()
	for k in [["vorn", Vector3(0.6, 1.5, -2.6)], ["links", Vector3(-2.2, 1.5, -1.6)], ["rechts", Vector3(2.4, 1.6, -0.8)], ["laufen", Vector3(0.9, 1.4, -2.8)], ["ruecken", Vector3(0.8, 1.7, 2.6)], ["holz", Vector3(1.8, 1.7, 2.2)]]:
		ma.shot_posen.append(["gitarre_" + k[0], func():
			geben_still.call()
			var lp = ma.local_player
			ma._pose(feuer + Vector3(-14, 0, 60), feuer + Vector3(-14, 0, 80), 0.0)
			ma.hotbar.wahl = 0 if k[0] in ["ruecken", "holz"] else ma.hotbar.platz_von(ITEM)
			ma.carry[1] = 4 if k[0] == "holz" else 0
			if lp.first_person:
				lp.toggle_view()
			if aussen.get_parent() == null:
				ma.add_child(aussen)
				aussen.fov = 50.0
			aussen.make_current()
			await get_tree().create_timer(0.6).timeout
			if not k[0] in ["ruecken", "holz"] and not spieler.has(1):
				loslegen(1, ma.juke.SONGS[0].t, SATZ.packen(lied.call(ma.juke.SONGS[0])))
			var t := 0.0
			while t < 1.6:
				if k[0] == "laufen":
					lp.position += Vector3(0, 0, 5.0) * get_process_delta_time()
				aussen.global_position = lp.global_position + lp.model.global_basis * (k[1] as Vector3)
				aussen.look_at(lp.global_position + Vector3(0, 1.05, 0))
				await get_tree().process_frame
				t += get_process_delta_time()])
	ma.shot_posen.append(["gitarre_fenster", func():
		ma.carry[1] = 0
		stopp(1)
		ma._pose(feuer + Vector3(-14, 0, 60), feuer + Vector3(-14, 0, 80), -0.1)
		if ma.local_player.cam:
			ma.local_player.cam.make_current()
		ma.hotbar.wahl = ma.hotbar.platz_von(ITEM)
		ma.open_overlay("fk_" + str(name))
		ma.overlay_layer.visible = true
		ma.overlay.visible = true
		await get_tree().create_timer(1.0).timeout])
	for k in ["ronny", "bongo", "pause"]:  # Band beim Spielen aus der Nähe, zuletzt zwei in der Pause
		ma.shot_posen.append(["band_" + k, func():
			ma.open_overlay("")
			ma.hotbar.wahl = 0
			ma.unlocked_zone = maxi(ma.unlocked_zone, 5)
			ma.prog["band_aus"] = ["tiki", "rosi"] if k == "pause" else []
			if ma.local_player.cam:
				ma.local_player.cam.make_current()
			if not ma.juke.playing or ma.juke.auto:
				ma.play_song(ma.juke.SONGS[0].t, lied.call(ma.juke.SONGS[0]), "Test")
			await get_tree().create_timer(0.7).timeout
			var o: Vector3 = ma.dorf.plaetze()["tiki" if k == "pause" else k]
			ma._pose(o.lerp(feuer, 0.42), o, -0.12)
			ma.local_player.view_pivot.visible = false
			await get_tree().create_timer(1.6).timeout])
