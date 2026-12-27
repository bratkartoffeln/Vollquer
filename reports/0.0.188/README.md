# 0.0.188 · Splitter und lose Hindernisse

Bei einem harten Zusammenstoß fliegen sechs Splitter vom Kontaktpunkt weg. Ihre Flugrichtung hängt auch davon ab, wie weit sich beide Wagen vor dem Stoß bewegt haben. Bisher nutzte Vollquer die Geschwindigkeit nach der Kollision. Auch lose Steine und Hütchen übernehmen jetzt die gemessene Bewegung des Wagens, der sie trifft.

## Vergleich mit Blei_win.exe

Die deutsche Windows-Fassung berechnet ab `0x423162` die Lage beider Achsen. `0x427ce0` mittelt die beiden horizontalen Verschiebungen. Bei ungleichen Achsabständen wirkt sich die Drehung des Fahrzeugs auf diesen Mittelwert aus. Vollquer verwendet dafür die Radpositionen der importierten Modelle. Die erste Messung nach dem Zurücksetzen beginnt ohne Vorgeschichte.

Für einen isolierten Vergleich liefen beide Routinen lokal in Unicorn. Als Eingabe dienten die Achsabstände aller elf importierten Wagen und eine Verschiebung um (3, −4) mit einer Drehung von 0,2 auf 0,7 Radiant. In allen 22 Fällen einschließlich der Spiegelungen lag die Abweichung der Mittelwertformel je Komponente unter 0,000001 Karteneinheiten.

Die Splitterroutine ab `0x4242da` mittelt die Achsbewegung beider Wagen. Sie addiert die Zufallsanteile vor dem Abschneiden auf 1/1024 und startet die Splitter auf mittlerer Fahrzeughöhe. Die zusätzliche Höhe bei Blitzeinschlägen bleibt erhalten.

Mit der mittleren Bewegung (2,375 / 1,3125) und 64 vorgegebenen Startwerten stimmten alle 2.304 ganzzahligen Komponenten für Flug und Drehung der 384 Splitter überein. Sechs Vergleichsvektoren stehen in [impulses.gd](../../game/tests/impulses.gd).

## Prüfung und Grenzen

[stones.gd](../../game/tests/stones.gd) prüft den Wurf bei 72 und 120 Hz auf der normalen und gespiegelten USA-Strecke. Bei acht Einheiten Achsweg und anschließendem Stillstand erhält der Stein −24/7 Einheiten in Z-Richtung und den Drehwert 40. An der Ganzzahlgrenze gleicht die Berechnung kleine Rundungsfehler der Godot-Vektoren aus.

Vollquer erfasst die Bewegung in 72-Hz-Schritten. Die Windows-Fassung kann mehrere Schritte zwischen zwei Abfragen bündeln. Außerdem hat der Splittereffekt in Vollquer eine eigene Zufallsfolge. Der Vergleich belegt die Startwerte bei gleichen Eingaben. Die genaue Reihenfolge der Effekte über ein vollständiges Rennen bleibt offen. Originaldaten und lokale Messdateien bleiben außerhalb des Repositorys.
