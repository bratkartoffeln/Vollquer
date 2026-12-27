# 0.0.128 · Gegner im Flug und Vulkansprung

## Cape Thor auf Island

Der [Sprungtest](../../game/tests/jumps.gd) erfasst jetzt bei beiden Vulkankugeln die Höhenänderung im Moment des Treffers. Beim Kontakt mit dem Schulbus stieg die erste Kugel im letzten Physikschritt um 6,93 cm, die zweite um 4,41 cm. In beiden Richtungen explodierte der Bus bei jedem Treffer und bekam nach der Rücksetzung wieder Bodenkontakt. Bei freier Flugbahn landete er auf der anderen Seite des Kraters.

Die [fünf Geysire](../../game/tests/strikes.gd) lösten während des Ausbruchs bei Spieler und Gegner einen Salto aus. Die Tests prüfen auch die Ruhephase und den laufenden Nitro während der Drehung. Die [getrennten Trefferregeln](../0.0.109/README.md) bleiben erhalten. Die Messwerte oben stammen aus Godot.

## Fahrbefehle in der Luft

Die Windows-Fassung berechnet auch während eines Sprungs die seitliche Lage und die Gasstellung. Erst bei `0x41487c` setzt sie den Lenkbefehl auf null. Bei `0x4148ba` überspringt sie die Zündung eines neuen Turbos. Die [Gegner](../../game/tracks/field.gd) führen diese Entscheidungen jetzt wie am Boden nach der Bewegung und den Fahrzeugkontakten aus. Die horizontale Richtung bleibt beim Salto von der Drehung des Modells unabhängig.

Beim [Kurzvergleich aus 0.0.127](../0.0.127/README.md) fehlte für zwei Situationen in Kanada die Anfahrt auf die Schanze. Eine Aufnahme zeigt den Wagen kurz vor dem Abheben, die andere bereits in der Luft. Bei einer erneuten Prüfung mit den aufgezeichneten Anfahrten aller fünf Gegner blieb Abschnitt 104 bis zum Absprung erhalten. Die Messpunkte über der unteren Straße erfassen danach Abschnitt 63. Für die Lenkung bleibt der letzte befahrene Abschnitt maßgeblich.

Der [neue Vergleich](../../game/tests/rival_jumps.gd) startet den vierten Gegner mit der in Windows gemessenen Position und Geschwindigkeit im Flug. Nach 6, 18, 30, 42, 54 und 66 Schritten bei 72 Hz stimmten Abschnitt, Gas und Lenkbefehl mit der Aufnahme überein. Das Verhältnis der Abstände zu den beiden Fahrbahnrändern wich höchstens um 0,00000061 ab. Die gespiegelte Variante prüft dieselben Werte mit umgekehrtem Vorzeichen. Dieser Versuch prüft die Befehle im Flug und lässt die ursprüngliche Auswertung der 214 Kurzfahrten unverändert.

## Prüfungen

25 Godot-Testreihen und 89 Python-Tests bestanden. Die Sprungprüfungen umfassen 88 Anfahrten der Gegner. Auf allen sieben Strecken erreichten fünf Gegner in beiden Richtungen das Ziel. Alle 914 Einträge des Testarchivs wurden lokal verglichen. Originaldaten, Testfassungen und Messfahrten bleiben lokal.
