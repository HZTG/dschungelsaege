extends "res://campwesen.gd"
## Update 213: seltene Tage, an denen im Dschungel alles anders ist. Der Host würfelt an jedem neuen Camp-Tag, alle sehen dasselbe.
## - Mondtag: alles ist leicht. Man springt dreimal so hoch und schwebt herunter, Stämme heben ab und treiben langsam davon, ein Riesenmond
##   steht am Taghimmel. Verloren geht nichts: jeder Stamm treibt höchstens ABTRIEB Meter weit, lässt sich dort aufheben und sinkt abends zurück.
## - Rückwärtstag (ganz selten): alle laufen rückwärts und verabschieden sich zur Begrüßung.
## - Kerbentag (Update 216): die weiche Stelle springt immer von unten nach oben. Triffst du beide nacheinander, fliegt ein Keil aus dem Baum.
##   Zusammen KEILE am Tag, dann gibt es ein kleines Fest, und wer die meisten hat, ist Kerben-König.
## - Runde 216: Riesenkopf-Tag, Stummfilm-Tag und Musical-Tag (sonderschau.gd zeigt sie). Abschalten: Einstellungen > Komfort. Schaltet der Gastgeber ab, würfelt niemand mehr.
## - Runde 219: Alles-redet-Tag (redetag.gd), Erzähler-Tag (erzaehler.gd) und Verkehrter Tag (verkehrt.gd).
## Daten: main.prog.sondertag {tag, art: "" / "mond" / "rueck" / "kerbe" / "kopf" / "stumm" / "musical" / "redet" / "luege" / "gross", n: Keile heute, wer: {Name: Keile}, vor: letzter gewürfelter Tag, wahl: 1 = ausgesucht, morgen: bestellt (tagwahl.gd)}. main.wende = PI am Rückwärtstag (wer läuft, dreht sich um).

const AB_ZONE := 3
const AB_TAG := 4
const PAUSE := 5                 # so viele Tage bleibt es danach mindestens normal
const MOND := 0.085
const RUECK := 0.025             # Wunsch: "Ganz selten"
const KERBE := 0.085
const KEILE := 30
const KEIL_K := 0.1              # so viel vom Baum nimmt ein Keil mit
const KOPF := 0.06
const STUMM := 0.05
const MUSICAL := 0.055
const NEU219 := 0.045            # Runde 219: je "redet", "luege" und "gross". Zusammen kommen verrückte Tage so oft wie vorher
const HOCH := 3.0
const LEICHT := 0.5              # Schwerkraft im Mondsprung
const DECKE := 6.0               # Zäune und Tore sind 7 m hoch, darüber springt niemand
const ABTRIEB := 2.4
const TREIB_N := 60              # so viele Stämme schweben zugleich
const TREIB_WEIT := 45.0
const DEKO_N := 9
const HALLO := ["Tschüss! Schön, dass du da bist!", "Auf Wiedersehen! Komm rein!", "Bis morgen! Wie geht es dir?", "Mach's gut! Hast du mich vermisst?", "Gute Nacht! Heute ist so ein schöner Morgen."]
const LEICHTES := ["Huch! Mein Hammer ist gerade weggeflogen.", "Ich wiege heute nur einen halben Keks.", "Hüpf mal! Ganz oben ist die Luft lustig.", "Mein Frühstück schwebt. Ich jage es schon seit Stunden."]

const KOEPFE := ["Mein Kopf ist heute so schwer. Das müssen die vielen Gedanken sein.", "Ich passe nicht mehr durch die Tür!", "Du hast da was im Gesicht. Viel Gesicht.", "Mein Hut ist heute eher ein Knopf.", "Bitte nicht nicken. Sonst falle ich um."]
const GESANG := ["Guten Morgen, guten Morgen, heute sing ich ohne Sorgen!", "Holz, Holz, Holz! Darauf bin ich stolz!", "La la la! Und wieder da!", "Ich wollte nur kurz reden, jetzt sing ich für jeden!", "Was kostet das Brett? Das Singen macht es wett!"]
const STILL := ["(macht den Mund auf und zu)", "Ach! Wenn uns nur jemand hören könnte!", "(zeigt aufgeregt auf einen Baum)", "Fünf Bretter, bitte! Und eine Torte ins Gesicht!"]
const DINGREDE := ["Meine Tür hat mich heute beleidigt. Und sie hat recht.", "Sprich leise. Der Stuhl hört mit.", "Ich habe mich mit einem Eimer gestritten. Er hat gewonnen.", "Meine Kiste erzählt allen, was in ihr liegt. Peinlich."]
const GEDRUCKT := ["Das habe ich nie gesagt! Das hat die Schrift erfunden!", "Laut der Schrift bin ich heute ein Pferd. Wieher.", "Glaub kein Wort. Auch nicht dieses.", "Da steht, ich hätte geheiratet. Weiß jemand, wen?"]
const VERKEHRT := ["Hast du das Huhn gesehen? Es hat MICH gefüttert.", "Ich habe einen Riesenbaum in der Tasche. Er piekst.", "Früher war mehr Baum. Und weniger Huhn.", "Bitte nicht auf die Riesenbäume treten."]
const ANSAGE := {"redet": "Heute ist Alles-redet-Tag! Kisten, Türen und Bäume haben etwas zu sagen. Eure Äxte auch, und die sind nicht zufrieden.",
	"luege": "Heute ist Erzähler-Tag! Eine Schrift erzählt alles, was ihr tut. Und sie lügt. Der Erzähler sitzt im Camp an seinem Pult.",
	"gross": "Heute ist Verkehrter Tag! Das Huhn ist riesig, und die Riesenbäume passen in eure Hand. Pflückt euch einen!",
	"kerbe": "Heute ist Kerbentag! Triff die weiche Stelle unten und dann oben, dann fliegt ein Keil heraus. Schafft ihr zusammen dreißig?", "mond": "Heute ist Mondtag! Alles ist federleicht: Springt mal, und passt auf eure Stämme auf!", "rueck": "Tschüss zusammen! Heute ist Rückwärtstag. Alle laufen verkehrt herum.",
	"kopf": "Heute ist Riesenkopf-Tag! Alle haben viel zu große Köpfe. Morgen passt der Hut wieder.", "stumm": "Heute ist Stummfilm-Tag! Alles ist schwarz-weiß, und das Klavier spielt dazu.", "musical": "Heute ist Musical-Tag! Alle singen, statt zu reden. Dreimal am Tag singt das ganze Camp."}

var schau: CanvasLayer
var an := ""                     # was heute gilt (alle Rechner)
var acc := 0.0
var gesehen := {}                # Stamm-Nummer -> Sekunden, seit er schwebt
var such := 0.0
var deko: Array = []
var mond: Node3D
var decke := {}


func bauen() -> void:
	if headless:
		return
	_schau()


func _schau() -> void:
	schau = preload("res://sonderschau.gd").new()
	schau.main = main
	schau.fk = fk
	add_child(schau)


func st() -> Dictionary:
	var d = main.prog.get("sondertag", {})
	return d if d is Dictionary else {}


func offen() -> bool:
	return int(main.unlocked_zone) >= AB_ZONE and tag() >= AB_TAG


func _host() -> void:
	if not offen() or not main.cfg.tage or int(st().get("tag", -1)) == tag():
		return
	var vor := int(st().get("vor", 0))
	var bestellt := str(st().get("morgen", ""))   # Runde 217: am Abreißkalender ausgesucht (tagwahl.gd), "vor" bleibt, wie es ist
	if ANSAGE.has(bestellt):
		main.prog["sondertag"] = {"tag": tag(), "art": bestellt, "vor": vor, "wahl": 1}
		main._send_team(0, ANSAGE[bestellt])
		return
	var art := wuerfeln(randf(), tag() - vor)
	main.prog["sondertag"] = {"tag": tag(), "art": art, "vor": tag() if art != "" else vor}
	if art != "":
		main._send_team(0, ANSAGE[art])


## Host, Runde 217: jemand hat am Abreißkalender einen Tag ausgesucht ("" = normal)
func setzen(wann: String, art: String) -> void:
	var d := st().duplicate()
	if wann == "heute":
		d.merge({"tag": tag(), "art": art, "wahl": 1}, true)
	elif art != "":
		d["morgen"] = art
	else:
		d.erase("morgen")
	main.prog["sondertag"] = d


static func wuerfeln(zufall: float, her: int) -> String:
	if her < PAUSE:
		return ""
	if zufall < RUECK:
		return "rueck"
	for e in [["mond", MOND], ["kerbe", KERBE], ["kopf", KOPF], ["stumm", STUMM], ["musical", MUSICAL], ["redet", NEU219], ["luege", NEU219], ["gross", NEU219]]:
		zufall -= e[1]
		if zufall < RUECK:
			return e[0]
	return ""


# ---------------------------------------------------------------- Kerbentag (Update 216)

var oben := false                # hier: wo die weiche Stelle gerade sitzt
var getroffen := 0               # lokal: Treffer unten und oben hintereinander
var keil_baum := -1
var keil_ms := {}                # Host


## player._place_weak: so hoch sitzt die Stelle heute, abwechselnd unten und oben
func kerb_hoehe(normal: float, h: float) -> float:
	if an != "kerbe" or h < 3.0:
		return normal
	return minf(1.95, h * 0.5) if oben else 0.75


## player.gd, nach jedem eigenen Hieb an einem Baum
func kerb_hieb(idx: int, crit: bool, pos: Vector3) -> void:
	if an == "redet":
		fk.redetag.hieb(crit)
	if an != "kerbe":
		return
	if idx != keil_baum:
		keil_baum = idx
		getroffen = 0
	if not crit:
		getroffen = 0
		return
	oben = not oben
	getroffen += 1
	if getroffen % 2 == 0:
		req_keil.rpc_id(1, idx, pos)


@rpc("any_peer", "call_local", "reliable")
func req_keil(idx: int, pos: Vector3) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or str(st().get("art", "")) != "kerbe" or idx < 0 or idx >= main.t_state.size() or main.t_state[idx] != 0 or main._tz_locked(idx):
		return
	if main._flat(p.global_position).distance_to(main.tree_pos(idx)) > main.tree_r(idx) + 4.5 or Time.get_ticks_msec() - int(keil_ms.get(s, -9999)) < 500:
		return
	keil_ms[s] = Time.get_ticks_msec()
	var wer: Dictionary = st().get_or_add("wer", {})
	var nm: String = main._pname(s)
	wer[nm] = int(wer.get(nm, 0)) + 1
	var n := int(st().get("n", 0)) + 1
	main.prog.sondertag["n"] = n
	keil_fx.rpc(idx, pos.clamp(main.tree_pos(idx) - Vector3(4, 0, 4), main.tree_pos(idx) + Vector3(4, 5, 4)), main._flat(p.global_position), n)
	if main.t_size[idx] < 2:
		main._damage_tree(s, idx, main.tree_max_hp(idx) * KEIL_K, p.global_position)
	if n == KEILE:
		var beste: String = wer.keys().reduce(func(a, b): return a if int(wer[a]) >= int(wer[b]) else b)
		if int(st().get("wahl", 0)) == 1:   # Runde 217: einen ausgesuchten Kerbentag gäbe es sonst jeden Tag mit Lohn
			main._send_team(0, "%d Keile! %s ist heute der Kerben-König. Am ausgesuchten Tag gibt es dafür nur Ruhm." % [n, beste])
			koenig_fx.rpc(beste)
			main.sync_prog.rpc(main.prog)
			return
		main.money += fk.preis(20.0)
		for q in main.players_node.get_children():
			main._give(q.peer_id, "keil", 2)
		main._send_team(0, "%d Keile! %s ist heute der Kerben-König. +%s Geld, und jeder bekommt zwei Spaltkeile." % [n, beste, main.fmt(fk.preis(20.0))])
		koenig_fx.rpc(beste)
	if n % 5 == 0:
		main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func keil_fx(idx: int, pos: Vector3, von: Vector3, n: int) -> void:
	if headless or main.local_player.global_position.distance_to(pos) > 40.0:
		return
	var k := MeshInstance3D.new()
	k.mesh = PrismMesh.new()
	(k.mesh as PrismMesh).size = Vector3(0.34, 0.42, 0.3)
	k.material_override = fk.mat(Color(0.93, 0.74, 0.47))
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(k)
	var aus: Vector3 = (von - main.tree_pos(idx)).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
	var hin: Vector3 = main._flat(pos) + aus * randf_range(1.6, 2.6) + Vector3(0, 0.16, 0)
	var tw := k.create_tween()
	tw.tween_method(func(t: float):
		k.global_position = pos.lerp(hin, t) + Vector3(0, sin(t * PI) * 1.4, 0)
		k.rotation = Vector3(t * 9.0, t * 4.0, 0), 0.0, 1.0, 0.6)
	tw.tween_callback(func(): main.play_sfx("holzblock", hin, 0.0, 1.2))
	tw.tween_interval(6.0)
	tw.tween_property(k, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(k.queue_free)
	main.play_sfx("knack", pos, 3.0, 1.1)
	main.play_sfx("pluck", pos, 2.0, 0.8 + 0.05 * (n % 8))
	main.float_text(pos + Vector3(0, 0.7, 0), tr("KEIL!  %d von %d") % [mini(n, KEILE), KEILE], Color(1, 0.85, 0.4), 60)


@rpc("authority", "call_local", "reliable")
func koenig_fx(beste: String) -> void:
	if headless:
		return
	main.show_banner("KERBEN-KÖNIG: " + beste.to_upper(), "Alle Keile sind geschlagen. Die Bäume klatschen.")
	main.play_fanfare()
	main.confetti_at(main.local_player.global_position + Vector3(0, 2.2, 0))


# ---------------------------------------------------------------- Alle Rechner

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	acc -= delta
	if acc < 0.0:
		acc = 1.0
		if host():
			_host()
		var soll: String = st().get("art", "") if main.cfg.tage and int(st().get("tag", -1)) == tag() else ""
		if soll != an:
			an = soll
			main.wende = PI if an == "rueck" else 0.0
			if schau:
				schau.zeige(an)
	if an == "mond" or not gesehen.is_empty():
		_stamm_treiben(delta)
	if headless:
		return
	if an == "mond" or not deko.is_empty() or mond != null:
		_mondschmuck(delta)


## Sprung-Tempo am Mondtag: dreimal so hoch, aber nie über Zäune und Tore
func sprung(p: Node3D, v: float) -> float:
	if an != "mond":
		return v
	p.mondflug = true
	return mondsprung(p.position.y, v, p.GRAVITY)


static func mondsprung(y: float, v: float, g: float) -> float:
	var normal := v * v / (2.0 * g)
	return sqrt(2.0 * g * LEICHT * minf(normal * HOCH, maxf(normal, DECKE - y)))


## Wie weit draußen und wie hoch ein Stamm nach t Sekunden schwebt. Startet und endet am Boden
static func abtrieb(nr: int, t: float) -> Vector3:
	var auf := 1.0 - exp(-t * 0.25)
	var w := nr * 2.4 + sin(t * 0.05 + nr) * 0.8
	return Vector3(cos(w), 0, sin(w)) * ABTRIEB * (1.0 - exp(-t * 0.03)) + Vector3(0, auf * (1.1 + 0.5 * sin(nr * 1.7) + 0.18 * sin(t * 0.9 + nr)), 0)


func _stamm_treiben(delta: float) -> void:
	such -= delta
	if such < 0.0:
		such = 0.7
		var lp: Vector3 = main.local_player.global_position if main.local_player else Vector3.ZERO
		if an == "mond":
			for id in main.drops:
				if gesehen.size() >= TREIB_N:
					break
				if not gesehen.has(id) and main.drops[id].type == "holz" and main.drops[id].node.position.distance_to(lp) < TREIB_WEIT:
					gesehen[id] = -1.6   # erst landen lassen
	for id in gesehen.keys():
		if not main.drops.has(id):
			gesehen.erase(id)
			continue
		var n: Node3D = main.drops[id].node
		if an == "mond":
			gesehen[id] += delta
			if gesehen[id] < 0.0:
				continue
			if not n.has_meta("mond_g"):
				n.set_meta("mond_g", n.position)
			n.position = (n.get_meta("mond_g") as Vector3) + abtrieb(int(id), gesehen[id])
			n.rotation.y += delta * 0.25 * (1.0 if int(id) % 2 else -1.0)
		else:       # der Tag ist vorbei: sanft zurück an den alten Platz
			var g: Vector3 = n.get_meta("mond_g", n.position)
			n.position = n.position.move_toward(g, delta * 1.6)
			if n.position.distance_to(g) < 0.02:
				n.remove_meta("mond_g")
				gesehen.erase(id)


## Der Riesenmond und ein paar Schau-Stämme, die über dem Holzlager kreisen
func _mondschmuck(delta: float) -> void:
	if an == "mond" and deko.is_empty():
		mond = fk.teil(main, GLB, "Riesenmond", Vector3.ZERO)
		mond.name = "Riesenmond"
		mond.set_meta("darf_rein", true)
		for si in mond.mesh.get_surface_count():
			var m: StandardMaterial3D = (mond.mesh.surface_get_material(si) as StandardMaterial3D).duplicate()
			m.disable_fog = true
			m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			mond.set_surface_override_material(si, m)
		mond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mond.scale = Vector3.ONE * 0.01
		for i in DEKO_N:
			var mi := MeshInstance3D.new()
			mi.mesh = main.log_mesh
			mi.material_override = main.guete.mat(1 + i % int(main.unlocked_zone), 1)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 90.0
			mi.set_meta("darf_rein", true)
			main.add_child(mi)
			deko.append([mi, 0.0])
	var t := Time.get_ticks_msec() * 0.001
	var gross: float = move_toward(mond.scale.x, 30.0 if an == "mond" else 0.01, delta * 9.0)
	mond.scale = Vector3.ONE * gross
	mond.global_position = main.local_player.global_position + Vector3(-0.55, 0.42, 0.72).normalized() * 230.0
	mond.rotation.y = t * 0.02
	var mitte := LP.ort("truhe") + Vector3(0, 7.5, 0)
	for i in deko.size():
		var d: Array = deko[i]
		d[1] = move_toward(d[1], 1.0 if an == "mond" else 0.0, delta * 0.12)
		var w := t * 0.08 + i * TAU / DEKO_N
		var hin_: Vector3 = mitte + Vector3(cos(w) * (4.5 + i % 3), sin(t * 0.5 + i) * 0.8 + (i % 4) * 0.7, sin(w) * (3.0 + i % 2))
		d[0].position = (LP.ort("truhe") + Vector3(0, 1.0, 0)).lerp(hin_, smoothstep(0.0, 1.0, d[1]))
		d[0].rotation = Vector3(PI / 2 + sin(t * 0.3 + i), t * 0.2 + i, 0)
	if an != "mond" and gross <= 0.02 and deko[0][1] <= 0.0:
		mond.queue_free()
		mond = null
		for d in deko:
			d[0].queue_free()
		deko.clear()


## Haltung der Spieler (player.gd ruft das jedes Bild auf): rückwärts laufen, im Mondsprung rudern die Arme
func haltung(p: Node3D, moved: float, delta: float) -> void:
	if an == "" and p.wende_k <= 0.0:
		return
	p.wende_k = move_toward(p.wende_k, 1.0 if an == "rueck" and moved > 0.5 and not p.riding else 0.0, delta * 5.0)
	p.model.rotation.y += PI * smoothstep(0.0, 1.0, p.wende_k)
	if an == "mond" and not p.riding and p.position.y > 1.2 and not p.gliding:
		var t := Time.get_ticks_msec() * 0.001
		p.arm_l.rotation.x = 1.9 + sin(t * 3.0) * 0.5
		p.leg_l.rotation.x = sin(t * 2.2) * 0.5
		p.leg_r.rotation.x = -sin(t * 2.2) * 0.5


## Was die Leute heute statt ihrer üblichen Sätze sagen ([] = alles normal)
func saetze() -> Array:
	return {"rueck": HALLO, "mond": LEICHTES, "kopf": KOEPFE, "musical": GESANG, "stumm": STILL, "redet": DINGREDE, "luege": GEDRUCKT, "gross": VERKEHRT}.get(an, [])


func selbsttest() -> Array:
	var f := []
	var z := {"": 0, "mond": 0, "rueck": 0, "kerbe": 0, "kopf": 0, "stumm": 0, "musical": 0, "redet": 0, "luege": 0, "gross": 0}
	for i in 1000:
		z[wuerfeln(i / 1000.0, 9)] += 1
	if z.rueck < 10 or z.rueck > 40 or z.mond < 70 or z.mond > 200 or z.kerbe < 70 or [z.kopf, z.stumm, z.musical, z.redet, z.luege, z.gross].min() < 40 or z[""] < 500 or wuerfeln(0.0, 2) != "":
		f.append("sondertag würfelt %s" % z)
	var merk := [an, oben, main.prog.get("sondertag"), main.money, main.inv.duplicate(true), main.local_player.global_position]
	an = "kerbe"
	oben = false
	var tief_ := kerb_hoehe(1.2, 9.0)
	for k in main.t_state.size():
		if main.t_state[k] == 0 and main.t_zone[k] == 1 and main.t_size[k] == 1:
			main.prog["sondertag"] = {"tag": tag(), "art": "kerbe", "vor": tag()}
			main.local_player.global_position = main.tree_pos(k) + Vector3(main.tree_r(k) + 1.0, 0.2, 0)
			var hp: float = main.t_hp[k]
			kerb_hieb(k, true, main.tree_pos(k) + Vector3(0, 1, 0))
			if kerb_hoehe(1.2, 9.0) <= tief_:
				f.append("kerbentag: die Stelle springt nicht nach oben")
			kerb_hieb(k, true, main.tree_pos(k) + Vector3(0, 1, 0))
			if int(st().get("n", 0)) != 1 or main.t_hp[k] >= hp:
				f.append("kerbentag: kein Keil (%s)" % st())
			main.t_hp[k] = hp
			main._set_tree_visual(k)
			break
	main.prog["sondertag"] = merk[2]
	if merk[2] == null:
		main.prog.erase("sondertag")
	an = merk[0]
	oben = merk[1]
	main.money = merk[3]
	main.inv = merk[4]
	main.local_player.global_position = merk[5]
	var v := 5.5
	var normal := v * v / 32.0
	var h := pow(mondsprung(0.0, v, 16.0), 2.0) / (32.0 * LEICHT)
	if absf(h - normal * 3.0) > 0.01 or pow(mondsprung(0.0, 9.0, 16.0), 2.0) / (32.0 * LEICHT) > DECKE + 0.01:
		f.append("sondertag sprung %.2f statt %.2f" % [h, normal * 3.0])
	for nr in 40:
		for t in [0.0, 5.0, 60.0, 700.0]:
			var a := abtrieb(nr, t)
			if Vector2(a.x, a.z).length() > ABTRIEB + 0.01 or a.y < -0.01 or a.y > 2.0:
				f.append("sondertag stamm %d treibt weg %s" % [nr, a])
	# ein echter Stamm: hebt ab, liegt danach wieder genau dort und ist die ganze Zeit in der Liste
	var war := an
	var id: int = main.next_drop_id
	main.drops_quiet = true
	main._server_spawn_drop(main.local_player.global_position + Vector3(6, 0, 0), "holz", 1.0)
	main.drops_quiet = false
	if main.drops.has(id):
		var n: Node3D = main.drops[id].node
		var ort := n.position
		an = "mond"
		such = 0.0
		for i in 60:
			_stamm_treiben(0.2)
		if n.position.distance_to(ort) < 0.5 or not main.drops.has(id):
			f.append("sondertag stamm schwebt nicht")
		an = ""
		for i in 60:
			_stamm_treiben(0.2)
		if n.position.distance_to(ort) > 0.03 or n.has_meta("mond_g"):
			f.append("sondertag stamm kommt nicht zurück %s" % n.position.distance_to(ort))
		main.remove_drop(id)
	an = war
	gesehen.clear()
	if schau == null:
		_schau()
		f.append_array(schau.selbsttest())
		schau.queue_free()
		schau = null
	return f


func posen() -> void:
	main.shot_posen.append(["sondertag_mond", func():
		main.day_time = 0.45
		main.prog["sondertag"] = {"tag": tag(), "art": "mond", "vor": tag()}
		acc = 0.0
		var p := LP.ort("truhe") + Vector3(-13, 0.1, -9)
		main._pose(p, LP.ort("truhe") + Vector3(0, 6.0, 0), 0.28)
		for i in 7:
			main._server_spawn_drop(p + Vector3(3.0 + (i % 3) * 1.4, 0, 1.5 + i * 0.9), "holz", 1.0, 1 + i % 3)
		await get_tree().create_timer(0.3).timeout
		for d in deko:
			d[1] = 0.8 - deko.find(d) * 0.07
		if mond:
			mond.scale = Vector3.ONE * 29.0
		await get_tree().create_timer(5.0).timeout])
	main.shot_posen.append(["sondertag_himmel", func():
		var p := LP.MITTE + Vector3(12, 3.6, 1)
		main._pose(p, p + Vector3(-0.55, 0.0, 0.72) * 10.0, 0.3)
		main.local_player.velocity = Vector3(0, 0.5, 0)
		await get_tree().create_timer(0.3).timeout])
	main.shot_posen.append(["sondertag_rueck", func():
		main.prog["sondertag"] = {"tag": tag(), "art": "rueck", "vor": tag()}
		acc = 0.0
		main.prog.erase("zank")
		main.day_time = fk.campstreit.AB + 10.0 / 720.0
		var p: Vector3 = fk.campstreit.auf(26.0, 0.0)[0]
		main._pose(p + Vector3(2.0, 0.1, 5.5), p + Vector3(0, 1.1, 0), -0.05)
		await get_tree().create_timer(1.2).timeout])
	for a in ["kopf", "stumm", "musical"]:
		main.shot_posen.append(["sondertag_" + a, func():
			main.prog["sondertag"] = {"tag": tag(), "art": a, "vor": tag()}
			acc = 0.0
			main.day_time = 0.5
			main.prog.erase("zank")
			var p := LP.ort("truhe") + Vector3(-9, 0.1, -7)
			main._pose(p, LP.ort("truhe") + Vector3(0, 1.4, 0), 0.05)
			await get_tree().create_timer(3.0).timeout
			if a == "musical":
				schau.auftritt = 0.0
				await get_tree().create_timer(3.4).timeout
			elif a == "stumm":
				schau.zeile = tr("Fünf Bretter, bitte! Und eine Torte ins Gesicht!")
				schau.zeile_s = 9.0
				schau.gross_s = 0.0
				await get_tree().create_timer(0.4).timeout])
