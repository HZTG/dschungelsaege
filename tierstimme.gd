extends "res://zielmodul.gd"
## Runde 215: jedes Tier kann einen Namen bekommen, und man kann ihm etwas vorsprechen. Ab und zu sagt es das dann mit seiner eigenen Stimme nach.
## Erst [E] wie immer (streicheln, Meldung machen ...), danach steht kurz "Namen geben oder etwas vorsprechen" da. So braucht es keine neue Taste.
## Aufnehmen geht nur, solange der Knopf im Fenster gehalten wird (mikro.gd). Die Tierstimme rechnet tierfilter.gd.
## Daten: main.prog.tiername {Tier: Name}, main.prog.tierton {Tier: [[Kennwort der Aufnahme, wer]]}. Die Aufnahmen liegen als user://tierstimmen/<Kennwort>.ima
## auf jedem Gerät, das sie gehört hat, nicht im Spielstand. Wer eine nicht hat, fragt den Host danach, der schickt sie in kleinen Stücken.

const F := preload("res://tierfilter.gd")
const ORDNER := "user://tierstimmen/"
const JE_TIER := 3
const JE_WELT := 30           # mal höchstens 22 kB
const JE_GERAET := 200
const NAME_L := 14
const NAH := 5.5              # so nah steht der Name über dem Tier
const HOER := 14.0            # nur in der Nähe von Spielern spricht ein Tier nach
const PAUSE := [22.0, 55.0]
const STUECK := 4096
const STUECK_S := 0.12
const ANGEBOT := [700, 9000]  # ms nach [E]: von, bis
## [Kennung im Hinweis, Tier]: welches [E] war das?
const CAMP := {"gans": "Gans Gerda", "moosi": "Moosi", "tapir": "Tupfi"}
const DORF := {"mama": "Mama Mimi", "hacki": "Hacki", "balduin": "Balduin", "hinz": "Hinz", "kunz": "Kunz"}
const HOF := {"strauss": "vogel", "troedel": "kroete", "pingu": "papagei", "schnabi": "huhn", "kueken": "vogel", "kapi": "kapi"}

var mikro: Node
var angebot := {}             # {id, ms}
var offen_id := ""            # dieses Tier steht im Fenster
var eingabe := ""
var haelt := false
var neu := PackedByteArray()  # gerade aufgenommen, noch nicht behalten
var meldung := ""
var schilder: Array = []
var nah_t := 0.0
var alle: Array = []          # Tiere, zuletzt gesammelt
var zeichen: CanvasLayer
var zeichen_text: Label
var zeichen_pegel: ProgressBar
var laut_vor := 0.0
# Abspielen
var gebacken := {}            # "Kennwort|Art" -> stimme()
var spricht := {}             # {e, pl, t, s: stimme, basis}
var warte := {}               # läuft gerade im Neben-Faden {aufgabe, key, id}
# Netz
var fragen := {}              # Kennwort -> wann zuletzt gefragt (ms), bei allen
var empfang := {}             # Kennwort -> {b, gross}
var laeufe := {}              # Host: Peer -> {id, h, gross, b, ms}
var post: Array = []          # [Peer, Kennwort, Nummer]
var post_t := 0.0
var such_t := 0.0
var red_t := 30.0             # Host: wann das nächste Tier etwas sagt
var letzte := ""


func bauen() -> void:
	mikro = preload("res://mikro.gd").new()
	add_child(mikro)
	mikro.erlaubt.connect(func(ja: bool):
		meldung = tr("Danke! Halte den Knopf jetzt gedrückt und sprich.") if ja else tr("Das Mikrofon ist nicht erlaubt. Du kannst es in den Handy-Einstellungen bei dieser App erlauben. Steht es dort nicht, brauchst du die neue App-Datei.")
		_neu_zeichnen())
	DirAccess.make_dir_recursive_absolute(ORDNER)
	_aufraeumen()


## Zu viele alte Aufnahmen auf dem Gerät: die ältesten gehen
func _aufraeumen() -> void:
	var da := Array(DirAccess.get_files_at(ORDNER))
	if da.size() <= JE_GERAET:
		return
	da.sort_custom(func(a, b): return FileAccess.get_modified_time(ORDNER + a) < FileAccess.get_modified_time(ORDNER + b))
	for x in da.slice(0, da.size() - JE_GERAET):
		DirAccess.remove_absolute(ORDNER + x)


# ---------------------------------------------------------------- Welche Tiere gibt es?

func _dazu(id: String, n, h: float, art: String, std: String, kopf_ = null, unter = null) -> void:
	if n is Node3D and is_instance_valid(n) and n.is_inside_tree():
		alle.append({"id": id, "n": n, "h": h, "art": art, "std": std, "kopf": kopf_, "unter": unter})


func offen() -> bool:   # der Tipp gilt immer
	return true


## Alle Tiere, denen man einen Namen geben kann. Module mit tier_liste() melden ihre eigenen: [[Kennung, Knoten, Höhe, Stimme, Name, Kopf, Unterkiefer], ...]
func sammeln() -> Array:
	alle = []
	var ti: Node = main.tiere
	if ti:
		var begl: Dictionary = main.prog.get("begl", {})
		for wer in ti.comps:
			var c: Dictionary = ti.comps[wer]
			var a := str(c.art)
			_dazu("b_" + wer, c.node, 1.1, a, str(begl.get(wer, {}).get("n", "")), c.mesh.get("kopf") if a == "kapi" else null)
		_dazu("pfau", ti.pfau, 1.9, "papagei", "Pfau")
		_dazu("eule", ti.eule_cam, 1.2, "eule", "Eule")
		for i in ti.frogs.size():
			_dazu("frosch%d" % i, ti.frogs[i].node, 0.8, "frosch", "Frosch")
	for c in main.cats:
		_dazu("k_" + str(c.name), c.node, 0.9, "katze", str(c.name))
	for art in fk.tierhof.figuren:
		var n = fk.tierhof.figuren[art].n
		if is_instance_valid(n):
			_dazu("h_" + art, n, {"strauss": 2.5, "kueken": 1.8, "troedel": 1.4}.get(n.art, 1.2), HOF.get(n.art, "vogel"), str(fk.tierhof.TIER[art][0]) if fk.tierhof.TIER.has(art) else "Baby", n.kopf)
	for i in fk.kapistall.kapis.size():
		_dazu("kapi%d" % i, fk.kapistall.kapis[i].n, 1.5, "kapi", "Kapi", fk.kapistall.kapis[i].k.kopf)
	var ct: Node = fk.camptiere
	for x in [["gans", ct.gans, 1.6, "huhn"], ["moosi", ct.moosi, 2.2, "kroete"], ["tapir", ct.tapir, 1.3, "schwein"]]:
		if not x[1].is_empty() and not (x[0] == "tapir" and ct.tapir_wartet()):
			_dazu(x[0], x[1].n, x[2], x[3], CAMP[x[0]], x[1].get("kopf"))
	for x in [["quer", fk.campkatze, 0.8, "katze", "Fräulein Quer"], ["chef", fk.huhnchef, 1.3, "huhn", "Vorarbeiter"]]:
		if not x[1].w.is_empty():
			_dazu(x[0], x[1].w.n, x[2], x[3], x[4], x[1].w.get("kopf"))
	for k in DORF:
		if fk.affendorf.figur.has(k):
			_dazu("dorf_" + k, fk.affendorf.figur[k].f.n, 1.75, "affe", DORF[k], fk.affendorf.figur[k].f.kopf)
	for art in fk.wildtiere.b:
		var e: Dictionary = fk.wildtiere.b[art]
		_dazu("wild_" + art, e.n, 1.35, {"tukan": "papagei", "otter": "waschbaer"}.get(art, "schwein"), {"tukan": "Tukan", "otter": "Otter", "guertel": "Gürteltier"}[art], e.f.get("kopf"), e.f.get("unter"))
	for m in fk.module:
		if m.has_method("tier_liste"):
			for x in m.tier_liste():
				_dazu(x[0], x[1], x[2], x[3], x[4], x[5] if x.size() > 5 else null, x[6] if x.size() > 6 else null)
	return alle


func eintrag(id: String) -> Dictionary:
	for e in alle:
		if e.id == id and is_instance_valid(e.n):
			return e
	return {}


## Zu welchem Tier gehört dieses [E]? "" = zu keinem
func id_von(t: Array) -> String:
	match str(t[0]):
		"katze":
			return "k_" + str(t[1].name) if t[1] is Dictionary else ""
		"tier":
			return {"streicheln": "b_" + fk.ich(), "pfau": "pfau", "eule": "eule", "frosch": "frosch%d" % (int(t[2]) if t.size() > 2 else 0)}.get(str(t[1]), "")
		"fk":
			var m := fk.get_node_or_null(NodePath(str(t[1])))
			var k := str(t[2]) if t.size() > 2 else ""
			if m == null or m == self:
				return ""
			if m.has_method("tier_von"):
				return m.tier_von(t.slice(2))
			match str(m.get_meta("wo", "")):
				"tierhof":
					return "h_" + str(t[3]) if k == "tier" and not (str(t[3]) in fk.tierhof.REIT and fk.tierhof.gross(str(t[3]))) else ""
				"camptiere":
					return k if k in CAMP and not (k == "tapir" and fk.camptiere.tapir_wartet()) else ""
				"campkatze":
					return "quer"
				"huhnchef":
					return "chef"
				"affendorf":
					return "dorf_" + str(t[3]) if k == "reden" else ""
				"wildtiere":
					return "wild_" + k
				"kapistall":
					return fk.kapistall.angesehen() if k == "kapi" and main.kapi_lvl() >= main.KAPI_MAX else ""
	return ""


func name_von(e: Dictionary) -> String:
	var n: String = str(main.prog.get("tiername", {}).get(e.id, "")).left(NAME_L)
	return n if n != "" else tr(str(e.std))


## Hinweise nennen das Tier beim neuen Namen
func umnennen(t: Array, text: String) -> String:
	var id := id_von(t) if not t.is_empty() and t[0] in ["fk", "katze", "tier"] else ""
	var nm := str(main.prog.get("tiername", {}).get(id, "")).left(NAME_L)
	var e := eintrag(id) if nm != "" else {}
	if e.is_empty():
		return text
	var alt := tr(str(e.std))
	return text.replace(alt, nm).replace(alt.get_slice(" ", alt.get_slice_count(" ") - 1), nm)


# ---------------------------------------------------------------- [E]

## main._interact: das hat der Spieler gerade benutzt
func benutzt(t: Array) -> void:
	var id := id_von(t)
	if id != "":
		angebot = {"id": id, "ms": Time.get_ticks_msec()}


## interact.gd fragt zuerst hier: steht man noch vor dem Tier, das man eben gestreichelt hat?
func dran() -> Array:
	if angebot.is_empty():
		return []
	var ms := Time.get_ticks_msec() - int(angebot.ms)
	if ms > ANGEBOT[1]:
		angebot = {}
		return []
	var e := eintrag(angebot.id)
	return ["fk", name, angebot.id] if ms > ANGEBOT[0] and not e.is_empty() and e.n.is_visible_in_tree() and fk.schaut(e.n.global_position + Vector3(0, e.h * 0.5, 0), 5.0 + e.h, 0.7) else []


func prompt(t: Array) -> String:
	var e := eintrag(str(t[0]))
	return "" if e.is_empty() else tr("[E] %s einen Namen geben oder etwas vorsprechen") % name_von(e)


func use(t: Array) -> void:
	angebot = {}
	fenster_fuer(str(t[0]))


func fenster_fuer(id: String) -> void:
	var e := eintrag(id)
	if e.is_empty():
		return
	offen_id = id
	eingabe = name_von(e)
	neu = PackedByteArray()
	meldung = ""
	fk.oeffnen(self, e.n.global_position)


# ---------------------------------------------------------------- Fenster

func toene(id: String) -> Array:
	return main.prog.get("tierton", {}).get(id, [])


func stumm(wer: String) -> bool:
	return wer != fk.ich() and wer in main.cfg.tier_stumm


func fill() -> void:
	var e := eintrag(offen_id)
	var gs: Node = main.guistil
	var body: Node = main.overlay_body
	if e.is_empty():
		kopf(tr("DEIN TIER"), "")
		gs.absatz(body, tr("Das Tier ist weitergelaufen. Such es noch einmal."))
		return
	kopf(name_von(e).to_upper(), "")
	var b: VBoxContainer = gs.blatt(body)
	gs._label(b, tr("Wie soll es heißen?"), 20, gs.INK, true)
	var r: HBoxContainer = main._row(b)
	var le := textfeld(r, tr("Name"), eingabe, NAME_L, func(s: String): eingabe = s)
	le.text_submitted.connect(func(_s): _taufen())
	main._btn(r, tr("Merken"), true, _taufen)
	b = gs.blatt(body)
	gs._label(b, tr("Etwas vorsprechen"), 20, gs.INK, true)
	gs.absatz(b, tr("Halte den Knopf gedrückt und sprich, höchstens vier Sekunden. Das Mikrofon ist nur an, solange du hältst. Deine Mitspieler hören es auch."))
	var voll: bool = toene(offen_id).size() >= JE_TIER
	var h: Button = main._btn(b, tr("Halten und sprechen") if neu.is_empty() else tr("Noch einmal: halten und sprechen"), not voll, func(): pass)
	h.name = "Halten"
	h.custom_minimum_size = Vector2(0, 74)
	h.button_down.connect(_druck)
	if voll:
		meldung = tr("%s kann sich nur drei Sätze merken. Lösche erst einen.") % name_von(e)
	if meldung != "":
		gs.absatz(b, "[b]%s[/b]" % gs.roh(meldung))
	if not neu.is_empty():
		var r2: HBoxContainer = main._row(b)
		main._btn(r2, tr("Anhören"), true, func(): sprich(offen_id, "", neu))
		main._btn(r2, tr("Behalten"), true, _behalten)
		main._btn(r2, tr("Weg damit"), true, func():
			neu = PackedByteArray()
			meldung = ""
			main._fill_overlay())
	var da := toene(offen_id)
	for i in da.size():
		var wer: String = str(da[i][1]).left(20)
		var k: String = da[i][0]
		var meins: bool = wer == fk.ich()
		var kn := [[tr("Anhören"), true, func(): sprich(offen_id, k, PackedByteArray(), true)]]
		if meins or multiplayer.is_server():
			kn.append([tr("Löschen"), true, func(): req_weg.rpc_id(1, offen_id, k)])
		if not meins:
			kn.append([tr("Wieder hören") if stumm(wer) else tr("Für mich stumm"), true, _stumm.bind(wer)])
		gs.kachel(body, "", Color.WHITE, tr("Satz %d von %s") % [i + 1, gs.roh(wer)], tr("Für dich stumm: alles, was %s vorspricht.") % gs.roh(wer) if stumm(wer) else "", kn)


func _stumm(wer: String) -> void:
	var l: Array = main.cfg.tier_stumm.duplicate()
	if wer in l:
		l.erase(wer)
	else:
		l.append(wer)
	main._set_cfg("tier_stumm", l)
	main._fill_overlay()


func _taufen() -> void:
	req_name.rpc_id(1, offen_id, eingabe)
	main.play_sfx("herz", null, -4.0)


func _neu_zeichnen() -> void:
	if main.overlay_kind == "fk_" + str(name):
		main._fill_overlay()


# ---------------------------------------------------------------- Aufnehmen

func _druck() -> void:
	if haelt:
		return
	meldung = ""
	if not mikro.frage():
		meldung = tr("Dein Handy fragt gerade, ob das Spiel das Mikrofon benutzen darf.")
		_neu_zeichnen.call_deferred()
		return
	if not spricht.is_empty():
		_still()
	if not mikro.auf():
		meldung = tr(mikro.fehler)
		_neu_zeichnen.call_deferred()
		return
	haelt = true
	laut_vor = AudioServer.get_bus_volume_db(0)
	AudioServer.set_bus_volume_db(0, laut_vor - 30.0)   # sonst nimmt man das Spiel mit auf
	_zeichen(true)


func _gehalten() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("ui_accept")


func _halten() -> void:
	if not haelt:
		return
	zeichen_pegel.value = mikro.pegel * 100.0
	zeichen_text.text = tr("MIKROFON AN  ·  noch %.1f s") % maxf(0.0, F.MAX_S - mikro.zeit)
	if mikro.an and _gehalten() and not mikro.voll() and main.overlay_kind == "fk_" + str(name):
		return
	_loslassen()


func _loslassen() -> void:
	haelt = false
	var kurz: bool = mikro.zeit < 0.35
	var w: PackedFloat32Array = mikro.zu()
	AudioServer.set_bus_volume_db(0, laut_vor)
	_zeichen(false)
	if main.overlay_kind != "fk_" + str(name):
		return
	if not w.is_empty():
		neu = F.packen(w)
		meldung = tr("Aufgenommen! Hör es dir an.")
		sprich(offen_id, "", neu)
	elif mikro.fehler != "":
		meldung = tr(mikro.fehler)
	else:
		meldung = tr("Halte den Knopf, solange du sprichst.") if kurz else tr("Da war nichts zu hören. Sprich etwas lauter oder näher am Mikrofon.")
	_neu_zeichnen.call_deferred()


## Rotes Schild ganz oben, solange das Mikrofon an ist
func _zeichen(an: bool) -> void:
	if zeichen == null:
		zeichen = CanvasLayer.new()
		zeichen.layer = 120
		add_child(zeichen)
		var k := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.82, 0.12, 0.1)
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(4)
		sb.border_color = Color.WHITE
		sb.set_content_margin_all(14)
		k.add_theme_stylebox_override("panel", sb)
		k.set_anchors_preset(Control.PRESET_CENTER_TOP)
		k.grow_horizontal = Control.GROW_DIRECTION_BOTH
		k.offset_top = 28.0
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		zeichen.add_child(k)
		var v := VBoxContainer.new()
		k.add_child(v)
		zeichen_text = main.guistil._label(v, "", 26, Color.WHITE, true)
		zeichen_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		zeichen_pegel = ProgressBar.new()
		zeichen_pegel.custom_minimum_size = Vector2(330, 18)
		zeichen_pegel.show_percentage = false
		v.add_child(zeichen_pegel)
	zeichen.visible = an


func _behalten() -> void:
	if neu.is_empty():
		return
	var h := kennwort(neu)
	_schreiben(h, neu)
	_schicken(offen_id, h, neu)
	neu = PackedByteArray()
	meldung = tr("Gemerkt! Bleib in der Nähe, dann sagt es das bald nach.")
	main._fill_overlay()


# ---------------------------------------------------------------- Dateien

static func kennwort(b: PackedByteArray) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(b)
	return c.finish().hex_encode().left(24)


## Kennwörter kommen auch aus fremden Welten: nur 24 Zeichen 0-9a-f werden zu einem Dateinamen
static func echt(h) -> bool:
	return h is String and h.length() == 24 and h.is_valid_hex_number() and not h[0] in "+-"


func _da(h: String) -> bool:
	return echt(h) and FileAccess.file_exists(ORDNER + h + ".ima")


func _schreiben(h: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(ORDNER + h + ".ima", FileAccess.WRITE)
	if f:
		f.store_buffer(b)


func _lesen(h: String) -> PackedByteArray:
	var b := FileAccess.get_file_as_bytes(ORDNER + h + ".ima") if _da(h) else PackedByteArray()
	return b if b.size() <= F.MAX_BYTES else PackedByteArray()


# ---------------------------------------------------------------- Netz

func _schicken(id: String, h: String, b: PackedByteArray) -> void:
	req_ton.rpc_id(1, id, h, b.size())
	for i in ceili(b.size() / float(STUECK)):
		req_stueck.rpc_id(1, h, b.slice(i * STUECK, (i + 1) * STUECK))
		await get_tree().create_timer(STUECK_S).timeout
		if multiplayer.multiplayer_peer == null:
			return


func anzahl() -> int:
	return main.prog.get("tierton", {}).values().reduce(func(s, l): return s + l.size(), 0)


## Host: steht der Spieler bei diesem Tier?
func _bei(s: int, id: String) -> bool:
	var p = main._player(s)
	sammeln()
	var e := eintrag(id)
	return p != null and not e.is_empty() and p.global_position.distance_to(e.n.global_position) < 25.0


@rpc("any_peer", "call_local", "reliable")
func req_name(id: String, nm: String) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	nm = nm.strip_edges().replace("\n", " ").left(NAME_L)
	if not _bei(s, id):
		return
	if id.begins_with("b_"):  # der Begleiter hat seinen Namen schon immer im Tierhaus
		var b: Dictionary = main.prog.get("begl", {}).get(id.trim_prefix("b_"), {})
		if nm == "" or b.is_empty() or main._pname(s) != id.trim_prefix("b_"):
			return
		b["n"] = nm
	else:
		var d: Dictionary = main.prog.get_or_add("tiername", {})
		if nm == "" or nm == tr(str(eintrag(id).std)):
			d.erase(id)
		else:
			d[id] = nm
	main.sync_prog.rpc(main.prog)
	if nm != "":
		main._send_team(0, "%s hat einem Tier einen Namen gegeben: %s" % [main._pname(s), nm])


@rpc("any_peer", "call_local", "reliable")
func req_ton(id: String, h: String, gross: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var alt: Dictionary = laeufe.get(s, {})
	if not echt(h) or gross < 200 or gross > F.MAX_BYTES or not alt.is_empty() and Time.get_ticks_msec() - int(alt.ms) < 1500:
		return
	if id == "":  # nur nachgereicht: gesucht() hat danach gefragt
		if _da(h) or not _bekannt(h):
			return
	elif not _bei(s, id) or toene(id).size() >= JE_TIER or toene(id).any(func(x): return x[0] == h):
		return
	elif anzahl() >= JE_WELT:
		main._tell(s, "Die Tiere in dieser Welt haben schon 30 Sätze gelernt. Löscht erst einen.")
		return
	laeufe[s] = {"id": id, "h": h, "gross": gross, "b": PackedByteArray(), "ms": Time.get_ticks_msec()}


@rpc("any_peer", "call_local", "reliable")
func req_stueck(h: String, b: PackedByteArray) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var l: Dictionary = laeufe.get(s, {})
	if l.is_empty() or l.h != h or b.size() > STUECK or l.b.size() >= l.gross:
		return
	l.b.append_array(b)
	if l.b.size() < l.gross:
		return
	var id: String = l.id
	var ok: bool = l.b.size() == l.gross and kennwort(l.b) == h
	laeufe[s] = {"id": "", "h": "", "gross": 0, "b": PackedByteArray(), "ms": l.ms}
	if not ok or id != "" and (toene(id).size() >= JE_TIER or anzahl() >= JE_WELT):
		return
	_schreiben(h, l.b)
	if id == "":
		return
	var d: Dictionary = main.prog.get_or_add("tierton", {})
	d[id] = toene(id) + [[h, main._pname(s)]]
	main.sync_prog.rpc(main.prog)
	red_t = minf(red_t, randf_range(9.0, 15.0))   # das Neue hört man bald


@rpc("any_peer", "call_local", "reliable")
func req_weg(id: String, h: String) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var da := toene(id)
	var x := da.filter(func(e): return e[0] == h)
	if x.is_empty() or str(x[0][1]) != main._pname(s) and s != 1:
		return
	main.prog.tierton[id] = da.filter(func(e): return e[0] != h)
	if main.prog.tierton[id].is_empty():
		main.prog.tierton.erase(id)
	main.sync_prog.rpc(main.prog)
	if not _bekannt(h):
		loeschen.rpc(h)


## Gelöscht heißt bei allen weg, nicht nur aus der Liste
@rpc("authority", "call_local", "reliable")
func loeschen(h: String) -> void:
	if _da(h):
		DirAccess.remove_absolute(ORDNER + h + ".ima")
	for k in gebacken.keys():
		if k.begins_with(h):
			gebacken.erase(k)
	_neu_zeichnen()


func _bekannt(h: String) -> bool:
	return main.prog.get("tierton", {}).values().any(func(l): return l.any(func(x): return x[0] == h))


## Alle fünf Sekunden: fehlt mir eine Aufnahme? Immer nur eine auf einmal
func _suchen() -> void:
	for l in main.prog.get("tierton", {}).values():
		for x in l:
			var h = x[0]
			if echt(h) and not _da(h) and Time.get_ticks_msec() - int(fragen.get(h, -99999)) > 60000:
				fragen[h] = Time.get_ticks_msec()
				if multiplayer.is_server():
					gesucht.rpc(h)
				else:
					req_hol.rpc_id(1, h)
				return


@rpc("any_peer", "call_remote", "reliable")
func req_hol(h: String) -> void:
	var s := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and _da(h) and post.size() < 60 and not post.any(func(p): return p[0] == s and p[1] == h):
		post.append([s, h, 0])


## Der Host hat eine Welt von einem Freund: wer die Aufnahme noch hat, reicht sie nach
@rpc("authority", "call_remote", "reliable")
func gesucht(h: String) -> void:
	if _da(h):
		_schicken("", h, _lesen(h))


@rpc("authority", "call_remote", "reliable")
func stueck(h: String, gross: int, nr: int, b: PackedByteArray) -> void:
	if not echt(h) or gross > F.MAX_BYTES or b.size() > STUECK:
		return
	if nr == 0:
		empfang[h] = PackedByteArray()
	if not empfang.has(h) or empfang[h].size() != nr * STUECK:
		return
	empfang[h] = empfang[h] + b
	if empfang[h].size() >= gross:
		if kennwort(empfang[h]) == h:
			_schreiben(h, empfang[h])
		empfang.erase(h)


func _post(delta: float) -> void:
	post_t -= delta
	if post.is_empty() or post_t > 0.0 or delta > 0.05 and post_t > -2.0:  # ruckelt es gerade, warten die Stimmen, aber höchstens zwei Sekunden
		return
	post_t = STUECK_S
	var p: Array = post[0]
	var b := _lesen(p[1])
	if not p[0] in multiplayer.get_peers() or b.is_empty():
		post.pop_front()
		return
	stueck.rpc_id(p[0], p[1], b.size(), p[2], b.slice(p[2] * STUECK, (p[2] + 1) * STUECK))
	p[2] += 1
	if p[2] * STUECK >= b.size():
		post.pop_front()


# ---------------------------------------------------------------- Nachsprechen

## Host: ein Tier in der Nähe von jemandem ist dran
func _host(delta: float) -> void:
	_post(delta)
	red_t -= delta
	if red_t > 0.0:
		return
	red_t = 4.0
	var d: Dictionary = main.prog.get("tierton", {})
	if d.is_empty():
		return
	var kann := sammeln().filter(func(e): return d.has(e.id) and main.players_node.get_children().any(func(p): return p.global_position.distance_to(e.n.global_position) < HOER))
	if kann.size() > 1:
		kann = kann.filter(func(e): return e.id != letzte)
	if kann.is_empty():
		return
	letzte = kann.pick_random().id
	red_t = randf_range(PAUSE[0], PAUSE[1])
	sprich_fx.rpc(letzte, d[letzte].pick_random()[0])


@rpc("authority", "call_local", "reliable")
func sprich_fx(id: String, h: String) -> void:
	for x in toene(id):
		if x[0] == h and not stumm(str(x[1])) and not haelt and neu.is_empty():
			sprich(id, h)


## b leer: aus der Datei. selbst: im Fenster gedrückt, dann auch, wenn es stumm ist
func sprich(id: String, h: String, b := PackedByteArray(), selbst := false) -> void:
	if headless or not warte.is_empty() or fk.im_lied():
		return
	var e := eintrag(id)
	if e.is_empty() or not e.n.is_visible_in_tree() or e.n.global_position.distance_to(main.local_player.global_position) > HOER * 2.0:
		return
	if b.is_empty():
		b = _lesen(h)
	if b.is_empty():
		if selbst:
			meldung = tr("Der Satz ist noch unterwegs. Gleich ist er da.")
			_neu_zeichnen()
		return
	var key: String = (h if h != "" else kennwort(b)) + "|" + str(e.art)
	if gebacken.has(key):
		_los(id, gebacken[key])
		return
	var box := []
	var art: String = e.art
	warte = {"key": key, "id": id, "box": box, "nr": WorkerThreadPool.add_task(func(): box.append(F.stimme(b, art)))}


func _los(id: String, s: Dictionary) -> void:
	_still()
	var e := eintrag(id)
	if e.is_empty():
		return
	var a: Dictionary = F.ART.get(e.art, {})
	if a.has("davor"):
		main.play_sfx(a.davor[0], e.n.global_position, a.davor[1], a.davor[2])
	var pl := AudioStreamPlayer3D.new()
	pl.stream = s.st
	pl.unit_size = 6.0
	pl.max_distance = 32.0
	pl.max_db = 3.0
	pl.volume_db = 2.0 + linear_to_db(maxf(0.001, float(main.cfg.sfx) / 100.0))
	add_child(pl)
	var k = e.kopf if is_instance_valid(e.kopf) else null
	spricht = {"e": e, "pl": pl, "t": -0.35 if a.has("davor") else 0.0, "s": s, "k": k, "gr": k.scale if k else Vector3.ONE, "danach": a.get("danach", [])}


func _still() -> void:
	if spricht.is_empty():
		return
	spricht.pl.queue_free()
	_mund(0.0)
	spricht = {}


## Mund: wer einen Unterkiefer hat, klappt ihn auf, sonst wippt und streckt sich der Kopf
func _mund(auf_: float) -> void:
	var e: Dictionary = spricht.e
	if is_instance_valid(e.unter):
		e.unter.rotation.x = -auf_ * 0.55
	elif is_instance_valid(spricht.k):
		spricht.k.scale = spricht.gr * Vector3(1.0 - auf_ * 0.06, 1.0 + auf_ * 0.2, 1.0 + auf_ * 0.1)


func _reden(delta: float) -> void:
	if not warte.is_empty() and WorkerThreadPool.is_task_completed(warte.nr):
		WorkerThreadPool.wait_for_task_completion(warte.nr)
		if gebacken.size() > 8:
			gebacken.erase(gebacken.keys()[0])
		gebacken[warte.key] = warte.box[0]
		var id: String = warte.id
		var s: Dictionary = warte.box[0]
		warte = {}
		_los(id, s)
	if spricht.is_empty():
		return
	var e: Dictionary = spricht.e
	var alt: float = spricht.t
	spricht.t += delta
	if not is_instance_valid(e.n) or spricht.t > float(spricht.s.s) + 0.1:
		if is_instance_valid(e.n) and not spricht.danach.is_empty():
			main.play_sfx(spricht.danach[0], e.n.global_position, spricht.danach[1], spricht.danach[2])
		_still()
		return
	spricht.pl.global_position = e.n.global_position + Vector3(0, e.h * 0.7, 0)
	if alt <= 0.0 and spricht.t > 0.0:
		spricht.pl.play()
	var k: PackedFloat32Array = spricht.s.kurve
	_mund(k[clampi(int(spricht.t / F.KURVE_S), 0, k.size() - 1)] if spricht.t > 0.0 else 0.0)


# ---------------------------------------------------------------- Namen über den Tieren

func _namen() -> void:
	var lp: Node3D = main.local_player
	var o := lp.global_position
	var l := sammeln().filter(func(e): return e.n.global_position.distance_squared_to(o) < pow(NAH + e.h * 0.8, 2.0) and e.n.is_visible_in_tree() and not e.id.begins_with("b_"))
	l.sort_custom(func(a, b): return a.n.global_position.distance_squared_to(o) < b.n.global_position.distance_squared_to(o))
	for i in 3:
		if schilder.size() <= i:
			var lb := Label3D.new()
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.font = main.font_bold
			lb.font_size = 40
			lb.pixel_size = 0.0048
			lb.outline_size = 12
			lb.modulate = Color(1.0, 0.95, 0.78)
			lb.outline_modulate = Color(0.16, 0.08, 0.03)
			lb.top_level = true
			add_child(lb)
			schilder.append({"l": lb, "e": {}})
		schilder[i].e = l[i] if i < l.size() else {}
		schilder[i].l.visible = i < l.size()
		if i < l.size():
			schilder[i].l.text = name_von(l[i])
			for c in l[i].n.get_children():
				if c is Label3D and c.is_in_group("wname"):
					c.set_meta("doppelt", true)   # der alte Name steht sonst noch einmal da


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or multiplayer.multiplayer_peer == null:
		if haelt:
			_loslassen()
		return
	if multiplayer.is_server():
		_host(delta)
	if headless or main.local_player == null:
		return
	_halten()
	_reden(delta)
	nah_t -= delta
	if nah_t <= 0.0:
		nah_t = 0.3
		_namen()
	for s in schilder:
		if s.l.visible and not s.e.is_empty() and is_instance_valid(s.e.n):
			s.l.global_position = s.e.n.global_position + Vector3(0, s.e.h, 0)
			if main.local_player.cam:   # ganz nah dran nicht riesig
				s.l.scale = Vector3.ONE * clampf(s.l.global_position.distance_to(main.local_player.cam.global_position) / 5.0, 0.3, 1.0)
	such_t -= delta
	if such_t <= 0.0:
		such_t = 5.0
		_suchen()


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f: Array = F.selbsttest()
	# Mikrofon: 48000 Hz kommen als 11025 Hz an, ohne den Eingang zu öffnen
	var v := PackedVector2Array()
	for i in 48000:
		var x := 0.4 * sin(TAU * 300.0 * i / 48000.0)
		v.append(Vector2(x, x))
	mikro.werte = PackedFloat32Array()
	for i in 10:
		mikro.nimm(v.slice(i * 4800, (i + 1) * 4800), 48000.0)
	if absi(mikro.werte.size() - F.RATE) > 3 or absf(Array(mikro.werte).max() - 0.4) > 0.03:
		f.append("mikro rechnet falsch um: %d" % mikro.werte.size())
	if mikro.an or bool(ProjectSettings.get_setting("audio/driver/enable_input", false)):
		f.append("mikro ist von selbst an")
	var b: PackedByteArray = F.packen(F.putzen(mikro.werte))
	mikro.werte = PackedFloat32Array()
	var war := [main.prog.get("tiername"), main.prog.get("tierton"), laeufe]
	for k in ["tiername", "tierton"]:
		main.prog.erase(k)
	laeufe = {}
	sammeln()
	if alle.size() < 4:
		f.append("tierstimme kennt nur %d Tiere" % alle.size())
	var ids := {}
	for e in alle:
		if ids.has(e.id):
			f.append("tierstimme: %s doppelt" % e.id)
		if not F.ART.has(e.art):
			f.append("tierstimme: %s ohne Stimme %s" % [e.id, e.art])
		ids[e.id] = true
	var lp: Node3D = main.local_player
	var o := lp.global_position
	var e: Dictionary = alle.filter(func(x): return not x.id.begins_with("b_"))[0]
	lp.global_position = e.n.global_position + Vector3(400, 0, 0)
	req_name(e.id, "Fern")
	lp.global_position = e.n.global_position + Vector3(1, 0, 0)
	req_name(e.id, "  Rambazamba der Große  ")
	if main.prog.get("tiername", {}).get(e.id, "") != "Rambazamba der":
		f.append("tierstimme Name %s" % main.prog.get("tiername"))
	var h := kennwort(b)
	req_ton(e.id, h, F.MAX_BYTES + 1)
	req_ton(e.id, "../../" + h.left(18), b.size())
	if not laeufe.is_empty():
		f.append("tierstimme nimmt Falsches an")
	req_ton(e.id, h, b.size())
	for i in ceili(b.size() / float(STUECK)):
		req_stueck(h, b.slice(i * STUECK, (i + 1) * STUECK))
	if toene(e.id) != [[h, main._pname(1)]] or _lesen(h) != b:
		f.append("tierstimme Aufnahme kommt nicht an")
	laeufe = {}
	req_ton(e.id, "0".repeat(24), b.size())
	for i in ceili(b.size() / float(STUECK)):
		req_stueck("0".repeat(24), b.slice(i * STUECK, (i + 1) * STUECK))
	if toene(e.id).size() != 1:
		f.append("tierstimme nimmt eine Aufnahme mit falschem Kennwort")
	req_weg(e.id, h)
	if not toene(e.id).is_empty() or _da(h):
		f.append("tierstimme löscht nicht")
	lp.global_position = o
	laeufe = war[2]
	for i in 2:
		var k: String = ["tiername", "tierton"][i]
		if war[i] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = war[i]
	return f


func posen() -> void:
	main.shot_posen.append(["tierstimme_name", func():
		main.day_time = 0.45
		sammeln()
		var e := eintrag("moosi")
		if e.is_empty():
			e = eintrag("pfau")
		main.prog["tiername"] = {e.id: "Rambazamba"}
		main._pose(e.n.global_position + Vector3(2.4, 0.1, 2.4), e.n.global_position + Vector3(0, 0.9, 0), -0.12)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["tierstimme_fenster", func():
		sammeln()
		main.prog["tierton"] = {"pfau": [["0".repeat(24), "Mia"], ["1".repeat(24), main._pname(1)]]}
		main._pose(eintrag("pfau").n.global_position + Vector3(2.4, 0.1, 2.4), eintrag("pfau").n.global_position + Vector3(0, 0.9, 0), -0.12)
		fenster_fuer("pfau")
		neu = PackedByteArray([1, 2, 3])
		meldung = tr("Aufgenommen! Hör es dir an.")
		await fk.zeig_fenster(self, eintrag("pfau").n.global_position)
		_zeichen(true)
		zeichen_text.text = tr("MIKROFON AN  ·  noch %.1f s") % 2.4
		zeichen_pegel.value = 60.0
		await get_tree().create_timer(0.6).timeout
		main.prog.erase("tierton")])
	main.shot_posen.append(["tierstimme_zu", func():
		_zeichen(false)
		neu = PackedByteArray()])
