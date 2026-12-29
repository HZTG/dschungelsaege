extends "res://spassort.gd"
## Runde 219: das Publikum im Konzertsaal. Schweine, Pinguine, Affen, Frösche, Hühner und Wasserschweine stehen links und rechts neben den Notenbahnen.
## Je besser die Serie, desto mehr kommen dazu und desto wilder werden sie. An den harten Stellen vom Lied rempeln alle durcheinander (Pogo).
## Alles ist eine zusammengefasste Zeichnung je Tierart, die Bewegung rechnet die Grafikkarte (shaders/bandpogo.gdshader): beim Mitspielen ruckelt nichts.
## Alles sieht nur, wer mitspielt. Jeder Rechner rechnet es selbst aus den Treffern, die ohnehin alle bekommen.

const BK := preload("res://baukasten.gd")
const SHADER := preload("res://shaders/bandpogo.gdshader")
const WURF := preload("res://shaders/bandwurf.gdshader")
const ARTEN := ["Schwein", "Pinguin", "Affe", "Frosch", "Huhn", "Kapi"]
const MASSE := {"Schwein": [0.62, 0.72], "Pinguin": [0.72, 0.82], "Affe": [0.68, 0.78], "Frosch": [0.5, 0.52], "Huhn": [0.55, 0.62], "Kapi": [0.66, 0.74]}  # Schulter, Hals
const ENG := 1.28               # so weit stehen sie auseinander, damit sich keine zwei berühren
const PC := 72
const HANDY := 38
const WILD_SERIE := 50          # ab dieser Serie an einer harten Stelle rasten alle aus
const SOCKEN := 16
const BANNER := Vector3(1.4, 0, 6.6)   # das Tuch mit dem Namen der Band

static var netz_da := {}

var wurzel: Node3D
var stoffe: Array = []
var mengen: Array = []
var plaetze: Array = []         # [Vector3, Drehung] im Saal
var socken: ShaderMaterial
var rad: MeshInstance3D
var rad_t := 0.0
var key := -1
var stellen: Array = []         # harte Stellen im Lied [[von, bis], ...]
var wild := 0.0
var pogo := 0.0
var voll := 0.4
var takt := 0.0
var schuettel := 0.0            # bandhaare.gd: so sehr wird gerade geschüttelt
var ausgerastet := -1           # start_ms vom Lied, in dem das Publikum schon ausgerastet ist
var fest_t := 0.0               # so lange rastet es von selbst aus (Zugabe, Rad)
var pogo_war := false
var tuch: MeshInstance3D        # das Banner (bandduell.gd steckt Federn dran)
var duell := 0.0
var neigung := 0.0              # Band-Duell: -1 links, 1 rechts
var laut_t := 0.0
var einzeln: Array = []         # [Menge, Nummer, Ort, Zufallsfarbe, gerade weg]
var platz_t := 0.0


# ---------------------------------------------------------------- Modelle

static func _ab(c: Color, a: float) -> Color:
	return Color(c, a)


## Ein stehendes Tier, vorne = -Z, rund 1,1 m hoch
static func tier(art: String) -> ArrayMesh:
	if netz_da.has(art):
		return netz_da[art]
	var b := BK.new(ARTEN.find(art) + 3)
	var schulter: float = MASSE[art][0]
	var hals: float = MASSE[art][1]
	var fell: Color = BK.f({"Schwein": "f0a0a8", "Pinguin": "2c3348", "Affe": "8a5a34", "Frosch": "5fae3c", "Huhn": "f4ead2", "Kapi": "a9713f"}[art])
	var bauch: Color = BK.f({"Schwein": "f7c3c4", "Pinguin": "f6f2e6", "Affe": "d9ac77", "Frosch": "cfe08a", "Huhn": "fff8e8", "Kapi": "c79055"}[art])
	var hose: Color = BK.f({"Schwein": "3f6fb5", "Pinguin": "f0932b", "Affe": "b5382f", "Frosch": "f2b233", "Huhn": "f0932b", "Kapi": "3e8f6a"}[art])
	var dick: float = {"Schwein": 0.34, "Pinguin": 0.29, "Affe": 0.24, "Frosch": 0.3, "Huhn": 0.3, "Kapi": 0.32}[art]
	for x in [-1.0, 1.0]:   # Füße
		b.kiste(Vector3(x * dick * 0.5, 0.06, -0.03), Vector3(0.15, 0.12, 0.24), BK.hell(hose, 0.7) if not art in ["Pinguin", "Huhn"] else hose)
		b.rohr([Vector3(x * dick * 0.5, 0.1, 0), Vector3(x * dick * 0.5, 0.26, 0)], [0.07, 0.08], 5, fell if art != "Huhn" else hose)
	b.loft([BK.ring(Vector3(0, 0.2, 0), dick * 0.72, 8), BK.ring(Vector3(0, 0.32, 0), dick, 8), BK.ring(Vector3(0, 0.5, 0), dick * 0.96, 8), BK.ring(Vector3(0, hals, 0), dick * 0.6, 8)],
		[hose if art in ["Schwein", "Affe", "Kapi"] else fell, fell, fell])
	b.kugel(Vector3(0, 0.44, -dick * 0.45), dick * 0.66, bauch, 6, 4, Vector3(1, 1.05, 1))
	var k := _ab(fell, 0.5)
	var g: float = {"Schwein": 0.27, "Pinguin": 0.23, "Affe": 0.23, "Frosch": 0.28, "Huhn": 0.19, "Kapi": 0.25}[art]
	var m := Vector3(0, hals + g * 0.75, -0.02)
	b.kugel(m, g, k, 8, 5, Vector3(1.0, 0.92, 1.0) if art != "Kapi" else Vector3(0.86, 0.95, 1.1))
	for x in [-1.0, 1.0]:
		var auge := m + Vector3(x * g * 0.42, g * (0.18 if art != "Frosch" else 0.85), -g * (0.86 if art != "Frosch" else 0.45))
		b.kugel(auge, g * (0.2 if art != "Frosch" else 0.34), _ab(BK.f("fbfbf6"), 0.5), 5, 3)
		b.kugel(auge + Vector3(0, 0, -g * (0.14 if art != "Frosch" else 0.24)), g * (0.12 if art != "Frosch" else 0.18), _ab(BK.f("1b1620"), 0.5), 5, 3)
	match art:
		"Schwein":
			b.rohr([m + Vector3(0, -g * 0.15, -g * 0.8), m + Vector3(0, -g * 0.15, -g * 1.25)], [g * 0.42, g * 0.4], 8, _ab(BK.f("e07f8c"), 0.5))
			for x in [-1.0, 1.0]:
				b.kiste(m + Vector3(x * g * 0.75, g * 0.85, 0), Vector3(0.13, 0.2, 0.05), _ab(BK.f("e07f8c"), 0.5), Vector3(0.3, 0, -x * 0.5), 0.2)
			b.rohr([Vector3(0, 0.36, dick), Vector3(0.05, 0.44, dick + 0.07), Vector3(-0.03, 0.5, dick + 0.1), Vector3(0.03, 0.54, dick + 0.14)], [0.03, 0.03, 0.025, 0.015], 4, BK.f("e07f8c"))
		"Pinguin":
			b.kugel(m + Vector3(0, -g * 0.05, -g * 0.35), g * 0.76, _ab(BK.f("f6f2e6"), 0.5), 7, 4)
			b.rohr([m + Vector3(0, -g * 0.15, -g * 1.0), m + Vector3(0, -g * 0.22, -g * 1.6)], [g * 0.24, 0.01], 5, _ab(hose, 0.5))
			b.kiste(Vector3(0, 0.22, dick * 0.95), Vector3(0.2, 0.06, 0.16), fell, Vector3(0.4, 0, 0))
			for w in 6:   # Fliege
				b.kiste(Vector3((w % 2 * 2 - 1) * 0.06, hals - 0.04, -dick * 0.66), Vector3(0.1, 0.09, 0.05), BK.f("d1383a"), Vector3(0, 0, w * 0.1))
		"Affe":
			b.kugel(m + Vector3(0, -g * 0.1, -g * 0.4), g * 0.72, _ab(bauch, 0.5), 7, 4)
			for x in [-1.0, 1.0]:
				b.kugel(m + Vector3(x * g * 1.05, 0, 0), g * 0.36, _ab(bauch, 0.5), 6, 3, Vector3(0.5, 1, 1))
			b.rohr([Vector3(0, 0.3, dick * 0.9), Vector3(0.1, 0.24, dick + 0.18), Vector3(0.22, 0.42, dick + 0.26), Vector3(0.14, 0.58, dick + 0.22)], [0.04, 0.035, 0.03, 0.02], 5, fell)
			b.rohr([m + Vector3(0, g * 0.38, 0), m + Vector3(0, g * 0.62, 0)], [g * 0.98, g * 0.9], 8, _ab(BK.f("e0473c"), 0.5))   # Stirnband
		"Frosch":
			b.kiste(m + Vector3(0, -g * 0.28, -g * 0.84), Vector3(g * 1.3, 0.035, 0.1), _ab(BK.f("35702a"), 0.5))
		"Huhn":
			b.rohr([m + Vector3(0, -g * 0.05, -g * 0.8), m + Vector3(0, -g * 0.15, -g * 1.6)], [g * 0.3, 0.01], 5, _ab(hose, 0.5))
			for i in 3:
				b.kugel(m + Vector3(0, g * (1.0 - 0.12 * i), g * (0.45 * i - 0.5)), g * 0.34, _ab(BK.f("d6322f"), 0.5), 5, 3)
			for x in [-0.4, 0.0, 0.4]:
				b.kiste(Vector3(x * 0.3, 0.56, dick + 0.08), Vector3(0.1, 0.34, 0.05), BK.hell(fell, 0.85), Vector3(0.5, 0, x))
		"Kapi":
			b.kiste(m + Vector3(0, -g * 0.2, -g * 1.0), Vector3(g * 1.05, g * 0.95, g * 0.8), _ab(BK.f("8d5a30"), 0.5))
			for x in [-1.0, 1.0]:
				b.kugel(m + Vector3(x * g * 0.6, g * 0.85, g * 0.2), g * 0.24, _ab(BK.f("7d4d28"), 0.5), 5, 3)
			b.loft([BK.ring(m + Vector3(0, g * 0.78, 0.02), g * 1.0, 8), BK.ring(m + Vector3(0, g * 0.86, 0.02), g * 0.98, 8), BK.ring(m + Vector3(0, g * 1.5, 0.05), g * 0.5, 8)], _ab(BK.f("f2b233"), 0.5))   # Hut
	var kohl := Color(BK.f("7fc05a"), 0.45)   # liegt auf dem Kopf, bis der Vertrag vom Manager gilt (bandmanager.gd)
	b.kugel(m + Vector3(0, g * 1.15, 0), g * 1.05, kohl, 7, 3, Vector3(1, 0.72, 1))
	b.kugel(m + Vector3(0, g * 1.75, 0), g * 0.4, BK.hell(kohl, 1.25), 5, 3)
	for x in [-1.0, 1.0]:   # Arme, in Ruhe nach unten
		var o := Vector3(x * dick * 0.92, schulter, 0)
		b.rohr([o, o + Vector3(x * 0.09, -0.17, 0), o + Vector3(x * 0.1, -0.34, 0)], [0.075, 0.065, 0.05] if art != "Pinguin" else [0.09, 0.1, 0.03], 5, _ab(fell, 0.75))
		if x > 0.0 and art in ["Pinguin", "Affe", "Frosch"]:   # Leuchtstab
			b.rohr([o + Vector3(0.1, -0.26, 0), o + Vector3(0.1, -0.48, 0)], [0.028, 0.028], 5, _ab(BK.f({"Pinguin": "5ad8ff", "Affe": "ffd34a", "Frosch": "ff6ad0"}[art]), 0.35))
	netz_da[art] = b.mesh(art)
	return netz_da[art]


static func fahrrad() -> ArrayMesh:
	if netz_da.has("Rad"):
		return netz_da["Rad"]
	var b := BK.new(9)
	for z in [-0.55, 0.55]:
		for i in 12:
			var a := TAU * i / 12.0
			var c := TAU * (i + 1) / 12.0
			b.rohr([Vector3(0, sin(a) * 0.34, z + cos(a) * 0.34), Vector3(0, sin(c) * 0.34, z + cos(c) * 0.34)], [0.035], 4, BK.f("2c2a30"))
			if i % 3 == 0:
				b.rohr([Vector3(0, 0, z), Vector3(0, sin(a) * 0.34, z + cos(a) * 0.34)], [0.012], 3, BK.f("d8d8dc"))
	var rot := BK.f("d6322f")
	var sattel := Vector3(0, 0.5, 0.25)
	var lenker := Vector3(0, 0.56, -0.38)
	for p in [[Vector3(0, 0, 0.55), sattel], [Vector3(0, 0, 0.55), Vector3(0, -0.02, 0.05)], [Vector3(0, -0.02, 0.05), sattel], [Vector3(0, -0.02, 0.05), lenker], [sattel, lenker], [lenker, Vector3(0, 0, -0.55)]]:
		b.rohr(p, [0.032], 5, rot)
	b.kiste(sattel + Vector3(0, 0.07, 0), Vector3(0.17, 0.07, 0.28), BK.f("6b3f22"))
	b.rohr([lenker + Vector3(-0.28, 0.12, 0.08), lenker + Vector3(0, 0.08, 0), lenker + Vector3(0.28, 0.12, 0.08)], [0.025], 5, BK.f("d8d8dc"))
	b.kugel(lenker + Vector3(0.12, 0.14, 0), 0.05, BK.f("f2c230"), 6, 3)
	b.kiste(Vector3(0, 0.34, -0.72), Vector3(0.36, 0.24, 0.24), BK.f("c79a58"), Vector3.ZERO, 1.2)
	netz_da["Rad"] = b.mesh("Rad")
	return netz_da["Rad"]


static func _socke() -> ArrayMesh:
	var b := BK.new(5)
	for i in 4:
		b.kiste(Vector3(0, 0.2 - i * 0.1, 0), Vector3(0.13, 0.1, 0.1), BK.f("ffffff" if i % 2 == 0 else "ff8a6a"))
	b.kiste(Vector3(0.09, -0.2, 0), Vector3(0.28, 0.1, 0.1), BK.f("ffffff"))
	return b.mesh("Socke")


## Hinter dem Ladebild (bandsaal.vorab)
static func vorab() -> void:
	for a in ARTEN:
		tier(a)
	fahrrad()


# ---------------------------------------------------------------- Plätze

## Wo im Saal Platz ist: neben den Bahnen, weg von allem, was schon dasteht. bahnen: [Transform3D im Saal], dinge: [Vector3 mit y = Umkreis]
static func platz_liste(bahnen: Array, dinge: Array, auge: Vector3, hoechstens: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 219
	var out := []
	var x := -7.4
	var reihe := 0
	while x < 3.4:
		var z := -9.9 + (reihe % 2) * ENG * 0.5
		while z <= 9.9:
			var p := Vector3(x + rng.randf_range(-0.12, 0.12), 0, z + rng.randf_range(-0.12, 0.12))
			z += ENG
			var r := Vector2(p.x, p.z).length()
			if r > 10.0 or absf(p.z) < 2.4 or x > 1.6 and absf(p.z) < 7.2:
				continue
			if Vector2(p.x - auge.x, p.z - auge.z).length() < 4.0:
				continue
			if bahnen.any(func(b: Transform3D):
				var o := b.affine_inverse() * p
				return absf(o.x) < 2.1 and o.z > -9.5 and o.z < 3.0):
				continue
			if dinge.any(func(d: Vector3): return Vector2(d.x - p.x, d.z - p.z).length() < d.y + 0.5):
				continue
			out.append(p)
		x += ENG * 0.9
		reihe += 1
	# zuerst die, die man gut sieht: nah am Rand der Bahn
	out.sort_custom(func(a, b): return absf(a.z) + maxf(0.0, -a.x) * 0.3 < absf(b.z) + maxf(0.0, -b.x) * 0.3)
	return out.slice(0, hoechstens)


func _hinstellen() -> void:
	var saal: Node3D = fk.bandheld.ruhe.saal.saal
	var inv := saal.global_transform.affine_inverse()
	var bahnen := []
	for s in fk.bandheld.wer:
		bahnen.append(inv * fk.bandheld.ort(fk.bandheld.wer[s][1]))
	var dinge := []
	for g in fk.bandheld.ruhe.saal.liste:
		if is_instance_valid(g) and g.is_inside_tree() and g.layers & fk.bandheld.ruhe.saal.BIT and g.is_visible_in_tree():
			var b: AABB = inv * g.global_transform * g.get_aabb()
			var m := b.get_center()
			if b.end.y > 0.25 and b.position.y < 1.8:
				dinge.append(Vector3(m.x, minf(maxf(b.size.x, b.size.z) * 0.5, 2.5), m.z))
	if fk.bandduell.an():
		dinge.append(fk.bandduell.PLATZ_VOEGEL * Vector3(1, 0, 1) + Vector3(0, 2.4, 0))
	dinge.append_array([BANNER + Vector3(0, 0.2, -1.6), BANNER + Vector3(0, 0.2, 1.6)])
	for a in fk.bandshow.BUEHNE.AFFEN + fk.bandshow.BUEHNE.BOXEN:
		dinge.append(Vector3(a.x, 1.1, a.z))
	plaetze = platz_liste(bahnen, dinge, inv * fk.bandheld.cam.global_position, (HANDY if main.mobile else PC) + fk.bandgross.stufe() * (2 if main.mobile else 4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var je := []
	for i in ARTEN.size():
		je.append([])
	for i in plaetze.size():
		je[i % ARTEN.size()].append([plaetze[i], float(i) / maxf(1.0, plaetze.size())])
	einzeln = []
	for a in ARTEN.size():
		var mm: MultiMesh = mengen[a]
		mm.instance_count = je[a].size()
		var art: String = "Huhn" if fk.bandmanager.gilt() == fk.bandmanager.HUEHNER else ARTEN[a]
		mm.mesh = tier(art)
		stoffe[a].set_shader_parameter("schulter", MASSE[art][0])
		stoffe[a].set_shader_parameter("hals", MASSE[art][1])
		for i in je[a].size():
			var p: Vector3 = je[a][i][0]
			var hin := atan2(-(7.0 - p.x), p.z)   # zur Bühne, vorne ist -Z
			var gr := rng.randf_range(0.95, 1.22)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, hin + rng.randf_range(-0.7, 0.7) + (PI if fk.bandmanager.gilt() == fk.bandmanager.FALSCH else 0.0)).scaled(Vector3.ONE * gr * (0.5 if fk.bandmanager.gilt() == fk.bandmanager.KLEIN else 1.0)), p))
			mm.set_instance_color(i, Color(rng.randf_range(0.85, 1.0), rng.randf_range(0.85, 1.0), rng.randf_range(0.85, 1.0)))
			var z := Color(rng.randf(), rng.randf(), signf(p.z) * absf(p.x) * 0.4, je[a][i][1])
			mm.set_instance_custom_data(i, z)
			einzeln.append([mm, i, p, z, false])
	var sm: MultiMesh = mengen[-1]
	for i in SOCKEN:
		var p: Vector3 = plaetze[(i * 5) % plaetze.size()] if not plaetze.is_empty() else Vector3(0, 0, 6)
		sm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.8, 0)))


## Wer aus dem Camp dazukommt und tanzt, bekommt seinen Platz: das Tier dort geht so lange weg
func _platz_machen() -> void:
	var saal: RefCounted = fk.bandheld.ruhe.saal
	var inv: Transform3D = saal.saal.global_transform.affine_inverse()
	var leute: Array = (saal._leute() + main.funktionen.campmusik.taenzer.map(func(f): return f.n)).filter(func(n): return is_instance_valid(n) and n.is_inside_tree()).map(func(n): return inv * n.global_position)
	for e in einzeln:
		var weg_: bool = leute.any(func(o): return Vector2(o.x - e[2].x, o.z - e[2].z).length() < 0.85)
		if weg_ != e[4]:
			e[4] = weg_
			e[0].set_instance_custom_data(e[1], Color(e[3].r, e[3].g, e[3].b, 9.0) if weg_ else e[3])


func _bauen() -> void:
	var saal: RefCounted = fk.bandheld.ruhe.saal
	wurzel = Node3D.new()
	wurzel.name = "Publikum"
	saal.saal.add_child(wurzel)
	for a in ARTEN:
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("schulter", MASSE[a][0])
		m.set_shader_parameter("hals", MASSE[a][1])
		stoffe.append(m)
		mengen.append(_menge(tier(a), 0, m, saal.BIT))
	socken = ShaderMaterial.new()
	socken.shader = WURF
	mengen.append(_menge(_socke(), SOCKEN, socken, saal.BIT))
	for i in SOCKEN:
		mengen[-1].set_instance_color(i, Color.from_hsv(i * 0.37, 0.35, 1.0))
		mengen[-1].set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), fmod(i * 0.41, 1.0), float(i % 3 - 1), 0))
	_banner(saal.BIT)
	rad = MeshInstance3D.new()
	rad.mesh = fahrrad()
	rad.material_override = fk.bandshow.BUEHNE.stoff(0)
	rad.layers = saal.BIT
	rad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rad.visible = false
	wurzel.add_child(rad)


## Ein Tuch an zwei Stangen, darauf steht der Name der Band
func _banner(ebene: int) -> void:
	var b := BK.new(3)
	for z in [-1.6, 1.6]:
		b.rohr([Vector3(0, 0, z), Vector3(0, 3.35, z)], [0.05, 0.045], 5, BK.f("8a5a34"))
	for i in 8:   # leicht gewellt
		b.kiste(Vector3(0.05 * sin(i * 1.4), 2.75, -1.4 + i * 0.4), Vector3(0.05, 0.92, 0.42), BK.f("f3e3bd" if i % 2 == 0 else "ecd8a8"), Vector3(0, 0.06 * sin(i * 2.0), 0.02 * sin(i)))
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh("Banner", fk.bandshow.BUEHNE.stoff(0))
	mi.layers = ebene
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = BANNER
	mi.rotation.y = 0.35
	wurzel.add_child(mi)
	tuch = mi
	var l: Label3D = fk.schild(mi, "", Vector3(-0.1, 2.75, 0), 84, Color(0.66, 0.16, 0.12), -PI / 2.0)
	l.layers = ebene
	fk.bandname.schild(l, 2.9)


func _menge(netz: Mesh, n: int, stoff: Material, ebene: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # sonst ist im einfachen Zeichner alles schwarz
	mm.mesh = netz
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff
	mi.layers = ebene
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 9, 24))
	wurzel.add_child(mi)
	return mm


# ---------------------------------------------------------------- Harte Stellen

## Die vollsten Takte vom Lied, mindestens zwei am Stück, höchstens ein gutes Drittel: [[von, bis], ...]
static func harte(lied: Dictionary, hart: bool) -> Array:
	var sch: PackedInt32Array = lied.get("schlag", PackedInt32Array())
	var ev: PackedInt32Array = lied.get("ev", PackedInt32Array())
	var takte := []
	for i in sch.size() / 4:
		if sch[i * 4 + 2] == 1:
			takte.append(sch[i * 4])
	if takte.size() < 6:
		return []
	var n := PackedInt32Array()
	n.resize(takte.size())
	var feld: int = preload("res://bandsatz.gd").FELD
	for i in ev.size() / feld:
		n[clampi(takte.bsearch(ev[i * feld], false) - 1, 0, takte.size() - 1)] += 1
	var paare := []   # zwei Takte zusammen, damit nicht ein einzelner Wirbel zählt
	for i in range(1, takte.size() - 2):
		paare.append([n[i] + n[i + 1], i])
	paare.sort_custom(func(a, b): return a[0] > b[0] or a[0] == b[0] and a[1] < b[1])
	var an := {}
	for p in paare.slice(0, maxi(1, int(takte.size() * (0.24 if hart else 0.13)))):
		an[p[1]] = true
		an[p[1] + 1] = true
	var out := []
	for i in takte.size() - 1:
		if an.has(i):
			if out.is_empty() or out[-1][1] != takte[i]:
				out.append([takte[i], 0])
			out[-1][1] = takte[i + 1]
	return out


func an_harter_stelle(t: float) -> bool:
	return stellen.any(func(o): return t >= o[0] and t < o[1])


## Zugabe, Fahrrad, Sprung ins Publikum: so lange tobt es von selbst
func toben(s: float) -> void:
	fest_t = maxf(fest_t, s)


## Das Fahrrad wandert über die Köpfe nach vorn
func rad_los() -> void:
	rad_t = 14.0


# ---------------------------------------------------------------- jedes Bild

func _process(delta: float) -> void:
	if main == null or headless or not main.in_game or fk.bandheld == null:
		return
	var b: Node = fk.bandheld
	if not b.spiele or not b.ruhe.an:
		key = -1
		return
	if wurzel == null:
		_bauen()
	var juke = main.juke
	var lage := hash([b.wer.values().map(func(w): return w[1]), juke.start_ms, fk.bandduell.an(), fk.bandmanager.gilt()])
	if key != lage:   # neues Lied, neuer Mitspieler, Duell oder Vertrag: neu hinstellen
		key = lage
		stellen = harte(juke.lied, main.bandspiel.hart.an) if not juke.lied.is_empty() else []
		_hinstellen()
	platz_t -= delta
	if platz_t <= 0.0:
		platz_t = 0.4
		_platz_machen()
	var serie: int = fk.bandshow._serie()
	var laeuft: bool = juke.playing and fk.bandshow.dabei()
	var t: float = b.zeit()
	var harz: bool = b.springt() or b.frei.feiert()
	var wirbel: bool = fk.bandshow.wirbelt()
	fest_t = maxf(0.0, fest_t - delta)
	var hart: bool = laeuft and an_harter_stelle(t) and (serie >= 4 or harz)
	var tobt: bool = fest_t > 0.0 or wirbel or hart and (serie >= WILD_SERIE or harz)
	if tobt and laeuft and not wirbel and ausgerastet != juke.start_ms:
		ausgerastet = juke.start_ms
		_ausrasten()
	elif hart and not pogo_war and not tobt:
		fk.bandshow.sagen(tr("Harte Stelle! Das Publikum macht Pogo!"))
		main.play_sfx("rumpel", main.drum_p, -9.0, 1.3)
	pogo_war = hart or tobt
	wild = move_toward(wild, 1.0 if tobt else (0.75 if hart or harz else clampf(serie * 0.012, 0.06, 0.6) if laeuft else 0.12), delta * 1.3)
	pogo = move_toward(pogo, (1.0 if tobt else 0.7) * (0.35 if main.cfg.sanft else 1.0) if hart or tobt else 0.0, delta * 1.6)
	voll = move_toward(voll, 1.05 if serie >= 25 or tobt else 0.45 + serie * 0.024, delta * 0.3)
	schuettel = move_toward(schuettel, 0.0, delta * 1.2)
	takt = juke.puls() if juke.playing else takt + delta * 1.6
	duell = move_toward(duell, neigung, delta * 0.8)
	var v: int = fk.bandmanager.gilt()
	if v == fk.bandmanager.RAD and rad_t <= 0.0:
		rad_los()
	for m in stoffe:
		m.set_shader_parameter("kohl", 1.0 if v == fk.bandmanager.KOHL else 0.0)
		m.set_shader_parameter("mond", 1.0 if v == fk.bandmanager.MOND else 0.0)
		m.set_shader_parameter("takt", fmod(takt, 4096.0))
		m.set_shader_parameter("wild", wild)
		m.set_shader_parameter("pogo", pogo)
		m.set_shader_parameter("voll", voll)
		m.set_shader_parameter("duell", duell)
		m.set_shader_parameter("mitte", schuettel)
	socken.set_shader_parameter("zeit", fmod(Time.get_ticks_msec() * 0.001, 600.0))
	socken.set_shader_parameter("an", 1.0 if tobt or v == fk.bandmanager.SOCKEN else 0.0)
	if pogo > 0.3:
		_krach(delta)
	_rad(delta)


## Rempeln hört man: Grunzen, Quieken, Gackern
func _krach(delta: float) -> void:
	laut_t -= delta
	if laut_t > 0.0:
		return
	laut_t = randf_range(0.35, 0.8)
	main.play_sfx(["grunz", "quiek", "huhn", "quak", "br_affe", "boing", "kicher"][randi() % 7], main.drum_p, -15.0, randf_range(0.85, 1.3))


func _ausrasten() -> void:
	fk.bandshow.sagen(tr("Das Publikum rastet völlig aus!"))
	toben(7.0)
	main.play_sfx("applaus", main.drum_p, -2.0, 1.1)
	main.play_sfx("trillerpfeife", main.drum_p, -12.0)
	fk.bandshow.feuerwerk(4)
	fk.bandshow.fontaenen()
	fk.bandshow.springen(2)
	if randf() < 0.5:
		rad_los()


## Das Fahrrad liegt auf den Händen und wandert von hinten nach vorn. Keiner weiß, wem es gehört
func _rad(delta: float) -> void:
	rad.visible = rad_t > 0.0 and plaetze.size() > 6
	if not rad.visible:
		return
	rad_t -= delta
	toben(0.3)
	var q := 1.0 - rad_t / 14.0
	var x := lerpf(-4.6, 0.8, q)
	var ab := smoothstep(0.0, 0.06, q) * (1.0 - smoothstep(0.95, 1.0, q))
	rad.transform = Transform3D(Basis.from_euler(Vector3(0.25 * sin(q * 40.0), -PI / 2 + 0.4 * sin(q * 9.0), 1.35 + 0.15 * sin(q * 31.0))).scaled(Vector3.ONE * maxf(0.01, ab)), Vector3(x, 1.75 + 0.14 * absf(sin(takt * PI)), 5.2 + 0.5 * sin(q * 7.0)))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for a in ARTEN:
		var m := tier(a)
		var g := m.get_aabb()
		if m.get_faces().size() / 3 > 780 or g.size.y < 0.8 or g.size.y > 1.75 or g.position.y < -0.02:
			f.append("bandpogo: %s passt nicht (%d Dreiecke, %s)" % [a, m.get_faces().size() / 3, g])
	var auge := Vector3(-8.85, 2.1, 0)
	for n in [1, 3, 5]:
		var bahnen := []
		for k in n:
			var von: Vector3 = fk.bandheld.SPUR[k] + Vector3(1.5, 0, 0)
			var r := Vector3(fk.bandheld.BAND_X + 1.5, 0, 0) - von
			bahnen.append(Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.z)), von))
		var p := platz_liste(bahnen, [], auge, PC)
		for i in p.size():
			for j in i:
				if p[i].distance_to(p[j]) < 0.85:
					f.append("bandpogo: zwei stehen ineinander %s %s" % [p[i], p[j]])
		if p.size() < (24 if n > 3 else 40):
			f.append("bandpogo: bei %d Spielern passen nur %d ins Publikum" % [n, p.size()])
	var satz := preload("res://bandsatz.gd")
	for x in main.juke.SONGS:
		var l: Dictionary = satz.satz(main.juke.text_notes(x.n, x.bpm))
		var o := harte(l, x.get("hart", false))
		var lang := 0
		for e in o:
			lang += e[1] - e[0]
		if o.is_empty() or lang > int(l.ende) * 0.62:
			f.append("bandpogo: %s hat keine guten harten Stellen %s" % [x.t, o])
	return f


func posen() -> void:
	if OS.has_environment("BANDTEST"):
		for m in ["bandpogo", "bandhaare", "bandkleid", "bandnieten", "bandname", "bandzugabe", "bandzettel", "bandaxt", "bandsprung", "bandkampf", "bandmanager", "bandgross", "bandduell", "bandwahl"]:
			if m in fk:
				print("BANDTEST ", m, " ", fk.get(m).selbsttest())
	var b: Node = fk.bandheld
	main.shot_posen.append(["bp_publikum", func():
		await b._szene(3, 15200.0)
		b.bild_t = 15200.0
		b.pkt[main._my_id()] = [4000, 30]
		b.bahnen[main._my_id()].l.serie = 30
		await get_tree().create_timer(2.5).timeout])
	main.shot_posen.append(["bp_pogo", func():
		b.pkt[main._my_id()] = [9000, 70]
		b.bahnen[main._my_id()].l.serie = 70
		stellen = [[0, 99999]]
		ausgerastet = -1
		await get_tree().create_timer(1.6).timeout
		rad_los()
		await get_tree().create_timer(3.6).timeout])
