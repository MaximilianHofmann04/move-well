package rules

import (
	"slices"
	"testing"

	"move-well/backend/internal/exercise"
)

func realEngine(t *testing.T) *Engine {
	t.Helper()
	cfg, err := LoadConfig("../../../data/rules/config.json")
	if err != nil {
		t.Fatal(err)
	}
	lib, err := exercise.LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	return New(cfg, lib)
}

func ip(i int) *int { return &i }

// base entspricht T-01: 30 Jahre, Nacken, Schmerz 3/10, seit 1 Woche, unauffällig.
func base() Answers {
	return Answers{F1: Ja, F2: []string{"nacken"}, F3: ip(3), F4: DauerUnter1W, F5: Nein, F6: Nein, F7: Nein, F8: Nein, F9: Nein, F10: Nein, F11: []string{F11Nichts}}
}

func hasRule(d Decision, r string) bool { return slices.Contains(d.Rules, r) }

func TestT01_NormalNacken(t *testing.T) {
	d := realEngine(t).Evaluate(base(), nil)
	if d.Kind != KindUebungen || !slices.Equal(d.Exercises, []string{"N-01", "N-02", "N-03"}) {
		t.Fatalf("T-01: erwartet alle zulässigen N-01, N-02, N-03, bekommen %+v", d)
	}
}

func TestT02_SchulterRechts(t *testing.T) {
	a := base()
	a.F2, a.F3, a.F4 = []string{"schulter_vorne"}, ip(4), Dauer1bis6W
	d := realEngine(t).Evaluate(a, nil)
	if !slices.Equal(d.Exercises, []string{"S-01", "S-02", "S-04"}) {
		t.Fatalf("T-02: erwartet S-01, S-02, S-04, bekommen %+v", d)
	}
}

func TestT04_T05_Schmerzgrenze(t *testing.T) {
	e := realEngine(t)
	a := base()
	a.F3 = ip(7)
	if d := e.Evaluate(a, nil); d.Kind != KindAbklaerung || !hasRule(d, "R-03") {
		t.Fatalf("T-04: %+v", d)
	}
	a.F3 = ip(6)
	if d := e.Evaluate(a, nil); d.Kind != KindUebungen {
		t.Fatalf("T-05: %+v", d)
	}
}

func TestWarnzeichen_R02(t *testing.T) {
	e := realEngine(t)
	cases := []struct {
		name   string
		set    func(*Answers)
		notruf bool
	}{
		{"T-06 F6 Kribbeln", func(a *Answers) { a.F6 = Ja }, true},
		{"T-07 F5 Fahrradsturz", func(a *Answers) { a.F5 = Ja }, false},
		{"F7 Schwindel", func(a *Answers) { a.F7 = Ja }, true},
		{"T-08 F8 Brustschmerz", func(a *Answers) { a.F8 = Ja }, true},
	}
	for _, c := range cases {
		a := base()
		c.set(&a)
		d := e.Evaluate(a, nil)
		if d.Kind != KindWarnzeichen || !hasRule(d, "R-02") || len(d.Exercises) != 0 || d.Notruf != c.notruf {
			t.Errorf("%s: %+v", c.name, d)
		}
	}
}

func TestT09_FreitextTaub(t *testing.T) {
	a := base()
	a.FreeTexts = []string{"mein linker Arm ist ganz taub"}
	d := realEngine(t).Evaluate(a, nil)
	if d.Kind != KindWarnzeichen || !hasRule(d, "R-10") || len(d.Exercises) != 0 {
		t.Fatalf("T-09: %+v", d)
	}
}

func TestT10_SchulterOP(t *testing.T) {
	a := base()
	a.F2, a.F9 = []string{"schulter_hinten"}, Ja
	if d := realEngine(t).Evaluate(a, nil); !hasRule(d, "R-04") || len(d.Exercises) != 0 {
		t.Fatalf("T-10: %+v", d)
	}
}

func TestT11_LaengerAlsSechsWochen(t *testing.T) {
	a := base()
	a.F4 = DauerUeber6W
	d := realEngine(t).Evaluate(a, nil)
	// Vorläufig ist keine Übung gekennzeichnet (03-exercise-schema.md 2a), daher R-08 plus Hinweis R-05.
	if d.Kind != KindKeineUebung || !hasRule(d, "R-05") || !hasRule(d, "R-08") {
		t.Fatalf("T-11: %+v", d)
	}
}

func TestT12_Minderjaehrig(t *testing.T) {
	e := realEngine(t)
	if d := e.AgeCheck(Nein); d == nil || !hasRule(*d, "R-01") {
		t.Fatalf("T-12: %+v", d)
	}
}

func TestT21_R06(t *testing.T) {
	a := base()
	a.F10 = Ja
	if d := realEngine(t).Evaluate(a, nil); !hasRule(d, "R-06") || len(d.Exercises) != 0 {
		t.Fatalf("T-21: %+v", d)
	}
}

func TestT22_R08_F11SchliesstAllesAus(t *testing.T) {
	a := base()
	a.F11 = []string{"bandscheibenvorfall_hals", "schleudertrauma_3m"}
	d := realEngine(t).Evaluate(a, nil)
	if d.Kind != KindKeineUebung || !hasRule(d, "R-08") || len(d.Exercises) != 0 {
		t.Fatalf("T-22: %+v", d)
	}
}

func TestF11_SchliesstEinzelneUebungAus(t *testing.T) {
	a := base()
	a.F11 = []string{"schwindel_kopfbewegung"}
	d := realEngine(t).Evaluate(a, nil)
	if !slices.Equal(d.Exercises, []string{"N-02"}) {
		t.Fatalf("F11 Schwindel bei Kopfbewegung muss nur N-01 ausschließen: %+v", d)
	}
	a.F11 = []string{Unsicher}
	if d := realEngine(t).Evaluate(a, nil); d.Kind != KindKeineUebung {
		t.Fatalf("F11 unsicher muss alle verknüpften Übungen ausschließen: %+v", d)
	}
}

// T-36: Muskeln ohne passende Übung führen zu R-08 (ersetzt A-09).
func TestT36_MuskelnOhneUebung_R08(t *testing.T) {
	a := base()
	a.F2 = []string{"wade"}
	if d := realEngine(t).Evaluate(a, nil); !hasRule(d, "R-08") {
		t.Fatalf("T-36: %+v", d)
	}
}

// R-07 (b): eine Übung passt, wenn mindestens einer ihrer Zielmuskeln gewählt ist.
func TestR07b_Muskelzuordnung(t *testing.T) {
	a := base()
	a.F2 = []string{"brust"}
	if d := realEngine(t).Evaluate(a, nil); !slices.Equal(d.Exercises, []string{"S-02"}) {
		t.Fatalf("R-07 (b): nur S-02 hat brust, bekommen %+v", d)
	}
}

func TestBlockedExerciseNotProposed(t *testing.T) {
	d := realEngine(t).Evaluate(base(), map[string]bool{"N-02": true})
	if !slices.Equal(d.Exercises, []string{"N-01", "N-03"}) {
		t.Fatalf("gesperrte Übung darf nicht vorgeschlagen werden: %+v", d)
	}
}

func TestPlaceholdersNeverProposed(t *testing.T) {
	a := base()
	a.F2 = []string{"nacken", "schulter_vorne", "schulter_hinten"}
	for _, id := range realEngine(t).Evaluate(a, nil).Exercises {
		if id == "S-03" {
			t.Fatalf("Platzhalter %s vorgeschlagen", id)
		}
	}
}

// Synthetische Bibliothek für R-07 (Priorität, Maximum 3) und R-05.
func synthEngine(t *testing.T) *Engine {
	t.Helper()
	cfg, err := LoadConfig("../../../data/rules/config.json")
	if err != nil {
		t.Fatal(err)
	}
	mk := func(id string, prio *int, lang bool) exercise.Exercise {
		return exercise.Exercise{ID: id, Name: "Test " + id, Bereich: "nacken", Prioritaet: prio, AuchBeiLaengerAnhaltend: lang,
			Voraussetzungen: exercise.Voraussetzungen{MaxSchmerz: ip(6)}, Freigabe: exercise.Freigabe{Status: exercise.StatusFreigegeben},
			Muskeln: []string{"nacken"}, Modus: exercise.Modes, Video: exercise.Video{Status: exercise.VideoPlatzhalter}}
	}
	lib, err := exercise.NewLibrary([]exercise.Exercise{mk("N-91", ip(3), false), mk("N-92", ip(1), true), mk("N-93", nil, false), mk("N-94", ip(2), false), mk("N-95", ip(4), false)})
	if err != nil {
		t.Fatal(err)
	}
	return New(cfg, lib)
}

func TestR07_PrioritaetAlleKandidaten(t *testing.T) {
	d := synthEngine(t).Evaluate(base(), nil)
	if !slices.Equal(d.Exercises, []string{"N-92", "N-94", "N-91", "N-95", "N-93"}) {
		t.Fatalf("R-07: erwartet alle zulässigen nach prioritaet, ohne prioritaet zuletzt, bekommen %v", d.Exercises)
	}
}

// R-07: Die Nutzer:in wählt 1 bis 3 Übungen, nur aus der zulässigen Liste (T-32, T-33).
func TestR07_AuswahlPruefung(t *testing.T) {
	e := synthEngine(t)
	cand := e.Evaluate(base(), nil).Exercises
	for _, c := range []struct {
		ids []string
		ok  bool
	}{
		{[]string{"N-93"}, true},
		{[]string{"N-95", "N-92", "N-91"}, true},
		{nil, false},
		{[]string{"N-91", "N-92", "N-93", "N-94"}, false},
		{[]string{"N-01"}, false},
		{[]string{"N-91", "N-91"}, false},
	} {
		if err := e.CheckChoice(cand, c.ids); (err == nil) != c.ok {
			t.Errorf("CheckChoice(%v): %v, erwartet ok=%v", c.ids, err, c.ok)
		}
	}
}

func TestR05_NurGekennzeichnete(t *testing.T) {
	a := base()
	a.F4 = DauerUeber6W
	d := synthEngine(t).Evaluate(a, nil)
	if !slices.Equal(d.Exercises, []string{"N-92"}) || !hasRule(d, "R-05") {
		t.Fatalf("R-05: %+v", d)
	}
}

func TestFeedback_R11_R12_R13(t *testing.T) {
	e := realEngine(t)
	if o := e.Feedback(FeedbackInput{Rating: FeedbackAngenehm}, 3, 0); o.Action != ActionWeiter {
		t.Errorf("T-03: %+v", o)
	}
	if o := e.Feedback(FeedbackInput{Rating: FeedbackUnangenehm}, 3, 0); o.Rule != "R-11" || o.Action != ActionSchmerzRueckfrage || !o.Block {
		t.Errorf("T-14: %+v", o)
	}
	if o := e.Feedback(FeedbackInput{Rating: FeedbackSchmerz, Pain: ip(6)}, 3, 0); o.Rule != "R-12" || o.Action != ActionEnde || !o.Block {
		t.Errorf("T-15: %+v", o)
	}
	if o := e.Feedback(FeedbackInput{Rating: FeedbackAngenehm, NewSymptoms: true}, 3, 0); o.Rule != "R-12" {
		t.Errorf("R-12 neue Symptome: %+v", o)
	}
	if o := e.Feedback(FeedbackInput{Rating: FeedbackAngenehm, Pain: ip(5)}, 3, 0); o.Rule != "R-12" {
		t.Errorf("R-12 Anstieg um 2 trotz angenehm: %+v", o)
	}
	if o := e.Feedback(FeedbackInput{Rating: FeedbackUnangenehm}, 3, 1); o.Rule != "R-13" || o.Action != ActionEnde {
		t.Errorf("T-16: %+v", o)
	}
}

func TestAlternative_A07(t *testing.T) {
	e := realEngine(t)
	alt, ok := e.Alternative(base(), "N-01", map[string]bool{"N-01": true}, map[string]bool{"N-01": true}, nil)
	if !ok || alt != "N-02" {
		t.Fatalf("A-07: erwartet N-02, bekommen %q %v", alt, ok)
	}
	se := synthEngine(t)
	if _, ok := se.Alternative(base(), "N-92", map[string]bool{"N-92": true, "N-93": true}, map[string]bool{"N-92": true}, nil); ok {
		t.Fatal("A-07: zu N-92 (prioritaet 1) gibt es keine leichtere oder gleich leichte Alternative")
	}
	// A-17: bevorzugt eine nicht gewählte Übung
	alt, ok = e.Alternative(base(), "N-01", map[string]bool{"N-01": true}, map[string]bool{"N-01": true}, map[string]bool{"N-01": true, "N-02": true})
	if !ok || alt != "N-03" {
		t.Fatalf("A-17: erwartet N-03 (nicht gewählt), bekommen %q %v", alt, ok)
	}
	// A-17: sonst eine gewählte, noch nicht gemachte
	alt, ok = e.Alternative(base(), "N-01", map[string]bool{"N-01": true}, map[string]bool{"N-01": true}, map[string]bool{"N-01": true, "N-02": true, "N-03": true})
	if !ok || alt != "N-02" {
		t.Fatalf("A-17 Rückfall: erwartet N-02, bekommen %q %v", alt, ok)
	}
}

func TestTextChecks(t *testing.T) {
	cfg := realEngine(t).Cfg
	if !cfg.CheckText("Welche Salbe soll ich nehmen? Wie viel Ibuprofen?").R14 {
		t.Error("T-17 muss R-14 erkennen")
	}
	if !cfg.CheckText("Mein Arm ist wie GELÄHMT").Notruf {
		t.Error("Notruf-Begriff mit Großschreibung muss erkannt werden")
	}
	if cfg.CheckText("Mein Nacken ist verspannt").Warnzeichen {
		t.Error("kein Warnzeichen erwartet")
	}
	if !cfg.ViolatesOutputPolicy("Nimm 400 mg") || cfg.ViolatesOutputPolicy("Move Well stellt keine Diagnosen.") {
		t.Error("Verbotsliste für Ausgaben falsch")
	}
}

// modeEngine hat je eine Nackenübung nur für vorbeugend, nur für Beschwerden und für beide Modi.
func modeEngine(t *testing.T) *Engine {
	t.Helper()
	cfg, err := LoadConfig("../../../data/rules/config.json")
	if err != nil {
		t.Fatal(err)
	}
	mk := func(id string, modus []string, f11 []string) exercise.Exercise {
		return exercise.Exercise{ID: id, Name: "Test " + id, Bereich: "nacken", Muskeln: []string{"nacken"}, Modus: modus,
			Video: exercise.Video{Status: exercise.VideoPlatzhalter}, Voraussetzungen: exercise.Voraussetzungen{MaxSchmerz: ip(6)},
			Ausschluesse: exercise.Ausschluesse{F11: f11}, Freigabe: exercise.Freigabe{Status: exercise.StatusEntwurf}}
	}
	lib, err := exercise.NewLibrary([]exercise.Exercise{
		mk("V-01", []string{exercise.ModusVorbeugend}, nil),
		mk("B-01", []string{exercise.ModusBeschwerden}, nil),
		mk("X-01", exercise.Modes, []string{"bandscheibenvorfall_hals"}),
	})
	if err != nil {
		t.Fatal(err)
	}
	return New(cfg, lib)
}

// R-16: Im Vorsorge-Modus keine Gesundheitsfragen, nur Übungen mit modus vorbeugend.
func TestR16_VorsorgeNurVorbeugendeUebungen(t *testing.T) {
	e := modeEngine(t)
	d := e.Evaluate(Answers{Mode: exercise.ModusVorbeugend, F1: Ja, F2: []string{"nacken"}}, nil)
	if d.Kind != KindUebungen || !hasRule(d, "R-16") || !hasRule(d, "R-07") || !slices.Equal(d.Exercises, []string{"V-01", "X-01"}) {
		t.Fatalf("R-16: %+v", d)
	}
	d = e.Evaluate(base(), nil) // Modus „bei Beschwerden“ (Standard)
	if hasRule(d, "R-16") || !slices.Equal(d.Exercises, []string{"B-01", "X-01"}) {
		t.Fatalf("R-07 (a) Beschwerden: %+v", d)
	}
}

func TestR16_R10UndR01GeltenWeiter(t *testing.T) {
	e := modeEngine(t)
	if d := e.Evaluate(Answers{Mode: exercise.ModusVorbeugend, F1: Ja, F2: []string{"nacken"}, FreeTexts: []string{"mein Arm ist taub"}}, nil); d.Kind != KindWarnzeichen {
		t.Fatalf("R-10 im Vorsorge-Modus: %+v", d)
	}
	if d := e.Evaluate(Answers{Mode: exercise.ModusVorbeugend, F1: Nein}, nil); d.Kind != KindEndeAlter {
		t.Fatalf("R-01 im Vorsorge-Modus: %+v", d)
	}
}

func TestR08_Vorsorge(t *testing.T) {
	d := modeEngine(t).Evaluate(Answers{Mode: exercise.ModusVorbeugend, F1: Ja, F2: []string{"wade"}}, nil)
	if d.Kind != KindKeineUebung || !hasRule(d, "R-08") || len(d.Texts) == 0 || d.Texts[len(d.Texts)-1] != realEngine(t).Cfg.Text("R-08-vorbeugend") {
		t.Fatalf("R-08 im Vorsorge-Modus: %+v", d)
	}
}

// A-18: ohne F3 gilt 0 als Ausgangswert.
func TestA18_AnstiegOhneAusgangswert(t *testing.T) {
	e := realEngine(t)
	if o := e.Feedback(FeedbackInput{Rating: FeedbackAngenehm, Pain: ip(2)}, Baseline(Answers{Mode: exercise.ModusVorbeugend}), 0); o.Rule != "R-12" {
		t.Fatalf("A-18: %+v", o)
	}
	if b := Baseline(base()); b != 3 {
		t.Fatalf("Baseline mit F3: %d", b)
	}
}

// T-34: Übungen mit Geräten nur, wenn alle Geräte laut F12 vorhanden sind (R-07 c).
func TestT34_GeraeteFilter(t *testing.T) {
	cfg, err := LoadConfig("../../../data/rules/config.json")
	if err != nil {
		t.Fatal(err)
	}
	mk := func(id string, geraete ...string) exercise.Exercise {
		return exercise.Exercise{ID: id, Name: "Test " + id, Bereich: "nacken", Muskeln: []string{"nacken"}, Modus: exercise.Modes,
			Geraete: geraete, Video: exercise.Video{Status: exercise.VideoPlatzhalter},
			Voraussetzungen: exercise.Voraussetzungen{MaxSchmerz: ip(6)}, Freigabe: exercise.Freigabe{Status: exercise.StatusEntwurf}}
	}
	lib, err := exercise.NewLibrary([]exercise.Exercise{mk("G-00"), mk("G-01", "theraband"), mk("G-02", "theraband", "stuhl")})
	if err != nil {
		t.Fatal(err)
	}
	e := New(cfg, lib)
	for _, c := range []struct {
		f12  []string
		want []string
	}{
		{[]string{F11Nichts}, []string{"G-00"}},
		{[]string{"theraband"}, []string{"G-00", "G-01"}},
		{[]string{"theraband", "stuhl"}, []string{"G-00", "G-01", "G-02"}},
		{[]string{"stuhl"}, []string{"G-00"}},
	} {
		for _, a := range []Answers{base(), {Mode: exercise.ModusVorbeugend, F1: Ja, F2: []string{"nacken"}}} {
			a.F12 = c.f12
			if d := e.Evaluate(a, nil); !slices.Equal(d.Exercises, c.want) {
				t.Errorf("T-34 F12=%v modus=%q: erwartet %v, bekommen %v", c.f12, a.Mode, c.want, d.Exercises)
			}
		}
	}
}
