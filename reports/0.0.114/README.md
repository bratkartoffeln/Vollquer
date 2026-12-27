# 0.0.114 · Polizeisirene beim Nitro

## Windows-Fassung

Die beiden lokalen Dateien `Boost/03_siren.pat` und `Boost/07_cop.pat` sind bytegleich. Sie enthalten jeweils 15.777 Mono-Abtastwerte. Den Unterschied macht die Wiedergabe.

| Aufruf | Aufnahme | Abtastrate | Pegel vor Entfernungsdämpfung | Durchläufe |
| --- | --- | --- | --- | --- |
| Fahrzeugton bei `0x443422` | `07_cop` | 22.000 Hz | 100 % | 1 |
| Zusatzton bei `0x4434cf` | `03_siren` | 22.100 Hz | 87,5 % | 2 |

Der zweite Aufruf gilt für Fahrzeug 3. Die Windows-Fassung prüft zuvor die laufende Stimme am Fahrzeug bei Offset `0x5c4`. Der Ton erhält die Abtastrate aus dem PAT-Kopf über `0x4584c6` und `0x457ad4`. Der Mischer setzt bei `0x4672a4` die Abspielposition zurück und verringert bei `0x4672b9` den Wiederholungszähler von eins auf null.

## Wiedergabe in Godot

[Arcade FX](../../game/race/arcade_fx.gd) verwendet dieselbe lokal importierte Aufnahme für beide Stimmen. Ein Versuch mit Godot 4.8 ergab bei geändertem `pitch_scale` der Wiedergabeliste identische Tonwerte. Deshalb erhält eine Kopie der Tonressource direkt die zweite Abtastrate. Die zweite Stimme dauert rund 1,43 Sekunden. Sie kann nach dem Ende des Schubs weiterklingen.

Jeder Fahrer hat eine eigene Stimme. Beide Kanäle folgen der Entfernung zur aktiven Kamera beziehungsweise den Fahrern im Duell. Beim Wechsel zu einem Gegner mit laufendem Nitro kann die Wiedergabe im zweiten Durchlauf einsetzen. Die Lautstärke beider Kanäle zusammen bleibt auf dem bisherigen Nitro-Pegel, damit die Überlagerung weniger leicht übersteuert. Das Verhältnis der Stimmen entspricht dem Windows-Aufruf. Die absolute Lautstärke des Windows-Mischers wurde nicht gemessen.

## Prüfungen

- Die [Tonprüfung](../../game/tests/course_audio.gd) vergleicht die gemischten Signale und prüft Laufzeit, Pegel, späten Einstieg, separate Fahrer, Stummschaltung und Wechsel zum Schulbus. Eine zusätzliche Messung mit `AudioEffectCapture` ergab bei einem Einstieg nach 0,9 Sekunden noch ein Signal und nach dem zweiten Durchlauf Stille.
- Nitro, Turbostart, Zielkameras und Klassikmenüs wurden in Godot geprüft. Auf Island bestätigen die [Streckenphysik](../../game/tests/hazards.gd) und der [Verkehrstest](../../game/tests/traffic.gd) weiterhin den Salto am aktiven Geysir und die Explosion beim Kontakt mit einer der beiden Vulkankugeln.
- 89 Python-Tests, sieben Minikarten, elf Nitroaufnahmen und 914 Einträge im lokalen Archiv wurden geprüft. Die Originaldaten bleiben lokal.
