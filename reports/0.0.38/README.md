# 0.0.38 · Reifengeräusche und Spuren

## Vergleich mit der Windows-Fassung

Die Testfahrten mit Monster im Zeitrennen liefen in einer separaten Wine-Kopie des hochgeladenen Archivs. In Kanada bestand der Versuch aus Beschleunigen, Bremsen und Rückwärtsrollen sowie einer zweiten Fahrt mit Lenkeinschlag. In Japan folgte eine Vollbremsung auf Asphalt.

Der [Importer](../../tools/local_game.py) dekodiert die XI-Differenzwerte und die vorzeichenlosen GF1-Instrumente aus GENERAL/SOUND. Für alle zehn Instrumente stimmten PCM-Prüfsummen, Länge und Schleifenpunkte mit den geladenen Daten der Windows-Fassung überein. Vier Rolldateien enthalten dasselbe Signal. Die Windows-Fassung richtet nur die ersten beiden Rollkanäle ein. Die Godot-Ressource `assets/tyres.res` enthält diese beiden und alle fünf Rutschgeräusche. Drei Tabellen aus der Windows-Fassung bestimmen Grundfrequenzen und Lautstärke. Die Originaldaten bleiben im lokalen Build.

| Situation in Tokyo Bullet | Geschwindigkeit in km/h | Rollfrequenz in Hz | Rutschfrequenz in Hz |
| --- | ---: | ---: | ---: |
| Anfahren | 15,128261 | 17896 | 11512 |
| Durchdrehende Räder | 113,253156 | 27709 | 12831 |
| Beginn der Vollbremsung | 176,804470 | 34064 | 27680 |
| Weiterbremsen | 130,199846 | 29403 | 13254 |

Die Frequenzen geben die Abspielrate der Samples an. Auf Asphalt startet das Rollen bei einer Grundfrequenz von 16384 Hz, auf Schotter bei 24576 Hz. Je km/h kommen 100 Hz hinzu. Das Rutschgeräusch beginnt ebenfalls mit einem Zuschlag von 100 Hz je km/h. Im weiteren Verlauf beträgt der Zuschlag 25 Hz je km/h.

Je Geschwindigkeit und Belag wurde pro Fahrt eine Messung ab 1 km/h mit gültigem Rollkanal ausgewertet. Bei 674 von 687 Messungen stimmten Abspielrate und Lautstärkewert des Rollkanals bis auf eine Einheit mit der Berechnung überein. Die übrigen 13 Messungen wichen stärker ab. Geschwindigkeit und Tonkanäle wurden während des laufenden Spiels nacheinander gelesen. Alle 299 aktiven Rutschkanäle lagen bei der Frequenz höchstens 1 Hz von einer der beiden Formeln entfernt.

## Verhalten und Grenzen

Das linke Hinterrad bestimmt den Belag. In der Luft und bei der Rückkehr zur Strecke schweigen die Reifen. Auf gerader Strecke kann schon das Anfahren die verfügbare Haftung überschreiten. In diesem Fall setzt der Zähler auf 30 zurück, beim kräftigen Bremsen auf 10. Er läuft mit 72 Schritten pro Sekunde ab. Über 8 km/h löst auch ein Schräglauf von mehr als 22,5 Grad gegenüber der Vorwärts- oder Rückwärtsrichtung Spuren aus.

Die [Fahrzeugphysik](../../game/drive/kiesel.gd) leitet den Schlupf aus der berechneten Zugkraft und Haftung ab. Der Zeitpunkt kann daher von einer Fahrt in der Windows-Fassung abweichen. Die Hinterräder zeichnen weiterhin die Godot-Spurgeometrie. Die Lautstärke beim Spieler übernimmt die Tabellenwerte vor der räumlichen Dämpfung. Gegnergeräusche, Abstandsregelung und die gesamte Klangmischung sind noch offen.

## Prüfungen

- Der [Reifentest](../../game/tests/tyres.gd) prüft Schleifen, beschädigte Eingaben, Anfahren, Bremsen, Freilauf, Belagwechsel, Pause und Abheben. Er fährt auf beiden Strecken und misst die beiden Tonsignale zusätzlich über getrennte Aufnahmen aus dem Godot-Mischer.
- Der [Streckentest](../../game/tests/hazards.gd) trennt freies Rollen vom Vollgasstart und prüft das Ende der Bremsspuren nach dem Loslassen.
- In der neuen Konvertierung und der bearbeitbaren Arbeitskopie liefen die Tests für Klassikstart, Reifen, Streckenphysik, Fahrzeugkontakte, Kamera, Wasser, Fahrversuch und Turbo fehlerfrei. Die Konvertierung umfasst sieben Strecken und elf Fahrzeuge.
- Der ZIP-Inhalt wurde geprüft. Die geänderten Projektdateien und die Reifenressource stimmen zwischen ZIP, neuer Konvertierung und Arbeitskopie überein.
