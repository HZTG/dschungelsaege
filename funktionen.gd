extends Node
## Update 125 Funktions-Check: kleine Funktionen groß ausgebaut, jede als eigener Ort im Camp.
## - museum.gd    Museum: Vitrinen mit gespendeten Fundstücken, seltene Hölzer, Lücken, Besucher, Bonus je Sammlung
## - taverne.gd   Taverne & Dorf: Wirt, Getränke mit langen Boni, Gäste (abends voll), Musik, Dorf-Aufträge
## - garten.gd    Gärtnerei (Beete, Pflanzen wachsen sichtbar) und Baumhaus (Aussicht, Fernrohr, Hängematte)
## - kapistall.gd Kapi-Stall: Kapibara kaufen, füttern, Stall in 4 Stufen ausbauen
## - fotos.gd     Foto-Kamera [P] in Ich-Sicht, Motive, Foto-Wand mit echten Bildern
## - Neue Orte (ort7.gd): badehaus, wetterhaus, papier (Mühle + Kartograf), zeitung, harzkueche, leuchtturm, ruhm,
##   dazu polaroid.gd (Foto-Wand als Polaroid-Leine). Sie öffnen nach und nach mit den Zonen.
## - natur.gd     Update 132: Bonsai-Bank, Blätter-Album, Morgenrot-Bäume, Blumenwiesen
## - zonenleute.gd Update 132: je Zone jemand mit einer kleinen Geschichte
## Spaß-Ecke: wetterwette.gd, brunnen.gd (Wunschbrunnen mit Walzen), duell.gd (Holzfäller-Duell), flohmarkt.gd (Affen-Flohmarkt),
## musikanten.gd (einer pro Zone, Liederbuch), messen.gd (Stamm messen, Rekord-Tafel)
## Diese Datei verteilt nur: Ziel/Prompt/Benutzen, Boni, Selbsttest, Posen, Check. Gemeinsame Bau-Helfer stehen hier.

var main: Node
var headless := DisplayServer.get_name() == "headless"
var museum: Node
var taverne: Node
var garten: Node
var kapistall: Node
var lagerhaus: Node
var fuhrpark: Node
var fotos: Node
var badehaus: Node
var wetterhaus: Node
var papier: Node
var zeitung: Node
var harzkueche: Node
var leuchtturm: Node
var ruhm: Node
var wunder: Node             # Update 145: Wunder der Zonen 14 bis 25, Wunder-Garten
var polaroid: Node
var mitspieler: Node         # Update 159: Bilder-Wand und Hütten der Freunde
var momente: Node      # Update 162: Bilder der besten Momente
var spassrekorde: Node # Update 198: Rekorde der zwölf großen Spaß-Dinge
var lustig: Node       # Quatsch-Medaillen
var kapitel: Node      # fünf Kapitel, Entscheidungen, Ruhm
var rueckkehr: Node    # Ziel für heute, Was war zuletzt, 100 Prozent
var aufgaben: Node     # Fenster Aufgaben: alles, was gerade zu tun ist
var gerede: Node       # Leute reden über dich
var antwort: Node      # Runde 219: du antwortest selbst, und sie merken es sich
var aufstellen: Node   # Möbel aus dem Rucksack im Camp aufstellen
var sammelbuch: Node   # Sammelbuch im Rucksack-Fenster
var gepaeck: Node      # Rucksack-Fenster, Suche, Merkzettel
var erklaer: Node      # [Alt] und zeigen
var ort_auf: Node            # welcher neue Ort gerade sein Fenster zeigt (Overlay "ort7")
var orte_alle := "--orte7" in OS.get_cmdline_user_args()  # Prüfung: alle neuen Orte sofort da
var natur: Node       # Update 132: Bonsai, Blätter-Album, Morgenrot, Blumenwiesen (natur.gd)
var zonenleute: Node  # Update 132: 25 Zonen-Geschichten
var wetterwette: Node
var brunnen: Node
var duell: Node
var flohmarkt: Node
var musikanten: Node
var messen: Node
var tiefe: Node             # Update 163: die Kammern unter der Mine (tiefe.gd)
var opaaxt: Node            # Update 163: Opas Axt in fünf Stufen, Übungsstamm (opaaxt.gd)
var gitarre: Node           # Update 149: eigene Gitarre der Spieler
var campmusik: Node         # Update 159: Instrumente, eigene Lieder, Tänzer, Frosch-Chor
var campfest: Node          # Update 159: Feste nach großen Schritten
var gasthuette: Node
var campleute: Node         # Update 159: Opas Abend, Gast am Feuer, feiner Herr, Klatsch-Brett, Briefe
var sprechblasen: Node      # was Figuren sagen (sprechblasen.gd)
var camptiere: Node         # Update 159: Wach-Gans, Tapir, Schildkröte
var campjahr: Node          # Update 159: Jahreszeiten, Opas Garten, Lieblings-Stuhl
var affendorf: Node         # Update 163: Affen-Dorf, Theater, Affen im Wald, Waschbär, Tierbuch
var affentheater: Node
var affenbande: Node
var waschbaer: Node
var tierbuch: Node
var wegvogel: Node          # Wegweiser: Pfeile am Boden und Rauch am Ziel, statt "877 m südwestlich"
var campmitte: Node         # Update 159: Ableger, Such-Pfahl, Camp-Farben, Vorher und heute
var bandheld: Node           # Update 184: mit der Band auf der Notenbahn spielen
var waldtanz: Node          # Update 170 Band: Bäume wippen, wenn richtig gut gespielt wird
var konzert: Node           # einmal im Kapitel vor vollem Platz
var bandsuche: Node         # drei Musiker im Wald überreden
var spaetfenster: Node      # Update 180: Fenster der späten Orte
var klangholz: Node         # Instrumente aus eigenem Holz
var wanderstempel: Node    # Update 198: zurück zu gefundenen geheimen Orten
var trudeband: Node        # Update 198: Schildkröte Trude trägt der Band die schweren Sachen
var konzertschau: Node     # Update 198: jedes Konzert ist anders, Vorgruppe aus dem Wald
var waldlieder: Node       # Update 198: Lieder aus dem Wald für die Band
var bandbuch: Node         # Runde 207: Band-Buch mit allen Liedern, Sternen und Schmuck
var bandkampf: Node      # Runde 215: zusammen oder gegeneinander, das Publikum entscheidet
var autogramm: Node      # Runde 215: nach dem Konzert Pfoten stempeln
var viersaiten: Node     # Runde 215: vier Saiten zum Spielen, auch im Wald
var inselkonzert: Node   # Runde 215: sieben Laternen, dann kommt die ganze Insel zum Konzert
var vogelband: Node      # Runde 215: die Goldschnäbel, eine eingebildete Vogelband im Wald
var strassenmusik: Node  # Runde 215: im Wald spielen, wer vorbeikommt, bleibt stehen
var goldplatten: Node    # Runde 215: Goldene Schallplatten im eigenen Haus
var banddschungel: Node    # Runde 210: zwölf scheue Tiere hören am Rand vom Konzertsaal zu
var bandkleid: Node         # Runde 216: Bühnenkleidung für Spieler und Band
var bandmehr: Node          # Runde 216: Singende Säge, Dirigent, Konzert im Regen, Frage und Antwort
var bandhaare: Node         # Runde 219: Haare schütteln im Takt
var bandname: Node          # Runde 219: ein eigener Name für die Band
var bandzugabe: Node        # Runde 219: ungeplante Zugabe im Dunkeln
var bandnieten: Node        # Runde 219: Ketten, Nieten, Mähne und Schminke
var bandzettel: Node        # Runde 219: Liedwünsche auf Zetteln
var bandaxt: Node           # Runde 219: Axt-Solo
var bandsprung: Node        # Runde 219: Sprung ins Publikum
var bandduell: Node         # Runde 219: Duell gegen die Goldschnäbel, nasse Socken und goldene Federn
var bandgross: Node         # Runde 219: "Eine größere Bühne", das nächste gemeinsame Sparziel
var bandmanager: Node       # Runde 219: der schmierige Manager und seine Verträge
var bandpogo: Node          # Runde 219: das Publikum im Saal: Pogo an harten Stellen, es rastet aus
var bandshow: Node          # Runde 216: Schlusswirbel, trommelnde Affen, Licht im Takt, Feuerwerk, der Waldriese
var bandwahl: Node         # Runde 207: Noch einmal, Aussuchen oder Überraschung nach jedem Lied
var buehne: Node           # Update 198: die Bühne wächst mit den Band-Sternen
var bandhut: Node          # Runde 204: Trinkgeld fürs Mitspielen
var tanzboden: Node        # Update 206: Tanzboden und Glitzerkugel vor der Bühne
var wunschabend: Node      # Runde 204: Gäste wünschen sich Lieder und beschenken die Bühne
var bandtour: Node          # der Bandwagen fährt zu den Rastlagern
var karaoke: Node           # Update 169 Spaß zusammen (Grundlage spassort.gd)
var bowling: Node
var teamtag: Node
var auftrag: Node
var tauziehen: Node
var fotowett: Node          # Update 168 Spaß zusammen, Teil 2
var flagge: Node
var kuerbisball: Node
var rodeln: Node            # auf der Winterinsel
var schneeball: Node
var witzbaum: Node          # Update 168 Einfälle (Grundlage einfallort.gd)
var spiegelteich: Node
var fern_mammut: Node          # Runde 210: neue Orte im Wald (fernort.gd)
var fern_popcorn: Node
var fern_pilz: Node
var fern_schafe: Node
var fern_kranich: Node
var flasche: Node
var drachen: Node
var schwein: Node
var ruhebank: Node
var pech: Node
var waldzufall: Node
var mond: Node
var abendfeuer: Node
var notizbuch: Node         # Update 172: Opas Notizbuch, [J]
var team: Node              # Update 161: Freundes-Platz, Streiche, Rückblick, Helfer-Wünsche
var tierfutter: Node         # Update 181: füttern, Struppis Karre, Kunststücke, Babys
var tierhof: Node            # Update 170: Eier ausbrüten, Tierweide, Reittiere
var bienen: Node             # Update 170: Bienenwiese
var riesenkunst: Node
var laden: Node
var festwiese: Node
var rivale: Node
var kasduell: Node           # Update 179: Kasimirs Herausforderung
var tierlehre: Node
var biber: Node
var seefische: Node          # Update 179: Fische vom Bibersee, Fisch-Regal
var rathaus: Node
var bretter: Node            # Update 179: Bauplätze für Bänke, Laternen und mehr aus Brettern
var zucht: Node              # Update 170: Zuchtgarten
var einrichten: Node         # Update 182: Möbel frei stellen (haus.gd)
var hausgast: Node           # Update 182: Besuch aus dem Camp
var dackel: Node             # Runde 215: Detektei Wurst
var hochzeit: Node           # Runde 215: Traubogen
var stubenwerk: Node         # Runde 215: was im Haus wächst, arbeitet und klopft
var sockenland: Node         # Runde 215: die Welt hinter dem Schrank
var hausbesuch: Node         # Update 182: Klingel, Tür und Sitzplätze im Haus
var rueckspulen: Node       # Update 168: am Kapitel-Pfahl zusehen, wie das Camp gewachsen ist
var erfahrung: Node         # Update 199: ein bisschen Erfahrung auch für Lieder, Fische, Hilfe und Entdeckungen
var andenken: Node          # Update 196: Globus, Opas Fotos und die Feste für volle Sammlungen
var entdeckerwand: Node      # Runde 196: was schon gefunden ist und was noch fehlt
var radiospur: Node          # Runde 196: Radio Wald schickt an alte Orte zurück
var inseldorf: Node          # Runde 196: Bewohner und begehbare Häuser im Dschungel-Dorf
var campbesuch: Node         # Runde 196: Leute aus den Zonen schauen im Camp vorbei
# Update 213: das Camp lebt
var campkatze: Node
var huhnchef: Node
var vogelscheuche: Node
var rudi: Node
var erfinder215: Node
var pizza: Node
var eisdiele: Node
var quatschplatz: Node   # Runde 219
var waschhaus: Node         # Update 217: Ronnys Bude, Anziehen, Waschsalon
var waschbande: Node        # seine Familie, Geburtstag
var waschtour: Node         # was Ronny unterwegs anstellt
var waschraub: Node         # der große Keks-Raub
var axtmalplatz: Node
var riesen217: Node
var chamaeleon: Node
var flohzirkus: Node
var konzertplakat: Node
var nachtwaechter: Node
var sondertag: Node
var schmuckplatz: Node   # Runde 215
var campwurf: Node
var dorffest: Node
var bettbaum: Node
var statue: Node
var kopfhoehle: Node        # Update 218: die Kopfüber-Höhle (kopfhoehle.gd, hoehle_drin.gd)
var fundbuero: Node
var marotten: Node
var campstreit: Node
var schattentheater: Node
var tagesding: Node         # jeden Spieltag eine kleine Überraschung im Camp
var waldradio: Node         # Affe Kasimir erzählt, was ihr heute falsch gemacht habt
var zeitkapsel: Node        # Sache und Zettel vergraben, nach zehn Spieltagen wieder ausgraben
# Update 216 "Tiere und Freunde" (Grundlage tier216.gd)
var wildtiere: Node
var affenwurf: Node
var wackelturm: Node
var tukanpost: Node
var schnecken: Node
var otterbach: Node
var zweisaege: Node
var fotoraetsel: Node
var kapimehr: Node
var affenstreich: Node
var mieter: Node               # Runde 217: der Affe, dessen Wohnung du gefällt hast
var tierstimme: Node        # Runde 215: Tieren Namen geben und etwas vorsprechen
var zeigen: Node            # zeigen und kurze Sprüche für alle
var wippe: Node             # vv-mitte: große Wünsche im Camp (mitfahrt.gd)
var karussell: Node
var klausi: Node
var elefant: Node
var feld: Node              # Runde 215: ein Spiel nimmt sich die ganze Steuerung
var wintertal: Node         # Runde 217: hinter dem Kühlschrank im Wald liegt immer Schnee, die Spiele dort: winterspiel.gd
var eis: Node
var eisangeln: Node
var schneemann: Node
var dackelschlitten: Node
var iglu: Node
var bobfahrt: Node
var eishockey: Node
var kurbad: Node            # Runde 219: hinter dem Koffer im Wald liegt der Kurort Bad Schnarch, die Spiele dort: kurspiel.gd
var nilpferd: Node
var faulrennen: Node
var besserwisser: Node
var turnstunde: Node
var kissenkampf: Node
var handtuch: Node
var platscher: Node
var kullertal: Node         # Runde 215: Festplatz am Kullerberg, die Spiele dort: talspiel.gd
var limbo: Node
var stillepost: Node
var postschild: Node
var saegemalen: Node
var kostuem: Node
var seifenkiste: Node
var yeti: Node
var ufo: Node
var kugelbahn: Node          # Update 199: Gebäude für die späten Zonen (spaetbau.gd)
var wolkenmaschine: Node
var nussknacker: Node
var seifenblasen: Node
var spiegelhaus: Node
var minicamp: Node
var spieluhr: Node
var krabbe: Node            # vv-kauf: große Wünsche draußen in den Zonen 15 bis 25 (waldwunsch.gd)
var blechdrache: Node
var schaukelstuhl: Node
var kettenflieger: Node
var sumo: Node
var riesenrad: Node
var sternrakete: Node
var holzriese: Node
var burg: Node              # Runde 204: das große Sparziel ab Runde 2
var wuensche: Node          # vv-mitte: Sachen nur zum Spaß für viel Geld
var pakete: Node            # Geschenk einpacken und einem Freund vor die Hütte stellen
var ringnacht: Node            # Update 214
var waldplatz := preload("res://waldplatz.gd").new()  # Update 214: Plätze für kleine Sachen im Wald
var wegdinge: Node            # Update 214
var sternaffe: Node            # Update 214
var letzter: Node            # Update 214
var hackwunder: Node            # Update 214
var zerhau: Node            # Update 214
var verstecke: Node            # Update 214
var fern_streit: Node            # Update 214
var fern_netz: Node            # Update 214
var fern_schlange: Node         # Runde 215 Tiere
var fern_kroko: Node
var fern_ameisenbaer: Node
var fern_axtbaum: Node          # Runde 216
var fern_zeit: Node
var fern_karla: Node
var fern_skelett: Node
var knochen: Node
var riesentraum: Node
var riesenei: Node
var sternbilder: Node
var abenteuer: Node
var fern_maschine: Node
var affenteam: Node
var affenurlaub: Node
var emma: Node
var wummbo: Node
var fern_domino: Node            # Update 214
var fern_tilda: Node            # Update 214
var stiefel: Node            # Update 214
var riesenspecht: Node            # Update 214
var glutaxt: Node            # Update 216
var stumpf: Node            # Update 216
var waldregie: Node            # Update 216
var tagesbaum: Node            # Update 216
var wanderer: Node            # Update 216
var fern_telefon: Node            # Update 216
var fern_maulwurf: Node            # Update 216
var fern_windrad: Node            # Update 216
var fern_pilzlift: Node            # Update 216
var fern_treibsand: Node            # Update 216
var fern_hecken: Node            # Update 216
var fern_brief: Node            # Update 216
var fern_klettern: Node            # Update 216
var fern_klettern9: Node            # Update 216
var fern_klettern13: Node            # Update 216
var fern_froesche: Node            # Update 216
var fern_krimi: Node            # Update 216
var fern_loch: Node            # Update 216
var fern_loch10: Node            # Update 216
var fern_loch13: Node            # Update 216
var stempelheft: Node            # Update 216
var schatzkarte: Node            # Update 216
var gaertner: Node            # Update 216
var lichtung216: Node            # Update 216
var tagwahl: Node            # Runde 217 Mit Freunden (Grundlage freunde217.gd): Abreißkalender
var macher: Node             # der Baum mit der Ritzung
var zumfreund: Node          # hin(peer): der Maulwurf-Tunnel zum Freund
var schlafplatz: Node        # Hängematten, die Nacht verschlafen
var faulpelz: Node           # wer nur herumsteht
var wochenende: Node         # das Fest am Samstag und Sonntag
var nachtglut: Node            # Runde 217 Nacht
var nachtregie: Node            # Runde 217 Nacht
var schlafwandler: Node            # Runde 217 Nacht
var gespenst: Node            # Runde 217 Nacht
var polarlicht: Node            # Runde 217 Nacht
var nachtparty: Node            # Runde 217 Nacht
var mondleiter: Node            # Runde 217 Nacht
var knopf: Node              # Runde 219 Verrückt (Grundlage verr219.gd): der rote Knopf im Wald
var redetag: Node            # Alles-redet-Tag
var erzaehler: Node  # Runde 219: Erzähler-Tag
var verkehrt: Node  # Runde 219: Verkehrter Tag
var kopierer: Node  # Runde 219: der Kopierer in Zone 3
var sofa: Node  # Runde 219: das fahrende Sofa in Zone 3
var module: Array = []
var orte: Array = []         # Knoten der neuen Orte (main._blick_besitzer findet darüber: Fadenkreuz auf dem Ort)
var _mats := {}

const BUFF_NAME := {"punsch": "Kokos-Punsch", "limo": "Bananen-Limo", "spezial": "Wirts-Spezial", "baumhaus": "Ausgeschlafen im Baumhaus", "kapisatt": "Kapi ist satt",
	"sauber": "Blitzsauber", "zeitung": "Gut informiert", "griff": "Kleber-Griff", "bonbon": "Harz-Bonbon", "fackel": "Harz-Fackel", "ruhm": "Berühmt", "ohrwurm": "Ohrwurm", "zusammen": "Zusammen stark", "handschlag": "Handschlag", "ehe": "Verheiratet", "torte215": "Hochzeitstorte", "hopser": "Hüpf-Brause", "leucht": "Glüh-Limo"}
const BUFF_ICON := {"punsch": "item_kokos", "limo": "item_banane", "spezial": "pc_taverne", "baumhaus": "wk_haengematte", "kapisatt": "st_kapi",
	"sauber": "st_teich", "zeitung": "item_seite", "griff": "t_krit", "bonbon": "item_banane", "fackel": "pc_laterne", "ruhm": "st_trophaeen", "ohrwurm": "radio", "zusammen": "helfer3", "handschlag": "f_wappen", "ehe": "ein_hochzeitsbild", "torte215": "item_banane", "hopser": "item_stiefel", "leucht": "fund_laterne"}
const BUFF_DMG := {"punsch": 1.12, "spezial": 1.1, "baumhaus": 1.1, "zeitung": 1.05, "griff": 1.08, "ruhm": 1.08, "zusammen": 1.04}
const BUFF_TEMPO := {"limo": 1.12, "spezial": 1.1, "sauber": 1.1, "bonbon": 1.1, "ohrwurm": 1.05,
"handschlag": 1.03, "ehe": 1.05, "torte215": 1.06}
const NEU216 := ["nachtglut", "nachtregie", "lichtung216", "gaertner", "schatzkarte", "stempelheft", "fern_loch13", "fern_loch10", "fern_loch", "fern_krimi", "fern_froesche", "fern_klettern13", "fern_klettern9", "fern_klettern", "fern_brief", "fern_hecken", "fern_treibsand", "fern_pilzlift", "fern_windrad", "fern_maulwurf", "fern_telefon", "wanderer", "tagesbaum", "waldregie", "glutaxt", "stumpf"]  # Update 216 "Mehr zu entdecken" (wald_pruef.gd)
const SPASS := ["bandpogo", "bandhaare", "bandname", "bandzugabe", "bandnieten", "bandzettel", "bandaxt", "bandsprung", "bandgross", "bandmanager", "bandduell", "bandshow", "bandmehr", "bandkleid", "kurbad", "wintertal", "kullertal", "yeti", "postschild", "affenurlaub", "hochzeit", "dackel", "fern_loch13", "fern_loch10", "fern_loch", "fern_krimi", "fern_froesche", "fern_klettern13", "fern_klettern9", "fern_klettern", "fern_brief", "fern_hecken", "fern_treibsand", "fern_pilzlift", "fern_windrad", "fern_maulwurf", "goldplatten",
"bandkampf", "autogramm", "viersaiten", "strassenmusik", "vogelband", "inselkonzert", "wildtiere", "affenwurf", "wackelturm", "tukanpost", "schnecken", "otterbach", "zweisaege", "fotoraetsel", "kapimehr", "affenstreich", "zeigen", "wetterwette", "brunnen", "duell", "flohmarkt", "musikanten", "messen", "gitarre", "team", "kapitel", "momente", "lustig", "rueckkehr", "aufgaben", "gepaeck", "sammelbuch", "gerede", "rueckspulen", "andenken", "entdeckerwand", "tagesding", "waldradio", "zeitkapsel", "pakete", "karaoke", "bowling", "teamtag", "auftrag", "tauziehen", "fotowett", "flagge", "kuerbisball", "rodeln", "schneeball", "waldtanz", "konzert", "bandsuche", "klangholz", "bandtour", "wanderstempel", "waldlieder", "konzertschau", "trudeband", "buehne", "bandhut", "tanzboden", "wunschabend", "bandwahl", "bandbuch","banddschungel",
	"witzbaum", "spiegelteich", "flasche", "drachen", "ruhebank", "fern_mammut", "fern_popcorn", "fern_pilz", "fern_schafe", "fern_kranich", "fern_tilda", "fern_domino", "fern_netz", "fern_telefon", "fern_streit", "fern_schlange", "fern_kroko", "fern_ameisenbaer", "fern_maschine", "fern_axtbaum", "fern_zeit", "fern_karla", "fern_skelett", "knochen", "riesentraum", "riesenei", "sternbilder", "abenteuer"]
const EINFALL := ["knopf", "sofa", "kopierer", "verkehrt", "erzaehler", "redetag", "antwort", "mieter", "tagwahl", "macher", "zumfreund", "schlafplatz", "faulpelz", "wochenende", "eis", "eisangeln", "schneemann", "dackelschlitten", "iglu", "bobfahrt", "eishockey", "nachtglut", "nachtregie", "schlafwandler", "gespenst", "polarlicht", "nachtparty", "mondleiter", "nilpferd", "faulrennen", "besserwisser", "turnstunde", "kissenkampf", "handtuch", "platscher", "limbo", "stillepost", "saegemalen", "kostuem", "seifenkiste", "ufo", "stubenwerk", "sockenland", "affenteam", "tierstimme", "emma", "wummbo", "lichtung216", "gaertner", "schatzkarte", "stempelheft", "wanderer", "tagesbaum", "kopfhoehle", "einrichten", "hausbesuch", "hausgast", "schwein", "pech", "waldzufall", "mond", "abendfeuer", "notizbuch", "inseldorf", "campbesuch", "radiospur", "ringnacht", "wegdinge", "sternaffe", "letzter", "hackwunder", "zerhau", "verstecke", "stiefel", "riesenspecht", "campkatze", "huhnchef", "vogelscheuche", "konzertplakat", "nachtwaechter", "sondertag", "bettbaum", "statue", "fundbuero", "marotten", "campstreit",
"schattentheater", "schmuckplatz", "campwurf", "dorffest", "flohzirkus", "chamaeleon", "eisdiele", "quatschplatz", "waschhaus", "waschbande", "waschtour", "waschraub", "axtmalplatz", "riesen217", "pizza", "erfinder215", "rudi", "waldregie", "glutaxt", "stumpf"]  # Update 168 ohne festen Ort, nur für --spass=
const WALD214 := ["ringnacht", "riesenspecht", "stiefel", "fern_tilda", "fern_domino", "fern_netz", "fern_maulwurf", "fern_streit", "verstecke", "zerhau", "hackwunder", "letzter", "sternaffe", "wegdinge"]  # Update 214 (wald_pruef.gd)
const LEBEN := ["bandheld", "campmusik", "campfest", "campleute", "gasthuette", "camptiere", "campjahr", "tierhof", "tierfutter", "bienen", "riesenkunst", "laden", "festwiese", "rivale", "kasduell", "zucht", "tierlehre", "biber", "seefische", "rathaus", "bretter", "wippe", "karussell", "klausi", "elefant", "kugelbahn", "wolkenmaschine", "nussknacker", "seifenblasen", "spiegelhaus", "minicamp", "spieluhr", "krabbe", "blechdrache", "schaukelstuhl", "kettenflieger", "sumo", "riesenrad", "sternrakete", "holzriese", "burg"]  # Update 159, Kontrollbilder: --spass=campmusik,...


func _ready() -> void:
	waldplatz.main = main
	waldplatz.fk = self
	for d in [["museum", "res://museum.gd", "Museum"], ["mitspieler", "res://mitspieler.gd", "Mitspieler"], ["taverne", "res://taverne.gd", "Taverne"], ["garten", "res://garten.gd", "Garten"],
			["kapistall", "res://kapistall.gd", "KapiStall"], ["lagerhaus", "res://lagerhaus.gd", "LagerHaus"], ["fuhrpark", "res://fuhrpark.gd", "Fuhrpark"], ["fotos", "res://fotos.gd", "Fotos"], ["natur", "res://natur.gd", "Natur"], ["zonenleute", "res://zonenleute.gd", "ZonenLeute"],
			["wetterwette", "res://wetterwette.gd", "WetterWette"], ["brunnen", "res://brunnen.gd", "Wunschbrunnen"], ["duell", "res://duell.gd", "Duell"],
			["flohmarkt", "res://flohmarkt.gd", "Flohmarkt"], ["musikanten", "res://musikanten.gd", "Musikanten"], ["messen", "res://messen.gd", "Messen"], ["gitarre", "res://gitarre.gd", "Gitarre"], ["tiefe", "res://tiefe.gd", "Tiefe"], ["opaaxt", "res://opaaxt.gd", "OpasAxtStufen"],
			["badehaus", "res://badehaus.gd", "Badehaus"], ["wetterhaus", "res://wetterhaus.gd", "Wetterstation"], ["papier", "res://papier.gd", "Papiermuehle"], ["zeitung", "res://zeitung.gd", "Zeitung"],
			["harzkueche", "res://harzkueche.gd", "Harzkueche"], ["leuchtturm", "res://leuchtturm.gd", "Leuchtturm"], ["ruhm", "res://ruhm.gd", "Ruhmeshalle"], ["wunder", "res://wunder.gd", "WunderGarten"], ["polaroid", "res://polaroid.gd", "Polaroid"], ["campmitte", "res://campmitte.gd", "CampMitte"],
			["campmusik", "res://campmusik.gd", "CampMusik"], ["campfest", "res://campfest.gd", "CampFest"], ["campleute", "res://campleute.gd", "CampLeute"], ["gasthuette", "res://gasthuette.gd", "GastHuette"], ["camptiere", "res://camptiere.gd", "CampTiere"], ["campjahr", "res://campjahr.gd", "CampJahr"],
			["affendorf", "res://affendorf.gd", "AffenDorfLogik"], ["affentheater", "res://affentheater.gd", "AffenTheater"], ["affenbande", "res://affenbande.gd", "AffenBande"], ["waschbaer", "res://waschbaer.gd", "Waschbaer"], ["tierbuch", "res://tierbuch.gd", "Tierbuch"],
			["team", "res://team.gd", "Team"], ["einrichten", "res://einrichten.gd", "Einrichten"], ["hausbesuch", "res://hausbesuch.gd", "HausBesuch"], ["hausgast", "res://hausgast.gd", "HausGast"],
			["karaoke", "res://karaoke.gd", "Karaoke"], ["bowling", "res://bowling.gd", "Bowling"], ["teamtag", "res://teamtag.gd", "TeamTag"], ["auftrag", "res://auftrag.gd", "GeheimKasten"], ["tauziehen", "res://tauziehen.gd", "Tauziehen"],
			["fotowett", "res://fotowett.gd", "Fotowett"], ["flagge", "res://flagge.gd", "Flagge"], ["kuerbisball", "res://kuerbisball.gd", "Kuerbisball"],
			["rodeln", "res://rodeln.gd", "Rodeln"], ["schneeball", "res://schneeball.gd", "Schneeball"],
			["fern_mammut", "res://fern_mammut.gd", "FernMomoLogik"], ["fern_popcorn", "res://fern_popcorn.gd", "FernPopcornLogik"], ["fern_pilz", "res://fern_pilz.gd", "FernHatschiLogik"], ["fern_schafe", "res://fern_schafe.gd", "FernSchafeLogik"], ["fern_kranich", "res://fern_kranich.gd", "FernKranichLogik"], ["vogelband", "res://vogelband.gd", "VogelBand"], ["inselkonzert", "res://inselkonzert.gd", "InselKonzert"],
			["witzbaum", "res://witzbaum.gd", "WitzBaum"], ["spiegelteich", "res://spiegelteich.gd", "SpiegelTeich"], ["flasche", "res://flasche.gd", "FlaschenBach"], ["drachen", "res://drachen.gd", "DrachenBock"], ["schwein", "res://schwein.gd", "Schweinchen"],
			["ruhebank", "res://ruhebank.gd", "RuheBank"], ["pech", "res://pech.gd", "Pech"], ["waldzufall", "res://waldzufall.gd", "WaldZufall"], ["mond", "res://mond.gd", "Mond"], ["abendfeuer", "res://abendfeuer.gd", "AbendFeuer"], ["notizbuch", "res://notizbuch.gd", "Notizbuch"],
			["bandheld", "res://bandheld_pruef.gd", "BandHeld"], ["waldtanz", "res://waldtanz.gd", "WaldTanz"], ["konzert", "res://konzert.gd", "Konzert"], ["bandsuche", "res://bandsuche.gd", "BandSuche"], ["klangholz", "res://klangholz.gd", "Klangwerkstatt"], ["bandtour", "res://bandtour.gd", "Bandwagen"], ["wanderstempel", "res://wanderstempel.gd", "WanderStempel"], ["trudeband", "res://trudeband.gd", "TrudeBand"], ["konzertschau", "res://konzertschau.gd", "KonzertSchau"], ["waldlieder", "res://waldlieder.gd", "WaldLieder"], ["buehne", "res://buehne.gd", "BuehnenAusbau"], ["bandhut", "res://bandhut.gd", "BandHut"], ["tanzboden", "res://tanzboden.gd", "Tanzboden"], ["wunschabend", "res://wunschabend.gd", "WunschAbend"], ["spaetfenster", "res://spaet_fenster.gd", "SpaetFenster"], ["bandwahl", "res://bandwahl.gd", "BandWahl"], ["bandbuch", "res://bandbuch.gd", "BandBuch"], ["goldplatten", "res://goldplatten.gd", "GoldPlatten"], ["bandkampf", "res://bandkampf.gd", "BandKampf"], ["autogramm", "res://autogramm.gd", "AutogrammStunde"], ["viersaiten", "res://viersaiten.gd", "VierSaiten"], ["strassenmusik", "res://strassenmusik.gd", "StrassenMusik"], ["bandshow", "res://bandshow.gd", "BandShow"], ["bandpogo", "res://bandpogo.gd", "BandPogo"], ["bandhaare", "res://bandhaare.gd", "BandHaare"], ["bandname", "res://bandname.gd", "BandName"], ["bandgross", "res://bandgross.gd", "BandGross"], ["bandduell", "res://bandduell.gd", "BandDuell"], ["bandmanager", "res://bandmanager.gd", "BandManagerModul"], ["bandzettel", "res://bandzettel.gd", "BandZettel"], ["bandaxt", "res://bandaxt.gd", "BandAxt"], ["bandsprung", "res://bandsprung.gd", "BandSprung"], ["bandnieten", "res://bandnieten.gd", "BandNieten"], ["bandzugabe", "res://bandzugabe.gd", "BandZugabe"], ["bandkleid", "res://bandkleid.gd", "BandKleid"], ["bandmehr", "res://bandmehr.gd", "BandMehr"], ["banddschungel", "res://banddschungel.gd", "BandDschungel"],
			["momente", "res://momente.gd", "Momente"], ["lustig", "res://lustig.gd", "Lustig"], ["kapitel", "res://kapitel.gd", "Kapitel"], ["rueckkehr", "res://rueckkehr.gd", "Rueckkehr"], ["aufgaben", "res://aufgaben.gd", "AufgabenFenster"],
			["wildtiere", "res://wildtiere.gd", "WildTiere"], ["affenwurf", "res://affenwurf.gd", "AffenWurf"], ["wackelturm", "res://wackelturm.gd", "WackelTurm"], ["tukanpost", "res://tukanpost.gd", "TukanPost"], ["schnecken", "res://schnecken.gd", "SchneckenRennen"], ["otterbach", "res://otterbach.gd", "OtterBach"], ["zweisaege", "res://zweisaege.gd", "ZweiSaege"], ["fotoraetsel", "res://fotoraetsel.gd", "FotoRaetsel"], ["kapimehr", "res://kapimehr.gd", "KapiKarren"], ["affenstreich", "res://affenstreich.gd", "AffenStreich"], ["tierstimme", "res://tierstimme.gd", "TierStimme"], ["zeigen", "res://zeigen.gd", "Zeigen"],
			["gerede", "res://gerede.gd", "Gerede"], ["antwort", "res://antwort.gd", "Antwort"], ["gepaeck", "res://gepaeck.gd", "Gepaeck"], ["sammelbuch", "res://sammelbuch.gd", "Sammelbuch"], ["erklaer", "res://erklaer.gd", "Erklaer"], ["wegvogel", "res://wegvogel.gd", "WegVogel"],
			["rueckspulen", "res://rueckspulen.gd", "Rueckspulen"], ["andenken", "res://andenken.gd", "Andenken"], ["tagesding", "res://tagesding.gd", "Tagesding"], ["waldradio", "res://waldradio.gd", "WaldRadioLogik"], ["zeitkapsel", "res://zeitkapsel.gd", "ZeitkapselLogik"], ["pakete", "res://pakete.gd", "Packen"], ["wippe", "res://wippe.gd", "KapiWippe"], ["karussell", "res://karussell.gd", "Karussell"], ["klausi", "res://klausi.gd", "Klausi"], ["elefant", "res://elefant.gd", "RiesenElefant"], ["krabbe", "res://krabbe.gd", "Krabbe"], ["blechdrache", "res://blechdrache.gd", "BlechDrache"], ["schaukelstuhl", "res://schaukelstuhl.gd", "SchaukelStuhl"], ["kettenflieger", "res://kettenflieger.gd", "KettenFlieger"], ["sumo", "res://sumo.gd", "KapiSumo"], ["riesenrad", "res://riesenrad.gd", "RiesenRad"], ["sternrakete", "res://sternrakete.gd", "SternRakete"], ["holzriese", "res://holzriese.gd", "HolzRiese"], ["burg", "res://burg.gd", "HolzBurg"], ["wuensche", "res://wuensche.gd", "Wuensche"], ["spassrekorde", "res://spassrekorde.gd", "SpassRekorde"], ["erfahrung", "res://erfahrung.gd", "Erfahrung"], ["kugelbahn", "res://kugelbahn.gd", "Kugelbahn"], ["wolkenmaschine", "res://wolkenmaschine.gd", "WolkenMaschine"], ["nussknacker", "res://nussknacker.gd", "Nussknacker"], ["seifenblasen", "res://seifenblasen.gd", "SeifenWanne"], ["spiegelhaus", "res://spiegelhaus.gd", "SpiegelHaus"], ["minicamp", "res://minicamp.gd", "MiniCamp"], ["spieluhr", "res://spieluhr.gd", "Spieluhr"], ["entdeckerwand", "res://entdeckerwand.gd", "EntdeckerWand"], ["radiospur", "res://radiospur.gd", "RadioSpur"], ["campbesuch", "res://campbesuch.gd", "CampBesuch"], ["inseldorf", "res://inseldorf.gd", "InselDorfLogik"],
			["tierfutter", "res://tierfutter.gd", "TierKarre"], ["tierhof", "res://tierhof.gd", "Tierweide"], ["bienen", "res://bienen.gd", "Bienenwiese"], ["riesenkunst", "res://riesenkunst.gd", "Riesenkunst"], ["laden", "res://laden.gd", "KleinerLaden"], ["rivale", "res://rivale.gd", "Rivale"], ["kasduell", "res://kasduell.gd", "KasiTafel"], ["festwiese", "res://festwiese.gd", "Festwiese"], ["biber", "res://biber.gd", "Biber"], ["seefische", "res://seefische.gd", "FischRegal"], ["rathaus", "res://rathaus.gd", "RathausBaum"], ["zucht", "res://zucht.gd", "Zuchtgarten"], ["bretter", "res://bretter.gd", "BretterBau"], ["tierlehre", "res://tierlehre.gd", "Tierlehre"],
			["campkatze", "res://campkatze.gd", "CampKatze"], ["huhnchef", "res://huhnchef.gd", "HuhnChef"], ["vogelscheuche", "res://vogelscheuche.gd", "Vogelscheuche"], ["konzertplakat", "res://konzertplakat.gd", "KonzertPlakate"], ["nachtwaechter", "res://nachtwaechter.gd", "NachtWaechter"], ["sondertag", "res://sondertag.gd", "SonderTag"], ["schmuckplatz", "res://schmuckplatz.gd", "SchmuckPlatz"], ["campwurf", "res://campwurf.gd", "CampWurfLogik"], ["dorffest", "res://dorffest.gd", "DorfFestLogik"], ["bettbaum", "res://bettbaum.gd", "BettBaum"], ["statue", "res://statue.gd", "StatueSpieler"], ["fundbuero", "res://fundbuero.gd", "Fundbuero"], ["marotten", "res://marotten.gd", "Marotten"], ["campstreit", "res://campstreit.gd", "Campstreit"], ["schattentheater", "res://schattentheater.gd", "SchattenTheater"],
			["ringnacht", "res://ringnacht.gd", "RingNacht"],
			["mieter", "res://mieter.gd", "MieterLogik"],
			["rudi", "res://rudi.gd", "EichelHaus"],
			["erfinder215", "res://erfinder215.gd", "ErfinderBuehne"],
			["pizza", "res://pizza.gd", "PizzaOfen"],
			["eisdiele", "res://eisdiele.gd", "Eisdiele"], ["quatschplatz", "res://quatschplatz.gd", "Quatschplatz"],
			["waschhaus", "res://waschhaus.gd", "RonnysBude"], ["waschbande", "res://waschbande.gd", "WaschBande"], ["waschtour", "res://waschtour.gd", "WaschTour"], ["waschraub", "res://waschraub.gd", "WaschRaub"],
			["axtmalplatz", "res://axtmalplatz.gd", "AxtMalplatz"],
			["chamaeleon", "res://chamaeleon.gd", "Chamaeleon"],
			["flohzirkus", "res://flohzirkus.gd", "Flohzirkus"],
			["wegdinge", "res://wegdinge.gd", "WegDinge"],
			["sternaffe", "res://sternaffe.gd", "SternAffe"],
			["letzter", "res://letzter.gd", "LetzterSchlag"],
			["hackwunder", "res://hackwunder.gd", "HackWunder"],
			["zerhau", "res://zerhau.gd", "Zerhau"],
			["verstecke", "res://verstecke.gd", "Verstecke"],
			["fern_streit", "res://fern_streit.gd", "FernStreitLogik"],
			["fern_netz", "res://fern_netz.gd", "FernNetzLogik"],
			["fern_schlange", "res://fern_schlange.gd", "FernSchlangeLogik"],
			["fern_kroko", "res://fern_kroko.gd", "FernKrokoLogik"],
			["fern_ameisenbaer", "res://fern_ameisenbaer.gd", "FernAmeisenbaerLogik"],
			["fern_maschine", "res://fern_maschine.gd", "FernMaschineLogik"],
			["fern_axtbaum", "res://fern_axtbaum.gd", "FernAxtbaumLogik"],
			["fern_zeit", "res://fern_zeit.gd", "FernZeitLogik"],
			["fern_karla", "res://fern_karla.gd", "FernKarlaLogik"],
			["fern_skelett", "res://fern_skelett.gd", "FernSkelettLogik"],
			["knochen", "res://knochen.gd", "Riesenknochen"],
			["riesentraum", "res://riesentraum.gd", "RiesentraumLogik"],
			["riesenei", "res://riesenei.gd", "Riesenei"],
			["sternbilder", "res://sternbilder.gd", "Sternbilder"],
			["abenteuer", "res://abenteuer.gd", "Abenteuer"],
			["affenteam", "res://affenteam.gd", "AffenTeam"],
			["affenurlaub", "res://affenurlaub.gd", "AffenUrlaubLogik"],
			["emma", "res://emma.gd", "TanteEmma"],
			["wummbo", "res://wummbo.gd", "Wummbo"],
			["fern_domino", "res://fern_domino.gd", "FernDominoLogik"],
			["fern_tilda", "res://fern_tilda.gd", "FernTildaLogik"],
			["stiefel", "res://stiefel.gd", "TildasStiefel"],
			["riesenspecht", "res://riesenspecht.gd", "Riesenspecht"],
			["feld", "res://feld.gd", "Feld"],
			["kullertal", "res://kullertal.gd", "KullertalLogik"],
			["wintertal", "res://wintertal.gd", "WintertalLogik"],
			["kurbad", "res://kurbad.gd", "KurbadLogik"],
			["nilpferd", "res://nilpferd.gd", "KurNilpferd"],
			["faulrennen", "res://faulrennen.gd", "KurFaulrennen"],
			["besserwisser", "res://besserwisser.gd", "KurBesserwisser"],
			["turnstunde", "res://turnstunde.gd", "KurTurnstunde"],
			["kissenkampf", "res://kissenkampf.gd", "KurKissenkampf"],
			["handtuch", "res://handtuch.gd", "KurHandtuch"],
			["platscher", "res://platscher.gd", "KurPlatscher"],
			["eis", "res://eis.gd", "EisUndSpuren"],
			["eisangeln", "res://eisangeln.gd", "EisAngeln"],
			["schneemann", "res://schneemann.gd", "SchneemannFlocke"],
			["dackelschlitten", "res://dackelschlitten.gd", "DackelSchlitten"],
			["iglu", "res://iglu.gd", "IgluBau"],
			["bobfahrt", "res://bobfahrt.gd", "BobFahrt"],
			["eishockey", "res://eishockey.gd", "EisHockey"],
			["limbo", "res://limbo.gd", "Limbo"],
			["stillepost", "res://stillepost.gd", "StillePost"],
			["postschild", "res://postschild.gd", "PostSchildLogik"],
			["saegemalen", "res://saegemalen.gd", "SaegeMalen"],
			["kostuem", "res://kostuem.gd", "RiesenKostuem"],
			["seifenkiste", "res://seifenkiste.gd", "SeifenKiste"],
			["yeti", "res://yeti.gd", "YetiLogik"],
			["ufo", "res://ufo.gd", "Ufo"],
			["kopfhoehle", "res://kopfhoehle.gd", "KopfHoehle"],
			["stubenwerk", "res://stubenwerk.gd", "Stubenwerk"], ["sockenland", "res://sockenland.gd", "SockenlandLogik"],
			["hochzeit", "res://hochzeit.gd", "Hochzeit"], ["dackel", "res://dackel.gd", "Dackel"],
			["glutaxt", "res://glutaxt.gd", "GlutAxt"],
			["stumpf", "res://stumpf.gd", "Stumpf"],
			["waldregie", "res://waldregie.gd", "WaldRegie"],
			["tagesbaum", "res://tagesbaum.gd", "TagesBaumLogik"],
			["wanderer", "res://wanderer.gd", "WanderLeute"],
			["fern_telefon", "res://fern_telefon.gd", "FernTelefon"],
			["fern_maulwurf", "res://fern_maulwurf.gd", "FernMaulwurf"],
			["fern_windrad", "res://fern_windrad.gd", "FernWindrad"],
			["fern_pilzlift", "res://fern_pilzlift.gd", "FernPilzlift"],
			["fern_treibsand", "res://fern_treibsand.gd", "FernTreibsand"],
			["fern_hecken", "res://fern_hecken.gd", "FernHecken"],
			["fern_brief", "res://fern_brief.gd", "FernBrief"],
			["fern_klettern", "res://fern_klettern.gd", "FernKlettern4"],
			["fern_klettern9", "res://fern_klettern9.gd", "FernKlettern9"],
			["fern_klettern13", "res://fern_klettern13.gd", "FernKlettern13"],
			["fern_froesche", "res://fern_froesche.gd", "FernFroesche"],
			["fern_krimi", "res://fern_krimi.gd", "FernKrimi"],
			["fern_loch", "res://fern_loch.gd", "FernLoch8"],
			["fern_loch10", "res://fern_loch10.gd", "FernLoch10"],
			["fern_loch13", "res://fern_loch13.gd", "FernLoch13"],
			["stempelheft", "res://stempelheft.gd", "Stempelheft"],
			["schatzkarte", "res://schatzkarte.gd", "SchatzKarte216"],
			["gaertner", "res://gaertner.gd", "Gaertner216"],
			["tagwahl", "res://tagwahl.gd", "TagWahl"], ["macher", "res://macher.gd", "Macher"], ["zumfreund", "res://zumfreund.gd", "ZumFreund"], ["schlafplatz", "res://schlafplatz.gd", "SchlafPlatz"], ["faulpelz", "res://faulpelz.gd", "Faulpelz"], ["wochenende", "res://wochenende.gd", "Wochenende"],
			["riesen217", "res://riesen217.gd", "Riesen217"],
			["knopf", "res://knopf.gd", "KnopfLogik"], ["sofa", "res://sofa.gd", "Sofa219"], ["kopierer", "res://kopierer.gd", "Kopierer219"], ["verkehrt", "res://verkehrt.gd", "Verkehrt"], ["erzaehler", "res://erzaehler.gd", "Erzaehler"], ["redetag", "res://redetag.gd", "RedeTag"],
			["lichtung216", "res://lichtung216.gd", "Lichtung216"],
			["nachtglut", "res://nachtglut.gd", "NachtGlut"],
			["nachtregie", "res://nachtregie.gd", "NachtRegie"],
			["schlafwandler", "res://schlafwandler.gd", "Schlafwandler"],
			["gespenst", "res://gespenst.gd", "Gespenst"],
			["polarlicht", "res://polarlicht.gd", "Polarlicht"],
			["nachtparty", "res://nachtparty.gd", "NachtParty"],
			["mondleiter", "res://mondleiter.gd", "MondLeiter"]]:  # Update 162
		var n: Node = load(d[1]).new()
		n.name = d[2]
		n.set("main", main)
		n.set("fk", self)
		add_child(n)
		n.set_meta("wo", d[0])
		set(d[0], n)
		module.append(n)
	sprechblasen = SPRECHBLASEN.new()
	sprechblasen.main = main
	add_child(sprechblasen)
	aufstellen = load("res://aufstellen.gd").new()
	aufstellen.name = "Aufstellen"
	aufstellen.main = main
	add_child(aufstellen)


func bauen() -> void:
	for m in module:
		m.bauen()


## Host: jemand ist gerade beigetreten, laufende Spiele schicken ihm ihren Stand
func an_neuen(id: int) -> void:
	for m in module:
		if m.has_method("fuer_neue"):
			m.fuer_neue(id)


# ---------------------------------------------------------------- Boni

## Team-Bonus aufs Geld (in main.base_bonus): Museum je vollständige Sammlung
func bonus() -> float:
	return (museum.bonus() if museum else 0.0) + (0.08 if wunder and wunder.wach(22) else 0.0) + (kapitel.bonus() if kapitel else 0.0)


## Host: Schaden-Faktor aus Taverne und Baumhaus (in dorf.dmg_mult eingehängt)
func dmg_mult(peer: int) -> float:
	var m: float = kapitel.dmg_mult() if kapitel else 1.0
	for b in BUFF_DMG:
		if main._srv_buff(peer, b):
			m *= float(BUFF_DMG[b])
	return m


## Lokal: Lauf-Tempo (player.gd), Getränke und satter Kapi beim Reiten
func speed_mult(riding: bool) -> float:
	var m := 1.0
	for b in BUFF_TEMPO:
		if main.has_buff(b):
			m *= float(BUFF_TEMPO[b])
	if riding and main.has_buff("kapisatt"):
		m *= kapistall.satt_mult()
	return m * team.quatsch.tempo() * kapitel.tempo_mult() * leuchtturm.heim_mult() * (1.06 if wunder.wach(14) else 1.0)


func buff_name(b: String) -> String:
	return str(BUFF_NAME.get(b, b))


func buff_icon(b: String) -> String:
	return str(BUFF_ICON.get(b, ""))


## Host: Buff setzen (verlängert nur, kürzt nie)
func buff(s: int, b: String, sek: float) -> void:
	main.buffs[s] = main.buffs.get(s, {})
	var jetzt := Time.get_ticks_msec() / 1000.0
	main.buffs[s][b] = maxf(float(main.buffs[s].get(b, 0.0)), jetzt + sek)
	main._send_inv(s)


## Host: etwas ist passiert (für Dorf-Aufträge): "foto_affe", "spende", "kapi_futter", ...
func ereignis(s: int, art: String) -> void:
	if taverne:
		taverne.ereignis(s, art)
	if zonenleute:
		zonenleute.ereignis(s, art)
	if main.draussen:
		main.draussen.neu.ereignis(s, art)  # Update 168: Wünsche am Zettelbaum


## Host: ein Baum ist gefällt (main._damage_tree)
func on_fell(s: int, idx: int) -> void:
	letzter.gefaellt(s, idx)  # Update 214
	stumpf.gefaellt(s, idx)  # Update 216
	mieter.gefaellt(s, idx)  # Runde 217
	main.netzwelt.gefaellt(idx)
	natur.on_fell(s, idx)
	zonenleute.on_fell(s, idx)
	museum.on_fell(s, idx)
	zucht.on_fell(s, idx)
	rivale.on_fell(s, idx)
	kasduell.on_fell(s, idx)
	tierlehre.on_fell(s, idx)
	wunder.baum(int(main.t_zone[idx]))
	main.draussen.spaet.nest.gefaellt(s, idx)
	main.draussen.spaet.fund.gefaellt(s, idx)  # Update 165: Spechte und Goldkäfer
	affentheater.tat("baeume", main._pname(s), 1.0)
	main.draussen.wald.on_fell(s, idx)  # Update 160: Regel der Zone, berühmte Riesen
	main.draussen.neu.on_fell(s, idx)  # Update 168
	team.quatsch.baum(s, int(main.t_size[idx]))
	teamtag.baum(s, int(main.t_zone[idx]))  # Update 169
	hochzeit.on_fell(s)  # Runde 215: Holz für die Ringe
	main.look.on_fell(s)  # Runde 218: Kleidung im Baum


## Fenster-Blatt füllen (main._fill_overlay_inner)
const FENSTER := ["bonsai", "zonenquest"]


func fenster(art: String, o: Control) -> void:
	(natur.bonsai if art == "bonsai" else zonenleute).fenster(o)


# ---------------------------------------------------------------- Ziel, Prompt, Benutzen

func target(pos: Vector3) -> Array:
	if main.overlay_kind != "" or main.build_mode:
		return []
	var best := []
	var bw := INF
	var punkte: Array = []
	for m in module:  # was man am genauesten ansieht, nicht das erste in der Liste
		if main.interact.vorab_leer(m):
			continue
		var t: Array = main.interact.fragen(m, pos)
		if t.is_empty():
			continue
		var w := 0.0  # ohne Blick-Test: gilt immer (läuft gerade)
		for g in main.interact.gemerkt:
			w = g[1] if g == main.interact.gemerkt[0] else minf(w, g[1])
		if w < bw:
			bw = w
			best = ["fk", m.name] + t
			punkte = main.interact.gemerkt.duplicate()
	main.interact.gemerkt = punkte
	return best


const SPASS_TIPPS := [
	["knopf", "Tipp: Im Wald in Zone 1 steht ein roter Knopf. Drück ihn nicht! Es passiert jedes Mal etwas anderes, insgesamt 16 Sachen."],
	["redetag", "Tipp: Am Alles-redet-Tag hat deine Axt drei Wünsche. Erfülle alle drei, dann singt sie."],
	["erzaehler", "Tipp: Am Erzähler-Tag steht unten im Bild, was du tust. Es ist gelogen. Widersprich dem Erzähler an seinem Pult an der Oststraße!"],
	["verkehrt", "Tipp: Am Verkehrten Tag passen die Riesenbäume in deine Hand. Pflück einen und stell ihn hin. Fünf auf einem Fleck sind der kleinste Riesenwald der Welt."],
	["verkehrt", "Tipp: Das Riesenhuhn braucht am Verkehrten Tag einen Zahnstocher, einen Staubwedel und eine Hutfeder. Danach passiert etwas Winziges."],
	["kopierer", "Tipp: In Zone 3 steht ein Kopierer für Leute. Die Kopie fällt einen Baum für dich. Danach hat sie eigene Pläne, sechs verschiedene."],
	["sofa", "Tipp: Das Sofa mit Motor in Zone 3 hat vier Plätze und keine Bremse. Mitfahrer lehnen sich in die Kurve und lenken so mit."],
	["mieter", "Tipp: An deinem Baum im Camp wohnt jetzt ein Affe. Klopf jeden Tag an, dann zahlt er Miete und richtet sich ein."],
	["zumfreund", "Tipp: Dein Freund ist weit weg? Öffne die Karte und tippe ihn an. Maulwurf Berta zieht dich durch ihren Tunnel genau zu ihm."],
	["schlafplatz", "Tipp: Im Schlafbaum hinter dem Rucksack-Laden hängen vier Hängematten. Schlafen nachts alle, wird es sofort Morgen."],
	["faulpelz", "Tipp: Steh nicht zu lange herum! Sonst schläfst du ein, und dann bauen Vögel ein Nest auf deinem Kopf."],
	["wochenende", "Tipp: Am Samstag und am Sonntag ist auf der Fest-Wiese in Zone 1 richtig was los. Allein macht es Spaß, zusammen noch mehr."],
	["tagwahl", "Tipp: Am Abreißkalender hinter dem Rucksack-Laden suchst du dir einen verrückten Tag aus, für heute oder für morgen. Ausschalten geht dort auch."],
	["wintertal", "Tipp: Hinter dem großen Kühlschrank in Zone 2 ist immer Winter. Frosti in der Eisdiele hat auch eine Hintertür dorthin."],
	["bobfahrt", "Tipp: Im Bob lehnen sich alle gegen die Kurve. Klettert der Stamm zu hoch an die Wand, fahrt ihr kopfüber weiter."],
	["dackelschlitten", "Tipp: Turbo schnappt nur zu, wenn die Wurst genau vor seiner Nase hängt. Dann überholt er sogar eine Schnecke."],
	["eishockey", "Tipp: Sitzt ein Pinguin auf dem Puck, dann rempel ihn an. Das ist erlaubt. Glauben wir."],
	["schneemann", "Tipp: Herr Flocke im Wintertal ist nur mittags nett. Dann verschenkt er etwas, einmal am Tag."],
	["kurbad", "Tipp: Hinter dem riesigen Koffer in Zone 2 liegt Bad Schnarch, ein Kurort für Tiere. Im Badehaus im Camp hängt am Bauplan auch ein Weg dorthin."],
	["nilpferd", "Tipp: Frau von Plansch lässt dich nur in den Whirlpool, wenn Kopf, Bauch und Füße passen. Ihr Geschmack ändert sich jeden Tag."],
	["faulrennen", "Tipp: Das Faultier-Rennen in Bad Schnarch dauert drei Tage. Du darfst jederzeit nachsehen. Es hilft nur nichts."],
	["besserwisser", "Tipp: Hör Professor Uhu zu und nicke nur, wenn es stimmt. Dann verrät er dir einen Ort, den du noch nicht kennst."],
	["turnstunde", "Tipp: Bei der Flamingo-Turnstunde drückst du nur kurz links oder rechts. Fällt dein Nachbar um, wackelst du mit."],
	["kissenkampf", "Tipp: Bei der Kissenschlacht im Baumhaus wird zum Huhn, wer die meisten Federn abbekommt. Bleib in Bewegung!"],
	["handtuch", "Tipp: Beim Handtuch-Krieg räumt der Bademeister ab, was herrenlos aussieht. Also alles."],
	["platscher", "Tipp: Beim Arschbomben-Wettbewerb springst du ab, wenn das Brett oben ist. Die Kugel machst du erst kurz vor dem Wasser."],
	["kullertal", "Tipp: Im Kullertal baut ihr Seifenkisten und rast den Berg hinunter. Allein fährst du gegen Affen oder gegen den Geist von Opa Ewald."],
	["seifenkiste", "Tipp: Beim Seifenkisten-Rennen füllt jede Seife den Schub. Links am Rand geht es nach der dritten langen Kurve zur Abkürzung."],
	["limbo", "Tipp: Beim Limbo gewinnt, wer am längsten wartet. Aber nicht zu lange!"],
	["kostuem", "Tipp: Im Kuh-Kostüm hilft Zählen: links, rechts, links, rechts. Beide zur gleichen Zeit!"],
	["yeti", "Tipp: Hat der Yeti einen kalten Fuß, dann folge dem roten Wollfaden. An seinem Ende liegt die Socke."],
	["ufo", "Tipp: Manchmal holt ein Ufo alle Affen ab. Fünf Minuten lang klaut dann niemand euer Holz."],
	["witzbaum", "Tipp: Es gibt zwölf verrückte Äxte. Jede bekommst du für etwas anderes, zum Beispiel für einen Baum in deinem Bett. In der Schmiede steht, was noch fehlt."],
	["karaoke", "Tipp: Beim Karaoke hält man die langen Balken fest, bis sie zu Ende sind. Dann geben die Frösche mehr Punkte."],
	["bowling", "Tipp: Beim Bowling rollt der Stamm am besten, wenn der Zeiger in der grünen Mitte steht. Zu fest geworfen läuft er krumm."],
	["teamtag", "Tipp: Bei Blau gegen Rot zählt nicht nur die Menge. Klopf den Stapel gerade und steck Blumen an."],
	["auftrag", "Tipp: Wer am Lagerfeuer etwas Seltsames tut, hat vielleicht einen geheimen Auftrag. Merk es dir bis zum Abend."],
	["tauziehen", "Tipp: Beim Tauziehen spart man Puste, solange die Affen ziehen. Wenn sie schnaufen, zieht ihr alle zusammen."],
	["flagge", "Tipp: Beim Malen der Flagge hilft das Spiegeln. Dann wird die andere Seite von selbst genau gleich."],
	["kuerbisball", "Tipp: Beim Fußball mit dem Kürbis rollt er vor dir her, wenn du läufst. Schieß erst kurz vor dem Tor."],
	["fotowett", "Tipp: Beim Fotowettbewerb mag Bobo nur Gelb. Knut mag helle und dunkle Stellen auf einem Bild."],
	["schwein", "Tipp: Schnüffelt im Wald ein Schweinchen, dann lauf ihm nach. Beim letzten Halt gräbst du dreimal."],
	["witzbaum", "Tipp: Der Witze-Baum lacht am lautesten über sich selbst. Nach jedem zehnten Witz fällt etwas herunter."],
	["ruhebank", "Tipp: An der Ruhe-Bank am Angelteich kannst du schnitzen, Boote falten und Steine flitschen."],
	["flasche", "Tipp: Auf eine Flaschenpost kommt nach zwei Tagen eine Antwort. Sie schwimmt dann im Bach."],
	["spiegelteich", "Tipp: Wink dem alten Holzfäller im Spiegel-Teich ruhig zurück. Er kennt dich gut."],
	["notizbuch", "Tipp: Opas Notizbuch geht mit [J] auf. Die Lesezeichen unten bringen dich gleich zur richtigen Seite."],
	["entdeckerwand", "Tipp: Auf der Entdecker-Wand im Westen vom Camp hängt als dunkler Umriss, was ihr als Nächstes finden könnt."],
	["drachen", "Tipp: Beim Drachen gibst du Schnur, wenn eine Böe kommt. Danach ziehst du ihn wieder steil nach oben."],
	["bandheld", "Tipp: Auf dem leuchtenden Platz vor der Bühne spielst du mit der Band. Triffst du viele Scheiben am Stück, zählt jede bis zu vierfach."],
	["konzert", "Tipp: Beim großen Konzert zählt die Stimmung. Wer auf dem Mitspiel-Platz gut trifft, holt den fünften Stern."],
	["bandsuche", "Tipp: Dachs Dudo, Igel Ivo und Häsin Hanni üben im Wald. Geh der Musik nach, dann findest du sie."],
	["klangholz", "Tipp: In der Klangwerkstatt klingt jedes Holz anders. Klopf erst an, bevor du baust."],
	["klangholz", "Tipp: Deine Instrumente aus der Klangwerkstatt darfst du auch vor der Bühne nehmen. Dann spielst du damit in der Band."],
	["bandsuche", "Tipp: Der Zettel von Fritz am Konzert-Bogen und die Fenster vor der Bühne zeigen immer, was die Band als Nächstes braucht."],
	["bandsuche", "Tipp: Auch weiter draußen wohnen Musiker. Schau ab Zone 13 wieder auf den Zettel am Konzert-Bogen."],
	["bandsuche", "Tipp: Dudo, Ivo und Hanni leihen dir vor der Bühne ihre Pauke, ihre Flöte und ihr Mikrofon."],
	["bandtour", "Tipp: Auf dem Bandwagen ist hinten eine Bank. Zwei Leute können zum Rastlager mitfahren."],
	["konzert", "Tipp: Für das große Konzert dürft ihr euch zwei Lieder aussuchen. Kennt ihr ein Lied aus dem Kapitel, kommt sein Musiker als Vorgruppe."],
	["trudeband", "Tipp: Wenn die Band auf Tour geht, trägt Trude die Trommeln. Auf ihrem Rücken ist Platz für zwei."],
	["waldlieder", "Tipp: Lern im Wald bei den Musikern neue Lieder und bring die Noten zur Bühne. Danach spielt die Band sie, und du kannst sie mitspielen."],
	["bandheld", "Tipp: Neben der Tafel vor der Bühne liegt das Band-Buch. Dort siehst du alle Lieder. Fünf Sterne auf einer ganzen Seite geben Schmuck für dein Instrument."],
	["bandheld", "Tipp: Siehst du beim Mitspielen Augen im Dunkeln leuchten? Im Band-Buch steht, wie du jedes Tier hervorlockst."],
	["buehne", "Tipp: Mit jedem neuen Teil der Bühne holt Fritz vier Lieder aus seiner Noten-Kiste. Danach könnt ihr sie mitspielen."],
	["buehne", "Tipp: Jeder Stern an der Notenbahn und beim Konzert zählt für die Bühne. Fritz hängt bald etwas Neues an den Bogen."],
	["bandheld", "Tipp: Spielst du mit der Band, werfen die Leute Münzen in den Hut vor der Bühne. Wer gut trifft, bekommt mehr, und verschiedene Lieder lohnen sich."],
	["klangholz", "Tipp: Jedes Instrument spielt sich vor der Bühne anders. Die Harfe läuft über alle Saiten, das Horn hält lange Töne. Probier sie alle aus."],
	["bandheld", "Tipp: Spielt ihr zusammen in der Band, trefft dieselbe goldene Stelle. Nach vier Mal brennt das Harz bei allen, und das Trinkgeld wird mehr."],
	["wunschabend", "Tipp: Hält abends jemand vor der Bühne ein Schild hoch? Geh hin und spiel sein Lied. Ab drei Sternen schenkt er euch etwas für die Bühne."],
	["bandheld", "Tipp: Nach jedem Lied der Band stehen drei Knöpfe da: Noch einmal, Aussuchen oder Überrasch uns. Wer zuerst drückt, bestimmt."],
	["ringnacht", "Tipp: Einmal im Monat ist der Mond riesig. Dann leuchten nachts die Ringe in jedem Stumpf, und jeder klingt anders."],
	["wegdinge", "Tipp: An den Waldwegen stehen komische Sachen. Fass sie ruhig mehrmals an, beim dritten Mal passiert oft etwas Besonderes."],
	["sternaffe", "Tipp: Schleuderst du einen Affen lange genug, fliegt er bis zu den Sternen. Er bringt dir etwas mit und winkt später nachts vom Himmel."],
	["letzter", "Tipp: Dicke Bäume verabschieden sich in jeder Zone anders. Bambus klingt wie ein Xylophon, und aus dem Nebelholz steigt ein Waldgeist."],
	["hackwunder", "Tipp: Hackst du eine Weile, wacht im Baum manchmal jemand auf. Schau ruhig genau hin, wer da herauskommt."],
	["zerhau", "Tipp: Deine Axt kann mehr als Bäume. Kisten, Fässer, alte Zäune, Felsen, Melonen und Kürbisse am Weg zerspringen nach ein paar Hieben."],
	["zerhau", "Tipp: Was du zerhackst, steht am nächsten Camp-Tag wieder da."],
	["verstecke", "Tipp: Ruckelt da ein Fass? Im Wald gibt es viele Verstecke. Die schweren liegen weit weg vom Weg, dort klopft es leise."],
	["verstecke", "Tipp: Ein leeres Versteck bleibt nicht leer. Nach fünf Camp-Tagen steckt wieder etwas darin."],
	["fern_streit", "Tipp: In Zone 3 streiten sich zwei Bäume, Berta und Bruno. Geh zum Richterpult und sag ihnen, wer recht hat."],
	["fern_netz", "Tipp: In Zone 5 hängt ein riesiges Spinnennetz zwischen zwei Stämmen. Hüpf über den Pilz hinauf, Selma zählt deine Sprünge."],
	["fern_netz", "Tipp: Auf Selmas Netz springst du jedes Mal höher. Bleib in der Mitte, dann fliegst du nicht hinaus."],
	["fern_axtbaum", "Tipp: In Zone 11 übt Knorbert, ein Baum mit einer Axt. Er möchte Menschen fällen. Stell dich ruhig hin, du landest im Laub."],
	["fern_zeit", "Tipp: Die Zeitmaschine in Zone 14 bringt dich fünf Minuten zurück. Dort stehst du dir selbst im Weg. Gib dir einmal die Hand."],
	["fern_karla", "Tipp: Karla in Zone 15 strickt mit Baumstämmen. Roll ihr die Wolle zurück. Nach acht Knäueln hat jemand in Zone 13 einen warmen Fuß."],
	["fern_skelett", "Tipp: In zwölf Zonen stecken Riesenknochen neben den Wegen. Man hört sie klappern. Im Gestell in Zone 17 setzt man sie zusammen."],
	["riesentraum", "Tipp: Ist der Bergsee in Zone 7 voll, schwimmt dort eine Boje. Läute dreimal die Glocke tief im Wasser. Aber leise!"],
	["riesenei", "Tipp: In Zone 9 liegt ein Ei im Nest, größer als jedes Huhn. Heizt gemeinsam die fünf Öfen an. Nach jeder Nacht im Camp ist es gewachsen."],
	["riesentraum", "Tipp: Der Riese in Zone 13 schläft wieder. Lehn dich an sein Ohr, dann träumst du mit."],
	["fern_schlange", "Tipp: In Zone 2 wohnt Kordula, eine riesige Schlange. Sie will nur kuscheln. Stellt euch zusammen vor sie, dann wickelt sie alle ein."],
	["fern_schlange", "Tipp: An jedem Camp-Tag, an dem ihr mit Kordula kuschelt, wird ihr Schal einen Ring länger."],
	["fern_ameisenbaer", "Tipp: Herr Schnorchel in Zone 4 saugt mit der Nase Laub. Ist sein Beutel voll, klopf ihn aus. Da ist immer etwas drin."],
	["fern_kroko", "Tipp: Krokodil Knirsch in Zone 10 hat Zahnweh. Putz ihm die Zähne und zieh den Splitter, dann hast du einen Fan fürs Leben."],
	["fern_maschine", "Tipp: In Zone 8 bauen vier Affen eine riesige Maschine, die Bananen schält. Hämmert mit und drückt dort, wo die Lampe blinkt."],
	["affenteam", "Tipp: Der FC Bananenflanke trainiert am Kürbis-Fußballplatz. Schlagt ihn sechsmal, dann gehört euch der Dschungelpokal."],
	["affenurlaub", "Tipp: Die Affen machen Urlaub in eurem Camp. Erfüllt ihnen fünf Wünsche, dann schreiben sie eine Postkarte."],
	["emma", "Tipp: Tante Emma trägt ihren Laden auf dem Panzer durch den Wald. Einkaufen kannst du nur, wenn du neben ihr herläufst."],
	["emma", "Tipp: Tante Emma hat jeden Camp-Tag andere Ware. Jeder zehnte Einkauf ist geschenkt."],
	["wummbo", "Tipp: Ab Zone 7 zieht der Wummbo durch den Wald. Er ist so groß wie ein Haus. Klettert hinauf und reist mit!"],
	["wummbo", "Tipp: Legt sich der Wummbo hin, krault ihn alle zusammen hinterm Ohr. Dann purzelt Obst von seinem Rücken."],
	["tierstimme", "Tipp: Geh nah an ein Tier. Du kannst ihm einen Namen geben und etwas vorsprechen. Es sagt es dir später mit seiner Stimme nach."],
	["fern_domino", "Tipp: In Zone 6 steht das große Domino: eine lange Reihe toter Stämme. Schubs den ersten, dann rumpelt es durch die halbe Zone."],
	["fern_domino", "Tipp: Das große Domino fällt nur einmal am Camp-Tag. Über Nacht stellen die Affen alles wieder auf."],
	["fern_tilda", "Tipp: In Zone 1 wartet Tilda Tausendfuß. Jeder Stiefel, den ihr findet, sitzt sofort wieder an ihrem Fuß."],
	["stiefel", "Tipp: In jeder Zone hüpft irgendwo ein einzelner Stiefel. Zusammen erzählen sie eine Geschichte."],
	["stiefel", "Tipp: Hörst du es neben dem Weg klopfen? Vielleicht ist es einer von Tildas Stiefeln."],
	["riesenspecht", "Tipp: Rumpelt es und die Bäume zittern? Dann klopft der Riesenspecht an den Mega-Baum, und neben dir fallen Früchte herunter."],
	["bandheld", "Tipp: Mitten im Lied kommen ein paar Takte lang keine Scheiben. Dann spielst du, was du willst, und alles klingt gut."],
	["konzert", "Tipp: Nach einem großen Konzert wollen die Leute Autogramme. Stell dich an den Tisch und stemple ihnen die Pfote."],
	["inselkonzert", "Tipp: Die große Insel-Tafel im Camp zeigt sieben Laternen. Brennen alle, kommt die ganze Insel zu eurem Konzert."],
	["vogelband", "Tipp: In Zone 7 steht die Bühne der Goldschnäbel. Sie halten sich für die beste Band der Welt. Spiel gegen sie, dann werdet ihr Freunde!"],
	["strassenmusik", "Tipp: Nimm deine Gitarre im Wald in die Hand und klapp den Koffer auf. Spielst du im Takt, bleibt stehen, wer vorbeikommt."],
	["bandkampf", "Tipp: Steht ihr zu zweit vor der Bühne, könnt ihr zusammen oder gegeneinander spielen. Am Ende hebt das Publikum die Kellen und entscheidet."],
	["bandname", "Tipp: Im Fenster der Band könnt ihr eurer Band einen eigenen Namen geben. Er steht dann groß an der Bühne."],
	["bandzugabe", "Tipp: Nach einem richtig guten Lied geht manchmal das Licht aus. Dann ruft das Publikum nach einer Zugabe, und im Hut landet das Doppelte."],
	["bandnieten", "Tipp: Im Fenster der Band kannst du dir das Gesicht anmalen, und zur Bühnenkleidung gibt es jetzt Ketten, Nieten und eine lange Mähne."],
	["bandzettel", "Tipp: Zwischen zwei Liedern wirft das Publikum Zettel. Spielst du den Wunsch, liegt mehr im Hut."],
	["bandaxt", "Tipp: Bei manchen Liedern wächst mitten im Lied ein Baum aus der Bühne. Hack ihn genau im Takt um!"],
	["bandsprung", "Tipp: Nach einem Lied kannst du von der Bühne ins Publikum springen. Die Tiere fangen dich auf. Meistens."],
	["bandduell", "Tipp: Drück zwischen zwei Liedern auf Duell, dann spielen die Goldschnäbel gegen euch. Wer gewinnt, bekommt eine goldene Feder ans Banner."],
	["bandgross", "Tipp: Ist das Bibber-Ei geschlüpft, spart ihr zusammen auf eine größere Bühne. Der Bauplan steht am Lagerfeuer vor der Bühne."],
	["bandmanager", "Tipp: Vor der Bühne steht ein Wiesel im Anzug. Lies lieber, was klein im Vertrag steht!"],
	["bandhaare", "Tipp: Beim Mitspielen kannst du die Haare schütteln. Triffst du genau den Schlag, jubelt das Publikum und im Hut landet mehr."],
	["bandpogo", "Tipp: An den harten Stellen vom Lied macht das Publikum Pogo. Schaffst du eine lange Serie, rastet es völlig aus!"],
	["bandshow", "Tipp: Nach dem letzten Ton vom Lied kommt der Schlusswirbel. Haut alle drauf, so schnell ihr könnt. Euer Rekord bleibt stehen!"],
	["bandshow", "Tipp: Tiefe Töne vom Bass gehen bis in den Wald. Spiel viele davon, dann wacht hinter der Bühne jemand sehr Großes auf."],
	["bandkleid", "Tipp: An der Bühne gibt es Bühnenkleidung. Schaffst du auf jedem Lied der Seite „Hart und dröhnend“ drei Sterne, bekommst du die Goldenen Nieten."],
	["bandmehr", "Tipp: Nimm vor der Bühne den Taktstock. Dann singen die Tiere vom Waldrand, und du dirigierst sie."],
	["bandmehr", "Tipp: Spielt mit der Band, wenn es draußen regnet. Bringt die Töpfe vor der Bühne zum Überlaufen, dann kommt ein Regenbogen."],
	["bandmehr", "Tipp: Bei Frage und Antwort spielt der Affe an der Bühne etwas vor, und du spielst es nach. Wie viele Runden schaffst du?"],
	["goldplatten", "Tipp: Spiel ein Lied mit der Band ganz durch und verpass höchstens zwei Scheiben. Dann hängt eine Goldene Schallplatte in deinem Haus, und du kannst sie anhören."],
	["glutaxt", "Tipp: Schaffst du zehn Hiebe genau im Takt, glüht deine Axt. Dann klatscht der ganze Wald mit."],
	["stumpf", "Tipp: Grab doch mal einen Stumpf aus. Drei Hiebe, und du siehst, wer darunter wohnt."],
	["tagesbaum", "Tipp: Jeden Tag ist irgendwo im Wald ein Baum geschmückt. Auf der Weltkarte steht, wo."],
	["wanderer", "Tipp: Kommt dir im Wald jemand Komisches entgegen? Sprich ihn an. Beim nächsten Mal erzählt er weiter."],
	["wanderer", "Tipp: Jeden Tag kommt ein seltener Besucher durch den Wald. Er bleibt stehen, wenn du nah genug bist."],
	["waldregie", "Tipp: Weht der Wind einen Hut vorbei, dann lauf hinein. Zwei Hüte übereinander gehen auch."],
	["fern_telefon", "Tipp: In Zone 2 klingelt eine Wurzel. Geh ruhig ran, der ganze Wald möchte dich sprechen."],
	["fern_maulwurf", "Tipp: In Zone 1 bringt ein Maulwurf Pakete. Er kommt immer am falschen Hügel heraus. Lauf schnell hin und wink!"],
	["fern_brief", "Tipp: In Zone 2 schreibt ein Baum Briefe. Jeden Tag kommen drei neue Beschwerden über seine Nachbarn."],
	["fern_pilzlift", "Tipp: Stell dich in Zone 3 auf den kleinen Pilz am großen Pilz. Er bringt dich elf Meter nach oben."],
	["fern_klettern", "Tipp: Auf drei besondere Bäume kannst du hinaufklettern. Sie stehen in Zone 4, 9 und 13. Oben wartet ein Nest."],
	["fern_windrad", "Tipp: Das Windrad in Zone 5 schläft immer ein. Kitzle es wach und stell dich davor, dann pustet es dich hoch."],
	["fern_hecken", "Tipp: Schneide in Zone 6 die drei Büsche. Nachts laufen sie herum, und du darfst auf ihnen reiten."],
	["fern_treibsand", "Tipp: Der Sand in Zone 7 kitzelt. Lauf ruhig hinein, er spuckt dich wieder aus."],
	["fern_froesche", "Tipp: In Zone 8 singen vier Frösche jeden Tag ein neues Lied. Tipp sie in derselben Reihenfolge an."],
	["fern_loch", "Tipp: In Zone 8, 10 und 13 gibt es kleine Höhlen. Hinten führt ein Gang zur nächsten."],
	["gaertner", "Tipp: Im Labyrinth in Zone 10 irrt Gustav herum. Er hat es selbst gepflanzt. Führ ihn hinaus!"],
	["fern_krimi", "Tipp: In Zone 11 hat jemand einen Kuchen gegessen. Frag alle drei, dann zeig auf den Dieb."],
	["stempelheft", "Tipp: In jeder Zone steht ein Pult mit einem Stempel für dein Heft. Eine volle Reihe bringt ein Geschenk."],
	["schatzkarte", "Tipp: Mach eine Schatzkarte im Rucksack auf. Bleib kurz stehen, dann siehst du den Plan. Am roten Kreuz wird gegraben."],
	["riesen217", "Tipp: Irgendwo am Waldweg steht ein Wander-Riese. Hackt ihn zusammen um, danach könnt ihr bis zum nächsten Tag auf ihm herumlaufen."],
	["riesen217", "Tipp: Auf einem gefallenen Riesen ziehen winzige Leute ein. Sie streiten sich um die besten Plätze. Schlichte, dann werden ihre Häuser schön."],
	["lichtung216", "Tipp: Die wandernde Lichtung steht jeden Tag woanders. In der Mitte liegt immer etwas Neues. Schau auf die Weltkarte."],
	["nachtglut", "Tipp: Nachts leuchten im Wald Pflanzen. Lauf mitten durch: Zwölf verschiedene spielen dir ein Lied."],
	["nachtregie", "Tipp: Jede Nacht passiert im Wald etwas anderes. Der Kompass und der Lichtstrahl zeigen dir, wo."],
	["schlafwandler", "Tipp: Ein Schlafwandler wacht auf, wenn du rennst oder er auf einen Ast tritt. Freunde räumen den Weg frei."],
	["gespenst", "Tipp: Gespenst Bettina hat Angst vor Menschen. Geh langsam, und erschreck dich, wenn sie Buh macht."],
	["polarlicht", "Tipp: Wo das Polarlicht den Boden berührt, wächst Himmelsgemüse. Es gibt sechs Sorten."],
	["nachtparty", "Tipp: Hörst du nachts Trommeln? Die Tiere feiern. Wer trampelt, erschreckt sie, wer schleicht, darf mittanzen."],
	["mondleiter", "Tipp: Die Leiter zum Mond muss nicht in einer Nacht fertig werden. Baumstämme machen sie am schnellsten länger."],
	["wanderstempel", "Tipp: Geh noch einmal zu einem geheimen Ort, den du schon kennst. Die Maus Mila stempelt ihn ab und zeigt dir einen neuen."],
]

## Update 170: Tipps der Orte aus neuort.gd (erst wenn sie da sind)
const NEUORT_TIPPS := [
	["tierhof", "Tipp: Wer ein Ei findet, trägt es im Tuch herum. Am Lagerfeuer schlüpft es schneller."],
	["tierfutter", "Tipp: Jedes Tier auf der Weide hat seinen Napf und ein Lieblingsessen aus dem Wald. Satte Tiere helfen euch, hungrige liegen nur herum."],
	["bienen", "Tipp: Je mehr Blumen auf der Bienenwiese wachsen, desto mehr Honig machen die Bienen."],
	["riesenkunst", "Tipp: An den großen Sockeln sägt ihr zusammen einen Bären, einen Affen und einen Opa aus dem Stamm."],
	["laden", "Tipp: Im kleinen Laden kannst du handeln. Ein guter Witz macht Kunden großzügig, zu viel Gier vertreibt sie."],
	["festwiese", "Tipp: Auf der Festwiese wechseln sich Zirkus und Holzfäller-Wettkampf ab. Die Tafel dort sagt dir, was als Nächstes kommt."],
	["rivale", "Tipp: Kasimir von Span gibt gern an. Wer seine Aufgaben schafft, merkt irgendwann, dass er eigentlich nett ist."],
	["kasduell", "Tipp: Alle paar Camp-Tage fordert Kasimir euch heraus. Wer verliert, trägt bis zum nächsten Mal ein Huhn auf dem Kopf."],
	["biber", "Tipp: Legt den Bibern Holz hin. Jeden Tag bauen sie ein Stück weiter, bis ein richtiger See mit Fischen da ist."],
	["seefische", "Tipp: Im Bibersee schwimmen zehn eigene Fische. Bei Regen, bei Nacht und in jeder Jahreszeit kommen andere. Der Schatten verrät, wer da ist."],
	["rathaus", "Tipp: In jedem Kapitel wählt das Camp einen neuen Bürgermeister im Rathaus-Baum. Auch ein Huhn darf antreten."],
	["affenwurf", "Tipp: Beim Affen-Weitwurf zählt erst der Schwung, dann der Winkel. In der Mitte fliegt Fips am weitesten."],
	["wackelturm", "Tipp: Hängt der Wackelturm nach links, leg den nächsten Stamm etwas nach rechts. Wer ihn umwirft, trägt den Blödelhut."],
	["tukanpost", "Tipp: Tukan Paule bringt deine Nachricht zu jedem Freund. Ein Wort bringt er aber immer durcheinander."],
	["schnecken", "Tipp: Feuere deine Schnecke im Takt an. Rufst du zu oft, erschrickt sie und versteckt sich im Haus."],
	["otterbach", "Tipp: Die Otter-Rutsche im Wald darf jeder benutzen. Zu mehreren hintereinander spritzt es am meisten."],
	["zweisaege", "Tipp: Mit der Säge für zwei fällt ein Riesenbaum auf einen Schlag. Zieht immer abwechselnd im gleichen Takt."],
	["fotoraetsel", "Tipp: Mach aus deinem besten Foto ein Rätsel. Wer steht zuerst dort, wo du es gemacht hast?"],
	["kapimehr", "Tipp: Neben dem Kapi-Stall steht ein Karren. Damit trägt dein Kapi noch mehr Holz. Und schwimmen kann es auch!"],
	["wippe", "Tipp: Auf der Kapi-Wippe fliegt ihr höher, wenn ein Freund vom Turm mitspringt."],
	["karussell", "Tipp: Schiebt das Tier-Karussell zusammen an, dann dreht es sich viel schneller."],
	["klausi", "Tipp: Klopft alle zugleich auf Klausis Rippen, dann hüpft ihm vor Freude der Kopf davon."],
	["elefant", "Tipp: Vorne auf dem Riesen-Elefanten lenkst du den Rüssel mit deinem Blick."],
	["krabbe", "Tipp: Klappert alle zugleich mit Ottilies Scheren, dann tanzt sie. Allein geht es auch, drücke dreimal schnell."],
	["blechdrache", "Tipp: Je mehr Freunde auf Funki mit den Flügeln schlagen, desto schneller steigt er. Wer unten bleibt, tritt den Blasebalg."],
	["schaukelstuhl", "Tipp: Gib dem Riesen-Schaukelstuhl Schwung, wenn er gerade unten durchschwingt. Dann schaukelt er am weitesten."],
	["kettenflieger", "Tipp: Schiebt den Pilz-Kettenflieger zusammen an, dann fliegen die Sitze weit nach außen."],
	["sumo", "Tipp: Beim Kapi-Sumo könnt ihr zu zweit auf einem Kapi sitzen oder gegeneinander drücken."],
	["riesenrad", "Tipp: Ganz oben im Goldenen Riesenrad seht ihr über alle Baumkronen. Bei Nacht ist es am schönsten."],
	["sternrakete", "Tipp: Fliegt mit der Rakete Sternschnuppe bei Nacht. Dann leuchtet das Feuerwerk am hellsten."],
	["holzriese", "Tipp: Drückt alle zugleich auf Holzriese Hugo, dann tanzt er mit euch."],
	["burg", "Tipp: An den Schleudern der Holzburg zeigt ein gelber Ring, wo dein Zapfen landet. Läutet die Glocke, wenn alle sitzen."],
	["bretter", "Tipp: Nimm am Sägebock Bretter auf die Schulter und stell dich bei einem Bauschild in den Kreis. Jedes Bauwerk macht Ausbauten billiger."],
	["huhnchef", "Tipp: Das Huhn mit dem Helm hält sich für den Vorarbeiter. Mach ihm Meldung, dann gibt es eine Note für deine Bäume von heute."],
	["vogelscheuche", "Tipp: Frag die Vogelscheuche, wie du heute aussiehst. Sie ist sehr ehrlich, und jeden Tag gefällt ihr etwas anderes."],
	["vogelscheuche", "Tipp: Setz der Vogelscheuche am Helfer-Hof deinen Hut auf. Dann sieht sie dir jeden Tag ein bisschen ähnlicher."],
	["konzertplakat", "Tipp: Hängen im Camp Plakate mit euren Gesichtern? Dann wartet am Konzert-Bogen ein großer Auftritt auf euch."],
	["nachtwaechter", "Tipp: Nachtwächter Alwin steht morgens am Lagerfeuer. Er weiß genau, was in der Nacht passiert ist."],
	["sondertag", "Tipp: Ab und zu ist Mondtag. Dann springst du dreimal so hoch, und die Stämme schweben. Verloren geht keiner."],
	["schmuckplatz", "Tipp: Auf den acht runden Steinen mit Blumen stellt ihr eigene Sachen auf. Geht nah heran, dann machen sie ihren Trick."],
	["campwurf", "Tipp: Gerade liegen am Platz Haufen zum Werfen. Fünfzehn Treffer bringen ein Schmuckstück. Pass auf, die Schneemänner und Melonenmänner werfen zurück."],
	["dorffest", "Tipp: Im Camp gibt es Sommerfest, Laternenfest und Halloween. Wer mitmacht, bekommt ein Andenken für die runden Steine."],
	["sondertag", "Tipp: Manche Tage sind verrückt: Riesenköpfe, Stummfilm oder Musical. Morgen ist alles wieder normal. Abschalten geht in den Einstellungen unter Komfort."],
	["dackel", "Tipp: Inspektor Wurst hat jeden Tag einen neuen Fall. Lauf dem Dackel hinterher, er riecht die Spuren schon."],
	["dackel", "Tipp: Huhn Erna sagt immer das Gegenteil. Das macht sie zu einer sehr guten Zeugin."],
	["hochzeit", "Tipp: Am Traubogen im Camp kannst du mit einem Freund heiraten. Ein Nein ist auch in Ordnung, dann bleibt ihr Freunde."],
	["hochzeit", "Tipp: Zwei Leute aus dem Camp möchten heiraten, aber es fehlt alles. Am Traubogen steht, wobei du helfen kannst."],
	["stubenwerk", "Tipp: Im Kleiderschrank in deinem Haus klopft es. Hör genau hin und klopf genauso oft zurück."],
	["stubenwerk", "Tipp: Gieß Zacharias in deinem Haus einmal am Tag. Am fünften Tag trägt er eine goldene Nuss."],
	["stubenwerk", "Tipp: Murkel schnitzt jede Nacht an deiner Werkbank. Steht es am Schild vor deinem Haus, ist er fertig."],
	["sockenland", "Tipp: Hinter dem Schrank wartet König Schorsch. Er sucht jeden Tag eine andere Socke, und sie kichert, wenn du nah dran bist."],
	["stubenwerk", "Tipp: Käsetisch, Donut-Sessel oder singender Fisch? In deiner Möbelkiste und am Affen-Flohmarkt gibt es lustige Möbel in vielen Farben."],
	["bettbaum", "Tipp: Wer in seiner Hütte ein Bett hat, wacht manchmal mit einem Baum darin auf. Drei Hiebe, und das Holz liegt auf dem Stapel."],
	["statue", "Tipp: Ist ein Freund kurz weg, wird er zur Statue. Schmück ihn mit Blumen und Hüten, bis er wiederkommt."],
	["fundbuero", "Tipp: Vergessenes Holz und verlorene Sachen landen im Fundbüro an der Südstraße. Dort holst du sie dir umsonst zurück."],
	["schattentheater", "Tipp: Im Schattentheater am Nordring machst du mit deinen Händen Tiere aus Schatten. Abends sitzt Publikum davor und wünscht sich etwas."],
	["schattentheater", "Tipp: Direktor Pino hat ein Programmheft. Darin stehen acht Stücke, und du kannst dein eigenes schreiben."],
	["schattentheater", "Tipp: Im Schattentheater wird dein Schatten größer, wenn du näher an die Lampe gehst. Zu zweit könnt ihr ganze Stücke spielen."],
	["kopfhoehle", "Tipp: In Zone 4 steht am Waldweg ein Baum auf dem Kopf. Klettere hinein, darunter wachsen die Bäume von der Decke."],
	["kopfhoehle", "Tipp: In der Kopfüber-Höhle fallen Bäume nach oben. Folge dem Stamm mit den Augen, dann weißt du, wo dein Holz ankommt."],
	["flohzirkus", "Tipp: Direktor Zick zieht mit seinem Flohzirkus durchs Camp. Bleib bei ihm stehen, wenn er anhält. Zu sehen gibt es nichts, aber das ist großartig."],
	["chamaeleon", "Tipp: Irgendwo im Camp steht jeden Tag Karl, das Chamäleon. Er tut so, als wäre er ein Ding. Achte auf Dinge mit Augen."],
	["waschhaus", "Tipp: Ronny der Waschbär wohnt am Westtor. Dort kannst du ihn anziehen, vom Hut bis zu den Schuhen."],
	["waschhaus", "Tipp: Ronny wäscht alles, was herumliegt. Schau mal an seine Leine: Vielleicht hängt da dein Geld. Oder Opa."],
	["waschhaus", "Tipp: An der Tafel neben Ronnys Bude plant ihr jeden Camp-Tag einen Keks-Raub. Jedes Mal klappt etwas anderes nicht."],
	["antwort", "Tipp: Manche Leute im Camp stellen dir Fragen. Gib ruhig eine freche Antwort. Sie merken sich das."],
	["quatschplatz", "Tipp: Auf dem Quatschplatz im Camp bist du Richter, Jury und Beschwerde-Stelle. Alle hören auf dich. Leider."],
	["eisdiele", "Tipp: In der Eisdiele im Camp gibt es Eis mit Harz, Moos und Affe. Jede Sorte wirkt ein bisschen anders."],
	["axtmalplatz", "Tipp: Am Axt-Malplatz bei der Werkstatt malst du dir deine eigene Axt an. Klinge, Stiel, Griff und Muster, und deine Freunde sehen es."],
	["pizza", "Tipp: In der Köhlerei steht ein Tisch für Pizza. Du darfst wirklich alles darauflegen, sogar einen alten Stiefel."],
	["erfinder215", "Tipp: Auf der Erfinder-Bühne lernst du den Beruf Erfinder. Bau eine Maschine und schau, was sie wirklich tut."],
	["rudi", "Tipp: Pumpel, das Eichhörnchen, hat Schulden. Fast jeden Camp-Tag geht seine Geschichte weiter. Schau unter Was wartet auf dich."],
	["campstreit", "Tipp: Am Vormittag zanken nördlich vom Feuer oft zwei Leute um ein Ding. Kitzle sie, dann vertragen sie sich."],
	["marotten", "Tipp: Jeder Helfer hat eine Marotte. Schau dir die Bewerber auf der Bank an, bevor du einen einstellst."],
	["campkatze", "Tipp: Fräulein Quer liegt immer dort, wo du gerade hinwillst. Sieh sie genau an, dann kannst du sie streicheln."],
	["zucht", "Tipp: Aus zwei verschiedenen Samen wächst im Zuchtgarten ein Baum, den es sonst nirgends gibt."],
]


## Plätze im Lagerplan, auf denen noch nichts steht (dort bleibt Wiese)
## Plätze aus dem Lagerplan, auf denen noch nichts steht und auch keine Bautafel: dort bleibt Wiese statt kahler Erde
func spass_zu() -> Array:
	var name_von := func(m: Node) -> String: return "KuerbisPlatz" if m == kuerbisball else str(m.name)
	return module.filter(func(m): return main.LP.PLAN.has(name_von.call(m)) and not main.baustellen.name_zu.has(name_von.call(m)) and (m.get("node") == null or not m.node.visible)).map(name_von)


func spass_tipps() -> Array:
	var t: Array = SPASS_TIPPS.filter(func(t): return get(t[0]).offen()).map(func(t): return t[1])
	t.append_array(NEUORT_TIPPS.filter(func(x): return get(x[0]).offen()).map(func(x): return x[1]))
	if not tierlehre.eintrag(ich()).is_empty():
		t.append("Tipp: Auch dein Begleiter lernt dazu. Die Katze übt am Teich, das Kapi und die Eule im Wald, das Äffchen beim Hacken.")
	if inseldorf.offen():
		t.append("Tipp: Im Dschungel-Dorf kocht Palma aus zwei Zutaten zehn verschiedene Suppen. Am Abend tanzen alle am Feuer.")
	if int(main.unlocked_zone) >= 11:  # Runde 196
		t.append("Tipp: Bei Kullers Turm in Zone 11 darfst du die Hebel auch umlegen, während er schon rollt.")
	if tagesding._da():  # Update 168
		t.append("Tipp: Jeden Tag steht irgendwo im Camp etwas Komisches. Radio Wald verrät dir, wo.")
	if campbesuch.offen():
		t.append("Tipp: Wem du im Wald geholfen hast, der besucht dich vielleicht im Camp. Red mit ihm, er hat etwas dabei.")
	if radiospur.offen():
		t.append("Tipp: Radio Wald gibt manchmal ein Rätsel auf. Dann ist an einem alten Ort im Wald etwas Neues los.")
	if main.haus and main.haus.stufe(ich()) >= 2 and (main.haus.daten(ich()).get("p", {}) as Dictionary).is_empty():  # Update 182: bis das erste Möbel umgestellt ist
		t.append("Tipp: Im Haus steht vorn eine Möbelkiste. Dort baust du Möbel und stellst sie hin, wo du willst.")
	if pakete.offen():
		t.append("Tipp: Am Packtisch packst du ein Geschenk ein und stellst es einem Freund vor die Hütte.")
	if int(main.unlocked_zone) >= 4:
		t.append("Tipp: Am Kapitel-Pfahl kannst du zurückspulen und sehen, wie euer Camp gewachsen ist.")
	t.append("Tipp: Spielst du richtig gut mit der Band, tanzen die Bäume rund ums Camp mit.")  # Update 170
	t.append("Tipp: Verlaufen? Bleib kurz stehen, dann zeigen dir Pfeile am Boden den Weg.")  # Update 169
	if rodeln and rodeln.offen():  # Update 170
		t.append("Tipp: Beim Rodeln auf der Winterinsel sammelst du Glocken. [E] gibt Schwung, und Schneemännern weichst du besser aus.")
	for x in [[24, "Tipp: Die Kristall-Orgel in Zone 24 kannst du selbst spielen. Nimm ein Lied auf, dann spielt es zu Hause auch die Band."], [22, "Tipp: Gib dem Goldkäfer Obst. Dann trägt er bis zu vier Leute durch den Wald."],
			[21, "Tipp: Die große Knospe niest bei jedem Wetter anders. Schau auch nachts und bei Regen vorbei."], [123, "Tipp: In der Sternen-Schmiede rufst du einen Stern und machst daraus ein Zierteil für dich."]]:  # Update 180
		if main.draussen.spaet.dinge[x[0]].fertig():
			t.append(x[1])
	if main.draussen.insel.ort.tag.offen():
		t.append("Tipp: Hauke Frost hat auf der Winterinsel jeden Camp-Tag eine neue Aufgabe. Die Pinguine bauen dafür eine Schneeburg.")
	if schneeball and schneeball.offen():
		t.append("Tipp: Bei der Schneeballschlacht baust du zuerst die Mauer hoch. Dahinter duckst du dich dann.")
	t.append("Tipp: Im ruhigen Modus klaut dir kein Affe etwas. Du findest ihn in den Einstellungen.")
	if main.mobile:
		t.append("Tipp: Halte den Finger lange auf etwas, dann steht da, was es ist.")
	return t


## Update 169: läuft gerade ein Spiel, bei dem [E] und Linksklick nur dorthin gehören? null = nein
func spiel() -> Node:
	for m in [affenwurf, wackelturm, schnecken, zweisaege, karaoke, bowling, tauziehen, kuerbisball, rodeln, schneeball, campwurf, eishockey, nilpferd, besserwisser, kissenkampf, handtuch, drachen, ruhebank, festwiese, bandsuche]:
		if m and m.taste() != "":
			return m
	return null


func prompt(t: Array) -> String:
	var m := get_node_or_null(str(t[1]))
	return m.prompt(t.slice(2)) if m else ""


func use(t: Array) -> void:
	var m := get_node_or_null(str(t[1]))
	if m:
		m.use(t.slice(2))


# ---------------------------------------------------------------- Bau-Helfer

func mat(c: Color) -> Material:
	var key := c.to_html()
	if not _mats.has(key):
		_mats[key] = main._mat(c)
	return _mats[key]


## Umriss für alles, was noch fehlt (Sammlungen, Preistafel): dunkle Form ohne eigene Farben
func umriss() -> Material:
	if not _mats.has("umriss"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.24, 0.2)
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.roughness = 1.0
		_mats["umriss"] = m
	return _mats["umriss"]


func glas() -> Material:
	if not _mats.has("glas"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.75, 0.92, 1.0, 0.22)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["glas"] = m
	return _mats["glas"]


## Kantige Kiste (kein eigener Körper: Kollision über kollision())
func kiste(parent: Node3D, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## Kantiger Zylinder (wenige Ecken = low-poly)
func rolle(parent: Node3D, r: float, h: float, pos: Vector3, c: Color, ecken := 7, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = ecken
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(c)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func teil(parent: Node3D, glb: String, name: String, pos: Vector3, ry := 0.0, sk := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/%s.glb" % glb, name)
	mi.position = pos
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * sk
	parent.add_child(mi)
	return mi


## Kollisions-Kisten: [[size, pos], ...]
func kollision(parent: Node3D, boxen: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	parent.add_child(body)
	for b in boxen:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	return body


## Kullertal, Wintertal oder Bad Schnarch: weit weg vom Wald
func im_tal(p: Vector3) -> bool:
	return [kullertal, wintertal, kurbad].any(func(t): return t and t.innen(p))


func schild(parent: Node3D, text: String, pos: Vector3, size: int, col: Color, ry := PI) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = ry
	parent.add_child(l)
	return l


const SPRECHBLASEN := preload("res://sprechblasen.gd")
const SPRECH_EBENE := 19  # eigene Bild-Ebene: beim Mitspielen in der Band blendet die Kamera alle Sprechblasen aus (bandheld.gd)


## Sprechblase (nur kurz sichtbar, wenn jemand etwas sagt). Gezeichnet wird sie in sprechblasen.gd, das Label hält nur Text und Ort
func blase(parent: Node3D, h: float) -> Label3D:
	return SPRECHBLASEN.neu(parent, h)


## Schaut der eigene Spieler auf diesen Weltpunkt (nah genug, Blick drauf)?
func schaut(ziel: Vector3, reich: float, genau := 0.82) -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	if main._flat(lp.global_position).distance_to(main._flat(ziel)) > reich or absf(lp.global_position.y - ziel.y) > 4.5:
		return false
	return main.interact.blick(ziel, self) > genau


func karte(wp: Vector3, icon: String, text: String) -> void:
	if main.stationen:
		main.stationen.fremd = [wp, main.icon_tex(icon), text]


func nah(n: Node3D, r: float) -> bool:
	var lp = main.local_player
	return lp != null and n != null and main._flat(lp.global_position).distance_to(main._flat(n.global_position)) < r


## Freien Platz im Camp suchen: nichts darf ineinander stecken, auch nicht mit den anderen Orten von hier.
## Der Host sucht einmal (endgueltig) und merkt sich den Platz in prog.fk_platz: alle sehen dasselbe, auch nach dem Laden.
## Bäume auf dem Bauplatz werden gerodet (der Host), der Ewige Hain bleibt frei.
func platz(n: Node3D, p: AABB, ringe: Array, endgueltig := false, mitte := Vector3.INF, grosse := false) -> void:
	if main.lager_platz(n, p, true):  # Update 132: fester Platz oder freier Bauplatz aus dem Lagerplan
		return
	var fest: Array = main.prog.get("fk_platz", {}).get(n.name, [])
	if fest.size() == 4:  # Update 113: alte Plätze (3 Werte, vor der Lager-Ordnung) werden neu gesucht
		n.position = Vector3(float(fest[0]), 0, float(fest[1]))
		n.rotation.y = float(fest[2])
		if multiplayer.is_server():
			_roden(n, p)
		return
	var c: Vector3 = main.CENTER if mitte == Vector3.INF else mitte
	var meiden := [[main.HAIN_POS, main.HAIN_HALF * 1.45 + 7.0]]
	var andere := []  # Plätze der anderen Orte von hier (Welt-AABB)
	for m in module:
		var o: Node3D = m.get("node")
		if o and o != n and o.is_inside_tree():
			andere.append(o.global_transform * m.PLATZ)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	if grosse:  # lange Stege und Bäche (über 8 m) übersieht _treffer
		for mi in alle:
			if mi.mesh and mi.is_visible_in_tree() and not n.is_ancestor_of(mi):
				var gb: AABB = mi.global_transform * mi.get_aabb()
				if gb.size.y > 0.3 and gb.size.length() > 8.0 and gb.size.length() < 20.0:
					andere.append(gb)
		if main.viertel and main.viertel.node:  # nicht im Holzfäller-Viertel und nicht direkt hinter seinem Zaun
			var v = main.viertel
			andere.append(v.node.global_transform * AABB(Vector3(-v.HX - 4.0, 0, -v.HZ - 4.0), Vector3(v.HX * 2.0 + 8.0, 4.0, v.HZ * 2.0 + 8.0)))
	var hh: Node3D = main.holzhof.node if main.holzhof else null
	var best := 1e12
	var wahl := c
	var dw := 0.0
	for abst in ringe:
		for w in 24:
			var ang := w * TAU / 24.0
			var q: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			q.y = 0
			n.position = q
			var zu: Vector3 = main._flat(main.CENTER) - q  # Vorderseite zur Camp-Mitte
			n.rotation.y = atan2(-zu.x, -zu.z)
			var sc: float = q.distance_to(c) + main.lager_strafe(n) + main.lplan.strafe(n, p)
			for md in meiden:
				if main._flat(q).distance_to(main._flat(md[0])) < float(md[1]):
					sc += 5000.0
			sc += baeume_auf(n, p).size() * 8.0  # roden geht, aber lieber wenig
			var wb: AABB = n.global_transform * p
			for ab in andere:
				if (ab as AABB).intersects(wb):
					sc += 3000.0
			if sc >= best:
				continue
			sc += main.stationen._treffer(n, alle, p).size() * 1000.0
			if hh and hh.is_inside_tree() and (hh.global_transform * main.holzhof.PLATZ).intersects(n.global_transform * p):
				sc += 1000.0
			if sc < best:
				best = sc
				wahl = q
				dw = n.rotation.y
	n.position = wahl
	n.rotation.y = dw
	if endgueltig and multiplayer.is_server():
		var fp: Dictionary = main.prog.get("fk_platz", {})
		fp[n.name] = [snappedf(wahl.x, 0.01), snappedf(wahl.z, 0.01), snappedf(dw, 0.0001), 113]
		main.prog["fk_platz"] = fp
		n.rotation.y = fp[n.name][2]
		n.position = Vector3(fp[n.name][0], 0, fp[n.name][1])
		_roden(n, p)
		main.sync_prog.rpc(main.prog)


## Stehende Bäume im Bauplatz (auch in noch gesperrten Zonen, die sieht man ja)
func baeume_auf(n: Node3D, p: AABB) -> PackedInt32Array:
	var out := PackedInt32Array()
	var inv: Transform3D = n.global_transform.affine_inverse()
	var wb: AABB = n.global_transform * p
	var ch: float = main.CHUNK
	for cx in range(floori((wb.position.x - 3.0) / ch), floori((wb.end.x + 3.0) / ch) + 1):
		for cz in range(floori((wb.position.z - 3.0) / ch), floori((wb.end.z + 3.0) / ch) + 1):
			for i in main.chunk_trees.get(Vector2i(cx, cz), PackedInt32Array()):
				if main.t_state[i] != 0 or main.t_zone[i] == 0:
					continue
				var lp: Vector3 = inv * main.tree_pos(i)
				var r: float = main.tree_r(i) + 0.5
				if lp.x > p.position.x - r and lp.x < p.end.x + r and lp.z > p.position.z - r and lp.z < p.end.z + r:
					out.append(i)
	return out


## Host: Bäume auf dem Bauplatz weg (wie beim Ausbau der Basis)
func _roden(n: Node3D, p: AABB) -> void:
	var ids := baeume_auf(n, p)
	if ids.is_empty():
		return
	for i in ids:
		main.t_state[i] = 2
	main.set_tree_states.rpc(ids, 2)


## Clients: kommt der feste Platz vom Host, dorthin umziehen
func _process(_delta: float) -> void:
	if not main.in_game:
		return
	if main.local_player and not main.prog.is_empty():
		var z: int = main.zone_at(main.local_player.global_position)
		for y in [z, z + 1, z - 1]:  # Update 214: die Plätze der Zone, bevor man dort ist
			if y <= int(main.unlocked_zone) and not waldplatz.fertig(y):
				waldplatz.weiter(y)
				break
	if multiplayer.is_server():
		return
	var fp: Dictionary = main.prog.get("fk_platz", {})
	for m in module:
		var n: Node3D = m.get("node")
		var f: Array = fp.get(str(n.name), []) if n else []  # wie in platz(): der Name des Ortes, nicht des Moduls
		if n and f.size() == 4 and (absf(n.position.x - float(f[0])) > 0.01 or absf(n.position.z - float(f[1])) > 0.01):
			n.position = Vector3(float(f[0]), 0, float(f[1]))
			n.rotation.y = float(f[2])


# ---------------------------------------------------------------- Spaß-Ecke: gemeinsame Helfer

var _alter := {}                # Modul -> Sekunden im Spiel
var schritt := 0.0              # handytempo.gd: so viel Zeit ist vergangen, wenn ein ferner Ort nur jedes vierte Bild dran ist


## Frisch gebaut: unter dem Boden warten, bis der Platz feststeht
func verstecken(m: Node) -> void:
	m.node.position.y = -60.0
	m.node.visible = false


## Jeden Frame: Platz suchen (Host, einmal, nach t Sekunden, wenn das ganze Camp steht) und dann zeigen
func setzen(m: Node, t: float) -> void:
	var n: Node3D = m.node
	if n.visible:
		return
	_alter[m] = float(_alter.get(m, 0.0)) + (schritt if schritt > 0.0 else get_process_delta_time())
	var da: bool = main.prog.get("fk_platz", {}).get(n.name, []).size() == 4
	if multiplayer.is_server():
		if not da and float(_alter[m]) < t or main.prog.is_empty():
			return
		platz(n, m.PLATZ, m.RINGE, true, Vector3.INF, true)
		var fp: Dictionary = main.prog.get_or_add("fk_platz", {})
		var hier := [snappedf(n.position.x, 0.01), snappedf(n.position.z, 0.01), snappedf(n.rotation.y, 0.0001), 113]
		if fp.get(n.name, []) != hier:  # Update 161: auch Orte aus dem Lagerplan melden, sonst sehen Gäste sie nie
			fp[n.name] = hier
			main.sync_prog.rpc(main.prog)
		n.visible = true
		main.baustellen.wiese_neu = true  # jetzt liegt hier auch Kies
		pflanzen_neu(n.position)
	elif da:
		var f: Array = main.prog.fk_platz[n.name]
		n.position = Vector3(float(f[0]), 0, float(f[1]))
		n.rotation.y = float(f[2])
		n.visible = true
		main.baustellen.wiese_neu = true  # jetzt liegt hier auch Kies
		pflanzen_neu(n.position)


## Büsche und Gras wachsen nicht in die Orte der Spaß-Ecke und nicht vor die Musikanten (main._plant_chunk)
func frei_halten(p: Vector3) -> bool:
	for s in SPASS:
		var m: Node = get(s)
		if m == null:
			continue
		var n: Node3D = m.node
		if n and n.visible and n.position.distance_squared_to(p) < 64.0 and (m.PLATZ as AABB).grow(0.7).has_point(n.global_transform.affine_inverse() * p + Vector3(0, 0.5, 0)):
			return true
	if radiospur and radiospur.frei(p):
		return true
	if waldplatz.frei(p) or fern_domino and fern_domino.frei(p):
		return true
	if tagesding and tagesding.frei(p) or chamaeleon and chamaeleon.frei(p):
		return true
	return (musikanten != null and musikanten.frei_halten(p)) or (bandsuche != null and bandsuche.frei_halten(p)) or (bandtour != null and bandtour.frei_halten(p)) or (affendorf != null and affendorf.frei(p))


## Pflanzen rund um einen neuen Ort neu setzen lassen (main baut fehlende Blöcke in der Nähe von selbst wieder auf)
func pflanzen_neu(p: Vector3) -> void:
	main.pflanz_stand += 1
	for x in [-6.0, 6.0]:
		for z in [-6.0, 6.0]:
			var k := Vector2i(floori((p.x + x) / main.CHUNK), floori((p.z + z) / main.CHUNK))
			for mmi in main.plant_vis.get(k, []):
				mmi.queue_free()
			main.plant_vis.erase(k)
			natur.wiesen.neu(k)


func steht_bei(peer: int, n: Node3D, r: float) -> bool:
	var p = main._player(peer)
	return p != null and n != null and main._flat(p.global_position).distance_to(main._flat(n.global_position)) < r


## Spiele ich gerade ein Lied (Band, Karaoke, Gitarre) oder ein Duell? Dann geht von selbst kein Fenster auf und keine Szene los
func im_lied() -> bool:
	var i: int = main._my_id()
	return bandheld.spiele or schattentheater.spiele or (karaoke.phase == "singt" and i in karaoke.saenger) or gitarre.spieler.has(i) or duell.meine_seite() >= 0
	return bandheld.spiele or viersaiten.wer != null or (karaoke.phase == "singt" and i in karaoke.saenger) or gitarre.spieler.has(i) or duell.meine_seite() >= 0


func ich() -> String:
	return main._pname(main._my_id())


## Tages-Zähler je Spieler (nach Namen). Ein Tag ist ein Camp-Tag: nach der Nacht im Camp ist alles wieder frei.
func camp_tag() -> String:
	return "c%d" % main.draussen.klima.tage()


## main.prog.tag_limit {tag, n: {"Name|was": Zahl}}
func heute_n(peer: int, was: String) -> int:
	var d: Dictionary = main.prog.get("tag_limit", {})
	return int(d.get("n", {}).get("%s|%s" % [main._pname(peer), was], 0)) if str(d.get("tag", "")) == camp_tag() else 0


func heute_frei(peer: int, was: String, hoechstens: int) -> bool:
	return heute_n(peer, was) < hoechstens


func heute_plus(peer: int, was: String) -> void:
	var d: Dictionary = main.prog.get("tag_limit", {})
	var n: Dictionary = d.get("n", {}).duplicate() if str(d.get("tag", "")) == camp_tag() else {}
	n["%s|%s" % [main._pname(peer), was]] = heute_n(peer, was) + 1
	main.prog["tag_limit"] = {"tag": camp_tag(), "n": n}


func bild(parent: Node, icon: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = main.icon_tex(icon)
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(t)
	return t


## Großes Fenster neben dem Ding: die Kamera dreht sich so, dass es links davon stehen bleibt (wie bei den Stationen)
func oeffnen(m: Node, wo := Vector3.INF) -> void:
	var k := "fk_" + str(m.name)
	main.station_pos[k] = wo if wo != Vector3.INF else m.node.global_position
	main.open_overlay(k)
	main.station_pos.erase(k)  # nur für den Kamera-Schwenk, sonst wäre es eine echte Station


func fill(kind: String) -> void:
	var m := get_node_or_null(kind.trim_prefix("fk_"))
	if m:
		m.fill()


## Kontrollbild mit offenem Fenster (auch bei --nohud)
func zeig_fenster(m: Node, wo := Vector3.INF) -> void:
	oeffnen(m, wo)
	main.overlay_layer.visible = true
	main.overlay.visible = true
	await get_tree().create_timer(0.9).timeout


## --spass=modul,modul: nur diese Bilder der Spaß-Ecke
func posen_spass(namen: PackedStringArray) -> void:
	for s in namen:
		if not s in SPASS and not s in LEBEN and not s in EINFALL and not s in ["wuensche", "spassrekorde", "museum", "aufstellen", "fuhrpark"]:
			continue
		var ab: int = main.shot_posen.size()
		get(s).posen()
		for i in range(ab, main.shot_posen.size()):  # vor jedem Bild das Fenster vom letzten zumachen
			var cb: Callable = main.shot_posen[i][1]
			main.shot_posen[i][1] = func():
				main.open_overlay("")
				await cb.call()


func preis(f: float) -> float:
	return f * main.zone_value(main.unlocked_zone) * main.lohn_mult()


func heute() -> String:
	return Time.get_date_string_from_system()


## Update 196: was nach der Spielzeit wiederkommt (Bandwagen, Zettelbaum, Taverne, Bonsai). FRISCH Nächte im Camp sind etwa eine Stunde.
## seit = camp_tag() vom letzten Mal. 0 = es ist wieder so weit, auch bei alten Ständen, dort steht noch ein Datum
const FRISCH := 5

func naechte(seit: String) -> int:
	var weg: int = main.draussen.klima.tage() - seit.trim_prefix("c").to_int()
	return FRISCH - weg if seit.begins_with("c") and weg >= 0 and weg < FRISCH else 0


func naechte_text(seit: String) -> String:
	var n := naechte(seit)
	return "Nach der nächsten Nacht im Camp geht es wieder." if n <= 1 else "In %d Nächten geht es wieder." % n


## Host: voller Lohn nur einmal am echten Tag, danach ein Viertel. So bringt öfter spielen Spaß, aber kein Einkommen
func tageslohn(was: String) -> float:
	var d: Dictionary = main.prog.get("tageslohn", {})
	if str(d.get("tag", "")) != heute():
		d = {"tag": heute(), "da": []}
	main.prog["tageslohn"] = d
	if was in d.da:
		return 0.25
	d.da.append(was)
	return 1.0


func abend() -> bool:
	return main.day_time > 0.68 or main.day_time < 0.22


# ---------------------------------------------------------------- Prüfen

## Neuer Ort (ort7), dessen Zone noch zu ist: Karte und Holzschild wissen dann Bescheid. 0 = steht schon oder kein neuer Ort
func noch_zu(nm: String) -> int:
	for m in module:
		if str(m.name) == nm and m.get("ab") != null and not m.offen():
			return m.ab
	return 0


func selbsttest() -> Array:
	var f := []
	for m in [badehaus, wetterhaus, papier, zeitung, harzkueche, leuchtturm, ruhm, wunder, gasthuette, tierhof, tierfutter, bienen, riesenkunst, laden, festwiese, rivale, kasduell, zucht, biber, seefische, rathaus, wippe, karussell, klausi, elefant, kugelbahn, wolkenmaschine, nussknacker, seifenblasen, spiegelhaus, minicamp, spieluhr, eisdiele, quatschplatz, waschhaus, axtmalplatz, erfinder215]:
		if m.node == null:
			m.errichten(false)
			m.set_meta("probe", true)
	for m in module:
		f.append_array(m.selbsttest())
	f.append_array(sprechblasen.selbsttest())
	f.append_array(aufstellen.selbsttest())
	f.append_array(waldplatz.selbsttest())
	if not orte_alle:  # neue Orte nur für die Prüfung gebaut: wieder weg, sie kommen mit ihrer Zone
		for m in [badehaus, wetterhaus, papier, zeitung, harzkueche, leuchtturm, ruhm, wunder, gasthuette, tierhof, tierfutter, bienen, riesenkunst, laden, festwiese, rivale, kasduell, zucht, biber, seefische, rathaus, wippe, karussell, klausi, elefant, kugelbahn, wolkenmaschine, nussknacker, seifenblasen, spiegelhaus, minicamp, spieluhr, eisdiele, quatschplatz, waschhaus, axtmalplatz, erfinder215]:
			if m.uhr >= 0.0 and m.has_meta("probe"):
				orte.erase(m.node)
				m.node.free()
				m.node = null
				m.figur = {}
				m.remove_meta("probe")
	f.append_array(_geld_test())
	f.append_array(_ziel_test())
	for z in main.MAX_ZONE:  # Musikant und Geschichten-Figur einer Zone stehen getrennt
		var mp: Vector3 = musikanten.pos(z + 1)
		if mp != Vector3.INF and mp.distance_to(main._flat(zonenleute.ort(z + 1).p)) < 13.9:
			f.append("musikant neben geschichte z%d" % (z + 1))
	print("U125 SELBSTTEST %d Module, Fehler: %s" % [module.size(), str(f)])
	return f


## 100 Prozent müssen zu schaffen sein: Sammelbuch, Museum und Erfolge zeigen nur, was es im Spiel auch gibt
func _ziel_test() -> Array:
	var f := []
	var war := [main.prog.book.duplicate(), main.inv.get(1, {}).duplicate(), main.prog.get("buch", []).duplicate()]
	main.prog.book.erase("item_thron")
	var mult: float = main.book_mult()
	main._give(1, "thron", 1)
	if not main.prog.book.has("item_thron") or absf(main.book_mult() - mult) > 0.0001:
		f.append("Gebautes fehlt im Sammelbuch oder gibt Geld-Bonus")
	main.prog["buch"] = [0]
	if not museum.hat(1, "seite"):
		f.append("Museum nimmt keine Tagebuch-Seite")
	if main.book_entries().filter(func(e): return str(e[0]).begins_with("helfer")).size() != main.hmarkt.ARTEN:
		f.append("Sammelbuch will Helfer, die es nicht gibt")
	if main.ERFOLG_REICH > 7.0e6:  # so viel verdient der Prüf-Spieler bis zum Mega-Baum
		f.append("Erfolg Holz-Baron ist zu weit weg")
	main.prog["book"] = war[0]
	main.inv[1] = war[1]
	main.prog["buch"] = war[2]
	return f


## Niemand soll sich mit Kaufen und Verkaufen, Angeln, Willi oder Axtwerfen reich klicken können
func _geld_test() -> Array:
	var f := []
	var war := [main.unlocked_zone, main.money, main.prog.get("tag_limit"), main.prog.get("axtwurf"), main.inv.get(1, {}).duplicate()]
	for z in [1, 3, 10, 25]:
		main.unlocked_zone = z
		for w in main._geld_wege():
			if float(w[2]) > float(w[1]) + 0.001:
				f.append("Geld-Trick Zone %d %s: kostet %.2f, bringt %.2f" % [z, w[0], w[1], w[2]])
		var fang := 0.0
		for e in main.FISH_TABLE:
			fang += float(e[1]) * (preis(e[2]) + main.verkauf_max(e[0]))
		if fang > preis(3.0):  # rund 10 Fänge je Minute. Prüf-Spieler mit Bäumen: 10 bis 40 je Minute in den ersten Stunden, später mehr
			f.append("Angeln bringt zu viel: %.1f Stämme je Fang" % (fang / preis(1.0)))
	var g := 0.0  # Willi: alle Würfe genau durchgerechnet
	var n := {}
	for i in 216:
		var w: int = main.spiel.wert([i % 6 + 1, i / 6 % 6 + 1, i / 36 + 1])
		n[w] = int(n.get(w, 0)) + 1
	for a in n:
		for b in n:
			if a > b:
				g += n[a] * n[b] * (5.0 if a >= 100 else 2.0) / 46656.0
	if g >= 1.0 or g < 0.9:
		f.append("Willi zahlt %.3f je Einsatz" % g)
	main.prog.erase("tag_limit")
	main.money = 0.0
	for i in 8:
		main.feste.req_wurf(250)
	if main.money > preis(25.0) or main.money <= 0.0:
		f.append("Axtwerfen: %.1f Stämme" % (main.money / preis(1.0)))
	var t0: int = int(main.prog.get("klima", {}).get("tage", 0))
	if heute_frei(1, "axtwurf", 3):
		f.append("Tageszähler zählt nicht")
	var k: Dictionary = main.prog.get_or_add("klima", {})
	k["tage"] = t0 + 1
	if not heute_frei(1, "axtwurf", 3):
		f.append("Tageszähler nach der Camp-Nacht noch voll")
	k["tage"] = t0
	main.unlocked_zone = war[0]
	main.money = war[1]
	main.inv[1] = war[4]
	for e in [["tag_limit", war[2]], ["axtwurf", war[3]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


## --u125: Kontrollbild-Posen, --orte7: nur die neuen Orte
func posen() -> void:
	for m in module:
		if not orte_alle or m.get("ab") != null or m == polaroid:
			m.posen()


## --u163: Affen-Dorf, Theater, Waldaffen, Waschbär, Tierbuch
func posen_affen(nur := "") -> void:
	for m in [affendorf, affentheater, affenbande, waschbaer, tierbuch]:
		if nur == "" or str(m.name).to_lower().contains(nur):
			m.posen()


## --u125check: steckt etwas ineinander?
func check() -> void:
	await get_tree().create_timer(18.0).timeout
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for m in module:
		var n: Node3D = m.get("node")
		if n == null:
			continue
		for z in main.stationen._treffer(n, alle, m.PLATZ):
			print("U125CHECK ", m.name, " ", z.get_path(), " ", z.global_position)
		for m2 in module:
			var n2: Node3D = m2.get("node")
			if m2 != m and n2 and m2.get_index() > m.get_index() and (n.global_transform * m.PLATZ).intersects(n2.global_transform * m2.PLATZ):
				print("U125CHECK ", m.name, " überlappt ", m2.name)
		print("U125CHECK platz ", m.name, " ", n.global_position, " dreh ", snappedf(n.rotation.y, 0.01), " Bäume drin ", baeume_auf(n, m.PLATZ).size(), " Abstand Mitte ", snappedf(main._flat(n.global_position).distance_to(main._flat(main.CENTER)), 0.1))
		for z in m.innen_check():
			print("U125CHECK innen ", m.name, " ", z)
	print("U125CHECK fertig")


## Innen-Check: Teile eines Ortes mit gleicher Außenfläche (Z-Fighting), im Ort-Raum gerechnet.
## Böden am Boden (y = 0) zählen nicht, die sieht man nicht.
func innen(n: Node3D, ausnahmen := []) -> Array:
	var out := []
	var inv: Transform3D = n.global_transform.affine_inverse()
	var teile := []
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree() and mi.mesh is BoxMesh and not mi.name in ausnahmen:
			var t: Transform3D = inv * mi.global_transform
			if t.basis.get_euler().length() < 0.001:  # nur nicht gedrehte Kisten sind genau vergleichbar
				teile.append([mi, t * mi.get_aabb()])
	for i in teile.size():
		var ba: AABB = teile[i][1]
		for j in range(i + 1, teile.size()):
			var bb: AABB = teile[j][1]
			var x: AABB = ba.grow(0.001).intersection(bb.grow(0.001))
			if x.size.x <= 0.0 or x.size.y <= 0.0 or x.size.z <= 0.0:
				continue
			if x.size.x > 0.01 and x.size.y > 0.01 and x.size.z > 0.01:
				out.append("%s steckt in %s (%.3f m³) bei %s" % [teile[i][0].name, teile[j][0].name, x.get_volume(), str(x.get_center())])
				continue
			for ax in 3:
				for seite in [0, 1]:
					var fa: float = ba.position[ax] if seite == 0 else ba.end[ax]
					var fb: float = bb.position[ax] if seite == 0 else bb.end[ax]
					if absf(fa - fb) > 0.002 or (ax == 1 and seite == 0 and absf(fa) < 0.002):
						continue
					var fl: float = x.size[(ax + 1) % 3] * x.size[(ax + 2) % 3]
					if fl > 0.01:
						out.append("%s / %s Achse %d (%.2f m²) bei %s" % [teile[i][0].name, teile[j][0].name, ax, fl, str(x.get_center())])
	return out
