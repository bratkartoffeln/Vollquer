# 0.0.123 · Kurven und Sprünge über das Ziel

## Wann die Automatik den Abschnitt wechselt

In der Windows-Fassung liest die Fahrerroutine bei `0x4133d0` den Abschnitt aus dem Fahrzeugzustand. Die Prüfung ab `0x425097` vergleicht die beiden hinteren Messpunkte. Bei unterschiedlichen Werten bleibt der bisherige Abschnitt erhalten. So kann der Schulbus mit der Vorderachse bereits in einer Bremszone sein und noch Gas geben.

Die [Bodenabfrage](../../game/tracks/flight.gd) speichert den letzten gemeinsam bestätigten Abschnitt. [Gegner](../../game/tracks/field.gd) und [Ehrenrunde](../../game/tracks/drive.gd) verwenden ihn für die Sicht durch die Tore, Tempovorgaben und Lenkbefehle. Das Vorzeichen kennzeichnet den tatsächlich befahrenen Arm einer Gabelung. Die Wahl der nächsten Abzweigung bleibt bestehen. [Die Rennlinie](../../game/tracks/racing_line.gd) ordnet die zusätzlichen Tabellenplätze vor dem Ziel dem letzten Tor zu. Fehlt noch eine gültige Messung, dient die Position auf der Rennlinie als Ausgangspunkt.

## Vergleich auf der Österreichstrecke

Für beide Versionen wurden dieselben 199 Situationen aus den [zwei Aufzeichnungen der Ehrenrunde](../0.0.122/README.md) ausgewertet. Für die Höhenabfrage gilt die Y-Koordinate der Windows-Fassung mit positivem Faktor 0,021. Der Messpunkt liegt einen Bewegungsschritt vor der gespeicherten Fahrzeugposition. Die Fahrerroutine erhielt jeweils die aufgezeichnete Position, Ausrichtung und Geschwindigkeit. Den Abschnitt musste sie diesmal selbst ermitteln.

| Übereinstimmung mit Windows | 0.0.122 | 0.0.123 |
|---|---:|---:|
| Abschnitt beim Fahrbefehl | 59 | 185 |
| Gas in ganzen Prozent | 103 | 179 |
| Lenkbefehl in ganzen Prozent | 37 | 68 |
| Lenkabweichung unter zwei Prozentpunkten | 84 | 134 |

Die Stichproben isolieren die Abschnittswahl. Sie enthalten keine nachgestellten Ausweichmanöver und sind zeitlich nicht exakt mit dem Steuerbefehl synchronisiert. Die Lenkung bleibt besonders bei schnellen Richtungswechseln ungenau. Der Vergleich in 0.0.122 gab den Abschnitt vor und beantwortete daher eine andere Frage.

## Zieleinlauf in der Luft

In Brasilien sprang ein Gegner nach der großen Schanze beim erneuten Abheben über die gesamte Ziellinie. Im bisherigen Testlauf blieb sein Rundenzähler auch nach 145 Sekunden bei null. Die Windows-Routine prüft bei `0x424965` alle vier Ecken auf den Übergang vom letzten Abschnitt auf null. Erst danach sperrt `0x4250bc` den Wechsel des Bodenabschnitts im Flug.

Die [Rundenwertung](../../game/tracks/standing.gd) prüft nun auch beim Flug die vier Messpunkte. Die drei erforderlichen Streckenviertel müssen vorher absolviert sein. Ein überflogener Abschnitt schaltet kein weiteres Viertel frei. Die Zeit bleibt beim Zieleinlauf stehen, während der Wagen seine Flugbahn beendet. Der zuvor fehlende Gegner wurde nach 61,8 Sekunden gewertet. Alle fünf Gegner schlossen diese Runde ab.

## Prüfungen

Der [Test der Fahrbefehle](../../game/tests/rival_inputs.gd) enthält die Einfahrt in die Bremszone, eine Gabelung und die Zuordnung am Ziel. Der [Test der Rundenwertung](../../game/tests/standings.gd) prüft den Zieleinlauf in der Luft für Spieler und Gegner, die Landung und die gespeicherte Zeit. Die Streckenprüfung umfasst alle sieben Kurse in normaler und gespiegelter Richtung.

19 Godot-Testreihen und 89 Python-Tests bestanden. Auf allen 14 Streckenvarianten schlossen jeweils fünf Gegner eine gültige Runde ab. Das lokale Archiv enthält 914 geprüfte Einträge. Die sieben Minikarten, die Fahrzeugprofile, Geräusche und Streckendaten wurden mit dem bearbeitbaren Projekt abgeglichen. Die Originaldaten und die Aufzeichnungen bleiben lokal.
