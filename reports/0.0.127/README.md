# 0.0.127 · Lenken nach Fahrzeugkontakten

## Reihenfolge im Rennen

Die Windows-Fassung bewegt die Fahrzeuge bei `0x422862` und bearbeitet anschließend die Kontakte zwischen den Wagen. Erst danach ruft sie bei `0x4234b7` die Fahrersteuerung auf. Das Tempo für Motor und Lenkeinschlag stammt aus der Messung am Anfang des Bewegungsschritts (`0x40e60d`). Für den Zielwinkel liest die Steuerung dagegen die inzwischen erreichte Position, die Ausrichtung der Karosserie und die Bewegungsrichtung.

Im [Gegnerfeld](../../game/tracks/field.gd) verwenden die Wagen am Boden während eines Bewegungsschritts den bisherigen Lenkwinkel. Nach den Kontakten bereitet der [Fahrer](../../game/tracks/rival_driver.gd) den nächsten Befehl vor. Bislang konnte derselbe Befehl bereits die Bewegung verändern, die der Fahrer gerade beurteilen sollte.

Beim Ausweichen sucht die Windows-Fassung ab `0x4141ea` den kleinsten horizontalen Abstand zwischen den Fahrzeugmitten. Bei gleichem Abstand entscheidet die Reihenfolge der Fahrerplätze. Anschließend berechnet sie den Winkel zwischen der eigenen Vorderachse und der fremden Hinterachse. Der zweite Spieler geht mit seiner aktuellen Position ein. Ein sichtbarer Spieler bleibt beim Sprung in der Auswahl. Die eigentliche Kollisionsprüfung berücksichtigt weiterhin die Höhe.

## Zwei Bewegungsschritte auf Moosejaw Falls

Aus zwei lokalen Windows-Aufzeichnungen wurden 214 Intervalle mit geändertem Lenkbefehl außerhalb der beiden Gabelungen ausgewählt. Die Wagen fuhren zu Beginn schneller als 10 m/s. Der Weg entsprach innerhalb von fünf Prozent zwei Schritten bei 72 Hz. Die übrigen Fahrzeuge blieben an beiden Messpunkten mindestens 630 Karteneinheiten entfernt. Dadurch lässt sich die Lenkung ohne Ausweichmanöver vergleichen.

Die beiden Godot-Versionen starten jeweils mit derselben Position, Ausrichtung, Geschwindigkeit, Drehrate, Radstellung und demselben vorherigen Steuerbefehl. Die Anfangsbeschleunigung ist aus den vorherigen Geschwindigkeitswerten und der Fahrbahnneigung geschätzt. Pro Intervall fahren die Wagen zwei Schritte. Die Steuerung wird einmal aufgerufen.

Die Aufnahme kann direkt nach dem Befehl oder einen Bewegungsschritt später liegen. Für die zeitliche Zuordnung wurde das gespeicherte Verhältnis der Abstände zu den beiden Fahrbahnrändern mit dem Wert an der aufgezeichneten Position und am zurückgerechneten Punkt einen Schritt zuvor verglichen. 98 Aufnahmen lagen näher am ersten Wert, 116 am zweiten. Beide Versionen erhielten dieselbe Zuordnung. Der Lenkbefehl selbst ging in diese Zuordnung nicht ein.

| Vergleich mit Windows | 0.0.126 | 0.0.127 |
|---|---:|---:|
| Lenkfehler unter einem Punkt auf der Skala von −100 bis 100 | 156 | 193 |
| Mittlerer absoluter Lenkfehler | 2,341 | 1,607 |
| Abweichung der Drehrate unter 0,01 rad/s | 32 | 196 |
| Gas in ganzen Prozent identisch | 192 | 194 |
| Gleicher Streckenabschnitt beim Befehl | 204 | 204 |

Der Vergleich misst kurze Richtungswechsel. Er umfasst keine vollständige Rennlinie. Die beiden größten Abweichungen an der Kreuzung in Kanada betreffen Abschnitt 104. Die Aufnahme zeigt eine Flugbewegung, der Kurztest startet dort wie in den anderen Fällen mit Bodenkontakt und erkennt die untere Straße bei Abschnitt 63. Beide Fälle bleiben in der Tabelle enthalten. Die [Sprungtests](../../game/tests/rival_jumps.gd) prüfen den Flug getrennt.

## Wiederholbare Prüfungen

Der [Takttest](../../game/tests/rival_clock.gd) enthält je ein aufgezeichnetes Manöver für beide Zeitpunkte. Im Startfeld ergaben sich bei 30, 72, 120 und wechselnden Aufruftakten dieselben 48 Stichproben mit je 55 Stoßsignalen. Ein längerer Kontakt kann mehrere Signale auslösen. Der [Ausweichtest](../../game/tests/rival_inputs.gd) prüft gleiche Abstände, die zweite Ansicht, ausgeblendete Fahrzeuge und einen springenden Spieler.

24 Godot-Testreihen und 89 Python-Tests bestanden. Fünf Gegner erreichten auf allen sieben Strecken jeweils in normaler und gespiegelter Richtung das Ziel. Das bearbeitbare Projekt bestand die Prüfungen für Fahrbefehle, Takt und Minikarten. Alle 914 Einträge des Testarchivs wurden lokal verglichen. Originaldaten, Testfassungen und Messfahrten bleiben lokal.
