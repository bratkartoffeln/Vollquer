# 0.0.18 · Bodenkontakt an Kuppen

## Reproduktion in Kanada

In Version 0.0.17 verlor der Schulbus nach rund 128 Metern bei Vollgas den Kontakt zur Straße. Die Steigung hatte ihm eine vertikale Geschwindigkeit von rund 12,6 m/s gegeben. Die Radstrahlen erreichten die Straße hinter der Kuppe nicht mehr. Dadurch fiel die Lenkung aus und der Wagen flog an der Kurve vorbei. Nach 183 Physikschritten ohne ausreichenden Radkontakt löste die Absturzerkennung die Explosion aus. Fallen waren abgeschaltet. Mit denselben Steuereingaben des Testfahrers trat der Fehler bei allen elf Wagen auf.

## Änderung

[Die Klassik-Radführung](../../game/drive/kiesel.gd) ermittelt die mittlere Fahrbahnhöhe und Flächennormale unter den Rädern. Bei bestehendem Bodenkontakt steigt die Reichweite der Abtastung mit dem Tempo. Mindestens zwei Räder müssen eine ausreichend flache Fahrbahnfläche finden. Höhe und Neigung des Aufbaus folgen dem Untergrund, die horizontale Geschwindigkeit und das Einlenken bleiben separat berechnet. Die Radfedern bewegen weiterhin die Räder. Für die Bewegung der Karosserie ersetzt die neue Regelung die einzelnen Federkräfte. Die Reichweite und die Reaktionsgeschwindigkeit sind in Godot abgestimmt.

Die Fahrphysik verwendet die importierten Flächen unter dem Wagen. Sie lenkt nicht entlang der Ideallinie. Die vorgesehenen Rampen, die Fallprüfung und die Kollisionen mit Hindernissen bleiben aktiv. Bei einer Explosion zeigt die Anzeige die Ursache bis zum Wiedereinstieg an.

## Prüfung

Der [automatisierte Fahrtest](../../game/tests/crests.gd) fährt mit Vollgas und lenkt über die normale Eingabe. Nur der Testfahrer verwendet die Rennlinie. Die ersten 235 Meter werden mit allen elf Wagen geprüft, der Schulbus fährt außerdem eine ganze Runde sowie einen zusätzlichen Versuch mit Turbo über die erste Kuppe.

| Versuch | Ergebnis mit 0.0.18 |
| --- | --- |
| Erste Kuppe, elf Wagen | 0 Explosionen |
| Schulbus, erste Kuppe mit Turbo | 194 km/h, kein Abheben |
| Schulbus, Kanada ohne Fallen | 2.027 m in 45,93 s, 2 Sprünge mit Landung, 0 Explosionen |
| Einzelrennen mit fünf Gegnern und Fallen | 47,34 s, 2 Sprünge, 0 Explosionen |

Im kanadischen Test ohne Fallen fehlte außerhalb der Sprünge höchstens einen Physikschritt lang die Unterstützung durch zwei Räder. Der Test läuft mit 120 Physikschritten pro Sekunde. Eine zusätzliche Vollgasfahrt auf Island führte in einer engen Kurve bei rund 1.007 Metern über den offenen Rand. Mit Bremsen vor engen Kurven gelang die Fahrt ohne Absturz. Der Test prüft ausgewählte Fahrsituationen und garantiert keine unfallfreie Runde.

```sh
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/crests.gd
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/contacts.gd
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/hazards.gd
```
