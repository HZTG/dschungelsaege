extends RefCounted
## Runde 215: die drei Vögel der Goldschnäbel zum Hinstellen (vogelband.gd auf ihrer Bühne, inselkonzert.gd beim Insel-Konzert).
## Prinz Pavo singt, Flora zupft den Bass, Tok trommelt mit dem Schnabel. klopf, zupf, singt = 1 heißt: jetzt gerade ein Ton

const G := "vogelband215"
const HOCH := [2.35, 2.5, 1.75]   # so hoch sitzen die Sprechblasen

var fk: Node
var alle: Array = []              # [Pavo, Flora, Tok] = {n, k, kopf, arm_l, arm_r}
var rad: Node3D
var schnabel: Node3D
var klopf := 0.0
var zupf := 0.0
var singt := 0.0
var auf := 0.15
var uhr := 0.0


func _init(f: Node, eltern: Node3D) -> void:
	fk = f
	alle = [_vogel(eltern, Vector3(0, 0, 0.4), "Pavo", 1.42, Vector3(0.33, 1.1, -0.02)), _vogel(eltern, Vector3(1.55, 0, 0.1), "Flora", 1.7, Vector3(0.24, 1.05, -0.02)),
		_vogel(eltern, Vector3(-1.5, 0, 0.15), "Tok", 0.92, Vector3(0.26, 0.74, -0.02))]
	rad = fk.teil(alle[0].k, G, "PavoRad", Vector3(0, 0.62, 0.28))
	schnabel = fk.teil(alle[0].kopf, G, "Schnabel", Vector3(0, 0.09, -0.2))
	fk.teil(alle[1].n, G, "FloraBass", Vector3(-0.1, 0, -0.5)).rotation.x = -0.1
	fk.teil(alle[2].n, G, "TokTrommel", Vector3(0, 0, -0.6))


func _vogel(eltern: Node3D, pos: Vector3, nm: String, hals: float, schulter: Vector3) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	eltern.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	fk.teil(k, G, nm + "Leib", Vector3.ZERO)
	var d := {"n": n, "k": k, "kopf": fk.teil(k, G, nm + "Kopf", Vector3(0, hals, -0.12 if nm == "Flora" else -0.05))}
	d["arm_r"] = fk.teil(k, G, nm + "Fluegel", schulter)
	d["arm_l"] = fk.teil(k, G, nm + "Fluegel", schulter * Vector3(-1, 1, 1))
	d.arm_l.scale.x = -1.0
	return d


## schwung: -1 bis 1 im Takt, stolz: so weit ist das Rad offen
func bild(delta: float, schwung: float, stolz: float, feiert: bool, staunt: bool) -> void:
	uhr += delta
	klopf = maxf(0.0, klopf - delta * 6.0)
	zupf = maxf(0.0, zupf - delta * 5.0)
	singt = maxf(0.0, singt - delta * 3.5)
	auf = lerpf(auf, stolz, minf(1.0, delta * 3.5))
	var pavo: Dictionary = alle[0]
	var flora: Dictionary = alle[1]
	var tok: Dictionary = alle[2]
	rad.scale = Vector3(auf, 0.8 + 0.2 * auf, 1)
	rad.rotation.z = schwung * 0.05
	schnabel.rotation.x = -0.15 - 0.55 * singt - (0.5 if staunt else 0.0)
	pavo.k.rotation = Vector3(0, sin(uhr * 0.7) * 0.18, schwung * 0.05)
	pavo.k.position.y = absf(schwung) * (0.12 if feiert else 0.05)
	pavo.kopf.rotation = Vector3(0.22 if not staunt else -0.15, sin(uhr * 0.9) * 0.3, 0.1 * sin(uhr * 1.3))
	pavo.arm_r.rotation = Vector3(-0.3 * singt, 0, 0.35 + 0.9 * singt)
	pavo.arm_l.rotation = Vector3(-0.3 * singt, 0, -0.35 - 0.9 * singt)
	flora.k.rotation = Vector3(0, 0.12 * sin(uhr * 0.8), schwung * 0.07)
	flora.kopf.rotation = Vector3(0.1 + 0.1 * absf(schwung), 0.35 * sin(uhr * 0.6 + 1.0), schwung * 0.12)
	flora.arm_r.rotation = Vector3(1.25 + 0.35 * zupf, 0, -0.35)
	flora.arm_l.rotation = Vector3(1.9, 0, 0.45)
	tok.kopf.rotation = Vector3(-0.15 - 0.75 * klopf * klopf, 0, 0)
	tok.k.rotation.x = -0.12 * klopf
	tok.arm_r.rotation = Vector3(0.7 + 0.5 * klopf, 0, 0.1)
	tok.arm_l.rotation = Vector3(0.7 + 0.5 * klopf, 0, -0.1)
