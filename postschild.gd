extends "res://spassort.gd"
## Runde 215 (Idee 42): das Schild im Camp. Darauf steht, was bei der letzten Stillen Post im Kullertal herausgekommen ist (stillepost.gd).

const PLATZ := AABB(Vector3(-1.5, 0, -0.35), Vector3(3.0, 2.6, 0.8))
const RINGE := [44.0, 50.0, 56.0, 62.0, 40.0]
const SP := preload("res://stillepost.gd")

var l: Label3D
var klein: Label3D
var zuletzt: Variant = null


func offen() -> bool:
	return alle or weiss() != null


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
	l = fk.schild(node, "", Vector3(0, 1.62, -0.08), 40, Color(0.24, 0.13, 0.05))
	klein = fk.schild(node, "", Vector3(0, 1.1, -0.08), 21, Color(0.4, 0.24, 0.12))
	for x in [l, klein]:
		x.width = 520.0
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.visibility_range_end = 45.0
	fk.kollision(node, [[Vector3(2.7, 2.3, 0.2), Vector3(0, 1.15, 0)]])
	fk.verstecken(self)


func _process(_delta: float) -> void:
	if not ort_da():
		return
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
