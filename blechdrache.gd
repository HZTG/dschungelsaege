extends "res://waldwunsch.gd"
## vv-kauf, Zone 16: Blechdrache Funki. Vier Freunde sitzen auf seinem Rücken. Jedes [E] ist ein Flügelschlag, dann hebt er ab. Je mehr
## mitschlagen, desto schneller geht es hinauf, sonst sinkt er sanft ins Nest zurück. Wer unten den Blasebalg tritt, lässt ihn Feuer spucken.
## Das Feuer ist nur zum Staunen und tut niemandem weh. Zugaben: ein Drachen-Kind flattert daneben, und das Feuer wird bunt wie ein Regenbogen.

const RUHE := 2.4            # Bauch über dem Boden, wie art/waldwunsch.py
const HOCH := 9.0
const SCHLAG := 0.1
const SINKT := 0.13
const BALG := Vector3(4.6, 0, -2.2)
const KIND := Vector3(-5.4, 0.55, -2.8)
const BUNT := [Color(0.95, 0.3, 0.2), Color(1.0, 0.65, 0.15), Color(1.0, 0.9, 0.3), Color(0.45, 0.85, 0.35), Color(0.3, 0.65, 1.0), Color(0.65, 0.4, 0.95)]

var kraft := 0.0             # 0 im Nest, 1 ganz oben
var hoehe := 0.0
var schlag := 9.0
var feuer_t := -1.0
var tritt := 9.0
var leib: Node3D
var kiefer: Node3D
var fluegel: Array = []
var kind: Array = []
var balg: Node3D
var flammen: Array = []


func _init() -> void:
	wer = "blechdrache"
	z = -15
	ab = 16
	plaetze = 4
	titel = "Blechdrache Funki"
	icon = "ww_drache"


func _drache(eltern: Node3D) -> Array:
	var n := Node3D.new()
	eltern.add_child(n)
	ding("DracheLeib", Vector3.ZERO, 0.0, n)
	var k := ding("DracheKiefer", Vector3(0, 2.55, -3.0), 0.0, n)
	return [n, k, [ding("DracheFluegel", Vector3(0.9, 0.5, -0.4), 0.0, n), ding("DracheFluegel", Vector3(-0.9, 0.5, -0.4), PI, n)]]


func _ort() -> void:
	ding("DracheNest")
	var a := _drache(node)
	leib = a[0]
	kiefer = a[1]
	fluegel = a[2]
	kind = []
	balg = ding("Blasebalg", BALG, 0.9)
	rohr(3.2, 0.9)
	kiste(Vector3(1.2, 0.8, 1.7), BALG + Vector3(0, 0.4, 0))
	laterne(Vector3(0, 3.0, 0), 11.0)
	flammen = []
	for c in (BUNT if hat("drachen_feuer") else [Color(1.0, 0.85, 0.3), Color(1.0, 0.55, 0.15), Color(0.95, 0.3, 0.12)]):
		var q := wolke(c, 28 if hat("drachen_feuer") else 45, 0.75, Vector3(0, 0.12, -1) * 9.0, 0.16, 0.26, -3.0)
		q.reparent(leib, false)
		q.position = Vector3(0, 2.75, -4.4)
		q.spread = 9.0
		flammen.append(q)
	if hat("drachen_baby"):
		kind = _drache(node)
	_stellen()


func koerper() -> Transform3D:
	var e := smoothstep(0.0, 1.0, kraft)
	var b := Basis(Vector3.UP, e * 0.35 * sin(uhr * 0.5)) * Basis(Vector3.BACK, e * 0.07 * sin(uhr * 0.9))
	return Transform3D(b, Vector3(e * 0.8 * sin(uhr * 0.5), RUHE + hoehe + 0.35 * e * exp(-schlag * 2.0), 0))


func sitz(i: int) -> Vector3:
	return koerper() * Vector3(0, 0.76, -1.0 + 0.8 * i)


func sitz_dreh(_i: int) -> Basis:
	return koerper().basis


func ausstieg(i: int) -> Vector3:
	return Vector3(4.6 if i % 2 else -4.6, 0.3, 1.5 + i * 0.5)


func lauf(delta: float) -> void:
	schlag += delta
	tritt += delta
	kraft = maxf(0.0, kraft - SINKT * delta)
	hoehe = lerpf(hoehe, HOCH * smoothstep(0.0, 1.0, kraft), minf(1.0, delta * 1.5))
	if feuer_t >= 0.0:
		feuer_t += delta
		if feuer_t > 2.2:
			feuer_t = -1.0


func _nah(_delta: float) -> void:
	_stellen()
	for q in flammen:
		an(q, feuer_t >= 0.25 and feuer_t < 1.9)


func _stellen() -> void:
	leib.transform = koerper()
	_flattern(fluegel, schlag, clampf(hoehe / 3.0, 0.0, 1.0))
	kiefer.rotation.x = -0.12 - 0.05 * absf(sin(uhr * 1.3)) - (0.5 if feuer_t >= 0.0 else 0.0)
	balg.scale.y = 1.0 - 0.45 * exp(-tritt * 4.0)
	if not kind.is_empty():
		kind[0].transform = Transform3D(Basis(Vector3.UP, -0.5 + 0.3 * sin(uhr * 0.8)).scaled(Vector3.ONE * 0.28), KIND + Vector3(0.3 * sin(uhr), hoehe * 0.45 + 0.25 * absf(sin(uhr * 2.3)) * clampf(hoehe, 0.2, 1.0), 0))
		_flattern(kind[2], fposmod(uhr, 0.5), 1.0)
		kind[1].rotation.x = kiefer.rotation.x


func _flattern(f: Array, t0: float, schwebt: float) -> void:
	var w := 0.35 + 0.12 * sin(uhr * 2.2) * schwebt - 0.95 * exp(-t0 * 3.5) * sin(minf(t0 * 7.0, PI))
	for i in 2:
		f[i].rotation = Vector3(0, 0.0 if i == 0 else PI, w)


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "schlag" and gaeste.has(s) and frisch(s, 380):
		var neu := minf(1.0, kraft + SCHLAG)
		fx.rpc("schlag", [neu])
		if neu >= 0.95 and feuer_t < 0.0 and randf() < 0.35:
			fx.rpc("feuer", [])
	elif was == "balg" and not gaeste.has(s) and feuer_t < 0.0:
		fx.rpc("feuer", [s])


func passiert(was: String, d: Array) -> void:
	if was == "schlag":
		if kraft < 0.02:
			ton("creak", Vector3(0, 3, 0), -3.0, 0.8)
		kraft = float(d[0])
		schlag = 0.0
		ton("schwung", Vector3(0, 3 + hoehe, 0), -4.0, 0.7)
	elif was == "feuer":
		feuer_t = 0.0
		if not d.is_empty():
			tritt = 0.0
			ton("balg", BALG, 0.0)
		ton("zisch", Vector3(0, 5 + hoehe, -4), 0.0, 0.8)


func stand() -> Array:
	return [kraft]


func setze(d: Array) -> void:
	kraft = float(d[0])


func target(_p: Vector3) -> Array:
	if not steht() or gaeste.has(main._my_id()):
		return []
	var k: int = main.interact.bester([[welt(BALG + Vector3(0, 0.8, 0)), 3.4, 0.75], [welt(Vector3(0, 2.6, 0)), 6.5, 0.6]], self)
	if k == 0:
		return ["balg"]
	return ["rein", frei()] if k == 1 and frei() >= 0 and hoehe < 1.5 else []


func fahrt_target() -> Array:
	return ["schlag"]


func prompt(p: Array) -> String:
	return {"rein": "[E] Auf Funki setzen", "balg": "[E] Blasebalg treten", "schlag": "[E] Mit den Flügeln schlagen. Springen: absteigen"}[p[0]]


func _pruef() -> Array:
	var f := []
	req("balg", 0)
	if feuer_t < 0.0:
		f.append("drache spuckt nicht")
	_hin()
	_druecken("schlag", 40, 0.4)
	if hoehe < HOCH * 0.8:
		f.append("drache steigt allein nur %.1f" % hoehe)
	if _sprung(3, 12.0) > 0.35 or hoehe > 0.3:
		f.append("drache landet nicht sanft, %.1f" % hoehe)
	req("raus", 0)
	return f


func posen() -> void:
	bild("drache", Vector3(5.0, 0.3, -10.5), Vector3(0, 3.4, 0), 0.05)
	bild("drache_fliegt", Vector3(5.5, 0.3, -12.8), Vector3(0, 7.0, 0), 0.42, func():
		kraft = 1.0
		hoehe = 7.0
		freunde([0, 1, 2])
		feuer_t = 0.3
		await get_tree().create_timer(0.7).timeout)
	bild("drache_drauf", Vector3(6.0, 0.3, -8.0), Vector3(0, 1.8, 0), 0.0, func():
		kraft = 1.0
		hoehe = 8.5
		_setz_mich(2, -0.25))
