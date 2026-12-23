extends Node
## megawelt186 "Der Mega-Baum durchs ganze Spiel": sein Umriss steht von Anfang an im Norden (megafern.gd), seine Wurzeln reichen in
## die Zonen 2, 7, 12, 17 und 22 (herz.gd und Kinder), und nach jedem Kapitel rührt er sich: Grollen, Vögel, und ein Riesenblatt segelt
## ins Camp. Dort bleibt es liegen, aus den Blättern wird die Blatt-Laube.
## Host entscheidet. Stand: prog.mw {"a": Aufgaben der Wurzeln, "r": Regungen in dieser Runde, "bl": [Blätter im Camp, bleiben immer]},
## prog.herz [gefundene Kapitel 0 bis 4], prog.herz_wer {"0": Name}. Das Tor am Mega-Baum liest prog.herz (spaet_mega.gd).

const LP := preload("res://lagerplan.gd")
const GLB := "res://models/megawurzel.glb"
const ORT := "BlattLaube"
const KEYS := [202, 207, 212, 217, 222]
const WARTE := 26.0          # erst der Kapitel-Film und das Fest, dann rührt er sich
const FLUG := 15.0
const MULDE_R := 1.42        # Herzen rund um den Ableger

var main: Node
var d: Node
var headless := DisplayServer.get_name() == "headless"
var laube: Node3D
var pfosten: MeshInstance3D
var blaetter := {}           # Kapitel -> Modell
var herz_mi: Array = []      # Splitter am Ableger
var takt := 0.0
var warte := 0.0
var flug_t := -1.0
var flug_k := 0
var flug_n: MeshInstance3D
var flug_von := Vector3.ZERO
var flug_nach := Vector3.ZERO
var sig := ""
var last_ms := {}


# ---------------------------------------------------------------- Stand

## Host: zum Schreiben
func daten() -> Dictionary:
	if not main.prog.get("mw") is Dictionary:
		var n: int = main.funktionen.kapitel.rechnen()  # alter Spielstand: was schon geschafft ist, liegt einfach da
		main.prog["mw"] = {"a": {}, "r": n, "bl": range(n)}
	return main.prog.mw


## Gefundene Kapitel als ganze Zahlen (aus dem Spielstand kommen Kommazahlen)
func herzen() -> Array:
	return main.prog.get("herz", []).map(func(x): return int(x))


func blatt_liste() -> Array:
	if "--u109check" in OS.get_cmdline_user_args():
		return range(5)
	return main.prog.get("mw", {}).get("bl", []).map(func(x): return int(x))


## Steht er noch? "da", "stehen" (blüht) oder "faellen" (weg)
func baum_ist() -> String:
	if not main.won:
		return "da"
	return "stehen" if d.spaet.dinge[25].friedlich() else "faellen"


## Host (herz.gd): p hat den Splitter aus der Kammer geholt
func gefunden_von(k: int, p: int, geld: float) -> void:
	var h := herzen()
	if k in h:
		return
	h.append(k)
	h.sort()
	main.prog["herz"] = h
	var wer: Dictionary = main.prog.get("herz_wer", {})
	wer[str(k)] = main._pname(p)
	main.prog["herz_wer"] = wer
	main.money += geld
	main._send_team(0, "%s hat einen Herzsplitter geholt! +%s Geld" % [main._pname(p), main.fmt(geld)])
	fund_fx.rpc(k, h.size())


@rpc("authority", "call_local", "reliable")
func fund_fx(k: int, n: int) -> void:
	if headless:
		return
	main.show_banner(tr("HERZSPLITTER %d VON 5") % n, "Er gehört in das Tor am Mega-Baum." if n < 5 else "Das Herz ist ganz! Das Tor am Mega-Baum wartet auf euch.")
	main.play_fanfare()
	d.wald.ferne.regung()
	main.play_sfx("z_grollen", null, -8.0, 0.8)
	d.spaet.dinge[KEYS[k]].zeigen()


## Host, main.req_prestige: alles fängt wieder mit ihm an, nur die Blätter im Camp bleiben
func neue_runde() -> void:
	main.prog["herz"] = []
	main.prog["herz_wer"] = {}
	daten().a = {}
	daten().r = 0


# ---------------------------------------------------------------- Hacken an den Wurzeln (player.gd, id = Schlüssel * 100 + Teil)

func info(id: int) -> Dictionary:
	var g: Node = d.spaet.dinge.get(id / 100)
	var z: Dictionary = g.ziel_axt(id % 100) if g else {}
	if z.is_empty():
		return {}
	var sperre: String = z.get("sperre", "")
	return {"name": tr(z.name), "pos": z.pos, "r": z.r, "h": 3.0, "hp": ceilf((1.0 - float(z.get("teil", 0.0))) * 100.0), "max": 100.0, "alive": true,
		"locked": sperre != "", "msg": tr(sperre), "color": z.get("farbe", Color(0.45, 0.3, 0.4))}


@rpc("any_peer", "call_local", "reliable")
func req_hack(id: int, crit: bool) -> void:
	if not multiplayer.is_server() or not (id / 100) in KEYS or (id / 100) % 100 > int(main.unlocked_zone):
		return
	var s: int = main._sender()
	var p = main._player(s)
	var z := info(id)
	var jetzt := Time.get_ticks_msec()
	if p == null or z.is_empty() or z.locked or main._flat(p.global_position).distance_to(main._flat(z.pos)) > float(z.r) + 5.0 or jetzt - int(last_ms.get(s, -99999)) < main.tool_cd_fuer(s) * 700.0:
		return
	last_ms[s] = jetzt
	d.spaet.dinge[id / 100].hieb(s, id % 100, main.tool_cd_fuer(s) * (1.4 if crit else 1.0))


# ---------------------------------------------------------------- Regung nach jedem Kapitel

var pt := 0.0
var ps := 0
var pid := 0
func _probe(delta: float) -> void:
	pt += delta
	if pt < 1.0:
		return
	pt = 0.0
	ps += 1
	var a := OS.get_cmdline_user_args()
	if "--mwgast" in a:
		if ps % 5 == 0 or ps < 3:
			print("GAST %d herz=%s wer=%s mw=%s gesagt=%s loch=%s rinne=%s licht=%s traegt=%s" % [ps, herzen(), main.prog.get("herz_wer"), main.prog.get("mw"), "", d.spaet.dinge[212].loch, d.spaet.dinge[207].stellung, d.spaet.dinge[222].traegt, d.spaet.dinge[217].traegt])
		main.unlocked_zone = 25
		if ps == 12:
			main.local_player.global_position = d.spaet.dinge[202].welt(d.spaet.dinge[202].FUSS[1] + Vector3(0, 0.5, -1.5))
		if ps > 14 and ps < 40:
			req_hack.rpc_id(1, 20201, false)
		if ps == 45:
			var g: Node = d.spaet.dinge[202]
			main.local_player.global_position = g.welt(g.kammer_l * Vector3(0, 0.5, -1.6)) if g.node else g.mitte()
		if ps == 50:
			d.spaet.req.rpc_id(1, 202, "herz", 0)
		return
	if ps == 3:
		main.unlocked_zone = 25
		main.prog["herz"] = [3]
		main.prog["herz_wer"] = {"3": "Mia"}
		daten().bl = [0, 1]
		daten().r = 1
		pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--log-file", "/tmp/gast.log", "--", "--join=127.0.0.1", "--port=7000", "--name=Ben", "--mwgast"])
	if ps == 44:
		d.spaet.dinge[202].sofort_fertig()
	if ps == 75:
		print("HOST herz=%s wer=%s mw=%s" % [herzen(), main.prog.get("herz_wer"), main.prog.get("mw")])
		OS.kill(pid)
		print("GASTLOG\n" + FileAccess.get_file_as_string("/tmp/gast.log"))
		get_tree().quit()

func _process(delta: float) -> void:
	if main and main.in_game and main.local_player and not main.prog.is_empty() and ("--mwgast" in OS.get_cmdline_user_args() or "--mwhost" in OS.get_cmdline_user_args()):
		_probe(delta)
	if main == null or not main.in_game or main.prog.is_empty() or main.funktionen == null:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 1.0
		if multiplayer.is_server():
			_host_takt()
		_zeigen()
	if flug_t >= 0.0:
		_fliegen(delta)


func _host_takt() -> void:
	var da := daten()
	if main.funktionen.kapitel.rechnen() <= int(da.r) or main.film.an:
		warte = 0.0
		return
	warte += 1.0
	if warte < WARTE:
		return
	warte = 0.0
	ruehren()


## Host
func ruehren() -> void:
	var da := daten()
	var k := clampi(int(da.r), 0, 4)
	da.r = k + 1
	if not k in blatt_liste():
		da.bl.append(k)
	main._send_team(0, "Der Mega-Baum hat sich gerührt! Ein Riesenblatt segelt ins Camp." if k < 4 or baum_ist() != "faellen" else "Das letzte Blatt vom Mega-Baum segelt ins Camp.")
	regung.rpc(k)


@rpc("authority", "call_local", "reliable")
func regung(k: int) -> void:
	if headless or main.local_player == null:
		return
	main.play_sfx("z_grollen", null, 2.0, 0.6)
	if main.cfg.shake:
		main.local_player.shake(0.5)
	d.wald.ferne.regung()
	if flug_n:
		flug_n.queue_free()
	flug_k = k
	flug_n = _teil("Riesenblatt%d" % k, main)
	flug_n.extra_cull_margin = 20.0
	var p: Vector3 = main._flat(main.local_player.global_position)
	var hin: Vector3 = (main._flat(main.mega_pos()) - p).normalized()
	flug_von = p + hin * 95.0 + Vector3(0, 62, 0)
	flug_nach = laube_xf() * blatt_xf(k).origin
	if p.distance_to(flug_nach) > 130.0:  # weit weg: es zieht über dich hinweg zum Camp
		flug_nach = p + (main._flat(flug_nach) - p).normalized() * 160.0 + Vector3(0, 45, 0)
	flug_t = 0.0
	_zeigen()


func _fliegen(delta: float) -> void:
	flug_t += delta
	var t := clampf((flug_t - 2.0) / FLUG, 0.0, 1.0)
	var quer: Vector3 = main._flat(flug_nach - flug_von).cross(Vector3.UP).normalized()
	var aus := 1.0 - t
	var o := flug_von.lerp(flug_nach, smoothstep(0.0, 1.0, t)) + quer * sin(t * 13.0) * 9.0 * aus + Vector3(0, absf(cos(t * 13.0)) * 4.0 * aus, 0)
	var ziel: Basis = (laube_xf() * blatt_xf(flug_k)).basis
	flug_n.global_transform = Transform3D(Basis.from_euler(Vector3(cos(t * 13.0) * 0.55 * aus, 0, sin(t * 13.0 + 0.6) * 0.75 * aus)) * ziel * Basis(Vector3.UP, 5.0 * aus), o)
	if t < 1.0:
		return
	flug_t = -1.0
	flug_n.queue_free()
	flug_n = null
	_zeigen()
	if laube and main.local_player.global_position.distance_to(laube.global_position) < 90.0:
		main.chips(laube.global_position + Vector3(0, 1.5, 0), Color(0.5, 0.8, 0.3), 26)
		main.play_sfx("pop", laube.global_position, 0.0, 0.8)


# ---------------------------------------------------------------- Camp: Blatt-Laube und die Herzen am Ableger

func laube_xf() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, LP.dreh(ORT)), LP.ort(ORT))


## Das erste Blatt liegt am Boden, die nächsten vier werden das Dach (gleiche Zahlen in art/megawurzel.py)
func blatt_xf(k: int) -> Transform3D:
	if k == 0:
		return Transform3D(Basis(), Vector3(0, 0.05, 0))
	return Transform3D(Basis(), Vector3(0, 2.95, 0)) * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0, -1.4))


func _teil(nm: String, eltern: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, nm)
	mi.material_override = main.zonen.blick_stoff
	eltern.add_child(mi)
	return mi


## Modelle passend zum Stand
func _zeigen() -> void:
	if headless and not "--u109check" in OS.get_cmdline_user_args():
		return
	var bl := blatt_liste()
	var neu := str([bl, herzen(), flug_t >= 0.0, flug_k, main.funktionen.campmitte.baum != null])
	if neu == sig:
		return
	sig = neu
	if not bl.is_empty() and laube == null:
		_laube_bauen()
	if laube:
		laube.visible = not bl.is_empty()
		pfosten.visible = bl.size() >= 2
		for c in pfosten.find_children("*", "CollisionShape3D", true, false):
			c.disabled = not pfosten.visible
		for k in blaetter:
			blaetter[k].visible = k in bl and not (flug_t >= 0.0 and flug_k == k)
	var a: Node3D = main.funktionen.campmitte.baum
	if a == null:
		return
	if herz_mi.is_empty():
		for i in 5:
			var w := deg_to_rad(90.0 + 45.0 * i)  # hinten herum, vorn ist die Tafel
			var p := Vector3(sin(w), 0, -cos(w)) * MULDE_R + Vector3(0, 0.42, 0)
			_teil("HerzMulde", a).transform = Transform3D(Basis(Vector3.UP, -w), p)
			var s := _teil("Splitter%d" % i, a)
			s.transform = Transform3D(Basis(Vector3.UP, -w).scaled(Vector3.ONE * 0.62), p + Vector3(0, 0.3, 0))
			herz_mi.append(s)
	for i in 5:
		herz_mi[i].visible = i in herzen()


func _laube_bauen() -> void:
	laube = Node3D.new()
	laube.name = ORT
	main.add_child(laube)
	laube.global_transform = laube_xf()
	pfosten = _teil("Laube", laube)
	var sb := StaticBody3D.new()
	pfosten.add_child(sb)
	for b in [[Vector3(0.36, 2.7, 0.36), Vector3(1.8, 1.35, 1.7)], [Vector3(0.36, 2.7, 0.36), Vector3(-1.8, 1.35, 1.7)], [Vector3(0.36, 2.7, 0.36), Vector3(1.8, 1.35, -1.7)], [Vector3(0.36, 2.7, 0.36), Vector3(-1.8, 1.35, -1.7)]]:
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = b[0]
		c.position = b[1]
		sb.add_child(c)
	for k in 5:
		var m := _teil("Riesenblatt%d" % k, laube)
		m.transform = blatt_xf(k)
		m.visibility_range_end = 160.0
		blaetter[k] = m
	main.baustellen._wiese()


# ---------------------------------------------------------------- Was die Leute sagen, Opa, Notizbuch, Pfosten

## Camp-Leute (gerede.gd)
func saetze() -> Array:
	var n := herzen().size()
	match baum_ist():
		"faellen":
			return [tr("Im Norden ist jetzt nur noch Himmel. Ein bisschen fehlt er mir."), tr("Der Ableger da vorn wird mal genauso groß. Wetten?")]
		"stehen":
			return [tr("Er blüht! Ich schaue jeden Morgen nach Norden."), tr("Ihr habt ihn stehen lassen. Das vergesse ich euch nie.")]
	var out := []
	if n > 0:
		out.append(tr("%d von 5 Herzsplittern! Schau mal am Ableger, da leuchten sie.") % n)
	var k: int = main.funktionen.kapitel.fertig()
	out.append(tr("Der Baum da im Norden, war der gestern nicht kleiner?") if k > 0 else tr("Siehst du den Riesen im Norden? Nachts glimmt er."))
	if not blatt_liste().is_empty():
		out.append(tr("So ein Riesenblatt! Und das kam einfach vom Himmel."))
	return out


## Opa im Fenster "Kapitel"
func opa_satz() -> String:
	match baum_ist():
		"faellen":
			return "Da oben ist jetzt viel Himmel. Gieß den Ableger, ja? So fing er auch mal an."
		"stehen":
			return "Er blüht wieder. Das hat er zuletzt gemacht, als ich ein kleiner Junge war."
	return ["Siehst du ihn im Norden? Seine Wurzeln reichen bis zu uns. In einer steckt ein Stück von seinem Herzen, sagt man.",
		"Ein Splitter von seinem Herzen! Vier fehlen noch. Seine Wurzeln kommen alle paar Zonen aus der Erde.",
		"Zwei Splitter. Hast du gemerkt? Seit ihr sucht, glimmt er nachts heller.",
		"Drei Splitter! Mir fällt wieder ein, wie warm seine Rinde war.",
		"Nur noch einer. Er weiß genau, dass ihr kommt.",
		"Alle fünf! Tragt sie zum Tor an seinem Fuß. Dann macht er euch auf."][herzen().size()]


## [Zeile, gefunden, wer oder Hinweis] für das Notizbuch
func wurzel_zeile(k: int) -> Array:
	var g: Node = d.spaet.dinge[KEYS[k]]
	var zone: int = KEYS[k] % 100
	if k in herzen():
		return [d.spaet.DINGE[KEYS[k]][1], true, tr("Geholt von %s.") % str(main.prog.get("herz_wer", {}).get(str(k), "?"))]
	if zone > int(main.unlocked_zone):
		return ["Noch verborgen", false, tr("Irgendwo in Zone %d.") % zone]
	return [d.spaet.DINGE[KEYS[k]][1], false, tr("Zone %d.") % zone + " " + tr(g.aufgabe() if d.spaet.entdeckt(KEYS[k]) else "Such eine Riesenwurzel neben dem Weg.")]


## Opas Pfosten (opaspur.gd) kennt den Weg zur Wurzel derselben Zone
func vom_pfosten(i: int) -> void:
	if i in herzen() or headless:
		return
	main.funktionen.wegvogel.zeig(d.spaet.ort(KEYS[i]).p)
	main.notify_local("Hinten ist ein Pfeil eingeritzt: Dort liegt eine Riesenwurzel. Folge dem bunten Vogel!")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt: Dictionary = main.prog.duplicate(true)
	var zone: int = main.unlocked_zone
	var sieg: bool = main.won
	var wo: Vector3 = main.local_player.global_position
	main.won = false
	for e in [[1, 0], [6, 1], [25, 4]]:  # alter Spielstand: die Blätter liegen schon da, nichts wird nachgeholt
		main.unlocked_zone = e[0]
		main.prog.erase("mw")
		if int(daten().r) != main.funktionen.kapitel.rechnen() or blatt_liste().size() != int(daten().r) or int(daten().r) < e[1]:
			f.append("megawelt alter Stand Zone %d: %s" % [e[0], daten()])
	main.unlocked_zone = 1
	main.prog["mw"] = {"a": {}, "r": 0, "bl": []}
	_host_takt()
	if int(daten().r) != 0:
		f.append("megawelt rührt sich ohne Kapitel")
	main.unlocked_zone = 6
	for i in int(WARTE) + 1:
		_host_takt()
	for i in int(WARTE) + 1:
		_host_takt()
	if int(daten().r) != 1 or blatt_liste() != [0]:
		f.append("megawelt Regung %s" % daten())
	main.prog["mw"] = JSON.parse_string(JSON.stringify(daten()))  # speichern und laden
	main.prog["herz"] = JSON.parse_string("[0, 3]")
	if herzen() != [0, 3] or blatt_liste() != [0]:
		f.append("megawelt laden %s %s" % [herzen(), blatt_liste()])
	main.unlocked_zone = 25
	main.prog.herz = []
	daten().a = {}
	var g: Node = d.spaet.dinge[202]
	main.local_player.global_position = g.welt(g.FUSS[0] + Vector3(0, 0.5, -1.5))
	last_ms.clear()
	req_hack(20200, false)
	var t1: float = g.teil_ist(0)
	req_hack(20200, false)  # zu schnell
	if t1 <= 0.0 or g.teil_ist(0) != t1:
		f.append("megawelt hacken %s %s" % [t1, g.teil_ist(0)])
	main.local_player.global_position = g.mitte() + Vector3(60, 0, 0)
	last_ms.clear()
	req_hack(20200, false)
	req_hack(99999, false)
	req_hack(-5, false)
	if g.teil_ist(0) != t1:
		f.append("megawelt hacken von weitem")
	for k in 5:
		if wurzel_zeile(k).size() != 3 or d.spaet.dinge[KEYS[k]].kapitel() != k:
			f.append("megawelt Wurzel %d" % k)
		gefunden_von(k, 1, 0.0)
		gefunden_von(k, 1, 0.0)
		if opa_satz() == "" or saetze().any(func(x): return "%" in x):
			f.append("megawelt Sätze %d" % k)
	if herzen() != range(5):
		f.append("megawelt Herzen %s" % [herzen()])
	neue_runde()
	if not herzen().is_empty() or not daten().a.is_empty() or int(daten().r) != 0 or blatt_liste() != [0]:
		f.append("megawelt neue Runde %s" % daten())
	main.prog = alt
	main.unlocked_zone = zone
	main.won = sieg
	main.local_player.global_position = wo
	return f


## --megawelt (alles) oder --megawelt=horizont,wurzeln,camp,film
func posen() -> void:
	main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}  # sonst läuft ein Kapitel-Film ins Bild
	daten().r = 5
	var a := ""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--megawelt"):
			a = x.get_slice("=", 1) if "=" in x else "wurzeln,horizont,camp"
	if "wurzeln" in a:
		for k in KEYS:
			for b in d.spaet.dinge[k].bilder():
				main.shot_posen.append(["mw_%d%s" % [k, b[0]], d.spaet._bild.bind(k, b)])
	if "horizont" in a:
		for e in [["camp_tag", 1, 0.42, Vector3(2.5, 0, 250), "trocken"], ["camp_nacht", 1, 0.0, Vector3(2.5, 0, 250), "trocken"], ["camp_abend", 12, 0.74, Vector3(2.5, 0, 250), "trocken"], ["zone5", 5, 0.4, Vector3.ZERO, "trocken"],
				["zone12", 12, 0.45, Vector3.ZERO, "regen"], ["zone18", 18, 0.05, Vector3.ZERO, "trocken"], ["zone22", 22, 0.42, Vector3.ZERO, "trocken"]]:
			main.shot_posen.append(["mw_h_" + e[0], _horizont.bind(e)])
		for ab in [240.0, 175.0, 140.0, 100.0]:
			main.shot_posen.append(["mw_h_nah%d" % int(ab), _horizont.bind(["", 25, 0.42, main._flat(main.mega_pos()) + (main._flat(main.CENTER) - main._flat(main.mega_pos())).normalized() * ab, "trocken"])])
		main.shot_posen.append(["mw_h_regung", func():
			await _horizont(["", 16, 0.42, Vector3(2.5, 0, 250), "trocken"])
			regung(3)
			await get_tree().create_timer(5.0).timeout])
		main.shot_posen.append(["mw_h_blueht", func():
			main.prog["mf"] = {"s": 8, "e": "stehen"}
			main.won = true
			await _horizont(["", 25, 0.42, Vector3(2.5, 0, 250), "trocken"])])
	if "camp" in a:
		main.shot_posen.append(["mw_laube", _camp.bind(Vector3(-5.5, 0.2, -6.5), Vector3(0, 1.6, 0), true)])
		main.shot_posen.append(["mw_ableger", _camp.bind(Vector3(-2.4, 0.2, -4.2), Vector3(0, 1.0, 0), false)])
		main.shot_posen.append(["mw_notizbuch", func():
			main.funktionen.notizbuch.auf(5)
			await get_tree().create_timer(1.0).timeout])
		main.shot_posen.append(["mw_karte", func():
			main.open_overlay("")
			main.karte.zeigen(true)
			main.karte.zoom = 1.0
			await get_tree().create_timer(3.0).timeout
			main.karte.blatt.queue_redraw()])


func _horizont(e: Array) -> void:
	main.open_overlay("")
	main.unlocked_zone = e[1]
	main.day_time = e[2]
	main.world_event = ""
	d.klima.force = e[4]
	var p: Vector3 = e[3]
	if p == Vector3.ZERO:  # auf dem Waldweg nach Norden
		var q: float = lerpf(main.ZR[e[1] - 1], main.ZR[e[1]], 0.5)
		var best := -INF
		for k in main.TRAILS:
			var w: Vector3 = main._at_q(main.trail_angle(k, main._eucl_c(main._at_q(main.trail_angle(k, q), q))), q)
			if -w.z > best:
				best = -w.z
				p = main._flat(w)
	var hin: Vector3 = (main._flat(main.mega_pos()) - p).normalized()
	d.wald.ferne.stufe = d.wald.ferne.kapitel_stufe()
	main.meld.set_process(false)
	if main.meld.karte:
		main.meld.karte.visible = false
	main._pose(p + Vector3(0, 0.1, 0), p + hin * 40.0 + Vector3(0, 9.0, 0), 0.05)
	main.zonen.sofort(p)
	for k in 12:
		main.zonen.licht_ziel(10.0)
		await get_tree().process_frame
	var n: Node3D = d.wald.ferne.node
	print("FERNE %s da=%s sichtbar=%s wo=%s gr=%s" % [e[0], n != null, n != null and n.visible, n.global_position if n else p, n.global_basis.y.length() if n else 0.0])


func _camp(von: Vector3, auf_: Vector3, ist_laube: bool) -> void:
	main.open_overlay("")
	main.unlocked_zone = 18
	main.day_time = 0.42
	main.prog["herz"] = [0, 1, 2]
	main.prog["herz_wer"] = {"0": "Mia", "1": "Ben", "2": "Mia"}
	daten().bl = range(5)
	main.prog["spass169"] = {"da": ["notizbuch"], "t": 0.0}
	sig = ""
	_zeigen()
	var x: Transform3D = laube_xf() if ist_laube else main.funktionen.campmitte.baum.global_transform
	main._pose(x * von, x * auf_, 0.08)
	await get_tree().create_timer(1.0).timeout
