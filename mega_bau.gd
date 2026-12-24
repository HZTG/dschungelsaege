extends Node
## Update 185: baut den Mega-Baum. kleid() zieht den besonderen Baum 0 an (immer, auf jedem Rechner),
## innen() baut Höhle, Böden, Wege und Etagen, sobald jemand in der Nähe ist. Modelle: art/mega.py, art/mega_innen.py

const M := preload("res://mega_masse.gd")
const AUSSEN := "res://models/mega.glb"
const INNEN := "res://models/mega_innen.glb"
const LETZTE := "res://models/letzte.glb"
const WASSER := """shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
varying vec3 p;
void vertex() { p = VERTEX; }
float h(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec2 q = floor(vec2((p.x + p.z) * 5.0, (p.y + (p.y > 0.6 ? TIME * 9.0 : TIME * 0.6)) * 1.6));
	float s = step(0.62, h(q));
	ALBEDO = mix(COLOR.rgb, vec3(1.0), s * 0.6);
	EMISSION = ALBEDO * 0.22;
}"""

var main: Node
var g: Node                  # spaet_mega.gd
var stock: Array = []        # je Etage ein Knoten, nur nah gezeigt
var teile := {}              # Name -> MeshInstance3D
var koerper := {}            # Name -> CollisionShape3D
var herz: Node3D
var herz_ziel := Vector3(0, 5.4, 0)


# ---------------------------------------------------------------- außen: immer da

static func _netz(main_: Node, glb: String, name_: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	mi.mesh = main_.glb_mesh(glb, name_)
	mi.set_meta("eigen", true)
	return mi


static func _fest(mi: MeshInstance3D, body: StaticBody3D) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(mi.mesh.get_faces())
	cs.shape = s
	cs.transform = mi.transform
	body.add_child(cs)
	return cs


## main._make_special: statt des alten Modells. Fest ist er erst nur als Säule, die echte Rinde kommt mit dem Inneren (aussen)
static func kleid(main_: Node, pivot: Node3D) -> void:
	for c in pivot.get_children():
		if c is MeshInstance3D:
			pivot.remove_child(c)
			c.queue_free()
	for t in ["MTStamm", "MTWurzeln", "MTRahmen", "MTAeste", "MTKrone", "MTRanken", "MTAdern", "MTAstloch", "MTWasser", "MTAstboden", "MTAstdeko", "MTWolken", "MTBlueten", "MTPflaster0", "MTPflaster1", "MTPflaster2", "MTKerbe"]:
		var mi := _netz(main_, AUSSEN, t)
		pivot.add_child(mi)
		if t in ["MTAdern", "MTWasser", "MTWolken", "MTAstdeko", "MTBlueten"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if t in ["MTAstdeko", "MTRanken"]:
			mi.visibility_range_end = 190.0
		mi.visible = not t in ["MTBlueten", "MTKerbe"]
	stoff(main_, pivot)


## Äußeres nach dem Stand: Kerbe, Blüten. Ist man nah, wird die Säule zur echten Rinde, durch die man hinein kann
func aussen(s: Dictionary, a: String) -> void:
	for i in 3:
		s.pivot.get_node("MTPflaster%d" % i).visible = g.weit("kerbe", i) < 1.0
	s.pivot.get_node("MTKerbe").visible = g.weit("kerbe", 0) + g.weit("kerbe", 1) + g.weit("kerbe", 2) > 0.0
	s.pivot.get_node("MTBlueten").visible = g.friedlich() and (g.s() == 8 or g._rest() < 0.08)
	if g.node == null or g.headless:
		return
	var body: StaticBody3D = null
	for c in s.node.get_children():
		if c is StaticBody3D:
			body = c
	if not body.has_meta("rinde"):
		body.set_meta("rinde", true)
		for c in body.get_children():
			c.queue_free()
		for t in ["MTStamm", "MTWurzeln", "MTRahmen", "MTAstboden", "MTPflaster0", "MTPflaster1", "MTPflaster2"]:
			_fest(s.pivot.get_node(t), body).name = t
	for i in 3:
		body.get_node("MTPflaster%d" % i).disabled = g.weit("kerbe", i) >= 1.0


## Der Stoff kommt aus zonen.gd, das gibt es beim ersten Bauen der Welt noch nicht
static func stoff(main_: Node, pivot: Node3D) -> void:
	if main_.zonen == null or main_.zonen.blick_stoff == null:
		return
	for mi in pivot.get_children():
		if mi is MeshInstance3D and mi.material_override == null:
			if mi.name == "MTWasser":
				var sm := ShaderMaterial.new()
				sm.shader = Shader.new()
				sm.shader.code = WASSER
				mi.material_override = sm
			else:
				mi.material_override = main_.zonen.blick_stoff


# ---------------------------------------------------------------- innen

func teil(name_: String, wohin: Node3D, pos := Vector3.ZERO, w := 0.0, glb := INNEN, key := "") -> MeshInstance3D:
	var mi: MeshInstance3D = g.teil_aus(glb, name_, pos, -deg_to_rad(w), wohin)
	mi.visibility_range_end = 0.0
	teile[key if key != "" else name_] = mi
	return mi


func fest(name_: String, meta := false) -> CollisionShape3D:
	var mi: MeshInstance3D = teile[name_]
	var sb := StaticBody3D.new()
	if meta:
		sb.set_meta("special_id", 0)
	mi.get_parent().add_child(sb)
	koerper[name_] = _fest(mi, sb)
	return koerper[name_]


func saeule(key: String, r: float, h: float, pos: Vector3, meta := true) -> void:
	koerper[key] = g.rohr(r, h, pos)
	if meta:
		koerper[key].get_parent().set_meta("special_id", 0)


## begehbarer Weg k von t0 bis t1, dazu ein Geländer
func weg(k: int, t0: float, t1: float, key: String) -> void:
	var n := maxi(3, int(absf(float(M.WEG[k][3])) * (t1 - t0) / 7.0))
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var c := PackedVector3Array()
	var rand := -1.0 if k < 2 else 1.0
	for i in n + 1:
		var t := lerpf(t0, t1, float(i) / n)
		a.append(M.auf_weg(k, t, -1.0) + Vector3(0, 0.02, 0))
		b.append(M.auf_weg(k, t, 1.0) + Vector3(0, 0.02, 0))
		c.append((a[-1] if k < 2 else b[-1]) + Vector3(0, 1.1, 0))
	koerper[key] = g.band(a, b)
	koerper[key + "G"] = g.band(a if rand < 0.0 else b, c)


## Laternen am äußeren Rand: so sieht man auch von weitem, dass der Weg hinter dem Stamm weitergeht
func _laternen() -> void:
	for n in 7:
		var t := (75.0 + 45.0 * n) / 360.0
		teil("MALaterne", g.node, M.auf_weg(2, t, 0.93), float(M.WEG[2][2]) + float(M.WEG[2][3]) * t, INNEN, "latw%d" % n)
	for w in [205.0, 245.0, 320.0, 355.0]:  # der Ring beim Ast-Wald, von der Treppe unten zur Treppe oben
		teil("MALaterne", g.node, M.P(w, 16.7, 84.0), w, INNEN, "latr%d" % int(w))
	for n in 8:
		var t := (n + 0.5) / 8.0
		teil("MALaterne", teile["MAStufe%d" % (n / 2)], M.auf_weg(3, t, 0.93), float(M.WEG[3][2]) + float(M.WEG[3][3]) * t, INNEN, "lats%d" % n)
	for k in teile:
		if k.begins_with("lat"):
			teile[k].scale = Vector3.ONE * 1.5


func zeig(name_: String, an: bool, auch_koerper := true) -> void:
	if teile.has(name_) and teile[name_].visible != an:
		teile[name_].visible = an
	if auch_koerper:
		sperr(name_, not an)


func sperr(name_: String, aus: bool) -> void:
	for k in [name_, name_ + "G"]:
		if koerper.has(k) and koerper[k].disabled != aus:
			koerper[k].disabled = aus


var ruhe: Node3D            # mega_ruhe.gd, nur wenn er gefällt ist

func bauen(ende: bool) -> void:
	stock = []
	teile = {}
	koerper = {}
	if ende:  # gefällt: Stumpf mit Wurzeln, dazu der Stamm, auf dem man laufen kann
		for t in ["MTWurzeln", "MTStumpf", "MTLieg0", "MTLieg1", "MTLiegDeko", "MTHaengebruecke"]:
			teil(t, g.node, Vector3.ZERO, 0.0, AUSSEN)
			if t != "MTLiegDeko":
				fest(t)
		ruhe = preload("res://mega_ruhe.gd").new()
		ruhe.g = g
		ruhe.bauen()
		return
	for e in 5:
		var n := Node3D.new()
		g.node.add_child(n)
		stock.append(n)
	# Etage 0
	for t in ["MIWand", "MIGang"]:  # reicht durch drei Etagen
		teil(t, g.node)
		fest(t)
	for t in ["MIBoden0", "MIRampe1", "MFassung"]:
		teil(t, stock[0])
	fest("MIBoden0")
	weg(0, 0.0, 1.0, "W0")
	for i in 5:
		var w := 36.0 + 72.0 * i
		teil("MKaefigOben", stock[0], Vector3.ZERO, w, INNEN, "oben%d" % i)
		teil("MKaefigMitte", stock[0], Vector3.ZERO, w, INNEN, "mitte%d" % i)
		teil("MKaefigStumpf", stock[0], Vector3.ZERO, w, INNEN, "stumpf%d" % i)
		saeule("mitte%d" % i, 1.05, 4.0, M.P(w, 7.45))
		var x := -2.4 + 1.2 * i
		teil("MRiegel", stock[0], M.P(0, 15.2) + M.quer(0) * x, 180.0 * (i % 2), INNEN, "riegel%d" % i)
		saeule("riegel%d" % i, 0.62, 8.0, M.P(0, 15.2) + M.quer(0) * x)
		if ResourceLoader.exists("res://models/megawurzel.glb"):  # Herzsplitter von megawelt186
			var a := deg_to_rad(26.0 + 32.0 * i)
			teil("Splitter%d" % i, stock[0], M.P(0, 18.6) + M.quer(0) * (-cos(a) * 4.2) + Vector3(0, 1.6 + 7.2 * pow(sin(a), 0.8), 0), 0.0, "res://models/megawurzel.glb")
			teile["Splitter%d" % i].scale = Vector3.ONE * 1.3
	# Etage 1
	for t in ["MIBoden1", "MIRampe2", "MHarzdeko", "MFass", "MRinne0", "MRinne1", "MRinne2", "MRinne3"]:
		teil(t, stock[1])
	teil("MFassHarz", stock[1], M.P(5, 5.6, 26.2))
	teil("KeilKiste", stock[1], g.KISTE, 335.0 + 180.0, LETZTE)
	fest("MIBoden1")
	weg(1, 0.0, 1.0, "W1")
	g.rohr(1.35, 1.7, M.P(5, 5.6, 26))
	g.kiste(Vector3(1.8, 1.2, 1.3), g.KISTE + Vector3(0, 0.6, 0), null, Vector3(0, -deg_to_rad(335.0), 0))
	for i in 4:
		var w: float = M.SPALT[i]
		teil("MRiss", stock[1], M.P(w, 10.35, 26), w + 180.0, INNEN, "riss%d" % i)
		teil("MKeil", stock[1], M.P(w, 9.0, 27.6), w + 180.0, LETZTE, "keil%d" % i)
		koerper["riss%d" % i] = g.kiste(Vector3(2.0, 4.4, 1.0), M.P(w, 10.5, 28.2), null, Vector3(0, -deg_to_rad(w), 0))
		koerper["riss%d" % i].get_parent().set_meta("special_id", 0)
	for i in 3:
		var p: Vector3 = g.teil_ort("bernstein", i)
		var w: float = rad_to_deg(atan2(p.x, -p.z))
		teil("MBernstein%d" % i, stock[1], p, w - 90.0)
		koerper["MBernstein%d" % i] = g.kiste(Vector3(3.7, 3.4, 2.0), p + Vector3(0, 1.5, 0), null, Vector3(0, -deg_to_rad(w - 90.0), 0))
		koerper["MBernstein%d" % i].get_parent().set_meta("special_id", 0)
	# Etage 2
	for t in ["MIBoden2", "MStadt", "MBalkenlager", "MAPfad3"]:
		teil(t, stock[2] if t != "MAPfad3" else g.node)
	fest("MIBoden2")
	fest("MStadt")
	g.kiste(Vector3(1.7, 0.7, 2.6), M.P(225, 5.2, 52.3), null, Vector3(0, -deg_to_rad(225.0), 0))
	weg(2, 0.0, 10.0 / 360.0, "W2a")
	weg(2, 58.0 / 360.0, 1.0, "W2b")
	for i in 4:
		teil("MABruecke%d" % i, g.node)
		weg(2, (10.0 + 12.0 * i) / 360.0, (22.0 + 12.0 * i) / 360.0, "MABruecke%d" % i)
	teil("MLoch", stock[2])
	# Etage 3
	for t in ["MARing3", "MStufenbank"]:
		teil(t, g.node, Vector3(0, -0.06, 0))  # sonst flackert das Holz mit dem Moos vom Riesenast
	fest("MARing3")
	for i in 10:
		teil("MBaum%d" % (i % 3), stock[3], M.auf_ast(i), i * 73.0, INNEN, "baum%d" % i)
		teil("MBaumStumpf", stock[3], M.auf_ast(i), i * 40.0, INNEN, "bstumpf%d" % i)
		saeule("baum%d" % i, 0.62, 6.0, M.auf_ast(i))
		teil("MRundholz", stock[3], M.P(56.0, 13.6 - 0.75 * (i % 3), 84.0 + 0.6 * (i / 3)), 56.0, INNEN, "holz%d" % i)
	for i in 4:
		teil("MAStufe%d" % i, g.node)
		weg(3, i / 4.0, (i + 1) / 4.0, "MAStufe%d" % i)
	_laternen()
	# Etage 4
	teil("MADeck4", g.node)
	fest("MADeck4")
	for i in 3:
		var w: float = g.AST_W[i]
		var dreh := Node3D.new()
		dreh.position = M.P(w, 8.6, 120.6)
		dreh.rotation.y = -deg_to_rad(w)
		stock[4].add_child(dreh)
		var a: MeshInstance3D = g.teil_aus(LETZTE, "MAst", Vector3.ZERO, 0.0, dreh)
		a.visibility_range_end = 0.0
		teile["ast%d" % i] = dreh
		teil("MAstStumpf", stock[4], M.P(w, 8.3, 120.6), w, LETZTE, "aststumpf%d" % i)
		saeule("ast%d" % i, 1.1, 3.4, M.P(w, 10.2, 118))
	teil("MHoehle", stock[4], M.P(310, 9.5, 118), 310.0, LETZTE)
	teil("MBorke", stock[4], M.P(310, 9.5, 118), 310.0, LETZTE)
	for t in ["MTWolkenmeer", "MTCampblick"]:
		teil(t, g.node, Vector3.ZERO, 0.0, AUSSEN)
		teile[t].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		teile[t].material_override = klar_stoff()
	teile.MTCampblick.position = M.P(0, 205, 99)
	for e in 5:
		teil("MHeim%d" % e, stock[e])
	# Harz-Herz
	herz = teil("MHerz", g.node, Vector3(0, 5.4, 0))
	herz.scale = Vector3.ONE * 1.4
	g.licht(Vector3.ZERO, Color(1.0, 0.72, 0.35), 20.0, 2.6, true, herz)
	for t in [[M.P(150, 5, 12), Color(1.0, 0.8, 0.6), 22.0, 1.7, 0], [M.P(20, 6, 3.2), Color(0.7, 1.0, 0.9), 12.0, 1.0, 0], [Vector3(0, 36, 0), Color(1.0, 0.72, 0.36), 22.0, 2.4, 1], [Vector3(0, 60.5, 0), Color(1.0, 0.86, 0.66), 24.0, 2.6, 2], [Vector3(0, 71, 0), Color(1.0, 0.8, 0.6), 14.0, 1.5, 2]]:
		g.licht(t[0], t[1], t[2], t[3], true, stock[t[4]])
	# Aufzug-Halte
	for t in ["MASteg1", "MASteg2", "MASteg3", "MASteg4", "MAWinde"]:
		teil(t, g.node)
		fest(t)
	# Fällen
	teil("MRiesensaege", g.node, M.P(263, 13.5, 3.2), 263.0 + 180.0)
	for i in 3:
		teil("MKeil", g.node, Vector3.ZERO, g.SPALT_W[i], LETZTE, "faellkeil%d" % i)
		teile["faellkeil%d" % i].scale = Vector3.ONE * 1.6


## der liegende Stamm (mega_fall.gd: erst wenn er aufschlägt)
func liegt(an: bool) -> void:
	for t in ["MTLieg0", "MTLieg1", "MTLiegDeko", "MTHaengebruecke"]:
		zeig(t, an)
	ruhe.an(an)


## wie blick_stoff, aber ohne Dunst: Wolkenmeer und Camp sind weit weg und sollen trotzdem leuchten
func klar_stoff() -> ShaderMaterial:
	var m: ShaderMaterial = main.zonen.blick_stoff.duplicate()
	m.shader = m.shader.duplicate()
	m.shader.code = m.shader.code.replace("render_mode ", "render_mode fog_disabled, ")
	return m


## Das Harz-Herz steigt mit dem Team von Etage zu Etage
func herz_ort(st: int, p: int) -> void:
	var e := clampi(st - 1, 0, 4)
	herz_ziel = [Vector3(0, 5.4 if p < 2 else 9.0, 0), Vector3(0, 32.0, 0), Vector3(0, 58.0, 0), M.P(240, 15.5, 90), M.P(310, 13.0, 124)][e]


func nah(delta: float, uhr: float) -> void:
	herz.position = herz.position.move_toward(herz_ziel + Vector3(0, 0.35 * sin(uhr * 1.3), 0), delta * maxf(0.6, herz.position.distance_to(herz_ziel) * 0.8))
	herz.rotation.y = uhr * 0.5
	herz.scale = Vector3.ONE * (1.4 + 0.07 * maxf(0.0, sin(uhr * 4.2)))


## nur die Etagen in der Nähe zeichnen (kam = Kamera, lokal zum Baum)
func sicht(kam: Vector3) -> void:
	var weit := Vector2(kam.x, kam.z).length()
	for e in 5:
		var h: float = kam.y - M.ETAGE[e]
		var nah: bool = weit < 75.0 and h > -30.0 and h < 34.0 if e < 3 else h > -60.0 and h < 70.0 and weit < 160.0
		if stock[e].visible != nah:
			stock[e].visible = nah
	var hoch := kam.y > 80.0
	for t in ["MTWolkenmeer", "MTCampblick"]:
		teile[t].visible = hoch
