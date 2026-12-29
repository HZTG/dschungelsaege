extends "res://spassort.gd"
## Runde 215 (Idee 42): das Schild im Camp. Darauf steht, was bei der letzten Stillen Post im Kullertal herausgekommen ist (stillepost.gd).

const PLATZ := AABB(Vector3(-1.5, 0, -3.4), Vector3(3.0, 2.6, 3.85))   # vorne frei zum Lesen
const RINGE := [44.0, 50.0, 56.0, 62.0, 40.0]
const SP := preload("res://stillepost.gd")

var l: Label3D
var klein: Label3D
var zuletzt: Variant = null
var andenken: Array = []       # vom Ufo (ufo.gd)


func offen() -> bool:
	return alle or weiss() != null or int(main.prog.get("ufo", {}).get("n", 0)) > 0


func weiss() -> Variant:
	var s: Variant = main.prog.get("kuller", {}).get("satz")
	return s if s is Array and s.size() == 3 and SP.gueltig(s[0]) and SP.gueltig(s[1]) else null


func bauen() -> void:
	node = Node3D.new()
	node.name = "PostSchild"
	main.add_child(node)
	var mi: MeshInstance3D = fk.teil(node, "kuller216", "PoSchild", Vector3.ZERO)
	mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = 90.0
	l = fk.schild(node, "", Vector3(0, 1.62, -0.08), 40, Color(1, 0.95, 0.82))
	klein = fk.schild(node, "", Vector3(0, 1.1, -0.08), 21, Color(1, 0.84, 0.5))
	for x in [l, klein]:
		x.width = 520.0
		x.outline_size = 10   # hell mit Rand: lesbar in Sonne und Schatten
		x.outline_modulate = Color(0.2, 0.1, 0.04)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.visibility_range_end = 45.0
	fk.kiste(node, Vector3(1.9, 0.08, 0.3), Vector3(0, 0.52, -0.2), Color(0.62, 0.43, 0.26))
	for i in 3:
		var a: MeshInstance3D = fk.teil(node, "kuller216", "UfAnd%d" % i, Vector3(-0.6 + i * 0.6, 0.56, -0.2))
		a.material_override = main.zonen.blick_stoff
		a.scale = Vector3.ONE * 0.62
		andenken.append(a)
	fk.kollision(node, [[Vector3(2.7, 2.3, 0.2), Vector3(0, 1.15, 0)]])
	fk.verstecken(self)


func _process(_delta: float) -> void:
	if not ort_da():
		return
	for i in 3:
		andenken[i].visible = int(main.prog.get("ufo", {}).get("n", 0)) > i
	var s: Variant = weiss()
	if s != zuletzt or l.text == "":
		zuletzt = s
		l.text = SP.text(s[1]) if s != null else tr("Hier könnte euer Satz stehen!")
		klein.text = tr("Am Anfang hieß es noch: %s") % SP.text(s[0]) if s != null else tr("Stille Post im Kullertal")


func posen() -> void:
	main.shot_posen.append(["postschild", func():
		main.day_time = 0.45
		main.prog.get_or_add("kuller", {})["satz"] = [[0, 0, 0, 0], [2, 1, 3, 2], "Test"]
		for i in 600:
			if node.visible:
				break
			await get_tree().process_frame
		main._pose(node.to_global(Vector3(0.6, 0, -3.8)), node.to_global(Vector3(0, 0, 0)), 0.0)
		await get_tree().create_timer(2.0).timeout])
