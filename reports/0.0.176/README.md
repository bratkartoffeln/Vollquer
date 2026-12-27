# 0.0.176 · Aufprall auf der unteren Straße

## Seitlicher Absprung am Vulkan

Der Spielerwagen behält beim seitlichen Verlassen der isländischen Schanze seinen Schwung. Die Nachprüfung der [Anfahrt aus 0.0.174](../0.0.174/README.md) zeigte jedoch einen Fehler kurz vor der Rücksetzung. Die Windows-Fassung prüft die Fallhöhe vor dem horizontalen Weg. Godot hat bei 120 Hz in einem Zwischenschritt bereits den nächsten Teil der Flugbahn gezeigt. Im nächsten Bild sprang der Wagen auf die zuletzt abgetastete Position zurück.

Die [Flugberechnung](../../game/tracks/flight.gd) prüft jetzt, ob die Fallbewegung im laufenden 72-Hz-Schritt die gemessene Fläche erreicht. Dann bleibt das Fahrzeug über dem Abtastpunkt und sinkt höchstens bis zur Oberfläche. Der Unfall wird weiterhin am Ende des Bewegungsschritts ausgelöst. Spieler und Gegner verwenden dieselbe Prüfung. Die Zuordnung zu Wasser, Fels oder unterer Straße bleibt erhalten.

## Messfahrt mit Monster

Der [Test](../../game/tests/rival_jumps.gd) startet den Spielerwagen im Abschnitt −84 mit den Anfangswerten des zweiten Computergegners. Für die Vergleichsfahrt gelten dessen importierte Haft- und Motorwerte. Eine zweite Fahrt verwendet die normalen Spielerwerte. Das Spiel verwendet diese beiden Profile weiterhin getrennt. Nur für den Computergegner gibt es hier eine Windows-Aufzeichnung. Die gespiegelten Vergleichspunkte sind rechnerisch gespiegelt.

| Takt | Profil | Rücksprung in X vor der Änderung | Rücksprung danach | Aufprall im Godot-Schritt |
|---|---|---:|---:|---:|
| 72 Hz | Gegner | 0 cm | 0 cm | 67 |
| 72 Hz | Spieler | 0 cm | 0 cm | 67 |
| 120 Hz | Gegner | 33,5 cm | 0 cm | 112 |
| 120 Hz | Spieler | 31,3 cm | 0 cm | 112 |

Die gerundeten Werte gelten für beide Richtungen. Die Prüfung misst die größte Bewegung gegen die bisherige X-Richtung nach dem 60. Originalschritt. Die Aufprallorte und der Beginn der Rücksetzung blieben in diesen Versuchen gleich.

Mit Gegnerwerten beträgt der größte räumliche Abstand zu den vier Vergleichspunkten der normalen Windows-Fahrt 0,40 mm bei 72 Hz und 9,39 cm bei 120 Hz. Zwischen den Godot-Schritten wird linear interpoliert, beim Aufprall zählt der tatsächliche Endpunkt. Die Genauigkeit bezieht sich auf diese kurze Anfahrt und den anschließenden Flug. Der verbleibende Versatz bei 120 Hz entsteht bereits beim Absprung.

## Prüfungen

Godot 4.8, headless mit `--fixed-fps 15` im lokalen Klassikprojekt. Die Testskripte `rival_jumps`, `jumps`, `approach`, `rails`, `water` und `minimap` prüfen unter anderem 88 KI-Sprünge, acht Varianten der Vulkanfahrt, Wasserunfälle, Leitplanken und die sieben Minikarten in beiden Richtungen. Die neue Messprobe schlug in der Vergleichskopie von 0.0.175 bei allen vier 120-Hz-Fahrten an. Alle 89 Python-Tests bestanden. Die Originaldaten und Spielpakete bleiben lokal.
