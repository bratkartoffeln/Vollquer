# 0.0.211 · Fensterlicht in Kanada

Die Beleuchtung ist nur in Eigen auf der ersten Karte bei Nacht aktiv. Das Spiel liest die Glasflächen aus 17 Fassadentexturen und lässt dabei die gemalten Sprossen stehen. Es berechnet aus den Texturkoordinaten der Wanddreiecke die Positionen und Leuchtrichtungen von 82 Fenstern. Die Originaldaten bleiben unverändert.

## Licht und Schatten

Der Streckenshader berechnet die Beleuchtung selbst. Jede 16 m große Rasterzelle enthält eine Liste der Fenster in Reichweite. Ihr warmes Licht fällt nach außen und wird mit der Entfernung schwächer. Die Projektion der Glasmaske erzeugt weiche Schatten der Fensterrahmen.

Für Spieler und Gegner prüft der Shader den Lichtweg vom Fenster zur Fahrbahn anhand der Fahrzeugposition, Ausrichtung und Abmessungen. Die Abschattung betrifft nur das jeweilige Fensterlicht. Sie nähert die Silhouette des Wagens mit der vorhandenen Grundfläche und einer geschätzten Höhe an. Bäume, Zug und andere Kulissen werfen keine eigenen dynamischen Schatten.

## Prüfungen

- Unter Linux mit Godot 4.8 bestanden die Tests `night_traffic`, `night`, `rear_lights`, `traffic`, `hazards`, `minimap`, `competition` und `native`. Der erweiterte Nachtverkehrstest prüft Glas, Sprossen, Wand, Lichtpositionen, Richtung, Raster und die Rückkehr zum Tag.
- Mit OpenGL wurden die Häuser an den Gleisen, die Fassaden gegenüber und der Hof am Traktor geprüft. Zwei Aufnahmen mit derselben Kameraposition und demselben Wagen vor einem Fenster zeigten die Abschattung der Fahrbahn bei aktivierter Schattenberechnung.
- Die Tagesansicht am Hof sowie die beiden Classic-Startbilder mit und ohne Polizeilicht waren bytegleich mit Version 0.0.210. Die Aufnahmen und die konvertierten Daten bleiben lokal. Windows wurde nicht getestet.
