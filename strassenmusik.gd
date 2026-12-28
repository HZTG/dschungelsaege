extends "res://spassort.gd"
## Runde 215 Straßenmusik: mit der eigenen Gitarre in der Hand (gitarre.gd, Linksklick) stellt man sich irgendwo im Wald hin. Der Koffer klappt auf,
## eine kleine Spieldose gibt den Takt und die anderen Stimmen, und auf vier Saiten spielt man dazu, was man will: jeder Ton passt zum Akkord
## (bandfrei.ton). Wer vorbeikommt, bleibt stehen, je besser im Takt, desto mehr. Am Ende fliegen Münzen in den Koffer.
## Der Host zählt die Leute. Gemerkt: main.prog.strasse {z: Zonen mit vollem Kreis, n: Auftritte}. Die Leute aus diesen Zonen kommen zum
## Insel-Konzert (inselkonzert.gd). Geld gibt es je Spieler dreimal am Camp-Tag.

const BOX := preload("res://musikbox.gd")
const PASSANTEN := preload("res://passanten.gd")
const FREI := preload("res://bandfrei.gd")
const SATZ := preload("res://bandsatz.gd")
const G := "bandfans215"
const DAUER_MS := 64000
const VOLL := 8                  # so viele Leute passen in den Kreis
const VOLL_HANDY := 5            # so viele sieht man am Handy, gezählt werden alle
const GENUG := 5                 # ab so vielen kennt euch die ganze Zone
const LOHN_AM_TAG := 3
const KOMMT_S := 4.5             # so schnell kommt der Nächste, wenn es gut läuft
const WEG_S := 7.0
const CAMP := 62.0               # näher am Lagerfeuer spielt die Band
const TREFF_MS := 110            # so nah an der Achtel ist es im Takt
const HOER := 34.0
## [Musiker, Name, Bild, so hoch spielt es]
const INSTR := [[SATZ.FRITZ, "Gitarre", "item_gitarre", 60], [SATZ.RONNY, "Bass", "mu_geige", 38], [SATZ.TIKI, "Flöte", "mu_floete", 77], [SATZ.BONGO, "Trommeln", "mu_trommel", 60]]
const SAGT := ["Ich wollte nur Pilze suchen. Jetzt bleibe ich.", "Psst, da spielt jemand!", "Mein Fuß wippt ganz von allein.", "Das Lied kenne ich! Glaube ich.", "Ich komme zu spät zum Essen. Egal!", "Noch lauter, bitte!",
	"Meine Ohren haben heute Geburtstag.", "So schön war der Wald noch nie."]

var spieler := {}                # Spieler -> {w, titel, x, box, koffer, leute, zahl, stoss, seit, kurbel}
# Host
var host_ := {}                  # Spieler -> {freude, kommt, weg, zahl, bis}
# mein Auftritt
var freude := 0.0                # 0 bis 1
var gut := 0
var letzt := -9999
var saite := -1
var oft := 0
var melde_t := 0.0
var wahl := -1


func offen() -> bool:
	return fk.gitarre.meine()


func stand_() -> Dictionary:
	return main.prog.get("strasse", {})


func zonen() -> Array:
	return stand_().get("z", []).map(func(z): return int(z))


# ---------------------------------------------------------------- Host

## Warum geht es hier nicht? "" = es geht
func hindernis(p: Node3D) -> String:
	if p.global_position.distance_to(main._flat(main.FIRE_POS)) < CAMP:
		return "Hier hört man noch die Band am Feuer. Geh ein Stück in den Wald."
	if p.global_position.y > 2.5 or p.global_position.y < -1.0 or main.zone_at(p.global_position) < 1:
		return "Stell dich irgendwo im Wald auf den Boden."
	for s in spieler:
		if s != p.peer_id and (spieler[s].x as Transform3D).origin.distance_to(p.global_position) < 24.0:
			return "Hier spielt schon jemand. Geh ein Stück weiter."
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_los(i: int, titel: String) -> void:
	if host():
		var s: int = main._sender()
		var nein := beginnen(s, i, titel)
		if nein != "":
			main._tell(s, nein)


func host() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.is_server()


func beginnen(s: int, i: int, titel: String) -> String:
	var p = main._player(s)
	if p == null or i < 0 or i >= INSTR.size() or spieler.has(s) or not fk.gitarre.hat(main._pname(s)) or not titel in fk.bandheld.lieder():
		return "Das geht gerade nicht."
	var nein := hindernis(p)
	if nein != "":
		return nein
	host_[s] = {"freude": 0.0, "kommt": 2.0, "weg": 0.0, "zahl": 0, "bis": Time.get_ticks_msec() + DAUER_MS + BOX.VORLAUF}
	los.rpc(s, i, titel, Transform3D(Basis(Vector3.UP, p.model.global_rotation.y if p.get("model") else 0.0), main._flat(p.global_position)), 0)
	return ""


## Mein Rechner sagt einmal in der Sekunde, wie gut es läuft
@rpc("any_peer", "call_local", "unreliable_ordered")
func req_freude(f: float) -> void:
	var s: int = main._sender()
	if host() and host_.has(s) and is_finite(f):
		host_[s].freude = clampf(f, 0.0, 1.0)


@rpc("any_peer", "call_local", "reliable")
func req_ende() -> void:
	if host():
		ende(main._sender(), false)


func ende(s: int, ganz: bool) -> void:
	if not host_.has(s):
		return
	var n: int = host_[s].zahl
	host_.erase(s)
	var geld := 0.0
	if ganz and n > 0:
		var d: Dictionary = stand_().duplicate(true)
		d["n"] = int(d.get("n", 0)) + 1
		if fk.heute_frei(s, "strasse", LOHN_AM_TAG):
			fk.heute_plus(s, "strasse")
			geld = fk.preis(0.5 * n)
			main.money += geld
		var z: int = main.zone_at((spieler[s].x as Transform3D).origin) if spieler.has(s) else 0
		if n >= GENUG and z > 0 and not z in zonen():
			d["z"] = zonen() + [z]
			main._send_team(0, "Zone %d ist jetzt Fan von euch! Ihr habt %d Zonen auf eurer Seite." % [z, d.z.size()])
		main.prog["strasse"] = d
		main.sync_prog.rpc(main.prog)
		fk.erfahrung.geben(s, "lied")
	schluss.rpc(s, n, geld, ganz)


func _host(delta: float) -> void:
	for s in host_.keys():
		var h: Dictionary = host_[s]
		var p = main._player(s)
		if p == null or not spieler.has(s) or p.global_position.distance_to((spieler[s].x as Transform3D).origin) > 5.0:
			ende(s, false)
			continue
		if Time.get_ticks_msec() > h.bis:
			ende(s, true)
			continue
		var war: int = h.zahl
		if h.freude > 0.3 and h.zahl < VOLL:
			h.kommt -= delta * (0.6 + 0.7 * h.freude)
			if h.kommt <= 0.0:
				h.kommt = KOMMT_S
				h.zahl += 1
		h.weg = h.weg + delta if h.freude < 0.08 else 0.0
		if h.weg > WEG_S and h.zahl > 0:
			h.weg = 0.0
			h.zahl -= 1
		if h.zahl != war:
			zahl.rpc(s, h.zahl)


func fuer_neue(id: int) -> void:
	for s in spieler:
		var d: Dictionary = spieler[s]
		los.rpc_id(id, s, d.i, d.titel, d.x, maxi(1, d.box.jetzt() + BOX.VORLAUF))
		zahl.rpc_id(id, s, d.zahl)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func los(s: int, i: int, titel: String, x: Transform3D, ab: int) -> void:
	var nr_: int = fk.bandheld.lieder().find(titel)
	if nr_ < 0 or i < 0 or i >= INSTR.size():
		return
	_weg(s)
	var k := Node3D.new()
	k.transform = x
	main.add_child(k)
	var box := BOX.new()
	k.add_child(box)
	box.position = Vector3(0.9, 0.2, -0.9)
	box.bauen(main, 12, 7.0, HOER)
	box.nur = range(7).filter(func(w): return w != INSTR[i][0])
	box.db = -3.0
	box.bis = DAUER_MS
	box.los(titel, fk.bandheld.BN.laenger(fk.bandheld._noten(nr_)), ab)
	var d := {"i": i, "w": INSTR[i][0], "titel": titel, "x": x, "box": box, "koffer": k, "leute": PASSANTEN.new(main), "zahl": 0, "stoss": [0.0, 0.0, 0.0, 0.0], "kurbel": null, "muenzen": 0}
	d.leute.hin = x.origin
	spieler[s] = d
	if not headless:
		fk.teil(k, G, "Koffer", Vector3(-0.35, 0.02, -1.35), 0.0, 1.15)
		fk.teil(k, G, "Spieldose", Vector3(0.95, 0, -0.75), -0.4)
		d.kurbel = fk.teil(k, G, "Kurbel", Vector3(1.13, 0.2, -0.68), -0.4)
		k.scale = Vector3.ONE * 0.05
		k.create_tween().tween_property(k, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if s == main._my_id():
		freude = 0.0
		gut = 0
		letzt = -9999
		saite = -1
		fk.viersaiten.nimm(self)


@rpc("authority", "call_local", "reliable")
func zahl(s: int, n: int) -> void:
	if not spieler.has(s):
		return
	var d: Dictionary = spieler[s]
	d.zahl = n
	if headless:
		return
	var da: Array = d.leute.liste.filter(func(f): return not f.has("weg"))
	var soll := mini(n, VOLL_HANDY if main.mobile else VOLL)
	while da.size() < soll:
		var k := 0
		while da.any(func(f): return f.i == k):
			k += 1
		var ziel: Vector3 = platz(d.x, k)
		var her := (ziel - (d.x as Transform3D).origin).normalized().rotated(Vector3.UP, 0.5 if k % 2 else -0.5)
		var f: Dictionary = d.leute.dazu(k, ziel + her * 15.0, ziel)
		da.append(f)
		f["neu"] = true
	while da.size() > soll:
		_geht(d, da.pop_back())


## Halbkreis vor dem Koffer, von der Mitte nach außen
static func platz(x: Transform3D, k: int) -> Vector3:
	var w: float = [0.0, 0.42, -0.42, 0.84, -0.84, 0.2, -0.22, 0.64][k]
	return x * (Vector3(0, 0, -1).rotated(Vector3.UP, w) * (3.4 if k < 5 else 4.6))


func _geht(d: Dictionary, f: Dictionary) -> void:
	d.leute.schick(f, f.n.position + (f.n.position - (d.x as Transform3D).origin).normalized() * 16.0, true)


## Ein Ton von Spieler s. p: Tonhöhe
@rpc("any_peer", "call_remote", "unreliable_ordered")
func ton(st: int, p: int) -> void:
	_klingt(multiplayer.get_remote_sender_id(), clampi(st, 0, 3), clampi(p, 0, 100))


func _klingt(s: int, st: int, p: int) -> void:
	if not spieler.has(s):
		return
	var d: Dictionary = spieler[s]
	d.stoss[st] = 1.0
	var war: float = d.box.db
	d.box.db = 3.0
	d.box._ton(d.w, p, 420, 100 | SATZ.LEAD)
	d.box.db = war


@rpc("authority", "call_local", "reliable")
func schluss(s: int, n: int, geld: float, ganz: bool) -> void:
	if not spieler.has(s):
		return
	var d: Dictionary = spieler[s]
	spieler.erase(s)
	d.box.stopp()
	if s == main._my_id():
		fk.viersaiten.lass(self)
		schau_zeigen(false)
	if headless:
		d.koffer.queue_free()
		return
	var l: RefCounted = d.leute
	gehend.append(l)
	if ganz and n > 0:
		for f in l.liste:
			f.klatsch = 2.6
		if _nah(d):
			main.play_sfx("applaus", d.x.origin, -3.0)
		_muenzen(d, n * 2)
		if s == main._my_id():
			main.notify_local(tr("%d Leute sind stehen geblieben und haben dir zugehört.") % n + (" " + tr("Im Koffer liegen %s Geld.") % main.fmt(geld) if geld > 0.0 else " " + tr("Münzen gibt es morgen wieder, der Applaus gehört dir.")))
	elif s == main._my_id() and ganz:
		main.notify_local("Heute ist hier keiner vorbeigekommen. Drück im Takt auf alle vier Saiten, dann werden die Leute neugierig.")
	var k: Node3D = d.koffer
	get_tree().create_timer(3.4).timeout.connect(func():
		for f in l.liste:
			if not f.has("weg"):
				_geht(d, f)
		if is_instance_valid(k):
			var tw := k.create_tween()
			tw.tween_property(k, "scale", Vector3.ONE * 0.05, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(k.queue_free))


var gehend: Array = []           # Leute, die nach dem Schluss noch nach Hause laufen


func _nah(d: Dictionary) -> bool:
	return main.local_player != null and main.local_player.global_position.distance_to((d.x as Transform3D).origin) < 60.0


## Münzen fliegen von den Leuten in den offenen Koffer und bleiben darin liegen
func _muenzen(d: Dictionary, n: int) -> void:
	var von: Array = d.leute.liste.filter(func(f): return f.da)
	if von.is_empty() or not _nah(d):
		return
	for k in n:
		var m: MeshInstance3D = fk.teil(d.koffer, G, "Muenze", Vector3.ZERO)
		m.visible = false
		var a: Vector3 = (d.x as Transform3D).affine_inverse() * (von[k % von.size()].n.position + Vector3(0, 1.2, 0))
		var b := Vector3(-0.35 + randf_range(-0.42, 0.42), 0.1 + 0.012 * (d.muenzen % 5), -1.35 + randf_range(-0.12, 0.12))
		d.muenzen += 1
		var tw := m.create_tween()
		tw.tween_interval(0.11 * k)
		tw.tween_callback(func(): m.visible = true)
		tw.tween_method(func(t: float):
			m.position = a.lerp(b, t) + Vector3(0, sin(t * PI) * 1.3, 0)
			m.rotation = Vector3(t * 15.0, k, 0) if t < 1.0 else Vector3(0, k, 0), 0.0, 1.0, 0.6)
		tw.tween_callback(func(): main.play_sfx("coin", m.global_position, -9.0, randf_range(0.95, 1.25)))


func _weg(s: int) -> void:
	if spieler.has(s):
		spieler[s].leute.leeren()
		spieler[s].koffer.queue_free()
		spieler.erase(s)


# ---------------------------------------------------------------- Mein Spiel

## [E] oder Esc (viersaiten.gd)
func aufhoeren() -> void:
	req_ende.rpc_id(1)


## Ist t (ms) nah an einer Achtel?
static func im_takt(sch: PackedInt32Array, t: int) -> bool:
	if sch.is_empty():
		return false
	var i: int = SATZ.schlag_nr(sch, t) * 4
	var halb: float = sch[i + 1] * 0.5
	var r := fposmod(float(t - sch[i]), halb)
	return minf(r, halb - r) < minf(TREFF_MS, halb * 0.33)


func zupf(st: int, an: bool) -> void:
	var ich: int = main._my_id()
	if not an or not spieler.has(ich):
		return
	var d: Dictionary = spieler[ich]
	var t: int = d.box.jetzt()
	if d.box.lied.is_empty() or t < 0 or t - letzt < 90:
		return
	oft = oft + 1 if st == saite and t - letzt < 420 else 0
	freude = minf(1.0, freude + (0.05 if im_takt(d.box.lied.schlag, t) else 0.018) * (1.0 if st != saite else 0.7))
	letzt = t
	saite = st
	gut += 1
	var p: int = FREI.ton(d.box.lied, d.w, st, t, INSTR[d.i][3], oft)
	_klingt(ich, st, p)
	ton.rpc(st, p)
	if gut % 4 == 0 and is_instance_valid(d.kurbel):
		main.chips(d.x * Vector3(0, 1.4, -0.4), fk.bandheld.BAHN.FARBEN[st], 3)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	if host():
		_host(delta)
	for l in gehend.duplicate():
		l.tick(delta, 0.0, 0.0, true)
		if l.liste.is_empty():
			gehend.erase(l)
	for s in spieler:
		var d: Dictionary = spieler[s]
		for i in 4:
			d.stoss[i] = maxf(0.0, d.stoss[i] - delta * 6.0)
		if headless:
			continue
		d.leute.tick(delta, d.box.puls(), 0.2 + 0.08 * d.zahl, not d.box.laeuft)
		if is_instance_valid(d.kurbel) and d.box.laeuft:
			d.kurbel.rotation.x += delta * 4.0
		for f in d.leute.liste:
			if f.da and f.has("neu"):   # gerade angekommen: ein Satz und eine Münze
				f.erase("neu")
				if _nah(d):
					sagt(f, 2.4, SAGT[f.i], 3.0)
					_muenzen(d, 1)
	if headless:
		return
	var ich: int = main._my_id()
	if not spieler.has(ich):
		return
	if spieler[ich].box.jetzt() > 0:
		freude = maxf(0.0, freude - delta * 0.055)
	melde_t -= delta
	if melde_t <= 0.0:
		melde_t = 1.0
		req_freude.rpc_id(1, freude)
	schau_zeigen(true, 620.0, 118.0 if main.mobile else 186.0)


func malen(c: Control, g: Vector2) -> void:
	var d: Dictionary = spieler.get(main._my_id(), {})
	if d.is_empty():
		return
	brett(c, Rect2(Vector2.ZERO, Vector2(g.x, 118.0)))
	schrift(c, tr("Spiel, was du willst. Alles klingt gut!") if d.zahl < 1 else tr("%d von %d Leuten bleiben stehen") % [d.zahl, VOLL], Vector2(18, 36), 22, Color(1.0, 0.95, 0.84), g.x - 36, HORIZONTAL_ALIGNMENT_CENTER)
	var r := Rect2(g.x * 0.5 - 170, 50, 340, 16)
	c.draw_rect(r.grow(3), Color(0.2, 0.1, 0.04))
	c.draw_rect(r, Color(0.42, 0.27, 0.15))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * freude, r.size.y)), Color(1.0, 0.82, 0.3))
	c.draw_rect(Rect2(r.position.x + r.size.x * 0.3, r.position.y - 3, 3, 22), Color(1.0, 0.95, 0.84))
	schrift(c, tr("Der Strich ist geschafft, die Leute kommen!") if freude > 0.3 else tr("Drück im Takt, dann werden die Leute neugierig."), Vector2(18, 96), 17, Color(1.0, 0.95, 0.84), g.x - 36, HORIZONTAL_ALIGNMENT_CENTER)
	fk.viersaiten.malen(c, Vector2(g.x * 0.5, 124.0))


# ---------------------------------------------------------------- Fenster (aus gitarre.fill)

func kachel(o: Control) -> void:
	var nein := hindernis(main.local_player)
	main.guistil.kachel(o, "mu_banjo", main.guistil.GOLD, "Straßenmusik", "Klapp den Koffer auf und spiel mitten im Wald. Wer vorbeikommt, bleibt stehen." if nein == "" else nein,
		[["Koffer aufklappen", nein == "", func(): fk.oeffnen(self, main.local_player.global_position)]], "card" if nein == "" else "card_off", -1, true)


func fill() -> void:
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "STRASSENMUSIK"
	var l: Array = fk.bandheld.lieder()
	if wahl < 0 or wahl >= l.size():
		wahl = randi() % l.size()
	g.hinweis(o, "Die Spieldose spielt das Lied, du spielst dazu, was du willst. Ab %d Leuten im Kreis ist die ganze Zone euer Fan." % GENUG)
	var z := zonen()
	var ka: PanelContainer = g.kachel(o, fk.bandheld.lied_bild(l[wahl]), g.GOLD, l[wahl], "Dieses Lied steckt in der Spieldose.", [["Anderes Lied", true, func():
		wahl = (wahl + 1) % l.size()
		main._fill_overlay()]], "card", -1, true)
	g.balken(g.spalte(ka), z.size(), main.MAX_ZONE, tr("%d von %d Zonen sind eure Fans") % [z.size(), main.MAX_ZONE])
	var ra: GridContainer = g.raster(o, 2)
	for i in INSTR.size():
		g.kachel(ra, INSTR[i][2], g.GOLD, INSTR[i][1], "", [["Losspielen", true, func():
			main.open_overlay("")
			req_los.rpc_id(1, i, l[wahl])
			wahl = -1]])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var x := Transform3D(Basis.IDENTITY, Vector3(200, 0, 0))
	for a in VOLL:
		for b in a:
			if platz(x, a).distance_to(platz(x, b)) < 1.0:
				f.append("strassenmusik: Platz %d und %d stoßen zusammen" % [a, b])
	var war := [main.prog.get("strasse"), main.prog.get("gitarre"), main.prog.get("tag_limit"), main.money, main.local_player.position]
	var lied: String = fk.bandheld.lieder()[0]
	main.prog.erase("strasse")
	main.prog["gitarre"] = {fk.ich(): {"hat": false, "n": 0}}
	main.local_player.position = Vector3(main.FIRE_POS.x + 90.0, 0.2, main.FIRE_POS.z + 20.0)
	if beginnen(1, 1, lied) == "":
		f.append("strassenmusik: ohne Gitarre")
	main.prog["gitarre"] = {fk.ich(): {"hat": true, "n": 3}}
	main.local_player.position = main.FIRE_POS + Vector3(10, 0, 0)
	if beginnen(1, 1, lied) == "":
		f.append("strassenmusik: mitten im Camp")
	main.local_player.position = Vector3(main.FIRE_POS.x + 90.0, 0.2, main.FIRE_POS.z + 20.0)
	var nein := beginnen(1, 1, lied)
	if nein != "" or not spieler.has(1) or fk.viersaiten.wer != self:
		f.append("strassenmusik: beginnt nicht (%s)" % nein)
	else:
		var d: Dictionary = spieler[1]
		var sch: PackedInt32Array = d.box.lied.schlag
		if not im_takt(sch, sch[8]) or not im_takt(sch, sch[8] + sch[9] / 2) or im_takt(sch, sch[8] + sch[9] / 4):
			f.append("strassenmusik: Takt")
		freude = 0.0
		for k in 40:   # vier Töne in der Sekunde, genau im Takt
			d.box.start = Time.get_ticks_msec() - sch[k * 4 + 32]
			zupf(k % 4, true)
			freude -= 0.055 * sch[k * 4 + 33] * 0.001
		if freude < 0.5:
			f.append("strassenmusik: im Takt gespielt, aber nur %.2f Freude" % freude)
		host_[1].freude = 0.8
		for k in 60:
			_host(1.0)
		if host_[1].zahl != VOLL or d.zahl != VOLL:
			f.append("strassenmusik: nur %d Leute" % d.zahl)
		host_[1].freude = 0.0
		for k in 9:
			_host(1.0)
		if host_[1].zahl != VOLL - 1:
			f.append("strassenmusik: ohne Musik bleiben alle")
		host_[1].bis = 0
		_host(0.1)
		if spieler.has(1) or zonen().size() != 1 or main.money <= war[3] or fk.viersaiten.wer != null:
			f.append("strassenmusik: Ende %s" % [stand_()])
		var g: float = main.money
		beginnen(1, 0, lied)
		host_[1].zahl = 6
		main.local_player.position += Vector3(20, 0, 0)
		_host(0.1)
		if spieler.has(1) or main.money != g:
			f.append("strassenmusik: weggelaufen und trotzdem Geld")
	for k in 3:
		var key: String = ["strasse", "gitarre", "tag_limit"][k]
		if war[k] == null:
			main.prog.erase(key)
		else:
			main.prog[key] = war[k]
	main.money = war[3]
	main.local_player.position = war[4]
	return f


func posen() -> void:
	var ma = main
	var spiel := func(i: int, n: int):
		var o := Vector3.INF
		ma.unlocked_zone = maxi(ma.unlocked_zone, 2)
		for k in range(2, 9):
			var q: float = lerpf(ma.ZR[1], ma.ZR[2], k * 0.1)
			if o == Vector3.INF:
				o = fk.vogelband.stelle(ma._at_q(ma.trail_angle(2, q), q), 4.0, 24.0, 3.0)
		ma.day_time = 0.45
		ma.prog["gitarre"] = {fk.ich(): {"hat": true, "n": 3}}
		if not spieler.has(1):
			ma._pose(o, o + Vector3(0, 0, 8), -0.1)
			await get_tree().create_timer(0.8).timeout
			var nein := beginnen(1, i, fk.bandheld.lieder()[2])
			if nein != "":
				print("STRASSE geht nicht: ", nein)
		if spieler.has(1):
			host_[1].bis = Time.get_ticks_msec() + 900000   # die Bilder dauern lange
			host_[1].kommt = 999.0
			host_[1].freude = 0.7
			host_[1].zahl = n
			zahl(1, n)
			freude = 0.7
	ma.shot_posen.append(["sm_bass", func():
		await spiel.call(1, 8)
		await get_tree().create_timer(7.0).timeout
		for k in 3:
			freude = 0.7
			zupf(k, true)
			await get_tree().create_timer(0.2).timeout])
	ma.shot_posen.append(["sm_seite", func():
		var c := Camera3D.new()
		ma.add_child(c)
		var x: Transform3D = spieler[1].x if spieler.has(1) else Transform3D.IDENTITY
		c.look_at_from_position(x * Vector3(5.2, 2.6, 1.6), x * Vector3(0, 0.9, -1.8))
		c.fov = 55.0
		c.make_current()
		zupf(1, true)
		await get_tree().create_timer(0.3).timeout])
	ma.shot_posen.append(["sm_ende", func():
		if host_.has(1):
			host_[1].bis = 0
		await get_tree().create_timer(1.5).timeout])
	ma.shot_posen.append(["sm_fenster", func():
		if ma.local_player.cam:
			ma.local_player.cam.make_current()
		ma.prog["strasse"] = {"z": [1, 2, 4, 7], "n": 6}
		await fk.zeig_fenster(self, ma.local_player.global_position)])
