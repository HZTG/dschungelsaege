extends "res://spaet_ding.gd"
## Runde 204, Zone 15: Kalle, das Riesen-Chamäleon. Er sitzt auf einem Mangroven-Stamm, davor liegen vier Trittsteine mit bunten Blüten.
## Wer auf einem Stein steht, malt ihn an: Die Farbe läuft vom Kopf bis zum Ringelschwanz. Stehen mehrere auf verschiedenen Steinen, wird er
## gestreift. Sind alle vier Farben da (allein: schnell von Stein zu Stein), schillert er wie ein Regenbogen, holt sich mit der Zunge die Mango
## und tanzt. Kitzelt man ihn, schleckt er zurück. Der Host schaut, wer wo steht, der Rest läuft auf allen Rechnern gleich.

const G204 := "res://models/spaet204.glb"
const GR := 1.2                       # so viel größer als in art/spaet204.py
const MITTE := Vector3(-1.0, 0, 0)
const TRITTE := [-51.0, -17.0, 17.0, 51.0]
const TRITT_R := 8.2
const NAMEN := ["Rot", "Gelb", "Blau", "Lila"]
const FARBEN := [Color(0.95, 0.25, 0.18), Color(1.0, 0.78, 0.15), Color(0.2, 0.5, 1.0), Color(0.66, 0.3, 0.95)]
const HALT := 9000                    # so lange (ms) bleibt eine Farbe, wenn keiner mehr auf dem Stein steht
const SHOW := 13.0
const MANGO_WEG := 2.3                # Sekunde der Show, in der er sie im Maul hat
const HALS := Vector3(2.75, 4.55, 0)
const MAUL := Vector3(3.0, -0.2, 0)
const MANGO := Vector3(6.5, 7.3, 0)
const KITZEL := Vector3(3.4, 1.9, -1.6)   # hier schaut man hin

var bis := [0, 0, 0, 0]               # Host: bis wann hält jede Farbe (ms)
var folge: Array = []                 # die Farben auf ihm, die neueste zuerst
var neu_t := 9.0                      # seit wann die neueste da ist
var t := -1.0                         # Show läuft seit ... Sekunden
var belohnt := false
var takt := 0.0
var kitzel_ms := {}                   # Host: Spieler -> wann
var schleck_t := -1.0
var schleck_hin := Vector3.ZERO       # Welt
var schleck_ich := false
var halt := false                     # nur für Bilder
var stoffe: Array = []                # Kopf, vorne, hinten, Schwanz
var teile: Array = []
var kopf: Node3D
var augen: Array = []
var zunge: Node3D
var spitze: Node3D
var mango: Node3D
var tritte: Array = []
var gross: Node3D


func _ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(G204, mesh, pos, ry, eltern)


func bauen() -> void:
	gross = Node3D.new()
	gross.position = MITTE * GR
	gross.scale = Vector3.ONE * GR
	node.add_child(gross)
	_ding("KalleAst", Vector3.ZERO, 0.0, gross)
	stoffe = []
	teile = []
	kopf = Node3D.new()
	kopf.position = HALS
	gross.add_child(kopf)
	for n in ["KalleKopf", "KalleVorn", "KalleHinten", "KalleSchwanz"]:
		var mi := _ding(n, Vector3.ZERO, 0.0, kopf if n == "KalleKopf" else gross)
		mi.visibility_range_end = 420.0
		var s: ShaderMaterial = main.zonen.blick_stoff.duplicate()  # eigener Stoff: er wechselt die Farbe
		mi.material_override = s
		stoffe.append(s)
		teile.append(mi)
	augen = [_ding("KalleAuge", Vector3(1.25, 0.45, -0.85), 0.0, kopf), _ding("KalleAuge", Vector3(1.25, 0.45, 0.85), PI, kopf)]
	zunge = _ding("KalleZunge", Vector3.ZERO, 0.0, kopf)
	spitze = _ding("KalleZungeEnde", Vector3.ZERO, 0.0, kopf)
	mango = _ding("KalleMango", MANGO, 0.0, gross)
	tritte = []
	for i in 4:
		tritte.append(_ding("Tritt" + NAMEN[i], P(TRITTE[i], TRITT_R)))
		rohr(1.2, 0.16, P(TRITTE[i], TRITT_R))
	kiste(Vector3(12.6, 2.0, 1.9) * GR, (MITTE + Vector3(-0.2, 1.0, 0)) * GR)
	rohr(0.5, 8.0, (MITTE + Vector3(7.6, 0, 1.1)) * GR)
	licht(Vector3(0, 6.0, -6.5), Color(1.0, 0.86, 0.6), 13.0, 2.0)
	_malen()


# ---------------------------------------------------------------- Farben

## Welche Farbe hat Stück i (0 = Kopf bis 3 = Schwanz)? -1 = sein eigenes Grün. Die neueste läuft von vorn nach hinten durch.
static func farbe_von(i: int, liste: Array, seit: float) -> int:
	var l: Array = liste if seit >= i * 0.35 or liste.is_empty() else liste.slice(1)
	return -1 if l.is_empty() else int(l[i % l.size()])


func _malen() -> void:
	for i in stoffe.size():
		var c := Color(0, 0, 0, 0)
		if t >= 0.0 and t < SHOW - 1.5:
			c = Color.from_hsv(fposmod(t * 0.35 - i * 0.16, 1.0), 0.75, 1.0)
		else:
			var f := farbe_von(i, folge, neu_t)
			if f >= 0:
				c = FARBEN[f]
		var alt: Vector4 = stoffe[i].get_shader_parameter("ton") if stoffe[i].get_shader_parameter("ton") != null else Vector4.ZERO
		var soll := Vector4(c.r, c.g, c.b, 0.92) if c.a > 0.0 else Vector4(alt.x, alt.y, alt.z, 0.0)
		stoffe[i].set_shader_parameter("ton", soll if halt else alt.lerp(soll, 0.16))
		stoffe[i].set_shader_parameter("tag", main.zonen.blick_stoff.get_shader_parameter("tag"))


# ---------------------------------------------------------------- Ablauf

func lauf(delta: float) -> void:
	if halt:
		return
	neu_t += delta
	if schleck_t >= 0.0:
		schleck_t += delta
		if schleck_t > 0.9:
			schleck_t = -1.0
	if t >= 0.0:
		t += delta
		if t > SHOW:
			t = -1.0
			folge = []
	if not multiplayer.is_server():
		return
	if t >= 0.0:
		if t > 6.0 and not belohnt:
			belohnt = true
			for p in main.players_node.get_children():
				if bei(p.peer_id, mitte(), 15.0) and not sp.lohn(p.peer_id, z, 8.0, "banane", 2, 1, "Kalle freut sich über so viele Farben."):
					main._tell(p.peer_id, "Kalle strahlt in allen Farben. Eine Belohnung gibt es nach der Nacht im Camp wieder.")
		return
	takt -= delta
	if takt > 0.0:
		return
	takt = 0.2
	var orte := []
	for p in main.players_node.get_children():
		orte.append(hier(p.global_position))
	_host_farben(orte, Time.get_ticks_msec())


## Host: orte = wo alle stehen (in Kalles Koordinaten)
func _host_farben(orte: Array, ms: int) -> void:
	var neu := folge.duplicate()
	for i in 4:
		var m := P(TRITTE[i], TRITT_R)
		if orte.any(func(o): return absf(o.y) < 2.0 and Vector2(o.x - m.x, o.z - m.z).length() < 1.35):
			bis[i] = ms + HALT
			if not i in neu:
				neu.push_front(i)
		elif ms > bis[i]:
			neu.erase(i)
	if neu != folge:
		sp.fx.rpc(z, "farben", [neu])
	if folge.size() == 4:
		sp.fx.rpc(z, "show", [])


func fx(was: String, d: Array) -> void:
	match was:
		"farben":
			var l: Array = d[0]
			if l.size() > folge.size():
				neu_t = 0.0
				ton("pling", welt(P(TRITTE[int(l[0])], TRITT_R, 0.5)), 4.0, [0.8, 1.0, 1.2, 1.4][int(l[0])])
				if node:
					main.chips(welt(P(TRITTE[int(l[0])], TRITT_R, 0.4)), FARBEN[int(l[0])], 18)
			folge = l
		"show":
			t = 0.0
			belohnt = false
			bis = [0, 0, 0, 0]
			ton("funkeln", mitte(), 6.0, 0.8)
			if not headless and main.local_player and main.local_player.global_position.distance_to(mitte()) < 40.0:
				main.notify_local("Alle vier Farben! Kalle wird zum Regenbogen.")
		"schleck":
			schleck_t = 0.0
			schleck_hin = d[1]
			schleck_ich = int(d[0]) == main._my_id()
			ton("quiek", welt(_maul()), 4.0, 0.7)


func bitte(p: int, was: String, _i: int) -> void:
	if was != "kitzel" or t >= 0.0 or not bei(p, welt((MITTE + KITZEL) * GR), 6.5) or Time.get_ticks_msec() < int(kitzel_ms.get(p, 0)):
		return
	kitzel_ms[p] = Time.get_ticks_msec() + 1800
	sp.fx.rpc(z, "schleck", [p, main._player(p).global_position])


func stand() -> Array:
	return [folge, t] if t >= 0.0 or not folge.is_empty() else []


func setze(d: Array) -> void:
	folge = d[0]
	if absf(t - float(d[1])) > 0.6:
		t = float(d[1])
		belohnt = true


func _maul() -> Vector3:
	return (MITTE + HALS + MAUL) * GR


## 0..1: wie weit die Zunge zur Mango draußen ist
static func zunge_bei(s: float) -> float:
	return smoothstep(1.5, 1.72, s) * (1.0 - smoothstep(1.9, MANGO_WEG, s))


func nah(delta: float) -> void:
	_malen()
	var show_ := t >= 0.0
	var tanz := smoothstep(3.0, 3.6, t) * (1.0 - smoothstep(SHOW - 2.5, SHOW - 1.5, t)) if show_ else 0.0
	var kau := 0.12 * absf(sin(t * 9.0)) if show_ and t > MANGO_WEG and t < 3.4 else 0.0
	kopf.rotation.z = 0.05 * sin(uhr * 0.9) + 0.22 * tanz * sin(t * 6.0) + (0.28 * smoothstep(0.3, 1.2, t) * (1.0 - smoothstep(2.2, 2.8, t)) if show_ else 0.0) + kau
	kopf.rotation.y = 0.35 * tanz * sin(t * 3.0)
	teile[1].position.y = 0.16 * tanz * absf(sin(t * 6.0))
	teile[2].position.y = 0.16 * tanz * absf(cos(t * 6.0))
	kopf.position.y = HALS.y + teile[1].position.y
	teile[3].position.y = teile[2].position.y
	teile[3].rotation.x = 0.05 * sin(uhr * 1.3) + 0.3 * tanz * sin(t * 6.0)
	# Augen: das vordere sucht dich, das andere schaut, wohin es will
	var lp = main.local_player
	for i in 2:
		var hin := Vector2(sin(uhr * 0.7 + i * 2.0) * 0.6, sin(uhr * 0.43 + i) * 0.35)
		if show_ and t < 3.0:
			hin = Vector2(-0.9 if i == 0 else 0.9, 0.5)
		elif i == 0 and lp and fmod(uhr, 7.0) < 5.0:
			var l: Vector3 = kopf.global_transform.affine_inverse() * (lp.global_position + Vector3(0, 1.4, 0)) - augen[0].position
			if l.z < 0.0:
				hin = Vector2(clampf(atan2(-l.x, -l.z), -0.8, 0.8), clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.6, 0.6))
		augen[i].rotation.y = lerp_angle(augen[i].rotation.y, (PI if i else 0.0) + hin.x, minf(1.0, delta * 6.0))
		augen[i].rotation.x = lerpf(augen[i].rotation.x, hin.y, minf(1.0, delta * 6.0))
	# Zunge
	var aus := zunge_bei(t) if show_ else 0.0
	var ziel: Vector3 = kopf.global_transform.affine_inverse() * (gross.global_transform * (MANGO + Vector3(-0.4, -0.7, 0)))
	if schleck_t >= 0.0:
		aus = smoothstep(0.0, 0.2, schleck_t) * (1.0 - smoothstep(0.5, 0.85, schleck_t))
		ziel = kopf.global_transform.affine_inverse() * (schleck_hin + Vector3(0, 1.0, 0))
		if schleck_ich and schleck_t > 0.2:
			schleck_ich = false
			var weg: Vector3 = main._flat(lp.global_position - welt(_maul())).normalized()
			lp.push = weg * 9.0
			main.chips(lp.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.65, 0.75), 16)
			main.play_sfx("platsch", lp.global_position, -2.0, 1.5)
			main.notify_local("Igitt, eine Riesenzunge! Kalle kichert.")
	var d := ziel - MAUL
	zunge.visible = aus > 0.02
	spitze.visible = zunge.visible
	if zunge.visible:
		var b := Basis(Quaternion(Vector3.RIGHT, d.normalized()))
		zunge.transform = Transform3D(b * Basis.from_scale(Vector3(maxf(0.05, d.length() * aus), 1, 1)), MAUL)
		spitze.transform = Transform3D(b, MAUL + d * aus)
	var weg_ := show_ and t > 1.72
	mango.scale = Vector3.ONE * (lerpf(0.01, 1.0, smoothstep(SHOW - 4.0, SHOW, t)) if weg_ else 1.0)
	if weg_ and t < MANGO_WEG:  # sie klebt an der Zunge
		mango.scale = Vector3.ONE
		mango.global_position = kopf.global_transform * (MAUL + d * aus) + Vector3(0, 0.6, 0)
	else:
		mango.position = MANGO
	for i in 4:
		var drauf: bool = lp != null and main._flat(lp.global_position).distance_to(main._flat(tritte[i].global_position)) < 1.3
		tritte[i].position.y = move_toward(tritte[i].position.y, -0.07 if drauf else 0.0, delta * 0.5)
	if show_ and not halt:
		if t > 1.72 and t - delta <= 1.72:
			ton("schluck", welt(_maul()), 8.0, 0.6)
		if t > 3.4 and t - delta <= 3.4:
			ton("fanfare", mitte(), 2.0)
		if tanz > 0.5 and fmod(t, 1.4) < delta:
			main.confetti_at(welt((MITTE + Vector3(randf_range(-3, 3), 6.6, 0)) * GR))
			ton("marimba", mitte(), 2.0, [0.8, 1.0, 1.2, 1.5].pick_random())


func target() -> Array:
	return ["kitzel"] if t < 0.0 and schaut(welt((MITTE + KITZEL) * GR), 4.6, 0.7) else []


func prompt(_t: Array) -> String:
	return "[E] Kalle kitzeln"


func use(_t: Array) -> void:
	sp.req.rpc_id(1, z, "kitzel", 0)


func selbsttest() -> Array:
	var f := []
	var lp: Vector3 = main.local_player.global_position
	main.local_player.global_position = mitte() + Vector3(60, 0, 0)
	bitte(main._my_id(), "kitzel", 0)
	if schleck_t >= 0.0:
		f.append("kalle schleckt von weit weg")
	main.local_player.global_position = lp
	fx("farben", [[]])
	t = -1.0
	bis = [0, 0, 0, 0]
	var auf := func(i: int) -> Vector3: return P(TRITTE[i], TRITT_R, 0.2)
	_host_farben([auf.call(0), auf.call(2)], 1000)   # zwei Leute, zwei Steine: gestreift
	if folge.size() != 2 or farbe_von(0, folge, 9.0) == farbe_von(1, folge, 9.0) or farbe_von(3, folge, 0.1) != 0:
		f.append("kalle Streifen %s" % [folge])
	_host_farben([Vector3(0, 0, -20)], 1000 + HALT + 1)   # keiner mehr da: wieder grün
	if not folge.is_empty():
		f.append("kalle bleibt bunt")
	for i in 4:                                              # allein von Stein zu Stein
		if t >= 0.0:
			f.append("kalle Show zu früh")
		_host_farben([auf.call(i)], 20000 + i * 2500)
	if t < 0.0:
		f.append("kalle keine Show allein")
	belohnt = true
	if zunge_bei(1.0) > 0.0 or zunge_bei(1.8) < 0.99 or zunge_bei(3.0) > 0.0:
		f.append("kalle Zunge")
	for i in 150:
		lauf(0.1)
		if node:
			nah(0.1)
	if t >= 0.0 or not folge.is_empty():
		f.append("kalle Show endet nicht")
	return f


func bilder() -> Array:
	var so := func(s: float, l: Array):
		halt = true
		t = s
		folge = l
		neu_t = 9.0
		schleck_t = -1.0
	return [
		["", 0.42, P(-14, 17.5, 1.2), Vector3(0, 3.8, 0), 0.1, so.bind(-1.0, [])],
		["_zwei", 0.42, P(28, 15.5, 1.4), Vector3(0, 3.6, 0), 0.08, so.bind(-1.0, [0, 2])],
		["_show", 0.42, P(20, 16.5, 1.2), Vector3(1, 4.6, 0), 0.12, so.bind(1.8, [])],
		["_n", 0.0, P(-20, 16.5, 1.2), Vector3(0, 4.0, 0), 0.12, so.bind(5.0, [])],
	]
