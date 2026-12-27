# 0.0.124 · Lenkung an Gabelungen

## Wo der Gegner hinlenkt

Vor einer Gabelung wählt der Fahrer eine Straßenhälfte als Ziel. Für den Abstand zu den Fahrbahnrändern verwendet die Windows-Fassung bei `0x4136e4` und `0x41372a` trotzdem die beiden äußeren Enden des aktuellen und des nächsten Tors. Die [Gegnersteuerung](../../game/tracks/rival_driver.gd) erfasst diese Enden jetzt vor dem Aufteilen. Ein nachfolgender Wagen kann den Wert beim Ausweichen verwenden.

Wenn die Sichtprüfung am zweiten Tor scheitert, verringert die Schleife bei `0x413a96` den Sichtindex auf null. Sie endet bei `0x413aa4`, bevor sie einen neuen Zielwinkel berechnet. Deshalb gilt für Gas und Steigung das erste Tor, für die Lenkung das zweite. An der zweiten kanadischen Abzweigung lenkte Wagen 1 in einer Messung mit −4,71 Punkten leicht nach links. Godot kam vorher auf +84,24 und jetzt auf −4,71.

## Vergleich auf Moosejaw Falls

Vier lokale Aufzeichnungen der Windows-Fassung liefern 2.408 Änderungen des Lenkwerts der fünf Gegner in den Abschnitten 1 bis 166. Für jeden Befehl wurden Position, Fahrtrichtung, Bewegung und Abstand zum nächsten Wagen neu vorgegeben. Die Wahl der Abzweigung wurde aus dem anschließend befahrenen Arm abgeleitet. Die Lenkskala reicht von −100 bis 100.

| Messgröße | 0.0.123 | 0.0.124 |
|---|---:|---:|
| Mittlerer absoluter Lenkfehler in Punkten | 5,71 | 3,74 |
| Lenkfehler unter einem Punkt | 1.593 | 1.662 |
| Mittlerer absoluter Lenkfehler bei Sichtweite eins, 135 Befehle | 44,01 | 8,79 |
| Lenkfehler unter einem Punkt bei Sichtweite eins | 11 | 80 |
| Übereinstimmende Gaswerte in ganzen Prozent | 1.951 | 1.951 |

An den Zufahrten 30 bis 34 und 154 bis 156 stimmte das Verhältnis der Randabstände in 49 von 135 Fällen auf weniger als 0,001 überein, zuvor in keinem. Diese Stichprobe überschneidet sich nur teilweise mit den 135 Befehlen bei Sichtweite eins. Position und Steuerbefehl können aus verschiedenen Bewegungsschritten stammen. Der Vergleich prüft Einzelbefehle. Die Abweichung über eine ganze Runde bleibt offen.

## Prüfungen

Die [Tests der Fahrbefehle](../../game/tests/rival_inputs.gd) prüfen vier Situationen an beiden Gabelungen und ihre Spiegelbilder. Bei der österreichischen Ehrenrunde ändert sich die Ausrichtung des Busses zwischen zwei Messungen um 1,16 Radiant. Der Test verwendet die vorherige Fahrzeuglage und den bestätigten Abschnitt 110. Die Vorgaben bleiben 66 Prozent Gas und voller Linkseinschlag für sechs Schritte.

Auf Island wurden alle fünf [Geysire](../../game/tests/strikes.gd) und beide [Vulkankugeln](../../game/tests/jumps.gd) in beiden Fahrtrichtungen geprüft. Ein aktiver Geysir löst einen Salto aus. Beim Sprung über den Krater führt ein Kugeltreffer zur Explosion mit Rücksetzung. Ohne Treffer landet der Bus regulär. Diese Regeln bestehen seit [0.0.109](../0.0.109/README.md).

Die Prüfung umfasst 19 Godot-Testreihen und 89 Python-Tests. Der Rundentest schickt je fünf Gegner über alle sieben Strecken in beiden Varianten. Alle 914 Einträge des lokalen Archivs wurden mit der Testfassung verglichen. Originaldaten, Aufnahmen und Testfassungen bleiben lokal.
