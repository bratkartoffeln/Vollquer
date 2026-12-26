# 0.0.91 · Meisterschaft und gemeinsame Pause

## Streckenfolge

| Klasse | Reihenfolge |
| --- | --- |
| Einsteiger | Kanada → USA → Karibik → Brasilien → Österreich |
| Amateur | Brasilien → Karibik → Kanada → Österreich → USA → Island |
| Profi | Österreich → Brasilien → Island → USA → Kanada → Karibik → Japan |
| Spiegel | Island → Kanada → Österreich → Japan → Karibik → USA → Brasilien |

Die Windows-Fassung liest bei `0x419286` die Streckennummer aus der Tabelle bei `0x498438`. Jede Klasse belegt sieben Einträge. Die Serienlänge bestimmt, welche davon zählen. Alle vier Starts wurden mit einer separaten Kopie des Spiels unter Wine geprüft. Für die Spiegelklasse musste im Testprofil neben der Auswahl auch die freigeschaltete Klasse auf Stufe drei stehen. Das lokale Spielerprofil blieb unverändert.

In den [Rennregeln](../../game/tracks/competition.gd) ist die Reihenfolge unter `CUP_TRACKS` anpassbar. Die Etappennummer entscheidet über das Ende der Meisterschaft. Die tatsächliche Strecke bestimmt Gelände, Kamera und Minimap. Ein Neustart behält Etappe, Punkte und Startplätze bei.

## Splitscreen

Wie im Windows-Vergleich liegt ein einziges Pausenmenü über beiden Ansichten. Es verwendet die vorhandenen [Grafiken der Einzelspieler-Pause](../../game/tracks/results.gd). Esc oder P öffnet die Pause. R fragt nach einem Neustart, 8 nach dem Verlassen. J bestätigt, N oder Esc bricht die Rückfrage ab. Am Controller übernehmen A und B diese Funktionen. Nach dem letzten Reservereifen überspringt die Auswahl den gesperrten Neustart. Die CD-Auswahl wechselt die Anzeige. Eine Wiedergabe von CD-Musik ist nicht eingebaut.

## Prüfungen

- Die [Einzelspieler-Tests](../../game/tests/championship.gd) und ein zusätzlicher lokaler Splitscreen-Durchlauf haben je 25 Etappen mit vorgegebenen Zieleinläufen geprüft. Die Reihenfolge wurde mit allen 25 aktiven Tabelleneinträgen abgeglichen. Der Test umfasst keine 50 vollständig gefahrenen Rennen.
- Der [Menütest](../../game/tests/native.gd) prüft Tastatur, Controller, Abbruch, Reserveverbrauch und die gesperrte Neustartzeile. Zwischen Pause und Rückfrage änderten sich bei 1280 × 720 ausschließlich Pixel im Menübereich.
- Die [Fahrzeugauswahl](../../game/tests/showroom.gd) zeigt bei Smoke beide Rohre über dem Dach. Die vier Aufnahmen stimmen mit der Prüfung aus 0.0.89 überein. Die Höhe bleibt wie in [0.0.82](../0.0.82/README.md) geschätzt.
- Alle 29 geprüften Godot-Testskripte und 88 Python-Tests bestanden. Die Grafikausgabe wurde zusätzlich mit Godot 4.8 und OpenGL geprüft.
- Das lokale Archiv stimmt in allen 906 Dateien mit dem Versionsordner überein. Die sieben Minikarten entsprechen den lokalen Streckenauswahlen. Vergleichsbilder liegen nur lokal in `build/Klassik-Godot-091-Pruefung/`.

Der vollständige Vergleich der Mehrspieler-Zielsequenzen und das Netzwerkspiel bleiben offen.
