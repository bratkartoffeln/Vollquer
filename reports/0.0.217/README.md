# 0.0.217 · Licht auf Fahrzeugen in Eigen

Spieler und Gegner nutzen in jeder Ansicht dieselben Lichtquellen wie die Strecke. Das gilt auch für Räder, Doppelachsen und die Auspuffrohre des Trucks. Die Fahrzeugtextur behält ihre eigenen UV-Koordinaten. Nachtfarben lassen Spielraum für helle Lichtquellen. Die sichtbaren Dreiecksflächen bestimmen den Einfallswinkel gerichteter Lichter. Dunkle Reifen reflektieren weniger Licht als helle Karosserieteile.

Die vorhandenen Aktivierungszeiten und Karten bleiben maßgeblich. So beleuchten in Kanada auch Zug, Traktor und Warnzeichen die Fahrzeuge. Fenster und Laternen berücksichtigen weiterhin die Fahrzeugschatten auf der Straße. Ein Wagen schattet sich dabei nicht selbst ab. Die gesonderte Darstellung des Zeitfahrgeists bleibt erhalten. Eigene Materialien mit abweichender Textur oder eigenem Shader behalten ihr bisheriges Verhalten.

## Prüfungen unter Linux und Godot 4.8

- `godot --headless --path . --script tests/vehicle_lighting.gd` prüft im lokalen Spielbuild alle elf Modelle auf sieben Strecken sowie die Trennung von Classic.
- Mit Grafik und optionalem Bildordner lässt sich der Test über `godot --path . --script tests/vehicle_lighting.gd -- /tmp` ausführen. Bei ausgeblendeter Umgebung und isolierten Lichtquellen hellten sich je nach Quelle 1133 bis 6222 Pixel am Wagen auf. Geprüft wurden Straßenlaterne, Fenster, Gondel, Scheinwerfer, Rücklicht, Bremslicht, Rückfahrlicht, Blaulicht, Schrankenlicht, Blinkhütchen, Explosion, Nitro und Wiederbelebung.
- OpenGL auf einer GTX 1050 Ti. Zusätzlich wurden zwei Fahrzeuge im österreichischen Dorf gemeinsam betrachtet. Zwei Classic-Bilder waren bytegleich mit 0.0.216.
- Auch rear_lights, night, night_traffic, austria_lights, alpine_fog, layers, nitro, squash, native, competition und spectator bestanden. Windows wurde nicht getestet.
