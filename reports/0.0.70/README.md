# 0.0.70 · Wagen und Strecken

## Bedienung

Mit ← und → wechselst du zwischen den drehenden Wagen. Enter bestätigt die Auswahl. Im lokalen Duell folgt der zweite Spieler. Im Einzelrennen, Zeitrennen, Verfolgermodus und Duell wählst du danach mit ↑ und ↓ die Strecke. Die Meisterschaft startet direkt auf dem ersten Kurs. Esc führt einen Schritt zurück. Die gelben Pfeile, der mittlere Wagen und die verfügbaren Strecken lassen sich auch anklicken.

Unter „Optionen“ stehen Rundenzahl und Klasse. In der freien Fahrt bleiben alle elf Wagen und sieben Strecken verfügbar. Drücke dafür im Hauptmenü F oder am Controller Y.

## Abgleich mit der deutschen Windows-Fassung

Die Messungen stammen aus getrennten Testkopien des lokalen Spiels. Die installierte Fassung und ihr Spielstand blieben unverändert.

| Erreichter Fortschritt | Wagen | Strecken | Neu verfügbar |
| --- | ---: | ---: | --- |
| Einsteiger | 7 | 5 | Grundauswahl |
| Amateur | 8 | 6 | Wagen 1, Cape Thor |
| Profi | 9 | 7 | Wagen 6, Tokyo Bullet |
| Spiegelklasse | 10 | 7 | Wagen 9 |
| Spiegelklasse gewonnen | 11 | 7 | Wagen 10 |

Die Nummern bezeichnen die internen Modellnummern ab null. Die Windows-Routinen bei `0x40990c` und `0x40a17f` bestimmen die verfügbare Auswahl. Entscheidend sind die höchste erreichte Klasse und der Sieg in der Spiegelklasse. Die laufende Godot-Karriere kann beim Import übernommene Freischaltungen ergänzen.

Die Konvertierung liest elf eigene Ausstellungsmodelle aus `Menucar.plc`, `Menucar.msh` und `Menucar.tex`. Die Reihenfolge in der Datei weicht von der Auswahl ab. Die Leistungsbalken gehören zur jeweiligen Grafik aus `bilar.pic`. Die Streckenbilder stammen wie die Minimap aus `Trk_spr.pic`. Für die Menüansicht berechnet der Import aus den 256 Hintergrundfarben je Eintrag in `Menu.tab` einen RGBA-Wert. Dadurch können Schatten und Glanz mit dem laufenden Film gemischt werden.

Die Projektion und das Tempo der Drehung und des Wagenwechsels sind anhand von Einzelbildern und Winkelmessungen angenähert. Der Tiefenpuffer von Godot und die Umrechnung auf RGBA können an Kanten und halbtransparenten Stellen vom Palettenrenderer abweichen. Das Optionsmenü und der direkte Einstieg ins lokale Duell bleiben Eigenlösungen. Netzwerkspiel fehlt weiterhin.

## Prüfungen

- Bei allen 18 Zuständen der Streckenliste stimmten die 1.152.000 Indizes vor der Farbumrechnung mit der Windows-Ebene überein. Das betrifft die Liste einschließlich gesperrter Kurse.
- 82 Python-Tests und 22 Godot-Testskripte bestanden. Sieben Skripte wurden zusätzlich mit gerenderter Ausgabe geprüft.
- Der Menütest deckt Freischaltungen, Wagenwechsel, gesperrte Strecken, beide Spieler, Eingabegeräte und den Start des Rennens ab. Die 3D-Vorschau stoppt beim Verlassen der Wagenauswahl.
- Die Zielkameratests prüfen das Überholen während der Frontansicht, zwei Zieleinläufe im selben Physikschritt, die Reihenfolge der eingeblendeten Zeiten und die Punkte nach dem letzten Zieleinlauf.
- Das lokale Projekt, die versionierte Fassung und das ZIP wurden für die geänderten Spieldateien und die neuen Menüressourcen verglichen. Die Originaldaten, Testbilder und fertigen Projekte bleiben außerhalb von Git.
