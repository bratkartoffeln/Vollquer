# Vollquer 0.0.10 · Sprünge und Pannen im Arcade-Rennen

[Sprungfläche](anfahrt.png) · [Kehre](kehre.png) · [Schrottpresse](platt.png) · [Explosion](explosion.png) · [Wiedereinstieg](abgesetzt.png)

## Testfahrt und Spielidee

Für den Vergleich lief die lokal installierte Lutris-Fassung von Ignition HD in einer separaten Wine-Kopie. Bei einer Testfahrt mit dem Schulbus auf Moosejaw Falls fuhren mehrere Gegner im Pulk, Bremsspuren blieben in der Kurve sichtbar, ein Zug querte die Straße. Bei etwa 24,6 Sekunden Rennzeit kollidierte der Bus mit dem Zug, bei 26,3 Sekunden war der Wagen wieder auf der Strecke. Die vertauschte Lenkung nach dem Plattdrücken geht auf die Beschreibung des Spielers zurück.

Vollquer verwendet eigene Geometrie, Effekte und Spielregeln. Der Kranbogen behält seinen Verlauf. Alle acht Fahrer können die grünen Pfeile mit mindestens 54 km/h für einen Sprung über die Kabeltrommeln nutzen. Jede Fläche funktioniert einmal pro Runde. Der Turbo lädt bei der Landung vollständig auf. Vor der herabfallenden Presse im Gießhof bleibt die rechte Spur frei.

Ein Treffer durch Presse oder Trommel verformt die sichtbare Karosserie. Die Lenkung reagiert 144 Physikschritte lang umgekehrt. Ein Schild wehrt den Treffer ab. Bei einem harten frontalen Bandenkontakt ab 17 m/s senkrechter Aufprallgeschwindigkeit oder beim Verlassen der Strecke explodiert der Wagen. Nach 96 Schritten steht er wieder nahe dem letzten Bodenkontakt auf der Fahrbahn. Der Schutz vor Fahrzeugkontakten dauert danach 120 Schritte. Die Zeit läuft weiter.

## Messungen

Godot 4.8-stable, Jolt bei 120 Hz, Linux x86_64, GTX 1050 Ti, OpenGL-Kompatibilitätsrenderer. Die folgenden Werte stammen aus automatisierten Läufen von Vollquer.

- **Sprünge.** Drei Stellen in beiden Richtungen, je ein Wagenmodell pro Stelle. Sechs Landungen auf vier Rädern, maximale Höhe relativ zur Fahrbahn am Hindernis 1,63 bis 1,87 m. Direkte Treffer, Schild, Mindesttempo und Wiederholungssperre geprüft.
- **Unfälle.** In beiden Richtungen einen echten frontalen Bandenkontakt bei 90 km/h und einen künstlichen Abflug ausgelöst. Je zwei Explosionen und korrekte Rückkehr nach 0,8 s. Bei der Presse die tatsächliche Lenkreaktion und das Ende des Effekts nach 1,2 s geprüft. Die sichtbare Verformung wurde in der Grafikfassung kontrolliert.
- **Tastatur.** Mit digitalen Eingaben je zwei Sprünge, keine Berührung, kein Reset. 37,55 s vorwärts und 37,79 s in Gegenrichtung. Das Skript kennt die Strecke und fährt die Sprungflächen gezielt an.
- **Fahrerfeld.** Drei Runden mit Startwert 73, je acht von acht Wagen in beiden Richtungen im Ziel. In Gegenrichtung gab es eine Explosion bei einem Gegner. Auch das freie Rennen ohne die neuen Hindernisse bestand.
- **Weitere Prüfungen.** 15 Python-Tests, Datenabgleich, Projektstart, 218 Grundprüfungen, 20 kurze Modellvergleiche und Tests für Fahrverhalten, Prüfgelände, Kranbogen, Rennregeln, Club, Kontakte und Extras. Das separat entpackte Linux-Paket bestand das gerenderte Arcade-Rennen, das freie Rennen, den Sprungtest und den Unfalltest in Gegenrichtung.

## Grafikaufwand

41 Messpunkte in den ersten zehn Rennsekunden, jeweils 0,25 s Abstand, derselbe Startwert und die jeweilige Standardansicht. Die neue Version bündelt feste Bauteile, reduziert Radsegmente, begrenzt Reifenspuren auf 256 Abschnitte und schaltet dynamische Schatten standardmäßig aus. Unter Esc lassen sie sich zuschalten.

| Messwert pro Bild | 0.0.9 | 0.0.10 |
| --- | ---: | ---: |
| Zeichenaufrufe, Median | 902 | 86 |
| Zeichenaufrufe, Maximum | 1.616 | 134 |
| Grafikprimitive, Median | 247.457 | 40.509 |
| Grafikprimitive, Maximum | 300.317 | 43.983 |

Die Kameradistanz und das Renngeschehen haben sich geändert. Die Stichprobe vergleicht den Grafikaufwand beim Spielen. Sie erlaubt keine Aussage über die Bildrate auf schwächeren PCs.

## Wiederholen

```sh
godot --headless --path game --fixed-fps 15 --script tests/spools.gd
godot --headless --path game --fixed-fps 15 --script tests/mishaps.gd
godot --headless --path game --fixed-fps 15 --script tests/mishaps.gd -- --reverse
godot --headless --path game --fixed-fps 15 --script tests/keys.gd
godot --headless --path game --fixed-fps 15 --script tests/keys.gd -- --reverse
godot --headless --path game --fixed-fps 15 --script tests/demo.gd -- --arcade --once
godot --headless --path game --fixed-fps 15 --script tests/demo.gd -- --arcade --once --reverse
godot --path game --disable-render-loop --disable-vsync --fixed-fps 15 --script tests/draw_calls.gd
```

[Linux-Paket bauen](../../game/README.md#linux-demo). SHA-256 des lokal getesteten Archivs `353125e897c28af8ff07f6f6b9b3f42a2f5339f8b81954a25a1bdee065bb89e3`.
