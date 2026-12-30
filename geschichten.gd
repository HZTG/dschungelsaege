extends Node3D
## Update 64 Geschichten & Geheimnisse: Opa Ewald am Lagerfeuer (Kapitel der Dschungel-Sage, Zonen-Auftraege, nachts
## Lagerfeuer-Geschichten, Abzeichen), 8 Hoehlenmalereien mit Schatz-Hinweisen und vergrabenen Schaetzen,
## Sternwarte mit Sternbildern zum Nachzeichnen (sternwarte.gd). main.gd legt den Knoten als "Geschichten" auf jedem Rechner an.

var main: Node
var headless := false

const GLB := "res://models/geschichten.glb"  # art/geschichten.py
const LP := preload("res://lagerplan.gd")
const Sternwarte := preload("res://sternwarte.gd")
const WARTE_POS := Vector3(LP.PLAN.Sternwarte[0], 0, LP.PLAN.Sternwarte[1])
const BILD_ZONES := [2, 3, 4, 5, 6, 7, 8, 9]
const BILD_TEXT := [  # die Bilder dazu: art/hoehlenbilder.py -> icons/mal_0..7.png
	"Ein Mensch mit Axt vor riesigen Bäumen. Daneben Striche: viele, viele Bäume.",
	"Affen, die Holz klauen. Einer trägt eine Banane wie eine Krone.",
	"Ein Affe mit echter Krone auf einem Berg aus Bananen. Alle verbeugen sich.",
	"Ein Baum mit Gesicht, der läuft! Die Menschen rennen weg und lachen.",
	"Ein kleines Licht mit Flügeln zeigt den Weg durch den dunklen Wald.",
	"Kokosnüsse fallen von oben. Ein Mensch liegt platt, die anderen helfen ihm hoch.",
	"Ein Steinkreis. In der Mitte schwebt ein goldenes Blatt über allem.",
	"Ein dickes, gemütliches Tier trägt die Menschen nach Hause. Alle schlafen.",
]
const DIRS := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
const SCHATZ_M := 18.0
const KAPITEL := [
	[1, "Kapitel 1: Die erste Axt", "Vor langer Zeit kam ein Holzfäller in den Dschungel. Er hatte nur eine stumpfe Axt und einen riesigen Bart. Die Affen lachten ihn aus. Aber er fällte Baum um Baum, baute ein Feuer und dann ein Lager. So fing alles an: genau hier, wo wir jetzt sitzen."],
	[5, "Kapitel 2: Der Affen-König", "Je tiefer er kam, desto frecher wurden die Affen. Sie hatten einen König, der auf einem Berg aus Bananen saß. Der Holzfäller brachte ihm Geschenke, und der König lachte so laut, dass Kokosnüsse von den Palmen fielen. Seitdem sind sie Freunde. Meistens."],
	[10, "Kapitel 3: Der wandernde Baum", "Eines Nachts hörte er Schritte. Ein Baum lief durch den Wald! Der alte Ent bewacht die Mitte des Dschungels. Er ist nicht böse, nur sehr, sehr müde. Wer ihn fällt, bekommt seinen Segen, sagt man."],
	[15, "Kapitel 4: Das goldene Blatt", "Hinter dem Vulkan fand er Ruinen und einen Altar aus Stein. Darüber schwebte ein goldenes Blatt. Wer den Dschungel einmal ganz fällt, darf es berühren, und alles fängt von vorne an. Nur stärker. Das nennen wir eine neue Runde."],
	[20, "Kapitel 5: Der Mega-Baum", "Ganz am Ende vom Waldweg steht der Mega-Baum. Seine Krone kratzt am Himmel. Er wehrt sich mit Wurzeln und Nüssen, aber er ist nicht gemein: Er will nur sehen, ob ihr zusammenhaltet. Ich hab ihn nie geschafft. Vielleicht schafft ihr es. Dann steht euer Name auf dem Denkmal."],
]
const TALES := [
	"Einmal hat Bongo so laut getrommelt, dass alle Kokosnüsse im Camp gleichzeitig runterfielen. Fritz hat drei Tage lang nur Kokos gegessen.",
	"Weißt du, warum Gnom Gustav kichert? Er hat mal einem Affen die Banane geklaut. Seitdem jagen sie sich. Seit 40 Jahren.",
	"Die Gummi-Enten sind nicht von hier. Die kamen mit einem Sturm. Wer alle findet, hört sie nachts singen. Behauptet Fritz.",
	"Mein erster Baum hat drei Tage gebraucht. Mit einer Löffel-Axt! Heute macht ihr das mit einem Schlag. Pah.",
	"Die Glühwürmchen erzählen sich Geschichten durch Blinken. Wenn du lange genug hinschaust, verstehst du eine.",
	"Im Vulkan wohnen keine Drachen. Glaub ich. Aber warum ist der Stein dann immer so warm?",
	"Der Pfau war früher grau. Dann hat er einmal ganz lange in den Sonnenuntergang geschaut.",
	"Wenn ein Baum fällt und keiner zuschaut, macht er trotzdem Holz. Das ist das Geheimnis vom Sägewerk.",
	"Ich hatte auch mal eine Katze. Sie hat jeden Abend eine Maus gebracht. Und einmal einen Goldbarren. Keine Ahnung, woher.",
	"Die Sterne da oben sind Funken von Lagerfeuern, die vor langer Zeit gebrannt haben. Jeder Holzfäller bekommt einen.",
]
## Sternbilder: Punkte in 0..1 und Linien in Klick-Reihenfolge
const STERNBILDER := [
	{"name": "Die Axt", "p": [[0.3, 0.85], [0.45, 0.6], [0.6, 0.35], [0.7, 0.2], [0.8, 0.3], [0.62, 0.5]]},
	{"name": "Der Affe", "p": [[0.5, 0.2], [0.4, 0.35], [0.5, 0.55], [0.35, 0.8], [0.65, 0.8], [0.7, 0.4]]},
	{"name": "Die Krone", "p": [[0.2, 0.7], [0.25, 0.35], [0.4, 0.55], [0.5, 0.25], [0.6, 0.55], [0.75, 0.35], [0.8, 0.7]]},
	{"name": "Das Kapi", "p": [[0.2, 0.55], [0.3, 0.4], [0.55, 0.38], [0.78, 0.45], [0.8, 0.62], [0.3, 0.65]]},
	{"name": "Die Eule", "p": [[0.4, 0.3], [0.6, 0.3], [0.68, 0.55], [0.5, 0.8], [0.32, 0.55]]},
	{"name": "Der Mega-Baum", "p": [[0.5, 0.9], [0.5, 0.6], [0.3, 0.45], [0.5, 0.15], [0.7, 0.45], [0.5, 0.6]]},
]
## Update 178: Opa will nicht immer dasselbe. [Art, Anzahl, mehr je Zone, Satz, wie das geht]. Reihum, in jeder Zone von vorn
const AUFTRAEGE := [
	["baum", 15, 2, "Fällt %d Bäume in Zone %d.", "Auch umgeworfene Bäume zählen."],
	["weich", 25, 0, "Trefft %d Mal die weiche Stelle in der Rinde.", "Sie leuchtet am Stamm. Ziel genau dorthin."],
	["holz", 40, 10, "Liefert %d Stämme ab.", "Verkauft das Holz in einem grünen Kreis."],
	["dick", 3, 0, "Fällt %d dicke Bäume.", "Das sind die mit dem breitesten Stamm."],
	["combo", 40, 0, "Trefft %d Mal, während die Combo läuft.", "Hack ohne Pause weiter. Nach fünf Treffern steht die Combo auf dem Bildschirm."],
	["domino", 2, 0, "Werft %d Bäume mit einem anderen Baum um.", "Fällt dicke Bäume. Manchmal reißt einer junge Bäume mit um."],
]
## Update 214 (Adrian: "gemischt"): ab Zone 2 ist jeder zweite Auftrag einer von diesen, kurz, lang oder verrückt. Letzte Zahl = Lohn wie MAL,
## die Menge steht hier schon fertig. Welcher zuerst kommt, wechselt mit der Zone. Neue nur hinten anhängen.
const BUNT := [
	["zerhau", 8, 0, "Zerhackt %d Kisten, Fässer oder Kürbisse.", "Sie stehen an den Waldwegen. Einfach mit der Axt drauf!", 1],
	["rueck", 3, 0, "Fällt %d Bäume rückwärts.", "Lauft beim letzten Schlag rückwärts. Ja, wirklich.", 1],
	["nacht", 45, 0, "Fällt %d Bäume, während es dunkel ist.", "Nachts sieht man die weiche Stelle sogar besser.", 3],
	["huepf", 15, 0, "Trefft %d Mal einen Baum, während ihr in der Luft seid.", "Springt hoch und hackt dabei.", 1],
	["wegding", 5, 0, "Fasst %d Sachen am Wegrand an.", "An jedem Waldweg steht etwas Komisches herum.", 1],
	["affe", 2, 0, "Werft %d Affen mindestens 30 Meter weit.", "Schleicht euch an, packt ihn am Schwanz und schleudert ihn lange.", 1],
	["dick", 14, 0, "Fällt %d dicke Bäume.", "Das sind die mit dem breitesten Stamm.", 3],
	["leise", 12, 0, "Trefft %d Mal einen Baum, während ihr schleicht.", "Der Baum soll nichts merken.", 1],
	["holz", 180, 0, "Liefert %d Stämme ab.", "Verkauft das Holz in einem grünen Kreis.", 3],
	["tanz", 4, 0, "Tanzt %d Mal neben einem frischen Stumpf.", "Erst fällt der Baum, dann tanzt ihr gleich daneben.", 1],
]
const MAL := 3               # Runde 209: ab Zone 2 dreifache Menge und dreifacher Lohn, sonst kam alle fünf Minuten ein neuer Auftrag. In Zone 1 soll der erste Lohn schnell kommen
const BADGES := [["anfang", "Erste Schritte", "Zone 2 erreicht"], ["kapitel", "Geschichten-Hörer", "Alle 5 Kapitel gehört"],
	["bilder", "Höhlenforscher", "Alle 8 Höhlenmalereien gefunden"], ["schatz", "Schatzjäger", "Alle 8 Schätze ausgegraben"],
	["sterne", "Sternkundler", "Alle 6 Sternbilder nachgezeichnet"], ["quest", "Auftrags-Held", "10 Aufträge von Opa geschafft"],
	["puzzle", "Rätsel-Meister", "Alle 8 Puzzle-Truhen geöffnet"], ["aexte", "Axt-Sammler", "10 Sammler-Äxte"],
	["tier", "Tierfreund", "Alle Tiere begrüßt"], ["mega", "Mega-Fäller", "Den Mega-Baum gefällt"]]

var opa: Node3D
var opa_lbl: Label3D
var marks := {}       # Schatz-X Knoten je k
var warte: Node3D     # sternwarte.gd (Update 149)
var opa_tab := 0
var tale_i := 0
var star_sel: Array = []  # lokal: geklickte Punkte im aktuellen Sternbild


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	_collision()
	warte = Sternwarte.new()
	warte.name = "Sternwarte"
	warte.main = main
	add_child(warte)
	if headless:
		return
	opa = Node3D.new()
	opa.position = opa_pos()
	var to_fire: Vector3 = (main.FIRE_POS - opa.position)
	to_fire.y = 0.0
	opa.rotation.y = atan2(-to_fire.x, -to_fire.z)  # Blender-Front = lokal -Z: Gesicht zum Feuer
	add_child(opa)
	var om := MeshInstance3D.new()
	om.mesh = main.glb_mesh(GLB, "Opa")
	opa.add_child(om)
	opa_lbl = main._label("Opa Ewald\n[E] Geschichten", Vector3(0, 2.5, 0), opa, 38)
	opa_lbl.modulate = Color(1, 0.9, 0.6)
	for k in BILD_ZONES.size():
		_build_bild(k)
		var x := MeshInstance3D.new()
		x.mesh = main.glb_mesh(GLB, "SchatzX")
		x.position = schatz_pos(k)
		add_child(x)
		marks[k] = x
	refresh()


func _face_camp(p: Vector3) -> float:
	var d: Vector3 = (main.CENTER - p).normalized()
	return atan2(-d.x, -d.z)


func opa_pos() -> Vector3:
	return main._flat(main.FIRE_POS) + Vector3(-2.9, 0, -2.4)


func bild_pos(k: int) -> Vector3:
	var z: int = BILD_ZONES[k]
	var a := 2.1 * z + PI
	return main._flat(main.lichtung_pos(z)) + Vector3(sin(a), 0, cos(a)) * 7.5


func schatz_pos(k: int) -> Vector3:
	return bild_pos(k) + DIRS[k % 4] * SCHATZ_M


func clear_spots() -> Array:
	var a := [[WARTE_POS, 7.0], [opa_pos(), 1.5]]
	for k in BILD_ZONES.size():
		a.append([bild_pos(k), 2.8])
		a.append([schatz_pos(k), 1.8])
	return a


func _collision() -> void:
	var sb := StaticBody3D.new()
	add_child(sb)
	for k in BILD_ZONES.size():
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 1.1
		cs.shape = sp
		cs.position = bild_pos(k) + Vector3(0, 0.9, 0)
		sb.add_child(cs)


func _build_bild(k: int) -> void:
	var r := Node3D.new()
	r.position = bild_pos(k)
	var to_l: Vector3 = main._flat(main.lichtung_pos(BILD_ZONES[k])) - r.position
	r.rotation.y = atan2(-to_l.x, -to_l.z)  # Bildflaeche (lokal -Z) zur Lichtung
	add_child(r)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, "Malfels")
	r.add_child(m)
	var sp := Sprite3D.new()
	sp.texture = _ocker("mal_%d" % k)
	sp.pixel_size = 0.0065
	sp.position = Vector3(0, 1.0, -0.68)
	sp.rotation.y = PI
	sp.shaded = true
	r.add_child(sp)


## Bild als rötliche Felsmalerei (nur die Form, Ocker-Farbe)
func _ocker(icon: String) -> Texture2D:
	var t: Texture2D = main.icon_tex(icon)
	if t == null:
		return null
	var img: Image = t.get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var l := (c.r + c.g + c.b) / 3.0
			img.set_pixel(x, y, Color(0.62 - l * 0.15, 0.26 - l * 0.05, 0.14, c.a * 0.85))
	return ImageTexture.create_from_image(img)


## sync_prog ruft das auf
func refresh() -> void:
	if headless:
		return
	var dug: Array = main.prog.get("schaetze", [])
	for k in marks:
		marks[k].visible = not k in dug


# ---------------------------------------------------------------- Werte

func _list(key: String, name: String) -> Array:
	return main.prog.get(key, {}).get(name, [])


## {z Zone, n geschafft, k wievielter, soll Menge, mal Lohn}. Ein angefangener Auftrag zieht mit Menge und Stand in die neue Zone mit
func quest() -> Dictionary:
	var q: Dictionary = main.prog.get("quest", {})
	var z: int = main.unlocked_zone
	if q.is_empty() or int(q.z) > z or int(q.z) != z and (int(q.n) == 0 or quest_zu_zone(q)):  # Update 178: neue Zone, neuer Auftrag (vorher schickte er einen zurück). Kleinere Zone = neue Runde
		return _auftrag_neu(z, 0)
	if not q.has("soll"):  # Spielstand vor Runde 209: Angefangenes behält Menge und Lohn
		if int(q.n) == 0:
			return _auftrag_neu(z, int(q.get("k", 0)))
		q = q.merged({"soll": _menge(q), "mal": 1})
	return q if int(q.z) == z else q.merged({"z": z}, true)


func _auftrag_neu(z: int, k: int) -> Dictionary:
	var q := {"z": z, "n": 0, "k": k}
	if z > 1 and k % 2 == 1:
		q["b"] = (k / 2 + (z - 2) * 2) % BUNT.size() + 1
		return q.merged({"soll": _menge(q), "mal": int(quest_art(q)[5])})
	if z > 1 and k > 0:
		q["a"] = k / 2 % AUFTRAEGE.size()
	var mal := 1 if z == 1 or quest_art(q)[0] == "domino" else MAL  # Runde 210: nur jeder vierte dicke Baum reißt einen mit, sechs dauerten ewig
	return q.merged({"soll": _menge(q) * mal, "mal": mal})


func _menge(q: Dictionary) -> int:
	return int(quest_art(q)[1]) + int(quest_art(q)[2]) * int(q.z)


## In Zone 1 ist nach allen Arten Schluss, dann will Opa Zone 2 sehen
func quest_zu_zone(q: Dictionary) -> bool:
	return int(q.z) == 1 and int(q.get("k", 0)) >= AUFTRAEGE.size()


## "b" = Nummer in BUNT + 1, "a" = Nummer in AUFTRAEGE (fehlt sie, zählt k wie in Zone 1 und in alten Spielständen)
func quest_art(q: Dictionary) -> Array:
	var b := int(q.get("b", 0))
	return BUNT[(b - 1) % BUNT.size()] if b > 0 else AUFTRAEGE[int(q.get("a", q.get("k", 0))) % AUFTRAEGE.size()]


func quest_need(q: Dictionary) -> int:
	return 1 if quest_zu_zone(q) else int(q.soll)


func quest_lohn(q: Dictionary) -> float:
	return main.zone_value(int(q.z)) * 60.0 * int(q.mal) * main.lohn_mult()


func quest_satz(q: Dictionary) -> String:
	if quest_zu_zone(q):
		return tr("Öffnet Zone 2. Ich will wissen, was dahinter liegt!")
	var a := quest_art(q)
	return tr(str(a[3]) % ([quest_need(q), int(q.z)] if a[0] == "baum" else [quest_need(q)]))


func quest_hilfe(q: Dictionary) -> String:
	return "" if quest_zu_zone(q) else str(quest_art(q)[4])


func badge_has(id: String, name: String) -> bool:
	match id:
		"anfang":
			return main.unlocked_zone >= 2 or main.season >= 2
		"kapitel":
			return _list("kapitel", name).size() >= KAPITEL.size()
		"bilder":
			return main.prog.get("bilder", []).size() >= BILD_ZONES.size()
		"schatz":
			return main.prog.get("schaetze", []).size() >= BILD_ZONES.size()
		"sterne":
			return main.prog.get("sternbilder", []).size() >= STERNBILDER.size()
		"quest":
			return int(main.prog.get("quests_done", 0)) >= 10
		"puzzle":
			return main.prog.get("puzzle", []).size() >= main.werkstatt.PUZ_ZONES.size()
		"aexte":
			return main.aexte.owned().size() >= 10
		"tier":
			return main.tiere._is_tierfreund(name)
		"mega":
			return not main.prog.get("denkmal", []).is_empty()
	return false


func dmg_mult(peer: int) -> float:
	return 1.05 if main._srv_buff(peer, "geschichte") else 1.0


# ---------------------------------------------------------------- Host

## main: jeder gefaellte Baum (Zone) zaehlt fuer Opas Auftrag
func on_fell(zone: int, dick := false, umgeworfen := false) -> void:
	if zone == main.unlocked_zone:
		auftrag("baum", 1)
	if dick:
		auftrag("dick", 1)
	if umgeworfen:
		auftrag("domino", 1)


## Host: ein Hieb hat Baum idx getroffen (main.req_chop). Für die verrückten Aufträge zählt, wie der Spieler dabei steht
func hieb(p: Node3D, idx: int) -> void:
	match str(quest_art(quest())[0]):
		"huepf":
			if p.global_position.y > 0.4 and not p.riding:
				auftrag("huepf", 1)
		"leise":
			if p.schleicht:
				auftrag("leise", 1)
		"rueck":
			if main.t_state[idx] != 0 and rueckwaerts(p):
				auftrag("rueck", 1)
		"nacht":
			if main.t_state[idx] != 0 and main.is_night():
				auftrag("nacht", 1)
		"tanz":
			if main.t_state[idx] != 0:
				stumpf[p.peer_id] = [main.tree_pos(idx), Time.get_ticks_msec()]


var stumpf := {}      # Host: Spieler -> [letzter eigener Stumpf, ms], nur für den Auftrag "tanz"
var _rueck_alt := {}  # Host: Spieler -> [letzter Ort, läuft rückwärts]


func rueckwaerts(p: Node3D) -> bool:
	return bool(_rueck_alt.get(p.peer_id, [Vector3.ZERO, false])[1])


## Host: läuft jemand rückwärts? Nur solange Opa das sehen will
func _rueck_takt(delta: float) -> void:
	if delta <= 0.0 or str(quest_art(quest())[0]) != "rueck":
		return
	for p in main.players_node.get_children():
		var o: Vector3 = main._flat(p.global_position)
		var v: Vector3 = (o - _rueck_alt.get(p.peer_id, [o])[0]) / delta
		_rueck_alt[p.peer_id] = [o, v.dot(Basis(Vector3.UP, p.yaw) * Vector3.BACK) > 1.0]


## Host: jemand tanzt (main.req_emote)
func tanzt(s: int) -> void:
	var p = main._player(s)
	var st: Array = stumpf.get(s, [])
	if p and not st.is_empty() and Time.get_ticks_msec() - int(st[1]) < 30000 and main._flat(p.global_position).distance_to(st[0]) < 7.0:
		stumpf.erase(s)
		auftrag("tanz", 1)


## Host: etwas ist passiert. Zählt nur, wenn Opa gerade genau das will ("combo": jeder Treffer, solange die Combo angezeigt wird)
func auftrag(art: String, n: int) -> void:
	if not multiplayer.is_server() or main.prog.is_empty():
		return
	var q := quest()
	if art != ("zone" if quest_zu_zone(q) else str(quest_art(q)[0])):
		return
	var alt := int(q.n)
	q.n = alt + n
	main.prog["quest"] = q
	if int(q.n) >= quest_need(q):
		var m := quest_lohn(q)
		main.money += m
		main.prog["quests_done"] = int(main.prog.get("quests_done", 0)) + 1
		main.prog["quest"] = _auftrag_neu(int(q.z), int(q.get("k", 0)) + 1)
		main._send_team(0, "Opas Auftrag geschafft! +%s Geld. Opa hat schon den nächsten." % main.fmt(m))
		main.sync_prog.rpc(main.prog)
	elif quest_need(q) < 20 or int(q.n) / 5 != alt / 5:
		main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_kapitel(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= KAPITEL.size() or main.unlocked_zone < int(KAPITEL[i][0]):
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, opa_pos(), 2.4):
		return
	var who: String = main._pname(s)
	var kd: Dictionary = main.prog.get("kapitel", {})
	var l: Array = kd.get(who, [])
	if i in l:
		return
	l.append(i)
	kd[who] = l
	main.prog["kapitel"] = kd
	main._give(s, "harz", 1)
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_tale() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, opa_pos(), 2.4):
		return
	if not main.is_night() or main._srv_buff(s, "geschichte"):
		return
	if not main.buffs.has(s):
		main.buffs[s] = {}
	main.buffs[s]["geschichte"] = Time.get_ticks_msec() / 1000.0 + 300.0
	main._send_inv(s)
	main._tell(s, "Die Geschichte macht Mut: +5 % Schaden für 5 Minuten.")


@rpc("any_peer", "call_local", "reliable")
func req_bild(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= BILD_ZONES.size():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, bild_pos(k), 2.8):
		return
	var l: Array = main.prog.get("bilder", [])
	if k in l:
		return
	l.append(k)
	main.prog["bilder"] = l
	var m: float = main.zone_value(maxi(BILD_ZONES[k], main.unlocked_zone)) * 20.0 * main.lohn_mult()
	main.money += m
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat eine Höhlenmalerei entdeckt (%d/%d)! +%s Geld. Sie verrät ein Schatz-Versteck..." % [main._pname(s), l.size(), BILD_ZONES.size(), main.fmt(m)])


@rpc("any_peer", "call_local", "reliable")
func req_schatz(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= BILD_ZONES.size():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, schatz_pos(k), 1.8):
		return
	if not k in main.prog.get("bilder", []):
		main._tell(s, "Hier ist ein X im Boden... aber wo genau graben? Such zuerst die Höhlenmalerei in der Nähe.")
		return
	var l: Array = main.prog.get("schaetze", [])
	if k in l:
		return
	if not kiste_da(k):  # Update 222: erst graben, dann steht die Kiste da und will aufgeschlagen werden (aufhieb.gd)
		var zu: Vector3 = main._player(s).global_position - schatz_pos(k)
		main.funktionen.aufhieb.merke("graben", "s%d" % k, 1 + posmod(int(rad_to_deg(atan2(-zu.x, -zu.z))), 360))
		schatz_fx.rpc(k)
		return
	schatz_heben(k, s)


## Steht die ausgegrabene Kiste noch da?
func kiste_da(k: int) -> bool:
	return main.funktionen != null and main.funktionen.aufhieb.stand("graben").has("s%d" % k) and not k in main.prog.get("schaetze", [])


## Host: Spieler s macht die Kiste auf, mit [E] oder mit der Axt (aufhieb.gd)
func schatz_heben(k: int, s: int) -> void:
	if not kiste_da(k):
		return
	main.funktionen.aufhieb.auf("s%d" % k, [["taler", 9], ["juwel", 2], ["gold", 1]], s)
	var l: Array = main.prog.get("schaetze", [])
	l.append(k)
	main.prog["schaetze"] = l
	var m: float = main.zone_value(maxi(BILD_ZONES[k], main.unlocked_zone)) * 100.0 * main.lohn_mult()
	main.money += m
	main._give_alle({"juwel": 2, "gold": 1})
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "SCHATZ! %s hat ihn ausgegraben: %s Geld, und jeder bekommt 2 Juwelen und 1 Goldene Frucht (%d/%d)." % [main._pname(s), main.fmt(m), l.size(), BILD_ZONES.size()])


@rpc("authority", "call_local", "reliable")
func schatz_fx(k: int) -> void:
	if headless:
		return
	var p := schatz_pos(k)
	main.chips(p + Vector3(0, 0.5, 0), Color(0.45, 0.3, 0.18), 30)
	main.play_sfx("erde", p, 2.0)
	main.funktionen.aufhieb.springt("s%d" % k)


@rpc("any_peer", "call_local", "reliable")
func req_stern(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= STERNBILDER.size():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, WARTE_POS, 3.0):
		return
	if not main.is_night():
		return
	var l: Array = main.prog.get("sternbilder", [])
	if i in l:
		return
	l.append(i)
	main.prog["sternbilder"] = l
	var m: float = main.zone_value(main.unlocked_zone) * 30.0 * main.lohn_mult()
	main.money += m
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat ein Sternbild entdeckt: %s (%d/%d)! +%s Geld." % [main._pname(s), STERNBILDER[i].name, l.size(), STERNBILDER.size(), main.fmt(m)])


# ---------------------------------------------------------------- Ablauf

var _takt := 0.0

func _process(delta: float) -> void:
	_takt += delta
	if _takt >= 0.15 and main.in_game:
		if multiplayer.is_server() and not main.prog.is_empty():
			_rueck_takt(_takt)
		_takt = 0.0
	if headless or not main.in_game:
		return
	var t := Time.get_ticks_msec() * 0.001
	if opa and opa.get_child_count() > 0:
		opa.get_child(0).rotation.x = sin(t * 0.9) * 0.02  # atmet / wippt


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var pp := Vector2(pos.x, pos.z)
	var op := opa_pos()
	if pp.distance_to(Vector2(op.x, op.z)) < 2.4:
		return ["gesch", "opa"]
	if pp.distance_to(Vector2(WARTE_POS.x, WARTE_POS.z)) < 3.0 or (pos.y > 2.0 and pp.distance_to(Vector2(WARTE_POS.x, WARTE_POS.z)) < 2.0):
		return ["gesch", "warte"]
	for k in BILD_ZONES.size():
		if BILD_ZONES[k] > main.unlocked_zone:
			continue
		var b := bild_pos(k)
		if pp.distance_to(Vector2(b.x, b.z)) < 2.8:
			return ["gesch", "bild", k]
		var x := schatz_pos(k)
		if pp.distance_to(Vector2(x.x, x.z)) < 1.8 and not k in main.prog.get("schaetze", []):
			return ["gesch", "schatz", k]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"opa":
			return "[E] Opa Ewald zuhören" + ("  (Lagerfeuer-Geschichte!)" if main.is_night() else "")
		"warte":
			return "[E] Durchs Fernrohr schauen" if main.is_night() else "Sternwarte: nachts kommen die Sterne raus"
		"bild":
			return "[E] Höhlenmalerei anschauen"
		"schatz":
			return "[E] Schatzkiste aufmachen" if kiste_da(int(t[2])) else "[E] Hier graben!" if int(t[2]) in main.prog.get("bilder", []) else "Ein X im Boden... (Höhlenmalerei in der Nähe zuerst finden)"
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"opa":
			opa_tab = 4 if main.funktionen.opaaxt.bereit(main._pname(main._my_id())) else (3 if main.is_night() else 0)
			tale_i = randi() % TALES.size()
			main.open_overlay("opa")
		"warte":
			if main.is_night():
				star_sel.clear()
				warte.durchschauen()
			else:
				main.notify_local("Am Tag sieht man keine Sterne. Komm nachts wieder!")
		"bild":
			var k := int(t[2])
			req_bild.rpc_id(1, k)
			main.open_overlay("bild")
			main.set_meta("bild_k", k)
		"schatz":
			req_schatz.rpc_id(1, int(t[2]))


# ---------------------------------------------------------------- Fenster

func fill_opa() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "OPA EWALD"
	var body: VBoxContainer = main.overlay_body
	var me: String = main.local_player.player_name if main.local_player else ""
	g.reiter(body, ["Kapitel", "Auftrag", "Abzeichen", "Lagerfeuer", "Opas Axt"], opa_tab, func(i: int):
		opa_tab = i
		main._fill_overlay())
	match opa_tab:
		0:
			var read: Array = _list("kapitel", me)
			g.kachel(body, "mw_baum", main.guistil.GOLD, "Der Riese hinter dem Wald", main.draussen.megawelt.opa_satz(), [])
			for i in KAPITEL.size():
				var open: bool = main.unlocked_zone >= int(KAPITEL[i][0])
				g.kachel(body, "f_buch", main.guistil.GOLD, KAPITEL[i][1] + ("  ✓" if i in read else ""), KAPITEL[i][2] if open else "Opa erzählt es dir ab Zone %d." % int(KAPITEL[i][0]), [], "card" if open else "card_off")
				if open and not i in read:
					req_kapitel.rpc_id(1, i)
		1:
			var q := quest()
			var k: PanelContainer = g.kachel(body, "tool0", main.guistil.GOLD, quest_satz(q), quest_hilfe(q), [])
			g.balken(g.spalte(k), int(q.n), quest_need(q), "%d / %d" % [int(q.n), quest_need(q)])
			var ra: GridContainer = g.raster(body)
			g.kachel(ra, "item_gold", main.guistil.GOLD, "Belohnung", "[b]%s Geld[/b]" % main.fmt(quest_lohn(q)), [])
			g.kachel(ra, "auftrag", main.guistil.GOLD, "%d Aufträge geschafft" % int(main.prog.get("quests_done", 0)), "Danach denkt sich Opa etwas Neues aus.", [])
			g.hinweis(body, "Was das ganze Team macht, zählt mit.")
		2:
			var n := 0
			var ra: GridContainer = g.raster(body)
			for b in BADGES:
				var has := badge_has(b[0], me)
				n += 1 if has else 0
				g.kachel(ra, "f_stern", main.guistil.GOLD, b[1], b[2], [], "card_max" if has else "card_off")
			main.overlay_title.text = "ABZEICHEN  %d / %d" % [n, BADGES.size()]
			g.hinweis(body, "Höhlenmalereien %d/8  ·  Schätze %d/8  ·  Sternbilder %d/6" % [main.prog.get("bilder", []).size(), main.prog.get("schaetze", []).size(), main.prog.get("sternbilder", []).size()])
		4:
			main.funktionen.opaaxt.fenster(body)
		3:
			if not main.is_night():
				g.kachel(body, "opa", main.guistil.GOLD, "Komm heute Nacht wieder", "Geschichten gibt es, wenn es dunkel ist und das Feuer knistert.", [], "card_off")
				return
			var v: VBoxContainer = g.blatt(body)
			g.absatz(v, "\"" + TALES[tale_i] + "\"", 20)
			var r2: HBoxContainer = main._row(v)
			g.knopf(r2, "Danke, Opa!", not main.has_buff("geschichte"), func():
				req_tale.rpc_id(1)
				main.open_overlay(""))
			g.knopf(r2, "Noch eine!", true, func():
				tale_i = (tale_i + 1) % TALES.size()
				main._fill_overlay())
			g.hinweis(body, "Bedank dich, dann hast du 5 Minuten lang +5 % Schaden.")


func fill_bild() -> void:
	var g: Node = main.guistil
	var k: int = int(main.get_meta("bild_k", 0))
	main.overlay_title.text = "HÖHLENBILD  %d / 8" % (k + 1)
	var body: VBoxContainer = main.overlay_body
	var v: VBoxContainer = g.blatt(body)
	var tr := TextureRect.new()
	tr.texture = _ocker("mal_%d" % k)
	tr.custom_minimum_size = Vector2(260, 260)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	v.add_child(tr)
	g.absatz(v, BILD_TEXT[k], 19)
	var dug: bool = k in main.prog.get("schaetze", [])
	g.kachel(body, "item_karte", main.guistil.GOLD, "Schon ausgegraben" if dug else "Hier liegt noch etwas", "Den Schatz habt ihr schon." if dug else "Folge den Pfeilen am Boden und grab beim X.", [], "card_off" if dug else "card_max")
	if not dug:
		main.funktionen.wegvogel.zeig(schatz_pos(k))


func fill_sterne() -> void:
	warte.fuellen(STERNBILDER, star_sel)


## --selftest (Update 178): jede Art lässt sich schaffen, in Zone 1 kommt danach "Öffnet Zone 2", eine neue Zone fängt neu an
func selbsttest_auftrag() -> Array:
	var f := []
	for k in BILD_TEXT.size():
		if main.icon_tex("mal_%d" % k) == null:
			f.append("Höhlenbild %d fehlt" % k)
	var alt := [main.prog.get("quest", {}), main.prog.get("quests_done", 0), main.money, main.unlocked_zone]
	main.unlocked_zone = 1
	main.prog["quest"] = {"z": 1, "n": 0}  # alter Spielstand ohne "k"
	if quest_need(quest()) != 17 or quest_lohn(quest()) != main.zone_value(1) * 60.0 * main.lohn_mult():
		f.append("auftrag Zone 1 %s" % [quest()])
	for a in AUFTRAEGE:
		var k := int(quest().get("k", 0))
		auftrag("quatsch", 999)
		if quest_satz(quest()).contains("%"):
			f.append("auftrag satz %s" % a[0])
		auftrag(a[0], quest_need(quest()))
		if int(quest().get("k", 0)) != k + 1:
			f.append("auftrag %s nicht geschafft" % a[0])
	if not quest_zu_zone(quest()):
		f.append("auftrag nach allen Arten will Opa Zone 2 sehen")
	auftrag("zone", 1)
	main.unlocked_zone = 2
	if quest() != {"z": 2, "n": 0, "k": 0, "soll": 57, "mal": 3} or quest_zu_zone({"z": 2, "k": 99}):
		f.append("auftrag neue Zone %s" % [quest()])
	for k in AUFTRAEGE.size():  # Runde 210: jeder Auftrag sagt, wie er geht, und der schwerste bleibt klein
		if quest_hilfe({"z": 2, "k": k}) == "" or (AUFTRAEGE[k][0] == "domino" and _auftrag_neu(2, k * 2).soll != 2):
			f.append("auftrag Hilfe oder Menge %s" % [_auftrag_neu(2, k)])
	# Update 214: die bunten wechseln sich ab, jede Zone fängt mit einem anderen an, keiner braucht mehr Platz oder sagt nicht, wie er geht
	var gesehen := {}
	for z in range(2, 26):
		main.unlocked_zone = z
		main.prog["quest"] = _auftrag_neu(z, 1)
		for i in 2:
			var b := quest()
			gesehen[b.b] = true
			if quest_satz(b).contains("%") or quest_hilfe(b) == "" or int(b.soll) != int(BUNT[int(b.b) - 1][1]):
				f.append("auftrag bunt %s" % [b])
			auftrag(quest_art(b)[0], quest_need(b))
			auftrag(quest_art(quest())[0], quest_need(quest()))
	if gesehen.size() != BUNT.size():
		f.append("auftrag: nur %s von %d bunten" % [gesehen.keys(), BUNT.size()])
	var lp: Node3D = main.local_player
	main.prog["quest"] = _auftrag_neu(25, 3)
	main.prog.quest["b"] = 2
	main.prog.quest["n"] = 1
	var wo_alt: Vector3 = lp.global_position
	_rueck_alt.clear()
	_rueck_takt(0.15)
	lp.global_position += Basis(Vector3.UP, lp.yaw) * Vector3(0, 0, 0.6)
	_rueck_takt(0.15)
	var hinten := rueckwaerts(lp)
	lp.global_position = wo_alt
	_rueck_takt(0.15)
	if not hinten or rueckwaerts(lp):
		f.append("auftrag rückwärts %s %s" % [hinten, rueckwaerts(lp)])
	# Runde 209: Angefangenes bleibt beim Öffnen einer Zone, alte Spielstände behalten Menge und Lohn, eine neue Runde fängt neu an
	for x in [[{"z": 2, "n": 5, "k": 0, "soll": 57, "mal": 3}, 3, {"z": 3, "n": 5, "k": 0, "soll": 57, "mal": 3}], [{"z": 2, "n": 7, "k": 2}, 2, {"z": 2, "n": 7, "k": 2, "soll": 60, "mal": 1}],
			[{"z": 2, "n": 30, "k": 4}, 2, {"z": 2, "n": 30, "k": 4, "soll": 40, "mal": 1}], [{"z": 9, "n": 5, "k": 1, "soll": 75, "mal": 3}, 1, {"z": 1, "n": 0, "k": 0, "soll": 17, "mal": 1}]]:
		main.prog["quest"] = x[0]
		main.unlocked_zone = x[1]
		if quest() != x[2]:
			f.append("auftrag Übergang %s statt %s" % [quest(), x[2]])
	main.prog["quest"] = alt[0]
	main.prog["quests_done"] = alt[1]
	main.money = alt[2]
	main.unlocked_zone = alt[3]
	return f
