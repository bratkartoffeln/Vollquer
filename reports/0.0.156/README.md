# 0.0.156 · Felswand und Kreuzungen

## Brasilien

Wer nach der großen Schanze umdreht und von Abschnitt 193 zur Felswand fährt, trifft nun auf drei zusammenhängende Begrenzungen über rund 41 Meter. Die zuvor sichtbaren türkisen Linien gehörten zur Querstraße darüber. Die ergänzten Kanten erscheinen bei aktivem DEBUG in Pink.

An der zweiten Wasserfallpassage liegen drei Gischtquellen vom Typ 358. Im Originalraster verläuft die Fahrbahn über zwei Dreiecke mit Kennung 6. In Gegenrichtung wie auf dem Bildschirmfoto folgt links 80 und rechts 110. Davor und danach liegt links 90 und rechts neben der oberen Straße 11 wieder 110. Damit ist die rechte Kante nur im nassen Abschnitt von rund 13,6 Metern gesichert. Die Gischt bildet keine Querwand. Diese Aussage stützt sich auf die lokalen MSH-, PLC- und SRF-Daten und die Windows-Kontaktlogik. Eine neue Fahrt im Windows-Spiel wurde hier nicht aufgezeichnet.

## Überlagerte Fahrbahnen

Die Windows-Routine bei `0x428b00` berücksichtigt zusätzliche Flächen auf der oberen Fahrbahn. Entgegengesetzt gerichtete Kanten heben sich in der Projektion auf, wenn die Endpunkte horizontal je Achse weniger als 16 Karteneinheiten auseinanderliegen. Godot nutzt diesen Vergleich für die importierten Übergänge mit 110 und 131. Drei Stichproben auf beiden Seiten einer freien Kante sichern die Ergänzungen am Boden ab. Bei einem Höhenwechsel an einer Kuppe wird ein bereits gemeldeter Kontakt noch auf der bisherigen Fahrbahn geprüft.

Elf ergänzte Stücke verteilen sich auf die USA (4), Brasilien (3), Österreich (1) und Island (3). Die Auswahl über das importierte Raster ist eine Annäherung an die Windows-Routine. Ein automatischer Vergleich aller 3.284 Kanten ersetzt keine Fahrt aus jedem Anfahrtswinkel. An eng benachbarten Flächen kann die Fahrzeugbox eine andere Kante treffen als die am Mittelpunkt geprüfte.

## Prüfung

- Vor der Korrektur stürzte der Coop bei zwei von neun Anfahrten ab. Danach wurden alle neun Anfahrten mit 20 m/s je Streckenrichtung einschließlich Spiegelung abgefangen. Die frühere Beschriftung als Schulbus war falsch. Der Bus wurde in 0.0.157 separat geprüft. Zusätzlich gab es 99 erfolgreiche Anfahrten mit allen elf Wagen bei 32 m/s auf der normalen Strecke.
- Die beiden Wasserfalltests vergleichen pro Spiegelvariante 12 und 14 Randstücke mit der Debuganzeige. Bei vier Längsfahrten durch die zweite Gischt gab es keinen Stoß.
- 102 aufgezeichnete Windows-Kontakte ergaben höchstens 0,000341 m/s Abweichung. Die zusätzlichen Flugschritte sind synthetische Tests. An der US-Kreuzung bleibt die obere Kante offen, während die anschließende geschlossene Leitplanke in drei Höhen greift.
- 89 Python-Tests und 16 Godot-Prüfungen bestanden. Das lokale ZIP wurde mit allen 927 Dateien verglichen. Originaldaten, Testbilder und Builds bleiben lokal.
