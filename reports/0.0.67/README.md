# 0.0.67 · Pausenmenü im Einzelspiel

Mit **Esc** oder **P** hältst du das Rennen an. **↑** und **↓** wechseln zwischen „Weiter“, „Neustart“, „Beenden“ und „CD-Titel“. Mit **Enter** wählst du einen Eintrag. Esc oder P setzt die Fahrt auch direkt fort. Die Minimap bleibt sichtbar.

| Aktion in der Pause | Tastatur | Controller |
| --- | --- | --- |
| Zeile wechseln | ↑ oder ↓ | Steuerkreuz oben oder unten |
| Auswählen | Enter | A |
| Neustart oder Beenden bestätigen | J | A |
| Rückfrage abbrechen | N oder Esc | B |
| CD-Anzeige umstellen | ← oder → | Steuerkreuz links oder rechts |

Die bisherigen Godot-Kürzel **R** und **8** öffnen nun die jeweilige Rückfrage. Bei einem bestätigten Neustart in der Meisterschaft verschwindet ein Reifen. Sind alle drei Versuche verbraucht, wird „Neustart“ grau und die Auswahl überspringt die Zeile in beiden Richtungen. Der geteilte Bildschirm behält sein eigenes Pausenmenü.

## Vergleich mit dem deutschen Windows-Spiel

In einer isolierten Kopie auf Kanada wurden Einzelrennen, Meisterschaft, Zeitrennen und Verfolgermodus per Tastatur unterbrochen. Im Einzelrennen stand die Uhr bei 2,818 Sekunden. Die Position des Busses blieb während sämtlicher Auswahlwechsel gleich. In der Meisterschaft wurden auf derselben Strecke drei Neustarts mit J bestätigt. Die verbleibenden Versuche fielen dabei von drei auf null. In Zeitrennen und Verfolgermodus führte N aus der Rückfrage zurück zu „Neustart“.

- Der [Importer](../../tools/import_overlay.py) setzt die vier Zeilen aus den Schriftdateien in `Baltazar/data`, deutschen Texten aus `Blei_win.exe` und den Rahmen in `menubkg.dat` zusammen. Für den blauen Rahmen gelten acht Ersetzungen von Farbwerten aus der Routine bei `0x401000`. Das lokale Format VQP8 erweitert die Grafik um drei Varianten und zwei Rückfragen. Ältere Projekte behalten eine Textansicht.
- Die [Anzeige](../../game/tracks/results.gd) folgt den Bildpositionen bei `0x4383f0` und `0x4388c0`. Die Schaltflächen liegen im Abstand von 19 Bildpunkten. Die Reifen aus `N_sysgfx.pic` stehen hier 26 Bildpunkte auseinander.
- Die [Eingabe](../../game/tracks/competition.gd) folgt der Auswahl ab `0x42156e` und den Rückfragen ab `0x4211e7`. Erst die Bestätigung verbraucht bei `0x421a44` einen Versuch. Im Versuch ohne Audio-CD wechselte das Windows-Spiel zwischen „Normal“ und „Zufällig“. Godot übernimmt diese Auswahl für die laufende Sitzung. Eine Musikwiedergabe ist nicht enthalten.
- Die [Fahransicht](../../game/tracks/drive.gd) behält beim Anhalten die Instrumente und die Kamera bei. Jolt konnte nach dem Tastendruck noch den letzten Physikschritt melden. Die Rennlogik hält nun die gespeicherte Fahrzeugpose fest und setzt die Fahrt mit der ursprünglichen Geschwindigkeit und Drehbewegung fort.

## Prüfungen

14 Menübilder mit je 320 × 100 Palettenwerten und die beiden Rückfragen mit je 320 × 24 Werten stimmten mit den internen Windows-Bildern überein. In elf gerenderten Godot-Ansichten bei 1280 × 720 stimmten alle 111.062 geprüften deckenden Menüpixel. Das belegt die Einblendungen. Halbtransparente Ränder und die 3D-Szene sind vom Farbvergleich ausgenommen. Bei der Navigation zwischen den vier Zeilen und den CD-Einstellungen blieb das Bild außerhalb des Menüs unverändert.

Der [Fahrtest](../../game/tests/competition.gd) prüft die Unterbrechung während der Beschleunigung. Die [Meisterschaft](../../game/tests/championship.gd) prüft auch die Pause unmittelbar nach dem Start, die Rückfragen und die gesperrte Auswahl. Der [Streckentest](../../game/tests/traffic.gd) prüft den Zug vor Grün und während der Fahrt. Für die [Controllerprüfung](../../game/tests/native.gd) wurden Eingabeereignisse simuliert. Ein physischer Controller und die Tonwiedergabe wurden nicht separat getestet.

75 Python-Tests und 20 Godot-Prüfungen im neu erzeugten Projekt bestanden. Fünf Prüfungen liefen zusätzlich mit Grafik und acht im bearbeitbaren Projekt. Die zwölf geänderten Projektdateien und die Instrumentenressource stimmen in beiden Projekten und im geprüften ZIP überein.

Die Originaldateien, Testbilder und konvertierten Spielressourcen bleiben lokal.
