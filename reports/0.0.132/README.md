# 0.0.132 · Fahrzeugkontur an der Bande

## Wann zählt das Tempo?

Die Windows-Fassung berechnet die Größe der Fahrzeugkontur bei `0x422636` aus dem gespeicherten Betrag der Längsgeschwindigkeit in km/h. Der Faktor beträgt `1 + km/h / 220`. Die Fahrbahnabfrage folgt bei `0x4226c6`. Erst danach ermittelt die Bewegungsroutine bei `0x40e60d` die aktuelle Längsgeschwindigkeit vor der Beschleunigung. Die Bandenprüfung ab `0x422ce9` verwendet noch die bisherige Kontur. Bei `0x42329c` übernimmt das Spiel die neue Messung für den nächsten Schritt.

Die [Bodenmessung](../../game/tracks/flight.gd) merkt sich dieses Tempo für den nächsten Schritt von 1/72 Sekunde. Nach einem Neustart ohne vorherigen Messwert verwendet sie zunächst das aktuelle Tempo. Die [Gegner](../../game/tracks/rival_flight.gd) verwenden die Kontur auch beim Nachfedern nach einem Sprung.

## Vergleich in Kanada

Im [vorigen Vergleich](../0.0.131/README.md) fehlte im isolierten Fahrversuch die Kollisionsprüfung nach der Bewegung. Im Rennen war sie bereits aktiv. Allein diese Korrektur des Versuchs reduziert die Abweichung in Abschnitt 55 von 46 cm auf ungefähr 1 mm und von 16,14 auf 0,06 m/s.

Beide Spalten der folgenden Tabelle enthalten die Bandenprüfung. In Abschnitt 72 entfällt ein verfrühter Stoß. In Abschnitt 73 trifft der Gegner die Bande im zweiten Schritt. Die [Tests](../../game/tests/rails.gd) prüfen zusätzlich den Stoß im ersten Schritt in Abschnitt 55 und alle drei Situationen auf der gespiegelten Strecke.

| Abweichung zur Windows-Fahrt | 0.0.131 | 0.0.132 |
|---|---:|---:|
| Abschnitt 72, horizontale Position | 21,86 cm | 5,56 cm |
| Abschnitt 72, Geschwindigkeitsvektor | 5,89 m/s | 1,67 m/s |
| Abschnitt 73, horizontale Position | 24,23 cm | 0,43 cm |
| Abschnitt 73, Geschwindigkeitsvektor | 8,82 m/s | 0,44 m/s |
| Mittlere horizontale Positionsabweichung | 0,72 cm | 0,69 cm |
| Größte horizontale Positionsabweichung | 24,23 cm | 8,81 cm |
| Größte Abweichung des Geschwindigkeitsvektors | 8,82 m/s | 2,25 m/s |

Die letzten drei Zeilen beziehen sich auf 1.759 kurze Fahrten mit ein bis drei Schritten ohne Fahrzeugkontakt. Die Antriebskraft wurde aus der gemessenen Geschwindigkeitsänderung geschätzt. Die größte Abweichung der Geschwindigkeit bleibt in einer anderen Fahrt in Abschnitt 72. Aus diesen Messungen lässt sich keine Genauigkeit für ganze Rennen ableiten.

## Prüfungen

27 Godot-Testreihen und 89 Python-Tests bestanden. Weitere 102 aufgezeichnete Bandenkontakte wurden einzeln nachgestellt. Der [Reifentest](../../game/tests/grip.gd) vergleicht den Messzeitpunkt bei 72 und 120 Hz. Die Rundenprüfung umfasst alle sieben Strecken normal und gespiegelt.

Auf Island wurden alle fünf Geysire und beide aufsteigenden Vulkankugeln erneut geprüft. Ein aktiver Geysir löst einen Salto aus. Beim Sprung über den Vulkan führt der Kontakt mit einer Kugel zur Explosion und Rücksetzung. Die Testfahrten umfassen auch den freien Sprung zwischen den Kugeln.

Alle 914 Einträge des lokalen Archivs wurden mit der Testversion verglichen. Die sieben Minikarten stimmen mit den lokalen Streckendaten überein. Originaldateien, Testarchiv und vollständige Messfahrten verbleiben lokal.
