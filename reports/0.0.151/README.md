# 0.0.151 · Auffahrkontakte

## Ein Bewegungsschritt zu spät

Beim Start in den USA traf der zweite Gegner den stehenden Schulbus zum zweiten Mal im 38. Bewegungsschritt. In Godot erfolgte der Stoß erst im 39. Schritt. Der Gegner stand im 38. Schritt rund 24,5 cm von seiner Windows-Position entfernt. Das entspricht dem Versatz beim Aufprall. In der Karibik war es umgekehrt. Dort hatte Godot den Stoß im 35. Schritt bereits ausgeführt.

Die [Gegnerbewegung](../../game/tracks/field.gd) läuft mit 72 Schritten pro Sekunde. Die Physik des Spielerwagens läuft normalerweise mit 120. Beim Vergleich der Karosserien hatte der Gegner seinen Schritt schon beendet, während der Spielerwagen noch am Anfang seines Physikschritts stand.

Die [Kontaktberechnung](../../game/tracks/contact.gd) bestimmt die horizontale Position und Ausrichtung des Spielerwagens zum Zeitpunkt des Gegnerschritts. Die Gegner verwenden dieselbe Position beim Ausweichen. Nach dem Stoß wird der Weg korrigiert, den Godot sonst schon vor dem Kontakt mit dem neuen Tempo zurücklegen würde. Die Höhe der Karosserie wird senkrecht abgezogen, damit sich der Mittelpunkt am Hang gegenüber den Radmessungen nicht verschiebt. In der Luft bleibt die bisherige Flugberechnung zuständig.

Die [Motorberechnung](../../game/tracks/handling.gd) liest das Tempo in der Mitte eines Befehlsintervalls. Fällt ein Stoß erst danach in denselben Physikschritt, bleibt das Tempo vor dem Stoß für diese Messung erhalten.

## Messungen

Der [Kontakttest](../../game/tests/impulses.gd) spielt die Zeitstempel bis Grün für sieben Einzelrennen auf Profi nach. Der Spieler gibt im Schulbus kein Gas. Für jeden Kurs gibt es einen Messpunkt während oder kurz nach einem frühen Kontakt. Gemessen werden die horizontalen Positionen der Kollisionskörper. In den USA lag der zweite Gegner im 38. Schritt nun 0,15 mm von der Aufzeichnung entfernt, in der Karibik im 35. Schritt 0,04 mm. Die größte Abweichung unter den 14 geprüften Positionen betrug 5,22 mm beim Bus in Österreich.

Für den weiteren Verlauf gilt das [Vergleichsverfahren aus 0.0.150](../0.0.150/README.md). Die Tabelle zeigt den mittleren Abstand der fünf Gegner zu den Windows-Positionen in Metern, rund zwei Sekunden nach Grün bei 120 Hz.

| Strecke | 0.0.150 | 0.0.151 |
| --- | ---: | ---: |
| Kanada | 0,028 | 0,028 |
| USA | 0,437 | 0,248 |
| Karibik | 0,181 | 0,094 |
| Brasilien | 0,960 | 0,319 |
| Österreich | 0,034 | 0,034 |
| Island | 0,194 | 0,213 |
| Japan | 0,076 | 0,022 |
| **Mittel** | **0,273** | **0,137** |

Nach 2,5 Sekunden sank der Mittelwert von 0,941 auf 0,579 m. In Kanada und Island nahm der Abstand zu diesem Zeitpunkt zu. Bei einem separaten Lauf mit 72 Hz sank der Mittelwert nach zwei Sekunden von 0,424 auf 0,322 m. Nach rund 2,89 Sekunden stieg er bei 72 Hz von 1,706 auf 2,111 m. Die Annäherung innerhalb des Physikschritts verwendet das ankommende Tempo und die Drehgeschwindigkeit. Beschleunigung und Reifenkräfte wirken in Godot weiterhin über den Physikschritt. Die Startmessungen belegen keine vollständige Übereinstimmung über eine Runde.

## Prüfungen

Die Tests umfassen die drei Zeitpunkte der Geschwindigkeitsmessung vor und nach einem Stoß, vier aufgezeichnete Fahrzeugkontakte, Fahrzeuggrenzen aller elf Modelle, die sieben Startfelder und das Duell. Zwei lokale Netzwerkprozesse bestätigten auf Island Salto am Geysir, Explosion an der Vulkankugel, Zielreihenfolge und Zeiten. Die 89 Python-Tests bestanden. Alle 927 Archiveinträge und sieben Minikarten wurden lokal geprüft. Originaldaten, Aufnahmen und konvertierte Projekte bleiben außerhalb von Git.
