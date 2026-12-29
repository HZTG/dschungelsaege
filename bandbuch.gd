extends "res://spassort.gd"
## Runde 207 Band-Buch: ein aufgeschlagenes Buch auf einem Pult neben der Holztafel vor der Bühne, eine Seite blättert von selbst um.
## [E] zeigt alle 55 Lieder in elf Gruppen zu fünf, mit den eigenen Sternen, auch die ungespielten und die, die die Band erst noch lernt.
## Fünf Sterne auf allen Liedern einer Gruppe = ein Schmuckstück, das von da an an jedem Instrument dieses Spielers hängt (kein Geld).
## Sterne stehen in der Bestenliste (bandheld.gd), gemerkt wird nur der Schmuck: main.prog.bandbuch {s: {Name: [Gruppen]}}. Der Host vergibt ihn.

const G207 := "bandbuch207"
const PULT := Vector3(-11.3, 0, -4.7)      # vom Feuer aus, wie die Holztafel (bandheld.TAFEL)
const KIPP := 0.42                         # so schräg liegt das Buch (art/bandbuch207.py)
const JE := 5
const VOLL := 5
const GUT := 3                             # ab so vielen Sternen zählt ein Lied bei den 100 Prozent
const BLATT_S := 7.0
## [Gruppe, Schmuckstück], Bild icons/bb_N.png
const GRUPPEN := [["Fritz' erste Lieder", "Goldene Note"], ["Fritz' große Lieder", "Rotes Herz"], ["Lieder vom Lagerfeuer", "Kleine Flamme"], ["Lieder aus Zone 1 bis 5", "Grünes Blatt"],
	["Lieder aus Zone 6 bis 10", "Lila Orchidee"], ["Lieder aus Zone 11 bis 15", "Blauer Tropfen"], ["Lieder aus Zone 16 bis 20", "Funkel-Kristall"], ["Lieder aus Zone 21 bis 25", "Großer Stern"],
	["Laut und wild", "Gelber Blitz"], ["Leise und verträumt", "Kleiner Mond"], ["Hart und dröhnend", "Kleine E-Gitarre"]]
## Wo das Band mit dem Schmuck hängt: Musiker -> [Mitte, Drehung, Breite]. Was hier fehlt, trägt es vorn quer (Trommeln, Marimba), Pauke und eigenes Holz je nach Größe (_am_holz)
const BAND_ORT := {0: [Vector3(-0.28, 1.0, -0.56), Vector3(0, 0, -0.39), 0.8], 2: [Vector3(0.06, 0.98, -0.84), Vector3.ZERO, 0.56], 3: [Vector3(0, 1.2, -0.62), Vector3(0, 0, 0), 0.6],
	11: [Vector3(0, 1.2, -0.62), Vector3.ZERO, 0.6], 12: [Vector3(0.1, 1.12, -0.62), Vector3.ZERO, 0.6], 15: [Vector3(0, 0.95, -0.9), Vector3.ZERO, 0.8]}
const VORN := [Vector3(0, 0.86, -0.98), Vector3.ZERO, 0.9]

var pult: Node3D
var blatt: Node3D
var schrift_l: Label3D
var schrift_r: Label3D
var blatt_t := 0.0
var acc := 0.0
var seite := -1             # aufgeschlagene Gruppe, -1 = alle


# ---------------------------------------------------------------- Lieder und Sterne

func titel(g: int) -> Array:
	var s: Array = main.juke.SONGS
	match g:
		0, 1:
			return s.slice(g * JE, (g + 1) * JE).map(func(e): return str(e.t))
		2:
			return fk.karaoke.LIEDER.map(func(e): return str(e.t)) + [fk.waldlieder.titel(0)]
		8, 9, 10:   # Runde 215 und 216: die neuen Lieder kommen in der Liste nach den zehn alten
			return s.slice((g - 6) * JE, (g - 5) * JE).map(func(e): return str(e.t))
	return range(JE).map(func(i): return fk.waldlieder.titel((g - 3) * JE + i + 1))


func alle_titel() -> Array:
	return range(GRUPPEN.size()).reduce(func(l, g): return l + titel(g), [])


func sterne(wer: String, t: String) -> int:
	for e in fk.bandheld.bestenliste(t):
		if str(e[0]) == wer:
			return int(e[1])
	return 0


func summe(wer: String) -> int:
	return alle_titel().reduce(func(n, t): return n + sterne(wer, t), 0)


func fehlt(wer: String, g: int) -> int:
	return titel(g).filter(func(t): return sterne(wer, t) < VOLL).size()


## Gruppen, deren Schmuck dieser Spieler schon trägt
func stuecke(wer: String) -> Array:
	return main.prog.get("bandbuch", {}).get("s", {}).get(wer, []).map(func(g): return int(g))


## Fürs ganze Team, Zeile "Band" in rueckkehr.gd: [Lieder mit drei Sternen, alle]
func geschafft() -> Array:
	var l := alle_titel()
	return [l.filter(func(t): return fk.bandheld.bestenliste(t).any(func(e): return int(e[1]) >= GUT)).size(), l.size()]


## Nach der fertigen Bühne (bandsuche.naechstes): die Gruppe, der am wenigsten fehlt. [] = alles geschafft
func naechstes() -> Array:
	var ich: String = fk.ich()
	var offene := range(GRUPPEN.size()).filter(func(g): return not g in stuecke(ich))
	if offene.is_empty():
		return []
	offene.sort_custom(func(x, y): return fehlt(ich, x) * 10 + x < fehlt(ich, y) * 10 + y)
	var g: int = offene[0]
	return [tr("Im Band-Buch neben der Bühne: „%s“. Lieder, die dir dort auf fünf Sterne fehlen: %d. Dann hängt ein neues Schmuckstück an deinem Instrument.") % [tr(GRUPPEN[g][0]), maxi(1, fehlt(ich, g))], ort()]


func ort() -> Vector3:
	return main._flat(main.FIRE_POS + PULT)


# ---------------------------------------------------------------- Host

func _host() -> void:
	var namen := {}
	for l in main.prog.get("bandheld", {}).values():
		for e in l:
			namen[str(e[0])] = true
	for nm in namen:
		for g in GRUPPEN.size():
			if not g in stuecke(nm) and fehlt(nm, g) == 0:
				var d: Dictionary = main.prog.get("bandbuch", {"s": {}}).duplicate(true)
				d.s[nm] = stuecke(nm) + [g]
				main.prog["bandbuch"] = d
				main.sync_prog.rpc(main.prog)
				main._send_team(0, "%s hat fünf Sterne bei allen fünf Liedern! Am Instrument hängt jetzt: %s" % [nm, GRUPPEN[g][1]])
				feier.rpc(nm, g)
				return


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func feier(nm: String, g: int) -> void:
	if headless:
		return
	for p in main.players_node.get_children():
		if p.player_name == nm:
			main.confetti_at(p.global_position + Vector3(0, 1.8, 0))
			main.play_sfx("fanfare", p.global_position, -2.0)
	if nm == fk.ich() and fk.bandheld.anzeige and fk.bandheld.spiele:
		fk.bandheld.anzeige.karte["schmuck"] = g


## Neues Schmuckstück groß an der Ecke der Ergebnis-Karte (bandheld_bild._karte)
func auf_karte(c: Control, r: Rect2) -> void:
	var g: int = c.karte.schmuck
	var m := Vector2(r.end.x + 66.0, r.position.y + 52.0)
	var gr := 118.0 + 8.0 * sin(c.seit * 4.0)
	c.draw_circle(m, 74.0, Color(0.2, 0.11, 0.05))
	c.draw_circle(m, 68.0, Color(0.98, 0.9, 0.7))
	c.draw_texture_rect(main.icon_tex("bb_%d" % g), Rect2(m - Vector2(gr, gr) * 0.5, Vector2(gr, gr)), false)
	c._text(tr("Neuer Schmuck!"), m + Vector2(0, 98), 21, c.GOLD, true)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.juke == null or main.dorf == null:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		if multiplayer.is_server():
			_host()
		if not headless:
			_bauen()
	if blatt == null or main.local_player == null or main.local_player.global_position.distance_to(pult.global_position) > 40.0:
		return
	blatt_t += delta * (2.0 if main.overlay_kind == "fk_" + str(name) else 1.0)
	if blatt_t > BLATT_S:
		blatt_t = 0.0
	var t := clampf((blatt_t - BLATT_S + 1.3) / 1.3, 0.0, 1.0)
	blatt.rotation.z = PI * smoothstep(0.0, 1.0, t) + (0.05 + 0.04 * sin(blatt_t * 2.3)) * (1.0 - t)
	blatt.position.y = 0.19 + 0.02 * sin(t * PI)


func _bauen() -> void:
	if pult == null or not is_instance_valid(pult):
		pult = Node3D.new()
		pult.name = "BandBuchPult"
		main.add_child(pult)
		pult.global_position = main.FIRE_POS + PULT
		pult.rotation.y = atan2(PULT.x, PULT.z)  # zum Feuer, wie die Holztafel
		fk.teil(pult, G207, "BuchPult", Vector3.ZERO)
		fk.teil(pult, G207, "Buch", Vector3.ZERO)
		fk.kollision(pult, [[Vector3(1.1, 1.2, 0.8), Vector3(0, 0.6, 0)]])
		var brett_ := Node3D.new()
		brett_.position = Vector3(0, 1.0, 0)
		brett_.rotation.x = -KIPP
		pult.add_child(brett_)
		blatt = fk.teil(brett_, G207, "BuchSeite", Vector3(0, 0.19, 0.01))
		schrift_l = _text_auf(brett_, 0.29, 27)
		schrift_r = _text_auf(brett_, -0.29, 24)
		fk.pflanzen_neu(pult.position)
	var l := tr("Band-Buch")
	var r := tr("%d von %d\nSternen") % [summe(fk.ich()), alle_titel().size() * VOLL]
	if schrift_l.text != l or schrift_r.text != r:
		schrift_l.text = l
		schrift_r.text = r


func _text_auf(eltern: Node3D, x: float, gr: int) -> Label3D:
	var s: Label3D = fk.schild(eltern, "", Vector3(x, 0.187, 0.02), gr, Color(0.35, 0.16, 0.06))
	s.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	s.width = 110.0
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.visibility_range_end = 18.0
	return s


## Aus bandheld.arme: das Band mit den Schmuckstücken an das Instrument hängen. Jede Gruppe hat ihren festen Platz am Band
func schmuck(n: Node3D, w: int, wer: String) -> void:
	var da := stuecke(wer)
	if da.is_empty():
		return
	var o: Array = _am_holz(n, 0.36 if w == 10 else 0.05) if w == 10 or w >= fk.bandheld.BN.HOLZ else BAND_ORT.get(w, VORN)
	var h := Node3D.new()
	h.name = "Schmuckband"
	h.position = o[0]
	h.rotation = o[1]
	n.add_child(h)
	var breit: float = o[2]
	fk.teil(h, "waldlieder", "NotenLeine", Vector3.ZERO, 0.0, breit / 3.0)
	for g in da:
		var q: float = (g + 0.5) / GRUPPEN.size()
		var s: Node3D = fk.teil(h, G207, "Schmuck%d" % g, Vector3((q - 0.5) * breit, -0.32 * q * (1.0 - q) * breit / 3.0 - 0.055 * (g % 2), -0.02), 0.0, 1.05)
		s.rotation.z = -(o[1] as Vector3).z  # hängt immer nach unten


## Die Pauke ist dick und hat Beine (hoch), selbst gebaute Instrumente sind alle verschieden: vorn an die Mitte, so breit wie das Instrument
func _am_holz(n: Node3D, hoch: float) -> Array:
	var box := AABB()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var k: Node = m
		while k != n:
			if k is Node3D:
				xf = k.transform * xf
			k = k.get_parent()
		var a: AABB = xf * m.get_aabb()
		box = a if box.size == Vector3.ZERO else box.merge(a)
	if box.size == Vector3.ZERO:
		return VORN
	var mitte := box.get_center()
	return [Vector3(mitte.x, mitte.y + hoch, box.position.z - 0.04), Vector3.ZERO, clampf(box.size.x, 0.5, 0.9)]


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	return ["buch"] if pult and is_instance_valid(pult) and fk.schaut(pult.global_position + Vector3(0, 1.1, 0), 4.2, 0.88) else []


func prompt(_t: Array) -> String:
	return "[E] Band-Buch lesen: alle Lieder und deine Sterne"


func use(_t: Array) -> void:
	seite = -1
	fk.oeffnen(self, pult.global_position)


func stern_text(n: int) -> String:
	return "[color=#c07800]%s[/color][color=#c9b892]%s[/color]" % ["★".repeat(n), "★".repeat(VOLL - n)]


func fill() -> void:
	var ich: String = fk.ich()
	main.overlay_title.text = "BAND-BUCH"
	if seite == fk.banddschungel.BUCH:
		fk.banddschungel.seite()
		return
	if seite >= 0:
		_fill_gruppe(ich)
		return
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	var meine := stuecke(ich)
	var k: PanelContainer = g.kachel(o, "f_stern", g.GOLD, "Deine Band-Sterne", "Spielst du alle fünf Lieder auf einer Seite mit fünf Sternen, bekommt dein Instrument ein Schmuckstück.", [], "card_max")
	g.balken(g.spalte(k), summe(ich), alle_titel().size() * VOLL, "%d / %d" % [summe(ich), alle_titel().size() * VOLL])
	fk.banddschungel.kachel(o)
	fk.bandsuche.ziel_kachel(o)
	if fk.waldlieder.vorschau() != "":
		g.hinweis(o, tr("Graue Lieder kann die Band noch nicht.") + " " + fk.waldlieder.vorschau())
	var kann: Array = fk.bandheld.lieder()
	var ra: GridContainer = g.raster(o, 1)  # fünf Liednamen untereinander, keiner bricht um
	for i in GRUPPEN.size():
		var z := []
		for t in titel(i):
			z.append(stern_text(sterne(ich, t)) + "  " + (tr(t) if t in kann else "[color=#9a8c74]%s[/color]" % tr(t)))
		g.kachel(ra, "bb_%d" % i, g.GOLD, ("✓ " if i in meine else "") + tr(GRUPPEN[i][0]), "\n".join(z), [["Aufschlagen", true, func():
			seite = i
			main._fill_overlay()]], "card_max" if i in meine else "card")


func _fill_gruppe(ich: String) -> void:
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	var hat: bool = seite in stuecke(ich)
	var fertig: int = JE - fehlt(ich, seite)
	var k: PanelContainer = g.kachel(o, "bb_%d" % seite, g.GOLD, GRUPPEN[seite][0], tr("Dieses Schmuckstück hängt an deinem Instrument: %s") % tr(GRUPPEN[seite][1]) if hat else tr("Fünf Sterne auf allen fünf Liedern, dann gehört dir: %s") % tr(GRUPPEN[seite][1]),
		[["Alle Seiten", true, func():
			seite = -1
			main._fill_overlay()], ["Umblättern", true, func():
			seite = (seite + 1) % GRUPPEN.size()
			main._fill_overlay()]], "card_max" if hat else "card")
	g.balken(g.spalte(k), JE if hat else fertig, JE, "%d / %d" % [JE if hat else fertig, JE])
	var kann: Array = fk.bandheld.lieder()
	var frei: bool = fk.bandheld.wer.is_empty() and not fk.bandheld.fremd()
	var ra: GridContainer = g.raster(o)
	for t in titel(seite):
		var i := kann.find(t)
		if i < 0:
			g.kachel(ra, fk.bandheld.lied_bild(t), g.GOLD, t, stern_text(sterne(ich, t)) + "\n" + fk.waldlieder.woher(fk.waldlieder.nummer(t)), [], "card_off")
			continue
		var top: Array = fk.bandheld.bestenliste(t)
		var z := stern_text(sterne(ich, t))
		if not top.is_empty():
			z += "\n" + tr("Vorn auf der Tafel: %s mit %d Sternen.") % [g.roh(str(top[0][0])), int(top[0][1])]
		g.kachel(ra, fk.bandheld.lied_bild(t), g.GOLD, t, z, [["Spielen", frei, func():
			fk.bandheld.oeffnen()
			fk.bandheld.wahl = i
			main._fill_overlay()]])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var l := alle_titel()
	if l.size() != 55 or l.any(func(t): return l.count(t) != 1) or fk.bandheld.lieder().any(func(t): return not t in l):
		f.append("bandbuch: 55 verschiedene Lieder, und die Band kann keins, das hier fehlt (%d)" % l.size())
	for g in GRUPPEN.size():
		if titel(g).size() != JE or main.icon_tex("bb_%d" % g) == null:
			f.append("bandbuch Gruppe %d" % g)
	var alt := [main.prog.get("bandheld"), main.prog.get("bandbuch")]
	main.prog["bandheld"] = {}
	main.prog.erase("bandbuch")
	for t in titel(1):
		main.prog.bandheld[t] = [["Mia", 5, 900, 0], ["Ben", 4, 800, 1]]
	_host()
	_host()
	if stuecke("Mia") != [1] or stuecke("Ben") != [] or geschafft() != [5, 55] or summe("Ben") != 20:
		f.append("bandbuch: Schmuck falsch %s %s" % [main.prog.get("bandbuch"), geschafft()])
	main.prog["bandheld"] = {}   # von der Tafel gefallen: der Schmuck bleibt
	if stuecke("Mia") != [1]:
		f.append("bandbuch: Schmuck geht verloren")
	var n := Node3D.new()
	schmuck(n, 0, "Mia")
	if n.get_child_count() != 1 or n.get_child(0).get_child_count() != 2:
		f.append("bandbuch: Schmuck hängt nicht am Instrument")
	n.free()
	var ziel := naechstes()
	if ziel.is_empty() or "%" in str(ziel[0]) or ziel[1] == Vector3.INF:
		f.append("bandbuch: kein nächstes Ziel %s" % [ziel])
	main.prog["bandbuch"] = {"s": {fk.ich(): range(GRUPPEN.size())}}
	if not naechstes().is_empty():
		f.append("bandbuch: Ziel, obwohl alles geschafft ist")
	for a in [["bandheld", alt[0]], ["bandbuch", alt[1]]]:
		if a[1] == null:
			main.prog.erase(a[0])
		else:
			main.prog[a[0]] = a[1]
	return f


func _beispiel() -> void:
	var l := alle_titel()
	main.prog["bandheld"] = {}
	main.prog["bandbuch"] = {"s": {}}
	main.prog["waldlied"] = {"g": [0, 1, 2, 3, 4, 5, 6, 8], "b": 2}
	for i in 21:
		main.prog.bandheld[l[i]] = [[fk.ich(), 5 if i < 5 or i > 9 and i < 15 else 1 + i % 5, 9000 + i * 310, 0]]


func posen() -> void:
	var b: Node = fk.bandheld
	main.shot_posen.append(["bb_pult", func():
		main.day_time = 0.42
		_leeren()
		_beispiel()
		await get_tree().create_timer(0.6).timeout
		_bauen()
		blatt_t = BLATT_S - 0.8
		var o: Transform3D = pult.global_transform
		main._pose(main._flat(o * Vector3(0.5, 0, -2.4)), main._flat(o.origin), -0.25)
		await get_tree().create_timer(0.7).timeout])
	main.shot_posen.append(["bb_weit", func():
		var o: Transform3D = pult.global_transform
		main._pose(main._flat(o * Vector3(3.0, 0, -6.5)), main._flat(o.origin), -0.1)
		await get_tree().create_timer(1.0).timeout])
	for s in [-1, 2, 4]:
		main.shot_posen.append(["bb_fenster" if s < 0 else "bb_seite%d" % s, func():
			main._pose(main._flat(pult.global_transform * Vector3(0, 0, -2.2)), main._flat(pult.global_position), -0.2)
			fk.zeig_fenster(self, pult.global_position)
			seite = s
			main._fill_overlay()
			await get_tree().create_timer(1.2).timeout])
	var c := Camera3D.new()
	c.fov = 42.0
	var satz_: Array = [[0, 3, 1, 4], [11, 10, 2, 12], [107, 104, 109, 101]]
	for r in satz_.size():
		main.shot_posen.append(["bb_schmuck%d" % r, func():
			main.prog["klangholz"] = [1, 4, 7, 9]
			main.prog["bandsuche"] = {"da": [0, 1, 2, 3, 4, 5]}
			main.prog["bandbuch"] = {"s": {}}
			_leeren()
			b._spiel_lied(2)
			var alle := []
			for k in 4:
				var id := 220 + r * 10 + k
				var p: Node3D = main._spawn_player(id)
				p.player_name = ["Mia", "Ben", "Lena", "Tom"][k]
				main.prog.bandbuch.s[p.player_name] = range(GRUPPEN.size()) if k != 3 else [1, 3, 6]
				b.wer[id] = [satz_[r][k], k, 1, 0]
				p.set_meta("front", true)
				alle.append(p)
			var auf: Vector3 = main.FIRE_POS + Vector3(-14, 0, 60)
			if c.get_parent() == null:
				main.add_child(c)
			main.ui_root.visible = false
			main._pose(main._flat(auf + Vector3(0, 0, -6)), auf, 0.0)
			c.make_current()
			for i in 90:
				for k in 4:
					alle[k].global_position = main._flat(auf + Vector3(k * 1.9 - 2.85, 0, 0)) + Vector3(0, 0.05, 0)
					alle[k].target_pos = alle[k].global_position
				c.global_position = main._flat(auf) + Vector3(0, 1.7, 5.6)
				c.look_at(main._flat(auf) + Vector3(0, 0.95, 0))
				await get_tree().process_frame])
	main.shot_posen.append(["bb_gitarre", func():
		_leeren()
		main.prog["bandbuch"] = {"s": {fk.ich(): range(GRUPPEN.size())}}
		fk.gitarre._merken(fk.ich(), true, 3)
		main.hotbar.inventar(main.my_inv, {})
		var lp = main.local_player
		main._pose(main.FIRE_POS + Vector3(-14, 0, 60), main.FIRE_POS + Vector3(-14, 0, 80), 0.0)
		main.hotbar.wahl = main.hotbar.platz_von(fk.gitarre.ITEM)
		if lp.first_person:
			lp.toggle_view()
		await get_tree().create_timer(0.8).timeout
		c.make_current()
		for i in 40:
			c.global_position = lp.global_position + lp.model.global_basis * Vector3(0.6, 1.5, -2.6)
			c.look_at(lp.global_position + Vector3(0, 1.05, 0))
			await get_tree().process_frame])


## Vorher stand noch jemand für ein Bild an der Notenbahn
func _leeren() -> void:
	for s in fk.bandheld.wer.keys():
		fk.bandheld.weg(s)
	for p in main.players_node.get_children():
		if p.peer_id >= 200:
			p.queue_free()
	main.juke.stop()
