# Vollquer mit F5 starten (Linux)

Öffne den Repository-Ordner in VS Code und klicke eine gespeicherte Datei an.
Drücke **F5** mit der Konfiguration **Vollquer – aktuelles Spiel**. **Umschalt+F5** beendet das Spiel.

- Für den aktuellen Quellstand öffne `game/project.godot` oder eine Datei unter `game/`. Auch andere Projektdateien wie `.gitignore` starten diesen Stand.
- Für einen bestimmten lokalen Build öffne dessen `build/Klassik-Godot-…/project.godot` oder eine Datei darin.

Der Start benötigt Python 3, Godot Tools und Godot 4.8 unter `~/.local/bin/godot4.8`.
Für den Quellstand verknüpft die Startaufgabe die Dateien aus `game/` mit dem höchsten vollständig importierten nummerierten Build oder ersatzweise `build/Klassik-Godot/`.
Der dafür reservierte Ordner `build/Klassik-Godot-F5/` wird bei jedem Start aktualisiert. Bearbeite die Quellen direkt unter `game/`.
