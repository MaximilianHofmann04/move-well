// Package assistant prüft Freitext mit dem Regelwerk (R-10, R-14).
// Die Wissensbasis entfällt (specs/04-rag.md); greift keine Regel, gibt es einen festen Text.
package assistant

import (
	"context"
	"strings"

	"move-well/backend/internal/rules"
)

type Reply struct {
	Text    string          `json:"text"`
	Rule    string          `json:"rule,omitempty"`
	Mode    string          `json:"mode"` // regel | fest
	Warning *rules.Decision `json:"warning,omitempty"`
	Notruf  bool            `json:"notruf"`
}

type Assistant struct {
	Engine *rules.Engine
}

func (a *Assistant) Reply(_ context.Context, text string) (Reply, error) {
	if d := a.Engine.FreeTextCheck(text); d != nil {
		return Reply{Text: strings.Join(d.Texts, " "), Rule: "R-10", Mode: "regel", Warning: d, Notruf: d.Notruf}, nil
	}
	if a.Engine.Cfg.CheckText(text).R14 {
		return Reply{Text: a.Engine.Cfg.Text("R-14"), Rule: "R-14", Mode: "regel"}, nil
	}
	return Reply{Text: a.Engine.Cfg.Text("freitext"), Mode: "fest"}, nil
}
