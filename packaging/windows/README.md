## Vollquer Classic 0.0.371

Das Windows-Setup enthält die Varianten **Classic und Eigen** mit acht Strecken und elf Fahrzeugen. Unter **Optionen → Spiel-Optionen → Variante** wechselst du zwischen beiden. Für Fahrten auf der Thüringen-Karte mit Navigation gibt es das eigenständige Projekt [Vollquer-World](https://github.com/bratkartoffeln/Vollquer-World).

## Installation für Windows 10 und 11 (x64)

1. Lade die Datei **Vollquer-Classic-…-Windows-x64.exe** unter Assets herunter. Die Datei mit der Endung .sha256 enthält die zugehörige Prüfsumme. Der Installer ist nicht digital signiert.
2. Starte das Setup und wähle den entpackten Ordner deiner eigenen Windows-Fassung von **Bleifuss Fun** mit `Blei_win.exe`, `CARS`, `LEVELS` und allen weiteren Spieldateien. Andere Ausgaben wurden nicht geprüft.
3. Warte, bis die lokale Konvertierung und der Spieltest abgeschlossen sind. Das kann mehrere Minuten dauern. Starte Vollquer Classic über das Startmenü.

### Wohin mit der Original-CD?

Der Speicherort ist frei wählbar. Falls die CD bereits die vollständigen entpackten Spieldaten enthält, kopiere sie beispielsweise nach `C:\Spiele\Bleifuss Fun`. Bei einer Installations-CD installiere zuerst das Original. So sollte der im Setup ausgewählte Ordner aussehen.

```text
C:\Spiele\Bleifuss Fun\
  Blei_win.exe
  CARS\
  LEVELS\
  Baltazar\
  GENERAL\
  fonts\
  … weitere Originaldateien
```

Wähle den Ordner, in dem die EXE direkt liegt. Nach erfolgreichem Import läuft Vollquer unabhängig vom Quellordner. Bewahre die Originale für spätere Installationen auf.

Godot 4.8 und der Python-Importer sind enthalten. Das Setup benötigt keine Administratorrechte und keine Internetverbindung. Originalspieldaten und CD-Musik sind nicht enthalten. Die Originaldateien werden nur gelesen.

### Farben und Transparenz ab 0.0.186

Die deutsche CD enthält die Streckenpaletten, aber keine vorberechneten `LEVELS\*conv.tab`. Das Setup erzeugt fehlende Tabellen im importierten Projekt. Der Installationstest prüft für jede Strecke die Schattierung und das Instrumentenglas. Wurde eine ältere Version ohne diese Tabellen installiert, installiere die aktuelle Version aus derselben CD-Kopie. Die alte Installation bleibt unverändert.

### Musik für alle Versionen ab 0.0.185

Kopiere deine eigenen Dateien **Track02.mp3 bis Track07.mp3** einmalig in diesen Ordner. Den Pfad kannst du direkt im Explorer öffnen.

```text
%LOCALAPPDATA%\Programs\Vollquer Classic\Music
```

Starte das Spiel nach dem Kopieren neu. Die Deinstallation lässt diesen Ordner bestehen. Fehlt ein Titel, prüft das Spiel auch den bisherigen Ordner `Spiel\Music` der gestarteten Version.

Beim Umstieg von 0.0.183 installiere die neue Version zuerst. Das Setup kopiert fehlende Titel aus `0.0.183\Spiel\Music` und lässt vorhandene Dateien sowie die Originale unangetastet. Prüfe den gemeinsamen Ordner, bevor du die alte Version entfernst.

Mit den Pfeiltasten lenkst du und gibst Gas. **Shift** zündet den Turbo, **Leertaste** zieht die Handbremse und **R** setzt den Wagen zurück.

## Anpassen und Entfernen

Unter `%LOCALAPPDATA%\Programs\Vollquer Classic\` findest du im Versionsordner das Importprotokoll `Import.log`, die Godot-Anwendung und das editierbare Projekt `Spiel\project.godot`. Die Anleitung steht in `Spiel\README.md`. Sichere deine Änderungen und hinzugefügte Musik vor der Deinstallation über die Windows-Einstellungen. Sie entfernt den gesamten Ordner `Spiel` dieser Version. Spielstände bleiben erhalten.
