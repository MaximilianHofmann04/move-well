# Arbeitsstand Move Well

Übergabe zwischen Arbeitssitzungen. **Zuerst lesen, am Ende jeder Sitzung aktualisieren.**
Wahrheit bleiben die Specs in specs/. Diese Datei sagt nur, wo wir stehen und was als Nächstes kommt.

Letzte Aktualisierung: 2026-11-22 · Branch: `umbau/alle-muskelgruppen` (noch nicht nach `main` gemergt)

## App starten

Zwei Terminals, weil das Backend das erste dauerhaft belegt.

```bash
# Terminal 1: Backend
cd move-well
docker compose up -d          # MongoDB für Profile; optional, ohne läuft alles im Arbeitsspeicher
cp .env.example .env          # nur beim ersten Mal; MONGODB_URI leer lassen = in-memory
cd backend && go run ./cmd/server
# fertig bei: "move well backend auf :8080"

# Terminal 2: App
cd move-well/app
flutter run -d chrome         # Web; Android-Emulator nutzt automatisch http://10.0.2.2:8080
```

Andere Backend-Adresse: `flutter run --dart-define=API_BASE_URL=http://...`.
Prüfen, ob das Backend läuft: `curl localhost:8080/api/health`.

## Tests

```bash
cd backend && go test ./...      # Regelwerk, Sitzung, API, Bibliothek
cd app && flutter analyze && flutter test
# MongoDB-Integrationstest (nur mit laufendem Docker):
cd backend && MONGODB_URI='mongodb://localhost:27017/?directConnection=true' go test ./internal/store/
```

Regel aus CLAUDE.md: Erst Spec, dann Tests, dann Code. Weiter erst, wenn alles grün ist.

## Arbeitsplan des Umbaus (9 Wünsche vom 2026-11-22)

| # | Schritt | Status |
| :-- | :-- | :-- |
| 0 | Specs anpassen (00–08) | erledigt |
| 1 | Übungsschema (`muskeln`, `geraete`, `modus`, `video`, `bewegungskriterien`), Kataloge, RAG entfernt | erledigt (Commit c8e67f8) |
| 2 | Modus-Frage F0, Vorsorge-Modus mit V1 (R-16, A-18, A-19) | erledigt, Tests grün |
| 3 | Geräte-Frage F12 und Filter R-07 (c) | offen, **als Nächstes** |
| 5 | Übungsauswahl durch Nutzer:in: Zustand `auswahl`, `POST /sessions/{id}/choose`, A-13 | offen |
| 4 | Körpermodell F2 (SVG vorne/hinten, Muskel-IDs mit Seite), `GET /api/catalog`, F13 Freitext | offen |
| 6 | Übungsansicht: Zielmuskeln am Körpermodell, Video-Platzhalter | offen |
| 7 | Spracheingabe (`speech_to_text`) an jedem Textfeld, Hinweis nach 06-privacy §7 | offen |
| 8 | Bibliothek auf ca. 100 Übungen: **wartet auf Übungen vom Team** | blockiert |
| 9 | Bewegungsrückmeldung per Kamera (08-bewegungsfeedback.md), Winkelkriterien später | offen |

Reihenfolge: 3 → 5 → 4 → 6 → 7 → 9, dann 8 sobald Übungen da sind.

### Hinweise für die nächsten Schritte

* **Schritt 3:** F12 als Fragetyp `equipment` (Mehrfachauswahl + „Nichts davon“) ans Ende beider Reihenfolgen in backend/internal/session/questions.go (`orderBeschwerden`, `orderVorsorge`, `orderModusWechsel`). Filter mit `Exercise.NeedsOnly` in `rules.Engine.Eligible`. Tests T-34 (synthetische Bibliothek). T-29 dann um F12 ergänzen.
* **Schritt 5:** Heute plant `Evaluate` die ersten 3 Übungen automatisch (`s.plan`). Neu: Zustand `auswahl` mit `candidates` (alle zulässigen, nach Priorität), Nutzer:in wählt 1–3, Backend prüft. Tests T-01/T-02/T-03 und alle `run(...)`-Tests in session_test.go müssen dann einen `choose`-Schritt bekommen. T-32, T-33, T-35.
* **Schritt 4:** F2 ist noch die alte Auswahl (nacken/schulter_links/…/anderes) und `rules.areas()` bildet sie auf Bereiche ab. Neu: Liste von Auswahl-IDs wie `nacken_links`, zerlegt mit `exercise.SplitSide`, Filter mit `Exercise.TargetsAny`. `areas()` und A-09 entfallen dann. Danach F13 und optional die Muskel-Vorauswahl durch das Sprachmodell (R-15, T-38).
* Die App rendert `mode` und `confirm` wie `choice`. V1 zeigt `items` als Warnzeichenliste.

## Offene Entscheidungen fürs Team (nicht selbst beantworten)

Volle Liste: `grep -rn "TODO Team" specs/`. Die wichtigsten für den Umbau:

* ca. 100 Übungen liefern, mit Quelle und Lizenz, und das Kriterium „unumstritten“ festlegen (03 §7)
* Warnzeichen und Ausschlüsse für Rücken, Hüfte, Bein usw. (00 §9, 01)
* Im Vorsorge-Modus werden F11-Ausschlüsse nicht geprüft. Soll das so bleiben? (01)
* Text von R-16 (Entwurf in data/rules/config.json)
* R-11/A-08 und R-13 im Vorsorge-Modus bestätigen (02, 01)
* Winkelkriterien der Bewegungsrückmeldung pro Übung (08)
* Datenschutz: Spracherkennung über Google/Apple-Server zulässig? (06 §7)

## Bekannte Zwischenzustände

* Die 6 alten Übungen (N-01 bis N-03, S-01 bis S-03) gelten vorläufig für beide Modi. S-03 ist ein Platzhalter.
* Der Abdeckungsbericht (`go test ./internal/exercise -v -run Abdeckung`) zeigt 18 von 21 Muskelgruppen mit weniger als 2 Übungen. Das ist bis zu Schritt 8 so erwartet.
* `docker-compose.yml` nutzt noch das Image mongodb-atlas-local. Vector Search wird nicht mehr gebraucht; ein normales `mongo`-Image würde reichen.
* Das Paket backend/internal/llm wird zurzeit nirgends genutzt. Es ist für F13 (Schritt 4) vorgesehen.
