package exercise

import (
	"strings"
	"testing"
)

func TestLoadRealLibrary(t *testing.T) {
	lib, err := LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	all := lib.All()
	if len(all) != 6 {
		t.Fatalf("erwartet 6 Übungen (MVP-Umfang), gefunden %d", len(all))
	}
	if e, ok := lib.Get("S-03"); !ok || !e.Platzhalter || !strings.Contains(e.Name, "TODO Team") {
		t.Errorf("S-03 muss Platzhalter ohne erfundenen Namen sein: %+v", e)
	}
	// Übungen aus NHS-Texten tragen den Lizenzhinweis, aber nennen die NHS nicht (03-exercise-schema.md 1a).
	for _, id := range []string{"N-02", "N-03", "S-02"} {
		e, _ := lib.Get(id)
		if e.Platzhalter || !strings.Contains(e.Quelle, "Open Government Licence v3.0") || strings.Contains(e.Quelle, "NHS") {
			t.Errorf("%s: quelle %q", id, e.Quelle)
		}
		if len(e.Schritte) < 2 || strings.Contains(e.Dosierung, "TODO") {
			t.Errorf("%s: schritte/dosierung fehlen", id)
		}
	}
	for _, e := range all {
		if e.Freigabe.Status == StatusFreigegeben {
			t.Errorf("%s ist freigegeben, es gibt aber noch keine fachliche Freigabe", e.ID)
		}
	}
}

func TestValidateRejectsBadBereich(t *testing.T) {
	ms := 6
	_, err := NewLibrary([]Exercise{{ID: "N-09", Bereich: "ruecken", Voraussetzungen: Voraussetzungen{MaxSchmerz: &ms}, Freigabe: Freigabe{Status: StatusEntwurf}}})
	if err == nil {
		t.Fatal("ungültiger bereich muss abgelehnt werden")
	}
}
