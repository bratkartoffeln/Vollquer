# 0.0.116 · Splitter und Staub

## Island

Beim Ausbruch eines Geysirs macht der Wagen einen Salto. Dabei löst sich jetzt ein dunkler Splitter mit einer kurzen Rauchspur. Der Wagen fährt nach der Landung weiter. Ein Blitz hat denselben Effekt. Die beiden aufsteigenden Kugeln im großen Vulkan lösen bei Berührung auch im Flug eine Explosion mit Rücksetzung aus. Die [Kontaktprüfung](../0.0.109/README.md) und die [Steuerung im Salto](../0.0.115/README.md) bleiben erhalten.

Die Tests prüfen den Ruhezustand und den Ausbruch aller fünf Geysire für Spieler und Gegner, jeweils normal und gespiegelt. Für beide Vulkankugeln werden die Dachhöhe und eine knappe Vorbeifahrt bei allen elf Fahrzeugen geprüft. Der Test unterscheidet zwischen einer vollständigen Explosion und einem einzelnen Splitter.

Zusätzlich fuhr der Schulbus mit 50 m/s auf die zweite Schanze zu. Die Messreihe kombinierte drei parallele Anfahrten im Abstand von 2,5 m, zehn Startzeitpunkte und beide Streckenvarianten. Nach dem Absprung wurde das Gas losgelassen.

| Ergebnis | Normal | Gespiegelt |
| --- | ---: | ---: |
| Sprung ohne Treffer | 19 | 19 |
| Treffer der ersten Kugel | 3 | 3 |
| Treffer der zweiten Kugel | 8 | 8 |

Nach allen 22 Treffern war der Wagen wieder sichtbar und hatte nach der Rücksetzung vier Radkontakte. Die Stichprobe prüft die Spiellogik in Godot. Aus den gewählten Anfahrten lässt sich keine Trefferwahrscheinlichkeit für normale Rennen ableiten.

## Vergleich mit der deutschen Windows-Fassung

Die vier Erzeuger verwenden denselben Teilchentyp 5. Ein Schritt dauert 1/36 s. Die Schwerkraft ist als Änderung der vertikalen Geschwindigkeit pro Schritt in 1/1024 Höheneinheiten angegeben.

| Auslöser | Adresse | Anzahl | Schritte | Schwerkraft | Spur |
| --- | --- | ---: | ---: | ---: | --- |
| Blitz oder Geysir | `0x426109` | 1 | 30 | 460 | dunkler Rauch |
| Fahrzeugkontakt über 15 m/s | `0x4242da` | 6 | 15 | 614 | dunkler Rauch |
| Wirbelsturm | `0x42b734` | 1 bei etwa jedem zehnten Schritt | 60 | 460 | heller Staub |
| Explosion | `0x42f028` | 15 | 60 | 358 | Feuer |

Die Bewegung bei `0x430194` verwendet zuerst die aktuelle Geschwindigkeit und zieht danach die Schwerkraft ab. Die Drehung bei `0x430046` ist in Zehntelgrad angegeben. Für einen nicht brennenden Splitter entsteht mit 15 Prozent Wahrscheinlichkeit pro Schritt ein Rauchbild mit 19 Schritten Lebensdauer. Die Trümmer des Wirbelsturms verwenden die Farben 4 bis 10 der Streckenpalette. Am Fuß des Wirbels entsteht alle zwei Schritte eine Staubwolke, die 30 Schritte sichtbar bleibt.

Godot verwendet eine eigene Zufallsfolge. Beim Fahrzeugkontakt wird die Verschiebung der Achsen aus der mittleren horizontalen Geschwindigkeit angenähert. Der Vergleich mit 3.496 gemessenen Positionen von 60 brennenden Splittern ergab bei vorgegebenen Startwerten keine messbare Abweichung. Das bestätigt die Flugformel. Eine bildgenaue Übereinstimmung der zufällig erzeugten Effekte wurde nicht geprüft.

## Prüfungen

- Godot 4.8 prüfte Explosion, Salto, Fahrzeugstöße, Streckenhindernisse, Wetter, Sprünge, Fahrzeugkontakte, Nitro, Ton und das lokale Duell. Beide Ansichten greifen auf dieselben brennenden Splitter zu, auch bei gleichzeitigen Kontakten der Gegner.
- Die Aufnahme des Wirbelsturms mit Software-Rendering zeigte bei den Schritten 48, 90 und 134 jeweils 15 aktive Staubwolken. Bei abgeschaltetem Rauch bleiben die Trümmer sichtbar. Der Stoßtest mit Grafik und Dummy-Audiotreiber prüfte auch die Begrenzung auf 200 Teilchen im gemeinsamen Speicher für Explosionen und Splitter.
- Alle 89 Python-Tests bestanden. Das lokale Archiv enthält 914 geprüfte Einträge. Sieben Minikarten, die Fahrzeugprofile und die importierten Geräusche wurden mit den lokalen Daten verglichen.
- Originaldaten, Aufnahmen und Testprojekt bleiben lokal.
