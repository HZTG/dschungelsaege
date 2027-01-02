extends Node
## Update 109 "Welt/Camp größer, lebendiger, schöner" (Adrian: das Camp ist zu eng).
## Holzfäller-Viertel: eine gerodete Lichtung süd-südwestlich vom Lagerfeuer, mit Zaun, Tor, zwei Blockhütten,
## Holzstapeln, Sägebock, Hackklotz, Werkzeugständer, Wäscheleine mit Holzfäller-Hemden und einem freien Bauplatz
## in der Mitte. Der Weg vom Camp führt durchs Westtor/Südtor her.
## Dazu im ganzen Camp: Laternen an den Wegen (MultiMesh, Kerzen flackern, nachts leuchten die nächsten),
## Glühwürmchen in der Nacht (ein GPU-Partikel-Schwarm). Alles low-poly mit Kanten und Pixel-Textur (main._mat).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const WINKEL := PI / 2      # Richtung vom Camp-Mittelpunkt (atan2(z, x)): Update 132 vor dem Südtor
const ABST := 93.0
const HX := 15.0           # halbe Breite (lokal x)
const HZ := 10.0           # halbe Tiefe (lokal z, +z zeigt vom Camp weg)
const TOR_B := 3.0         # halbe Torbreite
const LICHT_N := 6         # so viele echte Lichter wandern nachts zu den nächsten Laternen
const LAT_ABST := 9.0      # Laternen an den Wegen ungefähr alle 9 m
const NAME := "Holzfällerviertel"

var node: Node3D
var mitte := Vector3.ZERO
var baeume := PackedInt32Array()
var gerodet := false
var weg_stand := 0
var weg_baeume := PackedInt32Array()
var laternen_fest: Array = []   # Transform3D (Welt) der Laternen im Viertel
var laternen_weg: Array = []    # an den Camp-Wegen (folgen den Wegen)
var lat_mms := {}  # Viertel -> Laternen dort. Eine für alle hieße: alle zeichnen, auch die hinter einem
var lat_mesh: ArrayMesh
var glas: StandardMaterial3D
var kerze: StandardMaterial3D   # Flamme in den Laternen
var fenster: StandardMaterial3D
var lichter: Array = []
var lat_dunkel: ArrayMesh       # dieselbe Laterne, nicht angezündet
var brennen := 0                # so viele Laternen brennen gerade
var schwarm: GPUParticles3D
var wege_key := ""
var acc := 0.0
var flacker := 0.0
var roden_t := 0.0
var mats := {}


func _mat(name: String, c: Color) -> StandardMaterial3D:
	if not mats.has(name):
		mats[name] = main._mat(c)
	return mats[name]


## Liegt p im Viertel (rand = Abstand zum Zaun)?
func drin(p: Vector3, rand := 2.5) -> bool:
	if node == null:
		return false
	var l: Vector3 = node.global_transform.affine_inverse() * p
	return absf(l.x) < HX - rand and absf(l.z) < HZ - rand


func tor_pos() -> Vector3:
	return node.global_transform * Vector3(0, 0, -HZ - 2.0)


func bauen() -> void:
	mitte = main.CENTER + Vector3(cos(WINKEL), 0, sin(WINKEL)) * ABST
	node = Node3D.new()
	node.name = "HolzfaellerViertel"
	main.add_child(node)
	node.global_position = mitte
	var raus: Vector3 = (mitte - main.CENTER).normalized()
	node.rotation.y = atan2(raus.x, raus.z)  # lokal +Z zeigt vom Camp weg, das Tor liegt bei -Z
	glas = StandardMaterial3D.new()
	glas.albedo_color = Color(1, 0.66, 0.26)
	glas.emission_enabled = true
	glas.emission = Color(1.0, 0.4, 0.08)  # Runde 210: Bernstein, die helle Flamme sitzt davor
	glas.emission_energy_multiplier = 0.3
	fenster = glas.duplicate()
	kerze = glas.duplicate()
	kerze.albedo_color = Color(1.0, 0.9, 0.55)
	kerze.emission = Color(1.0, 0.72, 0.3)
	_boden()
	_zaun()
	_tor()
	var koerper := StaticBody3D.new()
	node.add_child(koerper)
	_huette(Vector3(-9.8, 0, 5.8), koerper)
	_huette(Vector3(9.8, 0, 5.8), koerper)
	_stapel(koerper)
	_saegebock(Vector3(6.8, 0, -5.4), koerper)
	_hackklotz(Vector3(-8.2, 0, -5.4), koerper)
	_staender(Vector3(0, 0, 8.9), koerper)
	_waesche(koerper)
	_bank(Vector3(HX - 1.0, 0, 0.5), -PI / 2, koerper)
	_bank(Vector3(-HX + 1.0, 0, -5.6), PI / 2, koerper)
	for lp in [Vector3(-4.3, 0, -HZ + 1.0), Vector3(4.3, 0, -HZ + 1.0), Vector3(-6.4, 0, 2.2), Vector3(6.4, 0, 2.2), Vector3(-HX + 1.0, 0, -7.8), Vector3(HX - 1.0, 0, -7.6)]:
		laternen_fest.append(node.global_transform * Transform3D(Basis(), lp))
	_laternen_mesh()
	for v in main.LP.VIERTEL if not main.mobile else range(16):  # Runde 216: am Handy in Feldern von 48 m, die weiten nur mit der einfachen Form
		var mi := MultiMeshInstance3D.new()
		mi.name = "Laternen_%s" % v
		mi.set_meta("camp_mm_licht", true)  # --u109check prüft die Laternen; Wege weichen ihnen nicht aus (sie folgen den Wegen)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if main.mobile:
			mi.visibility_range_end = 110.0
		main.add_child(mi)
		lat_mms[v] = mi
	_laternen_setzen()
	_schild_bauplatz()
	if not headless:
		for i in LICHT_N:
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.72, 0.4)
			l.omni_range = 7.5
			l.light_energy = 1.15
			l.visible = false
			main.add_child(l)
			lichter.append(l)
		_schwarm()
	if main.campwege:
		main.campwege.mehr[NAME] = tor_pos()


# ---------------------------------------------------------------- Bausteine

func _zyl(r: float, h: float, segs := 7, r_oben := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r_oben < 0.0 else r_oben
	c.bottom_radius = r
	c.height = h
	c.radial_segments = segs
	c.rings = 0
	return c


func _kiste(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


## Dreiecks-Prisma (Giebel): Spitze oben, Grundseite unten bei y=0, Tiefe entlang z
func _prisma(w: float, h: float, d: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := [Vector3(-w / 2, 0, -d / 2), Vector3(w / 2, 0, -d / 2), Vector3(0, h, -d / 2)]
	var b := [Vector3(-w / 2, 0, d / 2), Vector3(w / 2, 0, d / 2), Vector3(0, h, d / 2)]
	for tri in [[a[0], a[2], a[1]], [b[0], b[1], b[2]], [a[0], b[0], b[2]], [a[0], b[2], a[2]], [a[1], a[2], b[2]], [a[1], b[2], b[1]], [a[0], a[1], b[1]], [a[0], b[1], b[0]]]:
		for v in tri:
			st.set_uv(Vector2(v.x + v.z, v.y))
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Viele Teile mit wenigen Materialien zu einem Mesh (eine Zeichnung je Material), flache Normalen = Kanten
func _verschmelzen(teile: Array) -> ArrayMesh:
	var je := {}
	for t in teile:
		if not je.has(t[2]):
			je[t[2]] = []
		je[t[2]].append(t)
	var am := ArrayMesh.new()
	for m in je:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in je[m]:
			st.append_from(t[0], 0, t[1])
		st.deindex()
		st.generate_normals()
		st.set_material(m)
		st.commit(am)
	return am


func _xf(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot), pos)


func _instanz(am: Mesh, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = am
	node.add_child(mi)
	return mi


func _kollision(k: StaticBody3D, size: Vector3, pos: Vector3, ry := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = Transform3D(Basis(Vector3.UP, ry), pos + Vector3(0, size.y * 0.5, 0))
	k.add_child(cs)


func _boden() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Boden"
	mi.mesh = _zyl(1.0, 0.03, 11)
	mi.material_override = _mat("boden", Color(0.42, 0.32, 0.21))
	mi.scale = Vector3(HX + 0.8, 1, HZ + 0.8)
	mi.position = Vector3(0, 0.02, 0)  # oben 0.035: über den Wegen (0.02), kein Flimmern
	node.add_child(mi)
	var weg := MeshInstance3D.new()  # Bretter-Weg vom Tor zur Mitte
	weg.name = "Bretterweg"
	var bt := []
	for i in 8:
		bt.append([_kiste(Vector3(2.0, 0.04, 0.45)), _xf(Vector3(randf_range(-0.06, 0.06), 0.055, -HZ + 0.4 + i * 0.62), Vector3(0, randf_range(-0.05, 0.05), 0)), _mat("hell", Color(0.68, 0.5, 0.3))])
	weg.mesh = _verschmelzen(bt)
	node.add_child(weg)


## Zaun rundherum (Tor-Lücke vorne): Pfosten und Latten als MultiMesh
func _zaun() -> void:
	var pfosten := []
	for x in range(-int(HX), int(HX) + 1, 2):
		pfosten.append(Vector3(x, 0, HZ))
		if absf(x) > TOR_B + 0.5:
			pfosten.append(Vector3(x, 0, -HZ))
	for z in range(-int(HZ) + 2, int(HZ) - 1, 2):
		pfosten.append(Vector3(-HX, 0, z))
		pfosten.append(Vector3(HX, 0, z))
	var pm := _verschmelzen([[_kiste(Vector3(0.17, 1.2, 0.17)), _xf(Vector3(0, 0.6, 0)), _mat("dunkel", Color(0.42, 0.27, 0.14))],
		[_zyl(0.13, 0.24, 4, 0.0), _xf(Vector3(0, 1.32, 0), Vector3(0, PI / 4, 0)), _mat("dunkel", Color(0.42, 0.27, 0.14))]])
	_mm(pm, pfosten.map(func(p): return node.global_transform * Transform3D(Basis(), p)), "ZaunPfosten")
	var latten := []
	var seiten := [[Vector3(-HX, 0, HZ), Vector3(HX, 0, HZ)], [Vector3(-HX, 0, -HZ), Vector3(HX, 0, -HZ)], [Vector3(-HX, 0, -HZ), Vector3(-HX, 0, HZ)], [Vector3(HX, 0, -HZ), Vector3(HX, 0, HZ)]]
	for s in seiten:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var n := int(round(a.distance_to(b) / 2.0))
		for i in n:
			var p0 := a.lerp(b, float(i) / n)
			var p1 := a.lerp(b, float(i + 1) / n)
			var m := (p0 + p1) * 0.5
			if absf(a.z - b.z) < 0.1 and a.z < 0.0 and absf(m.x) < TOR_B + 0.5:
				continue  # Tor-Lücke
			var b0 := Basis(Vector3.UP, atan2(p1.x - p0.x, p1.z - p0.z))
			if a.z < 0.0 and absf(a.z - b.z) < 0.1 and absf(absf(m.x) - TOR_B - 1.0) < 0.1:
				# Latte am dicken Tor-Pfosten: kürzer und nach außen, damit sie am Stamm endet statt darin
				var innen := signf(m.x) * (TOR_B + 0.32)
				var aussen := signf(m.x) * (TOR_B + 1.915)
				m.x = (innen + aussen) * 0.5
				b0 = Basis(b0.x, b0.y, b0.z * (absf(aussen - innen) / 1.86))
			for y in [0.45, 0.92]:
				latten.append(node.global_transform * Transform3D(b0, m + Vector3(0, y, 0)))
	var lm := _verschmelzen([[_kiste(Vector3(0.07, 0.13, 1.86)), _xf(Vector3.ZERO), _mat("hell", Color(0.68, 0.5, 0.3))]])
	_mm(lm, latten, "ZaunLatten")
	var k := StaticBody3D.new()
	k.name = "ZaunKoerper"
	node.add_child(k)
	_kollision(k, Vector3(HX * 2, 1.2, 0.2), Vector3(0, 0, HZ))
	_kollision(k, Vector3(0.2, 1.2, HZ * 2), Vector3(-HX, 0, 0))
	_kollision(k, Vector3(0.2, 1.2, HZ * 2), Vector3(HX, 0, 0))
	var lang := HX - TOR_B
	_kollision(k, Vector3(lang, 1.2, 0.2), Vector3(-TOR_B - lang / 2, 0, -HZ))
	_kollision(k, Vector3(lang, 1.2, 0.2), Vector3(TOR_B + lang / 2, 0, -HZ))


func _mm(mesh: Mesh, xfs: Array, name: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name
	mmi.multimesh = mm
	mmi.set_meta("camp_mm", true)  # Wege weichen aus, --u109check prüft jede Instanz
	mmi.set_meta("xfs", xfs)  # Lagen auch ohne Grafik lesbar (headless speichert MultiMesh-Daten nicht)
	main.add_child(mmi)
	return mmi


## Holztor mit Querbalken und geschnitztem Schild
func _tor() -> void:
	var d := _mat("dunkel", Color(0.42, 0.27, 0.14))
	var r := _mat("rinde", Color(0.36, 0.24, 0.13))
	var h := _mat("hell", Color(0.68, 0.5, 0.3))
	var tor := Node3D.new()  # ein Ding, aber getrennte Meshes: Pfosten sperren den Weg, der Balken oben nicht
	tor.name = "Tor"
	node.add_child(tor)
	for sx in [-TOR_B, TOR_B]:
		var pf := MeshInstance3D.new()
		pf.mesh = _verschmelzen([[_zyl(0.22, 3.6, 7), _xf(Vector3(0, 1.8, 0)), r], [_zyl(0.3, 0.3, 7), _xf(Vector3(0, 0.15, 0)), d]])
		pf.position = Vector3(sx, 0, -HZ)
		tor.add_child(pf)
	var t := []
	t.append([_zyl(0.2, TOR_B * 2 + 0.44, 7), _xf(Vector3(0, 3.5, -HZ), Vector3(0, 0, PI / 2)), r])
	t.append([_kiste(Vector3(4.4, 0.75, 0.12)), _xf(Vector3(0, 2.75, -HZ)), h])
	for sx in [-1.6, 1.6]:
		t.append([_kiste(Vector3(0.05, 0.36, 0.05)), _xf(Vector3(sx, 3.25, -HZ)), d])
	var balken := MeshInstance3D.new()
	balken.mesh = _verschmelzen(t)
	tor.add_child(balken)
	var k := StaticBody3D.new()
	node.add_child(k)
	for sx in [-TOR_B, TOR_B]:
		_kollision(k, Vector3(0.5, 3.6, 0.5), Vector3(sx, 0, -HZ))
	for seite in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = "HOLZFÄLLERVIERTEL"
		l.font = main.font_bold
		l.font_size = 64
		l.pixel_size = 0.0045
		l.outline_size = 0
		l.modulate = Color(0.28, 0.14, 0.05)
		l.position = Vector3(0, 2.75, -HZ + 0.07 * seite)
		l.rotation.y = 0.0 if seite > 0 else PI
		node.add_child(l)


## Blockhütte: Rundholz-Wände mit verzahnten Ecken, Tür vorne, Fenster an den Seiten, Satteldach
func _huette(p: Vector3, k: StaticBody3D) -> void:
	const W := 5.2
	const D := 4.2
	const R := 0.2
	var r := _mat("rinde", Color(0.36, 0.24, 0.13))
	var d := _mat("dunkel", Color(0.42, 0.27, 0.14))
	var h := _mat("hell", Color(0.68, 0.5, 0.3))
	var dach := _mat("dach", Color(0.42, 0.2, 0.13))
	var t := []
	for i in 6:
		var y := R + i * 0.38
		for z in [-D / 2, D / 2]:  # vorne/hinten, Tür-Lücke vorne bis 1.9 m
			if z < 0.0 and y < 1.9:
				for sx in [-1.0, 1.0]:
					var len := W / 2 + 0.3 - 0.6
					t.append([_zyl(R, len), _xf(Vector3(sx * (0.6 + len / 2), y, z), Vector3(0, 0, PI / 2)), r])
			else:
				t.append([_zyl(R, W + 0.6), _xf(Vector3(0, y, z), Vector3(0, 0, PI / 2)), r])
		for x in [-W / 2, W / 2]:
			t.append([_zyl(R, D + 0.6), _xf(Vector3(x, y + 0.19, 0), Vector3(PI / 2, 0, 0)), r])
	var wand_h := R + 5 * 0.38 + 0.19 + R
	t.append([_prisma(W + 0.4, 1.5, 0.4), _xf(Vector3(0, wand_h, -D / 2)), h])
	t.append([_prisma(W + 0.4, 1.5, 0.4), _xf(Vector3(0, wand_h, D / 2)), h])
	var neig := atan2(1.5, W / 2 + 0.2)
	var lang := sqrt(1.5 * 1.5 + pow(W / 2 + 0.2, 2)) + 0.35
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * (W / 2 + 0.2) * 0.5, wand_h + 0.75, 0) + Vector3(sx * sin(neig), cos(neig), 0) * 0.08
		t.append([_kiste(Vector3(lang, 0.14, D + 1.1)), _xf(c, Vector3(0, 0, -sx * neig)), dach])
	t.append([_zyl(0.17, D + 1.3, 7), _xf(Vector3(0, wand_h + 1.62, 0), Vector3(PI / 2, 0, 0)), r])
	t.append([_kiste(Vector3(1.1, 1.85, 0.08)), _xf(Vector3(0, 0.93, -D / 2 + 0.02)), d])  # Tür
	t.append([_kiste(Vector3(0.1, 0.1, 0.06)), _xf(Vector3(0.35, 1.0, -D / 2 - 0.05)), _mat("metall", Color(0.3, 0.3, 0.33))])
	t.append([_kiste(Vector3(1.3, 0.12, 0.3)), _xf(Vector3(0, 1.92, -D / 2 - 0.08)), d])  # Sturz
	for sx in [-1.0, 1.0]:  # Fensterrahmen + Fensterladen
		t.append([_kiste(Vector3(0.1, 0.9, 1.1)), _xf(Vector3(sx * (W / 2 + R + 0.03), 1.35, 0)), d])
		t.append([_kiste(Vector3(0.06, 0.9, 0.45)), _xf(Vector3(sx * (W / 2 + R + 0.12), 1.35, 0.85)), h])
	t.append([_kiste(Vector3(W + 0.3, 0.18, D + 0.3)), _xf(Vector3(0, 0.0, 0)), _mat("stein", Color(0.48, 0.47, 0.44))])
	var mi := _instanz(_verschmelzen(t), "Blockhuette")
	mi.position = p
	var gl := []
	for sx in [-1.0, 1.0]:
		gl.append([_kiste(Vector3(0.04, 0.62, 0.8)), _xf(Vector3(sx * (W / 2 + R + 0.09), 1.35, 0)), fenster])
	var gm := _instanz(_verschmelzen(gl), "Fenster")
	gm.position = p
	_kollision(k, Vector3(W + 0.6, 2.6, D + 0.6), p)


## Holzstapel (Stämme als MultiMesh, Pyramide 4-3-2-1) an den Seitenzäunen und hinter den Hütten
func _stapel(k: StaticBody3D) -> void:
	var stamm := _verschmelzen([[_zyl(0.22, 2.6, 7), _xf(Vector3.ZERO, Vector3(PI / 2, 0, 0)), _mat("rinde", Color(0.36, 0.24, 0.13))],
		[_zyl(0.18, 0.02, 7), _xf(Vector3(0, 0, 1.305), Vector3(PI / 2, 0, 0)), _mat("schnitt", Color(0.86, 0.68, 0.42))],
		[_zyl(0.18, 0.02, 7), _xf(Vector3(0, 0, -1.305), Vector3(PI / 2, 0, 0)), _mat("schnitt", Color(0.86, 0.68, 0.42))]])
	var xfs := []
	for st in [[Vector3(-HX + 1.35, 0, -2.6), 0.0], [Vector3(-HX + 1.35, 0, 1.2), 0.0], [Vector3(HX - 1.35, 0, -2.4), 0.0]]:
		var basis := Basis(Vector3.UP, st[1])
		for reihe in 4:
			for i in 4 - reihe:
				var lx := (i - (3 - reihe) * 0.5) * 0.45
				var ly := 0.22 + reihe * 0.39
				xfs.append(node.global_transform * Transform3D(basis, st[0] + basis * Vector3(lx, ly, 0)))
		_kollision(k, Vector3(1.9, 1.5, 2.7), st[0], st[1])
	_mm(stamm, xfs, "Holzstapel")


func _saegebock(p: Vector3, k: StaticBody3D) -> void:
	var d := _mat("dunkel", Color(0.42, 0.27, 0.14))
	var t := []
	for z in [-0.7, 0.7]:
		for sx in [-1.0, 1.0]:
			t.append([_kiste(Vector3(0.1, 1.05, 0.1)), _xf(Vector3(sx * 0.2, 0.47, z), Vector3(0, 0, sx * 0.42)), d])
	t.append([_kiste(Vector3(0.12, 0.12, 1.7)), _xf(Vector3(0, 0.86, 0)), d])
	t.append([_zyl(0.24, 2.4, 7), _xf(Vector3(0, 1.16, 0), Vector3(PI / 2, 0, 0)), _mat("rinde", Color(0.36, 0.24, 0.13))])
	t.append([_kiste(Vector3(1.7, 0.26, 0.02)), _xf(Vector3(0, 1.34, 0.25)), _mat("metall", Color(0.62, 0.64, 0.68))])  # Zwei-Mann-Säge steckt im Schnitt
	for sx in [-0.95, 0.95]:
		t.append([_zyl(0.035, 0.4, 5), _xf(Vector3(sx, 1.42, 0.25)), d])
	var mi := _instanz(_verschmelzen(t), "Saegebock")
	mi.position = p
	mi.rotation.y = 0.3
	_kollision(k, Vector3(0.9, 1.4, 2.4), p, 0.3)


func _hackklotz(p: Vector3, k: StaticBody3D) -> void:
	var t := []
	t.append([_zyl(0.45, 0.6, 8), _xf(Vector3(0, 0.3, 0)), _mat("rinde", Color(0.36, 0.24, 0.13))])
	t.append([_zyl(0.41, 0.02, 8), _xf(Vector3(0, 0.605, 0)), _mat("schnitt", Color(0.86, 0.68, 0.42))])
	t.append([_kiste(Vector3(0.07, 0.85, 0.07)), _xf(Vector3(0.1, 0.98, 0), Vector3(0, 0, -0.5)), _mat("hell", Color(0.68, 0.5, 0.3))])
	t.append([_kiste(Vector3(0.28, 0.16, 0.05)), _xf(Vector3(-0.08, 0.62, 0), Vector3(0, 0, -0.5)), _mat("metall", Color(0.62, 0.64, 0.68))])
	for i in 4:  # gespaltene Scheite drumherum
		var a := i * 1.7 + 0.4
		t.append([_prisma(0.22, 0.16, 0.55), _xf(Vector3(cos(a), 0, sin(a)) * 0.95, Vector3(0, a, 0)), _mat("schnitt", Color(0.86, 0.68, 0.42))])
	var mi := _instanz(_verschmelzen(t), "Hackklotz")
	mi.position = p
	_kollision(k, Vector3(0.9, 0.6, 0.9), p)


func _staender(p: Vector3, k: StaticBody3D) -> void:
	var d := _mat("dunkel", Color(0.42, 0.27, 0.14))
	var t := []
	for sx in [-1.1, 1.1]:
		t.append([_kiste(Vector3(0.14, 1.7, 0.14)), _xf(Vector3(sx, 0.85, 0)), d])
		t.append([_kiste(Vector3(0.14, 0.1, 0.6)), _xf(Vector3(sx, 0.05, 0)), d])
	t.append([_kiste(Vector3(2.4, 0.12, 0.12)), _xf(Vector3(0, 1.55, 0)), d])
	for i in 3:  # drei Äxte hängen kopfüber
		var x := -0.7 + i * 0.7
		t.append([_kiste(Vector3(0.06, 0.95, 0.06)), _xf(Vector3(x, 1.0, -0.1)), _mat("hell", Color(0.68, 0.5, 0.3))])
		t.append([_kiste(Vector3(0.3, 0.18, 0.05)), _xf(Vector3(x + 0.08, 0.5, -0.1)), _mat("metall", Color(0.62, 0.64, 0.68))])
	var mi := _instanz(_verschmelzen(t), "Werkzeugstaender")
	mi.position = p
	mi.rotation.y = PI
	_kollision(k, Vector3(2.4, 1.7, 0.6), p)


## Wäscheleine mit karierten Holzfäller-Hemden
func _waesche(k: StaticBody3D) -> void:
	var d := _mat("dunkel", Color(0.42, 0.27, 0.14))
	var t := []
	for sx in [-3.0, 3.0]:
		t.append([_kiste(Vector3(0.14, 2.1, 0.14)), _xf(Vector3(sx, 1.05, 7.0)), d])
	t.append([_kiste(Vector3(6.0, 0.03, 0.03)), _xf(Vector3(0, 1.95, 7.0)), _mat("seil", Color(0.85, 0.8, 0.65))])
	var farben := [Color(0.75, 0.15, 0.12), Color(0.2, 0.45, 0.25), Color(0.75, 0.15, 0.12), Color(0.25, 0.3, 0.55)]
	for i in 4:
		var x := -2.0 + i * 1.3
		var m := _mat("hemd%d" % i, farben[i])
		t.append([_kiste(Vector3(0.55, 0.6, 0.03)), _xf(Vector3(x, 1.62, 7.0), Vector3(0, 0, randf_range(-0.05, 0.05))), m])
		t.append([_kiste(Vector3(0.95, 0.16, 0.03)), _xf(Vector3(x, 1.85, 7.0)), m])  # Ärmel
		t.append([_kiste(Vector3(0.57, 0.05, 0.035)), _xf(Vector3(x, 1.5, 7.0)), _mat("schwarz", Color(0.1, 0.08, 0.08))])  # Karo-Streifen
		t.append([_kiste(Vector3(0.05, 0.62, 0.035)), _xf(Vector3(x + 0.12, 1.62, 7.0)), _mat("schwarz", Color(0.1, 0.08, 0.08))])
	_instanz(_verschmelzen(t), "Waescheleine")
	for sx in [-3.0, 3.0]:
		_kollision(k, Vector3(0.2, 2.1, 0.2), Vector3(sx, 0, 7.0))


func _bank(p: Vector3, ry: float, k: StaticBody3D) -> void:
	var d := _mat("dunkel", Color(0.42, 0.27, 0.14))
	var t := []
	t.append([_kiste(Vector3(1.8, 0.1, 0.42)), _xf(Vector3(0, 0.46, 0)), _mat("hell", Color(0.68, 0.5, 0.3))])
	for sx in [-0.7, 0.7]:
		t.append([_kiste(Vector3(0.12, 0.41, 0.36)), _xf(Vector3(sx, 0.205, 0)), d])
	var mi := _instanz(_verschmelzen(t), "Bank")
	mi.position = p
	mi.rotation.y = ry
	_kollision(k, Vector3(1.8, 0.5, 0.42), p, ry)


func _schild_bauplatz() -> void:
	var t := [[_kiste(Vector3(0.12, 1.1, 0.12)), _xf(Vector3(0, 0.55, 0)), _mat("dunkel", Color(0.42, 0.27, 0.14))],
		[_kiste(Vector3(1.5, 0.55, 0.07)), _xf(Vector3(0, 1.15, -0.1)), _mat("hell", Color(0.68, 0.5, 0.3))]]
	var mi := _instanz(_verschmelzen(t), "BauplatzSchild")
	mi.position = Vector3(-5.0, 0, -HZ + 3.2)
	var l := Label3D.new()
	l.text = "BAUPLATZ\nHier ist viel Platz zum Bauen"
	l.font = main.font_bold
	l.font_size = 30
	l.pixel_size = 0.0035
	l.outline_size = 0
	l.modulate = Color(0.28, 0.14, 0.05)
	l.position = mi.position + Vector3(0, 1.15, -0.14)
	l.rotation.y = PI
	l.visibility_range_end = 12.0
	node.add_child(l)


# ---------------------------------------------------------------- Laternen

## Laterne: Holzpfahl, Fuß, Glas mit Kerze, vier Eckstreben und ein spitzes Dach. Zwei Flächen: Holz/Metall und Glas
func _laternen_mesh() -> void:
	var d := _mat("dunkel", Color(0.42, 0.27, 0.14))
	var m := _mat("metall", Color(0.22, 0.22, 0.25))
	var t := [[_kiste(Vector3(0.15, 1.9, 0.15)), _xf(Vector3(0, 0.95, 0)), d],
		[_kiste(Vector3(0.36, 0.12, 0.36)), _xf(Vector3(0, 0.06, 0)), d],
		[_kiste(Vector3(0.36, 0.05, 0.36)), _xf(Vector3(0, 1.925, 0)), m],
		[_zyl(0.3, 0.22, 4, 0.0), _xf(Vector3(0, 2.42, 0), Vector3(0, PI / 4, 0)), m],
		[_kiste(Vector3(0.4, 0.04, 0.4)), _xf(Vector3(0, 2.3, 0)), m]]
	for c in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		t.append([_kiste(Vector3(0.04, 0.33, 0.04)), _xf(c * 0.155 + Vector3(0, 2.115, 0)), m])
	t.append([_kiste(Vector3(0.25, 0.3, 0.25)), _xf(Vector3(0, 2.1, 0)), glas])
	var fern := t.filter(func(x): return x[0].get_aabb().size.x > 0.05)  # Runde 216: ohne die dünnen Stäbe, für fern.gd
	for i in 4:  # Runde 210: auf jeder Seite Fensterkreuz und Flamme, sonst ist das Glas nachts nur ein helles Quadrat
		var dreh := Basis(Vector3.UP, i * PI / 2)
		t.append([_kiste(Vector3(0.25, 0.022, 0.015)), Transform3D(dreh, dreh * Vector3(0, 2.2, 0.13)), m])
		t.append([_zyl(0.05, 0.13, 4, 0.0), Transform3D(dreh * Basis.from_scale(Vector3(1, 1, 0.25)), dreh * Vector3(0, 2.09, 0.126)), kerze])
		t.append([_kiste(Vector3(0.05, 0.05, 0.02)), Transform3D(dreh, dreh * Vector3(0, 2.0, 0.126)), m])
		fern.append(t[-2])
	lat_mesh = _verschmelzen(t)
	var weit := _verschmelzen(fern)
	lat_mesh.set_meta("fern", range(weit.get_surface_count()).map(func(s): return weit.surface_get_arrays(s)))
	lat_dunkel = lat_mesh.duplicate()
	for s in lat_dunkel.get_surface_count():
		var alt: Material = lat_dunkel.surface_get_material(s)
		if alt == glas or alt == kerze:
			var neu: StandardMaterial3D = alt.duplicate()
			neu.emission_energy_multiplier = 0.06
			neu.albedo_color = Color(0.5, 0.42, 0.32) if alt == glas else Color(0.75, 0.72, 0.62)
			lat_dunkel.surface_set_material(s, neu)


func _lat_feld(p: Vector3) -> Variant:
	var lp := preload("res://lagerplan.gd")
	if main.mobile:
		return clampi(floori((p.x - lp.MITTE.x) / 48.0) + 2, 0, 3) * 4 + clampi(floori((p.z - lp.MITTE.z) / 48.0) + 2, 0, 3)
	return lp.viertel_bei(p)


## Update 224: jede Laterne steht zweimal da, brennend (lat_mms) und dunkel (Kind "Dunkel"). Sortiert nach der Sekunde, in der die Lichterkinder
## vorbeikommen (laternenlauf.gd), darum genügt je Feld eine Zahl: so viele brennen schon
func _laternen_setzen() -> void:
	var ll: Node = main.funktionen.laternenlauf if main.funktionen else null
	if ll:
		ll.ordnen(laternen_fest + laternen_weg)
	for v in lat_mms:
		var hier: Array = (laternen_fest + laternen_weg).filter(func(xf): return _lat_feld(xf.origin) == v)
		if ll:
			hier.sort_custom(func(a, b): return ll.sekunde(a.origin) < ll.sekunde(b.origin))
		if not lat_mms[v].has_node("Dunkel"):
			var d := MultiMeshInstance3D.new()
			d.name = "Dunkel"
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			d.visibility_range_end = lat_mms[v].visibility_range_end
			lat_mms[v].add_child(d)
		for hell in [true, false]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = lat_mesh if hell else lat_dunkel
			mm.instance_count = hier.size()
			for i in hier.size():
				mm.set_instance_transform(i, hier[i] if hell else hier[hier.size() - 1 - i])
			(lat_mms[v] if hell else lat_mms[v].get_node("Dunkel")).multimesh = mm
		lat_mms[v].set_meta("xfs", hier)
	_laternen_an()


func _laternen_an() -> void:
	var ll: Node = main.funktionen.laternenlauf if main.funktionen else null
	brennen = 0
	for v in lat_mms:
		var hier: Array = lat_mms[v].get_meta("xfs", [])
		var n: int = hier.filter(func(xf): return ll.brennt(xf.origin)).size() if ll else 0
		brennen += n
		lat_mms[v].multimesh.visible_instance_count = n
		lat_mms[v].get_node("Dunkel").multimesh.visible_instance_count = hier.size() - n


## Update 109 (Adrian: "Laternen, mehr Wege"): an jedem Camp-Weg alle ~9 m eine Laterne, abwechselnd links/rechts,
## nur wo das Weg-Gitter frei ist (kein Haus, kein anderer Weg in der Nähe)
func laternen_neu() -> void:
	laternen_weg.clear()
	var cw = main.campwege
	if cw == null:
		_laternen_setzen()
		return
	var seite := 1.0
	for s in cw.wege:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var len := a.distance_to(b)
		if len < 4.0:
			continue
		var dir := (b - a) / len
		var quer := Vector3(-dir.z, 0, dir.x)
		var t := 3.0
		while t < len - 0.5:
			seite = -seite
			for i in 32:  # steht dort etwas, rückt die Laterne bis 4 m weiter in die nächste Lücke, notfalls auf die andere Seite
				var weg := float((i % 16 + 1) / 2) * 0.5 * (1.0 if i % 2 == 0 else -1.0)
				var p: Vector3 = a + dir * clampf(t + weg, 1.0, len - 0.5) + quer * float(s[2]) * (seite if i < 16 else -seite)
				if _lat_ok(p, cw):
					laternen_weg.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), p))
					break
			t += LAT_ABST
	_laternen_setzen()


func _lat_ok(p: Vector3, cw) -> bool:
	if main.LP.auf_strasse(p, 0.4) or main.lplan.flaeche(p, "", 0.7) != "" or main.lplan.schild_nah(p, 2.2) or main.lplan.deko_nah(p, 0.6) or main.LP.flaeche_frei(p) >= 0 or main.LP.davor(p) or main.LP.vor_freiem(p):  # Update 132
		return false
	if absf(absf(p.z - main.LP.MITTE.z) - main.LP.TOR_R) < 1.0 or absf(absf(p.x) - main.LP.TOR_X) < 1.0:  # dort stehen die Pfosten der Außentore
		return false
	if p.distance_to(main._flat(main.FIRE_POS)) < cw.PLATZ_R + 3.5 or drin(p, -1.0):
		return false
	if p.distance_to(main.LP.ort("auktion") + Basis(Vector3.UP, main.LP.dreh("auktion")) * Vector3(0, 0, -3.9)) < 4.5:  # dort stehen die Bänke der Tiere (spiel.gd)
		return false
	if p.distance_to(main.LP.ort("erfinder")) < 5.8 or p.distance_to(main.LP.ort("HolzTurm")) < 3.7:  # Baumhütte und Tafel am Holzturm ragen über ihren Platz
		return false
	if cw.torfuesse().any(func(q): return q.distance_to(p) < 0.9):
		return false
	for l in laternen_weg + laternen_fest:
		if (l as Transform3D).origin.distance_to(p) < 6.0:
			return false
	return true


# ---------------------------------------------------------------- Glühwürmchen

func _schwarm() -> void:
	schwarm = GPUParticles3D.new()
	schwarm.name = "Gluehwuermchen"
	schwarm.amount = 420
	schwarm.lifetime = 7.0
	schwarm.preprocess = 7.0
	schwarm.visibility_aabb = AABB(Vector3(-105, -2, -105), Vector3(210, 8, 210))
	schwarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(90, 1.2, 90)
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.4
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 1))
	g.add_point(0.7, Color(1, 1, 1, 0.9))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	schwarm.process_material = pm
	var q: QuadMesh = main.fireflies.mesh.duplicate()  # dieselben weichen Lichtpunkte wie im Wald, vorher waren es eckige Klötze
	q.material = q.material.duplicate()
	q.material.vertex_color_use_as_albedo = true  # fürs Ein- und Ausblenden
	schwarm.draw_pass_1 = q
	schwarm.emitting = false
	main.add_child(schwarm)
	schwarm.global_position = main.CENTER + Vector3(0, 1.6, 14)


# ---------------------------------------------------------------- Takt

func _roden() -> void:
	if main.t_pos.is_empty():
		return
	if baeume.is_empty() and not gerodet:
		var inv: Transform3D = node.global_transform.affine_inverse()
		for i in main.t_pos.size():
			var q: Vector2 = main.t_pos[i]
			if absf(q.x - mitte.x) > 30.0 or absf(q.y - mitte.z) > 30.0:
				continue  # (schnell vorbei an den 200 000 anderen)
			var l: Vector3 = inv * Vector3(q.x, 0, q.y)
			var r: float = main.tree_r(i) + 2.5
			if absf(l.x) < HX + r and absf(l.z) < HZ + r + 4.0:  # vorne mehr Luft für den Weg
				baeume.append(i)
		# --u109check: an den Ecken des Fabrik-Zauns standen Bäume im Zaun (die Rodung dort ist rund, der Zaun eckig)
		var fh: float = main.FAB_HALF + 1.0
		for i in main.t_pos.size():
			var q: Vector2 = main.t_pos[i]
			var dx := absf(q.x - main.FAB_POS.x)
			var dz := absf(q.y - main.FAB_POS.z)
			if dx < fh + 2.0 and dz < fh + 2.0 and (absf(dx - fh) < main.tree_r(i) + 0.6 or absf(dz - fh) < main.tree_r(i) + 0.6):
				baeume.append(i)
		gerodet = true
	var stand := _weg_stand()
	if stand != weg_stand:
		weg_stand = stand
		weg_baeume = _weg_baeume()
	var neu := PackedInt32Array()
	for l: PackedInt32Array in [baeume, weg_baeume]:
		for i in l:
			if main.t_state[i] == 0:
				neu.append(i)
	if not neu.is_empty():
		main.set_tree_states(neu, 2)  # jeder Rechner rodet für sich (gleiches Ergebnis), auch nach einer neuen Saison


## ändert sich nur, wenn Wege oder eigene Bäume dazukommen
func _weg_stand() -> int:
	var l := [main.campwege.wege.size() if main.campwege else 0, main.t_pos.size()]
	if main.meinbaum:
		for t in main.meinbaum.baeume:
			l.append((t.node as Node3D).global_position)
	return hash(l)


## --u109check: Waldbäume auf den Camp-Wegen und in den eigenen Bäumen (Mein Baum), sie wachsen jede Saison nach.
## Einmal suchen und merken: die Suche alle 5 s dauerte 0.7 s.
func _weg_baeume() -> PackedInt32Array:
	var strecken := []  # [von, bis, Abstand]
	if main.campwege:
		for w in main.campwege.wege:
			strecken.append([Vector2(w[0].x, w[0].z), Vector2(w[1].x, w[1].z), 0.9])
	if main.meinbaum:
		for t in main.meinbaum.baeume:
			var p: Vector3 = (t.node as Node3D).global_position
			strecken.append([Vector2(p.x, p.z), Vector2(p.x, p.z), 3.8])  # Update 132: der Zauberbaum ist breit (Äste bis 3.7 m)
	var ids := {}
	for s in strecken:
		var r := Rect2(s[0], Vector2.ZERO).expand(s[1]).grow(s[2] + 6.0)
		for cx in range(floori(r.position.x / main.CHUNK), floori(r.end.x / main.CHUNK) + 1):
			for cz in range(floori(r.position.y / main.CHUNK), floori(r.end.y / main.CHUNK) + 1):
				for i in main.chunk_trees.get(Vector2i(cx, cz), PackedInt32Array()):
					var q: Vector2 = main.t_pos[i]
					if q.distance_to(Geometry2D.get_closest_point_to_segment(q, s[0], s[1])) < s[2] + main.tree_r(i):
						ids[i] = true
	return PackedInt32Array(ids.keys())


func _process(delta: float) -> void:
	if main == null or node == null or not main.in_game:
		return
	roden_t -= delta
	if roden_t <= 0.0:
		roden_t = 5.0
		_roden()
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		var cw = main.campwege
		if cw and cw.key != wege_key:
			wege_key = cw.key
			laternen_neu()
			if main.campschmuck:
				main.campschmuck.licht_neu()
		_nacht()
	if headless:
		return
	flacker -= delta
	if flacker <= 0.0 and brennen > 0:
		flacker = 0.09
		var f := 0.85 + 0.25 * sin(Time.get_ticks_msec() * 0.013) * sin(Time.get_ticks_msec() * 0.0071)
		glas.emission_energy_multiplier = 0.8 * f  # Kerzen flackern alle gleich: eine Zahl, ein Material
		kerze.emission_energy_multiplier = 2.0 * f
		for l in lichter:
			(l as OmniLight3D).light_energy = 1.15 * f


func _nacht() -> void:
	var nacht: bool = main.is_night()
	_laternen_an()
	fenster.emission_energy_multiplier = lerpf(0.15, 1.1, main.funktionen.laternenlauf.glut() if main.funktionen else 0.0)
	if schwarm:
		schwarm.emitting = nacht
	if lichter.is_empty():
		return
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	var alle: Array = laternen_fest + laternen_weg
	if brennen < alle.size() and main.funktionen:
		alle = alle.filter(func(xf): return main.funktionen.laternenlauf.brennt(xf.origin))
	if cam == null or alle.is_empty():
		for l in lichter:
			l.visible = false
		return
	var cp := cam.global_position
	alle.sort_custom(func(a, b): return (a as Transform3D).origin.distance_squared_to(cp) < (b as Transform3D).origin.distance_squared_to(cp))
	for i in lichter.size():
		var l: OmniLight3D = lichter[i]
		l.visible = i < alle.size() and (alle[i] as Transform3D).origin.distance_to(cp) < 45.0
		if l.visible:
			l.global_position = (alle[i] as Transform3D).origin + Vector3(0, 2.1, 0)


## Prüf-Hilfe für den Selbsttest
func pruef() -> Array:
	var out := []
	for i in baeume:
		if main.t_state[i] == 0:
			out.append("baum %d steht noch" % i)
			break
	if not drin(mitte):
		out.append("mitte nicht drin")
	return out
