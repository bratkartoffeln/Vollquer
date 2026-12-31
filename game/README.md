# Vollquer · Arcade · 0.0.14

Im Prüfgelände startet **0** die [Karte von ganz Erfurt](world/README.md). In Erfurt wählst du mit **0–9** oder **L** einen Startort. **L** führt zur Abbiegespur auf der Leipziger Straße. **0** führt zum Bahnübergang an der Salinenstraße, **3** zu den Straßenbahngleisen der Bahnhofstraße und **5** zur Gerabrücke an der Riethstraße. **C** schaltet die Kamera um. Mit **M** pausierst du auf der Stadtkarte. Dort kannst du einen Startort anklicken oder mit **B** die Buslinien ansehen.

Öffne mit `godot --path game -- --rennen` das [Rennmenü](../reports/0.0.9/auswahl.png). Aus der freien Fahrt kommst du mit **8** dorthin. ↑ und ↓ wählen die Zeile, ← und → ändern den Wert. Alternativ klickst du auf einen Wert, um weiterzuschalten. **Enter** startet den Lauf mit einer bis neun Runden.

- **Arcade** ist mit drei Runden voreingestellt. Du startest vorne links gegen sieben Gegner. Die Kamera zeigt zuerst alle acht Wagen und markiert deinen mit „DU“. Die Platzierung steht links oben. Nach dem ersten Zieleinlauf hast du noch höchstens 30 Sekunden. Wer dann noch unterwegs ist, erscheint als DNF in der [Ergebnistabelle](../reports/M06/ziel.png).
- **Freies Rennen** erreichst du von Arcade aus mit einmal **←** beim Modus. Es behält die bisherige Fahrphysik und den dosierbaren Schub.
- **Club pur** nutzt dasselbe Fahrerfeld ohne Schaden, Schub und Extras.
- **Zeitfahrt** beginnt direkt an der Messlinie. Eine Rücksetzung macht die aktuelle Runde ungültig. Der türkisfarbene Geist deiner besten gültigen Runde hat keine Kollision. Er wird lokal in `user://ghost-*.bin` für die Kursversion, Richtung, Regeln, Wagen, Radmodell und Fahrhilfen gespeichert.
- **Einzelrennen** beginnt auf Startplatz 1. Die Uhr läuft ab Grün. Die erste Querung der Ziellinie zählt noch keine Runde. Hier fährst du allein.
- Passiere K1 bis K4 in der angezeigten Richtung und fahre dann durchs Ziel. Zwischen K2 und K3 kannst du jede Runde neu wählen. Ein verpasstes Pflichttor führt zurück zum letzten bestätigten Anker. Bei einem manuellen Reset stehst du 1,5 s bei laufender Uhr.
- **Enter** startet erneut. Mit **8** wechselst du zur Auswahl. Esc pausiert während der Fahrt und führt aus Auswahl oder Ergebnis zurück zur freien Fahrt. Fahrhilfen, die du im Rennen änderst, gelten ab dem nächsten Start. Das Radmodell wählst du vor dem Lauf in der freien Fahrt mit Tab.

## Arcade

**Sprung oder Ausweichen?** Bei den gelben Markierungen rollen Kabeltrommeln quer über die Fahrbahn. Fahre in Rennrichtung mit mindestens 54 km/h über die grünen Pfeile. Die Landung füllt den Turbo. Jede Sprungfläche funktioniert einmal pro Runde. Auf der Schotterabkürzung wartet außerdem eine Schrottpresse. Rechts bleibt Platz zum Vorbeifahren.

**Plattgedrückt.** Nach einem Treffer durch die Trommel oder Presse lenkst du 1,2 Sekunden lang seitenverkehrt. Die Anzeige zählt herunter. Ein aktiver Schild fängt einen Treffer ab. Bei einem Abflug explodiert der Wagen und steht nach 0,8 Sekunden nahe der Unfallstelle wieder in Fahrtrichtung. Eine Sekunde lang können dich andere Autos nicht rammen. Streifkontakte bleiben gleitend.

**Grafik.** Dynamische Schatten sind zum Start ausgeschaltet. Du kannst sie unter Esc mit „Schatten“ einschalten. Die Einstellung wird lokal gespeichert.

[Sprünge, Unfälle, Bilder und Grafikmessung](../reports/0.0.10/README.md)

Beschleunige mit **W** oder **RT**. Der Kiesel lenkt am engsten ein, der Kranich lässt das Heck weiter ausschwenken und der Wildling hält auf dem Schotter besser die Spur. Lenke für eine enge Kehre ein, tippe **Leertaste** oder **A auf dem Gamepad** an und löse die Handbremse vor dem Kurvenausgang. Die Kamera blickt etwas in die Kurve. Gelbe Tafeln außen am Straßenrand zeigen die Richtung.

Tippe **Shift** oder **RB** am Boden an, sobald rechts unten **BEREIT** steht. Der Turbo schiebt 0,9 Sekunden lang. Ein intakter Speicher lädt danach bei Bodenkontakt in fünf Sekunden nach. Weiteres Gedrückthalten löst keinen zweiten Turbo aus. Das Pausenmenü hat einen Schalter **Fahrton** für Motor, Reifen und Turbo. Für Extras, Schaden und Service gelten in beiden Modi dieselben Regeln.

[Fahrvergleich, Tests und Bilder](../reports/0.0.9/README.md)

## Freies Rennen

Halte **Shift** oder **RB** beim Beschleunigen. Schub erhöht das Drehmoment um 35 Prozent. Der Speicher startet mit 50 Einheiten. Nach einer Sekunde ohne Schub lädt er am Boden über 20 km/h wieder. Auf der Minikarte markiert ein Schraubenschlüssel die Werkhalle. Dort reparierst du pro Runde 25 Schadenspunkte oder erhältst bei intaktem Wagen 35 Schub.

Fahre über eine der drei farbigen Markierungen. **E** oder **X** setzt das Extra ein. Du kannst einen Gegenstand tragen. Eine verfehlte Attacke bleibt im Slot. Die ersten fünf Sekunden sind Angriffe gesperrt.

| Markierung | Wirkung |
| --- | --- |
| SCHUB | Schubkapsel für bis zu 45 Einheiten |
| + FIX | Flicken für bis zu 20 Punkte am stärksten beschädigten System |
| SCHILD | Vier Sekunden Schutz vor einem Angriff oder halber Schaden beim nächsten Stoß |
| PAD | Klebepad hinter dem Wagen. Nach 0,6 s scharf, nach 6 s verschwunden |
| STOSS | Luftstoß gegen den nächsten sichtbaren Gegner im Kegel bis 12 m |
| FUNK | Funkstille sperrt beim bestplatzierten sichtbaren Ziel im Kegel bis 18 m den Schub für 1,5 s |
| GRIP | Profilband verbessert die Haftung auf Schotter drei Sekunden lang |
| WIND | Windfang senkt den Luftwiderstand vier Sekunden lang um 30 Prozent |

## Klassik als Godot-Projekt

Im Repository mit `python3 tools/godot_classic.py /pfad/zu/godot --zip` ein neues Projekt aus `build/ignition/Klassik` erstellen. Mit `--source ~/Downloads/BLEIFUSS.FUN.tar.gz` ist auch der direkte Import des vollständigen Archivs möglich. Ein neuer Import benötigt einen freien Zielnamen, beispielsweise `--output build/Klassik-Godot-Neu`. Der Konverter überschreibt keine bearbeitete Fassung.

Öffne anschließend **build/Klassik-Godot/project.godot**. Dieses Projekt enthält die konvertierten Szenen und alle für den Spielbetrieb genutzten Medien. [Steuerung und Bearbeitung](classic/README.md) und [Tests und Grenzen](../reports/0.0.15/README.md).

## Klassik und Rennserie

Im Projektordner einmal `python3 tools/local_game.py ~/Downloads/BLEIFUSS.FUN.tar.gz` aufrufen. Das Werkzeug erwartet das vollständige deutsche Windows-Archiv mit Blei_win.exe, CARS, LEVELS, GENERAL, fonts und den Anzeigen im Stammverzeichnis. Die Quelldateien bleiben unter `build/ignition/Original`. Das Werkzeug führt keine Programmdatei aus.

- **Klassik** mit `build/ignition/Bleifuss-Fun` starten. Der Starter verwendet Wine-GE 8-26 aus Lutris oder das verfügbare Wine mit 32-Bit-Unterstützung. Die Engine schreibt Einstellungen und Spielstände in die eigene Kopie `Klassik`. Die Pfeiltasten steuern den Wagen, die rechte Umschalttaste zündet den Turbo. Die Tasten des mitgebrachten Profils können abweichen.
- **Arbeitskopie** mit `build/ignition/Bleifuss-Fun --mod` starten. Für Änderungen das Spiel schließen, unter `build/ignition/` die Datei `Fahrwerte.json` oder die CSV-Dateien in `Bewegungen/` bearbeiten. Dann `python3 tools/local_game.py` ohne Archiv aufrufen. Das ersetzt Blei_win.exe und die POS-Dateien unter `Spiel/` sowie die konvertierten Dateien unter `build/strecken/`. Klassik und die Originalablage bleiben erhalten.
- **Godot** mit `godot --path game -- --import --serie` starten. Aus der freien Fahrt öffnet Enter bei aktuellen Importen das Rennmenü. Die Pfeiltasten wechseln Zeile und Wert. Enter startet, Esc pausiert, R startet aus der Pause neu und 8 kehrt zur Auswahl zurück. In der Auswahl führt Esc zur freien Fahrt.

In Godot fahren sechs Autos um den Sieg. Das Zeitrennen speichert die schnellste Runde als Geist. Im Verfolgermodus trägt der Letzte die Bombe. Bei jedem Rundenabschluss der Spitze scheidet ein Wagen aus. Die Meisterschaft umfasst sieben Rennen mit Hindernissen und schaltet die nächste Klasse bis zum Spiegelmodus frei. Alle elf Importwagen sind direkt wählbar. [Umfang, Datenformate und Abweichungen](../reports/0.0.14/README.md)

## Strecken importieren

Im Projektordner mit Python 3 und Godot 4.8 ausführen.

```sh
python3 tools/import_levels.py ~/Downloads/LEVELS.tar.gz
godot --path game -- --import
```

Der Import liest die fünf Dateien PLC, MSH, TRI, COL und TEX je Streckenordner direkt aus dem Archiv. SRF und POS ergänzen Fahrbahnflächen und Bewegungsbahnen, wenn sie im Archiv vorhanden sind. VQT5 enthält die Zuordnung der Straßendreiecke zu Haupt- und Nebenwegen, die Rücksetzpunkte nach Explosionen und die Fahrtrichtung. Ältere VQT1–4-Dateien bleiben lesbar. Für zusätzliche Begrenzungen und die neue Rückkehr auf die Fahrbahn den Streckenimport erneut ausführen. Die konvertierten Dateien unter `build/strecken/` bleiben lokal. Nach dem Import öffnet **9** im Rennmenü die freie Fahrt. Beim normalen Start mit **8** zuerst ins Rennmenü wechseln.

| Taste | Funktion |
| --- | --- |
| 1–7 | Kanada, USA, Karibik, Brasilien, Österreich, Island, Japan |
| F1–F3 | Kiesel 73, Kranich S, Wildling |
| M | Karte öffnen oder weiterfahren |
| R | Auf der Fahrbahn neu ansetzen |
| Esc oder 8 | Zurück ins Rennmenü |

Mit W/S und A/D fahren, Leertaste zieht die Handbremse. Shift löst bei vollem Speicher den Turbo aus. Die großen Sprünge unterstützt das Spiel bei Vorwärtsfahrt. Nach einem Absturz setzt das Spiel den Wagen wieder auf die Strecke. An Banden kannst du entlanggleiten. Hütchen fliegen bei Berührung weg. Nach einem Felsentreffer lenkst du 1,2 Sekunden seitenverkehrt. Die Lawine reißt dich mit, danach explodiert der Wagen und kehrt zurück. Blitze in Kanada und aktive Krater in Island lösen einen Salto aus. Der Wirbelsturm in den USA dreht den Wagen in der Luft. Beim Bremsen und Driften zeichnen die Hinterräder Spuren. Der Turbo hinterlässt mit den neu importierten Grafiken goldene Sterne. An einzelnen Stellen in Kanada, Brasilien und Island zieht Nebel auf.

Für eine private Linux-Demo mit lokalen Strecken beim Bauen `--tracks` anhängen. Ohne diese Option bleibt das Paket frei von Importdaten. Die VQT-Dateien können auch nachträglich im Ordner `strecken/` neben dem Programm liegen. [Importdetails und Tests](../reports/0.0.11/README.md)

## Fahrzeuge importieren

Nach dem Streckenimport im Projektordner ausführen.

```sh
python3 tools/import_cars.py ~/Downloads/BLEIFUSS.FUN.tar.gz
godot --path game -- --import
```

Du startest im Schulbus. **C** und **V** wechseln zwischen elf importierten Wagen. **G** hält die Fahrt an und zeigt den Wagen von allen Seiten. Mit **G** weiterfahren. **F1–F3** wechseln zu den bisherigen Vollquer-Wagen. Die Anzeige im Stand zeigt die relativen Fahrwerte.

Der Import benötigt Cars.msh, Cars.plc und Cars.tex im Ordner CARS sowie sys.col. Die Dateien werden als `build/strecken/cars.vqc` zusammengefasst. Mit `--tracks` nimmt das private Linux-Paket auch diese Datei auf. Die importierten Wagen sind für die freie Fahrt auf den importierten Strecken verfügbar. [Tachovergleich, Annahmen und Grenzen](../reports/0.0.12/README.md)

## Fahrwerte aus der lokalen Installation

Optional im Projektordner ausführen. Gib den Pfad zur deutschen Windows- oder 3dfx-Fassung an.

```sh
python3 tools/import_physics.py /pfad/zur/Blei_win.exe
```

Die Datei `build/strecken/handling.vqh` ergänzt die importierten Fahrzeuge um Fahrwerte und Belaghaftung. Ohne diese Datei bleiben die Profile aus 0.0.12 aktiv. `--tracks` nimmt auch die Fahrwerte ins lokale Paket auf. Ein erneuter Import ergänzt ab 0.0.16 die Rückwärtskennlinien und die individuelle Turboaufladung. [Messwerte und Annahmen](../reports/0.0.16/README.md)

## Linux-Demo

Unter Linux x86_64 das Archiv entpacken und im entpackten Ordner `./Vollquer` ausführen. Godot, das Spielpaket und die Lizenztexte liegen bei. Zum lokalen Bauen aus dem Projektordner benötigst du die [geprüfte Godot-Datei](../docs/Abhaengigkeiten.md).

```sh
python3 tools/package_demo.py /tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64
tar -xzf build/Vollquer-0.0.14-linux-x86_64.tar.gz -C /tmp
/tmp/Vollquer-0.0.14-linux-x86_64/Vollquer
```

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
| 8 | Arcade, freies Rennen, Club pur, Zeitfahrt und Einzelrennen |
| F9 | Auf dem Kranbogen die Torebenen, den Bodenbelag und die Streckentangente zeigen |
| F1 / F2 / F3 | Kiesel 73 (Front), Kranich S (Heck), Wildling (Allrad) |
| F4 | Radwerte gemeinsam ein- und ausblenden |
| F5 / F6 / F7 / F8 | Einzelrad vorne links, vorne rechts, hinten links oder hinten rechts |
| Tab | Zwischen Easy und Advanced wechseln und am gewählten Start neu beginnen |

Direkt auf die Strecke kommst du mit `godot --path game -- --kranbogen`. Fahre unter dem gelben Portalkran durch K1 und K2. In Normalrichtung geht es links durch den Gießhof und rechts zur Werkhalle. In Gegenrichtung sind die Seiten vertauscht. Vor K3 treffen sich die Wege, nach K4 kommst du zurück zum Kran. Die Tasten 6 und 7 starten eine freie Testfahrt ohne Rundenwertung oder Reparatur. [Bilder und Streckenprüfung](../reports/M03/README.md)

Im [Pausenmenü](../reports/M02/belegung.png) wählst du für eine Aktion das Feld unter Tastatur oder Gamepad und drückst die neue Taste oder bewegst die Achse. Esc bricht eine Zuweisung ab. Die Prüfstandstasten bleiben reserviert. Standard setzt die Belegungen und Hilfen zurück. Das Spiel speichert die Änderungen in `user://controls.cfg`. Über „Beenden“ schließt du das Spiel.

ABS, Traktionskontrolle und Gegenlenkhilfe sind anfangs eingeschaltet. Auto-Gas und Nordkamera sind optional. Die Totzone ist von 0 bis 40 % einstellbar. Die Radwerte zeigen Radlast in Newton, Längsschlupf und Radumdrehungen pro Minute. Schub und Extras sind im freien Rennen aktiv. [Messprotokoll und Kurvenaufnahmen](../reports/M02/README.md).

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
godot --headless --path game --fixed-fps 30 --script tests/impact.gd
godot --headless --path game --fixed-fps 30 --script tests/equipment.gd
godot --headless --path game --fixed-fps 15 --script tests/demo.gd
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

Dadurch läuft der vollständige Test aus einem ansonsten leeren Verzeichnis, ohne `design/` neben dem Spiel. Windows und reale Gamepadbedienung sind noch offen. Der [M06-Prüfbericht](../reports/M06/README.md) dokumentiert die ursprünglichen Tests und Aufnahmen. [Abhängigkeiten und Lizenzen](../docs/Abhaengigkeiten.md).
