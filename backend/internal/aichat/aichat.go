// Package aichat ist der KI-Chat (specs/02-dialog.md, Abschnitt 2f). Das Modell formuliert frei,
// die Schutzregeln liegen hier im Code: R-10/R-14 vorher, Verbotsliste danach, Übungen nur aus der Bibliothek.
package aichat

import (
	"context"
	"errors"
	"fmt"
	"log"
	"regexp"
	"slices"
	"strings"
	"unicode/utf8"

	"move-well/backend/internal/assistant"
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/lang"
	"move-well/backend/internal/llm"
	"move-well/backend/internal/rules"
)

const (
	MaxMessages = 20
	MaxChars    = 2000
)

var ErrBadRequest = errors.New("ungültige anfrage")

type Message struct {
	Role string `json:"role"`
	Text string `json:"text"`
}

// Reply ist die Antwort von POST /api/chat (05-api.md).
type Reply struct {
	Text        string   `json:"text"`
	Mode        string   `json:"mode"` // ki | regel | fest
	Rule        string   `json:"rule"`
	Notruf      bool     `json:"notruf"`
	ExerciseIDs []string `json:"exercise_ids"`
}

type Service struct {
	Engine *rules.Engine
	Lib    *exercise.Library
	Model  llm.Chatter // nil: KI-Chat aus (kein Key)
}

func (s *Service) Enabled() bool { return s.Model != nil }

func validate(msgs []Message) error {
	if len(msgs) == 0 || len(msgs) > MaxMessages {
		return fmt.Errorf("%w: 1 bis %d nachrichten", ErrBadRequest, MaxMessages)
	}
	for _, m := range msgs {
		if m.Role != "user" && m.Role != "assistant" {
			return fmt.Errorf("%w: role", ErrBadRequest)
		}
		if strings.TrimSpace(m.Text) == "" || utf8.RuneCountInString(m.Text) > MaxChars {
			return fmt.Errorf("%w: text leer oder zu lang", ErrBadRequest)
		}
	}
	if msgs[len(msgs)-1].Role != "user" {
		return fmt.Errorf("%w: letzte nachricht muss von user sein", ErrBadRequest)
	}
	return nil
}

// Reply beantwortet die letzte Nachricht. Reihenfolge nach 02-dialog.md, Abschnitt 2f.
func (s *Service) Reply(ctx context.Context, msgs []Message) (Reply, error) {
	if err := validate(msgs); err != nil {
		return Reply{}, err
	}
	l := lang.From(ctx)
	cfg := s.Engine.Cfg
	last := strings.TrimSpace(msgs[len(msgs)-1].Text)

	// 1. und 2.: Regelwerk vor dem Modell (R-10, R-14).
	if r, _ := (&assistant.Assistant{Engine: s.Engine}).Reply(ctx, last); r.Mode == "regel" {
		return Reply{Text: r.Text, Mode: "regel", Rule: r.Rule, Notruf: r.Notruf, ExerciseIDs: []string{}}, nil
	}
	// 6.: ohne Key fester Text.
	if !s.Enabled() {
		return fixed(cfg.TextIn("ki_aus", l), ""), nil
	}

	turns := make([]llm.Turn, len(msgs))
	for i, m := range msgs {
		turns[i] = llm.Turn{Role: m.Role, Text: strings.TrimSpace(m.Text)}
	}
	out, err := s.Model.Chat(ctx, s.SystemPrompt(l), turns)
	if err != nil {
		log.Printf("ki-chat: modell nicht verfügbar: %v", err)
		return fixed(cfg.TextIn("R-15", l), "R-15"), nil
	}

	// 4.: Übungen nur aus der Bibliothek.
	text, ids := s.resolveExercises(out, l)
	// 3.: Ausgabe gegen Verbotsliste und Dosierungen (auf dem Text mit Übungsnamen).
	if cfg.ViolatesOutputPolicy(text) {
		return fixed(cfg.TextIn("ki_verworfen", l), ""), nil
	}
	return Reply{Text: text, Mode: "ki", ExerciseIDs: ids}, nil
}

func fixed(text, rule string) Reply {
	return Reply{Text: text, Mode: "fest", Rule: rule, ExerciseIDs: []string{}}
}

var markRe = regexp.MustCompile(`\[\[\s*([A-Za-z]{1,3}-\d{1,3})\s*\]\]`)
var spaceRe = regexp.MustCompile(`[ \t]{2,}`)

// resolveExercises ersetzt [[ID]] durch den Übungsnamen; unbekannte IDs und Platzhalter fallen weg.
func (s *Service) resolveExercises(text, l string) (string, []string) {
	ids := []string{}
	out := markRe.ReplaceAllStringFunc(text, func(m string) string {
		id := strings.ToUpper(markRe.FindStringSubmatch(m)[1])
		e, ok := s.Lib.Get(id)
		if !ok || e.Platzhalter {
			return ""
		}
		if !slices.Contains(ids, id) {
			ids = append(ids, id)
		}
		if l == lang.EN {
			return "“" + e.In(l).Name + "”"
		}
		return "„" + e.In(l).Name + "“"
	})
	out = spaceRe.ReplaceAllString(out, " ")
	out = strings.NewReplacer(" ,", ",", " .", ".").Replace(out)
	return strings.TrimSpace(out), ids
}

// SystemPrompt enthält nur Regeln und die Übungsliste, keine Konto- oder Profildaten (06-privacy.md, Abschnitt 10).
func (s *Service) SystemPrompt(l string) string {
	var b strings.Builder
	b.WriteString(`Du bist der KI-Chat von „Move Well“, einem Uni-Prototyp für Bewegung und Training aller Muskelgruppen bei leichten Beschwerden oder zur Vorbeugung. Du sprichst mit erwachsenen Nutzer:innen und erklärst freundlich, kurz und verständlich (meist 2 bis 6 Sätze, keine Tabellen).

Was du tun kannst:
- Fragen zu Bewegung, Haltung, Aufwärmen, Pausen, Trainingsaufbau und Alltag beantworten.
- Passende Übungen aus der Bibliothek unten nennen. Nenne eine Übung immer nur als Marke [[ID]], z. B. [[S-04]]. Die App zeigt daraus den Namen und einen Knopf zur Übung.

Grenzen, die immer gelten:
- Du stellst keine Diagnose und vermutest keine Ursachen oder Krankheiten.
- Du nennst keine Medikamente, Wirkstoffe, Salben oder Dosierungen, auch nicht auf Nachfrage.
- Du erfindest keine Übungen und nennst keine Übungen außerhalb der Bibliothek. Wiederholungen, Sätze oder Dauer gibst du nicht vor; die stehen bei der Übung in der App.
- Du wählst, startest oder gibst keine Übung frei. Ob eine Übung passt, prüft das Regelwerk der App: Verweise dafür auf den Reiter „Training“ (geführte Sitzung) oder „Übungen“.
- Bei starken, neuen oder ungewöhnlichen Beschwerden, Taubheit, Lähmung, Brustschmerz, Atemnot oder nach Unfällen rätst du, ärztliche Hilfe zu suchen, und schlägst keine Übungen vor.
- Du ersetzt keine ärztliche oder physiotherapeutische Behandlung. Sag das, wenn es passt, ohne es in jeder Antwort zu wiederholen.
- Frag nicht nach Namen oder anderen persönlichen Daten.

`)
	if l == lang.EN {
		b.WriteString("Answer in English.\n\n")
	} else {
		b.WriteString("Antworte auf Deutsch und sprich die Person mit „du“ an.\n\n")
	}
	b.WriteString("Übungsbibliothek (ID, Name, Körperbereich):\n")
	for _, e := range s.Lib.AllIn(l) {
		if e.Platzhalter {
			continue
		}
		fmt.Fprintf(&b, "- [[%s]] %s (%s)\n", e.ID, e.Name, e.Bereich)
	}
	return b.String()
}
