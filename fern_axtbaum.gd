extends "res://fernort.gd"
## Runde 216, Zone 11: ein Baum mit einer Axt. Er heißt Knorbert, will Menschenfäller werden und übt noch. Wer sich vor ihn stellt, wird "gefällt":
## Beim ersten Mal haut er daneben, dann bleibt die Axt in der eigenen Wurzel stecken, dann fliegt sie ihm weg, dann kitzelt er mit dem Stiel, und beim
## fünften Mal klappt es: Er pustet einmal, und man plumpst weich in den Laubhaufen. "MENSCH FÄLLT!" Danach macht er alles durcheinander.
## Nichts tut weh, niemand verliert etwas. Der Host zählt. Stand: prog.fern.axtbaum {n: Versuche, m: gefallene Menschen}

const PLATZ := AABB(Vector3(-5.2, 0, -5.4), Vector3(10.4, 7.5, 7.4))
const HIER := Vector3(0, 0, -3.3)      # da stellt man sich hin
const LAUB := Vector3(2.7, 0, -3.5)
const PUPPE := Vector3(-3.2, 0, -2.4)
const TAFEL := Vector3(-3.5, 0, 0.6)
const DAUER := 9.5
const HALLO := ["Halt! Stehen bleiben! Ich bin ein gefährlicher Baum. Glaube ich.", "Ihr fällt uns den ganzen Tag. Ich dachte, ich probiere das auch mal.", "Stell dich hin, ich brauche jemanden zum Üben!",
	"Die Axt lag einfach so herum. Finderlohn!", "Ich habe schon drei Kerben! Alle in mir selbst.", "Mein Vater war Schrank. Ich will mehr vom Leben."]
## Je Trick: vorher, nachher
const TRICKS := [
	["Achtung! Ich hole aus! Und ... HAU RUCK!", "Daneben! Der Wind war schuld. Und die Sonne. Und die Axt."],
	["Diesmal ziele ich. Zunge raus, Augen zu!", "Aua! Das war meine eigene Wurzel. Sag das bitte keinem weiter."],
	["Pass auf, jetzt kommt der Wirbel-Hieb!", "Hast du gesehen, wohin sie geflogen ist? Ich kann ja schlecht hinterherlaufen."],
	["Ich nehme mal den Stiel. Der ist sicherer.", "Du lachst ja! Ein Baum lacht nie, wenn er gefällt wird. Merk dir das."],
	["Jetzt mache ich es ohne Axt. Tieeef Luft holen!", "MENSCH FÄLLT! Mein erster! Mama, ich habe einen gefällt!"]]
const NOCHMAL := ["MENSCH FÄLLT! Schon wieder! Ich bin ein Naturtalent!", "MENSCH FÄLLT! Und wie weich! Das nennt man Handwerk.", "MENSCH FÄLLT! Keine Sorge, ihr wachst ja nach. Oder?"]
const KLINGE := Vector3(0, 0.25, -1.55)

var krone: Node3D
var mund: Node3D
var brauen: Array = []
var arm_l: Node3D
var arm_r: Node3D
var axt: Node3D
var puppe: Node3D
var laub: Node3D
var stamm: Node3D
var tafel: Label3D
var trick := -1
var t_ := 0.0
var wer := 0                  # Spieler, der gerade davor steht
var getan := {}
var rede := 0.0
var plauder := 4.0
var haut_t := 3.0             # bis er wieder an der Puppe übt
var haut := 9.0
var ruhe_t := 0.0             # Host


func _init() -> void:
	_fern("axtbaum", 11, 5.4, "Knorbert, der Baum mit der Axt", "Lumi: Da vorne übt jemand mit einer Axt. Er hat Blätter. Und Wurzeln. Moment mal.")


func aufbau() -> void:
	brauen = []
	trick = -1
	stamm = gelenk(Vector3(0, 0, 0.4))
	bau("ax_stamm", Vector3.ZERO, stamm)
	krone = gelenk(Vector3(0, 4.7, 0), stamm)
	bau("ax_krone", Vector3.ZERO, krone)
	mund = bau("ax_mund", Vector3(0, 2.4, -0.66), stamm)
	for s in [-1.0, 1.0]:
		brauen.append(bau("ax_braue", Vector3(0.27 * s, 3.38, -0.66), stamm))
	arm_l = gelenk(Vector3(-0.62, 3.1, -0.1), stamm)
	bau("ax_arm", Vector3.ZERO, arm_l)
	arm_r = gelenk(Vector3(0.62, 3.1, -0.1), stamm)
	bau("ax_arm", Vector3.ZERO, arm_r)
	axt = gelenk(KLINGE, arm_r)
	axt.rotation = Vector3(-0.5, 0, 0)
	bau("ax_axt", Vector3.ZERO, axt, 1.15)
	puppe = gelenk(PUPPE)
	bau("ax_puppe", Vector3.ZERO, puppe)
	laub = gelenk(LAUB)
	bau("ax_laub", Vector3.ZERO, laub, 1.15)
	bau("ax_tafel", TAFEL).rotation.y = -0.5
	tafel = fk.schild(drin, "", TAFEL + Vector3(0, 1.25, 0) + Vector3(0, 0, -0.1).rotated(Vector3.UP, -0.5), 30, Color(0.98, 0.95, 0.85), PI - 0.5)
	_tafel()
	saeule(0.95, 5.0, Vector3(0, 0, 0.4))
	saeule(0.9, 1.7, TAFEL)
	_ruhe_stellung()


func _tafel() -> void:
	tafel.text = tr("GEFÄLLT\nBäume: 0\nMenschen: %d") % x("m")


func _ruhe_stellung() -> void:
	arm_l.rotation = Vector3(-0.9, 0.5, 0)
	arm_r.rotation = Vector3(-0.35, -0.35, 0)


func tat(s: int, _i: int) -> void:
	if ruhe_t > 0.0 or main._player(s) == null:
		return
	ruhe_t = DAUER
	var n := x("n")
	var k: int = n if n < TRICKS.size() else [4, 0, 4, 1, 4, 2, 4, 3][n % 8]
	merke("n", n + 1)
	if k == 4:
		merke("m", x("m") + 1)
	melde("trick", [k, s, n, x("m")])
	if k == 4:
		lohn([main._player(s)], "harz", 3, "Knorbert schenkt dir Harz. Fürs Mitmachen und fürs weiche Fallen.")
		if x("m") == 1:
			main._send_team(0, "Knorbert hat seinen ersten Menschen gefällt! Es war %s. Beiden geht es wunderbar." % main._pname(s))


func host(delta: float) -> void:
	ruhe_t = maxf(0.0, ruhe_t - delta)


func fx(was: String, d: Array) -> void:
	if was != "trick":
		return
	trick = clampi(int(d[0]), 0, 4)
	wer = int(d[1])
	t_ = 0.0
	getan = {}
	set_meta("n", int(d[2]))
	_rede(TRICKS[trick][0], 3.0)
	if wer == main._my_id():   # auf die Stelle, wo er zielt
		main.local_player.velocity = Vector3.ZERO
		main.local_player.push = node.global_basis * ((HIER - ich_hier()) * Vector3(1, 0, 1)).limit_length(1.0) * 5.0


func _rede(text: String, sek: float) -> void:
	sagen(text, Vector3(0, 6.9, -0.6), sek)
	rede = minf(sek, 0.6 + text.length() * 0.045)
	ton("br_brummig", Vector3(0, 3, 0), -1.0, 0.75)


## Einmal je Trick, sobald die Zeit t erreicht ist
func _bei(t: float) -> bool:
	if t_ < t or getan.has(t):
		return false
	getan[t] = true
	return true


func bild(delta: float) -> void:
	rede = maxf(0.0, rede - delta)
	var p := uhr
	krone.rotation.z = 0.03 * sin(p * 1.3)
	var auf: float = absf(sin(p * 11.0)) if rede > 0.0 else 0.12
	mund.scale = Vector3(1.0 + 0.15 * auf, 0.25 + 0.9 * auf, 1.0)
	if trick >= 0:
		t_ += delta
		_trick()
		if t_ > DAUER - 0.6:
			trick = -1
			axt.visible = true
			axt.position = KLINGE
			axt.rotation = Vector3(-0.5, 0, 0)
			stamm.rotation = Vector3.ZERO
		return
	var f := minf(1.0, delta * 5.0)
	# übt an der Strohpuppe: er trifft sie nie
	haut += delta
	haut_t -= delta
	var nah := naechster(9.0)
	if haut_t <= 0.0 and nah == Vector3.INF:
		haut_t = randf_range(4.0, 7.0)
		haut = 0.0
	var hol := smoothstep(0.0, 0.7, haut) * (1.0 - smoothstep(0.7, 0.85, haut))
	var zu := smoothstep(0.7, 0.85, haut) * (1.0 - smoothstep(1.3, 2.0, haut))
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.35 + 1.5 * hol - 0.5 * zu, -0.35 + (0.9 if haut < 2.0 else 0.0), 0), minf(1.0, delta * 14.0))
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.9 + 0.05 * sin(p), 0.5, 0), f)
	puppe.rotation.z = 0.0 if haut > 2.0 else 0.12 * sin(haut * 16.0) * zu
	stamm.rotation.y = lerp_angle(stamm.rotation.y, 0.5 if haut < 2.0 else clampf(atan2(-nah.x, -nah.z), -0.7, 0.7) if nah != Vector3.INF else 0.0, f)
	for i in 2:
		brauen[i].rotation.z = (0.3 if i == 0 else -0.3) * (1.0 if haut < 1.0 else 0.2 * sin(p * 0.7))
	if haut > 0.7 and haut < 0.7 + delta * 1.5:
		ton("wusch", PUPPE, -4.0, 0.8)
	plauder -= delta
	if plauder < 0.0 and nah != Vector3.INF:
		plauder = randf_range(9.0, 14.0)
		_rede(HALLO[randi() % HALLO.size()], 4.5)


func _trick() -> void:
	stamm.rotation.y = lerp_angle(stamm.rotation.y, 0.0, 0.15)
	var hol := smoothstep(1.2, 2.6, t_)
	var hieb := smoothstep(2.9, 3.05, t_)
	var zur := smoothstep(5.2, 6.4, t_)
	for i in 2:
		brauen[i].rotation.z = (0.45 if i == 0 else -0.45) * (1.0 - zur)
	match trick:
		0:   # er haut daneben und dreht sich einmal um sich selbst
			arm_r.rotation = Vector3(-0.35 + 1.9 * hol * (1.0 - hieb) - 0.3 * hieb, -0.35 - 1.2 * hieb * (1.0 - zur), 0)
			stamm.rotation.y = TAU * smoothstep(2.95, 4.2, t_) if t_ < 4.2 else 0.0
			if _bei(2.95):
				ton("schwung", HIER, 2.0, 0.8)
			if _bei(4.2):
				ton("ei_wehwah", Vector3.ZERO, -3.0)
				_laub_regen()
		1:   # in die eigene Wurzel, die Axt steckt fest, er zerrt
			arm_r.rotation = Vector3(-0.35 + 1.7 * hol * (1.0 - hieb) - 0.85 * hieb * (1.0 - zur), -0.35, 0)
			if _bei(3.05):
				ton("chop", Vector3(0.6, 0, -1.2), 3.0, 0.8)
				ton("st_ohh", Vector3(0, 3, 0), 2.0, 0.9)
				main.chips(wo(Vector3(0.6, 0.6, -1.3)), Color(0.9, 0.75, 0.5), 12)
			stamm.rotation.z = 0.06 * sin(t_ * 30.0) * hieb * (1.0 - zur)
		2:   # Wirbel: die Axt fliegt im hohen Bogen davon und kommt von hinten zurück auf seinen Kopf
			arm_r.rotation = Vector3(-0.35 + 0.5 * hol, -0.35 + t_ * 7.0 * hol * (1.0 - hieb), 0)
			if t_ > 3.0 and t_ < 7.2:
				var u := (t_ - 3.0) / 4.2
				var q := Vector3(0.6 + sin(u * PI) * 7.0, 2.6 + sin(u * PI) * 7.5 + 3.2 * u, -2.0 + 2.4 * u)
				axt.global_position = wo(q)
				axt.rotation = Vector3(u * 40.0, 0, 0)
			if _bei(3.0):
				ton("huiii", HIER, 0.0, 0.9)
			if _bei(4.8):
				ton("pfiff", Vector3(0, 6, 0), -4.0, 0.7)
			if _bei(7.2):
				axt.position = KLINGE
				axt.rotation = Vector3(-0.5, 0, 0)
				ton("klopf", Vector3(0, 5, 0), 5.0, 0.6)
				pop(krone, 0.3)
				_laub_regen()
		3:   # mit dem Stiel kitzeln
			axt.rotation = Vector3(-0.5 + PI * hol * (1.0 - zur), 0, 0)
			arm_r.rotation = Vector3(-0.35 - 0.35 * hol + 0.1 * sin(t_ * 14.0) * hieb * (1.0 - zur), -0.35 + 0.12 * sin(t_ * 17.0) * hieb * (1.0 - zur), 0)
			for k in 5:
				if _bei(3.1 + 0.42 * k):
					ton("st_kicher", HIER, -2.0, 1.1 + 0.05 * k)
					if wer == main._my_id():
						hopp(2.2)
		4:   # Luft holen, pusten: der Mensch fällt ins Laub
			var luft := hol * (1.0 - hieb)
			stamm.rotation.x = 0.13 * luft - 0.16 * hieb * (1.0 - zur)
			stamm.scale = Vector3(1.0 + 0.16 * luft, 1.0 + 0.03 * luft, 1.0 + 0.16 * luft)
			mund.scale = Vector3(0.6, 0.7, 1.0) if hieb > 0.0 and t_ < 4.2 else mund.scale
			if _bei(1.3):
				ton("z_wind", Vector3(0, 3, 0), 2.0, 1.5)
			if _bei(2.95):
				ton("z_wind", Vector3(0, 3, 0), 6.0, 0.8)
				ton("wusch", HIER, 2.0, 0.7)
				if wer == main._my_id():
					var weg := (LAUB - ich_hier()) * Vector3(1, 0, 1)
					hopp(6.0, weg * 2.4)
				_blaetter(HIER, 10)
			if _bei(3.9):
				ton("raschel", LAUB, 5.0)
				ton("plumps", LAUB, 0.0, 1.2)
				pop(laub, 0.45, 0.8)
				_blaetter(LAUB, 24)
			if _bei(4.1):
				main.confetti_at(wo(Vector3(0, 6.5, -0.5)))
				ton("fanfare", Vector3.ZERO, -4.0)
				_tafel()
	if _bei(5.3 if trick != 2 else 7.5):
		var n := int(get_meta("n", 0))
		_rede(TRICKS[trick][1] if trick < 4 or n < TRICKS.size() else NOCHMAL[n % NOCHMAL.size()], 3.6)
		if trick == 4:
			_tafel()


func _laub_regen() -> void:
	_blaetter(Vector3(0, 4.5, -1), 14)


func _blaetter(p: Vector3, n: int) -> void:
	main.chips(wo(p + Vector3(0, 0.8, 0)), Color(0.85, 0.5, 0.15), n)
	main.chips(wo(p + Vector3(0, 1.0, 0)), Color(0.5, 0.72, 0.25), n / 2)


func target(p: Vector3) -> Array:
	if drin == null or trick >= 0 or main._flat(p).distance_to(main._flat(wo(HIER))) > 4.5:
		return []
	return ["axtbaum", 0] if fk.schaut(wo(Vector3(0, 2.2, -0.3)), 7.0, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Hinstellen und fällen lassen"


func use(_t: Array) -> void:
	will(0)


func probe() -> Array:
	var f := []
	for i in 9:
		ruhe_t = 0.0
		tat(1, 0)
		tat(1, 0)   # er ist noch beschäftigt: zählt nicht
		if x("n") != i + 1:
			f.append("axtbaum: Versuch %d zählt %d" % [i, x("n")])
	if x("m") != 3 or fk.heute_n(1, "fern_axtbaum") != 1:
		f.append("axtbaum: %d Menschen, Lohn %d" % [x("m"), fk.heute_n(1, "fern_axtbaum")])
	for k in 5:
		fx("trick", [k, 1, k, 1])
		while trick >= 0:
			bild(0.1)
	if not axt.position.is_equal_approx(KLINGE):
		f.append("axtbaum: Axt ist weg")
	return f


func bilder() -> Array:
	var spiel := func(k: int, sek: float):
		melde("trick", [k, 1, k, 1])
		await get_tree().create_timer(sek).timeout
	return [["axtbaum", Vector3(1.6, 0, -8.6), Vector3(-0.3, 1.0, 0), 0.45, Callable(), 0.12],
		["axtbaum_steckt", Vector3(1.8, 0, -6.6), Vector3(0, 0.6, 0), 0.45, spiel.bind(1, 3.6), 0.16],
		["axtbaum_faellt", Vector3(-2.2, 0, -8.0), Vector3(0.8, 0.8, -1), 0.45, spiel.bind(4, 4.0), 0.12]]
