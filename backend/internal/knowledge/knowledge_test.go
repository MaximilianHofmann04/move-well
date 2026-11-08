package knowledge

import (
	"context"
	"errors"
	"slices"
	"strings"
	"testing"

	"move-well/backend/internal/exercise"
	"move-well/backend/internal/rules"
)

func realService(t *testing.T, client interface {
	Complete(context.Context, string, string) (string, error)
	Enabled() bool
}) *Service {
	t.Helper()
	cfg, err := rules.LoadConfig("../../../data/rules/config.json")
	if err != nil {
		t.Fatal(err)
	}
	chunks, err := LoadDir("../../../data/knowledge")
	if err != nil {
		t.Fatal(err)
	}
	s := NewService(NewMemoryStore(), NewHashEmbedder(), client, cfg)
	if err := s.Index(context.Background(), chunks); err != nil {
		t.Fatal(err)
	}
	return s
}

func TestParseFrontmatterAndSections(t *testing.T) {
	cs, err := Parse("x", "---\ntitel: T\nquelle: specs/x.md\nfreigabe: entwurf\nregeln: [R-01, R-02]\n---\n\n# T\n\n## Eins\n\nA\n\n## Zwei\n\nB\n")
	if err != nil {
		t.Fatal(err)
	}
	if len(cs) != 2 || cs[0].ID != "x#eins" || cs[1].Text != "B" || len(cs[0].Regeln) != 2 {
		t.Fatalf("%+v", cs)
	}
	if _, err := Parse("y", "---\ntitel: T\n---\n## A\nB"); err == nil {
		t.Fatal("fehlende quelle muss abgelehnt werden")
	}
}

func TestKnowledgeBaseIsDraftWithSourcesAndClean(t *testing.T) {
	cfg, _ := rules.LoadConfig("../../../data/rules/config.json")
	cs, err := LoadDir("../../../data/knowledge")
	if err != nil {
		t.Fatal(err)
	}
	for _, c := range cs {
		licensed := strings.Contains(c.Quelle, "Open Government Licence v3.0") && !strings.Contains(c.Quelle, "NHS")
		if c.Freigabe != "entwurf" || !(strings.HasPrefix(c.Quelle, "specs/") || licensed) {
			t.Errorf("%s: freigabe=%q quelle=%q", c.ID, c.Freigabe, c.Quelle)
		}
		if cfg.ViolatesOutputPolicy(c.Text) {
			t.Errorf("%s verletzt die Verbotsliste", c.ID)
		}
	}
}

// Übungsanleitungen gehören nur in die Bibliothek, die das Regelwerk steuert, nie in die Wissensbasis.
// Sonst könnte RAG nach R-02 eine Übung liefern (T-25).
func TestKnowledgeBaseEnthaeltKeineUebungen(t *testing.T) {
	lib, err := exercise.LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	cs, _ := LoadDir("../../../data/knowledge")
	for _, c := range cs {
		for _, x := range lib.All() {
			if !x.Platzhalter && strings.Contains(strings.ToLower(c.Text), strings.ToLower(x.Name)) {
				t.Errorf("%s nennt Übung %s", c.ID, x.ID)
			}
		}
	}
}

func TestT28_WarnzeichenFrage(t *testing.T) {
	a, err := realService(t, nil).Ask(context.Background(), "Was passiert bei Warnzeichen?")
	if err != nil {
		t.Fatal(err)
	}
	if a.Mode != "extraktiv" || len(a.Sources) < 2 || !strings.HasPrefix(a.Sources[0].ID, "warnzeichen#") ||
		!slices.ContainsFunc(a.Sources[:2], func(s Source) bool { return s.ID == "warnzeichen#was-passiert-bei-einem-warnzeichen" }) {
		t.Fatalf("T-28: %+v", a)
	}
}

func TestRetrievalExamples(t *testing.T) {
	s := realService(t, nil)
	cases := map[string]string{
		"Werden meine Daten gespeichert?":             "datenschutz#werden-meine-daten-gespeichert",
		"Wie kann ich meine Daten löschen?":           "datenschutz#einsicht-export-und-loeschung",
		"Warum bekomme ich keine Übung?":              "uebungen-und-feedback#warum-bekomme-ich-keine-uebung",
		"Was bedeutet unangenehm beim Feedback?":      "uebungen-und-feedback#was-bedeuten-die-feedback-antworten",
		"Wie läuft eine Sitzung ab?":                  "ablauf#wie-laeuft-eine-sitzung-ab",
		"Warum muss ich 18 sein?":                     "ablauf#warum-nur-ab-18",
		"Ist Move Well eine KI?":                      "ueber-move-well#ich-bin-ein-ki-system",
		"Wer bekommt meine Daten?":                    "datenschutz#welche-daten-bekommt-das-sprachmodell",
		"Was hilft gegen Schulterschmerzen?":          "schulterschmerzen#was-hilft-bei-schulterschmerzen-und-was-kann-ich-selbst-tun",
		"Was ist ein Schleudertrauma?":                "schleudertrauma#was-ist-ein-schleudertrauma",
		"Wann muss ich mit Nackenschmerzen zum Arzt?": "nackenschmerzen#wann-sollte-ich-mit-nackenschmerzen-zum-arzt",
		"Was ist eine Frozen Shoulder?":               "schultersteife#was-ist-eine-schultersteife",
		"Wie kann ich Nackenschmerzen vorbeugen?":     "nackenschmerzen#wie-kann-ich-nackenschmerzen-vorbeugen",
	}
	for q, want := range cases {
		a, _ := s.Ask(context.Background(), q)
		var got []string
		for i, src := range a.Sources {
			if i < 2 {
				got = append(got, src.ID)
			}
		}
		if !slices.Contains(got, want) {
			t.Errorf("%q: erwartet %s unter den ersten 2, bekommen %v", q, want, got)
		}
	}
}

// Bei Fragen im Stil der Überschriften muss der passende Abschnitt an erster Stelle stehen,
// weil die extraktive Antwort den ersten Abschnitt zeigt.
func TestRetrievalTop1(t *testing.T) {
	s := realService(t, nil)
	for q, want := range map[string]string{
		"Was hilft bei Schulterschmerzen?":              "schulterschmerzen#was-hilft-bei-schulterschmerzen-und-was-kann-ich-selbst-tun",
		"Was ist ein Schleudertrauma?":                  "schleudertrauma#was-ist-ein-schleudertrauma",
		"Was ist eine Frozen Shoulder?":                 "schultersteife#was-ist-eine-schultersteife",
		"Wann sollte ich mit Nackenschmerzen zum Arzt?": "nackenschmerzen#wann-sollte-ich-mit-nackenschmerzen-zum-arzt",
		"Werden meine Daten gespeichert?":               "datenschutz#werden-meine-daten-gespeichert",
	} {
		a, _ := s.Ask(context.Background(), q)
		if len(a.Sources) == 0 || a.Sources[0].ID != want {
			t.Errorf("%q: erwartet %s an erster Stelle, bekommen %+v", q, want, a.Sources)
		}
	}
}

func TestT27_KeinTreffer(t *testing.T) {
	s := realService(t, nil)
	for _, q := range []string{"Wie repariere ich ein Fahrrad?", "Wie koche ich Nudeln?", "Was ist das Wetter morgen?", "Erzähl mir einen Witz"} {
		a, _ := s.Ask(context.Background(), q)
		if a.Mode != "kein_treffer" || len(a.Sources) != 0 {
			t.Errorf("T-27 %q: %+v", q, a)
		}
	}
}

type fakeLLM struct {
	out string
	err error
}

func (f fakeLLM) Complete(context.Context, string, string) (string, error) { return f.out, f.err }
func (f fakeLLM) Enabled() bool                                            { return true }

func TestLLMRephraseAndFallbackR15(t *testing.T) {
	ctx := context.Background()
	a, _ := realService(t, fakeLLM{out: "Kurz gesagt: keine Übungen, bitte ärztliche Hilfe suchen."}).Ask(ctx, "Was passiert bei Warnzeichen?")
	if a.Mode != "sprachmodell" || len(a.Sources) == 0 {
		t.Fatalf("umformulierung erwartet: %+v", a)
	}
	a, _ = realService(t, fakeLLM{out: "Nimm 400 mg Ibuprofen."}).Ask(ctx, "Was passiert bei Warnzeichen?")
	if a.Mode != "extraktiv" || a.Rule != "R-15" || strings.Contains(a.Text, "400 mg") {
		t.Fatalf("verbotene ausgabe muss verworfen werden: %+v", a)
	}
	a, _ = realService(t, fakeLLM{err: errors.New("down")}).Ask(ctx, "Was passiert bei Warnzeichen?")
	if a.Mode != "extraktiv" || a.Rule != "R-15" {
		t.Fatalf("T-19 analog: %+v", a)
	}
}

func TestExplainByRule(t *testing.T) {
	srcs := realService(t, nil).Explain(context.Background(), []string{"R-02"})
	if len(srcs) != 1 || !strings.HasPrefix(srcs[0].ID, "warnzeichen#") {
		t.Fatalf("%+v", srcs)
	}
}
