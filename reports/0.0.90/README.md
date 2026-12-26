# 0.0.90 · Vier Rennmodi im Splitscreen

Unter **Mehrspieler → Split-Screen** wählt ihr zuerst den Modus und dann nacheinander beide Wagen. Die Meisterschaft beginnt auf Moosejaw Falls. In den drei anderen Modi folgt die Streckenwahl.

| Modus | Wagen | Ablauf |
| --- | ---: | --- |
| Meisterschaft | 6 | Die Platzierung beider Spieler zählt für die Qualifikation. Ein Platz unter den ersten drei genügt. |
| Einzelrennen | 6 | Beide Spieler fahren ihre Runden zu Ende. Die nachfolgenden KI-Fahrer bleiben in der Wertung. |
| Zeitrennen | 2 | Der Bus und sein Gegner starteten im Vergleich nebeneinander. Beide sehen ihre Platzierung. Der Einzelspieler-Geist bleibt unberührt. |
| Verfolgermodus | 6 | Der letzte Wagen scheidet aus, sobald alle anderen die nächste Runde erreicht haben. Der andere Spieler kann weiterfahren. |

## Vergleich mit der deutschen Windows-Fassung

Die Testkopie aus den bereitgestellten Dateien lief unter Wine. Die Menüfolge zeigt alle vier Modi auch nach der Wahl von „Split-Screen“. Bei Schulbus und Coop auf Klasse 2 enthielt das Zeitrennen genau die zwei von Menschen gesteuerten Modelle. In der Meisterschaft und der Verfolgung kamen dieselben vier KI-Modelle hinzu wie im [Einzelrennen](../0.0.89/README.md). Im Verfolgermodus sah Spieler 1 rechts die Anzeige 1/6, Spieler 2 links die Anzeige 2/6. Auf beiden Wegstreifen liegt der eigene Wagen vor überlappenden Symbolen.

Die Prüfungen bei `0x4237ad` und `0x420d33` lesen die Abschlussmarken beider Fahrer. Bei `0x424a31` startet die abschließende Zeitmessung neu, wenn einer der beiden das Ziel erreicht. Nach 120 Schritten bei 36 Hz wechselt die [Godot-Ansicht](../../game/classic/duel.gd) vom geteilten Bild zur gemeinsamen Kamera. Bis dahin läuft das Rennen für den noch aktiven Fahrer weiter. Die Kamera folgt den ausstehenden Gegnern und zeigt danach die Übersicht. Die gemeinsame [Tafel](../../game/tracks/results.gd) verwendet beide Spielerkürzel. Die zusätzliche Minimap bleibt rechts oben.

Die [Rennwertung](../../game/tracks/competition.gd) prüft wie bei `0x42139c` bis `0x4213c4` auch die Platzierung des zweiten Spielers, wenn der erste Spieler die Qualifikation verfehlt. Bei Erfolg gibt es für die sechs Fahrer 10, 7, 5, 3, 2 und 1 Punkt. Die Startplätze der nächsten Strecke entsprechen der umgekehrten Zielreihenfolge (`0x4224ee`, `0x422519`). Beide Fahrer teilen die drei zusätzlichen Versuche. Eine Wiederholung erhält die vorherigen Punkte und Startplätze. Der Vergleich bei `0x439bbb` beschränkt die Klassenfreischaltung auf den Einzelspieler.

## Prüfungen

- Der [Szenentest](../../game/tests/native.gd) öffnet die Moduswahl und startet die neuen Modi über das Menü. Er prüft beide Reihenfolgen beim Zieleinlauf, Pausen, Ausscheiden beider Fahrer, Tabellen, Zuschauerwechsel, Punkte, die Qualifikation durch Spieler 2 und die Wiederholung.
- Ein zusätzlicher Test spielte die Serien aller vier Klassen mit 5, 6, 7 und 7 Kursen durch. Für diese 25 Wertungen wurden die Zielüberfahrten gezielt ausgelöst. Geprüft wurden Spiegelung, Fahrerzuordnung, Punktesumme, Startplätze, Rückkehr zum Menü, Verbrauch der Versuche und Spielende.
- Der vollständige Fahrversuch läuft im konvertierten Projekt mit `godot --headless --fixed-fps 15 --script tests/native.gd -- --split-lap`. Er gibt beiden Wagen nur Gas und Lenkeingaben vor. Auf Moosejaw Falls erreichten beide Fahrer ohne Positionskorrekturen die vier Abschnittsviertel und das Ziel. Bei ausgeschalteten Streckenhindernissen benötigte der Bus 47,21 Sekunden, der Coop nach einem Unfall 57,98 Sekunden. Beim zusätzlichen OpenGL-Lauf waren es 47,21 und 57,87 Sekunden. Das sind Messwerte der Godot-Fassung.
- 29 Godot-Testskripte und 88 Python-Tests bestanden. Das lokale ZIP stimmt in allen 906 Einträgen mit dem Versionsordner überein. Die elf geänderten Projektdateien stimmen auch mit dem bearbeitbaren Projekt überein.

Die lokalen Bilder unter `build/Klassik-Godot-090-Pruefung/` zeigen die Windows-Starts, die Godot-Anzeigen und die durchgefahrene Runde. Die Pause und der Hinweis beim Warten auf den zweiten Fahrer sind eigene Darstellungen. Die genaue Inszenierung der letzten Mehrspielerwertung und das Verhalten eines bereits vorhandenen Geistes sind noch mit der Windows-Fassung zu vergleichen. Das Netzwerkspiel ist offen. Originaldaten, Testbilder und konvertierte Projekte bleiben lokal.
