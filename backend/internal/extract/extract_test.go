package extract

import (
	"context"
	"errors"
	"slices"
	"strings"
	"testing"
)

type fakeLLM struct {
	out     string
	err     error
	gotUser string
}

func (f *fakeLLM) Complete(_ context.Context, _, user string) (string, error) {
	f.gotUser = user
	return f.out, f.err
}
func (f *fakeLLM) Enabled() bool { return true }

var allowed = map[string]string{"nacken_links": "Nacken (links)", "nacken_rechts": "Nacken (rechts)", "unterer_ruecken": "Unterer Rücken"}

func TestNurErlaubteIDs(t *testing.T) {
	f := &fakeLLM{out: "Gern: {\"auswahl\": [\"unterer_ruecken\", \"knie_links\", \"nacken_links\", \"unterer_ruecken\"]} Ende"}
	got, err := (&Extractor{LLM: f}).Muscles(context.Background(), "Mir tut der untere Rücken weh", allowed)
	if err != nil || !slices.Equal(got, []string{"unterer_ruecken", "nacken_links"}) {
		t.Fatalf("got %v %v", got, err)
	}
	if !strings.Contains(f.gotUser, "Mir tut der untere Rücken weh") {
		t.Fatal("Text fehlt im Prompt")
	}
}

// R-15: ungültige Ausgabe oder Ausfall ergibt keine Vorauswahl und einen Fehler.
func TestR15UngueltigOderAusfall(t *testing.T) {
	for _, f := range []*fakeLLM{{out: "keine Ahnung"}, {out: "{\"auswahl\": \"nacken\"}"}, {err: errors.New("down")}} {
		got, err := (&Extractor{LLM: f}).Muscles(context.Background(), "Nacken", allowed)
		if err == nil || got != nil {
			t.Errorf("%+v: erwartet Fehler ohne Vorauswahl, bekommen %v %v", f, got, err)
		}
	}
}

func TestLeereListeIstGueltig(t *testing.T) {
	got, err := (&Extractor{LLM: &fakeLLM{out: "{\"auswahl\": []}"}}).Muscles(context.Background(), "hallo", allowed)
	if err != nil || len(got) != 0 {
		t.Fatalf("got %v %v", got, err)
	}
}
