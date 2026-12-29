extends "res://spaetort.gd"
## Runde 219, Zone 25: Zollbeamter Dachs bewacht die Uralt-Grenze. Mitten auf der Wiese steht eine Schranke, links und rechts daneben ist nichts.
## Pass zeigen, Tasche auf, Formular unterschreiben, dann geht sie auf. Und dann war es die falsche Richtung. In der Tasche findet er jedes Mal
## etwas anderes. Stand: prog.fern.zoll {n: Stempel im Pass}

const PLATZ := AABB(Vector3(-3.6, 0, -2.6), Vector3(7.2, 3.2, 4.4))
const PASS := ["Auf dem Foto sehen Sie wacher aus. Und das ist ein Foto von einem Toast.", "Beruf: Holzfäller. Hobby: Holz fällen. Sehr verdächtig.", "Hier steht: Größe eins achtzig. Stellen Sie sich mal auf die Zehen."]
const KRAM := [["Eine Ente. Mit Sonnenbrille. Reist sie allein?", "Einfuhr von Enten nur paarweise!"], ["Ein Kaktus! In der HOSENTASCHE? Respekt.", "Der Kaktus darf rein. Sie überlege ich mir noch."], ["Eine Gabel. Wo ist das Schnitzel? WO IST DAS SCHNITZEL?", "Kein Schnitzel, keine Einreise. Ach, na gut."],
	["Und was ist DAS? … Hübsche Herzchen.", "Größe XL. Notiert. Für … die Akten."], ["Ein Goldfisch. Hat ER einen Pass?", "Er sagt nichts. Der ist Profi."]]
const FORMULAR := ["Formular 7b, bitte! Unterschrift hier, hier, hier und auf meinem Bauch.", "Einmal 7b in dreifacher Ausführung. Der vierte ist für meine Mutter.", "Dieses Formular bestätigt, dass Sie das Formular bekommen haben."]
const FALSCH := ["HALT! Sie kommen ja von DIESER Seite! Noch mal zurück, bitte.", "Willkommen! Sie sind jetzt … genau da, wo Sie vorher waren.", "Gute Reise! Außen herum wäre übrigens schneller gewesen."]

var dachs: Dictionary
var schranke: Node3D
var stempel: Node3D
var fundsache: MeshInstance3D
var auf := 0.0
var stand_: Label3D


func _init() -> void:
	_spaet("zoll", 25, 4.2, "Zoll an der Uralt-Grenze", "Lumi: Da steht eine Schranke mitten im Wald. Links ist nichts, rechts ist nichts. Und ein Dachs passt auf.")
	bote_ = ["dachs", "br_tief", 1.15, "HALT! Sie wollten doch gerade zur Grenze! Nicht? Dann wollen Sie es jetzt. Mitkommen!"]
	schritte = 5
	pause = 3.8
	ende_s = 11.0
	reich = 3.8
	fokus = Vector3(-1.4, 1.3, -0.4)
	danke = "Der Dachs erstattet dir den Zoll. Er hat sich verrechnet."


func bauen_() -> void:
	auf = 0.0
	fest("d_zollhaus", Vector3(-1.9, 0, 0.6))
	dachs = tier("dachs", Vector3(-1.9, 0.25, 0.75), 0.0, 1.15, "br_tief", 1.15)
	dachs.hut = 2.0
	dachs.was = "stolz"
	stempel = teil("d_stempel", Vector3(0, -0.52, -0.1), dachs.ar)
	schranke = gelenk(Vector3(-0.25, 0.95, -0.6))
	teil("d_schranke", Vector3.ZERO, schranke)
	for px in [-0.25, 3.2]:
		fest("d_pfosten", Vector3(px, 0, -0.6))
	stand_ = tafel("", Vector3(2.6, 0, 0.9), -0.4, true, 32)
	fundsache = teil("d_kram_0", Vector3.ZERO, null, 1.15)
	fundsache.visible = false
	planke(Vector3(1.8, 1.2, 1.4), Vector3(-1.9, 0.6, 0.6))
	_tafel()


func _tafel() -> void:
	stand_.text = tr("URALT-GRENZE\nBitte anstellen.\nAuch wenn keiner da ist.\nStempel im Pass: %d") % x("n")


func regung(delta: float) -> void:
	schranke.rotation.z = lerpf(schranke.rotation.z, auf, minf(1.0, delta * 4.0))


func wort(st: int) -> String:
	return ["Den Pass zeigen", "Die Tasche aufmachen", "Das erklären", "Formular 7b unterschreiben", "Durch die Schranke gehen"][st]


func _stempeln(mal: int) -> void:
	for k in mal:
		spaeter(0.35 * k, func():
			dachs.ar.rotation.x = 2.4
			ton("bumm", dachs.p, -2.0, 1.9)
			ton("papier", dachs.p, 0.0)
			main.chips(wo(Vector3(-1.9, 1.25, -0.4)), Color(0.9, 0.3, 0.25), 6))


func schritt(st: int, n: int, s: int, _i: int) -> void:
	var k: Array = KRAM[n % KRAM.size()]
	match st:
		1:
			ton("papier", dachs.p, 2.0)
			dachs.was = "haende"
			rede(dachs, PASS[n % PASS.size()], 3.4)
		2:
			var p = main._player(s)
			fundsache.mesh = MODELL.netz("d_kram_%d" % (n % KRAM.size()))
			fundsache.position = node.global_transform.affine_inverse() * p.global_position + Vector3(0, 1.0, 0) if p else fokus
			fundsache.visible = true
			ton("pop", fokus, 2.0)
			wurf(fundsache, Vector3(-2.45, 1.45, -0.4), 1.4, 0.8, func(): pop(fundsache))
			dachs.was = "zeigt"
			spaeter(1.0, func(): rede(dachs, k[0], 2.8))
		3:
			spieler_sagt(s, ["Das gehört mir nicht. Das wohnt nur da.", "Die Hose ist geliehen.", "Ich kann das erklären. … Nein, doch nicht."][n % 3], 1.6)
			dachs.was = "haende"
			spaeter(1.8, func(): rede(dachs, k[1], 2.4))
		4:
			dachs.was = "steht"
			rede(dachs, FORMULAR[n % FORMULAR.size()], 3.6)
			_stempeln(4)
	if st != 4:
		spaeter(3.6, func(): dachs.was = "stolz")


func ende(n: int, _s: int, _i: int) -> void:
	auf = 1.35
	fundsache.visible = false
	ton("kette", schranke.position, 3.0)
	ton("trillerpfeife", dachs.p, 0.0)
	dachs.was = "jubel"
	rede(dachs, "SCHRANKE AUF! Alles tritt zurück! Bitte zügig durchgehen!", 3.0)
	_tafel()
	spaeter(1.4, func(): jubel_ende(Vector3(1.4, 2.4, -0.6)))
	spaeter(5.0, func():
		dachs.was = "zeigt"
		rede(dachs, FALSCH[n % FALSCH.size()], 3.6))
	spaeter(8.2, func():
		auf = 0.0
		ton("creak", schranke.position, 2.0)
		spaeter(0.5, func(): ton("bumm", schranke.position, 2.0, 1.2))
		dachs.was = "stolz")


func plaudern() -> void:
	rede(dachs, ["Haben Sie etwas zu verzollen? Einen Baum vielleicht?", "Drumherumgehen ist verboten! … Bitte. Es ist sonst so leer hier.", "Seit 300 Jahren keine besonderen Vorkommnisse. Außer dem Butterbrot.", "Ohne mich könnte hier ja jeder einfach geradeaus gehen!"][randi() % 4], 3.8)


func bilder() -> Array:
	return [["zoll", Vector3(-1.2, 0, -5.4), Vector3(-0.2, 1.3, 0), 0.45, gestellt(1, 1.6), 0.1], ["zoll_ende", Vector3(-1.2, 0, -5.4), Vector3(0.1, 1.4, 0), 0.45, gestellt(4, 1.8), 0.1]]
