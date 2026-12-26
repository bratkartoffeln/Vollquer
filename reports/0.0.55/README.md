# 0.0.55 · Reifen, Nitro und Streckengrafik

## Drehen sich die Räder?

Die deutsche Windows-Fassung schwenkt beim Lenken die beiden vorderen Radmodelle. Eine Rollbewegung der Geometrie um die Radachsen war in der Messung nicht zu sehen. Bei der Testfahrt mit dem Schulbus in Kanada wurden in einer separaten Wine-Kopie 407 Zustände erfasst. Jede Radgruppe hatte zwölf Punkte. Bei 66 Messungen mit geradem Lenkrad von nahezu 0 bis 165,37 km/h blieben alle vier Gruppen in Fahrzeugkoordinaten gleich. Bei 47 Messungen mit mehr als einem Grad Lenkeinschlag gab es vorn jeweils 30 verschiedene Punktanordnungen und hinten jeweils eine. Die Höhen der Punkte blieben dabei gleich.

Die Routine ab `0x43d6f6` bildet Sinus und Kosinus aus dem Lenkwinkel und verändert horizontale Koordinaten. Die Klassikfahrzeuge zeigen deshalb den Lenkeinschlag ohne zusätzliche Rollanimation. Federung und Schlupfberechnung laufen weiter. Eine mögliche Animation einzelner Texturen wurde nicht untersucht.

## Wann entstehen Spuren und Wölkchen?

Die [Spurzeichnung](../../game/tracks/trails.gd) unterscheidet die beiden Achsen. Der Schräglauf wird relativ zur Vorwärts- oder Rückwärtsrichtung gemessen.

| Auslöser in Blei_win.exe | Wirkung |
| --- | --- |
| Hinterachse ab `0x42bc37` | Über 22,5 Grad bei mehr als 8 km/h oder aktiver Schlupfzähler. Durchdrehen setzt ihn auf 30, starkes Bremsen auf 10 Schritte bei 72 Hz. |
| Vorderachse ab `0x42d076` | Über 22,5 Grad und mehr als 10 km/h. Der hintere Zähler genügt vorne nicht. |
| Laufende Spur ab `0x42bd68` und `0x42d1a5` | Zwei kleine Wölkchen pro rutschender Achse und Effektschritt. Auf Belag 5, 15 oder 25 an einem der beiden Räder bleibt die Spur ohne Rauch. Die Belaggruppen 6 und 8 sperren die Spur. |
| Aufsetzen ab `0x433840` | Vier Wölkchen für 40 Schritte auf den Belaggruppen 1, 3 und 4. |
| Fahrt auf Belaggruppe 4 ab `0x433f40` | Über 20 km/h wächst die Wahrscheinlichkeit pro Schritt mit dem Quadrat des Tempos in km/h geteilt durch 70.000. |
| Nitro ab `0x4434dd` | Zehn helle Wolken beim Zünden, danach Sternpaare mit je 26 Schritten Lebensdauer. |

Der Effektzähler läuft mit 36 Hz. Die kleinen Reifenwolken der Messfahrt lebten 13 bis 39 Schritte. Ihre Bewegung quer zur Höhenachse halbierte sich pro Schritt. Sie stiegen mit konstanter Geschwindigkeit. Die Spitzen der Sterne nutzen die 33 × 33 Punkte große Maske bei (0, 148) in DIVSPR. Für die Rückkehr auf die Fahrbahn gibt es eine eigene Maske bei (33, 84).

Die frühere feste Spurbreite von 0,32 m ist entfallen. Jedes Rad liefert seine beiden seitlichen Grenzen relativ zur Nabe. Die [Fahrzeugdaten](../../game/tracks/fleet.gd) berücksichtigen so unterschiedliche Vorder- und Hinterreifen sowie leicht asymmetrische Modelle. Der Bus zeichnet 0,855 m breite Streifen, Monster hinten 1,17 m. Beim Lkw teilen sich die hintereinander montierten Hinterreifen jeder Seite einen Streifen von 0,72 m. Dies sind Modellmaße in Godot. Die Strichbreite des Windows-Rasterzeichners und die Helligkeit des Gummis sind nicht exakt vermessen.

## Ton und Darstellung

- Die Windows-Fassung wählt ab `0x443422` für jedes Fahrzeug die Nummer 4 plus Modellnummer. Der [Importer](../../tools/local_game.py) übernimmt alle elf Geräusche mit 22.000 Hz, darunter Sirene und Kinderstimmen. Die Lautstärkemischung ist angenähert.
- Der Polizeiwagen blinkt rot und blau. Der Lkw erhält zwei Auspuffrohre mit Rauch. Rohrhöhe und Blinktakt sind Schätzungen. Die Tonzuordnung ist für alle elf Wagen geprüft. Weitere individuelle optische Effekte sind offen.
- Das Schild bei Abschnitt 50 in Österreich besteht aus zwei deckungsgleichen Rechtecken mit verschiedenen Dreiecksdiagonalen. Der [Renderer](../../game/tracks/layers.gd) wählt die zur Kamera gerichtete Seite. Über sieben Kurse wurden 108 solche Flächenpaare je Fahrtrichtung erfasst. Die 18 Bodendreiecke der drei kanadischen Zugteile schattieren die Gleise.
- Die Minikarte bleibt sichtbar. Die Gläser der Instrumente haben eine dunkle Unterlage und getrennte Lichtreflexe. Deckkraft von Glas, Feuer, Staub und Sternen sowie die Schattenstärke unter dem Zug sind visuell abgestimmt. Godot verwendet eine gemeinsame Hintergrundkopie für die Farbtabelle.

## Prüfungen

65 Python-Tests bestanden. Die exportierbare Godot-Fassung wurde mit sieben Kursen und elf Wagen gebaut. Der [Nitrotest](../../game/tests/nitro.gd) prüft 44 Radgruppen für Spieler und Gegner auf geneigtem Untergrund, die Rauchbedingungen, alle elf Tonzuordnungen und das Ende des Schubs. Die [Streckentests](../../game/tests/hazards.gd) prüfen unter anderem Anfahren, freies Rollen und Bremsen. Für den schnellsten Wagen prüft der Flottentest die Beschleunigung vor dem ersten Bandenkontakt und die Weiterfahrt danach getrennt. Gerenderte Testbilder, Messdaten und das konvertierte Projekt bleiben lokal.

Die Flugphysik blieb in dieser Version unverändert. Die erneute Prüfung aller elf Rampen in beiden Richtungen ergab 88 bestandene KI-Versuche. Beim [kanadischen Vergleichssprung](../0.0.48/README.md) mit vorgegebenem Flugzustand betrug der Abstand am ersten Bodenpunkt wieder 1,87 cm. Beim [Anfahrttest](../0.0.32/README.md) erreichte die horizontale Abweichung am Aufprallpunkt 3,495 m. Bei 102 Leitplankenstößen und 93 Kontakten zwischen Wagen stimmten die Geschwindigkeiten unmittelbar nach dem Stoß auf 0,00035 m/s mit den Aufzeichnungen überein. Das belegt die unmittelbare [Stoßantwort](../0.0.54/README.md). Der weitere Verlauf hängt unter anderem von der Haftung ab.
