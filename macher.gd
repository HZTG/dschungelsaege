extends "res://freunde217.gd"
## Runde 217: irgendwo in Zone 2 steht ein alter Baumstumpf mit einer Ritzung auf der Rückseite: "A. WAR HIER". Er steht auf keiner Karte.
## Wer hinschaut und [E] drückt, öffnet eine Klappe: Darin sitzt der winzige Affe, der das Spiel tippt, und beschwert sich. Nichts zu holen, nur zu lachen.

const PLATZ := AABB(Vector3(-1.7, 0.1, -2.2), Vector3(3.4, 3.2, 4.0))
const SAETZE := [
	"Pst! A. hat das Spiel gebaut. Ich habe nur die Fehler gemacht.",
	"A. sagt: Es ist fast fertig. Das sagt A. seit einem Jahr.",
	"Nicht anfassen! Das ist die Taste für die Bäume. Drückt man sie, sind es Kühe.",
	"Ich tippe hier alles. Auch das hier. Und das. Und das auch.",
	"A. wollte ein Spiel ohne Affen. Dann kam ich.",
	"Du bist gar nicht eingeplant! Seite 12: Hier schaut nie jemand nach.",
]
const UEBER := ["Kapitel 9: %s steht vor meiner Tür und glotzt.", "Fehler Nummer 4812: %s hat mich gefunden.", "Neue Idee: %s kann jetzt fliegen. Nein, doch nicht."]
const ZU := ["Tür zu! Es zieht!", "Sprechstunde ist vorbei!", "Pause! Der Affe braucht eine Banane."]

var affe := {}
var tuer: Node3D
var buero: Node3D
var an := 0.0                 # 0 zu, 1 offen
var auf := false
var zu_in := 0.0
var tipp_t := 3.0


func _init() -> void:
	wild = 2
	radius = 2.2
	nr = 5
	titel = ""                # leer = steht nicht auf der Weltkarte


func offen() -> bool:
	return alle or int(main.unlocked_zone) >= 2


func bauen() -> void:
	node = Node3D.new()
	node.name = "MacherBaum"
	node.visible = false
	main.add_child(node)
	var b := Node3D.new()     # die Ritzung zeigt vom Weg weg
	b.rotation.y = PI
	node.add_child(b)
	buero = Node3D.new()
	ding("MacherBaum", b)
	fk.kollision(node, [[Vector3(1.6, 3.2, 1.6), Vector3(0, 1.6, 0)]])
	fk.schild(b, "A. WAR HIER", Vector3(0, 1.99, -0.88), 34, Color(0.34, 0.19, 0.09)).rotation.z = 0.05
	tuer = ding("MacherTuer", b, Vector3(-0.38, 0.98, -0.93))
	buero.position = Vector3(0, 0.56, -0.45)
	buero.visible = false
	b.add_child(buero)
	ding("MacherPult", buero, Vector3(0, 0, -0.2))
	affe = FIG.bauen(main, buero, "affe", Vector3(0, 0.0, 0.12), 0.0)
	affe.n.scale = Vector3.ONE * 0.52


func _process(delta: float) -> void:
	if not laeuft() or not ort_da() or not hier(30.0):
		return
	uhr += delta
	if auf:
		zu_in -= delta
		if zu_in < 0.0 or ich_ab(node.global_position) > 9.0:
			_zu()
	an = move_toward(an, 1.0 if auf else 0.0, delta * 3.0)
	buero.visible = an > 0.25
	buero.position.z = lerpf(-0.45, -0.86, smoothstep(0.25, 1.0, an))
	tuer.rotation.y = -2.1 * smoothstep(0.0, 0.6, an)
	if buero.visible:
		var tippt: bool = fmod(uhr, 3.4) < 2.2
		affe.arm_l.rotation.x = 1.25 + (0.3 * sin(uhr * 24.0) if tippt else 0.0)
		affe.arm_r.rotation.x = 1.25 - (0.3 * sin(uhr * 24.0) if tippt else 0.0)
		affe.kopf.rotation = Vector3(-0.35 if tippt else 0.2, 0.0 if tippt else 0.4 * sin(uhr * 2.0), 0)
	tipp_t -= delta
	if tipp_t < 0.0:          # wer ganz still ist, hört es tippen
		tipp_t = randf_range(0.12, 0.3) if randf() < 0.85 else randf_range(1.5, 3.0)
		if fk.nah(node, 7.0):
			ton("klopf", wo(Vector3(0, 1.0, 0)), -16.0, randf_range(2.0, 2.4))


func target(p: Vector3) -> Array:
	if not node.visible or main._flat(p).distance_to(main._flat(node.global_position)) > 3.4 or not fk.schaut(wo(Vector3(0, 1.3, 1.0)), 3.4, 0.7) or node.to_local(p).z < 0.5:
		return []
	return ["zu" if auf else "auf"]


func prompt(t: Array) -> String:
	return "[E] Die Klappe leise wieder zumachen" if t[0] == "zu" else "[E] An der Ritzung klopfen"


func use(_t: Array) -> void:
	req_klopf.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_klopf() -> void:
	var s: int = main._sender()
	if node.visible and darf(s, node.global_position, 5.0, 900):
		klopf_fx.rpc(s, randi() % 60)


@rpc("authority", "call_local", "reliable")
func klopf_fx(s: int, z: int) -> void:
	if auf:
		_zu()
		return
	auf = true
	zu_in = 16.0
	if headless or ich_ab(node.global_position) > 40.0:
		return
	ton("klopf", wo(Vector3(0, 1.2, 1.0)), 0.0)
	in_sek(0.35, func():
		ton("creak", wo(Vector3(0, 1.2, 1.0)), -2.0, 1.5)
		ton("kicher", wo(Vector3(0, 1.2, 1.0)), -4.0, 1.5))
	in_sek(0.8, func(): _sagt(tr(SAETZE[z % SAETZE.size()]), 4.2))
	in_sek(5.6, func(): _sagt(tr(UEBER[z % UEBER.size()]) % main._pname(s), 4.2))
	in_sek(5.6, _zettel)


func _sagt(t: String, s: float) -> void:
	if auf:
		sagt(affe, 1.35, t, s)


## Die Seite fliegt aus der Maschine und segelt davon
func _zettel() -> void:
	if not auf or headless:
		return
	var n := Node3D.new()
	main.add_child(n)
	fk.kiste(n, Vector3(0.2, 0.01, 0.26), Vector3.ZERO, Color(0.97, 0.94, 0.84))
	var von := wo(Vector3(0, 1.1, 1.1))
	ton("papier", von, -2.0, 1.4)
	var tw := n.create_tween()
	var hin := wo(Vector3(randf_range(-2.0, 2.0), 0.05, 3.2))
	tw.tween_method(func(t: float):
		n.global_position = von.lerp(hin, t) + Vector3(sin(t * 12.0) * 0.25, sin(t * PI) * 1.1, 0)
		n.rotation = Vector3(sin(t * 12.0) * 0.6, t * 5.0, 0), 0.0, 1.0, 2.6)
	tw.tween_callback(func(): fort(n, 6.0))


func _zu() -> void:
	auf = false
	if headless or ich_ab(node.global_position) > 40.0:
		return
	sagt(affe, 1.35, tr(ZU.pick_random()), 1.8)
	ton("tuer", wo(Vector3(0, 1.0, 1.0)), -4.0, 1.4)


func selbsttest() -> Array:
	var f := []
	var alt := [node.visible, node.position, main.local_player.global_position, main.unlocked_zone, main.prog.get("fk_platz", {}).duplicate(true)]
	main.unlocked_zone = maxi(2, alt[3])
	var o := suche(2, radius)
	if o.is_empty():
		f.append("macher: kein Platz in Zone 2")
	node.visible = true
	main.local_player.global_position = node.global_position + Vector3(0, 0, 2)
	auf = false
	req_klopf()
	if not auf:
		f.append("macher: Klappe geht nicht auf")
	ms.clear()
	req_klopf()
	if auf:
		f.append("macher: Klappe geht nicht zu")
	ms.clear()
	main.local_player.global_position += Vector3(40, 0, 0)
	req_klopf()
	if auf:
		f.append("macher: geht von weit weg auf")
	node.visible = alt[0]
	node.position = alt[1]
	main.local_player.global_position = alt[2]
	main.unlocked_zone = alt[3]
	return f


func posen() -> void:
	main.shot_posen.append(["macher_zu", func():
		main.unlocked_zone = maxi(3, main.unlocked_zone)
		main.day_time = 0.45
		await get_tree().create_timer(2.0).timeout
		main._pose(wo(Vector3(0.8, 0.1, 3.3)), wo(Vector3(0, 1.4, 0.8)), 0.0)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["macher_auf", func():
		main._pose(wo(Vector3(0.6, 0.1, 2.7)), wo(Vector3(0, 1.2, 0.8)), -0.08)
		auf = false
		klopf_fx(ich_id(), 0)
		await get_tree().create_timer(1.8).timeout])
