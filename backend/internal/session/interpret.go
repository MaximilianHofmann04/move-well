package session

import (
	"context"
	"regexp"
	"slices"
	"sort"
	"strconv"
	"strings"
	"sync"

	"move-well/backend/internal/assistant"
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/lang"
	"move-well/backend/internal/rules"
)

// A-20: Freitext im Chat wird deterministisch als Antwortvorschlag für die aktuelle Frage gelesen.
// Ein Vorschlag beantwortet nichts. Erst die Bestätigung schickt ihn als normale Antwort an das Regelwerk.

var (
	patternMu    sync.Mutex
	patternCache = map[string]*regexp.Regexp{}
)

// compilePattern übersetzt einen Begriff („nacken*“, „*schmerz*“, „tut weh“) in einen regulären Ausdruck
// auf normalisiertem Text. Gruppe 1 ist der getroffene Bereich.
func compilePattern(p string) *regexp.Regexp {
	patternMu.Lock()
	defer patternMu.Unlock()
	if re, ok := patternCache[p]; ok {
		return re
	}
	const letter = `[\p{L}\p{N}]`
	var parts []string
	for _, tok := range strings.Fields(rules.Normalize(p)) {
		core := regexp.QuoteMeta(strings.Trim(tok, "*"))
		if strings.HasPrefix(tok, "*") {
			core = letter + "*" + core
		}
		if strings.HasSuffix(tok, "*") {
			core += letter + "*"
		}
		parts = append(parts, core)
	}
	re := regexp.MustCompile(`(?:^|[^\p{L}\p{N}])(` + strings.Join(parts, `\s+`) + `)(?:[^\p{L}\p{N}]|$)`)
	patternCache[p] = re
	return re
}

// matchCategories liefert die Kategorien, deren Begriffe im Text vorkommen, sortiert.
// Längere Begriffe gehen vor: „stimmt nicht“ verbraucht die Stelle, „stimmt“ zählt dort nicht mehr.
func matchCategories(text string, cats map[string][]string) []string {
	type entry struct{ cat, pattern string }
	var entries []entry
	for c, ps := range cats {
		for _, p := range ps {
			if strings.TrimSpace(strings.Trim(p, "*")) != "" {
				entries = append(entries, entry{c, p})
			}
		}
	}
	sort.SliceStable(entries, func(i, j int) bool {
		li, lj := len(strings.Trim(entries[i].pattern, "*")), len(strings.Trim(entries[j].pattern, "*"))
		if li != lj {
			return li > lj
		}
		return entries[i].pattern < entries[j].pattern
	})
	n := rules.Normalize(text)
	used := make([]bool, len(n))
	found := map[string]bool{}
	for _, e := range entries {
		for _, loc := range compilePattern(e.pattern).FindAllStringSubmatchIndex(n, -1) {
			a, b := loc[2], loc[3]
			if slices.Contains(used[a:b], true) {
				continue
			}
			for i := a; i < b; i++ {
				used[i] = true
			}
			found[e.cat] = true
		}
	}
	var out []string
	for c := range found {
		out = append(out, c)
	}
	sort.Strings(out)
	return out
}

// bodyTerms bildet Körperbegriffe auf Auswahl-IDs des Körpermodells ab (Katalogreihenfolge).
// „links“/„rechts“ wählt bei seitenpaarigen Muskeln diese Seite, sonst beide.
func (m *Manager) bodyTerms(text string) []string {
	b := m.Engine.Cfg.Antworten
	terms := map[string][]string{}
	for t := range b.Koerper {
		terms[t] = []string{t}
	}
	muscles := map[string]bool{}
	for _, t := range matchCategories(text, terms) {
		for _, id := range b.Koerper[t] {
			muscles[id] = true
		}
	}
	if len(muscles) == 0 {
		return nil
	}
	sides := []string{exercise.SeiteLinks, exercise.SeiteRechts}
	if s := matchCategories(text, map[string][]string{exercise.SeiteLinks: b.Links, exercise.SeiteRechts: b.Rechts}); len(s) == 1 {
		sides = s
	}
	var out []string
	for _, mu := range exercise.Muscles {
		if !muscles[mu.ID] {
			continue
		}
		if !mu.Seitenpaarig {
			out = append(out, mu.ID)
			continue
		}
		for _, s := range sides {
			out = append(out, mu.ID+"_"+s)
		}
	}
	return out
}

// Zahlwörter und Zeitangaben auf Deutsch und Englisch (A-20, A-21). Text ist normalisiert (rules.Normalize).
const (
	numWords      = `null|eins|zwei|drei|vier|fuenf|sechs|sieben|acht|neun|zehn|zero|one|two|three|four|five|six|seven|eight|nine|ten`
	durationCount = `\d+|ein|eine|einem|einer|einen|zwei|drei|vier|fuenf|sechs|sieben|acht|neun|zehn|paar|a|an|one|two|three|four|five|six|seven|eight|nine|ten|couple|few`
	durationUnit  = `tag|tage|tagen|woche|wochen|monat|monate|monaten|jahr|jahre|jahren|day|days|week|weeks|month|months|year|years`
)

var (
	numberWords = map[string]int{"null": 0, "ein": 1, "eine": 1, "einem": 1, "einer": 1, "einen": 1, "eins": 1, "zwei": 2, "drei": 3,
		"vier": 4, "fuenf": 5, "sechs": 6, "sieben": 7, "acht": 8, "neun": 9, "zehn": 10, "paar": 3,
		"zero": 0, "a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
		"couple": 2, "few": 3}
	numberRe   = regexp.MustCompile(`\b(\d+|` + numWords + `)\b`)
	outOf10Re  = regexp.MustCompile(`\b(\d+|` + numWords + `)\s*(?:von|/|aus|out of)\s*10\b`)
	durationRe = regexp.MustCompile(`\b(` + durationCount + `)\s+(?:of\s+)?(` + durationUnit + `)\b`)
	recentRe   = regexp.MustCompile(`\b(heute|gestern|vorgestern|today|yesterday)\b`)
)

func numberValue(s string) int {
	if n, err := strconv.Atoi(s); err == nil {
		return n
	}
	return numberWords[s]
}

// painValue liest eine Schmerzstärke 0–10: „6 von 10“ oder genau eine Zahl.
func painValue(text string) (int, bool) {
	n := rules.Normalize(text)
	if mm := outOf10Re.FindStringSubmatch(n); mm != nil {
		v := numberValue(mm[1])
		return v, v >= 0 && v <= 10
	}
	all := numberRe.FindAllString(n, -1)
	if len(all) != 1 {
		return 0, false
	}
	v := numberValue(all[0])
	return v, v >= 0 && v <= 10
}

// durationValue ordnet „seit 3 Tagen“ usw. einer F4-Option zu. Widersprüchliche Angaben: kein Vorschlag.
func durationValue(text string) (string, bool) {
	n := rules.Normalize(text)
	found := map[string]bool{}
	if recentRe.MatchString(n) {
		found[rules.DauerUnter1W] = true
	}
	for _, mm := range durationRe.FindAllStringSubmatch(n, -1) {
		days := numberValue(mm[1])
		switch {
		case strings.HasPrefix(mm[2], "woche"), strings.HasPrefix(mm[2], "week"):
			days *= 7
		case strings.HasPrefix(mm[2], "monat"), strings.HasPrefix(mm[2], "month"):
			days *= 30
		case strings.HasPrefix(mm[2], "jahr"), strings.HasPrefix(mm[2], "year"):
			days *= 365
		}
		switch {
		case days < 7:
			found[rules.DauerUnter1W] = true
		case days <= 42:
			found[rules.Dauer1bis6W] = true
		default:
			found[rules.DauerUeber6W] = true
		}
	}
	if len(found) != 1 {
		return "", false
	}
	for v := range found {
		return v, true
	}
	return "", false
}

func optionLabel(q Question, v string) string {
	for _, o := range q.Options {
		if o.Value == v {
			return o.Label
		}
	}
	return v
}

func isPainQuestion(id string) bool { return id == "F3" || id == QPainAfterR11 }

// interpret liest den Text als Antwort auf q. Der Wert ist genau das, was die App an POST /answer schickt.
func (m *Manager) interpret(q Question, text string) (any, string, bool) {
	b := m.Engine.Cfg.Antworten
	jaNeinCats := func() []string {
		return matchCategories(text, map[string][]string{rules.Ja: b.Ja, rules.Nein: b.Nein, rules.Unsicher: b.Unsicher})
	}
	single := func(v string) (any, string, bool) {
		if !validOption(q, v) {
			return nil, "", false
		}
		return v, optionLabel(q, v), true
	}
	switch q.Type {
	case "yesno", "yesno_text":
		if c := jaNeinCats(); len(c) == 1 {
			return single(c[0])
		} else if len(c) == 0 && q.ID == "F1" {
			if all := numberRe.FindAllString(rules.Normalize(text), -1); len(all) == 1 {
				if age := numberValue(all[0]); age > 0 && age < 130 {
					if age >= 18 {
						return single(rules.Ja)
					}
					return single(rules.Nein)
				}
			}
		}
	case "confirm": // V1
		switch c := jaNeinCats(); {
		case slices.Equal(c, []string{rules.Ja}):
			return single(V1Bestaetigt)
		case slices.Equal(c, []string{rules.Nein}):
			return single(V1NichtBestaetigt)
		}
	case "mode": // F0
		if c := matchCategories(text, map[string][]string{exercise.ModusBeschwerden: b.ModusBeschwerden, exercise.ModusVorbeugend: b.ModusVorbeugend}); len(c) == 1 {
			return single(c[0])
		}
	case "number":
		if isPainQuestion(q.ID) {
			if v, ok := painValue(text); ok {
				return v, strconv.Itoa(v), true
			}
		}
	case "choice":
		if isPainQuestion(q.ID) { // Rückfrage nach R-09: Schmerz als Auswahl
			if v, ok := painValue(text); ok {
				return single(strconv.Itoa(v))
			}
			if slices.Equal(jaNeinCats(), []string{rules.Unsicher}) {
				return single(rules.Unsicher)
			}
		} else if q.ID == "F4" {
			if v, ok := durationValue(text); ok {
				return single(v)
			}
		}
	case "multi", "equipment": // F11, F12
		cats := map[string][]string{rules.F11Nichts: append(slices.Clone(b.Nichts), b.Nein...)}
		terms := b.Geraete
		if q.Type == "multi" {
			terms = b.F11
			cats[rules.Unsicher] = b.Unsicher
		}
		for id, ps := range terms {
			cats[id] = ps
		}
		found := matchCategories(text, cats)
		if len(found) == 0 || (len(found) > 1 && (slices.Contains(found, rules.F11Nichts) || slices.Contains(found, rules.Unsicher))) {
			return nil, "", false
		}
		var vals, labels []string
		for _, o := range q.Options { // Reihenfolge der Frage
			if slices.Contains(found, o.Value) {
				vals = append(vals, o.Value)
				labels = append(labels, o.Label)
			}
		}
		if len(vals) == len(found) {
			return vals, strings.Join(labels, ", "), true
		}
	case "text": // F13
		if t := strings.TrimSpace(text); t != "" {
			return t, t, true
		}
	}
	return nil, "", false
}

// selectionLabels beschreibt Auswahl-IDs lesbar in der Sprache l, eine Muskelgruppe pro Eintrag mit Seite.
func selectionLabels(ids []string, l string) string {
	both := " (beide Seiten)"
	if l == lang.EN {
		both = " (both sides)"
	}
	var out []string
	seen := map[string]int{}
	for _, id := range ids {
		mu, side, ok := exercise.SplitSide(id)
		if !ok {
			continue
		}
		name := exercise.MuscleLabel(mu, l)
		if i, dup := seen[mu]; dup {
			out[i] = name + both
			continue
		}
		seen[mu] = len(out)
		label := name
		if side != "" {
			label += " (" + exercise.SideLabel(side, l) + ")"
		}
		out = append(out, label)
	}
	return strings.Join(out, ", ")
}

func merge(base, add []string) []string {
	out := slices.Clone(base)
	for _, id := range add {
		if !slices.Contains(out, id) {
			out = append(out, id)
		}
	}
	return out
}

// f2Ahead: F2 kommt in dieser Sitzung noch.
func f2Ahead(s *Session) bool {
	i := slices.Index(s.order, "F2")
	return s.state == StateFrage && i > s.idx
}

// suggestAnswer ergänzt eine feste Antwort um den Vorschlag nach A-20. Nur aufrufen, wenn R-10/R-14 nicht gegriffen haben.
func (m *Manager) suggestAnswer(ctx context.Context, s *Session, text string, reply *assistant.Reply) {
	l := lang.From(ctx)
	q := m.currentQuestion(s, l)
	if q == nil {
		return // keine offene Frage: fester Text bleibt
	}
	cfg := m.Engine.Cfg
	body := m.bodyTerms(text)
	if len(body) == 0 && m.Extractor != nil && (q.Type == "bodymap" || f2Ahead(s)) {
		body = m.extractBody(ctx, text) // nur Körperbereiche, R-15: Fehler ergeben keinen Vorschlag
	}
	var texts []string
	if q.Type == "bodymap" {
		var ids []string
		for _, id := range body {
			if validOption(*q, id) {
				ids = append(ids, id)
			}
		}
		if len(ids) > 0 {
			var all []string
			if q.ID == "F2B" {
				s.suggest = merge(s.suggest, ids)
				all = s.suggest
			} else {
				s.hint = merge(s.hint, ids)
				all = s.hint
			}
			reply.Vorschlag = &assistant.Vorschlag{Frage: q.ID, Antwort: slices.Clone(all), Label: selectionLabels(all, l), Art: "markiert"}
			texts = append(texts, strings.ReplaceAll(cfg.TextIn("vorschlag_markiert", l), "{antwort}", selectionLabels(all, l)))
		}
	} else {
		if v, label, ok := m.interpret(*q, text); ok {
			reply.Vorschlag = &assistant.Vorschlag{Frage: q.ID, Antwort: v, Label: label, Art: "antwort"}
			texts = append(texts, strings.ReplaceAll(cfg.TextIn("vorschlag", l), "{antwort}", label))
		}
		if len(body) > 0 && f2Ahead(s) {
			s.hint = merge(s.hint, body)
			texts = append(texts, strings.ReplaceAll(cfg.TextIn("vorschlag_gemerkt", l), "{antwort}", selectionLabels(body, l)))
		}
	}
	if len(texts) == 0 {
		reply.Text = cfg.TextIn("freitext_unklar", l)
		return
	}
	reply.Mode = "vorschlag"
	reply.Text = strings.Join(texts, " ")
}

// extractBody fragt das Sprachmodell nach Muskelgruppen (wie F13). Nur erlaubte IDs zählen.
func (m *Manager) extractBody(ctx context.Context, text string) []string {
	allowed := map[string]string{}
	for _, o := range exercise.SelectionOptions(false) {
		if !strings.HasPrefix(o.ID, exercise.SelBereichPrefix) {
			allowed[o.ID] = o.Label
		}
	}
	ids, err := m.Extractor.Muscles(ctx, text, allowed)
	if err != nil {
		return nil
	}
	var out []string
	for _, id := range ids {
		if _, ok := allowed[id]; ok && !slices.Contains(out, id) {
			out = append(out, id)
		}
	}
	return out
}
