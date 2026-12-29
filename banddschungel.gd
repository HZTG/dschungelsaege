extends "res://spassort.gd"
## Runde 210 Dschungel-Publikum: Rund um den Konzertsaal (bandsaal.gd) leuchten im Dunkeln zwölf Augenpaare. Zu jedem gehört ein scheues Tier.
## Jedes kommt auf seinen Stumpf und tanzt bis zum Ende vom Lied mit, sobald jemand etwas Bestimmtes schafft (TIERE, Satz steht im Band-Buch).
## Wer dabei an einer Notenbahn steht, hat es für immer im Band-Buch: main.prog.banddschungel {Name: [Nummern]}. Wer alle kennt, holt mit dem Harz alle auf einmal.
## Jeder Rechner prüft den eigenen Lauf (pruefen), der Host zählt und sagt es allen (kommt).
## Dazu das Nordlicht: jedes Lied hat seine Farben, je besser man spielt, desto heller.

const G210 := "banddschungel210"
const BN := preload("res://bandnoten.gd")
const SATZ := preload("res://bandsatz.gd")
enum {IGEL, FAULTIER, FUCHS, ELEFANT, GORILLA, SCHLANGE, PFAU, FLEDERMAUS, KROKODIL, TIGER, FLAMINGO, SCHILDKROETE}
## [Name, wann es kommt, Winkel am Rand (0 = hinter der Band), Tanz: hüpfen, wiegen, drehen], Bild icons/bd_N.png
const TIERE := [
	["Igel", "Triff 15 Scheiben nacheinander.", -45.0, Vector3(1, 0.2, 0)],
	["Faultier", "Halte einen langen Ton bis ganz zum Ende.", 53.0, Vector3(0, 1, 0)],
	["Fuchs", "Zünde das Harz an.", 37.0, Vector3(1, 0, 0.6)],
	["Elefant", "Triff 50 Scheiben nacheinander.", -62.0, Vector3(0.35, 0.8, 0)],
	["Gorilla", "Spiel auf den Trommeln oder auf der Pauke.", 62.0, Vector3(0.7, 0.4, 0)],
	["Schlange", "Spiel auf einer Flöte, einem Horn oder der Tuba.", -53.0, Vector3(0, 1.3, 0.8)],
	["Pfau", "Triff in einer goldenen Stelle jede Scheibe.", 70.0, Vector3(0, 0.5, 0.7)],
	["Fledermaus", "Spiel mit, wenn es draußen Nacht ist.", -70.0, Vector3(1.3, 0, 0)],
	["Krokodil", "Triff zehn Scheiben nacheinander ganz genau.", 78.0, Vector3(0.5, 0, 1)],
	["Tiger", "Schaff in einem Lied fünf Sterne.", -37.0, Vector3(1.2, 0.3, 0)],
	["Flamingo", "Spiel mit, wenn die Band auf Tour im Wald ist.", 45.0, Vector3(0.3, 0.6, 1)],
	["Schildkröte", "Deine Serie ist weg? Triff danach 20 Scheiben nacheinander.", -78.0, Vector3(0.2, 1, 0)],
]
const R := 11.9                 # so weit von der Saalmitte, der Rand der Bühne ist bei 10.9
const TIEF := -0.6              # dort liegt der Waldboden
const GROSS := 1.35
const TOUR_ENG := 0.72          # auf Tour steht die Kamera näher an der Band
const WARM := 12                # so viele Treffer braucht es, wenn das Mitspielen allein zählt
const RISS := 10                # ab dieser Serie tut es weh, wenn sie reißt
const KARTE_S := 3.6
const OHREN_MS := 1500          # Runde 215: so lange halten sie sich nach einem schiefen Ton die Ohren zu
## Wo die Ohren sitzen (rechts, Höhe über dem Stumpf, nach vorn) und die Farbe der Arme. Die Schlange hat keine, sie duckt sich nur
static var OHR := [[0.28, 0.92, 0.1, Color("e8c193")], [0.32, 1.06, 0.08, Color("9c8468")], [0.27, 0.98, 0.08, Color("e8762c")], [0.4, 1.06, 0.12, Color("8fa6bd")], [0.32, 1.1, 0.1, Color("5a566a")],
	[0.0, 0.0, 0.0, Color.WHITE], [0.17, 1.22, 0.16, Color("2f6fd0")], [0.28, 1.02, 0.06, Color("7a5aa8")], [0.28, 1.12, 0.1, Color("4f9a48")], [0.34, 1.12, 0.08, Color("f0952e")],
	[0.14, 1.7, 0.38, Color("f77f9f")], [0.25, 1.22, 0.2, Color("86b65a")]]
const FARBEN := [[Color(0.25, 1.0, 0.55), Color(0.55, 0.25, 1.0)], [Color(1.0, 0.45, 0.65), Color(0.5, 0.2, 0.9)], [Color(1.0, 0.7, 0.25), Color(0.95, 0.2, 0.45)],
	[Color(0.3, 1.0, 0.9), Color(0.2, 0.5, 1.0)], [Color(0.85, 1.0, 0.35), Color(0.1, 0.8, 0.6)], [Color(0.9, 0.5, 1.0), Color(0.2, 0.7, 1.0)]]   # Nordlicht unten und oben, jedes Lied hat eines
const BUCH := 99                # diese Seite im Band-Buch gehört dem Publikum (bandbuch.seite)

var da: Array = []              # wer in diesem Lied schon tanzt (alle Rechner)
var host_key := 0
# mein Lauf
var key := 0
var orte: Array = []
var gerufen := {}
var genau := 0                  # genaue Treffer nacheinander
var tr_alt := 0
var pf_alt := 0
var haelt := {}                 # Saite -> Ende des langen Tons
var riss := false
var serie_alt := 0
# Bild
var wurzel: Node3D
var tiere: Array = []
var stoffe: Array = []
var augen: MultiMeshInstance3D
var licht: ShaderMaterial
var ohren_bis := 0
var ohren := 0.0                # 0 bis 1, wie weit die Arme oben sind
var ohr_arme: MultiMesh
var kraft := 0.0
var karten: Array = []          # [Tier, neu, Sekunden]


func stuecke(wer: String) -> Array:
	return main.prog.get("banddschungel", {}).get(wer, []).map(func(i): return int(i))


# ---------------------------------------------------------------- Mein Lauf

func _neuer_lauf(l: RefCounted) -> void:
	key = l.get_instance_id()
	orte = BN.stellen(main.juke.lied.get("schlag", PackedInt32Array()))
	gerufen = {}
	genau = 0
	tr_alt = 0
	pf_alt = 0
	haelt = {}
	riss = false
	serie_alt = 0


## Welche Tiere habe ich gerade hervorgelockt? w = mein Instrument
func pruefen(l: RefCounted, t: float, w: int) -> Array:
	if key != l.get_instance_id():
		_neuer_lauf(l)
	var neu := []
	if l.treffer > tr_alt:
		genau = genau + l.perfekt - pf_alt if l.perfekt - pf_alt == l.treffer - tr_alt else 0
		tr_alt = l.treffer
		pf_alt = l.perfekt
	if l.serie < serie_alt:
		genau = 0
		riss = riss or serie_alt >= RISS
	serie_alt = l.serie
	for s in haelt.keys():
		if not l.haelt.has(s):
			if t >= haelt[s]:
				neu.append(FAULTIER)
			haelt.erase(s)
	for s in l.haelt:
		haelt[s] = l.noten[l.haelt[s]][0] + l.noten[l.haelt[s]][2]
	if l.serie >= 15:
		neu.append(IGEL)
	if l.serie >= 50:
		neu.append(ELEFANT)
	if riss and l.serie >= 20:
		neu.append(SCHILDKROETE)
	if genau >= 10:
		neu.append(KROKODIL)
	if l.harz(t):
		neu.append(FUCHS)
	if l.sterne() == 5:
		neu.append(TIGER)
	if l.treffer >= WARM:
		if w in [SATZ.BONGO, 10]:
			neu.append(GORILLA)
		elif blaest(w):
			neu.append(SCHLANGE)
		if main.is_night():
			neu.append(FLEDERMAUS)
		if not main.dorf.daheim():
			neu.append(FLAMINGO)
	if not gerufen.has(PFAU) and _gold(l, t):
		neu.append(PFAU)
	neu = neu.filter(func(i): return not gerufen.has(i))
	for i in neu:
		gerufen[i] = true
	return neu


static func blaest(w: int) -> bool:
	return w in [SATZ.TIKI, 11, 15] or w >= BN.HOLZ and preload("res://klangholz.gd").FORM[clampi(w - BN.HOLZ - 1, 0, 24)] in [0, 4]


## Eine goldene Stelle ist vorbei und keine Scheibe fehlt
func _gold(l: RefCounted, t: float) -> bool:
	while not orte.is_empty() and t > orte[0][1] + 200.0:
		var o: Array = orte.pop_front()
		var n := 0
		var gut := 0
		for i in l.noten.size():
			if l.noten[i][0] >= o[0] and l.noten[i][0] < o[1]:
				n += 1
				gut += int(l.st[i] == 1)
		if n > 0 and gut == n:
			return true
	return false


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_kommt(i: int) -> void:
	if multiplayer.is_server():
		_rufen(main._sender(), i)


func _rufen(s: int, i: int) -> void:
	var b: Node = fk.bandheld
	if i < 0 or i >= TIERE.size() or not b.wer.has(s) or not main.juke.playing or main.juke.auto:
		return
	_neues_lied()
	var wer: Array = [i]
	if i == FUCHS and stuecke(main._pname(s)).size() >= TIERE.size():
		wer = range(TIERE.size())
	wer = wer.filter(func(x): return not x in da)
	var d: Dictionary = main.prog.get("banddschungel", {}).duplicate(true)
	var neu := []
	for p in b.wer:
		var nm: String = main._pname(p)
		if not i in stuecke(nm):
			d[nm] = stuecke(nm) + [i]
			neu.append(p)
	if not neu.is_empty():
		main.prog["banddschungel"] = d
		main.sync_prog.rpc(main.prog)
	if not wer.is_empty() or not neu.is_empty():
		kommt.rpc(wer if not wer.is_empty() else [i], neu)


## Mit jedem Lied fängt es von vorn an
func _neues_lied() -> void:
	if host_key != main.juke.start_ms:
		host_key = main.juke.start_ms
		stand.rpc([])


func fuer_neue(id: int) -> void:
	stand.rpc_id(id, da)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func stand(l: Array) -> void:
	da = l.map(func(i): return clampi(int(i), 0, TIERE.size() - 1))


## neu: diese Spieler sehen das Tier zum ersten Mal
@rpc("authority", "call_local", "reliable")
func kommt(l: Array, neu: Array) -> void:
	var frisch: bool = l.any(func(x): return not int(x) in da)
	for x in l:
		var i := clampi(int(x), 0, TIERE.size() - 1)
		if not i in da:
			da.append(i)
	if headless or not fk.bandheld.spiele or wurzel == null:
		return
	var erstes: bool = main._my_id() in neu
	if not frisch and not erstes:
		return
	karten.append([int(l[0]), erstes, KARTE_S])
	main.play_sfx("fanfare" if erstes else "ping", main.drum_p, -5.0 if erstes else -3.0)
	for i in l:
		var n: Node3D = tiere[int(i)]
		main.chips(n.global_position + Vector3(0, 1.4, 0), Color(0.45, 0.75, 0.35), 18)
		if erstes:
			main.confetti_at(n.global_position + Vector3(0, 2.6, 0))


## Runde 215: jemand hat schief gespielt
func ohren_zu() -> void:
	ohren_bis = Time.get_ticks_msec() + OHREN_MS


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.juke == null or fk.bandheld == null:
		return
	var b: Node = fk.bandheld
	if multiplayer.is_server() and main.juke.playing and not b.wer.is_empty():
		_neues_lied()
	if headless or not b.spiele or not b.ruhe.an:
		karten.clear()  # sonst steht die alte Karte beim nächsten Lied noch da
		return
	_bauen()
	var ba = b.bahnen.get(main._my_id())
	var l: RefCounted = ba.l if ba and not b.ueb else null
	if l and not ba.fertig:
		for i in pruefen(l, b.meine_zeit(), b.wer.get(main._my_id(), [0])[0]):
			if not i in da or not i in stuecke(fk.ich()):   # tanzt es schon, will ich es trotzdem kennenlernen
				req_kommt.rpc_id(1, i)
	if not karten.is_empty():
		karten[0][2] -= delta
		if karten[0][2] <= 0.0:
			karten.pop_front()
	bild(delta, l, b.meine_zeit())


# ---------------------------------------------------------------- Bild

func _bauen() -> void:
	var saal: RefCounted = fk.bandheld.ruhe.saal
	if wurzel:
		return
	wurzel = Node3D.new()
	wurzel.name = "Publikum"
	saal.saal.add_child(wurzel)
	for i in TIERE.size():
		var st := _stoff(TIERE[i][3])
		var mi: MeshInstance3D = fk.teil(wurzel, G210, "Tier%d" % i, Vector3.ZERO, 0.0, GROSS)
		mi.material_override = st
		mi.custom_aabb = AABB(Vector3(-1.4, -0.2, -1.4), Vector3(2.8, 3.8, 2.8))
		mi.visible = false
		stoffe.append(st)
		tiere.append(mi)
	augen = MultiMeshInstance3D.new()
	augen.multimesh = MultiMesh.new()
	augen.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	augen.multimesh.mesh = main.glb_mesh("res://models/%s.glb" % G210, "Augen")
	augen.multimesh.instance_count = TIERE.size()
	augen.material_override = _stoff(Vector3.ZERO)
	augen.custom_aabb = AABB(Vector3(-R, -1, -R), Vector3(R, 5, R) * 2.0)
	wurzel.add_child(augen)
	var arme := MultiMeshInstance3D.new()
	ohr_arme = MultiMesh.new()
	ohr_arme.transform_format = MultiMesh.TRANSFORM_3D
	ohr_arme.use_colors = true
	ohr_arme.mesh = main.glb_mesh("res://models/bandohren215.glb", "Arm")
	ohr_arme.instance_count = TIERE.size() * 2
	ohr_arme.visible_instance_count = 0
	for i in TIERE.size() * 2:
		ohr_arme.set_instance_color(i, OHR[i / 2][3])
	arme.multimesh = ohr_arme
	arme.material_override = _stoff(Vector3.ZERO)
	arme.custom_aabb = augen.custom_aabb
	wurzel.add_child(arme)
	var hl := MeshInstance3D.new()
	hl.mesh = _himmel()
	licht = ShaderMaterial.new()
	licht.shader = preload("res://shaders/bandlicht.gdshader")
	hl.material_override = licht
	hl.custom_aabb = AABB(Vector3(-26, 0, -26), Vector3(52, 22, 52))
	wurzel.add_child(hl)
	for g: GeometryInstance3D in wurzel.find_children("*", "GeometryInstance3D", true, false):
		g.layers = saal.BIT
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _stoff(tanz: Vector3) -> ShaderMaterial:
	var st := ShaderMaterial.new()
	st.shader = preload("res://shaders/banddschungel.gdshader")
	st.set_shader_parameter("tanz", tanz)
	return st


## Ein gebogenes Band hinter den Bäumen, in der Mitte die Band
static func _himmel() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 41:
		var x := i / 40.0
		var w := deg_to_rad(lerpf(-85.0, 85.0, x))
		for y in 2:
			v.append(Vector3(cos(w) * 25.0, 5.0 + 15.0 * y, sin(w) * 25.0))
			uv.append(Vector2(x, y))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
	return m


func platz(i: int) -> Vector3:
	var w := deg_to_rad(TIERE[i][2] * (1.0 if main.dorf.daheim() else TOUR_ENG))
	return Vector3(cos(w) * R, TIEF, sin(w) * R)


func bild(delta: float, l: RefCounted, t: float) -> void:
	var juke = main.juke
	var jetzt := Time.get_ticks_msec() * 0.001
	var takt := fposmod(juke.jetzt() / float(maxi(150, juke.beat_ms)), 2.0) if juke.playing else 0.0
	var harz: bool = l != null and (l.harz(t) or fk.bandheld.frei.feiert())
	var vorn: Vector3 = wurzel.to_local(fk.bandheld.cam.global_position) if fk.bandheld.cam else Vector3(-8.8, 0, 0)
	var soll := 1.0 if Time.get_ticks_msec() < ohren_bis else 0.0
	var zu := ohren > 0.0 or soll > 0.0   # sonst kostet es nichts
	ohren = move_toward(ohren, soll, delta * 7.0)
	ohr_arme.visible_instance_count = TIERE.size() * 2 if ohren > 0.0 else 0
	var gast: Array = fk.bandmehr.gaeste()   # Runde 216: der Chor vom Dirigenten
	for i in TIERE.size():
		var n: MeshInstance3D = tiere[i]
		var p := platz(i)
		var hin := vorn - p
		var dreh := Basis(Vector3.UP, atan2(-hin.x, -hin.z))
		var an := i in da or i in gast
		if an and not n.visible:   # hüpft aus dem Farn auf seinen Stumpf
			n.visible = true
			n.position = p + Vector3(0, -2.6, 0)
		elif not an:
			n.visible = false
		if an:
			n.basis = dreh.scaled(Vector3.ONE * GROSS)
			n.position = n.position.lerp(p + Vector3(0, fk.bandmehr.hopser(i), 0), 1.0 - exp(-12.0 * delta))
			stoffe[i].set_shader_parameter("takt", takt)
			stoffe[i].set_shader_parameter("wild", 1.5 if harz else 1.0)
			if zu:
				stoffe[i].set_shader_parameter("ohren", ohren)
		var auf := 0.1 if ohren > 0.3 or fposmod(jetzt * 0.29 + i * 0.37, 1.0) < 0.045 else 1.0   # blinzeln oder zukneifen
		augen.multimesh.set_instance_transform(i, Transform3D(dreh * Basis.from_scale(Vector3(1.5, 1.5 * auf, 1.5)) if not an else Basis.from_scale(Vector3.ONE * 0.001), p + dreh * Vector3(0.12 * sin(jetzt * 0.6 + i * 2.0), 1.75 + 0.35 * (i % 3), 0.5)))
		if ohren > 0.0:
			_arme(i, dreh, p, an, jetzt)
	var ziel: float = 0.14 if l == null else (1.0 if harz else 0.2 + 0.09 * (l.mal() - 1))
	kraft = lerpf(kraft, ziel, 1.0 - exp(-1.6 * delta))
	var f: Array = FARBEN[posmod(str(juke.title).hash(), FARBEN.size())]
	licht.set_shader_parameter("kraft", kraft * (1.0 if main.mobile else 0.8))
	licht.set_shader_parameter("unten", f[0])
	licht.set_shader_parameter("oben", f[1])


## Zwei Arme fahren an die Ohren hoch. Wer noch im Dunkeln sitzt, hält sie neben seine zugekniffenen Augen
func _arme(i: int, dreh: Basis, p: Vector3, an: bool, jetzt: float) -> void:
	for s in 2:
		var seite := 1.0 if s == 0 else -1.0
		var ohr := Vector3(OHR[i][0] * seite, 1.0 + OHR[i][1] * 0.88, -OHR[i][2]) * GROSS
		if not an:
			ohr = Vector3(0.36 * seite, 1.75 + 0.35 * (i % 3), 0.45)
		ohr.y -= (1.0 - ohren) * 0.5 - 0.02 * sin(jetzt * 40.0 + i)
		var gr := GROSS * ohren if OHR[i][0] > 0.0 else 0.001
		ohr_arme.set_instance_transform(i * 2 + s, Transform3D(dreh * Basis.from_scale(Vector3(gr * seite, gr, gr)), p + dreh * ohr))


## Aus bandheld_bild.gd, unter dem Punkte-Brett: wer gerade gekommen ist
func karte(a: Control, x: float, y: float) -> void:
	if karten.is_empty():
		return
	var k: Array = karten[0]
	var auf := minf(1.0, minf((KARTE_S - k[2]) * 5.0, k[2] * 4.0))
	var r := Rect2(x - 280.0 * (1.0 - auf), y, 262, 92)
	a.draw_style_box(main.guistil.brett(), r)
	a.draw_texture_rect(main.icon_tex("bd_%d" % k[0]), Rect2(r.position + Vector2(14, 10), Vector2(72, 72)), false)
	a._text(tr(TIERE[k[0]][0]), r.position + Vector2(96, 42), 22, a.CREME)
	a._text(tr("Neu im Band-Buch!") if k[1] else tr("tanzt mit!"), r.position + Vector2(96, 68), 15, a.GOLD)


# ---------------------------------------------------------------- Seite im Band-Buch

func kachel(o: Control) -> void:
	var g: Node = main.guistil
	var n := stuecke(fk.ich()).size()
	var k: PanelContainer = g.kachel(o, "bd_augen" if n == 0 else "bd_%d" % stuecke(fk.ich())[-1], g.GOLD, "Das Dschungel-Publikum", "Spielst du mit, leuchten im Dunkeln Augen. Zwölf scheue Tiere hören zu, und jedes hat etwas, bei dem es hervorkommt und tanzt.", [["Wer ist da?", true, func():
		fk.bandbuch.seite = BUCH
		main._fill_overlay()]], "card_max" if n == TIERE.size() else "card")
	g.balken(g.spalte(k), n, TIERE.size(), "%d / %d" % [n, TIERE.size()])


func seite() -> void:
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	var meine := stuecke(fk.ich())
	var alle_da: bool = meine.size() == TIERE.size()
	g.kachel(o, "bd_augen", g.GOLD, "Das Dschungel-Publikum", "Du kennst alle zwölf! Zünde das Harz an, dann kommen sie alle auf einmal." if alle_da else "So lockst du sie hervor. Spielt ihr zusammen, lernt ihr die Tiere auch zusammen kennen. Wer alle zwölf kennt, holt sie mit dem Harz alle auf einmal.",
		[["Alle Seiten", true, func():
			fk.bandbuch.seite = -1
			main._fill_overlay()]], "card_max" if alle_da else "card")
	var ra: GridContainer = g.raster(o)
	for i in TIERE.size():
		var hat := i in meine
		g.kachel(ra, "bd_%d" % i if hat else "bd_augen", g.GOLD, TIERE[i][0] if hat else "Wer ist das?", TIERE[i][1], [], "card_max" if hat else "card")


# ---------------------------------------------------------------- Prüfen

## Ein Lied spielen, so gut wie art sagt (bandnoten.spieler), und zählen, wer kommt
func _probe(noten: Array, w: int, patzer := -1) -> Array:
	var l := BN.Lauf.new(noten.duplicate(true))
	var out := []
	var i := 0
	var t := 0.0
	while t < noten[-1][0] + noten[-1][2] + 500.0:
		while i < noten.size() and noten[i][0] <= t:
			if i != patzer:
				l.druck(noten[i][1], t)
				if noten[i][4] >= 0:
					l.druck(noten[i][4], t + 5.0)
			i += 1
		if l.harz_voll(t):
			l.zuenden(t)
		l.lauf(t)
		out.append_array(pruefen(l, t, w))
		t += 16.0
	return out


func selbsttest() -> Array:
	var f := []
	for i in TIERE.size():
		if main.icon_tex("bd_%d" % i) == null or main.glb_mesh("res://models/%s.glb" % G210, "Tier%d" % i) == null:
			f.append("banddschungel: Bild oder Modell %d fehlt" % i)
	if OHR.size() != TIERE.size() or main.glb_mesh("res://models/bandohren215.glb", "Arm") == null:
		f.append("banddschungel: Arme für die Ohren fehlen")
	var merk := [main.prog.get("banddschungel"), da, main.day_time, host_key]
	main.prog.erase("banddschungel")
	var J := preload("res://jukebox.gd")
	var lied: Dictionary = SATZ.satz(SATZ.auspacken(SATZ.packen(BN.laenger(J.text_notes(J.SONGS[2].n, J.SONGS[2].bpm)))))
	var war_lied = main.juke.lied
	main.juke.lied = lied
	main.day_time = 0.5
	var alle := {}
	for w in [SATZ.FRITZ, SATZ.BONGO, SATZ.TIKI, BN.HOLZ + 4]:
		var bahn: Array = BN.bahn(lied, w, 2)
		var wer := _probe(bahn, w)
		for i in wer:
			alle[i] = true
		if wer.size() != _einmal(wer) or not IGEL in wer or not TIGER in wer or not PFAU in wer or SCHILDKROETE in wer or FLEDERMAUS in wer or FLAMINGO in wer:
			f.append("banddschungel: alles getroffen, Instrument %d lockt %s" % [w, wer])
		if not SCHILDKROETE in _probe(bahn, w, 14):
			f.append("banddschungel: Schildkröte kommt nicht (Instrument %d, %d Scheiben)" % [w, bahn.size()])
	for i in [FAULTIER, FUCHS, ELEFANT, GORILLA, SCHLANGE, KROKODIL]:
		if not alle.has(i):
			f.append("banddschungel: %s kommt nie" % TIERE[i][0])
	main.day_time = 0.9
	if not FLEDERMAUS in _probe(BN.bahn(lied, 0, 0), 0):
		f.append("banddschungel: nachts keine Fledermaus")
	main.juke.lied = war_lied
	_probe_host(f)
	if merk[0] == null:
		main.prog.erase("banddschungel")
	else:
		main.prog["banddschungel"] = merk[0]
	da = merk[1]
	main.day_time = merk[2]
	host_key = merk[3]
	return f


func _einmal(l: Array) -> int:
	var d := {}
	for i in l:
		d[i] = true
	return d.size()


## Host: nur wer an der Bahn steht, darf rufen; alle dort lernen das Tier kennen; wer alle kennt, ruft mit dem Harz alle
func _probe_host(f: Array) -> void:
	var b: Node = fk.bandheld
	var ich: int = main._my_id()
	var war: Dictionary = b.wer
	var spielt: Array = [main.juke.playing, main.juke.auto]
	main.juke.playing = true
	main.juke.auto = false
	host_key = main.juke.start_ms
	da = []
	b.wer = {}
	_rufen(ich, IGEL)
	if not da.is_empty():
		f.append("banddschungel: wer nicht mitspielt, lockt Tiere")
	b.wer = {ich: [0, 0, 0, 0]}
	_rufen(ich, IGEL)
	_rufen(ich, IGEL)
	_rufen(ich, 99)
	if da != [IGEL] or stuecke(main._pname(ich)) != [IGEL]:
		f.append("banddschungel: Igel falsch %s %s" % [da, main.prog.get("banddschungel")])
	main.prog.erase("banddschungel")   # wer später einsteigt, lernt auch kennen, was schon tanzt
	_rufen(ich, IGEL)
	if da != [IGEL] or stuecke(main._pname(ich)) != [IGEL]:
		f.append("banddschungel: Nachzügler lernt den Igel nicht kennen")
	main.prog["banddschungel"][main._pname(ich)] = range(TIERE.size())
	_rufen(ich, FUCHS)
	if _einmal(da) != TIERE.size() or da.size() != TIERE.size():
		f.append("banddschungel: mit dem Harz kommen nicht alle (%s)" % [da])
	host_key = -1
	_neues_lied()
	if not da.is_empty():
		f.append("banddschungel: nach dem Lied sind sie noch da")
	b.wer = war
	main.juke.playing = spielt[0]
	main.juke.auto = spielt[1]


func posen() -> void:
	var b: Node = fk.bandheld
	var zeig := func(l: Array, bis: float, harz: bool):
		da = l
		b.bild_t = bis
		b._vor(main._my_id(), bis)
		if harz:
			var la: RefCounted = b.bahnen[main._my_id()].l
			la.gold = 99
			la.zuenden(bis)
			b.fest(main._my_id())
		await get_tree().create_timer(2.6).timeout
	main.shot_posen.append(["bd_augen", func():
		await b._szene(SATZ.FRITZ, 15200.0)
		await zeig.call([], 15200.0, false)])
	main.shot_posen.append(["bd_drei", func():
		karten = [[IGEL, true, 6.0]]
		await zeig.call([IGEL, FUCHS, FAULTIER], 15200.0, false)])
	main.shot_posen.append(["bd_alle", func(): await zeig.call(range(TIERE.size()), 15200.0, true)])
	main.shot_posen.append(["bd_ohren", func():
		ohren_bis = Time.get_ticks_msec() + 9000
		await zeig.call([IGEL, FUCHS, ELEFANT, TIGER, KROKODIL, GORILLA], 15200.0, false)
		ohren_bis = 0])
	main.shot_posen.append(["bd_tour", func():
		await b.shot_tour()
		await zeig.call(range(TIERE.size()), 15200.0, true)])
	main.shot_posen.append(["bd_buch", func():
		main.prog["banddschungel"] = {fk.ich(): [IGEL, FUCHS, PFAU, FAULTIER, KROKODIL]}
		b.weg(main._my_id())
		main.juke.stop()
		await get_tree().create_timer(0.6).timeout
		fk.zeig_fenster(fk.bandbuch, main.dorf.spot_pos())
		fk.bandbuch.seite = -1
		main._fill_overlay()
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["bd_seite", func():
		fk.zeig_fenster(fk.bandbuch, main.dorf.spot_pos())
		fk.bandbuch.seite = BUCH
		main._fill_overlay()
		await get_tree().create_timer(1.0).timeout])
