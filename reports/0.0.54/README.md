# 0.0.54 · Klippen, Rückprall und rollende Brocken

## Probefahrt

In Moosejaw Falls liegt bei etwa 44 Prozent der Runde links eine offene Flanke bei den Hütchen. Bei etwa 72 Prozent liegt eine weitere rechts. Auf Snake Island lohnt sich bei rund 44 Prozent ein Blick nach links. Die Angaben beziehen sich auf die normale Fahrtrichtung und die Länge der importierten Rennlinie. Auf Lost Ruins springt der Schulbus nach einer schnellen Landung am Gefälle ein zweites Mal hoch.

## Kanten aller sieben Strecken

Die Windows-Fassung prüft bei `0x424ec3` vier Karosserieecken und bei Bedarf ein zweites, verkleinertes Rechteck. Die Oberflächen 80 und 90 setzen die Kontaktmarkierung. Bei 110 und 131 hängt sie von der Fahrbahnebene ab. Auf der oberen Fahrbahn darf der Wagen an diesen Flächen über die Kante hinaus. 79 allein setzt die Markierung nicht. Die Wandprüfung bei `0x422ce9` wertet die Markierung aus. Die [Godot-Umsetzung](../../game/tracks/flight.gd) behält sie zwischen zwei Abtastungen mit 72 Hz bis zur Stoßberechnung mit 36 Hz. Die Hütchen dienen der Orientierung. Auch vor festen Wänden stehen solche Objekte.

Der [Kantentest](../../game/tests/edges.gd) fährt mit dem Schulbus aus 5,5 m Entfernung mit 20 m/s rechtwinklig auf jede Kante zu. Für die Tabelle wurden die Endpunkte aus den eigenständigen Fassungen 0.0.53 und 0.0.54 paarweise zugeordnet. Die beiden rechten Spalten zählen nur Anfahrten, die vorher mit einem Bandentreffer endeten.

| Strecke | Kanten | Direkte Abstürze vorher | Jetzt | Neu auf tieferer Straße | Sonstiger Ausgang |
| --- | ---: | ---: | ---: | ---: | ---: |
| Moosejaw Falls | 456 | 6 | 13 | 2 | 3 |
| Gold Rush | 374 | 6 | 6 | 2 | 0 |
| Snake Island | 492 | 3 | 10 | 0 | 0 |
| Lost Ruins | 469 | 7 | 16 | 0 | 0 |
| Yodel Peaks | 533 | 1 | 1 | 1 | 0 |
| Cape Thor | 401 | 12 | 16 | 7 | 2 |
| Tokyo Bullet | 559 | 6 | 13 | 0 | 0 |
| Gesamt | 3.284 | 41 | 75 | 12 | 5 |

Von 51 entfallenen Treffern führten 34 zum Absturz, 12 auf eine tiefere Straße und drei in einen Sprung. Zwei Fahrten verfehlten die Zielkante. Keiner dieser 51 Fälle lag an einer Fläche 80 oder 90. Die [Stichprobe](../../game/tests/cliffs.gd) fährt je eine Stelle pro Strecke auch gespiegelt an und prüft nach dem Absturz die Rückkehr.

Mit zusätzlichen schrägen Anfahrten ergaben sich 3.572 Versuche und 143 direkte Abstürze ohne Rückkehrfehler. Bei 126 Versuchen fehlte eine brauchbare Anfahrt, 19 verfehlten die Kante und 16 blieben im Messfenster unentschieden. Ein Wagen stürzte erst weiter entfernt ab. Die Zahlen beschreiben die Godot-Fahrten. Für eine Einzelbestätigung im Original fehlen entsprechende Fahrten an jeder Kante. Die eigentlichen Wandsegmente stammen weiterhin aus dem Import.

## Landung und Zusammenstöße

Die Windows-Routine bei `0x423b1c` kehrt oberhalb einer Fallrate von acht Höheneinheiten je Schritt 20 Prozent der Rate um, begrenzt auf 15. Bei kleineren Raten halbiert sie den Wert. Die [Radaufhängung](../../game/drive/kiesel.gd) lässt den berechneten Rückprall bis zum nächsten Straßenkontakt zu. Über 52,5 cm Abstand folgt der Spieler wieder der freien Flugbahn. Bei der [Anfahrt in Brasilien](../../game/tests/jumps.gd) mit 50 m/s steigt der Bus nach dem ersten Aufsetzen in beiden Richtungen um 0,919 m. Das ist ein Godot-Messwert. Die zweite Landung erhöht den Rampenzähler kein zweites Mal.

Die bisherigen Stoßwerte stimmen für den unmittelbaren Kontakt mit den Windows-Aufzeichnungen überein. Deshalb bleiben die Koeffizienten von 0,18 an einer festen Wand und 0,6 zwischen zwei Fahrzeugen erhalten. Die Drehung hängt auch von der Lage des Kontaktpunkts ab. Die Messung belegt den ersten Stoß, die Reifenkräfte in den folgenden Sekunden können abweichen.

| Aufzeichnung | Kontakte | Größter Geschwindigkeitsfehler | Größter Drehratenfehler |
| --- | ---: | ---: | ---: |
| [Leitplanke](../../game/tests/rails.gd) | 102 | 0,000341 m/s | 0,000093 rad/s |
| [Zwei Wagen](../../game/tests/impulses.gd) | 93 | 0,000086 m/s | 0,000015 rad/s |

Für den halben Schritt vor dem Bandentreffer schätzt der Test Position und Winkel aus den aufgezeichneten Geschwindigkeiten.

## Felsen und Lawine

Die Höhenachse der Karte verwendet 0,021 m je Einheit, beide waagerechten Achsen 0,045 m. Die Kamera gleicht den Unterschied für die Landschaft aus. Bei einem rollenden Modell vertauscht eine Vierteldrehung die Achsen schon vor diesem Ausgleich. Dadurch wurde ein ursprünglich kugeliger Brocken in einer Richtung schmal und in der anderen lang.

Die [Modelle](../../game/tracks/moving.gd) erhalten ihren einheitlichen Maßstab jetzt lokal vor der Drehung. Die Geländedarstellung verschiebt nur den Mittelpunkt. Das betrifft zwei Felsen in Gold Rush, zwei in Lost Ruins, 19 Schneebrocken in Yodel Peaks und zwei Felsen in Cape Thor. Die originalen unregelmäßigen Flächen, POS-Bahnen und bisherigen Kollisionsprüfungen bleiben erhalten. Die Korrektur gilt im laufenden Spiel. Die ungestartete Szene im Editor verwendet weiter die Kartenkoordinaten.

## Prüfungen

64 Python-Tests, zwölf Godot-Testläufe im eigenständigen Projekt und sieben im Arbeitsprojekt bestanden. Die [Hindernisprüfung](../../game/tests/hazards.gd) erfasste alle 25 Modelle. Im OpenGL-Test zog die Lawine den Wagen rund 14 m mit sich. Es folgten eine Explosion und die Rückkehr auf die Fahrbahn. Zwei Modelle wurden zusätzlich bei 0°, 45° und 90° gerendert. Die 13 geänderten Godot-Dateien stimmen in Quelle, Arbeitsprojekt, Testfassung und geprüftem ZIP überein.
