# 0.0.182 · Getriebe pro Fahrzeug

In der [Fahrzeugszene](../../game/classic/README.md) aktiviert **Use Vehicle Gears** die eigenen Vorwärtsgänge für Zugkraft und Automatik. Damit lassen sich etwa die beiden Kurven des Schulbusses auch im Rennen gegen fünf Gegner abstimmen. Die KI übernimmt dieselbe Einstellung. Die Schaltverzögerung ist separat einstellbar.

## Vergleich mit der lokalen Windows-Fassung

- Die Routine bei `0x411c70` erzeugte in Unicorn für elf Modelle je drei Kennlinien und für den gemeinsamen Motor zwei Vorwärtskennlinien. Alle 35 × 200 ganzzahligen Werte von 0 bis 199 km/h stimmten mit Godot überein. Das x87-Steuerwort wurde mit `0x027f` und `0x037f` geprüft. Der Emulator startet hier mit 0 und lieferte damit beim Coop im zweiten Gang bei 165 km/h einen abweichenden Wert (−23 gegenüber −22).
- Die Automatik bei `0x444eb0` vergleicht das erste Kurvenpaar ohne Klassenfaktor. Die Vorgabe von 30 bei `0x41948b` führt beim 31. durchgehenden Wunsch zum Wechsel. Geprüft wurden Geschwindigkeiten von −220 bis 220 jeweils plus 0,25 km/h, [relative Bewegungswinkel der Hinterachse](../0.0.187/README.md) von 0, 3,14 und 5 Radiant, beide Vorwärtsgänge und Zählerstände 0, 29, 30 und 31. Gang und Zähler stimmten in allen 10.584 Fällen überein.
- Dieser Vergleich gilt für isolierte Routinen mit Standardeinstellungen. Er misst weder ganze Rennverläufe noch die Übereinstimmung der gesamten Fahrphysik.

## Regressionstests

[Der Godot-Test](../../game/tests/turbo.gd) lädt einen vorübergehend geänderten Schulbus über die Fahrzeugliste. Im Sechserfeld prüft er unter anderem Zugkraft, Drehzahl und Gangwechsel beim dritten Wunsch für Spieler und KI. Beim Wechsel nutzt die KI den neuen Gang bereits im aktuellen Schritt, der Spieler im nächsten. Zusätzlich prüft der Test Handschaltung, ein unverändertes Nachbarmodell und zwei Spieler.

Godot 4.8 lief mit `--headless --fixed-fps 15` im lokalen Klassik-Projekt. Die Tests turbo, rival_motion, rival_inputs, grip, driving, motors, native und minimap meldeten jeweils null Fehler. Alle 91 Python-Tests bestanden. Originaldaten und die lokalen Vergleichstabellen bleiben außerhalb von Git.
