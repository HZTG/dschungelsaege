extends "res://talspiel.gd"
## Runde 219: Grundlage der Sachen in Bad Schnarch (nilpferd, faulrennen, besserwisser, turnstunde, kissenkampf, handtuch, platscher). Alles wie im
## Kullertal, nur steht es in kurbad.gd, und was bleibt, liegt in prog.kur.

const KM := preload("res://kurmodelle.gd")
const TIERF := preload("res://tierfigur.gd")
const GOLD := Color(1, 0.84, 0.35)
const CREME := Color(1, 0.95, 0.84)
const MITTIG := HORIZONTAL_ALIGNMENT_CENTER


func _init() -> void:
	schluessel = "kur"


func talort() -> Node:
	return fk.kurbad


func tier(art: String, pos := Vector3.ZERO, ry := 0.0, gr := 1.0, eltern: Node3D = null) -> Dictionary:
	return KM.tier(talort(), eltern if eltern else node, art, pos, ry, gr)


func pingu(pos := Vector3.ZERO, ry := 0.0, gr := 1.0) -> Dictionary:
	var n: Node3D = TIERF.neu(main, "pingu", node)
	n.position = pos
	n.rotation.y = ry
	n.scale = Vector3.ONE * gr
	return {"art": "pingu", "n": n, "k": n.koerper, "kopf": n.kopf}


func affe(pos := Vector3.ZERO, ry := 0.0) -> Dictionary:
	return FIG.bauen(main, node, "affe", pos, ry)


func rede(f: Dictionary, h: float, text: String, s := 3.0) -> void:
	if not headless and not f.is_empty() and is_instance_valid(f.n):
		sagt(f, h, tr(text), s)


func nah(r: float, p := Vector3.ZERO) -> bool:
	return main._flat(main.local_player.global_position).distance_to(main._flat(welt(p))) < r


## Ein Weltpunkt im Spiel, auch wenn es beim Host nicht gebaut ist
func hier(p: Vector3) -> Vector3:
	return Basis(Vector3.UP, -ort_ry) * (p - talort().mitte() - ort)


## Spieler s hält still an diesem Ort (jeder Rechner setzt alle, die eigene Figur auch wirklich)
func halte(s: int, p: Vector3, ry: float) -> Node3D:
	var lp = main._player(s)
	if lp == null:
		return null
	lp.global_position = welt(p)
	lp.model.rotation = Vector3(0, ort_ry + ry, 0)
	if lp == main.local_player:
		lp.velocity = Vector3.ZERO
	return lp


func tafel_schild(p: Vector3, ry: float, breit := 500.0) -> Label3D:
	var t := modell("k_schild", p, node, 1.0, ry)
	var l: Label3D = fk.schild(t, "", Vector3(0, 1.55, -0.13), 40, Color(0.3, 0.16, 0.06))
	l.width = breit
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func finger_lr(t: Control) -> Array:
	var gr := Vector2(minf(280.0, t.size.x * 0.22), 180)
	return [t._k("lenk_l", "lu", Vector2(gr.x * 0.5 + 18, -gr.y * 0.5 - 18), 100, "Links", "", {"act": "move_left", "kachel": gr}),
		t._k("lenk_r", "ru", Vector2(-gr.x * 0.5 - 18, -gr.y * 0.5 - 18), 100, "Rechts", "", {"act": "move_right", "kachel": gr})]
