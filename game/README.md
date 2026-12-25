# Vollquer · Das erste Fahrerfeld · M05

Öffne mit `godot --path game -- --rennen` das [Rennmenü](../reports/M05/auswahl.png). Aus der freien Fahrt kommst du mit **8** dorthin. ↑ und ↓ wählen die Zeile, ← und → ändern den Wert. Alternativ klickst du auf einen Wert, um weiterzuschalten. **Enter** startet den Lauf mit einer bis neun Runden.

- **Club** ist mit drei Runden voreingestellt. Du startest vorne links gegen sieben Gegner. Die Kamera zeigt zuerst alle acht Wagen und markiert deinen mit „DU“. Die Platzierung steht links oben. Nach dem ersten Zieleinlauf hast du noch höchstens 30 Sekunden. Wer dann noch unterwegs ist, erscheint als DNF in der [Ergebnistabelle](../reports/M05/ziel.png).
- **Zeitfahrt** beginnt direkt an der Messlinie. Eine Rücksetzung macht die aktuelle Runde ungültig. Der türkisfarbene Geist deiner besten gültigen Runde hat keine Kollision. Er wird lokal in `user://ghost-*.bin` für die Kursversion, Richtung, Regeln, Wagen, Radmodell und Fahrhilfen gespeichert.
- **Einzelrennen** beginnt auf Startplatz 1. Die Uhr läuft ab Grün. Die erste Querung der Ziellinie zählt noch keine Runde. Hier fährst du allein.
- Passiere K1 bis K4 in der angezeigten Richtung und fahre dann durchs Ziel. Zwischen K2 und K3 kannst du jede Runde neu wählen. Ein verpasstes Pflichttor führt zurück zum letzten bestätigten Anker. Bei einer Rücksetzung stehst du 1,5 s bei laufender Uhr.
- **Enter** startet erneut. Mit **8** wechselst du zur Auswahl. Esc pausiert während der Fahrt und führt aus Auswahl oder Ergebnis zurück zur freien Fahrt. Fahrhilfen, die du im Rennen änderst, gelten ab dem nächsten Start. Das Radmodell wählst du vor dem Lauf in der freien Fahrt mit Tab.

[Prüfbericht, Feldrennen und Bilder](../reports/M05/README.md)

## Freie Fahrt und Bedienung

Starte das Spiel vom Hauptordner mit `godot --path game`. W/S geben Gas und bremsen, A/D lenken. Alternativ funktionieren die Pfeiltasten oder RT/LT und der linke Stick. Die Leertaste zieht die Handbremse. Halte R für 0,7 s zum Rücksetzen. Halte S oder LT unter 2 km/h für 0,35 s zum Rückwärtsfahren. Vor dem Vorwärtsfahren beide Pedale lösen. Q oder LB zeigt den Rückblick. Esc oder Menü pausiert die Fahrt.

| Taste | Station |
| --- | --- |
| 1 | Asphaltgerade |
| 2 | Schottergerade |
| 3 | Kreisbahn, links einlenken |
| 4 | Anlauf zur Rampe |
| 5 | Markierte Acht mit zwei unterschiedlich schnellen Bögen |
| 6 / 7 | Kranbogen in Normal- oder Gegenrichtung, Neustart auf Platz 1 |
| 8 | Rennmenü mit Club, Zeitfahrt und Einzelrennen |
| F9 | Auf dem Kranbogen die Torebenen, den Bodenbelag und die Streckentangente zeigen |
| F1 / F2 / F3 | Kiesel 73 (Front), Kranich S (Heck), Wildling (Allrad) |
| F4 | Radwerte gemeinsam ein- und ausblenden |
| F5 / F6 / F7 / F8 | Einzelrad vorne links, vorne rechts, hinten links oder hinten rechts |
| Tab | Zwischen Easy und Advanced wechseln und am gewählten Start neu beginnen |

Direkt auf die Strecke kommst du mit `godot --path game -- --kranbogen`. Fahre unter dem gelben Portalkran durch K1 und K2. In Normalrichtung geht es links durch den Gießhof und rechts zur Werkhalle. In Gegenrichtung sind die Seiten vertauscht. Vor K3 treffen sich die Wege, nach K4 kommst du zurück zum Kran. Die Tasten 6 und 7 starten eine freie Testfahrt ohne Rundenwertung oder Reparatur. [Bilder und Streckenprüfung](../reports/M03/README.md)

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

## Kurven und Leitplanken ab 0.0.5

Die Lenkung reagiert schneller und die Reifen bauen in der Kurve mehr Seitenkraft auf. Die Handbremse löst diese zusätzliche Führung. Bei starkem Ausbrechen unterstützt die Gegenlenkhilfe. Unter Last reduziert die Traktionskontrolle dann vor allem beim Kranich die Antriebskraft. Beide Hilfen lassen sich im Pausenmenü einzeln abschalten.

Bei einem Streifkontakt gleitet der Wagen an der Bande entlang. Lenke wieder auf die Fahrbahn. Nach einem Frontalstopp gib Gas und lenke in die gewünschte Richtung. Wenn du gerade vor der Bande stehst und keine Richtung vorgibst, hilft der Wagen beim Eindrehen in Kursrichtung. [Vergleich und Tests](../reports/0.0.5/README.md)

## Daten

`design/katalog.json` und `design/kranbogen.json` sind die Quellen. `tools/import_design.py` kopiert beide bytegleich nach `game/data/`; `--check` beendet sich bei einer fehlenden/veralteten Kopie mit Fehler und nennt den Reparaturbefehl. Die Kopien sind versionierbar. Der Godot-Loader liest ausschließlich `res://data/`, prüft Struktur, Version, IDs, Referenzen, Fortschritt, Prämien, Teile, Cups und Streckengeometrie. Ein Fehler verwirft den gesamten geladenen Stand. Abfragen und PI-Aufbau liefern verständliche Fehler für unbekannte IDs und doppelt belegte Slots.

## Prüfen

```sh
python3 -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --script tests/headless.gd
godot --headless --path game --fixed-fps 30 --script tests/track.gd
godot --headless --path game --fixed-fps 30 --script tests/handling.gd
godot --headless --path game --fixed-fps 30 --script tests/race.gd
godot --headless --path game --fixed-fps 30 --script tests/club.gd
godot --headless --path game --fixed-fps 15 --script tests/field.gd -- 0 1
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

Dadurch läuft der vollständige Test aus einem ansonsten leeren Verzeichnis, ohne `design/` neben dem Spiel. Ausführbare Windows-/Linux-Exporte und reale Gamepadbedienung sind noch offen. Der [M05-Prüfbericht](../reports/M05/README.md) enthält die aktuellen Tests und Aufnahmen. [Abhängigkeiten und Lizenzen](../docs/Abhaengigkeiten.md).
