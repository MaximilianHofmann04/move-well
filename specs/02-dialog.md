# 02 – Dialog

> Quelle: `_quelle-skizze.md`, Kap. 3.2, 3.3 und 9. Regeln siehe 01-rules.md.

## 1. Ablauf (Zustände) (Kap. 3.2)

1. **Start:** Hinweis „Ich bin ein KI-Assistent, kein Ersatz für Ärzt:innen oder Therapeut:innen“, Altersbestätigung (≥ 18), Einwilligungsabfrage (optional, Speicherung ja/nein).
2. **Warnzeichen-Check** (Pflicht, vor allem anderen).
3. **Anamnese-Pflichtfragen.**
4. **Regelauswertung** (Ausschlüsse, Auswahl).
5. **Übungsvorschlag** (max. 3 pro Sitzung) mit Schritt-für-Schritt-Ansicht.
6. **Feedback nach jeder Übung** (angenehm / unangenehm / Schmerz).
7. **Sitzungsende:** Zusammenfassung, Hinweis auf ärztliche Abklärung bei Fortbestehen der Beschwerden.

CHANGED (2026-11-22): Neuer Ablauf mit zwei Modi. Er ersetzt die Schritte 2 bis 5 oben.

1. **Start:** KI-Hinweis, F1 (Alter), Einwilligung (unverändert).
2. **F0 Modus:** „Ich möchte vorbeugend trainieren“ oder „Ich habe Beschwerden“.
3. **Vorsorge-Modus (R-16):** V1 Bestätigung → F2 Körpermodell (Zielmuskeln) → F12 Geräte → Auswahl. Wird V1 nicht bestätigt, geht es mit dem Modus „bei Beschwerden“ weiter.
4. **Modus „bei Beschwerden“:** Warnzeichen-Check F5 bis F8 → F2 Körpermodell (betroffene Muskeln) → F13 Freitext (optional) → F3, F4, F9, F10, F11 → F12 Geräte → Regelauswertung → Auswahl.
5. **Auswahl:** Das Regelwerk zeigt alle zulässigen Übungen (mindestens 2, Sonderfall A-13). Die Nutzer:in wählt 1 bis 3 aus (R-07).
6. **Übung:** Schrittansicht, Zielmuskeln am Körpermodell, Video-Platzhalter, optional Bewegungsrückmeldung (08-bewegungsfeedback.md).
7. **Feedback und Sitzungsende** wie oben (Schritte 6 und 7).

Im Vorsorge-Modus werden keine Gesundheitsangaben abgefragt. F3 fehlt deshalb als Ausgangswert für R-12. Vorläufig gilt im Vorsorge-Modus: Feedback „Schmerz“ führt immer zu R-12; bei „unangenehm“ entfällt die Rückfrage nach A-08, es folgt direkt A-07.

- TODO Team: Verhalten von R-11/A-08 im Vorsorge-Modus bestätigen.
- TODO: Zustandsübergänge vollständig festlegen (welche Regel führt aus welchem Zustand wohin).
- TODO: Zuordnung, welche Pflichtfragen zum Warnzeichen-Check (Schritt 2) und welche zur Anamnese (Schritt 3) gehören.
- TODO: Inhalt der Zusammenfassung am Sitzungsende festlegen.

## 2. Pflichtfragen (Kap. 3.3)

| Nr. | Frage | Antwortformat |
| :---- | :---- | :---- |
| F0 | CHANGED (2026-11-22): Möchtest du vorbeugend trainieren oder hast du Beschwerden? | vorbeugend / beschwerden |
| V1 | CHANGED (2026-11-22), nur Vorsorge-Modus, vom Team bestätigt: „Ich bestätige: Ich habe aktuell keine Beschwerden und keines dieser Warnzeichen.“ Darunter die Warnzeichen aus F5 bis F8 als Liste. | bestätigt / nicht bestätigt |
| F1 | Alter ≥ 18 Jahre? | Ja/Nein |
| F2 | Wo sind die Beschwerden? CHANGED (2026-11-22): Auswahl am Körpermodell (vorne und hinten). Im Vorsorge-Modus: „Welche Muskeln möchtest du trainieren?“ | CHANGED (2026-11-22): Mehrfachauswahl von Muskelgruppen-IDs mit Seite (03-exercise-schema.md, Abschnitt 5), dazu „Weiß nicht genau“ (A-14) bzw. „Ganzkörper“ (A-15). Vorher: Nacken / Schulter links / Schulter rechts / beides / anderes |
| F3 | Schmerzstärke jetzt (0–10)? | Zahl 0–10 |
| F4 | Seit wann bestehen die Beschwerden? | < 1 Woche / 1–6 Wochen / > 6 Wochen |
| F5 | Wurden deine aktuellen Beschwerden durch einen Unfall, Sturz oder eine Verletzung ausgelöst? (CHANGED: vorher „Gab es einen Unfall, Sturz oder eine Verletzung als Auslöser?“) | Ja/Nein |
| F6 | Gibt es Taubheit, Kribbeln, Lähmungserscheinungen oder Kraftverlust in Arm oder Hand? CHANGED (2026-11-22), vom Team bestätigt: „… in Armen, Händen, Beinen oder Füßen?“ | Ja/Nein |
| F7 | Schwindel, Seh- oder Sprachstörungen, starker plötzlicher Kopfschmerz? | Ja/Nein |
| F8 | Fieber, Brustschmerz, Atemnot oder ungewollter Gewichtsverlust? | Ja/Nein |
| F9 | Operationen oder Verletzungen an Hals/Schulter in den letzten 6 Monaten, Osteoporose oder Tumorerkrankung? CHANGED (2026-11-22), vom Team bestätigt: „… an der betroffenen Körperstelle …“ statt „an Hals/Schulter“. | Ja/Nein |
| F10 | Bekannte Einschränkungen, die Bewegung verbieten (ärztliche Vorgabe)? | Ja/Nein/Freitext |
| F11 | **Entwurf, Bestätigung durch das Team erforderlich (CHANGED: statt Fachperson).** Trifft eines der folgenden auf dich zu? (CHANGED: neue Frage) | Mehrfachauswahl: Bandscheibenvorfall Hals / Schleudertrauma < 3 Monate / Schulterluxation < 3 Monate / Schwindel bei Kopfbewegung |

| F12 | CHANGED (2026-11-22): Was hast du zu Hause? | Mehrfachauswahl aus dem Gerätekatalog (03-exercise-schema.md, Abschnitt 6), dazu „Nichts davon“ |
| F13 | CHANGED (2026-11-22): Beschreibe deine Beschwerden in eigenen Worten (optional). | Freitext, auch per Spracheingabe |

CHANGED (2026-11-22): Für die Erweiterung auf alle Muskelgruppen kommen **keine regionsspezifischen Zusatzfragen** dazu (Entscheidung des Teams). Stattdessen sind F6 und F9 allgemeiner formuliert, und F13 erlaubt eine freie Beschreibung. F13 wird nach R-10 und R-14 geprüft. Mit eingeschaltetem Sprachmodell darf F13 zusätzlich in Muskelgruppen-IDs aus dem Katalog übersetzt werden. Nennt der Text Muskeln, die in F2 noch nicht gewählt sind, zeigt die App das Körpermodell erneut mit diesen Muskeln als Vorschlag („Meinst du auch diese Bereiche?“). Nur was die Nutzer:in bestätigt, gilt als F2-Antwort. Ohne Sprachmodell entfällt dieser Schritt (R-15). Technisch ist das die Frage `F2B` (Typ `bodymap` mit `vorauswahl`), die nur bei neuen gültigen Vorschlägen eingeschoben wird. Enthält F13 ein Warnzeichen (R-10), geht der Text nicht an das Sprachmodell.

- CHANGED (2026-11-22): Erledigt. F6, F9 und V1 sind vom Team bestätigt.
- TODO: Festlegen, ob F13 im Sitzungsverlauf gespeichert wird (nur mit Einwilligung, 06-privacy.md).

CHANGED: F11 liefert die Angaben für die Übungsausschlüsse (03-exercise-schema.md, Abschnitt „Verknüpfung von Ausschlüssen und Pflichtfragen“). F11 ist keine Warnzeichen-Frage. Eine Auswahl schließt nur die betroffenen Übungen nach R-07 aus.

- TODO Team: F11 inhaltlich bestätigen, einschließlich Fragetext und Auswahloptionen.
- TODO: Für F11 fehlt eine Option für „nichts davon“ und gegebenenfalls „unsicher“. Klären, wie R-09 bei F11 angewandt wird.
- TODO Team: Die Option „Schwindel bei Kopfbewegung“ überschneidet sich mit F7 („Schwindel“), das nach R-02 ein Warnzeichen ist. Klären, wie beide Fragen voneinander abgegrenzt werden.
- TODO: Festlegen, ob F11 im Warnzeichen-Check oder in der Anamnese gestellt wird (vermutlich Anamnese, Schritt 3).

- TODO: Reaktion auf F2 = „anderes“ ist nicht definiert.
- TODO: Auswertung von F10 als Freitext ist nicht definiert.
- TODO: Screen 02 (Kap. 9) nennt eine Option „unsicher“. Klären, bei welchen Fragen sie angeboten wird; im Antwortformat oben ist sie nicht enthalten.
- CHANGED: Erledigt durch F11. Die Ausschlüsse Bandscheibenvorfall, Schwindel bei Kopfbewegung, Schleudertrauma und Schulterluxation werden jetzt über F11 abgefragt (Entwurf).
- TODO Team: F5 erfasst Unfälle ohne Zeitgrenze. Eine mögliche Zeitgrenze prüft das Team (siehe R-02 in 01-rules.md).

## 2a. MVP-Annahmen zum Dialog (CHANGED)

CHANGED: Neuer Abschnitt. Vorläufig, nicht fachlich freigegeben. Die TODOs oben bleiben offen.

* Reihenfolge: F1, dann Warnzeichen-Check F5, F6, F7, F8, dann Anamnese F2, F3, F4, F9, F10, F11.
* R-01 und R-02 beenden den Dialog sofort, ohne die restlichen Fragen zu stellen.
* F5 bis F9 bieten zusätzlich „unsicher“ an (siehe A-04 in 01-rules.md).
* F11 bietet zusätzlich „nichts davon“ und „unsicher“ an. „Unsicher“ schließt alle über F11 verknüpften Übungen aus (sichere Annahme nach R-09).
* Freitext ist jederzeit über ein Eingabefeld möglich. Das Regelwerk prüft ihn zuerst auf R-10 und R-14. Erst danach beantwortet die Wissensbasis (04-rag.md) die Frage. CHANGED (2026-11-22): Die Wissensbasis entfällt. Greift keine Regel, antwortet das System mit einem festen Text („Ich kann freie Fragen nicht beantworten. Bitte nutze die Auswahl.“, TODO Team: Text bestätigen).
* CHANGED (2026-11-23): Freitext als Antwort auf die aktuelle Frage (Entscheidung am 2026-11-23, Regeln in 01-rules.md A-20). Greifen R-10 und R-14 nicht und ist eine Frage offen, liest das Backend den Text deterministisch als **Antwortvorschlag** für diese Frage, z. B. „ich habe Nackenschmerzen“ bei F0 → „Ich habe Beschwerden“, „seit 3 Tagen“ bei F4 → „Weniger als 1 Woche“, „etwa 4“ bei F3 → 4. Die App zeigt „Meinst du: …?“ mit dem Knopf „Übernehmen“. Erst das Antippen beantwortet die Frage, über denselben Weg wie ein Klick auf die Auswahl. Beim Körpermodell (F2, F2B) markiert der Vorschlag die Muskeln als Vorauswahl; es zählt erst „Weiter“.
* CHANGED (2026-11-23): Nennt der Text vor F2 Körperbereiche (z. B. „ich habe Nackenschmerzen“ bei F0), merkt sich die Sitzung diese als Vorauswahl für F2. Sie werden dort angezeigt und zählen erst mit „Weiter“.
* CHANGED (2026-11-23): Wird nichts erkannt und ist eine Frage offen, lautet die Antwort „Das habe ich nicht verstanden. Antworte auf die Frage oben oder nutze die Auswahl.“ (TODO Team: Text bestätigen). Ohne offene Frage (z. B. während einer Übung oder nach Sitzungsende) bleibt der feste Text von oben.
* CHANGED (2026-11-22): Reihenfolge neu: F1, F0, dann je nach Modus wie in Abschnitt 1 (neuer Ablauf). Die Reihenfolge oben gilt für den Modus „bei Beschwerden“ mit F2 und F13 nach F8 und F12 am Ende.
* CHANGED (2026-11-22): Jedes Textfeld hat einen Mikrofon-Knopf für Spracheingabe. Der erkannte Text erscheint im Feld und wird erst nach Absenden wie getippter Text behandelt (also R-10/R-14 geprüft). Datenschutz siehe 06-privacy.md.

## 2c. Anmeldung (CHANGED (2026-11-23))

CHANGED (2026-11-23): Neuer Abschnitt (Entscheidung von Max am 2026-11-23). Ohne Anmeldung zeigt die App nur den Screen „Anmelden / Registrieren“ (mit Sprachauswahl rechts oben). Registrieren: Benutzername, Passwort, Passwort wiederholen. Nach der Anmeldung geht es wie bisher mit dem Start-Screen weiter (Alter, „Verlauf speichern“). Rechts oben steht neben der Sprache ein Konto-Menü mit Benutzername und „Abmelden“. „Meine Daten“ zeigt zusätzlich den Benutzernamen und „Konto löschen“. Läuft das Token ab, zeigt die App wieder den Anmelde-Screen. API siehe 05-api.md, Abschnitt 3b.

## 2b. Sprache (CHANGED (2026-11-23))

CHANGED (2026-11-23): Neuer Abschnitt (Wunsch vom 2026-11-23). Die App bietet Deutsch und Englisch an. CHANGED (2026-11-23): Entscheidung von Max am selben Tag: In Englisch ist **alles** englisch, auch Übungen und Freitext.

* Auswahl rechts oben in der Kopfzeile: Flagge und Name der Sprache („Deutsch“, „English“). CHANGED (2026-11-23): Beim ersten Start gilt immer Deutsch, unabhängig von der Gerätesprache. Die Wahl wird nur lokal auf dem Gerät gespeichert (06-privacy.md).
* Ein Wechsel ist jederzeit möglich, auch mitten in einer Sitzung. Antworten, Zustand und Regelentscheidungen bleiben gleich. Nur die Anzeige wechselt. Bereits angezeigte Chat-Antworten bleiben in der Sprache, in der sie kamen.
* Die Sprache ändert nur Texte. Antwortwerte (`ja`, `nein`, `lt1w`, Muskel-IDs usw.), Regeln und Schwellen sind unabhängig von der Sprache. Das Regelwerk entscheidet in beiden Sprachen gleich.
* Englisch sind: alle Texte der App, Fragen, Antwortoptionen und Hinweise (F0 bis F13, V1), die Standardtexte der Regeln (`texte_en` in data/rules/config.json), die Bezeichnungen im Muskel- und Gerätekatalog und die Übungen (Feld `en`, 03-exercise-schema.md, Abschnitt 2a). Fehlt ein englischer Text, erscheint der deutsche.
* Freitext (F3 in eigenen Worten, F10, F13, Chat) funktioniert in beiden Sprachen. Das Regelwerk prüft jeden Freitext **immer mit den deutschen und den englischen Begriffslisten**, egal welche Sprache eingestellt ist (R-10, R-14, A-20; 01-rules.md, A-21). Gemischte Eingaben werden so ebenfalls erkannt.
* Die Spracheingabe erkennt die eingestellte Sprache (Deutsch: de-DE, Englisch: en-GB).
* Fehlermeldungen des Backends (`error`) bleiben deutsch. Die App zeigt sie nur bei technischen Fehlern.
* TODO Team: Englische Fragetexte, Warnzeichen, Regeltexte, Begriffslisten und Übungstexte sind Entwürfe (übersetzt am 2026-11-23) und müssen fachlich geprüft werden.

## 3. UI-Skizzen (Kap. 9)

Die Skizzen der wichtigsten MVP-Screens liegen in Figma: [Move Well – UI-Skizzen MVP](https://www.figma.com/design/87cdWJJiNd7EuI3hueIM68). Jeder Screen trägt eine Annotation mit der zugehörigen Regel aus Kapitel 3.

| Screen | Zweck | Bezug zur Spezifikation |
| :---- | :---- | :---- |
| 01 Start & Einwilligung | KI-Kennzeichnung, Altersbestätigung, optionale Speicherung | R-01, Kap. 4.5 |
| 02 Sicherheitsfrage | Warnzeichen-Pflichtfragen (z. B. F6), Option „unsicher“ | R-02, R-09 |
| 03 Schmerzstärke & Dauer | Skala 0–10, Dauer der Beschwerden | R-03, R-05 |
| 04 Warnzeichen-Hinweis | Keine Übungen, ärztliche Abklärung, Notruf 144/112 | R-02 |
| 05 Übungsansicht | Schrittbild, Dosierung, Abbruchregel, Quelle und Freigabestatus | R-07, Kap. 2 |
| 06 Feedback nach Übung | Angenehm / unangenehm / Schmerz | R-11 bis R-13 |
| 07 Meine Daten | Einwilligung, Einsicht, Export, vollständige Löschung | Kap. 4.5, 4.6 |

- TODO: Screens für Sitzungsende/Zusammenfassung, R-14-Standardantwort und R-15-Fallback sind nicht skizziert.
- CHANGED (2026-11-23): Wunsch von Max. Die App zeigt keine Regel-Annotationen mehr (z. B. „Regel R-07 · …“, „Regelwerk R-10“). Die Annotationen bleiben nur in den Figma-Skizzen. Die Regeln selbst gelten unverändert.
- CHANGED (2026-11-23): Übungsansicht (Screen 05) ohne Schrittbilder. Oben steht nur das Video; das Körpermodell mit den Zielmuskeln steht klein rechts neben dem Video. Inhalte, die noch „TODO Team“ sind (Schritte, Dosierung, Quelle, einzelne Abbruchregeln), werden ausgeblendet.
- TODO: Screen für F11 ist nicht skizziert. (CHANGED)
- CHANGED: Die Screens werden im Flutter-Frontend umgesetzt, für Web, Android und iOS.

CHANGED (2026-11-22): Neue Screens (noch nicht in Figma skizziert):

| Screen | Zweck | Bezug |
| :---- | :---- | :---- |
| 08 Modus | vorbeugend oder bei Beschwerden | F0, R-16 |
| 09 Vorsorge-Bestätigung | Bestätigung mit Warnzeichenliste | V1, R-16 |
| 10 Körpermodell | Ansicht vorne/hinten umschaltbar, Muskelgruppen antippen, Seite links/rechts | F2 |
| 11 Beschwerden beschreiben | Freitext mit Mikrofon, optional | F13, R-10 |
| 12 Geräte | Mehrfachauswahl Haushaltsgeräte | F12 |
| 13 Übungsauswahl | Karten aller zulässigen Übungen mit Zielmuskeln und Geräten; 1 bis 3 wählen | R-07, A-13 |
| 14 Bewegungsrückmeldung | Kamera, Aufnahme, Ergebnis | 08-bewegungsfeedback.md |

Screen 05 (Übungsansicht) zeigt zusätzlich das Körpermodell mit hervorgehobenen Zielmuskeln (nur Anzeige) und einen Video-Platzhalter. CHANGED (2026-11-22): Umgesetzt. Zielmuskeln werden auf beiden Körperseiten markiert, weil Übungen keine Seite haben (A-16). Muskel- und Gerätenamen kommen aus GET /api/catalog.

- TODO: Screens 08 bis 14 in Figma skizzieren.
- CHANGED (2026-11-22): Der Wissens-Screen entfällt mit der Wissensbasis.
