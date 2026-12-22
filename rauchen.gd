extends Node
## Rauchen zum Selbermachen (Adrian: "eine richtige rauch animation und dass man selber mehr züge nehmen kann").
## Sache in der Leiste gewählt = kalt in der Hand. Erster Klick: Feuerzeug, Glut, Wirkung startet (main.req_item, wie immer).
## Jeder weitere Klick ist ein Zug: Hand zum Mund, Glut leuchtet, Hand runter, Rauch raus. Halten = dicker Zug.
## Mit jedem Zug wird das Ding kürzer, Asche fällt, nach N Zügen fliegt der Stummel weg. Anderes in der Hand: es hängt im Mundwinkel.
## Host zählt Züge und misst die Zugdauer selbst (srv), alle anderen spielen nur ab (bilder). Stärke und Länge der Wirkung hängen nicht an den Zügen.

const Rauch := preload("res://rauch.gd")
const GLB := "res://models/rauchzeug.glb"      # art/rauchzeug.py
const SORTE := {
	"zigarette": {"n": 8, "lang": 0.2, "dick": 0.018, "m": "Zig", "farbe": Color(0.86, 0.88, 0.92, 0.5), "gr": 0.2, "tempo": 2.1, "streu": 7.0},
	"joint": {"n": 6, "lang": 0.22, "dick": 0.029, "m": "Joint", "farbe": Color(0.68, 0.9, 0.52, 0.66), "gr": 0.5, "tempo": 1.5, "streu": 20.0},
	"zigarre": {"n": 12, "lang": 0.25, "dick": 0.036, "m": "Zigarre", "farbe": Color(0.93, 0.9, 0.86, 0.42), "gr": 0.26, "tempo": 1.1, "streu": 13.0},
}
const REST := 0.16          # so viel vom Rumpf bleibt am Stummel
const ZUG_MIN := 0.6        # Host: kürzester Zug (s), so lange braucht die Hand zum Mund
const ZUG_MAX := 2.1        # danach geht jedem die Luft aus
const PAUSE := 1.0          # Host: Hand runter, ausatmen
const ZUENDEN := 1.8
const AUS_T := 0.34         # so lange nach dem Zug kommt der Rauch
const HUST := 0.1           # Hust-Witz je Zug, gierige Züge husten öfter
const MUND := Vector3(0.0, -0.147, -0.37)      # im Kopf-Modell
const HAND := Vector3(0.0, -0.55, -0.04)       # im Arm-Modell
const EGO_MUND := Vector3(0.0, -0.15, -0.25)
const EGO_RUHE := Vector3(0.24, -0.25, -0.52)

var main: Node
var headless := DisplayServer.get_name() == "headless"
var srv := {}               # Host: peer -> {k, n, an: Zug seit (s, -1 = keiner), los, frei, ende}
var bilder := {}            # peer -> Zustand und Knoten, siehe _neu()
var ich_ziehe := false      # Klick wird noch gehalten
var wunsch_ms := -9999      # Klick, den der Host noch nicht angenommen hat (kam z. B. beim Ausatmen)
var frag_ms := 0
var sperre_ms := 0          # Feuerzeug läuft schon
var erklaert := false
var ego: Dictionary = {}
var halt_t := -1.0          # nur Kontrollbilder: Zeit im Ablauf festhalten


func _ready() -> void:
	if headless:
		return
	var r := 22050
	main.sfx["feuerzeug"] = main._wav(_rauschen(r, 0.34, func(t): return exp(-t * 60.0) + (exp(-(t - 0.13) * 22.0) * 0.7 if t > 0.13 else 0.0), 0.15), r)
	main.sfx["ziehen"] = main._wav(_rauschen(r, 0.7, func(t): return sin(clampf(t / 0.7, 0, 1) * PI) * (0.35 + 0.25 * randf()), 0.6), r)
	main.sfx["pusten"] = main._wav(_rauschen(r, 0.8, func(t): return minf(1.0, t * 14.0) * exp(-t * 3.6) * 0.8, 0.82), r)
	main.sfx["husten"] = main._wav(_rauschen(r, 0.75, func(t): return exp(-fmod(t, 0.25) * 17.0) * (0.75 + 0.25 * sin(t * 1100.0)), 0.7), r)


func _rauschen(rate: int, lang: float, huelle: Callable, weich: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * lang))
	var lp := 0.0
	for i in s.size():
		lp = lp * weich + randf_range(-1.0, 1.0) * (1.0 - weich)
		s[i] = lp * huelle.call(float(i) / rate) * (1.0 + weich * 2.0)
	return s


# ---------------------------------------------------------------- Eigener Spieler

## Welche Sorte bei jemandem brennt ("" = keine)
func brennt(peer: int) -> String:
	return str(bilder[peer].k) if bilder.has(peer) and bilder[peer].an else ""


## Zeichnet dieses Modul das Ding in der Hand? (sonst hotbar.gd)
func zeigt(peer: int, k: String) -> bool:
	return SORTE.has(k) and brennt(peer) in ["", k]


## Wie viel noch übrig ist, 0..1
func rest(peer: int) -> float:
	return 1.0 - float(bilder[peer].n) / SORTE[bilder[peer].k].n if bilder.has(peer) else 0.0


## aus hotbar.nutzen: anzünden oder ziehen
func benutzen(k: String) -> void:
	var ms := Time.get_ticks_msec()
	if ms < sperre_ms:
		return
	if brennt(main._my_id()) == k:
		ich_ziehe = true
		wunsch_ms = ms
		return
	if int(main.my_inv.get(k, 0)) <= 0:
		return
	sperre_ms = ms + int(ZUENDEN * 1000.0)
	main.req_item.rpc_id(1, k, "use")
	if not erklaert:
		erklaert = true
		main.notify_local("Nochmal klicken: ein Zug. Gedrückt halten: ein dicker Zug.")


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_zug() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var t := Time.get_ticks_msec() / 1000.0
	if not srv.has(s) or float(srv[s].an) >= 0.0 or t < float(srv[s].frei):
		return
	srv[s].an = t
	srv[s].los = false
	zug_fx.rpc(s, srv[s].k, srv[s].n)


@rpc("any_peer", "call_local", "reliable")
func req_los() -> void:
	if multiplayer.is_server() and srv.has(main._sender()):
		srv[main._sender()].los = true


func _host(t: float) -> void:
	for s in srv:
		var d: Dictionary = srv[s]
		if main._player(s) == null:
			srv.erase(s)
			return  # der Rest kommt im nächsten Bild dran
		if float(d.an) < 0.0:
			if t > float(d.ende):  # Wirkung vorbei: ausgegangen
				srv.erase(s)
				aus_fx.rpc(s)
				return
			continue
		var lang: float = t - float(d.an)
		if lang < ZUG_MAX and not (d.los and lang >= ZUG_MIN):
			continue
		var kraft := clampf((lang - ZUG_MIN) / (ZUG_MAX - ZUG_MIN), 0.0, 1.0)
		d.n = int(d.n) + 1
		d.an = -1.0
		d.frei = t + PAUSE
		puste_fx.rpc(s, d.k, d.n, kraft, randf() < HUST + 0.25 * kraft * kraft)
		if int(d.n) >= int(SORTE[d.k].n):
			srv.erase(s)
			return


# ---------------------------------------------------------------- Abspielen (alle)

## aus main.smoke_fx: jemand zündet sich etwas an
func anzuenden(peer: int, k: String) -> void:
	if not SORTE.has(k) or main._player(peer) == null:
		return
	if multiplayer.is_server():
		var t := Time.get_ticks_msec() / 1000.0
		srv[peer] = {"k": k, "n": 0, "an": -1.0, "los": false, "frei": t + ZUENDEN, "ende": t + float(main.RAUCH[k].dur)}
	var d := _bild(peer)
	if d.an:  # der alte Rest fliegt weg
		_stummel(d)
	_sorte(d, k)
	d.an = true
	d.n = 0
	d.l = SORTE[k].lang
	d.asche = 0.0
	_phase(d, "zuend")


@rpc("authority", "call_local", "reliable")
func zug_fx(peer: int, k: String, n: int) -> void:
	var d := _stand(peer, k, n)
	if d.is_empty():
		return
	_phase(d, "zug")
	if peer == main._my_id():
		wunsch_ms = -9999
		if not ich_ziehe:
			req_los.rpc_id(1)


@rpc("authority", "call_local", "reliable")
func puste_fx(peer: int, k: String, n: int, kraft: float, husten: bool) -> void:
	var d := _stand(peer, k, n)
	if d.is_empty():
		return
	d.kraft = kraft
	d.husten = husten
	_phase(d, "puste")


@rpc("authority", "call_local", "reliable")
func aus_fx(peer: int) -> void:
	if bilder.has(peer) and bilder[peer].an:
		_weg(bilder[peer])


## Zustand nachziehen: wer später dazukam, kennt das Ding noch nicht
func _stand(peer: int, k: String, n: int) -> Dictionary:
	if not SORTE.has(k) or main._player(peer) == null:
		return {}
	var d := _bild(peer)
	if not d.an or d.k != k:
		_sorte(d, k)
		d.an = true
		d.l = _laenge(k, n)
	d.n = n
	return d


func _phase(d: Dictionary, ph: String) -> void:
	d.ph = ph
	d.t = 0.0
	d.schon = 0


func _laenge(k: String, n: float) -> float:
	return SORTE[k].lang * lerpf(1.0, REST, clampf(n / SORTE[k].n, 0.0, 1.0))


# ---------------------------------------------------------------- Knoten (je Raucher einmal gebaut, danach wiederverwendet)

func _bild(peer: int) -> Dictionary:
	var p = main._player(peer)
	if bilder.has(peer) and bilder[peer].p == p:
		return bilder[peer]
	var d := {"p": p, "peer": peer, "k": "zigarette", "an": false, "n": 0, "ph": "hand", "t": 0.0, "schon": 0, "kraft": 0.0, "husten": false, "hust_t": 0.0,
		"l": 0.2, "asche": 0.0, "w": 0.0, "arm": false, "spitze": Vector3.ZERO, "mund": Vector3.ZERO, "vor": Vector3.FORWARD, "ring_i": 0, "wolke_i": 0, "s_v": Vector3.ZERO, "s_t": 9.0}
	bilder[peer] = d
	if headless:
		return d
	d.fig = _stange(p.model)
	d.feuer = _feuerzeug(p.model)
	var halter := Node3D.new()  # alles, was in der Welt bleibt, wenn die Figur weitergeht
	halter.top_level = true
	p.add_child(halter)
	d.faden = Rauch.neu(Color(0.9, 0.91, 0.94, 0.42), 14, 1.9, 0.055, 0.34, 0.003)
	d.faden.emitting = false
	halter.add_child(d.faden)
	d.wolken = []
	for i in 2:  # zwei im Wechsel, sonst schneidet der nächste Zug die alte Wolke ab
		var e := Rauch.neu(Color.WHITE, 26, 2.4, 0.3, 1.0, 0.02)
		e.emitting = false
		e.one_shot = true
		halter.add_child(e)
		d.wolken.append(e)
	d.ringe = []
	for i in 3:
		var mi := _teil(halter, "Rauchring")
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		mi.material_override = m
		mi.visible = false
		d.ringe.append({"mi": mi, "m": m, "t": 9.0, "v": Vector3.ZERO})
	d.krumen = CPUParticles3D.new()
	d.krumen.emitting = false
	d.krumen.one_shot = true
	d.krumen.amount = 7
	d.krumen.lifetime = 0.9
	d.krumen.explosiveness = 0.9
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.016
	d.krumen.mesh = bm
	d.krumen.material_override = main._mat(Color(0.5, 0.49, 0.48))
	d.krumen.spread = 40.0
	d.krumen.initial_velocity_max = 0.25
	d.krumen.gravity = Vector3(0, -4.0, 0)
	halter.add_child(d.krumen)
	d.stummel = _stange(halter)
	d.stummel.n.visible = false
	return d


func _teil(an: Node, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if name != "":
		mi.mesh = main.glb_mesh(GLB, name)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	an.add_child(mi)
	return mi


func _stange(an: Node) -> Dictionary:
	var n := Node3D.new()
	an.add_child(n)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(1, 0.42, 0.1)
	g.emission_enabled = true
	g.emission = Color(1, 0.33, 0.05)
	var s := {"n": n, "ende": _teil(n, ""), "rumpf": _teil(n, ""), "zipfel": _teil(n, "JointZipfel"), "glut": _teil(n, "Glut"), "asche": _teil(n, "Asche"), "gm": g, "k": ""}
	s.glut.material_override = g
	return s


func _feuerzeug(an: Node) -> Dictionary:
	var n := Node3D.new()
	an.add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/drehtisch.glb", "Feuerzeug")
	var ab := mi.mesh.get_aabb()
	mi.scale = Vector3.ONE * (0.1 / ab.size.y)
	mi.position = -ab.get_center() * mi.scale - Vector3(0, 0.05, 0)  # Oberkante im Ursprung
	n.add_child(mi)
	var fl := Node3D.new()
	fl.visible = false
	n.add_child(fl)
	for i in 2:  # außen orange, innen hell
		var k := SphereMesh.new()
		k.radius = 0.013 - i * 0.006
		k.height = 0.06 - i * 0.026
		k.radial_segments = 6
		k.rings = 3
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.95, 0.6) if i == 1 else Color(1.0, 0.52, 0.08, 0.8)
		if i == 0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var f := _teil(fl, "")
		f.mesh = k
		f.material_override = m
		f.position.y = 0.026 - i * 0.008
	n.visible = false
	return {"n": n, "fl": fl}


func _flackern(fl: Node3D, t: float) -> void:
	fl.visible = t > 0.42 and t < 1.15
	fl.scale = Vector3(1.0, 0.95 + 0.2 * sin(t * 47.0), 1.0)
	fl.rotation.z = 0.16 * sin(t * 31.0)


func _sorte(d: Dictionary, k: String) -> void:
	d.k = k
	if headless:
		return
	for e in d.wolken:
		e.color = SORTE[k].farbe
		e.spread = SORTE[k].streu
		(e.mesh as QuadMesh).size = Vector2.ONE * float(SORTE[k].gr)
		e.gravity = Vector3(0.05, 0.22 if k != "joint" else 0.12, 0.0)
		e.damping_min = 0.6
		e.damping_max = 1.1


## Länge, Glut und Asche einstellen. heiss: 0 kalt, 1 glimmt, 5 beim Ziehen
func _stange_setzen(s: Dictionary, k: String, l: float, heiss: float, asche: float) -> void:
	var c: Dictionary = SORTE[k]
	if s.k != k:
		s.k = k
		s.ende.mesh = main.glb_mesh(GLB, c.m + "Ende")
		s.rumpf.mesh = main.glb_mesh(GLB, c.m + "Rumpf")
	var ab: float = {"zigarette": 0.07, "joint": 0.06, "zigarre": 0.1}[k]
	s.rumpf.position.z = -ab
	s.rumpf.scale.z = l
	var spitz := -ab - l
	s.zipfel.visible = k == "joint" and heiss <= 0.0
	s.zipfel.position.z = spitz
	s.glut.visible = heiss > 0.0
	s.asche.visible = heiss > 0.0
	var r: float = c.dick * (lerpf(0.68, 1.0, l / c.lang) if k == "joint" else 1.0)  # der Joint wird nach hinten dünner
	s.glut.position.z = spitz
	s.glut.scale = Vector3.ONE * r * (1.0 + 0.05 * heiss)
	s.asche.position.z = spitz
	s.asche.scale = Vector3(r, r, r * (0.7 + asche * 1.5))
	s.gm.emission_energy_multiplier = 0.3 + 0.3 * heiss  # mehr brennt im Bild nur weiß aus
	s.gm.albedo_color = Color(0.75, 0.2, 0.06).lerp(Color(1, 0.62, 0.2), clampf(heiss / 5.0, 0.0, 1.0))


func _spitze(d: Dictionary, s: Dictionary) -> Vector3:
	return s.n.global_transform * Vector3(0, 0, s.glut.position.z - 0.01)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.players_node == null:
		return
	if multiplayer.multiplayer_peer and multiplayer.is_server():
		_host(Time.get_ticks_msec() / 1000.0)
	_eingabe(Time.get_ticks_msec())
	for p in main.players_node.get_children():
		var k: String = main.hotbar.hand.get(p.peer_id, "")
		if SORTE.has(k) or bilder.has(p.peer_id):
			_tick(_bild(p.peer_id), k, delta)
	if not headless:
		_ego_aufraeumen()


func _eingabe(ms: int) -> void:
	if ich_ziehe and (not Input.is_action_pressed("chop") or main.overlay_kind != ""):
		ich_ziehe = false
		req_los.rpc_id(1)
	if wunsch_ms > 0 and ms >= frag_ms:
		frag_ms = ms + 100
		if brennt(main._my_id()) == "" or (not ich_ziehe and ms > wunsch_ms + 600):
			wunsch_ms = -9999
		else:
			req_zug.rpc_id(1)


func _tick(d: Dictionary, gewaehlt: String, delta: float) -> void:
	var p = d.p
	if not d.an and SORTE.has(gewaehlt) and d.k != gewaehlt:
		_sorte(d, gewaehlt)
	d.t = halt_t if halt_t >= 0.0 else d.t + delta
	var in_hand: bool = gewaehlt == d.k
	var t: float = d.t
	var w := 0.0       # Hand am Mund
	var heiss := 0.0
	if d.an:
		heiss = 1.3 + 0.25 * sin(t * 3.0)
		match str(d.ph):
			"zuend":
				w = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(1.35, ZUENDEN, t))
				heiss = 4.0 * smoothstep(0.75, 1.1, t) if t < 1.3 else heiss
				if t >= 0.42 and d.schon == 0:
					d.schon = 1
					_ton(p, "feuerzeug", -4.0, 1.0)
				if t >= 1.3 and d.schon == 1:
					d.schon = 2
					_wolke(d, 0.15)
				if t >= ZUENDEN:
					_phase(d, "hand")
			"zug":
				w = smoothstep(0.0, 0.3, t)
				heiss = lerpf(1.3, 5.0, smoothstep(0.25, 0.7, t)) + 0.5 * sin(t * 23.0)
				if t >= 0.25 and d.schon == 0:
					d.schon = 1
					_ton(p, "ziehen", -8.0, 1.05)
				var ziel := _laenge(d.k, d.n + smoothstep(0.3, ZUG_MAX, t))
				d.l = minf(d.l, ziel)
				d.asche = minf(1.0, d.asche + delta * 0.45 * smoothstep(0.2, 0.4, t))
			"puste":
				w = 1.0 - smoothstep(0.0, 0.32, t)
				d.l = move_toward(d.l, _laenge(d.k, d.n), delta * 0.05)
				_puste(d, t)
	if d.hust_t > 0.0:
		d.hust_t -= delta
	if headless:
		return
	var sichtbar: bool = d.an or in_hand
	_figur(d, w, heiss, in_hand, sichtbar)
	var in_ego: bool = main.haende._ego() != null and p == main.local_player and in_hand and main.haende.foto_hoch <= 0.0 and main.overlay_kind == "" and not main.build_mode and not main.schleichen.haelt(d.peer)
	if in_ego:
		_ego(d, w, heiss, delta)
	d.faden.emitting = d.an and heiss > 0.0 and (in_ego or not p.cam or not p.first_person)
	d.faden.global_position = d.spitze
	_ringe(d, delta)
	if d.s_t < 1.6:
		_stummel_flug(d, delta)


func _puste(d: Dictionary, t: float) -> void:
	if t >= AUS_T and d.schon == 0:
		d.schon = 1
		_ton(d.p, "pusten", -7.0 + d.kraft * 5.0, 1.15 - d.kraft * 0.3)
		_wolke(d, 0.35 + 0.65 * d.kraft)
	if t >= 0.62 and d.schon == 1:
		d.schon = 2
		if d.asche > 0.55 and not headless:  # Asche abschnippen
			d.asche = 0.0
			d.krumen.global_position = d.spitze
			d.krumen.restart()
		if d.husten:
			_husten(d)
		elif d.k == "joint" and randf() < 0.35 and not headless:
			main.float_text(d.p.global_position + Vector3(0, 2.6, 0), ["hihi", "hehe...", "hahaha", "Uiuiui!"].pick_random(), Color(0.7, 1.0, 0.5), 60)
	if t >= PAUSE - 0.05:
		if d.n >= int(SORTE[d.k].n):
			_weg(d)
		else:
			_phase(d, "hand")


func _husten(d: Dictionary) -> void:
	d.hust_t = 0.75
	if headless:
		return
	_ton(d.p, "husten", 0.0, randf_range(0.85, 1.1))
	_wolke(d, 0.3)
	main.float_text(d.p.global_position + Vector3(0, 2.6, 0), ["*hust hust*", "*hust* ... alles gut!", "Kratzt ein bisschen.", "*hust* Mein Bart qualmt!"].pick_random(), Color(0.92, 0.92, 0.92), 56)
	if d.p == main.local_player:
		d.p.shake(0.22)


func _ton(p: Node3D, name: String, laut: float, hoehe: float) -> void:
	main.play_sfx(name, null if p == main.local_player else p.global_position + Vector3(0, 1.5, 0), laut, hoehe)


func _weg(d: Dictionary) -> void:
	_stummel(d)
	d.an = false
	d.ph = "hand"
	d.l = SORTE[d.k].lang
	d.n = 0


## Ausatmen: je Sorte anders, menge 0..1
func _wolke(d: Dictionary, menge: float) -> void:
	if headless:
		return
	var c: Dictionary = SORTE[d.k]
	var e: CPUParticles3D = d.wolken[d.wolke_i]
	d.wolke_i = 1 - d.wolke_i
	e.position = d.mund
	e.direction = d.vor
	var v: float = c.tempo * (0.55 + 0.6 * menge)
	e.initial_velocity_min = v * 0.6
	e.initial_velocity_max = v * 1.2
	e.scale_amount_min = 0.45 + 0.45 * menge
	e.scale_amount_max = 0.8 + 0.9 * menge
	e.explosiveness = 0.86 - 0.3 * menge  # langer Zug = langer Strahl
	e.lifetime = 1.5 + 1.3 * menge
	e.restart()
	if d.k == "zigarre" and menge > 0.3:
		for i in (3 if menge > 0.8 else (2 if menge > 0.55 else 1)):
			var r: Dictionary = d.ringe[(d.ring_i + i) % 3]
			r.t = -0.12 - i * 0.24
			r.v = d.vor * (1.55 - i * 0.12) + Vector3(0, 0.12, 0)
			r.mi.position = d.mund + d.vor * 0.12
			r.mi.basis = Basis.looking_at(d.vor, Vector3.UP)
			r["gr"] = 0.05 + 0.02 * menge
		d.ring_i = (d.ring_i + 1) % 3


func _ringe(d: Dictionary, delta: float) -> void:
	for r in d.ringe:
		if r.t > 2.9:
			continue
		r.t += delta
		r.mi.visible = r.t > 0.0 and r.t < 2.9
		if not r.mi.visible:
			continue
		r.v *= exp(-delta * 0.85)
		r.mi.position += r.v * delta
		var wo: float = sin(r.t * 7.0) * 0.07
		var gr: float = r.gr + 0.15 * (1.0 - exp(-r.t * 1.1))
		r.mi.scale = Vector3(gr * (1.0 + wo), gr * (1.0 - wo), gr * (0.85 + r.t * 0.35))
		r.m.albedo_color = Color(Rauch.rauch_stoff.albedo_color * Color(0.95, 0.94, 0.92), 0.85 * (1.0 - smoothstep(1.2, 2.8, r.t)))


## Der Rest fliegt im Bogen weg
func _stummel(d: Dictionary) -> void:
	if headless:
		return
	_stange_setzen(d.stummel, d.k, _laenge(d.k, SORTE[d.k].n), 0.7, 0.2)
	d.stummel.n.position = d.spitze
	d.stummel.n.visible = true
	d.s_t = 0.0
	var seite: Vector3 = d.vor.cross(Vector3.UP).normalized()
	d.s_v = d.vor * 2.6 + seite * 0.9 + Vector3(0, 2.4, 0)
	_ton(d.p, "klack", -16.0, 2.2)


func _stummel_flug(d: Dictionary, delta: float) -> void:
	d.s_t += delta
	var n: Node3D = d.stummel.n
	var boden: float = d.p.global_position.y + 0.03
	if n.position.y > boden or d.s_v.y > 0.0:
		d.s_v.y -= 9.0 * delta
		n.position += d.s_v * delta
		n.rotation += Vector3(15.0, 3.0, 0.0) * delta
	elif n.position.y != boden:
		n.position.y = boden
		n.rotation = Vector3(0, n.rotation.y, 0)
	n.visible = d.s_t < 1.6


# ---------------------------------------------------------------- Figur (sehen alle)

func _figur(d: Dictionary, w: float, heiss: float, in_hand: bool, sichtbar: bool) -> void:
	var p = d.p
	var s: Dictionary = d.fig
	s.n.visible = sichtbar
	d.feuer.n.visible = false
	var frei: bool = sichtbar and not (p.chopping or p.hammer_t > 0.0 or p.emote_t > 0.0 or p.cheer_t > 0.0 or p.gliding or p.has_meta("foto_pose") or p.has_meta("holztafel") or p.has_meta("karte") or main.schleichen.haelt(d.peer))
	var arm: bool = frei and (in_hand or w > 0.0)
	if d.arm and not arm:
		p.arm_r.rotation = Vector3(p.arm_r.rotation.x, 0.0, 0.15)
	d.arm = arm
	if not sichtbar:
		return
	if d.hust_t > 0.0:
		p.head.rotation.x = -absf(sin(d.hust_t * 12.5)) * 0.45
	var kopf: Transform3D = p.head.transform
	var mund: Vector3 = kopf * MUND
	var vor: Vector3 = (kopf.basis * Vector3(0.1 if in_hand else 0.45, -0.16, -1.0)).normalized()
	if d.ph == "zuend":
		vor = (kopf.basis * Vector3(-0.22, -0.05, -1.0)).normalized()
	var pos := mund
	var dir := vor
	if arm:
		var ziel: Vector3 = mund + vor * 0.07 + Vector3(0.05, -0.05, 0.0)
		var q := Quaternion(Vector3.DOWN, (ziel - p.arm_r.position).normalized())
		var ruhe := Quaternion.from_euler(Vector3(0.85 - p.arm_l.rotation.x * 0.25, 0.0, 0.12))
		p.arm_r.quaternion = ruhe.slerp(q, w)
		var hand: Vector3 = p.arm_r.transform * HAND
		pos = (hand + Vector3(-0.03, 0.05, -0.04)).lerp(mund, smoothstep(0.55, 1.0, w))
		dir = Vector3(-0.35, 0.45, -1.0).normalized().slerp(vor, w)
	s.n.position = pos
	s.n.basis = Basis.looking_at(dir, Vector3.UP)
	_stange_setzen(s, d.k, d.l, heiss, d.asche)
	if not p.cam or not p.first_person:
		d.spitze = _spitze(d, s)
		d.mund = p.model.global_transform * (mund + vor * 0.05)
		d.vor = (p.model.global_basis * Vector3(0, 0.12, -1)).normalized()
	if d.ph == "zuend" and frei:  # linke Hand hält das Feuerzeug an die Spitze
		var l: float = smoothstep(0.08, 0.38, d.t) * (1.0 - smoothstep(1.1, 1.45, d.t))
		var spitz: Vector3 = s.n.transform * Vector3(0, 0, s.glut.position.z)
		p.arm_l.quaternion = Quaternion.IDENTITY.slerp(Quaternion(Vector3.DOWN, (spitz + Vector3(0, -0.12, 0) - p.arm_l.position).normalized()), l)
		d.feuer.n.position = (p.arm_l.transform * Vector3(0, -0.6, -0.05)).lerp(spitz + Vector3(0, -0.045, 0), smoothstep(0.6, 1.0, l))
		d.feuer.n.visible = l > 0.02
		_flackern(d.feuer.fl, d.t)
		if l <= 0.0:
			p.arm_l.rotation = Vector3(0, 0, -0.15)


# ---------------------------------------------------------------- Ich-Sicht

func _ego_bauen(cam: Camera3D) -> void:
	if not ego.is_empty() and is_instance_valid(ego.n):
		ego.n.queue_free()
	var n := Node3D.new()
	n.name = "RauchEgo"
	cam.add_child(n)
	ego = {"n": n, "s": _stange(n), "r": main.haende.neue_hand(true, n), "l": main.haende.neue_hand(true, n), "feuer": _feuerzeug(n), "da": 0.0, "bild": -9}
	ego.r.visible = true


func _ego(d: Dictionary, w: float, heiss: float, delta: float) -> void:
	var p = d.p
	if ego.is_empty() or not is_instance_valid(ego.n) or ego.n.get_parent() != p.cam:
		_ego_bauen(p.cam)
	ego.bild = Engine.get_process_frames()
	ego.n.visible = true
	p.view_pivot.visible = false
	ego.da = minf(1.0, ego.da + delta * 4.0)  # frisch gewählt: kommt von unten ins Bild
	var bob := Vector3(sin(p.walk_t) * 0.008, -absf(sin(p.walk_t)) * 0.014, 0.0) + Vector3(0, sin(Time.get_ticks_msec() * 0.0016) * 0.004, 0)
	var auf := 1.0 - smoothstep(0.0, 1.0, ego.da)
	var hust := sin(d.hust_t * 25.0) * 0.02 if d.hust_t > 0.0 else 0.0
	var pos: Vector3 = (EGO_RUHE + bob + Vector3(0, -0.35 * auf, 0)).lerp(EGO_MUND, w) + Vector3(0, hust, 0)
	pos += Vector3(0.05, -0.05, 0.02) * sin(w * PI)  # kleiner Bogen statt gerader Linie
	var vor := Vector3(-0.12 if d.ph == "zuend" else 0.04, 0.1, -1.0).normalized()
	var dir := Vector3(-0.75, 0.42, -0.6).normalized().slerp(vor, w)
	ego.s.n.position = pos
	ego.s.n.basis = Basis.looking_at(dir, Vector3.UP)
	_stange_setzen(ego.s, d.k, d.l, heiss, d.asche)
	# Finger halten es kurz vor dem Mundstück
	var griff: Vector3 = pos + dir * 0.03
	ego.r.position = griff + Vector3(0.035, -0.055, 0.075).lerp(Vector3(0.06, -0.075, 0.03), w)
	ego.r.basis = main.haende.hand_basis(Basis.from_euler(Vector3(0.45, 0.35, -0.75).lerp(Vector3(0.95, 0.6, -0.7), w)), false)
	d.spitze = _spitze(d, ego.s)
	d.mund = p.cam.global_transform * Vector3(0.0, -0.13, -0.32)
	d.vor = (p.cam.global_basis * Vector3(0, 0.1, -1)).normalized()
	var l := 0.0
	if d.ph == "zuend":
		l = smoothstep(0.08, 0.4, d.t) * (1.0 - smoothstep(1.1, 1.45, d.t))
	ego.l.visible = l > 0.01
	ego.feuer.n.visible = l > 0.01
	_flackern(ego.feuer.fl, d.t)
	if l > 0.01:
		var spitz: Vector3 = ego.s.n.transform * Vector3(0, 0, ego.s.glut.position.z)
		var f: Vector3 = Vector3(-0.3, -0.55, -0.45).lerp(spitz + Vector3(-0.026, -0.012, 0.004), l)
		ego.feuer.n.position = f
		ego.l.position = f + Vector3(-0.045, -0.075, 0.07)
		ego.l.basis = main.haende.hand_basis(Basis.from_euler(Vector3(0.5, -0.45, 0.9)), true)


## Ich-Sicht vorbei oder etwas anderes in der Hand: Werkzeug-Hand wieder zeigen
func _ego_aufraeumen() -> void:
	if ego.is_empty() or not is_instance_valid(ego.n) or not ego.n.visible or ego.bild == Engine.get_process_frames():
		return
	ego.n.visible = false
	ego.da = 0.0
	var lp = main.local_player
	if lp and is_instance_valid(lp) and lp.view_pivot:
		lp.view_pivot.visible = lp.first_person


# ---------------------------------------------------------------- Kontrollbilder (--u149rauch)

func posen() -> void:
	var lp = main.local_player
	var platz: Vector3 = main.FIRE_POS + Vector3(0, 0.3, 11)
	var stell := func(peer: int, k: String, n: float, ph: String, t: float) -> Dictionary:
		var d := _bild(peer)
		_sorte(d, k)
		d.an = ph != "kalt"
		d.n = int(n)
		d.l = _laenge(k, n)
		d.asche = 0.8 if ph == "zug" else 0.3
		_phase(d, ph if d.an else "hand")
		d.husten = false
		halt_t = t
		return d
	var ich := func(k: String, n: float, ph: String, t: float) -> void:
		main._pose(platz, main.FIRE_POS + Vector3(-9, 1.5, 0), -0.02)
		main.inv.get_or_add(1, {})[k] = 3
		main._send_inv(1)
		main.cfg.leiste[0] = k
		main.hotbar.wahl = 2
		await get_tree().create_timer(0.8).timeout
		var d: Dictionary = stell.call(1, k, n, ph, t)
		if ph == "puste":
			d.kraft = 1.0
	for x in [["r_kalt", "zigarette", 0, "kalt", 0.0], ["r_feuer", "zigarette", 0, "zuend", 0.9], ["r_zug", "zigarette", 2, "zug", 1.2], ["r_hand", "zigarre", 4, "hand", 1.0],
			["r_aus_zig", "zigarette", 3, "puste", -1.0], ["r_aus_joint", "joint", 2, "puste", -1.0], ["r_aus_zigarre", "zigarre", 3, "puste", -1.0], ["r_stummel", "zigarette", 8, "puste", -1.0]]:
		main.shot_posen.append([x[0], func(): await ich.call(x[1], x[2], x[3], x[4])])
	var alle := func(ph: String, t: float, n: float, axt: bool) -> void:  # drei Freunde nebeneinander, jeder mit etwas anderem
		main.hotbar.wahl = 0
		bilder[1].an = false
		main._pose(platz, main.FIRE_POS + Vector3(-9, 1.5, 0), -0.1)
		var vor: Vector3 = Basis(Vector3.UP, lp.yaw) * Vector3.FORWARD
		var rechts := vor.cross(Vector3.UP)
		for i in 3:
			var f = main._spawn_player(2 + i)
			f.position = lp.position + vor * 2.7 + rechts * (i - 1) * 1.25
			f.target_pos = f.position
			f.yaw = lp.yaw + PI - 0.7
			f.target_yaw = f.yaw
			main.hotbar.hand[2 + i] = "" if axt else SORTE.keys()[i]
		await get_tree().create_timer(0.8).timeout
		for i in 3:
			stell.call(2 + i, SORTE.keys()[i], n, ph, t).kraft = 1.0
	for x in [["r_f_hand", "hand", 1.0, 0, false], ["r_f_feuer", "zuend", 0.9, 0, false], ["r_f_zug", "zug", 1.2, 2, false], ["r_f_aus", "puste", -1.0, 3, false], ["r_f_axt", "hand", 1.0, 3, true]]:
		main.shot_posen.append([x[0], func(): await alle.call(x[1], x[2], x[3], x[4])])
	main.shot_posen.append(["r_f_husten", func():
		await alle.call("puste", -1.0, 3, false)
		await get_tree().create_timer(0.9).timeout
		_husten(bilder[3])
		bilder[3].hust_t = 1.9
		halt_t = -1.0])


# ---------------------------------------------------------------- Prüfen (main.selftest, Host)

func selbsttest() -> Array:
	var f := []
	var inv0: Dictionary = main.inv.get(1, {}).duplicate()
	var bf0: Dictionary = main.buffs.get(1, {}).duplicate()
	srv.erase(1)
	main._give(1, "zigarette", 1)
	var vorher: int = main.inv[1].zigarette
	main.req_item("zigarette", "use")
	if not srv.has(1) or int(main.inv[1].zigarette) != vorher - 1 or brennt(1) != "zigarette":
		f.append("rauchen anzünden")
		return f
	var bis: float = main.buffs[1].zig
	req_zug()
	if float(srv[1].an) >= 0.0:
		f.append("rauchen zug beim anzünden")
	for i in 8:
		srv[1].frei = 0.0
		req_zug()
		var t: float = srv[1].an
		if t < 0.0:
			f.append("rauchen zug %d" % i)
			break
		req_los()
		_host(t + ZUG_MIN * 0.5)
		if int(srv[1].n) != i:
			f.append("rauchen zu schnell")
		if i == 1:
			req_zug()  # doppelt zählt nicht
		_host(t + ZUG_MIN + 0.01)
	if srv.has(1) or int(bilder[1].n) != 8:
		f.append("rauchen stummel")
	if absf(float(main.buffs[1].zig) - bis) > 0.001:
		f.append("rauchen wirkung verlängert")
	req_zug()
	if srv.has(1):
		f.append("rauchen ohne zigarette")
	if _laenge("joint", 6) >= _laenge("joint", 3) or _laenge("joint", 3) >= SORTE.joint.lang:
		f.append("rauchen länge")
	bilder[1].an = false
	bilder[1].n = 0
	main.inv[1] = inv0
	main.buffs[1] = bf0
	main._send_inv(1)
	return f
