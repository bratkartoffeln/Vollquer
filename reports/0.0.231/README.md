# 0.0.231 · Cape Thor bei Nacht

Auf dem Frachter waren die Containeroberseiten 72 und 104 als Fenster eingetragen. Beide Einträge sind entfernt. Die Fenster der Brücke und die Hafenbeleuchtung bleiben erhalten.

Im Eigenmodus liest die Nachtbeleuchtung die heißen Adern aus den acht Lavatexturen der Vulkanhänge und des Kraterrands. Beim Laden der Strecke entstehen daraus räumlich gebündelte Lichtquellen. Der Krater strahlt zusätzlich in einem Umkreis von bis zu 34 Metern. Die zwei Lavabälle haben eine dunkle Kruste mit glühenden Rissen. Ihr Licht folgt der Bewegung und beleuchtet auch vorbeifahrende Wagen.

## Prüfungen unter Linux mit Godot 4.8

- `town_lights` prüft die Fensterzuordnung, Tag und Nacht, Classic und Eigen, gespiegelte Positionen und bewegte Lichtquellen.
- `vehicle_lighting` erfasst im isolierten OpenGL-Vergleich 2.636 aufgehellte Fahrzeugpixel für eine Lavaader, 3.779 für den Krater und 3.886 für einen Lavaball.
- `night_traffic`, `night` und `layers` prüfen die bestehenden Nacht- und Streckeneffekte.
- Lokale Bildvergleiche zeigen Frachter, Hänge, Krater und Kugeln in beiden Streckenrichtungen.

Windows wurde nicht getestet. Originaldaten und Vergleichsbilder bleiben lokal.
