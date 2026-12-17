# 04 – RAG / Wissensbasis

> **CHANGED (2026-11-22): Entfällt.** Entscheidung des Teams am 2026-11-22: Das MVP enthält keine Wissensbasis und kein RAG mehr. Übungen kommen nur aus data/exercises/ (03-exercise-schema.md), Erklärungen zu Regelentscheidungen nur aus den festen Texten in data/rules/config.json.
>
> Folgen für die Umsetzung:
> * Entfernt werden: data/knowledge/, das Paket backend/internal/knowledge, der Endpunkt POST /api/knowledge/ask, das Feld `erklaerung` in der Sitzungsansicht, der Wissens-Screen der App und die Vektorsuche in MongoDB.
> * Freitext wird weiter nach R-10 und R-14 geprüft. Greift keine Regel, antwortet ein fester Text (02-dialog.md, Abschnitt 2a).
> * data/sources/nhs/ bleibt als Quelle für Übungen erhalten.
> * Die Tests T-25 bis T-28 entfallen (07-acceptance-tests.md).
>
> Der folgende Text bleibt nur zur Nachvollziehbarkeit stehen und gilt nicht mehr.

> Quelle: `_quelle-skizze.md`, Notizen am Ende der Skizze („Knowledge Base?“, „RAG“) und Kap. 7 („geprüfte Wissensbasis“).

## Vorhandene Angaben

* Notiz: „Knowledge Base?“ (mit Fragezeichen, also offen)
* Notiz: RAG, Referenz: [https://cloud.google.com/use-cases/retrieval-augmented-generation](https://cloud.google.com/use-cases/retrieval-augmented-generation)
* Nicht funktionale Anforderung Qualität (Kap. 7): kuratierte Übungsbibliothek und geprüfte Wissensbasis statt freier Generierung.

## Grundsatz (CHANGED)

CHANGED: Festgelegt. RAG erklärt und formuliert nur. Alle Entscheidungen trifft das Regelwerk, also Warnzeichen, Ausschlüsse, Übungsauswahl und Abbruch. RAG-Inhalte dürfen keine Entscheidung des Regelwerks ändern, abschwächen oder ersetzen.

## MVP-Entscheidung (CHANGED)

CHANGED: Neuer Abschnitt. Entscheidung des Teams am 2026-11-08: Das MVP enthält eine Wissensbasis mit RAG. Damit ist das erste TODO unten erledigt.

* **Zweck:** (1) Regelentscheidungen erklären. Jede Entscheidung bekommt die Abschnitte der Wissensbasis, die mit ihrer Regel-ID verschlagwortet sind. (2) Fragen der Nutzer:innen zum Angebot beantworten, zum Beispiel zum Ablauf, zu Warnzeichen oder zum Datenschutz.
* **Inhalt:** Markdown-Dateien in data/knowledge/. Sie enthalten nur Inhalte aus diesen Specs, der Skizze und lizenzierten Quellen (CHANGED: NHS-Texte), keine erfundenen medizinischen Inhalte. Jede Datei hat Status `entwurf` und nennt ihre Quelle und Lizenz.
* **Reihenfolge:** Das Regelwerk prüft jede Frage zuerst auf R-10 und R-14. Nur wenn keine Regel greift, antwortet RAG.
* **Antwort:** Ohne Sprachmodell gibt RAG die passendsten Abschnitte wörtlich mit Quelle aus (extraktiv). Mit Sprachmodell darf das Modell nur diese Abschnitte umformulieren. Die Ausgabe wird gegen die Verbotsliste geprüft. Bei Verstoß oder Ausfall gilt die extraktive Antwort (R-15).
* **Kein Treffer:** Liegt kein Abschnitt über der Ähnlichkeitsschwelle, sagt das System das und erfindet nichts. CHANGED: Der feste Text weist darauf hin, dass Move Well nur eine Physiotherapie-App für Nacken und Schulter ist.
* **Quellen (CHANGED):** Zusätzlich zu den Spec-Inhalten enthält die Wissensbasis bearbeitete und übersetzte Texte der NHS-Webseite (Open Government Licence v3.0, siehe 03-exercise-schema.md Abschnitt 1a). Sie haben Status `entwurf` und sind nicht fachlich geprüft.
* **Technik:** MongoDB Atlas Vector Search (`$vectorSearch`), lokal über das Docker-Image mongodb/mongodb-atlas-local. Ohne MongoDB nutzt das Backend einen In-Memory-Index mit gleichem Verhalten.
* **Embeddings:** Vorläufig ein lokales, deterministisches Hash-Embedding im Go-Code. Es sendet keine Daten an Dritte, versteht aber keine Synonyme.
* **Nachsortierung (CHANGED):** Treffer über der Schwelle werden nachsortiert. Abschnitte, deren Überschrift dieselben Begriffe und denselben Fragetyp hat (z. B. „Was ist …“), rücken nach vorne. Die Schwelle gegen fachfremde Fragen hängt nur von der Ähnlichkeit ab.
* **Keine Übungsanleitungen (CHANGED):** Die Wissensbasis enthält keine Übungen und keine Übungsnamen. Anleitungen gibt es nur in data/exercises/, ausgewählt vom Regelwerk. Sonst könnte RAG nach R-02 eine Übung liefern (T-25). Ein Test prüft das.

## Rahmen aus anderen Kapiteln

Diese Punkte stehen nicht im RAG-Kontext der Skizze, begrenzen aber jede Wissensbasis:

* Sicherheitsrelevante Entscheidungen trifft das Regelwerk, nicht das Modell (Kap. 3.1, siehe 00-constitution.md).
* Das Modell darf keine Übungen außerhalb der Bibliothek erfinden oder ändern (Kap. 3.1).
* Das Modell erhält keine Identifikatoren und nur die für die aktuelle Aufgabe nötigen Angaben (Kap. 4.2, siehe 05-api.md).

## Offene Punkte

- CHANGED: Erledigt. RAG ist im MVP vorgesehen (siehe „MVP-Entscheidung“).
- TODO: Zweck im Detail festlegen. Durch den Grundsatz oben ist RAG auf Erklären und Formulieren begrenzt. Offen ist, was genau erklärt wird. (CHANGED)
- TODO: Inhalt der Wissensbasis festlegen und wer sie prüft und freigibt. Vorläufig enthält sie nur Spec-Inhalte mit Status `entwurf`. (CHANGED)
- TODO: Embedding-Modell für den Betrieb und Hosting in der EU. Vektor-Datenbank ist MongoDB Vector Search (siehe oben). (CHANGED)
- TODO: Abgrenzung zur Übungsbibliothek (Kap. 2) klären.
