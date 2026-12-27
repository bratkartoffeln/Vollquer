# 0.0.190 · Explosionen, Blitzsplitter und Kamerastoß

## Ablauf

Eine Explosion wirft 15 brennende Splitter aus. Beim Blitz oder Geysir löst sich ein einzelner rauchender Splitter. In der deutschen Windows-Fassung ziehen beide Effekte ihre Zufallswerte aus derselben Folge wie Fahrzeugkontakte und lose Hindernisse. Vollquer verwendet diese Folge jetzt auch für die Splitterform, den Rauch, die kleinen Explosionsgeräusche und die Kamerabewegung.

- Ab `0x42f00b` und `0x426109` entstehen zuerst Geschwindigkeit und Drehung. Die fünf Zufallswerte für die Dreiecksecken folgen beim ersten Schritt des jeweiligen Splitters ab `0x42fc89`. Vor diesem Schritt zeichnet Vollquer das Dreieck noch nicht.
- Bei `0x42fe30` verbraucht eine Rauchspur einen Zufallswert, obwohl der Aufstieg nach dem Abschneiden immer eine Festkommaeinheit beträgt. Auch mit ausgeblendeter Spur bleibt dieser Aufruf erhalten.
- Bei `0x42ffdc` hängt der kleine Explosionston von der erfolgreichen Erzeugung eines Feuerbilds ab.
- Die Kamerahöhe erhält ab `0x42f436` für die Schritte 0 bis 20 den Wert `(20 − Schritt) × Zufallsbruch × 25`. Der letzte Aufruf liefert immer null und verändert dennoch den Zustand des Generators. Die Rücksetzung liest die Werte ihrer eigenen Explosion, auch bei einer über das LAN gemeldeten Rücksetzung. Die Kamera kann beliebig oft abgefragt werden, ohne die Folge weiterzuschalten. Im Wasser entfällt der Stoß.

## Vergleich

Für die Startwerte 1 bis 64 liefen die relevanten Routinen aus der lokalen Blei_win.exe in Unicorn. Der Vergleich prüfte eine einzelne Explosion über 80 Schritte und einen einzelnen Blitzsplitter über 30 Schritte pro Startwert. Der Messaufbau protokollierte die Aufrufe zur Tonausgabe und nahm bei der Teilchenvergabe freie Plätze an.

| Prüfung | Ergebnis |
| --- | --- |
| 7.040 Schritte bei 36 Hz | Zufallszustand vor der Splitterverarbeitung, Kamerahöhe in 1/16.384 Einheiten und kumulierte Anzahl kleiner Explosionsgeräusche stimmen überein |
| 1.024 Splitter | Alle drei Geschwindigkeitswerte, drei Drehwerte und neun Eckkoordinaten stimmen überein |
| Startwert 1 | Nächster 14-Bit-Wert nach der Explosion 299, nach dem Blitz 1.289, jeweils mit und ohne sichtbare Rauchspur |
| Island über Loopback | Beide Prozesse melden den Salto am Geysir und die Explosion an der Vulkankugel |

[Explosionstest](../../game/tests/explosion.gd) und [Kameratest](../../game/tests/camera.gd) sichern Beispiele im Projekt. Die Originaldaten und die vollständigen lokalen Messreihen bleiben außerhalb von Git.

Die Vergleichsreihen behandeln isolierte Ereignisse. Gleichzeitige Effekte, ein voller Teilchenspeicher und die Reihenfolge aller Zufallsaufrufe von Wetter und Fahrern über ein vollständiges Rennen sind noch nicht mit Windows abgeglichen. Der LAN-Test prüft die Ereignisse auf beiden Seiten. Er belegt keine bildgenaue Synchronisation der Kameras.
