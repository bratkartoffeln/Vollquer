# Bratwurst Blitz · 0.0.287

![Vollquerstein, Zugbrücke und Kehren aus der generierten Spielszene](../../game/classic/germany/preview.png)

Deutschland belegt Platz acht in Vollquer Classic und schließt die Meisterschaft in der Profi- und Spiegelklasse ab. In der freien Fahrt startet **8** die Strecke direkt. Im Editor öffnet **F6** auf `levels/germany.tscn` die Fahransicht. Die [Bedienung](../../game/classic/README.md) und der [Streckenentwurf](../../docs/Bratwurst-Blitz.md) beschreiben die Spielvarianten und die Ziele.

## Strecke und Fahrversuche

Die nachträglich gewünschte Verkleinerung um **25 Prozent** ersetzt die ursprüngliche Längenvorgabe. Jede der 6.200 Entwurfsstationen entspricht jetzt 0,75 m auf der Hauptroute. Die horizontale Mittellinie misst **4.650,08 m**. Die für Sektoren, Abstände und Zeitmessung maßgebliche Classic-Fahrlinie misst **4.656,75 m** gegenüber 6.203,97 m in der ersten Testfassung. Der längste bisherige Kurs, Tokyo Bullet, misst im gleichen Test 3.178,14 m. Zwischen Start und Burghof liegen 120 Höhenmeter. Die Verfolgerkamera stellt die 56 vertikalen Godot-Einheiten wie bei den importierten Strecken im Maßstab 45 zu 21 dar.

Der Entwurf enthält 61 Kurvenbögen gegenüber vorher 49. Bei 51 davon ändert sich die Richtung um mindestens 20°. Die Geraden summieren sich auf rund 1.718 m gegenüber vorher 2.611 m. Der längste einzelne gerade Abschnitt im Plan ist jetzt 153 m lang. Über die Ziellinie hinweg bilden die letzten 29 und die ersten 140 m zusammen eine rund 169 m lange Gerade. Auf den Kuppen, vor dem Talsprung und am Ausgang der Motorenwerke sind vier Kurvenkombinationen dazugekommen. Vier aufeinanderfolgende enge Kehren liegen am Burgberg. Baustelle und Schlussauffahrt kreuzen jeweils eine andere Fahrbahn auf einer zweiten Höhe. Die Mindestbreite beträgt auf der Hauptroute 8,9 m und auf den Abkürzungen 5,8 m. Die Strecke hat 881 Rücksetzpunkte einschließlich der Nebenrouten. Der Test prüft die Positionen mit dem Umriss des Schulbusses, die Sektorreihenfolge beim Befahren jeder Route, die Reifenkontakte auf drei Spuren und die Höhen bei abgesenkter und angehobener Brücke.

### Rundenzeiten in Sekunden

Die Spielerfahrten nutzten die Jolt-Physik und automatische Eingaben aus dem Stand, ohne Turbo und Hindernisse. Die Gegner fuhren mit aktiven Hindernissen in mehreren Startgruppen. Die Fahrtests liefen in Godot 4.8 mit 120 Physikschritten je Sekunde, die KI mit 72 Schritten je Sekunde. Alle elf Serienmodelle wurden in beiden Richtungen geprüft.

| Fahrzeug | Spieler | Spieler gespiegelt | KI | KI gespiegelt |
|---|---:|---:|---:|---:|
| Coop | 159,62 | 159,61 | 168,32 | 163,58 |
| Banana | 159,39 | 159,13 | 159,83 | 160,69 |
| Evac | 160,77 | 160,82 | 160,44 | 160,24 |
| Enforcer | 159,41 | 159,40 | 170,60 | 165,56 |
| Redneck | 159,36 | 159,36 | 163,25 | 159,22 |
| School Bus | 158,68 | 158,58 | 157,76 | 159,54 |
| Monster | 159,07 | 159,08 | 158,12 | 159,87 |
| Bug | 160,00 | 160,00 | 163,82 | 165,69 |
| Smoke | 159,96 | 160,03 | 159,18 | 157,67 |
| Vegas | 159,03 | 158,73 | 160,85 | 159,50 |
| Ignition | 157,48 | 157,48 | 160,21 | 163,62 |

In zwei zusätzlichen Rennen mit jeweils fünf Gegnern und aktiven Hindernissen kamen alle nach drei Runden an. Die Zeiten reichten von 472,97 bis 487,86 s und gespiegelt von 469,00 bis 480,79 s. Der Test meldet Stillstand, wenn der Fortschritt 15 Sekunden lang um weniger als fünf Meter je Sekunde steigt. Kein Wagen löste diese Prüfung aus. Weitere 30 KI-Runden in den drei übrigen Schwierigkeitsstufen dauerten 156,28 bis 175,92 s. Die KI kann sich nach Fahrfehlern zurücksetzen. An der Holzrutsche hält sie die gewählte Spur, solange sich die Radkontakte beider Routen überlappen. In engen Kehren bricht sie das Rückwärtsfahren früher ab.

### Sprünge

176 Rampenfahrten über beide Richtungen mit 50 m/s zu Beginn der jeweils kurzen, geraden Anfahrt. Die Flugzeit reicht vom Abheben bis zum letzten Messpunkt vor Bodenkontakt. Alle Versuche endeten mit einer Landung ohne Unfall. Je nach Tempo kann der Wagen im normalen Rennen auch über eine Kuppe rollen. Beim sechsten Sprung wurde die Brücke für den Test maximal angehoben.

| Rampe | Position ab Start in m | Flugweite in m | Flugzeit in s |
|---|---:|---:|---:|
| Steinbrücke | 1.005 | 20,3–22,9 | 0,44–0,50 |
| Festzelt | 1.590 | 29,9–32,6 | 0,66–0,72 |
| Hügel 1 | 1.782 | 29,3–32,5 | 0,67–0,71 |
| Hügel 2 | 1.944 | 33,2–36,5 | 0,77–0,80 |
| Hügel 3 | 2.106 | 36,0–38,4 | 0,81–0,84 |
| Zugbrücke | 3.114 | 22,3–27,6 | 0,46–0,57 |
| Talsprung | 3.705 | 62,6–71,5 | 1,55–1,69 |
| Talsprung mit Turbo | 3.705 | 93,4–105,4 | 1,65–1,79 |

Die Talrampe steigt auf den letzten 27 m um 7,4 m, entsprechend 15,3°. Nach der Lücke beginnt bei 3.726 m der 22 m breite Landebereich. Die Breite bleibt bis 3.810 m erhalten. Die nächste Kurve beginnt bei 3.825 m.

### Abkürzungen

Für jede Abkürzung wurden Hauptweg und Nebenweg mit dem School Bus ab 25 m vor der Einfahrt bis 20 m nach der Zusammenführung gefahren. Für beide Wege gilt jeweils dieselbe Sollgeschwindigkeit von 28 m/s, an der engen Kehre zum Kerker 23 m/s. Bei 28 m/s verfehlte der Bus dort die Einfahrt. Die Resultate beschreiben diesen Vergleich, individuelle Fahrzeiten hängen von Wagen und Fahrweise ab.

| Route | Abzweig bis Rückkehr in m | Länge in m | Zeitgewinn in s |
|---|---:|---:|---:|
| Bäckerei | 858–972 | 59,13 | 2,03 |
| Geisterbahn | 1.224–1.374 | 86,47 | 2,27 |
| Kuhstall | 2.052–2.238 | 99,96 | 3,18–3,20 |
| Kerker | 3.180–3.390 | 106,55 | 4,62 |
| Holzrutsche | 3.900–4.074 | 132,68 | 1,50 |

Auf der kürzeren Karte unterschreiten Geisterbahn und Holzrutsche bei dieser Fahrt die ursprünglichen Ziele von 3 bzw. 2 Sekunden Zeitgewinn. Die Teststeuerung bremst auf der Holzrutsche gegen die zusätzliche Beschleunigung an. Alle fünf Routen sparen in beiden Richtungen Zeit.

Hinter dem Kuhstall gehen die Bohlen in zwei ausgefahrene Spuren über. Die Reifen wirbeln auf der Wiese Grashalme und am Zaun Schlamm auf. Die Kerkerabfahrt führt 2,4 m unter den Hof. Unter den einzelnen Steinstufen liegt eine durchgehende Kollisionsfläche für die Radaufhängung.

## Welt und Hindernisse

- Schwarz-weiße Leitpfosten markieren Autobahn und Landstraßen. Rechts sitzt ein länglicher Reflektor, links ein Paar runder Rückstrahler. Kurventafeln, Bankette und dunklere Reifenspuren verdeutlichen den Verlauf. Die Autobahn hat getrennten Gegenverkehr, einen Blitzer, eine Raststätte und eine Baustelle mit bewegtem Bagger und 40 umstoßbaren Baken.
- Bratwursthausen hat 39 Fachwerkhäuser in acht Grundformen, zwei Turmuhren, Wäsche, Gartenzwerge und einen Markt mit rollenden Tonnen und einem zerlegbaren Wurstwagen.
- Auf dem Oktoberfest drehen sich 16 einzeln ausgerichtete Gondeln, ein Kettenkarussell und ein Kinderkarussell. Dazu kommen Schiffschaukel, Hau den Lukas, Autoscooter, Achterbahn, Bierfässer, Geisterbahn und das 99 × 49 m große Zelt mit Bänken, Kapelle und verschüttetem Bier.
- Auf den Höfen begegnet man Gülletraktor, Heuwender, Kühen, Hühnern und Heuballen. Im Wald folgen die mechanische Kuckucksuhr mit akustischer Warnung, Nässe hinter dem Wasserfall und die Holzbrücke.
- Auf Vollquerstein bewegen sich Zugbrücke, Fallgitter, Bratwurstkatapult und Ritterlanzen. Die Rüstung setzt sich nach dem Zusammenfallen wieder zusammen. Im Tal fährt eine Dampflok unter dem Sprung hindurch.
- Baumstamm, Greifer, Roboterarme, Lackierung, Waschanlage und Prüfstation begleiten die Fahrt durch Sägewerk und Fabrik. Im Duell und im LAN teilen die Spieler Ereignisse und Lackzustände.

Die Akteure verwenden die Rennzeit und dieselben Gelenkpositionen für Darstellung und Kontakt. Ein Test prüft 14 bewegte Gefahren jeweils auf Treffer und freie Passage, die Zugbrücke separat sowie die Stellung bei ausgeschalteten Hindernissen. Das Oberflächenraster wechselt unter Gülle und Zugbrücke mit der Animation. Die lokalen Haftwerte werden beim Streckenwechsel zurückgesetzt. Classic hat zehn Haftwerte pro Ebene. Feuchte Wiese und nasse Bohlen teilen sich daher 68 Prozent Haftung. Der Zielwert für Gras lag bei 70 Prozent. Reifeneffekte und Verschmutzung unterscheiden beide Oberflächen.

## Bildkontrolle

Die 75 Classic-Ansichten, 75 gespiegelten Nachtansichten und 18 Tagesansichten in Eigen entstanden in Godot bei 960 × 540. Für die Vergleichsbilder von Kanada und Österreich kam derselbe Wagen zum Einsatz. Die Übersicht und die Menüpostkarte haben eigene Kameras. Ein fehlender Geländestreifen unter dem westlichen Burgturm wurde durch Anpassung der Sichtbarkeitsgrenzen an die Höhenprojektion behoben. Die Aufnahmen liegen lokal unter `build/Klassik-Godot-287-Kompakt/`. Die Kontaktbögen heißen `Abnahme.png`, `Abzweige.png`, `Eigen.png` und `Nacht.png`. Die Tabelle nennt die Einzelbilder ohne Dateiendung. Die Zahlen in den Dateinamen sind Entwurfsstationen.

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

Weitere Bilder zeigen alle fünf Abkürzungen bei 26, 50 und 72 Prozent der jeweiligen Länge sowie die gespiegelte Eigen-Nachtfahrt. Nach der Sichtprüfung wurden unter anderem die Buskamera, die Ränder der Gabelungen, die Durchfahrt im Kuhstall, der Gegenverkehr, ein Fels über dem Wasserfall und ein Bachbett unter dem Bauernhof korrigiert. Die Freiraumprüfung vergleicht 16.640 Fahrbahnproben mit Dreiecken von Gelände, Gewässern, Straßenrändern und Bauten sowie mit den Positionen von 9.885 Vegetationsinstanzen. Der letzte Lauf meldete keine Überschneidungen.

## Leistung

Godot 4.8, OpenGL-Kompatibilitätsrenderer, GeForce GTX 1050 Ti, 1280 × 720, Tag, sechs Wagen, ohne VSync, Dummy-Audio. Pro Kurs und Variante startete ein eigener Prozess. Der Test misst die ersten acht Sekunden nach der Startaufstellung. Start ist die Zeit des Aufrufs von `race.start` inklusive Streckenladen. Der Speicherwert ist Godots statischer Speicher direkt danach. Der P95-Wert ist die Bildzeit, die 95 Prozent der Einzelbilder einhalten. Er erfasst weder eine vollständige Runde noch den maximalen Grafikspeicherbedarf.

| Variante | Land | Start in ms | MiB | FPS | P95 in ms | P99 in ms | Bilder über 33,3 ms |
|---|---|---:|---:|---:|---:|---:|---:|
| Classic | Kanada | 230,2 | 159,3 | 133,8 | 12,83 | 15,43 | 0 |
| Classic | Österreich | 354,7 | 160,4 | 112,1 | 13,33 | 19,02 | 3 |
| Classic | Deutschland | 487,9 | 170,1 | 153,9 | 11,12 | 12,99 | 0 |
| Eigen | Kanada | 3.405,6 | 183,2 | 113,9 | 12,35 | 14,67 | 3 |
| Eigen | Österreich | 4.330,2 | 191,3 | 104,3 | 12,10 | 14,19 | 0 |
| Eigen | Deutschland | 1.352,5 | 179,8 | 100,5 | 14,22 | 21,76 | 6 |

Deutschland braucht in Classic rund 11 MiB mehr als Kanada und lädt rund 258 ms länger. Das langsamste Bild im deutschen Classic-Lauf dauerte 17,23 ms. Der abschließende Eigen-Lauf für Deutschland überschnitt sich während der letzten fünf Sekunden mit dem Start einer zweiten, spielbaren Godot-Instanz. Die gemessenen Bildzeiten dieser Tabellenzeile sind dadurch nur eingeschränkt vergleichbar. Die Startzeit und der Speicherwert stammen noch aus dem ungestörten Teil der Messung. In einem früheren Durchlauf von Eigen mit jeweils nur einem Spielprozess und der noch langen Deutschlandrunde wurden 116,2 FPS in Kanada, 105,9 FPS in Österreich und 132,7 FPS in Deutschland gemessen.

Beim Beenden der Classic-Messung für Kanada sowie der Tests für Meisterschaft und Rekorde meldete Godot noch belegte Grafikressourcen. Auch die Quellen von 0.0.286 erzeugen diese Meldungen mit derselben Zahl offener Grafikobjekte. Bei den KI-Regressionstests gab es ebenfalls Ressourcenmeldungen nach dem Testergebnis. Die Deutschlandtests und die Einzelmessungen für Deutschland und Österreich endeten ohne diese Meldungen.

Die Konvertierung fasst statische Modelle nach Region zusammen. Leitplanken nutzen Abschnitte von rund 96 m, Bäume und Gräser gemeinsame MultiMeshes. Sonnen- und Lampenkarten entstehen beim Import. Die Akteure aktualisieren Gelenke in der Nähe der Teilnehmer. Die Reifeneffekte verwenden einen Pool von höchstens 144 Teilen. Eigen liest den eigenen Geländetexturatlas direkt.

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
shots="$PWD/build/Klassik-Godot-287-Kompakt"
"$gd" --path "$project" --resolution 960x540 --fixed-fps 30 --script tests/germany_views.gd -- "$shots"
"$gd" --path "$project" --resolution 960x540 --fixed-fps 30 --script tests/germany_views.gd -- "$shots" nacht spiegel
"$gd" --path "$project" --resolution 1308x588 --script tests/germany_views.gd -- "$shots" postkarte
for variant in classic eigen; do
    for course in 0 4 7; do
        "$gd" --path "$project" --resolution 1280x720 --disable-vsync --audio-driver Dummy --script tests/frame_times.gd -- "$course" tag 8 "$variant"
    done
done
```

Der Import enthält die reguläre Konvertierung, den HD-Durchlauf und den nativen Test. Die neuen Quellen in `game/classic/germany/` erzeugen Geometrie, Materialien, Kollision, Raster, Minikarte und Akteure ohne zusätzliche Rohdaten. Die Postkarte ist ein separat aufgenommenes Bild der eigenen Geometrie und liegt für den Installer in den Quellen.

Der vollständige Neuimport erzeugte acht Strecken, elf Fahrzeuge und 48 HD-Texturen. Der native Test, die 93 Python-Tests und die aufgeführten Godot-Tests liefen mit null Fehlern durch. Die drei zusätzlichen KI-Regressionstests `rival_inputs`, `rival_motion` und `rival_jumps` bestanden ebenfalls. Der Direktstart im lokalen F5-Projekt lief über 200 Frames. Die Spielmodustests prüfen Start, Eingabe, HUD, Zielverarbeitung und Kameras, darunter freies Fahren, Einzelrennen, Meisterschaftsfinale, Zeitfahren mit Geist, Verfolgung und Split-Screen. Sie verkürzen Countdown und Zieleinlauf. Für komplette Runden dienen die getrennten Fahrtests. Die sieben bestehenden Rekord- und Geistkennungen bleiben unverändert. Deutschland nutzt für die längeren 72-Hz-Aufnahmen die Datei `BRATWURS.VQG`. Ältere Importe ohne Deutschland behalten sieben Plätze.

Zwei lokale Prozesse mit `tests/network.gd -- --host 35757 --germany --lap` beziehungsweise `--guest 35757 --germany --lap` meldeten die gleiche Reihenfolge und dieselben Zeiten von 98,90 s und 127,20 s für die beiden Spieler. Beide Testfahrer gaben Vollgas und setzten den Turbo ein. Bei der Holzrutsche folgt die Teststeuerung jetzt dem tatsächlich eingeschlagenen Weg. Der Gast nutzte zwei Rücksetzungen, der Host keine. Der Vergleich prüft die Übertragung und den gemeinsamen Zieleinlauf. Die Zeiten dieses Laufs dienen nicht zur Bewertung der Fahrbarkeit.

## Grenzen

Die Fahrtests sind automatisiert. Menschliche Rundenzeiten, die subjektive Schwierigkeitsbewertung, Netzwerkbetrieb zwischen getrennten Rechnern und die Installation auf Windows sind ungeprüft. Der NSIS-Testbau der kompakten Fassung aus dem Git-Index gelang ohne lokale Spieldaten oder Musik. Es wurde kein Windows-Release ausgelöst. Die enge Verfolgerkamera zeigt große Fahrgeschäfte und die Burg während der Fahrt in Ausschnitten. Die Gesamtansicht der Burg ist in der Vorschau und den Zielkameras zu sehen. Die KI-Tests fordern die sichere Hauptroute, keine bestimmte Häufigkeit für die Abkürzungen.

## Betroffene Dateien

- `game/` mit `project.godot`
- `game/classic/` mit `README.md`, `convert.gd`, `duel.gd`, `lan.gd`, `lan_state.gd`, `lettering.gd`, `level_scene.gd`, `main.gd`, `menu.gd`, `option_art.gd`, `records.gd`, `render_hd.gd`, `rules.gd`, `showroom.gdshader`
- `game/classic/germany/` mit `atlas.gd`, `attractions.gd`, `castle.gd`, `country.gd`, `course.gd`, `debris.gd`, `fair.gd`, `farms.gd`, `finish.gdshaderinc`, `forest.gd`, `hens.gd`, `industry.gd`, `land.gd`, `model.gd`, `motorway.gd`, `preview.png`, `road.gd`, `spray.gd`, `street.gd`, `sun.gd`, `town.gd`, `village.gd`, `whistle.gd`, `woods.gd`, `works.gd`, `workshop.gd`, `world.gd`
- `game/tests/` mit `championship.gd`, `competition.gd`, `edges.gd`, `frame_times.gd`, `germany_attractions.gd`, `germany_clearance.gd`, `germany_driving.gd`, `germany_modes.gd`, `germany_views.gd`, `minimap.gd`, `native.gd`, `network.gd`, `night.gd`, `options.gd`, `rails.gd`, `records.gd`, `road_curves.gd`, `showroom.gd`, `time_trial.gd`, `tracks.gd`
- `game/tracks/` mit `classic_camera.gd`, `competition.gd`, `drive.gd`, `eigen_finish.gdshaderinc`, `field.gd`, `fleet.gd`, `hd.gd`, `hud.gd`, `layers.gd`, `level.gd`, `map_art.gd`, `minimap.gd`, `mud_coat.gd`, `panel.gd`, `rival_driver.gd`, `terrain.gdshader`, `time_trial.gd`, `trails.gd`
- `packaging/windows/` mit `build.py`
- `tools/` mit `vscode_game.py`
- `README.md` und `reports/0.0.287/README.md` sowie die Godot-UIDs der neuen Skripte und des Shader-Includes.
