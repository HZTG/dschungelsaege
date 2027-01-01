extends "res://zielmodul.gd"
## Update 223 "Ruhiger Wald": Stimmung und kleine Folgen. Hält die Teile zusammen, damit sie in den großen Dateien nur eine Zeile brauchen.
## atem   waldatem.gd      der Wald hält die Luft an, bevor ein dicker Baum fällt
## nebel  morgennebel.gd   Morgennebel zwischen den Stämmen, Sonnenstrahlen darin
## spaene spaenebart.gd    Holzspäne bleiben im Bart hängen und werden herausgeschüttelt
## sack   vollsack.gd      ein voller Rucksack sieht voll aus
## wach   aufwachen.gd     jeden Morgen wacht man anders auf
## guss   regenleute.gd    bei Regen rennt das ganze Camp, einer tanzt
## blatt  tageblatt.gd     das Tagebuch, das man lesen will

const TEILE := [["atem", "res://waldatem.gd", "WaldAtem"], ["nebel", "res://morgennebel.gd", "MorgenNebel"], ["spaene", "res://spaenebart.gd", "SpaeneBart"],
	["sack", "res://vollsack.gd", "VollSack"], ["wach", "res://aufwachen.gd", "Aufwachen"],
	["guss", "res://regenleute.gd", "RegenLeute"], ["blatt", "res://tageblatt.gd", "TageBlatt"]]

var atem: Node
var nebel: Node
var spaene: Node
var sack: Node
var wach: Node
var guss: Node
var blatt: Node
var teile: Array = []
var kam: Camera3D          # nur für Bilder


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


func offen() -> bool:
	return true


## player.gd in jedem Bild, vor dem Nachschwingen (bewegung.gd)
func haltung(p: Node3D, moved: float, delta: float) -> void:
	spaene.haltung(p, moved, delta)
	sack.haltung(p, moved, delta)


func selbsttest() -> Array:
	var f := []
	for n in teile:
		f.append_array(n.selbsttest())
	return f


## --spass=stimmung
func posen() -> void:
	fk.kapitel.set_process(false)
	var ab: int = main.shot_posen.size()
	for n in teile:
		n.posen()
	for i in range(ab, main.shot_posen.size()):
		var f: Callable = main.shot_posen[i][1]
		main.shot_posen[i][1] = func():
			main.ui_root.visible = false
			if kam:
				kam.queue_free()
				kam = null
				main.local_player.cam.current = true
				main.local_player.model.visible = false
			await f.call()


## Nur Bilder: eigene Figur bei o, Blick nach -z. Kamera und Ziel von ihr aus gesehen
func figur(o: Vector3, von: Vector3, zu: Vector3) -> void:
	main._pose(o, o + Vector3(0, 0, -5), 0.0)
	main.local_player.model.visible = true
	kamera(o + von, o + zu)


func kamera(von: Vector3, zu: Vector3) -> void:
	kam = Camera3D.new()
	add_child(kam)
	kam.fov = 50.0
	kam.look_at_from_position(von, zu)
	kam.current = true
