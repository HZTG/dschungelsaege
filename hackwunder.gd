extends "res://einfallort.gd"
## Update 214 "Beim Hacken passiert öfter etwas": alle ein bis zwei Minuten Hacken kommt aus dem Baum eine Überraschung, dreizehn verschiedene.
## Der Host zählt je Spieler die Zeit und sagt an (Baum, Nummer, Seite), alle zeigen dasselbe. Nichts hält beim Hacken auf, fällt der Baum
## mittendrin, verschwindet alles. Ein paar davon lassen etwas Kleines da (je Spieler höchstens FUNDE am Camp-Tag).

const PLATZ := AABB()
const PAUSE := [50.0, 110.0]
const FUNDE := 3
const ARTEN := ["eichhorn", "tuer", "niesen", "kichern", "hose", "frosch", "specht", "nuesse", "glocke", "gaehnen", "brief", "wolke", "echo"]
## Nummer -> [Sache, Zahl, Satz]
const FUND := {0: ["kokos", 1, "Das Eichhörnchen hat dir eine Kokosnuss als Schweigegeld gegeben."], 7: ["splitter", 2, "Zwischen den Nüssen lagen 2 Axt-Splitter."],
	10: ["glueck", 1, "Im Umschlag steckte noch eine Glückskarte."], 4: ["harz", 1, "An der Unterhose klebte 1 Harz. Niemand fragt, warum."]}
const EICH := ["He! Das ist MEINE Wohnung!", "Miete zahle ich in Nüssen!", "Du schon wieder!", "Ich ziehe ja schon aus!"]
const MAUS := ["Geht das auch leiser? Ich schlafe!", "Wir haben schon alles, danke.", "Falsche Tür. Der Käse wohnt nebenan.", "Bitte klopfen! Ach so. Hast du ja."]
const FROSCH := ["Quak! Taxi!", "Quak! War das schon der Aufzug?", "Quak! Ich suche meine Prinzessin. Bist du das?"]
const SPECHT := ["Zu langsam! So geht das!", "Hübscher Takt. Darf ich mitspielen?", "He, das war MEIN Baum!"]
const GAEHN := ["Uaaah! Ist schon Montag?", "Nur noch fünf Jahre schlafen ...", "Ich hatte gerade so schön geträumt. Von Wasser."]
const BRIEFE := ["Post für dich: \"Lieber Holzfäller, die Aussicht hier oben ist schön. Bitte noch ein bisschen hacken. Dein Ast.\"", "Post für dich: \"Wer das liest, hat eine Axt in der Hand. Haha, erwischt!\"",
	"Post für dich: \"Suche Specht für ruhige Abende. Bitte nicht klopfen.\"", "Post für dich: \"Rechnung über 300 Jahre Schatten. Zu zahlen in guter Laune.\"", "Post für dich: \"Rosen sind rot, Harz klebt am Zeh. Du hackst so schön, es tut kaum weh.\""]
const HOSE := ["Oh! Meine Wäsche!", "Die hing da zum Trocknen!", "Nicht hinschauen!"]

var naechst := {}             # Host: Spieler -> Sekunden Hackzeit bis zur nächsten
var letzt := {}               # Host: Spieler -> ms des letzten Hiebs
var zuletzt := {}             # Host: Spieler -> die letzten Nummern
var _netze := {}              # Baumform -> Dreiecke (immer drei Ecken)
var laeuft := {}              # Baum -> [Knoten]


func offen() -> bool:
	return true


func bauen() -> void:
	pass


## Host, aus main.req_chop nach jedem Hieb
func schlag(s: int, i: int) -> void:
	if main.t_state[i] != 0 or main.t_zone[i] < 1 or i == main.stur.baum:
		return
	var jetzt := Time.get_ticks_msec()
	var vergangen := (jetzt - int(letzt.get(s, jetzt))) / 1000.0
	letzt[s] = jetzt
	naechst[s] = float(naechst.get(s, randf_range(PAUSE[0], PAUSE[1]) * 0.5)) - minf(vergangen, 3.0)  # nur Zeit, in der wirklich gehackt wird
	if naechst[s] > 0.0 or main.t_hp[i] < main.tree_max_hp(i) * 0.25:
		return
	var n := naechste(s)
	if n < 0 or not main.ereignisse.darf("wunder:%d" % n):
		zuletzt[s].pop_back()
		return
	naechst[s] = randf_range(PAUSE[0], PAUSE[1])
	ansagen(s, i, n)


func naechste(s: int) -> int:
	var alt: Array = zuletzt.get(s, [])
	var l: Array = main.ereignisse.waehle("wunder", range(ARTEN.size()).filter(func(k): return not k in alt))
	var n: int = -1 if l.is_empty() else l.pick_random()
	zuletzt[s] = (alt + [n]).slice(-7)
	return n


func ansagen(s: int, i: int, n: int) -> void:
	var p = main._player(s)
	var aus: Vector3 = main._flat(p.global_position) - main.tree_pos(i) if p else Vector3.BACK
	wunder_fx.rpc(i, n, s, aus.normalized() if aus.length() > 0.05 else Vector3.BACK, randi() % 100)
	if FUND.has(n) and fk.heute_frei(s, "hackwunder", FUNDE):
		fk.heute_plus(s, "hackwunder")
		main._give(s, FUND[n][0], FUND[n][1])
		_spaeter_sagen(s, FUND[n][2])


func _spaeter_sagen(s: int, text: String) -> void:
	get_tree().create_timer(3.5).timeout.connect(func():
		if main.in_game and main._player(s):
			main._tell(s, text))


func _process(_delta: float) -> void:
	for i in laeuft.keys():
		if main.t_state[i] != 0:  # der Baum fällt: alles springt ab
			for n in laeuft[i]:
				if is_instance_valid(n):
					main.chips(n.global_position, Color(0.5, 0.7, 0.35), 6)
					n.queue_free()
			laeuft.erase(i)


func _ding(i: int, mesh: String, pos: Vector3, aus: Vector3, gr := 1.0) -> MeshInstance3D:
	var m: MeshInstance3D = fk.letzter._ding(mesh, pos, gr)
	m.rotation.y = atan2(-aus.x, -aus.z)
	laeuft[i] = laeuft.get(i, []).filter(func(n): return is_instance_valid(n)) + [m]
	return m


## Wo die Rinde in dieser Höhe wirklich ist: [Abstand zur Mitte, wohin sie schaut]. tree_r ist nur das Maß am Boden, Knorren stehen weiter vor
func _rinde(i: int, seite: Vector3, y: float) -> Array:
	var teile: Array = main.tree_teile(i)
	var gut := [main.tree_r(i), seite]
	if teile.is_empty():
		return gut
	var form: String = teile[0][0]
	if not _netze.has(form):
		_netze[form] = main.baum_mesh[form].get_faces()
	var lage: Transform3D = teile[0][1]
	var inv := lage.affine_inverse()
	var mitte: Vector3 = main.tree_pos(i) + Vector3(0, y, 0)
	var von: Vector3 = inv * (mitte + seite * float(gut[0]) * 3.0)
	var ziel: Vector3 = inv * mitte
	var ecken: PackedVector3Array = _netze[form]
	var aussen := 0.0
	for k in range(0, ecken.size() - 2, 3):  # shortcut: alle Dreiecke, das passiert nur einmal je Überraschung
		var t: Variant = Geometry3D.segment_intersects_triangle(von, ziel, ecken[k], ecken[k + 1], ecken[k + 2])
		if t == null:
			continue
		var weit: float = (lage * (t as Vector3) - mitte).length()
		if weit > aussen:
			aussen = weit
			var quer: Vector3 = main._flat((lage.basis * (ecken[k + 1] - ecken[k])).cross(lage.basis * (ecken[k + 2] - ecken[k])))
			quer = quer.normalized() if quer.length() > 0.0001 else seite
			gut = [weit, quer if quer.dot(seite) > 0.0 else -quer]
	return gut


func rinde(i: int, seite: Vector3, y: float) -> float:
	return _rinde(i, seite, y)[0]


## Die Seite neben der Kerbe, die dem Spieler am meisten zugewandt ist: am kantigen Stamm säße ein Gesicht sonst um die Ecke
func _seite(i: int, aus: Vector3, z: int) -> Vector3:
	var best := aus
	var wert := -9.0
	for w in [0.6, -0.6, 0.4, -0.4]:
		var s := aus.rotated(Vector3.UP, w if z % 2 == 0 else -w)
		var v: float = (_rinde(i, s, 1.8)[1] as Vector3).dot(aus)
		if v > wert + 0.05:
			wert = v
			best = s
	return best


func _sagen(m: Node3D, h: float, text: String, sek := 2.6) -> void:
	sagt({"n": m}, h, text, sek)


@rpc("authority", "call_local", "reliable")
func wunder_fx(i: int, n: int, peer: int, aus: Vector3, z: int) -> void:
	if headless or i < 0 or i >= main.t_pos.size() or n < 0 or n >= ARTEN.size() or main.local_player == null or main.t_state[i] != 0 or main.local_player.global_position.distance_to(main.tree_pos(i)) > 32.0:
		return
	var tp: Vector3 = main.tree_pos(i)
	var r: float = main.tree_r(i)
	var h: float = main.tree_h(i)
	var seite := aus if ARTEN[n] in ["niesen", "kichern", "gaehnen"] else _seite(i, aus, z)  # Gesichter sitzen über der Kerbe, alles andere daneben
	var vor: Vector3 = _rinde(i, seite, 1.8)[1]
	var rand := tp + seite * r * 0.97
	var an := func(y: float) -> Vector3: return tp + seite * (rinde(i, seite, y) + 0.03) + Vector3(0, y, 0)
	var L: Node = fk.letzter
	match ARTEN[n]:
		"eichhorn":  # flitzt um den Stamm, schimpft und klettert hoch
			var m := _ding(i, "HwEich", an.call(1.0), seite, 1.5)
			main.play_sfx("schnatter", rand, -4.0, 1.8)
			var bahn := maxf(r, rinde(i, seite, 1.2))
			var tw := m.create_tween()
			tw.tween_method(func(t: float):
				var d := seite.rotated(Vector3.UP, (1.0 - t) * 4.0)
				m.global_position = tp + d * (bahn + 0.3) + Vector3(0, 1.9 - 0.9 * t + 0.12 * absf(sin(t * 25.0)), 0)
				m.rotation.y = atan2(-d.x, -d.z) + 1.4 * (1.0 - t), 0.0, 1.0, 0.8)
			tw.tween_callback(func(): _sagen(m, 1.1, EICH[z % EICH.size()], 2.2))
			tw.tween_interval(2.2)
			tw.tween_property(m, "rotation:x", -1.4, 0.12)
			tw.tween_property(m, "global_position:y", h, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(m.queue_free)
		"tuer":  # im Stamm geht eine Tür auf
			var o: Vector3 = an.call(1.0)
			var t := _ding(i, "HwTuer", o - seite * 0.02, vor, 0.05)
			var maus := _ding(i, "HwMaus", o - seite * 0.35, vor, 0.9)
			maus.visible = false
			var angel := Node3D.new()
			t.add_child(angel)
			angel.position = Vector3(-0.23, 0.0, -0.05)
			var b: MeshInstance3D = L._ding("HwTuerBlatt", Vector3.ZERO)
			b.reparent(angel, false)
			b.position = Vector3.ZERO
			main.play_sfx("klopf", o, 0.0, 1.4)
			var tw := t.create_tween()
			tw.tween_property(t, "scale", Vector3.ONE * 1.3, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(angel, "rotation:y", 1.9, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func():
				maus.visible = true
				main.play_sfx("creak", o, -2.0, 1.6)
				_sagen(maus, 0.95, MAUS[z % MAUS.size()], 2.6))
			tw.tween_property(maus, "global_position", o + seite * 0.12, 0.25)
			tw.tween_interval(2.6)
			tw.tween_property(maus, "global_position", o - seite * 0.35, 0.2)
			tw.tween_property(angel, "rotation:y", 0.0, 0.1)
			tw.tween_callback(func():
				maus.queue_free()
				main.play_sfx("klack", o, 3.0, 0.8))
			tw.tween_interval(0.4)
			tw.tween_property(t, "scale", Vector3.ONE * 0.03, 0.25)
			tw.tween_callback(t.queue_free)
		"niesen":
			var m := _ding(i, "HwMund", an.call(2.0), vor, 0.6)
			_sagen(m, 0.7, "Haaa ... haaa ...", 1.0)
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3.ONE * 1.6, 1.1)
			tw.tween_callback(func():
				_sagen(m, 0.7, "TSCHI!", 1.0)
				main.play_sfx("pusten", m.global_position, 4.0, 1.2)
				main.play_sfx("boing", m.global_position, -4.0, 0.7)
				main.hg.federn(i)
				for k in 3:
					main.hg.laub(tp + Vector3(0, h * 0.85, 0), main._tree_colors(i)[1], r * 2.5)
				var lp = main.local_player
				if lp.ride_t < 0.0 and main._flat(lp.global_position).distance_to(tp) < r + 4.0:
					lp.push = (main._flat(lp.global_position) - tp).normalized() * 4.5)
			tw.tween_property(m, "scale", Vector3.ONE * 0.8, 0.12)
			tw.tween_interval(0.8)
			tw.tween_property(m, "scale", Vector3.ONE * 0.03, 0.2)
			tw.tween_callback(m.queue_free)
		"kichern":
			var m := _ding(i, "HwSchlaf", an.call(2.0), vor, 1.6)
			main.play_sfx("kicher", rand, 1.0, 0.75)
			_sagen(m, 0.9, "Hihihi! Da bin ich kitzelig!", 2.4)
			for k in 4:
				L._in(0.35 * k, func():
					if main.t_state[i] == 0:
						main.hg.federn(i))
			var tw := m.create_tween()
			for k in 6:
				tw.tween_property(m, "rotation:z", 0.2 * (1 if k % 2 == 0 else -1), 0.2)
			tw.tween_interval(1.0)
			tw.tween_property(m, "scale", Vector3.ONE * 0.03, 0.2)
			tw.tween_callback(m.queue_free)
		"hose":  # aus der Krone segelt eine Unterhose
			var oben := tp + seite * (r + 1.0) + Vector3(0, minf(h, 8.0), 0)
			var m := _ding(i, "HwHose", oben, seite, 1.5)
			main.play_sfx("raschel", oben, 0.0, 1.2)
			var tw := m.create_tween()
			tw.tween_method(func(t: float):
				m.global_position = oben.lerp(tp + seite * (r + 1.6) + Vector3(0, 0.25, 0), t) + seite.cross(Vector3.UP) * sin(t * 9.0) * 0.9 * (1.0 - t)
				m.rotation.z = sin(t * 9.0) * 0.5 * (1.0 - t), 0.0, 1.0, 2.4)
			tw.tween_callback(func(): _sagen(m, 0.8, HOSE[z % HOSE.size()], 2.4))
			tw.tween_interval(2.4)
			tw.tween_property(m, "scale", Vector3.ONE * 0.03, 0.3)
			tw.tween_callback(m.queue_free)
		"frosch":
			var m: MeshInstance3D = L._frucht("Frosch", an.call(1.6), 2.0)
			laeuft[i] = laeuft.get(i, []) + [m]
			m.rotation.y = atan2(-seite.x, -seite.z)
			main.play_sfx("quak", rand, 2.0)
			var ziel := tp + seite * (r + 1.0)
			var tw := m.create_tween()
			tw.tween_method(func(t: float): m.global_position = (an.call(1.6)).lerp(ziel, t) + Vector3(0, sin(t * PI) * 1.2, 0), 0.0, 1.0, 0.6)
			tw.tween_callback(func(): _sagen(m, 0.9, FROSCH[z % FROSCH.size()], 2.2))
			tw.tween_interval(2.2)
			tw.tween_method(func(t: float): m.global_position = ziel + seite * 5.0 * t + Vector3(0, absf(sin(t * PI * 3.0)) * 0.9, 0), 0.0, 1.0, 1.4)
			tw.tween_property(m, "scale", Vector3.ONE * 0.03, 0.2)
			tw.tween_callback(m.queue_free)
		"specht":  # klopft den Takt zurück
			var o: Vector3 = an.call(2.2)
			var m := _ding(i, "HwSpecht", o + seite * 0.12, -seite, 1.4)
			var tw := m.create_tween()
			for k in 3:
				tw.tween_property(m, "rotation:x", -0.5, 0.07)
				tw.tween_callback(func(): main.play_sfx("klopf", o, 0.0, 1.2))
				tw.tween_property(m, "rotation:x", 0.0, 0.2)
			tw.tween_callback(func(): _sagen(m, 1.1, SPECHT[z % SPECHT.size()], 2.0))
			tw.tween_interval(1.0)
			for k in 12:
				tw.tween_property(m, "rotation:x", -0.4, 0.025)
				tw.tween_callback(func(): main.play_sfx("klopf", o, -3.0, 1.5))
				tw.tween_property(m, "rotation:x", 0.0, 0.03)
			tw.tween_property(m, "global_position", o + seite * 7.0 + Vector3(0, 8.0, 0), 1.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(m.queue_free)
		"nuesse":
			var teile := range(5 if main.mobile else 9).map(func(_k): return _ding(i, "HwNuss", tp, seite, 1.7))
			L._regen(teile, tp + aus * (r + 1.4), 1.4, 6.0, "holzblock", 0.05)
		"glocke":  # dieser Hieb klingt wie eine Glocke
			var o := tp + aus * (r + 0.1) + Vector3(0, 1.3, 0)
			main.play_sfx("glocke", o, 4.0, 0.5)
			L._in(0.5, func(): main.play_sfx("glocke", o, -4.0, 0.5))
			for k in 3:
				L._in(0.12 * k, func(): main.hg.ring(o, aus, Color(1.0, 0.85, 0.4), 1.6 + 1.2 * k))
			main.hg.federn(i)
			main.float_text(o + Vector3(0, 0.9, 0), "DONG!", Color(1.0, 0.85, 0.4), 72)
		"gaehnen":
			var m := _ding(i, "HwSchlaf", an.call(2.0), vor, 1.6)
			var mund := _ding(i, "HwMund", an.call(1.75), vor, 0.2)
			main.play_sfx("creak", rand, 0.0, 0.5)
			var tw := mund.create_tween()
			tw.tween_property(mund, "scale", Vector3.ONE * 1.5, 0.8)
			tw.tween_callback(func(): _sagen(m, 0.9, GAEHN[z % GAEHN.size()], 2.6))
			tw.tween_interval(0.5)
			tw.tween_property(mund, "scale", Vector3.ONE * 0.4, 0.4)
			tw.tween_interval(1.8)
			tw.tween_callback(func():
				mund.queue_free()
				m.queue_free())
		"brief":  # flattert einmal um den Spieler herum
			var m := _ding(i, "HwBrief", an.call(1.8), seite, 1.2)
			main.play_sfx("papier", rand, 0.0, 1.3)
			var p = main._player(peer)
			var von := m.global_position
			var tw := m.create_tween()
			tw.tween_method(func(t: float):
				var um: Vector3 = (p.global_position if is_instance_valid(p) else tp) + Vector3(cos(t * 7.0) * 1.3, 1.9 - 0.4 * t, sin(t * 7.0) * 1.3)
				m.global_position = von.lerp(um, minf(1.0, t * 3.0)) + Vector3(0, sin(t * 40.0) * 0.06, 0)
				m.rotation.y = -t * 7.0, 0.0, 1.0, 2.6)
			tw.tween_callback(func():
				if peer == main._my_id():
					main.notify_local(BRIEFE[z % BRIEFE.size()]))
			tw.tween_property(m, "scale", Vector3.ONE * 0.03, 0.2)
			tw.tween_callback(m.queue_free)
		"wolke":  # eine Regenwolke nur für einen
			var p = main._player(peer)
			if p == null:
				return
			var m := _ding(i, "FinWolke", p.global_position - aus * 1.6 + Vector3(0, 0.9, 0), aus * -1.0, 0.1)
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3.ONE * 1.5, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func(): _sagen(m, 0.9, "Nur für dich. Du siehst durstig aus.", 2.6))
			for k in 8:
				tw.tween_callback(func():
					if is_instance_valid(p):
						m.global_position = p.global_position - aus * 1.6 + Vector3(0, 0.9, 0)  # etwas vor ihm, sonst sieht er sie nicht
					main.chips(m.global_position - Vector3(0, 0.7, 0), Color(0.5, 0.78, 1.0), 5)
					if k % 3 == 0:
						main.play_sfx("blubber", m.global_position, -8.0, 1.6))
				tw.tween_interval(0.35)
			tw.tween_property(m, "scale", Vector3.ONE * 0.03, 0.4)
			tw.tween_callback(m.queue_free)
		"echo":  # die Nachbarn klopfen der Reihe nach zurück
			var n2 := 0
			for j in main._trees_near(tp, 14.0):
				if j == i or n2 >= 7:
					continue
				n2 += 1
				L._in(0.35 + 0.16 * n2, func():
					main.play_sfx("klopf", main.tree_pos(j) + Vector3(0, 1.4, 0), 2.0, 0.8 + 0.09 * n2)
					main.hg.federn(j))


func selbsttest() -> Array:
	var f := []
	zuletzt = {}
	var kam := []
	for k in 8:
		kam.append(naechste(1))
	if range(8).any(func(k): return kam.count(kam[k]) > 1):
		f.append("hackwunder wiederholt sich %s" % str(kam))
	var alt := [main.prog.get("tag_limit"), main.inv.duplicate(true)]
	main.prog.erase("tag_limit")
	var i := 0
	while main.t_zone[i] != 2 or main.t_state[i] != 0:
		i += 1
	for n in ARTEN.size():
		ansagen(1, i, n)
	if fk.heute_n(1, "hackwunder") != FUNDE:
		f.append("hackwunder: %d Funde" % fk.heute_n(1, "hackwunder"))
	naechst = {1: 0.1}
	letzt = {1: Time.get_ticks_msec() - 2000}
	schlag(1, i)
	if float(naechst[1]) < PAUSE[0]:
		f.append("hackwunder kommt nicht nach der Pause")
	naechst[1] = 40.0
	letzt[1] = Time.get_ticks_msec() - 600000   # zehn Minuten nicht gehackt zählen nicht
	schlag(1, i)
	if float(naechst[1]) < 30.0:
		f.append("hackwunder zählt Pausen mit")
	for x in ["HwEich", "HwTuer", "HwTuerBlatt", "HwMaus", "HwHose", "HwSpecht", "HwNuss", "HwBrief", "HwSchlaf", "HwMund"]:
		if main.glb_mesh(fk.letzter.GLB214, x) == null:
			f.append("hackwunder ohne %s" % x)
	var weit := rinde(i, Vector3(1, 0, 0), 1.4)  # Gesichter und Tür sitzen auf der Rinde, nicht im Stamm
	if weit < main.tree_r(i) * 0.4 or weit > main.tree_r(i) * 3.0 or is_equal_approx(weit, main.tree_r(i)):
		f.append("hackwunder findet die Rinde nicht: %.2f statt etwa %.2f" % [weit, main.tree_r(i)])
	naechst = {}
	letzt = {}
	zuletzt = {}
	main.prog.erase("tag_limit")
	if alt[0] != null:
		main.prog["tag_limit"] = alt[0]
	main.inv = alt[1]
	return f


## --spass=hackwunder
func posen() -> void:
	for n in ARTEN.size():
		main.shot_posen.append(["hack_%02d_%s" % [n, ARTEN[n]], func():
			main.unlocked_zone = maxi(main.unlocked_zone, 4)
			main.day_time = 0.45
			main.world_event = ""
			main.draussen.klima.force = "trocken"
			var o: Vector3 = main._at_q(main.trail_angle(1, 120.0), 120.0)
			main._pose(o, o + Vector3(0, 0, -5), 0.0)
			await get_tree().create_timer(1.0).timeout
			var best := -1
			for i in main._trees_near(o, 14.0):
				if best < 0 or main.t_size[i] > main.t_size[best]:
					best = i
			var tp: Vector3 = main.tree_pos(best)
			var aus: Vector3 = (o - tp).normalized()
			for i in main._trees_near(tp + aus * 3.0, 7.0):  # freie Sicht fürs Bild
				if i != best:
					main.fell_tree(i, -aus)
			await get_tree().create_timer(2.6 if n == 0 else 0.6).timeout
			main._pose(tp + aus * (main.tree_r(best) + 3.4), tp, 0.08)
			await get_tree().create_timer(0.8).timeout
			var soll: float = [1.6, 1.6, 0.9, 0.9, 2.2, 1.2, 1.6, 1.3, 0.3, 1.3, 1.0, 1.4, 0.8][n]  # nach der Pose wartet main noch 1,2 s bis zum Bild
			fk.letzter._in(maxf(0.01, 1.2 - soll), wunder_fx.bind(best, n, 1, aus, 0))
			await get_tree().create_timer(maxf(0.01, soll - 1.2)).timeout])
