# 05 – Architektur und API

> Quelle: `_quelle-skizze.md`, Kap. 4.1–4.3 sowie Notizen zum Tech-Stack.
> Zugriffsrechte, Einwilligung und Löschung siehe 06-privacy.md.

## 1. Komponenten (Kap. 4.1)

| Komponente | Aufgabe |
| :---- | :---- |
| Frontend (Flutter für Web, Android und iOS; CHANGED: vorher „Web-Frontend (responsive)“) | Chat, Schritt-für-Schritt-Ansicht, Feedback-Buttons, Einwilligung, Datenverwaltung (Einsicht, Export, Löschung) |
| Backend-API | Sitzungsverwaltung, Regelwerk (Dialog-Zustandsautomat), Übungsauswahl, Validierung der Modellausgaben |
| Regelwerk und Konfiguration | versionierte Regeln R-xx, Warnzeichenliste, Schwellenwerte |
| Übungsbibliothek | Datenbank bzw. Dateien mit freigegebenen Übungen und Bildern (nur lesend im Betrieb) |
| LLM-Adapter | einzige Schnittstelle zum Modellanbieter; sendet nur minimierte Daten, prüft Antwortschema |
| Datenbank (Nutzerdaten) | verschlüsselte Speicherung von Profil und Verlauf, nur bei Einwilligung. CHANGED: Das Profil enthält auch die Übungssperren nach R-11/R-12 (01-rules.md). |
| Audit-Log | pseudonymisierte Protokolle sicherheitsrelevanter Ereignisse (z. B. R-02 ausgelöst) |

Tech-Stack: Frontend Flutter für Web, Android und iOS, Backend Go, Datenbank MongoDB. (CHANGED: Datenbank und Plattformen entschieden)

- TODO: Klären, ob die Übungsbibliothek ebenfalls in MongoDB oder als Dateien abgelegt wird (Kap. 4.1 nennt „Datenbank bzw. Dateien“). (CHANGED)

## 2. Modellanbieter (Kap. 4.2)

* Einsatz eines Anbieters mit **Rechenzentrum in der EU**, Auftragsverarbeitungsvertrag (AVV) und vertraglicher Zusicherung, dass Eingaben **nicht zum Training** verwendet werden und nicht dauerhaft gespeichert werden (bzw. Aufbewahrung minimal, soweit möglich Zero Data Retention).
* Die konkrete Anbieterauswahl wird im Meilenstein M2 dokumentiert (Kriterien: EU-Hosting, AVV, Datenverarbeitung, Kosten). Für Entwicklung und Test werden ausschließlich **synthetische Daten** verwendet.
* Das Modell erhält **keine Identifikatoren** (kein Name, keine E-Mail) und nur die für die aktuelle Aufgabe nötigen Angaben (Datenminimierung).

- TODO: Modellanbieter auswählen (M2). CHANGED (2026-12-13): Für den KI-Chat ist Claude (Anthropic) gewählt (Entscheidung von Max). Offen bleiben EU-Hosting, AVV und Aufbewahrung (06-privacy.md).

## 3. Datenfluss (vereinfacht) (Kap. 4.3)

1. Nutzer:in gibt Antwort im Frontend ein.
2. Backend verarbeitet die Eingabe: Bei Auswahlantworten direkt ins Regelwerk; bei Freitext über den LLM-Adapter zur Extraktion strukturierter Felder.
3. Regelwerk wertet aus (Warnzeichen, Ausschlüsse, Auswahl) und liefert eine Entscheidung mit Text-Baustein.
4. Optional: LLM-Adapter formuliert den Baustein um; Ergebnis wird gegen Schema und Verbotsliste geprüft.
5. Antwort geht ans Frontend; Speicherung in der Datenbank nur bei erteilter Einwilligung.

## 3a. MVP-Endpunkte (CHANGED)

CHANGED: Neuer Abschnitt. Vorläufige REST-API des MVP. Alle Antworten sind JSON. Die TODOs unten bleiben für die endgültige API offen.

| Methode und Pfad | Zweck |
| :---- | :---- |
| GET /api/health | Status, Sprachmodell an/aus (CHANGED (2026-11-22): ohne Vektorspeicher) |
| POST /api/sessions | Sitzung starten mit `consent` und optional `profile_id`. CHANGED (2026-11-23): optional `exercise_id` für ein freies Training nach R-17 (01-rules.md): Fragen F1, V1, danach direkt diese Übung, wenn das Regelwerk sie zulässt. Unbekannte Übung oder Platzhalter: 400. Die Sitzungsansicht enthält dann `free_exercise` |
| GET /api/sessions/{id} | aktuellen Zustand lesen |
| POST /api/sessions/{id}/answer | Antwort auf eine Pflichtfrage oder Rückfrage. CHANGED (2026-11-22): auch F0, V1, F12, F13; F2 als Liste von Muskelgruppen-IDs mit Seite |
| POST /api/sessions/{id}/choose | CHANGED (2026-11-22): Übungsauswahl im Zustand `auswahl`: `{ "exercise_ids": [...] }`, 1 bis 3 IDs aus der zulässigen Liste. Andere IDs ergeben 400. |
| POST /api/sessions/{id}/feedback | Feedback nach einer Übung (R-11 bis R-13) |
| POST /api/sessions/{id}/message | Freitext: erst R-10/R-14, dann RAG. CHANGED (2026-11-22): ohne RAG; greift keine Regel, fester Text. CHANGED (2026-11-23): sonst Antwortvorschlag für die aktuelle Frage (A-20), siehe unten |
| POST /api/knowledge/ask | CHANGED (2026-11-22): entfällt |
| POST /api/chat | CHANGED (2026-12-13): KI-Chat (02-dialog.md, Abschnitt 2f), nur angemeldet. Siehe unten |
| GET /api/exercises | Übungsbibliothek lesen (nur lesend) |
| GET /api/catalog | CHANGED (2026-11-22): Muskelgruppen- und Gerätekatalog (03-exercise-schema.md, Abschnitte 5 und 6) für Körpermodell und F12 |

CHANGED (2026-11-22): Die Sitzungsansicht erhält die Felder `mode` (vorbeugend/beschwerden), im Zustand `auswahl` die Liste `candidates` (zulässige Übungen nach R-07), `choice_max` (Höchstzahl, Schwelle `max_uebungen`) und einen Hinweis nach A-13. Die Reihenfolge in `exercise_ids` ist die Reihenfolge der Übungen. Im Profil steht unter `exercises` die eigene Auswahl. Das Feld `erklaerung` entfällt. Neue Fragetypen: `mode`, `confirm` (V1), `bodymap` (F2), `equipment` (F12, Mehrfachauswahl), `text` (F13).

CHANGED (2026-11-22): Antwortformat von F2 (`bodymap`): Liste mit mindestens einem Eintrag aus
* `<muskel>_links` / `<muskel>_rechts` für seitenpaarige Muskelgruppen, `<muskel>` für mittige (03-exercise-schema.md, Abschnitt 5; A-16),
* `bereich:<bereich>` für „Weiß nicht genau“ (A-14), wählt alle Muskelgruppen des Bereichs,
* CHANGED (2026-12-13): `ganzkoerper` entfällt (A-15) und wird als ungültig abgelehnt (400).
Die Frage liefert alle erlaubten Werte mit Bezeichnung als `options`. Das Körpermodell liegt in app/assets/body/ (eigene Zeichnung, erzeugt mit tools/bodygen.py); jede Muskelfläche trägt die Auswahl-ID als `id`. In der Vorderansicht ist die linke Bildhälfte die rechte Körperseite.

CHANGED (2026-11-23): Antwort von `POST /message`: `{ "reply": {...}, "session": {...} }`. `reply.mode` ist `regel` (R-10, R-14), `vorschlag` (A-20) oder `fest`. Bei `vorschlag` enthält `reply.vorschlag`:
* `frage`: ID der Frage, für die der Vorschlag gilt,
* `antwort`: genau der Wert, den die App bei Bestätigung an `POST /answer` schickt (Text, Zahl oder Liste),
* `label`: lesbare Antwort für „Meinst du: …?“,
* `art`: `antwort` (Bestätigung per Knopf) oder `markiert` (Körpermodell: Muskeln sind in `question.vorauswahl` markiert, es zählt „Weiter“).
Der Vorschlag ändert keine Antwort. Gilt er nicht mehr für die aktuelle Frage, zeigt die App den Knopf nicht mehr an. `question.vorauswahl` gibt es jetzt auch bei F2 (gemerkte Körperbereiche aus dem Chat).

CHANGED (2026-11-23): Sprache (02-dialog.md, Abschnitt 2b). Alle Endpunkte akzeptieren den Abfrageparameter `lang` mit `de` (Standard) oder `en`, andere Werte gelten als `de`. Die Sprache wird nicht in der Sitzung gespeichert, sondern gilt nur für die eine Antwort. Übersetzt werden in der Sitzungsansicht `question` (Text, Hinweis, `items`, Bezeichnungen der `options`), `notices[].text`, `decision.texts` und `ki_hinweis`, in `POST /message` zusätzlich `reply.text` und `reply.vorschlag.label`, in `GET /api/catalog` die Bezeichnungen (`label`). Werte, IDs, Regeln und Zustand sind in beiden Sprachen gleich. Für einen Sprachwechsel mitten in der Sitzung liest die App `GET /api/sessions/{id}?lang=…` neu. CHANGED (2026-11-23): Auch Übungen (`candidates`, `exercise`, `GET /api/exercises`) kommen in der gewählten Sprache (Feld `en`, 03-exercise-schema.md). Nur Fehlermeldungen (`error`) bleiben deutsch.

CHANGED (2026-12-13): `POST /api/chat` (KI-Chat):
* Anfrage: `{ "messages": [ { "role": "user" | "assistant", "text": "…" } ] }`, 1 bis 20 Einträge, jeder Text höchstens 2000 Zeichen und nicht leer, der letzte Eintrag ist `user`. Sonst 400. Ohne Anmeldung 401.
* Antwort: `{ "reply": { "text": "…", "mode": "ki" | "regel" | "fest", "rule": "R-10" | "R-14" | "R-15" | "", "notruf": bool, "exercise_ids": ["…"] } }`.
* `regel`: R-10 oder R-14 hat gegriffen, kein Modellaufruf. `fest`: kein Key (`ki_aus`), Ausgabe verworfen (`ki_verworfen`) oder Fehler des Modells (R-15). `ki`: geprüfte Modellantwort; Marken `[[ID]]` sind durch Übungsnamen ersetzt, `exercise_ids` nennt die Übungen in Reihenfolge ohne Doppelte.
* Ans Modell gehen nur der Systemprompt (Regeln, Liste der Übungen mit ID, Name und Bereich in der Sprache der Anfrage) und die Nachrichten. Keine Konto-, Profil- oder Sitzungsdaten. Nichts wird gespeichert.
* Anbieter: Claude über die Anthropic API (offizielles Go-SDK). Key nur in .env als `ANTHROPIC_API_KEY`, Modell optional `ANTHROPIC_MODEL` (Standard `claude-opus-5-5`). CHANGED (2026-12-13): Ohne Anthropic-Key nutzt der KI-Chat den OpenAI-kompatiblen Adapter (`LLM_BASE_URL`, `LLM_MODEL`, optional `LLM_API_KEY`), z. B. kostenlos ein lokales Modell über Ollama (`LLM_BASE_URL=http://localhost:11434/v1`, `LLM_MODEL=qwen2.5:3b`; Entscheidung von Max: nichts bezahlen). Ist beides gesetzt, gilt Claude. Ohne beides ist der KI-Chat aus. `GET /api/health` meldet `ki_chat` (an/aus).

CHANGED (2026-11-22): Bewegungsrückmeldung und Spracheingabe laufen nur in der App. Das Backend erhält keine Kamerabilder, keine Haltungsdaten und keine Audiodaten.
| GET /api/profiles/{id} | Einsicht in gespeicherte Daten |
| GET /api/profiles/{id}/export | Export als JSON |
| DELETE /api/profiles/{id} | Löschung und Widerruf |

* Identifikation: Vorläufig erhält die App bei Einwilligung eine zufällige, pseudonyme Profil-ID und speichert sie lokal. Das ersetzt keine Authentifizierung (TODO unten bleibt offen). CHANGED (2026-11-23): Ersetzt durch Konten, siehe Abschnitt 3b.
* Sitzungen liegen nur im Arbeitsspeicher des Backends. Profile liegen in MongoDB, ohne MONGODB_URI im Arbeitsspeicher.
* Sprachmodell: Ein OpenAI-kompatibler Adapter ist über LLM_BASE_URL, LLM_MODEL und LLM_API_KEY in .env konfigurierbar. Ohne Konfiguration ist er aus. Die Anbieterauswahl (M2) bleibt offen.

## 3b. Konten und Anmeldung (CHANGED (2026-11-23))

CHANGED (2026-11-23): Neuer Abschnitt. Entscheidung von Max am 2026-11-23: Die App ist nur mit Konto nutzbar. Anmeldung mit Benutzername und Passwort, ohne E-Mail. Datenschutz siehe 06-privacy.md, Abschnitt 9.

| Methode und Pfad | Zweck |
| :---- | :---- |
| POST /api/auth/register | `{ "username", "password" }` → 201 `{ "token", "account": { "username", "profile_id" } }`. 400 bei ungültigen Angaben, 409 wenn der Benutzername vergeben ist |
| POST /api/auth/login | `{ "username", "password" }` → 200 wie oben. Falsche Angaben: 401 mit derselben Meldung, egal ob Benutzername oder Passwort falsch ist. Nach 5 Fehlversuchen in Folge ist das Konto 1 Minute gesperrt: 429 |
| POST /api/auth/logout | Token ungültig machen |
| GET /api/auth/me | angemeldetes Konto |
| DELETE /api/auth/account | Konto löschen: Profil, Verlauf, Feedback, Sperren, Sitzungen, alle Tokens und das Konto selbst |

* Benutzername: 3 bis 32 Zeichen aus a–z, 0–9, `.`, `_`, `-`; Groß-/Kleinschreibung zählt nicht (gespeichert klein). Passwort: 8 bis 72 Zeichen.
* Passwörter werden nur als bcrypt-Hash gespeichert. Das Token ist eine Zufallszahl (32 Byte); gespeichert wird nur ihr SHA-256-Hash mit Ablaufzeit (7 Tage). Mit MongoDB liegen Konten und Tokens in den Collections `accounts` und `auth_tokens` und bleiben über Neustarts erhalten; ohne MONGODB_URI im Arbeitsspeicher.
* Die App schickt das Token als `Authorization: Bearer <token>`. Ohne gültiges Token antworten `/api/sessions…` und `/api/profiles…` mit 401. Öffentlich bleiben `/api/health`, `/api/catalog`, `/api/exercises` und die Endpunkte zum Registrieren und Anmelden.
* Jedes Konto hat eine feste, zufällige Profil-ID. `POST /api/sessions` nimmt sie aus dem Konto; ein `profile_id` im Body wird ignoriert. Sitzungen und Profile anderer Konten liefern 404.
* Testkonto: Sind `TEST_ACCOUNT_USER` und `TEST_ACCOUNT_PASSWORD` in .env gesetzt, legt das Backend beim Start dieses Konto an, falls es noch nicht existiert. Nur synthetische Daten. Die Zugangsdaten stehen nur in .env, nicht im Repo.

## 4. API-Schnittstellen

Die Skizze enthält keine API-Definition. Aus den Komponenten und Screens ergeben sich nur die Funktionsbereiche, nicht die Endpunkte.

- TODO: Endpunkte für Sitzung (Start, Antwort senden, Feedback senden, Sitzungsende) definieren.
- TODO: Endpunkte für Datenverwaltung (Einsicht, Export, Löschung, Einwilligung erteilen/widerrufen) definieren.
- TODO: Sitzungsbezogene Übungssperren ohne Einwilligung im Sitzungszustand halten, nicht in MongoDB. Ablage festlegen. (CHANGED)
- CHANGED: Entfällt, keine Fachperson.
- TODO: Request- und Response-Formate festlegen.
- CHANGED (2026-11-23): Erledigt durch Abschnitt 3b (Konten mit Benutzername und Passwort). Offen bleibt: TODO Team: Passwort vergessen (ohne E-Mail nicht möglich), Passwort ändern.
- TODO: Exportformat festlegen.
- TODO: Schema des LLM-Adapters für Extraktion (strukturierte Felder) und Umformulierung festlegen.
- TODO: Inhalt und Aufbewahrung des Audit-Logs festlegen.
