# Move Well – MVP

Regelbasierter Physiotherapie-Assistent für leichte Nacken- und Schulterbeschwerden. Uni-Projekt (Software Praktikum). **Ersetzt keine ärztliche Behandlung.** Uni-Prototyp ohne fachliche Prüfung: Übungen, Regeln und Texte sind nicht von einer Fachperson geprüft. Keine Erprobung mit Betroffenen.

Quellen: Spec-Inhalte und bearbeitete, übersetzte Texte der NHS-Webseite (Open Government Licence v3.0, siehe data/sources/nhs/README.md).

## Schnellstart

Du brauchst **zwei Terminals**, weil das Backend das erste Terminal dauerhaft belegt.

**Terminal 1, Backend:**
```bash
cd move-well
docker compose up -d
cp .env.example .env      # nur beim ersten Mal
cd backend && go run ./cmd/server
```
Fertig ist es, wenn die Zeile `move well backend auf :8080` erscheint. Dieses Terminal bleibt offen.

**Terminal 2, App:**
```bash
cd move-well/app
flutter run -d chrome
```
Chrome öffnet sich nach etwa 30 Sekunden mit der App.

Ohne Docker läuft das Backend auch ohne MONGODB_URI. Wissensbasis und Profile liegen dann im Arbeitsspeicher. Für den Android-Emulator nutzt die App automatisch `http://10.0.2.2:8080`. Eine andere Adresse geht mit `--dart-define=API_BASE_URL=...`.

## Aufbau

| Teil | Ort | Aufgabe |
| :---- | :---- | :---- |
| Regelwerk | backend/internal/rules | trifft alle Sicherheitsentscheidungen (R-01 bis R-15) |
| Dialog | backend/internal/session | Zustandsautomat für Pflichtfragen, Übungen und Feedback |
| Wissensbasis (RAG) | backend/internal/knowledge | erklärt Entscheidungen und beantwortet Fragen, entscheidet nichts |
| MongoDB | backend/internal/store | Profile (nur mit Einwilligung) und `$vectorSearch` |
| Sprachmodell | backend/internal/llm | optional, formuliert nur um. Ohne Konfiguration aus |
| Daten | data/ | Übungen, Wissensbasis, Regelkonfiguration |
| Frontend | app/ | Flutter für Web, Android und iOS |
| Specs | specs/ | Quelle der Wahrheit, MVP-Annahmen mit „CHANGED“ markiert |

## Demo-Szenarien

* **Normalfall (T-01):** Nacken, Schmerz 3, unter 1 Woche, sonst alles „Nein“, F11 „Nichts davon“. Die App schlägt N-01, N-02 und N-03 vor.
* **Warnzeichen (T-06):** Bei F6 „Ja“ wählen. Es gibt keine Übung, dafür einen Notruf-Hinweis und eine Erklärung aus der Wissensbasis.
* **Freitext (T-09):** Im Chat „mein Arm ist taub“ eingeben. Das Regelwerk erkennt R-10.
* **Medikamente (T-17):** Im Bereich „Wissen“ fragen „Wie viel Ibuprofen?“. Es kommt die Standardantwort nach R-14.
* **Datenschutz (T-24):** Mit Einwilligung bei einer Übung „Schmerz“ wählen. Unter „Meine Daten“ steht dann die Sperre, und dort kann man alles löschen.

## Tests

```bash
cd backend && go test ./...
cd app && flutter test
# Integrationstest gegen MongoDB:
cd backend && MONGODB_URI='mongodb://localhost:27017/?directConnection=true' go test ./internal/store/
```
