# 0.0.154 · Fahrbahnbegrenzungen, Radaufstand und Landung

## Beim Fahren prüfen

In der Debugversion unter **Spieloptionen → DEBUG** mit ← oder → auf **AN** stellen. Die fünfte Zeile unter „Runden“ verwendet die vorhandenen Menüflächen und Schriftzeichen. Der Schalter ist anfangs aus und wird im jeweiligen Profil gespeichert. In Release-Builds entfällt die Zeile. Dort erzeugt auch ein gespeicherter Wert „AN“ kein Anzeigemesh.

| Farbe | Bedeutung |
| --- | --- |
| Türkis | Importierte Kollisionskanten |
| Pink | Aus Fahrbahnrand und Oberflächenraster ergänzte Kanten |
| Gelb | Besondere Fanglinien an der Sprungkreuzung der Karibik |

Die Anzeige zeichnet die Segmente aus dem Kollisionsindex mit der Höhenprojektion der Strecke. Die Bandhöhe dient der Lesbarkeit. Bei einem Sprung entscheidet die gewählte Fahrbahnebene über den Kontakt. Offene Klippen, Abzweigungen und Schanzen können absichtlich ohne Linie bleiben. Bewegliche Hindernisse gehören nicht zu dieser Anzeige.

## Befund am Streckenrand

Am roten Stahlträger in Brasilien erstreckt sich eine Wandfläche mit Kennung 80 über zwei kürzere Straßenkanten je Seite. Ein Abgleich identischer Endpunktpaare übersah diese Stücke. Am Eingang der Holzbrücke zählten zwei Dreiecke mit wiederholtem Eckpunkt irrtümlich als zweite angrenzende Straße. Beim Tor liegen die Wandpunkte seitlich versetzt. Die betreffenden Abschnitte sind 41/42, 210 und 109.

Beim Laden prüft das Spiel die freien Enden vorhandener Begrenzungen. Es akzeptiert nur einseitige Straßenränder mit Fahrbahn innen und mindestens drei von fünf passenden Außenproben mit Kennung 80 oder 90. Eine erkannte Fortsetzung der Fahrbahn oder eine Absturzkante außen verhindert die Ergänzung. Das ist eine aus den Daten abgeleitete Regel. Sie kann Lücken ohne benachbarte Begrenzung übersehen.

| Kurs | Zusätzliche Segmente je Fahrtrichtung |
| --- | ---: |
| Kanada | 0 |
| USA | 0 |
| Karibik | 2 |
| Brasilien | 8 |
| Österreich | 0 |
| Island | 3 |
| Japan | 3 |

Beim Anflug auf die Landestelle wird nach der Auswahl der Fahrbahnebene zusätzlich der tatsächliche Fahrzeugumriss geprüft, falls die vorausberechnete Probe keinen Treffer liefert. Der Rücksprung läuft auch dann weiter, wenn die Radstrahlen vorzeitig die Fahrbahn verlieren.

## Messungen

- 192 seitliche Anfahrten auf die 16 ergänzten Stücke mit dem Bus, je drei Ansatzpunkte bei 10 und 55 m/s, normal und gespiegelt. Alle wurden abgefangen. Bei fünf aufgezeichneten direkten Bandentreffern betrug die größte Geschwindigkeitsabweichung 0,000049 m/s.
- 132 seitliche Kontaktprüfungen in elf Landezonen, beidseitig in 0,2, 3 und 6 m Höhe, jeweils normal und gespiegelt. Dies sind einzelne Messpunkte. Sie decken nicht jede mögliche Flugbahn ab.
- Die Referenzfahrt im Regenwald ergab in Windows zwei Rücksprünge von 0,723 und 0,256 m. Godot erreichte rund 0,723 und 0,254 bis 0,256 m. Die Rückprallstärke blieb erhalten. Ein dauerndes Feststecken ließ sich in den 42 ergänzenden Busfahrten nicht sicher nachstellen.
- Die sichtbaren Räder verwenden die individuelle Unterkante des jeweiligen Modells. Die Darstellung korrigiert die Neigung nahe am Boden, ohne die Kollisionsmaße zu verschieben. 1.232 Radmessungen an sieben Stellen der Landezone mit zwei Neigungen für Spieler und Gegner ergaben höchstens 1,97 cm Eindringen, beim Schulbus 1,70 cm. Auf den Dreiecksübergängen blieb ein Abstand nach oben von bis zu 6,70 cm.
- Die 36-Hz-Kamera berücksichtigt beim Zeichnen den Interpolationszeitpunkt des Wagens. Der Test einer gleichmäßigen Kurve umfasst 60, 75, 90, 120, 144, 165 und 240 Bilder/s. Die Rotation interpolierter Gegner wird vor der Ausrichtung normalisiert. Ein separater Grafiklauf über 560 Bilder mit Gegnern und Umschaltung der Linien lief ohne Godot-Fehler.

## Prüfung und Paket

89 Python-Tests und 18 Godot-Prüfungen bestanden. Geprüft wurden Optionen, Klassikmenü, Kamera, Fahrzeugmodelle, Reifen, Stauchung, Banden, Sprünge, Anfahrten, Kuppen, übereinanderliegende Fahrbahnen, Gegnerflüge, Gegnerbewegung und Steuerung, Fahrzeugkontakte, Impulse, Zielkameras und Minikarten. Der Release-Zweig des Menüs wurde in einer isolierten Kopie mit deaktivierter Debugabfrage simuliert. Ein Release-Export lag nicht vor.

Die lokale ZIP enthält 927 geprüfte Einträge. Originaldaten, Paket und Prüfbilder bleiben außerhalb von Git.
