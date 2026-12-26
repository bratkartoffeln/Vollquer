# 0.0.35 · Wasserunfälle

## Vergleich mit der Windows-Fassung

Für die Messungen lief die deutsche Windows-Fassung aus dem bereitgestellten Archiv in einer eigenen Wine-Testkopie. Nur die Startmarkierungen in den PLC-Dateien der Messkopie wurden vor die Rampen verschoben.

Zwei kurze Anfahrten des Schulbusses in Kanada endeten am Fels neben dem Wasserfall. Die Kontaktkennung war 110 und die Windows-Fassung setzte das Explosionsflag. Beim zweiten Sprung in der Karibik streifte Monster die Fahrbahnkante und traf mit rund 98 km/h auf die Fläche 131. Dort setzte das Spiel das Wasserflag. Die Aufnahme zeigt eine weiße Fontäne, die vor der Rückkehr verschwindet. Nach rund 2,2 Sekunden erscheint der Wagen wieder über der Straße.

| Monster an der zweiten Rampe | Windows in Godot-Koordinaten | Godot |
| --- | --- | --- |
| Wasserkontakt | −229,5064 / −36,9966 / 75,9366 | −229,4868 / −36,9480 / 75,9656 |
| Zielmitte über der Fahrbahn | −242,820 / −30,891 / 59,760 | −242,820 / −30,891 / 59,760 |
| Freigabe über der Fahrbahn | −243,720 / −30,891 / 59,760 | −243,720 / −30,891 / 59,760 |

Der [Wassertest](../../game/tests/water.gd) beginnt nach dem Leitplankenkontakt, etwa 0,06 Sekunden vor dem gemessenen Wasserkontakt. Die Abweichung von rund 6 cm gilt für diesen kurzen Flugabschnitt. Die gespiegelten Sollwerte sind rechnerisch abgeleitet. Die zweite Fahrt im selben Test prüft einen Gegner.

## Welche Daten das Spiel übernimmt

- Die Abfrage ab `0x423c65` in Blei_win.exe wählt für die Wasserfläche 131 auf der oberen Ebene Ereignis 7. Der Spieler und die Gegner unterscheiden jetzt beim Auftreffen im Flug zwischen Wasser und Felsen. Beide Ereignisse verwenden die Rückkehr aus [0.0.34](../0.0.34/README.md).
- Aus der Tabelle bei `0x497ee0` liest der [Grafikimport](../../tools/import_overlay.py) elf Ausschnitte aus `GENERAL/LIGHT.TEX`. Sie liegen in der editierbaren Fassung unter `assets/splash.png`. Der Index null ist durchsichtig. Die Werte 46 bis 63 bestimmen die Stärke der weißen Gischt.
- Ab `0x4309c1` legt die Windows-Fassung zwölf Flächen mit paarweise umgekehrter Reihenfolge der Ecken an. [Godot](../../game/tracks/splash.gd) zeichnet vier stehende und zwei liegende Flächen beidseitig. Alle Fahrzeuge teilen ein Mesh. Die Bildfolge wechselt alle drei Ereignisschritte und endet nach 31 Schritten, rund 0,86 Sekunden. Beide Ansichten eines Duells verwenden denselben Zeitstand.
- Der Aufruf bei `0x4314e2` verwendet Kollisionsklang 5. Der [Import](../../tools/local_game.py) übernimmt die 33.729 vorzeichenlosen 8-Bit-Abtastwerte aus `GENERAL/SOUND/COLL/05_wadea.pat` mit 22.050 Hz. Die Geräusche naher Gegner haben eine eigene räumliche Tonquelle.
- Die Straßenprobe ab `0x427f33` berechnet die Schnittpunkte der Dreieckskanten in ganzzahligen Karteneinheiten. An der gemeinsamen Diagonale in der Karibik verfehlt die erste Probe beide Dreiecke. Der zweite Versuch bei `0x435c73` zieht 20 Einheiten von X ab. Die [Platzierung](../../game/tracks/level.gd) prüft nun zuerst diese Kanten im Zielabschnitt und behält die Prüfung auf freien Platz bei. Die Kamera folgt bis zur Freigabe der Abschnittsmitte.

## Prüfung und offene Unterschiede

57 Python-Tests bestanden. Godot 4.8 prüfte unter anderem die normale und gespiegelte Wasserlandung, gleichzeitige Unfälle, Rückkehr, 88 Gegneranfahrten, Fahrzeugsprünge, beide Brückenebenen, Kontakte, Hindernisse, Rennen und das lokale Duell. Die zusätzliche Prüfung mit den Schulbusmaßen fand für alle 1.519 Ausgangsabschnitte der sieben normalen Strecken Platz gegenüber den Banden.

Die Bildprüfung unter OpenGL zeigte die Gischt in der Karibik sowie die Minikarte und beide Unfallarten in den Duellansichten. Im Duell löst der Test die Ereignisse gezielt aus. Die Tonprüfung verglich die PCM-Daten und kontrollierte die in Godot zugewiesenen Audiostreams. Gischthöhe, Helligkeit und räumliche Lautstärke sind angenähert. Die Wasseroberfläche selbst ist noch zu kantig und zu hell. Unter der Fläche 78 liegt an der gemessenen Stelle eine weitere Fläche mit der Kennung 79 und einer blauen Textur. Der bisherige Shader färbt die obere Schicht deckend ein.

Die beiden lokalen Projekte und das ZIP stimmen in allen 16 geänderten Projektdateien sowie bei Bildfolge, Klang und Rückkehrkurve überein. Originaldateien, Mitschnitte und konvertierte Projekte bleiben lokal.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/water.gd
godot --headless --path build/Klassik-Godot-035 --fixed-fps 15 --script tests/recovery.gd
godot --path build/Klassik-Godot-035
```
