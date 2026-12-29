extends "res://fern216.gd"
## Update 216, Zone 5: das schnarchende Windrad. Es schläft mit Zipfelmütze, und alles steht still. Dreimal kitzeln, dann wacht es auf, die Flügel sausen
## los und pusten jeden, der davor steht, sanft in die Luft. Nach einer Weile gähnt es und schläft wieder ein.
## Stand: prog.fern.windrad {n: wie oft geweckt}

const PLATZ := AABB(Vector3(-2.2, 0, -2.2), Vector3(4.4, 9.8, 4.4))
const ACHSE := Vector3(0, 6.9, -1.75)
const WIND := Vector3(0, 0, -5.4)   # hier hebt es einen hoch
const WACH_S := 55.0
const KITZEL := ["Hihi ... noch fünf Minuten ...", "Nicht am Bauch! Hihihi ...", "HUAAAH! Wer? Was? Wind? Ja! WIND!"]
const TRAUM := ["Krrr ... pschüüü ...", "Krrr ... noch ein Kuchen ...", "Krrr ... ich bin ein Schiff ...", "Krrr ... nicht wieder Pusteblume ..."]
const MUEDE := ["Uuuaaah ... nur kurz ... die Augen ...", "Drehen macht so ... schwindel ... krrr ..."]

var rad: Node3D
var muetze: Node3D
var zu_: Array = []
var auf_: Array = []
var turm: Node3D
var wach := 0.0
var kitz := 0
var tempo := 0.0
var traum_t := 3.0
var heb_t := 0.0


func _init() -> void:
	_neu("windrad", 5, 3.6, "Schnarchendes Windrad", "Lumi: Hört ihr das Schnarchen? Das kommt von oben. Und es hat Flügel.", "wind")


func aufbau() -> void:
	turm = gelenk(Vector3.ZERO)
	fern("WindTurm", Vector3.ZERO, turm)
	saeule(1.75, 7.0)
	rad = gelenk(ACHSE, turm)
	fern("WindFluegel", Vector3.ZERO, rad)
	muetze = gelenk(Vector3(0, 7.8, 0), turm)
	fern("WindMuetze", Vector3.ZERO, muetze, 1.25)
	zu_ = []
	auf_ = []
	for s in [-1.0, 1.0]:
		zu_.append(fern("AugeZu", Vector3(s * 0.6, 4.6, -1.62), turm, 1.2))
		var a := aus(GO, "StrAuge", Vector3(s * 0.6, 4.6, -1.35), turm, 1.35)
		aus(GO, "StrPupille", Vector3(0, 0, 0), a, 1.0)
		auf_.append(a)
	_auge()


func _auge() -> void:
	for i in 2:
		zu_[i].visible = wach <= 0.0
		auf_[i].visible = wach > 0.0
	muetze.visible = wach <= 0.0


func fuer_neue(id: int) -> void:
	if wach > 0.0:
		stand_an.rpc_id(id, wach)


@rpc("authority", "reliable")
func stand_an(w: float) -> void:
	wach = w
	if drin:
		_auge()


func tat(s: int, _i: int) -> void:
	if wach > 0.0 or not bei(s, Vector3.ZERO, 5.5):
		return
	kitz += 1
	melde("kitzel", [kitz])
	if kitz >= 3:
		kitz = 0
		merke("n", x("n") + 1)
		wach_an.rpc()
		lohn(leute(14.0), "melone", 1, "Das Windrad pustet dir zum Dank eine Melone zu.")


@rpc("authority", "call_local", "reliable")
func wach_an() -> void:
	wach = WACH_S


func bild(delta: float) -> void:
	var war := wach
	wach = maxf(0.0, wach - delta)
	if war > 0.0 and wach <= 0.0:
		_auge()
		sagen(MUEDE.pick_random(), Vector3(0, 5.2, -3.2), 3.0)
		ton("sz_schnarch", Vector3(0, 5, -1), 0.0, 0.7)
	elif war == WACH_S and wach > 0.0:
		_auge()
	var an := clampf(wach * 0.25, 0.0, 1.0)
	tempo = move_toward(tempo, 7.0 * an, delta * 3.0)
	rad.rotation.z += tempo * delta
	turm.rotation.z = 0.02 * sin(uhr * 9.0) * an
	turm.scale.y = 1.0 + (0.025 * sin(uhr * 1.9) if an == 0.0 else 0.0)
	muetze.rotation.z = 0.12 * sin(uhr * 1.9 + 0.6)
	if an == 0.0:
		rad.rotation.z += 0.05 * cos(uhr * 1.9) * delta   # beim Atmen wippen die Flügel
		traum_t -= delta
		if traum_t < 0.0:
			traum_t = 5.5
			var h := naechster(26.0)
			if h != Vector3.INF and _blase_t <= 0.0:
				sagen(TRAUM.pick_random(), Vector3(0, 5.4, -3.2), 2.8)
				ton("sz_schnarch", Vector3(0, 5, -1), -4.0, 0.75)
		return
	if fposmod(uhr, 0.55) < delta:
		ton("wusch", ACHSE, -8.0, 0.7)
		spritz(WIND + Vector3(randf_range(-1.0, 1.0), 0.3, randf_range(-1.0, 1.0)), Color(0.95, 0.98, 1.0), 4)
	var lp = main.local_player
	var l := ich_hier()
	if tempo > 4.0 and Vector2(l.x - WIND.x, l.z - WIND.z).length() < 2.0 and lp.ride_t < 0.0:   # der Wind trägt: ganz sacht hinauf, oben wippt man
		lp.velocity.y = move_toward(lp.velocity.y, clampf((4.6 + 0.7 * sin(uhr * 1.6) - l.y) * 2.2, -3.0, 5.0), delta * 40.0)
		heb_t += delta
		if heb_t > 0.9:
			heb_t = -6.0
			ton("huiii", WIND, -2.0)


func fx(was: String, d: Array) -> void:
	if was != "kitzel":
		return
	var n := clampi(int(d[0]), 1, 3)
	sagen(KITZEL[n - 1], Vector3(0, 5.4, -3.2), 3.0)
	pop(turm, 0.05 * n)
	ton("kicher", Vector3(0, 3, -1), 0.0, 0.7)
	if n == 3:
		ton("fanfare", ACHSE, -3.0, 0.9)
		var m := fern("WindMuetze", Vector3(0, 7.8, 0), null, 1.25)   # die Mütze fliegt weg und kommt zum Schlafen wieder
		var tw := m.create_tween()
		tw.tween_property(m, "position", Vector3(5, 11, -6), 1.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(m, "rotation", Vector3(4, 5, 7), 1.2)
		tw.tween_property(m, "position", Vector3(6, 0.2, -7), 1.6).set_ease(Tween.EASE_IN)
		tw.tween_interval(3.0)
		tw.tween_callback(m.queue_free)
		spaeter(3.2, func(): sagen("Stell dich vor mich! Ich puste dich hoch!", Vector3(0, 5.4, -3.2), 3.5))


func target(p: Vector3) -> Array:
	if drin == null or wach > 0.0 or main._flat(p).distance_to(node.position) > 5.4 or not fk.schaut(wo(Vector3(0, 1.6, -1.0)), 5.2, 0.6):
		return []
	return ["wind"]


func prompt(_t: Array) -> String:
	return "[E] Das Windrad kitzeln"


func use(_t: Array) -> void:
	will()


func probe() -> Array:
	var f := []
	for i in 3:
		tat(1, 0)
	bild(0.1)
	if x("n") != 1 or wach <= 0.0:
		f.append("windrad: wacht nicht auf")
	main.local_player.global_position = wo(WIND + Vector3(0, 0.2, 0))
	for i in 40:
		bild(0.1)
	if main.local_player.velocity.y <= 0.0:
		f.append("windrad: der Wind hebt niemanden")
	bild(WACH_S)
	if wach > 0.0:
		f.append("windrad: schläft nicht ein")
	return f


func bilder() -> Array:
	return [["windrad_schlaf", Vector3(3.2, 0, -10.5), Vector3(0, 0, 0), 0.45, func():
			wach = 0.0
			traum_t = 0.0
			await get_tree().create_timer(1.2).timeout, 0.32],
		["windrad_wach", Vector3(3.6, 0, -10.5), Vector3(0, 0, 0), 0.45, func():
			fx("kitzel", [3])
			wach = WACH_S
			await get_tree().create_timer(2.0).timeout, 0.32]]
