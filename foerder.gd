extends Node
## Update 93 "Fließbänder & Lager" (Adrian: "Fließbänder zwischen den Häusern bauen und lagern, von den Wegen aus,
## die Helfer legen das auf die Bänder, mit Schubkarren"):
## - Im Bau-Modus [B] gibt es das Fließband: Anfang klicken, Ende klicken, weiterklicken zieht das Band weiter.
##   Bänder gehen im Camp und draussen entlang der Trampelpfade (in offenen Zonen).
## - Stämme laufen sichtbar über die Bänder. Am Ende: nächstes Band -> weiter, Sägemühle -> verkauft,
##   Holzlager / Lagerhalle -> eingelagert, sonst plumpst der Stamm auf den Boden (nichts geht verloren).
## - Einwurf-Trichter am Bandanfang: Lauf mit vollem Rucksack hin, alles rutscht aufs Band. Schubkarren kippst du dort aus.
## - Lagerhalle: +120 Platz im Holzlager, man sieht die Stapel wachsen.
## - Helfer schieben ihr Holz mit grünen Schubkarren zum nächsten Trichter (wenn einer in der Nähe ist).
## Host simuliert alles, Clients bekommen 4x pro Sekunde die Stamm-Positionen und laufen dazwischen weiter.

var main: Node
var headless := false
const GLB := "res://models/foerder.glb"  # art/foerder.py

const V := 2.2              # Meter pro Sekunde
const ABSTAND := 0.75       # Abstand zwischen Stämmen auf dem Band
const SEG := 2.0            # ein Bandstück ist 2 m lang
const MAX_LEN := 40.0
const HOEHE := 0.74         # Oberkante Band
const ANDOCK := 1.3         # so nah müssen Bandende und nächster Bandanfang sein
const MUEHLE_R := 7.5
const LAGER_R := 5.0
const TRICHTER_R := 2.6
const TRICHTER_MAX := 80
const LAGER_PLUS := 4       # Lagerhalle zählt wie 4 Holzlager (= 120 Stämme)
const WEG_BREIT := 7.0      # so weit neben einem Trampelpfad darf gebaut werden

var baender := {}           # id -> {a, b, len, dir, items: [[t, zone, wert]], node, vis: [MeshInstance3D], ts}
var next_id := 1
var trichter_q := {}        # Host: Bauteil-ID -> [[zone, wert], ...]
var band_mat: StandardMaterial3D
var start := Vector3.INF    # lokal: Bau-Modus, angeklickter Bandanfang
var preview: Node3D
var sync_acc := 0.0
var geld_acc := 0.0
var geld_pos := Vector3.ZERO
var einwurf_acc := 0.0
var _typ_cache := {}


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


## Index eines Bauteils in main.PIECES nach Namen (Fließband, Einwurf-Trichter, Lagerhalle)
func typ(name: String) -> int:
	if not _typ_cache.has(name):
		_typ_cache[name] = -1
		for i in main.PIECES.size():
			if main.PIECES[i].name == name:
				_typ_cache[name] = i
	return _typ_cache[name]


func band_t() -> int:
	return typ("Fließband")


func trichter_t() -> int:
	return typ("Einwurf-Trichter")


func lager_t() -> int:
	return typ("Lagerhalle")


# ================================================================ Bauteile (Trichter, Lagerhalle)

## aus main._build_piece: Modell + Kollision + (Lagerhalle) sichtbare Stapel wie beim Holzlager
func piece(type: int, n: Node3D, collide: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, str(main.PIECES[type].m))
	n.add_child(mi)
	if type == band_t():
		return
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		if type == lager_t():
			bx.size = Vector3(6.0, 0.3, 4.0)
			cs.position.y = 0.15
		else:
			bx.size = Vector3(1.6, 1.4, 1.6)
			cs.position.y = 0.7
		cs.shape = bx
		sb.add_child(cs)
		n.add_child(sb)
	if type == lager_t():
		var logs := Node3D.new()
		logs.name = "rack_logs"
		logs.scale = Vector3.ONE * 1.25
		logs.position = Vector3(0, 0.2, -0.2)
		n.add_child(logs)
		var lb := Label3D.new()
		lb.name = "rack_lbl"
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 44
		lb.outline_size = 10
		lb.position = Vector3(0, 4.9, 0)
		n.add_child(lb)


## Darf ein Fließband-Teil / Trichter hier stehen, obwohl es ausserhalb der Basis ist? (Trampelpfade)
func draussen_ok(type: int, p: Vector3) -> bool:
	if type != band_t() and type != trichter_t():
		return false
	return main._on_trail(p, WEG_BREIT) and main.zone_at(p) <= main.unlocked_zone


# ================================================================ Bänder bauen

func band_kosten(a: Vector3, b: Vector3) -> int:
	return maxi(1, ceili(main._flat(a).distance_to(main._flat(b)) / SEG))


## "" = ok, sonst der Grund
func band_pruefen(a: Vector3, b: Vector3) -> String:
	a = main._flat(a)
	b = main._flat(b)
	var len := a.distance_to(b)
	if not is_finite(len) or len < 1.5:
		return "Zieh das Band länger"
	if len > MAX_LEN:
		return "Höchstens %d m am Stück (klick zwischendurch)" % int(MAX_LEN)
	if baender.size() >= 400:
		return "Maximal 400 Bänder"
	var r: float = main.BASE_LEVELS[main.base_level - 1].radius
	var n := ceili(len / 1.0)
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		if main._dist_c(q) > r and not (main._on_trail(q, WEG_BREIT) and main.zone_at(q) <= main.unlocked_zone):
			return "Nur im Camp oder an den Waldwegen"
		if main._tree_near(q, 0.45):
			return "Da steht ein Baum im Weg"
		for k in main.station_pos:
			if main._flat(main.station_pos[k]).distance_to(q) < 2.8:
				return "Mitten durch ein Gebäude geht nicht"
	if main.wood_store < band_kosten(a, b):
		return "Zu wenig Holz im Lager (%d Holz)" % band_kosten(a, b)
	return ""


## Bandende rastet an Bandanfängen/-enden in der Nähe ein, damit Ketten sauber verbunden sind
func einrasten(p: Vector3) -> Vector3:
	var best := p
	var bd := 1.6
	for id in baender:
		for q in [baender[id].a, baender[id].b]:
			var d: float = main._flat(q).distance_to(main._flat(p))
			if d < bd:
				bd = d
				best = main._flat(q)
	return best


@rpc("any_peer", "call_local", "reliable")
func req_band(a: Vector3, b: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var why := band_pruefen(a, b)
	if why != "":
		main._tell(s, why)
		return
	main.wood_store -= band_kosten(a, b)
	var id := next_id
	next_id += 1
	band_neu.rpc(id, main._flat(a), main._flat(b))
	_speichern()
	main._send_team(0, "")


@rpc("any_peer", "call_local", "reliable")
func req_band_weg(id: int) -> void:
	if not multiplayer.is_server() or not baender.has(id):
		return
	var bd: Dictionary = baender[id]
	main.wood_store += band_kosten(bd.a, bd.b)
	for it in bd.items:  # Stämme fallen runter, nichts geht verloren
		main._server_spawn_drop(bd.a + bd.dir * float(it[0]), "holz", float(it[2]), int(it[1]))
	band_weg.rpc(id)
	_speichern()
	main._send_team(0, "")


func _speichern() -> void:
	var out := []
	for id in baender:
		var bd: Dictionary = baender[id]
		out.append([id, snappedf(bd.a.x, 0.01), snappedf(bd.a.z, 0.01), snappedf(bd.b.x, 0.01), snappedf(bd.b.z, 0.01)])
	main.prog["baender"] = out


@rpc("authority", "call_local", "reliable")
func band_neu(id: int, a: Vector3, b: Vector3) -> void:
	if baender.has(id):
		return
	var len := a.distance_to(b)
	var dir := (b - a) / maxf(len, 0.001)
	var bd := {"a": a, "b": b, "len": len, "dir": dir, "items": [], "node": null, "vis": [], "ts": PackedFloat32Array()}
	baender[id] = bd
	next_id = maxi(next_id, id + 1)
	if headless:
		return
	var root := Node3D.new()
	main.add_child(root)
	root.global_transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), a)  # lokal +Z zeigt von a nach b
	var n := maxi(1, int(round(len / SEG)))
	var stueck: float = len / n
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, "BandStueck")
		mi.position = Vector3(0, 0, (i + 0.5) * stueck)
		mi.scale = Vector3(1, 1, stueck / SEG)
		root.add_child(mi)
	var belt := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.86, 0.04, len)
	belt.mesh = bm
	belt.material_override = _band_mat(len)
	belt.position = Vector3(0, HOEHE - 0.02, len * 0.5)
	root.add_child(belt)
	var sb := StaticBody3D.new()
	sb.set_meta("band_id", id)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.0, 0.8, len)
	cs.shape = bx
	cs.position = Vector3(0, 0.4, len * 0.5)
	sb.add_child(cs)
	root.add_child(sb)
	bd.node = root
	main.play_sfx("hammer", (a + b) * 0.5, -7.0, 0.9)
	main.chips((a + b) * 0.5 + Vector3(0, 0.8, 0), Color(0.75, 0.55, 0.3), 14)


## Das Band selbst: dunkler Gummi mit hellen Querrillen, die Rillen laufen (uv-Verschiebung in _process)
func _band_mat(_len: float) -> StandardMaterial3D:
	if band_mat == null:
		var img := Image.create(8, 32, false, Image.FORMAT_RGB8)
		for y in 32:
			for x in 8:
				var c := Color(0.16, 0.15, 0.14) if y % 8 < 6 else Color(0.32, 0.3, 0.27)
				img.set_pixel(x, y, c)
		var tex := ImageTexture.create_from_image(img)
		band_mat = StandardMaterial3D.new()
		band_mat.albedo_texture = tex
		band_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		band_mat.uv1_triplanar = true
		band_mat.uv1_world_triplanar = false
		band_mat.uv1_scale = Vector3(1, 1, 1)
		band_mat.roughness = 0.9
	return band_mat


@rpc("authority", "call_local", "reliable")
func band_weg(id: int) -> void:
	if not baender.has(id):
		return
	var bd: Dictionary = baender[id]
	baender.erase(id)
	if bd.node:
		main.chips((bd.a + bd.b) * 0.5 + Vector3(0, 0.8, 0), Color(0.75, 0.55, 0.3), 14)
		main.play_sfx("knack", (bd.a + bd.b) * 0.5, 2.0, 0.8)
		bd.node.queue_free()
	for v in bd.vis:
		v.queue_free()


# ================================================================ Bau-Modus (lokal, aus main._build_tick / _build_input)

func ist_band(type: int) -> bool:
	return type == band_t()


## gibt den Grund zurück, warum hier nicht gebaut werden kann ("" = ok) und zeigt die Vorschau
func bau_tick(p: Vector3) -> String:
	if start == Vector3.INF:
		_preview_zeigen(Vector3.INF, Vector3.INF, true)
		var r: float = main.BASE_LEVELS[main.base_level - 1].radius
		if main._dist_c(p) > r and not draussen_ok(band_t(), p):
			return "Nur im Camp oder an den Waldwegen"
		return ""
	var e := einrasten(p)
	var why := band_pruefen(start, e)
	_preview_zeigen(start, e, why == "")
	return why


func bau_klick(p: Vector3) -> void:
	var e := einrasten(p)
	if start == Vector3.INF:
		start = e
		main.notify_local("Fließband: jetzt das Ende anklicken. Rechtsklick bricht ab.")
		main.play_sfx("hammer", e, -11.0, 1.2)
		return
	req_band.rpc_id(1, start, e)
	main.local_player.hammer_t = 0.35
	main.play_sfx("hammer", e, -7.0, randf_range(0.9, 1.1))
	start = e  # gleich weiterziehen


func bau_abbruch() -> bool:
	if start == Vector3.INF:
		return false
	start = Vector3.INF
	_preview_zeigen(Vector3.INF, Vector3.INF, true)
	return true


func bau_ende() -> void:
	start = Vector3.INF
	_preview_zeigen(Vector3.INF, Vector3.INF, true)


func _preview_zeigen(a: Vector3, b: Vector3, ok: bool) -> void:
	if a == Vector3.INF:
		if preview:
			preview.queue_free()
			preview = null
		return
	if preview == null:
		preview = Node3D.new()
		main.add_child(preview)
		var mi := MeshInstance3D.new()
		mi.name = "Strich"
		mi.mesh = BoxMesh.new()
		preview.add_child(mi)
		var lb := Label3D.new()
		lb.name = "Info"
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 48
		lb.outline_size = 10
		lb.no_depth_test = true
		preview.add_child(lb)
	var len: float = a.distance_to(b)
	var dir := (b - a) / maxf(len, 0.001)
	var mi: MeshInstance3D = preview.get_node("Strich")
	(mi.mesh as BoxMesh).size = Vector3(0.9, 0.12, maxf(len, 0.1))
	mi.material_override = main._ghost_mat(ok)
	if len > 0.05:
		preview.global_transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), a + Vector3(0, HOEHE, 0))
	else:
		preview.global_position = a + Vector3(0, HOEHE, 0)
	mi.position = Vector3(0, 0, len * 0.5)
	var lb: Label3D = preview.get_node("Info")
	lb.position = Vector3(0, 1.2, len * 0.5)
	lb.text = "%d m  ·  %d Holz" % [int(round(len)), band_kosten(a, b)]


# ================================================================ Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_tick(delta)
	if headless:
		return
	if band_mat:
		band_mat.uv1_offset.z -= delta * V / 4.0  # Rillen laufen mit (triplanar: 1 Textur = 4 m)
	_zeigen(delta)
	if not main.build_mode and start != Vector3.INF:
		bau_ende()
	_einwurf_lokal(delta)


func _host_tick(delta: float) -> void:
	_trichter_fuellen()
	for id in baender:
		_band_laufen(id, delta)
	sync_acc -= delta
	if sync_acc <= 0.0:
		sync_acc = 0.25
		_senden()
		if geld_acc > 0.0 and randf() < 0.3:  # Geld vom Band ab und zu als fliegende Zahl zeigen
			band_geld.rpc(geld_pos, geld_acc)
			geld_acc = 0.0


func _band_laufen(id: int, delta: float) -> void:
	var bd: Dictionary = baender[id]
	var items: Array = bd.items
	if items.is_empty():
		return
	var grenze: float = bd.len
	for i in items.size():  # items[0] ist der vorderste
		var it: Array = items[i]
		it[0] = minf(float(it[0]) + V * delta, grenze)
		grenze = float(it[0]) - ABSTAND
	var kopf: Array = items[0]
	if float(kopf[0]) >= bd.len - 0.01 and _abgeben(id, kopf):
		items.pop_front()


## Vorderster Stamm ist am Ende angekommen: wohin damit? true = weg vom Band
func _abgeben(id: int, it: Array) -> bool:
	var bd: Dictionary = baender[id]
	var e: Vector3 = bd.b
	for oid in baender:  # nächstes Band, dessen Anfang hier liegt
		if oid == id:
			continue
		var ob: Dictionary = baender[oid]
		if main._flat(ob.a).distance_to(e) < ANDOCK:
			if ob.items.is_empty() or float(ob.items[ob.items.size() - 1][0]) > ABSTAND:
				ob.items.append([0.0, it[1], it[2]])
				return true
			return false  # nächstes Band ist voll: warten
	if main._flat(main.station_pos.muehle).distance_to(e) < MUEHLE_R:
		var got: float = main.holzhof.ankunft(1, 1, float(it[2]) * main.market_f(int(it[1])) * main.sell_mult(1), "band", e)  # Update 105
		print("MP foerder.gd:414 ", main.money)
		main.money += got
		main._stat(1, "geld", got)
		main.prog_event("holz", 1.0)
		geld_acc += got
		geld_pos = e
		return true
	if _lager_nah(e):
		if main.wood_store < main.wood_cap():
			main.wood_store += 1
			main._fill_racks()
			lager_fx.rpc(e)
			return true
		return false  # Lager voll: Band staut sich
	main._server_spawn_drop(e + bd.dir * 0.9, "holz", float(it[2]), int(it[1]))  # plumpst runter
	return true


func _lager_nah(e: Vector3) -> bool:
	if main.station_pos.has("truhe") and main._flat(main.station_pos.truhe).distance_to(e) < LAGER_R:
		return true
	for pid in main.pieces:
		var t: int = int(main.pieces[pid].type)
		if (t == main.RACK_T or t == main.BIG_RACK_T or t == lager_t()) and main._flat(main.pieces[pid].pos).distance_to(e) < LAGER_R + (1.5 if t == lager_t() else 0.0):
			return true
	return false


## Trichter-Inhalt rutscht auf das Band, dessen Anfang am Trichter liegt
func _trichter_fuellen() -> void:
	for pid in trichter_q.keys():
		if not main.pieces.has(pid):
			trichter_q.erase(pid)
			continue
		var q: Array = trichter_q[pid]
		if q.is_empty():
			continue
		var bid := band_am_trichter(pid)
		if bid < 0:
			continue
		var bd: Dictionary = baender[bid]
		if bd.items.is_empty() or float(bd.items[bd.items.size() - 1][0]) > ABSTAND:
			var l: Array = q.pop_front()
			bd.items.append([0.0, l[0], l[1]])


func band_am_trichter(pid: int) -> int:
	var tp: Vector3 = main._flat(main.pieces[pid].pos)
	var best := -1
	var bd := TRICHTER_R
	for id in baender:
		var d: float = main._flat(baender[id].a).distance_to(tp)
		if d < bd:
			bd = d
			best = id
	return best


## Nächster Trichter mit Band (für Spieler, Schubkarren, Helfer). -1 = keiner
func trichter_bei(pos: Vector3, r: float) -> int:
	var best := -1
	var bd := r
	for pid in main.pieces:
		if int(main.pieces[pid].type) != trichter_t():
			continue
		var d: float = main._flat(main.pieces[pid].pos).distance_to(main._flat(pos))
		if d < bd and band_am_trichter(pid) >= 0:
			bd = d
			best = pid
	return best


## Host: Stämme in einen Trichter legen (Spieler-Rucksack, Schubkarre, Helfer). Gibt zurück, wie viele reinpassten
func einfuellen(pid: int, lst: Array) -> int:
	var q: Array = trichter_q.get(pid, [])
	var n := 0
	for l in lst:
		if q.size() >= TRICHTER_MAX:
			break
		q.append([int(l[0]), float(l[1])])
		n += 1
	trichter_q[pid] = q
	if n > 0:
		trichter_fx.rpc(main.pieces[pid].pos, n)
	return n


@rpc("any_peer", "call_local", "reliable")
func req_einwurf(pid: int) -> void:
	if not multiplayer.is_server() or not main.pieces.has(pid):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main._flat(main.pieces[pid].pos)) > 4.0:
		return
	var lst: Array = main.carry_list.get(s, [])
	if lst.is_empty():
		return
	var n := einfuellen(pid, lst)
	main._set_carry_list(s, lst.slice(n))
	main._stat(s, "holz", n)
	main._role_xp(s, "traeger", float(n))


func _einwurf_lokal(delta: float) -> void:
	einwurf_acc -= delta
	if einwurf_acc > 0.0:
		return
	einwurf_acc = 0.6
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp) or int(main.carry.get(main._my_id(), 0)) <= 0:
		return
	var pid := trichter_bei(lp.global_position, 3.0)
	if pid >= 0:
		req_einwurf.rpc_id(1, pid)


@rpc("authority", "call_local", "reliable")
func trichter_fx(pos: Vector3, n: int) -> void:
	if headless:
		return
	for i in mini(n, 6):
		main.get_tree().create_timer(i * 0.08).timeout.connect(func(): main._clack(pos + Vector3(0, 2.0, 0), 0.5))
	main.chips(pos + Vector3(0, 2.3, 0), Color(0.75, 0.55, 0.3), 10)


@rpc("authority", "call_local", "reliable")
func lager_fx(pos: Vector3) -> void:
	if headless or main.local_player == null or main.local_player.global_position.distance_to(pos) > 40.0:
		return
	main._clack(pos, 0.5)


@rpc("authority", "call_local", "reliable")
func band_geld(pos: Vector3, got: float) -> void:
	if headless:
		return
	main.float_text(pos + Vector3(0, 2.0, 0), "+" + main.fmt(got), Color(1, 0.85, 0.3), 56)
	main.play_sfx("coin", pos, -8.0, randf_range(1.1, 1.4))


# ================================================================ Sync und Anzeige

func _senden() -> void:
	var ids := PackedInt32Array()
	var ns := PackedInt32Array()
	var ts := PackedFloat32Array()
	var zs := PackedByteArray()
	for id in baender:
		var items: Array = baender[id].items
		ids.append(id)
		ns.append(items.size())
		for it in items:
			ts.append(float(it[0]))
			zs.append(clampi(int(it[1]), 0, 255))
	band_stand.rpc(ids, ns, ts, zs)


@rpc("authority", "call_local", "unreliable")
func band_stand(ids: PackedInt32Array, ns: PackedInt32Array, ts: PackedFloat32Array, zs: PackedByteArray) -> void:
	if multiplayer.is_server() and multiplayer.has_multiplayer_peer():
		return  # der Host zeigt seine eigenen Daten direkt
	var k := 0
	for i in ids.size():
		var id := ids[i]
		var n := ns[i]
		if not baender.has(id):
			k += n
			continue
		var items := []
		for j in n:
			if k + j < ts.size():
				items.append([ts[k + j], zs[k + j], 0.0])
		k += n
		baender[id].items = items


func _zeigen(delta: float) -> void:
	var lp = main.local_player
	var pp: Vector3 = lp.global_position if lp and is_instance_valid(lp) else Vector3.ZERO
	var host: bool = multiplayer.has_multiplayer_peer() and multiplayer.is_server()
	for id in baender:
		var bd: Dictionary = baender[id]
		var items: Array = bd.items
		if not host:  # Clients laufen zwischen den Updates selbst weiter
			var grenze: float = bd.len
			for it in items:
				it[0] = minf(float(it[0]) + V * delta, grenze)
				grenze = float(it[0]) - ABSTAND
		var nah: bool = pp.distance_to(bd.a) < 90.0 or pp.distance_to(bd.b) < 90.0
		var vis: Array = bd.vis
		var want: int = items.size() if nah else 0
		while vis.size() < want:
			var mi := MeshInstance3D.new()
			mi.mesh = main.log_mesh
			mi.scale = Vector3(0.85, 0.5, 0.85)
			main.add_child(mi)
			vis.append(mi)
		while vis.size() > want:
			vis.pop_back().queue_free()
		var quer := Basis(Vector3.UP, atan2(bd.dir.x, bd.dir.z)) * Basis(Vector3(0, 0, 1), PI / 2)  # Stamm liegt quer
		for j in want:
			var it: Array = items[j]
			var mi: MeshInstance3D = vis[j]
			var z := int(it[1])
			if mi.get_meta("z", -1) != z:
				mi.set_meta("z", z)
				mi.material_override = main.log_mat_z(z if z > 0 else 1)
			var roll := float(it[0]) / 0.2
			mi.global_transform = Transform3D(quer * Basis(Vector3.UP, roll), bd.a + bd.dir * float(it[0]) + Vector3(0, HOEHE + 0.2, 0))


# ================================================================ Helfer (aus main._workers_tick)

## Wohin bringt ein Helfer sein Holz? Trichter, wenn einer näher ist als das eigentliche Ziel
func helfer_ziel(von: Vector3, ziel: Vector3) -> int:
	var pid := trichter_bei(von, 70.0)
	if pid < 0:
		return -1
	if main._flat(main.pieces[pid].pos).distance_to(main._flat(von)) > main._flat(ziel).distance_to(main._flat(von)) + 8.0:
		return -1
	return pid


func trichter_pos(pid: int) -> Vector3:
	return main._flat(main.pieces[pid].pos) + Vector3(0, 0, 1.8).rotated(Vector3.UP, float(main.pieces[pid].rot)) if main.pieces.has(pid) else Vector3.ZERO


# ================================================================ Host-Start und neue Mitspieler

func start_host() -> void:
	for d in main.prog.get("baender", []):
		if typeof(d) == TYPE_ARRAY and d.size() >= 5:
			band_neu.rpc(int(d[0]), Vector3(float(d[1]), 0, float(d[2])), Vector3(float(d[3]), 0, float(d[4])))


func sync_neu(id: int) -> void:
	for bid in baender:
		band_neu.rpc_id(id, bid, baender[bid].a, baender[bid].b)
