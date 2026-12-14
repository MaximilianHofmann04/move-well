package session

import (
	"context"
	"slices"
	"strings"
	"testing"

	"move-well/backend/internal/lang"
	"move-well/backend/internal/rules"
)

var ctxEN = lang.With(ctx, lang.EN)

// T-50: Jede Frage hat einen englischen Text und englische Bezeichnungen für alle festen Optionen.
func TestT50_FragenEnglisch(t *testing.T) {
	for id, q := range questions {
		en, ok := questionsEN[id]
		if !ok || strings.TrimSpace(en.Text) == "" {
			t.Errorf("%s: englischer Text fehlt", id)
			continue
		}
		if (q.Hinweis != "") != (en.Hinweis != "") {
			t.Errorf("%s: Hinweis fehlt in einer Sprache", id)
		}
		if len(en.Items) != len(q.Items) {
			t.Errorf("%s: %d Items, erwartet %d", id, len(en.Items), len(q.Items))
		}
		for _, o := range q.Options {
			if q.Type == "equipment" && o.Value != rules.F11Nichts {
				continue // Katalog (exercise.EquipmentIn)
			}
			if strings.TrimSpace(optionEN(id, o.Value)) == "" {
				t.Errorf("%s: Option %s ohne englische Bezeichnung", id, o.Value)
			}
		}
	}
	for id := range questionsEN {
		if _, ok := questions[id]; !ok && id != keyF2Vorsorge {
			t.Errorf("englischer Text für unbekannte Frage %s", id)
		}
	}
}

// T-47: Start auf Englisch, Werte unverändert.
func TestT47_StartEnglisch(t *testing.T) {
	m, _ := newManager(t)
	v, err := m.Start(ctxEN, false, "")
	if err != nil {
		t.Fatal(err)
	}
	q := v.Question
	if q == nil || q.ID != "F1" || q.Text != "Are you at least 18 years old?" {
		t.Fatalf("F1: %+v", q)
	}
	if !slices.Equal(q.Options, []Option{{rules.Ja, "Yes"}, {rules.Nein, "No"}}) {
		t.Errorf("Optionen: %+v", q.Options)
	}
	if v.KIHinweis == KIHinweis || v.KIHinweis == "" {
		t.Errorf("KI-Hinweis nicht englisch: %q", v.KIHinweis)
	}
	v, err = m.Answer(ctxEN, v.SessionID, "F1", js("ja"))
	if err != nil || v.Question.ID != "F0" || v.Question.Options[0].Value != "vorbeugend" || v.Question.Options[0].Label != "I want to train preventively" {
		t.Fatalf("F0: %+v %v", v.Question, err)
	}
	// Die Vorlage selbst bleibt deutsch.
	if questions["F1"].Text != "Bist du mindestens 18 Jahre alt?" {
		t.Error("deutsche Frage verändert")
	}
}

// T-48: Gleiche Entscheidung wie auf Deutsch, Texte englisch.
func TestT48_WarnzeichenEnglisch(t *testing.T) {
	m, _ := newManager(t)
	de := answerT01(t, m, start(t, m, false, "").SessionID, map[string]any{"F6": "ja"})
	id := start(t, m, false, "").SessionID
	var v View
	var err error
	for _, a := range t01Answers {
		val := a.v
		if a.q == "F6" {
			val = "ja"
		}
		if v, err = m.Answer(ctxEN, id, a.q, js(val)); err != nil {
			t.Fatal(err)
		}
		if v.State != StateFrage {
			break
		}
	}
	if v.State != StateEnde || v.Decision == nil || !slices.Equal(v.Decision.Rules, de.Decision.Rules) || v.Decision.Notruf != de.Decision.Notruf || v.Decision.Kind != de.Decision.Kind {
		t.Fatalf("Entscheidung abweichend: %+v / %+v", v.Decision, de.Decision)
	}
	cfg := m.Engine.Cfg
	if v.Decision.Texts[0] != cfg.TextIn("R-02", lang.EN) || v.Decision.Texts[1] != cfg.TextIn("R-02-notruf", lang.EN) {
		t.Errorf("Texte: %v", v.Decision.Texts)
	}
	// Dieselbe Sitzung auf Deutsch gelesen: deutsche Texte.
	g, _ := m.Get(ctx, id)
	if g.Decision.Texts[0] != cfg.Text("R-02") {
		t.Errorf("deutsch: %v", g.Decision.Texts)
	}
}

// T-49: Sprachwechsel mitten in der Sitzung, auch bei Rückfrage und Hinweisen.
func TestT49_SprachwechselInDerSitzung(t *testing.T) {
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"F0", "beschwerden"}, {"F5", "unsicher"}})
	de, _ := m.Get(ctx, id)
	v, err := m.Get(ctxEN, id)
	if err != nil {
		t.Fatal(err)
	}
	cfg := m.Engine.Cfg
	if v.State != de.State || v.Question.ID != "F5" || !v.Question.Rueckfrage || v.QuestionProgress.Current != de.QuestionProgress.Current {
		t.Fatalf("Zustand: %+v", v)
	}
	if v.Question.Text != questionsEN["F5"].Text || v.Question.Hinweis != cfg.TextIn("R-09", lang.EN) {
		t.Errorf("Frage: %q / %q", v.Question.Text, v.Question.Hinweis)
	}
	if v.Question.Options[2].Value != rules.Unsicher || v.Question.Options[2].Label != "Not sure" {
		t.Errorf("Optionen: %+v", v.Question.Options)
	}
	if len(v.Notices) != 1 || v.Notices[0].Rule != "R-09" || v.Notices[0].Text != cfg.TextIn("R-09", lang.EN) {
		t.Errorf("Hinweise: %+v", v.Notices)
	}
	if x, _ := m.Get(lang.With(ctx, "xx"), id); x.Question.Text != de.Question.Text || x.Notices[0].Text != cfg.Text("R-09") {
		t.Errorf("unbekannte Sprache muss deutsch sein: %+v", x.Question)
	}
	// Sichere Annahme „Ja“ als Hinweis, englisch.
	v, err = m.Answer(ctxEN, id, "F5", js("unsicher"))
	if err != nil || v.State != StateEnde {
		t.Fatalf("R-09 → R-02: %+v %v", v, err)
	}
	if !slices.ContainsFunc(v.Notices, func(n Notice) bool { return n.Text == cfg.TextIn("R-09-ja", lang.EN) }) {
		t.Errorf("Hinweis R-09-ja: %+v", v.Notices)
	}
}

func TestFragenEnglischKatalogUndSchmerz(t *testing.T) {
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"F0", "beschwerden"}, {"F5", "nein"}, {"F6", "nein"}, {"F7", "nein"}, {"F8", "nein"}})
	v, _ := m.Get(ctxEN, id)
	if v.Question.ID != "F2" || v.Question.Text != questionsEN["F2"].Text || !slices.Contains(v.Question.Options, Option{"nacken_links", "Neck (upper trapezius) (left)"}) {
		t.Fatalf("F2: %+v", v.Question)
	}
	answerAll(t, m, id, [][2]any{{"F2", []string{"nacken_links"}}, {"F13", ""}, {"F3", "viel"}})
	v, _ = m.Get(ctxEN, id)
	if v.Question.Type != "choice" || v.Question.Options[len(v.Question.Options)-1] != (Option{rules.Unsicher, "Don't know"}) {
		t.Errorf("Rückfrage Schmerz: %+v", v.Question.Options)
	}
	answerAll(t, m, id, [][2]any{{"F3", 3}, {"F4", "lt1w"}, {"F9", "nein"}, {"F10", "nein"}, {"F11", []string{"nichts"}}})
	v, _ = m.Get(ctxEN, id)
	if v.Question.ID != "F12" || !slices.Contains(v.Question.Options, Option{"stuhl", "Chair"}) || !slices.Contains(v.Question.Options, Option{rules.F11Nichts, "None of these"}) {
		t.Errorf("F12: %+v", v.Question.Options)
	}
}

func TestVorsorgeF2Englisch(t *testing.T) {
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"F0", "vorbeugend"}})
	v, _ := m.Get(ctxEN, id)
	if v.Question.ID != "V1" || len(v.Question.Items) != 4 || v.Question.Items[0] != questionsEN["V1"].Items[0] {
		t.Fatalf("V1: %+v", v.Question)
	}
	answerAll(t, m, id, [][2]any{{"V1", V1Bestaetigt}})
	v, _ = m.Get(ctxEN, id)
	en := questionsEN[keyF2Vorsorge]
	if v.Question.Text != en.Text || v.Question.Hinweis != en.Hinweis || slices.ContainsFunc(v.Question.Options, func(o Option) bool { return o.Value == "ganzkoerper" }) {
		t.Errorf("F2 vorsorge: %+v", v.Question)
	}
}

func TestChatEnglisch(t *testing.T) {
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"F0", "beschwerden"}, {"F5", "nein"}})
	cfg := m.Engine.Cfg
	r, v, err := m.Message(ctxEN, id, "nein")
	if err != nil || r.Vorschlag == nil || r.Vorschlag.Label != "No" || r.Text != strings.ReplaceAll(cfg.TextIn("vorschlag", lang.EN), "{antwort}", "No") {
		t.Fatalf("Vorschlag: %+v %v", r, err)
	}
	if v.Question.Text != questionsEN["F6"].Text {
		t.Errorf("Frage: %q", v.Question.Text)
	}
	if r, _, _ = m.Message(ctxEN, id, "hello"); r.Text != cfg.TextIn("freitext_unklar", lang.EN) {
		t.Errorf("unklar: %q", r.Text)
	}
	r, v, _ = m.Message(ctxEN, id, "mein Arm ist taub")
	if r.Rule != "R-10" || r.Text != cfg.TextIn("R-10", lang.EN)+" "+cfg.TextIn("R-02", lang.EN) || v.State != StateEnde || v.Decision.Texts[0] != cfg.TextIn("R-10", lang.EN) {
		t.Errorf("R-10: %+v", r)
	}
}

func TestChatEnglischKoerpermodell(t *testing.T) {
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"F0", "beschwerden"}, {"F5", "nein"}, {"F6", "nein"}, {"F7", "nein"}, {"F8", "nein"}})
	r, _, _ := m.Message(ctxEN, id, "linker Nacken und Rücken unten")
	if r.Vorschlag == nil || !strings.Contains(r.Vorschlag.Label, "Neck (upper trapezius) (left)") || !strings.Contains(r.Vorschlag.Label, "Lower back") {
		t.Errorf("Körpermodell: %+v", r.Vorschlag)
	}
	r, _, _ = m.Message(ctxEN, id, "Nacken")
	if !strings.Contains(r.Vorschlag.Label, "Neck (upper trapezius) (both sides)") {
		t.Errorf("beide Seiten: %q", r.Vorschlag.Label)
	}
}

// T-52: Englischer Freitext löst R-10 aus, in beiden Sprachen der Oberfläche.
func TestT52_FreitextEnglischWarnzeichen(t *testing.T) {
	for _, c := range []context.Context{ctx, ctxEN} {
		m, _ := newManager(t)
		id := start(t, m, false, "").SessionID
		answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"F0", "beschwerden"}})
		r, v, err := m.Message(c, id, "my arm feels numb")
		if err != nil || r.Rule != "R-10" || v.State != StateEnde || v.Decision.Kind != rules.KindWarnzeichen {
			t.Fatalf("R-10 im Chat: %+v %+v %v", r, v.Decision, err)
		}
		v = answerT01(t, m, start(t, m, false, "").SessionID, map[string]any{"F13": "I have chest pain"})
		if v.State != StateEnde || v.Decision == nil || !v.Decision.Notruf || !slices.Contains(v.Decision.Rules, "R-10") {
			t.Fatalf("R-10 bei F13 mit Notruf: %+v", v.Decision)
		}
	}
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}, {"F0", "beschwerden"}})
	if r, _, _ := m.Message(ctxEN, id, "mein Arm ist taub"); r.Rule != "R-10" {
		t.Error("deutscher Freitext in der englischen Oberfläche muss erkannt werden")
	}
}

// T-53: R-14 auf Englisch, Dialog geht weiter.
func TestT53_R14Englisch(t *testing.T) {
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}})
	r, v, err := m.Message(ctxEN, id, "which painkiller should I take?")
	if err != nil || r.Rule != "R-14" || r.Text != m.Engine.Cfg.TextIn("R-14", lang.EN) || v.State != StateFrage {
		t.Fatalf("R-14: %+v %v", r, err)
	}
}

// T-54: Antwortvorschläge aus englischem Freitext (A-20, A-21).
func TestT54_VorschlaegeEnglisch(t *testing.T) {
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	answerAll(t, m, id, [][2]any{{"F1", "ja"}})
	suggest := func(text string) any {
		t.Helper()
		r, _, err := m.Message(ctxEN, id, text)
		if err != nil || r.Vorschlag == nil {
			t.Fatalf("%q: kein Vorschlag: %+v %v", text, r, err)
		}
		return r.Vorschlag.Antwort
	}
	if v := suggest("my neck hurts"); v != "beschwerden" {
		t.Errorf("F0: %v", v)
	}
	answerAll(t, m, id, [][2]any{{"F0", "beschwerden"}, {"F5", "nein"}})
	if v := suggest("no"); v != rules.Nein {
		t.Errorf("F6 no: %v", v)
	}
	if r, _, _ := m.Message(ctxEN, id, "yes and no"); r.Vorschlag != nil {
		t.Error("„yes and no“ darf keinen Vorschlag ergeben")
	}
	if v := suggest("I'm not sure"); v != rules.Unsicher {
		t.Errorf("F6 not sure: %v", v)
	}
	answerAll(t, m, id, [][2]any{{"F6", "nein"}, {"F7", "nein"}, {"F8", "nein"}})
	v := suggest("right shoulder and lower back")
	if ids, ok := v.([]string); !ok || !slices.Equal(ids, []string{"nacken_links", "nacken_rechts", "schulter_vorne_rechts", "schulter_hinten_rechts", "unterer_ruecken"}) { // Nacken aus F0 gemerkt (T-41)
		t.Errorf("F2: %v", v)
	}
	answerAll(t, m, id, [][2]any{{"F2", []string{"nacken_links"}}, {"F13", ""}})
	if v := suggest("about four"); v != 4 {
		t.Errorf("F3 four: %v", v)
	}
	if v := suggest("maybe 6 out of 10"); v != 6 {
		t.Errorf("F3 6 out of 10: %v", v)
	}
	answerAll(t, m, id, [][2]any{{"F3", 3}})
	for text, want := range map[string]string{"for 3 weeks": rules.Dauer1bis6W, "since yesterday": rules.DauerUnter1W, "a few days": rules.DauerUnter1W, "for two months": rules.DauerUeber6W} {
		if v := suggest(text); v != want {
			t.Errorf("F4 %q: %v, erwartet %s", text, v, want)
		}
	}
	answerAll(t, m, id, [][2]any{{"F4", "lt1w"}, {"F9", "nein"}, {"F10", "nein"}})
	if v := suggest("none of these"); !slices.Equal(v.([]string), []string{rules.F11Nichts}) {
		t.Errorf("F11: %v", v)
	}
	answerAll(t, m, id, [][2]any{{"F11", []string{"nichts"}}})
	if v := suggest("a chair and a towel"); !slices.Equal(v.([]string), []string{"stuhl", "handtuch"}) {
		t.Errorf("F12: %v", v)
	}
}

// T-55: Übungen in der Auswahl und in der Übungsansicht englisch.
func TestT55_UebungenEnglisch(t *testing.T) {
	m, _ := newManager(t)
	id := start(t, m, false, "").SessionID
	var v View
	var err error
	for _, a := range t01Answers {
		if v, err = m.Answer(ctxEN, id, a.q, js(a.v)); err != nil {
			t.Fatal(err)
		}
	}
	if v.State != StateAuswahl || len(v.Candidates) == 0 {
		t.Fatalf("Auswahl: %+v", v)
	}
	for _, c := range v.Candidates {
		de, _ := m.Engine.Lib.Get(c.ID)
		if de.EN == nil || c.Name != de.EN.Name || c.EN != nil {
			t.Errorf("%s: Name %q nicht englisch", c.ID, c.Name)
		}
	}
	v, err = m.Choose(ctxEN, id, []string{v.Candidates[0].ID})
	if err != nil || v.Exercise == nil {
		t.Fatal(err)
	}
	de, _ := m.Engine.Lib.Get(v.Exercise.ID)
	if v.Exercise.Name != de.EN.Name || v.Exercise.Abbruchregeln[0] != de.EN.Abbruchregeln[0] || v.Exercise.Abbruchregeln[0] == de.Abbruchregeln[0] {
		t.Errorf("Übung nicht englisch: %+v", v.Exercise)
	}
	g, _ := m.Get(ctx, id)
	if g.Exercise.Name != de.Name {
		t.Error("deutsche Ansicht verändert")
	}
}
