extends "res://fernort.gd"
## Runde 215 (Idee 40): der Yeti sucht seine Socke. Er ist riesig, sehr nett und hat einen kalten Fuß. Ein roter Wollfaden führt von seinem Fuß durch den Wald
## zur Socke: darin schlafen zwei Affen wie in einer Hängematte. Zusammen herausziehen, auf dem Kopf zurücktragen, anziehen. Dann tanzt er, und der Boden hüpft mit.
## Jeden Camp-Tag ist eine andere Socke weg, die gefundenen hängen auf seiner Leine. Hat er warme Füße, wirft er jeden vor Freude in die Luft und fängt ihn wieder auf.
## prog.fern.yeti: {e: entdeckt, t: Camp-Tag mit warmen Füßen, st: Tag der Suche, sx, sz: Ort der Socke, n: gefundene Socken}

const PLATZ := AABB(Vector3(-4.4, 0, -4.4), Vector3(8.8, 5.6, 8.0))
const ZUG := 9                # so oft ziehen, zusammen
const KALT := ["Hu... hu... hu... mein Zeh ist ein Eiszapfen!", "Hast du meine Socke gesehen? Sie ist etwa so groß wie du.", "Der rote Faden gehört zu meiner Socke. Ich komme mit dem Fuß nicht mehr hinterher.", "Barfuß im Wald. Ich armer Yeti."]
const WARM := ["Warm! Warm! Sooo warm!", "Willst du fliegen? Ich fange dich auch auf!", "Ihr seid die besten kleinen Leute vom ganzen Wald.", "Ich habe Tee gekocht. In der Badewanne."]
const FAUL := ["Nur noch fünf Minuten ...", "He! Das ist unser Bett!", "Wer zieht denn da?", "Mama, das Bett bewegt sich!"]

var kopf: Node3D
var leib: Node3D
var arme: Array = []
var fuss_l: Node3D
var fuss_r: Node3D
var socke: Node3D             # die gesuchte, draußen oder auf dem Kopf
var socke_an: Node3D
var faden: MultiMeshInstance3D
var schlaf: Array = []
var leine: Array = []
var traeger := 0              # 0 = liegt noch
var gezogen := 0
var tanz := -1.0
var zieh_t := 9.0
var spruch_t := 5.0
var faden_fuer := Vector2i.ZERO


func _init() -> void:
	glb = "res://models/kuller216.glb"
	_fern("yeti", 3, 4.4, "Der Yeti mit dem kalten Fuß", "Lumi: Brrr, hörst du das Zähneklappern? Da friert jemand, der ziemlich groß sein muss.")
	eigen_bild = "sz_yeti"


## Ist in Zone 3 kein Platz, wohnt er in der nächsten
func suche(z: int, r: float) -> Dictionary:
	for k in 3:
		var o := super(z + k, r)
		if not o.is_empty():
			return o
	return {}


func warm() -> bool:
	return x("t") == tag()


func tag() -> int:
	return int(main.draussen.klima.tage()) + 1


func socken_ort() -> Vector3:
	return Vector3(x("sx") * 0.1, 0, x("sz") * 0.1)


# ---------------------------------------------------------------- Host

func host(_delta: float) -> void:
	if x("st") != tag() and entdeckt():
		_verstecken()
	if traeger > 0:
		var p = main._player(traeger)
		if p == null or p.global_position.distance_to(node.position) > 260.0:
			melde_stand(0, 0)


## Neue Socke für heute: 35 bis 60 m weg, wo kein Baum steht
func _verstecken() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tag() * 31 + int(main.season)
	var gut := Vector3.INF
	var meiden: Array = _meide(main.zone_at(node.position))
	for k in 90:
		var p: Vector3 = node.position + Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(34.0, 58.0)
		if _platz_frei(p, 2.2, main.zone_at(p), meiden) and Array(main._trees_near(p, 2.8)).is_empty():
			gut = p
			break
	if gut == Vector3.INF:
		gut = node.position + node.global_basis * Vector3(0, 0, -9.0)
	merke("sx", int(gut.x * 10.0))
	merke("sz", int(gut.z * 10.0))
	merke("st", tag())
	melde_stand(0, 0)


func melde_stand(s: int, g: int) -> void:
	stand.rpc(s, g)


@rpc("authority", "call_local", "reliable")
func stand(s: int, g: int) -> void:
	traeger = s
	gezogen = g


func fuer_neue(id: int) -> void:
	stand.rpc_id(id, traeger, gezogen)


## Die Socke liegt weit weg vom Yeti, darum prüft sie den Abstand selbst
@rpc("any_peer", "call_local", "reliable")
func req_socke() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not entdeckt() or warm() or traeger > 0 or x("st") != tag() or main._flat(p.global_position).distance_to(socken_ort()) > 6.0:
		return
	if Time.get_ticks_msec() - int(ms.get(s, -9999)) < 180:
		return
	ms[s] = Time.get_ticks_msec()
	gezogen += 1
	zug_fx.rpc(gezogen)
	if gezogen >= ZUG:
		melde_stand(s, gezogen)
		main._send_team(0, "%s trägt die Riesen-Socke zum Yeti!" % main._pname(s))


func tat(s: int, i: int) -> void:
	if i == 1 and traeger == s and not warm():
		merke("t", tag())
		merke("n", x("n") + 1)
		melde_stand(0, 0)
		melde("an")
		main._send_team(0, "Der Yeti hat wieder warme Füße! Haltet euch fest, er tanzt.")
		lohn(leute(26.0), "harz", 4, "Der Yeti drückt dich ganz fest.")
	elif i == 2 and warm():
		melde("wurf", [s])


@rpc("authority", "call_local", "reliable")
func zug_fx(n: int) -> void:
	gezogen = n
	zieh_t = 0.0
	if headless or socke == null:
		return
	var o := socken_ort() + Vector3(0, 1.6, 0)
	main.play_sfx("hk_aechz" if n % 3 == 0 else "quiek", o, -5.0, 0.8 + n * 0.05)
	if n % 3 == 1:
		main.float_text(o, tr(FAUL[(n / 3) % FAUL.size()]), Color(1, 0.95, 0.84), 52)
	if n >= ZUG:
		main.play_sfx("plumps", o, 0.0)
		main.play_sfx("br_affe", o, -2.0)
		main.chips(o, Color(0.9, 0.3, 0.3), 14)


# ---------------------------------------------------------------- Bauen

func aufbau() -> void:
	fern("YeFels", Vector3(0, 0, 0.6))
	leib = gelenk(Vector3(0, 0.9, 0))
	fern("YeLeib", Vector3.ZERO, leib)
	kopf = gelenk(Vector3(0, 3.0, -0.1), leib)
	fern("YeKopf", Vector3.ZERO, kopf)
	arme = []
	for s in [-1.5, 1.5]:
		var a := gelenk(Vector3(s, 2.4, -0.2), leib)
		fern("YeArm", Vector3.ZERO, a)
		arme.append(a)
	fuss_l = gelenk(Vector3(-0.85, 0, -2.2))
	fern("YeFuss", Vector3.ZERO, fuss_l)
	fuss_r = gelenk(Vector3(0.85, 0, -2.2))
	fern("YeSocke0", Vector3.ZERO, fuss_r)
	socke_an = gelenk(Vector3.ZERO, fuss_l)
	saeule(1.9, 4.6, Vector3(0, 0, 0.4))
	saeule(0.8, 1.4, Vector3(-0.85, 0, -2.0))
	saeule(0.8, 1.4, Vector3(0.85, 0, -2.0))
	# Leine mit den gefundenen Socken
	for x_ in [-3.9, 3.9]:
		fk.kiste(drin, Vector3(0.18, 3.0, 0.18), Vector3(x_, 1.5, 2.9), Color(0.5, 0.33, 0.2))
	fk.kiste(drin, Vector3(7.8, 0.04, 0.04), Vector3(0, 2.85, 2.9), Color(0.95, 0.9, 0.8))
	leine = []
	for i in 5:
		var h := gelenk(Vector3(-3.2 + i * 1.6, 2.85, 2.9))
		var m := fern("YeSocke%d" % (i % 3), Vector3(0, -1.0, 0), h, 0.46)
		m.rotation.y = PI * 0.5
		leine.append(h)
	# die Socke im Wald
	socke = Node3D.new()
	drin.add_child(socke)
	socke.top_level = true
	schlaf = []
	for i in 2:
		schlaf.append(FIG.bauen(main, socke, "affe", Vector3(0, 0.75, -0.5 + i * 0.95), PI * 0.5))
	faden = MultiMeshInstance3D.new()
	faden.top_level = true
	drin.add_child(faden)
	faden_fuer = Vector2i.ZERO
	_socken()


func _muster() -> int:
	return tag() % 3


var muster_da := -1
func _socken() -> void:
	muster_da = _muster()
	for c in socke_an.get_children():
		c.queue_free()
	fern("YeSocke%d" % muster_da, Vector3.ZERO, socke_an)
	for c in socke.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	var m := fern("YeSocke%d" % muster_da, Vector3.ZERO, socke)
	m.rotation.x = -1.45   # sie liegt lang
	m.position = Vector3(0, 0.55, 1.0)


func _faden_legen() -> void:
	faden_fuer = Vector2i(x("sx"), x("sz"))
	var von := wo(Vector3(-0.85, 0.05, -3.2))
	var bis := socken_ort()
	var n := int(von.distance_to(bis) / 0.6)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(0.09, 0.05, 0.72)
	mm.mesh = b
	mm.instance_count = n
	var quer := (bis - von).cross(Vector3.UP).normalized()
	var pkt := func(i: int) -> Vector3:
		var u := float(i) / n
		return von.lerp(bis, u) + quer * (2.4 * sin(u * 11.0) + 0.7 * sin(u * 37.0)) * sin(u * PI) + Vector3(0, 0.07, 0)
	for i in n:
		var p: Vector3 = pkt.call(i)
		var q: Vector3 = pkt.call(i + 1)
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(q - p, Vector3.UP), (p + q) * 0.5))
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.88, 0.2, 0.2)
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	faden.multimesh = mm
	faden.material_override = s
	faden.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	faden.global_transform = Transform3D.IDENTITY


# ---------------------------------------------------------------- Bild

func fx(was: String, d: Array) -> void:
	match was:
		"an":
			tanz = 0.0
			sagen(tr("WARM! WARM! WARM!"), Vector3(0, 6.2, -0.5), 5.0)
			ton("br_tief", Vector3(0, 3, 0), 2.0, 0.8)
			ton("applaus", Vector3(0, 3, 0), -4.0)
			main.confetti_at(wo(Vector3(0, 4, -2)))
		"wurf":
			var p = main._player(int(d[0]))
			tanz = maxf(tanz, 6.0) if tanz >= 0.0 else 6.0
			ton("br_tief", Vector3(0, 3, 0), -2.0, 1.1)
			ton("huiii", Vector3(0, 3, 0), -4.0)
			if p == main.local_player:
				hopp(17.0)


func bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if muster_da != _muster():
		_socken()
	var w := warm()
	socke_an.visible = w
	fuss_l.get_child(0).visible = not w
	for i in leine.size():
		leine[i].visible = i < x("n")
		leine[i].rotation.x = 0.12 * sin(t * 1.7 + i)
	var n := naechster(18.0)
	var blick := clampf(atan2(-n.x, -(n.z + 0.5)), -0.8, 0.8) if n != Vector3.INF and n.z < 2.0 else 0.25 * sin(t * 0.4)
	kopf.rotation.y = lerp_angle(kopf.rotation.y, blick, minf(delta * 3.0, 1.0))
	leib.position.y = 0.9
	leib.scale = Vector3(1.0, 1.0 + 0.012 * sin(t * 1.6), 1.0)
	if tanz >= 0.0:
		tanz += delta
		var takt := fmod(tanz, 0.62)
		var hoch := sin(takt / 0.62 * PI)
		var li := int(tanz / 0.62) % 2 == 0
		fuss_l.position.y = 0.75 * hoch if li else 0.0
		fuss_r.position.y = 0.0 if li else 0.75 * hoch
		leib.rotation.z = (0.09 if li else -0.09) * hoch
		leib.position.y = 0.9 + 0.2 * hoch
		for i in 2:
			arme[i].rotation = Vector3(-1.2 - 0.5 * hoch, 0, (0.5 if i == 0 else -0.5) * hoch)
		if takt < delta:
			ton("bumm", Vector3(-0.8 if li else 0.8, 0, -2), -4.0, 0.7)
			main._shake_near(wo(Vector3.ZERO), 0.12, 20.0)
			var ich := ich_hier()
			if Vector2(ich.x, ich.z).length() < 15.0 and main.local_player.is_on_floor() and tanz > 0.7:
				hopp(5.0)
		if tanz > 9.0:
			tanz = -1.0
			leib.rotation.z = 0.0
	elif w:
		fuss_l.position.y = 0.0
		fuss_l.rotation.x = 0.1 * maxf(0.0, sin(t * 4.0))
		fuss_r.rotation.x = 0.1 * maxf(0.0, -sin(t * 4.0))
		for i in 2:
			arme[i].rotation = arme[i].rotation.lerp(Vector3(0.05, 0, 0), minf(delta * 4.0, 1.0))
	else:   # er friert: zittert, reibt den Fuß
		leib.rotation.z = 0.012 * sin(t * 31.0)
		fuss_l.rotation.z = 0.05 * sin(t * 27.0)
		fuss_l.position.y = 0.12 + 0.04 * sin(t * 2.0)
		arme[0].rotation = Vector3(0.35 + 0.14 * sin(t * 7.0), 0.35, 0)
		arme[1].rotation = Vector3(0.3 - 0.14 * sin(t * 7.0), -0.45, 0)
	spruch_t -= delta
	if spruch_t <= 0.0 and n != Vector3.INF and tanz < 0.0:
		spruch_t = randf_range(9.0, 14.0)
		sagen(tr((WARM if w else KALT).pick_random()), Vector3(0, 5.9, -0.6), 5.0)
		ton("br_tief", Vector3(0, 3, 0), -8.0, 1.0)
	# die Socke draußen
	zieh_t += delta
	var such: bool = entdeckt() and not w and x("st") == tag()
	socke.visible = such
	faden.visible = such and traeger == 0
	if not such:
		return
	if faden_fuer != Vector2i(x("sx"), x("sz")):
		_faden_legen()
	var liegt := traeger == 0
	for i in 2:
		schlaf[i].n.visible = liegt
		schlaf[i].k.rotation.x = -1.2
		schlaf[i].n.position.y = 0.8 + 0.03 * sin(t * 2.0 + i)
	if liegt:
		var zieh := maxf(0.0, 1.0 - zieh_t * 3.0)
		socke.global_transform = Transform3D(Basis(Vector3.UP, 0.6 + 0.12 * sin(zieh_t * 30.0) * zieh), socken_ort() + Vector3(0, 0.05, 0)).scaled_local(Vector3(1.0, 1.0, 1.0 + 0.3 * zieh + gezogen * 0.03))
	else:
		var p = main._player(traeger)
		if p:
			socke.global_transform = Transform3D(Basis(Vector3.UP, p.model.global_rotation.y), p.global_position + Vector3(0, 1.75 + 0.05 * sin(t * 9.0), 0))


# ---------------------------------------------------------------- Benutzen

func target(p: Vector3) -> Array:
	if drin == null or not entdeckt():
		return []
	if not warm():
		if traeger == main._my_id() and main._flat(p).distance_to(main._flat(node.position)) < 8.5:
			return ["an"]
		if traeger == 0 and x("st") == tag() and main._flat(p).distance_to(socken_ort()) < 5.0 and fk.schaut(socken_ort() + Vector3(0, 0.7, 0), 5.0, 0.6):
			return ["zieh"]
		return ["frag"] if traeger == 0 and fk.schaut(wo(Vector3(0, 2.2, -1.0)), 7.5, 0.7) else []
	return ["wurf"] if tanz < 0.0 and fk.schaut(wo(Vector3(0, 2.2, -1.0)), 7.5, 0.7) else []


func prompt(t: Array) -> String:
	match t[0]:
		"an":
			return "[E] Dem Yeti die Socke anziehen"
		"zieh":
			return "[E] An der Riesen-Socke ziehen! (%d von %d)" % [gezogen, ZUG]
		"wurf":
			return "[E] Den Yeti drücken (gut festhalten!)"
	return "[E] Den Yeti fragen, was los ist"


func use(t: Array) -> void:
	match t[0]:
		"an":
			will(1)
		"zieh":
			req_socke.rpc_id(1)
		"wurf":
			will(2)
		"frag":
			sagen(tr("Siehst du den roten Faden? An seinem Ende ist meine Socke. Allein komme ich nicht hoch, sonst fällt der Berg um."), Vector3(0, 5.9, -0.6), 7.0)
			ton("br_tief", Vector3(0, 3, 0), -6.0, 1.1)


# ---------------------------------------------------------------- Prüfen

func probe() -> Array:
	var f := []
	_verstecken()
	if x("st") != tag() or socken_ort().distance_to(main._flat(node.position)) < 5.0:
		f.append("yeti: Socke nicht versteckt")
	var weit: float = socken_ort().distance_to(main._flat(node.position))
	bild(0.1)
	main.local_player.global_position = socken_ort() + Vector3(1.5, 0.2, 0)
	for k in ZUG:
		ms.clear()
		req_socke()
	if traeger != main._my_id():
		f.append("yeti: Socke geht nicht ab (%d)" % gezogen)
	main.local_player.global_position = wo(Vector3(0, 0.2, -5.0))
	tat(main._my_id(), 1)
	if not warm() or x("n") != 1 or traeger != 0:
		f.append("yeti: Fuß bleibt kalt")
	print("YETI Zone %d, Socke %.0f m weg" % [main.zone_at(node.position), weit])
	tanz = -1.0
	return f


func bilder() -> Array:
	return [["yeti_kalt", Vector3(3.2, 0.2, -10.5), Vector3(0, 2.0, 0), 0.42, func():
			merke("e", 1)
			_verstecken()
			spruch_t = 0.0, 0.16],
		["yeti_warm", Vector3(-3.0, 0.2, -10.5), Vector3(0, 2.0, 0), 0.42, func():
			merke("t", tag())
			merke("n", 4)
			melde("an"), 0.16]]


func posen() -> void:
	super()
	main.shot_posen.append(["yeti_wald", func():
		merke("t", 0)
		await get_tree().create_timer(0.5).timeout
		main._pose(socken_ort() + Vector3(3.5, 0.2, 4.5), socken_ort(), -0.1)
		await get_tree().create_timer(2.0).timeout])
