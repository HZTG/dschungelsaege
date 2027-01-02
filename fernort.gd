extends "res://einfallort.gd"
## Runde 210 "Mehr zu entdecken": fünf Orte für die Strecken, auf denen am längsten nichts Neues kam. Grundlage für
##   Zone 12 fern_mammut.gd   Momo steckt in einem Eisblock: freihacken, dann pustet er euch über die Kronen
##   Zone 16 fern_popcorn.gd  Mais in den Vulkan werfen, dann regnet es Popcorn zum Fangen
##   Zone 19 fern_pilz.gd     ein Riesenpilz mit Schnupfen: kitzeln, dann niest er alle weg, und Lampen gehen an
##   Zone 20 fern_schafe.gd   vier Wolkenschafe ins Gehege treiben
##   Zone 21 fern_kranich.gd  zusammen einen Kranich falten: er fliegt los und zeigt einen geheimen Ort
## Update 214 dazu: Zone 1 fern_tilda.gd (Tilda Tausendfuß und ihre Stiefel), Zone 3 fern_streit.gd (zwei Bäume streiten), Zone 5 fern_netz.gd (Trampolin-Netz), Zone 6 fern_domino.gd (das große Domino)
## Runde 216 dazu: Zone 11 fern_axtbaum.gd (ein Baum mit einer Axt), Zone 14 fern_zeit.gd (falsche Zeitmaschine), Zone 15 fern_karla.gd (Riesin mit Strickzeug), Zone 17 fern_skelett.gd (Riesenskelett)
## Der Platz kommt wie bei einfallort.gd einmal vom Host (prog.fk_platz). Der Ort ist da, sobald die Zone offen ist, gebaut wird nur in der Nähe.
## Der Host entscheidet alles (req_tat -> tat). Bleibendes steht in prog.fern {art: {r: Runde, e: entdeckt, ...}}, jede Runde fängt es neu an.

const MODELLE216 := preload("res://modelle216.gd")
const SICHT := 130.0
const FUND := 10.0            # x Holzwert, einmal je Runde
const LOHN := 5.0             # x Holzwert, je Spieler einmal am Camp-Tag
const RUF_NACH := 90.0        # so lange ist in der Zone sonst nichts mehr zu finden, dann meldet sich Lumi
const RUF_SPAET := 600.0

var glb := "res://models/fernort.glb"  # die Orte aus Update 214 haben ihre eigene Datei
var art := ""
var eigen_bild := ""        # Bild für Karte und Entdecker-Wand, "" = sz_fern<Zone>
var name_da := ""             # so heißt er, sobald ihn jemand gefunden hat
var ruf := ""
var drin: Node3D              # alles Sichtbare, nur in der Nähe
var uhr := 1000.0          # nicht 0: wer dazukommt, rechnet Startzeiten zurück, und unter 0 hieße "läuft nicht"
var such_t := 0.0
var ruf_t := 0.0
var gerufen := 0              # in dieser Runde
var ms := {}                  # Host: Spieler -> letzter Griff (ms)
var _blase: Label3D
var _blase_t := 0.0


func _fern(a: String, zone: int, r: float, nm: String, satz: String) -> void:
	art = a
	wild = zone
	ab = zone
	radius = r
	name_da = nm
	titel = "?"
	ruf = satz


## Bild auf der Entdecker-Wand. Update 216: mehrere Orte teilen sich eine Zone, die haben eigene Namen (fern216.gd)
func bild_name() -> String:
	return eigen_bild if eigen_bild != "" else "sz_fern%d" % wild


func offen() -> bool:
	return alle or int(main.unlocked_zone) >= wild


## Steht der Ort heute im Wald? (fundplan.gd, nur die fern_*.gd)
func liegt_heute() -> bool:
	return alle or not str(get_script().resource_path).begins_with("res://fern_") or wartet() or main.fundplan.da("fern_" + art, wild, node.position)


## Angefangen und nur über mehrere Camp-Tage zu schaffen? Dann bleibt der Ort da, bis es fertig ist, sonst käme nie jemand ans Ende
func wartet() -> bool:
	return false


func bauen() -> void:
	node = Node3D.new()
	node.name = "Fern" + art.capitalize()
	main.add_child(node)
	fk.verstecken(self)


# ---------------------------------------------------------------- Kinder füllen das aus

func aufbau() -> void:
	pass


## jedes Bild, nur wenn gebaut
func bild(_delta: float) -> void:
	pass


## Host, jedes Bild
func host(_delta: float) -> void:
	pass


## Host: Spieler s hat [E] gedrückt
func tat(_s: int, _i: int) -> void:
	pass


## alle: etwas ist passiert (nur wenn gebaut)
func fx(_was: String, _d: Array) -> void:
	pass


# ---------------------------------------------------------------- Stand

func x(k: String) -> int:
	var d: Dictionary = main.prog.get("fern", {}).get(art, {})
	return int(d.get(k, 0)) if int(d.get("r", 0)) == int(main.season) else 0


## Host: merken und allen schicken
func merke(k: String, v: int) -> void:
	var f: Dictionary = main.prog.get_or_add("fern", {})
	if int(f.get(art, {}).get("r", 0)) != int(main.season):
		f[art] = {"r": int(main.season)}
	f[art][k] = v
	gemerkt.rpc(f[art])


## Nur dieser Ort: Momos Eis bekommt zu viert acht Hiebe je Sekunde, der ganze Stand wäre dafür viel zu groß
@rpc("authority", "call_remote", "reliable")
func gemerkt(d: Dictionary) -> void:
	main.prog.get_or_add("fern", {})[art] = d


func entdeckt() -> bool:
	return x("e") > 0


func leute(weit: float, um := Vector3.ZERO) -> Array:
	return main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(main._flat(wo(um))) < weit)


## Host: ein kleines Dankeschön, je Spieler einmal am Camp-Tag. Danach macht es weiter Spaß, gibt aber nichts mehr
func lohn(wer: Array, item: String, n: int, satz: String) -> void:
	for p in wer:
		var s: int = p.peer_id
		if not fk.heute_frei(s, "fern_" + art, 1):
			continue
		fk.heute_plus(s, "fern_" + art)
		var g: float = fk.preis(LOHN)
		main.money += g
		main._give(s, item, n)
		main._tell(s, "%s  +%s Geld%s" % [satz, main.fmt(g), ", %d %s" % [n, main.sache(item, n)]])


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if not ort_da() or main.local_player == null or not offen() or not liegt_heute():
		if drin:
			_abbau()
		return
	uhr += delta
	if multiplayer.is_server():
		such_t -= delta
		if such_t <= 0.0:
			such_t = 0.5
			_suchen()
		host(delta)
	titel = name_da if entdeckt() else "?"
	if headless:
		return
	var weit: float = main._flat(main.local_player.global_position).distance_to(node.position)
	if drin == null and weit < SICHT:
		drin = Node3D.new()
		node.add_child(drin)
		aufbau()
		main.unterholz.platz_da(node.position, radius)
	elif drin and weit > SICHT + 30.0:
		_abbau()
	if drin:
		if _blase_t > 0.0:
			_blase_t -= delta
			if _blase_t <= 0.0:
				_blase.visible = false
		bild(delta)
	_rufen(delta)


func _abbau() -> void:
	if drin == null:
		return
	drin.queue_free()
	drin = null
	_blase = null
	_blase_t = 0.0


## Host: wer zuerst davor steht, entdeckt den Ort fürs Team
func _suchen() -> void:
	if entdeckt():
		return
	var da := leute(radius + 5.0)
	if da.is_empty():
		return
	merke("e", 1)
	fk.erfahrung.geben(da[0].peer_id, "fund")
	var g: float = fk.preis(FUND)
	main.money += g
	main._send_team(0, "%s hat etwas entdeckt: %s! +%s Geld" % [da[0].player_name, name_da, main.fmt(g)])
	fund_fx.rpc()


@rpc("authority", "call_local", "reliable")
func fund_fx() -> void:
	if not headless:
		main.show_banner("ENTDECKT: " + tr(name_da).to_upper(), "Auf der Weltkarte [M] ist der Ort jetzt eingezeichnet.")
		main.play_fanfare()


## Ist in der Zone sonst alles gefunden, macht Lumi neugierig
func _rufen(delta: float) -> void:
	if gerufen == int(main.season) or entdeckt() or main.anfangs_ruhe():  # Lumi hat in den ersten zehn Minuten genug zu sagen
		return
	var pp: Vector3 = main.local_player.global_position
	if main.cave_of(pp) >= 0 or main.zone_at(pp) != wild:
		return
	ruf_t += delta
	var sp: Node = main.draussen.spaet
	var fertig: bool = sp.DINGE.keys().all(func(z): return z >= 200 or sp.zn(z) != wild or sp.entdeckt(z))
	if ruf_t < (RUF_NACH if fertig else RUF_SPAET) or fk.wegvogel.ziel != Vector3.INF:
		return
	gerufen = int(main.season)
	main.notify_local(tr(ruf))
	main.play_sfx("funkeln", null, -4.0)


# ---------------------------------------------------------------- Netz

func will(i := 0) -> void:
	req_tat.rpc_id(1, i)


@rpc("any_peer", "call_local", "reliable")
func req_tat(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or node == null or not node.visible or not offen() or not spieler_nah(s, radius + 5.0):
		return
	if Time.get_ticks_msec() - int(ms.get(s, -9999)) < 220:
		return
	ms[s] = Time.get_ticks_msec()
	tat(s, i)


func melde(was: String, d := []) -> void:
	fx_rpc.rpc(was, d)


@rpc("authority", "call_local", "reliable")
func fx_rpc(was: String, d: Array) -> void:
	if drin:
		fx(was, d)


# ---------------------------------------------------------------- Helfer

func fern(mesh: String, pos := Vector3.ZERO, eltern: Node3D = null, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = SICHT + 40.0
	if mi.mesh.get_aabb().size.length() * gr < 1.6:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
	(eltern if eltern else drin).add_child(mi)
	return mi


## Runde 216: dasselbe mit einem Netz aus modelle216.gd (im Code gebaut, keine Datei)
func bau(nm: String, pos := Vector3.ZERO, eltern: Node3D = null, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = MODELLE216.netz(nm)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = SICHT + 40.0
	if mi.mesh.get_aabb().size.length() * gr < 1.6:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
	(eltern if eltern else drin).add_child(mi)
	return mi


func gelenk(pos: Vector3, eltern: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(eltern if eltern else drin).add_child(n)
	return n


func saeule(r: float, h: float, pos := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	cs.shape = c
	cs.position = pos + Vector3(0, h * 0.5, 0)
	sb.add_child(cs)
	drin.add_child(sb)
	return sb


func sagen(text: String, pos: Vector3, sek := 3.5) -> void:
	if _blase == null:
		_blase = fk.blase(drin, 0.0)
		_blase.visibility_range_end = 34.0
	_blase.text = text
	_blase.position = pos
	_blase.visible = true
	_blase_t = sek


func ton(nm: String, pos := Vector3.ZERO, laut := 0.0, hoch := 1.0) -> void:
	main.play_sfx(nm, wo(pos), laut, hoch)


func spaeter(sek: float, f: Callable) -> void:
	var d := drin
	get_tree().create_timer(sek).timeout.connect(func():
		if is_instance_valid(d) and d == drin:
			f.call())


## Der nächste Spieler (lokal), INF = keiner nah
func naechster(weit := 16.0) -> Vector3:
	var best := Vector3.INF
	for p in main.players_node.get_children():
		var ab_: float = main._flat(p.global_position).distance_to(node.position)
		if ab_ < weit:
			weit = ab_
			best = node.global_transform.affine_inverse() * p.global_position
	return best


func ich_hier() -> Vector3:
	return node.global_transform.affine_inverse() * main.local_player.global_position


## Den eigenen Spieler wegwerfen (jeder Rechner nur sich selbst)
func hopp(hoch: float, schub := Vector3.ZERO) -> void:
	var lp = main.local_player
	if lp.ride_t >= 0.0:
		return
	lp.velocity.y = hoch
	lp.push = node.global_basis * schub
	lp.shake(0.15)


func pop(n: Node3D, stark := 0.25, sek := 0.5) -> void:
	var g: Vector3 = n.get_meta("g", n.scale)
	n.set_meta("g", g)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", g * Vector3(1.0 + stark, 1.0 - stark, 1.0 + stark), 0.08)
	tw.tween_property(n, "scale", g, sek).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- Prüfen

## Kinder: spielt den Ablauf mit den echten Host-Funktionen durch
func probe() -> Array:
	return []


func selbsttest() -> Array:
	var f := []
	var o := suche(wild, radius)
	if o.is_empty() or main.zone_at(o.p) != wild and eigen_bild == "":
		return ["%s hat keinen Platz" % art]
	if main.icon_tex(bild_name()) == null:
		f.append("%s ohne Bild" % art)
	var alt := [node.position, node.rotation.y, node.visible, main.money, main.prog.get("fern", {}).duplicate(true), main.prog.get("tag_limit"), main.inv.duplicate(true), main.local_player.global_position, main.unlocked_zone]
	main.unlocked_zone = main.MAX_ZONE
	main.prog.erase("fern")
	main.prog.erase("tag_limit")
	node.position = o.p
	node.rotation.y = o.ry
	node.visible = true
	main.local_player.global_position = wo(Vector3(0, 0.2, -radius))
	if drin:
		_abbau()
	drin = Node3D.new()
	node.add_child(drin)
	aufbau()
	bild(0.1)
	_suchen()
	if not entdeckt():
		f.append("%s nicht entdeckt" % art)
	f.append_array(probe())
	bild(0.1)
	_abbau()
	node.position = alt[0]
	node.rotation.y = alt[1]
	node.visible = alt[2]
	main.money = alt[3]
	main.prog["fern"] = alt[4]
	main.prog.erase("tag_limit")
	if alt[5] != null:
		main.prog["tag_limit"] = alt[5]
	main.inv = alt[6]
	main.local_player.global_position = alt[7]
	main.unlocked_zone = alt[8]
	print("FERNORT %s Zone %d %s Bäume weg %d Fehler: %s" % [art, wild, o.p, o.baeume, f])
	return f


## --spass=fern_mammut: Kontrollbilder. [Name, Kamera, Ziel, Tageszeit, vorher tun]
func bilder() -> Array:
	return []


func posen() -> void:
	fk.kapitel.set_process(false)   # sonst feiert jedes Bild erst ein Kapitel
	for b in bilder():
		main.shot_posen.append([b[0], func():
			main.unlocked_zone = maxi(main.unlocked_zone, wild)
			main.day_time = b[3]
			main.world_event = ""
			main.draussen.klima.force = "trocken"
			main._pose(wo(b[1]), wo(b[2]), 0.0)
			for k in 200:
				if node.visible:
					break
				await get_tree().process_frame
			main._pose(wo(b[1]), wo(b[2]), 0.0)
			main.zonen.sofort(node.position)
			await get_tree().create_timer(2.0).timeout
			main.meld.set_process(false)
			if main.meld.karte:
				main.meld.karte.visible = false
			if b[4].is_valid():
				await b[4].call()
			main._pose(wo(b[1]), wo(b[2]), b[5] if b.size() > 5 else 0.0)])
