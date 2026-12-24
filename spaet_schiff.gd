extends "res://spaet_ding.gd"
## vv-mitte, Zone 6: das Schiff im Baum. Ein altes Schiff hängt hoch in den Teak-Bäumen, niemand weiß warum. Die Wendeltreppe führt an Deck:
## das Steuerrad lässt das ganze Schiff knarren und schaukeln, die Glocke hört man weit, und vorne steht die Kanone.
## Wer hineinklettert, fliegt hoch über die Baumkronen und landet weich im Laubhaufen. Der eigene Spieler fährt über player.gd (fahrt).

const SGLB := "res://models/baumschiff.glb"
const DECK := 9.6                              # Zahlen wie in art/baumschiff.py
const HECK := -5.2
const BUG := 5.4
const FUSS := Vector3(-2.8, 0, 0)
const RAD := Vector3(-3.8, DECK + 1.35, 0)
const GLOCKE := Vector3(1.15, DECK + 2.3, 0)
const KANONE := Vector3(3.75, DECK + 0.95, 0)
const HAUFEN := Vector3(3.2, 0.7, -8.4)
const LUNTE := 1.6
const FLUG := 6.4
const HOCH := 40.0
const NEIG := -0.35                            # die Kanone zeigt ein wenig nach vorn

var fliegt := {}             # Spieler -> Sekunden seit dem Einsteigen
var schiff: Node3D
var rad: Node3D
var glocke: Node3D
var kanone: Node3D
var schaukel := 0.0
var rad_v := 0.0
var glocke_t := 9.0
var knall_t := 9.0
var letzter := {}


## Höhe über alles: Lunte, dann in hohem Bogen in den Laubhaufen
static func bahn(t: float) -> Vector3:
	var start := KANONE + Vector3(0, 0.1, 0)
	if t < LUNTE:
		return start
	var u := clampf((t - LUNTE) / FLUG, 0.0, 1.0)
	return start.lerp(HAUFEN, u) + Vector3(0, 4.0 * HOCH * u * (1.0 - u), 0)


static func halb(x: float) -> float:
	var s := (x - HECK) / (BUG - HECK)
	return 1.75 + 0.5 * minf(1.0, s * 3.0) if s < 0.5 else 2.25 * maxf(0.0, 1.0 - pow((s - 0.5) / 0.5, 2.3)) + 0.06


func _s(mesh: String, pos := Vector3.ZERO, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(SGLB, mesh, pos, 0.0, eltern)


func bauen() -> void:
	_s("Baum")
	_s("Laubhaufen", Vector3(HAUFEN.x, 0, HAUFEN.z))
	schiff = Node3D.new()
	node.add_child(schiff)
	_s("Schiff", Vector3.ZERO, schiff)
	_s("Staender", Vector3(-4.1, DECK, 0), schiff)
	rad = _s("Rad", RAD, schiff)
	glocke = _s("Glocke", GLOCKE, schiff)
	_s("Lafette", Vector3(KANONE.x, DECK, 0), schiff)
	kanone = _s("Kanone", KANONE, schiff)
	kanone.rotation.x = NEIG
	rohr(1.9, 7.4, FUSS)
	rohr(0.72, 16.0, Vector3(1.9, 0, 0))
	wendel(1.9, 4.1, DECK, -30.0, 440.0, 0.2, FUSS)
	var l := PackedVector3Array()
	var r := PackedVector3Array()
	for i in 13:
		var x := lerpf(HECK, BUG, i / 12.0)
		l.append(Vector3(x, DECK, -halb(x)))
		r.append(Vector3(x, DECK, halb(x)))
	band(l, r)
	var hoch := func(v: Vector3): return v + Vector3(0, 1.35, 0)
	band(r, PackedVector3Array(Array(r).map(hoch)))
	for teil_ in [[HECK, -2.35], [0.75, BUG]]:  # vorne ist die Reling offen, dort kommt die Treppe an
		var u := PackedVector3Array()
		for i in 7:
			var x := lerpf(teil_[0], teil_[1], i / 6.0)
			u.append(Vector3(x, DECK, -halb(x)))
		band(u, PackedVector3Array(Array(u).map(hoch)))
	band(PackedVector3Array([l[0], r[0]]), PackedVector3Array([hoch.call(l[0]), hoch.call(r[0])]))
	kiste(Vector3(7.0, 1.6, 0.4), Vector3(-1.7, 8.75, -1.75))  # Bordwand neben der Treppe
	kiste(Vector3(0.4, 1.3, 0.5), Vector3(-4.1, DECK + 0.65, 0))
	rohr(0.75, 1.5, Vector3(KANONE.x, DECK, 0))
	licht(Vector3(0.6, DECK + 2.8, -1.2), Color(1.0, 0.78, 0.42), 9.0, 2.2)
	licht(FUSS + Vector3(0, 3.0, -4.6), Color(1.0, 0.78, 0.42), 9.0, 1.8)
	licht(HAUFEN + Vector3(0, 2.4, 0), Color(1.0, 0.7, 0.35), 7.0, 1.6)


func lauf(delta: float) -> void:
	for s in fliegt.keys():
		var alt: float = fliegt[s]
		fliegt[s] = alt + delta
		if alt < LUNTE and fliegt[s] >= LUNTE:
			_knall()
		if fliegt[s] >= LUNTE + FLUG or main._player(s) == null:
			if main._player(s):
				_landung()
			fliegt.erase(s)


func _knall() -> void:
	knall_t = 0.0
	schaukel = 1.0
	ton("bumm", welt(KANONE), 4.0, 0.8)
	ton("huiii", welt(KANONE), 0.0)
	if node and not headless:
		main.chips(welt(KANONE + Vector3(0, 1.6, 0)), Color(0.95, 0.95, 0.92), 30)
		main.chips(welt(KANONE + Vector3(0, 1.6, 0)), Color(1.0, 0.7, 0.2), 20)


func _landung() -> void:
	ton("raschel", welt(HAUFEN), 3.0, 0.8)
	ton("plumps", welt(HAUFEN), 0.0)
	if node and not headless:
		for c in [Color(0.9, 0.55, 0.15), Color(0.95, 0.75, 0.25), Color(0.7, 0.72, 0.25)]:
			main.chips(welt(HAUFEN + Vector3(0, 0.5, 0)), c, 16)


func nah(delta: float) -> void:
	schaukel = maxf(0.0, schaukel - delta * 0.22)
	schiff.rotation = Vector3(0.022 * schaukel * sin(uhr * 2.6) + 0.004 * sin(uhr * 0.7), 0, 0)
	schiff.position.y = 0.0
	rad_v = move_toward(rad_v, 0.0, delta * 1.6)
	rad.rotation.x += rad_v * delta
	glocke_t += delta
	glocke.rotation.z = 0.7 * exp(-glocke_t * 0.9) * sin(glocke_t * 7.0)
	knall_t += delta
	kanone.position = KANONE - Vector3(0, 0.45 * exp(-knall_t * 5.0), 0)
	var ladt := false
	for s in fliegt:
		var t: float = fliegt[s]
		ladt = ladt or t < LUNTE
		var p: Node3D = main._player(s)
		if p == null:
			continue
		if s != main._my_id():
			p.global_position = welt(bahn(t))
		if t >= LUNTE:  # Arme nach vorn, Bauch nach unten, erst hoch und dann hinab
			p.arm_l.rotation.x = 2.9
			p.arm_r.rotation.x = 2.9
			if s != main._my_id():
				p.model.rotation.x = lerpf(-0.5, -2.2, clampf((t - LUNTE) / FLUG, 0.0, 1.0))
	kanone.scale = Vector3.ONE * (1.0 + (0.05 * sin(uhr * 40.0) if ladt else 0.0))


# ---------------------------------------------------------------- Fahrt

func fahrt(_t: float) -> Vector3:
	return welt(bahn(fliegt.get(main._my_id(), 0.0)))


func fahrt_ende() -> void:
	main.local_player.model.rotation.x = 0.0
	main.local_player.global_position = welt(HAUFEN + Vector3(0, 0.3, 0))


func bitte(s: int, was: String, _i: int) -> void:
	var ms := Time.get_ticks_msec()
	if ms - int(letzter.get(s, -9999)) < 700:
		return
	match was:
		"kanone":
			if fliegt.has(s) or not bei(s, welt(KANONE), 4.5):
				return
			sp.fx.rpc(z, "rein", [s])
			if not sp.lohn(s, z, 8.0, "harz", 2, 1, "Was für ein Flug!"):
				main._tell(s, "Halt dich fest! Neue Beute gibt es nach der Nacht im Camp.")
		"rad":
			if not bei(s, welt(RAD), 4.0):
				return
			sp.fx.rpc(z, "rad", [])
		"glocke":
			if not bei(s, welt(GLOCKE), 5.0):
				return
			sp.fx.rpc(z, "glocke", [])
		_:
			return
	letzter[s] = ms


func fx(was: String, d: Array) -> void:
	match was:
		"rein":
			fliegt[int(d[0])] = 0.0
			ton("zisch", welt(KANONE), 0.0)
			if d[0] == main._my_id() and node:
				sp.losfahren(z, LUNTE + FLUG)
		"rad":
			rad_v = 7.0
			schaukel = 1.0
			ton("creak", welt(Vector3(0, DECK, 0)), 2.0, 0.6)
			ton("ratter", welt(RAD), -6.0, 0.8)
		"glocke":
			glocke_t = 0.0
			ton("glocke", welt(GLOCKE), 2.0, 1.2)


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if hier(main.local_player.global_position).y < DECK - 1.0:
		return []
	var i: int = main.interact.bester([[welt(KANONE + Vector3(0, 0.3, 0)), 2.8, 0.7], [welt(RAD), 2.8, 0.75], [welt(GLOCKE + Vector3(0, -0.4, 0)), 2.6, 0.75]], self)
	return [] if i < 0 else [["kanone", "rad", "glocke"][i]]


func prompt(t: Array) -> String:
	return {"kanone": "[E] In die Kanone klettern", "rad": "[E] Am Steuerrad drehen", "glocke": "[E] Glocke läuten"}[t[0]]


func use(t: Array) -> void:
	sp.req.rpc_id(1, z, t[0], 0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if bahn(LUNTE + FLUG).distance_to(HAUFEN) > 0.01 or bahn(LUNTE + FLUG * 0.5).y < 30.0:
		f.append("schiff bahn falsch")
	if HAUFEN.length() + 2.6 > float(sp.DINGE[z][2]) + 1.5:
		f.append("schiff haufen nicht im Platz")
	var lp = main.local_player
	var merk := [lp.global_position, main.money, main.inv.duplicate(true), main.prog.get("tag_limit")]
	bitte(1, "kanone", 0)
	if not fliegt.is_empty():
		f.append("schiff kanone von weitem")
	lp.global_position = welt(KANONE + Vector3(-1.5, -0.9, 0))
	var g0: float = main.money
	bitte(1, "kanone", 0)
	if not fliegt.has(1) or main.money <= g0:
		f.append("schiff kanone geht nicht")
	for i in 100:
		lauf(0.1)
	if not fliegt.is_empty():
		f.append("schiff landet nie")
	if sp.fahrt_z == z:
		sp.fahrt_z = 0
		lp.ride_t = -1.0
	lp.global_position = merk[0]
	main.money = merk[1]
	main.inv = merk[2]
	letzter.clear()
	if merk[3] == null:
		main.prog.erase("tag_limit")
	else:
		main.prog["tag_limit"] = merk[3]
	return f


func bilder() -> Array:
	return [
		["", 0.42, P(-10, 17.0, 0.3), Vector3(0, 7.5, 0), 0.24, sp.treppe.bind(z, 3.3, DECK, -30.0, 440.0, FUSS)],
		["_deck", 0.42, Vector3(-2.9, DECK, 0.9), Vector3(4.5, DECK + 0.6, -0.2), 0.0],
		["_steuer", 0.42, Vector3(-1.4, DECK, 0.3), Vector3(-5.0, DECK + 0.8, 0), 0.0],
		["_flug", 0.42, Vector3.ZERO, Vector3.ZERO, 0.0, func():
			main.local_player.yaw = xf().basis.get_euler().y
			main.local_player.pitch = -0.35
			fx("rein", [main._my_id()])
			await get_tree().create_timer(LUNTE + FLUG * 0.42).timeout, 1],
		["_haufen", 0.42, HAUFEN + Vector3(-1.0, -0.4, -6.0), HAUFEN + Vector3(0, 4.0, 0), 0.25],
		["_n", 0.0, P(-10, 17.0, 0.3), Vector3(0, 7.5, 0), 0.24],
	]
