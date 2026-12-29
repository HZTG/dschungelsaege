extends "res://zielmodul.gd"
## Runde 215 Hinter dem Schrank: das Sockenland. Alles, was im Camp verloren geht, fällt durch die Dielen hierher.
## Die Maulwürfe glauben fest, SIE wohnen oben und wir wohnen in ihrem Keller. König Schorsch sammelt einzelne Socken und sucht den zweiten.
## Jeden Camp-Tag liegt für jeden Spieler eine neue Socke in einer der Höhlen versteckt, der König gibt ein kleines Rätsel dazu.
## Sechs Paare = der Sockenthron fürs Haus, zwölf Paare = Ehrenmaulwurf. Danach gibt es weiter jeden Tag eine Socke, nur zum Spaß.
## Gebaut wird erst, wenn man hineinklettert (wie kopfhoehle.gd). Die Höhle rechnet raum() aus Kreisen und Gängen, ohne Modell-Datei.
## Stand: main.prog.stube[Name] {sk: gefundene Socken, st: Tag der letzten} (stubenwerk.gd)

const GLB := "haus215"
const TIEF := -2600.0
const START := Vector3(0, 0.1, 15.0)
const PAARE := 12
const THRON := 6
const LOHN := 2.0
const RUHE_KITZEL := 12000
## Kreise [x, z, Halbmesser] und Gänge [von, nach, Halbmesser] (Raum-Koordinaten)
const KREISE := [[0.0, 15.0, 3.0], [0.0, 0.0, 8.6], [-20.0, -5.0, 7.4], [18.0, -5.0, 6.6], [1.0, -20.0, 5.8], [-13.5, -20.5, 2.9]]
const GAENGE := [[[0.0, 15.0], [0.0, 6.0], 1.5], [[-6.0, -1.0], [-15.0, -4.0], 1.45], [[6.0, -1.0], [13.0, -4.0], 1.45], [[0.0, -6.0], [2.5, -11.0], 1.4], [[2.5, -11.0], [1.0, -16.0], 1.4],
	[[17.0, -10.0], [12.0, -17.0], 1.3], [[12.0, -17.0], [5.0, -20.0], 1.3], [[-4.0, -20.0], [-12.0, -20.5], 0.95]]
const SCHRITT := 0.8
const RAND := 1.5                   # so breit ist die Wand, in der Boden und Decke zusammenlaufen
const BUNT := [Color(0.85, 0.22, 0.2), Color(0.2, 0.45, 0.8), Color(1.0, 0.78, 0.2), Color(0.35, 0.68, 0.3), Color(0.55, 0.32, 0.72), Color(1.0, 0.55, 0.7), Color(0.98, 0.52, 0.15), Color(0.15, 0.68, 0.66),
	Color(0.95, 0.93, 0.88), Color(0.3, 0.3, 0.36), Color(0.5, 0.75, 0.95), Color(0.48, 0.1, 0.16)]
const SORTE := ["Knallrot", "Blau", "Sonnengelb", "Froschgrün", "Lila", "Rosa", "Orange", "Türkis", "Fast noch weiß", "Früher mal weiß", "Himmelblau", "Weinrot"]
## [Ort, Rätsel vom König]
const ORTE := [[Vector3(-16.4, 0, -9.0), "Sie liegt dort, wo man mit Bäumen Suppe essen könnte."], [Vector3(-24.5, 0, -2.2), "Sie liegt ganz hinten im Wald, der beim Umfallen klimpert."], [Vector3(-20.5, 0, 0.6), "Sie versteckt sich zwischen Gabeln. Pass auf deine Zehen auf."],
	[Vector3(21.6, 0, -8.4), "Sie liegt dort, wo die Decke kichert."], [Vector3(15.0, 0, -1.4), "Sie liegt unter einer Wurzel mit Klingel."], [Vector3(20.0, 0, -0.8), "Der Professor steht fast darauf. Sag es ihm nicht."],
	[Vector3(4.6, 0, -22.6), "Sie liegt dort, wo es nach Erdkaffee riecht."], [Vector3(-2.4, 0, -23.4), "Sie wartet hinter der Kaffeetante."], [Vector3(-13.6, 0, -18.6), "Sie liegt in der kleinsten Kammer, bei der kleinsten Tür."],
	[Vector3(5.6, 0, 4.6), "Sie liegt so nah, dass ich sie riechen kann."], [Vector3(-5.4, 0, 5.0), "Sie liegt in meinem eigenen Saal. Peinlich."], [Vector3(11.6, 0, -16.6), "Sie liegt auf dem Weg, den keiner geht, weil er einen Knick hat."]]
## [Ort, Blick, Kopfbedeckung, Name, Sätze]
const LEUTE := [
	[Vector3(0, 0, -5.4), 0.0, "MwKrone", "König Schorsch", []],
	[Vector3(-18.4, 0, -4.2), -0.7, "MwHelm", "Buddel", ["Das ist mein Löffelwald. Den habe ich aus einem einzigen Teelöffel gezogen!", "Gabeln wachsen schneller, aber sie pieksen beim Umarmen.", "Letzte Woche fiel ein Messer herunter. Wir nennen es: die Palme.", "Ernte ist, wenn einer niest. Dann klimpert alles."]],
	[Vector3(17.6, 0, -6.4), 0.5, "", "Professor Grab", ["Über uns ist nichts. Das ist erforscht. Manchmal trampelt das Nichts.", "Du kommst aus dem Keller? Wie ist das Wetter da unten, also da oben, also ... Moment.", "Zieh an einer Wurzel. Wir messen dann, wie laut der Himmel lacht.", "Die Erde ist rund und schmeckt nach Regenwurm. Beides selbst geprüft."]],
	[Vector3(2.8, 0, -21.6), 0.35, "MwHaube", "Tante Gerda", ["Setz dich! Der Erdkaffee ist frisch. Von dieser Woche. Glaube ich.", "Bei euch im Keller soll es ja so hell sein. Furchtbar! Wie schlaft ihr denn da?", "Der König hat zwölf Füße. Nein, zwei. Aber Socken für zwölf!", "Hinten in der kleinen Kammer wohnt jemand. Den kenne ich nur vom Klopfen."]]]
const KOENIG := ["Willkommen! Du kommst aus unserem Keller, oder? Ihr werft uns immer so schöne Sachen hoch. Also herunter. Egal.", "Alles, was bei euch verschwindet, liegt bei mir. Außer Dienstag. Der ist auch bei uns weg."]
const FERTIG := "Für heute ist gesucht. Morgen fällt bestimmt wieder eine herunter!"
const HIMMEL := ["Hihihi! Wer kitzelt da meinen Fuß?", "Huch! Ole, lass das!", "Der Baum hat gerade gelacht. Ich schwöre es!", "Nicht da! Haha! Nicht da!", "Mein Bart! Irgendwas zieht an meinem Bart!"]
const MINI := ["Besetzt!", "Hier wohnen wir. Ganz oben. Unter uns wohnen die Maulwürfe.", "Klopf nicht so laut. Hinter unserem Schrank wohnt auch noch wer.", "Wir haben zurückgeklopft. Bei denen heißt es auch: Besetzt!", "Na gut, komm rein. Oh. Passt nicht. Schade!"]
const REGEN := [["Socke", "Es regnet wieder Socken! Nehmt die Schirme rein!"], ["Murks2", "Vorsicht, Löffel von oben!"], ["Murks0", "Eine Ente! Schon wieder eine Ente!"], ["Murks1", "Kartoffelhagel!"]]

var innen_: Node3D                   # nur da, solange ich unten bin
var leute: Array = []
var socke: Node3D
var socke_i := -1
var leine: Array = []
var wurzeln: Array = []
var von_i := -1                      # durch welches Haus ich gekommen bin
var zuletzt := {}                    # Figur -> letzter Satz
var ruhe_ms := 0
var fern_alt := 0.0
var oben_alt := false
var regen_t := 9.0
var kicher_t := 3.0
var stand_ := ""


static func ort() -> Vector3:
	return Vector3(4000.0, 0, TIEF)


static func innen(p: Vector3) -> bool:
	return p.x > 3900.0 and absf(p.z - TIEF) < 60.0


func offen() -> bool:
	return fk.stubenwerk.offen()


func anzahl(nm: String) -> int:
	return int(fk.stubenwerk.d_von(nm).get("sk", 0))


## Wo liegt heute die Socke dieses Spielers? Alle Rechner kommen auf dasselbe
static func heute_ort(nm: String, t: int) -> int:
	return posmod(nm.hash() / 7 + t * 5 + t / 12, ORTE.size())


func gesucht(nm: String) -> bool:
	return int(fk.stubenwerk.d_von(nm).get("st", -1)) != fk.stubenwerk.tag()


# ---------------------------------------------------------------- Die Höhle

## Abstand zur Wand: negativ = im Raum
static func raum(p: Vector2) -> float:
	var d := 99.0
	for k in KREISE:
		d = minf(d, p.distance_to(Vector2(k[0], k[1])) - k[2])
	for g in GAENGE:
		var a := Vector2(g[0][0], g[0][1])
		var b := Vector2(g[1][0], g[1][1])
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - g[2])
	return d + 0.22 * sin(p.x * 1.7 + p.y * 0.6) * cos(p.y * 1.3 - p.x * 0.5)


## [Boden, Decke] an einer Stelle
static func hoehen(p: Vector2) -> Vector2:
	var d := raum(p)
	var w := smoothstep(0.0, RAND, d)
	var hoch := 2.75 + minf(2.4, maxf(0.0, -d - 0.9) * 0.62) + 0.16 * sin(p.x * 2.1) * sin(p.y * 1.9)
	return Vector2(lerpf(0.0, 1.5, w), lerpf(hoch, 1.5, w))


func _netz() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := -30.0
	var z0 := -29.0
	var nx := 72
	var nz := 62
	var h := PackedVector2Array()
	var d := PackedFloat32Array()
	for j in nz + 1:
		for i in nx + 1:
			var p := Vector2(x0 + i * SCHRITT, z0 + j * SCHRITT)
			h.append(hoehen(p))
			d.append(raum(p))
	for j in nz:
		for i in nx:
			var e := [j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i]
			if e.all(func(q): return d[q] > RAND):
				continue
			var tiefe: float = (d[e[0]] + d[e[2]]) * 0.5
			var fleck := 0.9 + 0.2 * float(hash(Vector2i(i, j)) % 100) / 100.0
			for oben in [false, true]:
				var c := Color(0.36, 0.25, 0.19) if oben else Color(0.62, 0.45, 0.31)
				if tiefe > 0.0:
					c = c.lerp(Color(0.5, 0.33, 0.42), 0.55)     # lila Lehm an den Wänden
				elif not oben and tiefe < -1.6:                 # Flickenteppich aus verlorenen Decken
					var fl := hash(Vector2i(i / 2, j / 2) + Vector2i(7, 3))
					if fl % 5 != 0:
						c = c.lerp(BUNT[fl % 9], 0.5 if (i + j) % 2 == 0 else 0.38)
				c = Color(c.r * fleck, c.g * fleck, c.b * fleck)
				var v := []
				for q in 4:
					var ix: int = i + (1 if q in [1, 2] else 0)
					var iz: int = j + (1 if q > 1 else 0)
					v.append(Vector3(x0 + ix * SCHRITT, h[e[q]].y if oben else h[e[q]].x, z0 + iz * SCHRITT))
				for q in ([0, 2, 1, 0, 3, 2] if oben else [0, 1, 2, 0, 2, 3]):
					st.set_color(c)
					st.set_smooth_group(-1)
					st.add_vertex(v[q])
	st.generate_normals()
	return st.commit()


func _bauen_innen() -> void:
	innen_ = Node3D.new()
	innen_.name = "Sockenland"
	main.add_child(innen_)
	innen_.global_position = ort()
	leute = []
	leine = []
	wurzeln = []
	var stoff: ShaderMaterial = main.zonen.blick_stoff.duplicate()
	stoff.set_shader_parameter("tag", 0.2)
	var netz := MeshInstance3D.new()
	netz.name = "Hoehle"
	netz.mesh = _netz()
	netz.material_override = stoff
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	innen_.add_child(netz)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var form: ConcavePolygonShape3D = netz.mesh.create_trimesh_shape()
	form.backface_collision = true
	cs.shape = form
	sb.add_child(cs)
	innen_.add_child(sb)
	# Saal: Sockenberg mit Thron, Leine mit den gefundenen Paaren
	_teil("Sockenberg", Vector3(-4.8, 0, -4.4), 0.4, 1.2)
	_teil("Sockenberg", Vector3(5.0, 0, -4.8), 1.9, 0.9)
	_teil("Ein_sockenthron", Vector3(0, 0, -6.5), PI)
	_teil("UWeiser", Vector3(-1.9, 0, 8.4), PI)
	fk.schild(innen_, "Oben: hier. Unten: ihr.", Vector3(-1.95, 1.25, 8.26), 26, Color(0.25, 0.14, 0.05), PI).pixel_size = 0.0035
	for s in [[-23.0, -8.0, 0], [-17.6, -0.6, 1], [-24.4, -5.6, 1], [-14.6, -7.4, 0], [-21.0, -10.4, 1], [-21.6, -3.4, 0], [-16.0, -11.0, 1], [-26.0, -4.4, 0]]:
		_teil(["Loeffelbaum", "Gabelbaum"][s[2]], Vector3(s[0], 0, s[1]), s[0] * 1.7, 1.05 + 0.25 * sin(s[0]))
		_form(CylinderShape3D.new(), 0.22, 2.4, Vector3(s[0], 1.2, s[1]))
	# Kleinkram ohne Kollision: junge Bestecke, Sockenhaufen am Rand
	for s in [[-19.2, -8.6, 0.55], [-22.4, -6.4, 0.7], [-25.2, -7.4, 0.5], [-18.6, -3.0, 0.45], [-15.4, -9.2, 0.6], [-22.9, -0.9, 0.6], [-19.6, -11.6, 0.75], [-6.9, 3.6, 0.5], [7.4, -2.6, 0.45], [3.9, -22.6, 0.6]]:
		_teil("Loeffelbaum" if s[2] > 0.55 else "Gabelbaum", Vector3(s[0], 0, s[1]), s[1] * 2.3, s[2])
	for s in [[-6.6, 3.0, 0.42], [6.9, 4.4, 0.5], [2.6, -7.3, 0.36], [-2.9, -7.4, 0.42], [-1.9, 16.4, 0.3], [22.0, -6.8, 0.45], [14.6, -7.0, 0.3], [5.4, -21.4, 0.4], [-14.9, -19.0, 0.2]]:
		_teil("Sockenberg", Vector3(s[0], 0, s[1]), s[0], s[2])
	for s in [[-2.9, 12.8], [2.4, 16.6], [7.0, 2.6], [-7.2, 1.2], [-26.0, -1.6], [-18.0, -11.8], [22.6, -4.0], [13.4, -8.2], [-3.6, -18.0], [5.8, -18.4], [-15.2, -21.8], [9.0, -18.6], [-10.6, -2.8], [10.0, -2.0]]:
		var pilz := _teil("Leuchtpilz", Vector3(s[0], 0, s[1]), s[0], 1.3 + 0.4 * sin(s[1]))
		for q in pilz.mesh.get_surface_count():
			if str(pilz.mesh.surface_get_material(q).resource_name).begins_with("Lamp"):
				var licht := StandardMaterial3D.new()
				licht.albedo_color = BUNT[[7, 2, 5, 10][absi(int(s[0])) % 4]]
				licht.emission_enabled = true
				licht.emission = licht.albedo_color
				licht.emission_energy_multiplier = 0.45
				pilz.set_surface_override_material(q, licht)
	# Wäscheleinen mit Fundsocken in den anderen Höhlen
	for z in [[Vector3(-25.0, 2.9, -8.0), Vector3(-15.0, 2.9, -8.6)], [Vector3(14.2, 2.8, -1.8), Vector3(21.6, 2.8, -1.8)], [Vector3(-2.6, 2.6, -22.8), Vector3(5.2, 2.6, -22.8)]]:
		_schnur(z[0], z[1])
		for q in 6:
			var u := (q + 0.7) / 6.4
			_socke(z[0].lerp(z[1], u), hash(Vector2(q, z[0].x)) % PAARE, 1.5).rotation.y = u * 3.0
	for s in [[15.4, -4.0], [18.8, -8.2], [21.2, -3.2]]:
		var w := _teil("Kitzelwurzel", Vector3(s[0], hoehen(Vector2(s[0], s[1])).y + 0.15, s[1]), s[0])
		w.scale = Vector3.ONE * 1.25
		wurzeln.append(w)
	_teil("UTisch", Vector3(1.7, 0, -20.4), 0.3)
	_teil("Knopffass", Vector3(-1.4, 0, -19.4), 0.0)
	_form(CylinderShape3D.new(), 0.45, 1.0, Vector3(-1.4, 0.5, -19.4))
	var mini_: MeshInstance3D = fk.teil(innen_, "einrichtung", "Ein_schrank", Vector3(-15.4, 0, -21.0), -1.9, 0.42)
	mini_.name = "Mini"
	for l in [[Vector3(0, 3.4, 0), Color(1.0, 0.82, 0.55), 12.0, 2.6], [Vector3(0, 2.2, 13), Color(0.5, 1.0, 0.85), 7.0, 1.8], [Vector3(-20, 3.2, -5), Color(0.75, 0.88, 1.0), 11.0, 2.4], [Vector3(18, 3.0, -5), Color(1.0, 0.7, 0.85), 10.0, 2.2],
			[Vector3(1.4, 2.6, -20), Color(1.0, 0.76, 0.45), 9.0, 2.4], [Vector3(-13.5, 1.9, -20), Color(0.5, 1.0, 0.85), 5.0, 1.8]]:
		var li := OmniLight3D.new()
		li.position = l[0]
		li.light_color = l[1]
		li.omni_range = l[2]
		li.light_energy = l[3]
		li.light_specular = 0.0
		innen_.add_child(li)
	for e in LEUTE:
		var hoch := 0.62 if e[2] == "MwKrone" else 0.0
		var m := maulwurf(innen_, e[0] + Vector3(0, hoch, -0.75 if hoch > 0.0 else 0.0), e[1] + PI, e[2], 1.25 if hoch > 0.0 else 1.1)
		m["blase"] = fk.blase(m.n, 1.35)
		leute.append(m)
		_form(CylinderShape3D.new(), 0.4, 1.4, e[0] + Vector3(0, 0.7, 0))
	socke_i = -1
	stand_ = ""


func _teil(nm: String, p: Vector3, ry := 0.0, sk := 1.0) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(innen_, GLB, nm, p, ry, sk)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _form(f: CylinderShape3D, r: float, h: float, p: Vector3) -> void:
	f.radius = r
	f.height = h
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = f
	sb.add_child(cs)
	sb.position = p
	innen_.add_child(sb)


## Eine Socke in der Farbe des Paares i
func _socke(p: Vector3, i: int, sk := 1.0) -> MeshInstance3D:
	var mi := _teil("Socke", p, 0.0, sk)
	for s in mi.mesh.get_surface_count():
		var nm := str(mi.mesh.surface_get_material(s).resource_name)
		mi.set_surface_override_material(s, fk.mat(BUNT[i % PAARE] if nm.begins_with("F1") else BUNT[(i * 5 + 8) % PAARE]))
	return mi


## Maulwurf aus vier Teilen, Blick nach -Z. Auch Murkel im Haus (stubenwerk.gd)
func maulwurf(eltern: Node3D, p: Vector3, ry: float, hut: String, sk := 1.0) -> Dictionary:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = ry
	n.scale = Vector3.ONE * sk
	n.set_meta("darf_rein", true)
	eltern.add_child(n)
	var k: MeshInstance3D = fk.teil(n, GLB, "MwKoerper", Vector3.ZERO)
	var kopf_: MeshInstance3D = fk.teil(n, GLB, "MwKopf", Vector3(0, 0.62, 0))
	if hut != "":
		fk.teil(kopf_, GLB, hut, Vector3(0, 0.28, 0))
	if hut == "MwHelm" or hut == "MwHaube":
		fk.teil(k, GLB, "MwSchuerze", Vector3.ZERO)
	var l: MeshInstance3D = fk.teil(n, GLB, "MwArm", Vector3(-0.27, 0.55, -0.06))
	var r: MeshInstance3D = fk.teil(n, GLB, "MwArm", Vector3(0.27, 0.55, -0.06))
	for m in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 60.0
	return {"n": n, "k": k, "kopf": kopf_, "arm_l": l, "arm_r": r}


func maul_atmet(m: Dictionary, t: float) -> void:
	m.k.scale = Vector3(1.0 + sin(t * 2.0) * 0.015, 1.0 - sin(t * 2.0) * 0.015, 1.0)
	m.kopf.rotation = Vector3(sin(t * 1.1) * 0.06, sin(t * 0.7) * 0.22, 0)
	m.arm_l.rotation.x = sin(t * 1.6) * 0.12


# ---------------------------------------------------------------- Hinein und hinaus

func hinein(i: int) -> void:
	von_i = i
	await get_tree().create_timer(0.8).timeout
	main._fade(func():
		main.play_sfx("huiii", null, -8.0, 0.7)
		main.teleport_to(ort() + START)
		main.local_player.yaw = 0.0
		main.show_banner("SOCKENLAND", "Hier landet alles, was oben verschwindet"))


func raus() -> void:
	main.play_sfx("creak", null, -4.0, 1.1)
	main._fade(func():
		var h: Node = main.haus
		var i: int = von_i if von_i >= 0 and von_i < h.grund.size() and int(h.grund[von_i].st) >= 2 else -1
		if i < 0:
			main.teleport_to(Vector3(main.CENTER.x, 0.2, main.CENTER.z + 6.0))
			return
		main.teleport_to(h._welt(i, h.HAUS_POS + Vector3(0.0, h.BODEN[int(h.grund[i].st)] + 0.1, -h.INNEN[int(h.grund[i].st)] + 0.7)))
		main.local_player.yaw = (h.grund[i].haus as Node3D).global_rotation.y + PI)


func _process(delta: float) -> void:
	var lp = main.local_player if main else null
	if headless or main == null or not main.in_game or lp == null or not is_instance_valid(lp):
		return
	var hier := innen(lp.global_position)
	if hier and innen_ == null:
		_bauen_innen()
		fern_alt = lp.cam.far
	elif not hier and innen_ != null:
		innen_.queue_free()
		innen_ = null
		lp.cam.far = fern_alt
		if oben_alt:
			oben_alt = false
			lp.sicht_oben(true)
	if innen_ == null:
		return
	lp.cam.far = 80.0
	if lp.mob:
		oben_alt = true
		lp.sicht_oben(false)
	_bild(delta, lp)


func _bild(delta: float, lp) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var ich: String = fk.ich()
	var s := "%d|%s|%d" % [anzahl(ich), gesucht(ich), fk.stubenwerk.tag()]
	if s != stand_:
		stand_ = s
		_leine(ich)
	for i in leute.size():
		var m: Dictionary = leute[i]
		maul_atmet(m, t + i * 2.0)
		if m.blase.visible:
			m.arm_r.rotation.x = -1.2 + sin(t * 7.0) * 0.4
			if t > float(m.get("bis", 0.0)):
				m.blase.visible = false
		else:
			m.arm_r.rotation.x = sin(t * 1.6 + 1.0) * 0.12
	for w in wurzeln:
		w.rotation.z = sin(t * 0.9 + w.position.x) * 0.05 + sin(t * 22.0) * 0.2 * clampf(float(w.get_meta("kitzel", 0.0)) - t, 0.0, 1.0)
	if socke and is_instance_valid(socke):
		socke.rotation.z = 1.35 + sin(t * 6.0) * 0.12 * clampf(sin(t * 0.8), 0.0, 1.0)
		kicher_t -= delta
		var weit: float = lp.global_position.distance_to(socke.global_position)
		if kicher_t < 0.0 and weit < 7.0:      # wärmer, wärmer: die Socke kichert, je näher desto öfter
			kicher_t = 0.9 + weit * 0.45
			main.play_sfx("kicher", socke.global_position, -10.0, 1.8)
	regen_t -= delta
	if regen_t < 0.0:
		regen_t = randf_range(22.0, 38.0)
		_regen(randi() % REGEN.size())


## Es fällt wieder etwas durch die Decke auf den Sockenberg
func _regen(i: int) -> void:
	var p := Vector3(-4.8, 5.0, -4.4)
	var d := _socke(p, randi(), 1.6) if i == 0 else _teil(REGEN[i][0], p, 0.0, 2.2)
	var tw := d.create_tween()
	tw.tween_property(d, "position:y", 1.55, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(d, "rotation:x", 5.0, 0.7)
	tw.tween_callback(func(): main.play_sfx("plumps", ort() + p + Vector3(0, -3.4, 0), -6.0, 1.3))
	tw.tween_property(d, "position:y", 1.95, 0.15)
	tw.tween_property(d, "position:y", 1.5, 0.15)
	tw.tween_interval(12.0)
	tw.tween_property(d, "scale", Vector3.ONE * 0.02, 0.4)
	tw.tween_callback(d.queue_free)
	_sag(0, tr(REGEN[i][1]), 3.5)


func _schnur(a: Vector3, b: Vector3) -> MeshInstance3D:
	var seil := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(a.distance_to(b), 0.02, 0.02)
	seil.mesh = bm
	seil.material_override = fk.mat(Color(0.9, 0.85, 0.7))
	seil.position = (a + b) * 0.5
	seil.rotation.y = -atan2(b.z - a.z, b.x - a.x)
	innen_.add_child(seil)
	return seil


## Die Leine im Saal zeigt meine Paare, und meine Socke von heute liegt in ihrem Versteck
func _leine(ich: String) -> void:
	for n in leine:
		n.queue_free()
	leine = []
	if socke and is_instance_valid(socke):
		socke.queue_free()
	socke = null
	var a := Vector3(-7.4, 2.6, 2.2)
	var b := Vector3(7.4, 2.6, 2.2)
	leine.append(_schnur(a, b))
	for i in mini(anzahl(ich), PAARE):
		for z in 2:
			var s := _socke(a.lerp(b, (i + 0.5) / PAARE) + Vector3(-0.13 + z * 0.26, 0, 0), i)
			s.rotation.y = PI * 0.5
			leine.append(s)
	if gesucht(ich):
		var o: Vector3 = ORTE[heute_ort(ich, fk.stubenwerk.tag())][0]
		socke = _socke(o + Vector3(0, 0.12, 0), anzahl(ich), 1.5)
		socke.rotation = Vector3(0, 0.6, 1.35)


func _sag(i: int, text: String, sek := 0.0) -> void:
	if i >= leute.size():
		return
	leute[i].blase.text = text
	leute[i].blase.visible = true
	leute[i]["bis"] = Time.get_ticks_msec() * 0.001 + (sek if sek > 0.0 else 3.0 + text.length() * 0.05)
	main.play_sfx("br_brummig" if i == 0 else "br_opa" if i == 2 else "br_oma" if i == 3 else "br_tier", leute[i].n.global_position + Vector3(0, 1, 0), -2.0, 1.25)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_socke() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not host() or p == null or not innen(p.global_position):
		return
	var nm: String = main._pname(s)
	if not gesucht(nm) or main.haus.stufe(nm) < 2 or main._flat(p.global_position).distance_to(main._flat(ort() + ORTE[heute_ort(nm, fk.stubenwerk.tag())][0])) > 4.5:
		return
	var n := anzahl(nm) + 1
	fk.stubenwerk._setze(nm, {"sk": n, "st": fk.stubenwerk.tag()})
	if n == THRON:
		fk.stubenwerk.schenken(nm, "sockenthron")
	main.money += fk.preis(LOHN)
	main._send_team(0, "")
	main.sync_prog.rpc(main.prog)
	socke_fx.rpc(s, n)


@rpc("authority", "call_local", "reliable")
func socke_fx(peer: int, n: int) -> void:
	if headless:
		return
	if peer != main._my_id():
		if n == PAARE:
			main.notify_local(tr("%s ist jetzt Ehrenmaulwurf im Sockenland!") % main._pname(peer))
		return
	var o: Vector3 = main.local_player.global_position + Vector3(0, 1.0, 0)
	main.play_sfx("quiek", o, -4.0, 1.6)
	main.play_sfx("coin", o, -4.0)
	main.chips(o, BUNT[(n - 1) % PAARE], 20)
	if n <= PAARE:
		main.notify_local(tr("Paar %d von %d ist komplett: %s!") % [n, PAARE, tr(SORTE[n - 1])])
	if n == THRON:
		main.show_banner("SOCKENTHRON", "König Schorsch schenkt dir einen Thron. Er steht in deinem Haus.")
		main.play_sfx("fanfare", null, -4.0)
	elif n == PAARE:
		main.show_banner("EHRENMAULWURF", "Alle Paare sind komplett. Der König hat jetzt warme Füße. Alle zwei.")
		main.play_sfx("fanfare", null, -2.0)
		main.play_sfx("applaus", null, -4.0)
		main.confetti_at(o + Vector3(0, 1, 0))


@rpc("any_peer", "call_local", "reliable")
func req_kitzel(i: int) -> void:
	var p = main._player(main._sender())
	if not host() or p == null or not innen(p.global_position) or i < 0 or i > 2 or Time.get_ticks_msec() < ruhe_ms:
		return
	ruhe_ms = Time.get_ticks_msec() + 1500
	kitzel_fx.rpc(i, randi() % HIMMEL.size(), Time.get_ticks_msec())


var _oben_ms := -RUHE_KITZEL

## Unten hört man, wie oben jemand lacht. Oben im Camp kichert der Boden
@rpc("authority", "call_local", "reliable")
func kitzel_fx(i: int, satz: int, _ms: int) -> void:
	if headless:
		return
	if innen_ and i < wurzeln.size():
		var w: Node3D = wurzeln[i]
		w.set_meta("kitzel", Time.get_ticks_msec() * 0.001 + 1.6)
		main.play_sfx("schelle", w.global_position, -2.0, 0.8)
		main.play_sfx("br_frau" if satz % 2 else "br_mann", w.global_position + Vector3(0, 1, 0), -4.0, 1.5)
		if not w.has_meta("blase"):
			w.set_meta("blase", fk.blase(w, -0.2))
		var b: Label3D = w.get_meta("blase")
		b.text = tr(HIMMEL[satz])
		b.visible = true
		get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(b):
				b.visible = false)
	elif main.local_player and main._flat(main.local_player.global_position).distance_to(main._flat(main.CENTER)) < 60.0 and Time.get_ticks_msec() - _oben_ms > RUHE_KITZEL:
		_oben_ms = Time.get_ticks_msec()
		main.play_sfx("kicher", main.local_player.global_position, -6.0, 0.8)
		main.chips(main.local_player.global_position + Vector3(0, 0.2, 0), Color(0.5, 0.36, 0.24), 16)
		main.notify_local("Unter deinen Füßen kichert es. Da kitzelt jemand die Wurzeln!")


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if innen_ == null or main.local_player == null:
		return []
	var l: Vector3 = main.local_player.global_position - ort()
	if socke and is_instance_valid(socke) and fk.schaut(socke.global_position, 3.2, 0.6):
		return ["socke"]
	for i in leute.size():
		if fk.schaut(leute[i].n.global_position + Vector3(0, 0.7, 0), 4.6 if i == 0 else 3.4, 0.86):
			return ["rede", i]
	for i in wurzeln.size():
		if main._flat(l).distance_to(main._flat(wurzeln[i].position)) < 2.6 and fk.schaut(wurzeln[i].global_position + Vector3(0, -2.0, 0), 3.0, 0.7):
			return ["kitzel", i]
	if fk.schaut(ort() + Vector3(-15.4, 0.4, -21.0), 3.2, 0.75):
		return ["mini"]
	if l.z > 13.6 and fk.schaut(ort() + Vector3(0, 1.2, 17.6), 5.5, 0.6):
		return ["raus"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"socke": return tr("[E] Socke aufheben")
		"rede": return tr("[E] Mit %s reden") % tr(LEUTE[t[1]][3])
		"kitzel": return tr("[E] An der Wurzel ziehen")
		"mini": return tr("[E] Am kleinen Schrank klopfen")
	return tr("[E] Zurück durch den Schrank")


var _mini := 0
var _mini_b: Label3D

func use(t: Array) -> void:
	match t[0]:
		"socke": req_socke.rpc_id(1)
		"kitzel": req_kitzel.rpc_id(1, int(t[1]))
		"raus": raus()
		"rede":
			var i := int(t[1])
			var ich: String = fk.ich()
			if i > 0:
				var saetze: Array = LEUTE[i][4]
				var k: int = (int(zuletzt.get(i, randi() % saetze.size())) + 1) % saetze.size()
				zuletzt[i] = k
				_sag(i, tr(saetze[k]))
			elif not zuletzt.has(0):
				zuletzt[0] = 1
				_sag(0, tr(KOENIG[0]) + " " + (tr("Mir fehlt eine Socke:") + " " + tr(SORTE[anzahl(ich) % PAARE]) + ". " + tr(ORTE[heute_ort(ich, fk.stubenwerk.tag())][1]) if gesucht(ich) else ""), 11.0)
			elif main.haus.stufe(ich) < 2:
				_sag(0, tr("Wer Socken sucht, braucht ein eigenes Haus mit Schrank. Sonst fällt ja nichts herunter!"))
			elif gesucht(ich):
				_sag(0, tr("Mir fehlt eine Socke:") + " " + tr(SORTE[anzahl(ich) % PAARE]) + ". " + tr(ORTE[heute_ort(ich, fk.stubenwerk.tag())][1]), 7.0)
			else:
				_sag(0, tr(FERTIG if zuletzt[0] % 2 else KOENIG[1]))
				zuletzt[0] += 1
		"mini":
			var n: Node3D = innen_.get_node("Mini")
			main.play_sfx("klopf", n.global_position, -2.0, 1.6)
			if _mini_b == null or not is_instance_valid(_mini_b):
				_mini_b = fk.blase(innen_, 0.0)
				_mini_b.position = n.position + Vector3(0, 1.15, 0)
			_mini_b.text = tr(MINI[_mini % MINI.size()])
			_mini_b.visible = true
			_mini += 1
			main.play_sfx("br_kind", n.global_position, -4.0, 1.7)
			var b := _mini_b
			get_tree().create_timer(3.6).timeout.connect(func():
				if is_instance_valid(b):
					b.visible = false)


## Kleine Karte
func karte_innen() -> Array:
	var a := []
	for g in GAENGE:
		for s in 5:
			a.append([ort() + Vector3(lerpf(g[0][0], g[1][0], s / 4.0), 0, lerpf(g[0][1], g[1][1], s / 4.0)), g[2], Color(0.5, 0.38, 0.28)])
	for k in KREISE:
		a.append([ort() + Vector3(k[0], 0, k[1]), k[2], Color(0.62, 0.47, 0.33)])
	a.append([ort() + Vector3(0, 0, -6), 1.2, Color(1.0, 0.78, 0.25)])
	a.append([ort() + Vector3(0, 0, 16), 1.2, Color(0.4, 1.0, 0.85)])
	return a


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for i in ORTE.size():
		if raum(Vector2(ORTE[i][0].x, ORTE[i][0].z)) > -0.25:
			f.append("sockenland: Versteck %d steckt in der Wand (%.2f)" % [i, raum(Vector2(ORTE[i][0].x, ORTE[i][0].z))])
	for e in LEUTE:
		if raum(Vector2(e[0].x, e[0].z)) > -0.6:
			f.append("sockenland: %s steckt in der Wand" % e[3])
	# vom Eingang kommt man in jede Höhle: Flutfüllung auf dem Raster
	var da := {Vector2i(0, 15): true}
	var offen_ := [Vector2i(0, 15)]
	while not offen_.is_empty():
		var c: Vector2i = offen_.pop_back()
		for v in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not da.has(c + v) and raum(Vector2(c + v)) < -0.4:
				da[c + v] = true
				offen_.append(c + v)
	for o in ORTE:
		if not da.has(Vector2i(roundi(o[0].x), roundi(o[0].z))):
			f.append("sockenland: kein Weg zu %s" % o[0])
	var n: ArrayMesh = _netz()
	if n.get_faces().size() / 3 > 16000:
		f.append("sockenland: %d Dreiecke" % (n.get_faces().size() / 3))
	# eine Socke am Tag, nur am richtigen Ort
	var ich: String = fk.ich()
	var alt := [main.prog.get("haus"), main.prog.get("stube"), main.money]
	main.prog["haus"] = {ich: {"st": 2, "holz": 0.0, "m": {"schrank": 1}}}
	main.prog["stube"] = {ich: {"auf": 1, "sk": THRON - 1, "st": -1}}
	var lp = main.local_player
	var war: Vector3 = lp.global_position
	var o: Vector3 = ORTE[heute_ort(ich, fk.stubenwerk.tag())][0]
	lp.global_position = ort() + ORTE[(heute_ort(ich, fk.stubenwerk.tag()) + 3) % ORTE.size()][0]
	req_socke()
	if anzahl(ich) != THRON - 1:
		f.append("sockenland: Socke aus der Ferne")
	lp.global_position = ort() + o
	req_socke()
	req_socke()
	if anzahl(ich) != THRON or not fk.stubenwerk.hat(ich, "sockenthron"):
		f.append("sockenland: Socke zählt nicht %s" % [main.prog.stube])
	lp.global_position = war
	for k in [["haus", 0], ["stube", 1]]:
		if alt[k[1]] == null:
			main.prog.erase(k[0])
		else:
			main.prog[k[0]] = alt[k[1]]
	main.money = alt[2]
	return f


func posen() -> void:
	var ma = main
	for z in [["socken_saal", Vector3(0.8, 0.1, 1.2), Vector3(0, 1.2, -6)], ["socken_loeffel", Vector3(-14.8, 0.1, -3.4), Vector3(-21, 1.2, -6)], ["socken_wurzel", Vector3(14.4, 0.1, -5.4), Vector3(18.6, 1.8, -5)], ["socken_gerda", Vector3(0.6, 0.1, -16.6), Vector3(2.4, 0.8, -21.6)], ["socken_mini", Vector3(-11.9, 0.1, -19.8), Vector3(-15.4, 0.3, -21)]]:
		main.shot_posen.append([z[0], func():
			ma.prog["haus"] = {fk.ich(): {"st": 3, "holz": 20.0, "m": {"schrank": 1}}}
			ma.prog["stube"] = {fk.ich(): {"auf": 1, "sk": 7, "st": -1}}
			ma.teleport_to(ort() + z[1])
			await get_tree().create_timer(1.0).timeout
			ma._pose(ort() + z[1], ort() + z[2], -0.1)
			if z[0] == "socken_saal":
				use(["rede", 0])
			await get_tree().create_timer(1.2).timeout])
