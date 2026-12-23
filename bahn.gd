extends Node
## Update 172 Kleine Waldbahn (Adrian: "Ihr legt selbst Schienen und fahrt mit einem schnaufenden Zug ins Camp. Freunde schaufeln Kohle.")
## Schienen legen: ab Zone 9 steckt am Camp-Rand das erste Stück ab (Pflöcke mit rotem Band, Tafel). [E] an der Tafel legt Stämme aus dem
##   Rucksack (oder dem Holzlager) als Schwellen aus. Ist das Stück voll, kommen die Schienen drauf und die Tafel wandert weiter.
##   Abschnitt 1 führt zum Rastlager in Zone 5, Abschnitt 2 (ab Zone 10) weiter nach Zone 10. Die Strecke liegt fest: bahn_trasse.gd.
## Zug: Lok, Tender, Personenwagen, Holzwagen (bahn_zug.gd). Er pendelt von selbst, ein Affe heizt. Setzt sich jemand ans Steuer, fährt der.
##   Kohle schaufeln macht schneller, Leertaste pfeift, die Glocke am Bahnhof ruft den Zug. Holz auf dem Wagen wird im Camp verkauft
##   (holzhof.ankunft, gleicher Preis wie mit dem Laster).
## Der Host rechnet Stelle, Tempo und Dampf und schickt sie, alle anderen gleiten hinterher. Es gibt nur eine Zahl: Meter auf dem Rundkurs.
## Daten: main.prog.bahn {"teil": fertige Stücke, "holz": Stämme am nächsten Stück, "ladung": [[Zone, Wert], ...], "hin": Hinweis war da}

const T := preload("res://bahn_trasse.gd")
const GLB := "res://models/bahn.glb"
const AB := [9, 10]             # ab dieser offenen Zone darf man den Abschnitt bauen
const HOLZ := [12, 16]          # Stämme je Stück
const KAP := 40                 # Stämme auf dem Holzwagen
const V_LEER := 4.5             # m/s fast ohne Dampf
const V_VOLL := 11.5            # mit vollem Dampf: ein bisschen schneller als Rennen
const GAS := 1.6
const BREMSE := 2.4
const DAMPF_AFFE := 0.35        # so viel schafft der Affe allein
const PAUSE := 20.0             # Halt am Bahnhof ohne Lokführer
const RUF_M := 80.0             # so weit vor dem Bahnhof taucht ein gerufener leerer Zug auf
const NAH_HALT := 0.05          # so genau hält der Zug
const VORSPRUNG := 2.8          # Spitze der Lok vor ihrer Mitte
const WAGEN := [0.0, 4.05, 7.95, 12.65]  # Lok, Tender, Personenwagen, Holzwagen: Abstand zur Lok
## Platz: [Wagen, Ort, was]. 0 Lokführer, 1 und 2 Heizer, 3 bis 6 Bank
const PLAETZE := [[0, Vector3(-0.42, 1.13, 1.45)], [1, Vector3(-0.45, 1.03, -0.75)], [1, Vector3(0.45, 1.03, -0.75)],
	[2, Vector3(-0.42, 0.78, -0.5)], [2, Vector3(0.42, 0.78, -0.5)], [2, Vector3(-0.42, 0.78, 1.4)], [2, Vector3(0.42, 0.78, 1.4)]]
const ART_PLATZ := {"lok": [0], "heizer": [1, 2], "bank": [3, 4, 5, 6]}
const SICHT := 150.0

var main: Node
var d: Node
var headless := DisplayServer.get_name() == "headless"
var zug: Node3D                 # bahn_zug.gd
var n := 0                      # befahrbare Abschnitte
var s := 0.0                    # Lok: Meter auf dem Rundkurs
var v := 0.0
var dampf := 0.35
var korr := 0.0                 # Gast: so viel fehlt zur Stelle des Hosts
var plaetze := {}               # Platz -> Peer
# Host
var faehrt := false
var hebel := 0
var warte := PAUSE
var ruf := -1                   # dieser Bahnhof hat gerufen, bis dahin hält der Zug nirgends
var send_t := 0.0
var weg_t := 0.0
var weg_da := false
var pfeif_t := 0.0
var lader := 1
var cd := {}                    # [Peer, was] -> ms
var hin_t := 90.0
# Bild
var stelle: Node3D              # Baustelle am nächsten Stück
var st_text: Label3D
var st_schwellen: MultiMeshInstance3D
var st_sig := []
var gleise: Array = []          # je fertiges Stück [Schwellen, Schienen]
var wachsen: Array = []         # [MultiMesh, jetzt, Ziel]
var bauten: Array = []          # je Bahnhof ein Knoten
var takt := 0.0
var mein_platz := -1
var cam_alt := []
var mein_hebel := 0
var _kreise: Array = []
var _felder := {}


# ---------------------------------------------------------------- Strecke

func kreise() -> Array:
	if _kreise.is_empty():
		for c in T.kreise():
			_kreise.append([c[0], float(c[1]) + main._base_r(main.zone_at(c[0])) * main.SIZE_R[2]])
			var k: Array = _kreise[-1]
			var f := Vector2i(floori(k[0].x / 8.0), floori(k[0].z / 8.0))
			for x in range(-1, 2):
				for z in range(-1, 2):
					if not _felder.has(f + Vector2i(x, z)):
						_felder[f + Vector2i(x, z)] = []
					_felder[f + Vector2i(x, z)].append(k)
	return _kreise


## Hier wächst und steht nichts anderes. r = Platz des anderen
func frei_halten(p: Vector3, r := 0.0) -> bool:
	if _kreise.is_empty():
		kreise()
	var m := ceili(r / 8.0)
	var f := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	for x in range(-m, m + 1):
		for z in range(-m, m + 1):
			for c in _felder.get(f + Vector2i(x, z), []):
				if Vector2(p.x - c[0].x, p.z - c[0].z).length() < float(c[1]) + r:
					return true
	return false


## Nur die Kreise rund um p: es sind Hunderte, Wald-Blöcke sollen am Handy nicht alle durchgehen
func nahe(p: Vector3, r: float) -> Array:
	if _kreise.is_empty():
		kreise()
	var a := {}
	var m := ceili(r / 8.0)
	for x in range(-m, m + 1):
		for z in range(-m, m + 1):
			for c in _felder.get(Vector2i(floori(p.x / 8.0) + x, floori(p.z / 8.0) + z), []):
				a[c[0]] = c
	return a.values()


# ---------------------------------------------------------------- Stand

func daten() -> Dictionary:
	if not main.prog.get("bahn") is Dictionary:
		main.prog["bahn"] = {}
	main.prog.bahn.merge({"teil": 0, "holz": 0, "ladung": [], "hin": 0})
	return main.prog.bahn


func st(k: String, sonst = 0):
	var b = main.prog.get("bahn")
	return b.get(k, sonst) if b is Dictionary else sonst


## So viele Stücke dürfen gerade fertig werden
func offen() -> int:
	var i := 0
	while i < AB.size() and int(main.unlocked_zone) >= AB[i]:
		i += 1
	return T.stuecke_bis(i)


## Das nächste Stück oder {} (alles gelegt oder die Zone ist noch zu)
func naechstes() -> Dictionary:
	var t := int(st("teil"))
	return T.stuecke[t] if t < offen() else {}


func platz_von(peer: int) -> int:
	for k in plaetze:
		if plaetze[k] == peer:
			return k
	return -1


func auf_bank(peer: int) -> bool:
	return platz_von(peer) >= 3


func ladung() -> int:
	return (st("ladung", []) as Array).size()


func bauen() -> void:
	T.bereit()
	if "--bahnsuche" in OS.get_cmdline_user_args():
		var su = load("res://bahnsuche.gd").new()
		su.main = main
		su.d = d
		su.suche()
		get_tree().quit()
		return
	zug = preload("res://bahn_zug.gd").new()
	zug.name = "Waldbahn"
	zug.b = self
	zug.main = main
	zug.visible = false
	main.add_child(zug)
	zug.bauen()


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if zug == null or not main.in_game or main.prog.is_empty():
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		_abgleich()
		if multiplayer.is_server():
			_aufpassen()
	for w in wachsen:
		w[1] = minf(w[1] + delta * 30.0, w[2])
		if is_instance_valid(w[0]):
			w[0].visible_instance_count = int(w[1])
	wachsen = wachsen.filter(func(w): return w[1] < w[2])
	if n == 0:
		return
	if multiplayer.is_server():
		_fahren(delta)
		_senden(delta)
	else:
		var k := korr * minf(1.0, delta * 3.0)
		korr -= k
		s = fposmod(s + v * delta + k, T.rund(n))
	zug.stellen(delta)
	_mitfahren()
	if mein_platz >= 0:
		_steuern()


## Prog, Zonen und Bild zusammenbringen (Host und Gäste rechnen dasselbe)
func _abgleich() -> void:
	var neu := 0
	var teil := int(st("teil"))
	while neu < AB.size() and teil >= T.stuecke_bis(neu + 1) and int(main.unlocked_zone) >= T.LAGER[neu]:
		neu += 1
	if neu != n:
		if neu == 0 or n == 0:
			s = float(T.halte(neu)[-1][0]) if neu > 0 else 0.0  # steht am Bahnhof im Camp
			v = 0.0
			faehrt = false
			warte = PAUSE
		elif s > T.enden[n]:  # Strecke ist länger geworden: gleiche Stelle auf dem Rückweg
			s = maxf(T.enden[mini(n, neu)], s + T.rund(neu) - T.rund(n))
		n = neu
		ruf = -1
		zug.visible = n > 0
		zug.setze_aktiv(n > 0)
		if n == 0 and mein_platz >= 0:
			_sitz_wechsel(-1)
		_gleise_zeigen()
	while gleise.size() < teil and gleise.size() < T.stuecke.size():
		_gleis(gleise.size())
	if gleise.size() > teil:  # neue Runde
		for g in gleise:
			for mi in g:
				mi.queue_free()
		gleise.clear()
	for i in T.enden.size():
		if i >= bauten.size():
			bauten.append(null)
		var da := teil > 0 if i == 0 else n >= i
		if da and bauten[i] == null:
			bauten[i] = zug.bahnhof(i)
		elif not da and bauten[i] != null:
			bauten[i].queue_free()
			bauten[i] = null
	_baustelle()


## Die Kehrschleife eines alten Endes braucht man nicht mehr
func _gleise_zeigen() -> void:
	for k in gleise.size():
		for mi in gleise[k]:
			mi.visible = T.stuecke[k].art != "e" or T.stuecke[k].i >= n - 1


func _reihe(name: String, stueck: Dictionary, eltern: Node3D, ohne_ende := 0.0) -> MultiMeshInstance3D:
	var laenge: float = float(stueck.b) - float(stueck.a) - ohne_ende
	var anz := int(laenge)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh(GLB, name)
	mm.instance_count = anz
	var mitte: Vector3 = T.auf_stueck(stueck, (float(stueck.a) + float(stueck.b)) * 0.5).origin
	for i in anz:
		var x: Transform3D = T.auf_stueck(stueck, float(stueck.a) + (i + 0.5) * laenge / anz)
		mm.set_instance_transform(i, Transform3D(x.basis, x.origin - mitte))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = SICHT
	eltern.add_child(mi)
	mi.position = mitte
	return mi


func _gleis(k: int) -> void:
	var stueck: Dictionary = T.stuecke[k]
	var a := _reihe("Schwelle", stueck, main, 5.0 if stueck.art != "h" and float(stueck.b) >= T.SCHLEIFE - 0.1 else 0.0)  # am Ende liegt die Schleife auf ihrem Anfang
	var b := _reihe("Schiene", stueck, main)
	gleise.append([a, b])
	# Bretter, wo ein Waldweg über die Schienen führt
	var m: float = stueck.a
	while m < stueck.b:
		var x: Transform3D = T.auf_stueck(stueck, m + 0.5)
		if main._on_trail(x.origin, 2.4):
			var u: MeshInstance3D = zug.teil("Uebergang", main, x.origin)
			u.basis = x.basis
			u.visibility_range_end = SICHT
			gleise[-1].append(u)
		m += 1.0
	if stelle and st_sig.size() > 0 and st_sig[0] == k:  # gerade fertig geworden: die Schienen rutschen der Reihe nach darauf
		b.multimesh.visible_instance_count = 0
		wachsen.append([b.multimesh, 0.0, float(b.multimesh.instance_count)])
	_gleise_zeigen()


# ---------------------------------------------------------------- Baustelle

func _baustelle() -> void:
	var stueck := naechstes()
	var sig := [] if stueck.is_empty() else [int(st("teil")), int(st("holz"))]
	if sig == st_sig:
		return
	if stelle and (sig.is_empty() or st_sig.is_empty() or sig[0] != st_sig[0]):
		stelle.queue_free()
		stelle = null
	st_sig = sig
	if sig.is_empty():
		return
	if stelle == null:
		stelle = Node3D.new()
		stelle.name = "BahnBaustelle"
		main.add_child(stelle)
		stelle.global_transform = T.auf_stueck(stueck, stueck.a) * Transform3D(Basis(), T.TAFEL)
		var t: MeshInstance3D = zug.teil("BahnTafel", stelle, Vector3.ZERO, PI - 0.35)
		zug.kiste(Vector3(2.0, 2.4, 0.3), Vector3(0, 1.2, 0), t)
		st_text = d.insel.schild(t, 20)
		st_text.position = Vector3(0, 1.6, -0.12)
		st_text.width = 640.0
		var m: float = stueck.a
		while m <= float(stueck.b) + 0.1:
			for q in [-1.25, 1.25]:
				var p: Vector3 = T.auf_stueck(stueck, m) * Vector3(q, 0, 0)
				if m > float(stueck.a) + 1.0 or q < 0.0:
					zug.teil("Pflock", stelle, stelle.to_local(p), m * 1.7)
			m += (float(stueck.b) - float(stueck.a)) / 6.0
		st_schwellen = _reihe("Schwelle", stueck, stelle, 0.0)
		st_schwellen.global_transform = Transform3D(Basis(), T.auf_stueck(stueck, (float(stueck.a) + float(stueck.b)) * 0.5).origin)
	var i: int = stueck.i
	st_schwellen.multimesh.visible_instance_count = int(st_schwellen.multimesh.instance_count * float(sig[1]) / HOLZ[i])
	var bis := T.stuecke_bis(i + 1)
	st_text.text = tr("Waldbahn bis Zone %d" % T.LAGER[i]) + "\n" + tr("%d von %d Stämmen" % [sig[1], HOLZ[i]]) + "\n" + (tr("Letztes Stück!") if bis - sig[0] == 1 else tr("Noch %d Stücke" % (bis - sig[0])))


@rpc("any_peer", "call_local", "reliable")
func req_holz() -> void:
	if not multiplayer.is_server():
		return
	var wer: int = main._sender()
	var p = main._player(wer)
	var stueck := naechstes()
	if p == null or stueck.is_empty() or main._flat(p.global_position).distance_to(T.auf_stueck(stueck, stueck.a) * T.TAFEL) > 6.5:
		return
	var b := daten()
	var fehlt: int = HOLZ[stueck.i] - int(b.holz)
	var lst: Array = main.carry_list.get(wer, [])
	var aus_sack := mini(fehlt, lst.size())
	if aus_sack > 0:
		main._set_carry_list(wer, lst.slice(aus_sack))
	var lager := mini(fehlt - aus_sack, int(main.wood_store))
	if lager > 0:
		main.wood_store -= lager
		main._fill_racks()
	var k := aus_sack + lager
	if k <= 0:
		main._tell(wer, "Bring Stämme im Rucksack mit. Holz aus dem Holzlager zählt auch.")
		return
	b.holz = int(b.holz) + k
	var fertig: bool = int(b.holz) >= HOLZ[stueck.i]
	if fertig:
		b.holz = 0
		b.teil = int(b.teil) + 1
	main.sync_prog.rpc(main.prog)
	bau_fx.rpc(k, fertig, T.auf_stueck(stueck, stueck.a).origin)
	if fertig and int(b.teil) == T.stuecke_bis(int(stueck.i) + 1):
		_strecke_fertig.rpc(int(stueck.i))


@rpc("authority", "call_local", "reliable")
func bau_fx(k: int, fertig: bool, wo: Vector3) -> void:
	_abgleich()
	if headless:
		return
	main.play_sfx("klack", wo + Vector3(0, 1, 0), 0.0, 0.8)
	main.float_text(wo + Vector3(0, 2.0, 0), "+%d" % k, Color(0.95, 0.75, 0.4), 70)
	main.chips(wo + Vector3(0, 0.6, 0), Color(0.6, 0.4, 0.22), 14)
	if fertig:
		for i in 5:
			await get_tree().create_timer(0.24).timeout
			main.play_sfx("klack", wo + Vector3(0, 0.5, 0), -1.0, 1.5 + 0.1 * (i % 2))


@rpc("authority", "call_local", "reliable")
func _strecke_fertig(i: int) -> void:
	_abgleich()
	if headless:
		return
	main.show_banner(tr("DIE WALDBAHN FÄHRT!"), tr("Sie wartet am Bahnhof im Camp. Alle einsteigen!") if i == 0 else tr("Die Schienen reichen jetzt bis Zone %d." % T.LAGER[i]))
	main.play_fanfare()
	main.menues.konfetti()


# ---------------------------------------------------------------- Host: fahren

func _senden(delta: float) -> void:
	send_t -= delta
	if send_t <= 0.0:
		send_t = 0.2 if v > 0.01 else 1.5
		stand.rpc(s, v, dampf)


@rpc("authority", "call_remote", "unreliable_ordered")
func stand(s_: float, v_: float, dampf_: float) -> void:
	if n == 0:
		return
	var u := T.rund(n)
	korr = fposmod(s_ - s + u * 0.5, u) - u * 0.5
	if absf(korr) > 14.0:
		s = s_
		korr = 0.0
	v = v_
	dampf = dampf_


## Der nächste Halt: [Meter bis dahin, Bahnhof]
func _halt() -> Array:
	var best := [1e9, 0]
	var u := T.rund(n)
	for h in T.halte(n):
		if ruf >= 0 and h[1] != ruf:
			continue
		var ab := fposmod(float(h[0]) - s, u)
		if ab >= NAH_HALT and ab < best[0]:
			best = [ab, h[1]]
	return best


func _fahren(delta: float) -> void:
	dampf = maxf(dampf - delta * 0.035, 0.1)
	if dampf < DAMPF_AFFE:
		dampf = minf(DAMPF_AFFE, dampf + delta * 0.08)
	pfeif_t -= delta
	var fuehrer := plaetze.has(0)
	if not faehrt:
		warte -= delta
		if hebel > 0 or (not fuehrer and warte <= 0.0):
			faehrt = true
			_pfiff_host(-1)
		else:
			return
	weg_t -= delta
	if weg_t <= 0.0:
		weg_t = 0.2
		var war := weg_da
		weg_da = _jemand_davor()
		if weg_da and not war:
			_pfiff_host(-1)
	var h := _halt()
	var soll := lerpf(V_LEER, V_VOLL, dampf)
	if hebel < 0 or weg_da:
		soll = 0.0
	soll = minf(soll, maxf(0.5, sqrt(2.0 * BREMSE * 0.8 * float(h[0]))))
	v = move_toward(v, soll, (GAS if soll > v else (9.0 if weg_da else BREMSE * 1.6)) * delta)
	if h[0] <= maxf(v * delta, 0.0) + NAH_HALT:
		s = fposmod(s + h[0], T.rund(n))
		_angekommen(h[1])
		return
	s = fposmod(s + v * delta, T.rund(n))
	if hebel < 0 and v < 0.05:
		v = 0.0
		faehrt = false
		warte = PAUSE


func _angekommen(i: int) -> void:
	v = 0.0
	faehrt = false
	hebel = 0
	ruf = -1
	warte = PAUSE
	stand.rpc(s, v, dampf)
	halt_fx.rpc(i)
	if i == 0 and ladung() > 0:
		_abladen()


## Steht jemand vor der Lok auf den Schienen? Dann wartet der Zug (und tutet)
func _jemand_davor() -> bool:
	for p in main.players_node.get_children():
		if platz_von(p.peer_id) >= 0 or p.global_position.y > 3.0:
			continue
		for m in [1.0, 2.5, 4.0, 5.5]:
			if main._flat(p.global_position).distance_to(T.lage(s + VORSPRUNG + m * (1.0 + v * 0.12), n).origin) < 1.5:
				return true
	return false


func _aufpassen() -> void:
	for k in plaetze.keys():
		if main._player(plaetze[k]) == null:  # weg vom Spiel
			plaetze.erase(k)
			besetzt.rpc(plaetze)
	if not plaetze.has(0):
		hebel = 0
	if int(st("hin")) == 0 and offen() > 0 and int(st("teil")) == 0:
		hin_t -= 0.5
		if hin_t <= 0.0:
			daten().hin = 1
			main._send_team(0, "Am Camp-Rand stecken Pflöcke mit roten Bändern. Dort könnt ihr Schienen für eine Waldbahn legen.")


# ---------------------------------------------------------------- Host: Bitten der Spieler

func _ruhe(wer: int, was: String, ms: int) -> bool:
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(cd.get([wer, was], -99999)) < ms:
		return false
	cd[[wer, was]] = jetzt
	return true


func _nah(wer: int, p: Vector3, r: float) -> bool:
	var pl = main._player(wer)
	return pl != null and main._flat(pl.global_position).distance_to(main._flat(p)) < r


@rpc("any_peer", "call_local", "reliable")
func req_ein(art: String) -> void:
	if not multiplayer.is_server() or n == 0 or not ART_PLATZ.has(art):
		return
	var wer: int = main._sender()
	if platz_von(wer) >= 0 or v > 2.5 or not _nah(wer, zug.wagen_xf(PLAETZE[ART_PLATZ[art][0]][0]).origin, 6.0):
		return
	for k in ART_PLATZ[art]:
		if not plaetze.has(k):
			plaetze[k] = wer
			if k == 0:
				hebel = 0
			besetzt.rpc(plaetze)
			return
	main._tell(wer, "Hier ist alles besetzt.")


@rpc("any_peer", "call_local", "reliable")
func req_aus() -> void:
	if not multiplayer.is_server():
		return
	var k := platz_von(main._sender())
	if k < 0:
		return
	plaetze.erase(k)
	if k == 0:
		hebel = 0
		warte = minf(warte, 8.0)
	besetzt.rpc(plaetze)


@rpc("any_peer", "call_local", "reliable")
func req_hebel(w: int) -> void:
	if multiplayer.is_server() and platz_von(main._sender()) == 0:
		hebel = clampi(w, -1, 1)


@rpc("any_peer", "call_local", "reliable")
func req_kohle() -> void:
	if not multiplayer.is_server():
		return
	var wer: int = main._sender()
	var k := platz_von(wer)
	if k < 0 or k > 2 or not _ruhe(wer, "kohle", 600):
		return
	dampf = minf(1.0, dampf + 0.14)
	kohle_fx.rpc(dampf, k)


@rpc("any_peer", "call_local", "reliable")
func req_pfiff() -> void:
	if multiplayer.is_server() and platz_von(main._sender()) >= 0:
		_pfiff_host(main._sender())


func _pfiff_host(_wer: int) -> void:
	if pfeif_t <= 0.0:
		pfeif_t = 1.0
		pfiff_fx.rpc()


@rpc("any_peer", "call_local", "reliable")
func req_ruf(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i > n or n == 0:
		return
	var wer: int = main._sender()
	if not _nah(wer, T.bahnhof(i).origin, 14.0) or not _ruhe(0, "ruf", 1500):
		return
	glocke_fx.rpc(i)
	for h in T.halte(n):
		if h[1] == i and absf(s - float(h[0])) < 0.1:
			warte = minf(warte, 3.0) if not plaetze.has(0) else warte
			return  # steht schon da
	if not plaetze.is_empty():
		main._tell(wer, "Der Zug ist gerade mit Leuten unterwegs. Er kommt vorbei.")
		return
	ruf = i
	var h := _halt()
	if float(h[0]) > RUF_M:  # leer und keiner schaut: der Zug kommt gleich um die Ecke
		var hier: Vector3 = zug.wagen_xf(1).origin
		if main.players_node.get_children().all(func(p): return main._flat(p.global_position).distance_to(hier) > 90.0):
			s = fposmod(s + float(h[0]) - RUF_M, T.rund(n))
			v = V_LEER
	faehrt = true
	dampf = 1.0
	stand.rpc(s, v, dampf)
	pfeif_t = 0.0
	_pfiff_host(-1)


@rpc("any_peer", "call_local", "reliable")
func req_laden() -> void:
	if not multiplayer.is_server() or n == 0:
		return
	var wer: int = main._sender()
	if v > 0.5 or not _nah(wer, zug.wagen_xf(3).origin, 6.0):
		return
	var lst: Array = main.carry_list.get(wer, [])
	var platz := KAP - ladung()
	if lst.is_empty():
		return
	if platz <= 0:
		main._tell(wer, "Der Holzwagen ist voll. Fahrt ihn zum Camp!")
		return
	var b := daten()
	b.ladung = (b.ladung as Array) + lst.slice(0, platz)
	lader = wer
	main._set_carry_list(wer, lst.slice(platz))
	main.sync_prog.rpc(main.prog)
	lade_fx.rpc(mini(lst.size(), platz))
	if T.lage(s, n).origin.distance_to(T.lage(float(T.halte(n)[-1][0]), n).origin) < 1.0:
		_abladen()  # steht schon im Camp


## Wie beim Holz-Laster: gleicher Preis, der Holzhof zählt die Waldbahn als eigenen Weg
func _abladen() -> void:
	var b := daten()
	var k := ladung()
	var raw := 0.0
	for l in b.ladung:
		raw += float(l[1]) * main.market_f(int(l[0]))
	var wer := lader if main._player(lader) else 1
	var geld: float = main.holzhof.ankunft(wer, k, raw * main.sell_mult(wer), "bahn", zug.wagen_xf(3) * Vector3(0, 2, 0))
	b.ladung = []
	main.money += geld
	main._stat(wer, "geld", geld)
	main._stat(wer, "holz", k)
	main._record("verkauf", geld, wer)
	main.prog_event("holz", float(k))
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "Die Waldbahn hat %d Stämme ins Camp gebracht: +%s Geld" % [k, main.fmt(geld)])


# ---------------------------------------------------------------- An alle

@rpc("authority", "call_local", "reliable")
func besetzt(neu: Dictionary) -> void:
	plaetze = neu.duplicate()
	var k := platz_von(multiplayer.get_unique_id())
	if k != mein_platz:
		_sitz_wechsel(k)


@rpc("authority", "call_local", "reliable")
func pfiff_fx() -> void:
	zug.pfiff()


@rpc("authority", "call_local", "reliable")
func kohle_fx(dampf_: float, platz: int) -> void:
	dampf = dampf_
	zug.kohle(platz)


@rpc("authority", "call_local", "reliable")
func halt_fx(_i: int) -> void:
	zug.zischen()


@rpc("authority", "call_local", "reliable")
func glocke_fx(i: int) -> void:
	if i < bauten.size() and bauten[i]:
		zug.laeuten(bauten[i])


@rpc("authority", "call_local", "reliable")
func lade_fx(k: int) -> void:
	if headless:
		return
	var p: Vector3 = zug.wagen_xf(3) * Vector3(0, 2.2, 0)
	main.play_sfx("klack", p, -3.0, 0.9)
	main.chips(p, Color(0.6, 0.4, 0.22), 8)
	main.float_text(p + Vector3(0, 1, 0), "+%d (%d / %d)" % [k, ladung(), KAP], Color(0.95, 0.75, 0.4), 60)


## Host: einem Neuen den Stand schicken
func an_neuen(id: int) -> void:
	if n > 0:
		besetzt.rpc_id(id, plaetze)
		stand.rpc_id(id, s, v, dampf)


# ---------------------------------------------------------------- Mitfahren

func sitz_xf(k: int) -> Transform3D:
	return zug.wagen_xf(PLAETZE[k][0]) * Transform3D(Basis(), PLAETZE[k][1])


func _mitfahren() -> void:
	for k in plaetze:
		var p = main._player(plaetze[k])
		if p:
			var x := sitz_xf(k)
			p.global_position = x.origin
			if k != mein_platz:
				p.yaw = x.basis.get_euler().y
	if mein_platz >= 0 and main.local_player:
		var ry: float = zug.wagen_xf(PLAETZE[mein_platz][0]).basis.get_euler().y
		if cam_alt.size() > 2:
			main.local_player.yaw += wrapf(ry - cam_alt[2], -PI, PI)  # die Kamera fährt die Kurven mit
			cam_alt[2] = ry


## aus player._local_move: true = sitzt im Zug
func faehrt_mich(p) -> bool:
	if mein_platz < 0:
		return false
	p.velocity = Vector3.ZERO
	p.riding = false
	p.pivot.rotation = Vector3(p.MOB_PITCH, 0, 0) if p.mob else Vector3(p.pitch, p.yaw, 0)
	return true


func _steuern() -> void:
	var lp = main.local_player
	var spielt: bool = lp._playing() and main.steuert()
	if mein_platz == 0:
		var y := Input.get_axis("move_forward", "move_back") if spielt else 0.0
		var w := 1 if y < -0.4 else (-1 if y > 0.4 else 0)
		if w != mein_hebel:
			mein_hebel = w
			req_hebel.rpc_id(1, w)
	if spielt and Input.is_action_just_pressed("jump"):
		req_pfiff.rpc_id(1)
	if spielt and mein_platz <= 2 and Input.is_action_pressed("chop") and _ruhe(-1, "kohle", 750):
		req_kohle.rpc_id(1)


func _sitz_wechsel(k: int) -> void:
	var alt := mein_platz
	mein_platz = k
	mein_hebel = 0
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	if k >= 0:
		if lp.first_person:
			lp.toggle_view()
		var x := sitz_xf(k)
		cam_alt = [lp.spring.spring_length, lp.spring.position.x, x.basis.get_euler().y]
		for b in zug.koerper:
			lp.spring.add_excluded_object(b.get_rid())
		lp.spring.spring_length = 7.5
		lp.spring.position.x = 0.0
		lp.yaw = cam_alt[2]
		lp.pitch = -0.22
		main.play_sfx("klack", x.origin, -4.0, 0.8)
		main.notify_local(["Schieb den Joystick nach vorn zum Losfahren, zurück zum Bremsen." if main.mobile else "W fährt los, S bremst. Mit Linksklick schaufelst du Kohle, mit der Leertaste pfeifst du.",
			"Schaufel Kohle: Je mehr Dampf, desto schneller fährt der Zug." if main.mobile else "Linksklick schaufelt Kohle. Je mehr Dampf, desto schneller fährt der Zug."][0 if k == 0 else 1] if k <= 2 else "Lehn dich zurück und schau dir den Wald an.")
		return
	if cam_alt.size() > 1:
		lp.spring.spring_length = cam_alt[0]
		lp.spring.position.x = cam_alt[1]
	for b in zug.koerper:
		lp.spring.remove_excluded_object(b.get_rid())
	var w: Transform3D = zug.wagen_xf(PLAETZE[alt][0])
	var seite := 1.0  # zum Bahnsteig hin, der liegt Richtung Wald rechts
	for i in range(0, n + 1):
		if T.bahnhof(i).origin.distance_to(w.origin) < 9.0:
			seite = signf((w.affine_inverse() * (T.bahnhof(i) * T.STEIG)).x)
	lp.global_position = w * Vector3(seite * 2.1, 0.7, PLAETZE[alt][1].z)
	lp.velocity = Vector3.ZERO


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var pk := []
	var wer := []
	if stelle and main._flat(pos).distance_to(stelle.global_position) < 5.0:
		pk.append([stelle.global_position + Vector3(0, 1.5, 0), 4.2, 0.8])
		wer.append("holz")
	if n > 0:
		if v < 2.5 and main._flat(pos).distance_to(main._flat(zug.wagen_xf(2).origin)) < 14.0:
			for a in [["lok", 0, Vector3(0, 1.6, 1.4)], ["heizer", 1, Vector3(0, 1.5, -0.7)], ["bank", 2, Vector3(0, 1.8, 0.4)], ["laden", 3, Vector3(0, 1.3, 0)]]:
				pk.append([zug.wagen_xf(a[1]) * a[2], 4.4, 0.75])
				wer.append(a[0])
		for i in n + 1:
			if bauten.size() > i and bauten[i] and main._flat(pos).distance_to(main._flat(bauten[i].global_position)) < 12.0:
				pk.append([bauten[i].get_node("Glocke").global_position + Vector3(0, -0.4, 0), 3.4, 0.85])
				wer.append("ruf%d" % i)
	if pk.is_empty():
		return []
	var i: int = main.interact.bester(pk, self)
	return ["c3", self, wer[i]] if i >= 0 else []


func prompt(t: Array) -> String:
	match str(t[2]):
		"aus":
			var teile := ["[E] Aussteigen"]
			if not main.mobile:
				teile += ["W fahren, S bremsen"] if mein_platz == 0 else []
				teile += ["Linksklick Kohle schaufeln"] if mein_platz <= 2 else []
				teile += ["Leertaste pfeifen"]
			teile += ["Dampf: %d %%" % roundi(dampf * 100.0)] if mein_platz <= 2 else []
			return "   ·   ".join(teile.map(func(x): return tr(x)))
		"holz":
			return "[E] Holz für die Schienen hinlegen"
		"lok":
			return "[E] Einsteigen und Lokführer sein" if not plaetze.has(0) else "Am Steuer steht schon jemand"
		"heizer":
			return "[E] Einsteigen und Kohle schaufeln" if not (plaetze.has(1) and plaetze.has(2)) else "Hier heizen schon zwei"
		"bank":
			return "[E] Einsteigen und mitfahren"
		"laden":
			return "[E] Holz auf den Wagen laden (%d / %d)" % [ladung(), KAP] if main.carry.get(multiplayer.get_unique_id(), 0) > 0 else "Holzwagen: Bring Stämme im Rucksack mit (%d / %d)" % [ladung(), KAP]
	return "[E] Glocke läuten und den Zug rufen"


func use(t: Array) -> void:
	match str(t[2]):
		"aus":
			req_aus.rpc_id(1)
		"holz":
			req_holz.rpc_id(1)
		"laden":
			req_laden.rpc_id(1)
		"lok", "heizer", "bank":
			req_ein.rpc_id(1, str(t[2]))
		_:
			req_ruf.rpc_id(1, int(str(t[2]).trim_prefix("ruf")))


# ---------------------------------------------------------------- Karte

func auf_karte(blatt: Control, zu: Callable) -> void:
	for k in mini(gleise.size(), T.stuecke.size()):
		var stueck: Dictionary = T.stuecke[k]
		if stueck.art == "e" and stueck.i < n - 1:
			continue
		var l := PackedVector2Array()
		for i in 13:
			l.append(zu.call(T.auf_stueck(stueck, lerpf(stueck.a, stueck.b, i / 12.0)).origin))
		blatt.draw_polyline(l, Color(0.25, 0.16, 0.1), 3.5)
		blatt.draw_polyline(l, Color(0.85, 0.8, 0.7), 1.2)
	if n > 0:
		var q: Vector2 = zu.call(zug.wagen_xf(0).origin)
		blatt.draw_circle(q, 6.0, Color(0.25, 0.16, 0.1))
		blatt.draw_circle(q, 4.2, Color(0.82, 0.22, 0.15))
	elif stelle:
		blatt.draw_circle(zu.call(stelle.global_position), 4.5, Color(0.9, 0.35, 0.25))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	# Strecke frei? Sonst --bahnsuche laufen lassen und bahn_trasse.gd erneuern
	for c in T.kreise():
		var p: Vector3 = c[0]
		if d.spaet.eigen_frei_halten(p, 1.2) or d.ecken.frei_halten(p, 1.2) or d.posten.frei_halten(p) or d.ww.frei_halten(p):
			f.append("bahn: etwas steht auf der Strecke %s" % p)
		if main.zone_at(p) > T.LAGER[-1]:
			f.append("bahn: Strecke verlässt die Zone %s" % p)
	for z in range(2, T.LAGER[-1] + 1):
		for p in main._truck_spots(z):
			if frei_halten(p, 5.0):
				f.append("bahn: Laster im Weg %s" % p)
	var tm: Array = d.spaet._meiden(3) + d.ecken.kreise() + d.wald.kreise()  # TEMP
	tm.append([main.funktionen.zonenleute.ort(3).p, 5.0])
	for tk in d.neu._plaetze:
		if tk.x != 3:
			tm.append([d.neu._plaetze[tk].p, tk.y / 10.0 + 14.0])
	var tl := []
	for tx in range(-30, 31):
		for tz in range(-30, 31):
			var tp: Vector3 = d.neu.FEST[3] + Vector3(tx, 0, tz) * 0.2
			if main.zone_at(tp) != 3 or main._on_trail(tp, 8.8) or d.frei_halten(tp) or frei_halten(tp, 4.7):
				continue
			var lu: float = d.neu._luft(tp, 6.2)
			for mm in tm:
				lu = minf(lu, main._flat(tp).distance_to(main._flat(mm[0])) - float(mm[1]) - 6.2)
			if lu > -0.6:
				tl.append([snappedf(tp.distance_to(d.neu.FEST[3]), 0.1), snappedf(lu, 0.01), tp, main._on_trail(tp, 28.0)])
	tl.sort_custom(func(ta, tb): return ta[1] > tb[1])
	print("TEMPPLATZ alt ", d.neu._luft(d.neu.FEST[3], 6.2), " neu ", tl.slice(0, 25))
	for z in d.neu.FEST:  # die festen Plätze aus Update 168
		if frei_halten(d.neu.FEST[z], 3.0):
			f.append("bahn: Waldneu-Platz in Zone %d liegt auf der Strecke" % z)
	for i in main.t_pos.size():
		if main.t_zone[i] >= 1 and main.t_zone[i] <= T.LAGER[-1] and frei_halten(main.tree_pos(i)):
			f.append("bahn: Baum auf der Strecke %s" % main.tree_pos(i))
			break
	for m in [0.0, 30.0, T.enden[1], T.enden[1] + 20.0, T.enden[1] + T.SCHLEIFE, T.rund(1) - 1.0]:  # nirgends ein Sprung
		if T.lage(m, 1).origin.distance_to(T.lage(m + 0.5, 1).origin) > 0.55 or T.lage(m - 0.3, 2).origin.distance_to(T.lage(m + 0.2, 2).origin) > 0.55:
			f.append("bahn: Lücke bei %.0f m" % m)
	# legen, fahren, laden, verkaufen
	var lp = main.local_player
	var alt := [main.unlocked_zone, main.wood_store, main.carry_list.get(1, []).duplicate(true), main.money, lp.global_position, lp.yaw, lp.pitch]
	main.prog.erase("bahn")
	main.unlocked_zone = 8
	_abgleich()
	if stelle != null or not naechstes().is_empty():
		f.append("bahn: Baustelle zu früh")
	main.unlocked_zone = 9
	main.wood_store = 0
	for k in T.stuecke_bis(1):
		lp.global_position = T.auf_stueck(T.stuecke[k], T.stuecke[k].a) * T.TAFEL
		for i in 2:
			main._set_carry_list(1, range(8).map(func(_x): return [1, 1.0]))
			req_holz()
	if int(st("teil")) != T.stuecke_bis(1) or n != 1 or stelle != null or main.carry_list.get(1, []).size() != 4:
		f.append("bahn: legen %s n=%d Rest %d" % [main.prog.get("bahn"), n, main.carry_list.get(1, []).size()])
	else:
		zug.stellen(0.0)
		lp.global_position = zug.wagen_xf(3).origin
		s = float(T.halte(1)[0][0])  # am Rastlager laden
		zug.stellen(0.0)
		lp.global_position = zug.wagen_xf(3).origin
		req_laden()
		if ladung() != 4:
			f.append("bahn: laden %d" % ladung())
		lp.global_position = zug.wagen_xf(0).origin
		req_ein("lok")
		if platz_von(1) != 0 or mein_platz != 0 or target(lp.global_position) == null:
			f.append("bahn: einsteigen %s" % plaetze)
		for i in 4:
			cd.clear()
			req_kohle()
		if dampf < 0.8:
			f.append("bahn: Kohle %.2f" % dampf)
		req_hebel(1)
		var m0: float = main.money
		var t := 0.0
		while t < 90.0 and (faehrt or t < 1.0):
			_fahren(0.05)
			t += 0.05
		if ladung() != 0 or main.money <= m0 and main.wood_store == 0:
			f.append("bahn: Holz kam nicht im Camp an (%.0f s, %d)" % [t, ladung()])
		req_aus()
		if mein_platz != -1:
			f.append("bahn: aussteigen")
		# allein pendelt er weiter und hält überall
		var halte := 0
		var war := true
		t = 0.0
		while t < 260.0:
			_fahren(0.05)
			t += 0.05
			if faehrt != war:
				halte += 0 if faehrt else 1
				war = faehrt
		if halte < 3:
			f.append("bahn: pendelt nicht (%d Halte)" % halte)
	main.prog.erase("bahn")
	main.unlocked_zone = alt[0]
	main.wood_store = alt[1]
	main._set_carry_list(1, alt[2])
	main.money = alt[3]
	lp.global_position = alt[4]
	lp.yaw = alt[5]
	lp.pitch = alt[6]
	plaetze.clear()
	_abgleich()
	return f


## --bahncheck: nichts darf auf den Schienen stehen
func check() -> void:
	main.unlocked_zone = 12
	daten().teil = T.stuecke.size()
	_abgleich()
	await get_tree().create_timer(4.0).timeout
	var treffer := {}
	for stueck in T.stuecke:
		var m: float = stueck.a
		while m < stueck.b:
			var ort: Vector3 = T.auf_stueck(stueck, m).origin
			main.local_player.global_position = ort + Vector3(0, 1, 0)
			main.build_all_near(ort)
			await get_tree().create_timer(1.5).timeout
			var xe := []
			for q in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]:
				xe.append(T.auf_stueck(stueck, clampf(m + q, stueck.a, stueck.b)).affine_inverse())
			var stapel: Array = [main]
			while not stapel.is_empty():
				var nd: Node = stapel.pop_back()
				if nd == zug or nd == main.players_node or nd is CanvasLayer or nd is Control:
					continue
				stapel.append_array(nd.get_children())
				if not nd is MeshInstance3D or nd.mesh == null or nd.global_position.distance_squared_to(ort) > 900.0 or not nd.is_visible_in_tree() or nd.get_aabb().size.length() * nd.global_basis.x.length() > 25.0:
					continue
				for x: Transform3D in xe:
					if ((x * nd.global_transform) * nd.get_aabb()).intersects(AABB(Vector3(-1.05, 0.5, -1.2), Vector3(2.1, 2.7, 2.4))):
						treffer[str(nd.get_path())] = [int(m), stueck.art, stueck.i, nd.global_position]
						break
			m += 20.0
	for k in treffer:
		print("BAHNCHECK ", k, " ", treffer[k])
	print("BAHNCHECK fertig treffer=", treffer.size())


## --bahn: Kontrollbilder
func posen() -> void:
	var sp: Array = main.shot_posen
	var los := func(teil: int, holz: int):
		main.unlocked_zone = 12
		main.cfg.filme = false
		main.open_overlay("")
		main.day_time = 0.5
		daten().merge({"teil": teil, "holz": holz}, true)
		_abgleich()
	var bild := func(x: Transform3D, von: Vector3, auf: Vector3, neig: float):
		main.build_all_near(x.origin)
		main._pose(x * von, x * auf, neig)
	sp.append(["bahn_baustelle", func():
		los.call(1, 7)
		var x: Transform3D = T.haupt(T.stuecke[1].a)
		bild.call(x, Vector3(-0.8, 0.3, 7.0), x.affine_inverse() * (x * Vector3(1.4, 1.0, -6.0)), -0.08)
		await get_tree().create_timer(9.0).timeout])
	sp.append(["bahn_camp", func():
		los.call(T.stuecke_bis(1), 0)
		ladung_setzen(30)
		s = float(T.halte(n)[-1][0])
		warte = 9999.0
		var x: Transform3D = T.bahnhof(0)
		bild.call(x, Vector3(-2.2, 0.6, -14.0), Vector3(0.8, 1.6, -3.0), -0.04)
		await get_tree().create_timer(2.0).timeout])
	sp.append(["bahn_fahrt", func():
		los.call(T.stuecke.size(), 0)
		s = 250.0
		zug.stellen(0.0)
		plaetze = {0: 1}
		faehrt = true
		hebel = 0
		dampf = 1.0
		v = 9.0
		besetzt(plaetze)
		main.build_all_near(zug.wagen_xf(0).origin)
		await get_tree().create_timer(3.0).timeout])
	sp.append(["bahn_seite", func():
		plaetze = {}
		besetzt(plaetze)
		s = 400.0
		faehrt = false
		warte = 9999.0
		v = 0.0
		dampf = 1.0
		zug.stellen(0.0)
		bild.call(T.lage(s, n), Vector3(-3.2, 0.6, -8.5), Vector3(0, 1.6, 0.0), -0.04)
		zug.rauch_an = true
		await get_tree().create_timer(3.0).timeout])
	sp.append(["bahn_zone10", func():
		s = float(T.halte(n)[1][0])
		main.day_time = 0.78
		bild.call(T.bahnhof(2), Vector3(-3.6, 0.6, -13.0), Vector3(0.6, 1.4, -4.0), -0.06)
		await get_tree().create_timer(3.0).timeout])


func ladung_setzen(k: int) -> void:
	daten().ladung = range(k).map(func(_x): return [5, 1.0])
