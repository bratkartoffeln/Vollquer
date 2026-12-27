# 0.0.216 · Höhennebel auf der österreichischen Schneekarte

Die 15 Nebelbänke liegen in der Schattierung der Strecke. Sie sind unabhängig von den Partikelquellen für Lawinen und Schneekanonen. Die Kacheln 8 bis 10 und 53 bis 55 verwenden die Palettenmasken 144 bis 153. In Eigen entfallen diese flachen Überlagerungen. Die Gitter der Gondeln auf Kachel 11 bleiben erhalten.

Jede Bank besteht aus drei überlappenden Volumen mit Lage und Neigung der ursprünglichen Flächen. Der Shader nimmt 16 Dichteproben pro Blickstrahl und Volumen und begrenzt den Strahl an der sichtbaren Geometrie. Ein gemeinsames Feld driftet mit der Spielzeit. Die Farben, Dicke und Windgeschwindigkeit sind visuell abgestimmt. Die Kartenübersicht bleibt frei. Classic behält die Originaldarstellung.

## Prüfungen unter Linux mit Godot 4.8

- `godot --headless --path . --script tests/alpine_fog.gd` im lokalen Spielbuild prüft alle 45 Volumen bei Tag und Nacht, die Spiegelung, den Höhenversatz der Kamera, die Spieluhr, Classic und den Streckenwechsel.
- Weitere Tests betreffen die Beleuchtung und Effekte mit `night`, `austria_lights`, `night_traffic`, `layers`, `mist` und `volumes`.
- OpenGL auf einer GTX 1050 Ti. Sechs Vorher- und Nachher-Ansichten sowie ein Perspektivtest über dem Fahrzeug. Gleiche Spielzeit ergab bytegleiche Bilder. Nach acht Spielsekunden änderte sich die Nebelstruktur.
- Zwei Classic-Bilder mit und ohne Polizeilicht waren bytegleich mit 0.0.215. Originaldaten und Vergleichsbilder bleiben lokal. Windows wurde nicht getestet.
