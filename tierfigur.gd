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

const FRESSEN := {"strauss": -2.25, "troedel": -0.5, "pingu": -0.9, "schnabi": -0.45, "kueken": -0.95}   # so weit neigt sich der Kopf zum Napf

var art := ""
var koerper: Node3D          # trägt alles, was wackelt
var kopf: Node3D
var kopf_ort := Vector3.ZERO
var beine: Array = []
var fluegel: Array = []
var schwanz: Node3D
var schritt := 0.0
var laune := 0               # Update 181 Tierweide: -1 = hungrig (dünner), 1 = satt (runder Bauch), 0 = wie immer
var rumpf: Node3D
var fluegel_x: Array = []
var schwung := preload("res://schwung.gd").new()
var galopp := 0.0            # 0 Trab, 1 Galopp (Vierbeiner)
var zug := 0.0               # Schildkröte: 1 = Kopf und Beine im Panzer


static func neu(main: Node, was: String, eltern: Node3D) -> Node3D:
	var n: Node3D = load("res://tierfigur.gd").new()
	n.art = was
	var t: Dictionary = TIERE[was]
	n.koerper = Node3D.new()
	n.add_child(n.koerper)
	n.rumpf = n._teil(main, t.k, Vector3.ZERO)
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
			n.fluegel_x.append(n.fluegel[-1].position.x)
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


## Jedes Bild, nur wenn die Figur zu sehen ist. tempo in m/s, was: "" / "futter" / "schlaf" / "freude" / "panzer" / "faul" / "buddel" / "fressen" / "kunst" (Update 181)
func bewegen(delta: float, tempo: float, was := "") -> void:
	var t := Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 97)
	var weit := clampf(0.3 + tempo * 0.1, 0.0, 0.8) * minf(1.0, tempo * 3.0) if art != "troedel" else clampf(tempo * 0.4, 0.0, 0.5)
	galopp = move_toward(galopp, 1.0 if tempo > 4.5 and art == "kapi" else 0.0, delta * 3.0)
	schritt += delta * schwung.takt(tempo, maxf(beine[0].position.y, 0.2), maxf(weit, 0.2), 1.35 + 0.65 * galopp)
	schwung.tick(delta, tempo, global_rotation.y)
	zug = move_toward(zug, 1.0 if was == "panzer" else 0.0, delta * 6.0)
	for i in beine.size():
		var gegen := PI if i in [1, 2] else 0.0
		if galopp > 0.0:  # vorn und hinten je ein Paar, kurz versetzt
			gegen = lerpf(gegen, [0.0, 0.5, PI - 0.3, PI + 0.2][i], galopp)
		beine[i].rotation.x = sin(schritt + gegen) * weit
		if zug > 0.0 or art == "troedel":
			beine[i].scale = Vector3(signf(beine[i].scale.x), 1, 1) * (1.0 - 0.85 * zug)
	var watschelt := art in ["pingu", "kueken", "schnabi"] and tempo > 0.05
	var huepf := absf(sin(schritt)) * clampf(tempo * 0.012, 0.0, 0.1) * (1.0 + 0.8 * galopp)
	huepf -= beine[0].position.y * (1.0 - cos(weit * sin(schritt))) * 0.65 * (1.0 - galopp) * (1.0 - zug)   # Beine weit auseinander: der Körper sinkt, die Füße bleiben unten
	koerper.position.z = 0.0
	koerper.position.y = huepf - 0.24 * zug if was != "freude" else absf(sin(t * 9.0)) * 0.35
	koerper.rotation = Vector3(schwung.nick * 0.5 + 0.06 * galopp * sin(schritt + 0.4), 0.06 * sin(schritt) if watschelt else 0.0, sin(schritt) * (0.12 if watschelt else 0.03) * minf(1.0, tempo * 3.0) + schwung.gier * 0.15)
	if laune != 0 or not is_equal_approx(rumpf.scale.x, 1.0):
		var dick: float = [0.88, 1.0, 1.22][laune + 1]
		rumpf.scale = rumpf.scale.lerp(Vector3(dick, 1.0 + (dick - 1.0) * 0.4, 1.0 + (dick - 1.0) * 0.3), minf(1.0, delta * 2.0))
		for i in fluegel.size():
			fluegel[i].position.x = fluegel_x[i] * rumpf.scale.x
	if zug > 0.5:
		koerper.rotation.y = fposmod(t * 14.0, TAU)
	var ruhe := _umschauen(t)
	match was:
		"futter":
			ruhe = Vector3(-0.75 + sin(t * 9.0) * 0.12, 0, 0)
		"schlaf":
			ruhe = Vector3(-0.4 + sin(t * 1.3) * 0.04, 0.25, 0.1)
			koerper.position.y = -0.1 + sin(t * 1.3) * 0.015
		"fressen":
			ruhe = Vector3(FRESSEN.get(art, -0.75) + absf(sin(t * 8.0)) * 0.16, sin(t * 2.0) * 0.1, 0)
		"faul":
			ruhe = _faul(t)
		"rutsch":  # auf dem Bauch
			koerper.position.y = 0.27
			koerper.rotation = Vector3(-PI / 2, 0, sin(t * 6.0) * 0.12)
			ruhe = Vector3(1.0, 0, 0)
		"buddel":  # scharrt mit beiden Füßen, der Kopf ist unten
			koerper.rotation.x = -0.3
			koerper.position.y = absf(sin(t * 15.0)) * 0.05
			for i in beine.size():
				beine[i].rotation.x = 0.3 + sin(t * 15.0 + PI * i) * 0.9
			ruhe = Vector3(-0.7 + sin(t * 5.0) * 0.1, sin(t * 3.0) * 0.3, 0)
		"kunst":
			ruhe = _kunst(t)
		"freude":
			ruhe = Vector3(0.25, sin(t * 11.0) * 0.4, 0)
	if tempo > 0.4 and was != "rutsch":
		ruhe = Vector3(sin(schritt * 2.0 - 0.9) * 0.08 - 0.06 * galopp * sin(schritt - 0.3), 0, 0)
	ruhe += Vector3(-schwung.nick * 0.9, schwung.gier * 0.8, 0)   # der Kopf kommt später und schaut in die Kurve
	kopf.rotation = kopf.rotation.lerp(ruhe, minf(1.0, delta * 8.0))
	kopf.position = kopf_ort + Vector3(0, 0, 0.5 * zug)
	kopf.scale = Vector3.ONE * (1.0 - 0.7 * zug)
	var schlag := 0.08 + 0.05 * sin(t * 2.0) + 1.4 * absf(schwung.nick)   # beim Bremsen gehen die Flügel auf
	if was == "" and tempo < 0.1 and fposmod(t, 11.0) < 0.7:   # schüttelt kurz die Federn aus
		schlag += 0.4 * absf(sin(t * 26.0))
	if was == "freude" or was == "kunst":
		schlag = 0.9 + 0.7 * sin(t * 24.0)
	elif tempo > 3.0:
		schlag = 0.45 + 0.3 * sin(schritt * 1.5)
	for i in fluegel.size():
		fluegel[i].rotation.z = schlag * (-1.0 if i == 0 else 1.0)
	if schwanz:
		schwanz.rotation = Vector3(0.15 + sin(t * 2.3) * 0.12, sin(t * 1.7) * 0.2 - schwung.gier * 0.9 + sin(schritt) * 0.2 * minf(1.0, tempo), 0)


## Steht: schaut ruckartig umher wie ein echtes Tier, hält kurz still, legt den Kopf schief oder schnuppert
func _umschauen(t: float) -> Vector3:
	var n := int(t / 2.4)
	var wohin := (absi(n * 7919) % 9 - 4) * 0.16
	match absi(n * 104729) % 5:
		0:
			return Vector3(-0.28 + sin(t * 11.0) * 0.05, wohin, 0)   # schnuppert am Boden
		1:
			return Vector3(0.05, wohin * 0.4, 0.3)                   # Kopf schief
	return Vector3(sin(t * 1.1) * 0.05, wohin, 0)


## Hungrig heißt faulenzen, jeder auf seine Art. Gibt die Kopfhaltung zurück
func _faul(t: float) -> Vector3:
	var atem := sin(t * 1.4)
	match art:
		"strauss":   # sitzt mit langen Beinen auf dem Popo, der Kopf liegt am Boden
			koerper.position.y = -0.64 + atem * 0.015
			for b in beine:
				b.rotation.x = 1.42
			return Vector3(-2.02 + atem * 0.03, 0.0, 0.0)
		"troedel":   # liegt auf dem Rücken, schaukelt und rudert langsam mit den Beinen
			koerper.position.y = 1.12
			koerper.rotation.z = PI + sin(t * 1.1) * 0.13
			for i in beine.size():
				beine[i].rotation.x = sin(t * 1.7 + i * 1.6) * 0.45
			return Vector3(0.35, sin(t * 0.8) * 0.3, 0)
		"pingu":     # platt auf dem Bauch
			koerper.position.y = 0.27 + atem * 0.008
			koerper.rotation.x = -PI / 2
			return Vector3(0.75, sin(t * 0.6) * 0.25, 0)
		"schnabi":   # auf dem Rücken, Bauch in der Sonne, ein Bein zuckt
			koerper.position.y = 0.53 + atem * 0.01
			koerper.rotation.z = PI
			beine[1].rotation.x = maxf(0.0, sin(t * 0.9) - 0.6) * sin(t * 26.0)
			return Vector3(0.15, 0, sin(t * 0.7) * 0.2)
	koerper.position.y = -0.24 + atem * 0.012   # Küken: sitzt wie ein Ball und lehnt sich zurück
	koerper.rotation.x = 0.2
	for b in beine:
		b.rotation.x = 1.35
	return Vector3(-0.1 + atem * 0.05, 0, 0.32)


## Kunststücke am Feuer: Trödel kreiselt auf dem Panzer, Frostel dreht Pirouetten mit einem Ball auf dem Kopf, Knut springt Rückwärts-Saltos
func _kunst(t: float) -> Vector3:
	match art:
		"troedel":
			koerper.position.y = 1.12
			koerper.rotation = Vector3(sin(t * 3.0) * 0.08, fposmod(t * 6.0, TAU), PI)
			for i in beine.size():
				beine[i].rotation.x = sin(t * 9.0 + i * 1.6) * 0.7
			return Vector3(0.3, 0, 0)
		"schnabi":
			var u := fposmod(t, 1.7)
			var f := clampf(u / 0.8, 0.0, 1.0)
			var seite := 1.0 if int(t / 1.7) % 2 == 0 else -1.0   # hin und zurück durch den Reifen
			koerper.position = Vector3(0, sin(f * PI) * 1.08, lerpf(1.0, -1.0, f) * seite)
			koerper.rotation = Vector3(-f * TAU, 0.0 if seite > 0.0 else PI, 0)
			return Vector3(0.2 if u > 0.8 else 0.5, 0, 0)
	koerper.position.y = absf(sin(t * 4.0)) * 0.08
	koerper.rotation.y = fposmod(t * 4.0, TAU)
	return Vector3.ZERO
