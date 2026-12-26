extends "res://spassort.gd"
## Runde 196 Punkt 177 "Das Dschungel-Dorf ist bewohnt": Palma, Beni, Mika und der kleine Pepe haben einen Tagesablauf (PLAN), und drei Häuser
## sind innen begehbar: Palmas Suppenhaus (zwei Zutaten = eine von zehn Suppen), Benis Trommelhaus (Rhythmus nachspielen) und Mikas
## Maskenhaus (Masken, die alle auf dem Kopf sehen). Am Abend sitzen alle am Feuer, nachts schlafen sie im vierten Haus.
## Wo jemand ist, folgt nur aus der Tageszeit, darum muss niemand Wege herumschicken. Der Host hält den Rest in s und schickt ihn bei jeder Änderung.
## Weit weg schläft alles: Häuser ab NAH_HAUS, Bewohner und Einrichtung ab NAH_INNEN. Modelle: art/dorf199.py
## main.prog.dorf199 {da, suppe: [gekochte], masken: [aufgesetzte], gift: [einmalige Geschenke]}

const PLATZ := AABB()
const D := "dorf199"
const NAH_HAUS := 330.0
const NAH_INNEN := 85.0
const BODEN := 0.7
const TAG_S := 720.0           # wie main.DAY_SECONDS
const TEMPO := 1.7
const LOHN := 8.0
const FEUER := Vector3(-2, 0, 2)
const HUB := Vector3(0, 0, -5)  # über diesen Punkt laufen alle Wege
const FANG_R := 8.0
const TOBEN_R := 5.0
## Häuser: [Hülle, Einrichtung, Ort im Dorf, Drehung]. Die Tür schaut zur Dorfmitte
const HAEUSER := {
	"s": ["HausSuppe", "InnenSuppe", Vector3(-16, 0, 0), -1.5708],
	"t": ["HausTrommel", "InnenTrommel", Vector3(-8.7, 0, -14.6), -2.606],
	"m": ["HausMasken", "InnenMasken", Vector3(8.5, 0, -14.7), 2.617]}
const SCHLAF := Vector3(16, 0, -2)       # das alte Pfahlhaus aus main.gd
const LEINE := [Vector3(18, 0, 6), 1.249]
## Wer ist ab wann wo (Tageszeit 0 bis 1)?
const PLAN := {
	"Palma": [[0.25, "kessel"], [0.69, "bank"], [0.86, "schlaf"]],
	"Beni": [[0.25, "strand"], [0.36, "trommeln"], [0.68, "feuer"], [0.87, "schlaf"]],
	"Mika": [[0.26, "leine"], [0.38, "masken"], [0.70, "tanz"], [0.85, "schlaf"]],
	"Pepe": [[0.27, "toben"], [0.42, "zuschauen"], [0.54, "toben"], [0.705, "tanz"], [0.83, "schlaf"]]}
const SAETZE := {
	"Palma": {"kessel": ["Wirf ruhig etwas hinein! Schlimmer als gestern wird es nicht.", "Suppe ist, wenn alles sich im Topf verträgt."],
		"bank": ["Setz dich! Das Feuer erzählt gleich etwas.", "Meine Suppe und dieses Feuer. Mehr braucht ein Abend nicht."], "": ["Ich muss mich beeilen, der Topf wartet nicht."]},
	"Beni": {"strand": ["Eins und zwei! Die Krabben machen auch schon mit.", "Morgens turne ich, dann trommelt es sich leichter."],
		"trommeln": ["Hör zu und spiel es mir nach! Fang leicht an, schwer wird es von allein.", "Die große Trommel heißt Berta. Sie ist die netteste."],
		"feuer": ["Tanz, solange ich trommle! Und ich trommle lange.", "Pepe tanzt wie ein Huhn. Ein sehr gutes Huhn."], "": ["Bum, tak, bum. Ach, ich übe nur im Kopf."]},
	"Mika": {"leine": ["Der Wind trocknet die Wäsche. Ich halte sie nur fest.", "Pepes Hemd war gestern noch gelb. Glaube ich."],
		"masken": ["Setz eine auf! Danach bist du jemand anderes, nur mit deinen Füßen.", "Diese hier wird ein Fisch. Oder ein sehr nasser Vogel."],
		"tanz": ["Mach mit! Falsch tanzen gibt es bei uns nicht.", "Links, links, rechts, und dann einfach hüpfen!"], "": ["Ich habe Farbe an der Nase, oder?"]},
	"Pepe": {"toben": ["Fang mich! Ich bin schneller als der Wind!", "Ich darf überall hin. Nur nicht ins Meer."],
		"zuschauen": ["Psst! Onkel Beni übt den schweren Teil.", "Ich darf auch bald auf die große Trommel hauen."],
		"tanz": ["Ich bin gar nicht müde! Gar nicht!", "Guck mal, was ich kann!"], "": ["Tap, tap, tap, tap!"]}}
## Zutat: [Modelldatei, Modell, Größe, Farbe]
const ZUTATEN := [["fruechte", "Banane", 0.55, Color(1.0, 0.85, 0.25), "Banane"], ["fruechte", "Kokos", 0.4, Color(0.96, 0.92, 0.82), "Kokosnuss"],
	["items", "pilz", 0.5, Color(0.75, 0.5, 0.35), "Pilz"], ["items", "melone", 0.4, Color(0.95, 0.35, 0.4), "Melone"]]
## Suppe aus zwei Zutaten: [Name, was man nach dem Kosten sagt]
const SUPPEN := {"00": ["Affensuppe", "Uh, uh! Ich will auf einen Baum!"], "01": ["Palmensuppe", "Schmeckt wie Ferien!"], "02": ["Hüpfsuppe", "Boing! Mein Bauch hüpft!"],
	"03": ["Sonnensuppe", "Jetzt scheint die Sonne in meinem Bauch!"], "11": ["Knacksuppe", "Krack! Das war die Schale. Hoffe ich."], "12": ["Wolkensuppe", "Ich fühle mich ganz leicht!"],
	"13": ["Meersuppe", "Ich höre das Meer rauschen!"], "22": ["Waldsuppe", "Schmeckt nach Regen. Nach gutem Regen."], "23": ["Blubbersuppe", "Hicks! Da kommt eine Blase!"], "33": ["Kernsuppe", "Achtung, ich spucke Kerne!"]}
const MASKEN := [["Tukan", "Ein Tukan! Krah! Pass auf deinen Schnabel auf."], ["Frosch", "Ein Frosch! Hier drinnen wird aber nicht gequakt."], ["Sonne", "Oh, ist das hell hier! Eine Sonne!"],
	["Melone", "Eine Melone mit Beinen. Palma darf dich nicht sehen!"], ["Fisch", "Ein Fisch! Kannst du überhaupt an Land atmen?"], ["Blume", "Was für eine schöne Blume! Soll ich dich gießen?"]]
## Trommel: [x, Tonhöhe], von der großen links bis zur kleinen. In der Mitte ist der Gang für Beni frei
const TROMMELN := [[-1.95, 0.6, 3], [2.0, 0.8, 2], [-0.85, 1.05, 1], [0.8, 1.4, 0]]
const NOTE_S := 0.55

var insel: Node3D               # alles hängt daran, Ursprung = Mitte vom Dorf
var innen: Node3D
var leute := {}                 # Name -> {n, k, arm_l, arm_r, bein_l, bein_r, kopf, wort}
var teile := {}
var s := {"topf": [], "suppe": "", "masken": {}, "echo": {}, "fang": {}}
var vor_ms := -99999            # da begann Beni vorzuspielen
var vor := []
var fang_ms := 0
var fang_warte := 0.0
var pruef := 0.0
var plauder := 5.0
var takt_t := 0.0
var takt_nr := 0
var gekostet := {}              # Peer -> [Farbe, Sekunden]
var ruhe := 0.0                 # Host: so lange hat niemand mehr getrommelt


func _init() -> void:
	pass


func offen() -> bool:
	return main.inseln_open()


func mitte() -> Vector3:
	return main.INSELN[0].pos


func welt(p: Vector3) -> Vector3:
	return mitte() + p


static func haus(h: String, p: Vector3) -> Vector3:
	return Transform3D(Basis(Vector3.UP, HAEUSER[h][3]), HAEUSER[h][2]) * p


func daten() -> Dictionary:
	return main.prog.get_or_add("dorf199", {})


# ---------------------------------------------------------------- Tagesablauf

## Weg vom HUB bis zum Platz
static func pfad(st: String) -> Array:
	match st:
		"kessel":
			return [haus("s", Vector3(0, 0, -4.9)), haus("s", Vector3(0, BODEN, -3.2)), haus("s", Vector3(0.6, BODEN, -0.8)), haus("s", Vector3(1.2, BODEN, 0.4)), haus("s", Vector3(1.5, BODEN, 1.3))]
		"trommeln":
			return [haus("t", Vector3(0, 0, -4.7)), haus("t", Vector3(0, BODEN, -2.8)), haus("t", Vector3(0, BODEN, 1.6))]
		"zuschauen":
			return [haus("t", Vector3(0, 0, -4.7)), haus("t", Vector3(0, BODEN, -2.8)), haus("t", Vector3(1.9, BODEN, -1.2))]
		"masken":
			return [haus("m", Vector3(0, 0, -4.9)), haus("m", Vector3(0, BODEN, -2.9)), haus("m", Vector3(0.1, BODEN, 0.3)), haus("m", Vector3(-1.4, BODEN, 0.65))]
		"leine":
			return [Vector3(12.5, 0, 2.2), Transform3D(Basis(Vector3.UP, LEINE[1]), LEINE[0]) * Vector3(0.5, 0, -0.7)]
		"strand":
			return [Vector3(5.5, 0, 3), Vector3(4, 0, 14), Vector3(3.5, 0, 22.6)]
		"bank":
			return [FEUER + Vector3(0, 0, -3.1)]
		"feuer":
			return [FEUER + Vector3(-2.45, 0, -2.1)]
		"tanz":
			return [FEUER + Vector3(1.8, 0, -1.8)]
		"toben":
			return [FEUER + Vector3(0, 0, -TOBEN_R)]
	return [Vector3(12.2, 0, -3.2)]


## Wohin schaut man dort?
static func blick(st: String) -> Vector3:
	return {"kessel": haus("s", Vector3(0, 0, 0.9)), "trommeln": haus("t", Vector3(0, 0, -4)), "zuschauen": haus("t", Vector3(0, 0, 1.6)), "masken": haus("m", Vector3(-1.6, 0, -0.3)),
		"leine": LEINE[0], "strand": Vector3(4, 0, 60), "schlaf": SCHLAF}.get(st, FEUER)


## [Ort, Ziel des Blicks, Platz ("" = unterwegs)] zur Tageszeit dt
static func wo_ist(wer: String, dt: float) -> Array:
	var pl: Array = PLAN[wer]
	var i := pl.size() - 1
	for k in pl.size():
		if dt >= float(pl[k][0]):
			i = k
	if dt < float(pl[0][0]):
		i = pl.size() - 1
	var alt := pfad(pl[i - 1][1])
	alt.reverse()
	var l: Array = alt + [HUB] + pfad(pl[i][1])
	var rest := fposmod(dt - float(pl[i][0]), 1.0) * TAG_S * TEMPO
	for k in range(1, l.size()):
		var d: float = l[k - 1].distance_to(l[k])
		if rest < d:
			return [l[k - 1].lerp(l[k], rest / d), l[k], ""]
		rest -= d
	var st: String = pl[i][1]
	if st == "tanz" or st == "toben":  # im Kreis ums Feuer, vom Ende des Weges aus
		var r := 2.0 if st == "tanz" else TOBEN_R
		var a := (-PI / 4 if st == "tanz" else -PI / 2) + rest * (1.0 if st == "tanz" else 1.6) / r
		return [FEUER + Vector3(cos(a), 0, sin(a)) * r, FEUER + Vector3(cos(a + 0.3), 0, sin(a + 0.3)) * r, st]
	return [l[-1], blick(st), st]


func fang_ort(t: float) -> Vector3:
	var a: float = float(s.fang.w) + float(s.fang.ri) * float(s.fang.v) / FANG_R * t
	return FEUER + Vector3(cos(a), 0, sin(a)) * FANG_R


func _fang_t() -> float:
	return (Time.get_ticks_msec() - fang_ms) / 1000.0


# ---------------------------------------------------------------- Bauen

func _wand(k: StaticBody3D, h: String, groesse: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = groesse
	cs.shape = b
	cs.transform = Transform3D(Basis(Vector3.UP, HAEUSER[h][3]), HAEUSER[h][2]) * Transform3D(Basis.from_euler(rot), pos)
	k.add_child(cs)


## Rampe über der Treppe: vorn bei z, oben auf dem Boden
func _rampe(k: StaticBody3D, h: String, breit: float, z: float) -> void:
	var lang := 1.45
	var w := atan2(BODEN, lang)
	var l := sqrt(BODEN * BODEN + lang * lang)
	_wand(k, h, Vector3(breit, 0.2, l), Vector3(0, BODEN * 0.5 - 0.1, z - lang * 0.5), Vector3(-w, 0, 0))


func _huelle() -> void:
	insel = Node3D.new()
	insel.name = "InselDorf"
	main.add_child(insel)
	insel.global_position = mitte()
	var k := StaticBody3D.new()
	insel.add_child(k)
	for h in HAEUSER:
		if not headless:
			var mi: MeshInstance3D = fk.teil(insel, D, HAEUSER[h][0], HAEUSER[h][2], HAEUSER[h][3])
			mi.visibility_range_end = NAH_HAUS
	# Suppenhaus: runder Boden, Wand aus schmalen Kisten, vorn die Tür
	var cs := CollisionShape3D.new()
	var zy := CylinderShape3D.new()
	zy.radius = 3.1   # genau bis zur Rampe, sonst bleibt man an der Kante hängen
	zy.height = BODEN
	cs.shape = zy
	cs.position = HAEUSER.s[2] + Vector3(0, BODEN * 0.5, 0)
	k.add_child(cs)
	for i in 27:
		var a := deg_to_rad(24.0 + 12.0 * i)
		_wand(k, "s", Vector3(0.72, 6.0, 0.2), Vector3(sin(a) * 3.12, 3.0, -cos(a) * 3.12), Vector3(0, -a, 0))
	_rampe(k, "s", 1.6, -3.1)
	_wand(k, "s", Vector3(1.5, 1.2, 1.5), Vector3(0, BODEN + 0.6, 0.9))
	_wand(k, "s", Vector3(0.5, 1.0, 2.7), Vector3(-2.45, BODEN + 0.5, 0.1))
	_wand(k, "s", Vector3(1.1, 0.75, 1.1), Vector3(2.0, BODEN + 0.37, -0.5))
	# Trommelhaus: offen, hüfthohe Wände
	_wand(k, "t", Vector3(6.6, BODEN, 5.6), Vector3(0, BODEN * 0.5, 0))
	_wand(k, "t", Vector3(6.4, 3.0, 0.3), Vector3(0, BODEN + 1.5, 2.55))
	for x in [-1.0, 1.0]:
		_wand(k, "t", Vector3(0.3, 1.7, 5.4), Vector3(3.05 * x, BODEN + 0.85, 0))
		_wand(k, "t", Vector3(2.1, 1.7, 0.3), Vector3(2.05 * x, BODEN + 0.85, -2.55))
	_rampe(k, "t", 2.0, -2.8)
	for t in TROMMELN:
		var br: float = [0.5, 0.62, 0.8, 1.05][t[2]]
		_wand(k, "t", Vector3(br, 0.9, br), Vector3(t[0], BODEN + 0.45, 0.5))
	# Maskenhaus
	_wand(k, "m", Vector3(5.6, BODEN, 5.8), Vector3(0, BODEN * 0.5, 0))
	_wand(k, "m", Vector3(5.4, 3.4, 0.2), Vector3(0, BODEN + 1.7, 2.78))
	for x in [-1.0, 1.0]:
		_wand(k, "m", Vector3(0.2, 3.4, 5.6), Vector3(2.63 * x, BODEN + 1.7, 0))
		_wand(k, "m", Vector3(1.85, 3.4, 0.2), Vector3(1.72 * x, BODEN + 1.7, -2.78))
	_rampe(k, "m", 1.6, -2.95)
	_wand(k, "m", Vector3(1.7, 0.85, 0.75), Vector3(-1.6, BODEN + 0.42, -0.3))
	# Dorfplatz
	for b in [[Vector3(2.2, 0.6, 2.2), FEUER], [Vector3(2.0, 0.5, 0.5), FEUER + Vector3(0, 0, -3.1)], [Vector3(2.0, 0.5, 0.5), FEUER + Vector3(0, 0, 3.1)], [Vector3(0.5, 0.5, 2.0), FEUER + Vector3(3.1, 0, 0)], [Vector3(0.5, 0.5, 2.0), FEUER + Vector3(-3.1, 0, 0)]]:
		var c := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		c.shape = bx
		c.position = b[1] + Vector3(0, b[0].y * 0.5, 0)
		k.add_child(c)


func _h(h: String, name_: String, p: Vector3, glb := D, gr := 1.0, ry := 0.0) -> MeshInstance3D:
	return fk.teil(innen, glb, name_, haus(h, p), HAEUSER[h][3] + ry, gr)


func _licht(p: Vector3, c: Color, weit: float, stark: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = weit
	l.light_energy = stark
	l.position = p
	innen.add_child(l)
	return l


func _staub(p: Vector3, c: Color, menge: int, hoch: float, streu: float, gr: float) -> CPUParticles3D:
	var t := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE * gr
	b.material = fk.mat(c).duplicate()
	b.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.mesh = b
	t.amount = menge
	t.lifetime = 1.1
	t.direction = Vector3.UP
	t.spread = 12.0
	t.gravity = Vector3.ZERO
	t.initial_velocity_min = hoch * 0.6
	t.initial_velocity_max = hoch
	t.angular_velocity_max = 160.0
	t.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	t.emission_sphere_radius = streu
	var kurve := Curve.new()
	kurve.add_point(Vector2(0, 1))
	kurve.add_point(Vector2(1, 0))
	t.scale_amount_curve = kurve
	t.position = p
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	innen.add_child(t)
	return t


func _innen() -> void:
	innen = Node3D.new()
	insel.add_child(innen)
	for h in HAEUSER:
		_h(h, HAEUSER[h][1], Vector3.ZERO)
	teile["lampen"] = [_licht(haus("s", Vector3(0, 3.0, -0.6)), Color(1.0, 0.78, 0.5), 6.5, 1.1), _licht(haus("t", Vector3(0, 3.1, 0)), Color(1.0, 0.8, 0.5), 7.0, 1.0), _licht(haus("m", Vector3(0, 3.0, 0)), Color(1.0, 0.85, 0.65), 6.5, 1.2)]
	# Suppenhaus
	teile["suppe"] = _h("s", "Suppe", Vector3(0, BODEN + 0.9, 0.9))
	teile["suppe"].material_override = StandardMaterial3D.new()
	teile["loeffel"] = _h("s", "Loeffel", Vector3(0, BODEN + 0.75, 0.9))
	teile["dampf"] = _staub(haus("s", Vector3(0, BODEN + 1.1, 0.9)), Color(1, 1, 1), 8, 0.7, 0.3, 0.07)
	for i in 4:
		_h("s", "Korb", _korb(i))
		for j in 3:
			var z: Array = ZUTATEN[i]
			var m := _h("s", z[1], _korb(i) + Vector3(0.09 * cos(j * 2.1), 0.14, 0.09 * sin(j * 2.1)), z[0], 1.0, j * 1.9)
			var g: float = 0.26 / maxf(0.01, m.mesh.get_aabb().get_longest_axis_size())   # jede Zutat gleich groß
			m.scale = Vector3.ONE * g
	teile["tafel"] = Node3D.new()
	innen.add_child(teile.tafel)
	_tafel()
	# Trommelhaus
	for i in 4:
		teile["tr%d" % i] = _h("t", "DorfTrommel%d" % TROMMELN[i][2], _trommel(i))
	# Maskenhaus
	for i in 6:
		teile["ma%d" % i] = _h("m", "Maske" + MASKEN[i][0], _haken(i))
		teile["hk%d" % i] = fk.rolle(innen, 0.11, 0.16, haus("m", _haken(i) + Vector3(0, 0, 0.04)), Color(0.5, 0.33, 0.2), 10, Vector3(PI / 2, HAEUSER.m[3], 0))  # leerer Haken: nur er leuchtet beim Hinschauen
	# Dorfplatz
	fk.teil(innen, D, "DorfFeuer", FEUER)
	for i in 4:
		var w := i * PI / 2
		fk.teil(innen, D, "DorfBank", FEUER + Vector3(sin(w), 0, cos(w)) * 3.1, w)
		var f := w + PI / 4
		fk.teil(innen, D, "DorfFackel", FEUER + Vector3(sin(f), 0, cos(f)) * 6.5)
	fk.teil(innen, D, "DorfTrommel2", FEUER + Vector3(-1.95, 0, -1.65))
	fk.teil(innen, D, "DorfLeine", LEINE[0], LEINE[1])
	teile["waesche"] = fk.teil(innen, D, "DorfWaesche", LEINE[0] + Vector3(0, 1.9, 0), LEINE[1])
	for p in [Vector3(-12.6, 0, 3.4), Vector3(-13.3, 0, 4.2), Vector3(4.6, 0, -11.6)]:
		fk.teil(innen, D, "DorfKrug", p)
	teile["flamme"] = _staub(FEUER + Vector3(0, 0.4, 0), Color(1.0, 0.55, 0.15), 22, 1.9, 0.4, 0.26)
	teile["glut"] = _staub(FEUER + Vector3(0, 0.4, 0), Color(1.0, 0.85, 0.35), 12, 1.3, 0.25, 0.2)
	teile["schein"] = _licht(FEUER + Vector3(0, 1.6, 0), Color(1.0, 0.6, 0.28), 14.0, 2.4)
	teile["nacht"] = _licht(SCHLAF + Vector3(-2.9, 3.4, -0.4), Color(1.0, 0.75, 0.4), 5.0, 1.2)
	for wer in PLAN:
		_figur(wer)
	_masken_zeigen()


static func _korb(i: int) -> Vector3:
	return Vector3(-2.42, BODEN + 0.885, 1.08 - 0.66 * i)


static func _trommel(i: int) -> Vector3:
	return Vector3(TROMMELN[i][0], BODEN, 0.5)


static func _haken(i: int) -> Vector3:
	return Vector3(-2.2 + 0.88 * i, BODEN + 1.72, 2.38)


func _figur(wer: String) -> void:
	var n := Node3D.new()
	n.name = "Dorf" + wer
	innen.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	var f := {"n": n, "k": k, "geh": 0.0, "wort": 0}
	for t in {"rumpf": "Rumpf", "kopf": "Kopf", "arm_l": "ArmL", "arm_r": "ArmR", "bein_l": "BeinL", "bein_r": "BeinR"}.keys():
		var nm: String = wer + {"rumpf": "Rumpf", "kopf": "Kopf", "arm_l": "ArmL", "arm_r": "ArmR", "bein_l": "BeinL", "bein_r": "BeinR"}[t]
		f[t] = fk.teil(k, D, nm, main.glb_pos("res://models/dorf199.glb", nm))
	n.position = wo_ist(wer, main.day_time)[0]
	leute[wer] = f


## Zehn Felder: was schon gekocht wurde, steht mit Farbe und Namen da
func _tafel() -> void:
	if not teile.has("tafel"):
		return
	for c in teile.tafel.get_children():
		c.queue_free()
	var schon: Array = daten().get("suppe", [])
	var i := 0
	for k in SUPPEN:
		var p := haus("s", Vector3(0.92 - 0.46 * (i % 5), BODEN + 1.98 - 0.46 * (i / 5), 2.62))
		var an: bool = k in schon
		if an:
			var r: MeshInstance3D = fk.rolle(teile.tafel, 0.1, 0.03, p + Vector3(0, 0.08, 0), _farbe(k), 12)
			r.basis = Basis(Vector3.UP, HAEUSER.s[3]) * Basis(Vector3.RIGHT, PI / 2)
		var l: Label3D = fk.schild(teile.tafel, tr(SUPPEN[k][0]) if an else "?", p + Vector3(0, -0.1 if an else 0.03, 0), 15 if an else 40, Color(0.25, 0.15, 0.08), HAEUSER.s[3] + PI)
		l.outline_size = 0
		i += 1


static func _farbe(k: String) -> Color:
	return ZUTATEN[int(k[0])][3].lerp(ZUTATEN[int(k[1])][3], 0.5)


# ---------------------------------------------------------------- Host

func _bei(peer: int, p: Vector3, r: float) -> bool:
	var pl: Node3D = main._player(peer)
	return pl != null and main._flat(pl.global_position).distance_to(main._flat(welt(p))) < r


## Kleines Geschenk ans Team, jedes nur einmal
func _geschenk(k: String, satz: String) -> void:
	var g: Array = daten().get_or_add("gift", [])
	if k in g:
		return
	g.append(k)
	var m: float = fk.preis(LOHN)
	main.money += m
	main._send_team(0, satz % main.fmt(m))
	main.sync_prog.rpc(main.prog)


## was: korb, suppe, schlag, beni, maske, pepe, erwischt
@rpc("any_peer", "call_local", "reliable")
func req(was: String, i: int) -> void:
	if not multiplayer.is_server() or not offen():
		return
	var peer: int = main._sender()
	match was:
		"korb":
			if i < 0 or i > 3 or s.suppe != "" or not _bei(peer, HAEUSER.s[2], 5.0):
				return
			s.topf.append(i)
			tat.rpc("korb", peer, i)
			if s.topf.size() == 2:
				s.topf.sort()
				s.suppe = "%d%d" % s.topf
				s.topf = []
				var l: Array = daten().get_or_add("suppe", [])
				if not s.suppe in l:
					l.append(s.suppe)
					main.sync_prog.rpc(main.prog)
				if l.size() == SUPPEN.size():
					_geschenk("suppe", "Ihr habt alle zehn Suppen gekocht! Palma schenkt euch ihr Löffelgeld: +%s Geld.")
			_senden()
		"suppe":
			if s.suppe == "" or not _bei(peer, HAEUSER.s[2], 5.0):
				return
			tat.rpc("kosten", peer, int(s.suppe))
			s.suppe = ""
			_senden()
		"schlag":
			if i < 0 or i > 3 or not _bei(peer, HAEUSER.t[2], 5.5):
				return
			tat.rpc("schlag", peer, i)
			_echo(i)
		"beni":
			if s.echo.is_empty() and _bei(peer, HAEUSER.t[2], 6.0) and wo_ist("Beni", main.day_time)[2] == "trommeln":
				_runde(0)
		"maske":
			if i < 0 or i > 5 or not _bei(peer, HAEUSER.m[2], 5.5):
				return
			if int(s.masken.get(peer, -1)) == i:
				s.masken.erase(peer)
			elif not i in s.masken.values():
				s.masken[peer] = i
				tat.rpc("maske", peer, i)
				var l: Array = daten().get_or_add("masken", [])
				if not l.any(func(x): return int(x) == i):
					l.append(i)
					main.sync_prog.rpc(main.prog)
				if l.size() == MASKEN.size():
					_geschenk("masken", "Alle sechs Masken waren schon auf euren Köpfen! Mika freut sich: +%s Geld.")
			_senden()
		"pepe":
			if s.fang.is_empty() and wo_ist("Pepe", main.day_time)[2] == "toben" and _bei(peer, FEUER, 12.0):
				var o: Vector3 = wo_ist("Pepe", main.day_time)[0] - FEUER
				s.fang = {"n": 0, "w": atan2(o.z, o.x), "ri": 1, "v": 5.6}
				_senden()
		"erwischt":
			if s.fang.is_empty() or _fang_t() < 0.8 or not _bei(peer, fang_ort(_fang_t()), 4.0 + float(s.fang.v)):  # eine Sekunde Verzögerung im Netz ist erlaubt, sonst fängt ein Freund mit lahmer Leitung ihn nie
				return
			var o := fang_ort(_fang_t()) - FEUER
			s.fang = {"n": int(s.fang.n) + 1, "w": atan2(o.z, o.x), "ri": -int(s.fang.ri), "v": float(s.fang.v) + 0.7}
			tat.rpc("erwischt", peer, int(s.fang.n))
			if int(s.fang.n) >= 3:
				s.fang = {}
				_geschenk("fang", "Pepe ist dreimal gefangen! Er schenkt euch seine Muschelkasse: +%s Geld.")
			_senden()


func _runde(r: int) -> void:
	var f := []
	for k in 3 + r:
		f.append(randi() % 4)
	s.echo = {"f": f, "r": r, "n": 0}
	ruhe = 0.0
	tat.rpc("vor", r, 0, f)
	_senden()


func _echo(i: int) -> void:
	ruhe = 0.0
	if s.echo.is_empty() or (Time.get_ticks_msec() - vor_ms) / 1000.0 < 0.8 + NOTE_S * vor.size() - 0.2:
		return
	if int(s.echo.f[int(s.echo.n)]) != i:
		s.echo.n = 0
		tat.rpc("falsch", int(s.echo.r), 0, s.echo.f)
		return
	s.echo.n = int(s.echo.n) + 1
	if int(s.echo.n) < s.echo.f.size():
		return
	var r: int = int(s.echo.r) + 1
	if r < 3:
		_runde(r)
		return
	s.echo = {}
	_senden()
	tat.rpc("gewonnen", 0, 0)
	_geschenk("trommel", "Ihr trommelt wie Beni! Das Dorf legt für euch zusammen: +%s Geld.")


func _senden() -> void:
	stand.rpc(s, _fang_t() if not s.fang.is_empty() and s.fang.has("los") else 0.0)
	if not s.fang.is_empty():
		s.fang["los"] = 1


func fuer_neue(id: int) -> void:
	stand.rpc_id(id, s, _fang_t())


func _host() -> void:
	if not daten().has("da") and main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(mitte()) < 40.0):
		daten()["da"] = 1
		main.sync_prog.rpc(main.prog)
		main._send_team(0, "Willkommen im Dschungel-Dorf! In drei Häuser darf man hinein: Suppe, Trommeln und Masken.")
	var weg_ := false
	for peer in s.masken.keys():
		if not _bei(peer, Vector3.ZERO, 45.0):  # die Masken bleiben im Dorf
			s.masken.erase(peer)
			weg_ = true
	if not s.fang.is_empty() and _fang_t() > 45.0:
		s.fang = {}
		tat.rpc("entwischt", 0, 0)
		weg_ = true
	if weg_:
		_senden()
	if not s.echo.is_empty():
		ruhe += 0.5
		if ruhe > 40.0:
			s.echo = {}
			_senden()


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func stand(d: Dictionary, fang_alter: float) -> void:
	s = d.duplicate(true)
	fang_ms = Time.get_ticks_msec() - int(fang_alter * 1000.0)
	if innen:
		_tafel()
		_masken_zeigen()


func _masken_zeigen() -> void:
	for i in 6:
		teile["ma%d" % i].visible = not i in s.masken.values()
		teile["hk%d" % i].visible = i in s.masken.values()


func _sagt(wer: String, text: String, sek := 4.5) -> void:
	if innen and innen.visible and leute[wer].n.visible and fk.nah(leute[wer].n, 14.0):
		fk.gerede.sagt(leute[wer].n, text, sek, 1.55 if wer == "Pepe" else 2.05)


func ton(name_: String, p: Vector3, laut := 0.0, hoch := 1.0) -> void:
	if not headless and main.local_player and main.local_player.global_position.distance_to(welt(p)) < 45.0:
		main.play_sfx(name_, welt(p), laut, hoch)


@rpc("authority", "call_local", "reliable")
func tat(was: String, peer: int, i: int, f := []) -> void:
	if was in ["vor", "falsch"]:
		vor = f
		vor_ms = Time.get_ticks_msec() + (1200 if was == "falsch" or peer > 0 else 0)
	if was == "entwischt":
		_sagt("Pepe", "Zu langsam! Ich gewinne! Ich gewinne immer!")
	if headless or innen == null:
		return
	var kessel := haus("s", Vector3(0, BODEN + 1.0, 0.9))
	var p: Node3D = main._player(peer)
	match was:
		"korb":
			ton("plumps", kessel, 0.0, 1.2)
			main.chips(welt(kessel), ZUTATEN[i][3], 16)
			if s.topf.size() < 2 and s.suppe == "":
				_sagt("Palma", "Gut! Jetzt noch eine Zutat.", 3.0)
		"kosten":
			var k := "%02d" % i
			ton("blubber", kessel, 0.0, 1.0)
			gekostet[peer] = [_farbe(k), 6.0]
			if p:
				main.float_text(p.global_position + Vector3(0, 2.6, 0), SUPPEN[k][1], Color(1.0, 0.95, 0.75), 46)
				if k == "02" and p == main.local_player:
					p.velocity.y = 7.0
		"schlag":
			ton("bongo", haus("t", _trommel(i)), 2.0, TROMMELN[i][1])
			teile["tr%d" % i].set_meta("an", 1.0)
		"vor":
			_sagt("Beni", ["Hör zu! Und dann du.", "Sehr gut! Jetzt etwas länger.", "Und jetzt der schwere Teil!"][peer], 2.4)
		"falsch":
			_sagt("Beni", "Fast! Ich spiele es noch einmal.", 2.4)
		"gewonnen":
			main.confetti_at(welt(haus("t", Vector3(0, 2.5, 0))))
			ton("perfekt", haus("t", Vector3.ZERO))
			_sagt("Beni", "Hey! Du bist ja ein richtiger Trommler!", 4.5)
		"maske":
			ton("pop", haus("m", _haken(i)), 0.0, 1.1)
			_sagt("Mika", MASKEN[i][1])
		"erwischt":
			ton("kicher", leute.Pepe.n.position, 2.0, 1.4)
			main.chips(leute.Pepe.n.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.35), 20)
			_sagt("Pepe", ["Erwischt! Aber jetzt laufe ich andersherum!", "Schon wieder! Noch einmal, noch einmal!", "Na gut. Du bist auch schneller als der Wind."][clampi(i - 1, 0, 2)], 3.0)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null or not main.is_inside_tree():
		return
	pruef -= delta
	var weit: float = main._flat(main.local_player.global_position).distance_to(mitte())
	if pruef <= 0.0:
		pruef = 0.5
		if insel == null and weit < NAH_HAUS:
			_huelle()
		if insel and not headless:
			if innen == null and weit < NAH_INNEN and offen():
				_innen()
			if innen:
				innen.visible = weit < NAH_INNEN + 10.0
		if multiplayer.is_server() and offen():
			_host()
	if innen and innen.visible:
		_leben(delta)
	_koepfe(delta)


## Masken sitzen vor dem Gesicht, wer Suppe gekostet hat, dampft noch ein bisschen bunt
func _koepfe(delta: float) -> void:
	for p in main.players_node.get_children():
		var i: int = int(s.masken.get(p.peer_id, -1))
		var alt: Node3D = p.get_meta("maske199") if p.has_meta("maske199") else null
		if not is_instance_valid(alt):
			alt = null
		if (alt == null) != (i < 0) or alt and int(alt.get_meta("nr")) != i:
			if alt:
				alt.queue_free()
			p.remove_meta("maske199")
			if i >= 0 and p.head and not headless:
				var m: MeshInstance3D = fk.teil(p.head, D, "Maske" + MASKEN[i][0], Vector3(0, 0.08, -0.38), 0.0, 1.05)
				m.set_meta("nr", i)
				p.set_meta("maske199", m)
	for peer in gekostet.keys():
		var g: Array = gekostet[peer]
		var p: Node3D = main._player(peer)
		if p and fmod(g[1], 0.5) < delta:
			main.chips(p.global_position + Vector3(0, 2.2, 0), g[0], 6)
		g[1] -= delta
		if g[1] <= 0.0:
			gekostet.erase(peer)


func _leben(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var dt: float = main.day_time
	var dunkel: bool = main.is_night()
	var feuer := dt > 0.665 and dt < 0.99
	teile.flamme.emitting = feuer
	teile.glut.emitting = feuer
	teile.schein.visible = feuer
	teile.schein.light_energy = 2.2 + 0.35 * sin(t * 11.0) + 0.25 * sin(t * 17.3)
	teile.nacht.visible = dunkel
	for l in teile.lampen:
		l.visible = dunkel or dt > 0.6
	teile.waesche.rotation.x = 0.12 * sin(t * 1.7) + 0.05 * sin(t * 4.1)
	var c: Color = _farbe(s.suppe) if s.suppe != "" else (ZUTATEN[int(s.topf[0])][3] if s.topf.size() == 1 else Color(0.55, 0.72, 0.8))
	var stoff: StandardMaterial3D = teile.suppe.material_override
	stoff.albedo_color = stoff.albedo_color.lerp(c, minf(1.0, delta * 3.0))
	var ruehrt: bool = leute.Palma.get("st", "") == "kessel"
	if ruehrt:
		teile.loeffel.position = haus("s", Vector3(0.28 * cos(t * 2.2), BODEN + 0.78, 0.9 + 0.28 * sin(t * 2.2)))
	teile.dampf.emitting = ruehrt or s.suppe != ""
	for i in 4:
		var tr_: MeshInstance3D = teile["tr%d" % i]
		var an: float = maxf(0.0, float(tr_.get_meta("an", 0.0)) - delta * 4.0)
		tr_.set_meta("an", an)
		tr_.scale = Vector3(1.0 + 0.06 * an, 1.0 - 0.14 * an, 1.0 + 0.06 * an)
	var alt_t := (Time.get_ticks_msec() - vor_ms) / 1000.0 - 0.8
	if alt_t < vor.size() * NOTE_S and int((alt_t - delta) / NOTE_S + 1.0) != int(alt_t / NOTE_S + 1.0) and alt_t >= 0.0:
		var i: int = vor[clampi(int(alt_t / NOTE_S), 0, vor.size() - 1)]
		ton("bongo", haus("t", _trommel(i)), 2.0, TROMMELN[i][1])
		teile["tr%d" % i].set_meta("an", 1.0)
		main.chips(welt(haus("t", _trommel(i) + Vector3(0, 1.0, 0))), Color(1.0, 0.9, 0.4), 6)
	for wer in leute:
		_bewegen(wer, leute[wer], delta, t)
	_musik(delta, dt)
	_plaudern(delta)
	fang_warte -= delta
	if not s.fang.is_empty() and fang_warte <= 0.0 and _fang_t() > 0.9 and main._flat(main.local_player.global_position).distance_to(welt(fang_ort(_fang_t()))) < 1.6:
		fang_warte = 1.0
		req.rpc_id(1, "erwischt", 0)


## Am Abend trommelt Beni am Feuer, nachts schnarcht das Haus
func _musik(delta: float, dt: float) -> void:
	takt_t -= delta
	if takt_t > 0.0:
		return
	takt_t = 0.24
	takt_nr += 1
	if leute.Beni.get("st", "") == "feuer":
		var h: float = [0.8, 0.0, 1.1, 1.1, 0.8, 0.0, 1.4, 1.1][takt_nr % 8]
		if h > 0.0:
			ton("bongo", leute.Beni.n.position, -5.0, h)
			leute.Beni["hau"] = 1.0
	elif leute.Palma.get("st", "") == "schlaf" and dt > 0.5 or dt < 0.24:
		if takt_nr % 20 == 0 and main._flat(main.local_player.global_position).distance_to(welt(SCHLAF)) < 22.0:
			ton("sz_schnarch", SCHLAF + Vector3(0, 3, 0), -4.0, [0.7, 1.0, 1.3][(takt_nr / 20) % 3])
			main.float_text(welt(SCHLAF + Vector3(-1.5, 5.2, 0)), "Chrrr ...", Color(0.95, 0.95, 0.9), 44)


func _plaudern(delta: float) -> void:
	plauder -= delta
	if plauder > 0.0 or not s.echo.is_empty() or not s.fang.is_empty():
		return
	plauder = 4.0
	for wer in leute:
		if leute[wer].n.visible and fk.nah(leute[wer].n, 6.5):
			plauder = 18.0
			_wort(wer)
			return


func _wort(wer: String) -> void:
	var f: Dictionary = leute[wer]
	var l: Array = SAETZE[wer].get(f.get("st", ""), SAETZE[wer][""])
	f.wort += 1
	_sagt(wer, l[f.wort % l.size()])


func _bewegen(wer: String, f: Dictionary, delta: float, t: float) -> void:
	var o := wo_ist(wer, main.day_time)
	var st: String = o[2]
	if wer == "Pepe" and not s.fang.is_empty():
		var a := _fang_t()
		o = [fang_ort(a), fang_ort(a + 0.3), "rennt"]
		st = "rennt"
	f["st"] = st
	f.n.visible = st != "schlaf"
	if st == "schlaf":
		f.n.position = o[0]
		return
	var hin: Vector3 = o[0]
	var alt: Vector3 = f.n.position
	var fern := alt.distance_to(hin)
	f.n.position = hin if fern > 25.0 else alt.lerp(hin, minf(1.0, delta * 6.0)) if fern < 1.0 else alt.move_toward(hin, delta * 6.0)
	var vom_feuer: Vector3 = f.n.position - FEUER
	if fern > 1.0 and vom_feuer.length() < 3.7 and hin.distance_to(FEUER) > 3.7:  # nach dem Fangen nicht quer durchs Feuer
		f.n.position = FEUER + vom_feuer.normalized() * 3.7
	var tempo := minf(1.0, alt.distance_to(f.n.position) / maxf(0.001, delta) / 1.4)
	f.geh = lerpf(f.geh, tempo, minf(1.0, delta * 8.0))
	var zu: Vector3 = o[1] - f.n.position
	var lp: Vector3 = main.local_player.global_position - f.n.global_position
	if f.geh < 0.2 and main._flat(lp).length() < 2.6 and st in ["strand", "leine", "zuschauen", "masken"]:
		zu = lp
	f.k.rotation.y = lerp_angle(f.k.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 7.0))
	var rasch := 15.0 if st == "rennt" else 9.0
	var g: float = sin(t * rasch) * f.geh
	var al := -g * 0.7
	var ar := g * 0.7
	var bl := g * 0.75
	var br := -g * 0.75
	var hoch: float = absf(sin(t * rasch)) * 0.06 * f.geh
	var kopf := Vector3(0, 0.12 * sin(t * 0.8 + f.wort), 0)
	var roll := 0.0
	match st:
		"kessel":
			ar = 1.5 + 0.25 * sin(t * 2.2)
			f.arm_r.rotation.z = 0.3 * cos(t * 2.2)
			al = 0.4
			kopf.x = -0.2
		"trommeln", "feuer":
			var hau: float = maxf(0.0, float(f.get("hau", 0.0)) - delta * 5.0)
			f["hau"] = hau
			var ruht: bool = st == "trommeln" and s.echo.is_empty()
			al = 1.0 + (0.12 * sin(t * 3.0) if ruht else 0.5 * absf(sin(t * 6.5)))
			ar = 1.0 + (0.12 * cos(t * 3.0) if ruht else 0.5 * absf(cos(t * 6.5))) + hau * 0.3
			kopf.x = 0.12 * sin(t * 6.5)
			hoch = 0.03 * absf(sin(t * 6.5))
		"masken":
			ar = 1.25 + 0.15 * sin(t * 5.0)
			f.arm_r.rotation.z = 0.2 * sin(t * 2.3)
			al = 1.0
			kopf.x = -0.3
		"leine":
			al = 2.5 + 0.2 * sin(t * 2.0)
			ar = 2.5 - 0.2 * sin(t * 2.0)
		"strand":
			al = 1.6 + 1.5 * sin(t * 2.6)
			ar = al
			hoch = 0.12 * maxf(0.0, sin(t * 2.6))
			roll = 0.12 * sin(t * 1.3)
		"bank":
			bl = 1.35
			br = 1.35
			hoch = 0.1
			al = 1.2 + 0.25 * sin(t * 6.5)
			ar = al
			roll = 0.05 * sin(t * 3.2)
		"tanz":
			al = 2.5 + 0.5 * sin(t * 6.5)
			ar = 2.5 - 0.5 * sin(t * 6.5)
			hoch = 0.2 * absf(sin(t * 6.5))
			roll = 0.16 * sin(t * 3.25)
		"zuschauen":
			al = 1.3 + 0.35 * sin(t * 8.0)
			ar = al
			hoch = 0.06 * absf(sin(t * 5.0))
		"toben", "rennt":
			al = 2.4 + 0.4 * sin(t * 12.0)
			ar = 2.4 - 0.4 * sin(t * 12.0)
			hoch = 0.14 * absf(sin(t * rasch))
	f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, al, minf(1.0, delta * 14.0))
	f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, ar, minf(1.0, delta * 14.0))
	f.bein_l.rotation.x = lerpf(f.bein_l.rotation.x, bl, minf(1.0, delta * 14.0))
	f.bein_r.rotation.x = lerpf(f.bein_r.rotation.x, br, minf(1.0, delta * 14.0))
	f.kopf.rotation = f.kopf.rotation.lerp(kopf, minf(1.0, delta * 8.0))
	f.k.position.y = hoch
	f.k.rotation.z = roll


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if innen == null or not innen.visible:
		return []
	# Körbe, Trommeln und Haken stehen dicht beieinander: es zählt, was man am genauesten ansieht
	var l := []
	var wer_ist := []
	if s.suppe != "":
		l.append([welt(haus("s", Vector3(0, BODEN + 0.9, 0.9))), 3.4, 0.8])
		wer_ist.append(["suppe", 0])
	for i in 4:
		if s.suppe == "":
			l.append([welt(haus("s", _korb(i))), 2.4, 0.9])
			wer_ist.append(["korb", i])
		l.append([welt(haus("t", _trommel(i) + Vector3(0, 0.8, 0))), 2.6, 0.9])
		wer_ist.append(["schlag", i])
	for i in 6:
		var wem: Variant = s.masken.find_key(i)
		if wem == null or int(wem) == ich_id():
			l.append([welt(haus("m", _haken(i))), 3.0, 0.93])
			wer_ist.append(["maske" if wem == null else "haken", i])  # eigenes Ziel, sonst springt der Umriss nicht von der Maske auf den leeren Haken
	l.append([welt(haus("m", Vector3(2.3, BODEN + 1.5, -0.5))), 2.6, 0.88])
	wer_ist.append(["spiegel", 0])
	for wer in leute:
		if leute[wer].n.visible:
			l.append([leute[wer].n.global_position + Vector3(0, 1.0, 0), 3.6, 0.8])
			wer_ist.append(["leute", PLAN.keys().find(wer)])
	var k: int = main.interact.bester(l, fk)
	return wer_ist[k] if k >= 0 else []


func prompt(t: Array) -> String:
	match t[0]:
		"suppe":
			return tr("[E] %s kosten") % tr(SUPPEN.get(s.suppe, SUPPEN["00"])[0])
		"korb":
			return tr("[E] In den Topf: %s") % tr(ZUTATEN[t[1]][4])
		"schlag":
			return "[E] Trommeln"
		"maske":
			return "[E] Maske aufsetzen"
		"haken":
			return "[E] Maske zurückhängen"
		"spiegel":
			return "[E] In den Spiegel schauen"
	var wer: String = PLAN.keys()[t[1]]
	if wer == "Beni" and leute.Beni.get("st", "") == "trommeln" and s.echo.is_empty():
		return "[E] Beni, spiel mir etwas vor!"
	if wer == "Pepe" and leute.Pepe.get("st", "") == "toben":
		return "[E] Mit Pepe Fangen spielen"
	return tr("[E] Mit %s reden") % wer


func use(t: Array) -> void:
	if t[0] == "spiegel":
		var m := int(s.masken.get(ich_id(), -1))
		main.play_sfx("pling", null, -4.0)
		main.notify_local("Im Spiegel bist du heute ganz du selbst. Hinten hängen Masken." if m < 0 else MASKEN[m][1])
	elif t[0] != "leute":
		req.rpc_id(1, "maske" if t[0] == "haken" else t[0], t[1])
	else:
		var wer: String = PLAN.keys()[t[1]]
		var st: String = leute[wer].get("st", "")
		if wer == "Beni" and st == "trommeln" and s.echo.is_empty():
			req.rpc_id(1, "beni", 0)
		elif wer == "Pepe" and st == "toben":
			_sagt("Pepe", "Fang mich dreimal! Los!", 2.5)
			req.rpc_id(1, "pepe", 0)
		else:
			_wort(wer)
			plauder = 14.0


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	# Wege: niemand läuft durch Turm, Seilbahn, Schlafhaus oder Feuer, und jeder kommt überall an
	var dicht := [[Vector3(-12, 0, 12), 3.2], [Vector3(10, 0, 8), 2.4], [SCHLAF, 3.0], [FEUER, 1.3]]
	for i in 40:  # beim Tanzen tritt niemand dem anderen auf die Füße
		var dt := 0.73 + i * 0.0024
		if wo_ist("Mika", dt)[2] == "tanz" and wo_ist("Pepe", dt)[2] == "tanz" and wo_ist("Mika", dt)[0].distance_to(wo_ist("Pepe", dt)[0]) < 1.0:
			f.append("inseldorf: Mika und Pepe tanzen ineinander")
			break
	for wer in PLAN:
		var da := {}
		for i in 1440:
			var o := wo_ist(wer, i / 1440.0)
			da[o[2]] = true
			for d in dicht:
				if o[0].distance_to(d[0]) < d[1]:
					f.append("inseldorf: %s steckt um %.3f in %s" % [wer, i / 1440.0, d[0]])
					break
			if o[0].length() > 25.5:
				f.append("inseldorf: %s steht im Wasser" % wer)
				break
		for e in PLAN[wer]:
			if not da.has(e[1]):
				f.append("inseldorf: %s kommt nie bei %s an" % [wer, e[1]])
			if SAETZE[wer].get(e[1], []).is_empty() and e[1] != "schlaf":
				f.append("inseldorf: %s hat bei %s nichts zu sagen" % [wer, e[1]])
	var lp: Node3D = main.local_player
	var alt := [lp.global_position, main.day_time, main.money, main.prog.get("dorf199"), s, main.prog.get("inseln")]
	main.prog["dorf199"] = {}
	main.prog["inseln"] = true
	s = {"topf": [], "suppe": "", "masken": {}, "echo": {}, "fang": {}}
	req("korb", 0)
	if not s.topf.is_empty():
		f.append("inseldorf: Topf aus der Ferne")
	if insel == null:
		_huelle()
	lp.global_position = welt(HAEUSER.s[2])
	for a in 4:
		for b in range(a, 4):
			req("korb", b)
			req("korb", a)
			if not SUPPEN.has(s.suppe):
				f.append("inseldorf: Suppe %d%d fehlt" % [a, b])
			req("korb", 0)
			req("suppe", 0)
			if s.suppe != "" or not s.topf.is_empty():
				f.append("inseldorf: Topf bleibt voll")
	if daten().get("suppe", []).size() != 10 or main.money <= alt[2]:
		f.append("inseldorf: Suppentafel %s" % [daten()])
	lp.global_position = welt(HAEUSER.t[2])
	main.day_time = 0.5
	req("beni", 0)
	for i in 40:
		if s.echo.is_empty():
			break
		vor_ms = -99999
		var soll: int = s.echo.f[int(s.echo.n)]
		req("schlag", (soll + 1) % 4 if i == 1 else soll)
	if not s.echo.is_empty() or not "trommel" in daten().get("gift", []):
		f.append("inseldorf: Trommeln %s" % [s.echo])
	lp.global_position = welt(HAEUSER.m[2])
	for i in 6:
		req("maske", i)
		if int(s.masken.get(1, -1)) != i:
			f.append("inseldorf: Maske %d" % i)
	req("maske", 5)
	if not s.masken.is_empty() or not "masken" in daten().get("gift", []):
		f.append("inseldorf: Maske bleibt auf")
	req("maske", 2)
	lp.global_position = Vector3(0, 0, 0)
	_host()
	if not s.masken.is_empty():
		f.append("inseldorf: Maske verlässt das Dorf")
	main.day_time = 0.33
	lp.global_position = welt(FEUER)
	req("pepe", 0)
	for i in 3:
		if s.fang.is_empty():
			f.append("inseldorf: Pepe rennt nicht")
			break
		fang_ms = Time.get_ticks_msec() - 2000
		lp.global_position = welt(fang_ort(_fang_t()))
		req("erwischt", 0)
	if not s.fang.is_empty() or daten().get("gift", []).size() != 4:
		f.append("inseldorf: Fangen %s %s" % [s.fang, daten().get("gift")])
	_host()
	if not daten().has("da"):
		f.append("inseldorf: Besuch nicht gemerkt")
	lp.global_position = alt[0]
	main.day_time = alt[1]
	main.money = alt[2]
	for e in [["dorf199", alt[3]], ["inseln", alt[5]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	s = alt[4]
	return f


func posen() -> void:
	var ma = main
	var bild := func(name_: String, dt: float, von: Vector3, nach: Vector3, vorher := Callable(), warten := 3.0):
		ma.shot_posen.append([name_, func():
			ma.prog["inseln"] = true
			ma.unlocked_zone = 25
			ma.day_time = dt
			ma._pose(welt(von), welt(nach), 0.0)
			await get_tree().create_timer(1.5).timeout
			if vorher.is_valid():
				vorher.call()
			ma.day_time = dt
			ma._pose(welt(von), welt(nach), 0.0)
			await get_tree().create_timer(warten).timeout])
	bild.call("dorf_mitte", 0.33, Vector3(9, 0.3, 17), Vector3(-3, 1.5, -6))
	bild.call("dorf_suppe_aussen", 0.45, Vector3(-6.5, 0.2, 4), Vector3(-16, 2.4, 0))
	bild.call("dorf_suppe", 0.45, haus("s", Vector3(-0.3, BODEN + 0.1, -2.6)), haus("s", Vector3(0.1, BODEN + 1.3, 1.5)), func():
		daten()["suppe"] = ["00", "03", "12", "23", "33"]
		s.suppe = "03"
		_senden())
	bild.call("dorf_trommel", 0.5, haus("t", Vector3(-0.6, 0.6, -4.6)), haus("t", Vector3(0, BODEN + 1.2, 1)), func(): vor = [0, 1, 2, 3]; vor_ms = Time.get_ticks_msec() + 800)
	bild.call("dorf_masken_aussen", 0.5, Vector3(2.0, 0.2, -6.5), Vector3(8.5, 2.6, -14.7))
	bild.call("dorf_masken", 0.5, haus("m", Vector3(0.9, BODEN + 0.1, -2.3)), haus("m", Vector3(-0.3, BODEN + 1.4, 2.0)))
	bild.call("dorf_haken", 0.5, haus("m", Vector3(-0.4, BODEN + 0.1, 0.5)), haus("m", _haken(2)), func():
		s.masken[1] = 2
		_masken_zeigen())
	ma.shot_posen.append(["dorf_maske_auf", func():
		var lp: Node3D = ma.local_player
		var alt: Camera3D = lp.cam
		ma._pose(welt(haus("m", Vector3(0.6, BODEN + 0.1, 0.6))), welt(haus("m", Vector3(0.6, BODEN + 1.4, -3))), 0.0)
		if lp.first_person:
			lp.toggle_view()
		s.masken[1] = 1
		_masken_zeigen()
		var c := Camera3D.new()
		ma.add_child(c)
		c.global_position = welt(haus("m", Vector3(1.0, BODEN + 1.9, -1.4)))
		c.look_at(lp.global_position + Vector3(0, 1.5, 0))
		c.current = true
		await get_tree().create_timer(2.0).timeout
		get_tree().create_timer(3.0).timeout.connect(func():
			alt.current = true
			lp.toggle_view()
			s.masken = {}
			c.queue_free())])
	bild.call("dorf_leine", 0.32, Vector3(13.5, 0.2, 1.5), Vector3(18, 1.4, 6))
	bild.call("dorf_abend", 0.76, FEUER + Vector3(1.6, 0.3, 6.6), FEUER + Vector3(-0.4, 1.1, -1.0))
	bild.call("dorf_nacht", 0.95, Vector3(8.5, 0.2, -4.5), Vector3(16, 3.2, -2))
