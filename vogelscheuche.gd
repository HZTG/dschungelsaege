extends "res://zielmodul.gd"
## Update 213: die Vogelscheuche am Helfer-Hof. Wer ihr mit [E] seinen Hut aufsetzt, dem sieht sie jeden Camp-Tag ein bisschen ähnlicher:
## erst der Hut, dann Hemd, Arme, Beine, Bart und zuletzt das Gesicht. Ganz am Ende winkt sie, wenn man vorbeikommt.
## Setzt jemand anderes seinen Hut auf, fängt sie von vorn an. Der Host zählt: main.prog.scheuche {wer, sk, hut, n: Teile, tag}
## Runde 215: sie sagt jedem sehr ehrlich, wie er heute aussieht (URTEIL), und die Krähe hält eine Kelle mit Halmen hoch. Jeden Camp-Tag hat sie
## einen anderen Geschmack: wer passend angezogen wiederkommt, bekommt zehn Halme und einmal am Tag eine Kleinigkeit. Alle hören mit.

const GLB := "camp213"
const DATEI := "res://models/camp213.glb"
const LP := preload("res://lagerplan.gd")
const FIGUREN := preload("res://figuren.gd")
const BAU := preload("res://figurbau.gd")
const SICHT := 60.0
## Teile in dieser Reihenfolge: [Stroh, echt, was sie dazu sagt]
const TEILE := [
	["", "hut", "Knister. Mit Hut denkt es sich viel besser."],
	["VsTorso", "Torso", "Knister. Das Hemd kratzt. Schön!"],
	["VsArmR", "ArmR", "Knister. Mit dieser Hand kann man etwas fällen."],
	["VsArmL", "ArmL", "Knister. Zwei Hände! Jetzt kann ich klatschen."],
	["VsBeinL", "LegL", "Knister. Ich habe heute Nacht einen Schritt geübt."],
	["VsBeinR", "LegR", "Knister. Tanzen wir später?"],
	["", "bart", "Knister. Kitzelt dich deiner auch so?"],
	["VsKopf", "Head", "Hallo! Ich bin du. Oder bist du ich?"],
]

const L := preload("res://lookliste.gd")
## Was sie heute schön findet: [Satz, Schlüssel, Wert]. "f" = Farbe aus L.FARBEN
const GESCHMACK := [["Heute mag ich nur Rot. Wie ein Paprika im Glück.", "f", 1], ["Heute zählt der Hut. Ohne Hut bist du nur ein Hals mit Ende.", "hut", 0], ["Heute liebe ich Blau. Es passt so gut zum Himmel, und der kommt auch jeden Tag.", "f", 8],
	["Heute will ich nackte Knie sehen. Kurze Hosen sind Mut.", "ho", 1], ["Heute mag ich Gelb. Es erinnert mich an mich.", "f", 3], ["Heute gehört etwas um den Hals. Mir ist sonst immer so kalt beim Zuschauen.", "hl", 0],
	["Heute mag ich Grün. Dann sieht man dich wenigstens nicht.", "f", 5], ["Heute trägt man Umhang. Falls plötzlich jemand gerettet werden muss.", "um", 0], ["Heute mag ich Brillen. Da sieht man gleich klüger aus, auch wenn es nicht stimmt.", "bl", 0], ["Heute ist Jackentag. Das habe ich so bestimmt.", "ja", 0]]
const HUT_SATZ := {-2: ["Wo ist dein Hut? Hat ihn jemand geklaut, oder ist er freiwillig gegangen?"], -1: ["Die Mütze ist in Ordnung. Ordnung ist kein Kompliment.", "Deine Mütze sieht aus, als hätte sie schon aufgegeben."], 0: ["Ein Zylinder! Wohnt da ein Kaninchen drin, oder bist du das Kaninchen?"],
	1: ["Ein Cowboyhut. Und wo ist die Kuh? Ach so, entschuldige."], 2: ["Ein Piratenhut im Wald. Hast du dein Schiff verloren oder deine Landkarte?"], 3: ["Eine Kochmütze! Hoffentlich kochst du besser, als du dich anziehst."], 4: ["Eine Banane auf dem Kopf. Die Affen reden schon über dich. Gut reden sie nicht."],
	5: ["Ein Pilz auf dem Kopf! Ist der angewachsen? Dann fass ihn lieber nicht an."], 6: ["Ein Wikingerhelm. Damit kommst du durch keine Tür, aber mit viel Würde."], 7: ["Ein Strohhut! Das ist mein Cousin Gerd. Sag Gerd einen schönen Gruß."], 8: ["Ein Propeller! Und trotzdem stehst du noch hier. Schade."],
	9: ["Ein Partyhut. Wer feiert denn? Niemand? Ach, du armes Ding."], 10: ["Blumen auf dem Kopf. Gieß dich bitte jeden Tag."]}
const FARB_SATZ := ["Oben %s, unten %s. Hast du dich im Dunkeln angezogen oder mit Absicht?", "%s und %s zusammen. Meine Augen sind Knöpfe, und sogar die tun weh.", "%s mit %s. Mutig! Mutig ist das Wort, das man sagt, wenn man lügen möchte.", "%s trifft %s. Die beiden kannten sich vorher nicht, das merkt man."]
const EINTON := "Alles in %s. Bist du ein Mensch oder ein Eimer Farbe?"
const BART_SATZ := {0: ["Dein Vollbart ist so dicht, da wohnen bestimmt zwei Vögel zur Miete."], 1: ["Der Bart ist kurz. Hatte er noch einen Termin?"], 2: ["Ein Schnurrbart! Er sieht aus wie eine Raupe, die sich ausruht."], 3: ["Ein Zwirbelbart! Kann man damit Radio hören?"], 4: ["Der Bart sitzt nur am Kinn. Ist der Rest noch auf dem Weg?"],
	5: ["Ein Zopf im Bart! Wenn ich daran ziehe, geht dann irgendwo ein Licht an?"], 6: ["Ganz ohne Bart. So nackt wie eine Kartoffel, aber eine nette."]}
const KOERPER_SATZ := [["kb", 75, 100, "Der Bauch ist wunderbar rund. Darauf könnte man prima ein Buch ablegen."], ["kb", 0, 25, "Du bist ja dünner als mein linker Arm, und der ist ein Besenstiel."], ["kg", 75, 100, "Du bist so groß, bei dir oben schneit es bestimmt früher."], ["kg", 0, 25, "Bist du klein, oder stehst du weiter weg?"],
	["ks", 75, 100, "Diese Schultern! Gehst du durch Türen oder nimmst du sie einfach mit?"], ["kl", 75, 100, "Beine bis zum Hals! Wie ein Storch, nur ohne Aufgabe."], ["kl", 0, 25, "Deine Beine sind so kurz, die Stiefel berühren sich mit dem Gürtel."], ["", 0, 0, "Der Körper ist ganz normal. Gähn. Entschuldige, das war der Wind."]]
const EXTRA_SATZ := [["sc", 6, "Häschen an den Füßen. Hoppel bitte weiter, hier gibt es nichts zu sehen."], ["sc", 7, "Taucherflossen! Das nächste Meer ist drei Tage entfernt. Mit den Dingern fünf."], ["ho", 5, "Ein Rock mit Karos! Luftig. Das würde meiner Stange auch gefallen."], ["ho", 6, "Bist du im Schlafanzug? Ich frage nur, weil es Mittag ist."],
	["um", 3, "Ein Königsmantel! Und wo ist dein Volk? Das da sind Hühner."], ["bl", 7, "Eine Augenklappe! So siehst du nur die Hälfte von dir. Glück gehabt."], ["bl", 4, "Eine Herzbrille! Verliebst du dich in Bäume, bevor du sie fällst?"], ["na", 4, "Deine Nase war schon da, als du noch um die Ecke warst."], ["ha", 7, "Ein Irokese! Damit kannst du Laub harken."]]
const ENDE_SATZ := ["%d von 10 Halmen. Und ich war heute gut gelaunt.", "%d von 10 Halmen. Die Krähe hätte weniger gegeben.", "%d von 10 Halmen. Morgen ist auch noch ein Tag. Zieh dich dann um."]
const ENDE_GUT := "Zehn von zehn Halmen! Ich würde klatschen, aber meine Hände sind Heu!"

var kelle: Node3D
var kelle_l: Label3D
var kelle_t := 0.0
var folge: Array = []           # Sätze, die noch kommen
var urteil_ms := {}             # Host: Spieler -> zuletzt gefragt
var teile := {}                 # Stroh-Name -> [Stroh, echt]
var hut: Node3D
var bart: MeshInstance3D
var kraehe: Node3D
var blase: Label3D
var blase_t := 0.0
var stand := ""
var acc := 0.0
var neu_t := 0.0                # gerade ist ein Teil dazugekommen: kurz wackeln


func st() -> Dictionary:
	var d = main.prog.get("scheuche", {})
	return d if d is Dictionary else {}


func tag() -> int:
	return int(main.draussen.klima.tage())


func offen() -> bool:
	return node != null


func bauen() -> void:
	PLATZ = AABB(Vector3(-0.9, 0, -0.9), Vector3(1.8, 2.5, 1.8))
	node = Node3D.new()
	node.name = "Vogelscheuche"
	main.add_child(node)
	main.lager_platz(node, PLATZ)
	fk.kollision(node, [[Vector3(0.7, 2.0, 0.7), Vector3(0, 1.0, 0)]])
	fk.teil(node, GLB, "VsPfahl", Vector3.ZERO)
	if headless:
		return
	blase = fk.blase(node, 2.75)
	kraehe = fk.teil(node, GLB, "VsKraehe", Vector3(0.72, 1.18, 0.24), -0.5)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	acc -= delta
	if acc < 0.0:
		acc = 1.0
		if host():
			_host()
		_abgleich()
	if headless or main.local_player == null or not fk.nah(node, SICHT):
		return
	_leben(delta)


## Host: an jedem neuen Camp-Tag ein Teil mehr
func _host() -> void:
	var d := st()
	if d.is_empty() or int(d.get("tag", 0)) == tag() or int(d.get("n", 0)) >= TEILE.size():
		return
	var neu := d.duplicate()
	neu["n"] = int(d.n) + 1
	neu["tag"] = tag()
	main.prog["scheuche"] = neu
	main.sync_prog.rpc(main.prog)


func _abgleich() -> void:
	var d := st()
	if headless:
		return
	var look: Dictionary = main.look.aussehen(str(d.get("wer", "")), int(d.get("sk", 0)))
	var key := "%s%d%d%d%d" % [d.get("wer", ""), int(d.get("sk", 0)), int(d.get("hut", -1)), int(d.get("n", 0)), hash(look)]
	if key == stand:
		return
	if stand != "":
		neu_t = 1.0
	stand = key
	var n := int(d.get("n", 0))
	var sk := int(d.get("sk", 0))
	for i in TEILE.size():
		var t: Array = TEILE[i]
		if t[0] != "":
			_tausch(t[0], t[1], n > i, look)
	if hut:
		hut.queue_free()
		hut = null
	if n > 0 and n < TEILE.size():  # das ganze Gesicht bringt den Hut schon mit
		hut = _hut(int(d.get("hut", -1)), sk)
	if bart == null:
		bart = _auszug(["Beard", "BeardLight"])
	FIGUREN._faerben(main, bart, sk)
	bart.visible = n > 6 and n < TEILE.size()


## Stroh oder das echte Teil vom Holzfäller, beide am selben Gelenk
func _tausch(stroh: String, echt: String, ist_echt: bool, look: Dictionary) -> void:
	if not teile.has(stroh):
		var m := MeshInstance3D.new()
		node.add_child(m)
		teile[stroh] = [fk.teil(node, GLB, stroh, main.glb_pos(FIGUREN.HOLZ, echt)), m]
		for mi in teile[stroh]:
			mi.visibility_range_end = SICHT + 10.0
	teile[stroh][0].visible = not ist_echt
	teile[stroh][1].visible = ist_echt
	if ist_echt:   # genau die Kleidung und der Körper von dem, der ihr den Hut gegeben hat
		teile[stroh][1].mesh = BAU.netze(main, look)[echt]
		teile[stroh][1].position = BAU.gelenke(BAU.koerper(look))[echt]


## Nur einzelne Flächen aus dem Kopf (Mütze oder Bart)
func _auszug(namen: Array) -> MeshInstance3D:
	var me: Mesh = main.glb_mesh(FIGUREN.HOLZ, "Head")
	var am := ArrayMesh.new()
	for si in me.get_surface_count():
		var m := me.surface_get_material(si)
		if m and m.resource_name in namen:
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, me.surface_get_arrays(si))
			am.surface_set_material(am.get_surface_count() - 1, m)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.position = main.glb_pos(FIGUREN.HOLZ, "Head")
	node.add_child(mi)
	return mi


func _hut(nr: int, sk: int) -> Node3D:
	if nr < 0:
		var mi := _auszug(["Hat", "Wool"])
		FIGUREN._faerben(main, mi, sk)
		return mi
	var l: Node = main.look
	var h: MeshInstance3D = fk.teil(node, "look", "Hut%d" % nr, main.glb_pos(FIGUREN.HOLZ, "Head") + Vector3(0, (0.2 + l.KOPF_TIEF) * l.KOPF - l.KOPF_TIEF, 0), 0.0, l.KOPF)
	return h


func _leben(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	neu_t = maxf(0.0, neu_t - delta)
	var n := int(st().get("n", 0))
	var wind := sin(t * 1.1) * 0.02 + sin(t * 23.0) * 0.07 * neu_t
	node.rotation.z = wind
	var nah: bool = fk.nah(node, 7.0)
	for i in 2:
		var arm: String = ["VsArmL", "VsArmR"][i]
		if not teile.has(arm):
			continue
		var s := -1.0 if i == 0 else 1.0
		for mi in teile[arm]:   # Arme auf dem Querholz. Ist sie fertig, winkt sie mit rechts
			var winkt: bool = i == 1 and n >= TEILE.size() and nah
			mi.rotation = Vector3(0, 0, s * (2.5 + sin(t * 7.0) * 0.35 if winkt else 1.45 + sin(t * 1.3 + i) * 0.05))
	for k in ["VsKopf"]:
		if teile.has(k):
			for mi in teile[k]:
				mi.rotation.z = sin(t * 0.7) * 0.05
	if n >= TEILE.size() and nah and teile.has("VsKopf"):   # das fertige Gesicht schaut dir nach
		var l: Vector3 = node.to_local(main.local_player.global_position)
		teile["VsKopf"][1].rotation.y = lerp_angle(teile["VsKopf"][1].rotation.y, clampf(atan2(-l.x, -l.z), -0.9, 0.9), minf(1.0, delta * 3.0))
	kraehe.position.y = 1.18 + absf(sin(t * 3.0)) * 0.05 * float(int(t) % 5 == 0)
	kraehe.rotation.y = -0.5 + sin(t * 0.6) * 0.5
	if blase_t > 0.0:
		blase_t -= delta
		blase.visible = blase_t > 0.0
		if blase_t <= 0.0 and not folge.is_empty():
			_sag(folge.pop_front())
			if folge.is_empty():
				_kelle_hoch()
	if kelle_t > 0.0:
		kelle_t -= delta
		kelle.visible = kelle_t > 0.0
		kelle.position.y = 1.5 + 0.35 * smoothstep(0.0, 0.4, minf(kelle_t, 7.0 - kelle_t)) + sin(t * 6.0) * 0.02


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if node == null or blase_t > 0.0 or not fk.nah(node, 3.6):
		return []
	return ["scheuche"] if fk.schaut(node.global_position + Vector3(0, 1.3, 0), 3.4, 0.86) else []


func meine() -> bool:
	return str(st().get("wer", "")) == fk.ich()


func prompt(_t: Array) -> String:
	return "[E] Fragen, wie du heute aussiehst" if meine() else "[E] Ihr deinen Hut aufsetzen"


## Erst der Hut, danach (und bei allen, denen sie schon ähnlich sieht) das ehrliche Urteil
func use(_t: Array) -> void:
	if meine():
		req_urteil.rpc_id(1)
	else:
		req_hut.rpc_id(1)


# ---------------------------------------------------------------- Runde 215: das Urteil

func geschmack() -> Array:
	return GESCHMACK[posmod(tag(), GESCHMACK.size())]


## Farbe eines Stücks als Nummer in L.FARBEN (die eigene Farbe zählt als die nächste in der Liste)
func farbe(d: Dictionary, sk: int, k: String) -> int:
	var f: int = L.wert(d, k + "_a")
	if f > 0 and f < L.FREI:
		return f
	var c: Color = L.farbe(L.FARBEN, f) if f > 0 else main.SKINS[clampi(sk, 0, main.SKINS.size() - 1)].a if k == "ob" and L.wert(d, "ob") == 0 else L.STUECKE[k][L.wert(d, k)][2]
	var best := 1
	for i in range(1, L.FARBEN.size()):
		var a: Color = L.FARBEN[i][1]
		var b: Color = L.FARBEN[best][1]
		if Vector3(a.r - c.r, a.g - c.g, a.b - c.b).length() < Vector3(b.r - c.r, b.g - c.g, b.b - c.b).length():
			best = i
	return best


func gefaellt(d: Dictionary, sk: int) -> bool:
	var g := geschmack()
	match str(g[1]):
		"f":
			var hell := {5: [4, 5], 8: [7, 8, 9], 1: [1, 12]}  # Hellgrün ist auch Grün
			var teile_ := ["ob", "ho"] + ["ja", "um", "hl"].filter(func(k): return L.wert(d, k) > 0)
			return teile_.any(func(k): return farbe(d, sk, k) in hell.get(int(g[2]), [g[2]]))
		"hut":
			return int(d.get("hut", -1)) >= 0
		"ho":
			return L.wert(d, "ho") in L.KURZ
	return L.wert(d, str(g[1])) > 0


## Host: was sie sagt, als [Satz, Werte ...]. Der letzte Eintrag ist die Zahl der Halme
func urteil(d: Dictionary, sk: int) -> Array:
	var out := []
	out.append([(HUT_SATZ.get(int(d.get("hut", -1)), HUT_SATZ[-1]) as Array).pick_random()])
	var o := farbe(d, sk, "ja" if L.wert(d, "ja") > 0 else "ob")
	var u := farbe(d, sk, "ho")
	out.append([EINTON, L.FARBEN[o][0]] if o == u else [FARB_SATZ.pick_random(), L.FARBEN[o][0], L.FARBEN[u][0]])
	var rest := EXTRA_SATZ.filter(func(e): return L.wert(d, e[0]) == int(e[1])).map(func(e): return e[2])
	rest.append(BART_SATZ[L.wert(d, "bs")].pick_random())
	rest.append(KOERPER_SATZ.filter(func(e): return e[0] == "" or L.wert(d, e[0]) >= int(e[1]) and L.wert(d, e[0]) <= int(e[2]))[0][3])
	out.append([rest.pick_random()])
	var gut := gefaellt(d, sk)
	var n: int = 10 if gut else 1 + posmod(hash(str(d) + str(tag())), 7)
	out.append([ENDE_GUT] if gut else [ENDE_SATZ.pick_random(), n])
	if not gut:
		out.append([geschmack()[0]])
	out.append(n)
	return out


@rpc("any_peer", "call_local", "reliable")
func req_urteil() -> void:
	if not host():
		return
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if p == null or not fk.steht_bei(id, node, 5.0) or Time.get_ticks_msec() - int(urteil_ms.get(id, -99999)) < 4000:
		return
	urteil_ms[id] = Time.get_ticks_msec()
	var u := urteil(main.look.data(main._pname(id)), int(p.skin))
	urteil_fx.rpc(main._pname(id), u)
	if int(u[-1]) == 10 and fk.heute_frei(id, "scheuche", 1):
		fk.heute_plus(id, "scheuche")
		main._give(id, "melone", 1)
		main._tell(id, "Die Vogelscheuche findet dich heute wunderschön und schenkt dir eine Melone aus ihrem Feld.")


@rpc("authority", "call_local", "reliable")
func urteil_fx(wer: String, u: Array) -> void:
	if headless or node == null:
		return
	folge = [tr(TEILE[clampi(int(st().n), 1, TEILE.size()) - 1][2])] if wer == str(st().get("wer", "")) else []
	folge.append(tr("Knister. Dreh dich mal, %s. Oh. Oh je.") % wer)
	for e in u.slice(0, -1):
		folge.append(tr(e[0]) % e.slice(1).map(func(x): return tr(x) if x is String else x) if e.size() > 1 else tr(e[0]))
	if kelle == null:
		kelle = Node3D.new()
		node.add_child(kelle)
		fk.rolle(kelle, 0.02, 0.5, Vector3(0, -0.2, 0), Color(0.72, 0.52, 0.31), 5)
		fk.rolle(kelle, 0.21, 0.03, Vector3(0, 0.2, 0), Color(0.96, 0.92, 0.8), 12, Vector3(PI / 2, 0, 0))
		kelle_l = fk.schild(kelle, "", Vector3(0, 0.2, -0.02), 60, Color(0.3, 0.17, 0.08))
		kelle.position = Vector3(0.78, 1.5, 0.05)
	kelle.visible = false
	kelle_t = 0.0
	kelle_l.text = str(int(u[-1]))
	_sag(folge.pop_front())


func _kelle_hoch() -> void:
	kelle_t = 7.0
	kelle.visible = true
	var gut := kelle_l.text == "10"
	main.play_sfx("applaus" if gut else "ei_wehwah", node.global_position, -8.0)
	if gut:
		main.confetti_at(node.global_position + Vector3(0, 2.4, 0))


func _sag(s: String) -> void:
	if blase:
		blase.text = s
		blase.visible = true
		blase_t = 2.4 + s.length() * 0.045
		main.play_sfx("creak", node.global_position, -12.0, 1.4)


@rpc("any_peer", "call_local", "reliable")
func req_hut() -> void:
	if not host():
		return
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if p == null or not fk.steht_bei(id, node, 5.0) or str(st().get("wer", "")) == main._pname(id):
		return
	main.prog["scheuche"] = {"wer": main._pname(id), "sk": int(p.skin), "hut": int(main.look.data(main._pname(id)).get("hut", -1)), "n": 1, "tag": tag()}
	main.sync_prog.rpc(main.prog)
	aufgesetzt.rpc(main._pname(id))


@rpc("authority", "call_local", "reliable")
func aufgesetzt(wer: String) -> void:
	_abgleich()
	neu_t = 1.0
	if headless:
		return
	main.chips(node.global_position + Vector3(0, 1.8, 0), Color(0.93, 0.76, 0.36), 16)
	_sag(tr("Knister! Ein Hut wie der von %s! Morgen übe ich weiter.") % wer)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("scheuche")
	var kl = main.prog.get("klima", {}).duplicate()
	var lp = main.local_player
	var war: Vector3 = lp.global_position
	main.prog.erase("scheuche")
	main.prog["klima"] = {"tage": 50}
	lp.global_position = node.global_position + Vector3(0, 0, -2)
	req_hut()
	if int(st().get("n", 0)) != 1 or not meine():
		f.append("vogelscheuche hut %s" % st())
	_host()
	if int(st().get("n", 0)) != 1:
		f.append("vogelscheuche wächst am selben Tag")
	for i in 12:
		main.prog["klima"] = {"tage": 51 + i}
		_host()
	if int(st().get("n", 0)) != TEILE.size():
		f.append("vogelscheuche wird nicht fertig %s" % st())
	for g in GESCHMACK.size():   # jeder Geschmack ist zu treffen, und nicht jeder trifft ihn von allein
		main.prog["klima"] = {"tage": g}
		var passt := {"f": {"ob_a": int(geschmack()[2])}, "hut": {"hut": 7}, "ho": {"ho": 1}}.get(geschmack()[1], {geschmack()[1]: 1}) as Dictionary
		var u := urteil(passt, 3)
		if int(u[-1]) != 10 or int(urteil({"ob_a": 16, "ho_a": 16}, 3)[-1]) >= 10:
			f.append("vogelscheuche geschmack %d" % g)
		if u.slice(0, -1).any(func(e): return str(e[0]).count("%") != e.size() - 1):
			f.append("vogelscheuche satz %s" % [u])
	for i in range(-2, main.look.HUETE.size()):
		if not HUT_SATZ.has(i):
			f.append("vogelscheuche kennt Hut %d nicht" % i)
	lp.global_position = war
	main.prog["klima"] = kl
	if alt == null:
		main.prog.erase("scheuche")
	else:
		main.prog["scheuche"] = alt
	return f


func posen() -> void:
	main.shot_posen.append(["vogelscheuche_urteil", func():
		main.day_time = 0.45
		main.prog["scheuche"] = {"wer": fk.ich(), "sk": 1, "hut": 7, "n": 4, "tag": tag()}
		_abgleich()
		urteil_fx(fk.ich(), [["Ein Strohhut! Das ist mein Cousin Gerd. Sag Gerd einen schönen Gruß."], 7])
		_kelle_hoch()
		main._pose(node.global_transform * Vector3(0.8, 0.1, -3.2), node.global_position + Vector3(0, 1.2, 0), -0.03)
		await get_tree().create_timer(0.9).timeout])
	for n in [0, 3, 8]:
		main.shot_posen.append(["vogelscheuche_%d" % n, func():
			main.day_time = 0.45
			main.prog["scheuche"] = {"wer": fk.ich(), "sk": 1, "hut": -1, "n": n, "tag": tag()} if n > 0 else {}
			_abgleich()
			main._pose(node.global_transform * Vector3(0.8, 0.1, -3.2), node.global_position + Vector3(0, 1.2, 0), -0.03)
			await get_tree().create_timer(0.6).timeout])
