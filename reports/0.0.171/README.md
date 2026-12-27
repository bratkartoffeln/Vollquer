# 0.0.171 · Nachfedern nach der Landung

## Messung mit Coop

Die Windows-Fassung führt die Neigung der Karosserie pro Aktualisierung um ein Viertel an die Radneigung heran (0x43531e und 0x435368). Beim Zeichnen nutzt sie die verzögerten Winkel für die Karosserie (0x43d65f und 0x43d6b1) und die aktuellen Winkel für die Räder (0x43da24 und 0x43da70). Bei 33,280 Sekunden in der ersten [Coop-Fahrt in Lost Ruins](../0.0.169/README.md) waren die Räder schon wieder auf 5,24° Längsneigung, der Aufbau stand noch bei 17,04°.

Die [Simulation](../../game/tracks/handling.gd) in Godot enthielt dieses Nachfedern bereits. Die Darstellung begrenzte den Unterschied für alle Fahrzeuge auf insgesamt 0,1 Radiant oder 5,73°. Wenn sich die Räder an einer Kante schnell drehten, zog diese Grenze die Karosserie mit.

Aus den beiden Windows-Aufzeichnungen gingen 40 Zustände rund um die Landungen in den Vergleich ein. Bei identischer Rennzeit zählt jeweils die letzte Messung. Die Darstellung in Godot erhielt Position, Richtung, Radwinkel, die aus der mittleren Fahrbahnhöhe geschätzte Bodenfreiheit und die aufgezeichneten Karosseriewinkel. Die Abweichung ist die Länge des Differenzvektors aus Längs- und Querneigung des sichtbaren Aufbaus gegenüber den Windows-Winkeln.

| Messwert | 0.0.170 | 0.0.171 |
| --- | ---: | ---: |
| Mittlere Abweichung | 1,40° | 0,16° |
| Größte Abweichung | 7,54° | 2,65° |
| Längsneigung bei 33,280 s, Ziel 17,04° | 10,93° | 16,56° |

Diese Messung prüft die Umsetzung vorgegebener Winkel im 3D-Modell. Für die anderen Fahrzeuge fehlt ein entsprechender direkter Winkelvergleich mit Windows.

## Radkästen und Federweg

Die [Darstellung](../../game/tracks/classic_camera.gd) schätzt für jede Radposition die Auslenkung durch Längs- und Querneigung. Auf den letzten fünf Zentimetern des bisherigen Federwegs von 25 cm begrenzt sie den Ausschlag zunehmend. Beide Hinterachsen des Lkw zählen mit. Bei älteren Importen ohne Radpositionen bleibt die frühere Winkelgrenze bestehen.

Beim Schulbus und bei Vegas prüft die Darstellung zusätzlich die oberen Reifenecken gegen die flachen Radkästen. Deren Höhe über der Unterkante stammt aus den [Modellen](../../game/tracks/fleet.gd). Die Karosserie kann zum Ausgleich leicht ansteigen. In den Kontrollfahrten betrug die größte Anhebung beim Bus 1,05 cm und bei Vegas 4,39 cm. Diese Begrenzung ist eine Anpassung an die Godot-Modelle. Sie verwendet die Radgeometrie bei gerade stehender Lenkung. Die Seitenansicht des Busses wurde an der Stufe geprüft. Eine Prüfung aller Lenkwinkel steht aus.

## Kontrollfahrten

Elf Fahrzeuge fuhren mit 6, 22 und 44 m/s Startgeschwindigkeit von Meter 980 bis 1040, jeweils auf der normalen und gespiegelten Strecke. Bei diesen 66 Fahrten vergleicht die folgende Tabelle die sichtbare Neigung mit dem von Godot berechneten Federungswinkel und die Änderung zwischen aufeinanderfolgenden Physikschritten bei 120 Hz.

| Messwert | 0.0.170 | 0.0.171 |
| --- | ---: | ---: |
| Mittlere Abweichung vom berechneten Winkel | 0,62° | 0,30° |
| Größte Änderung der Längsneigung pro Schritt | 4,64° | 3,75° |
| Änderungen der Längsneigung über 4° | 12 | 0 |
| Aufwärtsbewegungen über 8 cm | 10 | 10 |
| Abwärtsbewegungen über 25 cm | 26 | 26 |

Die mittlere Abweichung sank bei Coop von 0,95° auf 0,11° und bei Bug von 0,85° auf 0,07°. Beim Schulbus stieg sie von 0,22° auf 0,98°, bei Vegas von 0,62° auf 1,00° und bei Smoke von 0,17° auf 0,40°. Bei diesen drei Wagen schränken Radkästen oder Achsabstand den Ausschlag stärker ein.

Die protokollierten physikalischen Positionen, Drehungen, Radkontakte und Flugzustände sowie die sichtbaren Radabstände stimmten in allen 13.160 Schritten mit der Vorversion überein. In Kanada ergaben die ersten 500 Meter mit allen elf Fahrzeugen 16.571 identische Messungen.

Die [Fahrzeugprüfung](../../game/tests/fleet.gd) kontrolliert zwei Windows-Zustände beim Spieler und beim Gegner, den Federweg an allen Achsen und die Reifen unter den Kotflügeln von Bus und Vegas. Die vier Winkelprüfungen schlugen mit der Vorversion wie erwartet fehl.

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. Die abschließende Fahrzeugprüfung bestand auch im bearbeitbaren Projekt. Die 927 Dateien des lokalen Archivs wurden mit der Versionskopie verglichen, die sieben Minikarten und elf Motorprofile mit den lokalen Originaldaten.
