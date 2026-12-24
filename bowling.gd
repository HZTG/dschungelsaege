extends "res://spassort.gd"
## Update 169 Bäume-Bowling: ein runder Stamm, zehn Fässer, alle schauen zu.
## - [E] an der Tafel: mitmachen. Allein spielt man gegen den Affen Bobo, sonst reihum mit bis zu vier Leuten. Drei Runden, je zwei Würfe.
## - Ein Knopf, zweimal: erst bleibt der Pfeil stehen (wohin), dann der Zeiger (wie fest). Am besten trifft man die grüne Mitte.
## - Alle zehn auf einmal: fünf Punkte extra. Zuschauer auf der Seite raunen, hüpfen und jubeln.
## Der Host rechnet den ganzen Wurf voraus (wurf_rechnen) und schickt nur, welches Fass wann wohin fällt.
## Daten: main.prog.bowling {rek: [Punkte, Name]}

const PLATZ := AABB(Vector3(-3.2, 0, -8.7), Vector3(6.4, 2.7, 17.4))
const RINGE := [58.0]
const RUNDEN := 3
const WARTE_S := 14.0
const ZIEL_S := 25.0                    # so lange hat man Zeit zum Werfen
const START_Z := -7.2
const LINIE_Z := -5.6
const SPITZE := Vector2(0, 3.6)         # vorderstes Fass
const REIHE_Z := 0.62
const REIHE_X := 0.62
const BREIT := 1.3                      # halbe Laufbahn
const STAMM_B := 0.47                   # halbe Breite vom Stamm
const STAMM_R := 0.36
const FASS_R := 0.27
const BODEN := 0.13
const PREIS_MAX := 3
const GAESTE := [["affe", 0, "Hut_faeller"], ["holz", 4, "Hut_pflanzer"], ["affe", 0, ""], ["holz", 7, "Hut_koehler"], ["affe", 0, "Hut_saeger"], ["holz", 2, ""]]
const RUFE := ["Ooooh!", "Rumms!", "Weiter so!", "Der rollt gut!", "Juhu!"]

var phase := ""                 # "", "warte", "ziel", "kraft", "rollt", "ende"
var leute: Array = []           # [[Nummer (0 = Bobo), Name, Punkte], ...]
var dran := 0
var runde := 0
var wurf := 0
var steht: Array = []           # zehn mal true/false
var uhr := 0.0
var ziel := 0.0                 # -1 bis 1, festgehalten
var bahn := {}                  # laufender Wurf {x, dx, v, fall: [[Fass, s, Richtung], ...], ende}
var meldung := ""
# Host
var warte := 0.0
var bobo := [0.0, 0.0]
# Bild
var faesser: Array = []
var stamm: Node3D
var pfeil: Node3D
var tafel: Label3D
var gaeste: Array = []
var affe: Dictionary = {}
var krach := {}


func _init() -> void:
	_init_ort(1)


static func fass_ort(i: int) -> Vector2:
	var r := 0
	var k := i
	while k > r:
		k -= r + 1
		r += 1
	return SPITZE + Vector2((k - r * 0.5) * REIHE_X, r * REIHE_Z)


func pendel(s: float) -> float:  # läuft gleichmäßig hin und her, -1 bis 1
	return pingpong(s * 1.25 + 0.5, 2.0) - 1.0


# ---------------------------------------------------------------- Der Wurf

## x0 = Ziel vom Pfeil (-1 bis 1), kraft = Zeiger (-1 bis 1, 0 ist genau richtig). Zu fest gerollt läuft der Stamm krumm, zu schwach ist er lahm.
static func wurf_rechnen(x0: float, kraft: float, da: Array) -> Dictionary:
	var v := 8.5 + 2.6 * kraft
	var p := Vector2(0, START_Z)
	var ende := Vector2(x0 * 1.15 + kraft * absf(kraft) * 0.75, SPITZE.y)
	var d := (ende - p).normalized()
	var fall := []
	var liegt: Array = da.map(func(s): return not s)
	var rollt := []         # Fässer, die über die Bahn rutschen: [Nummer, Ort, Tempo]
	var t := 0.0
	var tempo := v
	var rinne := -1.0
	var pfad := PackedVector3Array([Vector3(p.x, p.y, 0)])
	while t < 6.0 and p.y < 7.35 and tempo > 0.8:
		t += 1.0 / 120.0
		p += d * tempo / 120.0
		if rinne < 0.0 and absf(p.x) > BREIT - 0.18:
			rinne = t
			d = Vector2(0, 1)
			tempo *= 0.8
			p.x = signf(p.x) * (BREIT + 0.12)
		for i in 10:
			if liegt[i] or rinne >= 0.0 and absf(fass_ort(i).x) < 0.95:
				continue
			var q := fass_ort(i) - p
			if absf(q.x) < STAMM_B - FASS_R * 0.2 and absf(q.y) < STAMM_R + FASS_R:
				var seite := clampf(q.x / (STAMM_B + FASS_R), -1.0, 1.0)
				var r := Vector2(seite * 1.1, 1.0).normalized()
				liegt[i] = true
				fall.append([i, t, r.x])
				rollt.append([i, fass_ort(i), r * tempo * 0.55, t])
				d = (d - Vector2(seite * 0.05, 0)).normalized()
				tempo *= 0.95
		for e in rollt:
			e[1] += e[2] / 120.0
			e[2] *= 0.985
			for i in 10:
				if not liegt[i] and (fass_ort(i) - e[1]).length() < FASS_R * 1.3 and (e[2] as Vector2).length() > 1.8:
					var r: Vector2 = ((fass_ort(i) - e[1]).normalized() + (e[2] as Vector2).normalized() * 0.4).normalized()
					liegt[i] = true
					fall.append([i, t, r.x])
					rollt.append([i, fass_ort(i), r * (e[2] as Vector2).length() * 0.7, t])
		if pfad.size() < 90 and t > pfad.size() * 0.07:
			pfad.append(Vector3(p.x, p.y, t))
	pfad.append(Vector3(p.x, p.y, t))
	return {"pfad": pfad, "fall": fall, "ende": t}


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_dazu() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not phase in ["", "warte"] or not spieler_nah(s, 16.0) or leute.any(func(l): return l[0] == s) or leute.size() >= 4:
		return
	if phase == "":
		leute = []
		warte = WARTE_S if main.players_node.get_child_count() > 1 else 0.0
		if warte > 0.0:
			main._send_team(0, "%s will bowlen! Wer macht mit? Die Bahn ist im Viertel Spaß & Feierabend." % main._pname(s))
	leute.append([s, main._pname(s), 0])
	_melden("warte")


func _melden(ph: String) -> void:
	stand.rpc(ph, leute, dran, runde, wurf, steht)


## Update 179: Kasimirs Herausforderung (kasduell.gd)
func mit_kasi() -> bool:
	return leute.any(func(l): return int(l[0]) == 0 and str(l[1]) == "Kasimir")


func _los() -> void:
	if fk.kasduell.im("bowling"):   # Update 179: Kasimir wirft auch bei mehreren mit
		leute.append([0, "Kasimir", 0])
	elif leute.size() == 1:
		leute.append([0, "Bobo", 0])
	dran = 0
	runde = 0
	wurf = 0
	steht = range(10).map(func(_i): return true)
	_melden("ziel")


@rpc("any_peer", "call_local", "reliable")
func req_ziel(x: float) -> void:
	if multiplayer.is_server() and phase == "ziel" and int(leute[dran][0]) == main._sender() and is_finite(x):
		ziel = clampf(x, -1.0, 1.0)
		ziel_fx.rpc(ziel)


@rpc("any_peer", "call_local", "reliable")
func req_wurf(k: float) -> void:
	if multiplayer.is_server() and phase == "kraft" and int(leute[dran][0]) == main._sender() and is_finite(k):
		_werfen(clampf(k, -1.0, 1.0))


func _werfen(k: float) -> void:
	wurf_fx.rpc(wurf_rechnen(ziel, k, steht))


## Der Wurf ist ausgerollt: Punkte, dann der Nächste
func _zaehlen() -> void:
	var n: int = bahn.fall.size()
	leute[dran][2] = int(leute[dran][2]) + n
	for e in bahn.fall:
		steht[int(e[0])] = false
	var leer := not true in steht
	if leer and wurf == 0:
		leute[dran][2] = int(leute[dran][2]) + 5
		ruf_fx.rpc("strike", str(leute[dran][1]))
	elif leer:
		ruf_fx.rpc("leer", str(leute[dran][1]))
	elif n == 0:
		ruf_fx.rpc("nix", str(leute[dran][1]))
	wurf += 1
	if leer or wurf >= 2:
		wurf = 0
		steht = range(10).map(func(_i): return true)
		dran += 1
		if dran >= leute.size():
			dran = 0
			runde += 1
	if runde >= RUNDEN:
		_ende()
	else:
		_melden("ziel")


func _ende() -> void:
	var beste := 0
	for l in leute:
		beste = maxi(beste, int(l[2]))
	var sieger := leute.filter(func(l): return int(l[2]) == beste)
	var rek: Array = main.prog.get("bowling", {}).get("rek", [0, ""])
	var txt := "%s gewinnt beim Bowling mit %d Punkten!" % [" und ".join(sieger.map(func(l): return str(l[1]))), beste]
	for l in sieger:
		if int(l[0]) != 0 and beste > int(rek[0]):
			main.prog["bowling"] = {"rek": [beste, str(l[1])]}
			txt += " Das ist Rekord!"
			break
	for l in leute:
		if int(l[0]) == 0 or main._player(l[0]) == null or not fk.heute_frei(l[0], "bowling", PREIS_MAX):
			continue
		fk.heute_plus(l[0], "bowling")
		var g: float = fk.preis(1.5 + int(l[2]) / 12.0)
		print("MP bowling.gd:217 ", main.money)
		main.money += g
		main._give(l[0], "kokos", 2 if l in sieger else 1)
		main._tell(l[0], "Für dich: %s und Kokosnüsse." % main.fmt(g))
	for l in leute:
		if not l in sieger:
			fk.pech.reinfall(int(l[0]))
	uhr = 0.0
	main._send_team(0, txt)
	if mit_kasi():
		var wir := leute.filter(func(l): return int(l[0]) != 0).map(func(l): return float(l[2]))
		fk.kasduell.gewertet("bowling", fk.kasduell._schnitt(wir), float(leute[-1][2]))
	_melden("ende")


func _host(delta: float) -> void:
	if phase == "warte":
		warte -= delta
		if warte <= 0.0 or leute.size() >= 4:
			_los()
		return
	if phase == "ende":
		if uhr > 9.0:
			leute = []
			_melden("")
		return
	# wer weggeht, ist raus
	for i in range(leute.size() - 1, -1, -1):
		var id := int(leute[i][0])
		if id != 0 and phase != "rollt" and (main._player(id) == null or not spieler_nah(id, 26.0)):
			leute.remove_at(i)
			if not leute.any(func(l): return int(l[0]) != 0):
				leute = []
				_melden("")
				return
			if i < dran:
				dran -= 1
			elif i == dran:
				wurf = 0
				steht = range(10).map(func(_i): return true)
				if dran >= leute.size():
					dran = 0
					runde += 1
			if runde >= RUNDEN:
				_ende()
			else:
				_melden("ziel")
			return
	match phase:
		"ziel", "kraft":
			var bot: bool = int(leute[dran][0]) == 0
			if bot and uhr > float(bobo[0]) or uhr > ZIEL_S:
				bobo[0] = randf_range(1.4, 2.4)
				var streu: float = lerpf(1.7, 0.35, fk.kasduell.staerke()) if mit_kasi() else 1.0
				if phase == "ziel":
					var rest := range(10).filter(func(i): return steht[i])  # Bobo zielt auf das vorderste Fass, das noch steht
					ziel = clampf(fass_ort(rest[0]).x / 1.15 + randf_range(-0.3, 0.3) * streu, -1.0, 1.0)
					ziel_fx.rpc(ziel)
				else:
					_werfen(randf_range(-0.55, 0.55) * streu)
		"rollt":
			if uhr > float(bahn.ende) + 1.7:
				_zaehlen()


# ---------------------------------------------------------------- Alle Rechner

## Host: jemand kommt mitten im Spiel dazu
func fuer_neue(id: int) -> void:
	if not phase in ["", "ende"]:  # der Wurf, der gerade rollt, fehlt ihm, danach stimmt alles
		stand.rpc_id(id, "kraft" if phase == "rollt" else phase, leute, dran, runde, wurf, steht)



@rpc("authority", "call_local", "reliable")
func stand(ph: String, l: Array, d: int, r: int, w: int, st: Array) -> void:
	phase = ph
	leute = l
	dran = d
	runde = r
	wurf = w
	steht = st
	uhr = 0.0
	if headless or stamm == null:
		return
	main.overlay_auffrischen()
	stamm.visible = ph in ["ziel", "kraft"]
	stamm.position = Vector3(0, BODEN + STAMM_R, START_Z)
	if ph == "ziel":
		_aufstellen()
		if int(leute[dran][0]) == ich_id():
			main.play_sfx("glocke", node.global_position, -6.0, 1.3)
			if main.overlay_kind == "fk_" + str(name):
				main.open_overlay("")
	elif ph == "":
		_aufstellen(true)


@rpc("authority", "call_local", "reliable")
func ziel_fx(x: float) -> void:
	ziel = x
	phase = "kraft"
	uhr = 0.0
	if not headless and stamm:
		main.play_sfx("holzblock", wo(Vector3(0, 1, START_Z)), -4.0, 1.2)


@rpc("authority", "call_local", "reliable")
func wurf_fx(b: Dictionary) -> void:
	bahn = b
	phase = "rollt"
	uhr = 0.0
	krach = {}
	if headless or stamm == null:
		return
	stamm.visible = true
	main.play_sfx("rumpel", wo(Vector3(0, 0.5, -3)), -1.0, 1.1)
	var p = main._player(int(leute[dran][0]))
	if p:
		p.emote_kind = "zeig"
		p.emote_t = 0.8


@rpc("authority", "call_local", "reliable")
func ruf_fx(was: String, wer: String) -> void:
	if headless or stamm == null:
		return
	var m := wo(Vector3(0, 1.9, 4.4))
	match was:
		"strike":
			meldung = tr("%s räumt alles ab! 5 Punkte extra." % wer)
			main.play_sfx("fanfare", m, 0.0)
			for k in 3:
				main.confetti_at(m + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-1.5, 1.5)))
		"leer":
			meldung = tr("Alle Fässer liegen!")
			main.play_sfx("applaus", m, 0.0)
			main.confetti_at(m)
		"nix":
			meldung = tr("Daneben! Die Affen kichern.")
			main.play_sfx("kicher", m, 0.0)
	get_tree().create_timer(3.0).timeout.connect(func(): meldung = "")


func mein_zug() -> bool:
	return phase in ["ziel", "kraft"] and dran < leute.size() and int(leute[dran][0]) == ich_id()


func taste() -> String:
	return "" if not mein_zug() else ("Zielen" if phase == "ziel" else "Werfen")


func druck(an: bool) -> void:
	if not an or uhr < 0.35:
		return
	if phase == "ziel":
		req_ziel.rpc_id(1, pendel(uhr))
	else:
		req_wurf.rpc_id(1, pendel(uhr))


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	node = Node3D.new()
	node.name = "Bowling"
	main.add_child(node)
	fk.teil(node, GLB, "Bowlingbahn", Vector3.ZERO)
	var t: Node3D = fk.teil(node, GLB, "SpassTafel", Vector3(-2.75, 0, -4.4), 0.3)
	tafel = fk.schild(t, "", Vector3(0, 1.65, -0.06), 34, Color(1, 0.95, 0.82))
	tafel.line_spacing = -4.0
	t.scale = Vector3.ONE * 0.52
	fk.kollision(node, [[Vector3(3.7, 0.1, 16.4), Vector3(0, 0.05, 0)], [Vector3(0.34, 0.4, 16.3), Vector3(1.76, 0.2, 0)], [Vector3(0.34, 0.4, 16.3), Vector3(-1.76, 0.2, 0)],
		[Vector3(3.5, 1.2, 0.6), Vector3(0, 0.6, 7.87)], [Vector3(1.4, 1.6, 0.8), Vector3(-2.75, 0.8, -4.4)]])
	stamm = Node3D.new()
	node.add_child(stamm)
	fk.teil(stamm, GLB, "BowlingStamm", Vector3.ZERO)
	stamm.position = Vector3(0, BODEN + STAMM_R, START_Z)
	for i in 10:
		var b := Node3D.new()
		node.add_child(b)
		fk.teil(b, GLB, "BowlingFass", Vector3(0, -0.42, 0))
		faesser.append(b)
	pfeil = Node3D.new()
	node.add_child(pfeil)
	for k in 9:
		fk.kiste(pfeil, Vector3(0.1 + (0.12 if k == 8 else 0.0), 0.02, 0.34), Vector3(0, 0, 0.6 + k * 0.62), Color(1.0, 0.83, 0.3))
	pfeil.position = Vector3(0, BODEN + 0.05, LINIE_Z)
	pfeil.visible = false
	for m in [stamm, pfeil]:
		m.set_meta("darf_rein", true)
	_aufstellen(true)
	fk.verstecken(self)


func _aufstellen(sofort := false) -> void:
	for i in 10:
		var o := fass_ort(i)
		var b: Node3D = faesser[i]
		b.rotation = Vector3.ZERO
		b.visible = steht.is_empty() or bool(steht[i])
		b.position = Vector3(o.x, BODEN + 0.42, o.y)
		if b.visible and not sofort and wurf == 0:  # plumpst von oben an seinen Platz
			b.position.y += 1.3
			b.create_tween().tween_property(b, "position:y", BODEN + 0.42, 0.45).set_delay(i * 0.03).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not ort_da():
		return
	uhr += delta
	if multiplayer.is_server() and phase != "":
		_host(delta)
	if headless or main.local_player == null:
		return
	var nah: bool = fk.nah(node, 40.0)
	schau_zeigen(phase != "" and fk.nah(node, 22.0), 620.0, 150.0)
	_leute(nah and phase != "", delta)
	if not nah:
		return
	_tafel()
	pfeil.visible = phase in ["ziel", "kraft"]
	if pfeil.visible:
		var x := (pendel(uhr) if phase == "ziel" else ziel) * 1.15
		pfeil.rotation.y = atan2(x, SPITZE.y - LINIE_Z)
		stamm.rotation.y = pfeil.rotation.y * 0.6
		stamm.position.z = START_Z - (0.25 * (pendel(uhr) * 0.5 + 0.5) if phase == "kraft" else 0.0)
	elif phase == "rollt":
		_rollen(delta)


func _rollen(_delta: float) -> void:
	var pf: PackedVector3Array = bahn.pfad
	var i := 0
	while i < pf.size() - 2 and pf[i + 1].z <= uhr:
		i += 1
	var u := clampf((uhr - pf[i].z) / maxf(0.001, pf[i + 1].z - pf[i].z), 0.0, 1.0)
	var p := pf[i].lerp(pf[i + 1], u)
	stamm.position = Vector3(p.x, BODEN + STAMM_R + absf(sin(uhr * 21.0)) * 0.025 - (0.09 if absf(p.x) > BREIT - 0.05 else 0.0), p.y)
	(stamm.get_child(0) as Node3D).rotation.x = (p.y - START_Z) / STAMM_R
	for e in bahn.fall:
		var b: Node3D = faesser[int(e[0])]
		var s := uhr - float(e[1])
		if s <= 0.0:
			continue
		if not krach.has(e[0]):
			krach[e[0]] = true
			main.play_sfx("holzblock", b.global_position, 1.0, randf_range(0.55, 0.85))
			if krach.size() == 1:
				main.play_sfx("fass", b.global_position, -9.0, 1.0)
			main.chips(b.global_position, Color(0.8, 0.6, 0.36), 5)
		var o := fass_ort(int(e[0]))
		var r: float = e[2]
		var w := 1.0 - exp(-s * 2.6)
		b.rotation = Vector3(minf(s * 7.0, PI / 2.0), r * w * 1.6, 0)
		b.position = Vector3(o.x + r * w * 1.2, maxf(BODEN + 0.28, BODEN + 0.42 + sin(minf(s * 5.0, PI)) * 0.55), minf(o.y + w * 1.3, 7.2))
		b.position.x = clampf(b.position.x, -1.45, 1.45)


func _tafel() -> void:
	var t := "BOWLING\n"
	if leute.is_empty():
		var r: Array = main.prog.get("bowling", {}).get("rek", [])
		t += tr("Rekord: %d von %s" % [int(r[0]), str(r[1])]) if not r.is_empty() else tr("Zehn Fässer,\nein runder Stamm")
	for i in leute.size():
		t += "%s%s  %d\n" % ["► " if i == dran and phase in ["ziel", "kraft", "rollt"] else "", str(leute[i][1]).left(12), int(leute[i][2])]
	if tafel.text != t:
		tafel.text = t


## Zuschauer kommen, sobald gespielt wird, und schauen dem Stamm nach
func _leute(an: bool, delta: float) -> void:
	if not an:
		if not gaeste.is_empty():
			weg(gaeste)
			weg([affe])
			affe = {}
		return
	if gaeste.is_empty():
		for k in GAESTE.size():
			var f := FIG.bauen(main, node, GAESTE[k][0], Vector3(2.62, 0, -3.6 + k * 1.75), PI / 2, GAESTE[k][1], GAESTE[k][2])
			f.n.scale = Vector3.ONE * (0.92 if GAESTE[k][0] == "affe" else 0.95)
			gaeste.append(f)
		for f in gaeste:
			f.n.set_meta("darf_rein", true)
	if affe.is_empty() or affe.kasi != mit_kasi():
		if not affe.is_empty():
			affe.n.queue_free()
		var o := Vector3(-1.0, BODEN, -7.7)
		affe = fk.rivale.figur_bauen(node, o, PI) if mit_kasi() else FIG.bauen(main, node, "affe", o, PI, 0, "Hut_spaeher")
		affe["kasi"] = mit_kasi()
		affe.n.set_meta("darf_rein", true)
	var t := Time.get_ticks_msec() * 0.001
	var jubel: bool = phase == "ende" or phase == "rollt" and krach.size() >= 3
	for k in gaeste.size():
		var f: Dictionary = gaeste[k]
		var s := sin(t * 9.0 + k * 1.7)
		f.k.position.y = absf(s) * (0.3 if jubel else 0.015)
		var arm := 2.7 + s * 0.3 if jubel else 0.15
		f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, arm, minf(1.0, delta * 9.0))
		f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, arm, minf(1.0, delta * 9.0))
		var hin: float = stamm.position.z if phase in ["ziel", "kraft", "rollt"] else SPITZE.y  # die Köpfe gehen mit dem Stamm mit
		f.kopf.rotation.y = lerp_angle(f.kopf.rotation.y, clampf(atan2(hin - f.n.position.z, 2.6) * -1.0, -1.2, 1.2), minf(1.0, delta * 7.0))
	if phase == "rollt" and krach.size() == 1 and not krach.has("ruf"):
		krach["ruf"] = true
		sagt(gaeste[randi() % gaeste.size()], 2.3, RUFE[randi() % RUFE.size()], 1.6)
	var bobo_dran: bool = dran < leute.size() and int(leute[dran][0]) == 0 and phase in ["ziel", "kraft", "rollt"]
	affe.n.visible = leute.any(func(l): return int(l[0]) == 0)
	affe.n.position = affe.n.position.lerp(Vector3(0, BODEN, -8.0) if bobo_dran else Vector3(-1.25, BODEN, -7.6), minf(1.0, delta * 4.0))
	affe.k.position.y = absf(sin(t * (10.0 if bobo_dran else 3.0))) * (0.1 if bobo_dran else 0.02)
	affe.arm_l.rotation.x = 1.3 if bobo_dran and phase != "rollt" else (2.4 if bobo_dran else 0.2)
	affe.arm_r.rotation.x = affe.arm_l.rotation.x


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	if phase == "warte":
		schrift(c, tr("Gleich wird gebowlt! Noch jemand?"), Vector2(0, 80), 26, gold, g.x, mitte)
		return
	if phase == "ende" or leute.is_empty() or dran >= leute.size():
		schrift(c, tr("Fertig! Schaut auf die Tafel."), Vector2(0, 80), 26, gold, g.x, mitte)
		return
	var ich := mein_zug()
	schrift(c, tr("Runde %d von %d" % [mini(runde + 1, RUNDEN), RUNDEN]), Vector2(20, 30), 19, creme)
	schrift(c, tr("Du bist dran") if ich else tr("%s ist dran" % str(leute[dran][1])), Vector2(0, 32), 23, gold, g.x, mitte)
	if meldung != "" or phase == "rollt":
		schrift(c, meldung if meldung != "" else tr("Da rollt er!"), Vector2(0, 90), 28, gold, g.x, mitte)
		return
	var r := Rect2(60, 56, g.x - 120, 34)
	c.draw_rect(r, Color(0.78, 0.36, 0.24))
	c.draw_rect(Rect2(r.position.x + r.size.x * 0.22, r.position.y, r.size.x * 0.56, r.size.y), Color(0.92, 0.75, 0.3))
	c.draw_rect(Rect2(r.position.x + r.size.x * 0.4, r.position.y, r.size.x * 0.2, r.size.y), Color(0.45, 0.8, 0.38))
	var x := r.get_center().x + pendel(uhr) * r.size.x * 0.5
	c.draw_rect(Rect2(x - 5, r.position.y - 7, 10, r.size.y + 14), Color(0.1, 0.05, 0.02))
	c.draw_rect(Rect2(x - 3, r.position.y - 5, 6, r.size.y + 10), Color.WHITE)
	if phase == "ziel":
		schrift(c, tr("Wohin? Drück [E], wenn der gelbe Pfeil richtig zeigt.") if ich else tr("zielt gerade"), Vector2(0, 126), 20, creme, g.x, mitte)
	else:
		schrift(c, tr("Wie fest? Drück [E] in der grünen Mitte.") if ich else tr("holt Schwung"), Vector2(0, 126), 20, creme, g.x, mitte)


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	if mein_zug():
		return ["takt"]
	for q in [Vector3(-2.75, 1.0, -4.4), Vector3(0, 0.6, START_Z)]:
		if fk.schaut(wo(q), 4.6, 0.86):
			return ["bahn"]
	return []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	if leute.any(func(l): return int(l[0]) == ich_id()):
		return "Warte, bis du dran bist." if phase != "warte" else "Gleich geht es los."
	if phase == "":
		return "[E] Bowlen: mit dem Stamm auf zehn Fässer"
	return "[E] Mitbowlen!" if phase == "warte" else "Hier wird gerade gebowlt. Schau zu!"


func use(t: Array) -> void:
	if t[0] == "bahn":
		req_dazu.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var voll := range(10).map(func(_i): return true)
	var gerade: int = wurf_rechnen(0.0, 0.0, voll).fall.size()
	var schief: int = wurf_rechnen(0.28, 0.1, voll).fall.size()
	var rand: int = wurf_rechnen(1.0, 1.0, voll).fall.size()
	var leer: int = wurf_rechnen(0.0, 0.0, voll.map(func(_x): return false)).fall.size()
	var strikes := 0
	var summe := 0
	for i in 200:
		var n: int = wurf_rechnen(randf_range(-1, 1), randf_range(-1, 1), voll).fall.size()
		summe += n
		strikes += int(n == 10)
	print("BOWLING gerade %d, schief %d, Rand %d, Zufall %.1f, alle zehn %d von 200" % [gerade, schief, rand, summe / 200.0, strikes])
	if gerade < 5 or leer != 0 or rand > 3 or summe < 400 or summe > 1700 or strikes == 0:
		f.append("bowling Wurf")
	if bahn.is_empty() == false or phase != "":
		f.append("bowling läuft schon")
	var alt = main.prog.get("bowling")
	var limit = main.prog.get("tag_limit")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("tag_limit")
	main.prog.erase("bowling")
	leute = [[1, "Test", 0]]
	_los()
	var n := 0
	while phase != "ende" and n < 40:
		n += 1
		ziel = 0.1
		_werfen(0.0)
		_zaehlen()
	if phase != "ende" or n < RUNDEN * 2 or int(leute[0][2]) < 5 or main.money <= geld:
		f.append("bowling Spiel %s n=%d %s" % [phase, n, str(leute)])
	phase = ""
	leute = []
	bahn = {}
	steht = []
	print("MP bowling.gd:628 ", main.money)
	main.money = geld
	main.inv[1] = inv
	for z in [["bowling", alt], ["tag_limit", limit]]:
		if z[1] == null:
			main.prog.erase(z[0])
		else:
			main.prog[z[0]] = z[1]
	if not headless:
		_aufstellen(true)
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["bo_bahn", func():
		ma.day_time = 0.5
		var c := Camera3D.new()
		c.name = "BoKamera"
		ma.add_child(c)
		c.global_position = wo(Vector3(2.2, 3.4, -11.6))
		c.look_at(wo(Vector3(-0.3, 0.3, 0.5)))
		c.make_current()
		ma._pose(wo(Vector3(-0.6, 0.6, -13.4)), wo(Vector3(0, 0.8, 0)), -0.12)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["bo_ziel", func():
		ma._pose(wo(Vector3(-0.9, 0.3, -9.2)), wo(Vector3(0, 0.6, 3)), -0.12)
		ma.ui_root.visible = true
		leute = [[1, "Adrian", 0]]
		_los()
		await get_tree().create_timer(0.9).timeout])
	ma.shot_posen.append(["bo_rollt", func():
		ma.ui_root.visible = true
		ma._pose(wo(Vector3(-0.9, 0.6, 0.2)), wo(Vector3(0.2, 0.6, 5)), -0.2)
		var c: Camera3D = ma.get_node("BoKamera")
		c.global_position = wo(Vector3(-1.1, 1.7, 1.6))
		c.look_at(wo(Vector3(0.1, 0.4, 6.2)))
		ziel = 0.12
		_werfen(0.0)
		while uhr < float(bahn.fall[0][1]) + 0.32:
			await get_tree().process_frame])
