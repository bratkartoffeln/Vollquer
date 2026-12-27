# 0.0.126 · Wegwahl vor Abkürzungen

## Wann sich die Gegner umentscheiden

Die Windows-Fassung prüft bei jedem Fahrbefehl den ersten passenden Eintrag der Streckentabelle (`0x4134f8`). Bei sechs Wagen kommt jeder Fahrer sechsmal pro Sekunde an die Reihe. Fährt der Wagen langsam durch den Bereich, kann er dort mehrfach einen Weg wählen. Durchfährt er ihn zwischen zwei Befehlen, behält er seinen Plan. Bisher prüfte Godot die Tabelle einmal beim Wechsel des Abschnitts.

In einer Windows-Aufzeichnung aus Kanada mit fünf Gegnern änderte sich der gespeicherte Zufallswert 44-mal. Auf die Abschnitte 2, 10 und 130 entfielen 12, 19 und 13 Beobachtungen. Mit den aufgezeichneten Werten, Gewichten und Fahrerprofilen ergab die nachgerechnete Schwelle alle 44 gespeicherten Entscheidungen. 15 davon lagen im selben Abschnitt wie die vorherige Entscheidung. Neunmal änderte sich dabei die Wahl. Godot nutzt weiterhin einen eigenen Zufallsgenerator. Einzelne Rennen können daher unterschiedlich verlaufen.

## Welches Ziel der Fahrer ansteuert

Vor der Gabelung lenkt der Fahrer zum geplanten Weg. Am gemeinsamen Eingang wertet die Windows-Fassung bei freier Wahl die Fahrbahnseite vom vorherigen Fahrbefehl aus (`0x41345c`). Erst danach aktualisiert sie die Messung (`0x4138ab`). An den beiden kanadischen Gabelungen liegt der Nebenweg jeweils auf der anderen Seite. Nach der Trennung kennzeichnet das Vorzeichen des befahrenen Abschnitts den tatsächlichen Weg.

[Fahrer](../../game/tracks/rival_driver.gd) und [Streckenführung](../../game/tracks/racing_line.gd) berücksichtigen diese Reihenfolge auch auf gespiegelten Kursen. Die [Ehrenrunde](../../game/tracks/drive.gd) erhält einen eigenen Plan, damit die Wahl einer künftigen Abkürzung die gemessene Spielerposition unverändert lässt.

## Vergleich und Grenzen

Bei 27 Fahrbefehlen aus vier älteren kanadischen Aufzeichnungen stimmte die anhand der vorherigen Seite ermittelte Richtung mit dem später befahrenen Weg überein. Für die Godot-Probe war absichtlich der andere Weg voreingestellt. Bei 23 Befehlen stimmte die gerundete Gasstellung, bei 20 wich die Lenkung um weniger als einen Punkt ab.

Ein Lenkziel garantiert keinen bestimmten Fahrweg. Bei der neuen Messfahrt lagen 18 auswertbare Lenkänderungen an den beiden Eingängen vor. Zweimal beim selben Wagen an der zweiten Gabelung wies die vorherige Seite zum Nebenweg, der Wagen fuhr anschließend auf der Hauptstrecke weiter. Die Bewegung bleibt von der Lenkentscheidung getrennt.

## Prüfungen

Der [Eingabetest](../../game/tests/rival_inputs.gd) prüft die beiden Eingänge, eine gesperrte Wahl, zwei Befehle im selben Abschnitt und die Ehrenrunde. Die [Sprungtests](../../game/tests/jumps.gd), [Geysire](../../game/tests/strikes.gd) und [Kollisionen](../../game/tests/traffic.gd) bestätigen auf Island weiterhin den Salto an allen fünf aktiven Geysiren und die Explosion mit Rücksetzung bei Kontakt mit einer der beiden Vulkankugeln. Der Sprung ohne Treffer bleibt möglich.

22 Godot-Testreihen und 89 Python-Tests bestanden. Alle fünf Gegner absolvierten auf allen sieben Strecken jeweils eine Runde in normaler und gespiegelter Richtung. Gegnersteuerung und Minikarten wurden zusätzlich im bearbeitbaren Projekt geprüft. Alle 914 Einträge des lokalen Archivs stimmen mit der Testfassung überein. Originaldaten und Aufzeichnungen bleiben lokal.
