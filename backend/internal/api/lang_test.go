package api

import (
	"testing"

	"move-well/backend/internal/session"
)

// T-47 und T-49 über HTTP: lang als Abfrageparameter, gilt nur für die eine Antwort.
func TestT47_T49_SpracheUeberHTTP(t *testing.T) {
	srv := newServer(t)
	var v session.View
	if code := call(t, "POST", srv.URL+"/api/sessions?lang=en", map[string]any{"consent": false}, &v); code != 201 {
		t.Fatalf("start: %d", code)
	}
	if v.Question == nil || v.Question.Text != "Are you at least 18 years old?" || v.Question.Options[0].Value != "ja" {
		t.Fatalf("F1: %+v", v.Question)
	}
	if code := call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/answer?lang=en", map[string]any{"question_id": "F1", "value": "ja"}, &v); code != 200 || v.Question.ID != "F0" || v.Question.Options[1].Label != "I have symptoms" {
		t.Fatalf("F0: %d %+v", code, v.Question)
	}
	call(t, "GET", srv.URL+"/api/sessions/"+v.SessionID, nil, &v)
	if v.Question.Text != "Möchtest du vorbeugend trainieren oder hast du Beschwerden?" {
		t.Errorf("ohne lang muss deutsch kommen: %q", v.Question.Text)
	}
	var msg struct {
		Reply struct {
			Text string `json:"text"`
		} `json:"reply"`
	}
	call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/message?lang=en", map[string]any{"text": "hello"}, &msg)
	if msg.Reply.Text == "" || msg.Reply.Text[0:3] != "I d" {
		t.Errorf("Chat-Antwort nicht englisch: %q", msg.Reply.Text)
	}
}

// T-50 über HTTP: Katalog mit englischen Bezeichnungen, gleiche IDs.
func TestT50_KatalogUeberHTTP(t *testing.T) {
	srv := newServer(t)
	type entry struct{ ID, Label string }
	var de, en struct {
		Muskeln  []entry `json:"muskeln"`
		Bereiche []entry `json:"bereiche"`
		Geraete  []entry `json:"geraete"`
	}
	call(t, "GET", srv.URL+"/api/catalog", nil, &de)
	call(t, "GET", srv.URL+"/api/catalog?lang=en", nil, &en)
	if len(de.Muskeln) == 0 || len(de.Muskeln) != len(en.Muskeln) || len(de.Geraete) != len(en.Geraete) || len(de.Bereiche) != len(en.Bereiche) {
		t.Fatalf("Katalog: %d/%d", len(de.Muskeln), len(en.Muskeln))
	}
	for i := range de.Muskeln {
		if de.Muskeln[i].ID != en.Muskeln[i].ID {
			t.Errorf("ID %s / %s", de.Muskeln[i].ID, en.Muskeln[i].ID)
		}
	}
	if de.Geraete[0].Label != "Stuhl" || en.Geraete[0].Label != "Chair" {
		t.Errorf("Geräte: %+v / %+v", de.Geraete[0], en.Geraete[0])
	}
}
