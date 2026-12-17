package session

import (
	"errors"
	"slices"
	"testing"

	"move-well/backend/internal/rules"
)

func startFree(t *testing.T, m *Manager, consent bool, profile, ex string) View {
	t.Helper()
	v, err := m.StartFree(ctx, consent, profile, ex)
	if err != nil {
		t.Fatal(err)
	}
	if v.FreeExercise != ex || v.Question == nil || v.Question.ID != "F1" || v.QuestionProgress.Total != 2 {
		t.Fatalf("Start freies Training: %+v", v)
	}
	return v
}

// T-63: F1, V1, dann direkt die gewählte Übung; Feedback wie immer.
func TestT63_FreiesTraining(t *testing.T) {
	m, _ := newManager(t)
	id := startFree(t, m, false, "", "HU-02").SessionID
	v := answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"V1", V1Bestaetigt}})
	if v.State != StateUebung || v.Exercise == nil || v.Exercise.ID != "HU-02" || v.Progress.Total != 1 {
		t.Fatalf("Übung erwartet: %+v", v)
	}
	if !slices.Contains(v.Decision.Rules, "R-17") || !slices.Contains(v.Decision.Rules, "R-16") {
		t.Errorf("Regeln: %v", v.Decision.Rules)
	}
	if len(v.Notices) != 1 || v.Notices[0].Rule != "R-17" {
		t.Errorf("Hinweis R-17: %+v", v.Notices)
	}
	v, err := m.Feedback(ctx, id, "HU-02", rules.FeedbackInput{Rating: rules.FeedbackSchmerz})
	if err != nil || v.State != StateEnde || !slices.Contains(v.EndRules, "R-12") {
		t.Fatalf("R-12: %+v %v", v, err)
	}
}

// T-64: V1 nicht bestätigt → Dialog bei Beschwerden, normale Auswahl.
func TestT64_FreiesTrainingMitBeschwerden(t *testing.T) {
	m, _ := newManager(t)
	id := startFree(t, m, false, "", "N-02").SessionID
	v := answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"V1", V1NichtBestaetigt}})
	if v.Question == nil || v.Question.ID != "F5" {
		t.Fatalf("weiter mit F5: %+v", v.Question)
	}
	v = answerAll(t, m, id, [][2]any{{"F5", "nein"}, {"F6", "nein"}, {"F7", "nein"}, {"F8", "nein"}, {"F2", []string{"nacken_links"}}, {"F13", ""},
		{"F3", 3}, {"F4", "lt1w"}, {"F9", "nein"}, {"F10", "nein"}, {"F11", []string{"nichts"}}, {"F12", []string{"nichts"}}})
	if v.State != StateAuswahl || slices.Contains(v.Decision.Rules, "R-17") {
		t.Fatalf("normale Auswahl erwartet: %+v", v.Decision)
	}
}

// T-65: gesperrte Übung → R-17, keine Übung.
func TestT65_GesperrteUebung(t *testing.T) {
	m, _ := newManager(t)
	v := run(t, m, start(t, m, true, "").SessionID, nil)
	m.Feedback(ctx, v.SessionID, "N-01", rules.FeedbackInput{Rating: rules.FeedbackSchmerz}) // R-12 sperrt N-01
	id := startFree(t, m, true, v.ProfileID, "N-01").SessionID
	v = answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"V1", V1Bestaetigt}})
	if v.State != StateEnde || v.Decision.Kind != rules.KindKeineUebung || !slices.Contains(v.Decision.Rules, "R-17") {
		t.Fatalf("R-17 erwartet: %+v", v.Decision)
	}
}

// T-66: R-01 und R-10 gelten auch beim freien Training.
func TestT66_FreiesTrainingSicherheit(t *testing.T) {
	m, _ := newManager(t)
	id := startFree(t, m, false, "", "HU-02").SessionID
	if v := answerAll(t, m, id, [][2]any{{"F1", "nein"}}); v.State != StateEnde || v.Decision.Kind != rules.KindEndeAlter {
		t.Fatalf("R-01: %+v", v.Decision)
	}
	id = startFree(t, m, false, "", "HU-02").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}})
	if _, v, _ := m.Message(ctx, id, "mein Arm ist taub"); v.State != StateEnde || v.Decision.Kind != rules.KindWarnzeichen {
		t.Fatalf("R-10: %+v", v.Decision)
	}
}

// T-67: unbekannte Übung oder Platzhalter → Fehler, keine Sitzung.
func TestT67_UngueltigeUebung(t *testing.T) {
	m, _ := newManager(t)
	for _, ex := range []string{"GIBTS-NICHT", "S-03"} {
		if _, err := m.StartFree(ctx, false, "", ex); !errors.Is(err, ErrBadRequest) {
			t.Errorf("%s: %v", ex, err)
		}
	}
	if m.SessionCount() != 0 {
		t.Error("keine Sitzung erwartet")
	}
}
