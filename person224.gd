extends "res://campwesen.gd"
## Update 224: eine Figur aus art/leben224.py (Hanne, Otto, Mia, Tom). Die Module halten sich davon so viele, wie sie brauchen.
## Sie steht oder läuft in eltern (Lager, Dorf ...) und bewegt sich nur, wenn takt() gerufen wird.

const LGLB := "leben224"
const LDATEI := "res://models/leben224.glb"

var geste := ""             # "", wink, staunt, freut, brummt
var geste_t := 0.0


func stueck(nm: String, eltern: Node3D = null) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(eltern if eltern else w.k, LGLB, nm, main.glb_pos(LDATEI, nm))
	mi.visibility_range_end = 70.0
	return mi


func aufstellen(modul: Node, nm: String, eltern: Node3D = null, pos := Vector3.ZERO, ry := 0.0, hoch := 2.65) -> void:
	main = modul.main
	fk = modul.fk
	name = "P" + nm
	modul.add_child(self)
	mensch(nm, hoch)
	if eltern:
		w.n.reparent(eltern, false)
	w.n.position = pos
	w.n.rotation.y = ry


func macht(was: String, sek: float) -> void:
	geste = was
	geste_t = sek


## Atmen, reden, Gesten. ry = Grundrichtung im Raum der Eltern, schaut = Weltpunkt, zu dem der Kopf geht (INF = geradeaus)
func takt(delta: float, schaut := Vector3.INF) -> void:
	rede_tick(delta)
	var t := Time.get_ticks_msec() * 0.001 + float(name.hash() % 100)
	var k: Node3D = w.k
	var dreh := 0.0
	if schaut != Vector3.INF:
		var l: Vector3 = w.n.global_transform.affine_inverse() * schaut
		dreh = clampf(atan2(-l.x, -l.z), -1.0, 1.0)
	w.kopf.rotation.y = lerp_angle(w.kopf.rotation.y, dreh, minf(1.0, delta * 5.0))
	w.kopf.rotation.x = sin(t * 1.1) * 0.03 + (sin(t * 11.0) * 0.05 if redet() else 0.0)
	var al := Vector3(sin(t * 1.3) * 0.05, 0, -0.08)
	var ar := Vector3(-sin(t * 1.3) * 0.05, 0, 0.08)
	var hoch := 0.0
	geste_t = maxf(0.0, geste_t - delta)
	if geste_t > 0.0:
		match geste:
			"wink":
				ar = Vector3(0, 0, 2.5 + sin(t * 11.0) * 0.35)
			"staunt":  # Hände an die Wangen, dann hüpft sie
				al = Vector3(2.3, 0, 0.45)
				ar = Vector3(2.3, 0, -0.45)
				hoch = absf(sin(t * 7.0)) * 0.16
				w.kopf.rotation.x = -0.16 + sin(t * 20.0) * 0.04
			"freut":
				al = Vector3(0, 0, -2.4 - sin(t * 12.0) * 0.3)
				ar = Vector3(0, 0, 2.4 + sin(t * 12.0) * 0.3)
				hoch = absf(sin(t * 7.0)) * 0.1
			"brummt":
				ar = Vector3(1.5, 0, -0.9)
				w.kopf.rotation.y += sin(t * 9.0) * 0.25
	w.arm_l.rotation = (w.arm_l.rotation as Vector3).lerp(al, minf(1.0, delta * 9.0))
	w.arm_r.rotation = (w.arm_r.rotation as Vector3).lerp(ar, minf(1.0, delta * 9.0))
	k.position.y = move_toward(k.position.y, hoch, delta * 2.0) + sin(t * 1.8) * 0.0006
