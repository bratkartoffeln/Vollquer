# 0.0.34 · Rückkehr nach einem Unfall

## Was sich im Rennen ändert

Bei einer Explosion bleibt die Kamera zunächst am Unfallort. Dann folgt sie dem Weg zum Rücksetzpunkt. Blaue Sterne erscheinen und der Wagen fällt auf die Fahrbahn. Wenn zwei Wagen denselben Punkt brauchen, wartet der zweite, bis der erste weit genug gefallen ist. Im lokalen Duell sieht jeder Fahrer auch die Explosion des anderen Wagens, sofern sie im Bild liegt. Die Minikarte bleibt erhalten.

## Messungen in der deutschen Windows-Fassung

Die mitgelieferte Windows-Fassung lief unter Wine in einer separaten Kopie. Ein 66 Sekunden langes Rennen in Kanada mit unveränderten Streckendaten, Schulbus und fünf Gegnern auf Profi ergab sechs Unfälle auf den zwei Nebenwegen. In fünf Fällen wechselte der Abschnitt von −35 auf −37, einmal von −156 auf −158. Letzterer Fall beginnt direkt an der gemeinsamen Einfahrt. Das Vorzeichen wählt bereits den Nebenweg.

In weiteren Zeitrennen standen die Startmarkierungen in der Messkopie unmittelbar vor der zweiten kanadischen Rampe. Der Schulbus verfehlte den Sprung mit rund 16, 38 und 61 km/h beim Abheben. Trotz unterschiedlicher Aufprallorte kam er dreimal am gleichen Punkt auf der oberen Strecke zurück. Eine weitere Fahrt diente der Bildprüfung.

**Korrektur zu [0.0.25](../0.0.25/README.md)**

Die frühere Auswertung anhand der Bilder ordnete die Rückkehr dem unteren Erdweg zu. In den neuen Messungen blieb der gespeicherte Streckenabschnitt beim Aufprall unverändert. Die Nummer wechselte erst beim Absetzen von 2 auf 4 in der Messkopie. Das entspricht den Abschnitten 103 und 105 des regulären Godot-Kurses. Die untere Strecke bleibt von unten befahrbar. Der [Ebenentest](../../game/tests/decks.gd) prüft beide Richtungen und die gespiegelte Variante.

| Fahrzeug und Ort | Absetzpunkt in Godot-Koordinaten, jeweils X / Y / Z | Vergleich |
| --- | --- | --- |
| Schulbus, Holzrampe | −86,535 / 8,337 / −18,630 | Drei Anfahrten zum selben Ziel |
| Redneck, erster Nebenweg | −179,640 / 1,092 / −126,000 | Ein zweiter Wagen wartet am Ziel |
| Vegas, zweite Abzweigung | 196,110 / 1,302 / −54,675 | Auswahl der Nebenwegspalte |

Die Höhe bezieht sich auf den Fahrzeugboden beim Beginn des Falls. Der [Vergleichstest](../../game/tests/returns.gd) verwendet ausgewählte Zwischenpositionen aus den Messungen, dazu rechnerisch gespiegelte Positionen. Bei identischem Ausgangspunkt liegen die Abweichungen für diese Stützstellen unter 2 mm. Die gesamten Rennen werden dabei nicht nachgespielt.

## Rekonstruierte Regeln

- Die Abfragen bei `0x4250b6` und `0x426fb2` in Blei_win.exe behalten den Abschnitt bei, wenn sich der Wagen im Flug befindet. Beim Aufprall können daher die getroffene Oberfläche und die für die Rückkehr relevante Straße verschieden sein. Spieler und Gegner verwenden jetzt bei verfehlten Sprüngen den Abschnitt der Absprungrampe.
- Für die Explosion setzt die Routine bei `0x423c42` eine Länge von 80 Schritten. Das Ereignis für Wasser bei `0x423d0b` verwendet dieselbe Länge. Ab `0x42f56a` beginnt in den letzten 40 Schritten die Bewegung zum Ziel. Aus den Messzeiten folgt für diesen Ablauf ein Takt von 36 Hz. Die Freigabe erfolgt nach rund 2,22 Sekunden. Die [Fallbewegung](../../game/tracks/return_path.gd) verwendet anschließend wieder 72 Hz und dauert auf ebener Fahrbahn rund 0,69 Sekunden.
- Die horizontale Bewegung liest bei `0x435850` einen Wert aus der Tabelle bei `0x494478`. Der [Importer](../../tools/import_physics.py) prüft die 201 Werte und übernimmt sie lokal in `return.vqa` und ins editierbare Feld Return Curve in `classic/rules.tres`. Godot interpoliert zwischen benachbarten Werten. Ältere Projekte ohne Kurve verwenden einen geglätteten Übergang.
- Die Höhe steigt linear. Die Zielhöhe liegt 250 Originaleinheiten über der Abschnittsmitte. Der Fahrzeugboden liegt fünf Einheiten unter dem Bezugspunkt. Das ergibt 245 × 0,021 m über der Mitte. Die endgültige Bodenhöhe folgt der Fahrbahngeometrie.
- Vor der Freigabe prüft die Windows-Fassung ab `0x42f9e1` pro Achse einen Abstand unter 120 Karteneinheiten zu aktiven Wagen. In Godot entspricht das 5,40 m quer und längs sowie 2,52 m vertikal. Bei zwei fast gleichzeitigen Unfällen am ersten Nebenweg lagen zwischen den Freigaben im Original rund 0,54 Sekunden. Im Godot-Test mit 120 Hz beträgt der Abstand 0,475 Sekunden. Die Prüfung in Godot läuft häufiger als der Ereignistakt im Original.

## Prüfungen und Grenzen

55 Python-Tests bestanden. Godot 4.8 prüfte die Rückkehr, 88 Gegneranfahrten auf allen elf Rampen, Spielersprünge, Kuppen, die beiden Brückenebenen, Abzweigungen, Rennen, Fahrzeugkontakte, Turbo, Hindernisse, Fahrverhalten und die eigenständige Fassung einschließlich lokalem Duell. Eine zusätzliche Prüfung fand für die Abmessungen des Schulbusses in allen 1.519 Ausgangsabschnitten der sieben normalen Strecken eine freie Fahrbahnposition gegenüber den Banden.

Die gerenderten Aufnahmen zeigen die versetzte Explosion, den fallenden Bus mit blauen Sternen und das Duell mit der Explosion in beiden Ansichten. Die Feuerbälle verwenden die lokal importierten Grafiken BOOM und EXSMOKE. Anzahl und Bewegung der Teilchen, die Kameradrehung, der genaue Übergang in die Federung und der Schutz nach der Landung sind noch angenähert. Für Wasser und Felsen wird weiterhin dieselbe Explosion dargestellt.

Die 25 Projektdateien stimmen in `game`, `build/Klassik-Godot`, `build/Klassik-Godot-034` und im geprüften ZIP überein. Die Rückkehrkurve wurde zusätzlich nach dem Einlesen aus beiden Godot-Ressourcen und dem Archiv verglichen. Originaldateien, Rohmessungen und spielbare Ausgaben bleiben lokal.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/returns.gd
godot --headless --path game --fixed-fps 15 --script tests/decks.gd
godot --headless --path build/Klassik-Godot-034 --fixed-fps 15 --script tests/rival_jumps.gd
godot --path build/Klassik-Godot-034
```
