extends Node
## Update 159 Lagerfeuer-Platz (Adrian: "Platz kleiner, alles näher", "ich suche oft", "Baum in der Mitte = Ableger vom Mega-Baum", "jeder darf Farben"):
## - Ableger: Keimling, der mit jeder neuen Zone sichtbar größer wird (vier Modelle, dazwischen stufenlos). [E] gießen.
## - Such-Pfahl "Wo ist was?": [E] öffnet die Liste aller Orte nach Vierteln, dann führen Pfeile am Boden über die Wege dorthin (auch per Klick auf der Karte).
## - Farbtöpfe: jeder darf Fahnen, Tore und Wegsteine vom Camp streichen.
## - Vorher und heute: links das leere Camp vom ersten Tag, rechts eine Kamera, die das Camp jetzt zeigt.
## Plätze: lagerplan.gd. Modelle: art/camp159.py. Daten: prog.campfarben {fahnen, tore, steine: Nummer in FARBEN, wer: Name}.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const LP := preload("res://lagerplan.gd")
const HALLEN := preload("res://hallen.gd")
const BAUSTELLEN := preload("res://baustellen.gd")
const GLB := "camp159"
const VORHER := "res://textures/camp_vorher.png"  # Bild vom leeren Camp (--camp0 --vorherbild)
const NAH := 60.0
const DA := 6.0             # so nah am Ort ist die Suche zu Ende
const HEUTE_TAKT := 60.0    # so oft (s) malt sich das Bild "Heute" neu, wenn jemand davorsteht
const AB := {"SuchPfahl": 2, "Farbtoepfe": 2, "VorherHeute": 3}  # vorher gibt es dort nichts zu suchen, zu streichen oder zu vergleichen
## Größe je Zone: [bis Zone, Modell, Größe am Anfang, Größe am Ende]
const WUCHS := [[2, "Abl1", 1.35, 1.9], [7, "Abl2", 0.75, 1.15], [15, "Abl3", 0.75, 1.15], [25, "Abl4", 0.78, 1.0]]
const DICKE := {"Abl1": 0.16, "Abl2": 0.22, "Abl3": 0.45, "Abl4": 0.75}
const TEILE := {"fahnen": "Fahnen und Wimpel", "tore": "Holztore", "steine": "Steine am Weg"}
const FARBEN := [["Wie am Anfang", Color.TRANSPARENT], ["Rot", Color(0.9, 0.25, 0.2)], ["Orange", Color(0.98, 0.56, 0.16)], ["Gelb", Color(1.0, 0.82, 0.2)], ["Grün", Color(0.36, 0.74, 0.3)],
	["Türkis", Color(0.2, 0.75, 0.7)], ["Blau", Color(0.24, 0.5, 0.92)], ["Lila", Color(0.62, 0.38, 0.88)], ["Weiß", Color(0.95, 0.93, 0.88)]]
## Jeder Ort hat sein eigenes Bild im Wegweiser (Häuser und eigene Bäume teilen sich eins, die Nummer am Namen fällt weg)
const BILD := {
	"AbreissKalender": "u_zeit", "SchlafBaum": "wk_haengematte",
	"schmiede": "st_schmiede", "WerkzeugWand": "wk_hammer", "werkbank": "st_werkbank", "SaegeBank": "tool3", "truhe": "st_holzlager", "RohstoffRegal": "item_harz", "ErzBank": "wz_spitzhacke",
	"AxtStaender": "tool0", "schreinerei": "st_schreinerei", "muehle": "st_muehle", "Windrad": "wahl_0_0", "garage": "au_garage2", "erfinder": "st_erfinder", "Koehlerplatz": "item_kohle",
	"Kohlenmeiler": "w_feuer", "HolzTurm": "au_muehle3", "Uebungsstamm": "ab_riese", "KarrenStand": "au_muehle2", "MessTafel": "f_messen", "Papiermuehle": "item_seite", "Harzkueche": "au_huette4",
	"huette": "st_huette", "HelferWerkplatz": "helfer0", "Baumschule": "u_setzling", "BerufsTafel": "ht_lehrer", "ZunftTafel": "f_wappen", "Holzhof": "ht_preise", "rucksack": "f_rucksack",
	"auktion": "st_auktion", "Karawane": "haendler", "Brot": "hut_3", "HolzKurs": "item_edelholz", "AffenStand": "af_spritze", "Laster": "au_garage4", "hafen": "x_schiff",
	"Waschbach": "eck_wasserfall", "Badehaus": "ein_zuber", "Bandwagen": "mu_banjo", "Zeitung": "f_buch", "WunderGarten": "wu_19", "Leuchtturm": "fund_laterne", "Flohmarkt": "affe",
	"Bienenwiese": "item_honig", "KleinerLaden": "item_stuhl", "Zuchtgarten": "pc_beet", "Grundstueck": "fab_m3", "MeinBaum": "rh_baum", "Gaertnerei": "ein_farn", "KapiStall": "st_kapi",
	"Kleiderschrank": "st_schrank", "Tierhaus": "st_tierhaus", "GeschenkeBaum": "st_gbaum", "NaturEcke": "st_gleiter", "FreundeHuetten": "vb_dorf", "GastHuette": "ein_bett", "Tierweide": "rh_huhn",
	"TierKarre": "item_holzkiste", "rad": "item_glueck", "Rangtafel": "f_stern", "trophaeen": "f_pokal", "SkulpturenPark": "f_schnitzen", "WochenWettbewerb": "u_ziel", "teich": "st_teich",
	"Halle": "st_halle", "Taverne": "pc_taverne", "FotoWand": "ht_foto", "Museum": "item_fossil", "GeheimKasten": "f_karten", "Bowling": "eck_kegel", "Klangwerkstatt": "mu_trommel",
	"Tauziehen": "zk_seil", "KuerbisPlatz": "vb_murmel", "DuellPlatz": "wz_zms", "RuheBank": "ein_bank", "WetterWette": "wetter_sonne", "Wunschbrunnen": "au_huette3", "Ruhmeshalle": "st_trophaeen",
	"Riesenkunst": "wk_totem", "Festwiese": "item_feuerwerk", "KasiTafel": "ht_tafel", "Rivale": "hut_0", "Biber": "wk_steg", "FischRegal": "item_fisch", "RathausBaum": "eck_tuer",
	"portal": "st_portal", "altar": "x_altar", "Abschiedstafel": "u_zeit", "ExpeditionsTor": "fund_kompass", "Waechter": "x_waechter", "Sternwarte": "st_sternwarte", "Denkmal": "st_denkmal",
	"AussichtsTurm": "pc_ausguck", "Wetterstation": "wetter_wind", "OpasGarten": "opa", "TeamTag": "au_trophaeen2", "BlattLaube": "mw_baum", "KapiWippe": "wd_wippe", "Karussell": "wd_karussell", "Klausi": "sz_3", "Kugelbahn": "sb_kugel", "WolkenMaschine": "sb_wolke", "Nussknacker": "sb_nuss", "SeifenWanne": "sb_seife", "SpiegelHaus": "sb_spiegel", "MiniCamp": "sb_mini", "Spieluhr": "sb_uhr", "RiesenElefant": "wd_elefant",
	"Vogelscheuche": "item_scheuche", "SchattenTheater": "sh_hase", "Schattentheater": "sh_hase", "Fundbuero": "fund_helm",
	"BilderWand": "helfer0", "ZettelBrett": "f_brief", "TeamBrett": "ht_tafel", "Kreidetafel": "u_zeit", "Aufgaben": "auftrag", "TippsPult": "f_buch", "Kartentisch": "ht_karte", "RitzTafel": "f_schnitzen", "VorherHeute": "ht_foto",
	"Schaukasten": "fund_laterne", "Lesepult": "item_seite", "Erinnerungstruhe": "ein_truhe", "Post": "f_brief", "SuchPfahl": "fund_kompass", "Farbtoepfe": "f_wappen", "Radio": "radio", "Ente": "item_ente", "RundenChor": "mu_floete",
	"EichelHaus": "eck_nuss", "Eisdiele": "torte", "RonnysBude": "wb_haus", "AxtMalplatz": "sa_39", "ErfinderBuehne": "f_zahnrad", "Traubogen": "ein_blumen", "Detektei": "kn_lupe",
	"KapiKarren": "au_muehle2", "AffenWurf": "affe", "WackelTurm": "au_muehle3", "SchneckenRennen": "u_ziel", "TukanPost": "f_brief", "FotoRaetsel": "kn_lupe",
	"FotoTor": "ht_foto", "GastPlatz": "ein_bank", "Karaoke": "mu_trommel", "Ableger": "rh_baum", "ErinnerungsEcke": "fund_kompass", "EntdeckerWand": "kn_lupe",
}
const REIHE := ["handwerk", "handel", "wohnen", "spass", "helfer", "abenteuer", "mitte"]
## Sätze für Orte, die weder Bucht noch Baustelle sind
const WOZU := {"SchlafBaum": "Schlafen, bis es hell wird", "AbreissKalender": "Such dir einen verrückten Tag aus", "BilderWand": "Bilder von allen, die hier mitgemacht haben", "ZettelBrett": "Zettel aufhängen und Klatsch von gestern lesen", "TeamBrett": "Wo ist wer? Winken und schenken", "Kreidetafel": "Bonus für einen Abend am Feuer",
	"Aufgaben": "Neue Aufträge für das Team", "TippsPult": "Alles zum Nachlesen", "Kartentisch": "Die Weltkarte zum Anfassen", "RitzTafel": "Namen, die ihr in Bäume geritzt habt", "VorherHeute": "Das Camp am ersten Tag und jetzt", "Schaukasten": "Falter und Leuchtpilze",
	"Lesepult": "Euer Tagebuch", "Erinnerungstruhe": "Andenken an alte Runden", "Post": "Jeden Tag ein neuer Brief", "SuchPfahl": "Hier findest du jeden Ort", "Farbtoepfe": "Fahnen und Tore anmalen", "Radio": "Musik an oder aus", "Ente": "Wie viele Gummi-Enten habt ihr?",
	"RundenChor": "Alte Runden singen ein Lied", "GastPlatz": "Abends sitzt hier ein Gast", "Karaoke": "Singen mit der Band", "Ableger": "Ein Kind vom Mega-Baum", "ErinnerungsEcke": "Hier hängt, was ihr alles gefunden habt", "EntdeckerWand": "Bilder vom ganzen Wald, und was noch fehlt",
	"Karawane": "Händler mit seltenen Sachen", "GeschenkeBaum": "Hier liegen Geschenke", "GastHuette": "Hier schläft der Gast vom Lagerfeuer", "KapiStall": "Der Kapi zum Reiten", "Waechter": "Wächter für die nächste Zone", "Denkmal": "Zur Erinnerung an große Taten",
	"AussichtsTurm": "Zusammen bauen und weit schauen", "Rangtafel": "Wer hat am meisten gefällt?", "Windrad": "Dreht sich im Wind", "HolzTurm": "Holz stapeln, bis es wackelt", "MessTafel": "Die dicksten Bäume",
	"HelferWerkplatz": "Hier arbeiten die Helfer", "BerufsTafel": "Helfer lernen Berufe", "ZunftTafel": "Zünfte der Helfer", "Kohlenmeiler": "Aus Holz wird Kohle", "Laster": "Fährt dein Holz weg", "Abschiedstafel": "Neu anfangen mit Sternen",
	"EichelHaus": "Hier wohnt Pumpel, ganz ohne Schulden", "ErfinderBuehne": "Werde selbst Erfinder. Fast nichts klappt", "Eisdiele": "Eis mit Harz, Moos und Affe", "RonnysBude": "Hier wohnt der Waschbär mit allem, was dir fehlt", "AxtMalplatz": "Mal deine eigene Axt an", "Traubogen": "Hier wird geheiratet, mit Ringen aus Holz", "Detektei": "Inspektor Wurst löst jeden Tag einen Fall",
	"KapiKarren": "Dein Kapi zieht damit mehr Holz", "AffenWurf": "Wer wirft Affe Fips am weitesten?", "WackelTurm": "Stämme stapeln, bis er umfällt", "SchneckenRennen": "Sehr langsam und sehr spannend", "TukanPost": "Paule bringt Nachrichten, fast richtig", "FotoRaetsel": "Wer findet den Ort auf dem Bild?",
	"TierKarre": "Damit holt der satte Strauß Holz", "Klangwerkstatt": "Hier wird aus Holz Musik", "Bandwagen": "Die Band fährt zu den Rastlagern", "Bowling": "Ein Stamm rollt auf zehn Fässer", "GeheimKasten": "Lustige Aufgaben, abends wird geraten", "TeamTag": "Wer stapelt den schöneren Holzstapel?", "Tauziehen": "Ihr gegen die Affen", "FotoTor": "Jede Woche ein Thema", "BlattLaube": "Riesenblätter vom Mega-Baum", "KuerbisPlatz": "Fußball mit einem Kürbis", "KasiTafel": "Wer hat öfter gewonnen, ihr oder Kasimir?"}

var baum: Node3D
var baum_mi: MeshInstance3D
var baum_cs: CollisionShape3D
var baum_schild: Label3D
var baum_stand := ""
var gruppen := {}           # Modell -> Knoten: Namensschild und Wimpel einer Tafel-Gruppe
var orte := {}              # Name im Plan -> Knoten (Such-Pfahl, Farbtöpfe, Vorher und heute)
var fenster_art := ""
var viertel := 0
var such := ""              # Name im Plan, wohin die Pfeile zeigen
var such_ort := Vector3.INF
var wunsch := {}            # Update 176: angetippter Eintrag aus "Verbessern" (raten.liste), dann ist such der Name davon
var kamera: SubViewport
var heute_t := 0.0
var farb_stand := ""
var farb_teil := "fahnen"
var acc := 0.0
var probe_zone := 0         # Kontrollbilder: Ableger einer anderen Zone zeigen


func bauen() -> void:
	baum = _knoten("Ableger")
	fk.teil(baum, GLB, "AblBeet", Vector3.ZERO)
	baum_schild = fk.schild(baum, "", Vector3(0, 0.69, -1.66), 24, Color(0.25, 0.14, 0.05))
	baum_schild.rotation.x = -0.3  # wie die Tafel nach hinten geneigt, sonst steckt die zweite Zeile im Holz
	baum_mi = MeshInstance3D.new()
	baum_mi.name = "AblegerBaum"
	baum.add_child(baum_mi)
	fk.kollision(baum, [[Vector3(2.4, 0.5, 2.4), Vector3(0, 0.25, 0)], [Vector3(1, 6, 1), Vector3(0, 3, 0)]])
	baum_cs = baum.find_children("*", "CollisionShape3D", true, false)[1]
	_wachsen(false)

	var p := _knoten("SuchPfahl")
	fk.teil(p, GLB, "SuchPfahl", Vector3.ZERO)
	fk.schild(p, "WO IST WAS?", Vector3(0, 1.25, -0.33), 24, Color(0.25, 0.14, 0.05))
	fk.kollision(p, [[Vector3(0.7, 3.0, 0.7), Vector3(0, 1.5, 0)]])

	var f := _knoten("Farbtoepfe")
	fk.teil(f, GLB, "FarbRegal", Vector3.ZERO)
	fk.schild(f, "CAMP-FARBEN", Vector3(0, 1.85, -0.0), 34, Color(0.25, 0.14, 0.05))
	fk.kollision(f, [[Vector3(2.3, 2.0, 0.7), Vector3(0, 1.0, 0)]])

	var v := _knoten("VorherHeute")
	fk.teil(v, GLB, "VorherRahmen", Vector3.ZERO)
	fk.schild(v, "VORHER", Vector3(0.57, 1.9, -0.07), 26, Color(0.25, 0.14, 0.05))
	fk.schild(v, "HEUTE", Vector3(-0.57, 1.9, -0.07), 26, Color(0.25, 0.14, 0.05))
	fk.kollision(v, [[Vector3(2.4, 2.0, 0.4), Vector3(0, 1.0, 0)]])
	for k in LP.GRUPPEN:
		var e: Array = LP.GRUPPEN[k]
		var g := Node3D.new()
		g.name = k
		main.add_child(g)
		g.position = LP.MITTE
		var gm: Node = fk.teil(g, "tafeln", k, Vector3.ZERO)
		if gm:
			gm.set_meta("darf_rein", true)  # campcheck.gd nimmt die Gruppe als ein Stück, die Pfosten prüft der Selbsttest
		fk.kollision(g, LP.gruppen_pfosten(k).map(func(p): return [Vector3(0.24, 3.0, 0.24), p - LP.MITTE + Vector3(0, 1.5, 0)]))
		var s := Node3D.new()  # vorn am Schild, mit Blick zum Feuer
		s.position = Vector3.RIGHT.rotated(Vector3.DOWN, deg_to_rad(e[1])) * float(e[3]) + Vector3(0, e[2], 0)
		s.rotation.y = deg_to_rad(90.0 - float(e[1]))
		g.add_child(s)
		fk.schild(s, str(e[0]).to_upper(), Vector3(0, 0, -0.215), 58, Color(0.25, 0.14, 0.05))
		gruppen[k] = g
	if not headless:
		_kamera_bauen()
		_bild(v, load(VORHER) if ResourceLoader.exists(VORHER) else null, 0.57)
		_bild(v, kamera.get_texture(), -0.57)
	_sichtbar()


func _knoten(nm: String) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	main.add_child(n)
	n.position = LP.ort(nm)
	n.rotation.y = LP.dreh(nm)
	if nm != "Ableger":
		orte[nm] = n
	return n


func _bild(n: Node3D, tex: Texture2D, x: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.02, 0.64)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.albedo_color = Color.WHITE if tex else Color(0.35, 0.5, 0.3)
	mi.material_override = m
	mi.position = Vector3(x, 1.35, -0.056)
	mi.rotation.y = PI
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = NAH
	n.add_child(mi)


## Dieselbe Stelle in der Luft wie beim Bild vom ersten Tag
func _kamera_bauen() -> void:
	kamera = SubViewport.new()
	kamera.name = "HeuteKamera"
	kamera.size = Vector2i(640, 400)
	kamera.render_target_update_mode = SubViewport.UPDATE_DISABLED
	kamera.world_3d = main.get_viewport().world_3d
	add_child(kamera)
	var c := Camera3D.new()
	kamera.add_child(c)
	luftbild(c)


func luftbild(c: Camera3D) -> void:
	var u: Environment = main.get_viewport().world_3d.environment
	if u:  # klares Bild ohne Dunst
		c.environment = u.duplicate()
		c.environment.fog_enabled = false
		c.environment.volumetric_fog_enabled = false
	c.fov = 55.0
	c.far = 260.0
	c.look_at_from_position(LP.MITTE + Vector3(-14, 30, 44), LP.MITTE + Vector3(0, 0, 2))


# ---------------------------------------------------------------- Ableger

## [Modell, Größe] für eine Zone
static func wuchs(zone: int) -> Array:
	var von := 1
	for w in WUCHS:
		if zone <= int(w[0]):
			var t := clampf(float(zone - von) / maxf(1.0, float(w[0]) - von), 0.0, 1.0)
			return [w[1], lerpf(w[2], w[3], t)]
		von = int(w[0]) + 1
	return [WUCHS[-1][1], WUCHS[-1][3]]


func _wachsen(zeigen: bool) -> void:
	var w := wuchs(probe_zone if probe_zone > 0 else main.unlocked_zone)
	var herzen: int = main.draussen.megawelt.herzen().size() if main.draussen else 0
	if str([w, herzen]) == baum_stand:
		return
	baum_stand = str([w, herzen])
	var r: float = float(DICKE[w[0]]) * float(w[1])
	(baum_cs.shape as BoxShape3D).size = Vector3(r * 2.0, 6.0, r * 2.0)
	if headless:
		return
	baum_schild.text = tr("ABLEGER VOM MEGA-BAUM") + "\n" + (tr("%d von 5 Herzsplittern gefunden") % herzen if herzen > 0 else tr("Wächst mit jeder neuen Zone"))
	baum_mi.mesh = main.glb_mesh("res://models/%s.glb" % GLB, w[0])
	var gr := Vector3.ONE * float(w[1])
	if not zeigen:
		baum_mi.scale = gr
		return
	baum_mi.scale = gr * 0.7  # schießt aus der Erde, wackelt und wirft Blätter
	var tw := baum_mi.create_tween()
	tw.tween_property(baum_mi, "scale", gr * Vector3(0.9, 1.15, 0.9), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(baum_mi, "scale", gr, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_laub(30)
	main.play_sfx("creak", baum.global_position, -4.0, 0.8)


func _laub(n: int) -> void:
	main.chips(baum.global_position + Vector3(0, maxf(1.0, baum_mi.scale.y * baum_mi.mesh.get_aabb().size.y * 0.75), 0), Color(0.45, 0.8, 0.3), n)


@rpc("any_peer", "call_local", "reliable")
func req_giessen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not fk.steht_bei(s, baum, 7.0):
		return
	if fk.heute_frei(s, "ableger", 1):
		fk.heute_plus(s, "ableger")
		main._give(s, "banane", 1)
		main._tell(s, "Der Ableger freut sich. Aus der Krone fällt eine Banane!")
	giessen_fx.rpc()


@rpc("authority", "call_local", "reliable")
func giessen_fx() -> void:
	if headless or baum == null:
		return
	main.play_sfx("spritz", baum.global_position, -6.0)
	main.chips(baum.global_position + Vector3(0, 0.7, 0), Color(0.45, 0.75, 1.0), 16)
	_laub(8)
	var gr := Vector3.ONE * float(wuchs(main.unlocked_zone)[1])
	var tw := baum_mi.create_tween()
	tw.tween_property(baum_mi, "scale", gr * Vector3(1.06, 0.92, 1.06), 0.15)
	tw.tween_property(baum_mi, "scale", gr, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- Suchen: Liste und Pfeile

## Orte eines Viertels, die schon stehen: [Name im Plan, Aufschrift, wozu]
func liste(v: String) -> Array:
	var out := []
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		if e[6] != v or main.baustellen.zu(k) or fk.noch_zu(k) > 0 or not main.has_node(NodePath(k)) and not _station(k):
			continue
		if v == "mitte" and not main.get_node(NodePath(k)).visible:
			continue
		var wozu: String = HALLEN.BUCHT[k][1] if HALLEN.BUCHT.has(k) else str(WOZU.get(k, ""))
		if wozu == "" and main.baustellen.name_zu.has(k):
			wozu = BAUSTELLEN.BAU[main.baustellen.name_zu[k]][4]
		out.append([k, str(e[5]), wozu])
	return out


## Steht der Ort als Station oder Hallen-Bucht da?
func _station(k: String) -> bool:
	return main.station_pos.has(k) or HALLEN.BUCHT.has(k)


func suchen(k: String) -> void:
	wunsch = {}
	such = k
	such_ort = vor_ort(k)
	main.notify_local("Folge den gelben Pfeilen: %s." % tr(str(LP.PLAN[k][5])))


## Update 176 (Adrian: "man soll raufdrücken können und hingeführt werden"): e aus raten.liste. Noch mal dasselbe antippen hört auf.
func fuehren(e: Dictionary) -> void:
	var stopp: bool = wunsch.get("id", "") == e.id
	wunsch = {} if stopp else e.duplicate()
	if int(wunsch.get("fehlt", 0)) > 0:  # Update 207: erst muss Holz ins Lager
		wunsch.merge({"ort": "Holzlager", "pos": main.kreise.lager()}, true)
	such = "" if stopp else str(wunsch.ort)
	such_ort = main._flat(e.pos if stopp else wunsch.pos)
	main.notify_local("Alles klar, keine Pfeile mehr." if stopp else "Folge den gelben Pfeilen: %s." % tr(such))


## Punkt auf der Straße vor einem Ort
static func vor_ort(k: String) -> Vector3:
	var e: Array = LP.PLAN[k]
	return LP.ort(k) + Basis(Vector3.UP, LP.dreh(k)) * Vector3(0, 0, -float(e[4]) * 0.5 - maxf(1.5, LP.tuerweg(e)))


## Nächster Punkt für die Pfeile (raten.weg_ziel), INF = es wird nichts gesucht. Läuft über die Straßen statt durch Häuser.
func ziel(p: Vector3) -> Vector3:
	if such == "":
		return Vector3.INF
	if p.distance_to(LP.MITTE) > LP.AUSSEN_R + 25.0:
		return such_ort if not wunsch.is_empty() else Vector3.INF  # von draußen erst mal geradeaus zum Camp
	return ecke(p, such_ort)


static func ecke(p: Vector3, z: Vector3) -> Vector3:
	var a := p - LP.MITTE
	var b := z - LP.MITTE
	if a.distance_to(b) < 12.0 or (a.length() < LP.PLATZ_R and b.length() < LP.PLATZ_R):
		return z
	var quer := func(x: float) -> float:
		return 0.0 if absf(x) < LP.GASSE_Z * 0.5 else signf(x) * LP.GASSE_Z
	var ga: float = quer.call(a.z)
	var gb: float = quer.call(b.z)
	var stelle := Vector3(0, 0, 0)
	if absf(b.x) < 11.0 and absf(b.z) > LP.PLATZ_R:  # liegt an der Nord- oder Südstraße
		stelle.z = ga if absf(a.x) > 5.0 else b.z
	elif ga == gb:
		return z
	else:
		stelle.z = ga if absf(a.x) > 5.0 else gb
	return LP.MITTE + stelle if absf(a.x) > 5.0 or absf(a.z - stelle.z) > 4.0 else z


# ---------------------------------------------------------------- Farben

func _farben() -> Dictionary:
	return main.prog.get("campfarben", {})


func farbe(teil: String) -> Color:
	return FARBEN[clampi(int(_farben().get(teil, 0)), 0, FARBEN.size() - 1)][1]


@rpc("any_peer", "call_local", "reliable")
func req_farbe(teil: String, i: int) -> void:
	if not multiplayer.is_server() or not TEILE.has(teil) or i < 0 or i >= FARBEN.size():
		return
	var s: int = main._sender()
	if not fk.steht_bei(s, orte.Farbtoepfe, 8.0):
		return
	var d := _farben().duplicate()
	d[teil] = i
	d["wer"] = main._pname(s)
	main.prog["campfarben"] = d
	main.sync_prog.rpc(main.prog)
	farbe_fx.rpc(i)


@rpc("authority", "call_local", "reliable")
func farbe_fx(i: int) -> void:
	if headless:
		return
	var c: Color = FARBEN[clampi(i, 0, FARBEN.size() - 1)][1]
	main.chips((orte.Farbtoepfe as Node3D).global_transform * Vector3(0, 1.2, -0.6), c if c.a > 0.0 else Color(0.8, 0.6, 0.35), 24)
	main.play_sfx("spritz", (orte.Farbtoepfe as Node3D).global_position, -6.0, 0.8)
	main.overlay_auffrischen()


## Neue Farben an alle Fahnen, Tore und Wegsteine (nur wenn sich etwas geändert hat)
func _streichen() -> void:
	if main.campwege.nodes.is_empty() or main.campschmuck == null or main.campschmuck.fahnen == null:
		return
	var s := str(_farben())
	if s == farb_stand:
		return
	farb_stand = s
	main.campwege.streichen(farbe("fahnen"), farbe("tore"))
	main.campschmuck.streichen(farbe("fahnen"))
	var c := farbe("steine")
	main.boden_mat.set_shader_parameter("rand_farbe", Color(c.srgb_to_linear(), c.a))


# ---------------------------------------------------------------- Takt

func _sichtbar() -> void:
	for k in gruppen:  # das Schild kommt, sobald etwas aus der Gruppe dasteht, das nicht von Anfang an da war
		gruppen[k].visible = k == "TafelAufgaben" or (not main.baustellen.zu("TeamBrett") if k != "TafelPost" else main.baustellen.alle or main.unlocked_zone >= int(AB.SuchPfahl))
		for cs in gruppen[k].find_children("*", "CollisionShape3D", true, false):
			cs.disabled = not gruppen[k].visible
	for k in orte:
		var an: bool = main.baustellen.alle or main.unlocked_zone >= int(AB[k])
		var n: Node3D = orte[k]
		if n.visible == an and n.has_meta("gesetzt"):
			continue
		n.set_meta("gesetzt", true)
		n.visible = an
		for cs in n.find_children("*", "CollisionShape3D", true, false):
			cs.disabled = not an


func _process(delta: float) -> void:
	if baum == null or not main.in_game:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		_sichtbar()
		_wachsen(true)
		_takt()
	if headless or not fk.nah(baum, NAH):
		return
	var t := Time.get_ticks_msec() * 0.001
	baum_mi.rotation = Vector3(sin(t * 0.9) * 0.012, 0, sin(t * 0.7) * 0.016)


func _takt() -> void:
	if headless:
		return
	_streichen()
	var lp = main.local_player
	if lp == null:
		return
	if such != "" and main._flat(lp.global_position).distance_to(such_ort) < DA:
		main.confetti_at(such_ort + Vector3(0, 2.0, 0))
		main.notify_local("Da ist es: %s!" % tr(such if not wunsch.is_empty() else str(LP.PLAN[such][5])))
		such = ""
		wunsch = {}
	elif not wunsch.is_empty() and not main.raten.liste.any(func(e): return e.id == wunsch.id):  # schon gekauft
		such = ""
		wunsch = {}
	heute_t -= 0.5
	if heute_t <= 0.0 and (orte.VorherHeute as Node3D).visible and fk.nah(orte.VorherHeute, 14.0):
		heute_t = HEUTE_TAKT if not main.mobile else INF  # Handy: das ganze Camp noch einmal zeichnen hält das Bild an. Das Fenster malt selbst neu
		kamera.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---------------------------------------------------------------- [E] und Fenster

func target(_pos: Vector3) -> Array:
	if baum == null:
		return []
	if fk.schaut(baum.global_transform * Vector3(0, 0.9, -0.8), 3.8, 0.85):
		return ["giessen"]
	for e in [["SuchPfahl", Vector3(0, 1.6, -0.2), "suchen"], ["Farbtoepfe", Vector3(0, 1.1, -0.2), "farben"], ["VorherHeute", Vector3(0, 1.3, -0.1), "bilder"]]:
		var n: Node3D = orte[e[0]]
		if n.visible and fk.schaut(n.global_transform * (e[1] as Vector3), 4.2, 0.85):
			return [e[2]]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"giessen":
			return "[E] Ableger gießen"
		"suchen":
			return "[E] Wo ist was? Ort suchen"
		"farben":
			return "[E] Camp-Farben aussuchen"
	return "[E] Camp vorher und heute anschauen"


func use(t: Array) -> void:
	if t[0] == "giessen":
		req_giessen.rpc_id(1)
		return
	fenster_art = t[0]
	fk.oeffnen(self, (orte[{"suchen": "SuchPfahl", "farben": "Farbtoepfe", "bilder": "VorherHeute"}[t[0]]] as Node3D).global_position)


func fill() -> void:
	match fenster_art:
		"suchen":
			_fenster_suchen()
		"farben":
			_fenster_farben()
		_:
			_fenster_bilder()


func _fenster_suchen() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "WO IST WAS?"
	g.hinweis(body, "Such dir einen Ort aus. Gelbe Pfeile am Boden zeigen dir den Weg.")
	g.reiter(body, REIHE.map(func(v): return {"spass": "Spaß", "helfer": "Helfer", "mitte": "Lagerfeuer"}.get(v, str(v).capitalize())), viertel, func(i: int):
		viertel = i
		main._fill_overlay())
	var ra: GridContainer = g.raster(body)
	var v: String = REIHE[viertel]
	var l := liste(v)
	if l.is_empty():
		g.hinweis(body, "Hier steht noch nichts. Bau erst etwas auf!")
	for o in l:
		var k: String = o[0]
		g.kachel(ra, str(BILD.get(k.rstrip("0123"), "hammer")), LP.VIERTEL[v][1], o[1], o[2], [["Zeig mir den Weg", true, func():
			main.open_overlay("")
			suchen(k)]])


func _fenster_farben() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "CAMP-FARBEN"
	var wer := str(_farben().get("wer", ""))
	g.hinweis(body, "Jeder darf streichen. Alle sehen die neuen Farben sofort." + ("" if wer == "" else " Zuletzt war dran: %s." % wer))
	var ks := TEILE.keys()
	g.reiter(body, TEILE.values(), ks.find(farb_teil), func(i: int):
		farb_teil = ks[i]
		main._fill_overlay())
	var ra: GridContainer = g.raster(body, 3)
	for i in FARBEN.size():
		var nr: int = i
		var da: bool = int(_farben().get(farb_teil, 0)) == i
		var k: PanelContainer = g.kachel(ra, "", Color.WHITE, FARBEN[i][0], "", [["Ist dran" if da else "Anmalen", not da, func(): req_farbe.rpc_id(1, farb_teil, nr)]], "card_max" if da else "card")
		k.custom_minimum_size.x = 230.0
		var feld := ColorRect.new()
		feld.color = FARBEN[i][1] if i > 0 else Color(0.8, 0.6, 0.35)
		feld.custom_minimum_size = Vector2(0, 34)
		g.spalte(k).add_child(feld)
		g.spalte(k).move_child(feld, 0)


func _fenster_bilder() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "VORHER UND HEUTE"
	if kamera:
		kamera.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ra: GridContainer = g.raster(body)
	for e in [["Der erste Tag: ein Feuer, ein Zelt und lauter leere Bauplätze.", load(VORHER) if ResourceLoader.exists(VORHER) else null], ["Heute steht hier euer Camp.", kamera.get_texture() if kamera else null]]:
		var b: VBoxContainer = g.blatt(ra)
		var t := TextureRect.new()
		t.texture = e[1]
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(430, 270)
		b.add_child(t)
		g.absatz(b, e[0])
	var n: int = main.prog.get("gebaut", {}).size()
	if n > 0:
		g.hinweis(body, "Ihr habt schon %d Gebäude gebaut und seid in Zone %d." % [n, main.unlocked_zone])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := 0.0
	for z in range(1, main.MAX_ZONE + 1):  # wird nie kleiner
		var w := wuchs(z)
		var h: float = {"Abl1": 1.15, "Abl2": 3.2, "Abl3": 6.9, "Abl4": 11.5}[w[0]] * float(w[1])
		if h <= alt:
			f.append("ableger schrumpft in zone %d" % z)
		alt = h
	for k in ["muehle", "altar", "Museum", "Holzhof", "Grundstueck3"]:  # wer den Pfeilen folgt, kommt an
		for start in [Vector3(0, 0, 9), Vector3(40, 0, -30), Vector3(-45, 0, 30), Vector3(0, 0, -60)]:
			var p: Vector3 = LP.MITTE + start
			var z := vor_ort(k)
			for i in 400:
				p = p.move_toward(ecke(p, z), 1.0)
			if p.distance_to(z) > 1.5:
				f.append("suche %s von %s endet bei %s" % [k, start, p])
	main.raten.rechnen()
	for e in main.raten.liste.slice(0, 3):  # Verbessern antippen: Pfeile an, noch mal antippen: Pfeile aus
		fuehren(e)
		if ziel(LP.MITTE + Vector3(300, 0, 0)) != main._flat(wunsch.pos) or not str(main.hud2.quests.naechstes().id) in ["wunsch_" + e.id, "lumi"] and main.tutor.fertig():
			f.append("fuehren %s" % e.id)
		fuehren(e)
		if such != "" or not wunsch.is_empty():
			f.append("fuehren hoert nicht auf")
	var vor: Dictionary = _farben().duplicate()
	var lp = main.local_player
	var ort: Vector3 = lp.global_position
	req_farbe("tore", 99)
	req_farbe("quatsch", 1)
	lp.global_position = (orte.Farbtoepfe as Node3D).global_position + Vector3(0, 0.5, 2)
	req_farbe("tore", 6)
	if int(_farben().get("tore", 0)) != 6 or _farben().has("quatsch"):
		f.append("campfarben %s" % str(_farben()))
	lp.global_position = ort
	main.prog["campfarben"] = vor
	for v in load("res://campwege.gd").TORE:  # kein Torpfosten steckt in einer Station (Klangwerkstatt im Spaß-Tor)
		var dir := Vector2.from_angle(deg_to_rad(float(v[2])))
		var fuss := Vector2(LP.MITTE.x, LP.MITTE.z + (float(v[5]) if v.size() > 5 else 0.0)) + dir * float(v[3])
		var halb: float = 3.2 if v.size() > 5 else LP.STR_B * 0.5 + 0.5
		for k in LP.PLAN:
			var e: Array = LP.PLAN[k]
			for sx in [-halb, halb]:
				var d: Vector2 = (fuss + dir.orthogonal() * sx - Vector2(e[0], e[1])).rotated(deg_to_rad(float(e[2])))
				if absf(d.x) < float(e[3]) * 0.5 + 0.21 and absf(d.y) < float(e[4]) * 0.5 + 0.21:
					f.append("torpfosten %s steckt in %s" % [v[0], k])
	for k in LP.PLAN:
		if not ResourceLoader.exists(main.PLATTFORM.bild(str(BILD.get(k.rstrip("0123"), "")))):
			f.append("suche: kein Bild fuer %s" % k)
		if str(LP.PLAN[k][6]) == "mitte" and not BILD.has(k):
			f.append("suche: %s fehlt in BILD" % k)
	var tafeln := []
	for g in LP.GRUPPEN.values():
		tafeln += g[4]
		if g[4].any(func(k): return str(LP.PLAN[k][6]) != "mitte" or LP.gruppe(k) != g[0]):
			f.append("tafel-gruppe %s" % g[0])
	for p in LP.gruppen_pfosten():
		for k in LP.PLAN:
			if LP._drin(LP.PLAN[k], p, 0.05):
				f.append("tafel-pfosten steckt in %s" % k)
	if main.campschmuck.stellen.filter(func(s): return s[0] == "Mast").size() < 6:
		f.append("fahnen: eine Fahne findet keinen Platz")
	for w in [Vector3(60, 0, 270), Vector3(-60, 0, 270), Vector3(60, 0, 240), Vector3(-60, 0, 240)]:  # Kunden laufen durch keine Tafel
		var weg: Array = LP.strassenweg(w)
		for i in weg.size() - 1:
			for t in 21:
				var p: Vector3 = weg[i].lerp(weg[i + 1], t / 20.0)
				for k in tafeln + ["Radio", "Ente", "Ableger", "Klausi"]:
					if LP._drin(LP.PLAN[k], p, 0.1):
						f.append("kundenweg durch %s bei %s" % [k, p])
	if liste("mitte").size() < 6 or liste("mitte").any(func(o): return o[2] == ""):
		f.append("suche lagerfeuer %s" % str(liste("mitte")))
	if liste("handwerk").size() < 8:
		f.append("suche handwerk %d" % liste("handwerk").size())
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var c: Vector3 = main._flat(main.CENTER)
	var sp: Array = main.shot_posen
	var flug := Camera3D.new()
	flug.fov = 60.0
	flug.far = 400.0
	main.add_child(flug)
	var start: Vector3 = main._flat(main.SPAWN)
	for r in [["nord", Vector3(0, 0, -1)], ["ost", Vector3(1, 0, 0)], ["sued", Vector3(0, 0, 1)], ["west", Vector3(-1, 0, 0)]]:  # der erste Blick nach dem Start
		sp.append(["mitte_" + r[0], func():
			main.day_time = 0.5
			main.ui_root.visible = false
			main._pose(start + Vector3(0, 0.3, 0), start + r[1] * 9.0, -0.03)
			await get_tree().create_timer(0.6).timeout])
	for h in [["oben", Vector3(0, 31, 4)], ["schraeg", Vector3(-3, 11, 25)]]:
		sp.append(["mitte_" + h[0], func():
			main.local_player.position = start + Vector3(0, 0.3, 0)
			flug.look_at_from_position(c + h[1], c)
			flug.current = true
			await get_tree().create_timer(0.6).timeout])
	for z in [1, 5, 12, 25]:
		sp.append(["ableger%d" % z, func():
			flug.current = false
			main.local_player.cam.current = true
			main.day_time = 0.5
			probe_zone = z
			_wachsen(false)
			main._pose(baum.global_transform * Vector3(2.5, 0.3, -9.0), baum.global_position, 0.12)
			await get_tree().create_timer(0.4).timeout])
	sp.append(["ableger_oben", func():
		flug.look_at_from_position(baum.global_transform * Vector3(-8, 15, -15), baum.global_position + Vector3(0, 3, 0))
		flug.current = true
		await get_tree().create_timer(0.6).timeout
		probe_zone = 0
		main.ui_root.visible = true
		_liste_nah()])
	sp.append(["mitte_ende", func():
		flug.current = false
		main.local_player.cam.current = true])
	for e in [["suchen", "SuchPfahl"], ["farben", "Farbtoepfe"], ["bilder", "VorherHeute"]]:
		var n: Node3D = orte[e[1]]
		sp.append(["cm_" + e[0], func():
			main.open_overlay("")
			main._pose(n.global_transform * Vector3(0.9 if e[1] != "SuchPfahl" else 3.0, 0.3, -3.6 if e[1] != "SuchPfahl" else -1.8), n.global_transform * Vector3(0, 1.4, 0), 0.0)
			await get_tree().create_timer(1.0).timeout])
		sp.append(["cm_fenster_" + e[0], func():
			fenster_art = e[0]
			await fk.zeig_fenster(self, n.global_position)])
	sp.append(["cm_pfeile", func():
		main.open_overlay("")
		main.prog["campfarben"] = {"fahnen": 7, "tore": 6, "steine": 3, "wer": "Adrian"}
		suchen("muehle")
		main._pose(c + Vector3(3, 0.3, 14), c + Vector3(0, 0.5, 30), -0.1)
		await get_tree().create_timer(1.2).timeout])


## --camp0 --vorherbild: das leere Camp vom ersten Tag aus der Luft (daraus wird textures/camp_vorher.png)
func vorherbild() -> void:
	var cam := Camera3D.new()
	main.add_child(cam)
	luftbild(cam)
	main.shot_posen.insert(0, ["vorherbild", func():
		main.day_time = 0.5
		main.local_player.position = LP.MITTE + Vector3(0, 0.5, 60)
		cam.current = true])


func _liste_nah() -> void:  # TEMP
	var d := {}
	for mi in main.find_children("*", "GeometryInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi is Label3D or mi is CPUParticles3D or mi is MultiMeshInstance3D:
			continue
		var w: AABB = mi.global_transform * mi.get_aabb()
		if w.size.length() > 30.0 or Vector2(w.get_center().x, w.get_center().z - 270.0).length() > 24.0:
			continue
		var p: Node = mi
		while p.get_parent() != main and p.get_parent().get_parent() != main:
			p = p.get_parent()
		var k := str(main.get_path_to(p))
		d[k] = w if not d.has(k) else (d[k] as AABB).merge(w)
	for k in d:
		var w: AABB = d[k]
		print("NAH %s x %.1f..%.1f z %.1f..%.1f h %.1f" % [k, w.position.x, w.end.x, w.position.z, w.end.z, w.end.y])
