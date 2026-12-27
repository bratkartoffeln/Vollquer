# 0.0.163 · Radaufstand in Senken

## Warum die Reifen verschwanden

Auf der kanadischen Strecke wechselt die Straße bei rund 114 Metern abrupt in einen steileren Anstieg. Unter dem Schulbus liegt die Straßenmitte in diesem Moment tiefer als die Straße an den beiden Achsen. Bisher richtete die Darstellung den Wagen an der Mitte und einer gemittelten Neigung aus. Im Seitenbild verschwand dadurch ein Teil der hinteren Felge im Boden. Beim Lkw lag die hinterste Radmitte stellenweise unter der Straße.

Die [Fahrzeugdaten](../../game/tracks/fleet.gd) liefern jetzt die Lage der sichtbaren Laufflächen. Bei Smoke stammen die Positionen beider Hinterachsen aus denselben getrennten Reifenteilen wie das Modell. Die [Ausrichtung](../../game/tracks/classic_camera.gd) prüft unter jedem Rad die passende Fahrbahnebene. Sie hebt und neigt die Baugruppe nur so weit, wie es zum Ausgleich der Senke nötig ist. Die Karosserie federt weiterhin verzögert nach. An Schanzen läuft die Korrektur aus. Eine andere Fahrbahnebene und weit entfernte Flächen sollen den Wagen nicht anheben.

Der Abstand aus der Federung bleibt bei einem kurzen Sprung erhalten. Die Begrenzung der zusätzlichen Neigung und das Ausblenden vor dem freien Flug sind Entscheidungen für die Godot-Darstellung. Die physikalische Bodenabfrage, die Stoßberechnung und der Zeitpunkt des Absprungs sind unverändert.

## Vergleich der lokalen Versionen

Zwei Fahrversuche über die ersten 500 Meter in Kanada umfassen alle elf Modelle. Für jeden Reifen wurde die Unterkante seiner sichtbaren Geometrie in der Radmitte mit einem unabhängigen senkrechten Strahl auf die Straße verglichen. Der Lkw hat sechs Messpunkte. Die Werte beziehen sich auf den Maßstab der Darstellung.

| Prüfung | 0.0.162 | 0.0.163 |
| --- | ---: | ---: |
| Größte Eindringtiefe beim Bus im ersten Versuch | 32,26 cm | 0,16 cm |
| Größte Eindringtiefe beim Lkw im ersten Versuch | 51,38 cm | 0,06 cm |
| Größte Eindringtiefe aller Wagen im ersten Versuch | 51,38 cm | 1,65 cm |
| Schritte mit einem Reifen mehr als 5 cm im Boden von 15.542 überprüften Schritten | 250 | 0 |
| Gleiche Prüfung nach der regulären Physikaktualisierung in einem zweiten Lauf mit 16.671 Schritten | 255 | 0 |

Im ersten Versuch wurde die Darstellung am Messpunkt direkt aktualisiert. Der zweite las sie nach dem regulären Fahrzeugschritt aus. Die Aufzeichnung umfasst die Schritte außerhalb des freien Flugs. In beiden Versuchen stimmten Position, Drehung und Federhöhe der beiden Versionen bei gleicher Eingabe überein. Bei 2.020 beziehungsweise 1.985 Schritten lag der Federabstand über der Toleranz für den Reifenton. In der neuen Fassung waren die gemessenen Laufflächen dabei jedes Mal mindestens 4,5 cm über der sichtbaren Fahrbahn.

Die [Fahrzeugprüfung](../../game/tests/fleet.gd) enthält vier feste Vergleichspositionen für Schulbus, Smoke und Vegas. Der [Kameratest](../../game/tests/camera.gd) prüft die Schanzenkante der kanadischen Kreuzung mit den Radpositionen des Vegas auch in der gespiegelten Variante. Ein zusätzlicher geometrischer Durchlauf hat den Bus an 79.458 gültigen Positionen entlang der sieben Hauptstrecken geprüft. Das ist keine dynamische Fahrt auf allen Nebenwegen. Die Messung an der Radmitte erfasst auch nicht jede Ecke der polygonalen Reifen.

Die Seitenansichten aus Godot liegen lokal in `build/Klassik-Godot-163-Pruefung`. Die Bilder vergleichen die beiden Godot-Versionen bei identischer Kameraposition. Für die Flugphysik gelten weiterhin die [Vergleiche mit der Windows-Fassung](../0.0.161/README.md).

## Prüfungen

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. Kamera, Fahrzeugmodelle und Plattfahren wurden auch im bearbeitbaren Projekt geprüft. Das lokale Archiv stimmt in allen 927 Dateien mit dem Versionsordner überein. Die sieben Minikarten und elf Fahrzeugprofile wurden mit den lokalen Daten verglichen. Spieldaten, Bilder und Pakete bleiben lokal.
