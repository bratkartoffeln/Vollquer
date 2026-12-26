# 0.0.46 · Wie die Gegner Kurven und Gabelungen anfahren

Auf der langen Anfahrt zur ersten Gabelung in Kanada zielen die Gegner schon vier Tore vor der Abzweigung auf ihre Straßenhälfte. Vor Kurven gehen sie abhängig von Sichtweite, Belag, Steigung und Richtungswechseln vom Gas. Beim Überholen berücksichtigen sie die Position der Achsen beider Wagen.

## Beobachtungen in der Windows-Fassung

Die Messungen stammen aus der hochgeladenen deutschen Fassung in einer separaten Wine-Kopie. Im Profi-Rennen auf Moosejaw Falls fuhr der Spieler den School Bus. Die fünf Gegner belegten die Fahrzeugplätze 9, 6, 1, 3 und 4.

- Die Eingaben wechselten im Abstand von rund 28 ms in der Reihenfolge der Startplätze. Der Spielerplatz belegt einen Zeitschritt. Jeder Gegner behält seinen Befehl für sechs Schritte bei. Der [Rennablauf](../../game/tracks/field.gd) taktet diese Entscheidungen unabhängig von der Physikfrequenz.
- Die Windows-Routine ab `0x415334` teilt die Zufahrt, wenn im TRI-Datensatz an Byte 109 eine 1 oder 2 steht. Die beiden Werte geben vor, welche Hälfte zur Hauptroute führt. Insgesamt trifft das auf 33 von 1.519 Toren zu. Der [Import](../../tools/local_game.py) übernimmt außerdem die Höhen der ersten Kante und der Tormitte. Ältere VQI1- und VQI2-Daten bleiben lesbar.
- Die [Gegnersteuerung](../../game/tracks/rival_driver.gd) ermittelt die Sicht durch die Tore in 1, 2, 3, 4, 6 und 8 Abschnitten Entfernung. Die Sichtprüfung verwendet die um 18 Karteneinheiten eingerückten Enden. Die Mittelpunkte und die eingerückten Enden werden getrennt auf ganze Einheiten gekürzt. In der Kurve verringert der Faktor ab `0x413c7f` die verfügbare Leistung. Der Gasbefehl wird auf ganze Prozent gekürzt.
- Bei einem Bremsbefehl ab `0x4149b2` fällt das Gas weg. Die Vorgabe in einer Bremszone bestimmt die Stärke bis höchstens 50. Bei diesem Wert blockieren die Räder noch nicht. Der Motor bremst den rollenden Wagen. Der Sonderwert 500 gibt Vollgas.
- Bis 45 Grad Schlupfwinkel fließen 15 Prozent des Unterschieds zwischen Fahrtrichtung und Karosserie in die Lenkung ein. Ab `0x4141ea` entscheidet der Abstand zum nächsten Wagen. Liegt dessen Hinterachse von der eigenen Vorderachse aus innerhalb von ±0,3 Radiant, kann der Fahrer ausweichen. Die Reichweite hängt von der Klasse ab. Die Verhältniszahl der Abstände zu den beiden Fahrbahnrändern beeinflusst die Ausweichseite.

## Messvergleich

Der [Test](../../game/tests/rival_inputs.gd) setzt Position, Ausrichtung, Bewegungswinkel, Geschwindigkeit und Abstand zum nächsten Wagen für jeden Befehl neu. Die Tabelle erfasst Änderungen des gemessenen Lenkwerts in positiven Abschnitten 1 bis 166 außerhalb von 33 bis 54. An Abzweigungen kann die gewählte Route von der Hauptroute im Einzeltest abweichen. Die Messreihen bleiben lokal.

| Testfahrt | Befehle | Gas exakt | Lenkung unter 1 Punkt Abweichung auf der Skala von −100 bis 100 |
|---|---:|---:|---:|
| Vergleich der Streckentore | 490 | 446 | 344 |
| Separate Aufzeichnung | 383 | 337 | 252 |

Die Messung erfasst den Zustand nach einem Wechsel des Befehls. Wagen und Steuerung können dabei bereits aus unterschiedlichen Physikschritten stammen. In 429 Fällen stimmte das aus der Position berechnete Seitenverhältnis auf weniger als 0,001 mit dem gespeicherten Wert überein. Davon traf Godot 407 Gaswerte exakt und 346 Lenkwerte auf weniger als einen Punkt. Sechs feste Beispiele und die entsprechende Spiegelung prüfen die Rechnung bei jedem Testlauf.

## Grenzen und Prüfungen

Die Wagen folgen weiter einer Führungslinie mit seitlicher Bewegung. Die Umsetzung des Lenkbefehls in eine gefahrene Kurve, die Begrenzung beim dichten Auffahren, der Höhenfilter an Überführungen und das Verhalten beim Festfahren bleiben Annäherungen. Der Messvergleich bewertet einzelne Entscheidungen. Er sagt nichts über die Abweichung nach einer ganzen Runde aus.

Alle 63 Python-Tests und die Godot-Prüfungen für Eingaben, Turbo, Bremsung, Motoren, Haftung, Hindernisse, Plattdrücken, Kontakte und Sprünge liefen ohne Fehler. Im Test der Abzweigungen kamen alle fünf Gegner auf jeder der sieben Strecken in beiden Varianten über die Ziellinie. Auch das eigenständige Godot-Projekt bestand den Rundentest. Im gerenderten Rennen blieb die Minikarte sichtbar. Die sieben bearbeitbaren Szenen erhielten nur die zusätzlichen Navigationsdaten. Das ZIP wurde auf Integrität und Übereinstimmung der geänderten Dateien geprüft.
