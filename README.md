# Vollquer – Nachtschicht in Funkenau

Spielentwurf und Arbeitsordner für Codex, Stand 27.12.2026. **Noch kein fertiges Spiel.** Starte das [Rennmenü](game/README.md) mit `godot --path game -- --rennen` oder drücke im Spiel **8**. Mit **Enter** startest du drei Runden **Arcade** gegen sieben Gegner. Tippe **Shift** für Turbo an und ziehe in engen Kurven kurz die **Leertaste** zum Driften. Mit **E** setzt du ein Extra ein. Im Menü wechselt **←** beim Modus zum bisherigen freien Rennen. Die Pfeiltasten ändern auch Wagen, Richtung und Distanz. Die grünen Pfeile lassen dich über Kabeltrommeln springen. Bei der Schrottpresse rechts halten. [Fahrversuche und Aufnahmen](reports/0.0.10/README.md).

**0.0.369 · Fahrbahnteilung in World** – An der B 7 und vergleichbaren Übergängen geht jede Fahrspur in ihre eigene Richtungsfahrbahn über.

**0.0.368 · Freie Gleise in World** – Bäume, Brückenstützen und Masten halten Abstand zu Eisenbahn- und Straßenbahngleisen. Die Prüfung umfasst auch Weichen und parallele Gleise.

**0.0.367 · Freie Durchfahrt in World** – Beim Laden entfallen Brückenstützen auf Fahrbahnen. Ampelmasten halten auch Abstand zu einmündenden Fahrspuren.

**0.0.366 · [Freie Fahrbahnen in World](game/world/README.md#bäume-am-straßenrand)** – Beim Laden prüft World auch einzeln erfasste Bäume gegen die Fahrbahnflächen. Die Abbiegespur am Erfurter Domplatz bleibt frei.

**0.0.365 · [Hausdurchfahrten in World](game/world/README.md#hausdurchfahrten)** – Wo eine Straße ein Haus durchquert, öffnet World das Erdgeschoss entlang der Fahrbahn. Mit **2** startest du auf der Krämerbrücke vor der Durchfahrt unter der Ägidienkirche.

**0.0.364 · [Dynamische Straßentunnel in World](game/world/README.md#straßentunnel)** – Der lokale Kartenserver liefert durchgehende Tunnel mit Portalen, Fahrbahn und Beleuchtung. Am Hochwaldtunnel der A 71 läuft die zusätzliche Spur seitlich aus.

**0.0.363 · [Eisenbahnbrücken in World](game/world/README.md#gleise-haltestellen-und-ampeln)** – Über der Stauffenbergallee am Erfurter Hauptbahnhof teilen sich die Gleise eine durchgehende Platte. Die Schienen behalten ihre Bögen und Weichen und liegen auf einer gemeinsamen Höhe.

**0.0.362 · [Ampeln in World](game/world/README.md#gleise-haltestellen-und-ampeln)** – Ampelmasten stehen auf dem Gehweg oder am Fahrbahnrand und folgen auf Brücken der Höhe des Brückendecks. An der fünfspurigen Trommsdorffstraße steht ein zweites Signal auf dem Mittelstreifen.

**0.0.361 · [Symmetrische Rennfahrzeuge in Eigen](game/classic/README.md)** – Alle elf Karosserien, Radpaare und Leuchten sind an der Fahrzeugmitte ausgerichtet. Der Schulbus hat gerade Heckfenster, eine mittige Tür und zwei gegenläufige Heckwischer. Die Änderungen gelten auch in World mit Eigen-Fahrzeugen.

**0.0.360 · [Gemeinsame Hauptbrücken](game/world/README.md#gemeinsame-hauptbrücken)** – Auf der Steinatalbrücke der A 71 liegen beide Richtungsfahrbahnen und die Rampen auf einer gemeinsamen Platte. Die Fahrspuren folgen dem Bogen der Brücke über alle Kartenabschnitte hinweg.

**0.0.359 · [Durchgehende Brückendecks](game/world/README.md#durchgehende-brückendecks)** – In World gehen Brückenabschnitte mit unterschiedlichen Breiten ineinander über. Auf der Steinatalbrücke der A 71 führt die rechte Spur in die Abfahrt. Die beiden Hauptspuren laufen über die Verzweigung hinweg weiter.

**0.0.358 · [Autobahnauffahrten in World](game/world/README.md#auffahrten-abfahrten-und-verengungen)** – Auf der A 71 vor dem Tunnel Richtung Suhl läuft die Auffahrt seitlich in den Beschleunigungsstreifen. Die beiden Hauptspuren bleiben durchgehend befahrbar.

**0.0.356 · [Querneigung und Unterbau](game/world/README.md#querneigung-und-unterbau)** – In World folgen Straßen am Hang weiter dem Anstieg in Fahrtrichtung. Seitlich entstehen ein Einschnitt und eine aufgeschüttete Böschung. Die Berechnung läuft beim Laden auch für bereits gespeicherte Abschnitte. Zum Testen eignet sich die Crawinkler Straße in Oberhof.

**0.0.355 · [Tunnel in Thüringen](game/world/README.md#straßentunnel)** – Drücke in World **J** für den Jagdbergtunnel oder **K** für den Lobdeburgtunnel. Du startest auf der A 4 vor der Einfahrt. Grüne Pfeile kennzeichnen die Fahrtrichtung. Die Kamera senkt sich vor dem Portal und folgt dir unter dem Berg.

**0.0.354 · [World in Thüringen](game/world/README.md)** – Mit installiertem Landespaket öffnest du über **Einzelspieler → WORLD THÜRINGEN** die Wagenwahl. Drücke **M** und wechsle mit **Bild ↑ / ↓** zwischen Erfurt und den 21 weiteren Startorten. Am Juri-Gagarin-Ring öffnen sich mehrere Abbiegespuren nacheinander, während die beiden Geradeausspuren ihren Verlauf behalten. Ohne Landespaket startet wie bisher World Erfurt.

**0.0.353 · [World mit nachgeladenen OSM-Daten](game/world/README.md#kartenausschnitt-beim-fahren-nachladen)** – Der Kartenimport verbindet Auf- und Abfahrten mit den passenden Spuren und berechnet die Anstiege vor Brücken. Auf der Krämerbrücke stehen beide Häuserreihen auf dem Brückendeck. Am Steinplatz und an der Schillerstraße siehst du die neuen Wartehäuschen. Die Erfurter Karte bleibt offline spielbar.

**0.0.352 · [Fahrbahnbreiten in Erfurt](game/world/README.md#fahrbahnbreiten)** – Auf der Straße der Einheit bleiben vier Meter Fahrbahn über drei Abschnitte erhalten. Wo Breitenangaben fehlen, nutzt der Import passende Nachbarabschnitte oder Richtwerte je Spur. Beim Breitenwechsel folgen Fahrbahnrand und Markierungen gemeinsam dem Übergang.

**0.0.351 · [Abbiegespuren in Erfurt](game/world/README.md#straßen-und-brücken)** – Auf der Greifswalder Straße öffnet sich die Rechtsabbiegespur zur Leipziger Straße über 32 Meter. Die bisherige Fahrspur und die Gegenspur behalten ihren Verlauf. Der Kartenimport vergleicht die Spuren benachbarter Abschnitte und erkennt auch Zufahrten, die sich in mehreren Schritten verbreitern.

**0.0.350 · [Gemeinsame Brücken in Erfurt](game/world/README.md#straßen-und-brücken)** – Auf der Krämpfertorbrücke an der Stauffenbergallee teilen sich beide Fahrtrichtungen, zwei Straßenbahngleise sowie Fuß- und Radweg ein durchgehendes Brückendeck. Die Geländer stehen an den Außenkanten. Der Kartenimport prüft für ganz Erfurt, welche Wege zum selben Bauwerk gehören.

**0.0.349 · [Spuren und Gleise in Erfurt](game/world/README.md)** – Mit **L** startest du auf der Leipziger Straße. Dort öffnet sich die Rechtsabbiegespur zur Greifswalder Straße, während die Geradeausspur ihren Verlauf behält. Mit **3** startest du an den Straßenbahngleisen der Bahnhofstraße, mit **0** vor dem Bahnübergang an der Salinenstraße. Ampeln und Haltestellenschilder helfen bei der Orientierung. Öffne mit **M** die Stadtkarte und mit **B** die Buslinien.

**0.0.348 · [Ganz Erfurt](game/world/README.md)** – Erkunde die Stadt von Stotternheim bis Molsdorf. Die Fahrbahnen laufen an Kreuzungen zusammen, Bordsteine folgen den Straßenrändern und breite Straßen tragen Fahrbahnmarkierungen. Drücke **5** und fahre geradeaus über die Gera. Auf der Stadtkarte **M** kannst du zoomen und einen von neun Startorten anklicken.

**0.0.347 · [Fahrphysik in Erfurt](game/world/README.md)** – Die elf Wagen fahren in Erfurt mit Motor, Getriebe, Lenkung, Federung und Turbo aus der freien Fahrt von Classic und Eigen. Pro Rad zählen der Belag und die Neigung der Straße. Beim Bremsen und Driften siehst du die Reifenspuren. In Eigen kommen unter anderem Bremsleuchten und räumlicher Rauch hinzu.

**0.0.346 · [World Erfurt](game/world/README.md)** – Fahre vom Domplatz durch die Erfurter Altstadt. In Classic und Eigen führt **Einzelspieler → WORLD ERFURT** zur Wagenwahl mit allen elf Fahrzeugen. Die Instrumente entsprechen der aktiven Variante. Im Prüfgelände drückst du **0**. Mit **M** öffnest du die Stadtkarte und mit **1–4** springst du zu den vier Startorten.

**0.0.345 · Auffahrt auf die A 38** – In Autobahnland führt die Straße hinter Breitungen in einem weiten Bogen auf den 250 Meter langen Beschleunigungsstreifen. Die Linienbusse folgen der Markierung und stimmen das Einfädeln mit den Lkw ab. Classic zeichnet den Bogen mit 23 Abschnitten, Eigen mit 52. Die Fahrwege sind identisch.

**0.0.344 · Reifenspuren im Eigenmodus** – Auf Moosejaw Falls, Lost Ruins, Yodel Peaks, Cape Thor und Autobahnland hinterlassen Rennwagen nach Schnee, Matsch oder Schlamm noch 12 bis 15 Meter lang schwächer werdende Reifenabdrücke. Jedes Rad nimmt den Belag einzeln auf. Mit der Option für Reifenspuren lassen sich auch diese Abdrücke abschalten.

**0.0.343 · Weißer Schnee auf Cape Thor** – Im Eigenmodus ist der Schnee auf dem Pass und am Übergang zum Erdweg jetzt neutralweiß. Im Schatten bleibt der kühle Blauton erhalten.

**0.0.342 · WILDI und vier Linienbusse in Autobahnland** – In Classic und Eigen zieht WILDI erst kurz vor der Raststätte von der Überholspur in die Ausfahrt. Bei freier Fahrt hält er bis zur Abzweigung Vollgas und überholt auch in der Ausfahrt. Vier Linienbusse bedienen die Haltestelle im Abstand von rund 44 Sekunden.

**0.0.341 · Wasserfälle auf Cape Thor** – Im Eigenmodus fließt das Wasser aus zwei Felsnischen über Basaltstufen. Es teilt sich beim Fallen in einzelne Strähnen und wirbelt im Becken Schaum und Gischt auf. Die Bewegung läuft flüssig mit der Rennzeit.

**0.0.340 · Seegang auf Cape Thor** – Im Eigenmodus schaukeln zwei neu modellierte Fischkutter und ein Frachter im Hafen. Auf dem Wasser heben und senken sich einzelne Eisschollen. Bei Nacht bewegen sich die Positionslichter mit den Schiffen.

**0.0.339 · Zielkamera in Classic und Eigen** – Im Einzelrennen und in der Meisterschaft schwingt die Kamera kurz nach und bleibt vor der Ziellinie stehen. So siehst du deinen Wagen durchs Ziel fahren. Erst wenn er steht, folgt die Kamera dem nächsten Fahrer. Im Duell wartet sie auf beide Wagen.

**0.0.338 · Yodel Peaks im Eigenmodus** – Die Lawine nutzt das bereits geladene Streckenmaterial. Im Dezember wird auch die Dorfbeleuchtung vor dem Start vorbereitet. Damit entfällt der Grafikstopp bei der ersten Anfahrt. Der [Entwurf für neue Referenzfahrten](docs/Goal-Originalabgleich.md) bleibt inaktiv.

**0.0.337 · Schwierigkeitsstufe bei der Fahrzeugwahl** – Vor Meisterschaften und Rennen siehst du die gewählte Stufe direkt über den Fahrzeugwerten. Classic und Eigen verwenden dieselben Bezeichnungen wie die Spieloptionen. Die freie Fahrt bleibt ohne Stufenanzeige.

**0.0.336 · Classic-Gegner auf Cape Thor** – Rollen Gegner rückwärts über die Landekante der Vulkanschanze, fallen sie zum Boden und werden nach dem Aufprall wieder auf die Strecke gesetzt. Der [Vergleich mit den Windows-Messungen](reports/0.0.336/README.md) dokumentiert Start, Fahrbefehle und Runden für alle vier Klassen auf den sieben ursprünglichen Strecken in Classic und Eigen.

**0.0.335 · Grafikvorbereitung und Rennstart** – Eigen lädt die Daten des ersten Meisterschaftskurses schon im Menü und bereitet die Grafik passend zur Tageszeit vor. Wer vor einer Meisterschaft alle Streckenprogramme vorbereiten möchte, kann [mit `--grafik-vorladen` starten](game/classic/README.md#ladefortschritt-vor-dem-start). In beiden Spielvarianten öffnet sich die Kreisblende erst mit dem ersten sichtbaren Startbild.

**0.0.334 · Startampel** – In Classic und Eigen beginnt die Startzeit erst mit dem sichtbaren Startfeld und der Ampel. Die Ladezeit beeinflusst die ersten Fahrbefehle der Gegner nicht mehr.

**0.0.333 · Moosejaw Falls** – Der Schulbus behält in Classic und Eigen beim Aufsetzen an der Pfütze unter der Holzbrücke seinen Schwung. Kollisionen mit Hindernissen bremsen ihn weiterhin ab.

**0.0.332 · Streckenstart und Classic-Kurven** – Die Strecken teilen sich vorbereitete Grafikeffekte. Das Vorladen beginnt auch bei ausgeschaltetem Intro. Der Ladebalken zeigt die Grafikvorbereitung und bei Bedarf die Effekte separat. In Classic hat Autobahnland kantigere Kurven und rund ein Drittel weniger sichtbare Fahrbahnabschnitte. Fahrphysik und Ideallinien bleiben erhalten.

**0.0.331 · Autobahnland** – In Classic und Eigen bremsen die Gegner seltener, WILDI fährt dicht auf und die Hupen der Pkw und Lkw sind etwas lauter. Höhere seitliche Kollisionsflächen sichern Anfahrt, Flug und Landung an allen sieben Schanzen. Die schwarz-weißen Leitpfosten gibt es nur noch in Eigen.

**0.0.330 · Autobahnland in Classic** – Einfachere Formen für Fahrbahn, Leitplanken und Gelände, größere Pflastersteine in Stadt und Burghof und vollständige Verkehrszeichen. Beim Laden aller Classic-Strecken stehen die runde Pixelkarte, der Streckenname und der goldene Fortschrittsbalken im Mittelpunkt.

**0.0.329 · Einheitliche Streckenvorschau** – In der Streckenauswahl von Classic und Eigen zeigt Autobahnland rechts nur die runde Karte in derselben Größe und Position wie die anderen Strecken. Classic verwendet das Pixelraster von 115 × 99 Pixeln mit dem gewohnten Chromrand.

**0.0.328 · Bremsen in Kurven** – Bei blockierten Rädern folgt die Drehung des Wagens in Classic und Eigen genauer dem 72-Hz-Takt der Windows-Fassung. Das gilt auch beim Ziehen der Handbremse.

**0.0.327 · Autobahnland in Classic** – Kräftige Fahrspuren, grobe Texturen und einfache Formen für Häuser, Burg, Bäume und Verkehr greifen den Stil der anderen Classic-Strecken auf. Eigen behält die detaillierte Grafik.

**0.0.326 · Ladefortschritt vor jeder Strecke** – Classic und Eigen zeigen beim Laden das Streckenbild, die Karte und einen goldenen Fortschrittsbalken mit Prozentangabe. Im Duell und im LAN zeigt ein Balken den Aufbau beider Ansichten.

**0.0.325 · Flüssiger durch Autobahnland** – Godot kann Fahrbahnabschnitte, Ufer und Baumgruppen außerhalb des Kamerabilds einzeln überspringen. Bei Nacht werden entfernte Lichtkegel früher aussortiert. Die KI findet Tempovorgaben und Abzweige schneller, der Verkehr berechnet genaue Kontaktflächen erst in der Nähe eines Rennwagens.

**0.0.324 · Am Birkensee entlang** – Die Ausfahrt liegt 480 Meter weiter östlich. Auf der A 38 gibt es jetzt eigene Streifen zum Beschleunigen und Verzögern. Hinter der Baustelle führt die 7.844 Meter lange Runde am Bootshaus und an den Segelbooten vorbei in die Stadt. Auf der Gegenfahrbahn fahren noch 30 statt 60 Fahrzeuge.

**0.0.323 · Weniger Arbeit pro Bild** – Die Rennleitung und die KI nutzen dieselben Streckendaten. Die Kamera überspringt ganze Abschnitte mit unsichtbaren Bremsspuren sowie die Animationen entfernter Züge und Autos. Unhörbare Motoren geben ihre Audiokanäle frei. Der Verkehr fährt im Hintergrund weiter.

**0.0.322 · Effekte im Blickfeld** – Jede Rennkamera prüft, welche Nebel, Partikel und Lichtkegel ihr Bild erreichen. Fährt ein Gegner in Autobahnland außer Sicht durch die Lackierkabine oder die Waschstraße, ändert sich sein Lack auch ohne gezeichneten Sprühnebel.

**0.0.321 · Durch Breitungen zur A 38** – Die 6.254 Meter lange Runde führt durch zwei versetzte Kurvenfolgen zwischen Fachwerkhäusern und am Glockenturm vorbei. Die Auffahrt liegt 180 Meter weiter westlich. Die Linienbusse passen ihr Tempo an die Dorfkurven an.

**0.0.320 · Flüssiger durch Autobahnland** – Der Sprühnebel der Waschstraße wird bereits in der Startaufstellung für die Grafikkarte vorbereitet. Der Verkehr prüft Abstände gezielter und verteilt die Radanimation weit entfernter Fahrzeuge über mehrere Schritte.

**0.0.319 · Schleudern an den Roboterarmen** – Bei einem Treffer dreht sich der Wagen sofort um 180 Grad und rutscht dabei aus. Je höher das Tempo beim Kontakt, desto länger der Rutschweg.

**0.0.318 · Neue Ortsdurchfahrt und WILDI auf der Überholspur** – Die Rückstrecke führt durch ein Dorf und mündet 144 Meter früher in die Autobahn. Die Runde wächst um 288 Meter. Der rote Kombi holt auch Rennwagen mit Turbo ein, drängelt mit Doppelblitz und bremst vor der Ausfahrt wieder ab. Der Verkehr rollt direkt nach dem Startsignal weiter.

**0.0.317 · Linienverkehr in Autobahnland** – Drei Linienbusse starten im Abstand von 410 Metern und passen ihr Tempo nach Haltestopps und Staus an. Pkw und Lkw variieren ihre Reisegeschwindigkeit. Auf der Überholspur drängelt gelegentlich ein roter WILDI-Kombi mit Lichthupe. Die Räder der fahrenden Straßenfahrzeuge rollen und lenken in Kurven mit. Für LAN-Rennen müssen alle Teilnehmer auf dieselbe Version wechseln.

**0.0.316 · Burg und Sprünge in Autobahnland** – Verwittertes Mauerwerk und unterschiedliche Türme prägen den Schlossberg. Die kurzen Schanzen steigen sanfter an und die Landebereiche führen Fahrzeuge seitlich. Nach einer Explosion geht es hinter dem Hindernis weiter. Der Gülletraktor löst den Feuerball direkt aus. Die Roboterarme drehen getroffene Wagen erst hinter der verbreiterten Fertigungsstraße.

**0.0.315 · Überholen in Autobahnland** – Jedes Rennfahrzeug hat eine eigene bevorzugte Linie. Die Gegner nutzen freie Lücken zwischen Pkw, Lkw und Bus, bremsen bei blockierter Fahrbahn und nehmen schnelle Kurven mit mehr Tempo.

**0.0.314 · Gleichmäßigere Bildzeiten im Rennen** – Der Eigenmodus bereitet Grafikeffekte in der Rennkamera vor. In Kanada und Autobahnland werden die Lichthöfe des Verkehrs nach Farbe gebündelt. Fahrzeugkontakte, Raddaten und Partikeleffekte benötigen weniger wiederholte Berechnungen.

**0.0.313 · Radgrößen im Eigenmodus** – Bei allen elf Rennfahrzeugen haben die Räder jeder Achse jetzt denselben Durchmesser und dieselbe Breite. Maßgeblich ist jeweils das größere Rad.

**0.0.312 · Linienbus in Autobahnland** – Der Bus blinkt rechts zur Haltestelle, wartet mit Warnblinklicht und blinkt links zum Anfahren. Danach fährt er über die Autobahn zur Raststätte.

**0.0.311 · Schweißroboter in Autobahnland** – Beim Schweißen fliegen glühende Funken in Bögen vom Blech weg. Nachts erhellen die Lichtbögen die Werkstraße und die Karosserien.

**0.0.310 · ICE bei Nacht** – In Autobahnland beleuchten die ICEs auf beiden Gleisen die Strecke mit weißen Scheinwerfern und roten Schlusslichtern.

**0.0.309 · Tempokontrolle am Ortseingang** – Neben dem Polizeiwagen in Autobahnland blitzt ein mobiler Blitzer bei mehr als 55 km/h.

**0.0.308 · Holzlader in Autobahnland** – Auch seitliche Treffer an Rädern, Hubarmen, Greifer und Ladung lösen eine Explosion aus. Stehende Rennwagen können bei der nächsten Überquerung erneut getroffen werden.

**0.0.307 · Holzlader in Autobahnland** – Beim Zurücksetzen leuchten die weißen Rückfahrlichter und der Lader piept. Nach dem Abladen blinken alle vier Warnblinker bis zur Rückkehr auf die andere Straßenseite.

**0.0.306 · Blinker in Autobahnland** – Pkw und Lkw blinken vor dem Spurwechsel und beim Abfahren. Im Stau schalten sie die Warnblinker ein. Nachts fällt das orange Licht auf die Fahrbahn.

**0.0.305 · Rennstart in Autobahnland** – Beim Laden der Strecke im Einzelspieler bereitet das Spiel gleichzeitig den Rennsound und die HD-Texturen vor. Tag und Nacht verwenden weiterhin denselben Shader.

**0.0.304 · Fernsicht in Autobahnland** – Unter den Autobahnbrücken und beim Blick auf die Burg zeigt Godot entfernte Bäume, Gebäude, Fahrzeuge und Gelände mit vereinfachter Geometrie. Ein Bergrücken schließt die Lücke am Horizont hinter der Autobahn.

**0.0.303 · Stau auf der Autobahn** – Zehn Pkw und vierzehn Lkw fahren in Rennrichtung. Ist die Spur blockiert, bremsen sie bis zum Stillstand und fahren nacheinander wieder an. Bei knappem Einscheren warnen sie mit Lichthupe und Hupe oder Drucklufthorn. Für LAN-Rennen brauchen beide Spieler das neue Protokoll ab 0.0.303.

**0.0.302 · Motorenwerk** – Die Werkhallen in Autobahnland haben niedrigere Dächer und verglaste Sektionaltore. Schlankere Schweißroboter arbeiten an den neuen Rollenbahnen.

**0.0.301 · Werkampeln** – In Autobahnland stehen am Motorenwerk sechs schlanke Ampeln. Nachts fällt ihr grünes Licht auf den Straßenrand und die Fahrbahn.

**0.0.300 · Zweigleisige ICE-Strecke** – Zwischen dem Tunnel an der Schlucht und dem ICE-Werk begegnen sich die Züge auf zwei Gleisen. Beide haben eigene Oberleitungen und Signale.

**0.0.299 · Holztransport am Schlossberg** – Vor der matschigen Querung schaltet der Holzlader nachts die Scheinwerfer und das Warnlicht ein. Er bringt Stämme zum linken Holzplatz und fährt leer zurück. Eine Kollision löst eine Explosion aus.

**0.0.298 · Burgtunnel** – In der letzten Kehre vor der Zugbrücke führt die Strecke durch ein 100 Meter langes Gewölbe. Am Ausgang gibt die abgesenkte Kamera kurz den Blick auf die verschneite Burg frei.

**0.0.297 · Bergwetter in Autobahnland** – Auf dem Weg zur Burg fällt der Regen wie in Kanada und der Schnee wie in Österreich. Tropfen und Flocken bewegen sich unabhängig von der Kamera.

**0.0.296 · Autobahnland am Markt** – Acht Wasserstrahlen erzeugen Wellenringe im neuen Steinbrunnen. Bei Nacht bleiben manche Fenster dunkel und alle Autobahnfahrzeuge fahren mit Licht. Umgefahrene Leitbaken blinken am Boden weiter. Der Blitzer färbt kurz den ganzen Bildschirm rot.

**0.0.295 · Autobahnland bei Nacht** – Auf der Autobahn fahren mehr Pkw und Lkw. Fenster, Laternen und das Hofgespann beleuchten ihre Umgebung. In der Eigen-Variante sammelt sich auf dem Weg zur Burg Schnee auf den Wagen. Nitro wirft ihn ab, Regen lässt ihn schmelzen.

**0.0.294 · [Autobahnland vom Marktplatz zur Schneeburg](reports/0.0.294/README.md)** – In Stolberg säumen dichte Häuserzeilen den Markt. Auf der Landstraße biegt ein Traktor mit Güllefass zum Hof ab. Über den nassen Bergviadukt geht es hinauf zur verschneiten Burg.

**0.0.293 · [Autobahnland im Bergregen](reports/0.0.293/README.md)** – Vorbei an Sonnenblumenfeldern geht es nach Stolberg. An der Salzbrücke kreuzen Segelboote auf dem See. In den Waldkehren regnet es, die Abfahrt hinter der Burg verläuft flacher.

**0.0.292 · [Autobahnland](reports/0.0.292/README.md)** – Die Deutschlandstrecke hat einen neuen Namen und eine sechste Abkürzung. Biege vor der Baustelle rechts zur Raststätte ab. Durch die Altstadt, über die offene Salzbrücke und an der Burg vorbei geht es hinunter ins Tal zum ICE.

**0.0.291 · [Bratwurst Blitz im Südharz](reports/0.0.291/README.md)** – Die längere Deutschlandrunde startet auf der dreispurigen A 38 mit Standstreifen. Überhole Kombis und Lkw vor der Baustelle. Hinter der Altstadt führt die Strecke zur höher gelegenen Burg und durch das Hügelland zurück auf die Autobahn.

**0.0.290 · [Ladezeiten und KI-Fahrvergleich](reports/0.0.290/README.md)** – In der Meisterschaft lädt das Spiel nach der Zielankunft die nächste Strecke vor. Die Gegner zeigen Bremslicht und überholen auf Bratwurst Blitz früher. Das verschüttete Bier im Zelt bremst kurz ab.

**0.0.289 · [Ideallinie, Autobahn und Dampflok](reports/0.0.289/README.md)** – „Spieloptionen → DEBUG“ zeigt auf allen acht Classic-Strecken die Ideallinie für den gewählten Wagen. Auf Bratwurst Blitz führt die Auffahrt zur Startgeraden, die Baustelle zur Ausfahrt und die Bahnstrecke über den Fluss. [Hindernisse und Fahrzeugaktionen](docs/Bratwurst-Blitz-Hindernisse.md)

**0.0.288 · [Überholen und Gabelungen](reports/0.0.288/README.md)** – Die Gegner auf Bratwurst Blitz fahren schneller und halten beim Überholen ihre Spur. Die Banden schließen an allen fünf Abkürzungen und sichern die angehobene Zugbrücke. Für die neuen Kollisionsflächen den [Classic-Import](game/classic/README.md) aktualisieren.

**0.0.287 · [Bratwurst Blitz](reports/0.0.287/README.md)** – Die achte Classic-Strecke führt auf 4,66 km über die Autobahn, durch Bratwursthausen und das Oktoberfest, über den Burgberg und zurück durch die Motorenwerke. Nach einem [neuen Classic-Import](game/classic/README.md) startet **8** in der freien Fahrt die Deutschlandrunde.

**0.0.240 · [HD-Oberfläche](reports/0.0.240/README.md)** – Im Eigenmodus erscheinen Schrift, Menüs und Instrumente oberhalb von 800 × 600 in neu gezeichneten Vektorformen.

**0.0.237 · [HD-Texturen](reports/0.0.237/README.md)** – Der lokale Import rendert die Texturen in dreifacher Breite und Höhe. Der Eigenmodus nutzt sie ab 1280 × 720. Classic behält die Originalgrafik.

**0.0.236 · [Startampel](reports/0.0.236/README.md)** – Die Startampel erhellt im Eigenmodus den Bildschirm in der jeweiligen Signalfarbe. Nachts leuchtet sie stärker.

**0.0.235 · [Hafenlichter auf Cape Thor](reports/0.0.235/README.md)** – Im Eigenmodus leuchtet nachts die Krankabine, die Auslegerspitze blinkt rot und drei Schiffe tragen Positionslichter.

**0.0.234 · [HD-Texturen](reports/0.0.234/README.md)** – Oberhalb von 800 × 600 kombiniert der Eigenmodus höher aufgelöste Fahrzeug- und Streckentexturen mit neun neuen Materialmustern.

**0.0.233 · [Hafenlaternen auf Cape Thor](reports/0.0.233/README.md)** – Im Eigenmodus beleuchten nachts elf Laternen die Hafenstraße und vorbeifahrende Autos.

**0.0.232 · [Gewitter in Kanada](reports/0.0.232/README.md)** – Im Eigenmodus erhellt jeder Blitz nachts kurz die ganze Strecke. Am Einschlag ist das Licht besonders stark.

**0.0.231 · [Vulkanglühen auf Cape Thor](reports/0.0.231/README.md)** – Im Eigenmodus beleuchten nachts Lavaadern, Krater und Lavabälle die Umgebung. Die Schiffscontainer bleiben dunkel.

**0.0.230 · [Lichtkegel beim Salto](reports/0.0.230/README.md)** – Im Eigenmodus drehen sich die Scheinwerferkegel auf allen Nachtstrecken mit dem Wagen.

**0.0.229 · [Nachtlicht und Goldseilbahn](reports/0.0.229/README.md)** – Explosionen und Sterne beleuchten im Eigenmodus alle Nachtstrecken. Im Regenwald glühen die Felsausgänge. Auf Gold Rush pendeln nachts vier leuchtende Goldbehälter am Seil.

**0.0.228 · [Wind und Feuer im Regenwald](reports/0.0.228/README.md)** – Im Eigenmodus bewegt der Wind das Laub. Nachts brennen die Lagerfeuer und zwölf Feuerschalen an den Ruinen. Tagsüber glimmt die Glut.

**0.0.227 · [Lagerfeuer](reports/0.0.227/README.md)** – Im Eigenmodus glimmen nachts vier Feuerstellen im Regenwald und beleuchten ihre Umgebung.

**0.0.226 · [Wasserfälle in Brasilien](reports/0.0.226/README.md)** – Im Eigenmodus kann man an den drei nassen Abschnitten über die Talseite abstürzen.

**0.0.225 · [FISH-Schild](reports/0.0.225/README.md)** – Auf dem Dach der Karibik-Hütte ist FISH in Classic und Eigen von beiden Seiten lesbar.

**0.0.224 · [Schilder und Fahnen](reports/0.0.224/README.md)** – Classic und Eigen zeigen auf allen Strecken die zur Kamera gerichtete Schildseite. Die Fahnen im Eigenmodus wehen als eine Stofflage.

**0.0.223 · [Leuchtturmkurve](reports/0.0.223/README.md)** – Geschlossene Felsnähte in Classic und Eigen. Im Eigenmodus drehen sich nachts nur die beiden waagerechten Lichtkegel unter dem dunklen Dach.

**0.0.222 · [Wind auf der Insel](reports/0.0.222/README.md)** – Im Eigenmodus bewegen sich Palmen und Fahnen im Wind. Nachts strahlt Licht durch die Fenster der FISH-Hütte.

**0.0.221 · [Inselbeleuchtung](reports/0.0.221/README.md)** – In Eigen bei Nacht strahlt der Leuchtturm über die Karibik-Karte. Landeplatz, Straßenlaternen und Hovercrafts haben eigene Leuchten.

**0.0.220 · [Blinkhütchen im Nebel](reports/0.0.220/README.md)** – Im Eigenmodus bei Nacht bleibt der Nebel im Lichtschein der Fahrbahnhütchen sichtbar.

**0.0.219 · [3D-Nebel](reports/0.0.219/README.md)** – In Eigen ziehen jetzt auch in Kanada, Brasilien und auf Island räumliche Nebelbänke über das Gelände.

**0.0.218 · [Stadtbeleuchtung](reports/0.0.218/README.md)** – In Eigen bei Nacht beleuchten Fenster auf allen sieben Karten die Umgebung. In den USA kommen blinkende Ampeln, Straßenlaternen und beleuchtete Sattelzüge hinzu.

**0.0.217 · [Licht auf Fahrzeugen](reports/0.0.217/README.md)** – In Eigen beleuchten die Lichtquellen der Strecke auch Karosserien und Räder der Spieler und Gegner.

**0.0.216 · [Höhennebel in Österreich](reports/0.0.216/README.md)** – In Eigen ziehen tagsüber und nachts 15 räumliche Nebelbänke über die Schneestrecke.

**0.0.215 · [Österreich bei Nacht](reports/0.0.215/README.md)** – In Eigen leuchten die Fenster im Dorf, die Straßenlaternen und beide Gondeln.

**0.0.214 · [Rauch und Nebel in 3D](reports/0.0.214/README.md)** – In Eigen bekommen Reifenqualm, Staub, Dampf und Nebel auf allen sieben Strecken eigene Farben für Tag und Nacht.

**0.0.212 · [Licht an Steigungen und bei Explosionen](reports/0.0.212/README.md)** – In Eigen folgen die Scheinwerfer nachts in Kanada dem Straßenverlauf. Explosionen, Nitro und Wiederbelebungssterne erhellen die Umgebung.

**0.0.211 · [Beleuchtete Fenster in Kanada](reports/0.0.211/README.md)** – In Eigen fällt nachts warmes Licht durch die Fenster auf Straße, Gras und Schienen. Fenstersprossen und vorbeifahrende Autos werfen Schatten.

**0.0.210 · [Aufsprung am Streckenrand und Nachtverkehr](reports/0.0.210/README.md)** – Classic und Eigen prüfen die Leitplanke beim Aufrichten auf Fahrbahnhöhe. In Eigen bleiben die Nachtlichter bei Sprüngen und Saltos an. In Kanada beleuchten auch Zug, Traktor, Blinkhütchen und Schrankenzeichen die Umgebung.

**0.0.209 · [Tag und Nacht in Eigen](reports/0.0.209/README.md)** – Die Kartenauswahl speichert die Tageszeit pro Strecke. Nachts leuchten die Scheinwerfer aller elf Wagen. Tokio ist auch bei Tag befahrbar.

**0.0.208 · [Fahrzeugbeleuchtung in Eigen](reports/0.0.208/README.md)** – Rückleuchten, Bremslichter, Rückfahrlicht und das Polizeiblaulicht beleuchten die Umgebung. Nachts ist der Lichtschein stärker.

**0.0.207 · [Blaue Sterne bei der Rückkehr](reports/0.0.207/README.md)** – Nach Explosion, Wasserunfall oder Lawine folgen zehn Sterne dem Wagen für rund 1,67 Sekunden.

**0.0.206 · [Ausrichtung nach einem Unfall](reports/0.0.206/README.md)** – Classic übernimmt die Drehung der Windows-Fassung. In Eigen kann sich der Wagen beim Absetzen stets an der Straße ausrichten.

**0.0.205 · [Rückkehr an Abzweigungen und vor dem Ziel](reports/0.0.205/README.md)** – Spieler und Gegner kehren nach einem Unfall anhand des zuletzt von beiden Hinterrädern bestätigten Abschnitts zurück.

**0.0.204 · [Zwei Wagen am selben Rücksetzpunkt](reports/0.0.204/README.md)** – Die Rückkehr in Kanada dauert bis zur zweiten Freigabe im Test 19 Effektschritte, wie in der Windows-Routine.

**0.0.203 · [Aufsetzen nach der Rückkehr](reports/0.0.203/README.md)** – Spieler und Gegner federn nach einem Unfall abhängig von der Fallgeschwindigkeit nach.

**0.0.202 · [Warten am Rücksetzpunkt](reports/0.0.202/README.md)** – Bei belegter Strecke prüft das Spiel alle 1/36 Sekunde, ob der Wagen zurückkehren kann. Mitgerissene Wagen in der Lawine blockieren die Rückkehr nicht.

**0.0.201 · [Rückkehr nach der Lawine](reports/0.0.201/README.md)** – Bei freiem Ziel erscheint der Wagen rund 2,22 Sekunden nach dem Treffer wieder. Beim Ausblenden entfällt der Feuerball.

**0.0.200 · [Felsen und Lawinenfahrt](reports/0.0.200/README.md)** – Auf Yodel Peaks lösen 14 der 19 Schneebrocken eine Lawinenfahrt aus. Spieler und Gegner folgen derselben Bewegung über 31 Schritte.

**0.0.199 · [Wirbelsturm in Gold Rush](reports/0.0.199/README.md)** – Die Trefferfläche in Classic folgt der Position des Wirbelsturms und bleibt bei seiner Drehung gleich ausgerichtet.

**0.0.198 · [Verkehrskontakte](reports/0.0.198/README.md)** – Classic prüft das vollständige Flugzeugmodell und erkennt die Höhengrenze bei Zugkontakten zuverlässiger.

**0.0.197 · [Treffer auf Cape Thor](reports/0.0.197/README.md)** – Classic prüft die Wagenmitte am zuletzt erreichten Bahnpunkt der Vulkansteine. In Eigen bleibt die Kantenprüfung wählbar.

**0.0.196 · [Erweiterungen für Eigen](game/classic/README.md#wetter-und-darstellung-in-eigen)** – Eigene Varianten können Niederschlag, Tagesstimmung und Farbfilter ändern. Die getrennten Kataloge für zusätzliche Strecken und Fahrzeuge sind vorbereitet.

**0.0.195 · [Effekte und Rennuhr](reports/0.0.195/README.md)** – Rauch und Trümmer entstehen vor dem nächsten Positionswechsel. Bei Grün halten die Hindernisse am zuletzt erreichten Bahnpunkt.

**0.0.194 · [Bewegliche Hindernisse](reports/0.0.194/README.md)** – Fahrzeuge, Hindernisse und ihre Rauchquellen kehren beim Bahnwechsel pünktlich zum Startpunkt zurück.

**0.0.193 · [Rauch und Trümmer in Gold Rush](reports/0.0.193/README.md)** – Die Trümmer bewegen sich schon während der Startampel. Die Rauchoption beeinflusst auch die Wurffolge des Sturms.

**0.0.192 · [Wirbelsturm in Gold Rush](reports/0.0.192/README.md)** – Spieler und Gegner teilen sich die Zufallsfolge für Auftrieb und Drehung.

**0.0.191 · [Intro und Spielvarianten](game/classic/README.md)** – In den Spiel-Optionen kannst du das Intro ausschalten und zwischen Classic, Eigen und weiteren lokalen Regelvarianten wechseln.

**0.0.190 · [Explosionen und Kamerastoß](reports/0.0.190/README.md)** – Splitter, Rauch und Kamerabewegung verwenden die gemeinsame Zufallsfolge der Kollisionen.

**0.0.189 · [Flugbahnen von Steinen und Hütchen](reports/0.0.189/README.md)** – Die Würfe und die Unfallsplitter teilen sich die Zufallsfolge. Bei der Bodensuche gilt die Rundungsreihenfolge der Windows-Fassung.

**0.0.188 · [Splitter und lose Hindernisse](reports/0.0.188/README.md)** – Die Bewegung beider Achsen bestimmt mit, wie Splitter, Steine und Hütchen nach einem Stoß fliegen.

**0.0.187 · [Automatik nach einem Stoß und im Flug](reports/0.0.187/README.md)** – Spieler und KI schalten abhängig von der Bewegung der Hinterachse. Wird der Wagen im Rückwärtsgang nach vorn geschoben, greift die Bremse wieder.

**0.0.186 · [Farbtabellen beim CD-Import](packaging/windows/README.md)** – Der [Windows-Installer](https://github.com/bratkartoffeln/Vollquer/releases/tag/0.0.186) erzeugt fehlende Farbumrechnungstabellen für alle sieben Strecken. Damit funktionieren Instrumentenglas und überlagerte Grafiken auch bei einer frischen CD-Kopie.

**0.0.185 · [Gemeinsamer Musikordner](packaging/windows/README.md)** – [Windows x64](https://github.com/bratkartoffeln/Vollquer/releases/tag/0.0.185) übernimmt fehlende MP3s aus 0.0.183. Die Musik bleibt beim Entfernen einzelner Versionen erhalten.

**0.0.184 · [Eigene Streckennamen und Rennvorgaben](reports/0.0.184/README.md)** – Die Kurswahl zeigt geänderte Namen in der Originalschrift. Die Rundenvorgabe aus Godot gilt auch nach dem Zurücksetzen.

**0.0.183 · [Windows-Installer für Vollquer Classic](packaging/windows/README.md)** – [Release für Windows x64](https://github.com/bratkartoffeln/Vollquer/releases/tag/0.0.183). Das Setup erzeugt das spielbare Godot-Projekt aus deiner lokalen Windows-Spielkopie. Wähle den Ordner mit `Blei_win.exe`.

**0.0.182 · [Getriebe pro Fahrzeug](reports/0.0.182/README.md)** – Mit **Use Vehicle Gears** nutzt ein Wagen seine eigenen Gangkurven auch im Sechserfeld. **Shift Delay Ticks** bestimmt, wie lange die Automatik vor dem Gangwechsel wartet.

**0.0.181 · [Geisterwagen im Originaltakt](reports/0.0.181/README.md)** – Das Zeitrennen speichert die Position zum jeweiligen 72-Hz-Zeitpunkt. Auf drei Runden in Kanada sank der mittlere Abstand der gespeicherten Punkte zur eigenen Fahrspur von 13,7 auf 3,4 cm.

**0.0.180 · [Zielkameras und Ergebnistabelle](reports/0.0.180/README.md)** – Nach dem Rennen wechselt **Tab** die Kamera. Mit **^** blendest du die Tabelle aus und ein. Die Minimap bleibt sichtbar.

**0.0.179 · [Steigungswechsel auf Schanzen](reports/0.0.179/README.md)** – Beim geraden Anfahren wirkt die neue Neigung ab dem Messzeitpunkt des Originals. In den 25 ungespiegelten Vergleichen liegt der Median des Aufprallfehlers bei 1,7 mm.

**0.0.178 · [Lenken an der Schanzenkante](reports/0.0.178/README.md)** – Beim seitlichen Sprung in Cape Thor weicht der Wagen an vier Messpunkten höchstens 3,9 mm von der Windows-Fahrt ab. Zuvor waren es 9,4 cm.

**0.0.177 · [Originalvorspann](reports/0.0.177/README.md)** – Die Klassikfassung spielt beim Start die sechs Originalanimationen mit Ton ab. Eine Taste überspringt den Film. Mit **I** im Hauptmenü siehst du ihn erneut.

**0.0.176 · [Aufprall auf der unteren Straße](reports/0.0.176/README.md)** – Beim seitlichen Sprung am Vulkan bleibt Monster am Aufprallpunkt. Das kurze Zurückspringen vor der Rücksetzung entfällt.

**0.0.175 · [Federung am Regenbeginn in Kanada](reports/0.0.175/README.md)** – Alle elf Wagen federn weicher. Nitro-Effekte laufen im Flug weiter. Musik und Effekte haben getrennte Lautstärkeregler.

**0.0.174 · [Seitlicher Absprung auf Island](reports/0.0.174/README.md)** – Die Gegner behalten auf Schanzen ihren seitlichen Schwung. Wer die Kante schräg erwischt, kann wie in der Windows-Fahrt auf die untere Straße fallen.

**0.0.173 · [Anlauf auf der österreichischen Schanze](reports/0.0.173/README.md)** – Die Radaufhängung bleibt nach dem ersten Aufsetzen auf dem steilen Schnee in Reichweite. Beim Absprung behält der Bus sein Tempo und springt nach der Landung weiter.

**0.0.172 · [Österreichische Schanze, Zieleinlauf und Musik](reports/0.0.172/README.md)** – Der Bus springt über die querende Eisstraße und federt am Gegenhang zurück. Nach dem Ziel übernehmen Lenkung und Bremse automatisch. Die Auflösung gilt auch im Menü. Die Klassik-Fassung spielt lokale MP3s aus dem Ordner `Music`.

**0.0.171 · [Nachfedern nach der Landung](reports/0.0.171/README.md)** – Die Karosserie kann den Rädern nach einer Kuppe länger nachschwingen. Wie weit sie sich neigt, hängt von den Radpositionen und vom Platz unter den Kotflügeln ab.

**0.0.170 · [Ruhigere Karosserie an den Stufen](reports/0.0.170/README.md)** – Die sichtbaren Räder folgen der Kante im Regenwald über mehrere Messpunkte. Beim Redneck ruckt die Karosserie beim Überfahren der Stufe deutlich weniger.

**0.0.169 · [Coop an der Stufenkante](reports/0.0.169/README.md)** – Auf der Abfahrt in Lost Ruins sinkt Coop nach dem Aufsetzen weiter. Der zusätzliche Stoß nach oben entfällt.

**0.0.168 · [Bodenkontakt zwischen zwei Sprüngen](reports/0.0.168/README.md)** – Auf den Stufen im Regenwald sinkt Smoke zwischen den Flügen gleichmäßig weiter. Bug und Banana behalten beim Aufsetzen ihr Tempo, wenn das Heck noch die Stufenkante berührt.

**0.0.167 · [Rückprall auf steilen Abfahrten](reports/0.0.167/README.md)** – Smoke setzt auf dem steilen Nebenweg im Regenwald rechtzeitig auf und hebt beim Rückprall wieder ab. In vier Vergleichsfahrten stimmt der erste Landeschritt mit der Windows-Fassung überein.

**0.0.166 · [Landung am Gefälle](reports/0.0.166/README.md)** – Die Gegner federn nach einer Kuppe weiter, ohne beim Einordnen einen zusätzlichen Satz zu machen. Im Regenwald weicht die Höhe des Polizeiwagens an zehn Messpunkten um höchstens 8,2 Millimeter von der Windows-Fassung ab.

**0.0.165 · [Neigung beim Aufsetzen](reports/0.0.165/README.md)** – Nach dem Flug über eine Kuppe richten sich die Räder schrittweise aus. Beim Lkw im Regenwald ändert sich die sichtbare Neigung am Übergang um 0,17° statt 10,84°.

**0.0.164 · [Stufen im Regenwald](reports/0.0.164/README.md)** – Die Räder bleiben beim Übergang über die drei steilen Stufen sichtbar. Die Darstellung berücksichtigt beide Seiten der Kante, solange die Hinterachse noch darübersteht.

**0.0.163 · [Radaufstand in Senken](reports/0.0.163/README.md)** – Die Darstellung prüft die Straße unter jedem Reifen, beim Lkw auch unter beiden Hinterachsen. Der kurze Bodenabstand an Kuppen bleibt dabei erhalten.

**0.0.162 · [Radkontakt auf Schanzen und beim Rückprall](reports/0.0.162/README.md)** – Die Gegner heben schon auf der Rampe sichtbar ab. An der Schanzenkante läuft die Höhenkorrektur sanft aus. Beim Rückprall pausieren Reifengeräusche und Spuren.

**0.0.161 · [Federung vor dem Absprung](reports/0.0.161/README.md)** – Auf flachen Schanzen folgt der Spielerwagen dem kurzen Abheben der Räder, auch wenn nur noch die Hinterachse die Fahrbahn erkennt. Zwei Messfahrten in Japan prüfen Höhe und Vertikalgeschwindigkeit.

**0.0.160 · [Kurzes Abheben an Bodenwellen](reports/0.0.160/README.md)** – Die Räder lösen sich über Kuppen früher sichtbar von der Fahrbahn. Rollgeräusch und Spuren setzen im kurzen Flug aus. Lose Hütchen übernehmen bei einem weiteren Treffer den vorherigen Stoß.

**0.0.159 · [Federung und Kraterrand](reports/0.0.159/README.md)** – Bei abrupten Steigungswechseln folgt die Karosserie den Rädern mit kurzer Verzögerung. Auf Island fangen zwei verbundene Banden neben dem Vulkan den Wagen ab. Im Debugmodus ist die Ergänzung pink markiert.

**0.0.158 · [Steintreffer in Gold Rush und Bodenwellen](reports/0.0.158/README.md)** – Die Felsen in Gold Rush drehen sich beim Wegschießen und nehmen bei weiteren Treffern den vorherigen Stoß mit. Die Karosserie neigt sich beim Übergang zwischen Fahrbahnflächen gleichmäßiger.

**0.0.157 · [Bodenwellen, Steine und Wasserfall](reports/0.0.157/README.md)** – Die Wagen neigen sich sanfter und lösen sich an Kuppen früher sichtbar von der Fahrbahn. Lose Steine bremsen den Wagen beim Anstoß nicht mehr schlagartig ab. In Kanada ist die Landeseite am Wasserfall gesichert.

**0.0.156 · [Felswand hinter der Regenwaldschanze](reports/0.0.156/README.md)** – Die untere Fahrbahn hat vor der Felswand drei neue Kollisionskanten. Die Debugansicht zeigt sie in Pink. Der Sprung über die Querstraße bleibt frei.

**0.0.155 · [Eisrampe und Kollisionsanzeige](reports/0.0.155/README.md)** – Der Schulbus kann von der Eisstraße auf die österreichische Rampe abbiegen, ohne auf der Kuppe festzuhängen. DEBUG lässt die offenen Abstürze am Wasserfall frei und zeigt das geschwindigkeitsabhängige Prüfrechteck des eigenen Wagens.

**0.0.154 · [Begrenzungen sichtbar machen](reports/0.0.154/README.md)** – In Debugversionen blendet „Spieloptionen → DEBUG“ die Kollisionskanten ein. An beiden Brücken und am Tor im Regenwald greifen die seitlichen Begrenzungen wieder. Die Räder aller elf Wagen folgen der sichtbaren Fahrbahn.

**0.0.153 · [Einschlagspuren, Fahrzeugschatten und Kamera](reports/0.0.153/README.md)** – Blitze hinterlassen kurz eine dunkle Spur. Die Schatten folgen den Abmessungen der einzelnen Wagen. Bei der eigenen Explosion erschüttert es kurz die Kamera.

**0.0.152 · [Gas an Abzweigungen](reports/0.0.152/README.md)** – Die Gegner schätzen die Steigung auf ihrer aktuellen Spur ein, während sie bereits zur nächsten Abzweigung lenken. Auf Island nehmen sie in der engen Kurve an Tor 84 stärker Gas weg.

**0.0.151 · [Auffahrkontakte](reports/0.0.151/README.md)** – Beim Zusammenstoß mit einem Gegner zählt jetzt die Position des Spielerwagens zum selben Zeitpunkt. Auf schräger Fahrbahn bleibt die Karosserie über dem Mittelpunkt der Radmessung. Das gilt auch für beide Spieler im Duell.

**0.0.150 · [Schalten und Ausweichen](reports/0.0.150/README.md)** – Die Gegner nutzen beim Hochschalten sofort den neuen Gang und berücksichtigen beim Ausweichen, wie weit ein Stoß sie versetzt hat. Zwei Sekunden nach Grün sank ihr mittlerer Abstand zu den aufgezeichneten Windows-Positionen von 1,15 m auf 27 cm.

**0.0.149 · [Zeitsteuerung beim Start](reports/0.0.149/README.md)** – Im Einzelspieler läuft die Startampel schon beim Laden der Strecke. Die Gegner übernehmen bei Grün den Rest des laufenden Bewegungsschritts. Die Rennzeit beginnt bei null.

**0.0.148 · [Rennstart der Gegner](reports/0.0.148/README.md)** – Die Gegner wählen Gas, Lenkung und Nitro schon während der letzten Ampelphase. Bei Grün können alle gleichzeitig anfahren. Beim Rangieren bremsen sie erneut, wenn ein Stoß sie nach vorn schiebt.

**0.0.147 · [Startampel](reports/0.0.147/README.md)** – Vor Grün setzen die Wagen auf der Fahrbahn auf und richten sich nach dem Gefälle. In den USA drückt die Leitplanke zwei Wagen schon am Start ein Stück zur Seite.

**0.0.146 · [Startaufstellung](reports/0.0.146/README.md)** – Die sechs Wagen starten auf allen sieben Strecken in drei geraden Reihen. Die Ausrichtung folgt dem Startabschnitt. Im Zeitrennen steht der Wagen mittig.

**0.0.145 · [Wegwahl der Gegner](reports/0.0.145/README.md)** – Wird ein Gegner an einer Gabelung abgedrängt, folgt er dem befahrenen Weg. Seine letzte Entscheidung bleibt für die nächste Anfahrt erhalten, bis er neu wählt.

**0.0.144 · [Geysirdampf und Wirbelsturm](reports/0.0.144/README.md)** – Die fünf Geysire nutzen die Zufallsberechnung der Windows-Fassung. Der Wirbelsturm wirbelt pro Ausstoß eine Staubwolke auf. Über „Rauch“ lassen sich auch der Qualm der Streckenfahrzeuge und der Schnee der Lawine ausblenden.

**0.0.143 · [Gewitter in Kanada](reports/0.0.143/README.md)** – Blitze folgen dem bestätigten Fahrbahnabschnitt und der gespeicherten Höhe. Am Einschlag fliegen acht Funken und steigen vier Rauchwolken auf. Der Startparameter `--ohne-blitzlicht` unterdrückt die kurze Aufhellung der Einzelansicht.

**0.0.142 · [Netzwerkrennen](reports/0.0.142/README.md)** – Unter „Mehrspieler“ → „Netzwerkspiel“ fahren zwei Spieler mit eigener Kamera und Minikarte gegen vier Computergegner. Der Gastgeber berechnet Kontakte, Zeiten und Plätze. Auf Island unterscheiden beide Ansichten zwischen Geysir-Salto und Explosion an einer Vulkankugel.

**0.0.141 · [Landung am Kraterrand](reports/0.0.141/README.md)** – Auf Island setzt der Schulbus nach dem Vulkansprung erst auf, wenn auch das Heck die Kante passiert hat. Alle fünf aktiven Geysire lösen im Fahrtest einen Salto aus. Wer eine aufsteigende Vulkankugel trifft, explodiert und wird zurückgesetzt.

**0.0.140 · [Landung nach einem seitlichen Treffer](reports/0.0.140/README.md)** – Der Wagen fährt und dreht sich beim Aufsetzen nur noch für den verbleibenden Teil des Physikschritts. In Kanada liegt der Schulbus nach dem Treffer mit dem Enforcer bei 120 Hz rund 1,6 cm vom aufgezeichneten Landepunkt entfernt.

**0.0.139 · [Querrutschen und Kuppenflug](reports/0.0.139/README.md)** – Der Schulbus behält nach einem seitlichen Abprall in Kanada länger die Bodenhaftung. Beim Abheben endet die Wirkung der Reifen am Übergang in den Flug. Auch in der Luft prüft das Spiel die Leitplanke in jedem Bewegungsschritt.

**0.0.138 · [Reifenhaftung nach dem Abprall](reports/0.0.138/README.md)** – Klassikwagen behalten nach einem Stoß ihre Reifenhaftung. Zwischen zwei Physikbildern berücksichtigt die Leitplanke die Beschleunigung beim Anfahren und die neue Fahrtrichtung nach dem Kontakt.

**0.0.137 · [Lenkung am Hang und Abprall](reports/0.0.137/README.md)** – Die Neigung der Karosserie verändert beim Einfedern die Lenkrichtung nicht mehr. Bei einem Leitplankentreffer fährt der Spielerwagen schon im restlichen Teil des Physikschritts in die neue Richtung.

**0.0.136 · [Brückenanfahrt und Geysire](reports/0.0.136/README.md)** – Auf der kanadischen Brücke folgt der Schulbus der gemessenen Straßenhöhe an der Leitplanke genauer. Auf Island prüft der Fahrtest an allen fünf Geysiren den Übergang von der Ruhephase zum Salto.

**0.0.135 · [Federung vor dem Abheben](reports/0.0.135/README.md)** – Beim Überfahren einer Kuppe nutzt der Spielerwagen dieselben vier Bodenmessungen für Höhe und Reifenhaftung. Die Flugbahn beginnt an der Grenze des zugehörigen Bewegungsschritts.

**0.0.134 · [Kuppen und Brücken](reports/0.0.134/README.md)** – Auf Brücken federn die Wagen weiter. Beim Wechsel auf engere Messpunkte bleibt eine begonnene Aufwärtsbewegung erhalten. Die Gegner verwenden für die Höhe dieselben vier Messpunkte wie für die Reifenhaftung.

**0.0.133 · [Anfahrt zur Sprungschanze](reports/0.0.133/README.md)** – Die Gegner übernehmen beim Übergang auf eine Rampe die Steigung und Querneigung der Straße. Die Karosserie folgt den Bodenmessungen desselben Bewegungsschritts.

**0.0.132 · [Fahrzeugkontur an der Bande](reports/0.0.132/README.md)** – Die vier Messpunkte unter dem Wagen und die Leitplankenprüfung verwenden das Tempo des vorigen Bewegungsschritts. An der Kreuzung in Kanada fährt der Gegner dadurch am ersten Rand vorbei und prallt am nächsten ab.

**0.0.131 · [Breite Kurven und Abzweige](reports/0.0.131/README.md)** – Die Gegner können auf breiten Fahrbahnen über die berechnete Torbreite hinaus driften. Die Höhe kommt bei durchgehendem Bodenkontakt aus den vier Messpunkten. An Gabelungen zählt für die Wegzuordnung der tatsächlich befahrene Arm.

**0.0.130 · [Leitplanken beim Fahren](reports/0.0.130/README.md)** – Auf den sieben Klassikstrecken können Spieler und Gegner bei Bodenkontakt alle 1/72 Sekunden an der Bande abprallen. Auf Island werfen aktive Geysire die Wagen in einen Salto. Die aufsteigenden Kugeln im Vulkan lösen bei Berührung eine Explosion aus.

**0.0.129 · [Landung und Bandenkontakt](reports/0.0.129/README.md)** – Die Gegner behalten nach dem Aufsetzen für vier Bodenmessungen ihren bisherigen Streckenabschnitt für die Lenkung. Beim Nachfedern können sie bis zur Leitplanke rutschen und dort abprallen.

**0.0.128 · [Gegner im Flug und Vulkansprung](reports/0.0.128/README.md)** – Gegner berechnen im Flug weiter Gas und Fahrbahnseite. Auf Island prüft der Schulbus beide Vulkankugeln beim Aufstieg und die freie Landung zwischen ihnen.

**0.0.127 · [Lenken nach Fahrzeugkontakten](reports/0.0.127/README.md)** – Gegner beurteilen die Positionen nach der Bewegung und den Zusammenstößen des gesamten Feldes. Der neue Lenkwinkel wirkt erst im folgenden Bewegungsschritt.

**0.0.126 · [Wegwahl vor Abkürzungen](reports/0.0.126/README.md)** – Gegner können sich vor einer Gabelung noch umentscheiden. Am gemeinsamen Eingang zählt die zuletzt gemessene Fahrbahnseite, solange die Strecke keinen festen Weg vorgibt. Das gilt auch für die automatische Ehrenrunde.

**0.0.125 · [Rückkehr auf die Hauptstrecke](reports/0.0.125/README.md)** – Die Gegner zielen nach einer Abkürzung auf die Streckentore der Windows-Fassung. Auch bei der automatischen Ehrenrunde gelten die Richtungen beider Fahrwege und die besonderen Zielpunkte vor der Ziellinie.

**0.0.124 · [Lenkung an Gabelungen](reports/0.0.124/README.md)** – Vor einer Abzweigung orientieren sich Gegner an beiden äußeren Fahrbahnrändern. Bei sehr kurzer Sicht lenken sie zum zweiten Streckentor und wählen das Tempo nach dem ersten.

**0.0.123 · [Kurven und Sprünge über das Ziel](reports/0.0.123/README.md)** – Die Gegner und der Wagen bei der Ehrenrunde wechseln den Streckenabschnitt, sobald beide hinteren Messpunkte übereinstimmen. Wer durch das Ziel springt, bekommt die Runde bereits in der Luft gutgeschrieben und landet anschließend.

**0.0.122 · [Ehrenrunde](reports/0.0.122/README.md)** – Bei der Siegerehrung fährt der eigene Wagen automatisch nach Sichtweite, Kurven und Tempovorgaben. Der Motor dreht wieder mit. Zeiten, Platzierungen und Punkte bleiben erhalten.

**0.0.121 · [Meisterschaft zu zweit](reports/0.0.121/README.md)** – Nach der letzten Gesamtwertung zeigt das Spiel beide Fahrer mit Kürzel, Gesamtplatz und Punkten. Für die ersten drei Plätze gibt es die Pokale der gewählten Klasse. Enter führt zurück ins Hauptmenü.

**0.0.120 · [Bremsen nach der Ziellinie](reports/0.0.120/README.md)** – Wer zuerst ins Ziel fährt, rollt länger unter Gas weiter. Bei sechs Wagen wartet der Sieger zwei Sekunden bis zum Bremsen. Der letzte Wagen bremst beim nächsten Schritt.

**0.0.119 · [Lenkung beim Richtungswechsel](reports/0.0.119/README.md)** – Die Lenkung verwendet denselben Geschwindigkeitswert wie der Motor. Beim Gasgeben aus der Rückwärtsfahrt folgen Schulbus und Monstertruck der aufgezeichneten Kurve genauer. Die Vorderräder zeigen den Einschlag schon beim Lenkbefehl.

**0.0.118 · [Vulkansprung und Rückwärtsgang](reports/0.0.118/README.md)** – Auf Island prüfen neue Fahrversuche beide Vulkankugeln und den freien Sprung dazwischen. Die Automatik löst die Bremse beim Wechsel in den Rückwärtsgang jetzt zum selben Zeitpunkt wie der Motorbefehl.

**0.0.117 · [Lenkung und Bremsweg](reports/0.0.117/README.md)** – Die Lenkung reagiert nach der nächsten Eingabeabfrage. In der ersten Rechtskurve in Kanada kommt der Monstertruck bei der aufgezeichneten Lenkbewegung wieder ohne Bandenkontakt durch. Bei blockierten Rädern folgt der Bremsweg der Rutschrichtung.

**0.0.116 · [Splitter und Staub](reports/0.0.116/README.md)** – Beim Salto durch Geysir oder Blitz fliegt ein einzelner Splitter vom Wagen. Eine Vulkankugel löst im Sprung eine Explosion mit Rücksetzung aus. Harte Zusammenstöße und der Wirbelsturm haben eigene Splitter und Rauchspuren.

**0.0.115 · [Antrieb und Kamera beim Salto](reports/0.0.115/README.md)** – Bei einem Geysir- oder Blitztreffer läuft die Nitroladung weiter. Ein kopfüber fliegender Wagen behält seine Fahrtrichtung für Motor und Zielkamera.

**0.0.114 · [Polizeisirene beim Nitro](reports/0.0.114/README.md)** – Beim Enforcer sind zwei leicht gegeneinander verstimmte Sirenen zu hören. Die zweite wiederholt sich einmal und klingt auch beim Wechsel der Zielkamera weiter.

**0.0.113 · [Motorkraft und Anfahrt zur Schanze](reports/0.0.113/README.md)** – Die Motorkraft wirkt im nächsten Bewegungsschritt. Die Bodenmessung läuft an der Schanze ohne Unterbrechung weiter. Beim knappen Sprung in der Karibik erreicht der Coop mit 43 m/s Anlauf jetzt bei 72 und 120 Hz das andere Ufer.

**0.0.112 · [Absprung und erster Bodenkontakt](reports/0.0.112/README.md)** – An der Schanzenkante fährt der Wagen ohne einen verlorenen Physikschritt weiter. In Kanada schafft der Schulbus auf „Anfänger“ den Sprung über die Querstraße in den Vergleichsfahrten nur mit rechtzeitigem Nitro.

**0.0.111 · [Steigungen und Landungen am Gegenhang](reports/0.0.111/README.md)** – Die Neigung der Straße beeinflusst den zurückgelegten Weg auch abseits der Schanzen. In Brasilien fängt die ansteigende Straße den Wagen nach einer Kuppe wieder auf.

**0.0.110 · [Dampf auf Island](reports/0.0.110/README.md)** – Die fünf Geysire stoßen kleinere Dampfwolken aus. Ihre Größe richtet sich wie in der Windows-Fassung nach Entfernung und Auflösung. Der Geysir löst einen Salto aus, eine Vulkankugel eine Explosion.

**0.0.109 · [Geysire und Vulkansprung](reports/0.0.109/README.md)** – Auf Island löst ein aktiver Geysir einen Salto aus. Wer beim Sprung über den Vulkan eine der beiden Kugeln trifft, explodiert. In Brasilien landen die Gegner auch weit unten im Gefälle.

**0.0.108 · [Freie Fahrt im Einzelspielermenü](reports/0.0.108/README.md)** – Unter „Einzelspieler“ steht „Freie Fahrt“ direkt nach „Verfolgermodus“. Du wählst aus allen elf Wagen und sieben Strecken.

**0.0.107 · [Rundenzahl und höhere Auflösungen](reports/0.0.107/README.md)** – Wähle „Runden“ mit ↑ und ↓ und ändere die Anzahl mit ← und →. In den Grafikoptionen stehen vier neue Auflösungen bis 2560 × 1440 zur Wahl. Mip-Mapping nutzt auf allen sieben Strecken kleinere Texturstufen.

**0.0.106 · [Ton auf der Ziellinie und Rückprall am Gefälle](reports/0.0.106/README.md)** – Dein Motor bleibt beim Ausrollen hörbar. Erst beim Kamerawechsel übernimmt der nächste Wagen. Auf der großen Regenwaldschanze können Gegner nach der Landung mehrmals abheben.

**0.0.105 · [Mit Gas über die Schanze](reports/0.0.105/README.md)** – Spieler und Gegner legen an der Schanze abhängig von Steigung und Querneigung weniger waagerechten Weg zurück. Der Antrieb bleibt bis zum Ende des letzten Bodenschritts wirksam.

**0.0.104 · [Regenwaldschanze und Sicht auf den Wagen](reports/0.0.104/README.md)** – Motor und Nitro laufen während des Sprungs weiter. In der Karibik flimmern die Wegweiser nicht mehr, der Monstertruck steht höher auf seinen Rädern und in Klassik bleiben Brücken und Nebel vor dem Wagen geschlossen.

**0.0.103 · [Ton der Zielkamera](reports/0.0.103/README.md)** – Nach deiner Zieleinfahrt hörst du den Wagen, dem die Kamera folgt. Mit jedem Wechsel ändern sich Motor, Reifen und Fahrtwind. Nach dem letzten Wagen kehrt Ruhe ein.

**0.0.102 · [Zieleinlauf und Gelände](reports/0.0.102/README.md)** – Die Meisterschaft zeigt auch mit gespeichertem Spielerkürzel alle Platzierungen, Zeiten und Punkte. In Kanada schließen zusätzliche Dreiecke die Spalten an der Holzrampe und am Feld. Die Wasserfläche in der Karibik reicht weiter.

**0.0.101 · [Ausrollen vor dem Sprung](reports/0.0.101/README.md)** – Wer vor einer Schanze vom Gas geht, rollt auf steilen Rampen etwas kürzer. Die Messpunkte unter dem Wagen folgen beim Abheben dem zeitlichen Ablauf der Windows-Fassung.

**0.0.100 · [Aufprall am Gegenhang](reports/0.0.100/README.md)** – Spieler und Gegner prüfen an steilen Landekanten, ob die Vorderachse bereits über die Straße reicht. Wenn das Heck noch am Fels aufsetzt, entscheidet zuerst die Höhe vor der Vorwärtsbewegung.

**0.0.99 · [Gelände und Radkästen](reports/0.0.99/README.md)** – Die rote Halle am kanadischen Bahnübergang hat eine Rückwand. Auf allen sieben Strecken schließen neue Dreiecke schmale Spalten. Die elf Karosserien sitzen etwas höher über den Originalrädern.

**0.0.98 · [Mit dem Schulbus knapp über die Kreuzung](reports/0.0.98/README.md)** – An der ersten Schanze in Kanada kann das Heck noch am Fels hängen bleiben, wenn die Front schon die obere Fahrbahn erreicht. Die Tests vergleichen auch einen späten und einen etwas früheren Nitro-Einsatz mit der Windows-Fassung.

**0.0.97 · [Kurze und schräge Sprünge über die Kreuzung](reports/0.0.97/README.md)** – Die Landung auf der unteren Straße und ihrer Böschung folgt bei Spieler und Gegnern den vier Messpunkten der Karosserie. In Kanada explodiert der Schulbus beim schrägen Anflug jetzt am gemessenen Ort.

**0.0.96 · [Schulbus an der kanadischen Kreuzung](reports/0.0.96/README.md)** – Die Sprungtests vergleichen die Landung auf der unteren Straße, den Aufprall am Gegenhang und den weiten Sprung mit Nitro mit der Windows-Fassung. Auf schrägen Landeflächen bleibt der Boden zwischen zwei Messungen erreichbar.

**0.0.95 · [Karosserien und Räder](reports/0.0.95/README.md)** – Die elf Klassikfahrzeuge verwenden im Rennen die Radpositionen der Windows-Fassung. Im Duell siehst du auch die Lenkbewegungen des anderen Fahrers. Mit **G** kannst du in der freien Fahrt alle Reifen aus der Nähe ansehen.

**0.0.94 · [Kamera für die drei Grafikmodi](reports/0.0.94/README.md)** – Die Klassik-Kamera berücksichtigt die in der Windows-Fassung gemessene Brennweite und den Abstand für die gewählte Auflösung. Der Rückblick, die Zielansichten und beide Spieler im Splitscreen verwenden dieselbe Projektion. Die Minimap bleibt sichtbar.

**0.0.93 · [Zielwertung im Zeitrennen](reports/0.0.93/README.md)** – Die Zielkamera zeigt deine Zeit und die des Geisterwagens. Auch bei einer neuen Bestzeit bleibt die vorige Fahrt zum Vergleich sichtbar. Mit **J** startest du erneut, mit **N** kehrst du ins Menü zurück.

**0.0.92 · [Geisterwagen im Zeitrennen](reports/0.0.92/README.md)** – Der Geist folgt der besten Gesamtfahrt über alle Runden. Godot liest und schreibt GST-Dateien. Die Windows-Fassung hat eine in Godot gefahrene Drei-Runden-Zeit auf Moosejaw Falls übernommen.

**0.0.91 · [Meisterschaft und gemeinsame Pause](reports/0.0.91/README.md)** – Jede Klasse hat ihre eigene Streckenfolge. Im Splitscreen zeigt die Pause die übrigen Reifen. Erst die Bestätigung mit **J** oder **A** am Controller verbraucht einen Versuch.

**0.0.90 · [Vier Rennmodi im Splitscreen](reports/0.0.90/README.md)** – Im lokalen Mehrspieler-Menü könnt ihr Meisterschaft, Einzelrennen, Zeitrennen und Verfolgermodus wählen. Nach beiden Zieleinläufen folgt die gemeinsame Ergebnisansicht mit Minimap.

**0.0.89 · [Splitscreen mit sechs Wagen](reports/0.0.89/README.md)** – Spieler 1 fährt rechts, Spieler 2 links. Vier KI-Fahrer treten gegen euch an. Jede Ansicht zeigt die eigene Platzierung und alle sechs Wagen auf der Minimap.

**0.0.88 · [Aufholhilfe](reports/0.0.88/README.md)** – Wer zurückliegt, bekommt beim Gasgeben mehr Antriebskraft. Die Platzierung zählt etwa alle fünf Sekunden. Beim Rückwärtsrutschen entscheidet die Bewegung der Hinterachse über die Motorkraft.

**0.0.87 · [Startturbo](reports/0.0.87/README.md)** – Drücke **Shift** in der ersten Viertelsekunde nach Grün für den stärkeren Start. Hältst du die Taste schon vorher, hörst du ein Klicken und startest mit dem normalen Turbo.

**0.0.86 · [Gas und Bremse zusammen](reports/0.0.86/README.md)** – Bei Handschaltung hält die Bremse den Wagen fest. Bleibt das Gas gedrückt, zieht der Wagen beim Lösen der Bremse sofort an.

**0.0.85 · [Lichtschein in Tokyo Bullet](reports/0.0.85/README.md)** – Die 17 Lichter an der Japan-Strecke verwenden die im Windows-Vergleich bestätigte Grafik. Im Godot-Projekt lassen sie sich unter `Flares` verschieben.

**0.0.84 · [Gelände an den Sprungstellen](reports/0.0.84/README.md)** – Die breite Kamera zeigt hinter den Baumkronen und Felsen wieder Gelände. Die dunklen Stellen am Krater und auf der japanischen Brücke bleiben deckend.

**0.0.83 · [Sprünge am Gefälle](reports/0.0.83/README.md)** – Die Rampen übernehmen die Abwärtsbewegung der Anfahrt. Beim Rückprall in Brasilien richtet sich die Flugbahn schrittweise an der Straße aus.

**0.0.82 · [Auspuffrohre für Smoke](reports/0.0.82/README.md)** – Der Lkw trägt in der Fahrzeugauswahl dieselben beiden Auspuffrohre wie im Rennen.

**0.0.81 · [Landungen in der Kurve](reports/0.0.81/README.md)** – Die vier Fahrzeugecken bestimmen die Landung. Beim Abprall an der Bande ändern sich Geschwindigkeit und Drehung innerhalb des laufenden Physikschritts.

**0.0.80 · [Fahrzeugkanten und Wasserturm](reports/0.0.80/README.md)** – Zug, Traktor und weitere Hindernisse reagieren auf die Fahrzeugkanten. Die Holzstreben in Gold Rush verdecken den Hintergrund nur dort, wo Holz zu sehen ist.

**0.0.79 · [Reifen, Warnlichter und Verkehr](reports/0.0.79/README.md)** – Die Hütchen blinken versetzt. Traktor und Lokfront lösen bei Kontakt die Explosion aus. Die Lücken an der kanadischen Gabelung und an den Feldern sind geschlossen. Sechs neue Rollgeräusche unterscheiden die Beläge.

**0.0.78 · [Steine auf der USA-Strecke](reports/0.0.78/README.md)** – Die elf verschiebbaren Steine liegen auch nach einem Treffer mit ihrer tatsächlichen Form auf der Straße auf.

**0.0.77 · [Wetter und Hütchen](reports/0.0.77/README.md)** – Auf Yodel Peaks schneit es, in Kanada regnet es. Reifen wirbeln Spritzwasser auf. Getroffene Hütchen fliegen weiter, prallen ab und bleiben liegen. Auf den sieben Karten sind 338 schmale Spalten geschlossen.

**0.0.76 · [Felskanten und Hovercrafts](reports/0.0.76/README.md)** – Die Karibikschanze fängt seitliche Sprünge über dem Wasser ab. Ein Treffer am Felsen löst den Absturz aus. Die Böden der Hovercrafts und vier offene Reifen sind geschlossen.

**0.0.75 · [Geräusche](reports/0.0.75/README.md)** – Ist das Nitro wieder voll, hörst du den Bereitschaftston. Hinzu kommen Geräusche beim Landen und an 105 Stellen auf den sieben Kursen.

**0.0.74 · [Landekurve in Kanada](reports/0.0.74/README.md)** – Bei langen Turbosprüngen kann die Leitplanke den Wagen bereits in der Luft ablenken. Gegner drehen sich beim Aufsetzen weniger stark.

**0.0.73 · [Verfolgermodus](reports/0.0.73/README.md)** – Die linke Leiste zeigt alle aktiven Wagen. Sobald nur ein Fahrer eine Runde zurückliegt, scheidet er aus. Nach deinem Ausscheiden folgt die Kamera dem Schlusslicht. Die Platzierung füllt sich von unten nach oben.

**0.0.72 · [Schalten an der Startampel](reports/0.0.72/README.md)** – Du kannst schon vor Grün schalten. In der Automatik bleibt beim Ausrollen der Rückwärtsgang eingelegt, bis du mehr als halbes Gas gibst. Gangwechsel sind mit dem lokal importierten Schaltton hörbar.

**0.0.71 · [Deutsche Optionen](reports/0.0.71/README.md)** – Die sieben Einträge für Spiel, Grafik, Ton, beide Spieler und die beiden Rückfragen sind erreichbar. Du kannst Tasten neu belegen, manuell schalten und die 3D-Auflösung reduzieren. Die Minimap bleibt sichtbar.

**0.0.70 · [Wagen und Strecken](reports/0.0.70/README.md)** – Mit ← und → wählst du den Wagen, mit ↑ und ↓ die Strecke. Die Vorschau zeigt die drehenden Menümodelle und ihre Leistungsbalken. Rundenzahl und Klasse stehen unter „Optionen“. Mit F bleibt die freie Fahrt für alle Fahrzeuge und Kurse offen.

**0.0.69 · [Rekorde](reports/0.0.69/README.md)** – Die Rekordtafeln zeigen für alle sieben Strecken die fünf besten Gesamtzeiten und Rundenzeiten. Neue Rekorde werden nach drei vollständigen Runden im Godot-Spielstand gespeichert.

**0.0.68 · [Zieleinlauf und Hauptmenü](reports/0.0.68/README.md)** – Die Frontkamera bleibt auch beim Überholen bis zum Ziel beim selben Wagen. Die Platzierung zeigt alle bereits angekommenen Fahrer. Das deutsche Hauptmenü und die Rennmodi verwenden den animierten Hintergrund. **F** öffnet die freie Fahrt.

**0.0.67 · [Pausenmenü](reports/0.0.67/README.md)** – **Esc** oder **P** hält das Rennen an. Die Pause zeigt die verbleibenden Reifen der Meisterschaft. Bestätige Neustart oder Beenden mit **J**. Mit **N** kehrst du zur Pause zurück.

**0.0.66 · [Siegerehrung](reports/0.0.66/README.md)** – Bestätige den letzten Gesamtstand mit **Enter**. Dein Wagen fährt während der Pokalübergabe selbstständig weiter. Nach Gold ist im Menü die nächste Klasse ausgewählt.

**0.0.65 · [Wiederholung und Spielende](reports/0.0.65/README.md)** – Wer in der Meisterschaft ab Platz vier ankommt, kann „Nochmal“ oder „Beenden“ wählen. Die Reifen zeigen die verbleibenden Versuche. Bei einer weiteren verpassten Qualifikation ohne Reserve erscheint „Game Over“.

**0.0.64 · [Meisterschaft und Punkte](reports/0.0.64/README.md)** – Die Zielzeiten erscheinen mit jeder Ankunft. **Enter** zeigt die Streckenpunkte und bei einer Platzierung unter den ersten drei den Gesamtstand. Beim nächsten Rennen startet der Sieger hinten. Für die Serie hast du drei zusätzliche Versuche.

**0.0.63 · [Zielkamera und Platzierungen](reports/0.0.63/README.md)** – Die Kamera zeigt den nächsten Wagen von vorn. Die Platzierung wächst mit jedem Zieleinlauf. Nach dem letzten Wagen schaltet die Ansicht nach oben und in der Meisterschaft erscheint der Punktestand.

**0.0.62 · [Ausrollen und Streckenergebnisse](reports/0.0.62/README.md)** – Die Wagen rollen im Ziel aus. Im Einzelrennen zeigt die Tabelle die sechs Zeiten mit den Fahrzeugabzeichen und Kürzeln der deutschen Fassung. Später eintreffende Wagen erhalten ihre eigene Zielzeit.

**0.0.61 · [Rundenzeiten und Zieleinlauf](reports/0.0.61/README.md)** – Die Zeiten aller drei Runden bleiben im Ziel sichtbar. Für die ersten drei Plätze erscheinen die Siegerkränze. Mit **J** startest du das Einzelrennen erneut, mit **N** kehrst du zur Auswahl zurück.

**0.0.60 · [Rundenzählung und Platzierung](reports/0.0.60/README.md)** – Die Fahrbahnkontakte bestimmen den Zieleinlauf. Für die Platzierung zählen die gefahrenen Runden, der Abschnitt und bei Gleichstand die Zeit im Abschnitt. Auch die Nebenwege sind erfasst.

**0.0.59 · [Rennstart und Streckenhinweise](reports/0.0.59/README.md)** – Die sieben Kurse liefern Kurvenpfeile und Warnzeichen direkt an das HUD. Ein blinkender Pfeil markiert den eigenen Wagen vor dem Start. Die Uhr läuft ab Grün.

**0.0.58 · [Streckenkarten und überlagerte Effekte](reports/0.0.58/README.md)** – Die Karte aus der Streckenauswahl zeigt im Rennen, in der freien Fahrt und im Duell die Fahrzeugpositionen. Die Nitrosterne starten am Heck des jeweiligen Wagens. Licht, Feuer, Nebel und Rauch berücksichtigen die Farben der darunterliegenden Teilchen.

**0.0.57 · [Instrumentenglas und Turboanzeige](reports/0.0.57/README.md)** – Tacho und Turboanzeige verwenden die Farbtabelle der jeweiligen Strecke. Im lokalen Grafikatlas kannst du die Füllung unter dem Glas verändern und die Explosion auf verschiedenen Hintergründen prüfen.

**0.0.56 · [Explosionen, Polizeilicht und Nebel](reports/0.0.56/README.md)** – Die Ränder der Feuerbälle reagieren auf die Farbe darunter, auch wenn sie sich überlagern. Der Enforcer wechselt zwischen acht Lichtbildern. Im lokalen Grafikatlas kannst du die Effekte auf allen sieben Strecken vergleichen.

**0.0.55 · [Reifen, Nitro und Streckengrafik](reports/0.0.55/README.md)** – Die Spuren folgen der Breite jedes Reifens. Beim Anfahren und Bremsen steigen kleine Wolken auf. Alle elf Wagen haben eigene Nitrogeräusche. In Österreich bleibt das Schild an der Schneewand lesbar.

**0.0.54 · [Klippen, Rückprall und rollende Brocken](reports/0.0.54/README.md)** – In Moosejaw Falls kannst du bei den Hütchen an der oberen Straße über den Rand fahren. Auf dem Gefälle in Lost Ruins federt der Schulbus nach dem Sprung sichtbar hoch. Felsen und Schneebrocken behalten beim Rollen ihre Form.

**0.0.53 · [Feuerbälle, Splitter und Rauch](reports/0.0.53/README.md)** – Bei einem Zugtreffer fliegen 15 Splitter vom Wagen weg. Die Splitter ziehen kleine Feuerbälle hinter sich her. Beide Spieler sehen im Duell dieselbe Explosion aus ihrer Perspektive. Die Farben von Feuer und Rauch stammen aus den Schattierungstabellen der Strecke.

**0.0.52 · [Zugkreuzung und Vulkane](reports/0.0.52/README.md)** – In Kanada kannst du mit der Stoßstange dicht am Zug vorbeifahren. Für einen Treffer zählt die Wagenmitte. Auf Island steigt nach jedem Ausbruch noch Rauch auf, wenn die Lava bereits ungefährlich ist.

**0.0.51 · [Salto, Wirbelsturm und bewegliche Hindernisse](reports/0.0.51/README.md)** – Wer bei voller Fahrt vom Blitz getroffen wird, kann im Salto andere Autos treffen und über die Fahrbahn hinausfliegen. Auf Gold Rush kreuzt der Wirbelsturm jetzt auf Fahrbahnhöhe den Weg. Seine Böen drehen und heben jeden Wagen unterschiedlich stark.

**0.0.50 · [Gegner und Fahrzeugkontakte](reports/0.0.50/README.md)** – Die Gegner bewegen sich mit 72 Schritten pro Sekunde. Beim Überholen behalten sie ihre ursprüngliche Reihenfolge in der Physikberechnung. Dadurch bleiben die Kontakte im Startfeld auch bei unregelmäßigen Zeitschritten gleich.

**0.0.49 · [Kuppen und Leitplanken](reports/0.0.49/README.md)** – Auf der ersten kanadischen Kuppe kann der Bus mit Turbo abheben. An der Kurvenaußenseite fängt ihn die Leitplanke auch in der Luft ab. Die Höhe und der Zeitpunkt des Absprungs hängen von der Anfahrt und dem Fahrbahnprofil ab.

**0.0.48 · [Drift und Drehung bei Sprüngen](reports/0.0.48/README.md)** – Wer seitlich von einer Rampe abhebt, rutscht auch im Flug weiter. Die Gegner zielen beim Abheben nicht mehr automatisch auf die Landestelle. Nach einer harten Landung federn sie kurz hoch.

**0.0.47 · [Kurvenfahrt und Rückwärtsgang der Gegner](reports/0.0.47/README.md)** – Die Gegner lenken über die Vorderräder, rutschen bei zu hohem Tempo zur Kurvenaußenseite und setzen bei einer Blockade mit Gegenlenkung zurück.

**0.0.46 · [Gegner in Kurven und an Gabelungen](reports/0.0.46/README.md)** – Die Gegner nehmen vor Kurven Gas weg und zielen vor Abzweigungen früher auf ihre Straßenhälfte. Beim Ausweichen zählt der Winkel von der eigenen Vorderachse zur Hinterachse des nächsten Wagens.

**0.0.45 · [Bremsen in der Kurve](reports/0.0.45/README.md)** – Bei blockierten Rädern dreht sich der Wagen mit dem seitlichen Rutschen weiter. Beim Ausrollen und Bremsen wirken Steigung und Querneigung. Wer die Bremse gedrückt hält, wechselt bei niedrigem Tempo in die Rückwärtsfahrt.

**0.0.44 · [Reifenhaftung bei Belagwechseln](reports/0.0.44/README.md)** – Fährt der Bus in Österreich mit einer Ecke auf den glatten Abschnitt, ändert sich die Haftung schon vor der nächsten Achse. Die fünf Gegner haben jetzt eigene Werte für die Seitenführung je Fahrzeug und Klasse.

**0.0.43 · [Fahrbahnen über und unter dem Wagen](reports/0.0.43/README.md)** – An Rampen und bei der Landung prüft die Klassikfassung alle vier Fahrzeugecken im Höhenraster der Originalstrecke. So kann sie am selben Ort eine Brücke von der Straße darunter unterscheiden. Beim Umbau einer Strecke lässt sich das Raster abschalten.

**0.0.42 · [An Leitplanken entlanggleiten](reports/0.0.42/README.md)** – Bei einem schrägen Treffer behält der Wagen sein Tempo entlang der Bande. Triffst du sie mit der Fahrzeugecke, dreht er sich. Der Effekt gilt auch beim Landen und für die Gegner. In Japan folgen die Gegner am Ende der geteilten Straße ihrer jeweiligen Fahrbahn.

**0.0.41 · [Plattgedrückt und wieder aufgesprungen](reports/0.0.41/README.md)** – Felsbrocken in Gold Rush und Lost Ruins können den Wagen plattdrücken. Dasselbe passiert, wenn ein anderer Wagen direkt auf ihm landet. Die Lenkung ist rund 2,76 Sekunden vertauscht. Sobald Platz ist, springt der Wagen wieder auf.

**0.0.40 · [Zusammenstöße im Rennen](reports/0.0.40/README.md)** – Wer ein anderes Auto seitlich am Heck erwischt, bringt beide Wagen ins Drehen. Bei einem harten Treffer fliegen sechs Splitter und du hörst zusätzlich Metall scheppern. Der Stoß allein löst keine Explosion aus.

**0.0.39 · [Motoren und Drehzahlmesser](reports/0.0.39/README.md)** – Gib schon vor Grün Gas und beobachte den Zeiger. Die Drehzahl fällt beim Hochschalten, die Motoren der anderen Wagen werden mit wachsendem Abstand leiser. Alle elf Fahrzeuge verwenden ihre beiden Originalaufnahmen und die Kurven aus ENGINE.INF.

**0.0.38 · [Reifengeräusche und Spuren](reports/0.0.38/README.md)** – Auf dem Schotter von Moosejaw Falls klingt der Wagen anders als auf dem Asphalt von Tokyo Bullet. Beim kräftigen Anfahren, Driften und Bremsen hörst du die Originalgeräusche und siehst die Spuren der Hinterräder.

**0.0.37 · [Kamera und Rennstart](reports/0.0.37/README.md)** – Die Kamera sinkt vor dem Start auf den Wagen zu und dreht in Kurven verzögert mit. Welche Höhe sie ansteuert, hängt auch vom Streckenabschnitt ab. Die Originalampel schaltet über Rot und Rot-Gelb auf Grün. Die Minikarte bleibt sichtbar.

**0.0.36 · [Wellen, Wirbelsturm und Licht](reports/0.0.36/README.md)** – Zwischen den Brückenteilen in der Karibik siehst du den Meeresgrund durch die bewegten Wellen. Die Wellen wechseln wie in der Windows-Fassung 18-mal pro Sekunde. Auch der Wirbelsturm in den USA und die Lichtflächen in Japan verwenden jetzt die Farbtabellen der jeweiligen Strecke.

**0.0.35 · [Wasserunfälle](reports/0.0.35/README.md)** – Wer in der Karibik den Sprung ins Wasser macht, sieht die weiße Gischt und hört den Originalton. Die Gischt ist auch bei Gegnern und in beiden Ansichten des lokalen Duells sichtbar. Bei der Rückkehr berücksichtigt Godot die Rundung an Dreieckskanten.

**0.0.34 · [Rückkehr nach einem Unfall](reports/0.0.34/README.md)** – Nach der Explosion folgt die Kamera dem Weg zum Rücksetzpunkt. Blaue Sterne kündigen den Wagen an, der auf die Straße fällt. Wer die kanadische Holzrampe verfehlt, kommt wieder auf die obere Strecke. Die Gegner warten, wenn ein anderer Wagen gerade am selben Punkt erscheint.

**0.0.33 · [Gegner an Sprungschanzen](reports/0.0.33/README.md)** – Auch die fünf Gegner können einen Sprung zu kurz nehmen, in der Luft einen anderen Wagen streifen oder mit Turbo weit über die Landekante hinausfliegen. Verfehlt ein Gegner die Fahrbahn, siehst du die Explosion. Er startet hinter der Lücke wieder auf seinem Streckenarm. Die Minikarte bleibt sichtbar.

**0.0.32 · [Leitplanken und Landungen](reports/0.0.32/README.md)** – Der Schulbus kann in Kanada schon vor dem Aufsetzen mit der Front an der Leitplanke entlanggleiten. Bei kurzen Sprüngen in den USA erkennt das Spiel den Felsen auch dann, wenn die Fahrbahn bereits über dem Fahrzeugboden liegt. Die Minikarte bleibt sichtbar.

**0.0.31 · [Anfahrt und Absprung](reports/0.0.31/README.md)** – Die Klassikfahrzeuge messen die Fahrbahn an vier Punkten der Karosserie. Solange das Heck noch auf der Rampe steht, kann der Wagen weiter beschleunigen oder ausrollen. Vor allem in Österreich und auf Island lohnt es sich, das Gas bis zum Absprung zu halten.

**0.0.30 · [Flugbahnen und Kanten](reports/0.0.30/README.md)** – Die Klassikfahrzeuge übernehmen den Anstieg der Rampe an den Rädern. Während des Sprungs senkt sich die Nase und der Wagen kann sich weiterdrehen. Gas bis zur Kante halten, besonders in Brasilien und Japan. Die Minikarte bleibt sichtbar.

**0.0.29 · [Lenkung und Reifenhaftung](reports/0.0.29/README.md)** – Die Klassikfahrzeuge lenken je nach Tempo, Radposition und Belag unterschiedlich ein. Mit schnell drehenden Wagen vor dem Kurvenausgang loslassen. Leichte Wagen verlieren beim Ausrollen vor einer Rampe mehr Tempo als der Schulbus.

**0.0.28 · [Automatik und Rennstart](reports/0.0.28/README.md)** – Die Klassikfassung übernimmt die Rennklasse aus dem lokalen Profil. Startaufstellung und Motorleistung der Gegner hängen von der Klasse ab. Die Automatik schaltet nach 31 aufeinanderfolgenden Vergleichen der Zugkraft. Die Minimap bleibt sichtbar.

**0.0.27 · [Turbo und Gegnerantrieb](reports/0.0.27/README.md)** – Shift bei voller Anzeige antippen. Der Turbo zieht den Wagen auch aus dem Stand und lädt je nach Modell unterschiedlich schnell nach. Die Gegner prüfen vor dem Zünden, wie weit sie durch die nächsten Kurven sehen können.

**0.0.26 · [Gegner auf Nebenwegen](reports/0.0.26/README.md)** – An der ersten Gabelung in Kanada teilt sich das Feld je nach Fahrspur und Wegwahl auf. Die Platzierung berücksichtigt beide Wege. Auch die Gegner nutzen die Sprünge auf Island. Die Minimap bleibt sichtbar.

**0.0.25 · [Felsen und Unterführungen](reports/0.0.25/README.md)** – Wer in Kanada den Sprung über die untere Straße verfehlt, kann am Felsen abgleiten oder unten aufschlagen. Nach der Explosion erscheinen blaue Sterne am Wagen. Der untere Weg bleibt frei befahrbar.

**0.0.24 · [Flugbahn und Landung](reports/0.0.24/README.md)** – Vor dem Wasserfall in Kanada gerade ausrichten und Tempo halten. Die elf Rampen übernehmen Geschwindigkeit, Richtung und Neigung der Fahrbahn. Wer zu langsam ist oder schräg abspringt, kann die Gegenseite verfehlen. Gang und Turboladung bleiben beim Aufsetzen erhalten.

**0.0.23 · [Sprünge auf Abzweigungen](reports/0.0.23/README.md)** – Auf Snake Island kreuzen sich die Sprünge über das Wasser. Yodel Peaks und Cape Thor erhalten je zwei weitere Absprünge. Alle elf Fahrzeuge haben die elf Sprünge auf normalen und gespiegelten Strecken bestanden. Die neue lokale Karte liegt unter `build/strecken/absturz23/index.html`.

**0.0.22 · [Nebenwege und Fahrtrichtung](reports/0.0.22/README.md)** – Die Klassik-Fassung rekonstruiert 15 Abzweigungen aus den lokalen Streckendaten. Nach einer Explosion bleibt der Wagen auf seinem Nebenweg oder kehrt an der Einmündung zur Hauptroute zurück. Die Karte unter `build/strecken/absturz22/index.html` zeigt die neuen Ziele.

**0.0.21 · [Streckenränder und Rückkehr](reports/0.0.21/README.md)** – Die Klassik-Fassung nutzt zusätzliche Begrenzungen aus den SRF-Daten und berechnet die Rückkehr nach einer Explosion aus dem letzten Radkontakt. Bei 8.132 identischen Anfahrten sank die Zahl der Kanten mit Absturz von 285 auf 67. Die neue lokale Karte liegt unter `build/strecken/vergleich21/index.html`.

**0.0.20 · [Absturzstellen auf sieben Strecken](reports/0.0.20/README.md)** – 8.132 Testversuche mit Coop und Schulbus. Die lokale Karte unter `build/strecken/absturz/index.html` zeigt getestete Kanten, Rücksetzpunkte und mögliche Abweichungen zur Windows-Fassung. Die Fahrphysik bleibt auf dem Stand von 0.0.19.

**0.0.19 · [Gewitter, Hindernisse und Fahrspuren](reports/0.0.19/README.md)** – Die Klassik-Fassung zeigt Bremsspuren und goldene Turbosterne. In Kanada entstehen Blitze entlang der Strecke. Island hat fünf zeitversetzt aktive Krater. Der Wirbelsturm in den USA hebt Autos an.

**0.0.18 · [Bodenkontakt an Kuppen](reports/0.0.18/README.md)** – Die Klassik-Wagen folgen der Fahrbahnneigung über Hügel und Gefälle. Die zwei Sprünge in Kanada bleiben erhalten. Bei einer Explosion erscheint die Ursache im Spiel.

**0.0.17 · [Strecke und Fahrzeugkontakte](reports/0.0.17/README.md)** – Die Klassik-Fassung prüft die Fahrbahn unter einem gekippten Auto und die Trefferflächen beweglicher Hindernisse. Im Rennen und Duell hängen Zusammenstöße von Fahrzeugmaßen, Fahrtrichtung und Masse ab.

**0.0.16 · [Klassik-Fahrphysik](reports/0.0.16/README.md)** – Die elf Wagen nutzen ihre eigenen Kennlinien für beide Vorwärtsgänge und den Rückwärtsgang. Der neue Fahrtest prüft die erste Rechtskurve in Kanada, Bremsen, Ausrollen und Turbo.

**0.0.15 · [Eigenständiges Godot-Projekt](reports/0.0.15/README.md)** – Öffne nach der Konvertierung `build/Klassik-Godot/project.godot` in Godot 4.8. F5 öffnet das Spiel. F6 startet die geöffnete Strecke oder das gewählte Auto direkt. Die [Anleitung zum Anpassen](game/classic/README.md) beschreibt Regeln, Fahrzeuge und Strecken.

**0.0.14 · [Klassik und Rennserie](reports/0.0.14/README.md)** – Für die vollständige Windows-Fassung aus dem eigenen Archiv einmal `python3 tools/local_game.py ~/Downloads/BLEIFUSS.FUN.tar.gz` ausführen und danach `build/ignition/Bleifuss-Fun` starten. Die separate Godot-Fassung öffnet mit `godot --path game -- --import --serie` das Rennmenü mit vier Einzelspielermodi. [Einrichtung und Steuerung](game/README.md#klassik-und-rennserie).

**Freie Fahrt mit importierten Strecken und Fahrzeugen** – Mit dem [lokalen Import](game/README.md#strecken-importieren) kannst du sieben Strecken aus einem bereitgestellten LEVELS-Archiv befahren. Nach dem Import öffnet **9** im Rennmenü die Strecken. **M** zeigt die Übersicht. Mit dem optionalen [Fahrzeugimport](game/README.md#fahrzeuge-importieren) stehen elf weitere Wagen zur Wahl. **C/V** wechselt den Wagen, **G** zeigt ihn von allen Seiten. [Fahrtabellen, bewegliche Hindernisse und Wetter](reports/0.0.13/README.md)

Für die freie Fahrt wählst du 6 oder 7, für das Prüfgelände 1–5. F1–F3 wechseln dort den Wagen. Esc öffnet die Steuerung und Fahrhilfen.

## Einstieg

1. ZIP in ein eigenes, beschreibbares Verzeichnis entpacken. Diesen Ordner in Codex öffnen. Beim Einfügen in ein bestehendes Repository eigene Dateien wie README.md beibehalten, etwa durch einen separaten Unterordner.
2. Das Grundprojekt unter `game/` ist eingerichtet; [Start und Tests](game/README.md) sind dokumentiert. Die Probe im Unterverzeichnis `probe/` hat ein eigenes project.godot und bleibt unverändert.
3. Am Ende des Auftrags den [Stand](STATUS.md) und die Testergebnisse prüfen. Für weitere Arbeit [FOLGEPROMPT.txt](FOLGEPROMPT.txt) nutzen. Alle 18 Einzelaufträge sind in STATUS.md verlinkt.
4. Der Stand der Abnahme steht in [STATUS.md](STATUS.md). Die [Linux-Demo](game/README.md#linux-demo) enthält drei wählbare Wagen, sieben Bots und acht Extras.

## Arbeitsgrundlage

- [Komplettes Spielkonzept mit Technik, Tests und Quellen](docs/Spielkonzept.md)
- [Datenformat, Regelgrenzen und Formeln](docs/Datenvertrag.md)
- [Katalog für Autos, Strecken, Aufträge, Bauteile, Extras und Cups](design/katalog.json)
- [Koordinaten der ersten Strecke](design/kranbogen.json) und [Streckenplan](docs/Kranbogen.svg)
- [Technikprobe mit Voraussetzungen](probe/README.md)

## Lokal prüfen

Python ab 3.10, nur Standardbibliothek. Unter Windows ist auch `py -3` anstelle von `python` möglich. Godot 4.8-stable als `godot` in PATH oder den Pfad zur Konsolenversion verwenden. Lokales UDP auf 127.0.0.1 muss für die Probe erlaubt sein.

```sh
python -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
```

Der erste Lauf prüft die Entwurfsdaten, der zweite Jolt und ENet unter Laborbedingungen. Weder ein Rennserver im Internet noch ein fertiges Fahrmodell werden gestartet.

## Festlegungen

PC zuerst, Windows und Linux. Eigene Entwürfe für Karosserien, Strecken, Namen, Musik und Bedienoberfläche. Nur nachvollziehbar lizenzierte Abhängigkeiten verwenden. Keine automatische Veröffentlichung. Zielwerte sind zu messen und im Verlauf der Entwicklung nachvollziehbar anzupassen.

## Umsetzung M00

[Spiel starten und Daten importieren](game/README.md) · [Prüfbericht und Renderaufnahme](reports/M00/README.md) · [Abhängigkeiten und Lizenztexte](docs/Abhaengigkeiten.md). Auf diesem Rechner heißen die Python-Befehle `python3`; die elf Tests umfassen die acht mitgelieferten Datenprüfungen und drei zusätzliche Importtests.
