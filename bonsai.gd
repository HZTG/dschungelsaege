extends Node
## Update 132 Bonsai: jeder Spieler hat einen eigenen kleinen Baum auf der Bonsai-Bank (vier Plätze, siehe natur.gd).
## [E] am eigenen Baum: Fenster zum Formen (Stamm biegen, Äste schneiden, drehen, Sorte, Schale). Jede Änderung sieht man sofort.
## Gießen geht einmal am (echten) Tag, davon wächst er. Er verwelkt nie. Freunde dürfen mitgießen. Nur Zierde, kein Bonus.
## Daten: main.prog.bonsai {name: {art, bieg:[3], ast:[5], dreh, schale, tage, giess:"JJJJ-MM-TT"}}

var main: Node
var fk: Node
var natur: Node
var headless := DisplayServer.get_name() == "headless"

const PLAETZE := [Vector3(-1.8, 0.82, -0.05), Vector3(-0.6, 0.82, -0.05), Vector3(0.6, 0.82, -0.05), Vector3(1.8, 0.82, -0.05)]
const VOLL_TAGE := 12.0      # so oft gießen, dann ist er ausgewachsen
const HALB := 0.56           # halbe Breite, die ein Baum höchstens bekommt (Nachbarn stehen 1.2 auseinander)
## [Name, Laub-Farbe, Laub-Modell, Blatt aus Zone nötig (0 = frei)]
const ARTEN := [["Kiefer", Color(0.2, 0.46, 0.26), "BonsaiNadel", 0], ["Ahorn", Color(0.88, 0.36, 0.14), "BonsaiLaub", 0], ["Kirsche", Color(1.0, 0.66, 0.78), "BonsaiLaub", 0],
	["Mondbaum", Color(0.42, 0.52, 0.95), "BonsaiLaub", 19], ["Goldbaum", Color(1.0, 0.8, 0.22), "BonsaiLaub", 22], ["Kristallbaum", Color(0.55, 0.95, 0.85), "BonsaiNadel", 24]]
## [Name, Modell, Farbe]
const SCHALEN := [["Ton", "BonsaiSchale0", Color(0.62, 0.32, 0.22)], ["Blau", "BonsaiSchale1", Color(0.22, 0.38, 0.62)], ["Hell", "BonsaiSchale2", Color(0.88, 0.84, 0.74)],
	["Moosgrün", "BonsaiSchale0", Color(0.32, 0.46, 0.3)], ["Schwarz", "BonsaiSchale1", Color(0.16, 0.15, 0.17)], ["Morgenrot", "BonsaiSchale2", Color(1.0, 0.45, 0.36)]]
const SCHALE_MORGEN := 5
const MORGEN_HOLZ := 3
const STELLEN := ["unten", "Mitte", "oben"]

var orte: Array = []         # je Platz {n, krone, sig, name}
var kanne: Node3D
var schere: Node3D
var tick := 0.0
var fenster_sig := ""


func neu_baum() -> Dictionary:
	return {"art": 0, "bieg": [0, 0, 0], "ast": [1, 1, 1, 1, 1], "dreh": 0, "schale": 0, "tage": 0, "giess": ""}


func alle() -> Dictionary:
	return main.prog.get("bonsai", {})


func ich() -> String:
	return str(main.local_player.player_name) if main.local_player else ""


## 0.12 (Setzling) bis 1 (ausgewachsen)
func wuchs(d: Dictionary) -> float:
	return clampf(0.12 + float(d.get("tage", 0)) / VOLL_TAGE, 0.12, 1.0)


func frei_art(who: String, a: int) -> bool:
	return a >= 0 and a < ARTEN.size() and (int(ARTEN[a][3]) == 0 or natur.blaetter.hat_zone(who, int(ARTEN[a][3])))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_pflanzen() -> void:
	if not multiplayer.is_server():
		return
	var who: String = main._pname(main._sender())
	var b: Dictionary = alle()
	if b.has(who):
		return
	b[who] = neu_baum()
	main.prog["bonsai"] = b
	main.sync_prog.rpc(main.prog)
	fx.rpc(who, "pflanzen")


@rpc("any_peer", "call_local", "reliable")
func req_giessen(who: String) -> void:
	if not multiplayer.is_server() or not alle().has(who):
		return
	var s: int = main._sender()
	var d: Dictionary = alle()[who]
	if str(d.giess) == fk.heute():
		main._tell(s, "Die Erde ist noch feucht. Morgen darf wieder gegossen werden.")
		return
	d.giess = fk.heute()
	d.tage = int(d.tage) + 1
	main.sync_prog.rpc(main.prog)
	fx.rpc(who, "giessen")
	main._tell(s, "Der Bonsai freut sich und wächst ein Stück (Tag %d)." % int(d.tage))


## Formen: was = bieg / ast / dreh / art / schale, i = Stelle, w = Richtung oder Nummer. Nur am eigenen Baum.
@rpc("any_peer", "call_local", "reliable")
func req_form(was: String, i: int, w: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	if not alle().has(who):
		return
	var d: Dictionary = alle()[who]
	match was:
		"bieg":
			if i < 0 or i > 2:
				return
			d.bieg[i] = clampi(int(d.bieg[i]) + signi(w), -3, 3)
		"ast":
			if i < 0 or i > 4:
				return
			d.ast[i] = clampi(int(d.ast[i]) + signi(w), 0, 3)
		"dreh":
			d.dreh = posmod(int(d.dreh) + signi(w), 12)
		"art":
			if not frei_art(who, w):
				return
			d.art = w
		"schale":
			if w < 0 or w >= SCHALEN.size() or w == int(d.schale):
				return
			if w == SCHALE_MORGEN and not bool(d.get("morgen", false)):
				if main.hat(s, "morgenholz") < MORGEN_HOLZ:
					main._tell(s, "Dafür brauchst du %d Morgenrot-Holz. Das gibt es nur von glühenden Bäumen bei Sonnenaufgang." % MORGEN_HOLZ)
					return
				main.nimm(s, "morgenholz", MORGEN_HOLZ)
				main._send_inv(s)
				d["morgen"] = true
			d.schale = w
		_:
			return
	main.sync_prog.rpc(main.prog)
	fx.rpc(who, "schneiden" if was == "ast" and w < 0 else was)


@rpc("authority", "call_local", "reliable")
func fx(who: String, was: String) -> void:
	if headless or natur.node == null or not fk.nah(natur.node, 40.0):
		return
	_zeigen()
	for o in orte:
		if o.name != who:
			continue
		var p: Vector3 = o.n.global_position + Vector3(0, 0.6, 0)
		match was:
			"giessen":
				_werkzeug(kanne, o.n.position + Vector3(-0.42, 1.0, -0.1), -0.9)
				main.chips(p, Color(0.4, 0.65, 1.0), 14)
				main.play_sfx("platsch", p, -8.0, 1.5)
			"schneiden":
				_werkzeug(schere, o.n.position + Vector3(0.3, 0.7, -0.25), 0.5)
				main.chips(p, ARTEN[int(alle()[who].art)][1], 10)
				main.play_sfx("klack", p, -6.0, 1.7)
			_:
				main.play_sfx("creak" if was == "bieg" else "pop", p, -9.0, 1.7)
		var k: Node3D = o.n
		k.scale = Vector3(1.05, 0.94, 1.05)
		k.create_tween().tween_property(k, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Kanne oder Schere fliegt kurz zum Baum und wieder an ihren Platz
func _werkzeug(w: Node3D, hin: Vector3, kipp: float) -> void:
	if w.has_meta("tw") and (w.get_meta("tw") as Tween).is_valid():
		return
	var p0 := w.position
	var r0 := w.rotation
	var tw := w.create_tween()
	w.set_meta("tw", tw)
	tw.tween_property(w, "position", hin, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(w, "rotation:z", kipp, 0.2)
	tw.tween_interval(0.5)
	tw.tween_property(w, "rotation:z", r0.z, 0.15)
	tw.tween_property(w, "position", p0, 0.3).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	var node: Node3D = natur.node
	for p in PLAETZE:
		var n := Node3D.new()
		n.position = p
		node.add_child(n)
		var l: Label3D = fk.schild(node, "", Vector3(p.x, 0.77, -0.565), 17, Color(0.98, 0.92, 0.75))
		orte.append({"n": n, "krone": null, "sig": "", "name": "", "schild": l})
	kanne = fk.teil(node, "natur", "BonsaiKanne", Vector3(-2.42, 0.82, 0.25), 0.4)
	schere = fk.teil(node, "natur", "BonsaiSchere", Vector3(2.45, 0.84, -0.1), 0.7)


## Wer steht wo: eigener Baum zuerst, dann wer gerade spielt, dann der Rest
func _namen() -> Array:
	var da := []
	for p in main.players_node.get_children():
		da.append(str(p.player_name))
	var out := []
	for k in [ich()] + da + alle().keys():
		if alle().has(k) and not k in out:
			out.append(k)
	if not alle().has(ich()):
		out.insert(0, "")  # freie Schale für mich
	return out


func _zeigen() -> void:
	var namen := _namen()
	for i in orte.size():
		var o: Dictionary = orte[i]
		var who: String = namen[i] if i < namen.size() else "-"
		var d: Dictionary = alle().get(who, {})
		var s := who + str(d)
		if s == o.sig:
			continue
		o.sig = s
		o.name = who
		for c in o.n.get_children():
			c.queue_free()
		o.krone = null
		(o.schild as Label3D).text = who if not d.is_empty() else ("Für dich" if who == "" else "")
		if d.is_empty():
			if who == "":
				natur.teil(o.n, "BonsaiSchale0", Vector3.ZERO, "Ton", SCHALEN[0][2])
		else:
			o.krone = baum(o.n, d)


## Baut den Baum aus Stücken: Schale, drei gebogene Stamm-Stücke, fünf Äste mit Laub, Krone. Gibt den Teil über der Erde zurück.
func baum(n: Node3D, d: Dictionary) -> Node3D:
	var sch: Array = SCHALEN[clampi(int(d.schale), 0, SCHALEN.size() - 1)]
	natur.teil(n, sch[1], Vector3.ZERO, "Ton", sch[2])
	var k := Node3D.new()
	k.position.y = 0.41 if sch[1] == "BonsaiSchale2" else 0.29
	k.rotation.y = float(d.dreh) * TAU / 12.0
	n.add_child(k)
	var t := wuchs(d)
	var art: Array = ARTEN[clampi(int(d.art), 0, ARTEN.size() - 1)]
	var hoch := lerpf(0.3, 1.15, t)
	var dick := lerpf(0.025, 0.075, t)
	var p := Vector3.ZERO
	var w := 0.0
	var laub := []      # [Ort, Größe]
	var holz := []      # [von, nach, Dicke]
	var stellen := []   # Punkte am Stamm für die Äste
	for s in 3:
		w += float(d.bieg[s]) * 0.27
		var q := p + Vector3(-sin(w), cos(w), 0) * hoch / 3.0
		holz.append([p, q, dick * (1.0 - 0.22 * s)])
		stellen.append_array([p.lerp(q, 0.45), q])
		p = q
	for a in 5:
		var g := int(d.ast[a])
		var von: Vector3 = stellen[a]
		var ri := Vector3(cos(a * 2.6), 0.35, sin(a * 2.6) * 0.75).normalized()  # rundherum, nicht alle in einer Ebene
		var lang := lerpf(0.09, 0.3, t) * (1.0 - a * 0.1) * (0.35 if g == 0 else 0.75 + 0.18 * g)
		holz.append([von, von + ri * lang, dick * 0.45])
		if g > 0:
			laub.append([von + ri * lang, lerpf(0.13, 0.36, t) * (0.6 + 0.24 * g) * (1.0 - a * 0.07)])
	laub.append([p + Vector3(0, 0.02, 0), lerpf(0.15, 0.42, t)])
	var weit := 0.01
	for l in laub:
		weit = maxf(weit, Vector2(l[0].x, l[0].z).length() + float(l[1]) * 0.55)
	k.scale = Vector3.ONE * minf(1.0, HALB / weit)  # Nachbar-Bäume nie berühren
	for h in holz:
		var v: Vector3 = h[1] - h[0]
		var mi: MeshInstance3D = natur.teil(k, "BonsaiStamm", h[0])
		mi.basis = Basis(Quaternion(Vector3.UP, v.normalized())) * Basis.from_scale(Vector3(h[2], v.length(), h[2]))
	for l in laub:
		var mi2: MeshInstance3D = natur.teil(k, art[2], l[0], "LaubTint", art[1])
		mi2.scale = Vector3.ONE * float(l[1])
		mi2.rotation.y = float(l[1]) * 9.0
	return k


func _process(delta: float) -> void:
	if natur == null or natur.node == null or headless or not main.in_game or not fk.nah(natur.node, 30.0):
		return
	tick -= delta
	if tick <= 0.0:
		tick = 0.5
		_zeigen()
		var s := str(alle().get(ich(), {})) + str(main.hat(1, "morgenholz") if multiplayer.is_server() else 0)
		if main.overlay_kind == "bonsai" and s != fenster_sig:
			main.overlay_auffrischen()
		fenster_sig = s
	var z := Time.get_ticks_msec() * 0.001
	for i in orte.size():  # ganz leichtes Wiegen
		if orte[i].krone:
			(orte[i].krone as Node3D).rotation.z = sin(z * 1.1 + i * 1.7) * 0.012


# ---------------------------------------------------------------- Ziel und Fenster

func ziel() -> int:
	for i in orte.size():
		if orte[i].name != "-" and fk.schaut(orte[i].n.global_position + Vector3(0, 0.35, 0), 3.2, 0.93):
			return i
	return -1


func prompt(i: int) -> String:
	var who: String = orte[i].name
	if who == "":
		return "[E] Eigenen Bonsai pflanzen"
	if who == ich():
		return "[E] Bonsai formen und gießen"
	return "[E] %ss Bonsai gießen" % who


func use(i: int) -> void:
	var who: String = orte[i].name
	if who == "":
		req_pflanzen.rpc_id(1)
	elif who == ich():
		natur.blick(orte[i].n.global_position)
		main.open_overlay("bonsai")
	else:
		req_giessen.rpc_id(1, who)


func karte(i: int) -> void:
	var who: String = orte[i].name
	var s := "[b]Eine leere Schale für dich[/b]\nPflanz einen kleinen Baum. Er wächst über viele Tage."
	if who != "":
		var d: Dictionary = alle()[who]
		s = "[b]%ss Bonsai[/b]  ·  %s\nGewachsen: %d %%  ·  %s" % [who, ARTEN[int(d.art)][0], int(wuchs(d) * 100.0), "heute schon gegossen" if str(d.giess) == fk.heute() else "hat heute Durst"]
	fk.karte(orte[i].n.global_position + Vector3(0, 1.75, 0), "pc_beet", s)


func fenster(o: Control) -> void:
	var gs: Node = main.guistil
	main.overlay_title.text = "MEIN BONSAI"
	var d: Dictionary = alle().get(ich(), {})
	if d.is_empty():
		return
	var durst: bool = str(d.giess) != fk.heute()
	var kk: PanelContainer = gs.kachel(o, "pc_beet", Color(0.6, 0.85, 0.5), ARTEN[int(d.art)][0], "%d Mal gegossen. Vergessen macht nichts, er wartet." % int(d.tage), [["Gießen" if durst else "Heute schon", durst, func(): req_giessen.rpc_id(1, ich())]], "card_max" if durst else "card", -1, true)
	gs.balken(gs.spalte(kk), wuchs(d), 1.0, "%d %% gewachsen" % int(wuchs(d) * 100.0))
	var zwei: GridContainer = gs.raster(o)
	var c: VBoxContainer = gs.blatt(zwei)
	gs._label(c, "Stamm biegen", 21, main.guistil.INK, true)
	for i in 3:
		var r: HBoxContainer = _zeile(c, STELLEN[i].capitalize())
		_klein(r, "◀", int(d.bieg[i]) < 3, func(): req_form.rpc_id(1, "bieg", i, 1))
		_klein(r, "▶", int(d.bieg[i]) > -3, func(): req_form.rpc_id(1, "bieg", i, -1))
	var rd: HBoxContainer = _zeile(c, "Schale drehen")
	_klein(rd, "◀", true, func(): req_form.rpc_id(1, "dreh", 0, 1))
	_klein(rd, "▶", true, func(): req_form.rpc_id(1, "dreh", 0, -1))
	c = gs.blatt(zwei)
	gs._label(c, "Äste: weniger oder mehr", 21, main.guistil.INK, true)
	for i in 5:
		var r2: HBoxContainer = _zeile(c, "Ast %d: %s" % [i + 1, ["kahl", "klein", "voll", "üppig"][int(d.ast[i])]])
		_klein(r2, "-", int(d.ast[i]) > 0, func(): req_form.rpc_id(1, "ast", i, -1))
		_klein(r2, "+", int(d.ast[i]) < 3, func(): req_form.rpc_id(1, "ast", i, 1))
	gs.leiste(o, "Sorte")
	var g: GridContainer = gs.raster(o, 3)
	for a in ARTEN.size():
		var ok := frei_art(ich(), a)
		main._btn(g, ("✓ " + tr(ARTEN[a][0]) if a == int(d.art) else ARTEN[a][0]) if ok else "%s: Blatt aus Zone %d" % [ARTEN[a][0], int(ARTEN[a][3])], ok and a != int(d.art), func(): req_form.rpc_id(1, "art", 0, a))
	gs.leiste(o, "Schale")
	g = gs.raster(o, 3)
	for a in SCHALEN.size():
		var t: String = SCHALEN[a][0]
		if a == SCHALE_MORGEN and not bool(d.get("morgen", false)):
			t += ": %d Morgenrot-Holz" % MORGEN_HOLZ
		main._btn(g, "✓ " + tr(t) if a == int(d.schale) else t, a != int(d.schale), func(): req_form.rpc_id(1, "schale", 0, a))
	for b in o.find_children("*", "Button", true, false):
		if b.get_parent() is GridContainer:
			b.theme_type_variation = "SmallButton"
			b.custom_minimum_size.y = 46
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _klein(r: Node, t: String, an: bool, cb: Callable) -> void:
	main._btn(r, t, an, cb).custom_minimum_size = Vector2(58, 44)


func _karte_in(o: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	main._card(o).add_child(v)
	return v


func _zeile(c: Control, t: String) -> HBoxContainer:
	var r: HBoxContainer = main._row(c)
	var l: Label = main._lbl(r, 19, main.INK)
	l.text = t
	l.custom_minimum_size.x = 190
	return r


func _raster(c: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	c.add_child(g)
	return g


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("bonsai", null)
	var alt_b = main.prog.get("blatt", null)
	var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog["bonsai"] = {}
	main.prog["blatt"] = {}
	main.inv[1] = {}
	req_pflanzen()
	var who: String = main._pname(1)
	var d: Dictionary = alle().get(who, {})
	if d.is_empty():
		f.append("bonsai pflanzen")
	else:
		req_giessen(who)
		req_giessen(who)  # zweites Mal am selben Tag zählt nicht
		if int(d.tage) != 1:
			f.append("bonsai giessen %d" % int(d.tage))
		for k in 9:
			req_form("bieg", 0, 1)
			req_form("ast", 2, -1)
		req_form("art", 0, 3)       # Mondbaum ohne Blatt: gesperrt
		req_form("schale", 0, SCHALE_MORGEN)  # ohne Holz: nein
		if int(d.bieg[0]) != 3 or int(d.ast[2]) != 0 or int(d.art) != 0 or int(d.schale) != 0:
			f.append("bonsai form %s" % str(d))
		main.inv[1] = {"morgenholz": MORGEN_HOLZ}
		req_form("schale", 0, SCHALE_MORGEN)
		if int(d.schale) != SCHALE_MORGEN or main.hat(1, "morgenholz") != 0:
			f.append("bonsai morgen-schale")
		d.tage = 99
		d.bieg = [3, 3, 3]
		var n := Node3D.new()  # schiefster, größter Baum bleibt auf seinem Platz
		main.add_child(n)
		var k := baum(n, d)
		var inv_x := n.global_transform.affine_inverse()
		for mi in k.get_children():
			var b: AABB = inv_x * (mi as MeshInstance3D).global_transform * mi.get_aabb()
			if maxf(absf(b.position.x), absf(b.end.x)) > 0.72 or b.end.y > 2.0:
				f.append("bonsai zu groß %s" % str(b))
				break
		n.queue_free()
	main.inv[1] = inv_alt
	for e in [["bonsai", alt], ["blatt", alt_b]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


func posen() -> void:
	var ma = main
	var n: Node3D = natur.node
	ma.shot_posen.append(["natur_ecke", func():
		ma.prog["bonsai"] = {ich(): {"art": 2, "bieg": [2, -3, 1], "ast": [2, 3, 1, 2, 1], "dreh": 0, "schale": 1, "tage": 12, "giess": ""},
			"Mia": {"art": 0, "bieg": [-2, -1, 3], "ast": [3, 2, 0, 2, 1], "dreh": 2, "schale": 0, "tage": 7, "giess": ""},
			"Ben": {"art": 1, "bieg": [1, 1, -3], "ast": [2, 0, 3, 1, 2], "dreh": 5, "schale": 5, "tage": 11, "giess": ""},
			"Zoe": {"art": 5, "bieg": [0, 0, 0], "ast": [1, 1, 1, 1, 1], "dreh": 0, "schale": 2, "tage": 2, "giess": ""}}
		ma._pose(n.global_transform * Vector3(0.6, 0.3, -5.6), n.global_transform * Vector3(0, 1.2, 0), -0.08)])
	ma.shot_posen.append(["bonsai_nah", func(): ma._pose(n.global_transform * Vector3(-1.2, 0.2, -2.3), n.global_transform * Vector3(-1.2, 1.2, 0), -0.18)])
	ma.shot_posen.append(["bonsai_fenster", func():
		ma.overlay_layer.visible = true
		ma._pose(n.global_transform * Vector3(-0.9, 0.2, -2.6), n.global_transform * Vector3(-1.8, 1.2, 0), -0.12)
		ma.open_overlay("bonsai")
		await get_tree().create_timer(1.0).timeout])
