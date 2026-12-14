// Package session ist der Dialog-Zustandsautomat (specs/02-dialog.md).
// Alle Entscheidungen kommen aus rules.Engine.
package session

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"sync"
	"time"

	"move-well/backend/internal/assistant"
	"move-well/backend/internal/auth"
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/lang"
	"move-well/backend/internal/rules"
	"move-well/backend/internal/store"
)

type State string

const (
	StateFrage             State = "frage"
	StateAuswahl           State = "auswahl" // R-07: Nutzer:in wählt aus den zulässigen Übungen
	StateUebung            State = "uebung"
	StateSchmerzRueckfrage State = "schmerz_rueckfrage"
	StateEnde              State = "ende"
)

const KIHinweis = "Ich bin ein KI-Assistent, kein Ersatz für Ärzt:innen oder Therapeut:innen."

var (
	ErrNotFound   = errors.New("sitzung nicht gefunden")
	ErrBadRequest = errors.New("ungültige anfrage")
)

func bad(format string, a ...any) error {
	return fmt.Errorf("%w: %s", ErrBadRequest, fmt.Sprintf(format, a...))
}

// Notice ist ein Hinweis. In der Sitzung steht nur der Textschlüssel; den Text setzt view in der Sprache der Anfrage ein.
type Notice struct {
	Rule string `json:"rule,omitempty"`
	Text string `json:"text"`
	Key  string `json:"-"`
}

type Session struct {
	mu        sync.Mutex
	ID        string
	ProfileID string
	Owner     string // Konto-ID (auth), leer ohne Anmeldung
	free      string // selbst gewählte Übung (R-17), leer bei normaler Sitzung
	Consent   bool
	StartedAt time.Time
	touched   time.Time

	state      State
	order      []string // Fragenreihenfolge je Modus (R-16, A-19)
	idx        int
	clarifying bool
	raw        map[string]any
	answers    rules.Answers

	decision *rules.Decision
	plan     []string
	chosen   []string // eigene Auswahl nach R-07
	suggest  []string // Vorauswahl für F2B aus F13
	hint     []string // Vorauswahl für F2 aus dem Chat (A-20), zählt erst mit Bestätigung
	pos      int
	done     map[string]bool
	blocked  map[string]bool
	unpleas  int
	afterR11 bool
	feedback []store.FeedbackRecord
	notices  []Notice
	endRules []string
	saved    bool
}

// View ist die Antwort an das Frontend.
type View struct {
	SessionID string             `json:"session_id"`
	ProfileID string             `json:"profile_id,omitempty"`
	Consent   bool               `json:"consent"`
	KIHinweis string             `json:"ki_hinweis"`
	State     State              `json:"state"`
	Question  *Question          `json:"question,omitempty"`
	Notices   []Notice           `json:"notices"`
	Decision  *rules.Decision    `json:"decision,omitempty"`
	Exercise  *exercise.Exercise `json:"exercise,omitempty"`
	// FreeExercise ist die selbst gewählte Übung eines freien Trainings (R-17).
	FreeExercise string `json:"free_exercise,omitempty"`
	// Candidates sind im Zustand „auswahl“ alle zulässigen Übungen (R-07), ChoiceMax die Höchstzahl.
	Candidates []exercise.Exercise `json:"candidates,omitempty"`
	ChoiceMax  int                 `json:"choice_max,omitempty"`
	Progress   *Progress           `json:"progress,omitempty"`
	// QuestionProgress zeigt „Frage x von y“ im Frontend.
	QuestionProgress *Progress `json:"question_progress,omitempty"`
	EndRules         []string  `json:"end_rules,omitempty"`
}

type Progress struct {
	Current int `json:"current"`
	Total   int `json:"total"`
}

// Extractor übersetzt Freitext in Auswahl-IDs (internal/extract). Nil, wenn kein Sprachmodell konfiguriert ist.
type Extractor interface {
	Muscles(ctx context.Context, text string, allowed map[string]string) ([]string, error)
}

type Manager struct {
	Engine    *rules.Engine
	Extractor Extractor
	Assistant *assistant.Assistant
	Profiles  store.ProfileStore
	TTL       time.Duration
	Now       func() time.Time

	mu       sync.Mutex
	sessions map[string]*Session
}

func NewManager(e *rules.Engine, profiles store.ProfileStore) *Manager {
	return &Manager{Engine: e, Assistant: &assistant.Assistant{Engine: e}, Profiles: profiles,
		TTL: 2 * time.Hour, Now: time.Now, sessions: map[string]*Session{}}
}

// Start legt eine Sitzung an. Mit Einwilligung wird ein Profil geladen oder neu angelegt.
func (m *Manager) Start(ctx context.Context, consent bool, profileID string) (View, error) {
	return m.start(ctx, consent, profileID, "")
}

// StartFree legt ein freies Training mit einer selbst gewählten Übung an (R-17): F1, V1, dann die Übung.
func (m *Manager) StartFree(ctx context.Context, consent bool, profileID, exerciseID string) (View, error) {
	x, ok := m.Engine.Lib.Get(exerciseID)
	if !ok || x.Platzhalter {
		return View{}, bad("unbekannte übung %q", exerciseID)
	}
	return m.start(ctx, consent, profileID, exerciseID)
}

func (m *Manager) start(ctx context.Context, consent bool, profileID, free string) (View, error) {
	m.sweep()
	now := m.Now()
	s := &Session{ID: store.NewProfileID(), Owner: owner(ctx), Consent: consent, StartedAt: now, touched: now, state: StateFrage,
		order: orderBeschwerden, raw: map[string]any{}, done: map[string]bool{}, blocked: map[string]bool{}}
	if free != "" { // R-17: Vorsorge-Modus ohne F0
		s.free, s.order, s.answers.Mode = free, orderFrei, exercise.ModusVorbeugend
	}
	if consent {
		var p *store.Profile
		if profileID != "" {
			var err error
			if p, err = m.Profiles.Get(ctx, profileID); err != nil {
				return View{}, err
			}
		}
		if p == nil {
			if profileID == "" {
				profileID = store.NewProfileID()
			}
			// Mit Konto ist die Profil-ID fest (05-api.md, Abschnitt 3b); nach einer Löschung entsteht ein leeres Profil.
			p = &store.Profile{ID: profileID, CreatedAt: now, ConsentAt: now}
			if err := m.Profiles.Save(ctx, p); err != nil {
				return View{}, err
			}
		}
		s.ProfileID = p.ID
		for _, b := range p.Blocks {
			s.blocked[b.ExerciseID] = true
		}
	}
	m.mu.Lock()
	m.sessions[s.ID] = s
	m.mu.Unlock()
	return m.view(ctx, s), nil
}

func owner(ctx context.Context) string {
	if a := auth.From(ctx); a != nil {
		return a.ID
	}
	return ""
}

// Owner liefert die Konto-ID, der die Sitzung gehört (05-api.md, Abschnitt 3b).
func (m *Manager) Owner(id string) (string, error) {
	s, err := m.get(id)
	if err != nil {
		return "", err
	}
	return s.Owner, nil
}

func (m *Manager) get(id string) (*Session, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	s, ok := m.sessions[id]
	if !ok {
		return nil, ErrNotFound
	}
	return s, nil
}

// sweep entfernt abgelaufene Sitzungen (Sitzungsdaten verfallen, specs/06-privacy.md).
func (m *Manager) sweep() {
	m.mu.Lock()
	defer m.mu.Unlock()
	for id, s := range m.sessions {
		if m.Now().Sub(s.touched) > m.TTL {
			delete(m.sessions, id)
		}
	}
}

func (m *Manager) Get(ctx context.Context, id string) (View, error) {
	s, err := m.get(id)
	if err != nil {
		return View{}, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	return m.view(ctx, s), nil
}

// currentQuestion liefert die offene Frage mit Texten in der Sprache l (02-dialog.md, Abschnitt 2b).
func (m *Manager) currentQuestion(s *Session, l string) *Question {
	var q Question
	key := ""
	switch s.state {
	case StateFrage:
		q = questions[s.order[s.idx]]
		key = q.ID
		if q.ID == "F2B" {
			q.Options = bodymapOptions(l)
			q.Vorauswahl = s.suggest
		}
		if q.ID == "F2" {
			q.Options = bodymapOptions(l)
			q.Vorauswahl = s.hint
			if s.answers.Vorsorge() {
				q.Text = F2Vorsorge
				q.Hinweis = "Tippe die Muskeln an, die du trainieren möchtest."
				key = keyF2Vorsorge
			}
		}
	case StateSchmerzRueckfrage:
		q = questions[QPainAfterR11]
		key = q.ID
	default:
		return nil
	}
	q = localizeQuestion(q, key, l)
	if s.clarifying {
		q.Rueckfrage = true
		q.Hinweis = m.Engine.Cfg.TextIn("R-09", l)
		if q.Type == "number" {
			q.Type = "choice"
			q.Options = painOptions(l)
		}
	}
	return &q
}

func (m *Manager) view(ctx context.Context, s *Session) View {
	l := lang.From(ctx)
	cfg := m.Engine.Cfg
	v := View{SessionID: s.ID, ProfileID: s.ProfileID, FreeExercise: s.free, Consent: s.Consent, KIHinweis: KIHinweis, State: s.state,
		Question: m.currentQuestion(s, l), Notices: make([]Notice, 0, len(s.notices)), Decision: cfg.Localize(s.decision, l), EndRules: s.endRules}
	if l == lang.EN {
		v.KIHinweis = kiHinweisEN
	}
	for _, n := range s.notices {
		if n.Key != "" {
			n.Text = cfg.TextIn(n.Key, l)
		}
		v.Notices = append(v.Notices, n)
	}
	if s.state == StateFrage {
		v.QuestionProgress = &Progress{Current: s.idx + 1, Total: len(s.order)}
	}
	if s.state == StateAuswahl && s.decision != nil {
		for _, id := range s.decision.Exercises {
			if ex, ok := m.Engine.Lib.Get(id); ok {
				v.Candidates = append(v.Candidates, ex.In(l))
			}
		}
		v.ChoiceMax = m.Engine.Cfg.Schwellen.MaxUebungen
	}
	if s.state == StateUebung && s.pos < len(s.plan) {
		if ex, ok := m.Engine.Lib.Get(s.plan[s.pos]); ok {
			ex = ex.In(l)
			v.Exercise = &ex
		}
		v.Progress = &Progress{Current: s.pos + 1, Total: len(s.plan)}
	}
	return v
}

var firstInt = regexp.MustCompile(`-?\d+`)

// parsePain liefert den Wert und ob er eindeutig im Bereich 0–10 liegt.
func parsePain(raw json.RawMessage) (int, string, bool) {
	var n float64
	if json.Unmarshal(raw, &n) == nil {
		return int(n), "", n == float64(int(n)) && n >= 0 && n <= 10
	}
	var str string
	if json.Unmarshal(raw, &str) != nil {
		return 0, "", false
	}
	str = strings.TrimSpace(str)
	if m := firstInt.FindString(str); m != "" {
		i, _ := strconv.Atoi(m)
		return i, str, i >= 0 && i <= 10 && len(firstInt.FindAllString(str, -1)) == 1
	}
	return 0, str, false
}

func parseString(raw json.RawMessage) (string, error) {
	var str string
	if err := json.Unmarshal(raw, &str); err != nil {
		return "", bad("antwort muss ein text sein")
	}
	return strings.TrimSpace(str), nil
}

func validOption(q Question, v string) bool {
	for _, o := range q.Options {
		if o.Value == v {
			return true
		}
	}
	return false
}

func (m *Manager) Answer(ctx context.Context, id, qid string, raw json.RawMessage) (View, error) {
	s, err := m.get(id)
	if err != nil {
		return View{}, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	s.touched = m.Now()
	s.notices = nil
	switch s.state {
	case StateFrage:
		if s.order[s.idx] != qid {
			return View{}, bad("erwartet antwort auf %s, nicht %s", s.order[s.idx], qid)
		}
		if err := m.answerQuestion(ctx, s, qid, raw); err != nil {
			return View{}, err
		}
	case StateSchmerzRueckfrage:
		if qid != QPainAfterR11 {
			return View{}, bad("erwartet antwort auf %s", QPainAfterR11)
		}
		m.answerPainAfterR11(ctx, s, raw)
	default:
		return View{}, bad("im zustand %s ist keine antwort möglich", s.state)
	}
	return m.view(ctx, s), nil
}

func (m *Manager) clarify(s *Session) {
	s.clarifying = true
	s.notices = append(s.notices, Notice{Rule: "R-09", Key: "R-09"})
}

func (m *Manager) answerQuestion(ctx context.Context, s *Session, qid string, raw json.RawMessage) error {
	q := questions[qid]
	a := &s.answers
	switch q.Type {
	case "yesno":
		v, err := parseString(raw)
		if err != nil || !validOption(q, v) {
			return bad("ungültige antwort für %s", qid)
		}
		if v == rules.Unsicher { // R-09, A-04
			if !s.clarifying {
				m.clarify(s)
				return nil
			}
			v = rules.Ja
			s.notices = append(s.notices, Notice{Rule: "R-09", Key: "R-09-ja"})
		}
		s.raw[qid] = v
		switch qid {
		case "F1":
			a.F1 = v
		case "F5":
			a.F5 = v
		case "F6":
			a.F6 = v
		case "F7":
			a.F7 = v
		case "F8":
			a.F8 = v
		case "F9":
			a.F9 = v
		}
	case "mode": // F0
		v, err := parseString(raw)
		if err != nil || !validOption(q, v) {
			return bad("ungültige antwort für %s", qid)
		}
		s.raw[qid] = v
		a.Mode = v
		if v == exercise.ModusVorbeugend {
			s.order = orderVorsorge
		}
	case "confirm": // V1, R-16
		v, err := parseString(raw)
		if err != nil || !validOption(q, v) {
			return bad("ungültige antwort für %s", qid)
		}
		s.raw[qid] = v
		if v == V1NichtBestaetigt { // A-19: weiter mit dem Dialog „bei Beschwerden“
			a.Mode = exercise.ModusBeschwerden
			s.order = orderModusWechsel
			if s.free != "" { // R-17: freies Training ohne F0
				s.order = append([]string{"F1", "V1"}, anamnese...)
			}
		}
	case "bodymap": // F2, A-14 bis A-16
		var sel []string
		if err := json.Unmarshal(raw, &sel); err != nil {
			return bad("F2 erwartet eine liste von muskelgruppen")
		}
		muscles, err := exercise.ResolveSelection(sel)
		if err != nil {
			return bad("%v", err)
		}
		a.F2 = muscles
		s.raw["F2"] = sel // mit Seite (A-16); F2B ersetzt F2
	case "text": // F13, optional
		v, err := parseString(raw)
		if err != nil {
			return err
		}
		s.raw[qid] = v
		if v != "" {
			a.FreeTexts = append(a.FreeTexts, v)
			if d := m.Engine.FreeTextCheck(v); d != nil { // R-10 vor jedem Sprachmodell-Aufruf
				m.finish(ctx, s, d)
				return nil
			}
			if m.Engine.Cfg.CheckText(v).R14 { // T-37: Standardantwort, Dialog geht weiter
				s.notices = append(s.notices, Notice{Rule: "R-14", Key: "R-14"})
			}
			m.suggestFromText(ctx, s, v)
		}
	case "choice":
		v, err := parseString(raw)
		if err != nil || !validOption(q, v) {
			return bad("ungültige antwort für %s", qid)
		}
		s.raw[qid] = v
		a.F4 = v
	case "number": // F3
		p, text, ok := parsePain(raw)
		if text != "" && text != rules.Unsicher {
			a.FreeTexts = append(a.FreeTexts, text)
			if d := m.Engine.FreeTextCheck(text); d != nil { // R-10
				m.finish(ctx, s, d)
				return nil
			}
		}
		if !ok {
			if !s.clarifying { // R-09: genau eine Rückfrage
				m.clarify(s)
				return nil
			}
			p = 10 // A-05: sichere Annahme
			s.notices = append(s.notices, Notice{Rule: "R-09", Key: "R-09-schmerz"})
		}
		a.F3 = &p
		s.raw[qid] = p
	case "yesno_text": // F10, A-10
		v, err := parseString(raw)
		if err != nil || v == "" {
			return bad("ungültige antwort für %s", qid)
		}
		s.raw[qid] = v
		switch strings.ToLower(v) {
		case rules.Ja, rules.Nein:
			a.F10 = strings.ToLower(v)
		default:
			a.F10 = rules.Ja
			a.FreeTexts = append(a.FreeTexts, v)
		}
	case "equipment": // F12
		var vs []string
		if err := json.Unmarshal(raw, &vs); err != nil || len(vs) == 0 {
			return bad("F12 erwartet eine liste mit mindestens einer option")
		}
		for _, v := range vs {
			if !validOption(q, v) {
				return bad("ungültiges gerät %q", v)
			}
		}
		if slices.Contains(vs, rules.F11Nichts) && len(vs) > 1 {
			return bad("„nichts davon“ kann nicht mit geräten kombiniert werden")
		}
		a.F12 = vs
		s.raw[qid] = vs
	case "multi": // F11
		var vs []string
		if err := json.Unmarshal(raw, &vs); err != nil || len(vs) == 0 {
			return bad("F11 erwartet eine liste mit mindestens einer option")
		}
		for _, v := range vs {
			if !validOption(q, v) {
				return bad("ungültige option %q", v)
			}
		}
		if slices.Contains(vs, rules.F11Nichts) && len(vs) > 1 {
			return bad("„nichts davon“ kann nicht mit anderen optionen kombiniert werden")
		}
		a.F11 = vs
		s.raw[qid] = vs
	}
	s.clarifying = false

	// Sofortprüfungen: R-01, R-10, R-02.
	if qid == "F1" {
		if d := m.Engine.AgeCheck(a.F1); d != nil {
			m.finish(ctx, s, d)
			return nil
		}
	}
	for _, t := range a.FreeTexts {
		if d := m.Engine.FreeTextCheck(t); d != nil {
			m.finish(ctx, s, d)
			return nil
		}
	}
	if warningQuestions[qid] {
		if d := m.Engine.WarningCheck(*a); d != nil {
			m.finish(ctx, s, d)
			return nil
		}
	}
	s.idx++
	if s.idx < len(s.order) {
		return nil
	}
	if s.free != "" && a.Vorsorge() { // R-17: die gewählte Übung startet direkt, wenn das Regelwerk sie zulässt
		d := m.Engine.CheckFree(*a, s.free, s.blocked)
		if d.Kind != rules.KindUebungen {
			m.finish(ctx, s, &d)
			return nil
		}
		s.decision = &d
		s.chosen, s.plan, s.pos, s.state = []string{s.free}, []string{s.free}, 0, StateUebung
		s.notices = append(s.notices, Notice{Rule: "R-17", Key: "R-17"})
		return nil
	}
	d := m.Engine.Evaluate(*a, s.blocked)
	if d.Kind != rules.KindUebungen {
		m.finish(ctx, s, &d)
		return nil
	}
	s.decision = &d
	s.state = StateAuswahl
	if len(d.Exercises) == 1 { // A-13
		s.notices = append(s.notices, Notice{Rule: "R-07", Key: "A-13"})
	}
	return nil
}

// suggestFromText fragt das Sprachmodell nach Muskeln im Freitext. Nennt es gültige, noch nicht gewählte
// Bereiche, folgt F2B zur Bestätigung. Ausfall oder ungültige Ausgabe: keine Vorauswahl (R-15).
func (m *Manager) suggestFromText(ctx context.Context, s *Session, text string) {
	if m.Extractor == nil {
		return
	}
	allowed := map[string]string{}
	for _, o := range exercise.SelectionOptions() {
		if !strings.HasPrefix(o.ID, exercise.SelBereichPrefix) {
			allowed[o.ID] = o.Label
		}
	}
	ids, err := m.Extractor.Muscles(ctx, text, allowed)
	if err != nil {
		s.notices = append(s.notices, Notice{Rule: "R-15", Key: "R-15"})
		return
	}
	current, _ := s.raw["F2"].([]string)
	suggest := slices.Clone(current)
	for _, id := range ids {
		if _, ok := allowed[id]; ok && !slices.Contains(suggest, id) {
			suggest = append(suggest, id)
		}
	}
	if len(suggest) == len(current) {
		return
	}
	s.suggest = suggest
	s.order = slices.Insert(slices.Clone(s.order), s.idx+1, "F2B")
}

// Choose übernimmt die eigene Auswahl (R-07). Das Regelwerk prüft, dass nur zulässige Übungen gewählt sind.
func (m *Manager) Choose(ctx context.Context, id string, ids []string) (View, error) {
	s, err := m.get(id)
	if err != nil {
		return View{}, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	s.touched = m.Now()
	if s.state != StateAuswahl || s.decision == nil {
		return View{}, bad("im zustand %s ist keine auswahl möglich", s.state)
	}
	if err := m.Engine.CheckChoice(s.decision.Exercises, ids); err != nil {
		return View{}, bad("%v", err)
	}
	s.notices = nil
	s.chosen = slices.Clone(ids)
	s.plan = slices.Clone(ids)
	s.pos = 0
	s.state = StateUebung
	return m.view(ctx, s), nil
}

func (m *Manager) Feedback(ctx context.Context, id, exID string, in rules.FeedbackInput) (View, error) {
	s, err := m.get(id)
	if err != nil {
		return View{}, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	s.touched = m.Now()
	s.notices = nil
	if s.state != StateUebung || s.pos >= len(s.plan) {
		return View{}, bad("keine übung aktiv")
	}
	if s.plan[s.pos] != exID {
		return View{}, bad("aktive übung ist %s", s.plan[s.pos])
	}
	switch in.Rating {
	case rules.FeedbackAngenehm, rules.FeedbackUnangenehm, rules.FeedbackSchmerz:
	default:
		return View{}, bad("ungültiges feedback %q", in.Rating)
	}
	if in.Pain != nil && (*in.Pain < 0 || *in.Pain > 10) {
		return View{}, bad("schmerzwert muss zwischen 0 und 10 liegen")
	}
	out := m.Engine.Feedback(in, rules.Baseline(s.answers), s.unpleas)
	s.feedback = append(s.feedback, store.FeedbackRecord{ExerciseID: exID, Rating: in.Rating, Pain: in.Pain, NewSymptoms: in.NewSymptoms, Rule: out.Rule, At: m.Now()})
	s.done[exID] = true
	if out.Block {
		m.block(ctx, s, exID, out.Rule)
	}
	switch out.Action {
	case rules.ActionWeiter:
		s.unpleas = 0
		s.pos++
		if s.afterR11 || s.pos >= len(s.plan) {
			m.end(ctx, s, "ende")
		}
	case rules.ActionSchmerzRueckfrage: // R-11
		s.unpleas++
		if s.answers.Vorsorge() { // A-18: keine Rückfrage, direkt A-07
			s.notices = append(s.notices, Notice{Rule: out.Rule, Key: "R-11-vorbeugend"})
			m.alternativeAfterR11(ctx, s)
			break
		}
		s.state = StateSchmerzRueckfrage
		s.notices = append(s.notices, Notice{Rule: out.Rule, Key: out.Rule})
	case rules.ActionEnde: // R-12, R-13
		s.notices = append(s.notices, Notice{Rule: out.Rule, Key: out.Rule})
		m.end(ctx, s, out.Rule)
	}
	return m.view(ctx, s), nil
}

func (m *Manager) answerPainAfterR11(ctx context.Context, s *Session, raw json.RawMessage) {
	p, _, ok := parsePain(raw)
	if !ok {
		if !s.clarifying {
			m.clarify(s)
			return
		}
		p = 10
	}
	s.clarifying = false
	aborted := s.plan[s.pos]
	if m.Engine.PainAfterR11(p, rules.Baseline(s.answers)) { // A-08
		m.block(ctx, s, aborted, "R-12")
		s.notices = append(s.notices, Notice{Rule: "R-12", Key: "R-12"})
		m.end(ctx, s, "R-12")
		return
	}
	m.alternativeAfterR11(ctx, s)
}

// alternativeAfterR11 bietet nach R-11 höchstens eine Alternative an (A-07), sonst endet die Sitzung.
func (m *Manager) alternativeAfterR11(ctx context.Context, s *Session) {
	aborted := s.plan[s.pos]
	if !s.afterR11 {
		chosen := map[string]bool{}
		for _, c := range s.chosen {
			chosen[c] = true
		}
		if alt, ok := m.Engine.Alternative(s.answers, aborted, s.done, s.blocked, chosen); ok { // A-07, A-17
			s.plan, s.pos, s.afterR11, s.state = []string{alt}, 0, true, StateUebung
			s.notices = append(s.notices, Notice{Rule: "R-11", Key: "R-11-alternative"})
			return
		}
	}
	s.notices = append(s.notices, Notice{Rule: "R-11", Key: "R-11-ende"})
	m.end(ctx, s, "R-11")
}

// Message verarbeitet Freitext: Regelwerk (R-10, R-14), dann Antwortvorschlag für die aktuelle Frage (A-20), sonst fester Text.
func (m *Manager) Message(ctx context.Context, id, text string) (assistant.Reply, View, error) {
	s, err := m.get(id)
	if err != nil {
		return assistant.Reply{}, View{}, err
	}
	text = strings.TrimSpace(text)
	if text == "" {
		return assistant.Reply{}, View{}, bad("text fehlt")
	}
	reply, err := m.Assistant.Reply(ctx, text)
	if err != nil {
		return assistant.Reply{}, View{}, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	s.touched = m.Now()
	s.notices = nil
	if reply.Warning != nil && s.state != StateEnde {
		s.answers.FreeTexts = append(s.answers.FreeTexts, text)
		m.finish(ctx, s, reply.Warning)
	} else if reply.Mode == "fest" {
		m.suggestAnswer(ctx, s, text, &reply) // A-20: erst nach R-10/R-14
	}
	return reply, m.view(ctx, s), nil
}

func (m *Manager) block(ctx context.Context, s *Session, exID, rule string) {
	s.blocked[exID] = true
	if !s.Consent {
		return // ohne Einwilligung nur für diese Sitzung (01-rules.md, Übungssperren)
	}
	if p, err := m.Profiles.Get(ctx, s.ProfileID); err == nil && p != nil {
		p.AddBlock(exID, rule, m.Now())
		_ = m.Profiles.Save(ctx, p)
	}
}

// finish beendet die Sitzung mit einer Regelentscheidung ohne Übungen.
func (m *Manager) finish(ctx context.Context, s *Session, d *rules.Decision) {
	s.decision = d
	m.end(ctx, s, "")
}

func (m *Manager) end(ctx context.Context, s *Session, rule string) {
	s.state = StateEnde
	if rule != "" && rule != "ende" {
		s.endRules = append(s.endRules, rule)
	}
	if rule == "ende" {
		s.notices = append(s.notices, Notice{Key: "ende"})
	}
	if !s.Consent || s.saved {
		return
	}
	if s.decision != nil && slices.Contains(s.decision.Rules, "R-01") {
		return // keine Angaben von Minderjährigen speichern
	}
	p, err := m.Profiles.Get(ctx, s.ProfileID)
	if err != nil || p == nil {
		return
	}
	rec := store.SessionRecord{SessionID: s.ID, StartedAt: s.StartedAt, EndedAt: m.Now(), Answers: s.raw, Feedback: s.feedback}
	if s.decision != nil {
		rec.Rules = append(rec.Rules, s.decision.Rules...)
		rec.Exercises = s.chosen // eigene Auswahl; die Kandidaten ergeben sich aus den Regeln
	}
	rec.Rules = append(rec.Rules, s.endRules...)
	p.Sessions = append(p.Sessions, rec)
	if m.Profiles.Save(ctx, p) == nil {
		s.saved = true
	}
}

// DeleteProfile löscht Profil, Verlauf, Feedback, Sperren und Sitzungs-Caches (specs/06-privacy.md).
func (m *Manager) DeleteProfile(ctx context.Context, profileID string) (bool, error) {
	found, err := m.Profiles.Delete(ctx, profileID)
	if err != nil {
		return false, err
	}
	m.mu.Lock()
	for id, s := range m.sessions {
		if s.ProfileID == profileID {
			delete(m.sessions, id)
			found = true
		}
	}
	m.mu.Unlock()
	return found, nil
}

// DeleteSessionsOf entfernt alle Sitzungen eines Kontos aus dem Arbeitsspeicher (Konto löschen, T-60).
func (m *Manager) DeleteSessionsOf(owner string) {
	if owner == "" {
		return
	}
	m.mu.Lock()
	defer m.mu.Unlock()
	for id, s := range m.sessions {
		if s.Owner == owner {
			delete(m.sessions, id)
		}
	}
}

func (m *Manager) Profile(ctx context.Context, profileID string) (*store.Profile, error) {
	return m.Profiles.Get(ctx, profileID)
}

// SessionCount dient Tests.
func (m *Manager) SessionCount() int {
	m.mu.Lock()
	defer m.mu.Unlock()
	return len(m.sessions)
}
