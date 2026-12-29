extends "res://zielmodul.gd"
## Runde 215: drei Dorffeste im Camp, dazu Deko an jeder Laterne. Wann gefeiert wird, sagt feste.gd (echter Kalender, sonst Spieltage).
## - Halloween: an acht Türen steht ein Kürbis. [E] klopft an: Süßes oder ein harmloser Streich. Fünf Türen: Kürbis-König Karlheinz.
## - Laternenfest: die Lampions an den Laternen sind dunkel. Wer vorbeigeht, zündet sie an, jeder spielt den nächsten Ton vom Laternenlied,
##   und immer mehr Affen laufen hinterher. Zwanzig Lampions: Mond-Laterne Luna.
## - Sommerfest: Wasserbomben auf Melonenmänner (campwurf.gd), dafür gibt es den Melonen-Hai.
## Die ganze Deko ist EIN Netz (MultiMesh), also ein Zeichenaufruf. Im Winter hängen dort Kränze mit Lichtern.
## Nichts davon steht im Spielstand, nur das Andenken (schmuckplatz.gd).

const LP := preload("res://lagerplan.gd")
const FIGUREN := preload("res://figuren.gd")
const GLB := "res://models/camp215.glb"
## Fest: [Modell, Platz an der Laterne, Lied in main.juke.SONGS, Ansage]
const FESTE := {
	"halloween": ["FestKuerbis", Vector3(0.42, 0.0, 0.0), 14, "Heute ist Halloween im Camp! An den Türen mit Kürbis klopft ihr an: Süßes oder Saures."],
	"laternenfest": ["FestLampion", Vector3(0.44, 1.95, 0.0), 19, "Heute ist Laternenfest! Geht an den Laternen vorbei, dann gehen die Lampions an. Und schaut mal, wer euch nachläuft."],
	"sommerfest": ["FestBlume", Vector3(0.0, 0.3, 0.0), 12, "Heute ist Sommerfest! Am Platz stehen Bottiche mit Wasserbomben. Die Melonenmänner haben sich freiwillig gemeldet."],
	"winter": ["FestKranz", Vector3(0.0, 1.45, 0.0), -1, ""],
}
const TUER_SOLL := 5      # am Anfang stehen weniger Häuser, dann reichen alle
const LAMPION_SOLL := 20
const KOPF_S := 45.0
## Tür: [Ort, Süßes, Saures]
const TUEREN := [
	["Taverne", "Trude: Ein Bonbon für dich. Schmeckt nach Socke. Nein, war ein Scherz!", "Trude: Buh! So. Und jetzt spült ihr alle Krüge."],
	["Halle", "Aus der Tür rollt ein Bonbon. Volltreffer!", "Es klingelt, es blinkt, es kommt: ein Kürbis."],
	["Museum", "Ein Bonbon von 1802. Es ist noch gut, sagt das Schild.", "Die Mumie ist nur Holger. Holger hat eine Erkältung."],
	["garage", "Ein Bonbon, und es riecht nur ein bisschen nach Öl.", "Tut mir leid, die Bonbons sind gerade in der Werkstatt."],
	["rucksack", "Ein Bonbon mit drei Seitentaschen. Bitte sehr!", "Huch, mein Rucksack hat euch angebellt."],
	["huette", "Die Helfer haben zusammengelegt: ein Bonbon.", "Die Helfer sagen, sie haben Feierabend. Buh."],
	["Tierhaus", "Ein Bonbon! Es wurde nur einmal kurz angeleckt.", "Hier wohnt der Schreck der Nacht. Er heißt Flauschi."],
	["erfinder", "Meine Bonbon-Maschine funktioniert! Schnell, bevor sie es merkt.", "Meine Grusel-Maschine funktioniert leider auch."],
]
const LAMPION := [Color(1.0, 0.32, 0.22), Color(1.0, 0.72, 0.16), Color(0.3, 0.75, 0.4), Color(0.35, 0.6, 1.0), Color(0.95, 0.45, 0.75)]
const MELODIE := [0, 4, 7, 7, 9, 7, 4, 0, 2, 4, 5, 5, 4, 2, 0, 4, 7, 12, 9, 7]
const SHADER := "shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform float nacht = 0.0;
void fragment() {
	float glut = clamp((1.0 - COLOR.a) * 1.6, 0.0, 1.0);
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * glut * mix(0.25, 1.5, nacht);
	ROUGHNESS = 1.0;
}"

var an := ""                   # was gerade an den Laternen hängt
var fest := ""                 # welches Dorffest läuft ("" = keins)
var deko: MultiMeshInstance3D
var stoff: ShaderMaterial
var netz_alt := {}
var lampen: Array = []         # Transform3D der Laternen, an denen etwas hängt
var tueren: Array = []         # [Tür-Nummer, Ort vom Kürbis, Ort der Tür]
var geklopft := {}             # Host: Nummer -> {Tür: 1}
var meine := {}                # wo ich schon geklopft habe
var licht: Array = []          # Laternenfest: Nummern der brennenden Lampions
var fertig := false
var affen: Array = []          # {f: Figur, t}
var spur: Array = []           # Weg vom Anführer
var fuehrer := 0
var musik_t := 12.0
var acc := 0.0
var schau := 0.0
var senden := 0.0
var blase: Label3D
var blase_t := 0.0
var koepfe: Array = []         # [Kürbis auf dem Kopf, Sekunden]
var stoecke := {}              # Spieler-Nummer -> Laternenstock


func offen() -> bool:
	return true


func soll() -> String:
	var k: String = main.feste.feiertag()
	if k in ["halloween", "laternenfest", "sommerfest"]:
		return k
	return "winter" if k in ["advent", "weihnachten"] or fk.campjahr.jahreszeit() == 3 else ""


func bauen() -> void:
	node = Node3D.new()
	node.name = "DorfFest"
	main.add_child(node)
	if not headless:
		blase = fk.blase(node, 2.6)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	acc -= delta
	if acc < 0.0:
		acc = 1.0
		if soll() != an:
			_umbau()
		if stoff:
			stoff.set_shader_parameter("nacht", clampf(0.5 + 2.0 * cos(main.day_time * TAU), 0.0, 1.0))
	if host() and fest != "":
		_host(delta)
	if headless or main.local_player == null:
		return
	if blase_t > 0.0:
		blase_t -= delta
		blase.visible = blase_t > 0.0
	for i in range(koepfe.size() - 1, -1, -1):
		koepfe[i][1] -= delta
		if koepfe[i][1] <= 0.0 or not is_instance_valid(koepfe[i][0]):
			if is_instance_valid(koepfe[i][0]):
				koepfe[i][0].queue_free()
			koepfe.remove_at(i)
	if fest == "laternenfest" or not affen.is_empty():
		_umzug(delta)


# ---------------------------------------------------------------- Deko

## Ein Modell aus camp215 als EIN Netz mit einem Stoff: alle Farben sitzen an den Ecken, was leuchtet, hat wenig Deckkraft (der Shader macht Glut daraus)
func netz(name_: String) -> Mesh:
	if stoff == null:
		var sh := Shader.new()
		sh.code = SHADER
		stoff = ShaderMaterial.new()
		stoff.shader = sh
	if not netz_alt.has(name_):
		var me: ArrayMesh = main.campschmuck._backen([[main.glb_mesh(GLB, name_), Transform3D()]], true, {"LichtWarm": Color(1.0, 0.72, 0.28, 0.3), "LichtMond": Color(1.0, 0.86, 0.42, 0.3), "Lampion": Color(1.0, 1.0, 1.0, 0.3)})
		me.surface_set_material(0, stoff)
		netz_alt[name_] = me
	return netz_alt[name_]


func _umbau() -> void:
	an = soll()
	fest = an if an != "winter" else ""
	geklopft.clear()
	meine.clear()
	licht.clear()
	tueren.clear()
	spur.clear()
	fertig = false
	musik_t = 12.0
	for a in affen:
		a.f.n.queue_free()
	affen.clear()
	for p in stoecke.values():
		if is_instance_valid(p):
			p.queue_free()
	stoecke.clear()
	if fest == "halloween":
		_tueren_suchen()
	lampen = main.viertel.laternen_weg + main.viertel.laternen_fest if main.viertel else []
	if fest != "" and host() and main.in_game:
		main._send_team(0, FESTE[fest][3])
	if headless:
		return
	if deko == null:
		deko = MultiMeshInstance3D.new()
		deko.name = "FestDeko"
		deko.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(deko)
	deko.visible = an != ""
	if an == "":
		return
	var e: Array = FESTE[an]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = netz(e[0])
	mm.instance_count = lampen.size() + tueren.size()
	for i in lampen.size():
		mm.set_instance_transform(i, (lampen[i] as Transform3D) * Transform3D(Basis(Vector3.UP, i * 1.7 if an == "halloween" else 0.0), e[1]))
		mm.set_instance_color(i, _farbe(i))
	for i in tueren.size():
		mm.set_instance_transform(lampen.size() + i, Transform3D(Basis(Vector3.UP, LP.dreh(TUEREN[tueren[i][0]][0])).scaled(Vector3.ONE * 1.7), tueren[i][1]))
		mm.set_instance_color(lampen.size() + i, Color.WHITE)
	deko.multimesh = mm


## Dunkle Lampions sind blass und leuchten nicht (Deckkraft über 1 löscht die Glut im Shader)
func _farbe(i: int) -> Color:
	if an != "laternenfest":
		return Color.WHITE
	var c: Color = LAMPION[i % LAMPION.size()]
	return c.srgb_to_linear() if i in licht or fertig else Color(0.3, 0.3, 0.36, 4.0)


func tuer_soll() -> int:
	return mini(TUER_SOLL, tueren.size())


## Vor jeder Tür rechts oder links ein freier Fleck für den Kürbis. Gleich auf jedem Rechner
func _tueren_suchen() -> void:
	for nr in TUEREN.size():
		var k: String = TUEREN[nr][0]
		if main.baustellen.zu(k):
			continue
		var b := Basis(Vector3.UP, LP.dreh(k))
		var vorn := LP.ort(k) + b * Vector3(0, 0, -float(LP.PLAN[k][4]) * 0.5)
		for x in [1.7, -1.7, 2.2, -2.2, 2.8, -2.8, 3.4, -3.4]:
			var p: Vector3 = vorn + b * Vector3(x, 0, -0.7)
			if not LP.auf_strasse(p, 0.2) and main.lplan.flaeche(p, "", 0.2) == "" and not main.lplan.deko_nah(p, 0.4) and not LP.schild_nah(p, 0.8):
				tueren.append([nr, p, vorn])
				break


# ---------------------------------------------------------------- Host

func _host(d: float) -> void:
	musik_t -= d
	if musik_t <= 0.0:
		musik_t = 300.0
		_musik()
	if fest != "laternenfest":
		return
	schau -= d
	if schau > 0.0:
		return
	schau = 0.25
	for p in main.players_node.get_children():
		if fertig or p.global_position.distance_to(LP.MITTE) > 85.0:
			continue
		for i in lampen.size():
			if not i in licht and main._flat(p.global_position).distance_to((lampen[i] as Transform3D).origin) < 3.4:
				licht.append(i)
				licht_fx.rpc(licht, int(p.peer_id))
				if licht.size() == LAMPION_SOLL:
					_geschafft("mond", "Der Umzug ist komplett, das ganze Dorf leuchtet!")
					umzug_fertig.rpc()
				break
	senden -= 0.25
	if senden <= 0.0 and not licht.is_empty():   # wer später kommt, sieht die Lichter auch
		senden = 8.0
		licht_still.rpc(licht, fertig)


## Ist jemand am Platz und die Band hat frei, spielt sie das Lied zum Fest
func _musik() -> void:
	var nr: int = FESTE[fest][2]
	if main.band_pause() or (main.juke.playing and not main.juke.auto) or fk.konzert.phase != "":
		return
	if not main.players_node.get_children().any(func(p): return p.global_position.distance_to(LP.MITTE) < 70.0):
		musik_t = 20.0
		return
	var l: Dictionary = main.juke.SONGS[nr]
	main.play_song_z.rpc(l.t, main.juke.SATZ.packen(main.juke.text_notes(l.n, l.bpm)), "Fritz", 0)


func _geschafft(ding: String, satz: String) -> void:
	main.money += fk.preis(4.0) * fk.tageslohn("dorffest_" + ding)
	var neu: bool = fk.schmuckplatz.geben(ding)
	main._send_team(0, tr(satz) + " " + (tr("Als Andenken gibt es: %s!") % tr(fk.schmuckplatz.DINGE[ding][0]) if neu else tr("Das war schön. Gleich nochmal!")))


@rpc("any_peer", "call_local", "reliable")
func req_klopf(nr: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	var t: Array = tueren.filter(func(x): return x[0] == nr)
	if not host() or fest != "halloween" or p == null or t.is_empty() or main._flat(p.global_position).distance_to(t[0][1]) > 6.0:
		return
	var da: Dictionary = geklopft.get_or_add(s, {})
	if da.has(nr):
		return
	da[nr] = 1
	var suess := randf() < 0.6
	if suess:
		main._give(s, "banane", 1)
	klopf_fx.rpc(nr, s, suess, da.size())
	if da.size() == tuer_soll():
		_geschafft("kuerbis", "Alle Türen geschafft! Karlheinz ist beeindruckt.")


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func klopf_fx(nr: int, wer: int, suess: bool, n: int) -> void:
	if headless or main.local_player == null:
		return
	if wer == main._my_id():
		meine[nr] = 1
	var t: Array = tueren.filter(func(x): return x[0] == nr)
	var p = main._player(wer)
	if t.is_empty():
		return
	var o: Vector3 = t[0][2]
	main.play_sfx("klopf", o + Vector3(0, 1.2, 0), 2.0)
	await get_tree().create_timer(0.6).timeout
	if not is_instance_valid(main.local_player):
		return
	main.play_sfx("tuer", o, -3.0)
	blase.position = o + Vector3(0, 2.7, 0)
	blase.text = tr(TUEREN[nr][1 if suess else 2])
	blase.visible = true
	blase_t = 5.0
	if suess:
		var b: MeshInstance3D = fk.teil(main, "camp215", "Bonbon", o + Vector3(0, 1.4, 0), 0.0, 1.4)
		var hin: Vector3 = p.global_position + Vector3(0, 1.2, 0) if p else o
		var tw := b.create_tween()
		tw.tween_method(func(k: float): b.position = (o + Vector3(0, 1.4, 0)).lerp(hin, k) + Vector3(0, sin(k * PI) * 1.2, 0), 0.0, 1.0, 0.8)
		tw.parallel().tween_property(b, "rotation:z", TAU * 2.0, 0.8)
		tw.tween_callback(b.queue_free)
		main.play_sfx("funkeln", o, -6.0, 1.2)
	elif p and p.head and p.head.get_node_or_null("KuerbisKopf") == null:
		var k: MeshInstance3D = main.funktionen.teil(p.head, "camp215", "FestKuerbis", Vector3(0, -0.12, 0), 0.0, 1.35)
		k.mesh = netz("FestKuerbis")
		k.name = "KuerbisKopf"
		koepfe.append([k, KOPF_S])
		main.chips(p.global_position + Vector3(0, 2.0, 0), Color(1.0, 0.55, 0.1), 20)
		main.play_sfx("boing", p.global_position, -4.0, 0.8)
	if wer == main._my_id():
		main.float_text(main.local_player.global_position + Vector3(0, 2.6, 0), tr("%d von %d Türen") % [n, tuer_soll()] if n <= tuer_soll() else tr("Noch eine Tür!"), Color(1.0, 0.7, 0.25), 60)


@rpc("authority", "call_local", "reliable")
func licht_fx(l: Array, wer: int) -> void:
	fuehrer = wer
	licht = l.duplicate()
	if headless or deko == null or fest != "laternenfest" or deko.multimesh == null:
		return
	var i: int = l[-1]
	if i >= lampen.size():
		return
	deko.multimesh.set_instance_color(i, _farbe(i))
	var o: Vector3 = lampen[i].origin + Vector3(0, 1.8, 0)
	main.play_sfx("marimba", o, 2.0, pow(2.0, MELODIE[(l.size() - 1) % MELODIE.size()] / 12.0))
	main.chips(o, LAMPION[i % LAMPION.size()], 10)
	if l.size() <= LAMPION_SOLL:
		main.float_text(o + Vector3(0, 1.0, 0), "%d/%d" % [l.size(), LAMPION_SOLL], LAMPION[i % LAMPION.size()], 60)


@rpc("authority", "call_remote", "reliable")
func licht_still(l: Array, alles: bool) -> void:
	if l == licht and alles == fertig:
		return
	licht = l.duplicate()
	fertig = alles
	_neu_faerben()


@rpc("authority", "call_local", "reliable")
func umzug_fertig() -> void:
	fertig = true
	_neu_faerben()
	if headless or main.local_player == null:
		return
	main.play_sfx("applaus", main.local_player.global_position, -2.0)
	for i in 4:
		main._firework_launch(LP.MITTE + Vector3(cos(i * 1.6) * 20.0, 0, sin(i * 1.6) * 20.0))


func _neu_faerben() -> void:
	if headless or fest != "laternenfest" or deko == null or deko.multimesh == null:
		return
	for i in lampen.size():
		deko.multimesh.set_instance_color(i, _farbe(i))


## Affen mit Laternen laufen dem hinterher, der zuletzt ein Licht angezündet hat: nach 2, 6 und 12 Lampions einer mehr
func _umzug(delta: float) -> void:
	var p = main._player(fuehrer)
	var soll_n := 0
	if fest == "laternenfest" and p and p.global_position.distance_to(LP.MITTE) < 85.0:
		soll_n = [2, 6, 12].filter(func(x): return licht.size() >= x).size()
	while affen.size() > soll_n:
		var a: Dictionary = affen.pop_back()
		main.chips(a.f.n.position + Vector3(0, 0.6, 0), Color(0.6, 0.45, 0.3), 10)
		a.f.n.queue_free()
	for pl in main.players_node.get_children():
		var id := int(pl.peer_id)
		var dabei: bool = fest == "laternenfest" and not licht.is_empty() and pl.global_position.distance_to(LP.MITTE) < 85.0
		if dabei and not is_instance_valid(stoecke.get(id)):
			stoecke[id] = _stock(pl.model, Vector3(0.34, 0.95, -0.25))
		elif not dabei and is_instance_valid(stoecke.get(id)):
			stoecke[id].queue_free()
			stoecke.erase(id)
	if soll_n == 0:
		return
	var o: Vector3 = main._flat(p.global_position)
	if spur.is_empty() or spur[0].distance_to(o) > 0.3:
		if not spur.is_empty() and spur[0].distance_to(o) > 8.0:
			spur.clear()
		spur.push_front(o)
		spur.resize(mini(spur.size(), 40))
	while affen.size() < soll_n:
		var f := FIGUREN.bauen(main, main, "affe", spur[-1], 0.0, 0, "Hut_spaeher")
		f.n.set_meta("darf_rein", true)
		f.n.name = "UmzugAffe%d" % affen.size()
		_stock(f.k, Vector3(0.3, 0.72, -0.2))
		main.chips(spur[-1] + Vector3(0, 0.6, 0), Color(1.0, 0.8, 0.3), 14)
		main.play_sfx("kicher", spur[-1], -6.0)
		affen.append({"f": f, "t": affen.size() * 1.3})
	for i in affen.size():
		var f: Dictionary = affen[i].f
		var ziel: Vector3 = spur[mini(spur.size() - 1, 6 + i * 5)]
		var weg: Vector3 = main._flat(ziel - f.n.position)
		var geht := weg.length() > 0.15
		if geht:
			f.n.position += weg.limit_length(minf(weg.length() * 3.0, 9.0) * delta)
			f.n.rotation.y = lerp_angle(f.n.rotation.y, atan2(-weg.x, -weg.z), minf(1.0, delta * 8.0))
		affen[i].t += delta * (9.0 if geht else 2.0)
		var s := sin(float(affen[i].t))
		f.k.position.y = absf(s) * (0.12 if geht else 0.03)
		f.k.rotation.z = s * 0.07
		f.arm_r.rotation.x = 1.3
		if f.get("bein_l"):
			f.bein_l.rotation.x = s * 0.6 * float(geht)
			f.bein_r.rotation.x = -s * 0.6 * float(geht)


func _stock(an_: Node3D, wo: Vector3) -> Node3D:
	var st: MeshInstance3D = fk.teil(an_, "camp215", "UmzugStock", wo)
	var l := MultiMeshInstance3D.new()   # gleiches Netz und gleicher Stoff wie an den Laternen
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = netz("FestLampion")
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3.ZERO))
	mm.set_instance_color(0, LAMPION[randi() % LAMPION.size()].srgb_to_linear())
	l.multimesh = mm
	l.position = Vector3(0, 0.2, -0.65)
	l.visibility_range_end = 50.0
	st.visibility_range_end = 50.0
	st.add_child(l)
	return st


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	for t in tueren:
		if fk.schaut(t[1] + Vector3(0, 0.6, 0), 3.8, 0.84):
			return ["tuer", t[0]]
	return []


func prompt(t: Array) -> String:
	return "Hier hast du heute schon geklopft." if meine.has(t[1]) else "[E] Anklopfen: Süßes oder Saures!"


func use(t: Array) -> void:
	if t[0] == "tuer" and not meine.has(t[1]):
		req_klopf.rpc_id(1, t[1])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var fe: Node = main.feste
	for x in [[10, 20, "halloween"], [11, 2, "halloween"], [11, 3, "laternenfest"], [11, 16, "laternenfest"], [11, 17, ""], [7, 10, "sommerfest"], [7, 25, ""], [12, 25, "weihnachten"], [12, 18, "geburtstag"]]:
		if fe.am_tag(x[0], x[1]) != x[2]:
			f.append("dorffest %d.%d. ist %s" % [x[1], x[0], fe.am_tag(x[0], x[1])])
	for t in 24:   # Spieltage liegen in der passenden Jahreszeit
		var k: String = fe.spielfest(t)
		if k != "" and t / 3 % 4 != {"sommerfest": 1, "halloween": 2, "laternenfest": 2}[k]:
			f.append("dorffest %s in falscher Jahreszeit" % k)
	var lp = main.local_player
	var war: Array = [main.get_meta("fest_test") if main.has_meta("fest_test") else null, lp.global_position, main.prog.get("schmuck_da")]
	main.prog["schmuck_da"] = []
	main.set_meta("fest_test", "halloween")
	_umbau()
	if tueren.size() < TUER_SOLL + 1:
		f.append("dorffest nur %d Türen" % tueren.size())
	for i in mini(TUER_SOLL, tueren.size()):
		lp.global_position = tueren[i][1]
		req_klopf(tueren[i][0])
		req_klopf(tueren[i][0])
	if geklopft.get(1, {}).size() != TUER_SOLL or not fk.schmuckplatz.hat("kuerbis"):
		f.append("dorffest Klopfen %s" % geklopft)
	main.set_meta("fest_test", "laternenfest")
	_umbau()
	for i in mini(LAMPION_SOLL + 1, lampen.size()):
		lp.global_position = lampen[i].origin
		schau = 0.0
		_host(0.01)
	if licht.size() < LAMPION_SOLL or not fertig or not fk.schmuckplatz.hat("mond"):
		f.append("dorffest Umzug %d von %d Lampions" % [licht.size(), lampen.size()])
	lp.global_position = war[1]
	if war[0] == null:
		main.remove_meta("fest_test")
	else:
		main.set_meta("fest_test", war[0])
	if war[2] == null:
		main.prog.erase("schmuck_da")
	else:
		main.prog["schmuck_da"] = war[2]
	_umbau()
	return f


func posen() -> void:
	for k in ["halloween", "laternenfest", "sommerfest", "winter"]:
		main.shot_posen.append(["fest_" + k, func():
			main.day_time = 0.78 if k != "sommerfest" else 0.45
			main.set_meta("fest_test", k if k != "winter" else "")
			main.prog["klima"] = {"tage": 10 if k == "winter" else 0}
			main._pose(LP.MITTE + Vector3(12, 0.1, -30), LP.MITTE + Vector3(45, 0, -30), 0.02)
			await get_tree().create_timer(1.6).timeout
			if k == "laternenfest":
				licht = range(lampen.size())
				licht_fx(licht, 1)
				_neu_faerben()
				for i in 40:
					spur.append(LP.MITTE + Vector3(14 + (40 - i) * 0.15, 0, -30))
			await get_tree().create_timer(1.6).timeout])
	main.shot_posen.append(["fest_tuer", func():
		main.day_time = 0.78
		main.set_meta("fest_test", "halloween")
		await get_tree().create_timer(1.4).timeout
		if not tueren.is_empty():
			var t: Array = tueren[0]
			var weg := Basis(Vector3.UP, LP.dreh(TUEREN[t[0]][0])) * Vector3(0, 0, -1)
			main._pose(t[1] + weg * 3.4 + Vector3(0, 0.1, 0), t[1] + Vector3(0, 0.8, 0), 0.05)
			klopf_fx(t[0], 1, true, 1)
			await get_tree().create_timer(1.2).timeout])
