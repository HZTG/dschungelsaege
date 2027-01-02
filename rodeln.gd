extends "res://spassort.gd"
## Update 168 Schlitten (v_17): der Rodelberg im Norden der Winterinsel. Alle sausen zusammen hinunter, Pinguine rutschen auf dem Bauch mit.
## - [E] an den Schlitten: einsteigen. Der Lift zieht alle hoch, oben zählt es herunter, dann geht es in anderthalb Kurven um den Berg.
## - Links und rechts lenken, [E] gibt Schwung. Glocken einsammeln, Schneemännern ausweichen, über zwei Schanzen fliegen.
## - Jeder Rechner fährt seinen eigenen Schlitten, die Figur wandert wie immer übers Netz. Der Host zählt nur an, wertet und zahlt.
## Alles im Raum der Insel (insel_ort.M). Daten: main.prog.rodeln {rek: [Sekunden, Name], neu: 1 = schon angesagt}

const PLATZ := AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
const RINGE := [58.0]
const GLB5 := "spass5"
const BERG := Vector3(0, 0, -72)
const FUSS := 34.0                      # Radius vom Berg
const GIPFEL := 5.0                     # oben flach
const HOCH := 20.0
const LIFT := Vector3(-9, 0, -40.5)     # hier stehen die Schlitten
const SITZ := Vector3(0, -0.1, 0)       # so tief sitzt die Figur im Schlitten (Hüfte 0,45, Bretter 0,34)
const BAHN_B := 1.85                    # so weit kann man zur Seite
const GLOCKEN := 14
const MAENNER := 6
const SCHANZEN := [0.34, 0.68]
const WARTE_S := 10.0
const HOCH_S := 7.0
const START_S := 4.0
const FAHRT_MAX := 70.0
const PREIS_MAX := 3
const FARBEN := [Color(0.85, 0.25, 0.2), Color(0.22, 0.45, 0.85), Color(0.35, 0.7, 0.3), Color(0.95, 0.75, 0.2)]

static var punkte := PackedVector3Array()   # alle halben Meter ein Punkt auf der Bahn
static var hoehen := {}

var insel: Node
var phase := ""                 # "", "warte", "hoch", "start", "fahrt", "ende"
var leute: Array = []
var uhr := 0.0
var ambiente := 0.0
# mein Schlitten
var s_ := 0.0
var quer := 0.0
var v := 0.0
var luft := 0.0                 # Höhe über der Bahn
var luft_v := 0.0
var schwung := 0.0
var schwung_cd := 0.0
var glocken := 0
var fertig := false
var zuletzt_yaw := 0.0
# Host
var warte := 0.0
var im_ziel := {}               # Nummer -> [Sekunden, Glocken]
# Bild
var schlitten: Array = []
var idx := {}                   # Nummer -> Stelle in punkte
var glocken_n: Array = []
var maenner: Array = []
var pings: Array = []
var kasi: Dictionary = {}       # Update 179: Kasimir fährt mit, stehend (kasduell.gd)
var tafel: Label3D
var geholt := {}


func _init() -> void:
	nr = -1


func _ready() -> void:
	process_priority = 6


func offen() -> bool:
	return insel != null and insel.offen()


# ---------------------------------------------------------------- Berg und Bahn

## Diese Stellen auf der Insel bleiben frei von Bäumen (insel_ort._baeume_setzen)
static func frei() -> Array:
	return [[LIFT, 5.0], [Vector3(9, 0, -42.5), 5.2], [Vector3(4, 0, -39), 5.6]]


static func kegel(r: float) -> float:
	return HOCH * clampf(1.0 - (r - GIPFEL) / (FUSS - GIPFEL), 0.0, 1.0)


static func _roh(u: float) -> Vector3:
	var f := minf(u / 0.92, 1.0)
	var w := PI / 3.0 - (1.0 - f) * 1.55 * TAU
	var r := 4.4 + 24.6 * pow(f, 0.92)
	var p := BERG + Vector3(cos(w) * r, kegel(r) - 0.45 * smoothstep(0.0, 0.1, f), sin(w) * r)
	return p


static func bahn() -> PackedVector3Array:
	if not punkte.is_empty():
		return punkte
	var roh := PackedVector3Array()
	for i in 401:
		roh.append(_roh(0.92 * i / 400.0))
	var ende := roh[400]
	var ri := (ende - roh[396]) * Vector3(1, 0, 1)
	ri = ri.normalized()
	for i in range(1, 29):  # Auslauf auf die Insel
		var q := i / 28.0
		roh.append(ende + ri * 14.0 * q + Vector3(0, (0.08 - ende.y) * (1.0 - pow(1.0 - q, 1.8)), 0))
	var out := PackedVector3Array([roh[0]])
	var rest := 0.5
	for i in range(1, roh.size()):  # gleich weite Punkte
		var a := roh[i - 1]
		var l := a.distance_to(roh[i])
		while rest <= l:
			out.append(a.lerp(roh[i], rest / l))
			rest += 0.5
		rest -= l
	punkte = out
	return punkte


static func lang() -> float:
	return (bahn().size() - 1) * 0.5


## Lage auf der Bahn: s Meter vom Start, x zur Seite. Schaut nach vorn (-Z)
static func lage(s: float, x := 0.0) -> Transform3D:
	var p := bahn()
	var i := clampi(int(s * 2.0), 0, p.size() - 2)
	var o := p[i].lerp(p[i + 1], clampf(s * 2.0 - i, 0.0, 1.0))
	var vorn := (p[mini(i + 4, p.size() - 1)] - p[maxi(i - 3, 0)]).normalized()
	var b := Basis.looking_at(vorn, Vector3.UP)
	return Transform3D(b, o + b.x * x + Vector3(0, 0.55 * smoothstep(1.6, 2.6, absf(x)), 0))


## Glocken und Schneemänner: [Meter, seitlich]
static func glocke_ort(i: int) -> Vector2:
	return Vector2(lang() * (0.08 + 0.84 * i / GLOCKEN), sin(i * 1.9) * 1.6)


static func mann_ort(i: int) -> Vector2:
	return Vector2(lang() * (0.15 + 0.74 * i / MAENNER), -signf(sin(i * 2.3 + 0.4)) * (0.5 + 0.5 * (i % 3)))


func _berg_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := bahn()
	var ringe_ := []
	for k in 25:
		ringe_.append(FUSS * k / 24.0)
	ringe_.append(FUSS + 2.2)
	const N := 60
	var netz := []
	for r in ringe_:
		var z := []
		for i in N:
			var w: float = i * TAU / N
			var o := BERG + Vector3(cos(w), 0, sin(w)) * float(r)
			var h := kegel(r) - 0.12
			if r > FUSS:
				h = -8.4
			elif r > GIPFEL:
				h += sin(w * 7.0 + r * 0.9) * 0.35 * clampf((FUSS - r) / 8.0, 0.0, 1.0)
			var nah := 1e9
			var y := 0.0
			for q in range(0, p.size(), 3):
				var d := Vector2(p[q].x - o.x, p[q].z - o.z).length_squared()
				if d < nah:
					nah = d
					y = p[q].y
			if r <= FUSS:
				h = lerpf(minf(h, y - 0.4), h, smoothstep(2.9, 5.6, sqrt(nah)))
			z.append(Vector3(o.x, h, o.z))
		netz.append(z)
	for k in netz.size() - 1:
		for i in N:
			var j := (i + 1) % N
			for q in [netz[k][i], netz[k + 1][i], netz[k + 1][j], netz[k][i], netz[k + 1][j], netz[k][j]]:
				st.add_vertex(q)
	st.generate_normals()
	return st.commit()


## Die blanke Bahn mit Schneewällen links und rechts
func _bahn_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const QUER := [[-3.5, -0.75], [-3.0, 0.62], [-2.55, 0.5], [-1.6, 0.0], [0.0, -0.05], [1.6, 0.0], [2.55, 0.5], [3.0, 0.62], [3.5, -0.75]]
	const FARBE := [Color(0.86, 0.92, 1.0), Color(0.95, 0.98, 1.0), Color(0.8, 0.89, 1.0), Color(0.62, 0.8, 0.97), Color(0.62, 0.8, 0.97), Color(0.8, 0.89, 1.0), Color(0.95, 0.98, 1.0), Color(0.86, 0.92, 1.0)]
	var alt := []
	var m := lang()
	for k in int(m / 1.5) + 1:
		var l := lage(minf(k * 1.5, m))
		var b := Basis(Vector3.UP, l.basis.get_euler().y)
		var neu := []
		for q in QUER:
			neu.append(l.origin + b * Vector3(q[0], q[1], 0))
		if not alt.is_empty():
			for i in QUER.size() - 1:
				var c: Color = FARBE[i]
				if i in [3, 4] and k % 4 == 0:
					c = Color(0.7, 0.86, 1.0)
				for e in [alt[i], neu[i], neu[i + 1], alt[i], neu[i + 1], alt[i + 1]]:
					st.set_color(c)
					st.add_vertex(e)
		alt = neu
	st.generate_normals()
	return st.commit()


func _netz(mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	node.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(mesh.get_faces())
	cs.shape = sh
	sb.add_child(cs)
	node.add_child(sb)
	return mi


func errichten() -> void:
	node = Node3D.new()
	node.name = "Rodelberg"
	insel.ort.node.add_child(node)
	var land = insel.ort.get("land")   # mit dem neuen Schnee (insel_schnee.gd) sieht der Berg aus wie der Boden
	var schnee: Material = land.stoff_fuer_boden if land and land.get("stoff_fuer_boden") else null
	if schnee == null:
		schnee = main._mat(Color(0.88, 0.96, 1.08)).duplicate()
		schnee.albedo_texture = load("res://textures/mix_haut.png")
		schnee.uv1_triplanar = true
		schnee.uv1_world_triplanar = true
	_netz(_berg_mesh(), schnee)
	var eis := StandardMaterial3D.new()
	eis.vertex_color_use_as_albedo = true
	eis.roughness = 0.35
	eis.cull_mode = BaseMaterial3D.CULL_DISABLED
	_netz(_bahn_mesh(), eis)
	for e in [[3.0, "START"], [lang() - 7.0, "ZIEL"]]:
		var l := lage(e[0])
		var t: Node3D = fk.teil(node, GLB5, "RodelTor", l.origin - Vector3(0, 0.1, 0), l.basis.get_euler().y + PI)
		for q in [0.0, PI]:
			fk.schild(t, e[1], Vector3(0, 4.1, -0.1 if q == 0.0 else 0.1), 88, Color(0.3, 0.16, 0.06), PI + q)
	# Lift: Seil vom Fuß bis zum Gipfel, Masten daneben, leere Haken
	var a := LIFT + Vector3(0, 3.5, -1.0)
	var b := lift_oben() + Vector3(0, 3.5, 0)
	var seil: MeshInstance3D = fk.rolle(node, 0.035, a.distance_to(b), (a + b) * 0.5, Color(0.25, 0.22, 0.22), 5)
	seil.basis = Basis(Vector3.UP.cross((b - a).normalized()).normalized(), Vector3.UP.angle_to(b - a))
	for u in [0.0, 0.36, 0.7, 1.0]:
		var o := (LIFT + Vector3(0, 0, -1)).lerp(lift_oben(), u)
		fk.teil(node, GLB5, "LiftMast", o - Vector3(0, 0.15, 0), atan2((b - a).x, (b - a).z) + PI)
	tafel = fk.schild(node, "", LIFT + Vector3(0, 2.2, 1.6), 30, Color(0.95, 0.97, 1.0), 0.0)
	tafel.outline_size = 10
	schlitten = []
	for i in 4:
		var n: MeshInstance3D = fk.teil(node, GLB5, "Schlitten", Vector3.ZERO)
		for k in n.mesh.get_surface_count():
			if n.mesh.surface_get_material(k).resource_name == "SchlittenFarbe":
				n.set_surface_override_material(k, fk.mat(FARBEN[i]))
		schlitten.append(n)
	glocken_n = []
	for i in GLOCKEN:
		var g := glocke_ort(i)
		glocken_n.append(fk.teil(node, GLB5, "RodelGlocke", lage(g.x, g.y).origin + Vector3(0, 1.15, 0)))
	maenner = []
	for i in MAENNER:
		var g := mann_ort(i)
		var l := lage(g.x, g.y)
		maenner.append(insel.teil("Schneemann", node, l.origin, l.basis.get_euler().y + PI, 0.62))
	for u in SCHANZEN:
		var l := lage(lang() * u)
		var r: MeshInstance3D = fk.kiste(node, Vector3(3.4, 0.5, 2.4), Vector3.ZERO, Color(0.5, 0.74, 0.98))
		r.transform = Transform3D(l.basis * Basis(Vector3.RIGHT, 0.24), l.origin + Vector3(0, 0.06, 0))
	insel.teil("Wehe1", node, lage(lang()).origin + lage(lang()).basis * Vector3(0, 0, -2.2), lage(lang()).basis.get_euler().y, 0.95)
	pings = []
	for i in 3:
		pings.append(insel.ort.pinguin(node, i % 2 == 0))
	_ruhe()


## Schlitten warten unten am Lift
func _ruhe() -> void:
	idx = {}
	for i in schlitten.size():
		schlitten[i].position = LIFT + Vector3(-1.8 + i * 1.2, 0.02, 0.6)
		schlitten[i].rotation = Vector3.ZERO
	var rek: Array = main.prog.get("rodeln", {}).get("rek", [])
	tafel.text = tr("Bestzeit: %s Sekunden von %s" % [("%.1f" % float(rek[0])), str(rek[1])]) if rek.size() == 2 else tr("Zum Rodelberg")


static func lift_oben() -> Vector3:
	var ri := (LIFT - BERG) * Vector3(1, 0, 1)
	return BERG + ri.normalized() * 4.6 + Vector3(0, HOCH, 0)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_dazu() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or not offen() or not phase in ["", "warte"] or p == null or s in leute or leute.size() >= 4 \
			or p.global_position.distance_to(insel.ort.M + LIFT) > 9.0:
		return
	if phase == "":
		warte = WARTE_S if main.players_node.get_child_count() > 1 else 0.0
		if warte > 0.0:
			main._send_team(0, "%s sitzt schon im Schlitten! Kommt zum Lift am Rodelberg." % main._pname(s))
	stand.rpc("warte", leute + [s], [])


@rpc("any_peer", "call_local", "reliable")
func req_ziel(sek: float, gl: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "fahrt" and s in leute and not im_ziel.has(s) and is_finite(sek):
		im_ziel[s] = [clampf(maxf(sek, uhr - 1.5), 5.0, FAHRT_MAX), clampi(gl, 0, GLOCKEN)]


func _host() -> void:
	leute = leute.filter(func(p): return main._player(p) != null and main._player(p).global_position.distance_to(insel.SEE) > 30.0)   # wer mit dem Schiff fährt, ist raus, die anderen rodeln weiter
	if leute.is_empty():
		stand.rpc("", [], [])
		return
	match phase:
		"warte":
			if uhr > warte or leute.size() >= 4:
				im_ziel = {}
				stand.rpc("hoch", leute, [])
		"hoch":
			if uhr > HOCH_S:
				stand.rpc("start", leute, [])
		"start":
			if uhr > START_S:
				stand.rpc("fahrt", leute, [])
		"fahrt":
			if leute.all(func(p): return im_ziel.has(p)) or uhr > FAHRT_MAX:
				_werten()
		"ende":
			if uhr > 6.0:
				stand.rpc("", [], [])


func _werten() -> void:
	var l := []
	for p in leute:
		if im_ziel.has(p):
			l.append([im_ziel[p][0] - im_ziel[p][1] * 0.3, im_ziel[p][0], im_ziel[p][1], main._pname(p), p])
	l.sort()
	var d: Dictionary = main.prog.get("rodeln", {}).duplicate()
	var rek: Array = d.get("rek", [])
	for e in l:
		if rek.size() != 2 or float(e[1]) < float(rek[0]):
			rek = [snappedf(e[1], 0.1), e[3]]
			main._send_team(0, "Neue Bestzeit am Rodelberg: %s Sekunden von %s!" % ["%.1f" % float(e[1]), e[3]])
		if fk.heute_frei(e[4], "rodeln", PREIS_MAX):
			fk.heute_plus(e[4], "rodeln")
			var g: float = fk.preis(2.0 + int(e[2]) * 0.2)
			main.money += g
			main._tell(e[4], "%d Glocken geläutet. Das bringt %s." % [int(e[2]), main.fmt(g)])
	if rek.size() == 2:
		d["rek"] = rek
		main.prog["rodeln"] = d
		main.sync_prog.rpc(main.prog)
	if not l.is_empty():
		fk.kasduell.gewertet("rodeln", snappedf(l.reduce(func(x, e): return x + e[1], 0.0) / l.size(), 0.1), fk.kasduell.soll)
	stand.rpc("ende", leute, l.map(func(e): return [e[3], snappedf(e[1], 0.1), e[2]]))


# ---------------------------------------------------------------- Alle Rechner

## Host: jemand kommt mitten im Spiel dazu
func fuer_neue(id: int) -> void:
	if not phase in ["", "ende"]:
		stand.rpc_id(id, phase, leute, [])



var platzierung: Array = []

@rpc("authority", "call_local", "reliable")
func stand(ph: String, wer: Array, erg: Array) -> void:
	var war := phase
	phase = ph
	leute = wer
	platzierung = erg
	uhr = 0.0
	if ph == "start":
		s_ = 3.0
		v = 0.0
		luft = 0.0
		luft_v = 0.0
		glocken = 0
		fertig = false
		geholt = {}
	if headless or node == null:
		return
	for g in glocken_n:
		g.visible = true
	match ph:
		"warte":
			main.play_sfx("glocke", insel.ort.M + LIFT, -4.0, 1.2)
		"hoch":
			main.play_sfx("ratter", insel.ort.M + LIFT, -4.0)
		"fahrt":
			main.play_sfx("pfiff", null, -2.0)
			main.play_sfx("huiii", null, -2.0)
		"ende":
			if ich_id() in wer:
				main.play_sfx("fanfare", null, -4.0)
				if war == "fahrt" and not fertig:
					_aussteigen()
		"":
			schau_zeigen(false)
			_ruhe()
			if war in ["hoch", "start", "fahrt"] and ich_id() in wer:
				_aussteigen()


func _aussteigen() -> void:
	var lp = main.local_player
	var l := lage(lang())
	lp.global_position = insel.ort.M + l.origin + l.basis * Vector3(3.6 + 0.8 * leute.find(ich_id()), 0, 1.0) * Vector3(1, 0, 1) + Vector3(0, 0.4, 0)
	lp.velocity = Vector3.ZERO


func taste() -> String:
	return "Schwung!" if phase == "fahrt" and not fertig and ich_id() in leute else ""


func druck(an: bool) -> void:
	if an and schwung_cd <= 0.0:
		schwung = 0.9
		schwung_cd = 3.0
		main.play_sfx("schwung", null, -8.0, 1.2)


func _process(delta: float) -> void:
	if insel == null and main.draussen:
		insel = main.draussen.insel
	if not main.in_game or main.prog.is_empty() or insel == null:
		return
	if insel.ort.node == null:
		node = null
	elif node == null and not headless:
		errichten()
	uhr += delta
	if multiplayer.is_server():
		if phase != "":
			_host()
		elif node and insel.st("hallo") == 1 and int(main.prog.get("rodeln", {}).get("neu", 0)) == 0 and insel.fahrt.is_empty() and uhr > 30.0:
			var d: Dictionary = main.prog.get("rodeln", {}).duplicate()
			d["neu"] = 1
			main.prog["rodeln"] = d
			main._send_team(0, "Seht ihr den großen Berg? Am Lift davor stehen Schlitten.")
	if headless or node == null or main.local_player == null:
		return
	ambiente += delta
	var lp = main.local_player
	if lp.global_position.distance_to(insel.ort.M) > 190.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in glocken_n.size():
		glocken_n[i].rotation.y = t * 1.6 + i
	_pinguine(t)
	if phase == "":
		return
	var ich := leute.find(ich_id())
	if ich >= 0:
		_ich(ich, delta)
	_andere(delta, t)
	schau_zeigen(ich >= 0 or phase == "ende" and lp.global_position.distance_to(insel.ort.M + BERG) < 70.0, 640.0, 60.0 + 34.0 * maxi(1, platzierung.size()) if phase == "ende" else 112.0)


## Mein Schlitten: Lift, Start, Fahrt
func _ich(nr_: int, delta: float) -> void:
	var lp = main.local_player
	if lp.riding:
		lp.toggle_ride()
	var l: Transform3D
	var spur := (nr_ - (leute.size() - 1) * 0.5) * 0.95
	match phase:
		"warte":
			l = Transform3D(Basis(), LIFT + Vector3(-1.8 + nr_ * 1.2, 0.02, 0.6))
		"hoch":
			l = _lift_lage(nr_)
		"start":
			var ziel := lage(3.0, spur)
			l = _lift_lage(nr_, 1.0).interpolate_with(ziel, smoothstep(0.0, 1.2, uhr))
			quer = spur
			s_ = 3.0
		"fahrt":
			if fertig:
				return
			_fahren(delta)
			if fertig:
				return
			l = lage(s_, quer)
			l.origin.y += luft
		_:
			return
	lp.global_position = insel.ort.M + l.origin + SITZ
	lp.velocity = Vector3.ZERO
	lp.air_t = 0.0  # sonst staubt es braun wie bei einer Landung
	var yaw: float = l.basis.get_euler().y
	if phase == "fahrt":
		lp.yaw += wrapf(yaw - zuletzt_yaw, -PI, PI)
		lp.yaw = lerp_angle(lp.yaw, yaw, minf(1.0, delta * 1.5))
	elif phase == "hoch" and uhr < 0.2 or phase == "start":
		lp.yaw = lerp_angle(lp.yaw, yaw, minf(1.0, delta * 8.0))
	zuletzt_yaw = yaw


func _lift_lage(nr_: int, u := -1.0) -> Transform3D:
	if u < 0.0:
		u = clampf(uhr / HOCH_S - nr_ * 0.05, 0.0, 1.0)
	var a := LIFT + Vector3(0, 0, -1.0)
	var o := a.lerp(lift_oben(), u) + Vector3(0, 1.7 * smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.94, 1.0, u)) + sin(uhr * 3.0 + nr_) * 0.05, 0)
	var ri := lift_oben() - a
	return Transform3D(Basis(Vector3.UP, atan2(-ri.x, -ri.z)), o)


func _fahren(delta: float) -> void:
	schwung = maxf(0.0, schwung - delta)
	schwung_cd = maxf(0.0, schwung_cd - delta)
	var lenk := Input.get_axis("move_left", "move_right") if main.local_player._playing() else 0.0
	var alt := s_
	fahr_schritt(delta, lenk)
	var lp = main.local_player
	var hier: Vector3 = lp.global_position
	for i in GLOCKEN:
		var g := glocke_ort(i)
		if not geholt.has(i) and g.x > alt - 0.6 and g.x <= s_ + 0.3 and absf(g.y - quer) < 1.05 and luft < 1.6:
			geholt[i] = true
			glocken += 1
			glocken_n[i].visible = false
			main.play_sfx("klingel", hier, -3.0, 0.9 + 0.06 * glocken)
			main.chips(hier + Vector3(0, 1.2, 0), Color(1, 0.85, 0.3), 10)
	for i in MAENNER:
		var g := mann_ort(i)
		if not geholt.has(100 + i) and g.x > alt - 0.5 and g.x <= s_ and absf(g.y - quer) < 0.85 and luft < 1.2:
			geholt[100 + i] = true
			v *= 0.45
			main.play_sfx("plumps", hier, 0.0, 0.8)
			main.chips(hier + Vector3(0, 1.0, 0), Color(0.95, 0.98, 1.0), 26)
			lp.shake(0.35)
			mann_fx.rpc(i)
	for u in SCHANZEN:
		if alt < lang() * u + 1.2 and s_ >= lang() * u + 1.2 and luft <= 0.0:
			luft_v = 3.0 + v * 0.16
			luft = 0.01
			main.play_sfx("huiii", hier, -4.0, 1.2)
	if s_ >= lang():
		fertig = true
		main.play_sfx("plumps", hier, 2.0, 0.6)
		for k in 4:
			main.chips(hier + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)), Color(0.95, 0.98, 1.0), 22)
		lp.shake(0.4)
		_aussteigen()
		lp.cheer()
		req_ziel.rpc_id(1, uhr, glocken)


## Nur die Rechnung, ohne Bild (auch für die Prüfung)
func fahr_schritt(delta: float, lenk: float) -> void:
	var i := clampi(int(s_ * 2.0), 0, bahn().size() - 9)
	var steil := (punkte[i].y - punkte[i + 8].y) / 4.0
	v += (7.0 + steil * 42.0 + (5.0 if schwung > 0.0 else 0.0) - v) * (0.9 if luft <= 0.0 else 0.15) * delta
	if absf(quer) > 1.7:
		v -= v * 0.5 * delta  # am Schneewall bremst es
	s_ += v * delta
	var kurve := wrapf(lage(s_ + 2.0).basis.get_euler().y - lage(s_).basis.get_euler().y, -PI, PI)
	quer = clampf(quer + (lenk * 4.2 + kurve * v * 0.22) * delta, -BAHN_B, BAHN_B)
	if luft > 0.0:
		luft_v -= 9.0 * delta
		luft = maxf(0.0, luft + luft_v * delta)


@rpc("any_peer", "call_local", "reliable")
func mann_fx(i: int) -> void:
	if headless or node == null or i < 0 or i >= maenner.size() or not main._sender() in leute and multiplayer.get_remote_sender_id() != 0:
		return
	var m: Node3D = maenner[i]
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(0.75, 0.12, 0.75), 0.15)
	tw.tween_interval(6.0)
	tw.tween_property(m, "scale", Vector3.ONE * 0.62, 0.8).set_trans(Tween.TRANS_BACK)


## Schlitten unter jeden Fahrer, Beine nach vorn
func _andere(delta: float, t: float) -> void:
	for k in leute.size():
		var p = main._player(leute[k])
		if p == null or k >= schlitten.size():
			continue
		var n: Node3D = schlitten[k]
		var o: Vector3 = p.global_position - insel.ort.M - SITZ
		if phase == "ende" or phase == "fahrt" and (leute[k] == ich_id() and fertig or o.distance_to(bahn()[-1]) < 5.5 and uhr > 6.0 and o.y < 0.6):
			var l := lage(lang() - 1.2, (k - 1.5) * 0.9)
			n.transform = l
			continue
		var b := Basis()
		if phase == "hoch":
			b = _lift_lage(k).basis
		elif phase in ["start", "fahrt"]:
			var i: int = idx.get(k, 6)
			for q in range(maxi(0, i - 4), mini(bahn().size() - 1, i + 30)):  # nächste Stelle der Bahn, ab der letzten
				if punkte[q].distance_squared_to(o) < punkte[i].distance_squared_to(o):
					i = q
			idx[k] = i
			b = lage(i * 0.5).basis * Basis(Vector3.BACK, sin(t * 9.0 + k) * 0.03)
			if phase == "fahrt" and fmod(t + k * 0.07, 0.16) < delta:
				main.chips(p.global_position - b * Vector3(0, 0, -0.9), Color(0.92, 0.97, 1.0), 5)
		n.transform = Transform3D(b, o)
		p.leg_l.rotation.x = 1.35
		p.leg_r.rotation.x = 1.35
		p.arm_l.rotation = Vector3(1.0, 0, 0) if phase != "fahrt" else Vector3(1.1 + sin(t * 7.0) * 0.1, 0, 0)
		p.arm_r.rotation = p.arm_l.rotation


## Pinguine rutschen auf dem Bauch: beim Rennen alle drei mit, sonst ab und zu einer
func _kasi_bild(t: float) -> bool:
	var an: bool = fk.kasduell.im_spiel(0) and fk.kasduell.art == "rodeln"
	if an and (kasi.is_empty() or not is_instance_valid(kasi.n)):
		kasi = fk.rivale.figur_bauen(node, Vector3.ZERO, 0.0)
		fk.teil(kasi.n, GLB5, "Schlitten", Vector3.ZERO)
		kasi.k.position.y = 0.3
	if kasi.is_empty() or not is_instance_valid(kasi.n):
		return false
	kasi.n.visible = an
	if an:
		var u := clampf(uhr / maxf(1.0, fk.kasduell.soll), 0.0, 1.0) if phase == "fahrt" else (1.0 if phase == "ende" else 0.0)
		kasi.n.transform = lage(4.5 + (lang() - 6.0) * pow(u, 1.15), 1.6 - 1.4 * u + sin(u * 22.0) * 0.5 * u)
		kasi.k.rotation.z = sin(t * 5.0) * 0.12
		for a in [[kasi.arm_l, -1.0], [kasi.arm_r, 1.0]]:   # rudert mit den Armen
			a[0].rotation = Vector3(0.4 + sin(t * 9.0) * 0.4 * a[1], 0, 1.3 * a[1])
	return an


func _pinguine(t: float) -> void:
	var kasi_da := _kasi_bild(t)
	for i in pings.size():
		var p: Node3D = pings[i]
		if i == 0 and kasi_da:
			p.visible = false
			continue
		var z := uhr - 0.4 * i if phase == "fahrt" else fmod(ambiente + i * 17.0, 51.0)
		var m := 3.0 + (9.2 + 0.7 * i) * maxf(0.0, z)
		if phase in ["hoch", "start"]:
			m = 1.0
		if m > lang() + 1.0:
			p.visible = phase == "fahrt"
			m = lang() + 1.0
			var steh := lage(lang() - 2.0, 3.2 + i * 0.9)
			p.transform = Transform3D(Basis(Vector3.UP, steh.basis.get_euler().y + PI), steh.origin * Vector3(1, 0, 1) + Vector3(0, absf(sin(t * 6.0 + i)) * 0.25, 0))
			continue
		p.visible = true
		var l := lage(m, sin(m * 0.11 + i * 2.1) * 1.5)
		var liegt := 0.0 if phase in ["hoch", "start"] else 1.0
		p.transform = Transform3D(l.basis * Basis(Vector3.BACK, sin(t * 6.0 + i) * 0.15) * Basis(Vector3.RIGHT, -1.4 * liegt), l.origin + Vector3(0, 0.34 * liegt, 0))


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	match phase:
		"warte":
			schrift(c, tr("Gleich zieht der Lift an. %d von 4 im Schlitten" % leute.size()), Vector2(0, 66), 25, gold, g.x, mitte)
		"hoch":
			schrift(c, tr("Lenk mit links und rechts. Sammle die Glocken!"), Vector2(0, 48), 24, gold, g.x, mitte)
			schrift(c, tr("[E] gibt Schwung.") if not main.mobile else tr("Der große Knopf gibt Schwung."), Vector2(0, 84), 21, creme, g.x, mitte)
		"start":
			var n := ceili(START_S - uhr)
			schrift(c, str(n) if n <= 3 else tr("Festhalten!"), Vector2(0, 74), 46 if n <= 3 else 34, gold, g.x, mitte)
		"fahrt":
			schrift(c, tr("%d km/h" % int(v * 6.0)), Vector2(26, 52), 30, creme)
			schrift(c, tr("%d Glocken" % glocken), Vector2(g.x - 226, 52), 28, gold, 200, HORIZONTAL_ALIGNMENT_RIGHT)
			c.draw_rect(Rect2(26, 74, g.x - 52, 16), Color(0, 0, 0, 0.4))
			c.draw_rect(Rect2(26, 74, (g.x - 52) * clampf(s_ / lang(), 0.0, 1.0), 16), Color(0.55, 0.85, 1.0))
		"ende":
			for i in platzierung.size():
				var e: Array = platzierung[i]
				schrift(c, tr("%d. %s: %s Sekunden, %d Glocken" % [i + 1, str(e[0]), "%.1f" % float(e[1]), int(e[2])]), Vector2(0, 52 + i * 34), 24, gold if i == 0 else creme, g.x, mitte)


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if node == null or not phase in ["", "warte"] or not insel.fahrt.is_empty() or ich_id() in leute:
		return []
	return ["schlitten"] if fk.schaut(insel.ort.M + LIFT + Vector3(0, 0.6, 0.6), 4.8, 0.72) else []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	return "[E] In den Schlitten setzen" if phase == "" else "[E] Mitfahren!"


func use(t: Array) -> void:
	if t[0] == "schlitten":
		req_dazu.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var p := bahn()
	for i in p.size() - 1:
		if absf(p[i].distance_to(p[i + 1]) - 0.5) > 0.06 or p[i + 1].y > p[i].y + 0.03:
			f.append("rodeln Bahn bei %d" % i)
			break
	var e := p[-1]
	if Vector2(e.x, e.z).length() > insel.ort.R - 3.0 or e.y > 0.3:
		f.append("rodeln Ziel %s" % e)
	for i in p.size():  # Kurven dürfen sich nicht berühren
		for k in range(i + 40, p.size(), 5):
			if Vector2(p[i].x - p[k].x, p[i].z - p[k].z).length() < 6.6:
				f.append("rodeln Kurven zu eng %d %d" % [i, k])
				break
		if f.size() > 3:
			break
	for b in insel.ort.baeume:
		for q in range(0, p.size(), 4):
			if p[q].y < 6.0 and Vector2(p[q].x - b.p.x, p[q].z - b.p.z).length() < 3.6 + b.r:
				f.append("rodeln Baum auf der Bahn %s" % b.p)
				break
	s_ = 3.0
	v = 0.0
	quer = 0.0
	luft = 0.0
	var n := 0
	var schnell := 0.0
	while s_ < lang() and n < 60 * 90:
		n += 1
		fahr_schritt(1.0 / 60.0, -signf(quer) if absf(quer) > 0.3 else 0.0)
		schnell = maxf(schnell, v)
	print("RODELN Bahn %.0f m, Fahrt %.1f s, höchstens %.1f m/s, Ende %s" % [lang(), n / 60.0, schnell, e])
	if n / 60.0 < 12.0 or n / 60.0 > 35.0:
		f.append("rodeln Fahrt dauert %.1f s" % (n / 60.0))
	var merk := {}
	for k in ["rodeln", "tag_limit"]:
		merk[k] = main.prog.get(k)
	var geld: float = main.money
	main.prog.erase("rodeln")
	main.prog.erase("tag_limit")
	leute = [1]
	phase = "fahrt"
	uhr = 20.0
	req_ziel(20.0, 5)
	_host()
	if phase != "ende" or main.prog.get("rodeln", {}).get("rek", []).size() != 2 or main.money <= geld:
		f.append("rodeln Wertung %s" % [main.prog.get("rodeln")])
	phase = ""
	leute = []
	main.money = geld
	for k in merk:
		if merk[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = merk[k]
	return f


func posen() -> void:
	var ma = main
	var o: Node = insel.ort
	ma.shot_posen.append(["ro_berg", func():
		ma.local_player.cam.make_current()
		await o._pose(Vector3(8.5, 0.4, -20), Vector3(0, 0, -72), 0.16)
		await get_tree().create_timer(1.5).timeout])
	ma.shot_posen.append(["ro_lift", func():
		await o._pose(LIFT + Vector3(3.4, 0.3, 7.5), LIFT + Vector3(0, 0, -6), 0.1)])
	ma.shot_posen.append(["ro_fahrt", func():
		leute = [1]
		ma.ui_root.visible = true
		stand("start", [1], [])
		if ma.local_player.first_person:
			ma.local_player.toggle_view()
		await get_tree().create_timer(START_S + 6.5).timeout])
	ma.shot_posen.append(["ro_oben", func():
		stand("", [], [])
		var c := Camera3D.new()
		ma.add_child(c)
		c.far = 400.0
		c.global_position = o.M + Vector3(34, 30, -22)
		c.look_at(o.M + Vector3(2, 5, -66))
		c.make_current()
		await get_tree().create_timer(1.0).timeout])
