extends Node
## Update 122 Außenposten: ab Zone 3 liegt in jeder Zone ein Bauplatz neben einem Trampelpfad (kleine Lichtung).
## Stufe 1 Lager:        Zelt, Lagerfeuer, Verkaufskiste  -> [E] an der Kiste verkauft den Rucksack hier draußen.
## Stufe 2 Holzstapel:   [E] am Stapel lädt den Rucksack ab, ein Packesel trägt alle 90 s bis 10 Stämme zum Holzhof
##                       (dort trocknet das Holz, zählt als eigener Weg für den Vielfalt-Bonus).
## Stufe 3 Großes Lager: Dach überm Stapel (doppelt so viel Platz), Esel läuft doppelt so oft, Kiste zahlt +10 %.
## Ausbau im Upgrade-Fenster (upgfenster.gd, Ort "posten"), [E] am Bauplatz-Schild bzw. am Zelt.
## Daten: main.prog.posten {"<zone>": {"s": Stufe, "h": Stämme im Stapel, "w": Wert im Stapel}}

var main: Node
var d: Node
const AB_ZONE := 3
const MAX_STUFE := 3
const NAMEN := ["Bauplatz", "Lager", "Holzstapel", "Großes Lager"]
const GELD := [0.0, 120.0, 350.0, 900.0]     # x Holzwert der Zone
const HOLZ := [0, 10, 25, 50]                 # Stämme aus dem Holzlager
const PLATZ_STAPEL := [0, 0, 30, 60]
const ESEL_T := [0.0, 0.0, 90.0, 45.0]
const ESEL_LAST := 10
const PLATZ := AABB(Vector3(-4.4, 0.1, -4.5), Vector3(8.8, 3.4, 9.0))
const FREI_R := 7.5
# Lage im Posten (Godot, Vorderseite -Z zeigt zum Pfad)
const ZELT := Vector3(2.0, 0, 1.8)
const FEUER := Vector3(-0.2, 0, -0.2)
const KISTE := Vector3(-2.6, 0, -2.2)
const STAPEL := Vector3(-2.4, 0, 2.0)
const ESEL := Vector3(0.2, 0, -2.0)
const SCHILD := Vector3(-2.2, 1.3, -3.98)
const RAST := Vector3(2.6, 0, -3.2)

var _spots := {}
var knoten := {}         # zone -> {node, stufe, teile{}, stapel[], esel, flamme, licht}
var gebaut_bis := 0
var aktiv_z := AB_ZONE   # welcher Posten im Upgrade-Fenster offen ist
var esel_t := {}         # Host: zone -> Sekunden bis zum nächsten Esel
var sig := ""
var tick := 0.0
var flacker := 0.0


func daten(z: int) -> Dictionary:
	return main.prog.get("posten", {}).get(str(z), {})


func stufe(z: int) -> int:
	return maxi(int(daten(z).get("s", 0)), 1 if z in d.wald.RAST else 0)  # Update 160: auf halber Strecke steht das Lager schon


## Bauplatz der Zone z: neben einem Pfad, weit weg von Laster, Tempel, Lichtung & Co.
func spot(z: int) -> Dictionary:
	if _spots.has(z):
		return _spots[z]
	var weg := []
	weg.append_array(main._truck_spots(z))
	weg.append_array(main.TEMPLES)
	weg.append_array([main.lichtung_pos(z), main.GEHEIM_POS, main.KOENIG_POS, preload("res://affendorf.gd").ORT, main.mega_pos(), main.FAB_POS, main.HAIN_POS])
	var qm: float = (main.ZR[z - 1] + main.ZR[z]) * 0.5
	var best := {}
	var best_s := -1e9
	for dk in main.TRAILS:
		var k: int = (z * 3 + dk) % main.TRAILS
		var lo := 0.0  # Update 173: der Punkt auf dem Pfad, an dem die Mitte der Zone liegt (sonst stand Zone 20 weit neben dem Weg)
		var hi := qm * 3.0
		for i in 24:
			var m := (lo + hi) * 0.5
			var am: float = main.trail_angle(k, m)
			if main._dist_c(main.CENTER + Vector3(cos(am) * m, 0, sin(am) * m)) < qm:
				lo = m
			else:
				hi = m
		var a: float = main.trail_angle(k, hi)
		var pt: Vector3 = main._flat(main.CENTER + Vector3(cos(a) * hi, 0, sin(a) * hi))
		var tan := Vector3(-sin(a), 0, cos(a))
		for side in [1.0, -1.0]:
			var c: Vector3 = pt + tan * side * 11.0
			var s := 1e6
			for w in weg:
				s = minf(s, main._flat(c).distance_to(main._flat(w)))
			var dc: float = main._dist_c(c)
			if dc < main.ZR[z - 1] + 9.0 or dc > main.ZR[z] - 9.0:
				s -= 500.0
			s -= dk * 3.0
			if s > best_s:
				var zu: Vector3 = -tan * side
				best_s = s
				best = {"pos": c, "ry": atan2(-zu.x, -zu.z), "k": k}
	_spots[z] = best
	return best


func xf(z: int) -> Transform3D:
	var sp := spot(z)
	return Transform3D(Basis(Vector3.UP, float(sp.ry)), sp.pos)


func frei_halten(p: Vector3) -> bool:
	var z: int = main.zone_at(p)
	if z < AB_ZONE:
		return false
	return main._flat(p).distance_to(main._flat(spot(z).pos)) < FREI_R


func bauen() -> void:
	zonen_bauen()


func zonen_bauen() -> void:
	gebaut_bis = main.unlocked_zone
	for z in knoten.keys():  # neue Saison: Zonen wieder zu, ihre Posten verschwinden
		if z > main.unlocked_zone:
			knoten[z].node.queue_free()
			knoten.erase(z)
	for z in range(AB_ZONE, main.unlocked_zone + 1):
		if not knoten.has(z):
			var n := Node3D.new()
			n.name = "Posten%d" % z
			main.add_child(n)
			n.global_transform = xf(z)
			knoten[z] = {"node": n, "stufe": -1, "teile": {}, "stapel": [], "esel": null, "weg_t": 0.0}
	_aussehen()


## Modelle passend zur Stufe (nur bei Änderung)
func _aussehen() -> void:
	for z in knoten:
		var kn: Dictionary = knoten[z]
		var s := stufe(z)
		if s == kn.stufe:
			continue
		var alt: int = kn.stufe
		kn.stufe = s
		var n: Node3D = kn.node
		for c in n.get_children():
			c.queue_free()
		kn.stapel = []
		kn.esel = null
		if s == 0:
			d.teil("PostenBauplatz", n)
			d.schild("BAUPLATZ\nAUSSENPOSTEN", n, SCHILD + Vector3(0, 0, -0.06), 22, Color(0.3, 0.16, 0.06), PI)
		if s >= 1:
			d.teil("PostenZelt", n, ZELT).set_meta("neu", 1)
			d.teil("PostenFeuer", n, FEUER)
			if z in d.wald.RAST:  # Bank, Laterne und eine Fahne, die man von weitem sieht
				d.wald.teil("RastEcke", n, z, RAST)
				kn.fahne = d.wald.teil("RastFahne", n, z, RAST + Vector3(1.45, 5.7, 0.4))
				d.wald.schrift(n, "RASTLAGER", KISTE + Vector3(0, 2.35, 0.36), 44)
			d.teil("PostenKiste", n, KISTE).set_meta("neu", 1)
			d.schild("VERKAUF", n, KISTE + Vector3(0, 1.58, 0.36), 26, Color(0.3, 0.16, 0.06), PI)
			if not d.headless():
				kn.flamme = main.Rauch.flammen(6 if main.mobile else 10, 0.85, 0.2)  # Runde 210: dieselben Flammen wie im Camp statt weißer Kegel
				kn.flamme.position = FEUER + Vector3(0, 0.28, 0)
				kn.flamme.visibility_range_end = 70.0
				n.add_child(kn.flamme)
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.6, 0.25)
				l.omni_range = 7.0
				l.light_energy = 1.2
				l.position = FEUER + Vector3(0, 0.8, 0)
				l.distance_fade_enabled = true
				l.distance_fade_begin = 60.0
				l.distance_fade_length = 20.0
				n.add_child(l)
				kn.licht = l
		if s >= 2:
			d.teil("PostenStapel", n, STAPEL).set_meta("neu", 2)
			_stapel_logs(kn)
			var e: Node3D = d.karawane.tier("Esel", false)
			e.position = ESEL
			e.rotation.y = PI / 2
			n.add_child(e)
			kn.esel = e
		if s >= 3:
			d.teil("PostenDach", n, STAPEL).set_meta("neu", 3)
		var body := StaticBody3D.new()
		n.add_child(body)
		var boxen := []
		if s >= 1:
			boxen = [[Vector3(2.4, 1.9, 2.8), ZELT + Vector3(0, 0.95, 0)], [Vector3(1.3, 0.9, 0.9), KISTE + Vector3(0, 0.45, 0)]]
		if s >= 2:
			boxen.append([Vector3(2.4, 1.4, 1.6), STAPEL + Vector3(0, 0.7, 0)])
		for b in boxen:
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = b[0]
			cs.shape = bx
			cs.position = b[1]
			body.add_child(cs)
		if alt >= 0 and s > alt:  # gerade ausgebaut: die neuen Teile fallen an ihren Platz (ausbau.gd)
			var frisch: Array = n.get_children().filter(func(c): return c.has_meta("neu") and int(c.get_meta("neu")) == s)
			main.ausbau.herein(frisch, "posten%d" % z, "Außenposten: %s" % NAMEN[s])


func _stapel_logs(kn: Dictionary) -> void:
	if d.headless():
		return
	for k in 12:  # 4 + 4 + 3 + 1, entlang X
		var reihe := 0 if k < 4 else (1 if k < 8 else (2 if k < 11 else 3))
		var start: int = [0, 4, 8, 11][reihe]
		var anz: int = [4, 4, 3, 1][reihe]
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.rotation = Vector3(0, 0, PI / 2)
		l.scale = Vector3(0.85, 1.15, 0.85)
		l.position = STAPEL + Vector3(0, 0.42 + reihe * 0.36, (k - start - (anz - 1) * 0.5) * 0.4)
		l.visible = false
		kn.node.add_child(l)
		kn.stapel.append(l)


func _process(delta: float) -> void:
	if not main.in_game:
		return
	if main.unlocked_zone != gebaut_bis:
		zonen_bauen()
	var s := str(main.prog.get("posten", {}))
	if s != sig:
		sig = s
		_aussehen()
		for z in knoten:
			var kn: Dictionary = knoten[z]
			var h := int(daten(z).get("h", 0))
			var cap: int = PLATZ_STAPEL[stufe(z)]
			for i in kn.stapel.size():
				kn.stapel[i].visible = cap > 0 and i < ceili(12.0 * h / float(cap))
	if multiplayer.is_server():
		_esel_tick(delta)
	if d.headless() or main.local_player == null:
		return
	flacker += delta
	var lp: Vector3 = main.local_player.global_position
	tick -= delta
	for z in knoten:
		var kn: Dictionary = knoten[z]
		if kn.node.global_position.distance_to(lp) > 70.0:
			if is_instance_valid(kn.get("flamme")):
				kn.flamme.emitting = false
			continue
		if kn.get("flamme") and is_instance_valid(kn.flamme):
			kn.flamme.emitting = true
			if kn.get("fahne") and is_instance_valid(kn.fahne):
				kn.fahne.rotation = Vector3(0, 0.6 + 0.35 * sin(flacker * 1.3), 0.06 * sin(flacker * 3.7))
			if kn.get("licht") and is_instance_valid(kn.licht):
				kn.licht.light_energy = 1.1 + 0.3 * sin(flacker * 11.0 + z)
		if kn.esel and is_instance_valid(kn.esel) and kn.weg_t <= 0.0:
			d.karawane.tier_anim(kn.esel, 0.0, flacker)  # steht, wedelt
		if tick <= 0.0 and d.schaut(kn.node.global_transform * Vector3(0, 1.2, 0), 9.0, 0.6):
			_karte(z)
	if tick <= 0.0:
		tick = 0.2


func _karte(z: int) -> void:
	var s := stufe(z)
	var t := "[b]Außenposten %s[/b]  ·  Zone %d %s\n" % [NAMEN[s], z, main.ZONES[z].name]
	if s == 0:
		t += "Hier kann ein Lager entstehen. [E] am Schild: ausbauen."
	else:
		t += "[E] an der Kiste: Rucksack verkaufen%s." % (" (+10 %)" if s >= 3 else "")
		if s >= 2:
			t += "\n[E] am Stapel: Holz abladen (%d / %d). Der Packesel bringt es zum Holzhof." % [int(daten(z).get("h", 0)), PLATZ_STAPEL[s]]
		if s < MAX_STUFE:
			t += "\n[color=#6b4a1e][E] am Zelt: weiter ausbauen[/color]"
	main.stationen.fremd = [knoten[z].node.global_transform * Vector3(0, 3.2, 0), main.icon_tex("st_truhe"), t]


# ---------------------------------------------------------------- [E]

func _naechster(pos: Vector3) -> int:
	for z in knoten:
		if main._flat(pos).distance_to(main._flat(knoten[z].node.global_position)) < 9.0:
			return z
	return -1


func target(pos: Vector3) -> Array:
	var z := _naechster(pos)
	if z < 0:
		return []
	var t: Transform3D = knoten[z].node.global_transform
	var s := stufe(z)
	var i: int = main.interact.bester([[t * (KISTE + Vector3(0, 0.8, 0)), 3.2 if s >= 1 else -1.0, 0.75], [t * (STAPEL + Vector3(0, 0.8, 0)), 3.6 if s >= 2 else -1.0, 0.75],
		[t * SCHILD if s == 0 else t * (ZELT + Vector3(0, 1.0, 0)), 4.0 if s == 0 else 4.5, 0.8]])
	return ["c3", self, ["kiste", "stapel", "ausbau"][i], z] if i >= 0 else []


func prompt(t: Array) -> String:
	var z: int = t[3]
	match t[2]:
		"kiste":
			return "[E] Rucksack verkaufen" if main.carry.get(main._my_id(), 0) > 0 else "Verkaufskiste: erst Holz in den Rucksack"
		"stapel":
			return "[E] Holz abladen (%d / %d)" % [int(daten(z).get("h", 0)), PLATZ_STAPEL[stufe(z)]]
	return "[E] Außenposten ausbauen" if stufe(z) < MAX_STUFE else "[E] Außenposten ansehen"


func use(t: Array) -> void:
	var z: int = t[3]
	match t[2]:
		"kiste":
			main.req_sell.rpc_id(1)
		"stapel":
			req_abladen.rpc_id(1, z)
		_:
			aktiv_z = z
			main.open_overlay("posten")


## req_sell (main.gd) fragt: steht der Spieler an einer Verkaufskiste?
func an_kiste(p: Vector3) -> bool:
	for z in knoten:
		if stufe(z) >= 1 and main._flat(p).distance_to(main._flat(knoten[z].node.global_transform * KISTE)) < 4.5:
			return true
	return false


func bonus_mult(quelle: String, pos: Vector3) -> float:
	if quelle != "posten":
		return 1.0
	for z in knoten:
		if stufe(z) >= 3 and main._flat(pos).distance_to(main._flat(knoten[z].node.global_transform * KISTE)) < 4.5:
			return 1.1
	return 1.0


# ---------------------------------------------------------------- Server

## Upgrade-Fenster: eine Kachel für den offenen Posten
func anker():
	if not knoten.has(aktiv_z):
		return null
	return knoten[aktiv_z].node.global_position + Vector3(0, 2.6, 0)


func preis(z: int) -> float:
	return main.zone_value(maxi(z, main.unlocked_zone)) * GELD[mini(stufe(z) + 1, MAX_STUFE)]


func eintrag() -> Dictionary:
	var z := aktiv_z
	var s := stufe(z)
	var p := preis(z)
	var h: int = HOLZ[mini(s + 1, MAX_STUFE)]
	var kann: bool = main.money >= p and main.wood_store >= h
	var was := ["", "Zelt, Lagerfeuer und Verkaufskiste: hier draußen verkaufen", "Holzstapel und Packesel: abladen, der Esel trägt es zum Holzhof", "Dach überm Stapel: doppelt Platz, Esel doppelt so oft, Kiste +10 %"]
	return {"id": "posten%d" % z, "icon": "st_truhe", "name": "Stufe %d: %s" % [mini(s + 1, MAX_STUFE), NAMEN[mini(s + 1, MAX_STUFE)]], "stufe": s, "max": MAX_STUFE,
		"effekt": was[mini(s + 1, MAX_STUFE)], "vorher": NAMEN[s], "nachher": NAMEN[mini(s + 1, MAX_STUFE)], "farbe": Color(0.95, 0.7, 0.35),
		"lock": "MAX" if s >= MAX_STUFE else "", "kann": kann, "preis": "%d Holz + %s" % [h, main.fmt(p)], "knopf": "AUSBAUEN",
		"kosten": [[main.icon_tex("st_holzlager"), "%d Holz" % h, main.wood_store >= h], [main.upgf.MUENZE, main.fmt(p), main.fen_takt.reicht(p)]],
		"fehlt": "" if kann else ("Es fehlen %d Holz im Lager" % (h - main.wood_store) if main.wood_store < h else "Es fehlen %s Geld" % main.fmt(p - main.money)),
		"kaufen": func(): req_ausbau.rpc_id(1, z)}


@rpc("any_peer", "call_local", "reliable")
func req_ausbau(z: int) -> void:
	if not multiplayer.is_server():
		return
	ausbau(main._sender(), z)


func ausbau(s: int, z: int) -> bool:
	if z < AB_ZONE or z > main.unlocked_zone or stufe(z) >= MAX_STUFE:
		return false
	var p := preis(z)
	var h: int = HOLZ[stufe(z) + 1]
	if main.money < p or main.wood_store < h:
		main._tell(s, "Für den Ausbau fehlen noch Geld oder Holz im Holzlager.")
		return false
	main.money -= p
	main.wood_store -= h
	main._fill_racks()
	var pp: Dictionary = main.prog.get("posten", {})
	var dz: Dictionary = pp.get(str(z), {})
	dz["s"] = stufe(z) + 1
	pp[str(z)] = dz
	main.prog["posten"] = pp
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat den Außenposten in Zone %d ausgebaut: %s!" % [main._pname(s), z, NAMEN[int(dz.s)]])
	return true


@rpc("any_peer", "call_local", "reliable")
func req_abladen(z: int) -> void:
	if not multiplayer.is_server():
		return
	abladen(main._sender(), z)


func abladen(s: int, z: int) -> int:
	var p = main._player(s)
	if stufe(z) < 2 or p == null or not knoten.has(z) or main._flat(p.global_position).distance_to(main._flat(knoten[z].node.global_position)) > 10.0:
		return 0
	var lst: Array = main.carry_list.get(s, [])
	var dz: Dictionary = main.prog.posten[str(z)]
	var frei: int = PLATZ_STAPEL[stufe(z)] - int(dz.get("h", 0))
	var n := mini(frei, lst.size())
	if n <= 0:
		main._tell(s, "Der Stapel ist voll. Der Packesel holt bald etwas ab." if frei <= 0 else "Du trägst kein Holz.")
		return 0
	var w := 0.0
	for l in lst.slice(0, n):
		w += float(l[1]) * main.market_f(int(l[0]))
	dz["h"] = int(dz.get("h", 0)) + n
	dz["w"] = float(dz.get("w", 0.0)) + w
	main._set_carry_list(s, lst.slice(n))
	main._stat(s, "holz", n)
	main.prog_event("holz", float(n))
	main._role_xp(s, "traeger", float(n))
	main.sync_prog.rpc(main.prog)
	ablade_fx.rpc(z, mini(n, 6))
	return n


@rpc("authority", "call_local", "unreliable")
func ablade_fx(z: int, n: int) -> void:
	if d.headless() or not knoten.has(z):
		return
	var t: Transform3D = knoten[z].node.global_transform
	main.play_sfx("kiste", t * STAPEL, -8.0, 0.9)
	main.chips(t * (STAPEL + Vector3(0, 1.2, 0)), Color(0.8, 0.6, 0.35), 6 * n)


func _esel_tick(delta: float) -> void:
	for z in knoten:
		var s := stufe(z)
		if s < 2 or int(daten(z).get("h", 0)) <= 0:
			esel_t.erase(z)
			continue
		esel_t[z] = float(esel_t.get(z, ESEL_T[s])) - delta
		if esel_t[z] <= 0.0:
			esel_t[z] = ESEL_T[s]
			esel_los(z)


## Server: Packesel nimmt bis 10 Stämme mit zum Holzhof (dort getrocknet, eigener Weg "posten")
func esel_los(z: int) -> float:
	var dz: Dictionary = main.prog.posten[str(z)]
	var h := int(dz.get("h", 0))
	var n := mini(h, ESEL_LAST)
	if n <= 0:
		return 0.0
	var w: float = float(dz.get("w", 0.0)) * n / float(h)
	dz["h"] = h - n
	dz["w"] = float(dz.get("w", 0.0)) - w
	var geld: float = main.holzhof.ankunft(1, n, w * main.sell_mult(1), "posten", knoten[z].node.global_position)
	main.money += geld
	main._record("verkauf", geld, 1)
	main.sync_prog.rpc(main.prog)
	esel_fx.rpc(z)
	main._send_team(0, "Der Packesel vom Außenposten Zone %d hat %d Stämme zum Holzhof gebracht: +%s" % [z, n, main.fmt(geld)])
	return geld


## Esel bepackt sich, trottet zum Pfad und verschwindet im Wald, kommt später leer zurück
@rpc("authority", "call_local", "unreliable")
func esel_fx(z: int) -> void:
	if d.headless() or not knoten.has(z) or knoten[z].esel == null:
		return
	var kn: Dictionary = knoten[z]
	var e: Node3D = kn.esel
	kn.weg_t = 1.0
	e.get_node("Last").visible = true
	var a: Vector3 = ESEL
	var b: Vector3 = Vector3(0.2, 0, -12.0)
	var c: Vector3 = b + Vector3(-18.0, 0, -2.0)
	e.rotation.y = 0.0
	var tw := e.create_tween()
	tw.tween_method(func(t: float):
		e.position = a.lerp(b, t)
		d.karawane.tier_anim(e, 1.0, t * 30.0), 0.0, 1.0, 4.0)
	tw.tween_callback(func(): e.rotation.y = PI / 2 + 0.1)
	tw.tween_method(func(t: float):
		e.position = b.lerp(c, t)
		e.scale = Vector3.ONE * clampf((1.0 - t) * 4.0, 0.01, 1.0)
		d.karawane.tier_anim(e, 1.0, 30.0 + t * 40.0), 0.0, 1.0, 6.0)
	tw.tween_interval(10.0)
	tw.tween_callback(func():
		e.get_node("Last").visible = false
		e.rotation.y = PI / 2
		e.position = ESEL
		e.scale = Vector3.ONE * 0.01
		kn.weg_t = 0.0)
	tw.tween_property(e, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("posten")
	var geld: float = main.money
	var ws: int = main.wood_store
	var uz: int = main.unlocked_zone
	for z in range(AB_ZONE, main.MAX_ZONE + 1):
		if not main._on_trail(spot(z).pos, 14.0):
			f.append("posten z%d steht neben dem Weg" % z)
	main.prog.erase("posten")
	main.unlocked_zone = maxi(uz, 4)
	zonen_bauen()
	main.money = 0.0
	if ausbau(1, 4):
		f.append("posten ohne geld")
	main.money = preis(4) * 10.0 + 1.0e6
	main.wood_store = 200
	if not ausbau(1, 4) or not ausbau(1, 4) or stufe(4) != 2:
		f.append("posten ausbau %d" % stufe(4))
	if ausbau(1, AB_ZONE - 1) or ausbau(1, main.MAX_ZONE + 1):
		f.append("posten falsche zone")
	var sp := spot(4)
	if main._dist_c(sp.pos) < main.ZR[3] or main._dist_c(sp.pos) > main.ZR[4] or not frei_halten(sp.pos):
		f.append("posten platz")
	# Abladen + Esel zum Holzhof
	var p = main._player(1)
	if p:
		var pos0: Vector3 = p.global_position
		p.global_position = knoten[4].node.global_position
		var cl: Array = main.carry_list.get(1, [])
		main._set_carry_list(1, [[4, 100.0], [4, 100.0], [4, 100.0]])
		var n := abladen(1, 4)
		var m0: float = main.money
		var g := esel_los(4)
		if n != 3 or main.carry_list[1].size() != 0 or g <= 0.0 or int(daten(4).h) != 0 or absf(main.money - m0 - g) > 0.01:
			f.append("posten abladen %d %.1f %d" % [n, g, int(daten(4).get("h", -1))])
		if not an_kiste(knoten[4].node.global_transform * KISTE) or an_kiste(main.CENTER):
			f.append("posten kiste")
		main._set_carry_list(1, cl)
		p.global_position = pos0
	if alt == null:
		main.prog.erase("posten")
	else:
		main.prog["posten"] = alt
	main.prog.erase("hof")
	main.money = geld
	main.wood_store = ws
	main.unlocked_zone = uz
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["posten_bauplatz", func():
		ma.unlocked_zone = maxi(ma.unlocked_zone, 5)
		ma.prog["posten"] = {"4": {"s": 0}, "5": {"s": 3, "h": 40, "w": 1.0}}
		zonen_bauen()
		var t: Transform3D = knoten[4].node.global_transform
		ma.build_all_near(t.origin)
		ma._pose(t * Vector3(1.5, 0.5, -9.0), t * Vector3(0, 0.8, 0), -0.2)])
	ma.shot_posen.append(["posten_gross", func():
		var t: Transform3D = knoten[5].node.global_transform
		ma.build_all_near(t.origin)
		ma._pose(t * Vector3(-3.0, 0.8, -9.5), t * Vector3(0, 1.0, 0.5), -0.15)])
	ma.shot_posen.append(["posten_esel", func():
		var t: Transform3D = knoten[5].node.global_transform
		ma._pose(t * Vector3(4.0, 0.5, -8.0), t * Vector3(-1.0, 1.0, 0), -0.1)
		esel_fx(5)
		await get_tree().create_timer(2.5).timeout])
	ma.shot_posen.append(["posten_fenster", func():
		var t: Transform3D = knoten[5].node.global_transform
		ma.prog.posten["5"]["s"] = 2
		ma._pose(t * Vector3(2.0, 0.5, -3.0), t * (ZELT + Vector3(0, 1.0, 0)), -0.1)
		await get_tree().create_timer(0.5).timeout
		aktiv_z = 5
		ma.open_overlay("posten")
		await get_tree().create_timer(0.8).timeout])
