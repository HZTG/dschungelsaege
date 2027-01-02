extends Node
## Update 225 "Was lohnt sich gerade?": ruhig statt mit Meldungen. Zwei Dinge in der Welt sagen es:
## - Opa am Lagerfeuer sagt genau einen Satz, wenn man zu ihm kommt (gerede.gd zeigt die Sprechblase),
## - über dem Lesepult mit dem Tipps-Buch dreht sich ein Holzpfeil dorthin, wo es als Nächstes hingeht. Darauf steht der Ort.
## Beide lesen nur die Ziel-Karte (zielkarte.gd) und die Empfehlung (raten.top). Jeder Spieler hat sein eigenes Ziel.

const NAH := 7.5
const WIEDER_S := 300.0      # denselben Rat gibt er erst nach fünf Minuten wieder
const BRETT := Vector3(1.5, 0.44, 0.06)
const MAST := Vector3(-0.48, 0, 0.42)
const HOCH := 3.95           # über dem Pilzdach vom Lesepult und den Wimpeln
## Ziel (Anfang der Kennung aus zielkarte.gd) -> Opas Satz
const SATZ := {
	"voll": "Dein Rucksack platzt gleich. Verkauf das Zeug, bevor ich es verheize!",
	"zone": "Die Hecke wartet. Hau drauf, sie hat es verdient!",
	"waechter": "Da schnarcht ein Wächter vor der Hecke. Weck ihn. Mit der Axt!",
	"saege": "Bau endlich deine Kettensäge fertig. Ich will den Krach hören!",
	"opaaxt": "Bring mir mal meine alte Axt. Ich mach sie dir besser!",
	"wahl": "Am Totempfahl sollt ihr was entscheiden. Ich misch mich nicht ein. Nimm das Linke!",
	"kunde": "Da wartet ein Kunde auf sein Möbel. Der guckt schon ganz traurig.",
}
const LOHNT := ["Dein Geld reicht für: %s. Worauf wartest du?", "Wenn du mich fragst: %s. Das lohnt sich!", "Ich würde ja das hier nehmen: %s. Mich fragt nur keiner."]
const SONST := ["Fäll noch ein paar Bäume, dann reden wir weiter.", "Erst Holz, dann Geld, dann Pause. In der Reihenfolge!", "Hack ruhig weiter. Ich gucke zu und nicke."]

var main: Node
var headless := DisplayServer.get_name() == "headless"
var takt := 0.0
var war := ""
var war_ms := -999999
var war_nah := false
var nr := 0
var pfeil: Node3D
var schrift: Array = []


func _process(delta: float) -> void:
	takt -= delta
	if not headless and pfeil and pfeil.is_visible_in_tree() and main.local_player:
		_drehen(delta)
	if takt > 0.0 or headless or not main.in_game or main.local_player == null or main.hud2 == null or main.hud2.quests == null:
		return
	takt = 0.5
	_schild()
	var opa: Node3D = main.geschichten.opa if main.geschichten else null
	var nah: bool = opa != null and opa.is_visible_in_tree() and main.local_player.global_position.distance_to(opa.global_position) < NAH
	if nah and not war_nah and main.tutor.fertig() and not main.film.an and main.overlay_kind == "" and main.funktionen.gerede.rest <= 0.0:
		var s := rat()
		if s != war or Time.get_ticks_msec() - war_ms > WIEDER_S * 1000.0:
			war = s
			war_ms = Time.get_ticks_msec()
			main.funktionen.gerede.sagt(opa, s, 4.0 + s.length() * 0.05, 2.35)
	war_nah = nah


## Ein Satz, fertig übersetzt
func rat() -> String:
	var id := str(main.hud2.quests.ziel.get("id", ""))
	for k in SATZ:
		if id.begins_with(k):
			return tr(SATZ[k])
	nr += 1
	if main.raten.top.get("geht", false):
		return tr(LOHNT[nr % LOHNT.size()]) % tr(str(main.raten.top.name))
	return tr(SONST[nr % SONST.size()])


func _schild() -> void:
	var z: Dictionary = main.hud2.quests.ziel
	if pfeil == null:
		_bauen()
	var o: Vector3 = z.get("pos", Vector3.INF)
	pfeil.get_parent().visible = int(main.cfg.tut) >= main.tutor.basis and o != Vector3.INF and str(z.get("ort", "")) != ""
	if pfeil.get_parent().visible:
		for l: Label3D in schrift:
			var t := tr(str(z.ort))
			if l.text != t:
				l.text = t
				l.pixel_size = minf(0.0052, (BRETT.x - 0.14) / maxf(1.0, main.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x))


func _drehen(delta: float) -> void:
	var o: Vector3 = main.hud2.quests.ziel.get("pos", Vector3.INF)
	if o == Vector3.INF:
		return
	var d: Vector3 = main._flat(o - pfeil.global_position)
	if d.length() > 0.5:  # die Spitze liegt auf +X
		pfeil.global_rotation.y = lerp_angle(pfeil.global_rotation.y, atan2(-d.z, d.x), minf(1.0, delta * 3.0))


func _bauen() -> void:
	var n := Node3D.new()
	n.name = "RatPfeil"
	n.position = MAST
	main.tutor.pult.add_child(n)
	var holz: Material = main.campwege._mat(Color(0.5, 0.33, 0.18))
	var hell: Material = main.campwege._mat(Color(0.83, 0.66, 0.4))
	main.campwege._teil(n, Vector3(0.1, HOCH + 0.3, 0.1), Vector3(0, HOCH * 0.5 + 0.15, 0), holz)
	pfeil = Node3D.new()
	pfeil.position.y = HOCH
	n.add_child(pfeil)
	main.campwege._teil(pfeil, BRETT, Vector3(0, 0, 0.075), hell)
	var spitze := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(0.7, 0.36, BRETT.z)
	spitze.mesh = p
	spitze.material_override = hell
	spitze.rotation.z = -PI / 2
	spitze.position = Vector3(BRETT.x * 0.5 + 0.18, 0, 0.075)
	pfeil.add_child(spitze)
	for s in [1.0, -1.0]:
		var l := Label3D.new()
		l.font = main.font_bold
		l.font_size = 64
		l.outline_size = 0
		l.modulate = Color(0.2, 0.1, 0.03)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.set_meta("schrift_frei", true)
		l.position = Vector3(0, 0, 0.075 + (BRETT.z * 0.5 + 0.006) * s)
		l.rotation.y = 0.0 if s > 0.0 else PI
		l.visibility_range_end = 45.0
		pfeil.add_child(l)
		schrift.append(l)


func selbsttest() -> Array:
	var f := []
	var q: Dictionary = main.hud2.quests.ziel
	var top: Dictionary = main.raten.top
	main.hud2.quests.ziel = {"id": "voll_lager"}
	if rat() != tr(SATZ.voll):
		f.append("Opas Rat: voller Rucksack")
	main.hud2.quests.ziel = {"id": "faellen"}
	main.raten.top = {"geht": true, "name": "Rucksack"}
	if not tr("Rucksack") in rat():
		f.append("Opas Rat: nennt nicht, was sich lohnt")
	main.raten.top = {}
	if rat() == "" or "%" in rat():
		f.append("Opas Rat: leer")
	main.hud2.quests.ziel = q
	main.raten.top = top
	return f
