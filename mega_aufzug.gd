extends Node
## Update 185: der Korb-Aufzug am Mega-Baum. Jede Etage bekommt einen Halt, den das Team baut (Aufgabe "lift").
## Jeder Spieler fährt für sich (spaetzonen.losfahren), der Korb hängt bei allen Rechnern unter dem, der gerade am Seil ist.

const M := preload("res://mega_masse.gd")
const TEMPO := 9.0
const OBEN := 127.0          # hier hängt das Seil

var main: Node
var g: Node
var koerbe: Array = []       # [Korb, Seil]
var von := 0
var nach := 0
var ruhe := 0                # Etage, auf der der leere Korb wartet
var im_korb := {}            # Spieler -> letzte Höhe


## bis zu dieser Etage geht es, -1 = noch keine Winde
func bis() -> int:
	var st: int = g.s()
	if g.gefaellt() or st == 0:
		return -1
	if st >= 6 or st == 5 and g.ph() >= 2:
		return 4
	return st - 2


func halt(k: int) -> Vector3:
	return M.P(M.KORB_W, M.KORB_R, M.ETAGE[k] + 0.1)


func glocke(k: int, hoch: bool) -> Vector3:
	if k == 0:
		return M.P(M.KORB_W, 19.4, 1.8) - M.quer(M.KORB_W) * 2.1
	return M.P(M.KORB_W, 20.3, M.ETAGE[k] + 1.7) + M.quer(M.KORB_W) * (-1.45 if hoch else 1.45)


func bauen() -> void:
	koerbe = []
	im_korb = {}
	for i in 5:
		var k: MeshInstance3D = g.bau.teil("MAKorb", g.node, halt(0), 0.0, g.bau.INNEN, "korb%d" % i)
		var s: MeshInstance3D = g.bau.teil("MASeil", g.node, Vector3.ZERO, 0.0, g.bau.INNEN, "seil%d" % i)
		k.visible = false
		s.visible = false
		koerbe.append([k, s])


## [] oder ["korb", von, nach]
func target() -> Array:
	var b := bis()
	var l: Vector3 = g.hier(main.local_player.global_position)
	if b < 0 or Vector2(l.x, l.z).distance_to(Vector2(halt(0).x, halt(0).z)) > 7.0:
		return []
	for k in b + 1:
		if absf(l.y - M.ETAGE[k]) > 3.0:
			continue
		if k == 0:
			if g.schaut(g.welt(halt(0) + Vector3(0, 1.0, 0)), 4.6, 0.6) or g.schaut(g.welt(glocke(0, true)), 3.4, 0.6):
				return ["korb", 0, b]
			continue
		# zwei Glocken: die näher am Blick zählt
		var hoch: bool = k < b and g.schaut(g.welt(glocke(k, true)), 4.6, 0.6)
		var runter: bool = g.schaut(g.welt(glocke(k, false)), 4.6, 0.6)
		if hoch and runter:
			hoch = _blick(glocke(k, true)) > _blick(glocke(k, false))
		if hoch:
			return ["korb", k, k + 1]
		if runter or g.schaut(g.welt(halt(k) + Vector3(0, 1.0, 0)), 4.0, 0.7):
			return ["korb", k, 0]
	return []


func _blick(p: Vector3) -> float:
	return main.interact.blick(g.welt(p), g.sp.d)


func satz(t: Array) -> String:
	if t[2] == 0 and t[1] == 0:
		return "Oben fehlt noch der erste Halt. Lauft die Rampe hoch."
	return tr("[E] Mit dem Korb nach oben: %s") % tr(M.NAMEN[t[2]]) if t[2] > t[1] else "[E] Mit dem Korb ganz nach unten"


func los(a: int, b: int) -> void:
	if a == b or b > bis():
		return
	von = a
	nach = b
	g.fahrt_art = "korb"
	g.sp.losfahren(g.z, maxf(1.6, absf(M.ETAGE[b] - M.ETAGE[a]) / TEMPO))
	g.ton("klingel", g.welt(halt(a)), 0.0, 1.2)


func fahrt(t: float) -> Vector3:
	var y := lerpf(M.ETAGE[von], M.ETAGE[nach], smoothstep(0.0, 1.0, t)) + 0.12
	var r := M.KORB_R
	if t > 0.94:  # aussteigen: auf den Steg, unten vor den Korb
		r = lerpf(M.KORB_R, 19.0 if nach > 0 else 24.6, (t - 0.94) / 0.06)
	return g.welt(M.P(M.KORB_W, r, y + (0.25 if t > 0.94 else 0.0)))


func nah(_delta: float) -> void:
	if koerbe.is_empty():
		return
	var b := bis()
	var n := 0
	if b >= 0:
		for p in main.players_node.get_children():
			var l: Vector3 = g.hier(p.global_position)
			if n < koerbe.size() and Vector2(l.x, l.z).distance_to(Vector2(halt(0).x, halt(0).z)) < 0.75 and l.y > 0.5 and l.y < 119.5:
				_stell(n, l.y - 0.12)
				n += 1
				ruhe = M.etage(l.y + 2.0)
		if n == 0:
			_stell(0, M.ETAGE[mini(ruhe, b)] + 0.1)
			n = 1
	for i in koerbe.size():
		if koerbe[i][0].visible != (i < n):
			koerbe[i][0].visible = i < n
			koerbe[i][1].visible = i < n
	if g.sp.fahrt_z == g.z and g.fahrt_art == "korb" and Input.is_action_just_pressed("jump") and main.local_player.ride_t >= 0.0:
		_naechster_halt()


## Sprung während der Fahrt: am nächsten Halt aussteigen
func _naechster_halt() -> void:
	var lp = main.local_player
	var y: float = g.hier(lp.global_position).y
	var ziel := nach
	for k in range(0, bis() + 1):
		if nach > von and M.ETAGE[k] > y + 2.0 and k < ziel or nach < von and M.ETAGE[k] < y - 2.0 and k > ziel:
			ziel = k
	if ziel == nach:
		return
	nach = ziel  # neue kurze Fahrt ab hier: von der jetzigen Höhe aus
	var a: float = M.ETAGE[von]
	var t := inverse_lerp(a, M.ETAGE[nach], y)
	lp.ride_dur = maxf(1.6, absf(M.ETAGE[nach] - a) / TEMPO)
	lp.ride_t = clampf(0.5 - sin(asin(clampf(1.0 - 2.0 * t, -1.0, 1.0)) / 3.0), 0.0, 0.94)  # Umkehrung von smoothstep


func _stell(i: int, y: float) -> void:
	var p := M.P(M.KORB_W, M.KORB_R, y)
	koerbe[i][0].position = p
	koerbe[i][1].position = p + Vector3(0, 3.35, 0)
	koerbe[i][1].scale = Vector3(1, maxf(0.5, OBEN - y - 3.35), 1)


func selbsttest() -> Array:
	var f := []
	von = 0
	nach = 4
	var weit: float = g.fahrt(0.0).distance_to(g.fahrt(1.0))
	if weit < 110.0 or absf(g.hier(g.fahrt(1.0)).y - M.ETAGE[4]) > 0.6:
		f.append("mega korb fahrt %.1f" % weit)
	for k in 5:
		if glocke(k, true).distance_to(halt(k)) > 5.0:
			f.append("mega glocke %d" % k)
	return f
