# Moosejaw Falls · Vom Startsignal zum ersten Rangiermanöver

**Bei gleichen Startbedingungen hat sich die Anfahrt in den sechs geprüften Versionen zwischen 0.0.287 und 0.0.335 nicht verschlechtert.** Die fünf Gegner liefern in den ersten 144 Bewegungsschritten dieselben gemessenen Positionen, Fahrbefehle und Geschwindigkeiten. Auch die Zeitpunkte der gemeldeten Stöße stimmen überein. Anders verhält sich die Startuhr seit 0.0.334. Sie lässt die Ladezeit außer Betracht. Damit fällt eine Ursache für stark unterschiedliche Rennverläufe weg.

## Was die Ladezeit bis 0.0.333 bewirken konnte

Im spielbaren Einzelrennen aktivierte `classic/main.gd` bis 0.0.333 die Option `include_loading`. Die [Startuhr](../../game/tracks/competition.gd) zählte dadurch die Ladezeit mit. Für die Bewegung auf den Startplätzen rechnete das [Feld](../../game/tracks/field.gd) im ersten Intervall höchstens 300 ms an. Dasselbe Prinzip beschreibt der [Windows-Vergleich aus 0.0.149](../0.0.149/README.md). Je nach Ladezeit konnte bei Grün ein anderer Fahrer an der Reihe sein.

Die Versuche verwenden den Schulbus auf Profi, ohne Eingabe, mit fünf Gegnern. Die letzte Spalte misst den **mittleren horizontalen Abstand zwischen zwei Godot-Läufen** bei Bewegungsschritt 144, also nach zwei Sekunden Feldbewegung. Bezug ist die erste Zeile. Dafür stammen nur die vier Zeitstempel bis Grün aus Windows. Eine neue Windows-Fahrt liegt nicht vor.

| Zeit bis zum ersten Bild und weitere Ampelschritte | Schritte vor Freigabe | Nächster Platz nach Umschaltung | Bereits gefahrene Schritte | Stoßmeldungen bis Schritt 144 | Abstand in m |
|---|---:|---:|---:|---:|---:|
| Windows-Zeitstempel 1.137, 4.711, 5.534 und 5.562 ms | 340 | 3 | 0 | 12 | 0 |
| Volle Ampel, 120 Hz | 400 | 3 | 0 | 12 | 0,021 |
| 300 ms, danach 120 Hz | 400 | 3 | 0 | 12 | 0,021 |
| 600 ms, danach 120 Hz | 378 | 4 | 0 | 20 | 18,403 |
| 1.137 ms, danach 120 Hz | 338 | 3 | 2 | 17 | 18,719 |
| 3.000 ms, danach 120 Hz | 204 | 1 | 1 | 16 | 18,957 |

Die vier letzten Zeilen nutzen den früheren Parameter `first_frame_ms`. Die erste und die vorletzte Zeile zeigen, warum die Ladezeit allein einen Start nicht festlegt. Durch den Zeitpunkt der letzten Ampelabfrage enthält das erste grüne Bild einmal null und einmal zwei Bewegungsschritte. Die Spieluhr zeigt beide Male null. Der angegebene Platz berücksichtigt bereits ausgeführte Befehle. Auch die historische [Messung aus 0.0.148](../0.0.148/README.md) nennt für zwei getrennte Windows-Fahrten in Kanada nach zwei Sekunden 18,38 m mittleren Abstand.

## Welche Entscheidung den Verlauf ändert

Bei sechs Wagen prüft die KI alle zwei Bewegungsschritte einen Platz. Derselbe Gegner ist damit alle zwölf Schritte an der Reihe. Der [Rangierzähler](../../game/tracks/rival_driver.gd) steigt bei einer Abfrage unter 25 km/h um sechs und kann schon vor Grün anwachsen. Oberhalb von 43,2 gibt der Fahrer in dieser Situation einen Rangierbefehl.

- Bei **voller Ampel** sowie bei der **Wiedergabe der vier Windows-Zeitstempel** startet Monster auf Platz 2 mit Zähler 36. In Schritt 12 misst der Fahrer 24,74 km/h, der Zähler steigt auf 42. Nach dem ersten Stoß in Schritt 20 liegt die Geschwindigkeit bei Schritt 24 mit 22,90 km/h erneut unter der Schwelle. Mit Zähler 48 rangiert Monster, nimmt das Gas zurück und bremst mit 100. Der nächste Stoß im Feld folgt in Schritt 36.
- Bei **600 ms und anschließend 120 Hz** startet Monster mit Zähler 30. Bei Schritt 10 steigt er auf 36 und nach dem Stoß in Schritt 20 bei Schritt 22 erst auf 42. Monster bleibt auf Vollgas. Bei Schritt 34 misst der Fahrer 48,40 km/h und setzt den Zähler auf null. Der nächste Stoß folgt in Schritt 37.
- Bei **1.137 ms und anschließend 120 Hz** misst Monster in Schritt 14 bereits 29,84 km/h und löscht den Zähler vor dem Stoß.

Als unabhängiger Messpunkt dient der [aufgezeichnete Ausweichbefehl](../../game/tests/rival_clock.gd) von Enforcer auf Platz 4 bei Schritt 102. Windows lieferte 6,8070 Lenkpunkte. Mit den vier Zeitstempeln sind es 6,80665, mit voller Ampel 6,81875. Der Positionsfehler beträgt rund 0,24 bzw. 2,27 mm. Mit voller Ampel überschreitet der Lenkfehler von 0,01175 knapp die Toleranz von 0,01 für die Wiedergabe der Originalzeiten. Das Beispiel lässt keine Aussage über ganze Runden oder andere Startfelder zu. [Weitere Windows-Messpunkte](Referenzen.md) decken alle sieben importierten Strecken ab.

## Takt und Szenencache

Für den isolierten Test rief die Probe die Startuhr bis Grün mit 30, 72 oder 120 Hz auf. Danach liefen die reguläre Spielerphysik mit 120 Hz und das Feld mit 72 Hz. Die drei Frequenzen der Ampel sind künstliche Eingabeintervalle. Die Messung läuft ohne Grafikausgabe.

- Alle drei Intervalle ergeben 400 Schritte vor Grün, anschließend Platz 3, dieselben zwölf Stoßzeitpunkte und denselben Rangierbeginn. Vom letzten Intervall bleiben 11,111 ms, 0 ms bzw. 2,778 ms übrig. Über alle 144 Schritte und fünf Gegner beträgt der größte horizontale Unterschied zum 120-Hz-Lauf bei 30 Hz 0,068 mm und bei 72 Hz 0,004 mm.
- Beim ersten Aufruf war `canada.tscn` aus Sicht von Godots `ResourceLoader` noch nicht im Cache. Beim Neustart blieb die Szene im Speicher. Positionen und Befehle waren identisch. Nur bei Monster wich die Geschwindigkeit am ersten Stoß und der daraus folgende Messwert im nächsten Schritt um jeweils rund 0,00000048 m/s ab. Der Vergleich erfasst auch den Neustartzustand. Ein Zusammenhang dieser Rundungsdifferenz mit dem Cache ist offen.

## Wiederholen

Im Repository mit Git-Historie, Python 3.10 oder neuer, Godot 4.8 und dem konvertierten Spiel ausführen.

```sh
python3 reports/0.0.336/start.py --godot "$HOME/.local/bin/godot4.8" --projekt build/Klassik-Godot-F5/current
```

[Das Prüfprogramm](start.py) entpackt nur die benötigten Spielquellen per `git archive` in temporäre Ordner. Es verwendet für alle Versionen dieselben lokal konvertierten Daten, hier aus `Klassik-Godot-332`. Die jeweilige [Godot-Probe](start.gd) beginnt mit Startwert 2601 und misst je Fahrer X, Z, Geschwindigkeit entlang der Strecke, Lenkung, Gas, Bremse, Nitro, Rangierzähler, Rangierzustand und das für die Entscheidung gemessene Tempo. Sie zählt jedes `bump`-Signal einzeln. Zwei Meldungen können im selben Schritt entstehen.

Verglichen werden 0.0.287 (`f5c4c80`), 0.0.331 (`4ca4d77`), 0.0.332 (`7f527e3`), 0.0.333 (`ca4d771`), 0.0.334 (`a9047f1`) und 0.0.335 (`b9fc4ac`). Fünf gemeinsame Abläufe und vier weitere mit dem alten Ladezeitparameter ergeben 46 Starts. Das Programm vergleicht jeden Ablauf mit demselben Ablauf aus 0.0.333. Beim Beenden von 0.0.287 meldete Godot nach der vollständigen Messreihe noch 37 Objekte und 34 Ressourcen in Benutzung.

## Grafikstart mit Classic und Eigen

[cache.gd](cache.gd) startet Moosejaw Falls mit derselben Aufstellung, voller Ampel und Kreisblende. Pro Variante und Bildtakt startet Godot zweimal. Der Kaltstart verwendet ein neues Profil und leere Shader-Caches. Der Warmstart liest die dabei erzeugten Dateien in einem neuen Prozess. Das Betriebssystem darf gelesene Spieldaten zwischenspeichern. Die vorgegebenen Bildschritte sind keine Messung der erreichten Bildrate.

Die erste Aufnahme zeigt die Ampel in der noch fast geschlossenen Blende. Streckenuhr und Gitterbewegung stehen bis zur Freigabe auf null. Die Lichtphasen beginnen in beiden Varianten bei 0, 334, 500 und 667 Physikschritten. Bei Grün sind 400 Bewegungen abgeschlossen und Platz 3 ist als Nächstes an der Reihe. Die Dateien enthalten bei Grün und in den folgenden 144 KI-Schritten Reihenfolge, Entscheidungsplatz und pro Gegner Pose, Geschwindigkeit, Lenkung, Gas und Bremse.

| Variante | 30 Hz kalt / warm | 72 Hz kalt / warm | 120 Hz kalt / warm |
|---|---|---|---|
| Classic | `887014232430` / gleich | `887014232430` / gleich | `887014232430` / gleich |
| Eigen, Standardregeln | `22f3805110b4` / gleich | `22f3805110b4` / gleich | `22f3805110b4` / gleich |

Angegeben ist der Anfang der SHA-256-Prüfsumme. Innerhalb jeder Variante stimmen alle sechs Dateien der Tabelle byteweise überein. Zwischen den Varianten unterscheiden sich einzelne Positionen schon bei Grün horizontal um bis zu 1,56 mm. In beiden Varianten rangiert Monster nach dem Stoß in Schritt 20 ab Schritt 24 mit Zähler 48. [Weitere Unterschiede zwischen den Varianten](Referenzen.md) betreffen unter anderem die Nitrowahl.

**Ein Ausreißer im ersten Versuch bleibt ungeklärt.** Die Tabelle nutzt für Eigen bei 30 Hz die Wiederholung mit Prüfung auf neutrale Spielereingaben. Im ersten Kaltlauf (`da6e094832fc`) fehlte der Stoß in Schritt 20. Die erste Stoßmeldung kam in Schritt 40, insgesamt waren es 25 statt zwölf. Die Gegnerwerte stimmten bis Schritt 19 überein. Danach wichen nur Monster und Enforcer ab. Die Spielereingaben dieses ersten Versuchs wurden nicht erfasst. Der erste Warmlauf und beide Wiederholungen mit erneut leerem bzw. gefülltem Cache ergaben die Werte der Tabelle. Eine Ursache im Cache lässt sich daraus nicht ableiten.

Die Grafikprüfung benötigt ein Display. Der folgende Aufruf verwendet den OpenGL-Treiber von NVIDIA. Ohne Variantenargument startet die Probe Classic.

```sh
profil=$(mktemp -d)
for variante in classic eigen; do
    for hz in 30 72 120; do
        ziel="$profil/$variante-$hz"
        export XDG_DATA_HOME="$ziel/data" XDG_CACHE_HOME="$ziel/cache"
        export __GL_SHADER_DISK_CACHE_PATH="$XDG_CACHE_HOME"
        mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
        for lauf in kalt warm; do
            "$HOME/.local/bin/godot4.8" --path build/Klassik-Godot-F5/current \
                --windowed --resolution 960x540 --audio-driver Dummy --disable-vsync --fixed-fps "$hz" \
                --script "$PWD/reports/0.0.336/cache.gd" -- "$ziel/$lauf" "$variante"
        done
    done
done
sha256sum "$profil"/*/*.bin
```
