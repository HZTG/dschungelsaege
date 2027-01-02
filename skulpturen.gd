extends Node
## C-Liste "Skulpturen-Park": am Schnitzbock schnitzt man aus einem Stamm-Rohling eine Figur (Bär, Affe, Totem, Holzfäller,
## Pilz, Tukan). Motiv wählt man am Vorlagen-Brett ([E] auf die kleine Figur). [E] am Bock = Rohling aufstellen (8 Stämme).
## Schnitzen in Ich-Sicht: Linksklick Kettensäge (schnell, grob), Rechtsklick Messer (langsam, fein). Späne fliegen, der Rohling
## wird kleiner, die Figur kommt heraus. Je mehr mit dem Messer, desto schöner (Qualität 40..100, 1-5 Sterne).
## Fertige Figuren stehen auf den Sockeln (6 Plätze, eine schönere ersetzt die schwächste). Besucher schauen sie an.
## Bonus: jeder Stern im Park +0,25 % Holzwert. Daten: main.prog.park {figuren [{m, q, von}], bock {peer, m, von, p, fein, t, p0, f0}}.
## Zu zweit: der Zweite (bock.peer2, von2) schnitzt mit, sein Anteil (hp, hf) geht an den Ersten, der meldet den gemeinsamen Stand.

var main: Node
var bw: Node
var headless := DisplayServer.get_name() == "headless"
const VIERTEL := "res://models/spassviertel.glb"  # art/spassviertel.py
const GLB := "res://models/bauwerk.glb"
const MOTIVE := ["Baer", "Affe", "Totem", "Holzfaeller", "Pilz", "Tukan"]
const NAMEN := {"Baer": "Bär", "Affe": "Affe", "Totem": "Totem", "Holzfaeller": "Holzfäller", "Pilz": "Pilz", "Tukan": "Tukan"}
const KOSTEN := 8
const SAEGE_S := 8.0           # so lange dauert eine Figur nur mit der Kettensäge
const MESSER_S := 22.0         # ... nur mit dem Messer
const BONUS_STERN := 0.0025
const PLATZ := AABB(Vector3(-6.2, 0.1, -5.0), Vector3(13.8, 3.6, 8.0))
const BOCK := Vector3(-4.2, 0, -1.0)
const DREH := Vector3(1.6, 0.36, 0)   # Drehteller im Bock
const VORLAGEN := Vector3(-4.4, 0, 2.2)
const SCHILD := Vector3(0, 0, -4.6)
const SOCKEL := [Vector3(0.0, 0, -1.3), Vector3(2.2, 0, -1.3), Vector3(4.4, 0, -1.3), Vector3(0.0, 0, 2.2), Vector3(2.2, 0, 2.2), Vector3(4.4, 0, 2.2)]
const GANG_Z := 0.45
const REICH := 4.5

var node: Node3D
var rohling: Node3D
var figur_bock: MeshInstance3D
var teller: Node3D
var minis: Array = []
var figuren: Array = []        # MeshInstance3D je Sockel
var schilder: Array = []
var besucher: Array = []       # [{n, k, blase, ziel, halt, i, t}]
var wahl := "Baer"
var schnitzt := false
var hilft := false             # ich bin der Zweite am Bock
var hilfe := [0.0, 0.0]        # mein Anteil seit der letzten Meldung [alles, davon Messer]
var p_lokal := 0.0
var fein_lokal := 0.0
var stand_acc := 0.0
var fx_acc := 0.0
var ton_acc := 0.0
var ego: Node3D
var ego_saege: Node3D
var ego_messer: Node3D
var p_anzeige := 0.0           # Fortschritt am Bock (für alle sichtbar)
var sig := ""
var anim_t := 0.0


func pd() -> Dictionary:
	if not main.prog.has("park"):
		main.prog["park"] = {"figuren": [], "bock": {}}
	return main.prog.park


static func sterne(q: float) -> int:
	return clampi(1 + int((q - 40.0) / 15.0), 1, 5)


func geld_mult() -> float:
	var n := 0
	for f in main.prog.get("park", {}).get("figuren", []):
		n += sterne(float(f.q))
	return 1.0 + BONUS_STERN * n


# ---------------------------------------------------------------- Host

## Rohling aufstellen (kostet Stämme) oder einen liegengebliebenen weiterschnitzen
func starten(s: int, motiv: String, abstand := true) -> bool:
	if not multiplayer.is_server() or not MOTIVE.has(motiv):
		return false
	var p = main._player(s)
	if abstand and (p == null or node == null or main._flat(p.global_position).distance_to(main._flat(node.global_transform * BOCK)) > 6.0):
		return false
	var b: Dictionary = pd().bock
	if int(b.get("peer", 0)) != 0 and int(b.peer) != s and main._player(int(b.peer)) != null:
		if int(b.get("peer2", 0)) not in [0, s] and main._player(int(b.peer2)) != null:
			main._tell(s, "Hier schnitzen schon zwei.")
			return false
		b.peer2 = s
		b.von2 = main._pname(s)
		b.t2 = Time.get_ticks_msec()
		b.merge({"hp": 0.0, "hf": 0.0})  # alter Stand
		main.sync_prog.rpc(main.prog)
		return true
	if b.is_empty():
		var lst: Array = main.carry_list.get(s, [])
		var aus_rucksack := mini(KOSTEN, lst.size())
		if aus_rucksack + main.wood_store < KOSTEN:
			main._tell(s, "Für einen Rohling brauchst du %d Stämme (tragen oder im Holzlager)." % KOSTEN)
			return false
		main._set_carry_list(s, lst.slice(aus_rucksack))
		main.wood_store -= KOSTEN - aus_rucksack
		main._fill_racks()
		b = {"m": motiv, "p": 0.0, "fein": 0.0}
	_dran(b, s)
	pd().bock = b
	main.sync_prog.rpc(main.prog)
	return true


## s führt ab jetzt die Arbeit am Rohling
func _dran(b: Dictionary, s: int) -> void:
	b.peer = s
	b.peer2 = 0
	b.hp = 0.0
	b.hf = 0.0
	b.von = main._pname(s)
	b.t = Time.get_unix_time_from_system()
	b.p0 = float(b.get("p", 0.0))
	b.f0 = float(b.get("fein", 0.0))


## Der Zweite meldet, was er dazu geschnitzt hat. Schneller als sein Werkzeug darf er nicht sein.
@rpc("any_peer", "call_local", "reliable")
func req_hilfe(p: float, fein: float) -> void:
	if not multiplayer.is_server() or not is_finite(p) or not is_finite(fein):
		return
	var b: Dictionary = pd().bock
	if int(b.get("peer2", 0)) != main._sender():
		return
	if main._player(int(b.peer)) == null:  # der Erste ist weg: der Zweite macht allein weiter
		_dran(b, int(b.peer2))
		main.sync_prog.rpc(main.prog)
		return
	var jetzt := Time.get_ticks_msec()
	var s := clampf((jetzt - int(b.t2)) * 0.001, 0.0, 2.0) * 1.2
	b.t2 = jetzt
	fein = clampf(fein, 0.0, s / MESSER_S)
	p = clampf(p, fein, s / SAEGE_S)
	b.hp = float(b.hp) + p
	b.hf = float(b.hf) + fein
	hilfe_fx.rpc_id(int(b.peer), p, fein)


@rpc("authority", "call_local", "reliable")
func hilfe_fx(p: float, fein: float) -> void:
	if schnitzt and not hilft:
		p_lokal += p
		fein_lokal += fein


## Zwischenstand vom Schnitzer (für die anderen und zum Weitermachen)
@rpc("any_peer", "call_local", "unreliable")
func req_stand(p: float, fein: float) -> void:
	if not multiplayer.is_server() or not is_finite(p) or not is_finite(fein):
		return
	var b: Dictionary = pd().bock
	if int(b.get("peer", 0)) != main._sender():
		return
	b.p = clampf(p, 0.0, 0.99)
	b.fein = clampf(fein, 0.0, b.p)
	stand_fx.rpc(b.p, b.fein)


## Weggegangen: der Rohling bleibt stehen, jeder kann weitermachen
@rpc("any_peer", "call_local", "reliable")
func req_pause() -> void:
	if not multiplayer.is_server():
		return
	var b: Dictionary = pd().bock
	var s: int = main._sender()
	if int(b.get("peer2", 0)) == s:
		b.peer2 = 0
		main.sync_prog.rpc(main.prog)
	elif int(b.get("peer", 0)) == s:
		if int(b.get("peer2", 0)) != 0:  # der Zweite macht allein weiter
			_dran(b, int(b.peer2))
		else:
			b.peer = 0
		main.sync_prog.rpc(main.prog)


## Fertig. Gibt den Sockel zurück (-1 = abgelehnt). jetzt: Zeit (Selbsttest)
func fertig(s: int, fein: float, jetzt := -1.0) -> int:
	if not multiplayer.is_server():
		return -1
	var b: Dictionary = pd().bock
	if b.is_empty() or int(b.get("peer", 0)) != s:
		return -1
	if jetzt < 0.0:
		jetzt = Time.get_unix_time_from_system()
	var f0 := float(b.get("f0", 0.0))
	fein = clampf(fein, f0, 1.0)
	var noetig := SAEGE_S * (1.0 - float(b.p0) - float(b.get("hp", 0.0))) + (MESSER_S - SAEGE_S) * maxf(0.0, fein - f0 - float(b.get("hf", 0.0)))  # so lange muss es mindestens gedauert haben
	if jetzt - float(b.t) < noetig * 0.8 - 1.0:
		return -1
	var q := roundf(40.0 + 60.0 * fein)
	var figs: Array = pd().figuren
	var slot := figs.size()
	if slot >= SOCKEL.size():  # voll: die schwächste Figur macht Platz
		slot = 0
		for i in figs.size():
			if float(figs[i].q) < float(figs[slot].q):
				slot = i
	var zwei := float(b.get("hp", 0.0)) > 0.02
	var neu := {"m": str(b.m), "q": q, "von": "%s & %s" % [main._pname(s), b.von2] if zwei else main._pname(s)}
	if slot < figs.size():
		figs[slot] = neu
	else:
		figs.append(neu)
	pd().bock = {}
	main.sync_prog.rpc(main.prog)
	bw.wett.skulptur(s, q)
	main._send_team(0, ("%s haben im Skulpturenpark zusammen einen %s geschnitzt: %s (Qualität %d)" if zwei else "%s hat im Skulpturenpark einen %s geschnitzt: %s (Qualität %d)") % [neu.von, NAMEN[neu.m], "★".repeat(sterne(q)), int(q)])
	fertig_fx.rpc(slot)
	return slot


@rpc("any_peer", "call_local", "reliable")
func req_start(motiv: String) -> void:
	if multiplayer.is_server():
		starten(main._sender(), motiv)


@rpc("any_peer", "call_local", "reliable")
func req_fertig(fein: float) -> void:
	if multiplayer.is_server() and is_finite(fein):
		var s: int = main._sender()
		if fertig(s, fein) < 0:
			var b: Dictionary = pd().bock
			if int(b.get("peer", 0)) == s:  # Rohling bleibt, [E] macht weiter
				b.peer = 0
				b.p = minf(float(b.get("p", 0.0)), 0.9)
				main.sync_prog.rpc(main.prog)
			main._tell(s, "Das ging zu schnell. Schnitz noch ein bisschen weiter!")


# ---------------------------------------------------------------- Effekte

@rpc("authority", "call_local", "unreliable")
func stand_fx(p: float, fein: float) -> void:
	if not schnitzt:
		p_anzeige = p
	elif hilft:
		p_lokal = p
		fein_lokal = fein


@rpc("authority", "call_local", "reliable")
func fertig_fx(slot: int) -> void:
	p_anzeige = 0.0
	if headless or node == null:
		return
	sig = ""
	_zustand()
	var fg: Node3D = figuren[slot]
	var ziel: Vector3 = fg.position
	var a: Vector3 = BOCK + DREH
	var tw := fg.create_tween()
	tw.tween_method(func(t: float): fg.position = a.lerp(ziel, t) + Vector3(0, sin(t * PI) * 3.0, 0), 0.0, 1.0, 1.2)
	tw.tween_callback(func():
		var wp: Vector3 = node.global_transform * (ziel + Vector3(0, 2.0, 0))
		main.confetti_at(wp)
		main.play_sfx("plumps", wp, -2.0, 0.9)
		main.play_sfx("geldregen", wp, 2.0, 1.0))


# ---------------------------------------------------------------- Welt

func bauen() -> void:
	node = Node3D.new()
	node.name = "SkulpturenPark"
	main.add_child(node)
	var bock := _mi("Schnitzbock", BOCK, node, VIERTEL)
	teller = Node3D.new()
	teller.position = DREH
	bock.add_child(teller)
	rohling = _mi("Rohling", Vector3.ZERO, teller)
	figur_bock = _mi("Baer", Vector3.ZERO, teller)
	var vl := _mi("Vorlagen", VORLAGEN, node, VIERTEL)
	for i in MOTIVE.size():
		var m := _mi(MOTIVE[i], Vector3(-1.35 + i * 0.54, 1.04, 0), vl)
		m.scale = Vector3.ONE * 0.22
		m.rotation.y = PI  # schaut nach vorn (zum Betrachter)
		minis.append(m)
	_mi("ParkSchild", SCHILD, node, VIERTEL)
	var sch := Label3D.new()
	sch.font = main.font_bold
	sch.text = "SKULPTURENPARK"
	sch.font_size = 32
	sch.pixel_size = 0.0045
	sch.modulate = Color(0.3, 0.16, 0.06)
	sch.outline_size = 0
	sch.position = SCHILD + Vector3(0, 2.85, -0.11)
	sch.rotation.y = PI
	node.add_child(sch)
	var vt := sch.duplicate() as Label3D
	vt.text = "VORLAGEN"
	vt.font_size = 22
	vt.position = VORLAGEN + Vector3(0, 1.75, 0.13)  # vor dem Kopfbrett (Vorderseite bei z 0.145)
	node.add_child(vt)
	for i in SOCKEL.size():
		var so := _mi("Sockel", SOCKEL[i], node, VIERTEL)
		so.rotation.y = PI if SOCKEL[i].z < 0 else 0.0
		var fg := _mi("Baer", SOCKEL[i] + Vector3(0, 0.75, 0), node)
		fg.rotation.y = so.rotation.y
		fg.visible = false
		figuren.append(fg)
		var l := Label3D.new()
		l.font = main.font_bold
		l.font_size = 14
		l.pixel_size = 0.004
		l.modulate = Color(0.35, 0.2, 0.05)
		l.outline_size = 0
		l.position = Vector3(0, 0.42, -0.475)
		l.rotation.y = PI
		so.add_child(l)
		schilder.append(l)
	var bank := _mi("Parkbank", Vector3(6.6, 0, GANG_Z), node, VIERTEL)
	bank.rotation.y = PI / 2
	var body := StaticBody3D.new()
	node.add_child(body)
	bw._box(body, Vector3(2.2, 0.95, 1.0), BOCK + Vector3(0, 0.47, 0))
	bw._box(body, Vector3(1.1, 0.4, 1.1), BOCK + DREH + Vector3(0, -0.16, 0))
	bw._box(body, Vector3(3.2, 1.1, 0.45), VORLAGEN + Vector3(0, 0.55, 0))
	for x in [-1.6, 1.6]:
		bw._box(body, Vector3(0.3, 3.2, 0.3), SCHILD + Vector3(x, 1.6, 0))
	for s in SOCKEL:
		bw._box(body, Vector3(1.0, 0.75, 1.0), s + Vector3(0, 0.375, 0))
	bw._box(body, Vector3(0.5, 0.5, 2.0), Vector3(6.6, 0.25, GANG_Z))
	for k in 3:
		var n := Node3D.new()
		n.visible = false
		node.add_child(n)
		var km := _mi("Besucher", Vector3.ZERO, n)
		var bl: Label3D = preload("res://sprechblasen.gd").neu(n, 2.4)
		main.laufregel.dazu(n, 1.4, {"fest": true})
		besucher.append({"n": n, "k": km, "blase": bl, "i": k * 3, "halt": 0.0, "t": float(k), "pos": SCHILD + Vector3(0, 0, -1.5 - k * 2.0)})


func _mi(name: String, pos: Vector3, parent: Node3D, glb := GLB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, name)
	mi.position = pos
	parent.add_child(mi)
	return mi


func platz() -> void:
	if node:
		bw.suche(node, PLATZ, [28.0, 31.0, 34.0, 37.0, 40.0, 44.0], 36.0, bw.belegt())


# ---------------------------------------------------------------- Laufend

func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	var s := str(main.prog.get("park", {}))
	if s != sig:
		sig = s
		_zustand()
	if headless:
		return
	var lp = main.local_player
	if lp == null or lp.global_position.distance_to(node.global_position) > 90.0:
		if schnitzt:
			_ende(true)
		return
	anim_t += delta
	_schnitzen(delta)
	_bock_anim(delta)
	_besucher(delta)
	_karte()


func _zustand() -> void:
	var pk: Dictionary = main.prog.get("park", {})
	var figs: Array = pk.get("figuren", [])
	for i in figuren.size():
		var fg: MeshInstance3D = figuren[i]
		fg.visible = i < figs.size()
		(schilder[i] as Label3D).text = ""
		if fg.visible:
			fg.mesh = main.glb_mesh(GLB, str(figs[i].m))
			(schilder[i] as Label3D).text = "%s  %s\n%s" % [NAMEN[str(figs[i].m)], "★".repeat(sterne(float(figs[i].q))), str(figs[i].von)]
	var b: Dictionary = pk.get("bock", {})
	teller.visible = not b.is_empty()
	if not b.is_empty():
		figur_bock.mesh = main.glb_mesh(GLB, str(b.m))
		if not schnitzt:
			p_anzeige = float(b.get("p", 0.0))
	var me := multiplayer.get_unique_id()
	var dabei: bool = not b.is_empty() and me in [int(b.get("peer", 0)), int(b.get("peer2", 0))]
	hilft = dabei and int(b.peer) != me
	if schnitzt and not dabei:
		_ende(false)
	elif not schnitzt and dabei:
		_beginnen(float(b.get("p", 0.0)), float(b.get("fein", 0.0)))


func _bock_anim(delta: float) -> void:
	if not teller.visible:
		return
	var p := p_lokal if schnitzt else p_anzeige
	teller.rotation.y += delta * (0.5 if schnitzt else 0.1)
	rohling.scale = Vector3(1.0 - 0.5 * p, 1.0 - 0.06 * p, 1.0 - 0.5 * p)
	rohling.visible = p < 0.97
	figur_bock.visible = p > 0.08
	figur_bock.scale = Vector3.ONE * lerpf(0.55, 1.0, clampf(p, 0.0, 1.0))


## Ich-Sicht-Schnitzen (nur der Schnitzer selbst)
func _beginnen(p: float, fein: float) -> void:
	var lp = main.local_player
	schnitzt = true
	p_lokal = p
	fein_lokal = fein
	if not lp.first_person:
		lp.toggle_view()
	if main.affen and main.affen.hand != "":
		main.affen.hand = ""
		main.affen.waehle.rpc("")
	if ego == null or not is_instance_valid(ego):
		ego = Node3D.new()
		lp.nah.add_child(ego)
		ego_saege = _mi("Kettensaege", Vector3(0.28, -0.32, -0.6), ego)
		ego_messer = _mi("Messer", Vector3(-0.25, -0.3, -0.5), ego)
		_faust(ego_saege, Vector3(0.06, 0.12, 0.2), false)
		_faust(ego_saege, Vector3(-0.02, 0.15, -0.06), true)
		_faust(ego_messer, Vector3(0.0, -0.01, 0.03), false)
	ego.visible = true
	main.notify_local("SCHNITZEN: [Säge] halten geht schnell. [Messer] halten ist langsam, wird aber schöner. Weggehen = Pause." if main.mobile else "SCHNITZEN: Linksklick = Kettensäge (schnell, grob). Rechtsklick = Messer (langsam, fein, schöner). Weggehen = Pause.")


## Hand am Griff, sonst schweben Säge und Messer vor einem her
func _faust(an: Node3D, ort: Vector3, links: bool) -> void:
	var h: Node3D = main.haende.neue_hand(true, an)
	h.basis = main.haende.hand_basis(Basis.from_euler(Vector3(0.1, 0.0, 0.0)), links)
	h.position = ort
	h.visible = true
	h.set_meta("ellbogen", Vector3(-0.6 if links else 0.7, -1.0, 0.0))
	h.set_meta("grund", h.basis)


## Der Arm bleibt unten, auch wenn die Hand schnitzt. Kippt das Messer nach vorn, kippt die Hand nicht mit, sonst ragt der Ellbogen ins Bild
func _halten(an: Node3D) -> void:
	for h in an.get_children():
		if an == ego_messer:
			h.basis = Basis(Vector3.RIGHT, -an.rotation.x) * (h.get_meta("grund") as Basis)
		main.haende.ellbogen(h, h.get_meta("ellbogen"))


func _ende(pause: bool) -> void:
	schnitzt = false
	if ego and is_instance_valid(ego):
		ego.visible = false
	var lp = main.local_player
	if lp and lp.view_pivot:
		lp.view_pivot.visible = lp.first_person
	if pause:
		req_stand.rpc_id(1, p_lokal, fein_lokal)
		req_pause.rpc_id(1)


func _schnitzen(delta: float) -> void:
	if not schnitzt:
		return
	var lp = main.local_player
	if main._flat(lp.global_position).distance_to(main._flat(node.global_transform * (BOCK + DREH))) > REICH:
		if not hilft:
			main.notify_local("Pause. Der Rohling wartet am Bock, [E] macht weiter.")
		_ende(true)
		return
	lp.view_pivot.visible = false
	var frei: bool = main.overlay_kind == "" and main.steuert()
	var saege := frei and Input.is_action_pressed("chop")
	var messer := frei and not saege and Input.is_action_pressed("shoot")
	var t := anim_t
	ego_saege.visible = not messer
	ego_messer.visible = messer
	# Werkzeug-Animation: Säge rüttelt und drückt nach vorn, Messer zieht Striche
	ego_saege.position = Vector3(0.28, -0.32, -0.6) + (Vector3(sin(t * 60.0) * 0.006, cos(t * 53.0) * 0.006, -0.08 - sin(t * 3.0) * 0.03) if saege else Vector3.ZERO)
	ego_saege.rotation.x = -0.25 if saege else 0.0
	ego_messer.position = Vector3(-0.1, -0.3, -0.5) + (Vector3(sin(t * 9.0) * 0.08, -absf(sin(t * 9.0)) * 0.06, -0.05) if messer else Vector3.ZERO)
	ego_messer.rotation = Vector3(-0.4 - (absf(sin(t * 9.0)) * 0.5 if messer else 0.0), 0.0, sin(t * 9.0) * 0.3 if messer else 0.0)
	_halten(ego_messer if messer else ego_saege)
	var dazu := delta / SAEGE_S if saege else (delta / MESSER_S if messer else 0.0)
	if hilft:
		hilfe = [hilfe[0] + dazu, hilfe[1] + (dazu if messer else 0.0)]
	else:
		p_lokal += dazu
		fein_lokal += dazu if messer else 0.0
	if saege or messer:
		var rp: Vector3 = node.global_transform * (BOCK + DREH + Vector3(0, 1.0 + sin(t * 2.0) * 0.4, 0))
		fx_acc -= delta
		if fx_acc <= 0.0:
			fx_acc = 0.08 if saege else 0.2
			main.chips(rp, Color(0.9, 0.72, 0.45), 6 if saege else 3)
		ton_acc -= delta
		if ton_acc <= 0.0:
			ton_acc = 0.35 if saege else 0.45
			main.play_sfx("bw_saege" if saege else "chop", rp, -6.0 if saege else -10.0, 1.6 if saege else 1.9)
	stand_acc -= delta
	if stand_acc <= 0.0:
		stand_acc = 0.5
		if hilft:
			req_hilfe.rpc_id(1, hilfe[0], hilfe[1])
			hilfe = [0.0, 0.0]
		else:
			req_stand.rpc_id(1, p_lokal, fein_lokal)
	if p_lokal >= 1.0 and not hilft:
		schnitzt = false
		ego.visible = false
		lp.view_pivot.visible = lp.first_person
		req_fertig.rpc_id(1, minf(fein_lokal, 1.0))


## Besucher schlendern durch den Gang, bleiben vor den Figuren stehen und staunen
func _besucher(delta: float) -> void:
	var figs: Array = main.prog.get("park", {}).get("figuren", [])
	var ecke := Vector3(-1.1, 0, -3.0)  # am vorderen Sockel vorbei
	var gang := Vector3(-1.1, 0, GANG_Z)
	var stops := [SCHILD + Vector3(0, 0, -1.2), ecke, gang]
	for i in figs.size():
		stops.append(Vector3(SOCKEL[i].x, 0, GANG_Z + (-0.4 if SOCKEL[i].z < 0 else 0.4)))
	stops.append_array([Vector3(5.6, 0, GANG_Z), gang, ecke])
	for k in besucher.size():
		var v: Dictionary = besucher[k]
		var n: Node3D = v.n
		n.visible = k < figs.size()
		if not n.visible:
			continue
		v.t += delta
		var ziel: Vector3 = stops[int(v.i) % stops.size()]
		var pos: Vector3 = v.pos
		if float(v.halt) > 0.0:
			v.halt -= delta
			(v.k as Node3D).position.y = 0.0
			if float(v.halt) <= 0.0:
				(v.blase as Label3D).visible = false
				v.i = (int(v.i) + 1) % stops.size()
		else:
			var d: Vector3 = ziel - pos
			if d.length() < 0.1:
				var si := int(v.i) - 3
				if si >= 0 and si < figs.size():  # vor einer Figur: hinschauen und staunen
					v.halt = 4.0
					var zu: Vector3 = SOCKEL[si] - pos
					n.rotation.y = atan2(-zu.x, -zu.z)
					if randf() < 0.5:
						(v.blase as Label3D).text = ["Oh!", "Schön!", "Wow!", "Toll geschnitzt!", "Ist das ein %s?" % NAMEN[str(figs[si].m)]][randi() % 5]
						(v.blase as Label3D).visible = true
				else:
					v.halt = 1.5
			else:
				pos += d.normalized() * minf(d.length(), delta * 1.1)
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 6.0))
				(v.k as Node3D).position.y = absf(sin(float(v.t) * 7.0)) * 0.06
		v.pos = pos
		n.position = pos


# ---------------------------------------------------------------- [E], Karte

func _blick(wo: Vector3, reich: float, genau: float) -> float:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return -1.0
	var ziel: Vector3 = node.global_transform * wo
	if lp.global_position.distance_to(ziel) > reich:
		return -1.0
	var d: float = main.interact.blick(ziel, self)
	return d if d > genau else -1.0


func _mini_blick() -> int:
	var best := -1
	var bd := 0.0
	for i in MOTIVE.size():
		var d := _blick(VORLAGEN + Vector3(-1.35 + i * 0.54, 1.2, 0), 3.5, 0.985)
		if d > bd:
			bd = d
			best = i
	return best


func target(_pos: Vector3) -> Array:
	if node == null or schnitzt:
		return []
	var m := _mini_blick()
	if m >= 0:
		return ["bw", "park", "motiv", m]
	if _blick(BOCK + DREH + Vector3(0, 0.9, 0), REICH, 0.85) > 0.0 or _blick(BOCK + Vector3(0, 0.9, 0), 3.5, 0.85) > 0.0:
		var b: Dictionary = main.prog.get("park", {}).get("bock", {})
		if [b.get("peer", 0), b.get("peer2", 0)].any(func(s): return int(s) == 0 or main._player(int(s)) == null):
			return ["bw", "park", "bock"]
	return []


func prompt(t: Array) -> String:
	if str(t[2]) == "motiv":
		return "[E] Motiv wählen: %s" % NAMEN[MOTIVE[int(t[3])]]
	var b: Dictionary = main.prog.get("park", {}).get("bock", {})
	if int(b.get("peer", 0)) != 0 and main._player(int(b.peer)) != null:
		return "[E] Mitschnitzen: %s, zusammen mit %s" % [NAMEN[str(b.m)], str(b.von)]
	if not b.is_empty():
		return "[E] Weiterschnitzen: %s" % NAMEN[str(b.m)]
	return "[E] Schnitzen: %s (%d Stämme)" % [NAMEN[wahl], KOSTEN]


func use(t: Array) -> void:
	if str(t[2]) == "motiv":
		wahl = MOTIVE[int(t[3])]
		var mi: Node3D = minis[int(t[3])]
		var tw := mi.create_tween()
		tw.tween_property(mi, "position:y", 1.3, 0.12)
		tw.tween_property(mi, "position:y", 1.04, 0.2)
		main.play_sfx("klack", mi.global_position, -4.0, 1.4)
		main.notify_local("Motiv: %s. Jetzt [E] am Schnitzbock." % NAMEN[wahl])
		return
	req_start.rpc_id(1, wahl)


func _karte() -> void:
	var s := ""
	var wo := Vector3.ZERO
	var m := _mini_blick()
	if schnitzt:
		var q := roundf(40.0 + 60.0 * (fein_lokal / maxf(p_lokal, 0.01)))
		s = "[b]Schnitzen[/b]  ·  %d %%\nQualität jetzt: [b]%s[/b] (%d)\nLinksklick Kettensäge: schnell, grob. Rechtsklick Messer: langsam, fein." % [int(p_lokal * 100.0), "★".repeat(sterne(q)), int(q)]
		if main.mobile:
			s = s.get_slice("\nLinksklick", 0)  # die Knöpfe heißen Säge und Messer
		wo = BOCK + DREH + Vector3(0.9, 1.8, 0)
	elif m >= 0:
		s = "[b]Vorlage: %s[/b]\n[E] wählt dieses Motiv. Gewählt: %s" % [NAMEN[MOTIVE[m]], NAMEN[wahl]]
		wo = VORLAGEN + Vector3(-1.35 + m * 0.54, 1.7, 0)
	elif _blick(BOCK + Vector3(0, 0.9, 0), 6.0, 0.85) > 0.0 or _blick(BOCK + DREH + Vector3(0, 0.9, 0), 6.0, 0.85) > 0.0:
		s = "[b]Schnitzbock[/b]  ·  Motiv: %s\nRohling: %d Stämme (tragen oder aus dem Holzlager). Mehr Messer = schönere Figur, mehr Sterne." % [NAMEN[wahl], KOSTEN]
		s += "\nParkbonus: [b]+%.2f %%[/b] Holzwert (+0,25 %% je Stern)" % ((geld_mult() - 1.0) * 100.0)
		wo = BOCK + Vector3(-1.4, 1.9, 0)
	else:
		for i in figuren.size():
			if (figuren[i] as Node3D).visible and _blick(SOCKEL[i] + Vector3(0, 1.5, 0), 6.0, 0.97) > 0.0:
				var f: Dictionary = main.prog.park.figuren[i]
				s = "[b]%s[/b] von %s\n%s  Qualität %d" % [NAMEN[str(f.m)], str(f.von), "★".repeat(sterne(float(f.q))), int(f.q)]
				wo = SOCKEL[i] + Vector3(0, 2.6, 0)
				break
	if s != "":
		main.stationen.fremd = [node.global_transform * wo, main.icon_tex("st_werkbank"), s]


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("park")
	var ws: int = main.wood_store
	main.prog.erase("park")
	main.wood_store = 3
	if starten(1, "Totem", false):
		f.append("park start ohne holz")
	main.wood_store = 20
	if not starten(1, "Totem", false) or main.wood_store != 20 - KOSTEN + mini(KOSTEN, main.carry_list.get(1, []).size()):
		f.append("park start %d" % main.wood_store)
	var t0 := float(pd().bock.t)
	if fertig(1, 1.0, t0 + 2.0) != -1:
		f.append("park zu schnell")
	if fertig(1, 0.5, t0 + 30.0) != 0 or int(pd().figuren[0].q) != 70 or not pd().bock.is_empty():
		f.append("park fertig %s" % [pd().figuren])
	if absf(geld_mult() - (1.0 + BONUS_STERN * 3)) > 0.0001:
		f.append("park bonus %.4f" % geld_mult())
	# zu zweit: der Anteil des Zweiten verkürzt die nötige Zeit, und beide Namen stehen am Sockel
	pd().figuren = []
	main.wood_store = 20
	starten(1, "Pilz", false)
	pd().bock.merge({"peer2": 1, "von2": "Tim", "t2": Time.get_ticks_msec() - 2000}, true)
	req_hilfe(9.0, 0.0)
	if absf(float(pd().bock.hp) - 0.3) > 0.02:
		f.append("park Hilfe %s" % [pd().bock])
	pd().bock.hp = 0.6
	if fertig(1, 0.0, float(pd().bock.t) + 2.5) != 0 or not str(pd().figuren[0].von).ends_with(" & Tim"):
		f.append("park zu zweit %s" % [pd().figuren])
	# voll: eine schönere ersetzt die schwächste
	pd().figuren = [{"m": "Baer", "q": 90.0, "von": "A"}, {"m": "Affe", "q": 45.0, "von": "A"}, {"m": "Pilz", "q": 80.0, "von": "A"},
		{"m": "Tukan", "q": 60.0, "von": "A"}, {"m": "Totem", "q": 70.0, "von": "A"}, {"m": "Baer", "q": 75.0, "von": "A"}]
	main.wood_store = 20
	starten(1, "Pilz", false)
	if fertig(1, 1.0, float(pd().bock.t) + 40.0) != 1 or str(pd().figuren[1].m) != "Pilz" or sterne(100.0) != 5 or sterne(40.0) != 1:
		f.append("park ersetzen %s" % [pd().figuren])
	if alt == null:
		main.prog.erase("park")
	else:
		main.prog["park"] = alt
	main.wood_store = ws
	sig = ""
	return f


func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)


func posen() -> void:
	var ma = main
	var pn: Node3D = node
	var voll := func() -> void:
		ma.prog["park"] = {"figuren": [{"m": "Baer", "q": 92.0, "von": "Adrian"}, {"m": "Affe", "q": 70.0, "von": "Lumi"}, {"m": "Totem", "q": 85.0, "von": "Adrian"},
			{"m": "Holzfaeller", "q": 60.0, "von": "Bruno"}, {"m": "Pilz", "q": 50.0, "von": "Lumi"}, {"m": "Tukan", "q": 78.0, "von": "Adrian"}], "bock": {"m": "Totem", "p": 0.45, "fein": 0.2, "peer": 0, "von": "Adrian"}}
		sig = ""
	ma.shot_posen.append(["park", func():
		voll.call()
		ma._pose(pn.global_transform * Vector3(-1.0, 0.5, -8.5), pn.global_transform * Vector3(1.5, 1.2, 0.5), -0.05)])
	ma.shot_posen.append(["park_figuren", func():
		voll.call()
		ma._pose(pn.global_transform * Vector3(-1.2, 0.5, GANG_Z), pn.global_transform * Vector3(4.4, 1.3, GANG_Z), -0.05)])
	ma.shot_posen.append(["park_vorlagen", func(): ma._pose(pn.global_transform * (VORLAGEN + Vector3(0, 0.5, -2.2)), pn.global_transform * (VORLAGEN + Vector3(0, 1.1, 0)), -0.2)])
	ma.shot_posen.append(["park_schnitzen", func():
		voll.call()
		ma._pose(pn.global_transform * (BOCK + DREH + Vector3(0.0, 0.0, -1.6)), pn.global_transform * (BOCK + DREH + Vector3(0, 1.0, 0)), -0.3)
		ma.prog.park.bock.peer = multiplayer.get_unique_id()
		sig = ""])
