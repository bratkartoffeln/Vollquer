# 0.0.222 · Inselwind und FISH-Hütte

Im Eigenmodus reagieren auf der Karibik-Karte 42 Palmen, acht hängende Fahnen, vier Flaggen an Masten und das karierte Zielbanner auf wechselnde Böen. Die Bewegungen folgen der Spielzeit mit einer beim Programmstart gewählten Phase. Beide Ansichten im geteilten Bildschirm verwenden dieselbe Phase. Der Wind verbraucht keine Zufallswerte der Rennsimulation. Wurzeln, Befestigungen und Kollisionsgeometrie bleiben fest.

Die Fenster der FISH-Hütte nutzen die Kacheln 28 und 29. Nachts werfen 22 Glasflächen warmes Licht auf die Umgebung und auf vorbeifahrende Autos. Sechs weitere Lichtquellen entstehen an der wiederverwendeten Fassade beim Ziel.

## Prüfung unter Linux mit Godot 4.8

- town_lights prüft die Verankerung, die beweglichen Stoffflächen, die Palmenspitzen, die Zahl der Glasflächen und die Trennung von Classic für beide Streckenrichtungen.
- night, minimap, layers, traffic und vehicle_lighting bestanden.
- Sechs OpenGL-Ansichten bei Tag und Nacht wurden jeweils zu zwei Windzeitpunkten verglichen. Zwei Classic-Vergleichsbilder sind bytegleich mit 0.0.221.
- Windows wurde nicht getestet. Originaldaten und Vergleichsbilder bleiben lokal.
