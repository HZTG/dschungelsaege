extends "res://einfallort.gd"
## Update 168 (w_40) Flaschenpost: ein Bach in Zone 3 fließt bis zum Meer. [E] am Pult: Frage aussuchen, Flasche werfen.
## Zwei Tage später liegt die Antwort im Bach. Alles ausgedacht, kein Internet: die Briefe stehen in dieser Datei (Antwort auf die Frage + ein Stück
## einer Geschichte, die immer weiter geht). Alle im Team teilen sich die eine Flasche, der Host zählt.
## Daten: prog.flasche {n gelesene Briefe, b [Frage je Brief], frage, tag, ph "" | "weg" | "da", von}

const PLATZ := AABB(Vector3(-4.2, 0, -5.5), Vector3(8.4, 2.6, 7.6))
const ZONE := 3
const TAGE := 2
const PULT := Vector3(-2.3, 0, -2.2)
const FRAGEN := ["Wer bist du?", "Wie ist das Wetter bei dir?", "Was gab es heute zu essen?", "Kennst du einen Witz?", "Gibt es bei dir auch Affen?"]
const ANTWORT := [
	["Wer ich bin? Ich wohne auf einer Insel, die ist so klein, dass ich beim Schlafen die Füße im Wasser habe.", "Schon wieder die Frage! Na gut: Ich bin 1 Meter 80 groß. Bei Flut nur 1 Meter 20."],
	["Das Wetter? Hier regnet es von der Seite. Ich dusche einfach, indem ich vor die Tür gehe.", "Heute war Sturm. Mein Hut ist weg. Wenn er bei dir ankommt: Er heißt Günter."],
	["Zu essen gab es Fisch. Gestern auch. Morgen gibt es zur Abwechslung Fisch, aber andersrum.", "Es gab Suppe. Ich weiß nicht genau, woraus. Sie hat mich angeschaut."],
	["Ein Witz? Was macht ein Pirat am Computer? Er drückt Enter!", "Noch einer: Warum haben Fische keine Haare? Sie haben Schuppen!"],
	["Affen? Nein. Aber eine Möwe, die mir jeden Morgen den Löffel klaut. Ich esse jetzt mit der Muschel.", "Immer noch keine Affen. Schick mir bitte einen. Aber einen ruhigen."],
]
const GESCHICHTE := [
	"Deine Flasche hat meinem Huhn Gisela fast den Kopf gestoßen. Seitdem trägt sie einen Topf als Helm. Schreib bald wieder!",
	"Gisela hat heute ein Ei gelegt. Mitten in den Topf. Sie ist sehr stolz, und ich habe jetzt keinen Topf mehr.",
	"Ich habe am Strand eine alte Holzkiste gefunden. Sie ist zu. Gisela sitzt drauf und lässt mich nicht ran.",
	"Die Kiste ist offen! Es war ein Schlafanzug drin. Er passt mir nicht. Er passt Gisela.",
	"Ich glaube, Gisela schläft nachts gar nicht. Heute früh lagen drei gebaute Stufen im Sand. Von mir sind die nicht.",
	"Es ist ein Boot! Gisela baut ein Boot! Ich habe ihr einen Nagel gegeben, und sie hat genickt.",
	"Das Boot schwimmt. Auf der Seite steht mit Kreide: Zum Dschungel. Ich habe Gisela nie Schreiben beigebracht.",
	"Heute ist Gisela losgefahren. Mit Schlafanzug und Topf. Wenn ein Huhn bei dir anklopft: Es mag Bananen, aber keine lauten Sägen. Dein Jemand",
	"Noch kein Huhn da? Ihr Boot fährt sehr langsam. Sie hält an jeder Boje an und redet.",
	"Gisela hat mir auch eine Flasche geschickt. Es war nur ein Fußabdruck drin. Ich glaube, es geht ihr gut.",
]

var blase_da: MeshInstance3D     # die Flasche mit der Antwort im Bach
var wasser: MeshInstance3D
var brief := -1                  # offener Brief im Fenster, -1 = Fragen
var pruef := 0.0


func _init() -> void:
	_init_name("flasche")
	wild = ZONE
	radius = 4.6
	titel = "Flaschen-Bach"


func bauen() -> void:
	node = Node3D.new()
	node.name = "FlaschenBach"
	main.add_child(node)
	modell("BachBett")
	main.eigenklang.dauer("l_bach", node, Vector3.ZERO, -3.0)
	wasser = fk.kiste(node, Vector3(6.3, 0.04, 1.9), Vector3(0.1, 0.14, 0), Color(0.3, 0.66, 0.78))
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;
varying vec3 q;
void vertex() { q = VERTEX; }
void fragment() {
	float l = sin(q.x * 3.0 - TIME * 3.4 + sin(q.z * 5.0) * 0.9) * sin(q.z * 9.0 + q.x * 0.7 - TIME * 0.8);
	ALBEDO = mix(vec3(0.16, 0.5, 0.62), vec3(0.42, 0.78, 0.86), smoothstep(-0.6, 0.8, l)) + step(0.9, l) * 0.22;
	ROUGHNESS = 0.35;
	SPECULAR = 0.3;
}"
	wasser.material_override = m
	wasser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	modell("FlaschenPult", PULT)
	modell("MeerSchild", Vector3(2.7, 0, -2.0))
	fk.schild(node, "Zum Meer", Vector3(2.7, 1.42, -2.09), 44, Color(0.98, 0.93, 0.78))
	blase_da = modell("Flasche", Vector3(1.0, 0.2, -0.2), node, 1.3)
	blase_da.rotation = Vector3(0, 0.6, 1.25)
	blase_da.visible = false
	fk.kollision(node, [[Vector3(1.4, 1.2, 0.8), PULT + Vector3(0, 0.6, 0)], [Vector3(0.25, 2.0, 0.25), Vector3(2.7, 1.0, -2.0)]])
	fk.verstecken(self)


func _d() -> Dictionary:
	return main.prog.get("flasche", {})


func ph() -> String:
	return str(_d().get("ph", ""))


## Text von Brief i (0 = erster): [Antwort, Geschichte]
func text(i: int) -> Array:
	var b: Array = _d().get("b", [])
	var f := clampi(int(b[i]) if i < b.size() else 0, 0, FRAGEN.size() - 1)
	var mal := 0
	for k in mini(i, b.size()):
		mal += int(int(b[k]) == f)
	var g: int = i if i < GESCHICHTE.size() else GESCHICHTE.size() - 2 + i % 2
	return [ANTWORT[f][mal % 2], GESCHICHTE[g], FRAGEN[f]]


func _process(delta: float) -> void:
	if not ort_da():
		return
	pruef -= delta
	if pruef > 0.0:
		return
	pruef = 1.0
	if multiplayer.is_server() and ph() == "weg" and main.draussen.klima.tage() - int(_d().tag) >= TAGE:
		main.prog.flasche.ph = "da"
		main.sync_prog.rpc(main.prog)
		main._send_team(0, "Im Bach im Wald schwimmt eine Flasche. Jemand hat geantwortet!")
	blase_da.visible = ph() == "da"
	if not headless and main.local_player and main._flat(main.local_player.global_position).distance_to(node.position) < 14.0 and randf() < 0.3:
		main.play_sfx("z_tropf", wo(Vector3(2.5, 0.3, 0)), -14.0, randf_range(0.8, 1.2))


@rpc("any_peer", "call_local", "reliable")
func req_werfen(f: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or f < 0 or f >= FRAGEN.size() or ph() != "" or not spieler_nah(s, 9.0):
		return
	var d: Dictionary = main.prog.get_or_add("flasche", {})
	d.merge({"n": 0, "b": []})
	d.merge({"frage": f, "tag": main.draussen.klima.tage(), "ph": "weg", "von": main._pname(s)}, true)
	main.sync_prog.rpc(main.prog)
	wurf_fx.rpc(s)
	main._send_team(0, "%s hat eine Flasche ins Wasser geworfen. Mal sehen, wer sie findet." % main._pname(s))


@rpc("any_peer", "call_local", "reliable")
func req_lesen() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or ph() != "da" or not spieler_nah(s, 9.0):
		return
	var d: Dictionary = main.prog.flasche
	(d.get_or_add("b", []) as Array).append(int(d.frage))
	d.n = int(d.get("n", 0)) + 1
	d.ph = ""
	main.sync_prog.rpc(main.prog)
	main._give(s, "kokos", 2)
	main._tell(s, "In der Flasche sind auch 2 Kokosnüsse. Frag nicht, wie die da reingekommen sind.")
	brief_fx.rpc_id(s, int(d.n) - 1)


@rpc("authority", "call_local", "reliable")
func brief_fx(i: int) -> void:
	if headless:
		return
	main.play_sfx("papier", null, 0.0, 0.9)
	brief = i
	fk.oeffnen(self, wo(PULT + Vector3(0, 1.0, 0)))


@rpc("authority", "call_local", "reliable")
func wurf_fx(peer: int) -> void:
	if headless or node == null:
		return
	var p = main._player(peer)
	var f := modell("Flasche", Vector3.ZERO, main, 1.3)
	f.global_position = p.global_position + Vector3(0, 1.4, 0) if p else wo(PULT + Vector3(0, 1.4, 0))
	f.rotation = Vector3(0, 0.6, 1.2)
	if p:
		p.emote_kind = "zeig"
		p.emote_t = 0.7
	f.create_tween().tween_property(f, "rotation:x", TAU, 0.9)
	bogen(f, f.global_position, wo(Vector3(-0.6, 0.2, 0)), 1.6, 0.9, func():
		main.play_sfx("platsch", f.global_position, -4.0, 1.2)
		main.chips(f.global_position, Color(0.6, 0.85, 0.95), 12)
		var tw := f.create_tween()
		tw.tween_method(func(t: float): f.global_position = wo(Vector3(lerpf(-0.6, 4.0, t), 0.2 + sin(t * 26.0) * 0.03, sin(t * 7.0) * 0.25)), 0.0, 1.0, 7.0)
		tw.tween_callback(f.queue_free))


func target(_p: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	if fk.schaut(wo(PULT + Vector3(0, 1.0, 0)), 3.2, 0.75) or ph() == "da" and fk.schaut(wo(Vector3(1.0, 0.3, 0)), 4.5, 0.75):
		return ["post"]
	return []


func prompt(_t: Array) -> String:
	match ph():
		"da":
			return "[E] Antwort lesen"
		"weg":
			return "[E] Alte Briefe lesen (deine Flasche schwimmt noch)" if int(_d().get("n", 0)) > 0 else "Die Flasche schwimmt noch. Die Antwort dauert zwei Tage."
	return "[E] Eine Flasche ins Meer werfen"


func use(_t: Array) -> void:
	if ph() == "da":
		req_lesen.rpc_id(1)
		return
	if ph() == "weg" and int(_d().get("n", 0)) == 0:
		return
	brief = int(_d().get("n", 0)) - 1 if ph() == "weg" else -1
	fk.oeffnen(self, wo(PULT + Vector3(0, 1.0, 0)))


func fill() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "FLASCHENPOST"
	var body: VBoxContainer = main.overlay_body
	var n := int(_d().get("n", 0))
	if brief >= 0 and brief < n:
		var t := text(brief)
		var v: VBoxContainer = g.blatt(body, "card_max")
		g.absatz(v, "[b]%s[/b]" % (tr("Brief %d" % (brief + 1))), 20)
		g.absatz(v, "[i]%s[/i]" % (tr("Du hast gefragt: %s" % t[2])), 17)
		g.absatz(v, tr("Hallo du da drüben!"), 20)
		g.absatz(v, tr(t[0]), 20)
		g.absatz(v, tr(t[1]), 20)
		var r := HBoxContainer.new()
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		body.add_child(r)
		g.knopf(r, "Älterer Brief", brief > 0, _blatt.bind(brief - 1))
		g.knopf(r, "Neuerer Brief", brief < n - 1, _blatt.bind(brief + 1))
		if ph() == "":
			g.knopf(r, "Neue Flasche", true, _blatt.bind(-1))
		return
	g.hinweis(body, "Schreib etwas auf den Zettel. Wer die Flasche findet, weiß keiner. Die Antwort dauert zwei Tage.")
	var ra: GridContainer = g.raster(body, 3 if g.breitbild() else 2)
	for i in FRAGEN.size():
		g.knopf(ra, FRAGEN[i], ph() == "", func():
			req_werfen.rpc_id(1, i)
			main.open_overlay("")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if n > 0:
		g.knopf(ra, "Alte Briefe", true, _blatt.bind(n - 1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _blatt(i: int) -> void:
	brief = i
	main._fill_overlay()


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("flasche")
	main.prog["flasche"] = {"n": 4, "b": [0, 0, 3, 0], "frage": 0, "tag": 0, "ph": "", "von": "Test"}
	if text(0)[0] == text(1)[0] or text(0)[0] != text(3)[0] or text(2)[0] != ANTWORT[3][0] or text(1)[1] != GESCHICHTE[1]:
		f.append("flasche Briefe")
	for i in 40:
		text(i)
	if alt == null:
		main.prog.erase("flasche")
	else:
		main.prog["flasche"] = alt
	return f


func posen() -> void:
	main.shot_posen.append(["bach", func():
		main.day_time = 0.45
		main._pose(wo(Vector3(-4.6, 0, -6.4)), wo(Vector3(0.4, 0.6, 0)), -0.16)
		main.prog["flasche"] = {"n": 0, "b": [], "frage": 0, "tag": 0, "ph": "da", "von": ""}
		blase_da.visible = true
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["bach_brief", func():
		main.prog["flasche"] = {"n": 1, "b": [2], "frage": 0, "tag": 0, "ph": "", "von": ""}
		brief = 0
		await fk.zeig_fenster(self, wo(PULT + Vector3(0, 1.0, 0)))])
