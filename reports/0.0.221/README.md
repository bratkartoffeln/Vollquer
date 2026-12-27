# 0.0.221 · Karibik bei Nacht

In Eigen trägt der Leuchtturm zwei Linsen auf einer gemeinsamen waagerechten Achse. Beide Kegel rotieren mit der Spielzeit in acht Sekunden um 360 Grad. Ihre Mittellinien stehen sich exakt um 180 Grad gegenüber. Jeder Kegel reicht 850 Spieleinheiten weit. Der entfernteste vermessene Punkt der Strecke liegt etwa 729 Einheiten vom Turm entfernt.

Die acht roten Dachleuchten wechseln alle 0,75 Sekunden zwischen zwei Gruppen. Auf der Straße erhalten 26 Ausleger und elf weitere Lampenköpfe einen Lichtschein, einen räumlichen Lichtkegel und eine Lichtquelle im vorhandenen Raster. Die vier Hovercrafts verwenden die beiden Bugformen der Originalmodelle. Ihre Scheinwerfer haben eigene Plätze im Shader und folgen der interpolierten Fahrzeugposition.

Die Kegel enden aus Sicht der Kamera an der sichtbaren Oberfläche. Die Lichtberechnung auf Gelände und Fahrzeugen ist angenähert. Es gibt keine vollständige Schattenberechnung aus Sicht des Leuchtturms.

## Prüfung unter Linux mit Godot 4.8

- town_lights prüft unter anderem die Lampenzahl, Spiegelung, Blinkphasen, gemeinsame Achse, Drehung, Reichweite, Bewegung und Ausblendung der Hovercrafts sowie den Wechsel zu Tag und Classic.
- night, night_traffic, vehicle_lighting, rear_lights, traffic und layers bestanden.
- OpenGL-Sichtprüfung am Dach, an den Straßenlaternen, den Hovercrafts und am Turm aus mehreren Winkeln einschließlich der Draufsicht auf die Strecke. Zwei Classic-Bilder waren bytegleich mit 0.0.220.
- Originaldaten und Vergleichsbilder bleiben lokal. Windows wurde nicht getestet.
