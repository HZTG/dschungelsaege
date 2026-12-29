extends RefCounted
## Runde 209 (Adrian: "weg teleportiert ... nicht mitten in der Stadt, dadurch laggt es"): wer mitspielt, steht in einem Konzertsaal im Dschungel.
## Es bleibt derselbe Platz in der Welt, darum passt mit Freunden alles zusammen. Aber die Kamera zeichnet nur noch die Band, die Mitspieler,
## die Notenbahnen und den Saal (art/konzertsaal209.py). Die Stadt, der Wald, der Himmel und die eigene Figur sind auf dieser Ebene nicht dabei.

const GLB := "konzertsaal209"
const TEILE := ["Boden", "Wald", "Lampen", "Sterne"]
const EBENE := 16
const BIT := 1 << (EBENE - 1)
const MITTE := Vector3(-1.5, 0.0, 0)  # vom Lagerfeuer aus, +X = zur Band
const NAH := 8.8                      # so weit um die Mitte kommt mit, was da ist (Band, Feuer, Zuhörer)
const UMKREIS := 18.0                 # wer so nah ist, kann im Lied noch dazukommen
const GROSS := 9.5                    # größer ist es ein Haus, eine Straße oder der Boden
const NACHT := Color(0.05, 0.075, 0.19)
const NACHT_PC := Color(0.02, 0.03, 0.085)  # der große Zeichner am PC macht den Himmel heller
const STADT := ["BuehnenPlan", "BewerberBank", "Geschichten", "GitarrenStand", "Ableger"]  # Runde 210: stand nah am Feuer, gehört aber zur Stadt (100 Zeichen-Aufrufe)
const HANDY_TANZ := 2                 # am Handy tanzen im Saal nur so viele aus dem Camp mit: jeder kostet 30 Zeichen-Aufrufe
const VORN := -4.5                    # weiter vorn steht nur, wer mitspielt: dort sind die Knöpfe
const RUNDE_S := 2.0                  # so oft wird nachgesehen, wer dazugekommen oder weggegangen ist

const JE_BILD := 12                   # so viele Teile von Leuten, die gerade laufen
const LEUTE_WARTEN := 300
const LEUTE_S := 0.3                  # Mitspieler und Zuhörer öfter: sonst hing das Instrument kurz ohne seinen Spieler in der Luft

var main: Node
var an := false
var saal: Node3D
var licht: DirectionalLight3D
var liste: Array = []
var stelle := 0
var leute_nr := 0
var leute_ort := {}                   # Figur -> wo sie beim letzten Nachsehen stand
var leute_teile: Array = []
var teil_ort := {}                    # Nummer vom Teil -> wo es beim letzten Nachsehen war
var flach_warten: Array = []          # Runde 210: gezeichnet wird jede Figur mit einer Fläche statt einer je Farbe (netze.gd)
var flach_baut := false
var innen: Transform3D
var bogen: Node3D
var draussen := {}                    # Runde 210, auf Tour: was dort schon im Wald stand und nicht zur Band gehört
var masken := {}                      # Kamera -> wie sie vorher war


func start(cam: Camera3D, umwelt: Environment) -> void:
	an = true
	var a: Transform3D = main.dorf.anker_xf()
	innen = a.affine_inverse()
	bogen = main.funktionen.konzert.bogen_knoten()
	if saal == null:
		_bauen()
	saal.global_transform = a * Transform3D(Basis(), MITTE)
	saal.visible = true
	licht.shadow_enabled = main.sun.shadow_enabled
	main.sun.visible = false
	masken = {cam: cam.cull_mask}
	cam.cull_mask = BIT
	umwelt.background_mode = Environment.BG_COLOR
	umwelt.background_color = NACHT if main.mobile else NACHT_PC
	umwelt.background_energy_multiplier = 1.0
	umwelt.fog_enabled = false
	umwelt.volumetric_fog_enabled = false
	umwelt.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	umwelt.ambient_light_color = Color(0.86, 0.82, 1.0)
	umwelt.ambient_light_energy = 1.15
	umwelt.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	liste = []
	leute_ort = {}
	leute_teile = []
	teil_ort = {}
	draussen = {}
	var daheim: bool = main.dorf.daheim()
	var stadt := _stadt()
	var band := _band()
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if g.is_inside_tree() and _weg(g.global_position) < UMKREIS and not saal.is_ancestor_of(g):
			var in_ihr := func(n): return n == g or n.is_ancestor_of(g)
			if stadt.any(in_ihr) or not daheim and not band.any(in_ihr):
				draussen[g] = true
			_pruefen(g)
			if not draussen.has(g) and not (main.local_player and main.local_player.is_ancestor_of(g)):  # die kommen nie dazu
				liste.append(g)
	for n in _leute():   # wer noch weit weg ist, kommt vielleicht gleich angelaufen
		liste.append_array(n.find_children("*", "GeometryInstance3D", true, false))
	main.get_tree().node_added.connect(_dazu)


## Mitspieler und Zuhörer: sie bewegen sich
func _leute() -> Array:
	return main.players_node.get_children().filter(func(p): return p != main.local_player) + main.funktionen.konzert.leute.map(func(f): return f.n)


## Runde 210: Auf Tour steht die Bühne mitten im Wald, und das Publikum steht dort, wo hier die Kamera und die Notenbahn sind.
## Dort kommt darum nur mit, was zur Band gehört.
func _band() -> Array:
	var fk: Node = main.funktionen
	return ([main.sloth, main.dorf.fine, main.dorf.ronny, main.dorf.anker, main.players_node, main.jukebox if "jukebox" in main else null] + main.band.values() + main.dorf.podeste.values()
			+ fk.bandsuche.oben.filter(func(f): return not f.is_empty()).map(func(f): return f.wurzel)).filter(func(n): return n is Node)


func _stadt() -> Array:
	return STADT.map(func(k): return main.find_child(k, true, false)).filter(func(n): return n != null)


func _bauen() -> void:
	saal = Node3D.new()
	saal.name = "Konzertsaal"
	main.add_child(saal)
	for t in TEILE:
		var mi: MeshInstance3D = main.funktionen.teil(saal, GLB, t, Vector3.ZERO)
		mi.mesh = main.netze.flach(mi.mesh)
		mi.layers = BIT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	licht = DirectionalLight3D.new()
	licht.rotation = Vector3(-1.05, -PI / 2.0 - 0.5, 0)   # von vorn oben, wie Scheinwerfer
	licht.light_color = Color(1.0, 0.9, 0.76)
	licht.light_energy = 1.9
	licht.shadow_caster_mask = BIT
	licht.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	licht.directional_shadow_max_distance = 22.0
	saal.add_child(licht)


func ende() -> void:
	if not an:
		return
	an = false
	main.get_tree().node_added.disconnect(_dazu)
	for g in liste:
		if is_instance_valid(g):
			_hinaus(g)
	liste = []
	flach_warten = []
	for c in masken:
		c.cull_mask = masken[c]
	saal.visible = false
	main.sun.visible = true


## Jedes Bild ein Stück der Liste
func tick(delta: float) -> void:
	if not an or liste.is_empty():
		return
	if not flach_baut and not flach_warten.is_empty():
		_flach_naechstes()
	var leute := _leute()
	for i in mini(leute.size(), ceili(leute.size() * delta / LEUTE_S)):  # Runde 210: reihum und in Stücken, alle auf einmal hielten das Bild bis zu 9 ms an
		leute_nr = (leute_nr + 1) % leute.size()
		var n: Node3D = leute[leute_nr]
		if n.global_position.distance_squared_to(leute_ort.get(n, Vector3.INF)) < 0.001:
			continue   # sitzt noch da, wo es saß
		if leute_teile.size() < LEUTE_WARTEN:
			leute_ort[n] = n.global_position
			leute_teile.append_array(n.find_children("*", "GeometryInstance3D", true, false))
	for i in mini(leute_teile.size(), JE_BILD):
		var g = leute_teile.pop_back()
		if is_instance_valid(g):
			_pruefen(g)
	for i in mini(liste.size(), ceili(liste.size() * delta / RUNDE_S)):
		stelle = (stelle + 1) % liste.size()
		var g = liste[stelle]
		if not is_instance_valid(g) or not g.is_inside_tree() or g.global_position.distance_squared_to(teil_ort.get(g.get_instance_id(), Vector3.INF)) < 0.0025:
			continue   # Runde 210: was sich nicht rührt, muss man nicht noch einmal ausrechnen
		teil_ort[g.get_instance_id()] = g.global_position
		_pruefen(g)
	if stelle == 0:
		liste = liste.filter(func(g): return is_instance_valid(g))


## Im Lied Neues (Baumscheiben, Funken, Konfetti): erst am Ende des Bildes, dann steht es an seinem Platz
func _dazu(n: Node) -> void:
	if n is GeometryInstance3D and not saal.is_ancestor_of(n):
		_neu.call_deferred(n)


func _neu(g: Variant) -> void:
	if an and is_instance_valid(g):
		liste.append(g)
		_pruefen(g)


## Hinter dem Ladebild (netze.laden): alles, was im Saal steht, bekommt sein Modell mit einer Fläche. Im Lied hielte das jedes Mal das Bild an
func vorab(m: Node) -> void:
	main = m
	if main.dorf == null or main.dorf.anker == null:
		return
	preload("res://bandbahn.gd").vorab(main)
	preload("res://bandpogo.gd").vorab()
	for t in TEILE:
		main.netze.flach(main.glb_mesh("res://models/%s.glb" % GLB, t))
	innen = main.dorf.anker_xf().affine_inverse()
	for g: MeshInstance3D in main.find_children("*", "MeshInstance3D", true, false):
		if g.is_inside_tree() and _weg(g.global_position) < UMKREIS and gehoert(g):
			main.netze._flach_machen(g)


## Was erst im Lied kommt (Tänzer, Mitspieler): eins nach dem anderen
func _flach_naechstes() -> void:
	flach_baut = true
	var g = flach_warten.pop_back()
	if is_instance_valid(g):
		await main.netze._flach_ruhig(g)
	flach_baut = false


func _pruefen(g: GeometryInstance3D) -> void:
	if gehoert(g):
		g.layers |= BIT
		if g is MeshInstance3D and not main.netze.aus and main.netze._flach_geht(g) and not g in flach_warten:
			flach_warten.append(g)
	else:
		_hinaus(g)


## Der Sprung ins Publikum fängt an oder hört auf (bandsprung.gd): alles einmal neu ansehen
func neu_pruefen() -> void:
	if an:
		for g in liste:
			if is_instance_valid(g) and g.is_inside_tree():
				_pruefen(g)


func _hinaus(g: GeometryInstance3D) -> void:
	if g.layers & BIT:
		g.layers &= ~BIT
		if _steht(g):
			main.netze._selbst(main.netze.teil_zu[g.get_instance_id()], false)  # Runde 210: sonst zeichnete es sich nach dem Lied doppelt, selbst und im großen Netz


## Steckt fest im großen Netz (netze.gd) und rührt sich also nicht
func _steht(g: GeometryInstance3D) -> bool:
	var t = main.netze.teil_zu.get(g.get_instance_id())
	return t != null and not t.lose


func gehoert(g: GeometryInstance3D) -> bool:
	if g.has_meta("im_saal"):   # Runde 219: eigene Haare, Sprung ins Publikum
		return true
	if not g.is_inside_tree() or g.layers & ~BIT & ~(1 << (main.funktionen.SPRECH_EBENE - 1)) == 0:
		return false   # Sprechblasen bleiben draußen
	if bogen != null and bogen.is_ancestor_of(g) or _bahn(g):
		return true
	if draussen.has(g) or main.local_player and main.local_player.is_ancestor_of(g):
		return false   # die eigene Figur stand immer vor der Bahn
	if main.mobile and main.funktionen.campmusik.taenzer.slice(HANDY_TANZ).any(func(f): return f.n.is_ancestor_of(g)):
		return false
	var b: AABB = g.global_transform * g.get_aabb()
	var fuss := _fuss(g, b.get_center())
	if maxf(b.size.x, b.size.z) > GROSS or _weg(fuss) > NAH or main.funktionen.bandsprung.im_weg(innen * fuss - MITTE):
		return false
	return (innen * fuss).x > VORN or main.players_node.is_ancestor_of(g)


## Wo die ganze Figur steht, zu der dieses Teil gehört: sie ist ganz da oder gar nicht
func _fuss(g: Node3D, mitte: Vector3) -> Vector3:
	var wo := mitte
	var n: Node = g
	while n is Node3D and n != main and (n as Node3D).global_position.distance_to(mitte) < 3.0:
		wo = (n as Node3D).global_position
		n = n.get_parent()
	return wo


func _weg(p: Vector3) -> float:
	var o := innen * p - MITTE
	return Vector2(o.x, o.z).length()


func _bahn(g: Node) -> bool:
	for b in main.funktionen.bandheld.bahnen.values():
		if is_instance_valid(b.n) and b.n.is_ancestor_of(g):
			return true
	return false


func selbsttest() -> Array:
	var f := []
	var cam := Camera3D.new()
	main.add_child(cam)
	var maske := cam.cull_mask
	start(cam, Environment.new())
	var da := func(n: Node) -> int:
		return n.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.layers & BIT).size()
	if da.call(main.sloth) == 0:
		f.append("bandsaal: Fritz fehlt")
	if main.local_player and da.call(main.local_player) > 0:
		f.append("bandsaal: die eigene Figur steht im Bild")
	for k in STADT:
		var n := main.find_child(k, true, false)
		if n and da.call(n) > 0:
			f.append("bandsaal: %s steht im Saal" % k)
	var alle: int = da.call(main)
	if alle > 1500:
		f.append("bandsaal: zu viel im Saal (%d)" % alle)
	var gast: Node3D = main._spawn_player(78)   # Runde 210: jemand kommt mitten im Lied von weit her dazu
	gast.global_position = main.dorf.anker_xf() * Vector3(-60, 0, 0)
	ende()
	start(cam, Environment.new())
	var weit: int = da.call(gast)
	gast.global_position = main.dorf.anker_xf() * Vector3(-4, 0, 3)
	for i in 40:
		tick(LEUTE_S)
	if weit != 0 or da.call(gast) == 0:
		f.append("bandsaal: wer dazukommt, ist unsichtbar (%d, %d)" % [weit, da.call(gast)])
	gast.get_parent().remove_child(gast)
	gast.queue_free()
	ende()
	saal.visible = false
	if cam.cull_mask != maske or not main.sun.visible or da.call(main) != saal.find_children("*", "MeshInstance3D", true, false).size():
		f.append("bandsaal: nach dem Lied ist nicht alles wie vorher (%d)" % da.call(main))
	cam.queue_free()
	return f
