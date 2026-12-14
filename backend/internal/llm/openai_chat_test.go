package llm

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
)

// T-87: KI-Chat über den OpenAI-kompatiblen Adapter (z. B. Ollama lokal).
func TestT87_OpenAICompatibleChat(t *testing.T) {
	var got struct {
		Model    string `json:"model"`
		Messages []struct{ Role, Content string }
	}
	reply := `{"choices":[{"message":{"content":"  Probier [[S-04]].  "}}]}`
	status := http.StatusOK
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/chat/completions" {
			t.Errorf("pfad %s", r.URL.Path)
		}
		_ = json.NewDecoder(r.Body).Decode(&got)
		w.WriteHeader(status)
		_, _ = w.Write([]byte(reply))
	}))
	defer srv.Close()

	var c Chatter = NewOpenAICompatible(srv.URL+"/", "qwen2.5:3b", "")
	out, err := c.Chat(context.Background(), "SYSTEM", []Turn{{"user", "hallo"}, {"assistant", "hi"}, {"user", "schultern?"}})
	if err != nil || out != "Probier [[S-04]]." {
		t.Fatalf("out=%q err=%v", out, err)
	}
	want := []string{"system:SYSTEM", "user:hallo", "assistant:hi", "user:schultern?"}
	if got.Model != "qwen2.5:3b" || len(got.Messages) != len(want) {
		t.Fatalf("anfrage %+v", got)
	}
	for i, m := range got.Messages {
		if m.Role+":"+m.Content != want[i] {
			t.Errorf("nachricht %d = %s:%s, want %s", i, m.Role, m.Content, want[i])
		}
	}

	reply = `{"choices":[{"message":{"content":"   "}}]}`
	if _, err := c.Chat(context.Background(), "S", []Turn{{"user", "x"}}); err == nil {
		t.Error("leere antwort muss fehler sein")
	}
	status, reply = http.StatusInternalServerError, `{}`
	if _, err := c.Chat(context.Background(), "S", []Turn{{"user", "x"}}); err == nil {
		t.Error("status 500 muss fehler sein")
	}
}
