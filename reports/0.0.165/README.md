# 0.0.165 · Neigung beim Aufsetzen

## Ursache und Korrektur

Beim Lkw Smoke wechselte die Neigung des Physikkörpers im Regenwald um Streckenmeter 1018 in einem Schritt von −23,44° auf −2,38°. Die Bodenberechnung übernahm sofort die Normale des getroffenen Dreiecks. Die Abfragen unter den Rädern meldeten noch keinen Kontakt. In diesem Moment übernahm die Darstellung den neuen Winkel in die Federung. Die Begrenzung des Abstands zwischen Karosserie und Rädern zog die Karosserie sofort mit.

Die [Fahrzeugsteuerung](../../game/tracks/drive.gd) benutzt in den ersten vier Bodenabfragen nach der Landung die bereits berechnete Radneigung. Die [Federung](../../game/tracks/handling.gd) verteilt die begrenzte Winkeländerung der Räder auf die Physikschritte. Die Karosserie folgt dem gemessenen Zielwinkel weiterhin mit eigener Verzögerung. Die Kamera berücksichtigt bei Gegnern und im geteilten Bildschirm beide Winkel zwischen den Physikschritten. Bei Rücksetzung oder ausgeblendeten Fahrzeugen werden die vorherigen Winkel verworfen.

## Vergleich mit der Windows-Fassung

Die Windows-Fassung begrenzt die Winkeländerung in der Bodenberechnung auf 0,1 Radiant pro Achse und Schritt bei 72 Hz. Die Begrenzung der Längsneigung beginnt bei `0x425c3b`. Die Karosserie übernimmt bei 36 Hz jeweils ein Viertel der Differenz, siehe `0x43531e` und `0x435368`. Der [Fahrzeugtest](../../game/tests/fleet.gd) verwendet die Messfahrt in Japan mit Fahrzeugplatz 1 von 14,939 bis 15,051 Sekunden. Beim zweiten Messpunkt nach dem Aufsetzen stehen die Räder bei 6,01° und die Karosserie noch bei 19,33°. Die nachgerechneten Federwinkel weichen an den vier Folgemesspunkten um weniger als 0,001° ab. Dieser Vergleich prüft die Federrechnung vor der Korrektur für die sichtbare Fahrbahn.

An den drei steilen Stufen in Brasilien gewichtet die [Kamera](../../game/tracks/classic_camera.gd) bei voller Unterstützung die Radneigung und das Gefälle über die Fahrzeuglänge je zur Hälfte. Diese Gewichtung und die Verteilung der Winkel über die 120 Godot-Schritte pro Sekunde sind Anpassungen an die Darstellung. Für die Stufen selbst fehlt ein direkter Windows-Vergleich.

## Fahrversuche

Alle elf Modelle fuhren mit 6, 22 und 44 m/s Anfangsgeschwindigkeit von Meter 980 bis 1040 der Fahrlinie. Die Messung erfasst die globale Längsneigung der dargestellten Karosserie in aufeinanderfolgenden Physikschritten. Übergang bedeutet hier den ersten Schritt nach dem Ende des Kuppenflugs.

| Messwert auf der normalen Strecke | 0.0.164 | 0.0.165 |
| --- | ---: | ---: |
| Änderung bei Smoke, 22 m/s, Schritt 141 auf 142 | 10,84° | 0,17° |
| Größte Änderung bei 28 Übergängen | 10,84° | 2,15° |
| Größte Änderung beim Abheben | 7,31° | 0,68° |
| Änderungen über 4° im gesamten Abschnitt | 41 | 1 |
| Physikschritte mit mehr als 5 cm Einsinken an einer Reifenmitte | 0 | 0 |

Die protokollierten Positionen, Drehungen des Physikkörpers, Flugzustände und Federhöhen stimmen in 6.996 Schritten mit 0.0.164 überein. In der gespiegelten Variante gab es 6.988 Messungen und 26 Übergänge. An diesen änderten sich die Längswinkel um höchstens 2,16° und die Querwinkel um höchstens 2,50°. Auf den ersten 500 Metern in Kanada ergaben 16.671 Messungen mit allen elf Fahrzeugen keine Eindringtiefe über einen Zentimeter.

## Noch offen

Beim genannten Lkw-Übergang ist die Unterkante des tiefsten Rads noch rund 1,04 Meter über der sichtbaren Straße. In 0.0.164 waren es 1,20 Meter. Die vier Bodenproben des Spiels und das sichtbare Straßenmodell stimmen hier in der Höhe nicht überein. Der Wagen fällt anschließend weiter. Die beiden lokalen Seitenansichten in `build/Klassik-Godot-165-Pruefung` zeigen die nachgestellten Positionen der Schritte 141 und 142. Sie belegen die Neigung am Übergang, keinen tatsächlichen Reifenkontakt. Für die Höhe ist zu prüfen, wie die Windows-Fassung über diese konkrete Stufe fährt.

Der [Fahrtest](../../game/tests/crests.gd) prüft dauerhaft, dass Smoke zwischen der zweiten und dritten Stufe vom Flug zur Bodenberechnung wechselt und die sichtbare Karosserie dabei in beiden Achsen unter vier Grad Änderung pro Schritt bleibt.

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. In einer zusätzlichen Kanada-Runde im geteilten Bildschirm erreichten beide Fahrer mit allen vier Streckenvierteln das Ziel. Kamera, Fahrzeuge und Kuppen wurden auch im bearbeitbaren Projekt geprüft. Alle 927 Dateien im lokalen ZIP stimmen mit der Versionskopie überein. Unter anderem wurden die sieben Minikarten und elf Motorprofile mit den lokalen Originaldaten abgeglichen.
