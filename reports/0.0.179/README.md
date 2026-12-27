# 0.0.179 · Steigungswechsel auf Schanzen

Die [Fahrphysik](../../game/tracks/drive.gd) erfasst auf der Rampe alle 1/72 Sekunde eine neue Neigung. Bei 120 Hz kann die Messung zwischen zwei Godot-Zeitpunkten liegen. Bisher galt die alte Steigung bis zum Ende des Godot-Schritts. Beim geraden Rollen mit freien Rädern korrigiert das Spiel nun für den verbleibenden Zeitanteil die Hangbeschleunigung und den Weg auf beiden Kartenachsen. Die nächste Höhenmessung verwendet die korrigierte Position und Geschwindigkeit. Die Lenkbewegung aus [0.0.178](../0.0.178/README.md) bleibt separat.

## Anfahrt aus den Windows-Messungen

Der bisherige Test schätzte die Kraft aus der letzten Tempoänderung abzüglich der Hangbeschleunigung. Die Windows-Fassung liest das Tempo vor dem Bewegungsschritt bei `0x40e60d`. Beim anschließenden Motorbefehl verwendet sie dieses Tempo bei `0x44276f`, gleicht die Kraft ab `0x442b0f` an und setzt beim Ausrollen ab `0x442b45` die Verzögerung. Siehe auch [0.0.113](../0.0.113/README.md).

Der [Versuch](../../game/tests/approach.gd) nimmt für den letzten Befehl vor dem Ausrollen Vollgas im hohen Gang an. Bei zwei Schritten Abstand berechnet er den Befehl am Start. Bei drei Schritten läuft der erste Schritt noch mit der vorherigen Kraft. Ist die abgeleitete Kraft bereits durch die Haftung begrenzt, lässt sich die tatsächliche Motorkraft daraus nicht bestimmen. Der Test behält dann beim Start mit zwei Schritten Abstand die Schätzung bei. Die Positions- und Geschwindigkeitsziele bleiben unverändert.

## 25 ungespiegelte Anfahrten

Alle Entfernungen beschreiben den horizontalen Abstand beim ersten Aufprall. Die zweite und dritte Zeile vergleichen dieselben Anfangswerte und zeigen die Wirkung der Änderung im Spiel. Die Kontrolle bei 72 Hz umfasst die Anfahrt bis zum Aufprall.

| Fassung und Teststart | Median | Mittelwert | Maximum | Größter Tempofehler am Absprung |
|---|---:|---:|---:|---:|
| 0.0.178 bisheriger Start, 120 Hz | 63,37 mm | 76,24 mm | 279,65 mm | 0,16591 m/s |
| 0.0.178 neuer Start, 120 Hz | 12,19 mm | 20,72 mm | 83,56 mm | 0,09250 m/s |
| 0.0.179 neuer Start, 120 Hz | 1,69 mm | 13,28 mm | 73,69 mm | 0,07544 m/s |
| Kontrolle mit neuem Start, 72 Hz | 1,65 mm | 14,02 mm | 73,42 mm | 0,07540 m/s |

Bei gleichem Start verbessert die Korrektur 18 der 25 Aufprallpunkte. Bei den übrigen sieben wächst die Abweichung um bis zu 22,13 mm. Die beiden Evac-Vergleiche in den USA und Kanada erreichen 1,15 und 1,35 mm. Der Test prüft hier jeweils weniger als 5 mm und 0,001 m/s Tempofehler. Die Grenzwerte für alle 25 Fahrten betragen 10 cm beim Aufprall und 3 cm am Absprung.

## Grenzen der Spiegelprüfung

Die gespiegelte Strecke verwendet die gespiegelten Zielpunkte der normalen Messung. Der Wagen behält seine asymmetrischen Radmesspunkte. Bei identischem neuem Start sinkt der mittlere Abstand von 159,72 auf 155,65 mm, während der Median von 28,06 auf 29,78 mm steigt. Der größte Abstand beim US-Coop mit 46,5927 m/s beträgt 1,266 m. Im Kontrolllauf waren es 1,286 m, mit dem alten Teststart 1,190 m. Eine eigene Windows-Fahrt auf dem gespiegelten Kurs fehlt. Die Werte erlauben keine Aussage über die Genauigkeit des gesamten Spiels.
