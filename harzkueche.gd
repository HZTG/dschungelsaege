extends "res://ort7.gd"
## Harz-Küche (ab Zone 7): Rosa kocht aus Harz kurzlebige, nützliche Sachen.
## [E] öffnet das Rezeptbuch, danach kocht der Kessel (Blasen, Löffel rührt). [E] umrühren macht schneller, dann [E] abfüllen.
## - Harz-Fackel: 10 Minuten helles Licht am Rücken, alle sehen es      - Kleber-Griff: 6 Minuten +8 % Schaden
## - Harz-Bonbon: 5 Minuten +10 % Lauf-Tempo                            - Harz-Leim: 10 Minuten doppelt Papier (papier.gd)
## - Harz-Seife: 2 Stück ins Badehaus, Sauber-Bonus hält doppelt so lang (badehaus.gd)
## Daten: main.prog.harzkueche {topf: {k, fertig}, seife}

const Rauch := preload("res://rauch.gd")
const KESSEL := Vector3(0.55, 0.92, -0.05)
const KOCH_SEK := 16.0
const RUEHR_SEK := 1.5
const SEIFE_MAX := 6
## k -> [Name, Zutaten, Text, Modell, Bild]
const REZEPTE := {
	"fackel": ["Harz-Fackel", {"harz": 3}, "10 Minuten Licht für dich. Alle sehen, wo du bist.", "HarzFackel", "pc_laterne"],
	"griff": ["Kleber-Griff", {"harz": 4, "kohle": 1}, "6 Minuten +8 % Schaden: die Axt rutscht nicht mehr.", "HarzGriff", "t_krit"],
	"bonbon": ["Harz-Bonbon", {"harz": 2, "banane": 1}, "5 Minuten +10 % Lauf-Tempo.", "HarzBonbon", "item_banane"],
	"leim": ["Harz-Leim", {"harz": 4}, "10 Minuten macht die Papiermühle doppelt Papier.", "HarzLeim", "item_harz"],
	"seife": ["Harz-Seife", {"harz": 3, "kokos": 1}, "2 Stück fürs Badehaus: sauber bleibt man doppelt so lang.", "HarzSeife", "item_kokos"],
}
const DAUER := {"fackel": 600.0, "griff": 360.0, "bonbon": 300.0, "leim": 600.0}

var sud: Node3D
var loeffel: Node3D
var blasen: Array = []
var muster := {}
var dampf: CPUParticles3D
var feuer: OmniLight3D
var ruehr_t := 0.0
var letzt := {}              # Host: peer -> Zeit des letzten Umrührens
var fackeln := {}            # peer -> [Knoten, Ende in Spielzeit]


func _init() -> void:
	ab = 7
	titel = "Harz-Küche"
	neu_text = "Aus Harz werden Fackeln, Seife, Leim und Bonbons."
	icon = "item_harz"
	PLATZ = AABB(Vector3(-2.7, 0.1, -2.1), Vector3(5.4, 3.7, 4.2))


func topf() -> Dictionary:
	return main.prog.get("harzkueche", {}).get("topf", {})


func rest() -> float:
	return float(topf().get("fertig", 0.0)) - jetzt()


func _ort() -> void:
	teil("HarzKueche").mesh = main.glb_mesh("res://models/werkviertel.glb", "HarzKueche")  # Update 149
	schild("HARZ-KÜCHE", Vector3(0, 2.5, -1.665), 38)
	sud = teil("HarzSud", KESSEL + Vector3(0, 0.06, 0))
	loeffel = teil("KochLoeffel", KESSEL)
	for i in 5:
		blasen.append(teil("HarzBlase", KESSEL))
	var i := 0
	for k in REZEPTE:  # Muster auf dem Arbeitstisch
		muster[k] = teil(REZEPTE[k][3], Vector3(-0.88 - i * 0.27, 0.94, -0.55 + (i % 2) * 0.18), 0.3 * i)
		muster[k].scale = Vector3.ONE * 0.75
		i += 1
	mensch("Helfer7", Vector3(0.55, 0.12, 1.05))
	dampf = partikel(KESSEL + Vector3(0, 0.2, 0), Color(1.0, 0.95, 0.85, 0.28), 16, 2.2, Vector3(0, 0.6, 0), 0.3, 0.16)
	Rauch.rauchen(dampf, Color(1.0, 0.95, 0.85, 0.45), 0.6)
	feuer = OmniLight3D.new()
	feuer.light_color = Color(1, 0.6, 0.25)
	feuer.omni_range = 5.0
	feuer.light_energy = 0.0
	feuer.position = Vector3(0.55, 0.6, -0.9)
	feuer.distance_fade_enabled = true
	feuer.distance_fade_begin = 30.0
	node.add_child(feuer)
	fk.kollision(node, [[Vector3(4.8, 0.12, 3.4), Vector3(0, 0.06, 0)], [Vector3(4.6, 2.4, 0.3), Vector3(0, 1.3, 1.5)], [Vector3(1.6, 0.95, 1.5), Vector3(0.55, 0.55, -0.05)], [Vector3(1.5, 0.95, 0.7), Vector3(-1.4, 0.5, -0.55)], [Vector3(0.6, 2.1, 0.8), Vector3(1.75, 1.1, 0.8)],
		[Vector3(0.24, 2.4, 0.24), Vector3(-2.2, 1.3, -1.45)], [Vector3(0.24, 2.4, 0.24), Vector3(2.2, 1.3, -1.45)]])


# ---------------------------------------------------------------- Host

func reicht(s: int, k: String) -> bool:
	for z in REZEPTE[k][1]:
		if main.hat(s, z) < int(REZEPTE[k][1][z]):
			return false
	return true


@rpc("any_peer", "call_local", "reliable")
func req_kochen(k: String) -> void:
	if not multiplayer.is_server() or not REZEPTE.has(k):
		return
	var s: int = main._sender()
	if not da(s):
		return
	if not topf().is_empty():
		main._tell(s, "Rosa: \"Im Kessel ist noch etwas drin.\"")
		return
	if not reicht(s, k):
		main._tell(s, "Rosa: \"Dafür fehlen Zutaten: %s\"" % zutaten(k))
		return
	for z in REZEPTE[k][1]:
		main.nimm(s, z, int(REZEPTE[k][1][z]))
	main._send_inv(s)
	daten("harzkueche")["topf"] = {"k": k, "fertig": jetzt() + KOCH_SEK}
	main.sync_prog.rpc(main.prog)
	koch_fx.rpc("rein")


@rpc("any_peer", "call_local", "reliable")
func req_ruehren() -> void:
	if not multiplayer.is_server() or topf().is_empty() or rest() <= 0.0:
		return
	var s: int = main._sender()
	if not da(s) or t() - float(letzt.get(s, -9.0)) < 0.35:
		return
	letzt[s] = t()
	main.prog.harzkueche.topf["fertig"] = float(topf().fertig) - RUEHR_SEK
	main.sync_prog.rpc(main.prog)
	koch_fx.rpc("ruehr")


@rpc("any_peer", "call_local", "reliable")
func req_abfuellen() -> void:
	if not multiplayer.is_server() or topf().is_empty() or rest() > 0.0:
		return
	var s: int = main._sender()
	if not da(s):
		return
	var k := str(topf().k)
	main.prog.harzkueche["topf"] = {}
	geben(s, k)
	main.sync_prog.rpc(main.prog)
	koch_fx.rpc("raus")


func geben(s: int, k: String) -> void:
	match k:
		"seife":
			var h := daten("harzkueche")
			h["seife"] = mini(SEIFE_MAX, int(h.get("seife", 0)) + 2)
			main._tell(s, "2 Harz-Seifen liegen jetzt im Badehaus bereit.")
		"leim":
			fk.papier.daten("papier")["leim"] = jetzt() + DAUER.leim
			main._tell(s, "Harz-Leim ist in der Papiermühle: 10 Minuten doppelt Papier!")
		"fackel":
			fk.buff(s, "fackel", DAUER.fackel)
			fackel_fx.rpc(s, DAUER.fackel)
			main._tell(s, "Die Harz-Fackel brennt 10 Minuten an deinem Rücken.")
		_:
			fk.buff(s, k, DAUER[k])
			main._tell(s, "%s: %s" % [REZEPTE[k][0], REZEPTE[k][2]])


func zutaten(k: String) -> String:
	var l := []
	for z in REZEPTE[k][1]:
		l.append("%d %s" % [int(REZEPTE[k][1][z]), main.sache(z, int(REZEPTE[k][1][z])) if main.ITEMS.has(z) else str(z).capitalize()])
	return ", ".join(l)


@rpc("authority", "call_local", "reliable")
func koch_fx(was: String) -> void:
	if headless or node == null:
		return
	var p := welt(KESSEL + Vector3(0, 0.2, 0))
	match was:
		"rein":
			main.play_sfx("platsch", p, -4.0, 0.7)
			main.chips(p, Color(1.0, 0.6, 0.15), 14)
			sagen("Das duftet nach Wald! Rühr ruhig mit.")
		"ruehr":
			ruehr_t = 0.8
			main.play_sfx("platsch", p, -12.0, 0.6)
		"raus":
			main.play_sfx("blubber", p, 4.0, 0.8)
			main.confetti_at(p)
			sagen("Schnell benutzen, Harz hält nicht ewig!")


## Fackel am Rücken: Licht für alle sichtbar
@rpc("authority", "call_local", "reliable")
func fackel_fx(peer: int, sek: float) -> void:
	var pl = main._player(peer)
	if pl == null or pl.model == null:  # wer gerade dazukommt, hat die anderen Spieler vielleicht noch nicht
		if sek > 1.0:
			get_tree().create_timer(1.0).timeout.connect(fackel_fx.bind(peer, sek - 1.0))
		return
	if fackeln.has(peer) and is_instance_valid(fackeln[peer][0]):
		fackeln[peer][1] = t() + sek
		return
	var n := Node3D.new()
	n.name = "HarzFackel"
	pl.am_rumpf(n, Vector3(-0.3, 1.05, 0.34))  # Runde 218: sitzt auf jedem Rücken
	n.rotation = Vector3(0.25, 0, 0.2)
	pl.model.add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, "HarzFackel")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.38)
	l.omni_range = 15.0
	l.light_energy = 2.6
	l.position = Vector3(0, 1.1, -0.4)
	n.add_child(l)
	fackeln[peer] = [n, t() + sek, l]


## Host: wer dazukommt, sieht die Fackeln der anderen
func fuer_neue(id: int) -> void:
	for peer in main.buffs:
		var sek: float = float(main.buffs[peer].get("fackel", 0.0)) - Time.get_ticks_msec() / 1000.0
		if sek > 0.0 and main._player(peer) != null:
			fackel_fx.rpc_id(id, peer, sek)


func _takt(_delta: float) -> void:
	for p in fackeln.keys():
		if not is_instance_valid(fackeln[p][0]):
			fackeln.erase(p)
		elif t() > float(fackeln[p][1]):
			fackeln[p][0].queue_free()
			fackeln.erase(p)
		else:
			(fackeln[p][2] as OmniLight3D).light_energy = 2.6 + sin(t() * 13.0) * 0.2 + sin(t() * 29.0) * 0.12


# ---------------------------------------------------------------- Bewegung

func _nah(delta: float) -> void:
	var voll := not topf().is_empty()
	var kocht := voll and rest() > 0.0
	ruehr_t = maxf(0.0, ruehr_t - delta)
	var zt := t()
	sud.visible = voll
	var w := zt * (9.0 if ruehr_t > 0.0 else (1.6 if kocht else 0.0))
	loeffel.position = KESSEL + Vector3(cos(w) * 0.24, 0.12, sin(w) * 0.24)
	loeffel.rotation = Vector3(-sin(w) * 0.25, 0, cos(w) * 0.25)
	for i in blasen.size():
		var ph := fmod(zt * (0.8 if kocht else 0.25) + i * 0.37, 1.0)
		var b: Node3D = blasen[i]
		b.visible = voll and ph < 0.9
		b.position = KESSEL + Vector3(cos(i * 2.4) * 0.3, 0.07 + ph * 0.05, sin(i * 2.4) * 0.3)
		b.scale = Vector3.ONE * (0.25 + ph * 0.9)
	an(dampf, voll)
	feuer.light_energy = (1.6 if kocht else 0.7) + sin(zt * 11.0) * 0.15
	(figur.k as Node3D).rotation.x = -0.12 + sin(zt * 2.0) * 0.03
	if _ziel():
		var s := "[b]Harz-Küche[/b]\n"
		if kocht:
			s += "%s kocht: noch [b]%d[/b] Sekunden\nUmrühren macht es schneller." % [REZEPTE[str(topf().k)][0], int(ceil(rest()))]
		elif voll:
			s += "[b]%s ist fertig![/b]\n%s" % [REZEPTE[str(topf().k)][0], REZEPTE[str(topf().k)][2]]
		else:
			s += "Fackel, Griff, Bonbon, Leim und Seife.\nDein Harz: [b]%d[/b]" % (int(main.my_inv.get("harz", 0)) + int(main.prog.get("regal", {}).get("harz", 0)))
		fk.karte(welt(KESSEL + Vector3(-0.9, 1.3, 0)), icon, s)


func _ziel() -> bool:
	return node != null and (fk.schaut(welt(KESSEL), 4.0, 0.85) or fk.schaut(welt(Vector3(-1.4, 1.0, -0.55)), 3.2, 0.88))


func target(_pos: Vector3) -> Array:
	return ["topf"] if _ziel() else []


func prompt(_t: Array) -> String:
	if topf().is_empty():
		return "[E] Rezepte ansehen"
	return "[E] Umrühren" if rest() > 0.0 else "[E] %s abfüllen" % REZEPTE[str(topf().k)][0]


func use(_t: Array) -> void:
	if topf().is_empty():
		auf()
	elif rest() > 0.0:
		req_ruehren.rpc_id(1)
	else:
		req_abfuellen.rpc_id(1)


func fuellen() -> void:
	kopf("HARZ-KÜCHE", "item_harz", "Rosa kocht aus Harz nützliche Sachen.")
	var harz := int(main.my_inv.get("harz", 0)) + int(main.prog.get("regal", {}).get("harz", 0))
	main.guistil.kachel(main.overlay_body, "item_harz", Color(1.0, 0.7, 0.3), "Ihr habt %d Harz" % harz if topf().is_empty() else "Der Topf ist gerade voll", "Harz tropft beim Fällen aus den Bäumen. Auch das Regal zählt mit.", [], "card_max")
	var ra: GridContainer = main.guistil.raster(main.overlay_body)
	for k in REZEPTE:
		var r: Array = REZEPTE[k]
		var ok := topf().is_empty()
		for z in r[1]:
			ok = ok and int(main.my_inv.get(z, 0)) + int(main.prog.get("regal", {}).get(z, 0)) >= int(r[1][z])
		main.guistil.kachel(ra, r[4], Color(1.0, 0.7, 0.3), r[0], "%s\nBraucht: [b]%s[/b]" % [r[2], zutaten(k)], [["Kochen", ok, func():
			req_kochen.rpc_id(1, k)
			main.open_overlay("")]], "card" if ok else "card_off")


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("harzkueche", null)
	var palt = main.prog.get("papier", null)
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	var bu: Dictionary = main.buffs.get(1, {}).duplicate()
	main.prog["harzkueche"] = {}
	main.inv[1] = {"harz": 7, "kokos": 1}
	var rg: Dictionary = main.prog.get("regal", {}).duplicate()
	main.prog["regal"] = {}
	if not reicht(1, "seife") or reicht(1, "griff"):
		f.append("harz reicht")
	for k in REZEPTE:
		for z in REZEPTE[k][1]:
			if not main.ITEMS.has(z):
				f.append("harz zutat %s" % z)
		geben(1, k)
	if fk.badehaus.seife() != 2 or not fk.papier.leim() or not main._srv_buff(1, "griff") or not main._srv_buff(1, "fackel"):
		f.append("harz geben %s" % str(main.prog.harzkueche))
	main.inv[1] = inv
	main.buffs[1] = bu
	main.prog["regal"] = rg
	for p in [["harzkueche", alt], ["papier", palt]]:
		if p[1] == null:
			main.prog.erase(p[0])
		else:
			main.prog[p[0]] = p[1]
	return f


func posen() -> void:
	var kocht := func(): main.prog["harzkueche"] = {"topf": {"k": "seife", "fertig": jetzt() + 99.0}, "seife": 3}
	pose("harzkueche", Vector3(0, 0.5, -6.2), Vector3(0, 1.4, 0), 0.0, kocht)
	pose("harz_kessel", Vector3(-0.3, 0.5, -2.9), Vector3(0.1, 1.0, 0), -0.3)
	main.shot_posen.append(["harz_fenster", func():
		main.prog["harzkueche"] = {}
		main.my_inv = {"harz": 9, "banane": 2}
		auf()])
