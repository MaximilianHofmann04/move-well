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
	Mode    string          `json:"mode"` // regel | vorschlag | fest
	Warning *rules.Decision `json:"warning,omitempty"`
	Notruf  bool            `json:"notruf"`
	// Vorschlag ist ein Antwortvorschlag für die aktuelle Frage (A-20), nur bei Mode „vorschlag“.
	Vorschlag *Vorschlag `json:"vorschlag,omitempty"`
}

// Vorschlag (05-api.md): Antwort ist genau der Wert für POST /answer. Art „antwort“ braucht den Knopf
// „Übernehmen“, Art „markiert“ steht als Vorauswahl am Körpermodell.
type Vorschlag struct {
	Frage   string `json:"frage"`
	Antwort any    `json:"antwort"`
	Label   string `json:"label"`
	Art     string `json:"art"`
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
