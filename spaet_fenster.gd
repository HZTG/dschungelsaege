extends Node
## Update 180: das Holzfenster für die späten Orte, die sich auch nach dem ersten Mal lohnen (spaet_orgel, spaet_schmiede).
## Den Inhalt füllt der Ort selbst (spaet_ereignis.fenster).

var main: Node
var fk: Node
var ding: Node


func bauen() -> void:
	pass


func auf(d: Node, wo: Vector3) -> void:
	ding = d
	fk.oeffnen(self, wo)


func fill() -> void:
	if ding:
		ding.fenster(main.overlay_body)


## Kontrollbild mit offenem Fenster
func zeig(d: Node, wo: Vector3) -> void:
	ding = d
	await fk.zeig_fenster(self, wo)


func target(_p: Vector3) -> Array:
	return []


func selbsttest() -> Array:
	return []


func posen() -> void:
	pass
