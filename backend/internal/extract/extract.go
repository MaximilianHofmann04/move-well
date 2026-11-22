// Package extract übersetzt Freitext (F13) mit dem Sprachmodell in Auswahl-IDs des Körpermodells.
// Das Ergebnis ist nur eine Vorauswahl, die Nutzer:in bestätigt sie (00-constitution.md, Abschnitt 2).
// Ungültige Ausgaben werden verworfen (R-15). Ans Modell geht nur der Text, keine Kennungen (05-api.md).
package extract

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"sort"
	"strings"

	"move-well/backend/internal/llm"
)

type Extractor struct {
	LLM llm.Client
}

const system = "Du ordnest eine Beschreibung von Beschwerden Körperbereichen zu. Antworte nur mit JSON der Form " +
	"{\"auswahl\": [\"id\", ...]}. Verwende nur IDs aus der Liste. Wenn nichts eindeutig passt, gib eine leere Liste zurück. " +
	"Stelle keine Diagnose und gib keine weiteren Texte aus."

var ErrInvalid = errors.New("ungültige modellausgabe")

// Muscles liefert die erlaubten IDs (Schlüssel von allowed), die das Modell nennt, ohne Doppelte.
func (e *Extractor) Muscles(ctx context.Context, text string, allowed map[string]string) ([]string, error) {
	ids := make([]string, 0, len(allowed))
	for id := range allowed {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	var b strings.Builder
	b.WriteString("Erlaubte IDs:\n")
	for _, id := range ids {
		fmt.Fprintf(&b, "%s = %s\n", id, allowed[id])
	}
	b.WriteString("\nBeschreibung:\n")
	b.WriteString(text)

	out, err := e.LLM.Complete(ctx, system, b.String())
	if err != nil {
		return nil, err
	}
	start, end := strings.Index(out, "{"), strings.LastIndex(out, "}")
	if start < 0 || end <= start {
		return nil, ErrInvalid
	}
	var res struct {
		Auswahl []string `json:"auswahl"`
	}
	if err := json.Unmarshal([]byte(out[start:end+1]), &res); err != nil || res.Auswahl == nil {
		return nil, ErrInvalid
	}
	got, seen := []string{}, map[string]bool{}
	for _, id := range res.Auswahl {
		if _, ok := allowed[id]; ok && !seen[id] {
			seen[id] = true
			got = append(got, id)
		}
	}
	return got, nil
}
