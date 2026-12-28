# 0.0.228 · Wind und Feuer im Regenwald

Im Eigenmodus bewegen sich die Blätter am Streckenrand bei Tag und Nacht. Böen laufen durch benachbarte Baumkronen. Die Blätter flattern je nach Standort zeitversetzt. Die Kartenübersicht bleibt ruhig.

Tagsüber glimmen die Kohlen der vier Lagerfeuer. Nachts steigen dort animierte Flammen auf. Acht kleine Feuerschalen flankieren die Treppe der Stufenpyramide auf zwei Ebenen. Auf den beiden steinernen Torbögen stehen je zwei weitere Schalen. Alle Feuer werfen flackerndes Licht auf die Umgebung und auf vorbeifahrende Wagen. Die Positionen stehen in `game/tracks/forest_fires.gd`. Classic und die Fahrphysik bleiben unverändert.

## Prüfungen mit Godot 4.8 unter Linux

- `town_lights` prüft Modus, Tageszeit, gespiegelte Standorte, Lichtquellen und Spielzeit. Keine Fehler.
- `layers` prüft die Streckenebenen in beiden Richtungen. Keine Fehler.
- `vehicle_lighting` mit OpenGL erfasst im isolierten Fahrzeugvergleich für Lagerfeuer und Schale jeweils 4.326 aufgehellte Pixel. Keine Fehler.
- Lokale Bildvergleiche zeigen die Bewegung an vier Waldabschnitten bei Tag und Nacht sowie Glut und Flammen zu zwei Zeitpunkten. Die Standorte an Pyramide und Toren wurden aus der Vogelperspektive kontrolliert.

Windows wurde nicht getestet. Originaldaten und Vergleichsbilder bleiben lokal.
