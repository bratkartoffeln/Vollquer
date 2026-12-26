# 0.0.64 · Meisterschaft und Punkte

Während die Frontkamera noch einen Wagen begleitet, erscheinen die bereits angekommenen Fahrzeuge mit Platz und Zielzeit. Nach dem letzten Wagen schaltet die Kamera zur Übersicht. In der Meisterschaft öffnet **Enter** die Streckenwertung. Wer früher drückt, übernimmt für die noch fahrenden Wagen die aktuelle Reihenfolge. Ihre Zielzeiten bleiben offen.

Die Plätze eins bis sechs bringen 10, 7, 5, 3, 2 und 1 Punkt. Mit Platz eins bis drei zählt das Rennen für den Gesamtstand. **Enter** zeigt diesen Stand, ein weiterer Druck startet die nächste Strecke. Die Wagen starten in umgekehrter Zielreihenfolge. Bei Punktgleichheit entscheidet die ursprüngliche Fahrernummer.

Ab Platz vier steht eine Wiederholung an. Der bisherige Gesamtstand und die Startplätze bleiben erhalten. Für die gesamte Serie gibt es drei zusätzliche Versuche. Auch **R** im Pausenmenü kostet einen Versuch. Die vier Klassen haben fünf, sechs, sieben und sieben Strecken. Der Gesamtsieg schaltet die nächste Klasse frei.

## Abgleich mit der lokalen Windows-Fassung

- Im Einsteigerrennen in Kanada erreichte der Bus nach 165,712 Sekunden Platz vier. Die Streckenwertung zeigte drei Punkte. Danach folgte die Wiederholung.
- Mit dem Monster auf Platz drei nach 168,747 Sekunden erschienen fünf Punkte, danach der Gesamtstand. Beim Wechsel in die USA stand das Monster auf Platz vier. Die Reihenfolge aller sechs Startplätze entsprach der umgekehrten Zielreihenfolge.
- Die [Punktetabelle](../../tools/import_physics.py) liegt bei `0x4929c0`. Die Vergabe bei `0x4224ee`, die Startplätze bei `0x422519` und die Sortierung bei `0x439b71` verwenden dieselben Fahrernummern. Die [Rennlogik](../../game/tracks/competition.gd) trennt deshalb Fahrer und Startplatz. Die Punkte lassen sich im konvertierten Projekt unter `classic/rules.tres` ändern.
- Die Übergänge ab `0x42138f` unterscheiden zwischen Qualifikation und Wiederholung. Die Zahl der Versuche stammt aus `0x417209`, die Serienlängen aus den Vergleichen bei `0x4395cc` und `0x439bc8`.
- Der [Grafikimport](../../tools/import_overlay.py) liest drei Kameras je Strecke, beide Punktetafeln und die deutschen Eingabehinweise. Die [Anzeige](../../game/tracks/results.gd) blendet Zielzeiten nacheinander ein. Die Punkte erscheinen zusammen. Die Minimap bleibt sichtbar.

## Prüfungen und Grenzen

Der [Kameratest](../../game/tests/spectator.gd) prüft unter anderem die fünfte Platzierung bei noch fahrendem sechstem Wagen und dessen spätere Ankunft. Der [Meisterschaftstest](../../game/tests/championship.gd) spielt beide beobachteten Zielreihenfolgen mit den gemessenen Zeiten nach. Er prüft außerdem Gleichstand, Wiederholungen, manuelle Neustarts und die letzte Strecke aller vier Klassen.

Beim Vergleich mit den Windows-Bildern stimmten 42 621 geprüfte Bildpunkte der Zeittafel, je 32 011 der beiden Streckenwertungen und 32 624 des Gesamtstands überein. Verglichen wurden die deckenden Bereiche der Tafeln in der ursprünglichen Auflösung. Der Streckenhintergrund, die zusätzlichen Ränder des Breitbilds und die Minimap waren vom Vergleich ausgenommen.

Die Startplätze folgen in Godot leicht der Streckenkrümmung. Im USA-Vergleich wich die Position jedes Wagens um weniger als eine halbe Spurbreite ab. Die Bildschirme für Wiederholung und Serienabschluss sind eigene Darstellungen. Die ganze Meisterschaft über alle Klassen wurde in der Windows-Fassung noch nicht durchgespielt.

74 Python-Tests, 20 Godot-Tests im neu konvertierten Projekt und sieben im bearbeitbaren Projekt bestanden. Fünf Tests liefen zusätzlich mit Grafik, darunter die Punkteansichten aller sieben Strecken. Die Archivprüfung verglich Projektdateien, Instrumente, Fahrzeugprofile und Streckendaten mit der lokalen Fassung.

Originaldaten, Bildschirmaufnahmen und das konvertierte Projekt bleiben lokal.
