# 0.0.157 · Bodenwellen, Steine und Wasserfall

## Unebene Fahrbahn

Die [Darstellung](../../game/tracks/classic_camera.gd) richtete die ganze Karosserie nach dem einzelnen Dreieck unter der Fahrzeugmitte aus. Beim Wechsel zum Nachbardreieck konnte sich die Neigung schlagartig ändern. Im Flug wirkte die Ausrichtung bis zu einem Höhenabstand von 1,6 in den komprimierten Kartenkoordinaten nach.

Für Längs- und Querneigung werden jetzt je zwei Stellen vor und hinter beziehungsweise links und rechts der Fahrzeugmitte abgetastet. Die Abstände von 1,65 und 0,90 sind für die Darstellung gewählt. Steile Höhensprünge erhalten weniger Gewicht. Sobald sich der Wagen hebt, klingt die Ausrichtung an der Fahrbahn aus. Ab der bestehenden Flugschwelle von 25 Karteneinheiten (0,525 in der Physik) gilt die freie Fluglage. Federung, Schwerkraft und Absprung bleiben unverändert.

- Auf allen sieben Kursen wurden aufeinanderfolgende Mittelpunkte mit 5 bis 22 Metern Abstand in höchstens 20 cm lange Schritte geteilt. Messungen außerhalb der Fahrbahn oder mit mehr als 0,7 Höhenunterschied zur Verbindungslinie wurden ausgelassen. In 88.375 Vergleichen änderte sich die Hochachse vorher 1.003-mal und danach 40-mal um mehr als vier Grad. An einzelnen Übergängen bleiben größere Änderungen, insbesondere in den USA und Österreich. Die Stichprobe misst die Geometrie, keine Bildrate.
- Der [Kameratest](../../game/tests/camera.gd) prüft eine steile Stelle im Regenwald in beiden Spiegelvarianten. Der größte Wechsel liegt dort bei 7,67 Grad. Die [Radprüfung](../../game/tests/fleet.gd) kontrolliert alle elf Wagen nach der Regenwaldschanze. Bei den geprüften Stellungen lag der tiefste Reifen rund 1,12 cm im Boden.
- Auf einer Kanada-Runde hob der Schulbus viermal an normalen Kuppen und zweimal an Rampen ab. Die [aufgezeichneten Höhen](../../game/tests/crests.gd) an drei kurzen Kuppenfahrten stimmen bei 72 und 120 Hz jeweils auf weniger als einen Millimeter mit den Messpunkten überein.

## Gold Rush

Bei den losen Steinen (Typ 152) liest die Windows-Fassung bei `0x427ce0` die mittlere Verschiebung der beiden Achsen. Der Fahrzyklus aktualisiert diese bei `0x4231be` und `0x4231e2` mit 72 Hz. Die Stoßrechnung bei `0x429230` arbeitet auf Kopien. Ab `0x429dad` wird die Drehrate ins Fahrmodell zurückgeschrieben. Die beiden temporären Verschiebungen des Wagens werden übersprungen. In Godot hatte der berechnete Gegenstoß direkt das Antriebstempo verändert und den Wagen bei einem mittigen Treffer teilweise rückwärts geschickt.

[Spieler](../../game/tracks/moving.gd) und [Gegner](../../game/tracks/field.gd) behalten beim Kontakt mit losen Gegenständen ihre lineare Geschwindigkeit. Seitliche Treffer können sie drehen. Die Verschiebung wird aus der aktuellen Geschwindigkeit für einen Fahrschritt geschätzt. Dadurch kann sich die Bewegung bei Kurvenfahrt oder auf einer Steigung noch von der Windows-Fassung unterscheiden. Die Gegenstände bewegen sich weiterhin mit 36 Hz. Die kürzere Eingangsverschiebung ändert auch die Wurfweite der Hütchen. Rollende Felsbrocken auf festen Bahnen nutzen eine eigene Kollisionslogik.

Der [Steintest](../../game/tests/stones.gd) prüft einen mittigen und zwei seitliche Treffer mit dem Bus bei 26 m/s. Alle elf Steine prallten in beiden Spiegelvarianten ab und kamen zum Stillstand. Eine gleichzeitige Aufzeichnung derselben Treffer in Windows liegt nicht vor.

Die im Bildschirmfoto offene Wand neben den Steinen entspricht vier in [0.0.156](../0.0.156/README.md) ergänzten Kanten. Bei 24 Anfahrten mit 20 m/s aus drei Winkeln, jeweils normal und gespiegelt, wurde der Bus abgefangen. Die pinke Debuganzeige schließt dort an die beiden türkisen Enden an.

## Wasserfälle

Die nasse Landekante in Kanada mit Fahrbahncode 6 neben 131 erhält eine einseitige Begrenzung. Gegen den Wasserfall wurden sechs Busfahrten abgefangen. Die Sprungtests in Rennrichtung mit und ohne Nitro bestanden. Bei der Kontrolle aller sieben Karten kam nur dieses eine Randstück dazu.

Im Bericht zu 0.0.156 war der Coop als Schulbus beschriftet. Der [Klippenversuch](../../game/tests/cliffs.gd) verwendet jetzt den Schulbus. An der Felswand nach der Regenwaldschanze hielten alle 18 Anfahrten. Bei der zweiten Gischt im Regenwald gelangen die vier Längsfahrten in beiden Richtungen und Spiegelvarianten ohne Stoß.

## Lichteffekte

In den sieben lokalen Farbtabellen ergeben beim hellsten Warnlicht 301 Bildpunkte reines Weiß. Die blauen Sterne verwenden teilweise dieselben Farbstufen wie die Polizeileuchten. Die [Mischung](../../game/tracks/fire.gdshader) lässt bei Sternen und Warnlichtern nach der ursprünglichen Farbzuordnung zusätzlich 18 Prozent der darunterliegenden Farbe durch. Dieser Anteil ist eine gestalterische Anpassung. Das Polizeilicht bleibt unverändert. Bei sich überlagernden Partikeln liefert die vorherige Schicht die darunterliegende Farbe.

Die [Bildprüfung](../../game/tests/layers.gd) vergleicht auf zwei Kursen je zwei Sterne, zwei Polizeileuchten und drei Warnlichtbilder. Der [Lampentest](../../game/tests/mist.gd) prüft in Japan 17 sichtbare und zwei verdeckte Lichter.

## Paket

89 Python-Tests und 17 Godot-Prüfungen bestanden. Das lokale ZIP wurde mit allen 927 Dateien verglichen. Originaldaten, Testbilder und Builds bleiben lokal.
