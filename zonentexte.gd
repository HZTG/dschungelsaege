extends RefCounted
## Update 132 Texte und Schritte der 25 Zonen-Geschichten (zonenleute.gd spielt sie ab).
## Je Zone: n Name, g Begrüßung (Sprechblase), dank Schlusswort, s Schritte [Art, Werte, was die Figur sagt].
## Arten: reden {wann} · orte {m Modell, n, tun, setzen} · foto {motiv} · bring {item, n} · blatt {} · dick {} · rennen {sek}
##        raetsel {f, a, r} · tanz {e Emote-Art}

const LEUTE := [
	{},
	{"n": "Bambusflechter Hiro", "g": "Hallo! Magst du Körbe?", "s": [
		["orte", {"m": "Kistchen", "n": 3, "tun": "Korb-Kiste aufheben"}, "Der Wind hat meine drei Flechtkisten im Bambus verteilt. Hilfst du mir suchen?"],
		["raetsel", {"f": "Woraus flechte ich meine Körbe?", "a": ["Aus Spaghetti", "Aus Bambus", "Aus Stein"], "r": 1}, "Alle da! Jetzt eine Frage für echte Flechter."],
		["tanz", {"e": "jubel"}, "Richtig! Der Korb ist fertig. Mach mit mir die Jubel-Pose! Drück [T] und wähl sie aus."]],
		"dank": "Mein schönster Korb. Den nenne ich nach dir!"},
	{"n": "Zapfensammler Knut", "g": "Hohoho, Zapfen!", "s": [
		["orte", {"m": "Vogelhaus", "n": 3, "tun": "Vogelhaus aufstellen", "setzen": true}, "Die Vögel im Kiefernhain brauchen Häuschen. Stell drei auf, ich habe die Stellen mit Erde markiert."],
		["foto", {"motiv": ["tier", "kapi", "affe", "freund", "selfie"]}, "Jetzt fehlt ein Bild fürs Vogelhaus-Heft. Knips hier im Hain ein Tier, einen Freund oder dich selbst mit [P]."],
		["bring", {"item": "harz", "n": 2}, "Zum Dichtmachen der Dächer brauche ich noch 2 Harz."]],
		"dank": "Hörst du das Zwitschern? Das gilt dir."},
	{"n": "Farn-Mädchen Fina", "g": "Psst, hier wohnen Farne.", "s": [
		["blatt", {}, "Ich sammle Blätter. Hast du schon ein gepresstes Blatt aus der Farn-Senke im Album? Beim Fällen segelt manchmal eins herunter."],
		["orte", {"m": "Nest", "n": 4, "tun": "Nest zudecken"}, "Oh, wie hübsch! Jetzt decken wir die vier Nester im Farn zu, damit die Eier warm bleiben."],
		["reden", {"wann": "nacht"}, "Komm heute Nacht wieder. Dann zeige ich dir ein Geheimnis."]],
		"dank": "Siehst du? Nachts leuchten die Farnspitzen ganz leise."},
	{"n": "Gummimacher Gero", "g": "Boing! Alles aus Gummi.", "s": [
		["rennen", {"sek": 40.0}, "Meine neuen Sohlen müssen getestet werden. Lauf zur roten Fahne, so schnell du kannst!"],
		["dick", {}, "Die Sohlen halten! Für die nächsten brauche ich einen richtig dicken Gummibaum. Fäll einen in dieser Zone."],
		["tanz", {"e": "jump"}, "Und jetzt der Härtetest: Hüpf mal! Drück [T] und wähl Juhu!"]],
		"dank": "Boing, boing! Die Sohlen sind perfekt."},
	{"n": "Köchin Ama", "g": "Hunger? Ich koche!", "s": [
		["bring", {"item": "banane", "n": 3}, "Heute gibt es Bananenpfanne. Bringst du mir 3 Bananen?"],
		["orte", {"m": "Kistchen", "n": 3, "tun": "Gewürzkiste holen"}, "Mmh. Aber wo sind meine Gewürze? Drei Kisten stehen irgendwo hier im Hain."],
		["raetsel", {"f": "Was kommt zuletzt in die Bananenpfanne?", "a": ["Ein alter Stiefel", "Sägespäne", "Ein Löffel Honig"], "r": 2}, "Fast fertig! Aber was kommt zum Schluss hinein?"]],
		"dank": "Probier mal! Das Rezept bleibt unter uns."},
	{"n": "Bootsbauer Tamo", "g": "Ahoi, Landratte!", "s": [
		["dick", {}, "Für mein Boot brauche ich einen dicken Teak-Baum. Fäll einen, ich hole mir die Planken dann selbst."],
		["bring", {"item": "harz", "n": 3}, "Das wird ein stolzer Kiel! Mit 3 Harz mache ich ihn dicht."],
		["foto", {"motiv": ["baum", "selfie", "freund"]}, "Vor der ersten Fahrt gehört ein Foto dazu. Knips hier im Tal einen Baum oder dich selbst."]],
		"dank": "Sie heißt Teakliesel. Beim nächsten Regen schwimmt sie!"},
	{"n": "Nebelwanderin Nele", "g": "Wer kommt da im Nebel?", "s": [
		["orte", {"m": "Laternchen", "n": 4, "tun": "Laterne aufstellen", "setzen": true}, "Im Nebel verläuft man sich leicht. Stell bitte vier Laternen auf."],
		["reden", {"wann": "nacht"}, "Komm bei Nacht zurück, dann sehen wir, ob man ihnen folgen kann."],
		["rennen", {"sek": 45.0}, "Sie leuchten! Probier es aus und lauf den Weg bis zur Fahne."]],
		"dank": "Jetzt findet jeder nach Hause. Danke, Lichtbringer."},
	{"n": "Botanikerin Odette", "g": "Bitte nicht auf die Orchideen treten!", "s": [
		["blatt", {}, "Mir fehlt ein Blatt vom Orchideenbaum. Hast du eins im Album?"],
		["raetsel", {"f": "Wo wachsen viele Orchideen am liebsten?", "a": ["Oben auf Bäumen", "Tief im Meer", "Im Backofen"], "r": 0}, "Ein Prachtstück! Und jetzt teste ich dich."],
		["orte", {"m": "Hinweisschild", "n": 3, "tun": "Schild aufstellen", "setzen": true}, "Sehr gut! Hilf mir noch, drei Schilder aufzustellen, damit keiner die Blumen zertritt."]],
		"dank": "Du bekommst eine Blume mit deinem Namen: Holzfällera mutiga."},
	{"n": "Geigenbauer Marlo", "g": "Hörst du? Das Holz singt.", "s": [
		["dick", {}, "Dickes Mahagoni klingt am schönsten. Fäll mir einen dicken Baum hier in der Schlucht."],
		["bring", {"item": "harz", "n": 4}, "Was für ein Klang! Mit 4 Harz mache ich den Bogen griffig."],
		["tanz", {"e": "gitarre"}, "Meine Geige ist fertig. Spielst du mit? Drück [T] und zeig deine Luftgitarre!"]],
		"dank": "Bravo! Wir zwei gehören auf eine Bühne."},
	{"n": "Froschforscher Quirin", "g": "Quak. Verzeihung, Guten Tag.", "s": [
		["orte", {"m": "Zettel", "n": 4, "tun": "Notizzettel aufheben"}, "Meine Froschnotizen sind weggeflogen! Vier Zettel müssen hier im Sumpf liegen."],
		["raetsel", {"f": "Womit fängt ein Frosch seine Fliegen?", "a": ["Mit der Zunge", "Mit einem Netz", "Mit dem Po"], "r": 0}, "Danke! Aber Zettel 3 ist nass geworden. Weißt du noch, was da stand?"],
		["reden", {"wann": "nacht"}, "Natürlich! Nachts singen sie am lautesten. Komm im Dunkeln zum Froschkonzert."]],
		"dank": "Quaak, quak, quaaak! Das war die zweite Strophe."},
	{"n": "Kletterin Liana", "g": "Schwindelfrei?", "s": [
		["rennen", {"sek": 40.0}, "Erst aufwärmen! Lauf zur Fahne, bevor die Zeit um ist."],
		["orte", {"m": "Hinweisschild", "n": 3, "tun": "Kletter-Schild aufstellen", "setzen": true}, "Gute Beine! Jetzt markieren wir drei sichere Kletterstellen."],
		["foto", {"motiv": ["selfie", "freund"]}, "Und nun ein Gipfelfoto. Mach hier ein Selfie: [P] und dann zweimal [1]."]],
		"dank": "Das Bild hänge ich in den höchsten Baum."},
	{"n": "Steinmetz Ebbo", "g": "Hm. Guter Stein. Du auch.", "s": [
		["orte", {"m": "Runenstein", "n": 3, "tun": "Runenstein sauber wischen"}, "Hier liegen drei alte Runensteine. Wisch das Moos ab, dann kann ich sie lesen."],
		["raetsel", {"f": "Hart wie Stein, schwarz wie die Nacht, wächst aber im Wald. Was ist das?", "a": ["Eine Kartoffel", "Ebenholz", "Schnee"], "r": 1}, "Da steht ein Rätsel drauf. Lies selbst."],
		["dick", {}, "Stimmt! Dann fäll mir einen dicken Ebenholz-Baum. Ich baue einen Hammerstiel."]],
		"dank": "Hm. Sehr guter Stiel. Mehr sage ich nie."},
	{"n": "Brückenwächterin Suri", "g": "Halt! Ach, du bist es.", "s": [
		["tanz", {"e": "wink"}, "Wer über meine Schlucht will, winkt erst freundlich. Drück [T] und wähl Hallo!"],
		["orte", {"m": "Laternchen", "n": 3, "tun": "Brückenlaterne aufstellen", "setzen": true}, "So gehört sich das. Hilf mir, drei Laternen am Rand der Schlucht aufzustellen."],
		["bring", {"item": "melone", "n": 2}, "Wachen macht durstig. 2 Melonen wären ein Traum."]],
		"dank": "Für dich ist die Brücke immer offen."},
	{"n": "Ahorn-Siederin Ronja", "g": "Riecht es hier nach Sirup? Ja!", "s": [
		["blatt", {}, "Der Herbst ist am schönsten im Album. Zeig mir ein Ahornblatt!"],
		["orte", {"m": "Kistchen", "n": 4, "tun": "Sirup-Kiste einsammeln"}, "Herrlich rot! Jetzt sammle bitte meine vier vollen Sirup-Kisten ein."],
		["tanz", {"e": "polka"}, "Der Sirup ist im Topf. Nun wird umgerührt, im Takt! Drück [T] und tanz eine Polka!"]],
		"dank": "Pfannkuchen für alle! Nimm dir den größten."},
	{"n": "Krabbenfischer Jono", "g": "Zwick! Nein, das war die Krabbe.", "s": [
		["bring", {"item": "fisch", "n": 2}, "Meine Krabben mögen Barsch. Angelst du 2 Stück im Camp-Teich?"],
		["orte", {"m": "Muetze", "n": 2, "tun": "Mütze aufheben"}, "Satt und zufrieden! Aber der Wind hat meine Mützen geklaut. Zwei liegen hier am Ufer."],
		["reden", {"wann": "morgen"}, "Bei Sonnenaufgang tanzen die Krabben. Komm früh am Morgen her."]],
		"dank": "Links, rechts, links, rechts. Sie können nur seitwärts!"},
	{"n": "Vulkanforscher Ignaz", "g": "Warm heute, was?", "s": [
		["orte", {"m": "Rennfahne", "n": 3, "tun": "Messfahne aufstellen", "setzen": true}, "Ich messe, wie warm der Boden ist. Stell drei Messfahnen auf."],
		["raetsel", {"f": "Wie heißt flüssiger Stein, der aus dem Vulkan läuft?", "a": ["Marmelade", "Lava", "Suppe"], "r": 1}, "Tolle Werte! Jetzt noch das Forscher-Diplom."],
		["foto", {"motiv": ["selfie", "baum", "freund"]}, "Bestanden! Fürs Diplom fehlt nur ein Foto vom Hang."]],
		"dank": "Herzlichen Glückwunsch, Doktor Holz!"},
	{"n": "Köhler Asko", "g": "Hust. Tag auch.", "s": [
		["bring", {"item": "kohle", "n": 3}, "Mein Meiler ist aus. Mit 3 Holzkohle aus deiner Köhlerei bekomme ich ihn wieder an."],
		["orte", {"m": "Erdhaufen", "n": 3, "tun": "Asche glatt harken"}, "Er brennt! Hilf mir, drei Aschehaufen zu harken, daraus wächst neuer Wald."],
		["reden", {"wann": "nacht"}, "Heute Nacht sitzen wir am Meiler. Kommst du?"]],
		"dank": "Schön, wenn mal jemand vorbeischaut. Hust."},
	{"n": "Kristallsucher Klirr", "g": "Kling, klang!", "s": [
		["orte", {"m": "Runenstein", "n": 4, "tun": "Klangstein anstoßen"}, "Vier Klangsteine liegen in der Grotte. Stoß sie an, ich höre von hier zu."],
		["raetsel", {"f": "Welcher Ton war der höchste?", "a": ["Der vom kleinsten Stein", "Der vom größten Stein", "Der von deinem Bauch"], "r": 0}, "Wunderbar! Und jetzt gut überlegen."],
		["rennen", {"sek": 40.0}, "Genau! Lauf mit dem Echo um die Wette, bis zur Fahne."]],
		"dank": "Das Echo sagt, du hast gewonnen. Gewonnen. Gewonnen."},
	{"n": "Pilzhexe Morcha", "g": "Hihihi, komm näher!", "s": [
		["bring", {"item": "pilz", "n": 3}, "Für den Leuchttrank brauche ich 3 Dschungel-Pilze."],
		["blatt", {}, "Hihihi! Und ein Blatt vom Mondholz-Baum aus deinem Album. Nur zum Angucken."],
		["tanz", {"e": "tanz"}, "Nun tanz, sonst leuchtet er nicht! Drück [T] und wähl Tanzen!"]],
		"dank": "Er leuchtet! Er schmeckt auch nur ein bisschen nach Socke."},
	{"n": "Wolkenhirte Loris", "g": "Mäh. Das war eine Wolke.", "s": [
		["orte", {"m": "Laemmchen", "n": 3, "tun": "Lama streicheln"}, "Meine drei Lamas verstecken sich im Nebel. Geh hin und streichle sie, dann kommen sie nach Hause."],
		["foto", {"motiv": ["selfie", "freund", "tier", "baum"]}, "Sie mögen dich! Mach ein Bild vom Wolkenwald, das schicke ich meiner Oma."],
		["reden", {"wann": "morgen"}, "Morgens liegt der Nebel wie ein Meer. Komm bei Sonnenaufgang, das musst du sehen."]],
		"dank": "Schau, wie weit. Danke, dass du da warst."},
	{"n": "Teemeisterin Sakiko", "g": "Setz dich. Der Tee zieht noch.", "s": [
		["orte", {"m": "Laternchen", "n": 3, "tun": "Gartenlaterne aufstellen", "setzen": true}, "Für das Blütenfest fehlen drei Laternen im Garten."],
		["raetsel", {"f": "Was braucht guter Tee am meisten?", "a": ["Lärm", "Eine Axt", "Zeit"], "r": 2}, "Wie schön. Nun eine Frage zum Nachdenken."],
		["blatt", {}, "Weise gesprochen. Zeig mir noch ein Kirschblatt aus deinem Album, es bringt Glück."]],
		"dank": "Eine Tasse für dich. Vorsichtig, heiß."},
	{"n": "Schatzmeister Aurel", "g": "Eins, zwei, drei... ach, verzählt!", "s": [
		["orte", {"m": "Kistchen", "n": 5, "tun": "Goldkiste zählen"}, "Fünf Goldkisten stehen im Hain. Geh herum und zähl jede einzelne."],
		["raetsel", {"f": "Wie viele Kisten hast du gezählt?", "a": ["Drei", "Fünf", "Hundert"], "r": 1}, "Und? Wie viele sind es?"],
		["dick", {}, "Fünf, gottlob! Für die neue Schatztruhe brauche ich einen dicken Goldholz-Baum."]],
		"dank": "Alles ordentlich gezählt. Für dich ist auch was dabei."},
	{"n": "Sterngucker Astor", "g": "Kopf hoch! Nein, wörtlich.", "s": [
		["reden", {"wann": "nacht"}, "Am Tag sieht man keine Sterne. Komm bei Nacht wieder."],
		["orte", {"m": "Runenstein", "n": 3, "tun": "Sternenstein aufheben"}, "Da! Drei Sternschnuppen sind hier im Wald gelandet. Findest du sie?"],
		["foto", {"motiv": ["selfie", "baum", "freund"]}, "Noch warm! Mach zum Andenken ein Foto im Sternenwald."]],
		"dank": "Ein Stern heißt jetzt wie du. Der kleine, freche da oben."},
	{"n": "Glasharfenspielerin Viola", "g": "Leise bitte, die Kristalle proben.", "s": [
		["orte", {"m": "Mundharmonika", "n": 3, "tun": "Instrument aufheben"}, "Meine Musikanten haben ihre Instrumente liegen lassen. Drei müssen hier sein."],
		["bring", {"item": "kristall", "n": 1}, "Und mir fehlt ein Glas. Ein Höhlen-Kristall aus der Mine wäre genau richtig."],
		["tanz", {"e": "tanz"}, "Es kann losgehen! Du bist der Tänzer. Drück [T] und wähl Tanzen!"]],
		"dank": "Zugabe! Der ganze Hain hat mitgeklungen."},
	{"n": "Uralter Hüter Oru", "g": "Ich habe dich erwartet.", "s": [
		["blatt", {}, "Der Uralt-Baum gibt seine Blätter nicht jedem. Zeig mir, ob er dir eins geschenkt hat."],
		["orte", {"m": "Runenstein", "n": 4, "tun": "Rune berühren"}, "Er vertraut dir. Berühr die vier Runen, die den Wald bewachen."],
		["raetsel", {"f": "Was wächst immer weiter, wenn man es teilt?", "a": ["Freundschaft", "Ein Pfannkuchen", "Eine Axt"], "r": 0}, "Eine letzte Frage, so alt wie der Wald."],
		["reden", {"wann": "morgen"}, "Nun komm bei Sonnenaufgang wieder. Dann ist es vollbracht."]],
		"dank": "Der Wald kennt jetzt deinen Namen. Er wird ihn nicht vergessen."},
]

## Runde 207 "Alte Freunde melden sich": ab Runde 2 brauchen je Runde drei oder vier Leute aus Zone 13 bis 25 noch einmal Hilfe.
## ruf = Post, wenn man in ihre Zone kommt, lohn = [Ding, wie viele] für jeden, sonst wie oben. Wer dran ist: WECHSEL, je Runde eine Reihe weiter
const WECHSEL := [[13, 17, 20, 24], [14, 18, 22], [16, 19, 23], [15, 21, 25]]
const FREUNDE := {
	13: {"ruf": "Post von Suri: Jemand schnarcht unter meiner Brücke! Komm bitte schnell.", "g": "Psst! Hörst du das? Chrrr.", "s": [
		["orte", {"m": "Muetze", "n": 3, "tun": "Schlafmütze aufheben"}, "Unter meiner Brücke schnarcht es! Der Schnarcher hat drei Schlafmützen verloren. Such sie, dann wissen wir, wie groß sein Kopf ist."],
		["raetsel", {"f": "Drei Mützen, aber nur einer schnarcht. Wer schläft da?", "a": ["Ein Troll mit drei Köpfen", "Eine sehr müde Brücke", "Drei sehr leise Fische"], "r": 0}, "So viele Mützen für einen Schnarcher? Da muss ich nachdenken. Du auch!"]],
		"dank": "Ein Troll mit drei Köpfen! Und nur der mittlere schnarcht. Ich habe ihm ein Kissen gebracht.", "lohn": ["melone", 2]},
	14: {"ruf": "Post von Ronja: Mein Sirup ist weggelaufen. Wirklich! Auf vier Beinen!", "g": "Vorsicht, hier klebt alles!", "s": [
		["orte", {"m": "Nest", "n": 4, "tun": "Klebriges Nest abwischen"}, "Ein Igel ist in den Sirup gefallen und dann durch den Wald gerannt. Jetzt kleben vier Nester. Wischst du sie ab?"],
		["bring", {"item": "honig", "n": 1}, "Der Igel ist sauber, aber traurig. Er mag Süßes. Bringst du ihm 1 Glas Honig?"]],
		"dank": "Er schläft im leeren Honigglas. Nur die Stacheln schauen heraus.", "lohn": ["harz", 4]},
	15: {"ruf": "Post von Jono: Eine Krabbe hat meine Hose an. Hilf mir!", "g": "Nicht lachen. Ich trage heute ein Fass.", "s": [
		["raetsel", {"f": "Wie fängt man eine Krabbe, die nur seitwärts läuft?", "a": ["Man ruft sie beim Namen", "Man rennt ihr hinterher", "Man stellt sich neben sie"], "r": 2}, "Die dicke Krabbe rennt mit meiner Hose herum! Ich laufe immer geradeaus und sie nie. Was mache ich falsch?"],
		["bring", {"item": "fisch", "n": 3}, "Daneben stellen! Natürlich! Jetzt tausche ich: 3 Barsche gegen eine Hose."]],
		"dank": "Ich habe meine Hose wieder! Sie hat jetzt acht Löcher für die Beine.", "lohn": ["kokos", 4]},
	16: {"ruf": "Post von Ignaz: Der Vulkan hat Schluckauf. Das steht in keinem Buch!", "g": "Hicks! Nein, das war er da oben.", "s": [
		["orte", {"m": "Erdhaufen", "n": 4, "tun": "Heiße Erde festklopfen"}, "Bei jedem Hicks springt irgendwo Erde hoch. Klopf die vier Haufen wieder fest."],
		["raetsel", {"f": "Was hilft einem Vulkan gegen Schluckauf?", "a": ["Ein Glas Wasser", "Laut Buh rufen", "Eine Wärmflasche"], "r": 1}, "Danke! Aber er hickst weiter. Was hilft bei dir zu Hause?"]],
		"dank": "BUH! Es ist still. Jetzt ist er beleidigt, aber das geht vorbei.", "lohn": ["bernstein", 1]},
	17: {"ruf": "Post von Asko: Ich habe gebadet. Jetzt erkennt mich keiner mehr.", "g": "Ich bin es! Asko! Nur sauber.", "s": [
		["bring", {"item": "kohle", "n": 4}, "Ich habe gebadet. Nun denkt mein eigener Meiler, ich bin ein Fremder. Bring mir 4 Holzkohle, damit ich wieder aussehe wie ich."],
		["foto", {"motiv": ["selfie", "freund", "baum", "tier", "affe", "kapi"]}, "Schon besser! Mach hier ein Foto als Beweis. Dann glaubt mir auch der Meiler."]],
		"dank": "Er hat mich erkannt und gleich angehustet. Hust. Alles wie immer.", "lohn": ["kohle", 6]},
	18: {"ruf": "Post von Klirr: Mein Echo antwortet nicht mehr. Hast du es gesehen?", "g": "Hallo? ... Siehst du? Nichts!", "s": [
		["orte", {"m": "Runenstein", "n": 4, "tun": "Hinter den Stein rufen"}, "Mein Echo ist weg! Ruf bitte hinter vier Steinen nach ihm. Es versteckt sich gern."],
		["raetsel", {"f": "Hinter dem letzten Stein hat es geflüstert. Was wollte es?", "a": ["Einmal zuerst reden", "Einen Hut", "Mehr Geld"], "r": 0}, "Du hast es gefunden! Aber warum ist es weggelaufen?"]],
		"dank": "Jetzt redet das Echo zuerst und ich spreche nach. Ich spreche nach.", "lohn": ["kristall", 1]},
	19: {"ruf": "Post von Morcha: Mein Besen ist verliebt. Das ist nicht lustig. Hihihi!", "g": "Hihihi! Er fegt nur noch Herzen.", "s": [
		["bring", {"item": "pilz", "n": 4}, "Mein Besen ist in eine Birke verliebt und fegt nicht mehr. Für den Trank brauche ich 4 Dschungel-Pilze."],
		["raetsel", {"f": "Was rührt man in einen Liebes-Trank für Besen?", "a": ["Einen alten Schuh", "Eine Prise Staub", "Einen Frosch, der nicht will"], "r": 1}, "Gut umrühren! Und jetzt das Geheimnis. Was mag ein Besen am liebsten?"]],
		"dank": "Er fegt wieder! Aber nur um die Birke herum. Ich lasse ihn.", "lohn": ["pilz", 6]},
	20: {"ruf": "Post von Loris: Mein kleinstes Lama hat eine Wolke gegessen!", "g": "Schau nach oben. Da ist es.", "s": [
		["orte", {"m": "Laemmchen", "n": 4, "tun": "Lama am Bauch kitzeln"}, "Meine Lamas haben Wolken gefressen und heben ab! Kitzel alle vier am Bauch, dann müssen sie rülpsen und bleiben unten."],
		["foto", {"motiv": ["selfie", "freund", "tier", "baum", "affe", "kapi"]}, "Rülps! Alle wieder am Boden. Mach schnell ein Foto von hier, das glaubt mir sonst keiner."]],
		"dank": "Das Bild ist wunderbar. Ein Rülpser ist auch drauf, wenn man genau hinschaut.", "lohn": ["honig", 2]},
	21: {"ruf": "Post von Sakiko: Mein Teetopf pfeift ein Lied, das ich nicht kenne.", "g": "Fiep, fiep. Er hört nicht auf.", "s": [
		["raetsel", {"f": "Der Topf pfeift: heiß, heiß, heiß! Was braucht er?", "a": ["Einen Schal", "Einen Deckel", "Ein Eis"], "r": 1}, "Mein Teetopf singt seit drei Tagen. Vielleicht will er mir etwas sagen."],
		["orte", {"m": "Kistchen", "n": 3, "tun": "In die Teekiste schauen"}, "Der Deckel! Er muss in einer meiner drei Teekisten liegen. Schaust du nach?"]],
		"dank": "Deckel drauf, Lied aus. Jetzt fehlt es mir ein bisschen.", "lohn": ["melone", 3]},
	22: {"ruf": "Post von Aurel: Eine Goldkiste ist zu viel! ZU VIEL! Das ist schlimmer als zu wenig.", "g": "Fünf... sechs! Warum sind es sechs?", "s": [
		["orte", {"m": "Kistchen", "n": 4, "tun": "An der Kiste horchen"}, "Ich habe eine Kiste zu viel! Horch an den vier Kisten im Hain. Eine davon atmet."],
		["raetsel", {"f": "Was sagt die Kiste, die atmet?", "a": ["Ich bin eine Kiste", "Huch, ich bin ein Affe", "Zähl bitte noch mal"], "r": 0}, "Und? Hat sie etwas gesagt? Genau das sagt doch keine echte Kiste!"]],
		"dank": "Ein Waschbär! In einer Kiste! Ich habe ihn als Nummer sechs aufgeschrieben.", "lohn": ["bernstein", 1]},
	23: {"ruf": "Post von Astor: Ein Stern hat bei mir geklingelt. Er findet nicht nach Hause.", "g": "Leise. Er schläft in meinem Hut.", "s": [
		["orte", {"m": "Laternchen", "n": 4, "tun": "Lande-Licht aufstellen", "setzen": true}, "In meinem Hut schläft ein kleiner Stern. Stell vier Lichter auf, damit seine Mama ihn von oben sieht."],
		["raetsel", {"f": "Woran erkennt eine Sternen-Mama ihr Kind?", "a": ["An der Mütze", "Am Funkeln", "Am Geruch nach Käse"], "r": 1}, "Da oben blinkt etwas! Sie fragt, woran sie ihr Kind erkennt."]],
		"dank": "Er ist wieder oben. Mein Hut leuchtet immer noch ein bisschen.", "lohn": ["glaterne", 1]},
	24: {"ruf": "Post von Viola: Meine Gläser haben gestern Limo getrunken. Jetzt klingen sie nach Blubb.", "g": "Kling, klang, blubb. Hörst du das?", "s": [
		["bring", {"item": "kokos", "n": 3}, "Meine Gläser machen nur noch Blubb. Sie brauchen etwas Ordentliches zu trinken. Bringst du 3 Kokosnüsse?"],
		["orte", {"m": "Mundharmonika", "n": 3, "tun": "Den blubbernden Ton einfangen"}, "Schon besser! Aber drei Töne sind mit einem Blubb davongehüpft. Fang sie bitte ein."]],
		"dank": "Kling, klang, kling! Und einmal Rülps. Den lasse ich drin.", "lohn": ["kristall", 1]},
	25: {"ruf": "Post von Oru: Ich bin tausend Jahre alt und finde meine Brille nicht.", "g": "Wer ist da? Ein Busch? Ach, du bist es.", "s": [
		["orte", {"m": "Runenstein", "n": 4, "tun": "Hinter der Rune nachsehen"}, "Ich habe meine Brille verlegt. Vor hundert Jahren hatte ich sie noch. Schau bitte hinter die vier Runen."],
		["raetsel", {"f": "Nirgends eine Brille. Wo ist sie wohl?", "a": ["Im Magen von einem Tapir", "Auf seiner Nase", "In Runde 1"], "r": 1}, "Keine Brille? Dann denk nach. Wo suchen weise Männer immer zuletzt?"]],
		"dank": "Auf meiner Nase! Seit hundert Jahren! Bitte erzähl das keinem Baum.", "lohn": ["juwel", 1]},
}
