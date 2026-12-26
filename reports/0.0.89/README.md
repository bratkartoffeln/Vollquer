# 0.0.89 · Splitscreen mit sechs Wagen

Im lokalen Duell fahren zwei Menschen und vier Computergegner. Spieler 1 sieht die rechte Hälfte, Spieler 2 die linke. Beide Ansichten nutzen die Instrumente aus dem Spiel. Die Minimap aus der Streckenauswahl bleibt auf beiden Seiten erhalten. Sie zeigt die beiden Menschen in Gold und Türkis und die vier Gegner in Grün.

## Startfeld der Windows-Fassung

Die Startaufstellung bei `0x41961d` bis `0x419717` belegt zuerst die beiden Spielerplätze. Für die vier Gegner liest die [Fahrzeugauswahl](../../game/tracks/fleet.gd) die ersten vier Einträge der zur Spielstufe gehörenden Tabelle. Ist ein Modell bereits an einen Spieler vergeben, beginnt die Suche nach Ersatz beim sechsten Tabelleneintrag. Der nächste Ersatz kommt aus der verbleibenden Liste. Die anderen Startplätze bleiben erhalten.

Zwei Startfelder der Klasse 2 wurden in der lokalen Windows-Fassung und in Godot verglichen. Die Zahlen sind die Modellnummern in der Reihenfolge der Startplätze.

| Spieler 1 | Spieler 2 | KI-Fahrer in beiden Fassungen |
| --- | --- | --- |
| Schulbus (5) | Coop (0) | 9, 6, 1, 3 |
| Monster (6) | Banana (1) | 9, 4, 7, 3 |

Beim zweiten Paar sind zwei Ersatzfahrer nötig. Die Zuordnung der Ansichten ließ sich anhand der Platzierungen und Geschwindigkeiten im laufenden Spiel prüfen.

## Gemeinsames Rennen

Das [Fahrerfeld](../../game/tracks/field.gd) berechnet die KI und die Kontakte aller sechs Wagen einmal. Beide Fahrer haben eigene Steuereingaben. Platzierung und Aufholhilfe verwenden dasselbe Feld. Die [zweite Ansicht](../../game/classic/duel.gd) übernimmt die gegnerischen Karosserien, Radstellungen und Unfälle. Der Ton der KI richtet sich nach dem näheren Spieler. Die Kameras können unterschiedliche Geländeteile ausblenden. Bei Hütchen und verschiebbaren Steinen bestimmen die Treffer beider Spieler und der KI eine gemeinsame Flugbahn.

Das Duell endet weiterhin, sobald der erste menschliche Fahrer das Rennen beendet. Die Anzeige nennt zusätzlich dessen Platz im Sechserfeld. Die genaue Zielsequenz der Windows-Fassung im Mehrspielerbetrieb, die übrigen lokalen Rennmodi und das Netzwerkspiel sind offen.

## Prüfungen

- Der [Tabellentest](../../game/tests/turbo.gd) prüft alle 484 Kombinationen aus Spielstufe und Fahrzeugpaar. Auch bei gleicher Wahl beider Spieler erhält jeder Computergegner ein anderes Modell.
- Der [Spieltest](../../game/tests/native.gd) prüft die Fensteraufteilung, getrennte Eingaben, Überholen, Pause, Treffer eines Hütchens, Landung auf einem KI-Wagen, Explosion, Gischt und Rückkehr. Die Darstellung wurde mit Godot 4.8 und OpenGL bei 1280 × 720 geprüft.
- 14 zusätzliche Starts auf allen sieben Strecken, normal und gespiegelt, prüften den Bodenkontakt beider Spieler, vier fahrende Gegner, ihre Positionen in beiden Ansichten und die Zuordnung der beweglichen Kleinteile. Das waren Startversuche, keine vollständigen Rennen.
- 27 Godot-Testläufe und 88 Python-Tests bestanden. Die fünf Godot-Tests `native`, `squash`, `contacts`, `turbo` und `showroom` bestanden zusätzlich im editierbaren Projekt.
- Das lokale Archiv stimmt in allen 906 Einträgen mit dem Versionsordner überein. Alle 15 geänderten Projektdateien stimmen auch mit dem editierbaren Projekt überein. Die Aufnahmen liegen lokal unter `build/Klassik-Godot-089-Pruefung/`. Dazu gehören der Windows-Vergleich und die Kontrolle beider Auspuffrohre von Smoke in der Fahrzeugauswahl.
