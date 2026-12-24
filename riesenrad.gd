extends "res://waldwunsch.gd"
## vv-kauf, Zone 22: das goldene Riesenrad, höher als die Baumkronen. Acht Gondeln mit je zwei Plätzen. Sitzt jemand darin, dreht es sich
## gemütlich, [E] lässt die eigene Gondel schaukeln und klingelt den anderen zu. Zugaben: bunte Lampen, die nachts blinken, und ein
## Leierkasten mit Affe. Wer mit ihm kurbelt, macht das Rad eine Weile schneller.

const GROSS := 0.93          # das Rad aus art/waldwunsch.py ein wenig kleiner, sonst streift die unterste Gondel das Podest
const NABE := 12.6
const WEIT := 10.4 * GROSS
const RUND := 0.17           # Drehung je Sekunde
const SCHNELL := 0.42
const KURBEL := Vector3(6.4, 0, -6.2)
## Eigene kleine Melodie im Dreiertakt: Halbtöne, -1 = Pause
const MELODIE := [0, 4, 7, 12, 7, 4, 2, 5, 9, 14, 9, 5, 4, 7, 12, 16, 12, 7, 5, 9, 12, 11, 7, 5, 0, 4, 9, 12, 9, 4, 2, 5, 7, 11, 14, 11, 7, 11, 14, 17, 14, 11, 12, 7, 4, 0, -1, -1]

var winkel := 0.0
var tempo := 0.0
var schnell_t := 0.0
var schwung := {}            # Gondel -> Sekunden seit dem Schaukeln
var note := -1
var uhr_note := 0.0
var rad: Node3D
var gondeln: Array = []
var lampen: Array = []
var affe: Node3D
var kurbel: Node3D


func _init() -> void:
	wer = "riesenrad"
	z = -19
	ab = 22
	plaetze = 16
	titel = "Goldenes Riesenrad"
	icon = "ww_rad"


func _ort() -> void:
	ding("RadStuetze")
	rad = ding("Rad", Vector3(0, NABE, 0))
	rad.scale = Vector3(GROSS, GROSS, 1.72)  # breiter, sonst streifen die Speichen die Gondeln
	gondeln = []
	lampen = []
	for i in 8:
		gondeln.append(ding("GondelRot" if i % 2 else "GondelBlau"))
	for s in [-1.0, 1.0]:
		for v in [-2.6, 2.6]:
			kiste(Vector3(1.0, 5.0, 1.0), Vector3(s * 4.6, 2.5, v))
	rohr(3.2, 0.31)
	laterne(Vector3(0, 3.6, -3.4), 10.0)
	if hat("rad_lichter"):
		for i in 2:
			var l := ding("RadLichter", Vector3(0, NABE, 0))
			l.scale = Vector3(GROSS, GROSS, 1.45)
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lampen.append(l)
	affe = null
	if hat("rad_musik"):
		ding("Leierkasten", KURBEL, 0.4)
		kurbel = ding("Leierkurbel", KURBEL + Basis(Vector3.UP, 0.4) * Vector3(0.62, 1.15, 0), 0.4)
		affe = ding("LeierAffe", KURBEL + Basis(Vector3.UP, 0.4) * Vector3(0.2, 0, 1.35), 0.4)
		kiste(Vector3(1.5, 1.5, 2.6), KURBEL + Vector3(0, 0.75, 0.5))
	_stellen()


## Aufhängung der Gondel g
func gondel(g: int) -> Transform3D:
	var w := g * TAU / 8.0 + winkel
	var t0: float = schwung.get(g, 99.0)
	var kipp := 0.03 * sin(uhr * 1.1 + g) * tempo + 0.2 * exp(-t0 * 0.7) * sin(t0 * 3.2)
	return Transform3D(Basis(Vector3.RIGHT, kipp), Vector3(sin(w) * WEIT, NABE + cos(w) * WEIT, 0))


func sitz(i: int) -> Vector3:
	return gondel(i / 2) * Vector3(-0.4 if i % 2 == 0 else 0.4, -2.38, 0.3)


func sitz_dreh(i: int) -> Basis:
	return gondel(i / 2).basis


func ausstieg(i: int) -> Vector3:
	return Vector3(-1.0 + (i % 4) * 0.7, 0.3, -4.4)


func lauf(delta: float) -> void:
	schnell_t = maxf(0.0, schnell_t - delta)
	tempo = move_toward(tempo, 0.0 if gaeste.is_empty() and schnell_t <= 0.0 else 1.0, delta * 0.4)
	winkel = fposmod(winkel + (SCHNELL if schnell_t > 0.0 else RUND) * tempo * delta, TAU)
	for g in schwung:
		schwung[g] += delta


func _nah(delta: float) -> void:
	_stellen()
	if affe and tempo > 0.05:
		uhr_note += delta * (1.5 if schnell_t > 0.0 else 1.0)
		var n := int(uhr_note / 0.24)
		if n != note:
			note = n
			var h: int = MELODIE[n % MELODIE.size()]
			if h >= 0:
				ton("spieluhr", KURBEL + Vector3(0, 1.4, 0), -4.0, 0.75 * pow(2.0, (h - 7) / 12.0), true)


func _stellen() -> void:
	rad.rotation.z = -winkel
	for g in 8:
		gondeln[g].transform = gondel(g)
	var nacht: bool = main.is_night()
	for i in lampen.size():  # zwei Sätze, einer um eine halbe Lampe weiter: so läuft das Licht im Kreis
		lampen[i].rotation.z = -winkel + i * PI / 20.0
		lampen[i].visible = i == 0 and not nacht or nacht and int(uhr * 2.5) % 2 == i
	if affe:
		kurbel.rotation.x = uhr_note * 5.0
		affe.position.y = 0.05 * absf(sin(uhr_note * 5.0))
		affe.rotation.z = 0.05 * sin(uhr_note * 5.0)


## in die Gondel, die gerade am tiefsten hängt
func unten() -> int:
	var best := -1
	for i in plaetze:
		if not i in gaeste.values() and (best < 0 or gondel(i / 2).origin.y < gondel(best / 2).origin.y - 0.01):
			best = i
	return best


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "klingel" and gaeste.has(s) and frisch(s, 700):
		fx.rpc("klingel", [gaeste[s] / 2])
	elif was == "kurbel" and hat("rad_musik") and frisch(s, 700):
		fx.rpc("kurbel", [])


func passiert(was: String, d: Array) -> void:
	if was == "klingel":
		schwung[int(d[0])] = 0.0
		ton("klingel", gondel(int(d[0])).origin, 0.0, 1.0 + 0.06 * int(d[0]))
	elif was == "kurbel":
		schnell_t = 12.0
		ton("ratter", KURBEL + Vector3(0, 1, 0), -8.0, 1.3)
		ton("kicher", KURBEL + Vector3(0, 1, 0), -6.0)


func stand() -> Array:
	return [winkel, schnell_t]


func setze(d: Array) -> void:
	schnell_t = float(d[1])
	var w := wrapf(float(d[0]) - winkel, -PI, PI)
	winkel = fposmod(winkel + (w if absf(w) > 0.3 else w * 0.3), TAU)


func target(_p: Vector3) -> Array:
	if not steht() or gaeste.has(main._my_id()):
		return []
	if affe and fk.schaut(welt(KURBEL + Vector3(0, 1.1, 0)), 3.6, 0.78):
		return ["kurbel"]
	return ["rein", unten()] if unten() >= 0 and fk.schaut(welt(Vector3(0, 1.8, 0)), 7.0, 0.7) else []


func fahrt_target() -> Array:
	return ["klingel"]


func prompt(p: Array) -> String:
	return {"rein": "[E] Ins Riesenrad steigen", "kurbel": "[E] Mitkurbeln, dann dreht es sich schneller", "klingel": "[E] Gondel schaukeln und klingeln. Springen: absteigen"}[p[0]]


func _pruef() -> Array:
	var f := []
	if gondel(4).origin.y - 2.55 < 0.31:
		f.append("riesenrad Gondel streift das Podest")
	_hin()
	var hoch := 0.0
	if _sprung(0, 40.0) > 0.2:
		f.append("riesenrad springt")
	for i in 60:
		_sprung(0, 1.0)
		hoch = maxf(hoch, sitz(0).y)
	if hoch < 18.0:
		f.append("riesenrad nur %.1f hoch" % hoch)
	letzter.clear()
	req("kurbel", 0)
	if schnell_t <= 0.0:
		f.append("riesenrad Kurbel geht nicht")
	_sprung(0, 13.0)
	req("raus", 0)
	_sprung(0, 4.0)
	if tempo > 0.0:
		f.append("riesenrad hält nicht an")
	return f


func posen() -> void:
	bild("riesenrad", Vector3(5.0, 0.3, -16.8), Vector3(0, 10.0, 0), 0.5, func():
		winkel = 0.2)
	bild("riesenrad_nacht", Vector3(-4.0, 0.3, -16.8), Vector3(0, 10.5, 0), 0.5, func():
		winkel = 0.3, 0.95)
	bild("riesenrad_leier", Vector3(8.0, 0.3, -11.0), Vector3(5.2, 1.6, -5.0), 0.05, func():
		freunde([8, 9])
		schnell_t = 9.0)
	bild("riesenrad_oben", Vector3(6.0, 0.3, -8.0), Vector3(0, 1.8, 0), 0.0, func():
		winkel = 0.1
		_setz_mich(0, -0.3))
