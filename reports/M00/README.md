# M00 · Prüfbericht vom 25.12.2026

M00 ist bestanden. `game/` enthält das eigenständige Grundprojekt mit sichtbarer Testfläche und Kamera, Debugfeld, Tastatur-/Gamepad-Aktionen, geprüftem Datenimport und eigenem Headless-Test. Die Referenz unter `probe/` und die Quelldaten unter `design/` wurden nicht geändert. Noch kein Fahrzeugcontroller.

## Umgebung

- Linux `6.14.0-37-generic`, x86_64; Intel Core i7-2600 @ 3,40 GHz.
- Godot `4.8.stable.official.6b1d9928d`, integrierter Jolt, 120 Hz.
- Renderprüfung: NVIDIA GeForce GTX 1050 Ti, NVIDIA 580.196.07, OpenGL 3.3, Compatibility, 1280 × 720.
- Python 3.12.3, nur Standardbibliothek. `python` und `godot` waren nicht im PATH. Der vorhandene Verweis `godot4-dotnet` zeigte auf eine fehlende Datei. Deshalb Python als `python3`, Godot aus dem offiziellen 4.8-stable-Archiv unter `/tmp/vollquer-tools/` verwendet. [Herkunft, Prüfsummen und Lizenzen](../../docs/Abhaengigkeiten.md).

## Befehle und Ist-Ergebnisse

Alle Befehle vom Repository-Hauptordner aus. Für diese Umgebung:

```sh
export VOLLQUER_GODOT=/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64
export XDG_CONFIG_HOME=/tmp/vollquer-config
export XDG_DATA_HOME=/tmp/vollquer-data
export XDG_CACHE_HOME=/tmp/vollquer-cache
```

| Befehl | Ergebnis | Protokoll |
| --- | --- | --- |
| `python3 tools/import_design.py` | Exit 0; `OK / Datenimport kopiert / 2 JSON-Dateien` | Bytegleichheit durch Importtests nachgewiesen |
| `python3 tools/import_design.py --check` | Exit 0; beide Kopien identisch | In Python-Tests erneut geprüft |
| `python3 -m unittest discover -s tests -v` | Exit 0; 11 Tests bestanden, davon 8 unveränderte Datenprüfungen und 3 neue Importtests; 0,010 s | [python-tests.log](python-tests.log) |
| `$VOLLQUER_GODOT --headless --path probe --script prueflauf.gd` | Exit 0; 240 Ticks, 8 Landungen, 7.680 Bodentreffer, ENet lokal | [probe.log](probe.log) |
| `$VOLLQUER_GODOT --headless --path game --editor --import` | Exit 0; keine Skript-/Importfehler | [editor-import.log](editor-import.log) |
| `$VOLLQUER_GODOT --headless --path game --script tests/headless.gd` | Exit 0; 208 Prüfungen, 0 Fehler | [game-tests.log](game-tests.log) |
| `$VOLLQUER_GODOT --headless --path game --quit-after 120` | Exit 0; konfigurierte Startszene lädt, Jolt / 120 Hz / 0 aktiv / 12 im Katalog | [main-start.log](main-start.log) |
| `$VOLLQUER_GODOT --headless --path game --script tests/headless.gd -- --car V99` | Erwarteter Exit 1; `FEHLER / Unbekannte ID 'V99' in 'cars'.` | [invalid-id.log](invalid-id.log) |
| `$VOLLQUER_GODOT --path game --script tests/capture.gd -- /home/sebastian/DEV/Vollquer/reports/M00/start.png` | Exit 0; gerenderte Aufnahme 1280 × 720 gespeichert und angesehen | [render.log](render.log), [start.png](start.png) |
| `$VOLLQUER_GODOT --headless --path game --export-pack Linux /tmp/vollquer-tools/vollquer.pck` | Exit 0; beide JSON-Dateien im Paket | [export.log](export.log) |
| `$VOLLQUER_GODOT --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer.pck --script res://tests/headless.gd` | Exit 0; dieselben 208 Prüfungen bestanden, leeres Arbeitsverzeichnis ohne Designordner | [pack-tests.log](pack-tests.log) |

`/tmp/vollquer-isolated` wurde vorher mit `mkdir -p` angelegt. PCK und Engine bleiben unter `/tmp`; sie sind keine mitgelieferten ausführbaren Builds.

Die erfolgreiche Ausgabe des In-Game-Tests:

```text
OK | Godot-Loader | Versionen, IDs, Events, Fortschritt, Credits, Teile, Cups, Kranbogen
OK | Negativfall | Unbekannte ID 'V99' in 'cars'.
OK | Negativdaten | 23 Mutationen + Wurzeltyp, fehlende Datei, JSON-Syntax
OK | Startszene | Jolt | 120 Hz | 0 Fahrzeuge aktiv | 12 im Katalog
OK | In-Game | Kamera, Debugfeld, Bodenstrahl | 120 Physikschritte
OK | M00 | 208 Prüfungen | 0 Fehler
```

## Prüfungsumfang und Fehlerbehebung

Der Loader prüft die acht Gruppen der mitgelieferten Python-Prüfung zusätzlich in GDScript: IDs/Versionen, Events und Referenzen, Starter und Kapitelpfade, Prämien, Slots/PI, Cups/Wertung, Knoten sowie Catmull-Rom-Längen. Ergänzend werden Pflichtfelder, Typen, endliche Koordinaten und bekannte Teilewirkungsschlüssel geprüft. Die 23 Mutationen verletzen diese Regeln gezielt. Fehlende Datei, kaputtes JSON und falscher Wurzeltyp werden ebenfalls abgelehnt; danach ist erneutes gültiges Laden möglich. Ein ungültiger Stand hinterlässt keine teilweise geladenen Daten. Kopien aus Abfragen überschreiben keine Serienwerte.

Der erste Loaderlauf meldete fälschlich Punkte-, Cup- und Resetlisten als abweichend: Godot unterscheidet beim Vergleich ganzer Arrays Integer von den als Float geladenen JSON-Zahlen. Numerische Listen werden jetzt nach Typprüfung elementweise numerisch verglichen. Anschließend bestanden Quellprojekt und exportiertes Paket.

Der erste Probe-/Editorlauf und der erste grafische Start stießen auf die Socket-/Anzeigesperren der Sandbox. Zusätzlich versuchte der Editor zunächst, seine Einstellungen im gesperrten Benutzer-Konfigurationsordner zu speichern. Die betroffenen Befehle wurden mit erlaubtem lokalen Zugriff sowie allen drei XDG-Verzeichnissen unter `/tmp` wiederholt. Die verlinkten Logs zeigen die erfolgreichen Wiederholungen. `probe/` wurde dafür nicht angepasst.

## Sichtprüfung und offene Nachweise

![Gerenderte M00-Testszene](start.png)

Die tatsächliche Renderaufnahme zeigt die beleuchtete Rasterfläche, drei farbige Maßkörper und das lesbare Debugfeld. Kamera, UI und Bodenstrahl wurden auch im Headless-Test geprüft. Synthetische Eingabeereignisse belegen W/RT und die zehn Tastatur-/Gamepad-Aktionen, ersetzen aber keinen physischen Gamepadtest.

Offen bleiben reale Gamepadbedienung, Windows-Start, ausführbare Client-Exporte und weitere Hardware. Kein Internet-, Fahrmodell- oder Leistungsnachweis wurde durchgeführt. Diese Nachweise sind keine behaupteten Ergebnisse von M00; der erste Fahrvergleich gehört zu M01. Ein Optionenmenü für Belegungen und Fahrverhalten sind noch nicht vorhanden.

Nächster Auftrag: [M01 · Fahrmodelle vergleichen](../../prompts/M01.md).
