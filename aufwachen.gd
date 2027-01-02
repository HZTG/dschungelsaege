extends "res://zielmodul.gd"
## Update 223: Jeden Morgen wacht man anders auf, ganz kurz (DAUER Sekunden). Wer losläuft, ist sofort wach.
## Jeder Spieler hat seine eigene Reihenfolge, und keine Art kommt wieder, bevor er alle gesehen hat. Kein Netz: Name und Tag genügen.
## Schlafbaum: schlafplatz._rauschen. Andere Betten rufen auf jedem Rechner los(Figur, art_von(Figur, Tag)).

const BK := preload("res://baukasten.gd")
const DAUER := 2.6
const ARTEN := ["strecken", "huhn", "plumps", "decke", "muetze", "eimer", "stehend", "holz", "turnen", "hahn", "wandeln", "putzen"]
const SAGT := ["Mein Rücken knackt wie ein alter Baum.", "Wer hat mir das Huhn auf den Kopf gesetzt?", "Der Boden ist auch bequem.", "Die Decke lässt mich nicht los!",
	"Hilfe, es ist immer noch Nacht!", "Ich bin wach! Ich bin ja schon wach!", "Ich hab gar nicht geschlafen.", "Guten Morgen, Schatz. Oh. Ein Stück Holz.",
	"Sport! So, das reicht bis nächstes Jahr.", "Kikeriki! Einer muss es ja machen.", "Wo war ich? Und warum?", "Saubere Zähne. Die Bäume merken so was."]

var wer := {}                  # Peer -> {art, dinge: [Node], ego}
var kam: Camera3D
var netz := {}


## Der wievielte Morgen das ist, zählt: nach Mitternacht steht der neue Tag schon im Kalender
func morgen_nr() -> int:
	return main.draussen.klima.tage() + (1 if main.day_time > 0.5 else 0)


static func reihe(name_: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name_) + 223
	var r := range(ARTEN.size())
	for i in range(r.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x: int = r[i]
		r[i] = r[j]
		r[j] = x
	return r


func art_von(p: Node3D, nr: int) -> int:
	return reihe(p.player_name)[posmod(nr, ARTEN.size())]


## Auf jedem Rechner für jeden, der aufwacht. Die Figur steht schon da, wo sie aufwacht, und schaut ins Freie
func los(p: Node3D, art: int) -> void:
	ende(p.peer_id)
	wer[p.peer_id] = {"art": art, "dinge": [], "t": 0.0, "schritt": 0}
	fk.team.quatsch.tun[p.peer_id] = {"art": "fn", "t": 0.0, "dauer": DAUER, "f": _pose, "wach": true}
	if headless:
		return
	if ohne_hut(p.peer_id):
		main.look._apply(p)
	_dinge(p, wer[p.peer_id])
	if p == main.local_player:
		wer[p.peer_id].ego = p.first_person
		if p.first_person:
			p.toggle_view()
		_kamera(p, ARTEN[art] in ["plumps", "eimer"])


## look.aussehen: Nachtmütze und Huhn sitzen statt des Huts auf dem Kopf, sonst stecken sie darin
func ohne_hut(peer: int) -> bool:
	return wer.has(peer) and ARTEN[wer[peer].art] in ["huhn", "muetze"]


func ende(peer: int) -> void:
	if not wer.has(peer):
		return
	var w: Dictionary = wer[peer]
	var nackt := ohne_hut(peer)
	wer.erase(peer)
	for d in w.dinge:
		if is_instance_valid(d):
			d.queue_free()
	if fk.team.quatsch.tun.get(peer, {}).has("wach"):
		fk.team.quatsch.tun.erase(peer)
	var p = main._player(peer)
	if p == null:
		return
	p.model.rotation = Vector3(0, p.yaw, 0)
	p.head.rotation = Vector3.ZERO
	p.leg_l.rotation = Vector3.ZERO
	p.leg_r.rotation = Vector3.ZERO
	p.weapon_pivot.visible = true
	if nackt and not headless:
		main.look._apply(p)
	if p == main.local_player and is_instance_valid(kam):
		kam.queue_free()
		p.cam.make_current()
		if w.get("ego", false) and not p.first_person:
			p.toggle_view()


func _process(delta: float) -> void:
	for peer in wer.keys():
		wer[peer].t += delta
		var p = main._player(peer)
		var t: float = wer[peer].t
		var will_weg: bool = p == main.local_player and p != null and t > 0.25 and p._playing() and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5
		if p == null or t > DAUER or will_weg:
			ende(peer)


## Von vorn, da wo Platz ist. Wer hinfällt, liegt zur Kamera hin: dann von der Seite, sonst sieht man nur die Mütze
func _kamera(p: Node3D, seite := false) -> void:
	var o: Vector3 = p.global_position + Vector3(0, 1.1, 0)
	var best := Vector3.ZERO
	for w in [1.25, -1.25, 0.9, -0.9, 1.7, -1.7, 0.25] if seite else [0.25, -0.35, 0.8, -0.9, 1.5, -1.6, 2.4]:
		var ziel: Vector3 = o + Vector3(-sin(p.yaw + w), 0.14, -cos(p.yaw + w)) * 3.4
		var q := PhysicsRayQueryParameters3D.create(o, ziel, 1, [p.get_rid()])
		var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			best = ziel
			break
		var davor: Vector3 = hit.position.lerp(o, 0.15)
		if best == Vector3.ZERO or davor.distance_to(o) > best.distance_to(o):
			best = davor
	kam = Camera3D.new()
	main.add_child(kam)
	kam.fov = 52.0
	kam.look_at_from_position(best, o - Vector3(0, 0.1, 0) + (_vorn(p) * 0.6 - Vector3(0, 0.35, 0) if seite else Vector3.ZERO))
	kam.make_current()


# ---------------------------------------------------------------- Sachen

func _netz(was: String) -> ArrayMesh:
	if netz.has(was):
		return netz[was]
	var b := BK.new(5)
	match was:
		"huhn":
			b.kugel(Vector3(0, 0.16, 0.02), 0.16, BK.f("f6efe0"), 8, 5, Vector3(0.9, 0.9, 1.15))
			b.kugel(Vector3(0, 0.34, -0.13), 0.085, BK.f("f6efe0"), 7, 4)
			b.kiste(Vector3(0, 0.33, -0.23), Vector3(0.04, 0.03, 0.07), BK.f("f2a02e"))
			b.kiste(Vector3(0, 0.44, -0.13), Vector3(0.025, 0.07, 0.1), BK.f("d8362e"))
			b.kiste(Vector3(0, 0.26, 0.2), Vector3(0.05, 0.16, 0.12), BK.f("e4d6bb"), Vector3(-0.5, 0, 0))
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.07 * s, 0.36, -0.17), 0.016, BK.f("1b1620"), 5, 3)
				b.kiste(Vector3(0.14 * s, 0.18, 0.03), Vector3(0.03, 0.14, 0.2), BK.f("e4d6bb"), Vector3(0.2, 0, 0.2 * s))
		"decke":  # einmal herumgewickelt, oben offen
			var ringe := []
			for r in [[0.12, 0.36], [0.4, 0.4], [0.75, 0.42], [1.05, 0.4], [1.28, 0.34]]:
				var q := []
				for i in 12:
					var w := TAU * i / 12.0
					var k: float = r[1] * (1.0 + 0.07 * sin(w * 4.0 + r[0] * 5.0))
					q.append(Vector3(cos(w) * k * 1.12, r[0], sin(w) * k))
				ringe.append(q)
			b.loft(ringe, [BK.f("3f6fb5"), BK.f("f6efe0"), BK.f("3f6fb5"), BK.f("f6efe0")], false, false)
		"haufen":
			b.kugel(Vector3(0, 0.1, 0), 0.5, [BK.f("3f6fb5"), BK.f("f6efe0"), BK.f("3f6fb5")], 11, 5, Vector3(1.1, 0.35, 0.9))
		"eimer":
			b.loft([BK.ring(Vector3(0, 0.0, 0), 0.25, 10), BK.ring(Vector3(0, 0.45, 0), 0.33, 10)], BK.f("9a6a3c"), false)
			b.loft([BK.ring(Vector3(0, 0.1, 0), 0.27, 10), BK.ring(Vector3(0, 0.16, 0), 0.285, 10)], BK.f("6f7780"), false, false)
			b.loft([BK.ring(Vector3(0, 0.34, 0), 0.318, 10), BK.ring(Vector3(0, 0.4, 0), 0.33, 10)], BK.f("6f7780"), false, false)
			b.loft([BK.ring(Vector3(0, 0.38, 0), 0.3, 10), BK.ring(Vector3(0, 0.39, 0), 0.3, 10)], BK.f("58b4e0"), true, false)
		"holz":
			b.rohr([Vector3(0, -0.5, 0), Vector3(0, 0.5, 0)], [0.17], 9, BK.f("7a5233"))
			b.kiste(Vector3(0, 0.505, 0), Vector3(0.2, 0.012, 0.2), BK.f("e3bd80"))
			for s in [-1.0, 1.0]:  # jemand hat ihm ein Gesicht gemalt
				b.kugel(Vector3(0.07 * s, 0.26, 0.15), 0.05, BK.f("f6efe0"), 8, 5)
				b.kugel(Vector3(0.065 * s, 0.25, 0.19), 0.026, BK.f("1b1620"), 6, 4)
			b.kiste(Vector3(0, 0.12, 0.168), Vector3(0.16, 0.045, 0.03), BK.f("e0463c"))
		"zweig":
			b.rohr([Vector3(0, -0.14, 0), Vector3(0, 0.16, 0)], [0.016], 5, BK.f("6b4a2c"))
			b.kiste(Vector3(0, 0.17, 0), Vector3(0.05, 0.06, 0.03), BK.f("f6efe0"))
	netz[was] = b.mesh(was, main.zonen.blick_stoff)
	return netz[was]


func _ding(was: String, eltern: Node3D, pos: Vector3, w: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _netz(was)
	mi.position = pos
	eltern.add_child(mi)
	w.dinge.append(mi)
	return mi


func _dinge(p: Node3D, w: Dictionary) -> void:
	match ARTEN[w.art]:
		"huhn":
			_ding("huhn", p.head, Vector3(0, 0.33, 0.02), w).scale = Vector3.ONE * 1.25
		"decke":
			_ding("decke", p.model, Vector3.ZERO, w)
		"muetze":
			w.dinge.append(fk.teil(p.head, "freunde217", "Nachtmuetze", Vector3(0, 0.12, -0.06), 0.0, 1.45))
		"eimer":
			_ding("eimer", p.model, Vector3(0, 0, -0.72), w)
		"holz":
			_ding("holz", p.model, Vector3(0, 1.0, -0.42), w).rotation = Vector3(0, PI + 0.1, 0.25)  # das gemalte Gesicht schaut in die Kamera
		"putzen":
			var bu := _ding("zweig", p.arm_r, p.tool_pivot.position, w)
			bu.rotation = Vector3(-PI / 2, 0, 0.9)
			bu.scale = Vector3.ONE * 2.0


# ---------------------------------------------------------------- Bewegung

## Ein Mal ab Sekunde s
func _mal(w: Dictionary, nr: int, t: float, s: float) -> bool:
	if w.schritt != nr or t < s:
		return false
	w.schritt += 1
	return true


func _pose(p: Node3D, t: float) -> void:
	var w: Dictionary = wer.get(p.peer_id, {})
	if w.is_empty():
		return
	p.weapon_pivot.visible = false  # Axt (hotbar.gd), Waffe und Rucksack liegen noch neben dem Bett
	for l in p.back_logs:
		l.visible = false
	var gepaeck: Dictionary = fk.stimmung.sack.wer.get(p.peer_id, {})
	if not gepaeck.is_empty() and is_instance_valid(gepaeck.sack):
		gepaeck.sack.visible = false
	var aus := 1.0 - smoothstep(DAUER - 0.3, DAUER, t)   # am Ende weich in die normale Haltung
	var o: Vector3 = p.global_position
	var y := 0.0
	var m := Vector3.ZERO        # Körper: nicken, drehen, kippen
	var h := Vector3.ZERO        # Kopf
	var al := Vector3(0, 0, -0.15)
	var ar := Vector3(0, 0, 0.15)
	var b := Vector2.ZERO        # Beine
	var d: Node3D = w.dinge[0] if not w.dinge.is_empty() and is_instance_valid(w.dinge[0]) else null
	match ARTEN[w.art]:
		"strecken":
			var k := smoothstep(0.1, 0.9, t) * (1.0 - smoothstep(1.7, 2.1, t))
			al = Vector3(2.9 * k, 0, -0.35 * k - 0.15)
			ar = Vector3(2.9 * k, 0, 0.35 * k + 0.15)
			h = Vector3(0.45 * k, 0, 0)
			m = Vector3(0.12 * k, 0, 0.14 * k * sin(t * 4.0))
			y = 0.05 * k
			p.bew.mund = 0.9 * k
			p.bew.augen_zu = k > 0.3
			if _mal(w, 0, t, 1.25):
				_ton("knack", o, -6.0, 1.3)
		"huhn":
			h = Vector3(0.35 * smoothstep(0.7, 1.0, t) * (1.0 - smoothstep(1.5, 1.8, t)), 0, 0.12 * sin(t * 9.0))
			p.bew.augen_zu = t < 0.6
			if _mal(w, 0, t, 0.5):
				_ton("huhn", o, -3.0, 1.1)
			if t > 1.0:
				al = Vector3(2.3, 0, 0.3)
				ar = Vector3(2.3, 0, -0.3)
			if d and t < 1.3:
				d.position.y = 0.33 + absf(sin(t * 7.0)) * 0.03
				d.rotation.y = sin(t * 3.0) * 0.6
			elif d and _mal(w, 1, t, 1.3):
				d.reparent(main)
				_ton("huhn", o, -2.0, 1.35)
				w.von = d.global_position
				w.nach = main._flat(o) + Vector3(0, o.y, 0) + p.model.global_basis.x.normalized() * 1.7
				d.rotation = Vector3(0, atan2(-p.model.global_basis.x.x, -p.model.global_basis.x.z), 0)
			elif d and w.has("von"):
				var u := minf(1.0, (t - 1.3) / 0.55)
				var lauf: float = maxf(0.0, t - 1.85) * 2.2
				d.global_position = (w.von as Vector3).lerp(w.nach, u) + Vector3(0, sin(u * PI) * 0.35 + (absf(sin(t * 22.0)) * 0.06 if lauf > 0.0 else 0.0), 0) + p.model.global_basis.x.normalized() * lauf
		"plumps":
			var fall := 1.0 - smoothstep(1.3, 2.0, t)
			var k := smoothstep(0.0, 0.22, t)
			m = Vector3(-PI / 2.0 * fall * k, 0, 0)
			y = 0.24 * fall
			al = Vector3(2.6 * fall, 0, -0.5)
			ar = Vector3(2.6 * fall, 0, 0.5)
			b = Vector2(0.15, 0.15) * sin(t * 12.0) * (1.0 if t > 0.9 and t < 1.3 else 0.0)
			p.bew.augen_zu = t < 1.1
			if _mal(w, 0, t, 0.2):
				_ton("plumps", o, -2.0, 0.9)
				main.chips(o + _vorn(p) * 0.8 + Vector3(0, 0.1, 0), Color(0.45, 0.34, 0.2), 8)
		"decke":
			var hopst := t < 1.5
			y = absf(sin(t * 6.3)) * 0.22 if hopst else 0.0
			m = Vector3(0, sin(t * 6.3) * 0.25 if hopst else 0.0, sin(t * 6.3 + 0.8) * 0.13 if hopst else 0.0)
			if t > 1.5:
				al.z = -1.3 * (1.0 - smoothstep(1.9, 2.2, t))
				ar.z = -al.z
			if _mal(w, 0, t, 0.3) or _mal(w, 1, t, 0.8):
				_ton("stoff", o, -6.0)
			if d and _mal(w, 2, t, 1.5):
				_ton("wusch", o, -8.0)
				d.mesh = _netz("haufen")
			if d and t > 1.5:
				d.scale = Vector3.ONE * lerpf(0.9, 1.1, smoothstep(1.5, 1.8, t))
		"muetze":
			var k := 1.0 - smoothstep(1.6, 1.85, t)
			al = Vector3(1.45 + 0.3 * sin(t * 7.0), 0.5 * sin(t * 5.0), 0.1) if k > 0.5 else Vector3(2.5 * aus, 0, 0.3)
			ar = Vector3(1.45 - 0.3 * sin(t * 7.0), 0.5 * sin(t * 5.0), -0.1) if k > 0.5 else Vector3(2.5 * aus, 0, -0.3)
			h = Vector3(0, 0.8 * sin(t * 4.0) * k, 0)
			m.y = 0.5 * sin(t * 3.0) * k
			if d:
				d.position.y = lerpf(0.34, 0.12, k)
				d.position.z = lerpf(0.02, -0.06, k)
			if _mal(w, 0, t, 1.65):
				_ton("pop", o, -6.0, 1.3)
		"eimer":
			var k := smoothstep(0.15, 0.5, t) * (1.0 - smoothstep(1.15, 1.4, t))
			m = Vector3(-1.15 * k, 0, 0)
			h = Vector3(-0.7 * k, sin(t * 36.0) * 0.6 if t > 1.4 and t < 2.2 else 0.0, 0)
			b = Vector2(-1.0, -1.0) * 1.15 * k
			al = Vector3(0.9 * k, 0, -0.3)
			ar = Vector3(0.9 * k, 0, 0.3)
			p.bew.augen_zu = t < 1.4
			if _mal(w, 0, t, 0.5):
				_ton("platsch", o, -3.0, 1.1)
				_spritzt(o + _vorn(p) * 0.7 + Vector3(0, 0.5, 0), 10)
			if _mal(w, 1, t, 0.85):
				_ton("blubber", o, -4.0)
			if _mal(w, 2, t, 1.5) or _mal(w, 3, t, 1.8):
				_ton("spritz", o, -5.0, 1.2)
				_spritzt(p.head.global_position, 8)
		"stehend":
			var k := smoothstep(0.0, 1.3, t)
			p.bew.augen_zu = t < 1.35
			h = Vector3(-0.45, 0, 0.15 * sin(t * 2.0)) if t < 1.35 else Vector3(0, 0.9 * sin((t - 1.35) * 9.0) * aus, 0)
			m = Vector3(0, 0, (0.06 * sin(t * 3.0) + 0.75 * k * k * k) * (1.0 - smoothstep(1.35, 1.5, t)))
			if t > 1.35:
				y = maxf(0.0, sin((t - 1.35) * 9.0)) * 0.25 if t < 1.7 else 0.0
				al = Vector3(0.2, 0, -1.2 * aus)
				ar = Vector3(0.2, 0, 1.2 * aus)
			if _mal(w, 0, t, 0.15):
				_ton("sz_schnarch", o, -6.0, 1.4)
			if _mal(w, 1, t, 1.38):
				_ton("boing", o, -7.0, 1.2)
		"holz":
			var k := 1.0 - smoothstep(1.35, 1.5, t)
			al = Vector3(1.35, 0, 0.75) if k > 0.0 else Vector3(0.5, 0, -1.0 * aus)
			ar = Vector3(1.35, 0, -0.75) if k > 0.0 else Vector3(0.5, 0, 1.0 * aus)
			h = Vector3(-0.1, 0.25, 0.3) * k
			m.z = 0.07 * sin(t * 3.0) * k
			p.bew.augen_zu = t < 1.1
			if _mal(w, 0, t, 0.5):
				_ton("herz", o, -6.0)
			if d and _mal(w, 1, t, 1.45):
				d.reparent(main)
				_ton("wusch", o, -6.0)
				w.von = d.global_position
				w.nach = o + _vorn(p) * 1.5 + p.model.global_basis.x.normalized() * 1.2 + Vector3(0, 0.17, 0)
			elif d and w.has("von"):
				var u := minf(1.0, (t - 1.45) / 0.5)
				d.global_position = (w.von as Vector3).lerp(w.nach, u) + Vector3(0, sin(u * PI) * 0.5, 0)
				d.rotation = Vector3(0, 0.6, PI / 2.0 * u + u * TAU)
				if _mal(w, 2, t, 1.95):
					_ton("klopf", w.nach, -3.0, 0.8)
		"turnen":
			if t < 1.6:
				var s := absf(sin(t * 7.8))
				y = s * 0.2
				al = Vector3(0, 0, -0.15 - 2.5 * s)
				ar = Vector3(0, 0, 0.15 + 2.5 * s)
				p.leg_l.rotation.z = -0.35 * s
				p.leg_r.rotation.z = 0.35 * s
				if fmod(t * 7.8, PI) < 0.35 and w.schritt < 5 and _mal(w, w.schritt, t, w.schritt * 0.4):
					_ton("step_erde", o, -4.0)
			else:
				var k := smoothstep(1.6, 1.8, t) * aus
				m.x = -0.75 * k
				b = Vector2(-0.6, -0.6) * k
				al = Vector3(0.5, 0, 0.1) * k
				ar = Vector3(0.5, 0, -0.1) * k
				h.x = (0.3 + 0.12 * sin(t * 14.0)) * k
				p.bew.mund = 0.8 * k
				p.leg_l.rotation.z = 0.0
				p.leg_r.rotation.z = 0.0
		"hahn":
			var k := smoothstep(0.55, 0.8, t) * (1.0 - smoothstep(1.7, 1.9, t))
			m = Vector3(0.2 * k, 0, 0)
			h = Vector3(0.7 * k, 0, 0)
			y = 0.07 * k
			var f := 0.5 * absf(sin(t * 15.0))
			al = Vector3(-0.5, 0, -0.5 - f * 1.3) * aus
			ar = Vector3(-0.5, 0, 0.5 + f * 1.3) * aus
			p.bew.mund = k
			if _mal(w, 0, t, 0.7):
				_ton("huhn", o, 2.0, 0.62)
		"wandeln":
			var k := 1.0 - smoothstep(1.7, 1.85, t)
			p.bew.augen_zu = k > 0.5
			al = Vector3(1.5, 0, 0.05) * k
			ar = Vector3(1.5, 0, -0.05) * k
			b = Vector2(0.5, -0.5) * sin(t * 7.0) * k
			m.y = TAU * smoothstep(0.1, 1.7, t)
			h = Vector3(0, sin(t * 11.0) * 0.8 * (1.0 - k) * aus, 0)
			if _mal(w, 0, t, 0.2):
				_ton("sz_schnarch", o, -6.0, 1.5)
		"putzen":
			var k := 1.0 - smoothstep(1.75, 1.95, t)
			ar = Vector3(2.15 + 0.1 * sin(t * 32.0), 0.0, -0.75 + 0.16 * sin(t * 32.0)) * k
			h = Vector3(0.1 * k, 0.05 * sin(t * 32.0), 0.05 * sin(t * 16.0))
			p.bew.mund = 0.5 * k
			if t > 1.95:
				h.x = -0.5 * aus
				m.x = -0.25 * aus
			if t < 1.75 and w.schritt < 5 and _mal(w, w.schritt, t, w.schritt * 0.35):
				_ton("ritsch", o, -16.0, 1.6)
			elif t > 1.95 and w.schritt < 6:
				w.schritt = 6
				_ton("spritz", o, -8.0, 1.5)
				_spritzt(p.head.global_position + _vorn(p) * 0.4, 5)
	p.model.rotation = Vector3(m.x, p.yaw + m.y, m.z)
	p.model.position.y += y
	p.head.rotation = h
	p.arm_l.rotation = al
	p.arm_r.rotation = ar
	p.leg_l.rotation.x = b.x
	p.leg_r.rotation.x = b.y


func _vorn(p: Node3D) -> Vector3:
	return Vector3(-sin(p.yaw), 0, -cos(p.yaw))


func _ton(was: String, o: Vector3, laut := 0.0, hoch := 1.0) -> void:
	main.play_sfx(was, o + Vector3(0, 1, 0), laut, hoch)


func _spritzt(o: Vector3, n: int) -> void:
	main.chips(o, Color(0.45, 0.72, 0.9), n)


func selbsttest() -> Array:
	var f := []
	if SAGT.size() != ARTEN.size():
		f.append("aufwachen: %d Sätze für %d Arten" % [SAGT.size(), ARTEN.size()])
	for n in ["Ada", "Ben"]:
		var r := reihe(n)
		r.sort()
		if r != range(ARTEN.size()):
			f.append("aufwachen: Reihenfolge von %s ist nicht vollständig" % n)
	var p: Node3D = main.local_player
	for i in ARTEN.size():  # jede Art einmal ganz durchspielen
		los(p, i)
		for k in 14:
			_pose(p, k * 0.2)
		ende(p.peer_id)
	if not wer.is_empty() or fk.team.quatsch.tun.has(p.peer_id):
		f.append("aufwachen: wird nicht fertig")
	return f


func posen() -> void:
	var zeit := [0.9, 0.7, 0.7, 0.7, 0.8, 0.6, 1.1, 0.7, 0.55, 1.0, 0.8, 0.8]
	for i in ARTEN.size():
		main.shot_posen.append(["wach_%02d_%s" % [i, ARTEN[i]], func():
			main.day_time = 0.45
			var o: Vector3 = main._at_q(main.trail_angle(1, 75.0), lerpf(main.ZR[0], main.ZR[1], 0.5))
			main._pose(o, o + Vector3(0, 0, -5), 0.0)
			await get_tree().create_timer(0.3).timeout
			los(main.local_player, i)
			wer[main.local_player.peer_id].t = -99.0      # für das Bild bleibt er mitten drin stehen
			fk.team.quatsch.tun[main.local_player.peer_id].dauer = 99.0
			await get_tree().create_timer(zeit[i]).timeout
			fk.team.quatsch.tun[main.local_player.peer_id].f = func(p, _t): _pose(p, zeit[i])])
	main.shot_posen.append(["wach_ende", func(): ende(main.local_player.peer_id)])
	main.shot_posen.append(["wach_echt", func():  # der ganze Weg: hinlegen, die Nacht rauscht vorbei, aufstehen
		var b: Node = fk.schlafplatz
		b.node.visible = true
		main.day_time = 0.9
		main._pose(b.wo(Vector3(0, 0.1, -3.0)), b.node.global_position, 0.0)
		await get_tree().create_timer(0.5).timeout
		b.req_liegen(true)
		for i in 400:
			await get_tree().process_frame
			if not wer.is_empty() and wer.values()[0].t > 0.05:
				break
		print("WACH ", wer, " liege ", b.liege, " Uhr ", main.day_time)
		for peer in wer:
			wer[peer].t = -99.0
			fk.team.quatsch.tun[peer].dauer = 99.0])
