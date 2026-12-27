# 0.0.140 · Landung nach einem seitlichen Treffer

## Vom Flug zur Fahrbahn

Die [Flugberechnung](../../game/tracks/drive.gd) bewegte den Spielerwagen bis zum Aufsetzpunkt. Danach bewegte ihn Jolt im selben Physikschritt noch einmal über die volle Dauer. Bei einem schrägen Treffer drehte sich auch die Fahrzeugnase zu weit.

Jetzt übernimmt die [Bodenphysik](../../game/drive/kiesel.gd) nur den verbleibenden Bruchteil des Schritts. Sie berechnet den Weg mit der wieder verfügbaren Reifenhaftung und übernimmt das erreichte Tempo für den nächsten Schritt. Die Leitplanke wird für den Flug und den anschließenden Bodenabschnitt getrennt geprüft. Bei einem zusätzlichen physischen Kontakt behält Jolt die Kollisionsreaktion.

Die Windows-Fassung setzt die Fahrzeughöhe bei `0x423ae8` auf die mittlere Fahrbahnhöhe plus fünf Höheneinheiten. Bei `0x423b1c` beginnt die Berechnung des Rückpralls. Liegen alle vier Abtastpunkte auf derselben befahrbaren Ebene wie die physische Straße, setzt die [Federung](../../game/tracks/flight.gd) den Wagen senkrecht über dem Mittelwert ab. Bei einer weichen Landung bleiben die halbierte Fallrate und die Größe des Messbereichs für den nächsten Bodenschritt erhalten. Spieler und Gegner übernehmen bei gewöhnlichen Landungen die Längs- und Querneigung aus dem Flug. Ein Salto behält seine eigene Ausrichtung.

## Schulbus in Moosejaw Falls

Der [Fahrtest](../../game/tests/crests.gd) beginnt nach dem ersten Abprall aus [0.0.139](../0.0.139/README.md). Der Bus hebt über der Kuppe ab und erhält den seitlichen Stoß vom Enforcer. Die Berechnung läuft anschließend mit dem daraus resultierenden Impuls weiter. Die Tabelle zeigt den räumlichen Abstand zur Windows-Aufzeichnung.

| Messpunkt | 0.0.139 bei 72 Hz | 0.0.140 bei 72 Hz | 0.0.139 bei 120 Hz | 0.0.140 bei 120 Hz |
|---|---:|---:|---:|---:|
| Aufsetzen | 142,81 mm | 0,33 mm | 90,52 mm | 16,09 mm |
| Sechs Bewegungsschritte später | 142,83 mm | 0,27 mm | 97,68 mm | 18,97 mm |

Die Zwischenposition des Enforcers und die Eingaben bleiben geschätzt. Nach dem Treffer ist die Motorleistung für den Versuch so gewählt, dass der Bus wie in der Aufzeichnung an der Haftgrenze beschleunigt. Der Test rekonstruiert keine vollständige Gegnerfahrt.

Eine zweite Versuchsreihe beginnt beim ersten aufgezeichneten Zustand nach der Kollision. Der Bus setzt zwölf Bewegungsschritte später auf. Bei 120 Hz wurden alle drei zeitlichen Lagen des Aufsetzens innerhalb eines Godot-Schritts geprüft. Sechs Bewegungsschritte nach der Landung betrug die größte Abweichung 1,04 mm.

Bei 16 frei gewählten Nitrostartpunkten je Richtung erreichte der Bus die 235-Meter-Marke ohne Explosion. Außerhalb berechneter Flüge fehlte höchstens einen Physikschritt lang ausreichender Radkontakt. Beim Nitrostart nach 106 Metern trifft er die Bande jetzt in der Luft, bei 101 Metern auf der Straße. Der Test prüft weiterhin beide Fälle. Für diese Startpunkte gibt es keine entsprechende Windows-Aufzeichnung.

## Gefälle in Lost Ruins

Die Windows-Aufzeichnung zeigt den Coop erstmals einen Bewegungsschritt nach dem ersten Aufsetzen. Die Fallrate ist bereits von −4,01112 auf −3,81112 gestiegen. Die Unterseite liegt bei −6,99679 m, der vorherige Fahrbahnmittelwert bei −7,07682 m. Der [Vergleich](../../game/tests/approach.gd) ermittelt die entsprechende Position zwischen zwei Godot-Schritten. Der zweite Kontakt ist in der Aufzeichnung direkt enthalten.

| Messung | Windows | Godot ab Absprung | Godot mit Anfahrt |
|---|---:|---:|---:|
| Anstieg ab erster Aufnahme nach Kontakt | 0,723 m | 0,723 m | 0,723 m |
| Horizontaler Fehler beim zweiten Kontakt | – | 0,027 m | 0,099 m |
| Anstieg beim zweiten Rückprall | 0,256 m | 0,256 m | 0,254 m |
| Horizontaler Fehler zwölf Schritte nach zweitem Kontakt | – | 0,062 m | 0,213 m |

## Prüfungen und Grenzen

Die 25 Anfahrten auf sieben Strecken erreichten die erwartete Landung oder Absturzursache. Der größte horizontale Unterschied zum aufgezeichneten Aufprall lag bei 1,18 m, bei den abgeleiteten gespiegelten Gegenproben bei 1,53 m. Die Vergleichsfahrten ab dem Absprung ergaben höchstens 0,65 m und gespiegelt 0,69 m. Die Anfahrt und der Übergang zum Rückprall bleiben damit messbare Fehlerquellen.

34 Godot-Testreihen und 89 Python-Tests bestanden. Bei einem parallelen Aufpralltest meldete Jolt kurzzeitig zu viele gleichzeitige Aufgaben. Die Wiederholung verlief ohne Warnung. Auf Island blieben die Salti an den fünf aktiven Geysiren und die Explosionen beim Kontakt mit den beiden aufsteigenden Vulkankugeln in beiden Richtungen erhalten. Alle sieben Minikarten und alle 914 Archiveinträge wurden geprüft. Originaldaten, Aufzeichnungen und spielbare Projekte bleiben lokal.
