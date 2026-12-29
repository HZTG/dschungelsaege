extends "res://fern216.gd"
## Runde 219 "Zonen 13 bis 25": Grundlage für dreizehn kleine Szenen am Weg, je Zone eine. Jeder Ort steht dort, wo auf den Wegen der Zone am
## längsten nichts kommt (suche). Man macht ein paar Mal mit [E] mit, dann kommt der Höhepunkt, danach geht es mit etwas Neuem wieder von vorn los:
##   13 fern_panda   Weltmeisterschaft im Nichtstun     14 fern_igel    der Straßenkehrer und sein Laubhaufen   15 fern_krebse  Wohnungstausch der Einsiedlerkrebse
##   16 fern_sauna   Aufguss beim Salamander            17 fern_kraehen Trauerfeier für ein Butterbrot          18 fern_optiker der kurzsichtige Optiker
##   19 fern_klo     Schlange vor dem Pilz-Klo          20 fern_echo    das freche Echo                         21 fern_karate  Karate mit Meister Maus
##   22 fern_statue  die lebende Statue                 23 fern_tv      Sternen-Fernsehen                       24 fern_esel    das echte Einhorn
##   25 fern_zoll    Zoll an der Uralt-Grenze
## Der Host zählt. Stand: prog.fern.<Art> {s: wie weit gerade, n: wie oft ganz erlebt}

signal gehoert(was: String, d: Array)   # jede Meldung vom Host, auch ohne Bild (zonen2_zweit.gd)

const MODELL := preload("res://modelle_spaet.gd")
const NAH := 72.0
const RUHIG := 150.0          # so lange nichts Neues in der Zone, dann zeigt Lumi hin
const WEG_SICHT := 24.0       # so weit vom Weg sieht man einen Ort noch
const DINGE_S := 45.0         # Sichtweite kleiner Teile

var schritte := 4             # so oft [E], das letzte Mal ist der Höhepunkt
var pause := 2.2              # Sekunden zwischen zwei Mal
var ende_s := 9.0             # so lange dauert der Höhepunkt
var fokus := Vector3(0, 1.0, -0.6)
var reich := 3.8
var danke := ""               # Satz zum Dankeschön
var gabe := "harz"
var sperre := 0.0             # alle: gerade läuft etwas
var frei_ab := 0.0            # Host
var wesen := []
var plauder := 4.0
var fest_ := []               # was sich nie bewegt, kommt in ein Netz
var bote_ := []               # [Tier oder Ding, Stimme, Höhe, was er unterwegs sagt]
var lauf := {}                # der Bote, der gerade da ist: {n, w, b: Blase, t, ziel}


func _spaet(a: String, zone: int, r: float, nm: String, satz: String) -> void:
	_neu(a, zone, r, nm, satz, "z%d" % zone)
	sicht = NAH
	ruf_spaet = RUHIG


## Alles in Zone z, wozu man stehen bleibt: Entdeckungen, Orte, Leute, Musiker, Ecken
static func sehenswert(m: Node, z: int, ohne := []) -> Array:
	var sp: Node = m.draussen.spaet
	var f: Node = m.funktionen
	var o := []
	for k in sp.DINGE:
		if sp.zn(k) == z:
			o.append(sp.ort(k).p)
	var ww: Dictionary = sp.wald_orte()
	for k in ww:
		if int(sp.WALDWUNSCH[k][0]) == z:
			o.append(ww[k].p)
	for x_ in f.module:
		if x_.get("wild") and int(x_.wild) == z and not x_ in ohne and x_.node and m.prog.get("fk_platz", {}).has(str(x_.node.name)):
			var q: Array = m.prog.fk_platz[str(x_.node.name)]
			o.append(Vector3(q[0], 0, q[1]))
	o.append(f.zonenleute.ort(z).p)
	o.append(f.musikanten.pos(z))
	for k in m.draussen.ecken.kreise():
		if m.zone_at(k[0]) == z:
			o.append(k[0])
	return o


static func am_weg(m: Node, k: int, q: float) -> Vector3:
	return m._at_q(m.trail_angle(k, m._eucl_c(m._at_q(m.trail_angle(k, q), q))), q)


## Zuerst ein Weg, an dem in dieser Zone noch gar nichts steht, dort möglichst weit weg von allem anderen
func suche(z: int, r: float) -> Dictionary:
	var meiden := _meide(z)
	var da := sehenswert(main, z, [self])
	var best := {}
	var gut := -INF
	for k in main.TRAILS:
		var leer: bool = range(0, 11).all(func(t):
			var w: Vector3 = main._flat(am_weg(main, k, lerpf(main.ZR[z - 1], main.ZR[z], t / 10.0)))
			return da.all(func(o): return main._flat(o).distance_to(w) > WEG_SICHT))
		for f in [0.24, 0.32, 0.4, 0.48, 0.56, 0.64, 0.72]:
			var weg := am_weg(main, k, lerpf(main.ZR[z - 1], main.ZR[z], f))
			var a: float = main.trail_angle(k, main._eucl_c(weg))
			var quer := Vector3(-sin(a), 0, cos(a))
			for seite in [1.0, -1.0]:
				var p: Vector3 = weg + quer * seite * (r + 3.0)
				if not _platz_frei(p, r, z, meiden):
					continue
				var luft := 60.0
				for o in da:
					luft = minf(luft, main._flat(p).distance_to(main._flat(o)))
				var n: int = main._trees_near(p, r + 2.0).size()
				var wert := luft - n * 1.5 + (100.0 if leer else 0.0)
				if wert > gut:
					gut = wert
					best = {"p": p, "ry": atan2(quer.x * seite, quer.z * seite), "baeume": n}
	return best if not best.is_empty() else super(z, r)


# ---------------------------------------------------------------- Bauen

func teil(nm: String, pos := Vector3.ZERO, eltern: Node3D = null, gr := 1.0, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = MODELL.netz(nm)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = sicht + 30.0
	if mi.mesh.get_aabb().size.length() * gr < 1.9:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = DINGE_S
	(eltern if eltern else drin).add_child(mi)
	return mi


## Ein Teil, das für immer so stehen bleibt
func fest(nm: String, pos := Vector3.ZERO, gr := 1.0, ry := 0.0) -> void:
	fest_.append([nm, Transform3D(Basis(Vector3.UP, ry) * gr, pos)])


## Ein Tier auf zwei Beinen. Rückgabe: {n, k: Kopf, al, ar: Arme, was: Haltung ...}
func tier(art_: String, pos: Vector3, ry := 0.0, gr := 1.0, stimme := "br_tier", hoch := 1.0, eltern: Node3D = null) -> Dictionary:
	var n := gelenk(pos, eltern)
	n.rotation.y = ry
	n.scale = Vector3.ONE * gr
	var dick: float = MODELL.TIERE[art_].get("dick", 1.0)
	var w := {"n": n, "rumpf": teil("t_%s_rumpf" % art_, Vector3.ZERO, n), "k": gelenk(Vector3(0, 0.98, 0), n), "al": gelenk(Vector3(-0.27 * dick, 0.86, 0), n), "ar": gelenk(Vector3(0.27 * dick, 0.86, 0), n),
		"was": "steht", "p": pos, "gr": gr, "t": randf() * TAU, "red": 0.0, "stimme": stimme, "hoch": hoch, "hut": 1.75, "blick": Vector3.INF, "neig": Vector3.ZERO, "ry": ry}
	teil("t_%s_kopf" % art_, Vector3.ZERO, w.k)
	for a in ["al", "ar"]:
		teil("t_%s_arm" % art_, Vector3.ZERO, w[a])
	if eltern == null:
		wesen.append(w)
	return w


func rede(w: Dictionary, text: String, sek := 3.4) -> void:
	w.red = sek
	sagen(text, _oben(w), sek)
	ton(w.stimme, w.n.position + Vector3(0, 1, 0), 1.0, w.hoch)


func _oben(w: Dictionary) -> Vector3:
	return node.global_transform.affine_inverse() * w.k.global_transform * Vector3(0, w.hut - 0.98, 0)


## Haltungen: [Kopf, Arm links, Arm rechts, Rumpf, Hüpfen]
func _haltung(w: Dictionary) -> Array:
	var t: float = w.t
	match w.was:
		"jubel":
			return [Vector3(0.25, 0, 0.1 * sin(t * 6.0)), Vector3(2.7 + 0.3 * sin(t * 12.0), 0, -0.4), Vector3(2.7 - 0.3 * sin(t * 12.0), 0, 0.4), Vector3.ZERO, 0.22 * absf(sin(t * 7.0))]
		"lacht":
			return [Vector3(0.45 + 0.06 * sin(t * 22.0), 0, 0), Vector3(0.9, 0, 0.55), Vector3(0.9, 0, -0.55), Vector3(0.1 + 0.05 * sin(t * 22.0), 0, 0), 0.03 * absf(sin(t * 11.0))]
		"traurig":
			return [Vector3(-0.5 + 0.05 * sin(t * 2.0), 0, 0), Vector3(0.35, 0, 0.3), Vector3(0.35, 0, -0.3), Vector3(-0.08, 0, 0), 0.0]
		"heult":
			return [Vector3(0.5, 0, 0.12 * sin(t * 5.0)), Vector3(1.9, 0, 0.5), Vector3(1.9, 0, -0.5), Vector3(0.08 * sin(t * 9.0), 0, 0), 0.05 * absf(sin(t * 9.0))]
		"wut":
			return [Vector3(-0.1, 0.25 * sin(t * 13.0), 0), Vector3(2.0 + 0.5 * sin(t * 15.0), 0, -0.6), Vector3(2.0 - 0.5 * sin(t * 15.0), 0, 0.6), Vector3(-0.12, 0, 0.05 * sin(t * 15.0)), 0.16 * absf(sin(t * 10.0))]
		"schlaf":
			return [Vector3(-0.35 + 0.08 * sin(t * 1.3), 0, 0.2), Vector3(0.25, 0, 0.5), Vector3(0.25, 0, -0.5), Vector3(0.02 * sin(t * 1.3), 0, 0), 0.0]
		"stolz":
			return [Vector3(0.22, 0.2 * sin(t * 1.2), 0), Vector3(0.0, 0, -0.75), Vector3(0.0, 0, 0.75), Vector3(0.05, 0, 0), 0.0]
		"zeigt":
			return [Vector3(0, 0, 0.05 * sin(t * 3.0)), Vector3(0.1, 0, -0.2), Vector3(1.55 + 0.12 * sin(t * 5.0), 0, 0.25), Vector3.ZERO, 0.0]
		"haende":   # etwas vor sich halten
			return [Vector3(-0.12, 0, 0), Vector3(1.25, 0, 0.25), Vector3(1.25, 0, -0.25), Vector3.ZERO, 0.0]
		"schaemt":
			return [Vector3(-0.25, 0.35 * sin(t * 1.5), 0), Vector3(1.8, 0, 0.6), Vector3(1.8, 0, -0.6), Vector3(-0.05, 0, 0.04 * sin(t * 4.0)), 0.0]
		"fegt":
			return [Vector3(-0.25, 0, 0), Vector3(0.9 + 0.25 * sin(t * 4.0), 0, 0.45), Vector3(0.75 + 0.35 * sin(t * 4.0), 0, -0.35), Vector3(-0.08, 0.22 * sin(t * 4.0), 0), 0.02 * absf(sin(t * 4.0))]
		"zappelt":
			return [Vector3(0.1 * sin(t * 9.0), 0, 0.1 * sin(t * 7.0)), Vector3(0.5, 0, 0.5), Vector3(0.5, 0, -0.5), Vector3(0, 0, 0.09 * sin(t * 9.0)), 0.06 * absf(sin(t * 9.0))]
	return [Vector3(0.03 * sin(t * 1.7), 0, 0), Vector3(0.08 * sin(t * 1.7), 0, -0.14), Vector3(-0.08 * sin(t * 1.7), 0, 0.14), Vector3.ZERO, 0.0]


func leben(w: Dictionary, delta: float) -> void:
	w.t += delta
	w.red = maxf(0.0, w.red - delta)
	var h := _haltung(w)
	var g := minf(1.0, delta * 11.0)
	var k: Vector3 = h[0]
	if w.red > 0.0:
		k.x += 0.09 * sin(w.t * 17.0)
	if w.blick != Vector3.INF:
		var v: Vector3 = w.n.global_transform.affine_inverse() * wo(w.blick)
		k.y += clampf(atan2(-v.x, -v.z), -1.0, 1.0)
	w.k.rotation = w.k.rotation.lerp(k, g)
	w.al.rotation = w.al.rotation.lerp(h[1], g)
	w.ar.rotation = w.ar.rotation.lerp(h[2], g)
	w.rumpf.rotation = w.rumpf.rotation.lerp(h[3], g)
	w.n.rotation = Vector3(lerpf(w.n.rotation.x, w.neig.x, g), lerp_angle(w.n.rotation.y, w.ry + w.neig.y, g), lerpf(w.n.rotation.z, w.neig.z, g))
	w.n.scale = Vector3.ONE * w.gr * Vector3(1.0, 1.0 + 0.012 * sin(w.t * 2.1), 1.0)
	if not w.has("springt"):
		w.n.position = w.p + Vector3(0, h[4] * w.gr, 0)


## Im Bogen woanders hin, danach f()
func huepf(w: Dictionary, nach: Vector3, hoch := 1.2, sek := 0.6, f := Callable()) -> void:
	w["springt"] = true
	wurf(w.n, nach, hoch, sek, func():
		w.p = nach
		w.erase("springt")
		if f.is_valid():
			f.call())


## Ein Ding im Bogen (Orte im Ort)
func wurf(n: Node3D, nach: Vector3, hoch := 1.0, sek := 0.6, f := Callable()) -> void:
	var von := n.position
	var tw := n.create_tween()
	tw.tween_method(func(t: float): n.position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * hoch, 0), 0.0, 1.0, sek)
	if f.is_valid():
		tw.tween_callback(f)


## Dicke weiche Schwaden, die aufsteigen und verschwinden
func wolken(pos: Vector3, n := 5, breit := 0.8, gr := 0.5) -> void:
	if headless:
		return
	for i in n:
		var m := teil("d_wolke", pos + Vector3(randf_range(-breit, breit), randf_range(0.0, 0.3), randf_range(-breit, breit) * 0.6), null, gr * 0.3)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := m.create_tween()
		tw.tween_interval(0.07 * i)
		tw.tween_property(m, "scale", Vector3.ONE * gr * randf_range(0.8, 1.3), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "position:y", pos.y + randf_range(0.9, 1.7), 1.5)
		tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.5)
		tw.tween_callback(m.queue_free)


## Was der eigene Spieler oder ein Freund ruft: Blase über ihm
func spieler_sagt(s: int, text: String, sek := 2.0) -> void:
	var p = main._player(s)
	if p:
		sagen(text, node.global_transform.affine_inverse() * p.global_position + Vector3(0, 2.3, 0), sek)


func tafel(text: String, pos: Vector3, ry := 0.0, breit := false, size := 34, farbe := Color(0.36, 0.16, 0.08)) -> Label3D:
	fest("d_tafel_%d" % int(breit), pos, 1.0, ry)
	var t := gelenk(pos)
	t.rotation.y = ry
	var l: Label3D = fk.schild(t, text, Vector3(0, 1.5 if breit else 1.25, -0.1), size, farbe, PI)
	l.visibility_range_end = DINGE_S
	return l


# ---------------------------------------------------------------- Der Bote: an jedem anderen Weg der Zone kommt ab und zu jemand von hier vorbei

## Host (waldregie.gd): Spieler p läuft weit weg auf einem anderen Weg herum, schick ihm jemanden entgegen
func bote(p: Node) -> bool:
	if node == null or not node.visible or main._flat(p.global_position).distance_to(node.position) < 45.0:
		return false
	var o: Vector3 = fk.waldregie.buehne(p.global_position, 9.0, 16.0, 0.8, Vector3(-sin(p.yaw), 0, -cos(p.yaw)))
	if o == Vector3.INF:
		return false
	bote_fx.rpc(o, p.peer_id)
	return true


@rpc("authority", "call_local", "reliable")
func bote_fx(o: Vector3, s: int) -> void:
	var p = main._player(s)
	if headless or p == null or not lauf.is_empty() or main._flat(main.local_player.global_position).distance_to(o) > 55.0:
		return
	var n := Node3D.new()
	main.add_child(n)
	n.position = o
	var w := {}
	if str(bote_[0]).begins_with("d_"):
		teil(bote_[0], Vector3.ZERO, n, 1.3)
	else:
		w = tier(bote_[0], Vector3.ZERO, 0.0, 1.0, bote_[1], bote_[2], n)
	var hin: Vector3 = main._flat(p.global_position)
	var b: Label3D = fk.blase(n, 2.1)
	lauf = {"n": n, "w": w, "b": b, "t": 0.0, "ziel": hin + (o - hin).normalized() * 2.6, "s": 0}
	main.chips(o + Vector3(0, 0.3, 0), Color(0.45, 0.65, 0.3), 16)
	main.play_sfx("raschel", o, 2.0)


func _laeufer(delta: float) -> void:
	var n: Node3D = lauf.n
	lauf.t += delta
	var ziel_: Vector3 = lauf.ziel
	var d: Vector3 = ziel_ - main._flat(n.position)
	var rennt: bool = d.length() > 0.2 and lauf.t < 16.0
	if rennt:
		n.position += d.normalized() * minf(d.length(), delta * 4.2)
		n.position.y = 0.22 * absf(sin(lauf.t * 11.0))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 9.0))
	else:
		n.position.y = 0.04 * absf(sin(lauf.t * 6.0))
		if lauf.s == 0:
			lauf.s = 1
			lauf.t = 5.0
			lauf.b.text = bote_[3]
			lauf.b.visible = true
			main.play_sfx(bote_[1], n.position + Vector3(0, 1, 0), 2.0, bote_[2])
			if main._flat(main.local_player.global_position).distance_to(n.position) < 14.0 and fk.wegvogel.ziel == Vector3.INF:
				fk.wegvogel.zeig(node.position)
		elif lauf.s == 1 and lauf.t > 10.0:
			lauf.s = 2
			lauf.b.visible = false
			lauf.ziel = main._flat(n.position) + main._flat(node.position - n.position).normalized() * 7.0
		elif lauf.s == 2:
			main.chips(n.position + Vector3(0, 0.5, 0), Color(0.45, 0.65, 0.3), 20)
			main.play_sfx("pop", n.position, 0.0)
			n.queue_free()
			lauf = {}
			return
	if not lauf.w.is_empty():
		lauf.w.was = "zappelt" if rennt else "zeigt"
		leben(lauf.w, delta)


func _process(delta: float) -> void:
	super(delta)
	if not lauf.is_empty():
		_laeufer(delta)


# ---------------------------------------------------------------- Ablauf

func aufbau() -> void:
	wesen = []
	fest_ = []
	sperre = 0.0
	bauen_()
	if not fest_.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = MODELL.fest(fest_)
		mi.material_override = main.zonen.blick_stoff
		mi.visibility_range_end = sicht + 30.0
		drin.add_child(mi)
	for w in wesen:
		leben(w, 1.0)


func bild(delta: float) -> void:
	sperre = maxf(0.0, sperre - delta)
	var nah := naechster(11.0)
	for w in wesen:
		if w.was in ["steht", "stolz", "zeigt"]:
			w.blick = nah if nah != Vector3.INF else Vector3.INF
		leben(w, delta)
	regung(delta)
	plauder -= delta
	if plauder < 0.0:
		plauder = randf_range(9.0, 15.0)
		if nah != Vector3.INF and sperre <= 0.0 and _blase_t <= 0.0:
			plaudern()


func tat(s: int, i: int) -> void:
	if uhr < frei_ab or not darf(s, i):
		return
	var st := x("s") + 1
	if st < schritte:
		frei_ab = uhr + pause
		merke("s", st)
		melde("s", [st, x("n"), s, i])
		return
	frei_ab = uhr + ende_s
	fertig(s, i)


## Host: der Höhepunkt
func fertig(s: int, i := 0, wer := leute(radius + 6.0)) -> void:
	merke("s", 0)
	merke("n", x("n") + 1)
	melde("ende", [x("n") - 1, s, i])
	lohn(wer, gabe, 2, danke)


@rpc("authority", "call_local", "reliable")
func fx_rpc(was: String, d: Array) -> void:
	gehoert.emit(was, d)
	super(was, d)


func fx(was: String, d: Array) -> void:
	match was:
		"s":
			sperre = pause
			plauder = maxf(plauder, 8.0)
			schritt(int(d[0]), int(d[1]), int(d[2]), int(d[3]))
		"ende":
			sperre = ende_s
			plauder = ende_s + 5.0
			ende(int(d[0]), int(d[1]), int(d[2]))
		_:
			extra(was, d)


func target(p: Vector3) -> Array:
	if drin == null or sperre > 0.0:
		return []
	var w := wo(fokus)
	return [art, 0] if main._flat(p).distance_to(main._flat(w)) < reich and fk.schaut(w, reich, 0.6) else []


func prompt(_t: Array) -> String:
	return "[E] " + tr(wort(x("s")))


func use(t: Array) -> void:
	will(int(t[1]))


func jubel_ende(pos: Vector3) -> void:
	ton("fanfare", Vector3.ZERO, -3.0)
	main.confetti_at(wo(pos))


# ---------------------------------------------------------------- Das füllt jeder Ort aus

func bauen_() -> void:
	pass


func regung(_delta: float) -> void:
	pass


## Was steht neben [E], wenn schon st Mal gedrückt wurde?
func wort(_st: int) -> String:
	return ""


func darf(_s: int, _i: int) -> bool:
	return true


func schritt(_st: int, _n: int, _s: int, _i: int) -> void:
	pass


func ende(_n: int, _s: int, _i: int) -> void:
	pass


func extra(_was: String, _d: Array) -> void:
	pass


func plaudern() -> void:
	pass


# ---------------------------------------------------------------- Prüfen

func probe() -> Array:
	for runde in 2:
		for k in schritte:
			frei_ab = 0.0
			tat(1, 0)
			bild(0.1)
	return [] if x("n") == 2 and x("s") == 0 else ["%s: %d Mal, Schritt %d" % [art, x("n"), x("s")]]


## Bild: Stand st herstellen, dann einmal drücken
func gestellt(st: int, warten := 0.9) -> Callable:
	return func():
		merke("s", st)
		frei_ab = 0.0
		tat(1, 0)
		await get_tree().create_timer(warten).timeout


func bilder() -> Array:
	return [[art, Vector3(1.2, 0, -5.4), Vector3(0, 1.3, 0), 0.45, gestellt(1), 0.1], [art + "_ende", Vector3(-1.2, 0, -4.6), Vector3(0, 1.3, 0), 0.45, gestellt(schritte - 1, 1.6), 0.1]]


## Zu jedem Bild: wie viele Zeichen-Aufrufe die Welt braucht und wie viele davon dieser Ort
func posen() -> void:
	var ab: int = main.shot_posen.size()
	super()
	for i in range(ab, main.shot_posen.size()):
		var cb: Callable = main.shot_posen[i][1]
		main.shot_posen[i][1] = func():
			await cb.call()
			var ruf := [[], []]
			for v in 10:   # hin und her, sonst zählt mit, was in der Welt gerade dazukommt
				drin.visible = v % 2 == 0
				for k in 3:
					await get_tree().process_frame
				ruf[v % 2].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			drin.visible = true
			for v in 2:
				ruf[v].sort()
				ruf[v] = ruf[v][2]
			print("SPAETORT z%d %s zeichnen=%d davon eigen=%d (%.1f %%)" % [wild, main.shot_posen[i][0], ruf[0], ruf[0] - ruf[1], 100.0 * (ruf[0] - ruf[1]) / ruf[1]])
	main.shot_posen.append(["ik_" + art, func():   # TEMP
		var k: Array = {"panda": [Vector3(0.9, 0, -2.6), Vector3(0, 0.9, 0.3)], "igel": [Vector3(-1.2, 0, -3.4), Vector3(-1.1, 0.8, 0)], "krebse": [Vector3(-2.4, 0, -2.4), Vector3(-2.2, 0.6, 0.3)], "sauna": [Vector3(0.5, 0, -3.4), Vector3(0.6, 1.1, 0)], "kraehen": [Vector3(0, 0, -3.2), Vector3(0, 1.1, 0.3)], "optiker": [Vector3(0, 0, -2.7), Vector3(0, 1.3, 0.5)], "klo": [Vector3(0.3, 0, -3.2), Vector3(0.3, 1.1, 0.5)], "echo": [Vector3(0, 0, -4.2), Vector3(0, 1.4, 0)], "karate": [Vector3(1.0, 0, -2.7), Vector3(1.2, 1.1, 0.7)], "statue": [Vector3(0.4, 0, -3.4), Vector3(0, 1.8, 0)], "tv": [Vector3(0, 0, -0.3), Vector3(0, 1.5, 2.2)], "esel": [Vector3(0, 0, -3.2), Vector3(0, 1.5, 0)], "zoll": [Vector3(-1.6, 0, -2.3), Vector3(-1.7, 1.5, 0.6)]}[art]
		main._pose(wo(k[0]), wo(k[1]), 0.0)
		await get_tree().create_timer(16.0).timeout
		if art == "statue":
			call("_stehen", 1)
		plauder = 99.0
		_blase_t = 0.01
		main.local_player.hand.visible = false
		main._pose(wo(k[0]), wo(k[1]), 0.0)
		await get_tree().create_timer(0.3).timeout])
