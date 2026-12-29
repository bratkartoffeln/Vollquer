# Bratwurst Blitz · 0.0.287

![Vollquerstein, Zugbrücke und Kehren aus der generierten Spielszene](../../game/classic/germany/preview.png)

Deutschland belegt Platz acht in Vollquer Classic und schließt die Meisterschaft in der Profi- und Spiegelklasse ab. In der freien Fahrt startet **8** die Strecke direkt. Im Editor öffnet **F6** auf `levels/germany.tscn` die Fahransicht. Die [Bedienung](../../game/classic/README.md) und der [Streckenentwurf](../../docs/Bratwurst-Blitz.md) beschreiben die Spielvarianten und die Ziele.

## Strecke und Fahrversuche

Die Entwurfsstationen reichen von 0 bis 6.200 m. Die horizontale Mittellinie misst 6.198,92 m. Die für Sektoren, Abstände und Zeitmessung maßgebliche Classic-Fahrlinie misst **6.203,97 m**. Der längste bisherige Kurs, Tokyo Bullet, misst im gleichen Test 3.178,14 m. Die Straße steigt um 120 m an. Die Verfolgerkamera stellt die 56 vertikalen Godot-Einheiten wie bei den importierten Strecken im Maßstab 45 zu 21 dar. Das Gelände wird in der Konvertierung aufgebaut.

49 gekrümmte Abschnitte, davon 45 mit mindestens 20° Richtungsänderung, wechseln sich mit Geraden ab. Vier aufeinanderfolgende enge Kehren liegen am Burgberg. Baustelle und Schlussauffahrt kreuzen jeweils eine andere Fahrbahn auf einer zweiten Höhe. Die Mindestbreite beträgt auf der Hauptroute 8,9 m und auf den Abkürzungen 5,8 m. Die Strecke hat 891 Rücksetzpunkte einschließlich der Nebenrouten. Der Test prüft die Positionen mit dem Umriss des Schulbusses, die Sektorreihenfolge beim Befahren jeder Route, die Reifenkontakte auf drei Spuren und die Höhen bei abgesenkter und angehobener Brücke.

### Rundenzeiten in Sekunden

Die Spielerfahrten nutzten die Jolt-Physik und automatische Eingaben aus dem Stand, ohne Turbo und Hindernisse. Die Gegner fuhren mit aktiven Hindernissen in mehreren Startgruppen. Die Fahrtests liefen in Godot 4.8 mit 120 Physikschritten je Sekunde, die KI mit 72 Schritten je Sekunde. Alle elf Serienmodelle wurden in beiden Richtungen geprüft.

| Fahrzeug | Spieler | Spieler gespiegelt | KI | KI gespiegelt |
|---|---:|---:|---:|---:|
| Coop | 189,91 | 189,82 | 188,92 | 184,82 |
| Banana | 189,41 | 189,41 | 187,06 | 185,67 |
| Evac | 190,68 | 190,65 | 183,87 | 187,46 |
| Enforcer | 189,20 | 189,26 | 186,31 | 186,06 |
| Redneck | 189,60 | 189,60 | 183,65 | 183,43 |
| School Bus | 188,88 | 188,86 | 187,07 | 181,87 |
| Monster | 188,72 | 188,68 | 180,18 | 185,86 |
| Bug | 190,00 | 190,00 | 192,36 | 191,74 |
| Smoke | 190,22 | 190,13 | 188,47 | 189,12 |
| Vegas | 189,33 | 189,32 | 183,81 | 184,29 |
| Ignition | 187,92 | 187,92 | 188,93 | 191,18 |

In zwei zusätzlichen Rennen mit jeweils fünf Gegnern und aktiven Hindernissen kamen alle nach drei Runden an. Die Zeiten reichten von 542,15 bis 560,29 s und gespiegelt von 548,81 bis 558,74 s. Der Test meldet Stillstand, wenn der Fortschritt 15 Sekunden lang um weniger als fünf Meter je Sekunde steigt. Kein Wagen löste diese Prüfung aus.

### Sprünge

176 Rampenfahrten über beide Richtungen mit 50 m/s zu Beginn der jeweils kurzen, geraden Anfahrt. Die Flugzeit reicht vom Abheben bis zum letzten Messpunkt vor Bodenkontakt. Alle Versuche endeten mit einer Landung ohne Unfall. Je nach Tempo kann der Wagen im normalen Rennen auch über eine Kuppe rollen. Beim sechsten Sprung wurde die Brücke für den Test maximal angehoben.

| Rampe | Station in m | Flugweite in m | Flugzeit in s |
|---|---:|---:|---:|
| Steinbrücke | 1.340 | 22,2–24,5 | 0,48–0,54 |
| Festzelt | 2.120 | 27,4–30,0 | 0,62–0,66 |
| Hügel 1 | 2.376 | 31,9–35,4 | 0,76–0,77 |
| Hügel 2 | 2.592 | 33,0–36,9 | 0,74–0,81 |
| Hügel 3 | 2.808 | 38,2–41,7 | 0,89–0,91 |
| Zugbrücke | 4.152 | 27,8–30,3 | 0,57–0,62 |
| Talsprung | 4.940 | 64,1–73,2 | 1,59–1,73 |
| Talsprung mit Turbo | 4.940 | 94,3–106,3 | 1,66–1,80 |

Die Talrampe steigt auf den letzten 28 m um 7,7 m, entsprechend 15,4°. Nach der Lücke beginnt bei 4.968 m der 22 m breite Landebereich. Bis 5.080 m bleibt die Strecke gerade.

### Abkürzungen

Für jede Abkürzung wurden Hauptweg und Nebenweg mit dem School Bus ab 25 m vor der Einfahrt bis 20 m nach der Zusammenführung gefahren. Gleiche Sollgeschwindigkeit von 28 m/s, freie Fahrt und beide Spiegelrichtungen. Die Resultate beschreiben diesen Vergleich, individuelle Fahrzeiten hängen von Wagen und Fahrweise ab.

| Route | Abzweig bis Rückkehr in m | Länge in m | Zeitgewinn in s |
|---|---:|---:|---:|
| Bäckerei | 1.144–1.296 | 78,84 | 2,72 |
| Geisterbahn | 1.632–1.832 | 115,29 | 3,05 |
| Kuhstall | 2.736–2.984 | 136,54 | 4,28 |
| Kerker | 4.240–4.520 | 142,07 | 5,05 |
| Holzrutsche | 5.200–5.432 | 176,52 | 2,03 |

## Welt und Hindernisse

- Die Autobahn hat getrennten Gegenverkehr, einen Blitzer, eine Raststätte und eine Baustelle mit bewegtem Bagger und 40 umstoßbaren Baken.
- Bratwursthausen hat 39 Fachwerkhäuser in acht Grundformen, zwei Turmuhren, Wäsche, Gartenzwerge und einen Markt mit rollenden Tonnen und einem zerlegbaren Wurstwagen.
- Auf dem Oktoberfest drehen sich 16 einzeln ausgerichtete Gondeln, ein Kettenkarussell und ein Kinderkarussell. Dazu kommen Schiffschaukel, Hau den Lukas, Autoscooter, Achterbahn, Bierfässer, Geisterbahn und das 120 × 49 m große Zelt mit Bänken, Kapelle und verschüttetem Bier.
- Auf den Höfen begegnet man Gülletraktor, Heuwender, Kühen, Hühnern und Heuballen. Im Wald folgen die mechanische Kuckucksuhr mit akustischer Warnung, Nässe hinter dem Wasserfall und die Holzbrücke.
- Auf Vollquerstein bewegen sich Zugbrücke, Fallgitter, Bratwurstkatapult und Ritterlanzen. Die Rüstung setzt sich nach dem Zusammenfallen wieder zusammen. Im Tal fährt eine Dampflok unter dem Sprung hindurch.
- Baumstamm, Greifer, Roboterarme, Lackierung, Waschanlage und Prüfstation begleiten die Fahrt durch Sägewerk und Fabrik. Im Duell und im LAN teilen die Spieler Ereignisse und Lackzustände.

Die Akteure verwenden die Rennzeit und dieselben Gelenkpositionen für Darstellung und Kontakt. Ein Test prüft 14 bewegte Gefahren jeweils auf Treffer und freie Passage, die Zugbrücke separat sowie die Stellung bei ausgeschalteten Hindernissen. Das Oberflächenraster wechselt unter Gülle und Zugbrücke mit der Animation. Die lokalen Haftwerte werden beim Streckenwechsel zurückgesetzt. Die zehn Classic-Oberflächencodes reichen für alle befahrbaren Beläge. Gras außerhalb der Leitplanken ist Landschaft. Die Streckenränder haben dort keine zusätzliche befahrbare 70-Prozent-Spur.

## Bildkontrolle

Die Kameraaufnahmen entstanden in Godot bei 960 × 540 mit demselben Wagen und derselben Auflösung wie die Vergleichsbilder von Kanada und Österreich. Die Übersicht und die Menüpostkarte haben eigene Kameras. Die Aufnahmen liegen lokal unter `build/Klassik-Godot-287-Vergleich/`. Die folgende Auswahl verweist auf Dateinamen ohne die Endung `.png`.

| Motiv | Ansicht | Motiv | Ansicht |
|---|---|---|---|
| Vogelperspektive | classic_gesamt | Start und Ziel | classic_0000 |
| Baustelle | classic_0690 | Fachwerk | classic_0938 |
| Markt | classic_1210 | Oktoberfest | classic_1471 |
| Zelt | classic_2028 | Bauernhof | classic_2284 |
| Kuckucksuhr | classic_3212 | Wasserfall | classic_3392 |
| Serpentinen | classic_3760 | Burgtor | classic_4172 |
| Talsprung | classic_4937 | Sägewerk | classic_5263 |
| Motorenwerke | classic_5708 | Lackierung | classic_5776 |

Weitere Bilder zeigen alle fünf Abkürzungen bei 26, 50 und 72 Prozent der jeweiligen Länge sowie die gespiegelte Eigen-Nachtfahrt. Nach der Sichtprüfung wurden unter anderem die Buskamera, die Ränder der Gabelungen, die Durchfahrt im Kuhstall, der Gegenverkehr, ein Fels über dem Wasserfall und ein Bachbett unter dem Bauernhof korrigiert. Die Freiraumprüfung vergleicht 17.050 Fahrbahnproben mit Dreiecken von Gelände, Gewässern und Bauten sowie mit den Positionen von 12.236 Vegetationsinstanzen. Der letzte Lauf meldete keine Überschneidungen.

## Leistung

Godot 4.8, OpenGL-Kompatibilitätsrenderer, GeForce GTX 1050 Ti, 1280 × 720, Tag, sechs Wagen, ohne VSync, Dummy-Audio. Pro Kurs und Variante startete ein eigener Prozess. Der Test misst die ersten acht Sekunden nach der Startaufstellung. Start ist die Zeit des Aufrufs von `race.start` inklusive Streckenladen. Der Speicherwert ist Godots statischer Speicher direkt danach. Der P95-Wert ist die Bildzeit, die 95 Prozent der Einzelbilder einhalten. Er erfasst weder eine vollständige Runde noch den maximalen Grafikspeicherbedarf.

| Variante | Land | Start in ms | MiB | FPS | P95 in ms | P99 in ms |
|---|---|---:|---:|---:|---:|---:|
| Classic | Kanada | 231,9 | 159,3 | 137,5 | 11,47 | 13,35 |
| Classic | Österreich | 278,2 | 160,1 | 113,6 | 12,40 | 20,09 |
| Classic | Deutschland | 497,0 | 171,3 | 154,1 | 10,86 | 17,67 |
| Eigen | Kanada | 3.586,4 | 182,8 | 116,2 | 12,03 | 14,11 |
| Eigen | Österreich | 4.337,9 | 191,0 | 105,9 | 12,22 | 14,64 |
| Eigen | Deutschland | 1.333,6 | 180,8 | 132,7 | 10,99 | 14,91 |

Deutschland braucht in Classic rund 12 MiB mehr als Kanada und lädt rund 265 ms länger. In beiden Deutschlandläufen lag je ein Bild über 33,3 ms. Der Vergleich erfolgte ohne parallelen Import. Beim Kanada-Lauf in Classic meldete Godot nach der Messung beim Beenden noch belegte Grafikressourcen. Der Fehler ließ sich auch mit den unveränderten Quellen von 0.0.286 und demselben Testablauf reproduzieren. In Deutschland und Österreich trat er nicht auf.

Die Konvertierung fasst statische Modelle nach Region zusammen. Leitplanken nutzen Abschnitte von rund 128 m, Bäume und Gräser gemeinsame MultiMeshes. Sonnen- und Lampenkarten entstehen beim Import. Die Akteure aktualisieren Gelenke in der Nähe der Teilnehmer. Die Reifeneffekte verwenden einen Pool von höchstens 144 Teilen. Eigen liest den eigenen Geländetexturatlas direkt.

## Nachstellen der Tests

Im Projektordner mit einer lokalen Spielkopie und Godot 4.8. Für Wiederholungen beim Import einen freien Ausgabeordner wählen. Die Bildtests brauchen einen Grafiktreiber. Für Testläufe ein separates Godot-Benutzerdatenverzeichnis verwenden.

```bash
gd="$HOME/.local/bin/godot4.8"
project=build/Klassik-Godot-287
export XDG_DATA_HOME="$(mktemp -d)"
python3 tools/godot_classic.py "$gd" --output "$project"
python3 -m unittest discover -s tests
"$gd" --headless --path "$project" --fixed-fps 15 --script tests/native.gd
for test in germany_clearance germany_attractions germany_modes competition championship options records time_trial rails minimap night road_curves; do
    "$gd" --headless --path "$project" --fixed-fps 120 --script "tests/$test.gd"
done
"$gd" --headless --path "$project" --fixed-fps 60 --script tests/showroom.gd
"$gd" --headless --path "$project" --fixed-fps 120 --script tests/germany_driving.gd -- --field --full
"$gd" --headless --path "$project" --fixed-fps 120 --script tests/germany_driving.gd -- --lap --full
shots="$PWD/build/Klassik-Godot-287-Vergleich"
"$gd" --path "$project" --resolution 960x540 --fixed-fps 30 --script tests/germany_views.gd -- "$shots"
"$gd" --path "$project" --resolution 960x540 --fixed-fps 30 --script tests/germany_views.gd -- "$shots" nacht spiegel
"$gd" --path "$project" --resolution 1308x588 --script tests/germany_views.gd -- "$shots" postkarte
"$gd" --path "$project" --resolution 1280x720 --disable-vsync --audio-driver Dummy --script tests/frame_times.gd -- 7 tag 8 eigen
```

Der Import enthält die reguläre Konvertierung, den HD-Durchlauf und den nativen Test. Die neuen Quellen in `game/classic/germany/` erzeugen Geometrie, Materialien, Kollision, Raster, Minikarte und Akteure ohne zusätzliche Rohdaten. Die Postkarte ist ein separat aufgenommenes Bild der eigenen Geometrie und liegt für den Installer in den Quellen.

Der vollständige Neuimport erzeugte acht Strecken, elf Fahrzeuge und 48 HD-Texturen. Der native Test, die 93 Python-Tests und die aufgeführten Godot-Tests liefen mit null Fehlern durch. Die Spielmodustests prüfen Start, Eingabe, HUD, Zielverarbeitung und Kameras, darunter freies Fahren, Einzelrennen, Meisterschaftsfinale, Zeitfahren mit Geist, Verfolgung und Split-Screen. Sie verkürzen Countdown und Zieleinlauf. Für komplette Runden dienen die getrennten Fahrtests. Die sieben bestehenden Rekord- und Geistkennungen bleiben unverändert. Deutschland nutzt für die längeren 72-Hz-Aufnahmen die Datei `BRATWURS.VQG`. Ältere Importe ohne Deutschland behalten sieben Plätze.

Zwei lokale Prozesse mit `tests/network.gd -- --host 35715 --germany --lap` beziehungsweise `--guest 35715 --germany --lap` meldeten die gleiche Reihenfolge und dieselben Zeiten. Der Gast nutzte dabei sechs Rücksetzungen, der Host keine. Der Vergleich prüft die Übertragung und den gemeinsamen Zieleinlauf. Die Zeiten dieses Laufs dienen nicht zur Bewertung der Fahrbarkeit.

## Grenzen

Die Fahrtests sind automatisiert. Menschliche Rundenzeiten, die subjektive Schwierigkeitsbewertung, Netzwerkbetrieb zwischen getrennten Rechnern und die Installation auf Windows sind ungeprüft. Das Windows-Paket wurde testweise mit NSIS gebaut. Die enge Verfolgerkamera zeigt große Fahrgeschäfte und die Burg während der Fahrt in Ausschnitten. Die Gesamtansicht der Burg ist in der Vorschau und den Zielkameras zu sehen. Die KI-Tests fordern die sichere Hauptroute, keine bestimmte Häufigkeit für die Abkürzungen.

## Betroffene Dateien

- `game/` mit `project.godot`
- `game/classic/` mit `README.md`, `convert.gd`, `duel.gd`, `lan.gd`, `lan_state.gd`, `lettering.gd`, `level_scene.gd`, `main.gd`, `menu.gd`, `option_art.gd`, `records.gd`, `render_hd.gd`, `rules.gd`, `showroom.gdshader`
- `game/classic/germany/` mit `atlas.gd`, `attractions.gd`, `castle.gd`, `country.gd`, `course.gd`, `debris.gd`, `fair.gd`, `farms.gd`, `finish.gdshaderinc`, `forest.gd`, `hens.gd`, `industry.gd`, `land.gd`, `model.gd`, `motorway.gd`, `preview.png`, `road.gd`, `spray.gd`, `street.gd`, `sun.gd`, `town.gd`, `village.gd`, `whistle.gd`, `woods.gd`, `works.gd`, `workshop.gd`, `world.gd`
- `game/tests/` mit `championship.gd`, `competition.gd`, `edges.gd`, `frame_times.gd`, `germany_attractions.gd`, `germany_clearance.gd`, `germany_driving.gd`, `germany_modes.gd`, `germany_views.gd`, `minimap.gd`, `native.gd`, `network.gd`, `night.gd`, `options.gd`, `rails.gd`, `records.gd`, `road_curves.gd`, `showroom.gd`, `time_trial.gd`, `tracks.gd`
- `game/tracks/` mit `classic_camera.gd`, `competition.gd`, `drive.gd`, `eigen_finish.gdshaderinc`, `field.gd`, `fleet.gd`, `hd.gd`, `hud.gd`, `layers.gd`, `level.gd`, `map_art.gd`, `minimap.gd`, `mud_coat.gd`, `panel.gd`, `terrain.gdshader`, `time_trial.gd`, `trails.gd`
- `packaging/windows/` mit `build.py`
- `tools/` mit `vscode_game.py`
- `README.md` und `reports/0.0.287/README.md` sowie die Godot-UIDs der neuen Skripte und des Shader-Includes.
