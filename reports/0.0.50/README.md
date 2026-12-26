# 0.0.50 · Gegner und Fahrzeugkontakte

Auf Moosejaw Falls veränderte sich schon in der ersten Sechstelsekunde das Gedränge im Startfeld, wenn die Gegner unterschiedlich oft pro Sekunde aktualisiert wurden. Nach acht Sekunden zählte der Test je nach Aufruftakt 34 bis 77 Stoßsignale. Jetzt sind es bei allen vier Varianten 34. Ein längerer Kontakt kann mehrere Signale auslösen.

## Ablauf im Original

Die hochgeladene deutsche Windows-Fassung sammelt ab `0x4225f0` die verstrichene Zeit. Ab `0x42354d` verbraucht jeder Durchgang eine halbe Einheit des 36-Hz-Takts. Die Bewegungsrechnung ab `0x40e560` verwendet 1/72 Sekunde. Die Schleife ab `0x42262f` bearbeitet die Fahrzeuge in der Reihenfolge ihrer Plätze im Speicher. Anschließend folgen ab `0x422940` die Kontakte zwischen Wagen.

Das [Gegnerfeld](../../game/tracks/field.gd) rechnet Bewegung und Kontakte in diesen festen Schritten. Die Fahrbefehle folgen weiterhin dem 36-Hz-Takt. Die Platzierung im Rennen hat keinen Einfluss auf die Reihenfolge der Bewegungsberechnung. Die [Kamera](../../game/tracks/classic_camera.gd) zeigt Zwischenpositionen an. Für die [Bodenprüfung](../../game/tracks/flight.gd) zählen die Radaufhängungen am Fahrzeug. Das verhindert, dass die verschobenen Radmodelle den nächsten Landezeitpunkt verändern.

## Vergleich in Godot

Fünf Gegner fahren mit derselben Startaufstellung und einem festen Zufallswert je Kurs. Alle zwölf Physikschritte erfasst der [Test](../../game/tests/rival_clock.gd) unter anderem Position, Orientierung, Geschwindigkeit, Drehung, Fortschritt, Fahrbahn, Sprungstatus, Turbostarts, Platzierung und Stoßzähler. Der Spieler ist ausgeblendet und die beweglichen Streckenereignisse laufen während dieses Vergleichs nicht.

| Aufrufe pro Sekunde | Stoßsignale in 0.0.49 | Stoßsignale in 0.0.50 |
|---|---:|---:|
| 30 | 51 | 34 |
| 72 | 34 | 34 |
| 120 | 43 | 34 |
| Wechselnde Abstände von 5 bis 61,7 ms | 77 | 34 |

Alle 48 Stichproben der ersten acht Sekunden stimmen mit dem 72-Hz-Lauf überein. Im längeren Vergleich bei 30, 72 und 120 Aufrufen pro Sekunde erreichten alle fünf Gegner auf allen sieben Kursen das Ziel. Die 2.742 Stichproben pro Durchgang stimmten jeweils vollständig überein. Pro Durchgang gab es insgesamt zehn Rücksetzungen.

Die Vergleichsläufe prüfen, ob der zeitliche Ablauf in Godot reproduzierbar ist. Abweichungen von den Fahrlinien im Original bleiben möglich. Der Spieler fährt weiterhin mit der 120-Hz-Physik des Projekts. Für Rennen mit Spielereingaben und beweglichen Hindernissen ist die Übereinstimmung bei anderen Aufruftakten offen.

## Nachspielen

Im lokalen Klassikprojekt mit Godot 4.8 ausführen.

```sh
godot --headless --script tests/rival_clock.gd
godot --headless --script tests/rival_clock.gd -- 0 1 2 3 4 5 6
```

Der kurze Test prüft zusätzlich die Zieldurchfahrt im Verfolgermodus und die Drehung eines fliegenden Spielerwagens zwischen zwei Schritten. Der Abzweigungstest umfasst alle sieben Kurse jeweils normal und gespiegelt. Die Originaldaten und die daraus erzeugten Projekte bleiben lokal.
