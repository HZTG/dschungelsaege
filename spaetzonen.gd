extends Node
## Update 149 "In späteren Zonen soll mehr sein" (Adrian, 22.12.): sechs große Entdeckungen (Update 165: dazu fünf große Ereignisse), jede in ihrer Zone neben einem Waldweg.
##    3 Klapper-Klaus        spaet_klaus.gd    die Rippen eines Saurier-Gerippes sind ein Xylofon: Lied des Tages spielen, dann tanzt er (vv-mitte)
##    5 Bananenschiff        spaet_banane.gd   eine Schiffschaukel für acht, wer im Takt Schwung gibt, holt den Bananenregen (vv-mitte)
##    6 Schiff im Baum       spaet_schiff.gd   Wendeltreppe an Deck, Steuerrad, Glocke, und die Kanone schießt euch über die Kronen (vv-mitte)
##    8 Wilde Stammrutsche   spaet_rutsche.gd  Wendeltreppe um einen Riesenstumpf, im Boot eine Holzrinne hinunter
##   11 Schildkröte Trude    spaet_trude.gd    ein Mooshügel wacht auf und trägt euch auf dem Rücken über die Waldwege
##   13 Schlafender Riese    spaet_riese.gd    ein Berg, den man an den Zehen kitzelt: er steht auf, streckt sich und gibt den Weg ins Tal frei (Update 172)
##   14 Ahorn-Sägewerk       spaet_saege.gd    drei Teile im Laub suchen, einsetzen, das alte Sägewerk läuft wieder
##   17 Flüster-Baum         spaet_baum.gd     dreimal anklopfen: der Mund geht auf, innen führt eine Treppe zum Blattherz
##   12 Große Kuckucksuhr    spaet_kuckuck.gd  zusammen am Seil ziehen: der Kuckuck kommt heraus, die Scheibe mit den Holzfällern dreht sich (zonen183)
##   16 Geysir-Floß          spaet_geysir.gd   den Ofen heizen, bis die Druckuhr rot ist: eine Wassersäule hebt das Floß über die Kronen (zonen183)
##   19 Mondtheater          spaet_mondtheater.gd  der eigene Schatten spielt mit: Baum fällen, Sterne pflücken, Mond schieben (zonen183)
##   18 Funkel-Grotte        spaet_grotte.gd   drei Prismen lenken das Licht ins Herz, die Kristall-Blüte geht auf (zonen183)
##   20 Holzwal              spaet_wal.gd      schwimmt über dem Nebel, das Horn ruft ihn, er nimmt euch mit auf einen Rundflug
##   23 Schlafende Inseln    spaet_inseln.gd   liegen tags im Gras, nachts steigen sie auf: hinauf bis zum Stern
##   15 Chamäleon Kalle      spaet_kalle.gd    vier Trittsteine malen ihn an, mit allen Farben wird er ein Regenbogen (Runde 204)
##   18 Flattervogel Flori   spaet_vogel.gd    im Laufrad rennen, dann schlägt er mit den Flügeln, und der Wind hebt euch hoch (Runde 204)
##   24 Hampelmann Hannes    spaet_hannes.gd   an vier Seilen ziehen und seine Haltung von der Tafel nachmachen (Runde 204)
## Plätze hängen nur von der Karte ab (alle sehen dasselbe). Dort wachsen von Anfang an keine Bäume (draussen.frei_halten).
## Host entscheidet (req), Stand: main.prog.spaet {"e": {"8": 1 entdeckt}, "trude", "saege", "baum"}. Nichts ist gefährlich.

const KOPFHOEHLE := preload("res://kopfhoehle.gd")
const DINGE := {
	3: ["spaet_klaus", "Klapper-Klaus", 9.5, "BITTE NICHT\nWECKEN", "Lumi: Da vorne klappert etwas zwischen den Farnen. Es hat Rippen! Und Frisur!"],
	5: ["spaet_banane", "Bananenschiff", 10.5, "VORSICHT\nSCHAUKELT", "Lumi: Riecht ihr das? Da vorne hängt eine Banane, so groß wie ein Boot!"],
	202: ["herz_ranken", "Wurzelbogen", 9.5, "DA DRÜCKT\nWAS", "Lumi: Siehst du die dicke Wurzel? Die Dornen drücken sie platt. Ob die zu dem Mega-Baum gehört?"],
	207: ["herz_rinnen", "Durstige Wurzel", 11.0, "ICH HABE\nDURST", "Lumi: Hier macht jemand den Mund auf und zu. Eine Wurzel! Ich glaube, sie hat Durst."],
	212: ["herz_klopfen", "Klopfender Knoten", 10.0, "POCH POCH\nPOCH", "Lumi: Leg mal das Ohr auf den Boden. Da klopft etwas, und es hüpft herum!"],
	217: ["herz_stuetzen", "Müde Wurzel", 11.0, "WER HILFT\nMIR HOCH?", "Lumi: Die Wurzel da drüben liegt ganz schlapp herum. Sie braucht etwas zum Anlehnen."],
	222: ["herz_turm", "Wurzelturm", 10.0, "OBEN IST\nES DUNKEL", "Lumi: So ein hoher Turm, und kein Licht brennt. Da stimmt doch etwas nicht."],
	6: ["spaet_schiff", "Schiff im Baum", 12.0, "WER PARKT\nDENN SO?", "Lumi: Da hängt ein Schiff in den Bäumen! Wer hat denn da falsch eingeparkt?"],
	8: ["spaet_rutsche", "Wilde Stammrutsche", 14.5, "HÖRST DU\nES RAUSCHEN?", "Lumi: Hinter den Bäumen rauscht Wasser, und es riecht nach frischem Holz. Was ist da nur?"],
	11: ["spaet_trude", "Schildkröte Trude", 5.0, "PSSST!\nLEISE SEIN", "Lumi: Hast du das gehört? Der Hügel da drüben hat geschnarcht!"],
	111: ["spaet_kuller", "Kullers Turm", 10.0, "KOPF WEG!\nHIER ROLLT WER", "Lumi: Da vorne steht ein Turm voller Rinnen, höher als die Bäume. Und oben ruft jemand: Achtung, ich komme!"],  # Runde 196
	12: ["spaet_kuckuck", "Große Kuckucksuhr", 8.5, "WER HAT AN DER\nUHR GEZOGEN?", "Lumi: Hörst du das Ticken? Mitten im Wald! Da oben wohnt ein riesiger Vogel."],
	16: ["spaet_geysir", "Geysirfloß", 12.0, "ACHTUNG!\nES FAUCHT", "Lumi: Autsch, ist das heiß hier! Da vorne schnauft der Boden, und ein Floß liegt darauf."],
	18: ["spaet_grotte", "Funkelgrotte", 13.5, "INNEN GEHT\nEIN LICHT AN", "Lumi: Da vorne glitzert ein ganzer Berg. Und er hat eine Tür!"],
	19: ["spaet_mondtheater", "Mondtheater", 12.5, "HEUTE ABEND\nIHR SELBST!", "Lumi: Hinter der Leinwand laufen riesige Schatten herum. Lass uns nachsehen, wer das ist!"],
	13: ["spaet_riese", "Schlafender Riese", 19.5, "BERG ODER\nBAUCH?", "Lumi: Der Berg da hinten hat Zehen! Ich schwöre dir, sie haben gerade gewackelt."],
	14: ["spaet_saege", "Ahornsägewerk", 13.0, "WAR HIER\nMAL WAS?", "Lumi: Unter dem Laub liegt etwas aus Metall. Es ist schon lange still hier."],
	17: ["spaet_baum", "Flüsterbaum", 9.5, "BITTE\nANKLOPFEN", "Lumi: Alles ist grau hier. Aber ein Baum flüstert. Ich höre ihn ganz leise!"],
	20: ["spaet_wal", "Holzwal", 12.5, "SCHAU MAL\nNACH OBEN", "Lumi: Da oben im Nebel schwimmt etwas. Etwas sehr, sehr Großes!"],
	23: ["spaet_inseln", "Schlafende Inseln", 14.0, "KOMM BEI\nNACHT WIEDER", "Lumi: Diese Hügel atmen! Ich glaube, sie warten auf die Nacht."],
	21: ["spaet_blume", "Große Knospe", 9.0, "HIER WÄCHST\nETWAS GROSSES", "Lumi: Riechst du das? Hier wächst eine Knospe, so groß wie ein Haus!"],
	22: ["spaet_kaefer", "Goldkäfer", 9.0, "PSST!\nHIER GRÄBT WER", "Lumi: Da liegt ein Haufen Holz, und darunter glänzt etwas. Es bewegt sich!"],
	123: ["spaet_schmiede", "Sternenschmiede", 8.0, "FEUER AUS?\nMACH ES AN!", "Lumi: Hier haben sie früher Sterne geschmiedet. Die Glut ist noch warm!"],
	24: ["spaet_orgel", "Kristallorgel", 9.0, "HÖR MAL\nGENAU HIN", "Lumi: Die Kristalle summen ein Lied. Aber ein paar Töne fehlen."],
	15: ["spaet_kalle", "Chamäleon Kalle", 11.5, "MAL MICH\nBUNT AN", "Lumi: Da vorne sitzt jemand auf dem Stamm. Oder ist das ein Blatt? Ein sehr großes Blatt mit Augen!"],  # Runde 204
	118: ["spaet_vogel", "Flattervogel Flori", 11.0, "HIER WIRD\nGERANNT", "Lumi: Spürst du den Wind? Da drüben sitzt ein Vogel aus Brettern, größer als eine Hütte!"],
	124: ["spaet_hannes", "Hampelmann Hannes", 9.5, "BITTE\nDARAN ZIEHEN", "Lumi: Da hinten hängt ein riesiger Mann am Seil und lacht. Komm, wir ziehen einmal!"],
	25: ["spaet_mega", "Lager am Mega-Baum", 34.0, "DAS LETZTE\nLAGER", "Lumi: Da ist er. Der Mega-Baum. Schlagt erst euer Lager auf, das wird ein langer Tag!"],
}
const NEU := [3, 5, 6, 111, 15, 118, 124]            # vv-mitte: weichen der Waldbahn aus, und die Wurzeln bleiben in alten Welten, wo sie waren
const EREIGNISSE := [21, 22, 123, 24, 25]  # Update 165: Schlüssel über 100 = zweiter Ort in Zone (Schlüssel - 100)
const EIGENE := {-1: "opa", -2: "nest", -3: "schleife"}   # Orte ohne eigene Nummer in DINGE
const HERZ_AB := 3               # megawelt186: vorher macht Lumi nicht auf die Wurzel in Zone 2 neugierig
const WALDWUNSCH := preload("res://waldwunsch.gd").PLAETZE
const SICHT := 170.0
const ABSTAND := 4.5          # Rand des Platzes bis zur Weg-Mitte
const ENTDECKT := 15.0        # x Holzwert der Zone

var main: Node
var d: Node                   # draussen.gd
var headless := DisplayServer.get_name() == "headless"
var dinge := {}               # Zone -> spaet_ding
var fund: Node                # Update 165: fundwerk.gd (Werkzeuge aus den Ereignissen)
var opa: Node                 # opaspur.gd (Opas Geheimnis)
var nest: Node                # affennest.gd (Zone 1: Affennest, Opas Stumpf, Schild am ersten Stumpf)
var schleife: Node            # schleife.gd (der Affe bringt den Stamm zurück)
var gaeste_dinge := {}        # vv-mitte: Nummer ab -10 abwärts -> mitfahrt.gd (Sachen im Camp, auf denen man sitzt)
var schilder := {}            # Zone -> Node3D
var _schild_orte := {}       # Zone -> schild_ort()
var spiegel: ArrayMesh        # das Schild mit dem Pfeil nach links
var _orte := {}
var _wald := {}
var _felder := {}             # 8-m-Feld -> [[Mitte, Radius]...]
var takt := 0.0
var stand_t := 0.0
var zone_alt := 0
var zone_t := 0.0
var gesagt := {}
var fahrt_z := 0              # der eigene Spieler fährt gerade mit diesem Ding


func _ready() -> void:
	process_priority = 5  # nach den Spielern: Sitz-Haltung
	for z in DINGE:
		var n: Node = load("res://%s.gd" % DINGE[z][0]).new()
		n.name = "Ding%d" % z
		n.main = main
		n.sp = self
		n.z = z
		add_child(n)
		dinge[z] = n
	for k in [["fund", "fundwerk"], ["opa", "opaspur"], ["nest", "affennest"], ["schleife", "schleife"]]:
		var n: Node = load("res://%s.gd" % k[1]).new()
		n.name = k[1].capitalize()
		n.main = main
		n.sp = self
		add_child(n)
		set(k[0], n)


## Zone zum Schlüssel
static func zn(z: int) -> int:
	return z % 100


## Host: ein Baum der Zone z ist gefallen (wunder.baum: Hacken, Domino, Käfer)
func baum(z: int) -> void:
	for k in EREIGNISSE:
		if zn(k) == z:
			dinge[k].baum()


## Ziel-Karte: ein Ereignis wartet gerade auf euch
func ziel() -> Dictionary:
	for k in EREIGNISSE:
		if zn(k) <= int(main.unlocked_zone):
			var e: Dictionary = dinge[k].ziel()
			if not e.is_empty():
				e["k"] = k
				return e
	return {}


# ---------------------------------------------------------------- Plätze

## {p: Mitte, ry: Drehung (vorne zum Weg), weg: Punkt auf dem Waldweg, k: Weg, seite, frei: Abstand zum Nächsten}
func ort(z: int) -> Dictionary:
	if not _orte.has(z):
		_orte[z] = _suche(z)
	return _orte[z]


## Nichts Festes in der Nähe: Laster, Tempel, Lichtung, Außenposten, Wächter, Laternen und die festen Orte aller Module
func _meiden(z: int) -> Array:
	var m := [[main.GEHEIM_POS, 14.0], [main.KOENIG_POS, 14.0], [preload("res://affendorf.gd").ORT, preload("res://affendorf.gd").RADIUS + 1.0], [main.mega_pos(), 40.0], [main.FAB_POS, main.FAB_HALF * 1.42 + 6.0], [main.HAIN_POS, main.HAIN_HALF * 1.45 + 7.0],
		[main.halle.POS, 32.0], [main.VULKAN_POS, main.VULKAN_R + 10.0], [main.MINE_POS, 14.0], [main.FLOSS_POS, 25.0], [main.lichtung_pos(z), 14.0], [d.posten.spot(z).pos, d.posten.FREI_R + 1.5]]
	for p in main._truck_spots(z):
		m.append([p, 10.0])
	for p in main.TEMPLES:
		m.append([p, 14.0])
	for w in range(maxi(3, z - 1), mini(main.MAX_ZONE, z + 1) + 1):
		m.append([main.waechter.waechter_pos(w), 15.0])
	for mo in [main.finale, main.tiere, main.freunde, main.geschichten, main.minen2, main.feste, main.waechter, main.wz2, main.totems]:
		m.append_array(mo.clear_spots())
	for pz in main.werkstatt.PUZ_ZONES:
		m.append([main.werkstatt.puz_pos(pz), 3.0])
	return m


func _suche(z: int, r := 0.0, meiden := []) -> Dictionary:
	if z == 25 and r <= 0.0:  # das Lager steht genau vor dem Mega-Baum, vorne ist Süden
		return {"p": main.mega_pos(), "ry": PI, "weg": main.mega_pos() + Vector3(13.0, 0, 34.0), "k": 0, "seite": 1.0, "frei": 5.0}
	if r <= 0.0:
		r = DINGE[z][2]
		meiden = _meiden(zn(z))
		if z > 200:  # megawelt186: die Wurzeln weichen allem aus, was es schon gab
			for k in DINGE:
				if k < 200 and not k in NEU and absi(zn(k) - zn(z)) <= 1:
					meiden.append([ort(k).p, float(DINGE[k][2]) + 4.0])
			for zz in [zn(z), zn(z) + 1]:
				if d.wald.tor.ART.has(zz):
					for t in main.TRAILS:
						meiden.append([d.wald.tor.ort(zz, t).origin, 10.0])
		elif z > 100:
			meiden.append([ort(zn(z)).p, float(DINGE[zn(z)][2]) + 6.0])
	var schiene := z > 200 or z in NEU
	var gleis := 3.0 if z > 300 else 1.0
	z = zn(z)
	var best := {}
	for rand_ in [4.0, 1.5]:  # Abstand zur Hecke am Zonenrand
		for dk in main.TRAILS:
			var k: int = (z * 3 + dk) % main.TRAILS
			for f in [0.5, 0.42, 0.58, 0.35, 0.65]:
				var q: float = lerpf(main.ZR[z - 1], main.ZR[z], f)
				var a: float = main.trail_angle(k, q)
				for i in 3:
					a = main.trail_angle(k, main._eucl_c(main._at_q(a, q)))
				var weg: Vector3 = main._at_q(a, q)
				var quer := Vector3(-sin(a), 0, cos(a))
				for seite in [1.0, -1.0]:
					var p: Vector3 = weg + quer * seite * (r + ABSTAND)
					var frei := 25.0
					for m in meiden:
						frei = minf(frei, main._flat(p).distance_to(main._flat(m[0])) - float(m[1]) - r)
					if not best.is_empty() and frei <= float(best.frei):
						continue  # vor der teuren Prüfung: besser wird er nicht mehr
					var ok := true
					for i in 12:
						var rp := p + Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0)) * r
						if main.zone_at(rp + (rp - p).normalized() * rand_) != z or main._on_trail(rp, 2.6):
							ok = false
							break
					if not ok or schiene and d.bahn.frei_halten(p, r + gleis):
						continue
					if best.is_empty() or frei > float(best.frei):
						var zu: Vector3 = -quer * seite
						best = {"p": p, "ry": atan2(-zu.x, -zu.z), "weg": weg, "k": k, "seite": seite, "frei": frei}
		if not best.is_empty() and float(best.frei) > 0.0:
			break
	return best


func _felder_bauen() -> void:
	for z in DINGE:
		var o := ort(z)
		if o.is_empty():
			continue
		var kreise := [[o.p, float(DINGE[z][2]) + (5.0 if z == 12 else 4.0 if z in [16, 19, 20, 23, 25] else 1.5)], [o.weg.lerp(o.p, 0.45), 2.6]]
		for i in 4:
			kreise.append([o.weg.lerp(o.p, 0.12 + 0.12 * i), 2.6])
		if z == 11:  # Trude ist breit: auf ihrem Spaziergang steht kein Stamm im Weg
			for i in range(0, int(dinge[z].ende()), 3):
				kreise.append([dinge[z].bei_m(i), 3.5])
		for c in kreise:
			_feld_dazu(c)
	for c in d.wald.kreise() + opa.kreise() + nest.kreise():  # Update 160: Eingänge und Ausgucke. Update 165: Opas Spuren
		_feld_dazu(c)
	for p in dinge[6].ziel_orte():  # vv-mitte: die Ziele der Kanone, sie weichen allem anderen aus
		_feld_dazu([p, dinge[6].ZIEL_R])
	var wo := wald_orte()
	for k in wo:
		_feld_dazu([wo[k].p, float(WALDWUNSCH[k][1]) + 1.5])
		for i in 5:
			_feld_dazu([wo[k].weg.lerp(wo[k].p, 0.12 + 0.11 * i), 2.6])


## vv-kauf: die großen Spaß-Wünsche ab Zone 15 (waldwunsch.gd), Name -> {p, ry, weg, frei ...}. Sie weichen allem aus, was es schon gab
func wald_orte() -> Dictionary:
	if _wald.is_empty():
		eigen_frei_halten(Vector3.ZERO)  # erst stehen alle anderen Plätze fest, das ruft einmal hierher zurück
	if not _wald.is_empty():
		return _wald
	var w := {}
	var fest: Array = d.wald.kreise() + opa.kreise() + nest.kreise() + d.ecken.kreise() + d.verborgen.kreise()
	for k in WALDWUNSCH:
		var zone: int = WALDWUNSCH[k][0]
		var meiden: Array = _meiden(zone) + fest
		for i in DINGE:
			if absi(zn(i) - zone) <= 1:
				meiden.append([ort(i).p, float(DINGE[i][2]) + 5.0])
				meiden.append([ort(i).weg, 4.0])
		for y in [zone, zone + 1]:
			if d.wald.tor.ART.has(y):
				for t in main.TRAILS:
					meiden.append([d.wald.tor.ort(y, t).origin, 10.0])
		for o in w.values():
			meiden.append([o.p, 20.0])
		var o := _suche(300 + zone, float(WALDWUNSCH[k][1]), meiden)
		if not o.is_empty():
			w[k] = o
	_wald = w
	return _wald


## Update 224: Holzburg und Riesen-Ei gibt es erst später, bis dahin war dort eine kahle Wiese. Jetzt wächst Gras wie ringsum
func wald_leer() -> Array:
	var w := wald_orte()
	var fk: Node = main.funktionen
	if fk == null:
		return []
	return ["burg", "riesenei"].filter(func(k): return w.has(k) and not fk.get(k).gekauft() and (k != "burg" or main.season < fk.wuensche.BURG_AB)).map(func(k): return w[k].p)


func _feld_dazu(c: Array) -> void:
	var n := ceili(c[1] / 8.0)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var key := Vector2i(floori(c[0].x / 8.0) + dx, floori(c[0].z / 8.0) + dz)
			if not _felder.has(key):
				_felder[key] = []
			_felder[key].append(c)


## dazu die geheimen Orte (ecken.gd) und die Waldbahn (bahn.gd): so weichen ihnen alle aus, die hier schon fragen
func frei_halten(p: Vector3, r := 0.0) -> bool:
	return eigen_frei_halten(p, r) or d.ecken.frei_halten(p, r) or d.bahn.frei_halten(p, r) or d.verborgen.frei_halten(p, r) or (d.blick != null and d.blick.frei_halten(p, r)) or KOPFHOEHLE.frei_halten(main, p, r)


## Hier wächst und steht nichts anderes (draussen.frei_halten: Bäume, Gras, Figuren, Hash-Orte). r = Platz des anderen
func eigen_frei_halten(p: Vector3, r := 0.0) -> bool:
	if _felder.is_empty():
		_felder_bauen()
	var k := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	var n := 0 if r <= 0.0 else ceili(r / 8.0)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for c in _felder.get(k + Vector2i(dx, dz), []):
				if Vector2(p.x - c[0].x, p.z - c[0].z).length() < float(c[1]) + r:
					return true
	return false


## [Mitte, Radius] aller Plätze (unterholz.gd)
func kreise() -> Array:
	return DINGE.keys().map(func(z): return [ort(z).p, float(DINGE[z][2]) + 0.5]) + d.wald.kreise() + opa.kreise() + nest.kreise() + d.ecken.kreise() + d.verborgen.kreise() + dinge[6].ziel_orte().map(func(p): return [p, dinge[6].ZIEL_R]) + wald_orte().keys().map(func(k): return [wald_orte()[k].p, float(WALDWUNSCH[k][1]) + 0.5]) + (d.blick.kreise() if d.blick else [])


## Besondere Bäume rücken aus dem Platz heraus (zonen.weg_vom_ort)
func weg_davon(p: Vector3, r: float) -> Vector3:
	for k in kreise() + d.bahn.nahe(p, r):
		var weg: Vector3 = main._flat(p - k[0])
		if weg.length() < k[1] + r:
			return k[0] + (weg.normalized() if weg.length() > 0.1 else Vector3.RIGHT) * (k[1] + r + 1.5)
	return p


# ---------------------------------------------------------------- Ablauf

func entdeckt(z: int) -> bool:
	return main.prog.get("spaet", {}).get("e", {}).has(str(z))


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	var host: bool = multiplayer.is_server()
	for z in dinge:
		if zn(z) <= int(main.unlocked_zone):
			dinge[z].uhr += delta
			dinge[z].lauf(delta)
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		if host:
			_entdecken()
			if main.season >= 2 and not main.prog.get("spaet", {}).has("wd"):  # Spielstand von vor Runde 207, mitten in einer Runde
				wenden()
				main.sync_prog.rpc(main.prog)
		_strom()
		_hinweis()
	if host:
		stand_t -= delta
		if stand_t <= 0.0:
			stand_t = 2.0
			for z in dinge:
				if zn(z) <= int(main.unlocked_zone):
					var s: Array = dinge[z].stand()
					if not s.is_empty():
						stand_rpc.rpc(z, s)
	if headless:
		return
	for z in dinge:
		if dinge[z].node:
			dinge[z].nah(delta)
			if z in EREIGNISSE:
				dinge[z].wd_zeigen(delta)


func _physics_process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	for z in dinge:
		if dinge[z].node:
			dinge[z].physik(delta)


## Host: wer zuerst davor steht, entdeckt es fürs Team
func _entdecken() -> void:
	for p in main.players_node.get_children():
		var z: int = main.zone_at(p.global_position)
		for k in [z + 200, z + 100]:  # was näher liegt
			if DINGE.has(k) and main._flat(p.global_position).distance_to(ort(k).p) <= float(DINGE[k][2]) + 5.0:
				z = k
				break
		if not DINGE.has(z) or zn(z) > int(main.unlocked_zone) or entdeckt(z) or main._flat(p.global_position).distance_to(ort(z).p) > float(DINGE[z][2]) + 5.0 or main.cave_of(p.global_position) >= 0:
			continue
		var s: Dictionary = dinge[z].daten()
		if not s.has("e"):
			s["e"] = {}
		s.e[str(z)] = 1
		main.funktionen.erfahrung.geben(p.peer_id, "fund")
		main.sync_prog.rpc(main.prog)
		var m: float = ENTDECKT * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
		main.money += m
		main._send_team(0, "%s hat etwas entdeckt: %s! +%s Geld" % [p.player_name, DINGE[z][1], main.fmt(m)])
		fx.rpc(z, "entdeckt", [])


func _strom() -> void:
	if headless or main.local_player == null:
		return
	var pp: Vector3 = main._flat(main.local_player.global_position)
	for z in dinge:
		var n: Node = dinge[z]
		var weit: float = minf(pp.distance_to(ort(z).p), pp.distance_to(main._flat(n.wo())))
		if n.node == null and zn(z) <= int(main.unlocked_zone) and weit < SICHT:
			errichten(z)
			return  # höchstens eins je Takt
		if n.node and (weit > SICHT + 40.0 or zn(z) > int(main.unlocked_zone)) and fahrt_z != z:
			abreissen(z)
	for z in dinge:
		if dinge[z].node:
			dinge[z].zeigen()
			for l in dinge[z].lichter:
				l.visible = main.is_night()


func errichten(z: int) -> void:
	var n: Node = dinge[z]
	n.node = Node3D.new()
	n.node.name = "Spaet%d" % z
	main.add_child(n.node)
	n.node.global_transform = n.xf()
	n.lichter = []
	n.bauen()
	n.zeigen()
	_schild(z)


func abreissen(z: int) -> void:
	dinge[z].node.queue_free()
	dinge[z].node = null
	dinge[z].lichter = []
	if schilder.has(z):
		schilder[z].queue_free()
		schilder.erase(z)


## Spiegelbild (links wird rechts). Mit scale.x = -1 schaut das Licht von innen auf das Holz und es wird fahl
static func _spiegeln(m: Mesh) -> ArrayMesh:
	var neu := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			var v: PackedVector3Array = a[k]
			for j in v.size():
				v[j].x = -v[j].x
			a[k] = v
		a[Mesh.ARRAY_TANGENT] = null
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		ix.reverse()
		a[Mesh.ARRAY_INDEX] = ix
		neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		neu.surface_set_material(i, m.surface_get_material(i))
	return neu


## Krummes Holz-Schild am Weg: der Pfeil zeigt zum Platz, lesbar aus beiden Richtungen
## [Platz, Richtung der Vorderseite, Richtung zum Ort]
func schild_ort(z: int) -> Array:
	if _schild_orte.has(z):
		return _schild_orte[z]
	var o := ort(z)
	var zu: Vector3 = main._flat(o.p - o.weg).normalized()
	var vor := zu.cross(Vector3.UP)  # den Weg entlang
	if vor.dot(main._flat(main.CENTER - o.weg)) < 0.0:
		vor = -vor  # die Vorderseite schaut Richtung Camp: von dort kommt man
	var s := -4.6 if z == 11 else 2.4  # Trude biegt Richtung Camp ab
	var da: Vector3 = o.weg + zu * 3.3 + vor * s
	for k in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6, 4.8]:  # Update 224: nicht mitten in einem Stamm
		if not stamm_da(o.weg + zu * 3.3 + vor * (s + k), 1.1):
			da = o.weg + zu * 3.3 + vor * (s + k)
			break
	_schild_orte[z] = [da, vor, zu]
	return _schild_orte[z]


## Steht oder stand hier ein Baum? Anders als main._tree_near ist egal, ob er gerade gefällt ist: er wächst nach
func stamm_da(p: Vector3, r: float) -> bool:
	var q := Vector2(p.x, p.z)
	var c := Vector2i((q / main.CHUNK).floor())
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in main.chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if q.distance_to(main.t_pos[i]) < r + main.tree_r(i):
					return true
	return false


## Update 224: vor und hinter jedem Schild wächst kein großes Blatt mehr über die Schrift (nur Unterholz, die Bäume bleiben, wie sie sind)
func schild_kreise() -> Array:
	var l := []
	for z in DINGE:
		if not ort(z).is_empty():
			var o := schild_ort(z)
			for k in [-3.6, -1.6, 1.6, 3.6]:
				l.append([o[0] + o[1] * k, 1.9])
	return l


func _schild(z: int) -> void:
	var o := schild_ort(z)
	var vor: Vector3 = o[1]
	var zu: Vector3 = o[2]
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = o[0]
	n.rotation.y = atan2(-vor.x, -vor.z)
	# zwei Bretter an einem Pfosten, sonst steht er mitten in der Schrift auf der Rückseite. Beide Pfeile zeigen zum Platz, eins davon ist das Spiegelbild
	var vorn: MeshInstance3D = dinge[z].teil("Schild", Vector3.ZERO, 0.0, n)
	var hinten: MeshInstance3D = dinge[z].teil("Schild", Vector3.ZERO, PI, n)
	if spiegel == null:
		spiegel = _spiegeln(vorn.mesh)
	(vorn if n.global_basis.x.dot(zu) < 0.0 else hinten).mesh = spiegel
	for s in [0, 1]:
		var l: Label3D = d.schild(DINGE[z][3], n, Vector3(0, 1.63, -0.225 if s == 0 else 0.225), 46, Color(0.26, 0.14, 0.06), PI if s == 0 else 0.0)
		l.line_spacing = -8.0
		l.double_sided = false
		l.set_meta("schrift_frei", true)  # dunkel auf hellem Holz: kein Papier davor, der Pfeil soll zu sehen sein
	var k := CylinderShape3D.new()
	k.radius = 0.16
	k.height = 2.4
	dinge[z].form(k, Vector3(0, 1.2, 0), n)
	schilder[z] = n


## Beim ersten Betreten der Zone macht Lumi neugierig
func _hinweis() -> void:
	if headless or main.local_player == null:
		return
	var pp: Vector3 = main.local_player.global_position
	var z: int = 0 if main.cave_of(pp) >= 0 else main.zone_at(pp)
	zone_t = zone_t + 0.5 if z == zone_alt else 0.0
	zone_alt = z
	if gesagt.has(z) and DINGE.has(z + 100) and zone_t > 60.0:
		z += 100
	if DINGE.has(zn(z) + 200) and int(main.unlocked_zone) >= HERZ_AB and zone_t > 25.0 and (not DINGE.has(z) or entdeckt(z)):  # megawelt186: erst wenn hier sonst nichts Neues wartet
		z = zn(z) + 200
	if zone_t < 7.0 or not DINGE.has(z) or gesagt.has(z) or entdeckt(z) or zn(z) > int(main.unlocked_zone):
		return
	gesagt[z] = true
	main.notify_local(tr(DINGE[z][4]))
	main.play_sfx("funkeln", null, -4.0)


## Für die Weltkarte: [Ort, Name, Zone, entdeckt]
func karte() -> Array:
	var a := []
	for z in DINGE:
		if zn(z) <= int(main.unlocked_zone):
			a.append([ort(z).p, DINGE[z][1], z, entdeckt(z)])
	return a


# ---------------------------------------------------------------- Netz

@rpc("any_peer", "call_local", "reliable")
func req(z: int, was: String, i: int) -> void:
	if not multiplayer.is_server() or not dinge.has(z) or zn(z) > int(main.unlocked_zone) or main._player(main._sender()) == null:
		return
	dinge[z].bitte(main._sender(), was, i)


@rpc("authority", "call_local", "reliable")
func fx(z: int, was: String, daten: Array) -> void:
	if was == "entdeckt":
		if not headless:
			main.show_banner("ENTDECKT: " + tr(DINGE[z][1]).to_upper(), "Auf der Weltkarte [M] ist der Ort jetzt eingezeichnet.")
			main.play_fanfare()
		return
	dinge[z].fx(was, daten)


@rpc("authority", "unreliable_ordered")
func stand_rpc(z: int, s: Array) -> void:
	dinge[z].setze(s)


## Host: kleine Belohnung, je Spieler höchstens so oft am Tag. false = heute gab es schon alles
func lohn(s: int, z: int, geld: float, item: String, n: int, am_tag: int, satz: String) -> bool:
	var fk: Node = main.funktionen
	var key := "spaet%d" % z
	if not fk.heute_frei(s, key, am_tag):
		return false
	fk.heute_plus(s, key)
	if item != "" and float(main.ITEMS[item].sell) > 500.0 and randf() > 0.15:  # jeden Camp-Tag eine Gabe: das Kostbare bleibt selten
		item = "harz"
	var m: float = geld * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
	main.money += m
	if item != "":
		main._give(s, item, n)
	main._send_team(0, "")
	main._tell(s, "%s  +%s Geld%s" % [satz, main.fmt(m), "" if item == "" else ", %d %s" % [n, main.sache(item, n)]])
	return true


# ---------------------------------------------------------------- Mitfahren (player.gd fragt fahrt_pos)

func _wer(z: int) -> Node:
	return gaeste_dinge[z] if gaeste_dinge.has(z) else get(EIGENE[z]) if EIGENE.has(z) else dinge.get(z)


func losfahren(z: int, sek: float) -> void:
	fahrt_z = z
	var p: Vector3 = _wer(z).fahrt(0.0)
	main._ride_start("spaet", p, p, sek, 0.0)


func fahrt_pos(t: float) -> Vector3:
	return _wer(fahrt_z).fahrt(t) if _wer(fahrt_z) else main.local_player.global_position


## Host, neue Runde: Ereignisse, die ihr schon ganz geschafft habt, gehen mit einer neuen Aufgabe wieder auf
func wenden() -> void:
	var wd := {}
	for k in EREIGNISSE:
		if dinge[k].fertig() and not dinge[k].wende().is_empty():
			wd[str(k)] = [0, dinge[k].wd_start()]
	main.prog.get_or_add("spaet", {})["wd"] = wd


## Alle, aus main.new_season: die späten Zonen sind wieder zu und rechnen nicht weiter. Wer auf Käfer oder Wal sitzt, hinge sonst dort fest
func neue_runde() -> void:
	if fahrt_z != 0:
		fahrt_z = 0
		main.local_player.ride_t = -1.0
	dinge[22].wieder_fx("w_ende", [{}])
	dinge[20].fx("zust", ["heim", dinge[20].bahn])


## main.ride_done
func fahrt_ende() -> void:
	var z := fahrt_z
	fahrt_z = 0
	if _wer(z):
		_wer(z).fahrt_ende()


## Beine nach vorn: sitzt im Boot oder auf dem Wal
func sitzen(p: Node3D) -> void:
	p.leg_l.rotation.x = 1.25
	p.leg_r.rotation.x = 1.25
	p.idle_t = 0.0  # sonst setzt er sich nach einer Weile noch einmal hin und steckt im Sitz
	p.idle_kind = ""
	p.model.position.y = p.sitz_y


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if fahrt_z != 0:
		var f: Array = _wer(fahrt_z).fahrt_target() if _wer(fahrt_z) else []
		return [] if f.is_empty() else ["c3", self, fahrt_z] + f
	for z in dinge:
		if dinge[z].node:
			var t: Array = dinge[z].target()
			if not t.is_empty():
				return ["c3", self, z] + t
	for k in EIGENE:
		var o: Array = get(EIGENE[k]).target()
		if not o.is_empty():
			return ["c3", self, k] + o
	return []


func prompt(t: Array) -> String:
	return _wer(t[2]).prompt(t.slice(3))


func use(t: Array) -> void:
	_wer(t[2]).use(t.slice(3))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var zone: int = main.unlocked_zone
	var geld: float = main.money
	var inv: Dictionary = main.inv.duplicate(true)
	main.unlocked_zone = main.MAX_ZONE
	main.prog["spaet"] = {}
	main.prog.erase("tag_limit")
	for z in DINGE:
		var o := ort(z)
		if o.is_empty() or float(o.frei) < 0.0:
			f.append("spaet platz %d %s" % [z, str(o)])
			continue
		var r: float = DINGE[z][2]
		if main.zone_at(o.p) != zn(z) or z != 25 and main._on_trail(o.p, r + 2.0):
			f.append("spaet lage %d" % z)
		for i in main.t_pos.size():  # kein Baum darf hineinragen
			if main.t_pos[i].distance_to(Vector2(o.p.x, o.p.z)) < r + 0.9:
				f.append("spaet baum in %d" % z)
				break
		var k0 := Vector2i(floori(o.p.x / 40.0), floori(o.p.z / 40.0))
		for dx in range(-1, 2):  # Landmarken weichen aus
			for dz in range(-1, 2):
				var s: Array = main.zonen.site(k0 + Vector2i(dx, dz))
				for c in (s[3] if not s.is_empty() else []):
					if o.p.distance_to(c[0]) < r + float(c[1]):
						f.append("spaet landmarke in %d" % z)
		if o.p.distance_to(main._flat(main.funktionen.zonenleute.ort(zn(z)).p)) < r + 1.0:
			f.append("spaet figur in %d" % z)
		if main.icon_tex("sz_%d" % z) == null:
			f.append("spaet bild %d" % z)
		errichten(z)
		if dinge[z].node.get_child_count() < 2:
			f.append("spaet bau %d" % z)
		f.append_array(dinge[z].selbsttest())
		abreissen(z)
	f.append_array(fund.selbsttest())
	f.append_array(opa.selbsttest())
	f.append_array(nest.selbsttest())
	f.append_array(schleife.selbsttest())
	var a := lohn(1, 8, 1.0, "harz", 1, 99, "Test")
	main.prog.erase("tag_limit")
	if not a or not lohn(1, 14, 1.0, "", 0, 1, "Test") or lohn(1, 14, 1.0, "", 0, 1, "Test"):
		f.append("spaet lohn")
	if karte().size() != DINGE.size() or karte()[0][3]:
		f.append("spaet karte")
	main.unlocked_zone = zone
	main.money = geld
	main.inv = inv
	var zeile := []
	for z in DINGE:
		zeile.append("z%d frei %.1f" % [z, ort(z).get("frei", -99.0)])
	print("SPAETZONEN ", ", ".join(zeile), " Fehler: ", f)
	return f


## --spaet: Kontrollbilder spaet_1 bis spaet_6 (dazu _n = nachts, weitere Blicke je Ding)
func posen() -> void:
	var i := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--letzte"):
			main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}  # sonst läuft ein Kapitel-Film ins Bild
			# nur die neuen: --letzte oder --letzte=25
			for z in (DINGE.keys() if "=" in a else EREIGNISSE):
				if not "=" in a or str(z) in a.get_slice("=", 1).split(","):
					for b in dinge[z].bilder():
						main.shot_posen.append(["letzte_%d%s" % [z, b[0]], _bild.bind(z, b)])
			main.shot_posen.append(["letzte_schild_hinten", func():
				main.unlocked_zone = 25
				if not schilder.has(21):
					errichten(21)
				var s: Node3D = schilder[21]
				main.day_time = 0.45
				main._pose(s.global_transform * Vector3(0.6, 0, 3.2), s.global_position, 0.0)])
			main.shot_posen.append(["letzte_wunder", main.funktionen.wunder._bild_land.bind(18, false)])
			main.shot_posen.append(["letzte_ruf", func():
				main.won = true  # die große Sieg-Schrift darf hier nicht mehr stehen
				main.meld.set_process(true)
				main.ui_root.visible = true
				dinge[21].fx("bereit", [0])
				await get_tree().create_timer(1.2).timeout])
			return
	for z in DINGE:
		i += 1
		var ding: Node = dinge[z]
		for b in ding.bilder():
			main.shot_posen.append(["spaet_%d%s" % [i, b[0]], _bild.bind(z, b)])
	main.shot_posen.append(["spaet_karte", func():
		main.prog["spaet"] = {"e": {"8": 1, "14": 1, "20": 1}}
		main.unlocked_zone = 25
		main.karte.zeigen(true)
		main.karte.zoom = 1.0
		main.karte.blatt.queue_redraw()
		await get_tree().create_timer(3.0).timeout
		main.karte.blatt.queue_redraw()])


## b: [Name-Zusatz, Tageszeit, Kamera (lokal), Ziel (lokal), Neigung, vorher tun]
func _bild(z: int, b: Array) -> void:
	main.unlocked_zone = 25
	main.local_player.ride_t = -1.0
	fahrt_z = 0
	main.day_time = b[1]
	main.world_event = ""
	d.klima.force = "trocken"
	main.open_overlay("")
	var n: Node = dinge[z]
	main._pose(n.welt(b[2]), n.welt(b[3]), b[4])
	main.zonen.sofort(n.mitte())
	if n.node == null:
		errichten(z)
	if b.size() > 5:
		await b[5].call()
	main.meld.set_process(false)  # keine Meldung im Bild
	if main.meld.karte:
		main.meld.karte.visible = false
	for k in 12:
		main.zonen.zone_jetzt = zn(z)
		main.zonen.w = 0.0
		main.zonen.licht_ziel(10.0)
		main.welt2.deep = smoothstep(16.0, 23.0, float(zn(z)))
		await get_tree().process_frame
	if b.size() <= 6:  # sonst hat der Schritt davor die Kamera schon hingestellt
		main._pose(n.welt(b[2]), n.welt(b[3]), b[4])
	for l in n.lichter:
		l.visible = main.is_night()
	if b[0] == "":
		_check(z)
	var alle := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	n.node.visible = false
	for k in 2:
		await get_tree().process_frame
	print("SPAETBILD z%d%s zeichnen=%d davon eigen=%d" % [z, b[0], alle, alle - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	n.node.visible = true


## Bilder-Lauf: steckt etwas Fremdes im Platz?
func _check(z: int) -> void:
	var n: Node = dinge[z]
	for t in main.stationen._treffer(n.node, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-0.8, 0, -0.8) * float(DINGE[z][2]) + Vector3(0, 0.3, 0), Vector3(1.6, 0, 1.6) * float(DINGE[z][2]) + Vector3(0, 4.0, 0))):
		print("SPAETCHECK z%d %s %s" % [z, t.get_path(), n.hier(t.global_position)])


## Kommt man die Treppe wirklich hoch? Strahlen von oben auf den Weg, größter Sprung in m
func treppe(z: int, r: float, h: float, w0: float, dreh: float, m := Vector3.ZERO) -> void:
	await get_tree().physics_frame
	var alt := 0.0
	var spr := 0.0
	for i in 60:
		var t := (i + 0.5) / 60.0
		var p: Vector3 = dinge[z].welt(m + dinge[z].P(w0 + dreh * t, r, h * t + 1.2))
		var q := PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 4.0, 0), 1)
		q.hit_from_inside = false
		var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
		var y: float = hit.position.y if hit else -9.0
		spr = maxf(spr, absf(y - alt))
		alt = y
	print("SPAETTREPPE z%d oben %.2f größter Sprung %.2f %s" % [z, alt, spr, "gut" if spr < 0.45 and absf(alt - h) < 0.5 else "SCHLECHT"])
