extends "res://waldding.gd"
## vv-spaet: Der Frosch mit den heißen Füßen (zwischen.gd, Zone 16) sagt zum Abschied "Ich ziehe in den Sumpf". Und das stimmt:
## Von da an sitzt er in Zone 15 in einem Zuber mit kaltem Wasser. Man kann ihn besuchen, er weiß jedes Mal etwas Neues. Ohne Belohnung.
## Stand: prog.wn.zwischen.zog = 1 (bleibt auch in der nächsten Runde).

const ZONE := 15
const SATZ := ["Kalt! Kalt, kalt, kalt! Herrlich!", "Du bist das! Komm, setz dich. Aber nicht in mein Wasser.", "Im Vulkan war die Aussicht besser. Aber meine Füße!", "Ich habe den Nachbarn von dir erzählt. Sie quaken noch heute davon.",
	"Montags bade ich links. Dienstags rechts."]

var ort = null                # Transform3D
var frei := false
var node: Node3D
var frosch: Node3D
var nr := 0
var gesagt := false


func da() -> bool:
	return super() and int(main.prog.get("wn", {}).get("zwischen", {}).get("zog", 0)) == 1 and int(main.unlocked_zone) >= ZONE


## Zone 15 ist voll, deshalb wohnt er bei den großen Pilzen: der erste freie Fleck rundherum. Vorne ist zum Weg wie bei ihnen.
func xf() -> Transform3D:
	if ort == null:
		var pilz: Transform3D = n.teile.pilze.xf(ZONE)
		ort = pilz * Transform3D(Basis(), Vector3(0, 0, -9.0))
		for i in 96:
			var q: Vector3 = pilz.origin + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 24.0) * (9.0 + 3.0 * (i / 24))
			if main.zone_at(q) == ZONE and main.funktionen.zonenleute._frei(q, 1.8, ZONE):
				ort = Transform3D(pilz.basis, q)
				frei = true
				break
	return ort


func takt(an: bool) -> void:
	if node == null and not an:
		return
	node = ort_knoten(node, xf(), an, _bauen)


func _bauen(k: Node3D) -> void:
	var f: Node = main.funktionen
	f.teil(k, "einrichtung", "Ein_zuber", Vector3.ZERO, 0.0, 1.5)
	f.teil(k, "ecken", "Seerose", Vector3(1.5, 0.02, 0.6), 0.4, 0.45).material_override = main.zonen.blick_stoff
	f.teil(k, "zonen", "PilzGruppe", Vector3(-1.4, 0, 0.5), 1.0, 1.1)
	frosch = f.teil(k, "tiere", "Frosch", Vector3(0, 0.62, 0), 0.0, 2.4)
	var s: Node3D = f.teil(k, "ziele", "WahlSchild", Vector3(1.25, 0, -0.5), PI + 0.3, 0.9)
	f.schild(s, "KALTE FÜSSE\nEintritt frei", Vector3(0, 1.0, 0.1), 40, Color(0.2, 0.13, 0.08), 0.0)
	rohr(0.8, 0.8, k)


func bild(delta: float) -> void:
	if node == null or headless or main.local_player == null:
		return
	var weit: float = main._flat(ich()).distance_to(node.global_position)
	if weit > 40.0:
		return
	var u := Time.get_ticks_msec() * 0.001
	frosch.position.y = 0.62 + 0.06 * sin(u * 2.0)
	if fmod(u, 3.0) < delta:
		main.chips(node.global_position + Vector3(0, 1.0, 0), Color(0.55, 0.85, 1.0), 6)
		ton("z_tropf", node.global_position, -6.0, 1.2)
	if not gesagt and weit < 30.0:
		gesagt = true
		main.notify_local("Lumi: Schau mal, der Frosch mit den heißen Füßen! Er ist wirklich in den Sumpf gezogen.")


func target() -> Array:
	return ["frosch"] if node and n.d.schaut(node.global_position + Vector3(0, 0.9, 0), 3.6, 0.75) else []


func prompt(_t: Array) -> String:
	return "[E] Den Frosch besuchen"


func use(_t: Array) -> void:
	ton("quak", node.global_position, 2.0, randf_range(0.9, 1.1))
	main.funktionen.waldzufall.sagt({"n": frosch}, 1.0, SATZ[nr % SATZ.size()], 4.0)
	nr += 1
	frosch.create_tween().tween_property(frosch, "rotation:y", frosch.rotation.y + TAU, 0.6)


func selbsttest() -> Array:
	var z: Dictionary = n.daten().get("zwischen", {})
	var alt := [z.get("zog", 0), main.unlocked_zone, n.daten().get("zwischen")]
	n.daten()["zwischen"] = z
	z["zog"] = 0
	main.unlocked_zone = maxi(int(main.unlocked_zone), 16)
	var f := []
	if da():
		f.append("froschbad: sitzt schon da")
	z["zog"] = 1
	xf()
	if not da() or not frei:
		f.append("froschbad: kein Platz oder zieht nicht um")
	z["zog"] = alt[0]
	main.unlocked_zone = alt[1]
	if alt[2] == null:
		n.daten().erase("zwischen")
	return f


func bilder() -> Array:
	return [["frosch", func():
		n.daten()["zwischen"] = {"zog": 1}
		var x := xf()
		main._pose(x * Vector3(0, 0, -4.6), x.origin, -0.05)]]
