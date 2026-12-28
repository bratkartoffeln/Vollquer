# 0.0.229 · Nachtlicht und Goldseilbahn

Im Eigenmodus übergibt die gemeinsame Nachtbeleuchtung jeder Kamera die aktuellen Explosionen, Nitrosterne und Wiederbelebungssterne. Bisher erfolgte das nur in Kanada. Ein Wassereintritt erzeugt weiterhin keinen Feuerblitz.

In Lost Ruins fällt flackerndes Licht aus beiden Steinmasken auf die Rampen. Der Schein sitzt hinter der Öffnung, sodass vorbeilaufende Felsbrocken ihn verdecken können.

In Gold Rush folgen drei goldene Lichtquellen den Ladungen des bestehenden Lorenzugs. Vier weitere bewegen sich mit den zuvor statischen Seilbahnbehältern. Die Originalgeometrie von Haken, Ladung und Behälter bewegt sich gemeinsam entlang der Seilstücke. Die Stützpunkte in `game/tracks/gold_lift.gd` stammen aus dem Streckenmodell. Für das einzelne Seil ist ein Pendelbetrieb mit 38 Metern Abstand und 36 Sekunden pro Hin- und Rückfahrt gewählt. An den Enden bremsen die Behälter ab. Classic, Tagesfahrten und Kollisionsflächen bleiben unverändert.

## Prüfungen

- Godot 4.8 unter Linux. `night_traffic` prüft die drei Lichtarten auf allen sieben Strecken. `town_lights` kontrolliert die Felsausgänge, die Reihenfolge der Behälter, ihre Aufhängung und die Lichtpositionen bei normaler und gespiegelter Fahrt.
- `vehicle_lighting` prüft unter OpenGL unter anderem Explosionslicht, Nitro und Wiederbelebung auf der Karosserie.
- Lokale Bildvergleiche zeigen die Explosion im Regenwald, beide beleuchteten Rampen, die drei Loren und die Bewegung der Goldbehälter in beiden Streckenvarianten.

Die Originaldaten und die Aufnahmen bleiben lokal. Windows wurde nicht getestet.
