extends "res://tier216.gd"
## Runde 217 "Der Mieter": der erste große Lacher in den ersten fünf Minuten, und danach ein Nachbar fürs Leben.
## 1. Dein erster Baum fällt, und ein Affe mit Koffer plumpst heraus: "Da hab ich GEWOHNT!" Beleidigt zieht er in den dicken Baum daneben.
## 2. Genau den fällst du als Nächstes. Er fliegt in hohem Bogen heraus, der Koffer platzt auf.
## 3. Am Verkaufskreis sitzt er mit dem Schild "Wohnung gesucht" und kommt auf eine Idee: dein eigener Baum im Camp, den darf keiner fällen!
## 4. Dort wohnt er. [E] klopft an, einmal am Camp-Tag zahlt er Miete in Bananen und richtet sich weiter ein.
## Jeder Spieler hat seinen eigenen Mieter, alle sehen alle. Der Host zählt: prog.mieter {Name: [Stufe, Tag der letzten Miete, wie viele Mieten]}

const PLATZ := AABB()
const NAMEN := ["Herr Banani", "Frau Krümel", "Onkel Knack", "Tante Zwick"]
const WORTE := [
	[[1.2, "HALLO?! Da hab ich GEWOHNT!"], [3.5, "Dritter Stock! Mit Balkon!"], [5.6, "Dann zieh ich eben in den Dicken. Den fällt KEINER!"]],
	[[0.1, "NICHT SCHON WIEEEDER!"], [2.7, "Du. Schon wieder DU!"], [4.4, "Ich zieh ins Camp! Da fällt wenigstens keiner was!"]],
]
const GEHT := [7.8, 6.4]        # ab dann läuft er los
const ENDE := 16.0
const OPA_WARTET := 7.0         # so lange kommt Opa später, sonst liegt sein Film auf dem Lacher (anfang.dick)
const HALLO := "Der Abrissmensch! Finger weg von meinem Koffer!"
const IDEE := "Moment. DEIN Baum im Camp! Den darfst du gar nicht fällen! Ha! Hier, die Kaution."
const KAUTION := 5.0            # so viele Stämme ist sie wert
const SPRUCH := ["Wer da? Ach, der Abrissmensch.", "Klopf leiser! Nebenan wohnt ein Eichhörnchen. Sehr empfindlich.", "Ich hab die Axt gesehen! Leg sie weg! Gaaanz langsam!",
	"Herrliche Aussicht. Überall Stümpfe. Danke auch.", "Hausordnung, Punkt eins: Nicht fällen! Punkt zwei: Siehe Punkt eins.", "Du hast Sägemehl im Gesicht. Steht dir. Lenkt vom Rest ab.",
	"Mama hat gesagt: Zieh nie zu einem Holzfäller. Mama hatte recht.", "Kannst du morgens später hacken? So gegen nie?", "Ich hab dich bewertet. Ein Stern. Der Vermieter riecht nach Harz."]
const MIETE := ["Die Miete! Zwei Bananen. Eine ist schon probiert.", "Zwei Bananen, wie immer. Quittung? Riech einfach dran.", "Hier, die Miete. Die Dusche geht nicht. Ach so, das ist der Regen."]
const STEHT := Vector3(-2.35, 0, -1.55)   # vor dem eigenen Baum, neben dem Namensschild (meinbaum.PLATZ)
## [ab so vielen Mieten, Datei, Teil, Ort am Baum, Drehung, Größe]
const MOEBEL := [[1, "einrichtung", "Ein_blumen", Vector3(-3.3, 0, -1.9), 0.0, 1.0], [3, "tiere215", "UrLiege", Vector3(-3.1, 0, 0.3), 0.0, 1.0], [5, "tiere215", "UrSchirm", Vector3(-3.1, 0, 1.5), 0.0, 0.9]]
const WEIT := 45.0
const WARTE_S := 2.5

var szenen: Array = []          # [{f, akt, t, von, land, nach, wort, sachen}]
var da := {}                    # Name -> {f, stufe, n, t}: sitzt am Kreis oder wohnt am Baum
var acc := 0.0
var bei_t := 0.0                # so lange steht man schon bei seinem Mieter am Kreis
var gefragt := false


func offen() -> bool:
	return alle or stand(ich())[0] >= 3


func ich() -> String:
	return main._pname(main._my_id()) if main.local_player else ""


func stand(name_: String) -> Array:
	return main.prog.get("mieter", {}).get(name_, [0, -1, 0])


func heisst(name_: String) -> String:
	return NAMEN[maxi(0, main.prog.get("mieter", {}).keys().find(name_)) % NAMEN.size()]


func bauen() -> void:
	node = Node3D.new()
	node.name = "Mieter"
	main.add_child(node)


# ---------------------------------------------------------------- Host

## Aus funktionen.on_fell. Der erste Baum, dann der erste dicke danach
func gefaellt(s: int, idx: int) -> void:
	if main.t_zone[idx] < 1 or main.hs.ms.faellt_langsam(idx):  # im Meisterschlag steht er sonst vor der Kamera, er kommt beim nächsten
		return
	var pn: String = main._pname(s)
	var st := stand(pn)
	var akt := 0 if st[0] == 0 else (1 if st[0] == 1 and main.t_size[idx] == 2 else -1)
	if akt < 0:
		return
	_merken(pn, [akt + 1, -1, 0])
	raus_fx.rpc(s, main.tree_pos(idx), akt)


func _merken(pn: String, st: Array) -> void:
	main.prog.get_or_add("mieter", {})[pn] = st
	main.sync_prog.rpc(main.prog)


## Läuft bei diesem Spieler noch der Auftritt im Wald? Dann lässt sich Opa Zeit
func waldszene(s: int) -> bool:
	return stand(main._pname(s))[0] < 3


@rpc("any_peer", "call_local", "reliable")
func req_einzug() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null:
		return
	var pn: String = main._pname(s)
	if stand(pn)[0] != 2 or main._flat(p.global_position).distance_to(kreis()) > 20.0:
		return
	_merken(pn, [3, -1, 0])
	var geld: float = KAUTION * main.stamm_geld(main.unlocked_zone, main.unlocked_zone)
	main.money += geld
	einzug_fx.rpc(pn, geld)


@rpc("any_peer", "call_local", "reliable")
func req_klopfen(pn: String) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	var o = wohnt(pn)
	if not multiplayer.is_server() or p == null or o == null or stand(pn)[0] != 3 or main._flat(p.global_position).distance_to(main._flat(o * STEHT)) > 6.0:
		return
	var st: Array = stand(pn)
	var tag_: int = main.draussen.klima.tage()
	var zahlt: bool = main._pname(s) == pn and int(st[1]) != tag_
	if zahlt:
		_merken(pn, [3, tag_, int(st[2]) + 1])
		main._give(s, "banane", 2)
	klopf_fx.rpc(pn, randi() % SPRUCH.size(), zahlt)


# ---------------------------------------------------------------- Orte

## Der Verkaufskreis am Sägebock
func kreis() -> Vector3:
	return main._flat(main.tutor.ziel_pos("muehle"))


## Der eigene Baum dieses Spielers (nur wer da ist, hat einen Platz), null = gerade keiner
func wohnt(pn: String) -> Variant:
	for t in main.meinbaum.baeume:
		if t.name != "" and t.name == main.SPRACHE.person(pn) and (t.node as Node3D).visible:
			return (t.node as Node3D).global_transform
	return null


# ---------------------------------------------------------------- Alle: die zwei Auftritte im Wald

func _affe(ort: Vector3) -> Dictionary:
	var f: Dictionary = FIG.bauen(main, node, "affe", ort, 0.0)
	f.n.set_meta("darf_rein", true)
	f["koffer"] = fk.teil(f.arm_r, "tiere215", "UrKoffer", Vector3(0, -0.95, -0.05), PI / 2, 0.75)
	return f


@rpc("authority", "call_local", "reliable")
func raus_fx(peer: int, stumpf: Vector3, akt: int) -> void:
	var p = main._player(peer)
	if headless or p == null or main.local_player == null or main._flat(main.local_player.global_position).distance_to(main._flat(stumpf)) > WEIT:
		return
	var zu: Vector3 = main._flat(p.global_position - stumpf)
	zu = zu.normalized() if zu.length() > 0.3 else Vector3.BACK
	var land := Vector3.INF
	for w in [2.2, -2.2, 1.7, -1.7, 1.2, -1.2]:  # schräg hinter dem Stumpf: ganz zu sehen, nie durchs Gesicht, nicht in einem Baum
		land = main._flat(stumpf) + zu.rotated(Vector3.UP, w) * 3.0
		if not main._tree_near(land, 0.6):
			break
	land.y = main._ground_y(land, p.global_position.y)
	var dick: int = main.tutor._dicker(main._flat(stumpf)) if akt == 0 else -1
	if dick >= 0 and main.tree_pos(dick).distance_to(stumpf) > 35.0:
		dick = -1
	var nach: Vector3 = main.tree_pos(dick) if dick >= 0 else land + main._flat(kreis() - land).normalized() * (60.0 if akt == 1 else 25.0)
	var f := _affe(stumpf)
	f.n.visible = false
	szenen.append({"f": f, "akt": akt, "t": -1.0 if akt == 0 else 0.0, "von": stumpf + Vector3(0, 1.0 if akt == 0 else 3.5, 0), "land": land, "nach": nach, "dick": dick, "wort": 0, "peer": peer, "sachen": [], "gelandet": false})


func _szene(s: Dictionary, delta: float) -> bool:
	s.t += delta
	var t: float = s.t
	var f: Dictionary = s.f
	if t < 0.0:
		return true
	f.n.visible = true
	var akt: int = s.akt
	var flug := 0.8 if akt == 0 else 2.1
	var worte: Array = WORTE[akt]
	if s.wort < worte.size() and t > worte[s.wort][0]:
		sagt(f, 1.9, worte[s.wort][1], 2.1)
		ton("schnatter" if s.wort > 0 or akt == 0 else "huiii", f.n.global_position, 0.0, 1.0 + 0.1 * s.wort)
		s.wort += 1
	if t < flug:
		var x := t / flug
		f.n.position = (s.von as Vector3).lerp(s.land, x) + Vector3(0, sin(x * PI) * (1.6 if akt == 0 else 3.0), 0)
		f.n.rotation.x = x * TAU * (1.0 if akt == 0 else 3.0)
		for a in ["arm_l", "arm_r"]:
			f[a].rotation.x = 2.6 + sin(t * 30.0) * 0.4
		return true
	if not s.gelandet:
		s.gelandet = true
		f.n.rotation.x = 0.0
		f.n.position = s.land
		ton("plumps", s.land)
		main.chips(s.land + Vector3(0, 0.3, 0), Color(0.6, 0.45, 0.25), 18)
		if akt == 1:
			_platzt(s)
	if t < GEHT[akt]:
		_schimpfen(s, t < flug + 0.7, delta)
		return true
	return _abgang(s, delta) and t < ENDE


## Sitzt erst belämmert da, dann hüpft und fuchtelt er
func _schimpfen(s: Dictionary, sitzt: bool, delta: float) -> void:
	var f: Dictionary = s.f
	var t: float = s.t
	var p = main._player(s.peer)
	if p:
		dreht(f, p.global_position - f.n.global_position, delta)
	f.k.position.y = lerpf(f.k.position.y, -0.3 if sitzt else absf(sin(t * 9.0)) * 0.12, minf(1.0, delta * 9.0))
	f.k.rotation.z = sin(t * 14.0) * 0.25 if sitzt else 0.0
	f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, 0.4 if sitzt else 2.0 + sin(t * 13.0) * 0.6, minf(1.0, delta * 12.0))
	f.arm_r.rotation.x = 0.1
	f.kopf.rotation = Vector3(0, 0, sin(t * 17.0) * 0.12)


## Alles wieder in den Koffer und weg: in den dicken Baum hinauf oder Richtung Camp
func _abgang(s: Dictionary, delta: float) -> bool:
	var f: Dictionary = s.f
	_weg_damit(s)
	f.koffer.visible = true
	f.k.rotation.z = 0.0
	if s.has("hoch"):
		s.hoch += delta
		f.n.position.y += delta * 3.2
		f.arm_l.rotation.x = 2.4 + sin(s.t * 14.0) * 0.5
		f.arm_r.rotation.x = 2.4 - sin(s.t * 14.0) * 0.5
		if s.hoch > 1.6:
			main.chips(f.n.global_position, Color(0.3, 0.6, 0.2), 16)
			return false
		return true
	if s.dick >= 0 and main.t_state[s.dick] != 0:   # der Dicke ist schon weg
		return false
	if main._flat(s.nach - f.n.position).length() > (main.tree_r(s.dick) + 0.35 if s.dick >= 0 else 0.5):
		laufen(f, s.nach, 5.0, delta)
		return true
	if s.dick < 0:
		return false
	s["hoch"] = 0.0
	sagt(f, 1.9, "Ah! Viel stabiler!", 1.6)
	return true


func _weg_damit(s: Dictionary) -> void:
	for x in s.get("sachen", []):
		if is_instance_valid(x):
			x.queue_free()
	s["sachen"] = []


## Der Koffer platzt auf: seine Sachen fliegen herum
func _platzt(s: Dictionary) -> void:
	s.f.koffer.visible = false
	ton("kiste", s.land, 2.0, 0.8)
	var teile := [["tiere215", "UrKoffer", 0.8], ["tiere215", "MaBanane", 0.6], ["haus215", "Socke", 1.0], ["haus215", "Socke", 1.0], ["tiere215", "UrBrille", 1.0], ["einrichtung", "Ein_wanduhr", 0.6]]
	for i in teile.size():
		var mi: Node3D = fk.teil(node, teile[i][0], teile[i][1], s.land + Vector3(0, 0.6, 0), i * 1.1, teile[i][2])
		var hin: Vector3 = s.land + Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * (1.1 + 0.25 * (i % 3))
		hin.y = main._ground_y(hin, s.land.y) + 0.08
		var a: Vector3 = mi.position
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_method(func(x: float) -> void: mi.position = a.lerp(hin, x) + Vector3(0, sin(x * PI) * 1.7, 0), 0.0, 1.0, 0.7 + 0.08 * i)
		tw.tween_property(mi, "rotation:y", mi.rotation.y + 7.0, 0.7)
		s.sachen.append(mi)


func laufen(f: Dictionary, nach: Vector3, tempo: float, delta: float) -> void:
	var vor: Vector3 = f.n.position
	f.n.position = main.lplan.geh(f, vor, vor + main._flat(nach - vor), tempo * delta, delta, true)   # um Häuser und Bäume herum
	var d: Vector3 = f.n.position - vor
	if d.length_squared() > 0.000001:
		dreht(f, d, delta, 10.0)
	f.n.position.y = lerpf(f.n.position.y, main._ground_y(f.n.position, 0.0), minf(1.0, delta * 9.0))
	f["weg"] = float(f.get("weg", 0.0)) + tempo * delta
	var g := sin(float(f.weg) * 4.5)
	f.bein_l.rotation.x = g * 0.8
	f.bein_r.rotation.x = -g * 0.8
	f.arm_l.rotation.x = -g * 0.9
	f.arm_r.rotation.x = 0.15
	f.kopf.rotation = Vector3.ZERO
	f.k.position.y = absf(g) * 0.08


# ---------------------------------------------------------------- Alle: am Kreis und am eigenen Baum

func _brett(f: Dictionary, text: String, ort: Vector3) -> void:
	fk.kiste(f.n, Vector3(0.07, 1.25, 0.07), ort + Vector3(0, 0.62, 0), Color(0.42, 0.27, 0.13))
	fk.kiste(f.n, Vector3(1.15, 0.62, 0.05), ort + Vector3(0, 1.3, -0.05), Color(0.93, 0.85, 0.64))
	var l: Label3D = fk.schild(f.n, "", ort + Vector3(0, 1.3, -0.085), 24, Color(0.25, 0.13, 0.04))
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text = text


## Zweimal in der Sekunde: Wer sitzt oder wohnt in der Nähe?
func _nachsehen() -> void:
	var lp: Vector3 = main._flat(main.local_player.global_position)
	var alle_: Dictionary = main.prog.get("mieter", {})
	var i := 0
	for pn in alle_:
		var st: Array = alle_[pn]
		var o = null
		if st[0] == 2 and main.players_node.get_children().any(func(p): return main._pname(p.peer_id) == pn):
			o = _am_kreis(i)
			i += 1
		elif st[0] == 3:
			o = wohnt(pn)
		if o != null and st[0] == 3:
			o = o * Transform3D(Basis(), STEHT)
		var nah_: bool = o != null and main._flat(o.origin).distance_to(lp) < 32.0
		if da.has(pn) and (not nah_ or da[pn].stufe != st[0] or da[pn].n != st[2] or da[pn].f.n.position.distance_to(o.origin) > 0.5):
			da[pn].f.n.queue_free()
			da.erase(pn)
		if nah_ and not da.has(pn):
			_hinsetzen(pn, st, o)


## Neben dem Verkaufskreis, einer neben dem anderen, Blick zum Kreis
func _am_kreis(i: int) -> Transform3D:
	var k := kreis()
	var quer: Vector3 = main._flat(main.SPAWN - k).normalized().rotated(Vector3.UP, PI / 2)
	var ort := k + quer * (3.6 + 1.9 * i)
	ort.y = main._ground_y(ort, 0.0)
	return Transform3D(Basis(Vector3.UP, atan2(quer.x, quer.z)), ort)


func _hinsetzen(pn: String, st: Array, o: Transform3D) -> void:
	var f := _affe(o.origin)
	f.n.rotation.y = o.basis.get_euler().y
	f.arm_r.remove_child(f.koffer)
	f.n.add_child(f.koffer)
	if st[0] == 2:   # sitzt auf dem Koffer, daneben das Schild
		f.koffer.position = Vector3(0, 0, 0.05)
		f.koffer.rotation = Vector3.ZERO
		f.k.position.y = 0.12
		f.bein_l.rotation.x = 1.4
		f.bein_r.rotation.x = 1.4
		_brett(f, tr("WOHNUNG GESUCHT\nBitte ohne Axt!"), Vector3(0.95, 0, -0.1))
	else:
		f.koffer.position = Vector3(-0.75, 0, 0.25)
		_brett(f, tr("HIER WOHNT\n%s\nNICHT FÄLLEN!") % tr(heisst(pn)).to_upper(), Vector3(1.0, 0, 0.1))
		for m in MOEBEL:
			if int(st[2]) >= m[0]:
				fk.teil(f.n, m[1], m[2], m[3] - STEHT, m[4], m[5])
	da[pn] = {"f": f, "stufe": st[0], "n": st[2], "t": randf() * 5.0}


@rpc("authority", "call_local", "reliable")
func einzug_fx(pn: String, geld: float) -> void:
	if headless or not da.has(pn) or da[pn].stufe != 2:
		return
	var f: Dictionary = da[pn].f
	da.erase(pn)
	var o = wohnt(pn)
	sagt(f, 2.0, IDEE, 4.5)
	ton("schnatter", f.n.global_position)
	if pn == ich():
		main.float_text(f.n.global_position + Vector3(0, 2.6, 0), "+%s Geld" % main.fmt(geld), Color(1.0, 0.85, 0.3), 70)
		main.play_sfx("coin", null, -2.0)
	szenen.append({"f": f, "akt": 2, "t": 0.0, "nach": (o * STEHT) if o != null else main.SPAWN})


## Erst die Idee, dann mit Schild und Koffer unterm Arm ins neue Zuhause
func _zieht_ein(s: Dictionary, delta: float) -> bool:
	s.t += delta
	var f: Dictionary = s.f
	if s.t < 3.5:
		f.arm_l.rotation.x = 2.7 + sin(s.t * 14.0) * 0.4
		f.k.position.y = 0.12 + absf(sin(s.t * 8.0)) * 0.15
		return true
	laufen(f, s.nach, 6.0, delta)
	return s.t < 14.0 and main._flat(s.nach - f.n.position).length() > 0.4


@rpc("authority", "call_local", "reliable")
func klopf_fx(pn: String, nr_: int, zahlt: bool) -> void:
	if headless or not da.has(pn):
		return
	var f: Dictionary = da[pn].f
	ton("klack", f.n.global_position, 0.0, 0.8)
	sagt(f, 1.9, MIETE[int(stand(pn)[2]) % MIETE.size()] if zahlt else SPRUCH[nr_ % SPRUCH.size()], 3.6)
	ton("schnatter", f.n.global_position, -4.0, 1.1)
	da[pn]["redet"] = 3.0
	if zahlt:
		main.chips(f.n.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.2), 14)


func _process(delta: float) -> void:
	if headless or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	for s in szenen.duplicate():
		if not (_zieht_ein(s, delta) if s.akt == 2 else _szene(s, delta)):
			_weg_damit(s)
			s.f.n.queue_free()
			szenen.erase(s)
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		_nachsehen()
	for pn in da:
		var d: Dictionary = da[pn]
		d.t += delta
		d["redet"] = float(d.get("redet", 0.0)) - delta
		d.f.kopf.rotation.y = sin(d.t * 0.7) * 0.5
		d.f.arm_l.rotation.x = 2.0 + sin(d.t * 12.0) * 0.5 if d.redet > 0.0 else 0.3 + sin(d.t * 1.3) * 0.15
	_idee(delta)


## Steht man eine Weile bei seinem Mieter am Kreis, kommt ihm die Idee
func _idee(delta: float) -> void:
	var d: Dictionary = da.get(ich(), {})
	if d.is_empty() or d.stufe != 2 or main.film.an or main.overlay_kind != "" or main._flat(main.local_player.global_position).distance_to(main._flat(d.f.n.position)) > 13.0:
		return
	if bei_t == 0.0:
		sagt(d.f, 2.0, HALLO, 2.4)
		ton("schnatter", d.f.n.global_position)
		d["redet"] = 2.4
	bei_t += delta
	if bei_t > WARTE_S and not gefragt:
		gefragt = true
		req_einzug.rpc_id(1)


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if headless or main.local_player == null:
		return []
	for pn in da:
		if da[pn].stufe == 3 and fk.schaut(da[pn].f.n.global_position + Vector3(0, 0.8, 0), 3.2, 0.86):
			return ["klopf", pn]
	return []


func prompt(t: Array) -> String:
	return tr("[E] Bei %s anklopfen") % tr(heisst(t[1]))


func use(t: Array) -> void:
	req_klopfen.rpc_id(1, t[1])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("mieter")
	var geld: float = main.money
	var ort: Vector3 = main.local_player.global_position
	main.prog["mieter"] = {}
	var klein: int = range(main.t_pos.size()).filter(func(i): return main.t_zone[i] == 1 and main.t_size[i] == 1).front()
	var gross: int = range(main.t_pos.size()).filter(func(i): return main.t_zone[i] == 1 and main.t_size[i] == 2).front()
	var pn := ich()
	gefaellt(1, klein)
	gefaellt(1, klein)
	if stand(pn)[0] != 1:
		f.append("mieter: erster Baum %s" % [stand(pn)])
	gefaellt(1, gross)
	main.local_player.global_position = kreis() + Vector3(60, 0, 0)
	req_einzug()
	if stand(pn)[0] != 2:
		f.append("mieter: zieht von weitem ein %s" % [stand(pn)])
	main.local_player.global_position = kreis()
	req_einzug()
	req_einzug()
	if stand(pn)[0] != 3 or not is_equal_approx(main.money, geld + KAUTION * main.stamm_geld(main.unlocked_zone, main.unlocked_zone)):
		f.append("mieter: Einzug %s Geld %.1f" % [stand(pn), main.money - geld])
	var o = wohnt(pn)
	if o == null:
		f.append("mieter: kein eigener Baum")
	else:
		main.local_player.global_position = o * STEHT + Vector3(0, 0, 1)
		req_klopfen(pn)
		req_klopfen(pn)
		if stand(pn)[2] != 1:
			f.append("mieter: Miete %s" % [stand(pn)])
	main.local_player.global_position = ort
	main.money = geld
	if alt == null:
		main.prog.erase("mieter")
	else:
		main.prog["mieter"] = alt
	return f


## --shot --spass=mieter (--camp0 zeigt den Anfang)
func posen() -> void:
	var warte := func(t: float) -> void: await get_tree().create_timer(t).timeout
	for akt in 2:
		for zt in ([2.6, 4.4, 9.4] if akt == 0 else [0.9, 3.4, 5.2]):
			main.shot_posen.append(["mieter_akt%d_%02d" % [akt + 1, int(zt * 10)], _akt_pose.bind(akt, zt)])
	main.shot_posen.append(["mieter_kreis", func():
		_leeren()
		set_process(true)
		main.prog["mieter"] = {ich(): [2, -1, 0]}
		gefragt = true
		main._pose(kreis() + main._flat(main.SPAWN - kreis()).normalized() * 6.0 + Vector3(0, 0.4, 0), kreis() + Vector3(0, 1.2, 0), -0.05)
		await warte.call(1.5)])
	main.shot_posen.append(["mieter_baum", func():
		main.prog["mieter"] = {ich(): [3, -1, 5]}
		var o = wohnt(ich())
		if o == null:
			return
		main._pose(o * Vector3(-1.5, 0.4, -7.5), o * Vector3(-1.5, 1.4, 0), -0.02)
		await warte.call(1.5)
		klopf_fx(ich(), 4, false)
		await warte.call(0.8)])


func _leeren() -> void:
	for s in szenen:
		_weg_damit(s)
		s.f.n.queue_free()
	szenen.clear()


func _akt_pose(akt: int, zt: float) -> void:
	set_process(false)
	if szenen.is_empty() or szenen[0].akt != akt:
		_leeren()
		var b: int = main.anfang.erster_baum()
		main.anfang.baum = b
		main.anfang._hinstellen()
		if main.local_player.first_person:
			main.local_player.toggle_view()
		await get_tree().create_timer(0.5).timeout
		raus_fx(main._my_id(), main.tree_pos(b), akt)
	while szenen[0].t < zt:
		_szene(szenen[0], 0.05)
	await get_tree().create_timer(0.9).timeout
