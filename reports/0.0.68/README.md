# 0.0.68 · Zieleinlauf und Hauptmenü

## Platzierungen während der Fahrt

Nach der eigenen Zieldurchfahrt folgt die Kamera dem nächsten Wagen von vorn. Ein Überholmanöver ändert die Kamerawahl jetzt nicht mehr. Die [Rennlogik](../../game/tracks/competition.gd) wartet, bis der beobachtete Fahrer die Linie überquert. Dann folgt sie dem bestplatzierten Wagen, der noch unterwegs ist. Der goldene Ring auf der Minimap bleibt beim beobachteten Fahrzeug.

Die Platzierung ergibt sich unabhängig davon aus den Zieleinläufen. Kommt der Überholende früher an, erscheint er mit Platz und Zeit, während der überholte Wagen weiter im Bild bleibt. Erst der letzte Zieleinlauf schaltet zur hohen Übersicht. In der Meisterschaft öffnet Enter die Streckenpunkte, danach den Gesamtstand. Wer zuvor mit Enter abkürzt, überspringt die noch offenen Zieleinläufe wie bisher.

Diese feste Bindung an den Wagen entspricht der gewünschten Kameraführung. Sie ersetzt die angenäherte Wartezeit von 21 Schritten aus [0.0.63](../0.0.63/README.md). Für ein Überholmanöver genau in dieser Phase fehlt ein Vergleichslauf im Original.

## Deutsches Hauptmenü

Der [Grafikimport](../../tools/import_overlay.py) liest das deutsche Logo aus `N_sysgfx.pic`, die Beschriftungen aus der deutschen Windows-Datei sowie die Schriftarten und Rahmen aus den lokalen Menüdaten. Hauptmenü, Einzelspieler und Mehrspieler verwenden die ursprünglichen Abstände und Auswahlschriften. Die vier Einzelspielermodi beginnen mit der Meisterschaft. Das lokale Duell startet unter „Mehrspieler“ und „Split-Screen“. Freie Fahrt bleibt über F, Y am Controller oder den anklickbaren Hinweis zugänglich.

Der [Filmimport](../../tools/menu_film.py) liest die 24 Schnitte aus `Default.psq` und die 1.124 Einzelbilder aus `test.pfm`. Die Punkte und Zeichenbefehle liegen in getrennten Blöcken. Die Texturkoordinaten und Spriteausschnitte am Dateiende gelten für den gesamten Film. Der Import zeichnet Dreiecke, Schatten und Sprites im Palettenbild mit 320 × 200 Pixeln. Die [Wiedergabe](../../game/classic/menu.gd) aktualisiert dieselbe Textur mit 17 Bildern pro Sekunde. Die Filmressource belegt rund 34 MiB. Das Spiel dekodiert nur das gerade benötigte Bild.

Das Netzwerkspiel ist noch nicht verfügbar. Einstellungen, Rekorde und die Wahl von Fahrzeug und Strecke verwenden weiterhin die Godot-Ansichten. Texturabtastung und Schattentransparenz im Menü sind angenähert.

## Abgleich und Tests

- Zehn Menüebenen der Windows-Fassung stimmten im Bereich der Schaltflächen vor der Farbkonvertierung vollständig überein. Verglichen wurden fünf Hauptmenüzeilen, vier Rennmodi und die erste Mehrspielerzeile mit jeweils aktiver Auswahl.
- Bei zwölf Hintergrundbildern stimmten zwischen 88,53 und 94,04 Prozent der Farbnummern überein. Eine weitere Aufnahme enthielt Anteile zweier aufeinanderfolgender Bilder. Alle 1.124 erzeugten Bilder ließen sich dekodieren.
- Der [Kameratest](../../game/tests/spectator.gd) prüft Überholen, den früheren Zieleinlauf des Überholenden, den Kameraschnitt beim Zieleinlauf des beobachteten Wagens und gleichzeitige Ankünfte. Die geprüften 42.621 Bildpunkte der Zeittafel sowie je 32.011 der beiden Streckenwertungen und 32.624 des Gesamtstands stimmten mit den Vergleichsbildern überein.
- 79 Python-Tests, 20 Godot-Tests im neu konvertierten und sieben im bearbeitbaren Projekt bestanden. Fünf Tests liefen zusätzlich mit Grafik. Der [Menütest](../../game/tests/native.gd) prüft Tastatur, Maus, Controller, Moduswahl und Spielstart. Die geänderten Projektdateien und beide neuen Menüressourcen stimmen im bearbeitbaren Projekt, der Testfassung und dem geprüften ZIP überein.

Die Originaldateien, die erzeugten Grafiken und die Aufnahmen bleiben lokal.
