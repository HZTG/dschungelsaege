extends "res://fernort.gd"
## Runde 216, Zone 15: Karla, eine Riesin, strickt mit zwei Baumstämmen. Ihre Wolle kullert ständig weg. Man rollt das Knäuel (größer als man selbst)
## zurück, dann strickt sie einen neuen Streifen. Acht Streifen sind eine Riesensocke. Für wen? Für den Riesen in Zone 13, der hat immer kalte Zehen:
## Nach acht Knäueln trägt er die erste Socke, nach sechzehn die zweite (spaet_riese.gd). Drei Knäuel am Camp-Tag, dann schlafen ihr die Finger ein.
## Der Host zählt. Stand: prog.fern.karla {n: Knäuel, d: Tag, t: heute}

const PLATZ := AABB(Vector3(-6.0, 0, -6.4), Vector3(12.0, 10.5, 10.6))
const SCHUB := 5              # so oft drücken, bis das Knäuel bei ihr ist
const STREIFEN := 8
const AM_TAG := 3
const STRICK := 7.0           # Sekunden, so lange klappern die Nadeln
const R := 1.05
const FUSS := Vector3(0, 0, -3.3)
const PLAUSCH := ["Eins rechts, eins links, eins fallen lassen. Hoppla.", "Früher habe ich mit Zahnstochern gestrickt. Ihr nennt sie Telefonmasten.", "Der Wald ist so praktisch. Überall Stricknadeln!",
	"Psst. Es soll eine Überraschung werden. Er hat Schuhgröße dreihundert.", "Oh, ein Holzfäller! Fällst du mir mal eine dünnere Nadel?", "Setz dich ruhig, Kind. Nicht auf den Igel! Ach, das ist ja ein Bär."]
const DANKE := ["Danke, Kleines! Die Wolle ist heute wieder wild.", "Da ist sie ja! Sie wollte sicher zum Bach.", "So ein starker kleiner Mensch!", "Prima. Jetzt nicht reden, ich zähle Maschen."]
const MUEDE := "Meine Finger schlafen schon. Hörst du sie schnarchen? Komm nach der nächsten Nacht im Camp wieder."
const FERTIG := ["Fertig! Eine Socke für den Riesen in Zone 13. Er liegt immer ohne Socken im Tal. Geh mal gucken!", "Die zweite! Jetzt hat er zwei warme Füße. Und ich habe endlich Ruhe vor dem Zähneklappern."]

var rumpf: Node3D
var kopf: Node3D
var arme: Array = []
var nadeln: Array = []
var wolle: MeshInstance3D
var socke: MeshInstance3D
var faden: MeshInstance3D
var schub := 0
var roll_von := Vector3.ZERO
var roll_t := 9.0
var strick_t := 99.0
var rede := 0.0
var plauder := 5.0
var klapper := 0.0
var ruhe_t := 0.0             # Host


func _init() -> void:
	_fern("karla", 15, 7.0, "Karla mit dem Strickzeug", "Lumi: Klapp, klack, klapp, klack. Das klingt wie Stricknadeln. Sehr, sehr große Stricknadeln.")


func tag() -> int:
	return int(main.draussen.klima.tage()) + 1


func heute() -> int:
	return x("t") if x("d") == tag() else 0


func _seite(n: int) -> Vector3:
	return [Vector3(4.6, 0, -5.0), Vector3(-4.7, 0, -4.6), Vector3(5.6, 0, -1.2), Vector3(-5.7, 0, -0.8)][n % 4]


func _wolle_ort(n: int, k: int) -> Vector3:
	var u := float(k) / SCHUB
	var a := _seite(n)
	var q := a.lerp(FUSS, u)
	var quer := (FUSS - a).cross(Vector3.UP).normalized()
	return q + quer * (0.55 * (1 if k % 2 == 0 else -1) if k > 0 and k < SCHUB else 0.0) + Vector3(0, R, 0)


func wartet() -> bool:
	return x("n") > 0 and x("n") < STREIFEN * 2


func aufbau() -> void:
	arme = []
	nadeln = []
	bau("ka_rock", Vector3(0, 0, 1.4))
	rumpf = gelenk(Vector3(0, 3.75, 2.3))
	bau("ka_rumpf", Vector3.ZERO, rumpf)
	kopf = gelenk(Vector3(0, 2.75, -0.05), rumpf)
	bau("ka_kopf", Vector3.ZERO, kopf)
	for s in [-1.0, 1.0]:
		var a := gelenk(Vector3(1.15 * s, 2.15, 0), rumpf)
		a.rotation = Vector3(0.12, 0.42 * s, 0.1 * s)
		bau("ka_arm", Vector3.ZERO, a)
		arme.append(a)
		var nd := gelenk(Vector3(0, -0.85, -2.05), a)
		nd.rotation = Vector3(0.35, -0.3 * s, 0.62 * s)
		bau("ka_nadel", Vector3(0, 0.5, 0), nd)
		nadeln.append(nd)
	socke = bau("ka_socke_8", Vector3(0, 4.55, -0.55), null, 0.62)
	socke.rotation.y = 0.7
	faden = bau("ka_wolle_0", Vector3.ZERO, null, 0.02)
	faden.visible = false
	wolle = bau("ka_wolle_0", _wolle_ort(x("n"), schub), null, R)
	saeule(2.5, 4.0, Vector3(0, 0, 2.4))
	saeule(1.3, 1.2, Vector3(0, 0, -0.6))
	_stellen()


## Socke und Knäuel in der richtigen Farbe
func _stellen() -> void:
	var n := x("n")
	var k := n % STREIFEN
	socke.visible = k > 0
	if k > 0:
		socke.mesh = MODELLE216.netz("ka_socke_%d" % k)
	wolle.mesh = MODELLE216.netz("ka_wolle_%d" % k)
	wolle.position = _wolle_ort(n, schub)
	wolle.visible = strick_t > STRICK


func host(delta: float) -> void:
	ruhe_t = maxf(0.0, ruhe_t - delta)


func tat(s: int, _i: int) -> void:
	if ruhe_t > 0.0:
		return
	if heute() >= AM_TAG:
		ruhe_t = 3.0
		melde("muede")
		return
	if main._player(s) == null or main._flat(main._player(s).global_position).distance_to(main._flat(wo(_wolle_ort(x("n"), schub)))) > 5.0:
		return
	schub += 1
	ruhe_t = 0.35
	if schub < SCHUB:
		melde("rollt", [schub])
		return
	schub = 0
	ruhe_t = STRICK + 0.5
	var t := heute() + 1
	merke("d", tag())
	merke("t", t)
	merke("n", x("n") + 1)
	melde("strickt", [x("n")])
	lohn(leute(radius + 6.0), "harz", 2, "Karla steckt dir etwas zu, das sie zwischen den Maschen gefunden hat.")
	if x("n") == STREIFEN or x("n") == STREIFEN * 2:
		main._send_team(0, "Karla hat eine Riesensocke fertig! Seht mal nach dem schlafenden Riesen in Zone 13." if x("n") == STREIFEN else "Karla hat auch die zweite Socke fertig! Der Riese in Zone 13 hat jetzt warme Füße.")


func fx(was: String, d: Array) -> void:
	match was:
		"rollt":
			roll_von = wolle.position
			schub = int(d[0])
			roll_t = 0.0
			ton("stoff", wolle.position, 2.0, 0.7)
			ton("schwung", wolle.position, -6.0, 1.2)
		"strickt":
			schub = 0
			strick_t = 0.0
			roll_von = wolle.position
			_rede(DANKE[int(d[0]) % DANKE.size()], 3.4)
			ton("plumps", FUSS, 0.0, 0.8)
			spaeter(STRICK, func():
				_stellen()
				pop(socke if socke.visible else wolle, 0.3)
				ton("perfekt", Vector3(0, 4, 0), 0.0)
				main.chips(wo(Vector3(0, 4.0, -0.8)), B_FARBE[(int(d[0]) - 1) % STREIFEN], 22)
				if int(d[0]) % STREIFEN == 0:
					_rede(FERTIG[1 if int(d[0]) >= STREIFEN * 2 else 0], 7.0)
					ton("fanfare", Vector3.ZERO, -2.0)
					main.confetti_at(wo(Vector3(0, 6.0, -1.5)))
				else:
					_rede(tr("Streifen %d von %d. Und jetzt ist die Wolle schon wieder weg!") % [int(d[0]) % STREIFEN, STREIFEN], 4.0))
		"muede":
			_rede(MUEDE, 5.0)


static var B_FARBE: Array = MODELLE216.WOLLE.map(func(h): return Color(h))


func _rede(text: String, sek: float) -> void:
	sagen(text, Vector3(0, 10.4, 1.4), sek)
	rede = sek
	ton("br_oma", Vector3(0, 7, 0), 2.0, 0.6)


func bild(delta: float) -> void:
	strick_t += delta
	roll_t += delta
	rede = maxf(0.0, rede - delta)
	var p := uhr
	var fleissig := strick_t < STRICK
	var tempo := 9.0 if fleissig else 1.6
	rumpf.scale = Vector3.ONE * (1.0 + 0.012 * sin(p * 1.4))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		arme[i].rotation.x = 0.12 + (0.09 if fleissig else 0.035) * sin(p * tempo + i * PI)
		nadeln[i].rotation.z = 0.62 * s + (0.13 if fleissig else 0.03) * sin(p * tempo * 1.0 + i * 2.0)
	klapper -= delta
	if klapper <= 0.0:
		klapper = TAU / tempo * 0.5
		ton("holzblock", Vector3(0, 5, -0.6), -3.0 if fleissig else -11.0, randf_range(0.5, 0.62))
	var nah := naechster(12.0)
	var soll := Vector2(0.12, 0.0)   # schaut aufs Strickzeug
	if nah != Vector3.INF and not fleissig:
		soll = Vector2(0.22, clampf(atan2(-nah.x, -(nah.z - 2.3)), -0.8, 0.8))
	kopf.rotation.x = lerpf(kopf.rotation.x, -soll.x - 0.12 + (0.05 * sin(p * 12.0) if rede > 0.0 else 0.0), minf(1.0, delta * 5.0))
	kopf.rotation.y = lerp_angle(kopf.rotation.y, soll.y, minf(1.0, delta * 3.0))
	socke.rotation.z = 0.05 * sin(p * 1.7)
	if fleissig:   # das Knäuel hüpft in ihren Schoß und wird kleiner
		var u := clampf(strick_t / 0.9, 0.0, 1.0)
		wolle.visible = strick_t < STRICK - 0.3
		wolle.position = roll_von.lerp(Vector3(0, 4.2, 0.0), u) + Vector3(0, sin(u * PI) * 2.2, 0)
		wolle.scale = Vector3.ONE * R * (1.0 - 0.75 * smoothstep(0.9, STRICK, strick_t)) * lerpf(1.0, 0.8, u)
		wolle.rotation.x += delta * 6.0
	else:
		var u := smoothstep(0.0, 0.7, roll_t)
		var nach := _wolle_ort(x("n"), schub)
		if roll_t < 0.75:
			var ri := nach - roll_von
			wolle.position = roll_von.lerp(nach, u) + Vector3(0, 0.18 * sin(u * PI * 2.0) * (1.0 if u < 0.5 else 0.0), 0)
			if ri.length() > 0.1:
				wolle.rotate(ri.cross(Vector3.DOWN).normalized(), delta * ri.length() / R * 1.4)
		else:
			wolle.position = nach
		wolle.scale = Vector3.ONE * R
	plauder -= delta
	if plauder < 0.0 and nah != Vector3.INF and rede <= 0.0 and not fleissig:
		plauder = randf_range(10.0, 16.0)
		_rede(PLAUSCH[randi() % PLAUSCH.size()], 4.6)


func target(p: Vector3) -> Array:
	if drin == null or strick_t < STRICK or roll_t < 0.3:
		return []
	var w := wo(_wolle_ort(x("n"), schub))
	return ["karla", 0] if main._flat(p).distance_to(main._flat(w)) < 4.0 and fk.schaut(w, 4.0, 0.72) else []


func prompt(_t: Array) -> String:
	return "[E] Das Wollknäuel zu Karla rollen"


func use(_t: Array) -> void:
	will(0)


func probe() -> Array:
	var f := []
	var tage_da := AM_TAG
	for i in AM_TAG + 1:
		for k in SCHUB:
			ruhe_t = 0.0
			main.local_player.global_position = wo(_wolle_ort(x("n"), schub))
			tat(1, 0)
	if x("n") != tage_da or heute() != AM_TAG:
		f.append("karla: %d Knäuel, heute %d" % [x("n"), heute()])
	merke("n", STREIFEN - 1)
	merke("t", 0)
	for k in SCHUB:
		ruhe_t = 0.0
		main.local_player.global_position = wo(_wolle_ort(x("n"), schub))
		tat(1, 0)
	if x("n") != STREIFEN:
		f.append("karla: Socke nicht fertig")
	strick_t = 99.0
	for k in 9:
		merke("n", k)
		_stellen()
		bild(0.1)
	return f


func bilder() -> Array:
	return [["karla", Vector3(1.5, 0, -12.5), Vector3(0, 3.0, 0), 0.45, func():
			merke("n", 5)
			_stellen(), 0.16],
		["karla_nah", Vector3(3.6, 0, -8.2), Vector3(0.5, 1.6, 0), 0.45, func():
			merke("n", 6)
			strick_t = 99.0
			_stellen(), 0.24]]
