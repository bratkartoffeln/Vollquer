# 0.0.39 · Motoren und Drehzahlmesser

## Was sich beim Fahren ändert

Vor Grün kann der Spieler den Motor hochdrehen. Beim Anfahren und Bremsen beeinflusst der Schlupf die Drehzahl. Nach dem Hochschalten fällt sie ab. Im Rückwärtsgang verwendet der Motor die eigene Geschwindigkeitskurve. Im Sechserfeld spielt jeder Wagen zwei durchgehende Schleifen. Fahrzeuge außerhalb der Hörweite, während der Rückkehr zur Strecke und nach dem Ausscheiden verstummen. In der Pause schweigen alle Motoren. Die Minikarte bleibt sichtbar.

## Vergleich mit der Windows-Fassung

Die Testkopie des hochgeladenen Archivs lief separat unter Wine. Die Aufzeichnung umfasste Zeitrennen mit Monster in Japan sowie Bug und Coop in Kanada. Ein weiteres Rennen in Kanada mit School Bus und fünf Gegnern diente dem Abstandsvergleich.

Für drei Zeitrennen wurden aufeinanderfolgende identische Paare aus Motorwert und Kanaleinstellungen zusammengefasst. Bei 513 von 517 Zuständen ergab die Wiedergabe des gemessenen Motorwerts über die Tabellen exakt dieselben beiden Abspielraten und Lautstärken wie die Windows-Fassung. Im Sechserrennen wurden je Fahrzeug alle unterschiedlichen Kombinationen aus Gang, Motorwert und Kanaleinstellungen gezählt. Bei 1.492 von 1.497 Kombinationen stimmten beide Abspielraten überein. Das prüft die Umsetzung der Tabellen. Der tatsächliche Fahrverlauf in Godot kann davon abweichen.

| Monster in Tokyo Bullet | Motorwert | Abspielrate Idle in Hz | Abspielrate Revs in Hz |
| --- | ---: | ---: | ---: |
| Vier Schritte Vollgas vor Grün | 51,775 | 66800 | 32600 |
| Erster Gang bei 73,1 km/h | 36,960 | 56000 | 22400 |
| Erster Gang bei 136,1 km/h | 68,640 | 78800 | 44000 |
| Zweiter Gang bei 150,8 km/h | 55,809 | 69800 | 35000 |
| Rückwärts bei 45,7 km/h | 37,400 | 56600 | 23000 |

Der [Importer](../../tools/local_game.py) liest je Fahrzeug vier Kurven mit jeweils 200 Einträgen aus ENGINE.INF und zwei Aufnahmen aus dem gleichen Ordner. Der letzte Schleifenpunkt hängt vom WAV- oder GF1-Format ab. Die Tonaufnahmen liegen im konvertierten Projekt als unkomprimierte 8-Bit-PCM-Daten in Godot-Ressourcen vor. Der Vergleich der geladenen Ressourcen mit der lokalen Importdatei ergab identische Werte für alle 22 Signale, Schleifenenden und elf Profile.

Die [Motorsteuerung](../../game/tracks/handling.gd) berechnet 36-mal pro Sekunde den normierten Motorwert. Der Zeiger nähert sich pro Schritt um ein Viertel der Differenz dem Zielwinkel an. Der Ausschlag beträgt höchstens 270 Grad. Die [Tonsteuerung](../../game/tracks/engine_voice.gd) schneidet die Nachkommastellen des Motorwerts vor der Verdopplung ab. Der Lautstärkeindex liegt um eins vor dem Frequenzindex.

Die Windows-Fassung gewichtet den horizontalen Abstand zum Spieler mit 0,8 und blendet den Ton bis 1.500 gewichtete Karteneinheiten aus. Am Start lag der erste Gegner bei 60.840 von 65.536 Lautstärkeeinheiten. Bei bewegten Fahrzeugen gab es Abweichungen zwischen den aus den Positionen berechneten Lautstärken und den ausgelesenen Kanalwerten. Position und Ton wurden nacheinander erfasst. Der Schlupf der Gegner beruht in Godot auf Zugkraft, Belag und Bremszustand. Die gemeinsame Ausgangslautstärke von 0,21 pro Motorinstrument lässt Platz für Reifen und weitere Effekte. Eine identische Gesamtmischung ist noch nicht belegt.

## Prüfung

- Der [Motortest](../../game/tests/motors.gd) prüft beide Instrumente aller Wagen, ungültige Importe, Messpunkte, Drehzahlmesser, freien Motorlauf, Schaltung, Rückwärtsfahrt, Abstand, Pause, Rückkehr und den Wechsel ins Zeitrennen.
- Sechs getrennte Aufnahmen aus dem Godot-Mischer enthielten jeweils ein Signal. Die gerenderten Ansichten am Start und im Rennen zeigten die Zeigerbewegung und die Minikarte. Menü und lokales Duell liefen im Grafiktest.
- In der neuen Konvertierung und der bearbeitbaren Arbeitskopie bestanden je zehn Tests für Klassikstart, Motoren, Reifen, Streckenphysik, Fahrzeugkontakt, Kamera, Wasser, Fahrversuch, Turbo und Fahrverhalten. Beim parallelen Lauf meldete Jolt kurzzeitig zu viele gleichzeitige Aufträge. Beide Einzelwiederholungen des Fahrverhaltenstests liefen ohne Warnung.
- Die ZIP-Prüfung und der Vergleich der geänderten Skripte, Profile und Tonressourcen mit der Arbeitskopie bestanden. Die Originaldaten bleiben außerhalb des Repositorys.
