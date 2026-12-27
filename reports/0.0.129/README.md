# 0.0.129 · Landung und Bandenkontakt

## Einlenken nach dem Sprung

Beim Aufsetzen setzt die Windows-Fassung den Zähler im Fahrzeug bei `+0x278` auf eins (`0x423b7d`). Die Fahrbahnabfragen bei `0x4250c1` und `0x426fbd` behalten den vorherigen Abschnitt, solange dieser Zähler läuft. Erst nach der Abfrage erhöht ihn die Schleife bei `0x422760` und löscht ihn oberhalb von vier. Bei 72 Hz sind das rund 56 Millisekunden.

Die [Bodenmessung](../../game/tracks/flight.gd) merkt sich das letzte bestätigte Tor über Anfahrt, Flug und Landung hinweg. Ab der fünften Messung können beide hinteren Ecken ein neues Tor bestätigen. Die erste Ecke muss dabei einen Belag mit Kennung unter 100 melden. Am kanadischen Kreuzungssprung kann diese Ecke auf Fels liegen, während das kleinere Messrechteck der Federung schon die untere Straße sieht. Die [Reifenprüfung](../../game/tests/grip.gd) deckt diesen Fall und die Zeitsteuerung bei 120 Hz ab. Die Rundenwertung erhält weiterhin die aktuellen Messpunkte.

## Kurve am Wasserfall

Die [Gegner](../../game/tracks/field.gd) verloren bei der Landung seitliche Geschwindigkeit, sobald sie den Rand eines Streckentors erreichten. Die tatsächliche Leitplanke liegt stellenweise weiter außen. Während des [Rückpralls](../../game/tracks/rival_flight.gd) bleibt diese Bewegung jetzt erhalten. Wie beim Anflug entscheidet die Hindernismeldung aus der Bodenabfrage vor der Bewegung, ob der Wagen an der neuen Position auf einen Schnitt mit der Bande geprüft wird. In der Windows-Fassung stehen die zugehörigen Prüfungen bei `0x424feb` und `0x422ce9`, der Aufruf der Stoßberechnung bei `0x422f58`.

Der [Fahrversuch](../../game/tests/rival_jumps.gd) startet drei Wagen mit den aufgezeichneten Flugzuständen. Auf der normalen Strecke treffen zwei davon im dritten beziehungsweise sechsten Schritt nach der Landung die Bande. Der dritte Wagen kann am Rand weiterfahren. Die Abstände zur gemessenen Position betragen 0,9 cm, 2,7 cm und 1,4 cm. Auf der gespiegelten Strecke trifft der vierte Fahrer einen Schritt später. Die Karosserie reicht auf den beiden Seiten unterschiedlich weit über den Ursprung hinaus. Für die gespiegelte Fahrt liegt hier keine eigene Windows-Messung vor.

## Zehn Landungen in Kanada

Für den isolierten Vergleich starteten fünf Gegner an beiden Schanzen mit ihren jeweils ersten aufgezeichneten Flugwerten. Während des Vergleichs blieben die anfänglichen Fahrbefehle fest. Die Banden waren aktiv, weitere Fahrzeuge fehlten. Die aufgezeichnete Längsneigung ordnet die Messpunkte den ersten sechs Bewegungsschritten nach dem Aufsetzen und dem Aufsetzzeitpunkt selbst zu. In diesem kurzen Zeitraum ändert sich die Neigung um 0,1 Radiant pro Schritt.

| Vergleich mit Windows | 0.0.128 | 0.0.129 |
|---|---:|---:|
| Richtiger Abschnitt für die Lenkung | 14 von 34 | 34 von 34 |
| Mittlerer räumlicher Abstand | 7,74 cm | 1,03 cm |
| Größter räumlicher Abstand | 83,01 cm | 6,30 cm |

Der Vergleich erfasst die ersten Momente nach der Landung. Die Werte lassen sich nicht auf ganze Runden übertragen. Beim regulären Test mit laufender Steuerung erreichten fünf Gegner auf allen sieben Strecken in beiden Richtungen das Ziel.

26 Godot-Testreihen und 89 Python-Tests bestanden. Alle 914 Einträge des Testarchivs wurden lokal verglichen. Originaldaten, Testfassungen und Aufzeichnungen bleiben lokal.
