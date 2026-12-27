# 0.0.111 · Steigungen und Landungen am Gegenhang

## Fahrweg in Kanada

Die Windows-Fassung berechnet bei `0x40e98c` bis `0x40e9ed` nach der Drehung des Fahrzeugs den waagerechten Weg für beide Achsen der Karte. Die [Berechnung an den Schanzen](../0.0.105/README.md) gilt auch auf gewöhnlichen Steigungen. Der Antrieb behält seine Geschwindigkeit für den nächsten Schritt.

Für den Vergleich dienten sechs [Schulbusfahrten](../0.0.96/README.md) auf der Stufe Anfänger. Auf der Straße vor dem Wasserfall lagen 290 Messpunkte mit Bodenkontakt. Aus Richtung, Längs- und Querneigung sowie der Motorgeschwindigkeit ließ sich der gespeicherte Weg pro Schritt jeweils mit weniger als einem Mikrometer Abweichung nachrechnen. Ohne die Neigung betrug die größte Abweichung in einem Schritt 1,51 cm. Das prüft die Formel mit gemessenen Eingabewerten.

Der [Fahrtest in Godot](../../game/tests/crests.gd) beginnt dagegen nur am ersten Messpunkt des kurzen Vergleichsabschnitts. Der anfängliche Lenkwinkel ist aus der Drehgeschwindigkeit geschätzt. Danach fährt der Bus mit Gas ohne weiteren Lenkeingriff. Die Tabelle zeigt den waagerechten Abstand zur Windows-Fahrt.

| Zeit nach Beginn | 0.0.110 | 0.0.111 |
| --- | ---: | ---: |
| 1/12 s | 8,48 cm | 0,23 cm |
| 1/6 s | 16,33 cm | 1,46 cm |

Beim Übergang von den 120 Physikschritten pro Sekunde zu den 72 Bodenmessungen interpoliert Godot Position, Richtung und Geschwindigkeit. Beim Gaswegnehmen zählt der bisherige Antrieb anteilig bis zum nächsten Motorschritt bei 36 Hz. Über längere Anfahrten bleiben Abweichungen. Bei der schnellsten der sechs Busfahrten lag der Absprungpunkt mit Nitro rund 90 cm vom Messpunkt entfernt, zuvor rund 84 cm. Die sechs Sprünge endeten wie in der Referenz mit zwei Fehlsprüngen und vier Landungen.

## Gegenhang in Brasilien

Bei einer KI-Fahrt stieg nach einer Kuppe die Straße schneller an als der Wagen. Im 15. Flugschritt lag der Unterboden bereits rund vier Zentimeter unter der gemittelten Fahrbahn. Bis zum Sinkflug verließ die Straße den Suchbereich der Räder. Der Wagen fiel durch die Strecke.

Die Windows-Routine bei `0x423ac2` vergleicht die neue Höhe mit der Fahrbahn samt Bodenabstand. In Godot können [Spieler und Gegner](../../game/tests/rival_jumps.gd) nach einer natürlichen Kuppe jetzt schon im Steigflug landen. Dazu müssen alle vier Messpunkte auf gewöhnlicher Fahrbahn liegen, der Höhenunterschied innerhalb der Stufenhöhe bleiben und die Räder auf beiden Seiten Halt finden. Offene Kanten, Brücken, Salti und die ausgewiesenen Sprungschanzen sind von dieser Zusatzprüfung ausgenommen.

Normal und gespiegelt landeten beide Fahrzeuge im 15. Flugschritt. Die Aufsetzpunkte lagen weniger als 0,05 mm auseinander. Diese Fahrt stammt aus Godot und vergleicht die beiden Fahrersteuerungen miteinander.

## Prüfungen

- Im [Rundentest](../../game/tests/rival_clock.gd) erreichten alle fünf Gegner auf allen sieben Strecken bei 30, 72 und 120 Hz das Ziel. Der Vergleich lief ohne Spieler und Hindernisse. In Brasilien gab es keine Rücksetzung mehr. In der Karibik verfehlte ein Wagen bei jeder Taktung dieselbe Landung.
- Der [Rampentest](../../game/tests/jumps.gd) umfasste elf Wagen, elf Schanzen und beide Richtungen. Bei 50 m/s im hohen Gang mit Gas gelangen alle 242 geraden Sprünge. Bei 43 m/s mit Gas in zwei Gängen waren 45 von 484 Versuchen zu kurz, beim Ausrollen 146 von 242. Die Versuche beginnen acht Meter vor der Kante und bestimmen keine allgemeine Mindestgeschwindigkeit.
- Auf Island prüften [Streckenphysik](../../game/tests/hazards.gd) und [Streckenereignisse](../../game/tests/traffic.gd) erneut die getrennten Folgen. Ein aktiver Geysir löst einen Salto mit Landung aus. Ein Treffer durch eine der beiden Vulkankugeln im Sprung löst eine Explosion mit Rücksetzung aus.
- 89 Python-Tests bestanden. Alle 914 Einträge des lokalen Archivs wurden mit dem Projekt verglichen. Die sieben Minikarten blieben unverändert. Spieldaten und Messfahrten bleiben lokal.
