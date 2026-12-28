# 0.0.226 · Wasserfälle in Brasilien

Auf der Regenwaldstrecke unterbrechen drei nasse Abschnitte die obere Fahrbahn. Im Eigenmodus erhalten die zwölf Rastereinträge dieser Abschnitte beim Laden die Kennung 16. Die letzte Ziffer erhält die nasse Oberfläche. Die erste Ziffer setzt die obere Fahrbahn fort, sodass 110 auf der Talseite einen Absturz zulässt. Die Felsseite mit Kennung 80 bleibt fest. Classic verwendet weiterhin das ursprüngliche Raster mit Kennung 6.

## Prüfung unter Linux mit Godot 4.8

- `cliffs -- --eigen` prüft die beiden Wasserfallpassagen in Brasilien normal und gespiegelt. Die drei neu geöffneten Kanten erlauben Absturz und Rückkehr. Die Debuganzeige stimmt mit den Fahrversuchen überein.
- Zwölf lokale Durchfahrten mit dem Schulbus bei 26 m/s Startgeschwindigkeit verliefen ohne Stoß. Alle drei nassen Stellen wurden in beiden Richtungen auf beiden Kartenvarianten befahren. Die gemeinsam geladene Originalressource behielt Kennung 6.
- `cliffs` prüft Classic auf allen sieben Strecken in beiden Spiegelvarianten. Windows wurde nicht getestet.
