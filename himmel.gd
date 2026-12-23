extends Node
## Update 171: Zwei Himmels-Ereignisse bekommen etwas zum Finden.
## Meteorit: neben dem Goldbaum liegt im Krater ein warmer, summender Sternstein. Er bleibt, bis ihn jemand holt. An der Schmiede wartet dann
##   Schmied Bruno. Aus jedem Stein (drei Stück) macht er den Sternenschliff besser: alle paar Schläge fliegt ein Stern aus dem Stamm.
## Sonnenfinsternis: im Wald rundherum gehen Knospen auf, fünf Arten, nur solange es dunkel ist. Gepflückte wachsen im Garten der Nacht (verb_tuer.gd).
## Der Host entscheidet. Stand: prog.him {p: [x, z] Krater oder [], s: 1 Stein dabei, n: Stufe 0..3, b: [Blumen-Arten]}

const GLB := "res://models/himmel.glb"
const JEDER := [0, 26, 19, 13]        # jeder so vielte Schlag ist ein Sternenschlag
const STARK := 2.5
const SICHT := 130.0
const FALL := 2.3                     # so lange fällt der Meteorit
const SHOW := 7.0
const BRUNO := Vector3(2.45, 0.0, 1.75)   # steht hinter dem Amboss, an der Station
const N_BLUMEN := 9
const BLUMEN := [["Mondkelch", "Er trinkt nur Mondlicht."], ["Schattenglocke", "Sie läutet, wenn keiner hinhört."], ["Sternrad", "Es dreht sich nach den Sternen."],
	["Laternenmohn", "Er hat sein eigenes Licht dabei."], ["Nachtsonne", "Sie hält sich für die echte Sonne."]]
const KLANG := [0.75, 0.84, 1.0, 1.125, 1.26]
const FARBE := [Color(0.7, 0.88, 1.0), Color(0.75, 0.62, 1.0), Color(1.0, 0.65, 0.8), Color(0.45, 0.95, 0.85), Color(1.0, 0.85, 0.45)]
const SPRUCH := ["Na so was, der summt ja! Den hau ich euch in die Äxte.", "Noch einer? Der hier singt sogar. Rein damit!", "Der dritte! Mehr passt in keine Axt der Welt."]
const TIPPS := [
	"Tipp: Schlägt ein Meteorit ein, liegt im Krater manchmal ein warmer Stein. Bring ihn in die Schmiede.",
	"Tipp: Bei einer Sonnenfinsternis gehen im Wald Blumen auf, die man sonst nie sieht. Pflück sie schnell!",
]

var main: Node
var d: Node                    # draussen.gd
var headless := DisplayServer.get_name() == "headless"
var krater: Node3D
var krater_p := Vector3.INF
var stein: Node3D
var licht_: OmniLight3D
var warten := 0.0              # der Krater erscheint erst nach dem Einschlag
var bruno := {}                # Figur an der Schmiede
var bruno_h: Node3D
var blase: Label3D
var amboss: Node3D             # Stein auf dem Amboss
var show_t := -1.0
var show_i := 0
var nieten: Array = []
var beete: Array = []          # Finsternis: {p, k, n: Knoten, weg}
var zahl := {}                 # Host: Schläge je Spieler
var takt := 0.0
var uhr := 0.0
var summ := 0.0
var war := ""


# ---------------------------------------------------------------- Stand

func daten() -> Dictionary:
	if typeof(main.prog.get("him")) != TYPE_DICTIONARY:
		main.prog["him"] = {}
	var h: Dictionary = main.prog.him
	for k in [["p", []], ["s", 0], ["n", 0], ["b", []]]:
		if not h.has(k[0]):
			h[k[0]] = k[1]
	return h


func _h(k: String, sonst):
	return main.prog.get("him", {}).get(k, sonst)


func stufe() -> int:
	return clampi(int(_h("n", 0)), 0, 3)


func liste() -> Array:
	return _h("b", [])


func krater_ort() -> Vector3:
	var p: Array = _h("p", [])
	return Vector3(float(p[0]), 0, float(p[1])) if p.size() == 2 else Vector3.INF


## Erst, wenn man sich im Spiel auskennt (so wie die verborgenen Orte)
func reif() -> bool:
	return float(main.prog.get("wn", {}).get("t", 0.0)) >= d.verborgen.AB_MIN * 60.0


# ---------------------------------------------------------------- Meteorit

## Ein freier Platz im Wald nah an p: hier wächst nie ein Baum, kein Weg, kein anderer Ort
func _frei(p: Vector3, r: float) -> bool:
	var z: int = main.zone_at(p)
	if z < 1 or z > int(main.unlocked_zone) or main._on_trail(p, r + 2.0) or d.frei_halten(p):
		return false
	var c := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in main.chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if main.t_pos[i].distance_to(Vector2(p.x, p.z)) < r + main.tree_r(i):
					return false
	return true


## Host, main._event_tick: wo schlägt es ein? Nur dann mit Stein, wenn keiner mehr offen ist
func einschlag(mp: Vector3) -> Vector3:
	if not reif() or stufe() + int(_h("s", 0)) >= 3 or krater_ort() != Vector3.INF:
		return mp
	for i in 90:
		var p := mp + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.5 * i)
		if _frei(p, 2.5):
			daten().p = [p.x, p.z]
			main.sync_prog.rpc(main.prog)
			return p
	return mp


## Der Goldbaum wächst neben dem Krater, nicht darauf
func goldbaum(mp: Vector3) -> Vector3:
	return mp + Vector3(7.0, 0, 0) if krater_ort() == mp else mp


func _krater_bauen(p: Vector3) -> void:
	_krater_weg()
	krater_p = p
	krater = Node3D.new()
	krater.name = "Sternkrater"
	main.add_child(krater)
	krater.global_position = p
	_teil("HKrater", krater)
	stein = Node3D.new()
	krater.add_child(stein)
	_teil("Sternstein", stein)
	licht_ = OmniLight3D.new()
	licht_.light_color = Color(1.0, 0.82, 0.5)
	licht_.omni_range = 7.0
	licht_.light_energy = 1.6
	licht_.position.y = 0.9
	licht_.distance_fade_enabled = true
	krater.add_child(licht_)
	if not d.grossmomente.laeuft():
		main.unterholz.stoff.set_shader_parameter("frei", Vector4(p.x, p.z, 2.3, 0))


func _krater_weg() -> void:
	if krater:
		krater.queue_free()
		krater = null
		krater_p = Vector3.INF
		if not d.grossmomente.laeuft():
			main.unterholz.stoff.set_shader_parameter("frei", Vector4.ZERO)


func _teil(mesh: String, eltern: Node3D, pos := Vector3.ZERO, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = 140.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(mi)
	return mi


# ---------------------------------------------------------------- Schmiede

func _st() -> Node3D:
	return main.station_nodes.get("schmiede")


func _amboss(h := 0.0) -> Vector3:
	return _st().global_transform * (main.schmiede2.P_AMBOSS + Vector3(0, h, 0))


func _bruno_da(ja: bool) -> void:
	if ja == not bruno.is_empty() or _st() == null:
		return
	if not ja:
		if not headless:
			main.chips(bruno.n.global_position + Vector3(0, 0.8, 0), Color(0.75, 0.7, 0.6), 14)
		bruno.n.queue_free()
		bruno = {}
		return
	bruno = preload("res://figuren.gd").bauen(main, _st(), "holz", BRUNO + Vector3(0, main.schmiede2.P_AMBOSS.y - 0.98, 0), PI, 5)
	bruno_h = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(main.schmiede2.GLB, "SchmiedeHammer")
	bruno_h.add_child(mi)
	mi.position = -mi.mesh.get_aabb().get_center()
	preload("res://figuren.gd").in_hand(bruno, "arm_r", bruno_h, Vector3(0, -0.05, -0.12))
	blase = main.funktionen.blase(bruno.n, 2.45)


func _nieten() -> void:
	if _st() == null or nieten.size() == stufe():
		return
	for i in range(nieten.size(), stufe()):  # leuchtende Sterne vorn am Amboss-Klotz, einer je Stein
		var n := _teil("SternNiete", _st(), main.schmiede2.P_AMBOSS + Vector3(-0.2 + 0.2 * i, -0.62, 0.36))
		nieten.append(n)


@rpc("any_peer", "call_local", "reliable")
func req(was: String, i: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var pl: Node3D = main._player(s)
	if pl == null:
		return
	var pp: Vector3 = main._flat(pl.global_position)
	match was:
		"heb":
			if krater_ort() == Vector3.INF or pp.distance_to(krater_ort()) > 5.0:
				return
			daten().p = []
			daten().s = 1
			main.sync_prog.rpc(main.prog)
			fx.rpc("heb", [main._pname(s)])
		"gib":
			if int(_h("s", 0)) != 1 or stufe() >= 3 or _st() == null or pp.distance_to(main._flat(_amboss())) > 6.0:
				return
			daten().s = 0
			daten().n = stufe() + 1
			main.sync_prog.rpc(main.prog)
			fx.rpc("gib", [stufe()])
		"blume":
			if i < 0 or i >= beete.size() or beete[i].weg or not auf() or pp.distance_to(beete[i].p) > 5.0:
				return
			var k: int = beete[i].k
			var neu: bool = not liste().any(func(v): return int(v) == k)
			if neu:
				daten().b.append(k)
			var m: float = d.verborgen.geld(6.0 if neu else 2.0)
			main.sync_prog.rpc(main.prog)
			main._send_team(0, "")
			fx.rpc("blume", [i, main._pname(s), main.fmt(m), neu, liste().size()])


@rpc("authority", "call_local", "reliable")
func fx(was: String, dat: Array) -> void:
	match was:
		"heb":
			if headless:
				return
			if stein and krater:
				main.play_sfx("funkeln", krater_p, 0.0, 0.9)
				main.chips(krater_p + Vector3(0, 0.6, 0), Color(1.0, 0.82, 0.45), 24)
			main.notify_local("%s trägt jetzt den Sternstein. Er ist warm und summt. In der Schmiede weiß bestimmt jemand Rat." % dat[0])
		"gib":
			show_t = 0.0
			show_i = clampi(int(dat[0]), 1, 3)
		"blume":
			var i := int(dat[0])
			if i < 0 or i >= beete.size():
				return
			beete[i].weg = true
			if headless:
				return
			var k: int = beete[i].k
			main.play_sfx("ping", beete[i].p, 0.0, KLANG[k])
			main.chips(beete[i].p + Vector3(0, 0.8, 0), FARBE[k], 20)
			if dat[3]:
				main.meld.gross(tr(BLUMEN[k][0]).to_upper(), "%s hat sie gepflückt. +%s Geld" % [dat[1], dat[2]], "Das ist Blume %d von 5. Sie wächst jetzt im Garten der Nacht in Zone 2." % int(dat[4]), FARBE[k], "hi_blume%d" % k, "")


# ---------------------------------------------------------------- Sternenschlag

## Host, main.req_chop
func schlag(s: int, idx: int, dmg: float) -> float:
	if stufe() <= 0:
		return dmg
	zahl[s] = int(zahl.get(s, 0)) + 1
	if int(zahl[s]) < JEDER[stufe()]:
		return dmg
	zahl[s] = 0
	stern_fx.rpc(s, idx)
	return dmg * STARK


@rpc("authority", "call_local", "unreliable")
func stern_fx(s: int, idx: int) -> void:
	var p: Node3D = main._player(s)
	if headless or p == null or idx < 0 or idx >= main.t_pos.size() or main.local_player == null or p.global_position.distance_to(main.local_player.global_position) > 45.0:
		return
	var o: Vector3 = main.tree_pos(idx)
	var aus: Vector3 = main._flat(p.global_position) - o
	aus = aus.normalized() if aus.length() > 0.1 else Vector3.BACK
	o += aus * (main.tree_r(idx) + 0.15) + Vector3(0, 1.3, 0)
	var n := _teil("SternFlug", main, Vector3.ZERO, 0.5)
	n.global_position = o
	var quer := aus.cross(Vector3.UP)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "global_position", o + quer * 1.6 + aus * 0.6 + Vector3(0, 5.5, 0), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "rotation:y", 9.0, 0.9)
	tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.35).set_delay(0.6)
	tw.chain().tween_callback(n.queue_free)
	main.chips(o, Color(1.0, 0.92, 0.55), 22)
	main.play_sfx("ping", o, 0.0, 1.5)
	main.play_sfx("funkeln", o, -4.0, 1.3)


# ---------------------------------------------------------------- Finsternis-Blumen

func auf() -> bool:
	return main.world_event == "finsternis" and main.welt2.finster_k() > 0.55


## Host: neun Knospen rund um einen Spieler, der draußen ist (sonst am Waldrand). Fehlende Arten zuerst.
func _saeen() -> void:
	if not reif():
		return
	var pls: Array = main.players_node.get_children().filter(func(p): return main.cave_of(p.global_position) < 0)
	if pls.is_empty():
		return
	var im_wald: Array = pls.filter(func(p): return main.zone_at(p.global_position) >= 1)
	var o: Vector3 = main._flat((im_wald if not im_wald.is_empty() else pls)[0].global_position)
	if im_wald.is_empty():
		o = main._polar(1, atan2(o.z - main.CENTER.z, o.x - main.CENTER.x), 0.3)
	var arten: Array = range(5).filter(func(k): return not liste().any(func(v): return int(v) == k))
	arten.shuffle()
	var a := []
	var w := randf() * TAU
	for i in 260:
		if a.size() >= N_BLUMEN:
			break
		var p := o + Vector3(cos(w + i * 2.4), 0, sin(w + i * 2.4)) * (6.0 + 0.13 * i)
		if _frei(p, 1.5) and a.all(func(b): return b[0].distance_to(p) > 4.0):
			a.append([p, arten[a.size()] if a.size() < mini(2, arten.size()) else randi() % 5])
	blumen_rpc.rpc(a)


@rpc("authority", "call_local", "reliable")
func blumen_rpc(a: Array) -> void:
	_abraeumen()
	for e in a:
		var b := {"p": e[0], "k": clampi(int(e[1]), 0, 4), "weg": e.size() > 2 and bool(e[2]), "n": null, "auf": 0.0}
		if not headless:
			var n := Node3D.new()
			main.add_child(n)
			n.global_position = b.p
			n.rotation.y = b.p.x
			_teil("FKnospe", n)
			_teil("FBlume%d" % b.k, n)
			var l := OmniLight3D.new()
			l.light_color = FARBE[b.k]
			l.omni_range = 3.2
			l.light_energy = 0.0
			l.position.y = 1.1
			l.distance_fade_enabled = true
			n.add_child(l)
			n.scale = Vector3.ONE * 0.01
			b.n = n
		beete.append(b)


## Host: wer mitten in der Finsternis dazukommt, sieht die Blumen auch
func an_neuen(id: int) -> void:
	if not beete.is_empty():
		blumen_rpc.rpc_id(id, beete.map(func(b): return [b.p, b.k, b.weg]))


func _abraeumen() -> void:
	for b in beete:
		if b.n:
			b.n.queue_free()
	beete = []


func _blumen_bild(delta: float) -> void:
	var fin: float = main.welt2.finster_k() if main.world_event == "finsternis" else 0.0
	for i in beete.size():
		var b: Dictionary = beete[i]
		if b.n == null:
			continue
		var war_: float = b.auf
		b.auf = move_toward(b.auf, 1.0 if fin > 0.55 and not b.weg else 0.0, delta * (0.8 + 0.06 * i))
		var da: float = 0.0 if b.weg else smoothstep(0.02, 0.3, fin)
		var n: Node3D = b.n
		n.scale = Vector3.ONE * maxf(0.01, lerpf(n.scale.x, da * 1.6, minf(1.0, delta * 4.0)))
		n.visible = n.scale.x > 0.03
		n.get_child(0).visible = b.auf < 0.35
		n.get_child(1).visible = b.auf >= 0.35
		n.get_child(1).scale = Vector3.ONE * lerpf(0.5, 1.0, smoothstep(0.35, 1.0, b.auf))
		n.get_child(2).light_energy = 1.7 * b.auf
		n.rotation.z = 0.05 * sin(uhr * 1.2 + i)
		if war_ < 0.35 and b.auf >= 0.35:
			main.play_sfx("ping", b.p, -4.0, KLANG[b.k])
			main.chips(b.p + Vector3(0, 1.2, 0), FARBE[b.k], 10)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	uhr += delta
	takt -= delta
	if main.world_event != war:
		war = main.world_event
		if war == "finsternis" and multiplayer.is_server():
			_saeen()
	if takt <= 0.0:
		takt = 0.4
		if war != "finsternis" and not beete.is_empty():
			_abraeumen()
		if headless or main.local_player == null:
			return
		_takt()
	if headless:
		return
	if krater:
		stein.position.y = 0.16 + 0.05 * sin(uhr * 2.0)
		stein.rotation.y = uhr * 0.5
		licht_.light_energy = 1.6 + 0.5 * sin(uhr * 4.0)
	if not beete.is_empty():
		_blumen_bild(delta)
	if show_t >= 0.0 or not bruno.is_empty():
		_bruno(delta)


func _takt() -> void:
	var lp: Vector3 = main._flat(main.local_player.global_position)
	var k := krater_ort()
	if k == Vector3.INF or lp.distance_to(k) > SICHT + 20.0:
		_krater_weg()
		if k == Vector3.INF:
			warten = 0.0
	elif krater == null and lp.distance_to(k) < SICHT:
		if main.world_event == "meteor" and warten < FALL:
			warten += 0.4
		else:
			_krater_bauen(k)
	if krater:
		summ -= 0.4
		if summ <= 0.0 and lp.distance_to(k) < 24.0:
			summ = 2.6
			main.play_sfx("z_summ", k, -2.0, 0.6)
	if _st():
		_nieten()
		var nah: bool = lp.distance_to(main._flat(_st().global_position)) < 60.0
		_bruno_da((show_t >= 0.0 or (int(_h("s", 0)) == 1 and nah)) and not main.schmiede2.aktiv())


## Bruno winkt, und wenn er den Stein hat, hämmert er ihn in die Äxte
func _bruno(delta: float) -> void:
	if bruno.is_empty():
		if show_t >= 0.0:
			show_t = show_t + delta if show_t < SHOW else -1.0
		return
	var ar: Node3D = bruno.arm_r
	var al: Node3D = bruno.arm_l
	if show_t < 0.0:
		ar.rotation = Vector3(0.5, 0, 0.1)
		al.rotation = Vector3(2.6 + 0.35 * sin(uhr * 7.0), 0, -0.3)
		blase.visible = true
		blase.text = "Was summt denn da bei euch? Zeigt mal her!"
		return
	var vor := show_t
	show_t += delta
	if amboss == null:
		amboss = _teil("Sternstein", main, Vector3.ZERO, 0.6)
		amboss.global_position = _amboss()
		blase.text = SPRUCH[show_i - 1]
		main.play_sfx("klack", _amboss())
	al.rotation = Vector3(0.7, 0, 0.2)
	var u := fposmod(show_t, 0.8) / 0.8
	ar.rotation = Vector3((lerpf(1.0, 2.7, smoothstep(0.0, 0.7, u)) if u < 0.7 else lerpf(2.7, 1.0, (u - 0.7) / 0.3)) if show_t < SHOW - 1.4 else 0.4, 0, 0)
	if int(vor / 0.8) != int(show_t / 0.8) and show_t < SHOW - 1.2:
		main.play_sfx("amboss", _amboss(), 0.0, 1.0 + 0.06 * show_t)
		main.play_sfx("ping", _amboss(), -6.0, 0.8 + 0.12 * show_t)
		main.chips(_amboss(0.15), Color(1.0, 0.85, 0.45), 18)
		amboss.scale = Vector3(0.6, 0.6 - 0.07 * show_t, 0.6)
	if vor < SHOW - 1.2 and show_t >= SHOW - 1.2:
		amboss.queue_free()
		amboss = null
		main.play_sfx("perfekt", _amboss())
		main.chips(_amboss(0.3), Color(1.0, 0.95, 0.6), 50)
		main.meld.gross("STERNENSCHLIFF %d" % show_i, "In euren Äxten steckt jetzt ein Stern.", "Jeder %d. Schlag trifft viel stärker." % int(JEDER[show_i]), main.meld.GOLD, "hi_stein", "")
		main.play_fanfare()
		blase.text = "Fertig! Und jetzt ab in den Wald damit."
	if show_t > SHOW + 2.5:
		show_t = -1.0
	elif amboss == null and show_t < SHOW - 1.2:
		show_t = SHOW - 1.2


# ---------------------------------------------------------------- [E] und Ziel-Karte

func target(_pos: Vector3) -> Array:
	if krater and d.schaut(krater_p + Vector3(0, 0.5, 0), 3.6, 0.75):
		return ["c3", self, "heb", 0]
	if int(_h("s", 0)) == 1 and show_t < 0.0 and _st() and d.schaut(_amboss(), 3.8, 0.7):
		return ["c3", self, "gib", 0]
	if auf():
		for i in beete.size():
			if not beete[i].weg and beete[i].auf > 0.8 and d.schaut(beete[i].p + Vector3(0, 1.1, 0), 3.4, 0.7):
				return ["c3", self, "blume", i]
	return []


func prompt(t: Array) -> String:
	return {"heb": "[E] Den warmen Stein aufheben", "gib": "[E] Den Sternstein auf den Amboss legen", "blume": "[E] Die Blume pflücken"}[t[2]]


func use(t: Array) -> void:
	req.rpc_id(1, t[2], int(t[3]))


## Für zielkarte.gd
func ziel() -> Dictionary:
	if int(_h("s", 0)) == 1 and _st():
		return {"titel": "Bring den Stein in die Schmiede", "text": "Er ist warm und summt. Leg ihn auf den Amboss.", "pos": _amboss()}
	if main.world_event == "meteor" and krater:
		return {"titel": "Schau in den Krater", "text": "Da summt etwas.", "pos": krater_p}
	if auf() and main.local_player:
		for b in beete:
			if not b.weg and b.p.distance_to(main.local_player.global_position) < 60.0:
				return {"titel": "Pflück die seltenen Blumen", "text": "Sie sind nur offen, solange es dunkel ist.", "pos": b.p}
	return {}


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := {"uz": main.unlocked_zone, "geld": main.money, "ev": main.world_event, "left": main.event_left, "ort": main.local_player.global_position if main.local_player else Vector3.ZERO}
	main.unlocked_zone = 8
	main.prog.erase("him")
	main.prog["wn"] = {"t": 0.0}
	var mp: Vector3 = main._polar(4, 1.0, 0.5)
	if einschlag(mp) != mp or krater_ort() != Vector3.INF:
		f.append("himmel stein zu früh")
	main.prog.wn = {"t": 99999.0}
	for i in 3:
		var p := einschlag(main._polar(3 + i, 1.0 + i, 0.5))
		if krater_ort() != p or not _frei(p, 2.5) or goldbaum(p).distance_to(p) < 5.0:
			f.append("himmel krater %d %s" % [i, p])
		if einschlag(mp) != mp:
			f.append("himmel zwei steine")
		if main.local_player == null:
			break
		main.local_player.global_position = krater_ort() + Vector3(1.0, 0.2, 0)
		req("gib", 0)
		req("heb", 0)
		if krater_ort() != Vector3.INF or int(daten().s) != 1 or ziel().is_empty():
			f.append("himmel heben %d" % i)
		main.local_player.global_position = _amboss() + Vector3(0.5, 0.0, 1.0)
		req("gib", 0)
		req("gib", 0)
		if stufe() != i + 1:
			f.append("himmel schmieden %d" % i)
	if main.local_player and (einschlag(mp) != mp or stufe() != 3):
		f.append("himmel vierter stein")
	zahl = {}
	var n := 0
	for i in 130:
		n += 1 if schlag(1, 0, 1.0) > 1.0 else 0
	if main.local_player and n != 10:
		f.append("himmel schlag %d" % n)
	# Finsternis
	if main.local_player:
		main.local_player.global_position = main._polar(3, 0.5, 0.5) + Vector3(0, 0.2, 0)
		main.world_event = "finsternis"
		main.event_left = float(main.EVENTS.finsternis.secs) * 0.5
		_saeen()
		if beete.size() < 6:
			f.append("himmel nur %d blumen" % beete.size())
		var arten := {}
		for i in beete.size():
			main.local_player.global_position = beete[i].p + Vector3(0.5, 0.2, 0)
			var g: float = main.money
			req("blume", i)
			req("blume", i)
			arten[beete[i].k] = true
			if main.money <= g:
				f.append("himmel blume %d" % i)
		if liste().size() != arten.size():
			f.append("himmel sammlung")
		main.event_left = 0.5
		if auf():
			f.append("himmel blumen bleiben offen")
	_abraeumen()
	show_t = -1.0
	main.prog.erase("him")
	main.unlocked_zone = alt.uz
	main.money = alt.geld
	main.world_event = alt.ev
	main.event_left = alt.left
	if main.local_player:
		main.local_player.global_position = alt.ort
	print("HIMMEL Fehler: ", f)
	return f


## --himmel: Kontrollbilder
func posen() -> void:
	var vor := func() -> void:
		main.unlocked_zone = 25
		main.cfg.filme = false
		main.prog["wn"] = {"t": 99999.0}
		main.open_overlay("")
		main.world_event = ""
		main.day_time = 0.45
		d.klima.force = "trocken"
	var stein_ := func() -> void:
		vor.call()
		main.prog["him"] = {}
		var p := einschlag(main._polar(4, 1.0, 0.5))
		main._pose(p + Vector3(1.2, 0, 4.4), p + Vector3(0, 0.4, 0), -0.32)
		main.zonen.sofort(p)
	var bruno_ := func(t: float, von: Vector3) -> void:
		vor.call()
		main.prog["him"] = {"p": [], "s": 1, "n": 2, "b": []}
		main._pose(_st().global_transform * von, _amboss(), -0.05)
		if t >= 0.0:
			fx("gib", [3])
			show_t = t
	var nah_ := func(i: int) -> void:  # von dort, wo kein Stamm davor steht
		var b: Vector3 = beete[i].p
		for w in 16:
			var v := Vector3(cos(w * 0.4), 0, sin(w * 0.4))
			if not main._tree_near(b + v * 3.2, 0.5) and not main._tree_near(b + v * 2.0, 0.3):
				main._pose(b + v * 3.2, b + Vector3(0, 1.1, 0), -0.1)
				return
	var blume_ := func() -> void:
		vor.call()
		main.prog["him"] = {}
		main.local_player.global_position = main._polar(5, 2.0, 0.5) + Vector3(0, 0.2, 0)
		main.world_event = "finsternis"
		war = "finsternis"
		main.event_left = float(main.EVENTS.finsternis.secs) * 0.56
		_saeen()
		nah_.call(1)
		main.zonen.sofort(beete[1].p)
	main.shot_posen.append(["hi_krater", stein_])
	main.shot_posen.append(["hi_bruno", bruno_.bind(-1.0, Vector3(1.9, 0.3, 4.9))])
	main.shot_posen.append(["hi_schmieden", bruno_.bind(1.0, Vector3(2.7, 0.3, 4.7))])
	main.shot_posen.append(["hi_blumen", blume_])
	main.shot_posen.append(["hi_blumen_b", func():
		main.event_left = float(main.EVENTS.finsternis.secs) * 0.55
		nah_.call(0)])
