# 0.0.72 · Schalten an der Startampel

Mit der Handschaltung lassen sich R, LO und HI bereits vor Grün einlegen. Die Bremse hält den Wagen auch in R an. Mit Automatik und gehaltener Bremse kann man rückwärts starten. Beim Loslassen rollt das Auto in R aus. Mehr als halbes Gas legt LO ein. Bei aktiviertem Dauergas reicht dafür das Loslassen der Bremse.

## Vergleich mit der Windows-Fassung

Die Messungen stammen aus einer separaten Kopie der hochgeladenen deutschen Fassung. Im Zeitfahren mit dem Schulbus in Klasse 2 wählte die Automatik bereits vor dem Start R. Beim Ausrollen blieb R eingelegt. In einem weiteren Versuch ließ sich der Rückwärtsgang von Hand bei noch 46,7 m/s Vorwärtstempo einlegen. Der Wagen behielt dabei seine Bewegungsrichtung zunächst bei.

| Schulbus in Kanada | Windows | Godot |
| --- | ---: | ---: |
| 1,27 s nach dem Rückwärtsstart | −21,70 m/s | −21,47 m/s |
| Nach weiteren 0,70 s ohne Pedal | −15,51 m/s | −15,24 m/s |

Die Messzeitpunkte sind gerundet. Die Abweichungen liegen hier unter 1 km/h. Diese Stichprobe belegt keine vollständige Übereinstimmung für andere Fahrzeuge oder Untergründe.

Die Eingabe bei `0x441b0d` ergänzt Dauergas bei gelöster Bremse. Echte gleichzeitige Eingaben bleiben getrennt. Der Antrieb bei `0x44213c` verwendet in R je nach Schaltung Gas oder Bremse. Die Automatik prüft bei `0x44224a` das Tempo bis 2 m/s, einen Bremswert über 5 und danach bei `0x442305` einen Gaswert über 50. Godot behält den letzten Bremsbefehl bis zum nächsten Getriebeschritt bei. Dabei laufen Fahrzeugphysik und Getriebe mit 120 und 36 Hz.

Für den Schaltton verweisen die manuellen Wechsel, die Automatik bei R und der Wechsel zwischen LO und HI bei `0x44500e` auf Gruppe 4, Ton 2, 22.000 Hz und Pegel `0xd000`. Der Import übernimmt die 8.864 PCM-Werte aus `GENERAL/SOUND/Div/02_gear.pat` ausschließlich ins lokale Projekt. Die Wiedergabe bezieht sich auf den eigenen Wagen.

## Prüfungen

83 Python-Tests und 26 Godot-Skripte ohne Grafik bestanden. Elf Skripte liefen zusätzlich im bearbeitbaren Projekt. Die neun Prüfungen mit Grafik umfassten auch Startampel, Schaltton, Zielkamera und Platzierungen. Der Motortest prüft nun den tatsächlichen Pausenzustand und den Audioausgang vor, während und nach der Pause. Alle sechs Motoren waren in der Pause stumm.

Beim gerenderten Ausscheidungsrennen scheiterte einmal die Prüfung auf den alleinigen Sieg nach fünf simulierten Runden. Der separate Wiederholungslauf bestand unverändert. Die Ursache ist offen. Der Zielkameratest mit Überholmanöver und nacheinander eintreffenden Fahrern bestand. Die indizierten Ergebnis-, Pausen-, Rekord- und Optionsgrafiken zeigten in den geprüften Ausschnitten keine Abweichungen. Die Minimap bleibt erhalten.
