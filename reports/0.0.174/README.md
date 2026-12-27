# 0.0.174 · Seitlicher Absprung auf Island

## Fehler auf der Nebenstrecke von Cape Thor

In der lokalen Windows-Aufzeichnung rutscht der zweite Computergegner im Abschnitt −84 über die seitliche Kante der Vulkanschanze. Er schlägt auf der tieferen Straße auf und wird zurückgesetzt. Bei derselben Anfahrt blieb der Wagen in Godot 0.0.173 an der Kante hängen.

Die [Gegnersteuerung](../../game/tracks/field.gd) begrenzt die seitliche Bewegung anhand der Breite der Streckentore, wenn sich die Fahrbahnhöhe nicht bestimmen lässt. Auf einer Schanze berechnet aber die Sprungphysik die Höhe. Die gewöhnliche Bodenabfrage liefert dort bewusst keinen Wert. Dadurch griff die Begrenzung auch auf der Rampe und löschte in diesem Fall die seitliche Geschwindigkeit.

Sobald die Sprungphysik für die aktive Rampe eine gültige Höhe liefert, entfällt diese Begrenzung auf allen Strecken. Die Kollisionsprüfung an den tatsächlichen Banden läuft weiter. Die Änderung betrifft die Computergegner. Die Physik der Spielerfahrzeuge bleibt gleich.

## Vergleich mit der Windows-Aufzeichnung

Die [Messprobe](../../game/tests/rival_jumps.gd) beginnt rund 0,15 Sekunden vor dem Abheben. Sie übernimmt Position, Bewegung, Motorkraft und Lenkeinschlag. Die anfängliche Drehgeschwindigkeit ergibt sich näherungsweise aus aufeinanderfolgenden Ausrichtungen. Bis zum Absprung bleiben Gas und Lenkung wie in der Aufnahme konstant. Weitere Fahrzeuge sind ausgeblendet. Die Tabelle zeigt den räumlichen Abstand zur jeweiligen Windows-Position bei 72 Bewegungsschritten pro Sekunde.

| Schritt | Ereignis in Windows | 0.0.173 | 0.0.174 |
|---:|---|---:|---:|
| 10 | Letzte Bodenmessung vor dem Abheben | 1,859 m | 0,034 mm |
| 12 | Erster aufgezeichneter Flugpunkt | 3,002 m | 0,038 mm |
| 59 | Flug über der unteren Straße | 32,053 m | 0,261 mm |
| 67 | Aufprallposition | 36,513 m | 0,330 mm |

In Godot hebt der Wagen im elften Schritt ab. Die gespiegelte Gegenprobe verwendet rechnerisch gespiegelte Messpunkte und bleibt unter 0,5 mm Abstand. Für sie liegt keine eigene Windows-Aufzeichnung vor. Die Genauigkeit des kurzen Vergleichs lässt sich nicht auf ein ganzes Rennen übertragen.

## Runden und Gegenproben

- Bei jeweils einer Runde auf Profi mit den aufgezeichneten Ampelzeiten erreichten alle fünf Gegner auf allen sieben Strecken das Ziel. In diesem Versuch wurde nur das Fahrerfeld fortgeschrieben. Der Schulbus blieb am Start und die beweglichen Streckenhindernisse waren aus. Auf Island gab es eine Rücksetzung, vorher zwei. Die Zielzeiten auf den übrigen sechs Kursen blieben identisch.
- Bei einer weiteren Fahrt auf Island mit der regulären Spielerphysik und Streckenereignissen blieben die erfassten Positionen aller fünf Gegner am Vulkan in beiden Versionen gleich. Hier traf keiner die Kante wie im isolierten Versuch.
- Die Sprungprüfung umfasst elf Schanzen, zwei Geschwindigkeiten, zwei Zeitschritte und beide Streckenvarianten. Alle 88 Versuche ergaben die erwartete Landung oder Rücksetzung. Insgesamt bestanden 30 Godot-Testreihen und 89 Python-Tests. Der Abgleich der sieben Minikarten mit den Originaldaten und die Prüfung aller 938 lokalen Archiveinträge waren erfolgreich.

Die Originaldateien, Aufzeichnungen und spielbaren Fassungen bleiben lokal.
