# 0.0.214 · Rauch und Nebel in Eigen

Die vorhandenen Quellen, Bewegungen und Lebenszeiten bestimmen weiterhin die Wolken. Der Shader tastet pro Blickstrahl acht Stellen eines bewegten dreidimensionalen Dichtefelds ab. Die Tiefe der undurchsichtigen Szene begrenzt den sichtbaren Anteil. Die Farbwerte für Tag und Nacht sind visuell abgestimmt. Das Licht der Fahrzeuge und der kanadischen Explosionen wird pro Wolkenzentrum angenähert. Die Bewegung folgt der Spielsimulation ohne zusätzliche Strömungsphysik.

| Strecke | Streckenspezifische Quellen |
| --- | --- |
| Kanada | 4 Rauch, 3 Nebel |
| USA | 2 Rauch, 1 Staubwirbel |
| Karibik | Keine festen Quellen |
| Brasilien | 3 Rauch, 16 Nebel, 6 dunkle Wolken |
| Österreich | 3 Schneekanonen, 14 Lawinenquellen |
| Island | 10 Rauch, 4 dunkle Wolken, 5 Geysire |
| Tokio | Keine festen Quellen |

Fahrzeugqualm und Explosionsrauch nutzen auf allen Karten denselben Renderer. Classic behält die ursprüngliche Darstellung.

## Prüfungen unter Linux mit Godot 4.8

- Der Test `tests/volumes.gd` prüft alle sieben Karten in Eigen bei Tag und Nacht in beiden Richtungen sowie die Trennung von Classic. Aufruf im lokalen Spielbuild mit `godot --headless --path . --script tests/volumes.gd`.
- Bestandene Regressionstests im selben Build waren mist, layers, traffic, hazards, night, night_traffic, nitro, squash, explosion, strikes und precipitation.
- OpenGL auf einer GTX 1050 Ti. 14 Reifenqualmbilder mit identischer Emission und 22 Bildvergleiche für die streckenspezifischen Quelltypen 302, 304, 351, 353, 358 und 359. Der Rauchschalter wirkte jeweils wie vorgesehen. Die Geysire wurden im automatischen Quellentest geprüft.
- Zwei Classic-Bilder mit und ohne Polizeilicht waren bytegleich mit 0.0.213. Originaldaten und Vergleichsbilder bleiben lokal. Windows wurde nicht getestet.
