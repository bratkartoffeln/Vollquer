# 0.0.73 · Verfolgermodus

Im Verfolgermodus scheidet der letzte Wagen aus, sobald alle anderen aktiven Fahrer eine Runde weiter sind. Solange mindestens zwei Wagen zurückliegen, können sie noch aufholen. Der erste Zieldurchgang allein löst bei sechs Fahrern keine Explosion aus.

Nach dem eigenen Ausscheiden fährt das Feld weiter. Die Kamera folgt dem jeweils letzten aktiven Fahrer. Die Platzierung füllt sich von unten nach oben. Sobald der Sieger feststeht, wechselt die Kamera zur Übersicht. Mit J beginnt ein neues Rennen, mit N geht es zurück.

## Abgleich mit der Windows-Fassung

Die Routinen bei `0x422909` und `0x423590` vergleichen die Rundenzahlen der aktiven Fahrer. Die Folge ab `0x423728` startet Effekt und Ton, markiert den Wagen als ausgeschieden und speichert seinen Platz. `0x42392a` bestimmt den Sieger. Die Kameraauswahl bei `0x438100` wartet beim Wechsel des Schlusslichts 21 Takte. Die Ergebnistafel bei `0x43a3c6` verwendet die bereits feststehenden Plätze.

Die linke Leiste zeigt den Streckenabschnitt innerhalb der Runde auf 300 Pixeln Höhe. Die Berechnung folgt `0x43ff53`. Auf der Leiste läuft beim Ausscheiden eine kleine Explosion nach `0x435475`. Der Importer liest die elf Fahrzeugsymbole, die Leiste und die Schrift aus den lokalen Dateien. Das Format VQP9 ergänzt die bisherigen Anzeigen. Ältere Importe bleiben lesbar. Die Minimap bleibt zusätzlich sichtbar.

## Kanada mit stehendem Schulbus

Drei Läufe der Windows-Fassung unter Wine mit isoliertem Profil, Klasse Profi, ohne Fahrereingabe. Zeiten in Sekunden ab Rennstart, aus der Spieluhr mit 36 Takten pro Sekunde. Jeweils beim fünften Gegner schied der Bus aus.

| Lauf | Erster Gegner über der Linie | Bus ausgeschieden |
| --- | ---: | ---: |
| Windows 1 | 43,94 | 49,86 |
| Windows 2 | 44,24 | 49,45 |
| Windows 3 | 44,99 | 48,48 |
| Godot mit Startwert 2601 | 47,13 | 64,56 |

Im Godot-Lauf blieb nach 243,28 Sekunden ein Wagen übrig. Der Bus schied 14,7 bis 16,1 Sekunden später aus als in den drei Vergleichsläufen. Vor allem der Abstand zwischen dem ersten und fünften Gegner ist größer. Die Ursache dafür ist noch offen.

## Prüfungen

- 84 Python-Tests sowie 27 Godot-Prüfungen ohne Fenster im Versionspaket und zwölf im editierbaren Projekt bestanden. Zehn Prüfungen liefen zusätzlich mit Grafikausgabe.
- `tests/pursuit.gd` prüft die Ausscheidungen, Kamera, Meldungen, Platzierung und Neustart. Für ein ganzes Rennen im konvertierten Projekt dient `godot --headless --path build/Klassik-Godot-073 --fixed-fps 15 --script tests/pursuit.gd -- --live`.
- `tests/competition.gd` prüft den Sieg über fünf Ausscheidungen und das Warten auf die anderen Fahrer. Der einzelne Fehlschlag aus 0.0.72 trat bei den Wiederholungen nicht mehr auf. Die ursprüngliche Ursache bleibt ungeklärt.
- Beim Vergleich mit der Windows-Bildausgabe stimmten 7.193 deckende Pixel für die Position 6/6, das Bussymbol und die Warnung, 1.367 für die Ausscheidungsmeldung und 3.391 für die sechste Ergebniszeile überein. Transparenz und übrige Bildbereiche waren von diesem Vergleich ausgenommen.
- Das lokale ZIP wurde auf Integrität, aktuelle Projektdateien und die sieben Minikarten geprüft. Spieldaten und Aufnahmen bleiben lokal.
