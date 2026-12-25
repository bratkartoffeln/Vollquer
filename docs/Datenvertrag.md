# Datenvertrag für den Prototyp

Beide JSON-Dateien enthalten einen Planungsstand mit `version = 1`. Sie sind keine vollständige Physikkonfiguration. Die Inhalte definieren die Sollwerte. Fehlen im Prototyp Details, begründete Startwerte getrennt als versionierbare Laufzeitdaten anlegen. Erfolgreich geprüfte Änderungen gemeinsam mit Tests und Doku übernehmen.

## Fahrzeug und Teile

- `V01` bis `V12` identifizieren Autos. `unlock = 0` bedeutet Starter, sonst Freischaltung nach dem entsprechenden Duell. `kg`, `kw`, `wheelbase_m`, `vmax_kmh` und `t100_s` bezeichnen Serienmasse, Spitzenleistung, Radstand, Endgeschwindigkeit ohne Schub und Sekunden von 0 bis 100 km/h. Im Spiel werden Geschwindigkeiten in m/s intern und km/h im HUD geführt. Einheiten niemals pro Frame umrechnen und zurückschreiben.
- M01 ergänzt Radgröße, Spurweite, Schwerpunkt, Achslast, Federweg, Dämpfung, Trägheitsmomente, Antriebsmoment über Drehzahl, Gangstufen, Achsübersetzung, Bremsbalance, Luft- und Rollwiderstand. Starte für V01 auf vier Rädern mit 0,29 m Radius, 1,47 m Spurweite, 60 % Vorderachslast und 0,48 m Schwerpunkt über Boden. Erst anhand von Messungen nachkalibrieren. Für V12 eine feste Gangstufe mit veränderlicher Endübersetzung und eine eigene Kennlinie nutzen.
- Die acht `slot`-Werte bestimmen gegenseitigen Ausschluss. Ein leerer Platz entspricht Serie. `pi` ist ein ganzzahliger Aufschlag. Grenzwertprüfung auf dem Server durch Neuberechnung aus zugelassenen IDs. Kein Serienwert wird überschrieben.
- `key` und `side` nennen Haupt- und Nebenwirkung. `factor` und `factor2` sind Multiplikatoren, außer bei Feldern mit `_add`, `_add_kg` oder `_add_m`. Dort ist der Wert ein Summand. `none` überspringen, unbekannte Schlüssel zurückweisen. Pro Eigenschaft zuerst alle Faktoren anwenden, dann feste Summanden. Danach Schaden und zeitliche Effekte anwenden und die physikalischen Grenzen prüfen.
- `mu_paved` gilt für Asphalt, Pflaster und Beton, `mu_loose` für Schotter, Lehm und Schnee. Holz erhält keinen der beiden Boni. `brake_rear_share_add` verschiebt den relativen Hinterachsanteil und senkt vorn entsprechend. `lock_add` gilt auf angetriebenen Achsen und ist bei 1 gedeckelt. `final_drive` verändert Radmoment und Geschwindigkeit bei gleicher Motordrehzahl über dieselbe Übersetzung. Keinen weiteren direkten Bonus auf Höchsttempo vergeben.
- `mid_torque` adressiert 30–70 %, `high_torque` 70–100 % der maximalen Motordrehzahl. Mit weichem Übergang über 5 Prozentpunkte arbeiten. Kapazität begrenzt gespeicherte Energie bei jedem Wechsel. Aufbau mit V02 und B01 ergibt PI 455. B06 erhöht auf 467.
- `seconds = 0` bezeichnet einen Soforteffekt. `P04` hat 6 s Lebensdauer ab Ablage, darin 0,6 s Vorlauf. `P05` stößt vom Mittelpunkt der Angriffslinie weg, bei exakt mittigem Kontakt nach rechts relativ zum Angreifer. Negative Effekte sind P04–P06. Extras über Tickfristen steuern, nicht über Bildzähler.

## Rennen und Geld

Jedes Kapitel hat vier Vorläufe und ein Duell. `E34` ist der vierte Auftrag von Kapitel 3. Erfolgreiche Veranstaltung und verbuchter Lauf sind zwei getrennte Merkmale. Die erste erfolgreiche Ausführung einer Event-ID zahlt `credits_first`, jeder weitere erfolgreiche Lauf mit neuer Lauf-ID `repeat_credits`. Doppelt empfangene Lauf-ID, Abbruch, DNF und verfehltes Ziel zahlen 0. Vor dem Duell müssen drei unterschiedliche Vorläufe desselben Kapitels verbucht sein. Freie Rennen zahlen keine Storyprämien.

`part` in den Kapiteldaten bedeutet Freischaltung der Warengruppe, im Finale eine kosmetische Belohnung. Duellgegner dürfen ihr vorgegebenes Auto bereits vor der Freischaltung des Spielers verwenden. Der PI-Deckel gilt auch für sie. Die Serienwerte aller Starter liegen unter jedem Deckel. Ob sie auch zeitlich konkurrenzfähig sind, muss M13 zeigen.

## Kranbogen in 3D

Koordinaten in Metern, X nach Osten, Y nach oben, Z nach Süden. Die Liste `loop` ist zyklisch und endet ohne doppelten ersten Punkt. Alle Indizes beginnen bei 0. Normale Richtung ist aufsteigende Reihenfolge. Die erste Tangente zeigt nach +X. Die Startplätze haben X = −12, −20, −28 oder −36 m und Z = ±3,1 m, Höhe aus Bodenabfrage plus Einfederungsreserve. Dekoration und Tor dürfen den Fahrweg nicht schneiden.

Für ein Segment von B nach C mit den Nachbarn A und D die uniforme Catmull-Rom-Kurve komponentenweise auswerten. Die Punkte sind Vektoren.

```text
P(t) = 0.5 * (2B + (-A+C)t + (2A-5B+4C-D)t² + (-A+3B-3C+D)t³)
t = j/64, j = 0..64
```

Offene Nebenlinie am Anfang und Ende durch Wiederholung des jeweiligen Randpunkts ergänzen. Summiere die 3D-Abstände der aufeinanderfolgenden Proben ohne Zwischenrundung. Die Nebenlinie ersetzt die Segmente von Knoten 5 bis 9. Der äußere Ast führt über Knoten 7 zum Service. Die Reihen mit Extras liegen bei 1 und 11. Die vier Tore liegen bei 2, 4, 10 und 12. Erst am Ende auf ganze Meter runden. Beim Zusammenführen die Fahrfläche geometrisch vereinigen. Die Formel beschreibt Mittellinien und keine fertigen Kollisionsdreiecke.

Für eine Gegenrichtung neue Startplätze und Tororientierungen ableiten und prüfen. Ein Reset setzt niemals die zuletzt bestätigte Torfolge zurück. Service höchstens einmal je Fahrer und Runde bei gültiger Vorwärtsdurchfahrt. Bei deaktiviertem Schub und Schaden ist die Servicegasse eine reine Alternativroute.

## Zustände im Netz

Ein lokaler InputFrame enthält Tick, Fahrer-ID, Sequenz, Lenkwert in [−1, 1], Gas, Bremse in [0, 1], Handbremse, Schub und optional eine eindeutige Item- oder Reset-Aktion. Der Server ermittelt die Fahrer-ID über den Sitzplatz der Verbindung. Aktions-ID mit Renn-ID und Sitzplatz zusammen auswerten. Ein Zustand enthält Servertick, bestätigte Sequenz, Pose, Geschwindigkeiten, Radzustände soweit für die Vorhersage nötig, Schaden, Schub, Extras, Fristen, letzte Tore und Rundenstand. Unzuverlässige Änderungen regelmäßig durch einen vollständigen Stand absichern. Zwischenstände sind kein Ersatz für die endgültige Ergebnisnachricht.
