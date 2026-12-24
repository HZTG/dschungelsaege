extends RefCounted
## Kokos-Klopfer: steht auf Steam in der Halle, wo sonst die Holz-Banditen stehen (plattform.harmlos). Reine Geschicklichkeit, kein Einsatz.
## [E]: die Kokosnuss saust die Leiter hoch und runter. Noch mal [E], wenn sie oben ist: der Hammer haut zu, und ganz oben läutet die Glocke.
## Netz wie beim Banditen: req_slot(k, -1 - Kraft) hin, slot_spin zurück. So passen beide Fassungen zusammen. PREISE-mal am Camp-Tag gibt es Geld.

const GLB := "res://models/harmlos_klopfer.glb"   # art/harmlos.py
const PREISE := 3
const PREIS := 4.0          # Stämme für die Glocke, sonst weniger
const GLOCKE := 92          # ab dieser Kraft (0..100) läutet sie
const UNTEN := 0.62
const OBEN := 2.24
const ZU_WEIT := 2.6
const HALT := 3.5           # so lange bleibt die Nuss nach dem Schlag stehen

var main: Node
var h: Node3D               # halle.gd
var nuss: Array = []
var glocke: Array = []
var hammer: Array = []
var lauf := -1              # an diesem Klopfer zielt der eigene Spieler
var lauf_t := 0.0
var schlag := {}            # Klopfer -> {t, q, gut, ding}


static func hoehe(k: int, t: float) -> float:
	return 0.5 - 0.5 * cos(t * (3.1 + 0.35 * k))


static func lohn(q: int) -> float:
	return PREIS if q >= GLOCKE else (PREIS * 0.5 if q >= 70 else PREIS * 0.15)


func bauen(i: int, o: Vector3) -> void:
	h._mi("Klopfer%d" % i, o, null, GLB)
	nuss.append(h._mi("Nuss", o + Vector3(0, UNTEN, -0.1), null, GLB))
	glocke.append(h._mi("Glocke", o + Vector3(0, 2.4, -0.12), null, GLB))
	var ham: Node3D = h._mi("Hammer", o + Vector3(-0.72, 0.5, -0.3), null, GLB)
	ham.scale = Vector3.ONE * 0.72
	ham.rotation.z = 0.12
	hammer.append(ham)


## Host: Schlag mit Kraft q (0..100). Gibt [Gewinn, Text] zurück
func host(s: int, q: int) -> Array:
	q = clampi(q, 0, 100)
	var g := 0.0
	if main.funktionen.heute_frei(s, "klopfer", PREISE):
		main.funktionen.heute_plus(s, "klopfer")
		g = main.funktionen.preis(lohn(q))
	return [g, "DING! Volltreffer!" if q >= GLOCKE else ("Fast bis oben!" if q >= 70 else "Zu früh gehauen!")]


func druecken(k: int) -> void:
	if lauf != k:
		lauf = k
		lauf_t = 0.0
		return
	lauf = -1
	h.req_slot.rpc_id(1, k, -1 - roundi(hoehe(k, lauf_t) * 100.0))


func prompt(k: int) -> String:
	if schlag.has(k):
		return "Hau den Hammer!"
	if lauf == k:
		return "[E] Zuschlagen, wenn die Nuss oben ist!"
	var rest: int = PREISE - main.funktionen.heute_n(main._my_id(), "klopfer")
	return "[E] Kokos-Klopfer (heute noch %d Preise)" % rest if rest > 0 else "[E] Kokos-Klopfer, nur zum Spaß"


func treffer(k: int, res: Array, gut: bool) -> void:
	var q: int = int(res[0]) if res.size() > 3 else (100 if gut else 35)   # drei Werte: ein Freund spielt am Holz-Bandit
	schlag[k] = {"t": 0.0, "q": q, "ding": q >= GLOCKE, "bumm": false}


func tick(delta: float) -> void:
	if lauf >= 0:
		lauf_t += delta
		var p: Node3D = main.local_player
		if lauf_t > 20.0 or schlag.has(lauf) or p.global_position.distance_to(h.wpos(Vector3(h.SLOT_X[lauf], 0, h.SLOT_Z - 1.1))) > ZU_WEIT:
			lauf = -1
	for k in nuss.size():
		var y := 0.0
		var s: Dictionary = schlag.get(k, {})
		if not s.is_empty():
			s.t += delta
			var t: float = s.t
			hammer[k].rotation.z = 0.12 - 1.72 * (smoothstep(0.0, 0.14, t) - smoothstep(0.5, 1.0, t))
			if t > 0.14 and not s.bumm:
				s.bumm = true
				main.play_sfx("holzblock", h.wpos(Vector3(h.SLOT_X[k], 0.6, h.SLOT_Z - 0.3)), 0.0, 0.8)
			var auf := clampf((t - 0.14) / 0.45, 0.0, 1.0)
			y = s.q / 100.0 * (1.0 - pow(1.0 - auf, 2.0)) * (1.0 - smoothstep(HALT - 0.6, HALT, t))
			if s.ding and auf >= 1.0:
				s.ding = false
				main.play_sfx("klingel", h.wpos(Vector3(h.SLOT_X[k], 2.4, h.SLOT_Z)), 2.0, 1.2)
			glocke[k].rotation.z = sin(t * 30.0) * 0.5 * exp(-(t - 0.6) * 1.6) if s.q >= GLOCKE and t > 0.6 else 0.0
			if t > HALT:
				schlag.erase(k)
		elif lauf == k:
			y = hoehe(k, lauf_t)
		nuss[k].position.y = lerpf(UNTEN, OBEN, y)
