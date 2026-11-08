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
| bereich | nacken oder schulter |
| quelle, lizenz_bilder | Quellenangabe und Bildrechte |
| voraussetzungen | Bedingungen, die erfüllt sein müssen (z. B. Schmerz maximal 6 von 10, Beschwerden seit weniger als 6 Wochen) |
| ausschlüsse | Bedingungen, bei denen die Übung nie vorgeschlagen wird (z. B. Schulter-OP in den letzten 6 Monaten) |
| schritte | nummerierte Schrittfolge mit je einem Bild und einem kurzen Text |
| dosierung | Wiederholungen, Sätze, Tempo, Pausen |
| abbruchregeln | sofort abbrechen bei: Schmerzzunahme, Ausstrahlung, Kribbeln, Schwindel u. Ä. |
| freigabe | Status (Entwurf, geprüft, freigegeben), Prüfer:in, Datum |
| prioritaet | Reihenfolge der Auswahl nach R-07: leichte vor stärkeren Übungen (CHANGED: neues Feld) |
| auch_bei_laenger_anhaltend | Kennzeichnung „auch bei länger anhaltenden Beschwerden“ für R-05, Ja/Nein (CHANGED: neues Feld) |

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
* Fehlende Inhalte wie schritte oder dosierung bleiben „TODO Team“ und werden so angezeigt.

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
