# 0.0.293 · Autobahnland im Bergregen

![A 38 vor der Abfahrt zum Rasthof](../../game/classic/germany/preview.png)

In der freien Fahrt wählst du Deutschland mit **8**. Die Strecke misst jetzt 5.541 m. Für eine vorhandene Classic-Installation muss die Streckenszene mit dem [Classic-Import](../../game/classic/README.md) neu erzeugt werden.

## Von der Autobahn zur Burg

Stolberg hat schlichtere Fassaden, feinere Fensterrahmen und kleinere Emailleschilder. Für die Ortstafel, Wegweiser, Baustellenwarnung und Kurventafeln dienten die [Gefahrzeichen](https://www.gesetze-im-internet.de/stvo_2013/anlage_1.html), [Richtzeichen](https://www.gesetze-im-internet.de/stvo_2013/anlage_3.html) und [Verkehrseinrichtungen](https://www.gesetze-im-internet.de/stvo_2013/anlage_4.html) der StVO als Gestaltungsvorlage. Die Größen sind auf die Spielkamera abgestimmt. Die Schrift stammt aus Godot. Die Texturen für Gelände und Gebäude werden beim Import erzeugt. Die fiktive Landschaft verwendet keine Satellitenaufnahmen oder fremden Gebäudemodelle.

22 Stellflächen schließen direkt an die Straße an. An der Raststätte sind beide Gassen offen. Neun isolierte Stellplätze entfallen. Die Ausfahrten zu den Stellflächen sind Kulisse. Die Rennstrecke hat weiterhin sechs Abkürzungen.

Auf der Talseite der Salzbrücke fahren drei Segelboote in der neuen Bucht und auf dem See. Fünf Gruppen mit zusammen 2.570 Sonnenblumen ersetzen die flachen Feldkulissen. Am Wasserfall führt ein Bach aus der Felsquelle durch einen Durchlass unter der Straße in die Schlucht.

## Bergstrecke

Auf dem Anstieg und der Abfahrt setzt höhenabhängig Regen ein. Am Burghof klart es auf. Der Straßen-Shader zeichnet die Pfützen und den ausgespülten Schlamm direkt auf dem Asphalt. Die Haftung bleibt an die bisherigen Fahrbahnbeläge gebunden.

Der höchste Punkt des Höhenprofils liegt jetzt bei 116 statt 166 m. Das maximale Gefälle vor dem Talsprung sank von 44,4 auf 21,6 Prozent. Ältere Geister enthalten die alten absoluten Höhen. Die neue Runde verwendet deshalb einen eigenen Rekordschlüssel und die Datei `HARZTAL.VQG`. Die bisherigen Daten bleiben erhalten.

## Prüfergebnisse

- Die Fahrwerkssimulation prüfte elf Karosserien mit 120, 160, 200 und 245 km/h auf der normalen und der gespiegelten Abfahrt. Der maximale Hub sank von 12,1 auf 1,7 cm und blieb unter der Kontakttoleranz von 2,1 cm. Alle 176 Sprungtests bestanden.
- 19.075 Straßenproben sowie die Freiraumtests für 51 abgestellte Fahrzeuge, Zufahrten und 15.416 Pflanzen ergaben keine Überschneidungen. Die Prüfung aller Abzweige umfasste 22.959 Sichtproben, 66.700 Bodenproben, 24.812 Bandenproben und 144 frontale Anfahrten. Das sind Stichproben.
- Der Test für Bahn und See prüfte die ICE-Trasse, den Umlauf der Segelboote und ihre Position nach einem Neustart. Die Sichtprüfung in Godot 4.8 umfasste Tag und gespiegelte Nacht, unter anderem an Ortseingang, Salzbrücke, Wasserfall, Waldkehren, Werksparkplatz und Sonnenblumenfeldern.
- Spielmodi, Verkehr, Hindernisse, Fahrzeugreaktionen, Godot-Gesamttest, F5-Direktstart und 93 Python-Tests bestanden.
