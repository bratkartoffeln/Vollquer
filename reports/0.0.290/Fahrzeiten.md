# Bratwurst Blitz 0.0.290 – Fahrzeiten und Ideallinie

Alle 88 Kombinationen erreichten das Ziel auf der angeforderten Hauptroute schneller. Im Mittel entfielen 9,44 Sekunden pro Runde. Auch die 88 Zusatzläufe mit Abkürzungswunsch endeten ohne Rücksetzung.

## Vergleich der jeweils 88 Hauptrunden

| Messung | Vorher | Optimiert |
|---|---:|---:|
| Einsteiger · Mittel in s | 139,86 | 132,80 |
| Amateur · Mittel in s | 126,37 | 116,76 |
| Profi · Mittel in s | 116,24 | 105,11 |
| Spiegel · Mittel in s | 114,24 | 104,28 |
| Alle · Mittel in s | 124,18 | 114,74 |
| Bremsbefehl je Runde in s | 18,44 | 13,81 |
| Unter 65 km/h nach 112,5 m je Runde in s | 3,74 | 0,37 |
| Rücksetzungen gesamt | 28 | 0 |
| Erfasste Rampenstarts, je Rampe und Runde höchstens einer | 467 | 503 |
| Gemeldete Leitplankenkontakte | 16443 | 13351 |
| Davon mit gerundetem Annäherungswert über 15 | 2363 | 563 |

Die Leitplankenzählung enthält Mehrfachkontakte. Beim Vergleich wurde der Annäherungswert (`closing`) im Entwicklungsprotokoll vor der Prüfung gerundet. Der wiederholbare Fahrtest unten verwendet den ungerundeten Wert.

Die Messung verwendet die Fahrphysik der Computergegner mit 72 Schritten pro Sekunde, einem allein fahrenden Auto und abgeschalteten beweglichen Hindernissen. Die Zugbrücke ist unten. Auf einigen Rampen behalten lange Fahrzeuge Bodenkontakt. Je eine Runde pro Fahrzeug, Klasse und Ausrichtung. „Spiegel“ bezeichnet die vierte Klasse. Unabhängig davon wurde die Strecke in beiden Ausrichtungen gemessen.

Die KI folgt ihren Streckentoren. Die berechnete Ideallinie ist eine Anzeige. Eine zusätzliche Prüfung der Spieleranzeige ergab 528 gültige Profile für Hauptstrecke und fünf Nebenstrecken in allen 88 Kombinationen. Der kleinste angezeigte Zielwert auf der Hauptstrecke war 80,36 km/h.

## Beobachtete Abschnitte

Die Tabelle zeigt Mittelwerte aus sechs Stichproben pro Sekunde. Die Zuordnung zu den Abschnitten nach Rundenfortschritt ist näherungsweise. Der Bremsanteil gibt an, bei wie vielen Stichproben ein Bremsbefehl anlag.

| Abschnitt | Planposition | km/h vorher | km/h optimiert | Bremsanteil vorher | Bremsanteil optimiert |
|---|---:|---:|---:|---:|---:|
| Baustellenausfahrt | 490–565 | 159,1 | 165,0 | 42,4 % | 32,9 % |
| Ortsdurchfahrt | 850–1240 | 141,8 | 147,7 | 16,3 % | 12,3 % |
| Rummel bis Festzelt | 1610–1952 | 146,4 | 161,0 | 16,5 % | 14,8 % |
| Waldkehren | 3592–4024 | 127,7 | 136,8 | 36,4 % | 24,0 % |
| Burg | 4176–4410 | 123,0 | 130,3 | 39,3 % | 26,0 % |
| Sägewerk | 5160–5440 | 132,7 | 152,3 | 10,6 % | 5,7 % |
| Rückfahrt | 5944–6136 | 121,9 | 142,2 | 40,4 % | 34,9 % |

## Rundenzeiten in Sekunden

Die Hauptmessung setzt die Abkürzungswahrscheinlichkeit auf null. Die beiden rechten Spalten stellen die Zusatzläufe mit maximaler Wahrscheinlichkeit für die drei KI-Abzweige dar. Die tatsächliche Reifenposition entscheidet an den Gabelungen weiter über den Fahrweg. Die Zusatzläufe bedeuten daher keine garantierte Fahrt durch jede einzelne Abkürzung.

| Klasse | ID und Fahrzeugvorlage | Normal vorher | Normal optimiert | Gespiegelt vorher | Gespiegelt optimiert | Abkürzungswunsch normal | Abkürzungswunsch gespiegelt |
|---|---|---:|---:|---:|---:|---:|---:|
| Einsteiger | 0 Coop | 145,53 | 142,03 | 148,40 | 142,01 | 136,83 | 138,61 |
| Einsteiger | 1 Banana | 141,69 | 132,26 | 136,85 | 132,50 | 131,76 | 131,35 |
| Einsteiger | 2 Evac | 141,28 | 137,62 | 141,94 | 137,40 | 132,75 | 133,96 |
| Einsteiger | 3 Enforcer | 139,75 | 131,33 | 135,11 | 131,42 | 126,78 | 130,69 |
| Einsteiger | 4 Redneck | 137,01 | 134,17 | 137,22 | 134,17 | 130,62 | 133,42 |
| Einsteiger | 5 SchoolBus | 136,06 | 126,47 | 134,62 | 125,29 | 129,58 | 131,31 |
| Einsteiger | 6 Monster | 131,87 | 126,58 | 132,04 | 126,42 | 128,22 | 126,56 |
| Einsteiger | 7 Bug | 145,51 | 138,51 | 147,31 | 138,50 | 134,89 | 134,72 |
| Einsteiger | 8 Smoke | 149,81 | 142,04 | 149,22 | 143,36 | 147,61 | 139,65 |
| Einsteiger | 9 Vegas | 144,32 | 131,33 | 141,65 | 131,24 | 126,24 | 130,82 |
| Einsteiger | 10 Ignition | 130,74 | 118,57 | 129,08 | 118,32 | 114,78 | 116,99 |
| Amateur | 0 Coop | 136,26 | 121,54 | 137,68 | 121,83 | 117,99 | 120,65 |
| Amateur | 1 Banana | 131,25 | 114,37 | 126,15 | 114,19 | 113,31 | 113,22 |
| Amateur | 2 Evac | 126,11 | 119,10 | 124,64 | 118,49 | 115,24 | 115,65 |
| Amateur | 3 Enforcer | 128,82 | 115,76 | 124,39 | 116,04 | 114,44 | 114,58 |
| Amateur | 4 Redneck | 125,57 | 117,00 | 133,21 | 116,74 | 115,85 | 116,36 |
| Amateur | 5 SchoolBus | 116,28 | 112,86 | 116,97 | 112,75 | 113,42 | 112,35 |
| Amateur | 6 Monster | 116,44 | 116,07 | 116,86 | 116,65 | 114,12 | 115,29 |
| Amateur | 7 Bug | 137,17 | 120,61 | 129,61 | 120,18 | 118,83 | 119,24 |
| Amateur | 8 Smoke | 126,22 | 118,83 | 125,12 | 119,10 | 120,03 | 120,08 |
| Amateur | 9 Vegas | 122,93 | 117,50 | 124,42 | 117,68 | 116,14 | 112,10 |
| Amateur | 10 Ignition | 122,99 | 110,24 | 131,07 | 111,22 | 110,36 | 109,00 |
| Profi | 0 Coop | 117,40 | 105,94 | 118,36 | 106,19 | 107,61 | 106,44 |
| Profi | 1 Banana | 113,65 | 103,10 | 114,21 | 103,47 | 103,14 | 105,49 |
| Profi | 2 Evac | 115,76 | 112,47 | 115,36 | 106,33 | 111,49 | 112,82 |
| Profi | 3 Enforcer | 111,99 | 103,08 | 125,00 | 102,75 | 105,42 | 104,75 |
| Profi | 4 Redneck | 114,72 | 104,26 | 120,44 | 103,74 | 103,24 | 104,68 |
| Profi | 5 SchoolBus | 108,82 | 104,36 | 111,17 | 104,87 | 105,01 | 104,43 |
| Profi | 6 Monster | 109,56 | 106,42 | 107,11 | 105,32 | 105,14 | 105,24 |
| Profi | 7 Bug | 125,60 | 106,14 | 120,97 | 106,19 | 107,60 | 106,18 |
| Profi | 8 Smoke | 115,96 | 109,14 | 112,12 | 107,97 | 107,92 | 109,97 |
| Profi | 9 Vegas | 119,89 | 101,28 | 123,72 | 101,81 | 100,79 | 100,99 |
| Profi | 10 Ignition | 118,08 | 102,64 | 117,47 | 105,04 | 105,32 | 102,58 |
| Spiegel | 0 Coop | 121,62 | 102,47 | 119,04 | 102,15 | 102,31 | 102,90 |
| Spiegel | 1 Banana | 118,29 | 103,06 | 112,93 | 105,32 | 102,31 | 104,15 |
| Spiegel | 2 Evac | 110,14 | 108,06 | 118,75 | 107,00 | 108,37 | 104,50 |
| Spiegel | 3 Enforcer | 120,87 | 103,33 | 118,39 | 102,78 | 105,10 | 102,67 |
| Spiegel | 4 Redneck | 105,96 | 102,42 | 118,72 | 101,65 | 101,75 | 102,17 |
| Spiegel | 5 SchoolBus | 107,33 | 103,28 | 105,85 | 104,11 | 101,71 | 103,43 |
| Spiegel | 6 Monster | 108,43 | 105,01 | 113,53 | 105,25 | 105,58 | 103,15 |
| Spiegel | 7 Bug | 112,36 | 104,96 | 112,90 | 109,85 | 107,53 | 105,51 |
| Spiegel | 8 Smoke | 115,85 | 108,10 | 109,03 | 107,43 | 108,92 | 108,75 |
| Spiegel | 9 Vegas | 111,21 | 99,72 | 112,11 | 100,82 | 99,49 | 102,18 |
| Spiegel | 10 Ignition | 126,32 | 104,25 | 113,57 | 103,14 | 103,60 | 102,93 |

## Messung wiederholen

Im konvertierten Klassik-Projekt mit neu erzeugter Deutschlandstrecke ausführen. Für eine einzelne Klasse kann `--class=2` hinter dem Argumenttrenner ergänzt werden.

```sh
godot4.8 --headless --script tests/germany_speed.gd
godot4.8 --headless --script tests/germany_speed.gd -- --shortcuts
```

Die Ausgabe hinter „Tempo“ enthält nacheinander Klasse, Fahrzeug-ID, Spiegelung, Rundenzeit in Sekunden, Schritte mit Bremsbefehl, Schritte unter 65 km/h nach der Startphase, stärkere Wandkontakte, Rücksetzungen, Sprungmaske und Nebenstreckenmaske. Die abschnittsweise Stichprobe und die separate Prüfung der Spieleranzeige sind ergänzende Entwicklungsmessungen.
