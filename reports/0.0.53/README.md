# 0.0.53 · Feuerbälle, Splitter und Rauch

In Moosejaw Falls lassen sich beim Zugtreffer die Flugbahnen der Splitter und die kleinen Feuerbälle verfolgen. Der Rauch bleibt über der Unfallstelle, wenn die Kamera zum Rücksetzpunkt schwenkt. Im Duell sehen beide Fahrer die gleichen Splitter. Ein Wasserunfall erzeugt weiterhin ausschließlich Gischt.

## Messfahrt

Bei einer Fahrt in der lokalen Windows-Testkopie traf der kanadische Zug vier der sechs Wagen. Die Effektliste enthielt 60 verschiedene Splitterbahnen. Für jede Bahn dienten die erste verfügbare Position und Geschwindigkeit als Anfangswerte. Die Positionen wurden nach Alter und Drehgeschwindigkeit zugeordnet, doppelte Beobachtungen desselben Schritts entfernt. Die Bilder einer zweiten Testfahrt dienten zum Vergleich von Farbe und Bildgröße.

| Prüfung | Ergebnis |
| --- | --- |
| Relative Position in den drei Achsen | 3.496 von 3.496 Messpunkten mit der Bewegungsformel der Windows-Fassung reproduziert |
| [Godot-Test](../../game/tests/explosion.gd) eines Splitters von Wagen 3 | Schritte 1, 10, 20, 25, 40 und 59 stimmen |
| Vollständiger Vergleich im lokalen Godot-Projekt und der eigenständigen Fassung | Maximale Abweichung der relativen Positionen jeweils 0 m bei identischer Umrechnung in Godot-Vektoren |
| Gleichzeitige Explosionen von sechs Wagen | Höchstens 200 Einträge für Explosionen, 54 Schritte nach 1,5 s bei 120 Hz |

Die Messung prüft die Flugformel bei gegebenem Anfangszustand. In einer neuen Runde wählt Godot neue Geschwindigkeiten und Drehungen.

## Ablauf bei 36 Hz

Die Adressen beziehen sich auf die mitgelieferte deutsche Blei_win.exe. Die Routine bei `0x434100` verteilt die aktiven Effekte nach Typ. Die [Umsetzung](../../game/tracks/explosion.gd) behandelt Explosion, Feuerbälle, Splitter und Rauch getrennt von der Rückkehr des Wagens.

- Typ 3 ab `0x42ecd0` erzeugt einen Feuerball der Größe 550 und 15 Splitter. An den ungeraden Schritten 1 bis 19 folgen zehn weitere Feuerbälle mit Größen zwischen 250 und 550. Die Chance auf dunklen Rauch sinkt über 80 Schritte von 20 auf fast 0 Prozent.
- Typ 4 ab `0x42e510` erhöht den Bildzähler um 614 je Schritt. Die oberen Bits ab Bit 10 wählen das Bild der BOOM-Textur. Nach 26 Schritten endet dieser Feuerball.
- Typ 5 ab `0x42fbf0` bewegt jeden Splitter 60 Schritte. Quer und längs beginnt er zwischen −6 und 6, nach oben zwischen 5 und 10 Karteneinheiten je Schritt. Nach der Bewegung nimmt die vertikale Geschwindigkeit um 358/1024 ab. Vor jeder Bewegung hat der Splitter eine Chance von 15 Prozent, einen kleinen Feuerball zurückzulassen.
- Typ 1 ab `0x42e250` zeigt die kleinen Feuerbälle aus EXSMOKE für 28 Schritte und den dunklen Rauch aus DARKSMOK für 79 Schritte. Die Bildzähler steigen um 256 beziehungsweise 102. Die Rauchwolken der fünf Vulkane verwenden weiterhin die untere Hälfte von SMOKE.

## Farben und Grenzen

Der [Importer](../../tools/import_overlay.py) übernimmt alle 229.376 Indizes der vier Texturen in eine lokale Ressource. Index 0 bleibt durchsichtig. Für jeden anderen Index wählen die [Shader](../../game/tracks/palette.gdshaderinc) die Zeile der SHD-Tabelle der Strecke und über die RGB-Umrechnung die Spalte der Hintergrundfarbe. Beispiel für Kanada ist Index 213. Als direkte Farbe aus sys.col ergab er Dunkelrot. Die SHD-Zeile liefert für den Feuerkern Gelb.

Beim Rendern verwenden überlappende Teilchen die gemeinsame Hintergrundkopie von Godot. Die Größe der Sprites und ihre Verdeckung sind angenähert. Damit Zug und Lawine den Feuerball nicht vollständig verschlucken, zeichnet Godot das Feuer ohne Tiefentest. Dadurch kann es auch vor einer verdeckenden Wand erscheinen. Splitter und Rauch berücksichtigen die Tiefe. Die Begrenzung auf 200 Einträge gilt in Godot je Fahreransicht für Explosionen, in der Windows-Fassung teilen sich mehrere Effekttypen den Speicher.

## Prüfungen

64 Python-Tests und 19 Godot-Testskripte im Quellprojekt bestanden. In der neu konvertierten Klassikfassung bestanden zehn Testskripte, im aktualisierten Arbeitsprojekt sechs. Die Grafiktests prüften den Bahnübergang, die Lawine und beide Duellansichten. Eine Pause hält den Teilchenzähler an. Der reguläre Start mit anschließendem automatischen Beenden lief ohne Fehlermeldung. ZIP, lokale Ressource und die 21 geänderten Projektdateien wurden verglichen. Originaldateien, Rohmessungen, Bilder und spielbare Projekte bleiben lokal.
