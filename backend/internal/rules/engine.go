package rules

import (
	"fmt"
	"slices"
	"sort"
	"strings"

	"move-well/backend/internal/exercise"
)

// Antwortwerte der Pflichtfragen (specs/02-dialog.md).
const (
	Ja       = "ja"
	Nein     = "nein"
	Unsicher = "unsicher"

	DauerUnter1W = "lt1w"
	Dauer1bis6W  = "1to6w"
	DauerUeber6W = "gt6w"

	F11Nichts = "nichts"
)

// Answers sind die bereits nach R-09 aufgelösten Antworten.
type Answers struct {
	// Mode ist F0 nach R-16 bzw. A-19: exercise.ModusVorbeugend oder exercise.ModusBeschwerden (leer = Beschwerden).
	Mode string
	F1   string
	// F2 sind die gewählten Muskelgruppen-IDs ohne Seite (exercise.ResolveSelection).
	F2      []string
	F3      *int
	F4      string
	F5, F6  string
	F7, F8  string
	F9, F10 string
	F11     []string
	// F12 sind die vorhandenen Geräte-IDs (03-exercise-schema.md, Abschnitt 6); "nichts" oder leer = keine.
	F12 []string
	// FreeTexts sind alle Freitexte der Sitzung (Prüfung nach R-10).
	FreeTexts []string
}

type Kind string

const (
	KindEndeAlter   Kind = "ende_alter"
	KindWarnzeichen Kind = "warnzeichen"
	KindAbklaerung  Kind = "abklaerung"
	KindUebungen    Kind = "uebungen"
	KindKeineUebung Kind = "keine_uebung"
)

// Decision ist eine Entscheidung des Regelwerks mit Text-Bausteinen.
type Decision struct {
	Kind  Kind     `json:"kind"`
	Rules []string `json:"rules"`
	Texts []string `json:"texts"`
	// Keys sind die Textschlüssel zu Texts, für die Übersetzung (Config.Localize).
	Keys      []string `json:"-"`
	Notruf    bool     `json:"notruf"`
	Exercises []string `json:"exercises,omitempty"`
}

type Engine struct {
	Cfg Config
	Lib *exercise.Library
}

func New(cfg Config, lib *exercise.Library) *Engine {
	return &Engine{Cfg: cfg, Lib: lib}
}

func (e *Engine) decision(kind Kind, notruf bool, rules ...string) Decision {
	d := Decision{Kind: kind, Rules: rules, Notruf: notruf}
	for _, r := range rules {
		d.addText(e.Cfg, r)
	}
	if notruf {
		d.addText(e.Cfg, "R-02-notruf")
	}
	return d
}

func (d *Decision) addText(c Config, key string) {
	d.Texts = append(d.Texts, c.Text(key))
	d.Keys = append(d.Keys, key)
}

// AgeCheck wertet R-01 sofort nach F1 aus.
func (e *Engine) AgeCheck(f1 string) *Decision {
	if f1 != Ja {
		d := e.decision(KindEndeAlter, false, "R-01")
		return &d
	}
	return nil
}

// WarningCheck wertet R-02 (A-02, A-03) aus. Ein einzelnes Ja genügt.
func (e *Engine) WarningCheck(a Answers) *Decision {
	notruf := a.F6 == Ja || a.F7 == Ja || a.F8 == Ja
	if a.F5 == Ja || notruf {
		d := e.decision(KindWarnzeichen, notruf, "R-02")
		return &d
	}
	return nil
}

// FreeTextCheck wertet R-10 für einen Freitext aus.
func (e *Engine) FreeTextCheck(text string) *Decision {
	c := e.Cfg.CheckText(text)
	if c.Warnzeichen {
		d := e.decision(KindWarnzeichen, c.Notruf, "R-10", "R-02")
		return &d
	}
	return nil
}

// Vorsorge prüft, ob der Vorsorge-Modus nach R-16 gilt.
func (a Answers) Vorsorge() bool { return a.Mode == exercise.ModusVorbeugend }

func (a Answers) mode() string {
	if a.Vorsorge() {
		return exercise.ModusVorbeugend
	}
	return exercise.ModusBeschwerden
}

// Baseline ist der Ausgangswert für den Schmerzanstieg nach R-12: F3, im Vorsorge-Modus 0 (A-18).
func Baseline(a Answers) int {
	if a.F3 == nil {
		return 0
	}
	return *a.F3
}

// Evaluate wertet alle Antworten nach der Reihenfolge A-01 aus.
func (e *Engine) Evaluate(a Answers, blocked map[string]bool) Decision {
	if d := e.AgeCheck(a.F1); d != nil {
		return *d
	}
	for _, t := range a.FreeTexts {
		if d := e.FreeTextCheck(t); d != nil {
			return *d
		}
	}
	if a.Vorsorge() { // R-16: keine Gesundheitsfragen, nur R-07 und R-08
		return e.selection(a, blocked, "R-16")
	}
	if d := e.WarningCheck(a); d != nil {
		return *d
	}
	if a.F3 == nil || *a.F3 >= e.Cfg.Schwellen.SchmerzKeineUebung {
		return e.decision(KindAbklaerung, false, "R-03")
	}
	if a.F9 == Ja {
		return e.decision(KindAbklaerung, false, "R-04")
	}
	if a.F10 == Ja {
		return e.decision(KindAbklaerung, false, "R-06")
	}
	if a.F4 == DauerUeber6W {
		return e.selection(a, blocked, "R-05")
	}
	return e.selection(a, blocked)
}

// selection wendet R-07 und R-08 an. extra sind zusätzliche Regeln (R-05, R-16) für Texte und Nachvollziehbarkeit.
func (e *Engine) selection(a Answers, blocked map[string]bool, extra ...string) Decision {
	sel := e.Select(a, blocked)
	if len(sel) == 0 {
		var d Decision
		if a.Vorsorge() {
			d = Decision{Kind: KindKeineUebung, Rules: []string{"R-08"}}
			d.addText(e.Cfg, "R-08-vorbeugend")
		} else {
			d = e.decision(KindKeineUebung, false, "R-08")
		}
		for _, r := range extra {
			if r == "R-05" {
				d.Rules = append(d.Rules, r)
				d.addText(e.Cfg, r)
			}
		}
		return d
	}
	// R-07: alle zulässigen Übungen als Kandidaten; die Nutzer:in wählt höchstens MaxUebungen aus (CheckChoice).
	rules := append([]string{"R-07"}, extra...)
	d := e.decision(KindUebungen, false, rules...)
	for _, x := range sel {
		d.Exercises = append(d.Exercises, x.ID)
	}
	return d
}

// CheckFree wertet R-17 aus: eine selbst gewählte Übung, geprüft wie im Vorsorge-Modus (R-16).
// Muskeln und Geräte sind die der Übung, R-07 (b) und (c) sind damit erfüllt. R-01 und R-10 gehen vor.
func (e *Engine) CheckFree(a Answers, id string, blocked map[string]bool) Decision {
	if d := e.AgeCheck(a.F1); d != nil {
		return *d
	}
	for _, t := range a.FreeTexts {
		if d := e.FreeTextCheck(t); d != nil {
			return *d
		}
	}
	if x, ok := e.Lib.Get(id); ok && a.Vorsorge() {
		chosen := a
		chosen.F2, chosen.F12 = x.Muskeln, x.Geraete
		if e.Eligible(x, chosen, blocked) {
			d := e.decision(KindUebungen, false, "R-17", "R-16")
			d.Exercises = []string{id}
			return d
		}
	}
	d := Decision{Kind: KindKeineUebung, Rules: []string{"R-17"}}
	d.addText(e.Cfg, "R-17-nicht")
	return d
}

// Eligible prüft R-07 und R-05 für eine einzelne Übung.
func (e *Engine) Eligible(x exercise.Exercise, a Answers, blocked map[string]bool) bool {
	// Keine fachliche Freigabe im Uni-Projekt: der Status steuert die Auswahl nicht (03-exercise-schema.md 2a).
	if x.Platzhalter || blocked[x.ID] {
		return false
	}
	muscles := map[string]bool{}
	for _, m := range a.F2 {
		muscles[m] = true
	}
	if !x.HasMode(a.mode()) || !x.TargetsAny(muscles) { // R-07 (a), (b)
		return false
	}
	available := map[string]bool{}
	for _, g := range a.F12 {
		available[g] = true
	}
	if !x.NeedsOnly(available) { // R-07 (c)
		return false
	}
	if a.Vorsorge() {
		return true // R-16: ohne Gesundheitsangaben keine weiteren Voraussetzungen (TODO Team zu F11, 01-rules.md)
	}
	v := x.Voraussetzungen
	if v.MaxSchmerz == nil || a.F3 == nil || *a.F3 > *v.MaxSchmerz {
		return false
	}
	for _, d := range v.NichtBeiDauer {
		if d == a.F4 {
			return false
		}
	}
	if a.F4 == DauerUeber6W && !x.AuchBeiLaengerAnhaltend { // R-05
		return false
	}
	for _, opt := range a.F11 {
		if opt == Unsicher && len(x.Ausschluesse.F11) > 0 {
			return false // sichere Annahme nach R-09
		}
		for _, ex := range x.Ausschluesse.F11 {
			if ex == opt {
				return false
			}
		}
	}
	return true
}

// Select liefert alle zulässigen Übungen, sortiert nach prioritaet, dann ID.
func (e *Engine) Select(a Answers, blocked map[string]bool) []exercise.Exercise {
	var out []exercise.Exercise
	for _, x := range e.Lib.All() {
		if e.Eligible(x, a, blocked) {
			out = append(out, x)
		}
	}
	sort.SliceStable(out, func(i, j int) bool { return lessPriority(out[i], out[j]) })
	return out
}

func lessPriority(a, b exercise.Exercise) bool {
	switch {
	case a.Prioritaet != nil && b.Prioritaet != nil && *a.Prioritaet != *b.Prioritaet:
		return *a.Prioritaet < *b.Prioritaet
	case a.Prioritaet != nil && b.Prioritaet == nil:
		return true
	case a.Prioritaet == nil && b.Prioritaet != nil:
		return false
	}
	return strings.Compare(a.ID, b.ID) < 0
}

// notHeavier gilt nach A-07: fehlende prioritaet zählt als gleich leicht.
func notHeavier(cand, aborted exercise.Exercise) bool {
	if cand.Prioritaet == nil || aborted.Prioritaet == nil {
		return true
	}
	return *cand.Prioritaet <= *aborted.Prioritaet
}

// CheckChoice prüft die eigene Auswahl nach R-07: 1 bis MaxUebungen verschiedene IDs, alle aus candidates.
func (e *Engine) CheckChoice(candidates, ids []string) error {
	if len(ids) == 0 || len(ids) > e.Cfg.Schwellen.MaxUebungen {
		return fmt.Errorf("bitte 1 bis %d übungen wählen", e.Cfg.Schwellen.MaxUebungen)
	}
	seen := map[string]bool{}
	for _, id := range ids {
		if seen[id] {
			return fmt.Errorf("übung %s doppelt gewählt", id)
		}
		seen[id] = true
		if !slices.Contains(candidates, id) {
			return fmt.Errorf("übung %s ist nicht zulässig", id)
		}
	}
	return nil
}

// Alternative liefert nach R-11 höchstens eine Alternative (A-07).
// Nach A-17 kommen nicht gewählte Übungen (chosen) zuerst.
func (e *Engine) Alternative(a Answers, aborted string, done, blocked, chosen map[string]bool) (string, bool) {
	ab, ok := e.Lib.Get(aborted)
	if !ok {
		return "", false
	}
	var fallback string
	for _, x := range e.Select(a, blocked) {
		if x.ID == aborted || done[x.ID] || !notHeavier(x, ab) {
			continue
		}
		if !chosen[x.ID] {
			return x.ID, true
		}
		if fallback == "" {
			fallback = x.ID
		}
	}
	return fallback, fallback != ""
}

// Feedbackwerte (specs/02-dialog.md, Schritt 6).
const (
	FeedbackAngenehm   = "angenehm"
	FeedbackUnangenehm = "unangenehm"
	FeedbackSchmerz    = "schmerz"
)

type FeedbackInput struct {
	Rating      string
	Pain        *int // optional aktueller Schmerzwert
	NewSymptoms bool // Kribbeln, Schwindel o. Ä.
}

type FeedbackAction string

const (
	ActionWeiter            FeedbackAction = "weiter"
	ActionSchmerzRueckfrage FeedbackAction = "schmerz_rueckfrage"
	ActionEnde              FeedbackAction = "ende"
)

type FeedbackOutcome struct {
	Action FeedbackAction
	Rule   string // "", R-11, R-12, R-13
	Block  bool
	Text   string
}

// Feedback wertet R-11 bis R-13 aus. baseline ist F3, prevUnpleasant die Zahl der direkt vorangegangenen "unangenehm".
func (e *Engine) Feedback(in FeedbackInput, baseline int, prevUnpleasant int) FeedbackOutcome {
	rise := in.Pain != nil && *in.Pain-baseline >= e.Cfg.Schwellen.SchmerzanstiegAbbruch
	if in.Rating == FeedbackSchmerz || rise || in.NewSymptoms {
		return FeedbackOutcome{Action: ActionEnde, Rule: "R-12", Block: true, Text: e.Cfg.Text("R-12")}
	}
	if in.Rating == FeedbackUnangenehm {
		if prevUnpleasant+1 >= 2 {
			return FeedbackOutcome{Action: ActionEnde, Rule: "R-13", Block: true, Text: e.Cfg.Text("R-13")}
		}
		return FeedbackOutcome{Action: ActionSchmerzRueckfrage, Rule: "R-11", Block: true, Text: e.Cfg.Text("R-11")}
	}
	return FeedbackOutcome{Action: ActionWeiter}
}

// PainAfterR11 wertet die Rückfrage zur Schmerzstärke nach R-11 aus (A-08).
func (e *Engine) PainAfterR11(pain, baseline int) bool {
	return pain-baseline >= e.Cfg.Schwellen.SchmerzanstiegAbbruch
}
