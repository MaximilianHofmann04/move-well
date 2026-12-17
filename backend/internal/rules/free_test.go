package rules

import (
	"slices"
	"testing"

	"move-well/backend/internal/exercise"
)

// R-17: freie Wahl, geprüft wie im Vorsorge-Modus.
func TestR17_FreieWahl(t *testing.T) {
	e := modeEngine(t)
	ok := Answers{Mode: exercise.ModusVorbeugend, F1: Ja}
	d := e.CheckFree(ok, "V-01", nil)
	if d.Kind != KindUebungen || !slices.Equal(d.Exercises, []string{"V-01"}) || !hasRule(d, "R-17") || !hasRule(d, "R-16") {
		t.Fatalf("zulässige Übung: %+v", d)
	}
	for name, c := range map[string]struct {
		id      string
		blocked map[string]bool
	}{
		"nur bei Beschwerden": {"B-01", nil},
		"gesperrt":            {"V-01", map[string]bool{"V-01": true}},
		"unbekannt":           {"GIBTS-NICHT", nil},
	} {
		d := e.CheckFree(ok, c.id, c.blocked)
		if d.Kind != KindKeineUebung || !hasRule(d, "R-17") || len(d.Exercises) != 0 || d.Texts[0] != e.Cfg.Text("R-17-nicht") {
			t.Errorf("%s: %+v", name, d)
		}
	}
	if d := e.CheckFree(Answers{Mode: exercise.ModusVorbeugend, F1: Nein}, "V-01", nil); d.Kind != KindEndeAlter {
		t.Errorf("R-01 geht vor: %+v", d)
	}
	if d := e.CheckFree(Answers{Mode: exercise.ModusVorbeugend, F1: Ja, FreeTexts: []string{"mein Arm ist taub"}}, "V-01", nil); d.Kind != KindWarnzeichen {
		t.Errorf("R-10 geht vor: %+v", d)
	}
	// Ohne Vorsorge-Modus (V1 nicht bestätigt) gibt es keine freie Wahl.
	if d := e.CheckFree(Answers{Mode: exercise.ModusBeschwerden, F1: Ja}, "X-01", nil); d.Kind != KindKeineUebung {
		t.Errorf("nur im Vorsorge-Modus: %+v", d)
	}
}
