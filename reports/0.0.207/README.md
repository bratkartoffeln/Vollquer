# Blaue Sterne bei der Rückkehr

Bei Explosion, Wasserunfall und Lawine erscheinen zehn Sterne gleichzeitig. Sie folgen dem Wagen 60 Schritte lang bei 36 Hz. Der Neustartton setzt zusammen mit den Sternen nach dem 61. Schritt ein. Die Dauer des Schutzes nach dem Aufsetzen bleibt unverändert.

## Vergleich mit der Windows-Fassung

Die lokal emulierten Routinen erzeugen bei Zählerstand 60 jeweils zehn Effekte vom Typ 11. Die Aufrufe für Explosion, Wasser und Lawine beginnen bei `0x42f46a`, `0x4314ea` und `0x4323ad`. Der Ton folgt bei `0x42f562`, `0x4315d2` und `0x432498`.

Die Routine ab `0x432b20` liest die Fahrzeugmitte bei jedem Schritt neu ein. Zwei Zufallswerte pro Stern bestimmen die Startwinkel. Der dritte Achsenwinkel steigt um zehn Grad pro Schritt. Der Radius sinkt von 250 um acht Einheiten je Schritt bis auf 50. Die Breite bleibt bei 150.

Mit Startwert 1988 und bewegter Fahrzeugmitte stimmten alle 1.800 Datensätze für Mittelpunkt, Winkel und Radius überein (drei Unfallarten, zehn Sterne, 60 Schritte). Der gespiegelte Godot-Durchlauf ergab nach Rückrechnung dieselben Werte. Die Emulation endet vor der Bildausgabe. Die räumliche Drehung in Godot, die Verdeckung und die Bildschirmpositionen sind noch nicht per Bildvergleich bestätigt.

## Prüfung mit Godot 4.8

- `returns` im Basisprojekt und im lokal konvertierten Spiel prüft Zeitpunkt, Lebensdauer, Zufallsfolge, Bewegung und das Entfernen eines Fahrzeugs.
- `decks` prüft zwölf Abstürze in beiden Streckenrichtungen. Die Höhenmessung erfolgt beim Absetzen, einen Effektschritt nach dem Sichtbarwerden.
- `explosion`, `traffic`, `hazards`, `minimap`, `competition`, `nitro`, `water`, `rival_clock`, `native` und `options` bestanden.
- `network --snow` bestand mit zwei Prozessen auf dem lokalen Rechner.

Die Originaldateien und die Messreihen bleiben lokal.
