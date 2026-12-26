# 0.0.103 · Ton der Zielkamera

## Ursache und Änderung

Die [Rennansicht](../../game/tracks/drive.gd) schaltete den gesamten Ton beim Wechsel in die Ergebnisphase ab. Zu diesem Zeitpunkt sind noch Fahrer unterwegs. Im [Splitscreen](../../game/classic/duel.gd) hielten zusätzlich beide Ansichten ihre Tonspuren beim Wechsel zur gemeinsamen Kamera an.

Solange die Kamera einem Fahrer folgt, richtet sich der [Ton](../../game/race/arcade_fx.gd) nach dessen Position, Modell, Motorlast, Gang, Geschwindigkeit, Reifenbelag und Nitro. Andere Fahrzeuge sind abhängig von der Entfernung zu hören. Der eigene Wagen bleibt nach dem Wechsel stumm. Die gemeinsame Kamera verwendet das Fahrerfeld der ersten Ansicht. Nur die zweite Ansicht beendet ihre Tonspuren.

Landung und Rückkehr melden jetzt ihre Position auf der Strecke. Wie bei Zusammenstößen, Leitplanken, Hütchen und der Umgebung richtet sich die Lautstärke nach der Entfernung zum beobachteten Fahrzeug. Nach der letzten Ankunft verstummen die Fahrgeräusche in der Zielübersicht.

## Messung

Der [Zielkameratest](../../game/tests/spectator.gd) setzt die Ankünfte in Kanada zu vorgegebenen Zeiten und lässt den letzten Gegner im Einzelrennen sechs Sekunden fahren. Für die Messung führt er beide Motorkanäle des beobachteten Fahrzeugs auf einen separaten Audiobus. Godot 4.8 liest dort jeweils 110 ms lang die Stereowerte mit `AudioEffectCapture` aus. Die Werte sind die maximale Länge des Stereovektors eines Testlaufs am virtuellen Audioausgang. Die genaue Spitze hängt vom Ausschnitt der Motorschleife ab.

| Kamera | Vorher | Jetzt |
| --- | ---: | ---: |
| Einzelrennen, Wagen 4 | 0 | 0,199 |
| Meisterschaft, Wagen 1 | 0 | 0,173 |
| Meisterschaft nach dem Wechsel zu Wagen 2 | 0 | 0,295 |

Der Test prüft außerdem das passende Motorprofil, die Stummschaltung des Spielerwagens und das Ende der Geräusche. Für Schlamm, Rutschen, Fahrtwind, Nitro und Landung setzt er die jeweiligen Ereignisse gezielt und kontrolliert Kanäle, Tonhöhe oder Pegel. Im [Duelltest](../../game/tests/native.gd) läuft der Motor des ersten beobachteten Gegners nach dem Umschalten beider Kameras weiter.

## Umfang

13 Godot-Tests ohne Fenster und 88 Python-Tests. Die Zielkamera und das Duell sowie Motoren, Reifen, Streckenton, Kontakte, Nitro und Verfolgermodus liefen zusätzlich mit Grafiktreiber und virtuellem Audioausgang. Die 914 Einträge des lokalen Testpakets wurden mit dem Projekt verglichen. Originaldaten und Tonaufnahmen bleiben lokal.

Die Messung prüft die Tonausgabe von Godot. Die Lautstärkebalance während der Kamerafahrt wurde noch nicht mit einer Aufnahme der Windows-Fassung verglichen. Der bei der Sprunganalyse beobachtete Nitroverbrauch im Flug ist eine separate offene Frage der Fahrphysik.
