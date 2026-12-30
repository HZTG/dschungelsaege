extends "res://neuort.gd"
## Update 170 Eier ausbrüten und Tierweide:
## - Neben einem Weg liegt ein Nest mit einem großen Ei. [E] nimmt es mit, es sitzt in einem Tragetuch vor dem Bauch.
## - Beim Herumtragen wird es warm (am Lagerfeuer und beim Reiten schneller), bekommt Risse und wackelt. Dann schlüpft etwas. Was, weiß keiner.
## - Das Tier wohnt danach auf der Tierweide im Camp. Es wächst, Strauß und Schildkröte kann man dann reiten (player.gd, [H] steigt auf und ab).
## Der Host zählt die Wärme und lost die Tiere aus. Jede Art gibt es einmal. Danach liegen keine Eier mehr im Wald.
## Daten: main.prog.eier {nest: [x, z, Zone], tr: {Name: [Wärme s, Stufe]}, da: {Art: Schlüpfzeit}, von: {Art: Name}}
## Update 181: Füttern, Hilfe und Babys stehen in tierfutter.gd. Schlüssel in figuren: Art, oder "kind0" und so weiter für die Babys

const TF := preload("res://tierfigur.gd")
const MGLB := "tierhof"
const TIER := {
	"strauss": ["Strauß Struppi", "Ein Strauß! Er heißt Struppi und will rennen.", 1.0, ["Flap, flap! Ich kann fliegen! Fast.", "Wer zuerst am Baum ist!", "Ich stecke nie den Kopf in den Sand. Fast nie."]],
	"troedel": ["Schildkröte Trödel", "Eine Schildkröte! Sie heißt Trödel und hat alle Zeit der Welt.", 1.0, ["Guten ... Morgen. Oder ... Abend?", "Ich bin schon ... fast ... da.", "Eile ist etwas für Affen."]],
	"pingu": ["Pinguin Frostel", "Ein Pinguin! Er heißt Frostel. Niemand weiß, wie er in den Dschungel kam.", 1.15, ["Ganz schön warm hier. Hat jemand Eis?", "Ich watschle nicht. Ich schreite.", "Der Schal ist Mode. Nicht wegen der Kälte."]],
	"schnabi": ["Schnabeltier Knut", "Ein Schnabeltier! Oder eine Ente mit Fell? Es heißt Knut.", 1.1, ["Bin ich eine Ente? Bin ich ein Biber? Ja.", "Mein Schnabel ist echt. Zieh nicht dran.", "Ich lege auch Eier. Aber nur, wenn keiner guckt."]],
	"kueken": ["Riesen-Küken Krümeline", "Ein Küken! Es heißt Krümeline und ist jetzt schon größer als ein Huhn.", 1.0, ["PIEP! Oh, das war laut.", "Ich bin noch klein!", "Hast du Krümel? Ich esse auch Säcke voll."]],
}
const REIT := ["strauss", "troedel"]
const BRUT_S := 420.0          # so lange trägt man das Ei
const WARM := 2.5              # am Feuer und auf einem Reittier geht es schneller
const RISSE := [0.4, 0.75]
const GROSS_S := 600.0         # vom Baby zum großen Tier
const RUHE_S := 900.0          # Pause bis zum nächsten Nest
const BABY := 0.42
const PLATZ_TIER := {"strauss": 1.05, "troedel": 1.15, "kueken": 0.7}   # halber Platz in m
const FELD := Vector2(4.1, 2.4)         # davor stehen die Näpfe (tierfutter.gd)

var acc := 0.0
var ruhe := 0.0
var nest: Node3D
var nest_ei: Node3D
var nest_t := 0.0
var figuren := {}              # Art -> {n, blase, ziel, warte, freude, ruf}
var getragen := {}             # Peer -> {n, ei, st}
var gast := {}                 # frisch geschlüpft, läuft gerade los


func _init() -> void:
	_init_ort(0)
	titel = "Tierweide"
	neu_text = "Hier wohnen alle Tiere, die ihr ausbrütet."
	icon = "st_kapi"
	PLATZ = AABB(Vector3(-5.2, 0.1, -4.5), Vector3(10.4, 2.6, 9.0))


func eier() -> Dictionary:
	return main.prog.get("eier", {})


func offen() -> bool:
	return alle or fk.orte_alle or not eier().get("da", {}).is_empty()


func alter(art: String) -> float:
	return jetzt() - float(eier().get("da", {}).get(art, jetzt()))


## Ausgewachsen? Dann darf man auf Strauß und Schildkröte reiten
func gross(art: String) -> bool:
	return eier().get("da", {}).has(art) and alter(art) >= GROSS_S


func uebrig() -> Array:
	return TIER.keys().filter(func(a): return not eier().get("da", {}).has(a))


# ---------------------------------------------------------------- Host

func _schreiben(d: Dictionary) -> void:
	main.prog["eier"] = d
	main.sync_prog.rpc(main.prog)


func _host_takt(dt: float) -> void:
	_reihum(dt)
	if not dran():
		return
	var d := eier().duplicate(true)
	var tr: Dictionary = d.get("tr", {})
	if d.get("nest", []).is_empty() and uebrig().size() > tr.size():
		ruhe -= dt
		if ruhe <= 0.0:
			ruhe = RUHE_S
			var o := nest_suchen()
			if o != Vector3.INF:
				d["nest"] = [o.x, o.z, main.zone_at(o)]
				_schreiben(d)
				return
	var neu := false
	for p in main.players_node.get_children():
		var nm: String = main._pname(p.peer_id)
		if not tr.has(nm):
			continue
		var warm: bool = p.riding or main._flat(p.global_position).distance_to(main._flat(main.FIRE_POS)) < 9.0
		main.prog.eier.tr[nm][0] = float(tr[nm][0]) + dt * (WARM if warm else 1.0)
		var u := float(main.prog.eier.tr[nm][0]) / BRUT_S
		if u >= 1.0:
			schluepfen(p.peer_id)
			return
		var st := int(u >= RISSE[0]) + int(u >= RISSE[1])
		if st > int(tr[nm][1]):
			main.prog.eier.tr[nm][1] = st
			neu = true
			main._tell(p.peer_id, ["", "Knack! Dein Ei hat einen Riss.", "Dein Ei wackelt und piept. Gleich ist es so weit!"][st])
	if neu:
		main.sync_prog.rpc(main.prog)


## Freier Fleck neben einem Weg in einer Zone, die schon offen ist
func nest_suchen() -> Vector3:
	var zl: Node = fk.zonenleute
	for i in 2000:  # in Zone 2 ist nur etwa jeder hundertste Fleck frei
		var z := randi_range(2, clampi(main.unlocked_zone, 2, 9))  # jedes Mal neu, manche Zone ist zu dicht
		var q: float = lerpf(main.ZR[z - 1], main.ZR[z], randf_range(0.2, 0.8))
		var a: float = main.trail_angle(randi() % main.TRAILS, main._eucl_c(main._at_q(0.0, q)))
		var p: Vector3 = main._flat(main._at_q(a, q)) + Vector3(-sin(a), 0, cos(a)) * randf_range(6.0, 13.0 if i < 500 else 26.0) * (1.0 if randf() < 0.5 else -1.0)
		if p.distance_to(main._flat(zl.ort(z).p)) > 18.0 and zl._frei(p, 1.6, z) and not main._tree_near(p, 1.0):
			return p
	return Vector3.INF


func schluepfen(peer: int) -> void:
	var d := eier().duplicate(true)
	var nm: String = main._pname(peer)
	var frei := uebrig()
	if not d.get("tr", {}).has(nm) or frei.is_empty():
		return
	var erst := frei.filter(func(a): return a in REIT)
	var art: String = erst.pick_random() if d.get("da", {}).is_empty() else frei.pick_random()  # das erste Tier kann man reiten
	d.tr.erase(nm)
	d.get_or_add("da", {})[art] = jetzt()
	d.get_or_add("von", {})[art] = nm
	_schreiben(d)
	schlupf_fx.rpc(peer, art)
	main._send_team(0, "%s hat ein Ei ausgebrütet! %s" % [nm, TIER[art][1]])


@rpc("any_peer", "call_local", "reliable")
func req_nehmen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var o := nest_ort()
	if p and o != Vector3.INF and main._flat(p.global_position).distance_to(o) < 6.0:
		nehmen(s)


func nehmen(s: int) -> bool:
	var d := eier().duplicate(true)
	var nm: String = main._pname(s)
	if d.get("tr", {}).has(nm):
		main._tell(s, "Du trägst schon ein Ei. Zwei passen nicht ins Tuch.")
		return false
	d["nest"] = []
	d.get_or_add("tr", {})[nm] = [0.0, 0]
	ruhe = RUHE_S
	_schreiben(d)
	main._tell(s, "Du hast ein Ei! Trag es herum, damit es warm bleibt. Am Lagerfeuer geht es schneller.")
	return true


@rpc("any_peer", "call_local", "reliable")
func req_streicheln(art: String) -> void:
	if multiplayer.is_server() and fk.tierfutter.alle_tiere().has(art) and da(main._sender(), 14.0):
		freude_fx.rpc(art, randi() % 3)


@rpc("authority", "call_local", "reliable")
func freude_fx(art: String, i: int) -> void:
	if headless or not figuren.has(art):
		return
	var f: Dictionary = figuren[art]
	f.freude = 1.6
	f.ruf = 4.5
	f.blase.text = fk.tierfutter.spruch(art, i % 3)
	art = f.n.art
	main.play_sfx({"kueken": "kueken", "pingu": "quiek", "schnabi": "ente", "troedel": "grunz", "strauss": "huhn"}.get(art, "kapi"), f.n.global_position, -3.0, {"pingu": 0.8, "troedel": 0.7, "strauss": 0.75}.get(art, 1.0))


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	super(delta)
	acc += delta
	if acc >= 1.0:
		if multiplayer.is_server():
			_host_takt(acc)
		acc = 0.0
	if headless or main.local_player == null:
		return
	_nest(delta)
	_tragen()
	_gast(delta)


func nest_ort() -> Vector3:
	var a: Array = eier().get("nest", [])
	return Vector3(a[0], 0, a[1]) if a.size() == 3 else Vector3.INF


func _nest(delta: float) -> void:
	var o := nest_ort()
	var lp: Vector3 = main._flat(main.local_player.global_position)
	if o == Vector3.INF or lp.distance_to(o) > 90.0:
		if nest:
			nest.queue_free()
			nest = null
		return
	if nest == null or nest.position != o:
		if nest:
			nest.queue_free()
		nest = Node3D.new()
		main.add_child(nest)
		nest.position = o
		fk.pflanzen_neu(o)
		fk.teil(nest, MGLB, "EiNest", Vector3.ZERO)
		nest_ei = fk.teil(nest, MGLB, "Ei0", Vector3(0, 0.08, 0))
	nest_t += delta
	var wackel := maxf(0.0, sin(nest_t * 0.9) - 0.8) * 5.0
	nest_ei.rotation.z = sin(nest_t * 22.0) * 0.12 * wackel
	if fposmod(nest_t, 7.0) < delta and lp.distance_to(o) < 32.0:
		main.play_sfx("kueken", o, -3.0, 1.0)


## Das Ei vor dem Bauch, bei allen Spielern zu sehen
func _tragen() -> void:
	var tr: Dictionary = eier().get("tr", {})
	for p in main.players_node.get_children():
		var hat: bool = tr.has(p.player_name)
		var g: Dictionary = getragen.get(p.peer_id, {})
		if not hat:
			if not g.is_empty():
				if is_instance_valid(g.n):
					g.n.queue_free()
				getragen.erase(p.peer_id)
			continue
		var st := int(tr[p.player_name][1])
		if g.is_empty() or not is_instance_valid(g.n):
			var n := Node3D.new()
			p.am_rumpf(n, Vector3(0, 0.86, -0.4))
			p.model.add_child(n)
			fk.teil(n, MGLB, "Tragetuch", Vector3.ZERO)
			g = {"n": n, "ei": fk.teil(n, MGLB, "Ei0", Vector3(0, -0.08, -0.02)), "st": 0}
			getragen[p.peer_id] = g
		if g.st != st:
			g.st = st
			g.ei.mesh = main.glb_mesh("res://models/%s.glb" % MGLB, "Ei%d" % st)
			melde(p.global_position + Vector3(0, 1.2, 0), Color(0.97, 0.93, 0.82), "knack", 1.4)
		var u: float = t() + p.peer_id % 10
		g.ei.rotation.z = sin(u * 24.0) * 0.1 * float(st) * maxf(0.0, sin(u * 1.1))


# ---------------------------------------------------------------- Schlüpfen

@rpc("authority", "call_local", "reliable")
func schlupf_fx(peer: int, art: String) -> void:
	var p = main._player(peer)
	if headless or p == null:
		return
	if peer == main._my_id():
		main.show_banner(str(TIER[art][0]).to_upper(), TIER[art][1])
	if main._flat(main.local_player.global_position).distance_to(main._flat(p.global_position)) > 80.0:
		return
	var vor := Basis(Vector3.UP, p.yaw)
	var o: Vector3 = p.global_position + vor * Vector3(0, 0, -1.9)
	main.play_sfx("knack", o, 3.0, 0.9)
	main.play_sfx("fanfare", null, -4.0)
	for s in [["SchaleO", Vector3(1.0, 0, -0.3), 1.3], ["SchaleU", Vector3(-0.9, 0, 0.2), 0.5]]:
		var sch: Node3D = fk.teil(main, MGLB, s[0], o + Vector3(0, 0.3, 0), p.yaw)
		var tw := sch.create_tween()
		tw.tween_property(sch, "position", o + vor * (s[1] * 0.5) + Vector3(0, s[2], 0), 0.3).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sch, "rotation:z", s[1].x * 2.2, 0.6)
		tw.tween_property(sch, "position", o + vor * s[1] + Vector3(0, 0.06, 0), 0.35).set_ease(Tween.EASE_IN)
		tw.tween_interval(9.0)
		tw.tween_property(sch, "scale", Vector3.ONE * 0.01, 0.4)
		tw.tween_callback(sch.queue_free)
	main.confetti_at(o + Vector3(0, 1.2, 0))
	if gast.has("n") and is_instance_valid(gast.n):
		gast.n.queue_free()
	var f: Node3D = TF.neu(main, art, main)
	f.position = o
	f.rotation.y = p.yaw + PI   # schaut seine neue Familie an
	f.scale = Vector3.ONE * 0.05
	f.create_tween().tween_property(f, "scale", Vector3.ONE * BABY, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	gast = {"n": f, "t": 0.0}
	main.laufregel.dazu(f, 1.2, {"huepft": true, "aus": func(): return gast.is_empty() or float(gast.t) < 6.0})


## Erst Freudensprünge, dann läuft das Kleine schon mal ins Camp vor
func _gast(delta: float) -> void:
	if gast.is_empty():
		return
	var n: Node3D = gast.n
	gast.t = float(gast.t) + delta
	if gast.t < 6.0:
		n.bewegen(delta, 0.0, "freude" if gast.t < 3.5 else "")
		return
	var w: Vector3 = main._flat(main.CENTER) - main._flat(n.position)
	var vor := n.position
	n.position = main.lplan.geh(gast, vor, vor + w, delta * 4.0, delta, true)
	if n.position != vor:
		w = n.position - vor
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-w.x, -w.z), minf(1.0, delta * 5.0))
	n.bewegen(delta, 4.0)
	if gast.t > 11.0 or main._flat(main.CENTER).distance_to(main._flat(n.position)) < 14.0:
		main.chips(n.position + Vector3(0, 0.4, 0), Color(0.8, 0.7, 0.5), 10)
		n.queue_free()
		gast = {}


# ---------------------------------------------------------------- Weide

func _ort() -> void:
	fk.teil(node, MGLB, "WeideZaun", Vector3.ZERO)
	fk.teil(node, MGLB, "WeideStall", Vector3(-2.4, 0, 2.6))
	fk.teil(node, MGLB, "WeideTrog", Vector3(2.8, 0, 3.2))
	schild("TIERWEIDE", Vector3(0, 2.04, -4.45), 70)
	fk.kollision(node, [[Vector3(10.2, 1.0, 0.2), Vector3(0, 0.5, 4.3)], [Vector3(0.2, 1.0, 8.4), Vector3(-5.0, 0.5, 0)], [Vector3(0.2, 1.0, 8.4), Vector3(5.0, 0.5, 0)],
		[Vector3(3.6, 1.0, 0.2), Vector3(-3.2, 0.5, -4.2)], [Vector3(3.6, 1.0, 0.2), Vector3(3.2, 0.5, -4.2)], [Vector3(1.8, 0.6, 0.6), Vector3(2.8, 0.3, 3.2)], [Vector3(3.2, 1.3, 0.1), Vector3(-2.4, 0.65, 3.52)]])


func _takt(_delta: float) -> void:
	if headless:
		return
	for art in fk.tierfutter.alle_tiere():
		if not figuren.has(art) or not is_instance_valid(figuren[art].n):
			var n: Node3D = fk.tierfutter.tier_neu(art, node)
			n.position = Vector3(randf_range(-3.0, 3.0), 0, randf_range(-FELD.y, 0.6))
			figuren[art] = {"n": n, "blase": fk.blase(n, 1.0), "ziel": n.position, "warte": randf_range(1.0, 5.0), "freude": 0.0, "ruf": 0.0, "was": ""}
			figuren[art].blase.top_level = true
			var gross_: bool = n.art in PLATZ_TIER
			main.laufregel.dazu(n, 1.7 if gross_ else 1.2, {"koerper": 0.5 if gross_ else 0.0, "huepft": not gross_})


## So viel Platz brauchen zwei Tiere (Mitte zu Mitte), kleine weniger
func _abstand(a: String, b: String) -> float:
	return PLATZ_TIER.get(figuren[a].n.art, 0.45) * figuren[a].n.scale.x + PLATZ_TIER.get(figuren[b].n.art, 0.45) * figuren[b].n.scale.x


## Wie groß ist es gerade?
func groesse(art: String) -> float:
	return lerpf(BABY, 1.0, clampf(alter(art) / GROSS_S, 0.0, 1.0)) * float(TIER[art][2]) if TIER.has(art) else fk.tierfutter.KIND_GR


func _nah(delta: float) -> void:
	var unterwegs := []
	for p in main.players_node.get_children():
		if p.riding:
			unterwegs.append(p.reittier)
	var i := 0
	for art in figuren:
		var f: Dictionary = figuren[art]
		var n: Node3D = f.n
		n.visible = not art in unterwegs and not fk.tierfutter.weg(art)
		f.ruf = maxf(0.0, float(f.ruf) - delta)
		f.blase.visible = f.ruf > 0.0 and n.visible
		if not n.visible:
			continue
		var gr: float = groesse(art)
		n.scale = Vector3.ONE * gr
		f.freude = maxf(0.0, float(f.freude) - delta)
		if f.blase.visible:
			f.blase.global_position = n.global_position + Vector3(0, {"strauss": 2.7, "kueken": 1.9, "troedel": 1.5}.get(n.art, 1.2) * gr + 0.4, 0)
		for a2 in figuren:   # wer zu nah steht, rückt zur Seite
			if a2 != art and (figuren[a2].n as Node3D).visible and fk.tierfutter.frisst(art) < 0.0:   # am Napf lässt sich keiner wegschieben
				var weg: Vector3 = n.position - figuren[a2].n.position
				weg.y = 0.0
				if weg.length() < _abstand(art, a2):
					var seite := weg.normalized() if weg.length() > 0.05 else Vector3(cos(art.hash() % 7), 0, sin(art.hash() % 7))
					n.position += seite * delta * 1.2
					n.position.x = clampf(n.position.x, -FELD.x, FELD.x)
					n.position.z = clampf(n.position.z, -FELD.y, 0.6)
		if f.freude > 0.0:
			n.bewegen(delta, 0.0, "freude")
			continue
		var tempo: float = {"strauss": 2.6, "troedel": 0.35}.get(n.art, 0.9)
		var auftrag: Array = fk.tierfutter.auftrag(art)  # Update 181: zum Napf, scharren oder faulenzen
		if not auftrag.is_empty():
			var hin: Vector3 = auftrag[0] - n.position if auftrag[0] != Vector3.INF else Vector3.ZERO
			if hin.length() > 0.08:
				var eilig := maxf(tempo, 1.6)
				n.position += hin.normalized() * minf(hin.length(), delta * eilig)
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-hin.x, -hin.z), minf(1.0, delta * 6.0))
				n.bewegen(delta, eilig)
			else:
				if auftrag[0] != Vector3.INF:
					n.rotation.y = lerp_angle(n.rotation.y, auftrag[2], minf(1.0, delta * 6.0))
				n.bewegen(delta, 0.0, auftrag[1])
			f.ziel = n.position
			continue
		var v: Vector3 = f.ziel - n.position
		if v.length() > 0.1:
			var andere := false
			for a2 in figuren:   # nicht durcheinander durchlaufen
				andere = andere or (a2 != art and (figuren[a2].n as Node3D).visible and (n.position + v.normalized() * 0.3).distance_to(figuren[a2].n.position) < minf(_abstand(art, a2), n.position.distance_to(figuren[a2].n.position)))
			if not andere:
				n.position += v.normalized() * minf(v.length(), delta * tempo)
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 4.0))
				n.bewegen(delta, tempo)
				continue
			f.ziel = n.position
		n.bewegen(delta, 0.0, "schlaf" if main.is_night() else str(f.was))
		f.warte = float(f.warte) - delta
		if f.warte <= 0.0 and not main.is_night():
			f.warte = randf_range(3.0, 9.0)
			f.was = "futter" if randf() < 0.35 else ""
			f.ziel = Vector3(randf_range(-FELD.x, FELD.x), 0, randf_range(-FELD.y, 0.6))
		i += 1


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if headless:
		return []
	if nest and fk.schaut(nest.position + Vector3(0, 0.35, 0), 3.6, 0.88):
		return ["ei"]
	if node == null or not fk.nah(node, 12.0):
		return []
	for art in figuren:
		var n: Node3D = figuren[art].n
		if n.visible and fk.schaut(n.global_position + Vector3(0, 0.6 * n.scale.y, 0), 4.0, 0.9):
			return ["tier", art]
	return []


func prompt(z: Array) -> String:
	if z[0] == "ei":
		return "[E] Das Ei vorsichtig mitnehmen" if not eier().get("tr", {}).has(fk.ich()) else "Du trägst schon ein Ei."
	var art := str(z[1])
	if not TIER.has(art):
		return "[E] Das Baby streicheln"
	var nm := tr(str(TIER[art][0]))
	if art in REIT:
		return "[E] Auf %s reiten" % nm if gross(art) else "[E] %s streicheln, zum Reiten noch zu klein (%d Min.)" % [nm, ceili((GROSS_S - alter(art)) / 60.0)]
	return "[E] %s streicheln" % nm


func use(z: Array) -> void:
	if z[0] == "ei":
		req_nehmen.rpc_id(1)
	elif str(z[1]) in REIT and gross(str(z[1])):
		main.local_player.aufsitzen(str(z[1]))
	else:
		req_streicheln.rpc_id(1, str(z[1]))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("eier")
	main.prog["eier"] = {"nest": [500.0, 0.0, 3]}
	if not nehmen(1) or nehmen(1) or nest_ort() != Vector3.INF:
		f.append("tierhof Ei nehmen")
	for i in TIER.size():
		main.prog.eier.get_or_add("tr", {})[main._pname(1)] = [0.0, 0]
		if gross("strauss"):
			f.append("tierhof Baby schon groß")
		schluepfen(1)
		if i == 0 and not eier().da.keys()[0] in REIT:
			f.append("tierhof erstes Tier ist kein Reittier")
	if not uebrig().is_empty() or eier().da.size() != TIER.size() or not eier().tr.is_empty():
		f.append("tierhof Arten %s" % str(eier()))
	main.prog.eier.da["strauss"] = jetzt() - GROSS_S - 1.0
	var lp = main.local_player
	if lp:
		var war := [lp.riding, lp.reittier]
		lp.riding = false
		if not "strauss" in lp.meine_reittiere() or "troedel" in lp.meine_reittiere():
			f.append("tierhof Reittiere %s" % str(lp.meine_reittiere()))
		lp.aufsitzen("strauss")
		if not lp.riding or lp.reit_tempo() < 1.7 or absf(lp.ritt_y() - 1.0) > 0.01:
			f.append("tierhof Strauß reiten")
		lp.reittier = "troedel"
		if lp.reit_tempo() > 0.6:
			f.append("tierhof Schildkröte zu schnell")
		lp.toggle_ride()
		lp.riding = war[0]
		lp.reittier = war[1]
	if nest_suchen() == Vector3.INF:
		f.append("tierhof kein Platz fürs Nest")
	if alt == null:
		main.prog.erase("eier")
	else:
		main.prog["eier"] = alt
	return f


func posen() -> void:
	var ma = main
	var alle_da := func(seit: float):
		var d := {}
		for a in TIER:
			d[a] = jetzt() - seit
		ma.prog["eier"] = {"da": d, "von": {}}
	foto("t170_weide", Vector3(0.8, 0.5, -7.2), Vector3(-0.2, 0.7, 0), alle_da.bind(9999.0), -0.12)
	foto("t170_weide_babys", Vector3(0.3, 0.3, -3.6), Vector3(0, 0.3, 0), alle_da.bind(0.0), -0.25)
	ma.shot_posen.append(["t170_nest", func():
		var o := nest_suchen()
		ma.prog["eier"] = {"nest": [o.x, o.z, 2]}
		ma._pose(o + Vector3(1.4, 0.0, -2.0), o + Vector3(0, 0.3, 0), -0.55)
		await get_tree().create_timer(2.0).timeout])
	for art in ["kapi", "strauss", "troedel"]:
		ma.shot_posen.append(["t170_reiten_" + art, func():
			alle_da.call(9999.0)
			ma.prog["kapi"] = 1
			var lp = ma.local_player
			if lp.first_person:
				lp.toggle_view()
			lp.riding = false
			ma._pose(Vector3(1.5, 0.2, 288), Vector3(-4, 1, 283), -0.2)
			lp.aufsitzen(art)
			await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["t170_schlupf", func():
		var lp = ma.local_player
		lp.riding = false
		ma._pose(Vector3(1.5, 0.2, 288), Vector3(1.5, 1, 270), -0.35)
		schlupf_fx(1, "pingu")
		await get_tree().create_timer(1.0).timeout])
