# 0.0.159 · Federung und Kraterrand

## Island

In der freien Fahrt mit Blick zurück zum Vulkan konnte der Schulbus rechts neben der Landefläche von der Strecke fallen. Vor der Korrektur endeten alle sechs Anfahrten auf die beiden Teilstücke mit einem Absturz. Der bisherige Klippentest erwartete diesen Absturz sogar für einen der Abschnitte.

Die beiden Kanten sind im importierten Bandennetz vorhanden. Daneben meldet das Oberflächenraster die Kulisse 79. Dadurch fehlte der Auslöser für die Kollisionsprüfung. Die [Streckenprüfung](../../game/tracks/rails.gd) sucht nun nach nahezu geraden, verbundenen Banden, die von der oberen zur normalen Fahrbahn führen und außen an drei Messpunkten eine solche Fläche auf passender Höhe haben. Sie nutzt die vorhandenen Kanten für den einseitigen Kontakt. In der Debugansicht verbindet die pinke Markierung die beiden türkisen Enden.

Die Zuordnung ist aus der Streckengeometrie abgeleitet. Ein direkter Fahrvergleich mit der Windows-Fassung an genau dieser Wand steht aus. Die Zahl der ergänzten Kanten steigt auf Island von sechs auf acht und bleibt auf den anderen sechs Kursen gleich.

Der [Klippentest](../../game/tests/cliffs.gd) prüft beide Teilstücke mit dem Schulbus frontal und mit 15 Grad Versatz nach beiden Seiten. Am gemeinsamen Eckpunkt kommen zu 20 m/s auch 40 und 55 m/s hinzu. Auf normaler und gespiegelter Strecke wurden alle 30 Anfahrten abgefangen. Für den gewollten Absturz prüft der Test jetzt die zum Krater gerichtete Kante. Der [Sprungtest](../../game/tests/jumps.gd) prüft die Überquerung in Rennrichtung.

## Steigungswechsel

In der lokalen Windows-Fassung wenden die Routinen bei `0x43531e` und `0x435368` je Aktualisierung ein Viertel der Differenz zwischen der bisherigen Karosserieneigung und dem Zielwinkel an. Die Darstellung verwendet die verzögerten Winkel für die Karosserie und die aktuellen Winkel für die Räder. In der Messfahrt auf Kanada blieben beide zusätzlichen Beschleunigungsterme bei allen sechs Wagen null. Für diese Terme gibt es daher keinen künstlichen Zuschlag.

| Rennzeit | Neigung an den Rädern | Neigung der Karosserie |
| --- | ---: | ---: |
| 6,409 s | 4,50° | 2,21° |
| 6,465 s | 7,71° | 4,31° |
| 6,493 s | 9,10° | 5,51° |
| 6,550 s | 9,09° | 7,58° |

[Godot](../../game/tracks/handling.gd) verteilt die Dämpfung von 36 Aktualisierungen pro Sekunde auf die jeweilige Physikschrittweite. Die [Darstellung](../../game/tracks/classic_camera.gd) begrenzt den relativen Winkel zwischen den sichtbaren Rädern und der Karosserie auf 0,1 Radiant (rund 5,7°). Diese Grenze ist eine eigene Anpassung für Stellen, an denen die sichtbaren Dreiecke und die Höhenmessung auseinanderlaufen. Radkontakt, Kräfte, Absprung und Landung bleiben unverändert.

Der [Fahrzeugtest](../../game/tests/fleet.gd) rechnet sechs Messpunkte der Windows-Fahrt mit den aufgezeichneten Radwinkeln nach. Die Abweichung der Karosseriewinkel bleibt unter 0,001°. Das prüft die Dämpfung bei gleichen Eingaben. Die vollständige Fahrt kann abweichen. Bei konstanter Zielneigung stimmen die Ergebnisse nach einer Zwölftelsekunde bei 36, 72 und 120 Hz überein.

Für alle elf Modelle wurden am Gefälle im Regenwald mit geneigter Karosserie insgesamt 1.232 Radpositionen von Spieler und Gegner geprüft. Der Abstand zur sichtbaren Fahrbahn lag zwischen −1,1 und +3,6 cm.

## Prüfungen

89 Python-Tests und 19 Godot-Prüfungen bestanden. Sie umfassen unter anderem Klippen, Kuppen, die Sprünge von Spieler und Gegnern, die Minikarten und das lokale Duell. Das lokale ZIP wurde mit allen 927 Dateien verglichen. Originaldaten, Messfahrten und Testbilder bleiben lokal.
