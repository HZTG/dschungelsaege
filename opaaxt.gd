extends Node
## Update 163: Opas Axt wird in fünf Stufen zur Legende, und der Übungsstamm an der Schmiede.
## - Stufe 1 bringt Opa selbst (anfang.gd). Für jede weitere hat er eine echte Aufgabe (Fenster bei Opa am Lagerfeuer, Reiter "Opas Axt").
##   Ist sie geschafft, nimmt er die Axt, macht sie besser und drückt sie einem wieder in die Hand: kleine Szene, neue Gestalt, neues Können.
## - Sie wächst mit: mit WACHS Bäumen in einer härteren Zone, und sie ist nie schwächer als eine gefundene Axt (beute.opa_lernt).
## - Was sie kann, steht als Eigenschaft an der Axt: domino (main._domino), funken und riese (beute.schlag_mult), erz (main.req_mine),
##   blitz (schlag() hier), weich (player.gd fragt spuert()).
## - Übungsstamm: zwei gleiche Holztürme, links schlägt dein Werkzeug, rechts das nächste. So sieht man vor dem Kauf, was es bringt.
## Daten: prog.beute[Name].a (Modell 20 bis 24 = Stufe 1 bis 5), prog.beute[Name].opa_n {Aufgabe: Zahl}

const WACHS := 20
const NAEHE := 9.0             # so nah muss man bei Opa stehen (Host prüft)
const ST := [
	{"n": "Opas Axt", "ab": 1, "s": 2, "t": {"riese": 0.4, "wucht": 0.4}, "kann": "Schwer und schartig. Gut gegen dicke Bäume.", "auf": {}, "gib": {}, "wort": ""},
	{"n": "Opas lebendige Axt", "ab": 4, "s": 2, "t": {"domino": 1.0, "riese": 0.4}, "kann": "Ihr Stiel hat ausgeschlagen. Fallende Bäume reißen einen mehr mit.",
		"auf": {"dick": 12}, "gib": {"harz": 10}, "wort": "Guck. Die lebt ja noch."},
	{"n": "Opas Zwergen-Axt", "ab": 9, "s": 3, "t": {"funken": 1.0, "erz": 1.0, "riese": 0.3}, "kann": "Jeder 5. Schlag zählt doppelt. Erz bricht doppelt so schnell, auch wenn sie im Rucksack bleibt.",
		"auf": {"kammer": 3}, "gib": {"eisen": 8}, "wort": "Zwergenstahl. Nicht schlecht, Kleiner."},
	{"n": "Opas Donner-Axt", "ab": 15, "s": 3, "t": {"blitz": 1.0, "wucht": 0.5, "riese": 0.3}, "kann": "Jeder 8. Schlag schickt einen Blitz in den nächsten Baum.",
		"auf": {"riese": 3}, "gib": {"kristall": 4}, "wort": "Halt sie bloß nicht in die Badewanne."},
	{"n": "Opas Herz-Axt", "ab": 21, "s": 4, "t": {"weich": 1.0, "riese": 0.5}, "kann": "Ein Stück Herz vom Mega-Baum. Sie findet die weiche Stelle von selbst.",
		"auf": {"fund": 5}, "gib": {"juwel": 3}, "wort": "Mehr kann ich dir nicht geben. Mach was draus."},
]
const AUFGABE := {"dick": ["Fäll %d dicke Bäume mit Opas Axt", "tool0"], "kammer": ["Löse %d Kammern in der Tiefe der Mine", "mine"],
	"riese": ["Fäll %d riesige Bäume mit Opas Axt: Boss, Wächter oder Ent", "tool0"], "fund": ["Findet %d verlorene Zwergensachen in der Tiefe", "zwerge"]}
const ERKLAER := {"dick": "Dicke Bäume erkennst du am breiten Stamm.", "kammer": "Nimm den Förderkorb in der Mine ganz nach unten.",
	"riese": "Ihre Lebensleiste steht groß oben im Bild.", "fund": "In jeder Kammer liegt eine. Alle im Team zählen mit."}

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D               # Übungsstamm
const PLATZ := AABB(Vector3(-1.75, 0, -0.7), Vector3(3.5, 2.5, 1.4))
const SCHEIBEN := 10
const HOCH := 0.13
const BODEN := 0.47
const HUB := 0.55              # Sekunden je Schlag links
var tuerme := []               # je Seite: {s: [Scheiben], a: Axt, l: Schild, x, weg, n, t, takt, kraft, fertig}
var probe_t := -1.0            # < 0 = steht still
var ruhe := 0.0
var gestapelt := -1           # Werkzeug-Stufe, für die die Türme gerade stehen
var donner := {}               # Host: peer -> Schläge seit dem letzten Blitz


# ---------------------------------------------------------------- Stufen

func axt(pn: String) -> Dictionary:
	for a in main.beute.aexte_von(pn):
		if int(a.m) >= main.beute.OPA_M and int(a.m) < main.beute.verrueckt.AB:
			return a
	return {}


## 0 = noch keine, sonst 1 bis 5
func stufe(pn: String) -> int:
	var a := axt(pn)
	return 0 if a.is_empty() else int(a.m) - main.beute.OPA_M + 1


func naechste_m(pn: String) -> int:
	return main.beute.OPA_M + clampi(stufe(pn), 0, ST.size() - 1)


func stand(pn: String, k: String) -> int:
	if k == "fund":
		return (main.prog.get("tiefe", {}).get("fund", []) as Array).size()
	return int(main.prog.get("beute", {}).get(pn, {}).get("opa_n", {}).get(k, 0))


## Aufgabe geschafft und Zone offen (was man mitbringen muss, zählt extra)
func bereit(pn: String) -> bool:
	var st := stufe(pn)
	if st < 1 or st >= ST.size() or main.unlocked_zone < int(ST[st].ab):
		return false
	for k in ST[st].auf:
		if stand(pn, k) < int(ST[st].auf[k]):
			return false
	return true


## Host: etwas für die nächste Stufe getan
func fort(peer: int, k: String, n := 1) -> void:
	var pn: String = main._pname(peer)
	var st := stufe(pn)
	if st < 1 or st >= ST.size() or main.unlocked_zone < int(ST[st].ab) or not (ST[st].auf as Dictionary).has(k):
		return
	var war := bereit(pn)
	var d: Dictionary = main.beute.daten(pn)
	var z: Dictionary = d.get("opa_n", {})
	z[k] = int(z.get(k, 0)) + n
	d["opa_n"] = z
	if bereit(pn) and not war:
		main._send_team(0, "")
		main._tell(peer, "Aufgabe geschafft! Bring Opa seine Axt ans Lagerfeuer.")
	elif int(z[k]) < int(ST[st].auf[k]):
		main._tell(peer, "Für Opas Axt: %d von %d." % [int(z[k]), int(ST[st].auf[k])])


## Host (beute.on_fell): ein Baum fiel. Dicke zählen für Opa, und die Axt gewöhnt sich an härteres Holz.
func gefaellt(peer: int, idx: int) -> void:
	var pn: String = main._pname(peer)
	if not main.beute.opa_hand(pn) or stufe(pn) == 0:
		return
	if main.t_size[idx] == 2:
		fort(peer, "dick")
	var a := axt(pn)
	var z: int = main.tree_zone(idx)
	if z <= int(a.z):
		return
	a["g"] = int(a.get("g", 0)) + 1
	if int(a.g) >= WACHS:
		a["g"] = 0
		var vorher: float = main.beute.tempo_dmg(a)
		a["z"] = z
		main._send_team(0, "")
		if main.beute.tempo_dmg(a) > vorher:  # hat sie schon mehr von einer gefundenen Axt gelernt, ändert die Zone nichts
			main._tell(peer, "Opas Axt hat sich an das Holz von Zone %d gewöhnt. Sie ist jetzt stärker." % z)


## Host (beute.on_special): Boss, Wächter, Ent, Mega
## Ein Riese fällt selten allein: es zählt für alle, die eben noch daneben mitgehackt haben
func riese(peer: int, _art: String) -> void:
	var o: Node3D = main._player(peer)
	for p in main.players_node.get_children():
		if not main.beute.opa_hand(main._pname(p.peer_id)) or stufe(main._pname(p.peer_id)) == 0:
			continue
		if p.peer_id == peer or o and Time.get_ticks_msec() - int(main.last_hit.get(p.peer_id, -99999)) < 15000 and p.global_position.distance_to(o.global_position) < 25.0:
			fort(p.peer_id, "riese")


## Host, jeder Schlag (main.req_chop): Donner-Axt
func schlag(peer: int, idx: int, dmg: float) -> void:
	if main.beute.trait_von(main._pname(peer), "blitz") <= 0.0:
		return
	donner[peer] = int(donner.get(peer, 0)) + 1
	if int(donner[peer]) < 8:
		return
	donner[peer] = 0
	var von: Vector3 = main.tree_pos(idx)
	var ziel := -1
	var bd := INF
	for j in main._trees_near(von, 11.0):
		var d: float = von.distance_squared_to(main.tree_pos(j))
		if j != idx and main.t_state[j] == 0 and main.t_zone[j] > 0 and not main._tz_locked(j) and d < bd:
			bd = d
			ziel = j
	if ziel >= 0:
		main._damage_tree(peer, ziel, dmg, von)
		main.blitz_fx.rpc(von + Vector3(0, 2.4, 0), main.tree_pos(ziel) + Vector3(0, 1.8, 0))


## Was Opas Axt auch aus dem Rucksack kann, sobald sie die Stufe dafür hatte (main.req_mine)
func hilft(pn: String, k: String) -> bool:
	return ST.slice(0, stufe(pn)).any(func(s): return (s.t as Dictionary).has(k))


func spuert(pn: String) -> bool:
	return main.beute.trait_von(pn, "weich") > 0.0


@rpc("any_peer", "call_local", "reliable")
func req_stufe() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	var pn: String = main._pname(s)
	if p == null or not bereit(pn) or p.global_position.distance_to(main.geschichten.opa_pos()) > NAEHE:
		return
	var neu: Dictionary = ST[stufe(pn)]
	for it in neu.gib:
		if main.hat(s, it) < int(neu.gib[it]):
			main._tell(s, "Dafür fehlt dir noch etwas.")
			return
	for it in neu.gib:
		main.nimm(s, it, int(neu.gib[it]))
	main._send_inv(s)
	machen(pn)
	main._send_team(0, "%s hält jetzt %s in der Hand!" % [pn, neu.n])
	szene.rpc(s, stufe(pn))


## Host: die Axt eine Stufe weiter, in die Hand
func machen(pn: String) -> void:
	var a := axt(pn)
	var neu: Dictionary = ST[stufe(pn)]
	a["m"] = int(a.m) + 1
	a["s"] = int(neu.s)
	a["t"] = (neu.t as Dictionary).duplicate()
	a["z"] = maxi(int(a.z), main.unlocked_zone)
	a["g"] = 0
	var d: Dictionary = main.beute.daten(pn)
	d["opa_n"] = {}
	d["eq"] = int(a.id)


## Alle: Opa steht auf, hält die Axt hoch, sie verwandelt sich. Nur der Beschenkte bekommt die Kamera.
@rpc("authority", "call_local", "reliable")
func szene(peer: int, st: int) -> void:
	main.open_overlay("") if peer == main._my_id() else null
	if headless:
		return
	var neu: Dictionary = ST[st - 1]
	var an: Node = main.anfang
	var ort: Vector3 = main.geschichten.opa_pos() + Vector3(-1.0, 0, 1.6)
	if peer != main._my_id() or not main.film.kann():
		if peer == main._my_id():
			main.show_banner(tr(neu.n).to_upper(), neu.kann)
		main.confetti_at(ort + Vector3(0, 2.5, 0))
		return
	var lp = main.local_player
	var zum: Vector3 = main._flat(lp.global_position) - ort
	zum = zum.normalized() if zum.length() > 0.5 else Vector3.BACK
	var ry := atan2(-zum.x, -zum.z)
	an._opa_da(ort, ry)
	(an.opa.kopf as Node3D).rotation = Vector3.ZERO
	an.opa.axt.mesh = main.aexte.mesh(main.beute.OPA_M + st - 2)
	var merk := {"n": 0}
	var hin := func(t: float) -> Array:
		var k := smoothstep(0.0, 8.0, t)
		return [ort + zum.rotated(Vector3.UP, lerpf(1.5, 0.85, k)) * lerpf(4.6, 3.1, k) + Vector3(0, lerpf(1.2, 1.7, k), 0), ort + Vector3(0, lerpf(1.3, 1.75, smoothstep(1.5, 3.5, t)), 0)]
	var tick := func(t: float) -> void:
		var hoch := smoothstep(1.2, 3.0, t) * (1.0 - smoothstep(6.6, 7.6, t))
		an._opa_arm(lerpf(0.5, 2.9, hoch) + (sin(t * 40.0) * 0.05 if t > 2.4 and t < 3.8 else 0.0), lerpf(-0.6, -2.9, hoch))
		if merk.n == 0 and t > 0.6:
			merk.n = 1
			main.film.sagen("Opa: " + tr("Gib mal her."))
		elif merk.n == 1 and t > 2.4:
			merk.n = 2
			main.play_sfx("saege_heult" if st == 4 else "hk_punkt", ort, 0.0, 0.7)
			main._shake_near(ort, 0.25, 20.0)
		elif merk.n == 2 and t > 3.8:  # jetzt: aus alt wird neu
			merk.n = 3
			an.opa.axt.mesh = main.aexte.mesh(main.beute.OPA_M + st - 1)
			var c: Color = [Color(0.5, 0.9, 0.3), Color(0.3, 0.85, 1.0), Color(1, 0.9, 0.4), Color(1, 0.5, 0.15)][st - 2]
			for i in 3:
				main.chips(ort + Vector3(0, 2.6 - i * 0.4, 0), c, 26)
			if st == 4:
				main.blitz_fx(ort + Vector3(0, 9, 0), ort + Vector3(0, 2.7, 0))
			main.play_sfx("fanfare", null)
			main._shake_near(ort, 0.6, 20.0)
		elif merk.n == 3 and t > 5.0:
			merk.n = 4
			main.film.sagen("Opa: " + tr(neu.wort))
	main.film.szene(8.6, hin, tr(neu.n).to_upper(), neu.kann, 4.2, tick, func() -> void:
		an.opa.axt.mesh = main.aexte.mesh(main.beute.OPA_M)
		an._opa_weg())


# ---------------------------------------------------------------- Fenster bei Opa (geschichten.fill_opa, Reiter "Opas Axt")

func fenster(body: Control) -> void:
	var g: Node = main.guistil
	var pn: String = main._pname(main._my_id())
	var st := stufe(pn)
	if st == 0:
		g.kachel(body, "opa", g.GOLD, "Opa hält seine Axt noch fest", "Fäll einen dicken Baum. Dann gibt er sie dir.", [], "card_off")
		return
	var reihe: GridContainer = g.raster(body, 5)
	for i in ST.size():
		var b := TextureRect.new()
		b.texture = main.icon_tex("sa_%d" % (main.beute.OPA_M + i))
		b.custom_minimum_size = Vector2(110, 110)
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.modulate = Color.WHITE if i < st else Color(0.1, 0.06, 0.03, 0.75)
		reihe.add_child(b)
	g.kachel(body, "sa_%d" % (main.beute.OPA_M + st - 1), g.GOLD, tr(ST[st - 1].n), ST[st - 1].kann, [], "card_max")
	if st >= ST.size():
		g.hinweis(body, "Besser geht es nicht. Opa ist stolz, aber das sagt er nicht.")
		return
	var neu: Dictionary = ST[st]
	if main.unlocked_zone < int(neu.ab):
		g.kachel(body, "opa", g.GOLD, "Komm in Zone %d wieder" % int(neu.ab), "\"Erst mal richtig arbeiten, Kleiner.\"", [], "card_off")
		return
	var alles := bereit(pn)
	for k in neu.auf:
		var n := mini(stand(pn, k), int(neu.auf[k]))
		var ka: PanelContainer = g.kachel(body, AUFGABE[k][1], g.GOLD, tr(AUFGABE[k][0]) % int(neu.auf[k]), ERKLAER[k], [], "card_max" if n >= int(neu.auf[k]) else "card")
		g.balken(g.spalte(ka), n, int(neu.auf[k]), "%d / %d" % [n, int(neu.auf[k])])
	g.kachel(body, "opa", g.GOLD, "Opa macht sie besser", tr("Bring ihm dafür mit:") + "\n" + g.kosten(neu.gib),
		[["Gib Opa die Axt", alles and g.reicht(neu.gib), func(): req_stufe.rpc_id(1)]], "card" if alles else "card_off", -1, true)


# ---------------------------------------------------------------- Übungsstamm

func bauen() -> void:
	node = Node3D.new()
	node.name = "Uebungsstamm"
	main.add_child(node)
	var bock := MeshInstance3D.new()
	bock.mesh = main.glb_mesh("res://models/opasaxt.glb", "UebungsBock")
	node.add_child(bock)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.3, 1.8, 0.9)
	cs.shape = bs
	cs.position.y = 0.9
	body.add_child(cs)
	node.add_child(body)
	var lbl: Label3D = main._label("Übungsstamm", Vector3(0, 2.75, 0), node, 30)
	lbl.add_to_group("wname")
	for i in 2:
		var x := 0.75 if i == 0 else -0.75  # vorne ist -Z: links vom Betrachter liegt +X
		var tu := {"s": [], "x": x, "weg": 0, "n": 0, "t": 0.0, "takt": HUB, "kraft": 1.0, "fertig": false}
		for k in SCHEIBEN:
			var s := MeshInstance3D.new()
			s.mesh = main.glb_mesh("res://models/opasaxt.glb", "UebungsScheibe")
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.position = Vector3(x, BODEN + HOCH * k, 0)
			node.add_child(s)
			tu.s.append(s)
		tu["a"] = MeshInstance3D.new()
		node.add_child(tu.a)
		tu["l"] = main._label("", Vector3(x, 2.35, 0), node, 44)
		tuerme.append(tu)
	fk.platz.call_deferred(node, PLATZ, [7.0, 8.5, 10.0, 12.0, 14.0], true, main.station_pos.get("schmiede", Vector3.INF))


func _stapeln() -> void:
	for tu in tuerme:
		tu.weg = 0
		tu.n = 0
		tu.t = 0.0
		tu.fertig = false
		tu.l.text = ""
		for k in SCHEIBEN:
			var s: MeshInstance3D = tu.s[k]
			s.visible = true
			s.position = Vector3(tu.x, BODEN + HOCH * k, 0)
			s.rotation = Vector3(0, k * 0.7, 0)
	_messer()


## Welche zwei Werkzeuge: links das jetzige, rechts das nächste
func _messer() -> void:
	var l: int = main.tool_level
	var stufen := [main.tool_tier(), mini(main.tool_ziel(l) / 5, main.TOOL_TIERS.size() - 1)]
	for i in 2:
		var tu: Dictionary = tuerme[i]
		tu.a.mesh = main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % main.tool_m(stufen[i]))
		tu.kraft = 1.0 if i == 0 else main.tool_dmg_naechst() / main.tool_dmg()
		tu.takt = HUB * float(main.TOOL_TIERS[stufen[i]].cd) / float(main.TOOL_TIERS[stufen[0]].cd)
		_axt_hin(tu, 0.0)


func _axt_hin(tu: Dictionary, hub: float) -> void:
	var links: bool = tu.x < 0.0
	var b := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)) if links else Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))
	var w := lerpf(0.0, 1.0, hub)
	tu.a.transform = Transform3D(Basis(Vector3(0, 0, 1), w if links else -w) * b, Vector3(1.55 * signf(tu.x), BODEN + HOCH * (SCHEIBEN - tu.weg) + 0.12, 0))


func _process(delta: float) -> void:
	if headless or main.local_player == null or not main.in_game:
		return
	if probe_t < 0.0:  # steht still: nur nachsehen, ob es ein neues Werkzeug gibt
		ruhe -= delta
		if ruhe <= 0.0:
			ruhe = 1.0
			if gestapelt != main.tool_level and main.local_player.global_position.distance_to(node.global_position) < 45.0:
				gestapelt = main.tool_level
				_stapeln()
		return
	if main.local_player.global_position.distance_to(node.global_position) > 40.0:
		probe_t = -1.0
		_stapeln()
		return
	probe_t += delta
	var fertig := true
	for tu in tuerme:
		if tu.fertig:
			continue
		fertig = false
		tu.t += delta / tu.takt
		if tu.t >= 1.0:
			tu.t -= 1.0
			_hieb(tu)
		_axt_hin(tu, sin(tu.t * PI) if tu.t < 0.8 else sin(0.8 * PI) * (1.0 - (tu.t - 0.8) * 5.0))
	if fertig and probe_t < 900.0:
		probe_t = 1000.0  # kurz stehen lassen, dann neu stapeln
	elif probe_t > 1007.0:
		probe_t = -1.0
		_stapeln()


func _hieb(tu: Dictionary) -> void:
	tu.n += 1
	var soll := mini(SCHEIBEN, int(floor(tu.n * tu.kraft + 0.001)))
	while tu.weg < soll:
		var s: MeshInstance3D = tu.s[SCHEIBEN - 1 - tu.weg]
		tu.weg += 1
		var tw := s.create_tween()
		var zu := s.position + Vector3(signf(tu.x) * -randf_range(0.1, 0.3), 0, -randf_range(0.6, 0.9))
		tw.tween_property(s, "position", zu + Vector3(0, 0.35, 0), 0.16)
		tw.parallel().tween_property(s, "rotation:x", -1.4, 0.3)
		tw.tween_property(s, "position:y", 0.1, 0.22).set_ease(Tween.EASE_IN)
		tw.tween_property(s, "visible", false, 0.0).set_delay(0.5)
	var p: Vector3 = node.to_global(Vector3(tu.x, BODEN + HOCH * (SCHEIBEN - tu.weg), 0))
	main.chips(p, Color(0.94, 0.77, 0.52), 6)
	main.play_sfx("hammer", p, -10.0, 0.8 if tu.x > 0.0 else 1.05)
	if tu.weg >= SCHEIBEN:
		tu.fertig = true
		tu.l.text = tr("Jetzt: %d Schläge" if tu.x > 0.0 else "Neu: %d Schläge") % tu.n
		main.play_sfx("kiste", p, -13.0, 1.0)


func target(_pos: Vector3) -> Array:
	return ["stamm"] if node and fk.schaut(node.global_position + Vector3(0, 1.1, 0), 3.8, 0.8) else []


func prompt(_t: Array) -> String:
	if main.tool_ziel(main.tool_level) / 5 >= main.TOOL_TIERS.size():
		return "Dein Werkzeug ist schon das beste"
	return "Links hackt dein Werkzeug, rechts das nächste" if probe_t >= 0.0 else "[E] Probieren: dein Werkzeug gegen das nächste"


func use(_t: Array) -> void:
	if probe_t >= 0.0 or main.tool_ziel(main.tool_level) / 5 >= main.TOOL_TIERS.size():
		return
	_stapeln()
	probe_t = 0.0


# ---------------------------------------------------------------- Prüfen

func innen_check() -> Array:
	return []


func selbsttest() -> Array:
	var f := []
	var pn: String = main._pname(1)
	var d: Dictionary = main.beute.daten(pn)
	var alt := d.duplicate(true)
	var zone: int = main.unlocked_zone
	d["a"] = (d.a as Array).filter(func(x): return int(x.m) < main.beute.OPA_M)
	main.beute.opas_axt(1)
	d["eq"] = int(d.a[-1].id)
	main.unlocked_zone = 25
	fort(1, "dick", 11)
	if stufe(pn) != 1 or bereit(pn):
		f.append("opaaxt: zu früh bereit")
	fort(1, "kammer", 5)  # gehört zu einer späteren Stufe
	fort(1, "dick")
	if not bereit(pn) or stand(pn, "kammer") != 0:
		f.append("opaaxt: Aufgabe zählt falsch")
	for i in 4:
		var w: float = main.beute.wert(axt(pn))
		if i == 2:
			riese(1, "boss")
			if stand(pn, "riese") != 1:
				f.append("opaaxt: Riese zählt %d mal" % stand(pn, "riese"))
		machen(pn)
		if stufe(pn) != i + 2 or main.beute.wert(axt(pn)) < w * 0.8 or main.aexte.mesh(int(axt(pn).m)) == null:
			f.append("opaaxt: Stufe %d" % (i + 2))
	if not spuert(pn) or bereit(pn):
		f.append("opaaxt: letzte Stufe")
	var tl: int = main.tool_level
	main.tool_level = 50  # mit Säge: gleicher Schaden je Sekunde, aber wuchtig
	var je_s: float = main.beute.dmg(1) / main.beute.cd_mult(1)
	if main.saege_hand(pn) or main.beute.langsam(1) < 2.0 or absf(je_s - main.beute.axt_dmg(axt(pn))) > je_s * 0.01:
		f.append("opaaxt: neben der Säge")
	main.tool_level = tl
	main.unlocked_zone = zone
	d.clear()
	d.merge(alt)
	return f


func posen() -> void:
	var sp: Array = main.shot_posen
	var warte := func(t: float) -> void: await get_tree().create_timer(t).timeout
	sp.append(["axt_stamm", func():
		main.tool_level = 3
		main._pose(node.to_global(Vector3(0.6, 0.2, -3.6)), node.global_position + Vector3(0, 1.0, 0), -0.05)
		use([])
		await warte.call(2.6)])
	sp.append(["axt_stamm2", func():
		while tuerme.any(func(x): return not x.fertig):
			await get_tree().process_frame])
	sp.append(["axt_opafenster", func():
		main.unlocked_zone = maxi(main.unlocked_zone, 10)
		main.beute.opas_axt(1)
		machen(main._pname(1))
		fort(1, "kammer", 2)
		main.geschichten.opa_tab = 4
		main.open_overlay("opa")
		await warte.call(1.0)])
	sp.append(["axt_sammlung", func():
		main.beute.geben(1, main.beute.wurf(5, 2), Vector3.ZERO, "x", true)
		main.open_overlay("beute")
		await warte.call(1.0)])
	for st in [2, 3, 4, 5]:
		sp.append(["axt_stufe%d" % st, func():
			main.open_overlay("")
			main.film.set_process(true)
			if main.film.an:
				main.film.beenden()
			if main.local_player.first_person:
				main.local_player.toggle_view()
			main._pose(main.geschichten.opa_pos() + Vector3(-3.0, 0.3, 4.5), main.geschichten.opa_pos(), 0.0)
			while stufe(main._pname(1)) < st:
				machen(main._pname(1))
			await warte.call(1.0)
			szene(main._my_id(), st)
			while main.film.an and main.film.t < 4.8:
				main.film._process(0.1)
			main.film.set_process(false)
			await get_tree().process_frame])
	sp.append(["axt_hand", func():
		main.film.set_process(true)
		main.film.beenden()
		main.tool_level = 45
		await warte.call(1.5)
		main._pose(main.FIRE_POS + Vector3(9.0, 0.3, 6.0), main.FIRE_POS + Vector3(20.0, 1.0, 9.0), -0.02)
		await warte.call(2.0)])
