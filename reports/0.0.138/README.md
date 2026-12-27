# 0.0.138 · Reifenhaftung nach dem Abprall

## Klassik und Arcade

Bei der Brückenanfahrt in Moosejaw Falls verlor der Schulbus nach jedem stärkeren Leitplankenkontakt einen Teil der Reifenhaftung. Ursache war das gemeinsame [Schadensmodell](../../game/race/systems.gd). In der Klassikfassung zählen die Kontakte weiter. Die Abzüge für Fahrwerk, Antrieb, Bremsen und Nitro entfallen. Der separat getestete Arcade-Modus behält seine Schäden und Reparaturen.

Die [Bewegung des Spielerwagens](../../game/drive/kiesel.gd) kann innerhalb eines Physikbilds eine Grenze der 72 Bewegungsschritte pro Sekunde überschreiten. Bei einer erkannten Bande berechnet der Wagen das Tempo und die Drehgeschwindigkeit bis zu dieser Grenze. Die [Kontaktprüfung](../../game/tracks/flight.gd) berücksichtigt die Beschleunigung auf dem Weg dorthin. Beim Abprall übernimmt die nächste Reifenmessung den versetzten Kontaktpunkt und das neue Tempo. Für den restlichen Teil des Bilds wirken Lenkung, Bremse und Reifenkraft auf die geänderte Bewegungsrichtung. Bereits vom Physiksystem gelöste Kollisionen bleiben erhalten.

## Vergleich mit der Windows-Aufzeichnung

Wie im [vorigen Vergleich](../0.0.137/README.md) beginnen 19 Anfahrten auf der kanadischen Brücke. Die kurzen Abschnitte enden nach sechs und zwölf Bewegungsschritten, die längeren nach 18 bis 48 Schritten. Der Versuch verwendet den hohen Gang und aktives Nitro. Die Anfangsladung von 97,5 Prozent beim frühesten Start, das Gas und die Lenkstellung sind Annahmen. Die Aufzeichnung enthält keine eindeutige Angabe zur Ladung.

Alle Werte in der Tabelle sind Millimeter. Die Messpunkte überlappen sich und stammen aus derselben Fahrt.

| Messpunkte bei 120 Hz | 0.0.137 Mittel | 0.0.138 Mittel | 0.0.137 Maximum | 0.0.138 Maximum |
|---|---:|---:|---:|---:|
| 38 kurze, Höhe | 0,760 | 0,111 | 6,752 | 0,488 |
| 38 kurze, Abstand in der Ebene | 3,466 | 1,280 | 38,500 | 3,685 |
| 51 längere, Höhe | 12,240 | 0,333 | 130,023 | 0,893 |
| 51 längere, Abstand in der Ebene | 25,013 | 3,484 | 193,219 | 7,835 |

Bei 72 Hz lag der mittlere horizontale Abstand der längeren Anfahrten bei 0,102 mm, zuvor bei 6,405 mm. Das belegt die Wirkung der unveränderten Haftung an dieser Stelle. Wie die Windows-Fassung andere Arten von Schäden behandelt, lässt sich daraus allein nicht ableiten.

## Fahrversuche und Grenzen

Der [Brückentest](../../game/tests/crests.gd) enthält zwei weitere Anfahrten mit unterschiedlichem Zeitpunkt des Abpralls innerhalb eines Physikbilds. Der [Leitplankentest](../../game/tests/rails.gd) prüft den Kontaktpunkt, das Tempo der nächsten Reifenmessung und die unveränderte Haftung. Beim Nitrostart nach 101 Metern erfolgt der Kontakt jetzt auf der Straße. Ein zusätzlicher Start bei 106 Metern prüft den Abprall während des Flugs. Die bisherigen Grenzwerte für Höhe und Fahrspur bleiben erhalten.

In einer separaten Versuchsreihe mit 14 weiteren Nitrostartpunkten erreichte der Bus jeweils die 235-Meter-Marke ohne Explosion. Bei 96 und 97 Metern löste die Steuerung im selben Abschnitt aus. Nach zwei Bandenkontakten hatten für bis zu 44 Physikschritte weniger als zwei Räder Kontakt zur Straße, zuvor waren es 23 Schritte. Das sind bei 120 Hz rund 0,37 statt 0,19 Sekunden. Bei 108 Metern waren es 14 Schritte. Diese drei Zusatzfahrten überschritten die für die regulären Kuppenfahrten verwendete Grenze von zehn Schritten. Für diese Linien fehlt noch ein Vergleich mit dem Original.

Auf Cape Thor lösten die fünf Geysire während des Ausbruchs einen Salto aus. Die ruhenden Öffnungen blieben passierbar. Der Bus traf in getrennten Sprüngen beide aufsteigenden Vulkankugeln, explodierte und kehrte jeweils auf die Straße zurück. Ein freier Sprung blieb ohne Treffer. Die Tests liefen normal und gespiegelt.

34 reguläre Godot-Testreihen und 89 Python-Tests bestanden. Alle 914 Archiveinträge wurden lokal mit dem Projekt verglichen. Die sieben Minikarten stimmen mit den Streckendaten überein. Das Spielpaket und die Originaldaten bleiben lokal.
