extends Node
## Update 113 Handwerk:
## - Axt zurückrufen (wie Thor / God of War): [X] wirft die Axt, sie bleibt im Stamm stecken. Nochmal [X]: sie fliegt
##   mit leuchtenden Runen-Juwelen zurück, reißt sich raus (Treffer), trifft Bäume auf dem Rückweg, und du fängst sie
##   (Fang-Ruck in Ich-Sicht). Solange sie weg ist, hackst du nicht.
## - Riesenbäume (Boss, Mega-Baum, Ent, Wächter): allein sehr langsam, zu zweit etwa dreimal so schnell.
## - Kettensägen-Pflege: Kette wird stumpf, Öl und Sprit gehen aus, dann sägt sie langsamer. [E] (wenn nötig):
##   kurze Handgriffe in Ich-Sicht: Kette schärfen (Feile), Öl nachfüllen, Sprit tanken (1 Harz oder 1 Holzkohle).
## - Kurze Handgriffe (griff): Ich-Sicht-Hand + Arm der Figur, auch für Köhlerei.
## Daten: main.prog.ks {Name: [kette, oel, sprit]} (0..1). Modelle: art/handwerk.py (Feile, Oelkanne, Kanister).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/handwerk.glb"
# Riesenbäume
const RIESEN_TYPEN := ["boss", "mega", "ent", "waechter"]
const RIESE_MULT := [1.0, 0.45, 1.35, 1.6, 1.8]  # nach Anzahl Hacker in den letzten 4 s: zu zweit 3x so schnell wie allein
const RIESE_FENSTER := 4000
# Axt zurückrufen
const AXT_FLUG := 0.35
const AXT_RUECK := 0.5
const AXT_CD := 1.5
const AXT_AUTO := 45.0
const AXT_RAUS := 0.6        # Rausreißen = 60 % eines Wurfs
const AXT_WEG_MAX := 3       # so viele Bäume trifft sie auf dem Rückweg
# Kettensäge
const KS_KETTE := 1.0 / 2400.0
const KS_OEL := 1.0 / 1800.0
const KS_SPRIT := 1.0 / 2000.0
const KS_PFLEGE_AB := 0.7

var riesen_hits := {}         # Host: special-id -> {peer: ms}
var riesen_n := {}            # Host: special-id -> letzte Anzahl (für die Meldung)
var riese_tipp := {}          # Host: peer -> ms
var srv_axt := {}             # Host: peer -> {idx, hit, ms}
var srv_axt_cd := {}          # Host: peer -> ms
var axt := {}                 # alle: peer -> {node, wm, stuck, idx}
var axt_cd_ms := 0
var ks_dirty := false
var ks_t := 0.0
var ks_hinweis := 0
var stotter_t := 0.0
var srv_t := 0.0
# Handgriffe
var griffe := {}              # peer -> [art, t, dauer]
var vm_teile := {}            # art -> MeshInstance3D an der Kamera
var pflege_folge: Array = []


func _ready() -> void:
	process_priority = 60  # nach den Spieler-Animationen (die laufen im Physik-Takt)


# ================================================================ Riesenbäume

## Host, aus main.req_chop_special: Schaden-Faktor je nachdem, wie viele gerade am Riesen hacken
func riese_mult(id: int, typ: String, sender: int, now: int) -> float:
	if not typ in RIESEN_TYPEN:
		return 1.0
	var h: Dictionary = riesen_hits.get(id, {})
	h[sender] = now
	for p in h.keys():
		if now - int(h[p]) > RIESE_FENSTER:
			h.erase(p)
	riesen_hits[id] = h
	var n := clampi(h.size(), 1, RIESE_MULT.size() - 1)
	if n != int(riesen_n.get(id, 0)) and multiplayer.is_server() and main.specials.has(id):
		riesen_n[id] = n
		if n >= 2:
			riese_fx.rpc(main.specials[id].pos + Vector3(0, 4.0, 0), n)
	if n == 1 and now - int(riese_tipp.get(sender, -60000)) > 45000:
		riese_tipp[sender] = now
		main._tell(sender, "Ein Riesenbaum! Allein geht es sehr langsam. Holt jemanden dazu: zu zweit seid ihr dreimal so schnell!")
	return RIESE_MULT[n]


@rpc("authority", "call_local", "reliable")
func riese_fx(pos: Vector3, n: int) -> void:
	if headless:
		return
	main.float_text(pos, "ZU %s! x%d" % ["ZWEIT" if n == 2 else ("DRITT" if n == 3 else "VIERT"), int(round(RIESE_MULT[n] / RIESE_MULT[1]))], Color(1, 0.85, 0.3), 90)
	main.play_sfx("perfekt", pos, -4.0, 0.9)


# ================================================================ Axt zurückrufen

func axt_weg(peer: int) -> bool:
	return axt.has(peer)


## Taste [X] (aus main._throw_input): werfen oder zurückrufen
func wurf_taste() -> void:
	var lp = main.local_player
	if lp == null:
		return
	if main.unlocked_zone < main.THROW_ZONE:
		main.notify_local("Axt werfen geht ab Zone %d." % main.THROW_ZONE)
		return
	var me: int = main._my_id()
	if axt.has(me):
		if bool(axt[me].stuck):
			req_rueck.rpc_id(1)
		return
	if Time.get_ticks_msec() < axt_cd_ms:
		return
	var hit: Dictionary = lp._aim(main.THROW_RANGE)
	if hit.is_empty() or not is_instance_valid(hit.collider) or not hit.collider.has_meta("tree_index"):
		main.notify_local("Zielen auf einen Baum, dann [X] zum Werfen! Nochmal [X] ruft die Axt zurück.")
		return
	axt_cd_ms = Time.get_ticks_msec() + 600
	req_wurf.rpc_id(1, int(hit.collider.get_meta("tree_index")))


func _wurf_dmg(s: int, idx: int) -> float:
	return main.tool_dmg_fuer(s) * main.THROW_MULT * main.hard_mult(main.tree_zone(idx)) * (1.0 + 0.05 * main.ps(s, "kraft") + 0.01 * main.role_lvl(s, "faeller")) * (2.0 if main._srv_buff(s, "power") else 1.0)


@rpc("any_peer", "call_local", "reliable")
func req_wurf(idx: int) -> void:
	if not multiplayer.is_server() or idx < 0 or idx >= main.t_pos.size() or main.unlocked_zone < main.THROW_ZONE:
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or srv_axt.has(s) or main.t_state[idx] != 0 or main._tz_locked(idx):
		return
	if main._flat(p.global_position).distance_to(main.tree_pos(idx)) > main.THROW_RANGE + main.tree_r(idx) + 4.0:
		return
	var now := Time.get_ticks_msec()
	if now < int(srv_axt_cd.get(s, 0)) - 300:
		return
	var out: Vector3 = (main._flat(p.global_position) - main.tree_pos(idx)).normalized()
	var hit: Vector3 = main.tree_pos(idx) + out * main.tree_r(idx) + Vector3(0, 1.4, 0)
	srv_axt[s] = {"idx": idx, "hit": hit, "ms": now}
	wurf_fx.rpc(s, hit, out)
	await get_tree().create_timer(AXT_FLUG).timeout
	if main.in_game and main.t_state[idx] == 0:
		var dmg := _wurf_dmg(s, idx)
		main._damage_tree(s, idx, dmg, p.global_position if is_instance_valid(p) else hit)
		main._rune_blitz(s, idx, dmg)


@rpc("any_peer", "call_local", "reliable")
func req_rueck() -> void:
	if not multiplayer.is_server():
		return
	_rueck(main._sender(), true)


## Host: Axt fliegt zurück. Mit Schaden: rausreißen + Bäume auf dem Rückweg.
func _rueck(s: int, schaden: bool) -> void:
	if not srv_axt.has(s):
		return
	var a: Dictionary = srv_axt[s]
	srv_axt.erase(s)
	srv_axt_cd[s] = Time.get_ticks_msec() + int(AXT_CD * 1000.0)
	var p = main._player(s)
	rueck_fx.rpc(s)
	if not schaden or p == null:
		return
	var idx := int(a.idx)
	var von: Vector3 = a.hit
	var bis: Vector3 = p.global_position + Vector3(0, 1.3, 0)
	var ziele := []
	if main.t_state[idx] == 0:
		ziele.append([idx, AXT_RAUS])
	var weg := von.distance_to(bis)
	var mitte: Vector3 = (von + bis) * 0.5
	for j in main._trees_near(mitte, weg * 0.5 + 1.0):
		if ziele.size() > AXT_WEG_MAX or j == idx:
			continue
		var tp: Vector3 = main.tree_pos(j)
		var f := Geometry3D.get_closest_point_to_segment(Vector3(tp.x, von.y, tp.z), Vector3(von.x, von.y, von.z), Vector3(bis.x, von.y, bis.z))
		if main._flat(f).distance_to(tp) < main.tree_r(j) + 0.8 and main._flat(tp).distance_to(main._flat(bis)) > 1.5:
			ziele.append([j, 1.0])
	await get_tree().create_timer(AXT_RUECK * 0.5).timeout
	for z in ziele:
		var j := int(z[0])
		if main.in_game and main.t_state[j] == 0 and is_instance_valid(p):
			var dmg: float = _wurf_dmg(s, j) * float(z[1])
			main._damage_tree(s, j, dmg, p.global_position)
			main._rune_blitz(s, j, dmg)
			ruck_fx.rpc(main.tree_pos(j) + Vector3(0, 1.4, 0), dmg)


@rpc("authority", "call_local", "unreliable")
func ruck_fx(pos: Vector3, dmg: float) -> void:
	if headless:
		return
	main.hit_fx(pos, true, dmg, Color(0.6, 0.42, 0.25))
	main.float_text(pos + Vector3(0, 0.6, 0), "RATSCH!", Color(0.6, 0.9, 1.0), 64)


@rpc("authority", "call_local", "reliable")
func wurf_fx(peer: int, hit: Vector3, out: Vector3) -> void:
	_axt_weg(peer)
	var p = main._player(peer)
	if p == null:
		return
	axt[peer] = {"node": null, "wm": {}, "stuck": false}
	if headless:
		axt[peer].stuck = true
		return
	var n := MeshInstance3D.new()
	n.mesh = main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % main.tool_m(main.tool_tier()))
	var wm := {}
	main.rune_sockel(n, main.rune_glow(), wm)
	n.scale = Vector3.ONE * 1.6
	main.add_child(n)
	axt[peer].node = n
	axt[peer].wm = wm
	var start: Vector3 = p.global_position + Vector3(0, 1.5, 0)
	n.global_position = start
	main.play_sfx("pop", start, -4.0, 0.7)
	var yaw := atan2(-(hit - start).x, -(hit - start).z)
	var tw: Tween = n.create_tween()
	tw.tween_method(func(v: float):
		n.global_position = start.lerp(hit, v) + Vector3(0, sin(v * PI) * 1.2, 0)
		n.rotation = Vector3(-v * TAU * 3.0, yaw, 0), 0.0, 1.0, AXT_FLUG)
	tw.tween_callback(func():
		# steckt: Klinge (-Z) im Stamm, leicht schräg
		n.global_position = hit + out * 0.25
		n.rotation = Vector3(-0.35, atan2(out.x, out.z), 0.2)
		main.chips(hit, Color(0.6, 0.42, 0.25), 16)
		main.play_sfx("chop", hit, 2.0, 0.8)
		main.float_text(hit + Vector3(0, 0.6, 0), "WUSCH!", Color(1, 0.9, 0.5), 60)
		if axt.has(peer):
			axt[peer].stuck = true
		if peer == main._my_id():
			main.notify_local("Die Axt steckt! [X] ruft sie zurück."))


@rpc("authority", "call_local", "reliable")
func rueck_fx(peer: int) -> void:
	if not axt.has(peer):
		return
	var a: Dictionary = axt[peer]
	a.stuck = false
	a["zurueck"] = true
	var n = a.node
	if headless or n == null or not is_instance_valid(n):
		_fang(peer)
		return
	var wm: Dictionary = a.wm
	var licht := OmniLight3D.new()  # Runen strahlen beim Rückflug
	var rk: String = main.rune_glow()
	licht.light_color = (main.RUNES[rk.split(",")[0]].color as Color) if rk != "" else Color(1.0, 0.85, 0.5)
	licht.light_energy = 2.5
	licht.omni_range = 4.0
	n.add_child(licht)
	var start: Vector3 = n.global_position
	main.play_sfx("pop", start, -2.0, 1.4)
	var tw: Tween = n.create_tween()
	tw.tween_method(func(v: float):
		var pl = main._player(peer)
		var ziel: Vector3 = (pl.global_position + Vector3(0, 1.3, 0)) if pl else start
		n.global_position = start.lerp(ziel, v * v * (3.0 - 2.0 * v)) + Vector3(0, sin(v * PI) * 0.8, 0)
		n.rotation.x = v * TAU * 4.0
		if not wm.is_empty():
			main.rune_leuchten(wm, 1.0)
		if randf() < 0.3:
			main.chips(n.global_position, licht.light_color, 2), 0.0, 1.0, AXT_RUECK)
	tw.tween_callback(func(): _fang(peer))


func _fang(peer: int) -> void:
	_axt_weg(peer)
	var p = main._player(peer)
	if p == null:
		return
	p.shown_tier = -1  # Werkzeug wieder in die Hand
	if headless:
		return
	main.play_sfx("slap", p.global_position + Vector3(0, 1.3, 0), 0.0, 0.7)
	_griff_start(peer, "fangen")
	if peer == main._my_id():
		p.shake(0.25)
		axt_cd_ms = Time.get_ticks_msec() + int(AXT_CD * 1000.0)


func _axt_weg(peer: int) -> void:
	var a: Dictionary = axt.get(peer, {})
	if not a.is_empty() and a.node != null and is_instance_valid(a.node):
		a.node.queue_free()
	axt.erase(peer)


## Hand leer, solange die Axt weg ist; steckende Axt glimmt ruhig
func _axt_tick() -> void:
	for peer in axt.keys():
		var p = main._player(peer)
		if p == null:
			_axt_weg(peer)
			continue
		for t in p.tools + p.view_tools:
			(t as Node3D).visible = false
		var a: Dictionary = axt[peer]
		if bool(a.stuck) and not (a.wm as Dictionary).is_empty():
			main.rune_leuchten(a.wm, 0.2)


## Host: Axt kommt von allein zurück, wenn der Baum fällt, man weit weg ist oder lange nichts passiert
func _srv_axt_tick() -> void:
	var now := Time.get_ticks_msec()
	for s in srv_axt.keys():
		var a: Dictionary = srv_axt[s]
		var p = main._player(s)
		if p == null:
			srv_axt.erase(s)
			continue
		if now - int(a.ms) < int(AXT_FLUG * 1000.0) + 200:
			continue
		if main.t_state[int(a.idx)] != 0 or now - int(a.ms) > int(AXT_AUTO * 1000.0) or main._flat(p.global_position).distance_to(main._flat(a.hit)) > 80.0:
			_rueck(s, false)


# ================================================================ Kettensäge pflegen

func saege() -> bool:
	return bool(main.TOOL_TIERS[main.tool_tier()].get("saw", false))


func ks(name: String) -> Array:
	return (main.prog.get("ks", {}) as Dictionary).get(name, [1.0, 1.0, 1.0])


## Wie schnell die Säge noch sägt (1 = frisch). Unter der Hälfte wird es langsamer, ohne Sprit stottert sie.
func ks_mult(w: Array) -> float:
	var f := func(x: float) -> float: return 1.0 if x >= 0.5 else lerpf(0.6, 1.0, x / 0.5)
	return float(f.call(float(w[0]))) * float(f.call(float(w[1]))) * (1.0 if float(w[2]) > 0.0 else 0.5)


## Host, aus main.req_chop: Säge nutzt sich ab, gibt den Faktor zurück
func saege_mult(sender: int) -> float:
	if not saege() or not multiplayer.is_server():
		return 1.0
	var nm: String = main._pname(sender)
	var all: Dictionary = main.prog.get("ks", {})
	var w: Array = all.get(nm, [1.0, 1.0, 1.0]).duplicate()
	var m := ks_mult(w)
	w[0] = maxf(0.0, float(w[0]) - KS_KETTE)
	w[1] = maxf(0.0, float(w[1]) - KS_OEL)
	w[2] = maxf(0.0, float(w[2]) - KS_SPRIT)
	all[nm] = w
	main.prog["ks"] = all
	ks_dirty = true
	return m


## Host + Client: nur wenn die eigene Säge Pflege braucht (ganz hinten in der [E]-Kette)
func target(_pos: Vector3) -> Array:
	if not saege() or not pflege_folge.is_empty() or main.local_player == null:
		return []
	var w := ks(main._pname(main._my_id()))
	return ["hw4", "pflege"] if minf(float(w[0]), minf(float(w[1]), float(w[2]))) < KS_PFLEGE_AB else []


func prompt(_t: Array) -> String:
	var w := ks(main._pname(main._my_id()))
	return "[E] Kettensäge pflegen  (Kette %d %%, Öl %d %%, Sprit %d %%)" % [int(w[0] * 100.0), int(w[1] * 100.0), int(w[2] * 100.0)]


func use(_t: Array) -> void:
	var w := ks(main._pname(main._my_id()))
	pflege_folge = []
	if float(w[0]) < 0.95:
		pflege_folge.append("feile")
	if float(w[1]) < 0.95:
		pflege_folge.append("oel")
	if float(w[2]) < 0.95:
		pflege_folge.append("tanken")
	req_pflege.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_pflege() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	var all: Dictionary = main.prog.get("ks", {})
	var w: Array = all.get(nm, [1.0, 1.0, 1.0]).duplicate()
	w[0] = 1.0
	w[1] = 1.0
	if float(w[2]) < 0.95:
		if main.hat(s, "harz") > 0:
			main.nimm(s, "harz", 1)
			w[2] = 1.0
		elif main.hat(s, "kohle") > 0:
			main.nimm(s, "kohle", 1)
			w[2] = 1.0
			main._tell(s, "Holzgas aus 1 Holzkohle: die Säge ist vollgetankt!")
		else:
			main._tell(s, "Kein Sprit: du brauchst 1 Harz (Harz-Sprit) oder 1 Holzkohle (Holzgas). Kette und Öl sind wieder gut.")
		main._send_inv(s)
	all[nm] = w
	main.prog["ks"] = all
	main.sync_prog.rpc(main.prog)
	pflege_fx.rpc(s)


@rpc("authority", "call_local", "reliable")
func pflege_fx(peer: int) -> void:
	if headless:
		return
	var p = main._player(peer)
	if p:
		main.play_sfx("klack", p.global_position + Vector3(0, 1.2, 0), -6.0, 1.4)
	if peer != main._my_id():
		_griff_start(peer, "feile")


func _ks_tick(delta: float) -> void:
	if multiplayer.is_server() and ks_dirty:
		ks_t -= delta
		if ks_t <= 0.0:
			ks_t = 3.0
			ks_dirty = false
			main.sync_prog.rpc(main.prog)
	var lp = main.local_player
	if headless or lp == null or not saege() or not lp.chopping:
		return
	var w := ks(main._pname(main._my_id()))
	var now := Time.get_ticks_msec()
	if ks_mult(w) < 0.85 and now > ks_hinweis:
		ks_hinweis = now + 60000
		main.notify_local("Die Kettensäge wird langsamer. [E] pflegen: Kette schärfen, Öl, Sprit.")
	stotter_t -= delta
	if float(w[2]) < 0.1 and stotter_t <= 0.0:  # fast leer: stottert und pufft
		stotter_t = 0.6 + randf() * 0.5
		var hp: Vector3 = lp.global_position + Vector3(0, 1.2, 0) - lp.global_transform.basis.z * 0.0 + Basis(Vector3.UP, lp.yaw) * Vector3(0.4, 0, -0.8)
		main.chips(hp, Color(0.25, 0.25, 0.25), 5)
		main.play_sfx("klack", hp, -8.0, 0.6)


# ================================================================ Handgriffe (Ich-Sicht + Figur)

## Lokal: kurzer Handgriff (schaufel, pumpen, greifen, feile, oel, tanken, fangen), die anderen sehen den Arm
func griff(art: String) -> void:
	var me: int = main._my_id()
	_griff_start(me, art)
	griff_fx.rpc(me, art)


@rpc("any_peer", "call_remote", "unreliable")
func griff_fx(peer: int, art: String) -> void:
	if peer == multiplayer.get_remote_sender_id():
		_griff_start(peer, art)


func _griff_start(peer: int, art: String) -> void:
	griffe[peer] = [art, 0.0, 0.45 if art == "fangen" else 1.0]


func _vm_teil(art: String) -> MeshInstance3D:
	var nm: String = {"feile": "Feile", "oel": "Oelkanne", "tanken": "Kanister", "schaufel": "LehmKlumpen"}.get(art, "")
	if nm == "":
		return null
	var lp = main.local_player
	if not vm_teile.has(art) or not is_instance_valid(vm_teile[art]):
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, nm)
		mi.visible = false
		lp.cam.add_child(mi)
		vm_teile[art] = mi
	return vm_teile[art]


func _griff_tick(delta: float) -> void:
	var lp = main.local_player
	if not pflege_folge.is_empty() and lp and not griffe.has(main._my_id()):
		griff(str(pflege_folge.pop_front()))
		main.play_sfx({"feile": "rassel", "oel": "pluck", "tanken": "pluck"}.get(griffe[main._my_id()][0], "klack"), lp.global_position + Vector3(0, 1.2, 0), -6.0, 1.2)
	for peer in griffe.keys():
		var g: Array = griffe[peer]
		g[1] = float(g[1]) + delta
		var p = main._player(peer)
		var t := float(g[1]) / float(g[2])
		var art := str(g[0])
		if p == null or t >= 1.0:
			griffe.erase(peer)
			if p and p.is_local():
				for k in vm_teile:
					if is_instance_valid(vm_teile[k]):
						vm_teile[k].visible = false
			continue
		var w := sin(t * PI)
		match art:  # Figur (für alle sichtbar)
			"fangen":
				p.arm_r.rotation.x = 2.7 - t * 1.2
			"pumpen":
				p.arm_r.rotation.x = 1.0 + sin(t * TAU * 3.0) * 0.4
				p.arm_l.rotation.x = 1.0 + sin(t * TAU * 3.0) * 0.4
			"schaufel":
				p.arm_r.rotation.x = 0.6 + absf(sin(t * TAU * 1.5)) * 1.2
				p.arm_l.rotation.x = 0.6 + absf(sin(t * TAU * 1.5)) * 1.2
			_:
				p.arm_r.rotation.x = 1.1 + w * 0.3 + (sin(t * TAU * 4.0) * 0.15 if art == "feile" else 0.0)
				p.arm_l.rotation.x = 1.0 + w * 0.2
		if not p.is_local() or p.view_pivot == null:
			continue
		var vp: Node3D = p.view_pivot  # Ich-Sicht-Hand
		var teil := _vm_teil(art)
		match art:
			"fangen":  # Ruck nach hinten, Hand schließt sich, federt zurück
				var r := 1.0 - t
				vp.rotation.x = 0.15 - r * r * 0.9
				vp.position.z = -0.65 + r * r * 0.25
			"feile":  # Säge hoch und quer vors Gesicht, Feile streicht an der Kette entlang
				vp.rotation = Vector3(0.15 + w * 0.5, 0.35 - w * 0.6, w * 0.9)
				vp.position.y = -0.42 + w * 0.12
				teil.position = Vector3(-0.12 + sin(t * TAU * 4.0) * 0.12, -0.25 + w * 0.08, -0.55)
				teil.rotation = Vector3(0, 0, 1.2)
			"oel", "tanken":  # Säge kippt zur Seite, Kanne/Kanister von links, kippen und gießen
				vp.rotation = Vector3(0.15 + w * 0.3, 0.35, -w * 0.5)
				teil.position = Vector3(-0.25 + w * 0.12, -0.35 + w * 0.15, -0.6)
				teil.rotation = Vector3(0, 0, -w * 1.1)
				if randf() < 0.2:
					main.chips(teil.global_position + Vector3(0, -0.1, 0), Color(0.7, 0.55, 0.1) if art == "oel" else Color(0.85, 0.3, 0.2), 1)
			"schaufel":  # Hand taucht ab und hebt (Lehm, Erde)
				vp.rotation.x = 0.15 - absf(sin(t * TAU * 1.5)) * 0.7
				vp.position.y = -0.42 - absf(sin(t * TAU * 1.5)) * 0.12
				teil.position = Vector3(0.3, -0.45 + absf(sin(t * TAU * 1.5)) * 0.15, -0.6)
			"pumpen":
				vp.position.y = -0.42 + sin(t * TAU * 3.0) * 0.06
			_:  # greifen: nach vorn langen
				vp.position.z = -0.65 - w * 0.2
				vp.rotation.x = 0.15 - w * 0.3
		if teil:
			teil.visible = true


# ================================================================ Takt

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.is_server():
		srv_t -= delta
		if srv_t <= 0.0:
			srv_t = 0.5
			_srv_axt_tick()
	_ks_tick(delta)
	if headless:
		return
	_axt_tick()
	_griff_tick(delta)


# ================================================================ Selbsttest, Kontrollbilder, Prüfung

## Host: Selbsttest-Zeilen (aus main._selftest)
func selftest(fails: Array) -> void:
	var me = main._player(1)
	var kh = main.koehlerei
	var zf = main.zunft
	# Köhlerei: Meiler, Lehmofen (Kohle + Ziegel), Ausbau, Esse
	var ws: int = main.wood_store
	var reg_alt: Dictionary = main.prog.get("regal", {}).duplicate()
	main.prog.erase("koehl")
	main.prog.regal = {}
	main.wood_store = 100
	me.position = kh.node.global_position + Vector3(0, 0.5, 0)
	await get_tree().create_timer(0.3).timeout
	kh.req_tat("meiler")
	kh.req_tat("meiler")
	if str(kh.k().m.s) != "brennt" or main.wood_store != 100 - kh.MEILER_HOLZ:
		fails.append("meiler-start %s %d" % [kh.k().m.s, main.wood_store])
	kh.k().m.t = kh.jetzt() - 10000.0
	kh._srv_tick()
	kh.req_tat("meiler")
	var kohle0: int = int(main.prog.regal.get("kohle", 0))
	if kohle0 < kh.MEILER_KOHLE or str(kh.k().m.s) != "leer":
		fails.append("meiler-kohle %d" % kohle0)
	kh.req_tat("ofen")
	kh.k().o.t = kh.jetzt() - 1000.0
	kh._srv_tick()
	kh.req_tat("ofen")
	for i in kh.ZIEGEL_N:
		kh.req_tat("trog")
	kh.k().o.t = kh.jetzt() - 1000.0
	kh._srv_tick()
	kh.req_tat("ofen")
	if int(main.prog.regal.get("kohle", 0)) != kohle0 + kh.OFEN_KOHLE or int(main.prog.regal.get("ziegel", 0)) != kh.ZIEGEL_N:
		fails.append("lehmofen %s" % str(main.prog.regal))
	main.prog.regal.ziegel = 10
	kh.req_tat("palette")
	kh.req_tat("esse")
	if kh.stufe() != 1 or not kh.esse_an() or absf(kh.dmg_mult() - 1.15) > 0.001 or absf(kh.ofen_dauer("kohle") - 35.0) > 0.01:
		fails.append("ausbau-esse %d %s" % [kh.stufe(), kh.esse_an()])
	main.prog.erase("koehl")
	main.prog.regal = reg_alt
	main.wood_store = ws
	# Riesenbäume: allein langsam, zu zweit ~3x
	var m1 := riese_mult(-99, "boss", 1, 100000)
	var m2 := riese_mult(-99, "boss", 7, 100500)
	if absf(m2 / m1 - 3.0) > 0.01 or riese_mult(-98, "gold", 1, 100000) != 1.0:
		fails.append("riese %.2f %.2f" % [m1, m2])
	riesen_hits.erase(-99)
	riesen_hits.erase(-98)
	# Kettensäge: Abnutzung, Faktor, Pflege (Sprit aus Harz)
	if absf(ks_mult([1.0, 1.0, 1.0]) - 1.0) > 0.001 or absf(ks_mult([0.0, 1.0, 0.5]) - 0.6) > 0.001 or absf(ks_mult([1.0, 1.0, 0.0]) - 0.5) > 0.001:
		fails.append("ks-mult")
	main.prog.ks = {main._pname(1): [0.2, 0.1, 0.0]}
	main._give(1, "harz", 1)
	req_pflege()
	if ks(main._pname(1)) != [1.0, 1.0, 1.0]:
		fails.append("ks-pflege %s" % str(ks(main._pname(1))))
	main.prog.erase("ks")
	# Axt zurückrufen: steckt, Rückruf reißt raus (Schaden), Hand ist wieder voll
	var idx := -1
	for i in main.t_pos.size():
		if main.t_zone[i] == 1 and main.t_state[i] == 0 and main.tree_pos(i).distance_to(main._flat(main.SPAWN)) < 90:
			idx = i
			break
	if idx >= 0:
		me.position = main.tree_pos(idx) + Vector3(main.tree_r(idx) + 6.0, 0.5, 0)
		await get_tree().create_timer(0.2).timeout
		main.t_hp[idx] = main.tree_max_hp(idx) * 1000.0
		var hp0: float = main.t_hp[idx]
		srv_axt[1] = {"idx": idx, "hit": main.tree_pos(idx) + Vector3(0, 1.4, 0), "ms": 0}
		wurf_fx(1, main.tree_pos(idx) + Vector3(0, 1.4, 0), Vector3.RIGHT)
		if not axt_weg(1):
			fails.append("axt-steckt")
		req_rueck()
		await get_tree().create_timer(AXT_RUECK + 0.3).timeout
		if srv_axt.has(1) or axt_weg(1) or main.t_hp[idx] >= hp0:
			fails.append("axt-rueck %s %s %.0f/%.0f" % [srv_axt.has(1), axt_weg(1), main.t_hp[idx], hp0])
		main.t_hp[idx] = main.tree_max_hp(idx)
		main.set_tree_hp.rpc(idx, main.t_hp[idx])
	# Zunft: Tagesaufgabe zählt mit, Aufstieg zum Gesellen wird erkannt
	var rol_alt: Dictionary = main.prog.get("rol", {}).duplicate(true)
	var m0: float = main.money
	main.prog.erase("zunft")
	main.prog.rol = {main._pname(1): {"faeller": 4.0 * 25.0}}
	var a: Array = zf.aufgabe("faeller", 5)
	zf.rolle_tat(1, "faeller", float(a[0]))
	var d: Dictionary = zf.daten(main._pname(1))
	if not bool(d.ok.get("faeller", false)) or int(d.st.get("faeller", 0)) != 1 or main.money <= m0 or zf.stufe_name(10) != "Meister":
		fails.append("zunft %s" % str(d))
	main.prog.rol = rol_alt
	main.prog.erase("zunft")
	main.money = m0
	# Zwei-Mann-Säge: abwechselnd ziehen
	var zfail: String = await main.wz2.selbsttest()
	if zfail != "":
		fails.append(zfail)
	print("HANDWERK selftest done")


## Kontrollbilder --u113 und Prüfung --u113check (aus main._shot)
func shot(args: Array) -> void:
	if "--u113check" in args:
		await get_tree().create_timer(10.0).timeout
		for z in main.koehlerei.pruef():
			print("U113CHECK koehlerei ", z.get_path(), " ", z.global_position)
		for z in main.zunft.pruef():
			print("U113CHECK zunft ", z.get_path(), " ", z.global_position)
		print("U113CHECK platz koehlerei ", main.koehlerei.node.global_position, " zunft ", main.zunft.node.global_position, " schmiede ", main.station_pos.get("schmiede", Vector3.ZERO))
		print("U113CHECK done")
	if not "--u113" in args or main.local_player == null:
		return
	var kn: Node3D = main.koehlerei.node
	var zn: Node3D = main.zunft.node
	var lp = main.local_player
	main.shot_posen.append(["koehlerei", func():
		main.prog.koehl = {"m": {"s": "brennt", "t": main.koehlerei.jetzt() - 200.0}, "o": {"s": "kohle", "t": main.koehlerei.jetzt()}, "lehm": 2, "st": 1, "esse": main.koehlerei.jetzt() + 300.0}
		main.prog.regal = {"kohle": 22, "ziegel": 17, "harz": 3}
		main._pose(kn.global_transform * Vector3(0.5, 0.5, -7.5), kn.global_transform * Vector3(0, 1.0, 0.5), -0.15)
		await get_tree().create_timer(2.5).timeout])
	main.shot_posen.append(["meiler_stapel", func():
		main.prog.koehl.m = {"s": "stapel", "t": 0.0}
		main._pose(kn.global_transform * Vector3(-0.5, 0.5, -3.5), kn.global_transform * Vector3(-2.4, 1.0, 0.4), -0.2)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["meiler_fertig", func():
		main.prog.koehl.m = {"s": "fertig", "t": 0.0}
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["lehmofen", func(): main._pose(kn.global_transform * Vector3(1.5, 0.5, -3.6), kn.global_transform * Vector3(2.6, 0.8, -0.5), -0.15)])
	main.shot_posen.append(["zunft", func():
		main.prog.rol = {str(lp.player_name): {"faeller": 4.0 * 121.0, "traeger": 120.0, "angler": 30.0, "koehler": 400.0}, "Bruno": {"traeger": 900.0}}
		main.zunft.sig = ""
		main._pose(zn.global_transform * Vector3(0.3, 0.5, -4.0), zn.global_transform * Vector3(0, 1.7, 0), 0.0)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["abzeichen", func():
		main._pose(zn.global_transform * Vector3(2.5, 0.5, -3.0), zn.global_transform * Vector3(0, 1.7, 0), 0.0)
		lp.toggle_view()
		lp.spring.spring_length = 1.6
		lp.yaw += PI
		lp.pitch = -0.1
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["axt_steckt", func():
		if not lp.first_person:
			lp.toggle_view()
		var idx := -1
		for i in main._trees_near(lp.global_position, 25.0):
			idx = i
			break
		if idx >= 0:
			var tp: Vector3 = main.tree_pos(idx)
			var out: Vector3 = (main._flat(lp.global_position) - tp).normalized()
			main._pose(tp + out * 6.0 + Vector3(0, 0.5, 0), tp + Vector3(0, 1.4, 0), 0.0)
			wurf_fx(lp.peer_id, tp + out * main.tree_r(idx) + Vector3(0, 1.4, 0), out)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["axt_rueck", func():
		rueck_fx(lp.peer_id)
		await get_tree().create_timer(AXT_RUECK * 0.6).timeout])
	main.shot_posen.append(["axt_fang", func():
		await get_tree().create_timer(AXT_RUECK * 0.45).timeout])
	main.shot_posen.append(["ks_feile", func():
		main.tool_level = 7 * 5  # Kettensaege
		lp.shown_tier = -1
		await get_tree().create_timer(0.3).timeout
		griff("feile")
		await get_tree().create_timer(0.3).timeout])
	main.shot_posen.append(["ks_tanken", func():
		griff("tanken")
		await get_tree().create_timer(0.4).timeout])
	main.shot_posen.append(["zms", func():
		await main.wz2.pose_bild()])
