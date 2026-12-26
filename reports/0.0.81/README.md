# 0.0.81 · Landungen auf der Rampe und in der Kurve

## Was sich beim Fahren ändert

Bei einer Landung zählt die mittlere Fahrbahnhöhe unter den vier Karosserieecken. Auf Gefälle greifen die Radstrahlen im ersten Schritt bis zur tatsächlichen Fahrbahn. Damit federt auch der lange Schulbus nach dem Aufsetzen mit der Fallbeschleunigung aus dem Spiel nach. Die Prüfungen auf Felsen, Wasser, die tiefere Fahrbahn einer Kreuzung und fehlende Unterstützung links oder rechts bleiben erhalten.

## Vergleich mit der deutschen Windows-Fassung

Die Höhenprüfung bei `0x423ac2` vergleicht den neuen Höhenwert mit dem vorhandenen Fahrbahnmittel plus fünf Höheneinheiten. Die [aufgezeichneten Höhen](../0.0.49/README.md) lassen sich aus den vier Eckpunkten zu Beginn des Schritts nachvollziehen. Der Abstand der Punkte richtet sich nach der vorherigen Geschwindigkeitskomponente in Fahrtrichtung. Das ist bei einem seitwärts rutschenden Wagen wesentlich.

Die Auswertung in Kanada hat den vorigen Ort und Winkel aus der aufgezeichneten Bewegung zurückgerechnet und den gemessenen Maßstab benutzt. Für 1.044 von 1.064 auswertbaren Stichproben lag der Fehler des Höhenmittels unter einem Millimeter. Das gilt auch für alle elf erfassten Übergänge auf den Boden. Bei 13 der 20 Abweichungen lieferte die Rückrechnung eine obere Fahrbahn, während die Aufzeichnung noch Felskennung 110 enthielt. Sieben weitere Abweichungen lagen zwischen 1,4 und 13 cm. Die Rechnung prüft die Messreihenfolge, keine komplette Runde.

## Zwei weite Sprünge in Moosejaw Falls

Die [Flugrechnung](../../game/tracks/flight.gd) teilt den Spielerschritt bei 120 Hz und die Schritte der Gegner an den Grenzen des ursprünglichen 72-Hz-Takts. Die Kontaktmarkierung der Landebande stammt vom Anfang des Schritts. Der Stoß wirkt an der anschließend erreichten Position. Diese Reihenfolge trifft in der [Aufzeichnung aus Kanada](../0.0.74/README.md) auch den dritten Kontakt des vierten Gegners.

- Beim zweiten Gegner sank der Abstand zum ersten gemessenen Bodenpunkt von 0,83 m auf 0,015 mm. Bei der Wiederholung mit der Spielerphysik betrug der Abstand nach Abzug der senkrechten Fahrzeughöhe 1,02 cm. Dabei wirkt sich die Ausrichtung an der Fahrbahnneigung aus.
- Beim vierten Gegner liegen die Positionsfehler nach dem dritten Bandenkontakt in den Schritten 71 und 73 bei rund 0,11 mm. Godot setzt in Schritt 74 auf. Die erste Windows-Messung am Boden stammt aus Schritt 75 und liegt 0,89 m vom Aufsetzpunkt entfernt. Die vorherige Rechnung lag 0,53 m davon entfernt, setzte aber erst in Schritt 75 auf. Die neue Höhe nach dem ersten Rückprallschritt trifft die aufgezeichnete Höhe auf weniger als einen Millimeter. Die genaue horizontale Position im nicht aufgezeichneten Schritt 74 ist damit nicht direkt belegt.
- Im [Sprungtest](../../game/tests/rival_jumps.gd) liegen die Aufsetzpunkte von Spieler und Gegner bei gleichem Startzustand in beiden Fahrtrichtungen auf weniger als einen Millimeter zusammen. Dafür wird für beide der Punkt auf der Fahrbahn verglichen.
- Die gespiegelten Busversuche in [approach.gd](../../game/tests/approach.gd) sind geometrische Gegenproben. Die rechte vordere Ecke erreicht Kennung 90 vor den Schritten 55, 46 und 50. Die erwarteten Geschwindigkeiten und Winkel wurden separat aus den Schnittpunkten mit dem gespiegelten Bandensegment berechnet. Die Toleranzen und die gemessenen Werte für die normale Richtung blieben unverändert.

## Prüfungen und Grenzen

88 Python-Tests, 88 Rampenversuche mit Gegnern, 25 Anfahrten und 14 vorgegebene Flugzustände pro Richtung sowie Prüfungen der Kuppen, Klippen, Ebenen, Banden, Kontakte, Rennlogik und Streckengefahren. Alle fünf Gegner schlossen den Rundentest auf allen sieben Strecken normal und gespiegelt ab. Die sieben Minikarten sind im lokalen ZIP und in beiden Projekten unverändert.

Bei den Anfahrten betrug die größte Abweichung vom gemessenen Aufprallpunkt 3,414 m, bei Start im Flug 1,213 m. Wenn kein vollständiger Satz Fahrbahnmessungen vorliegt oder das Höhenmittel mehr als 35 Höheneinheiten von der gestützten Fahrbahn abweicht, bleibt die geometrische Höhenprüfung aktiv. Eine Übereinstimmung sämtlicher Sprünge mit dem Original ist noch offen.
