# 0.0.100 · Aufprall am Gegenhang

## Drei Abweichungen

Beim schrägen Sprung des Coop in Kanada lag der Aufprall in [0.0.98](../0.0.98/README.md) rund 26 cm hinter dem gemessenen Punkt. Die Windows-Aufzeichnung zeigt beim Kontakt nur einen der beiden vorderen Messpunkte auf der oberen Straße. Die anderen drei melden Fels. Innerhalb von Schritt 67 trifft die Fahrzeugmitte in Godot bei der Vorwärtsbewegung die Wand. Im Original entscheidet bereits das Absenken an der Ausgangsposition über den Absturz.

Die [Flugberechnung](../../game/tracks/flight.gd) berücksichtigt die Reihenfolge der Windows-Routinen bei `0x423ac2` und `0x423b90`. Beim Felskontakt prüft sie die Fallbewegung über den ganzen 72-Hz-Schritt gegen die zuvor ermittelte Bodenhöhe. Wenn dieser Schritt zum Aufprall führt, bleibt der Messort auch über kürzere Teilschritte hinweg erhalten. Die horizontale Wandprüfung bleibt für andere Treffer aktiv.

[Spieler](../../game/tracks/drive.gd) und [Gegner](../../game/tracks/rival_flight.gd) verwenden außerdem dieselbe Prüfung der Vorderachse an der oberen Straße. Beim Nachspielen der US-Flugbahnen trafen zwei Gegner bisher zu früh die steile Wand unter dieser Straße.

| Strecke und Wagen | Bisher | Jetzt | Windows |
| --- | --- | --- | --- |
| Kanada, Coop bei 109,9 km/h im Flug | Schritt 67, 26 cm zu weit | Schritt 67, unter 1 mm Abstand | Schritt 67 |
| USA, Evac bei 121,0 km/h im Flug | Schritt 64 | Schritt 69 | Schritt 69 |
| USA, Coop bei 123,6 km/h im Flug | Schritt 64 | Schritt 68 | Schritt 68 |

## Vergleich ab dem ersten gemessenen Flugzustand

Für alle 14 Aufzeichnungen aus [0.0.32](../0.0.32/README.md) wurden die Schritte und Bodenhöhen erneut aus den lokalen Messreihen geprüft. Bei den sieben Explosionen ergibt sich die Fallrate beim Aufprall aus dem gespeicherten Rückstoß und dem Faktor −0,2. Bei sieben Landungen unterscheidet der Vergleich zwischen direktem Kontakt und dem folgenden Schritt mit einer bereits um 0,2 erhöhten Rate.

Der [Anfahrttest](../../game/tests/approach.gd) spielt die Werte bei 120 Hz für den Fahrer und bei 72 Hz für den Gegner mit den Achspositionen desselben Fahrzeugmodells ein. Bei allen 14 Fällen stimmen Ergebnis und Schritt mit der Aufzeichnung überein. Die gemessene Bodenhöhe weicht jeweils weniger als 1 mm ab. Für sieben Explosionen und drei unmittelbar erfasste Landungen gilt diese Grenze auch für die räumliche Position. Bei den übrigen vier Landungen ist der genaue horizontale Kontaktpunkt in Windows zwischen zwei Messungen. Geprüft werden dort die vorherige Bodenhöhe, die Rückprallrate sowie die Übereinstimmung von Spieler und Gegner in Godot.

Die Gegenprobe mit einem Gegner isoliert die Flugbewegung. Die tatsächliche Anfahrt einer Windows-KI kann anders verlaufen. Bei den 25 Anfahrten ab Gaswegnahme liegen die maximalen Abweichungen weiterhin bei 0,80 m und 2,11 m/s beim Absprung sowie 1,71 m beim Aufsetzen oder Absturz.

## Prüfungen

- Bei 43 m/s Anfangsgeschwindigkeit verfehlten mit Gas 33 von 484 Versuchen die Landung, bei Gaswegnahme 128 von 242. Dieselben Wagen verfehlten dieselben Sprünge wie zuvor. Alle Prüfungen auf Aufprall und Rückkehr bestanden.
- Godot 4.8 prüfte Anfahrten, 88 KI-Sprünge und Fahrbahnebenen im Versionsordner und im editierbaren Projekt. Hinzu kamen Klippen, Kuppen, Wasser, Leitplanken, Rückkehr, Hindernisse und Gegnerbewegung im Versionsordner.
- 88 Python-Tests bestanden. Alle 914 ZIP-Einträge stimmen mit dem Versionsordner überein. Sieben Minikarten und Stichproben der Effekte und Geräusche wurden lokal geprüft. Originaldateien und Messreihen bleiben lokal.
