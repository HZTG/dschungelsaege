extends "res://wald216.gd"
## Update 223: der Wind klaut dir den Hut. Hinterher! Zweimal hüpft er weiter, sobald du nah bist, dann kannst du ihn greifen. Manchmal setzt ihn
## ein Tier auf. Das gibt ihn nicht einfach her, da musst du verhandeln ([E]). Freunde dürfen mitfangen, der Hut gehört trotzdem dir.
## Selten: waldregie.gd fragt die gemeinsame Ereignis-Uhr, im Sturm kommt es zuerst dran. Ohne Ende bleibt es nie: nach DAUER fliegt er zurück.

const TIER := preload("res://tierfigur.gd")
const HOPSER := 2
const DAUER := 80.0
const TIERE := ["kapi", "kueken", "pingu"]
const REDE := [
	["Den Hut? Den habe ICH gefunden. Der kam vom Himmel!", "Na gut, ich tausche. Gegen drei Stämme!", "Zwei? Hm. Schau doch mal, wie gut er mir steht.", "Also schön. Ein Stamm. Und du sagst, dass ich hübsch bin."],
	["Pssst. Ich bin gar nicht da. Ich bin ein Hut.", "Woher weißt du das? Hüte können sehr wohl reden.", "Und wenn ich ihn nur sonntags trage?", "Na gut. Aber ein Stamm muss drin sein. Hüte sind teuer."],
	["Endlich sieht mich mal jemand an!", "Ohne Hut bin ich nur ein Tier. Mit Hut bin ich der Chef.", "Der Chef sagt: Nein. Oder zwei Stämme. Oder einen.", "Abgemacht! Der Chef geht jetzt baden. Ohne Hut."]]
const OHNE := "Du hast gar kein Holz? Dann sag einfach, dass ich hübsch bin."

var st := {}                   # alle: {s: wem er gehört, o: wo er liegt, hop, tier, z: Zeile, rede, t}
var hut: Node3D
var tier: Node3D
var figur := {}                # fürs Sprechen: eine Blase je Tier
var da_s := 0.0                # so lange liegt er schon hier


## look.aussehen: wessen Kopf ist gerade nackt?
func ohne_hut(peer: int) -> bool:
	return not st.is_empty() and int(st.s) == peer


## Host, von waldregie.gd
func los(p: Node, mit_tier := randf() < 0.4) -> bool:
	var d: Dictionary = main.look.data(p.player_name)
	if not st.is_empty() or p.riding or int(d.get("hut", -1)) == -2 or d.get("wb", false) or fk.team.quatsch.geklaut.has(p.peer_id):
		return false
	var o := buehne(p.global_position, 8.0, 13.0, 0.6, main.welt3.boe_dir)
	if o == Vector3.INF:
		return false
	main.welt3.boe_start.rpc(atan2(o.z - p.global_position.z, o.x - p.global_position.x))
	main._tell(p.peer_id, "Der Wind hat deinen Hut! Hinterher!")
	flug.rpc(p.peer_id, p.global_position + Vector3(0, 1.9, 0), o, 0, TIERE.pick_random() if mit_tier else "", randi() % REDE.size())
	return true


@rpc("authority", "call_local", "reliable")
func flug(s: int, von: Vector3, nach: Vector3, hop: int, t: String, rede: int) -> void:
	st = {"s": s, "o": nach, "hop": hop, "tier": t, "z": 0, "rede": rede, "t": st.get("t", 0.0) if hop > 0 else 0.0}
	da_s = -0.9
	if headless or ich_ab(nach) > 110.0:
		return
	if hut == null or not is_instance_valid(hut):
		hut = _hut(s)
		main.add_child(hut)
		_kopf(s)
	main.play_sfx("wusch", von, 0.0, 1.2)
	bogen(hut, von, nach + Vector3(0, 0.02, 0), 2.6 - 0.5 * hop, 0.9, _gelandet)
	hut.create_tween().tween_property(hut, "rotation", Vector3(TAU * 2.0, TAU, 0.25), 0.9).from(Vector3.ZERO)
	main.welt6.spiel.blaetter(von, (nach - von).normalized() * 6.0 + Vector3(0, 1.5, 0), 10, 1.4)


func _gelandet() -> void:
	if st.is_empty() or hut == null:
		return
	main.play_sfx("plumps", st.o, -8.0, 1.5)
	if int(st.hop) < HOPSER or st.tier == "":  # wippt, als wollte er gleich weiter
		var tw := hut.create_tween().set_loops(60)
		tw.tween_property(hut, "rotation:z", 0.32, 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(hut, "rotation:z", 0.02, 0.35).set_trans(Tween.TRANS_SINE)
		return
	tier = TIER.neu(main, st.tier, main)
	tier.position = st.o
	figur = {"n": tier}
	plopp(tier, 1.0, 0.45)
	main.play_sfx("pop", st.o, 0.0, 0.8)
	hut.reparent(tier.kopf, false)
	hut.transform = auf_kopf(tier)
	_sagt("Oh! Ein Hut!")


## Der Hut sitzt oben auf dem Kopf, egal welches Tier
func auf_kopf(t: Node3D) -> Transform3D:
	var b: AABB = (t.kopf as MeshInstance3D).mesh.get_aabb()
	var gr := clampf(maxf(b.size.x, 0.3) / 0.5, 0.55, 1.3)
	return Transform3D(Basis.from_euler(Vector3(0.05, 0, 0.14)).scaled(Vector3.ONE * gr), Vector3(b.get_center().x, b.end.y - 0.1 * gr, b.get_center().z))


func _hut(s: int) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var p = main._player(s)
	var nr := int(main.look.data(p.player_name).get("hut", -1)) if p else 0
	mi.mesh = main.glb_mesh(main.look.GLB, "Hut%d" % nr) if nr >= 0 or p == null else fk.team.quatsch._muetze(p)
	n.add_child(mi)
	mi.position.y = -mi.mesh.get_aabb().position.y  # der Rand liegt am Boden
	return n


func _kopf(s: int) -> void:
	var p = main._player(s)
	if p:
		main.look._apply(p)


func _sagt(text: String) -> void:
	if tier and is_instance_valid(tier):
		sagt(figur, 2.7 if st.tier == "kueken" else 1.9, text, 3.6)
		main.play_sfx("grunz", tier.global_position, -2.0, 1.3)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null or st.is_empty():
		return
	st.t += delta
	da_s += delta
	if multiplayer.is_server():
		_host()
	if tier and is_instance_valid(tier):
		var zu: Vector3 = main._flat(main.local_player.global_position) - main._flat(tier.global_position)
		if zu.length() < 9.0:
			tier.rotation.y = lerp_angle(tier.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 4.0))
		tier.bewegen(delta, 0.0, "freude" if da_s < 1.6 else "")


func _host() -> void:
	var besitzer = main._player(int(st.s))
	if besitzer == null or st.t > DAUER or main._flat(besitzer.global_position).distance_to(st.o) > 70.0:
		zurueck.rpc(0)
		return
	if da_s < 0.5 or int(st.hop) >= HOPSER and st.tier != "":
		return
	for p in main.players_node.get_children():
		var ab_: float = main._flat(p.global_position).distance_to(st.o)
		if int(st.hop) >= HOPSER:
			if ab_ < 1.5:
				zurueck.rpc(p.peer_id)
				return
		elif ab_ < 3.4:
			var o := buehne(st.o, 6.0, 11.0, 0.6, main.welt3.boe_dir)
			if o == Vector3.INF:
				o = st.o
			flug.rpc(st.s, st.o + Vector3(0, 0.1, 0), o, int(st.hop) + 1, st.tier, st.rede)
			return


## Wer jetzt erst kommt, sieht den Hut dort liegen und nicht auf dem Kopf
func fuer_neue(id: int) -> void:
	if not st.is_empty():
		flug.rpc_id(id, st.s, st.o + Vector3(0, 0.1, 0), st.o, st.hop, st.tier, st.rede)


## wer: der Fänger, 0 = von allein
@rpc("authority", "call_local", "reliable")
func zurueck(wer: int) -> void:
	var s := int(st.get("s", 0))
	var p = main._player(s)
	var h := hut
	st = {}
	hut = null
	if tier and is_instance_valid(tier):
		fort(tier, 2.5)
	tier = null
	if h == null or not is_instance_valid(h):
		return
	if p == null or headless:
		h.queue_free()
		return
	var von := h.global_position
	h.reparent(main)
	h.scale = Vector3.ONE
	bogen(h, von, p.global_position + Vector3(0, 1.75, 0), 0.9, 0.4, func():
		h.queue_free()
		_kopf(s))
	main.play_sfx("slap", p.global_position, -2.0, 1.3)
	if wer != 0 and s == main._my_id():
		main.notify_local("Da ist er ja wieder, dein Hut!" if wer == s else main.tr("%s hat deinen Hut gefangen!") % main._pname(wer))


# ---------------------------------------------------------------- Verhandeln

func target(pos: Vector3) -> Array:
	if st.is_empty() or st.tier == "" or int(st.hop) < HOPSER or da_s < 0.3 or main._flat(pos).distance_to(st.o) > 3.4 or not fk.schaut(st.o + Vector3(0, 0.9, 0), 3.4, 0.7):
		return []
	return ["hutwind"]


func prompt(_t: Array) -> String:
	return "[E] Um den Hut verhandeln"


func use(_t: Array) -> void:
	req_rede.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_rede() -> void:
	var s: int = main._sender()
	if st.is_empty() or st.tier == "" or int(st.hop) < HOPSER or not darf(s, st.o, 5.0, 900):
		return
	var z := int(st.z)
	st.z = z + 1
	st.t = minf(st.t, DAUER - 25.0)
	if z < REDE[0].size():
		var ohne: bool = z == REDE[0].size() - 1 and int(main.carry.get(s, 0)) < 1
		rede_fx.rpc(z, ohne)
		return
	if int(main.carry.get(s, 0)) > 0:
		main._set_carry_list(s, main.carry_list.get(s, []).slice(0, -1))
	zurueck.rpc(s)


@rpc("authority", "call_local", "reliable")
func rede_fx(z: int, ohne: bool) -> void:
	if not st.is_empty() and not headless:
		_sagt(OHNE if ohne else REDE[int(st.rede)][z])


func selbsttest() -> Array:
	var f := []
	var p = main.local_player
	var alt: Vector3 = p.global_position
	var trug: Array = main.carry_list.get(1, []).duplicate()
	for mit in [false, true]:
		p.global_position = wegstelle(2, 1.0)
		if not los(p, mit):
			f.append("hutwind: geht nicht los")
			continue
		for k in HOPSER:
			p.global_position = st.o
			da_s = 1.0
			_host()
		if st.is_empty() or int(st.hop) != HOPSER or not ohne_hut(1):
			f.append("hutwind: hüpft nicht %s" % [st])
			st = {}
			continue
		p.global_position = st.o
		da_s = 1.0
		if mit:
			main._set_carry_list(1, [[1, 1.0, 1]])
			for k in REDE[0].size() + 1:
				ms.clear()
				req_rede()
			if int(main.carry.get(1, 0)) != 0:
				f.append("hutwind: Verhandeln kostet nichts")
		else:
			_host()
		if not st.is_empty():
			f.append("hutwind: Hut kommt nicht zurück (Tier %s)" % mit)
			st = {}
	main._set_carry_list(1, trug)
	p.global_position = alt
	return f


func posen() -> void:
	for w in [["flug", "", 0, 0.45], ["liegt", "", 2, 2.0], ["kapi", "kapi", 2, 2.6], ["kueken", "kueken", 2, 2.6], ["pingu", "pingu", 2, 2.6]]:
		main.shot_posen.append(["hutwind_" + w[0], func():
			main.day_time = 0.45
			main.unlocked_zone = maxi(3, main.unlocked_zone)
			var o := wegstelle(2, 1.0)
			var p = main.local_player
			p.global_position = o
			zurueck(0)
			main.welt3.boe_dir = Vector3.RIGHT
			var hin := buehne(o, 4.5, 6.0, 1.2)
			main._pose(o, hin, -0.15)
			var quer := (hin - o).normalized().cross(Vector3.UP)
			if w[1] == "":
				aussen((o + hin) * 0.5 + quer * 6.0 + Vector3(0, 2.2, 0), (o + hin) * 0.5 + Vector3(0, 0.9, 0))
			else:
				aussen(hin + (o - hin).normalized().rotated(Vector3.UP, 0.7) * 3.6 + Vector3(0, 1.7, 0), hin + Vector3(0, 1.0, 0))
			flug(main._my_id(), o + Vector3(0, 1.9, 0), hin, int(w[2]), w[1], 0)
			await get_tree().create_timer(w[3]).timeout])
