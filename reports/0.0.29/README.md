# 0.0.29 · Lenkung und Reifenhaftung

## Erste Rechtskurve in Kanada

Für die Referenz lief die hochgeladene deutsche Windows-Fassung in einer getrennten Wine-Kopie. Im Zeitrennen der Klasse 2 beschleunigten Schulbus und Monster ohne Turbo. Nach etwa 65 Metern folgten bei Vollgas rund 0,60 Sekunden Rechtslenken. Die Messzeit läuft ab Tastendruck. Der [Godot-Fahrtest](../../game/tests/driving.gd) benutzt denselben Ablauf und hält die Lenkung 72 Physikschritte. Die Messpunkte beschreiben die Position in der Ebene relativ zum jeweiligen Startplatz, die Drehung seit dem Start und die Geschwindigkeit entlang der Fahrzeugachse. Der Tacho berücksichtigt so beim Rutschen den Unterschied zwischen Fahrt- und Blickrichtung.

| Wagen | Zeit | Drehung Windows | Drehung Godot | km/h Windows | km/h Godot | Abstand der Positionen |
|---|---:|---:|---:|---:|---:|---:|
| Schulbus | 0,4 s | 30,9° | 31,3° | 168 | 167 | 0,15 m |
| Schulbus | 0,6 s | 57,2° | 56,7° | 153 | 153 | 0,22 m |
| Schulbus | 1,2 s | 70,0° | 71,5° | 168 | 168 | 0,52 m |
| Monster | 0,4 s | 39,6° | 38,3° | 165 | 165 | 0,58 m |
| Monster | 0,6 s | 72,7° | 70,6° | 128 | 129 | 0,53 m |
| Monster | 1,2 s | 93,7° | 92,4° | 166 | 170 | 1,41 m |

Das Zeitraster der Referenz, der Einlenkpunkt und die genaue Tastendauer unterscheiden sich leicht. Die Werte stammen aus je einem Vergleichslauf und dienten zur Prüfung der Umsetzung. Sie beschreiben keine allgemeine Fehlerschranke für andere Kurven oder Fahrzeuge.

Bei einem weiteren Versuch mit Banana drehte der Wagen nach dem Loslassen deutlich weiter und berührte die Außenbegrenzung. Auch in Godot fuhren Banana und Vegas beim bisherigen späten Einlenken an die Bande. Im separaten Fahrtest aller elf Wagen beginnt das Lenken in der freien Fahrt jetzt 47 m nach dem Start. Der Testfahrer lässt bei schnell drehenden Wagen früher los. Damit passierten alle elf die Kurve ohne Bandenkontakt. Diese Eingaben sind auf den Test beschränkt.

## Umsetzung

- Der [Importer](../../tools/import_physics.py) übernimmt aus den Tabellen ab `0x4923b0`, `0x492410` und `0x492470` je Fahrzeug eine Geschwindigkeitsschwelle, die Breite des Übergangs und die Verzögerung der Lenkung. Die Werte stehen lokal in `steering.vqa` und nach der Konvertierung in den [Wagenszenen](../../game/classic/README.md).
- Aus den Längsabständen der ersten und dritten Radgruppe zum Karosseriemittelpunkt berechnet [Fleet](../../game/tracks/fleet.gd) die beiden Hebelarme. Die Faktoren 1,5 und 2 sowie die Längeneinheit 0,04596 stammen aus der Initialisierung bei `0x41e0a8`. Zusammen ergeben die Hebelarme für den Schulbus 7,308 m, für Monster 4,642 m.
- Die [Lenkung](../../game/tracks/handling.gd) folgt der Routine ab `0x444cb0`. Unterhalb der Geschwindigkeitsschwelle nimmt der Einschlag zu. Die Rückstellung verwendet die halbe Verzögerung. Die sichtbaren Räder folgen einer eigenen Glättung. Wie beim Antrieb werden 36 Befehle je Sekunde verarbeitet.
- Der [Fahrzeugkörper](../../game/drive/kiesel.gd) verwendet die Gleichungen ab `0x40e560`. Aus Lenkwinkel, Hebelarmen und Längsgeschwindigkeit ergibt sich die gewünschte Drehgeschwindigkeit. Zugkraft und seitliche Haftung folgen dem mittleren Radbelag und dem Modellwert. Der Klassenfaktor wirkt auf die seitliche Haftung. Überschüssige Quergeschwindigkeit bleibt erhalten. Bei blockierten Rädern bestimmen die Rutschrichtung und die verfügbare Haftung das Nachdrehen. Beim Abheben endet die Neigungskorrektur des Fahrwerks, damit sie den Wagen nicht in der Luft weiterdreht.
- Das Verhältnis von 21,76 Karteneinheiten je Meter und 0,045 Godot-Einheiten je Karteneinheit gilt jetzt auch am Boden und beim Übergang zwischen Fahrbahn und Flug. Beim Ausrollen verwendet die Umsetzung die geschwindigkeitsabhängige Kraft ab `0x442b45`. Bei Banana sank das Tempo von 153 km/h nach 0,5 bzw. 0,8 Sekunden auf 102 und 77 km/h unter Windows sowie 99 und 76 km/h in Godot.

## Sprünge und offene Punkte

Beim bisherigen Test mit 43 m/s Anfangstempo acht Meter vor der Rampe und **ohne Gas** verfehlten 22 von 242 Anfahrten das bisherige Testziel. Das betrifft Coop, Bug und Ignition auf der zweiten Karibikrampe, der ersten Österreichrampe und der zweiten Islandrampe sowie Banana und Enforcer auf der zweiten Islandrampe, jeweils normal und gespiegelt. Auf der Karibikrampe fiel das Tempo von Coop bis zum Absprung auf rund 34 m/s. Die Landungen dieser 22 Fälle sind noch nicht mit Windows abgeglichen.

Im [Sprungtest](../../game/tests/jumps.gd) mit **Gas bis zum Absprung** erreichten alle 242 Anfahrten die Gegenseite und hatten nach 40 Schritten Radkontakt. Ein eigener Versuch prüft auf der Karibikrampe, dass Coop bei gleicher Ausgangsgeschwindigkeit ohne Gas ins Wasser fällt und genau einmal zurückgesetzt wird. Die bisherigen Versuche mit verschiedenen Geschwindigkeiten und Anfahrwinkeln am Wasserfall bleiben erhalten.

Die Integration mit 120 statt 72 Schritten pro Sekunde, Steigungen, die Radabfrage, der Übergang zu Jolt-Kollisionen und die zusätzliche Handbremse bleiben Näherungen. Die Gegner fahren weiterhin auf einer seitlich versetzten Rennlinie.

## Weitere Prüfungen

54 Python-Tests. Godot 4.8 prüfte Fahrzeuge, Bremsen, Turbo, Kontakte, Rennablauf, sieben Strecken, Abzweigungen, Hindernisse, Rücksetzungen, Kuppen, Flugbahnen und Brücken. Der Schulbus beendete die kanadische Testrunde ohne Explosion und landete nach beiden Sprüngen. Die Sprungserie bestand mit Gas auch im neu konvertierten Projekt. Der gerenderte Rennlauf zeigte Minimap, Tacho und Richtungsanzeige. Die ZIP-Integritätsprüfung bestand. Originaldaten, Messdateien und konvertierte Projekte bleiben lokal.
