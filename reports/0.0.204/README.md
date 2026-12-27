# 0.0.204 · Zwei Wagen am selben Rücksetzpunkt

Nach der Freigabe bleibt der Wagen einen Effektschritt am letzten Punkt der Rückkehrkurve. Erst dann setzt das Spiel ihn oben über die Straße und lässt ihn fallen. Bei den Gegnern prüft das Spiel die Belegung, sobald alle fallenden Wagen ihre aktuelle Höhe erreicht haben. Damit entscheidet der Startplatz des ersten Wagens nicht mehr darüber, ob der zweite einen Schritt länger wartet.

## Ablauf unter Windows

In der deutschen Windows-Fassung setzt die Explosion bei 0x42faa5 das Feld +0x350 auf 1. Wasser und Lawine tun dasselbe bei 0x431b19 und 0x4329d2. Solange dieses Feld gesetzt ist, überspringt die Physik bei 0x422680 die Bewegung. Innerhalb des 36-Hz-Schritts ruft das Spiel zuerst bei 0x4177b4 die Platzierung für vorgemerkte Wagen auf. Sie löscht die Markierung bei 0x43639c. Erst danach verarbeitet 0x4177d2 die Effekte und damit neue Freigaben.

Die lokale x86-Messung verwendet die beiden Unfallpositionen vom ersten Nebenweg in [Moosejaw Falls](../0.0.34/README.md). Sie führt die letzte Kurvenbewegung, die Markierung des ersten Wagens, die Abfragen in beiden Schleifen, die Fallrechnung und die Belegungsprüfung der Explosion aus. Für die Platzierung selbst wurden der bekannte Absetzpunkt und der Flugzustand vorgegeben. Auf einen Effektschritt kommen hier genau zwei Physikschritte.

| Schritte seit erster Freigabe | Höhe des ersten Wagens in Windows-Einheiten | Zweiter Wagen |
| ---: | ---: | --- |
| 1 | 57,0 | wartet |
| 18 | −62,0 | wartet |
| 19 | −76,2 | frei |

Der zweite Wagen prüft von einer Höhe von rund 51,25 aus. Der Abstand überschreitet erst im letzten Tabellenwert die Grenze von 120. [Der Godot-Test](../../game/tests/returns.gd) durchläuft die 72-Hz-Rennschleife mit beiden Startplatzreihenfolgen, jeweils normal und gespiegelt. Die Freigaben liegen 38 Physikschritte auseinander, also rund 0,528 Sekunden.

## Grenzen des Vergleichs

Der separate Test mit 120 Hz beginnt den zweiten Unfall 26 Schritte später. Die Freigaben liegen bei Schritt 267 und 330. Der Abstand wächst damit von [0,492](../0.0.203/README.md) auf 0,525 Sekunden. Die frühere Aufzeichnung nennt rund 0,54 Sekunden. Ihre genauen Bildzeitpunkte lagen für diese Prüfung nicht vor. Die isolierte Messung belegt den Ablauf bei gleichmäßigem Takt. Bei mehreren nachgeholten Windows-Schritten in einem Bild kann sich die Reihenfolge gegenüber Godot verschieben.

Die Minikarte und das Netzwerkformat bleiben unverändert. Originaldaten und vollständige Messreihen bleiben lokal.
