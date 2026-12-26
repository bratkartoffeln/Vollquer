# 0.0.15 · Klassik in Godot

## Einstieg

Das lokale Projekt liegt unter `build/Klassik-Godot/project.godot`. Die ZIP enthält dieselben bearbeitbaren Quelldateien ohne Editorcache. Godot 4.8 importiert die Medien beim ersten Öffnen. F5 startet das Spiel. Die [Anleitung](../../game/classic/README.md) liegt auch im Projekt. Die vorhandenen Windows-Kopien und das bisherige Vollquer-Projekt bleiben getrennt.

```sh
python3 tools/godot_classic.py /pfad/zu/godot --source ~/Downloads/BLEIFUSS.FUN.tar.gz --zip
```

Ohne `--source` liest der Konverter die lokale Klassik-Kopie. Ein vorhandenes Ziel bleibt erhalten. Bei einem zweiten Import mit `--output` einen neuen Ordner wählen.

## Was wird konvertiert?

- Die sieben Streckenszenen enthalten Terrain, Materialien, Kollisionsformen, bewegliche Objekte, Fahr- und Rücksetzpfade, Start- und Sprungmarken sowie Nebelquellen. Die Bewegungsbahnen sind als relative Curve3D-Ressourcen an Path3D-Knoten gespeichert.
- Elf Fahrzeugszenen enthalten je fünf Meshknoten sowie exportierte Eigenschaften für Fahrwerte, Kennlinien und Motorsamples. Die mitgelieferten Wellenformen und GF1-Samples werden zu 22 WAV-Dateien. Die ursprüngliche Zuordnung folgt der Fahrzeugreihenfolge in der Windows-Version. Die Mischung ist eine eigene Umsetzung.
- Das Hauptmenü verwendet konvertierte Schriften, Schaltflächen, Wagen- und Streckentafeln sowie Geräusche. Die Vorschau zeigt die tatsächlichen 3D-Modelle. Die Regeln, die Gegner, die Effekte und die Bedienung sind GDScript. Die vier Einzelspielermodi, Freifahrt und das lokale Duell laufen ohne Windows-Engine.
- Die Windows-Datei wird beim Konvertieren nur für die numerischen Fahrtabellen gelesen. Im Projekt und in der ZIP liegen keine EXE, DLL oder VQ-Zwischendateien. Die lokalen Medien bleiben aus dem Git-Repository ausgeschlossen.

## Grenzen

Die ursprüngliche Engine liegt als Binärprogramm vor. Die neue Spiellogik ist eine Nachimplementierung. Fahrgefühl, KI, Menüablauf, Effekte und Freischaltungen können abweichen. Die historische Fahrzeugtafel ist ein Bild. Die im Inspektor gesetzten Werte gelten im Rennen. Das lokale Duell nutzt zwei Ansichten, gemeinsame Zeit und vereinfachte Fahrzeugkontakte. Kleinteile und Wettereffekte werden je Ansicht berechnet. Netzwerkspiel, CD-Musik, sämtliche Originaloptionen und das alte Spielstandsformat sind nicht umgesetzt.

## Prüfungen

33 Python-Tests. Godot 4.8 mit Jolt und OpenGL. Der Test native prüft Menü, Auswahl, Anfahren, alle gespiegelten Starts, elf Wagen, Duellpause, Duellziel sowie F6 für eine Strecke und einen Wagen. Das Duell wurde mit gesetzten Testgeschwindigkeiten geprüft. Ein Fahrtest mit zwei Personen steht aus. Die Menüs, die Fahrt und beide Ansichten wurden zusätzlich gerendert.

Die ZIP wurde frisch entpackt, importiert und als Linux-PCK exportiert. Im Export liefen native, competition, hazards und fleet ohne Fehler. In einer separaten Kopie wurden der Fahrzeugname, die Masse, das Tempo, der Turbo und der Startpunkt geändert und im Spiel geprüft. Die bisherigen Tests competition, hazards, fleet und tracks liefen auch im ursprünglichen Projekt.
