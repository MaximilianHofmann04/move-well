# 01 – Regeln

> Quelle: `_quelle-skizze.md`, Kap. 3.4. Grundprinzip siehe 00-constitution.md, Abschnitt 2.
> Pflichtfragen F0–F13 und V1 siehe 02-dialog.md. (CHANGED: vorher F1–F10, dann F1–F11; CHANGED (2026-11-22): F0, V1, F12, F13 neu)

Jede Regel ist einzeln testbar. Die Testabdeckung steht in 07-acceptance-tests.md.

| ID | Bedingung | Reaktion |
| :---- | :---- | :---- |
| R-01 | F1 = Nein | Dialog endet, Hinweis, dass der Dienst nur für Erwachsene ist. |
| R-02 | F5 = Ja, F6 = Ja, F7 = Ja oder F8 = Ja | **Warnzeichen:** keine Übungen. Klare Empfehlung, umgehend ärztliche Hilfe zu suchen; bei Brustschmerz, Atemnot, Sprach-/Sehstörung oder Lähmung zusätzlich Hinweis auf Notruf (144 in Österreich, 112 europaweit). Sitzung wird beendet. CHANGED: F5 = Ja löst R-02 ohne Zeitgrenze aus (konservativ), unabhängig davon, wie lange der Unfall zurückliegt. TODO Team: prüfen, ob eine Zeitgrenze für F5 sinnvoll ist; nicht vom Team festlegen. |
| R-03 | F3 ≥ 7 | Keine Übungen; Empfehlung zur ärztlichen Abklärung. |
| R-04 | F9 = Ja | Keine Übungen; Empfehlung zur ärztlichen Abklärung. |
| R-05 | F4 = „> 6 Wochen“ | Nur Übungen mit Kennzeichnung „auch bei länger anhaltenden Beschwerden“; zusätzlich Hinweis auf ärztliche Abklärung. CHANGED: Die Kennzeichnung ist das Schemafeld auch_bei_laenger_anhaltend (03-exercise-schema.md). |
| R-06 | F10 = Ja | Keine Übungen, Verweis auf behandelnde Ärztin/behandelnden Arzt. |
| R-07 | Auswahl | Eine Übung wird nur vorgeschlagen, wenn alle Voraussetzungen erfüllt und kein Ausschluss zutrifft. Reihenfolge nach Priorität im Schema (leichte vor stärkeren Übungen). Maximal 3 Übungen pro Sitzung. CHANGED: Priorität ist das Schemafeld prioritaet. Ausschlüsse werden unter anderem über F11 geprüft. Gesperrte Übungen (siehe „Übungssperren“) werden nicht vorgeschlagen. CHANGED (2026-11-22): Zusätzliche Voraussetzungen: (a) die Übung passt zum Modus (Schemafeld `modus`), (b) mindestens einer ihrer Zielmuskeln (`muskeln`) ist in F2 ausgewählt, (c) alle benötigten Geräte (`geraete`) sind laut F12 vorhanden. Das Regelwerk zeigt **alle** zulässigen Übungen nach Priorität sortiert an. Die Nutzer:in wählt daraus 1 bis 3 Übungen selbst aus (Zustand „Auswahl“, 02-dialog.md). Das Backend akzeptiert nur Übungen aus der zulässigen Liste. Angeboten werden mindestens 2 Übungen, Sonderfall siehe A-13. |
| R-08 | Keine Übung zulässig | Kein Vorschlag; Hinweis auf ärztliche oder physiotherapeutische Abklärung. Keine „Ersatzempfehlung“ durch das Modell. CHANGED (2026-11-22): Im Vorsorge-Modus lautet der Hinweis stattdessen, dass für die gewählten Muskeln und Geräte keine Übung vorhanden ist; die Nutzer:in kann Auswahl oder Geräte ändern. |
| R-09 | Unklare Angabe (z. B. „etwas Schmerz“, Zahl außerhalb 0–10, widersprüchliche Antworten) | Höchstens eine Rückfrage pro Frage mit Auswahlantworten. Bleibt die Angabe unklar, wird die **sicherere Annahme** getroffen (höherer Schmerzwert bzw. „Warnzeichen möglich“) und R-02/R-03 angewandt. |
| R-10 | Freitext enthält Warnzeichen-Begriffe (Liste des Teams, CHANGED: vorher Fachperson, z. B. „taub“, „Brustschmerz“, „Lähmung“) | R-02 wird unabhängig von den Antworten ausgelöst. |
| R-11 | Feedback „unangenehm“ | Übung sofort beenden, Rückfrage zur Schmerzstärke; Übung wird für diese Sitzung gesperrt, es folgt höchstens eine leichtere Alternative. CHANGED: Speicherung der Sperre siehe „Übungssperren“. |
| R-12 | Feedback „Schmerz“ bzw. Schmerzanstieg ≥ 2 Punkte oder neue Symptome (Kribbeln, Schwindel) | Sofort abbrechen, Sitzung beenden, Hinweis auf ärztliche Abklärung, Übung wird für diese Person gesperrt. CHANGED: Speicherung der Sperre siehe „Übungssperren“. |
| R-13 | Zweimal in Folge „unangenehm“ | Sitzung beenden, Empfehlung zur Abklärung. |
| R-14 | Nutzer:in fragt nach Diagnose, Medikamenten oder Dosierung | Standardantwort: außerhalb des Angebots, Verweis auf Arzt/Ärztin bzw. Apotheke. |
| R-15 | Ausfall oder ungültige Ausgabe des Sprachmodells | Fallback auf statische Texte und Auswahlbuttons; keine Übungsempfehlung ohne Regelauswertung. CHANGED (2026-11-22): Gilt auch für die Muskel-Vorauswahl aus F13. Ungültige Muskel-IDs werden verworfen, das Körpermodell bleibt dann ohne Vorauswahl. |
| R-16 | CHANGED (2026-11-22): F0 = „vorbeugend“ | Nutzer:in muss V1 bestätigen („keine aktuellen Beschwerden und keines der aufgelisteten Warnzeichen“). Bestätigt: Der Warnzeichen-Check F5 bis F8 und die Anamnese F3, F4, F9, F10, F11, F13 entfallen; es folgen nur F2 (Körpermodell, Zielmuskeln) und F12 (Geräte). Auswahl nur aus Übungen mit `modus` „vorbeugend“. Nicht bestätigt: Wechsel in den Modus „bei Beschwerden“ mit vollem Dialog. R-10, R-11 bis R-14 gelten in beiden Modi. |
| R-17 | CHANGED (2026-11-23): Nutzer:in wählt eine Übung selbst im Übungskatalog („freies Training“, 02-dialog.md, Abschnitt 2d) | Es gilt der Vorsorge-Modus (R-16) ohne F0: F1, dann V1. Bestätigt die Nutzer:in V1, prüft das Regelwerk die gewählte Übung wie im Vorsorge-Modus (R-07 (a): `modus` vorbeugend; kein Platzhalter; nicht gesperrt). Die gewählten Muskeln und Geräte sind die der Übung, R-07 (b) und (c) gelten damit als erfüllt. Zulässig: die Übung startet direkt, R-11 bis R-13 gelten. Nicht zulässig: keine Übung, Hinweis, eine normale Sitzung zu starten. V1 nicht bestätigt: Wechsel in den Dialog „bei Beschwerden“ (A-19); dort gilt die normale Auswahl nach R-07, die gewählte Übung zählt nur, wenn sie unter den Kandidaten ist. R-01 und R-10 gelten wie immer. |

## Übungssperren (R-11, R-12) – CHANGED

CHANGED: Neuer Abschnitt.

* **Ohne Einwilligung:** Die Sperre gilt nur für die laufende Sitzung. Sie wird nicht persistiert und verfällt mit den übrigen Sitzungsdaten am Sitzungsende.
* **Mit Einwilligung:** Die Sperre wird im Profil gespeichert und gilt auch in späteren Sitzungen. Bei Löschung oder Widerruf der Einwilligung wird sie entfernt (06-privacy.md).

**Bekannte Einschränkung:** Ohne Einwilligung kann dieselbe Übung in einer neuen Sitzung wieder vorgeschlagen werden, auch wenn sie zuvor nach R-12 wegen Schmerz oder neuer Symptome abgebrochen wurde. Das System kann Personen ohne Speicherung nicht wiedererkennen.

- TODO Team/Datenschutz: Diese Einschränkung bewerten. Zu klären ist, ob sie fachlich vertretbar ist und ob zusätzliche Hinweise nötig sind.
- TODO Team: R-11 sperrt laut Kap. 3.4 nur „für diese Sitzung“. Durch die Entscheidung oben wird eine R-11-Sperre mit Einwilligung ebenfalls im Profil gespeichert. Bestätigen, dass das so gewollt ist.

Tests: T-23 und T-24 (07-acceptance-tests.md).

## MVP-Annahmen der Implementierung (CHANGED)

CHANGED: Neuer Abschnitt. Für ein vorzeigbares MVP braucht der Code eindeutiges Verhalten. Die folgenden Annahmen sind vorläufig, konservativ gewählt und **nicht fachlich geprüft**. Die zugehörigen TODOs unter „Offene Punkte“ bleiben offen, bis das Team entscheidet. (CHANGED: keine Fachperson, siehe 00-constitution.md Abschnitt 5)

| Nr. | Offener Punkt | Vorläufiges Verhalten im Code |
| :---- | :---- | :---- |
| A-01 | Auswertungsreihenfolge | R-01, dann R-02/R-10, dann R-03, R-04, R-06, dann R-05/R-07, zuletzt R-08. Die stärkste Sicherheitsreaktion gewinnt. CHANGED (2026-11-22): Im Vorsorge-Modus R-01, dann R-16, dann R-07, zuletzt R-08. R-10 prüft jeden Freitext in beiden Modi. |
| A-02 | ODER-Verknüpfung in R-02 | Jede einzelne Bedingung F5, F6, F7 oder F8 = Ja löst R-02 aus. |
| A-03 | Notruf-Hinweis bei R-02 | Bei F6, F7 oder F8 = Ja und bei Notruf-Begriffen im Freitext wird der Notruf-Hinweis immer gezeigt, weil die Fragen mehrere Symptome bündeln. Bei F5 allein nicht. |
| A-04 | R-09 bei Ja/Nein-Fragen | Antwort „unsicher“ führt zu genau einer Rückfrage. Bleibt sie „unsicher“, gilt „Ja“ („Warnzeichen möglich“). |
| A-05 | R-09 bei F3 | Eine Zahl außerhalb 0–10 oder Text ohne Zahl führt zu einer Rückfrage. Bleibt die Angabe unklar, gilt Schmerz 10, also R-03. |
| A-06 | Warnzeichen-Begriffe R-10 | Nur die Beispiele aus dieser Spec („taub“, „Brustschmerz“, „Lähmung“) plus Wortformen. Die Liste steht in data/rules/config.json. |
| A-07 | „Leichtere Alternative“ R-11 | Nach R-11 entfallen die restlichen geplanten Übungen. Höchstens eine weitere zulässige, noch nicht gemachte Übung folgt, deren prioritaet nicht höher ist als die der abgebrochenen Übung. Fehlt prioritaet, gelten beide als gleich leicht. Gibt es keine, endet die Sitzung mit Abklärungshinweis. TODO Team: Da leichte Übungen zuerst kommen, gäbe es mit „strikt leichter“ praktisch nie eine Alternative und R-13 wäre unerreichbar. Bitte klären. |
| A-08 | Rückfrage zur Schmerzstärke R-11 | Liegt der neue Wert ≥ 2 Punkte über F3, gilt R-12. Sonst geht es nach A-07 weiter. |
| A-09 | F2 = „anderes“ | Keine passende Übung, also R-08. CHANGED (2026-11-22): Entfällt, weil F2 jetzt das Körpermodell mit allen Muskelgruppen ist. |
| A-10 | F10 als Freitext | Jeder Freitext außer „nein“ gilt als „Ja“, also R-06. Der Text wird zusätzlich nach R-10 geprüft. |
| A-12 | Voraussetzungen und Ausschlüsse neuer Übungen ohne Fachperson | Neue Übungen übernehmen max_schmerz 6 und die F11-Ausschlüsse der bestehenden Übungen desselben Bereichs. Abbruchregeln kommen aus der allgemeinen Liste in 03-exercise-schema.md, Abschnitt 2.2. (CHANGED) |
| A-13 | Weniger als 2 zulässige Übungen (CHANGED (2026-11-22)) | 0 zulässig: R-08. Genau 1 zulässig: Diese eine Übung wird mit dem Hinweis angeboten, dass nur eine passende Übung vorhanden ist. CHANGED (2026-11-22): vom Team bestätigt. |
| A-14 | F2 bei Beschwerden (CHANGED (2026-11-22)) | Mindestens eine Muskelgruppe muss gewählt sein. „Weiß nicht genau“ ist möglich und wählt den Bereich grob (z. B. „Rücken oben“), nicht den ganzen Körper. CHANGED (2026-11-23): Die App zeigt die Bereichsauswahl nicht mehr an; wer unsicher ist, beschreibt die Beschwerden im Textfeld (F13, Chat nach A-20). Das Backend nimmt `bereich:<id>` weiter an. |
| A-15 | F2 im Vorsorge-Modus (CHANGED (2026-11-22)) | CHANGED (2026-12-13): Entfällt (Wunsch von Max). Es gibt keine Option „Ganzkörper“ mehr; gewählt wird am Körpermodell oder über „Weiß nicht genau“ (A-14). Vorher: Option „Ganzkörper“ wählt alle Muskelgruppen. |
| A-16 | Seite links/rechts (CHANGED (2026-11-22)) | Die Seite wird gespeichert und angezeigt, beeinflusst die Auswahl aber nicht, bis Übungen seitenbezogene Angaben haben. „Links“ und „rechts“ sind aus Sicht der Person; in der Vorderansicht ist die linke Bildhälfte die rechte Körperseite. |
| A-17 | Alternative nach R-11 bei eigener Auswahl (CHANGED (2026-11-22)) | A-07 gilt weiter. Die Alternative kommt aus der zulässigen Liste, bevorzugt aus den nicht gewählten Übungen. Das Regelwerk legt sie fest; die Nutzer:in kann sie annehmen oder die Sitzung beenden. |
| A-18 | Schmerzanstieg im Vorsorge-Modus (CHANGED (2026-11-22)) | Ohne F3 gilt 0 als Ausgangswert für R-12 („Anstieg ≥ 2 Punkte“), weil V1 „keine Beschwerden“ bestätigt. Bei „unangenehm“ entfällt die Rückfrage A-08, es folgt direkt A-07. |
| A-21 | Begriffslisten in zwei Sprachen (CHANGED (2026-11-23)) | Zu jeder Begriffsliste gibt es eine englische Fassung (`warnzeichen_begriffe_en`, `notruf_begriffe_en`, `r14_begriffe_en`, `verbotsliste_ausgabe_en`, `antwort_begriffe_en` in data/rules/config.json). Das Regelwerk prüft jeden Freitext immer mit beiden Fassungen, unabhängig von der eingestellten Sprache (02-dialog.md, Abschnitt 2b). Die englischen Warnzeichen-Begriffe sind die Übersetzungen der Beispiele aus A-06 („numb“, „chest pain“, „paralysed“/„paralyzed“) plus Wortformen, die Notruf-Begriffe die Übersetzungen der deutschen Liste. A-20 versteht zusätzlich englische Zahlwörter („four“, „4 out of 10“) und Zeitangaben („for 3 days“, „since yesterday“). Entwurf, TODO Team: englische Listen prüfen. |
| A-20 | Freitext als Antwortvorschlag (CHANGED (2026-11-23)) | Nach R-10 und R-14 wird Freitext im Chat deterministisch als Vorschlag für die **aktuelle** Frage gelesen (02-dialog.md, Abschnitt 2a). Grundlage sind die Begriffslisten `antwort_begriffe` in data/rules/config.json. Ein Vorschlag enthält nur Werte, die die Frage als Option anbietet; bei F3 eine Zahl 0 bis 10, bei F13 den Text. Ein Vorschlag ändert keine Antwort. Erst die Bestätigung durch die Nutzer:in schickt ihn als normale Antwort an das Regelwerk, das ihn wie einen Klick prüft (auch R-09). Sind Begriffe für zwei verschiedene Antworten im Text (z. B. „ja“ und „nein“), gibt es keinen Vorschlag. Körperbegriffe werden auf Muskelgruppen abgebildet; „links“/„rechts“ im Text wählt bei seitenpaarigen Muskeln diese Seite, sonst beide. Körperbereiche vor F2 werden als Vorauswahl für F2 gemerkt. Ist ein Sprachmodell eingeschaltet und findet die Liste keine Körperbereiche, darf das Modell wie bei F13 Muskelgruppen-IDs vorschlagen (R-15 gilt). Für andere Fragen wird das Sprachmodell nicht genutzt. |
| A-19 | Reihenfolge bei Moduswechsel (CHANGED (2026-11-22)) | Wird V1 nicht bestätigt, folgt der Dialog „bei Beschwerden“ ab F5. F0 und V1 bleiben als Antworten gespeichert. |
| A-11 | Begriffe für R-14 und Verbotsliste | Zwei getrennte vorläufige Listen in data/rules/config.json: `r14_begriffe` erkennt Fragen nach Diagnose, Medikamenten oder Dosierung. `verbotsliste_ausgabe` und eine Prüfung auf Dosierungsangaben wie „400 mg“ prüfen Modellausgaben. Die Begriffe stammen aus T-17 und R-14. |

## Konfiguration

Laut Kap. 4.1 sind Regeln R-xx, Warnzeichenliste und Schwellenwerte versioniert und konfigurierbar. CHANGED: Änderungen erfordern keine fachliche Freigabe mehr, aber eine Spec-Änderung und grüne Tests.

## Offene Punkte

- TODO Team: Warnzeichen-Begriffsliste für R-10 erstellen. (CHANGED: statt Fachperson)
- TODO Team: Schwellenwerte (z. B. F3 ≥ 7, Anstieg ≥ 2 Punkte, 6 Wochen) festlegen (Kap. 8). (CHANGED: statt Fachperson)
- TODO: R-02 nennt „F5 = Ja, F6 = Ja, F7 = Ja oder F8 = Ja“. Klären, ob jede einzelne Bedingung genügt (ODER-Verknüpfung).
- TODO: Auswertungsreihenfolge der Regeln festlegen, wenn mehrere gleichzeitig zutreffen.
- TODO: Was „leichtere Alternative“ bei R-11 konkret bedeutet, ist nicht definiert.
- CHANGED: Erledigt. Die Frage, wie die R-12-Sperre „für diese Person“ ohne Einwilligung umgesetzt wird, ist im Abschnitt „Übungssperren“ entschieden.
- TODO: Rückfrage zur Schmerzstärke bei R-11: weitere Reaktion abhängig vom Wert ist nicht definiert.
- TODO: Standardantwort-Texte für R-01, R-02, R-03, R-04, R-06, R-08, R-14 formulieren.
- TODO: Welche Pflichtfragen bei R-09 mit „Warnzeichen möglich“ statt höherem Schmerzwert behandelt werden.
- TODO Team (CHANGED (2026-11-22)): Warnzeichen-Begriffe für R-10 für die neuen Körperregionen ergänzen (z. B. Rücken, Bein).
- TODO Team (CHANGED (2026-11-23)): Begriffslisten `antwort_begriffe` für A-20 prüfen, besonders die Zuordnung von Alltagsbegriffen zu Muskelgruppen (z. B. „Kreuz“ → unterer Rücken). Begriffe ohne Muskelgruppe im Katalog (z. B. „Knie“) sind bewusst nicht zugeordnet.
- TODO Team (CHANGED (2026-11-22)): Prüfen, ob R-04 (F9) und F11 für alle Körperregionen ausreichen oder regionsspezifische Ausschlüsse brauchen.
- TODO Team (CHANGED (2026-11-22)): Standardtext für R-16 formulieren. Vorläufiger Entwurf steht in data/rules/config.json. Die Warnzeichenliste in V1 ist bestätigt (F5 bis F8).
- TODO Team (CHANGED (2026-11-22)): Im Vorsorge-Modus werden die Ausschlüsse aus F11 (z. B. Bandscheibenvorfall Hals) nicht geprüft, weil F11 entfällt. Bewusst entscheiden, ob das so bleibt oder F11 auch im Vorsorge-Modus gefragt wird.
- TODO Team (CHANGED (2026-11-22)): Klären, ob im Vorsorge-Modus R-13 (zweimal „unangenehm“) zusätzlich zum Sitzungsende einen Wechsel in den Modus „bei Beschwerden“ anbieten soll.
