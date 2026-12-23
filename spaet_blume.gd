extends "res://spaet_ereignis.gd"
## Update 165, Zone 21: die große Knospe. Ranken lösen, gießen, wachkitzeln: dann geht sie auf, und ein Sturm aus Blütenblättern
## hebt alle sanft in die Luft. Darin schlafen drei Spechte. Sie ziehen mit euch weiter (Werkzeug: Specht-Trupp).

const STURM := 50.0
var ranken: Array = []
var aussen: Array = []
var innen: Array = []
var voegel: Array = []
var auf := 0.0
var licht_: OmniLight3D
var blaetter: CPUParticles3D


func kapitel() -> Array:
	return [[3, "Eine Ranke abreißen", "Die große Knospe wackelt! Aber dicke Ranken halten sie fest.", "Die Ranken sind ab. Die Knospe atmet auf!"],
		[4, "Die Knospe gießen", "Die Knospe hat Durst. Gießt sie zusammen!", "Schluck, schluck! Die Knospe geht ein Stück auf."],
		[6, "Die Knospe kitzeln", "In der Knospe klopft etwas. Kitzelt sie wach!", "HATSCHI! Die Knospe ist aufgegangen!"]]


func werkzeug() -> Array:
	return ["Specht-Trupp", "Fällst du einen Baum, klopfen die drei Spechte gleich den nächsten um."]


func warten() -> String:
	return "Die Knospe schläft noch. Fällt %d Bäume in dieser Zone, das macht sie neugierig."


func punkt() -> Vector3:
	return P([0.0, 120.0, 240.0][mini(n_tun, 2)] if kap() == 0 else 0.0, 3.4, 1.3)


func bauen() -> void:
	ranken = []
	aussen = []
	innen = []
	voegel = []
	lteil("BlumeBeet")
	for i in 8:
		var g := gelenk("BlumeBlatt", P(i * 45.0, 1.2, 1.6), -deg_to_rad(i * 45.0))
		g.set_meta("i", i)
		aussen.append(g)
	for i in 6:
		innen.append(gelenk("BlumeBlatt2", P(i * 60.0 + 20.0, 0.8, 1.7), -deg_to_rad(i * 60.0 + 20.0)))
	lteil("BlumeHerz", Vector3(0, 1.7, 0))
	for i in 3:
		ranken.append(lteil("BlumeRanke", Vector3(0, 0.2, 0), TAU * i / 3.0))
	for i in 3:
		voegel.append(vogel(self, i, node))
	rohr(1.7, 6.0, Vector3.ZERO)
	licht_ = licht(Vector3(0, 4.0, 0), Color(1.0, 0.7, 0.85), 13.0, 2.2)
	blaetter = staub(Vector3(0, 6, 0), Color(1.0, 0.72, 0.84), 160, 5.0, Vector3(0, 5.5, 0), 3.0, 0.22, 0.8)
	blaetter.spread = 70.0
	blaetter.emitting = false
	auf = _soll()


## Specht mit Flügeln: [Knoten, Flügel links, rechts]. Auch für fundwerk.gd
static func vogel(d: Node, i: int, eltern: Node3D) -> Array:
	var n := Node3D.new()
	eltern.add_child(n)
	d.lteil("Specht%d" % i, Vector3.ZERO, 0.0, n)
	var fl := []
	for s in 2:
		var g := Node3D.new()
		g.position = Vector3(0.18 if s == 0 else -0.18, 0.08, 0.03)
		g.rotation.y = 0.0 if s == 0 else PI
		n.add_child(g)
		d.lteil("SpechtFluegel%d" % i, Vector3.ZERO, 0.0, g)
		fl.append(g)
	return [n, fl[0], fl[1]]


static func flattern(v: Array, t: float) -> void:
	var a := sin(t * 22.0) * 0.8
	v[1].rotation.z = a
	v[2].rotation.z = a


func _soll() -> float:
	return [0.0, 0.06, 0.38, 1.0][kap()]


func zeigen() -> void:
	for i in 3:
		ranken[i].visible = kap() == 0 and i >= n_tun
	for v in voegel:
		v[0].visible = kap() >= 3


func nah(delta: float) -> void:
	auf = move_toward(auf, _soll(), delta * (0.35 if kap() == 3 else 0.12))
	tut_t = maxf(0.0, tut_t - delta)
	var atem := 0.02 * sin(uhr * 1.4) + 0.12 * sin(tut_t * 40.0) * tut_t
	var e := smoothstep(0.0, 1.0, auf)
	for g in aussen:
		g.rotation.x = lerpf(0.2, -1.12 - 0.08 * (int(g.get_meta("i")) % 2), e) + atem
		g.rotation_order = EULER_ORDER_YXZ
	for g in innen:
		g.rotation.x = lerpf(0.16, -0.55, e) - atem
		g.rotation_order = EULER_ORDER_YXZ
	licht_.light_energy = 0.6 + 2.2 * e
	gross = maxf(0.0, gross - delta)
	an(blaetter, gross > 4.0)
	for i in voegel.size():
		var w := uhr * (0.7 + 0.12 * i) + i * 2.1
		var v: Array = voegel[i]
		if v[0].visible:
			v[0].position = Vector3(cos(w) * (3.4 + i * 0.6), 6.4 + 0.7 * sin(w * 1.7), sin(w) * (3.4 + i * 0.6))
			v[0].rotation.y = -w + PI
			flattern(v, uhr + i)


## der Blütenwind trägt alle in der Nähe sanft nach oben, danach schweben sie wieder herunter
func physik(_delta: float) -> void:
	var lp = main.local_player
	if gross <= 0.0 or lp == null or lp.ride_t >= 0.0:
		return
	var l := hier(lp.global_position)
	if Vector2(l.x, l.z).length() < 11.0 and l.y < 12.0:
		var hoch := 5.0 + 1.6 * sin(uhr * 1.3)
		lp.velocity.y = maxf(lp.velocity.y, clampf((hoch - l.y) * 1.6, -1.2, 4.5)) if gross > 6.0 else maxf(lp.velocity.y, -1.6)


func griff_fx(n: int, k: int) -> void:
	var o := welt(Vector3(0, 3.0, 0))
	match k:
		0:
			ton("ritsch", o, 4.0, 0.7)
			main.chips(welt(P([0.0, 120.0, 240.0][clampi(n - 1, 0, 2)], 2.6, 2.4)), Color(0.35, 0.6, 0.25), 26)
			zeigen()
		1:
			ton("plumps", o, 2.0, 1.2)
			main.chips(welt(P(0, 2.6, 3.0)), Color(0.45, 0.75, 1.0), 30)
		2:
			ton("quiek", o, -4.0, 1.0 + 0.08 * n)
			main.chips(welt(Vector3(0, 7.0, 0)), Color(1.0, 0.75, 0.85), 14)


func kapitel_fx(k: int) -> void:
	if k < 3:
		ton("sz_stern", mitte(), 0.0, 0.8)
		return
	gross = STURM
	ton("pusten", mitte(), 6.0, 0.6)
	ton("sz_stern", mitte(), 6.0)
	main._shake_near(mitte(), 0.8, 40.0)
	main.confetti_at(welt(Vector3(0, 6, 0)))
	main.notify_local("Der Blütenwind trägt euch! Lauft herum und schwebt.")


func bilder() -> Array:
	return [["", 0.45, P(8, 12.5, 0.2), Vector3(0, 3.4, 0), 0.1, _stell.bind(0)], ["_auf", 0.45, P(-18, 14.0, 1.0), Vector3(0, 3.0, 0), 0.0, _stell.bind(3)]]


func _stell(k: int) -> void:
	setze_er(k, 0)
	auf = _soll()
	gross = STURM if k == 3 else 0.0
	zeigen()
