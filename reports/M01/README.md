# M01 · Fahrmodellvergleich für den Kiesel 73

**Easy Vehicle Physics ist die Grundlage für M02.** Beide getesteten Radmodelle erfüllen die Kontakt-, Zustands- und Sprintkriterien. Für Easy genügt ein externes Radskript mit eigenen Parametern. Advanced benötigt zusätzlich das Pacejka-Modell und Anpassungen an die sonst eingebundenen Reifenkurven. Easy trifft beim Sprint in allen zehn Versuchen denselben Tick. Advanced liegt näher am Ziel von 8,3 s und streut um höchstens einen Tick. Das kleinere Integrationspaket gibt den Ausschlag. Tab hält beide Varianten zugänglich.

| Median aus je zehn Versuchen | Easy | Advanced |
| --- | ---: | ---: |
| 0–100 km/h | 7,750 s | 8,475 s |
| Bremsweg ab 100 km/h auf Asphalt | 46,24 m | 58,48 m |
| Bremsweg ab 100 km/h auf Schotter | 73,09 m | 90,07 m |
| Effektiver Radius bei gleicher Eingabe | 31,97 m | 16,14 m |
| Flugzeit über die Rampe | 0,808 s | 0,817 s |
| Controllerzeit beim Sprint, Median der p95 für einen Wagen | 0,125 ms | 0,130 ms |
| Controllerzeit beim Sprint, Median der p95 für acht Wagen | 0,863 ms | 0,925 ms |

Die Tabelle zeigt die Fahrwerte des ersten Wagens. Die Werte für ein und acht Fahrzeuge stimmen auf die angezeigte Genauigkeit überein. Das gleiche Gaspedal ergibt in der Kreisfahrt unterschiedliche Geschwindigkeiten. Der Radius beschreibt die gefahrene Bahn und genügt allein für keine Aussage über die maximale Querhaftung. Die Laufzeitbereiche überschneiden sich. Hintergrundlast und die Auflösung in Mikrosekunden begrenzen den Vergleich.

[Alle Mediane, p95 und maximalen Abweichungen](results.md) · [200 Einzelmessungen mit Endzustand](runs.log) · [30 FPS](fps30.log) · [60 FPS](fps60.log) · [144 FPS](fps144.log) · [Aufnahme](start.png)

## Was gemessen wurde

Am 25.12.2026 unter Linux x86_64 auf Intel Core i7-2600 mit Godot 4.8.stable.official.6b1d9928d, Jolt und festen 120 Hz. Die Messung läuft headless mit vorgegebenem Zeitschritt ohne Zufall. Sichtprüfung auf einer GTX 1050 Ti, NVIDIA 580.196.07, OpenGL Compatibility, 1280 × 720. Der [Quellnachweis](../../docs/Abhaengigkeiten.md) beschreibt die Änderungen an den beiden MIT-Bibliotheken. Der Versuch isoliert Radaufhängung, Raddrehmoment und Reifenkraft. Beide laufen unter einem gemeinsamen eigenen Antrieb. Die Ergebnisse lassen sich daher nur auf diese Kombinationen übertragen.

Die Katalogwerte von V01 liefern 860 kg und 2,28 m Radstand. Der Schwerpunkt liegt 0,48 m hoch bei 60 % statischer Vorderachslast. Die Spur beträgt 1,47 m, der Radradius 0,29 m. Der [Versuchsaufbau 1](../../game/drive/kiesel.gd) legt die übrigen Startwerte offen. Die Federung trägt die statische Radlast bei 80 mm Einfederung von 200 mm und verwendet 67,5 % der kritischen Dämpfung. Die geschätzten Hauptträgheiten betragen 950/1160/330 kg m². Die Vollastkurve interpoliert zwischen 1.000 und 7.000 U/min in Tausenderschritten, mit rund 86 kW bei 6.000 U/min. Fünf Gänge, 3,92 Achsübersetzung, 90 % Wirkungsgrad, 68 % Bremsanteil vorn, Luftwiderstandsbeiwert 0,32 und Rollwiderstände 0,012/0,029 sind Startannahmen.

Der [Runner](../../game/tests/compare.gd) nutzt dieselbe step-Schnittstelle wie die Tastaturfahrt. Nach 120 Aufwärmticks je Modell und Feldgröße prüft er die binäre Übertragung des Zustands einschließlich Pose, Geschwindigkeiten, Schaltzustand und vier Radzuständen sowie die Ablehnung eines fremden Modells. Jeder Lauf startet durch Zurücksetzen desselben Wagens. Alle Fahrzeuge erhalten dieselbe Eingabespur. Bei acht Fahrzeugen sind gegenseitige Kollisionen deaktiviert, die Bodenkollision bleibt aktiv. Die zusätzliche Last entsteht durch sieben weitere vollständige Physikkörper. Die Endprüfung gilt für alle Wagen.

| Manöver | Eingabespur und Auswertung |
| --- | --- |
| Sprint | Aus dem Stand 1.920 Ticks Vollgas. Erster Tick mit mindestens 100 km/h. |
| Bremsen | Rollstart mit 100 km/h und passender Raddrehzahl, sofort Vollbremsung. Weg bis höchstens 0,5 km/h. 960 Ticks auf Asphalt bzw. 1.200 auf Schotter. |
| Kreis | Start mit 11 m/s, Gas 0,10, Lenkung −0,23 über 2.160 Ticks. Weg durch absoluten aufsummierten Gierwinkel in Radiant. Mindestens eine Umdrehung. |
| Rampe | Start mit 17 m/s, ohne Gas über 960 Ticks. Flugzeit aus Ticks ohne Radkontakt. Keine Reifenkraft in der Luft, vier Kontakte nach der Landung. |

In den JSON-Zeilen steht `end` für X/Y/Z in Metern, Geschwindigkeitsbetrag in m/s, Gang, U/min und Kontaktzahl des ersten Wagens. `value` steht für die jeweilige Fahrmessung. `p50_us`, `p95_us` und `max_us` messen alle Controlleraufrufe eines Ticks zusammen. Die Felder mit `cycle_` umfassen zusätzlich die Zeit bis zum nächsten Physiksignal mit Jolt und gegebenenfalls einem Framewechsel. Die Auswertung nutzt das 95. Perzentil nach nächsthöherem Rang und die größte absolute Abweichung vom Median. Bei zehn Wiederholungen entspricht p95 dem Maximum. Die drei zusätzlichen Zeitversuche mit simuliertem Bildtakt ergeben 0 % Spanne für Sprint und Asphaltbremsung. Die reale Renderleistung bleibt offen.

## Nachvollziehen

Vom Hauptordner aus mit Godot 4.8-stable als `godot`. Lokal wurde der in [M00](../M00/README.md) dokumentierte Pfad unter /tmp verwendet.

```sh
python3 -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --quit-after 120
godot --headless --path game --fixed-fps 60 --script tests/headless.gd
godot --headless --path game --fixed-fps 30 --script tests/compare.gd > reports/M01/runs.log
godot --headless --path game --fixed-fps 30 --script tests/compare.gd -- --timing > reports/M01/fps30.log
godot --headless --path game --fixed-fps 60 --script tests/compare.gd -- --timing > reports/M01/fps60.log
godot --headless --path game --fixed-fps 144 --script tests/compare.gd -- --timing > reports/M01/fps144.log
python3 tools/compare_results.py > reports/M01/results.md
godot --headless --path game --export-pack Linux /tmp/vollquer-tools/vollquer-m01.pck
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m01.pck --fixed-fps 60 --script res://tests/headless.gd
```

Der erste Test mit acht Wagen in einer Reihe ergab zwei fehlgeschlagene Endprüfungen nach der Rampe. Für die isolierte Lastmessung fahren sie jetzt quer versetzt ohne gegenseitige Kollision. Der alte Bodenstrahl lag direkt auf der neuen Belaggrenze. Die Regression prüft beide Spurmitten. Nach den Korrekturen bestanden die 200 Läufe und alle 218 In-Game-Prüfungen im Quellprojekt und im isolierten Paket. Nach der zusätzlichen Absicherung des Zustandstransfers bestand auch der Kurzlauf mit `-- --quick` über 20 Kombinationen. Die Python-Suite bestand mit 11 Tests und die ENet-Probe mit 240 Ticks, 8 Landungen und 7.680 Treffern.

Bei gleichzeitig laufenden Godot-Prozessen meldete Jolt im ersten 30-FPS-Zusatzversuch einmal eine volle Job-Warteschlange. Der isolierte Wiederholungslauf blieb ohne Warnung und ergab dieselben Fahrwerte. Die 200 Hauptläufe waren von dieser Meldung nicht betroffen.

Offen bleiben menschliche Fahrbewertung, physisches Gamepad, andere Betriebssysteme, unabhängige Netzteilnehmer und die Langzeitmessung mit kompletter Rennsimulation auf Zielhardware. Die Momentaufnahme belegt die Darstellung. Eine vollständige Spielrunde folgt in späteren Aufträgen.
