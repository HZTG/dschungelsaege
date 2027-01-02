extends Control
## Update 158 (Adrian: "Ich höre auf, wenn ich nicht sehe, was ich machen muss", "wofür ich spare, weiß ich nicht"):
## EINE große Karte oben rechts. Oben genau ein nächstes Ziel mit Ort und Entfernung, darunter wofür man gerade spart mit Balken.
## naechstes() und sparen() rechnen nur, _zeigen() füllt die einmal gebaute Karte. hud2.gd ruft tick() 2,5-mal pro Sekunde.

const BREITE := 360.0
const SCHILDER := preload("res://hud_schilder.gd")
const GOLD := Color(1, 0.84, 0.35)
const WICHTIG_AB := 1.0    # Käufe unter diesem Wert sind Kleinkram, der steht nur auf der Holztafel
const DA := 7.0            # so nah gilt man als angekommen
const NAH := 45.0          # Entdeckungen erst, wenn man fast davor steht
## Lumis Schritte in kurz (Bedingung aus tutorial.SCHRITTE). Ihr Satz steht nur oben auf ihrer Tafel, nie noch einmal hier.
const LUMI := {"schauen": ["fee", "Schau dich um"], "laufen": ["fee", "Lauf ein Stück"], "ausbau": ["st_holzlager", "Mach das Holzlager größer"],
	"felled": ["tool0", "Fäll den Baum"], "carry": ["st_holzlager", "Sammle die Stämme ein"], "sold": ["st_muehle", "Verkauf das Holz"],
	"tool": ["st_schmiede", "Mach deine Axt besser"], "store": ["st_holzlager", "Leg Holz ins Lager"], "karre": ["st_werkstatt", "Hol dir die Schubkarre"],
	"inv": ["f_rucksack", "Schau in deinen Rucksack"], "upgbaum": ["t_krit", "Schau dir deinen Baum an"], "bauen": ["st_huette", "Probier das Bauen aus"],
	"dick": ["tool0", "Fäll den dicken Baum"], "opa": ["opa", "Warte auf Opa"], "hebel": ["st_holzlager", "Stell den Hebel"], "nah": ["fee", "Schau dir das an"],
	"werte": ["f_stern", "Verteil deinen Punkt"], "freund": ["fee", "Lauf zu deinem Freund"]}

var main: Node
var ziel := {}             # naechstes(), für Kompass (hud2.ziel) und Pfeile am Boden (raten.weg_ziel)
var spar := {}             # sparen()
var kennung := ""
var kasten: PanelContainer
var bild: TextureRect
var kopf: Label
var text: Label
var ort: Label
var haupt := []            # nur am PC: [Balken, Schrift] fürs Hauptziel
var pfeil: Control         # Runde 214: zeigt auf der Karte, in welche Richtung es geht (von dort aus, wo man gerade hinschaut)
var kauf: Label            # leisten(): kleine Zeile unter dem Ziel
var spar_box: VBoxContainer
var spar_lbl: Label
var spar_geld: Label
var balken: ProgressBar
var strich: ColorRect
var heute: Label           # Update 162: Ziel für heute, eine kleine Zeile (rueckkehr.kurz)
var hopp: Tween
const KLAPP_S := 12.0      # Runde 201: am Handy klappt die Karte zu, wenn das Ziel so lange dasselbe ist. Antippen klappt auf und zu
const GLEICH := 5          # ab so wenigen fehlenden Bäumen heißt es "Nur noch"
var gleich_n := 99
var gleich_s := 0.0
var zuletzt_ms := 0
const STEHT_S := 15.0      # Runde 214: wer so lange nur herumsteht, sieht das Ziel noch einmal ausführlich
var steht_s := 0.0
var steht_ort := Vector3.ZERO


# ---------------------------------------------------------------- Rechnen

func _z(id: String, icon: String, titel: String, was: String, pos := Vector3.INF, wo := "", wichtig := false) -> Dictionary:
	return {"id": id, "icon": icon, "titel": titel, "text": was, "pos": pos, "ort": wo, "wichtig": wichtig}


## Der Wächter liegt, sein Holz füllt den Rucksack: dann geht es zuerst durchs Tor, nicht zurück zum Lager (ab Zone 3 kostet die Hecke nichts)
func _tor_frei() -> bool:
	var nz: int = main.unlocked_zone + 1
	return nz >= main.waechter.AB_ZONE and nz <= main.MAX_ZONE and not main.probe.zu() and main.lvl_fehlt(nz) <= 0 and not main.waechter.blockiert(nz)


## Immer genau ein Ziel, nie leer. Von oben nach unten: das Dringendste zuerst.
func naechstes() -> Dictionary:
	var m = main
	var pp: Vector3 = m.local_player.global_position if m.local_player else m.SPAWN
	var tut: Node = m.tutor
	var lernt: bool = tut != null and not tut.fertig()
	if lernt and (tut.hinweis < 0 or tut.schritte[tut.schritt()][3] == "store"):  # Update 197: ein Hinweis unterwegs verdrängt das große Ziel nicht, er steht als kleine Zeile darunter. Nur beim Einlagern doch: sonst sagt Lumi "blauer Kreis" und die Karte "grüner Kreis"
		var s := _lumi(tut)
		if not s.is_empty():
			return s
	var kd: Array = m.funktionen.kasduell.ziel() if m.funktionen else []  # Update 179: Kasimirs Herausforderung läuft
	if not kd.is_empty():
		return _z("kasduell", "ks_kopf", kd[0], kd[1], kd[2], "Kasimir", true)
	var wu: Dictionary = m.funktionen.campmitte.wunsch if m.funktionen and m.funktionen.campmitte else {}  # Update 176: auf der Holztafel angetippt
	if not wu.is_empty() and not m.raten.spass(wu.id):  # vv-mitte: Spaß-Wünsche zeigen nur Pfeile, hier bleibt das Hauptziel stehen
		return _z("wunsch_" + wu.id, wu.icon, wu.name, m.raten.holz_satz(wu) if int(wu.get("fehlt", 0)) > 0 else ("Folge den gelben Pfeilen." if m.money >= wu.preis else "Folge den gelben Pfeilen. Dein Geld reicht noch nicht."), wu.pos, wu.ort, true)
	var mo: Dictionary = m.grossmomente.ziel() if m.grossmomente else {}  # Update 165: ein großer Moment geht vor
	if _nah(pp, mo):
		return _z("moment", "t_zone", mo.titel, mo.text, mo.pos, "Großer Moment", true)
	if m.draussen:  # Update 166: Werft, Überfahrt und Winterinsel
		var iz: Dictionary = m.draussen.insel.zielkarte()
		if not iz.is_empty():
			return _z("insel_" + iz.titel, iz.icon, iz.titel, iz.text, iz.pos, iz.ort, true)
	if int(m.carry.get(m._my_id(), 0)) >= m.bag_cap() and not _tor_frei():
		var bau := sparen()
		if m.raten.nur_holz(bau, m.money):  # Update 207
			return _z("voll_lager", "st_holzlager", "Dein Rucksack ist voll", m.raten.holz_satz(bau), m.kreise.lager(), "Holzlager", true)
		return _z("voll", "st_muehle", "Dein Rucksack ist voll", "Bring das Holz zu einem grünen Kreis und verkauf es.", m.hud2.abgabe(pp), "Abgabe", true)
	var merk: Dictionary = m.funktionen.gepaeck.gemerkt()  # Update 162: was man sich selbst gemerkt hat, geht vor
	if not merk.is_empty():
		return merk
	if m.kunden:
		var kf: Dictionary = m.kunden.wartet_auf_mich()
		if not kf.is_empty():
			return _z("kunde", "st_schreinerei", "%s wartet auf dich" % m.KUNDEN[kf.k].n, "Gib das Möbel an der Schreinerei ab.", kf.n.global_position, "Kunde", true)
	var nz: int = m.unlocked_zone + 1
	var ende: bool = m.unlocked_zone >= m.MAX_ZONE
	var lf: int = 0 if ende else m.lvl_fehlt(nz)
	var waechter: bool = not ende and m.waechter.blockiert(nz)
	if m.probe.zu() and lf <= 0 and not waechter:  # Update 167
		if not m.probe.gesehen():
			return _z("probe", "t_zone", "Geh zum Tor von Zone %d" % nz, "Dort wartet etwas Großes auf euch. Drück [E].", m.hud2.mauer(pp), "Hecke", true)
	elif not ende and lf <= 0 and not waechter and m.money >= m.zone_kosten(nz):
		if nz == 2:  # Update 195
			return _z("zone", "t_zone", tr("Schlag die Hecke auf: Stück %d von %d" % [m.hecke_teil() + 1, m.HECKE_TEILE]), "Geh zur Hecke und drück [E].", m.hud2.mauer(pp), "Hecke", true)
		return _z("zone", "t_zone", "Öffne Zone %d" % nz, "Geh zur Hecke und drück [E].", m.hud2.mauer(pp), "Hecke", true)
	if m.sbau and int(m.tool_level) >= m.sbau.AB and not m.sbau.fertig() and m.tool_ziel(int(m.tool_level)) >= m.sbau.STUFE:
		var nt: Dictionary = m.sbau.naechstes()
		return _z("saege", "st_saegebau", "Bau deine Kettensäge", ("Dir fehlt noch: %s." % tr(nt.n)) if not nt.is_empty() else "Zieh am Seil und wirf sie an.", m.sbau.POS, "Kettensägenbank", true)
	var er: Dictionary = m.draussen.spaet.ziel() if m.draussen and m.draussen.spaet else {}  # Update 165: großes Ereignis, Mega-Baum
	if not er.is_empty() and (er.k == 25 or _nah(pp, er)):
		return _z("er_%d_%s" % [er.k, str(er.text).left(12)], "sz_%d" % er.k, er.titel, er.text, er.pos, er.ort, true)
	var hk: Dictionary = m.draussen.himmel.ziel() if m.draussen else {}  # Update 171: Sternstein, Finsternis-Blumen
	if _nah(pp, hk) or hk.get("titel", "").begins_with("Bring"):
		return _z("himmel_" + hk.titel, "hi_blume4" if hk.titel.begins_with("Pflück") else "hi_stein", hk.titel, hk.text, hk.pos, "Schmiede" if hk.titel.begins_with("Bring") else "Wald", true)
	var vk: Dictionary = m.draussen.verborgen.ziel() if m.draussen else {}  # Update 171: die Schatzkarte ist fertig
	if _nah(pp, vk):
		return _z("schatzkarte", "vb_karte", vk.titel, vk.text, vk.pos, "Rotes Kreuz", true)
	if m.funktionen.opaaxt.bereit(m._pname(m._my_id())):  # Update 163
		return _z("opaaxt", "sa_%d" % m.funktionen.opaaxt.naechste_m(m._pname(m._my_id())), "Bring Opa seine Axt", "Er sitzt am Lagerfeuer und macht sie besser.", m.geschichten.opa_pos(), "Opa Ewald", true)
	var wz: int = m.funktionen.wunder.bereit()
	var wo: Node3D = m.funktionen.wunder._naechste(wz) if wz > 0 else null
	if wo and _nah(pp, {"pos": wo.global_position}):
		return _z("wunder_%d" % wz, "wu_%d" % wz, "Weck das Wunder in Zone %d" % wz, "Geh zum besonderen Ort mit den Glühwürmchen und drück [E].", wo.global_position, "Zone %d" % wz, true)
	if m.funktionen.kapitel.offen() >= 0:
		return _z("wahl", "f_buch", "Entscheidet zusammen", "Am Totempfahl wartet eine Frage auf euch.", m.funktionen.kapitel.node.global_position, "Totempfahl", true)
	if ende:
		if m.won:
			return _z("neu", "x_altar", "Starte eine neue Runde", "Du hast den Mega-Baum geschafft. Am Steinaltar geht es weiter.", m.station_pos.get("altar", Vector3.INF), "Steinaltar")
		var mb: Node = m.draussen.spaet.dinge[25]
		return _z("mega", "sz_25", "Auf zum Mega-Baum", "Er schläft noch. Fällt noch %d Bäume in Zone 25, dann geht es an eurem Lager weiter." % mb.fehlt(), Vector3.INF, "Mega-Baum", true)
	if waechter and lf <= 0:
		return _z("waechter", "t_zone", "Fäll den Wächter vor Zone %d" % nz, m.waechter.trick.tipp(nz - 1), m.waechter.waechter_pos(nz), "Wächter", true)
	return _faellen(pp, nz, lf)


## Update 221 (Adrian: "nicht zu jedem Secret, sonst findet man jedes Secret ja sofort"): Entdeckungen stehen erst hier, wenn man fast davor steht
func _nah(pp: Vector3, z: Dictionary) -> bool:
	var o: Vector3 = z.get("pos", Vector3.INF)
	return o != Vector3.INF and main._flat(pp).distance_to(main._flat(o)) < NAH


## Was man sich gerade leisten kann, oder leer. Update 179 (Adrian: "jedesmal wenn ich genug Geld hab wird meine Hauptmission nicht mehr angezeigt"):
## steht nur noch als kleine Zeile unter dem Ziel und verdrängt es nie. Wer hingeführt werden will, tippt es auf der Holztafel an.
func leisten() -> Dictionary:
	var m = main
	if ziel.get("id", "") in ["zone", "sparen"] or str(ziel.get("id", "")).begins_with("wunsch_"):
		return {}  # das Geld ist schon verplant
	for e in m.raten.liste:
		if e.geht and e.wert >= WICHTIG_AB:
			return e
	return {}


## Hacken, und zwar mit Grund
func _faellen(pp: Vector3, nz: int, lf: int) -> Dictionary:
	var m = main
	var z: int = m.unlocked_zone
	var was := "Verkauf das Holz, dann hast du bald genug Geld."
	if m.tutor != null and int(m.cfg.get("tut", 0)) < m.tutor.basis:  # Runde 217: bei den ersten Schritten noch nichts von 120 Bäumen und Opas Auftrag, dafür Pfeile zum nächsten Baum
		return _z("faellen", "tool%d" % m.tool_m(m.tool_tier()), "Fäll noch ein paar Bäume", was, m.tutor.ziel_pos("baum"), "Wald", true)
	if m.probe.zu() and m.probe.gesehen():
		was = "Du hast die Probe geschafft. Spiel weiter, so lange du magst."
	elif lf > 0:
		was = _baeume_satz(m.baeume_fehlen(nz), nz) if m.season < 2 else tr(m.runden_satz(nz))
	var auftrag := []
	var spart: bool = lf <= 0 and not m.probe.zu() and m.zone_kosten(nz) > m.money
	if m.geschichten:
		var q: Dictionary = m.geschichten.quest()
		if not m.geschichten.quest_zu_zone(q):  # Bäume in dieser Zone fällen steht schon in der Überschrift
			auftrag = [int(q.n), m.geschichten.quest_need(q), tr("Opas Auftrag:") + " " + tr("%d von %d" % [int(q.n), m.geschichten.quest_need(q)])]
			was = ("" if not m.mobile and m.geschichten.quest_art(q)[0] == "baum" and int(q.z) == z else tr("Opas Auftrag:") + " ") + ("" if m.geschichten.quest_art(q)[0] == "baum" and int(q.z) == z else m.geschichten.quest_satz(q) + " ") + (tr("Schon %d von %d." % [int(q.n), m.geschichten.quest_need(q)]) if m.mobile else "") + (" " + (_baeume_satz(m.baeume_fehlen(nz), nz) if m.season < 2 else tr("Für Zone %d fehlen noch %d Erfahrung (Rundenlevel %d)." % [nz, m.runden_fehlt(nz), m.lvl_fuer_zone(nz)])) if lf > 0 else "")
	if was.strip_edges() == "":  # am PC steht der Auftrag schon im Balken
		was = "Verkauf das Holz, dann hast du bald genug Geld."
	var hin := Vector3.INF
	if m.zone_at(pp) != z:
		var d: Vector3 = pp - m.CENTER
		hin = m._at_q(atan2(d.z, d.x) if d.length() > 30.0 else -PI / 2, (float(m.ZR[z - 1]) + float(m.ZR[z])) * 0.5)
	if spart:
		var s := _z("sparen", "t_zone", tr("Spar für die Hecke: Stück %d von %d" % [m.hecke_teil() + 1, m.HECKE_TEILE]) if nz == 2 else "Spar für Zone %d" % nz, tr("Verkauf dein Holz und heb das Geld für die Hecke auf.") if m.geschichten.quest_zu_zone(m.geschichten.quest()) else was, hin, "Zone %d" % z)
		s["balken"] = [m.money, m.zone_kosten(nz), tr("%s von %s Geld" % [m.fmt(m.money), m.fmt(m.zone_kosten(nz))])]
		return s
	var e := _z("faellen", "tool%d" % m.tool_m(m.tool_tier()), "Fäll Bäume in Zone %d" % z, was.strip_edges(), hin, "Zone %d" % z)
	e["balken"] = auftrag
	return e


## Update 196: in Runde 1 stand hier nur das nötige Level, nie wie viele Bäume noch fehlen
func _baeume_satz(n: int, nz: int) -> String:
	return tr("Noch 1 Baum, dann reicht dein Level für Zone %d." % nz) if n == 1 else tr("Noch %d Bäume, dann reicht dein Level für Zone %d." % [n, nz])


## Schritt der Einführung, oder Lumis Hinweis, der gerade läuft
func _lumi(tut: Node) -> Dictionary:
	var i: int = tut.schritt()
	if i < 0 or i >= tut.schritte.size():
		return {}
	var s: Array = tut.schritte[i]
	var bed := str(s[3])
	if bed == "zeit" or tut.arm():
		return {}  # Lumi erzählt nur etwas, zu tun ist nichts: hier bleibt das Hauptziel stehen
	if tut.bau_k != "":
		var k: String = tut.bau_k
		var bb: Node = main.baustellen
		var name := tr(bb.titel(k))
		if bb.offen().has(k):
			return _z("lumi_bau", "st_huette", "Hilf beim Bauen", tr("Hämmer mit [E] mit: %s." % name), bb.tafel_ort(k), "Baustelle", true)
		if main.unlocked_zone >= int(bb.BAU[k][1]) and main.money >= bb.preis(k):
			return _z("lumi_bau", "st_huette", tr("Bau: %s" % name), "Dein Geld reicht. Drück [E] an der Bautafel.", bb.tafel_ort(k), "Bautafel", true)
		return {}  # noch zu arm: Bäume fällen, gespart wird für das Gebäude
	var kurz: Array = LUMI.get(bed, ["fee", "Hör auf Lumi"])
	return _z("lumi%d" % i, kurz[0], kurz[1], tr("Lumi zeigt dir den Weg.\nSchritt %d von %d." % [i + 1, tut.basis]) if i < tut.basis else "Lumi zeigt dir den Weg.", tut.ziel, "Lumi", true)


func _satz(t: String) -> String:
	return t if t == "" or t.right(1) in [".", "!", "?"] else t + "."


## Wofür spart man (Geld, seit Update 207 auch Holz im Lager)? {name, preis, ort} oder leer, wenn es gerade nichts Teureres gibt
func sparen() -> Dictionary:
	var m = main
	var tut: Node = m.tutor
	if tut and not tut.fertig() and tut.bau_k != "" and not m.baustellen.offen().has(tut.bau_k) and m.money < m.baustellen.preis(tut.bau_k):
		return {"name": m.baustellen.titel(tut.bau_k), "preis": m.baustellen.preis(tut.bau_k), "ort": "Bautafel"}
	if tut and not tut.fertig() and tut.bau_k != "" and tut.schritt() < tut.basis:
		return {}  # das Geld reicht für Lumis Gebäude: beim ersten Mal nicht gleich "Du sparst für" etwas anderes daneben
	if tut and tut.arm():
		return {"name": "Axt: %s" % m.tool_kauf_name(), "preis": m.tool_price(), "ort": "Schmiede"}
	var merk: Dictionary = m.funktionen.gepaeck.sparziel()
	if not merk.is_empty():
		return merk
	var nz: int = m.unlocked_zone + 1
	if nz <= m.probe.grenze() and m.lvl_fehlt(nz) <= 0 and not m.waechter.blockiert(nz) and m.zone_kosten(nz) > m.money:
		return {"name": tr("Hecke, Stück %d von %d" % [m.hecke_teil() + 1, m.HECKE_TEILE]) if nz == 2 else tr("Zone %d" % nz) + ": " + tr(m.ZONES[nz].name), "preis": m.zone_kosten(nz), "ort": "Hecke"}
	var klein := {}
	for e in m.raten.liste:
		if e.preis <= m.money and not m.raten.nur_holz(e, m.money):
			continue
		if e.wert >= WICHTIG_AB:
			return e
		if klein.is_empty():
			klein = e
	return klein


# ---------------------------------------------------------------- Anzeigen

func breite() -> float:
	return 320.0 if main.mobile else BREITE


func bauen() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	kasten = PanelContainer.new()
	if main.mobile:
		var sb: StyleBoxFlat = main.hud_sb(12)
		sb.bg_color.a = 0.94  # große Schilder dahinter scheinen sonst durch
		sb.border_color = GOLD  # goldener Strich: diese Karte ist die wichtige
		sb.set_border_width_all(0)
		sb.border_width_left = 5
		kasten.add_theme_stylebox_override("panel", sb)
	else:  # Update 222: Tafel mit Seilrand
		kasten.add_theme_stylebox_override("panel", SCHILDER.rahmen())
	kasten.custom_minimum_size.x = breite()
	add_child(kasten)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	kasten.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8 if main.mobile else 12)
	v.add_child(h)
	bild = TextureRect.new()
	bild.custom_minimum_size = Vector2.ONE * (44 if main.mobile else 52)
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bild.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(bild)
	var vt := VBoxContainer.new()
	vt.add_theme_constant_override("separation", 1)
	vt.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(vt)
	kopf = _lbl(vt, 21 if main.mobile else 24, GOLD, true)  # am Handy endet die Karte über dem Waffen-Knopf
	text = _lbl(vt, 20 if main.mobile else 18, Color(1, 0.97, 0.9))
	if not main.mobile:
		haupt = _balken(v)
		haupt[0].get_theme_stylebox("fill").bg_color = Color(0.93, 0.68, 0.16)
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 8 if main.mobile else 12)
	v.add_child(zeile)
	var pb := bild.custom_minimum_size.x  # der Pfeil sitzt genau unter dem Bild
	pfeil = Control.new()
	pfeil.custom_minimum_size = Vector2(pb, 26)
	pfeil.pivot_offset = Vector2(pb * 0.5, 13)
	pfeil.size_flags_vertical = SIZE_SHRINK_CENTER
	pfeil.draw.connect(func(): pfeil.draw_colored_polygon(PackedVector2Array([Vector2(pb * 0.5, 0), Vector2(pb * 0.5 + 11, 24), Vector2(pb * 0.5, 18), Vector2(pb * 0.5 - 11, 24)]), ort.get_theme_color("font_color")))
	zeile.add_child(pfeil)
	ort = _lbl(zeile, 20 if main.mobile else 18, Color(0.65, 1.0, 0.5), true)
	ort.size_flags_horizontal = SIZE_EXPAND_FILL
	strich = ColorRect.new()
	strich.color = Color(1, 0.9, 0.6, 0.25)
	strich.custom_minimum_size.y = 2
	v.add_child(strich)
	if main.mobile:
		kauf = _lbl(v, 20, Color(0.65, 1.0, 0.5))
	spar_box = VBoxContainer.new()
	spar_box.add_theme_constant_override("separation", 3)
	v.add_child(spar_box)
	spar_lbl = _lbl(spar_box, 20 if main.mobile else 17, Color(1, 0.97, 0.9))
	var sb_ := _balken(spar_box)
	balken = sb_[0]
	spar_geld = sb_[1]
	if not main.mobile:  # am PC eine kleine Zeile unter dem Sparziel
		kauf = _lbl(v, 16, Color(0.65, 1.0, 0.5))
	heute = _lbl(v, 19 if main.mobile else 16, Color(1, 0.9, 0.65))
	for c in find_children("*", "Control", true, false):
		c.mouse_filter = MOUSE_FILTER_IGNORE
	if main.mobile:
		kasten.mouse_filter = MOUSE_FILTER_STOP
		kasten.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and modulate.a > 0.5:
				tippen()
				if not zu() and main.tutor:  # aufgeklappt: Lumis letzter Satz kommt mit
					main.tutor.nochmal())


## [Balken, Schrift darauf]
func _balken(v: Node) -> Array:
	var b_ := ProgressBar.new()
	b_.show_percentage = false
	b_.max_value = 1.0
	b_.step = 0.0
	b_.custom_minimum_size.y = 26 if main.mobile else 22
	for e in [["fill", Color(0.8, 0.55, 0.1)], ["background", Color(0.27, 0.18, 0.1)]]:  # auch leer als Balken zu erkennen
		var b := StyleBoxFlat.new()
		b.bg_color = e[1]
		b.set_corner_radius_all(5)
		if not main.mobile and e[0] == "background":  # auf dem Holz: dunkle Rinne mit hellem Rand
			b.bg_color = Color(0.1, 0.055, 0.025)
			b.border_color = Color(0.6, 0.41, 0.18)
			b.set_border_width_all(2)
		b_.add_theme_stylebox_override(e[0], b)
	v.add_child(b_)
	var l: Label = main._lbl(b_, 18 if main.mobile else 16, Color.WHITE)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_override("font", main.font_bold)
	l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return [b_, l]


func tippen() -> void:
	gleich_s = 0.0 if zu() else INF
	_zeigen()


## Zugeklappt: nur Bild, Ziel und Ort
func zu() -> bool:
	return main.mobile and gleich_s >= KLAPP_S and not (main.tutor != null and int(main.cfg.get("tut", 0)) < main.tutor.basis)


func _lbl(v: Node, gr: int, farbe: Color, fett := false) -> Label:
	var l: Label = main._lbl(v, gr, farbe)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200.0 if v is VBoxContainer else 150.0
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # _zeigen() übersetzt schon
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	if fett and main.font_bold:
		l.add_theme_font_override("font", main.font_bold)
	return l


func tick() -> void:
	ziel = naechstes()
	spar = sparen()
	var jetzt := Time.get_ticks_msec()
	if main.overlay_kind == "":
		gleich_s += minf((jetzt - zuletzt_ms) / 1000.0, 1.0)
	var dt := minf((jetzt - zuletzt_ms) / 1000.0, 1.0)
	zuletzt_ms = jetzt
	if kasten:
		_steht(dt)
		_zeigen()


## Wer herumsteht, weiß vielleicht nicht weiter: die Karte klappt noch einmal auf und hüpft kurz
func _steht(dt: float) -> void:
	var lp = main.local_player
	if lp == null or lp.chopping or main.overlay_kind != "" or lp.global_position.distance_to(steht_ort) > 1.5:
		steht_ort = lp.global_position if lp else Vector3.ZERO
		steht_s = 0.0
		return
	var vor := steht_s
	steht_s += dt
	if vor < STEHT_S and steht_s >= STEHT_S:
		gleich_s = 0.0
		_huepfen()


## Dreht nur den Pfeil, gemalt wird nichts neu
func _process(_delta: float) -> void:
	if pfeil == null or not pfeil.is_visible_in_tree() or main.local_player == null or main.local_player.cam == null or ziel.is_empty():
		return
	pfeil.rotation = richtung(main.local_player.cam.global_basis.x, ziel.pos - main.local_player.global_position)


## Winkel für den Pfeil (0 = geradeaus, rechts herum). rechts = rechte Seite der Kamera
static func richtung(rechts: Vector3, hin: Vector3) -> float:
	return atan2(hin.dot(rechts), hin.dot(Vector3.UP.cross(rechts)))


func _huepfen() -> void:
	if hopp:
		hopp.kill()
	kasten.pivot_offset = Vector2(breite(), 0)
	hopp = kasten.create_tween()
	hopp.tween_property(kasten, "scale", Vector2.ONE * 1.06, 0.12)
	hopp.tween_property(kasten, "scale", Vector2.ONE, 0.2)


func _zeigen() -> void:
	var m = main
	kopf.text = tr(ziel.titel)
	text.text = tr(ziel.text)
	if not haupt.is_empty():
		var hb: Array = ziel.get("balken", [])
		haupt[0].visible = not hb.is_empty()
		if not hb.is_empty():
			haupt[0].value = clampf(float(hb[0]) / maxf(1.0, float(hb[1])), 0.0, 1.0)
			haupt[1].text = hb[2]
	var wo := ""
	if ziel.pos != Vector3.INF:
		var weit: int = roundi(m._flat(m.local_player.global_position).distance_to(m._flat(ziel.pos))) if m.local_player else 0
		wo = tr(ziel.ort) + ("  ·  " + tr("weit weg" if weit > 150 else ("nicht weit" if weit > 40 else "ganz nah")) if weit > DA else "  ·  " + tr("Du bist da!"))
	if zu():
		wo = wo.replace("  ·  ", " · ")
	ort.text = wo
	ort.get_parent().visible = wo != ""
	pfeil.visible = wo != "" and m.local_player != null and m._flat(m.local_player.global_position).distance_to(m._flat(ziel.pos)) > DA
	var ruhig: bool = m.hud2.ruhe()
	if ziel.id != kennung:
		gleich_s = 0.0
	var klein := zu()
	heute.text = m.SPRACHE.komma(m.funktionen.rueckkehr.kurz(klein))
	# Bei Lumis ersten Schritten steht hier nur, was jetzt zu tun ist
	var lernt: bool = m.tutor != null and int(m.cfg.get("tut", 0)) < m.tutor.basis
	var schritt_: bool = lernt and str(ziel.id).begins_with("lumi") and ziel.id != "lumi_bau"  # Runde 217: Lumis Tafel sagt schon alles, hier reichen Wort und Richtung
	text.visible = text.text != "" and not ruhig and not klein and not schritt_
	kasten.visible = not (schritt_ and ziel.icon == "fee")
	heute.visible = heute.text != "" and not ruhig and not lernt
	spar_box.visible = not spar.is_empty() and (not lernt or m.tutor.bau_k != "" or m.tutor.arm())
	var kann := leisten() if not lernt and not ruhig else {}
	var lumi: bool = m.mobile and m.tutor != null and m.tutor.hinweis >= 0  # am PC steht Lumis Tafel groß daneben
	kauf.visible = lumi or not kann.is_empty()
	spar_box.visible = spar_box.visible and not (m.mobile and kauf.visible)  # beides zusammen reicht am Handy bis unter den Waffen-Knopf
	if lumi:
		kauf.text = tr("Nebenbei zeigt dir Lumi etwas.")
	elif kauf.visible:
		var name := tr(kann.name)
		if not m.mobile:  # "Neue Axt: Wikinger-Donneraxt" -> "Neue Axt", so bleibt es eine Zeile
			name = name.get_slice(": ", 0)
		kauf.text = tr("Schon bezahlbar: %s") % name + " (" + tr(kann.ort) + ")"
	if klein:
		kauf.visible = false
		spar_box.visible = false
	strich.visible = spar_box.visible or kauf.visible
	if not spar.is_empty():
		var holz: bool = m.raten.nur_holz(spar, m.money)
		spar_lbl.text = m.raten.holz_satz(spar) if holz else tr("Du sparst für: %s" % spar.name) + ("\n" + tr("Dazu fehlen noch %d Holz im Lager.") % spar.fehlt if int(spar.get("fehlt", 0)) > 0 else "")
		spar_lbl.visible = ziel.id != "voll_lager"  # dann steht der Satz schon oben
		spar_geld.text = tr("%d von %d Holz") % [m.wood_store, spar.holz] if holz else tr("%s von %s Geld" % [m.fmt(m.money), m.fmt(spar.preis)])
		_gleich_geschafft(holz)
		balken.value = clampf(m.wood_store / float(spar.holz) if holz else m.money / maxf(1.0, spar.preis), 0.0, 1.0)
	if not m.mobile and not lernt and gleich_n > GLEICH:  # Update 222: am PC steht nur EIN Ziel da. Der Rest kommt kurz, wenn sich etwas ändert, und mit [Alt]
		var neulich: bool = m.hud2._neulich("ziel_rest", [spar.get("name", ""), kann.get("name", ""), m.funktionen.rueckkehr.kurz(true)], 0.4)
		if not neulich and not m.hud2.maus_frei:
			spar_box.visible = false
			kauf.visible = false
			heute.visible = false
	strich.visible = spar_box.visible or kauf.visible or not m.mobile and heute.visible
	if ziel.id != kennung:  # neues Ziel: die Karte hüpft einmal kurz
		kennung = ziel.id
		bild.texture = m.icon_tex(ziel.icon)
		bild.visible = bild.texture != null
		_huepfen()
	kasten.reset_size()
	if heute.visible and m.mobile and not klein and not _passt():  # der Satz ist lang und die Knöpfe darunter sind groß: dann nur, wie viele
		heute.text = m.SPRACHE.komma(m.funktionen.rueckkehr.kurz(true))
		kasten.reset_size()
		if not _passt():
			heute.visible = false
			kasten.reset_size()
	if m.mobile and kauf.visible and not lumi and not _passt():  # erst kurz, sonst gar nicht
		kauf.text = tr("Schon bezahlbar: %s") % tr(kann.name).get_slice(": ", 0)
		kasten.reset_size()
		if not _passt():
			kauf.visible = false
			strich.visible = spar_box.visible
			kasten.reset_size()
	kasten.position = Vector2(-kasten.size.x, 0)


## Runde 217 "nur noch einen Baum": So viele Bäume fehlen bis zum Sparziel, 0 = das Holz auf dem Rücken reicht schon
func baeume_bis(preis: float) -> int:
	var m = main
	var stamm: float = m.stamm_geld(m.unlocked_zone, m.unlocked_zone)
	var fehlt: float = preis - m.money - stamm * int(m.carry.get(m._my_id(), 0))
	return maxi(0, ceili(fehlt / (stamm * m.SIZE_WOOD[1]) - 0.001))


## Fehlen nur noch ein paar Bäume, steht es da, der Balken leuchtet, und mit jedem Baum hüpft die Karte
func _gleich_geschafft(holz: bool) -> void:
	var n := 99 if holz else baeume_bis(spar.preis)
	var nah := n <= GLEICH
	if nah and not (n == 0 and int(main.carry.get(main._my_id(), 0)) == 0):
		spar_lbl.text += "\n" + tr("Verkauf dein Holz, dann reicht es!" if n == 0 else ("Nur noch 1 Baum!" if n == 1 else "Nur noch %d Bäume!" % n))
	(balken.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(1.0, 0.78, 0.15) if nah else Color(0.8, 0.55, 0.1)
	if nah and n < gleich_n and spar_box.visible:
		_huepfen()
	gleich_n = n


## Am Handy: endet die Karte über allen Knöpfen, die unter ihr liegen?
func _passt() -> bool:
	if main.touch == null:
		return true
	var links := global_position.x - kasten.size.x
	var unten := global_position.y + kasten.size.y
	return not main.touch.knoepfe.any(func(b): return b.p.x + b.r > links and b.p.y > global_position.y and b.p.y - b.r - 4.0 < unten)


# ---------------------------------------------------------------- Prüfen (--selftest)

## Ein Ziel gibt es immer: neue Welt, voller Rucksack, arm, reich, jede Zone, am Ende
func selbsttest() -> Array:
	var f := []
	var m = main
	var me: int = m._my_id()
	for r in [[Vector3(0, 0, -5), 0.0], [Vector3(5, 0, 0), PI / 2], [Vector3(-5, 0, 0), -PI / 2]]:  # Kamera schaut nach -Z
		if not is_equal_approx(richtung(Vector3.RIGHT, r[0]), r[1]):
			f.append("zielkarte: Pfeil zeigt falsch bei %s" % r[0])
	var holz_alt = m.carry.get(me, 0)
	var je: float = m.stamm_geld(m.unlocked_zone, m.unlocked_zone) * m.SIZE_WOOD[1]
	m.carry[me] = 0
	if baeume_bis(m.money + je * 2.5) != 3 or baeume_bis(m.money) != 0:
		f.append("zielkarte: es fehlen %d Bäume statt 3" % baeume_bis(m.money + je * 2.5))
	m.carry[me] = m.SIZE_WOOD[1]
	if baeume_bis(m.money + je) != 0:
		f.append("zielkarte: das Holz auf dem Rücken zählt nicht mit")
	m.carry[me] = holz_alt
	var merk_alt: Dictionary = m.cfg.get("merk", {})
	var wunder_alt: Dictionary = m.prog.get("wunder", {})
	m.cfg.merk = {}
	if m.unlocked_zone < m.MAX_ZONE:  # die Zahlen im Hecken-Fenster: danach zahlt der Verkauf genau das
		var uz: int = m.unlocked_zone
		var soll := [m.stamm_geld(uz, uz + 1), m.stamm_geld(uz + 1, uz + 1)]
		for z in range(1, m.MAX_ZONE):  # Update 197: das Beispiel im Hecken-Fenster, 100 Stämme jetzt sind genauso viel wie "danach"
			var preis: float = 100.0 * m.stamm_geld(z, z) / m.market_f(z) / m.geld_s(z)
			var soll_n := ceili(preis * m.geld_s(z + 1) / (m.stamm_geld(z + 1, z + 1) / m.market_f(z + 1)) - 0.0001)
			if absi(m.staemme_danach(z) - soll_n) > 1 or soll_n >= 100:
				f.append("zielkarte: Stämme im Hecken-Fenster, Zone %d: %d statt %d" % [z, m.staemme_danach(z), soll_n])
		m.unlocked_zone = uz
		m.unlocked_zone = uz + 1
		if not is_equal_approx(soll[0], m.stamm_geld(uz, uz + 1)) or not is_equal_approx(soll[1], m.zone_value(uz + 1) * m.mastery_mult(uz + 1) * m.market_f(uz + 1) * m.sell_mult(me) * m.holzhof.vielfalt_mult()):
			f.append("zielkarte: ein Stamm bringt etwas anderes als im Hecken-Fenster")
		m.unlocked_zone = uz
	var alt := [m.money, m.unlocked_zone, m.prog.get("lvl", 0), m.carry.get(me, 0), m.won, m.cfg.get("tut", 0), m.tool_level]
	var faelle := []
	for z in range(1, m.MAX_ZONE + 1):
		for lv in [0, 2 * z, 99]:
			for geld in [0.0, 1.0e30]:
				faelle.append([z, lv, geld, 0, false, 999, mini(z * 4, 40)])
	faelle.append_array([[1, 0, 0.0, 9999, false, 999, 0], [m.MAX_ZONE, 99, 0.0, 0, true, 999, 60]])
	for i in m.tutor.schritte.size():
		faelle.append([1, 0, 0.0, 0, false, i, 0])
	m.prog["insel"] = {"teil": 5, "da": 1}   # Update 166: Schiff fertig, sonst zeigt die Karte immer dorthin
	var arten := {}
	for c in faelle:
		m.unlocked_zone = c[0]
		m.prog.lvl = c[1]
		m.money = c[2]
		m.carry[me] = c[3]
		m.won = c[4]
		m.tutor.setze(c[5])
		m.tool_level = c[6]
		m.raten.rechnen()
		var g := naechstes()
		var sp := sparen()
		ziel = g
		if str(g.get("id", "")).begins_with("kauf"):
			f.append("zielkarte: ein Kauf verdrängt das Ziel bei %s" % [c])
		if not leisten().is_empty():
			arten["leisten"] = true
		arten[str(g.get("id", "")).get_slice("_", 0).rstrip("0123456789")] = true
		if c[5] < m.tutor.schritte.size() and str(g.get("text", "")) == str(m.tutor.schritte[c[5]][1]):
			f.append("zielkarte: Lumis Satz steht doppelt da: %s" % g.text)
		if str(g.get("titel", "")) == "" or str(g.get("text", "")) == "":
			f.append("zielkarte: leer bei %s" % [c])
		if str(g.get("icon", "")) == "" or m.icon_tex(g.icon) == null:
			f.append("zielkarte: Bild %s fehlt bei %s" % [g.get("icon", ""), g.get("id", "")])
		if (g.get("pos", Vector3.INF) as Vector3) != Vector3.INF and (not (g.pos as Vector3).is_finite() or str(g.ort) == ""):
			f.append("zielkarte: Ort falsch bei %s" % g.id)
		if not sp.is_empty() and (sp.preis <= m.money and not m.raten.nur_holz(sp, m.money) or str(sp.name) == ""):
			f.append("zielkarte: spart falsch bei %s %s" % [c, sp])
	m.tutor.setze(999)
	var gross := str(naechstes().id)
	for i in range(m.tutor.basis, m.tutor.schritte.size()):
		m.tutor.setze(i)
		if m.tutor.schritte[i][3] != "store" and str(naechstes().id) != gross:
			f.append("zielkarte: Lumis Hinweis %d verdrängt das große Ziel" % i)
	m.tutor.setze(999)
	m.money = 0.0
	m.prog.lvl = 0
	for wz in m.funktionen.wunder.WUNDER:
		m.unlocked_zone = wz
		m.prog["wunder"] = {"n": {str(wz): m.funktionen.wunder.noetig(wz)}}
		var steht: Vector3 = m.local_player.global_position
		m.local_player.global_position = m.CENTER
		if str(naechstes().id).begins_with("wunder"):  # Update 221: aus der Ferne verrät die Karte nichts
			f.append("zielkarte: verrät Wunder %d schon im Camp" % wz)
		var lm := Node3D.new()  # die echten stehen im Selbsttest noch nicht
		lm.set_meta("zone", wz)
		lm.add_to_group("landmarke")
		add_child(lm)
		lm.global_position = m._at_q(0.5, (float(m.ZR[wz - 1]) + float(m.ZR[wz])) * 0.5)
		m.local_player.global_position = m.funktionen.wunder._naechste(wz).global_position
		var g := naechstes()
		m.local_player.global_position = steht
		lm.free()
		if m.funktionen.wunder.bereit() != wz or m.icon_tex("wu_%d" % wz) == null:
			f.append("zielkarte: Wunder %d" % wz)
		arten[str(g.id).get_slice("_", 0)] = true
	m.prog["wunder"] = wunder_alt
	m.unlocked_zone = 9
	m.money = 1.0e30
	var wu_alt: Dictionary = m.funktionen.campmitte.wunsch
	for id in m.baustellen.SPASS.map(func(k): return "bau_" + k) + m.funktionen.wuensche.LISTE.keys().map(func(k): return "spass_" + k):
		m.funktionen.campmitte.wunsch = {}
		var ohne := str(naechstes().id)
		m.funktionen.campmitte.wunsch = {"id": id, "icon": "sz_6", "name": id, "preis": 1.0, "pos": Vector3.ZERO, "ort": "Camp"}
		if str(naechstes().id) != ohne:
			f.append("zielkarte: Wunsch %s verdrängt das Hauptziel %s" % [id, ohne])
	m.funktionen.campmitte.wunsch = wu_alt
	var lager: int = m.wood_store  # Update 207: Geld da, nur Holz im Lager fehlt
	m.wood_store = 0
	m.raten.rechnen()
	if m.raten.liste.any(func(e): return m.raten.nur_holz(e, m.money)):
		m.carry[me] = 9999
		var g := naechstes()
		var sp := sparen()
		if int(sp.get("fehlt", 0)) <= 0 or g.id != "voll_lager" or m._flat(g.pos).distance_to(m._flat(m.station_pos.truhe)) > 12.0:
			f.append("zielkarte: fehlendes Holz %s %s" % [g, sp])
		m.carry[me] = 0
	else:
		f.append("zielkarte: nichts braucht Holz")
	m.wood_store = lager
	for a in ["wunder", "voll", "zone", "faellen", "waechter", "lumi", "neu", "sparen", "leisten"]:
		if not arten.has(a):
			f.append("zielkarte: Ziel-Art %s kam nie vor (%s)" % [a, arten.keys()])
	m.money = alt[0]
	m.unlocked_zone = alt[1]
	m.prog.lvl = alt[2]
	m.carry[me] = alt[3]
	m.won = alt[4]
	m.tutor.setze(999)
	m.cfg.tut = alt[5]
	m.tool_level = alt[6]
	m.cfg.merk = merk_alt
	m.raten.rechnen()
	print("ZIELKARTE %d Zustände, Arten %s" % [faelle.size(), arten.keys()])
	return f


## Kontrollbilder (--u158hud)
func posen(liste: Array) -> void:
	var m = main
	var lage := func(zone: int, lv: int, geld: float, axt: int, tut: int, holz: int) -> void:
		m.open_overlay("")  # die Bilder von frage.gd lassen ihr Fenster offen
		m.unlocked_zone = zone
		m.prog.lvl = lv
		m.money = geld
		m.tool_level = axt
		m.cfg.tut = tut
		m.carry[m._my_id()] = holz
		m.tutor.shown = -1
		m.meld.schlange.clear()
		m.meld.jetzt = {}
	var wald := func(z: int) -> void:
		m._pose(m._polar(z, -PI / 2 + 0.3, 0.5) + Vector3(0, 1, 0), m._polar(z, -PI / 2 + 0.5, 0.6), 0.05)
	liste.append(["anfang", func():
		lage.call(1, 0, 0.0, 0, 0, 0)
		await get_tree().create_timer(4.0).timeout])
	liste.append(["sparen", func():
		lage.call(2, 3, 900.0, 3, 999, 4)
		wald.call(2)
		m.notify_local("Ein Affe klaut Holz am Lager!")
		m.notify_local("Ein Affe klaut Holz am Lager!")])
	liste.append(["hinweis", func():  # Update 197: Lumi zeigt etwas, das große Ziel bleibt stehen
		lage.call(3, 4, 900.0, 4, 999, 0)
		m.tutor.setze(m.tutor.basis)
		m._pose(m.FIRE_POS + Vector3(0, 0.3, 11), m.FIRE_POS + Vector3(0, 1.5, 0), -0.05)
		await get_tree().create_timer(3.0).timeout])
	liste.append(["kaufen", func():
		lage.call(4, 5, 4.0e5, 10, 999, 0)
		m.rueckgabe.anbieten("Größerer Rucksack", 60.0)
		m.meld.gross("ZONE 4 IST FREI!", "Nebelwald", "Holz: 40 pro Stamm (vorher 25)", GOLD, "tool0")])
	liste.append(["voll", func():
		lage.call(4, 5, 100.0, 10, 999, 999)
		wald.call(4)
		m.hud2.t0 = 999.0
		m.aim_info = {"hp": 6, "max": 10, "key": "t", "near": true}
		m.hud2.fake_aim = true
		m.notify_local("Freund hat 12 Stämme verkauft: +340 Geld")])
	for voll in [0, 999]:  # Update 207: Geld da, Holz im Lager fehlt
		liste.append(["lagerholz%d" % voll, func():
			lage.call(9, 12, 4.0e8, 60, 999, voll)
			m.wood_store = 15
			m.cfg.merk = {}
			for st in m.stationen.KAT_ST:
				m.prog.get("st_lvl", {})[st] = 1
			m.raten.rechnen()
			m._pose(m.FIRE_POS + Vector3(0, 0.3, 11), m.FIRE_POS + Vector3(0, 1.5, 0), -0.05)
			await get_tree().create_timer(1.0).timeout])
	liste.append(["lagerholz_tafel", func():
		m.raten.liste = m.raten.liste.filter(func(e): return e.fehlt > 0)
		m.raten.acc = -99.0
		m.holztafel.umschalten()
		m.holztafel.gehe("besser")
		await get_tree().create_timer(0.8).timeout])
	liste.append(["titel", func():
		lage.call(15, 30, 100.0, 30, 999, 0)
		m.meld.zone("LIANEN-DICKICHT", "Hier ist es still und warm.")
		m.hud2.fake_aim = false
		m.hud2._ruhig_tick(20.0)
		m.hud2._ruhig_tick(20.0)])
	liste.append(["ende", func(): lage.call(m.MAX_ZONE, 99, 1.0e30, 60, 999, 0)])
