extends "res://spaet_ereignis.gd"
## Update 165, Zone 24: die Kristall-Orgel. Immer das leuchtende Rohr anschlagen, dann wachsen neue Rohre nach. Am Ende spielt sie
## selbst, Lichtstrahlen gehen hoch und überall schießen Kristalle aus dem Boden (Werkzeug: Echo-Axt).
## Update 180, danach: Jeder kann sie selbst spielen (campmusik.gd, Instrument ORGEL). Jeder Ton schickt einen bunten Strahl hoch, alle hören
## zu. Aufgenommene Lieder spielt die Orgel hier und die Band zu Hause am Feuer.

const HOEHEN := [3.2, 4.4, 5.6, 6.8, 5.9, 4.7, 3.5]
const FOLGE := [[2, 3, 4, 3, 2], [1, 3, 5, 4, 2, 3], [0, 6, 1, 5, 2, 4, 3, 3]]
const TOENE := [1.0, 1.125, 1.25, 1.5, 1.667, 1.875, 2.0]
const LIED := [0, 2, 4, 6, 4, 5, 3, 1, 2, 4, 6, 3]
var rohre: Array = []
var waechst: Array = []
var strahlen: Array = []
var buesche: Array = []
var schein: OmniLight3D
var leucht: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # je Rohr: gerade gespielt
var bunt: Array = []
var lied := PackedInt32Array()   # läuft gerade: [Note, Beginn, Länge in Achteln, ...]
var lied_i := 0
var lied_trommel := false
var lied_t := 0.0
var getippt_n := {}              # Host: Spieler -> Töne seit dem Anfang
## Runde 207, neue Runde: die Orgel hat ein neues Lied gelernt. Sie spielt ein Stück vor, ihr spielt es Rohr für Rohr nach
const STUECKE := 3
const VOR_TON := 0.65        # so lange klingt ein Ton beim Vorspielen
var vor_t := -99.0           # läuft ab 0, davor wartet sie noch, -99 = sie spielt nicht vor
var vor_i := 0
var gehoert := 999.0         # Sekunden, seit sie vorgespielt oder jemand richtig getippt hat
var blick_i := -1
const GENUG := 12                # so viele Töne, dann freut sich die Orgel


func kapitel() -> Array:
	return [[5, "Das leuchtende Rohr anschlagen", "Im Kristall-Hain summt etwas. Schlagt das leuchtende Rohr an!", "Die Orgel erinnert sich. Zwei neue Rohre wachsen!"],
		[6, "Das leuchtende Rohr anschlagen", "Die Orgel summt lauter. Spielt ihr die nächsten Töne vor!", "Alle sieben Rohre stehen wieder!"],
		[8, "Das leuchtende Rohr anschlagen", "Die Orgel wartet auf ihr großes Lied. Spielt es zusammen!", "Die Kristall-Orgel singt im ganzen Wald!"]]


func werkzeug() -> Array:
	return ["Echo-Axt", "Triffst du genau im Takt, schlägt eine gläserne Axt gleich noch einmal zu."]


func warten() -> String:
	return "Die Orgel lauscht. Fällt noch %d Bäume in dieser Zone, sie mag den Klang."


func _dran() -> int:
	return FOLGE[mini(kap(), 2)][mini(n_tun, FOLGE[mini(kap(), 2)].size() - 1)]


func punkt() -> Vector3:
	return Vector3(-2.7 + _dran() * 0.9, 2.2, 1.6)


func _da(i: int) -> bool:
	return absi(i - 3) <= kap() + 1


func bauen() -> void:
	rohre = []
	waechst = []
	strahlen = []
	buesche = []
	bunt = []
	lteil("OrgelFuss")
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.8, 0.95, 1.0, 0.28)
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.3
	cm.height = 60.0
	cm.radial_segments = 8
	cm.material = gm
	for i in 7:
		var r := gelenk("OrgelRohr", Vector3(-2.7 + i * 0.9, 1.5, 1.6))
		rohre.append(r)
		waechst.append(1.0 if _da(i) else 0.0)
		var s := MeshInstance3D.new()
		s.mesh = cm
		s.position = Vector3(-2.7 + i * 0.9, 30.0 + HOEHEN[i], 1.6)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(s)
		strahlen.append(s)
		var fm: StandardMaterial3D = gm.duplicate()
		var c: Color = _cm().FARBEN[i]
		fm.albedo_color = Color(c.r, c.g, c.b, 0.5)
		bunt.append(fm)
	for i in 10:
		var b := gelenk("KristallBusch", P(i * 36.0 + 12.0, 6.9 if i % 2 else 7.7), i * 1.3)
		b.set_meta("i", i)
		buesche.append(b)
	schein = licht(Vector3(0, 3, 0), Color(0.75, 0.95, 1.0), 8.0, 1.5, true)
	for i in 3:
		rohr(6.3 - 1.2 * i, 0.22, Vector3(0, 0.22 * i, 0))
	kiste(Vector3(7.6, 5.0, 1.4), Vector3(0, 2.5, 1.5))


func zeigen() -> void:
	pass


func nah(delta: float) -> void:
	tut_t = maxf(0.0, tut_t - delta)
	gross = maxf(0.0, gross - delta)
	var spielt := gross > 0.0
	var ton_i: int = LIED[int(gross * 2.0) % LIED.size()] if spielt else (_dran() if bereit() else -1)
	for i in 7:
		waechst[i] = move_toward(waechst[i], 1.0 if _da(i) else 0.0, delta * 0.5)
		var h: float = HOEHEN[i] * maxf(0.02, smoothstep(0.0, 1.0, waechst[i]))
		var puls := (0.1 * absf(sin(uhr * 5.0)) if i == ton_i else 0.0)
		rohre[i].scale = Vector3(1.0 + puls, h * (1.0 + puls * 0.3), 1.0 + puls)
		rohre[i].visible = waechst[i] > 0.02
		leucht[i] = maxf(0.0, leucht[i] - delta * 1.6)
		strahlen[i].visible = i == ton_i or leucht[i] > 0.0
		strahlen[i].material_override = bunt[i] if leucht[i] > 0.0 else null
		strahlen[i].scale = Vector3.ONE * (0.8 if not spielt else 1.6) if leucht[i] <= 0.0 else Vector3(leucht[i] * 1.8, 1.0, leucht[i] * 1.8)
	schein.position = rohre[maxi(ton_i, 0)].position + Vector3(0, 2.0, -0.8) if ton_i >= 0 else Vector3(0, 3, 0)
	schein.light_energy = 2.6 if ton_i >= 0 else 1.0
	if spielt and fmod(gross, 0.5) < delta:
		ton("z_kling", rohre[ton_i].global_position, 6.0, TOENE[ton_i])
		main.chips(rohre[ton_i].global_position + Vector3(0, HOEHEN[ton_i], 0), Color(0.75, 0.95, 1.0), 10)
	for b in buesche:
		b.scale = Vector3.ONE * move_toward(b.scale.x, 1.0 if kap() >= 3 else 0.01, delta * (0.5 + 0.12 * int(b.get_meta("i"))))
		b.visible = b.scale.x > 0.02


func griff_fx(n: int, k: int) -> void:
	var i: int = FOLGE[k][clampi(n - 1, 0, FOLGE[k].size() - 1)]
	ton("z_kling", rohre[i].global_position + Vector3(0, 2, 0), 6.0, TOENE[i])
	main.chips(rohre[i].global_position + Vector3(0, 2.0, -0.6), Color(0.75, 0.95, 1.0), 22)


func kapitel_fx(k: int) -> void:
	ton("sz_stern", mitte(), 4.0, 0.9)
	main._shake_near(mitte(), 0.4, 30.0)
	if k == 3:
		gross = 14.0


# ---------------------------------------------------------------- Runde 207: nachspielen

func wende() -> Array:
	return ["Die Orgel hat ein neues Lied gelernt. Hört zu und spielt es Rohr für Rohr nach!", "Ihr könnt das neue Lied! Die Kristall-Orgel singt es im ganzen Wald.", "kristall", 2]


## [Stück, Ton]
func wd_start() -> Array:
	return [0, 0]


func wd_punkt() -> Vector3:
	return _tasten_ort()


func _stueck() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = main.season * 31 + wd_zahl(0)
	var l := []
	for i in 3 + wd_zahl(0):
		var n := rng.randi_range(0, 6)
		l.append((n + 1) % 7 if not l.is_empty() and l[-1] == n else n)  # nie zweimal dasselbe Rohr
	return l


func _spielt_vor() -> bool:
	return vor_t > -90.0


func _rohr_ort(i: int) -> Vector3:
	return welt(Vector3(-2.7 + i * 0.9, 2.6, 1.6))


func _rohr_blick() -> int:
	var best := -1
	var gut := 0.75
	for i in 7:
		if schaut(_rohr_ort(i), 7.0, gut):
			gut = main.interact.blick(_rohr_ort(i), sp.d)
			best = i
	return best


func wd_target() -> Array:
	if _spielt_vor() or gross > 0.0 or spielt_lied() or _cm() == null or _cm().ich >= 0:
		return []
	if gehoert > 14.0:
		return ["n_hoer"] if schaut(welt(_tasten_ort()), REICH + 1.0, 0.6) else []
	blick_i = _rohr_blick()
	return [] if blick_i < 0 else ["n_rohr", blick_i]


func wd_satz(t: Array) -> String:
	return "[E] Der Orgel zuhören (Stück %d von %d)" % [wd_zahl(0) + 1, STUECKE] if t[0] == "n_hoer" else "[E] Das leuchtende Rohr anschlagen (Ton %d von %d)" % [wd_zahl(1) + 1, 3 + wd_zahl(0)]


func wd_bitte(p: int, was: String, i: int) -> void:
	if _spielt_vor() or gross > 0.0 or spielt_lied() or not bei(p, mitte(), 12.0) or wd_zu_schnell(p):
		return
	if was == "n_hoer":
		wd_setze([wd_zahl(0), 0])
		sp.fx.rpc(z, "n_vor", [0.0])
	elif was == "n_rohr" and i >= 0 and i < 7:
		var l := _stueck()
		var gut: bool = l[mini(wd_zahl(1), l.size() - 1)] == i
		sp.fx.rpc(z, "n_ton", [i, gut, p])
		if not gut:
			wd_setze([wd_zahl(0), 0])
			sp.fx.rpc(z, "n_vor", [1.6])
		elif wd_zahl(1) + 1 < l.size():
			wd_setze([wd_zahl(0), wd_zahl(1) + 1])
		elif wd_zahl(0) + 1 < STUECKE:
			wd_setze([wd_zahl(0) + 1, 0])
			sp.fx.rpc(z, "n_vor", [1.6])
		else:
			wd_fertig(p)


func wd_fx(was: String, d: Array) -> void:
	gehoert = 0.0
	if was == "n_vor":
		vor_t = -float(d[0])
		vor_i = 0
		return
	if d[1]:
		anschlag(int(d[0]), 700)
		return
	ton("creak", _rohr_ort(int(d[0])), 2.0, 1.8)
	if int(d[2]) == main._my_id() and not headless:
		main.notify_local("Quietsch! Das war ein anderes Rohr. Die Orgel spielt es dir noch einmal vor.")


func _vorspielen(delta: float) -> void:
	gehoert += delta
	if not _spielt_vor():
		return
	vor_t += delta
	gehoert = 0.0
	var l := _stueck()
	while vor_i < l.size() and vor_t >= vor_i * VOR_TON:
		anschlag(l[vor_i], int(VOR_TON * 1000.0))
		vor_i += 1
	if vor_t >= l.size() * VOR_TON:
		vor_t = -99.0


func wd_bild(_delta: float) -> void:
	if _spielt_vor() or gehoert <= 14.0:
		if not _spielt_vor() and blick_i >= 0:  # das Rohr, das man gerade anschaut
			schein.position = rohre[blick_i].position + Vector3(0, 2.0, -0.8)
			schein.light_energy = 3.0
			rohre[blick_i].scale *= Vector3(1.12, 1.03, 1.12)
			strahlen[blick_i].visible = true
	elif fmod(uhr, 4.0) < 1.4:  # sie summt leise vor sich hin und lockt
		var i := int(fmod(uhr, 4.0) * 5.0) % 7
		leucht[i] = maxf(leucht[i], 0.5)


func wd_spielen() -> void:
	main.local_player.global_position = welt(_tasten_ort())
	gross = 0.0
	bitte(1, "n_hoer", 0)
	lauf(60.0)
	srv.clear()
	bitte(1, "n_rohr", (_stueck()[0] + 1) % 7)  # falsch: noch einmal von vorn
	if wd_zahl(1) != 0 or not _spielt_vor():
		return
	for s in STUECKE:
		var l := _stueck()
		lauf(60.0)
		if l.size() != 3 + s:
			return
		for i in l:
			srv.clear()
			bitte(1, "n_rohr", i)


# ---------------------------------------------------------------- Update 180: selbst spielen

func _cm() -> Node:
	return main.funktionen.campmusik


func _tasten_ort() -> Vector3:
	return Vector3(0, 2.2, 0.6)


## Taste 0 bis 7: ein Rohr leuchtet, beim hohen C die beiden äußeren
func anschlag(k: int, dauer: int) -> void:
	for i in ([0, 6] if k >= 7 else [clampi(k, 0, 6)]):
		leucht[i] = 1.0
		if node and not headless:
			main.chips(rohre[i].global_position + Vector3(0, HOEHEN[i], 0), _cm().FARBEN[i], 6)
	_cm().klinge(_cm().ORGEL, _cm().NOTEN[clampi(k, 0, 7)], welt(Vector3(-2.7 + mini(k, 6) * 0.9, 3.0, 0.8)), 1.0, dauer)


## campmusik.ton: Spieler s hat eine Taste gedrückt (alle Rechner)
func getippt(s: int, k: int) -> void:
	if not fertig() or not bei(s, mitte(), 12.0):
		return
	anschlag(k, 900)
	if multiplayer.is_server():
		getippt_n[s] = int(getippt_n.get(s, 0)) + 1
		if getippt_n[s] == GENUG:
			sp.lohn(s, z, 5.0, "kristall", 1, 1, "Die Orgel mag dein Lied. Etwas Glitzerndes fällt heraus!")
		elif getippt_n[s] > GENUG * 4:
			getippt_n[s] = 0


func spielt_lied() -> bool:
	return not lied.is_empty()


func wieder() -> Array:
	if _cm() == null or _cm().ich >= 0 or gross > 0.0 or spielt_lied():
		return []
	return ["w_orgel"] if schaut(welt(_tasten_ort()), REICH, 0.6) else []


func wieder_satz(_t: Array) -> String:
	return "[E] An die Kristall-Orgel setzen"


func wieder_tun(_t: Array) -> void:
	main.funktionen.spaetfenster.auf(self, welt(_tasten_ort()))


func fenster(body: Node) -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "KRISTALL-ORGEL"
	g.kachel(body, "sz_24", g.GOLD, "Selbst spielen", "Jeder Ton schickt einen bunten Strahl in den Himmel. Du kannst dein Lied auch aufnehmen.", [["Spielen", true, func(): _cm().nehmen(_cm().ORGEL)]], "card_max", -1, true)
	g.kachel(body, "sz_24", Color(0.7, 0.9, 1.0), "Das große Lied der Orgel", "Sie spielt es von allein, und der ganze Wald leuchtet.", [["Anhören", true, func():
		main.open_overlay("")
		sp.req.rpc_id(1, z, "w_show", 0)]], "card", -1, true)
	g.leiste(body, "Eure Lieder")
	var l: Array = _cm().eigene()
	if l.is_empty():
		g.hinweis(body, "Noch kein eigenes Lied. Spiel selbst und nimm eins auf. Zu Hause am Trichter kann es dann auch die Band.")
	for i in l.size():
		g.kachel(body, "mu_trichter", _cm().FARBEN[i % 8], str(l[i].t), "von %s, gespielt auf: %s" % [g.roh(str(l[i].by)), _cm().instr_name(int(l[i].i))], [["Orgel, spiel das!", true, func():
			main.open_overlay("")
			sp.req.rpc_id(1, z, "w_lied", i)]], "card", -1, true)


func wieder_bitte(p: int, was: String, i: int) -> void:
	if not bei(p, mitte(), 14.0) or gross > 0.0 or spielt_lied():
		return
	if was == "w_show":
		sp.fx.rpc(z, "w_show", [])
	elif was == "w_lied":
		var l: Array = _cm().eigene()
		if i < 0:
			i = l.size() - 1
		if i >= 0 and i < l.size():
			sp.fx.rpc(z, "w_lied", [PackedInt32Array(l[i].n), int(l[i].i) == _cm().TROMMEL])


func wieder_fx(was: String, d: Array) -> void:
	if was.begins_with("n_"):
		wd_fx(was, d)
	elif was == "w_show":
		gross = 14.0
		ton("sz_stern", mitte(), 4.0, 0.9)
	elif was == "w_lied":
		lied = d[0]
		lied_trommel = d[1]
		lied_i = 0
		lied_t = -600.0


## Das Lied läuft auf jedem Rechner für sich, auch wenn hier niemand steht
func lauf(delta: float) -> void:
	if node == null:
		gross = maxf(0.0, gross - delta)
	_vorspielen(delta)
	if lied.is_empty():
		return
	lied_t += delta * 1000.0
	while lied_i < lied.size() and lied[lied_i + 1] * _cm().ACHTEL <= lied_t:
		anschlag(lied[lied_i] if lied_trommel else _cm().NOTEN.find(lied[lied_i]), int(lied[lied_i + 2] * _cm().ACHTEL))
		lied_i += 3
	if lied_i >= lied.size():
		lied = PackedInt32Array()


func selbsttest() -> Array:
	var f := super()
	var d := daten()
	var er0: Dictionary = d.get("er", {}).duplicate(true)
	var lieder = main.prog.get("eigene_lieder")
	var wo_: Vector3 = main.local_player.global_position
	setze_er(3, 0)
	main.local_player.global_position = welt(_tasten_ort())
	var n := []
	for k in 8:
		n.append_array([_cm().NOTEN[k], k * 2, 1])
	main.prog["eigene_lieder"] = [{"t": "x", "by": "x", "i": _cm().ORGEL, "n": n}]
	if not _cm().gueltig(_cm().ORGEL, PackedInt32Array(n)) or _cm().instr_name(_cm().ORGEL) == "":
		f.append("orgel instrument")
	bitte(1, "w_lied", -1)
	if not spielt_lied():
		f.append("orgel lied")
	lauf(0.7)
	if leucht[0] < 1.0 or lied_i != 3:
		f.append("orgel ton %d" % lied_i)
	lauf(60.0)
	if spielt_lied() or leucht[6] < 1.0:
		f.append("orgel ende")
	bitte(1, "w_show", 0)
	if gross <= 0.0:
		f.append("orgel show")
	gross = 0.0
	_cm().halten(_cm().ORGEL)
	getippt_n = {}
	for k in GENUG:
		_cm().ton_ms.clear()
		_cm().ton(k % 8, 400)
	if main.funktionen.heute_frei(1, "spaet24", 1):
		f.append("orgel lohn")
	_cm().halten(-1)
	leucht = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	main.local_player.global_position = wo_
	d["er"] = er0
	if lieder == null:
		main.prog.erase("eigene_lieder")
	else:
		main.prog["eigene_lieder"] = lieder
	return f


func bilder() -> Array:
	return [["_nach", 0.86, P(6, 11.0, 0.3), Vector3(0, 3.0, 0), 0.08, func():
		_stell(3)
		gross = 0.0
		daten()["wd"] = {"24": [WD_NOETIG, [1, 0]]}
		gehoert = 0.0
		vor_t = 0.0
		vor_i = 0
		await get_tree().create_timer(0.75).timeout], ["_selbst", 0.86, P(14, 6.2, 0.7), Vector3(0, 3.4, 0), 0.1, _selbst], ["_fenster", 0.45, P(6, 9.0, 0.3), Vector3(0, 3.0, 0), 0.1, func():
		_stell(3)
		gross = 0.0
		main.prog["eigene_lieder"] = [{"t": "Mondschein-Säge", "by": "Lena", "i": 36, "n": [60, 0, 2]}]
		await main.funktionen.spaetfenster.zeig(self, welt(_tasten_ort())), true],["", 0.45, P(6, 12.0, 0.3), Vector3(0, 3.0, 0), 0.08, _stell.bind(0)], ["_spielt", 0.0, P(8, 13.0, 0.3), Vector3(0, 3.6, 0), 0.12, _stell.bind(3)]]


func _selbst() -> void:
	_stell(3)
	gross = 0.0
	preload("res://figuren.gd").bauen(main, node, "holz", Vector3(0, 0.66, 0.3), PI, 3)
	leucht = [0.9, 0.0, 1.0, 0.0, 0.8, 0.0, 1.0]
	lied = PackedInt32Array()
	for k in 60:
		lied.append_array([_cm().NOTEN[[0, 2, 4, 6][k % 4]], k, 1])
	lied_i = 0
	lied_t = 0.0


func _stell(k: int) -> void:
	setze_er(k, 0)
	gross = 14.0 if k == 3 else 0.0
	for i in 7:
		waechst[i] = 1.0 if _da(i) else 0.0
	for b in buesche:
		b.scale = Vector3.ONE if k == 3 else Vector3.ONE * 0.01
