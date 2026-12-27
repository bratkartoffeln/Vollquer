# 0.0.107 · Rundenzahl und höhere Auflösungen

## Menü

„Runden“ steht direkt unter „Hindernisse“. Das [Optionsmenü](../../game/classic/options.gd) setzt die Zeile aus den vorhandenen roten und blauen Rahmen und den beiden Helligkeitsstufen der Originalschrift zusammen. Die importierte Wortliste bleibt unverändert. Die vierte Zeile nutzt die gleiche Markierung, Eingabe und Speicherung wie die anderen drei.

- ↑ und ↓ wählen die Zeile. ← und → wechseln zwischen einer und neun Runden.
- Enter, Leertaste oder A schalten einen Wert weiter. Die linke und rechte Hälfte der Zeile reagieren wie bei der Stufenauswahl.
- Bild auf und Bild ab ändern die Rundenzahl nicht mehr.

## Auflösung und Bildgröße

Nach den drei bisherigen Werten folgen 1280 × 720, 1600 × 900, 1920 × 1080 und 2560 × 1440. Die bisherigen Profilwerte bleiben gültig. Für lange Angaben passen sich die Ziffernbreiten dem Platz zwischen den Rahmenenden an. Alle neuen Auflösungen verwenden das Kameraprofil von 800 × 600. Die Größe von Schrift und Minikarte bleibt gleich.

Die [Grafikeinstellungen](../../game/classic/preferences.gd) bestimmen die interne 3D-Auflösung. Die Ausgabe behält ihre Fenstergröße. Bei „Bildgröße“ auf „Vollbild“ prüfte ein Testshader die tatsächliche Größe der 3D-Ansicht im 1280 × 720 großen Fenster. Alle vier neuen Auflösungen stimmten mit der Auswahl überein. Kleinere Bildgrößen verwenden 87,5, 75 oder 62,5 Prozent je Achse. Die maximale Vergrößerung beträgt zwei pro Achse. Deshalb endet die Auswahl bei 2560 × 1440. Im lokalen Duell hat jede Hälfte die volle Bildhöhe.

## Wirkung der Schalter

Für den Vergleich wurde die Kamera in den USA angehalten. Zwei Aufnahmen mit gleichen Werten waren pixelgleich. Der Vergleich zählt geänderte Bildpunkte im Fenster, unabhängig von der Stärke der Änderung.

| Einstellung | Beobachtung |
| --- | --- |
| Mip-Mapping | Beim normalen PNG-Import fehlten die kleineren Stufen. Das Umschalten änderte zunächst null Pixel. Jetzt erzeugt Godot beim Laden der Strecke bei Bedarf zehn Stufen. Der Shader nutzt davon bis zu fünf. Im Vergleich änderten sich 316.564 Pixel. |
| Persp. Korr. | Auf schrägen Flächen wechseln die Texturkoordinaten zwischen affiner und perspektivisch korrekter Darstellung. 570.350 Pixel änderten sich. |
| Reifenspuren | Bei denselben Testbewegungen erzeugte der Wagen mit aktivierter Option zwei Spurabschnitte, mit ausgeschalteter Option keinen. |
| Rauch | Ein ausgelöster Nitroschub erzeugte zehn Wolken bei eingeschalteter Option und keine bei ausgeschalteter Option. Der Schalter betrifft auch Reifenqualm und Landestaub. |

Die Grafikschalter ändern die Fahrphysik nicht. Die [Menüprüfung](../../game/tests/options.gd) deckt Tastatur, Gamepad, Mausklicks, Auswahlgrenzen und Profilwerte ab. Die sieben Streckentexturen wurden mit dem OpenGL-Kompatibilitätsrenderer geladen. Die lokale Testfassung enthält weiterhin alle sieben Minikarten und 914 Archiveinträge. Grafiken, Vergleichsbilder und Spielstände bleiben lokal.
