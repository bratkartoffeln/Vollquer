# 0.0.141 · Landung am Kraterrand

## Island

Beim knappen Sprung des Schulbusses erreichte die Fahrzeugmitte schon den Gegenhang, während beide hinteren Messpunkte noch Fels meldeten. Die [Flugberechnung](../../game/tracks/flight.gd) behält diese Messung jetzt bis zum Ende des Bewegungsschritts. Der Bus landet im Vergleichsflug nach 37 statt 36 Schritten bei 72 Hz. Die Unterseite liegt beim Kontakt auf 14,311 m.

Die beiden Hindernisse hatten bereits getrennte Reaktionen. Der [Geysirtest](../../game/tests/strikes.gd) prüft alle fünf Austrittsstellen in Ruhe und während des Ausbruchs. Spieler und Gegner machen beim Treffer einen Salto. Beim [Vulkansprung](../../game/tests/jumps.gd) trifft der Schulbus in zwei Fahrten jeweils eine der aufsteigenden Kugeln. Er explodiert und wird wieder auf die Strecke gesetzt. In der Kontrollfahrt landet er ohne Treffer. Alle drei Verläufe wurden auch auf der gespiegelten Strecke geprüft.

## Fels und Wasser

Melden alle vier Messpunkte Fels oder alle vier Wasser, zählt für den Aufprall die mittlere Höhe vor der Vorwärtsbewegung. Die Windows-Fassung prüft die Höhe bei `0x423ac2` und unterscheidet anschließend Fels und Wasser bei `0x423b90` und `0x423c65`. In Japan trifft der Wagen im Vergleichsflug den Fels nach 61 Schritten. In der Karibik fällt er nach 56 Schritten ins Wasser. Die Wasserreaktion mit Gischt bleibt erhalten.

## Messungen und Grenzen

Der [Fahrtest](../../game/tests/approach.gd) startet alle 25 Fahrten auf sieben Strecken sowohl mit Anfahrt als auch direkt aus dem ersten aufgezeichneten Flugzustand. Die Windows-Aufzeichnung enthält teilweise erst den Schritt nach dem Abheben oder Aufsetzen. Der Test vergleicht jetzt jeweils denselben Zeitpunkt. Beim kanadischen Schulbus war bisher ein Punkt vor der Landung als Ziel eingetragen. Deshalb sind die Maximalwerte mit dem vorherigen Bericht nur bedingt vergleichbar.

| Größte horizontale Abweichung | Windows-Vergleich | Gespiegelte Gegenprobe |
|---|---:|---:|
| Flugbeginn mit Anfahrt | 3,9 cm | 6,9 cm |
| Aufprall mit Anfahrt | 28,0 cm | 119,0 cm |
| Aufprall ab aufgezeichnetem Flugzustand | 0,44 mm | 15,9 cm |

Die 25 Fahrten ergeben jeweils die erwartete Landung oder Absturzursache. Für die gespiegelte Strecke sind die Vergleichspunkte rechnerisch gespiegelt. Die Fahrzeugkonturen bleiben asymmetrisch. Die genauen Flugwerte lassen sich daher weder auf eine ganze Runde noch auf alle gespiegelten Sprünge übertragen.

Die spielbare Fassung und das Archiv mit 914 Einträgen bleiben lokal. Alle sieben Minikarten wurden mit den Ausgangsdaten verglichen.
