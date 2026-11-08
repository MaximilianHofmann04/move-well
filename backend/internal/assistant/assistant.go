// Package assistant verbindet Freitext mit Regelwerk und Wissensbasis.
// Reihenfolge laut specs/04-rag.md: erst R-10 und R-14 (Regelwerk), dann RAG.
package assistant

import (
	"context"
	"strings"

	"move-well/backend/internal/knowledge"
	"move-well/backend/internal/rules"
)

type Reply struct {
	Text    string             `json:"text"`
	Rule    string             `json:"rule,omitempty"`
	Mode    string             `json:"mode"` // regel | extraktiv | sprachmodell | kein_treffer
	Sources []knowledge.Source `json:"sources"`
	Warning *rules.Decision    `json:"warning,omitempty"`
	Notruf  bool               `json:"notruf"`
}

type Assistant struct {
	Engine *rules.Engine
	KB     *knowledge.Service
}

func (a *Assistant) Reply(ctx context.Context, text string) (Reply, error) {
	if d := a.Engine.FreeTextCheck(text); d != nil {
		return Reply{Text: strings.Join(d.Texts, " "), Rule: "R-10", Mode: "regel", Warning: d, Notruf: d.Notruf,
			Sources: a.KB.Explain(ctx, []string{"R-10"})}, nil
	}
	if a.Engine.Cfg.CheckText(text).R14 {
		return Reply{Text: a.Engine.Cfg.Text("R-14"), Rule: "R-14", Mode: "regel"}, nil
	}
	ans, err := a.KB.Ask(ctx, text)
	if err != nil {
		return Reply{}, err
	}
	return Reply{Text: ans.Text, Rule: ans.Rule, Mode: ans.Mode, Sources: ans.Sources}, nil
}
