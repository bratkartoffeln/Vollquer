# Vollquer · Drei Wagen und Kamera · M02

Starte das Spiel vom Hauptordner mit `godot --path game`. W/S geben Gas und bremsen, A/D lenken. Alternativ funktionieren die Pfeiltasten oder RT/LT und der linke Stick. Die Leertaste zieht die Handbremse. Halte R für 0,7 s zum Rücksetzen. Halte S oder LT unter 2 km/h für 0,35 s zum Rückwärtsfahren. Vor dem Vorwärtsfahren beide Pedale lösen. Q oder LB zeigt den Rückblick. Esc oder Menü pausiert die Fahrt.

| Taste | Station |
| --- | --- |
| 1 | Asphaltgerade |
| 2 | Schottergerade |
| 3 | Kreisbahn, links einlenken |
| 4 | Anlauf zur Rampe |
| 5 | Markierte Acht mit zwei unterschiedlich schnellen Bögen |
| F1 / F2 / F3 | Kiesel 73 (Front), Kranich S (Heck), Wildling (Allrad) |
| F4 | Radwerte gemeinsam ein- und ausblenden |
| F5 / F6 / F7 / F8 | Einzelrad vorne links, vorne rechts, hinten links oder hinten rechts |
| Tab | Zwischen Easy und Advanced wechseln und am gewählten Start neu beginnen |

Im [Pausenmenü](../reports/M02/belegung.png) wählst du für eine Aktion das Feld unter Tastatur oder Gamepad und drückst die neue Taste oder bewegst die Achse. Esc bricht eine Zuweisung ab. Die Prüfstandstasten bleiben reserviert. Standard setzt die Belegungen und Hilfen zurück. Das Spiel speichert die Änderungen in `user://controls.cfg`. Über „Beenden“ schließt du das Spiel.

ABS, Traktionskontrolle und Gegenlenkhilfe sind anfangs eingeschaltet. Auto-Gas und Nordkamera sind optional. Die Totzone ist von 0 bis 40 % einstellbar. Die Radwerte zeigen Radlast in Newton, Längsschlupf und Radumdrehungen pro Minute. Die Aktionen Schub und Extra sind für M06 reserviert. [Messprotokoll und Kurvenaufnahmen](../reports/M02/README.md).

Der Kiesel 73 startet mit Easy. Die Anzeige nennt Modell, Geschwindigkeit, Gang, Drehzahl und Radkontakte. Für den [Vergleich](../reports/M01/README.md) laufen beide Kandidaten unter Godot 4.8-stable mit Jolt und 120 festen Physikschritten je Sekunde. Die zusätzlichen Manöver lassen sich mit `godot --headless --path game --fixed-fps 30 --script tests/compare.gd -- --quick` prüfen.

Vom Repository-Hauptordner aus, Godot 4.8-stable als `godot` im PATH:

```sh
python3 tools/import_design.py
python3 tools/import_design.py --check
godot --path game
```

In der hier geprüften Umgebung liegt Godot unter `/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64`. Alternativ diesen Pfad anstelle von `godot` verwenden. `/tmp` ist temporär; bei Bedarf dieselbe Version aus dem [offiziellen Archiv](https://godotengine.org/download/archive/4.8-stable/) bereitstellen. Auf Windows Python 3.10+ über `py -3` und den vollständigen Godot-Konsolenpfad verwenden.

`game/project.godot` kann direkt im Editor geöffnet werden. Die zehn benannten Aktionen aus Spielkonzept 04 sind in der Input Map mit Tastatur und Gamepad hinterlegt (8 % Totzone).

## Daten

`design/katalog.json` und `design/kranbogen.json` sind die Quellen. `tools/import_design.py` kopiert beide bytegleich nach `game/data/`; `--check` beendet sich bei einer fehlenden/veralteten Kopie mit Fehler und nennt den Reparaturbefehl. Die Kopien sind versionierbar. Der Godot-Loader liest ausschließlich `res://data/`, prüft Struktur, Version, IDs, Referenzen, Fortschritt, Prämien, Teile, Cups und Streckengeometrie. Ein Fehler verwirft den gesamten geladenen Stand. Abfragen und PI-Aufbau liefern verständliche Fehler für unbekannte IDs und doppelt belegte Slots.

## Prüfen

```sh
python3 -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --script tests/headless.gd
godot --headless --path game --quit-after 120
# Absichtlich Exitcode 1, mit Fehlermeldung zu V99:
godot --headless --path game --script tests/headless.gd -- --car V99
```

Der In-Game-Prüflauf lädt dieselbe Startszene, prüft 120 Physikschritte, Bodenkollision, Kamera, Debugfeld, Eingaben und 23 Datenmutationen sowie fehlende/fehlerhafte Dateien. Die Referenz unter `probe/` bleibt unabhängig und benötigt lokales UDP auf 127.0.0.1.

Optional mit verfügbarer Grafikanzeige eine Prüfaufnahme speichern:

```sh
godot --path game --script tests/capture.gd -- /tmp/vollquer-start.png
```

## Paketprüfung

Das Preset `Linux` nimmt JSON ausdrücklich mit und enthält die beiden MIT-Lizenzen der Radmodelle. Ein PCK ist ein Daten-/Skriptpaket und benötigt weiterhin Godot zum Starten. Für diese Prüfung sind keine Exportvorlagen erforderlich:

```sh
godot --headless --path game --export-pack Linux /tmp/vollquer.pck
mkdir -p /tmp/vollquer-isolated
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer.pck --script res://tests/headless.gd
```

Dadurch läuft der vollständige Test aus einem ansonsten leeren Verzeichnis, ohne `design/` neben dem Spiel. Ausführbare Windows-/Linux-Exporte und reale Gamepadbedienung sind noch offen. Der [M02-Prüfbericht](../reports/M02/README.md) enthält die aktuellen Tests und Aufnahmen. [Abhängigkeiten und Lizenzen](../docs/Abhaengigkeiten.md).
