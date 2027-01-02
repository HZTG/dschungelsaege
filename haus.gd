extends Node
## Update 121 Holzfäller-Haus (C-Liste): jeder Spieler bekommt am Camp-Rand ein eigenes Grundstück.
## - Holz-Gestell (Stapel): [E] lädt die Stämme vom Rücken ab. Schönes Holz zählt doppelt, prächtiges dreifach (guete.gd).
## - Bauschild: [E] baut aus dem eigenen Holz das Haus aus: Bauplatz -> Zelt -> Hütte -> Blockhaus (wächst mit Gerüst-Plopp).
## - Innen: Kreide-Umrisse zeigen freie Plätze, [E] baut dort Bett, Ofen, Axt-Wand oder Trophäen-Brett aus eigenem Holz.
##   Die Axt-Wand zeigt eure gesammelten Äxte, das Trophäen-Brett Pokale für jeden Boss/Spezialbaum, den du gefällt hast.
## - Update 159: Andenken-Regal (eine Schnitzerei je zwei Zonen) und Baum-Zähler zeigen, was du geschafft hast; dazu Tisch und Teppich.
## - Komfort = Haus-Stufe + Möbel: +1 % Geld beim Verkaufen je Komfort-Punkt (ausgeschlafen, max. +7 %).
## Rechts neben dem Haus liegt der eigene Forst (forst.gd), er hängt an denselben Grundstücken.
## Update 182: frei einrichten (einrichten.gd), Klingel, Tür und Sitzen (hausbesuch.gd), Plätze tauschen, wenn jemand lange weg ist.
## Daten: main.prog.haus {Name: {st: 0..3, holz: Punkte, m: {bett: 1, ...}, p: Plätze (einrichten.gd)}}, main.prog.hausplatz [Name je Grundstück]. Modelle: art/wohnhaus.py (Häuser), art/haus.py (Möbel, Forst).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/haus.glb"
const HGLB := "res://models/wohnhaus.glb"  # Update 149: vier Formen und Farben, je Grundstück eine (art/wohnhaus.py)
const PLAETZE := 4
const WEG_TAGE := 5            # so viele Tage nicht da, dann darf ein neuer Freund das Grundstück haben
const STRASSE_W := 3.1         # Wohnstraße im Westen des Camps (Winkel um die Camp-Mitte)
const STRASSE_SCHRITT := 0.33   # etwa eine Grundstücksbreite auf 39 m
const PLATZ := AABB(Vector3(-5.8, 0.1, -4.6), Vector3(12.0, 6.4, 9.4))
const HAUS_POS := Vector3(-2.9, 0, 0.7)
const STAPEL_POS := Vector3(-5.2, 0, -3.5)  # längs am Rand, damit der Weg zur Haustür frei bleibt
const SCHILD_POS := Vector3(-1.0, 0, -3.5)
const STUFEN := ["Bauplatz", "Zelt", "Hütte", "Blockhaus"]
const MESH := ["HausBauplatz", "HausZelt", "HausHuette", "HausBlock"]
const KOSTEN := [0, 8, 40, 120]
const BODEN := [0.0, 0.04, 0.12, 0.15]
const INNEN := [0.0, 1.4, 1.85, 2.02]
## Möbel: Name, Kosten, ab Stufe, Mesh
const MOEBEL := {"bett": ["Bett", 10, 1, "MoebelBett"], "ofen": ["Ofen", 16, 2, "MoebelOfen"],
	"axtwand": ["Axtwand", 12, 2, "MoebelAxtwand"], "trophaeen": ["Trophäenbrett", 24, 3, "MoebelTrophaeen"],
	"andenken": ["Andenkenregal", 14, 2, "MoebelAndenken"], "zaehl": ["Baumzähler", 8, 2, "MoebelZaehl"], "tisch": ["Kleiner Tisch", 8, 2, "MoebelTisch"], "teppich": ["Teppich", 6, 2, "MoebelTeppich"]}
const NEU := ["andenken", "zaehl", "tisch", "teppich"]  # Modelle in funde.glb (art/funde.py)
const AN_WAND := ["axtwand", "trophaeen", "andenken", "zaehl"]
const STUBE := "res://models/stube198.glb"  # Punkt 174: art/stube198.py
const DECKE := [Color(0.95, 0.66, 0.16), Color(0.2, 0.36, 0.72), Color(0.93, 0.46, 0.64), Color(0.42, 0.74, 0.58)]  # Bettdecke je Hütte
const KOMFORT_MAX := 7
const SKALA := {"trophaeen": Vector3(0.88, 1, 1), "zaehl": Vector3(0.85, 1, 1), "andenken": Vector3(0.8, 1, 0.65)}  # schmaler, damit es nicht über die Tür ragt
const KOMFORT_PRO := 0.01
const STAPEL_MAX := 12

var grund: Array = []   # [{node, haus, stapel: [MeshInstance3D], schild: Label3D, moebel: {k: Node3D}, name, st}]
var sig := ""
var acc := 0.0
var platz_t := 0.0
var platziert := 0
var wartet := {}        # Host: Name -> hat schon gehört, dass kein Platz frei ist
var ziel: Array = []    # [art, grund-index, möbel-key]


func ein() -> Node:
	return main.funktionen.einrichten if main.funktionen else null


func daten(name: String) -> Dictionary:
	return main.prog.get("haus", {}).get(name, {})


func stufe(name: String) -> int:
	return int(daten(name).get("st", 0))


func holz(name: String) -> float:
	return float(daten(name).get("holz", 0.0))


func komfort(name: String) -> int:
	var d := daten(name)
	return mini(KOMFORT_MAX, int(d.get("st", 0)) + (d.get("m", {}) as Dictionary).size())


## Komfort-Bonus beim Verkaufen (main.sell_mult)
func komfort_mult(peer: int) -> float:
	return 1.0 + KOMFORT_PRO * komfort(main._pname(peer))


func _setzen(name: String, d: Dictionary) -> void:
	var alle: Dictionary = main.prog.get("haus", {})
	alle[name] = d
	main.prog["haus"] = alle


## Besitzer der Grundstücke in fester Reihenfolge (wer zuerst kam). Ab dem 5. Spieler tauscht _platz_tauschen() mit jemandem, der lange weg ist.
func namen() -> Array:
	var alle: Dictionary = main.prog.get("haus", {})
	var l: Array = (main.prog.get("hausplatz", []) as Array).filter(func(n): return alle.has(n))
	for n in alle:
		if not n in l:
			l.append(n)
	return l.slice(0, PLAETZE)


func index_von(name: String) -> int:
	return namen().find(name)


# ---------------------------------------------------------------- Host-Logik (auch für den Selbsttest)

## Stämme vom Rücken auf den eigenen Stapel. Gibt die Holz-Punkte zurück.
func abladen(peer: int) -> float:
	var lst: Array = main.carry_list.get(peer, [])
	if lst.is_empty():
		return 0.0
	var pkt := 0.0
	for l in lst:
		pkt += main.guete.HOLZPUNKTE[clampi(int(l[2]) if (l as Array).size() > 2 else 1, 0, 3)]
	var name: String = main._pname(peer)
	var d := daten(name).duplicate(true)
	d["holz"] = float(d.get("holz", 0.0)) + pkt
	_setzen(name, d)
	main._set_carry_list(peer, [])
	return pkt


## Haus ausbauen ("haus") oder ein Möbel bauen. Gibt einen Fehlertext zurück ("" = gebaut).
func bauen_logik(name: String, was: String) -> String:
	var d := daten(name).duplicate(true)
	var st := int(d.get("st", 0))
	var m: Dictionary = d.get("m", {})
	var kosten := 0
	if was == "haus":
		if st >= STUFEN.size() - 1:
			return "Dein Blockhaus ist schon fertig."
		kosten = KOSTEN[st + 1]
	elif ein().gibt_es(was, name):
		var i: Array = ein().info(was)
		if m.has(was):
			return "%s steht schon." % i[0]
		if st < int(i[2]):
			return "%s passt erst %s." % [i[0], ["", "ins Zelt", "in die Hütte", "ins Blockhaus"][i[2]]]
		kosten = int(i[1])
	else:
		return "?"
	if float(d.get("holz", 0.0)) < kosten:
		return "Zu wenig Holz auf deinem Stapel: %d von %d. Bring Stämme her!" % [int(d.get("holz", 0.0)), kosten]
	d["holz"] = float(d.get("holz", 0.0)) - kosten
	if was == "haus":
		d["st"] = st + 1
	else:
		m[was] = 1
		d["m"] = m
		ein().neu_gebaut(d, was)
	_setzen(name, d)
	if was == "haus":
		ein().fk.goldplatten.wand(name)
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_abladen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var i := index_von(main._pname(s))
	if p == null or i < 0 or i >= grund.size() or main._flat(p.global_position).distance_to(main._flat(_welt(i, STAPEL_POS))) > 5.0:
		return
	var n: int = main.carry.get(s, 0)
	var pkt := abladen(s)
	if pkt <= 0.0:
		return
	main.sync_prog.rpc(main.prog)
	abladen_fx.rpc(i, mini(n, 6), p.global_position)
	main._tell(s, "%d Stämme abgeladen: +%d Holz auf deinem Stapel (jetzt %d)." % [n, int(pkt), int(holz(main._pname(s)))])


@rpc("any_peer", "call_local", "reliable")
func req_bauen(was: String) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var name: String = main._pname(s)
	var i := index_von(name)
	var p = main._player(s)
	if p == null or i < 0 or i >= grund.size() or main._flat(p.global_position).distance_to(main._flat(_welt(i, HAUS_POS))) > 9.0:
		return
	var err := bauen_logik(name, was)
	if err != "":
		main._tell(s, err)
		return
	main.sync_prog.rpc(main.prog)
	bau_fx.rpc(i, was)
	if was == "haus":
		main._send_team(0, "%s hat jetzt ein %s! Komfort %d: +%d %% Geld beim Verkaufen." % [name, STUFEN[stufe(name)], komfort(name), komfort(name)])
	else:
		main._tell(s, "%s gebaut! Komfort %d: +%d %% Geld beim Verkaufen." % [ein().info(was)[0], komfort(name), komfort(name)])


@rpc("authority", "call_local", "unreliable")
func abladen_fx(i: int, n: int, von: Vector3) -> void:
	if headless or i < 0 or i >= grund.size():
		return
	var ziel_p := _welt(i, STAPEL_POS) + Vector3(0, 1.0, 0)
	for k in n:
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		main.add_child(l)
		var a: Vector3 = von + Vector3(0, 1.4, 0)
		l.global_position = a
		l.rotation = Vector3(0, randf() * TAU, PI / 2)
		var mitte: Vector3 = (a + ziel_p) * 0.5 + Vector3(0, 2.0, 0)
		var tw := l.create_tween()
		tw.tween_interval(k * 0.12)
		tw.tween_method(func(t: float): l.global_position = a.lerp(mitte, t).lerp(mitte.lerp(ziel_p, t), t), 0.0, 1.0, 0.6)
		tw.tween_callback(func():
			l.queue_free()
			main.play_sfx("kiste", ziel_p, -10.0, 0.8 + randf() * 0.3))


@rpc("authority", "call_local", "reliable")
func bau_fx(i: int, was: String) -> void:
	sig = ""  # gleich neu aufbauen, dann ploppt das Neue auf
	if headless or i < 0 or i >= grund.size():
		return
	var g: Dictionary = grund[i]
	var p := _welt(i, HAUS_POS)
	main.play_sfx("fanfare" if was == "haus" else "klack", p, -4.0, 1.0)
	main.chips(p + Vector3(0, 1.0, 0), Color(0.85, 0.7, 0.45), 24 if was == "haus" else 12)
	main.float_text(p + Vector3(0, 3.5, 0), (STUFEN[mini(int(g.st) + 1, 3)] + "!") if was == "haus" else ein().info(was)[0] + "!", Color(1.0, 0.85, 0.45), 70)
	g["plopp"] = was
	if was != "haus" and g.name == str(main.local_player.player_name):
		if ein().ort(daten(g.name), was, stufe(g.name)).is_empty():
			ein().aufnehmen(was)  # neu und ohne festen Platz: gleich in die Hand
		elif main.overlay_kind == "fk_Einrichten":
			main._fill_overlay()


# ---------------------------------------------------------------- Aufbau

func _welt(i: int, lokal: Vector3) -> Vector3:
	return (grund[i].node as Node3D).global_transform * lokal


## Haus-Teil in der Form dieses Grundstücks (i = 0..3)
func haus_mesh(mesh: String, i: int) -> Mesh:
	return main.glb_mesh(HGLB, "%s%d" % [mesh, i % 4])


func _mi(parent: Node3D, mesh: String, pos: Vector3, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.position = pos
	mi.rotation.y = ry
	parent.add_child(mi)
	return mi


func bauen() -> void:
	for i in PLAETZE:
		var n := Node3D.new()
		n.name = "Grundstueck%d" % i
		main.add_child(n)
		var haus := Node3D.new()
		haus.position = HAUS_POS
		n.add_child(haus)
		var gestell := Node3D.new()
		gestell.position = STAPEL_POS
		gestell.rotation.y = PI / 2
		n.add_child(gestell)
		_mi(gestell, "HausStapel", Vector3.ZERO)
		var sb := MeshInstance3D.new()
		sb.mesh = haus_mesh("HausSchild", i)
		sb.position = SCHILD_POS
		n.add_child(sb)
		var l := Label3D.new()
		l.font = main.font_bold
		l.font_size = 38
		l.pixel_size = 0.0045
		l.modulate = Color(0.25, 0.14, 0.05)
		l.outline_size = 0
		l.position = SCHILD_POS + Vector3(0, 1.3, -0.1)
		l.rotation.y = PI
		n.add_child(l)
		var body := StaticBody3D.new()
		n.add_child(body)
		for b in [[Vector3(1.1, 1.2, 2.0), STAPEL_POS + Vector3(0, 0.6, 0)], [Vector3(1.8, 1.6, 0.2), SCHILD_POS + Vector3(0, 0.8, 0)]]:
			_box(body, b[0], b[1])
		var hb := StaticBody3D.new()  # Wände je Stufe
		haus.add_child(hb)
		var stapel := []
		if not headless:
			for k in STAPEL_MAX:
				var lm := MeshInstance3D.new()
				lm.mesh = main.log_mesh
				lm.material_override = main.log_mat_z(0)  # sonst sind die Stämme weiß
				lm.rotation = Vector3(0, 0, PI / 2)
				lm.scale = Vector3(0.75, 1.05, 0.75)
				var reihe := k / 4
				lm.position = Vector3(0, 0.37 + reihe * 0.36, -0.36 + (k % 4) * 0.24)
				lm.visible = false
				gestell.add_child(lm)
				stapel.append(lm)
		grund.append({"node": n, "haus": haus, "body": hb, "stapel": stapel, "schild": l, "moebel": {}, "name": "", "st": -1})
	if main.forst:
		main.forst.bauen()


func _box(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = pos
	body.add_child(cs)


## Wände als Kollision, Tür vorne (-Z) bleibt offen
func _waende(body: StaticBody3D, st: int) -> void:
	for c in body.get_children():
		c.free()
	match st:
		0:  # Lattenzaun ums freie Grundstück (art/haus.py HausBauplatz), vorne in der Mitte offen
			for s in [-1, 1]:
				_box(body, Vector3(0.15, 0.8, 5.1), Vector3(s * 2.5, 0.4, 0))
				_box(body, Vector3(1.75, 0.8, 0.15), Vector3(s * 1.65, 0.4, -2.5))
			_box(body, Vector3(5.1, 0.8, 0.15), Vector3(0, 0.4, 2.5))
		1:
			_box(body, Vector3(2.9, 1.4, 0.12), Vector3(0, 0.7, 1.5))
			for s in [-1, 1]:
				_box(body, Vector3(0.3, 0.9, 3.0), Vector3(s * 1.2, 0.45, 0))
		2, 3:
			var r: float = 2.0 if st == 2 else 2.3
			var t: float = 0.15 if st == 2 else 0.28
			var h: float = 2.4 if st == 2 else 2.6
			var w := r - t * 0.5
			_box(body, Vector3(2 * r, h, t), Vector3(0, h / 2, w))
			for s in [-1, 1]:
				_box(body, Vector3(t, h, 2 * r), Vector3(s * w, h / 2, 0))
				_box(body, Vector3(r - 0.6, h, t), Vector3(s * (0.6 + (r - 0.6) / 2), h / 2, -w))
			_box(body, Vector3(1.2, h - 2.15, t), Vector3(0, (h + 2.15) / 2, -w))


## Wo steht ein Möbel in Stufe st? [Position, Drehung] im Haus
func moebel_platz(k: String, st: int) -> Array:
	var f: float = BODEN[st]
	var inn: float = INNEN[st]
	match k:
		"bett":
			return [Vector3(-0.35, f, 0.3), 0.0] if st == 1 else [Vector3(-1.2 if st == 2 else -1.4, f, 0.75 if st == 2 else 0.9), 0.0]
		"ofen":
			return [Vector3(1.25 if st == 2 else 1.4, f, 1.4 if st == 2 else 1.6), 0.0]
		"axtwand":
			return [Vector3(-0.2 if st == 2 else -0.3, f, inn - 0.06), 0.0]
		"trophaeen":
			return [Vector3(1.3, f, -inn + 0.08), PI]
		"andenken":
			return [Vector3(-inn + 0.62, f, -inn + 0.04), PI]  # links neben der Tür, vorher hing es quer vor dem Fenster
		"zaehl":
			return [Vector3(-inn + 0.04, f, -1.12), -PI / 2]
		"tisch":
			return [Vector3(0.12, f, inn - 0.55), 0.0]
		"teppich":
			return [Vector3(0.2, f, -0.35), 0.0]
	return [Vector3.ZERO, 0.0]


func auffrischen() -> void:
	var nm := namen()
	for i in grund.size():
		var g: Dictionary = grund[i]
		var name: String = nm[i] if i < nm.size() else ""
		g.name = name
		var st := stufe(name) if name != "" else 0
		var d := daten(name)
		var mein: bool = main.local_player != null and name == str(main.local_player.player_name)
		g.schild.text = ("%s\n%s  ·  Komfort %d" % [name, STUFEN[st], komfort(name)]) if name != "" else "Freies Grundstück"
		var neues: String = ein().fk.stubenwerk.schild(name) if name != "" else ""
		if neues != "":
			g.schild.text += "\n" + neues
		g.schild.modulate = Color(0.45, 0.22, 0.02) if mein else Color(0.25, 0.14, 0.05)
		var haus: Node3D = g.haus
		if int(g.st) != st:
			for c in haus.get_children():
				if not (c is StaticBody3D):
					c.queue_free()
			var hm := MeshInstance3D.new()
			hm.mesh = haus_mesh(MESH[st], i)
			haus.add_child(hm)
			hm.name = "Haus"
			g.hm = hm
			_waende(g.body, st)
			if g.get("plopp", "") == "haus":
				hm.scale = Vector3(1.0, 0.05, 1.0)
				hm.create_tween().tween_property(hm, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			g.st = st
			g.moebel = {}
			g.stube = _stube(haus, i, st) if st >= 2 else null
		if g.get("stube") != null:
			(g.stube as Label3D).text = name
		var m: Dictionary = d.get("m", {})
		for k in MOEBEL.keys() + ein().SACHEN.keys() + ein().fk.museum.FUNDE.keys().map(func(x): return "f_" + str(x)):
			var hat: bool = m.has(k)
			var alt = g.moebel.get(k)
			var art := ""
			var pl: Array = ein().ort(d, k, st) if hat else moebel_platz(k, st) if MOEBEL.has(k) and ein().alter_platz_frei(d, k, st) else []
			if st >= int(ein().info(k)[2]) and not pl.is_empty():
				art = "m%s" % [pl] + (str(ein().fk.goldplatten.von(name).size()) if k == "goldwand" else "") + str(d.get("f", {}).get(k, "")) if hat else "u"
			if alt != null and is_instance_valid(alt) and str(alt.get_meta("art", "")) == art and not (hat and MOEBEL.has(k)):  # Axt-Wand und Trophäen wachsen mit
				continue
			if alt != null and is_instance_valid(alt):
				alt.queue_free()
			g.moebel.erase(k)
			if art == "":
				continue
			var n := Node3D.new()
			n.position = pl[0]
			n.rotation.y = pl[1]
			n.set_meta("art", art)
			haus.add_child(n)
			g.moebel[k] = n
			n.visible = not (mein and ein().hand == k)
			if art == "u":  # Kreide-Umriss auf dem Boden: hier kann etwas hin
				var u := _mi(n, "MoebelUmriss", Vector3(0, 0.012, -0.45 if k in AN_WAND else 0.0))
				u.scale = Vector3(0.9, 1.0, 1.9) if k == "bett" else Vector3(0.7, 1.0, 0.7) if k in ["ofen", "tisch"] else Vector3(1.4, 1.0, 1.0) if k == "teppich" else Vector3(1.6, 1.0, 0.5)
				continue
			var mm: MeshInstance3D = ein().baue(k, n)
			ein().faerben(mm, k, d)
			if k == "teppich":  # jede Hütte hat ihr eigenes Muster (Punkt 174)
				mm.mesh = main.glb_mesh(STUBE, "Teppich%d" % (i % 4))
				mm.material_override = main.zonen.blick_stoff
			elif k == "bett":
				for si in mm.mesh.get_surface_count():
					if str(mm.mesh.surface_get_material(si).resource_name).begins_with("DeckeRot"):
						mm.set_surface_override_material(si, ein().fk.mat(DECKE[i % 4]))
			if k == "ofen" and not headless:
				var gl := _mi(n, "OfenGlut", Vector3.ZERO)
				gl.set_meta("glut", true)
				var feuer: CPUParticles3D = main.Rauch.flammen(4, 0.24, 0.05)  # Runde 210: im Ofen flackert es (vorher ein weißes Rechteck)
				feuer.position = Vector3(0, 0.33, -0.33)
				feuer.visibility_range_end = 14.0
				n.add_child(feuer)
				var licht := OmniLight3D.new()  # der Ofen macht die Stube warm und hell
				licht.position = Vector3(0, 1.7, -0.9)
				licht.light_color = Color(1.0, 0.8, 0.55)
				licht.light_energy = 1.3
				licht.omni_range = 5.0
				licht.distance_fade_enabled = true
				licht.distance_fade_begin = 25.0
				licht.distance_fade_length = 8.0
				n.add_child(licht)
			elif k == "axtwand":
				_axtwand(n)
			elif k == "trophaeen":
				_trophaeen(n, name)
			elif k == "andenken":
				_andenken(n)
			elif k == "zaehl":
				_zaehl(n, g)
			elif k == "goldwand":
				ein().fk.goldplatten.haengen(n, name, i)
			if g.get("plopp", "") == k:
				mm.scale = SKALA.get(k, Vector3.ONE) * 0.2
				mm.create_tween().tween_property(mm, "scale", SKALA.get(k, Vector3.ONE), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		g.plopp = ""
		var sh: int = clampi(int(ceil(float(d.get("holz", 0.0)) / 4.0)), 0, STAPEL_MAX)
		for k in g.stapel.size():
			(g.stapel[k] as Node3D).visible = k < sh


## Punkt 174: Lampe, Girlande und Wappen, die zum Dach der Hütte passen (Sonne, Sterne, Blumen, Pilze), dazu der Name des Bewohners
func _stube(haus: Node3D, i: int, st: int) -> Label3D:
	var n := Node3D.new()
	n.position.y = BODEN[st] - BODEN[2]
	n.scale = Vector3(INNEN[st] / INNEN[2], 1.0, INNEN[st] / INNEN[2])
	haus.add_child(n)
	var mi: MeshInstance3D = ein().fk.teil(n, "stube198", "Stube%d" % (i % 4), Vector3.ZERO)
	mi.material_override = main.zonen.blick_stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 25.0
	var l: Label3D = ein().fk.schild(n, "", Vector3(0, 2.37, INNEN[2] - 0.17), 30, Color(0.3, 0.16, 0.05))
	l.set_meta("schrift_frei", true)
	l.visibility_range_end = 14.0
	return l


func _moebel_mesh(k: String) -> Mesh:
	return main.glb_mesh("res://models/funde.glb" if k in NEU else GLB, MOEBEL[k][3])


## Update 224: eure schönsten Funde aus dem Wald, die seltensten zuerst. Sie stellen sich von selbst ins Regal
func regalfunde() -> Array:
	var da: Dictionary = main.funktionen.museum.FUNDE
	var l: Array = main.funktionen.museum.funde().filter(func(id): return da.has(id))
	l.sort_custom(func(a, b): return int(da[a][2]) > int(da[b][2]))
	return l.slice(0, 8)


## Zuerst die Funde, dahinter für je zwei freigeschaltete Zonen eine kleine Schnitzerei
func _andenken(n: Node3D) -> void:
	var funde := regalfunde()
	for j in mini(12, funde.size() + main.unlocked_zone / 2):
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh("res://models/funde.glb", "Fund_" + str(funde[j]) if j < funde.size() else "Andenken%d" % ((j - funde.size()) % 5))
		if j < funde.size():
			var b: AABB = mi.mesh.get_aabb()
			mi.scale = Vector3.ONE * minf(0.27 / maxf(b.size.x, b.size.z * 1.4), 0.34 / b.size.y)
		mi.position = Vector3(0.54 - (j % 4) * 0.36, 0.645 + (j / 4) * 0.5, -0.13) * SKALA.andenken
		mi.rotation.y = 0.3 * sin(j * 2.4)
		mi.visibility_range_end = 25.0
		n.add_child(mi)


func _zaehl(n: Node3D, g: Dictionary) -> void:
	var l := Label3D.new()
	l.font = main.font_bold
	l.font_size = 40
	l.pixel_size = 0.0045
	l.modulate = Color(0.97, 0.94, 0.84)
	l.outline_size = 0
	l.position = Vector3(0, 1.42, -0.075)
	l.rotation.y = PI
	l.visibility_range_end = 25.0
	n.add_child(l)
	g["zaehl"] = l
	_zaehlen(g)


func _zaehlen(g: Dictionary) -> void:
	var l = g.get("zaehl")
	if l != null and is_instance_valid(l):
		var s := "%s\nBäume" % main.fmt(float(main.stats.get(g.name, {}).get("baeume", 0)))
		if l.text != s:
			l.text = s


func _axtwand(n: Node3D) -> void:
	# Runde 215: nur die besonderen hängen hier (gefundene, legendäre und Opas), die selbst geschmiedeten nicht
	var ids: Array = main.aexte.owned().keys().filter(func(k): return int(k) >= main.aexte.SAMMEL.size() or main.aexte.SAMMEL[int(k)].src != "schmied") if main.aexte else []
	ids.sort_custom(func(a, b): return int(a) > int(b))
	for j in mini(4, ids.size()):
		var mi := MeshInstance3D.new()
		mi.mesh = main.aexte.mesh(int(ids[j]))
		mi.position = Vector3(-0.6 + j * 0.4, 1.12, -0.1)
		mi.rotation = Vector3(0, -PI / 2.0, 0)
		mi.scale = Vector3.ONE * 0.6
		n.add_child(mi)


func _trophaeen(n: Node3D, name: String) -> void:
	var st: Dictionary = main.stats.get(name, {})
	var anz: int = mini(5, int(st.get("spezial", 0)))
	for j in anz:
		_mi(n, "TrophaePokal", Vector3(-0.56 + j * 0.28, 1.25, -0.14))


## Freie Plätze am Camp-Rand, einer nach dem anderen (nichts darf ineinander stecken, Bäume im Weg werden gerodet)
func _platz() -> void:
	var c: Vector3 = Vector3(main.CENTER.x, 0, main.CENTER.z)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var belegt: Array = []
	for gi in grund.size():
		var g: Dictionary = grund[gi]
		var n: Node3D = g.node
		if main.lager_platz(n, PLATZ):  # Update 132: fester Platz im Lagerplan
			g["wertung"] = 0.0
			belegt.append(n.global_transform * PLATZ)
			continue
		var ziel_w := STRASSE_W + (gi - 1.5) * STRASSE_SCHRITT  # Adrian: Häuser nebeneinander wie eine Straße, nicht verstreut
		var best := 1e9
		var wahl := c
		var dreh := 0.0
		for abst in [27.0, 31.0, 35.0, 39.0, 43.0, 47.0, 51.0, 55.0, 59.0, 63.0]:
			for w in 24:
				var ang := w * TAU / 24.0 + 0.1
				var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
				n.position = p
				n.rotation.y = atan2(-(c - p).x, -(c - p).z)
				var meins: AABB = n.global_transform * PLATZ
				var s: float = _harte_treffer(n, alle) * 100000.0 + abst * 2.0 + _baeume(meins).size() * 3.0 + absf(wrapf(ang - ziel_w, -PI, PI)) * 900.0
				for bx in belegt:
					if meins.intersects(bx):
						s += 1000000.0
				if s < best:
					best = s
					wahl = p
					dreh = n.rotation.y
		n.position = wahl
		n.rotation.y = dreh
		g["wertung"] = best
		belegt.append(n.global_transform * PLATZ)
	if multiplayer.is_server():
		var ids := PackedInt32Array()
		for bx in belegt:
			for t in _baeume(bx):
				if main.t_state[t] == 0:
					main.t_state[t] = 2
					ids.append(t)
		if not ids.is_empty():
			main.set_tree_states.rpc(ids, 2)


## Treffer ohne Bäume: Baum-Körper gibt es nur nahe beim Spieler (Host und Client sollen gleich wählen), Bäume werden gerodet
## Wer im Spiel ist, bei dem brennt abends Licht. Sonst sind die Fenster dunkel
func licht_an(nm: String) -> bool:
	return nm != "" and (main.day_time > 0.72 or main.day_time < 0.27) and main.players_node.get_children().any(func(p): return str(p.player_name) == nm)


func _fenster(g: Dictionary) -> void:
	if not is_instance_valid(g.get("hm")):
		return
	var hm: MeshInstance3D = g.hm
	var hell := licht_an(g.name)
	var lage := 2 if hell else (0 if main.is_night() else 1)  # Licht, dunkel oder Himmel am Tag
	if hm.get_meta("lage", -1) == lage:
		return
	hm.set_meta("lage", lage)
	for i in hm.mesh.get_surface_count():
		var alt: Material = hm.mesh.surface_get_material(i)
		if alt and alt.resource_name == "Window":
			var m := StandardMaterial3D.new()
			m.albedo_color = [Color(0.2, 0.27, 0.33), Color(0.62, 0.82, 0.95), Color(1.0, 0.8, 0.42)][lage]
			m.emission_enabled = lage > 0
			m.emission = Color(1.0, 0.42, 0.09) if hell else Color(0.5, 0.75, 0.95)
			m.emission_energy_multiplier = 1.2 if hell else 0.35
			hm.set_surface_override_material(i, m)
			if hell and not hm.has_node("Schein"):
				var l := OmniLight3D.new()  # warmer Schein vor der Haustür, die Fenster sind an den Seiten
				l.name = "Schein"
				l.position = Vector3(0, 1.9, -2.9)
				l.light_color = Color(1.0, 0.72, 0.38)
				l.light_energy = 1.6
				l.omni_range = 6.5
				l.distance_fade_enabled = true
				l.distance_fade_begin = 45.0
				hm.add_child(l)
	if hm.has_node("Schein"):
		(hm.get_node("Schein") as Node3D).visible = hell


func _harte_treffer(n: Node3D, alle: Array) -> int:
	var k := 0
	for z in main.stationen._treffer(n, alle, PLATZ):
		if not (z is Object and z.has_meta("tree_index")):
			k += 1
	return k


func _baeume(box: AABB) -> Array:
	var out := []
	var g := box.grow(1.0)
	for dx in range(floori(g.position.x / main.CHUNK), floori(g.end.x / main.CHUNK) + 1):
		for dz in range(floori(g.position.z / main.CHUNK), floori(g.end.z / main.CHUNK) + 1):
			for t in main.chunk_trees.get(Vector2i(dx, dz), PackedInt32Array()):
				var tp: Vector3 = main.tree_pos(t)
				if g.has_point(Vector3(tp.x, 1.0, tp.z)):
					out.append(t)
	return out


func _process(delta: float) -> void:
	if main == null or not main.in_game or grund.is_empty():
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 5.5) or (platziert == 1 and platz_t > 9.0):  # nach Holzhof, Bäumen und Deko
		platziert += 1
		_platz()
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		if multiplayer.is_server():
			_neue_besitzer()
		var s := str(namen()) + str(main.prog.get("haus", {})) + str(main.prog.get("goldplatten", {})) + str(main.prog.get("stube", {})) + "t%d" % main.draussen.klima.tage() + str(main.aexte.owned().size() if main.aexte else 0) + "z%d" % (main.unlocked_zone / 2) + "f%d" % regalfunde().size()
		for g in grund:
			_zaehlen(g)
		if s != sig:
			sig = s
			auffrischen()
		if not headless:
			for g in grund:
				_fenster(g)
	if headless or platziert == 0:
		return
	_schauen()


## Host: jeder, der mitspielt, bekommt ein Grundstück
func _neue_besitzer() -> void:
	var neu := false
	var alle: Dictionary = main.prog.get("haus", {})
	if alle.size() > PLAETZE and float(alle.get("Holzfaeller", {}).get("holz", 1.0)) == 0.0:  # leeres Grundstück für den Platzhalter-Namen, bis Update 164
		alle.erase("Holzfaeller")
		neu = true
	for p in main.players_node.get_children():
		var nm := str(p.get("player_name")) if "player_name" in p else ""
		if nm != "" and p.bekannt() and not (main.prog.get("haus", {}) as Dictionary).has(nm):
			_setzen(nm, {"st": 0, "holz": 0.0, "m": {}})
			neu = true
		if nm != "" and p.bekannt():
			neu = _platz_geben(nm, int(p.peer_id)) or neu
	if neu:
		main.sync_prog.rpc(main.prog)


## Host: wer da ist und kein Grundstück hat, bekommt das von jemandem, der lange weg ist. Dessen Haus samt Möbeln, Holz und Forst bleibt
## unter seinem Namen in den Daten eingelagert und kommt auf demselben Weg zurück, sobald er wieder mitspielt.
func _platz_geben(nm: String, peer: int) -> bool:
	if nm in namen():
		return false
	var i := platz_von_fernen(_da())
	if i < 0:
		if not wartet.has(nm):
			wartet[nm] = true
			main._tell(peer, "Zurzeit ist kein Grundstück frei. Sobald ein Nachbar länger weg ist, bekommst du seinen Platz.")
		return false
	var l := namen()
	var weg: String = l[i]
	l[i] = nm
	main.prog["hausplatz"] = l
	wartet.erase(nm)
	main._send_team(0, ("%s ist wieder da! Das eingelagerte Haus steht wieder. Das von %s wartet solange im Lager." if stufe(nm) > 0 else "%s bekommt ein Grundstück. Das Haus von %s ist gut eingelagert und kommt mit seinem Besitzer zurück.") % [nm, weg])
	return true


func _da() -> Array:
	return main.players_node.get_children().map(func(p): return str(p.get("player_name")))


## Grundstück dessen, der am längsten weg ist (mindestens WEG_TAGE), -1 = keins. Der Besitzer der Welt behält seins immer
func platz_von_fernen(da: Array) -> int:
	var l := namen()
	if l.size() < PLAETZE:
		return -1
	var leute: Dictionary = main.prog.get("leute", {})
	var heute := Time.get_unix_time_from_datetime_string(Time.get_date_string_from_system())
	var best := -1
	var lang := float(WEG_TAGE)
	for i in l.size():
		if l[i] in da or l[i] == str(main.prog.get("wirt", "")):
			continue
		var bis := str(leute.get(l[i], {}).get("bis", ""))
		var tage: float = (heute - Time.get_unix_time_from_datetime_string(bis)) / 86400.0 if bis != "" else 9999.0
		if tage >= lang and (best < 0 or tage > lang):
			lang = tage
			best = i
	return best


# ---------------------------------------------------------------- Hinschauen, Karte, [E]

func _schaut(i: int, wo: Vector3, reich: float, genau := 0.85) -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	var z := _welt(i, wo)
	if main._flat(lp.global_position).distance_to(main._flat(z)) > reich:
		return false
	return main.interact.blick(z, self) > genau


func _schauen() -> void:
	ziel = []
	var lp = main.local_player
	if lp == null:
		return
	var ich := str(lp.player_name)
	for i in grund.size():
		var g: Dictionary = grund[i]
		if main._flat(lp.global_position).distance_to(main._flat((g.node as Node3D).global_position)) > 14.0:
			continue
		var mein: bool = g.name == ich
		if _schaut(i, STAPEL_POS + Vector3(0, 0.8, 0), 4.5):
			ziel = ["stapel", i, ""]
		elif _schaut(i, SCHILD_POS + Vector3(0, 1.3, 0), 5.0):
			ziel = ["schild", i, ""]
		else:
			var best := 0.9
			for k in g.moebel:
				var n: Node3D = g.moebel[k]
				if not is_instance_valid(n) or not n.visible:
					continue
				var wo: Vector3 = HAUS_POS + n.transform * (ein().kasten(k) as AABB).get_center() if not k in MOEBEL else HAUS_POS + n.position + Vector3(0, 1.4 if k in AN_WAND else (0.05 if k == "teppich" else 0.4), 0)
				if _schaut(i, wo, 3.2, best):
					best = main.interact.blick(_welt(i, wo), self)
					ziel = ["moebel", i, k]
		if not ziel.is_empty():
			_karte(i, mein)
			return


func _karte(i: int, mein: bool) -> void:
	var st = main.stationen
	if st == null:
		return
	var g: Dictionary = grund[i]
	var name: String = g.name
	var s := ""
	var wo: Vector3
	var stu := stufe(name)
	if name == "":
		s = "[b]Freies Grundstück[/b]\nKommt ein Freund dazu, baut er hier sein Haus."
		wo = _welt(i, SCHILD_POS + Vector3(0, 2.2, 0))
	elif ziel[0] == "stapel":
		s = "[b]Holzstapel von %s[/b]: [b]%d Holz[/b]\nStämme abladen: normal 1, schön 2, prächtig 3 Holz." % [name, int(holz(name))]
		if mein:
			s += "\n[color=#2f7a1f][b][E] Stämme vom Rücken abladen[/b][/color]" if int(main.carry.get(main.local_player.peer_id, 0)) > 0 else "\n[color=#6b4a1e]Du trägst gerade kein Holz.[/color]"
		wo = _welt(i, STAPEL_POS + Vector3(0, 1.9, 0))
	elif ziel[0] == "schild":
		s = "[b]Haus von %s: %s[/b]\nKomfort %d: [b]+%d %%[/b] Geld beim Verkaufen (ausgeschlafen)." % [name, STUFEN[stu], komfort(name), komfort(name)]
		if stu < 3:
			s += "\nNächste Stufe: [b]%s[/b] für %d Holz (Stapel: %d)." % [STUFEN[stu + 1], KOSTEN[stu + 1], int(holz(name))]
			if mein:
				s += "\n[color=#2f7a1f][b][E] Ausbauen[/b][/color]" if holz(name) >= KOSTEN[stu + 1] else "\n[color=#6b4a1e]Bring Stämme zum Holzstapel.[/color]"
		else:
			s += "\nDas Blockhaus ist fertig. Richte es ein!"
		if not mein and index_von(str(main.local_player.player_name)) < 0:
			s += "\n[color=#6b4a1e]Zurzeit kein Platz frei. Ist ein Nachbar %d Tage weg, baust du hier.[/color]" % WEG_TAGE
		wo = _welt(i, SCHILD_POS + Vector3(0, 2.3, 0))
	else:
		var k: String = ziel[2]
		var hat: bool = (daten(name).get("m", {}) as Dictionary).has(k)
		if not hat and not MOEBEL.has(k):
			return
		s = "[b]%s[/b]  ·  +1 Komfort\n" % ein().info(k)[0]
		if hat and not MOEBEL.has(k):
			s += ein().satz(k)
		elif hat:
			s += {"bett": "Leg dich nachts hinein, dann wachst du morgens hier auf.", "ofen": "Knistert gemütlich. Nur zum Wärmen.", "axtwand": "Hier hängen nur die besonderen Äxte: gefundene, legendäre und die von Opa.", "trophaeen": "Ein Pokal für jeden Bossbaum und jeden besonderen Baum, den du fällst.",
				"andenken": "Eure schönsten Funde aus dem Wald stellen sich von selbst hierher. Dazu kommt für je zwei Zonen eine Schnitzerei.", "zaehl": "So viele Bäume hast du schon gefällt.", "tisch": "Hier wartet immer eine warme Tasse.", "teppich": "Weich und warm unter den Füßen."}[k]
		else:
			s += "Aus eigenem Holz: %d Holz (Stapel: %d)." % [int(MOEBEL[k][1]), int(holz(name))]
			if mein:
				s += "\n[color=#2f7a1f][b][E] Bauen[/b][/color]" if holz(name) >= int(MOEBEL[k][1]) else "\n[color=#6b4a1e]Bring Stämme zum Holzstapel.[/color]"
		if hat and mein and stu >= 2 and (k == "bett" or main.funktionen.hausbesuch.kann(k)):
			s += "\n[color=#6b4a1e]Umstellen geht an der Möbelkiste.[/color]"
		wo = _welt(i, HAUS_POS + (g.moebel[k] as Node3D).position + Vector3(0, 1.8, 0))
	st.fremd = [wo, main.icon_tex("st_huette"), s]


func target(_pos: Vector3) -> Array:
	if ziel.is_empty() or main.local_player == null or main.overlay_kind != "":
		return []
	var g: Dictionary = grund[ziel[1]]
	var name: String = g.name
	var hat: bool = ziel[0] == "moebel" and (daten(name).get("m", {}) as Dictionary).has(ziel[2])
	if ziel[0] == "moebel" and not hat and not MOEBEL.has(ziel[2]):
		return []  # gerade abgebaut, das Bild ist einen Moment alt
	if ziel[0] == "moebel" and ziel[2] == "bett" and main.funktionen.bettbaum.steht(name):
		return []  # Update 213: erst den Baum im Bett fällen
	if hat and ziel[2] == "bett" and name == str(main.local_player.player_name):
		return ["fk", str(main.funktionen.schlafplatz.name), "bett"]  # Update 224: im eigenen Bett schlafen
	if hat and main.funktionen.hausbesuch.kann(ziel[2]):
		return main.funktionen.hausbesuch.ziel(ziel[1], ziel[2])  # hinsetzen und Musik darf auch der Besuch
	if name != str(main.local_player.player_name):
		return []
	match ziel[0]:
		"stapel":
			return ["haus", "stapel"] if int(main.carry.get(main.local_player.peer_id, 0)) > 0 else []
		"schild":
			return ["haus", "haus"] if stufe(name) < 3 else []
		"moebel":
			return ["haus", ziel[2]] if not hat else ["haus", "um", ziel[2]] if stufe(name) >= 2 else []
	return []


func prompt(t: Array) -> String:
	var name := str(main.local_player.player_name)
	match t[1]:
		"um":
			return "[E] Umstellen: %s" % ein().info(t[2])[0]
		"stapel":
			return "[E] Holz abladen (%d Stämme)" % int(main.carry.get(main.local_player.peer_id, 0))
		"haus":
			return "[E] Ausbauen: %s (%d / %d Holz)" % [STUFEN[stufe(name) + 1], int(holz(name)), KOSTEN[stufe(name) + 1]]
	return "[E] %s bauen (%d / %d Holz)" % [MOEBEL[t[1]][0], int(holz(name)), int(MOEBEL[t[1]][1])]


func use(t: Array) -> void:
	if t[1] == "stapel":
		req_abladen.rpc_id(1)
	elif t[1] == "um":
		ein().aufnehmen(t[2])
	else:
		req_bauen.rpc_id(1, t[1])


## Mein Haus für den Kompass
func mein_pos() -> Variant:
	if main.local_player == null:
		return null
	var i := index_von(str(main.local_player.player_name))
	return _welt(i, HAUS_POS) if i >= 0 and i < grund.size() and platziert > 0 else null


# ---------------------------------------------------------------- Selbsttest, Kontrollbilder, Prüfung

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("haus")
	var nm: String = main._pname(1)
	main.prog["haus"] = {nm: {"st": 0, "holz": 0.0, "m": {}}}
	var zeit: float = main.day_time
	main.day_time = 0.9
	var nachts := licht_an(nm)
	main.day_time = 0.5
	if not nachts or licht_an(nm) or licht_an("Freund, der schläft"):
		f.append("haus licht")
	main.day_time = zeit
	main._set_carry_list(1, [[1, 10.0, 3], [1, 10.0, 2], [1, 10.0], [1, 10.0, 0]])
	var pkt := abladen(1)
	if absf(pkt - 7.0) > 0.01 or int(main.carry.get(1, 0)) != 0 or absf(holz(nm) - 7.0) > 0.01:
		f.append("haus abladen %.1f %.1f" % [pkt, holz(nm)])
	if bauen_logik(nm, "haus") == "" or bauen_logik(nm, "bett") == "":
		f.append("haus ohne holz gebaut")
	main.prog.haus[nm].holz = 200.0
	var e1 := bauen_logik(nm, "haus")
	var e2 := bauen_logik(nm, "bett")
	var e3 := bauen_logik(nm, "ofen")
	if e1 != "" or e2 != "" or e3 == "" or stufe(nm) != 1 or absf(holz(nm) - 182.0) > 0.01 or komfort(nm) != 2:
		f.append("haus bauen '%s' '%s' '%s' %d %.1f" % [e1, e2, e3, stufe(nm), holz(nm)])
	bauen_logik(nm, "haus")
	bauen_logik(nm, "haus")
	if stufe(nm) != 3 or bauen_logik(nm, "haus") == "" or absf(komfort_mult(1) - 1.04) > 0.001:
		f.append("haus stufen %d %.3f" % [stufe(nm), komfort_mult(1)])
	var satt := {}
	for k in MOEBEL:
		satt[k] = 1
		if _moebel_mesh(k) == null:
			f.append("haus modell " + k)
	main.prog.haus[nm].m = satt
	if komfort(nm) != KOMFORT_MAX:
		f.append("haus komfort grenze %d" % komfort(nm))
	var stuben := {}
	for i in 4:  # Punkt 174: jede Hütte hat ihre eigene Einrichtung, alles darin passt zwischen die Wände
		var sm: Mesh = main.glb_mesh(STUBE, "Stube%d" % i)
		stuben[main.glb_mesh(STUBE, "Teppich%d" % i)] = sm
		if sm == null or sm.get_aabb().end.x > INNEN[2] or sm.get_aabb().end.z > INNEN[2] or sm.get_aabb().position.y < 1.95:
			f.append("haus stube %d" % i)
	if stuben.size() != 4 or stuben.has(null):
		f.append("haus teppiche %d" % stuben.size())
	for k in MOEBEL:  # alle Möbel stehen im Blockhaus innen (nicht in der Wand)
		var pl: Vector3 = moebel_platz(k, 3)[0]
		if absf(pl.x) > INNEN[3] or absf(pl.z) > INNEN[3]:
			f.append("haus moebel %s %s" % [k, str(pl)])
	# der fünfte Spieler: Platz tauschen, Haus einlagern, wiederkommen
	var alt_p := [main.prog.get("hausplatz"), main.prog.get("leute"), main.prog.get("wirt")]
	var alle := {}
	for n in ["Wirt", "Lina", "Ole", "Mia", "Tom"]:
		alle[n] = {"st": 3 if n == "Ole" else 1, "holz": 5.0, "m": {"bett": 1}, "p": {}}
	main.prog["haus"] = alle
	main.prog["wirt"] = "Wirt"
	main.prog.erase("hausplatz")
	var heute := Time.get_date_string_from_system()
	main.prog["leute"] = {"Wirt": {"bis": "2020-01-01"}, "Lina": {"bis": heute}, "Ole": {"bis": "2026-01-01"}, "Mia": {"bis": "2025-12-01"}, "Tom": {"bis": heute}}
	if index_von("Tom") >= 0 or platz_von_fernen(["Tom", "Mia", "Ole"]) != -1 or platz_von_fernen(["Tom", "Mia"]) != 2 or platz_von_fernen(["Tom"]) != 3:
		f.append("haus fünfter %s %d" % [namen(), platz_von_fernen(["Tom"])])
	_platz_geben("Tom", 1)
	if namen() != ["Wirt", "Lina", "Ole", "Tom"] or not main.prog.haus.has("Mia") or _platz_geben("Tom", 1):
		f.append("haus getauscht %s" % [namen()])
	main.prog.leute.Tom.bis = "2026-01-02"
	main.prog.leute.Ole.bis = heute
	_platz_geben("Mia", 1)
	if namen() != ["Wirt", "Lina", "Ole", "Mia"] or stufe("Mia") != 1 or not main.prog.haus.has("Tom"):
		f.append("haus wieder da %s" % [namen()])
	for i in 3:
		if alt_p[i] == null:
			main.prog.erase(["hausplatz", "leute", "wirt"][i])
		else:
			main.prog[["hausplatz", "leute", "wirt"][i]] = alt_p[i]
	if alt == null:
		main.prog.erase("haus")
	else:
		main.prog["haus"] = alt
	return f


func posen() -> void:
	var ma = main
	var lp = ma.local_player
	var nm := str(lp.player_name)
	ma.shot_posen.append(["haus_zelt", func():
		ma.prog["haus"] = {nm: {"st": 1, "holz": 30.0, "m": {"bett": 1}}, "Freund": {"st": 3, "holz": 50.0, "m": {"bett": 1, "ofen": 1, "axtwand": 1, "trophaeen": 1}}}
		await get_tree().create_timer(1.0).timeout
		_vorne(0, 9.0, 2.0)])
	ma.shot_posen.append(["haus_huette", func():
		ma.prog["haus"][nm] = {"st": 2, "holz": 44.0, "m": {"bett": 1}}
		ma.prog["haus"] = ma.prog["haus"].duplicate(true)
		await get_tree().create_timer(1.0).timeout
		_vorne(0, 8.0, 2.2)])
	ma.shot_posen.append(["haus_block", func(): _vorne(1, 10.0, 2.6)])
	ma.shot_posen.append(["haus_nacht", func():  # links wohnt, wer mitspielt, rechts ein Freund, der nicht da ist
		ma.prog["haus"] = {nm: {"st": 3, "holz": 44.0, "m": {"bett": 1}}, "Freund": {"st": 3, "holz": 50.0, "m": {"bett": 1}}}
		ma.day_time = 0.86
		await get_tree().create_timer(2.0).timeout
		_schraeg(0)])
	ma.shot_posen.append(["haus_nacht2", func(): _schraeg(1)])
	ma.shot_posen.append(["haus_innen", func():
		ma.day_time = 0.45
		var g: Node3D = grund[1].node
		ma._pose(g.global_transform * (HAUS_POS + Vector3(0.3, 0.2, -1.6)), g.global_transform * (HAUS_POS + Vector3(-0.3, 1.0, 1.5)), -0.05)])
	ma.shot_posen.append(["haus_grund", func():
		var g: Node3D = grund[0].node
		ma._pose(g.global_transform * Vector3(0.5, 6.0, -12.0), g.global_transform * Vector3(0.5, 0.5, 0.5), -0.35)])


func _schraeg(i: int) -> void:
	var g: Node3D = grund[i].node
	main._pose(g.global_transform * (HAUS_POS + Vector3(-6.0, 0.3, -6.0)), g.global_transform * (HAUS_POS + Vector3(0, 1.5, 0)), -0.02)


func _vorne(i: int, abst: float, hoehe: float) -> void:
	var g: Node3D = grund[i].node
	main._pose(g.global_transform * (HAUS_POS + Vector3(1.0, 0.5, -abst)), g.global_transform * (HAUS_POS + Vector3(0, hoehe * 0.5, 0)), -0.1)


func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for g in grund:
		out.append_array(main.stationen._treffer(g.node, alle, PLATZ))
	return out


func check() -> void:
	await get_tree().create_timer(12.0).timeout
	for z in pruef():
		print("U121CHECK grund ", z.get_path(), " ", z.global_position)
	for i in grund.size():
		var a: AABB = (grund[i].node as Node3D).global_transform * PLATZ
		for j in range(i + 1, grund.size()):
			if a.intersects((grund[j].node as Node3D).global_transform * PLATZ):
				print("U121CHECK grundstücke %d und %d überlappen" % [i, j])
		var hh = main.holzhof.node if main.holzhof else null
		if hh and a.intersects(hh.global_transform * main.holzhof.PLATZ):
			print("U121CHECK grund %d im Holzhof" % i)
		var lebend := 0
		for t in _baeume(a):
			if main.t_state[t] == 0:
				lebend += 1
		if lebend > 0:
			print("U121CHECK grund %d: %d Bäume stehen drin" % [i, lebend])
		print("U121CHECK platz %d %s abst %.1f wertung %.0f" % [i, str((grund[i].node as Node3D).global_position), main._flat((grund[i].node as Node3D).global_position).distance_to(main._flat(main.CENTER)), float(grund[i].get("wertung", -1))])
	_innen_check()
	if main.forst:
		main.forst.check_innen()
	print("U121CHECK fertig")


## Möbel dürfen nicht in Wänden oder ineinander stecken (alle Stufen, alle Möbel)
func _innen_check() -> void:
	for st in [1, 2, 3]:
		var boxen := []
		var wand := AABB(Vector3(-INNEN[st], 0.0, -INNEN[st]), Vector3(2 * INNEN[st], 4.0, 2 * INNEN[st]))
		for k in MOEBEL:
			if st < int(MOEBEL[k][2]):
				continue
			var pl := moebel_platz(k, st)
			var mm: Mesh = _moebel_mesh(k)
			var tf := Transform3D(Basis(Vector3.UP, pl[1]).scaled(SKALA.get(k, Vector3.ONE)), pl[0])
			var b: AABB = tf * mm.get_aabb()
			if st == 1:
				b = b.grow(-0.05)
			if not wand.encloses(b.grow(-0.02)):
				print("U121CHECK möbel %s in Stufe %d ragt aus dem Raum: %s" % [k, st, str(b)])
			for o in boxen:
				if b.intersects(o[1]):
					print("U121CHECK möbel %s und %s überlappen (Stufe %d)" % [k, o[0], st])
			boxen.append([k, b])
