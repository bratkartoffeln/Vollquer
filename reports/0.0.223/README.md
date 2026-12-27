# 0.0.223 · Leuchtturmkurve

In Classic und Eigen treffen vier versetzte Felskanten unter der oberen Straße und eine offene Dachkante wieder zusammen. Die Korrektur betrifft nur das sichtbare Karibik-Modell. Fahrbahn, Kollisionsflächen und Originaldateien bleiben unverändert.

Bei Nacht im Eigenmodus folgt der Lichtfleck auf Oberflächen dem Radius der beiden waagerechten Lichtkegel. So entfällt die zusätzliche Projektion nach unten. Die sieben Dachflächen sind vom eigenen Leuchtfeuer ausgenommen.

Godot 4.8 unter Linux. Der Test `layers` prüft alle sieben Strecken in beiden Richtungen und zählt die angrenzenden Dreiecke an den vier Felsecken und der Dachspitze. `layers`, `town_lights` und `vehicle_lighting` liefen ohne Fehler. Lokaler OpenGL-Bildvergleich an Felsen und Turm. Windows wurde nicht getestet.
