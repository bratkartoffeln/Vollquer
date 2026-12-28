# 0.0.236 · Lichtschein der Startampel

Im Eigenmodus erhellt die Startampel das Bild unter den Instrumenten und der Minimap. Rot und Gelb leuchten in der zweiten aktiven Phase gemeinsam. Beim Umschalten ist der Schein am stärksten. Bei Grün klingt er bis zum Verschwinden der Ampel aus. Die Intensität steigt nachts von 0,14 auf 0,19.

Der Effekt verwendet die vorhandenen Ampelphasen und die Rennzeit. Classic, Startzeitpunkt und Signaltöne bleiben unverändert.

Unter Linux mit Godot 4.8 bestanden die Tests `start_glow`, `camera` und `night`. OpenGL-Aufnahmen auf der ersten Strecke zeigen die vier Ampelzustände jeweils bei Tag und Nacht. Windows, Splitscreen und LAN wurden nicht visuell geprüft.
