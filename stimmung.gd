extends "res://zielmodul.gd"
## Update 223 "Ruhiger Wald": Stimmung und kleine Folgen. Hält die Teile zusammen, damit sie in den großen Dateien nur eine Zeile brauchen.
## atem   waldatem.gd      der Wald hält die Luft an, bevor ein dicker Baum fällt
## nebel  morgennebel.gd   Morgennebel zwischen den Stämmen, Sonnenstrahlen darin

const TEILE := [["atem", "res://waldatem.gd", "WaldAtem"], ["nebel", "res://morgennebel.gd", "MorgenNebel"]]

var atem: Node
var nebel: Node
var teile: Array = []


func _ready() -> void:
	for t in TEILE:
		var n: Node = load(t[1]).new()
		n.name = t[2]
		n.main = main
		n.fk = fk
		add_child(n)
		set(t[0], n)
		teile.append(n)


func bauen() -> void:
	for n in teile:
		n.bauen()


func selbsttest() -> Array:
	var f := []
	for n in teile:
		f.append_array(n.selbsttest())
	return f


## --spass=stimmung
func posen() -> void:
	for n in teile:
		n.posen()
