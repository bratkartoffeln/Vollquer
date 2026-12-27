# 0.0.130 · Leitplanken beim Fahren

## Reihenfolge in der Windows-Fassung

Die Zeitangabe aus [0.0.42](../0.0.42/README.md) war für die Leitplanken zu niedrig. Die Windows-Fassung ruft die Straßenprüfung bei `0x4226bb` oder `0x4226c6` auf und bewegt dann den Wagen bei `0x422862`. Danach liest sie bei `0x422ce9` die Markierung für das Hindernis. Sie berechnet bei Bedarf den Stoß bei `0x422f58` und löscht die Markierung bei `0x42300d`. Erst danach kommt bei `0x42340e` die Abfrage für den langsameren Takt der Fahrbefehle.

Auf den sieben Klassikstrecken prüft [Godot](../../game/tracks/flight.gd) die Bande bei der Bodenfahrt jetzt in jedem der 72 Bewegungsschritte pro Sekunde. Die Messpunkte vor der Bewegung bestimmen, ob die Bande infrage kommt. Die Fahrzeugkontur nach der Bewegung bestimmt den Hebelarm des Stoßes. Beim Spieler liegen die Messzeitpunkte häufig zwischen zwei Physikbildern mit 120 Hz. Position und Richtung werden dafür interpoliert. Die eigenen Prüfungen für Kuppenflüge und Sprünge über Lücken behalten ihren bisherigen Takt.

## Gemessene Treffer

Der [Leitplankentest](../../game/tests/rails.gd) verwendet 57 einzelne Treffer aus Kanada und 45 aus den USA. Der Ausgangspunkt des jeweiligen Schritts ist aus Geschwindigkeit und Drehung zurückgerechnet. Bei einem Streifkontakt in den USA erkannte nur die frühere Position die Bande im Fahrbahnraster. Dieser Fall gehört jetzt zu den fünf festen Testbeispielen.

| Größte Abweichung direkt nach dem Stoß gegenüber Windows | 102 Treffer |
|---|---:|
| Verschiebung | 0,000002 m |
| Geschwindigkeit | 0,000341 m/s |
| Drehgeschwindigkeit | 0,000093 rad/s |

Alle 102 Stöße wurden auch mit zwei aufeinanderfolgenden Physikbildern bei 120 Hz geprüft. Im ersten Bild blieb der Impuls aus. Im zweiten stimmten Geschwindigkeit und Drehung innerhalb der Testtoleranz mit dem einzelnen 72-Hz-Schritt überein. Die Messwerte beschreiben isolierte Kontakte mit vorgegebenem Anfahrtszustand. Die Abweichung über eine ganze Runde kann größer sein.

## Island

Bei allen [fünf Geysiren](../../game/tests/strikes.gd) löste der Ausbruch für Spieler und Gegner einen Salto aus. Bei beiden [Vulkankugeln](../../game/tests/traffic.gd) löste der Kontakt eine Explosion mit Rücksetzung aus. Der Test prüft die Dachhöhe aller elf Fahrzeugmodelle.

Beim [Sprung mit dem Schulbus](../../game/tests/jumps.gd) stiegen die Kugeln im letzten Physikschritt vor dem Treffer um 6,93 cm und 4,41 cm. Nach der Explosion bekam der Wagen auf der Strecke wieder Bodenkontakt. Bei freier Flugbahn landete er hinter dem Krater. Beide Fahrtrichtungen bestanden diese Prüfungen.

## Weitere Prüfungen

28 Godot-Testreihen und 89 Python-Tests bestanden. Dazu gehören die vier [Fahrten am Straßenrand](../../game/tests/edges.gd) mit `--drives` in Kanada und Japan. In allen vier Fällen blieb der Schulbus ohne Explosion fahrbereit. Auf allen sieben Strecken erreichten fünf Gegner in beiden Richtungen das Ziel. Das lokale Testarchiv wurde mit allen 914 Einträgen geprüft. Originaldaten, Testfassungen und Aufzeichnungen bleiben lokal.
