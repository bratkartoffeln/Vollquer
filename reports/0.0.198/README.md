# 0.0.198 · Verkehrskontakte in Classic

Die Prüfung der Wagenmitte berücksichtigt bei beweglichen Verkehrsobjekten vom Typ 300 das gesamte Modell. In Japan umfasst das auch die unmarkierten Dreiecke des Flugzeugs. Für die optionale Kantenprüfung in Eigen bleiben die bisherigen Kontaktflächen erhalten. Die Vulkansteine haben weiterhin ihre eigene Prüfung.

Godot speichert Weltpositionen mit einfacher Genauigkeit. Nach der Umrechnung in Karteneinheiten gleicht das Spiel Abweichungen unter 0,001 von einer ganzen Zahl aus. Danach schneidet es die Höhe in Richtung null ab und rundet die horizontalen Abstände ab. So bleibt eine Höhendifferenz von genau 190 Einheiten außerhalb des Trefferbereichs. Diese Toleranz ist eine Annäherung für Godot.

## Lokaler Vergleich

Die emulierten Windows-Routinen für die Bewegung (0x435650 und 0x435710) lieferten die Positionen. Für jedes vorausgewählte Objekt erhielt die Schleife bei 0x4287dd bis 0x428a8f das jeweilige MSH-Modell aus der PLC-Zuordnung. Sie prüft die Dreiecke ohne Auswahl nach Flächenkennung. Die horizontale Vorprüfung war auf 600 Einheiten gesetzt.

Geprüft wurden zwölf Objekte in Kanada, den USA, der Karibik und Japan. An den Schritten 1 und 319 lagen die Proben auf und neben Modellpunkten sowie in unterschiedlichen Höhen. Dazu kamen sechs Positionen vom Bahnübergang für je vier Objekte.

| Godot mit denselben Vorgaben | Abweichungen vorher | Abweichungen jetzt |
| --- | ---: | ---: |
| Normal, 16.340 Proben | 1.984 | 0 |
| Gespiegelt, dieselben 16.340 Proben | 1.984 | 0 |

Die gespiegelte Prüfung verwendet die gleichen Windows-Erwartungen mit umgekehrtem X in Godot. Acht Grenzfälle in Kanada und Japan laufen in beiden Richtungen in [traffic.gd](../../game/tests/traffic.gd). Originaldateien und Messreihen bleiben lokal.

## Offene Frage am Bahnübergang

Bei den sechs vorgegebenen Positionen ergaben sich schon vor der Änderung dieselben Treffer in den Schritten 365, 383 und 353. Der [frühere Rennvergleich](../0.0.52/README.md) meldete 365, 384 und 354. Der isolierte Test erfasst weder die Auswahl der nahen Objekte noch den Zeitpunkt der Fahrzeugbewegung im vollständigen Rennschritt. Die zeitliche Abweichung bei zwei Wagen bleibt offen.
