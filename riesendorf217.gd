extends Node
## Runde 217: das Dorf auf dem gefallenen Riesen (riesen217.gd). Winzige Leute mit Koffern ziehen ein und streiten sich um die besten Plätze.
## Wer schlichtet, bekommt ein ordentliches Haus auf dem Platz. Sonst teilen sie ihn mit einem Strich, und das Haus wird schief. Sechs Häuser, dann feiern sie.
## Host: prog.riesen217.d {h: [1 gut, 2 schief], s: Platz mit Streit oder -1, f: 1 = Fest}

const BAU := preload("res://riese217_bau.gd")
const BK := preload("res://baukasten.gd")
const PLAETZE := [[2.3, 0.5], [3.7, -0.5], [5.2, 0.5], [6.6, -0.5], [8.0, 0.5], [9.4, -0.5]]   # [entlang des Stamms, quer]
const LEUTE := 7
const ERST := 14.0
const STREIT_S := 50.0         # so lange streiten sie, dann hilft nur noch der Strich
const NACH_S := 16.0
## Platz: [Name, der eine, der andere]
const STREIT := [
	["Wurzel-Eck", "Ich war zuerst da!", "Ich war gestern schon da! In Gedanken!"],
	["Astloch mit Aussicht", "Das ist MEIN Astloch!", "Du passt doch gar nicht durch!"],
	["Nasen-Blick", "Ich will neben der Nase wohnen!", "Und wenn er niest? Dann bist du weg!"],
	["Sonnen-Platz", "Mein Handtuch lag hier!", "Das war mein Handtuch!"],
	["Moos-Allee", "Hier kommt meine Badewanne hin!", "Du badest doch nie!"],
	["Kronen-Blick", "Penthouse! Meins!", "Du hast Höhenangst, Egon!"],
]
const FRIEDEN := ["Du nimmst das Haus, du die Aussicht. Fertig.", "Einer wohnt oben, einer unten. Wer schnarcht, zieht aus.", "Ihr heiratet einfach. Was? Doch, doch.", "Wer zuerst aufhört zu schreien, kriegt den Balkon.", "Ihr tauscht jeden Dienstag. Heute ist nicht Dienstag.", "Der Platz gehört jetzt mir. Ihr dürft drin wohnen."]
const DANKE := ["Na gut. Aber ich darf klingeln, wann ich will!", "Einverstanden. Ich mochte ihn eh schon immer.", "Gerecht! Schrecklich gerecht!"]
const STRICH := ["Dann eben ein Strich in der Mitte!", "Das ist MEINE Hälfte vom Klo!"]
const RUFE := ["Vorsicht, wo du hintrittst, du Riese!", "Nicht auf die Wäsche treten!", "Schuhe abputzen!", "Hier ist Tempo 0,3!", "Der Boden schnarcht. Miete wird gekürzt."]
const FEST := ["Prost! Auf unseren Boden!", "Tanzen! Aber leise, er schläft!", "Hoch lebe der große Trampel mit der Axt!"]

var r: Node                    # riesen217.gd
var warte := ERST
var haeuser := []
var leute := []                # {n, z: Ziel (entlang, quer), t}
var streit_bl := []
var stand_h := -1
var stand_s := -2
var stand_f := 0
var ruf_t := 5.0
var lampions: MeshInstance3D
var uhr := 0.0


func d() -> Dictionary:
	var x = r.st().get("d", {})
	return x if x is Dictionary else {}


func h() -> Array:
	var x = d().get("h", [])
	return x if x is Array else []


func s() -> int:
	return int(d().get("s", -1))


## Punkt auf dem Moosweg im Raum des Riesen
func ort(e: float, quer: float) -> Vector3:
	return Transform3D(Basis(Vector3.BACK, -(PI / 2 + BAU.neig())), Vector3(0, BAU.lage_y(), 0)) * Vector3(-(BAU.r(e) + 0.14), e, quer)


# ---------------------------------------------------------------- Host

func host(delta: float) -> void:
	if d().is_empty() or int(d().get("f", 0)) == 1:
		return
	if not r.im_wald().any(func(p): return p.global_position.distance_to(r.ort_()) < 45.0):
		return                 # ohne Zuschauer streitet es sich schlecht
	warte -= delta
	if h().is_empty() and s() < 0 and float(r.st().alter) < ERST:
		return
	if warte > 0.0:
		return
	if s() >= 0:
		_haus(2, 0)
	elif h().size() < PLAETZE.size():
		d()["s"] = h().size()
		warte = STREIT_S
		dorf_fx.rpc(d(), "streit", 0, randi())
	else:
		d()["f"] = 1
		dorf_fx.rpc(d(), "fest", 0, randi())


func _haus(gut: int, wer: int) -> void:
	h().append(gut)
	d()["s"] = -1
	warte = NACH_S
	dorf_fx.rpc(d(), "gut" if gut == 1 else "strich", wer, randi())


@rpc("any_peer", "call_local", "reliable")
func req_dorf(i: int) -> void:
	var w: int = r.main._sender()
	if not multiplayer.is_server() or r.ph() != 2 or d().is_empty():
		return
	if int(d().get("f", 0)) == 1:
		if r.darf(w, r.w(ort(6.0, 0.0)), 10.0, 1500):
			dorf_fx.rpc(d(), "tanz", w, randi())
			r.lohn(w, "dorf217", 1, 10.0, "honig", 2, "Die winzigen Leute ernennen dich zum Ehren-Riesen.")
		return
	if i != s() or i < 0 or not r.darf(w, r.w(ort(PLAETZE[i][0], 0.0)), 6.0, 500):
		return
	_haus(1, w)


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	if s() >= 0 and s() < PLAETZE.size():
		var o: Vector3 = r.w(ort(PLAETZE[s()][0], PLAETZE[s()][1]))
		if r.fk.schaut(o + Vector3(0, 0.5, 0), 4.2, 0.55):
			return ["streit", s()]
	elif int(d().get("f", 0)) == 1:
		var e: float = clampf(r.node.to_local(p).x, 1.5, 10.0)
		if p.y > 1.8 and r.fk.schaut(r.w(ort(clampf(e + 1.2, 1.5, 10.5), 0.0)) + Vector3(0, 0.3, 0), 3.5, 0.3):
			return ["fest"]
	return []


func prompt(t: Array) -> String:
	return "[E] Streit schlichten" if t[0] == "streit" else "[E] Mitfeiern"


func use(t: Array) -> void:
	req_dorf.rpc_id(1, t[1] if t.size() > 1 else 0)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func dorf_fx(neu: Dictionary, was: String, wer: int, zufall: int) -> void:
	r.st()["d"] = neu
	var m: Node = r.main
	if r.headless or r.fig == null or r.ich_ab(r.ort_()) > 50.0 or not r.fig.liegt:
		return
	var i: int = clampi(h().size() - (0 if was == "streit" else 1), 0, PLAETZE.size() - 1)
	var o: Vector3 = r.w(ort(PLAETZE[i][0], PLAETZE[i][1]))
	match was:
		"streit":
			m.play_sfx("schnatter", o, -2.0, 1.7)
			_blasen(i, STREIT[i][1], STREIT[i][2])
			if r.ich_ab(o) < 16.0:
				m.notify_local(tr("Zwei winzige Leute streiten sich um den Platz: %s. Schlichte!") % tr(STREIT[i][0]))
		"gut":
			m.play_sfx("hammer", o, -2.0, 1.6)
			m.confetti_at(o + Vector3(0, 0.8, 0))
			if wer == m._my_id():   # was man selbst gesagt hat, steht in den Meldungen, nicht über dem Kopf
				m.notify_local(tr(FRIEDEN[zufall % FRIEDEN.size()]))
			_blasen(i, DANKE[zufall % DANKE.size()], "")
		"strich":
			m.play_sfx("hammer", o, -2.0, 1.2)
			_blasen(i, STRICH[0], STRICH[1])
		"fest":
			m.play_sfx("feuerwerk", o, 0.0, 1.2)
			m.play_sfx("applaus", o, -8.0, 1.6)
			for x in [2.5, 6.0, 9.5]:
				m.confetti_at(r.w(ort(x, 0.0)) + Vector3(0, 1.5, 0))
			if r.ich_ab(r.ort_()) < 30.0:
				m.show_banner("DAS DORF IST FERTIG!", "Die winzigen Leute feiern. Feier mit!")
		"tanz":
			m.play_sfx("marimba", o, 0.0, 1.2)
			_blasen(i, FEST[zufall % FEST.size()], "")
			for x in [3.0, 5.5, 8.0]:
				m.chips(r.w(ort(x, 0.0)) + Vector3(0, 0.6, 0), Color.from_hsv(randf(), 0.6, 1.0), 14)


func _blasen(i: int, a: String, b: String) -> void:
	if streit_bl.is_empty():
		for k in 2:
			var bl: Label3D = r.fk.blase(r.node, 0.0)
			bl.set_meta("stimme", [["hell", 1.5], ["hektisch", 1.6]][k])
			streit_bl.append(bl)
	for k in 2:
		var bl: Label3D = streit_bl[k]
		var text: String = [a, b][k]
		bl.position = ort(PLAETZE[i][0] + (-0.45 if k == 0 else 0.45), PLAETZE[i][1]) + Vector3(0, 1.0 + 0.55 * k, 0)
		bl.text = tr(text)
		bl.visible = text != ""
	var jetzt := a
	r.in_sek(5.0, func():
		if not streit_bl.is_empty() and streit_bl[0].text == tr(jetzt):
			for bl in streit_bl:
				bl.visible = false)


## jedes Bild, nur nah: alles bauen, was fehlt, und die Leute laufen lassen
func nah(delta: float) -> void:
	if r.ph() != 2 or not r.fig.liegt:
		return
	uhr += delta
	var hh := h()
	while haeuser.size() < hh.size():
		var i := haeuser.size()
		var mi := MeshInstance3D.new()
		mi.mesh = _haus_netz(i, int(hh[i]) == 2)
		mi.position = ort(PLAETZE[i][0], PLAETZE[i][1]) - Vector3(0, 0.04, 0)
		mi.rotation = Vector3(0, 0.0 if PLAETZE[i][1] > 0.0 else PI, 0.16 if int(hh[i]) == 2 else 0.0)
		mi.visibility_range_end = 60.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.node.add_child(mi)
		haeuser.append(mi)
		if uhr > 1.0:
			r.plopp(mi, 1.0, 0.7)
	if leute.is_empty() and float(r.st().get("alter", 0.0)) > 5.0 or not leute.is_empty() and leute.size() < LEUTE:
		_neuer(leute.size())
	var fest: bool = int(d().get("f", 0)) == 1
	if fest and lampions == null:
		lampions = MeshInstance3D.new()
		lampions.mesh = _lampion_netz()
		lampions.visibility_range_end = 60.0
		lampions.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.node.add_child(lampions)
	var lp: Node3D = r.main.local_player
	var ich: Vector3 = r.node.to_local(lp.global_position)
	for k in leute.size():
		var e: Dictionary = leute[k]
		var n: Node3D = e.n
		e.t -= delta
		var zank: bool = s() >= 0 and k < 2
		if zank:
			var pl: Array = PLAETZE[s()]
			e.z = Vector2(pl[0] + (-0.3 if k == 0 else 0.3), pl[1])
		elif e.t < 0.0:
			e.t = randf_range(2.0, 6.0)
			e.z = Vector2(randf_range(1.8, 10.0), randf_range(-0.7, 0.7))
		var hier: Vector2 = e.p
		var zu: Vector2 = e.z - hier
		if zu.length() > 0.05:
			hier += zu.limit_length(delta * (1.6 if zank else 0.7))
			e.p = hier
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-zu.x, -zu.y), minf(1.0, delta * 8.0))
		elif zank:
			n.rotation.y = -PI / 2 if k == 0 else PI / 2     # Nase an Nase
		var huepf := absf(sin(uhr * (15.0 if zank else 9.0) + k)) * (0.12 if zank else 0.16 if fest else 0.05 if zu.length() > 0.05 else 0.0)
		n.position = ort(hier.x, hier.y) + Vector3(0, huepf, 0)
		if fest:
			n.rotation.y += delta * 5.0
	ruf_t -= delta
	if ruf_t < 0.0 and s() < 0 and not leute.is_empty() and ich.y > 1.8 and ich.x > 0.5 and ich.x < 11.0 and absf(ich.z) < 1.6:
		ruf_t = randf_range(12.0, 20.0)
		var i := 0
		for k in PLAETZE.size():
			if absf(PLAETZE[k][0] - ich.x) < absf(PLAETZE[i][0] - ich.x):
				i = k
		_blasen(i, (FEST if fest else RUFE).pick_random(), "")


func _neuer(k: int) -> void:
	var n := MeshInstance3D.new()
	n.mesh = r.fig.wicht(k)
	n.visibility_range_end = 50.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.node.add_child(n)
	var p := Vector2(1.4, 0.0)       # sie kommen die Rampe herauf
	n.position = ort(p.x, p.y)
	leute.append({"n": n, "p": p, "z": Vector2(randf_range(2.0, 9.0), randf_range(-0.6, 0.6)), "t": 6.0})


func abbau() -> void:
	for x in haeuser + leute.map(func(e): return e.n) + streit_bl + [lampions]:
		if x != null and is_instance_valid(x):
			x.queue_free()
	haeuser = []
	leute = []
	streit_bl = []
	lampions = null
	uhr = 0.0


## Der Riese verschwindet: die Leute nehmen ihre Koffer und laufen los, die Häuser gehen mit ihm
func auszug(alt: Node3D) -> void:
	for x in haeuser + [lampions]:
		if x != null and is_instance_valid(x):
			x.reparent(alt)
	haeuser = []
	lampions = null
	var m: Node = r.main
	if not leute.is_empty():
		m.play_sfx("schnatter", r.ort_(), 0.0, 1.8)
		m.float_text(r.w(ort(5.0, 0.0)) + Vector3(0, 1.4, 0), tr("Der Boden bewegt sich! Koffer packen! Wir suchen einen neuen!"), Color(1, 0.94, 0.7), 46)
	for k in leute.size():
		var n: Node3D = leute[k].n
		n.reparent(m)
		var ziel: Vector3 = r.w(Vector3(leute[k].p.x, 0, -5.0 - k * 0.3))
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", ziel, 1.2 + k * 0.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "global_position", ziel + (ziel - r.ort_()).normalized() * 7.0, 4.0)
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(n.queue_free)
	leute = []


# ---------------------------------------------------------------- Netze

func _haus_netz(i: int, schief: bool) -> Mesh:
	var n := BK.new(i + 3)
	var bunt: Color = BK.f(["e8505e", "4aa0e8", "ffb83a", "9a6ae0", "58b858", "f080b0"][i])
	match i % 3:
		0:   # Pilzhaus
			n.rohr([Vector3.ZERO, Vector3(0, 0.45, 0)], [0.27, 0.22], 10, BK.f("f4ead4"))
			n.kugel(Vector3(0, 0.5, 0), 0.42, bunt, 11, 6, Vector3(1, 0.72, 1))
			for k in 7:
				var w := k * 2.4
				n.kugel(Vector3(cos(w) * 0.3, 0.62 + 0.05 * (k % 3), sin(w) * 0.3), 0.055, BK.f("fff8ee"), 6, 3)
		1:   # Stiefel
			n.rohr([Vector3(0, 0.02, 0), Vector3(0, 0.75, 0)], [0.24, 0.26], 9, bunt)
			n.kugel(Vector3(0, 0.12, -0.26), 0.2, bunt, 8, 5, Vector3(0.95, 0.75, 1.2))
			n.rohr([Vector3(0, 0.72, 0), Vector3(0, 0.82, 0)], [0.3, 0.3], 9, BK.f("fff4e0"))
			n.rohr([Vector3(0, 0.8, 0), Vector3(0, 1.1, 0)], [0.32, 0.02], 8, BK.f("8a5a30"))
		2:   # Vogelhaus
			n.kiste(Vector3(0, 0.3, 0), Vector3(0.5, 0.6, 0.45), bunt)
			for s_ in [-1.0, 1.0]:
				n.kiste(Vector3(s_ * 0.16, 0.7, 0), Vector3(0.46, 0.06, 0.58), BK.f("7a4a2a"), Vector3(0, 0, -s_ * 0.7))
	n.kiste(Vector3(0, 0.15, -0.25 if i % 3 != 1 else -0.23), Vector3(0.17, 0.3, 0.06), BK.f("6a4226"))
	for s_ in [-1.0, 1.0]:
		n.kugel(Vector3(s_ * 0.16, 0.36, -0.2), 0.055, BK.f("ffe08a", true), 6, 4)
	n.rohr([Vector3(0.12, 0.6, 0.1), Vector3(0.12, 0.98, 0.1)], [0.045, 0.045], 6, BK.f("9a8a80"))
	if schief:   # ein Strich trennt alles, zwei Schilder schauen böse
		n.kiste(Vector3(0, 0.02, -0.4), Vector3(0.04, 0.03, 0.5), BK.f("ffffff"))
		n.kiste(Vector3(0, 0.4, -0.23), Vector3(0.03, 0.8, 0.1), BK.f("ffffff"))
		for s_ in [-1.0, 1.0]:
			n.kiste(Vector3(s_ * 0.3, 0.12, -0.42), Vector3(0.03, 0.24, 0.03), BK.f("6a4226"))
			n.kiste(Vector3(s_ * 0.3, 0.27, -0.43), Vector3(0.18, 0.12, 0.03), BK.f("e8505e" if s_ < 0.0 else "4aa0e8"))
	else:        # Blumen und eine Fahne
		for k in 4:
			var o := Vector3(-0.3 + 0.2 * k, 0.07, -0.42)
			n.kugel(o, 0.045, BK.f(["ff6b81", "ffe14a", "ffffff", "b07aff"][k]), 5, 3)
		n.rohr([Vector3(-0.2, 0.7, 0.1), Vector3(-0.2, 1.2, 0.1)], [0.015, 0.015], 4, BK.f("e8d8b8"))
		n.kiste(Vector3(-0.09, 1.12, 0.1), Vector3(0.22, 0.13, 0.015), bunt)
	return n.mesh("dorfhaus%d%s" % [i, "s" if schief else ""], r.main.zonen.blick_stoff)


func _lampion_netz() -> Mesh:
	var n := BK.new(5)
	for quer in [-0.95, 0.95]:   # je eine Kette an beiden Rändern, der Weg bleibt frei
		var vor := Vector3.ZERO
		for k in 7:
			var p := ort(lerpf(1.6, 10.3, k / 6.0), quer) + Vector3(0, 0.95, 0)
			if k > 0:
				n.rohr([vor, (vor + p) / 2 - Vector3(0, 0.14, 0), p], [0.012, 0.012], 3, BK.f("5a4030"))
				for t in [0.25, 0.5, 0.75]:
					n.kugel(vor.lerp(p, t) - Vector3(0, 0.2, 0), 0.075, BK.f(["ff7a5a", "ffe06a", "7ad8ff", "b8ff8a"][(k + int(t * 4)) % 4], true), 7, 4)
			n.rohr([p - Vector3(0, 1.1, 0), p], [0.025, 0.02], 4, BK.f("8a5a30"))
			vor = p
	return n.mesh("dorflampions", r.main.zonen.blick_stoff)
