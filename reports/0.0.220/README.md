# 0.0.220 · Blinkhütchen im Nebel

Die bisherige Palettenüberlagerung griff auf den undurchsichtigen Hintergrund vor dem Nebeldurchgang zu. Dadurch entstanden beim Blinken dunkle Scheiben. In Eigen bei Nacht liefern die drei Originalmasken jetzt die Stärke eines additiven Lichtscheins. Der Tiefentest bleibt aktiv. Rauch und Nebel werden anschließend darüber gezeichnet. Blinkfolge, Umgebungslicht, Scheinwerfer, Tagesdarstellung und Classic bleiben erhalten.

## Prüfung unter Linux mit Godot 4.8

- Für den OpenGL-Vergleich lag eine feste 3D-Nebelbank vor den kanadischen Hütchen. Bei gleicher Kameraposition und Spielzeit wurden die Blinkphasen 23 und 11 verglichen. Im Ausschnitt von 120 × 138 Pixeln um die Lampe waren zuvor 5700 Pixel beim Leuchten dunkler als in der Aus-Phase, danach null. Gezählt wurde eine Abnahme der RGB-Summe um mehr als 12 im 640 × 360 Pixel großen Vergleichsbild.
- night_traffic prüft die Zeichenreihenfolge, Originalmasken, Spiegelung, Blinkfolge und Streckenwechsel. Auch hazards, mist, volumes, alpine_fog und night bestanden.
- Zwei Classic-Bilder waren bytegleich mit 0.0.219. Vergleichsbilder und Spieldaten bleiben lokal. Windows wurde nicht getestet.
