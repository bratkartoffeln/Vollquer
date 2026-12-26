# 0.0.98 · Die obere Kante der Kreuzung

## Schulbus auf „Anfänger“ in Kanada

Für zwei weitere Fahrten in der Windows-Fassung wurde der Startpunkt im Zeitrennen einer separaten Wine-Kopie vorverlegt und anschließend wiederhergestellt. Der Bus fuhr über die erste Schanze über der querenden Straße. Der zweite Nitro-Tastendruck erfolgte in der Anfahrt etwas früher als beim ersten Versuch.

| Versuch | Tempo beim ersten Flugmesspunkt | Ergebnis | Schritte bis Kontakt |
| --- | ---: | --- | ---: |
| Ohne Nitro aus [0.0.96](../0.0.96/README.md) | 132,2 km/h | Heck am Fels, Explosion | 51 |
| Spätes Nitro | 139,8 km/h | Heck am Fels, Explosion | 53 |
| Früheres Nitro | 153,4 km/h | Landung auf der oberen Fahrbahn | 51 |

Bei beiden Explosionen meldeten die hinteren Messpunkte Fels 110 und die vorderen Straße 10. Bei der knappen Landung ist die nächste Windows-Aufzeichnung schon einen Schritt im Rückprall. Die gespeicherte vorige Bodenhöhe und die Änderung der Fallrate erlauben den Vergleich des Kontaktzeitpunkts. Zum nächsten aufgezeichneten Ort sind es horizontal 52 cm. Aus diesen Fahrten ergibt sich keine allgemeine Mindestgeschwindigkeit.

## Umsetzung und Grenzen

Die [Flugberechnung](../../game/tracks/flight.gd) führt die Höhenmessung aus [0.0.97](../0.0.97/README.md) an der oberen Ausfahrt weiter. Beim Schritt vor der horizontalen Bewegung entscheidet die neue Höhe der Unterkante über den Kontakt. Auch bei einer einzelnen verbleibenden Felsecke kann ein Höhenanstieg um mehr als 35 Karteneinheiten zum Aufprall führen (Windows-Bereiche `0x423ac2`, `0x423b90`, `0x423bc0`). Bei wieder vollständig erreichter Fahrbahn bleibt die Bodenabfrage für den gesamten 72-Hz-Schritt gültig, auch wenn mehrere Godot-Teilschritte nötig sind.

Der [Anfahrttest](../../game/tests/approach.gd) prüft nun sieben gemessene Explosionen mit dem Bus für Spieler und Gegner ab dem ersten Flugzustand. Die Abweichung im Raum beträgt jeweils unter 1 mm. Für sechs weitere Aufpralle aus Kanada und den USA prüft er Schritt und Höhe zusammen mit dem Ort. Bei einem schrägen Treffer des Coop in Kanada verbleiben etwa 26 cm Abweichung. Über alle 25 Anfahrten beträgt die maximale horizontale Abweichung mit Anfahrt rund 1,71 m. Die Gegner erhalten zum Vergleich die Flugwerte des Spielers.

## Prüfungen

- Bei 43 m/s Anfangsgeschwindigkeit waren mit Gas 33 von 484 Sprüngen zu kurz, bei Gaswegnahme 128 von 242. Ein Fall änderte sich gegenüber 0.0.97. Smoke trifft in den gespiegelten USA bei Gaswegnahme mit einer hinteren Ecke den Fels. Die Karosserie ist asymmetrisch. Für diesen Grenzfall fehlt ein direkter Windows-Vergleich. Alle Prüfungen auf Aufprall und Rückkehr bestanden.
- Godot 4.8 prüfte Anfahrten, Ebenen und 88 KI-Sprünge in beiden lokalen Fassungen, dazu in der versionierten Fassung Klippen, Kuppen, Wasser, Leitplanken, Rückkehr, Hindernisse und Gegnerbewegung.
- 88 Python-Tests bestanden. Alle 912 Archiveinträge, sieben Minikarten und Stichproben der Effekte und Geräusche wurden lokal geprüft. Originaldaten und Aufzeichnungen bleiben lokal.
