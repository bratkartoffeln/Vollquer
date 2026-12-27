# 0.0.149 · Zeitsteuerung beim Start

Die Windows-Fassung zählt beim Laden für die Ampel mehr Zeit als für die Fahrzeugbewegung. Dadurch kann sich auf derselben Strecke ändern, welcher Gegner bei Grün einen neuen Fahrbefehl erhält. Die [Startlogik](../../game/tracks/competition.gd) erfasst jetzt im Einzelspieler die Ladezeit. Der [Fahrzeugtakt](../../game/tracks/field.gd) läuft über Grün hinweg weiter.

## Beobachtungen aus der Windows-Fassung

- Bei `0x420b60` wird die Zeit in Millisekunden mit 0,036 multipliziert. Ein Bild wird ab einem vollen Schritt angenommen. Die Ampel wertet bei `0x420c8a` die gesamte Zeit seit dem Start aus. Die Bewegung erhält bei `0x420c3d` höchstens 10,8 Schritte pro Bild, also 300 ms.
- `0x4225f0` und `0x42354d` verbrauchen jeweils eine halbe Einheit. Auf ungeraden Durchläufen wechselt der Fahrer, auf geraden bekommt er seinen Befehl. Die Freigabe ab einem Ampelwert über 170 und die Umschaltung bei 200 erfolgen vor der Verarbeitung der Bewegungen des Bildes.
- Beim Wechsel auf Grün stellt `0x420cf6` die Rennuhr auf null. Die Fahrzeugbewegung behält den Rest des laufenden Schritts. In Brasilien waren das nach dem ersten Motorbefehl 1,968 Bewegungsschritte. Ein Schritt wurde sofort ausgeführt, 13,44 ms blieben bis zum nächsten Bild erhalten.

In Godot bleibt bei der üblichen Ampeldauer auch nach sehr langem Laden mindestens 1,5 Sekunden Vorlauf. Das ist eine eigene Begrenzung. Im Duell und im Netzwerk laufen beide Ansichten mit gemeinsamem Beginn nach dem Laden. Bei schnelleren Physikabfragen reserviert Godot den letzten Befehl eines angebrochenen Intervalls für den Wechsel der Ampel.

## Vergleich der Startbewegung

Einzelrennen auf Profi mit stehendem Schulbus. Für jede Strecke wurden die Zeitstempel der Windows-Bilder bis einschließlich Grün in beiden Godot-Versionen nachgespielt. Danach lief Godot mit 120 Hz und die Gegnerbewegung mit 72 Hz. Die Messung verwendet die zur gewünschten Rennzeit nächste Windows-Probe und in beiden Fassungen den zu diesem Zeitpunkt abgeschlossenen Bewegungsschritt. Daher unterscheiden sich einige Vergleichswerte von [0.0.148](../0.0.148/README.md), wo Godot immer genau bei zwei Sekunden abgelesen wurde.

Mittlere horizontale Entfernung der fünf Gegner von ihrer Windows-Position in Metern, rund zwei Sekunden nach Grün.

| Kurs | Erstes Bild in ms | 0.0.148 | 0.0.149 |
| --- | ---: | ---: | ---: |
| Kanada | 1137 | 0,16 | 0,17 |
| USA | 1378 | 3,81 | 2,37 |
| Karibik | 1311 | 1,02 | 0,33 |
| Brasilien | 3671 | 20,66 | 2,47 |
| Österreich | 3645 | 0,90 | 1,14 |
| Island | 3771 | 4,30 | 1,39 |
| Japan | 3780 | 1,00 | 0,32 |
| **Mittel** | | **4,55** | **1,17** |

Bei Grün stimmten alle 35 Rangierzähler und 32 von 35 ganzzahligen Lenkeingaben. In Brasilien fuhr der zweite Gegner nach 170 ms mit 7,53 m/s. Beim nächsten Lenkbefehl löschte er seinen Rangierzähler und fuhr nach dem Stoß weiter. In Kanada und Österreich war der Abstand nach zwei Sekunden etwas größer als vorher.

**Grenze des Vergleichs.** Im separaten Lauf über die Spielszene dauerte der Streckenaufbau in Brasilien nur 218 ms. Der Gegner setzte nach dem Stoß wieder zurück. Das Ergebnis mit den Windows-Bildzeiten gilt für die gemessene Startphase. Im Spiel werden weder streckenspezifische Ladezeiten noch die Entscheidungen einzelner Gegner vorgegeben.

## Prüfungen

Der [Starttest](../../game/tests/rival_clock.gd) verwendet pro Strecke vier Zeitstempel bis Grün. Er prüft die Rangierzähler aller Gegner, den nächsten Fahrer, die Bewegung und die Position des zweiten Gegners. Für Brasilien kommen die Prüfung vor und nach dem Stoß sowie feste Schritte mit 36, 72 und 120 Hz hinzu.

Der [Ausrolltest](../../game/tests/driving.gd) setzte Banana seit Einführung der fallenden Startaufstellung rund 75 cm über die Fahrbahn. In beiden Versionen wurden so 132 und 101 km/h gemessen. Mit vier Radkontakten zu Beginn erreichte Banana nach 0,5 und 0,8 Sekunden 100,0 und 76,4 km/h. Die Windows-Vergleichswerte von 101,54 und 77,27 km/h und die Toleranz blieben unverändert.

Die Fahrprüfungen, alle sieben Minikarten, die Nebenwege beider Streckenrichtungen und 89 Python-Tests bestanden. Zwei lokale Netzwerkprozesse bestätigten auf Island Salto, Explosion, Platzierungen und Zeiten. Alle 927 Archiveinträge wurden lokal geprüft. Originaldateien, Mitschnitte und konvertierte Projekte bleiben außerhalb von Git.
