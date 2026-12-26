# 0.0.17 · Strecke und Fahrzeugkontakte

## Was aus den lokalen Dateien stammt

- Die Formen von Karosserie und Rädern kommen aus Cars.msh, ihre relative Lage aus Cars.plc. Für jedes der elf Fahrzeuge bildet [Fleet](../../game/tracks/fleet.gd) die gemeinsame räumliche Begrenzung aller fünf Teile. Die Masse liefert die bereits eingelesene Fahrzeugtabelle.
- Aus den SRF-Verweisen auf die MSH-Dreiecke entstehen die befahrbaren Flächen. Bei längerer Bodenlosigkeit oder Schräglage prüft [Drive](../../game/tracks/drive.gd) die Fahrbahn unter der Karosserie und den vier Radpositionen. Liegt der Wagen auf dem Dach und ist die Fahrbahn nah, richtet das Spiel ihn auf. Bei einem Absturz ins Leere folgen Explosion und Rückkehr.
- Die bewegten Objekte folgen den POS-Daten. [Moving](../../game/tracks/moving.gd) prüft nach einer groben räumlichen Vorauswahl die einzelnen Dreiecke gegen den Fahrzeugkörper. Bei teilweise markierten Objekten gehören nur die markierten Flächen zur Prüfung, etwa fünf Dreiecke beim Flugzeug in Japan.
- Kanada enthält vier bewegte Objekte vom Typ 300. Drei Zugteile tragen auf allen Flächen die Nummer 300. Das vierte Objekt hat 114 Flächen mit der Nummer 79 und vier mit 80. Der frühere Import behandelte beide Fälle gleich. Für die Typen 300 und 302 wird ein vollständig unmarkiertes Modell jetzt als Dekoration interpretiert. Bit 31 im lokalen VQT-Objekttyp speichert dieses Merkmal, im Godot-Projekt ist es über Contact Enabled veränderbar. Ältere Importe enthalten diese Information noch nicht.

## Verhalten und Grenzen

Der [Kontaktlöser](../../game/tracks/contact.gd) berücksichtigt die Orientierung beider Wagen, ihre Höhenlage und die relative Geschwindigkeit in Stoßrichtung. Er trennt überlappende Fahrzeuge und verteilt den Impuls nach Masse. Sich trennende Wagen erhalten keinen weiteren Stoß. Die KI übernimmt die Geschwindigkeiten längs und quer zur Strecke. Die Berechnung läuft auch zwischen zwei KI-Wagen und im lokalen Duell. Geister und ausgeblendete Fahrzeuge sind ausgenommen.

Die Interpretation der Flächenmarkierungen, die begrenzenden Quader, die Rückprallzahl von 0,12 sowie die Zeit- und Abstandsgrenzen für die Rückkehr sind Annäherungen in Godot. Die KI fährt weiterhin entlang der Rennlinie. Ein identischer Ablauf der ursprünglichen Windows-Engine ist nicht belegt.

## Prüfung mit Godot 4.8

Der [Kontakttest](../../game/tests/contacts.gd) prüft Auffahren, Seitenkontakt, Impulserhaltung, unterschiedliche Massen, getrennte Höhen, KI untereinander, Spieler gegen KI und das lokale Duell. Er prüft außerdem einen Fall aus 22 Metern über intakter Fahrbahn, eine Dachlage und einen Absturz unter die Strecke. Nur beim Absturz soll der Wagen explodieren.

Auf jeder der sieben Strecken beschleunigt das Testfahrzeug beim Start mit fünf Gegnern für 220 Physikschritte. In diesem Zeitfenster gab es keine Explosion. Die größte verbleibende Überlappung zwischen den KI-Kollisionskörpern betrug rund 2,8 cm in Brasilien. Der Test umfasst keine vollständigen Rennen auf allen Strecken.

```sh
python3 -m unittest discover -s tests
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/contacts.gd
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/hazards.gd
godot --headless --path game --fixed-fps 15 --script tests/tracks.gd
```
