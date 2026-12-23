extends "res://ecke.gd"
## Update 165: Grundgerüst für einen großen Moment (grossmomente.gd plant und verteilt, Momente: grossmoment_wald, grossmoment_zauber, grossmoment_himmel).
## sp.t = Sekunden seit dem Start (auf allen Rechnern gleich), st() = Stand, den nur der Host ändert (danach sende()).

const MGLB := "res://models/grossmomente.glb"


func st() -> Array:
	return sp.akt.st


## Host: Stand an alle
func sende() -> void:
	sp.sende()


## Host: Anfangsstand
func anfang() -> Array:
	return []


## Host: so lange dauert es (Sekunden)
func dauer() -> float:
	return sp.ARTEN[art].dauer


## Host: das kleine Ziel ist erreicht
func geschafft() -> void:
	sp.geschafft()


## für die Ziel-Karte: [Satz, Ort]
func ziel() -> Array:
	return ["", mitte()]


## alles, was nicht unter node hängt, wieder in Ordnung bringen
func weg_damit() -> void:
	pass


func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := modell(MGLB, mesh, pos, ry, eltern)
	mi.material_override = main.zonen.blick_stoff
	return mi


## Tier oder Ding mit eigenen Materialien, an der Stelle seines Gelenks
func fremd(glb: String, mesh: String, pos := Vector3.ZERO, eltern: Node3D = null) -> MeshInstance3D:
	return modell("res://models/%s.glb" % glb, mesh, pos, 0.0, eltern)


## Modell mit genauer Kollision, auch verkleinert
func fest2(glb: String, mesh: String, pos: Vector3, ry := 0.0, gr := 1.0) -> MeshInstance3D:
	var mi := modell(glb, mesh, pos, ry)
	mi.material_override = main.zonen.blick_stoff
	mi.scale = Vector3.ONE * gr
	var f: PackedVector3Array = mi.mesh.get_faces()
	for i in f.size():
		f[i] = Basis(Vector3.UP, ry) * (f[i] * gr) + pos
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	form(s)
	return mi


## Größe 0 bis 1 weich einblenden (Dinge springen nicht einfach ins Bild)
func wachsen(n: Node3D, gr := 1.0, sek := 0.5, warten := 0.0) -> void:
	n.scale = Vector3.ONE * 0.02
	n.create_tween().tween_property(n, "scale", Vector3.ONE * gr, sek).set_delay(warten).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func nah_genug(m: float) -> bool:
	return main.local_player != null and main._flat(main.local_player.global_position).distance_to(mitte()) < m


## Dorthin drehen, wohin der Weg führt (Modelle schauen nach -Z)
static func blick_ry(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


## Host: dieser Spieler ist nicht mehr verwandelt
func form_weg(_s: int) -> void:
	pass
