# 0.0.155 · Eisrampe und Kollisionsanzeige

## Österreich

Beim Abbiegen von der Eisstraße blieb der Schulbus mit vier Radkontakten trotz Gas an der Kuppe stehen. Der Fahrzeugboden lag auf zwei Fahrbahnflächen auf. Die zusätzliche Haftreibung von Jolt blockierte den Antrieb. Die Klassikfahrzeuge erhalten ihren Reifengrip weiterhin aus dem Fahrmodell. Der starre Unterboden stützt sie ab und kann dabei über die Kuppe gleiten.

Der Test `crests.gd` startet auf der Eisstraße bei X −53 und Z −245 mit 18 m/s. Er lenkt den Bus in Richtung Rampe und prüft die Durchfahrt auch auf der gespiegelten Strecke. Im ursprünglichen Versuch blieb das Tempo für 255 Physikschritte unter 2 m/s. Nach der Änderung durchfuhr der Bus die Stelle ohne Stillstand. Von 144 Varianten mit unterschiedlichen Startpunkten und Geschwindigkeiten erreichten 76 den untersuchten Rampenbereich. Dort blieb das Tempo höchstens zwölf aufeinanderfolgende Schritte unter 2 m/s.

## Grenzen im Debugbild

Die importierten Wandflächen umfassen auch Kanten, über die man von oben abstürzen kann. Beim Aufbau der Anzeige prüft das Spiel die Fahrbahn und den Hinderniscode beiderseits jeder Kante. Die Entscheidung für die obere oder untere Straße nutzt dieselbe Regel wie die vier Fahrzeugproben. Auf den sieben normalen Kursen entfallen dadurch 64 von 3.132 importierten Markierungen. Die Anzeige selbst verändert die Kollisionsdaten nicht.

- Türkis zeigt die anhand von Rasterproben erkannten Begrenzungen. Pink markiert die 16 ergänzten Abschnitte. Die Höhe orientiert sich am Prüfbereich von ±1,4 m um die Kante.
- Gelbe Fanglinien erscheinen bei der Sprungprüfung über der Lücke. Die Prüfung kann eine Flugposition auf die darunterliegende Fahrbahnebene projizieren.
- Grün zeigt die vier äußeren Prüfpunkte in Fahrtrichtung. Bei 110 km/h wächst das Rechteck auf das 1,5-Fache. Es bleibt auch unter einem Dach sichtbar.

Die Anzeige ist eine Vorschau für die Anfahrt von der Fahrbahn aus. An engen Übergängen können Anfahrwinkel, Fahrhöhe und die vorherige Fahrbahnebene die tatsächliche Reaktion beeinflussen. Die Stichproben ersetzen keine Fahrt gegen jedes einzelne Segment.

## Kontakte und Prüfungen

Bei ergänzten Abschnitten bestimmt der Teil der Kante innerhalb des gedrehten Fahrzeugrechtecks den Angriffspunkt. Der Stoß kann den Wagen auch drehen. Die KI prüft diese Stücke nun auch beim Rücksprung. In 6.336 simulierten seitlichen Anfahrten mit elf Fahrzeugen fehlten zuvor beim Rücksprung 224 Reaktionen. Jetzt reagierten alle. Die fünf aufgezeichneten Windows-Kontakte an regulären Leitplanken weichen um höchstens 0,000049 m/s ab.

- `cliffs.gd` prüft je eine offene Kante auf allen sieben Strecken in beiden Varianten. Am brasilianischen Wasserfall wurden zusätzlich je zehn Wandkontakte und zwei Abstürze mit dem Debugbild abgeglichen.
- Die Godot-Prüfungen decken unter anderem Anfahrten, Kuppen, Sprünge, Fahrbahnebenen, Fahrzeugkontakte, Gegnerbewegung, Kamera, Reifen, Minikarten und Optionen ab. Die gespiegelten Fahrten nutzen dieselben Eingaben mit umgekehrtem Lenkeinschlag.
- 89 Python-Tests bestanden. Alle 927 Dateien des lokalen ZIP wurden mit der Testversion verglichen. Originaldaten und Spielstände bleiben lokal.
