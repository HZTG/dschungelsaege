extends Node3D
## Update 170 Tier aus Einzelteilen (art/tierhof.py): Körper, Kopf, Beine, Flügel, Schwanz bewegen sich hier.
## Reittiere (player.gd), Kapi-Stall, Tierweide und das Schlüpfen nutzen dieselbe Figur. Vorne = -Z.

const GLB := "res://models/tierhof.glb"
## Beine: [Teil, Ort, gespiegelt]; Reihenfolge vorn links, vorn rechts, hinten links, hinten rechts (Zweibeiner: links, rechts)
const TIERE := {
	"kapi": {"k": "KapiK", "kopf": ["KapiKKopf", Vector3(0, 0.98, -0.66)], "bein": "KapiKBein", "beine": [Vector3(-0.29, 0.48, -0.42), Vector3(0.29, 0.48, -0.42), Vector3(-0.29, 0.48, 0.58), Vector3(0.29, 0.48, 0.58)]},
	"strauss": {"k": "StraussK", "kopf": ["StraussKopf", Vector3(0, 1.36, -0.46)], "bein": "StraussBein", "beine": [Vector3(-0.2, 1.02, 0.05), Vector3(0.2, 1.02, 0.05)], "fluegel": ["StraussFluegel", Vector3(0.38, 1.3, -0.1)]},
	"troedel": {"k": "TroedelK", "kopf": ["TroedelKopf", Vector3(0, 0.44, -0.8)], "bein": "TroedelBein", "beine": [Vector3(-0.55, 0.36, -0.55), Vector3(0.55, 0.36, -0.55), Vector3(-0.55, 0.36, 0.55), Vector3(0.55, 0.36, 0.55)]},
	"pingu": {"k": "PinguK", "kopf": ["PinguKopf", Vector3(0, 0.62, 0)], "bein": "PinguBein", "beine": [Vector3(-0.11, 0.05, -0.05), Vector3(0.11, 0.05, -0.05)], "fluegel": ["PinguFluegel", Vector3(0.27, 0.52, 0)]},
	"schnabi": {"k": "SchnabiK", "kopf": ["SchnabiKopf", Vector3(0, 0.36, -0.34)], "bein": "SchnabiBein", "beine": [Vector3(-0.17, 0.18, -0.22), Vector3(0.17, 0.18, -0.22), Vector3(-0.17, 0.18, 0.24), Vector3(0.17, 0.18, 0.24)], "schwanz": ["SchnabiSchwanz", Vector3(0, 0.28, 0.38)]},
	"kueken": {"k": "KuekenK", "kopf": ["KuekenKopf", Vector3(0, 1.02, -0.12)], "bein": "KuekenBein", "beine": [Vector3(-0.2, 0.32, -0.02), Vector3(0.2, 0.32, -0.02)], "fluegel": ["KuekenFluegel", Vector3(0.47, 0.86, 0)]},
}

var art := ""
var koerper: Node3D          # trägt alles, was wackelt
var kopf: Node3D
var kopf_ort := Vector3.ZERO
var beine: Array = []
var fluegel: Array = []
var schwanz: Node3D
var schritt := 0.0
var zug := 0.0               # Schildkröte: 1 = Kopf und Beine im Panzer


static func neu(main: Node, was: String, eltern: Node3D) -> Node3D:
	var n: Node3D = load("res://tierfigur.gd").new()
	n.art = was
	var t: Dictionary = TIERE[was]
	n.koerper = Node3D.new()
	n.add_child(n.koerper)
	n._teil(main, t.k, Vector3.ZERO)
	n.kopf_ort = t.kopf[1]
	n.kopf = n._teil(main, t.kopf[0], n.kopf_ort)
	for p in t.beine:
		var b: Node3D = n._teil(main, t.bein, p)
		if p.x < 0.0:
			b.scale.x = -1.0
		n.beine.append(b)
	if t.has("fluegel"):
		for s in [-1.0, 1.0]:
			n.fluegel.append(n._teil(main, t.fluegel[0] + ("L" if s < 0.0 else "R"), t.fluegel[1] * Vector3(s, 1, 1)))
	if t.has("schwanz"):
		n.schwanz = n._teil(main, t.schwanz[0], t.schwanz[1])
	eltern.add_child(n)
	return n


func _teil(main: Node, mesh: String, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.position = p
	koerper.add_child(mi)
	return mi


## Jedes Bild, nur wenn die Figur zu sehen ist. tempo in m/s, was: "" / "futter" / "schlaf" / "freude" / "panzer"
func bewegen(delta: float, tempo: float, was := "") -> void:
	var t := Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 97)
	schritt += delta * clampf(tempo * (2.2 if beine.size() == 4 else 2.6), 0.0, 22.0)
	var weit := clampf(tempo * 0.22, 0.0, 0.75) if art != "troedel" else clampf(tempo * 0.4, 0.0, 0.5)
	zug = move_toward(zug, 1.0 if was == "panzer" else 0.0, delta * 6.0)
	for i in beine.size():
		var gegen := PI if i in [1, 2] else 0.0
		beine[i].rotation.x = sin(schritt + gegen) * weit
		if zug > 0.0 or art == "troedel":
			beine[i].scale = Vector3(signf(beine[i].scale.x), 1, 1) * (1.0 - 0.85 * zug)
	var huepf := absf(sin(schritt)) * clampf(tempo * 0.012, 0.0, 0.1)
	koerper.position.y = huepf - 0.24 * zug if was != "freude" else absf(sin(t * 9.0)) * 0.35
	koerper.rotation = Vector3(0, 0, sin(schritt) * (0.1 if art in ["pingu", "kueken", "schnabi"] and tempo > 0.05 else 0.02))
	if zug > 0.5:
		koerper.rotation.y = fposmod(t * 14.0, TAU)
	var ruhe := Vector3(sin(t * 1.1) * 0.06, sin(t * 0.7) * 0.35, sin(t * 0.43) * 0.08)
	match was:
		"futter":
			ruhe = Vector3(-0.75 + sin(t * 9.0) * 0.12, 0, 0)
		"schlaf":
			ruhe = Vector3(-0.4 + sin(t * 1.3) * 0.04, 0.25, 0.1)
			koerper.position.y = -0.1 + sin(t * 1.3) * 0.015
		"freude":
			ruhe = Vector3(0.25, sin(t * 11.0) * 0.4, 0)
	if tempo > 0.4:
		ruhe = Vector3(sin(schritt * 2.0) * 0.07, 0, 0)
	kopf.rotation = kopf.rotation.lerp(ruhe, minf(1.0, delta * 8.0))
	kopf.position = kopf_ort + Vector3(0, 0, 0.5 * zug)
	kopf.scale = Vector3.ONE * (1.0 - 0.7 * zug)
	var schlag := 0.08 + 0.05 * sin(t * 2.0)
	if was == "freude":
		schlag = 0.9 + 0.7 * sin(t * 24.0)
	elif tempo > 3.0:
		schlag = 0.45 + 0.3 * sin(schritt * 1.5)
	for i in fluegel.size():
		fluegel[i].rotation.z = schlag * (-1.0 if i == 0 else 1.0)
	if schwanz:
		schwanz.rotation = Vector3(0.15 + sin(t * 2.3) * 0.12, sin(t * 1.7) * 0.2, 0)
