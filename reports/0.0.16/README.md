# 0.0.16 · Klassik-Fahrphysik

## Übernommene Daten

Der [Importer](../../tools/import_physics.py) liest für jeden der elf Wagen Masse, Haftung, Turbo, Ladewert und drei Kennlinien mit jeweils vier Stützstellen aus der lokalen Spieldatei. Die erste Kennlinie gehört zum Rückwärtsgang. Der Ladewert steht in der letzten Spalte mit zwölf Gleitkommazahlen vor den Kennlinien und wird im Spiel zum Ladestand addiert. Die zehn Belagwerte werden je Radkontakt ausgewertet.

Die Datei `handling.vqh` mit Kennung VQH2 erweitert die bisherigen 880 Bytes um elf Datensätze zu je 36 Bytes. Die Godot-Konvertierung trägt die Werte in die Fahrzeugszenen ein. Ältere Projekte mit zwei Kennlinien und VQH1 bleiben lesbar und verwenden Ersatzwerte für Rückwärtsfahrt und Ladetempo. Für vollständige Daten den Import wiederholen oder in einen neuen Ordner konvertieren.

## Fahrmodell und Grenzen

Die importierten Wagen behalten die Radaufhängung und die Jolt-Kollisionen. Den Antrieb übernimmt jetzt allein die Kennlinie des aktiven Gangs. Ihre interpolierte Zugkraft wirkt abhängig von Fahrzeugmasse und Bodenhaftung. Eine Lenkbewegung dreht den horizontalen Geschwindigkeitsvektor zur Fahrzeugachse. Der Belag begrenzt, wie schnell er folgen kann. Die Handbremse lässt das Heck weiter ausschwenken. Die Fahrphysik benötigt dazu keine Streckenpunkte.

Die Umrechnung auf Godot-Einheiten, die Anfahrbegrenzung, die Schaltzeiten, Lenkung, Bremsen, Rollwiderstand und die zeitliche Skalierung des Turbos sind Näherungen. Die beiden Geschwindigkeitsfaktoren 0,38 und 0,37 m/s je Tabelleneinheit orientieren sich an den beiden Geschwindigkeitsplateaus. Für die Vollquer-Wagen bleibt der bisherige Antrieb aktiv.

## Fahrvergleich

Schulbus im kanadischen Zeitrennen ohne Turbo. Die Referenz für den Start stammt aus dem [ersten Versuch](../0.0.12/README.md). Für Bremsen und Rückwärtsfahrt lief eine separate Kopie der bereitgestellten Windows-Fassung unter Wine. Die Originalwerte sind gerundete Bildschirmablesungen. Die Messpunkte dienten zum Abstimmen, die Eingabe- und Bildzeiten schwanken.

| Messpunkt | Original in km/h | Godot in km/h |
| --- | ---: | ---: |
| 0,5 s ab Gas | 26 | 28 |
| 1,0 s | 112 | 115 |
| 1,5 s | 125 | 124 |
| 2,0 s | 166 | 166 |
| 2,5 s | 171 | 171 |
| Beginn der Vollbremsung in einem zweiten Lauf | 164 | 163 |
| Nach 0,70 s Bremsen | 11 | 10 |
| Nach weiteren 0,70 s mit gehaltener Bremse, rückwärts | 58 | 55 |

Der [Fahrtest](../../game/tests/driving.gd) gibt dem Bus nach 1,9 Sekunden Vollgas für 0,65 Sekunden vollen Rechtsausschlag. Nach drei Sekunden steht er bei 70,1° Richtungsänderung. Beim zweiten Versuch mit allen elf Wagen beginnt das Lenken 47 Meter nach dem Start und endet bei 58° Richtungsänderung. Alle elf erreichen den Kurvenausgang ohne Bandenkontakt mit 160 bis 186 km/h. Das ist eine Funktionsprüfung in Godot. Die übrigen Fahrzeuge und Kurven wurden nicht einzeln gegen das Original vermessen.

Beim separaten Geradeaustest ohne Lenken erreicht der Wagen Ignition vor dem letzten Messpunkt bereits die Bande. Das Tempo nach dem Aufprall schwankte zwischen 117 und 157 km/h. Der Wert nach 2,5 Sekunden eignet sich bei diesem Wagen daher nicht als Messung der Höchstgeschwindigkeit.

## Wiederholen

Mit den lokal konvertierten Standarddaten und Godot 4.8 im Projektordner ausführen.

```sh
python3 -m unittest discover -s tests
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/fleet.gd
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/driving.gd
```
