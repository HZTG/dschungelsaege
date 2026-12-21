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
		["bring", {"item": "harz", "n": 2}, "Zum Dichtmachen der Dächer brauche ich noch 2 Baumharz."]],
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
		["bring", {"item": "harz", "n": 3}, "Das wird ein stolzer Kiel! Mit 3 Baumharz mache ich ihn dicht."],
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
		["bring", {"item": "harz", "n": 4}, "Was für ein Klang! Mit 4 Baumharz mache ich den Bogen griffig."],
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
