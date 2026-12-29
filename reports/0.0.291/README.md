# 0.0.291 · Bratwurst Blitz im Südharz

Die Deutschlandrunde führt durch eine frei gestaltete Landschaft rund um Stolberg. Der Kurs wächst von 4.657 auf **5.545 Meter**. Rund die Hälfte der zusätzlichen Strecke liegt auf der Autobahn, die andere Hälfte auf dem kurvigen Rückweg durch das Tal. Der Name und der Platz in der Streckenauswahl bleiben erhalten.

![Blick auf die neue Burg und die Auffahrt aus der Godot-Streckenvorschau](../../game/classic/germany/preview.png)

## Streckenverlauf und Gestaltung

Auf der A 38 führen drei Fahrstreifen und ein Standstreifen je Richtung bis zur Baustelle. Mit aktiven Hindernissen fahren drei Kombis mit rund 89 km/h auf der Mittelspur und vier Lkw mit etwa 67 km/h auf der rechten Spur. Sie verlassen die Autobahn vor der Sperrung. Die Gegner prüfen beim Überholen die freie Spur und bremsen, wenn der Platz fehlt. Auf der Gegenfahrbahn fahren 30 Fahrzeuge weiter bis zum Kartenrand. Vier Smiley-Schilder und der Blitzer bleiben.

Vom gepflasterten Marktplatz geht es über die Landstraße hinauf zur Burg. Im Hof stehen Linden und ein Brunnen. Ein Salzstadel, eine überdachte Holzbrücke und ein Holzlader ersetzen die früheren Festplatzmotive. Am Berg kann ein herabfallender Fels das Autodach treffen. Hinter dem Werk führen vier weitere Kurven an einem Hof, einer Haltestelle und einer Freileitung vorbei zur Auffahrt. Die [Hindernisliste](../../docs/Bratwurst-Blitz-Hindernisse.md) beschreibt die Wirkung auf Spieler und KI.

Für den Vergleich mit Kanada und Österreich dienten Godot-Aufnahmen aus der Spielkamera. Die Gestaltung nimmt deren Materialfarben und Texturmaßstab auf. Dazu gehören die Körnung des Asphalts, kleinteiliges Pflaster, Schiefer, Ziegel und Mauerwerk. Die Sichtprüfung umfasste auch die Spurmarkierungen an der Auffahrt, die Lkw beim Überholen, den Burghof und die gespiegelte Nachtfahrt.

## Abnahme mit Godot 4.8

| Prüfung | Ergebnis |
|---|---|
| Vollständiger Classic-Import und Start | 8 Strecken, 11 Fahrzeuge, 50 HD-Texturen. Der native Test und der direkte Start der Deutschland-Szene im F5-Projekt liefen fehlerfrei. |
| Fahrbahn und Gabelungen | 11.304 Autobahnproben, 50.080 Bodenproben, 18.526 Bandenproben und 120 Frontalproben bestanden. |
| Freiraum und Bahn | 18.160 Straßenproben, 13.132 Pflanzen einschließlich 11.312 Bäumen und 56 geparkte Fahrzeuge ohne festgestellte Überschneidungen. Die Bahnbrücken haben bei 815 Wasserproben mindestens 4,91 m Abstand. |
| KI und Ideallinie | Alle 11 Modelle auf 4 Schwierigkeitsgraden in beiden Richtungen, jeweils mit und ohne geplante Abkürzungen. Alle 176 Einzelfahrten gelangen ohne Rücksetzung. |
| Überholen und Rennen | 45 kontrollierte Überholvorgänge ohne Kontakt. Mit Verkehr und Hindernissen kamen in beiden Richtungen alle fünf Gegner nach drei Runden ins Ziel. In einem separaten Profirennen gab es auf der normalen Strecke eine Rücksetzung, gespiegelt keine. |
| Sprünge, Abkürzungen und Hindernisse | 176 Sprungfahrten, fünf Abkürzungen und 176 Reaktionsproben bestanden. |
| Spielmodi | Classic und Eigen, normale und gespiegelte Strecke, Tag und Nacht, Einzelspielermodi, Splitscreen und LAN-Zustandsabgleich geprüft. |
| Weitere Prüfungen | Zeitrennen, Rekordtafeln, Debug-Ideallinie, Streckenladen und 93 Python-Tests bestanden. |

Die ältere Runde behält ihre Rekordschlüssel und Geisterdateien. Die längere Runde schreibt eigene Bestzeiten unter `lapHARZ` und `totalHARZ` und ihren Geist für drei Runden nach `HARZ.VQG`. Der Rekordtafeltest meldet nach erfolgreichem Abschluss beim Beenden im Headless-Modus noch offene Godot-Ressourcen. Diese Meldungen treten auch mit 0.0.290 auf.

Zum Probefahren in der freien Fahrt **8** drücken. Für das Überholen auf der Autobahn die Hindernisse einschalten.
