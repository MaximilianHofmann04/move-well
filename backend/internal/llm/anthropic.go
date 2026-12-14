package llm

import (
	"context"
	"errors"
	"strings"
	"time"

	"github.com/anthropics/anthropic-sdk-go/v2"
	"github.com/anthropics/anthropic-sdk-go/v2/option"
)

// Turn ist eine Nachricht im KI-Chat (02-dialog.md, Abschnitt 2f). Role ist "user" oder "assistant".
type Turn struct {
	Role, Text string
}

// Chatter beantwortet einen Gesprächsverlauf. Was es sagen darf, prüft der Aufrufer (internal/aichat).
type Chatter interface {
	Chat(ctx context.Context, system string, turns []Turn) (string, error)
}

// ErrRefused: das Modell hat die Antwort abgelehnt oder nichts geliefert.
var ErrRefused = errors.New("sprachmodell: keine antwort")

// DefaultAnthropicModel gilt, wenn ANTHROPIC_MODEL leer ist (05-api.md).
const DefaultAnthropicModel = "claude-opus-5-5"

// Anthropic spricht Claude über das offizielle Go-SDK an. Der Key kommt nur aus .env.
type Anthropic struct {
	client anthropic.Client
	Model  string
}

func NewAnthropic(apiKey, model string) *Anthropic {
	if model == "" {
		model = DefaultAnthropicModel
	}
	return &Anthropic{
		client: anthropic.NewClient(option.WithAPIKey(apiKey), option.WithRequestTimeout(60*time.Second)),
		Model:  model,
	}
}

func (a *Anthropic) Chat(ctx context.Context, system string, turns []Turn) (string, error) {
	msgs := make([]anthropic.BetaMessageParam, 0, len(turns))
	for _, t := range turns {
		block := anthropic.NewBetaTextBlock(t.Text)
		if t.Role == "assistant" {
			msgs = append(msgs, anthropic.BetaMessageParam{OfAssistant: &anthropic.BetaAssistantMessageParam{Content: []anthropic.BetaContentBlockParamUnion{block}}})
		} else {
			msgs = append(msgs, anthropic.NewBetaUserMessage(block))
		}
	}
	resp, err := a.client.Beta.Messages.New(ctx, anthropic.BetaMessageNewParams{
		Model:     a.Model,
		MaxTokens: 16000,
		System:    []anthropic.BetaTextBlockParam{{Text: system}},
		Messages:  msgs,
		// Lehnt das Modell aus Sicherheitsgründen ab, beantwortet ein Ersatzmodell dieselbe Anfrage.
		Betas:        []anthropic.AnthropicBeta{anthropic.AnthropicBetaServerSideFallback2026_07_01},
		Fallbacks:    anthropic.BetaFallbacksParamOfDefault(),
		OutputConfig: anthropic.BetaOutputConfigParam{Effort: anthropic.BetaOutputConfigEffortMedium},
	})
	if err != nil {
		return "", err
	}
	if resp.StopReason == anthropic.BetaStopReasonRefusal {
		return "", ErrRefused
	}
	var b strings.Builder
	for _, block := range resp.Content {
		if t, ok := block.AsAny().(anthropic.BetaTextBlock); ok {
			b.WriteString(t.Text)
		}
	}
	out := strings.TrimSpace(b.String())
	if out == "" {
		return "", ErrRefused
	}
	return out, nil
}
