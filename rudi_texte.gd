extends RefCounted
## Pumpel, das Eichhörnchen mit Schulden: alle Texte der Geschichte (rudi.gd). static var statt const, weil feste Listen nicht fadensicher sind.

## Je Kapitel: Titel, Nachricht am Morgen, Satz im Tratsch der Fledermäuse, was in "Was wartet auf dich" steht, Nachricht am Schluss
static var KAPITEL := [
	{},
	{"titel": "Nur drei Nüsse", "neu": "Auf der Nordstraße im Camp sitzt ein Eichhörnchen und schnieft sehr laut. Schaut doch mal nach!", "tratsch": "Es heißt Pumpel und hat nur drei Nüsse geliehen. Nur drei!", "wartet": "Pumpel sitzt auf der Nordstraße und braucht drei Nüsse.",
		"ende": "Pumpel hat euch einen Schuldschein gegeben: drei Nüsse, zurück bis morgen. Großes Eichhörnchen-Ehrenwort!"},
	{"titel": "Das Gipsbein", "neu": "Heute wollte Pumpel die Nüsse zurückgeben. Er liegt auf der Weststraße und stöhnt.", "tratsch": "Er hat sich das Bein gebrochen. Das linke. Oder das rechte?", "wartet": "Pumpel liegt auf der Weststraße. Hol die drei Nüsse zurück!",
		"ende": "Der Gips war aus Zahnpasta. Pumpel ist erstaunlich gesund weggerannt."},
	{"titel": "Tante Gerda", "neu": "Eine feine Dame mit sehr buschigem Kleid steht gegenüber vom Flohmarkt und fragt, ob Pumpel verreist ist.", "tratsch": "Seine Tante ist zu Besuch. Sie hat denselben Schwanz!", "wartet": "Tante Gerda steht gegenüber vom Flohmarkt. Frag sie nach Pumpel.",
		"ende": "Tante Gerda war Pumpel. Die Handtasche war auch Pumpel. Alles war Pumpel."},
	{"titel": "Der Busch", "neu": "Im Camp steht ein Busch auf der Straße. Gestern stand er noch woanders. Vorhin auch.", "tratsch": "Schau nicht hin, dann läuft er. Schau hin, dann ist er ein Busch!", "wartet": "Ein Busch läuft durchs Camp, wenn keiner hinschaut. Gieß ihn dreimal!",
		"ende": "Der Busch hat geniest, und Pumpel war weg. Büsche niesen sonst nie."},
	{"titel": "Drei Verwandte", "neu": "Pumpels Familie ist angereist, um alles zu erklären: Onkel Horst, Cousin Hans und Tante Gerda. Komisch, man sieht nie zwei auf einmal.", "tratsch": "Onkel, Cousin und Tante! Und alle drei sind außer Atem.", "wartet": "Sprich mit Onkel Horst, Cousin Hans und Tante Gerda.",
		"ende": "Pumpel wollte drei Verwandte auf einmal sein. Zweieinhalb hat er geschafft."},
	{"titel": "Vom Winde verweht", "neu": "Heute Nacht hat der Wind eine Kiste umgeworfen. Überall im Camp flattern Schuldscheine herum!", "tratsch": "Lauter Schuldscheine! Er schuldet sogar dem Wind etwas.", "wartet": "Fang die acht Schuldscheine, die durchs Camp flattern.",
		"ende": "Zusammengerechnet schuldet Pumpel 412 Nüsse. Und einen Löffel. Und einen Montag."},
	{"titel": "Die Schlange", "neu": "Auf der Oststraße stehen lauter wütende Tiere in einer Schlange. Sie warten auf den Bürgen. Der Bürge seid ihr!", "tratsch": "Alle wollen ihre Nüsse zurück. Und ihr habt unterschrieben!", "wartet": "Fünf Gläubiger warten auf der Oststraße auf euch.",
		"ende": "Alle fünf warten noch zwei Tage. Pumpel saß die ganze Zeit in einem Fass und hat mitgeschrieben."},
	{"titel": "Haltet den Sack!", "neu": "Pumpel will mit einem Sack voller Nüsse verschwinden! Er rennt im Osten vom Camp im Kreis, weil er den Ausgang nicht findet.", "tratsch": "Er flieht mit einem Sack! Im Kreis! Seit heute früh!", "wartet": "Lauf Pumpel hinterher und fang ihn dreimal.",
		"ende": "Der Sack ist geplatzt. Es waren gar keine Nüsse darin, nur Schalen."},
	{"titel": "Das geheime Lager", "neu": "Aus dem geplatzten Sack führt eine Spur aus Nussschalen irgendwohin. Zeit, dass jemand gräbt!", "tratsch": "Eine Spur aus Schalen! Wohin sie wohl führt?", "wartet": "Folge den Nussschalen, die am Lagerfeuer beginnen, und grabe.",
		"ende": "Das Lager war leer. Pumpel hat alle Nüsse vergraben, um sie zurückzugeben. Dann hat er vergessen, wo."},
	{"titel": "Die Verhandlung", "neu": "Auf der Weststraße tagt das Nussgericht. Richter Stachel hat schon den Hammer dabei. Pumpel braucht einen Verteidiger!", "tratsch": "Heute ist Gericht! Der Igel hat extra die Stacheln gekämmt.", "wartet": "Verteidige Pumpel vor dem Nussgericht auf der Weststraße.",
		"ende": "Das Urteil: Pumpel ist nicht böse, nur sehr, sehr vergesslich. Er bekommt noch einen Tag."},
	{"titel": "Lauter kleine Bäume", "neu": "Über Nacht sind im ganzen Camp kleine Bäume gewachsen, die niemand gepflanzt hat. Moment mal ...", "tratsch": "Überall kleine Bäume! Wer vergisst denn so viele Nüsse?", "wartet": "Rüttle an den zehn kleinen Bäumen im Camp.",
		"ende": "Jede vergessene Nuss ist ein Baum geworden, und jeder Baum trägt Nüsse. Es sind genau 412! Und eine extra."},
	{"titel": "Das Nussfest", "neu": "Heute zahlt Pumpel alles zurück, mit Zinsen! Kommt zum Nussfest auf die Oststraße!", "tratsch": "Er zahlt zurück! Mit Zinsen! Ich muss mich setzen. Ach, ich hänge ja.", "wartet": "Eröffne auf der Oststraße das Nussfest.",
		"ende": "Pumpel hat keine Schulden mehr und wohnt jetzt in einer Eichel am Lagerfeuer. Er sagt, er leiht sich nie wieder etwas. Fast nie."},
]

static var K1 := [["Schnief. Oh! Ein Mensch mit einem guten Herzen!", "Ich brauche nur drei Nüsse. Nur leihen! Morgen hast du sie zurück.", "Da drüben auf der Straße liegen welche. Ich kann leider nicht, ich weine gerade."],
	["Eine! Hast du auch die mit der schönen Schale?", "Zwei! Du bist mein Lieblingsmensch.", "Drei! Schnell, gib her, bevor sie jemandem gehören!"],
	["Danke, danke, danke! Hier, dein Schuldschein. Mit Pfote unterschrieben!", "Ich, Pumpel, schulde drei Nüsse. Rückgabe: morgen.", "Und ganz klein darunter steht: Morgen ist immer morgen."]]
static var K2 := [["Aua! Die Nüsse? Heute? Ich habe mir das linke Bein gebrochen!", "Beim Nüsse-Zurückbringen! Stell dir das vor!"],
	["Das rechte? Ja, das rechte! Das sage ich doch die ganze Zeit!", "Gips wandert. Das weiß jeder Arzt."],
	["Es sind beide Beine! Und der Schwanz! Und mein bester Freund!", "Bitte nicht kitzeln! Der Arzt hat gesagt: Bloß nicht kitzeln!"],
	["Hihihi! Nein! Hahaha! Hör auf!", "Ein Wunder! Ich kann wieder laufen! Sogar sehr schnell! Tschüs!"]]
static var K3 := [["Huhu, mein Schatz! Ich bin Gerda, die Tante von Pumpel.", "Der arme Junge ist verreist. Nach ... oben."],
	["Was ich gern esse? Nüsse! Äh, Kuchen! Mit Nüssen! Ohne Kuchen!"],
	["Der Schwanz? Das ist ein Pelz. Sehr teuer. Er wedelt von allein."],
	["Wie alt ich bin? Also, ich bin in einer Eiche geboren. Äh, in einer Stadt! Eiche an der Knolle!"],
	["Huch! Mein Hut! Meine Haare! Mein Geheimnis!", "Na gut. Ich bin meine eigene Tante. Das ist nicht verboten!"]]
static var K3_FRAGE := ["[E] Tante Gerda begrüßen", "[E] Fragen, was sie gern isst", "[E] Nach dem buschigen Schwanz fragen", "[E] Fragen, wo sie geboren ist", "[E] Höflich das Kopftuch lüften"]
static var K4 := [["Blub. Ich meine: Raschel."], ["Brrr! Büsche mögen kein kaltes Wasser! Hat mir ein Busch erzählt."], ["Ha ... ha ... hatschi!", "Hier ist kein Eichhörnchen! Nur ein Busch, der wegrennt!"]]
static var K5 := [["Hrrrm! Ich bin Onkel Horst. Der Junge ist unschuldig. Ich habe einen Bart, also stimmt das.", "Fragt meinen Neffen Hans! Er steht gleich da vorn. Bitte langsam gehen!"],
	["Hff, hff! Cousin Hans, sehr erfreut. Warum mein Bart verrutscht ist? Ich habe keinen Bart.", "Meine Tante Gerda weiß mehr. Bitte noch langsamer gehen!"],
	["Hff ... hff ... Tante Gerda. Oder Hans. Welcher Tag ist heute?", "Alle drei auf einmal? Kein Problem. Moment. Moment! Dreht euch kurz um!"],
	["Ich bin Horst! Ich bin Hans! Ich bin Gerda! Ich bin müde.", "Familie ist wirklich anstrengend."]]
static var K5_WER := ["Onkel Horst", "Cousin Hans", "Tante Gerda"]
static var K6 := ["An das Huhn: 40 Körner. Grund: Hunger.", "An Frosti: 60 Nüsse für ein Nuss-Eis, in dem keine Nüsse waren.", "An Affe Fips: 99 Nüsse und eine Entschuldigung.", "An den Wind: 7 Nüsse. Er weiß, warum.", "An mich selbst: 100 Nüsse. Ich zahle aber nie zurück, der Kerl!", "An Richter Stachel: 85 Nüsse, dazu ein Kamm.", "An das Schnabeltier: 21 Nüsse und einen Löffel.", "An euch: 3 Nüsse. Rückgabe: morgen. Siehe gestern."]
static var K6_ENDE := ["Meine Sammlung! Ihr habt sie sortiert! Äh, ich meine: Was ist das denn?", "412 Nüsse? So viele Nüsse gibt es doch gar nicht. Nicht mehr."]
## Gläubiger: [Name, Forderung, was er sagt, wenn man ihn vertröstet]
static var GLAEUBIGER := [["Frau Gack", "Gack! Vierzig Körner! Ich habe extra darauf gesessen!", "Zwei Tage? Gut. Aber ich brüte darüber!"],
	["Richter Stachel", "Fünfundachtzig Nüsse und mein Kamm! Sehen Sie sich meine Stacheln an!", "Zwei Tage. Danach werde ich spitz."],
	["Frosti", "Sechzig Nüsse für ein Nuss-Eis! Er sagte, die Nüsse bringt er später!", "Na gut. Ich habe Zeit. Mein Eis leider nicht."],
	["Affe Fips", "Neunundneunzig Nüsse! Und er hat mich Kokosnuss genannt!", "Zwei Tage. Und er sagt es noch einmal, aber freundlich."],
	["Herr Schnabel", "Einundzwanzig Nüsse. Und meinen Löffel. Vor allem den Löffel!", "Ich esse so lange mit der Gabel. Suppe. Mit der Gabel!"]]
static var K7_ENDE := ["Sind sie weg? Ich habe alles mitgeschrieben. Du lügst wunderbar!", "Moment, das war gar nicht gelogen? In zwei Tagen? Oh nein."]
static var K8 := [["Das ist nicht mein Sack! Ich trage ihn nur spazieren!"], ["Hilfe! Ich werde verfolgt! Von Freunden!"], ["Na gut! Hier, seht hinein! Es sind nur ... Schalen.", "Ich hatte Hunger. Und dann hatte ich keinen mehr. Und dann ist es mir aufgefallen."]]
static var K9 := [["Hier ist gar nichts! Ein ganz normales Loch! Das trage ich immer bei mir."], ["Tiefer nicht! Da unten wohnt ... der Boden!"], ["Also gut. Hier sollten alle Nüsse liegen. Alle 412."],
	["Leer. Ich habe sie überall vergraben, damit ich sie euch zurückgeben kann.", "Und dann habe ich vergessen, wo. Ich bin kein Dieb. Ich bin ein Eichhörnchen."]]
## Verhandlung: [Vorwurf, [[Antwort, Reaktion vom Richter, überzeugt 0/1], ...]]
static var K10 := [["Richter Stachel fragt: Warum hat der Angeklagte einen Gips aus Zahnpasta getragen?", [["Er wollte saubere Beine haben.", "Das erklärt den Minzgeruch. Notiert!", 1], ["Das war die Zahnpasta vom Richter.", "Meine Zahnpasta? Unerhört! Aber ehrlich.", 0], ["Ich habe auch so ein Bein.", "Dann stehen Sie bitte auf dem anderen.", 1]]],
	["Richter Stachel fragt: Und wer war der Busch?", [["Welcher Busch?", "Der da hinten gerade weggeht!", 0], ["Der Busch war aus Reue so grün.", "Schluchz. Das ist sehr schön gesagt.", 1], ["Ein entfernter Verwandter.", "Noch einer? Diese Familie hat ja einen Stammbaum!", 1]]],
	["Richter Stachel fragt: Wo sind denn nun die 412 Nüsse?", [["Vergraben und vergessen, aber mit Liebe.", "Das ist der dümmste Plan, den ich je gemocht habe.", 1], ["In seinem Bauch.", "Einspruch vom Bauch! Er knurrt.", 0], ["Schauen Sie mal auf den Boden, da wächst etwas.", "Tatsächlich! Was ist denn das Kleine, Grüne?", 1]]]]
static var K10_START := ["Ruhe im Saal! Es gibt keinen Saal! Trotzdem Ruhe!", "Der Verteidiger hat das Wort."]
static var K10_ENDE := ["Das Nussgericht hat entschieden!", "Der Angeklagte ist kein Dieb. Er ist nur vergesslich. Sitzung geschlossen, Aua, mein Daumen!"]
static var K11 := ["Es raschelt, und Nüsse fallen heraus!", "Noch mehr Nüsse! Eine hatte eine Schleife.", "Hier war sogar ein Löffel dabei. Herr Schnabel wird weinen.", "Nüsse! Und ein Kamm mit Stacheln.", "Aua, die war groß."]
static var K11_ENDE := ["Meine Nüsse! Sie sind groß geworden! Sie haben jetzt eigene Nüsse!", "Man muss nur genug vergessen, dann wird ein Wald daraus!"]
static var K12 := ["Liebe Gläubiger! Lieber Wind! Heute zahle ich zurück. Alles!", "Vierzig für das Huhn! Und zwei Körner Zinsen!", "Sechzig für Frosti, fünfundachtzig für den Richter, und hier ist der Kamm!", "Neunundneunzig für dich, Fips, du wunderbare Kokosnuss!", "Und hier, Herr Schnabel: Ihr Löffel!", "Und drei für euch. Ihr habt an mich geglaubt. Wenigstens montags."]
static var K12_ENDE := ["Schulden: null! Ich fühle mich so leicht! Kann mir jemand kurz etwas leihen?"]

## Danach: Alltag am Eichelhaus und Besuche in Verkleidung
static var ALLTAG := ["Ich habe heute nichts geliehen! Es ist aber auch erst Vormittag.", "Willst du meine Schulden sehen? Es sind keine da! Schau, hier: keine!", "Ich habe mir aufgeschrieben, wo ich die Nüsse vergraben habe. Den Zettel habe ich auch vergraben.", "Das Haus ist eine Eichel. Im Winter esse ich den Balkon.", "Der Busch hat mir geschrieben. Wir sind jetzt Freunde.", "Richter Stachel kommt zum Tee. Wir haben ein Kissen besorgt. Ein dickes."]
static var AUSREDE := ["Ich sammle für arme Eichhörnchen. Also für eines.", "Mein Zwilling hat seine Geldbörse in einem Baum vergessen. In welchem, hat er auch vergessen.", "Ich brauche das für die Wissenschaft. Die Wissenschaft hat Hunger.", "Ein Wal hat meinen Einkauf gegessen. Ja, hier. Ja, ein Wal.", "Ich bin vom Amt und muss das kurz nachmessen. Zu Hause. Mit den Zähnen.", "Ich gründe eine Bank. Man legt etwas hinein, und dann ist sie voll. Ich auch.", "Heute ist Leih-Tag! Steht im Kalender. Ich habe es selbst hineingeschrieben.", "Mein Arzt sagt, ich muss mehr leihen. Der Arzt bin ich."]
static var VERKLEIDET := [["Onkel Horst", ["bart"]], ["Tante Gerda", ["tuch", "kleid"]], ["ein Busch", ["busch"]], ["Professor Nussbaum", ["nase"]], ["ein sehr kranker Fremder", ["gips_l", "gips_r", "kruecke"]], ["Gräfin Bart von Gips", ["bart", "tuch", "gips_l"]], ["der Nikolaus, etwas zu früh", ["bart", "sack"]]]
static var ERKANNT := ["Woran hast du mich erkannt? Am Schwanz? Es ist immer der Schwanz!", "Mist! Dabei hatte ich diesmal sogar einen Namen auswendig gelernt!", "Du bist zu klug für mich. Hier, das ist auch eine Nuss. Eine sehr große."]
static var ZINSEN := ["Ich habe an dich gedacht! Hier ist alles zurück, und noch etwas dazu.", "Zurück mit Zinsen! Ich bin ja kein Dieb. Ich bin eine Bank mit Schwanz."]
