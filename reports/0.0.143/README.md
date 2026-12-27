# 0.0.143 · Gewitter in Kanada

## Im Spiel

In den Abschnitten 46 bis 119 zieht Regen auf. Das Bild wird dunkler. Ein Blitz hellt die Einzelansicht kurz stark auf. Die Anzeigen und die Minikarte bleiben lesbar. Wer das Aufhellen abschalten möchte, startet die lokale Godot-Fassung mit

```sh
godot --path build/Klassik-Godot -- --ohne-blitzlicht
```

Der Blitz selbst bleibt sichtbar. Ein Treffer löst weiterhin einen Salto aus. Die Option „Rauch“ steuert auch die vier dunklen Wolken am Einschlag.

## Abgleich mit den lokalen Windows-Dateien

- Bei `0x434520` liest die Windows-Fassung den bestätigten Abschnitt aus dem Fahrzeugzustand bei `+0x364`. Bei geteilten Hinterrädern gilt der letzte bestätigte Wert. Ein negativer Abschnitt bezeichnet einen Nebenweg. Die frühere Suche nach dem nächsten Punkt konnte dort den Hauptweg auswählen.
- Bei `0x43507c` entscheidet eine Zufallszahl mit 14 Nachkommabits über den Einschlag. Der ganzzahlige Anteil des 200-fachen Werts muss null sein. Als Ziel kommt der aktuelle Abschnitt oder einer der nächsten drei infrage. Die Liste im Godot-Projekt beginnt mit Abschnitt 1. Die Höhe kommt direkt aus dem zugehörigen Eintrag in `Canada.plc`. Das vermeidet einen Wechsel auf die darunterliegende Fahrbahn an Kreuzungen.
- Bei `0x4302c9` entstehen acht Funken. Sie fliegen 15 Schritte lang. Erst nach der Bewegung bremst `0x42e935` die seitliche Geschwindigkeit auf 993/1024 ab. Bei `0x4303c3` entstehen vier aufsteigende Rauchwolken, die in 50 Schritten von der Anfangsbreite 100 um jeweils vier Karteneinheiten wachsen.
- Die Farbmischung bei `0x434961`, `0x434be5` und `0x43056e` wird in Godot unterhalb der Anzeigen angenähert. Der Weißanteil beträgt nacheinander 40, 80, 40 und 0 Prozent. Danach folgen zwei dunkle Schritte. In den getrennten Ansichten des lokalen Duells gibt es diese flächige Aufhellung nicht.

## Prüfungen

Für jeden Abschnitt `i` von 46 bis 119 und jeden Vorlauf `a` von 0 bis 3 wurden beide Streckenrichtungen geprüft. Die beiden vorgegebenen 14-Bit-Werte waren `(113*i+5961*a) mod 16384` und `(7979*i+9629*a) mod 16384`. Die Gegenrechnung liest den PLC-Datensatz für Abschnitt `i+a` über die Abschnittstabelle des Importers. Bei der Spiegelstrecke wird das Vorzeichen der X-Koordinate umgekehrt. Je horizontaler Koordinate wird zum Kartenwert 25600 addiert, der Zufallsversatz von −100 bis unter 100 eingerechnet, in Festkomma mit Faktor 1024 abgeschnitten und vor Abzug der 25600 auf ganze Einheiten zurückgerechnet. Eine Einheit entspricht horizontal 0,045 m und vertikal 0,021 m.

Der größte Abstand der 592 Godot-Punkte zur nachgerechneten Formel lag bei 0,0144 mm oder weniger. Das prüft die Ortsberechnung bei vorgegebenen Zufallswerten. Es ist keine Aufzeichnung von 592 Einschlägen in einem Windows-Rennen.

- Godot 4.8 prüfte Regen, Schnee, Spritzwasser, Nebel, Gewittergrenzen, Funken, Rauch, Trefferflächen, Sprünge, Salto, Fahrzeugkontakte, Streckenereignisse, Zielkameras, Minikarten, Ton, Reifen, Kamera, Streckenhinweise und die importierten Szenen.
- Für die Bildprüfung wurde bei stehendem Bus ein Blitz fünf Meter voraus ausgelöst. Am Bildpunkt (365, 325) stieg der Rotwert bei maximaler Helligkeit von 38 auf 213. Mit `--ohne-blitzlicht` blieb er bei 38. Der geprüfte Punkt der Zeitanzeige blieb in beiden Durchläufen gleich.
- Im lokalen Duell stimmte der Einschlag in beiden Ansichten überein. In zwei Prozessen über 127.0.0.1 sahen Gastgeber und Gast den Blitz mit anschließendem Salto. Auf Island zeigten beide den Salto am Geysir und die Explosion an der Vulkankugel. Der Sprungtest deckt beide aufsteigenden Kugeln, eine freie Flugbahn sowie die Spiegelstrecke ab.
- Alle 89 Python-Tests bestanden. Das lokale Archiv enthält 925 geprüfte Dateien. Spieldaten und Prüfbilder bleiben außerhalb von Git.

## Grenzen

Godot nutzt eine eigene Zufallsfolge und simuliert jeweils einen aktiven Blitz. Die Ausrichtung und die Partikel werden aus dem Einschlagort abgeleitet, damit beide Ansichten denselben Effekt sehen. Zeitpunkt, Partikelfarben und die Mischung der ursprünglichen 8-Bit-Palette sind daher nur angenähert. Der Netzwerktest lief auf einem Rechner.
