extends RefCounted
## Runde 219: alle Nummern auf dem Quatschplatz (quatschplatz.gd). Reine Daten, static var wie in lookliste.gd.
## Nummer: {id, v: [[wer, Satz], ...] vorher, w: wer fragt, f: Frage, a: [[Knopf, Reaktion, später im Camp, Wirkung, Aushang am Brett]], n: [wer, Satz] ganz am Schluss, k: Kunststück}

static var AKTE := {
	"beschwerde": ["Beschwerde-Stelle", "f_brief", "Alle beschweren sich. Du entscheidest. Wirklich alles wird gestempelt."],
	"gericht": ["Dschungel-Gericht", "affe", "Affe Banano ist angeklagt. Schon wieder. Du bist der Richter."],
	"wahrsagerin": ["Madame Knapp daneben", "ein_discokugel", "Alles, was sie sagt, passiert wirklich. Nur dem Falschen."],
	"talentshow": ["Talentshow", "f_stern", "Jeder zeigt etwas. Keiner kann etwas. Du sitzt in der Jury."],
	"zauberer": ["Zauberer Zappalott", "st_geheim", "Der schlechteste Zauberer der Welt. Er sucht Freiwillige."],
	"verkaeufer": ["Luftikus und Söhne", "item_leiter", "Sachen, die es nicht gibt. Mit Garantie."],
}

static var NUMMERN := {
	"beschwerde": [
		{"id": "mond", "f": "Der Mond guckt nachts in mein Zelt! Jede Nacht! Ohne zu blinzeln!", "a": [
			["Dem Mond ist das Gucken verboten.", "Hast du gehört, Mond? VERBOTEN! Der wird Augen machen.", "Der Mond hat gestern trotzdem geguckt. Er kann nämlich nicht lesen. Danke für nichts, Chef.", "konfetti", "Dem Mond ist das Gucken verboten."],
			["Guck halt zurück.", "Das ist genial. Heute Nacht starre ich ihn nieder.", "Ich habe den Mond niedergestarrt! Jetzt ist er beleidigt und nur noch halb da.", "huepfen"],
			["Zieh dir etwas an.", "Woher weißt du, dass ich ... äh. Ich muss los.", "Ich habe jetzt einen Schlafanzug. Mit Monden drauf. Jetzt gucken alle.", "weg"]]},
		{"id": "schatten", "f": "Mein Schatten läuft mir nach! Ich habe ihn dreimal gebeten, damit aufzuhören!", "a": [
			["Er bekommt Hausverbot.", "Raus mit dir! Er geht nicht. Er geht nur, wenn ich gehe.", "Mein Schatten hat Hausverbot. Seitdem muss ich auch draußen schlafen.", "weg", "Schatten haben hinten zu bleiben."],
			["Vielleicht läufst du ihm nach.", "Moment. MOMENT. Wer von uns beiden bin ich?", "Ich habe nachgedacht. Ich bin der Schatten. Der andere sieht viel besser aus.", "tanzen"],
			["Mach doch das Licht aus.", "Er ist weg! Und ich sehe nichts mehr! Autsch!", "Seit deinem Tipp mit dem Licht habe ich elf Beulen. Der Schatten hat keine einzige.", "umfallen"]]},
		{"id": "huhn7", "f": "Huhn Nummer sieben sagt jeden Morgen allen Hallo. Nur mir nicht!", "a": [
			["Huhn sieben, entschuldige dich!", "Es hat GACK gesagt! Ich nehme die Entschuldigung an!", "Huhn sieben grüßt mich jetzt. Um vier Uhr früh. Ins Ohr.", "huhn", "Huhn 7 grüßt ab sofort alle."],
			["Was hast du dem Huhn getan?", "Nichts! Fast nichts! Gut, ich habe gesagt, es läuft komisch.", "Das Huhn hat mir verziehen. Dafür musste ich versprechen, auch komisch zu laufen.", "huhn"],
			["Ich grüße dich auch nicht.", "Dann seid ihr schon zu zweit. Ich führe jetzt eine Liste.", "Du stehst auf meiner Liste. Gleich unter dem Huhn.", "weg"]]},
		{"id": "pfuetze", "f": "Jemand hat meine Pfütze ausgetrunken! Ich hatte sie mir extra aufgehoben!", "a": [
			["Du bekommst eine neue. Sofort!", "Nicht SO neu! Nicht auf MICH!", "Die neue Pfütze passt mir nicht. Sie ist an den Schultern zu eng.", "nass"],
			["Das war die Sonne.", "Die Sonne. Natürlich. Immer die mit den guten Beziehungen.", "Ich habe die Sonne angezeigt. Sie hat gelacht. Mir ist jetzt sehr warm.", "huepfen", "Die Sonne schuldet uns eine Pfütze."],
			["Äh. Die war lecker.", "DU?! Da waren meine Füße drin! Beide!", "Na, noch Durst? Ich hätte da ein Fußbad von gestern.", "tanzen"]]},
		{"id": "echo", "f": "Das Echo lässt mich nie ausreden! Und es hat immer das letzte Wort! Wort! Wort!", "a": [
			["Echos brauchen jetzt einen Termin.", "Hast du gehört? Termin! Termin! Oh nein. Es hat zugesagt.", "Das Echo hat jetzt einen Termin. Donnerstag, erstag, erstag.", "konfetti", "Echos reden nur noch mit Termin."],
			["Kannst du das noch mal sagen? Sagen?", "Jetzt fängt der auch noch an! Noch an! Hilfe! Ilfe!", "Nicht nachmachen! Achmachen! Siehst du, was du angerichtet hast? Tet hast?", "umfallen"],
			["Ruf doch einmal etwas Nettes.", "HALLO, DU SCHÖNER! Oh. Es hat SCHÖNER gesagt. Zu mir.", "Das Echo und ich, wir sind jetzt zusammen. Es sagt immer genau das, was ich denke.", "herz"]]},
		{"id": "krumm", "f": "Ich habe eine gerade Banane bestellt! Und was ist die hier? KRUMM!", "a": [
			["Bananen sind ab morgen gerade.", "So spricht ein Chef! Die Affen weinen schon!", "Gerade Bananen gibt es jetzt. Man nennt sie Gurken. Vielen Dank auch.", "konfetti", "Bananen sind ab morgen gerade."],
			["Halt den Kopf schief.", "Sie ist gerade! Jetzt ist nur alles andere krumm! Huch!", "Ich halte den Kopf immer noch schief. Er geht nicht mehr zurück. Schönen Gruß vom Hals.", "umfallen"],
			["Dann gib sie mir.", "Nein! So krumm ist sie nun auch wieder nicht!", "Meine Banane bekommst du nicht. Ich habe sie gegessen, nur damit du sie nicht kriegst.", "banane"]]},
		{"id": "traum", "f": "Die zwei hinter mir waren heute Nacht in MEINEM Traum! Ohne Eintritt zu zahlen!", "a": [
			["Träume kosten jetzt Eintritt.", "Ich werde reich! Im Schlaf!", "Mein Traum ist jetzt so beliebt, dass ich selbst nicht mehr reinkomme.", "geld", "Fremde Träume: drei Bananen Eintritt."],
			["War ich auch da?", "Ja. Du warst der Baum. Du hast wenig gesagt, aber gut.", "Heute Nacht warst du wieder der Baum. Diesmal habe ICH dich gefällt. Tut mir gar nicht leid.", "huepfen"],
			["Dann träum doch allein.", "Allein ist mir das zu gruselig. Da komme ICH drin vor!", "Ich habe allein geträumt. Es war langweilig. Komm heute bitte vorbei. Bring Kuchen mit.", "weg"]]},
	],
	"gericht": [
		{"id": "bananen", "v": [[0, "RUHE IM DSCHUNGEL! Hundert Bananen sind verschwunden. Angeklagt ist Affe Banano!"], [2, "Er war es! Ich habe alles gesehen! Oder es war ein Busch mit Schwanz."], [1, "Ich war das nicht! Außerdem waren es nur neunundneunzig."]], "f": "Wie lautet das Urteil, hohes Gericht?", "a": [
			["Schuldig! Er muss den Platz fegen!", "Fegen? Mit DIESEN Händen? Die sind zum Klauen gemacht!", "Banano fegt jetzt. Er fegt alles unter dein Bett.", "fegen"],
			["Freispruch! So ein ehrliches Gesicht!", "Danke! Ich gehe dann mal. Oh. Oh nein. Die Taschen!", "Du hast den Affen freigesprochen! Seitdem zwinkert er mir zu. Und mir fehlt ein Schuh.", "banane"],
			["Wo sind die Bananen jetzt?", "Das Beweisstück hat das Gericht gegessen. Du hast da noch was am Kinn.", "Hohes Gericht, da ist immer noch Banane am Kinn.", "tanzen"]]},
		{"id": "hut", "v": [[0, "Banano hat den Hut vom Bürgermeister geklaut. Der Bürgermeister war noch drunter!"], [2, "Der Bürgermeister sagt, die Aussicht war sehr schön."], [1, "Ich dachte, das gehört zum Hut."]], "f": "Wie lautet das Urteil?", "a": [
			["Schuldig! Er trägt den Schäm-Hut!", "Wie peinlich! Oh. Oh nein. Der steht mir ja WIRKLICH.", "Alle wollen jetzt so einen Schäm-Hut. Das hast du ja toll hingekriegt.", "muetze"],
			["Freispruch! Hüte sind für alle da!", "Hast du das gehört, Bürgermeister? Rück den Hut wieder raus!", "Hüte sind für alle da, hast du gesagt. Schöner Hut übrigens. Noch.", "konfetti"],
			["Der Hut ist schuld.", "Der Hut sagt nichts dazu. Das ist ein Geständnis!", "Der Hut sitzt jetzt im Gefängnis. Er sagt immer noch nichts. Harter Bursche.", "huhn"]]},
		{"id": "schnarch", "v": [[0, "Banano hat bei der Arbeit geschlafen!"], [2, "Er hat so laut geschnarcht, dass drei Bäume umgefallen sind!"], [1, "Na bitte! Dann habe ich ja doch gearbeitet!"]], "f": "Was sagt das Gericht?", "a": [
			["Schuldig! Jetzt bleibst du wach!", "Ich bin wach! Hellwach! Ich bin ... chrrrr ...", "Der Affe bleibt jetzt wach. Er schläft nur noch, wenn du nicht hinsiehst.", "umfallen"],
			["Drei Bäume? Mehr als ich schaffe!", "Dann stell mich ein! Ich schlafe auch am Wochenende!", "Ein Affe schnarcht mehr Bäume um, als du umhaust. Das hast du selbst gesagt. Vor Gericht.", "konfetti"],
			["Das Gericht schläft auch kurz.", "Pssst! Das Gericht schläft. Dann hat der Affe gewonnen!", "Ausgeschlafen, hohes Gericht? Du hast im Schlaf gesungen. Von Bäumen.", "tanzen"]]},
		{"id": "ei", "v": [[0, "Ein Ei ist weg! Die wichtigste Zeugin ist das Huhn."], [2, "Ich übersetze. GACK heißt: Der war es. GACK GACK heißt: Oder der."], [1, "Das Huhn lügt! Wir waren mal befreundet!"]], "f": "Wem glaubt das Gericht?", "a": [
			["Schuldig! Er muss jetzt selbst brüten!", "Es ist warm. Es wackelt. Ich nenne es Günter.", "Günter ist geschlüpft. Er sagt Mama zu dem Affen. Und Chef zu mir.", "huhnkopf"],
			["Freispruch! Ohne Ei kein Fall!", "Habt ihr das gehört? Kein Ei! Pscht, bleib in der Tasche!", "Ohne Ei kein Fall, hast du gesagt. Jetzt sind auch die anderen Eier weg.", "banane"],
			["Ich glaube nur dem Huhn.", "Das Huhn wird ganz rot. Das hat noch nie jemand zu ihm gesagt.", "Das Huhn fragt nach dir. Jeden Tag. Es hat sich gekämmt.", "huhn"]]},
		{"id": "du", "v": [[0, "Heute ist der Richter selbst angeklagt. Also DU. Es geht um Bäume. Sehr viele Bäume."], [1, "Endlich bin ich mal Zeuge! Zeigt her die Hände! Harz! Überall Harz!"], [2, "Und er stand daneben. Mit einer Axt. Und hat GELÄCHELT."]], "f": "Was sagt der Angeklagte?", "a": [
			["Die Bäume sind gestolpert.", "Alle gestolpert. Jeden Tag. Das Gericht kennt das. Freispruch!", "Vorsicht, da vorn ist wieder ein Baum gestolpert. Genau in deine Axt.", "huepfen"],
			["Schuldig! Und stolz darauf!", "Dann lautet die Strafe: Weitermachen! Sitzung beendet!", "Na, sitzt du deine Strafe noch ab? Mit der Axt in der Hand? Vorbildlich.", "konfetti"],
			["Ich will einen Anwalt. Das Huhn.", "Der Anwalt sagt: GACK. Das war die beste Rede seit Jahren!", "Dein Anwalt will sein Geld. Drei Handvoll Körner. Er klang ernst.", "huhn"]]},
	],
	"wahrsagerin": [
		{"id": "wasser", "f": "Ich sehe Wasser! Viel Wasser! Gleich trifft es dich von oben!", "a": [
			["Ich habe keinen Schirm!", "Den brauchst du auch nicht. ER hätte einen gebraucht.", "Neulich hat sie gesagt, du wirst nass. Seitdem gehe ich dir aus dem Weg.", "nass"],
			["Unsinn. Es regnet gar nicht.", "Stimmt. Es eimert.", "Du glaubst nicht an Hellseherei? Das habe ich kommen sehen.", "nass"],
			["Kann es auch Limo sein?", "Die Kugel sagt Nein. Und sie klang beleidigt.", "Limo von oben, hast du bestellt? Ich habe nur kalten Tee und einen Eimer.", "nass"]], "n": [1, "Warum immer ICH? Ich lese hier nur Zeitung!"]},
		{"id": "geldsegen", "f": "Geld! Ich sehe Geld! Heute fällt es dir einfach auf den Kopf!", "a": [
			["Her damit!", "Es ist schon unterwegs! Nur etwas weiter rechts.", "Ich stelle mich jetzt immer neben dich. Man weiß ja nie, was knapp danebenfällt.", "geld"],
			["Scheine oder Münzen?", "Münzen. Große. Sehr harte.", "Scheine oder Münzen, das ist hier die Frage. Bei mir ist es meistens keins von beiden.", "geld"],
			["Ich ducke mich lieber.", "Klug. Er duckt sich nicht. Er liest.", "Du duckst dich vor Geld? So jemanden wie dich hätte ich gern als Kunden.", "geld"]], "n": [1, "Aua! Hart verdient! Aua! Sehr hart!"]},
		{"id": "kuss", "f": "Die große Liebe! Sie kommt heute zu dir geflogen! Sie hat Federn!", "a": [
			["Ist sie nett?", "Sehr nett! Sie legt sogar Eier!", "Und? Hat sich die mit den Federn noch einmal gemeldet?", "huhnkopf"],
			["Ich bin schon mit meiner Axt zusammen.", "Das trifft sich gut. Die Kugel zeigt gerade auf IHN.", "Du und deine Axt. Wann ist die Hochzeit? Ich will den Kuchen. Nur den Kuchen.", "huhnkopf"],
			["Federn? Schon wieder ein Huhn?", "Im Dschungel darf man nicht wählerisch sein.", "Zu wählerisch für ein Huhn. Das Huhn war übrigens auch nicht begeistert.", "huhnkopf"]], "n": [1, "Nehmt das Huhn da weg! Nein. Lasst es. Es ist nett."]},
		{"id": "hoch", "f": "Du kommst heute hoch hinaus! Sehr hoch! Und dann wieder nicht!", "a": [
			["Werde ich etwa Chef?", "Höher! Viel höher! Ungefähr bis zum Dach!", "Na, Chef? Schon hoch hinausgekommen? Von hier unten sieht man nichts davon.", "fliegen"],
			["Ich habe Höhenangst.", "Er auch. Gleich.", "Höhenangst und Bäume fällen. Du bist mir vielleicht einer.", "fliegen"],
			["Und wer fängt mich auf?", "Der Boden. Er hat noch nie jemanden verfehlt.", "Der Boden hat nach dir gefragt. Er vermisst dich.", "fliegen"]], "n": [1, "Ich kann mein Haus sehen! Ich HABE gar kein Haus!"]},
		{"id": "fuesse", "f": "Deine Füße! Sie machen heute, was sie wollen! Du kannst sie nicht halten!", "a": [
			["Das machen sie immer.", "Dann ist es heute eben bei ihm so.", "Deine Füße waren gestern Nacht an der Speisekammer. Ohne dich. Sagen sie.", "tanzen"],
			["Ich binde sie zusammen.", "Schade. Es hätte Musik gegeben.", "Füße zusammenbinden. Der große Plan. Und dann hüpfst du in die Pfütze.", "tanzen"],
			["Hauptsache, sie riechen nicht.", "Doch. Das steht auch in der Kugel.", "Die Wahrsagerin lüftet immer noch. Wegen deiner Füße.", "tanzen"]], "n": [1, "Aufhören! Beine! Ich bin der Chef! Links! Nein, das ANDERE Links!"]},
		{"id": "schale", "f": "Hüte dich vor einer Banane! Sie liegt da und wartet! Sie ist geduldig!", "a": [
			["Ich fürchte keine Banane!", "Mutig! Sie fürchtet dich auch nicht. Sie mag nur ihn lieber.", "Fürchtet keine Banane! Ein Held! Und wer hat gestern vor dem Falter gequiekt?", "umfallen"],
			["Ich esse sie einfach auf!", "Zu spät. Sie ist schon losgelaufen.", "Du wolltest die Zukunft aufessen. Das hat noch keiner versucht. Respekt.", "umfallen"],
			["Wo genau liegt sie?", "Links. Von ihm aus gesehen.", "Schau auf den Boden! Reingelegt. Keine Banane. Diesmal.", "umfallen"]], "n": [1, "Ich bin GESESSEN! Fast! Wie kann man im Stehen ausrutschen?"]},
		{"id": "wachs", "f": "Du wächst heute über dich hinaus! Ich sehe es ganz deutlich! Ganz groß!", "a": [
			["Endlich komme ich ans Regal!", "ER kommt ans Regal. Du kannst ihn ja fragen.", "Kommst du jetzt ans Regal? Nein? Soll ich dich hochheben, Kleines?", "wachsen"],
			["Meinst du innerlich?", "Nein. Äußerlich. Vor allem an der Nase.", "Innerlich gewachsen, ja? Man sieht nichts. Gar nichts.", "wachsen"],
			["Passt mir dann die Hose noch?", "Dir schon.", "Wie geht es der Hose? Spannt sie? Ich frage für einen Freund.", "wachsen"]], "n": [1, "Meine Hose! Meine Hose ist nicht mitgewachsen!"]},
	],
	"talentshow": [
		{"id": "singen", "w": 1, "v": [[0, "Hier kommt Siggi! Er singt so schön, dass sogar die Fliegen gehen!"]], "k": "singen", "f": "Na? Habt ihr geweint? Wie viele Punkte?", "a": [
			["Null. Mein Ohr ist ausgezogen.", "Dann sing ich es noch mal! Für das Ohr!", "Ich übe jeden Tag, seit du mir null Punkte gegeben hast. Vor deinem Zelt.", "weg"],
			["Fünf. Du hast wenigstens aufgehört.", "Fünf! So viele Zähne habe ich!", "Fünf Punkte fürs Aufhören! Ich höre jetzt jeden Tag auf. Dafür muss ich vorher anfangen.", "huepfen"],
			["Zehn! Bitte nie wieder!", "ZEHN! ZUGABE! LAAAAA!", "Zehn Punkte! Ich bin jetzt ein Star. Du darfst meine Mütze tragen.", "konfetti"]]},
		{"id": "kokos", "w": 2, "v": [[0, "Trude jongliert mit fünf Kokosnüssen! Gleichzeitig! Zum ersten Mal!"]], "k": "jonglieren", "f": "Die lagen vorher schon da unten. Punkte?", "a": [
			["Null. Eine liegt auf meinem Fuß.", "Die auf dem Fuß zählt doppelt!", "Wie geht es deinem Fuß? Die Kokosnuss fragt auch.", "weg"],
			["Fünf. Eine pro Beule.", "Dann werfe ich noch fünf!", "Fünf Beulen, fünf Punkte. Ich habe jetzt einen Helm. Und sieben neue Ideen.", "umfallen"],
			["Zehn! Der Boden war begeistert!", "Danke! Der Boden und ich üben schon lange zusammen!", "Der Boden und ich treten jetzt überall auf. Er ist immer schon vor mir da.", "konfetti"]]},
		{"id": "unsichtbar", "w": 3, "v": [[0, "Und jetzt Bernd! Er macht sich unsichtbar. Seit drei Stunden."]], "k": "stehen", "f": "Ihr seht mich nicht. Aber ihr hört mich. Gruselig, was? Punkte?", "a": [
			["Null. Ich sehe dich sehr gut.", "Das ist nur, weil du so gute Augen hast!", "Buh! Hast du mich gesehen? Nein? Ich stand den ganzen Tag hinter dir.", "weg"],
			["Fünf. Wer hat da gesprochen?", "Hihi. Niemand. Hier ist nur ein Vorhang.", "Wer hat da gesprochen? Ich! Bernd! Ich bin immer noch unsichtbar!", "huepfen"],
			["Zehn! Wo ist er hin?", "HIER! HIER BIN ICH! Mist, jetzt habe ich mich verraten!", "Zehn Punkte hast du mir gegeben. Oder dem Vorhang? Der Vorhang behauptet es auch.", "konfetti"]]},
		{"id": "bauch", "w": 1, "v": [[0, "Siggi redet heute mit dem Bauch! Der Bauch weiß noch nichts davon."]], "k": "bauch", "f": "Der Bauch sagt: Hunger. Mehr sagt er nie. Punkte?", "a": [
			["Null. Dein Mund hat gewackelt.", "Das war der Bauch! Der wohnt da oben im Urlaub!", "Mein Bauch redet nicht mehr mit mir. Wegen deiner null Punkte. Er knurrt nur noch.", "weg"],
			["Fünf für den Bauch. Null für dich.", "Der Bauch bedankt sich! Er teilt nicht!", "Mein Bauch gibt jetzt Autogramme. Ich darf den Stift halten.", "huepfen"],
			["Zehn! Gebt dem Bauch ein Brot!", "Der Bauch liebt dich! Ich auch! Aber der Bauch mehr!", "Du hast meinem Bauch ein Brot versprochen. Er vergisst nie. NIE.", "konfetti"]]},
		{"id": "kunstschlaf", "w": 2, "v": [[0, "Trude zeigt den schwierigsten Kunst-Schlaf der Welt! Bitte nicht klatschen!"]], "k": "schlafen", "f": "Was? Wie? Ist schon Morgen? Punkte?", "a": [
			["Null. Du hast geschnarcht.", "Das war die Musik dazu!", "Ich schlafe jetzt ohne Ton. Dafür mit offenen Augen. Schau!", "weg"],
			["Fünf. Ich bin fast mit eingeschlafen.", "Fast? Dann habe ich noch Reserven! Chrrr!", "Du schläfst fast so gut wie ich. Beim Bäumefällen. Ich habe zugesehen.", "umfallen"],
			["Zehn! Sag das keinem Faultier.", "Ein Faultier war mein Lehrer! Er weiß es nur noch nicht!", "Das Faultier hat von den zehn Punkten gehört. Es kommt sich beschweren. In drei Wochen ist es da.", "konfetti"]]},
		{"id": "blitztanz", "w": 3, "v": [[0, "Bernd tanzt den Blitztanz! So schnell, dass man fast nichts sieht!"]], "k": "tanzen", "f": "Das war es schon! Zu schnell für euch? Punkte?", "a": [
			["Null. Das war ein Krampf.", "Ja! Aber ein sehr schneller!", "Ich habe wieder Krampf. Ich meine: Ich tanze. Punkte?", "umfallen"],
			["Fünf. Der linke Fuß war gut.", "Links ist mein Talentfuß! Der rechte macht nur das Gepäck.", "Mein linker Fuß ist jetzt eingebildet. Er geht nicht mehr mit dem rechten.", "huepfen"],
			["Zehn! Mir ist beim Zusehen schlecht!", "Genau DAS wollte ich erreichen!", "Der Tanz heißt jetzt nach dir. Man fällt dabei immer an derselben Stelle um.", "konfetti"]]},
	],
	"zauberer": [
		{"id": "wegzaubern", "f": "Gleich verschwindet etwas! Was soll es sein? Bitte nichts, was wir noch brauchen!", "a": [
			["Ich! Zauber mich weg!", "Mutig! Einsteigen! Abrakadingsda! Und jetzt ... wo ist der Zettel, auf dem steht, WOHIN?", "Na, wieder da? Ich habe wegen dir drei Tage in der Kiste gesucht.", "zauberweg"],
			["Mach dich selbst weg!", "Kinderspiel! Hallo? Hier ist es dunkel! Wer hat das Licht weggezaubert?", "Hast du den Zauberer weggeschickt? Er stand plötzlich in meiner Suppe. In MEINER.", "selbstweg"],
			["Deinen Hut, bitte.", "Weg ist er! Seht ihr? Ich hatte gar keinen Hut. DAS ist Zauberei!", "Der Hut vom Zauberer ist bei mir aufgetaucht. Es ist ein Huhn drin. Es will nicht raus.", "huhnkiste"]]},
		{"id": "kaninchen", "f": "Jetzt hole ich ein Kaninchen aus der Kiste! Ganz sicher kein Huhn!", "a": [
			["Los, Kaninchen!", "Tadaaa! Das Kaninchen hat sich verkleidet. Sehr gut verkleidet.", "Das Kaninchen legt übrigens Eier. Ich sage ja nichts.", "huhnkiste"],
			["Es wird ein Huhn.", "Psst! Mach die Überraschung nicht kaputt! Ja. Es ist ein Huhn.", "Es wird ein Huhn, hast du gerufen. Du solltest selbst wahrsagen. Die Madame ist sauer.", "huhnkiste"],
			["Nimm lieber mich!", "Du bist kein Kaninchen! Egal. Einsteigen! Simsala... hoppla!", "Sag mal, bist du das Kaninchen? Der Zauberer sucht nach dir. Mit einer Möhre.", "zauberweg"]]},
		{"id": "saege", "f": "Ich zersäge jetzt jemanden! Hat jemand eine Säge? Und eine Anleitung?", "a": [
			["Ich habe eine Axt!", "Nein. NEIN. Steck die weg. Die Nummer fällt aus. Ich bin nicht da!", "Der Zauberer versteckt sich, wenn du kommst. Was hast du ihm mit der Axt gezeigt?", "selbstweg"],
			["Nimm das Huhn!", "Das Huhn hat gestern gekündigt. Da geht es! Mit meinem Koffer!", "Das Huhn wohnt jetzt bei mir. Es sagt, bei euch wird man zersägt.", "huhnkiste"],
			["Nur wenn ich danach ganz bin.", "Ganz ist ein großes Wort! Einsteigen! Hokus ... wie ging das weiter?", "Bist du noch ganz? Dreh dich mal. Na ja. Es war ja vorher auch nicht viel besser.", "zauberweg"]]},
		{"id": "riesig", "f": "Achtung! Jetzt mache ich etwas RIESIG! Haltet eure Mützen fest!", "a": [
			["Meine Muskeln, bitte!", "Abrakadingsda! Nicht ICH! Ich meinte nicht MICH!", "Riesige Muskeln wolltest du? Man sieht sie. Wenn man weiß, wo man suchen muss.", "wachsen"],
			["Den Applaus!", "Der Applaus war schon riesig! Vorhin! Als ihr noch nicht da wart!", "Ich klatsche jetzt immer, wenn du vorbeigehst. Hast du es gehört? Innerlich.", "konfetti"],
			["Mach mich lieber klein und weg!", "Klein kann ich nicht. WEG kann ich! Einsteigen!", "Klein und weg wolltest du sein. Warum bist du dann schon wieder hier?", "zauberweg"]]},
	],
	"verkaeufer": [
		{"id": "leiter", "f": "Eine unsichtbare Leiter! Sie lehnt links am Dach. Seht ihr sie? EBEN NICHT!", "a": [
			["Nehm ich! Hier ist das Geld!", "Gute Wahl! Links ans Dach stellen, springen und gedrückt halten!", "Die unsichtbare Leiter! Hast du sie noch? Ich bin gestern dagegengelaufen.", "leiter"],
			["Da ist doch gar nichts!", "Genau! NICHTS! Und davon sehr viel! Links am Dach, probiert es aus!", "Da ist nichts, hast du gesagt. Und dann saßt du auf dem Dach. Erklär mir das.", "leiter"],
			["Ich zahle mit unsichtbarem Geld.", "Endlich hat es jemand passend! Links am Dach lehnt sie!", "Dein unsichtbares Geld ist falsch. Ich habe es gegen das Licht gehalten. Man sah hindurch.", "leiter"]]},
		{"id": "hund", "f": "Ein unsichtbarer Hund! Stubenrein. Soweit man sieht!", "a": [
			["Nehm ich! Komm, Waldi!", "Waldi! Bei Fuß! Er ist schon bei Ihnen. Oder bei jemand anderem.", "Dein unsichtbarer Hund war bei mir. Mein Schnitzel ist jetzt auch unsichtbar.", "hund"],
			["Beißt der?", "Nur Leute, die nicht an ihn glauben. Schauen Sie auf den Boden!", "Beißt der noch? Ich habe hier einen unsichtbaren Biss. Tut sichtbar weh.", "hund"],
			["Ich zahle mit unsichtbarer Wurst.", "Damit kommen Sie bei IHM viel weiter als bei mir. Da läuft er schon!", "Ich habe deine unsichtbare Wurst gegessen. Oder die Luft daneben. Beides fad.", "hund"]]},
		{"id": "trampolin", "f": "Ein unsichtbares Trampolin! Es liegt genau hier vorn. Vorsicht. Zu spät!", "a": [
			["Nehm ich! Hier ist das Geld!", "Es liegt rechts vor der Bühne. Einfach drauftreten!", "Du hast dein Trampolin nicht weggeräumt! Meine Tante ist jetzt auf dem Mond.", "trampolin"],
			["Das ist doch nur Boden.", "Dann treten Sie ruhig drauf! Rechts vor der Bühne! Nur zu!", "Nur Boden, hast du gesagt. Und dann hast du gequiekt. Von sehr weit oben.", "trampolin"],
			["Ich zahle, wenn ich wieder unten bin.", "Kluger Kunde! Rechts vor der Bühne. Guten Flug!", "Bist du schon wieder unten? Dann zahl. Der Luftikus hat gefragt.", "trampolin"]]},
		{"id": "kuchen", "f": "Ein unsichtbarer Kuchen! Selbst gebacken. Ich habe ihn schon dreimal verloren!", "a": [
			["Nehm ich! Hier ist das Geld!", "Mund auf! Guten Appetit! Sie haben da noch etwas Unsichtbares am Bart!", "Du hast da immer noch unsichtbaren Kuchen im Gesicht. Seit Tagen. Alle sehen es. Nicht.", "kuchen"],
			["Macht der dick?", "Unsichtbar dick! Niemand wird es merken. Mund auf!", "Man sieht es nicht. Aber wenn du läufst, wackelt die Luft.", "kuchen"],
			["Ist da Huhn drin?", "Nur der Name. Mund auf! Und? Knusprig, was?", "Der Kuchen war mit Huhn. Er hat es mir erzählt. Das Huhn auch.", "kuchen"]]},
	],
}

## Bringen später die Leute im Camp zur Sprache (antwort_texte.gd PLATZ)
static func spaeter() -> Dictionary:
	var d := {}
	for akt in NUMMERN:
		for z in NUMMERN[akt]:
			d["q_" + z.id] = z.a.map(func(x): return x[2])
	return d


## Wo dich der Zauberer hinzaubert: [Modul in funktionen.gd, was der Zauberer ruft]
static var WOHIN := [["eisdiele", "Ist dir kalt? Dann stehst du beim Eis! Das war nicht geplant!"], ["erfinder215", "Riecht es verbrannt? Dann bist du beim Professor! Fass nichts an!"],
	["pizza", "Ich glaube, ich habe dich zur Pizza gelegt! Nicht auf den Käse treten!"], ["wackelturm", "Wackelt es? Dann weiß ich ungefähr, wo du bist! Ungefähr!"], ["affenwurf", "Hörst du Affen? Oh nein. Bleib, wo du bist! Lass dich nicht werfen!"]]
