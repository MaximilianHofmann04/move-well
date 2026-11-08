// Package llm ist der LLM-Adapter (specs/05-api.md). Er ist die einzige Schnittstelle
// zum Modellanbieter. Das Modell formuliert nur um, es entscheidet nichts.
package llm

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"strings"
	"time"
)

var ErrDisabled = errors.New("sprachmodell nicht konfiguriert")

type Client interface {
	Complete(ctx context.Context, system, user string) (string, error)
	Enabled() bool
}

// Disabled wird genutzt, solange kein Anbieter ausgewählt ist (M2).
type Disabled struct{}

func (Disabled) Complete(context.Context, string, string) (string, error) { return "", ErrDisabled }
func (Disabled) Enabled() bool                                            { return false }

// OpenAICompatible spricht eine Chat-Completions-API an. Welcher Anbieter (EU-Hosting, AVV)
// genutzt wird, ist offen und wird nur über .env konfiguriert.
type OpenAICompatible struct {
	BaseURL, Model, APIKey string
	HTTP                   *http.Client
}

func NewOpenAICompatible(baseURL, model, apiKey string) *OpenAICompatible {
	return &OpenAICompatible{BaseURL: strings.TrimRight(baseURL, "/"), Model: model, APIKey: apiKey, HTTP: &http.Client{Timeout: 20 * time.Second}}
}

func (c *OpenAICompatible) Enabled() bool { return true }

func (c *OpenAICompatible) Complete(ctx context.Context, system, user string) (string, error) {
	body, _ := json.Marshal(map[string]any{
		"model":       c.Model,
		"temperature": 0,
		"messages": []map[string]string{
			{"role": "system", "content": system},
			{"role": "user", "content": user},
		},
	})
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.BaseURL+"/chat/completions", bytes.NewReader(body))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/json")
	if c.APIKey != "" {
		req.Header.Set("Authorization", "Bearer "+c.APIKey)
	}
	resp, err := c.HTTP.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return "", fmt.Errorf("sprachmodell: status %d", resp.StatusCode)
	}
	var out struct {
		Choices []struct {
			Message struct {
				Content string `json:"content"`
			} `json:"message"`
		} `json:"choices"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&out); err != nil {
		return "", err
	}
	if len(out.Choices) == 0 || strings.TrimSpace(out.Choices[0].Message.Content) == "" {
		return "", errors.New("sprachmodell: leere antwort")
	}
	return strings.TrimSpace(out.Choices[0].Message.Content), nil
}
