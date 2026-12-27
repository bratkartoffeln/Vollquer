# 0.0.192 · Wirbelsturm in Gold Rush

## Treffer

Die Windows-Fassung zieht bei `0x4262c0` zwei Werte aus derselben Folge wie bei anderen Kollisionen. Der erste bestimmt den Auftrieb, der zweite die Drehung. Die bisherigen Formeln aus [0.0.51](../0.0.51/README.md) stimmen. Vollquer verwendete dafür bisher zwei unabhängige Aufrufe von Godots allgemeinem Zufallsgenerator.

Spieler und KI greifen jetzt auf dieselbe Kollisionsfolge zu. Im Einzelspieler verwenden auch die lokalen Dampf- und Staubquellen und die Trümmer des Wirbelsturms diese Folge. Im geteilten Bildschirm teilen sich beide Fahrer und die KI die Kollisionsfolge. Die beiden Ansichten berechnen die Atmosphäre mit eigenen, gleich gestarteten Generatoren, damit sie deren Zufallswerte nicht zweimal aus der Kollisionsfolge entnehmen.

[Der Fahrtest](../../game/tests/strikes.gd) prüft in beiden Streckenrichtungen zwei unmittelbar aufeinanderfolgende Treffer. Beim Spieler bleibt die horizontale Bewegung einschließlich der seitlichen Komponente erhalten. Der Gegner erhält das folgende Wertepaar. Ein weiterer Treffer während seines Flugs verbraucht keinen Wert.

## Vergleich mit der deutschen Windows-Fassung

Die lokalen Vergleichsläufe in Unicorn verbinden die Wirbelroutine ab `0x42b574` mit der Stoßrechnung ab `0x4262c0`. Die Teilchenvergabe wurde protokolliert und als erfolgreich behandelt.

- Mit 64 Startwerten und je 128 Schritten stimmten in allen 8.192 Fällen die vertikale Geschwindigkeit, die Drehgeschwindigkeit und der Zustand des Zufallsgenerators überein. In 2.280 Fällen griff die Begrenzung auf −10.
- Für alle 827 Trümmerteile stimmten Position und Geschwindigkeit. Bei 316 davon war die Abwurfhöhe vor der Korrektur um eine Karteneinheit zu niedrig. Bei `0x42b787` addiert das Original die vorzeichenbehaftete Höhe vor dem Abschneiden. Der Unterschied betrifft die absichtlich tief gesetzten Testquellen. Die 1.201 Positionen der importierten USA-Route liegen zwischen 40 und 214 Höheneinheiten.
- Ein zweiter Lauf verwendete alle 1.201 Positionen dieser Route, Startwert 1988 und acht vorgegebene Kontakte ab Schritt 40 im Abstand von 160 Schritten. Die Originalroutinen für die Dreiecke und Rauchspuren liefen für jedes aktive Trümmerteil mit. Alle acht Impulse und die Positionen aller 126 neu erzeugten Teile stimmten überein. Der Zufallszustand war nach jedem Schritt gleich. Der Godot-Test erreicht mit und ohne sichtbare Rauchspur denselben Endwert 1093809726.

Die Route wurde isoliert durchlaufen. Die anderen beiden beweglichen Quellen, die Reihenfolge sämtlicher Kontakte im Rennfeld und der tatsächliche Zeitpunkt einer Durchfahrt durch den Wirbel sind in diesem Vergleich offen. Die Minikarte bleibt unverändert. Die lokalen Originaldateien und Messreihen liegen außerhalb von Git.
