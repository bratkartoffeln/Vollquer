# 0.0.215 · Österreich bei Nacht

In Eigen beleuchten 146 Fenster und 25 Straßenlaternen das verschneite Dorf. Die Lichtmasken berücksichtigen die unterschiedlichen Fensterrahmen und Sprossen des österreichischen Texturatlas. Wie in Kanada können Wagen das Licht abschatten. Das größere Raster erfasst auch die westlichen Häuser. Die Straßenlaternen nutzen die gemeinsamen Spitzen der drei Glasflächen als Bezugspunkte.

Beide Gondeln haben beleuchtete Scheiben und eine mitfahrende Lichtquelle mit begrenzter Reichweite. Hoch über der Schlucht erreicht das Licht den Talboden nicht. Die Beleuchtung folgt der interpolierten Position jeder Gondel. Die Originaltexturen bleiben lokal und unverändert.

## Prüfungen

Godot 4.8 unter Linux. Der Test `austria_lights` prüft Lichtquellen und Raster, Spiegelung, Masken, Gondelfahrt und Übersicht sowie die Trennung von Classic und Tag. Auch `night`, `night_traffic`, `layers` und `volumes` bestanden. Im lokalen Build lässt sich der neue Test mit `godot --headless --path . --script tests/austria_lights.gd` wiederholen.

Fünf OpenGL-Ansichten von Dorf und Gondel wurden auf einer GTX 1050 Ti geprüft. Zwei Classic-Vergleichsbilder mit und ohne Polizeilicht waren bytegleich mit 0.0.214. Windows wurde nicht getestet.
