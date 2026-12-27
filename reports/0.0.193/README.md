# Gold Rush – Rauch und Trümmer während des Starts

Die deutsche Windows-Version verarbeitet bei 36 Hz zuerst die vorhandenen Trümmer in aufsteigender Slotreihenfolge (0x43410e). Danach folgen die beiden Auspuffquellen vom Typ 351 (0x434224) und der Wirbelsturm vom Typ 302 (0x434232). Bei abgeschaltetem Rauch überspringt das Original schon den Zähler und den Zufallsaufruf für Typ 351 und 304 (0x42ac56 und 0x42aeaa). Der Wirbelsturm wirft weiterhin Trümmer aus. Durch die ausgelassenen Zufallsaufrufe ändern sich Zeit und Ort der Würfe.

Godot verarbeitet diese Effekte jetzt auch während der Startampel. Eine neue Scherbe bewegt sich erstmals im folgenden Schritt. Die Quellen verwenden die Position zum jeweiligen Effektschritt, auch wenn der erste Physikaufruf mehrere Schritte nachholt.

## Lokaler Vergleich mit Blei_win.exe

Je Durchlauf wurden die drei beweglichen Quellen über 1.201 Schritte mit Startwert 1988 verfolgt. Der lokale Vergleich führt die Windows-Routinen für Auspuff und Sturm mit den von Godot gelieferten Kartenpositionen aus. Er bildet die Lebenszeit der Trümmer nach und führt die Zufallsaufrufe für Dreiecke und Rauch aus.

| Rauch | Auspuffwolken im Original | Sturmwolken im Original | Trümmer | Abweichende Zufallszustände vorher | Nachher |
|---|---:|---:|---:|---:|---:|
| An | 614 | 600 | 122 | 1.191 | 0 |
| Aus | 0 | 600 | 120 | 1.201 | 0 |

Auch die Anzahl lebender Trümmer stimmte in jedem Schritt überein, ebenso die Entstehungsorte aller 242 Trümmer in ganzzahligen Kartenkoordinaten. Der Vergleich nimmt erfolgreiche Erzeugung an. Er prüft weder die vorgegebenen Quellpositionen unabhängig noch die Sichtweite, die Belegung durch andere Effekte oder ein vollständiges Rennen mit Gegnern.

[traffic.gd](../../game/tests/traffic.gd) prüft Zwischenstände bei 36 und 120 Hz, die erste Wurfposition und die Startfreigabe nach 0 und 3 Sekunden Ladezeit. Originaldateien und Messreihen bleiben lokal.
