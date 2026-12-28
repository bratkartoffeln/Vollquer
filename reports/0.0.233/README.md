# 0.0.233 · Hafenlaternen auf Cape Thor

Im Eigenmodus bei Nacht beleuchten elf Laternen die Hafenstraße und vorbeifahrende Autos. Die vier unteren Glasflächen pro Laterne teilen sich einen Punkt am Mast. Daraus ergeben sich die Positionen für Lichtschein, Lichtkegel und Umgebungslicht auch auf der gespiegelten Strecke. Nur das Glas der Kachel 108 erhält eine Leuchtmaske.

Unter Linux mit Godot 4.8 bestanden die Tests `town_lights` und `night`. Sie prüfen unter anderem die elf Lichtquellen, die Positionen der Lichtkegel und die Trennung von Classic und Tag. Der OpenGL-Bildvergleich zeigt die Hafenhalle und die Häuserzeile vor und nach der Änderung sowie gespiegelt. Die Aufnahmen und Originaldaten bleiben lokal. Windows wurde nicht getestet.
