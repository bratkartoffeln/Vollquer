# 0.0.87 · Startturbo und Antrieb

Drücke **Shift** in der ersten Viertelsekunde nach Grün. Der Wagen erhält zusätzlich zum Motorschub 39 kleiner werdende Impulse in Fahrtrichtung. Wer die Taste schon vor Grün hält, hört während der Startampel ein regelmäßiges Klicken und zündet beim Start den normalen Turbo. Auch nach Ablauf des Zeitfensters funktioniert die normale Zündung.

## Vergleich mit der deutschen Windows-Fassung

Die Messungen stammen aus einer isolierten Kopie der bereitgestellten Dateien. Im kanadischen Zeitrennen stand der Schulbus in Klasse 2 an der Startlinie. Der Fahrer drückte zuerst die Turbotaste und gab knapp 0,4 Sekunden später Gas. Die Tabelle zeigt das Tempo entlang der Fahrzeugachse beim Entleeren des Turbos, jeweils gerundet.

| Druck auf die Turbotaste | Windows | Godot 4.8 |
| --- | ---: | ---: |
| Etwa 0,14 s nach Grün | 249 km/h | 255 km/h |
| Etwa 0,31 s nach Grün | 156 km/h | 153 km/h |

Die beiden Zeitpunkte entsprechen in Godot dem 17. und 39. Physikschritt. Die Zeitraster der Spiele und der Aufzeichnung unterscheiden sich. In der Windows-Aufzeichnung des schnellen Starts fehlt unter anderem die Zwischenstufe bei 52,5 Prozent. Die Ursache des verbleibenden Geschwindigkeitsunterschieds ist offen.

In sechs weiteren Fahrten mit Gegnern wurden Gaswechsel, das Zünden bei Fahrt und das Halten während der Startampel geprüft. Aus allen acht Fahrten ergaben sich **314 einzeln nachrechenbare Motorschritte** mit jeweils zwei aufeinanderfolgenden Ladeständen. Dafür wurde je Ladestand die erste verfügbare Messung verwendet. Mit aufgezeichnetem Tempo, vorheriger Kraft, Gang, Kraftreserve, Pedal und Restladung lag der größte Fehler unter 0,007 N. Dieser Vergleich prüft die Rechnung eines einzelnen Schritts. Er sagt nichts über die Abweichung einer ganzen Runde aus.

## Umsetzung

- Die [Eingabe](../../game/tracks/drive.gd) unterscheidet einen neuen Tastendruck von einer gehaltenen Taste. Die Auswahl bei `0x441695` und `0x421efe` prüft eine Zeit unter 0,25 Sekunden, die vorherige Eingabe und den aktuellen Schub. Bei 0,14 Sekunden war in der Windows-Fahrt Modus 2 aktiv. Bei gehaltener Taste und bei späterer Eingabe war es Modus 1.
- Der [Turbo](../../game/tracks/turbo.gd) zündet bei voller Ladung. Im nächsten Motorschritt sinkt sie auf 97,5 Prozent. Die letzten Impulse gibt es bei 2,5 Prozent. Der Startbonus bei `0x4431c6` verwendet 20.000 N je Prozentpunkt und addiert je Schritt 0,01 m/s pro Prozentpunkt in Fahrtrichtung. Alle direkten Geschwindigkeitsimpulse zusammen ergeben 19,5 m/s.
- [Motor und Getriebe](../../game/tracks/handling.gd) speichern den gesamten Antrieb gemeinsam. Beim Gasgeben gehen 80 Prozent der bisherigen Kraft in den nächsten Schritt ein. Ohne Gas ersetzt der Rollwiderstand diesen Wert. Danach folgen der Anteil unter 20 m/s und die ladungsabhängige Kraft. Die Reifenhaftung begrenzt die übertragene Kraft. Die bisherige zusätzliche Grenze von 54 m/s² entfällt. Das gilt auch für die KI mit ihrer eigenen Turbostärke.
- Bei automatischem Gangwechsel gilt für die Kraft noch die bisherige Kennlinie. Bei einem Klassenfaktor von 1,3 greift die x87-Rechnung bei ganzen Vielfachen von 13 km/h auf den jeweils niedrigeren Tabellenwert zu. Der [Fahrtest](../../game/tests/driving.gd) prüft deshalb bei Enforcer und Ignition auch den letzten positiven Antriebswert vor dem Nullpunkt. In der freien Kurvenfahrt lenkt der Testfahrer bei Vegas nach 46 m ein. Die bisherigen 47 m bleiben als zusätzlicher Streifkontakt erhalten. Die Zeitmessungen mit Monster und Schulbus behalten ihre ursprünglichen Grenzwerte.
- Während der Ampel wiederholt sich der Klick bei gehaltener Taste alle 30 Motorschritte. Für den Startbonus fordert `0x4426d4` Gruppe 3, Ton 15 bei vollem Pegel an. Die Dateien in `GENERAL/SOUND/Boost` enden bei Nummer 14. Bei allen drei beobachteten Bonusstarts blieb die zugehörige Tonkennung null. Als Ersatz spielt Godot den vorhandenen Turboton bei vollem Pegel. Der Fahrzeugton bleibt erhalten.

## Prüfung

Der [Turbotest](../../game/tests/turbo.gd) prüft unter anderem die Startampel, die Zeitgrenze, 39 Impulse, Gangwechsel, Restkraft und den Pegel beider Startvarianten. Die gerenderten Bilder der vier Startversuche und aller elf Fahrzeuge liegen lokal in `build/Klassik-Godot-087-Pruefung/`. Die Minimap bleibt sichtbar.

88 Python-Tests und 24 Godot-Tests ohne Grafik bestanden. Im Rundentest beendeten alle 70 KI-Wagen ihre Runden auf den sieben Kursen und ihren Spiegelvarianten ohne aktiven Spieler und ohne Streckenhindernisse. Fünf Tests liefen zusätzlich im bearbeitbaren Projekt. Drei Grafiktests prüften den Startturbo, die Nitroeffekte und die Fahrzeugauswahl. Beide Auspuffrohre des Lkw sind auch in der Vorschau sichtbar. Alle 906 Dateien des lokalen ZIP stimmen mit dem Versionsordner überein. Das bearbeitbare Projekt enthält dieselben zwölf geänderten Dateien. Die sieben Minikarten wurden mit den Originaldaten verglichen. Originaldateien, Mitschnitte und konvertierte Projekte bleiben lokal.
