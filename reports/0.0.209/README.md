# Tag und Nacht in Eigen

Bei der Kartenauswahl wechselt die blaue Schaltfläche unter der Karte zwischen Tag und Nacht. Links, rechts und ein Mausklick wechseln die Tageszeit für die markierte Strecke. Die Wahl bleibt im Eigen-Profil erhalten. Sie gilt auch für spätere Meisterschaftsläufe und gespiegelte Strecken. Im LAN verwendet jeder Rechner seine lokale Darstellung.

## Licht und Farben

- Alle elf Wagen erhalten bei Nacht zwei warmweiße Frontscheinwerfer. Die Positionen folgen den Karosserien. Der Streckenshader begrenzt die Helligkeit überlappender Lichtkegel im Startfeld.
- Die roten Rückleuchten erhellen nachts die Fahrbahn mit rund 56 Prozent der Stärke des Bremslichts. Rückfahrlicht und Polizeilicht bleiben unabhängig davon aktiv.
- Tokyo Bullet startet bei der Vorgabe `original` nachts. Tagsüber neutralisiert der Shader den Bernsteinton und hellt Straßen und Gebäude abhängig von der Flächenausrichtung auf. Der separate Lichtschein der Straßenlampen entfällt. Einige gemalte Lichtflecken bleiben in den Texturen sichtbar.
- Die Lichtkegel berücksichtigen Richtung, seitlichen Abstand und Höhe. Für Hindernisse gibt es keine dynamischen Schlagschatten. Die Minimap und die Instrumente liegen außerhalb der Beleuchtung.

## Prüfung unter Linux mit Godot 4.8

[Der Test für die Tageszeit](../../game/tests/night.gd) prüft Tastatur, Gamepad, Maus, den gespeicherten Tokio-Tag, die sieben Nachtstrecken, alle elf Scheinwerferpaare, die Abstufung der Rücklichter und das Startfeld mit sechs Wagen. Die Tests für Heckleuchten, Optionen, Spielstart, Minimap, Nitro, Niederschlag und Rennen bestanden ebenfalls.

In OpenGL wurden alle sieben Nachtstarts, die Tokio-Tagesansicht, die Kartenauswahl und das Zusammenspiel mehrerer Lichtkegel geprüft. Die beiden Classic-Aufnahmen am kanadischen Start mit und ohne Polizeilicht stimmen bytegenau mit 0.0.208 überein. Die Aufnahmen und alle Originaldaten bleiben lokal.
