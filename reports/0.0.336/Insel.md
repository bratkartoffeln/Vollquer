# Cape Thor · Rückwärts über die Kante der Vulkanschanze

**In zwei Einzelfahrten bleiben Vegas und Enforcer seit dem Wechsel von 0.0.159 auf 0.0.160 über der unteren Straße hängen.** Eine Rundungsänderung an den Messpunkten führte die Wagen an die kritische Stelle. Dort konnte die Gegnerphysik schon in 0.0.159 den freien Fall bei Rückwärtsfahrt übersehen. In 0.0.336 schlagen beide Wagen auf der unteren Straße auf, werden je einmal zurückgesetzt und beenden die Runde.

## Versuchsaufbau

[Die Probe](insel.gd) wiederholt zwei Ausfälle aus den [Einzelfahrten](feld.gd) auf Kurs 5. Vegas ist Modell 9 auf Platz 1 in Klasse 2, Enforcer Modell 3 auf Platz 2 in Klasse 0. Startwert 2606, Ignition (10) als Spieler, eine Runde, normale Fahrtrichtung. Alle sechs Plätze im Entscheidungstakt bleiben erhalten. Nur der untersuchte Gegner fährt. Die übrigen Gegner sind ausgeblendet und aus der Fahrreihenfolge entfernt. Der ausgeblendete Spieler bleibt ab Grün stehen. Bewegliche Hindernisse sind aus, die Bandenkontakte aktiv.

Die volle Ampel läuft in Schritten von 1/120 s ohne Anrechnung der Ladezeit. Anschließend läuft das Feld mit 72 Hz bis zum Ziel oder 12.960 Schritten. Die Option `clock` erhöht zusätzlich `level.clock` um je einen Feldschritt. Bei 0.0.335 ergaben beide Einstellungen dieselben Prüfsummen. Eine fehlende Fortschreibung der Streckenuhr erklärt diese beiden Fälle damit nicht. Der Test simuliert keine beweglichen Streckenobjekte.

## Wie sich die Anfahrt änderte

[0.0.160](../0.0.160/README.md) führte für mehrere Kontaktprüfungen einen gemeinsamen Karosserieumriss ein. Zuvor berechnete `Flight.configure` die vier Ecken des Begrenzungsquaders und multiplizierte sie mit 1,1. Seither skaliert die [Berechnung](../../game/tracks/flight.gd) zuerst Ursprung und Größe und bildet dann die Ecken. In beiden Modellen verschiebt die Rundung einen Messpunkt um höchstens 0,0000000596 m. Die Fahrbahnabfrage und die Bandenprüfung verwenden diese Punkte.

Schon vor dem ersten Bandensignal unterscheiden sich die aufgezeichneten Werte. Bei Vegas weicht der projizierte Weg in Schritt 97 um rund 0,000000060 m ab. Bei Enforcer erscheint die erste Differenz in Schritt 226 in der Höhe, rund 0,00000048 m. Zur Kontrolle tauscht die Probe vor der Ampel ausschließlich `flight.corners` des untersuchten Wagens aus. Die Messreihen wechseln damit vollständig die Seiten.

| Spielstand | Vier Messpunkte wie in | Vegas | Enforcer |
|---|---|---:|---:|
| 0.0.159 (`304ba5f`) | 0.0.159 | 50,108 s | 65,594 s |
| 0.0.159 | 0.0.160 | kein Ziel | kein Ziel |
| 0.0.160 (`217e2b0`) | 0.0.160 | kein Ziel | kein Ziel |
| 0.0.160 | 0.0.159 | 50,108 s | 65,594 s |
| 0.0.335 (`b9fc4ac`) | 0.0.160 | kein Ziel | kein Ziel |
| 0.0.335 | 0.0.159 | 50,108 s | 65,761 s |
| 0.0.336 | 0.0.160 | 64,733 s | 65,594 s |

Die beiden ersten Versionsstände lieferten bei gleicher Eckberechnung Schritt für Schritt dieselbe aufgezeichnete Spur. Sie enthält Position, Weg, den Abschnitt der Steuerung, den auf die Route projizierten Abschnitt und die Zahl der Bandensignale. Die Messpunkte aus 0.0.159 verhindern hier die kritische Anfahrt. Das Problem an der Kante selbst bleibt dabei bestehen. Aus dem Versuch folgt keine generelle Verschlechterung der Fahrgenauigkeit ab 0.0.160.

Auch in 0.0.161, 0.0.162, 0.0.174, 0.0.205 und 0.0.287 trat der Ausfall bei beiden Wagen auf. Die Prüfsummen über alle genannten Spurwerte stimmten in 0.0.205, 0.0.287 und 0.0.335 je Modell überein. Ältere Stände können bis zur selben Stelle einen anderen Verlauf haben.

## Wo die bisherige Physik versagte

Beide Wagen schaffen den ersten Sprung vorwärts im Nebenweg −84. Vegas fliegt von Schritt 2.085 bis 2.138, Enforcer von 2.120 bis 2.170. Nach der Landung und Bandenkontakten fahren sie rückwärts zur Kante. Zunächst treffen die vier Messpunkte auf unterschiedliche Flächen. In Schritt 2.336 meldet Vegas die Codes `[21, 21, 21, 110]`. Bei Enforcer sind es in Schritt 2.326 noch `[110, 21, 14, 14]`.

Die Tabelle zeigt den ersten entscheidenden Schritt in 0.0.335. Jetzt sehen alle vier Messpunkte die untere Straße mit Code 21. Das sind die zuletzt gültigen Auflageproben, gegebenenfalls bereits mit verkleinertem Abstand nach der zweiten Bodenabfrage. Die Route ordnet den Wagen weiter dem oberen Abschnitt −84 zu. Die Höhen beziehen sich auf die Koordinaten der Spielphysik.

| Wagen | Schritt | Radabschnitte `flight.road_slots` | Längstempo | Höhe vorher | Mittel unten | Abstand | Reichweite der Bodenabfrage |
|---|---:|---|---:|---:|---:|---:|---:|
| Vegas | 2.339 | `[88, 89, 89, 89]` | −21,511 m/s | 4,677 m | −1,055 m | 5,733 m | 2,913 m |
| Enforcer | 2.345 | `[89, 90, 90, 90]` | −12,544 m/s | 4,356 m | −1,066 m | 5,422 m | 2,574 m |

Die [Höhenabfrage](../../game/tracks/field.gd) verwirft die zu weit entfernte Fläche als unmittelbaren Bodenkontakt. Dadurch entfällt auch der Wechsel des Streckenasts in `_follow_branch`. Die [Schanzenanfahrt](../../game/tracks/rival_flight.gd) setzt eine Bewegung in Sprungrichtung voraus. In der Lücke blieb die interpolierte Höhe zwischen Absprung und Landung wirksam. Die Breite der Tore begrenzte weiter die seitliche Bewegung. So fuhr der Wagen über der Straße hin und her.

Ab Schritt 3.000 bis zum Abbruch nach 180 s blieb der Weg bei Vegas zwischen 1.005,906 und 1.013,148 m und bei Enforcer zwischen 1.004,436 und 1.010,924 m. Die Probe zählte bis zum Abbruch 42 bzw. 15 Bandensignale und jeweils null Rücksetzungen.

## Fall und Rückkehr in 0.0.336

Die [Streckenauswahl](../../game/tracks/drive.gd) aktiviert die Änderung für Classic auf Island. An der ersten Schanze übernimmt bei Rückwärtsfahrt ohne aktive Rampe die vorhandene Flugphysik, wenn alle vier Messpunkte Code 21 auf der tieferen Straße liefern und die Bodenhöhe außerhalb der Reichweite liegt. Der Wagen behält die vorherige Höhe und die horizontale Bewegung. Der Fall beginnt ohne zusätzliche Vertikalgeschwindigkeit.

| Wagen | Beginn des Falls | Aufprall | Höhe beim Aufprall | Rücksetzungen | Zielschritt |
|---|---:|---:|---:|---:|---:|
| Vegas | 2.339 | 2.388 | −0,423 m | 1 | 4.661 |
| Enforcer | 2.345 | 2.396 | −1,059 m | 1 | 4.723 |

Von den sieben protokollierten Spurwerten ändert sich gegenüber 0.0.335 im Schritt des Fallbeginns allein die Höhe. Die Physik schaltet dabei zusätzlich den Flugindex auf 0. Zuvor stieg Vegas im selben Schritt auf 4,693 m, Enforcer auf 4,379 m. Die Zeiten der ersten Tabelle stammen aus `field.finish_times`.

Die Option `--ziel` prüft die erfolgreiche erste Landung und anschließend die Rückwärtsfahrt über der unteren Straße. Beim Fallbeginn müssen alle vier Messpunkte Code 21 liefern und die Höhendifferenz muss die Reichweite übersteigen. Der Wagen muss um mehr als drei Meter bis auf fünf Zentimeter an die untere Straße herabsinken und nach genau einer Rücksetzung ohne Wasserkontakt ins Ziel fahren. Der Test verlangt keine festen Schrittzahlen. Er schlug in 0.0.335 bei beiden Wagen an und bestand in 0.0.336.

**Grenze des Originalvergleichs.** Die [Windows-Messung aus 0.0.174](../0.0.174/README.md) zeigt Monster beim seitlichen Verlassen derselben Schanze mit Aufprall auf der unteren Straße und Rücksetzung. Die [zugehörige Probe](../../game/tests/rival_jumps.gd) und [0.0.176](../0.0.176/README.md) belegen den Ablauf für diese Anfahrt. Für den rückwärtigen Fall von Vegas oder Enforcer nach erfolgreicher Landung liegt keine entsprechende Windows-Aufzeichnung vor. Die neue Auslösebedingung ist aus Geometrie und Messwerten in Godot abgeleitet.

## Wiederholen

Im Repository mit Git-Historie, Python 3.10 oder höher, Godot 4.8 und dem konvertierten Classic-Spiel ausführen. [start.py](start.py) verwendet für 0.0.335 das Git-Archiv und die vorhandenen Importdaten. Die zwei Aufrufe zeigen den unveränderten Ausfall und die Gegenprobe mit den alten Messpunkten. Der dritte prüft den aktuellen Stand.

```sh
godot="$HOME/.local/bin/godot4.8"
probe="$PWD/reports/0.0.336/insel.gd"
python3 reports/0.0.336/start.py --godot "$godot" --insel
python3 reports/0.0.336/start.py --godot "$godot" --insel --ecken159
profil=$(mktemp -d)
XDG_DATA_HOME="$profil" "$godot" --headless --fixed-fps 120 \
    --path build/Klassik-Godot-F5/current --script "$probe" -- clock --ziel
```

Der direkte Kreuztausch benötigt die beiden separat konvertierten historischen Projekte mit ihren damaligen Fahrzeugdaten. Die Option `--spur` schreibt zusätzlich jeden Messschritt. Die folgenden Befehle verwenden dieselben Shellvariablen.

```sh
for v in 159 160; do
    for ecken in 159 160; do
        option=
        if [ "$v" != "$ecken" ]; then option="--ecken$ecken"; fi
        XDG_DATA_HOME="$profil/$v-$ecken" "$godot" --headless --fixed-fps 120 \
            --path "build/Klassik-Godot-$v" --script "$probe" -- clock --spur $option \
            > "$profil/$v-$ecken.log"
        grep '^Spur ' "$profil/$v-$ecken.log" > "$profil/$v-$ecken.txt"
    done
done
cmp "$profil/159-159.txt" "$profil/160-159.txt"
cmp "$profil/159-160.txt" "$profil/160-160.txt"
```
