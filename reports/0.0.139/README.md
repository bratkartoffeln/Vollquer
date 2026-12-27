# 0.0.139 · Querrutschen und Kuppenflug

## Bodenkontakt nach dem Abprall

Der Schulbus rutschte in Moosejaw Falls nach einem Stoß fast quer zur Fahrbahn. Die [Radmessung](../../game/drive/kiesel.gd) in Godot verkürzte dabei ihre Reichweite, weil sie nur die Geschwindigkeit in Richtung der Fahrzeugnase berücksichtigte. Obwohl das Originalraster unter allen vier Messpunkten Fahrbahn meldete, erreichten zeitweise weniger als zwei Radstrahlen die Straße. Dadurch gingen die bisherige Federbewegung und die Wirkung der Lenkung verloren.

Für die Reichweite der Radstrahlen zählt jetzt die gesamte horizontale Geschwindigkeit. Für die Abstände der vier Messpunkte im Streckenraster bleibt wie in der Windows-Fassung die Längsgeschwindigkeit maßgeblich. Die Reichweitenanpassung ist eine Lösung für die Godot-Federung.

### Startgerade mit Nitro

Die Steuerung folgt der Rennlinie bis zur 235-Meter-Marke und löst den Turbo nach einer vorgegebenen Strecke aus. Die Tabelle zeigt die längste zusammenhängende Zeit mit weniger als zwei Radkontakten außerhalb einer berechneten Flugbahn, gemessen in Schritten bei 120 Hz.

| Nitro ab | 0.0.138 | 0.0.139 | 0.0.139 gespiegelt |
|---|---:|---:|---:|
| 96 m | 44 | 1 | 1 |
| 97 m | 44 | 1 | 1 |
| 108 m | 14 | 1 | 1 |

Bei 96 und 97 Metern kann die Abfrage im gleichen Moment auslösen. Alle 16 Versuche je Richtung erreichten die Marke ohne Explosion und hatten höchstens einen Schritt ohne ausreichenden Bodenkontakt. Für diese frei gewählten Nitrostartpunkte liegt kein identischer Windows-Lauf vor.

## Abschnitt 18 in der Windows-Aufzeichnung

Beim [Vergleich nach dem ersten Stoß](../../game/tests/crests.gd) startet der Bus mit aufgezeichneter Lage, Geschwindigkeit, Drehung und Federbewegung. Die gemessene Bewegung passt zu einem hohen Gang, halbem Gas, gerader Lenkung und einer anfänglichen Antriebsbeschleunigung von −0,5 m/s². Diese Eingaben sind aus der Fahrt abgeleitet. Nach sieben Bewegungsschritten hebt der Bus ab. Fünf Schritte später erreicht er die letzte Messung vor dem nächsten Fahrzeugkontakt.

Ein Physikbild von Godot kann über den Abhebezeitpunkt hinausreichen. Die [Flugberechnung](../../game/tracks/drive.gd) übernimmt Richtung, Drehgeschwindigkeit und Geschwindigkeit jetzt zum Ende des letzten Schritts mit Bodenhaftung. Der folgende Vergleich verwendet den Abstand am Ende der zwölf Schritte und den Betrag der Abweichung der Geschwindigkeitsvektoren.

| Abweichung | 0.0.138 bei 120 Hz | 0.0.139 bei 120 Hz | 0.0.139 bei 72 Hz |
|---|---:|---:|---:|
| Position | 3,52 mm | 8,53 mm | 0,03 mm |
| Geschwindigkeit | 0,1433 m/s | 0,0279 m/s | 0,0001 m/s |
| Drehgeschwindigkeit | 0,0442 rad/s | 0,0048 rad/s | unter 0,0001 rad/s |

Der Positionsfehler an diesem Messpunkt ist bei 120 Hz um rund fünf Millimeter gestiegen. Geschwindigkeit und Drehung stimmen genauer überein. Beim anschließenden Zusammenstoß mit dem Enforcer sank die Abweichung der Busgeschwindigkeit von 0,171 auf 0,040 m/s und die der Drehgeschwindigkeit von 0,051 auf 0,009 rad/s. Dafür wurde die Zwischenposition des Enforcers aus den benachbarten Messungen und dem Versatz beim Stoß zurückgerechnet. Der Versuch prüft die Reaktion des Busses bei vorgegebener Begegnung. Er belegt noch keine identische Anfahrt des Gegners.

## Leitplanken und Prüfungen

Die Windows-Fassung markiert die Bande bei der Fahrbahnabfrage vor der Bewegung bei `0x424feb`. Sie liest diese Markierung bei `0x422ce9` und ruft die Stoßberechnung bei `0x422f58` auf. Die [Leitplanke über einer Kuppe](../../game/tracks/flight.gd) übernimmt nun auch in der Luft die Markierung und das Prüfrechteck vom Beginn jedes der 72 Bewegungsschritte pro Sekunde. Die zusätzlichen Führungen über Lücken behalten ihren bisherigen Takt.

Der [Leitplankentest](../../game/tests/rails.gd) setzt fünf bekannte Kontakte auch im zweiten Flugschritt an. Auf der kanadischen Startgeraden prüft der Test mit Nitro bei 101 Metern den Abprall im Flug und bei 106 Metern den Stoß auf der Straße. In der vorigen Version traf der Bus bei diesen beiden Anfahrten jeweils in der anderen Phase auf die Bande.

34 Godot-Testreihen und 89 Python-Tests bestanden. Auf Island blieben der Salto an allen fünf aktiven Geysiren und die Explosion beim Treffer mit beiden aufsteigenden Vulkankugeln in beiden Richtungen erhalten. Alle 914 Einträge des lokalen Archivs wurden geprüft, ebenso die sieben Minikarten. Originaldaten und vollständige Aufzeichnungen bleiben lokal.
