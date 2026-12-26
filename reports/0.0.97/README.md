# 0.0.97 · Schräg auf die untere Straße

## Vergleich mit der Windows-Fassung

Die drei kurzen Anläufe aus [0.0.96](../0.0.96/README.md) und zwei weitere Fahrten in Kanada stammen aus dem Zeitrennen mit dem Schulbus auf „Anfänger“. Bei den beiden neuen Fahrten steuerte der Fahrer auf der letzten Geraden leicht nach links bzw. rechts. Die Startlinie war in der separaten Wine-Kopie vorverlegt. Die ausführbare Datei entsprach der hochgeladenen Windows-Fassung. Die Startmarkierungen der Testkopie wurden anschließend wiederhergestellt.

Bei rund 67 km/h stand die Fahrzeugmitte schon über der Böschung. Die beiden hinteren Messpunkte meldeten beim Aufprall noch die untere Straße. Bei rund 77 km/h lagen alle vier Messpunkte auf Fels. Beide Male explodierte der Bus. Der Zeitpunkt ergibt sich aus der Fallrate beim ersten erfassten Flugzustand und beim Aufprall. Die Rate nimmt pro Schritt um 0,2 zu und wechselt bei diesen harten Kontakten auf das −0,2-Fache.

| km/h beim ersten Flugmesspunkt | Fläche hinten und vorn | Schritte bis zum Aufprall | Ortsfehler 0.0.96 | Ortsfehler 0.0.97 |
| ---: | --- | ---: | ---: | ---: |
| 42,9 | Straße, Straße | 77 | 3,4 cm | < 1 mm |
| 52,1 | Straße, Straße | 80 | 3,2 cm | < 1 mm |
| 55,7 | Straße, Straße | 82 | 16,8 cm | < 1 mm |
| 67,0 | Straße, Fels | 87 | 98,3 cm | < 1 mm |
| 76,8 | Fels, Fels | 80 | 50,8 cm | < 1 mm |

Verglichen wird die dreidimensionale Position an der Karosserieunterkante mit der Windows-Messung, für den Spieler bei 120 Hz. Die 9,2 cm im vorigen Bericht beziehen sich nur auf den horizontalen Abstand des dritten Versuchs. Der [Anfahrttest](../../game/tests/approach.gd) spielt alle fünf aufgezeichneten Flugzustände auch mit der Gegnerphysik bei 72 Hz ab. Für jeden Lauf werden Ort, Schritt, Flächenkennungen und der verfehlte Sprung geprüft. Diese Gegenprobe übernimmt die Anfangsdaten des Spielers. Sie misst keine eigenständige Anfahrt der Windows-KI.

## Bodenprüfung

Die [Flugberechnung](../../game/tracks/flight.gd) übernimmt für Kreuzungen die Höhenprüfung aus dem Bereich `0x4256f9` bis `0x425945`. Solange mindestens ein Messpunkt noch auf der unteren Straße liegt, können die anderen schon Fels erkennen. Für ungestützte Ecken gilt bei teilweiser Unterstützung die vorherige mittlere Höhe abzüglich der Fallbewegung. Bei vier Felskontakten zählen wieder die vier unmittelbar gemessenen Höhen. Die Schwelle für den Abstand zur vorherigen Höhe hängt von der Geschwindigkeit ab.

Pro Schritt wird die neue Höhe mit dem vor der horizontalen Bewegung gemessenen Boden verglichen (`0x423ac2`). Bei einem Aufprall aus der oberen Ebene bleibt die Explosion an diesem Messort (`0x423b90`). [Spieler](../../game/tracks/drive.gd) und [Gegner](../../game/tracks/rival_flight.gd) verwenden dafür dieselbe Berechnung. Die gesonderten Abfragen für steile Wände und Wasser bleiben erhalten.

Die Logik greift bei unteren Straßen mit Kennungen 20 bis 29 sowie beim Übergang zu Fels 110. Die Abfrage der Auflageflächen für die obere Ausfahrt läuft währenddessen weiter. Ein Test mit Smoke in den USA zeigte, dass sonst in beiden Spiegelvarianten der letzte Höhenwert für die Ausfahrt fehlte. Das reguläre Durchfahren der unteren Straße bleibt möglich.

## Grenzen

Die Anfahrt kann weiter vom Original abweichen. Beim schnelleren direkten Treffer mit 132,2 km/h am gegenüberliegenden Fels sind die hinteren Messpunkte auf Fels und die vorderen bereits auf der oberen Straße. Dort bleibt der horizontale Unterschied von rund 42 cm. Die neuen Messungen belegen die fünf kurzen Flugbahnen in Kanada. Andere Kurse werden in Godot geprüft.

## Prüfungen

- Bei 43 m/s Anfangstempo kamen von 484 Versuchen mit Gas 33 zu kurz, von 242 mit Gaswegnahme 127. Dieselben Wagen verfehlten dieselben Sprünge wie in 0.0.96. Alle Absturz- und Rückkehrprüfungen in diesen Reihen bestanden.
- Die Godot-Tests für Anfahrten, Ebenen und 88 KI-Sprünge liefen in der versionierten und der editierbaren Fassung. Hinzu kamen in der versionierten Fassung Klippen, Kuppen, Wasser, Leitplanken, Rückkehr, Streckenhindernisse und Gegnerbewegung.
- 88 Python-Tests bestanden. Die 912 Archivdateien, darunter die sieben Minikarten, wurden mit dem lokalen Projekt verglichen. Originaldateien und Messreihen bleiben lokal.
