extends Node
## Update 163 Affen-Theater im Affen-Dorf: [E] an der Glocke, der Vorhang geht auf, und drei Affen spielen in drei kurzen Akten nach,
## was die Spieler gestern (am letzten Spieltag) gemacht haben: Bäume fällen, Holz schleppen, Affen jagen, Bossbaum, Geld, schlafen.
## Host zählt in main.prog.affendorf.tat {art: {Name: Zahl}}, beim Morgengrauen wird daraus "gestern". Alle sehen dasselbe Stück.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
const Figuren := preload("res://figuren.gd")
const BUEHNE := Vector3(7.9, 0, 1.3)      # im Raum vom Dorf, schaut zur Dorfmitte
const GLOCKE := Vector3(4.6, 0, -2.2)
const AKT := 8.5
const VOR := 1.6                          # so lange geht der Vorhang auf
const ENDE := 5.0
const ARTEN := {
	"baeume": "%s fällt %d Bäume. Einer fällt zurück.", "holz": "%s schleppt %d Holz. Ganz allein. Fast.", "affen": "%s verhaut %d Affen. Die Affen sehen das anders.",
	"special": "%s gegen den Bossbaum! Wer zittert mehr?", "geld": "Der Geldsack von %s wird immer dicker.", "schlaf": "%s macht gar nichts. Den ganzen Tag."}
const REIHE := ["special", "affen", "baeume", "holz", "geld", "schlaf"]

var dorf: Node
var node: Node3D              # bleibt null (steht im Dorf), damit der Platz-Check nur das Dorf prüft
var buehne: Node3D
var vorhang: Array = []
var glocke: Node3D
var spieler: Array = []       # drei Schauspieler
var publikum: Array = []
var ding := {}                # Requisiten
var titel: Label3D
var stueck: Array = []        # [[art, Name, Zahl], ...], leer = Pause
var t0 := 0.0
var akt_da := -1
var glocke_t := 0.0
var gong_cd := 0.0
var nacht := false
var halt := -1.0              # Kontrollbild: Zeitpunkt festhalten


func bauen() -> void:
	dorf = fk.affendorf
	buehne = Node3D.new()
	buehne.position = BUEHNE
	buehne.rotation.y = PI / 2
	dorf.node.add_child(buehne)
	dorf.teil(buehne, "Buehne")
	vorhang = [dorf.teil(buehne, "VorhangL"), dorf.teil(buehne, "VorhangR")]
	glocke = dorf.teil(dorf.node, "Glocke", GLOCKE, 0.6)
	for i in 3:
		dorf.teil(dorf.node, "Hocker", Vector3(4.7, 0, [-0.7, 2.7, 3.7][i]))
	titel = fk.schild(buehne, "AFFEN-THEATER", Vector3(0.02, 3.5, -1.26), 46, Color(0.35, 0.12, 0.08))
	titel.rotation.z = -0.06
	fk.kollision(buehne, [[Vector3(5.2, 0.5, 3.0), Vector3(0, 0.25, 0.0)], [Vector3(5.0, 3.0, 0.2), Vector3(0, 1.7, 1.45)]])
	for i in 3:
		var f := Figuren.bauen(main, buehne, "affe", Vector3(0, 0.47, 0.7), 0.0)
		f.n.visible = false
		spieler.append(f)
		var p := Figuren.bauen(main, dorf.node, "affe", Vector3(4.7, 0.36, [-0.7, 2.7, 3.7][i]), -PI / 2)
		p.n.visible = false
		p.n.scale = Vector3.ONE * 0.85
		publikum.append(p)
	var muetze: Node3D = main._monkey_hat(spieler[0].kopf)  # der Hauptdarsteller spielt den Holzfäller
	muetze.visible = true
	ding["axt"] = dorf.teil(spieler[0].arm_r, "BananenAxt", Vector3.ZERO)
	ding.axt.position = spieler[0].hand + Vector3(0, -0.05, -0.3)
	ding.axt.rotation = Vector3(-1.3, 0, 0)
	for k in [["baum", "PappBaum"], ["boss", "PappBoss"], ["sack", "GeldSack"], ["hut", "Quatsch0"]]:
		ding[k[0]] = dorf.teil(buehne, k[1], Vector3(0, 0.47, 0))
		ding[k[0]].visible = false
	ding["stamm"] = MeshInstance3D.new()
	ding.stamm.mesh = main.log_mesh
	ding.stamm.material_override = main.log_mat
	buehne.add_child(ding.stamm)
	ding.stamm.visible = false
	ding["zzz"] = fk.schild(buehne, "z Z z", Vector3(0.7, 1.4, 0), 60, Color(0.95, 0.97, 1.0))
	ding.zzz.visible = false


# ---------------------------------------------------------------- Host: mitschreiben

func tat(art: String, wer: String, n: float) -> void:
	if not multiplayer.is_server() or not ARTEN.has(art) or main.prog.is_empty():
		return
	var d: Dictionary = dorf.daten()
	var h: Dictionary = d.get("tat", {})
	var e: Dictionary = h.get(art, {})
	e[wer] = float(e.get(wer, 0.0)) + n
	h[art] = e
	d["tat"] = h


## Spieltag vorbei: heute wird gestern
func morgen() -> void:
	var d: Dictionary = dorf.daten()
	if not d.get("tat", {}).is_empty():
		d["gestern"] = d.tat
	d["tat"] = {}
	d.erase("gespielt")


## Drei Akte: das Besondere zuerst, jeder Akt mit dem, der am meisten davon gemacht hat
func akte() -> Array:
	var g: Dictionary = dorf.st().get("gestern", {})
	if g.is_empty():
		g = dorf.st().get("tat", {})
	var out := []
	for a in REIHE:
		if not g.has(a) or out.size() >= 3:
			continue
		var best := ""
		for nm in g[a]:
			if best == "" or float(g[a][nm]) > float(g[a][best]):
				best = nm
		out.append([a, best, int(g[a][best])])
	if out.size() < 3:
		out.append(["schlaf", main._pname(1), 0])
	return out


@rpc("any_peer", "call_local", "reliable")
func req_gong() -> void:
	if not multiplayer.is_server() or not dorf.offen() or gong_cd > 0.0:
		return
	var s: int = main._sender()
	if not dorf._nah(s, dorf.w(GLOCKE), 6.0):
		return
	var a := akte()
	gong_cd = VOR + AKT * a.size() + ENDE + 1.0
	var d: Dictionary = dorf.daten()
	if not d.get("gespielt", false):  # einmal je Spieltag wirft das Publikum Münzen
		d["gespielt"] = true
		var m: float = fk.preis(8.0)
		main.money += m
		main._send_team(0, "Das Publikum wirft Münzen auf die Bühne. +%s" % main.fmt(m))
	los.rpc(a)


## Host: wer dazukommt, sieht das laufende Stück an derselben Stelle
func fuer_neue(id: int) -> void:
	if gong_cd > 1.0:
		los.rpc_id(id, stueck, VOR + AKT * stueck.size() + ENDE + 1.0 - gong_cd)


## ab: so viele Sekunden läuft das Stück schon
@rpc("authority", "call_local", "reliable")
func los(a: Array, ab := 0.0) -> void:
	stueck = a
	t0 = Time.get_ticks_msec() / 1000.0 - ab
	akt_da = -1
	if ab > 0.0:
		return
	glocke_t = 1.5
	if not headless:
		main.play_sfx("bell", dorf.w(GLOCKE + Vector3(0, 1.5, 0)), 2.0, 1.2)


func _process(delta: float) -> void:
	if dorf == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		gong_cd = maxf(0.0, gong_cd - delta)
		var n: bool = main.is_night()
		if nacht and not n:
			morgen()
		nacht = n
	if headless or not dorf.node.visible or main.local_player.global_position.distance_to(dorf.ORT) > 60.0:
		return
	glocke_t = maxf(0.0, glocke_t - delta)
	glocke.rotation.z = sin(glocke_t * 22.0) * 0.06 * glocke_t
	var t := Time.get_ticks_msec() / 1000.0 - t0 if halt < 0.0 else halt
	var lang := VOR + AKT * stueck.size() + ENDE
	var an: bool = not stueck.is_empty() and t < lang
	var auf := smoothstep(0.0, VOR, t) * (1.0 - smoothstep(lang - 1.2, lang, t)) if an else 0.0
	for v in vorhang:
		v.scale.x = 1.0 - 0.82 * auf
	vorhang[1].position.x = 2.42 * 0.82 * auf  # sein Ursprung liegt in der Mitte, er soll aber nach außen aufgehen
	if not an:
		if not stueck.is_empty():
			stueck = []
			for f in spieler + publikum:
				f.n.visible = false
			_weg()
			titel.text = "AFFEN-THEATER"
			titel.font_size = 46
			titel.pixel_size = 0.0045  # schrift.gd ändert beides, darum beides neu setzen
		return
	var a := clampi(int((t - VOR) / AKT), 0, stueck.size()) if t > VOR else 0
	if a != akt_da:
		akt_da = a
		_weg()
		if a < stueck.size():
			titel.font_size = 30
			titel.pixel_size = 0.0045  # schrift.gd ändert beides, darum beides neu setzen
			titel.text = _satz(stueck[a])
			main.play_sfx("holzblock", dorf.w(BUEHNE), 0.0, 1.0)
		else:
			titel.text = tr("ENDE. Bitte klatschen!")
			main.play_sfx("fanfare", dorf.w(BUEHNE), -2.0)
			main.confetti_at(dorf.w(BUEHNE + Vector3(-1.5, 2.5, 0)))
	for i in 3:  # Publikum klatscht und hüpft
		var p: Dictionary = publikum[i]
		p.n.visible = true
		var k := sin(t * 13.0 + i) * 0.5 if a >= stueck.size() or fmod(t, AKT) > 6.0 else 0.1
		p.arm_l.rotation = Vector3(1.4, 0, 0.35 + k * 0.4)
		p.arm_r.rotation = Vector3(1.4, 0, -0.35 - k * 0.4)
		var steht := a >= stueck.size()  # erst zum Schluss springen sie vom Hocker auf
		p.k.position.y = absf(sin(t * 6.0 + i)) * 0.14 if steht else -0.52
		p.bein_l.rotation.x = 0.0 if steht else 1.2 + sin(t * 3.0 + i) * 0.12
		p.bein_r.rotation.x = 0.0 if steht else 1.2 - sin(t * 3.0 + i) * 0.12
	if a < stueck.size():
		_akt(str(stueck[a][0]), t - VOR - a * AKT)
	else:
		for i in 3:  # Verbeugen
			var f: Dictionary = spieler[i]
			_stell(i, Vector3(-1.2 + 1.2 * i, 0, 0.1), 0.0)
			f.k.rotation.x = -0.55 * absf(sin((t - VOR - a * AKT) * 2.0))
	ding.axt.visible = spieler[0].n.visible


func _satz(e: Array) -> String:
	var s: String = tr(ARTEN[e[0]])
	return s % [e[1], e[2]] if s.count("%") == 2 else s % e[1]


func _weg() -> void:
	for k in ding:
		if k != "axt":
			ding[k].visible = false
			ding[k].rotation = Vector3.ZERO
			ding[k].scale = Vector3.ONE
	ding.zzz.rotation.y = PI
	for f in spieler:
		f.n.visible = false
		f.n.rotation = Vector3.ZERO
		f.n.scale = Vector3.ONE
		f.k.position = Vector3.ZERO
		f.k.rotation = Vector3.ZERO
		f.k.scale = Vector3.ONE
		for g in ["arm_l", "arm_r", "kopf"]:
			f[g].rotation = Vector3.ZERO


func _stell(i: int, p: Vector3, ry: float) -> Dictionary:
	var f: Dictionary = spieler[i]
	f.n.visible = true
	f.n.position = p + Vector3(0, 0.47, 0)
	f.n.rotation.y = ry
	f.bein_l.rotation.x = 0.0
	f.bein_r.rotation.x = 0.0
	return f


func _geht(f: Dictionary, t: float, tempo := 9.0) -> void:
	f.k.position.y = absf(sin(t * tempo)) * 0.09
	f.arm_l.rotation.x = sin(t * tempo) * 0.8
	f.arm_r.rotation.x = -sin(t * tempo) * 0.8
	f.bein_l.rotation.x = -sin(t * tempo) * 0.7
	f.bein_r.rotation.x = sin(t * tempo) * 0.7


func _requisit(k: String, p: Vector3) -> Node3D:
	ding[k].visible = true
	ding[k].position = p + Vector3(0, 0.47, 0)
	return ding[k]


## Ein Akt, t = 0 .. AKT. Rechts vom Publikum ist -X. Alles hängt nur an t, darum sieht jeder dasselbe.
func _akt(art: String, t: float) -> void:
	match art:
		"baeume":  # hackt, der Pappbaum fällt auf den zweiten Affen, der liegt platt
			var a := _stell(0, Vector3(-0.75, 0, 0.1), -PI / 2)
			var fall := clampf((t - 4.2) / 0.7, 0.0, 1.0)
			a.arm_r.rotation.x = 0.8 + 2.0 * absf(sin(t * 3.0)) if fall <= 0.0 else 2.9
			a.k.rotation.x = -0.2 if fall <= 0.0 else 0.0
			var b := _requisit("baum", Vector3(0.15, 0, 0.15))
			b.rotation.z = -PI / 2 * fall * fall + (sin(t * 6.0) * 0.05 if fall <= 0.0 else 0.0)
			var c := _stell(1, Vector3(2.0 - minf(t, 3.4) * 0.17, 0, 0.0), PI / 2)
			if t < 3.4:
				_geht(c, t)
			c.n.scale = Vector3(1.25, 1.0 - 0.8 * clampf((t - 4.7) / 0.15, 0.0, 1.0), 1.25) if t > 4.7 else Vector3.ONE
			c.kopf.rotation.y = sin(t * 8.0) * 0.5 if t > 4.7 else 0.0
		"holz":  # trägt einen viel zu großen Stamm, wankt, liegt drunter
			var u := clampf(t / 5.0, 0.0, 1.0)
			var a := _stell(0, Vector3(-1.9 + 2.2 * u, 0, 0.0), -PI / 2)
			var um := clampf((t - 5.2) / 0.5, 0.0, 1.0)
			if um <= 0.0:
				_geht(a, t, 6.0)
			a.arm_l.rotation = Vector3(2.9, 0, -0.2)
			a.arm_r.rotation = Vector3(2.9, 0, 0.2)
			a.n.rotation.z = sin(t * 2.4) * 0.13 * (1.0 - um)
			a.n.rotation.x = -PI / 2 * um
			var h := _requisit("stamm", Vector3(-1.9 + 2.2 * u + sin(t * 2.4) * 0.15 + um * 0.6, lerpf(1.95, 0.55, um), 0.0))
			h.scale = Vector3.ONE * 1.9
			h.rotation = Vector3(PI / 2, 0, sin(t * 2.4) * 0.14)
			if t > 6.2:
				var c := _stell(1, Vector3(2.0 - (t - 6.2) * 0.4, 0, 0.0), PI / 2)
				_geht(c, t)
				c.arm_r.rotation.x = 1.6  # zeigt auf ihn und lacht
		"affen":  # der Holzfäller jagt den Hutdieb im Kreis und rutscht aus
			var u := t * 1.5
			var rutsch := clampf((t - 6.3) / 0.35, 0.0, 1.0)
			var ua := minf(u, 6.3 * 1.5)
			var a := _stell(0, Vector3(cos(ua) * 1.5, 0, 0.1 + sin(ua) * 0.55), PI - ua)
			_geht(a, t, 12.0)
			a.arm_r.rotation.x = 2.4 + sin(t * 9.0) * 0.4
			a.n.rotation.x = PI / 2 * rutsch
			var c := _stell(1, Vector3(cos(u + 1.9) * 1.5, 0, 0.1 + sin(u + 1.9) * 0.55), PI - u - 1.9)
			_geht(c, t, 14.0)
			var h := _requisit("hut", c.n.position + Vector3(0, 1.1 + c.k.position.y, 0))
			h.scale = Vector3.ONE * 1.35
		"special":  # der Pappboss wankt herein, der Held zittert, ein Klaps, er kippt um
			var x := 2.1 - minf(t, 3.0) * 0.45
			var um := clampf((t - 5.4) / 0.8, 0.0, 1.0)
			var b := _requisit("boss", Vector3(x, 0, 0.2))
			b.scale = Vector3.ONE * 1.1
			b.rotation.z = sin(t * 5.0) * 0.1 * (1.0 - um) - PI / 2 * um * um
			var a := _stell(0, Vector3(-0.9 + (0.8 if t > 4.8 else 0.0) + (sin(t * 46.0) * 0.025 if t < 4.6 else 0.0), 0, 0.0), -PI / 2 if t > 4.0 else -0.6)
			a.arm_r.rotation.x = 0.6 if t < 4.6 else lerpf(2.9, 0.9, clampf((t - 5.0) / 0.3, 0.0, 1.0))
			a.arm_l.rotation = Vector3(0.6, 0, 0)
			if t > 6.4:
				a.arm_l.rotation.x = 2.9
				a.arm_r.rotation.x = 2.9
				a.k.position.y = absf(sin(t * 8.0)) * 0.3
		"geld":  # der Sack wächst bei jedem Schritt, am Ende sitzt er auf dem Affen
			var u := clampf(t / 6.0, 0.0, 1.0)
			var a := _stell(0, Vector3(-1.8 + 2.4 * u, 0, 0.0), -PI / 2)
			_geht(a, t * (1.0 - 0.6 * u), 7.0)
			a.arm_l.rotation = Vector3(1.3, 0, 0)
			a.arm_r.rotation = Vector3(1.3, 0, 0)
			a.k.rotation.x = 0.35 * u
			var h := _requisit("sack", Vector3(-1.05 + 2.4 * u, 0.0, 0.0))
			h.scale = Vector3.ONE * (0.6 + 2.2 * u)
			h.rotation.z = sin(t * 7.0) * 0.08
			if t > 6.0:
				h.position = a.n.position + Vector3(0, 0.35, 0)
				a.n.scale.y = 0.3
		_:  # schlafen
			var a := _stell(0, Vector3(-1.0, 0.3, 0.1), PI / 2)
			a.n.rotation.x = PI / 2
			a.k.scale = Vector3.ONE * (1.0 + sin(t * 2.2) * 0.04)
			var z := _requisit("zzz", Vector3(0.5, 0.9 + fmod(t * 0.4, 0.8), -0.2))
			z.rotation.y = PI
			var c := _stell(1, Vector3(1.9 - clampf(t / 3.0, 0.0, 1.0) * 0.65, 0, 0.0), PI / 2)
			if t < 3.0:
				_geht(c, t, 5.0)
			else:  # klaut ihm die Bananenaxt nicht, er deckt ihn mit dem Hut zu
				c.arm_r.rotation.x = 1.2 + sin(t * 3.0) * 0.2
				_requisit("hut", Vector3(0.75, 0.3, 0.1)).rotation.z = -PI / 2


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	if dorf == null or not dorf.offen() or main._flat(pos).distance_to(dorf.w(GLOCKE)) > 5.0 or not stueck.is_empty():
		return []
	return ["gong"] if fk.schaut(dorf.w(GLOCKE + Vector3(0, 1.3, 0)), 3.6, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Glocke läuten: Die Affen spielen, was ihr gestern gemacht habt"


func use(_t: Array) -> void:
	req_gong.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("affendorf", null)
	main.prog["affendorf"] = {}
	tat("baeume", "Anna", 5.0)
	tat("baeume", "Ben", 9.0)
	tat("quatsch", "Ben", 9.0)
	morgen()
	tat("holz", "Anna", 1.0)
	var a := akte()
	if a.size() != 2 or a[0] != ["baeume", "Ben", 9] or a[1][0] != "schlaf":
		f.append("affentheater akte %s" % str(a))
	for k in ARTEN:
		if _satz([k, "Ben", 3]).contains("%"):
			f.append("affentheater satz " + k)
		for t in [0.0, 3.0, 5.5, 8.4]:
			_akt(k, t)
	_weg()
	if alt == null:
		main.prog.erase("affendorf")
	else:
		main.prog["affendorf"] = alt
	return f


func posen() -> void:
	var sp: Array = main.shot_posen
	for a in [["baeume", 5.6], ["holz", 3.0], ["affen", 2.4], ["special", 3.8], ["geld", 5.0], ["schlaf", 4.0]]:
		sp.append(["theater_" + a[0], func():
			main.unlocked_zone = 20
			main.day_time = 0.45
			main._pose(dorf.w(Vector3(2.4, 0.5, 1.35)), dorf.w(BUEHNE), 0.03)
			los([[a[0], "Adrian", 34]])
			akt_da = -1
			halt = VOR + float(a[1])])
	sp.append(["theater_ende", func():
		halt = VOR + AKT + 1.0])
	sp.append(["theater_zu", func():
		halt = -1.0
		stueck = [["schlaf", "", 0]]
		t0 = -100.0])
