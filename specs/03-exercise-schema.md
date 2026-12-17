# 03 – Übungsschema und Übungsbibliothek

> Quelle: `_quelle-skizze.md`, Kap. 2 sowie Notiz „Videos“ am Ende der Skizze.

## 1. Quellen, Bildrechte, Ansprechperson (Kap. 2.1)

| Thema | Festlegung |
| :---- | :---- |
| Inhaltliche Quellen | CHANGED: Erste genutzte Quelle sind Texte der NHS-Webseite unter der Open Government Licence v3.0 (siehe Abschnitt 1a). Ursprünglich: Öffentlich zugängliche, evidenzbasierte Quellen, z. B. Patienteninformationen von Fachgesellschaften (z. B. Physio Austria, DGSS/Deutsche Gesellschaft für Schmerzmedizin) und die nationale Versorgungsleitlinie Nicht-spezifischer Kreuzschmerz als Methodenreferenz. Jede Übung erhält eine Quellenangabe mit Datum des Abrufs. |
| Bildrechte | Variante A: eigene Fotos/Illustrationen, erstellt mit Einverständniserklärung der abgebildeten Person, Nutzungsrechte beim Projektteam. Variante B: Material unter freier Lizenz (z. B. CC BY, CC0) mit Lizenz- und Urheberangabe pro Bild. |
| Fachliche Ansprechperson | CHANGED: Entfällt (00-constitution.md, Abschnitt 5). Das Projektteam stellt die Inhalte zusammen. Inhalte sind nicht fachlich geprüft. |
| Dokumentation | CHANGED: Jede Übung nennt Quelle, Lizenz und Abrufdatum. Änderungen laufen über Git. Ein Freigabeprotokoll entfällt. |

- TODO: Entscheidung zwischen Bildrechte-Variante A und B. Bilder der NHS-Webseite sind von der Lizenz ausgenommen und werden nicht übernommen. (CHANGED)

## 1a. NHS-Webseite als Quelle (CHANGED)

CHANGED: Neuer Abschnitt.

* Texte der NHS-Webseite stehen unter der Open Government Licence v3.0 (nhs.uk, „Terms and conditions“). Ausgenommen sind Bilder, Videos, Logos und Inhalte Dritter. Diese werden nicht übernommen.
* Unveränderte Originale liegen in data/sources/nhs/ mit URL, Abrufdatum und dem Hinweis „Information from the NHS website, as at TTMMJJ“.
* Übersetzte oder gekürzte Fassungen gelten als Bearbeitung. Sie tragen nur den allgemeinen Lizenzhinweis „Enthält Informationen des öffentlichen Sektors, lizenziert unter der Open Government Licence v3.0“ und werden in der App nicht der NHS zugeschrieben.
* Aussagen zu Medikamenten werden bei der Bearbeitung entfernt (harte Regel in CLAUDE.md, R-14). Britische Versorgungswege (NHS 111, GP-Überweisung, MSK-Dienste) werden allgemein als ärztliche Abklärung wiedergegeben.
* Die Übersetzungen sind KI-gestützt erstellt und nicht fachlich geprüft.
- TODO: Konkrete Quellen und Bildmaterial je Übung (Kap. 8).

## 2. Verbindliches Schema pro Übung (Kap. 2.2)

| Feld | Bedeutung |
| :---- | :---- |
| id, name, version | eindeutige Kennung, Titel, Versionsstand |
| bereich | nacken oder schulter (CHANGED (2026-11-22): Bereichs-ID aus Abschnitt 5, abgeleitet aus `muskeln`) |
| quelle, lizenz_bilder | Quellenangabe und Bildrechte |
| voraussetzungen | Bedingungen, die erfüllt sein müssen (z. B. Schmerz maximal 6 von 10, Beschwerden seit weniger als 6 Wochen) |
| ausschlüsse | Bedingungen, bei denen die Übung nie vorgeschlagen wird (z. B. Schulter-OP in den letzten 6 Monaten) |
| schritte | nummerierte Schrittfolge mit je einem Bild und einem kurzen Text |
| dosierung | Wiederholungen, Sätze, Tempo, Pausen |
| abbruchregeln | sofort abbrechen bei: Schmerzzunahme, Ausstrahlung, Kribbeln, Schwindel u. Ä. |
| freigabe | Status (Entwurf, geprüft, freigegeben), Prüfer:in, Datum |
| prioritaet | Reihenfolge der Auswahl nach R-07: leichte vor stärkeren Übungen (CHANGED: neues Feld) |
| auch_bei_laenger_anhaltend | Kennzeichnung „auch bei länger anhaltenden Beschwerden“ für R-05, Ja/Nein (CHANGED: neues Feld) |
| muskeln | CHANGED (2026-11-22): Liste der Zielmuskelgruppen-IDs aus Abschnitt 5, mindestens eine. Steuert R-07 (b) und die Anzeige am Körpermodell. |
| geraete | CHANGED (2026-11-22): Liste der benötigten Geräte-IDs aus Abschnitt 6. Leere Liste = ohne Geräte. Steuert R-07 (c). |
| modus | CHANGED (2026-11-22): Liste aus `vorbeugend` und/oder `beschwerden`. Steuert R-07 (a). |
| video | CHANGED (2026-11-22): `{ "url": null, "status": "platzhalter" }`. Später `status: "vorhanden"` mit URL oder Asset-Pfad, Quelle und Lizenz. Bis dahin zeigt die App einen Platzhalter. |
| bewegungskriterien | CHANGED (2026-11-22): Kriterien für die Bewegungsrückmeldung (08-bewegungsfeedback.md). Vorläufig leere Liste. |
| puppe_vorlage | CHANGED (2026-12-13): Optional. ID einer Vorlage-Bewegung der Puppe (08-bewegungsfeedback.md, Abschnitt 3a) oder `null`. Erlaubte IDs: `armkreisen`. Andere Werte lassen das Laden scheitern. |

CHANGED (2026-11-22): Das Feld `bereich` wird aus `muskeln` abgeleitet (Spalte „Bereich“ in Abschnitt 5) und bleibt nur zur Anzeige und Rückwärtskompatibilität. Die Werte von `bereich` sind die Bereichs-IDs aus Abschnitt 5.

- CHANGED (2026-11-22): Die Video-Notiz („Lufthansa-like“) ist teilweise entschieden: Videos kommen zusätzlich zu den Schrittbildern, vorerst als Platzhalter. Was „Lufthansa-like“ bedeutet, bleibt offen (TODO unten).

- CHANGED: Erledigt. Das Feld prioritaet deckt die Priorität aus R-07 ab.
- CHANGED: Erledigt. Das Feld auch_bei_laenger_anhaltend deckt die Kennzeichnung aus R-05 ab.
- TODO: Wertebereich und Richtung von prioritaet festlegen, zum Beispiel ob ein kleinerer Wert früher kommt. (CHANGED)
- TODO: Verhalten bei gleicher prioritaet festlegen. (CHANGED)
- TODO: Maschinenlesbares Format für voraussetzungen, ausschlüsse und abbruchregeln festlegen, damit das Regelwerk sie auswerten kann.
- TODO: Abrufdatum der Quelle ist laut Kap. 2.1 Pflicht, aber kein eigenes Feld.
- TODO: Bereich „beides“ und Seite links/rechts aus F2 sind im Feld bereich nicht abgebildet.
- TODO: Notiz „Videos: Lufthansa-like“ aus der Skizze. Klären, ob Videos zusätzlich zu oder statt Bildern in den Schritten vorgesehen sind und was „Lufthansa-like“ genau bedeutet.

## 2a. Maschinenlesbares Format im MVP (CHANGED)

CHANGED: Neuer Abschnitt. Vorläufig, bis das TODO zum Format oben entschieden ist.

* Ablage: eine JSON-Datei pro Übung in data/exercises/.
* voraussetzungen: `max_schmerz` (Zahl) und `nicht_bei_dauer` (Liste von F4-Werten).
* ausschlüsse: `f11` (Liste von F11-Optionen), dazu `text` aus Kap. 2.3 zur Anzeige.
* freigabe.status: `entwurf`, `geprueft` oder `freigegeben`.
* `platzhalter: true` kennzeichnet N-03, S-02, S-03. Platzhalter werden nie vorgeschlagen.
* CHANGED: Der Freigabestatus steuert die Auswahl nicht mehr, weil es keine fachliche Freigabe gibt. Alle Übungen außer Platzhaltern sind wählbar. Die Oberfläche zeigt bei jeder Übung „Uni-Prototyp, nicht fachlich geprüft“. ALLOW_DRAFT_EXERCISES entfällt.
* Fehlt prioritaet, wird nach ID sortiert, nach allen Übungen mit prioritaet.
* auch_bei_laenger_anhaltend ist überall `false`, bis das Team entscheidet. T-11 führt deshalb vorläufig zu R-08.
* Fehlende Inhalte wie schritte oder dosierung bleiben „TODO Team“. CHANGED (2026-11-23): Die App blendet sie aus, statt „TODO Team“ anzuzeigen (02-dialog.md, Abschnitt 3).
* CHANGED (2026-11-23): Englische Fassung im optionalen Feld `en` (02-dialog.md, Abschnitt 2b): `name`, `voraussetzungen_text`, `ausschluesse_text` (Liste, gleich lang wie `ausschluesse.text`), `schritte` (Liste der Schritttexte, gleich lang wie `schritte`), `dosierung`, `abbruchregeln` (gleich lang wie `abbruchregeln`), `quelle` und `bewegungskriterien` (je Kriterium-ID `text_erfuellt`, `text_nicht_erfuellt`). Werte wie IDs, Muskeln, Geräte, Grenzwerte und Ausschlüsse nach F11 gibt es nur einmal. Fehlt ein englischer Text, erscheint der deutsche. Das Backend liefert bei `lang=en` die Übung mit den englischen Texten in den gewohnten Feldern; das Feld `en` selbst wird nicht ausgeliefert. Bei Übungen nach NHS-Inhalten folgt die englische Fassung dem Original in data/sources/nhs/. Katalogbezeichnungen (Abschnitte 5 und 6) gibt es auf Deutsch und Englisch.
* TODO Team: Englische Übungstexte prüfen. Neue Übungen in beiden Sprachen liefern.

## 3. Beispielhafte Einträge (Kap. 2.3)

| ID | Übung | Voraussetzungen | Ausschlüsse | Abbruch bei |
| :---- | :---- | :---- | :---- | :---- |
| N-01 | Sanftes Kopfnicken im Sitzen | Schmerz ≤ 6/10, keine Warnzeichen | Bandscheibenvorfall im Halsbereich laut Angabe, Schwindel bei Kopfbewegung | Kribbeln/Taubheit in Arm oder Hand, Schwindel, Schmerzanstieg ≥ 2 Punkte |
| N-02 | Seitneigung mit Dehnung (Nacken) | Schmerz ≤ 6/10, Beschwerden < 6 Wochen oder ärztlich abgeklärt | Schleudertrauma in der Vorgeschichte (< 3 Monate) | Ausstrahlung in den Arm, Schmerzanstieg ≥ 2 Punkte |
| S-01 | Stehende Schulterkreise | Schmerz ≤ 6/10 | Schulter-OP < 6 Monate, bekannte Schulterluxation (< 3 Monate) | stechender Schmerz, Schmerzanstieg ≥ 2 Punkte |

- CHANGED: Erledigt durch Platzhalter. Die drei fehlenden Übungen sind unten als N-03, S-02 und S-03 angelegt.
- TODO: Für N-01, N-02, S-01 fehlen schritte, dosierung, quelle, lizenz_bilder, version und freigabe.
- TODO Team: Für alle Übungen die Werte für prioritaet und auch_bei_laenger_anhaltend festlegen. (CHANGED)

### Übungen aus NHS-Inhalten und Platzhalter (CHANGED)

CHANGED: N-03 und S-02 sind keine Platzhalter mehr. Sie und die Schritte von N-02 stammen aus bearbeiteten NHS-Texten (Abschnitt 1a). S-03 bleibt Platzhalter.

| ID | Übung | Herkunft (intern) | Bereich |
| :---- | :---- | :---- | :---- |
| N-02 | Seitneigung mit Dehnung (Nacken): Schritte und Dosierung ergänzt | NHS „Flexibility exercises“, Neck stretch | nacken |
| N-03 | Nackendrehung im Sitzen | NHS „Flexibility exercises“ und „Sitting exercises“, Neck rotation | nacken |
| S-02 | Brustdehnung im Sitzen (Schultern zurück) | NHS „Sitting exercises“, Chest stretch | schulter |
| S-03 | Platzhalter, TODO Team | – | schulter |

Für N-03 und S-02 gelten vorläufige Team-Annahmen (A-12 in 01-rules.md): max_schmerz 6 wie bei allen Übungen. N-03 übernimmt die F11-Ausschlüsse der Nackenübungen N-01 und N-02. S-02 übernimmt den F11-Ausschluss von S-01. Die Abbruchregeln stammen aus der allgemeinen Liste in Abschnitt 2.2.

- TODO Team: Mindestens eine Übung muss auch_bei_laenger_anhaltend = Ja haben, sonst kann T-11 (R-05) keine Übung vorschlagen.
- TODO Team: N-01 und S-01 haben keine passende NHS-Beschreibung. Schritte und Dosierung bleiben offen.

## 4. Verknüpfung von Ausschlüssen und Pflichtfragen (CHANGED)

CHANGED: Neuer Abschnitt. Er zeigt, aus welcher Pflichtfrage (02-dialog.md) das Regelwerk jeden Ausschluss der Beispielübungen bestimmt.

| Ausschluss | Übung | Pflichtfrage |
| :---- | :---- | :---- |
| Bandscheibenvorfall im Halsbereich laut Angabe | N-01 | F11: Bandscheibenvorfall Hals |
| Schwindel bei Kopfbewegung | N-01 | F11: Schwindel bei Kopfbewegung |
| Schleudertrauma in der Vorgeschichte (< 3 Monate) | N-02 | F11: Schleudertrauma < 3 Monate |
| Schulter-OP < 6 Monate | S-01 | F9 (führt bereits über R-04 zu „keine Übungen“) |
| bekannte Schulterluxation (< 3 Monate) | S-01 | F11: Schulterluxation < 3 Monate |
| wie N-01 und N-02 (A-12) | N-03 | F11: Bandscheibenvorfall Hals, Schleudertrauma < 3 Monate, Schwindel bei Kopfbewegung |
| wie S-01 (A-12) | S-02 | F11: Schulterluxation < 3 Monate |

- TODO Team: F11 ist ein Entwurf. Die Verknüpfung gilt erst nach Bestätigung.
- CHANGED: N-03 und S-02 sind zugeordnet (A-12). Für S-03 offen.
- TODO: „ärztlich abgeklärt“ (N-02) wird durch keine Pflichtfrage erfasst.

## 5. Katalog der Muskelgruppen (CHANGED (2026-11-22))

CHANGED (2026-11-22): Neuer Abschnitt. Feste IDs für das Körpermodell (F2) und das Schemafeld `muskeln`. Die Gruppen sind anatomische Bezeichnungen, keine medizinischen Aussagen. Seitenpaarige Gruppen werden am Körpermodell als `<id>_links` / `<id>_rechts` gewählt (A-16); in Übungen steht die ID ohne Seite.

| ID | Bezeichnung in der App | Ansicht | Bereich | seitenpaarig |
| :---- | :---- | :---- | :---- | :---- |
| hals_vorne | Hals vorne | vorne | nacken | ja |
| nacken | Nacken (oberer Trapezmuskel) | hinten | nacken | ja |
| brust | Brust | vorne | brust | ja |
| schulter_vorne | Schulter vorne | vorne | schulter | ja |
| schulter_hinten | Schulter hinten / Schulterblatt außen | hinten | schulter | ja |
| oberer_ruecken | Oberer Rücken zwischen den Schulterblättern | hinten | ruecken_oben | nein |
| seitlicher_ruecken | Seitlicher Rücken (breiter Rückenmuskel) | hinten | ruecken_oben | ja |
| unterer_ruecken | Unterer Rücken | hinten | ruecken_unten | nein |
| oberarm_vorne | Oberarm vorne (Bizeps) | vorne | arm | ja |
| oberarm_hinten | Oberarm hinten (Trizeps) | hinten | arm | ja |
| unterarm | Unterarm und Handgelenk | vorne und hinten | arm | ja |
| bauch | Bauch gerade | vorne | bauch | nein |
| bauch_seitlich | Bauch seitlich | vorne | bauch | ja |
| hueftbeuger | Hüfte vorne | vorne | huefte | ja |
| gesaess | Gesäß | hinten | huefte | ja |
| oberschenkel_vorne | Oberschenkel vorne | vorne | bein | ja |
| oberschenkel_innen | Oberschenkel innen | vorne | bein | ja |
| oberschenkel_hinten | Oberschenkel hinten | hinten | bein | ja |
| wade | Wade | hinten | unterschenkel | ja |
| schienbein | Schienbein vorne | vorne | unterschenkel | ja |
| fuss | Fuß und Sprunggelenk | vorne | unterschenkel | ja |

Bereiche für „Weiß nicht genau“ (A-14): nacken, schulter, brust, ruecken_oben, ruecken_unten, arm, bauch, huefte, bein, unterschenkel.

- CHANGED (2026-11-22): Erledigt. Der Katalog ist vom Team bestätigt.
- Bestehende Übungen: N-01 bis N-03 erhalten vorläufig `muskeln: ["nacken"]`, S-01 bis S-03 `muskeln: ["schulter_vorne", "schulter_hinten"]`, S-02 zusätzlich `brust` (aus dem Namen „Brustdehnung“). Alle erhalten `geraete: []` (bisher „ohne Geräte“), `modus: ["vorbeugend", "beschwerden"]` (vom Team am 2026-11-22 vorläufig für beide Modi freigegeben, bis die neuen Übungen kommen) und den Video-Platzhalter. TODO Team: Muskel-Zuordnung prüfen.

## 6. Gerätekatalog (CHANGED (2026-11-22))

CHANGED (2026-11-22): Neuer Abschnitt. Feste IDs für F12 und das Schemafeld `geraete`.

| ID | Bezeichnung |
| :---- | :---- |
| stuhl | Stuhl |
| wand | Freie Wand |
| tuerrahmen | Türrahmen |
| handtuch | Handtuch |
| matte | Gymnastikmatte oder Teppich |
| theraband | Theraband / Widerstandsband |
| kurzhanteln | Leichte Kurzhanteln oder Wasserflaschen |
| faszienrolle | Faszienrolle |
| ball | Ball (z. B. Tennisball) |

- TODO Team: Katalog bestätigen bzw. an die gelieferten Übungen anpassen.
- TODO Team: Klären, ob Wasserflaschen als Ersatz für Kurzhanteln gelten sollen.

## 7. Bibliothek mit rund 100 Übungen (CHANGED (2026-11-22))

CHANGED (2026-11-22): Neuer Abschnitt.

* Ziel: rund 100 Übungen, die alle Muskelgruppen aus Abschnitt 5 abdecken.
* **Die Übungen liefert das Team.** Claude erfindet keine Übungen (CLAUDE.md, harte Regeln).
* CHANGED (2026-11-23): Ausnahme (Entscheidung von Max, das Projekt ist ein nicht veröffentlichter Uni-Prototyp): Die Bibliothek wird auf 22 Übungen erweitert.
  * Aus NHS-Texten (Open Government Licence v3.0, Originale in data/sources/nhs/): RU-01, RO-01, HU-01, US-01, US-02 (Flexibility/Sitting exercises) und BE-01, BR-01, AR-01, US-03 (Strength exercises, abgerufen 2026-11-23).
  * Eigene Zusammenstellung gängiger Übungen mit Geräten aus F12: RO-02 (Theraband), RO-03 (Faszienrolle), BR-02 (Türrahmen), BE-02 (Handtuch), HU-02 (Matte), HU-03 (Ball), BA-01 (Matte). `quelle` sagt „Eigene Zusammenstellung … nicht fachlich geprüft“.
  * CHANGED (2026-12-13): Dazu S-04 (Armkreisen) als eigene Zusammenstellung, mit Vorlage-Puppe `armkreisen` (Wunsch von Max). Ausschlüsse wie S-01 (A-12). Damit 23 Übungen.
  * `modus`: Dehnungen, Mobilisation und leichte Kräftigung in beiden Modi. Unterarmstütz (BA-01), Faszienrolle (RO-03) und Tennisball (HU-03) nur vorbeugend, weil sie Druck oder Haltearbeit auf eine schmerzende Stelle bringen können.
  * Alle: `max_schmerz` 6, Abbruchregeln je Übung, `freigabe.status` entwurf, keine `bewegungskriterien`, deutsch und englisch.
  * Ohne Übung bleiben vorerst: Hals vorne, Unterarm, Oberschenkel innen.
  * TODO Team: Inhalte, Modus und Abbruchregeln prüfen.
* Aufnahmekriterium: Anwendungsbereich unumstritten, belegt durch eine lizenzierte Quelle mit Abrufdatum. Was als „unumstritten“ gilt, legt das Team fest (TODO Team).
* Die Wissensbasis wird nicht für Übungsvorschläge genutzt (04-rag.md entfällt).
* Ein automatischer Test prüft: gültiges Schema, nur bekannte Muskel- und Geräte-IDs, eindeutige IDs. Ein Abdeckungsbericht zeigt, für welche Muskelgruppe und Modus weniger als 2 Übungen vorhanden sind (A-13). Der Bericht lässt den Test nicht scheitern, solange die Bibliothek im Aufbau ist.
* ID-Schema für neue Übungen: Bereichskürzel und Nummer, z. B. `RU-01` für ruecken_unten. TODO Team: bestätigen.

- TODO Team: Übungen liefern.
- TODO Team: Kriterium „unumstritten“ festlegen.
- TODO Team: Für jede Übung `modus` festlegen.
