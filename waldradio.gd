extends "res://zielmodul.gd"
## Update 168 Radio Wald (ab Zone 3): Affe Kasimir macht die Nachrichten und erzählt, was ihr HEUTE wirklich falsch gemacht habt.
## Abends läuft die Sendung von selbst, wenn jemand in der Nähe ist, sonst mit [E]. Alle hören dieselbe.
## Zahlen: main.stats (heute minus Stand am Morgen) und kleine Patzer, die jeder Rechner selbst zählt und alle 20 Sekunden meldet:
## platt (Baum auf dem Kopf), sturz (tief gefallen), luft (in die Luft gehackt), leer ([E] ohne Ziel), steht (Minuten herumgestanden).
## Daten: main.prog.waldradio {tag, alt: {Name: {Zahl}}, pz: {Name: {Patzer: n}}, lief: Tag der letzten Abendsendung}

const FIGUREN := preload("res://figuren.gd")
const AB_ZONE := 3
const RINGE := [17.0, 20.0, 24.0, 28.0, 33.0, 38.0, 44.0, 50.0]
const AFFE := Vector3(0, 0.5, 0.55)
const ABEND := 0.72
const HOERT := 45.0
const PATZER := ["platt", "sturz", "luft", "leer", "steht"]
const STATS := ["hutklau", "getroffen", "teich", "schubser", "staub", "baeume", "laufen"]
const MELDE_S := 20.0
const STURZ_M := 7.0
const ZEILEN := 4
## [Zahl, von, bis, Satz mit Name und Zahl]. Oben steht das Peinlichste.
const NEWS := [
	["platt", 1, 999, "%s stand heute %d Mal genau da, wo der Baum hinfiel."],
	["hutklau", 1, 999, "Wir Affen haben %s heute %d Mal die Mütze geklaut. Sie sitzt sehr gut."],
	["getroffen", 1, 999, "%s hat heute %d Mal Obst mit dem Gesicht gefangen."],
	["sturz", 1, 999, "%s ist heute %d Mal tief gefallen. Es gibt auch Leitern."],
	["teich", 1, 999, "%s hat heute %d Mal einen Freund in den Teich geschubst. Die Enten sind empört."],
	["luft", 12, 9999, "%s hat heute %d Mal in die Luft gehackt. Der Luft geht es gut."],
	["leer", 8, 9999, "%s hat heute %d Mal nach etwas gegriffen, das gar nicht da war."],
	["steht", 3, 999, "%s stand heute %d Minuten nur herum. Ein Vogel wollte schon ein Nest bauen."],
	["schubser", 1, 999, "%s hat heute %d Mal jemanden geschubst. So etwas machen nicht mal wir."],
	["staub", 1, 999, "%s musste sich heute %d Mal das Sägemehl abschütteln."],
	["baeume", 2, 7, "%s hat heute nur %d Bäume gefällt. Der Wald sagt danke."],
	["baeume", 25, 99999, "%s hat heute %d Bäume gefällt und keinen einzigen vorher gefragt."],
	["laufen", 1500, 999999, "%s ist heute %d Meter gelaufen. Ich hätte die Liane genommen."]]
const FUELL := ["Heute hat niemand etwas falsch gemacht. Das ist sehr verdächtig.", "Verloren wurde: eine Banane. Wer sie findet, darf die Schale behalten.", "Der Wettermann ist im Urlaub. Schaut bitte selbst nach oben."]

var figur := {}
var lampe: MeshInstance3D
var lampe_an: StandardMaterial3D
var lampe_aus: StandardMaterial3D
var zeilen: Array = []       # läuft gerade
var zeile := 0
var rest := 0.0
var acc := 0.0
var melde_t := 0.0
var pz := {}                 # eigene Patzer, noch nicht gemeldet
var platt_war := false
var luft_war := 0.0
var hoch := -INF
var steh_ort := Vector3.INF
var steh_s := 0.0


func offen() -> bool:
	return fk.orte_alle or int(main.unlocked_zone) >= AB_ZONE or main.prog.get("fk_platz", {}).has("WaldRadio")


func bauen() -> void:
	PLATZ = AABB(Vector3(-1.75, 0.1, -0.75), Vector3(3.5, 3.2, 1.9))
	node = Node3D.new()
	node.name = "WaldRadio"
	main.add_child(node)
	fk.teil(node, "campdeko", "Kisten", Vector3(0, 0, -0.1), PI)
	fk.teil(node, "band2", "Kiste", Vector3(AFFE.x, 0, AFFE.z))
	fk.teil(node, "campleben159", "Trichter", Vector3(1.2, 0, 0.3))
	fk.teil(node, "band2", "Mikro", Vector3(-0.66, 0, 0.62))
	fk.rolle(node, 0.05, 3.0, Vector3(-1.3, 1.5, 0.5), Color(0.45, 0.3, 0.17))
	for i in 3:
		fk.kiste(node, Vector3(1.0 - i * 0.28, 0.05, 0.05), Vector3(-1.3, 2.2 + i * 0.32, 0.5), Color(0.72, 0.74, 0.78))
	fk.kiste(node, Vector3(1.7, 0.42, 0.07), Vector3(0, 0.62, -0.58), Color(0.5, 0.32, 0.17))
	fk.schild(node, "RADIO WALD", Vector3(0, 0.62, -0.63), 52, Color(1, 0.9, 0.6))
	lampe_an = StandardMaterial3D.new()
	lampe_an.albedo_color = Color(1.0, 0.25, 0.15)
	lampe_an.emission_enabled = true
	lampe_an.emission = Color(1.0, 0.2, 0.1)
	lampe_an.emission_energy_multiplier = 2.5
	lampe_aus = main._mat(Color(0.35, 0.1, 0.08))
	lampe = fk.rolle(node, 0.11, 0.2, Vector3(-1.3, 3.1, 0.5), Color.RED)
	lampe.material_override = lampe_aus
	fk.kollision(node, [[Vector3(1.7, 1.0, 0.9), Vector3(0, 0.5, -0.1)], [Vector3(0.8, 1.7, 0.8), Vector3(1.2, 0.85, 0.3)], [Vector3(0.2, 3.0, 0.2), Vector3(-1.3, 1.5, 0.5)]])
	if not headless:
		figur = FIGUREN.bauen(main, node, "affe", AFFE, 0.0)
		figur.n.name = "Kasimir"
		for x in [-0.36, 0.36]:  # Kopfhörer
			fk.rolle(figur.kopf, 0.13, 0.09, Vector3(x, 0.24, 0), Color(0.75, 0.16, 0.12), 8, Vector3(0, 0, PI / 2))
		fk.kiste(figur.kopf, Vector3(0.7, 0.05, 0.07), Vector3(0, 0.55, 0), Color(0.16, 0.14, 0.14))
		for x in [-0.36, 0.36]:
			fk.kiste(figur.kopf, Vector3(0.05, 0.3, 0.07), Vector3(x, 0.4, 0), Color(0.16, 0.14, 0.14))
	fk.verstecken(self)


# ---------------------------------------------------------------- Host

func tag() -> int:
	return int(main.draussen.klima.tage())


func _stand_alle() -> Dictionary:
	var z := {}
	for nm in main.stats:
		if not str(nm).begins_with("_"):
			z[nm] = {}
			for k in STATS:
				z[nm][k] = int(main.stats[nm].get(k, 0))
	return z


func _host() -> void:
	var __a := Time.get_ticks_usec()
	_x__host()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  waldradio._host"] = int(main.mt_log.get("  waldradio._host", 0)) + __k


func _x__host() -> void:
	var d := daten("waldradio")
	if int(d.get("tag", -1)) != tag() or not d.get("alt") is Dictionary or not d.get("pz") is Dictionary:
		d["tag"] = tag()
		d["alt"] = _stand_alle()
		d["pz"] = {}
	if node.visible and zeilen.is_empty() and main.day_time > ABEND and main.day_time < 0.9 and int(d.get("lief", -1)) != tag() and _zuhoerer():
		d["lief"] = tag()
		sendung.rpc(nachrichten(heute()))
		fk.radiospur.gehoert()


func _zuhoerer() -> bool:
	return main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(main._flat(node.global_position)) < HOERT)


## Host: was jeder heute gemacht hat {Name: {Zahl: n}}
func heute() -> Dictionary:
	var d := daten("waldradio")
	var out := _stand_alle()
	for nm in out:
		var alt: Dictionary = d.get("alt", {}).get(nm, {})
		for k in STATS:
			out[nm][k] = int(out[nm][k]) - int(alt.get(k, 0))
		out[nm].merge(d.get("pz", {}).get(nm, {}), true)
	return out


## Die Sendung: Begrüßung, die peinlichsten echten Sachen (jede Art einmal, reihum über alle Spieler), Schluss
func nachrichten(z: Dictionary) -> Array:
	var out := ["Hier ist Radio Wald! Ich bin Kasimir, und das habt ihr heute falsch gemacht."]
	var dran := {}
	for runde in 3:
		for e in NEWS:
			var best := ""
			for nm in z:
				var n := int(z[nm].get(e[0], 0))
				if n >= int(e[1]) and n <= int(e[2]) and int(dran.get(nm, 0)) <= runde and (best == "" or n > int(z[best].get(e[0], 0))):
					best = nm
			var satz: String = e[3] % [best, int(z[best].get(e[0], 0))] if best != "" else ""
			if satz == "" or satz in out or out.any(func(s): return s.ends_with(e[3].get_slice("%d", 1))) or out.size() > ZEILEN:
				continue
			dran[best] = int(dran.get(best, 0)) + 1
			out.append(satz)
	if out.size() == 1:
		out.append(FUELL[0])
	if out.size() < 3:
		out.append(FUELL[1 + tag() % 2])
	if fk.get("tagesding"):
		out.append_array(fk.tagesding.radio())
	if fk.get("radiospur"):
		out.append_array(fk.radiospur.radio())  # Runde 196
	out.append("Das war Radio Wald. Bleibt auf dem Ast!")
	return out


@rpc("any_peer", "call_local", "reliable")
func req_hoeren() -> void:
	if multiplayer.is_server() and node.visible and zeilen.is_empty() and fk.steht_bei(main._sender(), node, 8.0):
		sendung.rpc(nachrichten(heute()))
		fk.radiospur.gehoert()


@rpc("any_peer", "call_local", "reliable")
func req_patzer(d: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if main._player(s) == null:
		return
	var alle: Dictionary = daten("waldradio").get("pz", {})
	var m: Dictionary = alle.get(main._pname(s), {})
	for k in PATZER:
		if typeof(d.get(k)) == TYPE_INT:
			m[k] = int(m.get(k, 0)) + clampi(d[k], 0, 60)
	alle[main._pname(s)] = m
	main.prog.waldradio["pz"] = alle


## Host: wer dazukommt, hört die laufende Sendung ab dem nächsten Satz mit
func fuer_neue(id: int) -> void:
	if not zeilen.is_empty():
		sendung.rpc_id(id, zeilen, zeile, rest)


@rpc("authority", "call_local", "reliable")
func sendung(l: Array, ab := 0, r := 1.6) -> void:
	zeilen = l
	zeile = ab
	rest = r
	if not headless:
		lampe.material_override = lampe_an
	if not headless and node.visible and ab == 0:
		for i in 3:
			get_tree().create_timer(0.22 * i).timeout.connect(func(): main.play_sfx("spieluhr", node.global_position + Vector3(0, 1.5, 0), 0.0, [1.0, 1.26, 1.5][i]))


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if node == null or main == null or not main.in_game or main.prog.is_empty():
		return
	if offen():
		fk.setzen(self, 16.9)
	acc += delta
	if acc >= 0.5:
		acc = 0.0
		if multiplayer.is_server():
			_host()
	if not zeilen.is_empty():
		_weiter(delta)
	if headless:
		return
	_zaehlen(delta)
	if node.visible and fk.nah(node, 40.0):
		_bewegen()


func _weiter(delta: float) -> void:
	rest -= delta
	if rest > 0.0:
		return
	if zeile >= zeilen.size():
		zeilen = []
		lampe.material_override = lampe_aus
		return
	var t: String = tr(zeilen[zeile])
	rest = 2.4 + t.length() * 0.055
	zeile += 1
	if not headless and node.visible and fk.nah(node, HOERT):
		fk.gerede.sagt(figur.n, t, rest - 0.3, 2.1)


func _bewegen() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var an := not zeilen.is_empty()
	figur.k.position.y = absf(sin(t * 5.0)) * 0.04 if an else 0.0
	figur.k.scale.y = 1.0 + sin(t * 2.0) * 0.015
	figur.kopf.rotation = Vector3(sin(t * 7.0) * 0.06, sin(t * 1.3) * 0.3, 0) if an else Vector3(0.1, sin(t * 0.5) * 0.5, 0)
	figur.arm_r.rotation.x = 1.5 + sin(t * 4.0) * 0.5 if an else 0.9
	figur.arm_l.rotation.x = 1.0 + sin(t * 3.1 + 1.0) * 0.25 if an else 0.9
	if an:
		lampe.visible = fmod(t, 1.0) < 0.75
	else:
		lampe.visible = true


## Eigene Patzer (jeder Rechner für sich)
func _zaehlen(delta: float) -> void:
	var __a := Time.get_ticks_usec()
	_x__zaehlen(delta)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  waldradio._zaehlen"] = int(main.mt_log.get("  waldradio._zaehlen", 0)) + __k


func _x__zaehlen(delta: float) -> void:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	if lp.squash_t > 0.0 and not platt_war:
		_patzer("platt")
	platt_war = lp.squash_t > 0.0
	if lp.luft_t > luft_war + 0.05:
		_patzer("luft")
	luft_war = lp.luft_t
	if lp.is_on_floor() or lp.gliding or lp.riding:
		if lp.is_on_floor() and hoch - lp.global_position.y > STURZ_M and hoch - lp.global_position.y < 60.0:
			_patzer("sturz")
		hoch = lp.global_position.y
	else:
		hoch = maxf(hoch, lp.global_position.y)
	if steh_ort == Vector3.INF or steh_ort.distance_squared_to(lp.global_position) > 2.0 or main.overlay_kind != "" or Input.is_action_pressed("chop"):
		steh_ort = lp.global_position
		steh_s = 0.0
	steh_s += delta
	if steh_s > 60.0:
		steh_s = 0.0
		_patzer("steht")
	melde_t += delta
	if melde_t > MELDE_S and not pz.is_empty():
		melde_t = 0.0
		req_patzer.rpc_id(1, pz)
		pz = {}


func _patzer(k: String) -> void:
	pz[k] = int(pz.get(k, 0)) + 1


func _input(event: InputEvent) -> void:
	if not headless and main and main.in_game and event.is_action_pressed("interact") and not event.is_echo() and main.overlay_kind == "" and main.interact.ziel.is_empty():
		_patzer("leer")


func target(_pos: Vector3) -> Array:
	if node == null or not node.visible or not fk.nah(node, 7.0):
		return []
	return ["radio"] if fk.schaut(node.to_global(AFFE + Vector3(0, 0.6, -0.3)), 5.5, 0.86) else []


func prompt(_t: Array) -> String:
	return "[E] Nachrichten von heute hören" if zeilen.is_empty() else "Kasimir spricht gerade"


func use(_t: Array) -> void:
	if zeilen.is_empty():
		req_hoeren.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var l := nachrichten({"Anna": {"platt": 3, "luft": 20, "baeume": 4}, "Ben": {"hutklau": 2, "getroffen": 1}, "Cem": {}})
	if not l.any(func(s): return "Anna stand heute 3 Mal" in s) or not l.any(func(s): return "Ben" in s) or l.any(func(s): return "Cem" in s or "%" in s) or l.size() > ZEILEN + 3:
		f.append("radio %s" % str(l))
	if not FUELL[0] in nachrichten({"Cem": {}}):
		f.append("radio leer")
	var alt = main.prog.get("waldradio")
	main.prog["waldradio"] = {"tag": tag(), "alt": _stand_alle(), "pz": {}}
	main._stat(1, "hutklau", 2)
	req_patzer({"platt": 2, "luft": 9999, "quatsch": 5, "leer": "x"})
	var h: Dictionary = heute().get(main._pname(1), {})
	if int(h.get("hutklau", 0)) != 2 or int(h.get("platt", 0)) != 2 or int(h.get("luft", 0)) != 60 or h.has("quatsch") or h.has("leer"):
		f.append("radio heute %s" % str(h))
	main._stat(1, "hutklau", -2)
	if alt == null:
		main.prog.erase("waldradio")
	else:
		main.prog["waldradio"] = alt
	return f


func posen() -> void:
	main.shot_posen.append(["waldradio", func():
		main.day_time = 0.45
		node.position = Vector3.ZERO
		node.visible = false
		fk.platz(node, PLATZ, RINGE, true, Vector3.INF, true)
		node.visible = true
		main._pose(node.to_global(Vector3(0.8, 0.1, -4.2)), node.to_global(Vector3(0, 1.4, 0)), 0.0)
		sendung(nachrichten({"Anna": {"platt": 3, "luft": 20}, "Ben": {"hutklau": 2}}))
		zeile = 1
		rest = 0.0
		await get_tree().create_timer(0.6).timeout])
