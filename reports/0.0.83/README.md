# 0.0.83 · Sprünge am Gefälle

## Vergleich in Brasilien

Die beiden Zeitfahrten des Coop stammen aus den lokalen [Windows-Messungen](../0.0.31/README.md). Der [Fahrtest](../../game/tests/approach.gd) wiederholt sie ab dem Gaswegnehmen und jetzt zusätzlich ab dem ersten aufgezeichneten Flugzustand. Die Abstände in der Tabelle beziehen sich auf die horizontale Position bei Start mit Anfahrt.

| Versuch | Ergebnis in beiden Fassungen | Abstand in 0.0.82 | Abstand in 0.0.83 |
| --- | --- | ---: | ---: |
| 49,55 m/s | Landung auf der Gegenseite | 3,414 m | 0,313 m |
| 40,19 m/s | Aufprall auf der unteren Fahrbahn | 1,421 m | 0,704 m |

Der lange Sprung endet mit einem weiteren Flug am Gefälle. Die Aufzeichnung zeigt zwischen den ersten beiden Bodenkontakten einen Anstieg um rund 0,723 m in der Spitze. Godot erreicht 0,749 m. Der zweite Kontakt liegt nach 131 Schritten mit 120 Hz rund 0,229 m vom Windows-Messpunkt entfernt. Wird die Fahrt erst beim Absprung eingesetzt, beträgt dieser Fehler 0,875 m. In beiden Fällen zählt das Spiel genau eine Rampenlandung.

## Was sich ändert

- Die Windows-Routine ab `0x423a10` vergleicht zwei Fahrbahnhöhen. Die [Flugberechnung](../../game/tracks/flight.gd) rekonstruiert beim Eintritt in eine Rampe die vorherige Höhe aus der letzten Bewegung und den vier Karosserieecken. Für einen Ebenenwechsel, verkürzte Messabstände und zu große Stufen ist diese Schätzung gesperrt.
- Beim erneuten Abheben nach einem Aufprall bleibt die Neigung aus dem Flug erhalten, soweit sie sich in der kurzen Bodenphase noch nicht an die Fahrbahn angleichen konnte. Die Grenze von 0,1 Radiant je 72-Hz-Schritt stammt aus `0x425c3b`. Die Radaufhängung richtet sich weiterhin sofort zur Fahrbahn aus.
- Bei Flügen über 1,4 Sekunden wartet die [Spielerphysik](../../game/tracks/drive.gd) eine ausstehende Höhenprüfung ab. Sonst konnte die Karosserie zwischen zwei Messungen knapp unter die Fahrbahn gelangen und eine Landung ohne Wertung auslösen.
- An der zweiten Karibikrampe liegen zwei senkrechte Streifen mit Deckkennung 10 über Wasser. Für die Abstützung ignoriert das [Fahrbahnraster](../../game/tracks/surface_grid.gd) Straßenflächen mit Höhendivisor null. Rohe Abfragen bleiben unverändert. Im isolierten Busversuch sank der künstliche Aufwärtsimpuls von 22,49 auf 2,27 Höheneinheiten je Schritt.
- Beim Aufrichten eines umgekippten Wagens und bei künstlichen Rampenstarts mit bekannter Straßenfläche wird die Karosserie an der Neigung ausgerichtet. In der USA-Prüfung steckte die Front des waagerecht eingesetzten Busses in der Steigung. Dadurch verlor er unmittelbar nach dem Start Tempo.

## Umfang und Grenzen

Die 25 Anfahrten auf allen sieben Strecken ergeben dieselbe Landung oder Absturzursache wie die Windows-Aufzeichnungen. Die größte Abweichung beim ersten Aufprall sank von 3,414 auf 1,705 m. Bei 16 Starts im Flug liegt sie bei 1,213 m. Die gespiegelten Gegenproben verwenden abgeleitete Sollwerte. Beim Absprung bleiben bis zu 2,11 m/s und 0,80 m Abweichung. Die vollständige Vorgeschichte des Motors und der Federung fehlt beim Einsetzen der Testfahrzeuge. Ein Zusatzversuch mit Ausrichtung an der Straßennormalen auch für die Messfahrten änderte einen knappen Felskontakt von Banana in den USA in eine Landung. Der Vergleich behält deshalb die bisherigen Startbedingungen bei. Die genaue Grenzgeschwindigkeit bleibt offen.

Der [Rampentest](../../game/tests/jumps.gd) prüfte alle elf Fahrzeuge an elf Rampen in beiden Richtungen der Spiegelung. Die Zahlen beschreiben Godot-Versuche. Für diese Kombinationen liegen keine 968 einzelnen Originalfahrten vor.

| Start | Versuche | Zu kurz |
| --- | ---: | ---: |
| 50 m/s mit Gas im hohen Gang | 242 | 0 |
| 43 m/s mit Gas in beiden Startgängen | 484 | 31 |
| 43 m/s ohne Gas | 242 | 127 |

Der Test verfolgt den langen Rückprall in Brasilien bis zum erneuten Radkontakt. Ein zu kurzer Sprung muss zu genau einer Explosion und einer fahrbereiten Rückkehr führen. Zusätzlich bestanden 88 Python-Tests und die Godot-Prüfungen für Fahrbahnraster, Gegnerflüge, Kuppen, Klippen, Leitplanken, Fahrzeugkontakte, Rückkehr und Streckengefahren.

Die elf OpenGL-Aufnahmen liegen lokal unter `build/Klassik-Godot-083-Pruefung/`. Auf der Brasilien-Aufnahme sind am oberen Bildrand noch kleine blaue Bereiche zwischen den Bäumen sichtbar. Ob es sich um Lücken im Gelände oder durchsichtige Stellen in den Baumtexturen handelt, ist offen. Die sieben Minikarten stimmen mit den lokalen Daten überein. Alle 906 ZIP-Dateien wurden mit dem Versionsordner verglichen. Originaldaten und Aufnahmen bleiben lokal.
