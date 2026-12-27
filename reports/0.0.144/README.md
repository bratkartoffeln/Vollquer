# 0.0.144 · Geysirdampf und Wirbelsturm

## Im Spiel

Auf Island lösen die fünf Geysire während des Ausbruchs einen Salto aus. Die Dampfwolken steigen nach dem Ende der gefährlichen Phase noch kurz weiter. Wer beim Sprung über den Vulkan eine der beiden aufsteigenden Kugeln trifft, explodiert und wird zurückgesetzt. Ein Sprung zwischen den Kugeln bleibt möglich.

In den USA erzeugten die Streckenatmosphäre und die Reifeneffekte am Wirbelsturm beide die gleiche Art Staub. Nach 130 Schritten waren zweimal 15 Wolken aktiv. Jetzt erzeugt die Streckenatmosphäre allein die 15 Wolken. Dazu kommen die kleinen Staubspuren der ausgeworfenen Trümmer, wenn „Rauch“ eingeschaltet ist.

## Vergleich mit der deutschen Windows-Fassung

Die Adressen beziehen sich auf die lokal bereitgestellte `Blei_win.exe`.

- Der [Zufallsgenerator](../../game/tracks/classic_random.gd) folgt `0x469580`. Der 32-Bit-Zustand wird mit 214013 multipliziert und um 2531011 erhöht. Die Bits 16 bis 30 liefern die Ganzzahl. Für Brüche verwendet `0x446220` die unteren 14 Bits dieses Ergebnisses und teilt durch 16384. Im Einzelrennen orientiert sich die Initialisierung an der vorzeichenbehafteten X-Koordinate des ersten Wagens in Karteneinheiten bei `0x414f5f`.
- Die Zähler der [Geysire](../../game/tracks/weather.gd) starten gemäß `0x41c1d4` um jeweils acht Schritte versetzt. Bei `0x42b97c` entstehen zwei Zufallswerte für den Ort, auch in den Zwischenphasen ohne sichtbaren Ausstoß. Bei `0x42ba1d` verwirft die Routine einen Wert vor dem konstanten Aufstieg. So ergeben sich über 55 Schritte und fünf Geysire 325 Ziehungen und 35 Wolken. Der Test mit Startwert 193 prüft Versatz, Drift, Größe, Wachstum und Endzustand auch bei einem Sprung der Simulationszeit.
- Bei `0x42b574` entsteht alle zwei Schritte eine Staubwolke am Wirbelsturm. Die Entscheidung über ein Trümmerteil bei `0x42b734` fällt in jedem Schritt. Die beiden Ansichten berechnen die gleichen Zufallswerte. Nur die erste erzeugt die gemeinsam gezeichneten Trümmer.
- Das Optionsfeld bei `0x5c2120 + 0x117` landet über `0x419344` in `0x563b90`. Die Prüfungen bei `0x42ac56` und `0x42aeaa` betreffen unter anderem den Qualm der Streckenfahrzeuge und den aufgewirbelten Schnee der Lawine. Die separate Routine für Wirbelsturm und Geysire bei `0x42b540` läuft unabhängig davon.

## Messungen

Die lokale [Windows-Aufzeichnung aus 0.0.52](../0.0.52/README.md) enthält 18.055 Zustände von 113 Dampfwolken mit Lebensdauer 20. Für jede Wolke wurden aus der frühesten Beobachtung und der gespeicherten Geschwindigkeit die Anfangsposition und die Anfangsbreite zurückgerechnet. Godot berechnete daraus die späteren Zustände. Für 2.125 unterschiedliche Folgebeobachtungen stimmten Breite und Animationsbild überein. Der größte Abstand der Positionen lag unter 0,016 mm.

Bei 48 der 18.055 Einträge lag die aus Ausbruchszähler und Alter zurückgerechnete Phase einen Schritt vor einer möglichen Ausstoßphase. Bei jeder der 113 Wolken gab es auch passende Beobachtungen. Die genaue Ursache des Versatzes ist offen.

Der [Bildtest](../../game/tests/mist.gd) isoliert je eine Quellenart und vergleicht dieselbe Ansicht mit eingeschalteter Option, ausgeschalteter Option und ganz ohne Wolken. Alle sieben Vergleiche stimmten mit der erwarteten Sichtbarkeit überein.

| Strecke und Quelle | Veränderte Pixel gegenüber leerer Ansicht | Bei „Rauch aus“ |
| --- | ---: | --- |
| Kanada, Qualm | 12.933 | ausgeblendet |
| USA, Staub am Wirbelsturm | 47.173 | sichtbar |
| Brasilien, Sprühnebel | 121.591 | sichtbar |
| Österreich, Dampf | 41.056 | sichtbar |
| Österreich, Lawinenstaub | 5.692 | ausgeblendet |
| Island, Qualm | 7.900 | ausgeblendet |
| Island, Nebel | 134.847 | sichtbar |

Godot 4.8 prüfte außerdem die beiden Streckenrichtungen, Salti, Vulkansprünge, Wetter, Fahrzeugkontakte, Explosionen, Zielansichten, Optionen, Menüs und Minikarten. Zwei lokale Prozesse meldeten auf Island übereinstimmend Salto und Explosion. Alle 89 Python-Tests und die Prüfung der 927 Archiveinträge bestanden.

## Grenzen

Die Aufzeichnung bestätigt das Verhalten bei vorgegebenen Startwerten. Godot verwendet getrennte Zufallszustände für Nebel und Gewitter sowie einen gemeinsamen Startwert für die beiden Ansichten eines Duells. Die Reihenfolge aller Zufallsaufrufe der Windows-Fassung über ein ganzes Rennen ist noch nicht rekonstruiert. Die Bildtests vergleichen Varianten der Godot-Fassung. Originaldaten, Aufnahmen und Testprojekte bleiben lokal.
