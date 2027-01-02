extends "res://zielmodul.gd"
## Update 223: Es fängt an zu regnen. Alle rennen von Tür zu Tür, Bretter, Blätter und Eimer über dem Kopf, die Wäsche wird schnell hereingeholt,
## und einer tanzt mitten auf dem Platz. Danach hängt die Wäsche wieder. Alles folgt aus Tag und Schauer, also sieht jeder Rechner dasselbe ohne Netz.
## Orte kommen nur aus lagerplan.gd (Türen von PLAN), nichts ist von Hand gesetzt. Der Start steckt in schauer().

const BK := preload("res://baukasten.gd")
const LP := preload("res://lagerplan.gd")
const PASSANTEN := preload("res://passanten.gd")
const FIG := preload("res://figuren.gd")
const LEUTE := 11
const ZEIGT := [4, 7, 11]      # so viele davon je Grafik-Stufe: einer kostet 30 Zeichen-Aufrufe
const NAH := 46.0              # so weit von der Mitte sind die Türen, zwischen denen gerannt wird
const WEIT := 130.0            # weiter weg vom Camp passiert nichts
const TEMPO := 6.2
const TANZ_S := 75.0
## Jeder dritte ruft beim Rennen etwas. Der unter dem Eimer hat seine eigenen Sorgen
const RUFT := ["Ich bin aus Zucker!", "Meine Frisur! Ach nee, hab ja keine.", "Wer hat den Himmel angelassen?", "Ich dusche nur sonntags!", "Nicht von oben! Da bin ich kitzlig!"]
const RUFT_EIMER := ["Wer hat das Licht ausgemacht?", "Bin ich schon da?"]
const RUFT_WAESCHE := "Rettet die Unterhosen!"

var leute: RefCounted
var taenzer := {}              # {f, t, ort, pfuetze}
var leinen: Array = []         # [{n: Wäsche, xf}]
var drin := false              # die Wäsche ist drin
var nass := false
var nr_ := 0
var nummer := 0                # der wievielte Schauer, vom ersten Tropfen an: sonst tanzt er bei späten Gästen woanders
var tuer_orte: Array = []
var takt := 0.0
var gesucht := false           # Leinen schon gesucht?
var gesehen := false           # dieser Schauer war schon dran
var zeigen := false            # nur für Bilder: es regnet auf jeden Fall
var netze := {}


## Leine und Pfosten, Korb = [0], alles was darauf hängt = [1]
static func teilen(me: Mesh) -> Array:
	var aus := [ArrayMesh.new(), ArrayMesh.new()]
	for si in me.get_surface_count():
		var a := me.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var mat := me.surface_get_material(si)
		var holz: bool = mat != null and mat.resource_name.contains("Wood")
		var je := [PackedInt32Array(), PackedInt32Array()]
		for k in range(0, ix.size() - 2, 3):
			var p := [v[ix[k]], v[ix[k + 1]], v[ix[k + 2]]]
			var breit: float = maxf(p[0].x, maxf(p[1].x, p[2].x)) - minf(p[0].x, minf(p[1].x, p[2].x))
			var korb: bool = p.all(func(q): return q.z < -0.33)
			var seil: bool = breit > 1.2 or p.all(func(q): return absf(q.x) > 1.44)
			je[0 if holz or korb or seil else 1].append_array(PackedInt32Array([ix[k], ix[k + 1], ix[k + 2]]))
		for t in 2:
			if je[t].is_empty():
				continue
			var b := a.duplicate()
			b[Mesh.ARRAY_INDEX] = je[t]
			aus[t].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			aus[t].surface_set_material(aus[t].get_surface_count() - 1, mat)
	return aus


## Erst wenn campschmuck.gd seine Leinen gestellt hat (das kommt nach funktionen.bauen)
func _waesche() -> void:
	gesucht = true
	var waesche: Mesh = null
	for s in main.campschmuck.stellen:
		if s[0] != "Waescheleine":
			continue
		if waesche == null:
			waesche = main.campschmuck._backen([[teilen(main.campschmuck._netz("Waescheleine"))[1], Transform3D()]])
		var mi := MeshInstance3D.new()
		mi.name = "Waesche"
		mi.mesh = waesche
		mi.transform = s[2]
		mi.visibility_range_end = 70.0
		mi.set_meta("fest", true)
		main.add_child(mi)
		leinen.append({"n": mi, "xf": s[2]})


func regnet() -> bool:
	return zeigen or not main.unwetter.flocken() and (main.draussen.klima.regnet() or main.world_event in ["regen", "gewitter"])


func _process(delta: float) -> void:
	if headless or not main.in_game or main.local_player == null or not is_instance_valid(main.local_player) or main.draussen == null:
		return
	if leute:
		leute.tick(delta, 0.0, 0.0, true)
		for f in leute.liste:
			_haelt(f)
		if leute.liste.is_empty() and not nass:
			leute = null
	if not taenzer.is_empty():
		_tanzen(delta)
	takt -= delta
	if takt > 0.0:
		return
	takt = 0.3
	if not gesucht and main.campschmuck and not main.campschmuck.stellen.is_empty():
		_waesche()
	var da: bool = main._flat(main.local_player.global_position).distance_to(LP.MITTE) < WEIT
	if nass and not regnet():
		trocken()
		gesehen = false
	if regnet() and not nass:
		nummer = main.draussen.klima.tage() * 8 + int(main.day_time * 3.0)
	nass = regnet()
	if nass and da and not gesehen:  # einmal je Schauer, auch wenn man erst mittendrin ins Camp kommt
		gesehen = true
		schauer(nummer)
	elif not da and leute:
		leute.leeren()
		_taenzer_weg()


## Der Anfang von allem. nr: der wievielte Schauer
func schauer(nr: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nr * 17 + 5)
	nr_ = nr
	if leute:
		leute.leeren()
	leute = PASSANTEN.new(main)
	leute.tempo = TEMPO
	var t := tueren()
	for i in LEUTE:
		if t.size() < 2:
			break
		var von: Vector3 = t[rng.randi() % t.size()]
		var ziele: Array = t.filter(func(z): return z.distance_to(von) > 12.0 and z.distance_to(von) < 48.0)
		if ziele.is_empty():
			continue
		var ziel: Vector3 = ziele[rng.randi() % ziele.size()]
		if i >= ZEIGT[clampi(int(main.cfg.quality), 0, 2)]:  # gewürfelt wird trotzdem, sonst tanzt er bei jedem woanders
			continue
		var f: Dictionary = leute.dazu(i, von, ziel, 0.3 + i * 0.9)
		f["weg"] = true   # hinter der Tür ist er weg
		_schutz(f, i)
		for mi in f.k.find_children("*", "MeshInstance3D", true, false):  # bei Regen ist die Sonne weg: nur der Rumpf wirft Schatten
			if mi != f.k.get_child(0):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_waesche_rein(rng)
	rng.seed = hash(nr * 17 + 6)   # eigener Würfel: er tanzt bei allen am selben Fleck, auch wenn die Wäsche schon drin war
	_taenzer_los(nr, rng)


func trocken() -> void:
	_taenzer_weg()
	if drin:
		drin = false
		for k in leinen.size():
			var n: Node3D = leinen[k].n
			n.visible = true
			n.scale = Vector3(1, 0.02, 1)
			var tw := n.create_tween()
			tw.tween_interval(6.0 + k * 1.5)
			tw.tween_method(func(u: float): _haengt(leinen[k], u), 0.0, 1.0, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Haustüren rund um den Platz
func tueren() -> Array:
	if not tuer_orte.is_empty():
		return tuer_orte.duplicate()
	var aus := []
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		if float(e[3]) * float(e[4]) < 20.0:
			continue
		var p: Vector3 = LP.ort(k) + Basis(Vector3.UP, LP.dreh(k)) * Vector3(0, 0, -float(e[4]) * 0.5 - 0.7)
		if p.distance_to(LP.MITTE) < NAH and main.lplan.flaeche(p, "", 0.2) == "":
			aus.append(p)
	tuer_orte = aus
	return aus.duplicate()


# ---------------------------------------------------------------- Über dem Kopf

func _netz(was: String) -> ArrayMesh:
	if netze.has(was):
		return netze[was]
	var b := BK.new(9)
	match was:
		"brett":
			for i in 2:
				b.kiste(Vector3(0, 0.005 * i, -0.13 + 0.26 * i), Vector3(1.15, 0.05, 0.24), BK.f(["b07a42", "9c6836"][i]), Vector3(0, 0.02 * i, 0.01))
			for x in [-0.4, 0.4]:
				b.kiste(Vector3(x, -0.04, 0), Vector3(0.09, 0.04, 0.5), BK.f("7d5230"))
		"blatt":
			for s in [-1.0, 1.0]:
				for i in 5:
					var x := -0.7 + 0.28 * i
					var br := [0.12, 0.32, 0.4, 0.34, 0.16, 0.0]
					b.viereck(Vector3(x, 0.02, 0), Vector3(x + 0.28, 0.02, 0), Vector3(x + 0.28, -0.1, s * br[i + 1]), Vector3(x, -0.1, s * br[i]), BK.f("4fa33c" if s > 0 else "5db548"), Vector3(x, -1, 0))
					b.viereck(Vector3(x, 0.0, 0), Vector3(x + 0.28, 0.0, 0), Vector3(x + 0.28, -0.12, s * br[i + 1]), Vector3(x, -0.12, s * br[i]), BK.f("3a7d2e"), Vector3(x, 1, 0))
			b.rohr([Vector3(-0.95, -0.08, 0), Vector3(-0.6, 0.0, 0), Vector3(0.7, 0.02, 0)], [0.025, 0.022, 0.01], 5, BK.f("86c45a"))
		"eimer":
			b.loft([BK.ring(Vector3(0, 0.0, 0), 0.36, 10), BK.ring(Vector3(0, 0.5, 0), 0.28, 10)], BK.f("8d98a3"), true, false)
			b.loft([BK.ring(Vector3(0, 0.02, 0), 0.34, 10), BK.ring(Vector3(0, 0.48, 0), 0.26, 10)], BK.f("4c545c"), false, false)
			b.loft([BK.ring(Vector3(0, 0.0, 0), 0.38, 10), BK.ring(Vector3(0, 0.05, 0), 0.375, 10)], BK.f("6d7780"), false, false)
		"stiel":
			b.rohr([Vector3(0, 0.1, 0), Vector3(0, -1, 0)], [0.028, 0.028], 5, BK.f("7d5230"))
		"buendel":
			b.kugel(Vector3.ZERO, 0.3, [BK.f("d8463c"), BK.f("f6efe0"), BK.f("3f78c2"), BK.f("f2c33c")], 9, 5, Vector3(1.2, 0.8, 0.9))
			b.kiste(Vector3(0.2, -0.22, 0.05), Vector3(0.14, 0.35, 0.05), BK.f("f6efe0"), Vector3(0.2, 0, 0.3))
	netze[was] = b.mesh(was, main.zonen.blick_stoff)
	return netze[was]


func _schutz(f: Dictionary, i: int) -> void:
	var was: String = ["brett", "blatt", "brett", "eimer", "brett"][i % 5]
	var mi := MeshInstance3D.new()
	mi.mesh = _netz(was)
	var oben: float = f.kopf.position.y + f.kopf.mesh.get_aabb().end.y if f.kopf else 1.9
	mi.position = Vector3(0, oben + 0.05, 0) if was != "eimer" else Vector3(0, oben - 0.42, 0)
	f.k.add_child(mi)
	f["schutz"] = was
	if was == "brett":
		for arm in [f.arm_l, f.arm_r]:
			_stiel(arm, f.hand, Vector3(2.85, 0, 0), mi.position.y)
	if was == "eimer" or i % 3 == 0:
		_ruft(f, (RUFT_EIMER if was == "eimer" else RUFT)[(nr_ + i) % (2 if was == "eimer" else RUFT.size())], 1.2 + i * 0.9)


## Das Brett liegt höher, als die kurzen Arme reichen: ein Stock von der Faust bis ans Brett. y zählt im Raum über dem Arm
func _stiel(arm: Node3D, hand: Vector3, haltung: Vector3, y: float) -> MeshInstance3D:
	var dreh := Basis.from_euler(haltung)
	var mi := MeshInstance3D.new()
	mi.mesh = _netz("stiel")
	mi.position = hand
	mi.scale.y = maxf(0.05, (y - arm.position.y - (dreh * hand).y) / (dreh * Vector3.DOWN).y)
	arm.add_child(mi)
	return mi


## Eine Blase über seinem Kopf, in Sekunde s, für 3 Sekunden
func _ruft(f: Dictionary, satz: String, s: float) -> void:
	_in(s, func():
		if is_instance_valid(f.n) and f.n.visible:
			var b: Label3D = fk.blase(f.n, 2.6)
			b.text = satz
			b.visible = true
			b.create_tween().tween_callback(b.queue_free).set_delay(3.0))


func _haelt(f: Dictionary) -> void:
	if not f.has("schutz") or f.da:
		return
	var w: float = sin(leute.zeit * 13.0 + f.i)
	if f.schutz == "eimer":  # er sieht nichts und tastet sich vor
		f.arm_l.rotation = Vector3(1.5 + 0.3 * w, 0, 0.1)
		f.arm_r.rotation = Vector3(1.5 - 0.3 * w, 0, -0.1)
		f.k.rotation.z = 0.12 * w
	else:
		var breit := 0.0 if f.schutz == "brett" else 0.25   # am Stock gerade hoch, sonst steht er neben dem Brett
		f.arm_l.rotation = Vector3(2.85 + 0.08 * w, 0, -breit)
		f.arm_r.rotation = Vector3(2.85 - 0.08 * w, 0, breit)
		f.k.rotation = Vector3(-0.16, 0, 0.04 * w)


## main._helfer, zuletzt: wer im Regen draußen arbeitet, hält sich ein Brett über den Kopf
func helfer(v: Dictionary, n: Node3D) -> void:
	var b = v.get("regenbrett")
	if not nass or not n.visible or main._flat(n.global_position).distance_to(LP.MITTE) > 75.0:
		if b != null and is_instance_valid(b):
			b.visible = false
			if v.get("regenstiel"):
				v.regenstiel.visible = false
		return
	if b == null or not is_instance_valid(b):
		b = MeshInstance3D.new()
		b.mesh = _netz("brett")
		b.scale = Vector3.ONE * 0.85
		n.add_child(b)
		var koerper := n.get_child(0) as MeshInstance3D
		b.position.y = (koerper.mesh.get_aabb().end.y if koerper and koerper.mesh else 1.7) + 0.08
		v["regenbrett"] = b
		if v.arm is MeshInstance3D and v.arm.mesh and int(v.kind) != 5:
			var h := Vector3(0, v.arm.mesh.get_aabb().position.y + 0.08, 0)
			v["regenstiel"] = _stiel(v.arm, h, Vector3(2.8, v.arm.rotation.y, v.arm.rotation.z), b.position.y)
	b.visible = int(v.state) != 4
	if v.get("regenstiel"):
		v.regenstiel.visible = b.visible
	b.rotation.z = 0.05 * sin(float(v.t))
	if v.arm and b.visible and int(v.kind) != 5:
		v.arm.rotation.x = 2.8


# ---------------------------------------------------------------- Wäsche

func _haengt(l: Dictionary, u: float) -> void:
	var xf: Transform3D = l.xf
	l.n.transform = xf * Transform3D(Basis.from_scale(Vector3(1, maxf(0.02, u), 1)), Vector3(0, 1.84 * (1.0 - u), 0))


## Zu den drei Leinen, die der Mitte am nächsten sind, rennt jemand. Die anderen Leute holen ihre selbst
func _waesche_rein(rng: RandomNumberGenerator) -> void:
	if drin:
		return
	drin = true
	var nach := leinen.duplicate()
	nach.sort_custom(func(a, b): return a.xf.origin.distance_to(LP.MITTE) < b.xf.origin.distance_to(LP.MITTE))
	for k in nach.size():
		var l: Dictionary = nach[k]
		var vor: Vector3 = l.xf * Vector3(0.3, 0, 0.9 if rng.randf() < 0.5 else -1.1)
		vor.y = 0.0
		var spaet := 2.0 + k * 1.2
		if k < 3:
			var t := tueren()
			t.sort_custom(func(a, b): return a.distance_to(vor) < b.distance_to(vor))
			if not t.is_empty():
				var f: Dictionary = leute.dazu(k, t[0], vor, 0.5)
				var heim: Vector3 = t[0]
				if k == 0:
					_ruft(f, RUFT_WAESCHE, 1.0)
				spaet = 0.8 + t[0].distance_to(vor) / TEMPO
				_in(spaet + 1.0, func():
					if leute and is_instance_valid(f.n):
						var mi := MeshInstance3D.new()
						mi.mesh = _netz("buendel")
						mi.position = Vector3(0, 1.1, -0.45)
						f.k.add_child(mi)
						leute.schick(f, heim, true))
		_in(spaet, func():
			if drin and is_instance_valid(l.n):
				var tw: Tween = l.n.create_tween()
				tw.tween_method(func(u: float): _haengt(l, u), 1.0, 0.0, 0.9).set_trans(Tween.TRANS_QUAD)
				tw.tween_callback(func(): l.n.visible = not drin)
				main.play_sfx("stoff", vor + Vector3(0, 1.5, 0), -4.0, 1.1))


func _in(s: float, f: Callable) -> void:
	get_tree().create_timer(s).timeout.connect(f)


# ---------------------------------------------------------------- Einer tanzt

func _tanzplatz(rng: RandomNumberGenerator) -> Vector3:
	var a := rng.randf() * TAU
	var besetzt: Array = [main.dorf.spot_pos(), main.geschichten.opa_pos(), main.hmarkt.bank.global_position, LP.MITTE + main.anfang.ZELT_ORT, LP.MITTE + main.anfang.MEISTER_ORT]
	for k in 60:
		var r := 8.0 + 0.25 * k
		var p: Vector3 = LP.MITTE + Vector3(cos(a + k * 0.7), 0, sin(a + k * 0.7)) * r
		if p.distance_to(main._flat(main.drum_p)) > 9.0 and besetzt.all(func(b): return p.distance_to(main._flat(b)) > 3.0) and main.lplan.flaeche(p, "", 1.3) == "" and not main.lplan.deko_nah(p, 1.6) and not LP.kreis_nah(p, 1.8) and main.lplan.frei_bis(p + Vector3(1.2, 0, 0), p - Vector3(1.2, 0, 0)) and main.lplan.frei_bis(p + Vector3(0, 0, 1.2), p - Vector3(0, 0, 1.2)):
			return p
	return Vector3.INF


func _taenzer_los(nr: int, rng: RandomNumberGenerator) -> void:
	_taenzer_weg()
	var o := _tanzplatz(rng)
	if o == Vector3.INF:
		return
	var f := FIG.bauen(main, main, ["holz", "affe"][nr % 2], o, 0.0, [0, 5, 7, 4][nr % 4])
	f.n.set_meta("darf_rein", true)
	var pf := MeshInstance3D.new()
	pf.mesh = main.draussen.klima.pfuetzen[0].mesh if not main.draussen.klima.pfuetzen.is_empty() else null
	pf.material_override = main.draussen.klima.pf_mat
	pf.position = o + Vector3(0, 0.03, 0)
	pf.scale = Vector3(1.5, 1, 1.5)
	main.add_child(pf)
	taenzer = {"f": f, "t": 0.0, "ort": o, "pfuetze": pf, "hopp": 0}


func _taenzer_weg() -> void:
	if taenzer.is_empty():
		return
	taenzer.f.n.queue_free()
	taenzer.pfuetze.queue_free()
	taenzer = {}


## Drehen, springen, platschen, Gesicht in den Regen
func _tanzen(delta: float) -> void:
	taenzer.t += delta
	var t: float = taenzer.t
	var f: Dictionary = taenzer.f
	if t > TANZ_S and not zeigen:
		if f.n.visible:
			main.chips(taenzer.ort + Vector3(0, 0.3, 0), Color(0.45, 0.72, 0.9), 10)
		_taenzer_weg()
		return
	if f.n.global_position.distance_to(main.local_player.global_position) > 60.0:
		return
	var s := sin(t * 6.4)
	var dreht := fmod(t, 6.0) < 2.2
	f.n.rotation.y += delta * (7.5 if dreht else 0.6)
	f.n.position = taenzer.ort + Vector3(sin(t * 0.9) * 0.5, absf(s) * (0.1 if dreht else 0.34), cos(t * 0.7) * 0.5)
	f.k.rotation = Vector3(0.1, 0, 0.0 if dreht else 0.16 * sin(t * 3.2))
	f.arm_l.rotation = Vector3(0.25, 0, -1.55) if dreht else Vector3(2.7 + 0.4 * s, 0, -0.3)
	f.arm_r.rotation = Vector3(0.25, 0, 1.55) if dreht else Vector3(2.7 - 0.4 * s, 0, 0.3)
	if f.kopf:
		f.kopf.rotation.x = 0.4
	if f.has("bein_l"):
		f.bein_l.rotation.x = 0.6 * maxf(0.0, s)
		f.bein_r.rotation.x = 0.6 * maxf(0.0, -s)
	var hopp := int(t * 6.4 / PI)
	if hopp != taenzer.hopp:
		taenzer.hopp = hopp
		if not dreht and hopp % 2 == 0:
			main.chips(f.n.position + Vector3(0, 0.1, 0), Color(0.5, 0.74, 0.9), 5)
			main.play_sfx("platsch", f.n.position, -14.0, randf_range(1.1, 1.4))


func selbsttest() -> Array:
	var f := []
	var t := tueren()
	if t.size() < 5:
		f.append("regenleute: nur %d Türen am Platz" % t.size())
	var rng := RandomNumberGenerator.new()
	for i in 4:
		rng.seed = i
		if _tanzplatz(rng) == Vector3.INF:
			f.append("regenleute: kein Platz zum Tanzen")
	var me: Mesh = main.glb_mesh("res://models/camp215.glb", "Waescheleine")
	if me:
		var b := teilen(me)
		if b[0].get_surface_count() < 2 or b[1].get_surface_count() < 3:
			f.append("regenleute: Wäsche hängt nicht an der Leine")
	return f


func posen() -> void:
	main.shot_posen.append(["regen_tanz", func():
		main.day_time = 0.5
		zeigen = true
		gesehen = false
		main.world_event = "regen"
		main.event_left = 900.0
		main._pose(LP.MITTE + Vector3(0, 0.1, 12), LP.MITTE, 0.0)
		await get_tree().create_timer(1.5).timeout
		if not taenzer.is_empty():
			_blick(taenzer.f.n.position + Vector3(0, 1.0, 0), Vector3(2.0, 1.0, 3.6))])
	for w in ["brett", "blatt", "eimer"]:
		main.shot_posen.append(["regen_" + w, func():
			schauer(5)
			process_mode = Node.PROCESS_MODE_DISABLED   # fürs Bild von Hand weiterdrehen und dann anhalten
			for i in 110:
				leute.tick(0.05, 0.0, 0.0, true)
				for f in leute.liste:
					_haelt(f)
				var wer: Array = leute.liste.filter(func(f): return f.n.visible and f.get("schutz", "") == w and f.n.position.distance_to(f.ziel) > 4.0)
				if i > 25 and not wer.is_empty():
					var n: Node3D = wer[0].n
					_blick(n.position + Vector3(0, 1.0, 0), -n.basis.z.normalized() * 4.2 + n.basis.x * 1.4 + Vector3(0, 0.8, 0))
					break])
	main.shot_posen.append(["regen_helfer", func():
		process_mode = Node.PROCESS_MODE_INHERIT
		nass = true
		for kind in 5:
			var n: Node3D = main._make_helper(kind)
			main.add_child(n)
			n.global_position = LP.MITTE + Vector3(kind * 1.7 - 3.4, 0, 11)
			n.rotation.y = PI
			helfer({"node": n, "arm": n.get_node_or_null("arm"), "kind": kind, "state": 1, "t": 0.0}, n)
		_blick(LP.MITTE + Vector3(0, 1.2, 11), Vector3(0.8, 0.6, 5.6))])
	main.shot_posen.append(["regen_ruf", func():   # rennt fürs Bild auf der Stelle, dort, wo sonst getanzt wird
		process_mode = Node.PROCESS_MODE_INHERIT
		zeigen = true
		main.world_event = "regen"
		main.event_left = 900.0
		main._pose(LP.MITTE + Vector3(0, 0.1, 12), LP.MITTE, 0.0)
		await get_tree().create_timer(1.5).timeout
		_taenzer_weg()
		leute.leeren()
		leute.tempo = 0.01
		var rng := RandomNumberGenerator.new()
		var o := _tanzplatz(rng)
		var f: Dictionary = leute.dazu(0, o, o + (LP.MITTE - o).normalized() * 6.0)
		_schutz(f, 0)
		_blick(o + Vector3(0, 1.5, 0), (LP.MITTE - o).normalized().rotated(Vector3.UP, 0.4) * 4.5 + Vector3(0, 0.6, 0))
		await get_tree().create_timer(1.5).timeout])
	for dran in [true, false]:
		main.shot_posen.append(["waesche_" + ("haengt" if dran else "rein"), func():
			process_mode = Node.PROCESS_MODE_INHERIT
			if leinen.is_empty():
				return
			leinen.sort_custom(func(a, b): return a.xf.origin.distance_to(LP.MITTE) < b.xf.origin.distance_to(LP.MITTE))
			var l: Dictionary = leinen[0]
			_blick(l.xf.origin + Vector3(0, 1.1, 0), l.xf.basis * Vector3(1.2, 0.6, 4.6))
			if dran:
				drin = true    # schon erledigt, sie bleibt fürs Bild hängen
				l.n.visible = true
				_haengt(l, 1.0)
			else:
				drin = false
				schauer(11)
				await get_tree().create_timer(3.0).timeout])
	main.shot_posen.append(["regen_ende", func():
		zeigen = false
		main.world_event = ""])


func _blick(ziel: Vector3, von: Vector3) -> void:
	main._pose(main._flat(ziel) + Vector3(0, 0.1, 14), ziel, 0.0)
	get_parent().kamera(ziel + von, ziel)
