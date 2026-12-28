extends "res://spaet_ereignis.gd"
## Update 165, Zone 21: die große Knospe. Ranken lösen, gießen, wachkitzeln: dann geht sie auf, und ein Sturm aus Blütenblättern
## hebt alle sanft in die Luft. Darin schlafen drei Spechte. Sie ziehen mit euch weiter (Werkzeug: Specht-Trupp).
## Update 180, danach: Sie sieht je nach Wetter anders aus. Dreimal kitzeln, dann niest sie, und jedes Mal passiert etwas anderes:
##   Sonne: der Blütenwind trägt alle hoch. Regen: ihr Kelch läuft voll, Wasserstrahlen schubsen alle in die Luft.
##   Nacht: Mondstaub, jeder leuchtet eine Weile. Nach dem Regen: Regenbogen, jeder bekommt eine Blumenkette.
## Je Wetter wächst beim ersten Mal eine kleine Blüte im Beet (prog.spaet.kn {"0".."3": 1}).

const STURM := 50.0
var ranken: Array = []
var aussen: Array = []
var innen: Array = []
var voegel: Array = []
var auf := 0.0
var licht_: OmniLight3D
var blaetter: CPUParticles3D
const ARTEN := ["Sonne", "Regen", "Nacht", "Regenbogen"]
const SAGT := ["HATSCHI! Der Blütenwind trägt euch in die Luft.", "HATSCHI! Der volle Kelch läuft über. Lauft durch die Wasserstrahlen!", "HATSCHI! Mondstaub! Jetzt leuchtet ihr im Dunkeln.", "HATSCHI! Blumenketten für alle!"]
const DAUER := [25.0, 25.0, 12.0, 12.0]
const KITZEL := 3
const LEUCHT_S := 180.0
const BEET := [40.0, 125.0, 215.0, 320.0]      # hier wachsen die vier kleinen Blüten (Winkel)
const KELCH := 0.42
var art_ := 0                # was sie gerade zeigt
var laeuft := -1             # was gerade passiert, solange gross läuft
var kitzel := 0
var klein: Array = []
var wasser: CPUParticles3D
var strahl: Array = []
var bogen: Array = []
var schmuck := {}            # Spieler -> [Knoten, Restzeit]
var force := -1              # nur Bilder und Prüfung
## Runde 207, neue Runde: beim Niesen sind fünf Samen davongeflogen. Jeden muss man zweimal fangen, beim ersten Mal hüpft er kichernd auf den Waldweg
const SAMEN := 5
const SAMEN_WEG := [-20.0, -11.0, 9.0, 15.0, 22.0]   # Meter auf dem Waldweg, vor und hinter der Knospe
var samen: Array = []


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
	klein = []
	for i in 4:
		var kb: MeshInstance3D = main.funktionen.teil(node, "orte180", "KnBluete%d" % i, P(BEET[i], 6.0, 0.25), PI - deg_to_rad(BEET[i]), 1.5)
		klein.append(kb)
	wasser = staub(Vector3(0, 5.0, 0), Color(0.55, 0.8, 1.0), 90, 1.5, Vector3(0, 6.5, 0), 0.7, 0.16, 11.0)
	wasser.spread = 50.0
	wasser.emitting = false
	strahl = []
	for i in 6:
		var s := staub(P(i * 60.0 + 30.0, 4.4, 0.4), Color(0.7, 0.88, 1.0), 30, 0.9, Vector3(0, 9.0, 0), 0.25, 0.14, 12.0)
		s.spread = 5.0
		s.emitting = false
		strahl.append(s)
	bogen = _bogen()


## Regenbogen über der Blüte: sieben halbe Ringe
func _bogen() -> Array:
	var l := []
	for i in 7:
		var tm := TorusMesh.new()
		tm.inner_radius = 9.0 + i * 0.42
		tm.outer_radius = 9.42 + i * 0.42
		tm.rings = 40
		tm.ring_segments = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color.from_hsv(0.76 - i * 0.127, 0.65, 1.0, 0.0)
		tm.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.rotation.x = PI / 2.0
		mi.position = Vector3(0, 0, 2.6)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		node.add_child(mi)
		l.append(mi)
	return l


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
	return [0.0, 0.06, 0.38, KELCH if art_ == 1 else 1.0][kap()]


func zeigen() -> void:
	for i in 3:
		ranken[i].visible = kap() == 0 and i >= n_tun
	for v in voegel:
		v[0].visible = kap() >= 3
	art_ = art()
	for i in klein.size():
		klein[i].visible = main.prog.get("spaet", {}).get("kn", {}).has(str(i))


func nah(delta: float) -> void:
	if fertig():
		_wetter_bild(delta)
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
	an(blaetter, gross > 4.0 and laeuft < 1)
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
	if gross <= 0.0 or lp == null or lp.ride_t >= 0.0 or laeuft > 1:
		return
	var l := hier(lp.global_position)
	if laeuft == 1:  # im Wasserstrahl: hopp!
		for i in 6:
			if gross > 1.0 and Vector2(l.x, l.z).distance_to(Vector2(P(i * 60.0 + 30.0, 4.4).x, P(i * 60.0 + 30.0, 4.4).z)) < 1.3 and l.y < 1.6 and lp.velocity.y < 2.0:
				lp.velocity.y = 11.0
				ton("plumps", lp.global_position, 0.0, 1.4)
		return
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
	laeuft = -1
	ton("pusten", mitte(), 6.0, 0.6)
	ton("sz_stern", mitte(), 6.0)
	main._shake_near(mitte(), 0.8, 40.0)
	main.confetti_at(welt(Vector3(0, 6, 0)))
	main.notify_local("Der Blütenwind trägt euch! Lauft herum und schwebt.")


# ---------------------------------------------------------------- Runde 207: Samen fangen

func wende() -> Array:
	return ["Die Knospe hat geniest, und fünf Samen sind weggeflogen. Fangt sie wieder ein!", "Alle Samen sind wieder da. Die Knospe niest vor Freude!", "honig", 3]


func wd_start() -> Array:
	return [0, 0, 0, 0, 0]


func wd_punkt() -> Vector3:
	for i in SAMEN:
		if wd_zahl(i) < 2:
			return hier(samen_ort(i))
	return punkt()


## Wo Samen i schwebt: erst rund um die Knospe, nach dem ersten Fangen über dem Waldweg
func samen_ort(i: int) -> Vector3:
	if wd_zahl(i) < 1:
		return welt(P(30.0 + 72.0 * i, 8.2, 1.5))
	var o: Dictionary = sp.ort(z)
	var r: float = main._eucl_c(o.weg) + SAMEN_WEG[i]
	var a: float = main.trail_angle(o.k, r)
	return main.CENTER + Vector3(cos(a), 0, sin(a)) * r + Vector3(0, 1.5, 0)


func wd_bauen() -> void:
	samen = []
	for i in SAMEN:
		var n := Node3D.new()
		wd_n.add_child(n)
		n.global_position = samen_ort(i)
		_kugel(n, Vector3.ZERO, Vector3(0.2, 0.3, 0.2), Color(0.5, 0.3, 0.14))
		_kugel(n, Vector3(0, 0.38, 0), Vector3(0.05, 0.5, 0.05), Color(0.85, 0.9, 0.7))
		for k in 8:
			var w := TAU * k / 8.0
			var b := _kugel(n, Vector3(cos(w) * 0.26, 0.72, sin(w) * 0.26), Vector3(0.1, 0.5, 0.1), Color(1.0, 0.86, 0.93))
			b.rotation = Vector3(sin(w) * 0.9, 0, -cos(w) * 0.9)
		for s in [-1.0, 1.0]:  # zwei Augen: er lacht dich aus
			_kugel(n, Vector3(0.07 * s, 0.03, -0.09), Vector3(0.05, 0.07, 0.04), Color(0.05, 0.04, 0.04))
		licht(Vector3(0, 0.4, 0), Color(1.0, 0.75, 0.88), 5.0, 1.6, true, n)
		samen.append(n)


func _kugel(n: Node3D, p: Vector3, gr: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 8
	m.rings = 4
	var st := StandardMaterial3D.new()
	st.albedo_color = c
	st.roughness = 1.0
	m.material = st
	mi.mesh = m
	mi.position = p
	mi.scale = gr
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return mi


func wd_bild(delta: float) -> void:
	for i in samen.size():
		var n: Node3D = samen[i]
		n.visible = wd_zahl(i) < 2
		var hin := samen_ort(i) + Vector3(0.5 * sin(uhr * 0.7 + i), 0.25 * sin(uhr * 1.9 + i * 2.0), 0.5 * cos(uhr * 0.6 + i))
		n.global_position = n.global_position.lerp(hin, minf(1.0, delta * 1.8))
		if main.local_player:
			var zu: Vector3 = main.local_player.global_position - n.global_position
			n.rotation = Vector3(0.12 * sin(uhr * 2.3 + i), atan2(-zu.x, -zu.z), 0.15 * sin(uhr * 1.7 + i))


func wd_target() -> Array:
	for i in SAMEN:
		if wd_zahl(i) < 2 and schaut(samen_ort(i), 4.2, 0.6):
			return ["n_fang", i * 10 + wd_zahl(i)]
	return []


func wd_satz(_t: Array) -> String:
	return "[E] Den Samen fangen (%d von %d sind wieder da)" % [range(SAMEN).filter(func(i): return wd_zahl(i) >= 2).size(), SAMEN]


## i = Samen * 10 + wie oft er schon gefangen war: drücken zwei zugleich, zählt es nur einmal
func wd_bitte(p: int, was: String, i: int) -> void:
	var s := i / 10
	if was != "n_fang" or i < 0 or s >= SAMEN or wd_zahl(s) != i % 10 or i % 10 > 1 or not bei(p, samen_ort(s), 7.0) or wd_zu_schnell(p):
		return
	var o := samen_ort(s)
	var zahlen := range(SAMEN).map(func(k): return wd_zahl(k) + int(k == s))
	if zahlen.min() >= 2:
		wd_fertig(p)
		return
	wd_setze(zahlen)
	sp.fx.rpc(z, "n_fang", [o, zahlen[s], p])


func wd_spielen() -> void:
	for mal in 2:
		for i in SAMEN:
			var o := samen_ort(i)
			if mal == 1 and (main.zone_at(o) != zn() or not main._on_trail(o, 1.5)):
				return
			main.local_player.global_position = o
			srv.clear()
			bitte(1, "n_fang", i * 10 + mal)
			bitte(1, "n_fang", i * 10 + mal)


# ---------------------------------------------------------------- Update 180: je Wetter anders

func art() -> int:
	if force >= 0:
		return force
	var kl: Node = main.draussen.klima
	if main.is_night():
		return 2
	if kl.regnet():
		return 1
	return 3 if kl.regenzeit() else 0


func _wetter_bild(delta: float) -> void:
	var farbe: Color = [Color(1.0, 0.7, 0.85), Color(0.55, 0.8, 1.0), Color(0.72, 0.62, 1.0), Color.from_hsv(fmod(uhr * 0.12, 1.0), 0.45, 1.0)][art_]
	licht_.light_color = licht_.light_color.lerp(farbe, minf(1.0, delta * 2.0))
	licht_.light_energy = 4.0 if art_ == 2 else 2.8
	var nass := art_ == 1 and not (gross > 0.0 and laeuft != 1)
	an(wasser, nass and (gross > 0.0 or fmod(uhr, 6.0) < 2.0))
	for s in strahl:
		an(s, laeuft == 1 and gross > 1.0)
	var zeigt := art_ == 3 or laeuft == 3 and gross > 0.0
	for i in bogen.size():
		var m: StandardMaterial3D = bogen[i].mesh.material
		m.albedo_color.a = move_toward(m.albedo_color.a, 0.42 if zeigt else 0.0, delta * 0.2)
		bogen[i].visible = m.albedo_color.a > 0.01


## Blumenketten und Mondstaub an den Figuren laufen auch weiter, wenn man weggeht
func lauf(delta: float) -> void:
	if node == null:
		gross = maxf(0.0, gross - delta)
	for s in schmuck.keys():
		schmuck[s][1] -= delta
		if schmuck[s][1] <= 0.0 or not is_instance_valid(schmuck[s][0]):
			if is_instance_valid(schmuck[s][0]):
				schmuck[s][0].queue_free()
			schmuck.erase(s)


func _anstecken(s: int) -> void:
	var p: Node3D = main._player(s)
	if p == null or headless:
		return
	if schmuck.has(s) and is_instance_valid(schmuck[s][0]):
		schmuck[s][0].queue_free()
	var n := Node3D.new()
	n.scale = Vector3(p.BAU.rumpf(Vector3(0.35, 1.1, 0), p.bau).x / 0.35, 1, p.BAU.rumpf(Vector3(0, 1.1, -0.25), p.bau).z / -0.25)  # Runde 218: passt um jeden Bauch
	p.model.add_child(n)
	if laeuft == 3:
		main.funktionen.teil(n, "orte180", "Blumenkette", Vector3.ZERO)
	else:
		var l := licht(Vector3(0, 1.4, 0), Color(0.78, 0.72, 1.0), 9.0, 2.0, true, n)
		l.distance_fade_enabled = false
		staub(Vector3(0, 0.9, 0), Color(0.85, 0.82, 1.0), 14, 1.4, Vector3(0, 0.5, 0), 0.6, 0.06, 0.0, n).local_coords = false
	schmuck[s] = [n, LEUCHT_S if laeuft == 2 else 600.0]


func stand() -> Array:
	return ["k", kitzel] if fertig() and kitzel > 0 else super()


func setze(d: Array) -> void:
	if d[0] is String:
		kitzel = int(d[1])
	else:
		super(d)


func wieder() -> Array:
	return ["w_kitzel"] if gross <= 0.0 and schaut(welt(P(0.0, 3.4, 1.3)), REICH, 0.6) else []


func wieder_satz(_t: Array) -> String:
	return tr(["[E] Die Sonnen-Knospe kitzeln", "[E] Den vollen Regen-Kelch kitzeln", "[E] Die Mond-Knospe kitzeln", "[E] Die Regenbogen-Knospe kitzeln"][art_]) + " (%d / %d)" % [kitzel, KITZEL]


func wieder_bitte(p: int, was: String, _i: int) -> void:
	var jetzt := Time.get_ticks_msec()
	if was != "w_kitzel" or gross > 0.0 or not bei(p, welt(P(0.0, 3.4, 1.3)), REICH + 3.0) or jetzt - int(srv.get(p, -9999)) < 280:
		return
	srv[p] = jetzt
	kitzel += 1
	if kitzel < KITZEL:
		sp.fx.rpc(z, "w_kitzel", [kitzel])
		return
	kitzel = 0
	var a := art()
	var d := daten()
	if not d.get("kn") is Dictionary:
		d["kn"] = {}
	var neu: bool = not d.kn.has(str(a))
	d.kn[str(a)] = 1
	if neu:
		main.sync_prog.rpc(main.prog)
	var wer := []
	for q in main.players_node.get_children():
		if main._flat(q.global_position).distance_to(mitte()) < 16.0:
			wer.append(q.peer_id)
	sp.fx.rpc(z, "w_niest", [a, neu, d.kn.size(), wer])
	gabe(16.0, "honig", "In den Blütenblättern klebt etwas Süßes für dich.")


func wieder_fx(was: String, d: Array) -> void:
	if was == "n_fang":
		ton("kicher" if int(d[1]) == 1 else "perfekt", d[0], 0.0, 1.3)
		if node:
			main.chips(d[0], Color(1.0, 0.8, 0.9), 22)
			if int(d[1]) == 1 and int(d[2]) == main._my_id():
				main.notify_local("Hihi! Der Samen ist dir aus der Hand gehüpft. Jetzt schwebt er über dem Waldweg.")
		return
	var o := welt(Vector3(0, 3.0, 0))
	if was == "w_kitzel":
		kitzel = int(d[0])
		tut_t = 0.35
		ton("quiek", o, -4.0, 1.0 + 0.15 * kitzel)
		if node:
			main.chips(welt(Vector3(0, 7.0, 0)), Color(1.0, 0.75, 0.85), 14)
	elif was == "w_niest":
		kitzel = 0
		laeuft = int(d[0])
		gross = DAUER[laeuft]
		if laeuft > 1:
			for s in d[3]:
				_anstecken(int(s))
		if headless or node == null:
			return
		tut_t = 0.6
		ton("pusten", mitte(), 6.0, 0.6)
		ton("sz_stern", mitte(), 4.0, [1.0, 0.8, 0.6, 1.2][laeuft])
		main._shake_near(mitte(), 0.6, 30.0)
		main.chips(welt(Vector3(0, 6.0, 0)), [Color(1.0, 0.72, 0.84), Color(0.55, 0.8, 1.0), Color(0.8, 0.75, 1.0), Color(1.0, 0.85, 0.4)][laeuft], 60)
		if laeuft == 3:
			main.confetti_at(welt(Vector3(0, 6, 0)))
		zeigen()
		if main._my_id() in d[3]:
			main.notify_local(SAGT[laeuft])
			if d[1]:
				main.notify_local("Im Beet wächst eine neue kleine Blüte. Ihr habt %d von 4. Bei anderem Wetter niest die Knospe anders." % int(d[2]) if int(d[2]) < 4 else "Alle vier kleinen Blüten wachsen im Beet. Ihr kennt die Knospe bei jedem Wetter!")


func selbsttest() -> Array:
	var f := super()
	var d := daten()
	var er0: Dictionary = d.get("er", {}).duplicate(true)
	var wo_: Vector3 = main.local_player.global_position
	d.erase("kn")
	setze_er(3, 0)
	main.local_player.global_position = welt(P(0.0, 3.4, 0.5))
	for a in 4:
		force = a
		gross = 0.0
		art_ = art()
		if wieder_satz([]) == "" or ((a == 1) != (_soll() < 1.0)):
			f.append("knospe art %d" % a)
		for k in KITZEL:
			srv.clear()
			if gross > 0.0:
				f.append("knospe niest zu früh")
			bitte(1, "w_kitzel", 0)
		if laeuft != a or gross <= 0.0 or d.kn.size() != a + 1:
			f.append("knospe niest %d nicht" % a)
	if main.funktionen.heute_frei(1, "spaet21", 1):
		f.append("knospe gabe")
	force = -1
	gross = 0.0
	laeuft = -1
	d.erase("kn")
	d["er"] = er0
	main.local_player.global_position = wo_
	return f


func _wetter_pose(a: int) -> void:
	_stell(3)
	force = a
	laeuft = a
	gross = 20.0
	daten()["kn"] = {"0": 1, "1": 1, "2": 1, "3": 1}
	zeigen()
	auf = _soll()
	for m in bogen:
		m.mesh.material.albedo_color.a = 0.42 if a == 3 else 0.0
	if a > 1:
		var fi: Dictionary = preload("res://figuren.gd").bauen(main, node, "holz", P(28.0, 7.4), -0.5, a)
		if a == 3:
			main.funktionen.teil(fi.n, "orte180", "Blumenkette", Vector3.ZERO)
		else:
			licht(Vector3(0, 1.4, 0), Color(0.78, 0.72, 1.0), 9.0, 2.0, true, fi.n)
	await get_tree().create_timer(1.6).timeout


func bilder() -> Array:
	return [["_samen", 0.45, P(20, 13.5, 0.3), P(30, 8.2, 1.4), 0.05, func():
		_stell(3)
		gross = 0.0
		daten()["wd"] = {"21": [WD_NOETIG, [0, 0, 1, 0, 1]]}
		zeigen()
		await get_tree().create_timer(1.0).timeout], ["_regen", 0.45, P(12, 15.0, 0.6), Vector3(0, 3.0, 0), 0.02, _wetter_pose.bind(1)], ["_nacht", 0.02, P(18, 13.5, 0.6), Vector3(0, 3.0, 0), 0.02, _wetter_pose.bind(2)],
		["_bogen", 0.45, P(14, 17.0, 0.6), Vector3(0, 5.0, 0), 0.12, _wetter_pose.bind(3)], ["", 0.45, P(8, 12.5, 0.2), Vector3(0, 3.4, 0), 0.1, _stell.bind(0)], ["_auf", 0.45, P(8, 14.5, 0.6), Vector3(0, 3.0, 0), 0.0, _stell.bind(3)]]


func _stell(k: int) -> void:
	setze_er(k, 0)
	auf = _soll()
	gross = STURM if k == 3 else 0.0
	force = 0
	laeuft = 0
	zeigen()
