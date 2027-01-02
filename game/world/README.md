# World – Thüringen und Erfurt

Starte Vollquer mit **F5** und wähle **Einzelspieler → WORLD THÜRINGEN**. Ohne [Landespaket](#landespaket-erzeugen) heißt der Eintrag **WORLD ERFURT**. Suche mit **← / →** einen der elf Wagen aus und bestätige mit **Enter**. Die konvertierte Installation übernimmt Fahrzeuge, Instrumente und Tastenbelegung aus Classic oder Eigen. In Eigen stehen bei hohen Auflösungen die HD-Instrumente zur Verfügung.

Für die Wagenwahl im lokalen Import von Version 0.0.359 genügt dieser Befehl im Repository-Hauptordner.

```sh
godot4.8 --path build/Klassik-Godot-359 -- --thueringen
```

Im separaten Prüfgelände öffnet **0** die Testszene ohne Wagenwahl. Sie nutzt den Coop, wenn lokale Fahrzeugdaten vorliegen. Ohne Import stehen dort der Kiesel 73 und die Basisanzeige des Prüfgeländes zur Verfügung.

**0–9** und **L** wählen den Startort. **C** schaltet zwischen der niedrigen Verfolgerkamera und dem Blick von oben um. Mit **WASD** oder den **Pfeiltasten** fährst du. **Shift** zündet den Turbo, die **Leertaste** zieht die Handbremse und **Q** zeigt den Rückblick. **R** setzt den Wagen zum gewählten Start zurück. **Esc** führt zum Einzelspielermenü oder beim Start aus dem Grundprojekt zurück ins Prüfgelände.

Mit **M** pausierst du auf der Karte. Wechsle per Klick oder **Bild ↑ / ↓** zwischen **Erfurt**, **Thüringen 1** und **Thüringen 2**. Die beiden Landesseiten bieten 21 weitere Startorte von Heilbad Heiligenstadt bis Altenburg. Ein Klick auf einen Ort oder die angezeigte Taste startet die Fahrt dort. Während der Fahrt gelten die elf Erfurter Kürzel aus der Tabelle. Zoome mit dem **Mausrad** oder **+ / −**. Ziehe die Karte mit der linken Maustaste oder verschiebe sie mit den **Pfeiltasten**. Mit **M** fährst du am bisherigen Ort weiter.

| Taste | Startort | Test |
| --- | --- | --- |
| 1 | Domplatz | Auf Pflaster wenden und in die Altstadt einfahren |
| 2 | Krämerbrücke | Zwischen den Häusern unter der Ägidienkirche hindurchfahren |
| 3 | Bahnhofstraße | Den eingelassenen Straßenbahngleisen folgen |
| 4 | Juri-Gagarin-Ring | Auf der breiten Fahrbahn über eine Abschnittsgrenze beschleunigen |
| 5 | Gera · Riethstraße | Vom Westufer geradeaus über die Brücke fahren |
| 6 | Bindersleben | Auf der Flughafenstraße starten |
| 7 | Vieselbach | Auf der Erfurter Allee im Osten fahren |
| 8 | Stotternheim | Auf der Friedensallee den Norden erkunden |
| 9 | Molsdorf | Am Schloßplatz im Süden starten |
| 0 | Salinenstraße | Geradeaus über drei Eisenbahngleise fahren |
| L | Leipziger Straße | Geradeaus weiterfahren oder nach rechts in die Greifswalder Straße abbiegen |

## Buslinien auf der Stadtkarte

Drücke **M** und dann **B**. Mit **Bild ↑ / ↓** wechselst du zwischen Linien und Fahrtrichtungen. Probiere etwa die Linie 9 zwischen Daberstedt und Nordbahnhof aus. Klicke einen Halt auf der Karte oder in der Liste an. **Tab** zeigt den nächsten Halt, **Shift + Tab** den vorherigen. Mit dem Mausrad blätterst du in der Liste. **B** bringt dich zur Wahl des Startorts zurück.

Das Landespaket enthält 2.466 Routenvarianten. Bei 1.881 liegen der zusammenhängende Verlauf und die Halte im Ausschnitt. Die separate Erfurter Karte enthält 230 Varianten, davon 77 vollständig. Teilstrecken entstehen etwa durch Linien, die über den Kartenrand hinausführen. Die Daten enthalten auch Baustellen. Fahrpläne und fahrende Busse oder Bahnen gibt es bisher nicht.

## Fahrphysik und Effekte

Alle elf Wagen verwenden in Classic und Eigen dieselben Fahrzeugdaten wie in der freien Fahrt. Motor, Schaltung und Turbo laufen mit 36 Schritten pro Sekunde. Die Fahrphysik ermittelt 72-mal pro Sekunde Höhe und Belag unter jedem Rad. Für Asphalt, Pflaster, Platten, Schotter, Gras und Wasser gelten die Haftwerte der entsprechenden Beläge aus Autobahnland. Das Gas spricht direkt an. Zum Rangieren in engen Gassen kannst du die Taste kurz antippen.

Die Instrumente, das Motorgeräusch und die Schaltgeräusche folgen dem Antrieb des gewählten Wagens. Bei einer Vollbremsung auf dem Domplatz siehst du Spuren und Reifenrauch. Die Optionen für Reifenspuren und Rauch gelten auch hier. In Eigen sind die Räder, Rückleuchten und der räumliche Rauch der Eigenversion aktiv.

Bei einem harten Aufprall auf eine Hauswand können Splitter fliegen. Bleibst du im Wasser oder auf dem Dach liegen, bringt dich die Rückholanimation zum letzten sicheren Straßenabschnitt. **R** führt weiterhin zum gewählten Startort. Am Kartenrand erscheint eine Warnung. Verlässt du die Karte, startest du am gewählten Ort neu.

## Straßen und Brücken

Das Landespaket umfasst die Thüringer Landesfläche mit einem Rand von rund 375 m. Beim Fahren lädt das Spiel die Umgebung des Wagens in Abschnitten von 250 × 250 m von der Festplatte. Das Paket vom 31.12.2026 enthält 268.354 Abschnitte in 63 Regionen und belegt rund **436 MiB**. Die vier zuletzt in den Höhenspeicher aufgenommenen Regionen bleiben verfügbar. Zum Fahren ist keine Internetverbindung erforderlich.

Die mitgelieferte Erfurter Karte umfasst **24 × 22 km** und belegt rund **18 MiB** für 8.448 Abschnitte samt Busnetz und Höhendaten. Mit `--erfurt --world-erfurt-only` kannst du diese Fassung auch bei installiertem Landespaket starten. Die folgenden Einzelzahlen zu Bauwerken, Straßen und Schildern beziehen sich auf diesen Erfurter Ausschnitt.

Die Fahrbahnen folgen dem Gelände und laufen an Kreuzungen zu einer gemeinsamen Fläche zusammen. Gehwege und Bordsteine folgen den Außenkanten. Brücken haben eine eigene Fahrbahn über dem Wasser oder der tiefer liegenden Straße. Auf der Riethstraße greifen die Reifen auf Asphalt, während darunter die Gera fließt.

Auf der **Krämpfertorbrücke** zwischen Stauffenbergallee und Krämpferstraße verlaufen beide Fahrtrichtungen, zwei Straßenbahngleise, der Fußweg und der Radweg auf demselben Brückendeck. Die Schienen liegen bündig im Belag. Nur die äußeren Längsseiten tragen Geländer. Die Fahrbahnmarkierungen folgen der Wölbung der Brücke.

Der Import ordnet 120 Wegabschnitte 43 Brückendecks zu. Für 39 davon liefert OpenStreetMap einen Umriss (`man_made=bridge`). Der Import prüft Lage und Richtung der Wege sowie Angaben zu Ebene, Bauart, Brückennummer und Name. Ohne Umriss können eng benachbarte Wege mit ähnlicher Länge und Richtung über demselben Gewässer zusammengehören. Vier Zuordnungen beruhen auf dieser Schätzung. Bei widersprüchlichen Angaben bleiben die Bauwerke getrennt. Das gilt auch für getrennte Autobahnbrücken. Reine Eisenbahnbrücken behalten ihr eigenes Höhenprofil.

Die Markierungen berücksichtigen Einbahnstraßen, getrennte Autobahnfahrbahnen und die Zahl der Spuren je Richtung. Auf einer Landstraße mit 2+1 Spuren liegt die Trennlinie entsprechend versetzt. Abbiegepfeile folgen den Angaben in OpenStreetMap (OSM). Mehrere Richtungen auf derselben Spur ergeben einen kombinierten Pfeil.

An 599 Abschnitten öffnen sich zusätzliche Spuren allmählich zur Seite. Auf der **Greifswalder Straße** vor der Leipziger Straße wächst die rechte Spur über 32 m von 0 auf 3,20 m Breite. Die bisherige Fahrspur und der Gegenverkehr folgen weiter der Straßenkurve. An der Kreuzung führt die bisherige Spur nach links und die neue nach rechts. Beide Pfeile erscheinen, sobald die Spuren breit genug sind.

Der Import vergleicht die Spuranzahl je Richtung, gemeinsame Mittelspuren und Abbiegepfeile aufeinanderfolgender Abschnitte. Wenn aus einer Spur zwei reine Abbiegespuren für links und rechts werden, öffnet sich die neue Spur standardmäßig rechts. Eine ausdrücklich in OSM erfasste Lage der Fahrbahnlinie (`placement`) hat Vorrang. Bei mehrstufigen Aufweitungen übernimmt der nächste Abschnitt die bereits erreichte seitliche Lage. Bei Linksabbiegern zwischen beiden Fahrtrichtungen schwenkt die Gegenspur allmählich aus. Die Länge der Aufweitung ist geschätzt.

Am **Juri-Gagarin-Ring vor der Meyfartstraße** wächst die Fahrbahn in mehreren kurzen Schritten von zwei auf fünf Spuren. Der Import prüft solche Zufahrten zusammenhängend über bis zu 180 m. Er vergleicht Richtung, Straßenklasse, Name, Spurzahl und [OSM-Angaben zur Lage der Fahrbahnlinie](https://wiki.openstreetmap.org/wiki/Key:placement). Die Trennlinie zwischen den beiden durchgehenden Spuren bleibt erhalten. Zusätzliche Spuren beginnen am jeweiligen Rand mit Breite null und öffnen sich über bis zu 32 m, auch über Abschnittsgrenzen hinweg. Eine nahe Fassade begrenzt die Breite auf dieser Seite. Der Import strebt 1,50 m Abstand an und lässt mindestens 2,50 m je Spur. Mehrdeutige Abzweige, widersprüchliche Angaben, Brücken und Tunnel sind von dieser Korrektur ausgenommen. Im Erfurter Ausschnitt greift sie an zehn Zufahrten. Zum Sichtvergleich diente das [amtliche Orthofoto Thüringens](https://geoportal.geoportal-th.de/gaialight-th/_apps/dladownload/dl-lbop-info.html) © GDI-Th.

Fehlende Beläge und Gebäudehöhen werden geschätzt. Fassaden, Dächer und zusätzliche Bäume entstehen im Spiel. Innenhöfe und Hausdurchfahrten sind vereinfacht. Die Öffnung unter der Ägidienkirche ist befahrbar.

### Gemeinsame Hauptbrücken

Beim Landesimport verbindet [world_viaducts.py](../../tools/world_viaducts.py) die OSM-Abschnitte jeder Richtung vor dem Kachelschnitt. Die Regel gilt für Autobahnen und Schnellstraßen mit gleicher Bezeichnung und mindestens 90 m Brückenlänge je Richtung. Der Import prüft Gegenrichtung, seitlichen Abstand, Überdeckung entlang des Bogens und Höhen an den Widerlagern. Bereits zugeordnete Bauwerke behalten ihren Umriss. Kurze Brücken, uneindeutige Paarungen und unvereinbare Höhen bleiben beim bisherigen Verfahren.

Auf der Steinatalbrücke führt die Regel sechs Abschnitte einer Richtung, die Gegenfahrbahn und zwei Rampen zusammen. Die Platte hat eine geglättete Mittelachse und eine konstante Längsneigung zwischen den beiden gemittelten Auflagerhöhen. Zwischenpunkte im Tal bestimmen die Fahrbahnhöhe nicht mehr. Die Rampen lösen sich seitlich aus der Platte. Gelände und Fahrbahn gehen an den Widerlagern ineinander über. Zwei Längsträger liegen auf Querträgern mit paarweisen Pfeilern. Bei einem Konflikt mit einer unteren Straße oder einem Gleis entfällt das Pfeilerpaar. Die Konstruktion ist ein geometrisches Spielmodell ohne statischen Nachweis.

Der lokale Thüringen-Stand enthält 77 solcher Hauptbrücken. Die Datei `viaducts.bin` benötigt rund 7,1 MiB. World liest beim Start den Index und lädt die Geometrie kachelweise. Bei fehlender Datei, abweichendem Kartenstand oder im Erfurter Live-Modus gilt das bisherige Verfahren. Ein vorhandenes Landesarchiv lässt sich ohne erneuten Download ergänzen.

```sh
python3 tools/world_viaducts.py build/World-Thueringen
```

### Durchgehende Brückendecks

Beim Laden verbindet World gleichartige Brückenabschnitte an einem gemeinsamen OSM-Endpunkt. Bei einem leichten Knick erhalten beide Abschnitte dieselbe Schnittkante. Die breitere Fahrbahn bestimmt die Breite am Stoß. Der Übergang erstreckt sich über bis zu 35 m je Seite. Zusätzlich zum Fahrbahnbelag erhalten einzeln erzeugte Straßenbrücken je 1,35 m Randbereich, Autobahnen und Schnellstraßen je 1,55 m. Unterquerende Straßen ohne Verbindung zum Deck lassen das Geländer durchlaufen.

An der **Steinatalbrücke der A 71** teilt sich das Deck in zwei durchgehende Fahrspuren und eine Ausfahrt. World prüft dazu, ob Fahrtrichtungen, Winkel und Spurzahl zu einer einspurigen Rampe passen. Beide Äste teilen sich den Querschnitt am Abzweig. Bei eng benachbarten Gegenfahrbahnen wird die Mehrbreite möglichst vom Mittelstreifen weg verlegt. Die Maße und Übergänge sind Schätzungen für das Spiel. Bereits als gemeinsame Bauwerke importierte Brücken mit eigenem Umriss behalten ihre Geometrie.

Die Berechnung nutzt vorhandene und live geladene Kacheln. Ein Neuimport ist dafür nicht nötig.

### Querneigung und Unterbau

World baut das Straßenbett beim Laden jeder Kachel aus den Straßenachsen, den seitlichen Fahrbahnrändern und dem Höhenraster auf. Das funktioniert mit den bestehenden Archiven und dem lokalen Kartendienst. Die Quelldaten bleiben unverändert.

**Datenlage.** Im Thüringer OSM-Auszug vom 31.12.2026 enthielt keiner der 267.802 untersuchten Straßenwege von der Autobahn bis zur Zufahrt einschließlich der Verbindungsrampen eine Angabe zu `incline:across`, `crossfall`, `banking`, `camber` oder `superelevation`. Die 1.528 Angaben zu [`incline`](https://wiki.openstreetmap.org/wiki/Key:incline) betreffen die Längsrichtung. Die [Planung der B 293 nach RAL, S. 108](https://rpk.baden-wuerttemberg.de/fileadmin/RP-Internet/Karlsruhe/Abteilung_1/Referat_17/_DocumentLibraries/B_293_OU_Joehlingen/Planunterlagen_PFB/01b_Erlaeuterungsbericht_Deckblatt.pdf#page=108) nennt 2,5 % Mindestquerneigung auf Geraden. World übernimmt den Zahlenwert als **Spielziel zur Begrenzung** der Hangneigung. Flachere Straßen bleiben flach. Reale Kurvenüberhöhungen lassen sich daraus nicht bestimmen.

**Bildungsvorschrift für nachgeladene Daten**

1. Pro Rasterpunkt das Lot auf die Straßenachse fällen. Am Lotfuß die Höhe `h₀` samt vorhandener Rampenkorrektur abfragen. `d` bezeichnet den seitlichen Abstand in Metern, positiv links in OSM-Wegrichtung. Damit bleibt die Steigung entlang der Achse erhalten.
2. Bei neuen Importen das vorgeschlagene OSM-Attribut [`incline:across`](https://wiki.openstreetmap.org/wiki/Proposed_features/incline%3Aacross) als Prozentwert oder Winkel lesen. Positive Werte fallen nach rechts ab. Bei einem plausiblen Verhältnis `|q| ≤ 0,08` gilt `h_Ziel = h₀ + q · d`. Im Straßenarray steht das optionale Verhältnis an Index 17 hinter den Brückenhöhen. Null ist ein gültiger Wert.
3. Fehlt der Wert, gilt für die ursprüngliche Höhe `h_G` am Rasterpunkt die Formel `h_Ziel = h₀ + clamp(h_G − h₀, −0,025 · |d|, +0,025 · |d|)`. Bei vier Metern Abstand zur Achse sind das höchstens zehn Zentimeter Höhenunterschied im Zielprofil.
4. Überlappende Profile nach Nähe zur Achse, örtlicher Fahrbahnbreite und Abschnittslänge gewichten. Der Unterbau reicht in der Regel vier Meter über den Fahrbahnrand hinaus. Die Böschung geht innerhalb von weiteren sechs Metern weich ins Gelände über. Die Reichweite bleibt mit 14,8 m innerhalb der 15 m Überlappung benachbarter Kacheln.
5. Höchstens 5,5 m abtragen oder 3 m auffüllen. Brückendecks und Tunnel behalten ihr eigenes Profil. An Auflagern und Portalen die Korrektur ausblenden. An Kreuzungen, Übergängen und sehr steilen Hängen kann das Ergebnis vom Ziel abweichen. Das Raster hat rund 3,91 m Abstand zwischen Stützpunkten.
6. Erst danach die Oberflächendreiecke für Darstellung, Radkontakt und Jolt erzeugen. [roadbed.gd](roadbed.gd) berechnet die Höhen vor dem Aufbau der Kachel im Hintergrund.

### Straßentunnel

Drücke während der Fahrt in Thüringen **J** für den **Jagdbergtunnel** oder **K** für den **Lobdeburgtunnel**. Du startest jeweils ungefähr 36 m vor der Einfahrt auf der A 4 Richtung Osten. Die beiden Röhren des Jagdbergtunnels haben jeweils drei Fahrspuren, die des Lobdeburgtunnels vier. Grüne Pfeile und rote Kreuze zeigen die jeweilige Fahrtrichtung. Beim Verlassen kehrt die Kamera zur gewählten Perspektive zurück.

[Der Tunnelimport](../../tools/world_tunnels.py) erkennt Straßenröhren ab 100 m Länge. Beim Landesimport setzt er die Wege aus den Kacheln zusammen. Beim Live-Import und neuen Erfurt-Exporten verwendet er direkt die vollständigen OSM-Wege. Der aktuelle Thüringer Index umfasst 26 Röhren in 194 Kacheln, einschließlich der Bereiche für die Kameraführung.

**Bildungsvorschrift für nachgeladene Daten**

1. Der Server sucht mit `tunnel=yes` erfasste Straßen von der Wohnstraße bis zur Autobahn. Brücken, Gebäudedurchfahrten und kurze Unterführungen wie die Stauffenbergallee bleiben ausgenommen.
2. Er verbindet Wege am gemeinsamen Endpunkt bei eindeutiger Fortsetzung, gleicher Straßenklasse, passender Fahrtrichtung und Spuraufteilung sowie höchstens 50 cm Breitenunterschied. Er prüft die Richtung auch bei umgekehrter Erfassung. Parallele Röhren bleiben getrennt. An Verzweigungen und unvereinbaren Übergängen entstehen keine künstlichen Portale.
3. An einem 25 bis 120 m langen Ende einer Einbahnstraße darf eine zusätzliche Spur von 2,4 bis 5 m Breite hinzukommen. World nimmt sie rechts in Fahrtrichtung an. Am Portal bleibt die Spur zunächst vollständig erhalten. Danach verjüngt sie sich weich, während die übrigen Spuren ihre Lage behalten. Das gilt zum Beispiel für beide Röhren des Hochwaldtunnels.
4. Im Live-Betrieb muss die gesamte Achse mit 48 m Rand im gewählten Fenster liegen. Andernfalls bleibt die bisherige Straßendarstellung erhalten. Jede betroffene Kachel liefert die vollständige Achse einschließlich beider Portale. Damit kann World auch die Mitte zuerst laden. Straßenname und Verlauf bleiben gespeichert, während der Server Asphalt und Bordsteine des Tunnels an der Oberfläche entfernt.
5. Beim Laden berechnet World aus der Höhe beider Portale die Fahrbahn, erzeugt Wände, Decke, Markierungen und Leuchten und öffnet das Gelände an den Einfahrten. Die Kamera beginnt 42 m vor dem Portal mit der Absenkung.

Die Fahrbahn verbindet die Geländehöhen der beiden Portale mit gleichmäßiger Steigung. Das Höhenprofil, der Querschnitt und die Ausstattung sind geschätzt. Jede Kachel kennt die angrenzenden Fahrbahndreiecke für den Radkontakt. Nur die Kachel mit der Mitte des jeweiligen Abschnitts erzeugt dessen sichtbares Modell und die Kollisionsflächen.

Neue Landesimporte erzeugen `tunnels.gz` automatisch. Bei einem vorhandenen Paket genügt dieser einmalige Aufruf mit den [Importwerkzeugen](#kartendaten-neu-erzeugen). Er verwendet die lokalen Kacheln ohne erneuten Download. Starte die World-Fahrt anschließend neu.

```sh
python3 tools/world_tunnels.py build/World-Thueringen
```

### Auffahrten, Abfahrten und Verengungen

Auf der **A 71** mündet die Auffahrt in eine bereits offene Zusatzspur. Der Beschleunigungsstreifen verengt sich erst an seinem Ende. Umgekehrt geht der Verzögerungsstreifen in die Abfahrt über. Der Import prüft an jedem Knoten Fahrtrichtung, Winkel und Spurzahl. Passt genau eine Verbindungsstraße zur Änderung der Spurzahl auf der Hauptfahrbahn, übernimmt sie die äußeren Spurgrenzen. Am Übergang verläuft ihre Kurve parallel zur Hauptfahrbahn und geht danach wieder in den kartierten Verlauf über. Widersprechen sich die Angaben, bleibt die kartierte Verbindung bestehen.

Bei manchen Auffahrten zählt OSM den Beschleunigungsstreifen schon vor der Einmündung zur Hauptfahrbahn. World prüft deshalb auch die inneren Knoten eines Weges und Übergänge mit gleicher Spurzahl. Voraussetzung ist eine eindeutige einspurige Zufahrt auf eine Richtungsfahrbahn, die 5 bis 120 m zuvor eine Spur hinzugewonnen hat. Die Lage der Straßenachse oder ein Einfädelpfeil muss zur Seite der Rampe passen. Der Import führt die bisherigen Spuren bis zum Anschluss weiter und lässt die Zusatzspur dort in voller Breite beginnen. Auf den letzten zwölf Metern eines bündigen Anschlusses teilen sich Rampe und Hauptfahrbahn eine unterbrochene Linie.

Ein Beispiel ist die A 71 vor dem Tunnel in Richtung Suhl. Der OSM-Weg `152201232` wird am Anschluss von `246499294` intern geteilt. Beide Teile behalten die ursprüngliche Wegnummer in der Karte. Der Live-Dienst und der Landesimport verwenden dieselbe Regel vor dem Aufteilen in Kacheln. Bei einem älteren Landesarchiv ist ein Neuimport für die geänderten Fahrbahnflächen erforderlich.

Der Import erkennt in Erfurt 142 solche Anschlüsse. Hinzu kommen 82 Spurverengungen und 58 weitere Aufweitungen. Eine wegfallende Spur läuft auf null Breite aus. Die Seite ergibt sich aus Einfädelpfeilen, der Lage der Straßenachse oder der Einmündung. Bei fehlenden Angaben nimmt das Spiel die rechte Seite an. Für diese Übergänge stehen auf Autobahnen und autobahnähnlichen Straßen bis zu 60 m zur Verfügung, sonst bis zu 32 m.

### Höhen und bebaute Brücken

Der Import vergleicht die Höhen an den Brückenenden mit dem Gelände der Zufahrten und prüft, welche Straße, welches Gleis oder Gewässer darunter verläuft. Er berücksichtigt plausible Höhenangaben (`ele`) sowie die Durchfahrtshöhe des unteren Wegs (`maxheight:physical`, ersatzweise `maxheight`). Fehlen Angaben, schätzt er den nötigen Freiraum nach Verkehrsart. Die Höhen sind Spielgeometrie und können vom Vorbild abweichen.

Ziel sind höchstens 5,5 % mittlere Neigung zwischen den Auflagern. In den Zufahrten beginnt die Anhebung abhängig vom Höhenunterschied bis zu 220 m vor der Brücke und klingt auf der Gegenseite wieder ab. Straßenbelag und Radkontakt folgen demselben Geländeraster. An einzelnen Übergängen und im Umfeld enger Unterführungen kann die lokale Steigung höher ausfallen.

Im Landespaket prüft der Import zusätzlich den Abstand jeder Aufschüttung zu Fahrbahnflächen und Brücken in der eigenen und den angrenzenden Kacheln. Bis 12 m bleibt die berechnete Höhe erhalten. Zwischen 12 und 36 m nimmt die Korrektur weich bis auf null ab. So ragt die geradlinige Verlängerung einer Brücke hinter einer Kurve nicht weit ins Tal.

Liegt eine Unterführung sehr nah am Ende einer geraden, gemeinsam genutzten Brücke, kann der Import das Deck dort um sechs Meter verlängern. So bleibt der Fußweg unter der **Straße der Nationen** frei, während oben die Fahrbahn ohne Absatz weiterläuft.

Auf der **Krämerbrücke** stehen 33 Gebäude auf dem gemeinsamen Deck. Ihre Wände und Kollisionen enden auf Brückenhöhe. Insgesamt erkennt das Spiel 44 Gebäude über Wasser oder auf Brückenumrissen. Bei zehn davon fehlt ein zugehöriges Straßendeck. Dort erzeugt der Import unter dem Grundriss eine eigene Tragplatte, wenn das Wasser die Fläche zu einem erheblichen Teil bedeckt oder zwei Ufer unter dem Gebäude trennt.

### Fahrbahnbreiten

Der Import liest die Breite je Spur aus `width:lanes`, auch getrennt nach Fahrtrichtung. Auf der Jenaer Straße sind zum Beispiel 3,00 m, 3,00 m und 4,50 m eingetragen. Separat ausgewiesene Radstreifen zählen dabei nicht als Kfz-Spur. Für die gesamte Fahrbahn nutzt der Import [`width`](https://wiki.openstreetmap.org/wiki/Key:width), `width:carriageway` oder die Schätzung `est_width`. Gesamtbreiten können auch Parkstreifen enthalten. Die Aufteilung auf einzelne Spuren bleibt dann eine Näherung.

Fehlt die Breite oder passt sie wie auf der Nordhäuser Straße mit 20 m für eine einzelne Spur nicht zur Spurzahl, sucht der Import in beiden Richtungen nach einer passenden Fortsetzung. Er prüft Straßenname, Straßenklasse, Richtung und Spurzahl. Bei mehreren ähnlich plausiblen Abzweigen endet die Suche. Er berücksichtigt Angaben bis 200 m vom Abschnittsende und verringert ihren Einfluss ab 100 m. So übernehmen auf der **Straße der Einheit** zwei Nachbarabschnitte die eingetragenen 4 m.

Für Abschnitte ohne Anhaltspunkte gelten folgende Schätzwerte im Spiel.

| Straße | Breite je Spur |
| --- | ---: |
| Autobahn | 3,50 m |
| Wohnstraße mit einer Spur je Richtung | 2,70 m |
| Verkehrsberuhigter Bereich mit einer Spur je Richtung | 2,40 m |
| Einspuriger Zufahrtsweg oder Busfahrweg | 3,60 m |
| Sonstige Fahrspuren | 3,20 m |

Vor dem Aufteilen in Kacheln berechnet der Import die Fahrbahnränder und Spurgrenzen an jedem erkannten Anschluss gemeinsam. Breitenwechsel verlaufen auf langen Abschnitten über je 20 m beiderseits des Anschlusses. Kurze Zwischenstücke gehen mit ihrer Länge in die Berechnung ein. An Brücken richten sich die Zufahrten nach dem Brückendeck. Im Erfurter Ausschnitt übernehmen 397 Abschnitte Breiten aus der Umgebung. Auf 805 Abschnitten gleicht der Import die Spurgrenzen an.

Bei Schwankungen bis 30 cm pro Spur nimmt der Import lokal das kleinere Maß. Bei dieser Angleichung geht er auf Autobahnen bis 3,25 m je Spur, sonst bis 2,40 m. Durchgehend schmaler kartierte Straßen behalten ihre Breite.

## Bäume am Straßenrand

Beim Laden prüft World die eingetragenen OSM-Bäume und die im Spiel erzeugten Bäume gegen die fertigen Fahrbahnflächen. Damit zählen auch die Ecken einer Kreuzung und seitlich angesetzte Abbiegespuren. Ein eingetragener Stamm muss mindestens 50 cm vom Fahrbahnrand entfernt sein. Erhöhte Gehwege zählen dabei nicht zur Fahrbahn. Für neue Bäume in Parks und Wäldern bleibt der größere Abstand von 2,60 m zur Straßenbreite bestehen.

An Kachelgrenzen berücksichtigt World zusätzlich die überlappenden Straßenabschnitte und ihre Spurbreiten. Auch Wege und Brückendecks bleiben frei. Ungeeignete Standorte werden beim Aufbau der Szene ausgelassen. Die Kartendaten bleiben unverändert.

## Hausdurchfahrten

Wähle in World mit **2** die Krämerbrücke und fahre geradeaus unter der Ägidienkirche hindurch. Die Kamera sinkt vor der Einfahrt ab und bleibt niedrig, bis auch sie das Gebäude verlassen hat.

[Die Durchfahrtsprüfung](passages.gd) schneidet die Straßenachse beim Laden mit dem Hausgrundriss. Sie verbindet eindeutige Wegfortsetzungen im Haus und prüft, ob die Strecke die Fassade zweimal erreicht. Das funktioniert auch ohne Tunnelmerkmal. Ein Weg, der im Gebäude endet oder nur die Außenwand streift, öffnet keine Durchfahrt. Brückenfahrbahnen und bereits unterirdisch geführte Straßen sind ausgenommen.

Die Öffnung folgt dem Verlauf der Straße, auch bei schrägen Einfahrten und Kurven. World lässt auf beiden Seiten 35 cm Spielraum und verwendet mindestens 3,80 m Gesamtbreite. Die Decke liegt im Spiel 4,50 m über dem höchsten abgetasteten Fahrbahnpunkt. Bei niedrigen Häusern passt sich die Dachkante an. Die Außenwände neben der Öffnung, die Innenwände und die Decke haben Kollisionsflächen. Straßenbelag und Bordsteine bleiben erhalten.

Die Regel gilt für die vorhandenen Kartenarchive und den lokalen Live-Import. Ein Neuimport ist nicht erforderlich.

## Gebäude und Wartehäuschen

Am **Steinplatz** und an der **Schillerstraße** haben die Wartehäuschen ein niedriges Dach, Stützen und einen Windschutz. Die 238 Unterstände und zwei Bahnsteigdächer erhalten eine eigene Geometrie. Ein bloßes `shelter=yes` an einer Haltestelle sagt noch nicht, wo der Unterstand steht. Daraus erzeugt das Spiel kein Gebäude über dem ganzen Bahnsteig.

Für 9.484 der 83.239 Gebäudeumrisse enthält der OSM-Ausschnitt eine [Dachform](https://wiki.openstreetmap.org/wiki/Key:roof:shape). Der Import berücksichtigt zusätzlich Dachhöhe, Ausrichtung, Gesamthöhe und Stockwerke. Das Spiel erzeugt unter anderem Flach-, Sattel-, Pult-, Walm- und Pyramidendächer. Seltene Formen wie Kuppeln sind vereinfacht. Fehlende Angaben werden nach Gebäudetyp und Grundriss geschätzt.

Die amtlichen [LoD2-Gebäudemodelle für Thüringen](https://tlbg-onlineshop.thueringen.de/onlineshop/geoinformation/3d-informationen) wären eine weitere Quelle für Dachformen. Das Land bietet sie [kostenlos als CityGML-Kacheln](https://tlbg-onlineshop.thueringen.de/onlineshop/flurstuecke-und-gebaeude/3d-gebaeudemodelle?cHash=d862151652237b1b5ee7f7ca2dd8a711&tx_tlbgonlineshop_userdefinedproduct%5Baction%5D=show&tx_tlbgonlineshop_userdefinedproduct%5Bcontroller%5D=UserdefinedProduct) an. Diese Daten sind bisher nicht Teil der Spielkarte.

## Gleise, Haltestellen und Ampeln

Die Karte zeigt 657 Straßenbahnabschnitte in Rosa und 1.026 Eisenbahnabschnitte in Violett. Die Spurweite beträgt 1.000 bzw. 1.435 mm. Auf eigener Trasse siehst du Schotter und Schwellen. In der Straße sind die Schienen bündig eingelassen. An Bahnübergängen behalten die Reifen Kontakt zur Fahrbahn. Auf der Löberstraße kannst du unter der Eisenbahnbrücke hindurchfahren.

**Eisenbahnbrücken über Straßen.** Beim Aufbau einer Kachel wertet World auch die Gleise der acht Nachbarkacheln aus. Der Import hinterlegt an Straßenunterführungen einen Höhenzuschlag von 5,50 m bzw. 10,50 m auf höheren Ebenen. Diese Punkte markieren die Öffnung auch dort, wo OSM nur die Straße als Tunnel kennzeichnet. Benachbarte Punkte bis 20 m Abstand mit ähnlicher Gleisrichtung (rund 30° Toleranz, auch bei umgekehrter Erfassungsrichtung) bilden eine Gruppe. Gekreuzte Richtungen, höhere Ebenen, Tunnelgleise und gemeinsame Straßenbahndecks werden gesondert behandelt.

Die mittlere Gleisrichtung bestimmt die Achse. Die Platte reicht längs 10 m und seitlich 4 m über die Gruppe hinaus. Bei Gruppen über 150 m Länge oder 125 m Breite bleibt das bisherige Einzelprofil erhalten. Die Höhe orientiert sich am Mittel der beiden Dämme 30 m hinter den Plattenenden. Als Untergrenze dient das 90. Perzentil der Geländehöhen an der Öffnung plus Höhenzuschlag, als Obergrenze dieser Wert plus 2 m. Das verhindert, dass einzelne hohe Böschungspunkte das ganze Bauwerk anheben.

Auf der 85 cm starken Platte liegen beide Schienen jedes Gleises waagerecht. Die Gleise gehen entlang der Strecke über 85 m weich ins Gelände über. Pfeiler folgen einem gemeinsamen Raster mit freigehaltenen Straßen, Wegen, tieferen Gleisen und Wasserflächen. Die Werte sind Näherungen für das Spiel. Der Algorithmus nutzt vorhandene Archive und nachgeladene Kacheln ohne Neuimport.

Ein grünes **H** auf Gelb kennzeichnet Bushaltestellen, ein rotes Schild mit Stromabnehmer die Straßenbahn und ein blaues Schild mit Zugsymbol Bahnhöfe und Haltepunkte. In der Nähe erscheint der Name, sofern er in OSM steht. Die Karte enthält 723 Bus- und 256 Straßenbahnschilder sowie Schilder für neun Bahnhöfe und fünf Haltepunkte. Gegenüberliegende Bahnsteige können eigene Schilder haben. Die 768 OSM-Ampelpunkte sind Hinweise auf geregelte Zufahrten. Die Signale bleiben Symbole ohne Schaltphasen und die Masten haben keine Kollision.

**Standort und Ausrichtung.** Der Import wertet [OSM-Fahrtrichtungen](https://wiki.openstreetmap.org/wiki/Tag:highway%3Dtraffic_signals) aus. Beim Laden ordnet World die gespeicherte Position der passenden Zufahrt zu. Dafür vergleicht es Fahrtrichtung, Einbahnregelung und die rechte Kante des örtlichen Spurprofils. Das Signal zeigt zum Verkehr etwa 30 m vor dem Mast. Die Unterkante des grünen Lichtzeichens liegt 2,10 m über dem Standort. Die Möglichkeit einer Wiederholung links oder auf Inseln und die Höhe orientieren sich an der [VwV-StVO zu § 37, Rn. 5 und 11](https://www.verwaltungsvorschriften-im-internet.de/bsvwvbund_26012001_S3236420014.htm).

Die Abstände sind Spielwerte. World sucht zuerst rechts, ab 0,70 m neben dem berechneten Rand und bis zu 12 m entgegen der Fahrtrichtung. Es prüft die tatsächlichen Fahrbahnflächen einschließlich Querstraßen, Gleise, Gewässer und Gebäude. Auf Brücken muss der Fuß vollständig auf einem gepflasterten Randbereich liegen. Die Höhe kommt aus denselben Dreiecken wie der Radkontakt. Eine Straße unter einer Brücke behält ihre eigene Höhe. Ab drei Spuren auf einer Richtungsfahrbahn prüft World zusätzlich einen zweiten Standort links. Ohne freien Standort entfällt das Symbol. Die Prüfung läuft auch beim Nachladen vorhandener Kacheln ohne Neuimport.

## Quellen und Lizenzen

- Die bearbeitete Kartendatenbank einschließlich Busnetz stammt aus dem [Thüringen-Auszug der Geofabrik](https://download.geofabrik.de/europe/germany/thueringen.html). © [OpenStreetMap-Mitwirkende](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Der Stand vom 30.12.2026 umfasst 41.295 Straßen und Wege, 83.239 Gebäudeumrisse, 18.894 Flächen und 13.464 Einzelbäume. Zu 848 als Brücke erfassten Wegabschnitten kommen zwei aus Flussquerungen abgeleitete Abschnitte.
- **[erfurt.dem](erfurt.dem)** enthält das bearbeitete [DGM 1 Thüringen](https://tlbg.thueringen.de/geobasisdaten/3d-informationen/digitale-gelaendemodelle#c75998) © GDI-Th, [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0), über [Mapterhorn](https://mapterhorn.com/attribution/#dethueringen). Der Import glättet 72 [Terrarium-Kacheln](https://mapterhorn.com/data-access/) der Zoomstufe 13 und speichert das Ergebnis im Abstand von 15,625 m.

- Außerhalb Erfurts stammen die Höhen aus [Copernicus GLO-30](https://registry.opendata.aws/copernicus-dem/). Das Oberflächenmodell enthält auch Dächer und Baumkronen. Der Import glättet es und blendet am Erfurter Kartenrand über 500 m zwischen beiden Modellen über. Die Höhen sind Näherungen. [Quellenhinweis zu Copernicus DEM](https://dataspace.copernicus.eu/explore-data/data-collections/copernicus-contributing-missions/collections-description/COP-DEM)

> produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved.

### Datenformat

**[erfurt.osm.gz](erfurt.osm.gz)** enthält den Index und die Übersichtskarte. Die nummerierten Dateien `erfurt-*.osm.gz` enthalten pro Abschnitt einen separat komprimierten JSON-Datensatz. Format 5 speichert Straßen, Flächen, Gebäude, Bäume, befahrbare Flächen, Bordsteine, Gleise, Schilder und gemeinsame Brückendecks in dieser Reihenfolge. Die Koordinaten beziehen sich auf die Nordwestecke des Abschnitts. Fahrbahnflächen, Gehwege, Bordsteinkanten, Gleise, Schilder und Brückendecks verwenden Zentimeter, die übrigen Geometrien Dezimeter.

Ein Brückendeck enthält die Bauwerksnummer, die zugehörigen OSM-Wegnummern, die Eckpunkte mit absoluter Höhe in Millimetern, die Dreiecke mit Belag und die Außenkanten mit Geländerkennzeichen. Negative Bauwerksnummern kennzeichnen geschätzte Umrisse. Die Geometrie entsteht vor der Kachelaufteilung. Darstellung, Radkontakt und Kollision verwenden dieselben Dreiecke.

Ein Straßenabschnitt enthält die Spuranzahl je Richtung, gemeinsam genutzte Spuren, Abbiegehinweise, OSM-Wegnummer und Weglänge. Das optionale Querprofil gibt an jedem Stützpunkt die Abstände der Spurgrenzen von der OSM-Linie in Zentimetern an. Die Werte laufen in OSM-Wegrichtung von rechts (negativ) nach links (positiv). Zwei gleiche Werte markieren den Beginn einer neuen Spur. Die Spalten von `turn:lanes` folgen dagegen jeweils der Blickrichtung des Fahrers von links nach rechts.

**[erfurt.bus.gz](erfurt.bus.gz)** enthält die Busrelationen desselben Datenstands als komprimiertes JSON in Format 1. Die Linienzüge in `lines` verwenden Dezimeter im globalen Kartenraster. Die Wegnummern in `ways` sind bei Fahrt entgegen der OSM-Wegrichtung negativ. `ends` ordnet jedem Weg seinen letzten Punkt zu. `stops` erhält die Reihenfolge und Rollen der Halte und Bahnsteige. `stop_points` verweist auf Linienzug und Punkt oder bleibt bei fehlender Zuordnung `null`. `partial` kennzeichnet unvollständige Verläufe, `construction` listet Wege im Bau.

## Kartendaten neu erzeugen

Nur für den Neuimport brauchst du das Kommandozeilenprogramm `osmium` (Paket `osmium-tool`) und die Python-Pakete. Führe die Befehle im Repository-Hauptordner aus, zum Beispiel mit Python 3.12 in einer virtuellen Umgebung.

```sh
python3 -m pip install osmium "shapely>=2.1" numpy scipy Pillow
python3 tools/erfurt.py build/erfurt-cache --output build/erfurt-test
```

[Das Importskript](../../tools/erfurt.py) lädt fehlende Quelldateien von Geofabrik und Mapterhorn. Der Cache belegt rund 170 MiB und ermöglicht weitere Importe ohne Internet. Wähle für aktuelle Daten einen neuen Cacheordner. Der Import erzeugt das Busnetz zusammen mit der Karte. Ohne `--output` schreibt er direkt nach `game/world/`.

### Landespaket erzeugen

Für den Landesimport brauchst du Python ab 3.12, die oben genannten Pakete und `osmium-tool`. Starte den Import im Hauptordner. Auf Rechnern mit wenig Arbeitsspeicher kannst du `--workers 1` verwenden.

```sh
python3 tools/thueringen.py build/Thueringen-Import-354 --workers 4
```

[Der Landesimport](../../tools/thueringen.py) lädt beim ersten Mal den Thüringen-Auszug von Geofabrik und acht Höhenkacheln. Er verwendet die Landesgrenze aus OSM und berechnet jede Region mit einem Kilometer Umgebung. So kann er auch Wege und Brücken über die Archivgrenze hinweg auswerten. Benachbarte Höhenraster teilen sich die gleichen Randwerte. Die Straßen durchlaufen die gleichen Prüfungen wie beim Erfurt-Import.

Die Quellen und Zwischenergebnisse im Importordner belegen zusätzlich rund 1,5 GiB. Ein neuer Aufruf nutzt fertige Regionen wieder, solange OSM-Datei, Erfurter Höhenraster und Importcode gleich sind. Für aktuelle Quelldaten wähle einen neuen Importordner. Die Installation wechselt erst nach der Prüfung aller Regionen auf den neuen Stand. Ältere Unterordner im Ziel bleiben für laufende Fahrten erhalten.

Das Spiel findet das separate Paket unter `build/World-Thueringen`. Zum Übertragen kopierst du den Ordner mit `world.json` und dem darin angegebenen Regionsordner neben die ausführbare Spieldatei oder nach `user://thueringen`. Der Importordner wird zum Spielen nicht benötigt. Das mitgelieferte Erfurt bleibt auch ohne Landesimport verfügbar.

## Kartenausschnitt beim Fahren nachladen

Der optionale lokale Kartenserver benötigt die gleichen Importwerkzeuge wie der Komplettbau. Das folgende Beispiel ersetzt während der Fahrt 48 Kacheln rund um die Altstadt. Im ersten Terminal lädt der Import bei Bedarf den Thüringen-Auszug von Geofabrik. Ein vorhandener Cache wird wiederverwendet.

```sh
python3 tools/erfurt_live.py --cache build/erfurt-cache --window 3 2 6 8
```

Alternativ liest `--osm datei.osm.pbf` oder `--osm datei.osm` anstelle von `--cache build/erfurt-cache` eine frisch geladene OSM-Datei. Sie sollte das gewünschte Gebiet samt 500 m Umgebung enthalten. Die vier Zahlen sind der linke obere Kachelindex X und Z sowie die Anzahl der Spalten und Zeilen. Ohne `--window` wird das gesamte Erfurter Spielfeld verwendet.

Für die Auf- und Abfahrt an der A 71 eignet sich `--window -23 10 8 7`. Fehlen in einem unvollständigen Download Knoten eines Weges, lässt der Import diesen Weg aus. So entstehen keine künstlichen Abkürzungen über Gewässer oder durch Häuser.

Sobald im Terminal „World bereit“ erscheint, starte im zweiten Terminal die Wagenwahl.

```sh
godot4.8 --path build/Klassik-Godot-364 -- --erfurt --world-live
```

Der Server verarbeitet zusammenhängende Wege, Abzweige, Gebäude, Wasser, Brücken und Straßentunnel einschließlich des Randbereichs einmal pro Sitzung. Beim Fahren fordert Godot nur die gerade benötigten Kacheln über `127.0.0.1:8946` an. Der Server erzeugt die Fahrbahnflächen und Bordsteine beim ersten Abruf und behält bis zu 256 fertige Kacheln im Speicher. Eine Sitzungskennung verhindert das Vermischen zweier laufender Importe.

Außerhalb des Fensters sowie für Höhenraster, Übersicht und Buslinien verwendet das Spiel die mitgelieferten Daten. Die Projektion und das Spielfeld bleiben auf Erfurt begrenzt. Ist der Server beim Start nicht erreichbar, lädt das Spiel die Offline-Karte. Bei einem Abbruch während der Fahrt hält es vor einer fehlenden Kachel an. Starte für einen neuen Datenstand den Server und die World-Fahrt neu.

## Prüfen

Für die Landeskarte prüft `thueringen_map.gd` die Ortswahl auch ohne installiertes Paket. Der Fahrtest `thueringen.gd` benötigt das fertige Paket und prüft die 21 zusätzlichen Startorte und einen Regionswechsel auf der K 45.

```sh
python3 -m unittest discover -s tests -p 'test_thueringen*.py'
godot4.8 --headless --path game --fixed-fps 60 --script tests/thueringen_map.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/thueringen.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/tunnels.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/roadbed.gd
```

Der Erfurter Fahrtest startet an allen elf Orten und prüft unter anderem Krämerbrücke, Riethstraße und Salinenstraße. Weitere Tests prüfen die Fahrbahnflächen und Kachelgrenzen, Radkontakte auf Brücken, Fahrtrichtungen und Abbiegepfeile, Spurweiten und Schilder sowie die Reihenfolge der Wege und Halte im Busnetz.

```sh
python3 -m unittest discover -s tests -p 'test_erfurt*.py'
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt.gd -- --world-erfurt-only
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_roads.gd -- --world-erfurt-only
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_bridges.gd -- --world-erfurt-only
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_buildings.gd -- --world-erfurt-only
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_lanes.gd -- --world-erfurt-only
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_rails.gd -- --world-erfurt-only
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_buses.gd -- --world-erfurt-only
```
