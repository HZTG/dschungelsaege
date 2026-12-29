extends "res://talspiel.gd"
## Runde 215 (Idee 27): das Seifenkisten-Rennen vom Kullerberg. In der Werkstatt baut ihr aus Holz Teile, jeder steckt sich seinen Wagen zusammen.
## Oben am Berg geht es los: lenken, Seife sammeln, schieben lassen, rempeln, über Schanzen, durch die Abkürzung. Mitfahrer bis sechs, freie Plätze bis vier
## bekommen Affen. Allein geht auch die Zeitfahrt gegen Geister, am Anfang fährt dort Opa Ewald von 1962.
## Jeder rechnet den eigenen Wagen (kistenwagen.gd) und schickt ihn 14-mal je Sekunde, andere laufen weich hinterher. Der Host rechnet die Affen und prüft die Zeiten.
## prog.kuller: teil {Teil: schon geliefertes Holz}, wagen {Name: [vier Teile]}, pokal {Name: [Gold, Silber, Bronze]}, zeit {Name: Sekunden}, geist {Name: [Sekunden, Teile, Fahrt]}

const BAHN := preload("res://kistenbahn.gd")
const WAGEN := preload("res://kistenwagen.gd")
const AFFEN := [["Bobo", 0.55, [1, 0, 0, 4]], ["Fips", 0.72, [3, 1, 0, 1]], ["Mango", 0.86, [2, 3, 1, 2]]]
const OPA := "Opa Ewald (1962)"
const START_S := 4.0
const TAKT := 0.07
const GEIST_S := 0.25
const GEISTER := 5             # so viele Fahrten merkt sich die Welt
const SITZ := Vector3(0, 0.12, 0.35)
const RENN_MAX := 170.0
const TAFEL := Vector3(6.2, 0, -1.2)
const PODEST := Vector3(-9.0, 0, -12.0)
const STUFEN := [Vector3(0, 1.05, 0), Vector3(-1.35, 0.73, 0), Vector3(1.35, 0.47, 0)]
const JUBEL := ["Schneller! SCHNELLER!", "Achtung, Huhn!", "Ich halte zur Banane!", "Bremsen ist was für Bretter!"]

var modus := 0                 # 0 Rennen, 1 Zeitfahrt
var modus_neu := 0
var wagen: Array = []          # Node3D aus kistenwagen.gd, gleiche Reihenfolge wie d[1]
var dinge: Array = []
var dinge_n: Array = []        # Bild
var tag_da := -1
var strecke_n: Node3D
var stand_n: Node3D            # mein Wagen in der Werkstatt
var stand_c: Array = []
var stand_w: Node3D
var regal_n: Node3D
var tafel_l: Label3D
var publikum: Array = []
var fahrer: Array = []         # Affen im Wagen, null = Spieler
var treppe: Array = []         # Affen auf dem Podest
var geister: Array = []        # [{n, w, z: Zeiten, p: Fahrt}]
var will_schub := false
var los_t := -9.0              # wann ich vor dem Start gedrückt habe
var ziel_zeit := -1.0
var send_t := 0.0
var spur := PackedByteArray()  # meine Fahrt für die Geister
var spur_t := 0.0
var fertig := {}               # Host: Nummer -> Zeit
var erster := -1.0
var weit_von := {}             # Host: Nummer -> Fortschritt
var rempel_t := {}
var platz_da := 1
var zaehl := 9
var kam_da := false
var alleine := false           # Prüfung: der eigene Wagen lenkt von allein


func _init() -> void:
	ort = Vector3(-20, 0, 20)
	ort_ry = 0.0
	weit = 14.0
	platz = 6
	titel = "Seifenkisten-Rennen"
	process_priority = 6


func _t(nm: String, p: Vector3, e: Node3D) -> MeshInstance3D:
	return fk.kullertal.stueck(nm, p, e)


# ---------------------------------------------------------------- Bauen

func aufbau() -> void:
	tag_da = -1
	dinge_n = []
	stand_c = []
	stand_w = null
	publikum = []
	kam_da = false
	modell("KuWerkstatt")
	var kasten := [[Vector3(5.2, 2.5, 0.3), Vector3(0, 1.2, 1.95)], [Vector3(1.8, 1.0, 0.8), Vector3(-1.5, 0.5, 1.5)]]
	stand_n = gelenk(Vector3(0.6, 0.16, -0.5))
	stand_n.rotation.y = 0.9
	regal_n = gelenk(Vector3(-5.2, 0, 1.4))
	modell("KuRegal", Vector3.ZERO, regal_n)
	kasten.append([Vector3(3.4, 2.5, 0.7), Vector3(-5.2, 1.2, 1.4)])
	fk.schild(node, tr("WERKSTATT"), Vector3(0, 2.75, -2.2), 70, Color(1, 0.95, 0.84))
	var t := modell("PoSchild", TAFEL, node, 1.35, -0.35)
	tafel_l = fk.schild(t, "", Vector3(0, 1.5, -0.08), 24, Color(0.24, 0.13, 0.05))
	kasten.append([Vector3(3.4, 2.8, 0.5), TAFEL + Vector3(0, 1.4, 0)])
	fk.kollision(node, kasten)
	var po := modell("KuPodest", PODEST, node, 1.0, 0.0)
	po.name = "Podest"
	fk.kollision(node, [[Vector3(4.0, 0.6, 1.2), PODEST + Vector3(0, 0.3, 0)]])
	# Straße: Start, Ziel, Tribüne. Der Boden der Strecke zählt ab der Talmitte
	strecke_n = Node3D.new()
	node.get_parent().add_child(strecke_n)
	for a in [[10.0, "START"], [BAHN.ziel(), "ZIEL"]]:
		var b := _t("KuBogen", Vector3.ZERO, strecke_n)
		b.transform = BAHN.lage(a[0])
		b.basis = Basis(Vector3.UP, b.basis.get_euler().y)
		b.visibility_range_end = 0.0
		for s in [0.0, PI]:
			var l: Label3D = fk.schild(b, tr(a[1]), Vector3(0, 4.75, -0.13 if s == 0.0 else 0.13), 150, Color(0.75, 0.2, 0.14), PI - s)
			l.visibility_range_end = 140.0
	for k in 2:
		var l: Transform3D = BAHN.lage(BAHN.ziel() - 6.0 - k * 8.0, 9.0)
		var tb := _t("KuTribuene", Vector3(l.origin.x, 0, l.origin.z), strecke_n)
		tb.rotation.y = l.basis.get_euler().y - PI * 0.5
		if headless:
			continue
		for i in 3:
			var f: Dictionary = FIG.bauen(main, tb, "affe" if (i + k) % 3 else "kapi", Vector3(-1.8 + i * 1.8, 0.5, 0.0), 0.0)
			publikum.append(f)
	for e in [[BAHN.ab_von - 7.0, "ABKÜRZUNG", -5.6]]:
		var l: Transform3D = BAHN.lage(e[0], e[2])
		var sch := _t("PoSchild", l.origin + Vector3(0, -0.4, 0), strecke_n)
		sch.rotation.y = l.basis.get_euler().y + PI
		fk.schild(sch, tr(e[1]), Vector3(0, 1.62, -0.08), 62, Color(0.75, 0.2, 0.14))
		fk.schild(sch, tr("Eng! Matschig! Schnell!"), Vector3(0, 1.2, -0.08), 34, Color(0.24, 0.13, 0.05))
	var fels := _t("HiFels", Vector3.ZERO, strecke_n)   # das Felsentor der Abkürzung
	fels.transform = BAHN.lage(20.0, 0.0, true)
	fels.position.y -= 0.9
	_dinge()
	_tafel()
	if phase == "rennen":
		if wagen.is_empty():
			_wagen_bauen()
		else:   # der Host rechnet das Rennen auch, wenn er nicht im Tal ist
			_wagen_bilder()


func _dinge() -> void:
	var tag: int = int(d[2]) if phase == "rennen" and d.size() > 2 else int(main.draussen.klima.tage())
	if tag == tag_da:
		return
	tag_da = tag
	dinge = BAHN.dinge(tag)
	for n in dinge_n:
		if is_instance_valid(n):
			n.queue_free()
	dinge_n = []
	if headless or node == null:
		return
	for e in dinge:
		var mi := _t(e.a, Vector3.ZERO, strecke_n)
		mi.transform = BAHN.lage(e.s, e.q, e.ab)
		mi.visibility_range_end = 130.0
		dinge_n.append(mi)


func _tafel() -> void:
	if tafel_l == null or not is_instance_valid(tafel_l):
		return
	var z: Dictionary = weiss("zeit", {})
	var l := z.keys()
	l.sort_custom(func(a, b): return float(z[a]) < float(z[b]))
	var t := tr("BESTZEITEN") + "   (" + tr(BAHN.TAGE[int(main.draussen.klima.tage()) % 4]) + ")"
	for i in mini(4, l.size()):
		t += "\n%d.  %s   %.1f s" % [i + 1, str(l[i]).left(14), float(z[l[i]])]
	if l.is_empty():
		t += "\n" + tr("Noch niemand. Trau dich!")
	tafel_l.text = t
	for c in regal_n.get_children():
		if c.has_meta("pokal"):
			c.queue_free()
	var p: Array = weiss("pokal", {}).get(main._pname(ich_id()), [0, 0, 0])
	for r in 3:
		for i in mini(int(p[r]), 7):
			var k := modell("KuPokal0", Vector3(-1.35 + i * 0.45, [1.8, 1.1, 0.4][r], -0.02), regal_n)
			k.material_override = fk.mat([Color(1.0, 0.78, 0.22), Color(0.82, 0.86, 0.9), Color(0.82, 0.5, 0.28)][r])
			k.set_meta("pokal", true)


func mein_wagen() -> Array:
	var c: Variant = weiss("wagen", {}).get(main._pname(ich_id()))
	return c if WAGEN.gueltig(c) else [0, 0, 0, 0]


func hat_teil(i: int, k: int) -> bool:
	return WAGEN.TEILE[i][k][2] == 0 or int(weiss("teil", {}).get("%d%d" % [i, k], 0)) >= WAGEN.TEILE[i][k][2]


# ---------------------------------------------------------------- Werkstatt

@rpc("any_peer", "call_local", "reliable")
func req_teil(i: int, k: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or i < 0 or i > 3 or k < 0 or k >= WAGEN.TEILE[i].size() or not da(s) or main._player(s) == null:
		return
	if not hat_teil(i, k):
		var schl := "%d%d" % [i, k]
		var t: Dictionary = weiss("teil", {}).duplicate()
		var fehlt: int = WAGEN.TEILE[i][k][2] - int(t.get(schl, 0))
		var n: int = fk.badehaus.holz_nehmen(s, fehlt)
		if n == 0:
			main._tell(s, tr("Dafür fehlen noch %d Stämme.") % fehlt)
			return
		t[schl] = int(t.get(schl, 0)) + n
		merken("teil", t)
		bau_fx.rpc(n)
		if n < fehlt:
			main._tell(s, tr("%d Stämme geliefert. Es fehlen noch %d.") % [n, fehlt - n])
			return
		main._send_team(0, tr("Neues Teil für eure Seifenkisten: %s!") % tr(WAGEN.TEILE[i][k][0]))
	var w: Dictionary = weiss("wagen", {}).duplicate()
	var c: Array = w.get(main._pname(s), [0, 0, 0, 0])
	c = c.duplicate() if WAGEN.gueltig(c) else [0, 0, 0, 0]
	c[i] = k
	w[main._pname(s)] = c
	merken("wagen", w)


@rpc("authority", "call_local", "reliable")
func bau_fx(_n: int) -> void:
	ton("hammer", Vector3(0.6, 1, -0.5))
	ton("hk_holz", Vector3(0.6, 1, -0.5), -3.0)
	if node and not headless:
		main.chips(node.to_global(Vector3(0.6, 1.0, -0.5)), Color(0.8, 0.6, 0.35), 18)


func fill() -> void:
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "SEIFENKISTEN"
	var ra: GridContainer = g.raster(o, 2)
	var z: Dictionary = weiss("zeit", {})
	var ich: String = main._pname(ich_id())
	g.kachel(ra, "f_pokal", g.GOLD, "Rennen", "Alle im Tal können mitfahren. Freie Wagen nehmen die Affen.", [["Zum Start!" if phase == "" else "Mitfahren!", phase in ["", "warte"] and not bin_dabei(), func():
		main.open_overlay("")
		(req_los if phase == "" else req_mit).rpc_id(1, 0)]])
	g.kachel(ra, "u_zeit", g.GOLD, "Zeitfahrt", tr("Du allein gegen die Geister der schnellsten Fahrten.") + (" " + tr("Deine Bestzeit: %.1f s") % float(z[ich]) if z.has(ich) else ""), [["Losfahren", phase == "", func():
		main.open_overlay("")
		req_los.rpc_id(1, 1)]])
	var c := mein_wagen()
	for i in 4:
		g.leiste(o, ["Rumpf", "Räder", "Lenkung", "Quatsch"][i])
		var r: GridContainer = g.raster(o, 2)
		for k in WAGEN.TEILE[i].size():
			var e: Array = WAGEN.TEILE[i][k]
			var da_: bool = hat_teil(i, k)
			var fehlt: int = e[2] - int(weiss("teil", {}).get("%d%d" % [i, k], 0))
			g.kachel(r, "", g.GOLD, e[0], tr(e[3]) + ("" if da_ else "\n[b]" + tr("Kostet noch %d Stämme.") % fehlt + "[/b]"),
				[["Eingebaut" if c[i] == k else ("Einbauen" if da_ else "Bauen"), c[i] != k, func(): req_teil.rpc_id(1, i, k)]])


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_los(m: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "" or not da(s) or fk.kullertal.beschaeftigt(s, self):
		return
	modus_neu = clampi(m, 0, 1)
	if modus_neu == 1:
		spieler = [s]
		los()
	else:
		req_dazu()


@rpc("any_peer", "call_local", "reliable")
func req_mit(_m: int) -> void:
	req_dazu()


func los() -> void:
	var wer := spieler.duplicate()
	wer.shuffle()
	var plaetze := []
	for s in wer:
		var c: Variant = weiss("wagen", {}).get(main._pname(s))
		plaetze.append([s, main._pname(s), c if WAGEN.gueltig(c) else [0, 0, 0, 0]])
	var i := 0
	while modus_neu == 0 and plaetze.size() < 4 and i < 3:
		plaetze.push_front([-1 - i, AFFEN[i][0], AFFEN[i][2]])
		i += 1
	fertig = {}
	erster = -1.0
	weit_von = {}
	setze("rennen", spieler, [modus_neu, plaetze, int(main.draussen.klima.tage())], -START_S)
	modus_neu = 0


func host(_delta: float) -> void:
	match phase:
		"rennen":
			var offen_ := 0
			for i in d[1].size():
				if d[1][i][0] in spieler and not fertig.has(i):
					offen_ += 1
			if offen_ == 0 and uhr > 1.0 or erster > 0.0 and uhr > erster + 30.0 or uhr > RENN_MAX:
				_ergebnis()
		"ende":
			if uhr > 12.0:
				setze("", [], [])


func _ergebnis() -> void:
	var l := []
	for i in d[1].size():
		l.append([i, float(fertig.get(i, -1.0)), wagen[i].weg() if i < wagen.size() and is_instance_valid(wagen[i]) else 0.0])
	l.sort_custom(func(a, b): return (a[1] if a[1] > 0.0 else 9999.0 - a[2]) < (b[1] if b[1] > 0.0 else 9999.0 - b[2]))
	var aus := []
	var pokale: Dictionary = weiss("pokal", {}).duplicate(true)
	for k in l.size():
		var pl: Array = d[1][l[k][0]]
		aus.append([pl[0], pl[1], l[k][1]])
		if pl[0] in spieler and l[k][1] > 0.0 and int(d[0]) == 0:
			if k < 3:
				var p: Array = pokale.get(pl[1], [0, 0, 0])
				p[k] = int(p[k]) + 1
				pokale[pl[1]] = p
			lohn(pl[0], "seifenkiste", [4.0, 3.0, 2.0, 1.0][mini(k, 3)], ["Gewonnen! Der goldene Pokal steht im Regal.", "Zweiter Platz! Silber glänzt auch.", "Dritter Platz, ein Pokal mit Beulen.", "Im Ziel, und alle Räder sind noch dran!"][mini(k, 3)])
	if int(d[0]) == 0:
		merken("pokal", pokale)
	setze("ende", spieler, [d[0], aus])


## Host: jemand ist im Ziel. Die Uhr läuft bei jedem selbst, sie muss zur Uhr vom Host passen
@rpc("any_peer", "call_local", "reliable")
func req_ziel(zeit: float, fahrt: PackedByteArray) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "rennen" or not is_finite(zeit):
		return
	var i := nummer(s)
	if i < 0 or fertig.has(i) or zeit < 25.0 or absf(zeit - uhr) > 3.0 or s != 1 and float(weit_von.get(i, 0.0)) < BAHN.ziel() - 60.0:
		return
	_im_ziel(i, zeit)
	var nm: String = d[1][i][1]
	var z: Dictionary = weiss("zeit", {}).duplicate()
	if float(z.get(nm, 999.0)) <= zeit:
		return
	z[nm] = snappedf(zeit, 0.01)
	var war: float = z.keys().filter(func(n): return n != nm).map(func(n): return float(z[n])).reduce(func(a, b): return minf(a, b), 999.0)
	merken("zeit", z)
	if zeit < war:
		main._send_team(0, tr("Neuer Strecken-Rekord: %s mit %.1f Sekunden!") % [nm, zeit])
	else:
		main._tell(s, tr("Neue eigene Bestzeit: %.1f Sekunden!") % zeit)
	if fahrt.size() >= 200 and fahrt.size() <= 4000 and fahrt.size() % 4 == 0:
		var g: Dictionary = weiss("geist", {}).duplicate()
		g[nm] = [snappedf(zeit, 0.01), d[1][i][2], Marshalls.raw_to_base64(fahrt.compress(FileAccess.COMPRESSION_DEFLATE)), fahrt.size()]
		while g.size() > GEISTER:
			var lahm: String = g.keys().reduce(func(a, b): return a if float(g[a][0]) > float(g[b][0]) else b)
			g.erase(lahm)
		merken("geist", g)


func _im_ziel(i: int, zeit: float) -> void:
	fertig[i] = zeit
	if erster < 0.0:
		erster = zeit
	ziel_fx.rpc(i, zeit, fertig.size())


@rpc("authority", "call_local", "reliable")
func ziel_fx(i: int, zeit: float, platz_: int) -> void:
	if i < wagen.size():
		wagen[i].zeit = zeit
	if node == null or headless or d.size() < 2 or i >= d[1].size():
		return
	var o := welt_b(BAHN.lage(BAHN.ziel()).origin + Vector3(0, 4.0, 0))
	main.float_text(o, "%d.  %s" % [platz_, d[1][i][1]], Color(1, 0.86, 0.35), 110)
	main.play_sfx("applaus", o, 0.0)
	if platz_ == 1:
		main.confetti_at(o)
		main.play_sfx("fanfare", o, -2.0)


# ---------------------------------------------------------------- Netz

func nummer(s: int) -> int:
	if phase != "rennen":
		return -1
	for i in d[1].size():
		if d[1][i][0] == s:
			return i
	return -1


func meiner() -> Node3D:
	var i := nummer(ich_id())
	return wagen[i] if i >= 0 and i < wagen.size() and bin_dabei() else null


@rpc("any_peer", "call_remote", "unreliable_ordered")
func wagen_da(i: int, a: PackedFloat32Array) -> void:
	var s: int = multiplayer.get_remote_sender_id()
	if phase != "rennen" or i < 0 or i >= wagen.size() or not (d[1][i][0] == s or s == 1 and d[1][i][0] < 0):
		return
	wagen[i].hoere(a)
	if multiplayer.is_server():
		weit_von[i] = maxf(float(weit_von.get(i, 0.0)), wagen[i].weg())


@rpc("any_peer", "call_remote", "reliable")
func gerempelt(seite: float, staerke: float) -> void:
	var m := meiner()
	var von := nummer(multiplayer.get_remote_sender_id())
	if m == null or not is_finite(seite) or not is_finite(staerke) or von < 0 and multiplayer.get_remote_sender_id() != 1 or Time.get_ticks_msec() < int(rempel_t.get("ich%d" % von, 0)):
		return
	rempel_t["ich%d" % von] = Time.get_ticks_msec() + 400
	m.stoss(signf(seite), clampf(staerke, 0.0, 9.0))
	_rumms(m)


func _rumms(w: Node3D) -> void:
	if headless or node == null:
		return
	main.play_sfx("hk_krach", w.global_position, -4.0, randf_range(0.9, 1.2))
	main.chips(w.global_position + Vector3(0, 0.6, 0), Color(0.75, 0.55, 0.3), 7)
	if w == meiner():
		main.local_player.shake(0.25)


# ---------------------------------------------------------------- Rennen, bei allen

func welt_b(p: Vector3) -> Vector3:
	return fk.kullertal.M + p


func neu(war: String) -> void:
	if phase == "rennen" and war != "rennen":
		modus = int(d[0])
		ziel_zeit = -1.0
		will_schub = false
		los_t = -9.0
		spur = PackedByteArray()
		spur_t = 0.0
		rempel_t = {}
		zaehl = 9
		platz_da = 1
		kam_da = false
		if node or multiplayer.is_server():
			_dinge()
			_wagen_bauen()
			if node and bin_dabei():
				fk.feld.nimm(self, true)
				main.local_player.velocity = Vector3.ZERO
	elif phase != "rennen":
		if war == "rennen":
			_weg_damit()
			if node and phase == "ende":
				_affen_treppe()
			if node and bin_dabei():
				_siegerplatz()
				main.play_sfx("fanfare", null, -4.0)
		if phase == "":
			_weg_damit()
		if phase == "" and fk.feld.wer == self:
			fk.feld.lass(self)
		if node:
			_tafel()


func gegangen(_s: int) -> void:
	pass


func _weg_damit() -> void:
	for w in wagen:
		if is_instance_valid(w):
			w.queue_free()
	for g in geister:
		g.w.queue_free()
	wagen = []
	geister = []
	fahrer = []
	for a in treppe:
		if is_instance_valid(a.n):   # das Tal kann schon weg sein
			a.n.queue_free()
	treppe = []
	for s in spieler:
		var p = main._player(s)
		if p:
			p.model.rotation = Vector3(0, p.model.rotation.y, 0)
			p.leg_l.rotation.x = 0.0
			p.leg_r.rotation.x = 0.0


## Die Wagen hängen nicht am Tal: der Host braucht sie auch, wenn er im Wald ist. Dann haben sie kein Bild
func _wagen_bauen() -> void:
	_weg_damit()
	for i in d[1].size():
		var w: Node3D = WAGEN.new()
		add_child(w)
		w.setze(d[1][i][2])
		w.s = 7.6 - (i / 2) * 2.9
		w.q = -1.5 if i % 2 == 0 else 1.5
		w.transform = w.lage()
		wagen.append(w)
	if node:
		_wagen_bilder()
	if int(d[0]) == 1 and node:
		_geister_holen()


func _wagen_bilder() -> void:
	fahrer = []
	for i in wagen.size():
		fahrer.append(null)
		if headless:
			continue
		wagen[i].bauen(_t)
		if d[1][i][0] < 0:
			fahrer[i] = FIG.bauen(main, wagen[i].bau, "affe", SITZ + Vector3(0, 0.12, 0), 0.0)
			fahrer[i].bein_l.rotation.x = 1.4
			fahrer[i].bein_r.rotation.x = 1.4


## Der Rekord, die eigene beste Fahrt und immer Opa Ewald
func _geister_holen() -> void:
	var g: Dictionary = weiss("geist", {})
	var ich: String = main._pname(ich_id())
	var l := g.keys().filter(func(n): return g[n] is Array and g[n].size() == 4 and WAGEN.gueltig(g[n][1]) and g[n][2] is String)
	l.sort_custom(func(a, b): return float(g[a][0]) < float(g[b][0]))
	var wer := []
	if not l.is_empty():
		wer.append(l[0])
	if ich in l and not ich in wer:
		wer.append(ich)
	for n in wer:
		var p := Marshalls.base64_to_raw(g[n][2]).decompress(clampi(int(g[n][3]), 4, 4000), FileAccess.COMPRESSION_DEFLATE)
		if p.size() >= 200:
			_geist_dazu(n, g[n][1], p)
	_geist_dazu(OPA, [0, 0, 0, 0], opa())


func _geist_dazu(nm: String, c: Array, p: PackedByteArray) -> void:
	var w: Node3D = WAGEN.new()
	add_child(w)
	w.setze(c)
	geister.append({"n": nm, "w": w, "p": p})
	if headless:
		return
	w.bauen(_t)
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.75, 0.92, 1.0, 0.34)
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for m in w.find_children("*", "MeshInstance3D", true, false):
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fk.blase(w, 2.4).text = nm


## Opa fährt die Kiste von damals: gerechnet, nicht gespeichert
func opa() -> PackedByteArray:
	var w: Node3D = WAGEN.new()
	w.setze([0, 0, 0, 0])
	w.s = 7.6
	seed(1962 + tag_da)
	var p := PackedByteArray()
	var t := 0.0
	while t < 110.0 and w.s < BAHN.lang() - 3.0:
		if fmod(t, GEIST_S) < 0.05:
			p.append_array(probe_von(w))
		w.schritt(0.05, w.denke(0.05, dinge, t, 0.5), w.seife > 0.6, dinge, t)
		t += 0.05
	randomize()
	w.free()
	return p


## Vier Byte: Meter (zwei), quer, Höhe mit Abkürzung im letzten Bit
static func probe_von(w: Node3D) -> PackedByteArray:
	var m := int(clampf(w.s, 0.0, 800.0) * 80.0)
	return PackedByteArray([m >> 8, m & 255, int(clampf(w.q * 25.0 + 128.0, 0.0, 255.0)), int(clampf(w.y * 20.0, 0.0, 127.0)) * 2 + int(w.ab)])


static func probe_an(p: PackedByteArray, t: float, w: Node3D) -> void:
	var n := p.size() / 4
	var i := clampi(int(t / GEIST_S), 0, n - 1)
	var k := mini(i + 1, n - 1)
	var u := clampf(t / GEIST_S - i, 0.0, 1.0)
	w.ab = p[i * 4 + 3] % 2 == 1
	if (p[k * 4 + 3] % 2 == 1) != w.ab:
		k = i
	var alt: float = w.s
	w.s = lerpf(p[i * 4] * 256 + p[i * 4 + 1], p[k * 4] * 256 + p[k * 4 + 1], u) / 80.0
	w.q = (lerpf(p[i * 4 + 2], p[k * 4 + 2], u) - 128.0) / 25.0
	w.y = lerpf(p[i * 4 + 3] / 2, p[k * 4 + 3] / 2, u) / 20.0
	w.v = 12.0 if w.s != alt else 0.0


func _process(delta: float) -> void:
	super(delta)
	if main == null or not main.in_game:
		return
	if node == null:
		for w in wagen:   # das Tal ist abgebaut
			if w.bau:
				w.bau.queue_free()
				w.bau = null
	if phase == "rennen" and wagen.size() == d[1].size():
		_fahren(minf(delta, 0.1))


func _fahren(delta: float) -> void:
	var m := meiner()
	var wirt: bool = multiplayer.is_server()
	var vorn := 0.0   # der weiteste Spieler
	for i in wagen.size():
		if d[1][i][0] > 0:
			vorn = maxf(vorn, wagen[i].weg())
	for i in wagen.size():
		var w: Node3D = wagen[i]
		var s: int = d[1][i][0]
		if s < 0 and wirt or w == m:
			if uhr < 0.0:
				continue
			var l := 0.0
			var sch := false
			if w == m and not alleine:
				l = Input.get_axis("move_left", "move_right")
				sch = will_schub
			else:
				var koennen: float = AFFEN[-1 - s][1] if s < 0 else 0.9
				if s < 0:
					w.gummi = clampf(0.955 + (vorn - w.weg()) * 0.0022, 0.9, 1.07)
				l = w.denke(delta, dinge, uhr, koennen)
				sch = w.seife > 0.6
				if s == -2 and not w.ab and w.s > BAHN.ab_von + 1.0 and w.s < BAHN.ab_von + 15.0:   # Fips kennt die Abkürzung
					l = -1.0
			will_schub = false if w == m else will_schub
			for e in w.schritt(delta, l, sch, dinge, uhr):
				_ereignis(w, e, w == m)
			_rempeln(i, w)
			if w.zeit < 0.0 and w.s >= BAHN.ziel() and not w.ab:
				w.zeit = uhr
				if s < 0:
					_im_ziel(i, uhr)
				else:
					ziel_zeit = uhr
					req_ziel.rpc_id(1, uhr, spur)
		else:
			w.folgen(delta)
	if m and uhr >= 0.0 and m.zeit < 0.0:
		spur_t -= delta
		if spur_t <= 0.0:
			spur_t += GEIST_S
			spur.append_array(probe_von(m))
	send_t -= delta
	if send_t <= 0.0 and multiplayer.get_peers().size() > 0:
		send_t = TAKT
		for i in wagen.size():
			if wagen[i] == m or d[1][i][0] < 0 and wirt:
				wagen_da.rpc(i, wagen[i].pack())


## Wagen gegen Wagen: wer rechnet, spürt es sofort, der andere bekommt Bescheid
func _rempeln(i: int, w: Node3D) -> void:
	for k in wagen.size():
		var o: Node3D = wagen[k]
		if k == i or o.ab != w.ab or absf(o.s - w.s) > 1.9 or absf(o.q - w.q) > 1.3 or absf(o.y - w.y) > 0.9:
			continue
		var seite := signf(w.q - o.q) if o.q != w.q else 1.0
		w.q += seite * 0.03
		if o.s > w.s:
			w.v = minf(w.v, o.v + 1.0)
		var paar := "%d-%d" % [i, k]
		if Time.get_ticks_msec() < int(rempel_t.get(paar, 0)):
			continue
		rempel_t[paar] = Time.get_ticks_msec() + 500
		w.stoss(seite, 3.2 * (2.0 if o.w.faust > 0.0 else 1.0))
		o.faust_t = 0.0
		w.faust_t = 0.0
		_rumms(w)
		var staerke: float = 3.2 * w.w.masse * (2.0 if w.w.faust > 0.0 else 1.0)
		if d[1][k][0] > 0 and d[1][k][0] != ich_id():
			gerempelt.rpc_id(d[1][k][0], -seite, staerke)
		elif d[1][k][0] < 0 and multiplayer.is_server():
			o.stoss(-seite, staerke)


func _ereignis(w: Node3D, e: Array, ich: bool) -> void:
	if e[0] == "schub" and w.w.glocke > 0.0:   # bimmel: wer dicht davor fährt, erschrickt
		for k in wagen.size():
			var vor: float = wagen[k].weg() - w.weg()
			if vor > 0.0 and vor < 14.0:
				if d[1][k][0] < 0 and multiplayer.is_server():
					wagen[k].stoss(1.0 if randf() < 0.5 else -1.0, 5.0)
				elif d[1][k][0] > 0 and d[1][k][0] != ich_id():
					gerempelt.rpc_id(d[1][k][0], 1.0 if randf() < 0.5 else -1.0, 5.0)
	if headless or node == null or main.local_player.global_position.distance_to(w.global_position) > 60.0:
		return
	var o: Vector3 = w.global_position
	var laut := -2.0 if ich else -9.0
	match e[0]:
		"schub":
			main.play_sfx("glocke" if w.w.glocke > 0.0 else ("plumps" if w.w.schub > 1.0 else "rakete"), o, laut - 2.0, 1.3)
			main.chips(o - w.global_basis.z * -1.2, Color(0.85, 0.95, 1.0), 14)
		"wand":
			main.play_sfx("hk_rumms", o, laut)
			main.chips(o, Color(0.8, 0.3, 0.25), 6)
		"landung":
			main.play_sfx("bumm", o, laut, 1.2)
			main.chips(o, Color(0.75, 0.58, 0.38), 12)
		"abkuerzung":
			if ich:
				main.float_text(o + Vector3(0, 2.4, 0), tr("Abkürzung!"), Color(1, 0.86, 0.35), 70)
		"HiHuhn":
			main.play_sfx("huhn", o, laut)
			main.chips(o + Vector3(0, 0.8, 0), Color(1, 1, 1), 10)
		"HiKapi":
			main.play_sfx("kapi", o, laut)
			if ich:
				main.float_text(o + Vector3(0, 2.4, 0), tr("Kapi hat Vorfahrt!"), Color(1, 0.86, 0.6), 60)
		"HiHeu":
			main.play_sfx("raschel", o, laut + 3.0)
			main.chips(o + Vector3(0, 0.8, 0), Color(0.95, 0.8, 0.35), 24)
		"HiPilz", "HiSchanze":
			main.play_sfx("boing", o, laut)
		"HiSeife":
			main.play_sfx("blubber", o, laut)
			if ich:
				main.play_sfx("pling", null, -8.0, 1.0 + w.seife * 0.5)
		"HiPfuetze":
			main.play_sfx("platsch", o, laut)
			main.chips(o + Vector3(0, 0.4, 0), Color(0.42, 0.28, 0.16), 18)
		"HiSchaum":
			main.play_sfx("quiek", o, laut, 0.8)
		"KuFass":
			main.play_sfx("fass", o, laut)
	if e[1] >= 0 and e[1] < dinge_n.size() and e[0] in ["HiHeu", "HiSeife", "HiHuhn"]:   # kurz weg
		var n: Node3D = dinge_n[e[1]]
		n.visible = false
		get_tree().create_timer(5.0).timeout.connect(func():
			if is_instance_valid(n):
				n.visible = true)
	if ich and not e[0] in ["HiSeife", "schub", "abkuerzung", "HiHuhn"]:
		main.local_player.shake(0.2)


# ---------------------------------------------------------------- Bild

func bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in publikum.size():
		var f: Dictionary = publikum[i]
		var wild := 1.0 if phase == "rennen" else 0.25
		f.k.position.y = 0.16 * wild * absf(sin(t * 7.0 + i * 1.3))
		if f.has("arm_l") and f.arm_l:
			f.arm_l.rotation.x = 2.6 * wild + 0.4 * sin(t * 9.0 + i)
			f.arm_r.rotation.x = 2.6 * wild - 0.4 * sin(t * 9.0 + i)
	if phase == "rennen" and fmod(t, 7.0) < delta and not publikum.is_empty():
		sagt(publikum.pick_random(), 1.7, tr(JUBEL.pick_random()), 3.0)
	if stand_c != mein_wagen():   # mein Wagen steht in der Werkstatt
		stand_c = mein_wagen()
		if stand_w:
			stand_w.queue_free()
		stand_w = WAGEN.new()
		stand_n.add_child(stand_w)
		stand_w.setze(stand_c)
		stand_w.bauen(_t)
	stand_n.rotation.y += delta * 0.25
	if stand_w.blatt:
		stand_w.blatt.rotation.z += delta * 2.0
	stand_n.visible = phase != "rennen" or not bin_dabei()
	for i in dinge_n.size():
		var e: Dictionary = dinge[i]
		if e.a in ["HiHuhn", "KuFass"]:
			var q0: float = dinge_n[i].get_meta("q", 0.0)
			var q: float = BAHN.quer(e, maxf(uhr, 0.0) if phase == "rennen" else t)
			dinge_n[i].set_meta("q", q)
			dinge_n[i].transform = BAHN.lage(e.s, q, e.ab)
			if e.a == "KuFass":
				dinge_n[i].transform = dinge_n[i].transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.55, 0)) * Transform3D(Basis(Vector3.RIGHT, -q / 0.55), Vector3.ZERO)
			else:
				dinge_n[i].rotation.y += -PI * 0.5 if q > q0 else PI * 0.5
				dinge_n[i].position.y += 0.12 * absf(sin(t * 10.0))
		elif e.a == "HiSeife":
			dinge_n[i].rotation.y = t * 1.5 + i
			dinge_n[i].position.y = BAHN.lage(e.s, e.q, e.ab).origin.y + 0.15 + 0.12 * sin(t * 2.5 + i)
	if phase == "rennen":
		_bild_rennen(delta, t)
	elif phase == "ende" and bin_dabei():
		_bild_ende(delta)
	var zu: bool = phase == "rennen" and (bin_dabei() or fk.feld.wer == self)
	tafel(zu or bin_dabei() and phase != "", 700.0 if not main.mobile else 560.0, 96.0 if phase != "ende" else 70.0 + 34.0 * mini(6, d[1].size()))


func _bild_rennen(delta: float, t: float) -> void:
	if wagen.size() != d[1].size() or fahrer.size() != wagen.size():
		return
	var m := meiner()
	if uhr < 0.4:
		var z := int(ceil(-uhr))
		if z < zaehl and z <= 3:
			zaehl = z
			main.play_sfx("klopf" if z > 0 else "trillerpfeife", null, -2.0, 1.0)
			if z == 0 and m and absf(los_t) < 0.3 and los_t > -9.0:
				m.v = 7.0
				main.notify_local("Perfekter Start!")
	for i in wagen.size():
		var w: Node3D = wagen[i]
		w.zeig(delta, t)
		if w.schub > 0.0 and fmod(t + i * 0.03, 0.08) < delta:
			main.chips(w.global_position + w.global_basis.z * 1.3 + Vector3(0, 0.4, 0), Color(0.9, 0.97, 1.0), 3)
		if fahrer[i]:
			var f: Dictionary = fahrer[i]
			f.arm_l.rotation.x = 2.8 + 0.2 * sin(t * 20.0) if w.y > 0.2 or w.zeit > 0.0 else 1.2 - w.lenk * 0.3
			f.arm_r.rotation.x = 2.8 - 0.2 * sin(t * 20.0) if w.y > 0.2 or w.zeit > 0.0 else 1.2 + w.lenk * 0.3
			f.kopf.rotation.z = w.lenk * 0.25
			continue
		var p = main._player(d[1][i][0])
		if p == null or not d[1][i][0] in spieler:
			continue
		p.global_position = w.global_transform * SITZ
		if p == main.local_player:
			p.velocity = Vector3.ZERO
			p.yaw = w.global_rotation.y
		p.model.rotation = w.bau.global_rotation   # Blick nach vorn, kippt mit dem Wagen
		p.leg_l.rotation.x = 1.35
		p.leg_r.rotation.x = 1.35
		var arm := Vector3(2.7 + 0.2 * sin(t * 20.0), 0, 0) if w.y > 0.2 or w.zeit > 0.0 else Vector3(1.05, 0, 0)
		p.arm_l.rotation = arm
		p.arm_r.rotation = arm
	for g in geister:
		probe_an(g.p, maxf(uhr, 0.0), g.w)
		g.w.zeig(delta, t)
	if m:
		platz_da = 1 + wagen.filter(func(w): return w != m and (w.zeit > 0.0 and (m.zeit < 0.0 or w.zeit < m.zeit) or m.zeit < 0.0 and w.zeit < 0.0 and w.weg() > m.weg())).size()
	if fk.feld.wer == self and fk.feld.kam:
		var ziel: Node3D = m if m else _vorderster()
		_kamera(ziel, delta)


func _vorderster() -> Node3D:
	return wagen.reduce(func(a, b): return a if a.weg() >= b.weg() else b)


func _kamera(w: Node3D, delta: float) -> void:
	var k: Camera3D = fk.feld.kam
	var l: Transform3D = BAHN.lage(w.s, w.q * 0.8, w.ab)
	var vor: Vector3 = BAHN.richtung(w.s + 5.0, w.ab)
	var flach := Vector3(vor.x, 0, vor.z).normalized()
	var o := welt_b(l.origin) + Vector3(0, w.y * 0.6, 0)
	if uhr < -1.2 and w == meiner():   # vor dem Start einmal um den eigenen Wagen herum
		flach = flach.rotated(Vector3.UP, (-uhr - 1.2) * 0.75)
	var ziel := Transform3D(Basis(), o - flach * (5.0 + w.v * 0.05) + Vector3(0, 2.55, 0)).looking_at(o + flach * 5.0 + Vector3(0, 0.7, 0), Vector3.UP)
	k.global_transform = ziel if not kam_da else k.global_transform.interpolate_with(ziel, 1.0 - exp(-delta * 9.0))
	kam_da = true
	k.fov = lerpf(k.fov, 62.0 + clampf(w.v - 10.0, 0.0, 16.0) * 1.3, minf(delta * 4.0, 1.0))


## Affen unter den ersten drei stehen mit auf dem Podest
func _affen_treppe() -> void:
	for i in mini(3, d[1].size()):
		if d[1][i][0] < 0:
			treppe.append(FIG.bauen(main, node, "affe", PODEST + STUFEN[i] - Vector3(0, 0.19, 0), 0.0))   # die Affenfüße sitzen 0,19 über dem Nullpunkt


## Die ersten drei stehen auf dem Podest
func _siegerplatz() -> void:
	var i := -1
	for k in d[1].size():
		if d[1][k][0] == ich_id():
			i = k
	var p: Vector3 = PODEST + (STUFEN[i] if i >= 0 and i < 3 else Vector3(-3.0 + 1.2 * i, 0.1, -2.0))
	var lp = main.local_player
	lp.global_position = welt(p)
	lp.velocity = Vector3.ZERO
	lp.yaw = 0.0
	if i == 0:
		main.confetti_at(welt(p) + Vector3(0, 2.5, 0))


func _bild_ende(delta: float) -> void:
	if fk.feld.wer == self and fk.feld.kam:
		var k: Camera3D = fk.feld.kam
		var o := welt(PODEST)
		k.fov = 50.0
		var ziel := Transform3D(Basis(), o + Vector3(sin(uhr * 0.35) * 2.5, 1.9, -6.8)).looking_at(o + Vector3(0, 2.1 if main.mobile else 0.7, 0), Vector3.UP)
		k.global_transform = ziel if uhr < 0.1 else k.global_transform.interpolate_with(ziel, minf(delta * 5.0, 1.0))
	for e in d[1]:
		var p = main._player(e[0]) if e[0] > 0 else null
		if p and uhr > 0.5:
			p.arm_l.rotation = Vector3(2.7 + 0.3 * sin(uhr * 11.0), 0, 0)
			p.arm_r.rotation = Vector3(2.7 - 0.3 * sin(uhr * 11.0), 0, 0)


# ---------------------------------------------------------------- Steuern

func knopf(c: int, an: bool) -> bool:
	if c in [KEY_SPACE, KEY_E, KEY_W, KEY_UP]:
		if an:
			schieben()
		return true
	return false


func schieben() -> void:
	will_schub = true
	if uhr < 0.3:
		los_t = uhr


func raus() -> void:
	if not bin_dabei():   # nur zugeschaut
		fk.feld.lass(self)
		return
	if phase == "rennen":
		main.local_player.global_position = welt(Vector3(3.0, 0.2, -5.0))
	super()


func finger(t: Control) -> Array:
	var m := meiner()
	if m == null:
		return []
	var gr := Vector2(minf(280.0, t.size.x * 0.22), 180)
	return [t._k("lenk_l", "lu", Vector2(gr.x * 0.5 + 18, -gr.y * 0.5 - 18), 100, "Links", "", {"act": "move_left", "kachel": gr}),
		t._k("lenk_r", "ru", Vector2(-gr.x * 0.5 - 18, -gr.y * 0.5 - 18), 100, "Rechts", "", {"act": "move_right", "kachel": gr}),
		t._k("schub", "ru", Vector2(-gr.x * 0.5 - 18, -gr.y - 98), 66, "Seife!", "", {"tu": schieben, "hell": m.seife >= 0.33 and m.schub <= 0.0, "blass": m.seife < 0.33})]


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mi := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	match phase:
		"warte":
			schrift(c, tr("Gleich geht es auf den Berg. %d dabei") % spieler.size(), Vector2(0, 58), 27, gold, g.x, mi)
		"rennen":
			var m := meiner()
			if m == null:
				schrift(c, tr("Du schaust zu. Vorne: %s") % str(d[1][wagen.find(_vorderster())][1]) if not wagen.is_empty() else "", Vector2(0, 44), 26, gold, g.x, mi)
			elif uhr < 0.0:
				schrift(c, tr("Links und rechts lenken, Seife einsammeln!") if uhr < -2.9 else str(int(ceil(-uhr))), Vector2(0, 46), 25 if uhr < -2.9 else 40, gold, g.x, mi)
			else:
				schrift(c, tr("Platz %d von %d") % [platz_da, wagen.size()] if int(d[0]) == 0 else tr("Zeitfahrt"), Vector2(20, 42), 27, gold)
				schrift(c, "%.1f s" % (m.zeit if m.zeit > 0.0 else uhr), Vector2(0, 42), 27, creme, g.x - 20, HORIZONTAL_ALIGNMENT_RIGHT)
				var r := Rect2(g.x * 0.5 - 90, 22, 180, 22)
				c.draw_rect(r, Color(0, 0, 0, 0.45))
				c.draw_rect(Rect2(r.position, Vector2(180.0 * (m.seife if m.schub <= 0.0 else minf(m.schub / 2.7, 1.0)), 22)), Color(0.55, 0.85, 1.0) if m.schub <= 0.0 else Color(1, 0.6, 0.2))
				c.draw_string(main.font_bold, r.position + Vector2(0, 17), (tr("Seife") if m.seife < 0.33 else (tr("Seife!") if main.mobile else tr("[Leertaste] Schub!"))) if m.schub <= 0.0 else tr("Juhuuu!"), mi, 180, 15, Color.WHITE)
			var y := g.y - 24.0   # wer ist wo auf der Strecke
			c.draw_line(Vector2(24, y), Vector2(g.x - 24, y), Color(0.75, 0.55, 0.34), 6.0)
			for i in wagen.size():
				var x := 24.0 + (g.x - 48.0) * clampf(wagen[i].weg() / BAHN.ziel(), 0.0, 1.0)
				c.draw_circle(Vector2(x, y), 9.0, gold if wagen[i] == m else (Color(0.62, 0.42, 0.3) if d[1][i][0] < 0 else Color(0.45, 0.8, 1.0)))
			for e in geister:
				c.draw_circle(Vector2(24.0 + (g.x - 48.0) * clampf(e.w.weg() / BAHN.ziel(), 0.0, 1.0), y), 7.0, Color(1, 1, 1, 0.6))
		"ende":
			schrift(c, tr("Das Ergebnis"), Vector2(0, 40), 28, gold, g.x, mi)
			for i in mini(6, d[1].size()):
				var e: Array = d[1][i]
				schrift(c, "%d.  %s" % [i + 1, e[1]], Vector2(40, 78 + i * 34), 24, gold if e[0] == ich_id() else creme)
				schrift(c, "%.1f s" % float(e[2]) if e[2] > 0.0 else tr("kullert noch"), Vector2(0, 78 + i * 34), 24, creme, g.x - 40, HORIZONTAL_ALIGNMENT_RIGHT)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if node == null or bin_dabei():
		return []
	if fk.schaut(node.to_global(Vector3(0, 1.0, -0.3)), 5.5, 0.6) or fk.schaut(node.to_global(TAFEL + Vector3(0, 1.7, 0)), 5.0, 0.7):
		return ["zuschauen"] if phase == "rennen" else (["mit"] if phase == "warte" else ["bau"])
	return []


func prompt(t: Array) -> String:
	return {"zuschauen": "[E] Beim Rennen zuschauen", "mit": "[E] Beim Rennen mitfahren", "bau": "[E] Seifenkiste bauen und losfahren"}[t[0]]


func use(t: Array) -> void:
	match t[0]:
		"zuschauen":
			kam_da = false
			fk.feld.nimm(self, true)
		"mit":
			req_mit.rpc_id(1, 0)
		"bau":
			fk.oeffnen(self)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	BAHN.bauen()
	var zeiten := {}
	for c in [[0, 0, 0, 0], [1, 2, 0, 5], [2, 0, 1, 2], [3, 1, 2, 1], [4, 3, 2, 4], [3, 3, 2, 2]]:
		var summe := 0.0
		for tag in 4:
			var di: Array = BAHN.dinge(tag)
			var w: Node3D = WAGEN.new()
			w.setze(c)
			var t := 0.0
			while t < 160.0 and w.s < BAHN.ziel():
				w.schritt(0.033, w.denke(0.033, di, t, 0.9), w.seife > 0.6, di, t)
				if absf(w.q) > BAHN.breit(w.ab) or w.y > 9.0:
					f.append("seifenkiste: neben der Straße %s" % [w.pack()])
					break
				t += 0.033
			summe += t / 4.0
			w.free()
		zeiten[str(c)] = snappedf(summe, 0.1)
	if zeiten.values().any(func(t): return t < 35.0 or t > 85.0):
		f.append("seifenkiste: Zeiten passen nicht")
	print("SEIFENKISTE Zeiten ", zeiten)
	var war := tag_da
	var wd := dinge
	tag_da = 1
	dinge = BAHN.dinge(1)
	var o := opa()
	tag_da = war
	dinge = wd
	var g: Node3D = WAGEN.new()
	probe_an(o, 9999.0, g)
	if g.s < BAHN.ziel():
		f.append("seifenkiste: Opa kommt nicht an (%.0f m)" % g.s)
	g.s = 333.3
	g.q = -1.7
	g.ab = true
	var h: Node3D = WAGEN.new()
	probe_an(probe_von(g), 0.0, h)
	if absf(h.s - g.s) > 0.05 or absf(h.q - g.q) > 0.05 or not h.ab:
		f.append("seifenkiste: Geist fährt woanders")
	h.hoere(PackedFloat32Array([NAN, 0, 0, 0, 0, 0, 0, 0, 0, 0]))
	if is_nan(h.s):
		f.append("seifenkiste: nimmt Unsinn aus dem Netz an")
	g.free()
	h.free()
	if WAGEN.gueltig([0, 0, 0, 9]) or WAGEN.gueltig([1, 2]) or not WAGEN.gueltig([4, 3, 2, 5]):
		f.append("seifenkiste: Prüfung der Teile")
	return f


func posen() -> void:
	bild_pose("kiste_werkstatt", Vector3(-0.5, 0, -8.0), Vector3(0, 0, 0), 0.02)
	main.shot_posen.append(["kiste_fenster", func():
		await fk.kullertal.fuer_bild()
		main._pose(welt(Vector3(0, 0, -5)), welt(Vector3.ZERO), 0.0)
		main.ui_root.visible = true
		fk.oeffnen(self)
		await get_tree().create_timer(1.0).timeout])
	var zeit := func(wo_: float, seit: float, nach: float, m: int = 0) -> void:
		main.open_overlay("")
		main.ui_root.visible = true
		var pl := [[-1, "Bobo", AFFEN[0][2]], [-2, "Fips", AFFEN[1][2]], [1, main._pname(1), [2, 3, 2, 1]], [-3, "Mango", AFFEN[2][2]]]
		stand("", [], [], 0.0)
		stand("rennen", [1], [m, pl if m == 0 else [pl[2]], 1], seit)
		alleine = true
		for i in wagen.size():
			wagen[i].s = maxf(wagen[i].s, wo_ - 7.6 + wagen[i].s)
			if seit > 0.0:
				wagen[i].v = 14.0
		await get_tree().create_timer(nach).timeout
	bild_pose("rennen_start", Vector3.ZERO, Vector3(0, 0, -5), 0.0, zeit.bind(0.0, -4.0, 2.2), 0.05)
	bild_pose("rennen_fahrt", Vector3.ZERO, Vector3(0, 0, -5), 0.0, zeit.bind(84.0, 7.0, 1.6), 0.05)
	bild_pose("rennen_sprung", Vector3.ZERO, Vector3(0, 0, -5), 0.0, zeit.bind(136.0, 12.0, 1.35), 0.05)
	bild_pose("rennen_abzweig", Vector3.ZERO, Vector3(0, 0, -5), 0.0, zeit.bind(268.0, 20.0, 1.2), 0.05)
	bild_pose("rennen_geister", Vector3.ZERO, Vector3(0, 0, -5), 0.0, zeit.bind(38.0, 5.0, 1.0, 1), 0.05)
	bild_pose("rennen_ziel", Vector3.ZERO, Vector3(0, 0, -5), 0.0, zeit.bind(655.0, 50.0, 2.0), 0.05)
	bild_pose("rennen_podest", Vector3.ZERO, Vector3(0, 0, -5), 0.0, func():
		main.ui_root.visible = true
		stand("rennen", [1], [0, [[1, main._pname(1), [2, 3, 2, 1]]], 1], 50.0)
		stand("ende", [1], [0, [[1, main._pname(1), 51.2], [-3, "Mango", 52.0], [-1, "Bobo", 55.5], [-2, "Fips", -1.0]]], 0.0), 1.5)
