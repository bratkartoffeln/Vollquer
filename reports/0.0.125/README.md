# 0.0.125 · Rückkehr auf die Hauptstrecke

## Wie die Gegner nach einer Abkürzung lenken

Auf Moosejaw Falls endet der kurze Arm der ersten Gabelung bei Tor 43. Von dort aus zielt der Fahrer für alle sechs Entfernungen auf Tor 55. Bisher blickte er mit jedem Schritt ein Tor weiter auf die Hauptstraße. Bei der zweiten Einmündung in Kanada überspringt das Original zusätzlich die Tore 171 bis 173. Von Tor 161 auf dem kurzen Arm aus gilt deshalb sechsmal Tor 174.

Die Windows-Routine bei `0x4135fe` zählt die Plätze in der Tabelle für jede Entfernung einzeln ab. Sie fasst die letzten drei Zielplätze der Runde zusammen. Die Suche ab `0x415f60` überspringt leere Plätze im kurzen Arm und das gemeinsame Tor der Einmündung. Bei `0x415fe9` folgt die Sonderregel für Kanada. Die Richtung eines Tors bei `+0x2e` zeigt zum nächsten gültigen Tor derselben Spalte. So kann selbst ein gemeinsamer Eingang zwei Richtungen haben, wie bei Tor 52 auf Yodel Peaks.

Die [Rennlinie](../../game/tracks/racing_line.gd) berechnet die Tore einmal pro Strecke. [Gegner und Ehrenrunde](../../game/tracks/rival_driver.gd) verwenden deren Mittelpunkte, Randabstände, Höhen und Richtungen gemeinsam. Die Sichtprüfung reicht bis zu den eingerückten Rändern des anvisierten Tors. Die Nummerierung der Checkpoints und die physische Länge der Wege bleiben erhalten.

## Vergleich mit der Windows-Fassung

In einer separaten lokalen Windows-Kopie wurden alle sieben Strecken im Einzelrennen geladen. Aus den Tabellen bei `0x5c2da4` und `0x5c2ed8` stammen 1.565 gültige Einträge einschließlich der wiederholten Zielplätze. Die Mittelpunkte und Höhen stimmen nach der Koordinatenumrechnung überein. Für die 1.553 befahrbaren Einträge stimmen auch die Richtungen auf 0,00001 Radiant genau. Für die gespiegelten Kurse wurden die Referenzpunkte und Winkel rechnerisch gespiegelt.

Die sechs Zielpunkte je Ausgangsposition wurden zusätzlich aus den ausgelesenen Tabellen und der Suchregel berechnet. In beiden Richtungen und für die geprüften Spalten ergaben sich 31.632 übereinstimmende Zielabfragen. Das prüft die Wegsuche bei vorgegebener Spalte. Ob ein Fahrer im Rennen denselben Weg wählt, hängt auch von seiner Position und seiner vorherigen Entscheidung ab.

Die Auswertung verwendet dieselben vier kanadischen Aufzeichnungen wie [0.0.124](../0.0.124/README.md). Gas und Lenkung werden vor den nachfolgenden Eingriffen der Bremszonen und der Rückwärtsfahrt verglichen. Die Lenkskala reicht von −100 bis 100.

| Vergleich mit Windows | 0.0.124 | 0.0.125 |
|---|---:|---:|
| Gas exakt, 2.408 Befehle | 1.951 | 2.176 |
| Lenkfehler unter einem Punkt | 1.662 | 1.803 |
| Mittlerer absoluter Lenkfehler | 3,74 | 2,83 |
| Gas exakt auf den kurzen Armen, 185 Befehle | 45 | 161 |
| Lenkfehler unter einem Punkt auf den kurzen Armen | 42 | 147 |
| Mittlerer absoluter Lenkfehler auf den kurzen Armen | 12,50 | 1,68 |

Für die [Ehrenrunde in Österreich](../0.0.123/README.md) wurde der Abschnitt wieder aus den hinteren Messpunkten ermittelt. Bei 199 Situationen stimmte der Gaswert 188-mal statt 179-mal, der ganzzahlige Lenkbefehl 71-mal statt 66-mal. Die Aufnahmezeitpunkte von Fahrzeuglage und Fahrbefehl können voneinander abweichen. Die Werte beschreiben Einzelentscheidungen. Die Übereinstimmung der gesamten gefahrenen Linie bleibt offen.

## Prüfungen

Die [Fahrbefehlstests](../../game/tests/rival_inputs.gd) enthalten vier zusätzliche Windows-Messpunkte, wiederholte Zielpunkte, die Zielgerade und den Blick über zwei dicht aufeinanderfolgende Gabelungen. Im [Rundentest](../../game/tests/forks.gd) erreichten auf allen 14 Streckenvarianten je fünf Gegner das Ziel. 22 Godot-Testreihen und 89 Python-Tests bestanden. Das lokale Archiv enthält 914 geprüfte Einträge. Strecken, Aufzeichnungen, Geräusche und Testpakete bleiben lokal.
