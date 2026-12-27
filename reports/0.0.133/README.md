# 0.0.133 · Anfahrt zur Sprungschanze

## Übergang von der Straße zur Rampe

In Kanada beginnt die Steigung vor der Sprungschanze über die querende Straße. Beim Wechsel zur Rampe starteten die Gegner die Berechnung der Neigung bei null. Die begrenzte Winkeländerung pro Schritt verhinderte, dass die Karosserie der Steigung sofort folgen konnte. Außerdem stand der Wagen bereits auf der Höhe, die erst zum nächsten Schritt gehörte.

Die [Gegner](../../game/tracks/rival_flight.gd) übernehmen die Längs- und Querneigung aus der aktuellen Fahrbahnabfrage. Für die erste Messung auf der Rampe gelten Richtung und Kontur vom Beginn der Bewegung. Die [nächste Bodenabfrage](../../game/tracks/flight.gd) bereitet den folgenden Schritt vor. Bis dahin verwendet die Karosserie die Höhe und Winkel der gerade zurückgelegten Strecke. Beim Absprung übernimmt die Flugbahn die bereits berechnete Abhebehöhe.

## Kanadische Kreuzung

Der [Fahrtest](../../game/tests/rival_jumps.gd) startet drei Gegner mit den aufgezeichneten Positionen, Neigungen, Geschwindigkeiten und Lenkwinkeln. Der Anfangswert der Antriebskraft ist geschätzt. Die Tabelle zeigt die Abweichung zur Windows-Fassung nach zwei Bewegungsschritten von je 1/72 Sekunde.

| Startplatz | Höhenfehler vorher | Höhenfehler jetzt | Räumlicher Abstand jetzt |
|---|---:|---:|---:|
| 1 | 9,77 cm | unter 0,1 mm | unter 0,1 mm |
| 3 | 9,45 cm | unter 0,1 mm | 0,83 mm |
| 4 | 9,92 cm | unter 0,1 mm | unter 0,1 mm |

Beim dritten Wagen ist die Kontur links und rechts symmetrisch. Der Test spiegelt diesen Fall zusätzlich. Für die gespiegelte Variante dient die gespiegelte Messfahrt als Vergleich.

Der erste Wagen fährt mit gleichbleibender geschätzter Antriebskraft weiter. Nach Schritt zwölf geht die Lenkung wie in der Aufzeichnung in die Mittelstellung. Der Wagen hebt in Schritt 15 ab. Am ersten aufgezeichneten Flugpunkt in Schritt 17 sinkt der räumliche Abstand von rund 1,97 cm auf 0,98 cm. Die Höhe weicht dort um weniger als 0,1 mm ab. Diese Werte gelten für den beschriebenen Anlauf.

## Abgrenzung der Messfehler

Für den Vergleich der [1.759 kurzen Fahrten](../0.0.132/README.md) wurden beide Versionen mit der jeweils aufgezeichneten Anfangsneigung und dem vorherigen Fahrbahnbelag gestartet. Die Rampenänderung wirkt sich auf 38 Fahrten an den beiden Schanzen aus. Die mittlere absolute Höhenabweichung dieser Fahrten sinkt von 12,30 mm auf 0,01 mm. Bei anderen Fahrten bleiben Höhenabweichungen bis rund 52 cm. Für diese kurzen Versuche fehlt unter anderem der vollständige Verlauf der Federung.

Bei 415 Fahrten mit messbarem Seitenschlupf wurde zusätzlich die Antriebskraft vor dem Start des Versuchs neu geschätzt. Dazu wurden die seitliche Geschwindigkeit, die Drehung im vorigen Schritt und der verfügbare Reifengrip berücksichtigt. Bei unverändertem Spielcode sinkt die mittlere Abweichung des Geschwindigkeitsvektors von 0,422 auf 0,044 m/s. In 374 Fällen verbessert sich die Übereinstimmung. In Abschnitt 72 sinkt der größte bisherige Einzelwert von 2,22 auf 0,05 m/s. Ein direkter Messwert für die Motorkraft fehlt. Diese Schätzung betrifft nur die Auswertung.

## Prüfung

27 Godot-Testreihen und 89 Python-Tests bestanden. Die Rundenprüfung umfasst alle sieben Strecken normal und gespiegelt. Die 88 Sprungversuche prüfen elf Rampen in beiden Richtungen mit zwei Geschwindigkeiten und zwei Zeitschritten. Alle 914 Einträge des lokalen Archivs und die sieben Minikarten wurden verglichen. Originaldateien, vollständige Aufzeichnungen und Testversionen bleiben lokal.
