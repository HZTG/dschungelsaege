extends "res://talspiel.gd"
## Runde 217: Grundlage der Sachen im Wintertal (eisangeln, schneemann, dackelschlitten, iglu, bobfahrt, eishockey). Alles wie im Kullertal,
## nur steht es in wintertal.gd, und was bleibt, liegt in prog.winter.

const TIER := preload("res://tierfigur.gd")   # Pinguine


func _init() -> void:
	schluessel = "winter"


func talort() -> Node:
	return fk.wintertal


func pingu(eltern: Node3D, pos := Vector3.ZERO, gr := 1.0, ry := 0.0) -> Node3D:
	var n: Node3D = TIER.neu(main, "pingu", eltern)
	n.position = pos
	n.rotation.y = ry
	n.scale = Vector3.ONE * gr
	return n


## Sprechblase über einem Pinguin oder sonst einem Knoten
func rede(n: Node3D, h: float, text: String, s := 3.0) -> void:
	if headless or not is_instance_valid(n):
		return
	var f: Dictionary = n.get_meta("fig") if n.has_meta("fig") else {"n": n}
	n.set_meta("fig", f)
	sagt(f, h, tr(text), s)


func nah(r: float, p := Vector3.ZERO) -> bool:
	return main._flat(main.local_player.global_position).distance_to(main._flat(welt(p))) < r


## Host: in prog.winter etwas ändern und allen geben, auch wenn der Text danach folgt
func plus(k: String, n := 1) -> int:
	var v := int(weiss(k, 0)) + n
	merken(k, v)
	return v
