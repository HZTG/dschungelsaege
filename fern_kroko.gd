extends "res://fernort.gd"
## Runde 215, Zone 10: Krokodil Knirsch hat Zahnweh. Acht Zähne putzen (die Bürste wandert, [E] im richtigen Moment), dann den Splitter ziehen: Plopp!
## Danach ist er euer größter Fan: Er tanzt, und ab und zu taucht er mit seinem Schild neben jemandem im Wald auf und jubelt.
## Jeden Camp-Tag hat er wieder genascht. Der Host zählt. Stand: prog.fern.kroko {d: Tag, m: saubere Zähne, z: am Splitter gezogen, g: wie oft gesund}

const PLATZ := AABB(Vector3(-3.4, 0, -5.4), Vector3(6.8, 3.4, 12.0))
const LEIB := Vector3(0, 0, 1.6)
const KIEFER := Vector3(0, 0.62, -1.5)      # am Leib
const ZUEGE := 4
const LAUF := 0.75            # so schnell wandert die Bürste (Zähne je Sekunde: LAUF * 2)
const FAN_NACH := [260.0, 420.0]
const AUA := ["Auaaa! Mein Pfahn! Er tut pfo weh!", "Ich beiffe niemanden. Ich kann ja nicht mal ein Brötchen beiffen!", "Kannft du mir die Pfähne putfen? Bitte!"]
const KITZEL := ["Hihihi! Der war doch schon sauber!", "Hahaha! Das kitzelt am Gaumen!", "Hihi! Nicht da! Doch, da!"]
const SCHAUM := ["Aaaah! Frische Minze!", "Mmmh, schäumt schön!", "Weiter so! Ich fühle ihn blitzen!"]
const ZIEH := ["Hau ...", "... ruck! Fast!", "Er wackelt! Noch einmal!", "PLOPP!"]
const FAN := ["Das ist mein Zahnarzt! MEIN ZAHNARZT!", "Du bist der Beste! Schaut alle her!", "Ich habe ein Schild gebastelt! Mit HERZCHEN!", "Zugabe! Noch ein Baum! Zugabe!"]

var leib: Node3D
var kopf: Node3D
var kiefer: Node3D
var tuch: Node3D
var backe: Node3D
var belag: Array = []
var splitter: Node3D
var buerste: Node3D
var schild_: Node3D
var gruss := false
var lacht := 0.0
var tanz := 0.0
var schrubbt := 0.0
var fan_t := 300.0            # Host
var fan: Node3D               # das kurze Auftauchen im Wald, bei allen


func _init() -> void:
	glb = "res://models/tiere215.glb"
	_fern("kroko", 10, 6.4, "Knirsch mit dem Zahnweh", "Lumi: Hörst du das Wimmern? Da hat jemand sehr große Zähne und sehr großes Zahnweh.")


func aufbau() -> void:
	leib = gelenk(LEIB)
	fern("KnLeib", Vector3.ZERO, leib)
	kiefer = gelenk(KIEFER, leib)
	fern("KnKiefer", Vector3.ZERO, kiefer)
	kopf = gelenk(KIEFER, leib)
	fern("KnKopf", Vector3.ZERO, kopf)
	belag = []
	for i in 8:
		fern("KnZahn", zahn(i), kiefer)
		belag.append(fern("KnBelag", zahn(i), kiefer))
		fern("KnZahn", zahn(i), kopf).rotation.z = PI
	splitter = fern("KnSplitter", zahn(7) + Vector3(-0.16, 0.05, 0.1), kiefer)
	splitter.rotation = Vector3(0.3, 0, 0.5)
	tuch = fern("KnTuch", KIEFER + Vector3(0, 0.05, -0.1), leib)
	backe = fern("KnBacke", KIEFER + Vector3(0.72, -0.05, -0.6), leib)
	schild_ = fern("KnSchild", Vector3(2.3, 1.0, -1.6))
	fk.schild(schild_, "KNIRSCH, EUER\nGRÖSSTER FAN!", Vector3(0, 0.55, -0.09), 52, Color(0.75, 0.15, 0.2))
	buerste = fern("KnBuerste")
	buerste.visible = false
	var b := fern("KnBecher", Vector3(-2.6, 0, -2.6))
	b.rotation.y = 0.6
	fern("KnTube", Vector3(-2.7, 0, -1.2)).rotation.y = 0.9
	saeule(0.5, 1.0, Vector3(-2.6, 0, -2.6))
	fk.kollision(drin, [[Vector3(2.0, 1.4, 6.0), LEIB + Vector3(0, 0.7, 1.4)], [Vector3(1.5, 0.75, 2.7), LEIB + KIEFER + Vector3(0, -0.3, -1.2)]])
	_stand()


## Vier Zähne je Seite, 0 bis 3 links von hinten nach vorn, 4 bis 7 rechts von vorn nach hinten: so wandert die Bürste einmal herum
func zahn(i: int) -> Vector3:
	var j := i if i < 4 else 7 - i
	return Vector3(-0.5 if i < 4 else 0.5, 0.03, -(0.75 + 0.5 * j))


func tag() -> int:
	return int(main.draussen.klima.tage()) + 1


func maske() -> int:
	return x("m") if x("d") == tag() else 0


func gesund() -> bool:
	return x("d") == tag() and x("z") >= ZUEGE


func _stand() -> void:
	var m := maske()
	for i in 8:
		belag[i].visible = (m >> i) & 1 == 0
	var g := gesund()
	splitter.visible = not g
	tuch.visible = not g
	backe.visible = not g
	schild_.visible = g or x("g") > 0


func buerst_zahn() -> int:
	return int(pingpong(uhr * LAUF * 2.0, 7.99))


# ---------------------------------------------------------------- Host

func tat(s: int, i: int) -> void:
	if x("d") != tag():
		merke("d", tag())
		merke("m", 0)
		merke("z", 0)
	if i >= 0 and i < 8 and maske() != 255:
		if (maske() >> i) & 1:
			melde("kitzel", [i, randi() % KITZEL.size()])
			return
		merke("m", maske() | (1 << i))
		melde("sauber", [s, i, randi() % SCHAUM.size(), maske() == 255])
	elif i == 20 and maske() == 255 and not gesund():
		merke("z", x("z") + 1)
		melde("zieh", [s, x("z")])
		if gesund():
			merke("g", x("g") + 1)
			lohn(leute(9.0), "bernstein", 1, "Knirsch umarmt dich. Ganz vorsichtig.")
			main._send_team(0, "Knirsch hat kein Zahnweh mehr! %s ist jetzt sein großes Vorbild." % main._pname(s))
	elif i == 21 and gesund():
		melde("tanz", [randi() % FAN.size()])


func host(delta: float) -> void:
	if x("g") <= 0:
		return
	fan_t -= delta
	if fan_t > 0.0:
		return
	fan_t = randf_range(FAN_NACH[0], FAN_NACH[1])
	var da := im_wald().filter(func(p): return main._flat(p.global_position).distance_to(node.position) > 60.0)
	if da.is_empty():
		return
	var p: Node3D = da.pick_random()
	var q := stelle(p.global_position, 6.0, 9.0, 1.4, -p.global_basis.z)
	if q != Vector3.INF:
		fan_fx.rpc(q, p.global_position, randi() % FAN.size())


## Der Kopf kommt mit dem Schild aus der Erde, jubelt und taucht wieder ab
@rpc("authority", "call_local", "reliable")
func fan_fx(q: Vector3, zu: Vector3, satz: int) -> void:
	if headless or main.local_player.global_position.distance_to(q) > 60.0 or is_instance_valid(fan):
		return
	fan = Node3D.new()
	main.add_child(fan)
	fan.global_position = q + Vector3(0, -2.2, 0)
	fan.look_at(Vector3(zu.x, fan.global_position.y, zu.z))
	var k := gelenk(Vector3(0, 0.5, 0.6), fan)
	k.rotation.x = 0.25
	fern("KnKopf", Vector3.ZERO, k, 0.8)
	var u := gelenk(Vector3(0, 0.5, 0.6), fan)
	fern("KnKiefer", Vector3.ZERO, u, 0.8)
	var sc := fern("KnSchild", Vector3(1.3, 1.3, 0), fan)
	fk.schild(sc, "BESTER\nZAHNARZT!", Vector3(0, 0.55, -0.09), 60, Color(0.75, 0.15, 0.2))
	var b: Label3D = fk.blase(fan, 2.6)
	b.text = FAN[satz]
	main.chips(q, Color(0.42, 0.3, 0.18), 24)
	main.play_sfx("erde", q, 0.0, 0.7)
	main.play_sfx("applaus", q, -4.0)
	var tw := fan.create_tween()
	tw.tween_property(fan, "global_position:y", q.y, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		tw.tween_property(u, "rotation:x", -0.45, 0.2)
		tw.parallel().tween_property(sc, "rotation:z", 0.25 if i % 2 else -0.25, 0.3)
		tw.tween_property(u, "rotation:x", -0.05, 0.2)
	tw.tween_property(fan, "global_position:y", q.y - 2.6, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(fan.queue_free)


# ---------------------------------------------------------------- Bewegung

func bild(delta: float) -> void:
	var ich := naechster(13.0)
	lacht = maxf(0.0, lacht - delta)
	tanz = maxf(0.0, tanz - delta)
	schrubbt = maxf(0.0, schrubbt - delta)
	if ich == Vector3.INF:
		gruss = false
		buerste.visible = false
		return
	var g := gesund()
	if not gruss and ich.length() < 10.0:
		gruss = true
		_stand()
		sagen(FAN[randi() % FAN.size()] if g else AUA[randi() % AUA.size()], LEIB + Vector3(0, 3.3, -2.5), 5.0)
		ton("applaus" if g else "tapir", LEIB, -3.0, 1.0 if g else 1.3)
		if g:
			tanz = 4.0
	var auf := 0.42 + 0.03 * sin(uhr * 1.8)
	if g and tanz <= 0.0:
		auf = 0.06 + 0.03 * sin(uhr * 1.8)
	elif lacht > 0.0:
		auf = 0.3 + 0.16 * sin(uhr * 22.0)
	elif tanz > 0.0:
		auf = 0.2 + 0.2 * absf(sin(uhr * 7.0))
	kopf.rotation.x = lerpf(kopf.rotation.x, auf, minf(1.0, delta * 10.0))
	kiefer.rotation.x = lerpf(kiefer.rotation.x, -auf * 0.25, minf(1.0, delta * 10.0))
	var th := minf(1.0, tanz)
	leib.position.y = LEIB.y + 0.28 * th * absf(sin(uhr * 7.0))
	leib.rotation.y = 0.16 * th * sin(uhr * 7.0) + 0.02 * sin(uhr * 0.8)
	leib.rotation.z = 0.07 * th * sin(uhr * 7.0)
	backe.scale = Vector3.ONE * (1.0 + 0.07 * sin(uhr * 5.0))
	schild_.position.y = 1.0 + 0.2 * th * absf(sin(uhr * 7.0))
	schild_.rotation.z = 0.2 * th * sin(uhr * 7.0)
	# die Bürste zeigt mit dem Griff zu dem, der putzt
	var dran := maske() != 255 and ich_hier().distance_to(LEIB + KIEFER + Vector3(0, 0, -1.8)) < 4.8
	buerste.visible = dran
	if dran:
		var f := pingpong(uhr * LAUF * 2.0, 7.99)
		var i := int(f)
		var z: Vector3 = zahn(i).lerp(zahn(mini(i + 1, 7)), smoothstep(0.7, 1.0, f - i) if i < 7 else 0.0)
		var p: Vector3 = drin.global_transform.affine_inverse() * (kiefer.global_transform * (z + Vector3(0, 0.42, 0)))
		var zu: Vector3 = (ich_hier() + Vector3(0, 0.9, 0) - p).normalized()
		var hoch := -zu
		var q := Basis.looking_at(-hoch.cross(Vector3.UP).cross(hoch).normalized() if absf(hoch.y) < 0.95 else Vector3.FORWARD, hoch)
		buerste.basis = q.scaled(Vector3.ONE * 0.8)
		buerste.position = p - q.y * 1.95 + q.x * (0.13 * sin(uhr * 40.0) if schrubbt > 0.0 else 0.0)


func fx(was: String, d: Array) -> void:
	match was:
		"sauber":
			var i := int(d[1])
			var p: Vector3 = kiefer.global_transform * (zahn(i) + Vector3(0, 0.25, 0))
			belag[i].visible = false
			main.chips(p, Color(0.85, 0.97, 1.0), 16)
			main.play_sfx("ritsch", p, -3.0, 1.5)
			main.play_sfx("pling", p, -5.0, 0.8 + 0.08 * i)
			if int(d[0]) == main._my_id():
				schrubbt = 0.35
			if d[3]:
				sagen("Pfauber! Aber da hinten ... da fteckt noch etwaf!", LEIB + Vector3(0, 3.3, -2.5), 5.0)
			else:
				sagen(SCHAUM[int(d[2])], LEIB + Vector3(0, 3.3, -2.5), 1.8)
		"kitzel":
			lacht = 1.0
			ton("kicher", LEIB, 0.0, 0.7)
			main.chips(kiefer.global_transform * (zahn(int(d[0])) + Vector3(0, 0.3, 0)), Color(1, 1, 1), 10)
			sagen(KITZEL[int(d[1])], LEIB + Vector3(0, 3.3, -2.5), 2.0)
		"zieh":
			var n := int(d[1])
			sagen(ZIEH[clampi(n - 1, 0, 3)], LEIB + Vector3(0, 3.3, -2.5), 1.6)
			if n < ZUEGE:
				ton("creak", LEIB + KIEFER, 0.0, 1.3)
				pop(kopf, 0.05)
				pop(splitter, 0.4)
				return
			ton("plumps", LEIB, 2.0, 1.5)
			ton("fanfare", LEIB, -3.0)
			main.confetti_at(wo(LEIB + Vector3(0, 3, -2)))
			_stand()
			tanz = 9.0
			var sp := fern("KnSplitter", LEIB + KIEFER + zahn(7) + Vector3(0, 0.3, 0))
			var tw := sp.create_tween()
			var weit: Vector3 = sp.position + Vector3(3.2, 0, -1.0)
			var von: Vector3 = sp.position
			tw.tween_method(func(t: float):
				sp.position = von.lerp(weit, t) + Vector3(0, 3.0 * sin(t * PI) - 1.2 * t, 0)
				sp.rotation.x = t * 14.0, 0.0, 1.0, 1.1)
			tw.tween_interval(3.0)
			tw.tween_callback(sp.queue_free)
			spaeter(1.8, func(): sagen("Er ist weg! ICH LIEBE DICH! Ich bin jetzt dein größter Fan!", LEIB + Vector3(0, 3.3, -2.5), 5.0))
		"tanz":
			tanz = 5.0
			ton("applaus", LEIB, -2.0)
			ton("boing", LEIB, -4.0, 0.7)
			sagen(FAN[int(d[0])], LEIB + Vector3(0, 3.3, -2.5), 4.0)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	return ["maul"] if drin and fk.schaut(wo(LEIB + KIEFER + Vector3(0, 0.2, -1.6)), 4.6, 0.72) else []


func prompt(_t: Array) -> String:
	if gesund():
		return "[E] Mit Knirsch tanzen"
	if maske() == 255:
		return "[E] Am Splitter ziehen (%d von %d)" % [x("z"), ZUEGE]
	var n := 0
	for i in 8:
		n += (maske() >> i) & 1
	return "[E] Schrubben, wenn die Bürste auf einem schmutzigen Zahn ist (%d von 8)" % n


func use(_t: Array) -> void:
	will(21 if gesund() else (20 if maske() == 255 else buerst_zahn()))


func tier_liste() -> Array:
	return [["knirsch", leib, 2.9, "kroko", "Knirsch", null, kiefer]] if drin else []


func tier_von(_t: Array) -> String:
	return "knirsch" if gesund() else ""


func probe() -> Array:
	var f := []
	tat(1, 20)
	if x("z") != 0:
		f.append("kroko: Splitter vor dem Putzen")
	for i in 8:
		tat(1, i)
	tat(1, 3)
	if maske() != 255:
		f.append("kroko: Zähne %d" % maske())
	for i in ZUEGE:
		tat(1, 20)
	if not gesund() or x("g") != 1 or fk.heute_n(1, "fern_kroko") != 1:
		f.append("kroko: nicht gesund")
	tat(1, 21)
	for i in 5:
		bild(0.1)
	for i in 9:
		var z := zahn(mini(i, 7))
		if absf(z.x) != 0.5 or z.z > -0.7:
			f.append("kroko: Zahn %d" % i)
	return f


func bilder() -> Array:
	return [["kroko", Vector3(3.0, 0.0, -5.0), Vector3(0, 0, 0), 0.45, func():
			merke("d", tag())
			merke("m", 9)
			_stand()
			gruss = false
			await get_tree().create_timer(0.8).timeout, 0.0],
		["kroko_fan", Vector3(-1.5, 0.0, -6.6), Vector3(0.4, 0, 0), 0.45, func():
			merke("m", 255)
			merke("z", ZUEGE)
			merke("g", 1)
			_stand()
			melde("tanz", [2])
			await get_tree().create_timer(0.7).timeout, 0.0]]
