extends Node3D
## Update 217: ein Waschbär auf zwei Beinen, der alle Kleider der Holzfäller tragen kann (figurbau.gd, dazu Kopf, Ohren, Schwanz und Taschen
## aus models/wasch217.glb). Ronny und seine ganze Familie. look = dieselben Schlüssel wie prog.look, dazu "ta" (Tasche 0..4) und "hut".
## Geredet wird nur mit Schildern (waschschild.gd): sagen().

const BAU := preload("res://figurbau.gd")
const L := preload("res://lookliste.gd")
const SCHILD := preload("res://waschschild.gd")
const GL := "res://models/wasch217.glb"
const FELL := Color(0.68, 0.63, 0.61)
const PFOTE := Color(0.3, 0.25, 0.25)
const GR := 0.8               # Update 219 (Adrian: "Ronny muss süßer sein"): klein und rund, mit großem Kopf
const KOPF_GR := 1.22
const RUND := {"kb": 88, "ks": 22, "kl": 0, "kg": 50}   # Bauch, schmale Schultern, kurze Beine
const TASCHEN := ["Keine Tasche", "Umhängetasche", "Rucksack", "Beutesack", "Rosa Handtasche"]
const RONNY := {"ob": 5, "ja": 1, "ja_a": 1, "ho": 1, "sc": 9, "sc_a": 17, "tr": 2, "hut": -1, "ta": 0}   # so sah er schon immer aus
const HUT_ORT := Vector3(0, (0.2 + 0.21) * 1.28 - 0.21, 0)

var main: Node
var look := {}
var k: Node3D                 # alles, was hüpft und sich neigt
var teile := {}               # Gelenk -> Netz
var schwanz: MeshInstance3D
var schild: Label3D
var pappe: Node3D             # flaches Bild von ihm (steht auf der Bühne, wenn er weg ist)
var ph := 0.0
var rede := 0.0
var wand := {}                # lagerplan.schritt merkt sich hier den Weg
var tempo := 0.0


static func neu(m: Node, eltern: Node3D, aussehen: Dictionary, pos := Vector3.ZERO, ry := 0.0, gr := 1.0) -> Node3D:
	var n: Node3D = load("res://waschfigur.gd").new()
	n.main = m
	n.position = pos
	n.rotation.y = ry
	eltern.add_child(n)
	n.k = Node3D.new()
	n.k.scale = Vector3.ONE * gr * GR
	n.add_child(n.k)
	n.anziehen(aussehen)
	n.schild = SCHILD.neu(m, n, Vector3(-0.45, 1.62, -0.05) * gr * GR)
	return n


## Beschreibung für figurbau.gd
static func beschreibung(l: Dictionary) -> Dictionary:
	var a := l.merged(RUND, true)
	a["wb"] = true
	a["haut_f"] = FELL
	a["hand"] = 0
	a["hand_f"] = PFOTE
	var hut := int(l.get("hut", -1))
	var ex := [{"teil": "Head", "key": "wb", "datei": GL, "netz": "WbKopf"}, {"teil": "Head", "key": "wba", "datei": GL, "netz": "AugeWb"},
		{"teil": "Head", "key": "wbo%d" % int(hut >= 0), "datei": GL, "netz": "WbOhr2" if hut >= 0 else "WbOhr1"}]
	if hut >= 0:
		ex.append({"teil": "Head", "key": "hut%d" % hut, "datei": "res://models/look.glb", "netz": "Hut%d" % hut, "ort": Transform3D(Basis.from_scale(Vector3.ONE * 1.28), HUT_ORT)})
	var ta := int(l.get("ta", 0))
	if ta > 0:
		ex.append({"teil": "Torso", "key": "wbt%d" % ta, "datei": GL, "netz": "WbTa%d" % ta, "wie": "flach" if L.wert(l, "ja") > 0 else ""})
	a["extra"] = ex
	return a


func anziehen(l: Dictionary) -> void:
	if not teile.is_empty() and look == l:
		return
	look = l.duplicate()
	var a := beschreibung(l)
	if teile.is_empty():
		var f := BAU.bauen(main, k, a)
		teile = {"Torso": f.rumpf, "Head": f.kopf, "ArmL": f.arm_l, "ArmR": f.arm_r, "LegL": f.bein_l, "LegR": f.bein_r}
		f.kopf.scale = Vector3.ONE * KOPF_GR
		schwanz = MeshInstance3D.new()
		schwanz.mesh = main.glb_mesh(GL, "WbSchwanz")
		schwanz.position = main.glb_pos(GL, "WbSchwanz")
		schwanz.visibility_range_end = 70.0
		f.k.add_child(schwanz)
	else:
		var me := BAU.netze(main, a)
		for t in teile:
			teile[t].mesh = me[t]


func sagen(text: String, sek := 4.0) -> void:
	schild.text = text
	schild.visible = true
	rede = sek


func still() -> void:
	rede = 0.0
	schild.visible = false


## Einen Schritt zum Ziel (um Wände herum, wenn wand = true). true = da
func geh(ziel: Vector3, v: float, delta: float, um_wand := false) -> bool:
	var hier := global_position
	var weg := Vector3(ziel.x - hier.x, 0, ziel.z - hier.z)
	if weg.length() < 0.12:
		tempo = 0.0
		return true
	var np: Vector3 = main.lplan.geh(wand, hier, ziel, v * delta, delta, true) if um_wand else hier + weg.limit_length(v * delta)
	np.y = 0.0
	tempo = v
	if np.distance_to(hier) > 0.001:
		global_rotation.y = lerp_angle(global_rotation.y, atan2(-(np.x - hier.x), -(np.z - hier.z)), minf(1.0, delta * 9.0))
	global_position = np
	return false


func schau(ziel: Vector3, delta: float) -> void:
	global_rotation.y = lerp_angle(global_rotation.y, main._yaw_to(global_position, ziel), minf(1.0, delta * 6.0))


## Jedes Bild, solange man ihn sieht. was: "" steht, schleicht, bass, tanzt, isst, lacht, sitzt, traegt, nagt, waescht, winkt, lenkt, malt
func bewegen(delta: float, was := "") -> void:
	var t := Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 97)
	if rede > 0.0:
		rede -= delta
		if rede <= 0.0:
			schild.visible = false
	var lauf := tempo > 0.2
	ph += delta * (4.0 + tempo * 2.1) if lauf else 0.0
	var s := sin(ph)
	var weit := 0.0 if not lauf else clampf(0.3 + tempo * 0.09, 0.0, 0.95)
	var al := Vector2(s * weit, 0.25)           # Schulter, Ellbogen
	var ar := Vector2(-s * weit, 0.25)
	var bl := Vector2(-s * weit, -maxf(0.0, cos(ph)) * weit * 1.2)
	var br := Vector2(s * weit, -maxf(0.0, -cos(ph)) * weit * 1.2)
	var kopf := Vector3(0.03 * sin(t * 1.7), 0.35 * sin(t * 0.7) if not lauf else 0.0, 0.0)
	var hoch := absf(s) * 0.05 * weit
	var neig := -0.1 * weit
	var kipp := s * 0.17 * weit      # er watschelt
	if not lauf:      # legt den Kopf schief wie ein Hund, der etwas gehört hat
		kopf.z = 0.26 * smoothstep(0.55, 0.8, sin(t * 0.43)) - 0.26 * smoothstep(0.55, 0.8, -sin(t * 0.43))
	if was == "" and not lauf and fmod(t, 11.0) < 2.6:      # reibt sich die Pfoten
		al = Vector2(0.95 + 0.12 * sin(t * 13.0), 1.25)
		ar = Vector2(0.95 - 0.12 * sin(t * 13.0), 1.25)
	match was:
		"schleicht":
			al = Vector2(1.1 + s * 0.3, 1.1)
			ar = Vector2(1.1 - s * 0.3, 1.1)
			neig = -0.38
			hoch = -0.1
			bl += Vector2(0.5, -0.7)
			br += Vector2(0.5, -0.7)
			kopf = Vector3(0.3, 0.7 * signf(sin(t * 1.4)), 0)
		"bass":
			al = Vector2(2.15, 0.7)
			ar = Vector2(0.85 + 0.12 * sin(t * 7.0), 1.2)
			kopf = Vector3(0.12 * absf(sin(t * 3.5)), 0.15, 0.08)
			hoch = 0.02 * absf(sin(t * 3.5))
		"tanzt":
			al = Vector2(1.4 + sin(t * 8.0) * 1.0, 0.8)
			ar = Vector2(1.4 - sin(t * 8.0) * 1.0, 0.8)
			hoch = 0.12 * absf(sin(t * 8.0))
			kipp = 0.16 * sin(t * 4.0)
		"isst":
			ar = Vector2(1.7 + 0.15 * sin(t * 12.0), 1.3)
			kopf.x = -0.12 + 0.08 * sin(t * 12.0)
		"lacht":
			al = Vector2(0.7, 1.7)
			ar = Vector2(0.7, 1.7)
			neig = 0.12 + 0.05 * sin(t * 18.0)
			hoch = 0.03 * absf(sin(t * 18.0))
			kopf = Vector3(0.3, 0, 0)
		"sitzt", "lenkt":
			bl = Vector2(1.5, -1.4)
			br = Vector2(1.5, -1.4)
			hoch = -0.32 if was == "sitzt" else 0.0
			if was == "lenkt":
				al = Vector2(1.25 + 0.25 * sin(t * 5.0), 0.3)
				ar = Vector2(1.25 - 0.25 * sin(t * 5.0), 0.3)
		"traegt":
			al = Vector2(2.9, 0.1)
			ar = Vector2(2.9, 0.1)
		"nagt", "waescht", "malt":
			var z := 14.0 if was == "nagt" else 9.0
			al = Vector2(1.15 + 0.22 * sin(t * z), 0.5)
			ar = Vector2(1.15 - 0.22 * sin(t * z), 0.5)
			neig = -0.25
			kopf = Vector3(-0.15 + 0.1 * sin(t * z), 0, 0)
		"winkt":
			ar = Vector2(2.7, 0.3 + 0.5 * sin(t * 9.0))
	if rede > 0.0:      # die linke Pfote hält das Schild
		al = Vector2(2.95, 0.06)
		if was in ["", "schleicht"] and not lauf:
			ar = Vector2(1.3 + 0.1 * sin(t * 5.0), 0.8)      # zeigt mit der anderen darauf
	var w := minf(1.0, delta * 13.0)
	_glied("ArmL", al, -0.27, w)
	_glied("ArmR", ar, -0.27, w)
	_glied("LegL", bl, -0.3, w)
	_glied("LegR", br, -0.3, w)
	teile.Head.rotation = teile.Head.rotation.lerp(kopf, w * 0.6)
	k.position.y = lerpf(k.position.y, hoch * k.scale.y, w)
	k.rotation.x = lerpf(k.rotation.x, neig, w)
	k.rotation.z = lerpf(k.rotation.z, kipp, w)
	schwanz.rotation = Vector3(0.12 * sin(t * 2.3) + 0.1 * weit * sin(ph * 2.0), 0.42 * sin(t * (7.0 if rede > 0.0 or was in ["lacht", "winkt", "tanzt"] else 2.4)), 0)
	tempo = 0.0


func _glied(n: String, soll: Vector2, gelenk: float, w: float) -> void:
	var m: MeshInstance3D = teile[n]
	m.rotation.x = lerpf(m.rotation.x, soll.x, w)
	var alt: float = m.get_meta("b", 0.0)
	var b := lerpf(alt, soll.y, w)
	if absf(b - alt) > 0.002:
		m.set_meta("b", b)
		m.set_instance_shader_parameter("haltung", Vector4(b, gelenk, 0, 0))


## Ein Bild aus Pappe von ihm, gleiche Netze, ganz flach
static func papp(m: Node, eltern: Node3D, l: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.scale = Vector3(GR, GR, 0.045)
	eltern.add_child(n)
	BAU.bauen(m, n, beschreibung(l)).kopf.scale = Vector3.ONE * KOPF_GR
	return n


## Auf der Bühne (dorf.gd): links am Hals vom Bass, rechts zupft bandspiel.gd. Gibt den Zupf-Arm zurück
func am_bass() -> MeshInstance3D:
	var a: MeshInstance3D = teile.ArmR
	var d := Node3D.new()
	d.position = a.position
	d.rotation = Vector3(0.75, 0.35, 0)
	a.get_parent().add_child(d)
	a.reparent(d, false)
	a.position = Vector3.ZERO
	a.set_instance_shader_parameter("haltung", Vector4(1.0, -0.27, 0, 0))
	teile.ArmL.rotation = Vector3(2.2, 0, -0.25)
	teile.ArmL.set_instance_shader_parameter("haltung", Vector4(0.5, -0.27, 0, 0))
	return a
