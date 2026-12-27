# 0.0.135 · Federung vor dem Abheben

## Spielerwagen

Bei der kanadischen Abfahrt lag der Schulbus kurz vor dem Abheben bis zu 23 cm zu tief. Die Federung folgte den Radkontakten, während eine zweite Messung am Ende der Bewegung über den Absprung entschied. Die Windows-Fassung misst den Boden vor der Bewegung bei `0x4226c6` und berechnet die Höhe danach bei `0x42286b`.

Die [Federung](../../game/drive/kiesel.gd) übernimmt beim Abheben die Höhe aus den vier Messpunkten für die Reifenhaftung. Auf steilen Anstiegen kann dieser Mittelwert bereits unter der Straße an den Achsen liegen. Dann bleibt die Dämpfung an den Rädern aktiv. Dasselbe gilt, wenn die Korrektur mehr Kraft erfordern würde, als die Federung aufbringen kann.

Die [Höhenberechnung](../../game/tracks/flight.gd) läuft mit 72 Schritten pro Sekunde. Bei 120 Hz kann ein Jolt-Schritt die Grenze zum nächsten Bewegungsschritt überschreiten. Die [Flugberechnung](../../game/tracks/drive.gd) übernimmt dann Position und Richtung am Übergang und rechnet den Rest des Schritts bereits in der Luft. Für Physikraten unter 72 Hz bleibt das bisherige Verfahren aktiv. Markierte Schanzen und Rückprall nach der Landung haben weiterhin ihre eigene Berechnung.

## Vergleich in Moosejaw Falls

Die [Fahrversuche](../../game/tests/crests.gd) starten mit Position, Geschwindigkeit, Neigung und Federzustand des Spielerwagens aus der Windows-Aufzeichnung. Lenkeinschlag und anfängliche Antriebskraft sind geschätzt. Ab dem Start fährt der Bus mit Vollgas ohne weitere Positionskorrekturen. Die Tabelle zeigt je Fahrt den größten absoluten Höhenfehler an den ausgewählten Messpunkten.

| Abschnitt | Messpunkte | 0.0.134 bei 72 Hz | 0.0.134 bei 120 Hz | 0.0.135 bei beiden Raten |
|---|---:|---:|---:|---:|
| 20, Abfahrt vor der Kuppe | 2 | 22,99 cm | 22,66 cm | unter 1 mm |
| 20, Übergang in den Flug | 2 | 8,40 cm | 4,99 cm | unter 1 mm |
| 60, unter der Brücke | 3 | 8,33 cm | 9,64 cm | unter 1 mm |

Die beiden letzten Versuche gehen bei beiden Physikraten nach vier bzw. zwölf Bewegungsschritten in den Flug über. Die Windows-Aufzeichnung enthält mehrere Bewegungsschritte je Messintervall. Die genaue Grenze zwischen den Aufnahmen ist aus Höhenverlauf und Bewegung abgeleitet.

Auf der separaten Auffahrt zur Brücke in Abschnitt 76 bleibt der Bus bei beiden Raten am Boden. Nach sechs und zwölf Bewegungsschritten beträgt der Höhenfehler bei 72 Hz noch 9,9 und 8,1 cm, bei 120 Hz noch 15,3 und 10,4 cm. Am zweiten Messpunkt liegt er bei 120 Hz rund 5 mm über dem bisherigen Fehler. Die horizontale Position weicht dort um rund einen halben Meter ab. Die Genauigkeit der drei kurzen Kuppenversuche lässt sich daher nicht auf eine ganze Runde übertragen.

## Island und Streckenränder

Die [Geysire](../../game/tests/strikes.gd) behalten den Salto während eines Ausbruchs. Bei der [Fahrt über den Krater](../../game/tests/jumps.gd) traf der Bus beide Kugeln jeweils in einem eigenen Versuch während des Aufstiegs, normal und gespiegelt. Alle vier Treffer lösten eine Explosion aus. Ohne Treffer konnte der Bus landen. Bei den vier Randfahrten in Kanada und Japan kehrte er ohne Explosion mit Radkontakt zurück.

## Prüfung der Testversion

31 Godot-Testreihen und 89 Python-Tests bestanden. Im editierbaren Projekt liefen zusätzlich die fünf Prüfungen für Kuppen, Minikarten, Sprünge, Salto und Fahrbahnebenen. Alle 914 Einträge des Testarchivs stimmen mit dem lokalen Projekt überein. Die sieben Minikarten wurden mit den lokalen Streckendaten verglichen. Originaldateien, vollständige Aufzeichnungen und Testpakete bleiben lokal.
