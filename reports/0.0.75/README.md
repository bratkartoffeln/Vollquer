# 0.0.75 · Tonprüfung

Alle 130 WAV-, PAT- und XI-Dateien der lokalen Kopie stimmen byteweise mit dem hochgeladenen Archiv überein. Die [vollständige Liste](tondateien.csv) nennt den Abspielweg oder den offenen Punkt je Datei. Die elf ENGINE.INF-Dateien enthalten Steuerdaten und zählen nicht als Aufnahmen.

| Status | Dateien | Bedeutung |
| --- | ---: | --- |
| aktiv | 112 | In Godot ist der Ton einer Funktion oder einer Tonquelle zugeordnet. |
| offen | 15 | Die Zuordnung fehlt noch. |
| stumm | 2 | Der importierte Bremsklang hat in der Windows-Tabelle den Pegel null. |
| identisch | 1 | Die beiden Sirenendateien stimmen byteweise überein. |

Die Prüfung erfasst die Zuordnung im Code und die importierten Daten. Sie ist kein Hörvergleich aller 130 Aufnahmen im laufenden Rennen.

## Nitro und Fahrzeuggeräusche

- Die Windows-Fassung prüft bei `0x443291` den Ladezustand. Beim Begrenzen auf 100 spielt `0x443343` Gruppe 3, Ton 2 mit 22.000 Hz und vollem Pegel für die menschlichen Fahrer. Godot löst `02_ok.wav` beim Erreichen der vollen Ladung einmal aus. Die ursprüngliche Prüfung auf Überschreiten kann je nach Rundung einen Takt später erfolgen.
- `0x442599` wählt `01_klick.wav` mit Pegel 0x5000. Bei erneutem Drücken über 20 Prozent und unter voller Ladung folgt eine Sperre von 30 Takten. Die Startladung spielt keinen Bereitschaftston. Halten zündet in Godot weiterhin nur einmal.
- `0x44342a` nutzt das fahrzeugspezifische Signal. Für den Enforcer kann `0x4434cf` zusätzlich eine räumliche Sirene anfordern. Die zweite räumliche Stimme ist noch offen. Godot spielt die identische Aufnahme einmal.
- Beim Landen richtet sich der Pegel wie bei `0x4226e9` nach dem Rückprall. Die Rückkehr, kleine Explosionen an Splittern und das Geisterfahrzeug verwenden die Signale bei `0x42f562`, `0x43003e` und `0x41fda4`. Der Zeitpunkt beim Wiedererscheinen und die Mischung sind angenähert.

## Strecken

Die Abfrage ab `0x41bdf4` ordnet einer Markierung die Nummer aus dem PLC-Typ abzüglich 400 zu. Die erste Lawinenquelle verwendet Ton 0. Die Lautstärke ab `0x42aac0` folgt der horizontalen Entfernung bis 1.500 Karteneinheiten. Im Duell zählt die nähere Position. Für die Godot-Mischung bleibt eine Pegelreserve für die Motoren.

| Strecke | Tonquellen | Davon bewegt |
| --- | ---: | ---: |
| Kanada | 14 | 3 |
| USA | 8 | 2 |
| Karibik | 16 | 4 |
| Brasilien | 33 | 0 |
| Österreich | 6 | 1 |
| Island | 14 | 0 |
| Japan | 14 | 5 |

Zwei brasilianische Markierungen 408 und die japanische Markierung 407 haben keine gleich nummerierte Datei. Sie bleiben stumm. Für weitere Dateien ohne passende Markierung sind Sonderauslöser oder alternative Zuordnungen zu prüfen. Die Tonquellen verwenden lokale Ressourcen in `geometry/*_audio.res`. Lautstärke und Schleifenphase beim Wiedereintritt in die Reichweite können vom Original abweichen.

## Prüfung

85 Python-Tests bestanden. Der [Godot-Test](../../game/tests/course_audio.gd) prüft alle elf Turboladungen, Klick, Pegel, Stummschalten, Landung, Rückkehr, Geisterwagen und die 105 Quellen in beiden Richtungen. Der Grafiklauf prüfte außerdem die fahrzeugspezifischen Effekte, den Zieleinlauf und das eigenständige Projekt. Die sechs neuen Effektsamples wurden im Versionspaket mit den lokalen PCM-Daten verglichen. Alle sieben Geräuschressourcen, die Projektänderungen und die Minikarten stimmen im ZIP und in beiden Projekten überein.
