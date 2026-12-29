extends RefCounted
## Runde 219: was die Leute fragen und was man antworten kann (antwort.gd). Reine Texte.
## D = {Frage: {f: Frage (%s = dein Name), wer: nur diese Person, a: [[Antwort, was sie dazu sagt, womit sie an einem anderen Tag ankommt, Frage, mit der es gleich weitergeht]]}}
## Fragen mit _ am Anfang kommen nur als Fortsetzung dran.

static var D := {
	"kokos": {"f": "Sag schnell, %s: Banane oder Kokosnuss?", "a": [
		["Banane!", "Typisch. Krumm wie deine Ausreden.", "Da kommt ja der Bananen-Mensch. Man riecht dich bis hier."],
		["Kokosnuss!", "Harte Schale und innen nur Wasser. Wie du, ja?", "Vorsicht, der Kokosnuss-Kopf! Bitte nicht schütteln."],
		["Schnitzel.", "Das stand gar nicht zur Wahl! Ich bewundere dich.", "Ich träume seit gestern von Schnitzel. Danke für NICHTS."]]},
	"muetze": {"f": "%s, sitzt meine Mütze gerade?", "a": [
		["Ja, aber dein Kopf nicht.", "Endlich sagt es mal einer!", "Ich habe meinen Kopf jetzt gerade gestellt. Nun ist der Hals schief."],
		["Welche Mütze?", "WO IST SIE? Ach, da. Mach das nie wieder!", "Ich halte meine Mütze heute fest. Wegen DIR."],
		["Sie sieht müde aus.", "Sie hat auch schlecht geschlafen. Ich schnarche.", "Meine Mütze lässt dich grüßen. Mich mag sie weniger."]]},
	"riechen": {"f": "Riechst du das auch, %s?", "a": [
		["Ja. Das bist du.", "Ich? Ich habe im März gebadet!", "Ich war extra baden. Und jetzt riechst DU. Komisch, oder?"],
		["Nein, meine Nase hat Urlaub.", "Kluge Nase. Meine kündigt auch bald.", "Ist deine Nase wieder da? Schade für sie."],
		["Das war der Biber.", "Der Biber sagt, das warst du!", "Der Biber redet nicht mehr mit dir. Er riecht nur noch vorwurfsvoll."]]},
	"huete": {"f": "%s, was würdest du mit hundert Hüten machen?", "a": [
		["Alle aufsetzen.", "Dann bist du sieben Meter groß. Und immer noch der Kleinste im Kopf.", "Na, schon bei Hut zwei? Oder drückt es am Gehirn?"],
		["Verkaufen!", "An wen? An dich? Du hast doch schon hundert!", "Ich habe eine Hut-Allergie bekommen. Du schuldest mir ein Taschentuch."],
		["99 zu viel.", "So spricht jemand, der seinen Kopf nie verloren hat.", "Sie nennen dich jetzt Ein-Hut. Ich habe damit angefangen."]]},
	"traum": {"f": "Ich habe heute Nacht von dir geträumt, %s.", "a": [
		["War ich gut?", "Du warst eine Ente. Aber eine sehr fleißige.", "Heute warst du wieder die Ente. Du hast mich gebissen!", "_ente"],
		["Das kostet extra.", "Dann träume ich ab jetzt von deinem billigeren Bruder.", "Ich habe wieder von dir geträumt. Schreib es an."],
		["Bitte aufhören.", "Ich kann nichts dafür! Du kommst einfach herein! Ohne Klopfen!", "Letzte Nacht hast du geklopft. Sehr höflich. Dann warst du wieder laut."]]},
	"_streit": {"f": "Du da! %s! Sag DU jetzt, wem das Ding gehört!", "a": [
		["Dir natürlich.", "HA! Hast du das gehört? Ich habe es immer gewusst! Und jetzt?", "Du hast mir recht gegeben. Seitdem redet hier keiner mehr mit mir. Danke."],
		["Dem anderen.", "Verrat! Wie viel Brot hat er dir gezahlt?", "Du hältst immer zu den anderen. Ich habe es aufgeschrieben. Auf einem Blatt. Der Wind hat es."],
		["Mir. Her damit!", "Moment. Jetzt sind wir schon drei, die streiten!", "Achtung, versteckt eure Sachen! Hier kommt: Mir-her-damit!"]]},
	"_streit2": {"f": "%s, du bist Schiedsrichter! Wer zieht hier unfair?", "a": [
		["Ihr beide. Sehr schlecht sogar.", "Schlecht?! Zieh fester, wir werden beleidigt!", "Wir haben Ziehen geübt! Jetzt ist die Türklinke ab. Alle Türklinken."],
		["Das Ding zieht. Ich habe es gesehen.", "Ich WUSSTE es! Es hat schon immer so geguckt!", "Seit du das gesagt hast, traue ich keinem Kissen mehr."],
		["Schneidet es doch durch.", "Durchschneiden?! Du bist ja noch schlimmer als wir!", "Da kommt der mit dem Durchschneiden! Haltet eure Kuchen fest!"]]},
	"_koenig": {"f": "Mein erster Befehl als König! Was befiehlt man da so?", "a": [
		["Freilimo für alle!", "LIMO FÜR ALLE! Wer bezahlt das? Du? Danke, treuer Diener!", "Der König dankt für die Limo. Die Rechnung liegt unter deinem Kissen."],
		["Dass alle dich in Ruhe lassen.", "Oh ja! He! Wieso gehen denn jetzt alle weg?", "König sein ist einsam. Ich habe mir aus Eimern ein Volk gebaut."],
		["Du bist abgesetzt.", "Das war die kürzeste Regierung aller Zeiten!", "Früher war ich König. Neun Sekunden. Es waren gute Sekunden."]]},
	"_onkel": {"f": "Moment. Dein Onkel zeigt auf deinen Rucksack. Was will er?", "a": [
		["Sein Pausenbrot von 1812.", "Es ist noch gut! Es hat nur schon einen Bart!", "Dein Onkel fragt, wo die Gurke vom Pausenbrot ist. Er meint es ernst."],
		["Er will getragen werden.", "Darum siehst du immer so müde aus! Da sitzt einer drauf!", "Trägst du deinen Onkel immer noch herum? Er winkt mir gerade."],
		["Er hat sich verlaufen.", "Seit zweihundert Jahren? Und keiner fragt nach dem Weg! Typisch!", "Dein Onkel hat nach dem Weg gefragt. Ich habe ihn zur Speisekammer geschickt."]]},
	"_montag": {"f": "Komm, noch einer. Aber diesmal mit lustig. Was ist grün und liegt im Gras?", "a": [
		["Ein Grashalm mit Feierabend.", "Hihi. HIHI. Nein, warte. HAHAHA! Hilfe!", "Der Grashalm mit Feierabend! Ich habe ihn heute gegrüßt. Er lag wirklich da!"],
		["Du. Nach Kunos Suppe.", "He! Das war ein EINZIGES Mal! Und ich war eher gelb!", "Heute gab es wieder Suppe. Sieh mich an. Bin ich schon grün?"],
		["Dienstag.", "Du brauchst Urlaub. Dringend. Und einen neuen Kalender.", "Was ist grün und liegt im Gras? DIENSTAG! Hahaha! Ich hab es jetzt verstanden!"]]},
	"_schnecke": {"f": "Sie sagt, sie hat Autogramme übrig. Willst du eins?", "a": [
		["Ja, auf die Axt!", "Sie fängt gleich an! In drei Tagen ist sie beim ersten Buchstaben fertig!", "Halt die Axt still! Die Schnecke ist gerade beim S!"],
		["Ich will ihren Trainer sprechen.", "Der Trainer ist das Faultier. Termin in elf Wochen.", "Der Trainer hat zurückgerufen. Er sagt: Laaaangsaaam."],
		["Ich fordere sie heraus!", "Mutig! Sie wärmt sich auf! Sie blinzelt schon!", "Das Rennen läuft noch. Die Schnecke führt. Du stehst ja hier rum!"]]},
	"_wange": {"f": "Jetzt will er wissen, wann ihr heiratet. Was sag ich ihm?", "a": [
		["Wenn Bäume fliegen können.", "Er sagt, das hat er bei dir schon gesehen. Morgen passt ihm gut!", "Der Frosch hat einen Anzug an! Einen grünen! Ach nein. Das ist er selbst."],
		["Er soll erst Prinz werden.", "Er übt schon! Er trägt eine Krone aus Käserinde!", "Der Frosch ist jetzt Prinz. Von der Pfütze hinten links."],
		["Sag ihm, ich bin ein Baum.", "Er weint. Und er klettert an dir hoch.", "Der Frosch wartet auf einem Baum auf dich. Auf dem falschen. Ich sage ihm nichts."]]},
	"_ente": {"f": "Willst du wissen, was du als Ente gemacht hast?", "a": [
		["Unbedingt!", "Du hast ein Haus gebaut. Aus Brot. Dann hattest du Hunger.", "Wohnst du noch im Brothaus oder hast du es schon aufgegessen?"],
		["Quak.", "Sie kann es noch! ALLE HERSCHAUEN, SIE KANN ES NOCH!", "Da kommt die Ente! Sag mal Quak! Bitte! Ich habe allen davon erzählt!"]]},
	"baeume": {"f": "Psst, %s. Glaubst du, die Bäume hören uns zu?", "a": [
		["Klar. Sie haben Blätter statt Ohren.", "Und ich habe gestern über die Eiche gelästert! Oh nein!", "Die Eiche hat heute einen Ast nach mir geworfen. Du hattest recht."],
		["Nur die alten.", "Dann rede ich nur noch mit Büschen. Büsche schweigen.", "Der Busch hat alles verraten. ALLES. Danke für den Tipp."],
		["Frag doch meine Axt.", "Du bist gruselig, weißt du das?", "Achtung, die Axt mit Beinen! Kinder, macht euch dick, dann seht ihr aus wie Steine!"]]},
	"rucksack": {"f": "Na, %s? Schwer, so ein Rucksack?", "a": [
		["Willst du ihn tragen?", "Oh, mein Rücken! Genau jetzt! So ein Zufall!", "Mein Rücken ist wieder gut. Ach, der Rucksack? AUA, mein Rücken!"],
		["Da ist mein Gewissen drin.", "Dann ist er ja leer!", "Na, immer noch leichtes Gepäck auf dem Gewissen?"],
		["Da ist ein Affe drin.", "Deshalb hat er mich vorhin gegrüßt. Nett, dein Rucksack.", "Der Affe aus deinem Rucksack schuldet mir Geld."]]},
	"witz": {"f": "%s, wie nennt man einen Baum, der schläft?", "a": [
		["Schlafholz.", "He! Das ist MEIN Witz! Du hast ihn mir aus dem Mund genommen!", "Du hast mir einen Witz geklaut. Ich habe nur drei. ZWEI!"],
		["Fällig.", "Oh! Der ist besser als meiner. Verschwinde.", "Fällig! Hahaha! Ich lache seit gestern. Mir tut alles weh."],
		["Montag.", "Das ist kein Witz, das ist ein Hilferuf.", "Geht es dir besser? Seit deinem Montags-Witz mache ich mir Sorgen.", "_montag"]]},
	"jodeln": {"f": "%s! Kannst du mir das Jodeln beibringen?", "a": [
		["Hol tief Luft und tritt dir auf den Zeh.", "JODELIIIAUA! Es geht! Es tut weh, aber es GEHT!", "Mein Zeh ist blau, aber ich singe jetzt im Chor. Zweite Kuh von links."],
		["Lieber nicht.", "Feigling. Dann lerne ich es vom Hahn.", "Der Hahn sagt, du hast Angst vor meinem Talent."],
		["Jodeln ist nur Husten mit Stolz.", "Dann habe ich die ganze Woche gejodelt!", "Hust, hust, jodeli. Hörst du den Stolz?"]]},
	"geld": {"f": "%s, leihst du mir hundert Geld? Du siehst reich aus.", "a": [
		["Ich habe nur Holz.", "Dann hundert Holz. Ich bin nicht wählerisch.", "Na, reicher Mensch? Heute schon wieder kein Kleingeld?"],
		["Klar, morgen.", "Morgen! Super! Ich schreibe es mir auf die Stirn!", "Es ist MORGEN! Wo sind meine hundert Geld?", "_schulden"],
		["Du schuldest mir noch zweihundert.", "Tu ich das? Oh. Dann ... schönes Wetter heute!", "Ich habe überall gefragt. Ich schulde dir GAR NICHTS! Glaube ich."]]},
	"_schulden": {"f": "Moment. Und wenn du es vergisst?", "a": [
		["Dann sag ich: Ich war es nicht.", "Guter Plan! Das mache ich auch immer!", "Du warst es also nicht. Komisch, das sagt hier jeder."],
		["Ich vergesse nie etwas. Wer bist du?", "HA! Nicht schlecht, Holzkopf. Nicht schlecht.", "Kennst du mich heute? Ich bin der mit dem guten Aussehen."]]},
	"stark": {"f": "Sag mal, %s, bist du stark oder ist das nur die Jacke?", "a": [
		["Fühl mal!", "Ich fühle Pudding. Mit Ärmeln.", "Da kommt ja der Pudding! Hast du heute geübt, Pudding?"],
		["Die Jacke ist sehr stark.", "Kann ich die Jacke mal sprechen? Allein?", "Guten Tag, Jacke. Ach, du bist auch dabei, %s."],
		["Ich bin nur aus Trotz so stark.", "Das ist die beste Sorte! Hält ewig!", "Na, Trotzkopf? Schon wieder einen Baum beleidigt umgehauen?"]]},
	"besser": {"f": "Unter uns, %s: Wer ist hier der Klügste im Camp?", "a": [
		["Ich natürlich.", "Haha! Hahaha! Nein, im Ernst?", "Alle herhören! Der Klügste ist da! Wie viel ist sieben mal Huhn?"],
		["Das Huhn.", "Stimmt. Es hat einen Helm und nie Rückenschmerzen.", "Das Huhn sagt, du hast endlich einmal recht gehabt."],
		["Du nicht.", "Das habe ich verstanden! Ich bin nämlich klug! Moment ...", "Ich habe drei Tage überlegt. Das war frech von dir!"]]},
	"schnarch": {"f": "Du schnarchst, %s. Man hört es bis Zone 2.", "a": [
		["Ich säge im Schlaf weiter.", "Das erklärt den Tisch. Der war gestern noch ganz.", "Letzte Nacht hast du einen ganzen Schrank geschnarcht. Respekt."],
		["Das war ein Bär.", "Der Bär sagt, er konnte wegen dir nicht schlafen!", "Der Bär ist umgezogen. Er hat jetzt Ohrenschützer."],
		["Und du redest im Schlaf.", "WAS HABE ICH GESAGT? Sag es keinem! Das mit dem Teddy!", "Du hast das mit dem Teddy doch nicht erzählt, oder? ODER?"]]},
	"frisur": {"f": "Mutige Frisur, %s. War das Absicht?", "a": [
		["Das war der Wind.", "Der Wind hat keinen Geschmack. Das sieht man.", "Der Wind war wieder da, ja? Zeig ihn an."],
		["Das ist jetzt modern.", "Bei wem? Bei Besen?", "Ich habe meinem Besen deine Frisur gezeigt. Er will auch so eine."],
		["Schau mal in den Spiegel.", "Habe ich. Er hat geklatscht. Dann ist er umgefallen.", "Mein Spiegel fragt nach dir. Er hat gern etwas zu lachen."]]},
	"arbeit": {"f": "%s, wie sieht eigentlich Arbeiten aus? Ich habe nur davon gehört.", "a": [
		["So wie ich.", "Rot im Gesicht und voller Späne? Nein danke.", "Ich habe Arbeiten geübt. Im Liegen. Geht so."],
		["Hier, nimm die Axt.", "Die ist ja schwer! Da ist ja ein GRIFF dran! Nein, nein, nein.", "Halt! Komm mir nicht wieder mit der Axt! Ich habe noch Muskelkater vom Ansehen!"],
		["Frag das Faultier.", "Es hat noch nicht geantwortet. Seit Dienstag.", "Das Faultier hat geantwortet! Es sagt: \"N\". Ich warte noch auf den Rest."]]},
	"elf": {"f": "Pass auf, %s, Denksport: Was hat vier Beine und kann fliegen?", "a": [
		["Zwei Vögel.", "Menno! Ich hatte drei Wochen dafür!", "Achtung, der Schlaumeier kommt. Versteckt die Rätsel!"],
		["Ein Tisch, wenn du ihn wirfst.", "Das ... ist richtig. Ich habe es gerade getestet. Der Tisch ist hin.", "Du schuldest uns einen Tisch. Er ist WEIT geflogen."],
		["Deine Oma.", "Woher kennst du meine Oma?", "Ich soll dich von Oma grüßen. Sie ist gerade gelandet."]]},
	"tausch": {"f": "Tauschst du deine Axt gegen meinen Löffel, %s?", "a": [
		["Was kann der Löffel?", "Suppe! Und er war einmal in einem Topf mit Koch Kuno!", "Der Löffel ist jetzt berühmt. Du hattest deine Chance.", "_loeffel"],
		["Nur mit Gabel dazu.", "Du bist hart. Die Gabel ist mein Kind.", "Die Gabel fragt jeden Tag nach dir. Du Herzloser."],
		["Niemals!", "Gut. Der Löffel hätte dich sowieso nicht gemocht.", "Der Löffel hat jemand anderen gefunden. Er ist glücklich. Ohne dich."]]},
	"_loeffel": {"f": "Letztes Angebot: Löffel und ein halber Keks!", "a": [
		["Welche Hälfte?", "Die schon gegessene. Du merkst aber auch ALLES.", "Den halben Keks habe ich aufgehoben. Er ist jetzt ein viertel Keks."],
		["Abgemacht. Reingelegt!", "Du schüttelst mir die Hand und gibst mir NICHTS? Ich will so werden wie du!", "Ich habe Hände schütteln geübt. Reingelegt! Hihi. Gut, oder?"]]},
	"gespenst": {"f": "%s, hinter dir! Ein Gespenst!", "a": [
		["Ich dreh mich nicht um.", "Kluger Mensch. Es streckt dir die Zunge heraus.", "Das Gespenst steht IMMER noch hinter dir. Es mag deinen Rücken."],
		["Das ist mein Onkel.", "Guten Tag, Herr Onkel! Sie sind aber dünn geworden!", "Dein Onkel war heute hier. Durch die Wand. Sehr netter Mann.", "_onkel"],
		["Buh!", "AAAAAH! Ich war doch der, der erschreckt!", "Ich gehe jetzt nur noch rückwärts. Falls du wieder Buh machst."]]},
	"fuesse": {"f": "Deine Füße, %s. Sind die schon ausgewachsen?", "a": [
		["Der linke noch nicht.", "Dann laufen wir bald im Kreis hinter dir her.", "Wie geht es dem linken? Grüß ihn schön."],
		["Das sind Schuhe.", "Ach so! Und ich dachte, du hast Schnürsenkel aus Haut.", "Du hattest recht, es sind Schuhe. Ich habe alle gefragt. Peinlich für mich."],
		["Deine Nase etwa?", "Lass meine Nase da raus! Wenn du daran vorbeikommst!", "Meine Nase hat drei Tage geweint. Es gab Überschwemmung."]]},
	"berg": {"f": "Wenn ich groß bin, werde ich ein Berg. Und du, %s?", "a": [
		["Ein größerer Berg.", "Immer musst du übertreiben! IMMER!", "Na, Berg? Schon gewachsen? Ich sehe nur einen Hügel."],
		["Ich bin schon fertig.", "SO? Hat man dir wenigstens etwas zurückgegeben?", "Bist du immer noch fertig? Reklamieren geht nur vierzehn Tage."],
		["Ein Schnitzel.", "Dann esse ich dich. Als Berg. So ist die Natur.", "Hallo, Schnitzel. Du siehst heute knusprig aus."]]},
	"geheim": {"f": "Kannst du ein Geheimnis bewahren, %s?", "a": [
		["Ja, klar.", "Ich auch! Darum sage ich es dir nicht.", "Du hast es niemandem gesagt! Ich dir aber auch nicht. Wir sind gut."],
		["Nein, nie.", "Perfekt, dann muss ich es nicht selbst herumerzählen: Kuno salzt mit Sand!", "ALLE wissen es! Kuno ist sauer! Sauer und sandig!"],
		["Kommt darauf an, wie peinlich.", "Sehr peinlich. Es geht um dich, deine Unterhose und die Wäscheleine.", "Hübsche Unterhose, übrigens. Die mit den Entchen."]]},
	"kaputt": {"f": "Äh, %s ... Nehmen wir mal an, jemand hat etwas kaputt gemacht.", "a": [
		["Was?", "Nichts! Und es war auch schon vorher ganz krumm!", "Gute Nachricht: Es ist wieder ganz. Fast. Tritt nicht fest auf.", "_kaputt"],
		["Dann war es der Affe.", "Genau das wollte ich hören! Danke, Chef!", "Der Affe hat einen Anwalt. Er heißt Zwick. Er will dich sprechen."],
		["Das warst du.", "Ich sagte JEMAND! Jemand! Mit meinem Gesicht!", "Ich habe Jemand gefunden. Er war im Spiegel. Er tut mir leid."]]},
	"_kaputt": {"f": "Also gut. Es war ein Stuhl. Ein sehr kleiner. Mit Dach und Fenstern.", "a": [
		["Das ist ein HAUS!", "Jetzt, wo du es sagst! Darum war es drinnen so gemütlich!", "Das Stuhl-Haus steht wieder. Man sitzt jetzt auf dem Schornstein."],
		["Ich liebe kleine Stühle.", "Dann kaufst du ihn mir ab? Er liegt da drüben, da und da.", "Dein Stuhl ist fertig geliefert. In vierzig Teilen. Gern geschehen."]]},
	"langsam": {"f": "Gestern hat dich eine Schnecke überholt, %s. Zweimal.", "a": [
		["Ich habe sie gewinnen lassen.", "Sie erzählt es überall. Mit Pokal.", "Die Schnecke will eine Revanche. Sie gibt dir zwei Tage Vorsprung."],
		["Das war eine Rennschnecke.", "Sie hatte einen Rückspiegel! Und hat gegähnt!", "Die Schnecke hat jetzt Streifen auf dem Haus. Wegen dir.", "_schnecke"],
		["Und du standest nur herum.", "Zuschauen ist auch Sport! Ich habe Muskelkater in den Augen!", "Meine Augen sind wieder fit. Los, blamier dich noch einmal!"]]},
	"kuss": {"f": "Der Frosch da drüben behauptet, er ist ein Prinz. Küsst du ihn, %s?", "a": [
		["Bäh, nein!", "Er hat es gehört. Er quakt jetzt traurig. In Moll.", "Der Frosch hat jetzt einen Fanclub gegen dich. Zwölf Mitglieder."],
		["Nur auf die Wange.", "Frösche haben keine ... oh. OH. Er ist rot geworden!", "Der Frosch schreibt dir Gedichte. Sie reimen sich alle auf Quak.", "_wange"],
		["Du zuerst.", "Hab ich schon! Jetzt habe ich Warzen und er hat Angst!", "Meine Warzen sind weg! Der Frosch leider auch."]]},
	"chef": {"f": "Wer hat dich eigentlich zum Chef gemacht, %s?", "a": [
		["Ich mich.", "So einfach geht das? Dann bin ich ab jetzt König!", "Verneige dich! Ich bin seit gestern König. Du hast es mir beigebracht!", "_koenig"],
		["Die Axt.", "Die Axt habe ich nicht gewählt! Ich war für den Eimer!", "Der Eimer tritt nächstes Jahr wieder an. Zieh dich warm an."],
		["Niemand. Psst.", "ALLE HERHÖREN! DAS IST GAR KEIN ECHTER CHEF!", "Hallo, falscher Chef! Keine Angst, ich sag es keinem mehr. Alle wissen es schon."]]},
	"suppe": {"f": "In meiner Suppe war ein Schuh, %s. Vermisst du einen?", "a": [
		["Nein, zwei.", "Dann ist der zweite im Nachtisch.", "Der Pudding heute hatte Schnürsenkel. Ich dachte an dich."],
		["Wie hat er geschmeckt?", "Nach Donnerstag. Und nach dir.", "Kuno hat Schuhsuppe jetzt auf der Karte. Benannt nach dir!"],
		["Das war mal Kunos Mütze.", "Darum die Haare! DARUM DIE HAARE!", "Ich esse nur noch Steine. Die haben keine Haare. Danke auch."]]},
	# ---- Leute mit Namen
	"klara": {"wer": "Kapitänin Klara", "f": "Ahoi, %s! Rate, wie viele Schiffe ich schon versenkt habe.", "a": [
		["Eins?", "Pah! Eins vor dem Frühstück! Es waren ELF. Alle meine.", "Ahoi, Landratte! Seit gestern sind es zwölf. Das Ruderboot zählt."],
		["Hattest du überhaupt eins?", "Frechheit! Eins war sogar fast wasserdicht!", "Ich hatte Schiffe! Hier, ein Beweis: ein nasser Schuh!"],
		["Darf ich Badewanne sagen?", "Sag nie wieder Badewanne. Das war das Flaggschiff.", "Die Badewanne schwimmt wieder! Falls du den Stöpsel siehst: FINGER WEG."]]},
	"kuno": {"wer": "Koch Kuno", "f": "Probier mal, %s! Was fehlt der Suppe?", "a": [
		["Ein Arzt.", "Sehr witzig. Der Arzt hat sie probiert. Er liegt da drüben.", "Der Arzt ist wieder wach. Er lässt dich grüßen und isst nur noch Brot."],
		["Salz.", "Da ist schon ein Kilo drin! Du hast die Zunge eines Kamels!", "Ich habe noch ein Kilo Salz hineingetan. Der Löffel steht jetzt von allein."],
		["Nichts, sie lebt ja.", "Psst! Sie weiß noch nicht, dass sie Suppe ist!", "Die Suppe ist weggelaufen. Sie hat nach dir gefragt. Lauf."]]},
	"gitti": {"wer": "Bergsteigerin Gitti", "f": "Na, %s, schwindelfrei? Oder hältst du dich am Boden fest?", "a": [
		["Ich falle nur elegant.", "Mit Doppelschraube und Gesicht zuerst. Habe ich gesehen!", "Da ist ja unser fallender Stern! Kopf schon wieder rund?"],
		["Der Boden hält sich an mir fest.", "Ha! Der Spruch gehört auf einen Gipfel. In Stein!", "Ich habe deinen Spruch auf den Gipfel geschrieben. Mit Schreibfehler."],
		["Berge sind nur faule Hügel.", "RAUS! Raus aus meinem Tal!", "Ich habe dem Berg erzählt, was du gesagt hast. Er hat gegrollt."]]},
	"fred": {"wer": "Forscher Fred", "f": "Halt still, %s! Auf dir sitzt ein sehr seltener Käfer!", "a": [
		["Wie heißt er?", "Er heißt jetzt wie du: %s der Zweite. Er ist der Hübschere.", "Dein Käfer hat geheiratet. Du warst nicht eingeladen. Es war ihm peinlich."],
		["Das ist ein Krümel.", "Ein Krümel mit sechs Beinen! Das ist NOCH seltener!", "Der Krümel ist geschlüpft. Es ist ein Keks!"],
		["Nimm ihn weg!", "Er sagt, DU sollst weggehen. Er war zuerst da.", "Der Käfer wohnt jetzt bei mir. Er sagt, bei dir war es ihm zu laut."]]},
	"frieda": {"wer": "Oma Frieda", "f": "Kind, du bist ja nur noch Haut und Holz! Isst du auch genug, %s?", "a": [
		["Ja, Oma.", "Lüg mich nicht an! Ich höre deinen Bauch bis zur Mühle!", "Dein Bauch hat heute Nacht wieder bei mir angerufen."],
		["Nur Bananen.", "Dann wundert mich das Klettern nicht. Und der Geruch.", "Hier, iss was Richtiges! Und lass die Schale liegen, der Bürgermeister kommt gleich."],
		["Was gibt es denn?", "So ist es brav! Rindensuppe! Setz dich! Widerstand ist zwecklos!", "Du hast deinen Teller nicht leer gegessen. Er wartet. Er hat Geduld."]]},
	"herr": {"wer": "Herr von Zapfenstein", "f": "Guten Tag! Sagen Sie, %s, wo finde ich hier den Teppich?", "a": [
		["Das ist Moos.", "Moos? Unter meinen SCHUHEN? Holen Sie sofort eine Kutsche!", "Ich gehe jetzt auf Zehenspitzen. Ihr Moos hat mich angefasst."],
		["Der ist in der Wäsche.", "Der ganze Waldboden? Vorbildlich! So sauber hätte ich Sie nicht eingeschätzt.", "Ist der Waldboden schon trocken? Ich wollte darauf ausrutschen."],
		["Sie stehen auf einem Frosch.", "Ich dachte, das ist die Klingel! Pardon, mein Herr!", "Der Frosch und ich sind jetzt per Du. Sie und ich NICHT."]]},
	"Gustav": {"wer": "Gustav", "f": "Willst du mit unter den Schirm, %s? Es könnte gleich regnen. Seit neun Jahren.", "a": [
		["Es ist sonnig!", "GENAU so fängt es immer an!", "Siehst du? Heute regnet es auch nicht. Verdächtig, oder?"],
		["Rück mal.", "Hach! Zu zweit wartet es sich schöner. Dein Ellbogen ist in meinem Ohr.", "Mein Ohr hat noch die Form von deinem Ellbogen."],
		["Dein Schirm hat ein Loch.", "Das ist ein Fenster! Für schlechtes Wetter!", "Ich habe dem Loch einen Vorhang genäht. Zufrieden?"]]},
	"Hilde": {"wer": "Hilde", "f": "Tanzt du mit mir, %s? Oder hast du zwei linke Bäume?", "a": [
		["Ich habe drei linke Füße.", "Mir reichen zwei! Der dritte kann klatschen!", "Wie geht es meinem Zeh, fragst du? Platt! Seit unserem Tanz!"],
		["Bäume fallen, ich tanze nicht.", "Dann fall im Takt! Und eins und zwei und BUMM!", "Gestern bist du über die Wurzel gefallen. Im Takt! Ich war so stolz."]]},
	"Knut": {"wer": "Knut", "f": "Psst, %s. Bin ich gerade wach?", "a": [
		["Nein.", "Gut, dann arbeite ich ja gar nicht. Zzzz.", "Du bist doch der aus meinem Traum! Geh da mal raus, es zieht."],
		["Ja, leider.", "Wer war das? WER HAT MICH GEWECKT?", "Du hast mich neulich geweckt. Ich zähle das als Überfall."],
		["Dein Kissen hat dich verpetzt.", "Verräter! Und dabei kennt es alle meine Träume!", "Mein Kissen und ich reden wieder. Über dich. Leise."]]},
	"Frieda": {"wer": "Frieda", "f": "Mein Falter, Herr Schmidt, möchte wissen, ob du eine Blume bist, %s.", "a": [
		["Sag ihm: vielleicht.", "Er wird rot! Er hat sich gesetzt! Auf dich! Nicht atmen!", "Herr Schmidt fragt jeden Tag, ob du schon blühst."],
		["Ich bin ein Kaktus.", "Er sagt, das erklärt dein Gesicht.", "Achtung, Herr Schmidt, der Kaktus kommt!"]]},
	"Bodo": {"wer": "Bodo", "f": "Wie spät ist es, %s? Mein Wecker sagt: Käse.", "a": [
		["Dann ist es Mittag.", "Käse ist Mittag! Du bist ein Uhrmacher!", "Heute sagt der Wecker Wurst. Ist das früher oder später als Käse?"],
		["Viertel vor Hammer.", "OH NEIN! Viertel vor Hammer! Ich komme zu spät! Wohin eigentlich?", "Ich war gestern pünktlich um Hammer da. Keiner sonst. KEINER."],
		["Zeit für einen neuen Wecker.", "Pssst! Er hört das! Er tickt sowieso schon nicht richtig!", "Der Wecker ist beleidigt. Er klingelt jetzt nur noch rückwärts: gnirr."]]},
	"Edda": {"wer": "Edda", "f": "In meinem Buch kommst du vor, %s! Willst du wissen, wie es ausgeht?", "a": [
		["Ja!", "Du wirst von einem Baum umarmt. Ziemlich fest. Kapitel elf.", "Ich bin bei Kapitel zwölf. Du trägst da ein Kleid. Es steht dir."],
		["Nein, nicht verraten!", "Gut. Aber hüte dich vor dem Huhn. Mehr sage ich nicht.", "Hast du dich vor dem Huhn gehütet? Nein? Oh. Oh je."],
		["Bin ich der Held?", "Du bist der Busch auf Seite neun. Aber ein guter!", "Seite neun ist meine Lieblingsseite. Du raschelst da so schön."]]},
	"Ede": {"wer": "Ede", "f": "Stell dich vor mich, %s! Sieht die Ente mich noch?", "a": [
		["Sie sieht dich.", "Ich wusste es! Tu so, als wäre ich ein Strauch!", "Sie hat dich auf ihrer Liste! Die Ente! Es tut mir leid!"],
		["Welche Ente?", "SIE HAT DICH SCHON! Sie bezahlt dich! In Brot!", "Na, wie viel Brot hast du bekommen, du Verräter?"],
		["Sie winkt.", "Mit welchem Flügel? MIT WELCHEM FLÜGEL?", "Es war der linke Flügel. Ich habe die ganze Nacht nachgedacht."]]},
	"Wilma": {"wer": "Wilma", "f": "Meine Wolke mag dich, %s. Sie wird immer ganz nass, wenn du kommst.", "a": [
		["Ich mag sie auch.", "Oh nein, jetzt weint sie vor Freude. Meine SCHUHE!", "Die Wolke hat einen kleinen Donner bekommen. Er hat deine Stimme."],
		["Hat sie eine Trockner-Schwester?", "Das hat sie gehört. Sie sammelt Hagel. Für dich.", "Der Hagel ist fertig. Er ist zu früh dran, aber er übt schon."]]},
	"Horst": {"wer": "Horst", "f": "Halt still, %s, ich gieße dich kurz. Du siehst trocken aus.", "a": [
		["Ich bin ein Mensch!", "Das sagen sie alle. Der Zaun hat das auch gesagt.", "Du bist gewachsen! Drei Millimeter! Gern geschehen!"],
		["Bitte nur die Füße.", "Kenner! Die Wurzeln zuerst! Du wirst mal ein schöner Ahorn.", "Hast du schon Knospen? Zeig mal hinter den Ohren."]]},
	"Trudi": {"wer": "Trudi", "f": "Na, %s, zu laut? BUMM! Soll ich leiser?", "a": [
		["Was?", "ICH FRAGTE, OB ICH LEISER SOLL! BUMM!", "HALLO! ICH REDE JETZT LAUTER, WEIL DU SCHLECHT HÖRST!"],
		["Lauter!", "ENDLICH! JEMAND! MIT! GESCHMACK! BUMM! BUMM!", "Die Mühle hat sich beschwert. Der Stein ist gesprungen. Danke für den Mut!"],
		["Ja, bitte.", "bumm. so? bumm. ich hasse es. bumm.", "Leise trommeln war furchtbar. Ich habe drei Tage geflüstert. MIT DEN FÜSSEN!"]]},
	"Kalle": {"wer": "Kalle", "f": "%s! Schnell! Halt mich fest oder lass mich los?", "a": [
		["Festhalten!", "Puh. Danke. Jetzt habe ich einen Freund und einen langen Arm.", "Mein Arm ist seit dir vier Zentimeter länger. Praktisch beim Kratzen."],
		["Loslassen!", "Ich fliiieg... nein. Ich hüpfe. Wie immer. Schade.", "Ich war gestern auf dem Dach! Wegen dir! Die Aussicht war super, das Runterkommen nicht."]]},
	"Rosi": {"wer": "Rosi", "f": "Berta, meine Blume, möchte dich etwas fragen, %s. Traust du dich?", "a": [
		["Frag, Berta.", "Sie fragt, warum du nach Harz riechst und ob das ansteckend ist.", "Berta riecht jetzt auch nach Harz. ES IST ANSTECKEND!"],
		["Blumen reden nicht.", "Sie sagt: Holzköpfe eigentlich auch nicht. Und trotzdem stehst du da.", "Berta redet seit gestern nur noch über dich. Nichts Gutes."],
		["Ich gieße sie lieber.", "Sie ist in dich verliebt. Bitte sei vorsichtig, sie hat Dornen im Schrank.", "Berta hat ein neues Blatt. Sie hat es nach dir benannt: das Schiefe."]]},
}

## Wenn jemand darauf zurückkommt, darf man sich noch herausreden: [Antwort, was dann kommt (eins davon)]
static var AUSREDEN := [
	["Das war ein Witz!", ["Dann habe ich drei Tage zu spät gelacht. Ha. Ha.", "Witze erkennt man daran, dass jemand lacht. Merk dir das.", "Ach SO. Dann nehme ich die Torte wieder mit."]],
	["Dazu stehe ich!", ["Dann steh mal fest. Hier wird gleich geschubst.", "Mutig. Dumm, aber mutig.", "Respekt. Ich stehe ja nicht einmal zu meinen Socken."]],
	["Das war mein Zwilling.", ["Der sah aber besser aus.", "Dein Zwilling hat mir eine Banane versprochen. Richte es ihm aus.", "Zwei von deiner Sorte? Ich ziehe um."]],
]

const STUMM := ["Reden ist wohl nicht deins. Macht nichts, die Wand sagt auch nie was.", "Einfach weggehen. Das merke ich mir! Kurz.", "Keine Antwort? Dann gewinne ich!", "Aha. Nichts gehört, ja? Den Trick kenne ich von meinem Hund."]

## Was die Leute vom Quatschplatz später noch sagen: {Schlüssel: [je Antwort ein Satz]} (quatschplatz.gd)
static var PLATZ := preload("res://quatsch_texte.gd").spaeter()


## Womit kommen sie zurück? "" = diese Frage oder Antwort gibt es nicht
static func spaeter(id: String, i: int) -> String:
	var l: Array = D[id].a.map(func(a): return a[2]) if D.has(id) else PLATZ.get(id, [])
	return l[i] if i >= 0 and i < l.size() else ""
