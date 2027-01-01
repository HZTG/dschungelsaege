extends RefCounted
## Runde 215: Leute, die durch den Wald oder übers Camp laufen, stehen bleiben und zuhören (autogramm.gd, strassenmusik.gd, vogelband.gd, inselkonzert.gd).
## Figuren aus figuren.gd, das Wippen macht konzert.gd. f: {n, k, arm_l, arm_r, ziel, da, klatsch, warte, weg}

const FIG := preload("res://figuren.gd")
const HUETE := ["", "Hut_pflanzer", "Hut_saeger", "", "Hut_koehler", "Hut_spaeher", "", "Hut_faeller"]
const TEMPO := 3.0

var main: Node
var fk: Node
var liste: Array = []
var hin := Vector3.ZERO       # dorthin schauen sie
var zeit := 0.0
var tempo := TEMPO


func _init(m: Node) -> void:
	main = m
	fk = m.funktionen


func dazu(i: int, von: Vector3, ziel: Vector3, warte := 0.0) -> Dictionary:
	var art: String = ["holz", "affe", "tukan", "holz", "affe", "holz"][i % 6]
	var f := FIG.bauen(main, main, art, von, 0.0, [2, 5, 0, 7, 4, 3, 9, 1][i % 8], HUETE[(i * 3) % 8] if art != "tukan" else "")
	f.n.set_meta("darf_rein", true)
	if art == "affe":
		f.n.scale = Vector3.ONE * 0.85
	f.n.visible = false
	f.merge({"ziel": ziel, "da": false, "klatsch": 0.0, "warte": warte, "i": i, "gang": {}})
	liste.append(f)
	main.laufregel.dazu(f.n, 1.4)
	return f


func schick(f: Dictionary, ziel: Vector3, weg := false) -> void:
	f.ziel = ziel
	f.da = false
	if weg:
		f["weg"] = true


func leeren() -> void:
	for f in liste:
		if is_instance_valid(f.n):
			f.n.queue_free()
	liste.clear()


## laune 0 bis 1: wie wild sie tanzen, ruhig: sie stehen nur da
func tick(delta: float, puls: float, laune: float, ruhig: bool) -> void:
	zeit += delta
	for i in range(liste.size() - 1, -1, -1):
		var f: Dictionary = liste[i]
		var n: Node3D = f.n
		if f.warte > 0.0:
			f.warte -= delta
			continue
		n.visible = not fk.bandheld.im_weg(n.global_position)
		if f.da:
			var h: Vector3 = hin - n.position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-h.x, -h.z), minf(1.0, delta * 5.0))
			if f.has("bein_l"):
				f.bein_l.rotation.x = 0.0
				f.bein_r.rotation.x = 0.0
			if not f.has("fest"):   # wer die Pfote hinhält, wippt nicht
				fk.konzert._wippen(f, f.i, puls, delta, laune, ruhig)
			continue
		var d: Vector3 = main._flat(f.ziel - n.position)
		if d.length() < 0.12:
			if f.has("weg"):
				n.queue_free()
				liste.remove_at(i)
				continue
			f.da = true
		var u := d.normalized()
		n.position = main.lplan.geh(f.gang, n.position, n.position + d, delta * tempo, delta, true)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-u.x, -u.z), minf(1.0, delta * 8.0))
		var g: float = zeit * 10.0 * (1.0 + 0.35 * (tempo / TEMPO - 1.0)) + f.i
		f.k.position.y = absf(sin(g)) * 0.1
		f.k.rotation = Vector3.ZERO
		if f.has("bein_l"):
			f.bein_l.rotation.x = -sin(g) * 0.7
			f.bein_r.rotation.x = sin(g) * 0.7
		f.arm_l.rotation = Vector3(sin(g) * 0.6, 0, 0)
		f.arm_r.rotation = Vector3(-sin(g) * 0.6, 0, 0)
