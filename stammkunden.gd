extends Node
## Update 114 Stammkunden mit Geschichten: drei Figuren (Mara, Bruno, Lotte) kommen nacheinander zum Holzhof-Tor.
## Jede will Stämme einer bestimmten Holzsorte (Zone). Wer sie mit [E] beim Kunden abgibt, bekommt den Stammkunden-Preis
## (doppelter Wert). Jeder fertige Besuch = ein Kapitel ihrer kleinen Geschichte + eine Freundschafts-Stufe (max 5).
## Jede Stufe: +0,5 % Geld fürs Team. Stufe 5 = Freund fürs Leben (bleibt auch nach einer neuen Saison).
## Daten (Host): main.prog.sk = {kunden: {id: stufe}, da: id/"", zone, n, got, bis, next, satz}

var main: Node
var cl: Node
var headless := DisplayServer.get_name() == "headless"
const SPEED := 2.0
const BLEIBT := 600.0       # so lange wartet ein Kunde (s)
const PAUSE := [200.0, 360.0]  # bis der nächste kommt (s)
const PRO_STUFE := 0.005
const PREIS := 2.0
const MENGE := [2, 3, 3, 4, 5]
const FIGUREN := preload("res://figuren.gd")
const KUNDEN := {
	"mara": {"name": "Bootsbauerin Mara", "c": Color(0.3, 0.5, 0.85), "kap": [
		["Ahoi! Ich bin Mara. Ich bau ein Boot. Hast du %s für den Kiel?", "Der Kiel liegt! Jetzt fehlt nur noch der Rest. Haha."],
		["Da bin ich wieder! Für die Planken brauch ich %s.", "Die Planken halten. Meine Schwester wohnt übers Meer, weißt du."],
		["Mast! Ein Boot ohne Mast ist eine Badewanne. %s, bitte!", "Der Mast steht. Ich hab ihn schon dreimal umarmt."],
		["Ruder und Bänke fehlen noch. Wieder %s?", "Das Boot heißt jetzt Holzwurm. Nach dir. Ehrlich!"],
		["Letzter Besuch! Für die Kiste mit Geschenken: %s.", "Ich segle los! Ich schick dir eine Postkarte. Freunde für immer!"]]},
	"bruno": {"name": "Imker Moritz", "c": Color(0.95, 0.8, 0.3), "kap": [
		["Summ, summ. Ich bin Moritz. Meine Bienen wollen ein Haus aus %s.", "Die Bienen sind eingezogen. Sie mögen dich. Glaub ich."],
		["Die Königin will einen Balkon. Aus %s. Sie ist anspruchsvoll.", "Balkon fertig. Die Königin hat gewinkt. Mit allen sechs Beinen."],
		["Zweites Haus! Die Bienen haben Freunde mitgebracht. %s?", "Jetzt summt es doppelt so laut. Das ist Musik!"],
		["Ich bau einen Honigstand. Aus %s, bitte.", "Der erste Honig ist verkauft. Ans Faultier. Es schläft jetzt."],
		["Für das große Bienenfest: %s für die Bühne!", "Die Bienen tanzen für dich. Du bist jetzt Ehrenbiene!"]]},
	"lotte": {"name": "Schnitzerin Lotte", "c": Color(0.4, 0.65, 0.4), "kap": [
		["Guten Tag, ich bin Lotte. Ich schnitze Figuren. Hast du %s?", "Oh, das riecht gut! Daraus wird ein Affe. Ein frecher."],
		["Mein Affe braucht einen Freund. Aus %s, wenn's geht.", "Jetzt sind es zwei Affen. Sie streiten schon. Wie echte!"],
		["Ich will das ganze Camp schnitzen. Klein! Dafür %s.", "Das Sägewerk ist fertig. So groß wie ein Daumen. Mit Rad!"],
		["Jetzt kommt ihr dran, das Team! Dafür brauch ich %s.", "Du bist geschnitzt! Die Nase ist etwas groß. Kunst."],
		["Mein Meisterstück: ein Baum aus %s, der nie fällt.", "Fertig! Er steht in meiner Stube. Danke, mein Lieblingsholzfäller!"]]},
}

var figs := {}     # id -> {n, mesh, arm, bub, bub_t, lb, weg, zustand, gruss}
var acc := 0.0
var host_acc := 0.0
var karte_t := 0.0


func bauen() -> void:
	pass


func sk() -> Dictionary:
	if not main.prog.has("sk") or typeof(main.prog.sk) != TYPE_DICTIONARY:
		main.prog["sk"] = {"kunden": {}, "da": "", "next": main.zeit() + 60.0}
	return main.prog.sk


func stufe(id: String) -> int:
	return int(main.prog.get("sk", {}).get("kunden", {}).get(id, 0))


func geld_mult(_peer: int) -> float:
	var s := 0
	for id in KUNDEN:
		s += stufe(id)
	return 1.0 + PRO_STUFE * s


## Warteplatz vor dem Holzhof-Tor (rechts neben dem Tor, Blick zum Camp)
func warte_pos() -> Vector3:
	var hh = main.holzhof.node if main.holzhof else null
	if hh == null:
		return main._flat(main.FIRE_POS) + Vector3(0, 0, 60)
	var p: Vector3 = hh.global_transform * Vector3(3.0, 0, -4.8)
	return Vector3(p.x, 0, p.z)


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		host_acc += delta
		if host_acc > 2.0:
			host_acc = 0.0
			_host_tick()
	if headless:
		return
	acc += delta
	if acc > 0.5:
		acc = 0.0
		_abgleich()
	for id in figs.keys():
		_tick(id, figs[id], delta)
	karte_t -= delta
	if karte_t <= 0.0:
		karte_t = 0.15
		_karte()


func _host_tick() -> void:
	if not main.baustellen.steht("holzhof"):  # Update 178: am Tor kann noch keiner warten
		return
	var d := sk()
	var jetzt: float = main.zeit()
	if str(d.get("da", "")) == "":
		if jetzt < float(d.get("next", 0.0)):
			return
		var wahl := ""
		var tief := 99
		for id in KUNDEN:  # wer am wenigsten Kapitel hat, kommt als Nächster (bei Gleichstand: zufällig)
			var s := stufe(id) * 10 + randi() % 10
			if s < tief:
				tief = s
				wahl = id
		var z: int = clampi(main.unlocked_zone - randi() % 3, 1, main.unlocked_zone)
		var st := stufe(wahl)
		d.merge({"da": wahl, "zone": z, "n": MENGE[mini(st, 4)], "got": 0, "bis": jetzt + BLEIBT, "satz": mini(st, 4)}, true)
		main.sync_prog.rpc(main.prog)
		main._send_team(0, "%s wartet am Holzhoftor und will %s." % [KUNDEN[wahl].name, _holz(z)])
	elif int(d.get("zone", 1)) > main.unlocked_zone:  # neue Runde: dieses Holz bekäme jetzt niemand
		_weg(d)
	elif jetzt > float(d.get("bis", 0.0)):
		main._send_team(0, "%s musste los und kommt später wieder." % KUNDEN[str(d.da)].name)
		_weg(d)


func _weg(d: Dictionary) -> void:
	d.da = ""
	d.next = main.zeit() + randf_range(PAUSE[0], PAUSE[1])
	main.sync_prog.rpc(main.prog)


func _holz(z: int) -> String:
	return "%s-Stämme (Zone %d)" % [main.ZONES[z].wood, z]


@rpc("any_peer", "call_local", "reliable")
func req_geben() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var d := sk()
	var id := str(d.get("da", ""))
	var p: Node3D = main._player(s)
	if id == "" or p == null or main._flat(p.global_position).distance_to(main._flat(warte_pos())) > 6.0:
		return
	var z := int(d.zone)
	var fehlt := int(d.n) - int(d.got)
	var rest := []
	var wert := 0.0
	var n := 0
	for l in main.carry_list.get(s, []):
		if n < fehlt and int(l[0]) == z:
			n += 1
			wert += float(l[1]) * main.market_f(z)
		else:
			rest.append(l)
	if n == 0:
		main._tell(s, "%s will %s. Du trägst keine davon." % [KUNDEN[id].name, _holz(z)])
		return
	main._set_carry_list(s, rest)
	var geld: float = wert * PREIS * main.sell_mult(s)
	main.money += geld
	main._stat(s, "geld", geld)
	main._record("verkauf", geld, s)
	d.got = int(d.got) + n
	var fertig: bool = int(d.got) >= int(d.n)
	if fertig:
		var st: int = mini(5, stufe(id) + 1)
		d.kunden[id] = st
		main.funktionen.erfahrung.geben(s, "hilfe")
		main._send_team(0, "%s: Kapitel %d geschafft! Freundschaft Stufe %d/5 (+%s Geld, Team +0,5 %% Geld für immer)." % [KUNDEN[id].name, st, st, main.fmt(geld)])
		dank_fx.rpc(id, int(d.get("satz", 0)))
		_weg(d)
	else:
		main._tell(s, "%s: %d von %d %s. +%s Geld" % [KUNDEN[id].name, int(d.got), int(d.n), main.ZONES[z].wood, main.fmt(geld)])
		main.sync_prog.rpc(main.prog)
		geben_fx.rpc(id)


@rpc("authority", "call_local", "reliable")
func geben_fx(id: String) -> void:
	var f: Dictionary = figs.get(id, {})
	if headless or f.is_empty():
		return
	f.hopp = 0.6
	main.chips(f.n.global_position + Vector3(0, 1.4, 0), KUNDEN[id].c, 12)
	main.play_sfx("coin", f.n.global_position, -4.0, 1.2)


@rpc("authority", "call_local", "reliable")
func dank_fx(id: String, satz: int) -> void:
	var f: Dictionary = figs.get(id, {})
	if headless or f.is_empty():
		return
	f.zustand = "jubel"
	f.jubel_t = 2.0
	main.play_sfx("perfekt", f.n.global_position, -2.0, 1.0)
	for c in [KUNDEN[id].c, Color(1, 0.85, 0.3)]:
		main.chips(f.n.global_position + Vector3(0, 1.8, 0), c, 18)
	_sag(f, KUNDEN[id].kap[satz][1], 6.0)


# ---------------------------------------------------------------- Figuren (nur Anzeige)

func _abgleich() -> void:
	var d: Dictionary = main.prog.get("sk", {})
	var da := str(d.get("da", ""))
	for id in figs.keys():
		if id != da and figs[id].zustand != "geht" and figs[id].zustand != "jubel":
			_gehen(figs[id])
	if da != "" and KUNDEN.has(da) and (not figs.has(da) or figs[da].zustand == "geht"):
		if figs.has(da):
			figs[da].n.queue_free()
		_neu(da)
	for id in figs:
		_name_text(id)


func _weg_rein() -> Array:
	var w: Vector3 = warte_pos()
	return main.lplan.strassenweg(w) + [w]


func _neu(id: String) -> void:
	var n := Node3D.new()
	n.name = "Stammkunde_" + id
	n.set_meta("baustelle", true)   # Update 225: netze.gd fasst sie nicht mit dem Holzhof zusammen (da standen nur noch zwei Beine)
	main.add_child(n)
	var nm := "Sk" + id.capitalize()
	var m: MeshInstance3D = cl.mi(nm, n)
	var beine: Array = FIGUREN.mit_beinen(m, nm)
	var arm: MeshInstance3D = cl.mi(nm + "Arm", n, main.glb_pos(cl.GLB, nm + "Arm"))
	var weg := _weg_rein()
	n.position = weg[0]
	var lb: Label3D = main._label("", Vector3(0, 2.0, 0), n, 40)
	lb.visibility_range_end = 14.0
	lb.add_to_group("wname")
	var bub: Label3D = preload("res://sprechblasen.gd").neu(n, 2.5)
	var f := {"n": n, "mesh": m, "beine": beine, "arm": arm, "lb": lb, "bub": bub, "bub_t": 0.0, "weg": weg.slice(1), "zustand": "kommt", "gruss": false, "hopp": 0.0, "jubel_t": 0.0, "ph": randf() * TAU}
	if acc < 0.0 or Time.get_ticks_msec() < 15000:  # beim Spielstart wartet er schon
		n.position = weg[-1]
		f.weg = []
		f.zustand = "wartet"
	figs[id] = f
	main.laufregel.dazu(n, 1.4)


func _name_text(id: String) -> void:
	var st := stufe(id)
	figs[id].lb.text = "%s%s" % [KUNDEN[id].name, ("  " + "★".repeat(st)) if st > 0 else ""]


func _gehen(f: Dictionary) -> void:
	f.zustand = "geht"
	var w := _weg_rein()
	w.reverse()
	f.weg = w.slice(1)


func _sag(f: Dictionary, txt: String, dauer := 4.5) -> void:
	f.bub.text = txt
	f.bub.visible = true
	f.bub_t = dauer


func _tick(id: String, f: Dictionary, delta: float) -> void:
	var n: Node3D = f.n
	var t := Time.get_ticks_msec() * 0.001 + float(f.ph)
	var laeuft := false
	if f.zustand == "jubel":
		f.jubel_t = float(f.jubel_t) - delta
		n.position.y = absf(sin(t * 10.0)) * 0.25
		f.arm.rotation.x = 2.6 + sin(t * 16.0) * 0.3
		if f.jubel_t <= 0.0:
			_gehen(f)
	elif not f.weg.is_empty():
		var ziel: Vector3 = f.weg[0]
		var d: Vector3 = main._flat(ziel) - main._flat(n.position)
		if d.length() < 0.25:
			f.weg.pop_front()
		else:
			laeuft = true
			n.position = main.lplan.geh(f, main._flat(n.position), main._flat(ziel), SPEED * delta, delta, true)
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z) + main.wende, minf(1.0, delta * 8.0))
	elif f.zustand == "kommt":
		f.zustand = "wartet"
	elif f.zustand == "geht":
		n.queue_free()
		figs.erase(id)
		return
	if f.zustand != "jubel":
		f.hopp = maxf(0.0, float(f.hopp) - delta)
		n.position.y = (absf(sin(t * 9.0)) * 0.06 if laeuft else 0.0) + absf(sin(float(f.hopp) * 10.0)) * 0.2
		n.rotation.z = sin(t * 9.0) * 0.04 if laeuft else 0.0
		FIGUREN.schritt(f.beine, t * 9.0, -0.65 if laeuft else 0.0)
		var lp = main.local_player
		var nah: bool = lp != null and main._flat(lp.global_position).distance_to(main._flat(n.position)) < 6.0
		if f.zustand == "wartet":
			if nah:  # dreht sich zu dir, winkt
				var zu: Vector3 = main._flat(lp.global_position - n.position)
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 4.0))
			f.arm.rotation.x = lerpf(f.arm.rotation.x, (2.5 + sin(t * 9.0) * 0.35) if nah and f.bub_t > 0.0 else sin(t * 1.3) * 0.08, minf(1.0, delta * 6.0))
			if nah and not f.gruss and t > float(f.get("gruss_ab", 0.0)):
				f.gruss = true
				f["gruss_ab"] = t + 120.0  # wer vorbeiläuft, hört den Satz nicht jedes Mal
				var d: Dictionary = main.prog.get("sk", {})
				var satz: String = KUNDEN[id].kap[int(d.get("satz", 0))][0]
				var was := _holz(int(d.get("zone", 1)))
				_sag(f, satz % (was.replace("Stämme", "Stämmen") if satz.contains("aus %s") else was))
			elif not nah and lp != null and main._flat(lp.global_position).distance_to(main._flat(n.position)) > 14.0:
				f.gruss = false
		else:
			f.arm.rotation.x = sin(t * 9.0) * 0.5 if laeuft else 0.0
	if f.bub_t > 0.0:
		f.bub_t = float(f.bub_t) - delta
		f.bub.visible = f.bub_t > 0.0


func _karte() -> void:
	var d: Dictionary = main.prog.get("sk", {})
	var id := str(d.get("da", ""))
	if not figs.has(id) or main.stationen == null:
		return
	var n: Node3D = figs[id].n
	if not cl.schaut(n.global_position + Vector3(0, 1.1, 0), 7.0, 0.9):
		return
	var st := stufe(id)
	var s := "[b]%s[/b]  ·  Stammkunde, Freundschaft %d/5\n" % [KUNDEN[id].name, st]
	s += "Will: [b]%s[/b]   %d / %d gebracht\n" % [_holz(int(d.get("zone", 1))), int(d.get("got", 0)), int(d.get("n", 1))]
	s += "Zahlt den doppelten Holzpreis. Jedes fertige Kapitel: +0,5 % Geld fürs Team.\n"
	s += "[color=#6b4a1e]Geschichte: Kapitel %d von 5[/color]" % mini(st + 1, 5) if st < 5 else "[color=#6b4a1e]Geschichte fertig erzählt. Kommt jetzt einfach so vorbei.[/color]"
	main.stationen.fremd = [n.global_position + Vector3(0.9, 1.6, 0), main.icon_tex("helfer0"), s]


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var id := str(main.prog.get("sk", {}).get("da", ""))
	if not figs.has(id) or figs[id].zustand != "wartet":
		return []
	if cl.schaut(figs[id].n.global_position + Vector3(0, 1.1, 0), 3.0, 0.8):
		return ["geben", id]
	return []


func prompt(t: Array) -> String:
	var d: Dictionary = main.prog.get("sk", {})
	return "[E] %s: %s geben (%d/%d)" % [KUNDEN[str(t[1])].name, main.ZONES[int(d.get("zone", 1))].wood, int(d.get("got", 0)), int(d.get("n", 1))]


func use(_t: Array) -> void:
	req_geben.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func plaetze() -> Array:
	var out := []
	for id in figs:
		if figs[id].zustand == "wartet":
			out.append([figs[id].n, AABB(Vector3(-0.35, 0.1, -0.35), Vector3(0.7, 1.4, 0.7))])
	return out


func selbsttest(fails: Array) -> void:
	var alt = main.prog.get("sk")
	main.prog["sk"] = {"kunden": {}, "da": "", "next": 0.0}
	_host_tick()
	var d: Dictionary = main.prog.sk
	if str(d.da) == "" or int(d.n) != MENGE[0]:
		fails.append("sk ankunft")
		return
	d.zone = main.unlocked_zone + 1
	_host_tick()
	if str(d.da) != "":
		fails.append("sk will Holz aus einer Zone, die noch zu ist")
	d.next = 0.0
	_host_tick()
	var z := int(d.zone)
	var p: Node3D = main._player(1)
	var carry_alt: Array = main.carry_list.get(1, []).duplicate()
	if p:
		var pp := p.global_position
		p.global_position = warte_pos() + Vector3(0, 1, 0)
		main._set_carry_list(1, [[z, 10.0], [z, 10.0], [(z % main.MAX_ZONE) + 1, 10.0]])
		var geld0: float = main.money
		req_geben()
		if int(d.get("got", 0)) != 2 or str(d.da) != "" or stufe(str(d.kunden.keys()[0])) != 1 or main.carry_list[1].size() != 1 or main.money <= geld0:
			fails.append("sk geben %s %d" % [str(d), main.carry_list[1].size()])
		p.global_position = pp
	main._set_carry_list(1, carry_alt)
	if absf(geld_mult(1) - 1.005) > 0.0001:
		fails.append("sk bonus %.4f" % geld_mult(1))
	if alt == null:
		main.prog.erase("sk")
	else:
		main.prog["sk"] = alt
