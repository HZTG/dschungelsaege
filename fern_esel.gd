extends "res://spaetort.gd"
## Runde 219, Zone 24: ein echtes Einhorn. Steht zumindest auf dem Schild. Zieht man am Horn, macht es boing. Beim fünften Mal reißt die Schnur,
## und da steht Esel Egon. Er bindet sich einfach etwas Neues vor die Stirn: Möhre, Pümpel, Trompete ...

const PLATZ := AABB(Vector3(-2.7, 0, -2.6), Vector3(5.4, 3.4, 4.4))
const AUA := ["Wieher! Magisch! … Autsch.", "Vorsicht! Das ist angewachsen! Mit einer Schleife!", "He! Wer zieht, muss zahlen!", "Das macht BOING, weil es ein Zauberhorn ist! Ganz normal!"]
const NEU := ["Ein Eis-Horn. Bitte nicht ablecken.", "Ganz neues Horn! Frisch gewachsen! Mit Grün dran!", "Ein seltenes Klempner-Einhorn! Gibt es nur einmal!", "Hör mal! TRÖÖÖT! Können andere Einhörner nicht!", "Ich hatte Geburtstag. Darum die Punkte.", "Ein Regen-Einhorn. Falls es regnet. Oder einhornt."]
const EGON := ["Na gut. Ich bin Egon. Ein Esel. Aber ein SCHÖNER Esel!", "Pssst! Nicht weitersagen! Für einen Esel macht keiner Fotos!", "Du schon wieder! Kannst du nicht am Schwanz ziehen wie alle anderen?"]

var egon: Dictionary
var horn: Node3D
var horn_m: MeshInstance3D
var zug := 0.0                # gespannt, 1 = ganz lang


func _init() -> void:
	_spaet("esel", 24, 4.0, "Das garantiert echte Einhorn", "Lumi: Ein EINHORN! Ein echtes! Es … kaut Heu und hat einen Gummi unter dem Kinn.")
	bote_ = ["esel", "br_affe", 0.75, "Psst. Hast du mein Horn gesehen? Ich meine … es fliegt manchmal weg. Wie bei Einhörnern üblich."]
	schritte = 5
	pause = 2.6
	ende_s = 11.0
	fokus = Vector3(0, 1.7, -0.4)
	danke = "Egon gibt dir Schweigegeld. In Naturalien."


func bauen_() -> void:
	teil("d_rahmen", Vector3(0, 0, 1.0))
	teil("d_kamera", Vector3(-1.9, 0, -1.9), null, 1.0, 0.75)
	egon = tier("esel", Vector3(0, 0, 0.0), 0.0, 1.3, "br_affe", 0.75)
	egon.was = "stolz"
	horn = gelenk(Vector3(0, 0.56, -0.2), egon.k)
	horn.rotation.x = -0.45
	horn_m = teil("d_horn_%d" % (x("n") % 6), Vector3.ZERO, horn)
	egon.hut = 2.1
	tafel("ECHTES EINHORN\n(echt!)\nFoto: 1 Möhre", Vector3(2.35, 0, -0.5), -0.45, false, 30)
	saeule(0.55, 1.8)


func wort(st: int) -> String:
	return ["Das Horn anfassen", "Am Horn ziehen", "Fester ziehen", "Noch fester ziehen", "Mit aller Kraft ziehen"][st]


func regung(delta: float) -> void:
	zug = lerpf(zug, 0.0, minf(1.0, delta * 5.0))
	horn.scale = Vector3(1.0 - 0.35 * zug, 1.0 + 1.6 * zug, 1.0 - 0.35 * zug)
	horn.rotation.x = -0.45 - 0.8 * zug + 0.25 * zug * sin(uhr * 40.0)


func schritt(st: int, _n: int, s: int, _i: int) -> void:
	ton("ziehen", egon.p, 0.0, 1.0 + 0.1 * st)
	var tw := create_tween()
	tw.tween_property(self, "zug", 0.35 * st, 0.4)
	spaeter(0.5, func():
		zug = -0.25
		horn.rotation.z = 0.0
		ton("boing", egon.p, 4.0, 1.3 - 0.1 * st)
		egon.was = "zappelt"
		if s == main._my_id() and st >= 3:
			hopp(2.5, Vector3(0, 0, -2.0 * st))
		rede(egon, AUA[st - 1], 2.0))
	spaeter(2.4, func(): egon.was = "stolz")


func ende(n: int, s: int, _i: int) -> void:
	ton("ziehen", egon.p, 3.0, 0.8)
	create_tween().tween_property(self, "zug", 1.7, 0.7)
	spaeter(0.75, func():
		zug = 0.0
		horn.visible = false
		ton("pop", egon.p, 6.0, 0.7)
		var h := teil("d_horn_%d" % (n % 6), node.global_transform.affine_inverse() * horn.global_position, null, 1.3)
		h.create_tween().tween_property(h, "rotation:x", 14.0, 1.0)
		wurf(h, Vector3(randf_range(-1.5, 1.5), 0.15, -2.6), 2.4, 1.0, func(): ton("plumps", h.position, 0.0, 1.5))
		wegwerfen(h, 7.0)
		if s == main._my_id():
			hopp(5.0, Vector3(0, 0, -7.0))
		egon.was = "steht")
	spaeter(1.6, func(): sagen("…", _oben(egon), 1.0))
	spaeter(2.8, func():
		egon.was = "schaemt"
		rede(egon, EGON[n % EGON.size()], 3.4))
	spaeter(6.6, func():
		horn_m.mesh = MODELL.netz("d_horn_%d" % ((n + 1) % 6))
		horn.visible = true
		pop(horn_m, 0.5)
		ton("pop", egon.p, 2.0, 1.3)
		main.chips(wo(Vector3(0, 2.4, -0.3)), Color(1.0, 0.6, 0.9), 20)
		egon.was = "jubel"
		rede(egon, NEU[(n + 1) % NEU.size()], 3.2)
		ton("kamera", Vector3(-1.9, 1, -1.9), 0.0)
		jubel_ende(Vector3(0, 2.6, 0)))
	spaeter(10.4, func(): egon.was = "stolz")


func plaudern() -> void:
	rede(egon, ["Iiii-aaa… ich meine: Wieher. Glitzer. Zauber.", "Einmal Lächeln! Zweimal kostet extra!", "Alle Einhörner sind grau. Die weißen sind nur gewaschen.", "Ich pupse Regenbögen. Bitte Abstand halten."][randi() % 4], 3.6)


func bilder() -> Array:
	return [["esel", Vector3(0.4, 0, -4.4), Vector3(0, 1.5, 0), 0.45, gestellt(2, 0.45), 0.1], ["esel_neu", Vector3(-0.8, 0, -4.8), Vector3(0, 1.5, 0), 0.45, func():
		merke("n", 1)
		horn_m.mesh = MODELL.netz("d_horn_2")
		egon.was = "jubel"
		await get_tree().create_timer(0.5).timeout, 0.1]]
