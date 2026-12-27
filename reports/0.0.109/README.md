# 0.0.109 · Geysire, Vulkankugeln und lange Sprünge

## Cape Thor auf Island

Die fünf Geysire sind bereits auf die Straße gezeichnet. Über jedem lag ein flaches Rechteck aus zwei Dreiecken mit einer Felstextur. An einer Steigung verschwand das Rechteck teilweise in der Straße und hinterließ einen dunklen Streifen. Jetzt bleibt nur das Modell der Kontaktfläche unsichtbar. Ein Bildvergleich aller fünf Öffnungen aus der Vogelperspektive ergab dieselben Pixel wie bei der freien Sicht auf die Straße.

Die Geysire behalten ihren bisherigen Takt, den Rauch und den Salto während des Ausbruchs. Das Spiel meldet „Geysir!“. Die [Messungen der Windows-Fassung](../0.0.52/README.md) beschreiben die Zeitsteuerung.

Die beiden rotierenden Kugeln über dem großen Vulkan folgen ihren eigenen Bewegungsdaten. Spieler und Gegner übersprangen bisher im Flug die Prüfung auf solche Hindernisse. Jetzt kann eine Kugel auch im Sprung eine Explosion mit Rücksetzung auslösen. Dazu erscheint „Vulkankugel getroffen“. Bei ausgeschalteten Hindernissen bleibt der Sprung frei.

Für die Standardprüfung wird jede Kugel durch eine Kugelfläche und der Wagen durch einen mitgedrehten Kasten angenähert. Die Radien von 2,04 und 2,07 m ergeben sich aus den mittleren Modelldurchmessern. Die Prüfung umfasst Dach und Räder. Die engere Mittelpunktprüfung der Windows-Fassung bleibt über `Original Obstacle Centres` wählbar.

## Lost Ruins in Brasilien

Alle fünf Gegner im Vergleichslauf unterschritten bei der Landung die Höhe der Zielmarke um mehr als acht Meter. Die Strecke verläuft dort bergab. Die bisherige Höhenprüfung brach ihre Flüge ein bis vier Schritte vor Bodenkontakt ab. Gegner prüfen dort nun wie der Spieler, ob noch Fahrbahn unter ihnen liegt oder die nächste Bodenmessung aussteht. Felskontakte, verfehlte Übergänge und die Flugzeitgrenze bleiben aktiv.

## Prüfungen in Godot 4.8

- [Verkehr](../../game/tests/traffic.gd) prüft beide Kugeln, beide Streckenrichtungen, Dachkontakte und knappe Vorbeifahrten für elf Wagen sowie Treffer bei Spielern und Gegnern. [Streckenphysik](../../game/tests/hazards.gd) prüft die Ruhephase, den Salto und die Landung am Geysir.
- Mit dem Schulbus bei 50 m/s Anfahrt auf die zweite Schanze traf je nach Linie und Zeitpunkt die eine oder die andere Kugel. Bei freier Flugbahn gelang die Landung. Nach der Explosion auf der gespiegelten Strecke hatte der Wagen nach der Rücksetzung wieder vier Radkontakte.
- [Gegnersprünge](../../game/tests/rival_jumps.gd) prüft 88 Rampenfälle und die fünf schnellen Absprünge in Brasilien jeweils normal und gespiegelt. Zwischen den Aufsetzpunkten von Spieler und Gegner lagen höchstens 0,29 mm. Diese fünf Absprünge stammen aus Godot und dienen dem Vergleich der beiden Steuerungen.
- Auf allen sieben Kursen erreichten bei 30, 72 und 120 Hz alle fünf Gegner das Ziel. Der Vergleich lief ohne Hindernisse und ohne Spieler. Die fünf Rücksetzungen in Brasilien entfielen, der zu kurze Sprung auf Island blieb erhalten.
- 89 Python-Tests, sieben Minikarten und alle 914 Einträge des lokalen Archivs wurden geprüft. Aufnahmen, Testprojekt und Originaldaten bleiben lokal.
