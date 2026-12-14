package api

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"golang.org/x/crypto/bcrypt"

	"move-well/backend/internal/aichat"
	"move-well/backend/internal/auth"
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/rules"
	"move-well/backend/internal/session"
	"move-well/backend/internal/store"
)

func newServer(t *testing.T) *httptest.Server {
	t.Helper()
	cfg, err := rules.LoadConfig("../../../data/rules/config.json")
	if err != nil {
		t.Fatal(err)
	}
	lib, _ := exercise.LoadDir("../../../data/exercises")
	engine := rules.New(cfg, lib)
	m := session.NewManager(engine, store.NewMemoryProfiles())
	a := &auth.Service{Store: auth.NewMemoryStore(), Now: time.Now, Cost: bcrypt.MinCost}
	chat := &aichat.Service{Engine: engine, Lib: lib, Model: testModel}
	srv := httptest.NewServer((&Server{M: m, Auth: a, Lib: lib, Chat: chat, Info: map[string]any{"status": "ok"}}).Handler())
	t.Cleanup(srv.Close)
	bearer = register(t, srv, "tester")
	return srv
}

// bearer ist das Token, mit dem call anfragt (05-api.md, Abschnitt 3b). Nur synthetische Konten.
var bearer string

const testPW = "sicheres-test-pw-1"

func register(t *testing.T, srv *httptest.Server, name string) string {
	t.Helper()
	var out struct {
		Token string `json:"token"`
	}
	old := bearer
	bearer = ""
	defer func() { bearer = old }()
	if code := call(t, "POST", srv.URL+"/api/auth/register", map[string]string{"username": name, "password": testPW}, &out); code != 201 || out.Token == "" {
		t.Fatalf("register %s: %d", name, code)
	}
	return out.Token
}

func call(t *testing.T, method, url string, body any, out any) int {
	t.Helper()
	var buf bytes.Buffer
	if body != nil {
		json.NewEncoder(&buf).Encode(body)
	}
	req, _ := http.NewRequest(method, url, &buf)
	req.Header.Set("Content-Type", "application/json")
	if bearer != "" {
		req.Header.Set("Authorization", "Bearer "+bearer)
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	if out != nil {
		json.NewDecoder(resp.Body).Decode(out)
	}
	return resp.StatusCode
}

func TestHTTPFlowMitEinwilligungUndLoeschung(t *testing.T) {
	srv := newServer(t)
	var v session.View
	if code := call(t, "POST", srv.URL+"/api/sessions", map[string]any{"consent": true}, &v); code != 201 {
		t.Fatalf("start: %d", code)
	}
	answers := [][2]any{{"F1", "ja"}, {"F0", "beschwerden"}, {"F5", "nein"}, {"F6", "nein"}, {"F7", "nein"}, {"F8", "nein"}, {"F2", []string{"schulter_vorne_rechts"}}, {"F13", ""}, {"F3", 4}, {"F4", "1to6w"}, {"F9", "nein"}, {"F10", "nein"}, {"F11", []string{"nichts"}}, {"F12", []string{"nichts"}}}
	for _, a := range answers {
		if code := call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/answer", map[string]any{"question_id": a[0], "value": a[1]}, &v); code != 200 {
			t.Fatalf("%v: %d", a[0], code)
		}
	}
	if v.State != session.StateAuswahl || len(v.Candidates) != 3 || v.Candidates[0].ID != "S-01" {
		t.Fatalf("T-02 über HTTP: %+v", v)
	}
	// T-32, T-33 über HTTP
	for _, ids := range [][]string{{"N-01"}, {}} {
		if code := call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/choose", map[string]any{"exercise_ids": ids}, nil); code != 400 {
			t.Fatalf("choose %v: %d, erwartet 400", ids, code)
		}
	}
	if code := call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/choose", map[string]any{"exercise_ids": []string{"S-01", "S-02"}}, &v); code != 200 || v.Exercise.ID != "S-01" {
		t.Fatalf("choose: %d %+v", code, v)
	}
	call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/feedback", map[string]any{"exercise_id": "S-01", "rating": "angenehm"}, &v)
	call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/feedback", map[string]any{"exercise_id": "S-02", "rating": "angenehm"}, &v)
	if v.State != session.StateEnde {
		t.Fatalf("ende erwartet: %+v", v)
	}
	var p store.Profile
	if code := call(t, "GET", srv.URL+"/api/profiles/"+v.ProfileID+"/export", nil, &p); code != 200 || len(p.Sessions) != 1 {
		t.Fatalf("export: %d %+v", code, p)
	}
	var del map[string]bool
	call(t, "DELETE", srv.URL+"/api/profiles/"+v.ProfileID, nil, &del)
	if !del["deleted"] {
		t.Fatal("löschung")
	}
	if code := call(t, "GET", srv.URL+"/api/profiles/"+v.ProfileID, nil, nil); code != 404 {
		t.Fatalf("T-20 über HTTP: profil noch auffindbar (%d)", code)
	}
}

func TestHTTPFehlerUndKeinRAG(t *testing.T) {
	srv := newServer(t)
	// 04-rag.md entfällt: der Endpunkt gibt es nicht mehr.
	if code := call(t, "POST", srv.URL+"/api/knowledge/ask", map[string]string{"question": "Was passiert bei Warnzeichen?"}, nil); code != 404 && code != 405 {
		t.Fatalf("/api/knowledge/ask muss entfallen: %d", code)
	}
	if code := call(t, "GET", srv.URL+"/api/sessions/gibtsnicht", nil, nil); code != 404 {
		t.Fatalf("404 erwartet: %d", code)
	}
	var v session.View
	call(t, "POST", srv.URL+"/api/sessions", map[string]any{"consent": false}, &v)
	if code := call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/answer", map[string]any{"question_id": "F1", "value": "vielleicht"}, nil); code != 400 {
		t.Fatalf("400 erwartet: %d", code)
	}
}

func TestHTTPKatalog(t *testing.T) {
	srv := newServer(t)
	var c struct {
		Muskeln  []exercise.Muscle    `json:"muskeln"`
		Bereiche []exercise.Area      `json:"bereiche"`
		Geraete  []exercise.Equipment `json:"geraete"`
	}
	if code := call(t, "GET", srv.URL+"/api/catalog", nil, &c); code != 200 || len(c.Muskeln) != 21 || len(c.Bereiche) != 10 || len(c.Geraete) != 9 {
		t.Fatalf("katalog: %d %+v", code, c)
	}
}
