# TheAlchemist 1.16.4

Planung, Einkauf, Herstellung, Preistrends, AH-Verkauf und Verkaufsbuch für WoW Forever 1.60.1 (Interface 16001). Die Oberfläche ist deutsch. Artikelnamen kommen aus dem Spiel. Alle Werte und Pläne werden je Charakter gespeichert.

Mit **/alch** oder **/thealchemist** öffnest du das Fenster. Auch **/flask**, **/flk** und **/flaskledger** funktionieren weiterhin mit allen bisherigen Unterbefehlen.

## Vier Kategorien mit eigenen Plänen

Links im Hauptfenster wählst du über vier feste Knöpfe die aktive Kategorie. Die Zahl unter dem Symbol zeigt, wie viele Stück noch herzustellen sind. Der goldene Balken markiert deine Auswahl. Sie gilt für alle Reiter und den Mini. Beim Wechsel bleiben Planmengen und Fortschritt der anderen Kategorien erhalten.

| Kategorie | Produkte |
| --- | --- |
| Flasks | Titans, Supreme Power, Distilled Wisdom, Natural Swiftness und separat Alchemy Lab |
| Elixiere | Greater Fortitude, Greater Arcane, Mongoose, Greater Strength, Greater Mageblood, Greater Cleric’s |
| Potions | Greater Spellblasting, Greater Frenzy, Elemental Purging, Major Frenzy, Superior Spellblasting, Major Spellblasting |
| Protections | Greater Frost, Fire, Arcane, Shadow und Nature Protection |

In der **Übersicht** übernimmt **Tab** die Eingabe in der Spalte **Plan** und markiert die nächste Menge derselben Kategorie. **Umschalt+Tab** geht zurück. Nach der letzten Menge folgt die erste.

**Rot hinterlegte Zeilen** kennzeichnen Rezepte, die dein Charakter noch nicht erlernt hat. Klicke beim ersten Mal in der Übersicht auf **Rezepte prüfen**, um deine Alchemie zu öffnen. TheAlchemist merkt sich den Lernstand aller vier Kategorien pro Charakter. Der Hinweis am Rezeptnamen unterscheidet erlernte und ungeprüfte Rezepte. Bei unvollständigen Daten bleibt die bisherige Zuordnung erhalten. Filter und fehlende Zutaten lösen keine rote Markierung aus. Mengen und Kalkulation bleiben unverändert.

**Einkauf** und **Sniper** zeigen alle Zutaten der aktiven Kategorie auf einer Seite. Nur ihr Plan bestimmt den Bedarf. Gemeinsame Zutaten wie Dreamfoil haben in allen Kategorien dieselben Preise und denselben Bestand. Ein Kategorienwechsel beendet die bisherige Abfrage und verwirft die alten Treffer. Ein aktiver Sniper prüft anschließend den neuen Bedarf.

### Gezielt scannen

Öffne das AH und wechsle oben rechts mit einem Klick pro Schritt zwischen **Kategorie → Plan → Alles**. Klicke anschließend auf **Scannen**. **Stoppen** bricht die Abfrage ab. Die Auswahl bleibt je Charakter gespeichert.

- **Kategorie** prüft alle Produkte der aktiven Kategorie und ihre AH-Zutaten.
- **Plan** beschränkt die Abfrage auf Produkte dieser Kategorie mit Planmenge über 0 und ihre AH-Zutaten. **Umschalt+Klick** auf **Scannen** prüft direkt den Plan.
- **Alles** prüft alle 22 Produkte und 25 AH-Zutaten der vier Kategorien. Die aktive Kategorie bleibt erhalten.

Jeder Artikel wird pro Durchlauf einmal geprüft. Bei Shadow Oil zählen auch die Zutaten zur Eigenherstellung. Phiolenpreise kommen vom Händler.

### Angebot und Konkurrenz

Der Punkt neben dem Produktnamen in der **Übersicht** vergleicht die angebotene Stückzahl mit dem **72-Stunden-Median dieses Produkts**. Zeige auf den Punkt, um die Einschätzung zu sehen. Ein Klick öffnet den Verlauf. Für einen frischen Überblick wähle im AH **Alles → Scannen**. Die Erfassung nutzt auch **AH-Preis prüfen** im Verkaufsfenster und löst keine zusätzliche Suche aus.

| Punkt | Anzeige | Anteil am üblichen Angebot |
|---|---|---|
| Grün | Geringes Angebot | Unter 80 % |
| Gelb | Mittleres Angebot | 80 bis 120 % |
| Rot | Hohes Angebot | Über 120 % |
| Grau | Angebot unklar | Unvollständige Messung, älter als drei Stunden oder kein belastbarer Vergleich |

Der Median verwendet den letzten vollständigen Stand jeder belegten Stunde, höchstens 72 Werte. Dafür sind sechs belegte Stunden nötig. Ein Median von null erlaubt keinen Prozentvergleich. Vollständige eigene Messungen haben für die Ampel und die Verkaufsansicht Vorrang, passende Webdaten ergänzen fehlende Stunden.

Unter **Verkäufe → AH einstellen** steht links unter den Produkten die Marktübersicht. **Gesamt** zählt alle angebotenen Stücke einschließlich deiner eigenen. **Bis +1 %** und **Bis +5 %** zählen bei eigenen Scans die fremden Stücke vom günstigsten fremden Sofortkauf bis zur jeweiligen Grenze. Bei 34 g zählen bis +1 % alle fremden Stücke bis einschließlich 34,34 g und bis +5 % alle bis 35,70 g. Auch ein einzelner ungewöhnlich niedriger Preis beeinflusst diese Grenzen. Der Ausreißerfilter für Preiskurven verändert sie nicht.

Webdaten enthalten bei **+5 %** auch eigene Angebote, markiert mit einem Stern. **+1 %** fehlt in den Webdaten. **Änderung 3 h** vergleicht die Gesamtmenge mit dem nächsten vollständigen Messwert rund drei Stunden zuvor, mit höchstens 30 Minuten Abweichung. Ohne passenden Vergleich oder bei null Stück im früheren Bestand bleibt der Wert offen. Ein Rückgang kann auch durch abgelaufene oder abgebrochene Auktionen entstehen. Die Absatzstatistik bleibt davon unabhängig.

### Historische Rentabilität

Zeige in der **Übersicht** auf **Gewinn/Stk.** oder **Gesamt**. Oben steht die Rendite der aktuellen oder der Zielrechnung. Darunter siehst du für **24 und 72 Stunden** jeweils den Median von Stückgewinn und Rendite, den Anteil der Stunden im Plus und den Anteil mit mindestens 5 % Rendite auf die Kosten.

Pro Stunde zählt höchstens eine vergleichbare Messung. Die Rechnung verwendet die gewählte Datenquelle, die bis zum Produktpreis vorliegenden Zutatenpreise, den heutigen Phiolenpreis und die eingestellte AH-Gebühr. Stunden ohne ausreichende Werte bleiben offen. Manuelle AH-Preise und Ziele ändern den historischen Vergleich nicht. Ein Klick öffnet den Trend. Gebuchte Gewinne stehen unter **Verkäufe**.

### Mini für die Herstellung

**/alch mini** oder ein Rechtsklick auf die Minikarten-Phiole öffnet das verschiebbare Fenster. Der Mini bleibt beim Schließen des Hauptfensters sichtbar. Klicke oben rechts auf den Kategorienamen, um zwischen **Flasks**, **Elixiere**, **Potions** und **Protections** zu wechseln. Die Auswahl gilt für beide Fenster. Das Menü zeigt die noch offenen Produktmengen je Kategorie.

1. **Lagerfeuer** stellt das gewählte Kit auf. Per Rechtsklick wechselst du zwischen vorhandenen Basis-, Gesellen- und Experten-Kits. Steht bereits ein Feuer in der Nähe, kannst du diesen Schritt überspringen.
2. **Alchemy Lab** verwendet ein fertiges Labor aus der Tasche. Du brauchst Alchemie 300 und ein Feuer in Reichweite. Beide Symbole zeigen Bestand und Abklingzeit. Das [Labor](https://www.wowhead.com/forever/item=279990/alchemy-laboratory) teilt seine einstündige Abklingzeit mit anderen Lagererweiterungen. Bestätige gegebenenfalls das Ziel im Spiel.
3. Klicke auf den Rezeptnamen. Der Mini zeigt sechs Rezepte der aktiven Kategorie, bei Flasks einschließlich Stonescale Oil und bei Protections einschließlich Shadow Oil. Offene, sofort herstellbare Rezepte stehen oben. Prüfe die Zahl der Ansätze oder gib sie selbst ein. Leeren und Enter stellen die vorgeschlagene Menge wieder her.
4. Öffne bei Bedarf **Alchemie** und klicke anschließend auf die Herstellungstaste oder drücke **F**. Erst nach bestätigtem Abschluss kann der Mini das nächste offene Rezept derselben Kategorie vorwählen. Jede weitere Charge erfordert einen neuen Klick oder Tastendruck. Im Kampf sind Aufbau und Herstellung gesperrt.

**Orange** warnt beim Lagerfeuer, wenn ein Linksklick ein Gesellen- oder Experten-Kit verbrauchen würde. Für das Labor reicht ein Basis-Kit. Per Rechtsklick wechselst du zwischen mitgeführten Kits. Die Warnung gilt auch, wenn der Mini automatisch auf ein höheres Kit wechselt.

**Rot** bedeutet, dass du kein Labor oder kein Lagerfeuer-Kit in der Tasche hast. Ist das bevorzugte Kit aufgebraucht, zeigt der Mini ein anderes mitgeführtes Kit an. Sobald das bevorzugte Kit wieder da ist, wählt der Mini es erneut aus. Eine Abklingzeit allein löst keine Warnung aus.

Zeige im Mini auf das **Uhrsymbol rechts neben der Menge**. Die Uhr zeigt beide Zeiten in Minuten und Sekunden, auch über eine Stunde hinaus. Oben steht die geschätzte Zeit für den ausgewählten Auftrag. Sobald die Herstellung läuft, zählt dort die Restzeit herunter. Darunter steht die Gesamtzeit aller offenen Ansätze im aktiven Reiter. Die Stückzahl bleibt im Mengenfeld. Eine Änderung im Mengenfeld ändert nur die Vorschau des Auftrags. Die Uhr löst keine Herstellung aus.

Der Mini zählt auch Ansätze mit fehlenden Zutaten. Bei selbst gebrautem Öl zählt jeder noch nötige Ansatz einmal, auch wenn er zwei Öl ergibt. Eine im Addon gestartete größere Charge zählt mit ihrer tatsächlich angeforderten Menge. Für den laufenden Ansatz zählt nur die verbleibende Zeit. Nach einem Abbruch bleibt der nicht abgeschlossene Ansatz offen. Einkauf, Laufwege, Wartezeiten und Rezeptwechsel kommen zur reinen Herstellungszeit hinzu.

TheAlchemist liest die Zeiten aus dem Spiel. Solange für ein Rezept keine Zeit verfügbar ist, verwendet der Mini Grundwerte für WoW Forever. Dabei unterscheiden sich beispielsweise [Distilled Wisdom](https://www.wowhead.com/forever/spell=17636/flask-of-distilled-wisdom) mit 25 Sekunden und [Natural Swiftness](https://www.wowhead.com/forever/spell=1293562/flask-of-natural-swiftness) mit 3 Sekunden.

**Fehlende Phiolen** zeigt für jede Sorte die noch fehlende Stückzahl aller vier Kategorien. Der Mini summiert die offenen Aufträge einschließlich Labor und selbst gebrauter Öle und zieht den verfügbaren Vorrat einmal ab. Bereits hergestellte Produkte und vorhandenes Öl reduzieren den Bedarf. Zeige auf eine Sorte, um die Aufteilung nach Kategorien zu sehen. Der Händlerkauf bezieht sich weiterhin nur auf die aktive Kategorie.

### Mit F den nächsten Auftrag starten

Bei geöffnetem Mini hat dessen sichtbare Auswahl Vorrang. Mit **F** startest du genau einen Auftrag in der angezeigten Menge. Ohne offenen Plan kannst du dafür bewusst ein Rezept im Mini auswählen oder eine Menge eintragen. Die automatisch angezeigte **1** startet nach Planende keine weitere Charge.

Ist nur das Hauptfenster sichtbar, nimmt **F** auf jedem Reiter das erste herstellbare Rezept im offenen Plan der aktiven Kategorie. Im Reiter **Herstellen** siehst du oben den nächsten Auftrag und kannst die Menge anpassen. Ist Alchemie geschlossen, versucht der erste Tastendruck nur den Beruf zu öffnen. Falls dein Client das nicht unterstützt, klicke auf **Alchemie öffnen**.

Die bisherige Belegung von **F** bleibt gespeichert und gilt wieder, sobald beide Fenster geschlossen sind oder du im Kampf bist. Beim Schreiben, in Auswahlmenüs des Mini und bei gedrückten Zusatztasten löst F keine Herstellung aus.

## Preistrends

Öffne **/alch trends** oder den Reiter **Preistrends**. Alle Produkte und AH-Zutaten der aktiven Kategorie stehen auf einer Seite. TheAlchemist merkt sich für jede Kategorie den zuletzt gewählten Artikel. Ein Klick auf das Symbol einer AH-Zutat im **Einkauf** oder **Sniper** führt direkt zu ihrem Verlauf.

### Angebotsbalken

Unter dem Preisverlauf siehst du die angebotenen Stücke mit eigener Mengenskala und gemeinsamer Zeitachse. **Blau** zeigt den Gesamtbestand. Der **grüne Abschnitt** zeigt, wie viele davon höchstens 5 % über dem günstigsten Preis liegen. Die **goldene gestrichelte Linie** markiert den 72-Stunden-Median der gewählten Datenquelle. Fahre über die Kurve oder die Balken, um die Mengen links zum jeweiligen Zeitpunkt abzulesen.

**Orange Balken** zeigen die Untergrenze eines Teilscans. Solche Messungen zählen weder für den Median noch für die Veränderung über drei Stunden. Ein Strich steht für einen fehlenden Wert, eine Null für tatsächlich null Stück. Die Minutenansicht verwendet eigene Mengen aus Zehn-Sekunden-Abschnitten der letzten Stunde. Für die Stundenansicht bleiben eigene Werte in Fünf-Minuten-Abschnitten bis zu 72 Stunden erhalten. Webdaten liefern stündliche Mengen. Frühere reine Preisbeobachtungen werden nicht in Mengen umgerechnet.

### Minuten und schnelle Preissprünge

Wähle oben links **Minuten** oder öffne **/alch kurz 5**. Die fünf Spalten zeigen die letzten **1, 5, 15, 30 und 60 Minuten**. Klicke einen Wert an, um den Artikel und das Zeitfenster für den Verlauf festzulegen. **Stunden** bringt dich zur bisherigen Ansicht mit deiner letzten Datenquelle und Zeitspanne zurück.

Mit dem Knopf **Spanne %** unten links wechselst du die Kennzahl für alle fünf Spalten.

- **Spanne %** zeigt, wie weit Hoch und Tief auseinanderlagen, bezogen auf das Tief. Steigt ein Preis von 1 g auf 1,20 g und fällt wieder auf 1 g, sind das 20 % Spanne bei 0 % Änderung.
- **Streuung %** misst, wie stark die beobachteten Preise um den Durchschnitt schwanken. Dafür teilen wir die Standardabweichung aller Messwerte durch den Mittelwert. Ein einzelner kurzer Sprung fällt hier weniger ins Gewicht als bei der Spanne.
- **Ø Preis** zeigt den mittleren Stückpreis in Gold. Jede Sekunde mit Messung zählt einmal.

**Änderung** vergleicht den ersten und letzten Preis im ausgewählten Zeitraum. **Werte** zählt die beobachteten Sekunden. Bei weniger als zwei Preisen bleiben die Schwankungswerte offen. Bewege die Maus über eine Zelle für Tief, Hoch, Streuung und den größten Sprung zwischen zwei aufeinanderfolgenden Messungen samt Uhrzeit und Zeitabstand. Auf der Kurve siehst du die einzelnen Preise mit Sekundenangabe. Bei mehr als 60 Sekunden Pause wird die Linie unterbrochen.

Die Minutenansicht verwendet nur eigene AH-Messungen von TheAlchemist, einschließlich der Sniper-Scans. Das Addon merkt sich je Artikel und Serversekunde den letzten gültigen Preis der vergangenen Stunde. Das Öffnen der Ansicht startet keine AH-Abfrage. Beim Update können nur noch vorhandene ältere Messpunkte übernommen werden. Webpreise, manuelle Preise und leere Suchergebnisse füllen keine Lücken. Der Tiefpreisfilter gilt auch hier. Mit **Filter aus** kannst du die gemessenen Minima prüfen.

**Im laufenden Sniper** kannst du die Maus über **AH-Preis** oder **Referenz** halten. Ab zwei Messungen siehst du dort die aktualisierte 5-Minuten-Spanne mit Tief, Hoch und Anzahl. Beim Wechsel aus dem Sniper-Reiter endet der laufende Scan wie bisher.

Die Kostenkurve im Minutenmodus richtet sich nach den gemessenen Produktpreisen. Pro Zutat gilt der zeitlich nächste eigene Scan bis zu 60 Sekunden davor oder 15 Sekunden danach. Fehlen Preise, bleibt die Kostenkurve an dieser Stelle offen. Der Vergleich mit 3, 6 und 9 Stunden vorher verwendet die eigenen Fünf-Minuten-Werte. Realisierte Gewinne zählen innerhalb des gewählten Minutenfensters.

### Stunden und langfristiger Vergleich

1. Die Tabelle zeigt den letzten Trendpreis in Gold, sein Alter und die arithmetischen Mittelwerte über **3, 6, 12, 24 und 72 Stunden**.
2. Klicke auf einen Spaltenkopf wie **Ø 6 h** oder direkt auf einen Wert in der Tabelle. Die markierte Spalte bestimmt den Vergleichszeitraum für alle Artikel. Die Prozentzahl vergleicht den letzten Preis mit diesem Mittelwert. Bei 0,90 g und einem Mittel von 1,00 g erscheint −10 %. **Werte** zählt die verfügbaren Messpunkte in diesem Zeitraum.
3. Die Kurve reicht vom ersten bis zum letzten Messpunkt. Violette Flächen markieren die tägliche **Raid-Einkaufszeit von 16 bis 20 Uhr** in deiner Ortszeit. Bei Produkten zeigt die goldene Linie die Herstellungskosten, bei Zutaten den Mittelwert. Fahre mit der Maus über die Kurve für Uhrzeit, Quelle und Preis. Jadegrün markiert eigene Werte, Blau die Webdaten und Rot auffällige oder ersetzte Tiefpreise. Eine Lücke von mindestens einer fehlenden Kalenderstunde unterbricht die Stundenkurve. Bei den eigenen Fünf-Minuten-Werten trennen mehr als 35 Minuten die Linie.
4. **Artikel prüfen** fragt im AH nur den ausgewählten Artikel ab. **Scannen** aktualisiert die oben gewählte Auswahl. Der Sniper trägt seine eigenen Preischecks ebenfalls ein. Das Anzeigen der Trends löst keine zusätzliche Suche aus.

### Filter für vereinzelte Tiefpreise

**Filter an** ist die Voreinstellung. Der Trend übernimmt den günstigsten Preis. Er wechselt nur zur zweiten tatsächlich angebotenen Preisstufe, wenn alle folgenden Bedingungen erfüllt sind.

- Der niedrigste Preis liegt mindestens 15 % unter der zweiten Stufe.
- Auf der ersten Stufe stehen höchstens fünf Stück und zugleich höchstens 1 % des Angebots.
- Weitere Daten stützen Stufe zwei. Der Preis am unteren Zehntel der verfügbaren Stücke liegt zwischen Stufe zwei und höchstens 15 % darüber. Fehlt diese Angabe, reicht ein zeitlicher Vergleich mit mindestens drei früheren Messungen, deren Median höchstens 10 % von der zweiten Stufe abweicht, bezogen auf den Median.
- Der Tiefpreis war zuletzt unüblich. Wenn der Median der früheren Messungen höchstens 5 % über dem Tiefpreis liegt, bleibt der Tiefpreis erhalten.

Für den zeitlichen Vergleich zählen mindestens drei belegte Fünf-Minuten-Blöcke innerhalb der vorangegangenen 30 Minuten bei eigenen Scans oder mindestens drei Webmessungen der vorangegangenen sechs Stunden. Der Median dient nur der Prüfung. Lässt sich eine Ausnahme nicht belegen, bleibt das Minimum stehen. Eigene Teilscans und alte Daten ohne Preisstufen bleiben unverändert.

Am 14.12. um 15:03 Uhr standen beispielsweise 5 von 649 Schwarzen Lotus für 4,8992 g im AH. Die zweite Stufe lag bei 14,8992 g. Forever AH meldete für das untere Zehntel 14,8999 g. Im Diagramm steht deshalb 14,8992 g. Ob der Verkäufer absichtlich andere unterbieten wollte, lässt sich daraus nicht ableiten.

Fahre über einen ersetzten Punkt, um beide Preise und die Menge zu sehen. Ein Stern im Kostenvergleich kennzeichnet die Verwendung der zweiten Stufe bei Zutaten. **Filter aus** zeigt die ursprünglichen Messungen. Der Schalter betrifft die Trends samt Mittelwerten, Herstellungskosten und Gewinnvergleichen. Er ändert weder die aktuellen Kaufangebote noch deine Preislimits, die Übersicht oder gebuchte Gewinne.

### Automatische Skala

Ein **roter Strich am oberen oder unteren Rand** markiert einen Preis außerhalb der Skala. Fahre mit der Maus darüber, um Preis und Messzeit zu sehen. **Alle Werte** zeigt die volle Spanne. **Auto-Skala** stellt die automatische Ansicht wieder her. Beim Wechsel von Artikel, Zeitraum oder Datenquelle startet wieder die automatische Ansicht.

Die Automatik prüft je Kurve den niedrigsten und den höchsten Wert im sichtbaren Zeitraum. Ein Extremwert bleibt für die Skala außen vor, wenn sein Abstand zum nächstgelegenen Wert mehr als 15 % dieses Nachbarwerts beträgt und größer als die gesamte Spanne zwischen dem zweitniedrigsten und zweithöchsten Wert ist. Bei drei Messungen muss der Abstand mehr als doppelt so groß wie der andere sein. Bei nur ein oder zwei Werten bleibt die volle Skala erhalten. Wiederholte Tiefs und Hochs bleiben sichtbar.

Bei Produkten werden Marktpreis und Rezeptkosten getrennt geprüft und anschließend gemeinsam skaliert. Außerhalb der Skala liegende Werte werden nicht mit den Nachbarpunkten verbunden. Messwerte, Mittelwerte, Gewinne und Sniper-Limits bleiben unverändert. Liegt der Mittelwert außerhalb der Skala, ist er weiterhin als Zahl ablesbar.

### Kosten und Gewinn je Stück

Klicke in **Preistrends** auf ein Produkt. Beide Kurven haben dieselbe Goldskala. Der Marktpreis ist der angebotene Brutto-Stückpreis. Die goldene Kurve zeigt, was die Zutaten für ein Stück zum jeweiligen Zeitpunkt gekostet hätten. Die Mittelwerte über dem Diagramm berücksichtigen jeweils alle verfügbaren Punkte der betreffenden Kurve.

Fahre mit der Maus über einen Punkt. **Gewinn je Stück** verwendet den angezeigten Marktpreis abzüglich der eingestellten AH-Gebühr. Von diesem Nettoerlös gehen wahlweise die gleichzeitigen Materialkosten oder die Kosten **3, 6 und 9 Stunden vorher** ab. Der Verkaufszeitpunkt bleibt dabei fest. Auch mit der 3-Stunden-Ansicht kannst du bis zu 9 Stunden zurückblicken, soweit die letzten 72 Stunden Daten enthalten.

- **Messzeit** zeigt die Uhrzeit der Zutatenpreise, bei verschiedenen Scans die erste und letzte Messung. Die Webansicht verwendet die betreffende Uhrstunde. Eigene Messungen dürfen beim gemeinsamen Scan bis zu einer Minute nach dem Produktpreis folgen. In **Nur AH** zählen ältere Zutatenwerte bis zu fünf Minuten zurück. **AH + Web** berücksichtigt auch frühere eigene Werte derselben Stunde und ergänzt fehlende Zutaten aus deren Webmessung.
- **Kosten inkl. Phiolen** berücksichtigt je Rezept die verbrauchten Mengen. Für Titans zählen auch die drei Aale und drei verbleiten Phiolen für sechs selbst hergestellte Öle. Für den gesamten Zeitraum gilt der heutige Phiolenpreis aus der Kalkulation einschließlich der erkannten Rabatte oder einer manuellen Vorgabe. Ein Labor, Vorräte und die Planmenge ändern die Kurve nicht.
- **~** kennzeichnet Näherungen. Webdaten und ältere Messungen liefern keinen vollständigen Preisverlauf aller Angebotsstufen. Neue eigene Scans speichern zusätzlich die Kosten der Rezeptmenge über die erfassten Preisstufen. Bei einem bestätigten Tiefpreis werden die Kosten auch für die verbleibenden Angebote ab Stufe zwei berechnet. Auch Teilscans und vereinfachte Stapelberechnungen sind markiert. Ist eine Menge nachweislich zu klein oder fehlt eine Zutat, bleibt die Rechnung offen. Eine reine Kostenmessung ohne Produktangebot liefert keinen hypothetischen Gewinn.
- **Realisiert** zeigt den tatsächlichen Gewinn aus dem Verkaufsbuch für die markierte Buchungsstunde und für das gewählte Zeitfenster, jeweils je verkauftem Stück und insgesamt. Maßgeblich sind der Nettoerlös und die belegten FIFO-Kosten oder bestätigte Korrekturen. Die Gebühr ist bereits abgezogen. Geschätzte, offene und ausgeschlossene Buchungen zählen nicht zum Gewinn. Bei AH-Post gilt die geschätzte Eingangsstunde der Zahlung, bei manuellen Einträgen die Eingabezeit. Mehrere Messpunkte derselben Stunde zeigen dieselben Buchungen. Der Gesamtwert zählt jede Buchung nur einmal.

### Eigene Scans und Nachtpreise

Unter **Stunden** schaltet der Quellenknopf unten links zwischen drei Ansichten um. Der Tooltip zeigt Markt und Zeit der letzten Webmessung. Für einen Mittelwert zeigt der Tooltip auch die Zahl der Quellenvergleiche.

- **AH + Web** nimmt den letzten eigenen Messwert je belegter UTC-Kalenderstunde. Für Stunden ohne eigenen Preis ergänzt die Ansicht den Webwert. So wiegt eine Stunde mit vielen Scans genauso viel wie eine Nachtstunde mit einer Momentaufnahme. Für kurze Preisspitzen wähle **Minuten**.
- **Nur AH** zeigt wie bisher den jeweils letzten eigenen Stückpreis pro Fünf-Minuten-Block. **Leer** kennzeichnet eine Abfrage ohne Angebot.
- **Nur Web** zeigt die stündlichen Preise mit der gewählten Filtereinstellung. Beide Stundenansichten lassen fehlende Stunden offen. Das Zeitfenster endet zum aktuellen Zeitpunkt. Die Randstunden können anteilig erfasst sein.

Der mitgelieferte Datenbestand gilt für **WoW Forever · EU Normal · Allianz · AH 111**. Historische Mindestpreise sind Momentaufnahmen in Kupfer je Stück. Der Bestand zu diesem Preis kann sehr klein sein. In anderen Märkten und nach Ablauf aller Webwerte steht nur die lokale Ansicht bereit. Die Daten sind von Live-Angeboten, Kalkulation, realisierten Umsätzen und dem Sieben-Tage-Median des Snipers getrennt.

Die Quellen [Auction House von TK.GG](https://auctionhouse.tk.gg/data/) und [Forever AH](https://forever-ah.com/api/) beruhen beide auf der Blizzard Battle.net API. Bei identischen Zeitstempeln müssen Stückpreis, verfügbarer Bestand und Auktionszahl übereinstimmen. Fehlt die Gegenprobe, können unauffällige TK.GG-Werte eingehen. Bei einem Widerspruch bleibt der Zeitpunkt offen. Preise unter 70 % der zweiten Preisstufe oder außerhalb von 60 bis 180 % des Medians der umliegenden Messungen benötigen eine Gegenprobe und werden rot markiert.

Die Datei **WebPrices.lua** wird beim Laden des Addons eingelesen. Der getrennte Windows-Aktualisierer berücksichtigt alle 47 AH-Artikel und ersetzt im Addon nur diese Datendatei. Nach Erstinstallation WoW einmal vollständig neu starten. Für weitere Preisupdates genügt im laufenden Spiel **/reload**. Das ZIP enthält eine Momentaufnahme. Die Windows-Aufgabe und der Aktualisierer befinden sich außerhalb des Addons.

## Alchemy Lab mit einplanen

Trage in der **Übersicht** unter **Flasks** in der letzten Zeile **Alchemy Lab** die Anzahl der Labore ein, die du zusätzlich herstellen möchtest. Der Startwert ist 0. Die Zahl gilt für neue Herstellung, bereits fertige Labore in den Taschen mindern diese Stückzahl nicht. Wie bei den Flasks lässt sich das Rezept auch direkt aus Alchemie übernehmen.

Ein [Alchemy Laboratory](https://www.wowhead.com/forever/spell=1263078/alchemy-laboratory) benötigt Alchemie 300, 1 Lich’s Index Finger, 2 Dreamfoil und 1 Crystal Vial. Der Einkauf addiert die Zutaten, berücksichtigt die gewählte Vorratseinstellung und bestellt Phiolen zusammen in ganzen Packungen. Bei 1 Supreme Power und 1 Labor sind vor Bestandsabzug insgesamt 22 Dreamfoil und 2 Crystal Vials einzuplanen.

**Flasks gesamt** summiert nur die vier Flask-Sorten. Für das Labor erscheinen eigene Stückkosten, Zielwerte, Verkaufspreise, Break-even und Gewinne. Im Plan belegen die übrigen Produkte zuerst die benötigten Preisstufen. Das Labor wird separat mit dem verbleibenden Angebot bewertet. Bei unteilbaren Stapeln kann ein gemeinsam optimierter Einkauf günstiger ausfallen als die getrennte Kalkulation. Ein fehlender Laborpreis lässt die Flask-Rechnung unverändert. Im Rezeptbaum zeigt **1 Labor** die Herstellung für sich allein, **Plan** die zusätzlichen Labore neben den Flasks.

Über **Herstellen** kannst du das gelernte Laborrezept direkt aufrufen. Gebuchte Laborverkäufe zählen sowohl zum Gewinn der Kategorie **Flasks** als auch zum **Gesamtgewinn · Alchemie**. Wähle im Reiter **Verkäufe** oben links **Alchemy Lab**, um nur die Laborbelege zu sehen.

## Direkt in TheAlchemist herstellen

1. Wähle links die Kategorie und öffne **/alch herstellen** oder den Reiter **Herstellen**. Stonescale Oil findest du bei **Flasks**, Shadow Oil bei **Protections**.
2. Klicke neben deinem Rezept auf **Alchemie öffnen**. Wenn Alchemie bereits offen ist, kannst du sofort herstellen. Lass das Berufsfenster im Hintergrund geöffnet. TheAlchemist sucht das Rezept bei jedem Start selbst.
3. Prüfe **Ansätze** und **Ergebnis**. Die jadegrün angezeigte Menge richtet sich nach dem restlichen Plan und den Zutaten in deinen Taschen. Ohne offenen Plan wird ein Ansatz vorgeschlagen, sofern möglich. Du kannst eine eigene Anzahl eintragen und mit Enter bestätigen. Leeren und Enter stellen die Automatik wieder her.
4. Klicke auf die angezeigte Menge, etwa **3 × herstellen**. WoW führt den Auftrag für genau dieses Rezept aus. Für Titans zuerst das fehlende Öl herstellen. Drei Ansätze ergeben sechs Öl für eine Flask. Sobald das Öl in der Tasche liegt, aktualisiert sich die Titans-Zeile.

**Möglich** zählt Ansätze aus deinen Taschen. Vorgemerkte Einkäufe gelten erst nach Abholung. Bei gemeinsam genutzten Zutaten wird jede Zeile einzeln berechnet. Die angezeigte Menge kann sich deshalb nach einer anderen Herstellung ändern. Jeder bestätigte Ansatz aktualisiert Plan und Kosten des hergestellten Rezepts, auch wenn du inzwischen die Kategorie gewechselt hast. Bei einer Unterbrechung bleiben die übrigen Ansätze offen.

Ist ein Rezept nicht verfügbar, prüfe die fehlenden Zutaten, deine erlernten Rezepte, die Filter im Berufsfenster und den benötigten Standort. Falls das Alchemiefenster geschlossen bleibt, erscheint oben **Berufsfenster öffnen** als zweiter Zugangsweg. Im Kampf ist die Herstellung gesperrt.

## In zwei Minuten zum ersten Einkauf

1. Öffne **/alch plan**, wähle links die Kategorie und trage die Mengen ein. Alternativ wählst du in Alchemie ein unterstütztes Produkt und klickst am oberen Fensterrand auf **TheAlchemist**, dann im Einkauf auf **Rezept übernehmen**. **Übernehmen** öffnet die zugehörige Kategorie. **Nur diese Sorte** setzt die übrigen Planmengen und deren Fortschritt ausschließlich in dieser Kategorie auf 0.
2. Wähle im Reiter **Einkauf**, ob deine eigenen Materialien zählen. Planst du mehrere Einkäufe vor dem Abholen der Post, wähle **Post · Dieser Reiter**. Prüfe die blau markierten Zielpreise in Gold pro Stück. Im Feld **Ø aktuell** kannst du einen Stückpreis fixieren. Enter bestätigt, Esc verwirft. Löschen und Enter stellen die Automatik wieder her.
3. Klicke **Einkauf starten**. Bei geöffnetem AH startet damit der Sniper. Außerhalb des AH bereitest du den Einkauf vor. Wenn Auctionator aktiv ist, erhält er die temporäre Liste **TheAlchemist - Bedarf** mit Mengen und verfügbaren Preisgrenzen.
4. Falls du das AH erst jetzt öffnest, klicke dort auf **Sniper starten**. Im Reiter **Sniper** kannst du unten den **Globalen Abschlag** eintragen. Drücke Enter. Prüfe im Trefferbalken die Menge und die Summe. Sobald **Leertaste · Sofortkauf** erscheint, gibt ein Tastendruck den angezeigten Kauf frei. **Prüfen** öffnet die gesonderte Preisprüfung.
5. Öffne den Briefkasten zum Einlesen der AH-Belege. Warte bei vielen Briefen auf das Nachladen. Besuche einen Alchemiehändler und klicke nach Prüfung der angezeigten Mengen auf **Phiolen kaufen**. Stelle bei Bedarf zuerst die Öle und dann die Produkte her. **Einkauf beenden** stoppt die Überwachung.

Die Zahl auf dem TheAlchemist-Knopf zeigt, wie viele Zutatenarten der aktiven Kategorie noch fehlen, einschließlich Phiolen.

## Was wird berechnet?

| Flasks und Labor | Zutaten je Stück |
| --- | --- |
| Titans | 20 Gromsblood, 6 Stonescale Oil, 1 Black Lotus, 1 Crystal Vial |
| Supreme Power | 20 Dreamfoil, 6 Mountain Silversage, 1 Black Lotus, 1 Crystal Vial |
| Distilled Wisdom | 20 Dreamfoil, 6 Icecap, 1 Black Lotus, 1 Crystal Vial |
| Natural Swiftness | 18 Marefoil, 6 Icecap, 1 Death Lotus, 1 Imbued Vial |
| Alchemy Lab | 1 Lich’s Index Finger, 2 Dreamfoil, 1 Crystal Vial |

Ein Ansatz aus 1 Stonescale Eel und 1 Leaded Vial ergibt 2 Stonescale Oil. Für 3 Titans ohne Vorrat brauchst du 18 Öl, also 9 Aale und 9 Leaded Vials. Sind bereits 5 Öl in der Tasche, bleiben 7 Ansätze. Unvollständige Ansätze werden aufgerundet.

**Shadow Oil** wird für Greater Shadow Protection benötigt. Im Rezeptbaum wechselt der Ölknopf zwischen **Auto**, **Brauen** und **Kaufen**. Auto vergleicht den Kauf mit ganzen Ölansätzen und kann beides kombinieren. Ein Ansatz aus 4 Fadeleaf, 4 Grave Moss und 1 Leaded Vial ergibt 2 Öl. Überschüssiges Öl verbleibt im Bestand. Fehlt dir das Rezept, wähle **Kaufen**.

Die **Übersicht** bewertet die geplante Herstellung der aktiven Kategorie einschließlich eigener Materialien. Du siehst je Sorte aktuelle Preise und Zielpreise, Kosten, AH-Abzug, Gewinn pro Stück und Gesamtgewinn. Die AH-Taste wechselt für die Planung zwischen 5 % und 15 %. Die Rechnung erfolgt in Kupfer. Der Break-even ist der kleinste Bruttopreis, der nach dem abgerundeten AH-Abzug die Herstellungskosten deckt. Zeige auf den Wert, um die nötige Verkaufsmenge pro Charge zu sehen.

### Wie belastbar sind die Einkaufskosten?

Fahre in der Übersicht mit der Maus über **Kosten**, um die Preisgrundlage jeder Zutat zu prüfen. Bei Planmenge 0 zeigt die Vorschau die Kosten für ein Stück.

- **Ohne Zusatz** liegen für die benötigte Menge passende Angebotsstufen und bestätigte Händlerpreise vor. Die Angebote waren zum Scanzeitpunkt verfügbar und sind nicht reserviert.
- **`~` vor dem Betrag** kennzeichnet geschätzte Einkaufskosten. Schon eine Zutat mit einem Einzelpreis ohne Preisstaffeln, einer manuellen Vorgabe, einem Zielpreis, einem Auctionator-Wert oder **AH zuletzt** genügt. Dasselbe gilt bei mindestens fünf Minuten alten AH-Scans, Teilscans mit ausreichender Menge, Restangeboten nach einem Kauf, Näherungen für ganze Stapel und unbestätigten Phiolenpreisen.
- **`–`** bedeutet, dass ein Preis fehlt oder die erfassten Angebote die benötigte Menge nicht decken. Scanne erneut oder trage einen Stückpreis ein. Ein eigener Preis ergibt eine Schätzung.

### Rezeptbaum und Preisstaffeln

Klicke in **Übersicht** oder **Herstellen** auf den Namen oder das Symbol eines Produkts. **1 Stück**, **1 Flask** oder **1 Labor** zeigt die Einzelkalkulation mit Mengen, Stückpreisen und Kosten je Zutat. Bei Titans verzweigt das Öl in Aale und Leaded Vials. **Plan** zeigt die Kosten dieser Sorte im Plan der aktiven Kategorie. Gemeinsame Zutaten werden einmal für alle Sorten zusammen kalkuliert und anteilig verteilt. Dadurch kann sich der Preis pro Stück zwischen beiden Ansichten unterscheiden.

Nach einem Scan berücksichtigt TheAlchemist die günstigsten verfügbaren Mengen. Wenn 5 Dreamfoil je 0,50 g und die nächsten 15 je 0,70 g kosten, ergibt das 13 g für 20 Stück und im Schnitt 0,65 g. Der Einkauf berechnet diese Staffel nur für die Fehlmenge. Fahre mit der Maus über das Preisfeld oder die Zutatenkarte für die Aufschlüsselung. Bei unzureichendem Angebot bleibt der Gesamtpreis offen. Ein neuer Scan lädt weitere Angebote für den aktuellen Plan nach. Manuelle Preise, Vorlagen und reine Auctionator-Verlaufswerte sind Stückpreise ohne Mengeninformation.

Unteilbare Auktionen werden als ganze Stapel bewertet. Die Einkaufsliste zeigt den zu zahlenden Betrag, die Herstellung den anteiligen Verbrauch. Bei sehr großen Stapelmärkten zeigt **AH ca.** eine Näherung anhand günstiger Stückpreise. Die Werte beruhen auf den geladenen Angeboten des letzten Scans.

### Eigene Materialien

- **Eigene Materialien an** zieht alle vorhandenen Zutaten einschließlich fertigem Öl und Phiolen ab. Das ist die Voreinstellung.
- **Eigene Materialien aus** reserviert rechnerisch den Vorrat beim Umschalten. Neue Zugänge, abgeholte Einkäufe und frisch gebrautes Öl zählen weiter. Das gilt auch für den Sniper, Auctionator und den Phiolenknopf. Die Spalte **Tasche** zeigt die reale Stückzahl. Der Tooltip nennt die Reserve. Sie sperrt keine Gegenstände im Spiel. Die Herstellung kann alle tatsächlich verfügbaren Zutaten nutzen.
- **Neuer Einkauf** setzt nur den Herstellungsfortschritt der aktiven Kategorie zurück. Ist die Anrechnung ausgeschaltet, wird ihr aktueller Zutatenvorrat neu reserviert. Die Gewinnrechnung bewertet weiterhin alle verbrauchten Zutaten.

### Noch nicht abgeholte AH-Käufe

Im **Einkauf** regelt der Schalter **Post** unabhängig von den Taschen, welche bestätigten Einkäufe für Einkaufsliste, Auctionator und Sniper zählen. Der Modus bleibt pro Charakter gespeichert. Beim Umschalten bleiben die Vormerkungen erhalten.

- **Post · Alle Reiter** ist die Voreinstellung. Jeder Reiter berücksichtigt alle passenden Käufe.
- **Post · Dieser Reiter** rechnet jeden Kauf der beim Bestätigen gewählten Kategorie an. Hast du 20 Traumblatt für Elixiere gekauft, bleiben beim Wechsel zu Potions alle 24 dort benötigten Traumblatt offen. Die für Potions gekauften Mengen zählen sofort für diesen Reiter.

Zeige im Einkauf auf die Mengen einer Zutat, um die Aufteilung zu prüfen. Bei externen Käufen außerhalb der passenden Kategorie erkennt das Addon eine eindeutige Verwendung automatisch. Mehrdeutige Käufe zählen dann nur bei **Alle Reiter**.

Die Vormerkungen gelten bis zum Ausloggen oder **/reload**. Danach zuerst die Post abholen. Sobald Zutaten in den Taschen ankommen, greift die Einstellung **Eigene Materialien**. Bei mehreren Vormerkungen derselben Zutat reduziert ein Taschenzugang zuerst die älteste. Das Spiel liefert dabei keine Kaufnummer. Bei einer falschen Zuordnung hilft **Unterwegs leeren** im Sniper. Im getrennten Modus löscht der Knopf nur die Vormerkungen der aktiven Kategorie, im gemeinsamen Modus alle Vormerkungen für deren Zutaten. Die Belege bleiben erhalten.

### Phiolen beim Händler kaufen

Öffne einen passenden Händler. Bei offenem Bedarf in der aktiven Kategorie erscheint die Einkaufsleiste auch bei geschlossenem Hauptfenster. Sie zeigt die Sorten, Stückzahlen, Packungen und den Gesamtpreis. **Phiolen kaufen gibt mit einem Klick Gold aus.** Der Knopf kauft die angezeigten Mengen zum tatsächlichen Händlerpreis. Bei 7 fehlenden Phiolen und einer Packungsgröße von 5 sind das 10 Stück. In die Herstellung gehen nur die 7 verbrauchten Stück ein.

Fehlt die Leiste, klicke beim Händler auf **Einkauf → Phiolen prüfen**. TheAlchemist liest die Angebote erneut und öffnet die Leiste bei Bedarf. Die Statuszeile zeigt dir auch, wenn alle Phiolen vorhanden sind oder kein Auftrag mehr offen ist. Die Prüfung selbst kauft nichts. Bereits vorhandenes Öl reduziert den Bedarf an Phiolen für die Ölherstellung.

**Ein normaler Taschenplatz bleibt frei.** TheAlchemist nutzt zuerst Platz in angebrochenen Stapeln und verteilt die übrigen freien Plätze auf alle benötigten Sorten. Bei nur einem freien Platz kannst du noch ganze Packungen kaufen, die in vorhandene Stapel passen. Ist die Tasche voll oder die Kapazität unbekannt, bleibt der Kauf gesperrt.

Bei Platzmangel, fehlenden Sorten, begrenztem Angebot oder mehr als 15 Stapelkäufen pro Klick steht **Teilkauf** am Knopf. Der Tooltip zeigt freie Plätze und offene Sorten. Ändert sich die kaufbare Menge oder der Preis vor dem Klick, prüfe die aktualisierte Vorschau. Für den Rest ist ein weiterer Klick nötig.

Für die Vorschau gelten [Maria Lumeres Grundpreise in Sturmwind](https://shokadezz.com/wow-forever/npcs/maria-lumere-1313) je fünf Stück. Leaded Vials kosten 2 Silber, Crystal Vials 25 Silber und Imbued Vials 3 Gold. TheAlchemist liest [Sturmwind-Ruf ab Wohlwollend mit 10 % Rabatt](https://raiddex.com/en/wow-forever/guides/reputation-quartermasters) und das Legacy-Talent [Feilschen mit 5 oder 10 %](https://www.wowhead.com/forever/guide/legacy-system-overview-rewards). Die Schätzung wendet den zweiten Rabatt auf den reduzierten Betrag an. Das ergibt bei vollem Ausbau [19 % Gesamtrabatt laut einem Spielertest](https://www.wowhead.com/forever/spell=1225459/bartering).

Unbekannte Rabatte bleiben in der Vorschau unberücksichtigt. Klicke im **Einkauf** oder im Rezeptbaum unten auf die Rufzeile, um zwischen Auto und Rang 0, 1 oder 2 zu wechseln. Die Preisquelle zeigt an, ob ein Händlerpreis gemessen oder geschätzt wurde. Ein manuell fixierter Preis bleibt für die Rechnung gültig. Für den Kauf zählt stets der [aktuelle Händlerpreis samt Packungsgröße](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua#L665-L686). Darin sind Rabatte bereits enthalten.

## Integrierter Sniper

Das Hauptfenster öffnet sich automatisch im Auktionshaus. **Im AH öffnen** oder **/alch auto** schaltet das ein und aus. Beim Verlassen des AH, bei einem Kauf und beim Wechsel zu Auctionator bleibt das Fenster offen. Schließe es über **X**, die Minikarten-Phiole oder **/alch**. Ziehe die Kopfzeile zum Verschieben. **Größe** wechselt zwischen 100, 85 und 70 Prozent. Deine Auswahl wird pro Charakter gespeichert.

Der Sniper ist bei jedem neuen AH-Besuch ausgeschaltet. Das gilt auch bei bestehenden Charakteren und einer offenen Einkaufsliste. **Sniper starten** überwacht die fehlenden AH-Zutaten der aktiven Kategorie. Die Einkaufsliste bestimmt die Menge. Er benötigt weder Forever Auction Sniper noch Auctionator. Das separate Addon Forever Auction Sniper kann in der Charakterauswahl deaktiviert werden.

### Festpreis oder Prozent

Trage unten unter **Globaler Abschlag** beispielsweise **10** oder **−10 %** ein und drücke Enter. Alle Zutaten ohne Ausnahme übernehmen den Wert. Die Eingabe wechselt den Standard von Auto oder Fest auf Prozent. Beides bleibt aktiv. **Standard** schaltet die gemeinsame Regel um.

Trage einen abweichenden Prozentwert in einer einzelnen Zeile ein, um eine Ausnahme zu speichern. Goldene Zahlen markieren eigene Abschläge, goldener Hintergrund markiert eigene Modi. **Feld leeren und Enter** übernimmt wieder den globalen Abschlag. **Rechtsklick auf den Modus** setzt die gesamte Zeile auf die Vorgabe zurück. **Ausnahmen löschen** setzt nach Rückfrage die Zeilen der aktiven Kategorie zurück. Bei gemeinsam genutzten Zutaten gilt die Änderung überall. Zielpreise bleiben erhalten.

| Regel | Wie ein Treffer entsteht | Beispiel bei 1,00 g Referenz |
| --- | --- | --- |
| Fest | Angebot höchstens so teuer wie der Zielpreis oder ersatzweise der manuell fixierte Preis | Bei 0,85 g Festpreis bis 0,85 g |
| Prozent | Angebot mindestens um den gewählten Abschlag günstiger als die Referenz | Bei 10 % bis 0,90 g |
| Beides | Beide Bedingungen müssen erfüllt sein | Bei 0,85 g Festpreis und 10 % bis 0,85 g |

- Für einen Abschlag von 10 % gib **10** oder **-10 %** ein. Möglich sind 0 bis 99,9 %. Die Spalte **Limit** zeigt die wirksame Grenze pro Stück in Gold, auf volle Kupfer abgerundet. **Rabatt** vergleicht den Live-Preis mit der Referenz.
- Bei der ersten Einrichtung verwenden Artikel mit bestehendem Ziel oder festem Preis in Auto den Modus Fest. Die übrigen starten mit 10 % Abschlag. Ein Klick auf den Modus wechselt die Zeilenregel. Ein eigener Abschlag wechselt von Fest zu Prozent. Ein eingetragener Festpreis wechselt von Prozent zu Fest. Im Modus Beides bleiben beide Felder aktiv.
- Die Festpreise entsprechen den Zielen im Einkauf. Im Modus Prozent bleiben sie in deiner Zielkalkulation erhalten. Festpreis 0 schließt den Artikel in Fest und Beides aus. Bei fehlender Grenze gibt es keinen Treffer. Das gilt bei Beides auch, wenn nur eine der beiden Grenzen fehlt.

### Woher kommt die Referenz?

Der Sniper nimmt den Median der eigenen AH-Messungen der letzten sieben Tage. Pro Artikel fließt höchstens eine Messung je 30 Minuten ein. Wenn noch kein eigener Verlauf vorliegt, kann ein höchstens zwei Tage alter Auctionator-Preis einspringen. Fehlt auch dieser, wird der erste aktuelle AH-Preis zum Vergleichswert. Ein prozentualer Treffer ist dann erst bei einer späteren Abfrage möglich. Die Referenz bleibt für den AH-Besuch konstant. Beim nächsten Besuch wird sie neu berechnet. Zeige mit der Maus auf **Referenz** für Quelle und letzten Preischeck, auf **Zutat** für Bedarf, Taschen und unterwegs befindliche Käufe.

### Scannen und kaufen

- Der Sniper prüft fehlende Zutaten bei geöffnetem AH und sichtbarem Reiter **Sniper**. Sobald du den Reiter verlässt, das Addon-Fenster ausblendest oder das AH schließt, endet die Überwachung. Bei der Rückkehr bleibt der Sniper aus, bis du ihn wieder startest. **Jetzt prüfen** startet einen einzelnen Durchlauf. Manuelle Preisabfragen in den anderen Reitern bleiben möglich. Bei anderen aktiven AH-Suchen oder Käufen wartet der Sniper.
- **Takt 1 s** ist die Voreinstellung. Mit Links- oder Rechtsklick wechselst du zwischen 1, 2, 3, 5, 10, 15, 30, 45 und 60 Sekunden. Die Zeit zählt ab dem Start einer Runde. Bei längeren Runden kann die nächste direkt anschließen.
- Die Abfragen laufen nacheinander. TheAlchemist plant höchstens 90 Suchanfragen in 60 Sekunden ein und berücksichtigt dabei beobachtete Suchen anderer Addons. Die [WoW-Forever-API](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua#L976-L993) erlaubt 100. Bei drei Zutaten und kurzen Antwortzeiten dauert eine Runde rund zwei Sekunden. Weitere Angebotsseiten, das AH-Limit oder langsame Antworten verlängern die Wartezeit. Über der Liste siehst du den aktuellen Artikel oder den Grund für die Pause.
- Ein grüner Treffer setzt ein gültiges Angebot aus diesem AH-Besuch voraus, das höchstens 90 Sekunden alt ist. Der Direktkauf ist auf den offenen Bedarf und die günstigste Preisstufe begrenzt. Bei einem neuen oder günstigeren Treffer ertönt ein Dreiklang über den WoW-Masterkanal. **Testton** spielt ihn einmal ab. **Ton an/aus** steuert die automatischen Hinweise.
- Die Trefferzeile springt zum neuesten Treffer und zeigt Artikel, Menge, Stückpreis und Summe. Die Pfeile wechseln zwischen Angeboten. Bei Platzmangel erscheint die Zeile oberhalb des Fensters. Bei **Geändert** die Maus kurz vom Knopf bewegen und das neue Angebot prüfen.
- **Sofort kaufen** kann mit einem Klick Gold ausgeben. Das Auktionshaus muss geöffnet sein. Der Klick funktioniert auf jedem TheAlchemist-Reiter. Für Kräuter fragt TheAlchemist den verbindlichen Preis an und schickt den Kauf nur bei identischem Stück- und Gesamtpreis ab. Bei Einzelauktionen gilt der Klick für genau den angezeigten ganzen Stapel. Ein Treffer allein löst keinen Kauf aus.
- Bei einem Preiswechsel zeigt die Fußzeile den alten und den neuen Preis. Selbst wenn die nächste Preisstufe unter deinem Limit liegt, ist ein neuer Klick nötig. Der aktive Sniper prüft die betroffene Zutat bevorzugt nach. Bei einem unklaren Kaufstatus zuerst den Briefkasten prüfen.
- Die **Leertaste** gibt nur im aktiven, sichtbaren Sniper den angezeigten Kauf frei. Bei pausiertem oder ausgeschaltetem Sniper bleibt der Tastenkauf auch bei einer Einzelprüfung gesperrt. Wenn du den Reiter während der Preisprüfung verlässt, verfällt die Freigabe. Bereits ans AH gesendete Käufe bleiben verbindlich. Für einen weiteren Kauf die Taste loslassen und erneut drücken. Bei Texteingaben, im Kampf und bei weiteren Dialogen ist der Tastenkauf gesperrt. Die gespeicherte Tastenbelegung bleibt erhalten. Bei **Leertaste belegt** nutzt ein anderes Addon die Taste, etwa Forever Auction Sniper. Dann per Maus kaufen.
- **Prüfen** im Trefferbalken oder **Kauf prüfen** in der Tabelle fragt den verbindlichen Preis an. Das allein gibt kein Gold aus. Nach der Antwort erscheint **Kauf bestätigen**. Wenn der Dialog **Leertaste** anzeigt, kannst du schon während der Prüfung per Tastendruck den angezeigten Betrag freigeben. Die laufende Anfrage wird dafür weiterverwendet. Bei **AH noch belegt** ist keine Anfrage rausgegangen. Dann erneut drücken. Abbrechen oder Schließen verwirft eine noch offene Anfrage. Bereits abgesendete Käufe lassen sich damit nicht zurücknehmen.
- **AH**, **Treffer suchen** und **Alle im AH** sind optionale Wege zu Auctionator. Bei Übergabe einer Suche pausiert der Sniper. Solange du im Reiter bleibst, kannst du die Überwachung mit **Fortsetzen** wieder einschalten. Änderungen an deiner temporären Bedarfsliste in Auctionator beenden deren automatischen Abgleich.
- Die Kalkulation nutzt bei manuellen Preisen deine Eingabe, sonst den eigenen AH-Scan, den Auctionator-Verlauf oder verfügbare Startwerte aus der Excel-Vorlage. Labor und Lich’s Index Finger starten ohne vorgegebenen Preis. Vorlagen erzeugen keine Sniper-Treffer. Bei fehlender Menge zeigt die Einkaufsliste die erfasste Stückzahl im Verhältnis zum Bedarf.

### Eingaben und Blizzard-Regeln

TheAlchemist läuft im WoW-Client als einsehbarer Lua-Code. Es prüft Preise über die AH-Schnittstelle. Jeder AH-Kauf braucht eine Eingabe für den konkreten Artikel, seine Menge und seinen Preis. Bei Waren beantwortet TheAlchemist die Preisrückmeldung des Servers nur für diesen freigegebenen Auftrag. Es gibt keine automatischen Nachkäufe oder simulierten Tastendrücke. Beim Händler kann ein Klick auf **Phiolen kaufen** mehrere angezeigte Stapel anfordern. Die Herstellung startet je Klick einen Auftrag für die gewählte Menge.

Maßgeblich sind Blizzards [Add-on-Richtlinien](https://eu.forums.blizzard.com/en/wow/t/wow-user-interface-add-on-development-policy/1642) und die [Endnutzerlizenzvereinbarung](https://www.blizzard.com/de-de/legal/08b946df-660a-40e4-a072-1fbde65173b1/blizzard-endnutzerlizenzvereinbarung). Eine individuelle Freigabe durch Blizzard liegt nicht vor.

## Eine Auktion einstellen

1. Trage unter **Übersicht → Verkauf → Ziel** deinen Zielpreis pro Stück in Gold ein. Die Warnschwelle liegt **1 % unter dem Vergleichspreis**, auf ganze Kupfer aufgerundet. Ohne positiven Zielpreis verwendet das Addon den vor der Abfrage angezeigten manuellen oder gespeicherten Marktpreis. Fehlt auch dieser oder gibt es nur einen Vorlagenpreis, folgt immer eine Rückfrage.
2. Öffne am Auktionshaus **Verkäufe → AH einstellen**. Wähle links das Produkt. Gib die Menge ein oder wähle **Alle** für den aktuellen Taschenbestand. Die Laufzeit ist auf **2 Stunden** voreingestellt. Per Klick kannst du auf 8 oder 24 Stunden wechseln.
3. **AH-Preis prüfen** fragt nur das gewählte Produkt ab. Für AH-Stapelwaren schlägt TheAlchemist einen Kupfer unter dem günstigsten fremden Angebot vor. Ist dein eigenes Angebot bereits das günstigste, bleibt dessen Preis erhalten. Ohne fremdes Angebot oder bei einem Marktpreis von nur einem Kupfer wird kein Auftrag erzeugt.
4. Prüfe Stückpreis, Gesamtpreis, geschätzten Nettoerlös und Kaution. **Auktion einstellen** sendet den Auftrag per Mausklick. Liegt der vorgeschlagene Stückpreis unter der Warnschwelle oder fehlt der Vergleichspreis, erscheint zuerst eine rote Rückfrage. Nur **Trotzdem einstellen** gibt den Auftrag dann frei. Die Leertaste ist für Verkäufe gesperrt.

Bei 34 g Zielpreis kannst du bis einschließlich **33,66 g** ohne Zusatzbestätigung einstellen. Maßgeblich ist dein Stückpreis nach dem Unterbieten. Steht das günstigste fremde Angebot bei 33,66 g, löst der Vorschlag von **33,6599 g** die Rückfrage aus.

Der Vorschlag gilt höchstens 20 Sekunden. Vor dem Senden gleicht das Addon die zuletzt im Client verfügbaren AH-Daten, den Bestand und die Kaution erneut ab. Änderungen am Markt kann der Server zeitversetzt melden. Eine neue Menge, ein Produktwechsel oder das Verlassen der Verkaufsansicht verwirft den ungesendeten Vorschlag. Bei unklarem Status prüfe vor dem nächsten Versuch deine laufenden Auktionen im AH.

Das Einstellen erzeugt keinen Verkaufsbeleg. Erfolgreiche AH-Verkäufe erfasst der Briefkasten. Verwende **+ Verkauf** nur für bereits abgeschlossene Verkäufe ohne AH-Abrechnung.

## Belege und realisierter Gewinn

Öffne den Briefkasten vor der Entnahme. Der Reiter **Verkäufe** zeigt die Nettowerte aus geladenen AH-Abrechnungen. Zurückgezahlte Kaution wird herausgerechnet. Die Gebühr aus der Abrechnung wird nur einmal berücksichtigt. Es wird keine Post abgeholt, geöffnet oder gelöscht. **Briefkasten prüfen** wiederholt das Einlesen. Briefe, die vor dem Einlesen entfernt wurden, sind nicht rekonstruierbar.

Oben stehen der **Gewinn der aktiven Kategorie** und der **Gesamtgewinn · Alchemie** für alle vier Kategorien nebeneinander. Beide verwenden denselben Zeitraum und nur Verkäufe mit belegten Kosten. Wähle **Alle Tage**, **24 Stunden**, **7 Tage** oder **30 Tage**.

Mit Links- oder Rechtsklick auf den Produktknopf oben links wechselst du zwischen einzelnen Produkten der Kategorie. Dadurch ändern sich die Belegliste, die Stückzahl und der Nettoerlös. Der Gewinn des Einzelprodukts erscheint zusätzlich. Kategorie und Gesamtgewinn bleiben zum Vergleich stehen. **Alle anzeigen** setzt den Produktfilter zurück.

**Kostenbestand** zeigt Produkte, Öle und Zutaten der aktiven Kategorie. Gemeinsam genutzte Vorräte werden einmal geführt. Beim FIFO-Prinzip werden die ältesten Kosten zuerst verbraucht. Beobachtete Herstellung überträgt die Zutatenkosten auf Öle und fertige Produkte. Ein Händlerkauf gilt erst bei passender Kaufaktion, Goldänderung und Taschenzunahme als belegt. Erfasse Altbestände vor dem Herstellen über **Abgleichen** mit kompletter Stückzahl und Gesamtwert. Das ersetzt den Kostenbestand des Artikels. Für selbst gefarmte Zutaten kannst du bewusst 0 Gold ansetzen.

Fehlende Belege führen zu einer getrennten Schätzung oder zu offenen Kosten. Unter **Kosten** kannst du den tatsächlichen Gesamtaufwand eines Verkaufs bestätigen oder korrigieren. Spätere Preisänderungen verändern frühere Buchungen nicht. Direkte Verkäufe kannst du nach Auswahl der Sorte mit **+ Verkauf** als Nettobetrag eintragen. **Ausblenden** nimmt eine Buchung aus allen Gewinnsummen. Der Kostenbestand bleibt dabei unverändert.

Die Verkaufszeit ist aus der Restlaufzeit der Post geschätzt. Gleichartige Briefe werden anhand ihrer Abrechnungsdaten und Ablaufzeiten abgeglichen. In seltenen Fällen lassen sich identische, zeitgleiche Briefe nicht eindeutig unterscheiden. Kosten für abgelaufene Auktionen, Verbrauch außerhalb der erfassten Rezepte, Handel und Transfers zwischen Charakteren sind nicht automatisch enthalten. Bei Abweichungen den Kostenbestand abgleichen.

## Befehle und Installation

| Befehl | Funktion |
| --- | --- |
| /alch | Letzte Ansicht öffnen oder schließen |
| /alch plan | Übersicht und Planmengen |
| /alch flasks | Flasks und Labor |
| /alch elixiere | Elixiere |
| /alch potions | Kampftränke |
| /alch protections | Schutztränke |
| /alch einkauf | Einkauf und Zielpreise |
| /alch herstellen | Alchemie öffnen und Rezepte der aktiven Kategorie herstellen |
| /alch trends | Preistrends mit Zeitfenstern und Kurve öffnen |
| /alch kurz 5 | Minutenansicht öffnen, wahlweise mit 1, 5, 15, 30 oder 60 Minuten |
| /alch stunden | Zu den Preistrends von 3 bis 72 Stunden wechseln |
| /alch craft | Kurzbefehl für den Reiter Herstellen |
| /alch start | Einkauf der aktiven Kategorie starten |
| /alch sniper | Integrierten Sniper anzeigen, auch über /alch watch |
| /alch auto | Automatisches Öffnen im AH umschalten |
| /alch treffer | Treffer in Auctionator suchen |
| /alch scan | Oben gewählte Auswahl prüfen |
| /alch scan reiter | Aktive Kategorie und ihre AH-Zutaten prüfen |
| /alch scan plan | Produkte mit Planmenge über 0 und ihre AH-Zutaten in der aktiven Kategorie prüfen |
| /alch scan alle oder /alch scan alles | Alle 47 AH-Artikel gezielt über alle vier Kategorien prüfen |
| /alch stop | Laufenden Einkauf und Scan beenden |
| /alch verkauf | Verkaufsbuch |
| /alch bestand | Kostenbestände |
| /alch mini | Mini für Lagerfeuer, Labor und Herstellung umschalten |
| /alch symbol | Minikartensymbol ein- oder ausblenden |
| /alch position | Fensterpositionen zurücksetzen |

Zum Neuinstallieren die ZIP-Datei in den AddOns-Ordner entpacken. Die Datei muss direkt unter **_forever_/Interface/AddOns/TheAlchemist/TheAlchemist.toc** liegen. Danach WoW neu starten und das Addon in der Charakterauswahl aktivieren. Auctionator ist für zusätzliche Suchlisten optional. OneForAll kann TheAlchemist als Infoleistenelement anzeigen.

Offline mit Lua 5.1 und simulierten Spielereignissen geprüft, einschließlich des eigenständigen Snipers und der optionalen Listenübergabe an Auctionator 359. Ein Live-Test im Spiel steht aus.
