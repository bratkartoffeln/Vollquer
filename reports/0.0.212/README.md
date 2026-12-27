# 0.0.212 · Nachtlicht an Steigungen und bei Effekten

Die Änderungen gelten für Kanada im Eigenmodus bei Nacht. Das frühere Höhenband lag waagerecht vor dem Fahrzeug. Auf der Steigung neben den Gleisen verließ die Straße dieses Band schon nach wenigen Metern.

Die Lichtberechnung verwendet die beiden Scheinwerferhöhen am Fahrzeugmodell getrennt. Sie ermittelt ab der Fahrzeugfront alle vier Meter die Fahrbahnhöhe bis 20 Meter voraus. Zwischen den sechs Messpunkten verläuft der Lichtkegel mit der Straße. Die bisherige Reichweite von 19 Metern bleibt erhalten. Bei größeren Höhenunterschieden zwischen aufeinanderfolgenden Messpunkten hält die Projektion die zuletzt bestätigte Ebene. Traktor und Lok verwenden die Höhe ihres vorderen Lampenpaars.

Explosionen erzeugen einen kurzen hellen Blitz mit einer sich ausbreitenden Lichtfront. Der Lichtschein erreicht bis zu 17 Meter Radius und klingt innerhalb von 1,6 Sekunden orange aus. Ein Sturz ins Wasser löst keinen Feuerblitz aus. Goldene Nitrosterne und blaue Wiederbelebungssterne nutzen die Positionen und Zeiten der vorhandenen Animationen. Nahe Sterne derselben Farbe teilen sich eine Lichtquelle. Pro Ansicht sind bis zu 32 Sterngruppen und acht Explosionslichter möglich. Die Projektion berechnet keine zusätzlichen Schlagschatten.

## Prüfungen

- Alle neun Tests bestanden. Geprüft wurden `night_traffic`, `night`, `rear_lights`, `explosion`, `returns`, `nitro`, `traffic`, `minimap` und `competition`.

- Unter Linux mit Godot 4.8 wurden die Scheinwerferhöhen aller elf Rennwagen in Kanada normal und gespiegelt geprüft. Der Test umfasst auch den Verkehr, das Auslaufen der Lichter und gleichzeitige Sternarten.
- OpenGL-Vergleich mit Version 0.0.211 an drei Positionen mit dem Monstertruck, darunter die Steigung neben den Gleisen in Gegenrichtung. Die Lichtkegel bleiben am Anstieg durchgehend sichtbar. Zusätzlich wurden mehrere Phasen der Explosion und beide Sternarten aus erhöhter Perspektive geprüft.
- Beide Classic-Startbilder mit und ohne Polizeilicht waren bytegleich mit 0.0.211. Die Bilder und Originaldaten bleiben lokal. Windows wurde nicht getestet.
