extends "res://spassort.gd"
## Runde 204 "Wunsch-Abend mit der Band": an jedem zweiten Abend kommen drei Gäste an die Bühne. Jeder hält ein Holzschild hoch, darauf sind Bild
## und Name von einem Lied. [E] am Gast macht das Lied an der Notenbahn (bandheld.gd) bereit. Trifft einer der Spieler gut (drei Sterne),
## ist der Gast froh und schenkt der Bühne etwas Seltenes. Es steht dann für immer am Konzert-Bogen, bewegt sich im Takt und lässt sich
## anstupsen. Acht Geschenke gibt es. Wer keine Lust hat, lässt es: die Gäste hören dann einfach zu und gehen in der Nacht nach Hause.
## Konzert, Tour und Pause der Band gehen immer vor. Der Host entscheidet. Alles steht in main.prog.wunschabend, deshalb geht der Abend nach
## dem Laden genauso weiter: {n: Nacht, g: [[Gast, Lied, froh]], da: [Geschenke auf der Bühne], froh: so viele Gäste waren schon froh}

const G204 := "res://models/wunsch204.glb"
const NR := 8                    # Zeile in spassort.BAND
const VON := 0.72                # Tageszeit: sie kommen
const STERNE := 3
const JE_ABEND := 3
const TIPP := 12.0               # Sekunden Geschenk-Tanz nach dem Anstupsen
## [Figur, Name, Hut, Haut, Geschenk, was er beim Schenken sagt]
const GAESTE := [
	["affe", "Kletter-Kati", "Hut_spaeher", 2, "Spiegelkugel", "Die hing ganz oben im höchsten Baum. Jetzt soll sie bei euch blinken!"],
	["holz", "Gärtner Gustav", "Hut_pflanzer", 5, "Tanzkaktus", "Mein Kaktus tanzt nur zu guter Musik. Bei euch hört er nicht mehr auf!"],
	["tukan", "Sängerin Selma", "", 0, "Goldenes Mikrofon", "Damit habe ich früher gesungen. Bei euch ist es richtig!"],
	["holz", "Schuster Schorsch", "Hut_saeger", 7, "Tanzende Stiefel", "Die beiden laufen mir immer weg, sobald Musik spielt. Behaltet sie!"],
	["affe", "Professor Pling", "Hut_koehler", 4, "Riesenmetronom", "Tick, tack! Es geht genau. Meistens."],
	["holz", "Lampen-Lotte", "", 3, "Blubberlampe", "Sie blubbert im Takt. Fragt mich nicht, warum!"],
	["holz", "Tante Trude", "Hut_faeller", 9, "Grammofon", "Es hat vierzig Jahre geschwiegen. Eben hat es mitgesummt!"],
	["tukan", "Fänger Flo", "", 0, "Trommelfrosch", "Der kleine Kerl braucht eine Band. Ich glaube, er hat sie gefunden!"]]
const RUFE := ["Spielt ihr mein Lied?", "Bitte, bitte, mein Lieblingslied!", "Kennt ihr das? Das ist so schön!", "Ein Wunsch! Ich habe einen Wunsch!"]
const NOCHMAL := "Das war schön! Spielt ihr es noch einmal?"
## Wo die Geschenke am Bogen stehen (Koordinaten des Bogens, -Z zeigt zum Feuer) und welcher Ton zum Anstupsen gehört
const ORTE := [Vector3(0, 3.12, -0.45), Vector3(-5.1, 0, -0.4), Vector3(5.05, 0, -0.6), Vector3(-6.2, 0, 0.1), Vector3(5.8, 0, 0.0), Vector3(-6.7, 0, -0.9), Vector3(6.6, 0, -1.0), Vector3(5.3, 0, 1.0)]
## Update 205: auf Baumstümpfen, sonst verdecken die Musiker von vorne das meiste
const STUMPF := [0.0, 2.1, 2.1, 1.6, 2.1, 0.35, 0.5, 2.7]
const TOENE := ["funkeln", "schelle", "pfiff", "klopf", "ticktack", "blubber", "ratter", "quak"]

var acc := 0.0
var gaeste: Array = []           # {f: Figur, i: Gast, schild, bild, titel, froh, da, ziel}
var steht_n := -1                # für diese Nacht stehen Figuren
var dinge := {}                  # Geschenk -> {n: Knoten, teile: [...], t: Anstupsen}
var b: Node3D
var war_da := false
var ruf_t := 3.0
var next_i := -1                 # Host: dieser Gast ist als Nächstes dran
var schon_gefragt := -1          # Host: Nacht, in der es losging


func offen() -> bool:
	return band_offen(NR)


func daten() -> Dictionary:
	return main.prog.get("wunschabend", {})


## [Gast, Lied, froh], solange der Abend läuft
func wuensche() -> Array:
	return daten().get("g", []) if aktiv() else []


func aktiv() -> bool:
	return not main.prog.is_empty() and daten().get("g", []).size() > 0 and int(daten().n) == fk.campleute.nacht() and fk.campleute.abend() and not stoert()


## Das große Konzert und die Tour gehen vor
func stoert() -> bool:
	return fk.konzert.still() or main.band_pause()


# ---------------------------------------------------------------- für bandheld.gd, bandhut.gd

## Nummer des Liedes, das als Nächstes gewünscht ist, sonst -1
func als_naechstes() -> int:
	var offene := wuensche().filter(func(g): return int(g[2]) == 0)
	if offene.is_empty():
		return -1
	var vor := offene.filter(func(g): return int(g[0]) == next_i)
	return fk.bandheld.lieder().find(str((vor if not vor.is_empty() else offene)[0][1]))


## Name des Gastes, der dieses Lied noch hören will, sonst ""
func wer_will(titel: String) -> String:
	for g in wuensche():
		if str(g[1]) == titel and int(g[2]) == 0:
			return GAESTE[int(g[0])][1]
	return ""


func koepfe() -> Array:
	return gaeste.filter(func(g): return g.da).map(func(g): return g.f.n.global_position)


# ---------------------------------------------------------------- Host

## Zwei, die noch nichts geschenkt haben, und ein alter Bekannter
static func auswahl(da: Array, wurf: int, lieder: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = wurf
	var neu: Array = range(GAESTE.size()).filter(func(i): return not i in da)
	var alt: Array = range(GAESTE.size()).filter(func(i): return i in da)
	for l in [neu, alt]:
		for i in range(l.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var x = l[i]
			l[i] = l[j]
			l[j] = x
	var wer: Array = neu.slice(0, 2 if not alt.is_empty() else JE_ABEND)
	wer.append_array(alt.slice(0, JE_ABEND - wer.size()))
	var titel: Array = []
	while titel.size() < wer.size():
		var t := rng.randi_range(0, lieder - 1)
		if not t in titel:
			titel.append(t)
	return range(wer.size()).map(func(i): return [wer[i], titel[i]])


func _host() -> void:
	var n: int = fk.campleute.nacht()
	if int(daten().get("n", -1)) == n or n % 2 == 1 or main.day_time < VON or main.day_time > 0.95 or stoert() or fk.karaoke.phase != "" or fk.campfest.laeuft():
		return
	if not main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(main._flat(main.FIRE_POS)) < 45.0):
		return
	beginnen(n)


func beginnen(n: int) -> void:
	var l: Array = fk.bandheld.lieder()
	var d: Dictionary = main.prog.get_or_add("wunschabend", {})
	d["n"] = n
	d["g"] = auswahl(d.get_or_add("da", []).map(func(x): return int(x)), n * 7919 + int(main.season), l.size()).map(func(w): return [w[0], str(l[w[1]]), 0])
	next_i = -1
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "Wunschabend! Drei Gäste stehen vor der Bühne und halten Schilder mit ihren Liedern hoch.")


## Aus bandheld.ergebnis, für jeden Spieler einmal je Lied
func gespielt(s: int, titel: String, treffer: int, n: int, ganz: bool) -> void:
	if not multiplayer.is_server() or n < 8 or treffer < 0 or treffer > n or not ganz and n < 20:
		return
	for g in wuensche():
		if str(g[1]) != titel or int(g[2]) != 0:
			continue
		if fk.bandheld.BN.Lauf.sterne_fuer(float(treffer) / n) >= STERNE:
			_froh(g, s)
		elif fk.bandheld.wer.size() <= 1:
			sagen.rpc(int(g[0]), NOCHMAL)
		return


func _froh(g: Array, s: int) -> void:
	g[2] = 1
	var i := int(g[0])
	var d: Dictionary = main.prog.wunschabend
	d["froh"] = int(d.get("froh", 0)) + 1
	var da: Array = d.get_or_add("da", [])
	var neu: bool = not da.any(func(x): return int(x) == i)
	if neu:
		da.append(i)
		main._send_team(0, "%s ist überglücklich! Neu auf eurer Bühne: %s (%d von %d)" % [tr(GAESTE[i][1]), tr(GAESTE[i][4]), da.size(), GAESTE.size()])
	else:
		main._send_team(0, "%s ist überglücklich und wirft euch Harz auf die Bühne." % tr(GAESTE[i][1]))
	var mit: Array = fk.bandheld.wer.keys() if not fk.bandheld.wer.is_empty() else [s]
	for p in mit:
		fk.buff(p, "ohrwurm", 300.0)
		if not neu:
			main._give(p, "harz", 1)
	next_i = -1
	main.sync_prog.rpc(main.prog)
	freude.rpc(i, neu)


@rpc("any_peer", "call_local", "reliable")
func req(was: String, i: int) -> void:
	var p = main._player(main._sender())
	if not multiplayer.is_server() or p == null or i < 0 or i >= GAESTE.size() or main._flat(p.global_position).distance_to(main._flat(main.FIRE_POS)) > 30.0:
		return
	if was == "wunsch" and wuensche().any(func(g): return int(g[0]) == i and int(g[2]) == 0):
		next_i = i
	elif was == "stups" and i in da_liste():
		stups.rpc(i)


func da_liste() -> Array:
	return range(GAESTE.size()) if alle else daten().get("da", []).map(func(x): return int(x))


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func sagen(i: int, t: String) -> void:
	for g in gaeste:
		if g.i == i:
			sagt(g.f, 2.9, tr(t), 4.0)


@rpc("authority", "call_local", "reliable")
func freude(i: int, neu: bool) -> void:
	if headless:
		return
	main.play_sfx("applaus", main.FIRE_POS + Vector3(4, 1.5, 0), 0.0)
	for g in gaeste:
		if g.i == i:
			g.froh = 6.0
			sagt(g.f, 2.4, tr(GAESTE[i][5]) if neu else tr("Danke! Das vergesse ich nie."), 7.0)
			main.confetti_at(g.f.n.global_position + Vector3(0, 2.0, 0))


@rpc("authority", "call_local", "reliable")
func stups(i: int) -> void:
	if dinge.has(i):
		dinge[i].t = TIPP
		main.play_sfx(TOENE[i], dinge[i].n.global_position, 2.0)
		main.chips(dinge[i].n.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.8, 0.3), 10)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.juke == null or not offen():
		return
	acc += delta
	if acc >= 0.5:
		acc = 0.0
		if multiplayer.is_server():
			_host()
		if not headless:
			_stellen()
			_buehne()
	if headless or main.local_player == null or main.local_player.global_position.distance_to(main.FIRE_POS) > 80.0:
		return
	_gaeste_tick(delta)
	_dinge_tick(delta)


## Wer heute Abend da ist, bekommt seine Figur. Nach dem Laden stehen sie gleich an ihrem Platz, sonst kommen sie den Weg herauf
func _stellen() -> void:
	var an := aktiv()
	if an and steht_n != int(daten().n):
		_weg()
		steht_n = int(daten().n)
		var orte := plaetze()
		var l := wuensche()
		var frisch: bool = l.all(func(g): return int(g[2]) == 0) and float(main.day_time) < VON + 0.03 and float(main.day_time) > VON - 0.01 and war_da
		for k in l.size():
			_gast(int(l[k][0]), str(l[k][1]), orte[k % orte.size()], frisch, k)
	elif not an and steht_n >= 0:
		steht_n = -1
		for g in gaeste:  # nach Hause
			g.weg = true
			g.da = false
			g.ziel = fk.konzert.feuer() + Vector3(-32, 0, 0)
	if an:
		for w in wuensche():
			for g in gaeste:
				if g.i == int(w[0]):
					g.schild.visible = int(w[2]) == 0


func _weg() -> void:
	for g in gaeste:
		g.f.n.queue_free()
	gaeste.clear()


func _gast(i: int, titel: String, ziel: Vector3, frisch: bool, k: int) -> void:
	var w: Array = GAESTE[i]
	var f: Dictionary = FIG.bauen(main, main, w[0], fk.konzert.feuer() + Vector3(-30.0 - k * 1.3, 0, 0) if frisch else ziel, -PI / 2, w[3], w[2])
	f.n.set_meta("darf_rein", true)
	f["klatsch"] = 0.0
	var hoch: float = 1.35 if w[0] == "holz" else 0.6
	var s := Node3D.new()
	s.position = Vector3(0.3, hoch, -0.42)
	s.rotation.x = 0.08
	f.k.add_child(s)
	var m := _teil("Wunschschild", s)
	m.visibility_range_end = 90.0
	var q := QuadMesh.new()
	q.size = Vector2(0.56, 0.56)
	var st := StandardMaterial3D.new()
	st.albedo_texture = main.icon_tex(fk.bandheld.lied_bild(titel))
	st.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	st.roughness = 1.0
	st.emission_enabled = true  # nachts soll man das Bild noch erkennen
	st.emission_texture = st.albedo_texture
	st.emission_energy_multiplier = 0.35
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = st
	mi.position = Vector3(0, 1.36, -0.09)
	mi.rotation.y = PI
	mi.visibility_range_end = 60.0
	s.add_child(mi)
	var l: Label3D = fk.schild(s, tr(titel), Vector3(0, 0.91, -0.09), 25, Color(0.24, 0.12, 0.05))
	l.width = 235.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.line_spacing = -7.0
	l.visibility_range_end = 40.0
	gaeste.append({"f": f, "i": i, "titel": titel, "schild": s, "froh": 0.0, "da": not frisch, "weg": false, "ziel": ziel, "art": w[0]})


func _teil(nm: String, eltern: Node, pos := Vector3.ZERO, ry := 0.0) -> MeshInstance3D:
	return fk.bandhut._teil(nm, eltern, pos, ry)


## Drei Plätze vor der Bühne, auf denen sie niemandem in der Notenbahn stehen und keinem Dorfbewohner auf den Füßen
func plaetze() -> Array:
	var leute := main.get_children().filter(func(n): return n is Node3D and n.visible and n.position.distance_to(main.FIRE_POS) < 16.0).map(func(n): return main._flat(n.position))
	var out := []
	for p in fk.bandhut.plaetze():
		if out.all(func(q): return q.distance_to(p) > 2.6) and leute.all(func(q): return q.distance_to(p) > 1.3):
			out.append(p)
		if out.size() == JE_ABEND:
			break
	return out if not out.is_empty() else [fk.konzert.feuer() + Vector3(-5, 0, 5)]


func _gaeste_tick(delta: float) -> void:
	ruf_t -= delta
	var buehne: Vector3 = fk.konzert.bogen_xf()
	var spielt: bool = main.juke.playing and not main.juke.auto and main.juke.jetzt() > 0
	var puls: float = main.juke.puls()
	var t := Time.get_ticks_msec() * 0.001
	for k in range(gaeste.size() - 1, -1, -1):
		var g: Dictionary = gaeste[k]
		var n: Node3D = g.f.n
		n.visible = not fk.bandheld.im_weg(n.global_position)
		g.froh = maxf(0.0, g.froh - delta)
		if not g.da:
			var d: Vector3 = main._flat(g.ziel - n.position)
			if d.length() < 0.12:
				if g.weg:
					n.queue_free()
					gaeste.remove_at(k)
					continue
				g.da = true
			var vor := n.position
			n.position = main.lplan.geh(g, vor, vor + d, delta * 3.2, delta, true)   # um Häuser herum statt hindurch
			var u := n.position - vor
			if u.length_squared() > 0.000001:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-u.x, -u.z), minf(1.0, delta * 8.0))
			g.f.k.position.y = absf(sin(t * 9.0 + k)) * 0.1
		else:
			var mein: bool = spielt and main.juke.title == g.titel
			# er schaut dich an, solange er wartet, sonst zur Bühne
			var hin: Vector3 = (buehne if spielt or not g.schild.visible else main.local_player.global_position) - n.position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-hin.x, -hin.z), minf(1.0, delta * 4.0))
			var s := absf(sin(puls * PI)) if spielt else absf(sin(t * 2.2 + k))
			g.f.k.position.y = s * (0.5 if g.froh > 0.0 else (0.24 if mein else (0.12 if spielt else 0.03)))
			g.f.k.rotation.z = 0.08 * sin(puls * PI) if spielt else 0.03 * sin(t * 1.4 + k)
		if g.schild.visible:  # beide Hände am Stiel
			g.f.arm_l.rotation = Vector3(1.75, 0, -0.75 if g.art == "holz" else -0.4)
			g.f.arm_r.rotation = Vector3(1.75, 0, 0.1)
			g.schild.rotation.z = 0.1 * sin(t * 2.6 + k * 2.0)
		else:
			var kl := sin(t * 14.0 + k)
			g.f.arm_l.rotation = Vector3(2.5 + 0.3 * kl if g.froh > 0.0 or spielt else 0.12, 0, -0.15)
			g.f.arm_r.rotation = Vector3(2.5 - 0.3 * kl if g.froh > 0.0 or spielt else 0.12, 0, 0.15)
	if ruf_t <= 0.0:
		ruf_t = randf_range(9.0, 15.0)
		var offene := gaeste.filter(func(g): return g.da and g.schild.visible and not g.weg)
		if not spielt and not offene.is_empty() and main.local_player.global_position.distance_to(main.FIRE_POS) < 26.0:
			sagt(offene.pick_random().f, 2.9, tr(RUFE.pick_random()), 3.2)


# ---------------------------------------------------------------- Die Geschenke auf der Bühne

func _buehne() -> void:
	if b == null or not is_instance_valid(b):
		b = fk.konzert.bogen_knoten()
		dinge.clear()
	for i in da_liste():
		if i >= 0 and i < GAESTE.size() and not dinge.has(i):
			_ding(i)
			if war_da:
				dinge[i].t = TIPP
				main.confetti_at(dinge[i].n.global_position + Vector3(0, 1.0, 0))
				main.play_sfx("fanfare", dinge[i].n.global_position, -4.0)
	war_da = true


func _ding(i: int) -> void:
	var n := Node3D.new()
	n.name = "Geschenk%d" % i
	n.position = ORTE[i] + Vector3(0, STUMPF[i], 0)
	b.add_child(n)
	if i > 0:
		n.rotation.y = -signf(ORTE[i].x) * -0.35
	var t := []
	match i:
		0:
			t = [_teil("Spiegelkugel", n)]
		1:
			_teil("KaktusTopf", n)
			t = [_teil("Kaktus", n, Vector3(0, 0.4, 0))]
		2:
			t = [_teil("Goldmikro", n)]
		3:
			t = [_teil("StiefelL", n, Vector3(-0.22, 0, 0)), _teil("StiefelR", n, Vector3(0.22, 0, 0))]
		4:
			_teil("Metronom", n)
			t = [_teil("MetronomPendel", n, Vector3(0, 0.2, -0.3))]
		5:
			_teil("Blubberlampe", n)
			for k in 4:
				t.append(_teil("Blubb", n))
		6:
			t = [_teil("Grammofon", n), _teil("Schallplatte", n, Vector3(0, 0.43, -0.08))]
		7:
			t = [_teil("Trommelfrosch", n), _teil("FroschArm", n, Vector3(-0.25, 0.42, -0.1)), _teil("FroschArm", n, Vector3(0.25, 0.42, -0.1))]
			t[2].scale.x = -1.0
	if i > 0:
		var hoch: float = STUMPF[i]
		for q in [[main._cyl(0.36, 0.46, hoch, 9), -0.5 * hoch, Color(0.42, 0.26, 0.14)], [main._cyl(0.33, 0.33, 0.03, 9), -0.01, Color(0.78, 0.58, 0.34)]]:
			var m := MeshInstance3D.new()
			m.mesh = q[0]
			m.material_override = main._mat(q[2])
			m.position.y = q[1]
			n.add_child(m)
		fk.kollision(n, [[Vector3(0.7, 1.0 + hoch, 0.7), Vector3(0, 0.5 - 0.5 * hoch, 0)]])
	dinge[i] = {"n": n, "teile": t, "t": 0.0}


## Alles geht im Takt, solange die Band spielt oder jemand daran gestupst hat
func _dinge_tick(delta: float) -> void:
	var laeuft: bool = main.juke.playing and not main.juke.auto and not main.band_pause()
	var uhr := Time.get_ticks_msec() * 0.001
	for i in dinge:
		var d: Dictionary = dinge[i]
		d.t = maxf(0.0, d.t - delta)
		var an: bool = laeuft or d.t > 0.0
		var p: float = main.juke.puls() if laeuft else uhr * 2.0
		var s := sin(p * PI)
		var h := absf(s)
		var t: Array = d.teile
		match i:
			0:
				t[0].rotation.y += delta * (1.6 if an else 0.25)
			1:
				t[0].rotation = Vector3(0, 0.5 * sin(p * PI * 0.5), 0.2 * s) if an else Vector3(0, 0, 0.02 * sin(uhr))
				t[0].scale = Vector3(1, 1.0 + (0.1 * h if an else 0.0), 1)
			2:
				t[0].rotation.x = -0.16 * h if an else 0.0
				t[0].rotation.z = 0.12 * s if an else 0.0
			3:
				t[0].position.y = 0.22 * maxf(0.0, s) if an else 0.0
				t[1].position.y = 0.22 * maxf(0.0, -s) if an else 0.0
				t[0].rotation.x = 0.5 * maxf(0.0, s) if an else 0.0
				t[1].rotation.x = 0.5 * maxf(0.0, -s) if an else 0.0
			4:
				t[0].rotation.z = 0.5 * s if an else 0.1
			5:
				for k in t.size():
					var u := fposmod(uhr * (0.35 if an else 0.09) + k * 0.27, 1.0)
					t[k].position = Vector3(0.05 * sin(uhr * 1.3 + k * 2.0), lerpf(0.45, 1.08, u), 0.05 * cos(uhr + k))
					t[k].scale = Vector3.ONE * sin(u * PI) * (1.0 + 0.4 * h if an else 0.9)
			6:
				t[1].rotation.y -= delta * (7.0 if an else 0.0)
				t[0].scale.y = 1.0 + (0.05 * h if an else 0.0)
			7:
				for k in [1, 2]:
					t[k].rotation.y = (1.0 if k == 1 else -1.0) * (-0.25 - 0.45 * h if an else -0.1)
				t[0].position.y = 0.05 * h if an else 0.0


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if main.local_player == null or fk.bandheld.spiele or main.local_player.global_position.distance_to(main.FIRE_POS) > 24.0:
		return []
	for g in gaeste:
		if g.da and not g.weg and fk.schaut(g.f.n.global_position + Vector3(0, 1.5, 0), 4.2, 0.86):
			return ["gast", g.i]
	for i in dinge:
		if fk.schaut(dinge[i].n.global_position + Vector3(0, 0.6 if i > 0 else 0.0, 0), 5.5 if i == 0 else 3.4, 0.93):
			return ["ding", i]
	return []


func prompt(t: Array) -> String:
	var w: Array = GAESTE[int(t[1])]
	if t[0] == "ding":
		return tr("[E] %s von %s anstupsen") % [tr(w[4]), tr(w[1])]
	for g in wuensche():
		if int(g[0]) == int(t[1]) and int(g[2]) == 0:
			return tr("[E] Für %s spielen: %s") % [tr(w[1]), tr(str(g[1]))]
	return tr("[E] Mit %s plaudern") % tr(w[1])


func use(t: Array) -> void:
	var i := int(t[1])
	if t[0] == "ding":
		req.rpc_id(1, "stups", i)
		return
	for g in wuensche():
		if int(g[0]) == i and int(g[2]) == 0:
			req.rpc_id(1, "wunsch", i)
			fk.bandheld.oeffnen()
			fk.bandheld.wahl = fk.bandheld.lieder().find(str(g[1]))
			main._fill_overlay()
			return
	sagen(i, "Ich summe es immer noch. La la la!")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for w in 40:
		var a := auswahl([1, 3, 4], w, 14)
		if a.size() != 3 or a[0][0] == a[1][0] or a[0][1] == a[1][1] or a[1][1] == a[2][1] or a.filter(func(x): return x[0] in [1, 3, 4]).size() != 1:
			f.append("wunschabend Auswahl %s" % [a])
			break
	if auswahl(range(8), 5, 14).size() != 3 or auswahl([], 5, 14).size() != 3:
		f.append("wunschabend Auswahl leer oder voll")
	if BAND[NR][0] != "wunschabend":
		f.append("wunschabend Zeile in BAND")
	if stoert():
		print("WUNSCHABEND: Band hatte keine Zeit, Ablauf nicht geprüft")
		return f
	var alt := [main.prog.get("wunschabend"), main.day_time, main.inv.duplicate(true), main.buffs.duplicate(true), main.prog.get("spass169")]
	var s: int = main._my_id()
	main.day_time = 0.8
	main.prog["wunschabend"] = {}
	beginnen(fk.campleute.nacht())
	var l := wuensche()
	if l.size() != 3 or als_naechstes() != fk.bandheld.lieder().find(str(l[0][1])) or wer_will(str(l[1][1])) != GAESTE[int(l[1][0])][1]:
		f.append("wunschabend fängt nicht an %s" % [daten()])
	else:
		gespielt(s, str(l[0][1]), 30, 100, true)      # schlecht gespielt: der Wunsch bleibt
		gespielt(s, "Ganz anderes Lied", 100, 100, true)
		if da_liste_echt().size() != 0:
			f.append("wunschabend schenkt ohne Grund")
		gespielt(s, str(l[0][1]), 80, 100, true)
		gespielt(s, str(l[0][1]), 80, 100, true)      # ein zweiter Spieler mit demselben Lied: nichts doppelt
		if da_liste_echt() != [int(l[0][0])] or int(daten().froh) != 1 or als_naechstes() != fk.bandheld.lieder().find(str(l[1][1])):
			f.append("wunschabend Geschenk %s" % [daten()])
		# mitten im Abend speichern und laden
		var d: Dictionary = JSON.parse_string(JSON.stringify(daten()))
		if not main.netzwelt.KOPIE._passt({"wunschabend": d, "bandhut": [3, 4]}, main.netzwelt.KOPIE.FORM) or main.netzwelt.KOPIE._passt({"wunschabend": {"da": [99]}}, main.netzwelt.KOPIE.FORM):
			f.append("wunschabend Kopie für Freunde")
		main.prog["wunschabend"] = d
		_host()                                          # fängt nicht noch einmal an
		if wuensche().size() != 3 or int(wuensche()[0][2]) != 1 or als_naechstes() < 0:
			f.append("wunschabend nach dem Laden %s" % [daten()])
		gespielt(s, str(l[1][1]), 80, 100, true)
		if da_liste_echt().size() != 2:
			f.append("wunschabend nach dem Laden kein Geschenk")
		var ph: String = fk.konzert.phase
		fk.konzert.phase = "haupt"
		if aktiv():
			f.append("wunschabend stört das Konzert")
		fk.konzert.phase = ph
		main.day_time = 0.4
		if aktiv():
			f.append("wunschabend am Tag")
	main.day_time = alt[1]
	main.inv = alt[2]
	main.buffs = alt[3]
	if alt[0] == null:
		main.prog.erase("wunschabend")
	else:
		main.prog["wunschabend"] = alt[0]
	if plaetze().size() != JE_ABEND:
		f.append("wunschabend nur %d Plätze" % plaetze().size())
	return f


func da_liste_echt() -> Array:
	return daten().get("da", []).map(func(x): return int(x))


func posen() -> void:
	var ma = main
	var vor := func(da: Array):
		ma.day_time = 0.76
		ma.prog["spass169"] = {"da": ["konzert", "buehne", "wunschabend"], "t": 0.0}
		ma.prog["buehne"] = {"st": 6, "t": 0.0}
		var l: Array = fk.bandheld.lieder()
		ma.prog["wunschabend"] = {"n": fk.campleute.nacht(), "g": [[0, l[2], 0], [1, l[9], 0], [2, l[12], 0]], "da": da, "froh": da.size()}
		ma.prog["bandhut"] = [fk.campleute.tag(), 6]
		steht_n = -1
		_stellen()
		_buehne()
	ma.shot_posen.append(["wunsch_gaeste", func():
		await vor.call([])
		var p: Vector3 = plaetze()[0]
		var q: Vector3 = p + (fk.konzert.feuer() - p).normalized() * 4.6
		fk.konzert._kamera(q + Vector3(0, 2.2, 0), p + Vector3(0, 1.4, 0))
		for g in gaeste:
			print("WUNSCHPLATZ ", g.f.n.position - fk.konzert.feuer())
		await get_tree().create_timer(1.6).timeout])
	ma.shot_posen.append(["wunsch_alle", func():
		await vor.call(range(8))
		fk.konzert._kamera(fk.konzert.feuer() + Vector3(-5.5, 3.4, 0.4), fk.konzert.feuer() + Vector3(8.0, 2.4, 0))
		fk.bandheld._spiel_lied(2)
		await get_tree().create_timer(6.0).timeout])
	for q in [["wunsch_vorn_l", 3.2], ["wunsch_vorn", 0.0], ["wunsch_vorn_r", -3.2]]:
		ma.shot_posen.append([q[0], func():
			var bo: Vector3 = fk.konzert.bogen_xf()
			var vorn: Vector3 = (fk.konzert.feuer() - bo).normalized()
			fk.konzert._kamera(fk.konzert.feuer() + vorn * 1.5 + vorn.cross(Vector3.UP) * q[1] + Vector3(0, 1.75, 0), bo + Vector3(0, 1.6, 0))
			await get_tree().create_timer(1.0).timeout])
	for q in [["wunsch_links", 5.6], ["wunsch_rechts", -5.6]]:
		ma.shot_posen.append([q[0], func():
			var o: Vector3 = b.global_transform * Vector3(q[1], 0, 0)
			fk.konzert._kamera(o + Vector3(-4.2, 2.0, 0), o + Vector3(0, 0.5, 0))
			await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["wunsch_kugel", func():
		fk.konzert._kamera(fk.konzert.feuer() + Vector3(0.5, 2.6, 0.3), fk.konzert.feuer() + Vector3(8.0, 2.7, 0))
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["wunsch_oben", func():
		var f: Vector3 = fk.konzert.feuer()
		fk.konzert._kamera(f + Vector3(2.0, 21.0, 0.01), f + Vector3(2.0, 0, 0))
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["wunsch_froh", func():
		_froh(wuensche()[0], ma._my_id())
		_stellen()
		var p: Vector3 = plaetze()[0]
		fk.konzert._kamera(p + (fk.konzert.feuer() - p).normalized() * 3.4 + Vector3(0, 1.9, 0), p + Vector3(0, 1.3, 0))
		await get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["wunsch_fenster", func():
		fk.zeig_fenster(fk.bandheld, ma.dorf.spot_pos())
		fk.bandheld.wahl = als_naechstes()
		ma._fill_overlay()
		await get_tree().create_timer(1.0).timeout])
