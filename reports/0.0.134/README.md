# 0.0.134 · Kuppen und Brücken

## Welche Höhe gilt für den Wagen?

Bei den Gegnern folgte auf die vier Reifenmessungen eine zweite Abfrage am Ende des Bewegungsschritts. Die Fahrbahnhöhe stammte vom Beginn des Schritts, die Bewegung der Federung vom Ende. Auf Brücken schloss die Höhenberechnung die Belagkennungen 10 bis 19 ganz aus. Die Gegner folgten dort der Höhe der berechneten Fahrspur.

Die Windows-Fassung ermittelt den Boden bei `0x4226c6`, bewegt den Wagen bei `0x422862` und berechnet die Höhe bei `0x42286b`. Die [Gegner](../../game/tracks/field.gd) verwenden jetzt für diesen letzten Schritt die vier zuvor gemessenen Höhen. Die [gemeinsame Berechnung](../../game/tracks/flight.gd) akzeptiert auch Brücken. Liegen Messpunkte gleichzeitig auf der Brücke und auf der unteren Straße, verwirft sie den Mittelwert.

Beim Wechsel zwischen großer und kleiner Messfläche übernimmt die Windows-Fassung bei `0x425de4` die neue Bodenhöhe als Vergleichswert des vorigen Schritts. Die Differenz bestimmt bei `0x423b00` die neue vertikale Geschwindigkeit, wenn der Wagen den Boden berührt. Solange er darüber liegt, läuft die Bewegung weiter. Dadurch kann er unter der kanadischen Überführung wie in der Aufzeichnung abheben.

## Höhenvergleich mit der Windows-Fassung

Für fünf Gegner wurden jeweils vier Abschnitte in Kanada einschließlich der Anfahrt ausgewertet. Zwischen den 1.061 Messpunkten liegen jeweils zwei oder drei Bewegungsschritte. Die Schrittzahl wurde aus Weg und Geschwindigkeit abgeleitet. Die Auswertung übernimmt zu Beginn jedes Intervalls die gemessene horizontale Position, Geschwindigkeit, Ausrichtung und Lenkung. Die Antriebskraft ist geschätzt. Höhe und vertikale Geschwindigkeit laufen innerhalb jedes Abschnitts durch. Beginnt der freie Flug während eines Intervalls, werden auch die verbleibenden Flugschritte bis zur Messung berechnet.

| Mittlerer absoluter Höhenfehler | Messpunkte | 0.0.133 | 0.0.134 |
|---|---:|---:|---:|
| Abschnitte 56–59 mit Anfahrt | 164 | 35,27 mm | 0,01 mm |
| Abschnitte 75–81 mit Anfahrt | 317 | 119,13 mm | 0,17 mm |
| Abschnitte 96–99 mit Anfahrt | 170 | 10,66 mm | 0,18 mm |
| Abschnitte 120–128 mit Anfahrt | 410 | 119,70 mm | 0,18 mm |
| Insgesamt | 1.061 | 89,01 mm | 0,15 mm |

Die größte Abweichung sank von 50,99 cm auf 1,52 cm. Sie trat nun auf der Anfahrt in Abschnitt 118 auf. Zuvor fehlten vier der neun Übergänge in den freien Flug, ein weiterer erfolgte ein Messintervall zu früh. Jetzt stimmt der Flugzustand an allen Messpunkten. Die Messintervalle lassen den genauen Absprungzeitpunkt zwischen zwei Aufnahmen offen.

## Durchgehende Fahrversuche

Zwei [Tests](../../game/tests/rival_jumps.gd) fahren ab der Startposition ohne weitere Positionskorrektur. In Abschnitt 57 hebt der dritte Wagen beim Wechsel auf die kleinere Messfläche ab. Auf der Brücke ab Abschnitt 77 steigt der fünfte Wagen rund 46 cm über die gemittelte Fahrbahnhöhe und bleibt unter der Schwelle für den freien Flug. Die größte Höhenabweichung an den zwölf Vergleichspunkten lag bei 0,22 mm. Die gespiegelten Versuche verwenden die gleichen Messwerte mit umgekehrter seitlicher Richtung.

Die Zahlen gelten für die ausgewählten Gegnerfahrten. Für die Spielerfahrzeuge mit Jolt und den Verlauf ganzer Rennen fehlt ein entsprechend genauer Höhenvergleich.

## Prüfungen

31 Godot-Testreihen und 89 Python-Tests bestanden. Dazu gehören die sieben Strecken normal und gespiegelt, 88 Sprungversuche, Fahrbahnebenen, Klippen und die vier Fahrten des Randtests mit `--drives`. Alle 914 Einträge des Testarchivs wurden mit dem lokalen Projekt verglichen. Die sieben Minikarten entsprechen den lokalen Streckendaten. Spieldateien und vollständige Messreihen bleiben lokal.
