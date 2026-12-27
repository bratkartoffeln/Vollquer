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

Godot 4.8 und der Python-Importer sind enthalten. Das Setup benötigt keine Administratorrechte und keine Internetverbindung. Originalspieldaten und CD-Musik sind nicht enthalten. Die Originaldateien werden nur gelesen. Für die optionale Musik kannst du eigene Dateien `Track02.mp3` bis `Track07.mp3` in den erzeugten Ordner `Spiel\Music` kopieren.

Mit den Pfeiltasten lenkst du und gibst Gas. **Shift** zündet den Turbo, **Leertaste** zieht die Handbremse und **R** setzt den Wagen zurück.

## Anpassen und Entfernen

Unter `%LOCALAPPDATA%\Programs\Vollquer Classic\` findest du im Versionsordner das Importprotokoll `Import.log`, die Godot-Anwendung und das editierbare Projekt `Spiel\project.godot`. Die Anleitung steht in `Spiel\README.md`. Sichere deine Änderungen und hinzugefügte Musik vor der Deinstallation über die Windows-Einstellungen. Sie entfernt den gesamten Ordner `Spiel` dieser Version. Spielstände bleiben erhalten.
