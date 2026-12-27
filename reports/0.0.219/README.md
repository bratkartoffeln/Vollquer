# 0.0.219 · Höhennebel in Eigen

Kanada (12), Brasilien (56) und Island (36) verwenden für die bisherigen Wolkenflächen dasselbe räumliche Dichtefeld wie Österreich (45). Die neuen Volumen sind etwas durchsichtiger. Sie übernehmen Höhe und Neigung der Flächen aus den Streckendaten. Auf den drei weiteren Karten teilen sich zwei Dreiecke ein Viereck, in Österreich sind es vier. Die Größe des Texturatlas bestimmt die Zuordnung auf Island.

Auf den übrigen drei Strecken fanden sich keine entsprechenden Nebelmasken. Die Kartenübersicht bleibt frei. Die Originaldaten bleiben lokal.

## Prüfung unter Linux mit Godot 4.8

- Der Test alpine_fog lädt alle sieben Karten in Classic und Eigen bei Tag und Nacht, jeweils normal und gespiegelt. Er prüft unter anderem die 149 Volumen, die Kamerahöhe und die Bewegung mit der Spielzeit.
- OpenGL-Vergleich von vier Ansichten mit flachen Wolken und 3D-Nebel. Zwei Classic-Bilder waren bytegleich mit 0.0.218.
- Windows wurde nicht getestet.
