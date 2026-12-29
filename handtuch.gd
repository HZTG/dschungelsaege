extends "res://kurspiel.gd"
## Runde 219: Handtuch-Krieg am Pool. Vierzehn Liegen, eine Minute, und wer am Ende die meisten mit seinem Handtuch belegt hat, gewinnt.
## Eine Taste: Ist die Liege frei, liegt dein Handtuch darauf. Liegt ein fremdes da, fliegt es erst mal in den Pool. Der Bademeister räumt auch ab.
## Bis zu vier Leute, dazu Tiere, bis es mindestens vier sind. Der Host rechnet. Plätze: 0 bis 3 Spieler, ab 4 Tiere.
## Stand: prog.kur.tuch = [meiste Liegen, Name]

const DAUER := 60.0
const WEG := Vector2(8.4, 5.3)            # Laufweg rund um den Pool (halbe Seiten)
const TIERE_ := [["Bongo", "affe", 3.3], ["Kapitän Gähn", "pingu", 2.7], ["Rosalinde", "flamingo", 3.0]]
const KLAUT := ["Hier war FREI! Jetzt jedenfalls!", "Ich bin schon seit sechs Uhr da!", "Das ist MEINE Liege. Steht nirgends, aber stimmt!", "Wer aufsteht, verliert!"]
const WEGGERAEUMT := ["Reservieren verboten! Steht auf dem Schild, das niemand liest!", "Herrenloses Handtuch! Ab in die Wäsche!", "Trillerpfeife! Ich habe eine TRILLERPFEIFE!"]

var liegen: Array = []         # je Liege der Platz, der sie hat, -1 = frei
var tuecher: Array = []        # Bild
var bots: Array = []           # {u, ziel, cd}
var figs: Array = []
var frosch := {}
var frosch_u := 0.0
var frosch_ziel := -1
var frosch_cd := 0.0
var bild_u: Array = [0.0, 0.0, 0.0, 0.0]
var cd := {}                   # Host: Spieler -> ms
var send_t := 0.0
var satz_t := 7.0
var tafel_: Label3D


func _init() -> void:
	super()
	ort = Vector3(0, 0, -18)
	weit = 13.0
	titel = "Handtuch-Krieg"


## Liege i: [Ort, Drehung, Stelle auf dem Laufweg]
static func liege(i: int) -> Array:
	var p := Vector3.ZERO
	var ry := 0.0
	if i < 7:
		p = Vector3(-6.0 + i * 2.0, 0, 6.9)
	elif i < 10:
		p = Vector3(-10.0, 0, (i - 8) * 2.6)
		ry = -PI * 0.5
	else:
		p = Vector3([-6.5, -4.3, 4.3, 6.5][i - 10], 0, -6.9)
		ry = PI
	return [p, ry, stelle(p)]


static func umfang() -> float:
	return (WEG.x + WEG.y) * 4.0


## Laufweg: von vorn links (−x, +z) im Kreis über vorn, rechts, hinten, links
static func gehweg(u: float) -> Vector2:
	u = fposmod(u, umfang())
	var a := WEG.x * 2.0
	var b := WEG.y * 2.0
	if u < a:
		return Vector2(-WEG.x + u, WEG.y)
	if u < a + b:
		return Vector2(WEG.x, WEG.y - (u - a))
	if u < 2.0 * a + b:
		return Vector2(WEG.x - (u - a - b), -WEG.y)
	return Vector2(-WEG.x, -WEG.y + (u - 2.0 * a - b))


static func stelle(p: Vector3) -> float:
	if p.z > WEG.y:
		return p.x + WEG.x
	if p.z < -WEG.y:
		return WEG.x * 3.0 + WEG.y * 2.0 - p.x
	return WEG.x * 4.0 + WEG.y * 3.0 + p.z


## der kürzere Weg von u nach v, mit Vorzeichen
static func weg_zu(u: float, v: float) -> float:
	return fposmod(v - u + umfang() * 0.5, umfang()) - umfang() * 0.5


func aufbau() -> void:
	modell("k_becken")
	modell("k_wasser", Vector3(0, 0.36, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var boxen := [[Vector3(14.8, 0.5, 0.4), Vector3(0, 0.25, 4.2)], [Vector3(14.8, 0.5, 0.4), Vector3(0, 0.25, -4.2)], [Vector3(0.4, 0.5, 8.0), Vector3(-7.2, 0.25, 0)], [Vector3(0.4, 0.5, 8.0), Vector3(7.2, 0.25, 0)]]
	tuecher = []
	for i in 14:
		var l := liege(i)
		modell("k_liege", l[0], node, 1.0, l[1])
		boxen.append([Vector3(0.9, 0.45, 2.0) if i < 7 or i > 9 else Vector3(2.0, 0.45, 0.9), l[0] + Vector3(0, 0.22, 0)])
		var t := modell("k_tuch_0", l[0], node, 1.0, l[1])
		t.visible = false
		tuecher.append(t)
	fk.kollision(node, boxen)
	for p in [Vector3(-3, 0, 7.4), Vector3(3, 0, 7.4), Vector3(-10.6, 0, 1.3), Vector3(-5.4, 0, -7.5), Vector3(5.4, 0, -7.5)]:
		modell("k_schirm", p)
	modell("k_ente", Vector3(-4.6, 0.36, 1.5), node, 2.4, 0.7)
	tafel_ = tafel_schild(Vector3(-8.6, 0, 7.6), PI - 0.4)
	_schild()
	figs = []
	_malen_liegen()
	if headless:
		return
	frosch = tier("frosch", Vector3.ZERO, 0.0, 1.5)
	modell("k_muetze_1", Vector3(0, 0.2, 0), frosch.kopf, 0.8)
	figs.append(affe())
	figs.append(pingu(Vector3.ZERO, 0.0, 1.25))
	figs.append(tier("flamingo", Vector3.ZERO, 0.0, 1.0))
	for i in 3:
		figs[i].n.visible = false


func _schild() -> void:
	if tafel_:
		var r_: Array = weiss("tuch", [])
		tafel_.text = tr("LIEGEN\nReservieren verboten!\nRekord: %d Liegen\n%s") % [int(r_[0]), str(r_[1])] if r_.size() == 2 else tr("LIEGEN\nReservieren\nstrengstens verboten!\nMacht aber jeder.")


func _malen_liegen() -> void:
	for i in tuecher.size():
		var wer: int = liegen[i] if i < liegen.size() else -1
		tuecher[i].visible = wer >= 0
		if wer >= 0:
			tuecher[i].mesh = KM.netz("k_tuch_%d" % wer)


func name_von(platz_: int) -> String:
	return str(TIERE_[platz_ - 4][0]) if platz_ >= 4 else main._pname(spieler[platz_]) if platz_ < spieler.size() else "?"


func gezaehlt(platz_: int) -> int:
	return liegen.count(platz_)


# ---------------------------------------------------------------- Host

func los() -> void:
	liegen = []
	liegen.resize(14)
	liegen.fill(-1)
	bots = []
	for i in clampi(4 - spieler.size(), 1, 3):
		bots.append({"u": umfang() * (0.3 + 0.27 * i), "ziel": -1, "cd": randf_range(0.5, 1.5)})
	frosch_u = 0.0
	frosch_ziel = -1
	frosch_cd = 8.0
	setze("bereit", spieler, [bots.size(), liegen])


func host(delta: float) -> void:
	match phase:
		"bereit":
			if uhr > 3.0:
				setze("krieg", spieler, d)
		"krieg":
			_krieg(delta)
			if uhr > DAUER:
				_ende()
		"ende":
			if uhr > 9.0:
				setze("", [], [])
	if phase in ["bereit", "krieg"]:
		send_t -= delta
		if send_t <= 0.0:
			send_t = 0.1
			gang_fx.rpc(PackedFloat32Array([frosch_u] + bots.map(func(b): return b.u)))


## Verlässt ein Spieler die Runde, rücken die Plätze nach
func gegangen(s: int) -> void:
	var i := spieler.find(s)
	if i < 0 or liegen.is_empty():
		return
	for k in liegen.size():
		if liegen[k] == i:
			liegen[k] = -1
		elif liegen[k] > i and liegen[k] < 4:
			liegen[k] -= 1
	liegen_fx.rpc(-1, liegen, 0)


func _krieg(delta: float) -> void:
	for i in bots.size():
		var b: Dictionary = bots[i]
		b.cd -= delta
		if b.cd > 0.0:
			continue
		if b.ziel < 0 or liegen[b.ziel] == 4 + i:
			b.ziel = _naechste(b.u, 4 + i)
			continue
		var w := weg_zu(b.u, liege(b.ziel)[2])
		if absf(w) > 0.15:
			b.u = fposmod(b.u + signf(w) * minf(absf(w), delta * float(TIERE_[i][2])), umfang())
		else:
			b.cd = randf_range(0.7, 1.5)
			_werfen(4 + i, b.ziel)
	frosch_cd -= delta
	if frosch_cd <= 0.0:
		if frosch_ziel < 0:
			var voll := range(14).filter(func(k): return liegen[k] >= 0)
			if not voll.is_empty():
				frosch_ziel = voll.pick_random()
		else:
			var w := weg_zu(frosch_u, liege(frosch_ziel)[2])
			if absf(w) > 0.15:
				frosch_u = fposmod(frosch_u + signf(w) * minf(absf(w), delta * 3.4), umfang())
			else:
				if liegen[frosch_ziel] >= 0:
					liegen[frosch_ziel] = -1
					liegen_fx.rpc(frosch_ziel, liegen, 9)
				frosch_ziel = -1
				frosch_cd = randf_range(4.0, 7.0)


## Die nächste Liege, die mir nicht gehört. Freie sind lieber
func _naechste(u: float, ich: int) -> int:
	var best := 1e9
	var wer := -1
	for k in 14:
		if liegen[k] == ich or bots.any(func(b): return b.ziel == k):
			continue
		var a := absf(weg_zu(u, liege(k)[2])) + (4.0 if liegen[k] >= 0 else 0.0) + randf() * 3.0
		if a < best:
			best = a
			wer = k
	return wer


func _werfen(ich: int, k: int) -> void:
	if liegen[k] == ich:
		return
	var frei: bool = liegen[k] < 0
	liegen[k] = ich if frei else -1
	liegen_fx.rpc(k, liegen, 1 if frei else 2)


## Vor welcher Liege stehe ich? -1 = vor keiner
func bei_liege(p: Vector3) -> int:
	var best := 1.9
	var wer := -1
	for k in 14:
		var a: float = Vector2(p.x - liege(k)[0].x, p.z - liege(k)[0].z).length()
		if a < best:
			best = a
			wer = k
	return wer


@rpc("any_peer", "call_local", "reliable")
func req_tuch(k: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "krieg" or not s in spieler or k < 0 or k > 13 or main._player(s) == null:
		return
	var jetzt := Time.get_ticks_msec()
	var l := hier(main._player(s).global_position)
	if jetzt - int(cd.get(s, -9999)) < 450 or Vector2(l.x - liege(k)[0].x, l.z - liege(k)[0].z).length() > 3.2:
		return
	cd[s] = jetzt
	_werfen(spieler.find(s), k)


func _ende() -> void:
	var l := []
	for i in spieler.size():
		l.append([name_von(i), gezaehlt(i), spieler[i]])
	for i in bots.size():
		l.append([name_von(4 + i), gezaehlt(4 + i), -1 - i])
	l.sort_custom(func(a, b): return a[1] > b[1] or a[1] == b[1] and a[2] > b[2])
	for s in spieler:
		lohn(s, "tuch", 4.0 if l[0][2] == s else 1.5, "Alle Liegen gehören dir. Jetzt musst du nur noch auf allen gleichzeitig liegen." if l[0][2] == s else "Die Liegen sind weg. Der Boden ist noch frei.")
	var r_: Array = weiss("tuch", [0, ""])
	if l[0][2] > 0 and int(l[0][1]) > int(r_[0]):
		merken("tuch", [l[0][1], l[0][0]])
	setze("ende", spieler, [d[0], liegen, l])


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_remote", "unreliable_ordered")
func gang_fx(a: PackedFloat32Array) -> void:
	if a.is_empty() or a.size() > 4 or not Array(a).all(func(x): return is_finite(x)):
		return
	frosch_u = a[0]
	while bots.size() < a.size() - 1:
		bots.append({"u": 0.0, "ziel": -1, "cd": 0.0})
	for i in a.size() - 1:
		bots[i].u = a[i + 1]


## art: 0 still, 1 belegt, 2 weggeworfen, 9 der Bademeister
@rpc("authority", "call_local", "reliable")
func liegen_fx(k: int, neu_: Array, art: int) -> void:
	if neu_.size() != 14:
		return
	var alt := liegen
	liegen = neu_.duplicate()
	if headless or node == null:
		return
	_malen_liegen()
	if k < 0 or k > 13:
		return
	var p: Vector3 = liege(k)[0]
	var wer: int = liegen[k]
	if art == 1:
		ton("stoff", p, 0.0, 1.0)
		if wer >= 4 and wer - 4 < figs.size() and randf() < 0.3:
			rede(figs[wer - 4], 2.2, KLAUT.pick_random(), 2.2)
	else:
		_flug(p, alt[k] if alt.size() == 14 and alt[k] >= 0 else 0)
		if art == 9:
			ton("trillerpfeife", p, -4.0)
			rede(frosch, 1.9, WEGGERAEUMT.pick_random(), 2.6)


## Ein Handtuch fliegt in den Pool
func _flug(p: Vector3, farbe: int) -> void:
	var t := modell("k_tuch_%d" % clampi(farbe, 0, 7), p + Vector3(0, 0.4, 0))
	var ziel := Vector3(clampf(p.x, -6.0, 6.0), 0.1, clampf(p.z, -3.0, 3.0)) * Vector3(0.75, 1, 0.6)
	var tw := t.create_tween()
	tw.tween_method(func(u: float):
		t.position = p.lerp(ziel, u) + Vector3(0, 0.4 + 2.4 * sin(u * PI), 0)
		t.rotation = Vector3(u * 5.0, u * 4.0, 0), 0.0, 1.0, 0.75)
	tw.tween_callback(func():
		ton("platsch", ziel, -5.0, 1.3)
		main.chips(welt(ziel + Vector3(0, 0.4, 0)), Color(0.6, 0.88, 0.95), 10))
	tw.tween_property(t, "scale", Vector3.ONE * 0.05, 0.5)
	tw.tween_callback(t.queue_free)


func neu(war: String) -> void:
	_schild()
	if phase in ["bereit", "krieg", "ende"] and d.size() > 1 and not (multiplayer.is_server() and phase == "krieg"):
		liegen = (d[1] as Array).duplicate()
	if phase == "bereit":
		while bots.size() > int(d[0]):
			bots.pop_back()
		if bin_dabei():
			hinstellen(Vector3([-3.0, 3.0, -5.0, 5.0][spieler.find(ich_id()) % 4], 0.1, 5.2), Vector3(0, 0, 9.0))
			if war == "warte" and not headless:
				main.notify_local("Leg überall dein Handtuch hin! Fremde Handtücher fliegen in den Pool.")
	elif phase == "krieg":
		ton("trillerpfeife", Vector3.ZERO, -2.0)
	elif phase == "ende":
		ton("fanfare", Vector3.ZERO, -4.0)
	elif phase == "":
		liegen = []
	_malen_liegen()


func bild(delta: float) -> void:
	if phase == "" and not nah(45.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	var an := phase in ["bereit", "krieg", "ende"]
	if not an:
		frosch_u = fposmod(frosch_u + delta * 0.7, umfang())
	_gehen(frosch, 0, frosch_u, delta, t)
	for i in figs.size():
		figs[i].n.visible = an and i < bots.size()
		if figs[i].n.visible:
			_gehen(figs[i], i + 1, bots[i].u, delta, t + i)
	satz_t -= delta
	if phase == "" and satz_t < 0.0:
		satz_t = randf_range(13.0, 22.0)
		if nah(14.0) and fk.feld.wer == null:
			rede(frosch, 1.9, ["Kein Rennen, kein Springen, kein Atmen am Beckenrand!", "Eine Liege pro Person. Eine Person pro Liege. Null Handtücher.", "Ich sehe alles. Ich habe die Augen dafür."].pick_random(), 4.5)
	tafel(bin_dabei() and phase != "", 620.0, 112.0 if phase != "ende" else 52.0 + 32.0 * (d[2].size() if d.size() == 3 else 0))


func _gehen(f: Dictionary, k: int, u: float, delta: float, t: float) -> void:
	var w := weg_zu(bild_u[k], u)
	var alt: float = bild_u[k]
	bild_u[k] = u if absf(w) > 6.0 else fposmod(alt + w * (1.0 - exp(-delta * 10.0)), umfang())
	var tempo := absf(weg_zu(alt, bild_u[k])) / maxf(delta, 0.001)
	var p := gehweg(bild_u[k])
	f.n.position = Vector3(p.x, 0.02, p.y)
	if tempo > 0.3 and tempo < 12.0:
		var v := gehweg(bild_u[k] + signf(w) * 0.6) - p
		f.n.rotation.y = lerp_angle(f.n.rotation.y, atan2(-v.x, -v.y), minf(1.0, delta * 9.0))
	if f.art == "pingu":
		f.n.bewegen(delta, tempo, "")
		return
	var geht := tempo > 0.3
	if f.art == "frosch":
		f.k.position.y = 0.22 * absf(sin(t * 6.0)) if geht else 0.0
	f.bein_l.rotation.x = 0.7 * sin(t * 10.0) if geht else 0.0
	f.bein_r.rotation.x = -f.bein_l.rotation.x
	f.arm_l.rotation.x = -0.8 * f.bein_l.rotation.x
	f.arm_r.rotation.x = 1.4 if phase == "krieg" and f.art != "flamingo" else -f.arm_l.rotation.x


# ---------------------------------------------------------------- Taste

func taste() -> String:
	if phase != "krieg" or not bin_dabei() or node == null:
		return ""
	var k := bei_liege(hier(main.local_player.global_position))
	return "Handtuch hin!" if k < 0 or k >= liegen.size() or liegen[k] < 0 or liegen[k] == spieler.find(ich_id()) else "Weg damit!"


func druck(an: bool) -> void:
	if not an:
		return
	var k := bei_liege(hier(main.local_player.global_position))
	if k < 0:
		main.notify_local("Stell dich vor eine Liege.")
	elif liegen[k] != spieler.find(ich_id()):
		req_tuch.rpc_id(1, k)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	match phase:
		"warte":
			schrift(c, tr("Handtuch-Krieg: %d von 4 dabei") % spieler.size(), Vector2(0, 48), 27, GOLD, g.x, MITTIG)
			schrift(c, tr("Die Tiere rollen schon ihre Handtücher."), Vector2(0, 86), 20, CREME, g.x, MITTIG)
		"bereit", "krieg":
			schrift(c, tr("Noch %d Sekunden") % maxi(0, ceili(DAUER - uhr)) if phase == "krieg" else tr("HANDTÜCHER BEREIT!"), Vector2(0, 40), 26, GOLD, g.x, MITTIG)
			var alle := range(spieler.size()) + range(int(d[0])).map(func(i): return i + 4)
			var b := (g.x - 40.0) / alle.size()
			for i in alle.size():
				var x := 20.0 + b * i
				c.draw_rect(Rect2(x + 4, 58, b - 8, 40), Color.html(KM.TUCH[alle[i]]).darkened(0.25))
				schrift(c, "%s: %d" % [tr(name_von(alle[i])).get_slice(" ", 0).left(10), gezaehlt(alle[i])], Vector2(x + 4, 85), 19, Color.WHITE, b - 8, MITTIG)
		"ende":
			if d.size() == 3:
				for i in d[2].size():
					schrift(c, tr("%d.  %s: %d Liegen") % [i + 1, tr(str(d[2][i][0])), int(d[2][i][1])], Vector2(0, 44 + i * 32), 24, GOLD if i == 0 else CREME, g.x, MITTIG)


func target(_p: Vector3) -> Array:
	if node == null or not phase in ["", "warte"] or bin_dabei():
		return []
	if fk.schaut(welt(Vector3(-8.6, 1.4, 7.6)), 5.0, 0.6):
		return ["tuch"]
	for i in 14:
		if fk.schaut(welt(liege(i)[0] + Vector3(0, 0.6, 0)), 3.6, 0.7):
			return ["tuch"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Handtuch-Krieg: Liegen besetzen" if phase == "" else "[E] Mitmachen: Handtuch-Krieg"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	for i in 14:
		var g := gehweg(liege(i)[2])
		if Vector2(liege(i)[0].x, liege(i)[0].z).distance_to(g) > 1.9:
			f.append("handtuch: Liege %d liegt nicht am Weg" % i)
	var alt := [liegen, bots, spieler, d, phase]
	liegen = []
	liegen.resize(14)
	liegen.fill(-1)
	spieler = []
	bots = []
	for i in 3:
		bots.append({"u": 10.0 * i, "ziel": -1, "cd": 0.0})
	for i in 600:
		_krieg(0.05)
	var n := range(3).map(func(i): return gezaehlt(4 + i))
	print("HANDTUCH nach 30 s nur Tiere: %s" % [n])
	if n[0] + n[1] + n[2] < 5 or n.max() > 12:
		f.append("handtuch: Tiere belegen %s" % [n])
	liegen = alt[0]
	bots = alt[1]
	spieler = alt[2]
	d = alt[3]
	_malen_liegen()
	return f


func posen() -> void:
	bild_pose("tuch_pool", Vector3(-9.5, 0, 10.5), Vector3(0, 0, 0), -0.12)
	bild_pose("tuch_krieg", Vector3(-3.0, 0.1, 5.2), Vector3(1.5, 0, 8.0), -0.05, func():
		main.ui_root.visible = true
		var l := [0, 4, 0, 5, -1, 4, 6, 5, -1, 4, 0, 6, -1, 5]
		stand("bereit", [1], [3, l], 0.0)
		stand("krieg", [1], [3, l], 0.0)
		liegen = l.duplicate()
		_malen_liegen()
		bots = [7.4, 11.5, 13.6].map(func(u): return {"u": u, "ziel": -1, "cd": 9.0})
		main._pose(welt(Vector3(-3.4, 0.1, 5.0)), welt(Vector3(1.5, 0, 6.6)), 0.02), 0.6)
