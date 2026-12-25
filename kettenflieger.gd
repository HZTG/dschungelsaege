extends "res://waldwunsch.gd"
## vv-kauf, Zone 19: der Pilz-Kettenflieger. Unter dem Hut eines Riesen-Pilzes hängen acht Sitze an Ketten. [E] schiebt an, je mehr Freunde
## schieben, desto schneller dreht er sich und desto weiter fliegen die Sitze nach außen. Zugaben: Gläser voller Glühwürmchen und eine
## Kapelle aus drei kleinen Pilzen, die im Takt trommelt.

const HUT := 6.6             # wie art/waldwunsch.py
const HAKEN := 4.1
const KETTE := 3.6
const SCHNELL := 1.15
const SCHUB := 0.13
const AUS := 24.0
## Eigene kleine Melodie: Halbtöne über dem tiefsten Ton, -1 = Pause. Vier Schläge je Takt
const MELODIE := [0, -1, 7, -1, 10, 7, 12, -1, 0, -1, 5, 7, 10, -1, 7, -1, 3, -1, 7, -1, 12, 10, 15, -1, 14, 12, 10, 7, 5, 3, 0, -1]

var winkel := 0.0
var tempo := 0.0
var weg := 0.0
var note := -1
var hut: Node3D
var sitze: Array = []
var pilze: Array = []


func _init() -> void:
	wer = "kettenflieger"
	z = -17
	ab = 19
	plaetze = 8
	titel = "Pilz-Kettenflieger"
	icon = "ww_flieger"


func _ort() -> void:
	ding("PilzMast")
	hut = ding("PilzHut", Vector3(0, HUT, 0))
	sitze = []
	pilze = []
	rohr(1.7, 6.0)
	for i in plaetze:
		sitze.append(ding("Kettensitz"))
	laterne(Vector3(0, 5.4, -1.6), 10.0)
	if hat("gluehglas"):
		for w in [60.0, 135.0, 225.0, 300.0]:
			ding("Gluehglas", P(w, 8.4))
			rohr(0.6, 2.0, P(w, 8.4))
			var l := OmniLight3D.new()
			l.light_color = Color(0.8, 1.0, 0.45)
			l.light_energy = 1.4
			l.omni_range = 6.0
			l.position = P(w, 8.0, 1.6)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 40.0
			node.add_child(l)
			var q := partikel(P(w, 8.4, 2.0), Color(0.85, 1.0, 0.45), 10, 3.0, Vector3(0, 0.35, 0), 0.7, 0.06)
			q.spread = 80.0
			q.emitting = true
	if hat("pilz_kapelle"):
		for w in [-34.0, 0.0, 34.0]:
			pilze.append(ding("PilzMusiker", P(w, 2.75), deg_to_rad(-w)))
	_stellen()


func neigung() -> float:
	return 1.02 * smoothstep(0.0, 1.0, tempo)


## Sitz i: Ursprung am Haken, hängt schräg nach außen, schaut in Fahrt-Richtung
func haken(i: int) -> Transform3D:
	var w := deg_to_rad(i * 45.0) + winkel
	var b := Basis(Vector3.UP, atan2(-cos(w), -sin(w))) * Basis(Vector3.BACK, -neigung())
	return Transform3D(b, Vector3(sin(w) * HAKEN, HUT - 0.6, -cos(w) * HAKEN))


func sitz(i: int) -> Vector3:
	return haken(i) * Vector3(0, -KETTE - 0.36, 0.05)


func sitz_dreh(i: int) -> Basis:
	return haken(i).basis


func ausstieg(i: int) -> Vector3:
	var p := sitz(i) * Vector3(1, 0, 1)
	return p.normalized() * 8.8 + Vector3(0, 0.3, 0)


func lauf(delta: float) -> void:
	tempo = maxf(0.0, tempo - delta / AUS)
	var dreh := SCHNELL * tempo * delta
	winkel = fposmod(winkel + dreh, TAU)
	weg += dreh
	if sp().fahrt_z == z and main.local_player and not main.local_player.mob:
		main.local_player.yaw -= dreh


func _nah(_delta: float) -> void:
	_stellen()
	var n := int(weg / 0.2)
	if n == note:
		return
	note = n
	if tempo < 0.05:
		return
	var h: int = MELODIE[n % MELODIE.size()]
	if h >= 0:
		ton("z_kling", Vector3(0, 6, 0), -8.0, 0.7 * pow(2.0, h / 12.0), true)
	if not pilze.is_empty() and n % 2 == 0:
		ton("conga" if n % 8 else "holzblock", P(0, 2.7, 0.6), -7.0, 1.0 if n % 4 else 0.8, true)


func _stellen() -> void:
	hut.rotation.y = -winkel
	for i in sitze.size():
		sitze[i].transform = haken(i)
	for i in pilze.size():
		pilze[i].scale.y = 1.0 + (0.12 * absf(sin(weg / 0.2 * PI / 2.0 + i)) if tempo > 0.05 else 0.015 * sin(uhr * 2.0 + i))


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "schub" and frisch(s, 450):
		fx.rpc("schub", [minf(1.0, tempo + SCHUB)])


func passiert(was: String, d: Array) -> void:
	if was == "schub":
		if tempo < 0.05:
			ton("klingel", Vector3(0, 4, 0), -4.0, 0.9)
		tempo = float(d[0])
		ton("schwung", Vector3(0, 3, 0), -7.0, 0.7 + 0.4 * tempo)


func stand() -> Array:
	return [winkel, tempo]


func setze(d: Array) -> void:
	tempo = float(d[1])
	var w := wrapf(float(d[0]) - winkel, -PI, PI)
	winkel = fposmod(winkel + (w if absf(w) > 0.6 else w * 0.3), TAU)


func target(_p: Vector3) -> Array:
	if not steht():
		return []
	if tempo < 0.2:
		var i := _platz_im_blick(5.5, 0.8)
		if i >= 0:
			return ["rein", i]
	return ["schub"] if fk.schaut(node.global_position + Vector3(0, 1.6, 0), 9.5, 0.6) else []


func fahrt_target() -> Array:
	return ["schub"]


func prompt(p: Array) -> String:
	if p[0] == "rein":
		return "[E] In den Sitz klettern"
	return "[E] Schwung geben. Springen: absteigen" if gaeste.has(main._my_id()) else "[E] Kettenflieger anschieben"


func _pruef() -> Array:
	var f := []
	tempo = 0.0
	_hin()
	_druecken("schub", 12)
	if not is_equal_approx(tempo, 1.0) or sitz(0).y < 3.0 or Vector2(sitz(0).x, sitz(0).z).length() > radius() - 1.0:
		f.append("flieger Tempo %.2f Sitz %s" % [tempo, sitz(0)])
	if _sprung(0, AUS + 2.0) > 0.4 or tempo > 0.0:
		f.append("flieger springt oder hält nicht an")
	req("raus", 0)
	return f


func posen() -> void:
	bild("kettenflieger", Vector3(1.5, 0.3, -14.0), Vector3(0, 4.4, 0), 0.12, func():
		tempo = 1.0
		freunde([0, 1, 3, 7]))
	bild("kettenflieger_nacht", Vector3(-3.0, 0.3, -13.5), Vector3(0, 4.0, 0), 0.08, func():
		tempo = 0.6, 0.95)
	bild("kettenflieger_drauf", Vector3(6.0, 0.3, -8.0), Vector3(0, 1.8, 0), 0.0, func():
		tempo = 0.9
		_setz_mich(1, -0.15))
