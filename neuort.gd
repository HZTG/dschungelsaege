extends "res://ort7.gd"
## Update 170 "Tiere und Camp": Grundlage der neuen Orte. Sie kommen einer nach dem anderen, nie zwei auf einmal.
## REIHE = [Modul in funktionen.gd, ab Zone, Satz beim ersten Mal]. Der Host zählt die Spielzeit in prog.r170 {n, t}.

const REIHE := [
	["tierhof", 4, "Im Wald piept etwas ganz leise in einem Nest. Wer schaut mal nach?"],
	["bienen", 5, "Beim Camp blüht jetzt eine Bienenwiese. Moritz wartet dort auf dich."],
	["zucht", 6, "Dicke Bäume lassen jetzt manchmal einen besonderen Samen fallen. Im Zuchtgarten wird daraus etwas ganz Neues."],
	["riesenkunst", 7, "In eurem Camp stehen drei große Sockel. Holt die Säge, da steckt etwas im Stamm!"],
	["laden", 8, "Der kleine Laden im Camp hat ein leeres Schaufenster. Stellt etwas Selbstgebautes hinein!"],
	["rivale", 8, "Im Camp steht ein feiner Herr vor seinem Spiegel. Er behauptet, er sei der beste Holzfäller der Welt."],
	["festwiese", 9, "Auf der Wiese beim Camp wird ein buntes Zelt aufgebaut. Der Zirkus kommt!"],
	["biber", 9, "Beim Camp nagen drei Biber an einem viel zu kleinen Stock. Sie könnten Holz gebrauchen."],
	["rathaus", 11, "Ein dicker alter Baum im Camp ist hohl. Daraus wird jetzt das Rathaus, und ihr dürft wählen."],
]
const PAUSE_S := 1200.0
const PAUSE_ERST := 300.0      # wer schon weit ist, wartet nur fünf Minuten auf das Erste
static var alle: bool = Array(OS.get_cmdline_user_args()).any(func(a): return a in ["--u109check", "--orte7", "--interakt"] or a.begins_with("--spass="))

var nr := 0


func _init_ort(i: int) -> void:
	nr = i
	ab = REIHE[i][1]


func dran() -> bool:
	return alle or fk.orte_alle or int(main.prog.get("r170", {}).get("n", 0)) > nr


func offen() -> bool:
	return dran()


## Nur der erste Ort der Reihe zählt, und nur beim Host
func _reihum(delta: float) -> void:
	if main.tutor and not main.tutor.fertig():
		return
	var d: Dictionary = main.prog.get_or_add("r170", {"n": 0, "t": 0.0})
	var n := int(d.n)
	d.t = float(d.t) + delta   # auch nach dem letzten Ort: spassort.gd wartet auf diese Uhr
	if n >= REIHE.size():
		return
	if n == 0 and main.baustellen.zonen_teil(4) < 0.6:  # Update 197: nicht gleich beim Öffnen von Zone 4
		return
	if main.unlocked_zone < int(REIHE[n][1]) or float(d.t) < (PAUSE_ERST if n == 0 and main.unlocked_zone >= 6 else PAUSE_S):
		return
	var sp: Dictionary = main.prog.get("spass169", {})   # gerade erst etwas anderes Neues gekommen? Dann noch warten
	if not sp.get("da", []).is_empty() and float(sp.get("t", 0.0)) < 420.0:  # Update 178: "n" gab es dort nie
		return
	d.n = n + 1
	d.t = 0.0
	main._send_team(0, REIHE[n][2])
	fk.wegvogel.zu_ort.rpc(REIHE[n][0])
	main.sync_prog.rpc(main.prog)


func melde(bei: Vector3, farbe: Color, ton: String, hoehe := 1.0) -> void:
	main.chips(bei, farbe, 14)
	main.play_sfx(ton, bei, 0.0, hoehe)


# ---------------------------------------------------------------- Vorgaben für funktionen.gd

func target(_p: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func selbsttest() -> Array:
	return []


func innen_check() -> Array:
	return fk.innen(node) if node else []


func posen() -> void:
	pass


## Kontrollbild: Kamera im Raum des Ortes
func foto(nm: String, von: Vector3, nach: Vector3, vorher := Callable(), pitch := -0.18) -> void:
	main.shot_posen.append([nm, func():
		if vorher.is_valid():
			await vorher.call()
		if node == null:
			errichten(false)
		main._pose(welt(von), welt(nach), pitch)
		await get_tree().create_timer(1.6).timeout])
