extends "res://spassort.gd"
## Update 169 Riesen-Tauziehen: ihr gegen die Affen, quer über den Angelteich.
## - [E] am blauen Pfosten: ans Tau. Freie Plätze füllen Leute aus dem Camp, es ziehen immer vier gegen vier.
## - Knopf halten = ziehen, das kostet Puste. Loslassen = Luft holen. Ziehen die Affen mit aller Kraft, spart man besser Puste;
##   wenn sie schnaufen, zieht man doppelt so gut ("Jetzt!"). Ziehen zwei Freunde zusammen, hilft das extra.
## - Wer verliert, fliegt in den Teich. Die Affen zahlen in Bananen.
## Der Host rechnet. Daten: main.prog.tauziehen {w (gewonnen), l (verloren)}

const PLATZ := AABB(Vector3(-2.5, 0, -1.2), Vector3(5.0, 2.2, 2.4))
const RINGE := [58.0]
const WARTE_S := 12.0
const LAUF_MAX := 75.0
const VOR := 3.5                        # "Auf die Plätze"
const TEICH_Z := -6.7                   # Mitte vom Teich, vom Ort aus (Vorderseite -Z zeigt zu den Spielern)
const BLAU := Vector3(1.5, 0, -12.5)
const SEIL_Y := 1.02
const WIR_Z := -13.7
const AFFEN_Z := -0.3
const ABST := 1.15
const PUSTE_WEG := 0.27                 # je Sekunde Ziehen
const PUSTE_HER := 0.42
const PREIS_MAX := 3
const HELD := [["holz", 4, "Hut_saeger", "Hannes"], ["holz", 7, "Hut_koehler", "Frieda"], ["holz", 2, "Hut_pflanzer", "Knut"]]
const AFFENHUT := ["Hut_faeller", "", "Hut_spaeher", ""]

var phase := ""                 # "", "warte", "lauf", "ende"
var leute: Array = []           # Spieler-Nummern
var zug := 0.0                  # -1 Affen gewinnen, 1 wir
var zeig := 0.0
var stark := false              # ziehen die Affen gerade mit aller Kraft?
var ziehen: Array = []          # wer von uns zieht (vier mal bool)
var uhr := 0.0
var sieg := false
var meine_puste := 1.0
var ich_ziehe := false
# Host
var warte := 0.0
var haelt := {}                 # Nummer -> bool
var puste := {}                 # Nummer -> 0..1, unter 0: muss erst Luft holen
var welle := 0.0
var send := 0.0
var held_t := [0.0, 0.0, 0.0]
# Bild
var seil: Node3D
var stuecke: Array = []
var affen: Array = []
var helden: Array = []
var pfosten: Node3D
var gefallen := false


func _init() -> void:
	_init_ort(4)


func _ready() -> void:
	process_priority = 6


static func kraft_mensch(n: int) -> float:
	return [0.0, 2.3, 1.55, 1.25, 1.05][clampi(n, 0, 4)]


## Unsere und ihre Kraft in diesem Augenblick -> Bewegung je Sekunde
static func schub(menschen_ziehen: int, menschen: int, helden_ziehen: int, affen_stark: bool) -> float:
	var wir := menschen_ziehen * kraft_mensch(menschen) + (menschen - menschen_ziehen) * 0.3
	wir += helden_ziehen * 0.62 + (4 - menschen - helden_ziehen) * 0.2
	if menschen_ziehen >= 2:
		wir *= 1.0 + 0.08 * menschen_ziehen
	if not affen_stark:
		wir *= 1.35
	return (wir - (3.5 if affen_stark else 1.75)) * 0.05


func _host_schritt(delta: float) -> void:
	welle -= delta
	if welle <= 0.0:
		stark = not stark
		welle = randf_range(2.2, 3.4) if stark else randf_range(2.0, 3.0)
	var mz := 0
	for p in leute:
		var h: bool = haelt.get(p, false) and float(puste[p]) > 0.0
		if h:
			puste[p] = float(puste[p]) - PUSTE_WEG * delta
			if float(puste[p]) <= 0.0:  # ausgepustet: erst wieder Luft holen
				puste[p] = -0.5
				h = false
		else:
			puste[p] = minf(1.0, float(puste[p]) + PUSTE_HER * delta)
		mz += int(h)
	var hz := 0
	for k in 4 - leute.size():  # die Leute aus dem Camp: "Hau ruck" im eigenen Takt
		held_t[k] = fmod(float(held_t[k]) + delta, 3.1)
		hz += int(float(held_t[k]) < 1.8)
	zug = clampf(zug + schub(mz, leute.size(), hz, stark) * delta, -1.0, 1.0)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_dazu() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or not offen() or not phase in ["", "warte"] or p == null or s in leute or leute.size() >= 4 or main._flat(p.global_position).distance_to(wo(BLAU)) > 9.0:
		return
	if phase == "":
		leute = []
		warte = WARTE_S if main.players_node.get_child_count() > 1 else 0.0
		if warte > 0.0:
			main._send_team(0, "%s fordert die Affen zum Tauziehen heraus! Kommt an den Angelteich und zieht mit." % main._pname(s))
	stand.rpc("warte", leute + [s], 0.0, false)


@rpc("any_peer", "call_local", "reliable")
func req_ziehen(an: bool) -> void:
	if multiplayer.is_server() and phase == "lauf":
		haelt[main._sender()] = an


func _los() -> void:
	haelt = {}
	puste = {}
	for p in leute:
		puste[p] = 1.0
	held_t = [0.0, 0.25, 0.1]
	stark = false
	welle = 3.0
	send = 0.0
	stand.rpc("lauf", leute, 0.0, false)


func _host(delta: float) -> void:
	if phase == "warte":
		warte -= delta
		if warte <= 0.0 or leute.size() >= 4:
			_los()
		return
	if phase == "ende":
		if uhr > 7.0:
			stand.rpc("", [], 0.0, false)
		return
	if uhr < 0.0:
		return
	_host_schritt(delta)
	send += delta
	if send > 0.12:
		send = 0.0
		var zi := []
		for p in leute:
			zi.append(haelt.get(p, false) and float(puste[p]) > 0.0)
		for k in 4 - leute.size():
			zi.append(float(held_t[k]) < 1.8)
		seil_fx.rpc(zug, stark, zi)
		for p in leute:
			if main._player(p):
				puste_fx.rpc_id(p, float(puste[p]))
		var da := leute.filter(func(p): return main._player(p) != null and main._flat(main._player(p).global_position).distance_to(wo(Vector3(0, 0, WIR_Z))) < 16.0)
		if da.size() != leute.size():
			if da.is_empty():
				stand.rpc("", [], 0.0, false)
			else:
				stand.rpc("weg", da, zug, false)
			return
	if absf(zug) >= 1.0 or uhr > LAUF_MAX:
		_ende(zug > 0.0)


func _ende(w: bool) -> void:
	var d: Dictionary = main.prog.get("tauziehen", {"w": 0, "l": 0}).duplicate()
	d["w" if w else "l"] = int(d.get("w" if w else "l", 0)) + 1
	main.prog["tauziehen"] = d
	for p in leute:
		if main._player(p) == null or not fk.heute_frei(p, "tauziehen", PREIS_MAX):
			continue
		fk.heute_plus(p, "tauziehen")
		if w:
			var g: float = fk.preis(3.0)
			print("MP tauziehen.gd:178 ", main.money)
			main.money += g
			main._give(p, "banane", 3)
			main._tell(p, "Die Affen zahlen: 3 Bananen und %s." % main.fmt(g))
		else:
			main._give(p, "banane", 1)
			main._tell(p, "Ein nasser Affe klopft dir auf die Schulter und schenkt dir eine Banane.")
	stand.rpc("ende", leute, 1.0 if w else -1.0, w)
	if not w and not leute.is_empty():
		fk.pech.reinfall(leute.pick_random())
	main._send_team(0, "Ihr habt die Affen in den Teich gezogen!" if w else "Die Affen haben euch in den Teich gezogen. Platsch!")


# ---------------------------------------------------------------- Alle Rechner

## Host: jemand kommt mitten im Spiel dazu
func fuer_neue(id: int) -> void:
	if phase in ["warte", "lauf"]:
		stand.rpc_id(id, phase, leute, zug, false)



@rpc("authority", "call_local", "reliable")
func stand(ph: String, wer: Array, z: float, w: bool) -> void:
	leute = wer
	zug = z
	if ph == "weg":
		return
	phase = ph
	sieg = w
	uhr = -VOR if ph == "lauf" else 0.0
	if ph != "lauf":
		ich_ziehe = false
		for p in wer:
			if main._player(p):
				main._player(p).model.rotation.x = 0.0
	if ph == "lauf":
		zeig = 0.0
		meine_puste = 1.0
		ziehen = [false, false, false, false]
		gefallen = false
		_hinstellen()
	if headless or node == null:
		return
	if ph == "lauf":
		main.play_sfx("glocke", wo(Vector3(0, 1, TEICH_Z)), 0.0)
	elif ph == "ende":
		main.play_sfx("fanfare" if w else "kicher", wo(Vector3(0, 1, TEICH_Z)), 0.0)
	elif ph == "":
		schau_zeigen(false)
		weg(affen)
		weg(helden)


func platz_wir(i: int) -> Vector3:
	return wo(Vector3(0.36 if i % 2 == 0 else -0.36, 0.05, WIR_Z - i * ABST))


func _hinstellen() -> void:
	var lp = main.local_player
	var i := leute.find(ich_id())
	if i < 0 or lp == null or node == null:
		return
	lp.global_position = platz_wir(i)
	var zu: Vector3 = node.global_basis * Vector3(0, 0, 1)
	lp.yaw = atan2(-zu.x, -zu.z)
	lp.velocity = Vector3.ZERO


@rpc("authority", "call_local", "unreliable_ordered")
func seil_fx(z: float, st: bool, zi: Array) -> void:
	zug = z
	if st and not stark or zi.size() != 4:
		if not headless and phase == "lauf" and not affen.is_empty():
			sagt(affen[0], 2.0, "UGA! UGA!", 1.4)
			main.play_sfx("schnatter", affen[0].n.global_position, 0.0, 0.8)
	stark = st
	ziehen = zi


@rpc("authority", "call_local", "unreliable_ordered")
func puste_fx(p: float) -> void:
	meine_puste = p


func taste() -> String:
	return "Ziehen" if phase == "lauf" and ich_id() in leute else ""


func druck(an: bool) -> void:
	if an != ich_ziehe:
		ich_ziehe = an
		req_ziehen.rpc_id(1, an)


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	node = Node3D.new()
	node.name = "Tauziehen"
	main.add_child(node)
	fk.teil(node, GLB, "TauPfostenRot", Vector3(-1.5, 0, 0))
	pfosten = fk.teil(node, GLB, "TauPfostenBlau", BLAU)
	for r in [0.34, 0.27]:  # aufgerolltes Tau am Pfosten
		for k in 7:
			var a := k * TAU / 7.0
			fk.teil(node, GLB, "TauStueck", Vector3(-1.45, 0.06 + (0.34 - r) * 1.2, 0.72) + Vector3(cos(a), 0, sin(a)) * r, -a, r * 0.95)
	seil = Node3D.new()
	node.add_child(seil)
	for k in 23:
		stuecke.append(fk.teil(seil, GLB, "TauStueck", Vector3(0, SEIL_Y, -18.0 + k)))
	fk.teil(seil, GLB, "TauSchleife", Vector3(0, SEIL_Y, TEICH_Z)).name = "Schleife"
	seil.visible = false
	fk.kollision(node, [[Vector3(0.3, 1.2, 0.3), Vector3(-1.5, 0.6, 0)], [Vector3(0.3, 1.2, 0.3), BLAU + Vector3(0, 0.6, 0)]])
	fk.verstecken(self)


func _process(delta: float) -> void:
	if not ort_da():
		return
	uhr += delta
	if phase == "":
		if seil.visible:
			seil.visible = false
		return
	if multiplayer.is_server():
		_host(delta)
	if headless or main.local_player == null or phase == "":
		return
	var i := leute.find(ich_id())
	if i >= 0 and phase == "lauf":  # am Tau stehen bleiben, man rutscht mit
		var lp = main.local_player
		var soll := platz_wir(i) - node.global_basis * Vector3(0, 0, zeig * 2.2)
		lp.global_position = Vector3(soll.x, lp.global_position.y, soll.z)
		lp.velocity.x = 0.0
		lp.velocity.z = 0.0
		if ich_ziehe and not Input.is_action_pressed("interact") and not Input.is_action_pressed("chop"):
			druck(false)            # Loslassen verpasst (Fenster gewechselt)
	var nah: bool = main.local_player.global_position.distance_to(wo(Vector3(0, 0, TEICH_Z))) < 45.0
	schau_zeigen(nah and phase in ["lauf", "warte"], 660.0, 152.0)
	if nah:
		_bild(delta)


func _bild(delta: float) -> void:
	seil.visible = phase in ["lauf", "ende"]
	if phase == "warte":
		return
	if affen.is_empty():
		for k in 4:
			affen.append(FIG.bauen(main, node, "affe", Vector3(0, 0, AFFEN_Z + k * ABST), 0.0, 0, AFFENHUT[k]))
		for k in 4 - leute.size():
			helden.append(FIG.bauen(main, node, "holz", Vector3.ZERO, PI, HELD[k][1], HELD[k][2]))
		for f in affen + helden:
			f.n.set_meta("darf_rein", true)
	zeig = lerpf(zeig, zug, minf(1.0, delta * 6.0))
	var t := Time.get_ticks_msec() * 0.001
	var ruck := sin(t * 11.0) * 0.03 if phase == "lauf" and uhr > 0.0 else 0.0
	seil.position.z = -zeig * 2.2 + ruck
	for k in stuecke.size():  # hängt in der Mitte etwas durch
		var z: float = -18.0 + k
		var u := clampf((z - WIR_Z) / (AFFEN_Z - WIR_Z), 0.0, 1.0)
		stuecke[k].position.y = SEIL_Y - (0.0 if phase == "lauf" else 0.6) - sin(u * PI) * (0.1 if phase == "lauf" else 0.2) + sin(t * 23.0 + k) * 0.008
		stuecke[k].visible = z > WIR_Z - 4.6 and z < AFFEN_Z + 4.4
	if phase == "ende" and not gefallen and uhr > 0.35:
		gefallen = true
		_platsch()
	for k in affen.size():
		var f: Dictionary = affen[k]
		if gefallen and sieg:
			_schwimmt(f, k, t)
			continue
		f.n.position = Vector3(0.3 if k % 2 == 0 else -0.3, 0, AFFEN_Z + k * ABST - zeig * 2.2)
		var an := stark and phase == "lauf"
		f.k.rotation.x = lerpf(f.k.rotation.x, -0.42 if an else (0.12 if phase == "lauf" else 0.0), minf(1.0, delta * 6.0))
		f.k.position.y = absf(sin(t * (12.0 if an else 5.0) + k)) * (0.05 if phase == "lauf" else 0.3)
		for a in ["arm_l", "arm_r"]:
			f[a].rotation.x = 1.45 + sin(t * 11.0) * 0.06 if phase == "lauf" else 2.7 + sin(t * 9.0 + k) * 0.3
	for k in helden.size():
		var f: Dictionary = helden[k]
		var i := leute.size() + k
		if gefallen and not sieg:
			_schwimmt(f, k + 4, t)
			continue
		f.n.position = Vector3(0.36 if i % 2 == 0 else -0.36, 0, WIR_Z - i * ABST - zeig * 2.2)
		var an: bool = phase == "lauf" and i < ziehen.size() and ziehen[i]
		f.k.rotation.x = lerpf(f.k.rotation.x, -0.4 if an else 0.05, minf(1.0, delta * 7.0))
		f.k.position.y = 0.0 if phase == "lauf" else absf(sin(t * 8.0 + k)) * 0.3
		for a in ["arm_l", "arm_r"]:
			f[a].rotation.x = 1.4 if phase == "lauf" else 2.8
	for i in leute.size():
		var p = main._player(leute[i])
		if p == null or phase != "lauf":
			continue
		var an: bool = i < ziehen.size() and ziehen[i]
		p.arm_l.rotation = Vector3(1.4, 0, -0.1)
		p.arm_r.rotation = Vector3(1.4, 0, 0.1)
		p.model.rotation.x = lerpf(p.model.rotation.x, -0.38 if an else 0.0, minf(1.0, delta * 8.0))
	if phase == "lauf" and uhr > 0.0 and fmod(uhr, 3.1) < delta and not helden.is_empty():
		sagt(helden[0], 2.2, "Hau ruck!", 1.2)
		main.play_sfx("creak", wo(Vector3(0, 1, TEICH_Z)), -8.0, 1.4)


func _platsch() -> void:
	for k in 4:
		var m := wo(Vector3((k % 2) * 1.6 - 0.8, 0.3, TEICH_Z - 1.6 + k * 1.0))
		get_tree().create_timer(0.15 + k * 0.16).timeout.connect(func():
			main.play_sfx("platsch", m, 0.0, randf_range(0.7, 1.1))
			main.chips(m, Color(0.55, 0.8, 0.95), 22))
	if sieg:
		main.confetti_at(wo(Vector3(0, 2.4, WIR_Z)))
		main.confetti_at(wo(Vector3(0, 2.4, WIR_Z - 2.5)))
		for p in leute:
			if main._player(p):
				main._player(p).cheer()
	else:
		for p in leute:
			if main._player(p):
				fk.team.quatsch.platsch_fx(p, main._player(p).global_position)


## Bis zum Bauch im Wasser, prustet und winkt
func _schwimmt(f: Dictionary, k: int, t: float) -> void:
	var u := clampf((uhr - 0.35 - (k % 4) * 0.12) / 0.6, 0.0, 1.0)
	var ziel := Vector3((k % 2) * 1.8 - 0.9, -0.55, TEICH_Z - 1.6 + (k % 4) * 1.05)
	f.n.position = f.n.position.lerp(ziel, u * 0.4)
	if u < 1.0:
		f.n.position.y = sin(u * PI) * 1.1 - 0.3 * u
		f.k.rotation.x = u * TAU
	else:
		f.n.position.y = -0.5 + sin(t * 2.4 + k) * 0.05
		f.k.rotation.x = 0.0
	f.arm_l.rotation.x = 2.6 + sin(t * 8.0 + k) * 0.4
	f.arm_r.rotation.x = 2.6 - sin(t * 8.0 + k) * 0.4


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	if phase == "warte":
		schrift(c, tr("Gleich geht es los! %d von 4 am Tau" % leute.size()), Vector2(0, 84), 26, gold, g.x, mitte)
		return
	var ich: bool = ich_id() in leute
	var y := 60.0
	c.draw_line(Vector2(120, y), Vector2(g.x - 120, y), Color(0.8, 0.66, 0.42), 9.0)
	c.draw_line(Vector2(g.x * 0.5, y - 17), Vector2(g.x * 0.5, y + 17), creme, 3.0)
	c.draw_circle(Vector2(g.x * 0.5 - zeig * (g.x * 0.5 - 130.0), y), 13.0, Color(0.87, 0.25, 0.18))
	schrift(c, tr("Ihr"), Vector2(24, y + 8), 22, Color(0.55, 0.75, 1.0))
	schrift(c, tr("Affen"), Vector2(g.x - 116, y + 8), 20, Color(1.0, 0.6, 0.5), 100, HORIZONTAL_ALIGNMENT_RIGHT)
	var t := tr("Gleich! Halte [E], um zu ziehen.") if uhr < 0.0 else (tr("Die Affen ziehen! Spar deine Puste.") if stark else tr("Jetzt! Sie schnaufen, zieht!"))
	schrift(c, t, Vector2(0, 32), 24, gold if uhr < 0.0 else (Color(1.0, 0.6, 0.45) if stark else Color(0.6, 1.0, 0.5)), g.x, mitte)
	if ich:
		var r := Rect2(90, 96, g.x - 180, 24)
		c.draw_rect(r, Color(0, 0, 0, 0.4))
		c.draw_rect(Rect2(r.position, Vector2(r.size.x * maxf(0.0, meine_puste), r.size.y)), Color(0.45, 0.8, 0.95) if meine_puste > 0.3 else Color(1, 0.5, 0.35))
		schrift(c, tr("Puste") if meine_puste > 0.0 else tr("Luft holen!"), Vector2(0, 142), 18, creme, g.x, mitte)


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	for q in [BLAU, Vector3(-1.5, 0, 0)]:
		if fk.schaut(wo(q + Vector3(0, 1.0, 0)), 4.4, 0.86):
			return ["tau", int(q == BLAU)]
	return []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	if int(t[1]) == 0:
		return "Hier stehen die Affen. Euer Platz ist am blauen Pfosten vor dem Teich."
	if ich_id() in leute:
		return "Gleich geht es los."
	return "[E] Tauziehen gegen die Affen" if phase == "" else ("[E] Mitziehen!" if phase == "warte" else "Hier wird gerade gezogen. Feuere sie an!")


func use(t: Array) -> void:
	if t[0] == "tau" and int(t[1]) == 1:
		req_dazu.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

## Ein Spieler von Rechnerhand: "klug" zieht nur, wenn die Affen schnaufen, "immer" hält fest, "nie" schaut zu
func _probe(art: String, n: int) -> float:
	leute = range(1, n + 1)
	haelt = {}
	puste = {}
	for p in leute:
		puste[p] = 1.0
	zug = 0.0
	stark = false
	welle = 3.0
	for k in int(LAUF_MAX * 20):
		for p in leute:
			haelt[p] = art == "immer" or art == "klug" and (not stark or float(puste[p]) > 0.85) and float(puste[p]) > 0.05
		_host_schritt(0.05)
		if absf(zug) >= 1.0:
			break
	return zug


func selbsttest() -> Array:
	var f := []
	var erg := {}
	for n in [1, 2, 4]:
		for art in ["klug", "immer", "nie"]:
			var s := 0
			for k in 12:
				s += int(_probe(art, n) > 0.0)
			erg["%s%d" % [art, n]] = s
	print("TAUZIEHEN Siege von 12: ", erg)
	if erg.klug1 < 10 or erg.klug4 < 10 or erg.nie1 > 0 or erg.nie4 > 0:
		f.append("tauziehen Kräfte %s" % str(erg))
	var alt = main.prog.get("tauziehen")
	var limit = main.prog.get("tag_limit")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("tag_limit")
	leute = [1]
	_ende(true)
	if int(main.prog.tauziehen.w) < 1 or main.money <= geld or phase != "ende":
		f.append("tauziehen Ende")
	phase = ""
	leute = []
	zug = 0.0
	print("MP tauziehen.gd:508 ", main.money)
	main.money = geld
	main.inv[1] = inv
	for z in [["tauziehen", alt], ["tag_limit", limit]]:
		if z[1] == null:
			main.prog.erase(z[0])
		else:
			main.prog[z[0]] = z[1]
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["ta_ort", func():
		ma.day_time = 0.5
		ma._pose(wo(Vector3(4.6, 0.8, -18.5)), wo(Vector3(0, 0.6, TEICH_Z)), -0.12)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["ta_zieht", func():
		if ma.local_player.first_person:
			ma.local_player.toggle_view()
		leute = [1]
		_los()
		ma.ui_root.visible = true
		var c := Camera3D.new()
		c.name = "TaKamera"
		ma.add_child(c)
		c.global_position = wo(Vector3(7.0, 3.6, -15.5))
		c.look_at(wo(Vector3(0, 0.4, TEICH_Z - 1.0)))
		c.make_current()
		haelt = {1: true}
		await get_tree().create_timer(5.2).timeout])
	ma.shot_posen.append(["ta_platsch", func():
		zug = 1.0
		_ende(true)
		await get_tree().create_timer(2.2).timeout])
