# 0.0.201 · Rückkehr nach einer Lawine

Die [Lawinenfahrt](../0.0.200/README.md) und die Rückkehr teilen sich bei Spielern und Gegnern eine Uhr. Bei freiem Absetzpunkt wird der Wagen 80 Schritte nach dem Treffer wieder sichtbar. Das sind bei 36 Hz rund 2,22 Sekunden. Die frühere Fassung zählte die ersten 31 Schritte doppelt und erzeugte beim Ausblenden zusätzlich eine Explosion. Die Landung folgt weiter der Fallbewegung mit 72 Hz.

## Ablauf im Windows-Effekt 10

| Abgeschlossene Schritte | Beobachtung |
| ---: | --- |
| 31 | Die letzte Bewegung im Schnee endet. Die Routine blendet den Wagen aus. |
| 32–41 | Die Position bleibt am Ende der Lawinenfahrt. |
| 42 | Die Rückkehrkurve beginnt. X und Z gehen vom Ende der Fahrt aus. Y verwendet die gespeicherte Höhe beim Treffer. |
| 61 | Die Routine ruft die Tonausgabe auf und fordert zehn Effekte vom Typ 11 an. |
| 80 | Bei freiem Ziel endet der Effekt und der Wagen wird freigegeben. |

Die lokale Emulation der deutschen Windows-Fassung führte 0x431fb0 mit Zähler 0 bis 79 aus. Beim Aufruf ab 0x4324c1 wurde ein festes Ziel vorgegeben. Die Kurve ab 0x435850 verwendete die originale Tabelle. Die Emulation protokollierte die Aufrufe für Ton und Partikel und ersetzte die externen Aufrufe für Darstellung, Audio und Absetzen. Die einzige angeforderte Effektgruppe war Typ 11 bei Zähler 60. Es gab keinen Auftrag für den Feuerball vom Typ 3.

Für die Schritte 31 bis 79 wurden alle 49 Wagenpositionen mit Godot verglichen. Die größte Abweichung lag bei 0,0000022 m, einschließlich einer Wiederholung mit gespiegeltem X. Bei der Freigabe setzt Godot den Wagen direkt über die Straße. Die Zielauswahl, die genaue Freigabeposition und das Warten auf andere Wagen sind durch diesen Versuch mit festem, freiem Ziel nicht belegt.

## Spiel und Netzwerk

[ReturnPath](../../game/tracks/return_path.gd) steuert den Neustartton und die einmalige Gruppe von zehn Rückkehrsternen. Die Bewegung der Sterne bleibt angenähert. Der bestehende Unfallzähler erfasst die Rückkehr wie bei Wasser weiterhin. Feuerball, Explosionsgeräusch und Kamerastoß entfallen bei der Lawine.

Im Netzwerk kennzeichnet der Sichtbarkeitswert 2 einen sichtbaren Wagen in der Lawinenfahrt. Der Gast merkt sich diesen Zustand beim Ausblenden. Die Paketlänge bleibt gleich. Der [Netzwerktest](../../game/tests/network.gd) mit `--snow` löst die Lawinenfahrt für den Gast und einen Gegner aus. Beide lokalen Godot-Prozesse prüften den Ablauf bis zur Rückkehr des Gasts. Der Test setzt den Zieleinlauf anschließend künstlich. Gemischte Programmversionen wurden nicht geprüft.

Die [Rückkehrtests](../../game/tests/returns.gd) prüfen Zeitpunkte und Zwischenpositionen. [Verkehr](../../game/tests/traffic.gd) und [Streckenphysik](../../game/tests/hazards.gd) prüfen Gegner und Spieler. Die Originaldaten und vollständigen lokalen Messreihen bleiben außerhalb von Git.
