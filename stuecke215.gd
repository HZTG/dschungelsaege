extends RefCounted
## Runde 215 ("Lustig, aber zu kurz"): alle Stücke des Schattentheaters, je sechs Bilder mit Wendung.
## Stück: [Name, letzter Satz, Bilder: [Kulisse, Erzähler, deine Figur, zweite Figur, so oft, Überraschung, Zwischenruf]]
## Überraschung: "" | donner (Blitz und Beben) | umfall (die Kulisse kippt um) | dunkel (die Lampe geht aus) | riese (die Kulisse wird riesig) | regen

const STUECKE := [
	["Der hungrige Hase", "Und wenn der Hase nicht satt ist, dann mümmelt er noch heute.", [
		["wald", "Es war einmal ein Hase im Wald. Er hatte Hunger. Lass den Hasen mümmeln!", "hase", "vogel", 5, "", "Ich habe auch Hunger!"],
		["fluss", "Am Fluss wuchs der schönste Klee. Aber da lag ein Krokodil! Lass es zuschnappen!", "krokodil", "hase", 5, "", "Pass auf, Hase!"],
		["fluss", "Doch das Krokodil wollte gar keinen Hasen. Es wollte auch nur Klee! Lass den Hasen teilen und mümmeln!", "hase", "krokodil", 6, "riese", "Der Klee ist ja riesig!"],
		["haus", "Der Klee gehörte aber Opa. Er war sehr wütend. Lass Opa schimpfen!", "opa", "krokodil", 6, "donner", "Oje, Opa kommt!"],
		["berg", "Da kam ein Vogel und trug den Hasen fort. Und das Krokodil? Das hing hinten dran. Lass den Vogel flattern!", "vogel", "krokodil", 7, "", "Der Vogel hat aber Muskeln!"],
		["haus", "Am Abend saßen alle bei Opa und aßen Kleesuppe. Lass Opa noch ein bisschen schimpfen, das mag er!", "opa", "hase", 5, "umfall", "Das Haus! Das Haus!"]]],
	["Der Elefant hat Schnupfen", "Gesundheit! Seitdem wohnt die Schnecke auf dem Dach.", [
		["berg", "Der Elefant hatte Schnupfen. Ha ... ha ... Lass ihn trompeten!", "elefant", "schnecke", 4, "umfall", "Er hat den Berg umgeniest!"],
		["wald", "Hatschi! Die Schnecke flog bis in den Wald. Lass sie zurückkriechen!", "schnecke", "affe", 4, "", "Schneller! Ach nein, geht ja nicht."],
		["fluss", "Der Affe wusste Rat: Man muss die Nase kitzeln. Lass ihn kratzen!", "affe", "elefant", 5, "regen", "Das ist kein Regen, das ist Schnupfen!"],
		["fluss", "Das half gar nicht. Jetzt musste der Affe auch niesen! Lass die Krabbe helfen und zwicken!", "krabbe", "affe", 6, "", "Aua! Schon beim Zugucken!"],
		["nacht", "In der Nacht nieste der Elefant den Mond aus. Lass ihn noch einmal trompeten, vielleicht geht er wieder an!", "elefant", "vogel", 4, "dunkel", "Wer hat das Licht ausgeniest?"],
		["haus", "Morgens war der Schnupfen weg. Den hatte jetzt Opa. Lass Opa schimpfen!", "opa", "schnecke", 6, "donner", "Gesundheit, Opa!"]]],
	["Wer hat Opas Mütze?", "Opa hat jetzt zwei Mützen. Eine für den Hirsch und eine für sich.", [
		["haus", "Eines Morgens war Opas Mütze weg. Lass Opa schimpfen!", "opa", "hund", 5, "", "Ich war es nicht!"],
		["wald", "Der Hund hatte eine gute Nase. Er lief sofort los. Lass ihn bellen!", "hund", "affe", 6, "", "Such, such!"],
		["wald", "Der Affe hatte eine Mütze auf! Aber es war seine eigene. Peinlich! Lass den Affen sich kratzen!", "affe", "hund", 5, "", "Der Hund wird ganz rot!"],
		["fluss", "Die Krabbe hatte etwas gesehen. Sie verriet es nur gegen Applaus. Lass sie zwicken!", "krabbe", "hund", 6, "regen", "Wir klatschen ja schon!"],
		["berg", "Auf dem Berg stand der Hirsch. Mit Mütze! Sie hing am Geweih. Lass ihn röhren!", "hirsch", "hund", 4, "donner", "Da ist sie! Da oben!"],
		["haus", "Ihm war nur kalt am Kopf. Da mussten alle lachen, sogar Opa. Aber nur kurz. Lass Opa schimpfen!", "opa", "hirsch", 6, "", "Er hat gelacht! Ich habe es gesehen!"]]],
	["Das Schnecken-Rennen", "Die Schnecke hat gewonnen. Das Rennen war gestern zu Ende, aber das zählt.", [
		["wald", "Heute ist das große Rennen: Hase gegen Schnecke! Lass den Hasen sich warm mümmeln!", "hase", "schnecke", 6, "", "Hase! Hase! Hase!"],
		["wald", "Los! Der Hase ist weg. Die Schnecke auch, nur sieht man es noch nicht. Lass sie kriechen!", "schnecke", "vogel", 5, "", "Bewegt sie sich schon?"],
		["fluss", "Am Fluss lag ein Krokodil. Es hielt sich für die Ziellinie. Lass es zuschnappen!", "krokodil", "hase", 6, "", "Falsches Ziel! Falsches Ziel!"],
		["nacht", "Der Hase schlief ein, nur ganz kurz. Dann ging auch noch der Mond aus. Lass ihn im Schlaf mümmeln!", "hase", "opa", 6, "dunkel", "Ich bin auch müde."],
		["berg", "Und wer kroch da vorbei? Lass die Schnecke kriechen, so schnell sie kann!", "schnecke", "hase", 5, "riese", "Die Schnecke! Ich glaube es nicht!"],
		["buehne", "Großer Jubel im Ziel! Der Affe übergab den Pokal. Er hatte schon einmal hineingebissen. Lass ihn sich kratzen!", "affe", "schnecke", 6, "donner", "Schne-cke! Schne-cke!"]]],
	["Die Band sucht einen Sänger", "Die Säge war so laut, dass drei Bäume geklatscht haben.", [
		["buehne", "Die Band hatte Bass, Gitarre und Schlagzeug. Nur singen konnte keiner. Lass den Affen sich am Kopf kratzen!", "affe", "hirsch", 5, "", "Ich singe! Ich singe!"],
		["buehne", "Zuerst sang der Hirsch. Danach suchten alle ihre Ohren. Lass ihn röhren!", "hirsch", "hund", 4, "donner", "Lauter! Nein, leiser!"],
		["buehne", "Dann kam der Elefant. Er traf jeden Ton, und zwar mit Karacho. Lass ihn trompeten!", "elefant", "affe", 4, "umfall", "Er hat die Bühne umgeblasen!"],
		["wald", "Da hörten sie im Wald ein leises Schnapp, Schnapp, Schnapp. Wer war das? Lass das Krokodil zuschnappen!", "krokodil", "vogel", 6, "", "Das ist ja im Takt!"],
		["fluss", "Das Krokodil war furchtbar schüchtern. Der kleine Vogel machte ihm Mut. Lass ihn flattern!", "vogel", "krokodil", 7, "regen", "Du schaffst das, Kroko!"],
		["buehne", "Und dann kam das Konzert des Jahres! Lass das Krokodil den Takt schnappen!", "krokodil", "affe", 8, "riese", "Zugabe! Zugabe!"]]],
	["Das Gespenst von Zelt Sieben", "Das Gespenst heißt Bettlaken und wohnt jetzt auf der Leine.", [
		["nacht", "Um Mitternacht heulte es im Camp. Der Hund bekam Gänsehaut. Lass ihn bellen!", "hund", "hase", 6, "dunkel", "Hilfe! Wer hält meine Hand?"],
		["wald", "Der Hase sagte: Ich habe keine Angst! Dabei zitterten seine Ohren. Lass ihn mümmeln!", "hase", "hund", 6, "", "Ich habe auch keine Angst. Fast."],
		["burg", "Alle Spuren führten zur alten Burg. Da raschelte es! Lass den Vogel aufflattern!", "vogel", "hund", 7, "donner", "Hinter dir! Hinter dir!"],
		["burg", "Dahinten! Weiß und groß! Es hat Hörner! Es war aber nur der Hirsch im Bettlaken. Lass ihn röhren!", "hirsch", "hase", 5, "riese", "Das Gespenst hat Hufe!"],
		["burg", "Der Hirsch sagte: Ich habe mich selbst erschreckt. Seit drei Tagen! Lass die Krabbe das Laken abzwicken!", "krabbe", "hirsch", 7, "", "Der Arme! Und das arme Laken!"],
		["haus", "Das Laken gehörte Opa. Er hatte drei Nächte gefroren. Lass Opa schimpfen!", "opa", "hirsch", 7, "umfall", "Jetzt ist es wirklich gruselig!"]]],
	["Kapitän Krabbe", "Der Schatz war ein Löffel. Seitdem essen alle Matrosen nacheinander Suppe.", [
		["schiff", "Kapitän Krabbe stach in See. Und in den großen Zeh vom Steuermann. Lass sie zwicken!", "krabbe", "affe", 6, "", "Aye, aye, Kapitän Zwick!"],
		["schiff", "Der Affe sollte im Mast nach Land suchen. Er suchte aber nach Bananen. Lass ihn sich kratzen!", "affe", "krabbe", 6, "", "Land! Nein, Banane!"],
		["schiff", "Ein Sturm zog auf. Der Elefant war als Segel mitgefahren. Lass ihn pusten und trompeten!", "elefant", "krabbe", 5, "donner", "Mir wird schlecht!"],
		["fluss", "Plumps! Alle im Wasser. Da kam ein Krokodil. Es sagte: Taxi? Lass es zuschnappen!", "krokodil", "affe", 6, "regen", "Zum Strand, bitte!"],
		["berg", "Auf der Insel lag ein Schatz. Der Hund buddelte ihn aus. Lass ihn bellen!", "hund", "krabbe", 6, "", "Gold! Gold! Gold!"],
		["schiff", "Im Schatz lag ein einziger Löffel. Die Krabbe weinte vor Glück. Lass sie noch einmal zwicken!", "krabbe", "hund", 7, "umfall", "Das Schiff sinkt! Rettet den Löffel!"]]],
	["Opa will schlafen", "Opa schlief drei Tage. Geweckt hat ihn sein eigenes Schnarchen.", [
		["nacht", "Opa wollte schlafen. Aber draußen sang ein Vogel. Lass Opa schimpfen!", "opa", "vogel", 6, "", "Pssst! Opa schläft!"],
		["nacht", "Der Vogel sang leiser. Dafür mit zweiter Strophe. Lass ihn flattern!", "vogel", "hirsch", 7, "", "Noch eine Strophe!"],
		["haus", "Dann klopfte der Hirsch. Er wollte sich eine Tasse Zucker leihen. Lass ihn röhren!", "hirsch", "opa", 5, "donner", "Wozu braucht der nachts Zucker?"],
		["haus", "Der Hund bellte den Hirsch an, der Hirsch den Hund, und Opa beide. Lass den Hund bellen!", "hund", "hirsch", 8, "riese", "Ruhe! Wir wollen auch schlafen!"],
		["nacht", "Da kam die Schnecke und sang ein Schlaflied. Sehr, sehr langsam. Lass sie kriechen!", "schnecke", "hund", 5, "dunkel", "Chrrr ... Wie? Was? Bravo!"],
		["nacht", "Plötzlich schliefen alle. Nur Opa war hellwach! Lass Opa schimpfen!", "opa", "schnecke", 8, "umfall", "Zugabe! Aber leise!"]]],
]

## Sätze für eigene Stücke. %s wird zur Figur ("Ein Hase"), bei Sätzen mit zweimal %s kommt die zweite Figur dazu
const SAETZE := ["Es war einmal: %s. Und heute war ein ganz besonderer Tag.", "%s hatte furchtbaren Hunger.", "%s traf %s. Beide erschraken.", "%s sagte: Das ist mein Platz! Und das hörte %s nicht gern.",
	"%s machte Musik. Leider sehr laut.", "%s suchte einen Schatz und fand eine Socke.", "%s wollte schlafen, aber da kam %s.", "%s hatte sich verlaufen. Schon wieder.",
	"%s erzählte einen Witz. Und %s verstand ihn nicht.", "Plötzlich wurde es ganz still. Nur %s nicht.", "%s hatte eine Idee. Keine gute.", "%s forderte %s zum Tanz auf.",
	"%s verliebte sich. In eine Bratpfanne.", "%s gewann das Rennen. Dabei war gar keins.", "%s rief um Hilfe, und %s kam sofort. Fast sofort.", "%s feierte Geburtstag. Niemand hatte Kuchen.",
	"Am Ende lachten alle. Auch %s.", "%s ging nach Hause. Falsches Haus!"]
const ENDEN := ["Und wenn sie nicht nach Hause gegangen sind, dann proben sie noch heute.", "Und die Moral: Immer genug Bananen einpacken!", "Ende gut, alles gut. Nur die Socke bleibt weg.", "Fortsetzung folgt. Vielleicht. Wenn jemand klatscht.",
	"So war es wirklich. Ungefähr. Fast.", "Und alle tanzten bis zum Frühstück."]
const NAMEN := ["Die Abenteuer von: %s", "%s und das Geheimnis der Socke", "%s in Gefahr", "%s gibt nicht auf", "Der Tag, an dem alles wackelte", "%s auf großer Reise", "Drei Pfannen und ein Umfall", "%s macht Quatsch"]
const EFFEKT := [["", "Keine"], ["donner", "Donner und Blitz"], ["umfall", "Die Kulisse kippt um"], ["dunkel", "Die Lampe geht aus"], ["riese", "Alles wird riesig"], ["regen", "Regen"]]
const RUF := {"": "Wie geht es weiter?", "donner": "Huch! Das war laut!", "umfall": "Sie ist umgefallen! Bravo!", "dunkel": "Wer hat das Licht ausgemacht?", "riese": "Es wird immer größer!", "regen": "Ich habe keinen Schirm dabei!"}
const ORT := {"wald": "Im Wald", "fluss": "Am Fluss", "haus": "Bei Opa", "berg": "In den Bergen", "nacht": "In der Nacht", "schiff": "Auf dem Meer", "burg": "In der alten Burg", "buehne": "Auf der Rockbühne"}
const BILDER_MAX := 8
const EIGENE_MAX := 3


## Aus dem Baukasten {n: Name, e: Ende, b: [[Kulisse, Satz, Figur 1, Figur 2, Überraschung], ...]} (nur Nummern) ein richtiges Stück. reihe = REIHE
static func bauen(d: Dictionary, reihe: Array) -> Array:
	var b := []
	for z in d.b:
		var ef: String = EFFEKT[int(z[4])][0]
		b.append([ORT.keys()[int(z[0])], SAETZE[int(z[1])], reihe[int(z[2])], reihe[int(z[3])], 5, ef, RUF[ef]])
	return [NAMEN[int(d.n)], ENDEN[int(d.e)], b]


## Ein Baukasten vom Rechner eines Spielers: nur gültige Nummern
static func sauber(d: Dictionary, reihe: Array, passt: Callable) -> Dictionary:
	var gr := [ORT.size(), SAETZE.size(), reihe.size(), reihe.size(), EFFEKT.size()]
	if not d.get("b") is Array or d.b.is_empty() or d.b.size() > BILDER_MAX:
		return {}
	var b := []
	for z in d.b:
		if not z is Array or z.size() != 5:
			return {}
		var l := []
		for i in 5:
			if not (z[i] is int or z[i] is float) or int(z[i]) < 0 or int(z[i]) >= gr[i]:
				return {}
			l.append(int(z[i]))
		if not passt.call(reihe[l[2]], reihe[l[3]]):
			return {}
		b.append(l)
	return {"n": clampi(int(d.get("n", 0)), 0, NAMEN.size() - 1), "e": clampi(int(d.get("e", 0)), 0, ENDEN.size() - 1), "b": b}
