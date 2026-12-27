# 0.0.172 · Skischanze, Zieleinlauf, Menü und Musik

## Die Nebenstrecke in Österreich

Die österreichische Schanze über der Eisstraße liegt abseits der nummerierten Sprünge. In Abschnitt 226 markieren zehn Dreiecke mit Kontaktcode 19 die verschneite obere Fahrbahn. Auf der Anfahrt konnte der Bus nach einem kurzen Hüpfer die Begrenzung der unteren Straße treffen. Im Test sank das Tempo dabei von knapp 119 km/h auf rund 21 km/h rückwärts.

Godot ermittelt die Absprungkante aus den Dreiecken dieser oberen Fahrbahn. Die Radkontakte bestimmen, wann der Wagen abhebt. Die Begrenzung der Querstraße wirkt weiter auf Fahrzeuge, die unten fahren. Auf dem Gegenhang prüft das Spiel die Landung und berechnet den Rückstoß aus der Fallgeschwindigkeit. Bei einer Fallrate über 8 kehrt sich die Richtung um und 20 Prozent der Rate bleiben erhalten, höchstens 15 Einheiten pro Schritt.

### Vergleich mit der lokalen Windows-Fassung

Für die Vergleichsfahrt wurde der Bus im Zeitfahren auf den Anlauf gesetzt und anschließend mit Gas gefahren. Der Godot-Test übernimmt Position, Ausrichtung und Geschwindigkeit bei 111,13 km/h. Die Zahlen in den drei Positionsspalten sind Weltkoordinaten auf der Z-Achse in Metern. Die Windows-Abtastung umfasst teils mehrere Physikschritte. Der erste Aufprall ist daher als Bereich angegeben.

| Fahrt | Tempo beim Absprung | Absprung | Erster Aufprall | Erneutes Aufsetzen |
|---|---:|---:|---:|---:|
| Windows | 130,46 km/h | −286,75 | −331,95 bis −332,67 | −352,57 |
| Godot mit 72 Hz | 127,53 km/h | −286,92 | −330,81 | −350,25 |
| Godot mit 120 Hz | 125,39 km/h | −286,73 | −330,01 | −349,11 |

Der Windows-Rückstoß liegt rechnerisch bei −3,86, Godot erreicht −3,80 bzw. −3,79. Der Bus erreicht in Godot etwas weniger Absprungtempo und setzt beim zweiten Mal rund 2,3 bis 3,5 Meter früher auf. Der Test prüft beide Taktraten auch auf der gespiegelten Strecke.

Bei kurzen Anläufen blieb der Bus in Windows mit 60,95 km/h am Gegenhang hängen und wurde zurückgesetzt. Mit 71,64 km/h sprang er auf dem Schnee weiter. Die Godot-Versuche mit vergleichbaren Absprunggeschwindigkeiten bestätigen beide Ausgänge. Die Anläufe waren unterschiedlich. Aus diesen Messungen lässt sich keine exakte Mindestgeschwindigkeit ableiten.

## Nach dem Ziel

Spieler und Gegner nutzen beim Ausrollen die Fahrtrichtung der vorausliegenden Strecke. Die Bremsen greifen je nach Platz zeitversetzt. Der Kamerawechsel nach zwei Sekunden ist unabhängig von der Dauer des Bremswegs. Zeiten und Platzierungen werden direkt erfasst. Der Kameratest prüft auch überholende Fahrer und dicht aufeinanderfolgende Zieleinläufe.

Auf den sieben Strecken dauerte das Ausrollen im Test zwischen 2,72 und 3,54 Sekunden. Der größte gemessene Abstand zur Fahrlinie betrug 3,36 Meter.

## Auflösung und Musik

Die Auflösung bestimmt die Zeichenfläche des Menüs und die Größe der 3D-Vorschau. Die Bedienflächen behalten ihre Position. Auf 2560 × 1440 folgt „Monitor“ mit der Auflösung des aktuellen Bildschirms. Die Wahl bleibt gespeichert. Fenstergröße und Detailgrad der alten Hintergrundbilder bleiben unverändert.

Der Ordner `Music` liegt neben `project.godot` oder beim exportierten Spiel neben der ausführbaren Datei. Die Soundoptionen steuern die Wiedergabe in Reihenfolge, Zufallsreihenfolge oder als wiederholten Einzeltitel. Im Splitscreen gibt es nur eine Musikwiedergabe. Die sechs lokalen MP3s sind vom Git-Repository ausgeschlossen.

## Prüfungen

- 89 Python-Tests und 38 Godot-Testskripte bestanden. Die Schanze prüfen insbesondere `crests.gd` und `cliffs.gd`, den Zieleinlauf `spectator.gd` und `native.gd`.
- Menü, Fahrzeugvorschau und Zielkamera zusätzlich mit grafischer Ausgabe geprüft.
- Alle sechs MP3s aus der lokalen Installation mit den Kopien in den Spielordnern und im privaten ZIP byteweise verglichen. Für jeden Titel hat Godot beim Dekodieren ein Audiosignal geliefert. Auch die Auswahl, die Wiederholung und der Betrieb ohne Musikdateien wurden geprüft.
- Alle 938 Dateien des lokalen ZIP mit dem Testprojekt verglichen. Minikarten für sieben Kurse und Motorprofile für elf Fahrzeuge gegen die lokalen Daten geprüft.
