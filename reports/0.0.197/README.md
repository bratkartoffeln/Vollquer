# Cape Thor – Kontakt mit Vulkansteinen

Classic prüft bei Verkehr, rollenden Vulkansteinen, Wirbelsturm und heißen Kratern standardmäßig die Fahrzeugmitte. Die Prüfung der Fahrzeugkanten aus [0.0.80](../0.0.80/README.md) bleibt mit `"original_obstacle_centres": false` in einer eigenen Variante verfügbar. Bereits eingetragene Werte bleiben erhalten. Kontakte zwischen Rennwagen verwenden weiterhin die Karosserie.

## Reihenfolge und Grenze

Die deutsche Windows-Version ruft bei 0x4226c6 die Fahrbahn- und Hindernisprüfung auf. Erst später bewegt 0x417830 die Objekte. [Moving](../../game/tracks/moving.gd) berechnet für Verkehr und Wirbelsturm den zuletzt abgeschlossenen Bahnpunkt samt Drehung getrennt von der interpolierten Darstellung. Auch die Entfernungsvorprüfung für Spieler und Gegner verwendet diesen Punkt.

Auf Cape Thor verlangt 0x424795 für jede Achse weniger als 30 Karteneinheiten Abstand. Das entspricht 1,35 m horizontal und 0,63 m vertikal. Die Höhe der Wagenmitte liegt fünf Karteneinheiten über der Referenzebene. In Godot gelten wegen der begrenzten Genauigkeit der Weltkoordinaten Werte innerhalb der Rundungstoleranz von 30 als Grenzfall ohne Treffer.

## Vergleich mit den lokalen Originaldaten

Die Windows-Routinen für die POS-Bewegung und der Abschnitt 0x424735 bis 0x424807 liefen mit den beiden Originalbahnen. An allen 143 bzw. 151 Punkten wurde jede der drei Achsen mit sieben Abständen geprüft (0 und jeweils ±29,9, ±30 und ±30,1). Bei den 6.174 Vorgaben stimmten die Trefferentscheidungen für Spieler und Gegner mit Windows überein. Die gespiegelten Godot-Prüfungen verwendeten dieselben Erwartungen mit umgekehrtem X-Vorzeichen. Der [Regressionstest](../../game/tests/traffic.gd) prüft auch die Explosion und die Rücksetzung bei zwei gezielt gesetzten Kontakten.

Beim Sprung des Schulbusses über den Krater streifte die bisherige Linie den zweiten Stein nur mit der Fahrzeugkante. Die aufgezeichneten Wagenpositionen aus Godot wurden dem Windows-Test vorgelegt. Auf der bisherigen Linie lag der kleinste Wert des jeweils größten Achsenabstands bei 38,31 Karteneinheiten. Kein Treffer in 71 Proben. Mit zwei Metern seitlichem Versatz und Start bei Bahnschritt 24 statt 31 ergab die 18. Probe einen Treffer bei 27,53 Einheiten. Der [Sprungtest](../../game/tests/jumps.gd) prüft beide Linien in beiden Richtungen und die bisherige Linie zusätzlich mit Kantenprüfung.

Die Flugbahn stammt aus Godot. Die Windows-Prüfung belegt die Entscheidung an vorgegebenen Positionen. Sie deckt weder die vollständige Flugphysik noch den Rennverlauf mit allen Gegnern ab. Originaldaten und vollständige Messreihen bleiben lokal.
