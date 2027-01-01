extends "res://zielmodul.gd"
## Update 224 (Ideenwand "Jeder Händler ruft anders"): kommst du an einem Stand vorbei, hörst du erst sein Zeichen (Brötchenglocke, Hammer,
## Amboss ...), dann ruft der Händler mit eigener Stimme, was er verkauft. So findest du alles ohne Schild.
## Jeder Rechner macht das für sich. Es ruft immer nur einer, und keiner ruft, wenn gerade etwas anderes los ist.

const LP := preload("res://lagerplan.gd")
const HOERT := Vector2(5.0, 21.0)       # so weit weg ruft er dich
const RUHE := 9.0                       # Sekunden zwischen zwei Rufen
const WIEDER := 75.0                    # derselbe Händler ruft frühestens so viel später wieder
## Ort im Lagerplan: [Stimme (brabbeln.gd), Tonhöhe, Zeichen, Tonhöhe, wie oft, Mund (im Raum des Orts), Rufe]
const STAENDE := {
	"Brot": ["oma", 1.05, "bell", 1.5, 2, Vector3(0, 2.0, -0.6), ["Brot! Warmes Brot! Hör mal, wie das knackt!", "Brötchen! Außen knusprig, innen Brötchen!", "Frisches Brot! Nur eins ist angebissen!"]],
	"AffenStand": ["affe", 1.0, "schnatter", 1.1, 1, Vector3(0, 2.1, -0.4), ["Bananen! Heute nur einmal geklaut!", "Uh uh! Billig! Fast echt!", "Kauf, kauf! Sonst esse ich es selbst!"]],
	"rucksack": ["hektisch", 0.95, "stoff", 0.8, 2, Vector3(0, 2.3, -3.2), ["Rucksäcke! Riesige Rucksäcke! Da passt deine Tante rein!", "Flicken, nähen, stopfen! Wer hat Löcher?", "Taschen! Taschen in Taschen!"]],
	"auktion": ["mann", 1.15, "hammer", 0.8, 3, Vector3(0, 2.2, -1.4), ["Zum Ersten, zum Zweiten, wer will noch mal?", "Holz unterm Hammer! Wer bietet mehr?", "Nicht kratzen, sonst hast du geboten!"]],
	"Holzhof": ["frau", 0.95, "klack", 0.7, 3, Vector3(2.45, 2.5, -0.45), ["Holz! Ich kaufe Holz! Krumm, gerade, egal!", "Her mit den Stämmen! Die Kasse juckt!", "Holz gegen Münzen! Gleich hier bei Hanne!"]],
	"schmiede": ["brummig", 0.95, "amboss", 1.0, 3, Vector3(0, 2.3, -3.8), ["Äxte! Scharf, schärfer, autsch!", "Stumpfe Axt? Komm her, das tut mir in der Seele weh!", "Heißes Eisen! Bitte nicht ablecken!"]],
	"huette": ["tief", 1.0, "trillerpfeife", 1.0, 1, Vector3(0, 2.3, -1.2), ["Helfer! Fleißige Helfer! Fast alle sind wach!", "Wer braucht starke Arme? Hier stehen sechs!", "Helfer zu haben! Sie essen auch nur ein bisschen viel!"]],
	"Karawane": ["opa", 0.9, "schelle", 0.8, 3, Vector3(0, 2.5, 2.2), ["Seltene Sachen! Von so weit weg, dass ich es vergessen habe!", "Schätze! Gewürze! Ein müdes Lama!", "Aus fernen Ländern! Nur heute!"]],
	"Flohmarkt": ["affe", 1.15, "scheppern", 1.2, 1, Vector3(0, 2.0, -1.2), ["Flohmarkt! Alles alt! Manches sogar älter!", "Krimskrams! Kramskrims! Ohne Flöhe, versprochen!", "Ein Schuh! Ein einzelner Schuh!"]],
	"KleinerLaden": ["opa", 1.05, "klingel", 0.8, 1, Vector3(-0.8, 2.3, -1.6), ["Kleiner Laden, kleine Preise!", "Komm rein! Ach nee, passt ja keiner rein.", "Alles da, was keiner sucht!"]],
	"Taverne": ["tief", 1.05, "prost", 1.0, 1, Vector3(0, 2.4, -8.2), ["Suppe! Saft! Ein Stuhl, der fast nicht wackelt!", "Durst? Hunger? Langeweile? Alles hier rein!", "Heute gibt es Eintopf! Wie gestern! Und morgen!"]],
	"Eisdiele": ["tier", 1.1, "pling", 1.3, 3, Vector3(0, 2.3, -0.8), ["Eis! Kaltes Eis! Warmes ist leider aus!", "Quak! Schleck dich schlapp!", "Drei Kugeln! Eine fällt immer runter!"]],
	"Harzkueche": ["frau", 1.15, "blubber", 1.0, 2, Vector3(0, 2.3, -2.0), ["Harzbonbons! Kleben super. Auch an der Hose!", "Seife, Leim, Bonbons! Bitte nicht verwechseln!", "Es blubbert! Dann ist es gut!"]],
	"hafen": ["mann", 0.9, "hupe", 1.4, 1, Vector3(0, 2.3, -3.2), ["Große Fracht! Holz für den Himmel!", "Das Luftschiff will Holz! Viel Holz! Mehr Holz!", "Einsteigen! Also nur das Holz!"]],
}

var halter: Node3D
var blase: Label3D
var rest := 0.0
var warte := 8.0
var wann := {}                          # Ort -> Sekunden bis er wieder ruft
var zuletzt := {}                       # Ort -> Nummer des letzten Rufs


func bauen() -> void:
	if headless:
		return
	halter = Node3D.new()
	add_child(halter)
	blase = fk.blase(halter, 0.0)
	blase.set_meta("wer", halter)


static func mund(k: String) -> Vector3:
	return Transform3D(Basis(Vector3.UP, LP.dreh(k)), LP.ort(k)) * (STAENDE[k][5] as Vector3)


## Ist der Händler gerade da?
func da(k: String) -> bool:
	if not LP.PLAN.has(k) or main.baustellen.zu(k):
		return false
	if k == "Karawane":
		return main.draussen.karawane.offen()
	if k == "Eisdiele":
		return fk.eisdiele.node != null
	if k == "Harzkueche":
		return fk.harzkueche.node != null
	return true


func _process(delta: float) -> void:
	if headless or main == null or blase == null or not main.in_game or main.local_player == null:
		return
	for k in wann:
		wann[k] -= delta
	if rest > 0.0:
		rest -= delta
		blase.visible = rest > 0.0
		return
	warte -= delta
	if warte > 0.0:
		return
	warte = 0.6
	var dz: float = main.day_time
	if dz < 0.26 or dz > 0.8 or main.overlay_kind != "" or main.film.an or main.anfang.aktiv() or main.hud2.ruhe() or not main.tutor.fertig() or fk.gerede.rest > 0.0 or fk.bandheld.spiele:
		return
	var k := naechster(main.local_player.global_position)
	if k != "":
		rufen(k)


## Der nächste Stand, der dich hören kann und noch nicht dran war
func naechster(p: Vector3) -> String:
	var best := ""
	var weit := HOERT.y
	for k in STAENDE:
		if float(wann.get(k, 0.0)) > 0.0 or not da(k):
			continue
		var w := Vector2(p.x, p.z).distance_to(Vector2(mund(k).x, mund(k).z))
		if w < weit and w > HOERT.x:
			weit = w
			best = k
	return best


func rufen(k: String) -> void:
	var s: Array = STAENDE[k]
	warte = RUHE
	wann[k] = WIEDER
	var nr := (int(zuletzt.get(k, randi() % 3)) + 1) % (s[6] as Array).size()
	zuletzt[k] = nr
	halter.global_position = mund(k)
	halter.set_meta("stimme", [s[0], s[1]])
	for i in int(s[4]):  # erst sein Zeichen
		get_tree().create_timer(i * 0.28).timeout.connect(func(): main.play_sfx(s[2], mund(k), 0.0, s[3]))
	rest = 1.0 + 3.6
	blase.visible = false
	get_tree().create_timer(0.35 * int(s[4])).timeout.connect(func():
		blase.text = tr(s[6][nr])
		blase.visible = rest > 0.0)
	if k == "Holzhof" and not fk.haendler224.stand[0].is_empty():
		fk.haendler224.stand[0].person.macht("wink", 3.0)


func selbsttest() -> Array:
	var f := []
	var stimmen := {}
	for k in STAENDE:
		var s: Array = STAENDE[k]
		if not LP.PLAN.has(k):
			f.append("haendlerrufe: %s steht nicht im Lagerplan" % k)
		if not headless and not (main.sfx.has(s[2]) and main.sfx.has("br_" + str(s[0]))):
			f.append("haendlerrufe: Klang fehlt bei %s" % k)
		stimmen["%s%s" % [s[2], s[3]]] = true
	if stimmen.size() != STAENDE.size():
		f.append("haendlerrufe: zwei Händler klingen gleich")
	return f


func posen() -> void:
	fk.orte_alle = true
	for k in ["Brot", "AffenStand", "rucksack", "auktion", "schmiede", "huette", "Flohmarkt", "KleinerLaden", "Taverne", "Eisdiele", "Harzkueche", "hafen"]:
		main.shot_posen.append(["ruf_" + k.to_lower(), func():
			main.day_time = 0.45
			rest = 0.0
			var m := mund(k)
			var vor: Vector3 = Basis(Vector3.UP, LP.dreh(k)) * Vector3(1.5, 0, -6.5)
			main._pose(main._flat(m) + vor + Vector3(0, 0.5, 0), m, 0.0)
			await main.get_tree().create_timer(1.2).timeout
			rufen(k)
			await main.get_tree().create_timer(1.6).timeout])
