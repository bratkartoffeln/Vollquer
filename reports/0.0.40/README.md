# 0.0.40 · Zusammenstöße im Rennen

## Fahrprobe

In Moosejaw Falls mit Coop starten und einen anderen Wagen seitlich am Heck treffen. Der Treffer verändert die Geschwindigkeit und die Drehung beider Wagen. Bei einem kräftigen Aufprall kommen ein metallischer Ton und sechs Splitter hinzu. Der Zusammenstoß allein löst keine Explosion aus. Die Minikarte bleibt sichtbar.

## Vergleich mit der Windows-Fassung

Die Messungen stammen aus zwei Rennen in Kanada mit der separat unter Wine gestarteten Kopie des hochgeladenen Spiels. Mit School Bus ließen sich 25 einzelne Kontakte isolieren, mit Coop weitere 68. Gezählt wurden Schritte, in denen genau zwei Fahrzeuge um jeweils 0,25 Meter in entgegengesetzte Richtungen versetzt wurden. Fünf weitere Schritte mit unterschiedlichen Richtungen blieben außerhalb des Vergleichs.

Der [Godot-Test](../../game/tests/impulses.gd) übernimmt für beide Fahrzeuge Modell, Ausgangslage, Winkel, Geschwindigkeit und Drehrate. Er berechnet den Stoß einmal und vergleicht beide Endzustände mit der Aufzeichnung. Vier Beispiele sind als Regressionstest enthalten. Die vollständige Messreihe bleibt lokal.

| Größe | Größte absolute Abweichung bei 93 Kontakten |
| --- | ---: |
| Position in der Fahrbahnebene | 0,000004 m |
| Geschwindigkeit in der Fahrbahnebene | 0,000086 m/s |
| Drehrate | 0,000015 rad/s |

Die Werte sind gerundet. Der Vergleich erfasst die unmittelbare Stoßantwort. Er überprüft weder die Häufigkeit der Treffer in einem freien Rennen noch den weiteren Verlauf einer Massenkarambolage.

## Umsetzung

Die [Kontaktberechnung](../../game/tracks/contact.gd) verwendet die um den Faktor 1,1 vergrößerten Grenzen der Karosserie ohne Räder. Der Ursprung liegt im lokalen Koordinatensystem des Karosseriemodells. Bei einem Höhenabstand ab 70 Höheneinheiten bleiben die Wagen getrennt. Das schützt unter anderem den Verkehr auf übereinanderliegenden Fahrbahnen.

Der Mittelwert der Schnittpunkte beider Umrisse bestimmt den Trefferpunkt. Die längste Verbindung zwischen zwei Schnittpunkten liefert die Richtung der Kontaktfläche. Die relative Geschwindigkeit senkrecht zu dieser Fläche schließt die Drehung beider Karosserien ein. Beim Auseinanderfahren gibt es keinen neuen Stoß. Die Windows-Fassung verwendet für jeden Wagen einen eigenen Hebelarm, die Fahrzeugmasse aus den Fahrwerten, ein Trägheitsmoment von 8.000 und einen Rückprallfaktor von 0,6 pro Karosserie.

Der [Importer](../../tools/local_game.py) liest die beiden Aufnahmen aus `GENERAL/SOUND/COLL/03_duns.pat` und `00_me_me.pat`. Beide PCM-Datenfolgen stimmen mit den lokalen WAV-Dateien überein. Godot spielt sie mit 22.000 Hz ab. Die Lautstärke hängt vom Abstand und der Annäherungsgeschwindigkeit am Trefferpunkt ab. Erst über 15 m/s kommen der Metallton und die Splitter hinzu.

Die KI folgt nach dem Stoß weiter der Fahrlinie. Die Rückkehr zur Fahrtrichtung ist angenähert und berücksichtigt die Reifenhaftung. Godot kann verbleibende Überschneidungen in weiteren Durchgängen ohne erneuten Impuls auflösen. Form, Farbe und Flug der Splitter sind angenähert. Für schwächere Rechner sind höchstens 96 Splitter und zwölf gleichzeitige Aufprallgeräusche vorgesehen.

## Prüfungen

- Starts auf allen sieben Strecken, mittige und versetzte Treffer, Höhenabstand, getrennte Spielwelten im Duell und Rückkehr nach einem Absturz.
- 88 KI-Sprünge einschließlich Kontakten in der Luft, Hindernisse, Abzweigungen, Motoren und Rennablauf.
- Gerenderte Fahrprobe mit beiden Aufprallgeräuschen, zusätzlichem Metallton nur über der Schwelle, Stummschaltung, Hörweite und begrenzter Zahl von Effekten.
- Konvertierung aller elf Fahrzeuge und sieben Strecken in ein eigenständiges Godot-Projekt. Abgleich der geänderten Skripte und der beiden Tonaufnahmen mit dem bearbeitbaren Projekt und dem ZIP-Archiv.
