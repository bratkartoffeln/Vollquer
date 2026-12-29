# Codex-Auftrag – Vollquer Classic – Deutschland – Bratwurst Blitz

> Dieser Entwurf beschreibt den ursprünglichen Auftrag. Ab [0.0.291](../reports/0.0.291/README.md) fährt man im Südharz durch die Altstadt, über die Salzbrücke und hinauf zum Schlossberg. Seit [0.0.292](../reports/0.0.292/README.md) heißt die Strecke **Autobahnland**. Die Runde misst 5.545 m und hat sechs Abkürzungen. Die [aktuelle Hindernisliste](Bratwurst-Blitz-Hindernisse.md) behält die bisherigen Nummern bei.

## 1. Aufgabenstellung

Konstruiere und implementiere im bestehenden Godot-Projekt die achte reguläre Rennstrecke für Vollquer Classic. Bratwurst Blitz soll die längste Strecke und das Finale der Meisterschaft werden. Auf eine schnelle Autobahnpassage folgen enge Stadtgassen, ein durchfahrbares Festzelt, eine Bergstraße und der große Sprung von der Burg ins Tal.

| Parameter | Vorgabe |
|---|---|
| Streckenname und Land | Bratwurst Blitz, Deutschland |
| Technische Kennung | `germany`, Platz 8, bei nullbasierter Zählung Index 7 |
| Länge | 5.800–6.500 m, Entwurf 6.200 m |
| Rundenzeit | 150–195 Sekunden |
| Schwierigkeit | Sehr anspruchsvoll |
| Landschaft | Süddeutschland, Schwarzwald und Alpenvorland |
| Jahreszeit und Wetter | Sonniger Spätsommer mit vereinzelten Wolken |
| Varianten | Classic und Eigen, jeweils regulär und gespiegelt |
| Höhenunterschied | 100–140 m |

Die Zahlen für Geometrie, Zeiten und Fahrverhalten sind Zielwerte. Ermittle Maßstab und Einheiten anhand der vorhandenen Fahrzeuge und Strecken. Stimme den Entwurf durch Testfahrten ab und dokumentiere Abweichungen. Erhalte die sieben bisherigen Strecken, elf Fahrzeuge, Spielstände und die bestehende Fahrphysik.

## 2. Bestehende Projektarchitektur untersuchen

Untersuche vor der Implementierung die folgenden Quellen und ihre Abhängigkeiten sowie Streckenszenen, Konvertierung, Ressourcenformate und Tests.

```text
game/classic/main.gd
game/classic/rules.gd
game/classic/level_scene.gd
game/classic/convert.gd
game/classic/menu.gd
game/classic/menu_art.gd
game/classic/variants.gd
game/tracks/level.gd
game/tracks/moving.gd
game/tracks/layers.gd
game/tracks/rails.gd
game/tracks/racing_line.gd
game/tracks/return_path.gd
game/tracks/road_curves.gd
game/tracks/surface_grid.gd
game/tracks/classic_camera.gd
game/tracks/rival_driver.gd
game/tracks/minimap.gd
game/drive/circuit.gd
tools/godot_classic.py
tools/import_levels.py
```

| Referenzstrecke | Besonders relevante Funktionen |
|---|---|
| Moosejaw Falls | Wald, Wasserfall, Gelände |
| Gold Rush | Weite Landschaft und beweglicher Verkehr |
| Snake Island | Gewässer, Ufer, bewegliche Objekte |
| Lost Ruins | Historische Gebäude und Durchfahrten |
| Yodel Peaks | Bergstraßen, Höhenwechsel, Sprünge |
| Cape Thor | Unterschiedliche Oberflächen und Nebenstrecken |
| Tokyo Bullet | Straßenverkehr, Industrie, Gebäude |

Integriere Deutschland direkt in das Classic-Streckensystem. Der JSON-Katalog für eigene Strecken reserviert bislang nur Einträge und wird von Classic nicht geladen. Ändere die maßgeblichen Quellen und Generatoren. Ein frischer Build muss die Strecke vollständig erzeugen können. Dateien unter `build/Klassik-Godot-F5/current/` können beim nächsten Build überschrieben werden.

## 3. Künstlerische Zielsetzung

Gestalte die Welt wie eine liebevoll gebaute, humorvoll überzeichnete deutsche Modelleisenbahnlandschaft. Orientiere dich am Stil der sieben Classic-Strecken und der 3D-Arcade-Rennspiele der späten 1990er- und frühen 2000er-Jahre.

Verwende stilisierte Low-Poly-Geometrie, kräftige Farben und klar erkennbare Silhouetten. Überzeichne wichtige Wahrzeichen leicht. Zeige Dachziegel, Holzbalken, Fensterläden, Mauern und Pflastersteine in abwechslungsreichen Texturen. Variiere Gebäude und platziere Alltagsgegenstände passend zu ihren Bewohnern. Belebe auch die Umgebung abseits der Straße.

Prüfe die Lesbarkeit aus der Classic-Kamera. Fahrbahn, Ausweichmöglichkeiten und Hindernisse müssen sofort erkennbar sein. Vermeide monotone Grasflächen, untexturierte Gebäude, sichtbare Platzhalter und wahllos gestreute Dekoration.

| Bestandteil | Farbwerte zur Orientierung |
|---|---|
| Sommerwiesen und helle Wiesen | `#82AD42`, `#A3C95B` |
| Tannen und Laubwald | `#285C37`, `#4F853B` |
| Asphalt, Pflaster und Schotter | `#66676A`, `#99938A`, `#AA906B` |
| Dachziegel, Fachwerk und Putz | `#A94229`, `#623C28`, `#F1DFB5` |
| Bergsee und Burgmauern | `#358EAE`, `#A49C88` |
| Oktoberfest-Blau und Warnrot | `#348BCD`, `#D83227` |

Passe die endgültigen Farben an die vorhandene Classic-Beleuchtung an.

## 4. Geografischer Aufbau der Karte

Verbinde acht Landschaftsregionen zu einem natürlichen Gelände mit Böschungen, Felswänden und Einschnitten. Die Skizze zeigt die Lage der Regionen. Die Reihenfolge der Fahrt legt Abschnitt 5 fest.

```text
                         NORDEN
┌─────────────────────────────────────────────────┐
│ SCHWARZWALD                       BURGBERG      │
│ Wasserfall                       Vollquerstein  │
│ Kuckucksuhr                        Zugbrücke    │
│                 ┌──────────────┐                │
│ SÄGEWERK        │   BERGSEE    │  SERPENTINEN   │
│                 └──────────────┘                │
│ Eisenbahn                           BAUERNHÖFE  │
│                  OKTOBERFEST                    │
│ INDUSTRIE        Riesenrad          Kuhweiden   │
│ Autofabrik       Festzelte                      │
│                  FACHWERKSTADT                  │
│ Baustelle        Raststätte                     │
│ ════════════════ AUTOBAHN ═════════════════════ │
│                  START / ZIEL                   │
└─────────────────────────────────────────────────┘
                         SÜDEN
```

Forme in der Mitte einen unregelmäßigen Bergsee mit bewaldeter Halbinsel, Bootssteg, zwei bis drei Ruderbooten, Schilf, Felsen und kleinen Sandflächen. Der Wasserfall speist den See, sein Abfluss führt zum Sägewerk.

Im Nordosten steht die Burg auf dem höchsten Berg. Im Norden und Nordwesten erstreckt sich der Schwarzwald. Im Süden verläuft die Autobahn. Nutze Burg, Riesenrad und See als wiederkehrende Orientierungspunkte. Plane dafür Sichtachsen aus mehreren Streckenabschnitten, soweit die Kamera es zulässt.

## 5. Verbindlicher Streckenverlauf

Baue einen geschlossenen Rundkurs. Die Höhen beziehen sich auf die Start-Ziel-Gerade. Kleinere Anpassungen für Fahrbarkeit, Gelände und Sichtbarkeit sind möglich.

| Nr. | Abschnitt | Bereich in m | Länge in m | Endhöhe in m |
|---:|---|---:|---:|---:|
| 1 | Autobahn | 0–550 | 550 | 0 |
| 2 | Autobahnbaustelle | 550–850 | 300 | +5 |
| 3 | Fachwerkstadt | 850–1450 | 600 | +12 |
| 4 | Oktoberfest | 1450–2250 | 800 | +15 |
| 5 | Alpenvorland | 2250–2950 | 700 | +35 |
| 6 | Schwarzwald | 2950–3600 | 650 | +75 |
| 7 | Serpentinen | 3600–4100 | 500 | +120 |
| 8 | Ritterburg | 4100–4650 | 550 | +115 |
| 9 | Bergabfahrt | 4650–5150 | 500 | +30 |
| 10 | Sägewerk | 5150–5550 | 400 | +15 |
| 11 | Autofabrik | 5550–5950 | 400 | +5 |
| 12 | Autobahnauffahrt | 5950–6200 | 250 | 0 |

Plane 40–50 relevante Kurven, darunter mindestens vier Haarnadelkurven und fünf schnelle S-Kurven oder Schikanen. Baue mindestens zwei lange Vollgaspassagen, zwei höhenversetzte Streckenüberschneidungen, sieben unterscheidbare Sprünge und fünf Abkürzungen ein. Verbinde die Straßenstücke ohne Knicke, Spalten oder unbeabsichtigte Überlagerungen.

| Bereich | Breite in durchschnittlichen Classic-Fahrzeugbreiten |
|---|---:|
| Autobahn | 9–12 |
| Landstraße | 5–7 |
| Altstadt | 4–6 |
| Oktoberfest | 5–8 |
| Festzelt | 4–5 |
| Schwarzwald | 4–6 |
| Burg | 4–5 |
| Abkürzungen | mindestens 2,5 |
| Sprunglandungen | mindestens 8 |

## 6. Konstruktion der zwölf Streckenabschnitte

### 6.1 Autobahn · 0–550 m

Starte unter einer großen blauen Schilderbrücke auf einer dreispurigen Autobahn mit baulich getrennter Gegenfahrbahn. Nach etwa 200 m Gerade folgen eine leichte Bodenwelle, eine schnelle langgezogene Rechtskurve und eine Linksverschwenkung zur Baustelle.

Baue weiße unterbrochene Fahrbahnmarkierungen, Standstreifen, Mittelleitplanke, Grünstreifen, Schallschutzwände, Kilometersteine, Notrufsäulen und Autobahnbrücken. Stelle Wohnwagen und Lastwagen vor die Tankstelle der Raststätte. Beschrifte die Wegweiser etwa mit „Bratwursthausen 500 m“ und „Bielefeld ???“.

Auf der Gegenfahrbahn fahren regelmäßig Lastwagen, Kleinwagen und Wohnmobile. Ein orangefarbener Blitzer löst beim Vorbeifahren einen kurzen weißen Lichtimpuls ohne Einfluss auf die Fahrphysik aus.

### 6.2 Autobahnbaustelle · 550–850 m

Verenge die Straße auf eine Baustellenspur. Führe sie rechts um eine Baustelleninsel, unmittelbar wieder nach links und über eine kurze Gerade in eine enge 270-Grad-Rechtsausfahrt. Die anschließende Unterquerung der Autobahn bildet die erste höhenversetzte Streckenüberschneidung.

Platziere 30–50 rot-weiße Baken, gelbe Blinklampen, Betonmischer, Bagger, Walze, Baucontainer, Kabeltrommeln, aufgerissenen Asphalt und Warnschilder. Drei Bauarbeiter schauen hinter der Absperrung gemeinsam in ein Loch. Die Baken kippen oder fliegen bei Kontakt zur Seite. Der Bagger bewegt seinen Ausleger außerhalb der Fahrlinie.

> Hier entsteht seit 1994 eine neue Fahrbahn.

### 6.3 Bratwursthausen · 850–1.450 m

Baue 30–45 Fachwerkgebäude aus mindestens acht Grundtypen. Variiere Höhe, Breite, Dachform, Fassadenfarbe, Balkenmuster, Fensterläden, Blumenkästen, Schornsteine und Geschäfte. Ergänze Kirche mit Uhrturm, Rathaus, steinernes Stadttor und Marktbrunnen.

Führe die Straße leicht links durchs Stadttor, rechts um die Kirche und in einer engen Links-rechts-Kombination durch den Rathausbogen. Öffne den Marktplatz für eine 180-Grad-Linkskurve um den Brunnen. Nach einer kurzen Einkaufsstraße folgen die gewölbte Steinbrücke über den Bach und eine Rechtskurve durch den Biergarten zum Festplatz. Gib dem Pflaster etwas weniger Haftung als Asphalt.

Platziere einen umfahrbaren Bratwurststand, rollende Mülltonnen, Obstkisten, einen gelben Paketwagen, Bierbänke, Senfflaschen und Kartons. Bei einem Treffer fliegen Bratwürste und Brötchen aus dem Stand.

**Sprung 1** führt über die Steinbrücke. **Abkürzung 1** führt durch die Bäckerei „Brot & Spiele“, zwischen Mehlsäcken durch die Backstube und durch den Hinterhof zurück auf die Straße. Beim Durchbrechen der Tür stieben Mehl und Brezeln auf.

### 6.4 Oktoberfest · 1.450–2.250 m

Errichte am Südufer des Sees einen belebten Festplatz. Modelliere und animiere Riesenrad, Kettenkarussell, Schiffschaukel, Geisterbahn mit Drachenkopf, kleine Hintergrundachterbahn, Kinderkarussell, Autoscooterhalle und Hau den Lukas.

Halte mindestens zwölf einzeln ausgerichtete Riesenradgondeln während der Drehung aufrecht. Lass die Schiffschaukel glaubwürdig pendeln. Gib den nach außen geneigten Karussellsitzen einzelne Ketten. Die äußeren leeren Gondeln streichen über den Fahrbahnrand.

Führe eine breite Linkskurve am Riesenrad in eine Rechts-links-Schikane zwischen Verkaufsständen. Unterquere die Schiffschaukel, umfahre das Kettenkarussell und lasse auf der Geraden vom Bierwagen gelöste Fässer quer rollen. Leite die Wagen in einer S-Kurve durchs Zelt und nach der Laderampe in einer langen Rechtskurve zu den Bauernhöfen.

**Festzelt.** Baue einen durchfahrbaren Innenraum von etwa 100–140 m Länge und 45–60 m Breite mit hohen Öffnungen. Platziere Holzträger, blau-weiße Stoffbahnen, Bierbänke, Tische, Bühne mit Blaskapelle, Fässer, Maßkrüge, Wimpelketten, Brezeln, Beleuchtung und Zuschauer hinter Absperrungen. Lass leere Bänke bei Kollision auseinanderfliegen. Markiere verschüttetes Bier als rutschige Stelle. Blende Dach und störende Vorderwände je nach Kamera aus.

**Sprung 2** führt über die hintere Laderampe. **Abkürzung 2** führt durch die dunkle Geisterbahn mit aufklappenden Särgen, pendelnden Skeletten und einem sich öffnenden Drachenmaul als Ausgang.

### 6.5 Alpenvorland · 2.250–2.950 m

Öffne nach dem Festplatz den Blick auf grüne Hügel, bewirtschaftete Felder, Zäune, Obstbäume, Bauernhäuser, Scheunen, Silos, Misthaufen, Heuballen, Kühe, Hühner und entfernte Windräder.

Auf eine schnelle ansteigende Gerade folgen die erste Kuppe, eine weite Linkskurve, die höhere zweite Kuppe, eine Senke und eine schnelle Rechtskurve. Versetze die Landung der dritten Kuppe leicht. Führe die Straße zwischen zwei Höfen in den Wald.

**Sprünge 3, 4 und 5** unterscheiden sich in Anfahrgeschwindigkeit und Flugweite. Stimme die Kombination so ab, dass der Turbo das Überspringen einer Senke ermöglicht.

Ein Traktor mit Gülleanhänger hinterlässt zeitweise rutschige Flecken. Ergänze bewegliche Heuballen, einen rotierenden Heuwender, umfahrbare Holzzäune und langsam querende Kühe. Die Tiere weichen mit überraschten Gesichtern und übertriebenen Sprüngen unverletzt aus.

**Abkürzung 3** führt durch einen offenen Kuhstall mit Bürsten und Milchkannen, über eine matschige Wiese und durch einen Holzzaun.

### 6.6 Schwarzwald · 2.950–3.600 m

Baue einen dichten, dunkleren Wald mit Tannen unterschiedlicher Größe, Form und Farbe. Ergänze Felswände, Moos, Baumstümpfe, Pilze, Farn, Bäche, Holzstapel und Hütten.

Verbinde zwei schnelle S-Kurven mit einer enger werdenden Rechtskurve. Auf der Geraden vor dem Schwarzwaldhaus wartet die Kuckucksuhr. Danach folgen eine Linkskurve am Fels, die nasse Durchfahrt hinter dem Wasserfall, eine schmale Holzbrücke über die Schlucht und der Anstieg zum Burgberg.

**Die größte Kuckucksuhr der Welt** sitzt an der Vorderseite eines überdimensionierten Schwarzwaldhauses. Baue Zifferblatt, bewegliche Zeiger, Pendel, zwei Holztüren, Zahnräder und einen ausfahrbaren Kuckuck. Kündige den Schlag durch hörbares Aufziehen und die sich öffnenden Türen an. Der Vogel schnellt auf einer Holzstange über 65–75 % der Straßenbreite, versetzt getroffenen Wagen einen seitlichen Impuls und zieht sich zurück. Halte einen sicher befahrbaren Korridor frei.

### 6.7 Serpentinen · 3.600–4.100 m

Baue vier aufeinanderfolgende Haarnadelkurven mit unterschiedlichen Radien am bewaldeten Hang. Zeige darunterliegende Straßenabschnitte zwischen Geländeeinschnitten. Sichere Außenkurven mit Leitplanken und Innenseiten mit Natursteinmauern. Ergänze rot-weiße Richtungspfeile, Aussichtspunkte mit parkenden Autos und einen Souvenirstand.

Stimme die Kehren auf die vorhandene Handbremse ab. Die KI muss jede Kehre ohne Festfahren bewältigen. Verhindere durch die Kontrollpunktfolge, dass ein Absturz auf einen tieferen Straßenabschnitt Streckenfortschritt verschenkt oder erschleicht.

### 6.8 Burg Vollquerstein · 4.100–4.650 m

Errichte auf dem höchsten Berg zwei runde Eingangstürme, einen quadratischen Hauptturm, kleinere Wachtürme, Zinnen, Wehrmauern, rote Dächer, hölzerne Wehrgänge, Burggraben, Zugbrücke, Fallgitter, Burghof, Ritterstatue, Mittelaltermarkt, Katapult und wehende Fahnen. Die Silhouette muss schon aus der Ferne erkennbar sein.

Fahre über Stein- und Zugbrücke durchs Tor, links in den Hof, um den Ritterbrunnen und rechts an den Marktständen vorbei. Führe die Straße zwischen zwei rotierenden Ritterfiguren hindurch und durch einen zweiten Torturm zur Abfahrt.

- **Sprung 6** entsteht an der Zugbrücke. Variiere die Neigung periodisch und halte die Hauptroute stets passierbar.
- **Fallgitter.** Kündige die vertikale Bewegung mit Warnleuchten an. Ein Treffer bremst kurz, ohne Wagen einzuklemmen.
- **Bratwurst-Katapult.** Schleudere eine übergroße Bratwurst sichtbar über den Hof. Ein wachsender Schatten kündigt den Einschlag an. Die Wurst springt ein- bis zweimal auf und rollt zur Seite.
- **Ritterlanzen.** Zwei hölzerne Ritter auf Drehplattformen schwenken ihre Lanzen über Teile der Fahrbahn und versetzen getroffene Wagen in Rotation.

**Abkürzung 4** führt durch den Burgkerker mit Fackeln, Weinfässern, Spinnweben, kurzer Treppe und zerstörbarer Holztür auf die Straße unterhalb der Burg.

### 6.9 Bergabfahrt · 4.650–5.150 m

Verbinde eine breite steile Gerade über eine lange Linkskurve mit einem kurzen Felstunnel. Öffne am Ausgang den Blick über das Tal. Führe die gerade Anfahrt auf eine scheinbar unfertige Straßenbrücke über Fluss und Eisenbahnlinie. Nach der breiten abschüssigen Landefläche folgt eine schnelle Rechtskurve zum Sägewerk.

**Sprung 7 – der Vollquer-Sprung**

| Parameter | Ziel |
|---|---:|
| Rampenneigung | 12–16° |
| Sprungweite | 45–80 m |
| Flugzeit | 1,5–2,5 s |
| Landebreite | mindestens 8 Fahrzeugbreiten |
| Freier Auslauf | mindestens 80 m |

Passe Rampe, Flugkurve und Landung an die Classic-Sprungphysik an. Alle Fahrzeuge müssen bei normaler Anfahrt ohne Turbo sicher landen. Mit Turbo soll der Flug sichtbar länger ausfallen.

Unterhalb des Sprungs fährt regelmäßig eine Dampflok mit mehreren Waggons, drehenden Rädern, beweglichen Koppelstangen, Rauch, Dampf und Pfeifsignal. Führe die Bahnlinie bis ins Industriegebiet weiter.

### 6.10 Sägewerk · 5.150–5.550 m

Baue eine große Holzhalle am Fluss, ein drehendes Wasserrad, Stammstapel, Transportbänder, Sägespäne, Holzgreifer, Transporter, Bretterstapel, Fördertechnik, Lagerhäuser und Holzbrücke.

Führe die Schottereinfahrt links um den ersten Stapel, unter dem Greifer hindurch, durch eine Rechts-links-Schikane zwischen den Lagern und über die Brücke ins Industriegebiet.

Lass einzelne Stämme quer über die Straße rollen. Der Greifer schwenkt eine Ladung zwischen zwei Lagerplätzen. Ihr Schatten kündigt die Bewegung an. Das Wasserrad verspritzt Wasser, nasse Bohlen und Sägespäne reduzieren stellenweise die Haftung.

**Abkürzung 5** führt über eine Holzrutsche mit eingeschränkter Lenkbarkeit und beschleunigter Talfahrt zurück auf die Hauptstrecke.

### 6.11 Vollquer Motorenwerke · 5.550–5.950 m

> VOLLQUER MOTORENWERKE
> Deutsche Ingenieurskunst seit gestern.

Beschrifte damit die Hauptfassade. Verteile Fabrikhallen, Schornsteine, Container, Lastwagen, Parkplätze, Güterwaggons, Gleise, Werkstore, Ampeln und Reifenlager auf dem Gelände.

Führe die Straße durch die Produktionshalle. Animierte Roboterarme bearbeiten unfertige Karosserien auf Förderbändern. Einzelne Arme reichen als Schikane über die Fahrbahn. Ergänze Schweißfunken, Reifenstapel, Lackierkabine und rotierende Waschanlagenbürsten.

Die aktive Lackierkabine färbt den Wagen vorübergehend pink, giftgrün, orange, hellblau oder gelb. Bewahre die ursprüngliche Lackierung und stelle sie beim Verlassen der Waschanlage oder spätestens beim Rennende wieder her. Entferne in der Waschanlage auch optische Verschmutzungen.

Zeige am Ausgang der TÜV-Prüfstelle wechselnde Meldungen an.

```text
ERHEBLICHE MÄNGEL
FAHRZEUG ZU LAUT
ÖLVERLUST
PLAKETTE VERWEIGERT
PLAKETTE ERTEILT
WIEDERVORFÜHRUNG
WIE SIND SIE HIERHERGEKOMMEN?
```

### 6.12 Autobahnauffahrt · 5.950–6.200 m

Führe eine lange, ansteigende Rechtskurve über einen früheren Streckenabschnitt. Diese Brücke bildet die zweite höhenversetzte Überschneidung. Senke die Straße anschließend auf Startniveau ab. Gestalte den Kurvenausgang so, dass gut getimter Turbo auf der Zielgeraden einen deutlichen Vorteil bringt.

Schließe Position, Richtung, Höhe, Neigung, Oberflächen und KI-Fahrlinie nahtlos an den Start an.

## 7. Bewegliche Hindernisse und Animationen

Verwende konfigurierbare Parameter. Die Tabelle gibt die Ausgangswerte für die Abstimmung vor.

| Hindernis | Zyklus | Vorwarnung | Wirkung |
|---|---:|---:|---|
| Schiffschaukel | 5,0 s | 0,8 s | Rückstoß |
| Kettenkarussell | 7,0 s | kontinuierlich | Seitlicher Impuls |
| Bierfassgruppe | 8,0 s | 1,0 s | Ablenkung |
| Gülletraktor | 14,0 s | 2,0 s | Ausweichen |
| Kuhgruppe | 12,0 s | 1,5 s | Verlangsamung |
| Heuwender | 4,0 s | kontinuierlich | Drehimpuls |
| Kuckucksuhr | 6,0 s | 1,0 s | Seitlicher Schlag |
| Baumstamm | 7,5 s | 1,2 s | Ablenkung |
| Zugbrücke | 10,0 s | 2,0 s | Sprung |
| Fallgitter | 8,0 s | 1,5 s | Abbremsen |
| Katapult | 9,0 s | 1,5 s | Stoß |
| Ritterlanzen | 4,5 s | kontinuierlich | Drehimpuls |
| Holzgreifer | 11,0 s | 2,0 s | Ausweichen |
| Roboterarme | 5,5 s | 1,0 s | Ablenkung |

Nutze die vorhandene Classic-Hindernislogik und ergänze fehlende Funktionen modular. Berechne Bewegungen reproduzierbar, zeitbasiert und bildratenunabhängig. Synchronisiere Modelle und Kollisionsbereiche. Verhindere dauerhafte Blockaden und ununterbrochene Mehrfachtreffer desselben Hindernisses.

Beachte den Hindernisschalter, die Spiegelrichtung, Zeitrennen, KI und Mehrspielerbetrieb. Stelle die Umgebung auch bei deaktivierten Hindernissen sinnvoll dar. Synchronisiere die Abläufe im Netzwerkspiel.

## 8. Abkürzungen

| Nr. | Route | Schwierigkeit | Zeitgewinn bei fehlerfreier Fahrt |
|---:|---|---|---:|
| 1 | Bäckerei | Mittel | 2–3 s |
| 2 | Geisterbahn | Hoch | 3–5 s |
| 3 | Kuhstall | Mittel | 2–5 s |
| 4 | Burgkerker | Sehr hoch | 4–6 s |
| 5 | Holzrutsche | Hoch | 2–4 s |

Gib jeder Route eine erkennbare Einfahrt, eigene Fahrbahn, passende Oberflächen, Kollisionen, Rücksetzpunkte und eine eindeutige Rückführung. Berücksichtige Nebenrouten bei Kontrollpunkten, Rundenzählung, Positionsberechnung und Spiegelung. Die KI muss die Hauptstrecke zuverlässig bewältigen. Eine gezielte Nutzung geeigneter Abkürzungen durch die KI ist erwünscht.

## 9. Fahrbahnoberflächen

Nutze bestehende Oberflächentypen und stimme das relative Fahrgefühl lokal ab. Erhalte globale Haftungswerte für andere Strecken. Kennzeichne den Belag optisch und ergänze passende Partikel wie Staub, Wasserspritzer, Blüten, Heu und Sägespäne.

| Oberfläche | Relative Zielhaftung |
|---|---:|
| Trockener Asphalt | 100 % |
| Beton | 98 % |
| Kopfsteinpflaster | 90 % |
| Holz | 88 % |
| Schotter | 80 % |
| Gras | 70 % |
| Nasses Holz | 68 % |
| Sägespäne | 60 % |
| Matsch | 55 % |
| Verschüttetes Bier | 50 % |
| Gülle | 40 % |

## 10. Humorvolle Details und Easter Eggs

Verteile die Gags so, dass die Fahrlinie frei und die Übersicht erhalten bleibt.

| Ort | Details |
|---|---|
| Autobahn | Dauerbaustelle, Wohnwagen mit übergroßem Gepäck, Blitzer, Bauarbeiter mit Kaffeetasse, „Umleitung der Umleitung“, Parkplatz voller identischer Wohnmobile |
| Fachwerkstadt | Gartenzwerge, Wäscheleine mit Unterhosen, Riesenbrezel, Tauben, mechanische Rathausuhr, Polizeiauto mit Strafzettel |
| Bauernhöfe | Kuh auf dem Scheunendach, schlafender Bauer im Liegestuhl, aufflatternde Hühner, Traktor mit riesigen Hinterrädern, Gartenzwerg auf einem Heuballen |
| Schwarzwald | Abgestürztes UFO, zwei neugierige Förster, riesige Fliegenpilze, Wanderer mit übergroßen Rucksäcken, widersprüchlicher Wegweiser |
| Ritterburg | Ritter auf Aufsitzrasenmäher, Drache im Turmfenster, Riesenbratwurst auf Grill, Ritter mit Sonnenbrille, gelegentlich auseinanderfallende Rüstung |
| Industriegebiet | Schief parkende Fahrzeuge, riesiger Auspuff, Roboter mit Kaffeetasse, quadratische Ersatzreifen, vollständig lackierter Gabelstapler |

Verwende fiktive Werbeschilder.

```text
WURST CASE – METZGEREI
BROT & SPIELE
SCHRAUB & WEG
TEUER & SÖHNE
ZUM LETZTEN DRIFT
HOTEL ZUR KAPUTTEN ACHSE
FAHRSCHULE KEINE PANIK
VERSICHERUNG WIRD SCHON GUTGEHEN
ZUR FLOTTEN FRITTE
ABSCHLEPPDIENST GLEICH DA
```

## 11. Technischer Aufbau der Streckenszene

Übernimm Knotentypen, Ressourcen und Datenverträge aus den vorhandenen Classic-Szenen. Die folgende Übersicht dient zur Organisation. Die vom Ladesystem vorausgesetzten Namen und Hierarchien haben Vorrang.

```text
Germany
├── Terrain
├── Start
├── RacingLine
├── ResetPoints
├── Recovery
├── SideRecovery
├── Jumps
│   ├── StoneBridge
│   ├── FestivalRamp
│   ├── Hill01
│   ├── Hill02
│   ├── Hill03
│   ├── Drawbridge
│   └── ValleyJump
├── Mist
├── Flares
├── Environment
│   ├── Autobahn
│   ├── Construction
│   ├── OldTown
│   ├── Oktoberfest
│   ├── Farmland
│   ├── BlackForest
│   ├── Castle
│   ├── Valley
│   ├── Sawmill
│   └── Factory
├── Water
├── Vegetation
├── Buildings
└── Decorations
```

Platziere bewegliche Akteure dort, wo `level_scene.gd` sie erfasst. Lege für jede Rampe den vom Lader erwarteten `Landing`-Knoten an.

Erzeuge alle Daten für Startpositionen, Oberflächen, Sektoren, Fahrlinien, Kontrollpunkte, Sprünge, Landungen, Rücksetzpositionen und -winkel, Begrenzungen, Kollisionsgeometrie, Nebenrouten, Fortschrittsberechnung, Minimap, bewegliche Hindernisse und Spiegelung.

Erstelle reproduzierbare Quellressourcen. Falls ein eigener Generator sinnvoll ist, integriere ihn in den Build-Prozess. Trenne Geometrie, Landschaft, Gebäude, Dekoration und Hindernisse in wartbare Module.

## 12. Kamera und Sichtbarkeit

Prüfe Stadttor, Rathausbogen, Gassen, Festzelt, Geisterbahn, Kuhstall, Wald, Wasserfall, Burgtore, Kerker, Felstunnel, Sägewerk, Fabrik und Unterführungen aus der tatsächlichen Spielkamera.

Halte das eigene Fahrzeug auch unter Dächern, Baumkronen, Brücken und Felsüberhängen sichtbar. Nutze die bestehende Ebenen- und Sichtbarkeitslogik und erweitere sie bei Bedarf gezielt. Prüfe bei überlagerten Fahrbahnen die Höhenebene für Fahrzeug, Kollision, Oberfläche, Rücksetzung und Kameradarstellung.

## 13. Integration ins Spiel

Integriere Deutschland mit deutscher Flagge, Länderbezeichnung, Vorschau, Kartenübersicht und Minimap. Unterstütze Einzelrennen, Meisterschaftsfinale, Zeitrennen, freie Fahrt, Verfolgermodus, Split-Screen, Netzwerkspiel, Rekorde, Geister, Ergebnistabellen, Spiegelung, F6-Direktstart und die Varianten Classic und Eigen.

Prüfe fest einprogrammierte Annahmen über sieben Strecken, insbesondere Arraygrößen, Schleifengrenzen, Modulo-Berechnungen, Freischaltungen, Speicherformate und Zuordnungen gespiegelter Kurse. Erweitere Spielstände rückwärtskompatibel. Erhalte bisherige Kennungen und die korrekte Zuordnung aller Rekorde, Freischaltungen und Geister.

## 14. Zusätzliche Darstellung in Eigen

Stelle zuerst die spielbare Classic-Fassung fertig. Begrenze die folgenden Zusätze auf Eigen.

**Tag.** Detailliertere Vegetation, Gebäude- und Fahrzeugschatten, bewegte Fahnen, animierte Wasserflächen, zusätzliche Schmutz- und Spritzereffekte, bewegte Gräser und leichter Bodennebel im Schwarzwald.

**Nacht.** Beleuchte Autobahnschilder, Gegenverkehr, Baustellen, Fachwerkfenster und historische Laternen. Animiere die Lichter an Fahrgeschäften und Riesenrad. Ergänze Lichterketten am Zelt, Mondlicht über dem See, Glühwürmchen, Fackeln, angestrahlte Burgtürme, Lokscheinwerfer, orange Baustrahler am Sägewerk, kaltes Hallenlicht und Schweißfunken. Optional steigt in der letzten Runde ein kleines Feuerwerk über dem Festplatz auf.

## 15. Performance und Optimierung

Nutze wiederverwendbare Meshes und Materialien, Texturatlanten, MultiMesh für häufige Vegetation und Dekoration, räumliche Unterteilung, Sichtbarkeitsbereiche, vereinfachte Fernmodelle und Kollisionsgeometrie. Begrenze Partikel und verwende Effektobjekte mehrfach. Vermeide aufwendige Physiksimulationen für kleine Dekorationsobjekte.

Vergleiche Bildzeiten, Speicherbedarf und Ladezeit unter denselben Testbedingungen mit Österreich und Kanada.

## 16. Entwicklungsreihenfolge

1. **Grundgerüst.** Analysiere das Format, integriere Platz acht und erzeuge Rundkurs, Höhen, Terrain, Gewässer, Start, Ziel und Kontrollpunkte.
2. **Fahrbarkeit.** Baue Straßen, Oberflächen, Leitplanken, Kollisionen, Sprünge, KI-Linien und Rücksetzpunkte. Prüfe die Spiegelung.
3. **Landschaft.** Modelliere alle Regionen vom Fachwerkhaus bis zum Fabrikgelände. Vervollständige die Hintergrundlandschaft.
4. **Spielmechanik.** Implementiere Hindernisse, Abkürzungen, Effekte und interaktive Objekte. Stimme die Animationen ab.
5. **Ausarbeitung.** Verfeinere Texturen, Schilder und Gags. Verdichte die Landschaft, prüfe die Spielkamera und ersetze sämtliche Platzhalter.
6. **Integration und Qualitätssicherung.** Vervollständige Menüs, Minimap und Vorschau. Teste Spielmodi und bestehende Strecken, optimiere die Leistung und aktualisiere die Dokumentation.

Schließe alle Phasen bis zur spielbaren und gestalterisch ausgearbeiteten Strecke selbstständig ab.

## 17. Abnahmekriterien

### Funktion

- [ ] Deutschland ist als achte Strecke mit Vorschau und korrekter Minimap auswählbar.
- [ ] Der Rundkurs ist vollständig geschlossen.
- [ ] Alle elf Fahrzeuge können die Strecke bewältigen.
- [ ] Alle sieben Sprünge und fünf Abkürzungen funktionieren.
- [ ] Rundenzählung und Positionsberechnung stimmen auf allen Routen.
- [ ] Die Rücksetzung funktioniert überall auf der richtigen Höhenebene.
- [ ] Die KI fährt mindestens drei vollständige Runden.
- [ ] Die gespiegelte Strecke funktioniert.
- [ ] Die vorhandene Option deaktiviert Hindernisse zuverlässig.
- [ ] Bestehende Spielstände bleiben verwendbar.
- [ ] Alle sieben bisherigen Strecken bleiben unverändert spielbar.

### Grafik

- [ ] Alle zwölf Abschnitte sind visuell unterscheidbar.
- [ ] Die Burg ist als zentrales Wahrzeichen erkennbar.
- [ ] Die Fahrgeschäfte sind animiert.
- [ ] Das Höhenprofil ist vollständig ausgearbeitet.
- [ ] Gebäude haben ausgearbeitete Dächer und Fassaden.
- [ ] Es gibt keine sichtbaren Platzhalter oder Lücken im Straßenbelag.
- [ ] Die Kamera hält das eigene Fahrzeug sichtbar.
- [ ] Gebäude, Bäume und Leitplanken stehen auf dem Boden.
- [ ] Gewässer schließen sauber ans Gelände an.

### Spielgefühl

- [ ] Vollgaspassagen, Driftkurven und Sprünge wechseln sich ab.
- [ ] Bewegliche Hindernisse sind erlernbar und verursachen keine dauerhaften Blockaden.
- [ ] Es gibt keine unbeabsichtigten Abkürzungen.
- [ ] Schnelle und wendige Fahrzeuge können ihre jeweiligen Stärken nutzen.

## 18. Tests und Abschlussbericht

Erweitere die automatisierten Tests um Deutschland. Führe tatsächliche Godot-Testfahrten durch, soweit die Umgebung es ermöglicht.

Erstelle mindestens 15 Kontrollansichten. Prüfe jede Ansicht selbst und korrigiere sichtbare Fehler.

1. Gesamtkarte aus der Vogelperspektive
2. Start-Ziel-Gerade
3. Autobahnbaustelle
4. Fachwerkstadt
5. Marktplatz
6. Oktoberfest
7. Festzeltinnenraum
8. Bauernhof
9. Kuckucksuhr
10. Schwarzwald und Wasserfall
11. Serpentinen
12. Burganlage
13. Großer Talsprung
14. Sägewerk
15. Autofabrik

Dokumentiere tatsächliche Streckenlänge, Höhenunterschied, gemessene Rundenzeiten, Sprünge, Abkürzungen, implementierte Hindernisse, getestete Fahrzeuge, KI-Testfahrten, automatisierte Tests, Performance, geänderte und neue Dateien sowie verbleibende Einschränkungen. Kennzeichne nicht durchführbare Prüfungen ausdrücklich als ungeprüft.

Halte den Git-Workflow aus `AGENTS.md` ein.

## 19. Qualitätsziel

Bratwurst Blitz soll sich wie das große Finale der Classic-Meisterschaft anfühlen. Priorisiere eine abwechslungsreiche Streckenführung, eine lebendige Landschaft, humorvolle und fahrerisch interessante Hindernisse sowie die vollständige Integration ins Spiel. Prüfe das Ergebnis wiederholt aus der Spielkamera und vergleiche es mit den vorhandenen Classic-Strecken.

Beginne mit der Analyse und implementiere anschließend die vollständige Strecke.
