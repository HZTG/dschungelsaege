extends "res://zielmodul.gd"
## w_2: Kein "877 m südwestlich" mehr. Ein bunter Vogel fliegt vor dir her und wartet, wenn du trödelst,
## und am Ziel steht eine farbige Rauchsäule, die über die Bäume ragt. Nur auf diesem Rechner, immer nur ein Ziel.

const Rauch := preload("res://rauch.gd")
const VOR := 9.0           # so weit fliegt er voraus
const HOCH := 4.2
const DA := 7.0            # so nah am Ziel ist er fertig
const DAUER := 240.0

var ziel := Vector3.INF
var t := 0.0
var naechstes := Vector3.INF
var modul := ""             # Ort aus zu_ort(), der hier vielleicht noch gebaut wird
var vogel: Node3D
var fluegel: Array = []
var saeule: CPUParticles3D


## Zeigt den Weg zu diesem Ort. Derselbe Ort noch einmal ändert nichts
func zeig(ort: Vector3) -> void:
	if ort.is_equal_approx(ziel) and t < DAUER * 0.5:
		return
	ziel = ort
	t = 0.0
	if headless or main.local_player == null:
		return
	if vogel == null:
		_vogel_bauen()
		saeule = Rauch.neu(Color(1.0, 0.55, 0.25, 0.8), 34 if not main.mobile else 18, 8.0, 5.0, 4.6, 0.7)
		main.add_child(saeule)
	vogel.visible = true
	vogel.global_position = main.local_player.global_position + Vector3(0, HOCH, 0)
	saeule.global_position = ort + Vector3(0, 0.5, 0)
	saeule.emitting = true


## Wie zeig(), aber erst, wenn er sein jetziges Ziel erreicht hat
func danach(ort: Vector3) -> void:
	naechstes = ort
	modul = ""


## Host: Gerade kam die Meldung zu diesem Ort (Name in funktionen.gd), der Vogel fliegt bei allen hin
@rpc("authority", "call_local", "reliable")
func zu_ort(nm: String) -> void:
	modul = nm
	naechstes = Vector3.INF


func _warteschlange() -> void:
	if modul != "":
		var m: Node = fk.get(modul)
		var nest: Vector3 = m.nest_ort() if modul == "tierhof" else Vector3.INF
		if nest != Vector3.INF:
			danach(nest)
		elif m.node and m.node.visible:
			danach(m.node.global_position)
	if naechstes != Vector3.INF:
		zeig(naechstes)
		naechstes = Vector3.INF


func aus() -> void:
	ziel = Vector3.INF
	if vogel:
		vogel.visible = false
		saeule.emitting = false


func _vogel_bauen() -> void:
	vogel = Node3D.new()
	vogel.name = "WegVogel"
	vogel.scale = Vector3.ONE * 2.4
	main.add_child(vogel)
	for k in 3:  # Runde 210: eigenes buntes Modell mit Laterne (art/wegvogel.py), die leuchtet auch nachts
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh("res://models/wegvogel.glb", "Vogel" if k == 0 else "Fluegel")
		mi.material_override = main.zonen.blick_stoff
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vogel.add_child(mi)
		if k > 0:
			mi.position = Vector3(0.08 if k == 1 else -0.08, 0.07, 0.0)
			fluegel.append(mi)
	fluegel[1].scale.x = -1.0


func _process(delta: float) -> void:
	if ziel == Vector3.INF and main.in_game:
		_warteschlange()
	if ziel == Vector3.INF or headless:
		return
	t += delta
	var lp: Node3D = main.local_player
	if lp == null or not main.in_game or t > DAUER:
		aus()
		return
	var hin: Vector3 = main._flat(ziel - lp.global_position)
	if hin.length() < DA:
		aus()
		return
	var weit := minf(VOR + sin(t * 0.7) * 2.0, hin.length())
	var soll := lp.global_position + hin.normalized() * weit
	soll += Vector3(cos(t * 1.9), 0, sin(t * 1.9)) * 1.6  # er kreist ein wenig, während er wartet
	soll.y = maxf(lp.global_position.y, ziel.y if hin.length() < 30.0 else -99.0) + HOCH + sin(t * 2.3) * 0.5
	var vor := vogel.global_position
	vogel.global_position = vor.lerp(soll, minf(1.0, delta * 2.2))
	if vogel.global_position.distance_squared_to(vor) > 0.0001:
		vogel.look_at(vogel.global_position * 2.0 - vor, Vector3.UP)
	var schlag := 0.15 + sin(t * 11.0) * 0.75
	fluegel[0].rotation.z = schlag
	fluegel[1].rotation.z = -schlag


func selbsttest() -> Array:
	var alt := [ziel, t]
	zeig(Vector3(50, 0, 50))
	var f := []
	if ziel != Vector3(50, 0, 50):
		f.append("wegvogel: kennt das Ziel nicht")
	aus()
	if ziel != Vector3.INF:
		f.append("wegvogel: hört nicht auf")
	var hof: Node = fk.kuerbisball
	zu_ort("kuerbisball")
	var sicht: bool = hof.node.visible
	hof.node.visible = true
	_warteschlange()
	hof.node.visible = sicht
	if modul != "" or main._flat(ziel).distance_to(main._flat(hof.node.global_position)) > 0.1:
		f.append("wegvogel: fliegt nicht zum neuen Ort")
	for nm in ["Vogel", "Fluegel"]:
		if main.glb_mesh("res://models/wegvogel.glb", nm) == null:
			f.append("wegvogel: Modell %s fehlt" % nm)
	aus()
	ziel = alt[0]
	t = alt[1]
	return f
