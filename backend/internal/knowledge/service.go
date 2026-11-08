package knowledge

import (
	"context"
	"fmt"
	"log"
	"sort"
	"strings"
	"unicode"

	"move-well/backend/internal/llm"
	"move-well/backend/internal/rules"
)

// Source ist eine Quellenangabe in einer Antwort.
type Source struct {
	ID       string  `json:"id"`
	Titel    string  `json:"titel"`
	Abschn   string  `json:"abschnitt"`
	Text     string  `json:"text"`
	Quelle   string  `json:"quelle"`
	Freigabe string  `json:"freigabe"`
	Score    float64 `json:"score,omitempty"`
}

func toSource(c Chunk, score float64) Source {
	return Source{ID: c.ID, Titel: c.Title, Abschn: c.Section, Text: c.Text, Quelle: c.Quelle, Freigabe: c.Freigabe, Score: score}
}

type Answer struct {
	Text    string   `json:"text"`
	Mode    string   `json:"mode"` // extraktiv | sprachmodell | kein_treffer
	Sources []Source `json:"sources"`
	Rule    string   `json:"rule,omitempty"` // R-15 bei Fallback
}

// Service beantwortet Fragen aus der Wissensbasis. Er wird erst aufgerufen,
// nachdem das Regelwerk R-10 und R-14 geprüft hat (assistant.Reply).
type Service struct {
	Store    VectorStore
	Embedder Embedder
	LLM      llm.Client
	Cfg      rules.Config
	MinScore float64
	TopK     int
}

func NewService(store VectorStore, emb Embedder, client llm.Client, cfg rules.Config) *Service {
	if client == nil {
		client = llm.Disabled{}
	}
	return &Service{Store: store, Embedder: emb, LLM: client, Cfg: cfg, MinScore: 0.12, TopK: 3}
}

// Index bettet alle Abschnitte ein und ersetzt den Index.
func (s *Service) Index(ctx context.Context, chunks []Chunk) error {
	if f, ok := s.Embedder.(interface{ Fit([]string) }); ok {
		corpus := make([]string, len(chunks))
		for i, c := range chunks {
			corpus[i] = c.Title + " " + c.Section + " " + c.Text
		}
		f.Fit(corpus)
	}
	for i := range chunks {
		chunks[i].Embedding = s.embedChunk(chunks[i])
	}
	return s.Store.Replace(ctx, chunks)
}

// weighted wird von Embeddern unterstützt, die Textteile gewichten können.
type weighted interface {
	EmbedWeighted(parts map[string]float32) []float32
}

func (s *Service) embedChunk(c Chunk) []float32 {
	if w, ok := s.Embedder.(weighted); ok {
		return w.EmbedWeighted(map[string]float32{c.Section: 3, c.Title: 0.5, c.Text: 1})
	}
	return s.Embedder.Embed(c.Title + " " + c.Section + " " + c.Text)
}

func (s *Service) Ask(ctx context.Context, question string) (Answer, error) {
	vec := s.Embedder.Embed(question)
	if isZero(vec) { // nur unbekannte Begriffe: kein Treffer möglich (T-27)
		return Answer{Text: s.Cfg.Text("kein_treffer"), Mode: "kein_treffer"}, nil
	}
	hits, err := s.Store.Search(ctx, vec, s.TopK*3)
	if err != nil {
		return Answer{}, err
	}
	// Die Schwelle gilt für die reine Ähnlichkeit. Danach rücken Abschnitte nach vorne,
	// deren Überschrift zur Frage passt (z. B. „Was ist ein Schleudertrauma?“).
	var kept []Hit
	for _, h := range hits {
		if h.Score >= s.MinScore {
			kept = append(kept, h)
		}
	}
	q := Tokens(question)
	qType := questionType(question)
	rank := func(h Hit) float64 {
		r := h.Score + 0.3*jaccard(q, Tokens(h.Chunk.Section))
		if qType != "" && qType == questionType(h.Chunk.Section) {
			r += 0.25 // gleicher Fragetyp, z. B. „Was ist …“ zu „Was ist …“
		}
		return r
	}
	sort.SliceStable(kept, func(i, j int) bool { return rank(kept[i]) > rank(kept[j]) })
	if len(kept) > s.TopK {
		kept = kept[:s.TopK]
	}
	var srcs []Source
	for _, h := range kept {
		srcs = append(srcs, toSource(h.Chunk, h.Score))
	}
	if len(srcs) == 0 {
		return Answer{Text: s.Cfg.Text("kein_treffer"), Mode: "kein_treffer"}, nil
	}
	extractive := Answer{Text: srcs[0].Text, Mode: "extraktiv", Sources: srcs}
	if !s.LLM.Enabled() {
		return extractive, nil
	}
	out, err := s.LLM.Complete(ctx, systemPrompt, buildUserPrompt(question, srcs))
	if err != nil || s.Cfg.ViolatesOutputPolicy(out) {
		if err != nil {
			log.Printf("rag: sprachmodell-fallback (R-15): %v", err)
		} else {
			log.Printf("rag: modellausgabe verworfen (verbotsliste), fallback R-15")
		}
		extractive.Rule = "R-15"
		return extractive, nil
	}
	return Answer{Text: out, Mode: "sprachmodell", Sources: srcs}, nil
}

// Explain liefert zu jeder Regel den passendsten verschlagworteten Abschnitt.
func (s *Service) Explain(ctx context.Context, ruleIDs []string) []Source {
	var out []Source
	seen := map[string]bool{}
	for _, r := range ruleIDs {
		cands, err := s.Store.ByRule(ctx, r)
		if err != nil || len(cands) == 0 {
			continue
		}
		q := s.Embedder.Embed(r + " " + s.Cfg.Text(r))
		best, bestScore := cands[0], -2.0
		for _, c := range cands {
			v := c.Embedding
			if len(v) == 0 {
				v = s.embedChunk(c)
			}
			if sc := Cosine(q, v); sc > bestScore {
				best, bestScore = c, sc
			}
		}
		if !seen[best.ID] {
			seen[best.ID] = true
			out = append(out, toSource(best, 0))
		}
	}
	return out
}

const systemPrompt = `Du formulierst Antworten für den Assistenten "Move Well" freundlich und kurz auf Deutsch um.
Regeln:
- Verwende ausschließlich Informationen aus den gegebenen Auszügen. Erfinde nichts.
- Keine Diagnosen, keine Medikamente, keine Dosierungen.
- Schlage keine Übungen vor und ändere keine Sicherheitsempfehlung ab.
- Wenn die Auszüge die Frage nicht beantworten, sage das.`

func buildUserPrompt(q string, srcs []Source) string {
	var b strings.Builder
	fmt.Fprintf(&b, "Frage: %s\n\nAuszüge:\n", q)
	for i, s := range srcs {
		fmt.Fprintf(&b, "[%d] %s – %s: %s\n", i+1, s.Titel, s.Abschn, s.Text)
	}
	return b.String()
}

// questionType liefert die ersten zwei Wörter einer Frage, z. B. „was ist“ oder „wann sollte“.
func questionType(s string) string {
	words := strings.FieldsFunc(fold(s), func(r rune) bool { return !unicode.IsLetter(r) })
	if len(words) < 2 {
		return ""
	}
	switch words[0] {
	case "was", "wie", "wann", "warum", "wieso", "welche", "wer", "wo", "kann", "darf", "muss", "werden", "ist":
		return words[0] + " " + words[1]
	}
	return ""
}

func jaccard(a, b []string) float64 {
	if len(a) == 0 || len(b) == 0 {
		return 0
	}
	set := map[string]int{}
	for _, x := range a {
		set[x] |= 1
	}
	for _, x := range b {
		set[x] |= 2
	}
	both := 0
	for _, v := range set {
		if v == 3 {
			both++
		}
	}
	return float64(both) / float64(len(set))
}

func isZero(v []float32) bool {
	for _, x := range v {
		if x != 0 {
			return false
		}
	}
	return true
}
