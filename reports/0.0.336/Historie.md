# Classic und Eigen 0.0.336 · Historie der Linien und Lenkziele

**Auf keiner der sieben Originalstrecken lässt sich eine Verschiebung der Haupt- oder Nebenlinie nachweisen.** Alle 1.353 Hauptpunkte stimmen in 14 geprüften Importständen von 0.0.14 bis 0.0.335 überein. Alle 166 Nebenpunkte und die Zuordnung der 15 Abzweigungen stimmen seit ihrem ersten KI-Import in 0.0.26 in den neun geprüften Ständen überein. Das gilt auch für die aus den Szenen geladenen Strecken in Normal- und Spiegelansicht.

Die Linie verbindet die Mitten der Straßentore. Die KI kann innerhalb der sichtbaren Torbreite zielen, einen anderen Weg wählen oder einem Wagen ausweichen. Ein größerer Abstand zur Mitte belegt deshalb für sich allein keinen Lenkfehler. Für einen Vergleich mit Windows braucht man den Fahrzeugzustand und das Lenkziel zum jeweiligen Befehlszeitpunkt.

## Vergleich der Strecken

Die Tabelle zeigt jeweils die ersten zwölf Stellen der SHA-256-Prüfsumme. Die Prüfung verwendet alle 64 Stellen. Der Nebenwegwert schließt die Einfahrt, Ausfahrt, Startposition im Punktefeld und Punktzahl jedes Zweigs ein. N steht für normal und S für gespiegelt.

| Kurs | Hauptpunkte | Nebenpunkte | Zweige | Hauptlinie N | Hauptlinie S | Nebenwege N | Nebenwege S |
| --- | ---: | ---: | ---: | --- | --- | --- | --- |
| Moosejaw Falls | 177 | 14 | 2 | `50bec3af2b71` | `b198185ec51d` | `967298e0e2bc` | `64f061bf3709` |
| Gold Rush | 141 | 29 | 2 | `72a36decc74a` | `e513dda9fe69` | `9ca2b86ef5a7` | `d6b153066606` |
| Snake Island | 209 | 24 | 1 | `b1f570935fdb` | `96c03314a11c` | `b01c60a4d75e` | `24e5aff79e3a` |
| Lost Ruins | 206 | 21 | 2 | `aa4668057590` | `426cb49eb9aa` | `35a3a70711ef` | `64da3b0db516` |
| Yodel Peaks | 204 | 49 | 3 | `5682fb2bd7d3` | `2d039d78ae7c` | `fd97eba80f40` | `0b22d119c7e9` |
| Cape Thor | 176 | 18 | 3 | `7711a6f05255` | `528210061a3e` | `4855242112fd` | `15eca71ce8bf` |
| Tokyo Bullet | 240 | 11 | 2 | `c53acc86cd10` | `593ceadd5db5` | `b699825b79a0` | `1c0c379a2c00` |

### Was der Vergleich abdeckt

1. **Import.** [linien.py](linien.py) lädt die in Git festgeschriebenen Importer für 0.0.14, 19, 21, 22, 23, 26, 27, 46, 59, 60, 152, 153, 205 und 335 in ein temporäres Verzeichnis. Jeder Stand verarbeitet dieselben lokalen Originaldateien. Der Test vergleicht den geordneten XYZ-Block aus `geometry()` byteweise mit der lokalen VQT-Datei. Ab 0.0.26 prüft er zusätzlich `navigation()` gegen die Felder des jeweiligen VQI-Formats. Die kompletten VQI-Dateien von 0.0.153, 205 und 335 sind bytegleich.
2. **Konvertierung und Spiegelung.** [linien.gd](linien.gd) lädt jede der sieben Szenen zweimal über `prepare()`. Python spiegelt die X-Koordinaten unabhängig. In den lokalen Projekten 0.0.47, 153, 198, 287, 332 und 335 stimmen alle 84 Paare aus Haupt- und Nebenlinien mit dem Import überein. Auch Weggewichte, Sperren, Tempovorgaben, Fahrerwerte, Sichtweiten und Tordaten stimmen mit dem jeweiligen Import überein. Das Projekt 0.0.335 verwendet die konvertierten Szenen aus 0.0.332.
3. **Zielwahl.** In den fünf Projekten ab 0.0.153 baut Godot nach `setup_surfaces()` die [Rennlinie](../../game/tracks/racing_line.gd) auf. Der Test fragt für jeden Hauptindex und jede mögliche Kombination der Wegbits alle sechs Sichtweiten in beiden Orientierungen ab. Das ergibt je Projekt **78.168 Abfragen**. Für jede Variante stimmt die Prüfsumme über Zweigbit, Tormitte, beide nutzbaren und äußeren Ränder, Höhe, Belag, Richtung und die separate Höhenabfrage für die Steigung mit 0.0.153 überein. Das prüft auch die geänderte Suche von 0.0.325 an Einmündungen. Die Eingaben sind fest vorgegeben. Welche Kombinationen die Fahrzeuge tatsächlich erreichen, hängt von der Fahrt ab.

## Welche Änderungen das Ergebnis einordnen

| Version und Commit | Bedeutung für die sieben Kurse |
| --- | --- |
| [0.0.22](../0.0.22/README.md) `bb48486`, [0.0.26](../0.0.26/README.md) `83a3440` | Die Streckentabelle rekonstruiert beide Äste zuerst für die Rückkehr. Ab 0.0.26 bekommen die Gegner eigene Nebenwegpunkte, Weggewichte und Tempovorgaben. |
| 0.0.27 `94ec878`, 0.0.46 `dc1f0e5`, 0.0.59 `19b511e` | VQI2 ergänzt Profile, sechs Sichtweiten und Torvektoren, VQI3 Höhen und geteilte Zufahrten, VQI4 die Schilderkennungen. Die schon vorhandenen Punkte bleiben erhalten. |
| [0.0.125](../0.0.125/README.md) `bec9c6e`, [0.0.126](../0.0.126/README.md) `0051b64` | Geändert wurden Zielabfragen an Einmündungen, vor dem Ziel und an Gabelungen. 0.0.125 dokumentiert einen früheren Windows-Vergleich für 31.632 Zielabfragen. |
| [0.0.127](../0.0.127/README.md) `fe6e750`, [0.0.145](../0.0.145/README.md) `c6c895f` | Die Gegner berechnen den nächsten Befehl nach der Bewegung und den Fahrzeugkontakten. Die Steuerung unterscheidet die geplante von der tatsächlich befahrenen Spur. |
| [0.0.148](../0.0.148/README.md) `6a00899`, [0.0.149](../0.0.149/README.md) `9d28224` | Fahrbefehle beginnen schon vor Grün. Der damalige Test reproduzierte die aufgezeichneten Windows-Bildzeiten. Durch den auf 300 ms begrenzten Bewegungsanteil langer Ladebilder kann bei Grün ein anderer Fahrer als Nächstes an der Reihe sein. |
| [0.0.152](../0.0.152/README.md) `488f3e1`, [0.0.153](../0.0.153/README.md) `185d516` | Die Steigung erhält eine eigene Höhenabfrage. Sechs zuvor als 0 importierte TRI-Kennungen beeinflussen die Kurvenplanung. Auf Cape Thor ist das −21 am Torindex 83. Auf Lost Ruins ist es 90 am Index 79 und 79 an 80, 81 und 204. Auf Tokyo Bullet ist es 97 an 147. Die Indizes beginnen bei 0 im VQI-Punktefeld. Die Reifenhaftung wird separat berechnet. |
| [0.0.174](../0.0.174/README.md) `39b1ddf`, [0.0.187](../0.0.187/README.md) `320587d` | Gegner behalten auf Schanzen den seitlichen Schwung. Die Hinterachsbewegung beeinflusst Schalten und Rangierbremse. |
| [0.0.197](../0.0.197/README.md) `da86cab`, [0.0.198](../0.0.198/README.md) `1865fe0` | Classic prüft Verkehr und bestimmte Hindernisse vor deren Positionswechsel anhand der Fahrzeugmitte. Die Verkehrsprüfung verwendet das gesamte Objektmodell. Bei Kontakten zwischen Rennwagen zählt weiter die Karosserie. |
| [0.0.205](../0.0.205/README.md) `2309a63`, [0.0.210](../0.0.210/README.md) `820ecbc` | Nach einem Unfall entscheidet der bestätigte Abschnitt mit Vorzeichen über die Rückkehr. Beim Aufrichten eines plattgedrückten Wagens berücksichtigt der Bandentest die Fahrbahnhöhe. |
| 0.0.288 `ddaf3c2`, 0.0.315 `2173c0b`, 0.0.331 `3578fed` | Der zusätzliche Befehlsplatz pro Takt, die fahrzeugspezifischen Versätze beim Überholen und die geänderten Tempovorgaben sind in [Field](../../game/tracks/field.gd) an `Level.GERMANY` gebunden. Auf den sieben Kursen besucht die Steuerung bei sechs Fahrzeugen weiter einen Startplatz pro 36-Hz-Schritt. |
| 0.0.323 `08da133`, 0.0.325 `8723e73` | Geänderte Suche beim Projizieren der Position, bei Bewegungen nahe Abzweigungen, Tempovorgaben und Sichtzielen. Der Zieltest oben isoliert die letzten Abfragen. Er bewertet keine Kollisionen oder Fortschrittsmessungen während der Fahrt. |
| 0.0.328 `61da846`, 0.0.332 `347d30e`, 0.0.333 `ae9c45a` | Der Spieler erhält eine geänderte Brems- und Aufsetzberechnung. [RivalDriver](../../game/tracks/rival_driver.gd) nutzt weiter direkt `motor.motion()`. Die grafisch kantigeren Kurven betreffen Autobahnland. Über Kontakte mit dem Spieler sind indirekte Folgen möglich. |
| 0.0.334 `1c7d8c4`, 0.0.335 `6420fac` | Ab 0.0.334 entfällt in [Competition.start()](../../game/tracks/competition.gd) das Vorziehen von Ampel und Fahrzeugzustand um die Ladezeit. 0.0.335 ändert die grafische Vorbereitung und Öffnung der Blende. Die [Testhilfe](../../game/tests/course.gd) kann weiterhin einen aufgezeichneten Start nachstellen. |

Die sechs Kennungen und die übrigen VQI-Felder stammen aus der lokalen deutschen Fassung. Der Vergleich der Spielstände belegt, welche Eingabedaten und Lenkziele gleich geblieben sind. Die historischen Windows-Messungen stammen aus den verlinkten Berichten. Eine identische Fahrt über ganze Runden lässt sich daraus nicht ableiten.

## Eigenmodus · Warum die Fahrten trotz gleicher Lenkziele abweichen

**Eigen hat auf den sieben Kursen dieselben Haupt- und Nebenlinien wie Classic.** Das gilt auch nach der Aufbereitung der gerundeten Straßen. In den neun Eigen-Projekten 0.0.191, 197, 206, 225, 226, 287, 290, 332 und 336 stimmen je 14 Varianten und alle 78.168 festen Zielabfragen mit den Classic-Vergleichswerten überein. [Die Probe](linien.gd) lädt Eigen über `Drive.choose()` in einem frischen Profil. Sie prüft die vom Spiel verwendeten Daten nach der Streckenauswahl einschließlich der Spiegelung.

Die zehn geprüften Einstellungen aus [Rules](../../game/classic/rules.gd) stimmen sowohl zwischen den Modi als auch zwischen diesen Ständen überein (SHA-256 beginnt mit `d8f25295cebc`). Geprüft sind Ampeldauer, Tempofaktor, Lenkwerte, Motor-, Haftungs- und Zugkrafttabellen der Gegner, Aufstellung, Belaghaftung, Fahrerprofile und Rückkehrkurve. Die Schalter für Hindernisse und Rückkehrwinkel sind separat erfasst. Eine lokal bearbeitete [eigen.json](../../game/classic/README.md) kann das Ergebnis ändern.

| Version und Commit | Unterschied oder gemeinsame Vorgabe |
| --- | --- |
| 0.0.191 `905387c` | [Variants](../../game/classic/variants.gd) übernimmt beim ersten Start die Classic-Werte. Die Vorlage enthält `countdown_seconds` = 200/36 s und `rival_speed` = 1. Eine geänderte Ampeldauer verschiebt den Befehlsablauf. Der Tempofaktor beeinflusst in [Field](../../game/tracks/field.gd) das Klassentempo und in [RivalDriver](../../game/tracks/rival_driver.gd) die Zugkraft. |
| [0.0.197](../0.0.197/README.md) `da86cab` | Die Vorgabe für `original_obstacle_centres` wechselt von `false` auf `true`. Eine ältere Eigen-Vorlage kann `false` behalten. Dann prüft das Spiel bei bestimmten Hindernissen weiter die Fahrzeugausdehnung. Ein neues Profil prüft wie Classic die Mitte. |
| [0.0.206](../0.0.206/README.md) `efeeb4a` | `original_return_heading` erlaubt bei `false` eine andere Drehung und Ausrichtung nach einer Rücksetzung. Ohne Eintrag gilt wie in einer neuen Vorlage die Classic-Regel. |
| [0.0.226](../0.0.226/README.md) `d994dcb` | [Level](../../game/tracks/level.gd) ändert in Lost Ruins für Eigen die zwölf nassen Rastereinträge der drei Wasserfallabschnitte von 6 auf 16. Der Belag bleibt nass, an der oberen Straße ist nun ein Absturz möglich. |
| 0.0.260 `e77e8a7` | Auf allen sieben Eigen-Kursen entstehen [gerundete Fahrbahnen](../../game/tracks/road_curves.gd), ein [verfeinertes Reifenraster](../../game/tracks/curve_grid.gd) und angepasste Banden. Die Reifen erhalten die Höhe der jeweiligen neuen Dreiecksfläche. Bei blockierten Auflageproben kann die Bandenprüfung zusätzlich den tatsächlichen Karosserieumriss verwenden. |
| 0.0.267 `bb2daba`, 0.0.272 `0fb08f0` | Das Reifenraster erhält einen Index mit kleineren Suchzellen. Auf gerundeten Straßen grenzt `Field._nearby()` die zu prüfenden Hindernisse vorab räumlich ein. Die Abstandsprüfungen pro Wagen bleiben erhalten. |
| 0.0.277 `fdec269`, 0.0.284 `0de08ae` | Auf Snake Island ändert sich unter anderem die Leuchtturmkurve. In Tokyo Bullet erhält der Hafen eine eigene Wasserfläche und Aufprallberechnung. |
| [0.0.290](../0.0.290/README.md) `7dc7ecc` | [RoadCache](../../game/tracks/road_cache.gd) lädt bei passender Signatur die vorbereitete Eigen-Fahrbahn einschließlich Raster und Banden. Der Cache enthält keine eigenen KI-Lenkziele. |

Die Tabelle zählt die Fahrbahndreiecke in `level.road` nach dem Laden. Beide Orientierungen lieferten dieselben Anzahlen. In 0.0.191, 197, 206 und 225 stimmten die Rasterstreifen `surface_grid.strips` beider Modi in allen 14 Varianten überein. In 0.0.226 unterscheiden sie sich nur in Lost Ruins, normal und gespiegelt, bei weiterhin 598 Fahrbahndreiecken. In den vier Ständen ab 0.0.287 unterscheiden sie sich auf allen sieben Kursen in beiden Orientierungen.

| Kurs | Classic 0.0.336 | Eigen 0.0.336 |
| --- | ---: | ---: |
| Moosejaw Falls | 1.254 | 9.864 |
| Gold Rush | 508 | 4.323 |
| Snake Island | 990 | 8.190 |
| Lost Ruins | 598 | 5.130 |
| Yodel Peaks | 1.377 | 10.267 |
| Cape Thor | 639 | 4.339 |
| Tokyo Bullet | 1.214 | 8.626 |

**Vor und nach der Einführung des Kurvencaches** stimmen die Prüfsummen über die Fahrbahnpunkte und Rasterstreifen in Eigen je Strecke und Orientierung überein. Die SHA-256-Prüfsumme der 14 `ROAD`-Zeilen beginnt in 0.0.287, 290, 332 und 336 mit `b4cd424169da`. Der Vergleich umfasst weder die Suchindizes des Rasters noch die Banden oder beweglichen Hindernisse. Das lokale Projekt 0.0.287 enthält in `Field` und `RivalDriver` bereits zusätzliche Regeln für Autobahnland. Diese Lenk- und Rücksetzfunktionen werden bei der Prüfung der Streckendaten nicht aufgerufen. Die geprüften Skripte für Variante, Regeln, Streckenauswahl, Streckendaten und Rennlinie stimmen mit `a04ce07` überein.

### Cape Thor bei Grün

Auf Cape Thor erfasst [feld.gd](feld.gd) in 0.0.335 und 0.0.336 denselben Unterschied. Gemessen wurde das erste Feld mit Spieler Ignition (10) ohne Eingabe, Profi, voller Ampel, Startwert 2606 und aktivierten Hindernissen. Beim ersten Datensatz nach Grün (`tick=0`) stimmen für jeden der fünf Gegner Weg, Lenkabschnitt, projizierter Abschnitt und Wegmaske zwischen Classic und Eigen überein. Die horizontalen Positionen unterscheiden sich bereits um **0,244 bis 5,074 mm**.

Bei Enforcer auf Platz 4 liegt der Mittelwert der vier Auflagehöhen in Eigen um 10,220 mm tiefer. Beim Schulbus auf Platz 5 beträgt der Lenkwert in Classic 11,552 und in Eigen 2,965. [GridBody.advance()](../../game/tracks/field.gd) liest schon während der Ampel die Reifenproben und bewegt die Wagen bei angezogener Bremse. Die KI entscheidet bereits vor Grün. Damit können sich die Ausgangszustände trotz gleicher Torpunkte unterscheiden. Aus der Messung allein lässt sich der Anteil der Fahrbahn an einem einzelnen Lenkbefehl nicht bestimmen.

Bei Enforcer unterscheidet sich der Wegwert erstmals in Schritt 14 und der daraus abgeleitete Abschnitt in Schritt 91. Dann liegt der Wegwert in Classic noch 4,3 mm vor dem Nullpunkt und in Eigen bereits 6,2 mm dahinter. Den Lenkabschnitt 0 melden beide. Erst in Schritt 274 weichen bei diesem Wagen auch die Lenkabschnitte voneinander ab.

Zum Nachprüfen in 0.0.336 die ersten fünf Datenzeilen und die Ausgabe von [spur.py](spur.py) vergleichen.

```sh
profil=$(mktemp -d)
for modus in classic eigen; do
    option=
    if [ "$modus" = eigen ]; then option=--eigen; fi
    XDG_DATA_HOME="$profil/$modus" ~/.local/bin/godot4.8 --headless --fixed-fps 120 \
      --path build/Klassik-Godot-F5/current --script "$PWD/reports/0.0.336/feld.gd" \
      -- 5 2 field "$profil/$modus.csv" "$profil/$modus-spur.csv" $option
    head -n 6 "$profil/$modus-spur.csv"
done
python3 reports/0.0.336/spur.py "$profil/classic-spur.csv" "$profil/eigen-spur.csv" --spieler 10 --platz 4
```

## Gold Rush · Rücksetzung nach dem Sprung

Im [Taktvergleich](../../game/tests/rival_clock.gd) erfasst die Stichprobe bei Schritt 1.440 einen unsichtbaren Wagen auf Startplatz 1. [gold.gd](gold.gd) grenzt den Vorgang in 0.0.335 auf einzelne 72-Hz-Schritte ein. Die Probe übernimmt den Aufbau von `simulate(1,72,true)` mit Klasse 2, Modell 9 auf Platz 1, ausgeblendetem Spieler und ohne bewegliche Hindernisse. Die Simulation startet ohne Ampelvorlauf und endet mit der ersten Landung oder Rücksetzung nach der Schanze.

Der Fahrer aktiviert Nitro in Schritt 1.248 bei 821,54 m. In Schritt 1.302 erreicht er bereits 295,12 km/h entlang der Strecke. In 1.303 stößt er mit dem Wagen auf Startplatz 5 zusammen. In 1.304 hebt er ab und fliegt über die Landefläche hinaus. In **Schritt 1.435** nach 131 Flugschritten liegt die Unterseite bei 13,399 m. Sie unterschreitet damit die Abbruchhöhe von 13,711 m, acht Meter unter dem Landemarker. Die [Flugprüfung](../../game/tracks/rival_flight.gd) findet keine Fahrbahn darunter. Die vier Bodenproben melden `[90, -1, -1, -1]`. [Field](../../game/tracks/field.gd) beginnt die Rücksetzung ohne Wasserkontakt bei 980,388 m, zuletzt bestätigtem Abschnitt 81 und Zielindex 82.

| Versuch | Absprungschritt | Horizontales Tempo beim Absprung | Ergebnis |
| --- | ---: | ---: | --- |
| Unverändertes Gegnerfeld | 1.304 | 302,83 km/h | Rücksetzung 1.435 |
| Andere Gegner vor Schritt 1.303 entfernt | 1.304 | 303,15 km/h | Rücksetzung 1.435 |
| Nitro nur für Platz 1 ab Schritt 1.200 unterbrochen | 1.319 | 191,90 km/h | Landung 1.393 trotz Kontakt mit Platz 4 in 1.359 |
| Platz 1 von Beginn an allein | 1.261 | 195,15 km/h | Landung 1.336 |

Der Stoß an der Schanze ist für die Rücksetzung in diesem Lauf entbehrlich. Ausschlaggebend ist der weite Sprung nach der Nitro-Beschleunigung. Die dritte Probe lässt den Aktivierungsbefehl zu und ruft vor dem nächsten Bewegungsschritt `turbo.interrupt()` auf. Die Gegenproben verändern nur die Testszene. Ob Windows unter derselben Anfahrt ebenfalls Nitro auslösen und die Landung verfehlen würde, ist offen.

```sh
~/.local/bin/godot4.8 --headless --path build/Klassik-Godot-F5/current \
  --script "$PWD/reports/0.0.336/gold.gd"
```

## Linien lokal nachprüfen

Vorausgesetzt sind die vollständige Git-Historie, Python 3, `build/ignition/Original` und der zugehörige lokale Import unter `build/strecken`. Die erste Zeile prüft allein die Importe. Der zweite Aufruf ergänzt die genannten konvertierten Projekte. Jeder vorhandene Projektpfad kann einzeln angegeben werden. 46 bezeichnet das ältere VQI3-Format des Projekts 0.0.47 und 335 die vollständigen Vergleichsdaten ab 0.0.153. Die Prüfsumme der Lenkziele verwendet Godot 4.8 stable unter Linux x86-64 und schließt die ungerundeten Winkel ein.

```sh
python3 reports/0.0.336/linien.py
python3 reports/0.0.336/linien.py --godot ~/.local/bin/godot4.8 \
  --projekt 46 build/Klassik-Godot-047 \
  --projekt 335 build/Klassik-Godot-153 \
  --projekt 335 build/Klassik-Godot-198 \
  --projekt 335 build/Klassik-Godot-287 \
  --projekt 335 build/Klassik-Godot-332 \
  --projekt 335 build/Klassik-Godot-F5/current \
  --eigen build/Klassik-Godot-191 \
  --eigen build/Klassik-Godot-197 \
  --eigen build/Klassik-Godot-206 \
  --eigen build/Klassik-Godot-225 \
  --eigen build/Klassik-Godot-226 \
  --eigen build/Klassik-Godot-287 \
  --eigen build/Klassik-Godot-290 \
  --eigen build/Klassik-Godot-332 \
  --eigen build/Klassik-Godot-F5/current
```

Die Ausgabe nennt den Dateinamen der Strecke, die Spiegelung (0 oder 1) und die vollständigen SHA-256-Werte für Hauptlinie, Nebenwege und KI-Daten. `--eigen` verwendet je Projekt ein neues temporäres Linux-Profil. `RULES` zeigt die beiden Schalter und die Prüfsumme über die zehn Einstellungen. `ROAD` zeigt die Dreieckszahlen in Classic und Eigen, die Übereinstimmung der Rasterstreifen und die Prüfsumme über die Eigen-Fahrbahnpunkte und Rasterstreifen. Die Originaldaten, erzeugten Szenen und Binärdateien bleiben lokal.
