# 0.0.60 · Rundenzählung und Platzierung

Die aktuelle Konvertierung speichert die vorzeichenbehaftete Abschnittsnummer zu jedem Streifen der Fahrbahn. Damit zählen für Fahrer und Gegner dieselben Kontakte, auch an einer Gabelung oder auf einer Brücke. Ältere Projekte mit VQH1 nutzen weiterhin die Rennlinie für die Wertung.

## Messungen an der Windows-Fassung

Die Streckentabellen stammen aus temporären Kopien der bereitgestellten deutschen Fassung. Für den Vergleich der Geometrie wurde jeder Kurs im selben Menüplatz geladen. Für die Messung der Platzierungen lief ein reguläres Einzelrennen in Kanada.

| Kurs | Einträge der Windows-Tabelle | Breite eines Viertels |
| --- | ---: | ---: |
| Kanada | 179 | 44 |
| USA | 143 | 35 |
| Karibik | 209 | 52 |
| Brasilien | 208 | 52 |
| Österreich | 206 | 51 |
| Island | 178 | 44 |
| Japan | 242 | 60 |

Die Tabellengröße und die Zuordnung aller 1.519 Haupt- und Nebenwegabschnitte stimmen mit dem Import überein. Abschnitt null geht dem ersten Tor voraus. Am Ende der Tabelle kann derselbe Abschnitt mehrfach stehen. Die Rückzuordnung verwendet den letzten Eintrag. Der kürzere Weg einer Gabelung erhält negative Nummern.

## Wertung

- Die Straßenprüfung bei `0x424965` erkennt den Wechsel vom letzten Eintrag auf null an den vier Messpunkten der Karosserie. In Kanada stieg bei allen fünf Gegnern der Rundenzähler bereits beim vorderen Kontakt auf eins. Die beiden hinteren Messpunkte meldeten zu diesem Zeitpunkt noch Abschnitt 178.
- Die Prüfung bei `0x425188` verlangt der Reihe nach den Eintritt ins zweite, dritte und vierte Viertel. Sie verwendet den Betrag der zuletzt von beiden hinteren Punkten bestätigten Nummer. Ohne diese Folge gibt es beim Überfahren der Linie keine weitere Runde.
- Bei `0x440d5b` zählen die Runden, der Abschnitt und die bisher darin verbrachte Zeit. Innerhalb desselben Abschnitts bekommt der frühere Ankömmling bis zu 29 Schritte Vorsprung. Ein Abschnitt entspricht 30 Schritten. Bei Gleichstand entscheidet die Startreihenfolge. Ohne das zweite Viertel gibt das Zurückfahren in den letzten Abschnitt keinen Platzvorteil.
- Bis Schritt 250 der Startuhr behält die Anzeige die Startreihenfolge. Das sind 50 Schritte nach Grün oder etwa 1,39 Sekunden. Die Godot-Fassung hält die Reihenfolge der Zieleinläufe fest und benutzt die gewerteten Runden auch im Verfolgermodus.

## Prüfung und Grenzen

Die [Wertungsprüfung](../../game/tests/standings.gd) verglich die Godot-Sortierung mit 2.599 Messungen aller sechs Wagen. Die Eingaben waren die aufgezeichnete Runde, das Viertel, die Abschnittsnummer und der Zeitzähler. In 706 Messungen war mindestens ein Wagen auf einem Nebenweg. Bei 2.595 Messungen stimmten alle sechs Plätze direkt überein. In vier Messungen entsprach die Windows-Anzeige noch der vorigen Reihenfolge. Die Abtastung war nicht mit der Ausgabe des Spiels synchronisiert. Die Ursache des Versatzes bleibt offen.

Unabhängig davon fuhr der Schulbus mit normalen Eingaben ohne Positionskorrekturen im Zeitrennen durch Kanada. Alle Viertel wurden erreicht. Nach 47,59 Sekunden und ohne Explosion zählte der Zielkontakt bei 2.012,32 Metern der 2.026,98 Meter langen Rennlinie. Die [Gegnerprüfung](../../game/tests/forks.gd) bestätigte je fünf gewertete Runden auf allen sieben Kursen und ihren Spiegelvarianten. Die zusätzlichen Modustests bewegen den Wagen gezielt über die Strecke und prüfen die Auswertung von Zeitrennen, Meisterschaft und Verfolgung.

Die Messungen belegen die Wertung für diese Fahrten. Die vollständige Übereinstimmung der Fahrzeugbewegungen und das Verhalten bei zeitgleichen Zieleinläufen sind weiterhin offen. Mitschnitte, Originaldaten und die konvertierten Projekte bleiben lokal.
