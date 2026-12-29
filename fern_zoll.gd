extends "res://weg219.gd"
## Runde 219, Zone 2: der Zapfen-Zoll. Otter Ottmar hat eine Schranke über den halben Weg gebaut. Sein Spürhund ist ein Gürteltier.
## Wer "Nichts zu verzollen" sagt, wird durchsucht: Drei Sachen fliegen aus dem Rucksack auf den Tisch, von denen niemand weiß, wie sie dort hineinkamen.
## Danach gibt es einen Stempel, und die Schranke geht auf. Vorbeigehen kann man auch. Aber das merkt er sich. Stand: prog.fern.zoll {n: Kontrollen}

const PLATZ := AABB(Vector3(-3.4, 0, -3.4), Vector3(6.6, 2.7, 5.4))
const TISCH := Vector3(-1.9, 0, -2.2)
const DAUER := 13.5
## [Datei ("" = modelle219), Netz, Größe, was Ottmar dazu sagt]
const SACHEN := [["", "zo_toaster", 1.0, "Ein Toaster. MIT Toast. Der ist noch warm!"], ["", "zo_hose", 1.2, "Eine Unterhose mit Herzchen. Schön. Die behalte ich."], ["", "zo_zahn", 1.0, "Ein Gebiss. Es hat mir gerade zugezwinkert."],
	["", "zo_kaktus", 1.0, "Ein Kaktus. Im Rucksack! Wie sitzen Sie denn bequem?"], ["", "zo_nudelholz", 1.2, "Ein Nudelholz. Und wo sind die Nudeln? Na?"], [GO_, "Kaese", 0.45, "Käse. Seit wann ist der da drin? Seit WANN?"],
	[GO_, "Eistuete", 0.8, "Eis. Es schmilzt. Ich muss das sofort essen. Dienstlich."], [GO_, "Guenther", 0.8, "Eine Pflanze. Sie heißt Günther, steht hier. Beruf: Pflanze."], [GO_, "Socke", 0.8, "EINE Socke. Eine einzelne. Sie machen mir Angst."],
	[GC, "MarEnte", 0.9, "Eine Badeente. Sie sagt nichts ohne ihren Anwalt."], [GC, "MarWecker", 0.9, "Ein Wecker. Er steht auf halb Banane."]]
const GO_ := "res://models/wald216.glb"
const GC := "res://models/camp213.glb"
const HALLO := ["Halt! Zapfen-Zoll! Haben Sie Zapfen dabei?", "Ohne Stempel kommt hier keiner durch. Außer außen herum.", "Diese Schranke hat drei Bananen gekostet!", "Ich habe eine Mütze. Sie nicht. So einfach ist das."]
const VORBEI := ["He! Da ist eine SCHRANKE! Sehen Sie die nicht?", "Außen herum? Das ist Betrug am Baumstamm!", "Ich schreibe das auf! Sobald ich schreiben kann!", "Na toll. Gestern ging noch einer drüber."]
const GUT := ["Stempel! Herzlich willkommen auf der anderen Seite.", "Alles in Ordnung. Sie sind seltsam, aber legal.", "Gute Reise! Und waschen Sie mal den Käse.", "Stempel! Der geht übrigens nie wieder ab."]

var chef: Dictionary
var hund: Dictionary
var arm: Node3D
var sperre: StaticBody3D
var beute_: Array = []
var tafel: Label3D
var offen_t := 0.0
var plauder := 2.0
var seite := 0.0


func _init() -> void:
	_auftritt("zoll", 2, 3.6, "Zapfen-Zoll", "Lumi: Eine Schranke? Mitten im Wald? Da steht einer mit Mütze und schaut sehr streng.")


func stellen() -> void:
	beute_ = []
	offen_t = 0.0
	mod("zo_haus", Vector3(1.6, 0, -0.6))
	fk.kollision(drin, [[Vector3(2.0, 2.2, 1.7), Vector3(1.6, 1.1, -0.6)], [Vector3(2.4, 0.9, 1.0), TISCH + Vector3(0, 0.45, 0)]])
	mod("zo_tisch", TISCH)
	mod("zo_tafel", Vector3(-1.9, 0, 0.6))
	saeule(0.75, 1.9, Vector3(-1.9, 0, 0.6))
	tafel = fk.schild(drin, "", Vector3(-1.9, 1.4, 0.5), 34, Color(0.4, 0.14, 0.1))
	_tafel()
	var p := pfad(0.0) + Vector3(0, 0, 2.3)
	mod("zo_pfosten", p)
	saeule(0.25, 1.2, p)
	arm = gelenk(p + Vector3(0, 0.95, -0.12))
	arm.rotation.y = PI / 2.0
	mod("zo_arm", Vector3.ZERO, arm)
	sperre = fk.kollision(drin, [[Vector3(0.2, 1.1, 3.2), p + Vector3(0, 0.55, -1.8)]])
	chef = tier("otter", p + Vector3(-1.1, 0, 0.6), 0.0, 1.5, "hut_amt")
	hund = tier("guertel", p + Vector3(-2.3, 0, 0.5), 0.0, 1.5)


func _tafel() -> void:
	tafel.text = tr("ZAPFEN-ZOLL\nSchon durchsucht: %d\nZapfen gefunden: 0") % x("n")


func tat(s: int, _i: int) -> void:
	if ruhe > 0.0:
		return
	merke("n", x("n") + 1)
	los("kontrolle", [s, randi() % 1000, x("n")], DAUER)
	lohn([main._player(s)], "honig", 1, "Ottmar findet noch ein Glas Honig bei dir. Das darfst du behalten.")


func beginn() -> void:
	for b in beute_:
		b.queue_free()
	beute_ = []
	sag(chef, "Moment! Wer nichts zu verzollen hat, hat IMMER etwas!", 2.6, "br_brummig", 1.4)


func lauf(delta: float) -> void:
	offen_t = maxf(0.0, offen_t - delta)
	arm.rotation.z = lerp_angle(arm.rotation.z, 1.35 if offen_t > 0.0 else 0.0, minf(1.0, delta * 4.0))
	sperre.collision_layer = 0 if offen_t > 0.0 else 1
	var heim: Vector3 = chef.n.position + Vector3(-1.3, 0, 0.1)
	var ich_p := ich_hier()
	if akt == "":
		geh(hund, heim, 2.5, delta)
		hund.zu = 0.0
		var nah := naechster(9.0)
		if nah != Vector3.INF:
			guck(chef, nah)
		plauder -= delta
		if plauder < 0.0 and nah != Vector3.INF:
			plauder = randf_range(9.0, 14.0)
			sag(chef, HALLO[randi() % HALLO.size()], 3.5, "br_brummig", 1.4)
		var links := signf(ich_p.x - arm.position.x)   # schleicht sich jemand außen herum?
		if seite != 0.0 and links != seite and offen_t <= 0.0 and Vector2(ich_p.x - arm.position.x, ich_p.z - arm.position.z).length() < 6.5:
			plauder = 10.0
			sag(chef, VORBEI[randi() % VORBEI.size()], 3.5, "br_brummig", 1.6)
			ton("trillerpfeife", chef.n.position, -4.0)
		seite = links
		return
	var gast := wo_ist(int(dat[0]))
	if gast == Vector3.INF:
		gast = pfad(0.0)
	gast.y = 0.0
	guck(chef, gast)
	if at > 1.6 and at < 5.2:   # schnüffelt einmal um dich herum
		var w := at * 3.0
		geh(hund, gast + Vector3(cos(w), 0, sin(w)) * 1.1, 4.5, delta)
		if fposmod(at, 0.5) < delta:
			ton("pusten", hund.n.position, -8.0, 1.7)
	else:
		geh(hund, heim, 3.0, delta)
	if beim(2.9):
		sag(chef, "Mein Spürhund irrt sich nie. Er ist zwar kein Hund. Psst.", 2.5, "br_brummig", 1.4)
	for i in 3:
		if beim(5.4 + 1.9 * i):
			_holen(i, gast)
	if beim(11.2):
		sag(chef, GUT[int(dat[2]) % GUT.size()], 3.5, "br_brummig", 1.4)
		ton("klatsch", gast, 2.0, 0.8)
		ton("fanfare", Vector3.ZERO, -8.0, 1.3)
		hund.tun = "kugel"
		offen_t = 14.0
		_tafel()
		if ich(int(dat[0])):
			main.local_player.shake(0.25)
	if at > DAUER - 0.6:
		hund.tun = ""
		akt = ""


## Die i-te Sache fliegt aus dem Rucksack auf den Tisch
func _holen(i: int, gast: Vector3) -> void:
	var e: Array = SACHEN[(int(dat[1]) + i * 4) % SACHEN.size()]
	var n: Node3D = mod(e[1], Vector3.ZERO, null, e[2]) if e[0] == "" else aus(e[0], e[1], Vector3.ZERO, null, e[2])
	beute_.append(n)
	var hin := TISCH + Vector3(-0.72 + 0.72 * i, 0.78, 0)
	n.position = gast + Vector3(0, 1.2, 0)
	var von := n.position
	var tw := n.create_tween()
	tw.tween_method(func(t: float):
		n.position = von.lerp(hin, t) + Vector3(0, sin(t * PI) * 1.8, 0)
		n.rotation.y = t * TAU * 2.0, 0.0, 1.0, 0.7)
	tw.tween_callback(func():
		pop(n, 0.3)
		ton("klopf", hin, 0.0, 1.2))
	ton("pop", von, 0.0, 0.9)
	sag(chef, e[3], 1.8, "br_brummig", 1.4)


func target(p: Vector3) -> Array:
	if drin == null or akt != "" or main._flat(p).distance_to(chef.n.global_position) > 7.0:
		return []
	return ["zoll", 0] if fk.schaut(chef.n.global_position + Vector3(0, 0.8, 0), 5.5, 0.75) or fk.schaut(arm.global_transform * Vector3(1.4, 0, 0), 4.0, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Nichts zu verzollen!"


func use(_t: Array) -> void:
	will(0)


func probe() -> Array:
	var f := []
	tat(1, 0)
	tat(1, 0)
	if x("n") != 1 or fk.heute_n(1, "fern_zoll") != 1:
		f.append("zoll: %d Kontrollen" % x("n"))
	for i in SACHEN.size():
		durch("kontrolle", [1, i, 1], 14.0 if i == 0 else 10.0)
	if beute_.size() != 3:
		f.append("zoll: %d Sachen auf dem Tisch" % beute_.size())
	return f


func bilder() -> Array:
	return [["zoll", Vector3(-2.6, 0, -11.0), Vector3(0, 0.6, -3.0), 0.45, Callable(), 0.0],
		["zoll_kontrolle", Vector3(-2.0, 0, -8.6), Vector3(-0.8, 0.4, -2.6), 0.45, foto("kontrolle", [1, 3, 1], 10.4), 0.0]]
