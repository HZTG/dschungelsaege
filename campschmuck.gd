extends Node
## Überarbeitung Bereich D: macht das Camp bewohnt. Dinge vor den Türen (was passiert dort?), Gras, Blumen und Steine am
## Wegrand, Hühner, Fahnen, Lichterketten, Rauch aus der Taverne, nachts warme Fenster und Lichtflecken unter den Laternen.
## Alles liegt nach lagerplan.gd fest (gleicher Platz auf jedem Rechner). Je Viertel nur ein Mesh mit zwei Materialien,
## keine echten Lichter. Modelle: art/campdeko.py.

var main: Node
const LP := preload("res://lagerplan.gd")
const FAHRWEG := preload("res://fahrer_weg.gd")
const FERN := preload("res://fern.gd")
const DEKO_FELD := 24.0
const GLB := "res://models/campdeko.glb"
const NEU := "res://models/camp215.glb"   # Runde 215: Wäscheleine, Blumenkasten, Gartenbank, Schmuckplatz (art/camp215.py)
const AUS_NEU := ["Waescheleine", "Blumenkasten", "Gartenbank"]
var headless := DisplayServer.get_name() == "headless"

## Was steht bei welchem Ort? (Reihenfolge = Wichtigkeit, was nicht passt, fällt weg)
const DINGE := {
	"muehle": ["Brennholz", "Bretter", "Saegebock", "Kisten"], "schreinerei": ["Bretter", "Werkzeugkiste"], "garage": ["Kisten", "Werkzeugkiste"],
	"schmiede": ["Trog", "Blumenkasten"], "Koehlerplatz": ["Brennholz"], "werkbank": ["Bretter"], "truhe": ["Brennholz"],
	"HelferWerkplatz": ["Werkzeugkiste"], "Baumschule": ["Karre", "Kuebel"], "BerufsTafel": ["Bank"],
	"Holzhof": ["Handkarren", "Brennholz"], "rucksack": ["Kisten"], "auktion": ["Kisten", "Faesser"], "Karawane": ["Heu", "Trog", "Handkarren"],
	"Brot": ["Kisten", "Bank", "Blumenkasten"], "AffenStand": ["Faesser"], "Flohmarkt": ["Kisten"], "hafen": ["Kisten", "Faesser"],
	"Grundstueck0": ["Beet", "Bank", "Blumenkasten", "Waescheleine"], "Grundstueck1": ["Beet", "Kuebel", "Waescheleine", "Blumenkasten"], "Grundstueck2": ["Beet", "Bank", "Blumenkasten", "Waescheleine"], "Grundstueck3": ["Beet", "Kuebel", "Waescheleine", "Blumenkasten"],
	"Gaertnerei": ["Huehnerstall", "Karre", "Beet"], "KapiStall": ["Heu", "Trog"], "GeschenkeBaum": ["Bank"],
	"Halle": ["Kuebel", "Kuebel", "Blumenkasten"], "Taverne": ["Faesser", "Brennholz", "Kuebel", "Blumenkasten"], "Tierhaus": ["Waescheleine"], "huette": ["Blumenkasten"], "Museum": ["Kuebel", "Kuebel", "Staffelei", "Gartenbank"], "teich": ["Angelzeug", "Bank"],
	"trophaeen": ["Bank"], "SkulpturenPark": ["Staffelei", "Bank"], "WochenWettbewerb": ["Bank"], "rad": ["Kuebel"], "Rangtafel": ["Kuebel"],
	"portal": ["Kisten"], "ExpeditionsTor": ["Handkarren", "Kisten"], "AussichtsTurm": ["Bank"], "Sternwarte": ["Bank"],
}
const MODELL := {"Karre": "Schubkarre"}   # "Schubkarre" heißt in campcheck.gd die fahrbare: diese hier wird mitgeprüft
const HOCH := {"Brennholz": 1.4, "Kisten": 1.0, "Faesser": 1.1, "Handkarren": 1.0, "Karre": 0.7, "Heu": 0.9, "Huehnerstall": 1.8, "Saegebock": 0.9, "Trog": 0.5, "Bretter": 0.6, "Bank": 0.5, "Beet": 0.5, "Kuebel": 0.8, "Werkzeugkiste": 0.6}
const FAHNEN := [[30.7, 54.0], [30.7, 123.0], [30.7, -117.0], [30.7, -48.0], [70.0, 57.0], [70.0, 126.0]]   # Abstand, Winkel
const HUHN_N := 7
const REIHE := ["Gartenbank", "Blumenkasten", "Blumenkasten"]   # so wechselt es sich an den Gassen und Straßen ab
const REIHE_ABST := 8.0
const LAMPEN := ["Window", "Fenster", "WindowLight", "LampGlow", "Laternenlicht", "LaternenLicht", "Lichterkette", "Bulb",
	"LampeGlow", "LampeLicht", "Lampenglas", "LaternGlas", "WindowGlow",
	"Lamp", "Lampe", "LampenLicht", "LampFenster", "WarmLampe", "WarmGlow", "KerzeLicht", "KerzeGlow", "LagerLicht", "LichtGelb", "LichtBirne", "FlammeGelb", "GlasWarm", "LampeRot"]   # Update 200: fehlten, bei Tag waren sie grelle weiße Flecken
const TAG_E := 0.5
const NACHT_E := 1.3
## Runde 210: ein tiefes Orange, das hell gerechnet warmgelb wird. Vorher Gelb mal 2.6, das brannte zu weißen Quadraten aus
const GLUT := Color(1.0, 0.42, 0.09)
const FAHNE_SHADER := "shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
varying vec3 farbe;
void vertex() {
	farbe = COLOR.rgb;
	float w = TIME * 3.4 + MODEL_MATRIX[3].x * 0.7;
	VERTEX.z += sin(w - UV.x * 5.0) * 0.17 * UV.x;
	VERTEX.y -= UV.x * UV.x * 0.16 + sin(w * 0.7 - UV.x * 3.0) * 0.05 * UV.x;
	NORMAL = normalize(vec3(cos(w - UV.x * 5.0) * 0.5, 0.0, 1.0));
}
void fragment() {
	if (UV.x > 0.82 && abs(UV.y - 0.5) < (UV.x - 0.82) * 1.6) { discard; }
	vec3 c = farbe;
	if (abs(UV.y - 0.5) > 0.38) { c = mix(c, vec3(0.95, 0.85, 0.6), 0.85); }
	vec2 b = (UV - vec2(0.42, 0.5)) * vec2(1.6, 1.0);
	if (abs(b.x) + abs(b.y) * 0.9 < 0.2 && abs(b.x) > 0.02) { c = vec3(0.95, 0.88, 0.66); }
	ALBEDO = c * (FRONT_FACING ? 1.0 : 0.85);
	ROUGHNESS = 1.0;
}"

var stellen: Array = []        # [Name, Ort, Transform3D]
var huehner: Array = []        # {n, kopf, ziel, t, art}
var stall := Vector3.INF
var lampen: Array = []         # Materialien, die nachts leuchten
var dateien := 0
var nacht := -1.0
var takt := 0.0
var rauch: CPUParticles3D
var schlote := PackedVector3Array()
var schlot_h := {}             # Haus -> Höhe vom Schornstein
var matt: StandardMaterial3D   # eine Farbe je Ecke
var bretter: StandardMaterial3D
var fahnen: MultiMeshInstance3D
var platz_lat: Array = preload("res://campwege.gd").platz_laternen()
var torfuesse: Array = preload("res://campwege.gd").torfuesse()
var masse := {}                # Name -> AABB


func bauen() -> void:
	if main.viertel:
		main.viertel.laternen_neu()
	if not stellen.is_empty():  # im fertigen Spiel sind die Plätze schon gesucht (main._orte_listen)
		var da := stellen
		stellen = []
		for s in da:
			_merken(s[0], s[1], s[2], _mass(s[0]))
	else:
		for k in DINGE:
			for d in DINGE[k]:
				_stellen(k, d)
		_wegreihe()
		for f in FAHNEN:   # Runde 215: nur beim Suchen, sonst standen im fertigen Spiel zwölf Masten statt sechs
			_fahne(f)
	_kollision()
	if "--u109check" in OS.get_cmdline_user_args():  # die Prüfung (campcheck.gd, ohne Bild) braucht jedes Ding für sich
		for s in stellen:
			var mi := MeshInstance3D.new()
			mi.name = "Deko_%s_%s" % [s[0], s[1]]
			mi.mesh = _netz(s[0])
			main.add_child(mi)
			mi.global_transform = s[2]
		return
	if headless:
		return
	matt = StandardMaterial3D.new()
	matt.vertex_color_use_as_albedo = true
	matt.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	matt.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	bretter = matt.duplicate()
	bretter.albedo_texture = load("res://textures/mix_planken.png")
	bretter.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bretter.uv1_triplanar = true
	bretter.uv1_scale = Vector3.ONE * 0.5
	_dinge_bauen()
	_wegrand()
	_fahnen_bauen()
	_ketten()
	_huehner_bauen()
	rauch = main.Rauch.neu(Color(0.78, 0.76, 0.74, 0.6), 12, 3.8, 1.0, 1.0, 0.15)
	main.add_child(rauch)
	rauch.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	rauch.position = LP.MITTE
	licht_neu()


# ---------------------------------------------------------------- Plätze

func _netz(d: String) -> Mesh:
	return main.glb_mesh(NEU if d in AUS_NEU else GLB, MODELL.get(d, d))


func _mass(d: String) -> AABB:
	if not masse.has(d):
		masse[d] = _netz(d).get_aabb()
	return masse[d]


## Darf an diesem Punkt etwas stehen? Weder Straße, Grundfläche, Bauplatz, Weg zur Tür, Schild noch Laterne
func frei(p: Vector3) -> bool:
	if LP.strasse_abst(p) < 0.3 or main.lplan.flaeche(p, "", 0.12) != "" or LP.flaeche_frei(p) >= 0 or LP.schild_nah(p, 1.5) or FAHRWEG.streift(main, p):
		return false
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		var l := Vector2(p.x - float(e[0]), p.z - float(e[1])).rotated(deg_to_rad(float(e[2])))
		if absf(l.x) < 1.35 and l.y < -float(e[4]) * 0.5 and l.y > -float(e[4]) * 0.5 - maxf(3.0, LP.tuerweg(e)):
			return false
	for l in platz_lat + torfuesse:
		if (l as Vector3).distance_to(p) < 0.9:
			return false
	if main.viertel:
		for t in main.viertel.laternen_weg + main.viertel.laternen_fest:
			if (t as Transform3D).origin.distance_to(p) < 0.9:
				return false
	return true


func _passt(xf: Transform3D, ab: AABB) -> bool:
	for i in [0, 1, 4, 5]:
		var e := ab.get_endpoint(i)
		if not frei(xf * Vector3(e.x, 0, e.z)):
			return false
	return frei(xf.origin) and not main.lplan.deko_nah(xf * Vector3(ab.get_center().x, 0, ab.get_center().z), Vector2(ab.size.x, ab.size.z).length() * 0.5)


## Mit dem Rücken an die Hauswand: erst die Seiten von vorn nach hinten, dann vorn an den Ecken
func _stellen(k: String, d: String) -> void:
	var e: Array = LP.PLAN[k]
	var ab := _mass(d)
	var haus := Transform3D(Basis(Vector3.UP, LP.dreh(k)), LP.ort(k))
	var hw := float(e[3]) * 0.5
	var ht := float(e[4]) * 0.5
	var erst := 1.0 if hash(k + d) % 2 == 0 else -1.0
	var versuche := []
	var z := -ht + ab.size.x * 0.5 + 0.2
	while z < ht:
		for s in [erst, -erst]:
			versuche.append([Vector3(s * (hw + ab.end.z + 0.2), 0, z), -s * PI / 2])
		z += 0.6
	if d == "Waescheleine":   # Wäsche hängt hinten, vorn verdeckt sie das Schild
		versuche = versuche.filter(func(v): return v[0].z > 0.0)
		versuche.reverse()
	for i in 0 if d == "Waescheleine" else 4:
		for s in [erst, -erst]:
			versuche.append([Vector3(s * (hw - ab.size.x * 0.5 - i * 0.5), 0, -ht - ab.end.z - 0.2), 0.0])
	for v in versuche:
		var xf := haus * Transform3D(Basis(Vector3.UP, float(v[1])), v[0])
		if _passt(xf, ab):
			_merken(d, k, xf, ab)
			return


## Runde 215: Bänke und Blumenkästen an allen Straßen (nur nicht am Rundweg), das Gesicht zum Weg
func _wegreihe() -> void:
	var nr := 0
	var rest := 0.0
	for l in LP.linien():
		if l[2] == LP.RUND_B:
			continue
		var lang: Vector3 = (l[1] - l[0]).normalized()
		var quer := Vector3(-lang.z, 0, lang.x)
		var weite: float = l[0].distance_to(l[1])
		while rest < weite:
			for s in [-1.0, 1.0]:
				var d: String = REIHE[nr % REIHE.size()]
				var ab := _mass(d)
				for i in 8:   # steht dort etwas, rückt es ein Stück weiter
					var p: Vector3 = l[0] + lang * (rest + i * 0.75) + quer * s * (float(l[2]) * 0.5 + 0.35 - ab.position.z)
					if p.distance_to(LP.MITTE) < LP.PLATZ_R + 7.0 or p.distance_to(LP.MITTE) > LP.TOR_X - 1.0:   # am Platz stehen Schneemänner, Kürbisse und Blumen (campjahr.gd)
						continue
					var xf := Transform3D(Basis.looking_at(-quer * s), p)
					if _passt(xf, ab) and main.lplan.flaeche(p, "", 1.8) == "":   # Ausbauten ragen vorn über die Grundfläche
						_merken(d, LP.viertel_bei(p), xf, ab)
						nr += 1
						break
			rest += REIHE_ABST
		rest -= weite


func _merken(d: String, k: String, xf: Transform3D, ab: AABB) -> void:
	stellen.append([d, k, xf])
	main.lplan.deko.append([xf * Vector3(ab.get_center().x, 0, ab.get_center().z), Vector2(ab.size.x, ab.size.z).length() * 0.5])
	if d == "Huehnerstall":
		stall = xf * Vector3(0, 0, -2.6)


func _fahne(f: Array) -> void:
	var ab := _mass("Mast")
	for n in 80:  # rückt am Kreis entlang (dann etwas weiter innen oder außen), bis der Platz frei ist
		var i := n % 20
		var a := deg_to_rad(float(f[1]) + (1.0 if i % 2 else -1.0) * ceilf(i * 0.5) * 2.2)
		var xf := Transform3D(Basis(), LP.MITTE + Vector3(cos(a), 0, sin(a)) * (float(f[0]) + [0.0, -1.2, 1.2, 2.4][n / 20]))
		var tuch: Vector3 = xf.origin + Vector3(0.9, 0, 0).rotated(Vector3.UP, 0.5)  # das Tuch weht nicht durch ein Tafel-Schild
		if _passt(xf, ab) and LP.gruppen_pfosten().all(func(p): return p.distance_to(tuch) > 2.3):
			_merken("Mast", LP.viertel_bei(xf.origin), xf, ab)
			return


func _kollision() -> void:
	var k := StaticBody3D.new()
	k.name = "CampDekoKoerper"
	main.add_child(k)
	for s in stellen:
		var ab := _mass(s[0])
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var h: float = 2.5 if s[0] == "Mast" else HOCH.get(s[0], ab.size.y)
		bs.size = Vector3(0.3, h, 0.3) if s[0] in ["Mast", "Staffelei", "Angelzeug"] else Vector3(ab.size.x * 0.92, h, ab.size.z * 0.92)
		cs.shape = bs
		var m := ab.get_center() if bs.size.x > 0.3 else Vector3.ZERO
		cs.transform = (s[2] as Transform3D) * Transform3D(Basis(), Vector3(m.x, h * 0.5, m.z))
		k.add_child(cs)


# ---------------------------------------------------------------- Meshes

## Viele Teile -> ein Mesh mit höchstens zwei Materialien (Bretter mit Textur, alles andere glatt), Farbe je Ecke
## Runde 216: gleiche Ecken nur einmal (vorher drei je Dreieck, das Handy rechnete jede), und am Handy dieselben Teile noch einmal als einfache Fern-Form (fern.gd)
func _backen(teile: Array, glatt := false, tausch := {}) -> ArrayMesh:
	var genau := [[], []]
	var fern := [[], []]
	var hat_fern: bool = main.mobile and teile.any(func(t): return FERN.hat(t[0]))
	for t in teile:
		var me: Mesh = t[0]
		for si in me.get_surface_count():
			var sm := me.surface_get_material(si) as StandardMaterial3D
			var i := 1 if not glatt and sm and sm.albedo_texture and sm.resource_name.contains("Wood") else 0
			var farbe: Color = tausch.get(sm.resource_name, sm.albedo_color) if sm else Color(0.4, 0.65, 0.8)
			farbe = farbe.lightened(0.14).srgb_to_linear() * 1.3  # ohne Textur und klein: etwas heller, sonst versinkt es
			var a := preload("res://flaechen.gd").lies(me, si)
			_dazu(genau[i], a, t[1], farbe)
			if hat_fern:
				var fl: Array = FERN.flaeche(me, si)
				_dazu(fern[i], fl if fl.size() else a, t[1], farbe)
	var am := ArrayMesh.new()
	var formen := []
	for i in 2:
		if genau[i].is_empty():
			continue
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, genau[i])
		am.surface_set_material(am.get_surface_count() - 1, [matt, bretter][i])
		formen.append(fern[i])
	if hat_fern:
		am.set_meta("fern", formen)
	return am


## Fläche a an der Stelle xf an die Listen in arr hängen
func _dazu(arr: Array, a: Array, xf: Transform3D, farbe: Color) -> void:
	if arr.is_empty():
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array()
		arr[Mesh.ARRAY_NORMAL] = PackedVector3Array()
		arr[Mesh.ARRAY_COLOR] = PackedColorArray()
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ab: int = arr[Mesh.ARRAY_VERTEX].size()
	arr[Mesh.ARRAY_VERTEX].append_array(xf * vs)
	arr[Mesh.ARRAY_NORMAL].append_array(Transform3D(xf.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var alt = a[Mesh.ARRAY_COLOR]
	var farben := PackedColorArray()
	farben.resize(vs.size())
	farben.fill(farbe)
	if alt != null:
		for q in vs.size():
			farben[q] = farbe * alt[q]
	arr[Mesh.ARRAY_COLOR].append_array(farben)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate() if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
	for q in idx.size():
		idx[q] += ab
	arr[Mesh.ARRAY_INDEX].append_array(idx)


## Am Handy in kleineren Stücken: was hinter der Kamera liegt, fällt weg, und was weit weg ist, bekommt die Fern-Form (Runde 216)
func _stueck(o: Vector3) -> String:
	if main.mobile:
		return "%d_%d" % [floori((o.x - LP.MITTE.x) / DEKO_FELD), floori((o.z - LP.MITTE.z) / DEKO_FELD)]
	return "%s_%d" % [LP.viertel_bei(o), int(Vector2(o.x - LP.MITTE.x, o.z - LP.MITTE.z).length() > LP.RING_R)]


func _dinge_bauen() -> void:
	var je := {}
	for s in stellen:
		var me: Mesh = _netz(s[0])
		if s[0] == "Waescheleine":  # Update 223: die Wäsche selbst hängt extra, bei Regen wird sie hereingeholt
			me = preload("res://regenleute.gd").teilen(me)[0]
		var o: Vector3 = (s[2] as Transform3D).origin
		var q := _stueck(o)
		if not je.has(q):
			je[q] = []
		je[q].append([me, s[2]])
	for k in LP.SCHMUCK:   # die Steinkreise für eigene Sachen (schmuckplatz.gd)
		var e: Array = LP.SCHMUCK[k]
		var o := Vector3(e[0], 0, e[1])
		var q := _stueck(o)
		je.get_or_add(q, []).append([main.glb_mesh(NEU, "Schmuckplatz"), Transform3D(Basis(Vector3.UP, deg_to_rad(e[2])), o)])
	for q in je:
		var mi := MeshInstance3D.new()
		mi.name = "CampDeko_" + q
		mi.set_meta("fest", true)
		mi.mesh = _backen(je[q])
		main.add_child(mi)


const GRAS_FELD := 28.0
const BUNT_FELD := 56.0

## Grasbüschel, Blumen und Steine an Wegrändern und Hauswänden: nimmt der Kante die Härte
func _wegrand() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var arten := {}
	var g: Mesh = main.glb_mesh(GLB, "Randgras")
	var bl: Mesh = main.glb_mesh(GLB, "Randblume")
	arten["gras"] = _backen([[g, Transform3D()]], true, {"TintGras": Color.WHITE})
	arten["gelb"] = _backen([[bl, Transform3D()]], true, {"TintBlueteWeiss": Color(1.0, 0.82, 0.25)})
	arten["rosa"] = _backen([[bl, Transform3D()]], true, {"TintBlueteWeiss": Color(0.95, 0.5, 0.65)})
	arten["weiss"] = _backen([[bl, Transform3D()]], true, {"TintBlueteWeiss": Color(1.0, 0.98, 0.92)})
	arten["steinA"] = _backen([[main.glb_mesh(GLB, "SteinA"), Transform3D()]], true)
	arten["steinB"] = _backen([[main.glb_mesh(GLB, "SteinB"), Transform3D()]], true)
	var je := {}  # "art|Viertel" -> [Transform3D]
	var setze := func(p: Vector3, nur_gras: bool) -> void:
		var w := rng.randf()
		var art := "gras"
		if not nur_gras and w > 0.72:
			art = "steinA" if w > 0.93 else ("steinB" if w > 0.86 else ["gelb", "rosa", "weiss"][int(absf(p.x * 0.11 + p.z * 0.07)) % 3])  # Blumen wachsen in Farb-Gruppen
		var gr := rng.randf_range(0.85, 1.5) if art == "gras" else rng.randf_range(0.8, 1.2)
		var key: String = art + "|" + LP.viertel_bei(p)
		if main.mobile and art == "gras":  # Runde 210: 1800 Büschel lagen in vier Stücken und wurden am Handy immer alle gezeichnet, auch von Zone 1 aus
			key += "|%d|%d" % [floori((p.x - LP.MITTE.x) / GRAS_FELD), floori((p.z - LP.MITTE.z) / GRAS_FELD)]
		if not je.has(key):
			je[key] = []
		je[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * gr), p))
	for i in 24000:
		var p := LP.MITTE + Vector3(rng.randf_range(-84, 84), 0, rng.randf_range(-84, 84))
		var d := LP.strasse_abst(p)
		if d > 0.1 and d < 0.8 and d < 0.2 + noise(p) * 0.8 and main.lplan.flaeche(p, "", 0.1) == "" and not main.lplan.deko_nah(p, 0.2) and frei_weg(p):
			setze.call(p, false)
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		if e[6] == "mitte":
			continue
		var xf := Transform3D(Basis(Vector3.UP, LP.dreh(k)), LP.ort(k))
		var hw := float(e[3]) * 0.5
		var ht := float(e[4]) * 0.5
		for i in int((hw + ht) * 2.6):
			var u := rng.randf() * (hw * 2.0 + ht * 4.0)  # drei Seiten, vorn bleibt der Eingang frei
			var l := Vector3(-hw + u, 0, ht + 0.2) if u < hw * 2.0 else Vector3((hw + 0.2) * (1.0 if u < hw * 2.0 + ht * 2.0 else -1.0), 0, fmod(u - hw * 2.0, ht * 2.0) - ht)
			var p := xf * l
			if LP.strasse_abst(p) > 0.1 and main.lplan.flaeche(p, "", 0.05) == "" and not main.lplan.deko_nah(p, 0.2) and frei_weg(p):
				setze.call(p, true)
	var bunt := {}  # Feld -> SurfaceTool
	for key in je:
		var art: String = key.get_slice("|", 0)
		if main.mobile and art != "gras":  # Runde 215: fünf Arten in vier Vierteln waren zwanzig Aufrufe, je Feld ein Netz ist im Bild etwa vier
			for xf: Transform3D in je[key]:
				var feld := Vector2i(floori((xf.origin.x - LP.MITTE.x) / BUNT_FELD), floori((xf.origin.z - LP.MITTE.z) / BUNT_FELD))
				if not bunt.has(feld):
					bunt[feld] = SurfaceTool.new()
				bunt[feld].append_from(arten[art], 0, xf)
			continue
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Wegrand_" + key.replace("|", "_")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = art == "gras"
		mm.mesh = arten[art]
		mm.instance_count = je[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, je[key][i])
			if mm.use_colors:
				mm.set_instance_color(i, [Color(0.36, 0.6, 0.22), Color(0.46, 0.68, 0.26), Color(0.3, 0.52, 0.2)][i % 3])
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key.count("|") > 1:
			mmi.visibility_range_end = 60.0
		main.add_child(mmi)
	for feld in bunt:
		var mi := MeshInstance3D.new()
		mi.name = "Wegrand_bunt_%d_%d" % [feld.x, feld.y]
		mi.set_meta("fest", true)
		mi.mesh = bunt[feld].commit()
		mi.mesh.surface_set_material(0, matt)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(mi)


func noise(p: Vector3) -> float:
	return 0.5 + 0.5 * sin(p.x * 0.9 + sin(p.z * 0.7) * 1.4) * cos(p.z * 0.8 + p.x * 0.23)


## Kein Büschel mitten auf dem Trampelpfad zur Tür
func frei_weg(p: Vector3) -> bool:
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		var l := Vector2(p.x - float(e[0]), p.z - float(e[1]))
		if l.length_squared() > 420.0:
			continue
		l = l.rotated(deg_to_rad(float(e[2])))
		if absf(l.x) < 1.5 and l.y < 0.0 and l.y > -float(e[4]) * 0.5 - LP.TUERWEG_MAX:
			return false
	return true


## Update 159 Camp-Farben: alle Fahnen in einer Farbe (durchsichtig = Farbe vom Viertel)
func streichen(c: Color) -> void:
	var masten := stellen.filter(func(s): return s[0] == "Mast")
	for i in masten.size():
		fahnen.multimesh.set_instance_color(i, (c if c.a > 0.0 else (LP.VIERTEL[masten[i][1]][1] as Color).lightened(0.2)).srgb_to_linear())


func _fahnen_bauen() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in 8:
		for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u := (x + float(q[0])) / 8.0
			st.set_uv(Vector2(u, 1.0 - q[1]))
			st.add_vertex(Vector3(0.05 + u * 1.7, (float(q[1]) - 1.0) * 0.95, 0))
	st.generate_normals()
	var sh := Shader.new()
	sh.code = FAHNE_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	st.set_material(m)
	var masten := stellen.filter(func(s): return s[0] == "Mast")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = masten.size()
	for i in masten.size():
		var o: Vector3 = (masten[i][2] as Transform3D).origin
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 0.5), o + Vector3(0, 5.3, 0)))
		mm.set_instance_color(i, (LP.VIERTEL[masten[i][1]][1] as Color).lightened(0.2).srgb_to_linear())
	var mmi := MultiMeshInstance3D.new()
	fahnen = mmi
	mmi.name = "CampFahnen"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(mmi)


const KETTE_H := 4.0

## Lichterketten: Platz (von Laterne zu Laterne, die Tore bleiben frei) und Biergarten der Taverne
func _ketten() -> void:
	var paare := []
	var r: float = main.campwege.PLATZ_R + 0.9
	const N := preload("res://campwege.gd").LATERNEN
	for i in N:
		if i % (N / 4) == N / 4 - 1:   # über den vier Straßen bleibt es frei
			continue
		var a := (i + 0.5) * TAU / N
		var enden := []
		for w in [a, a + TAU / N]:  # an der Laterne, auch wenn sie ein Stück weitergerückt ist
			var p: Vector3 = LP.MITTE + Vector3(cos(w), 0, sin(w)) * r
			for q in platz_lat:
				p = q if q.distance_to(p) < 3.6 else p
			enden.append(p + Vector3(0, KETTE_H, 0))
		paare.append(enden + [0.2])
	if main.funktionen and main.funktionen.taverne and main.funktionen.taverne.node:
		var t: Transform3D = main.funktionen.taverne.node.global_transform
		var ecken := [Vector3(-4.0, 3.2, 1.1), Vector3(-4.6, 2.95, -8.6), Vector3(4.6, 2.95, -8.6), Vector3(4.6, 2.95, -1.0), Vector3(4.0, 3.2, 1.1)]
		for i in 4:
			paare.append([t * ecken[i], t * ecken[i + 1], 0.38 if i % 2 == 0 else 0.45])
	var kabel := SurfaceTool.new()
	kabel.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N / 4 * 3:  # Stange an der Laterne, damit die Kette über den Tafeln hängt statt davor
		for p in [paare[i][0], paare[i][1]]:
			kabel.append_from(BoxMesh.new(), 0, Transform3D(Basis.from_scale(Vector3(0.09, KETTE_H, 0.09)), p - Vector3(0, KETTE_H * 0.5, 0)))
	var birnen := SurfaceTool.new()
	birnen.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bm := BoxMesh.new()
	var km := SphereMesh.new()
	km.radius = 0.085
	km.height = 0.2
	km.radial_segments = 6
	km.rings = 3
	for q in paare:
		var n := maxi(4, int((q[0] as Vector3).distance_to(q[1]) / 0.9))
		var alt: Vector3 = q[0]
		for i in range(1, n + 1):
			var f := float(i) / n
			var p: Vector3 = (q[0] as Vector3).lerp(q[1], f) - Vector3(0, 4.0 * f * (1.0 - f) * float(q[2]), 0)
			kabel.append_from(bm, 0, Transform3D(Basis.looking_at(p - alt) * Basis.from_scale(Vector3(0.025, 0.025, alt.distance_to(p))), (p + alt) * 0.5))
			if i < n:
				birnen.append_from(km, 0, Transform3D(Basis(), p - Vector3(0, 0.12, 0)))
			alt = p
	var dunkel := StandardMaterial3D.new()
	dunkel.albedo_color = Color(0.16, 0.12, 0.1)
	var hell := StandardMaterial3D.new()
	hell.resource_name = "Lichterkette"
	hell.albedo_color = Color(1.0, 0.82, 0.5)
	hell.emission_enabled = true
	hell.emission = GLUT
	lampen.append(hell)
	kabel.set_material(dunkel)
	birnen.set_material(hell)
	var mi := MeshInstance3D.new()
	mi.name = "Lichterketten"
	mi.set_meta("fest", true)  # Runde 215: liegt am Nullpunkt der Welt, netze.gd hielt das für weit weg vom Camp
	mi.mesh = birnen.commit(kabel.commit())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(mi)


# ---------------------------------------------------------------- Hühner

func _huehner_bauen() -> void:
	if stall == Vector3.INF:
		return
	var je := []
	for a in ["Huhn", "HuhnWeiss"]:
		je.append([_backen([[main.glb_mesh(GLB, a), Transform3D()]], true), _backen([[main.glb_mesh(GLB, a + "Kopf"), Transform3D()]], true)])
	for i in HUHN_N:
		var n := MeshInstance3D.new()
		n.name = "Huhn%d" % i
		n.mesh = je[i % 2][0]
		main.add_child(n)
		n.global_position = _huhn_ziel()
		n.rotation.y = randf() * TAU
		n.scale = Vector3.ONE * randf_range(0.9, 1.1)
		var kopf := MeshInstance3D.new()
		kopf.name = "HuhnKopf"
		kopf.mesh = je[i % 2][1]
		kopf.position = Vector3(0, 0.38, -0.13)
		n.add_child(kopf)
		for m in [n, kopf]:
			m.visibility_range_end = 60.0
		main.laufregel.dazu(n, 1.2, {"huepft": true})
		huehner.append({"n": n, "kopf": kopf, "ziel": n.global_position, "t": randf() * 4.0})


func _huhn_ziel() -> Vector3:
	for i in 12:
		var p := stall + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		if frei(p) and not main.lplan.deko_nah(p, 0.35):
			return p
	return stall


## Picken, trippeln, stehen. Kommt jemand nah, laufen sie ein Stück weg
func _huehner(delta: float, ich: Vector3) -> void:
	for h in huehner:
		var n: Node3D = h.n
		var kopf: Node3D = h.kopf
		h.t = float(h.t) - delta
		var d: Vector3 = h.ziel - n.global_position
		d.y = 0.0
		var flucht := n.global_position.distance_to(ich) < 1.6
		if flucht and d.length() < 0.3:
			var weg := n.global_position + (n.global_position - ich).normalized() * 2.2
			weg.y = 0.0
			h.ziel = weg if frei(weg) and not main.lplan.deko_nah(weg, 0.35) else _huhn_ziel()
		if d.length() > 0.08:
			var v := 2.6 if flucht else 0.8
			var vor := n.global_position
			n.global_position = main.lplan.geh(h, vor, vor + d, v * delta, delta)
			if h.fest:
				h.ziel = _huhn_ziel()
			if n.global_position != vor:
				d = n.global_position - vor
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 8.0))
			n.position.y = absf(sin(float(h.t) * 14.0)) * 0.035
			kopf.rotation.x = 0.0
			kopf.position.z = -0.13 + sin(float(h.t) * 14.0) * 0.03
		elif float(h.t) > 0.0:
			var p := maxf(0.0, sin(float(h.t) * 7.0)) * float(sin(float(h.t) * 1.3) > -0.2)
			kopf.rotation.x = -p * 1.25  # Schnabel (vorn = -Z) auf den Boden
			kopf.position.y = 0.38 - p * 0.1
		else:
			h.t = randf_range(3.0, 8.0)
			h.ziel = _huhn_ziel()


# ---------------------------------------------------------------- Nacht

## Nachts im Camp: Umgebungslicht wärmer und etwas heller, damit Häuser keine schwarzen Umrisse sind (nach welt2/zonen.licht)
func licht(tag: float) -> void:
	if main.local_player == null or not is_instance_valid(main.local_player):
		return
	var weit: float = main._flat(main.local_player.global_position).distance_to(LP.MITTE)
	var k := (1.0 - tag) * smoothstep(110.0, 80.0, weit)
	var e: Environment = main.env_res
	e.ambient_light_sky_contribution = lerpf(e.ambient_light_sky_contribution, 0.45, k)
	e.ambient_light_color = e.ambient_light_color.lerp(Color(0.6, 0.47, 0.44), k)
	e.ambient_light_energy += 0.35 * k


## Lichtflecken unter Laternen und vor Türen als Bild für den Boden-Shader (kostet kein echtes Licht)
func licht_neu() -> void:
	if headless or main.boden_mat == null:
		return
	const N := int(LP.MASKE_M)
	var feld := PackedFloat32Array()
	feld.resize(N * N)
	var quellen := []
	for t in main.viertel.laternen_weg + main.viertel.laternen_fest:
		quellen.append([(t as Transform3D).origin, 5.0, 0.9])
	for p in platz_lat:
		quellen.append([p, 5.5, 0.8])
	quellen.append([LP.MITTE, 17.0, 0.9])
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		if e[6] != "mitte" and float(e[3]) * float(e[4]) > 28.0 and not str(k).begins_with("MeinBaum"):
			quellen.append([LP.ort(k) + Basis(Vector3.UP, LP.dreh(k)) * Vector3(0, 0, -float(e[4]) * 0.5 - 0.6), 5.0, 0.65])
	for q in quellen:
		var c: Vector3 = q[0] - LP.MITTE + Vector3(N, 0, N) * 0.5
		var r: float = q[1]
		for x in range(maxi(0, floori(c.x - r)), mini(N, ceili(c.x + r))):
			for z in range(maxi(0, floori(c.z - r)), mini(N, ceili(c.z + r))):
				var f := clampf(1.0 - Vector2(x + 0.5 - c.x, z + 0.5 - c.z).length() / r, 0.0, 1.0)
				feld[z * N + x] = minf(1.0, feld[z * N + x] + f * f * (3.0 - 2.0 * f) * float(q[2]))
	var bytes := PackedByteArray()
	bytes.resize(N * N)
	for i in feld.size():
		bytes[i] = int(feld[i] * 255.0)
	main.boden_mat.set_shader_parameter("licht", ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_R8, bytes)))


## Runde 215: ein einziger Rauch für alle Schornsteine (Taverne und fertige Häuser), er steigt nur bei denen auf, die nah sind
func _schlote(da: Vector3) -> void:
	var orte := PackedVector3Array([LP.ort("Taverne") + Basis(Vector3.UP, LP.dreh("Taverne")) * Vector3(3.8, 10.6, 5.4)])  # Mitte vom krummen Schornstein
	for i in main.haus.grund.size() if main.haus else 0:
		var g: Dictionary = main.haus.grund[i]
		if int(g.st) == 3:
			if not schlot_h.has(i):
				var h := 0.0
				for v in main.haus.haus_mesh(main.haus.MESH[3], i).get_faces():
					h = maxf(h, v.y) if Vector2(v.x - 1.15, v.z - 1.2).length() < 0.4 else h
				schlot_h[i] = h
			orte.append(g.haus.global_transform * Vector3(1.15, schlot_h[i], 1.2))
	var nah := PackedVector3Array()
	for o in orte:
		if da.distance_squared_to(o) < 6400.0:
			nah.append(o - LP.MITTE)
	rauch.emitting = not nah.is_empty()
	if nah != schlote and not nah.is_empty():
		schlote = nah
		rauch.emission_points = nah
		rauch.amount = 12 + 6 * (nah.size() - 1)


func _lampen_suchen() -> void:
	var neu: Array = main._glb_cache.keys().slice(dateien if dateien < main._glb_cache.size() else 0)  # nur was seit dem letzten Mal dazukam
	dateien = main._glb_cache.size()
	for f in neu:
		for k in main._glb_cache[f]:
			var me = main._glb_cache[f][k]  # Mesh oder Lage ("@pos")
			if not me is Mesh:
				continue
			for i in me.get_surface_count():
				var m: StandardMaterial3D = me.surface_get_material(i) as StandardMaterial3D
				if m and m.emission_enabled and m.resource_name in LAMPEN and not m in lampen:
					lampen.append(m)
					if m.albedo_color.r > m.albedo_color.b * 1.3:  # bunte Birnen behalten ihre Farbe
						m.emission = GLUT * maxf(m.emission.r, 0.5)
						m.albedo_color = m.albedo_color.lerp(Color(1.0, 0.62, 0.22), 0.6)
	nacht = -1.0


var fenster_warm := -1.0


func _process(delta: float) -> void:
	if headless or matt == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if stall != Vector3.INF and cam.global_position.distance_squared_to(stall) < 1600.0:
		_huehner(delta, main.local_player.global_position if main.local_player else Vector3.INF)
	takt -= delta
	if takt > 0.0:
		return
	takt = 0.4
	_schlote(cam.global_position)
	if main._glb_cache.size() != dateien:
		_lampen_suchen()
	var h := clampf(0.5 + 2.0 * cos(main.day_time * TAU), 0.0, 1.0)  # 0 Tag, 1 Nacht (wie main._update_daylight)
	var warm: float = main.funktionen.laternenlauf.glut() if main.funktionen and main.day_time > 0.5 else h  # Update 224: in den Fenstern wird es warm, während die Kinder durchs Dorf laufen
	if absf(h - nacht) > 0.01 or absf(warm - fenster_warm) > 0.01:
		nacht = h
		fenster_warm = warm
		for m in lampen:
			(m as StandardMaterial3D).emission_energy_multiplier = lerpf(TAG_E, NACHT_E, warm)
		main.boden_mat.set_shader_parameter("nacht", h)


## Selbsttest: alles steht frei, kein Ding im anderen
func pruef() -> Array:
	var out := []
	if stellen.size() < 60:
		out.append("campschmuck nur %d Dinge" % stellen.size())
	if stall == Vector3.INF:
		out.append("campschmuck ohne Hühnerstall")
	for s in stellen:
		if not frei((s[2] as Transform3D).origin):
			out.append("campschmuck %s bei %s im Weg" % [s[0], s[1]])
	return out
