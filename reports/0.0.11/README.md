# 0.0.11 · Freie Fahrt auf sieben importierten Strecken

Am 26.12.2026 unter Linux mit Godot 4.8, Jolt bei 120 Hz und OpenGL-Kompatibilitätsrenderer geprüft. [Start und Bedienung](../../game/README.md#strecken-importieren)

## Import

Der Konverter liest einzelne reguläre Archiveinträge ohne Entpacken. Als Orientierung für das Binärlayout der Platzierungen, Meshes und Farben diente [Ignition-Tools von Luke Benstead](https://github.com/Kazade/Ignition-Tools/blob/master/io_scene_ignition.py). Der eigene Python-Importer kombiniert diese Daten mit Abschnittskanten aus TRI und Texturseiten aus TEX. Das Archiv, VQT-Dateien, Bilder und die private Linux-Demo bleiben lokal.

Die Darstellung nutzt ein statisches Mesh und einen Texturatlas je Kurs. Ein Ausschnitt in verdeckenden Flächen macht den Wagen unter Brücken sichtbar. Ein Maßstab von 0,045 m pro horizontaler Einheit und 0,021 m pro Höheneinheit flacht Steigungen für die Vollquer-Fahrzeuge ab. Fahrbahndreiecke, seitliche Begrenzungen und Absprungstellen werden aus Abschnittstypen, Kanten und Oberflächen abgeleitet. Fünf große Lücken erhalten eine Sprunghilfe mit vorgegebener Flugbahn. Rücksetzpunkte liegen innerhalb eines Fahrbahndreiecks.

| Strecke | Fahrbahndreiecke | Rücksetzpunkte | Große Sprünge |
| --- | ---: | ---: | ---: |
| Kanada | 1.256 | 186 | 2 |
| USA | 508 | 166 | 1 |
| Karibik | 990 | 232 | 0 |
| Brasilien | 598 | 223 | 1 |
| Österreich | 1.377 | 250 | 0 |
| Island | 639 | 191 | 0 |
| Japan | 1.214 | 247 | 1 |

## Prüfung

```sh
python3 -m unittest discover -s tests -v
python3 tools/import_design.py --check
python3 tools/import_levels.py ~/Downloads/LEVELS.tar.gz
godot --headless --path game --fixed-fps 15 --script tests/tracks.gd
```

- 19 Python-Tests bestanden. Die Importtests verwenden künstliche Daten und prüfen unter anderem abgeschnittene Dateien und den Erhalt bisheriger Ausgaben bei fehlerhafter Eingabe.
- Mit allen sieben lokalen Kursen bestanden Start, Beschleunigung, Kartenwechsel, Absturz und automatische Rückkehr. Alle 1.495 Rücksetzpunkte trafen bei der Strahlprüfung eine Fahrbahn. Die fünf Sprünge wurden jeweils aus acht Metern Entfernung mit 22 m/s angefahren. Nach der Landung hatten alle vier Räder Bodenkontakt. Die kanadische Unterführung wurde auf beiden Ebenen per Strahl und auf der unteren Ebene mit dem Fahrzeug geprüft.
- Der Test lief im Projekt mit und ohne Grafik sowie im entpackten Linux-Paket ohne Grafik. Die Kontrollbilder zeigen Startbereiche, Karte und Unterführung. Die bisherigen Prüfungen M00 bis M06 und das Arcade-Rennen über drei Runden bestanden.
- Eine komplette Runde über jede Streckenvariante wurde nicht geprüft. An Gabelungen, in steilen Passagen und bei der Zuordnung von Dekorationen sind Abweichungen möglich. Die Freifahrt nutzt die drei Vollquer-Wagen. Gegner, Rundenlogik, Streckenanimationen und bewegliche Hindernisse der Vorlage fehlen.
