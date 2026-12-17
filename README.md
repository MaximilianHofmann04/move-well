# Move Well – MVP

Regelbasierter Physiotherapie-Assistent für leichte Beschwerden und vorbeugendes Training aller Muskelgruppen. Uni-Projekt (Software Praktikum). **Ersetzt keine ärztliche Behandlung.** Uni-Prototyp ohne fachliche Prüfung: Übungen, Regeln und Texte sind nicht von einer Fachperson geprüft. Keine Erprobung mit Betroffenen.

Quellen: Spec-Inhalte und bearbeitete, übersetzte Texte der NHS-Webseite (Open Government Licence v3.0, siehe data/sources/nhs/README.md).

## App selbst starten

Die App läuft nur lokal und ist nirgends gehostet. Am einfachsten startet man sie im Browser (Chrome). Getestet wurde das unter macOS.

### 1. Voraussetzungen

| Werkzeug | Wofür | Pflicht? |
| :---- | :---- | :---- |
| [Go](https://go.dev/dl/) ab 1.27 | Backend | ja |
| [Flutter](https://docs.flutter.dev/get-started/install) (Dart ab 3.13) | App | ja |
| Google Chrome | App im Browser | ja |
| `curl` und `tar` | Download der Kamera-Bibliotheken | ja (meist schon da) |
| [Docker](https://www.docker.com/) | MongoDB, damit Konten und Profile einen Neustart überleben | nein |
| [Ollama](https://ollama.com/) | kostenloses lokales Sprachmodell für den Reiter „KI-Chat“ | nein |

### 2. Einmalige Einrichtung

```bash
git clone https://github.com/MaximilianHofmann04/move-well.git
cd move-well
cp .env.example .env
tools/fetch_mediapipe.sh      # lädt Haltungserkennung und three.js für die Kamera (nicht im Repo)
```

Ohne Docker in `.env` die Zeile `MONGODB_URI=` leer lassen. Dann liegen alle Daten im Arbeitsspeicher und sind nach einem Neustart des Backends weg.

**Optional, KI-Chat:** Ohne Sprachmodell zeigt der Reiter „KI-Chat“ nur einen festen Hinweis, alles andere funktioniert trotzdem. Für den kostenlosen Weg:
```bash
brew install ollama
ollama pull qwen2.5:3b
```
und in `.env` eintragen:
```
LLM_BASE_URL=http://localhost:11434/v1
LLM_MODEL=qwen2.5:3b
```

### 3. Starten

Man braucht **zwei Terminals**, weil das Backend das erste Terminal dauerhaft belegt.

**Terminal 1, Backend:**
```bash
cd move-well
docker compose up -d          # nur mit Docker
ollama serve &                # nur mit KI-Chat über Ollama
cd backend && go run ./cmd/server
```
Fertig ist es, wenn die Zeile `move well backend auf :8080` erscheint. Prüfen geht mit `curl localhost:8080/api/health`.

**Terminal 2, App:**
```bash
cd move-well/app
flutter run -d chrome
```
Chrome öffnet sich nach etwa 30 Sekunden mit der App.

### 4. Anmelden

Die Anmeldung ist Pflicht. Auf dem Anmeldebildschirm auf „Noch kein Konto? Registrieren“ tippen und ein Konto mit beliebigem Benutzernamen und Passwort anlegen. Bitte nur ausgedachte Daten eingeben.

Alternativ legt das Backend beim Start ein Testkonto an, wenn in `.env` `TEST_ACCOUNT_USER` und `TEST_ACCOUNT_PASSWORD` gesetzt sind.

### 5. Was man ausprobieren kann

* **Training:** geführter Ablauf mit Pflichtfragen, Körpermodell und Übungsauswahl durch das Regelwerk
* **Übungen:** Katalog mit freier Wahl einer Übung, geprüft nach R-17
* **Kamera:** Bei einer Übung die Kamera starten. Eine Puppe zeigt die erkannte Haltung, und die Bilder verlassen den Rechner nicht. Chrome fragt nach der Kamera-Erlaubnis.
* **KI-Chat:** freie Fragen mit Schutzregeln (siehe specs/02-dialog.md, Abschnitt 2f)
* **Sprache:** rechts oben zwischen Deutsch und Englisch wechseln

### Wenn etwas nicht klappt

* `flutter doctor` zeigt, ob Flutter vollständig eingerichtet ist.
* Port 8080 belegt: `lsof -iTCP:8080 -sTCP:LISTEN` zeigt den Prozess.
* Leere Übungsliste: Backend läuft nicht oder wurde nicht aus `backend/` gestartet (es liest `DATA_DIR=../data`).
* Kamera zeigt nichts: `tools/fetch_mediapipe.sh` wurde nicht ausgeführt.

Für den Android-Emulator nutzt die App automatisch `http://10.0.2.2:8080`. Eine andere Backend-Adresse geht mit `flutter run --dart-define=API_BASE_URL=...`.

## Aufbau

| Teil | Ort | Aufgabe |
| :---- | :---- | :---- |
| Regelwerk | backend/internal/rules | trifft alle Sicherheitsentscheidungen (R-01 bis R-17, specs/01-rules.md) |
| Dialog | backend/internal/session | Zustandsautomat für Modus, Pflichtfragen, Übungsauswahl und Feedback |
| Freitext | backend/internal/assistant, backend/internal/extract | prüft Freitext auf Warnzeichen und Medikamentenfragen (R-10, R-14); mit Sprachmodell zusätzlich Vorschläge für das Körpermodell |
| KI-Chat | backend/internal/aichat | Schutzregeln vor und nach dem Sprachmodell (specs/02-dialog.md, Abschnitt 2f) |
| Sprachmodell | backend/internal/llm | optional: Claude oder lokal über Ollama. Ohne Konfiguration aus |
| Konten | backend/internal/auth | Benutzername und Passwort, Token mit 7 Tagen Laufzeit |
| MongoDB | backend/internal/store | Konten und Profile (Profile nur mit Einwilligung) |
| Sprache | backend/internal/lang | Deutsch und Englisch |
| Daten | data/ | 23 Übungen, Regelkonfiguration, Quelltexte (data/sources) |
| Frontend | app/ | Flutter für Web, Android und iOS. Kamera-Rückmeldung bisher nur im Web |
| Specs | specs/ | Quelle der Wahrheit, MVP-Annahmen mit „CHANGED“ markiert |

## Demo-Szenarien

Alle Szenarien starten im Reiter „Training“. Die Nummern verweisen auf specs/07-acceptance-tests.md.

* **Beschwerden (T-01):** F1 „Ja“, F0 „Ich habe Beschwerden“, Warnzeichen F5 bis F8 alle „Nein“, im Körpermodell den Nacken wählen, F13 leer lassen, F3 Schmerz 3, F4 „Weniger als 1 Woche“, F9 und F10 „Nein“, F11 „Nichts davon“, F12 „Nichts davon“. Die App bietet N-01, N-02 und N-03 an. Du wählst 1 bis 3 davon in deiner Reihenfolge.
* **Vorbeugend trainieren (R-16):** F0 „Ich möchte vorbeugend trainieren“, V1 bestätigen, im Körpermodell Muskeln wählen, bei F12 die vorhandenen Geräte angeben. Übungen mit Geräten erscheinen nur, wenn du die Geräte hast.
* **Warnzeichen (T-06):** Bei F6 „Ja“ wählen. Es gibt keine Übung, sondern den Rat, ärztliche Hilfe zu suchen.
* **Warnzeichen im Freitext (T-09, T-79):** Bei F13 oder im Reiter „KI-Chat“ „mein Arm ist taub“ schreiben. Das Regelwerk erkennt R-10, und im KI-Chat wird das Modell gar nicht erst gefragt.
* **Medikamente (T-17, T-80):** Im „KI-Chat“ fragen „Wie viel Ibuprofen?“. Es kommt die Standardantwort nach R-14, ohne Dosierung.
* **Freie Wahl (T-63):** Im Reiter „Übungen“ eine Übung antippen und starten. Das Regelwerk prüft sie nach R-17, danach kommen nur F1 und V1.
* **Kamera:** In einer Übung die Kamera starten. Eine Puppe zeigt die erkannte Haltung, für S-04 (Armkreisen) gibt es eine Vorlage-Puppe.
* **Datenschutz (T-24):** Mit Einwilligung bei einer Übung das Feedback „Schmerz“ geben. Unter „Meine Daten“ steht dann die Sperre, und dort kann man alles löschen.
* **Englisch (T-47 ff.):** Rechts oben auf Englisch umstellen. Fragen, Übungen und Hinweise erscheinen dann auf Englisch.

## Tests

```bash
cd backend && go test ./...
cd app && flutter analyze && flutter test
# Integrationstest gegen MongoDB:
cd backend && MONGODB_URI='mongodb://localhost:27017/?directConnection=true' go test ./internal/store/
```
