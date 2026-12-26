# 0.0.56 · Explosionen, Polizeilicht und Nebel

## Wie die Windows-Fassung Transparenz erzeugt

Die untersuchten TEX-Effekte enthalten einen Index je Pixel. In der deutschen Windows-Fassung lädt die Routine bei `0x418fea` die 65.536 Einträge der SHD-Datei. Beim Auslesen der laufenden Testkopie in Kanada stimmten alle Bytes mit der Datei überein. Während der Fahrt wurden für BOOM, EXSMOKE, SMOKE, DARKSMOK und DIVSPR die Textur- und Tabellenadressen des Zeichenpfads verglichen. Auch beim Zugtreffer war die geladene SHD-Tabelle für BOOM und EXSMOKE aktiv.

Die Schleife ab `0x4559ab` liest den bisherigen Bildpunkt ins niedrige Byte und den Texturwert ins hohe Byte. Sie schreibt den gefundenen Palettenindex zurück ins Bild. Beim nächsten Teilchen dient dieser Index als Hintergrund.

```text
neuer_index = SHD[256 * maskenwert + bisheriger_index]
farbe = COL[neuer_index]
```

Der Maskenwert 0 erhält auf allen sieben Strecken den RGB-Wert. Bei einigen doppelten Paletteneinträgen kann sich der Index ändern. Bei BOOM hängen auf jeder Strecke nur 219, 220 und 221 von der Unterlage ab. Sie belegen 4.267 der 14.760 von Null verschiedenen Texel über alle 16 Bilder. Die übrigen 26 belegten Werte ergeben jeweils eine feste Farbe.

| Ausschnitt aus Kanada | Auf Dunkelgrau #313131 | Auf Weiß #FFFFFF |
| --- | --- | --- |
| Kern 213 | #FFE000 | #FFE000 |
| Rand 219 | #3B3228 | #CECECE |
| Rand 220 | #432718 | #AD9884 |
| Rand 221 | #512916 | #7E4E44 |
| Rotlicht 70 | #AB1702 | #C83029 |
| Blaulicht 77 | #2693CB | #32A1D9 |

Bei SMOKE und DARKSMOK reagieren alle acht von Null verschiedenen Werte auf den Hintergrund. Bei DIVSPR enthalten die beiden oberen Reihen jeweils vier Lichtmasken von 42 × 42 Pixeln. Die Routine bei `0x443b38` wählt das Bild mit den Bits 1 bis 3 des Turbozählers. Beobachtete Bilder und Seitenwechsel des Enforcer stimmen mit diesem Ablauf überein.

## Umsetzung und Grenzen

- Der [Import](../../tools/import_levels.py) speichert die SHD-Indizes zusätzlich zu den Farben in VQS2. VQS1 bleibt lesbar. Die [Zeichenroutine](../../game/tracks/trails.gd) sortiert Feuerbälle, glühende Splitter und Explosionsrauch von hinten nach vorn. Der [Shader](../../game/tracks/fire.gdshader) verarbeitet bis zu 200 sichtbare Ebenen und gibt den letzten Tabellenwert ohne weitere Alphamischung aus.
- Die erste Hintergrundfarbe kommt aus der RGB-Aufnahme der deckenden Szene und der Farbumrechnung der Strecke. Der Tiefentest für die Explosion bleibt deaktiviert. Zwischen anderen getrennt gezeichneten Effekten wie Sternen und Staub kann sich die Überlagerung weiterhin unterscheiden. Instrumentenglas, Lichtposition und Spritegrößen sind angenähert.
- [Nebel und Dampf](../../game/tracks/mist.gd) entstehen an 47 festen und 19 beweglichen Quellen. Die Positionen stammen aus PLC und den Bewegungsbahnen der Objekte. In Kanada gibt es sieben Quellen, in den USA drei, in Brasilien 25, in Österreich 17 und auf Island 14. Für die Karibik und Japan wurden keine dieser Quellen gefunden. Die Zufallsfolge wird lokal erzeugt.

## Lokaler Grafikatlas

```sh
python3 tools/graphic_atlas.py build/ignition/Original build/Grafikatlas-056
```

Öffne anschließend `build/Grafikatlas-056/index.html`. Die Ansicht enthält 23 TEX-Dateien, 26 PIC-Dateien, 18 LFT-Schriften und eine FNT-Schrift sowie 31 COL-, SHD-, PAN- und TAB-Dateien. Die Effekte lassen sich mit der SHD-Tabelle jeder Strecke oder als Rohwerte betrachten. In der Vergrößerung zeigt der Mauszeiger Maskenwert, Hintergrund und Ergebnis an. Für Menüeffekte dient die Streckentabelle als Vergleich. Die FNT-Vorschau nutzt Graustufen. Bei normalen Texturen dient Index 0 zur Freistellung in der Vorschau. Die tatsächliche Darstellung hängt vom Zeichenmodus ab. Videocontainer und menubkg.dat sind nicht aufgeschlüsselt. Der Atlas bleibt lokal.

## Prüfung

- 68 Python-Tests, zehn Godot-Testläufe im eigenständigen Projekt und sieben im Arbeitsprojekt bestanden. Vier zusätzliche OpenGL-Läufe prüften [Überlagerung](../../game/tests/layers.gd), [Nitro](../../game/tests/nitro.gd), Hindernisse und Wolken.
- Die erste Testmaske 213 ergibt Index 215. Bei Maske 220 darüber wurde auf jeder Strecke der Eintrag für 220 über 215 durch eine eindeutige Testfarbe am Bildschirm nachgewiesen. In Kanada ergibt dieser Eintrag Index 117. Im unveränderten Farbtest ergab die Ausgabe #A58106 statt #A5810C. Die Abweichung im Blaukanal lag bei den sieben Stichproben bei sechs von 255 Stufen.
- Für 621 aufgezeichnete Wolkenbahnen aus Österreich, Brasilien und Kanada wurden 43.803 Folgezustände ab dem jeweils ersten Messpunkt in Python nachgerechnet. Position, Bewegung, Breite und Bildzähler stimmten überein. Der [Godot-Test](../../game/tests/mist.gd) prüft vier dieser Verläufe an ihrem letzten Schritt sowie die Quellen in beiden Fahrtrichtungen.
- Die ZIP-Prüfung verglich 19 geänderte Godot-Dateien, die sieben Tabellenressourcen und die Fahrzeuggeräusche mit dem lokalen Projekt. Originaldaten, Testbilder und Projektpakete sind vom Git-Commit ausgeschlossen.
