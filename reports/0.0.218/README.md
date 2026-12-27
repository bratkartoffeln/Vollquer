# 0.0.218 – Stadtbeleuchtung im Eigenmodus

Bei Nacht nutzen USA, Karibik, Brasilien, Island und Tokio das vorhandene Lichtraster für Fenster. Die Masken entstehen lokal aus den Fassadentexturen. In Tokio ist der zusätzliche Lichtanteil wegen der bereits hellen Texturen reduziert. Kanada und Österreich behalten ihre eigenen Fensterdefinitionen.

In den USA folgen zwölf Ampelköpfe und das Warnlicht am Bergwerk der Texturanimation. Zwölf Laternen erhellen die Straße. Die beiden Sattelzüge haben je zwei Scheinwerfer, zwei Rückleuchten, obere rote Markierungen und sechs seitliche Leuchten. Die Lichtquellen wirken über denselben Shader auf Gelände und Fahrzeuge.

## Prüfungen unter Linux mit Godot 4.8

- `town_lights` prüft die fünf Karten normal und gespiegelt, Classic und Eigen sowie Tag und Nacht. Im Raster liegen 178 Quellen in den USA, 342 in der Karibik, 10 in Brasilien, 85 auf Island und 619 in Tokio. Die Zahlen enthalten auch ortsfeste Lampen.
- `traffic`, `night`, `night_traffic`, `rear_lights`, `austria_lights`, `vehicle_lighting`, `alpine_fog` und `layers` bestanden.
- OpenGL-Sichtprüfung an der Kreuzung und den beiden Tunneln in den USA. Die Classic-Vergleichsbilder für Kanada und Österreich waren bytegleich zu 0.0.217.

Die Fensterzuordnung beruht auf Bildausschnitten und Farbwerten der lokalen Originaltexturen. Einzelne Glasflächen können abweichen. Keine vollständige Sichtprüfung aller Fassaden oder Prüfung unter Windows.
