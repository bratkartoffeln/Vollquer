# 0.0.58 · Streckenkarten und überlagerte Effekte

## Minimap aus der Streckenauswahl

Das Menü, das Einzelrennen, die freie Fahrt und beide Duellansichten verwenden dieselben sieben Karten aus Trk_spr.pic mit der Menüpalette. Die Zuordnung von Yodel Peaks und Cape Thor war im Menü vertauscht. Nach Abgleich der Kurven und der Startmarkierungen lautet die Reihenfolge der Bilder ab null nun 1, 2, 3, 6, 4, 0, 5.

Die [Minimap](../../game/tracks/minimap.gd) ordnet die Hauptstrecke und ihre Abzweigungen dem jeweiligen Bildausschnitt zu. Die Zeichnungen vereinfachen einige Kurven. Deshalb werden beim Laden die Abstände der Streckenpunkte zur roten Linie und zum gelben Startzeichen ermittelt. Zwischen diesen Punkten gleicht das Spiel die Positionen kontinuierlich an. Der Spiegelmodus spiegelt das Bild und die Fahrzeugpositionen gemeinsam. Im Einzelspiel liegt der eigene Richtungspfeil über den anderen Wagen. Im Duell erscheint der eigene Punkt in jeder Ansicht zuletzt.

Bei einer selbst gebauten Strecke mit geänderter Form muss die Karte entsprechend angepasst werden. Die Grenzen und Startpunkte der sieben Abbildungen stehen in `LIMITS` und `START`. Ältere lose Importe ohne Menübilder behalten die vereinfachte Fahrbahnansicht.

## Licht, Sterne, Staub und Rauch

In der Windows-Fassung übernimmt die Routine bei `0x41e3f0` die hintere Grenze aus den Karosserievertices. Bei `0x41e59d` wird sie im Fahrzeug gespeichert. Die vier Modellgrenzen der sechs Autos einer Messfahrt in Kanada entsprachen den lokal ausgelesenen Meshdaten. Die Folge mit dem Enforcer umfasste 325 Bilder.

Beim Zünden entstehen zehn Wolken am Heck. Die Position darf bis zu 20 Einheiten nach innen und bis zu 30 Einheiten zur Seite abweichen. Die Sternpaare bei `0x44380d` und `0x44383c` verwenden bis zu 10 bzw. 15 Einheiten. Die seitliche Streuung wurde zuvor als Drehung interpretiert. Beim [Erzeugen der Teilchen](../../game/tracks/trails.gd) wird jetzt die Karosserie des gewählten Wagens berücksichtigt.

Der [gemeinsame Zeichenlauf](../../game/tracks/compositor.gd) ordnet Feuer, Licht, Sterne, Rauch, Staub und Nebel nach Tiefe. Der [Shader](../../game/tracks/fire.gdshader) benutzt bei jeder Überlagerung den vorherigen SHD-Zielindex. Die Bildfläche ist in Zellen von 64 × 64 Einheiten der Ansicht aufgeteilt. Jede Zelle enthält nur die Teilchen, die sie berühren. Verdeckte Rauchwolken und Sterne werden am Tiefenpuffer geprüft. Der Blitz der Explosion und das Dachlicht bleiben auch bei verdeckter Quelle sichtbar. Diese Verdeckungsregeln, die Lampenposition und die Größen sind in Godot angenähert.

## Prüfung und Grenzen

- Der [Kartentest](../../game/tests/minimap.gd) prüfte die 1.519 Punkte der Haupt- und Nebenstrecken jeweils normal und gespiegelt. Die maximale Entfernung zur roten Linie oder zum Startzeichen lag unter drei Bildpunkten der 115 × 99 großen Karten. In den 14 Aufnahmen bei 1280 × 720 stimmten außerhalb eines Radius von elf Kartenpixeln um den Start alle 395.040 geprüften deckenden Bildpunkte mit dem Menübild überein. Fahrten zwischen den Messpunkten können leicht abweichen.
- Der [Grafiktest](../../game/tests/layers.gd) prüft 133 überlagerte Ebenen mit fünf belegten Masken und einer optionalen Wand. Die erwarteten Tabelleneinträge wurden für den Test farbig markiert. Alle 57.344 geprüften Pixel trafen den richtigen Eintrag. Auf der verwendeten Grafikkarte verschob Godots 3D-Farbausgabe einzelne dunkle RGB-Werte, etwa von `#CE1102` auf `#CE0C00`. Die Prüfung der Tabelleneinträge belegt keine vollständige Farbgleichheit.
- 70 Python-Tests, elf Godot-Testreihen im neuen Projekt, sieben im bearbeitbaren Projekt und sieben mit Grafikausgabe bestanden. Das ZIP wurde auf Integrität geprüft. Die Grafik des bearbeitbaren Projekts, der Testfassung und des ZIP stimmt mit den lokalen Menüdaten überein. Bilder und Originaldaten bleiben lokal.
