# 0.0.181 · Geisterwagen im Originaltakt

Bei 120 Physikschritten pro Sekunde liegen zwei von drei GST-Zeitpunkten zwischen zwei Godot-Schritten. Der [Rekorder](../../game/tracks/time_trial.gd) übernahm bisher die jeweils spätere Position. Er berechnet jetzt den Ort zum Zeitpunkt des Messpunkts aus beiden benachbarten Positionen. Die Drehung folgt dem kürzeren Weg zwischen beiden Orientierungen. Beim Start liefert die grüne Ampel den Anfangswert. Bei einer Rücksetzung, einem Sichtbarkeitswechsel oder einem Sprung über 20 Meter übernimmt der Rekorder die neue Pose direkt. Der Abschnittswert für die Platzierung bleibt ganzzahlig.

## Drei Runden in Moosejaw Falls

Der Schulbus fuhr in beiden Läufen mit denselben automatisierten Eingaben ohne Hindernisse. Die 16.821 protokollierten Zustände einschließlich Start sowie die Zielzeit von 140,1667 Sekunden waren identisch. Verglichen wurde jeder der 10.092 gespeicherten Fahrpunkte mit der zeitlich entsprechenden Position zwischen den Eingaben des Rekorders. Die Referenz ist die in Godot gefahrene Spur. Sie misst die Genauigkeit der Aufzeichnung, keine Abweichung der Fahrzeugphysik vom Windows-Spiel.

| Abstand zur Fahrspur | 0.0.180 | 0.0.181 |
|---|---:|---:|
| Mittelwert in der Kartenebene | 13,67 cm | 3,44 cm |
| Größter Abstand in der Kartenebene | 32,63 cm | 6,29 cm |
| Größter Höhenfehler | 15,94 cm | 2,10 cm |
| Beide Kartenkoordinaten nach Umrechnung exakt | 3.371 | 10.092 |

Die Datei speichert ganze Einheiten von 4,5 cm pro Kartenachse und 2,1 cm in der Höhe. Alle drei Achsen bleiben innerhalb jeweils einer Einheit. Die gespeicherten Abschnittswerte sind in beiden Dateien identisch. Der [Zeitfahrtest](../../game/tests/time_trial.gd) liest die gesamte neue Datei wieder ein und prüft zusätzlich synthetische Fahrten bei 30, 72, 120 und 144 Hz, jeweils normal und gespiegelt.

## Abgleich mit der lokalen deutschen Windows-Fassung

Die Windows-Fassung ruft die Aufzeichnung bei `0x423548` nach der Fahrzeugbewegung auf. Die Routine ab `0x445ca0` schreibt sieben Wörter pro Schritt und erhöht bei `0x445e77` den Zähler. Das Dateiformat aus [0.0.92](../0.0.92/README.md) und die Wiedergabe nach der Zieldurchfahrt aus [0.0.93](../0.0.93/README.md) bleiben erhalten.

Für die neue GST-Datei liefen die Originalbefehle der Positions- und Winkelumrechnung von `0x4459d0` bis vor `0x445a8f` in Unicorn 2.1.4. Der Vergleich mit Godot umfasste alle 21.600 Einträge, davon 11.508 Wiederholungen des letzten Zustands. Nach Umrechnung in das Godot-Koordinatensystem stimmten Position und Ausrichtung in allen Fällen überein. Für die Rangabfrage ab `0x4410e8` lag die Spielerwertung jeweils einen Punkt unter, genau auf oder einen Punkt über dem gespeicherten Abschnittswert. Alle 64.800 Vergleiche ergaben denselben Platz. Diese Prüfung umfasst die beiden Routinen, keine vollständige Windows-Bildausgabe.

Die beiden Messreihen, die GST-Dateien und die Vergleichsskripte liegen lokal unter `build/Klassik-Godot-181-Pruefung/`. Das installierte Original und das Spielerprofil blieben unverändert. Die Godot-Prüfungen für Zeitfahren, Rennen, Ergebnistabelle, Minikarten und Klassik sowie 91 Python-Tests bestanden.
