# Projektstand

Vorbereitung am 25.12.2026. Die Daten- und Technikprobe wurden unter Linux mit Python und Godot 4.8-stable ausgeführt. Alle acht Datenprüfungen und der unabhängige Jolt-/ENet-Kurztest bestanden. M00 ist am 25.12.2026 abgeschlossen: Das eigenständige Grundprojekt unter `game/` wurde mit Godot 4.8-stable, Jolt und 120 Hz eingerichtet und geprüft. M01 ist ebenfalls abgeschlossen. Nächster Auftrag ist M02.

## Arbeitsliste

- [x] [M00 · Grundprojekt und Prüfläufe](prompts/M00.md)
- [x] [M01 · Fahrmodelle vergleichen](prompts/M01.md)
- [ ] [M02 · Drei Wagen und Kamera](prompts/M02.md)
- [ ] [M03 · Kranbogen bauen](prompts/M03.md)
- [ ] [M04 · Erstes vollständiges Rennen](prompts/M04.md)
- [ ] [M05 · Das erste Fahrerfeld](prompts/M05.md)
- [ ] [M06 · Kontakt, Schub und Extras](prompts/M06.md)
- [ ] [M07 · Erste Netzpartie](prompts/M07.md)
- [ ] [M08 · Online-Fahrgefühl absichern](prompts/M08.md)
- [ ] [M09 · Werkstatt und Profil](prompts/M09.md)
- [ ] [M10 · Erstes Storykapitel](prompts/M10.md)
- [ ] [M11 · Editor und Validierung](prompts/M11.md)
- [ ] [M12 · Stadt und Fuhrpark ausbauen](prompts/M12.md)
- [ ] [M13 · Die Nachtschicht abschließen](prompts/M13.md)
- [ ] [M14 · Meisterschaften](prompts/M14.md)
- [ ] [M15 · Private Lobbys und Kurstausch](prompts/M15.md)
- [ ] [M16 · Inszenierung und Bedienbarkeit](prompts/M16.md)
- [ ] [M17 · Veröffentlichungsprüfung](prompts/M17.md)

## Nachweise je Auftrag

Datum und Version, geänderte Dateien, Startbefehl, Testbefehle samt Ergebnis, offene Praxistests, getroffene Entscheidungen und nächster Schritt. Nur bestandene Aufträge abhaken.


## M00 · Abgeschlossen am 25.12.2026

**Version und Ergebnis:** Godot `4.8.stable.official.6b1d9928d`, Jolt aktiv, 120 Hz. Die konfigurierte Startszene lädt fehlerfrei. Ungültige IDs werden verständlich abgelehnt. Alle M00-Abnahmekriterien bestanden. [Vollständiger Prüfbericht mit Befehlen, Ist-Ausgaben und Renderaufnahme](reports/M00/README.md).

**Geänderte/neu angelegte Dateien:**

- `game/project.godot`, `game/scenes/start.tscn`: eigenes Spielprojekt, Jolt/120 Hz, Eingaben, Startszene.
- `game/scripts/start.gd`, `runtime_check.gd`, `design_data.gd` sowie zugehörige `.gd.uid`-Dateien: sichtbare Testfläche, Kamera, Debugfeld, Laufzeitprüfung und validierter Datenloader.
- `game/data/katalog.json`, `game/data/kranbogen.json`, `tools/import_design.py`: bytegleiche, reproduzierbare Kopien der unveränderten Designquellen unter `res://data/`.
- `game/tests/headless.gd`, `capture.gd`, zugehörige `.gd.uid` und `invalid.json`: In-Game-Test, Daten-Negativfälle und Renderprüfung; `tests/test_import.py`: Importtests.
- `game/export_presets.cfg`: Linux-Paketprüfung mit expliziter JSON-Aufnahme; `game/README.md`: Start, Import und Tests.
- `docs/Abhaengigkeiten.md`, `docs/licenses/Godot-LICENSE.txt`, `Godot-COPYRIGHT.txt`: Engine-Version, Herkunft, Prüfsummen und Lizenztexte.
- `reports/M00/`: Prüfbericht, neun Textprotokolle und `start.png`; `.gitignore`: Godot-/Python-Caches; `README.md` und `STATUS.md`: aktueller Einstieg und Übergabe.

Bestehende Änderungen wurden erhalten. `probe/`, `design/`, die ursprünglichen acht Datenprüfungen und die Auftragsdateien bleiben inhaltlich unverändert. Keine Fahrzeugbibliothek und keine fremden Medien übernommen.

**Startbefehl vom Hauptordner:**

```sh
python3 tools/import_design.py
/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64 --path game
```

Die Test-Engine liegt temporär unter `/tmp`; für dauerhafte Nutzung Godot 4.8-stable bereitstellen. Mit Godot im PATH lautet der Start `godot --path game`. Die zehn Aktionen aus Spielkonzept 04 sind in der Input Map hinterlegt. Esc beendet die Testszene.

**Tatsächlich ausgeführte Prüfungen:**

- Python: `python3 -m unittest discover -s tests -v` → 11/11 bestanden (8 vorhandene, 3 neue).
- Unabhängige Probe: `godot --headless --path probe --script prueflauf.gd` → Exit 0, 240 Ticks, 8 Landungen, 7.680 Bodentreffer, ENet lokal.
- Spiel: `godot --headless --path game --script tests/headless.gd` → 208 Prüfungen, 0 Fehler, einschließlich 23 Datenmutationen, defektem JSON, fehlender Datei, Eingaben, Kamera, Debugfeld und Bodenkollision.
- Negativaufruf mit `-- --car V99` → erwarteter Exit 1 und Meldung mit unbekannter ID.
- Direkter Headless-Start mit `--quit-after 120` sowie Editorimport → Exit 0, keine Fehler.
- Grafikstart und tatsächliche Sichtprüfung der gespeicherten Aufnahme → Testfläche/Debugfeld bei 1280 × 720 sichtbar, GTX 1050 Ti / OpenGL Compatibility.
- PCK-Export und Start aus leerem `/tmp/vollquer-isolated` → dieselben 208 Prüfungen bestanden; Daten benötigen keinen Zugriff auf `design/`.

Hier wurde `godot` durch den oben angegebenen vollständigen Engine-Pfad ersetzt. Die XDG-Konfigurations-, Daten- und Cacheverzeichnisse lagen für die abschließenden Editor-/Grafik-/Paketprüfungen unter `/tmp`. Lokale UDP-/Editor-/Anzeigezugriffe wurden nach Sandboxfehlern mit erlaubtem Zugriff erneut erfolgreich ausgeführt. Ein anfangs fehlerhafter numerischer Arrayvergleich im Loader wurde korrigiert und erneut getestet. Details und tatsächliche Ausgaben stehen im Prüfbericht.

**Offene Praxistests/Grenzen:** Physisches Gamepad, Windows-Start, eigenständige Client-Exporte und weitere Hardware wurden nicht geprüft. Keine Fahrmodell-, Internet- oder Leistungsmessung. Noch kein Fahrzeugcontroller und kein Optionenmenü; Eingaben vorerst im Godot-Projekt umbelegbar. Die unabhängige Probe ist kein Fahrmodellnachweis.

**Entscheidung und nächster Auftrag:** M00 beendet. Als Nächstes [M01 · Fahrmodelle vergleichen](prompts/M01.md); noch keine Fahrzeugbibliothek ausgewählt.

## M01 · 25.12.2026 · Version 0.0.2

Der Kiesel 73 fährt mit beiden Radmodellen. Start vom Hauptordner mit `godot --path game` oder `/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64 --path game`. Die Tasten 1–4 wählen Asphalt, Schotter, Kreisbahn und Rampe. Tab wechselt das Fahrmodell. Der [Prüfbericht](reports/M01/README.md) enthält die vollständigen Testbefehle, [Messwerte](reports/M01/results.md) und [Rohdaten](reports/M01/runs.log).

**Entscheidung.** Easy ist wegen des kleineren Integrationsumfangs und der geringen Sprintstreuung der Standard für M02. Advanced bleibt als Gegenprobe verfügbar. Beide nutzen den eigenen Antrieb und ihre jeweiligen Aufhängungs- und Reifenmodule mit identischen Eingaben. Godot 4.8.stable.official.6b1d9928d, Jolt, 120 Hz, 860 kg, Frontantrieb.

**Ergebnisse.** Je zehn Wiederholungen von fünf Manövern mit einem und acht Wagen für zwei Modelle ergaben 200 bestandene Läufe. Easy / Advanced erreichten 100 km/h im Median in 7,750 / 8,475 s. Die Bremswege betrugen 46,24 / 58,48 m auf Asphalt und 73,09 / 90,07 m auf Schotter. Effektiver Kreisradius 31,97 / 16,14 m. Median der p95-Controllerzeit im Sprint mit acht Wagen 0,863 / 0,925 ms. Keine Abweichung von Sprint und Asphaltbremsung bei simulierten 30, 60 und 144 FPS.

- `python3 -m unittest discover -s tests -v` bestand mit 11 Tests.
- `godot --headless --path probe --script prueflauf.gd` bestand mit 240 Ticks, acht Landungen, 7.680 Treffern und lokalem ENet.
- `godot --headless --path game --fixed-fps 60 --script tests/headless.gd` bestand mit 218 Prüfungen im Projekt und im exportierten PCK, einschließlich Fahren, Rücksetzen, Transfer und Ablehnung eines ungültigen Gangs oder falschen Modells.
- `godot --headless --path game --fixed-fps 30 --script tests/compare.gd` bestand ebenso wie die Auswertung über `python3 tools/compare_results.py`. Direkter Headless-Start und [Renderaufnahme](reports/M01/start.png) geprüft.

**Dateien.** Neu sind `game/drive/{kiesel,yard,visuals}.gd`, die Module und Lizenzen in `game/vendor/{easy,advanced}/`, `game/tests/compare.gd`, die zugehörigen UIDs, `tools/compare_results.py` und `reports/M01/`. Angepasst wurden `game/scripts/start.gd`, `game/tests/headless.gd`, `game/export_presets.cfg`, beide README-Dateien, `docs/Abhaengigkeiten.md` und `STATUS.md`. Der bisher lokale M00-Projektstand wird als Grundlage mitgeführt. Die Quelldaten und die Referenzprobe bleiben unverändert.

**Offen.** Physische Gamepad- und menschliche Fahrtests, Windows, reale Bildraten auf Zielhardware und Internetbetrieb sind nicht nachgewiesen. Die Lastmessung isoliert die Wagen ohne gegenseitige Kontakte. Der nächste Auftrag ist [M02 · Drei Wagen und Kamera](prompts/M02.md).
