extends "res://zielmodul.gd"
## Update 182 Besuch im Haus: neben der Haustür hängt eine Klingel. Dem Besitzer geht die Tür von selbst auf, Freunde klingeln.
## Drinnen darf jeder auf Stuhl, Bank, Sofa und Schaukelpferd sitzen, von dort winken und das Grammophon anstellen. Umräumen darf nur der Besitzer.
## Die Tür rechnet jeder selbst (Orte der Spieler plus Klingeln), sitzt {Spieler: [Haus, Möbel, Platz]} schickt jeder selbst herum.

const TUER := Vector3(-0.575, 0, 0)     # Angel, z kommt aus WAND
const WAND := [0.0, 0.0, 1.925, 2.16]   # Mitte der Vorderwand je Stufe (haus._waende)
const KLINGEL := Vector3(-1.08, 1.5, 0)  # rechts hängt schon die Laterne
const AUF_S := 45.0                     # so lange bleibt die Tür nach dem Klingeln offen
const HUEFTE := 0.52                    # so hoch sitzt die Hüfte der Figur über ihren Füßen
## Möbel: [[x, z, Sitzhöhe], ...], Blick nach vorn (-Z)
const SITZ := {"hocker": [[0.0, 0.0, 0.53]], "stuhl": [[0.0, 0.0, 0.5]], "schaukelstuhl": [[0.0, 0.0, 0.56]], "sessel": [[0.0, -0.04, 0.48]], "pferd": [[0.0, 0.02, 0.68]],
	"bank": [[-0.31, 0.0, 0.49], [0.31, 0.0, 0.49]], "sofa": [[-0.3, -0.08, 0.47], [0.3, -0.08, 0.47]],
	"donut": [[0.0, 0.0, 0.4]], "frosch": [[0.0, 0.0, 0.47]], "waschbaer": [[0.0, 0.02, 0.3]], "murkelstuhl": [[0.0, 0.0, 0.5]], "sockenthron": [[0.0, -0.06, 0.6]], "wolkensofa": [[-0.27, -0.06, 0.5], [0.27, -0.06, 0.5]]}
const LIED := [0, 4, 7, 12, 7, 4, 5, 9, 12, 9, 5, 2, 7, 11, 14, 11, 7, 4, 0, 4, 7, 12, 16, 12, 7, 12]

var sitzt := {}
var mein: Array = []           # wo ich sitze
var wunsch: Array = []         # diesen Platz habe ich beim Host angefragt
var tueren := {}               # Haus -> {n, st, blatt, form, klingel, offen}
var ab := {}                   # Haus -> [offen ab, offen bis] in ms, nach dem Klingeln
var ruhe := {}                 # Haus -> ms, dann darf wieder geklingelt oder Musik gemacht werden


func kann(k: String) -> bool:
	return SITZ.has(k) or k == "grammophon" or k in fk.stubenwerk.KANN


# ---------------------------------------------------------------- Haustür und Klingel

func _tueren(delta: float) -> void:
	var h: Node = main.haus
	var jetzt := Time.get_ticks_msec()
	for i in h.grund.size():
		var g: Dictionary = h.grund[i]
		var st := int(g.st)
		var t: Dictionary = tueren.get(i, {})
		if int(t.get("st", 0)) != st:
			if t.has("n"):
				t.n.queue_free()
			t = {"st": st}
			tueren[i] = t
			if st >= 2:
				_bauen(t, g.node, st)
		if not t.has("n"):
			continue
		var auf := _offen(i, g, st, jetzt)
		t.offen = move_toward(t.offen, 1.0 if auf else 0.0, delta * 2.2)
		if auf != t.auf:
			t.auf = auf
			main.play_sfx("tuer", t.blatt.global_position, -16.0, 1.2 if auf else 1.0)
		t.blatt.rotation.y = -PI * 0.5 * smoothstep(0.0, 1.0, t.offen)
		t.form.disabled = auf
		t.klingel.rotation.z = sin(jetzt * 0.03) * 0.35 * clampf((float(ab.get(i, [0, 0])[0]) - jetzt) / 1500.0, 0.0, 1.0)


func _bauen(t: Dictionary, parent: Node3D, st: int) -> void:
	var n := Node3D.new()
	n.position = main.haus.HAUS_POS + Vector3(0, main.haus.BODEN[st], 0)
	parent.add_child(n)
	t["n"] = n
	t["blatt"] = fk.teil(n, "einrichtung", "HausTuer", TUER + Vector3(0, 0, -WAND[st]))
	var dicht := MeshInstance3D.new()  # unsichtbar, wirft nur Schatten: sonst scheint die Sonne in hellen Strichen durch die Tür
	dicht.mesh = BoxMesh.new()
	dicht.mesh.size = Vector3(1.24, 2.25, 0.05)
	dicht.position = Vector3(0.575, 1.08, 0)
	dicht.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	dicht.visibility_range_end = 40.0
	dicht.set_meta("darf_rein", true)
	dicht.set_meta("perf", true)  # main nimmt kleinen Dingen sonst den Schatten weg, auch dem Türblatt
	t.blatt.add_child(dicht)
	t["klingel"] = fk.teil(n, "einrichtung", "Klingel", KLINGEL + Vector3(0, 0, -WAND[st] - (0.1 if st == 2 else 0.17)))
	fk.teil(n, "einrichtung", "MoebelKiste", main.funktionen.einrichten.kiste_ort(st) - Vector3(0, main.haus.BODEN[st], 0), PI)
	t["form"] = fk.kollision(n, [[Vector3(1.2, 2.1, 0.12), Vector3(0, 1.05, -WAND[st])]]).get_child(0)
	t["offen"] = 0.0
	t["auf"] = false


func _offen(i: int, g: Dictionary, st: int, jetzt: int) -> bool:
	var a: Array = ab.get(i, [0, 0])
	if jetzt > a[0] and jetzt < a[1]:
		return true
	var inv: Transform3D = (g.haus as Node3D).global_transform.affine_inverse()
	for p in main.players_node.get_children():
		var o: Vector3 = inv * p.global_position
		if absf(o.y) > 2.5 or absf(o.x) > 3.0 or absf(o.z + WAND[st]) > 2.6:
			continue
		var weit := Vector2(o.x, o.z + WAND[st]).length()
		if weit < 0.9 or weit < 2.6 and str(p.player_name) == g.name or weit < 1.7 and o.z > -WAND[st]:
			return true  # steht darin, wohnt hier oder will wieder hinaus
	return false


@rpc("any_peer", "call_local", "reliable")
func req_klingel(i: int) -> void:
	if not host() or i < 0 or i >= main.haus.grund.size() or int(main.haus.grund[i].st) < 2 or Time.get_ticks_msec() < int(ruhe.get(i, 0)):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main._flat(main.haus._welt(i, main.haus.HAUS_POS + Vector3(0, 0, -WAND[2])))) > 5.0:
		return
	ruhe[i] = Time.get_ticks_msec() + 3000
	klingel_fx.rpc(i, main._pname(s))


@rpc("authority", "call_local", "reliable")
func klingel_fx(i: int, wer: String, auf := true) -> void:  # auf = false: Besuch aus dem Camp wartet draußen (hausgast.gd)
	var jetzt := Time.get_ticks_msec()
	ab[i] = [jetzt + 1500, jetzt + 1500 + (int(AUF_S * 1000) if auf else 0)]
	if headless or not tueren.get(i, {}).has("klingel"):
		return
	var wo: Vector3 = tueren[i].klingel.global_position
	main.play_sfx("klingel", wo, 0.0, 1.1)
	get_tree().create_timer(0.45).timeout.connect(func(): main.play_sfx("klingel", wo, 0.0, 0.85))
	if main.haus.grund[i].name == fk.ich():
		main.play_sfx("klingel", null, -8.0, 1.1)
		main.notify_local("%s klingelt an deiner Haustür." % wer)


# ---------------------------------------------------------------- Sitzen

## Platz eines Sitzes in der Welt: Füße der Figur, Blick nach -Z. null = das Möbel steht nicht (mehr) da
func sitz_ort(s: Array) -> Variant:
	if s.size() != 3 or int(s[0]) < 0 or int(s[0]) >= main.haus.grund.size() or not SITZ.has(s[1]) or int(s[2]) < 0 or int(s[2]) >= SITZ[s[1]].size():
		return null
	var n = main.haus.grund[s[0]].moebel.get(s[1])
	if not is_instance_valid(n) or str(n.get_meta("art", "")).begins_with("u"):
		return null
	var o: Array = SITZ[s[1]][s[2]]
	return (n as Node3D).global_transform * Transform3D(Basis(), Vector3(o[0], o[2] - HUEFTE, o[1]))


func _frei(i: int, k: String) -> int:
	for nr in SITZ[k].size():
		if not [i, k, nr] in sitzt.values():
			return nr
	return -1


## Nur der Host vergibt Plätze: setzen sich zwei im selben Moment, sitzt sonst jeder bei sich selbst auf demselben Stuhl
@rpc("any_peer", "call_local", "reliable")
func req_setzen(s: Array) -> void:
	if not host():
		return
	var peer: int = main._sender()
	if s.is_empty():
		sitzt.erase(peer)
	elif sitz_ort(s) != null and not s in sitzt.values():
		sitzt[peer] = s
	stand.rpc(sitzt)


@rpc("authority", "call_local", "reliable")
func stand(d: Dictionary) -> void:
	sitzt = d
	if wunsch.is_empty() or sitzt.get(main._my_id()) != wunsch:
		return
	mein = wunsch
	wunsch = []
	var o = sitz_ort(mein)
	if o != null:
		main.local_player.yaw = (o as Transform3D).basis.get_euler().y


func fuer_neue(id: int) -> void:
	if not sitzt.is_empty():
		stand.rpc_id(id, sitzt)


func aufstehen() -> void:
	if mein.is_empty():
		return
	var o = sitz_ort(mein)
	var i := int(mein[0])
	mein = []
	req_setzen.rpc_id(1, [])
	if o == null:
		return
	var h: Node = main.haus
	var g: Node3D = h.grund[i].haus
	var frei: float = h.INNEN[int(h.grund[i].st)] - 0.45  # einen Schritt nach vorn, aber nicht durch die Wand
	var v: Vector3 = g.global_transform.affine_inverse() * ((o as Transform3D) * Vector3(0, 0, -0.7))
	main.local_player.global_position = g.global_transform * Vector3(clampf(v.x, -frei, frei), h.BODEN[int(h.grund[i].st)] + 0.08, clampf(v.z, -frei, frei))


## player.gd: die Figur bleibt auf ihrem Platz, bis sie loslaufen oder springen will
func haelt(p: CharacterBody3D) -> bool:
	if mein.is_empty():
		return false
	var o = sitz_ort(mein)
	if o == null or p.riding or p._playing() and (Input.is_action_just_pressed("jump") or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5):
		aufstehen()
		return false
	p.global_position = o.origin
	p.velocity = Vector3.ZERO
	p.pivot.rotation = Vector3(p.MOB_PITCH, 0, 0) if p.mob else Vector3(p.pitch, p.yaw, 0)
	return true


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.haus == null or main.haus.grund.is_empty():
		return
	for peer in sitzt.keys():
		if peer > 0 and main._player(peer) == null:  # -1 = Besuch aus dem Camp (hausgast.gd)
			sitzt.erase(peer)
	if headless:
		return
	_tueren(delta)
	var t := Time.get_ticks_msec() * 0.001
	for s in sitzt.values():
		if s[1] in ["pferd", "schaukelstuhl"] and not (s == sitzt.get(-1) and main.funktionen.hausgast.b.get("ph", "") != "sitzt"):
			var n = main.haus.grund[s[0]].moebel.get(s[1])
			if is_instance_valid(n):
				n.rotation.x = sin(t * (5.0 if s[1] == "pferd" else 2.2)) * (0.1 if s[1] == "pferd" else 0.05)


# ---------------------------------------------------------------- Grammophon

@rpc("any_peer", "call_local", "reliable")
func req_musik(i: int) -> void:
	if host() and i >= 0 and i < main.haus.grund.size() and Time.get_ticks_msec() > int(ruhe.get("m%d" % i, 0)):
		ruhe["m%d" % i] = Time.get_ticks_msec() + LIED.size() * 230
		musik_fx.rpc(i)


@rpc("authority", "call_local", "reliable")
func musik_fx(i: int) -> void:
	var n = main.haus.grund[i].moebel.get("grammophon")
	if headless or not is_instance_valid(n):
		return
	var wo: Vector3 = n.global_position + Vector3(0, 1.1, 0)
	var tw := create_tween()
	for ton in LIED:
		tw.tween_callback(func(): main.play_sfx("pluck", wo, -3.0, pow(2.0, ton / 12.0)))
		tw.tween_interval(0.22)


# ---------------------------------------------------------------- Hinweis, [E]

## haus.gd: ein Möbel im Haus i, mit dem jeder etwas tun kann
func ziel(i: int, k: String) -> Array:
	if k in fk.stubenwerk.KANN:
		return fk.stubenwerk.ziel(i, k)
	if k == "grammophon":
		return ["fk", str(name), "musik", i]
	return ["fk", str(name), "setzen", i, k] if mein.is_empty() and _frei(i, k) >= 0 and not main.local_player.riding else []


func target(_p: Vector3) -> Array:
	if headless:
		return []
	for i in tueren:
		var t: Dictionary = tueren[i]
		if t.has("klingel") and not t.auf and main.haus.grund[i].name != fk.ich() and fk.schaut(t.klingel.global_position, 3.0, 0.86):
			return ["klingel", i]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"klingel": return "[E] Bei %s klingeln" % main.haus.grund[t[1]].name
		"setzen": return "[E] Hinsetzen"
		"musik": return "[E] Grammophon anstellen"
	return "[E] Winken" if main.mobile else "[E] Winken   Loslaufen: Aufstehen"


func use(t: Array) -> void:
	match t[0]:
		"klingel":
			req_klingel.rpc_id(1, t[1])
		"musik":
			req_musik.rpc_id(1, t[1])
		"setzen":
			var s := [t[1], t[2], _frei(t[1], t[2])]
			if sitz_ort(s) != null:
				wunsch = s
				req_setzen.rpc_id(1, s)
		"sitzt":
			main.req_emote.rpc_id(1, 0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var h: Node = main.haus
	var alt = main.prog.get("haus")
	var nm: String = main._pname(1)
	main.prog["haus"] = {nm: {"st": 2, "holz": 0.0, "m": {"stuhl": 1, "bank": 1}, "p": {"stuhl": [0.8, 0.2, 1], "bank": [0.0, 1.5, 0]}}}
	h.auffrischen()
	for k in SITZ:
		if not main.funktionen.einrichten.SACHEN.has(k):
			f.append("hausbesuch Sitz " + k)
	if sitz_ort([0, "stuhl", 0]) == null or sitz_ort([0, "sofa", 0]) != null or sitz_ort([9, "stuhl", 0]) != null or sitz_ort([0, "stuhl", 3]) != null:
		f.append("hausbesuch Plätze")
	sitzt = {5: [0, "bank", 0]}
	if _frei(0, "bank") != 1 or _frei(0, "stuhl") != 0:
		f.append("hausbesuch besetzt")
	wunsch = [0, "bank", 0]  # jemand war schneller: ich bleibe stehen
	stand({5: [0, "bank", 0]})
	var steht := mein.is_empty()
	stand({main._my_id(): [0, "bank", 0]})
	if not steht or mein != [0, "bank", 0]:
		f.append("hausbesuch gleichzeitig %s %s" % [steht, mein])
	mein = []
	sitzt = {}
	# die Tür: Fremde müssen klingeln, wer wohnt oder drin ist, kommt durch
	var g: Dictionary = h.grund[0]
	var p = main.local_player
	if p:
		var o: Vector3 = p.global_position
		var vorn: Vector3 = h._welt(0, h.HAUS_POS + Vector3(0, 0.1, -WAND[2] - 1.6))
		p.global_position = vorn
		var ich: bool = _offen(0, g, 2, 10)
		var fremd: bool = _offen(0, {"name": "Lina", "haus": g.haus}, 2, 10)
		ab[0] = [100, 200]
		var klingelt: bool = _offen(0, {"name": "Lina", "haus": g.haus}, 2, 150)
		ab.erase(0)
		p.global_position = h._welt(0, h.HAUS_POS + Vector3(0, 0.1, -WAND[2] + 1.2))
		var raus: bool = _offen(0, {"name": "Lina", "haus": g.haus}, 2, 10)
		p.global_position = o
		if not ich or fremd or not klingelt or not raus:
			f.append("hausbesuch Tür %s %s %s %s" % [ich, fremd, klingelt, raus])
	if alt == null:
		main.prog.erase("haus")
	else:
		main.prog["haus"] = alt
	h.auffrischen()
	h.sig = ""
	return f


func posen() -> void:
	var ma = main
	var h: Node = ma.haus
	ma.shot_posen.append(["ein_tuer", func():
		ma.open_overlay("")
		mein = []
		ma.prog["haus"] = {"Lina": ma.funktionen.einrichten.probe()}
		await get_tree().create_timer(1.0).timeout
		var t: Transform3D = h.grund[0].node.global_transform
		ma._pose(t * (h.HAUS_POS + Vector3(-0.9, 0.1, -4.1)), t * (h.HAUS_POS + Vector3(-0.2, 1.4, 0)), 0.0)])
	ma.shot_posen.append(["ein_auf", func(): klingel_fx(0, "Ole")])
	ma.shot_posen.append(["ein_sitzt", func():
		var lp = ma.local_player
		use(["setzen", 0, "sofa"])
		var o: Transform3D = sitz_ort(mein)
		lp.global_position = o.origin
		lp.set_meta("front", false)
		lp.first_person = true
		lp.toggle_view()
		lp.yaw = o.basis.get_euler().y + PI * 0.75
		lp.pitch = -0.1])
	ma.shot_posen.append(["ein_winkt", func(): ma.emote_fx(ma._my_id(), 0)])
