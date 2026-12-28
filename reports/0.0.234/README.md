# 0.0.234 · HD-Texturen im Eigenmodus

Die gewählte Auflösung aktiviert die HD-Darstellung oberhalb von 800 × 600. Die kleinste feste HD-Stufe ist 1280 × 720. Bei der Monitoroption zählt die Bildschirmauflösung. Classic, die Minimap und die HUD-Grafiken behalten ihre bisherige Darstellung.

## Erzeugung und Anpassung

Godot erzeugt die Farbtexturen beim Laden lokal aus den vorhandenen Vorlagen. Die Streckenkacheln wachsen einzeln von 64 × 64 auf 192 × 192 Pixel. Die Fahrzeugflächen können mehrere Kacheln überspannen und werden zusammen vergrößert. Die Fahrzeugvorschau hat einen eigenen Atlas. Die zusätzlichen Texturen benötigen beim Laden Rechenzeit und Grafikspeicher.

| Atlas | HD-Größe |
| --- | --- |
| Sechs Strecken | je 3072 × 3072 |
| Cape Thor | 3072 × 3840 |
| Rennfahrzeuge | 3072 × 1536 |
| Fahrzeugvorschau | 768 × 4608 |

Die neue, unabhängig erzeugte Datei `game/tracks/materials.webp` enthält neun Detailmuster. Von links nach rechts liegen oben Asphalt, Fels und Gras, in der Mitte Holz, Putz und Eis sowie unten Metall, Reifenprofil und Wasser. Der Shader `hd.gdshaderinc` kombiniert sie anhand von Strecke, Kachel, Flächenausrichtung, Farbe und Objektart mit den Vorlagen. Die Zuordnung ist eine Näherung. Die Reifen nutzen lokale Radkoordinaten. Bei transparenten Palettenflächen werden die sichtbaren Farben nach der Palettenabfrage geglättet.

Die Geometrie und Texturkoordinaten bleiben erhalten. Fensterlicht und Schattenprojektion lesen weiterhin dieselbe Maske aus den ursprünglichen Fassaden. Originaldaten, erzeugte Renntexturen und Vergleichsbilder bleiben lokal.

## Prüfungen

Godot 4.8 unter Linux. `hd_textures` prüft die Umschaltung, die Fahrzeugvorschau, die Atlasgrößen und auf allen sieben Nachtstrecken die bytegleiche Fenstermaske und das Lichtgitter. Zusätzlich bestanden `showroom`, `options`, `layers`, `town_lights` und `night`. Der OpenGL-Test `vehicle_lighting` bestand auch mit expliziter HD-Auflösung. Direkte Bildvergleiche für vier Fahrzeuge und zwei Hafenabschnitte auf Cape Thor. Kein Windows-Test und keine Sichtprüfung jeder einzelnen Fläche.
