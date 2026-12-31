# World – Erfurt

Starte Vollquer mit F5 und wähle **Einzelspieler → WORLD ERFURT**. Suche mit **← / →** einen der elf Wagen aus und bestätige mit **Enter**. In der konvertierten Installation übernimmt die Karte die Fahrzeuge, Instrumente und Tastenbelegung aus Classic oder Eigen. In Eigen stehen bei hohen Auflösungen die HD-Instrumente zur Verfügung.

Für den Direktstart der Wagenwahl im lokalen Import von Version 0.0.352 genügt dieser Befehl im Repository-Hauptordner.

```sh
godot4.8 --path build/Klassik-Godot-352 -- --erfurt
```

Im separaten Prüfgelände öffnet **0** die Testszene ohne Wagenwahl. Sie nutzt den Coop, wenn lokale Fahrzeugdaten vorliegen. Ohne Import stehen dort der Kiesel 73 und die Basisanzeige des Prüfgeländes zur Verfügung.

**0–9** und **L** wählen den Startort. **C** schaltet zwischen der niedrigen Verfolgerkamera und dem Blick von oben um. Mit **WASD** oder den **Pfeiltasten** fährst du. **Shift** zündet den Turbo, die **Leertaste** zieht die Handbremse und **Q** zeigt den Rückblick. **R** setzt den Wagen zum gewählten Start zurück. **Esc** führt zum Einzelspielermenü oder beim Start aus dem Grundprojekt zurück ins Prüfgelände.

Mit **M** pausierst du auf der Stadtkarte. Zoome mit dem **Mausrad** oder **+ / −**. Ziehe die Karte mit der linken Maustaste oder verschiebe sie mit den **Pfeiltasten**. Ein Klick auf eine Nummer oder einen Ort in der Liste startet die Fahrt dort. Mit **M** fährst du am bisherigen Ort weiter.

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

Die Karte enthält 230 Routenvarianten. Bei 77 liegen der zusammenhängende Verlauf und die Halte im Kartenausschnitt. Die übrigen sind Teilstrecken, etwa weil eine Linie über den Kartenrand hinausführt. Bei 19 Varianten liegt kein Halt im Ausschnitt. Die Daten enthalten auch Baustellen. Fahrpläne und fahrende Busse oder Bahnen gibt es bisher nicht.

## Fahrphysik und Effekte

Alle elf Wagen verwenden in Classic und Eigen dieselben Fahrzeugdaten wie in der freien Fahrt. Motor, Schaltung und Turbo laufen mit 36 Schritten pro Sekunde. Die Fahrphysik ermittelt 72-mal pro Sekunde Höhe und Belag unter jedem Rad. Für Asphalt, Pflaster, Platten, Schotter, Gras und Wasser gelten die Haftwerte der entsprechenden Beläge aus Autobahnland. Das Gas spricht direkt an. Zum Rangieren in engen Gassen kannst du die Taste kurz antippen.

Die Instrumente, das Motorgeräusch und die Schaltgeräusche folgen dem Antrieb des gewählten Wagens. Bei einer Vollbremsung auf dem Domplatz siehst du Spuren und Reifenrauch. Die Optionen für Reifenspuren und Rauch gelten auch hier. In Eigen sind die Räder, Rückleuchten und der räumliche Rauch der Eigenversion aktiv.

Bei einem harten Aufprall auf eine Hauswand können Splitter fliegen. Bleibst du im Wasser oder auf dem Dach liegen, bringt dich die Rückholanimation zum letzten sicheren Straßenabschnitt. **R** führt weiterhin zum gewählten Startort. Am Kartenrand erscheint eine Warnung. Verlässt du die Karte, startest du am gewählten Ort neu.

## Straßen und Brücken

Der Kartenausschnitt von **24 × 22 km** umfasst das gesamte Erfurter Stadtgebiet und Teile des Umlands. Während der Fahrt lädt das Spiel nur die Umgebung des Wagens aus den 8.448 Abschnitten von je 250 × 250 m. Karte, Busnetz und Höhendaten belegen zusammen rund **17 MiB**. Zum Fahren ist keine Internetverbindung erforderlich.

Die Fahrbahnen folgen dem Gelände und laufen an Kreuzungen zu einer gemeinsamen Fläche zusammen. Gehwege und Bordsteine folgen den Außenkanten. Brücken haben eine eigene Fahrbahn über dem Wasser oder der tiefer liegenden Straße. Auf der Riethstraße greifen die Reifen auf Asphalt, während darunter die Gera fließt.

Auf der **Krämpfertorbrücke** zwischen Stauffenbergallee und Krämpferstraße verlaufen beide Fahrtrichtungen, zwei Straßenbahngleise, der Fußweg und der Radweg auf demselben Brückendeck. Die Schienen liegen bündig im Belag. Nur die äußeren Längsseiten tragen Geländer. Die Fahrbahnmarkierungen folgen der Wölbung der Brücke.

Der Import ordnet 118 Wegabschnitte 41 gemeinsamen Brücken zu. Für 37 davon liefert OpenStreetMap einen Umriss (`man_made=bridge`). Der Import prüft Lage und Richtung der Wege sowie Angaben zu Ebene, Bauart, Brückennummer und Name. Ohne Umriss können eng benachbarte Wege mit ähnlicher Länge und Richtung über demselben Gewässer zusammengehören. Vier Zuordnungen beruhen auf dieser Schätzung. Bei widersprüchlichen Angaben bleiben die Bauwerke getrennt. Das gilt auch für getrennte Autobahnbrücken. Reine Eisenbahnbrücken behalten ihr eigenes Höhenprofil.

Die Markierungen berücksichtigen Einbahnstraßen, getrennte Autobahnfahrbahnen und die Zahl der Spuren je Richtung. Auf einer Landstraße mit 2+1 Spuren liegt die Trennlinie entsprechend versetzt. Abbiegepfeile folgen den Angaben in OpenStreetMap (OSM). Mehrere Richtungen auf derselben Spur ergeben einen kombinierten Pfeil.

An 599 Abschnitten öffnen sich zusätzliche Spuren allmählich zur Seite. Auf der **Greifswalder Straße** vor der Leipziger Straße wächst die rechte Spur über 32 m von 0 auf 3,20 m Breite. Die bisherige Fahrspur und der Gegenverkehr folgen weiter der Straßenkurve. An der Kreuzung führt die bisherige Spur nach links und die neue nach rechts. Beide Pfeile erscheinen, sobald die Spuren breit genug sind.

Der Import vergleicht die Spuranzahl je Richtung, gemeinsame Mittelspuren und Abbiegepfeile aufeinanderfolgender Abschnitte. Wenn aus einer Spur zwei reine Abbiegespuren für links und rechts werden, öffnet sich die neue Spur standardmäßig rechts. Eine ausdrücklich in OSM erfasste Lage der Fahrbahnlinie (`placement`) hat Vorrang. Bei mehrstufigen Aufweitungen übernimmt der nächste Abschnitt die bereits erreichte seitliche Lage. Bei Linksabbiegern zwischen beiden Fahrtrichtungen schwenkt die Gegenspur allmählich aus. Die Länge der Aufweitung ist geschätzt.

Fehlende Beläge und Gebäudehöhen werden geschätzt. Brückenhöhen ergeben sich aus dem Gelände und der Spannweite. Die Durchfahrtshöhen können vom Vorbild abweichen. Tunnel folgen dem Gelände. Fassaden, Dächer und zusätzliche Bäume entstehen im Spiel. Innenhöfe und Hausdurchfahrten sind vereinfacht. Die Öffnung unter der Ägidienkirche ist befahrbar.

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

Vor dem Aufteilen in Kacheln berechnet der Import die Fahrbahnränder und Spurgrenzen an jedem erkannten Anschluss gemeinsam. Breitenwechsel verlaufen auf langen Abschnitten über je 20 m beiderseits des Anschlusses. Kurze Zwischenstücke gehen mit ihrer Länge in die Berechnung ein. An Brücken richten sich die Zufahrten nach dem Brückendeck. Im Erfurter Ausschnitt übernehmen 396 Abschnitte Breiten aus der Umgebung. Auf 824 Abschnitten gleicht der Import die Spurgrenzen an.

## Gleise, Haltestellen und Ampeln

Die Karte zeigt 657 Straßenbahnabschnitte in Rosa und 1.026 Eisenbahnabschnitte in Violett. Die Spurweite beträgt 1.000 bzw. 1.435 mm. Auf eigener Trasse siehst du Schotter und Schwellen. In der Straße sind die Schienen bündig eingelassen. An Bahnübergängen behalten die Reifen Kontakt zur Fahrbahn. Auf der Löberstraße kannst du unter der Eisenbahnbrücke hindurchfahren.

Ein grünes **H** auf Gelb kennzeichnet Bushaltestellen, ein rotes Schild mit Stromabnehmer die Straßenbahn und ein blaues Schild mit Zugsymbol Bahnhöfe und Haltepunkte. In der Nähe erscheint der Name, sofern er in OSM steht. Die Karte enthält 723 Bus- und 256 Straßenbahnschilder sowie Schilder für neun Bahnhöfe und fünf Haltepunkte. Gegenüberliegende Bahnsteige können eigene Schilder haben. Die 768 Ampeln sind Symbole ohne Schaltphasen. Die Masten haben keine Kollision.

## Quellen und Lizenzen

- Die bearbeitete Kartendatenbank einschließlich Busnetz stammt aus dem [Thüringen-Auszug der Geofabrik](https://download.geofabrik.de/europe/germany/thueringen.html). © [OpenStreetMap-Mitwirkende](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Der Stand vom 30.12.2026 umfasst 41.295 Straßen und Wege, 83.174 Gebäudeumrisse, 18.894 Flächen und 13.464 Einzelbäume. Zu 848 als Brücke erfassten Wegabschnitten kommen zwei aus Flussquerungen abgeleitete Abschnitte.
- **[erfurt.dem](erfurt.dem)** enthält das bearbeitete [DGM 1 Thüringen](https://tlbg.thueringen.de/geobasisdaten/3d-informationen/digitale-gelaendemodelle#c75998) © GDI-Th, [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0), über [Mapterhorn](https://mapterhorn.com/attribution/#dethueringen). Der Import glättet 72 [Terrarium-Kacheln](https://mapterhorn.com/data-access/) der Zoomstufe 13 und speichert das Ergebnis im Abstand von 15,625 m.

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

## Prüfen

Der Fahrtest startet an allen elf Orten und prüft unter anderem Krämerbrücke, Riethstraße und Salinenstraße. Weitere Tests prüfen die Fahrbahnflächen und Kachelgrenzen, Radkontakte auf Brücken, Fahrtrichtungen und Abbiegepfeile, Spurweiten und Schilder sowie die Reihenfolge der Wege und Halte im Busnetz.

```sh
python3 -m unittest discover -s tests -p 'test_erfurt*.py'
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_roads.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_bridges.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_lanes.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_rails.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_buses.gd
```
