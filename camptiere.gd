extends Node
## Update 159 Tiere, die im Camp wohnen:
## - Gans Gerda mit Kochtopf-Helm bewacht das Holzlager: patrouilliert, salutiert, schreit Affen an. [E] Meldung machen.
##   Morgens fliegt sie manchmal mit einem verlorenen Ding im Schnabel zu einer Hütte und legt es auf den Weg zur Tür. Der Besitzer hebt es auf.
## - Tapir Tupfi steckt im Wald (Zone 2) unter einem Stamm. Dreimal [E] hebt den Stamm, dann zieht er zu Opas Garten.
## - Schildkröte Moosi trägt einen Garten auf dem Panzer und läuft langsam die Nordstraße auf und ab.
##   Jeder darf einmal am Tag gießen: Keime, Blumen, Bäumchen, Früchte (und ein Schneckenhaus mit rotem Dach). Reife Früchte darf man pflücken.
## Wege hängen an der Tageszeit, darum läuft jedes Tier auf jedem Rechner gleich. Nichts davon ist gefährlich.
## Daten: main.prog.tapir {frei, n}, main.prog.moosi {n: so oft gegossen}, main.prog.gansfund {tag, nm: wem es gehört, was: Item, da: liegt noch da}

const WEG_DA := ["HONK! HONK! Weg da!", "HONK! Hier kommt kein Affe rein!", "HONK! Ich habe dich genau gesehen!", "HONK! Geh nach Hause und zähl Bananen!"]
const WER_DA := ["HONK! Halt, wer da? Ach, du bist es.", "HONK! Wie heißt das Passwort? Ach, egal. Geh durch.", "HONK! Füße abputzen! War nur Spaß."]
const KLEMMT := ["Quiek! Ich klemme fest!", "Quiek! Hebt bitte den Stamm hoch!", "Quiek! Mein Popo schläft ein!"]
const LP := preload("res://lagerplan.gd")
const GLB := "campleben159"
const DATEI := "res://models/campleben159.glb"
const PLATZ := AABB(Vector3(-0.85, 0, -0.95), Vector3(1.7, 1.4, 1.65))   # Gänsehaus
const TAG_S := 720.0
const STUFEN := [0, 2, 5, 9]    # so oft gießen bis Garten-Stufe 1 bis 4
const TAPIR_ZONE := 2
const HEBEN := 3
const MELDUNG := ["HONK! Alles ruhig, Chef!", "HONK! Heute schon drei Schmetterlinge verjagt!", "Honk. Die Kiste da schaut mich komisch an.", "HONK! Hier kommt keiner rein! Außer du. Und du. Na gut, alle.", "HONK! Der Topf sitzt!"]

const FUND_AB := 0.35            # Tageszeit, zu der Gerda losfliegt
const FUND_FLUG := 11.0          # Sekunden hin, genauso lang zurück
const FUND_STEHT := 9.0          # so lange steht sie vor der Hütte
const FUND_ALLE := 2             # alle so viele Tage
const FUND_POS := Vector3(-2.9, 0, -2.8)  # auf dem Weg zur Haustür
const FUNDE := ["stiefel", "sandale", "kokos", "melone", "samen"]  # Modelle in items.glb heißen wie das Item

var main: Node
var fk: Node
var node: Node3D            # Gänsehaus
var headless := DisplayServer.get_name() == "headless"
var gans := {}
var gans_honk := 0.0
var gans_flatter := 0.0
var gans_p := Vector3.INF
var moosi := {}
var moosi_stufe := -1
var tapir := {}
var tapir_da := false
var stamm: Node3D
var stamm_hub := 0.0
var _tapir_ort := Vector3.INF
var acc := 0.0
var affe_i := -1
var fund_n: Node3D           # das Ding: im Schnabel oder vor der Hütte
var fund_key := ""
var fund_acc := 0.0


func bauen() -> void:
	node = Node3D.new()
	node.name = "GansHaus"
	main.add_child(node)
	fk.teil(node, GLB, "GansHaus", Vector3.ZERO)
	fk.kollision(node, [[Vector3(1.4, 1.1, 1.1), Vector3(0, 0.55, 0)]])
	var tor := _tor()
	node.position = tor[0] - tor[1] * 8.7 + tor[2] * 0.75  # am Eck zur Schmiede, nicht im Kreis EINLAGERN
	node.rotation.y = atan2(-tor[2].x, -tor[2].z)
	main.lplan.deko.append([node.position, 1.1])


## Vor dem Holzlager: [Mitte der Vorderkante, seitlich, nach vorn]
func _tor() -> Array:
	var h: Array = LP.HALLEN.Lagerhalle
	var b := Basis(Vector3.UP, deg_to_rad(float(h[2])))
	return [Vector3(h[0], 0, h[1]) + b * Vector3(0, 0, -float(h[4]) * 0.5 - 0.35), b * Vector3.RIGHT, b * Vector3.FORWARD]


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null or main.local_player == null:
		return
	if multiplayer.is_server() and tapir_wartet() and not main.prog.get("tapir", {}).has("x"):  # der Host sucht den Ort einmal, alle nehmen ihn
		var o := tapir_ort()
		main.prog["tapir"] = {"frei": false, "n": 0, "x": o.x, "z": o.z}
		main.sync_prog.rpc(main.prog)
	fund_acc += delta
	if fund_acc > 1.0 and multiplayer.is_server():
		fund_acc = 0.0
		_fund_host()
	if headless:
		return
	var lp: Vector3 = main.local_player.global_position
	_fund_zeigen()
	var lager: bool = main.baustellen.steht("lager")  # ohne Holzlager hat Gerda nichts zu bewachen
	if node.visible != lager:
		node.visible = lager
		for cs in node.find_children("*", "CollisionShape3D", true, false):
			cs.disabled = not lager
	if lager:
		_gans(delta, lp)
	_moosi(delta, lp)
	_tapir(delta, lp)


# ---------------------------------------------------------------- Gans Gerda

func _gans_bauen() -> void:
	var n := Node3D.new()
	n.name = "Gerda"
	n.set_meta("darf_rein", true)
	main.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	gans = {"n": n, "k": k, "blase": fk.blase(n, 1.95)}
	fk.teil(k, GLB, "Gans", Vector3.ZERO)
	gans["kopf"] = fk.teil(k, GLB, "GansKopf", Vector3(0, 0.76, 0.0) + Vector3(0, 0, -0.3))
	gans["fl"] = fk.teil(k, GLB, "GansFluegelL", Vector3(-0.27, 0.72, 0))
	gans["fr"] = fk.teil(k, GLB, "GansFluegelR", Vector3(0.27, 0.72, 0))
	gans["bl"] = fk.teil(k, GLB, "GansBeinL", Vector3(-0.13, 0.4, 0))
	gans["br"] = fk.teil(k, GLB, "GansBeinR", Vector3(0.13, 0.4, 0))
	main.laufregel.dazu(n, 1.4, {"fest": true})


## Streife vor dem Lager: hin, kurz stehen und schauen, zurück
func gans_ort(t: float) -> Vector3:
	var tor := _tor()
	var u := fposmod(t, 28.0)
	var x := 0.0
	if u < 11.0:
		x = u / 11.0
	elif u < 14.0:
		x = 1.0
	elif u < 25.0:
		x = 1.0 - (u - 14.0) / 11.0
	return tor[0] + tor[2] * 1.1 + tor[1] * lerpf(4.3, -6.8, x)


func _gans(delta: float, lp: Vector3) -> void:
	var tor := _tor()
	var reise := fund_reise(main.day_time)
	if lp.distance_to(reise[0] if not reise.is_empty() else tor[0]) > 65.0:
		if not gans.is_empty():
			gans.n.visible = false
		return
	if gans.is_empty():
		_gans_bauen()
	gans.n.visible = true
	acc -= delta
	if acc < 0.0:  # Affe in der Nähe? Zweimal pro Sekunde nachsehen reicht
		acc = 0.5
		affe_i = -1
		for i in main.monkeys.size():
			var mn: Node3D = main.monkeys[i].node
			if mn and mn.visible and mn.global_position.distance_to(tor[0]) < 14.0:
				affe_i = i
	var ziel := gans_ort(main.day_time * TAG_S)
	var tempo := 1.4
	if affe_i >= 0 and affe_i < main.monkeys.size():
		var a: Vector3 = main._flat(main.monkeys[affe_i].node.global_position)
		var d: Vector3 = a - tor[0]
		ziel = tor[0] + tor[1] * clampf(d.dot(tor[1]), -6.8, 5.0) + tor[2] * clampf(d.dot(tor[2]) - 1.2, 0.9, 5.0)
		tempo = 4.5
		if gans_honk < -4.0:
			honk(WEG_DA[randi() % WEG_DA.size()])
	if gans_p == Vector3.INF or gans_p.distance_to(ziel) > 20.0:
		gans_p = ziel
	var v: Vector3 = ziel - gans_p
	var geht := v.length() > 0.04
	if not reise.is_empty():  # Fund-Flug: Ort kommt ganz aus der Tageszeit
		gans_p = reise[0]
		v = reise[1]
		geht = false
		tempo = 1.4
		if reise[2]:
			gans_flatter = 0.2
		elif gans_honk < -1.0:
			honk("HONK! %s, das hast du verloren!" % str(main.prog.gansfund.nm))
	elif geht:
		gans_p += v.normalized() * minf(v.length(), delta * tempo)
	var n: Node3D = gans.n
	n.position = gans_p
	var schaut: Vector3 = v if geht or not reise.is_empty() else (lp - gans_p if lp.distance_to(gans_p) < 7.0 else tor[2])
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-schaut.x, -schaut.z), minf(1.0, delta * 6.0))
	gans_honk -= delta
	gans_flatter = maxf(0.0, gans_flatter - delta)
	var t := Time.get_ticks_msec() * 0.001
	var g := t * 6.0 * tempo
	gans.bl.rotation.x = sin(g) * 0.6 if geht else 0.0
	gans.br.rotation.x = -sin(g) * 0.6 if geht else 0.0
	gans.k.rotation.z = sin(g) * 0.13 if geht else 0.0  # Watscheln
	gans.k.position.y = absf(sin(t * 16.0)) * 0.22 * float(gans_flatter > 0.0 and reise.is_empty())
	var fl := (0.9 + sin(t * 26.0) * 0.8) if gans_flatter > 0.0 else 0.05 + 0.03 * sin(t * 2.0)
	gans.fl.rotation.z = -fl
	gans.fr.rotation.z = fl
	gans.kopf.rotation = Vector3(-0.35 if gans_honk > 0.0 else sin(t * 1.7) * 0.06, 0.0 if geht or gans_honk > 0.0 else sin(t * 0.8) * 0.7, 0)
	if gans_honk < 0.0:
		gans.blase.visible = false
	if not geht and lp.distance_to(gans_p) < 5.0 and gans_honk < -22.0:
		honk(WER_DA[randi() % WER_DA.size()])


## neben = Spruch neben ihr statt darüber (über ihr hängen vor der Hütte die Schilder)
func honk(txt: String) -> void:
	if gans.is_empty():
		return
	gans_honk = 3.4
	gans_flatter = 0.8
	gans.blase.text = txt
	gans.blase.visible = true
	main.play_sfx("ente", gans_p + Vector3(0, 1, 0), -7.0, 0.8)


# ---------------------------------------------------------------- Gerda bringt Verlorenes zurück

## Wo das Ding vor der Hütte liegt, Vector3.INF ohne Grundstück
func fund_ort(nm: String) -> Vector3:
	var h: Node = main.haus
	var i: int = h.index_von(nm)
	return h._welt(i, FUND_POS) if i >= 0 and i < h.grund.size() else Vector3.INF


## Gerdas Flug zur Hütte: [Ort, Blickrichtung, fliegt gerade]. Leer: sie läuft ihre Streife
func fund_reise(dz: float) -> Array:
	var f: Dictionary = main.prog.get("gansfund", {})
	if f.is_empty() or int(f.tag) != fk.campleute.tag():
		return []
	var t := (dz - FUND_AB) * TAG_S
	var ort := fund_ort(str(f.nm))
	if t < 0.0 or t > FUND_FLUG * 2.0 + FUND_STEHT or ort == Vector3.INF:
		return []
	var haus: Vector3 = main.haus._welt(main.haus.index_von(str(f.nm)), Vector3(FUND_POS.x, 0, 0)) - ort
	var land := ort - haus.normalized() * 0.9
	var los := gans_ort(FUND_AB * TAG_S)
	var u := t / FUND_FLUG
	if u >= 1.0:
		if t < FUND_FLUG + FUND_STEHT:
			return [land, haus, false]
		los = land
		land = gans_ort((FUND_AB * TAG_S) + FUND_FLUG * 2.0 + FUND_STEHT)
		u = (t - FUND_FLUG - FUND_STEHT) / FUND_FLUG
	var p := los.lerp(land, smoothstep(0.0, 1.0, u))
	return [p + Vector3(0, sin(u * PI) * 9.0, 0), land - los, true]


func _fund_host() -> void:
	var tag: int = fk.campleute.tag()
	if main.day_time < FUND_AB - 0.09 or main.day_time > FUND_AB - 0.005 or not main.baustellen.steht("lager"):
		return
	var da: Array = main.players_node.get_children().map(func(p): return str(p.player_name)).filter(func(nm): return fund_ort(nm) != Vector3.INF)
	if fund_neu(tag, da):
		main.sync_prog.rpc(main.prog)


## Heute ein neuer Fund? Liegt der letzte noch bei jemandem, der mitspielt, wartet Gerda
func fund_neu(tag: int, da: Array) -> bool:
	var f: Dictionary = main.prog.get("gansfund", {})
	if da.is_empty() or tag - int(f.get("tag", -9)) < FUND_ALLE or (bool(f.get("da", false)) and str(f.nm) in da):
		return false
	main.prog["gansfund"] = {"tag": tag, "nm": da[randi() % da.size()], "was": FUNDE[randi() % FUNDE.size()], "da": true}
	return true


## Das Ding hängt auf dem Hinweg im Schnabel und liegt danach vor der Hütte, bis der Besitzer es nimmt
func _fund_zeigen() -> void:
	var f: Dictionary = main.prog.get("gansfund", {})
	var liegt := fund_liegt()
	var fliegt: bool = not liegt and bool(f.get("da", false)) and not gans.is_empty() and not fund_reise(main.day_time).is_empty()
	var key := "%s|%s|%s|%s" % [f.get("tag", ""), f.get("nm", ""), liegt, fliegt]
	if key != fund_key:
		fund_key = key
		if is_instance_valid(fund_n):
			fund_n.queue_free()
		fund_n = null
		if liegt or fliegt:
			fund_n = fk.teil(gans.kopf if fliegt else main, "items", str(f.was), Vector3(0, 0.02, -0.42) if fliegt else fund_ort(str(f.nm)), 0.6, 0.4)
			if fliegt:
				fund_n.set_meta("umriss", true)  # sonst bleibt sein goldener Rand hinter Gerda stehen, wenn sie ihn fallen lässt
	elif liegt:
		fund_n.position = fund_ort(str(f.nm))  # Grundstücke können tauschen


## Liegt das Ding schon vor der Hütte? Auch am Tag danach noch
func fund_liegt() -> bool:
	var f: Dictionary = main.prog.get("gansfund", {})
	return bool(f.get("da", false)) and fund_ort(str(f.nm)) != Vector3.INF and (int(f.tag) != fk.campleute.tag() or main.day_time > FUND_AB + FUND_FLUG / TAG_S)


@rpc("any_peer", "call_local", "reliable")
func req_fund() -> void:
	if not multiplayer.is_server() or not fund_liegt():
		return
	var s: int = main._sender()
	var f: Dictionary = main.prog.gansfund
	var p = main._player(s)
	if p == null or main._pname(s) != str(f.nm) or main._flat(p.global_position).distance_to(main._flat(fund_ort(str(f.nm)))) > 6.0:
		return
	f["da"] = false
	main._give(s, str(f.was), 1)
	main._tell(s, "Da ist es ja! Gans Gerda hat es im Wald gefunden: %s." % main.ITEMS[str(f.was)].name)
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Schildkröte Moosi

func gegossen() -> int:
	return int(main.prog.get("moosi", {}).get("n", 0))


func stufe(n: int) -> int:
	var s := 0
	for x in STUFEN:
		s += int(n >= x)
	return s


## Nordstraße: rechts hoch, links zurück, mit Pausen an den Enden
func moosi_lage(dz: float) -> Array:
	var u := fposmod(dz * TAG_S / 180.0, 1.0)
	var r := 1.7
	var lang := 27.6
	var bogen := PI * r
	var o := Vector3(LP.MITTE.x, 0, LP.MITTE.z - 19.0 - r)
	var s := u * 2.0 * (lang + bogen)
	var hin := s < lang + bogen
	if not hin:
		s -= lang + bogen
	var vz := 1.0 if hin else -1.0  # zurück ist derselbe Weg, um die Mitte gedreht
	var p := Vector3(r, 0, -s)
	var d := Vector3(0, 0, -1)
	if s > lang:
		var w := (s - lang) / r
		p = Vector3(cos(w) * r, 0, -lang - sin(w) * r)
		d = Vector3(-sin(w), 0, -cos(w))
	return [o + (p if hin else Vector3(-p.x, 0, -lang - p.z)), d * vz]


func _moosi(delta: float, lp: Vector3) -> void:
	var la := moosi_lage(main.day_time)
	if lp.distance_to(la[0]) > 70.0:
		if not moosi.is_empty():
			moosi.n.visible = false
		return
	if moosi.is_empty():
		var n := Node3D.new()
		n.name = "Moosi"
		n.set_meta("darf_rein", true)
		main.add_child(n)
		n.position = la[0]
		moosi = {"n": n, "beine": [], "garten": null, "blase": fk.blase(n, 2.6)}
		moosi["k"] = fk.teil(n, GLB, "Kroete", Vector3.ZERO)
		moosi["kopf"] = fk.teil(n, GLB, "KroeteKopf", Vector3(0, 0.42, -0.82))
		for i in 4:
			var li := i % 2 == 0
			var b: Node3D = fk.teil(n, GLB, "KroeteBein", Vector3(-0.62 if li else 0.62, 0.38, -0.55 if i < 2 else 0.58))
			if li:
				b.scale.x = -1.0
			moosi.beine.append(b)
		main.laufregel.dazu(n, 2.2, {"koerper": 0.95})
		moosi_stufe = -1
	var n: Node3D = moosi.n
	n.visible = true
	var alt := n.position
	n.position = n.position.lerp(la[0], minf(1.0, delta * 3.0)) if alt.distance_to(la[0]) < 6.0 else la[0]
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-la[1].x, -la[1].z), minf(1.0, delta * 1.2))
	var t := Time.get_ticks_msec() * 0.001
	for i in 4:
		(moosi.beine[i] as Node3D).rotation.x = sin(t * 2.2 + (PI if i in [1, 2] else 0.0)) * 0.35
	n.rotation.z = sin(t * 2.2) * 0.02
	moosi.kopf.rotation = Vector3(sin(t * 0.9) * 0.08, sin(t * 0.37) * 0.35, 0)
	var s := stufe(gegossen())
	if s != moosi_stufe:
		if moosi.garten:
			moosi.garten.queue_free()
		moosi.garten = fk.teil(moosi.k, GLB, "KroeteGarten%d" % s, Vector3.ZERO)
		if moosi_stufe >= 0:
			moosi.garten.scale = Vector3(1, 0.1, 1)
			create_tween().tween_property(moosi.garten, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		moosi_stufe = s


@rpc("any_peer", "call_local", "reliable")
func req_giessen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p and main._flat(p.global_position).distance_to(moosi_lage(main.day_time)[0]) < 7.0 and giessen(s):
		main.sync_prog.rpc(main.prog)


func giessen(s: int) -> bool:
	if not fk.heute_frei(s, "moosi", 1):
		main._tell(s, "Moosi hat heute schon Wasser von dir bekommen. Nach der Nacht im Camp wieder!")
		return false
	fk.heute_plus(s, "moosi")
	var reif := stufe(gegossen()) == 4
	main.prog["moosi"] = {"n": gegossen() + 1}
	if reif:
		main._give(s, "melone", 2)
		main._tell(s, "Du gießt Moosis Garten und darfst dir 2 Melonen vom Panzer nehmen.")
	else:
		main._tell(s, "Moosi brummt zufrieden. Ihr Garten wächst.")
	giess_fx.rpc()
	return true


@rpc("authority", "call_local", "reliable")
func giess_fx() -> void:
	if headless or moosi.is_empty():
		return
	main.chips(moosi.n.position + Vector3(0, 1.9, 0), Color(0.45, 0.75, 1.0), 26)
	main.play_sfx("spritz", moosi.n.position + Vector3(0, 1.4, 0), -4.0, 0.9)
	moosi.blase.text = "Mmmmmh. Das kitzelt."
	moosi.blase.visible = true
	get_tree().create_timer(4.0).timeout.connect(func(): moosi.blase.visible = false)


# ---------------------------------------------------------------- Tapir Tupfi

func tapir_wartet() -> bool:
	return main.unlocked_zone >= TAPIR_ZONE and not main.prog.get("tapir", {}).get("frei", false)


## Freier Fleck neben einem Trampelpfad in Zone 2, auf jedem Rechner derselbe, weit weg von der Geschichten-Figur
func tapir_ort() -> Vector3:
	var __a := Time.get_ticks_usec()
	var __r = _x_tapir_ort()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  camptiere.tapir_ort"] = int(main.mt_log.get("  camptiere.tapir_ort", 0)) + __k
	return __r


func _x_tapir_ort() -> Vector3:
	var t: Dictionary = main.prog.get("tapir", {})
	if t.has("x"):
		return Vector3(t.x, 0, t.z)
	if _tapir_ort != Vector3.INF:
		return _tapir_ort
	var zl: Node = fk.zonenleute
	var figur: Vector3 = main._flat(zl.ort(TAPIR_ZONE).p)
	_tapir_ort = main._flat(main._polar(TAPIR_ZONE, 2.4, 0.5))
	for f in [0.45, 0.55, 0.35, 0.65, 0.25, 0.5, 0.4, 0.6, 0.3, 0.7, 0.2, 0.8]:
		for k in main.TRAILS:
			var q: float = lerpf(main.ZR[TAPIR_ZONE - 1], main.ZR[TAPIR_ZONE], f)
			var a: float = main.trail_angle(k, main._eucl_c(main._at_q(main.trail_angle(k, q), q)))
			var quer := Vector3(-sin(a), 0, cos(a))
			for ab in [7.0, -7.0, 9.0, -9.0, 6.0, -6.0, 8.0, -8.0, 11.0, -11.0, 13.0, -13.0, 16.0, -16.0, 19.0, -19.0, 23.0, -23.0, 27.0, -27.0]:
				var p: Vector3 = main._flat(main._at_q(a, q) + quer * ab)
				if p.distance_to(figur) > 30.0 and zl._frei(p, 1.9, TAPIR_ZONE):
					_tapir_ort = p
					return p
	return _tapir_ort


## Zuhause: vor Opas Garten, nachts im Nest
func tapir_heim(lokal := Vector3.ZERO) -> Vector3:
	return LP.ort("OpasGarten") + Basis(Vector3.UP, LP.dreh("OpasGarten")) * (Vector3(2.6, 0, -1.9) + lokal)


func _tapir_bauen(p: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Tupfi"
	n.set_meta("darf_rein", true)
	main.add_child(n)
	n.position = p
	var k := Node3D.new()
	n.add_child(k)
	fk.teil(k, GLB, "Tapir", Vector3.ZERO)
	tapir = {"n": n, "k": k, "beine": [], "blase": fk.blase(n, 1.4), "kopf": fk.teil(k, GLB, "TapirKopf", Vector3(0, 0.55, -0.34))}
	for i in 4:
		tapir.beine.append(fk.teil(k, GLB, "TapirBein", Vector3(-0.13 if i % 2 == 0 else 0.13, 0.3, -0.22 if i < 2 else 0.24)))


func _tapir(delta: float, lp: Vector3) -> void:
	var frei: bool = main.prog.get("tapir", {}).get("frei", false)
	if not frei and not (tapir_wartet() and main.prog.get("tapir", {}).has("x")):
		return
	var heim := tapir_ort() if not frei else tapir_heim()
	var weit := lp.distance_to(heim) > 70.0
	if tapir.is_empty():
		if weit:
			return
		_tapir_bauen(heim)
		tapir_da = frei
		if frei:
			fk.teil(main, GLB, "TapirNest", tapir_heim(), LP.dreh("OpasGarten"))
		else:
			fk.pflanzen_neu(heim)
			stamm = fk.teil(main, GLB, "GastStamm", heim + Vector3(0, 0.34, 0.12), 0.35, 1.5)
			stamm_hub = 0.0
	var n: Node3D = tapir.n
	if tapir_da and not tapir.has("regel"):
		tapir["regel"] = true
		main.laufregel.dazu(n, 1.3, {"huepft": true})
	if frei and not tapir_da:  # gerade befreit: Freudensprünge, dann ab ins Camp
		tapir_da = true
		var tw := n.create_tween()
		for h in 3:
			tw.tween_property(n, "position:y", 0.7, 0.18).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)
		if stamm:
			stamm.create_tween().tween_property(stamm, "position", stamm.position + Vector3(0, 0, 2.4), 0.8)
		main.play_sfx("tapir", n.position, -7.0, 1.0)
		tapir["reise"] = 6.2
		return
	if tapir.has("reise"):
		tapir.reise -= delta
		if tapir.reise <= 0.0:
			n.queue_free()
			tapir = {}
			if stamm:
				stamm.queue_free()
				stamm = null
		else:
			_beine(12.0, 0.7)
			if tapir.reise < 5.0:
				var alt := n.position
				n.position = main.lplan.geh(tapir, alt, main._flat(main.CENTER), delta * 4.8, delta, true)
				if n.position != alt:
					n.rotation.y = lerp_angle(n.rotation.y, atan2(alt.x - n.position.x, alt.z - n.position.z), minf(1.0, delta * 9.0))
		return
	n.visible = not weit
	if weit:
		return
	var t := Time.get_ticks_msec() * 0.001
	if not frei:  # klemmt fest und strampelt
		var soll := 0.34 + 0.16 * int(main.prog.get("tapir", {}).get("n", 0))
		stamm_hub = lerpf(stamm_hub, soll, minf(1.0, delta * 6.0))
		stamm.position.y = stamm_hub
		n.position = heim
		tapir.k.rotation.z = sin(t * 9.0) * 0.05
		tapir.kopf.rotation = Vector3(sin(t * 3.0) * 0.2, sin(t * 1.3) * 0.4, 0)
		_beine(9.0, 0.35)
		if fposmod(t, 16.0) < delta and lp.distance_to(heim) < 45.0:
			main.play_sfx("tapir", heim, -7.0, 1.1)
			tapir.blase.text = KLEMMT[int(t / 16.0) % KLEMMT.size()]
			tapir.blase.visible = true
		elif fposmod(t, 16.0) > 4.0:
			tapir.blase.visible = false
		return
	var nacht: bool = main.is_night()
	var u := fposmod(main.day_time * TAG_S / 24.0, 4.0)
	var ecken := [Vector3.ZERO, Vector3(-2.2, 0, -0.5), Vector3(-4.6, 0, 0.1), Vector3(-2.4, 0, -0.9)]
	var ziel := tapir_heim() if nacht else tapir_heim(ecken[int(u)])
	var v: Vector3 = main._flat(ziel - n.position)
	var geht := v.length() > 0.06
	if geht:
		n.position += v.normalized() * minf(v.length(), delta * 0.9)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 5.0))
	n.position.y = 0.12 if nacht and not geht else 0.0
	_beine(8.0 if geht else 0.0, 0.45)
	tapir.k.rotation.z = 0.0
	tapir.k.position.y = -0.18 if nacht and not geht else 0.0
	tapir.kopf.rotation = Vector3(-0.55 + sin(t * 7.0) * 0.08 if not geht and not nacht else sin(t * 1.4) * 0.05, 0, 0)  # schnuppert am Beet
	if fposmod(t, 20.0) > 4.0:
		tapir.blase.visible = false


func _beine(tempo: float, weit: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in 4:
		(tapir.beine[i] as Node3D).rotation.x = sin(t * tempo + (PI if i in [1, 2] else 0.0)) * weit * float(tempo > 0.0)


@rpc("any_peer", "call_local", "reliable")
func req_heben() -> void:
	if not multiplayer.is_server() or not tapir_wartet():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p and main._flat(p.global_position).distance_to(tapir_ort()) < 6.0:
		heben(s)
		main.sync_prog.rpc(main.prog)


func heben(s: int) -> void:
	var n := int(main.prog.get("tapir", {}).get("n", 0)) + 1
	var o := tapir_ort()
	main.prog["tapir"] = {"frei": n >= HEBEN, "n": n, "x": o.x, "z": o.z}
	if n >= HEBEN:
		var g: float = fk.preis(15.0)
		main.money += g
		main._stat(s, "rettungen", 1)
		main._send_team(0, "%s hat das Tapirbaby Tupfi befreit! Es wohnt jetzt bei Opas Garten." % main._pname(s))
	else:
		main._tell(s, "Hau ruck! Der Stamm hebt sich. Noch %d mal!" % (HEBEN - n))


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if headless:
		return []
	if not gans.is_empty() and gans.n.visible and fk.schaut(gans.n.global_position + Vector3(0, 0.9, 0), 4.0, 0.9):
		return ["gans"]
	if fund_liegt() and str(main.prog.gansfund.nm) == main._pname(main._my_id()) and fk.schaut(fund_ort(str(main.prog.gansfund.nm)) + Vector3(0, 0.2, 0), 3.2, 0.85):
		return ["fund"]
	if not moosi.is_empty() and moosi.n.visible and fk.schaut(moosi.n.position + Vector3(0, 0.9, 0), 4.4, 0.86):
		return ["moosi"]
	if not tapir.is_empty() and tapir.n.visible and not tapir.has("reise") and fk.schaut(tapir.n.position + Vector3(0, 0.5, 0), 4.0, 0.88):
		return ["tapir"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"gans":
			return "[E] Gans Gerda: Meldung machen!"
		"fund":
			return "[E] Dein verlorenes Ding aufheben"
		"moosi":
			return "[E] Moosis Garten gießen" if fk.heute_frei(main._my_id(), "moosi", 1) else "[E] Moosi streicheln"
	return "[E] Den Stamm hochheben! (%d / %d)" % [int(main.prog.get("tapir", {}).get("n", 0)), HEBEN] if tapir_wartet() else "[E] Tupfi streicheln"


func use(t: Array) -> void:
	match t[0]:
		"gans":
			honk(MELDUNG[randi() % MELDUNG.size()])
		"fund":
			main.play_sfx("pop", fund_n.position, -6.0, 1.0)
			req_fund.rpc_id(1)
		"moosi":
			if fk.heute_frei(main._my_id(), "moosi", 1):
				req_giessen.rpc_id(1)
			else:
				giess_fx()
		"tapir":
			if tapir_wartet():
				main.play_sfx("kiste", tapir_ort(), -4.0, 0.7)
				main.chips(tapir_ort() + Vector3(0, 0.6, 0), Color(0.5, 0.35, 0.22), 14)
				req_heben.rpc_id(1)
			else:
				tapir.blase.text = ["Quiek!", "Schnüff, schnüff.", "Mampf. Das war kein Baum von Opa. Ehrlich!"][randi() % 3]
				tapir.blase.visible = true
				main.play_sfx("tapir", tapir.n.position, -11.0, 1.0)


func fill() -> void:
	pass


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if [stufe(0), stufe(1), stufe(2), stufe(5), stufe(9), stufe(99)] != [1, 1, 2, 3, 4, 4]:
		f.append("camptiere Garten-Stufen")
	for t in 14:
		var p := gans_ort(t * 2.0)
		if main.lplan.flaeche(p) != "":
			f.append("camptiere Gerda läuft durch %s" % main.lplan.flaeche(p))
			break
	for k in 20:
		if main.lplan.flaeche(moosi_lage(k / 40.0)[0], "", 0.9) != "" or not LP.auf_strasse(moosi_lage(k / 40.0)[0]):
			f.append("camptiere Moosi läuft in %s" % main.lplan.flaeche(moosi_lage(k / 40.0)[0], "", 0.9))
			break
	if main.lplan.flaeche(node.position, "", 0.6) != "" or LP.auf_strasse(node.position, 0.7):
		f.append("camptiere Gänsehaus steht im Weg %s" % str(node.position))
	var o := tapir_ort()
	if main.zone_at(o) != TAPIR_ZONE or main._tree_near(o, 1.0):
		f.append("camptiere Tapir-Platz %s" % str(o))
	var alt := {}
	for k in ["tapir", "moosi", "tag_limit", "gansfund"]:
		alt[k] = main.prog.get(k)
	var uz: int = main.unlocked_zone
	var geld: float = main.money
	main.unlocked_zone = maxi(uz, 2)
	main.prog.erase("tapir")
	main.prog.erase("tag_limit")
	for k in HEBEN:
		if not tapir_wartet():
			f.append("camptiere Tapir zu früh frei")
		heben(1)
	if tapir_wartet():
		f.append("camptiere Tapir nicht frei")
	main.prog["moosi"] = {"n": 1}
	if not giessen(1) or giessen(1) or gegossen() != 2:
		f.append("camptiere gießen")
	main.prog.erase("gansfund")
	if fund_neu(4, []) or not fund_neu(4, ["A"]) or fund_neu(5, ["A"]) or fund_neu(9, ["A"]) or not fund_neu(9, ["B"]):
		f.append("camptiere Gerdas Fund %s" % str(main.prog.get("gansfund")))
	for k in FUNDE:
		if not main.ITEMS.has(k):
			f.append("camptiere Fund %s gibt es nicht" % k)
	var ich: String = main._pname(main._my_id())
	if fund_ort(ich) != Vector3.INF:
		main.prog["gansfund"] = {"tag": fk.campleute.tag(), "nm": ich, "was": "stiefel", "da": true}
		var steht := fund_reise(FUND_AB + (FUND_FLUG + 1.0) / TAG_S)
		if not fund_reise(FUND_AB - 0.01).is_empty() or steht.is_empty() or steht[0].distance_to(fund_ort(ich)) > 1.2 or fund_reise(FUND_AB + 1.0 / TAG_S)[0].distance_to(gans_ort(FUND_AB * TAG_S)) > 4.0:
			f.append("camptiere Gerdas Flug %s" % str(steht))
	main.unlocked_zone = uz
	main.money = geld
	for k in alt:
		if alt[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = alt[k]
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["t_gans", func():
		ma.day_time = 0.51
		var tor := _tor()
		ma._pose(tor[0] + tor[2] * 5.0 + tor[1] * 3.0, node.position.lerp(tor[0], 0.3) + Vector3(0, 0.6, 0), -0.1)
		await get_tree().create_timer(1.0).timeout
		ma._pose(gans_p + tor[2] * 3.0 + tor[1] * 1.2, gans_p + Vector3(0, 0.7, 0), -0.18)
		honk(MELDUNG[0])
		await get_tree().create_timer(0.3).timeout])
	for sek in [FUND_FLUG * 0.86, FUND_FLUG + 2.0]:
		ma.shot_posen.append(["t_gansfund%d" % int(sek), func():
			var ich: String = ma._pname(ma._my_id())
			ma.prog["gansfund"] = {"tag": fk.campleute.tag(), "nm": ich, "was": "stiefel", "da": true}
			var o := fund_ort(ich)
			if o == Vector3.INF:
				print("GANSFUND ohne Grundstück")
				return
			var zu: Vector3 = (ma.haus._welt(ma.haus.index_von(ich), Vector3(FUND_POS.x, 0, 0)) - o).normalized()
			ma.day_time = FUND_AB + sek / TAG_S
			ma._pose(o + zu * 1.6 + zu.cross(Vector3.UP) * 2.2, o - zu * 0.6 + Vector3(0, 0.5 if sek > FUND_FLUG else 2.5, 0), -0.2 if sek > FUND_FLUG else 0.25)
			await get_tree().create_timer(0.6).timeout
			ma.day_time = FUND_AB + sek / TAG_S
			await get_tree().create_timer(0.3).timeout])
	for i in [0, 9]:
		ma.shot_posen.append(["t_moosi%d" % i, func():
			ma.prog["moosi"] = {"n": i}
			moosi_stufe = -1
			var la := moosi_lage(ma.day_time)
			ma._pose(la[0] + Vector3(2.2, 0.2, 0) + la[1] * 3.0, la[0] + Vector3(0, 0.7, 0), -0.15)
			await get_tree().create_timer(1.6).timeout])
	ma.shot_posen.append(["t_tapir_klemmt", func():
		ma.unlocked_zone = maxi(ma.unlocked_zone, 2)
		ma.prog.erase("tapir")
		ma._pose(tapir_ort() + Vector3(1.4, 0.2, -3.0), tapir_ort() + Vector3(0, 0.5, 0), -0.2)
		await get_tree().create_timer(3.0).timeout])
	ma.shot_posen.append(["t_tapir_heim", func():
		if not tapir.is_empty():
			tapir.n.queue_free()
			tapir = {}
		ma.prog["tapir"] = {"frei": true, "n": 3}
		ma._pose(tapir_heim(Vector3(-1.5, 0, -4.2)), tapir_heim(Vector3(-1.6, 0.4, 0)), -0.2)
		await get_tree().create_timer(2.4).timeout])
