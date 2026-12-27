# 0.0.117 · Lenkung und Bremsweg

## Lenkeinschlag in Kanada

Die deutsche Windows-Fassung liest bei `0x40e615` den Lenkwinkel aus dem Fahrzeugkörper. Nach der Bewegung schreibt die Eingaberoutine bei `0x444e66` den geglätteten Winkel an dieselbe Stelle. Er gilt für die nächsten beiden Bewegungsschritte. Die lokale Aufzeichnung des Monstertrucks bestätigt die Reihenfolge. Beim ersten gespeicherten Lenkwinkel von 0,0375 rad steht die Karosserie noch gerade. Zwei Schritte später dreht sie mit 0,30034 rad/s und der nächste Winkel beträgt 0,07125 rad.

Bisher blieb der neue Winkel einen zusätzlichen Eingabetakt im Zwischenspeicher. Die [Lenkung](../../game/tracks/handling.gd) übernimmt ihn jetzt bei der Eingabeabfrage mit 36 Hz. Fällt der Wechsel in einen laufenden [Physikschritt](../../game/drive/kiesel.gd), werden die beiden Abschnitte mit dem jeweils gültigen Lenkwinkel und der zugehörigen Motorkraft berechnet. Die sichtbaren Vorderräder behalten ihre eigene Glättung.

Der [Fahrtest](../../game/tests/driving.gd) beginnt mit Position, Geschwindigkeit, Neigung und Motorwert des Monstertrucks aus der Windows-Aufzeichnung. Der Wagen fährt eine Viertelsekunde mit Gas und Rechtslenkung. Vor dem ersten Bremseingriff wurden drei zeitgleiche Messpunkte verglichen. Die Werte zeigen jeweils die größte horizontale Abweichung.

| Physiktakt | 0.0.116 | 0.0.117 |
| --- | ---: | ---: |
| 72 Hz | 11,28 cm | 0,007 cm |
| 120 Hz | 20,82 cm | 3,67 cm |

Die Spielversion bleibt bei 120 Hz. Die Werte für diese kurze Lenkbewegung lassen sich nicht auf ganze Runden übertragen.

Im längeren [Kurvenversuch](../0.0.29/README.md) streifte der Monstertruck in 0.0.116 die Bande. Jetzt blieb er ohne Kontakt. Nach 1,2 Sekunden zeigte er 171 km/h bei 92,3° Richtungsänderung. Die Referenz lag bei 166 km/h und 93,7°. Der Schulbus erreichte 168 km/h bei 68,3° gegenüber 168 km/h bei 70,0°. Bei den individuell gewählten Einlenkpunkten passierten alle elf Fahrzeuge die Kurve ohne Bandenkontakt. Für den absichtlichen Streifkontakt mit Banana beginnt der Test jetzt bei 49 m. Die ebenfalls geprüfte Fahrt ab 47 m bleibt frei. Evac und Vegas streifen ab 47 m die Bande.

## Bremsen in der Kurve

Bei blockierten Rädern nimmt das Tempo entlang der Rutschrichtung ab. Die Wegberechnung berücksichtigt jetzt auch dabei den Unterschied zwischen der Schrittweite der Windows-Fassung und der kürzeren Schrittweite von Jolt. Für die Drehbewegung beim Bremsen wird derselbe Zeitunterschied ausgeglichen.

Im [Bremsversuch](../../game/tests/braking.gd) entsprechen 40 Godot-Schritte genau 24 Windows-Schritten. Nach dieser Drittelsekunde sank der horizontale Positionsfehler beim Schulbus von 5,54 cm und beim Monstertruck von 4,67 cm auf jeweils rund 0,1 mm. Die Richtung wich um 0,12° beziehungsweise 0,57° ab.

Mit weiter gehaltener Bremse schaltet die Automatik des Busses einen Godot-Schritt früher in den Rückwärtsgang, die des Monsters zwei Schritte später. Am Ende des Manövers lag der Bus 40 cm und der Monstertruck 21 cm vom Messpunkt entfernt. Beim Monstertruck lag der Abstand vorher bei 20 cm.

## Schanzen und weitere Prüfungen

Bei drei der sechs [Schulbusanfahrten](../../game/tests/approach.gd) enthält die Windows-Aufzeichnung unmittelbar den Landepunkt. Dafür wird jetzt der gespeicherte Bodenkontakt verglichen. Die frei bewegliche Karosserie war beim Auslesen bereits einen Jolt-Schritt weiter. Mit derselben Messmethode sank die größte Abweichung der sechs Fahrten von 31,6 cm auf 21,4 cm. Bei der knappen Landung kommt die Windows-Messung erst einen Schritt nach Kontakt. Hier bleibt der erste Positionswert nach der Landung die Vergleichsgröße. Alle sechs Fahrten endeten wie in der Referenz.

Godot 4.8 prüfte außerdem Kuppen, Sprünge, Leitplanken, Reifen, Motoren, Schaltung, Nitro, Gegnerbewegung, Fahrzeugkontakte, Hindernisse und Minikarten. Alle 89 Python-Tests bestanden. Das lokale Archiv enthält 914 geprüfte Einträge. Alle sieben Minikarten stimmen mit den importierten Streckengrafiken überein. Originaldaten, Messaufzeichnungen und Testprojekt bleiben lokal.
