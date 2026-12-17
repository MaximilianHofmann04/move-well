package rules

import (
	"slices"
	"strings"
	"testing"

	"move-well/backend/internal/exercise"
	"move-well/backend/internal/lang"
)

// T-50: Jeder Standardtext hat eine englische Fassung.
func TestT50_TexteEnglisch(t *testing.T) {
	e := realEngine(t)
	for k := range e.Cfg.Texte {
		if strings.TrimSpace(e.Cfg.TexteEN[k]) == "" {
			t.Errorf("texte_en.%s fehlt", k)
		}
	}
	for k := range e.Cfg.TexteEN {
		if _, ok := e.Cfg.Texte[k]; !ok {
			t.Errorf("texte_en.%s hat keinen deutschen Text", k)
		}
	}
	if e.Cfg.TextIn("R-01", lang.EN) == e.Cfg.Text("R-01") || e.Cfg.TextIn("R-01", lang.DE) != e.Cfg.Text("R-01") {
		t.Error("TextIn wählt die Sprache nicht")
	}
	if e.Cfg.TextIn("unbekannt", lang.EN) != "" {
		t.Error("unbekannter Schlüssel")
	}
}

func TestTextInFaelltAufDeutschZurueck(t *testing.T) {
	c := Config{Texte: map[string]string{"x": "Hallo"}, TexteEN: map[string]string{}}
	if c.TextIn("x", lang.EN) != "Hallo" {
		t.Error("fehlender englischer Text muss deutsch erscheinen")
	}
}

// T-48: Die Entscheidung ist in beiden Sprachen gleich, nur die Texte wechseln.
func TestT48_EntscheidungUnabhaengigVonSprache(t *testing.T) {
	e := realEngine(t)
	a := base()
	a.F6 = Ja
	d := e.WarningCheck(a)
	if d == nil {
		t.Fatal("R-02 erwartet")
	}
	en := e.Cfg.Localize(d, lang.EN)
	if en.Kind != d.Kind || !slices.Equal(en.Rules, d.Rules) || en.Notruf != d.Notruf || !slices.Equal(en.Exercises, d.Exercises) {
		t.Errorf("Entscheidung verändert: %+v / %+v", en, d)
	}
	if len(en.Texts) != len(d.Texts) || en.Texts[0] != e.Cfg.TextIn("R-02", lang.EN) || en.Texts[1] != e.Cfg.TextIn("R-02-notruf", lang.EN) {
		t.Errorf("Texte nicht englisch: %v", en.Texts)
	}
	if de := e.Cfg.Localize(d, lang.DE); !slices.Equal(de.Texts, d.Texts) {
		t.Errorf("deutsch verändert: %v", de.Texts)
	}
	if d.Texts[0] != e.Cfg.Text("R-02") {
		t.Error("Original darf nicht verändert werden")
	}
	if e.Cfg.Localize(nil, lang.EN) != nil {
		t.Error("nil bleibt nil")
	}
}

func TestLocalizeR08Vorsorge(t *testing.T) {
	e := modeEngine(t)
	d := e.Evaluate(Answers{Mode: exercise.ModusVorbeugend, F1: Ja, F2: []string{"wade"}}, nil)
	if d.Kind != KindKeineUebung {
		t.Fatalf("R-08 erwartet: %+v", d)
	}
	if en := e.Cfg.Localize(&d, lang.EN); en.Texts[0] != e.Cfg.TextIn("R-08-vorbeugend", lang.EN) {
		t.Errorf("R-08-vorbeugend nicht englisch: %v", en.Texts)
	}
}

// T-52, T-53 (A-21): Englische Begriffe greifen immer, deutsche weiter.
func TestT52_T53_BegriffeEnglisch(t *testing.T) {
	cfg := realEngine(t).Cfg
	for _, txt := range []string{"my arm feels numb", "Numbness in my hand", "my leg is paralysed", "paralyzed", "I have chest pain", "mein Arm ist taub"} {
		if !cfg.CheckText(txt).Warnzeichen {
			t.Errorf("R-10 muss %q erkennen", txt)
		}
	}
	for _, txt := range []string{"I have chest pain", "shortness of breath", "my speech is slurred", "I have blurred vision", "my arm is paralysed"} {
		if !cfg.CheckText(txt).Notruf {
			t.Errorf("Notruf-Hinweis für %q erwartet", txt)
		}
	}
	for _, txt := range []string{"which painkiller should I take?", "can you give me a diagnosis", "what dose of ibuprofen", "is this cream ok"} {
		if !cfg.CheckText(txt).R14 {
			t.Errorf("R-14 muss %q erkennen", txt)
		}
	}
	for _, txt := range []string{"my neck is stiff", "my shoulder hurts", "I want to train"} {
		if c := cfg.CheckText(txt); c.Warnzeichen || c.R14 {
			t.Errorf("%q: keine Regel erwartet: %+v", txt, c)
		}
	}
	if !cfg.ViolatesOutputPolicy("take a painkiller") || !cfg.ViolatesOutputPolicy("take 2 tablets") {
		t.Error("englische Verbotsliste greift nicht")
	}
}

func TestBegriffslistenEnglischVollstaendig(t *testing.T) {
	cfg := realEngine(t).Cfg
	if len(cfg.WarnzeichenBegriffeEN) == 0 || len(cfg.NotrufBegriffeEN) == 0 || len(cfg.R14BegriffeEN) == 0 || len(cfg.VerbotslisteAusgabeEN) == 0 {
		t.Fatal("englische Begriffslisten fehlen")
	}
	en := cfg.AntwortenEN
	if len(en.Ja) == 0 || len(en.Nein) == 0 || len(en.Unsicher) == 0 || len(en.Nichts) == 0 || len(en.ModusBeschwerden) == 0 ||
		len(en.ModusVorbeugend) == 0 || len(en.Links) == 0 || len(en.Rechts) == 0 || len(en.Koerper) == 0 || len(en.Geraete) == 0 || len(en.F11) == 0 {
		t.Fatalf("antwort_begriffe_en unvollständig: %+v", en)
	}
	for _, ids := range en.Koerper {
		for _, id := range ids {
			if _, ok := exercise.MuscleByID(id); !ok {
				t.Errorf("unbekannte Muskelgruppe %s", id)
			}
		}
	}
	for id := range en.Geraete {
		if !exercise.IsEquipment(id) {
			t.Errorf("unbekanntes Gerät %s", id)
		}
	}
	// Die zusammengeführten Listen enthalten beide Sprachen (A-21).
	a := cfg.Antworten
	if !slices.Contains(a.Ja, "ja") || !slices.Contains(a.Ja, "yes") || !slices.Contains(a.Koerper["nacken*"], "nacken") || !slices.Contains(a.Koerper["neck*"], "nacken") {
		t.Errorf("Listen nicht zusammengeführt: %v", a.Ja)
	}
}
