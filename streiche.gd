extends Node
## Update 214: sechs Streiche, die man eine Weile sieht (Kind von quatsch.gd). Nichts davon bremst, stößt oder nimmt etwas weg:
## Zettel am Hut, Entenkinder, Ballonkopf, Blümchen-Füße, Quietsche-Schuhe, Regenwolke.
## Der Host prüft wie bei allen Streichen Schalter, Abstand und Pause (quatsch.quatsch). Jeder trägt höchstens einen, danach hat er RUHE_S lang Ruhe.
## Zweimal schnell springen schüttelt ihn ab.

## Kennung -> [Name, Erklärung, Bild, Sekunden, was der Geärgerte liest]
const ART := {
	"zettel": ["Zettel ankleben", "Hinten am Hut klebt ein lustiger Zettel. Alle können ihn lesen, nur einer nicht.", "f_brief", 60.0, "%s hat hinter dir gekichert. Klebt da etwas?"],
	"enten": ["Entenkinder rufen", "Fünf kleine Entchen halten deinen Freund für ihre Mama.", "item_ente", 50.0, "%s hat Entenkinder gerufen. Sie halten dich für ihre Mama!"],
	"ballon": ["Kopf aufpumpen", "Der Kopf wird groß wie ein Ballon. Am Ende macht es Pffft.", "u_kopf", 25.0, "%s hat deinen Kopf aufgepumpt!"],
	"blumen": ["Blümchen-Füße", "Überall, wo dein Freund hintritt, wachsen Blumen.", "hi_blume0", 40.0, "%s hat dir Blumensamen in die Schuhe gestreut."],
	"quietsch": ["Quietsche-Schuhe", "Jeder Schritt quietscht wie eine Badeente.", "item_stiefel", 35.0, "%s hat dir Quietsche-Enten in die Schuhe gesteckt!"],
	"wolke": ["Regenwolke schicken", "Eine kleine Wolke klebt unter den Füßen. Es spritzt bei jedem Schritt.", "wetter_regen", 35.0, "%s hat dir eine kleine Regenwolke geschickt."],
}
const REICH := 5.0
const RUHE_S := 15.0
const SPRUCH := ["Vorsicht, frisch gestrichen!", "Bitte füttern", "Ich bin ein Baum", "Heute im Angebot", "Folgt mir nicht, ich hab mich verlaufen", "Chef vom Quatsch", "Zu verschenken", "Hier drücken", "Ich rede mit Pilzen"]
const ENTEN := 5
const ENTE_AB := 0.75          # Abstand in der Reihe
const NAH := 45.0              # weiter weg braucht es keine Tropfen und Blumen
const BLUMEN_MAX := 30
const WOLKE_Y := 0.18           # unter den Füßen: über dem Kopf soll nichts schweben (Runde 217)

var main: Node
var fk: Node
var quatsch: Node
var headless := DisplayServer.get_name() == "headless"
var an := {}                   # alle: Spieler -> {art, t, dauer, n, teile: [Knoten], spur: [Orte], weg, takt}
var ruhe := {}                 # Host: Spieler -> ab wann (ms) der nächste Streich geht
var blumen := []


# ---------------------------------------------------------------- Host

## Aus quatsch.quatsch, nachdem dort Schalter, Abstand und Pause geprüft sind
func los(s: int, to: int, art: String) -> bool:
	if an.has(to) or Time.get_ticks_msec() < int(ruhe.get(to, 0)):
		main._tell(s, "%s hatte gerade erst einen Streich. Warte kurz." % main._pname(to))
		return false
	streich_fx.rpc(to, art, float(ART[art][3]), randi() % SPRUCH.size())
	main._stat(s, "streiche", 1)
	main._tell(to, ART[art][4] % main._pname(s))
	main._tell(to, "Zweimal schnell springen schüttelt es ab.")
	return true


func ab(peer: int) -> void:
	if an.has(peer):
		streich_fx.rpc(peer, "", 0.0, 0)


func an_neuen(id: int) -> void:
	for p in an:
		streich_fx.rpc_id(id, p, an[p].art, an[p].dauer - an[p].t, an[p].n)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func streich_fx(peer: int, art: String, dauer: float, n: int) -> void:
	_weg(peer)
	var p = main._player(peer)
	if not ART.has(art) or p == null:
		return
	var d := {"art": art, "t": 0.0, "dauer": clampf(dauer, 0.0, 90.0), "n": clampi(n, 0, SPRUCH.size() - 1), "teile": [], "spur": [p.global_position], "weg": 0.0, "takt": 0.0}
	an[peer] = d
	if headless:
		return
	main.play_sfx("pop", p.global_position, -4.0, 1.3)
	match art:
		"zettel":  # am Hinterkopf, dort sieht man ihn auch über dem Holz auf dem Rücken
			var z := Node3D.new()
			p.head.get_parent().add_child(z)   # nicht am Kopf selbst: der dreht sich zu jedem, der ihn ansieht
			z.position = p.head.position + Vector3(0, 0.25, 0.5)
			z.rotation.x = 0.12
			fk.kiste(z, Vector3(0.62, 0.36, 0.02), Vector3.ZERO, Color(1.0, 0.95, 0.55))
			var l: Label3D = fk.schild(z, SPRUCH[d.n], Vector3(0, 0, 0.018), 20, Color(0.25, 0.14, 0.06), 0.0)
			l.width = 128.0
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.teile.append(z)
		"enten":
			for i in ENTEN:
				var e: MeshInstance3D = fk.teil(main, "spaetbauten", "UeKueken", p.global_position + Vector3(0, 0, 0.6 + i * 0.3), 0.0, 0.42 if i > 0 else 0.5)
				d.teile.append(e)
				main.laufregel.dazu(e, 0.7, {"huepft": true})
			main.play_sfx("quak", p.global_position, -4.0, 1.8)
		"ballon":
			main.play_sfx("boing", p.global_position, -4.0, 0.7)
		"wolke":
			var w: MeshInstance3D = fk.teil(p, "spass", "Regenwolke", Vector3(0, WOLKE_Y, 0))
			var g: Vector3 = w.mesh.get_aabb().size if w.mesh else Vector3.ONE
			w.scale = Vector3.ONE * (1.5 / maxf(0.1, maxf(g.x, g.z)))
			d.teile.append(w)


func _weg(peer: int) -> void:
	if not an.has(peer):
		return
	var d: Dictionary = an[peer]
	an.erase(peer)
	if multiplayer.is_server():
		ruhe[peer] = Time.get_ticks_msec() + int(RUHE_S * 1000.0)
	for t in d.teile:
		if is_instance_valid(t):
			t.queue_free()
	var p = main._player(peer)
	if headless or p == null or d.t < 0.5:
		return
	if d.art == "ballon":
		p.head.scale = Vector3.ONE * (2.3 if main.draussen.insel.runde.wild() else 1.0)
		main.play_sfx("wusch", p.global_position, -2.0, 0.6)
		main.float_text(p.global_position + Vector3(0, 2.6, 0), "Pffft!", Color(1, 0.85, 0.6), 62)
	else:
		main.play_sfx("pop", p.global_position, -6.0, 0.9)
	main.chips(p.global_position + Vector3(0, 1.8, 0), Color(1, 0.9, 0.5), 12)


func _process(delta: float) -> void:
	for peer in an.keys():
		var d: Dictionary = an[peer]
		var p = main._player(peer)
		d.t += delta
		if p == null or d.t > d.dauer:
			_weg(peer)
			continue
		if not headless:
			_zeigen(p, d, delta)
	for b in blumen.duplicate():
		if b.t < Time.get_ticks_msec():
			blumen.erase(b)
			if is_instance_valid(b.n):
				var tw: Tween = b.n.create_tween()
				tw.tween_property(b.n, "scale", Vector3.ONE * 0.01, 0.4)
				tw.tween_callback(b.n.queue_free)


func _zeigen(p: Node3D, d: Dictionary, delta: float) -> void:
	var nah: bool = main.local_player != null and main.local_player.global_position.distance_to(p.global_position) < NAH
	var o: Vector3 = p.global_position
	var alt: Vector3 = d.spur[-1]
	var schritt := alt.distance_to(o)
	if schritt > 12.0:  # weit weg gesetzt (Bahn, Rückruf): alles kommt mit
		d.spur = [o]
	elif schritt > 0.2:
		d.spur = (d.spur + [o]).slice(-40)
		d.weg += schritt
	match d.art:
		"enten":
			for i in d.teile.size():
				_ente(d.teile[i], d, i, p, delta)
			d.takt += delta
			if nah and d.takt > 2.6:
				d.takt = 0.0
				main.play_sfx("quak", o, -9.0, randf_range(1.7, 2.1))
		"ballon":
			# runde.wild() hat schon große Köpfe, darauf kommt noch etwas dazu
			var g: float = (2.3 if main.draussen.insel.runde.wild() else 1.0) * (1.0 + 0.9 * smoothstep(0.0, 1.2, d.t))
			p.head.scale = Vector3.ONE * (g + 0.05 * sin(d.t * 5.0))
		"blumen":
			if d.weg > 0.8 and nah and (not p.is_local() or p.is_on_floor()):
				d.weg = 0.0
				_blume(o, p.yaw)
		"quietsch":
			if d.weg > 1.5:
				d.weg = 0.0
				d.takt += 1.0
				if nah:
					main.play_sfx("quiek", o, -9.0, randf_range(1.5, 1.9))
					if int(d.takt) % 4 == 1:
						main.float_text(o + Vector3(0, 0.7, 0), "Quietsch!", Color(1, 0.9, 0.4), 40)
		"wolke":
			var w: Node3D = d.teile[0]
			w.position = Vector3(sin(d.t * 1.1) * 0.12, WOLKE_Y + sin(d.t * 1.7) * 0.06, 0)
			d.takt += delta
			if nah and d.takt > 0.35:
				d.takt = 0.0
				main.chips(o + Vector3(randf_range(-0.4, 0.4), WOLKE_Y + 0.1, randf_range(-0.4, 0.4)), Color(0.55, 0.8, 1.0), 3)


## Jedes Entchen läuft genau da, wo sein Vorgänger lang ist
func _ente(e: Node3D, d: Dictionary, i: int, p: Node3D, delta: float) -> void:
	if not is_instance_valid(e):
		return
	var rest := ENTE_AB * (i + 1)
	var vor: Vector3 = p.global_position
	var ziel: Vector3 = vor + Basis(Vector3.UP, p.yaw) * Vector3(0, 0, rest)
	for k in range(d.spur.size() - 1, -1, -1):
		var hier: Vector3 = d.spur[k]
		var l := vor.distance_to(hier)
		if l >= rest:
			ziel = vor.lerp(hier, rest / l)
			break
		rest -= l
		vor = hier
	var war := e.global_position
	if war.distance_to(ziel) > 14.0:
		war = ziel
	var neu := war.lerp(ziel, minf(1.0, delta * 7.0))
	var geht := war.distance_to(neu) > 0.004
	e.global_position = neu
	e.rotation.y = lerp_angle(e.rotation.y, main._yaw_to(war, ziel if geht else p.global_position), minf(1.0, delta * 8.0))   # im Stehen schauen alle zu Mama
	e.rotation.z = sin(d.t * 16.0 + i) * (0.16 if geht else 0.0)


func _blume(o: Vector3, y: float) -> void:
	if blumen.size() >= BLUMEN_MAX:
		blumen[0].t = 0
	var b: MeshInstance3D = fk.teil(main, "himmel", "FBlume%d" % (randi() % 5), o + Basis(Vector3.UP, y) * Vector3(randf_range(-0.3, 0.3), 0, 0.2), randf() * TAU)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.scale = Vector3.ONE * 0.05
	b.create_tween().tween_property(b, "scale", Vector3.ONE * randf_range(0.75, 1.05), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	blumen.append({"n": b, "t": Time.get_ticks_msec() + 7000})


# ---------------------------------------------------------------- Fenster

func kacheln(r: Node, mag: bool, knopf: Callable) -> void:
	for k in ART:
		main.guistil.kachel(r, ART[k][2], main.guistil.GOLD, ART[k][0], ART[k][1], [["Los!", mag, knopf.call(k)]], "card" if mag else "card_off")


## b steht neben 1. quatsch.gd ruft das aus seiner eigenen Prüfung
func selbsttest(b: Node3D) -> Array:
	var f := []
	for k in ART:
		ruhe.clear()
		if not quatsch.quatsch(1, k, b.peer_id) or an.get(b.peer_id, {}).get("art", "") != k:
			f.append("streich %s geht nicht" % k)
		_process(0.6)
		if quatsch.quatsch(1, "wolke", b.peer_id):
			f.append("streich: zwei auf einmal")
		ab(b.peer_id)
		quatsch.letzte.clear()
		if not an.is_empty() or quatsch.quatsch(1, k, b.peer_id):
			f.append("streich %s: geht nicht weg oder lässt keine Ruhe" % k)
	ruhe.clear()
	quatsch.quatsch(1, "zettel", b.peer_id)
	_process(100.0)
	if not an.is_empty():
		f.append("streich hört nicht auf")
	ruhe.clear()
	quatsch.letzte.clear()
	return f
