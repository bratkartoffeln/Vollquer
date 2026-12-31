# World – Erfurt

Starte Vollquer mit F5 und wähle **Einzelspieler → WORLD ERFURT**. Suche mit **← / →** einen der elf Wagen aus und bestätige mit **Enter**. In der konvertierten Installation übernimmt die Karte die Fahrzeuge, Instrumente und Tastenbelegung aus Classic oder Eigen. In Eigen stehen bei hohen Auflösungen die HD-Instrumente zur Verfügung.

Für den Direktstart der Wagenwahl im lokalen Import von Version 0.0.348 genügt dieser Befehl im Repository-Hauptordner.

```sh
godot4.8 --path build/Klassik-Godot-348 -- --erfurt
```

Im separaten Prüfgelände öffnet **0** die Testszene ohne Wagenwahl. Sie nutzt den Coop, wenn lokale Fahrzeugdaten vorliegen. Ohne Import stehen dort der Kiesel 73 und die Basisanzeige des Prüfgeländes zur Verfügung.

**1–9** wählen den Startort. **C** schaltet zwischen der niedrigen Verfolgerkamera und dem Blick von oben um. Mit **WASD** oder den **Pfeiltasten** fährst du. **Shift** zündet den Turbo, die **Leertaste** zieht die Handbremse und **Q** zeigt den Rückblick. **R** setzt den Wagen zum gewählten Start zurück. **Esc** führt zum Einzelspielermenü oder beim Start aus dem Grundprojekt zurück ins Prüfgelände.

Mit **M** pausierst du auf der Stadtkarte. Zoome mit dem **Mausrad** oder **+ / −**. Ziehe die Karte mit der linken Maustaste oder verschiebe sie mit den **Pfeiltasten**. Ein Klick auf eine Nummer oder einen Ort in der Liste startet die Fahrt dort. Mit **M** fährst du am bisherigen Ort weiter.

| Taste | Startort | Test |
| --- | --- | --- |
| 1 | Domplatz | Auf Pflaster wenden und in die Altstadt einfahren |
| 2 | Krämerbrücke | Zwischen den Häusern unter der Ägidienkirche hindurchfahren |
| 3 | Bahnhofstraße | Zwischen Asphalt und Pflaster wechseln |
| 4 | Juri-Gagarin-Ring | Auf der breiten Fahrbahn über eine Abschnittsgrenze beschleunigen |
| 5 | Gera · Riethstraße | Vom Westufer geradeaus über die Brücke fahren |
| 6 | Bindersleben | Auf der Flughafenstraße starten |
| 7 | Vieselbach | Auf der Erfurter Allee im Osten fahren |
| 8 | Stotternheim | Auf der Friedensallee den Norden erkunden |
| 9 | Molsdorf | Am Schloßplatz im Süden starten |

## Fahrphysik und Effekte

Alle elf Wagen verwenden in Classic und Eigen dieselben Fahrzeugdaten wie in der freien Fahrt. Motor, Schaltung und Turbo laufen mit 36 Schritten pro Sekunde. Die Fahrphysik ermittelt 72-mal pro Sekunde Höhe und Belag unter jedem Rad. Für Asphalt, Pflaster, Platten, Schotter, Gras und Wasser gelten die Haftwerte der entsprechenden Beläge aus Autobahnland. Das Gas spricht direkt an. Zum Rangieren in engen Gassen kannst du die Taste kurz antippen.

Die Instrumente, das Motorgeräusch und die Schaltgeräusche folgen dem Antrieb des gewählten Wagens. Bei einer Vollbremsung auf dem Domplatz siehst du Spuren und Reifenrauch. Die Optionen für Reifenspuren und Rauch gelten auch hier. In Eigen sind die Räder, Rückleuchten und der räumliche Rauch der Eigenversion aktiv.

Bei einem harten Aufprall auf eine Hauswand können Splitter fliegen. Bleibst du im Wasser oder auf dem Dach liegen, bringt dich die Rückholanimation zum letzten sicheren Straßenabschnitt. **R** führt weiterhin zum gewählten Startort. Am Kartenrand erscheint eine Warnung. Verlässt du die Karte, startest du am gewählten Ort neu.

## Straßen und Brücken

Der Kartenausschnitt von **24 × 22 km** umfasst das gesamte Erfurter Stadtgebiet und Teile des Umlands. Während der Fahrt lädt das Spiel nur die Umgebung des Wagens aus den 8.448 Abschnitten von je 250 × 250 m. Die Karten- und Höhendaten belegen zusammen rund **15,2 MiB**. Zum Fahren ist keine Internetverbindung erforderlich.

Die Fahrbahnen folgen dem Gelände und laufen an Kreuzungen zu einer gemeinsamen Fläche zusammen. Gehwege und Bordsteine folgen den Außenkanten. Die Markierungen richten sich nach Straßenklasse, Breite und Fahrtrichtung. Brücken haben eine eigene Fahrbahn über dem Wasser oder der tiefer liegenden Straße. Auf der Riethstraße greifen die Reifen auf Asphalt, während darunter die Gera fließt.

Fehlende Straßenbreiten, Beläge und Gebäudehöhen werden geschätzt. Brückenhöhen ergeben sich aus dem Gelände und der Spannweite. Die Durchfahrtshöhen können vom Vorbild abweichen. Tunnel folgen dem Gelände. Fassaden, Dächer und zusätzliche Bäume entstehen im Spiel. Innenhöfe und Hausdurchfahrten sind vereinfacht. Die Öffnung unter der Ägidienkirche ist befahrbar.

## Quellen und Lizenzen

- Die bearbeitete Kartendatenbank stammt aus dem [Thüringen-Auszug der Geofabrik](https://download.geofabrik.de/europe/germany/thueringen.html). © [OpenStreetMap-Mitwirkende](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Der Stand vom 30.12.2026 umfasst 41.284 Wege, 83.174 Gebäudeumrisse, 18.894 Flächen und 13.464 Einzelbäume. Zu 848 als Brücke erfassten Wegabschnitten kommen zwei aus Flussquerungen abgeleitete Abschnitte.
- **[erfurt.dem](erfurt.dem)** enthält das bearbeitete [DGM 1 Thüringen](https://tlbg.thueringen.de/geobasisdaten/3d-informationen/digitale-gelaendemodelle#c75998) © GDI-Th, [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0), über [Mapterhorn](https://mapterhorn.com/attribution/#dethueringen). Der Import glättet 72 [Terrarium-Kacheln](https://mapterhorn.com/data-access/) der Zoomstufe 13 und speichert das Ergebnis im Abstand von 15,625 m.

Die komplette bearbeitete Kartendatenbank liegt als komprimiertes JSON vor. **[erfurt.osm.gz](erfurt.osm.gz)** enthält den Index und die Übersichtskarte. Die nummerierten Dateien `erfurt-*.osm.gz` enthalten pro Abschnitt einen separat komprimierten JSON-Datensatz. In Format 3 sind die Koordinaten relativ zur Nordwestecke des Abschnitts angegeben. Fahrbahnflächen, Gehwege und Bordsteinkanten verwenden Zentimeter, die übrigen Geometrien Dezimeter.

## Kartendaten neu erzeugen

Nur für den Neuimport brauchst du das Kommandozeilenprogramm `osmium` (Paket `osmium-tool`) und die Python-Pakete. Führe die Befehle im Repository-Hauptordner aus, zum Beispiel mit Python 3.12 in einer virtuellen Umgebung.

```sh
python3 -m pip install osmium "shapely>=2.1" numpy scipy Pillow
python3 tools/erfurt.py build/erfurt-cache --output build/erfurt-test
```

[Das Importskript](../../tools/erfurt.py) lädt fehlende Quelldateien von Geofabrik und Mapterhorn. Der Cache belegt rund 170 MiB und ermöglicht weitere Importe ohne Internet. Wähle für aktuelle Daten einen neuen Cacheordner. Ohne `--output` schreibt der Import direkt nach `game/world/`.

## Prüfen

Der Fahrtest startet an allen neun Orten und prüft unter anderem die Überfahrten auf der Krämerbrücke und der Riethstraße. Der Straßentest prüft die Dreiecke aller Fahrbahnflächen und an den Kachelgrenzen die Straßenmitte sowie beide Seiten auf jeweils 90 % der halben Breite. Der Brückentest vergleicht entlang der Mittellinien die Höhe der Radkontakte mit der Kollisionsfläche und prüft, ob Geländer den Weg versperren.

```sh
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_roads.gd
godot4.8 --headless --path game --fixed-fps 60 --script tests/erfurt_bridges.gd
```
