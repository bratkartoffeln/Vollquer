# 0.0.86 · Gas und Bremse zusammen

Bei Handschaltung hält die Fußbremse den Wagen auch unter Vollgas fest. Sobald der Fahrer die Bremse löst, steht die aufgebaute Zugkraft zur Verfügung. Bei Automatik und beiden gedrückten Pedalen bewegt sich der Wagen langsam in kurzen Schüben vorwärts. Die Handbremse behält ihre eigene Funktion.

## Abgleich mit der Windows-Fassung

Die Aufzeichnungen aus [0.0.72](../0.0.72/README.md) enthalten die Motorkraft und den Zustand der Radbremse getrennt. Im kanadischen Zeitfahren mit dem Schulbus in Klasse 2 blieb die Geschwindigkeit bei Handschaltung nahe null, während die Motorkraft über mehrere Schritte anstieg. Bisher setzte Godot sie bei jedem Bremsbefehl auf den Wert fürs Ausrollen zurück.

Der Aufruf bei `0x442178` verarbeitet zuerst das Gas. Die Bremse bei `0x442e00` blockiert die Räder über 50 Prozent Pedalweg. Bei Automatik prüft die Windows-Fassung bei `0x44224a` das Tempo. Die [Fahrzeugsteuerung](../../game/drive/kiesel.gd) hält diese Entscheidung zwischen zwei Abfragen bei 36 Hz fest.

| Messung mit beiden Pedalen | Windows | Godot |
| --- | ---: | ---: |
| R an der Startlinie nach 13 Motorschritten | −28.350,72 N | −28.350,73 N |
| LO bei blockierten Rädern, nahe dem Endwert | 95.231 N | 94.847 N |
| Automatik bei langsamer Fahrt | 0,33 bis 3,93 m/s | 0,54 bis 3,38 m/s |

Die LO-Werte stammen aus unterschiedlich langen Haltephasen. Die Automatikwerte zeigen die beobachtete Spanne in zwei Fahrversuchen. Der zeitliche Verlauf weicht ab. Wer während der Vorwärtsfahrt R einlegt, erhält zunächst die Gegenkraft mit dem Zielwert −25.000 N. Der [Schaltungstest](../../game/tests/transmission.gd) prüft diesen Fall gesondert.

## Prüfungen

88 Python-Tests und 17 Godot-Tests ohne Grafik bestanden. Fahrzeugauswahl, Schaltung und Kurvenbremsung bestanden zusätzlich im bearbeitbaren Projekt und in der gerenderten Fassung. Beide Auspuffrohre des Lkw sind in der großen und der kleinen Vorschau sichtbar. Die Bilder liegen lokal in `build/Klassik-Godot-086-Pruefung/`.

Das lokale ZIP stimmt in allen 906 Einträgen mit dem Versionsordner überein. Alle sieben Minikarten wurden mit den importierten Bilddaten verglichen. Originaldateien und Messaufzeichnungen bleiben lokal.
