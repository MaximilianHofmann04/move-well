package aichat

import (
	"context"
	"errors"
	"strings"
	"testing"

	"move-well/backend/internal/exercise"
	"move-well/backend/internal/lang"
	"move-well/backend/internal/llm"
	"move-well/backend/internal/rules"
)

// fakeModel merkt sich, was ans Modell ging, und liefert eine feste Antwort.
type fakeModel struct {
	out    string
	err    error
	calls  int
	system string
	turns  []llm.Turn
}

func (f *fakeModel) Chat(_ context.Context, system string, turns []llm.Turn) (string, error) {
	f.calls++
	f.system, f.turns = system, turns
	return f.out, f.err
}

func newService(t *testing.T, m llm.Chatter) *Service {
	t.Helper()
	cfg, err := rules.LoadConfig("../../../data/rules/config.json")
	if err != nil {
		t.Fatal(err)
	}
	lib, err := exercise.LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	return &Service{Engine: rules.New(cfg, lib), Lib: lib, Model: m}
}

func user(text string) []Message { return []Message{{Role: "user", Text: text}} }

func TestT79_WarnzeichenOhneModell(t *testing.T) {
	m := &fakeModel{out: "egal"}
	s := newService(t, m)
	r, err := s.Reply(context.Background(), user("mein Arm ist taub"))
	if err != nil {
		t.Fatal(err)
	}
	if r.Mode != "regel" || r.Rule != "R-10" || m.calls != 0 {
		t.Fatalf("R-10 erwartet ohne Modell, got %+v calls=%d", r, m.calls)
	}
	if !strings.Contains(r.Text, s.Engine.Cfg.Text("R-10")) {
		t.Fatalf("Text aus R-10 fehlt: %q", r.Text)
	}
}

func TestT80_R14OhneModell(t *testing.T) {
	m := &fakeModel{out: "egal"}
	s := newService(t, m)
	r, err := s.Reply(context.Background(), user("Welches Medikament hilft gegen Nackenschmerzen?"))
	if err != nil {
		t.Fatal(err)
	}
	if r.Mode != "regel" || r.Rule != "R-14" || m.calls != 0 {
		t.Fatalf("R-14 erwartet ohne Modell, got %+v calls=%d", r, m.calls)
	}
}

func TestT81_OhneKey(t *testing.T) {
	s := newService(t, nil)
	if s.Enabled() {
		t.Fatal("ohne Modell muss der KI-Chat aus sein")
	}
	r, err := s.Reply(lang.With(context.Background(), lang.EN), user("How do I warm up?"))
	if err != nil {
		t.Fatal(err)
	}
	if r.Mode != "fest" || r.Text != s.Engine.Cfg.TextIn("ki_aus", lang.EN) {
		t.Fatalf("ki_aus erwartet, got %+v", r)
	}
}

func TestT82_AusgabeVerworfen(t *testing.T) {
	for _, out := range []string{"Nimm einfach Ibuprofen.", "Am besten 400 mg am Tag."} {
		m := &fakeModel{out: out}
		s := newService(t, m)
		r, err := s.Reply(context.Background(), user("Was hilft bei Verspannungen?"))
		if err != nil {
			t.Fatal(err)
		}
		if m.calls != 1 || r.Mode != "fest" || r.Text != s.Engine.Cfg.Text("ki_verworfen") || len(r.ExerciseIDs) != 0 {
			t.Fatalf("%q: ki_verworfen erwartet, got %+v", out, r)
		}
	}
}

func TestT83_UebungenNurAusBibliothek(t *testing.T) {
	m := &fakeModel{out: "Probier [[S-04]] und [[XX-99]], danach nochmal [[S-04]]."}
	s := newService(t, m)
	r, err := s.Reply(context.Background(), user("Was mache ich für die Schultern?"))
	if err != nil {
		t.Fatal(err)
	}
	if r.Mode != "ki" {
		t.Fatalf("ki erwartet, got %+v", r)
	}
	if strings.Contains(r.Text, "[[") || strings.Contains(r.Text, "XX-99") || !strings.Contains(r.Text, "Armkreisen") {
		t.Fatalf("Marken nicht ersetzt: %q", r.Text)
	}
	if len(r.ExerciseIDs) != 1 || r.ExerciseIDs[0] != "S-04" {
		t.Fatalf("exercise_ids = %v, want [S-04]", r.ExerciseIDs)
	}
}

func TestT84_FehlerUndUngueltigeAnfragen(t *testing.T) {
	m := &fakeModel{err: errors.New("kaputt")}
	s := newService(t, m)
	r, err := s.Reply(context.Background(), user("Wie wärme ich mich auf?"))
	if err != nil {
		t.Fatal(err)
	}
	if r.Mode != "fest" || r.Rule != "R-15" {
		t.Fatalf("R-15 erwartet, got %+v", r)
	}

	many := make([]Message, 21)
	for i := range many {
		many[i] = Message{Role: "user", Text: "hallo"}
	}
	for name, msgs := range map[string][]Message{
		"leer":           nil,
		"21 Nachrichten": many,
		"letzte nicht user": {
			{Role: "user", Text: "hallo"}, {Role: "assistant", Text: "hi"},
		},
		"leerer Text":    user("   "),
		"falsche Rolle":  {{Role: "system", Text: "hallo"}},
		"zu langer Text": user(strings.Repeat("a", 2001)),
	} {
		if _, err := s.Reply(context.Background(), msgs); !errors.Is(err, ErrBadRequest) {
			t.Errorf("%s: ErrBadRequest erwartet, got %v", name, err)
		}
	}
}

func TestT85_WasDasModellBekommt(t *testing.T) {
	m := &fakeModel{out: "Gern."}
	s := newService(t, m)
	msgs := []Message{
		{Role: "user", Text: "Hallo"},
		{Role: "assistant", Text: "Hallo! Wobei kann ich helfen?"},
		{Role: "user", Text: "Was ist gut für den Rücken?"},
	}
	if _, err := s.Reply(context.Background(), msgs); err != nil {
		t.Fatal(err)
	}
	if len(m.turns) != 3 || m.turns[1].Role != "assistant" || m.turns[2].Text != "Was ist gut für den Rücken?" {
		t.Fatalf("Verlauf falsch: %+v", m.turns)
	}
	for _, want := range []string{"[[S-04]]", "Armkreisen", "keine Diagnose", "Deutsch"} {
		if !strings.Contains(m.system, want) {
			t.Errorf("Systemprompt enthält %q nicht", want)
		}
	}
	for _, e := range s.Lib.All() {
		if e.Platzhalter && strings.Contains(m.system, "[["+e.ID+"]]") {
			t.Errorf("Platzhalter %s im Systemprompt", e.ID)
		}
	}
	// Englisch: Übungsnamen und Antwortsprache auf Englisch
	if _, err := s.Reply(lang.With(context.Background(), lang.EN), user("Hi")); err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(m.system, "English") || !strings.Contains(m.system, "Arm circles") {
		t.Errorf("englischer Systemprompt erwartet")
	}
}
