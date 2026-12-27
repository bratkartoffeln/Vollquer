# 0.0.110 · Dampf auf Island und Größe der Effekte

## Geysir und Vulkan

Die fünf Geysire werfen den Wagen bei Kontakt während des Ausbruchs in einen Salto. Die beiden aufsteigenden Kugeln im Vulkan lösen bei einem Treffer im Sprung eine Explosion mit Rücksetzung aus. Die [Trefferprüfung aus 0.0.109](../0.0.109/README.md) bleibt bestehen.

In der Windows-Fassung prüft die Routine ab `0x42b936` den Geysir vom Typ 305. Der Kontakt ist in den Schritten 41 bis 54 eines 55 Schritte langen Zyklus aktiv. Der Ausstoß beginnt in Schritt 42 und wiederholt sich jeden zweiten Schritt bis einschließlich 54. Dabei entstehen sieben Wolken. Der Aufruf bei `0x42bb34` verwendet acht Bilder aus der unteren Hälfte von `SMOKE.TEX`. Die erste sichtbare Wolke folgt einen Schritt nach ihrer Erzeugung. Aufsteigender Dampf kann noch nach der aktiven Phase zu sehen sein. Die zusätzlich gezeichneten orangefarbenen Funken entfielen, da der untersuchte Ablauf nur Rauch erzeugt.

## Vergleich der Bildgrößen

Für die Messung stand in einer temporären Kopie der Spieldaten ein Geysir an einem festen Punkt vor der Startkamera in Kanada. Ein einfarbiger Maskenindex ersetzte dort die acht Rauchbilder. So ließ sich auch der sonst durchscheinende Rand messen. Die Windows-EXE blieb unverändert. In Godot lag dieselbe Testmaske bei der ermittelten Kameratiefe in der Bildmitte.

| Auflösung | Breite in Windows | Breite in Godot | Höhe in Windows | Höhe in Godot |
| --- | ---: | ---: | ---: | ---: |
| 320 × 200 | 17 px | 16 px | teilweise verdeckt | 16 px |
| 640 × 480 | 34 px | 34 px | teilweise verdeckt | 42 px |
| 800 × 600 | 25 px | 24 px | 29 px | 30 px |

Die Stichproben haben unterschiedliche Anfangsbreiten. Bei 800 × 600 hätte die alte Godot-Berechnung die Testwolke etwa 84 Pixel breit dargestellt. Je nach Lage des Mittelpunkts im Pixelraster kann die sichtbare Kante um einen Pixel abweichen.

Die Zeichenroutinen bei `0x42e38f` und `0x42e649` verschieben die Breite im Festkommaformat und die beiden Skalen jeweils fünf Bits nach rechts, bevor sie die Faktoren multiplizieren. Die Division durch 1024 und die Kameratiefe ergibt die projizierte Größe. Bei 395 von 398 Stichproben stimmten beide Produkte exakt mit der Breite vor dem Wachstumsschritt überein. Drei Werte aus demselben Bild bei 800 × 600 passten zur bereits fortgeschriebenen Breite. Die getrennt ausgelesenen Puffer erlauben für dieses Bild keine eindeutige zeitliche Zuordnung.

Die [gemeinsame Größenberechnung](../../game/tracks/compositor.gd) gilt auch für weitere Effekte, darunter Nitrosterne, Leuchten, Staub und Explosionsbilder. Die Pixelmessung oben bezieht sich ausschließlich auf den Geysir. Höhere Auflösungen übernehmen die Projektion von 800 × 600 skaliert auf die Bildhöhe.

## Prüfungen

- [Streckenereignisse](../../game/tests/traffic.gd) prüfen den vollständigen Zyklus, die sieben Wolken und die Kollisionen mit den beiden Kugeln. [Streckenphysik](../../game/tests/hazards.gd) prüft Salto und Landung.
- [Schattierung](../../game/tests/layers.gd) vergleicht die Größen mit den drei Messwerten. Die grafischen Tests prüften die Überlagerung mit und ohne Verdeckung auf sieben Kursen sowie [Nebel und Leuchten](../../game/tests/mist.gd).
- Elf Godot-Testskripte und 89 Python-Tests bestanden. Alle 914 Einträge des lokalen Archivs wurden mit dem Projekt verglichen. Die sieben Minikarten blieben unverändert. Originaldaten und Aufnahmen bleiben lokal.
