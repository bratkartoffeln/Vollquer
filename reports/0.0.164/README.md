# 0.0.164 · Stufen im Regenwald

## Warum die Hinterräder verschwanden

In den brasilianischen Abschnitten 75 bis 77 fällt die Straße dreimal auf kurzer Strecke ab. Steht die Hinterachse oben und die Vorderachse bereits über dem Abhang, kann der Abstand von der Fahrzeugmitte zur unteren Straße größer sein als die Schwelle für freien Flug. Die bisherige Darstellung setzte die Korrektur an dieser Stelle aus. Dadurch verschwand beim Bus fast das gesamte Hinterrad in der oberen Kante. Umgekehrt fiel der Mittelwert der vier Bodenproben teilweise schon vor der Fahrzeugmitte ab. Wenn die Darstellung den so entstandenen Abstand zusätzlich auf die sichtbare Höhe aufschlug, sprang der Wagen nach oben.

Die [Ausrichtung](../../game/tracks/classic_camera.gd) ermittelt beim Laden, wo das Gefälle entlang der Strecke in der Darstellung rund 52 Grad überschreitet. So scheiden steile Seitenwände aus. Bei den sieben importierten Kursen betreffen die Änderungen die zwölf Dreiecke dieser drei Stufen. Die Auswahl erfolgt aus der Geometrie, ohne feste Streckennummer.

Im Bereich der Stufe bestimmt die Darstellung Längs- und Querneigung über je fünf Paare von Straßenpunkten. Die Abstände innerhalb der Paare reichen von 2,4 bis 5,6 Metern. Die tatsächliche Flugbahn liefert die Ausgangshöhe. Für die sichtbaren Räder wird nur die noch fehlende Bodenfreiheit ergänzt. Vor und nach der Stufe geht die Darstellung über zwei Meter in die übliche Berechnung über. Die Abstände und Schwellen sind Entscheidungen für die Darstellung in Godot. Für diese drei Stufen liegt kein neuer direkter Windows-Vergleich vor.

## Messungen

Auf der normalen Strecke fuhren elf Wagen jeweils mit drei Anfangsgeschwindigkeiten von Meter 980 bis 1040 der Fahrlinie. Die Fahrer gaben anschließend Gas und lenkten entlang der Strecke. Gemessen wurde die Unterkante der sichtbaren Reifen in der Radmitte mit einem separaten senkrechten Strahl auf die Straßenfläche. Die Entfernungen sind im Maßstab der Darstellung angegeben.

| Messung | 0.0.163 | 0.0.164 |
| --- | ---: | ---: |
| Schritte mit einem Reifen über 5 cm im Boden von 6.996 Schritten | 191 | 0 |
| Größte gemessene Eindringtiefe | 87,5 cm | unter 1 mm |
| Änderungen der Karosserieneigung über 4° zwischen aufeinanderfolgenden Physikschritten | 193 | 41 |
| Größte Änderung der Radneigung beim Bus auf höchstens 20 cm entlang der Mittellinie | 7,03° | 3,60° |

In allen 6.996 Schritten stimmten die protokollierten Physikpositionen, Drehungen, Federhöhen und Flugzustände zwischen beiden Versionen überein. Weitere 33 Fahrten in der gespiegelten Variante ergaben 6.988 Messungen, ebenfalls ohne eine Eindringtiefe über 5 cm. Die Strahlen erfassen die Reifenmitten. Einzelne Ecken der polygonalen Räder können sich weiterhin mit der Kante überschneiden.

Der geometrische Vergleich auf den sieben Mittellinien umfasste 88.375 Schritte mit dem Radstand des Schulbusses. Die elf Änderungen über vier Grad im Regenwald entfielen. Die übrigen sechs Kurse lieferten unveränderte Ergebnisse. Diese Messung prüft die statische Ausrichtung in kurzen Abständen. Während der Fahrt kann der Wagen pro Physikschritt eine längere Strecke zurücklegen und in den freien Flug wechseln.

Beim Lkw blieb beim Übergang vom Kuppenflug zurück zur Bodenberechnung um Streckenmeter 1018 ein Neigungswechsel der Karosserie von 10,84° in einem Physikschritt. In diesem Schritt wechselte die physikalische Neigung von rund −23° auf −2°. Der Wechsel beim Aufsetzen ist gesondert zu prüfen.

## Nachprüfung

Der [Kameratest](../../game/tests/camera.gd) prüft die drei Abschnitte mit den Radpositionen aller elf Modelle in beiden Spiegelrichtungen. Die [Fahrzeugprüfung](../../game/tests/fleet.gd) prüft an vier aus der Fahrt übernommenen Positionen den Abstand beim Abheben und den Kontakt der Hinterräder. In `build/Klassik-Godot-164-Pruefung` liegen die Seitenansichten vor und nach der Änderung für Bus, Smoke und Vegas. Sie zeigen die Godot-Modelle an festgesetzten Positionen.

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. Nach einem unterbrochenen Sammellauf wurden die drei ausstehenden Prüfungen für Verkehr, Oberflächen und Kuppen separat ausgeführt. Kamera und Fahrzeuge wurden zusätzlich im bearbeitbaren Projekt geprüft. Alle 927 Dateien des lokalen ZIP-Archivs stimmen mit der Versionskopie überein. Die sieben Minikarten und die elf Motorprofile wurden mit den lokalen Originaldaten abgeglichen.
