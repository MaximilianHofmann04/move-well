package session

import (
	"reflect"
	"slices"
	"strings"
	"testing"

	"move-well/backend/internal/assistant"
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/rules"
)

// A-20: Freitext im Chat als Antwortvorschlag für die aktuelle Frage (02-dialog.md, 01-rules.md).

func TestA20_Begriffsabgleich(t *testing.T) {
	m, _ := newManager(t)
	b := m.Engine.Cfg.Antworten
	for _, c := range []struct {
		text string
		want []string
	}{
		{"ja", []string{"ja"}},
		{"Ja, genau", []string{"ja"}},
		{"ich bin 30 Jahre", nil},          // „ja“ nicht in „Jahre“
		{"stimmt nicht", []string{"nein"}}, // längerer Begriff gewinnt, „stimmt“ zählt nicht
		{"ich weiß nicht", []string{"unsicher"}},
		{"ja und nein", []string{"ja", "nein"}},
	} {
		got := matchCategories(c.text, map[string][]string{"ja": b.Ja, "nein": b.Nein, "unsicher": b.Unsicher})
		if !reflect.DeepEqual(got, c.want) {
			t.Errorf("%q: %v, erwartet %v", c.text, got, c.want)
		}
	}
}

func TestA20_Koerperbegriffe(t *testing.T) {
	m, _ := newManager(t)
	for _, c := range []struct {
		text string
		want []string
	}{
		{"ich habe Nackenschmerzen", []string{"nacken_links", "nacken_rechts"}},
		{"rechte Schulter und Kreuz", []string{"schulter_vorne_rechts", "schulter_hinten_rechts", "unterer_ruecken"}},
		{"am linken Schulterblatt", []string{"schulter_hinten_links"}}, // nicht zusätzlich „Schulter vorne“
		{"unterer Rücken", []string{"unterer_ruecken"}},
		{"mein Knie", nil}, // keine Muskelgruppe im Katalog, nichts erfinden
		{"ich gehe wandern", nil},
	} {
		got := m.bodyTerms(c.text)
		if !reflect.DeepEqual(got, c.want) {
			t.Errorf("%q: %v, erwartet %v", c.text, got, c.want)
		}
	}
}

func TestA20_Begriffslisten_nurGueltigeIDs(t *testing.T) {
	m, _ := newManager(t)
	b := m.Engine.Cfg.Antworten
	for term, ids := range b.Koerper {
		for _, id := range ids {
			if _, ok := exercise.MuscleByID(id); !ok {
				t.Errorf("koerper %q: unbekannte Muskelgruppe %q", term, id)
			}
		}
	}
	for id := range b.Geraete {
		if !exercise.IsEquipment(id) {
			t.Errorf("geraete: unbekanntes Gerät %q", id)
		}
	}
	for id := range b.F11 {
		if !validOption(questions["F11"], id) {
			t.Errorf("f11: unbekannte Option %q", id)
		}
	}
}

func TestA20_VorschlagJeFragetyp(t *testing.T) {
	m, _ := newManager(t)
	for _, c := range []struct {
		q, text string
		want    any // nil: kein Vorschlag
	}{
		{"F1", "ja", "ja"},
		{"F1", "ich bin 34", "ja"},
		{"F1", "ich bin 16", "nein"},
		{"F0", "ich habe nackenschmerzen", "beschwerden"},
		{"F0", "ich will fit bleiben", "vorbeugend"},
		{"F0", "Hallo", nil},
		{"V1", "ja", V1Bestaetigt},
		{"V1", "nein", V1NichtBestaetigt},
		{"F6", "nein", "nein"},
		{"F6", "weiß nicht", "unsicher"},
		{"F6", "ja und nein", nil},
		{"F3", "so etwa 4", 4},
		{"F3", "6 von 10", 6},
		{"F3", "zwischen 3 und 5", nil},
		{"F3", "12", nil},
		{"F4", "seit 3 Tagen", rules.DauerUnter1W},
		{"F4", "gestern", rules.DauerUnter1W},
		{"F4", "seit 3 Wochen", rules.Dauer1bis6W},
		{"F4", "seit einem Monat", rules.Dauer1bis6W},
		{"F4", "seit zwei Monaten", rules.DauerUeber6W},
		{"F10", "nein", "nein"},
		{"F11", "nichts davon", []string{rules.F11Nichts}},
		{"F11", "Bandscheibenvorfall", []string{"bandscheibenvorfall_hals"}},
		{"F12", "Stuhl und Handtuch", []string{"stuhl", "handtuch"}},
		{"F12", "nichts", []string{rules.F11Nichts}},
		{"F13", "zieht seit dem Umzug", "zieht seit dem Umzug"},
	} {
		got, label, ok := m.interpret(questions[c.q], c.text)
		if c.want == nil {
			if ok {
				t.Errorf("%s %q: kein Vorschlag erwartet, bekommen %v", c.q, c.text, got)
			}
			continue
		}
		if !ok || !reflect.DeepEqual(got, c.want) || label == "" {
			t.Errorf("%s %q: %v (%q, %v), erwartet %v", c.q, c.text, got, label, ok, c.want)
		}
	}
}

// bis beantwortet T-01 bis vor die Frage qid.
func bis(t *testing.T, m *Manager, qid string) View {
	t.Helper()
	v := start(t, m, false, "")
	for _, a := range t01Answers {
		if a.q == qid {
			return v
		}
		var err error
		if v, err = m.Answer(ctx, v.SessionID, a.q, js(a.v)); err != nil {
			t.Fatal(err)
		}
	}
	t.Fatalf("frage %s nicht in T-01", qid)
	return v
}

func message(t *testing.T, m *Manager, id, text string) (assistant.Reply, View) {
	t.Helper()
	r, v, err := m.Message(ctx, id, text)
	if err != nil {
		t.Fatal(err)
	}
	return r, v
}

func TestT41_F0AusChatMitMerkerFuerF2(t *testing.T) {
	m, _ := newManager(t)
	v := bis(t, m, "F0")
	r, v2 := message(t, m, v.SessionID, "ich habe nackenschmerzen")
	if r.Mode != "vorschlag" || r.Vorschlag == nil || r.Vorschlag.Frage != "F0" || r.Vorschlag.Antwort != exercise.ModusBeschwerden || r.Vorschlag.Art != "antwort" {
		t.Fatalf("T-41 Vorschlag: %+v", r)
	}
	if v2.Question.ID != "F0" {
		t.Fatalf("T-41: Vorschlag darf nichts beantworten: %+v", v2.Question)
	}
	if !strings.Contains(r.Text, "Nacken") {
		t.Errorf("T-41: Merker fehlt im Text: %q", r.Text)
	}
	// Übernehmen = normale Antwort mit dem vorgeschlagenen Wert
	v3, err := m.Answer(ctx, v.SessionID, r.Vorschlag.Frage, js(r.Vorschlag.Antwort))
	if err != nil || v3.Question.ID != "F5" {
		t.Fatalf("T-41 nach Übernehmen: %+v %v", v3.Question, err)
	}
	for _, q := range []string{"F5", "F6", "F7", "F8"} {
		v3, _ = m.Answer(ctx, v.SessionID, q, js("nein"))
	}
	if v3.Question.ID != "F2" || !reflect.DeepEqual(v3.Question.Vorauswahl, []string{"nacken_links", "nacken_rechts"}) {
		t.Fatalf("T-41 Vorauswahl F2: %+v", v3.Question)
	}
}

func TestT42_WarnfrageNurMitBestaetigung(t *testing.T) {
	m, _ := newManager(t)
	v := bis(t, m, "F6")
	r, v2 := message(t, m, v.SessionID, "nein")
	if r.Vorschlag == nil || r.Vorschlag.Frage != "F6" || r.Vorschlag.Antwort != "nein" || v2.Question.ID != "F6" {
		t.Fatalf("T-42: %+v %+v", r, v2.Question)
	}
	r, v2 = message(t, m, v.SessionID, "ja und nein")
	if r.Vorschlag != nil || v2.Question.ID != "F6" {
		t.Fatalf("T-42 widersprüchlich: %+v", r)
	}
}

func TestT43_SchmerzUndDauer(t *testing.T) {
	m, _ := newManager(t)
	v := bis(t, m, "F3")
	r, _ := message(t, m, v.SessionID, "so etwa 4")
	if r.Vorschlag == nil || r.Vorschlag.Antwort != 4 {
		t.Fatalf("T-43 F3: %+v", r)
	}
	v, _ = m.Answer(ctx, v.SessionID, "F3", js(r.Vorschlag.Antwort))
	r, _ = message(t, m, v.SessionID, "seit 3 Wochen")
	if r.Vorschlag == nil || r.Vorschlag.Frage != "F4" || r.Vorschlag.Antwort != rules.Dauer1bis6W {
		t.Fatalf("T-43 F4: %+v", r)
	}
}

func TestT44_KoerpermodellAusChat(t *testing.T) {
	m, _ := newManager(t)
	v := bis(t, m, "F2")
	r, v2 := message(t, m, v.SessionID, "rechte Schulter und Kreuz")
	want := []string{"schulter_vorne_rechts", "schulter_hinten_rechts", "unterer_ruecken"}
	if r.Vorschlag == nil || r.Vorschlag.Art != "markiert" || r.Vorschlag.Frage != "F2" {
		t.Fatalf("T-44: %+v", r)
	}
	if v2.Question.ID != "F2" || !reflect.DeepEqual(v2.Question.Vorauswahl, want) {
		t.Fatalf("T-44 Vorauswahl: %+v", v2.Question)
	}
	// weitere Nachricht ergänzt die Vorauswahl
	_, v2 = message(t, m, v.SessionID, "und die linke Wade")
	if !slices.Contains(v2.Question.Vorauswahl, "wade_links") || !slices.Contains(v2.Question.Vorauswahl, "unterer_ruecken") {
		t.Fatalf("T-44 ergänzen: %+v", v2.Question.Vorauswahl)
	}
}

func TestT45_R10VorVorschlag(t *testing.T) {
	m, _ := newManager(t)
	v := bis(t, m, "F6")
	r, v2 := message(t, m, v.SessionID, "mein Arm ist taub, nein")
	if r.Rule != "R-10" || r.Vorschlag != nil || v2.State != StateEnde {
		t.Fatalf("T-45: %+v %+v", r, v2)
	}
}

func TestT46_NichtVerstanden(t *testing.T) {
	m, _ := newManager(t)
	v := bis(t, m, "F4")
	r, v2 := message(t, m, v.SessionID, "Test")
	if r.Mode != "fest" || r.Vorschlag != nil || r.Text != m.Engine.Cfg.Text("freitext_unklar") || v2.Question.ID != "F4" {
		t.Fatalf("T-46: %+v", r)
	}
}

func TestA20_SprachmodellNurFuerKoerperbereiche(t *testing.T) {
	m, _ := newManager(t)
	fx := &fakeExtractor{out: []string{"wade_links", "erfunden"}}
	m.Extractor = fx
	v := bis(t, m, "F2")
	r, v2 := message(t, m, v.SessionID, "da unten hinten links, wo es zieht") // keine Körperbegriffe aus der Liste
	if r.Vorschlag == nil || !reflect.DeepEqual(v2.Question.Vorauswahl, []string{"wade_links"}) {
		t.Fatalf("Sprachmodell-Vorschlag: %+v %+v", r, v2.Question.Vorauswahl)
	}
	calls := fx.calls
	v = bis(t, m, "F4")
	message(t, m, v.SessionID, "seit drei Tagen")
	if fx.calls != calls {
		t.Fatal("für F4 darf das Sprachmodell nicht genutzt werden")
	}
}
