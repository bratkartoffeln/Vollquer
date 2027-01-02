# Vollquer Klassik

Öffne project.godot in Godot 4.8 und starte mit F5. Die Startszene ist classic/main.tscn. Steuere das Menü mit den Pfeiltasten und Enter. Im Rennen lenkst du mit den Pfeiltasten oder WASD. Shift zündet den Turbo. Antippen genügt. Drücke die Taste im ersten Viertel einer Sekunde nach Grün für einen besonders kräftigen Start. Hältst du sie schon vor Grün, bekommst du den normalen Schub. Die Anzeige sinkt während des Schubs und füllt sich danach je nach Fahrzeug unterschiedlich schnell. Für den nächsten Impuls Shift loslassen und bei voller Anzeige erneut drücken. Die Leertaste zieht die Handbremse. R setzt den Wagen zurück.

Unter **Einzelspieler → WORLD ERFURT** kannst du in Classic und Eigen ganz Erfurt offline erkunden. Wähle einen der elf Wagen und drücke Enter. Mit dem Startparameter `-- --erfurt` gelangst du direkt zur Wagenwahl. Die Fahrzeuge und Instrumente entsprechen deiner Variante und der gewählten Auflösung. Der Worldmodus übernimmt [Fahrphysik, Geräusche und Effekte](../world/README.md) aus der freien Fahrt. Jeder Reifen reagiert auf den jeweiligen Straßenbelag.

Wähle mit **0–9** oder **L** einen Startort. **L** führt zur Abbiegespur auf der Leipziger Straße. Mit **0** startest du vor den drei Gleisen an der Salinenstraße, mit **3** auf der Bahnhofstraße und mit **5** vor der Gerabrücke an der Riethstraße. **R** setzt den Wagen zum gewählten Start zurück. **C** wechselt die Kamerahöhe. **Esc** führt zum Einzelspielermenü.

Mit **M** pausierst du auf der Stadtkarte und kehrst zur Fahrt zurück. Zoome mit dem Mausrad und klicke für einen Ortswechsel eine Nummer oder einen Listeneintrag an. **B** blendet die Buslinien ein und aus. Mit **Bild ↑ / ↓** wechselst du Linie und Richtung. **Tab** zeigt den nächsten Halt. Ampeln und Haltestellenschilder dienen der Orientierung. Es fahren noch keine Busse oder Bahnen.

Die bearbeiteten Kartendaten in `world/erfurt*.osm.gz` und `world/erfurt.bus.gz` stammen von den [OpenStreetMap-Mitwirkenden](https://www.openstreetmap.org/copyright) und stehen unter [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Die Höhendaten in `world/erfurt.dem` basieren auf dem DGM 1 Thüringen © GDI-Th, [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0), bearbeitet über [Mapterhorn](https://mapterhorn.com/attribution/). Gebäude, Beläge und Brückenhöhen sind vereinfacht.

Unter **Optionen → Spiel-Optionen → Intro** schaltest du den Vorspann beim Spielstart mit ← oder → aus und wieder ein. Die Wahl gilt für alle Varianten. Beim ersten Start ist das Intro aktiviert. Überspringe ihn mit einer Taste, einem Mausklick oder einem Controllerknopf. Mit **I** im Hauptmenü kannst du ihn erneut ansehen. Die Musik pausiert während des Films. Den Filmton regelt die SFX-Lautstärke. Im Editor hat ein deaktiviertes **Play Intro** am Wurzelknoten von `classic/main.tscn` Vorrang. Der Direktstart von Strecken und Fahrzeugen mit F6 bleibt unverändert.

Unter **Optionen → Spiel-Optionen → Variante** wechselst du mit ← oder → zwischen **Classic** und **Eigen**. Verlasse die Optionen mit zweimal Esc, um die Wahl zu übernehmen. Classic nutzt deinen bisherigen Spielstand. Eigen beginnt mit denselben Grundregeln und einem eigenen Profil. Fortschritt, Rekorde, Geister und Einstellungen wie die Rundenzahl bleiben je Variante getrennt. Das Intro läuft beim Wechsel nicht erneut.

Die elf Rennwagen in **Eigen** nutzen in der Auswahl, im Rennen und in World dieselben symmetrischen Karosserien. Das Spiel schneidet die fertige Karosserie an der Längsachse und spiegelt die rechte Hälfte samt Radkästen, Spiegeln und Zierleisten. Die sichtbaren Räder sind je Achse zentriert. Die physischen Aufhängungen bleiben an ihren bisherigen Positionen. Beim Schulbus liegen die vier Heckscheiben auf gleicher Höhe und die beiden Heckwischer bewegen sich gegenläufig.

In **Eigen** fällt das Licht von Scheinwerfern, Rückleuchten, Warnlichtern, Fenstern und Effekten auch auf die Fahrzeuge. Das ist besonders beim Hinterherfahren und unter Straßenlaternen sichtbar.

Bei Tag werfen die Rennwagen in **Eigen** Schatten mit den Umrissen von Karosserie, Rädern und Anbauteilen. Die Reifen zeichnen sich direkt auf der Fahrbahn ab. Beim Abheben löst sich der Schatten vom Auto, wird weicher und verblasst mit zunehmender Höhe. Nachts bleiben die Bodenschatten ausgeschaltet.

Auf **Eigen → Karibik → Nacht** drehen sich die beiden Lichtkegel des Leuchtturms in acht Sekunden einmal um die Insel. Am Landeplatz blinken die roten Leuchten abwechselnd. Achte auf die vier Hovercrafts mit ihren Scheinwerfern.

Wähle **Eigen → USA → Nacht**, um die gelb blinkenden Ampeln und die Straßenlaternen an der Kreuzung zu sehen. Die beiden Sattelzüge tragen Scheinwerfer, rote Heckleuchten und gelbe Seitenleuchten am Auflieger.

Auf der Strecke **Österreich** beleuchten in **Eigen → Nacht** Fenster und Straßenlaternen das Dorf. Beide Gondeln haben eine mitfahrende Innenbeleuchtung. Bei Tag und Nacht ziehen Nebelbänke über die Strecke. Am Anstieg vor dem Tunnel, nach der Sprunglandung und in der Kehre fällt in **Eigen** dichterer Schnee. Die Kartenübersicht bleibt frei.

Auf **Österreich** und **Island** starten die Rennwagen in **Eigen** bei Tag und Nacht mit Schneeflecken und vereisten Scheibenrändern. Auf verschneiter Fahrbahn und in Schneeschauern sammelt sich mehr Schnee an. Auf Island findest du die Schneeflächen auf der Nebenstrecke. Nitro bläst den lockeren Schnee nach hinten weg. Der Scheibenfrost bleibt erhalten. Das Fahrverhalten bleibt gleich.

In **Eigen** sammelt sich bei Tag und Nacht Schlamm an Rädern und Karosserie. Die beiden Fahrzeugseiten verschmutzen getrennt, je nachdem, welche Räder durch den Matsch fahren. Probier dafür die Schlammwege in **Brasilien** oder die fünf Pfützen in **Kanada** aus. Regen wäscht den Belag langsam ab. Schneller geht es im kanadischen Bach, in der Furt der **Karibik** und unter den Wasserfällen in Brasilien. Nitro entfernt nur den lockeren Schnee.

In **Eigen** bleibt feine graue Asche auf Lack, Scheiben und Rädern haften. Sie fällt im Umfeld der sechs Aschequellen in **Brasilien** und der vier am Krater auf **Island** nieder. Auf allen Strecken können auch die dunklen Wolken nach einer Explosion Asche hinterlassen. Regen und Wasserdurchfahrten waschen sie ab. Pfützen zählen weiterhin als Matsch.

Bei Regen, Schneefall, Spritzwasser oder frischem Belag laufen die Scheibenwischer automatisch. Sie ziehen freie Bögen durch Matsch, Schnee und Asche. Der Belag bleibt an den Scheibenrändern und auf den Seitenscheiben sichtbar. Bus und Monster haben hinten zwei getrennte Wischfelder. Evac und Smoke haben nur vorn Scheibenwischer, da ihnen eine Heckscheibe fehlt.

Auf den sieben importierten Strecken in **Eigen** folgen Straßenränder, Böschungen und Banden den abgerundeten Kurven. Die Fahrbahn und die Kollisionsflächen nutzen dieselben Zwischenpunkte. Startplätze, Abzweigungen und Sprungkanten bleiben an ihren bisherigen Positionen. Asphalt, Schotter und Schnee haben eine durchgehende Oberflächenstruktur. Die 3D-Ansicht nutzt mindestens vierfache Kantenglättung.

In **Kanada** folgen Felswände, Wiesen und Bachufer den abgerundeten Hängen. An den Ufern liegen teilweise überspülte Steine. Die größeren Geländeformen teilen sich ihre Geometrie mit den Kollisionsflächen. Gesteinsschichten und Moos gehen über die Grenzen der ursprünglichen Texturen hinweg ineinander über.

In Kanada ziehen bei Tag und Nacht Windböen durch die Tannen. Jeder Baum wiegt sich in seinem eigenen Rhythmus. Der Stamm bleibt am Boden fest, die Zweigspitzen wippen schneller als die Krone. Im geteilten Bildschirm sehen beide Fahrer dieselben Böen.

Weitere Details in Kanada sind Gräser, Getreide, gebundene Strohballen, Häuser und Schilder. Die Holzbrücken haben einzelne Bohlen und Beschläge. Im Bach und am Wasserfall bewegen sich Strömung und Schaum. Das Spiel erzeugt diese Details beim Laden aus den lokalen Streckendaten. **Classic** behält die ursprüngliche Geometrie und die ursprünglichen Beläge.

Bei Auflösungen über 800 × 600 zeigt die rote Klippenwarnung in **Eigen** einen Wagen, der über eine Kante kippt. Die Richtungstafeln behalten ihre Vorder- und Rückseiten auch dort, wo sie in den Streckendaten als Fahrbahnfläche geführt werden. Am kanadischen Wasserfall weisen drei rot-weiße Pfeile den Weg.

In **Eigen** siehst du räumlichen Reifenqualm, Staub, Rauch, Nebel, Schneewolken und Dampf. Der Nebel bleibt bei Tag und Nacht im Lichtschein der Blinkhütchen sichtbar. Nachts färben die Fahrzeuglichter nahe Wolken ein. Die Rauchoption schaltet weiterhin nur bestimmte Effekte ab. Nebel und Geysire bleiben sichtbar.

Beim ersten Wechsel zu Eigen legt das Spiel die Vorlage `eigen.json` im Ordner `user://Varianten` an. Unter Windows liegt er normalerweise in `%APPDATA%\Godot\app_userdata\Vollquer Klassik\Varianten`, unter Linux in `~/.local/share/godot/app_userdata/Vollquer Klassik/Varianten`. Bearbeite die Datei oder kopiere sie zum Beispiel als `sprint.json`. Nach einem Neustart steht dann auch **Sprint** zur Wahl.

```json
{
  "default_laps": 1,
  "countdown_seconds": 2.5,
  "rival_speed": 1.15,
  "original_obstacle_centres": false,
  "original_return_heading": false,
  "weather": "snow",
  "time_of_day": "night",
  "effects": {"tint": "#6054ff10"}
}
```

Der Dateiname vor `.json` darf bis zu zwölf ASCII-Kleinbuchstaben, Ziffern oder Unterstriche enthalten und darf nicht mit einer Ziffer beginnen. `classic` ist reserviert. Die ersten vier Felder steuern die Rundenvorgabe (1–9), den Countdown (0,5–8 Sekunden), das KI-Tempo (Faktor 0,4–1,8) und die Mittelpunktprüfung bei Hindernissen. Eine bereits gespeicherte Rundenzahl hat Vorrang. Die Vorlage führt keinen Programmcode aus. Fehlt eine zusätzliche Variante beim Start, öffnet sich Classic.

Mit `"original_return_heading": false` dreht sich der Wagen bei der Rückkehr auf dem kürzesten Weg in Straßenrichtung. Classic nutzt den Drehweg der Windows-Fassung. Kurz vor dem Ziel kann der Wagen deshalb quer zur Straße oder sogar in Gegenrichtung aufsetzen. Ohne den Eintrag übernimmt Eigen die Classic-Regel.

### Wetter und Darstellung in Eigen

Ändere die Werte in `eigen.json` und starte das Spiel neu. Das Beispiel oben zeigt Schnee und eine kühle Nachtstimmung. Bestehende Dateien bleiben erhalten. Die Auswahl im Spiel hat Vorrang vor der Vorgabe für die Tageszeit.

| Feld | Werte | Wirkung |
| --- | --- | --- |
| `weather` | `original`, `clear`, `rain`, `snow` | Streckenwetter beibehalten, Niederschlag ausblenden oder durchgehend Regen bzw. Schnee anzeigen. |
| `time_of_day` | `original`, `day`, `dawn`, `dusk`, `night` | Vorgabe für Strecken ohne gespeicherte Wahl. Bei `original` startet Tokio nachts und die übrigen Strecken bei Tag. `dawn` und `dusk` färben die Tagesansicht ein. |
| `effects.tint` | `#RRGGBBAA` | Zusätzlicher Farbfilter. Die letzten zwei Stellen bestimmen die Deckkraft, höchstens 60 Prozent. `#00000000` schaltet den Filter aus. |

Die Farbstimmung gilt für die einzelne Rennansicht. Im geteilten Bild bleibt die Farbüberlagerung aus. Minimap und Instrumente behalten ihre Farben. Niederschlag und Farbfilter ändern weder die Haftung noch Streckenhindernisse wie Blitze. Die Tageszeit wechselt während der Fahrt nicht.

### Tageszeit bei der Kartenauswahl

Markiere in **Eigen** eine Strecke und wechsle mit **← / →**, dem Steuerkreuz oder einem Klick auf den blauen Schalter unter der Karte zwischen **Tag** und **Nacht**. Mit **Enter** startest du wie gewohnt. Das Spiel speichert die Wahl pro Strecke lokal. Sie gilt auch für die Spiegelrichtung. In Tokio kannst du so bei Tageslicht mit ausgeschalteten Straßenlampen fahren.

### Gold Rush in Eigen

Auf der zweiten Strecke (USA) haben die Sandflächen und die geschichteten Canyonwände ein feineres Geländeprofil. Tagsüber werfen die Felsen, die Häuser der Westernstadt und die Kakteen Schatten auf die Strecke. Die Schattenkarte entsteht einmal beim Laden. Gräser, Büsche und Kakteen bewegen sich im Wind, die Steppenläufer rollen auf ihren bisherigen Bahnen. Auch auf der gespiegelten Strecke bleiben Fahrbahn und Hindernisse an ihren bisherigen Positionen.

### Snake Island in Eigen

Auf der dritten Strecke (Karibik) läuft die Brandung entlang der abgerundeten Felsufer und Sandstrände. Die Wassertiefe bestimmt den Übergang von Türkis zu Dunkelblau. In der Furt bleiben die Reifenspuren und die Gischt der vier Hovercrafts sichtbar.

An der Promenade bewegen sich die Wedel der 42 Palmen und die Gräser im Wind. Die Häuser haben Balkone, Fensterläden und Markisen. Brücken, Bootshäuser, Leuchtturm und Landeplatz haben zusätzliche 3D-Details. Bei Tag entsteht die Schattenkarte einmal beim Laden. Bei Nacht leuchten 26 Ausleger und 12 Kugellampen. Die Änderungen gelten auch auf der gespiegelten Strecke.

### Cape Thor in Eigen

An beiden Wasserfällen fließt das Wasser aus einer Felsnische über mehrere Stufen. Die Strähnen beschleunigen beim Fallen und geben stellenweise den Blick auf den nassen Basalt frei. Unten breitet sich Schaum auf dem Wasser aus. Die Animation folgt der Rennzeit und hält in der Pause an. Classic behält die vier ursprünglichen Animationsbilder.

Im Hafen liegen zwei Fischkutter mit Netzwinden und ein Frachter mit sechs Containern und Ladegeschirr. Die gerundeten Rümpfe schließen an die Wasserlinie der Strecke an. Die Kutter wiegen sich etwas stärker als der schwere Frachter. Nachts folgen die roten und grünen Positionslichter der Bewegung der Brücke.

Zwischen den Eisflächen im Hafen, in der westlichen Bucht und im Fjord wippen 18 einzelne Schollen. Im geschützten Hafen sind die Wellen kleiner als draußen. Der Seegang folgt der Streckenzeit und pausiert mit dem Rennen. Die Fahrbahn und die Kollisionsflächen bleiben unverändert.

### Fahrzeugbeleuchtung in Eigen

Alle elf Fahrzeuge haben rote Rückleuchten. Beim Bremsen oder mit der Handbremse leuchten sie heller. Im Rückwärtsgang schalten sich weiße Leuchten hinzu. Beim Polizeiwagen wechselt der Lichtschein auf der Strecke mit den roten und blauen Blinkphasen auf dem Dach. Bei Nacht schalten sich die Frontscheinwerfer ein. Die Rückleuchten werfen auch ohne Bremsen einen schwächeren roten Lichtschein auf die Straße. Classic verwendet weiterhin die ursprüngliche Darstellung.

Bei Nacht bleiben die Fahrzeuglichter auch beim Springen, beim Salto und im Plattmodus an. In der Luft folgen die Scheinwerfer der Neigung des Wagens. Der rote und weiße Lichtschein am Boden wird mit zunehmender Höhe schwächer. In Kanada strahlen die Blinkhütchen gelborange und die Warnzeichen am Bahnübergang rot. Zug und Traktor beleuchten die Strecke vorne weiß und hinten rot.

Im Eigenmodus entfällt nachts auf allen Strecken der feste Schatten direkt unter den Fahrzeugen. In Kanada fällt nachts warmes Licht aus den Häusern. Die Fenstersprossen zeichnen sich im Lichtschein ab. Fährst du durch den Lichtkegel, wirft dein Wagen einen weichen Schatten. Die Beleuchtung folgt auch der gespiegelten Strecke.

In Kanada folgen die Scheinwerfer nachts auch steilen Straßen. Bei einer Explosion blitzt die Umgebung hell auf und glüht orange nach. Nitro hinterlässt eine goldene Lichtspur. Bei der Wiederbelebung wandert blaues Licht mit den Sternen um den Wagen.

### Eigene Strecken und Fahrzeuge vorbereiten

Beim Start mit Eigen entstehen neben `eigen.json` die Ordner `eigen/Strecken` und `eigen/Fahrzeuge`. Für andere Varianten gilt der jeweilige Variantenname. Eine kleine Datei wie `eigen/Strecken/hafen.json` mit dem Inhalt `{"name":"Hafen"}` reserviert einen Eintrag im lokalen Katalog. Verwende Kleinbuchstaben, Ziffern und Unterstriche für den Dateinamen und beginne mit einem Buchstaben. Der Katalog liest höchstens 64 KiB pro Datei. Er führt keine Skripte aus.

Die Kataloge sind für den späteren Import vorbereitet. Neue Modelle oder Strecken lassen sich damit noch nicht fahren. Classic liest diese Kataloge nicht. Die sieben importierten Strecken und elf Fahrzeuge behalten ihre bisherigen Nummern. Deutschland entsteht beim Erstellen des Projekts als achte Strecke aus den Skripten in `classic/germany`.

Unter „Einzelspieler“ stehen Meisterschaft, Einzelrennen, Zeitrennen, Verfolgermodus und „Freie Fahrt“. Mit ↑ springst du vom ersten direkt zum letzten Eintrag. In diesem Untermenü führen auch F und am Controller Y zur freien Fahrt. Wähle erst den Wagen und dann die Strecke. Esc führt aus der freien Fahrt zurück zur Streckenauswahl. Unter „Mehrspieler“ → „Split-Screen“ stehen die vier Rennmodi zur Wahl.

**Autobahnland** ist in der freien Fahrt sofort verfügbar. Drücke dort **8** für Deutschland oder öffne im Godot-Editor `levels/germany.tscn` mit F6. Der rund 7,89 km lange Rundkurs hat sieben Sprünge und sechs ausgeschilderte Abkürzungen. Die Baken kündigen den Verzögerungsstreifen zur Raststätte an. Nach der Autobahn geht es am Birkensee entlang in die Stadt. Für LAN-Rennen brauchen alle Teilnehmer dieselbe Protokollversion, ab 0.0.345 ist das Version 8. Die Spiegelklasse spiegelt diesen Kurs auch in der freien Fahrt. Für die reguläre Streckenauswahl schaltet der Gesamtsieg als Amateur Deutschland und Japan frei. In **Eigen** wechselst du bei der Streckenvorschau zwischen Tag und Nacht. Nur in dieser Variante stehen schwarz-weiße Leitpfosten am Straßenrand.

In **Classic** hat die Strecke in jeder Auflösung grobe Fahrbahntexturen, wenige Farbstufen und vereinfachte Gebäude, Bäume und Fahrzeuge. Längere Flächen bilden die Straße und die Hänge. In der Stadt und auf dem Burghof sind die Pflastersteine größer und die Fugen dezenter. Die Piktogramme auf den Schildern bleiben auch in der niedrigsten Detailstufe erhalten. **Eigen** behält auch bei niedriger Auflösung die detailreichen Modelle. Beide Varianten verwenden dieselben Fahrwege, Kollisionen, Sprünge und Hindernisse.

Nur Classic lädt zusätzlich `geometry/germany_classic.res`. Ab 0.0.332 bilden längere Geraden die Kurven. Die erste Bergkehre hat zum Beispiel acht statt 16 Abschnitte. Randsteine, Gehwege und Mauern schließen an den neuen Ecken an. An Abzweigen, Schanzen und engen Stellen bleiben zusätzliche Stützpunkte erhalten. Die sichtbaren Straßenränder weichen an den zusammengefassten Punkten höchstens einen halben Meter vom Fahrweg ab. Ältere Importe erhalten die neuen Formen bei der nächsten Konvertierung.

In beiden Varianten bremsen die Computergegner in gewöhnlichen Kurven seltener. Vor Sprüngen, auf der Auffahrt, auf Nebenstrecken und bei Verkehr passen sie ihr Tempo weiter an. An allen sieben Schanzen reichen die seitlichen Kollisionsflächen von rund 27 m vor dem Absprung bis 90 m hinter die Landestelle, beim Talsprung bis 144 m dahinter. Für den erweiterten Sprungschutz und die geänderten Classic-Straßenränder müssen ältere Importe mit Version 0.0.331 oder neuer konvertiert werden.

Ab 0.0.345 führt der Ortsausgang von Breitungen in einem 150 m langen Halbkreis zur A 38. Die Markierungen verengen sich von 9,5 m auf 4,9 m. Die letzten 60 m des 250 m langen Beschleunigungsstreifens laufen nach links aus. Die Einfahrt orientiert sich am [Typ E 1](https://bast.opus.hbz-nrw.de/files/3083/V390%2BBA%2BGesamtversion.pdf#page=14) und an den [Planungsmaßen für die A 7 bei Wasserbreite](https://www.strassenbau.niedersachsen.de/download/90130/Erlaeuterungsbericht.pdf#page=19). Die Breiten und der Kurvenradius sind auf die Rennfahrzeuge abgestimmt. Ältere Importe brauchen für die neue Straßenführung eine erneute Konvertierung.

Auf der A 38 gibt es drei Fahrspuren und einen Standstreifen je Richtung. Mit eingeschalteten Hindernissen fahren Kombis mit rund 90 km/h auf der Mittelspur und Lkw mit etwa 68 km/h rechts. Sie biegen vor der Baustelle zur Raststätte ab. Die Hupen der Pkw und Lkw sind seit 0.0.331 um rund 2,4 dB lauter. Der Gegenverkehr bleibt auch ohne Hindernisse sichtbar. Blitzer und vier Smiley-Schilder weisen auf die Baustelle hin.

Auf der Überholspur fährt WILDI mit Lichthupe bis auf rund zwei Meter an deinen Wagen heran und hält dann dein Tempo. Bei freier Fahrt hält er bis zur Abzweigung Vollgas. Erst auf den letzten 72 Metern zieht er quer in die Ausfahrt. Auch dort überholt er langsamere Fahrzeuge, solange links Platz ist.

Vier Linienbusse fahren durch das Dorf und über die Autobahn zur Raststätte. Der Fahrplan sieht etwa alle 45 Sekunden einen Bus vor und berücksichtigt die fünf Sekunden Halt. Nach einem Stau passen die Busse ihr Tempo an, um den Abstand wiederherzustellen. Bereits konvertierte Strecken erhalten den vierten Bus beim Laden.

**Abkürzung an der Raststätte** – Halte dich am blauen Schild „Raststätte“ rechts. Folge der Fahrbahn zwischen Parkplatz und Zapfsäulen. Hinter dem Rasthof führen zwei Kurven zurück auf die Straße nach Stolberg. Bleibst du auf der Autobahn, fährst du durch die Baustelle und über die Brücke. Unter den beiden Autobahnquerungen senkt sich die Kamera automatisch. In der Spiegelklasse liegen die Ausfahrten auf der anderen Seite.

Nach der Altstadt von Stolberg fährst du über die offene Salzbrücke am Salzstadel vorbei. Am Wasserfall geht es über die Waldkehren zum Schlossberg. Hinter dem Burghof führt die Talabfahrt am Felshang hinunter zum Sprung. Ein ICE fährt ein Stück neben der Strecke. Nach dem offenen Werksgelände führt die Landstraße durch die Kurven von Breitungen. Hinter dem Dorf führt eine enge Kehre auf den 250 Meter langen Beschleunigungsstreifen der A 38. Bis zur Ziellinie bleiben ab der Einmündung 342 Meter. Computergegner weichen dem Verkehr aus und können über die Raststätte, den Backhof, die Viehtrift und die Holzrutsche abkürzen.

An der Salzbrücke siehst du die Segelboote auf dem See. In den Bergen setzt Regen ein. Auf dem Anstieg kosten Schlamm und nasser Asphalt Haftung. Der Regen geht zum verschneiten Burghof hin in Schneefall über. In der Eigen-Variante sammelt sich Schnee auf jedem Wagen einzeln. Nitro bläst ihn vom Dach, auf der Talabfahrt taut er ab. Die Zufahrten der Parkplätze gehören zur Kulisse.

Ab 0.0.293 hat die Burgabfahrt ein flacheres Höhenprofil. Zeitfahrgeister speichern die absolute Höhe des Wagens. Deshalb gibt es für diese Fassung eigene Rekordtafeln und Zeitfahrgeister. Alte Aufzeichnungen und Zeiten bleiben getrennt im Profil erhalten.

Im Eigenmodus lädt das Spiel schon im Hauptmenü Daten für die erste Meisterschaftsstrecke, wenn du den Einzelspieler markiert lässt. In der Fahrzeugauswahl wird die voraussichtliche Strecke nach kurzer Verweildauer vorgeladen. In der Streckenauswahl hat der markierte Kurs Vorrang. In der Meisterschaft beginnt das Vorladen des Folgekurses nach deiner Zielankunft auf einem der ersten drei Plätze. Im Duell müssen beide im Ziel sein und einer von euch unter den ersten drei liegen. Beide Ansichten können identische Karosserien und Räder gemeinsam nutzen. Beleuchtung und Fahrphysik bleiben je Ansicht getrennt.

Ein neuer lokaler Import erzeugt die geänderte Deutschlandstrecke, die HD-Instrumente und die vorberechneten Kurven der sieben älteren Strecken für beide Fahrtrichtungen. Nach Änderungen an deren Geometrie kann man im konvertierten Projekt mit `godot4.8 --headless --script classic/bake_roads.gd` nur die Kurven und Kollisionen aktualisieren. Bei fehlenden oder unpassenden Daten berechnet das Spiel sie beim Start.

Gülletraktor, Heuwender, Fallgitter und Holzgreifer können dich über die Bande schieben. Neben der Fahrbahn explodiert der Wagen und wird zurückgesetzt. Steinschlag drückt das Fahrzeug bei einem direkten Dachtreffer platt. Auf nassen Bohlen am Salzstadel verlierst du kurz Tempo. Ein Treffer des Holzladers löst eine Explosion aus. Trifft dich ein Roboterarm, gerätst du sofort ins Schleudern und drehst dich um 180°. Je schneller du fährst, desto weiter rutschst du. Die [Hindernisliste](../../docs/Bratwurst-Blitz-Hindernisse.md) enthält alle Zuordnungen für Spieler und KI.

Unter „Mehrspieler“ → „Netzwerkspiel“ fahren zwei Personen und vier Computergegner ein Einzelrennen. Verwendet dieselbe Klassikversion und dieselben Variantenregeln auf beiden Rechnern im selben vertrauenswürdigen lokalen Netz.

1. Wähle auf dem ersten Rechner „Spiel hosten“. Mit ← und → wählst du die lokale IPv4-Adresse. Bestätige mit Enter und wähle Wagen und Strecke. Stufe, Runden und Hindernisse stammen aus den Optionen dieses Rechners.
2. Wähle auf dem zweiten Rechner „Beitreten“, tippe die angezeigte Adresse ein und bestätige mit Enter. Wähle deinen Wagen. 127.0.0.1 ist nur für zwei Spielinstanzen am selben Rechner geeignet.
3. Sobald beide Kürzel und Wagen erscheinen, startet der Gastgeber mit Enter. Jeder steuert mit seiner eigenen Belegung für Spieler 1. Esc beendet die Verbindung für beide. Die lokalen Rekorde bleiben unverändert.

Der Gastgeber wartet auf der gewählten Adresse auf TCP-Port 34142. Beim Laden wartet jeder Rechner bis zu zwei Minuten auf das Startbild des anderen. Im Rennen endet die Verbindung nach zehn Sekunden ohne Nachricht. Das Spiel verwendet keine Anmeldung und keine Verschlüsselung. Es verbindet sich nur mit der Godot-Fassung.

Mit ← und → wechselst du den Wagen. Enter bestätigt ihn. Im Duell wählt danach Spieler 2. Mit ↑ und ↓ blätterst du durch die Strecken. Die Meisterschaft beginnt je nach Klasse in Kanada, Brasilien, Österreich oder auf dem gespiegelten Kurs in Island. Unter „Optionen“ → „Spiel-Optionen“ wählst du die Stufe, den Geist, die Hindernisse und die Rundenzahl. Mit ↑ und ↓ wählst du die Zeile, mit ← und → änderst du den Wert. „Runden“ lässt sich von 1 bis 9 einstellen. Zu Beginn stehen sieben Wagen und fünf Strecken bereit. In der freien Fahrt sind alle elf Wagen und acht Strecken verfügbar.

In Debugversionen steht unter „Spieloptionen“ direkt unter „Variante“ der Schalter „DEBUG“. Er ist anfangs aus. Schalte ihn mit ← oder → ein, um beim Fahren die Begrenzungen zu sehen. Türkis zeigt die anhand des Fahrbahnrasters erkannten Kollisionsflächen, Pink ergänzte Kanten. Offene Absturzkanten bleiben frei. Gelbe Fanglinien erscheinen während des Sprungs an der Kreuzung. Der grüne Umriss zeigt das mit dem Tempo wachsende Prüfrechteck des eigenen Fahrzeugs. Bei Sprüngen kann die Kollisionsprüfung auf der Fahrbahnebene unter dem Fahrzeug erfolgen.

Der gleiche Schalter blendet auf allen acht Kursen die **Ideallinie** ein. Weiße Pfeile zeigen die Fahrtrichtung. **Grün** steht für freie Fahrt, **Gelb** für Kurven und **Rot** für den Bereich, in dem das empfohlene Tempo sinkt. Die Linie richtet sich nach Breite, Radstand, Haftung, Höchstgeschwindigkeit und Klasse des gewählten Wagens. Wenn du eine Abkürzung nimmst, folgt sie dem erkannten Abzweig. Beim Beobachten eines Computergegners gilt dessen Fahrprofil.

Die Farben beschreiben eine freie Runde. Sie bleiben beim Anhalten sichtbar und berücksichtigen weder den aktuellen Tachostand noch bewegliche Hindernisse oder andere Fahrzeuge. Die Linie endet an Sprungkanten und setzt bei der Landung wieder ein.

Die Optionen verwenden die Werte des konvertierten Profils. Mit ← und → änderst du eine Einstellung. In den Spieleroptionen kannst du nach Enter das dreistellige Kürzel mit der Rücktaste löschen und neu eingeben. Unter „Tastaturbelegung“ drückst du Enter und dann die gewünschte Taste. Bei einer Doppelbelegung wählst du eine andere Taste oder brichst mit Esc ab. Beide Spieler können zwischen Automatik und manueller Schaltung wechseln. Die Kalibrierung übernimmt mit Enter die aktuelle Mittelstellung des angeschlossenen Eingabegeräts.

Mit **F** schaltest du in der freien Fahrt, im Einzelrennen und im LAN die Bildrate oben rechts ein und aus. Die Taste änderst du unter „Optionen“ → „Spieler 1 Optionen“ → „Tastaturbelegung“ → „FPS-Anzeige“. Im lokalen Splitscreen gibt Spieler 2 mit F Gas. Für die gemeinsame Anzeige ist dort **F10** voreingestellt. Du kannst diese Taste unter „Spieler 2 Optionen“ → „Tastaturbelegung“ → „FPS Duell“ ändern.

Die gewählte Auflösung bestimmt auch den Bildausschnitt. Bei 320 × 200 siehst du mehr Umgebung, bei 800 × 600 wirkt der Wagen etwas größer. Die höheren Auflösungen 1280 × 720, 1600 × 900, 1920 × 1080 und 2560 × 1440 verwenden den Bildausschnitt von 800 × 600. Nach 2560 × 1440 folgt „Monitor“. Dort siehst du die aktuelle Auflösung des Bildschirms, auf dem das Spiel läuft. Diese Wahl wird auch nach dem Neustart an den Monitor angepasst. Die Einstellung bestimmt die interne Auflösung des Menüs mit der Fahrzeugvorschau und der 3D-Ansicht im Rennen. Die Fenstergröße bleibt gleich. Die alten Menügrafiken behalten ihre ursprüngliche Detailstufe. Die Menü- und HUD-Schrift bleibt gleich groß. Wähle bei „Bildgröße“ den Wert „Vollbild“ für die volle Auflösung. Kleinere Stufen reduzieren die Rechenlast. Godot kann pro Achse höchstens doppelt so viele Pixel wie die Ausgabe berechnen. Für 2560 × 1440 brauchst du daher mindestens 1280 × 720 im Fenster.

In Kanada hellt ein Blitzeinschlag die Einzelansicht kurz stark auf. Mit `godot --path build/Klassik-Godot -- --ohne-blitzlicht` startest du vom Projektordner aus ohne diesen Helligkeitswechsel. Der Blitz selbst, die Regenstimmung, der Donner und der Salto bei einem Treffer bleiben erhalten.

Bei einer eigenen Explosion bewegt sich die Kamera für gut eine halbe Sekunde auf und ab. Mit `--ohne-kamerawackeln` lässt sich diese Bewegung ausschalten. Beide Optionen lassen sich nach `--` kombinieren.

„Rauch“ schaltet auch den Qualm der Streckenfahrzeuge und den aufgewirbelten Schnee der Lawine um. Nebel, Geysirdampf und der Staub am Fuß des Wirbelsturms bleiben sichtbar. Die Grafikoption beeinflusst die Fahrzeugkontakte nicht.

„Mip-Mapping“ reduziert das Flimmern entfernter Streckentexturen. „Persp. Korr.“ korrigiert die Texturen auf schrägen Flächen. „Reifenspuren“ steuert sichtbare Gummispuren und „Rauch“ unter anderem die Staubwolken beim Landen und den Qualm beim Nitrostart. Die Optionen gelten ab dem nächsten Laden der Strecke.

In den Soundoptionen schaltest du die Musik ein und aus. „Normal“ spielt die Titel der Reihe nach, „Zufällig“ mischt sie. Eine Titelnummer wiederholt dieses Stück. Musik und Effekte haben getrennte Lautstärkeregler von 0 bis 10. Die Musik startet standardmäßig auf Stufe 5. Stufe 0 lässt den laufenden Titel stumm weiterspielen. Die Musik läuft auch im Splitscreen nur einmal.

Lege `Track02.mp3` bis `Track07.mp3` einmalig in den gemeinsamen Musikordner. Unter Windows ist das `%LOCALAPPDATA%\Programs\Vollquer Classic\Music`, unter Linux normalerweise `~/.local/share/Vollquer Classic/Music`. Starte das Spiel nach dem Kopieren neu. Für jeden Titel prüft das Spiel zuerst den gemeinsamen Ordner, dann `Music` neben `project.godot` oder beim Export neben der ausführbaren Datei. Ohne MP3s läuft das Spiel mit den übrigen Geräuschen weiter.

Das Zurücksetzen der Einstellungen erhält die freigeschalteten Klassen und Rekorde. „Geisterwagen-Reset“ entfernt die lokalen Zeitfahrgeister und die zugehörigen Trainingsbestzeiten nach Bestätigung.

Im Rennen prüft das Spiel etwa alle fünf Sekunden deine Platzierung. Für jeden Wagen vor dir bekommst du beim Gasgeben etwas mehr Antriebskraft. Der Wert bleibt bis zur nächsten Prüfung erhalten. Zeitrennen und freie Fahrt bleiben davon ausgenommen.

Im Verfolgermodus zeigt die Leiste links den Fortschritt aller aktiven Wagen. Wenn alle außer einem die nächste Runde erreicht haben, explodiert der zurückgebliebene Wagen und scheidet aus. Dein Platz steht unten links. Nach dem eigenen Ausscheiden folgt die Kamera dem letzten aktiven Verfolger. Die Platzierungen füllen sich von unten. J startet das Rennen neu, N führt zurück zur Auswahl.

Unter „Rekorde“ wählst du mit ↑ und ↓ zwischen Strecke und Zeit. Mit ← und → wechselst du den Kurs oder schaltest zwischen Gesamtzeit und Rundenzeit um. Esc führt zurück. Jede Liste zeigt fünf Plätze. Das Spiel übernimmt die Zeiten aus dem lokalen Profil beim Konvertieren. Neue Zeiten speichert es nach drei vollständigen Runden in `user://serie.cfg`. Ausscheidungsrennen und andere Rundenzahlen bleiben außerhalb der Rekordtafeln. Deine Zeitfahrgeister bleiben getrennt gespeichert.

**Zeitrennen** zeichnet im Einzelspiel bis zum Ziel alle Runden zusammen auf. Eine bessere Gesamtzeit ersetzt den bisherigen Geist. Auf den sieben importierten Kursen liegt die Grenze bei fünf Minuten, auf der längeren Deutschlandstrecke bei 100 Minuten. Der Geist fährt mit dem damaligen Wagen, auch wenn du jetzt ein anderes Modell wählst. Ist „Geist“ ausgeschaltet, bleibt die gespeicherte Vergleichszeit erhalten. Im Splitscreen fährt kein Geist mit.

Nach dem Ziel zeigt die Tabelle deine Gesamtzeit und bei aktivem Geist seine bisherige Zeit mit dem gespeicherten Kürzel. Bei Gleichstand steht der Geist oben. Ist er noch unterwegs, erscheint seine Zeile später. Drücke **J** für eine weitere Fahrt oder **N** für das Menü.

Unter `user://Ghosts/` liegen die Geister für drei Runden. Die bisherigen sieben Strecken verwenden weiterhin das GST-Format. Autobahnland speichert ab 0.0.345 Zeitfahrten in `HARZRAMPE.VQG`. Geister und Bestzeiten für den alten Streckenverlauf bleiben separat erhalten. Die normale und die gespiegelte Strecke teilen sich wie bisher einen Geist. Unter Linux findest du sie im Godot-Benutzerdatenordner von „Vollquer Klassik“. Für Kanada heißt die Datei `MOOSEJAW.GST`. Kopiere eine passende Datei vor dem Start des Zeitrennens in diesen Ordner. Der Spielordner von Bleifuss Fun bleibt unverändert. Andere Rundenzahlen verwenden eigene Unterordner, etwa `Ghosts/1/`. Ältere Godot-Aufnahmen einzelner Runden bleiben in `serie.cfg` erhalten und werden beim nächsten „Geisterwagen-Reset“ mit gelöscht.

**Pause im Einzelspiel und im Splitscreen** öffnest und schließt du mit Esc oder P. Mit ↑ und ↓ wählst du einen Eintrag, mit Enter bestätigst du ihn. R öffnet die Rückfrage für den Neustart, 8 die für das Beenden. J bestätigt, N oder Esc kehrt zur Pause zurück. Am Controller verwendest du das Steuerkreuz, A und B. Die Anzeige „CD-Titel“ wechselt mit ← und → zwischen „Zufällig“ und „Normal“. Die Auswahl gilt sofort und bleibt nach einem Neustart erhalten.

Unter „Lap Time“ stehen bis zu drei Rundenzeiten. Nach dem Zieleinlauf lenken die Fahrzeuge automatisch weiter und bremsen bis zum Stillstand. Ein Kranz zeigt die ersten drei Plätze an. Im Einzelrennen und in der Meisterschaft schwingt die Kamera kurz nach und bleibt vor der Ziellinie stehen. Sobald dein Wagen steht, folgt sie dem bestplatzierten Wagen, der noch unterwegs ist. Im Duell wartet die gemeinsame Ansicht, bis beide Wagen stehen. Der goldene Ring auf der Karte markiert ihn. Auch bei einem Überholmanöver bleibt die Kamera bei diesem Wagen und wechselt erst zwei Sekunden nach seiner Zieldurchfahrt weiter. Jede Zielzeit erscheint erst nach der Zieldurchfahrt. Sind alle im Ziel, wechselt die Kamera zur ersten festen Streckenansicht. Im Einzelrennen startet J dieselbe Strecke erneut. N oder Enter führt zurück zur Auswahl.

**Nach dem Rennen** wechselst du mit **Tab** zwischen den drei festen Originalansichten der Strecke. Solange noch ein Gegner unterwegs ist, folgt ihm die vierte Ansicht. Mit **^** (Taste links neben der 1) blendest du die Ergebnistabelle aus und wieder ein. Die Minimap bleibt sichtbar. Im Splitscreen gelten die Tasten für die gemeinsame Zielansicht, im Netzwerk für deinen eigenen Bildschirm.

In der Meisterschaft wechselt Enter von den Zielzeiten zu den Streckenpunkten. Drückst du Enter, solange noch Fahrer unterwegs sind, zählt für die Punkte die aktuelle Reihenfolge. Die Plätze eins bis sechs bringen 10, 7, 5, 3, 2 und 1 Punkt. Unter den ersten drei kommst du weiter. Enter zeigt dann die Gesamtpunkte und startet beim nächsten Tastendruck den folgenden Kurs. Dort startet der Sieger hinten und der Letzte vorn.

Ab Platz vier verfallen die Punkte aus diesem Versuch. Mit ↑ und ↓ oder dem Steuerkreuz wählst du „Nochmal“ oder „Beenden“. Enter oder A bestätigt die Auswahl. Jeder Reifen neben „Nochmal“ steht für einen der drei zusätzlichen Versuche der Serie. Auch ein bestätigter Neustart im Pausenmenü kostet einen davon. Ohne Reserve ist „Neustart“ dort gesperrt. Ohne übrigen Versuch erscheint bei einer weiteren verpassten Qualifikation „Game Over“. Mit Enter kommst du zurück ins Hauptmenü.

Einsteiger fahren fünf Kurse, Amateure sechs, Profis und die Spiegelklasse acht. Beide langen Meisterschaften enden mit Autobahnland. Bestätige nach dem letzten Rennen den Gesamtstand mit Enter. Während der Siegerehrung fährt dein Wagen automatisch weiter. Die ersten drei Plätze bekommen Gold, Silber und Bronze. Bei einem Gesamtsieg ist im Menü die nächste Klasse freigeschaltet und ausgewählt. Enter beendet die Siegerehrung.

Halte zum Bremsen die Pfeiltaste nach unten oder S. In einer Kurve rutscht der Wagen bei blockierten Rädern in seiner bisherigen Bewegungsrichtung weiter und kann sich dabei drehen. Lässt du die Bremse los, greift die Lenkung wieder. Hältst du die Taste bis zum Stillstand gedrückt, fährt der Wagen anschließend rückwärts.

Im lokalen Duell fährt Spieler 1 rechts und Spieler 2 links. Beide haben eigene Instrumente und eine Minimap. Im Zeitrennen fahrt ihr zu zweit. Euer Einzelspieler-Geist bleibt erhalten. In den anderen Modi starten vier KI-Fahrer mit euch. Im Verfolgermodus zeigen die kleinen Wagen am linken Rand den Fortschritt innerhalb der Runde. Sobald nur noch ein Wagen die Runde beenden muss, scheidet er aus.

Wer zuerst ins Ziel fährt oder ausscheidet, sieht seinen Platz, während der andere weiterspielt. Danach wechselt das Spiel zur gemeinsamen Ansicht mit einer Minimap und einer Ergebnistafel. Mit J wiederholt ihr das Rennen, mit N kehrt ihr ins Hauptmenü zurück.

In der gemeinsamen Meisterschaft genügt es, wenn einer von euch die ersten drei Plätze erreicht. Mit Enter geht es durch die Wertungen zur nächsten Strecke. Die drei zusätzlichen Versuche gelten für beide zusammen. In der Pause öffnet R die Rückfrage zum Neustart und 8 die zum Verlassen der Serie. Erst mit J oder der A-Taste am Controller bestätigt ihr die Auswahl. Die letzte Gesamtwertung führt zurück ins Hauptmenü. Die Freischaltung weiterer Klassen erfolgt im Einzelspieler.

Im Duell gelten die Tastaturbelegungen beider Spieler. In der Standardbelegung fährt Spieler 1 mit den Pfeiltasten und zündet den Turbo mit der rechten Umschalttaste. Spieler 2 lenkt mit C und B, gibt mit F Gas, bremst mit V und zündet den Turbo mit Z. Die Handbremsen liegen auf Leertaste und Enter, das Zurücksetzen auf R und K. Esc pausiert beide Ansichten. Beide Ansichten teilen Zeit, Fahrzeugpositionen, Bremsspuren, Turbosterne, Explosionen und Blitze. Auch angestoßene Hütchen und Steine bewegen sich für beide Fahrer gleich.

Beim Zugtreffer fliegen 15 Splitter vom Aufprallort weg. Die Splitter hinterlassen kleine Feuerbälle. Aus dem Zentrum steigt Rauch auf. Die Farben an den Rändern hängen von der jeweiligen Strecke und dem Hintergrund ab. Im Wasser entsteht eine Fontäne.

In Classic und Eigen siehst du nach dem Laden die unbeleuchtete Startampel und einen kleinen Ausschnitt des Startfelds. Erst wenn dieses Bild angezeigt wurde, öffnet sich die Kreisblende und die volle Ampelzeit beginnt. Im Duell öffnet sich in jeder Bildschirmhälfte ein eigener Kreis. Im LAN wartet der Gastgeber auch auf das erste Ampelbild des Gastes. Vor Grün setzen die Wagen mit angezogener Bremse auf der Fahrbahn auf. Das Gefälle und Kontakte mit der Leitplanke können sie dabei leicht versetzen. In den letzten 30 Ampelschritten bereiten die Gegner ihre Fahrbefehle vor. Bei Grün erhalten alle gleichzeitig Antrieb und können Nitro zünden. Dann beginnt die Rennzeit.

Während der Startampel fahren Zug und andere bewegliche Streckenteile an. Bei Grün bleiben sie kurz stehen, bis die Rennuhr ihren Vorsprung eingeholt hat. Beim Zug genügt die Berührung mit der Fahrzeugkante. Der Schatten unter dem Zug löst keinen Treffer aus. Auf Island laufen die fünf Geysire unabhängig davon weiter. Der aufsteigende Rauch ist auch noch zu sehen, wenn der Geysir schon wieder ungefährlich ist.

Beim Bremsen und Driften zeichnen die Hinterräder Spuren auf die Fahrbahn. In Kanada schlägt der Blitz im Gewitterabschnitt ohne gelben Warnkreis ein. Blitze und aktive Geysire lösen einen Salto aus. Trifft der Wagen beim Sprung über den Vulkan eine der beiden Steinkugeln, explodiert er und wird auf der Strecke abgesetzt. Der Wagen nimmt beim Abheben seine Geschwindigkeit mit und kann im Flug andere Fahrzeuge und Leitplanken treffen. Der Wirbelsturm in den USA hebt den Wagen an und dreht ihn. Unter Hindernisse lassen sich diese Gefahren abschalten.

Bei einem verfehlten Sprung zählt der Abschnitt der Absprungrampe. Bei einem Sturz ins Wasser spritzt Gischt auf. Am Felsen kann der Wagen explodieren. In beiden Fällen bewegt sich die Kamera zum Rückkehrpunkt. Der Wagen fällt dort mit blauen Sternen auf die Fahrbahn. Ist der Platz in der Luft besetzt, wartet der nächste Fahrer.

### Ladefortschritt vor dem Start

Beim ersten Bild nach dem Spielstart bereitet Godot gemeinsame Effekte für Reifenspuren, Bremslichter, Funken und Feuer vor. Die sieben importierten Classic-Strecken nutzen ein gemeinsames Grafikprogramm. Autobahnland benötigt in Classic seine eigene Variante. Eigen bereitet zusätzlich räumlichen Rauch vor. Streckenspezifische Programme bleiben nach dem ersten Einsatz bis zum Spielende verfügbar, ohne die zugehörigen Szenen im Speicher zu halten.

Das funktioniert auch mit **deaktiviertem Intro**. In Eigen lädt das Spiel bei hoher Auflösung während des Intros oder direkt im Menü bis zu 13 gemeinsame Texturen für Fahrzeuge, Instrumente und Effekte. Die Warteschlange bearbeitet jeweils eine Datei. Wenn ein Bild mehr als 18 ms braucht, pausieren neue Aufträge. Bei knappem Arbeitsspeicher gibt das Spiel die vorgeladenen Daten frei. Du kannst jederzeit starten.

Classic zeigt beim Laden die runde Pixelkarte und den Streckennamen auf dunklem Grund. Eigen zeigt zusätzlich das Streckenbild im Hintergrund. Der goldene Balken berücksichtigt zunächst die Szene, die Landschaft, die Beleuchtung und das Startfeld. **Grafik** bei 75 % steht für das erste 3D-Bild. **Effekte** bei 92 % erscheint nur bei zusätzlichen Effekten. Bei 100 % ist die Vorbereitung abgeschlossen. Die Prozentwerte gewichten Arbeitsschritte. Beim ersten Einsatz eines Grafikprogramms kann der Treiber mehrere Sekunden brauchen, ohne Zwischenstände zu melden. Das gilt auch nach Änderungen am Programm oder am Grafiktreiber.

Eigen bereitet je Strecke nur die eingestellte Tageszeit vor. Beim ersten Wechsel zwischen Tag und Nacht kann der Grafiktreiber daher noch einmal Zeit brauchen. Für einzelne Rennen empfiehlt sich der normale Spielstart. Wer die Grafik aller Kurse vor einer Meisterschaft vorbereiten will, kann das aufbereitete Spiel einmal im **Eigenmodus** mit folgendem Befehl starten.

```sh
godot4.8 --path . -- --grafik-vorladen
```

Der Balken zählt dann vor dem Intro oder Hauptmenü die bereits vorbereiteten Streckenprogramme. Mit **Esc** kannst du nach dem laufenden Programm zum normalen Spielstart wechseln. Die Streckenszenen bleiben dabei auf der Festplatte. Beim späteren Laden fallen noch der Aufbau der Strecke und einzelne Effekte an. Der Grafiktreiber kann die vorbereiteten Programme auch bei späteren Spielstarts wiederverwenden.

Im Duell und im LAN entfällt je eine Hälfte des Balkens auf die beiden lokal aufgebauten Ansichten. Der folgende Grafiktest lädt im aufbereiteten Spiel alle acht Strecken in beiden Varianten und startet anschließend ein Duell. Optional speichert er mit `-- /tmp/ladebilder` pro Start ein Bild.

```sh
godot4.8 --path . --disable-vsync --audio-driver Dummy --resolution 1280x720 --script res://tests/loading_screen.gd
```

Diese Tests prüfen die gemeinsame Warteschlange und messen den ersten und zweiten Rennstart sowie die Rückkehr nach einem Streckenwechsel. Ohne `--classic` misst der zweite Befehl Eigen.

```sh
godot4.8 --headless --path . --script res://tests/course_cache.gd
godot4.8 --path . --disable-vsync --audio-driver Dummy --script res://tests/course_loading.gd -- --classic 7 7 0 7
godot4.8 --path . --disable-vsync --audio-driver Dummy --script res://tests/course_loading.gd -- --grafik-vorladen --cup-all
```

### Bildzeiten im Eigenmodus prüfen

Im Ordner der lokal aufbereiteten Spielversion startet dieser Befehl eine automatische Fahrt mit fünf Gegnern auf der Schneestrecke bei Nacht.

```sh
godot4.8 --path . --disable-vsync --audio-driver Dummy --resolution 1280x720 --script res://tests/frame_times.gd -- 4 nacht 16
```

Für die erste Anfahrt auf die Lawine starte eine längere Fahrt mit den Hindernissen der Profi-Meisterschaft. Der Test meldet die längste Bildzeit bei sichtbaren Schneebrocken zusätzlich zum Maximum der gesamten Fahrt.

```sh
godot4.8 --path . --disable-vsync --audio-driver Dummy --resolution 1280x720 --script res://tests/frame_times.gd -- 4 tag 70 eigen --cup
```

Die ersten drei Argumente nach `--` wählen Strecke (0–7), Tageszeit (`tag` oder `nacht`) und Fahrdauer in Sekunden. Danach kannst du `classic` oder `eigen` angeben. Mit `--cup` startet die gewählte Meisterschaftsrunde direkt mit der regulären Startaufstellung. Ohne Argumente fährt der Test in Eigen alle acht Strecken bei Tag und Nacht. Er nutzt ein eigenes Profil und misst ab dem Startsignal. Auf der Schneestrecke fährt er standardmäßig 16 Sekunden bis in den Schneefall, auf den anderen Strecken jeweils sechs Sekunden. Der erste Ladevorgang kann etwas länger dauern, weil Godot die Grafikeffekte vorab zeichnet.

P95 und P99 geben die Zeit an, die 95 bzw. 99 Prozent der Bilder höchstens benötigen. Der Test meldet außerdem den Rennzeitpunkt des langsamsten Bildes und die höchste Anzahl an Zeichenaufrufen pro Bild. Die letzten beiden Spalten zählen Bilder über dem Zeitbudget von 60 und 30 FPS. Für einen Vergleich dieselbe Grafikhardware, Fenstergröße und Godot-Version verwenden und andere Tests vorher beenden.

Für eine Messung über ganz Autobahnland setzt der folgende Test die Verfolgerkamera in der freien Fahrt entlang der Hauptstrecke und aller sechs Abkürzungen um. Er nutzt die Straßengeometrie der lokal aufbereiteten Spielversion. Ersetze `tag` durch `nacht` oder ergänze `spiegel`, um die Ansicht zu wechseln.

```sh
godot4.8 --path . --disable-vsync --fixed-fps 120 --audio-driver Dummy --resolution 1280x720 --script res://tests/germany_profile.gd -- tag
```

Nach jeweils rund 24 Metern Fahrweg lässt der Test zwei Bilder für die neue Kameraeinstellung verstreichen und misst dann sechs Bilder. `--fixed-fps` vereinheitlicht den Zeitschritt der Simulation. Die Bildzeiten stammen von der realen Uhr. Jede Zeile mit `P` zeigt den Abzweig (0 für die Hauptstrecke), die interne Streckenposition, Median und Maximum in Millisekunden sowie Zeichenaufrufe und Primitive des letzten Bilds. Für die Belastung durch fünf Gegner nutze zusätzlich `frame_times.gd -- 7 nacht 15 eigen` ohne `--fixed-fps`.

## Spiel anpassen

- In `classic/rules.tres` bestimmt `Surface Grip` die Haftung der zehn Beläge. Beim Wechsel zwischen zwei Belägen zählt der Mittelwert an den vier Fahrzeugecken. Bei Felskontakt gilt der letzte vollständige Wert weiter. Für den Spieler zählt zusätzlich der Haftwert der Fahrzeugvorlage. Bei den Gegnern enthält `Rival Grip` zuerst den gemeinsamen Faktor für den Antrieb, dann vier Gruppen mit je elf Faktoren für die Seitenführung. Die Gruppen folgen den vier Klassen, die Wagen innerhalb jeder Gruppe der Reihenfolge von `Car Scenes`.
- In Kanada führt die erste ansteigende Schanze über eine querende Straße. Zünde mit dem Schulbus auf „Anfänger“ den Turbo schon vor der Holzrampe. Landest du auf der Straße darunter, explodiert der Bus und wird hinter der Schanze auf dem oberen Weg abgesetzt. Auf der unteren Route kannst du die Kreuzung normal durchfahren.
- Bei einem Sprung über eine untere Straße prüft das Spiel die Fahrbahnhöhe an vier Ecken der Karosserie. Liegt die Front bereits über der Böschung, können die hinteren Messpunkte noch die Straße erfassen. Die Höhen und Flächenkennungen dafür kommen aus dem Fahrbahnraster.
- Für die Reifenhaftung und bei Sprüngen liest das Spiel die Beläge und Fahrbahnhöhen aus den Dateien mit der Endung `_surface.res` unter `geometry`. Wenn du Fahrbahnen oder Rampen in Godot verschiebst, schalte am Wurzelknoten der betroffenen Streckenszene `Use Surface Grid` aus. Dann gelten die Kollisionsflächen der bearbeiteten Szene. Bei einer erneuten Konvertierung entsteht das Raster aus den lokalen Streckendaten neu.

- Die Drehzahl steigt schon vor Grün, wenn du Gas gibst. Die Instrumente Idle und Revs in jeder Fahrzeugszene enthalten die beiden Motorschleifen. Engine Curve übernimmt die vier Blöcke mit je 200 Einträgen aus ENGINE.INF. Jeweils Tonhöhe und Lautstärke für Idle, danach Tonhöhe und Lautstärke für Revs. Zulässig sind Werte von 0 bis 100. Die Drehzahl hängt vom dritten Geschwindigkeitswert des jeweiligen Gangs ab. Der Drehzahlmesser läuft dem Motorwert etwas nach.
- In assets/tyres.res liegen unter Samples zuerst die beiden Rollgeräusche für Asphalt und Schotter, anschließend die fünf Rutschgeräusche. Rolling Hz und Skid Hz bestimmen die Grundfrequenz je Belag. Skid Volume regelt die Lautstärke von 0 bis 65536. Das linke Hinterrad bestimmt den Belag. Die zusätzlichen Dateien `assets/roll_*.wav` enthalten eigene Schleifen für Schlamm, Sand, Schnee, Gras, Wasser und Eis. Die Pegel stehen in `race/arcade_fx.gd` unter `ROAD_LEVELS`. Die Grundwerte aus der Windows-Tabelle bleiben in der Ressource erhalten. Für die ergänzten Rutschgeräusche wählt `_skid` eigene Lautstärken. Durchdrehende Räder können schon beim Anfahren Spuren hinterlassen.
- Das Startfeld im Rennen richtet sich nach dem letzten Fahrbahnabschnitt vor der Ziellinie. Seine Fahrbahndreiecke bestimmen die Mitte, der letzte Winkel der Hauptstrecke in Recovery Angles die Ausrichtung. In tracks/field.gd ändern GRID_BACK, ROW_SPACE und SIDE den Abstand zur Abschnittsmitte, den Reihenabstand und den seitlichen Versatz. Der Marker Start gilt für die freie Fahrt.
- Die Startkamera sinkt während der Ampelphase zum Wagen. Rot, Rot-Gelb und Grün verwenden die importierten Ampelbilder und zwei Signaltöne. Die Startdauer unter classic/rules.tres lässt sich mit Countdown Seconds ändern. Die Vorgabe entspricht 200 Schritten bei 36 Hz.
- Camera Codes am Wurzelknoten jeder Streckenszene enthält zuerst die Hauptstrecke und anschließend die Abzweigungen in der Reihenfolge von Recovery und SideRecovery. 0 steht für die normale Kamerahöhe. 1 bis 10 heben den Blickpunkt an, 11 bis 20 senken ihn ab. Der Übergang hängt vom Tempo ab.

- Unter geometry liegen die Ressourcen mit der Endung _layers.res. Ticks Per Frame zählt Schritte zu je 1/36 Sekunde pro Texturbild. In der Karibik ergeben zwei Schritte 18 Bilder pro Sekunde. Die Felder Masks, Conversion und Colors enthalten die Originalindizes, die Farbumrechnung und die Schattierungsfarben. Die Zuordnung zu den Flächen hängt von der Reihenfolge der Dreiecke und beweglichen Objekte ab. Nach einem Umbau dieser Reihenfolge die Strecke neu konvertieren.

- Die Gischt verwendet elf Bilder mit je 64 × 64 Pixeln untereinander in assets/splash.png und den Aufprallton assets/splash.wav. Die Form und die Bildfolge stehen in tracks/splash.gd. Die Gischt erscheint bei Flugkontakt mit der Wasserfläche 131. Der Fahrer, die Gegner und beide Ansichten im Duell sehen denselben Ablauf.

- In classic/rules.tres legt Return Curve mit 201 aufsteigenden oder gleichen Werten von 0 bis 199 den horizontalen Verlauf der Rückkehr fest. Ein leeres Feld verwendet eine geglättete Ersatzkurve. Die Abschnitte und die Ausrichtung sind in der jeweiligen Strecke gespeichert.

- Eine Strecke unter levels oder einen Wagen unter cars öffnen und mit F6 direkt probefahren.
- In classic/main.tscn am Wurzelknoten Open Menu ausschalten, Starting Track und Starting Car wählen und F5 drücken. Damit startet die freie Fahrt direkt.
- In `classic/rules.tres` ändert **Game Title** den Fenstertitel. Der Speicherort für Spielstände bleibt gleich. **Default Laps** legt eine bis neun Runden fest. Eine im Spiel gespeicherte Wahl hat Vorrang. Beim Zurücksetzen der Optionen gilt wieder die Projektvorgabe.
- **Track Names** enthält acht Namen in der Reihenfolge der Streckendateien. In der Kurswahl passen sich Schrift, Rahmen und Klickfläche an. Die Breite jeder Zeile richtet sich nach dem Rand der Minikarte. Sehr lange Namen erscheinen gekürzt mit drei Punkten. Die Originalschrift unterstützt Ä, Ö und Ü. Aus ß wird SS. Die Minikarten bleiben den ursprünglichen Strecken zugeordnet. Im LAN sieht jeder Spieler die Namen seiner lokalen Strecken und Fahrzeuge.
- In classic/rules.tres Countdown, Punkte für sechs Plätze, KI-Tempo und die Beläge bearbeiten. Rival Engine enthält die Turbostärke der Gegner, je acht Zahlen für den niedrigen und hohen Gang sowie je vier Faktoren für Tempo und Haftung der Rennklassen. Die Klassenfaktoren gelten auch für den Spieler. Selected Class und Unlocked Class übernehmen die gewählte und die höchste verfügbare Klasse aus dem Windows-Profil. Der Godot-Spielstand kann weitere Klassen freischalten. Rival Order enthält pro Klasse zehn Modellnummern von 0 bis 9. Die ersten fünf fahren mit, die sechste ersetzt den Spielerwagen. Rival Pull enthält je Klasse elf vorzeichenbehaftete Korrekturen zur Zugkraft in Modellreihenfolge. Masse und Ladetempo stammen für jedes Fahrzeug aus seiner Szene.
- In classic/rules.tres steuert Rival Steering den Lenkeinschlag der Gegner. Der X-Wert legt die Geschwindigkeit in km/h fest, unter der die Lenkung stärker einschlägt. Der Y-Wert dämpft diese Zunahme. Die KI übernimmt den Winkel direkt und lenkt beim Rückwärtsfahren gegen.
- In cars/SchoolBus.tscn am Wurzelknoten Namen, Masse, Haftung, Turbo, Tempo und Beschleunigung ändern. Low Gear, High Gear und Reverse Gear benötigen je vier Stützstellen mit aufsteigenden Geschwindigkeiten ab null. Der zweite Wert ist die Zugkraft. Turbo Charge bestimmt das Ladetempo. Steering Knee Kmh ist das Tempo, unterhalb dessen der Lenkeinschlag zunimmt. Ein größerer Wert für Steering Span Kmh schwächt diese Zunahme ab. Steering Delay bestimmt, wie träge die Lenkung reagiert. Bei losgelassener Taste geht sie schneller zurück. Die horizontalen Radpositionen relativ zu Body legen die Spurbreite und den Radstand fest und beeinflussen den Wendekreis. Im Klassikrennen liegen die Unterkante der Karosserie und alle vier Naben fünf Modelleinheiten über der Fahrbahn. Die Höhe der Radknoten im Editor spielt dafür keine Rolle. In der freien Ansicht mit G hebt Godot das ruhende Modell an, damit die Reifen ganz zu sehen sind. Body und die vier Radknoten behalten ihre Namen. Ihre Geometrie und Materialien lassen sich ersetzen. Für einen anderen Wagen einen Eintrag in Car Scenes in rules.tres austauschen.
- Standardmäßig vergleicht die Automatik aller Modelle die Vorwärtsgänge des Coop (Modell 0). Änderungen am Coop beeinflussen deshalb auch die Schaltpunkte anderer Wagen. Im Sechserfeld kommt die Zugkraft bei einem Spieler für die Modelle 1 bis 5 aus Rival Engine, bei zwei Spielern für die Modelle 2 bis 5. Die Nummern bezeichnen die Position in der Fahrzeugliste ab null.
- Aktiviere **Use Vehicle Gears** am gewünschten Wagen, damit Spieler und KI in jedem Rennen dessen Low Gear und High Gear für Zugkraft und Schaltpunkte verwenden. Die Automatik berücksichtigt dann Rennklasse und Speed Scale.
- Beim Rückwärtsrutschen fordert die Automatik den ersten Gang an. Hältst du die Rückwärtstaste gedrückt und wirst nach vorn geschoben, bremst der Wagen bei vorwärts laufender Hinterachse über 2 m/s auch im Rückwärtsgang.
- **Shift Delay Ticks** stellt unabhängig davon die Wartezeit der Automatik pro Modell ein. Bei 36 Prüfungen pro Sekunde schaltet sie mit dem Standardwert 30 beim 31. aufeinanderfolgenden Schaltwunsch. Bei 0 schaltet sie sofort. Die Handschaltung bleibt unabhängig davon.
- In `levels/japan.tscn` lassen sich die 17 Lichtpunkte unter `Flares` verschieben. Die Marker steuern den Lichtschein. Die Masten gehören zum Gelände.
- In levels/canada.tscn Start für die freie Fahrt und die Marker unter Jumps und Mist verschieben. Jeder der elf Sprünge hat unter Jumps einen Marker an der Kante. Landing gibt die Richtung zur Gegenseite an. Tempo, Kurs und Neigung der Fahrbahn beim Absprung bestimmen, wo der Wagen aufsetzt. Bei Umbauten die Kollisionsflächen an beiden Seiten der Lücke mit anpassen. Die Kennungen für Brücken und Felskontakte im Flug beziehen sich auf die Reihenfolge der Dreiecke in Terrain. Bei Änderungen der Dreiecksreihenfolge die Strecke neu konvertieren. Auf Snake Island kreuzen sich die beiden Flugbahnen. Im Rennen beginnt die erste Reihe etwa 15 Meter vor dem ersten Punkt der RacingLine. Die Gegner nutzen RacingLine und die Nebenwege in Side Route. Die Punkte in Side Route gehören in Fahrtrichtung zur jeweiligen Abzweigung. Die Anzahl der Punkte je Abzweigung beibehalten. In Decisions bilden Abschnitt, Gewicht des Nebenwegs (0 bis 100) und Sperre für den spontanen Seitenwechsel (0 oder 1) jeweils eine Gruppe. Preferences bestimmt die Neigung zum Nebenweg je Fahrzeug. In Speed Zones stehen Paare aus gerader Abschnittsnummer und km/h. Negative Abschnitte bezeichnen den Nebenweg. 500 fordert Vollgas. Storm enthält die zugehörigen Ursprünge für Blitze. Die Reihenfolge muss mit RacingLine übereinstimmen. Nach einer Explosion setzt das Spiel den Wagen zwei Abschnitte weiter ab. Recovery enthält die Hauptroute in der Reihenfolge von RacingLine. SideRecovery enthält die Abzweigungen. Die Reihenfolge beider Pfade beibehalten, damit die Zuordnung zu den Kollisionsdreiecken erhalten bleibt. ResetPoints enthält die Positionen für R und die Rückkehr bei fehlendem Boden. Die Reihenfolge und Anzahl der Rücksetzpunkte sowie der Punkte unter Motion beibehalten, damit die gespeicherten Drehungen passen. Fahrzeuge und Schneeteile mit Motion folgen dem Pfad relativ zum jeweiligen Objekt. Frames Per Second bestimmt das Tempo. Die Vorgabe sind 36 Schritte pro Sekunde. Zum Verschieben des gesamten Wegs den übergeordneten Objektknoten bewegen. Der Winkel eines Wegpunkts gilt beim Erreichen des nächsten Punkts.
- Terrain zeigt die Strecke. Die statischen Körper Surface_* und Guardrail bestimmen die Kollisionen. Geometrie und Kollisionsformen bei Umbauten zusammen anpassen. Texturen, Anzeigen, Menütafeln und Sounds liegen in assets. Die Bilder der Fahrzeugtafeln zeigen die historischen Werte.
- In tracks/contact.gd werden Kontakte zwischen Spielern und Gegnern berechnet. Dafür zählt die um zehn Prozent vergrößerte Karosserie. Bei Verkehr, Wirbelsturm, Felsen, Lawine und Lava zählt in Classic standardmäßig die Wagenmitte. Fünf Schneebrocken vom Typ 357 dienen in Classic nur der Darstellung. Setze in `eigen.json` den Wert `"original_obstacle_centres": false`, damit in Eigen die Außenmaße einschließlich der Räder zählen. Im Godot-Editor steuert `Original Obstacle Centres` in `classic/rules.tres` die Grundregel. Bei bewegten Objekten unter levels schaltet Contact Enabled den Kontakt ein oder aus. Ein Abschalten lässt die Bewegung sichtbar.
- In tracks/competition.gd stehen Wertung und Rennablauf, in tracks/field.gd die Gegner, in tracks/drive.gd die Fahrzeugereignisse und in drive/kiesel.gd die Fahrphysik.

Das Projekt benötigt zur Laufzeit nur Godot. Die Spielregeln sind eine eigene Umsetzung. Die ursprüngliche Windows-Engine, das Archiv und die VQ-Zwischendateien werden nicht geladen. Vor Weitergabe eigene oder entsprechend lizenzierte Grafiken, Modelle und Sounds verwenden. Die Lizenztexte für die Radmodelle liegen unter vendor.
