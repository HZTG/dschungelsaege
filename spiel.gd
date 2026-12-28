extends Node
## C7 Glück & Spiel groß (Adrian: in der Welt, keine Fenster; nur Spielgeld, keine echten Geld-Glücksspiele):
## - Glücksrad: echtes Rad mit 8 Feldern (Gewinn steht drauf), Stiften am Rand und Zeiger-Klappe, die bei jedem Stift
##   klickt. Es bleibt wirklich auf dem Gewinn-Feld stehen, Konfetti bei Gewinn. Jeden Tag ein Gratis-Dreh pro Spieler.
## - Holz-Auktion: vor der Bühne sitzen Affe, Papagei, Faultier und Tukan auf Bänken und heben ihre Bieter-Schilder,
##   die Gebots-Tafel zählt hoch, der Auktionator-Affe haut "Zum Ersten, Zweiten, Dritten!" mit dem Hammer.
## - Holzfäller-Würfel in der Glücks-Halle: Tisch aus einer Baumscheibe, Würfel-Willi würfelt mit dem Becher gegen dich.
##   Drei Würfel, höhere Summe gewinnt, ein Pasch schlägt alles. Einmal am Tag gratis (Gewinn: Goldfrucht).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/spiel.glb"   # art/c7.py
const FELDER := ["x20", "Niete", "x2", "Obst", "Niete", "x3", "Gold", "Niete"]   # Feld k: Mitte bei k * 45 Grad
const FELD_TEXT := {"x20": "JACKPOT\nx20", "Niete": "Niete", "x2": "x2", "x3": "x3", "Obst": "Obst-\nkorb", "Gold": "Gold-\nfrucht"}
const FELD_HARMLOS := {"x20": "Schatz-\ntruhe", "Niete": "Leer", "x2": "Beutel", "x3": "Großer\nBeutel"}   # Steam: ohne Einsatz gibt es nichts zu verdoppeln
const RAD_ZEIT := 3.0
const STIFTE := 16
const BIETER := ["Affe", "Papagei", "Faultier", "Tukan"]
const TISCH := Vector3(-4.2, 0, -1.6)    # in der Glücks-Halle (lokal)
const WUERFEL_EINSATZ_F := 0.02          # 2 % vom Team-Geld, mindestens 50

# Glücksrad
var scheibe: Node3D
var zeiger: Node3D
var stift_alt := 0
var zeiger_aus := 0.0
# Auktion
var bieter: Array = []                    # [{n, schild}]
var tafel: Label3D
var auktionator: Node3D
var hammer: Node3D
var ruf: Label3D
# Würfel
var tisch: Node3D
var willi: Dictionary
var wuerfel: Array = []                   # 6 Würfel: 0-2 Spieler, 3-5 Willi
var becher: Node3D
var stand = preload("res://stand.gd").new()   # auf Steam statt Rad und Würfeln: Dosenwerfen und Balken-Turm
var wuerfel_frei_ab := 0.0                # Host: Tisch belegt bis


# ---------------------------------------------------------------- Gratis einmal am Tag (pro Spielername)

func heute() -> String:
	return Time.get_date_string_from_system()


func gratis(peer: int, spiel: String) -> bool:
	return str(main.prog.get("gratis", {}).get(spiel, {}).get(main._pname(peer), "")) != heute()


func gratis_weg(peer: int, spiel: String) -> void:
	var g: Dictionary = main.prog.get("gratis", {})
	var s: Dictionary = g.get(spiel, {})
	s[main._pname(peer)] = heute()
	g[spiel] = s
	main.prog["gratis"] = g
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	stand.main = main
	stand.sp = self
	_rad_bauen()
	_auktion_bauen()
	_tisch_bauen()


func _mi(mesh: String, parent: Node3D, p := Vector3.ZERO, file := GLB) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(file, mesh)
	m.position = p
	parent.add_child(m)
	return m


func _schrift(text: String, parent: Node3D, p: Vector3, size: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = c
	l.outline_size = 10
	l.outline_modulate = Color(0.15, 0.08, 0.03)
	l.position = p
	l.rotation.y = PI   # Label schaut nach +Z, die Vorderseite ist -Z
	parent.add_child(l)
	return l


func feld_text(k: int) -> String:
	return FELD_HARMLOS.get(FELDER[k], FELD_TEXT[FELDER[k]]) if main.PLATTFORM.harmlos() else FELD_TEXT[FELDER[k]]


func _rad_bauen() -> void:
	var st: Node3D = main.station_nodes.get("rad")
	if st == null:
		return
	if main.PLATTFORM.harmlos():
		main.wheel.visible = false
		stand.bude_bauen(st)
		return
	scheibe = Node3D.new()
	scheibe.position = Vector3(0, 3.6, -0.85)
	st.add_child(scheibe)
	if main.wheel:
		main.wheel.visible = false
	main.wheel = scheibe   # main.req_spin merkt sich dort "spinning"
	if headless:
		return
	main._hide_meshes(st, [])
	_mi("RadGestell", st, Vector3.ZERO, "res://models/spassviertel.glb")
	_mi("RadScheibe", scheibe)
	for k in FELDER.size():
		var piv := Node3D.new()
		piv.rotation.z = -k * TAU / FELDER.size()
		scheibe.add_child(piv)
		var c := Color(1, 1, 1) if FELDER[k] != "Niete" else Color(0.9, 0.9, 0.85)
		_schrift(feld_text(k), piv, Vector3(0, 0.85, -0.075), 34 if feld_text(k).length() > 2 else 60, c).set_meta("schrift_eng", true)
	zeiger = Node3D.new()
	zeiger.position = Vector3(0, 5.04, -0.98)
	st.add_child(zeiger)
	_mi("RadZeiger", zeiger)


func _auktion_bauen() -> void:
	var st: Node3D = main.station_nodes.get("auktion")
	if st == null or headless:
		return
	var baenke := []
	for x in [3.1, -3.1]:  # links und rechts vom Kreis VERSTEIGERN (kreise.gd), die Tiere schauen zur Mitte und zur Bühne
		var g := Node3D.new()
		g.position = Vector3(x, 0, -4.9)
		g.rotation.y = -1.15 * signf(x)
		st.add_child(g)
		_mi("Bieterbank", g).rotation.y = PI   # Lehne hinten, Blick nach +Z
		baenke.append(g)
	for k in 4:
		var n := Node3D.new()
		n.position = Vector3(0.7 if k % 2 else -0.7, 0.54, 0)
		n.rotation.y = PI
		baenke[k / 2].add_child(n)
		match k:
			0:
				for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
					_mi(pn, n, main.glb_pos("res://models/affe.glb", pn) + Vector3(0, -0.45, 0), "res://models/affe.glb")
				n.scale = Vector3.ONE * 0.85
			1:
				_mi("Papagei", n, Vector3.ZERO, "res://models/papagei.glb")
				n.scale = Vector3.ONE * 1.8
			2:
				for pn in ["FritzKoerper", "FritzKopf", "FritzArm"]:
					_mi(pn, n, main.glb_pos("res://models/faultier.glb", pn) + Vector3(0, -0.35, 0), "res://models/faultier.glb")
				n.scale = Vector3.ONE * 0.75
			3:
				for pn in ["Tukan", "TukanFluegelL", "TukanFluegelR"]:
					_mi(pn, n, Vector3(0.11 if pn == "TukanFluegelL" else (-0.11 if pn == "TukanFluegelR" else 0.0), 0.42 if pn != "Tukan" else 0.0, 0), "res://models/stoerer.glb")
				n.scale = Vector3.ONE * 1.5
		var schild := Node3D.new()
		schild.position = Vector3(0.32, 0.25, -0.1) / n.scale
		n.add_child(schild)
		var sm := _mi("Bieterschild", schild)
		sm.scale = Vector3.ONE / n.scale
		var nr := Label3D.new()
		nr.text = str(k + 1)
		nr.set_meta("schrift_frei", true)  # das Schild ist schon weiß
		nr.font_size = 48
		nr.pixel_size = 0.004 / n.scale.x
		nr.modulate = Color(0.1, 0.05, 0.02)
		nr.outline_size = 0
		nr.position = Vector3(0, 0.52, -0.02) / n.scale
		nr.rotation.y = PI  # auf der weißen Seite, zum Auktionator (war spiegelverkehrt)
		schild.add_child(nr)
		bieter.append({"n": n, "schild": schild, "hoch": 0.0})
	auktionator = Node3D.new()
	auktionator.position = Vector3(0, 1.22, 0.25)
	st.add_child(auktionator)
	for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
		var m := _mi(pn, auktionator, main.glb_pos("res://models/affe.glb", pn), "res://models/affe.glb")
		auktionator.set_meta(pn, m)
	_mi("BandenKrone", auktionator.get_meta("AffeKopf"), Vector3(0, 0.5, 0), "res://models/stoerer.glb")
	hammer = Node3D.new()
	hammer.position = Vector3(0, -0.5, -0.05)
	(auktionator.get_meta("AffeArmR") as Node3D).add_child(hammer)
	var hm := _mi("Hammer", hammer)
	hm.rotation.x = PI
	_mi("HammerBlock", st, Vector3(-0.45, 1.22, -0.55))
	tafel = _schrift("", st, Vector3(0, 2.55, -1.15), 56, Color(1, 0.9, 0.4))
	ruf = preload("res://sprechblasen.gd").neu(st, 2.9)
	ruf.position.z = -0.6
	ruf.visible = true


func _tisch_bauen() -> void:
	var h = main.halle
	if h == null or h.hall == null:
		return
	tisch = Node3D.new()
	tisch.position = TISCH
	h.hall.add_child(tisch)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.85
	cy.height = 1.0
	cs.shape = cy
	cs.position.y = 0.5
	sb.add_child(cs)
	tisch.add_child(sb)
	if main.PLATTFORM.harmlos():
		stand.turm_bauen(tisch)
		willi = main.kurs.ausrufer_bauen(tisch, Vector3(0, 0, 1.15), 0.0) if main.kurs and not headless else {}
		if not headless:
			h._haengeschild("BALKEN-TURM", Color(1, 0.8, 0.35), TISCH + Vector3(0, 3.0, 0.6), 32)
		return
	if headless:
		return
	_mi("WuerfelTisch", tisch)
	for hp in [Vector3(0, 0, -1.25), Vector3(-1.25, 0, 0), Vector3(1.25, 0, 0)]:
		_mi("Hocker", tisch, hp)
	willi = main.kurs.ausrufer_bauen(tisch, Vector3(0, 0, 1.15), 0.0) if main.kurs else {}
	becher = _mi("Becher", tisch, Vector3(0.45, 0.94, 0.4))
	for k in 6:
		var w := _mi("Wuerfel", tisch, _ruhe(k))
		w.rotation.y = randf() * TAU
		wuerfel.append(w)
	h._haengeschild("HOLZFÄLLER-WÜRFEL", Color(1, 0.8, 0.35), TISCH + Vector3(0, 2.6, 0.6), 32)


func _ruhe(k: int) -> Vector3:
	var x := -0.3 + (k % 3) * 0.3
	return Vector3(x, 1.03, -0.3 if k < 3 else 0.25)


# ---------------------------------------------------------------- Glücksrad

## Host: Ergebnis r (wie main.req_spin) -> passendes Feld
func rad_feld(r: float) -> int:
	var art := "Niete" if r < 0.5 else ("x2" if r < 0.7 else ("x3" if r < 0.78 else ("Obst" if r < 0.9 else ("Gold" if r < 0.99 else "x20"))))
	var moegl := []
	for k in FELDER.size():
		if FELDER[k] == art:
			moegl.append(k)
	return moegl.pick_random()


func rad_prompt() -> String:
	if stand.da:
		return stand.prompt(stand.DOSEN)
	if gratis(multiplayer.get_unique_id(), "rad"):
		return "[E] Glücksrad drehen: heute GRATIS!"
	if main.halle.gratis():
		return "Morgen dreht sich das Rad wieder für dich"
	return "[E] Glücksrad drehen (kostet %s)" % main.fmt(main.spin_cost())


## Ziel-Winkel: Feld k steht oben, wenn rotation.z = k * 45 Grad (plus ganze Runden)
func rad_ziel(k: int, von: float) -> float:
	var feld := float(k) * TAU / FELDER.size() + randf_range(-0.35, 0.35) * TAU / FELDER.size()
	return feld + TAU * ceilf((von + TAU * 5.0 - feld) / TAU)


@rpc("authority", "call_local", "reliable")
func rad_dreh(k: int) -> void:
	if scheibe == null:
		return
	var ziel := rad_ziel(k, scheibe.rotation.z)
	var tw := scheibe.create_tween()
	tw.tween_property(scheibe, "rotation:z", ziel, RAD_ZEIT).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tw.tween_callback(func(): _rad_fertig(k))


func _rad_fertig(k: int) -> void:
	scheibe.rotation.z = wrapf(scheibe.rotation.z, 0.0, TAU)
	stift_alt = int(floor(scheibe.rotation.z / (TAU / STIFTE)))
	if headless:
		return
	var p: Vector3 = scheibe.global_position + Vector3(0, 1.0, 0)
	main.float_text(p + Vector3(0, 1.2, 0), feld_text(k).replace("-\n", "").replace("\n", " ") + "!", Color(1, 0.9, 0.3), 90)
	if FELDER[k] == "Niete":
		main.play_sfx("pop", p, -2.0, 0.6)
		return
	main.confetti_at(p + Vector3(0, 0.5, 0))
	main.play_sfx("geldregen", p, 6.0, 1.0)
	if FELDER[k] == "x20":
		for i in 4:
			get_tree().create_timer(0.25 * (i + 1)).timeout.connect(func(): main.confetti_at(p + Vector3(randf_range(-2, 2), randf_range(0, 2), 0)))


func _rad_tick(delta: float) -> void:
	if scheibe == null or zeiger == null:
		return
	var s := int(floor(scheibe.rotation.z / (TAU / STIFTE)))
	if s != stift_alt:  # Stift schlägt an die Klappe: klick
		stift_alt = s
		zeiger_aus = 0.55
		if main.local_player and main.local_player.global_position.distance_to(scheibe.global_position) < 30.0:
			main.play_sfx("ratter", scheibe.global_position + Vector3(0, 1.3, 0), -8.0, 0.9)
	zeiger_aus = move_toward(zeiger_aus, 0.0, delta * 4.0)
	zeiger.rotation.z = -zeiger_aus


# ---------------------------------------------------------------- Auktion

## Host: Hook aus main.req_auction. Gebote steigen bis zum Endpreis (val * mult).
func auktion_start(n: int, val: float, mult: float) -> void:
	var anz := clampi(2 + int(mult * 1.6), 2, 8)
	var gebote := PackedFloat32Array()
	var wer := PackedByteArray()
	var start := val * minf(0.15, mult * 0.5)
	var letzter := -1
	for i in anz:
		var f := float(i + 1) / anz
		gebote.append(start * pow(val * mult / maxf(start, 0.01), f))
		var b := randi() % BIETER.size()
		if b == letzter:
			b = (b + 1) % BIETER.size()
		wer.append(b)
		letzter = b
	auktion_fx.rpc(n, gebote, wer)


@rpc("authority", "call_local", "reliable")
func auktion_fx(n: int, gebote: PackedFloat32Array, wer: PackedByteArray) -> void:
	if headless or tafel == null:
		return
	_ruf("%d Stämme! Wer bietet?" % n)
	tafel.text = "GEBOT\n-"
	for i in gebote.size():
		var t := 0.7 + 3.3 * float(i) / gebote.size()
		var g: float = gebote[i]
		var b: int = wer[i]
		get_tree().create_timer(t).timeout.connect(func():
			tafel.text = "GEBOT\n%s" % main.fmt(g)
			bieter[b].hoch = 1.0
			main.play_sfx("pluck", tafel.global_position, -4.0, 1.0 + i * 0.08)
			_ruf("%s von %s!" % [main.fmt(g), BIETER[b]]))
	var gewinner: String = BIETER[wer[wer.size() - 1]]
	for k in 3:
		get_tree().create_timer(4.3 + k * 0.55).timeout.connect(func():
			_ruf(["Zum Ersten...", "Zum Zweiten...", "Zum DRITTEN!"][k])
			_hammer())
	get_tree().create_timer(6.0).timeout.connect(func():
		_ruf("VERKAUFT an %s!" % gewinner)
		if gebote.size() >= 6:
			main.confetti_at(tafel.global_position + Vector3(0, 1, 0)))


func _ruf(t: String) -> void:
	ruf.text = t
	ruf.set_meta("bis", Time.get_ticks_msec() + 2500)


func _hammer() -> void:
	var arm: Node3D = auktionator.get_meta("AffeArmR")
	var tw := arm.create_tween()
	tw.tween_property(arm, "rotation:x", -2.4, 0.12)
	tw.tween_property(arm, "rotation:x", -0.6, 0.08).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		main.play_sfx("holzblock" if main.sfx.has("holzblock") else "klack", hammer.global_position, 2.0, 0.8)
		main.chips(hammer.global_position, Color(0.8, 0.6, 0.35), 6))
	tw.tween_property(arm, "rotation:x", -1.2, 0.25)


func _auktion_tick(delta: float) -> void:
	if tafel == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	for k in bieter.size():
		var b: Dictionary = bieter[k]
		b.hoch = move_toward(float(b.hoch), 0.0, delta * 0.7)
		var s: Node3D = b.schild
		var h: float = smoothstep(0.0, 0.3, float(b.hoch))
		s.position.y = (0.25 + h * 0.55 + sin(t * 2.0 + k) * 0.02) / b.n.scale.y
		s.rotation.z = -h * 0.2 + sin(t * 9.0) * 0.08 * h
	if ruf.has_meta("bis") and Time.get_ticks_msec() > int(ruf.get_meta("bis")):
		ruf.text = ""
		ruf.remove_meta("bis")


# ---------------------------------------------------------------- Würfel

func einsatz() -> float:
	return maxf(50.0, floorf(main.money * WUERFEL_EINSATZ_F))


func wert(w: Array) -> int:
	return 100 + int(w[0]) if w[0] == w[1] and w[1] == w[2] else int(w[0]) + int(w[1]) + int(w[2])


func _nah(peer: int) -> bool:
	var p = main._player(peer)
	return p != null and tisch != null and main._flat(p.global_position).distance_to(main._flat(tisch.global_position)) < 3.0


## Host: eine Runde. Gibt [Spieler-Würfel, Willi-Würfel, Ergebnis-Text] zurück (leer = ging nicht)
func runde(s: int, abstand := true, wurf := []) -> Array:
	if not multiplayer.is_server() or (abstand and not _nah(s)):
		return []
	var jetzt := Time.get_ticks_msec() / 1000.0
	if abstand and jetzt < wuerfel_frei_ab:
		return []
	var frei := gratis(s, "wuerfel")
	var ehre: bool = not frei and main.halle.gratis()   # ohne Einsatz: nach der ersten Runde geht es um die Ehre
	var e := einsatz()
	if not frei and not ehre and main.money < e:
		main._tell(s, "Nicht genug Team-Geld für den Einsatz (%s)." % main.fmt(e))
		return []
	wuerfel_frei_ab = jetzt + 3.0
	var ich: Array = wurf.slice(0, 3) if wurf.size() == 6 else [randi_range(1, 6), randi_range(1, 6), randi_range(1, 6)]
	var er: Array = wurf.slice(3, 6) if wurf.size() == 6 else [randi_range(1, 6), randi_range(1, 6), randi_range(1, 6)]
	var a := wert(ich)
	var b := wert(er)
	var txt := ""
	if frei:
		gratis_weg(s, "wuerfel")
		if a > b:
			main._give(s, "gold", 2 if a >= 100 else 1)
			txt = "Gratis-Runde gewonnen: %s!" % ("2 Goldfrüchte" if a >= 100 else "eine Goldfrucht")
		else:
			main._give(s, "banane", 1)
			txt = "Gratis-Runde: Willi gewinnt. Zum Trost eine Banane."
	elif ehre:
		txt = "%s gewinnt gegen Willi!" % main._pname(s) if a > b else "Willi gewinnt. Noch eine Runde?"
	else:
		main.money -= e
		if a > b:
			var g := e * (5.0 if a >= 100 else 2.0)
			main.money += g
			txt = "%s gewinnt %s!%s" % [main._pname(s), main.fmt(g), "  PASCH!" if a >= 100 else ""]
		elif a == b:  # sonst gewinnt man auf Dauer immer (1,08 je Einsatz)
			txt = "Gleichstand! Der geht an Willi: %s." % main.fmt(e)
		else:
			txt = "Willi gewinnt %s. Nochmal?" % main.fmt(e)
	main._send_team(0, "")
	wuerfel_fx.rpc(s, PackedByteArray(ich + er), txt, a > b)
	return [ich, er, txt]


@rpc("any_peer", "call_local", "reliable")
func req_wuerfeln() -> void:
	if multiplayer.is_server():
		runde(main._sender())


## Welche Drehung zeigt die Zahl v oben (art/c7.py: +Z oben = 1, -Y vorn = 2 ...)
func dreh(v: int) -> Basis:
	var e: Vector3 = [Vector3.ZERO, Vector3.ZERO, Vector3(PI / 2, 0, 0), Vector3(0, 0, PI / 2), Vector3(0, 0, -PI / 2), Vector3(-PI / 2, 0, 0), Vector3(PI, 0, 0)][clampi(v, 1, 6)]
	return Basis.from_euler(e)


@rpc("authority", "call_local", "reliable")
func wuerfel_fx(peer: int, w: PackedByteArray, txt: String, gewonnen: bool) -> void:
	if headless or wuerfel.size() < 6 or w.size() < 6:
		return
	if main.kurs and not willi.is_empty():
		main.kurs.rufen(willi, ["Dann zeig mal!", "Würfel sind aus Eiche, die lügen nicht!", "Na los, wirf!"].pick_random())
	for k in 6:
		var d: MeshInstance3D = wuerfel[k]
		var start := Vector3(0, 1.5, -1.1) if k < 3 else Vector3(0.45, 1.3, 0.4)
		var ende := _ruhe(k)
		var basis := Basis(Vector3.UP, randf() * TAU) * dreh(w[k])
		var verz := 0.0 if k < 3 else 1.4
		var tw := d.create_tween()
		tw.tween_interval(verz)
		tw.tween_method(func(t: float):
			d.position = start.lerp(ende, t) + Vector3(0, sin(t * PI) * 0.5 + absf(sin(t * PI * 3.0)) * 0.12 * (1.0 - t), 0)
			d.basis = Basis.from_euler(Vector3(t * 13.0, t * 9.0, t * 7.0)).slerp(basis, smoothstep(0.6, 1.0, t)), 0.0, 1.0, 0.9)
		tw.tween_callback(func(): main.play_sfx("wuerfel", d.global_position, -8.0, 1.2))
	if becher:  # Willi schüttelt den Becher
		var bt := becher.create_tween()
		for i in 5:
			bt.tween_property(becher, "position", Vector3(0.45 + (0.06 if i % 2 else -0.06), 1.04, 0.4), 0.12)
		bt.tween_property(becher, "rotation:x", 1.6, 0.15)
		bt.tween_interval(0.5)
		bt.tween_property(becher, "rotation:x", 0.0, 0.2)
		bt.tween_property(becher, "position", Vector3(0.45, 0.94, 0.4), 0.1)
	get_tree().create_timer(2.5).timeout.connect(func():
		var p: Vector3 = tisch.global_position + Vector3(0, 1.8, 0)
		main.float_text(p, txt, Color(1, 0.85, 0.3) if gewonnen else Color(0.9, 0.9, 0.9), 48)
		if gewonnen:
			main.confetti_at(p)
			main.play_sfx("coin", p, 0.0, 1.0)
		if main.kurs and not willi.is_empty():
			main.kurs.rufen(willi, "Glückspilz! Morgen hol ich's mir zurück." if gewonnen else "Hehe! Die Eiche ist auf meiner Seite.")
		if peer == multiplayer.get_unique_id():
			main.notify_local(txt))


func _satz() -> String:
	if stand.da:
		return ["Wer baut den höchsten Balken-Turm? Komm an den Tisch!", "Ruhige Hand, Holzfäller? Dann bau mit mir!", "Lass den Balken los, wenn er genau darüber hängt!"].pick_random()
	if gratis(multiplayer.get_unique_id(), "wuerfel"):
		return ["Heute ist deine erste Runde gratis! Komm an den Tisch!", "Hallo! Heute würfelst du einmal gratis gegen mich!", "Die erste Runde geht heute auf mich, Holzfäller!"].pick_random()
	return ["Drei Würfel, höchste Summe gewinnt. Ein Pasch schlägt alles!", "Würfeln, Holzfäller? Ich hab Zeit.", "Wer gegen Willi würfelt, braucht starke Nerven!"].pick_random()


# ---------------------------------------------------------------- Ziel-Kette, Karte

func target(p: Vector3) -> Array:
	if tisch == null or not tisch.is_inside_tree() or main._flat(p).distance_to(main._flat(tisch.global_position)) > 2.6:
		return []
	return ["spiel", "wuerfel"]


func prompt(_t: Array) -> String:
	if stand.da:
		return stand.prompt(stand.TURM)
	if gratis(multiplayer.get_unique_id(), "wuerfel"):
		return "[E] Holzfäller-Würfel gegen Willi: heute GRATIS!"
	if main.halle.gratis():
		return "Morgen würfelt Willi wieder mit dir" if main.halle.nur_einmal() else "[E] Holzfäller-Würfel gegen Willi, um die Ehre"
	return "[E] Holzfäller-Würfel gegen Willi (Einsatz %s, Sieg x2, Pasch x5, Gleichstand für Willi)" % main.fmt(einsatz())


func use(t: Array) -> void:
	if not prompt(t).begins_with("[E]"):
		return
	if stand.da:
		stand.druecken(stand.TURM)
	else:
		req_wuerfeln.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_stand(k: int, wert: Vector2) -> void:
	if multiplayer.is_server():
		stand.zug(k, main._sender(), wert)


@rpc("authority", "call_local", "reliable")
func stand_fx(k: int, peer: int, art: int, d: PackedFloat32Array, txt: String) -> void:
	stand.fx(k, peer, art, d, txt)


func _process(delta: float) -> void:
	if headless or not main.in_game:
		return
	_rad_tick(delta)
	_auktion_tick(delta)
	stand.tick(delta)
	if main.kurs and not willi.is_empty():
		main.kurs.ausrufer_tick(willi, delta, _satz)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var harm: bool = main.halle.harm
	main.halle.harm = false   # hier gelten die Regeln mit Einsatz
	var alt_g = main.prog.get("gratis")
	var alt_geld: float = main.money
	var alt_inv: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("gratis")
	# Rad: jedes Ergebnis landet auf einem passenden Feld, Ziel-Winkel zeigt genau dieses Feld
	for r in [0.1, 0.6, 0.75, 0.8, 0.95, 0.995]:
		var k := rad_feld(r)
		var z := rad_ziel(k, 1.3)
		var oben := int(roundf(wrapf(z, 0.0, TAU) / (TAU / FELDER.size()))) % FELDER.size()
		if oben != k or z < 1.3 + TAU * 4.0:
			f.append("spiel rad feld %.3f %d %d" % [r, k, oben])
	if FELDER[rad_feld(0.1)] != "Niete" or FELDER[rad_feld(0.995)] != "x20":
		f.append("spiel rad art")
	if not gratis(1, "rad"):
		f.append("spiel gratis")
	gratis_weg(1, "rad")
	if gratis(1, "rad") or not gratis(1, "wuerfel"):
		f.append("spiel gratis weg")
	# Würfel: Gratis-Runde gewonnen -> Goldfrucht, dann Einsatz, Pasch x5, Gleichstand
	main.money = 10000.0
	main.inv[1] = {}
	var r1 := runde(1, false, [6, 5, 4, 1, 2, 3])
	if r1.is_empty() or int(main.inv[1].get("gold", 0)) != 1 or main.money != 10000.0 or gratis(1, "wuerfel"):
		f.append("spiel wuerfel gratis")
	var e := einsatz()
	runde(1, false, [3, 3, 3, 6, 6, 5])
	if absf(main.money - (10000.0 + e * 4.0)) > 0.01:
		f.append("spiel wuerfel pasch %.0f" % main.money)
	var m0: float = main.money
	e = einsatz()
	runde(1, false, [1, 2, 3, 3, 2, 1])
	if absf(main.money - (m0 - e)) > 0.01:
		f.append("spiel wuerfel gleich")
	m0 = main.money
	e = einsatz()
	runde(1, false, [1, 1, 2, 6, 6, 5])
	if absf(main.money - (m0 - e)) > 0.01:
		f.append("spiel wuerfel verloren")
	for v in range(1, 7):  # die Seite mit Zahl v zeigt nach oben
		var n: Vector3 = [Vector3.ZERO, Vector3.UP, Vector3(0, 0, -1), Vector3.RIGHT, Vector3.LEFT, Vector3(0, 0, 1), Vector3.DOWN][v]
		if (dreh(v) * n).distance_to(Vector3.UP) > 0.01:
			f.append("spiel wuerfel seite %d" % v)
	# Auktion: Gebote steigen bis zum Endpreis
	auktion_start(5, 100.0, 2.5)
	if alt_g == null:
		main.prog.erase("gratis")
	else:
		main.prog["gratis"] = alt_g
	main.money = alt_geld
	main.inv[1] = alt_inv
	main.halle.harm = harm
	return f + stand.selbsttest()


func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	if tisch:
		for z in main.stationen._treffer(tisch, alle, AABB(Vector3(-1.5, 0.05, -1.6), Vector3(3.0, 2.3, 3.2))):
			out.append(["tisch", z])
	var st: Node3D = main.station_nodes.get("auktion")
	if st:
		var bank := Node3D.new()
		st.add_child(bank)
		bank.position = Vector3(0, 0, -4.9)
		for z in main.stationen._treffer(bank, alle, AABB(Vector3(-3.7, 0.05, -1.4), Vector3(7.4, 1.8, 2.8))):
			if not st.is_ancestor_of(z):
				out.append(["auktion", z])
		bank.queue_free()
	return out


func posen() -> void:
	var ma = main
	if stand.da:
		return   # Bilder dazu: harmlos_pruef.gd (--naschbild)
	ma.shot_posen.append(["gluecksrad", func():
		var st: Node3D = ma.station_nodes.rad
		ma._pose(st.global_transform * Vector3(0.8, 0.5, -6.5), st.global_transform * Vector3(0, 3.4, 0), 0.05)
		rad_dreh(5)])
	ma.shot_posen.append(["gluecksrad_nah", func():
		var st: Node3D = ma.station_nodes.rad
		ma._pose(st.global_transform * Vector3(0, 3.0, -4.0), st.global_transform * Vector3(0, 3.9, 0), 0.1)])
	ma.shot_posen.append(["auktion", func():
		var st: Node3D = ma.station_nodes.auktion
		ma._pose(st.global_transform * Vector3(3.5, 1.0, -9.0), st.global_transform * Vector3(0, 1.2, -2.5), -0.1)
		auktion_fx(12, PackedFloat32Array([50, 120, 300, 700]), PackedByteArray([0, 1, 2, 3]))
		await get_tree().create_timer(3.9).timeout])
	ma.shot_posen.append(["wuerfeltisch", func():
		ma._pose(tisch.global_transform * Vector3(0.6, 0.6, -3.2), tisch.global_transform * Vector3(0, 1.0, 0), -0.25)
		wuerfel_fx(multiplayer.get_unique_id(), PackedByteArray([6, 6, 6, 2, 4, 1]), "Test", true)
		await get_tree().create_timer(2.6).timeout])
