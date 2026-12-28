extends "res://tier216.gd"
## Update 216 Affen-Weitwurf: Fips trägt einen Helm und will fliegen. [E] an der Scheibe, dann zweimal [E]: Schwung und Winkel.
## Der Zeiger läuft auf jedem Rechner gleich (pendel), geschickt werden nur die beiden Treffer. Der Host rechnet die Weite.
## Eine Runde dauert, bis RUNDE_S lang keiner mehr wirft. Ist man allein, wirft jemand aus dem Camp dagegen.
## Die Tafel zeigt die fünf Besten und den weitesten Wurf draußen im Wald (schleichen.gd ruft wald()).
## Daten: prog.affenwurf {b: {Name: Meter}, w: [Name, Meter]}

const PLATZ := AABB(Vector3(-3.4, 0, -2.0), Vector3(6.8, 3.6, 4.0))
const RINGE := [52.0]
const SCHEIBE := Vector3(1.75, 0, 0.1)
const TAFEL := Vector3(-1.5, 0, 0.9)
const WEIT_MIN := 12.0
const WEIT_VOLL := 88.0
const ZUG_S := 9.0                # so lange darf man zielen
const RUNDE_S := 14.0
const LANDET_S := 2.6
const PREIS_MAX := 3
const GEGNER := ["Opa Ewald", "Bäckerin Berta", "Taucher Tim", "Frieda"]
const RUF := ["Juhuuuu!", "Ich kann fliiiegen!", "Bananen von oben!", "Mama, schau mal!", "Uuuaaaah! Nochmal!"]

var phase := ""                   # "", "kraft", "winkel", "flug", "da"
var wer := 0                      # Nummer des Werfers, -1 = jemand aus dem Camp
var name_ := ""
var uhr := 0.0
var kraft := 0.0
var weite := 0.0
# Host
var runde := {}                   # Name -> beste Weite dieser Runde
var ruhe := 0.0
var gegner := ""
# Bild
var fips := {}
var tafel: Label3D
var fahne: Node3D
var meter: Label3D
var von := Vector3.ZERO
var nach := Vector3.ZERO


func _init() -> void:
	_init_216("affenwurf")
	titel = "Affen-Weitwurf"


func bauen() -> void:
	node = Node3D.new()
	node.name = "AffenWurf"
	main.add_child(node)
	fk.verstecken(self)
	neu("WurfTafel", TAFEL)
	neu("WurfScheibe", SCHEIBE)
	fk.kollision(node, [[Vector3(3.4, 3.0, 0.3), TAFEL + Vector3(0, 1.5, 0)]])
	fk.schild(node, "AFFEN-WEITWURF", TAFEL + Vector3(0, 2.2, -0.075), 62, Color(1, 0.83, 0.35))
	tafel = fk.schild(node, "", TAFEL + Vector3(0, 1.45, -0.075), 40, Color(0.97, 0.94, 0.85))
	if headless:
		return
	fips = FIG.bauen(main, node, "affe", SCHEIBE + Vector3(0, 0.12, 0), 0.0)
	neu("WurfHelm", Vector3(0, 0.3, 0), fips.kopf)
	fahne = neu("WurfFahne", Vector3.ZERO, node)
	fahne.visible = false
	meter = fk.schild(fahne, "", Vector3(0, 1.75, 0), 110, Color(1, 0.88, 0.3))
	meter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	meter.outline_size = 26
	meter.outline_modulate = Color(0.2, 0.1, 0.04)
	meter.visibility_range_end = 200.0
	fahne.visibility_range_end = 200.0
	schreiben()


func daten() -> Dictionary:
	return main.prog.get("affenwurf", {})


func rang() -> Array:
	var b: Dictionary = daten().get("b", {})
	var l := b.keys()
	l.sort_custom(func(x, y): return float(b[x]) > float(b[y]))
	return l.slice(0, 5).map(func(n): return [n, float(b[n])])


func schreiben() -> void:
	var z := []
	for r in rang():
		z.append("%d.  %s  %s" % [z.size() + 1, main.SPRACHE.verdecken(r[0]), tr("%d m") % roundi(r[1])])
	if z.is_empty():
		z = [tr("Noch hat keiner geworfen."), tr("Fips wartet auf der Scheibe!")]
	var w: Array = daten().get("w", [])
	if w.size() == 2:
		z.append(tr("Im Wald: %s, %d m") % [main.SPRACHE.verdecken(w[0]), roundi(w[1])])
	tafel.text = "\n".join(z)


## Zeiger zwischen 0 und 1, wird von Wurf zu Wurf nicht schneller
static func pendel(t: float) -> float:
	return 0.5 - 0.5 * cos(t * 3.4)


## So weit fliegt er. Kraft und Winkel 0 bis 1, beim Winkel ist die Mitte am besten
static func wurf(k: float, w: float) -> float:
	return WEIT_MIN + WEIT_VOLL * pow(clampf(k, 0.0, 1.0), 1.3) * (1.0 - 0.75 * absf(clampf(w, 0.0, 1.0) - 0.5) * 2.0)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_ran() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or phase != "" or not spieler_nah(s, 7.0) or fk.team.quatsch.traeger_von(s) != 0:
		return
	los_fx.rpc(s, main._pname(s))


@rpc("any_peer", "call_local", "reliable")
func req_treffer(k: float, w: float) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or wer != s or not phase in ["kraft", "winkel"] or not is_finite(k) or not is_finite(w):
		return
	_wirf(k, w)


func _wirf(k: float, w: float) -> void:
	var m := snappedf(wurf(k, w) + randf_range(-1.5, 1.5), 0.1)
	flug_fx.rpc(m, RUF.pick_random())


func _host(delta: float) -> void:
	if phase in ["kraft", "winkel"] and uhr > ZUG_S * 2.0 + 1.0 or phase != "" and wer > 0 and main._player(wer) == null:
		aus_fx.rpc()
		return
	if phase in ["kraft", "winkel"] and wer == -1 and uhr > 2.2:
		_wirf(randf_range(0.55, 0.92), randf_range(0.25, 0.75))
		return
	if phase == "da" and uhr > 3.4:
		aus_fx.rpc()
	if phase != "" or runde.is_empty():
		return
	ruhe += delta
	if gegner == "" and runde.size() == 1 and leute(14.0).size() <= 1 and ruhe > 1.0:
		gegner = GEGNER.pick_random()
		main._send_team(0, "%s will es auch einmal versuchen!" % gegner)
		los_fx.rpc(-1, gegner)
		return
	if ruhe > (3.0 if gegner != "" else RUNDE_S):
		_ende()


func _ende() -> void:
	var l := runde.keys()
	l.sort_custom(func(x, y): return runde[x] > runde[y])
	if l.size() > 1:
		main._send_team(0, "Affen-Weitwurf: %s gewinnt mit %d Metern vor %s mit %d Metern!" % [l[0], roundi(runde[l[0]]), l[1], roundi(runde[l[1]])])
		jubel_fx.rpc()
	runde.clear()
	gegner = ""


func _gelandet() -> void:
	ruhe = 0.0
	runde[name_] = maxf(float(runde.get(name_, 0.0)), weite)
	if wer <= 0:
		return
	var d: Dictionary = main.prog.get_or_add("affenwurf", {})
	var b: Dictionary = d.get_or_add("b", {})
	if weite <= float(b.get(name_, 0.0)):
		return
	b[name_] = weite
	if fk.heute_frei(wer, "affenwurf", PREIS_MAX):
		fk.heute_plus(wer, "affenwurf")
		var g: float = fk.preis(1.0)
		main.money += g
		main._tell(wer, "Dein neuer Rekord: %d Meter! +%s Geld" % [roundi(weite), main.fmt(g)])
	main.sync_prog.rpc(main.prog)


## Host, aus schleichen.gd: ein Affe ist draußen im Wald geflogen
func wald(peer: int, m: float) -> void:
	var d: Dictionary = main.prog.get_or_add("affenwurf", {})
	if m > float(d.get("w", ["", 0.0])[1]):
		d["w"] = [main._pname(peer), snappedf(m, 0.1)]
		main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func los_fx(s: int, nm: String) -> void:
	wer = s
	name_ = nm
	phase = "kraft"
	uhr = 0.0
	ruhe = 0.0
	if s > 0:
		pose_an(s, 40.0, _schwung_pose)
	ton("kicher", node.global_position, -4.0, 1.2)


func _schwung_pose(p: Node3D, t: float) -> void:
	if wer != p.peer_id or not phase in ["kraft", "winkel"]:
		fk.team.quatsch.tun.erase(p.peer_id)
		return
	p.arm_r.rotation = Vector3(1.6 + sin(t * 6.8) * 0.6, 0, -0.2)
	p.arm_l.rotation = Vector3(1.6 + sin(t * 6.8) * 0.6, 0, 0.2)


@rpc("authority", "call_local", "reliable")
func flug_fx(m: float, ruf: String) -> void:
	weite = m
	phase = "flug"
	uhr = 0.0
	if wer > 0:
		pose_an(wer, 0.7, func(p: Node3D, t: float): p.arm_r.rotation.x = 3.0 - 2.4 * smoothstep(0.0, 0.3, t))
	von = wo(SCHEIBE + Vector3(0, 1.2, 0))
	nach = wo(SCHEIBE + Vector3(0, 0.1, m))
	ton("wusch", von, -2.0, 1.1)
	if not headless:
		sagt(fips, 1.5, ruf, 2.4)


@rpc("authority", "call_local", "reliable")
func aus_fx() -> void:
	phase = ""
	wer = 0
	if not fips.is_empty():
		fips.n.position = SCHEIBE + Vector3(0, 0.12, 0)
		fips.n.rotation = Vector3.ZERO
		main.chips(fips.n.global_position + Vector3(0, 0.6, 0), Color(0.9, 0.85, 0.7), 10)


@rpc("authority", "call_local", "reliable")
func jubel_fx() -> void:
	if hier(40.0):
		main.play_sfx("fanfare", node.global_position, 0.0)
		main.chips(wo(TAFEL + Vector3(0, 3.0, -0.4)), Color(1, 0.85, 0.3), 30)


func _process(delta: float) -> void:
	if not ort_da():
		return
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	if phase == "flug" and uhr >= LANDET_S:
		phase = "da"
		uhr = 0.0
		if multiplayer.is_server():
			_gelandet()
		if not headless:
			fahne.global_position = nach
			fahne.visible = true
			meter.text = tr("%d m") % roundi(weite)
			main.chips(nach + Vector3(0, 0.4, 0), Color(0.45, 0.65, 0.3), 24)
			ton("plumps", nach, 0.0, 1.2)
			if hier(30.0):
				main.float_text(wo(SCHEIBE + Vector3(0, 2.4, 0)), tr("%s: %d Meter!") % [tr(name_) if wer < 0 else name_, roundi(weite)], Color(1, 0.88, 0.3), 80)
				schreiben()
	if headless:
		return
	schau_zeigen(taste() != "", 760.0, 150.0)
	if hier(60.0) or phase != "":
		_fips(delta)
	if fmod(uhr, 2.0) < delta and hier():
		schreiben()


func _fips(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var a := 0.4
	var b := 0.4
	var bein := 0.0
	fips.k.rotation = Vector3.ZERO
	fips.k.position.y = 0.0
	match phase:
		"kraft", "winkel":  # am Schwanz im Kreis geschleudert
			var w := t * 9.0
			fips.n.position = SCHEIBE + Vector3(cos(w) * 1.15, 1.25, sin(w) * 1.15)
			fips.n.rotation = Vector3(0, -w + PI, 0)
			fips.k.rotation.x = -1.3
			a = 2.8
			b = 2.8
			bein = sin(t * 14.0) * 0.3
		"flug":
			var u := uhr / LANDET_S
			fips.n.global_position = von.lerp(nach, u) + Vector3(0, sin(u * PI) * (6.0 + weite * 0.22), 0)
			fips.n.rotation = Vector3(0, PI, 0)
			fips.k.rotation.x = -1.2 - u * TAU * 2.0
			a = 2.8 + sin(t * 20.0) * 0.4
			b = 2.8 - sin(t * 20.0) * 0.4
		"da":
			fips.n.global_position = nach + Vector3(0.7, 0, 0)
			fips.n.rotation = Vector3(0, sin(t * 3.0) * 0.4, 0)
			fips.k.position.y = absf(sin(t * 9.0)) * 0.35
			a = 2.7
			b = 2.7
		_:
			fips.k.position.y = absf(sin(t * 3.0)) * 0.08
			fips.n.rotation.y = sin(t * 0.7) * 0.5
			b = 2.5 + sin(t * 9.0) * 0.35 if fmod(t, 7.0) < 2.4 else 0.35
	fips.arm_l.rotation = Vector3(a, 0, -0.1)
	fips.arm_r.rotation = Vector3(b, 0, 0.1)
	fips.bein_l.rotation.x = bein
	fips.bein_r.rotation.x = -bein


# ---------------------------------------------------------------- Taste und Anzeige

func taste() -> String:
	return "Jetzt!" if wer == ich_id() and phase in ["kraft", "winkel"] else ""


func druck(an: bool) -> void:
	if not an:
		return
	ton("klack", node.global_position, -6.0, 1.3)
	if phase == "kraft":
		if uhr < 0.25:
			return
		kraft = pendel(uhr)
		phase = "winkel"
		uhr = 0.0
	elif phase == "winkel" and uhr > 0.25:
		req_treffer.rpc_id(1, kraft, pendel(uhr))
		if not multiplayer.is_server():
			phase = "flug"  # wartet auf den Host
			uhr = -5.0


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	var r := Rect2(60, 58, g.x - 120, 32)
	var gut := Rect2(r.position.x + r.size.x * (0.84 if phase == "kraft" else 0.42), r.position.y, r.size.x * 0.16, r.size.y)
	schrift(c, tr("Wie viel Schwung? Ganz rechts ist am stärksten.") if phase == "kraft" else tr("Wie hoch? In der Mitte fliegt er am weitesten."), Vector2(0, 38), 22, Color(1, 0.84, 0.35), g.x, mitte)
	c.draw_rect(r, Color(0.78, 0.36, 0.24))
	c.draw_rect(gut.grow_individual(r.size.x * 0.16, 0, 0.0 if phase == "kraft" else r.size.x * 0.16, 0), Color(0.92, 0.75, 0.3))
	c.draw_rect(gut, Color(0.45, 0.8, 0.38))
	var x := r.position.x + pendel(uhr) * r.size.x
	c.draw_rect(Rect2(x - 5, r.position.y - 7, 10, r.size.y + 14), Color(0.1, 0.05, 0.02))
	c.draw_rect(Rect2(x - 3, r.position.y - 5, 6, r.size.y + 10), Color.WHITE)
	schrift(c, tr("Tippe auf Jetzt!") if main.mobile else tr("Drück [E]"), Vector2(0, 126), 20, Color(1, 0.95, 0.84), g.x, mitte)


func target(_p: Vector3) -> Array:
	return ["wurf"] if node and node.visible and phase == "" and fk.schaut(wo(SCHEIBE + Vector3(0, 0.8, 0)), 4.5, 0.75) else []


func prompt(t: Array) -> String:
	return "" if t[0] == "takt" else "[E] Fips werfen: Wer kommt am weitesten?"


func use(_t: Array) -> void:
	req_ran.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	probe = true
	if wurf(1.0, 0.5) != WEIT_MIN + WEIT_VOLL or wurf(0.0, 0.5) != WEIT_MIN or wurf(1.0, 0.0) >= wurf(1.0, 0.3):
		f.append("affenwurf weite")
	var alt = main.prog.get("affenwurf")
	main.prog.erase("affenwurf")
	var geld: float = main.money
	wer = ich_id()
	name_ = main._pname(wer)
	phase = "kraft"
	for k in 2:
		uhr = 0.9
		druck(true)
	if phase != "flug" or uhr < 0.0:  # der Host wartet nicht auf sich selbst
		f.append("affenwurf: Fips fliegt beim Host nicht los")
	phase = ""
	for m in [30.0, 50.0, 40.0]:
		weite = m
		_gelandet()
	wald(wer, 77.0)
	if rang().size() != 1 or rang()[0][1] != 50.0 or daten().w[1] != 77.0 or runde.get(name_) != 50.0:
		f.append("affenwurf rangliste %s" % [daten()])
	runde.clear()
	wer = 0
	main.money = geld
	main.prog.erase("affenwurf")
	if alt != null:
		main.prog["affenwurf"] = alt
	probe = false
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	main.shot_posen.append(["affenwurf", func():
		main.day_time = 0.45
		main.prog["affenwurf"] = {"b": {"Mia": 81.2, "Holzfaeller": 74.0, "Jonas": 52.5}, "w": ["Mia", 96.0]}
		schreiben()
		main._pose(wo(Vector3(0.5, 0.3, -5.2)), wo(Vector3(0, 0.3, 0)), 0.02)
		await get_tree().create_timer(1.6).timeout])
	main.shot_posen.append(["affenwurf_schwung", func():
		main._pose(wo(SCHEIBE + Vector3(0, 0.3, -3.6)), wo(SCHEIBE), 0.05)
		los_fx(ich_id(), "Mia")
		await get_tree().create_timer(0.9).timeout])
	main.shot_posen.append(["affenwurf_flug", func():
		main._pose(wo(SCHEIBE + Vector3(0, 0.3, -3.6)), wo(SCHEIBE), 0.3)
		flug_fx(60.0, RUF[1])
		await get_tree().create_timer(0.7).timeout])
