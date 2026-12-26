# 0.0.66 · Siegerehrung der Meisterschaft

Während die Zielkamera den nächsten Wagen von vorn zeigt, stehen die bereits eingetroffenen Fahrer mit ihren Zeiten in der Tabelle. Nach der letzten Ankunft wechselt die Kamera zur Übersicht. In der Meisterschaft blättert **Enter** vom Zieleinlauf über das Streckenergebnis zum Gesamtstand.

Bestätige nach der letzten erfolgreichen Qualifikation den Gesamtstand mit **Enter**. Jetzt fährt dein Wagen selbstständig weiter. Du siehst Klasse, Gesamtplatz und Punkte. Für die ersten drei Plätze gibt es je Klasse einen eigenen Gold-, Silber- oder Bronzepokal. Die Minimap bleibt sichtbar. Ein weiteres **Enter** schließt die Ansicht und führt zurück zum Menü.

## Abgleich mit der lokalen deutschen Windows-Fassung

Für den Vergleich wurden in einer separaten Testkopie auf Kanada die Schlussstände und die letzte Etappe vorgegeben. Die 16 Kombinationen aus vier Klassen und den Gesamtplätzen eins bis vier stammen aus dem laufenden Spiel. Das waren kontrollierte Testfälle. Die Serien wurden dafür nicht jeweils komplett durchfahren.

- Der [Importer](../../tools/import_overlay.py) liest die zwölf Pokale aus `Pokal.pic`, die Zeichen aus `fonts/small.LFT` und die deutschen Textvorlagen aus der Windows-Datei. Die Aufteilung bei `0x41f147` ergibt je Klasse drei Bilder mit 61 × 103, 61 × 94, 69 × 136 oder 61 × 93 Pixeln. Das lokale Instrumentenformat VQP7 enthält zusätzlich die Schriftbreiten. Der Leser versteht auch die älteren Formate.
- Die [Siegerehrung](../../game/tracks/ceremony.gd) setzt die gemessene Position und Größenänderung ab `0x43b067` um. Der Pokal erreicht nach 25 Schritten bei 36 Hz seine Endgröße. Die Punktzahl stammt aus dem aktuellen Gesamtstand. Außerhalb der ersten drei Plätze wiederholt die deutsche Fassung bei `0x43b404` die Klassenzeile. Das wurde auch beim vierten Platz beobachtet.
- Die [Meisterschaft](../../game/tracks/competition.gd) löst den Aufstieg beim Bestätigen der letzten Gesamtwertung aus. Bei Punktgleichstand entscheidet wie bei `0x439b71` der Fahrerplatz in der internen Liste. Nach Gold wird die nächsthöhere Klasse ausgewählt. Bereits verfügbare höhere Klassen bleiben erhalten. Für Gold in der Spiegelklasse speichert Godot einen Abschlussvermerk. Eine zusätzliche Belohnung ist nicht belegt.
- Bei `0x439ac9` übernimmt die Automatik den Wagen. Der Bus fuhr in der Windows-Messung aus dem Stand weiter. Die [Godot-Steuerung](../../game/tracks/drive.gd) folgt mit der vorhandenen Fahrzeugphysik der importierten Fahrlinie. Lenkeinschlag, Geschwindigkeit und Kameraführung während dieser Fahrt sind angenähert. Der Punktestand bleibt unverändert.

## Prüfungen

- Der [Serientest](../../game/tests/championship.gd) prüft 16 Endstände, die Pokalgröße nach zwölf und 25 Schritten, den Aufstieg und die gespeicherte Klassenauswahl. Der [Fahrtest](../../game/tests/competition.gd) prüft nach fünf Sekunden Fahrt die Bewegung des Wagens sowie unveränderte Zeiten, Punkte und Reihenfolge.
- Bei den 16 Siegerehrungen entsprachen 222.561 geprüfte deckende Bildpunkte den jeweiligen Palettenwerten der Windows- und Godot-Fassung. Für den Abschlusshinweis der Gesamtwertung stimmten weitere 3.808 Bildpunkte überein. Überlappungen zählen nur einmal. Die Vergleiche umfassen weder halbtransparente Ränder noch den 3D-Hintergrund.
- 75 Python-Tests und 20 Godot-Prüfungen im eigenständigen Projekt. Fünf Prüfungen liefen zusätzlich mit Grafik und sieben im bearbeitbaren Projekt. Die geänderten Projektdateien und die Instrumentenressource wurden mit dem ZIP verglichen.

Die Originaldateien, die konvertierten Spielressourcen und die Vergleichsbilder bleiben lokal.
