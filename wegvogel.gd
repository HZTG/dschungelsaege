extends "res://zielmodul.gd"
## Wegweiser zu einem Ort im Wald. Bis Runde 216 flog hier ein bunter Vogel voraus (Adrian: "Alles was über mir schwebt ist scheiße").
## Jetzt zeigen Pfeile am Boden den Weg (kreise.gd), dazu Kompass und kleine Karte, und am Ziel steht eine farbige Rauchsäule, die über die Bäume ragt.
## Nur auf diesem Rechner, immer nur ein Ziel. Der Name bleibt, weil ihn viele Module rufen.

const Rauch := preload("res://rauch.gd")
const DA := 7.0            # so nah am Ziel ist er fertig
const DAUER := 240.0

var ziel := Vector3.INF
var t := 0.0
var naechstes := Vector3.INF
var modul := ""             # Ort aus zu_ort(), der hier vielleicht noch gebaut wird
var saeule: CPUParticles3D


## Zeigt den Weg zu diesem Ort. Derselbe Ort noch einmal ändert nichts
func zeig(ort: Vector3) -> void:
	if ort.is_equal_approx(ziel) and t < DAUER * 0.5:
		return
	ziel = ort
	t = 0.0
	if headless or main.local_player == null:
		return
	if saeule == null:
		saeule = Rauch.neu(Color(1.0, 0.55, 0.25, 0.8), 34 if not main.mobile else 18, 8.0, 5.0, 4.6, 0.7)
		main.add_child(saeule)
	saeule.global_position = ort + Vector3(0, 0.5, 0)
	saeule.emitting = true


## Wie zeig(), aber erst, wenn er sein jetziges Ziel erreicht hat
func danach(ort: Vector3) -> void:
	naechstes = ort
	modul = ""


## Host: Gerade kam die Meldung zu diesem Ort (Name in funktionen.gd), alle sehen den Weg
@rpc("authority", "call_local", "reliable")
func zu_ort(nm: String) -> void:
	modul = nm
	naechstes = Vector3.INF


func _warteschlange() -> void:
	if modul != "":
		var m: Node = fk.get(modul)
		var nest: Vector3 = m.nest_ort() if modul == "tierhof" else Vector3.INF
		if nest != Vector3.INF:
			danach(nest)
		elif m.node and m.node.visible:
			danach(m.node.global_position)
	if naechstes != Vector3.INF:
		zeig(naechstes)
		naechstes = Vector3.INF


func aus() -> void:
	ziel = Vector3.INF
	if saeule:
		saeule.emitting = false


func _process(delta: float) -> void:
	if ziel == Vector3.INF and main.in_game:
		_warteschlange()
	if ziel == Vector3.INF or headless:
		return
	t += delta
	var lp: Node3D = main.local_player
	if lp == null or not main.in_game or t > DAUER:
		aus()
		return
	if main._flat(ziel - lp.global_position).length() < DA:
		aus()


func selbsttest() -> Array:
	var alt := [ziel, t]
	zeig(Vector3(50, 0, 50))
	var f := []
	if ziel != Vector3(50, 0, 50):
		f.append("wegvogel: kennt das Ziel nicht")
	aus()
	if ziel != Vector3.INF:
		f.append("wegvogel: hört nicht auf")
	var hof: Node = fk.kuerbisball
	zu_ort("kuerbisball")
	var sicht: bool = hof.node.visible
	hof.node.visible = true
	_warteschlange()
	hof.node.visible = sicht
	if modul != "" or main._flat(ziel).distance_to(main._flat(hof.node.global_position)) > 0.1:
		f.append("wegvogel: zeigt nicht zum neuen Ort")
	var hud_ziel: Vector3 = main.raten.weg_ziel(main._flat(ziel) + Vector3(90, 0, 0)) if main.tutor.fertig() and main.funktionen.campmitte.such == "" else main._flat(ziel)
	if hud_ziel != main._flat(ziel):
		f.append("wegvogel: Pfeile zeigen nicht hin")
	aus()
	ziel = alt[0]
	t = alt[1]
	return f
