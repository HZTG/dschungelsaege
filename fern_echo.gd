extends "res://spaetort.gd"
## Runde 219, Zone 20: der Echo-Fels im Wolkenwald. Ruft man hinein, kommt etwas zurück, nur nicht ganz dasselbe, und jedes Mal frecher.
## Beim fünften Mal klappt der Fels auf: Dahinter sitzt Murmeltier Manni mit einem Megafon. Das echte Echo hat Urlaub.

const PLATZ := AABB(Vector3(-3.2, 0, -2.2), Vector3(6.4, 4.0, 5.4))
const RUF := [["HALLO!", "WIE GEHT ES DIR?", "WER IST DA?", "KOMM RAUS!"], ["ECHO!", "ICH BIN STARK!", "DU BIST DOOF!", "ICH HACKE DICH UM!"], ["JODELADIHÜÜÜ!", "WIE SPÄT IST ES?", "WAS GIBT ES ZU ESSEN?", "SAG MAL KARTOFFEL!"]]
const ZURUECK := [["Hallo … allo … lo …", "Geht so … so … Rücken.", "Wer will das wissen … issen … issen?", "Geht nicht! Ich bin ein Echo! Ganz ehrlich … ehrlich …"],
	["Echo … cho … cho … Na, zufrieden?", "Ich bin stärker … ärker … ärker … und schöner.", "Selber … elber … elber … und du riechst nach Harz.", "Trau dich … au dich … Autsch, bitte nicht!"],
	["Bitte nicht noch mal … mal … mal …", "Zeit zum Zähneputzen … utzen … bei dir IMMER.", "Gestern gab es Suppe … uppe … Moment, wieso fragst du ein ECHO?", "Kartoffel … offel … Und jetzt du: Blaukraut bleibt Blaukraut … aukraut!"]]
const MANNI := [["Äh. Hallo. Das Echo hat Urlaub. Ich bin die Vertretung.", "Acht Stunden am Tag alles nachplappern! Weißt du, was die Leute rufen? Immer HALLO!"],
	["Erwischt! Aber gib zu: Ich bin besser als das Original!", "Das echte Echo wiederholt nur. Ich gebe WIDERWORTE. Das kostet extra."],
	["Schon wieder du! Ich habe gerade Pause!", "Das Echo hat eine Karte geschrieben. Da steht dreimal dasselbe drauf."]]

var klappe: Node3D
var manni: Dictionary


func _init() -> void:
	_spaet("echo", 20, 4.0, "Das freche Echo", "Lumi: Ruf mal was! Hier gibt es ein Echo. Aber pass auf, es hat gestern meine Frisur beleidigt.")
	bote_ = ["murmel", "br_mann", 1.35, "Mittagspause! Wenn du gleich HALLO rufst und keiner antwortet: Ich esse gerade. Äh. Ich bin NICHT das Echo."]
	schritte = 5
	pause = 4.4
	ende_s = 12.0
	reich = 4.2
	fokus = Vector3(0, 1.2, -0.4)
	danke = "Manni gibt dir Schweigegeld. Du hast NICHTS gesehen."


func bauen_() -> void:
	fest("d_fels_0")
	klappe = teil("d_fels_1", Vector3(0, 0, -0.62), null, 1.25)
	manni = tier("murmel", Vector3(0, 0.0, 0.05), 0.0, 0.95, "br_mann", 1.35)
	teil("d_megafon", Vector3(0, -0.52, -0.12), manni.ar)
	manni.n.visible = false
	tafel("ECHO-FELS\nBitte deutlich\nrufen!", Vector3(-2.6, 0, -0.9), 0.4, false, 32)
	saeule(1.5, 3.0, Vector3(0, 0, 1.6))


func wort(st: int) -> String:
	return tr("%s rufen") % ("\"" + tr(RUF[x("n") % RUF.size()][mini(st, 3)]) + "\"") if st < 4 else "Hinter den Fels schauen"


func schritt(st: int, n: int, s: int, _i: int) -> void:
	spieler_sagt(s, RUF[n % RUF.size()][st - 1], 1.3)
	ton("ausruf", Vector3(0, 1, -2), 0.0)
	spaeter(1.5, func():
		sagen(ZURUECK[n % ZURUECK.size()][st - 1], Vector3(0, 3.0, 0.4), 3.0)
		pop(klappe, 0.07, 0.7)
		for k in 3:
			spaeter(0.32 * k, func(): ton("br_brummig", Vector3(0, 1, 0), 1.0 - 5.0 * k, 1.35)))


func ende(n: int, _s: int, _i: int) -> void:
	var m: Array = MANNI[n % MANNI.size()]
	manni.n.visible = true
	manni.was = "haende"
	ton("creak", Vector3.ZERO, 4.0, 0.8)
	var tw := klappe.create_tween()
	tw.tween_property(klappe, "rotation:x", -1.5, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	spaeter(0.45, func():
		ton("bumm", Vector3.ZERO, 0.0, 1.2)
		main.chips(wo(Vector3(0, 0.3, -1.6)), Color(0.7, 0.75, 0.75), 24))
	spaeter(1.0, func():
		manni.was = "schaemt"
		rede(manni, m[0], 3.4))
	spaeter(4.8, func():
		manni.was = "wut"
		rede(manni, m[1], 4.0)
		jubel_ende(Vector3(0, 2.6, -0.4)))
	spaeter(9.2, func():
		manni.was = "haende"
		rede(manni, "Und jetzt Klappe zu. … Nein, die ANDERE Klappe.", 2.2))
	spaeter(11.0, func():
		klappe.create_tween().tween_property(klappe, "rotation:x", 0.0, 0.5)
		ton("stein", Vector3.ZERO, 2.0)
		spaeter(0.6, func(): manni.n.visible = false))


func plaudern() -> void:
	sagen(["Hatschi … tschi … tschi. Äh. Das war der Fels.", "Mir ist langweilig … eilig … eilig …", "Ruf doch mal was … was … Ich habe sonst nichts vor."][randi() % 3], Vector3(0, 3.0, 0.4), 3.2)
	ton("br_brummig", Vector3(0, 1, 0), -2.0, 1.35)


func bilder() -> Array:
	return [["echo", Vector3(1.4, 0, -7.0), Vector3(0, 1.5, 0), 0.45, gestellt(1, 2.2), 0.1], ["echo_ende", Vector3(-1.3, 0, -5.4), Vector3(0, 1.0, 0), 0.45, gestellt(4, 2.6), 0.12]]
