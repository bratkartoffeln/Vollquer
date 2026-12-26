# 0.0.101 · Ausrollen vor dem Sprung

## Was sich beim Fahren ändert

Die [Rampenmessung](../../game/tracks/flight.gd) übernimmt beim Spieler die bisherige Längs- und Querneigung. Für die Abstände der vier Bodenmesspunkte verwenden Spieler und Gegner das Tempo des vorherigen 72-Hz-Schritts. Am Rand der Schanze kann davon abhängen, wann die Vorderräder die Straße verlassen.

Beim Ausrollen auf markierten Rampen berücksichtigt der [Antrieb](../../game/drive/kiesel.gd) die Neigung für die waagerechte Strecke entlang beider Kartenachsen. Jolt prüft Kollisionen mit der entsprechenden Geschwindigkeit. Nach dem Schritt wird die tatsächliche Geschwindigkeit wieder in Motoreinheiten umgerechnet. Die letzte Verzögerung endet an der 72-Hz-Grenze des Absprungs. Die zusätzliche Wegkorrektur gilt nur ohne Gas, Bremse, Handbremse und Turbo. Beim Versuch mit gehaltenem Gas scheiterten drei bisher erfolgreiche Fahrten in den USA und der Karibik. Für diese Anfahrten fehlen vergleichbare Windows-Messungen.

## Messabstand

Aus 14 Windows-Fahrten in Kanada und den USA wurden 99 Bodenmessungen mit vier gültigen Kontaktpunkten ausgewertet. Für die letzte Messung vor jedem aufgezeichneten Ort wurde die Bewegung eines 72-Hz-Schritts anhand von Geschwindigkeit und Neigung zurückgerechnet. Mit dem gespeicherten Abstandsfaktor ergaben sich über die 99 Messungen insgesamt 0,03 mm absoluter Höhenfehler, mit dem neuesten Tempo rund 84 mm. Bei 82 vollständigen Zweischrittintervallen entsprach der gespeicherte Faktor dem Tempo am Anfang des Intervalls bis auf 0,0003 m/s. Die Bodenmessung erfolgt vor der letzten Vorwärtsbewegung.

Beim Coop in Kanada reicht ein Wechsel von 43,78 auf 43,12 m/s aus, um die vorderen Messpunkte auf die andere Seite der Kante zu versetzen. Der [Test](../../game/tests/approach.gd) prüft den verkürzten Messabstand und die gemessene Bodenhöhe von 7,208094 m. Mit dem jüngeren Tempowert lag die Höhe hier 24 mm darüber.

## Vergleich ab Gaswegnahme

Der Test setzte bisher auch auf steilen Rampen ein waagerechtes Auto ohne vorherigen Motorbefehl ein. Der Schulbus verlor in den USA schon in den ersten zwei Godot-Schritten über 2 m/s. Jetzt richtet der Test das Fahrwerk an der Fahrbahn aus und übernimmt die aufgezeichnete Neigung. Er schätzt die noch wirkende Antriebskraft aus dem vorangegangenen Geschwindigkeitsunterschied und der Hangabtriebskraft. Die zwei oder drei Schritte bis zur nächsten Aufzeichnung ergeben sich aus dem zurückgelegten Weg. Diese Anfangswerte gehören nur zum Versuch.

| 25 ungespiegelte Anfahrten | Ergebnis wie Windows | Größter Tempofehler | Abstand am Absprung | Abstand beim Aufprall |
| --- | ---: | ---: | ---: | ---: |
| 0.0.100 mit bisherigem Test | 25 | 2,11 m/s | 0,80 m | 1,71 m |
| 0.0.100 mit angeglichenem Start | 21 | 1,54 m/s | 0,74 m | 2,37 m |
| 0.0.101 mit angeglichenem Start | 25 | 0,30 m/s | 0,55 m | 1,23 m |

Die gespiegelte Gegenprobe verwendet abgeleitete Sollwerte. Beim US-Coop lag der größte Abstand dort bei 1,91 m. Die bisherige Grenze von 2 m bleibt bestehen. Für beide Richtungen gelten jetzt strengere Grenzen von 0,4 m/s und 0,65 m beim Abheben. Die Fahrten dienen auch der Abstimmung und sind keine unabhängige Messung aller möglichen Anfahrten.

## Prüfungen

- Bei 43 m/s Anfangsgeschwindigkeit verfehlten mit Gas 32 von 484 Versuchen die Landung, zuvor 33. Beim Ausrollen waren es 146 von 242 statt 128. Diese Versuche beginnen acht Meter vor der Schanze ohne vorherigen Motorbefehl. Alle Prüfungen auf Absturz und Rückkehr bestanden. Welche dieser Grenzfälle im Original gelingen, ist offen.
- Godot 4.8 prüfte Anfahrt, Fahrzeuge, Fahrbahnebenen und 88 KI-Sprünge im Versionsordner und im editierbaren Projekt. Hinzu kamen Kuppen, Klippen, Rückkehr, Wasser, Leitplanken, Hindernisse, Gegnerbewegung, Reifenhaftung, Fahrverhalten, Motoren und Turbo.
- 88 Python-Tests bestanden. Alle 914 ZIP-Einträge stimmen mit dem Versionsordner überein. Die sieben Minikarten und Stichproben der Effekte und Geräusche wurden lokal geprüft. Originaldateien und Messreihen bleiben lokal.
