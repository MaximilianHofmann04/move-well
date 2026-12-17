package api

import (
	"context"
	"strings"
	"testing"

	"move-well/backend/internal/aichat"
	"move-well/backend/internal/llm"
)

// testModel ist das Modell für newServer; nil heißt KI-Chat aus.
var testModel llm.Chatter

type echoModel struct{}

func (echoModel) Chat(_ context.Context, _ string, turns []llm.Turn) (string, error) {
	return "Versuch mal [[S-04]].", nil
}

func TestKIChatHTTP(t *testing.T) {
	testModel = echoModel{}
	t.Cleanup(func() { testModel = nil })
	srv := newServer(t)

	var out struct{ Reply aichat.Reply }
	body := map[string]any{"messages": []map[string]string{{"role": "user", "text": "Was hilft den Schultern?"}}}
	if code := call(t, "POST", srv.URL+"/api/chat", body, &out); code != 200 {
		t.Fatalf("status %d", code)
	}
	if out.Reply.Mode != "ki" || len(out.Reply.ExerciseIDs) != 1 || !strings.Contains(out.Reply.Text, "Armkreisen") {
		t.Fatalf("antwort %+v", out.Reply)
	}

	// T-84: ungültige Anfrage 400, ohne Anmeldung 401
	if code := call(t, "POST", srv.URL+"/api/chat", map[string]any{"messages": []any{}}, nil); code != 400 {
		t.Fatalf("leere liste: status %d", code)
	}
	saved := bearer
	bearer = ""
	code := call(t, "POST", srv.URL+"/api/chat", body, nil)
	bearer = saved
	if code != 401 {
		t.Fatalf("ohne anmeldung: status %d", code)
	}
}

// T-81 über HTTP: ohne Modell fester Text, Health meldet ki_chat aus.
func TestKIChatAusHTTP(t *testing.T) {
	srv := newServer(t)
	var out struct{ Reply aichat.Reply }
	body := map[string]any{"messages": []map[string]string{{"role": "user", "text": "Hallo"}}}
	if code := call(t, "POST", srv.URL+"/api/chat?lang=en", body, &out); code != 200 {
		t.Fatalf("status %d", code)
	}
	if out.Reply.Mode != "fest" || !strings.Contains(out.Reply.Text, "AI chat") {
		t.Fatalf("antwort %+v", out.Reply)
	}
	var h map[string]any
	call(t, "GET", srv.URL+"/api/health", nil, &h)
	if h["ki_chat"] != false {
		t.Fatalf("health ki_chat = %v", h["ki_chat"])
	}
}
